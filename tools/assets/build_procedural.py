"""Blender script: procedural plants that have no CC0 model (our own geometry and textures,
CC0 bark from Poly Haven): a pandanus (vacoas) with stilt roots and a tree fern.

Run (from the repo root):
  "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b -P tools/assets/build_procedural.py

Output: game/assets/plants/<name>/<name>.gltf with LOD0-LOD3 meshes (Y up, metres).
"""
import json
import math
import pathlib
import random
import sys

import bmesh
import bpy
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "assets"))
RAW = ROOT / "tools" / "assets" / "raw"
WORK = ROOT / "tools" / "assets" / "lod_build"
OUT = ROOT / "game" / "assets" / "plants"
BARK = RAW / "bark_brown_02"
SEED = 1598


# ---------- textures ----------

def save_rgba(name, rgba):
    h, w, _ = rgba.shape
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.pixels.foreach_set(rgba[::-1].astype(np.float32).ravel())
    WORK.mkdir(parents=True, exist_ok=True)
    img.filepath_raw = str(WORK / f"{name}.png")
    img.file_format = "PNG"
    img.save()
    return img


def strap_leaf_texture():
    """Pandanus leaf: long strap, lighter midrib, fine spines on the edges, drying tip."""
    w, h = 64, 512
    ys, xs = np.mgrid[0:h, 0:w]
    u = (xs / w - 0.5) * 2.0
    v = ys / h  # 0 base .. 1 tip
    width = 0.85 * (1.0 - v ** 3)
    serr = 0.06 * (np.sin(v * 220.0) > 0.6)
    alpha = (np.abs(u) < width + serr * (np.abs(u) > width - 0.1)).astype(np.float32)
    green = np.array([0.18, 0.34, 0.12])
    dry = np.array([0.45, 0.4, 0.22])
    col = green + (dry - green) * np.clip((v - 0.85) * 6, 0, 1)[..., None]
    col = col * (0.85 + 0.25 * np.abs(u)[..., None])
    midrib = np.abs(u) < 0.06
    col[midrib] = col[midrib] * 1.25
    col = col * (0.92 + 0.08 * np.sin(u * 40.0))[..., None]  # parallel veins
    return save_rgba("pandanus_leaf_rgba", np.dstack([col, alpha]))


def fern_frond_texture():
    """Tree fern frond seen from above: rachis along U, pinnae with many pinnules."""
    rng = np.random.default_rng(SEED)
    w, h = 1024, 384
    ys, xs = np.mgrid[0:h, 0:w]
    u = xs / w
    v = (ys / h - 0.5) * 2.0
    alpha = np.zeros((h, w), dtype=np.float32)
    for k in range(40):
        base = 0.05 + 0.9 * k / 40
        length = 0.95 * math.sin(math.pi * (0.15 + 0.85 * base)) ** 0.8
        for side in (-1, 1):
            along = np.abs(v)
            centre = base + 0.12 * along
            # pinnules: a saw-tooth outline along each pinna
            width = (0.008 + 0.006 * (np.sin(along * 90.0 + rng.uniform(0, 6)) > 0)) * (1 - along / max(length, 0.05))
            inside = (np.sign(v) == side) & (along <= length) & (np.abs(u - centre) < width)
            alpha = np.maximum(alpha, inside.astype(np.float32))
    rachis = np.abs(v) < 0.02
    alpha = np.maximum(alpha, rachis.astype(np.float32))
    col = np.array([0.22, 0.42, 0.14])[None, None, :] * (0.8 + 0.3 * (1 - u))[..., None]
    col = np.where(rachis[..., None], np.array([0.3, 0.26, 0.16]), col)
    return save_rgba("tree_fern_frond_rgba", np.dstack([col, alpha]))


# ---------- materials ----------

def mat_image(name, image, alpha):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = image
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if alpha:
        nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    bsdf.inputs["Roughness"].default_value = 0.6
    return mat


