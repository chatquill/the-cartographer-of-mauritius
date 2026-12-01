"""Blender script: build a procedural coastal palm (our own geometry, CC0 bark from Poly Haven)
with LOD0-LOD3 for the Terrain3D instancer. Poly Haven has no palm models.

Run (from the repo root):
  "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b -P tools/assets/build_palm.py

The frond texture (leaflets on a rachis, with alpha) is drawn here with numpy.
Output: game/assets/plants/palm/palm.gltf (+ .bin, textures/), about 14 m tall, Y up.
"""
import json
import math
import pathlib
import random

import bmesh
import bpy
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
RAW = ROOT / "tools" / "assets" / "raw"
WORK = ROOT / "tools" / "assets" / "lod_build"
OUT = ROOT / "game" / "assets" / "plants" / "palm"
BARK = RAW / "bark_brown_02"

HEIGHT = 14.0
# per LOD: (trunk radial segments, trunk rings, frond length segments, frond count)
LODS = [(12, 28, 8, 16), (8, 12, 4, 14), (5, 5, 2, 10), (4, 2, 1, 7)]
SEED = 1598


def frond_texture(path, w=1024, h=256):
    """A pinnate frond seen from above: rachis along U, leaflets angled toward the tip."""
    rng = np.random.default_rng(SEED)
    img = np.zeros((h, w, 4), dtype=np.float32)
    ys, xs = np.mgrid[0:h, 0:w]
    u = xs / w
    v = (ys / h - 0.5) * 2.0  # -1..1 across
    alpha = np.zeros((h, w), dtype=np.float32)
    shade = np.zeros((h, w), dtype=np.float32)
    n_leaflets = 46
    for k in range(n_leaflets):
        base = 0.04 + 0.92 * k / n_leaflets
        length = 0.95 * (1.0 - 0.75 * (base - 0.04) / 0.92) ** 0.6  # shorter toward the tip
        for side in (-1, 1):
            slope = 0.32 + rng.normal(0, 0.03)  # leaflets sweep toward the tip
            t = np.clip(np.abs(v) / max(length, 0.05), 0, 1)
            centre_u = base + slope * np.abs(v) * 0.25
            width = 0.006 * (1.0 - t) ** 0.7 + 0.0015
            inside = (np.sign(v) == side) & (np.abs(v) <= length) & (np.abs(u - centre_u) < width)
            alpha = np.maximum(alpha, inside.astype(np.float32))
            shade = np.where(inside, 1.0 - 0.35 * np.abs(u - centre_u) / width, shade)
    rachis = np.abs(v) < 0.025
    alpha = np.maximum(alpha, rachis.astype(np.float32))
    green = np.array([0.20, 0.36, 0.10])
    tip_yellow = np.array([0.38, 0.42, 0.14])
    col = green[None, None, :] * (1 - u[..., None] * 0.3) + tip_yellow[None, None, :] * (u[..., None] * 0.3)
    col = col * (0.75 + 0.35 * shade[..., None])
    col = np.where(rachis[..., None], np.array([0.45, 0.42, 0.22]), col)
    img[..., :3] = col
    img[..., 3] = alpha
    image = bpy.data.images.new("palm_frond_rgba", w, h, alpha=True)
    image.pixels.foreach_set(img[::-1].ravel())
    image.filepath_raw = str(path)
    image.file_format = "PNG"
    image.save()
    return image


def material_frond(image):
    mat = bpy.data.materials.new("palm_frond")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = image
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    bsdf.inputs["Roughness"].default_value = 0.55
    return mat


