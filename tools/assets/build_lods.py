"""Blender script: turn the downloaded CC0 Poly Haven plants into light, game-ready .glb files
with LOD0/LOD1/LOD2 meshes for the Terrain3D instancer and the undergrowth scatter.

Run (from the repo root):
  "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b -P tools/assets/build_lods.py

Trees have hundreds of thousands of small leaf cards. Mesh decimation would destroy them,
so each LOD keeps a random share of whole leaves (and twigs) and scales every kept leaf up
around its own centre, which keeps the canopy about as full. Trunks use normal decimation.
Blended leaves become alpha-scissor (cheaper, sorts correctly).
Output: game/assets/plants/<name>/<name>.gltf + .bin + textures/ (meshes named <Name>LOD0.., transforms applied, metres, Y up).
"""
import math
import pathlib
import random

import bmesh
import bpy
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
RAW = ROOT / "tools" / "assets" / "raw"
OUT = ROOT / "game" / "assets" / "plants"
WORK = ROOT / "tools" / "assets" / "lod_build"

# name -> (source asset, kind, per-LOD settings)
# For "tree": (trunk triangle target, leaf keep fraction, twig keep fraction, max leaf scale)
# For "plant": (leaf keep fraction, max leaf scale)
PLANTS = {
    # Leaf coverage is roughly keep * scale^2; keep it a little above 1 so canopies stay full.
    "island_tree_01": ("island_tree_01", "tree", [(9000, 0.11, 0.06, 3.1), (2500, 0.028, 0.012, 6.3), (700, 0.006, 0.0, 13.5), (180, 0.0007, 0.0, 40.0)]),
    "island_tree_02": ("island_tree_02", "tree", [(9000, 0.14, 0.08, 2.8), (2500, 0.035, 0.015, 5.6), (700, 0.008, 0.0, 12.0), (180, 0.001, 0.0, 33.0)]),
    "fern": ("fern_02", "plant", [(1.0, 1.0), (0.45, 1.4), (0.15, 2.4)]),
    "calathea": ("calathea_orbifolia_01", "plant", [(1.0, 1.0), (0.4, 1.5), (0.12, 2.6)]),
    "anthurium": ("anthurium_botany_01", "plant", [(0.4, 1.4), (0.12, 2.4), (0.04, 4.0)]),
}
SEED = 1598


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_joined(asset):
    path = next((RAW / asset).glob("*.gltf"))
    bpy.ops.import_scene.gltf(filepath=str(path))
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    for o in list(bpy.context.scene.objects):
        if o != obj:
            bpy.data.objects.remove(o)
    # Only materials that are see-through in the source glTF (leaves, plant cards) get alpha.
    import json

    source = json.loads(path.read_text())
    cutout = {m["name"] for m in source.get("materials", []) if m.get("alphaMode") in ("MASK", "BLEND")}
    for mat in obj.data.materials:
        if mat and mat.name.split(".")[0] in cutout:
            add_alpha(mat, RAW / asset / "textures")
    return obj


def add_alpha(mat, textures):
    """Poly Haven glTF colour maps are JPEG without alpha: merge in the separate alpha map."""
    pattern = "*leaves_alpha*.png" if mat.name.split(".")[0].endswith("_leaves") else "*alpha*.png"
    alpha_files = sorted(textures.glob(pattern))
    bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if not alpha_files or bsdf is None or not bsdf.inputs["Base Color"].links:
        return
    tex = bsdf.inputs["Base Color"].links[0].from_node
    if tex.type != "TEX_IMAGE":
        return
    alpha = bpy.data.images.load(str(alpha_files[0]))
    diff = tex.image
    w, h = diff.size
    if tuple(alpha.size) != (w, h):
        alpha.scale(w, h)
    rgba = np.empty(w * h * 4, dtype=np.float32)
    diff.pixels.foreach_get(rgba)
    a = np.empty(w * h * 4, dtype=np.float32)
    alpha.pixels.foreach_get(a)
    rgba[3::4] = a[0::4]
    merged = bpy.data.images.new(diff.name.split(".")[0] + "_rgba", w, h, alpha=True)
    merged.pixels.foreach_set(rgba)
    WORK.mkdir(parents=True, exist_ok=True)
    merged.filepath_raw = str(WORK / f"{merged.name}.png")
    merged.file_format = "PNG"
    merged.save()
    tex.image = merged
    mat.node_tree.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])


def split_by_material(obj):
    """Returns {material index: object} with the faces of each material."""
    parts = {}
    for idx in range(len(obj.data.materials)):
        copy = obj.copy()
        copy.data = obj.data.copy()
        bpy.context.scene.collection.objects.link(copy)
        bm = bmesh.new()
        bm.from_mesh(copy.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index != idx], context="FACES")
        bm.to_mesh(copy.data)
        bm.free()
        if len(copy.data.polygons):
            parts[idx] = copy
        else:
            bpy.data.objects.remove(copy)
    return parts


