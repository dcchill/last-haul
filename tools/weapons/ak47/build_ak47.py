"""
Builds the low-poly AK-47 for Godot 4: meshes, QA checks, review renders, .blend and .glb.

  blender -b --factory-startup -P build_ak47.py

Works in Blender 4.x and 5.x, headless or from the Text Editor. WARNING: it clears the open scene.
Outputs go next to this script: ak47.blend, AK47.glb and renders/. Options, after a "--":
  --out DIR     write the outputs somewhere else
  --game DIR    also install the model as DIR/ak47.glb, with its markers in DIR/ak47.json
  --no-render   skip the review renders

FRAMES
  Design frame  (r, f, u) = right, forward, up, in metres. f = 0 at the trigger, u = 0 on the bore.
  Blender       barrel along -Y, Z up, pivot at the centre of the pistol grip.
  Godot         barrel along -Z, Y up, right side on +X.
  glTF export turns Blender's -Y into Godot's +Z, so the exported copy is turned 180 degrees around
  Z first (baked into the mesh data, never a node rotation). The .blend keeps the barrel on -Y.
"""
import json
import math
import os
import shutil
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

LENGTH = 0.88
BUTT, TIP = -0.346, 0.534          # f of the two ends
GRIP = Vector((0.0, -0.064, -0.087))  # pivot: centre of the pistol grip
SIGHT_U = 0.054                    # height of the sight line over the bore
REAR_SIGHT_F = 0.118
MAG_SEAT = Vector((0.0, 0.096, -0.040))
HANDLE_REST = Vector((0.0, 0.086, 0.013))
TRIGGER_PIVOT = Vector((0.0, 0.004, -0.042))
HANDLE_TRAVEL = 0.055
TRI_BUDGET = (1500, 3000)

MATERIALS = {  # linear base colour, roughness, metallic
    "Wood": ((0.165, 0.056, 0.025), 0.62, 0.0),
    "Metal": ((0.042, 0.044, 0.050), 0.48, 0.55),
    "MetalWorn": ((0.190, 0.195, 0.205), 0.42, 0.65),
}
WOOD, METAL, WORN = range(3)

# ------------------------------------------------------------------ geometry helpers


class Part:
    """One named object made of closed, flat-shaded shells, authored in the design frame."""

    def __init__(self, name, origin=GRIP):
        self.name, self.origin = name, Vector(origin)
        self.verts, self.faces, self.mats = [], [], []

    def shell(self, verts, faces, mat, chamfer=0.0, min_angle=40.0):
        """Adds a closed shell. `chamfer` bevels (1 segment) every edge sharper than `min_angle`."""
        bm = bmesh.new()
        vs = [bm.verts.new(v) for v in verts]
        for f in faces:
            bm.faces.new([vs[i] for i in f])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        if chamfer > 0.0:
            lim = math.radians(min_angle)
            edges = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > lim]
            bmesh.ops.bevel(bm, geom=edges, offset=chamfer, offset_type="OFFSET", segments=1,
                            profile=0.5, affect="EDGES", clamp_overlap=True)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-6)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-6)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        if bm.calc_volume(signed=True) < 0.0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        bm.verts.index_update()
        base = len(self.verts)
        self.verts += [v.co.copy() for v in bm.verts]
        for f in bm.faces:
            self.faces.append([base + v.index for v in f.verts])
            self.mats.append(mat)
        bm.free()

    def loft(self, rings, mat, chamfer=0.0, min_angle=40.0):
        """Closed skin over rings that all have the same number of points."""
        n = len(rings[0])
        verts = [v for ring in rings for v in ring]
        faces = [list(range(n))[::-1], [(len(rings) - 1) * n + i for i in range(n)]]
        for k in range(len(rings) - 1):
            for i in range(n):
                j = (i + 1) % n
                faces.append([k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i])
        self.shell(verts, faces, mat, chamfer, min_angle)

    def plate(self, profile, r0, r1, mat, chamfer=0.0):
        """Side profile [(f, u), ...] extruded across the gun from r0 to r1."""
        self.loft([[(r, f, u) for f, u in profile] for r in (r0, r1)], mat, chamfer)

    def front(self, profile, f0, f1, mat, chamfer=0.0):
        """Front profile [(r, u), ...] extruded along the gun from f0 to f1."""
        self.loft([[(r, f, u) for r, u in profile] for f in (f0, f1)], mat, chamfer)

    def box(self, r, f, u, mat, chamfer=0.0):
        self.plate([(f[0], u[0]), (f[1], u[0]), (f[1], u[1]), (f[0], u[1])], r[0], r[1], mat, chamfer)

    def cyl(self, a, b, r0, r1, mat, sides=8, chamfer=0.0):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        up = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((0, 1, 0))
        x = d.cross(up).normalized()
        y = x.cross(d)
        rings = []
        for c, rad in ((a, r0), (b, r1)):
            rings.append([c + (x * math.cos(t) + y * math.sin(t)) * rad
                          for t in ((i + 0.5) * math.tau / sides for i in range(sides))])
        self.loft(rings, mat, chamfer, 60.0)

    def ring(self, centre, normal, up, rx, ry, thick, mat, sides=8):
        """Small square-section loop (sling swivel)."""
        c, n, y = Vector(centre), Vector(normal).normalized(), Vector(up).normalized()
        x = y.cross(n)
        verts, faces = [], []
        for i in range(sides):
            t = (i + 0.5) * math.tau / sides
            out = x * math.cos(t) * rx + y * math.sin(t) * ry
            w = out.normalized() * thick * 0.5
            h = n * thick * 0.5
            for p in (-w - h, w - h, w + h, h - w):
                verts.append(c + out + p)
        for i in range(sides):
            j = (i + 1) % sides
            for k in range(4):
                m = (k + 1) % 4
                faces.append([i * 4 + k, j * 4 + k, j * 4 + m, i * 4 + m])
        self.shell(verts, faces, mat)

    def rivet(self, side, f, u, r, radius=0.0032, height=0.0014, mat=WORN, sides=6):
        self.cyl((side * (r - 0.002), f, u), (side * (r + height), f, u), radius, radius * 0.72, mat, sides)


