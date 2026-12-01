"""Terrain3D control map: one uint32 bit field per vertex.

Bit layout from Terrain3D 1.1 docs (doc/docs/controlmap_format.md):
  base id << 27 | overlay id << 22 | blend << 14 | uv angle << 10 | uv scale << 7 |
  hole << 2 | navigation << 1 | autoshader
"""
from __future__ import annotations

import numpy as np

import config

TEX = {name: tid for tid, name, _ in config.TEXTURES}

# Slope thresholds in degrees.
GRASS_FROM, GRASS_FULL = 18.0, 30.0
ROCK_FROM, ROCK_FULL = 30.0, 45.0


def encode(base: np.ndarray, overlay: np.ndarray, blend: np.ndarray,
           navigation: np.ndarray | None = None) -> np.ndarray:
    base = base.astype(np.uint32)
    overlay = overlay.astype(np.uint32)
    blend = blend.astype(np.uint32)
    out = ((base & 0x1F) << 27) | ((overlay & 0x1F) << 22) | ((blend & 0xFF) << 14)
    if navigation is not None:
        out |= (navigation.astype(np.uint32) & 0x1) << 1
    return out


def decode(value: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    v = value.astype(np.uint32)
    return (v >> 27) & 0x1F, (v >> 22) & 0x1F, (v >> 14) & 0xFF


def slope_degrees(height: np.ndarray, spacing: float = config.VERTEX_SPACING) -> np.ndarray:
    gz, gx = np.gradient(height.astype(np.float32), spacing)
    return np.degrees(np.arctan(np.hypot(gx, gz)))


def _ramp(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    return (np.clip((x - lo) / (hi - lo), 0.0, 1.0) * 255).astype(np.uint8)


def paint(height: np.ndarray, land: np.ndarray, masks: dict[str, np.ndarray]) -> np.ndarray:
    """Pick textures from masks and slope. 1598: forest floor is the default on land."""
    slope = slope_degrees(height)
    base = np.full(height.shape, TEX["forest_floor"], dtype=np.uint8)
    overlay = np.full(height.shape, TEX["grass"], dtype=np.uint8)
    blend = _ramp(slope, GRASS_FROM, GRASS_FULL)

    steep = slope >= ROCK_FROM
    base[steep] = TEX["grass"]
    overlay[steep] = TEX["rock"]
    blend[steep] = _ramp(slope[steep], ROCK_FROM, ROCK_FULL)

    flat_overrides = [
        ("beach", "sand"),
        ("wetland", "mud"),
        ("river", "river_stones"),
    ]
    for mask_name, tex in flat_overrides:
        m = masks[mask_name] & ~steep
        base[m] = TEX[tex]
        blend[m] = 0

    cliff = masks["cliff"]
    base[cliff] = TEX["rock"]
    blend[cliff] = 0

    sea = ~land
    base[sea] = TEX["sand"]
    overlay[sea] = TEX["mud"]
    blend[sea] = 0
    lakes = masks["water"] & land
    base[lakes] = TEX["mud"]
    blend[lakes] = 0

    return encode(base, overlay, blend, navigation=land & ~lakes)
