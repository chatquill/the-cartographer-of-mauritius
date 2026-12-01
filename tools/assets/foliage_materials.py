"""Give every material in game/assets/plants a variation shader, wired in through Godot's
glTF import settings (no extra draw calls: variation comes from the instance position):

- alpha-cut leaves / fronds -> game/world/foliage/foliage.gdshader (tint, dry, sparse, wind, crown warp)
- opaque bark of plants      -> bark.gdshader (tint, same crown warp so leaves stay attached)
- rocks, logs, stumps        -> rock.gdshader (basalt tone, moss and lichen)

Run after building the models and one `godot --import` (so the .import files exist), then
`--import` again:  python tools/assets/foliage_materials.py
"""
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]
PLANTS = ROOT / "game" / "assets" / "plants"
SHADERS = "res://world/foliage/"

# name: (model height at scale 1, sway at the top in metres, crown warp in metres)
PLANT = {
    "jacaranda": (18.0, 0.35, 1.6), "jacaranda_jungle": (18.0, 0.35, 1.6), "tree_small": (4.4, 0.12, 0.6),
    "island_tree_01": (4.7, 0.12, 0.6), "island_tree_02": (4.7, 0.12, 0.6), "palm": (14.0, 0.45, 0.9),
    "pandanus": (6.5, 0.18, 0.5), "tree_fern": (5.5, 0.16, 0.4), "pachira": (1.9, 0.06, 0.25),
    "fern": (0.45, 0.05, 0.05), "calathea": (0.5, 0.04, 0.05), "anthurium": (1.1, 0.05, 0.08),
    "hero_roots": (8.0, 0.0, 0.0),
}
# name: (basalt darkening, moss amount)
SOLID = {
    "boulder_a": (0.75, 0.55), "boulder_b": (0.75, 0.55), "boulder_c": (0.75, 0.55),
    "rock_cluster": (0.75, 0.4), "log": (0.0, 0.8), "stump": (0.0, 0.7), "branches": (0.0, 0.3),
}


def res(path: pathlib.Path) -> str:
    return "res://" + path.relative_to(ROOT / "game").as_posix()


def tex_uri(data: dict, ref: dict | None) -> str | None:
    if not ref:
        return None
    return data["images"][data["textures"][ref["index"]]["source"]]["uri"]


def write_material(path: pathlib.Path, shader: str, albedo: str, normal: str | None, params: dict) -> None:
    ext = [f'[ext_resource type="Shader" path="{SHADERS}{shader}" id="1"]',
           f'[ext_resource type="Texture2D" path="{albedo}" id="2"]']
    lines = ['shader_parameter/albedo_tex = ExtResource("2")']
    if normal:
        ext.append(f'[ext_resource type="Texture2D" path="{normal}" id="3"]')
        lines.append('shader_parameter/normal_tex = ExtResource("3")')
    lines.append(f"shader_parameter/has_normal = {'true' if normal else 'false'}")
    lines += [f"shader_parameter/{k} = {v}" for k, v in params.items()]
    path.write_text('[gd_resource type="ShaderMaterial" format=3]\n\n' + "\n".join(ext)
                    + '\n\n[resource]\nshader = ExtResource("1")\n' + "\n".join(lines) + "\n")


def main() -> None:
    for gltf in sorted(PLANTS.glob("*/*.gltf")):
        name = gltf.stem
        data = json.loads(gltf.read_text())
        subs = {}
        for mat in data.get("materials", []):
            pbr = mat.get("pbrMetallicRoughness", {})
            albedo = tex_uri(data, pbr.get("baseColorTexture"))
            if not albedo:
                continue
            normal = tex_uri(data, mat.get("normalTexture"))
            albedo_res = res(gltf.parent / albedo)
            normal_res = res(gltf.parent / normal) if normal else None
            out = gltf.parent / f"{mat['name']}_var.tres"
            if name in SOLID:
                basalt, moss = SOLID[name]
                write_material(out, "rock.gdshader", albedo_res, normal_res, {"basalt": basalt, "moss": moss})
            elif mat.get("alphaMode") == "MASK":
                height, sway, warp = PLANT.get(name, (5.0, 0.1, 0.3))
                write_material(out, "foliage.gdshader", albedo_res, normal_res,
                               {"plant_height": height, "sway": sway, "warp": warp})
            else:
                height, _, warp = PLANT.get(name, (5.0, 0.1, 0.3))
                write_material(out, "bark.gdshader", albedo_res, normal_res, {"plant_height": height, "warp": warp})
            subs[mat["name"]] = {"use_external/enabled": True, "use_external/path": res(out)}
            old = gltf.parent / f"{mat['name']}_foliage.tres"
            if old.exists():
                old.unlink()  # replaced by *_var.tres
        imp = gltf.with_suffix(".gltf.import")
        if not subs or not imp.exists():
            continue
        body = json.dumps({"materials": subs}, indent=1)
        text = imp.read_text()
        text = re.sub(r"_subresources=\{.*?\n\}\n|_subresources=\{\}\n", "", text, flags=re.S)
        text = text.replace("[params]\n", "[params]\n\n_subresources=" + body + "\n", 1)
        imp.write_text(text)
        print(name, "->", ", ".join(subs))


main()