def octagon(f, lo, hi, w, cut):
    """Cross-section in the r/u plane: a rectangle with its four corners cut off."""
    return [(-w + cut, f, lo), (w - cut, f, lo), (w, f, lo + cut), (w, f, hi - cut),
            (w - cut, f, hi), (-w + cut, f, hi), (-w, f, hi - cut), (-w, f, lo + cut)]


def along(c, heading, depth, w, cut):
    """Octagon across a path in the f/u plane. Heading 0 points straight down, positive swings forward."""
    h = math.radians(heading)
    ax = Vector((0.0, math.cos(h), math.sin(h)))
    c, d = Vector((0.0, c[0], c[1])), depth * 0.5
    return [c + Vector((r, 0, 0)) + ax * a for r, a in (
        (-w + cut, -d), (w - cut, -d), (w, -d + cut), (w, d - cut),
        (w - cut, d), (-w + cut, d), (-w, d - cut), (-w, -d + cut))]


def arch(f, base, side, top, w, shoulder):
    """Cover cross-section with a rounded top made of five flats."""
    half = [(w, base), (w, side), (w * 0.80, side + (top - side) * shoulder), (w * 0.36, top)]
    pts = half + [(-r, u) for r, u in reversed(half)]
    return [(r, f, u) for r, u in pts]


# ------------------------------------------------------------------ the rifle