def island_labels(mesh):
    """Connected-component label for every vertex (leaf cards are separate islands)."""
    nv = len(mesh.vertices)
    loop_v = np.empty(len(mesh.loops), dtype=np.int64)
    mesh.loops.foreach_get("vertex_index", loop_v)
    starts = np.empty(len(mesh.polygons), dtype=np.int64)
    totals = np.empty(len(mesh.polygons), dtype=np.int64)
    mesh.polygons.foreach_get("loop_start", starts)
    mesh.polygons.foreach_get("loop_total", totals)
    poly_of_loop = np.repeat(np.arange(len(starts)), totals)
    labels = np.arange(nv)
    while True:
        poly_min = np.full(len(starts), nv, dtype=np.int64)
        np.minimum.at(poly_min, poly_of_loop, labels[loop_v])
        new = labels.copy()
        np.minimum.at(new, loop_v, poly_min[poly_of_loop])
        new = new[new]  # pointer jumping speeds up convergence
        if np.array_equal(new, labels):
            return labels, loop_v, starts
        labels = new


def thin_islands(obj, keep, max_scale, rng):
    """Keep a random share of islands, scaling each kept one up around its centre."""
    if keep >= 1.0:
        return obj
    mesh = obj.data
    labels, loop_v, starts = island_labels(mesh)
    uniq = np.unique(labels)
    keep_set = uniq[np.array([rng.random() < keep for _ in range(len(uniq))], dtype=bool)]
    if len(keep_set) == 0:
        keep_set = uniq[:1]
    kept_vert = np.isin(labels, keep_set)
    co = np.empty(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    counts = np.bincount(labels, minlength=len(labels)).astype(float)
    centre = np.stack([np.bincount(labels, weights=co[:, k], minlength=len(labels)) for k in range(3)], axis=1)
    centre = centre / np.maximum(counts, 1)[:, None]
    s = min(max_scale, 1.0 / math.sqrt(keep))
    c = centre[labels]
    co = np.where(kept_vert[:, None], c + (co - c) * s, co)
    mesh.vertices.foreach_set("co", co.ravel())
    poly_keep = kept_vert[loop_v[starts]]
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.nonzero(~poly_keep)[0]], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(mesh)
    bm.free()
    return obj


def decimate_to(obj, target_tris):
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    if tris <= target_tris:
        return
    mod = obj.modifiers.new("dec", "DECIMATE")
    mod.ratio = target_tris / tris
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def join(objs, name):
    objs = [o for o in objs if o and len(o.data.polygons)]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    out = bpy.context.view_layer.objects.active
    out.name = name
    out.data.name = name
    return out


def duplicate(obj):
    copy = obj.copy()
    copy.data = obj.data.copy()
    bpy.context.scene.collection.objects.link(copy)
    return copy


def build(name, asset, kind, lods):
    reset()
    rng = random.Random(SEED)
    src = import_joined(asset)
    pretty = "".join(p.capitalize() for p in name.split("_"))
    results = []
    if kind == "tree":
        parts = split_by_material(src)
        names = {i: (m.name if m else "") for i, m in enumerate(src.data.materials)}
        trunk = next(o for i, o in parts.items() if not names[i].endswith(("_leaves", "_branches")))
        leaves = next(o for i, o in parts.items() if names[i].endswith("_leaves"))
        twigs = next((o for i, o in parts.items() if names[i].endswith("_branches")), None)
        for lod, (trunk_tris, leaf_keep, twig_keep, max_scale) in enumerate(lods):
            t = duplicate(trunk)
            decimate_to(t, trunk_tris)
            pieces = [t, thin_islands(duplicate(leaves), leaf_keep, max_scale, rng)]
            if twigs and twig_keep > 0:
                pieces.append(thin_islands(duplicate(twigs), twig_keep, 3.0, rng))
            results.append(join(pieces, f"{pretty}LOD{lod}"))
        for o in [src, trunk, leaves, twigs]:
            if o:
                bpy.data.objects.remove(o)
    else:
        for lod, (keep, max_scale) in enumerate(lods):
            results.append(join([thin_islands(duplicate(src), keep, max_scale, rng)], f"{pretty}LOD{lod}"))
        bpy.data.objects.remove(src)
    for o in results:
        tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        print(f"  {o.name}: {tris} triangles")
    folder = OUT / name
    folder.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(folder / f"{name}.gltf"),
        export_format="GLTF_SEPARATE",
        export_texture_dir="textures",
        use_selection=True,
        export_image_format="AUTO",
        export_apply=True,
        export_yup=True,
    )
    fix_alpha_modes(folder / f"{name}.gltf")


def fix_alpha_modes(gltf_path):
    """Blender 5's glTF exporter writes every material as alphaMode BLEND (slow, sorted
    transparency). Leaves and plant cards need MASK (alpha scissor); bark is OPAQUE."""
    import json

    data = json.loads(gltf_path.read_text())
    images = data.get("images", [])
    textures = data.get("textures", [])
    for mat in data.get("materials", []):
        base = mat.get("pbrMetallicRoughness", {}).get("baseColorTexture")
        uri = ""
        if base is not None:
            uri = images[textures[base["index"]]["source"]].get("uri", "")
        if uri.endswith(".png") and "rgba" in uri:
            mat["alphaMode"] = "MASK"
            mat["alphaCutoff"] = 0.5
        else:
            mat.pop("alphaMode", None)
            mat.pop("alphaCutoff", None)
    gltf_path.write_text(json.dumps(data, indent=1))


def main():
    for name, (asset, kind, lods) in PLANTS.items():
        print(name)
        build(name, asset, kind, lods)


main()
