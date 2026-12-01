"""Blender script: build, rig, animate and export the apprentice cartographer.

Run from the repo root:
  "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b -P tools/character/build_apprentice.py
Optional preview renders (for checking the model without Godot):
  ... -P tools/character/build_apprentice.py -- --preview <folder>

Output: game/player/model/apprentice.glb with one skinned mesh, a humanoid armature and the
looping animations idle, walk, run, sketch. Glb faces -Z in Godot (+Y in Blender).
"""
import math
import pathlib
import sys

import bmesh
import bpy
from mathutils import Euler, Vector

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import apprentice_anims as anims  # noqa: E402
import apprentice_body as body  # noqa: E402
from mesh_kit import MeshKit  # noqa: E402

ROOT = HERE.parents[1]
OUT = ROOT / "game" / "player" / "model" / "apprentice.glb"

# name -> (sRGB colour, roughness). Muted, period-plausible dyes: russet wool, undyed hose.
PALETTE = {
    "skin": ((0.78, 0.57, 0.44), 0.65),
    "hair": ((0.24, 0.16, 0.10), 0.85),
    "dark": ((0.08, 0.06, 0.05), 0.4),
    "linen": ((0.80, 0.77, 0.68), 0.9),
    "doublet": ((0.47, 0.28, 0.17), 0.85),
    "breeches": ((0.27, 0.29, 0.25), 0.9),
    "hose": ((0.47, 0.43, 0.36), 0.95),
    "leather": ((0.28, 0.18, 0.11), 0.6),
    "satchel": ((0.50, 0.34, 0.20), 0.65),
    "felt": ((0.22, 0.19, 0.16), 0.95),
    "brass": ((0.66, 0.54, 0.30), 0.4),
    "parchment": ((0.86, 0.78, 0.60), 0.9),
    "paper": ((0.92, 0.88, 0.76), 0.9),
    "book": ((0.26, 0.16, 0.10), 0.7),
    "cord": ((0.55, 0.16, 0.12), 0.8),
    "charcoal": ((0.10, 0.09, 0.08), 0.8),
}


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def make_armature():
    data = bpy.data.armatures.new("ApprenticeRig")
    obj = bpy.data.objects.new("Apprentice", data)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    js = body.joints()
    for name, (head, tail, _) in js.items():
        eb = data.edit_bones.new(name)
        eb.head, eb.tail = head, tail
        eb.use_deform = True
    for name, (_, _, parent) in js.items():
        if parent:
            data.edit_bones[name].parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in obj.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return obj


def apply_pose(rig, pose):
    for pb in rig.pose.bones:
        rest = pb.bone.matrix_local.to_3x3()
        e = pose.get(pb.name, (0, 0, 0))
        r = Euler([math.radians(a) for a in e], "XYZ").to_matrix()
        pb.rotation_quaternion = (rest.inverted() @ r @ rest).to_quaternion()
        pb.location = (0, 0, 0)
        hidden = pb.name in body.PROP_BONES and pb.name not in pose.get("_shown", ("prop_bag_book",))
        if pb.name == "prop_bag_book":
            hidden = "prop_book" in pose.get("_shown", ())
        pb.scale = (0.001,) * 3 if hidden else (1, 1, 1)
    hips = rig.pose.bones["hips"]
    hips.location = hips.bone.matrix_local.to_3x3().inverted() @ Vector(pose.get("_hips_loc", (0, 0, 0)))
    bpy.context.view_layer.update()


def _search_arm(rig, side, error):
    """Coarse grid, then coordinate descent, over one arm's angles in the sketch pose."""
    store = anims.SKETCH_LEFT if side == ".L" else anims.SKETCH_RIGHT
    names = ("upper_arm" + side, "forearm" + side, "hand" + side)

    def score(x):
        store.update({names[0]: (x[0], x[1], x[2]), names[1]: (x[3], 0, x[4]), names[2]: (x[5], 0, x[6])})
        apply_pose(rig, anims.sketch_base())
        return error()

    best = None
    for ux in range(10, 91, 10):
        for uy in range(-40, 61, 10):
            for fx in range(30, 141, 15):
                x = [ux, uy, 0, fx, 0, -15, 0]
                e = score(x)
                if best is None or e < best[0]:
                    best = (e, x)
    err, x = best
    limits = [(5, 100), (-50, 70), (-40, 40), (0, 145), (-60, 60), (-70, 40), (-40, 40)]
    for step in (8, 4, 2, 1):
        improved = True
        while improved:
            improved = False
            for i in range(len(x)):
                for d in (step, -step):
                    y = list(x)
                    y[i] = max(limits[i][0], min(limits[i][1], y[i] + d))
                    e = score(y)
                    if e < err - 1e-5:
                        err, x, improved = e, y, True
    score(x)
    print(f"APPRENTICE sketch arm {side}: {x} miss={err * 100:.1f} cm")