def build_parts():
    parts = []

    def part(name, origin=GRIP):
        p = Part(name, origin)
        parts.append(p)
        return p

    W = 0.0180  # receiver half width

    # 1. Receiver: long flat-sided box, a little taller at the rear.
    p = part("Receiver")
    p.plate([(-0.104, -0.036), (-0.092, -0.047), (-0.030, -0.047), (0.050, -0.044), (0.140, -0.041), (0.166, -0.036),
             (0.166, 0.009), (-0.060, 0.013), (-0.104, 0.014)], -W, W, METAL, 0.0026)
    p.box((-0.0165, 0.0165), (0.124, 0.168), (-0.012, 0.022), METAL, 0.002)       # front trunnion
    p.box((-0.0085, 0.0085), (-0.108, -0.090), (0.004, 0.024), METAL, 0.002)      # rear trunnion
    for s in (-1, 1):
        p.box(sorted((s * 0.0165, s * 0.0192)), (0.072, 0.114), (-0.030, -0.017), METAL)  # magwell panel
        for f, u in ((-0.090, -0.004), (-0.090, -0.032), (0.034, -0.037), (0.132, -0.031), (0.154, -0.010)):
            p.rivet(s, f, u, W)

    # 2. Dust cover: rounded top, pressed ribs at the back.
    p = part("DustCover")
    p.loft([arch(-0.099, 0.009, 0.015, 0.026, 0.0150, 0.60), arch(-0.092, 0.009, 0.018, 0.034, 0.0165, 0.62),
            arch(0.1165, 0.006, 0.018, 0.034, 0.0165, 0.62)], METAL)
    for f in (-0.080, -0.062, -0.044, -0.026):
        lo, hi = (0.0135, 0.019, 0.0345, 0.0168, 0.62), (0.0135, 0.0195, 0.0362, 0.0180, 0.62)
        p.loft([arch(f - 0.0045, *lo), arch(f - 0.002, *hi), arch(f + 0.002, *hi), arch(f + 0.0045, *lo)], METAL)

    # 3. Stock: drops toward the butt and widens into a flat steel butt plate.
    p = part("Stock")
    p.loft([octagon(-0.094, -0.036, 0.004, 0.0140, 0.005), octagon(-0.112, -0.041, 0.006, 0.0165, 0.006),
            octagon(-0.150, -0.044, -0.003, 0.0165, 0.007), octagon(-0.215, -0.072, -0.015, 0.0180, 0.007),
            octagon(-0.285, -0.107, -0.021, 0.0200, 0.007), octagon(-0.3405, -0.134, -0.024, 0.0215, 0.007)], WOOD)
    p.loft([octagon(-0.338, -0.1365, -0.0225, 0.0228, 0.007), octagon(-0.343, -0.1380, -0.0220, 0.0232, 0.007),
            octagon(BUTT + 0.0006, -0.1360, -0.0240, 0.0212, 0.006)], METAL)
    for u in (-0.046, -0.113):
        p.cyl((0, -0.3435, u), (0, BUTT, u), 0.0052, 0.0052, WORN)
    p.box((-0.0125, 0.0125), (BUTT + 0.0002, -0.3425), (-0.088, -0.070), WORN)      # butt trap door
    p.plate([(-0.140, -0.004), (-0.096, 0.004), (-0.096, 0.0095), (-0.140, 0.0015)], -0.0060, 0.0060, METAL)  # upper tang
    p.cyl((0, -0.130, -0.001), (0, -0.130, 0.0058), 0.0038, 0.0032, WORN, 6)
    for s in (-1, 1):
        p.rivet(s, -0.300, -0.066, 0.0202, 0.0056, 0.0012, WORN, 8)

    # 4. Pistol grip: raked back 20 degrees.
    p = part("PistolGrip")
    rake = math.radians(20)

    def grip_at(t):
        return (-0.0475 - math.sin(rake) * t, -0.041 - math.cos(rake) * t)

    p.loft([along(grip_at(-0.008), -8, 0.042, 0.0125, 0.005), along(grip_at(0.012), -18, 0.043, 0.0140, 0.006),
            along(grip_at(0.045), -20, 0.038, 0.0155, 0.007), along(grip_at(0.080), -20, 0.041, 0.0165, 0.007),
            along(grip_at(0.101), -20, 0.045, 0.0165, 0.007), along(grip_at(0.107), -20, 0.038, 0.0130, 0.006)], WOOD)
    a, b = grip_at(0.104), grip_at(0.109)
    p.cyl((0, a[0], a[1]), (0, b[0], b[1]), 0.0055, 0.005, WORN, 6)
    for s in (-1, 1):
        c = grip_at(0.022)
        p.rivet(s, c[0], c[1], 0.0146, 0.0036, 0.0012, WORN, 6)

    # 5. Trigger guard, magazine catch, trigger.
    p = part("TriggerGuard")
    path = [(-0.022, -0.0445), (-0.0205, -0.064), (-0.013, -0.0775), (0.026, -0.0775), (0.043, -0.066), (0.047, -0.043)]
    out, inn = [], []
    for i, (f, u) in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        d = Vector((b[0] - a[0], b[1] - a[1])).normalized() * 0.0017
        out.append((f + d.y, u - d.x))
        inn.append((f - d.y, u + d.x))
    p.loft([[(-0.0065, o[0], o[1]), (0.0065, o[0], o[1]), (0.0065, i[0], i[1]), (-0.0065, i[0], i[1])]
            for o, i in zip(out, inn)], METAL)
    p.box((-0.0100, 0.0100), (0.034, 0.053), (-0.0485, -0.041), METAL, 0.0012)
    p.plate([(0.0500, -0.040), (0.0555, -0.040), (0.0545, -0.066), (0.0510, -0.074), (0.0490, -0.072)], -0.0070, 0.0070, WORN)
    p = part("Trigger", TRIGGER_PIVOT)
    p.plate([(0.000, -0.039), (0.010, -0.039), (0.0085, -0.050), (0.0068, -0.058), (0.0078, -0.066), (0.0115, -0.0725),
             (0.0065, -0.0715), (0.0025, -0.064), (0.0010, -0.054)], -0.0038, 0.0038, WORN)

    # 6. Magazine: the banana. Five tapered segments swinging forward.
    p = part("Magazine", MAG_SEAT)
    headings, seg = [0, 9, 20, 32, 43], 0.0425
    c = Vector((0.0950, -0.0290))
    stations = [(c.copy(), 0.0)]
    for i, h in enumerate(headings):
        a = math.radians(h)
        c = c + Vector((math.sin(a), -math.cos(a))) * seg
        nxt = headings[i + 1] if i + 1 < len(headings) else h + 4
        stations.append((c.copy(), (h + nxt) * 0.5))

    def mag_size(i):
        k = i / 5.0
        return 0.067 - 0.010 * k, 0.0136 - 0.0012 * k

    p.loft([along(pos, h, *mag_size(i), 0.0038) for i, (pos, h) in enumerate(stations)], METAL)
    for i in range(5):  # horizontal pressed ridges, two per segment below the receiver
        for t in ((0.62,) if i == 0 else (0.2, 0.68)):
            (a, ha), (b, hb) = stations[i], stations[i + 1]
            d, w = mag_size(i + t)
            h = ha + (hb - ha) * t
            step = (b - a).normalized()
            m = a.lerp(b, t)
            p.loft([along(m - step * 0.0042, h, d - 0.016, w - 0.0010, 0.0020),
                    along(m, h, d - 0.018, w + 0.0015, 0.0020),
                    along(m + step * 0.0042, h, d - 0.016, w - 0.0010, 0.0020)], METAL)
    end, h = stations[-1]
    step = Vector((math.sin(math.radians(h)), -math.cos(math.radians(h))))
    p.loft([along(end - step * 0.004, h, 0.0605, 0.0140, 0.004), along(end + step * 0.004, h, 0.0605, 0.0140, 0.004)], WORN)

    # 7. Lower handguard with palm swell, steel cap.
    p = part("LowerHandguard")
    p.loft([octagon(0.1655, -0.0360, 0.008, 0.0175, 0.006), octagon(0.176, -0.0405, 0.009, 0.0205, 0.008),
            octagon(0.225, -0.0420, 0.009, 0.0225, 0.009), octagon(0.275, -0.0385, 0.009, 0.0205, 0.008),
            octagon(0.316, -0.0330, 0.009, 0.0185, 0.007)], WOOD)
    p.loft([octagon(0.314, -0.0345, 0.011, 0.0195, 0.007), octagon(0.325, -0.0335, 0.011, 0.0188, 0.007)], METAL)

    # 8. Gas tube, its wood cover, and the gas block.
    p = part("UpperHandguard")
    p.loft([arch(0.171, 0.0100, 0.026, 0.0400, 0.0175, 0.60), arch(0.180, 0.0100, 0.027, 0.0440, 0.0185, 0.60),
            arch(0.270, 0.0100, 0.026, 0.0425, 0.0172, 0.60), arch(0.300, 0.0100, 0.025, 0.0395, 0.0160, 0.60)], WOOD)
    p.cyl((0, 0.172, 0.0255), (0, 0.350, 0.0255), 0.0095, 0.0095, METAL)
    for f in (0.299, 0.318):
        p.cyl((0, f, 0.0255), (0, f + 0.007, 0.0255), 0.0130, 0.0130, METAL)
    for s in (-1, 1):  # vent slots between the two wood halves
        for f in (0.205, 0.250):
            p.box(sorted((s * 0.0150, s * 0.0190)), (f, f + 0.026), (0.0120, 0.0165), METAL)
    p.plate([(0.338, -0.0125), (0.374, -0.0125), (0.374, 0.0115), (0.354, 0.0360), (0.338, 0.0380)], -0.0118, 0.0118, METAL, 0.0020)
    p.cyl((0, 0.3555, -0.004), (0, 0.3555, -0.0205), 0.0060, 0.0050, METAL, 6)

    # 9. Barrel and cleaning rod.
    p = part("Barrel")
    p.cyl((0, 0.150, 0), (0, 0.512, 0), 0.0088, 0.0080, METAL)
    p.cyl((0, 0.318, -0.0165), (0, 0.482, -0.0165), 0.0030, 0.0030, WORN, 6)

    # 10. Front sight: triangular block, protective ears, post.
    p = part("FrontSight")
    p.plate([(0.438, -0.0205), (0.472, -0.0205), (0.478, -0.0125), (0.478, 0.0115), (0.438, 0.0115), (0.434, 0.0040), (0.434, -0.0125)],
            -0.0115, 0.0115, METAL, 0.0018)
    p.plate([(0.436, 0.0090), (0.476, 0.0090), (0.466, 0.0430), (0.449, 0.0430)], -0.0070, 0.0070, METAL, 0.0016)
    for s in (-1, 1):
        p.front([(s * 0.0052, 0.0395), (s * 0.0092, 0.0395), (s * 0.0108, 0.0520), (s * 0.0090, 0.0625),
                 (s * 0.0064, 0.0625), (s * 0.0078, 0.0520)], 0.4505, 0.4645, METAL)
    p.loft([[(-0.0040, 0.4550, 0.042), (0.0040, 0.4550, 0.042), (0.0040, 0.4600, 0.042), (-0.0040, 0.4600, 0.042)],
            [(-0.0034, 0.4555, SIGHT_U), (0.0034, 0.4555, SIGHT_U), (0.0034, 0.4595, SIGHT_U), (-0.0034, 0.4595, SIGHT_U)]], METAL)

    # 11. Rear sight: block on the trunnion, ramped leaf, notch.
    p = part("RearSight")
    p.plate([(0.1150, 0.0180), (0.1695, 0.0180), (0.1695, 0.0340), (0.1600, 0.0420), (0.1430, 0.0360), (0.1150, 0.0395)],
            -0.0135, 0.0135, METAL, 0.0018)
    p.plate([(REAR_SIGHT_F + 0.002, 0.0420), (0.1600, 0.0360), (0.1640, 0.0420), (REAR_SIGHT_F + 0.002, 0.0490)], -0.0062, 0.0062, METAL)
    for s in (-1, 1):
        p.box(sorted((s * 0.0055, s * 0.0088)), (0.1400, 0.1440), (0.0380, 0.0455), WORN)  # range slider
    p.front([(-0.0092, 0.0370), (0.0092, 0.0370), (0.0092, 0.0555), (0.0044, 0.0555), (0.0034, 0.0500),
             (-0.0034, 0.0500), (-0.0044, 0.0555), (-0.0092, 0.0555)], REAR_SIGHT_F - 0.0025, REAR_SIGHT_F + 0.003, METAL)

    # 12. Muzzle: short wider cylinder, slant cut (lower lip longest), recessed bore.
    p = part("Muzzle")
    sides, radius = 8, 0.0122
    ang = [(i + 0.5) * math.tau / sides for i in range(sides)]
    slant = 0.45
    mid = TIP - slant * radius * math.sin(ang[1])  # the lower lip ends exactly at TIP

    def circle(rad, f, s=0.0):
        return [(rad * math.cos(a), f - s * rad * math.sin(a), rad * math.sin(a)) for a in ang]

    p.loft([circle(0.0105, 0.492), circle(radius, 0.496), circle(radius, mid, slant), circle(0.0075, mid, slant),
            circle(0.0070, 0.514)], METAL)

    # 13. Charging handle and the bolt carrier it rides on.
    p = part("ChargingHandle", HANDLE_REST)
    p.box((0.0120, 0.0176), (0.036, 0.106), (0.0075, 0.0190), WORN, 0.0010)
    p.plate([(0.078, 0.0085), (0.094, 0.0085), (0.094, 0.0165), (0.078, 0.0165)], 0.0165, 0.0230, METAL, 0.0010)
    p.cyl((0.0220, 0.0860, 0.0125), (0.0360, 0.0835, 0.0145), 0.0050, 0.0062, METAL)
    p.cyl((0.0355, 0.0836, 0.0144), (0.0385, 0.0830, 0.0148), 0.0062, 0.0046, METAL)

    # 14. Selector lever.
    p = part("SelectorLever")
    p.plate([(-0.060, -0.0200), (-0.048, -0.0245), (-0.036, -0.0190), (0.060, -0.0065), (0.063, -0.0020), (0.060, 0.0030),
             (-0.040, -0.0040), (-0.056, -0.0075)], 0.0172, 0.0204, WORN)
    p.box((0.0195, 0.0235), (0.050, 0.060), (-0.0035, -0.0008), WORN)
    p.cyl((0.0190, -0.047, -0.0145), (0.0222, -0.047, -0.0145), 0.0056, 0.0046, METAL)

    # 15. Sling loops.
    p = part("SlingLoopFront")
    p.box((-0.0200, -0.0105), (0.3435, 0.3505), (-0.0070, -0.0010), METAL)
    p.ring((-0.0190, 0.3470, -0.0140), (1, 0, 0), (0, 0, 1), 0.0085, 0.0110, 0.0030, WORN)
    p = part("SlingLoopRear")
    p.box((-0.0235, -0.0150), (-0.2560, -0.2340), (-0.0660, -0.0590), METAL)
    p.ring((-0.0225, -0.2450, -0.0730), (1, 0, 0), (0, 0, 1), 0.0125, 0.0110, 0.0030, WORN)
    return parts


