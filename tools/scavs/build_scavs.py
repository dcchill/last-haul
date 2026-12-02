"""
The eight scavs of docs/development/Scav art/scav_sheet.png, built headless in Blender.

  blender -b --factory-startup -P tools/scavs/build_scavs.py -- [--kinds outlaw,drunk]
          [--out assets/scavs] [--preview <dir>] [--blend <dir>] [--seed 1]

All eight share one skeleton, one set of proportions and two markers (Head_Point, Hand_R_Point).
Each exports up to two skinned meshes: Body and Headgear. The builders below also author each look's chest rig,
vest and pack (parts in the Vest and Backpack groups), but those are wearable items, not part of the body:
tools/props/blender/scav_gear.py exports them.

The eight looks are built in the textured style of scav_detail.py and scav_looks.py (run scav_textures.py
first). The plain parts below are the shared kit under them, and what the Collector (build_collector.py) uses.

Geometry is authored in fractions of the height H: Z up, front is -Y, the right side is -X.
Colour lives in the vertex colours (the four materials are white), so one scav can mix a red
armband, a rust shirt and camo without extra materials.
"""
import argparse
import importlib.util
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

MATERIALS = ["Skin", "Cloth", "Gear", "Boots"]
GROUPS = ["Body", "Headgear", "Vest", "Backpack"]
## Authored with the look but left off the exported body.
GEAR_GROUPS = ["Vest", "Backpack"]
## Materials named "Tex_*" multiply a painted texture by the vertex colour: name -> PNG path.
TEXTURES = {}
## Metres one repeat of a texture covers, for parts that bring no UVs of their own: name -> (u, v).
TILES = {}


def V(*a):
    return Vector(a)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def log(*a):
    print("[scavs]", *a, flush=True)


sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("scav_detail", os.path.join(HERE, "scav_detail.py"))
detail = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(detail)
MATERIALS += detail.MATERIALS
TEXTURES.update(detail.TEXTURES)
TILES.update(detail.TILES)
_spec = importlib.util.spec_from_file_location("scav_looks", os.path.join(HERE, "scav_looks.py"))
looks = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(looks)
## Triangles, body and headgear together, for a detailed look.
DETAIL_BUDGET = (3500, 6000)


class _Kit:
    """This module as scav_detail sees it: it also works when loaded by path, and follows anything patched."""

    def __getattr__(self, name):
        if name not in globals():
            raise AttributeError(name)
        return globals()[name]


def pack_straps(m, draw):
    """Draws a worn pack's shoulder straps. The loose item patches this to leave them off."""
    draw()


# --------------------------------------------------------------------------- skeleton (fractions of H)
ARM_DIR = V(math.sin(math.radians(45)), -0.02, -math.cos(math.radians(45))).normalized()
FORE_DIR = V(ARM_DIR.x * 0.97, -0.17, ARM_DIR.z).normalized()   # slight elbow bend, forward
SHOULDER = V(0.11, 0.0, 0.81)
ELBOW = SHOULDER + ARM_DIR * 0.17
WRIST = ELBOW + FORE_DIR * 0.15
HAND_END = WRIST + FORE_DIR * 0.10
HIP = V(0.059, 0.0, 0.52)
KNEE = V(0.065, -0.008, 0.28)
ANKLE = V(0.071, 0.006, 0.05)
TOE = V(0.075, -0.085, 0.015)


# Longer legs than the shared body layout: the hips rise from 0.52 to 0.55 and the knees follow,
# taken out of the torso so the height and everything from the shoulders up stay put.
WARP = [(0.0, 0.0), (0.05, 0.05), (0.52, 0.550), (0.835, 0.835), (2.0, 2.0)]
ARM_BONES = ("Shoulder", "UpperArm", "LowerArm", "Hand")


def warp_z(z):
    for (a, wa), (b, wb) in zip(WARP, WARP[1:]):
        if z <= b:
            return wa + (z - a) * (wb - wa) / (b - a)
    return z


ARM_LIFT = warp_z(SHOULDER.z) - SHOULDER.z   # arms move rigidly with the shoulder, never squashed


def warp(p, arm=False):
    return V(p.x, p.y, p.z + ARM_LIFT if arm else warp_z(p.z))


def mirrored(p, s):
    """s=+1 is the character's left (+X), s=-1 the right."""
    return V(p.x * s, p.y, p.z)


BONES = [  # name, head, tail, parent; "*" expands to .L / .R
    ("Hips", V(0, 0, 0.52), V(0, 0, 0.58), None),
    ("Spine", V(0, 0, 0.58), V(0, 0, 0.68), "Hips"),
    ("Chest", V(0, 0, 0.68), V(0, 0, 0.81), "Spine"),
    ("Neck", V(0, 0, 0.84), V(0, 0, 0.87), "Chest"),
    ("Head", V(0, 0, 0.87), V(0, 0, 1.0), "Neck"),
    ("Shoulder*", V(0.025, 0, 0.80), SHOULDER, "Chest"),
    ("UpperArm*", SHOULDER, ELBOW, "Shoulder*"),
    ("LowerArm*", ELBOW, WRIST, "UpperArm*"),
    ("Hand*", WRIST, HAND_END, "LowerArm*"),
    ("UpperLeg*", HIP, KNEE, "Hips"),
    ("LowerLeg*", KNEE, ANKLE, "UpperLeg*"),
    ("Foot*", ANKLE, TOE, "LowerLeg*"),
]


def sfx(s):
    return ".L" if s > 0 else ".R"


