"""Looping poses for the apprentice, as functions of the loop phase p in [0, 1).

A pose is {bone: (x, y, z) degrees}. Angles are about armature axes carried by the parent:
+X swings a limb forward (hip/shoulder flexion), bends the elbow, lifts the toes, and tips
the spine/head backwards. Special keys: "_hips_loc" (metres), "_hidden" (prop bones shown
only in this pose are listed in "_shown").
"""
import math

TAU = 2 * math.pi

# name -> (frames at 30 fps, pose function). Walk is authored for 1.8 m/s, run for 4.2 m/s
# (matching MovementRules.WALK_SPEED / JOG_SPEED; Godot scales playback for other speeds).
FPS = 30


def _leg(q, swing, lift, stance, foot, fwd=0.0):
    thigh = fwd + swing * math.cos(TAU * q)
    knee = -(lift * max(0.0, math.sin(TAU * (q - 0.5))) + stance * max(0.0, math.sin(TAU * q * 2)) * (q < 0.25))
    toe = foot * math.cos(TAU * q)
    return thigh, knee, -(thigh + knee) * 0.6 + toe


def walk(p):
    pose = {}
    for sfx, q in ((".L", p), (".R", (p + 0.5) % 1)):
        t, k, f = _leg(q, 24, 55, 10, 12)
        pose["thigh" + sfx] = (t, 0, 0)
        pose["shin" + sfx] = (k, 0, 0)
        pose["foot" + sfx] = (f, 0, 0)
    arm = 18 * math.cos(TAU * p)  # right arm forward with the left leg
    for sfx, a, s in ((".R", arm, 1), (".L", -arm, -1)):
        pose["upper_arm" + sfx] = (a, s * -3, 0)
        pose["forearm" + sfx] = (14 + 10 * max(0.0, a / 18), 0, 0)
        pose["hand" + sfx] = (-4, 0, 0)
    pose["hips"] = (0, 2.5 * math.sin(TAU * p), 6 * math.cos(TAU * p))
    pose["spine"] = (-2, 0, -3 * math.cos(TAU * p))
    pose["chest"] = (-1, -1.5 * math.sin(TAU * p), -4 * math.cos(TAU * p))
    pose["head"] = (2, 0, 1 * math.cos(TAU * p))
    pose["_hips_loc"] = (0, 0, -0.012 - 0.014 * math.cos(2 * TAU * p))
    return pose


def run(p):
    pose = {}
    for sfx, q in ((".L", p), (".R", (p + 0.5) % 1)):
        t, k, f = _leg(q, 38, 95, 22, 18, fwd=8)
        pose["thigh" + sfx] = (t, 0, 0)
        pose["shin" + sfx] = (k - 12, 0, 0)
        pose["foot" + sfx] = (f, 0, 0)
    arm = 30 * math.cos(TAU * p)
    for sfx, a, s in ((".R", arm, 1), (".L", -arm, -1)):
        pose["upper_arm" + sfx] = (a, s * -6, s * -6)
        pose["forearm" + sfx] = (78 + 12 * a / 30, 0, 0)
        pose["hand" + sfx] = (-10, 0, 0)
    pose["hips"] = (-6, 3 * math.sin(TAU * p), 9 * math.cos(TAU * p))
    pose["spine"] = (-5, 0, -5 * math.cos(TAU * p))
    pose["chest"] = (-3, 0, -6 * math.cos(TAU * p))
    pose["neck"] = (6, 0, 0)
    pose["head"] = (6, 0, 2 * math.cos(TAU * p))
    pose["_hips_loc"] = (0, 0, -0.05 - 0.025 * math.cos(2 * TAU * p))
    return pose


def idle(p):
    b = math.sin(TAU * p)  # one slow breath per loop
    look = math.sin(TAU * p + 0.6)
    return {
        "hips": (0, 1.5, 0),
        "spine": (0.6 * b, -1, 0),
        "chest": (1.2 * b, -0.5, 0),
        "neck": (0, 0, 2.5 * look),
        "head": (-2 + 1.5 * b, 1, 3 * look),
        "upper_arm.R": (-1 * b, -4, 0),
        "upper_arm.L": (-1 * b, 4, 0),
        "forearm.R": (10, 0, 0),
        "forearm.L": (10, 0, 0),
        "hand.R": (-3, 0, 0),
        "hand.L": (-3, 0, 0),
        "thigh.R": (1, 0, 0),
        "thigh.L": (4, 1.5, 0),
        "shin.L": (-6, 0, 0),
        "foot.L": (2, 0, 0),
        "foot.R": (-1, 0, 0),
        "_hips_loc": (0, 0, -0.004 + 0.002 * b),
    }


# Left arm holds the book up in front of the chest; the right arm is aimed at the page by
# build_apprentice.aim_drawing_hand() and stored here.
SKETCH_LEFT = {"upper_arm.L": (28, -6, -18), "forearm.L": (95, 0, -10), "hand.L": (-15, 0, 0)}
SKETCH_RIGHT = {"upper_arm.R": (20, 20, 0), "forearm.R": (80, 0, 0), "hand.R": (-25, 0, 0)}


def _smooth_bump(p, a, b):
    if p <= a or p >= b:
        return 0.0
    return math.sin(math.pi * (p - a) / (b - a)) ** 2


def sketch_base():
    pose = {
        "spine": (-3, 0, 0),
        "chest": (-3, 0, 0),
        "neck": (-8, 0, 0),
        "head": (-14, 0, 0),
        "thigh.L": (6, 2, 0),
        "shin.L": (-8, 0, 0),
        "foot.L": (3, 0, 0),
        "_hips_loc": (0, 0, -0.005),
        "_shown": ("prop_book", "prop_pencil"),
    }
    pose.update(SKETCH_LEFT)
    pose.update(SKETCH_RIGHT)
    return pose


def sketch(p):
    pose = sketch_base()
    up = _smooth_bump(p, 0.5, 0.8)  # glance up at the subject, then back to the page
    draw = 1.0 - up
    b = math.sin(TAU * p)
    pose["neck"] = (-8 + 7 * up, 0, 0)
    pose["head"] = (-14 + 18 * up, 0, 0)
    pose["chest"] = (-3 + 0.8 * b, 0, 0)
    ux, uy, uz = SKETCH_RIGHT["upper_arm.R"]
    fx, fy, fz = SKETCH_RIGHT["forearm.R"]
    hx, hy, hz = SKETCH_RIGHT["hand.R"]
    stroke = math.sin(TAU * 10 * p)
    row = math.sin(TAU * 2 * p)
    pose["upper_arm.R"] = (ux + 2 * row * draw, uy, uz)
    pose["forearm.R"] = (fx, fy, fz + 5 * stroke * draw)
    pose["hand.R"] = (hx + 6 * math.sin(TAU * 20 * p) * draw - 10 * up, hy, hz)
    pose["hand.L"] = (SKETCH_LEFT["hand.L"][0] - 6 * up, 0, 0)
    return pose


ANIMATIONS = {
    "idle": (90, idle),
    "walk": (28, walk),
    "run": (22, run),
    "sketch": (120, sketch),
}
