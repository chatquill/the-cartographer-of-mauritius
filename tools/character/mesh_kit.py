"""Small geometry kit for building a low-poly character in plain Python.

Parts are added to a MeshKit as vertices/faces plus a material name and a list of bones
that may move them. Skin weights are worked out at the end from the distance of each vertex
to those bones (closest bones win), which gives smooth bends at elbows and knees.
Blender coordinates: metres, Z up, the character faces +Y, its right hand is at +X.
"""
import math

from mathutils import Matrix, Vector


def frame_for(direction):
    """Two unit axes (u, v) perpendicular to direction. u leans towards world X."""
    d = direction.normalized()
    ref = Vector((1, 0, 0)) if abs(d.x) < 0.9 else Vector((0, 1, 0))
    u = (ref - d * d.dot(ref)).normalized()
    v = d.cross(u).normalized()
    return u, v


class MeshKit:
    def __init__(self):
        self.verts = []
        self.faces = []
        self.face_mats = []
        self.face_flat = []
        self.vert_bones = []  # per vertex: list of candidate bone names
        self.materials = []

    def _mat(self, name):
        if name not in self.materials:
            self.materials.append(name)
        return self.materials.index(name)

    def add(self, verts, faces, mat, bones, flat=False, keep=None):
        """Append a part. keep(v) -> bool drops faces with any vertex outside."""
        base = len(self.verts)
        m = self._mat(mat)
        self.verts.extend(Vector(v) for v in verts)
        self.vert_bones.extend([list(bones)] * len(verts))
        for f in faces:
            if keep and not all(keep(verts[i]) for i in f):
                continue
            self.faces.append([base + i for i in f])
            self.face_mats.append(m)
            self.face_flat.append(flat)

    # ---- primitives -------------------------------------------------------------------

    def loft(self, rings, mat, bones, seg=12, caps=(True, True), cap_bulge=0.0, flat=False):
        """Tube through rings of (centre, rx, ry). rx runs along u (towards world X)."""
        pts = [Vector(c) for c, _, _ in rings]
        verts, faces = [], []
        for i, (c, rx, ry) in enumerate(rings):
            a = pts[max(i - 1, 0)]
            b = pts[min(i + 1, len(pts) - 1)]
            u, v = frame_for(b - a)
            for j in range(seg):
                t = 2 * math.pi * j / seg
                verts.append(Vector(c) + u * (math.cos(t) * rx) + v * (math.sin(t) * ry))
        for i in range(len(rings) - 1):
            for j in range(seg):
                k = (j + 1) % seg
                faces.append([i * seg + j, i * seg + k, (i + 1) * seg + k, (i + 1) * seg + j])
        for end, on in ((0, caps[0]), (len(rings) - 1, caps[1])):
            if not on:
                continue
            d = (pts[-1] - pts[0]).normalized() * (1 if end else -1)
            centre = pts[end] + d * cap_bulge * min(rings[end][1], rings[end][2])
            verts.append(centre)
            ci = len(verts) - 1
            for j in range(seg):
                k = (j + 1) % seg
                if end:
                    faces.append([end * seg + j, end * seg + k, ci])
                else:
                    faces.append([k, j, ci])
        self.add(verts, faces, mat, bones, flat)

    def ellipsoid(self, centre, radii, mat, bones, seg=14, rings=9, keep=None, matrix=None):
        c = Vector(centre)
        verts = [Vector((0, 0, -radii[2]))]
        for i in range(1, rings):
            phi = math.pi * i / rings - math.pi / 2
            for j in range(seg):
                t = 2 * math.pi * j / seg
                verts.append(Vector((math.cos(phi) * math.cos(t) * radii[0],
                                     math.cos(phi) * math.sin(t) * radii[1],
                                     math.sin(phi) * radii[2])))
        verts.append(Vector((0, 0, radii[2])))
        m = matrix or Matrix.Identity(3)
        verts = [c + m @ v for v in verts]
        faces = []
        top = len(verts) - 1
        for j in range(seg):
            k = (j + 1) % seg
            faces.append([0, 1 + k, 1 + j])
            last = 1 + (rings - 2) * seg
            faces.append([last + j, last + k, top])
        for i in range(rings - 2):
            for j in range(seg):
                k = (j + 1) % seg
                a, b = 1 + i * seg, 1 + (i + 1) * seg
                faces.append([a + j, a + k, b + k, b + j])
        self.add(verts, faces, mat, bones, keep=keep)

    def lathe(self, profile, centre, mat, bones, seg=24, scale=(1, 1), matrix=None):
        """Revolve [(radius, z)] around the local Z axis. A radius of 0 makes a pole."""
        c = Vector(centre)
        m = matrix or Matrix.Identity(3)
        verts, faces, idx = [], [], []
        for r, z in profile:
            if r == 0:
                idx.append([len(verts)] * seg)
                verts.append(c + m @ Vector((0, 0, z)))
                continue
            row = []
            for j in range(seg):
                t = 2 * math.pi * j / seg
                row.append(len(verts))
                verts.append(c + m @ Vector((math.cos(t) * r * scale[0], math.sin(t) * r * scale[1], z)))
            idx.append(row)
        for i in range(len(profile) - 1):
            for j in range(seg):
                k = (j + 1) % seg
                f = [idx[i][j], idx[i][k], idx[i + 1][k], idx[i + 1][j]]
                f = [x for n, x in enumerate(f) if x not in f[:n]]
                if len(f) >= 3:
                    faces.append(f)
        self.add(verts, faces, mat, bones)

    def box(self, centre, size, mat, bones, matrix=None, taper=1.0):
        """Box; taper < 1 shrinks the top (+Z) face."""
        c = Vector(centre)
        m = matrix or Matrix.Identity(3)
        hx, hy, hz = (s / 2 for s in size)
        verts = []
        for z in (-hz, hz):
            f = taper if z > 0 else 1.0
            for x, y in ((-hx, -hy), (hx, -hy), (hx, hy), (-hx, hy)):
                verts.append(c + m @ Vector((x * f, y * f, z)))
        faces = [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
        self.add(verts, faces, mat, bones, flat=True)

    # ---- skinning ---------------------------------------------------------------------

    def weights(self, segments, power=4.0, max_bones=2):
        """segments: bone -> (head, tail). Returns per-vertex {bone: weight}."""
        out = []
        for v, cands in zip(self.verts, self.vert_bones):
            if len(cands) == 1:
                out.append({cands[0]: 1.0})
                continue
            scored = []
            for b in cands:
                h, t = segments[b]
                ab = t - h
                s = max(0.0, min(1.0, (v - h).dot(ab) / max(ab.length_squared, 1e-9)))
                d = (v - (h + ab * s)).length
                scored.append((1.0 / (d + 0.01) ** power, b))
            scored.sort(reverse=True)
            scored = scored[:max_bones]
            total = sum(w for w, _ in scored)
            out.append({b: w / total for w, b in scored})
        return out
