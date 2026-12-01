"""Joints and clothed body of the apprentice (slim, about 17, 1.70 m, 1590s Dutch working clothes).

Blender coordinates: metres, Z up, facing +Y, right hand at +X. Side s = +1 right, -1 left.
"""
from mathutils import Matrix, Vector

V = Vector

# bone -> (head, tail, parent). Deform bones first; prop bones carry held/stowed items.
def joints():
    j = {
        "root": (V((0, 0, 0)), V((0, 0.15, 0)), None),
        "hips": (V((0, 0, 0.92)), V((0, 0, 1.05)), "root"),
        "spine": (V((0, 0, 1.05)), V((0, 0, 1.22)), "hips"),
        "chest": (V((0, 0, 1.22)), V((0, 0, 1.40)), "spine"),
        "neck": (V((0, 0, 1.40)), V((0, 0.01, 1.50)), "chest"),
        "head": (V((0, 0.01, 1.50)), V((0, 0.01, 1.70)), "neck"),
    }
    for s, sfx in ((1, ".R"), (-1, ".L")):
        j["upper_arm" + sfx] = (V((s * 0.185, 0, 1.40)), V((s * 0.21, -0.01, 1.11)), "chest")
        j["forearm" + sfx] = (V((s * 0.21, -0.01, 1.11)), V((s * 0.232, 0.0, 0.86)), "upper_arm" + sfx)
        j["hand" + sfx] = (V((s * 0.232, 0.0, 0.86)), V((s * 0.24, 0.008, 0.72)), "forearm" + sfx)
        j["thigh" + sfx] = (V((s * 0.09, 0, 0.92)), V((s * 0.095, 0.005, 0.50)), "hips")
        j["shin" + sfx] = (V((s * 0.095, 0.005, 0.50)), V((s * 0.095, -0.01, 0.085)), "thigh" + sfx)
        j["foot" + sfx] = (V((s * 0.095, -0.01, 0.085)), V((s * 0.10, 0.15, 0.03)), "shin" + sfx)
    j["prop_book"] = (V((-0.24, 0.008, 0.72)), V((-0.24, 0.008, 0.67)), "hand.L")
    j["prop_pencil"] = (V((0.24, 0.008, 0.72)), V((0.24, 0.008, 0.67)), "hand.R")
    j["prop_bag_book"] = (V((-0.13, -0.17, 1.05)), V((-0.13, -0.17, 1.12)), "hips")
    return j


PROP_BONES = ("prop_book", "prop_pencil", "prop_bag_book")

# Torso (doublet) cross-sections: z, half-width, half-depth, forward offset.
TORSO = [
    (0.84, 0.168, 0.118, 0.0),
    (0.90, 0.152, 0.108, 0.0),
    (0.96, 0.145, 0.100, 0.0),
    (1.06, 0.148, 0.100, 0.004),
    (1.16, 0.158, 0.106, 0.008),
    (1.26, 0.170, 0.110, 0.010),
    (1.34, 0.174, 0.104, 0.006),
    (1.40, 0.150, 0.090, 0.0),
    (1.44, 0.070, 0.060, 0.0),
]