EMPTIES = {"Muzzle_Point": Vector((0, TIP, 0)), "ADS_Point": Vector((0, REAR_SIGHT_F, SIGHT_U))}

# ------------------------------------------------------------------ Blender objects


def to_blender(v):
    """Design point -> Blender point, pivot at the grip, barrel along -Y."""
    v = Vector(v) - GRIP
    return Vector((-v.x, -v.y, v.z))


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for d in list(coll):
            coll.remove(d)


def make_materials():
    out = []
    for name, (rgb, rough, metal) in MATERIALS.items():
        m = bpy.data.materials.new(name)
        if m.node_tree is None:
            m.use_nodes = True
        bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        # Viewport / Workbench colour, metal lifted a little so near-black parts read in the renders.
        m.diffuse_color = (*[c * 0.7 if metal else c * 0.75 for c in rgb], 1.0)
        m.roughness = rough
        m.use_backface_culling = True
        out.append(m)
    return out


def box_uv(mesh):
    uv = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        n = poly.normal
        axis = max(range(3), key=lambda i: abs(n[i]))
        for li in poly.loop_indices:
            co = mesh.vertices[mesh.loops[li].vertex_index].co
            a, b = {0: (co.y, co.z), 1: (co.x, co.z), 2: (co.y, co.x)}[axis]
            uv.data[li].uv = (a / LENGTH + 0.5, b / LENGTH + 0.5)


