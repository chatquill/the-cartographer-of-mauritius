"""Memory gate: full island, heights only, 4 m spacing, loaded into Terrain3D.

Imports build/full into game/terrain/data/_memtest_full (gitignored), then opens Godot
with a window twice (empty terrain, full island) and records process memory with psutil.
Writes docs/research/terrain-memory-test.md.
"""
from __future__ import annotations

import json
import logging
import platform
import subprocess
import time
from pathlib import Path

import psutil

import config

log = logging.getLogger(__name__)
DATA_RES = "res://terrain/data/_memtest_full"
DATA_DIR = config.GAME_TERRAIN / "data" / "_memtest_full"
REPORT = config.REPO / "docs" / "research" / "terrain-memory-test.md"


def _dir_size(path: Path) -> int:
    return sum(f.stat().st_size for f in path.rglob("*") if f.is_file())


def _probe(godot: str, data: str, out: Path) -> dict:
    args = [godot, "--path", str(config.REPO / "game"), "--resolution", "1920x1080",
            "--script", "res://terrain/tools/memtest_probe.gd", "--", data, str(out)]
    out.unlink(missing_ok=True)
    start = time.time()
    proc = subprocess.Popen(args)
    ps = psutil.Process(proc.pid)
    peak_rss = 0
    while proc.poll() is None:
        # the _console.exe launcher starts the real Godot as a child: sum the whole tree
        try:
            procs = [ps] + ps.children(recursive=True)
            peak_rss = max(peak_rss, sum(p.memory_info().rss for p in procs if p.is_running()))
        except psutil.Error:
            pass
        time.sleep(0.05)
    if proc.returncode != 0 or not out.exists():
        raise RuntimeError(f"probe failed for {data} (exit {proc.returncode})")
    result = json.loads(out.read_text(encoding="utf-8"))
    result["peak_rss_mb"] = peak_rss / 1048576
    result["wall_s"] = time.time() - start
    return result


def run(godot: str) -> None:
    manifest = config.BUILD / "full" / "manifest.json"
    if not manifest.exists():
        raise SystemExit("run `python run.py --no-godot` first")
    t0 = time.time()
    subprocess.run([godot, "--headless", "--path", str(config.REPO / "game"),
                    "--script", "res://terrain/tools/import_regions.gd", "--",
                    str(manifest), DATA_RES, "--heights-only"], check=True)
    import_s = time.time() - t0
    tmp = config.BUILD / "memtest"
    tmp.mkdir(parents=True, exist_ok=True)
    empty = _probe(godot, "none", tmp / "empty.json")
    full = _probe(godot, DATA_RES, tmp / "full.json")
    regions = len(json.loads(manifest.read_text())["regions"])
    if full["regions"] != regions:
        raise RuntimeError(f"Terrain3D loaded {full['regions']} regions, expected {regions}")
    write_report(empty, full, regions, _dir_size(DATA_DIR), import_s)


def write_report(empty: dict, full: dict, regions: int, disk: int, import_s: float) -> None:
    ram_terrain = full["peak_rss_mb"] - empty["peak_rss_mb"]
    vram_terrain = full["video_mem_mb"] - empty["video_mem_mb"]
    go = ram_terrain < 4096 and vram_terrain < 3072 and full["load_ms"] < 30000
    vm = psutil.virtual_memory().total / 1073741824
    lines = [
        "# Terrain memory test (full island, heights only, 4 m)",
        "",
        f"Run on {time.strftime('%Y-%m-%d')} by `tools/terrain/run.py memtest`. "
        "Numbers are measured, not estimated.",
        "",
        "## Setup",
        "",
        f"- Machine: {full['gpu']}, {vm:.0f} GB RAM, {platform.platform()}",
        "- Godot 4.7.2, Terrain3D 1.1.0, Forward+ renderer, 1920x1080 window",
        f"- Vertex spacing 4 m, region size {config.REGION_SIZE} ({config.REGION_METRES:.0f} m)",
        f"- Regions: {regions} kept (land, or sea within {config.KEEP_SEA_WITHIN_M:.0f} m of land) "
        f"out of {14 * 21} in the bounding box",
        "- Heights only were imported. Terrain3D still allocates a control map and a colour map "
        "for every region (1024 x 1024 x 4 bytes each, like the height map), so painting textures "
        "later does not add region memory; the texture arrays themselves add about 100-200 MB.",
        "",
        "## Results",
        "",
        "| Measure | Empty terrain | Full island | Island cost |",
        "| --- | --- | --- | --- |",
        f"| Process RAM, peak (psutil RSS) | {empty['peak_rss_mb']:.0f} MB | "
        f"{full['peak_rss_mb']:.0f} MB | {ram_terrain:.0f} MB |",
        f"| Godot static memory, after load | {empty['static_mem_after_mb']:.0f} MB | "
        f"{full['static_mem_after_mb']:.0f} MB | "
        f"{full['static_mem_after_mb'] - empty['static_mem_after_mb']:.0f} MB |",
        f"| Video memory (Godot monitor) | {empty['video_mem_mb']:.0f} MB | "
        f"{full['video_mem_mb']:.0f} MB | {vram_terrain:.0f} MB |",
        f"| Texture memory (Godot monitor) | {empty['texture_mem_mb']:.0f} MB | "
        f"{full['texture_mem_mb']:.0f} MB | "
        f"{full['texture_mem_mb'] - empty['texture_mem_mb']:.0f} MB |",
        f"| Load time (set data_directory) | - | {full['load_ms'] / 1000:.1f} s | |",
        f"| First two frames after load | {empty['first_two_frames_ms']:.0f} ms | "
        f"{full['first_two_frames_ms']:.0f} ms | |",
        f"| FPS, whole island in view (avg of 60 frames) | {empty['fps_avg_last_60']:.0f} | "
        f"{full['fps_avg_last_60']:.0f} | |",
        f"| Disk size of Terrain3D data | - | {disk / 1048576:.0f} MB | |",
        f"| Headless import time | - | {import_s:.0f} s | |",
        "",
        f"Loaded regions reported by Terrain3D: {full['regions']}. "
        f"Height range: {full['height_range'][0]:.1f} to {full['height_range'][1]:.1f} m.",
        "",
        "## Verdict",
        "",
        f"**{'GO' if go else 'NO-GO'}** for a single, always-loaded full island at 4 m.",
        "",
        "Thresholds used: island cost under 4 GB RAM and 3 GB VRAM (so it fits a 16 GB / "
        "6 GB GTX 1660-class PC with room for foliage and props), load under 30 s.",
        "",
        "Not measured here: terrain textures, foliage, props, collision for the whole island, "
        f"and the target GTX 1660 (6 GB) card. The island took {vram_terrain / 1024:.1f} GB of "
        f"VRAM here, leaving about {6 - vram_terrain / 1024 - 0.5:.1f} GB on that card for everything else. If that gets tight: Terrain3D 1.1 can compress "
        "the colour map, sea-only regions could be dropped further (keep distance is 2.5 km), "
        "and the far north islets could become separate small scenes.",
    ]
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    log.info("wrote %s (%s)", REPORT, "GO" if go else "NO-GO")