def mat_bark(name, tint=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(next(BARK.glob("*diff*"))))
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    ntex = nt.nodes.new("ShaderNodeTexImage")
    ntex.image = bpy.data.images.load(str(next(BARK.glob("*nor_gl*"))))
    ntex.image.colorspace_settings.name = "Non-Color"
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(ntex.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.92
    return mat


# ---------- geometry helpers ----------

def tube(bm, uv, path, radii, radial, mat_index):
    """A tube along a list of points with per-point radius."""
    rings = []
    for i, (p, r) in enumerate(zip(path, radii)):
        a = np.array(path[min(i + 1, len(path) - 1)]) - np.array(path[max(i - 1, 0)])
        a = a / (np.linalg.norm(a) + 1e-9)
        ref = np.array([0, 0, 1.0]) if abs(a[2]) < 0.9 else np.array([1.0, 0, 0])
        b1 = np.cross(a, ref)
        b1 /= np.linalg.norm(b1)
        b2 = np.cross(a, b1)
        ring = []
        for s in range(radial + 1):
            ang = 2 * math.pi * s / radial
            q = np.array(p) + r * (math.cos(ang) * b1 + math.sin(ang) * b2)
            ring.append(bm.verts.new(q.tolist()))
        rings.append(ring)
    length = 0.0
    for i in range(len(rings) - 1):
        seg = float(np.linalg.norm(np.array(path[i + 1]) - np.array(path[i])))
        for s in range(radial):
            f = bm.faces.new((rings[i][s], rings[i][s + 1], rings[i + 1][s + 1], rings[i + 1][s]))
            f.material_index = mat_index
            for loop, (uu, vv) in zip(f.loops, ((s, length), (s + 1, length), (s + 1, length + seg), (s, length + seg))):
                loop[uv].uv = (uu / radial, vv / 1.5)
        length += seg


def card_strip(bm, uv, start, direction, up, length, width, droop, segments, mat_index, fold=0.0):
    """A leaf/frond strip from `start` along `direction`, bending down by `droop` radians."""
    d = np.array(direction, float)
    d /= np.linalg.norm(d)
    side = np.cross(d, np.array(up, float))
    side /= np.linalg.norm(side) + 1e-9
    pitch = math.asin(max(-1.0, min(1.0, d[2])))
    flat = np.array([d[0], d[1], 0.0])
    flat /= np.linalg.norm(flat) + 1e-9
    pts = []
    p = np.array(start, float)
    for i in range(segments + 1):
        pts.append(p.copy())
        ang = pitch - droop * (i + 1) / segments
        p = p + (length / segments) * (math.cos(ang) * flat + np.array([0, 0, math.sin(ang)]))
    rows = []
    for i, c in enumerate(pts):
        t = i / segments
        w = width * (1.0 - 0.5 * t)
        row = [bm.verts.new((c + s_ * w * side + np.array([0, 0, abs(s_) * fold * w])).tolist()) for s_ in (-1.0, 0.0, 1.0)]
        rows.append(row)
    for i in range(segments):
        for j in range(2):
            f = bm.faces.new((rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]))
            f.material_index = mat_index
            for loop, (uu, vv) in zip(f.loops, ((j / 2, i / segments), (j / 2, (i + 1) / segments), ((j + 1) / 2, (i + 1) / segments), ((j + 1) / 2, i / segments))):
                loop[uv].uv = (uu, vv)


def finish(bm, name, mats):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for m in mats:
        mesh.materials.append(m)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    print(f"  {name}: {sum(len(p.vertices) - 2 for p in mesh.polygons)} triangles")
    return obj


# ---------- plants ----------

def pandanus_lod(lod, mats):
    """Vacoas: stilt roots, a forked trunk 5-7 m, spiral rosettes of strap leaves."""
    radial = [8, 6, 4, 3][lod]
    leaves_per = [26, 14, 8, 4][lod]
    seg = [5, 3, 2, 1][lod]
    rng = random.Random(SEED)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new()
    trunk_top = (0.2, 0.0, 4.2)
    tube(bm, uv, [(0, 0, 0.9), (0.08, 0, 2.5), trunk_top], [0.16, 0.14, 0.12], radial, 0)
    if lod < 3:
        for k in range(7 if lod == 0 else 4):  # stilt roots
            a = 2 * math.pi * k / 7 + rng.uniform(-0.2, 0.2)
            foot = (1.1 * math.cos(a), 1.1 * math.sin(a), -0.2)
            mid = (0.5 * math.cos(a), 0.5 * math.sin(a), 0.9)
            tube(bm, uv, [(0.12 * math.cos(a), 0.12 * math.sin(a), 1.9), mid, foot], [0.06, 0.05, 0.04], max(3, radial - 3), 0)
    tips = []
    for b in range(3):  # branches
        a = 2 * math.pi * b / 3 + 0.4
        tip = (trunk_top[0] + 1.4 * math.cos(a), trunk_top[1] + 1.4 * math.sin(a), trunk_top[2] + 1.6 + 0.4 * b)
        tube(bm, uv, [trunk_top, ((trunk_top[0] + tip[0]) / 2, (trunk_top[1] + tip[1]) / 2, tip[2] - 0.4), tip], [0.11, 0.09, 0.08], radial, 0)
        tips.append(tip)
    for tip in tips:
        for k in range(leaves_per):
            a = k * 2.4 + rng.uniform(-0.1, 0.1)  # spiral
            up_angle = rng.uniform(0.2, 1.0)
            d = (math.cos(a) * math.cos(up_angle), math.sin(a) * math.cos(up_angle), math.sin(up_angle))
            card_strip(bm, uv, tip, d, (0, 0, 1), rng.uniform(1.2, 1.8), 0.07, rng.uniform(0.9, 1.6), seg, 1, fold=0.3)
    return finish(bm, f"PandanusLOD{lod}", mats)