def make_objects(parts):
    coll = bpy.context.scene.collection
    mats = make_materials()
    root = bpy.data.objects.new("AK47_Root", None)
    root.empty_display_size = 0.05
    coll.objects.link(root)
    objs = {}
    for p in parts:
        origin = to_blender(p.origin)
        mesh = bpy.data.meshes.new(p.name)
        mesh.from_pydata([to_blender(v) - origin for v in p.verts], [], p.faces)
        used = sorted(set(p.mats))
        for i in used:
            mesh.materials.append(mats[i])
        mesh.polygons.foreach_set("material_index", [used.index(i) for i in p.mats])
        mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))
        mesh.update()
        box_uv(mesh)
        mesh.validate()
        o = bpy.data.objects.new(p.name, mesh)
        o.location = origin
        coll.objects.link(o)
        o.parent = root
        objs[p.name] = o
    for name, pos in EMPTIES.items():
        e = bpy.data.objects.new(name, None)
        e.empty_display_type, e.empty_display_size = "ARROWS", 0.02
        e.location = to_blender(pos)
        coll.objects.link(e)
        e.parent = root
        objs[name] = e
    bpy.context.view_layer.update()
    return root, objs


# ------------------------------------------------------------------ quality checks


def islands(bm):
    seen, out = set(), []
    for f in bm.faces:
        if f in seen:
            continue
        stack, group = [f], []
        seen.add(f)
        while stack:
            g = stack.pop()
            group.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in seen:
                        seen.add(h)
                        stack.append(h)
        out.append(group)
    return out


