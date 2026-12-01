"""World frame, region grid and the per-region height/mask builder."""
from __future__ import annotations

import logging
from dataclasses import dataclass
from pathlib import Path

import numpy as np
import rasterio
from affine import Affine
from rasterio.enums import Resampling
from rasterio.features import rasterize
from rasterio.merge import merge
from rasterio.warp import reproject
from scipy import ndimage

import config
from osm import OsmLayers, as_list

log = logging.getLogger(__name__)

COARSE = 16.0  # metres per pixel of the coarse land/distance grid


@dataclass(frozen=True)
class Region:
    rx: int
    rz: int

    @property
    def world_x(self) -> float:
        return self.rx * config.REGION_METRES

    @property
    def world_z(self) -> float:
        return self.rz * config.REGION_METRES

    def transform(self, spacing: float = config.VERTEX_SPACING) -> Affine:
        """Raster transform whose pixel CENTRES sit on the Terrain3D vertices."""
        e = config.ORIGIN_E + self.world_x
        n = config.ORIGIN_N - self.world_z
        return Affine(spacing, 0, e - spacing / 2, 0, -spacing, n + spacing / 2)


def world_to_utm(x: float, z: float) -> tuple[float, float]:
    return config.ORIGIN_E + x, config.ORIGIN_N - z


def utm_to_world(e: float, n: float) -> tuple[float, float]:
    return e - config.ORIGIN_E, config.ORIGIN_N - n


def all_regions() -> list[Region]:
    (x0, x1), (z0, z1) = config.REGION_X_RANGE, config.REGION_Z_RANGE
    return [Region(rx, rz) for rz in range(z0, z1 + 1) for rx in range(x0, x1 + 1)]


def slice_regions(spec: dict) -> list[Region]:
    (x0, x1), (z0, z1) = spec["rx"], spec["rz"]
    return [Region(rx, rz) for rz in range(z0, z1 + 1) for rx in range(x0, x1 + 1)]


class DemSource:
    """Copernicus tiles merged into one in-memory lon/lat raster."""

    def __init__(self, tiles: list[Path]):
        sources = [rasterio.open(p) for p in tiles]
        try:
            self.array, self.transform = merge(sources)
            self.crs = sources[0].crs
        finally:
            for s in sources:
                s.close()
        self.array = self.array[0].astype(np.float32)

    def sample(self, dst_transform: Affine, shape: tuple[int, int]) -> np.ndarray:
        out = np.zeros(shape, dtype=np.float32)
        reproject(self.array, out, src_transform=self.transform, src_crs=self.crs,
                  dst_transform=dst_transform, dst_crs=config.CRS_UTM,
                  resampling=Resampling.cubic)
        return out


class CoastDistance:
    """Coarse whole-world land mask and distance-to-land for sea pixels."""

    def __init__(self, layers: OsmLayers):
        (x0, x1), (z0, z1) = config.REGION_X_RANGE, config.REGION_Z_RANGE
        per = int(config.REGION_METRES / COARSE)
        self.shape = ((z1 - z0 + 1) * per, (x1 - x0 + 1) * per)
        self.transform = Region(x0, z0).transform(COARSE)
        self.per = per
        self.origin = (x0, z0)
        land = rasterize(((g, 1) for g in as_list(layers.land)), out_shape=self.shape,
                         transform=self.transform, dtype=np.uint8)
        self.land = land.astype(bool)
        self.distance = ndimage.distance_transform_edt(~self.land).astype(np.float32) * COARSE
        log.info("coarse grid %s, land %.1f km2", self.shape, self.land.sum() * COARSE**2 / 1e6)

    def _window(self, r: Region) -> tuple[slice, slice]:
        i = (r.rz - self.origin[1]) * self.per
        j = (r.rx - self.origin[0]) * self.per
        return slice(i, i + self.per), slice(j, j + self.per)

    def region_has_content(self, r: Region) -> bool:
        win = self._window(r)
        return bool(self.land[win].any() or self.distance[win].min() <= config.KEEP_SEA_WITHIN_M)

    def region_distance(self, r: Region) -> np.ndarray:
        """Distance to land in metres, upsampled to the region's vertex grid."""
        win = self._window(r)
        i0, j0 = win[0].start, win[1].start
        rows, cols = self.distance.shape
        # one coarse pixel of neighbours on each side, clamped at the world edge
        ii = np.clip(np.arange(i0 - 1, i0 + self.per + 1), 0, rows - 1)
        jj = np.clip(np.arange(j0 - 1, j0 + self.per + 1), 0, cols - 1)
        pad = self.distance[np.ix_(ii, jj)]
        # vertex k sits at coarse pixel (k + 0.5) / factor - 0.5, +1 for the pad
        factor = COARSE / config.VERTEX_SPACING
        pos = (np.arange(config.REGION_SIZE) + 0.5) / factor - 0.5 + 1.0
        gi, gj = np.meshgrid(pos, pos, indexing="ij")
        return ndimage.map_coordinates(pad, [gi, gj], order=1, mode="nearest").astype(np.float32)


def sea_depth(distance: np.ndarray) -> np.ndarray:
    """Placeholder sea floor (negative heights) from distance to the coast. Not real bathymetry."""
    d = distance
    lagoon = config.SEA_SHORE_DEPTH + (config.SEA_LAGOON_DEPTH - config.SEA_SHORE_DEPTH) * np.clip(
        d / config.LAGOON_WIDTH, 0, 1)
    t = np.clip((d - config.LAGOON_WIDTH) / (config.DEEP_AT - config.LAGOON_WIDTH), 0, 1)
    deep = lagoon + (config.SEA_DEEP_DEPTH - config.SEA_LAGOON_DEPTH) * t * t
    return -deep.astype(np.float32)


def rasterize_layer(geoms: list, r: Region) -> np.ndarray:
    shape = (config.REGION_SIZE, config.REGION_SIZE)
    shapes = [(g, 1) for g in as_list(geoms) if not g.is_empty]
    if not shapes:
        return np.zeros(shape, dtype=bool)
    return rasterize(shapes, out_shape=shape, transform=r.transform(), dtype=np.uint8).astype(bool)


@dataclass(frozen=True)
class RegionData:
    region: Region
    height: np.ndarray            # float32 metres
    masks: dict[str, np.ndarray]  # bool arrays, keys = config.MASK_NAMES
    land: np.ndarray              # bool


def build_region(r: Region, dem: DemSource, coast: CoastDistance, layers: OsmLayers) -> RegionData:
    shape = (config.REGION_SIZE, config.REGION_SIZE)
    dem_h = dem.sample(r.transform(), shape)
    land = rasterize_layer(layers.land, r)
    lakes = rasterize_layer(layers.water, r)
    distance = coast.region_distance(r)
    height = np.where(land, np.maximum(dem_h, config.LAND_MIN_HEIGHT), sea_depth(distance))
    masks = {
        "water": (~land) | lakes,
        "beach": rasterize_layer(layers.beach, r),
        "cliff": rasterize_layer(layers.cliff, r),
        "wetland": rasterize_layer(layers.wetland, r),
        "river": rasterize_layer(layers.river, r) & land,
        "forest": rasterize_layer(layers.forest, r),
    }
    return RegionData(r, height.astype(np.float32), masks, land)
