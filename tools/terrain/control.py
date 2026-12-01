"""Terrain3D control map: one uint32 bit field per vertex.

Bit layout from Terrain3D 1.1 docs (doc/docs/controlmap_format.md):
  base id << 27 | overlay id << 22 | blend << 14 | uv angle << 10 | uv scale << 7 |
  hole << 2 | navigation << 1 | autoshader
"""
from __future__ import annotations

import numpy as np

import config

TEX = {name: tid for tid, name, _ in config.TEXTURES}

# Slope thresholds in degrees: open slopes go grassy, then rocky.
GRASS_FROM, GRASS_FULL = 22.0, 32.0
ROCK_FROM, ROCK_FULL = 32.0, 45.0
# Below this height land counts as shore (sand), with a blend band above it.
SHORE_SAND, SHORE_BLEND = 1.6, 3.2
# Exposed high ground opens up (more grass) from here.
HIGH_FROM, HIGH_FULL = 280.0, 520.0
# "Canopy" below this is a clearing (grass); 1598 Mauritius was mostly forest.
CLEARING_BELOW = 0.42
# Low, wet ground near rivers and marsh gets mud mixed into the litter.
WET_BELOW = 12.0
# Worn ground: red-brown laterite soil shows through on slopes from LATERITE_FROM degrees.
LATERITE_FROM, LATERITE_FULL = 20.0, 34.0
# Hollows (ground this many metres below its surroundings) collect water: mud.
HOLLOW_FROM, HOLLOW_FULL = 1.2, 3.0
HOLLOW_RADIUS = 6  # vertices (24 m) for the local average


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


def _hash(ix: np.ndarray, iz: np.ndarray, seed: int) -> np.ndarray:
    h = (ix.astype(np.int64) * 374761393 + iz.astype(np.int64) * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF).astype(np.float32) / 65535.0


def value_noise(x: np.ndarray, z: np.ndarray, cell: float, seed: int) -> np.ndarray:
    """Smooth 0..1 noise on world coordinates (so regions join without seams)."""
    gx, gz = x / cell, z / cell
    ix, iz = np.floor(gx), np.floor(gz)
    fx, fz = gx - ix, gz - iz
    ux, uz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
    a = _hash(ix, iz, seed)
    b = _hash(ix + 1, iz, seed)
    c = _hash(ix, iz + 1, seed)
    d = _hash(ix + 1, iz + 1, seed)
    return (a * (1 - ux) + b * ux) * (1 - uz) + (c * (1 - ux) + d * ux) * uz


def box_blur(a: np.ndarray, r: int) -> np.ndarray:
    """Mean over a (2r+1)^2 square, edges padded."""
    p = np.pad(a.astype(np.float64), r + 1, mode="edge")
    c = p.cumsum(0).cumsum(1)
    k = 2 * r + 1
    s = c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]
    return (s / (k * k))[: a.shape[0], : a.shape[1]].astype(np.float32)


def world_grid(shape: tuple[int, int], origin: tuple[float, float]) -> tuple[np.ndarray, np.ndarray]:
    zs, xs = np.mgrid[0:shape[0], 0:shape[1]].astype(np.float64)
    return origin[0] + xs * config.VERTEX_SPACING, origin[1] + zs * config.VERTEX_SPACING


def canopy(height: np.ndarray, masks: dict[str, np.ndarray], x: np.ndarray, z: np.ndarray) -> np.ndarray:
    """0..1 forest cover. The OSM forest mask keeps canopy; elsewhere noise opens clearings,
    more of them on exposed high ground. Vegetation reads the painted result."""
    n = 0.65 * value_noise(x, z, 420.0, 11) + 0.35 * value_noise(x, z, 90.0, 12)
    c = np.where(masks["forest"], 0.6 + 0.4 * n, 0.15 + 0.75 * n)
    high = np.clip((height - HIGH_FROM) / (HIGH_FULL - HIGH_FROM), 0.0, 1.0)
    return np.clip(c - 0.35 * high, 0.0, 1.0)