# --------------------------------------------------------------------------- primitives
class Model:
    def __init__(self, name, height, seed):
        self.name = name
        self.h = height
        self.rng = random.Random("%s-%d" % (name, seed))
        self.parts = []   # (group, material, verts, faces, weights, colour)
        ## Optional, by id() of a part: "uv" and "vcol" per vertex, "smooth", "face_mats" per face.
        self.extra = {}

    def add(self, group, mat, verts, faces, weights, colour):
        """weights: one {bone: w} for the whole part, or a list with one per vertex."""
        if isinstance(weights, str):
            weights = {weights: 1.0}
        if isinstance(weights, dict):
            weights = [weights] * len(verts)
        self.parts.append((group, mat, [Vector(v) for v in verts], faces, weights, colour))

    # ---- lofted prism: rings of (centre, rx, ry_front, ry_back, weights)
    def loft(self, group, mat, rings, colour, sides=8, axis=None, phase=None):
        verts, weights, faces = [], [], []
        phase = math.pi / sides if phase is None else phase
        for ring in rings:
            c, rx, ryf, ryb, w = ring
            u, v = V(1, 0, 0), V(0, 1, 0)
            if axis is not None:
                a = axis.normalized()
                u = (V(0, 1, 0).cross(a)).normalized()
                v = a.cross(u).normalized()
                if v.y < 0:
                    v, u = -v, -u
            for i in range(sides):
                ang = -math.pi / 2 + phase + 2 * math.pi * i / sides  # starts just beside the front
                cs, sn = math.cos(ang), math.sin(ang)
                verts.append(c + u * (cs * rx) + v * (sn * (ryf if sn < 0 else ryb)))
                weights.append({w: 1.0} if isinstance(w, str) else w)
        for r in range(len(rings) - 1):
            for i in range(sides):
                j = (i + 1) % sides
                faces.append((r * sides + i, r * sides + j, (r + 1) * sides + j, (r + 1) * sides + i))
        faces.append(tuple(range(sides))[::-1])
        faces.append(tuple((len(rings) - 1) * sides + i for i in range(sides)))
        self.add(group, mat, verts, faces, weights, colour)

    def loops(self, group, mat, loops, weights, colour):
        """Bridge a run of closed loops (all the same length) into one capped solid.
        weights: one value for everything, or a list with one per loop."""
        n = len(loops[0])
        verts = [p for loop in loops for p in loop]
        if isinstance(weights, list):
            per = []
            for w in weights:
                per += [{w: 1.0} if isinstance(w, str) else w] * n
        else:
            per = weights
        faces = [(r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i)
                 for r in range(len(loops) - 1) for i in range(n)]
        faces.append(tuple(range(n))[::-1])
        faces.append(tuple((len(loops) - 1) * n + i for i in range(n)))
        self.add(group, mat, verts, faces, per, colour)

    def box(self, group, mat, c, size, weights, colour, rot=None, chamfer=0.0, taper=1.0):
        """rot: (x, y, z) degrees or a 3x3 matrix. taper scales the bottom face."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            k = taper if v.co.z < 0 else 1.0
            v.co = V(v.co.x * size[0] * k, v.co.y * size[1] * k, v.co.z * size[2])
        if chamfer > 0:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=chamfer, segments=1, affect="EDGES", profile=0.5,
                            clamp_overlap=True)
        m = Matrix.Identity(3)
        if isinstance(rot, Matrix):
            m = rot
        elif rot is not None:
            from mathutils import Euler
            m = Euler(tuple(math.radians(a) for a in rot)).to_matrix()
        bm.verts.index_update()
        verts = [m @ v.co + Vector(c) for v in bm.verts]
        faces = [tuple(v.index for v in f.verts) for f in bm.faces]
        bm.free()
        self.add(group, mat, verts, faces, weights, colour)

    def prism(self, group, mat, a, b, r1, r2, weights, colour, sides=6):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        axis = d
        ref = V(0, 1, 0) if abs(d.y) < 0.9 else V(1, 0, 0)
        u = ref.cross(axis).normalized()
        v = axis.cross(u)
        verts = []
        for c, r in ((a, r1), (b, r2)):
            for i in range(sides):
                ang = 2 * math.pi * (i + 0.5) / sides
                verts.append(c + u * math.cos(ang) * r + v * math.sin(ang) * r)
        faces = [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)]
        faces += [tuple(range(sides))[::-1], tuple(range(sides, 2 * sides))]
        self.add(group, mat, verts, faces, weights, colour)

    def sweep(self, group, mat, pts, width, thick, weights, colour, side=V(1, 0, 0)):
        """Flat strap along pts, `width` wide along `side`."""
        pts = [Vector(p) for p in pts]
        verts, per = [], []
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            s = (side - d * side.dot(d)).normalized()
            n = d.cross(s).normalized()
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                verts.append(p + s * (a * width / 2) + n * (b * thick / 2))
                w = weights[i] if isinstance(weights, list) else weights
                per.append({w: 1.0} if isinstance(w, str) else w)
        faces = []
        for i in range(len(pts) - 1):
            for k in range(4):
                j = (k + 1) % 4
                faces.append((i * 4 + k, i * 4 + j, (i + 1) * 4 + j, (i + 1) * 4 + k))
        faces.append((3, 2, 1, 0))
        n0 = (len(pts) - 1) * 4
        faces.append((n0, n0 + 1, n0 + 2, n0 + 3))
        self.add(group, mat, verts, faces, per, colour)

    def shred(self, group, mat, root, out, length, width, weights, colour, flare=(0.008, 0.026)):
        """One closed ghillie tatter: a thin triangular wedge hanging from root."""
        out = Vector(out).normalized()
        side = out.cross(V(0, 0, 1))
        side = side.normalized() if side.length > 1e-4 else V(1, 0, 0)
        jitter = side * self.rng.uniform(-0.012, 0.012)
        tip = root + V(0, 0, -length) + out * self.rng.uniform(*flare) + jitter
        verts = [root - side * width / 2, root + side * width / 2, root + out * 0.007, tip]
        faces = [(0, 1, 2), (0, 3, 1), (1, 3, 2), (2, 3, 0)]
        self.add(group, mat, verts, faces, weights, colour)

    def shell(self, group, mat, rows, apex, weights, colour, thick=0.005):
        """An open-fronted hood or coat skirt. rows: lists of points from one edge of the
        opening round the back to the other. Closed into a solid by an inner copy."""
        n = len(rows[0])
        outer = [p for r in rows for p in r]
        cents = [sum(r, V(0, 0, 0)) / n for r in rows]
        inner = []
        for k, r in enumerate(rows):
            for p in r:
                flat = V(p.x - cents[k].x, p.y - cents[k].y, 0)
                inner.append(p - flat.normalized() * thick)
        if apex is not None:
            outer.append(apex)
            inner.append(apex - V(0, 0, thick))
        verts = outer + inner
        off = len(outer)
        faces = []
        nr = len(rows)
        for base, flip in ((0, False), (off, True)):
            quads = []
            for r in range(nr - 1):
                for i in range(n - 1):
                    quads.append((r * n + i, r * n + i + 1, (r + 1) * n + i + 1, (r + 1) * n + i))
            if apex is not None:
                for i in range(n - 1):
                    quads.append(((nr - 1) * n + i, (nr - 1) * n + i + 1, nr * n))
            faces += [tuple(base + v for v in (q[::-1] if flip else q)) for q in quads]

        def rim(a, b):
            faces.append((a, b, b + off, a + off))
        for i in range(n - 1):
            rim(i + 1, i)
        for r in range(nr - 1):
            rim(r * n, (r + 1) * n)
            rim((r + 1) * n + n - 1, r * n + n - 1)
        if apex is not None:
            rim((nr - 1) * n, nr * n)
            rim(nr * n, (nr - 1) * n + n - 1)
        else:
            for i in range(n - 1):
                rim((nr - 1) * n + i, (nr - 1) * n + i + 1)
        if isinstance(weights, list):  # one entry per row
            per = [weights[min(i // n, nr - 1)] for i in range(off)]
            per = per + per
        else:
            per = weights
        self.add(group, mat, verts, faces, per, colour)


# --------------------------------------------------------------------------- colour helpers
def camo(m, tones, scale=34.0):
    """Blotchy camouflage: a tone per cell of space, so neighbouring facets form patches."""
    salt = m.rng.randrange(1 << 20)

    def f(c, n):
        cell = (int(math.floor(c.x * scale + c.z * 9)), int(math.floor(c.y * scale)),
                int(math.floor(c.z * scale + c.x * 11)))
        return tones[random.Random(hash((cell, salt))).randrange(len(tones))]
    return f


def mixed(m, tones):
    return lambda c, n: tones[m.rng.randrange(len(tones))]


def darker(col, k):
    if callable(col):
        return lambda c, n: tuple(x * k for x in col(c, n))
    return tuple(min(1.0, x * k) for x in col)


# --------------------------------------------------------------------------- shared body
# z, half width, front depth, back depth
TORSO = [(0.492, 0.093, 0.060, 0.062), (0.530, 0.096, 0.064, 0.067), (0.600, 0.095, 0.064, 0.064),
         (0.690, 0.099, 0.067, 0.065), (0.760, 0.104, 0.069, 0.066), (0.805, 0.104, 0.060, 0.063),
         (0.835, 0.086, 0.045, 0.050)]
COS = math.cos(math.pi / 8)


def torso_at(z, bulk):
    """(half width, front depth, back depth) of the clothed torso at height z."""
    lo, hi = TORSO[0], TORSO[-1]
    for a, b in zip(TORSO, TORSO[1:]):
        if a[0] <= z <= b[0]:
            lo, hi = a, b
            break
    else:
        lo = hi = TORSO[0] if z < TORSO[0][0] else TORSO[-1]
    t = 0.0 if hi[0] == lo[0] else (z - lo[0]) / (hi[0] - lo[0])
    return tuple(lo[i] + (hi[i] - lo[i]) * t + bulk for i in (1, 2, 3))


def front_y(z, bulk, gap=0.0):
    return -torso_at(z, bulk)[1] * COS - gap


def back_y(z, bulk, gap=0.0):
    return torso_at(z, bulk)[2] * COS + gap


def torso_weights(z):
    if z < 0.54:
        return {"Hips": 1.0}
    if z < 0.62:
        return {"Hips": 0.5, "Spine": 0.5} if z < 0.59 else {"Spine": 1.0}
    if z < 0.70:
        return {"Spine": 0.5, "Chest": 0.5}
    return {"Chest": 1.0}


def torso(m, s):
    bulk = s.get("bulk", 0.0)
    jacket, shirt = s["jacket"], s.get("shirt")
    zs = [t[0] for t in TORSO]
    if s.get("quilt"):
        zs = [0.492, 0.530, 0.600, 0.630, 0.660, 0.690, 0.725, 0.760, 0.805, 0.835]
    rings = []
    for i, z in enumerate(zs):
        rx, ryf, ryb = torso_at(z, bulk)
        if s.get("quilt") and 0.59 < z < 0.77:  # puffed baffles with pinched seams between
            k = 0.004 if i % 2 else 0.0
            rx, ryf, ryb = rx + k, ryf + k, ryb + k
        rings.append((V(0, 0, z), rx, ryf, ryb, torso_weights(z)))

    def col(c, n):
        if c.z < 0.53:
            return s["pants"] if not callable(s["pants"]) else s["pants"](c, n)
        if shirt is not None and n.y < -0.8 and abs(c.x) < 0.02 and c.z > 0.60:
            return shirt
        return jacket(c, n) if callable(jacket) else jacket
    m.loft("Body", "Cloth", rings, col)

    # zip or placket edges, and the jacket hem over the trousers
    if shirt is None:
        for z0, z1 in ((0.61, 0.70), (0.70, 0.775)):
            m.sweep("Body", "Cloth", [V(0, front_y(z0, bulk, 0.003), z0), V(0, front_y(z1, bulk, 0.003), z1)],
                    0.008, 0.005, torso_weights((z0 + z1) / 2), darker(jacket, 0.6))
    else:
        for sd in (1, -1):
            m.sweep("Body", "Cloth", [V(sd * 0.036, front_y(0.58, bulk, 0.002), 0.575),
                                      V(sd * 0.034, front_y(0.69, bulk, 0.003), 0.69),
                                      V(sd * 0.046, front_y(0.775, bulk, 0.003), 0.775)],
                    0.016, 0.008, [{"Spine": 1.0}, {"Spine": 0.5, "Chest": 0.5}, {"Chest": 1.0}],
                    darker(jacket, 0.82))
    hem = s.get("hem", 0.545)
    r0, r1 = torso_at(hem, bulk), torso_at(0.585, bulk)
    m.loft("Body", "Cloth", [(V(0, 0, hem), r0[0] + 0.004, r0[1] + 0.004, r0[2] + 0.004, torso_weights(hem)),
                             (V(0, 0, 0.585), r1[0] + 0.003, r1[1] + 0.003, r1[2] + 0.003, torso_weights(0.585))],
           darker(jacket, 0.88))
    # belt and buckle
    r = torso_at(0.545, bulk)
    m.loft("Body", "Gear", [(V(0, 0, 0.532), r[0] + 0.007, r[1] + 0.007, r[2] + 0.007, "Hips"),
                            (V(0, 0, 0.552), r[0] + 0.007, r[1] + 0.007, r[2] + 0.007, "Hips")], s["belt"])
    m.box("Body", "Gear", V(0, -(r[1] + 0.007) * COS - 0.003, 0.542), (0.028, 0.008, 0.018), "Hips", rgb("6e6a5c"))
    # collar
    if s.get("collar", True):
        pts = []
        for z, k in ((0.808, 0.060), (0.848, 0.052)):
            row = []
            for i in range(7):
                ang = math.radians(-50 + i * 280 / 6)  # open at the front
                row.append(V(math.cos(ang) * k * 1.1, math.sin(ang) * (k * 0.9) + 0.002, z))
            pts.append(row)
        m.shell("Body", "Cloth", pts, None, "Chest", darker(jacket, 0.9), thick=0.012)


def arms(m, s):
    jacket = s["jacket"]
    sleeve = s.get("sleeve", jacket)
    pad = s.get("bulk", 0.0) * 0.6 + (0.003 if s.get("quilt") else 0.0)
    rolled = s.get("rolled", False)
    for sd in (1, -1):
        up, lo, hand, sh = ("UpperArm" + sfx(sd), "LowerArm" + sfx(sd), "Hand" + sfx(sd), "Shoulder" + sfx(sd))
        a, e, w = mirrored(SHOULDER, sd), mirrored(ELBOW, sd), mirrored(WRIST, sd)
        d1, d2 = (e - a).normalized(), (w - e).normalized()

        def ring(c, r, wt):
            r = r * 0.95 + pad * 0.8
            return (c, r, r, r, wt)
        m.loft("Body", "Cloth", [
            ring(a - d1 * 0.034 + V(-sd * 0.010, 0, -0.013), 0.030, {"Chest": 0.5, sh: 0.5}),
            ring(a + d1 * 0.008 + V(0, 0, -0.004), 0.038, {sh: 0.5, up: 0.5}),
            ring(a.lerp(e, 0.45), 0.034, up),
            ring(a.lerp(e, 0.82), 0.030, up),
        ], sleeve, sides=6, axis=d1)
        mid = (d1 + d2).normalized()
        elbow_w = {up: 0.5, lo: 0.5}
        m.loft("Body", "Cloth", [ring(a.lerp(e, 0.82), 0.030, up), ring(e, 0.030, elbow_w),
                                 ring(e.lerp(w, 0.2), 0.0305, lo)], sleeve, sides=6, axis=mid)
        if rolled:
            m.loft("Body", "Cloth", [ring(e.lerp(w, 0.12), 0.034, lo), ring(e.lerp(w, 0.28), 0.034, lo)],
                   darker(sleeve, 0.8), sides=6, axis=d2)
            m.loft("Body", "Skin", [(e.lerp(w, 0.2), 0.0235, 0.0235, 0.0235, lo), (w, 0.0175, 0.0175, 0.0175, lo)],
                   s["skin"], sides=6, axis=d2)
        else:
            m.loft("Body", "Cloth", [ring(e.lerp(w, 0.2), 0.0305, lo), ring(e.lerp(w, 0.55), 0.030, lo),
                                     ring(e.lerp(w, 0.97), 0.025, lo)], sleeve, sides=6, axis=d2)
            m.loft("Body", "Cloth", [ring(e.lerp(w, 0.86), 0.0285, lo), ring(w, 0.027, lo)],
                   darker(sleeve, 0.75), sides=6, axis=d2)
        hand_mesh(m, s, sd, w, hand)


def hand_frame(sd):
    """Columns: palm thickness (towards the body), width (towards the thumb, forward), length."""
    d = mirrored(FORE_DIR, sd)
    fwd = V(0, -1, 0) - d * (-d.y)
    fwd.normalize()
    side = fwd.cross(d).normalized()
    return Matrix((side, -fwd, d)).transposed(), d, fwd, side


def palm_centre(sd):
    return mirrored(WRIST, sd) + mirrored(FORE_DIR, sd) * 0.032


def hand_mesh(m, s, sd, w, bone):
    """Mitten: palm block, one finger block curled a little, and a thumb."""
    frame, d, fwd, side = hand_frame(sd)
    col = s.get("gloves", s["skin"])
    mat = "Gear" if "gloves" in s else "Skin"
    m.box("Body", mat, w + d * 0.026, (0.024, 0.043, 0.054), bone, col, rot=frame, taper=1.0)
    inward = V(-sd, 0, -0.5)
    inward = (inward - d * inward.dot(d)).normalized()
    tipdir = (d + inward * 0.45).normalized()
    m.box("Body", mat, w + d * 0.052 + tipdir * 0.022, (0.019, 0.039, 0.046), bone, darker(col, 0.9),
          rot=(d.rotation_difference(tipdir).to_matrix() @ frame))
    m.prism("Body", mat, w + d * 0.018 + fwd * 0.018, w + d * 0.052 + fwd * 0.038 + inward * 0.006,
            0.012, 0.008, bone, col, sides=4)


# y, half width, bottom, top: heel to toe. Together 0.17 H long, a heavy work boot.
BOOT_UPPER = [(0.048, 0.025, 0.020, 0.056), (0.030, 0.0345, 0.019, 0.074), (-0.012, 0.0355, 0.019, 0.074),
              (-0.044, 0.0360, 0.019, 0.057), (-0.095, 0.0360, 0.019, 0.048), (-0.112, 0.0220, 0.025, 0.037)]
BOOT_SOLE = [(0.053, 0.027, 0.003, 0.022), (0.040, 0.038, 0.000, 0.022), (0.002, 0.038, 0.000, 0.022),
             (-0.002, 0.036, 0.008, 0.022), (-0.040, 0.039, 0.000, 0.021), (-0.096, 0.040, 0.000, 0.021),
             (-0.108, 0.033, 0.004, 0.023), (-0.117, 0.021, 0.011, 0.027)]


BOOT_GIRTH = 1.14


def boot_mesh(m, sd, col):
    lo, foot = "LowerLeg" + sfx(sd), "Foot" + sfx(sd)
    pivot = V(sd * ANKLE.x, ANKLE.y, 0)
    toe_out = Matrix.Rotation(math.radians(7 * sd), 3, "Z")

    def at(x, y, z):  # boot space to model space, toes turned out a little
        return pivot + toe_out @ V(x * BOOT_GIRTH + sd * 0.002, y - ANKLE.y, 0) + V(0, 0, z)
    upper = []
    for y, w, zb, zt in BOOT_UPPER:
        h = zt - zb
        upper.append([at(x, y, z) for x, z in (
            (-0.88 * w, zb), (0.88 * w, zb), (w, zb + 0.34 * h), (0.84 * w, zb + 0.76 * h),
            (0.44 * w, zt), (-0.44 * w, zt), (-0.84 * w, zb + 0.76 * h), (-w, zb + 0.34 * h))])
    m.loops("Body", "Boots", upper, foot, col)
    sole = [[at(x, y, z) for x, z in ((-0.92 * w, zb), (0.92 * w, zb), (w, zt), (-w, zt))]
            for y, w, zb, zt in BOOT_SOLE]
    m.loops("Body", "Boots", sole, foot, darker(col, 0.52))
    # shaft with a padded collar the trousers blouse over
    knee, ankle = mirrored(KNEE, sd), mirrored(ANKLE, sd)

    def on_leg(z):
        return knee.lerp(ankle, (knee.z - z) / (knee.z - ankle.z))
    blend = {lo: 0.6, foot: 0.4}
    m.loft("Body", "Boots", [
        (on_leg(0.150), 0.046, 0.047, 0.047, lo),
        (on_leg(0.134), 0.0465, 0.048, 0.048, lo),
        (on_leg(0.131), 0.042, 0.043, 0.043, lo),
        (on_leg(0.092), 0.039, 0.042, 0.043, lo),
        (V(ankle.x, ankle.y, 0.058), 0.039, 0.044, 0.044, blend)],
        lambda c, n: darker(col, 1.14) if c.z > 0.133 else col, sides=6)
    tongue = [[at(-w, front, z), at(w, front, z), at(w, back, z), at(-w, back, z)]
              for w, front, back, z in ((0.010, -0.0430, -0.028, 0.141), (0.011, -0.041, -0.024, 0.100),
                                        (0.013, -0.049, -0.018, 0.069), (0.012, -0.064, -0.026, 0.050))]
    m.loops("Body", "Boots", tongue, [lo, lo, foot, foot], darker(col, 0.86))


LEG_GIRTH = 1.30


def legs(m, s):
    pants = s["pants"]
    pad = s.get("leg_bulk", 0.0)
    for sd in (1, -1):
        up, lo, foot = ("UpperLeg" + sfx(sd), "LowerLeg" + sfx(sd), "Foot" + sfx(sd))
        h, k, a = mirrored(HIP, sd), mirrored(KNEE, sd), mirrored(ANKLE, sd)

        def ring(c, rx, wt, ry=None):
            ry = (rx if ry is None else ry) * LEG_GIRTH
            rx = rx * LEG_GIRTH
            return (c, rx + pad, ry + pad, ry + pad, wt)
        leg_rings = [
            ring(h + V(-sd * 0.006, 0, 0.012), 0.043, {"Hips": 0.5, up: 0.5}, 0.046),
            ring(h.lerp(k, 0.14), 0.0415, up, 0.044),
            ring(h.lerp(k, 0.38), 0.0375, up),
            ring(h.lerp(k, 0.62), 0.0345, up),
            ring(h.lerp(k, 0.84), 0.0325, up),
            ring(k, 0.034, {up: 0.5, lo: 0.5}),
            ring(k.lerp(a, 0.16), 0.033, lo),
            ring(k.lerp(a, 0.34), 0.036, lo, 0.039),   # trousers bloused over the boot
            ring(k.lerp(a, 0.555), 0.0385, lo, 0.041),
            ring(k.lerp(a, 0.59), 0.030, lo),
        ]
        if not callable(pants):
            leg_rings = [r for i, r in enumerate(leg_rings) if i not in (2, 6)]
        m.loft("Body", "Cloth", leg_rings, pants, sides=6)
        boot_mesh(m, sd, darker(s["boots"], 1.22))
        if s.get("cargo", True):
            c = h.lerp(k, 0.55)
            m.box("Body", "Cloth", c + V(sd * (0.048 + pad), 0.002, 0), (0.017, 0.048, 0.062), up,
                  darker(pants, 0.92))
            m.box("Body", "Cloth", c + V(sd * (0.050 + pad), 0.002, 0.030), (0.019, 0.052, 0.014), up,
                  darker(pants, 0.76))
    for sd in s.get("kneepads", ()):
        lo = "LowerLeg" + sfx(sd)
        k = mirrored(KNEE, sd)
        m.box("Body", "Gear", k + V(0, -0.049 - pad, -0.006), (0.056, 0.016, 0.064), lo, s["pad"],
              chamfer=0.007, taper=0.72)
        m.loft("Body", "Gear", [(k + V(0, 0, -0.022), 0.048 + pad, 0.048 + pad, 0.048 + pad, lo),
                                (k + V(0, 0, -0.012), 0.048 + pad, 0.048 + pad, 0.048 + pad, lo)],
               darker(s["pad"], 0.7), sides=6)


# The face, authored as one half: centre line, nose side, eye outer, temple, ear line, back side, back.
# Each row is (z, [(x, y) x 7]). The sockets are sunk between the cheek row and the overhanging brow.
HEAD = [
    (0.866, [(0, -.037), (.011, -.037), (.019, -.031), (.025, -.018), (.028, .000), (.020, .016), (0, .020)]),
    (0.878, [(0, -.049), (.013, -.048), (.026, -.039), (.036, -.021), (.038, .002), (.028, .027), (0, .033)]),
    (0.904, [(0, -.048), (.012, -.047), (.028, -.041), (.040, -.019), (.043, .004), (.033, .036), (0, .044)]),
    (0.917, [(0, -.047), (.011, -.047), (.029, -.043), (.040, -.021), (.044, .005), (.034, .041), (0, .048)]),
    (0.933, [(0, -.049), (.009, -.048), (.032, -.049), (.046, -.023), (.045, .005), (.036, .044), (0, .051)]),
    (0.9385, [(0, -.050), (.0075, -.0425), (.029, -.0425), (.044, -.024), (.045, .005), (.036, .045), (0, .0515)]),
    (0.9515, [(0, -.051), (.0075, -.041), (.029, -.0415), (.044, -.025), (.045, .005), (.036, .046), (0, .052)]),
    (0.9560, [(0, -.0510), (.0085, -.0455), (.031, -.054), (.0445, -.027), (.045, .005), (.036, .046), (0, .052)]),
    (0.9630, [(0, -.0510), (.0120, -.0500), (.031, -.0525), (.044, -.027), (.045, .005), (.036, .046), (0, .052)]),
    (0.978, [(0, -.048), (.013, -.048), (.029, -.043), (.041, -.023), (.044, .005), (.034, .043), (0, .049)]),
    (0.993, [(0, -.034), (.011, -.034), (.023, -.030), (.031, -.016), (.034, .005), (.026, .032), (0, .037)]),
    (1.001, [(0, -.015), (.006, -.015), (.011, -.012), (.015, -.006), (.017, .005), (.013, .017), (0, .020)])]
# Cloth worn over the lower face, shaped round the nose and chin: (x, y, z) per column.
MASK = [
    [(0, -.041, .861), (.014, -.040, .861), (.025, -.034, .862), (.032, -.019, .864), (.033, .001, .866),
     (.024, .019, .866), (0, .024, .866)],
    [(0, -.056, .878), (.016, -.0535, .878), (.030, -.044, .879), (.041, -.023, .880), (.043, .003, .880),
     (.032, .031, .880), (0, .037, .880)],
    [(0, -.052, .899), (.016, -.052, .900), (.031, -.044, .901), (.044, -.021, .901), (.046, .004, .901),
     (.035, .038, .901), (0, .046, .901)],
    [(0, -.0635, .920), (.0155, -.0545, .916), (.034, -.050, .920), (.047, -.024, .921), (.048, .006, .920),
     (.037, .045, .920), (0, .052, .920)],
    [(0, -.0575, .934), (.0125, -.0505, .9285), (.033, -.0525, .9375), (.049, -.026, .940), (.048, .006, .938),
     (.038, .047, .938), (0, .054, .938)]]
BEARD = [
    [(0, -.043, .855), (.012, -.043, .857), (.022, -.034, .862), (.026, -.017, .868), (.022, .000, .880),
     (.014, .010, .884), (0, .012, .884)],
    [(0, -.0545, .878), (.0155, -.052, .878), (.029, -.043, .879), (.040, -.022, .884), (.040, .001, .896),
     (.022, .016, .896), (0, .018, .896)],
    [(0, -.0485, .8945), (.014, -.0485, .8945), (.029, -.0425, .902), (.0435, -.020, .924), (.0445, .004, .934),
     (.022, .018, .920), (0, .020, .920)]]


def mirror_loop(half):
    """A half profile (centre front to centre back) closed with its mirror image."""
    return [V(*p) for p in half] + [V(-p[0], p[1], p[2]) for p in half[-2:0:-1]]


def head(m, s):
    skin = s["skin"]
    bala = s.get("balaclava")
    mask = s.get("mask", bala)
    gaiter = darker(s.get("scarf", s["mask"]), 0.84) if "mask" in s else bala
    k = 0.003 if gaiter is not None else 0.0
    rings = [(V(0, 0.002, 0.818), 0.044 + k, 0.039 + k, 0.040 + k, {"Chest": 0.5, "Neck": 0.5}),
             (V(0, 0.003, 0.852), 0.035 + k, 0.033 + k, 0.035 + k, "Neck"),
             (V(0, 0.004, 0.884), 0.034 + k, 0.029, 0.035 + k, {"Neck": 0.5, "Head": 0.5})]
    m.loft("Body", "Skin" if gaiter is None else "Cloth", rings,
           gaiter if gaiter is not None else darker(skin, 0.86))
    hair = rgb("33231a")

    def col(c, n):
        ax, z = abs(c.x), c.z
        front = n.y < -0.25 and c.y < -0.02
        if bala is not None:
            return skin if front and 0.933 < z < 0.964 and ax < 0.040 else bala
        if front and 0.9385 < z < 0.9515 and 0.004 < ax < 0.034:
            return darker(skin, 0.70)                       # socket in shadow
        if front and 0.9515 < z < 0.956 and 0.012 < ax < 0.036:
            return darker(skin, 0.76)                       # under the brow
        if front and 0.956 < z < 0.963 and 0.011 < ax < 0.034:
            return tuple(a * 0.5 + b * 0.5 for a, b in zip(skin, hair))    # eyebrow
        if z < 0.917 and mask is None:
            return darker(skin, 0.84)                       # stubble along the jaw
        if (z > 0.97 and c.y > 0.0) or (c.y > 0.012 and z > 0.900):
            return hair                                     # cropped hair, under any hat
        return skin
    loops = [mirror_loop([(x, y, z) for x, y in row]) for z, row in HEAD]
    m.loops("Body", "Skin" if bala is None else "Cloth", loops, "Head", col)
    # eyes: a dark inset plane under a heavy lid, with a glint of white at the outer edge
    for sd in (1, -1):
        m.box("Body", "Skin", V(sd * 0.0182, -0.0422, 0.9437), (0.0165, 0.003, 0.0062), "Head", rgb("1c130f"),
              rot=(0, 0, sd * 3))
        m.box("Body", "Skin", V(sd * 0.0183, -0.0438, 0.9484), (0.020, 0.0036, 0.0036), "Head",
              darker(skin, 0.80), rot=(0, sd * 7, sd * 3))
    if mask is None:
        nose = [V(0, -0.0525, 0.953), V(0, -0.0645, 0.9225), V(0.0125, -0.046, 0.918), V(-0.0125, -0.046, 0.918),
                V(0, -0.047, 0.9125), V(0, -0.038, 0.944)]
        faces = [(0, 1, 2), (0, 3, 1), (1, 4, 2), (1, 3, 4), (0, 2, 5), (0, 5, 3), (2, 4, 5), (4, 3, 5)]
        m.add("Body", "Skin", nose, faces, "Head",
              lambda c, n: darker(skin, 0.74) if n.z < -0.5 else darker(skin, 1.05))
    else:
        def cloth(c, n):
            if c.z > 0.9235:                    # rolled top hem
                return darker(mask, 1.16)
            if 0.884 < c.z < 0.908:             # fold across the mouth
                return darker(mask, 0.84)
            return mask
        m.loops("Body", "Cloth", [mirror_loop(r) for r in MASK], "Head", cloth)
    if bala is None and not s.get("hooded"):
        for sd in (1, -1):
            m.box("Body", "Skin", V(sd * 0.0462, 0.008, 0.937), (0.0075, 0.015, 0.025), "Head",
                  darker(skin, 0.92), rot=(8, 0, sd * -12), taper=0.62)
    if "beard" in s:
        b = s["beard"]
        m.loops("Body", "Skin", [mirror_loop(r) for r in BEARD], "Head",
                mixed(m, [b, darker(b, 1.18), darker(b, 0.85)]))
        for sd in (1, -1):  # moustache falling either side of the mouth
            m.box("Body", "Skin", V(sd * 0.0105, -0.0505, 0.9085), (0.023, 0.008, 0.0085), "Head", darker(b, 0.9),
                  rot=(0, sd * 16, sd * 8), taper=0.8)
    if "scarf" in s:
        wrap = s["scarf"]
        m.loft("Body", "Cloth", [(V(0, 0, 0.812), 0.064, 0.064, 0.056, "Chest"),
                                 (V(0, -0.004, 0.836), 0.058, 0.062, 0.050, {"Chest": 0.5, "Neck": 0.5}),
                                 (V(0, 0, 0.848), 0.049, 0.050, 0.044, {"Chest": 0.5, "Neck": 0.5}),
                                 (V(0, -0.002, 0.868), 0.038, 0.047, 0.038, "Neck")],
               lambda c, n: darker(wrap, 0.82) if 0.836 < c.z < 0.848 else wrap)


# --------------------------------------------------------------------------- headgear
def oval(z, rx, ryf, ryb, yc=0.0, dip=0.0, n=12):
    """A loop round the head. dip lowers the back of the loop below z."""
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        fr = math.cos(a)  # 1 at the front, -1 at the back
        sq = lambda v: math.copysign(abs(v) ** 0.72, v) if abs(v) > 1e-6 else 0.0
        out.append(V(sq(math.sin(a)) * rx, yc - sq(fr) * (ryf if fr > 0 else ryb), z - dip * (1 - fr) / 2))
    return out


# --------------------------------------------------------------------------- torso gear
def shoulder_straps(m, group, bulk, col, gap, x=0.052, width=0.020, low=0.74):
    for sd in (1, -1):
        pts = [V(sd * x, front_y(low, bulk, gap), low), V(sd * x, front_y(0.80, bulk, gap), 0.802),
               V(sd * (x + 0.004), -0.022, 0.842 + bulk), V(sd * (x + 0.004), 0.028, 0.842 + bulk),
               V(sd * x, back_y(0.80, bulk, gap), 0.802), V(sd * x, back_y(low, bulk, gap), low)]
        m.sweep(group, "Gear", pts, width, 0.008, "Chest", col)


def chest_rig(m, s, col, pouch, mags=3, top=0.75, bottom=0.618, admin=True, straps=True):
    """A load-bearing vest: wrap, shoulder straps, a row of magazine pouches and two small ones above."""
    bulk = s.get("bulk", 0.0) + (0.008 if s.get("quilt") else 0.0)
    rings = []
    for z in (bottom, 0.69, top):
        rx, f, b = torso_at(z, bulk)
        rings.append((V(0, 0, z), rx + 0.008, f + 0.009, b + 0.009, "Chest"))
    m.loft("Vest", "Gear", rings, col)
    if straps:
        shoulder_straps(m, "Vest", bulk, darker(col, 0.85), 0.010, low=top - 0.01)
    w = 0.040
    z = bottom + 0.045
    for i in range(mags):
        x = (i - (mags - 1) / 2) * (w + 0.004)
        y = front_y(z, bulk, 0.024) + abs(x) * 0.10
        m.box("Vest", "Gear", V(x, y, z), (w, 0.024, 0.066), "Chest", pouch, rot=(0, 0, x * 190), taper=0.9)
        m.box("Vest", "Gear", V(x, y - 0.012, z + 0.022), (w * 0.9, 0.006, 0.018), "Chest", darker(pouch, 0.72),
              rot=(0, 0, x * 190))
    if admin:
        for sd in (1, -1):
            m.box("Vest", "Gear", V(sd * 0.038, front_y(0.728, bulk, 0.018), 0.726), (0.046, 0.020, 0.036),
                  "Chest", darker(pouch, 0.9), rot=(0, 0, sd * 8))
    for sd in (1, -1):  # side pouches
        rx = torso_at(0.65, bulk)[0]
        m.box("Vest", "Gear", V(sd * (rx + 0.012), -0.012, 0.650), (0.022, 0.044, 0.052), "Chest", darker(pouch, 0.85))


def belt_pouches(m, s, col, where):
    """where: list of angles in degrees, 0 = left side, -90 = front, 180 = right side."""
    bulk = s.get("bulk", 0.0)
    rx, f, b = torso_at(0.545, bulk)
    for deg in where:
        a = math.radians(deg)
        c = V(math.cos(a) * (rx + 0.024), math.sin(a) * ((f if math.sin(a) < 0 else b) + 0.024), 0.522)
        m.box("Body", "Gear", c, (0.026, 0.045, 0.052), "Hips", col, rot=(0, 0, deg), taper=0.86)


# --------------------------------------------------------------------------- the eight concepts
def body(m, s):
    torso(m, s)
    legs(m, s)
    arms(m, s)
    head(m, s)


SKIN = rgb("a5775a")
SKIN_DEEP = rgb("8c6048")


def _look(name):
    """The detailed builder of a look, run against this module."""
    def build_look(m):
        if name == "militia":
            detail.militia(_Kit(), m)
        else:
            looks.LOOKS[name](_Kit(), m)
    return build_look


# name, builder, height (m)
KINDS = {
    "outlaw": ("Scav Outlaw", _look("outlaw"), 1.80),
    "trader": ("Scav Trader", _look("trader"), 1.78),
    "hunter": ("Scav Hunter", _look("hunter"), 1.79),
    "militia": ("Scav Militia", _look("militia"), 1.82),
    "bandit": ("Scav Bandit", _look("bandit"), 1.78),
    "survivalist": ("Scav Survivalist", _look("survivalist"), 1.79),
    "scavenger": ("Scav Scavenger", _look("scavenger"), 1.76),
    "drunk": ("Scav Drunk", _look("drunk"), 1.74),
}
## The looks above are textured and held to the detailed budget; bosses added later set their own.
DETAILED = set(KINDS)


# --------------------------------------------------------------------------- assembly
def shade(m, colour, c, n):
    base = colour(c, n) if callable(colour) else colour
    k = 0.93 + 0.24 * (n.z * 0.5 + 0.5)          # darker underneath, lighter on top
    if abs(c.x) < 0.05 and 0.40 < c.z < 0.50:     # between the legs
        k *= 0.84
    if c.z < 0.20:                                # mud climbing from the ground
        k *= 0.80 + c.z
    k *= 1.0 + m.rng.uniform(-0.065, 0.065)       # per-facet wear
    return tuple(max(0.0, min(1.0, x * k)) for x in base)


def make_materials():
    """All of them are fully matte: cloth, skin and scuffed leather, nothing glossy."""
    mats = []
    for name in MATERIALS:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        nt = mat.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Color"
        if name in TEXTURES:
            image = bpy.data.images.load(TEXTURES[name])
            image.pack()
            tex = nt.nodes.new("ShaderNodeTexImage")
            tex.image = image
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            nt.links.new(tex.outputs["Color"], mix.inputs[6])
            nt.links.new(vc.outputs["Color"], mix.inputs[7])
            nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
        else:
            nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 1.0
        bsdf.inputs["Metallic"].default_value = 0.0
        bsdf.inputs["Specular IOR Level"].default_value = 0.1
        mat.roughness = 1.0
        mat.specular_intensity = 0.0
        mats.append(mat)
    return mats


def build_rig(m, root):
    ad = bpy.data.armatures.new(m.name.replace(" ", "") + "_Rig")
    rig = bpy.data.objects.new("Armature", ad)
    bpy.context.collection.objects.link(rig)
    rig.parent = root
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, h, t, par in BONES:
        for sd in ((1, -1) if "*" in name else (1,)):
            b = ad.edit_bones.new(name.replace("*", sfx(sd)))
            arm = name.startswith(ARM_BONES)
            b.head = warp(mirrored(h, sd), arm) * m.h
            b.tail = warp(mirrored(t, sd), arm) * m.h
            b.roll = 0.0
            if par:
                b.parent = ad.edit_bones[par.replace("*", sfx(sd))]
            b.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def assemble(m, name, parts, mats, place):
    """One mesh from parts. place(position, weights) maps authored space to metres.
    Returns (mesh, weights per vertex)."""
    verts, faces, weights, fmat, fcol, fuv, smooth = [], [], [], [], [], [], []
    for part in parts:
        _, mat, pv, pf, pw, colour = part
        extra = m.extra.get(id(part), {})
        uv, vcol, face_mats = extra.get("uv"), extra.get("vcol"), extra.get("face_mats")
        bm = bmesh.new()
        bv = [bm.verts.new(v) for v in pv]
        for f in pf:
            bm.faces.new([bv[i] for i in f])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        bm.verts.index_update()
        off = len(verts)
        verts += [place(v.co, pw[v.index]) for v in bm.verts]
        weights += pw
        for i, f in enumerate(bm.faces):
            own = face_mats[i] if face_mats else mat
            corners = [v.index for v in f.verts]
            faces.append([off + c for c in corners])
            fmat.append(MATERIALS.index(own))
            smooth.append(bool(extra.get("smooth")))
            centre, normal = f.calc_center_median(), f.normal.copy()
            if own.startswith("Tex_"):      # the paint carries the wear: only even, gentle shading here
                base = colour(centre, normal) if callable(colour) else colour
                k = 0.90 + 0.10 * (normal.z * 0.5 + 0.5)
                fcol.append([tuple(min(1.0, x * (vcol[c] if vcol else k)) for x in base) for c in corners])
                fuv.append([uv[c] for c in corners] if uv else None)
            else:
                fcol.append([shade(m, colour, centre, normal)] * len(corners))
                fuv.append(None)
        bm.free()
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    for mat in mats:
        me.materials.append(mat)
    attr = me.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    layer = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        poly.use_smooth = smooth[poly.index]
        poly.material_index = fmat[poly.index]
        n = poly.normal
        axis = max(range(3), key=lambda i: abs(n[i]))
        tile = TILES.get(MATERIALS[fmat[poly.index]], (1.0, 1.0))
        own = fuv[poly.index]
        for corner, li in enumerate(poly.loop_indices):
            attr.data[li].color_srgb = (*fcol[poly.index][corner], 1.0)
            co = me.vertices[me.loops[li].vertex_index].co
            u, v = (co.y, co.z) if axis == 0 else (co.x, co.z) if axis == 1 else (co.x, co.y)
            layer.data[li].uv = own[corner] if own else (u / tile[0], v / tile[1])
    if any(smooth):
        me.set_sharp_from_angle(angle=math.radians(48))
    me.color_attributes.active_color = attr
    return me, weights


def build_meshes(m, rig, mats):
    out = {}
    for group in GROUPS:
        parts = [p for p in m.parts if p[0] == group]
        if not parts:
            continue
        me, weights = assemble(m, group, parts, mats,
                               lambda co, w: warp(co, any(b.startswith(ARM_BONES) for b in w)) * m.h)
        ob = bpy.data.objects.new(group, me)
        bpy.context.collection.objects.link(ob)
        ob.parent = rig
        for vi, w in enumerate(weights):
            total = sum(w.values())
            for bone, value in w.items():
                if value <= 0.001:
                    continue
                vg = ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone)
                vg.add([vi], value / total, "REPLACE")
        mod = ob.modifiers.new("Armature", "ARMATURE")
        mod.object = rig
        out[group] = ob
    return out


def marker(rig, name, bone, pos):
    """An empty carried by `bone`, with zero world rotation in the rest pose."""
    e = bpy.data.objects.new(name, None)
    e.empty_display_size = 0.05
    bpy.context.collection.objects.link(e)
    e.parent = rig
    e.parent_type = "BONE"
    e.parent_bone = bone
    bpy.context.view_layer.update()
    e.matrix_world = Matrix.Translation(pos)
    bpy.context.view_layer.update()
    return e


def build(kind, seed):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    title, fn, height = KINDS[kind]
    m = Model(title, height, seed)
    fn(m)
    m.parts = [p for p in m.parts if p[0] not in GEAR_GROUPS]
    root = bpy.data.objects.new(title.replace(" ", "") + "_Root", None)
    bpy.context.collection.objects.link(root)
    rig = build_rig(m, root)
    meshes = build_meshes(m, rig, make_materials())
    marker(rig, "Head_Point", "Head", V(0, -0.046, 0.944) * height)
    marker(rig, "Hand_R_Point", "Hand.R", warp(palm_centre(-1), True) * height)
    counts = {}
    for name, ob in meshes.items():
        counts[name] = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        loose = sum(1 for v in ob.data.vertices if not any(g.weight > 0 for g in v.groups))
        if loose:
            raise RuntimeError("%s %s has %d unweighted vertices" % (kind, name, loose))
    top = max((o.matrix_world @ v.co).z for o in meshes.values() for v in o.data.vertices)
    low = min((o.matrix_world @ v.co).z for o in meshes.values() for v in o.data.vertices)
    log("%-12s H=%.2f z=[%.3f, %.3f] tris=%d  %s" % (kind, height, low, top, sum(counts.values()),
                                                     " ".join("%s=%d" % kv for kv in counts.items())))
    if kind in DETAILED and not GEAR_GROUPS == [] and not DETAIL_BUDGET[0] <= sum(counts.values()) <= DETAIL_BUDGET[1]:
        raise RuntimeError("%s tri count out of budget" % kind)
    return m, root, rig, meshes


def export(kind, path):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB",
                              export_vertex_color="ACTIVE", export_animations=False, export_skins=True,
                              export_yup=True)
    log("wrote", path)


# --------------------------------------------------------------------------- check renders
def setup_render(width, height):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.display.shading.show_specular_highlight = False
    sc.display.shading.show_backface_culling = True   # an inward normal shows up as a hole
    sc.world = bpy.data.worlds.new("w")
    sc.world.color = (0.22, 0.22, 0.23)
    sc.display.render_aa = "8"
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = width, height
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    return sc, cam


EEVEE = "BLENDER_EEVEE" if bpy.app.version >= (5, 0) else "BLENDER_EEVEE_NEXT"


def light(sc):
    """EEVEE with two suns, so painted textures show in the check renders."""
    sc.render.engine = EEVEE
    sc.world.use_nodes = False
    sc.world.color = (0.20, 0.20, 0.21)
    for energy, angle in ((3.2, (52, 0, -32)), (1.6, (60, 0, 145))):
        sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        sun.data.energy = energy
        sun.rotation_euler = tuple(math.radians(a) for a in angle)
        sc.collection.objects.link(sun)
    for mat in bpy.data.materials:
        mat.use_backface_culling = True


def shoot(sc, cam, pos, target, path, ortho=None, lens=None):
    cam.location = pos
    cam.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
    if ortho:
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = ortho
    else:
        cam.data.type = "PERSP"
        cam.data.lens = lens
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def bend(rig):
    """Elbows, knees, neck and one raised arm, to show tearing or clipping."""
    from mathutils import Quaternion

    def turn(bone, axis, deg):
        pb = rig.pose.bones[bone]
        rest = pb.bone.matrix_local.to_3x3()
        local_axis = rest.inverted() @ Vector(axis)
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion(local_axis, math.radians(deg)) @ pb.rotation_quaternion
    turn("UpperArm.L", (0, 1, 0), -80)
    turn("LowerArm.L", (1, 0, 0), -75)
    turn("LowerArm.R", (1, 0, 0), -80)
    turn("UpperLeg.L", (1, 0, 0), -55)
    turn("LowerLeg.L", (1, 0, 0), 75)
    turn("UpperLeg.R", (1, 0, 0), 8)
    turn("LowerLeg.R", (1, 0, 0), 20)
    turn("Neck", (0, 0, 1), 22)
    turn("Head", (1, 0, 0), 14)
    bpy.context.view_layer.update()


def preview(kind, m, rig, outdir):
    os.makedirs(outdir, exist_ok=True)
    sc, cam = setup_render(512, 512)
    textured = kind in DETAILED
    if textured:
        light(sc)
    h = m.h
    k = max(1.0, h / 1.8)          # taller bodies (bosses) keep the same framing
    mid = V(0, 0, 0.93 * k)
    p = lambda tag: os.path.join(outdir, "%s_%s.png" % (kind, tag))
    shoot(sc, cam, V(0, -6, 0.93 * k), mid, p("front"), ortho=2.1 * k)
    ref = bpy.data.meshes.new("ref")
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = V(v.co.x * 0.08, v.co.y * 0.08 + 0.55, v.co.z * 1.8 + 0.9)
    bm.to_mesh(ref)
    bm.free()
    attr = ref.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for d in attr.data:
        d.color_srgb = (0.75, 0.55, 0.2, 1)
    refo = bpy.data.objects.new("ref", ref)
    sc.collection.objects.link(refo)
    shoot(sc, cam, V(-6, 0, 0.93 * k), mid, p("side"), ortho=2.1 * k)
    bpy.data.objects.remove(refo)
    shoot(sc, cam, V(0, 6, 0.93 * k), mid, p("back"), ortho=2.1 * k)
    shoot(sc, cam, V(0, -0.001, 6), V(0, 0, 0), p("top"), ortho=1.5)
    eye = V(-2.3, -3.27, 1.7)
    shoot(sc, cam, eye, V(0, 0, 0.9 * k), p("eye"), lens=75)
    shoot(sc, cam, V(-0.75, -1.35, h * 0.95), V(0, 0, h * 0.87), p("head"), lens=85)
    for tag, pos in (("boot_front", V(0, -1.5, 0.16)), ("boot_side", V(-1.5, 0, 0.16)),
                     ("boot_34", V(-1.0, -1.25, 0.55))):
        shoot(sc, cam, pos, V(0, -0.03, 0.14), p(tag), ortho=0.56)
    shoot(sc, cam, V(0, -1.6, h * 0.935), V(0, 0, h * 0.935), p("face"), ortho=0.36)
    shoot(sc, cam, V(-1.6, 0, h * 0.935), V(0, 0, h * 0.935), p("profile"), ortho=0.36)
    engine = sc.render.engine
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "SINGLE"
    sc.display.shading.single_color = (0, 0, 0)
    shoot(sc, cam, V(-1.6, -5.8, 0.93 * k), mid, p("silhouette"), ortho=2.1 * k)
    sc.render.engine = engine
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    bend(rig)
    shoot(sc, cam, V(-3.1, -4.4, 1.5 * k), mid, p("bent"), ortho=2.1 * k)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ap = argparse.ArgumentParser()
    ap.add_argument("--kinds", default=",".join(KINDS))
    ap.add_argument("--out", default=os.path.join(root, "assets", "scavs"))
    ap.add_argument("--preview", default="")
    ap.add_argument("--blend", default="")
    ap.add_argument("--seed", type=int, default=1)
    a = ap.parse_args(argv)
    os.makedirs(a.out, exist_ok=True)
    for kind in a.kinds.split(","):
        m, _, rig, _ = build(kind, a.seed)
        export(kind, os.path.join(a.out, kind + ".glb"))
        if a.blend:
            os.makedirs(a.blend, exist_ok=True)
            bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(os.path.join(a.blend, kind + ".blend")))
        if a.preview:
            preview(kind, m, rig, a.preview)


if __name__ == "__main__":
    main()
