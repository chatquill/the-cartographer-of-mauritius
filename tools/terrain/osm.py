"""Turn the cached Overpass JSON into shapely geometries in UTM 40S metres."""
from __future__ import annotations

import json
import logging
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from pyproj import Transformer
from shapely import ops
from shapely.geometry import LineString, MultiPolygon, Point, Polygon
from shapely.geometry.base import BaseGeometry

import config

log = logging.getLogger(__name__)
_TO_UTM = Transformer.from_crs("EPSG:4326", config.CRS_UTM, always_xy=True)

# Half-widths (metres) used to turn line features into areas.
LINE_BUFFER = {"cliff": 6.0, "river": 8.0, "stream": 2.5, "canal": 3.0}


@dataclass(frozen=True)
class OsmLayers:
    land: list[Polygon]
    water: list[BaseGeometry]       # inland water areas (lakes, reservoirs, river areas)
    beach: list[BaseGeometry]
    cliff: list[BaseGeometry]
    wetland: list[BaseGeometry]
    river: list[BaseGeometry]
    forest: list[BaseGeometry]
    peaks: list[tuple[str, Point, float | None]]


def _coords(geom: list[dict]) -> np.ndarray:
    lon = np.array([p["lon"] for p in geom])
    lat = np.array([p["lat"] for p in geom])
    x, y = _TO_UTM.transform(lon, lat)
    return np.column_stack([x, y])


def _way_line(el: dict) -> LineString | None:
    g = el.get("geometry")
    if not g or len(g) < 2:
        return None
    return LineString(_coords(g))


def _way_area(el: dict) -> Polygon | None:
    g = el.get("geometry")
    if not g or len(g) < 4 or (g[0]["lat"], g[0]["lon"]) != (g[-1]["lat"], g[-1]["lon"]):
        return None
    poly = Polygon(_coords(g))
    return poly if poly.is_valid else poly.buffer(0)


def _relation_area(el: dict) -> BaseGeometry | None:
    outers, inners = [], []
    for m in el.get("members", []):
        if m.get("type") != "way" or not m.get("geometry") or len(m["geometry"]) < 2:
            continue
        (inners if m.get("role") == "inner" else outers).append(LineString(_coords(m["geometry"])))
    if not outers:
        return None
    shell = ops.unary_union(list(ops.polygonize(ops.linemerge(outers))))
    if inners:
        shell = shell.difference(ops.unary_union(list(ops.polygonize(ops.linemerge(inners)))))
    return None if shell.is_empty else shell


def _area(el: dict) -> BaseGeometry | None:
    if el["type"] == "way":
        return _way_area(el)
    if el["type"] == "relation":
        return _relation_area(el)
    return None


def _land_from_coastline(lines: list[LineString]) -> list[Polygon]:
    merged = ops.linemerge(lines)
    polys = [p for p in ops.polygonize(merged) if p.area > 50]
    # Coastline rings run anticlockwise around land in OSM; polygonize ignores
    # direction, and nested rings (lagoon islets) come out as separate faces.
    unclosed = [g for g in getattr(merged, "geoms", [merged]) if not g.is_ring]
    if unclosed:
        log.warning("%d coastline pieces are not closed rings; they are ignored", len(unclosed))
    log.info("land polygons from coastline: %d, total %.1f km2",
             len(polys), sum(p.area for p in polys) / 1e6)
    return polys


def load(path: Path) -> OsmLayers:
    elements = json.loads(path.read_text(encoding="utf-8"))["elements"]
    coast: list[LineString] = []
    out: dict[str, list] = {k: [] for k in ("water", "beach", "cliff", "wetland", "river", "forest")}
    peaks: list[tuple[str, Point, float | None]] = []

    for el in elements:
        tags = el.get("tags", {})
        natural, waterway = tags.get("natural"), tags.get("waterway")
        if natural == "coastline" and el["type"] == "way":
            line = _way_line(el)
            if line is not None:
                coast.append(line)
        elif natural == "peak" and el["type"] == "node":
            x, y = _TO_UTM.transform(el["lon"], el["lat"])
            ele = tags.get("ele")
            try:
                ele_f = float(ele) if ele else None
            except ValueError:
                ele_f = None
            peaks.append((tags.get("name", ""), Point(x, y), ele_f))
        elif waterway in LINE_BUFFER and el["type"] == "way":
            line = _way_line(el)
            if line is not None:
                out["river"].append(line.buffer(LINE_BUFFER[waterway]))
        elif natural == "cliff":
            line = _way_line(el) if el["type"] == "way" else None
            if line is not None:
                out["cliff"].append(line.buffer(LINE_BUFFER["cliff"]))
        elif natural in ("beach", "sand"):
            _append_area(out["beach"], el)
        elif natural == "wetland":
            _append_area(out["wetland"], el)
        elif natural == "water":
            _append_area(out["water"], el)
        elif natural == "wood" or tags.get("landuse") == "forest":
            _append_area(out["forest"], el)

    for k, v in out.items():
        log.info("osm %s: %d features", k, len(v))
    return OsmLayers(land=_land_from_coastline(coast), peaks=peaks, **out)


def _append_area(target: list, el: dict) -> None:
    geom = _area(el)
    if geom is not None and not geom.is_empty:
        target.append(geom)


def as_list(geoms: list[BaseGeometry]) -> list[BaseGeometry]:
    """Flatten multipolygons so rasterize gets simple shapes."""
    flat: list[BaseGeometry] = []
    for g in geoms:
        flat.extend(g.geoms if isinstance(g, MultiPolygon) else [g])
    return flat
