"""Unit tests for the parts of the pipeline that do not need downloads."""
import sys
from pathlib import Path

import numpy as np
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import config  # noqa: E402
import control  # noqa: E402
import grid  # noqa: E402


def test_control_encoding_matches_terrain3d_layout():
    v = control.encode(np.array([3]), np.array([1]), np.array([200]), np.array([True]))
    assert int(v[0]) == (3 << 27) | (1 << 22) | (200 << 14) | (1 << 1)
    base, overlay, blend = control.decode(v)
    assert (int(base[0]), int(overlay[0]), int(blend[0])) == (3, 1, 200)


def test_control_texture_ids_fit_five_bits():
    assert all(0 <= tid < 32 for tid, _, _ in config.TEXTURES)


def _masks(shape):
    return {n: np.zeros(shape, dtype=bool) for n in config.MASK_NAMES}


def test_paint_uses_sand_for_sea_and_low_shore():
    h = np.full((8, 8), 1.0, dtype=np.float32)
    land = np.zeros((8, 8), dtype=bool)
    land[:, 4:] = True
    masks = _masks(h.shape)
    masks["water"] = ~land
    base, _, _ = control.decode(control.paint(h, land, masks))
    assert (base[:, :4] == control.TEX["sand"]).all()
    assert (base[:, 4:] == control.TEX["sand"]).all()  # 1 m above the sea: shore sand


def test_paint_puts_leaf_litter_under_forest():
    h = np.full((16, 16), 40.0, dtype=np.float32)
    land = np.ones_like(h, dtype=bool)
    masks = _masks(h.shape)
    masks["forest"][:] = True
    base, _, _ = control.decode(control.paint(h, land, masks))
    assert (base == control.TEX["leaf_litter"]).all()


def test_paint_opens_grassy_clearings_outside_the_forest_mask():
    h = np.full((256, 256), 40.0, dtype=np.float32)
    land = np.ones_like(h, dtype=bool)
    base, _, _ = control.decode(control.paint(h, land, _masks(h.shape), origin=(0.0, 0.0)))
    grass = (base == control.TEX["grass"]).mean()
    litter = (base == control.TEX["leaf_litter"]).mean()
    assert 0.1 < grass < 0.9
    assert litter > 0.1


def test_paint_is_seamless_across_region_edges():
    h = np.full((64, 64), 40.0, dtype=np.float32)
    land = np.ones_like(h, dtype=bool)
    whole = control.paint(np.full((64, 128), 40.0, dtype=np.float32), np.ones((64, 128), bool), _masks((64, 128)), origin=(0.0, 0.0))
    right = control.paint(h, land, _masks(h.shape), origin=(64 * config.VERTEX_SPACING, 0.0))
    assert (whole[:, 64:] == right).all()


def test_paint_puts_rock_on_cliffs_and_steep_slopes():
    h = np.tile(np.arange(16, dtype=np.float32) * 8.0, (16, 1))  # 63 degree slope
    land = np.ones_like(h, dtype=bool)
    masks = {n: np.zeros_like(land) for n in config.MASK_NAMES}
    base, overlay, blend = control.decode(control.paint(h, land, masks))
    assert (overlay[2:-2, 2:-2] == control.TEX["rock"]).all()
    assert (blend[2:-2, 2:-2] == 255).all()


def test_sea_depth_is_negative_and_deepens_offshore():
    d = np.array([0.0, 600.0, config.LAGOON_WIDTH, config.DEEP_AT, 10000.0])
    depth = grid.sea_depth(d)
    assert (depth < 0).all()
    assert (np.diff(depth) <= 0).all()
    assert depth[0] == pytest.approx(-config.SEA_SHORE_DEPTH)
    assert depth[-1] == pytest.approx(-config.SEA_DEEP_DEPTH)


def test_region_transform_puts_pixel_centres_on_vertices():
    r = grid.Region(3, 2)
    t = r.transform()
    e, n = t @ (0.5, 0.5)  # centre of the top-left pixel
    assert (e, n) == (config.ORIGIN_E + 3 * config.REGION_METRES,
                      config.ORIGIN_N - 2 * config.REGION_METRES)


def test_world_utm_round_trip():
    assert grid.utm_to_world(*grid.world_to_utm(1234.5, -987.0)) == (1234.5, -987.0)


def test_world_box_fits_terrain3d_limits():
    (x0, x1), (z0, z1) = config.REGION_X_RANGE, config.REGION_Z_RANGE
    assert -16 <= x0 and x1 <= 15 and -16 <= z0 and z1 <= 15


def test_steep_open_ground_shows_laterite():
    h = np.tile(np.arange(64, dtype=np.float32) * 2.4, (64, 1)) + 60.0  # ~31 degrees
    land = np.ones_like(h, dtype=bool)
    base, overlay, blend = control.decode(control.paint(h, land, _masks(h.shape)))
    lat = control.TEX["laterite"]
    assert ((base == lat) | ((overlay == lat) & (blend > 60))).mean() > 0.3


def test_hollows_get_mud():
    h = np.full((64, 64), 40.0, dtype=np.float32)
    h[28:36, 28:36] = 36.0  # a 4 m deep hollow
    land = np.ones_like(h, dtype=bool)
    masks = _masks(h.shape)
    masks["forest"][:] = True
    _, overlay, blend = control.decode(control.paint(h, land, masks))
    assert (overlay[30:34, 30:34] == control.TEX["mud"]).all()
    assert (blend[30:34, 30:34] > 100).all()


def test_colour_map_darkens_wet_ground_and_varies():
    h = np.full((64, 64), 20.0, dtype=np.float32)
    land = np.ones_like(h, dtype=bool)
    masks = _masks(h.shape)
    masks["river"][:, :8] = True
    rgba = control.colour(h, land, masks).view(np.uint8).reshape(64, 64, 4)
    wet = rgba[:, :4, :3].astype(float).mean()
    dry = rgba[:, 40:, :3].astype(float).mean()
    assert wet < dry
    assert rgba[..., :3].std() > 1.0
    assert (rgba[:, :4, 3] < 128).all()  # wet ground is glossier (alpha < 0.5 = less rough)
