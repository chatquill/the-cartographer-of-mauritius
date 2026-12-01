"""Download raw inputs into raw/. Every download is cached; delete a file to fetch it again."""
from __future__ import annotations

import json
import logging
import time
from pathlib import Path

import requests

import config

log = logging.getLogger(__name__)

OSM_QUERY = """
[out:json][timeout:300];
(
  way["natural"="coastline"]({s},{w},{n},{e});
  nwr["natural"~"^(beach|sand|cliff|wetland|water|wood)$"]({s},{w},{n},{e});
  nwr["landuse"="forest"]({s},{w},{n},{e});
  way["waterway"~"^(river|stream|canal)$"]({s},{w},{n},{e});
  nwr["natural"~"^(peak|reef)$"]({s},{w},{n},{e});
  node["waterway"="waterfall"]({s},{w},{n},{e});
);
out geom;
"""


def _fetch(url: str, dest: Path, *, data: dict | None = None, retries: int = 4) -> Path:
    if dest.exists() and dest.stat().st_size > 0:
        log.info("cached %s", dest.name)
        return dest
    dest.parent.mkdir(parents=True, exist_ok=True)
    headers = {"User-Agent": config.USER_AGENT}
    for attempt in range(1, retries + 1):
        try:
            log.info("downloading %s", url)
            if data is None:
                resp = requests.get(url, headers=headers, timeout=600, stream=True)
            else:
                resp = requests.post(url, headers=headers, data=data, timeout=600, stream=True)
            resp.raise_for_status()
            tmp = dest.with_suffix(dest.suffix + ".part")
            with tmp.open("wb") as fh:
                for chunk in resp.iter_content(1 << 20):
                    fh.write(chunk)
            tmp.replace(dest)
            return dest
        except requests.RequestException as exc:
            log.warning("attempt %d failed: %s", attempt, exc)
            if attempt == retries:
                raise
            time.sleep(10 * attempt)
    raise RuntimeError("unreachable")


def dem_tiles() -> list[Path]:
    return [
        _fetch(config.DEM_URL.format(t=t), config.RAW / "dem" / f"copernicus_{t}.tif")
        for t in config.DEM_TILES
    ]


def osm() -> Path:
    w, s, e, n = config.BBOX_LONLAT
    query = OSM_QUERY.format(w=w, s=s, e=e, n=n)
    path = _fetch(config.OVERPASS_URL, config.RAW / "osm" / "mauritius_overpass.json",
                  data={"data": query})
    body = json.loads(path.read_text(encoding="utf-8"))
    if not body.get("elements") or "remark" in body:
        path.unlink()
        raise RuntimeError(f"Overpass answer incomplete ({body.get('remark', 'no elements')}); "
                           "run again later")
    return path


def polyhaven_texture(asset: str) -> dict[str, Path]:
    """Diffuse, OpenGL normal, roughness and displacement maps for one asset."""
    folder = config.RAW / "textures" / asset
    suffixes = {"albedo": "_diff_", "normal": "_nor_gl_", "rough": "_rough_", "height": "_disp_"}
    cached = {k: sorted(p for p in folder.glob(f"{asset}{s}{config.TEXTURE_RES}.*")
                        if p.suffix != ".part") for k, s in suffixes.items()}
    if all(cached.values()):
        return {k: v[0] for k, v in cached.items()}
    resp = requests.get(f"https://api.polyhaven.com/files/{asset}",
                        headers={"User-Agent": config.USER_AGENT}, timeout=60)
    resp.raise_for_status()
    meta = resp.json()
    wanted = {"albedo": "Diffuse", "normal": "nor_gl", "rough": "Rough", "height": "Displacement"}
    out: dict[str, Path] = {}
    for key, ph_key in wanted.items():
        entry = meta[ph_key][config.TEXTURE_RES]
        fmt = "png" if "png" in entry else "jpg"
        url = entry[fmt]["url"]
        out[key] = _fetch(url, config.RAW / "textures" / asset / Path(url).name)
    return out