def torso_at(z):
    """Interpolated (rx, ry, y_offset) of the doublet at height z."""
    for a, b in zip(TORSO, TORSO[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * t for i in (1, 2, 3))
    edge = TORSO[0] if z < TORSO[0][0] else TORSO[-1]
    return edge[1], edge[2], edge[3]


def on_torso(x, z, front, lift=0.012):
    rx, ry, oy = torso_at(z)
    f = max(0.0, 1.0 - (x / rx) ** 2) if abs(x) < rx else 0.0
    return V((x, oy + front * (ry * f ** 0.5 + lift), z))


def build_body(kit):
    _head(kit)
    _torso(kit)
    for s, sfx in ((1, ".R"), (-1, ".L")):
        _arm(kit, s, sfx)
        _leg(kit, s, sfx)
    _satchel(kit)


def _head(kit):
    hb = ["head"]
    kit.ellipsoid((0, 0.005, 1.585), (0.080, 0.093, 0.110), "skin", hb, seg=20, rings=13)
    kit.ellipsoid((0, 0.035, 1.515), (0.058, 0.062, 0.048), "skin", hb, seg=12, rings=7)  # jaw
    kit.ellipsoid((0, 0.096, 1.567), (0.013, 0.02, 0.026), "skin", hb, seg=8, rings=5)  # nose
    for s in (1, -1):
        kit.ellipsoid((s * 0.081, 0.0, 1.575), (0.012, 0.024, 0.031), "skin", hb, seg=8, rings=5)
        kit.ellipsoid((s * 0.031, 0.086, 1.600), (0.011, 0.006, 0.007), "dark", hb, seg=8, rings=4)
        kit.box((s * 0.031, 0.089, 1.622), (0.03, 0.008, 0.007), "hair", hb)

    def hair_keep(v):
        return v.z > 1.645 or (v.y < 0.04 and v.z > 1.535 - 0.4 * max(0.0, -v.y))

    kit.ellipsoid((0, -0.008, 1.598), (0.087, 0.101, 0.114), "hair", hb, seg=20, rings=13, keep=hair_keep)
    # Wide-brimmed felt hat: brim droops a little, low rounded crown, leather band.
    hat = [(0.102, 0.0), (0.16, -0.008), (0.212, -0.026), (0.216, -0.017), (0.165, 0.004),
           (0.104, 0.012), (0.098, 0.09), (0.085, 0.118), (0.05, 0.128), (0.0, 0.13)]
    tilt = Matrix.Rotation(-0.08, 3, "X")
    kit.lathe(hat, (0, -0.005, 1.652), "felt", hb, seg=32, scale=(1.0, 1.05), matrix=tilt)
    kit.lathe([(0.1035, 0.012), (0.1005, 0.035)], (0, -0.005, 1.652), "leather", hb, seg=32,
              scale=(1.0, 1.05), matrix=tilt)
    kit.loft([((0, -0.004, 1.38), 0.048, 0.046), ((0, 0.004, 1.47), 0.044, 0.044),
              ((0, 0.01, 1.52), 0.042, 0.042)], "skin", ["chest", "neck", "head"], seg=10)


def _torso(kit):
    tb = ["hips", "spine", "chest"]
    rings = [((0, oy, z), rx, ry) for z, rx, ry, oy in TORSO]
    kit.loft(rings, "doublet", tb, seg=24, cap_bulge=0.3)
    # Linen shirt collar showing above the doublet.
    kit.loft([((0, 0.0, 1.415), 0.072, 0.064), ((0, 0.004, 1.455), 0.058, 0.054)], "linen",
             ["chest", "neck"], seg=14, caps=(False, False))
    # Leather belt with a brass buckle.
    kit.loft([((0, 0, 0.925), 0.152, 0.110), ((0, 0, 0.955), 0.148, 0.106)], "leather", ["hips"],
             seg=18, caps=(False, False))
    kit.box((0, 0.11, 0.94), (0.035, 0.012, 0.03), "brass", ["hips"])
    # Buttons down the front.
    for i in range(6):
        z = 1.36 - i * 0.07
        _, ry, oy = torso_at(z)
        kit.ellipsoid((0, oy + ry + 0.002, z), (0.008, 0.005, 0.008), "brass", ["chest", "spine"], seg=6, rings=4)


def _arm(kit, s, sfx):
    up, fore, hand = "upper_arm" + sfx, "forearm" + sfx, "hand" + sfx
    # Shoulder wing (rolled band typical of 1590s doublets) hides the sleeve join.
    kit.ellipsoid((s * 0.172, 0, 1.39), (0.05, 0.062, 0.04), "doublet", ["chest"], seg=12, rings=7)
    kit.loft([((s * 0.182, 0, 1.40), 0.056, 0.058), ((s * 0.196, -0.005, 1.25), 0.052, 0.054),
              ((s * 0.21, -0.01, 1.11), 0.045, 0.046), ((s * 0.222, -0.005, 0.98), 0.042, 0.042),
              ((s * 0.231, 0.0, 0.885), 0.037, 0.037)],
             "doublet", ["chest", up, fore], seg=20)
    kit.loft([((s * 0.231, 0.0, 0.895), 0.036, 0.036), ((s * 0.233, 0.0, 0.865), 0.041, 0.041)],
             "linen", [fore, hand], seg=12, caps=(False, True))
    kit.loft([((s * 0.232, 0.0, 0.87), 0.016, 0.028), ((s * 0.236, 0.004, 0.80), 0.017, 0.041),
              ((s * 0.24, 0.008, 0.73), 0.014, 0.036), ((s * 0.241, 0.008, 0.685), 0.008, 0.02)],
             "skin", [fore, hand], seg=12, cap_bulge=0.5)
    kit.loft([((s * 0.228, 0.03, 0.82), 0.011, 0.011), ((s * 0.226, 0.042, 0.77), 0.009, 0.009)],
             "skin", [hand], seg=8, cap_bulge=0.6)


def _leg(kit, s, sfx):
    th, sh, ft = "thigh" + sfx, "shin" + sfx, "foot" + sfx
    # Full Venetian breeches gathered below the knee.
    kit.loft([((s * 0.085, 0, 0.98), 0.105, 0.118), ((s * 0.093, 0, 0.86), 0.108, 0.118),
              ((s * 0.097, 0.004, 0.72), 0.092, 0.1), ((s * 0.097, 0.008, 0.6), 0.072, 0.077),
              ((s * 0.095, 0.008, 0.525), 0.056, 0.058)],
             "breeches", ["hips", th, sh], seg=20)
    kit.loft([((s * 0.095, 0.008, 0.545), 0.06, 0.062), ((s * 0.095, 0.007, 0.515), 0.058, 0.06)],
             "doublet", [th, sh], seg=14, caps=(False, False))  # garter
    # Wool hose.
    kit.loft([((s * 0.095, 0.005, 0.55), 0.048, 0.05), ((s * 0.095, -0.012, 0.38), 0.055, 0.06),
              ((s * 0.095, -0.008, 0.22), 0.037, 0.04), ((s * 0.095, -0.01, 0.10), 0.031, 0.034)],
             "hose", [th, sh, ft], seg=16)
    # Low leather shoe with a round toe.
    shoe = [((s * 0.095, -0.065, 0.045), 0.036, 0.042), ((s * 0.095, -0.03, 0.055), 0.043, 0.055),
            ((s * 0.096, 0.04, 0.045), 0.047, 0.045), ((s * 0.098, 0.11, 0.033), 0.044, 0.032),
            ((s * 0.10, 0.17, 0.026), 0.034, 0.023), ((s * 0.10, 0.195, 0.024), 0.016, 0.013)]
    before = len(kit.verts)
    kit.loft(shoe, "leather", [sh, ft], seg=14, cap_bulge=0.4)
    for i in range(before, len(kit.verts)):
        kit.verts[i].z = max(kit.verts[i].z, 0.0)  # flat sole
    kit.loft([((s * 0.095, -0.012, 0.07), 0.04, 0.043), ((s * 0.095, -0.01, 0.12), 0.034, 0.037)],
             "leather", [sh, ft], seg=12, caps=(False, False))


def _satchel(kit):
    # Strap from the right shoulder across the chest to the bag at the back-left hip.
    front = [on_torso(0.12 - 0.27 * t, 1.40 - 0.39 * t, 1) for t in (0.0, 0.25, 0.5, 0.75, 1.0)]
    back = [on_torso(0.12 - 0.25 * t, 1.40 - 0.36 * t, -1) for t in (1.0, 0.75, 0.5, 0.25, 0.0)]
    path = back + [V((0.12, 0.0, 1.432))] + front
    kit.loft([(p, 0.022, 0.004) for p in path], "satchel", ["hips", "spine", "chest"], seg=6)
    # Bag: broad side faces back-left.
    yaw = Matrix.Rotation(-0.64, 3, "Z")
    bag = V((-0.125, -0.155, 0.97))
    kit.box(bag, (0.26, 0.06, 0.21), "satchel", ["hips"], matrix=yaw, taper=0.97)
    kit.box(bag + yaw @ V((0, -0.032, 0.04)), (0.26, 0.012, 0.14), "leather", ["hips"], matrix=yaw)
    kit.box(bag + yaw @ V((0, -0.04, -0.01)), (0.03, 0.006, 0.05), "brass", ["hips"], matrix=yaw)
    # Rolled chart sticking out of the bag, tied with a red cord.
    a, b = bag + yaw @ V((-0.06, 0.005, 0.02)), bag + yaw @ V((-0.12, 0.02, 0.3)) + V((0, -0.03, 0))
    kit.loft([(a, 0.024, 0.024), (b, 0.024, 0.024)], "parchment", ["hips"], seg=10)
    m = a.lerp(b, 0.75)
    kit.loft([(m, 0.026, 0.026), (m + (b - a).normalized() * 0.012, 0.026, 0.026)], "cord", ["hips"],
             seg=10, caps=(False, False))
    # Sketchbook peeking out (hidden while it is in the hand).
    kit.box(bag + yaw @ V((0.06, 0.0, 0.08)), (0.15, 0.025, 0.2), "book", ["prop_bag_book"], matrix=yaw)


def build_held_props(kit, hand_l, hand_r):
    """Open sketchbook and pencil, modelled where they sit in the sketch pose.

    hand_l / hand_r: (world matrix posed, world matrix rest) of hand.L / hand.R; each vertex is
    moved back to rest so the prop follows the hand bone.
    """
    posed_l, rest_l = hand_l
    pts_book = _open_book(posed_l)
    to_rest_l = rest_l @ posed_l.inverted()
    for verts, faces, mat in pts_book:
        kit.add([to_rest_l @ v for v in verts], faces, mat, ["prop_book"], flat=True)
    posed_r, rest_r = hand_r
    to_rest_r = rest_r @ posed_r.inverted()
    a, b = pencil_ends(posed_r)
    before = len(kit.verts)
    kit.loft([(a, 0.006, 0.006), (b, 0.003, 0.003)], "charcoal", ["prop_pencil"], seg=6)
    for i in range(before, len(kit.verts)):
        kit.verts[i] = to_rest_r @ kit.verts[i]


def pencil_ends(posed_r):
    """Pencil held between thumb and fingers, pointing on past the fingertips."""
    grip = posed_r @ V((0.0, 0.08, 0.0))
    axis = (posed_r.to_3x3() @ V((0, 1, 0))).normalized()
    return grip - axis * 0.03, grip + axis * 0.1


BOOK_NORMAL = V((0.0, -0.6, 0.8)).normalized()
# Target for the left wrist in the sketch pose: in front of the chest, a little left of centre.
BOOK_WRIST = V((-0.1, 0.27, 1.08))


def book_centre(posed_l):
    """Where the open sketchbook sits: just inside the left hand, pages towards the face."""
    wrist = posed_l.translation
    return wrist + V((0.085, 0.0, 0.035))


def _open_book(posed_l):
    n = BOOK_NORMAL
    across = V((1, 0, 0))
    along = n.cross(across).normalized()
    if along.y < 0:
        along = -along
    c = book_centre(posed_l)
    parts = []
    for side in (-1, 1):
        # Each half tips up 12 degrees from the spine so the open book makes a shallow V.
        tilt = Matrix.Rotation(side * -0.21, 3, along)
        a = tilt @ across
        for mat, thick, inset, lift in (("book", 0.006, 0.0, 0.0), ("paper", 0.008, 0.006, 0.006)):
            centre = c + a * side * (0.068) + n * lift
            hw, hl = 0.068 - inset, 0.095 - inset
            nn = tilt @ n
            verts = []
            for dz in (-thick / 2, thick / 2):
                for x, y in ((-hw, -hl), (hw, -hl), (hw, hl), (-hw, hl)):
                    verts.append(centre + a * x + along * y + nn * dz)
            faces = [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
            parts.append((verts, faces, mat))
    return parts


def right_page_point(posed_l):
    """A point on the right-hand page, used to aim the drawing hand."""
    c = book_centre(posed_l)
    return c + V((0.06, 0.0, 0.0)) + BOOK_NORMAL * 0.012