def quality_check(root, objs):
    errors, total, shells, trees = [], 0, [], {}
    lo, hi = Vector((9,) * 3), Vector((-9,) * 3)
    print("\n== AK-47 quality check ==")
    for name, o in objs.items():
        if tuple(o.scale) != (1, 1, 1) or tuple(o.rotation_euler) != (0, 0, 0) or o.parent != root:
            errors.append("%s has an unapplied transform or wrong parent" % name)
        if o.type != "MESH":
            continue
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.transform(o.matrix_world)
        tris = sum(len(f.verts) - 2 for f in bm.faces)
        total += tris
        print("  %-16s %5d tris" % (name, tris))
        if any(len(e.link_faces) != 2 for e in bm.edges):
            errors.append("%s is not closed" % name)
        if any(not e.is_contiguous for e in bm.edges):
            errors.append("%s has inconsistent winding" % name)
        if any(f.calc_area() < 1e-9 for f in bm.faces):
            errors.append("%s has degenerate faces" % name)
        for v in bm.verts:
            lo = Vector(map(min, lo, v.co))
            hi = Vector(map(max, hi, v.co))
        trees[name] = BVHTree.FromBMesh(bm)
        for group in islands(bm):
            idx = {}
            for f in group:
                for v in f.verts:
                    idx.setdefault(v, len(idx))
            pts = [v.co.copy() for v in idx]
            polys = [[idx[v] for v in f.verts] for f in group]
            vol = sum(pts[q[0]].dot(pts[q[i]].cross(pts[q[i + 1]])) for q in polys for i in range(1, len(q) - 1)) / 6.0
            if vol <= 0.0:
                errors.append("%s has a shell with inward normals" % name)
            shells.append((name, BVHTree.FromPolygons(pts, polys), pts))
        bm.free()
    print("  %-16s %5d tris (budget %d-%d), %d shells" % ("TOTAL", total, *TRI_BUDGET, len(shells)))
    if not TRI_BUDGET[0] <= total <= TRI_BUDGET[1]:
        errors.append("tri count %d is out of budget" % total)
    size = hi - lo
    print("  size %.3f x %.3f x %.3f m (width, length, height)" % tuple(size))
    if abs(size.y - LENGTH) > LENGTH * 0.01:
        errors.append("length is %.4f m" % size.y)

    # Floating pieces: every shell must reach the receiver through touching shells.
    reached, stack = {0}, [0]
    while stack:
        a = stack.pop()
        for b in range(len(shells)):
            if b not in reached and shells[a][1].overlap(shells[b][1]):
                reached.add(b)
                stack.append(b)
    for i, s in enumerate(shells):
        if i not in reached:
            errors.append("%s: a shell floats near %s" % (s[0], [round(x, 3) for x in (sum(s[2], Vector((0, 0, 0))) / len(s[2]))]))

    # Parts that must never cut into each other, at rest and through their animation range.
    def clash(a, b, why, move=None):
        bm = bmesh.new()
        bm.from_mesh(objs[a].data)
        bm.transform((move or Matrix()) @ objs[a].matrix_world)
        if BVHTree.FromBMesh(bm).overlap(trees[b]):
            errors.append("%s cuts into %s %s" % (a, b, why))
        bm.free()

    for a, b in (("Magazine", "TriggerGuard"), ("Magazine", "LowerHandguard"), ("Trigger", "TriggerGuard"),
                 ("Trigger", "PistolGrip"), ("PistolGrip", "TriggerGuard"), ("ChargingHandle", "SelectorLever"),
                 ("SelectorLever", "PistolGrip"), ("RearSight", "UpperHandguard"), ("FrontSight", "UpperHandguard"),
                 ("Muzzle", "FrontSight")):
        clash(a, b, "at rest")
    clash("ChargingHandle", "SelectorLever", "when pulled back", Matrix.Translation((0, HANDLE_TRAVEL, 0)))
    pivot = Matrix.Translation(objs["Trigger"].location)
    pulled = pivot @ Matrix.Rotation(math.radians(18), 4, "X") @ pivot.inverted()
    clash("Trigger", "TriggerGuard", "when pulled", pulled)
    clash("Trigger", "PistolGrip", "when pulled", pulled)

    # Sight picture: clear just above the post tip, post filled just below it.
    eye = to_blender((0, REAR_SIGHT_F - 0.22, SIGHT_U))
    fwd = Vector((0, -1, 0))
    for name, tree in trees.items():
        if tree.ray_cast(eye + Vector((0, 0, 0.0006)), fwd)[0] is not None:
            errors.append("%s blocks the sight line" % name)
    hit = [n for n, t in trees.items() if t.ray_cast(eye - Vector((0, 0, 0.0006)), fwd)[0] is not None]
    if hit != ["FrontSight"]:
        errors.append("sight line should end on the front post, hits %s" % hit)
    if (objs["Muzzle_Point"].location - Vector((0, lo.y, -GRIP.z))).length > 1e-4:
        errors.append("Muzzle_Point is not at the muzzle tip")
    for e in errors:
        print("  FAIL", e)
    print("  ALL CHECKS PASSED" if not errors else "  %d PROBLEM(S)" % len(errors))
    return errors


