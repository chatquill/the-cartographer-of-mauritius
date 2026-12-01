"""Give every alpha-cut (leaf / frond) material in game/assets/plants a wind-swaying
foliage ShaderMaterial, wired in through Godot's glTF import settings.

Run after building the plant models and one `godot --import` (so the .import files exist),
then `--import` again:  python tools/assets/foliage_materials.py
"""
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]
PLANTS = ROOT / "game" / "assets" / "plants"
SHADER = "res://world/foliage/foliage.gdshader"

# Model height at scale 1 (metres) and sway at the top in a gust (metres).
PLANT = {
    "jacaranda": (18.0, 0.35), "jacaranda_jungle": (18.0, 0.35), "tree_small": (4.4, 0.12),
    "island_tree_01": (4.7, 0.12), "island_tree_02": (4.7, 0.12), "palm": (14.0, 0.45),
    "pandanus": (6.5, 0.18), "tree_fern": (5.5, 0.16), "pachira": (1.9, 0.06),
    "fern": (0.45, 0.05), "calathea": (0.5, 0.04), "anthurium": (1.1, 0.05),
}


def res(path: pathlib.Path) -> str:
    return "res://" + path.relative_to(ROOT / "game").as_posix()


def main() -> None:
    for gltf in sorted(PLANTS.glob("*/*.gltf")):
        name = gltf.stem
        height, sway = PLANT.get(name, (5.0, 0.1))
        data = json.loads(gltf.read_text())
        images, textures = data.get("images", []), data.get("textures", [])
        subs = {}
        for mat in data.get("materials", []):
            if mat.get("alphaMode") != "MASK":
                continue
            pbr = mat.get("pbrMetallicRoughness", {})
            albedo = images[textures[pbr["baseColorTexture"]["index"]]["source"]]["uri"]
            normal = mat.get("normalTexture")
            normal_uri = images[textures[normal["index"]]["source"]]["uri"] if normal else None
            tres = gltf.parent / f"{mat['name']}_foliage.tres"
            ext = [f'[ext_resource type="Shader" path="{SHADER}" id="1"]',
                   f'[ext_resource type="Texture2D" path="{res(gltf.parent / albedo)}" id="2"]']
            params = ['shader_parameter/albedo_tex = ExtResource("2")']
            if normal_uri:
                ext.append(f'[ext_resource type="Texture2D" path="{res(gltf.parent / normal_uri)}" id="3"]')
                params.append('shader_parameter/normal_tex = ExtResource("3")')
            params.append(f"shader_parameter/has_normal = {'true' if normal_uri else 'false'}")
            params += [f"shader_parameter/plant_height = {height}", f"shader_parameter/sway = {sway}"]
            tres.write_text('[gd_resource type="ShaderMaterial" format=3]\n\n' + "\n".join(ext)
                            + '\n\n[resource]\nshader = ExtResource("1")\n' + "\n".join(params) + "\n")
            subs[mat["name"]] = {"use_external/enabled": True, "use_external/path": res(tres)}
        imp = gltf.with_suffix(".gltf.import")
        if not subs or not imp.exists():
            continue
        body = json.dumps({"materials": subs}, indent=1).replace(": true", ": true")
        text = imp.read_text()
        text = re.sub(r"_subresources=\{.*?\n\}\n|_subresources=\{\}\n", "", text, flags=re.S)
        text = text.replace("[params]\n", "[params]\n\n_subresources=" + body + "\n", 1)
        imp.write_text(text)
        print(name, "->", ", ".join(subs))


main()
