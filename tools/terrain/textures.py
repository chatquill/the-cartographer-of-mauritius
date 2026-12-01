"""Channel-pack Poly Haven textures the way Terrain3D expects.

albedo set: RGB albedo, A height.   normal set: RGB OpenGL normal, A roughness.
"""
from __future__ import annotations

import logging
from pathlib import Path

import numpy as np
from PIL import Image

import config
import download

log = logging.getLogger(__name__)
SIZE = 2048

# Godot import settings Terrain3D wants: VRAM compressed, mipmaps, not a normal map.
IMPORT_TEMPLATE = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://terrain/textures/{name}"

[params]

compress/mode=2
compress/high_quality=false
compress/normal_map=2
mipmaps/generate=true
detect_3d/compress_to=0
"""


def _load(path: Path, mode: str) -> np.ndarray:
    img = Image.open(path)
    if img.mode in ("I;16", "I;16B", "I"):
        arr = np.asarray(img, dtype=np.float32)
        arr = arr / max(arr.max(), 1.0) * 255.0
        img = Image.fromarray(arr.astype(np.uint8), "L")
    img = img.convert(mode)
    if img.size != (SIZE, SIZE):
        img = img.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    return np.asarray(img)


def pack(name: str, files: dict[str, Path], out_dir: Path) -> tuple[Path, Path]:
    albedo = _load(files["albedo"], "RGB")
    height = _load(files["height"], "L")
    normal = _load(files["normal"], "RGB")
    rough = _load(files["rough"], "L")
    out_dir.mkdir(parents=True, exist_ok=True)
    a_path = out_dir / f"{name}_albedo_height.png"
    n_path = out_dir / f"{name}_normal_rough.png"
    Image.fromarray(np.dstack([albedo, height]), "RGBA").save(a_path)
    Image.fromarray(np.dstack([normal, rough]), "RGBA").save(n_path)
    for p in (a_path, n_path):
        imp = p.with_suffix(".png.import")
        if not imp.exists():
            imp.write_text(IMPORT_TEMPLATE.format(name=p.name), encoding="utf-8")
    return a_path, n_path


def build_all() -> list[dict]:
    out_dir = config.GAME_TERRAIN / "textures"
    made = []
    for tid, name, asset in config.TEXTURES:
        a, n = pack(name, download.polyhaven_texture(asset), out_dir)
        made.append({"id": tid, "name": name, "asset": asset,
                     "albedo": a.name, "normal": n.name,
                     "source": f"https://polyhaven.com/a/{asset}", "license": "CC0"})
        log.info("packed texture %d %s from %s", tid, name, asset)
    return made