def aim_arms(rig):
    """Left wrist holds the book in front of the chest; the pencil tip lands on the right page."""
    bones = rig.pose.bones
    _search_arm(rig, ".L", lambda: (bones["hand.L"].matrix.translation - body.BOOK_WRIST).length)

    def right_error():
        tip = body.pencil_ends(bones["hand.R"].matrix)[1]
        miss = (tip - body.right_page_point(bones["hand.L"].matrix)).length
        elbow = bones["forearm.R"].matrix.translation
        # Keep the elbow out to the side and in front of the back, not folded behind the torso.
        return miss + max(0.0, 0.17 - elbow.x) + max(0.0, 0.03 - elbow.y)

    _search_arm(rig, ".R", right_error)


def held_prop_frames(rig):
    apply_pose(rig, anims.sketch_base())
    out = {}
    for name in ("hand.L", "hand.R"):
        pb = rig.pose.bones[name]
        out[name] = (pb.matrix.copy(), pb.bone.matrix_local.copy())
    apply_pose(rig, {})
    return out


def make_materials():
    mats = {}
    for name, (rgb, rough) in PALETTE.items():
        m = bpy.data.materials.new(name)
        lin = tuple(srgb_to_linear(c) for c in rgb) + (1.0,)
        m.diffuse_color = lin
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = lin
        bsdf.inputs["Roughness"].default_value = rough
        mats[name] = m
    return mats


def make_mesh(kit, rig):
    me = bpy.data.meshes.new("ApprenticeMesh")
    me.from_pydata([tuple(v) for v in kit.verts], [], kit.faces)
    mats = make_materials()
    for name in kit.materials:
        me.materials.append(mats[name])
    for poly, m, flat in zip(me.polygons, kit.face_mats, kit.face_flat):
        poly.material_index = m
        poly.use_smooth = not flat
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new("ApprenticeBody", me)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = rig
    segs = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in rig.data.bones}
    weights = kit.weights(segs)
    groups = {name: obj.vertex_groups.new(name=name) for name in segs}
    for i, wmap in enumerate(weights):
        for b, w in wmap.items():
            groups[b].add([i], w, "REPLACE")
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = rig
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    print(f"APPRENTICE mesh: {len(me.vertices)} vertices, {tris} triangles")
    return obj


def make_actions(rig):
    rig.animation_data_create()
    scene = bpy.context.scene
    scene.render.fps = anims.FPS
    for name, (frames, fn) in anims.ANIMATIONS.items():
        action = bpy.data.actions.new(name)
        rig.animation_data.action = action
        prev = {}
        for f in range(frames + 1):
            apply_pose(rig, fn((f % frames) / frames))
            for pb in rig.pose.bones:
                q = pb.rotation_quaternion.copy()
                if pb.name in prev:
                    q.make_compatible(prev[pb.name])
                pb.rotation_quaternion = q
                prev[pb.name] = q
                pb.keyframe_insert("rotation_quaternion", frame=f)
                pb.keyframe_insert("scale", frame=f)
                if pb.name == "hips":
                    pb.keyframe_insert("location", frame=f)
        track = rig.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 0, action)
        rig.animation_data.action = None
    apply_pose(rig, {})


def export():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT), export_format="GLB", export_animations=True,
        export_animation_mode="NLA_TRACKS", export_def_bones=False, export_morph=False)
    print(f"APPRENTICE exported {OUT}")


def render_previews(rig, folder):
    folder = pathlib.Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    rig.animation_data.use_nla = False  # pose by hand below, not from the NLA tracks
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_shadows = True
    scene.render.resolution_x, scene.render.resolution_y = 600, 800
    world = bpy.data.worlds.new("bg")
    world.color = (0.55, 0.6, 0.65)
    scene.world = world
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.lens = 70
    shots = [("idle", 0, 0), ("idle", 0, 180), ("idle", 0, 90), ("walk", 7, 60), ("run", 5, 90),
             ("sketch", 10, 30), ("sketch", 10, 110)]
    for anim, frame, yaw in shots:
        fn = anims.ANIMATIONS[anim][1]
        apply_pose(rig, fn(frame / anims.ANIMATIONS[anim][0]))
        a = math.radians(yaw)
        cam.location = (3.6 * math.sin(a), 3.6 * math.cos(a), 1.0)
        cam.rotation_euler = (math.radians(90), 0, math.radians(180) - a)
        scene.render.filepath = str(folder / f"{anim}_{yaw}.png")
        bpy.ops.render.render(write_still=True)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rig = make_armature()
    aim_arms(rig)
    frames = held_prop_frames(rig)
    kit = MeshKit()
    body.build_body(kit)
    body.build_held_props(kit, frames["hand.L"], frames["hand.R"])
    make_mesh(kit, rig)
    make_actions(rig)
    export()
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--preview" in argv:
        render_previews(rig, argv[argv.index("--preview") + 1])


main()
