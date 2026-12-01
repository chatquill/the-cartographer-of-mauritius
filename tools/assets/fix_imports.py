"""Set game-ready import options on the plant textures (run after Godot has imported them once).

Godot imports textures referenced by a .gltf as lossless without mipmaps, which is very slow
for thousands of distant leaves. This switches them to VRAM-compressed with mipmaps, and marks
normal maps as such. Then run Godot's --import again.

Usage: python tools/assets/fix_imports.py
"""
import pathlib
import re

PLANTS = pathlib.Path(__file__).resolve().parents[2] / "game" / "assets" / "plants"


def set_param(text: str, key: str, value: str) -> str:
    pattern = re.compile(rf"^{re.escape(key)}=.*$", re.M)
    if pattern.search(text):
        return pattern.sub(f"{key}={value}", text)
    return text.replace("[params]\n", f"[params]\n\n{key}={value}\n", 1)


def main() -> None:
    changed = 0
    for imp in PLANTS.glob("*/textures/*.import"):
        text = imp.read_text()
        new = set_param(text, "compress/mode", "2")
        new = set_param(new, "mipmaps/generate", "true")
        new = set_param(new, "detect_3d/compress_to", "0")
        new = set_param(new, "compress/normal_map", "1" if "_nor_" in imp.name else "0")
        if new != text:
            imp.write_text(new)
            changed += 1
    print(f"updated {changed} import files")


main()