def tree_fern_lod(lod, mats):
    """Cyathea-like tree fern: slender trunk 4 m, crown of 12 arching fronds 2.6 m."""
    radial = [8, 6, 4, 3][lod]
    fronds = [14, 11, 8, 6][lod]
    seg = [6, 3, 2, 1][lod]
    rng = random.Random(SEED + 1)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new()
    top = (0.25, 0.1, 4.0)
    tube(bm, uv, [(0, 0, -0.1), (0.1, 0.05, 2.0), top], [0.16, 0.12, 0.11], radial, 0)
    for k in range(fronds):
        a = 2 * math.pi * k / fronds + rng.uniform(-0.15, 0.15)
        up_angle = rng.uniform(0.35, 0.9)
        d = (math.cos(a) * math.cos(up_angle), math.sin(a) * math.cos(up_angle), math.sin(up_angle))
        card_strip(bm, uv, top, d, (0, 0, 1), rng.uniform(2.2, 2.9), 0.55, rng.uniform(0.9, 1.4), seg, 1, fold=0.15)
    return finish(bm, f"TreeFernLOD{lod}", mats)


HERO_LIFT = 3.3  # height of the trunk base above the ground: the hollow under the roots


def hero_roots_lod(lod, mats):
    """Strangler-fig style root cage: thick roots arch from the trunk (lifted HERO_LIFT m)
    down to the ground in a ring, leaving a walk-in hollow underneath, plus a root plate
    closing the hollow's ceiling. Collision in Godot is a trimesh of LOD0."""
    radial = [10, 6, 4][lod]
    seg = [10, 5, 3][lod]
    rng = random.Random(SEED + 7)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new()
    roots = 9
    for k in range(roots):
        a = 2 * math.pi * k / roots + rng.uniform(-0.12, 0.12)
        out = rng.uniform(4.0, 5.0)
        lean = rng.uniform(-0.2, 0.2)
        pts, radii = [], []
        for i in range(seg + 1):
            t = i / seg
            r = 0.8 + (out - 0.8) * (1 - (1 - t) ** 2)
            z = HERO_LIFT + 0.4 - (HERO_LIFT + 0.7) * t ** 1.6
            aa = a + lean * t
            pts.append((r * math.cos(aa), r * math.sin(aa), z))
            radii.append(0.42 - 0.24 * t)
        tube(bm, uv, pts, radii, radial, 0)
        if lod == 0 and k % 2 == 0:  # thinner secondary roots between the big ones
            b = a + math.pi / roots
            sp = [(0.7 * math.cos(b), 0.7 * math.sin(b), HERO_LIFT), (2.2 * math.cos(b), 2.2 * math.sin(b), HERO_LIFT - 0.4),
                  (3.4 * math.cos(b), 3.4 * math.sin(b), 1.0), (3.9 * math.cos(b), 3.9 * math.sin(b), -0.3)]
            tube(bm, uv, sp, [0.2, 0.16, 0.12, 0.1], 6, 0)
    # trunk column down into the root plate, closed underneath
    tube(bm, uv, [(0, 0, HERO_LIFT - 0.3), (0, 0, HERO_LIFT + 1.5)], [1.15, 0.9], radial + 4, 0)
    centre = bm.verts.new((0, 0, HERO_LIFT - 0.55))
    ring = [bm.verts.new((1.15 * math.cos(2 * math.pi * s / (radial + 4)), 1.15 * math.sin(2 * math.pi * s / (radial + 4)), HERO_LIFT - 0.3)) for s in range(radial + 4)]
    for s in range(len(ring)):
        f = bm.faces.new((centre, ring[(s + 1) % len(ring)], ring[s]))
        f.material_index = 0
    return finish(bm, f"HeroRootsLOD{lod}", mats)


def export(name, objs, cutout_materials):
    folder = OUT / name
    folder.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(folder / f"{name}.gltf"),
        export_format="GLTF_SEPARATE",
        export_texture_dir="textures",
        use_selection=True,
        export_image_format="AUTO",
        export_yup=True,
    )
    path = folder / f"{name}.gltf"
    data = json.loads(path.read_text())
    for mat in data["materials"]:
        if mat["name"] in cutout_materials:
            mat["alphaMode"] = "MASK"
            mat["alphaCutoff"] = 0.5
            mat["doubleSided"] = True
        else:
            mat.pop("alphaMode", None)
    path.write_text(json.dumps(data, indent=1))


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bark = mat_bark("plant_bark")
    leaf = mat_image("pandanus_leaf", strap_leaf_texture(), True)
    print("pandanus")
    export("pandanus", [pandanus_lod(i, [bark, leaf]) for i in range(4)], {"pandanus_leaf"})
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bark = mat_bark("fern_trunk")
    frond = mat_image("tree_fern_frond", fern_frond_texture(), True)
    print("tree_fern")
    export("tree_fern", [tree_fern_lod(i, [bark, frond]) for i in range(4)], {"tree_fern_frond"})
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bark = mat_bark("hero_root_bark")
    print("hero_roots")
    export("hero_roots", [hero_roots_lod(i, [bark]) for i in range(3)], set())


main()