# ------------------------------------------------------------------ renders


def render_views(folder):
    os.makedirs(folder, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x = sc.render.resolution_y = 512
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "Standard"
    if sc.world is None:
        sc.world = bpy.data.worlds.new("World")
    sc.world.color = (0.30, 0.30, 0.31)
    sh = sc.display.shading
    sh.color_type = "MATERIAL"
    sh.background_type = "WORLD"
    sh.show_backface_culling = True
    cam = bpy.data.objects.new("ReviewCam", bpy.data.cameras.new("ReviewCam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.clip_start = 0.005
    centre = to_blender((0, (BUTT + TIP) / 2, -0.078))

    def shot(name, pos, target, up, ortho=0.0, fov=60.0):
        d = (Vector(target) - Vector(pos)).normalized()
        right = d.cross(Vector(up)).normalized()
        rot = Matrix((right, right.cross(d), -d)).transposed()
        cam.matrix_world = Matrix.Translation(pos) @ rot.to_4x4()
        cam.data.type = "ORTHO" if ortho else "PERSP"
        if ortho:
            cam.data.ortho_scale = ortho
        else:
            cam.data.angle = math.radians(fov)
        # The plain name is the flat-lit review render; *_shaded has studio light, to see the facets.
        for suffix, light in (("", "FLAT"), ("_shaded", "STUDIO")):
            sh.light = light
            sh.show_cavity = light == "FLAT"
            if sh.show_cavity:
                sh.cavity_type = "BOTH"
                sh.cavity_ridge_factor, sh.cavity_valley_factor = 2.0, 1.2
            sc.render.filepath = os.path.join(folder, name + suffix + ".png")
            bpy.ops.render.render(write_still=True)

    z = Vector((0, 0, 1))
    shot("side", centre + Vector((-2, 0, 0)), centre, z, 0.92)
    shot("side_left", centre + Vector((2, 0, 0)), centre, z, 0.92)
    shot("top", centre + Vector((0, 0, 2)), centre, Vector((-1, 0, 0)), 0.92)
    shot("front", centre + Vector((0, -2, 0)), centre, z, 0.36)
    shot("first_person", to_blender((0.17, -0.42, 0.20)), to_blender((-0.025, 0.10, -0.035)), z, 0, 62)
    shot("ads", to_blender((0, REAR_SIGHT_F - 0.22, SIGHT_U)), to_blender((0, 1.0, SIGHT_U)), z, 0, 30)
    shot("three_quarter", to_blender((0.75, 0.75, 0.28)), centre, z, 0, 42)
    bpy.data.cameras.remove(cam.data)  # removes the object too; keeps the .blend clean


# ------------------------------------------------------------------ export


def turn_around(objs):
    """180 degrees around Z, baked into mesh data and origins. Its own inverse."""
    for o in objs.values():
        o.location = (-o.location.x, -o.location.y, o.location.z)
        if o.type == "MESH":
            for v in o.data.vertices:
                v.co = (-v.co.x, -v.co.y, v.co.z)
            o.data.update()


def export_glb(path, root, objs):
    turn_around(objs)
    bpy.ops.object.select_all(action="DESELECT")
    for o in (root, *objs.values()):
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=False, export_animations=False, export_materials="EXPORT")
    turn_around(objs)


def install(folder, glb, objs):
    """Game copy plus the markers WeaponModels reads: x forward, y up, z right, from the trigger / bore."""
    os.makedirs(folder, exist_ok=True)
    shutil.copyfile(glb, os.path.join(folder, "ak47.glb"))

    def side(v):
        return [round(v[1], 4), round(v[2], 4), round(v[0], 4)]

    own = {"Mag": ["Magazine"], "Action": ["ChargingHandle"], "Trigger": ["Trigger"]}
    taken = {n for names in own.values() for n in names}
    body = [n for n, o in objs.items() if o.type == "MESH" and n not in taken]
    meta = {
        "real": "AK-47, built by tools/weapons/ak47/build_ak47.py",
        "length": LENGTH, "sight_kind": "iron", "round": "",
        "forward": "-z", "origin": side(GRIP), "parts": {"Body": body, **own},
        "markers": {"Muzzle": side(EMPTIES["Muzzle_Point"]), "Sight": side(EMPTIES["ADS_Point"]),
                    "GripR": side((0, -0.060, -0.072)), "GripL": side((0, 0.240, -0.022))},
    }
    with open(os.path.join(folder, "ak47.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(meta, f, indent=2)
        f.write("\n")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def opt(name):
        return os.path.abspath(argv[argv.index(name) + 1]) if name in argv else ""

    here = os.path.dirname(os.path.abspath(__file__)) if os.path.isfile(globals().get("__file__", "")) \
        else os.path.dirname(bpy.data.filepath)  # unsaved Text Editor script: use the .blend's folder
    out = opt("--out") or here
    if not out:
        raise RuntimeError("Save the .blend first, so the script knows where to write")
    os.makedirs(out, exist_ok=True)
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    clear_scene()
    root, objs = make_objects(build_parts())
    errors = quality_check(root, objs)
    if "--no-render" not in argv:
        render_views(os.path.join(out, "renders"))
    if errors:
        raise RuntimeError("Quality check failed: " + "; ".join(errors))
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "ak47.blend"))
    glb = os.path.join(out, "AK47.glb")
    export_glb(glb, root, objs)
    if opt("--game"):
        install(opt("--game"), glb, objs)
    print("wrote", glb)


if __name__ == "__main__":
    main()