def material_bark():
    mat = bpy.data.materials.new("palm_bark")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    diff = next(BARK.glob("*diff*"))
    nor = next(BARK.glob("*nor_gl*"))
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(diff))
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    ntex = nt.nodes.new("ShaderNodeTexImage")
    ntex.image = bpy.data.images.load(str(nor))
    ntex.image.colorspace_settings.name = "Non-Color"
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(ntex.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.9
    return mat


def trunk_point(t):
    """Centre of the trunk at height fraction t: a lean toward +X with a slight S curve."""
    lean = 1.6 * t ** 1.6 - 0.35 * math.sin(t * math.pi)
    return (lean, -0.2 * math.sin(t * math.pi * 1.3), HEIGHT * t)


def build_trunk(bm, radial, rings, uv_layer):
    verts = []
    for r in range(rings + 1):
        t = r / rings
        cx, cy, cz = trunk_point(t)
        radius = 0.17 + 0.08 * (1 - t) + 0.22 * max(0.0, 0.08 - t) / 0.08  # base flare
        ring = []
        for s in range(radial + 1):
            a = 2 * math.pi * s / radial
            ring.append(bm.verts.new((cx + radius * math.cos(a), cy + radius * math.sin(a), cz)))
        verts.append(ring)
    for r in range(rings):
        for s in range(radial):
            f = bm.faces.new((verts[r][s], verts[r][s + 1], verts[r + 1][s + 1], verts[r + 1][s]))
            f.material_index = 0
            for loop, (uu, vv) in zip(f.loops, ((s, r), (s + 1, r), (s + 1, r + 1), (s, r + 1))):
                loop[uv_layer].uv = (uu / radial, vv * HEIGHT / rings / 1.5)


def build_frond(bm, uv_layer, top, yaw, pitch, length, droop, segments, rng):
    """A frond as a strip with a shallow V fold, arching under its own weight."""
    half_w = 0.95 * length / 5.0
    fold = 0.35
    cols = []
    x, z = 0.0, 0.0
    angle = pitch
    step = length / segments
    pts = []
    for i in range(segments + 1):
        pts.append((x, z))
        angle -= droop / segments
        x += step * math.cos(angle)
        z += step * math.sin(angle)
    cy, sy = math.cos(yaw), math.sin(yaw)
    for i, (px, pz) in enumerate(pts):
        row = []
        taper = 1.0 - 0.6 * (i / segments) ** 1.5
        for side in (-1.0, 0.0, 1.0):
            lx = px
            ly = side * half_w * taper
            lz = pz + abs(side) * fold * half_w * taper
            wx = top[0] + lx * cy - ly * sy
            wy = top[1] + lx * sy + ly * cy
            row.append(bm.verts.new((wx, wy, top[2] + lz)))
        cols.append(row)
    for i in range(segments):
        for j in range(2):
            f = bm.faces.new((cols[i][j], cols[i + 1][j], cols[i + 1][j + 1], cols[i][j + 1]))
            f.material_index = 1
            for loop, (uu, vv) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                loop[uv_layer].uv = (uu / segments, vv / 2.0)


def build_lod(lod, mats):
    radial, rings, seg, count = LODS[lod]
    rng = random.Random(SEED)
    mesh = bpy.data.meshes.new(f"PalmLOD{lod}")
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new()
    build_trunk(bm, radial, rings, uv)
    top = trunk_point(1.0)
    for k in range(count):
        yaw = 2 * math.pi * k / count + rng.uniform(-0.2, 0.2)
        dead = k % 5 == 4 and lod < 3
        pitch = math.radians(rng.uniform(-55, -35) if dead else rng.uniform(5, 55))
        length = rng.uniform(4.2, 5.4)
        droop = math.radians(80 if dead else rng.uniform(35, 70))
        build_frond(bm, uv, top, yaw, pitch, length, droop, seg, rng)
    bm.to_mesh(mesh)
    bm.free()
    for m in mats:
        mesh.materials.append(m)
    obj = bpy.data.objects.new(f"PalmLOD{lod}", mesh)
    bpy.context.scene.collection.objects.link(obj)
    tris = sum(len(p.vertices) - 2 for p in mesh.polygons)
    print(f"  PalmLOD{lod}: {tris} triangles")
    return obj


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    WORK.mkdir(parents=True, exist_ok=True)
    frond = frond_texture(WORK / "palm_frond_rgba.png")
    mats = [material_bark(), material_frond(frond)]
    for lod in range(len(LODS)):
        build_lod(lod, mats)
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / "palm.gltf"),
        export_format="GLTF_SEPARATE",
        export_texture_dir="textures",
        use_selection=True,
        export_image_format="AUTO",
        export_yup=True,
    )
    path = OUT / "palm.gltf"
    data = json.loads(path.read_text())
    for mat in data["materials"]:
        if mat["name"] == "palm_frond":
            mat["alphaMode"] = "MASK"
            mat["alphaCutoff"] = 0.5
            mat["doubleSided"] = True
        else:
            mat.pop("alphaMode", None)
    path.write_text(json.dumps(data, indent=1))


main()