def paint(height: np.ndarray, land: np.ndarray, masks: dict[str, np.ndarray],
          origin: tuple[float, float] = (0.0, 0.0)) -> np.ndarray:
    """Ground textures from masks, slope, height and world-space noise.

    origin: world x, z of the first vertex (keeps the noise seamless across regions).
    Forest: leaf litter with patches of dirt (forest floor), mud in low wet ground.
    Clearings: grass with dirt patches. Shore: sand. Slopes: grass then rock. Cliffs: rock.
    """
    x, z = world_grid(height.shape, origin)
    slope = slope_degrees(height)
    cover = canopy(height, masks, x, z)
    patch = value_noise(x, z, 35.0, 21)
    forest = cover >= CLEARING_BELOW

    base = np.where(forest, TEX["leaf_litter"], TEX["grass"]).astype(np.uint8)
    overlay = np.full(height.shape, TEX["forest_floor"], dtype=np.uint8)
    blend = _ramp(patch, 0.45, 0.95)  # dirt patches through litter and grass
    blend = np.where(forest, blend, (blend * 0.7).astype(np.uint8))

    near_water = masks["river"] | masks["wetland"]
    wet = forest & (height < WET_BELOW) & (value_noise(x, z, 60.0, 31) > 0.55)
    overlay[wet | near_water] = TEX["mud"]

    # Shore: sand at the waterline, blending into whatever grows above it.
    shore = land & (height < SHORE_BLEND)
    overlay[shore] = TEX["sand"]
    blend[shore] = 255 - _ramp(height[shore], SHORE_SAND, SHORE_BLEND)

    # Hollows hold water: mud.
    hollow = box_blur(height, HOLLOW_RADIUS) - height
    wet_hollow = land & (hollow > HOLLOW_FROM) & (slope < 15.0)
    overlay[wet_hollow] = TEX["mud"]
    blend[wet_hollow] = np.maximum(blend[wet_hollow], _ramp(hollow[wet_hollow], HOLLOW_FROM, HOLLOW_FULL))

    # Worn slopes and ridges: red-brown laterite soil shows through.
    sloped = slope >= LATERITE_FROM
    base[sloped & ~forest] = TEX["grass"]
    overlay[sloped] = TEX["laterite"]
    blend[sloped] = np.maximum(blend[sloped], _ramp(slope[sloped], LATERITE_FROM, LATERITE_FULL))
    ridge = land & (-hollow > 2.5) & (height > 150.0) & ~sloped
    overlay[ridge] = TEX["laterite"]
    blend[ridge] = np.maximum(blend[ridge], _ramp(-hollow[ridge], 2.5, 6.0) // 2 + 60)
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
    low_shore = land & (height < SHORE_SAND) & ~steep
    base[low_shore] = TEX["sand"]
    blend[low_shore] = 0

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


def colour(height: np.ndarray, land: np.ndarray, masks: dict[str, np.ndarray],
           origin: tuple[float, float] = (0.0, 0.0)) -> np.ndarray:
    """Terrain3D colour map (RGBA8 packed in uint32, R in the low byte): multiplies the
    ground textures. Wet ground (rivers, marsh, hollows, low land) darker, greener and
    glossier; slopes paler and redder; high ground cooler; large and small noise patches.
    Alpha is roughness (0.5 = unchanged, lower = wetter shine)."""
    x, z = world_grid(height.shape, origin)
    slope = slope_degrees(height)
    water = (masks["river"] | masks["wetland"] | (masks["water"] & land)).astype(np.float32)
    near_water = np.clip(box_blur(water, 4) * 4.0, 0.0, 1.0)
    hollow = np.clip((box_blur(height, HOLLOW_RADIUS) - height - 0.5) / 2.5, 0.0, 1.0)
    low = np.clip((4.0 - height) / 4.0, 0.0, 1.0) * land
    wet = np.clip(np.maximum.reduce([near_water, hollow, low * 0.5]), 0.0, 1.0)
    steep = np.clip((slope - 15.0) / 25.0, 0.0, 1.0)
    high = np.clip((height - 250.0) / 400.0, 0.0, 1.0)
    n1 = value_noise(x, z, 140.0, 41)
    n2 = value_noise(x, z, 30.0, 42)
    v = 0.8 + 0.14 * n1 + 0.06 * n2 - 0.22 * wet
    r = v * (1.0 + 0.07 * steep - 0.05 * wet + 0.04 * (n2 - 0.5))
    g = v * (1.0 + 0.04 * wet - 0.02 * high)
    b = v * (1.0 - 0.06 * steep + 0.04 * high - 0.03 * (n1 - 0.5))
    a = 0.5 - 0.3 * wet
    rgba = np.stack([r, g, b, a], axis=-1)
    rgba = np.clip(rgba, 0.0, 1.0)
    rgba[~land] = (1.0, 1.0, 1.0, 0.5)
    bytes8 = (rgba * 255.0 + 0.5).astype(np.uint8)
    return bytes8.view(np.uint32).reshape(height.shape)
