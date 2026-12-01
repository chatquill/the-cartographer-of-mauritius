"""Download the CC0 Poly Haven assets used by the game into tools/assets/raw/ (gitignored).

Usage: python tools/assets/download.py
No login needed. Licence: CC0 (https://polyhaven.com/license).
"""
import json
import pathlib
import sys
import urllib.request

RAW = pathlib.Path(__file__).parent / "raw"
UA = {"User-Agent": "cartographer-asset-fetch"}

MODELS = {  # asset id -> resolution of the textures
    "island_tree_01": "1k",
    "island_tree_02": "1k",
    "fern_02": "1k",
    "calathea_orbifolia_01": "1k",
    "anthurium_botany_01": "1k",
    "jacaranda_tree": "1k",
    "tree_small_02": "1k",
    "pachira_aquatica_01": "1k",
    # rocks and forest debris
    "namaqualand_boulder_02": "1k",
    "namaqualand_boulder_04": "1k",
    "namaqualand_boulder_05": "1k",
    "boulder_01": "1k",
    "namaqualand_rocks_01": "1k",
    "dead_tree_trunk": "1k",
    "dry_branches_medium_01": "1k",
    "tree_stump_01": "1k",
}
HDRIS = {"rustig_koppie_puresky": "2k"}
TEXTURES = {"bark_brown_02": "1k"}  # palm trunk bark


def get_json(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA)) as r:
        return json.load(r)


def fetch(url, dest):
    if dest.exists():
        return
    dest.parent.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA)) as r:
        dest.write_bytes(r.read())
    print("  ", dest.relative_to(RAW), dest.stat().st_size // 1024, "KB")


def main():
    credits = {}
    for asset, res in MODELS.items():
        files = get_json(f"https://api.polyhaven.com/files/{asset}")
        gltf = files["gltf"][res]["gltf"]
        folder = RAW / asset
        print(asset)
        fetch(gltf["url"], folder / pathlib.Path(gltf["url"]).name)
        for rel, inc in gltf.get("include", {}).items():
            fetch(inc["url"], folder / rel)
        # The glTF colour textures are JPEG without alpha; leaf cut-outs need the alpha map.
        for key in ("Alpha", "leaves_alpha"):
            if key in files:
                url = files[key][res]["png"]["url"]
                fetch(url, folder / "textures" / pathlib.Path(url).name)
        credits[asset] = f"https://polyhaven.com/a/{asset}"
    for hdri, res in HDRIS.items():
        files = get_json(f"https://api.polyhaven.com/files/{hdri}")
        f = files["hdri"][res]["hdr"]
        print(hdri)
        fetch(f["url"], RAW / "hdri" / pathlib.Path(f["url"]).name)
        credits[hdri] = f"https://polyhaven.com/a/{hdri}"
    for tex, res in TEXTURES.items():
        files = get_json(f"https://api.polyhaven.com/files/{tex}")
        print(tex)
        for key, name in (("Diffuse", "diff"), ("nor_gl", "nor_gl"), ("arm", "arm")):
            url = files[key][res]["jpg"]["url"]
            fetch(url, RAW / tex / pathlib.Path(url).name)
        credits[tex] = f"https://polyhaven.com/a/{tex}"
    (RAW / "credits.json").write_text(json.dumps({"licence": "CC0 1.0", "assets": credits}, indent=2))


if __name__ == "__main__":
    sys.exit(main())
