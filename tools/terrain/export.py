"""Writers: raw region tiles for the Godot importer, R16 heightmaps and PNG masks."""
from __future__ import annotations

import json
import logging
from pathlib import Path

import numpy as np
from PIL import Image

import config
from grid import Region

log = logging.getLogger(__name__)
Image.MAX_IMAGE_PIXELS = None


def region_name(r: Region) -> str:
    return f"r_{r.rx}_{r.rz}"


def write_raw(path: Path, array: np.ndarray, dtype: str) -> None:
    """Little-endian dump, row 0 = north edge, read in Godot with Image.create_from_data."""
    path.parent.mkdir(parents=True, exist_ok=True)
    array.astype(dtype).tofile(path)


def write_manifest(path: Path, regions: list[Region], *, has_control: bool,
                   heights_min: float, heights_max: float) -> None:
    manifest = {
        "region_size": config.REGION_SIZE,
        "vertex_spacing": config.VERTEX_SPACING,
        "origin_utm": [config.ORIGIN_E, config.ORIGIN_N],
        "crs": config.CRS_UTM,
        "height_min": heights_min,
        "height_max": heights_max,
        "has_control": has_control,
        "has_color": has_control,
        "regions": [
            {"name": region_name(r), "rx": r.rx, "rz": r.rz,
             "world_x": r.world_x, "world_z": r.world_z}
            for r in regions
        ],
    }
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(manifest, indent=1), encoding="utf-8")


class Mosaic:
    """A disk-backed image covering a block of regions."""

    def __init__(self, path: Path, rx: tuple[int, int], rz: tuple[int, int],
                 dtype: str, fill: float):
        self.rx, self.rz = rx, rz
        size = config.REGION_SIZE
        shape = ((rz[1] - rz[0] + 1) * size, (rx[1] - rx[0] + 1) * size)
        path.parent.mkdir(parents=True, exist_ok=True)
        self.array = np.lib.format.open_memmap(path, mode="w+", dtype=dtype, shape=shape)
        self.array[:] = fill

    def put(self, r: Region, tile: np.ndarray) -> None:
        if not (self.rx[0] <= r.rx <= self.rx[1] and self.rz[0] <= r.rz <= self.rz[1]):
            return
        s = config.REGION_SIZE
        i, j = (r.rz - self.rz[0]) * s, (r.rx - self.rx[0]) * s
        self.array[i:i + s, j:j + s] = tile

    @property
    def world_rect(self) -> dict:
        m = config.REGION_METRES
        return {"x": self.rx[0] * m, "z": self.rz[0] * m,
                "width": (self.rx[1] - self.rx[0] + 1) * m,
                "depth": (self.rz[1] - self.rz[0] + 1) * m}


def save_r16(mosaic: Mosaic, stem: Path) -> dict:
    """R16 (normalised uint16) plus a JSON sidecar holding min/max and size."""
    h = mosaic.array
    lo, hi = float(np.min(h)), float(np.max(h))
    scaled = np.empty(h.shape, dtype="<u2")
    step = 2048
    for i in range(0, h.shape[0], step):
        part = (h[i:i + step] - lo) / (hi - lo) * 65535.0
        scaled[i:i + step] = np.round(part).astype("<u2")
    r16 = stem.with_suffix(".r16")
    scaled.tofile(r16)
    meta = {"file": r16.name, "width": h.shape[1], "height": h.shape[0],
            "height_min_m": lo, "height_max_m": hi, "vertex_spacing_m": config.VERTEX_SPACING,
            "byte_order": "little", "world_rect_top_left": mosaic.world_rect,
            "origin_utm": [config.ORIGIN_E, config.ORIGIN_N], "crs": config.CRS_UTM}
    stem.with_suffix(".json").write_text(json.dumps(meta, indent=1), encoding="utf-8")
    log.info("wrote %s (%dx%d, %.1f..%.1f m)", r16.name, h.shape[1], h.shape[0], lo, hi)
    return meta


def save_mask_png(mosaic: Mosaic, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.asarray(mosaic.array), mode="L").save(path, optimize=False, compress_level=6)
    log.info("wrote %s", path.name)
