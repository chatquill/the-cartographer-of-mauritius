"""One command for the whole terrain pipeline.

    python run.py              download, build full island + Grand Port slice, import slice into Godot
    python run.py --no-godot   same, but skip the Godot import step
    python run.py memtest      import the full island (heights only) and measure memory/disk/load time

Use run.ps1 from a clean checkout: it creates the venv and installs requirements first.
"""
from __future__ import annotations

import argparse
import json
import logging
import os
import shutil
import subprocess
import time
from pathlib import Path

import numpy as np

import config
import control
import download
import export
import grid
import osm
import textures

log = logging.getLogger("terrain")

GODOT_CANDIDATES = [
    r"C:\Users\shakeelm\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe",
    r"C:\Program Files\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe",
    r"C:\Program Files\Godot_v4.7.2-stable_win64_console.exe",
]
FULL_DIR = config.BUILD / "full"
SLICE = config.SLICE_GRAND_PORT


def find_godot() -> str:
    env = os.environ.get("GODOT")
    for c in ([env] if env else []) + GODOT_CANDIDATES:
        if c and Path(c).is_file():
            return c
    found = shutil.which("godot")
    if found:
        return found
    raise SystemExit("Godot 4.7.2 not found. Set the GODOT environment variable to its console exe.")


def build() -> None:
    dem = grid.DemSource(download.dem_tiles())
    layers = osm.load(download.osm())
    coast = grid.CoastDistance(layers)
    slice_set = set(grid.slice_regions(SLICE))
    slice_dir = config.BUILD / SLICE["name"]

    full_h = export.Mosaic(config.BUILD / "tmp" / "full_height.npy", config.REGION_X_RANGE,
                           config.REGION_Z_RANGE, "float32", -config.SEA_DEEP_DEPTH)
    full_m = {n: export.Mosaic(config.BUILD / "tmp" / f"full_{n}.npy", config.REGION_X_RANGE,
                               config.REGION_Z_RANGE, "uint8", 255 if n == "water" else 0)
              for n in config.MASK_NAMES}
    sl_h = export.Mosaic(config.BUILD / "tmp" / "slice_height.npy", SLICE["rx"], SLICE["rz"],
                         "float32", -config.SEA_DEEP_DEPTH)
    sl_m = {n: export.Mosaic(config.BUILD / "tmp" / f"slice_{n}.npy", SLICE["rx"], SLICE["rz"],
                             "uint8", 0) for n in config.MASK_NAMES}

    kept: list[grid.Region] = []
    lo, hi = 1e9, -1e9
    t0 = time.time()
    for r in grid.all_regions():
        in_slice = r in slice_set
        if not (coast.region_has_content(r) or in_slice):
            continue
        rd = grid.build_region(r, dem, coast, layers)
        lo, hi = min(lo, float(rd.height.min())), max(hi, float(rd.height.max()))
        name = export.region_name(r)
        region_m = config.REGION_SIZE * config.VERTEX_SPACING
        ctrl = control.paint(rd.height, rd.land, rd.masks, origin=(r.rx * region_m, r.rz * region_m))
        col = control.colour(rd.height, rd.land, rd.masks, origin=(r.rx * region_m, r.rz * region_m))
        if coast.region_has_content(r):
            kept.append(r)
            export.write_raw(FULL_DIR / f"{name}.f32", rd.height, "<f4")
            export.write_raw(FULL_DIR / f"{name}.u32", ctrl, "<u4")
            export.write_raw(FULL_DIR / f"{name}.c32", col, "<u4")
            full_h.put(r, rd.height)
            for n, m in rd.masks.items():
                full_m[n].put(r, m.astype(np.uint8) * 255)
        if in_slice:
            export.write_raw(slice_dir / f"{name}.f32", rd.height, "<f4")
            export.write_raw(slice_dir / f"{name}.u32", ctrl, "<u4")
            export.write_raw(slice_dir / f"{name}.c32", col, "<u4")
            sl_h.put(r, rd.height)
            for n, m in rd.masks.items():
                sl_m[n].put(r, m.astype(np.uint8) * 255)
        log.info("region %s done (%.0fs)", name, time.time() - t0)

    export.write_manifest(FULL_DIR / "manifest.json", kept, has_control=True,
                          heights_min=lo, heights_max=hi)
    export.write_manifest(slice_dir / "manifest.json", sorted(slice_set, key=lambda r: (r.rz, r.rx)),
                          has_control=True, heights_min=lo, heights_max=hi)
    log.info("full island: %d of %d regions kept", len(kept), len(grid.all_regions()))

    export.save_r16(full_h, config.BUILD / "mauritius_height")
    export.save_r16(sl_h, config.BUILD / f"{SLICE['name']}_height")
    for n in config.MASK_NAMES:
        export.save_mask_png(full_m[n], config.BUILD / "masks" / f"mauritius_{n}.png")
        export.save_mask_png(sl_m[n], config.GAME_TERRAIN / "masks" / f"{SLICE['name']}_{n}.png")
    write_peaks(layers)
    for m in [full_h, sl_h, *full_m.values(), *sl_m.values()]:
        del m.array
    shutil.rmtree(config.BUILD / "tmp", ignore_errors=True)


def write_peaks(layers: osm.OsmLayers) -> None:
    """OSM peaks in world coordinates, for checking heights against the terrain."""
    rows = []
    for name, pt, ele in layers.peaks:
        x, z = grid.utm_to_world(pt.x, pt.y)
        rows.append({"name": name, "world_x": round(x, 1), "world_z": round(z, 1), "osm_ele": ele})
    (config.BUILD / "osm_peaks.json").write_text(json.dumps(rows, indent=1), encoding="utf-8")


def godot_import(manifest: Path, out_res: str, *, heights_only: bool) -> None:
    godot = find_godot()
    args = [godot, "--headless", "--path", str(config.REPO / "game"),
            "--script", "res://terrain/tools/import_regions.gd", "--",
            str(manifest), out_res] + (["--heights-only"] if heights_only else [])
    log.info("running Godot import: %s", " ".join(args[1:]))
    subprocess.run(args, check=True)


def godot_editor_import() -> None:
    """Let Godot import new textures and masks before scenes use them."""
    subprocess.run([find_godot(), "--headless", "--path", str(config.REPO / "game"), "--import"],
                   check=True)


def build_scene() -> None:
    subprocess.run([find_godot(), "--headless", "--path", str(config.REPO / "game"),
                    "--script", "res://terrain/tools/build_grand_port_scene.gd"], check=True)


def main() -> None:
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    p = argparse.ArgumentParser()
    p.add_argument("command", nargs="?", default="all", choices=["all", "memtest"])
    p.add_argument("--no-godot", action="store_true")
    args = p.parse_args()

    if args.command == "memtest":
        import memtest
        memtest.run(find_godot())
        return

    build()
    tex = textures.build_all()
    (config.GAME_TERRAIN / "textures" / "credits.json").write_text(
        json.dumps(tex, indent=1), encoding="utf-8")
    if args.no_godot:
        return
    godot_editor_import()
    godot_import(config.BUILD / SLICE["name"] / "manifest.json",
                 f"res://terrain/data/{SLICE['name']}", heights_only=False)
    build_scene()
    godot_editor_import()


if __name__ == "__main__":
    main()
