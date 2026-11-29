"""
Builds the low-poly UMP-45 for Godot 4: meshes, QA checks, review renders, .blend and .glb.

  blender -b --factory-startup -P build_ump45.py

Works in Blender 4.x and 5.x, headless or from the Text Editor. WARNING: it clears the open scene.
Outputs go next to this script: ump45.blend, UMP45.glb and renders/. Options, after a "--":
  --out DIR     write the outputs somewhere else
  --game DIR    also install the model as DIR/smg.glb, with its markers in DIR/smg.json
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

LENGTH = 0.69
BUTT, TIP = -0.2725, 0.4175           # f of the two ends
GRIP = Vector((0.0, -0.053, -0.086))  # pivot: centre of the pistol grip
SIGHT_U = 0.0640                      # height of the sight line over the bore
REAR_SIGHT_F, SIGHT_POST_F = -0.0760, 0.3270
MAG_SEAT = Vector((0.0, 0.1005, -0.0400))
MAG_BOTTOM = -0.1842                  # 0.18 x LENGTH below the magwell
HANDLE_REST = Vector((0.0, 0.1920, 0.0170))
TRIGGER_PIVOT = Vector((0.0, 0.0060, -0.0400))
HANDLE_TRAVEL = 0.055
TRI_BUDGET = (1500, 3000)

MATERIALS = {  # linear base colour, roughness, metallic
    "Polymer": ((0.034, 0.035, 0.038), 0.85, 0.0),
    "Metal": ((0.074, 0.078, 0.088), 0.48, 0.55),
    "MetalWorn": ((0.190, 0.195, 0.205), 0.42, 0.65),
}
POLYMER, METAL, WORN = range(3)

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

    def band(self, outer, inner, place, a, b, mat, chamfer=0.0):
        """Closed frame with a hole through it: two matching outlines extruded from a to b."""
        n = len(outer)
        verts = [place(x, y, d) for d in (a, b) for loop in (outer, inner) for x, y in loop]
        faces = []
        for i in range(n):
            j = (i + 1) % n
            for k, m in ((0, 1), (1, 3), (3, 2), (2, 0)):
                faces.append([k * n + i, k * n + j, m * n + j, m * n + i])
        self.shell(verts, faces, mat, chamfer)

    def loop(self, outer, inner, r0, r1, mat, chamfer=0.0):
        """Side-view (f, u) frame: the skeleton stock."""
        self.band(outer, inner, lambda f, u, r: (r, f, u), r0, r1, mat, chamfer)

    def hood(self, outer, inner, f0, f1, mat, chamfer=0.0):
        """Front-view (r, u) frame: sight hood and aperture."""
        self.band(outer, inner, lambda r, u, f: (r, f, u), f0, f1, mat, chamfer)

    def tube_box(self, axis, ox, oy, ix, iy, a, b, mat, chamfer=0.0):
        """Rectangular frame through axis 0 (r: ranges are f, u) or 2 (u: ranges are r, f)."""
        def quad(x, y):
            return [(x[0], y[0]), (x[1], y[0]), (x[1], y[1]), (x[0], y[1])]
        place = (lambda f, u, r: (r, f, u)) if axis == 0 else (lambda r, f, u: (r, f, u))
        self.band(quad(ox, oy), quad(ix, iy), place, a, b, mat, chamfer)

    def slotted(self, slots, f_range, u_range, slot_u, r0, r1, mat):
        """One closed side panel with rectangular slots cut right through it."""
        fs = [f_range[0], *[x for s in slots for x in s], f_range[1]]
        us = [u_range[0], *slot_u, u_range[1]]
        solid = {(i, j) for i in range(len(fs) - 1) for j in range(3) if not (j == 1 and i % 2 == 1)}
        cols, n = len(fs), len(fs) * 4
        verts = [(r, f, u) for r in (r0, r1) for u in us for f in fs]
        faces = []
        for i, j in sorted(solid):
            c = [j * cols + i, j * cols + i + 1, (j + 1) * cols + i + 1, (j + 1) * cols + i]
            faces += [c, [x + n for x in c]]
            for k, d in enumerate(((0, -1), (1, 0), (0, 1), (-1, 0))):
                if (i + d[0], j + d[1]) not in solid:
                    a, b = c[k], c[(k + 1) % 4]
                    faces.append([a, b, b + n, a + n])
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


# ------------------------------------------------------------------ the gun


def build_parts():
    parts = []

    def part(name, origin=GRIP):
        p = Part(name, origin)
        parts.append(p)
        return p

    W = 0.0185  # upper receiver half width

    # 1. Receiver: long flat-sided box. The lower half is a touch narrower, which gives the seam.
    p = part("Receiver")
    p.plate([(-0.1000, -0.0130), (0.2100, -0.0130), (0.2100, 0.0340), (-0.1000, 0.0340)], -W, W, POLYMER, 0.0026)
    p.plate([(-0.1000, -0.0340), (-0.0880, -0.0400), (0.1500, -0.0400), (0.1640, -0.0330), (0.2100, -0.0330),
             (0.2100, -0.0110), (-0.1000, -0.0110)], -0.0172, 0.0172, POLYMER, 0.0022)
    p.tube_box(2, (-0.0185, 0.0185), (0.0735, 0.1275), (-0.0150, 0.0150), (0.0785, 0.1225), -0.0600, -0.0370,
               POLYMER, 0.0016)                                                   # hollow magwell
    p.tube_box(0, (0.0140, 0.0880), (-0.0010, 0.0240), (0.0190, 0.0830), (0.0030, 0.0200), W - 0.002, W + 0.0012,
               METAL)                                                             # ejection port bezel
    p.box((W - 0.002, W + 0.0004), (0.0170, 0.0850), (0.0015, 0.0215), WORN)       # bolt, seen in the port
    p.box((-W - 0.0004, -W + 0.002), (0.1240, 0.2050), (0.0125, 0.0215), METAL)    # charging handle slot
    for s in (-1, 1):
        p.box(sorted((s * (W - 0.002), s * (W + 0.0010))), (-0.0860, -0.0180), (0.0090, 0.0160), POLYMER)  # side rib
        for f, u in ((-0.0880, -0.0250), (0.0620, -0.0250), (0.1960, -0.0240)):
            p.rivet(s, f, u, 0.0172)
        p.rivet(s, 0.1080, -0.0040, W, 0.0038)

    # 2. Top rail: strip with evenly spaced blocks, on top of receiver and handguard.
    p = part("TopRail")
    p.box((-0.0105, 0.0105), (-0.0960, 0.3430), (0.0290, 0.0405), METAL, 0.0012)
    for i in range(17):
        f = -0.0520 + i * 0.0215
        p.box((-0.0125, 0.0125), (f - 0.0055, f + 0.0055), (0.0390, 0.0455), METAL)

    # 3. Skeleton stock: hinge block, hollow frame, flat butt pad.
    p = part("Stock")
    p.box((-0.0150, 0.0150), (-0.1140, -0.0970), (-0.0300, 0.0290), METAL, 0.0022)
    p.cyl((-0.0135, -0.1130, -0.0330), (-0.0135, -0.1130, 0.0320), 0.0050, 0.0050, WORN)
    p.loop([(-0.1080, 0.0300), (-0.1080, -0.0320), (-0.2620, -0.0680), (-0.2620, 0.0300)],
           [(-0.1240, 0.0135), (-0.1240, -0.0200), (-0.2460, -0.0485), (-0.2460, 0.0135)], -0.0105, 0.0105, POLYMER, 0.0022)
    p.plate([(BUTT + 0.0050, -0.0800), (-0.2570, -0.0770), (-0.2540, -0.0700), (-0.2540, 0.0280), (-0.2570, 0.0345),
             (BUTT + 0.0050, 0.0345)], -0.0150, 0.0150, POLYMER, 0.0020)
    p.box((-0.0160, 0.0160), (BUTT, BUTT + 0.0060), (-0.0805, 0.0350), METAL, 0.0018)
    for s in (-1, 1):
        p.rivet(s, -0.1160, 0.0220, 0.0105, 0.0042)

    # 4. Pistol grip: raked back 15 degrees, ridged.
    p = part("PistolGrip")
    rake = math.radians(15)

    def grip_at(t):
        return (-0.0395 - math.sin(rake) * t, -0.0360 - math.cos(rake) * t)

    p.loft([along(grip_at(-0.004), -4, 0.0540, 0.0150, 0.005), along(grip_at(0.012), -12, 0.0470, 0.0158, 0.006),
            along(grip_at(0.030), -15, 0.0420, 0.0165, 0.007), along(grip_at(0.070), -15, 0.0430, 0.0172, 0.007),
            along(grip_at(0.098), -15, 0.0480, 0.0172, 0.007), along(grip_at(0.104), -15, 0.0440, 0.0150, 0.006)], POLYMER)
    for t in (0.052, 0.062, 0.072, 0.082):
        d = 0.0430 + max(0.0, t - 0.070) * 0.18
        p.loft([along(grip_at(t + k), -15, d + grow * 2 - 0.0010, 0.0165 + grow, 0.007)
                for k, grow in ((-0.0034, 0), (0, 0.0020), (0.0034, 0))], POLYMER)
    for s in (-1, 1):
        c = grip_at(0.030)
        p.rivet(s, c[0], c[1], 0.0163, 0.0036, 0.0014)

    # 5. Trigger guard: big squared loop running from the grip to the magwell. Trigger inside it.
    p = part("TriggerGuard")
    out = [(-0.0360, -0.0890), (0.0590, -0.0890), (0.0710, -0.0770), (0.0710, -0.0370)]
    inn = [(-0.0360, -0.0820), (0.0561, -0.0820), (0.0641, -0.0740), (0.0641, -0.0370)]
    p.loft([[(-0.0080, o[0], o[1]), (0.0080, o[0], o[1]), (0.0080, i[0], i[1]), (-0.0080, i[0], i[1])]
            for o, i in zip(out, inn)], POLYMER)
    p.plate([(0.0700, -0.0700), (0.0745, -0.0660), (0.0745, -0.0560), (0.0700, -0.0560)], -0.0095, 0.0095, WORN)  # mag catch
    p = part("Trigger", TRIGGER_PIVOT)
    p.plate([(-0.0020, -0.0375), (0.0130, -0.0375), (0.0115, -0.0500), (0.0100, -0.0590), (0.0115, -0.0680), (0.0160, -0.0760),
             (0.0105, -0.0750), (0.0050, -0.0660), (0.0030, -0.0550)], -0.0040, 0.0040, WORN)

    # 6. Magazine: straight box, slight taper, ridges, thick base plate. 0.18 L shows below the magwell.
    p = part("Magazine", MAG_SEAT)
    cf, top, bottom = MAG_SEAT.y, -0.0375, MAG_BOTTOM

    def mag_ring(u, grow=0.0):
        k = (top - u) / (top - bottom)
        return along((cf, u), 0, 0.0400 - 0.0035 * k + 2 * grow, 0.0135 - 0.0012 * k + grow, 0.0030)

    p.loft([mag_ring(top), mag_ring(bottom + 0.006)], METAL)
    for i in range(5):
        u = -0.0765 - i * 0.0180
        p.loft([mag_ring(u + 0.0036, -0.0006), mag_ring(u, 0.0014), mag_ring(u - 0.0036, -0.0006)], METAL)
    p.box((-0.0155, 0.0155), (cf - 0.0215, cf + 0.0240), (bottom, bottom + 0.0130), POLYMER, 0.0024)
    p.box((-0.0060, 0.0060), (cf - 0.0235, cf - 0.0205), (bottom + 0.0030, bottom + 0.0095), WORN)

    # 7. Handguard: squared, with three real slots per side over a metal heat shield.
    p = part("Handguard")
    F0, F1 = 0.2060, 0.3520
    half = [(0.0130, -0.0350), (0.0198, -0.0285), (0.0198, -0.0165), (0.0140, -0.0165), (0.0140, 0.0150), (0.0198, 0.0150),
            (0.0198, 0.0270), (0.0150, 0.0325)]
    p.front(half + [(-r, u) for r, u in reversed(half)], F0, F1, POLYMER)
    p.box((-0.0150, 0.0150), (0.2180, 0.3390), (-0.0150, 0.0140), METAL)
    slots = [(0.2260 + i * 0.0390, 0.2550 + i * 0.0390) for i in range(3)]
    for s in (-1, 1):
        p.slotted(slots, (F0 + 0.0004, F1 - 0.0004), (-0.0170, 0.0155), (-0.0085, 0.0070),
                  *sorted((s * 0.0130, s * 0.0194)), POLYMER)
        p.rivet(s, 0.3440, 0.0215, 0.0198, 0.0030)
    p.front([(-0.0165, -0.0290), (0.0165, -0.0290), (0.0165, 0.0260), (-0.0165, 0.0260)], 0.3500, 0.3555, METAL, 0.0018)

    # 8. Barrel.
    p = part("Barrel")
    p.cyl((0, 0.3300, 0), (0, 0.3950, 0), 0.0088, 0.0088, METAL)
    p.cyl((0, 0.3540, 0), (0, 0.3610, 0), 0.0130, 0.0118, METAL)

    # 9. Front sight: boxy hood around a post.
    p = part("FrontSight")
    p.plate([(0.3060, 0.0390), (0.3420, 0.0390), (0.3380, 0.0510), (0.3160, 0.0510)], -0.0115, 0.0115, METAL, 0.0018)
    out = [(-0.0130, 0.0490), (0.0130, 0.0490), (0.0130, 0.0720), (0.0085, 0.0785), (-0.0085, 0.0785), (-0.0130, 0.0720)]
    inn = [(-0.0098, 0.0525), (0.0098, 0.0525), (0.0098, 0.0706), (0.0070, 0.0752), (-0.0070, 0.0752), (-0.0098, 0.0706)]
    p.hood(out, inn, 0.3180, 0.3350, METAL)
    p.loft([[(-w, SIGHT_POST_F - d, u), (w, SIGHT_POST_F - d, u), (w, SIGHT_POST_F + d, u), (-w, SIGHT_POST_F + d, u)]
            for w, d, u in ((0.0026, 0.0030, 0.0510), (0.0020, 0.0020, SIGHT_U))], WORN)

    # 10. Rear sight: block with an open aperture, adjustment drum.
    p = part("RearSight")
    p.plate([(-0.0920, 0.0390), (-0.0600, 0.0390), (-0.0640, 0.0520), (-0.0880, 0.0520)], -0.0125, 0.0125, METAL, 0.0018)
    a = 0.0084
    out = [(-0.0130, 0.0490), (0.0130, 0.0490), (0.0130, 0.0725), (0.0090, 0.0765), (-0.0090, 0.0765), (-0.0130, 0.0725)]
    inn = [(-a, SIGHT_U - a), (a, SIGHT_U - a), (a, SIGHT_U + a * 0.5), (a * 0.5, SIGHT_U + a), (-a * 0.5, SIGHT_U + a),
           (-a, SIGHT_U + a * 0.5)]
    p.hood(out, inn, REAR_SIGHT_F - 0.0040, REAR_SIGHT_F + 0.0060, METAL)
    p.cyl((0.0110, REAR_SIGHT_F, 0.0580), (0.0165, REAR_SIGHT_F, 0.0580), 0.0052, 0.0046, WORN)

    # 11. Muzzle: short tip, three thin rings, recessed bore.
    p = part("Muzzle")
    ang = [(i + 0.5) * math.tau / 8 for i in range(8)]

    def circle(rad, f):
        return [(rad * math.cos(a), f, rad * math.sin(a)) for a in ang]

    p.loft([circle(0.0098, 0.3750), circle(0.0110, 0.3770), circle(0.0110, TIP - 0.0015), circle(0.0098, TIP),
            circle(0.0068, TIP), circle(0.0062, TIP - 0.0200)], METAL)
    for f in (0.3850, 0.3950, 0.4050):
        p.loft([circle(0.0130, f - 0.0014), circle(0.0130, f + 0.0014)], WORN)

    # 12. Charging handle: angled knob on the left.
    p = part("ChargingHandle", HANDLE_REST)
    f, u = HANDLE_REST.y, HANDLE_REST.z
    p.box((-0.0215, -0.0160), (f - 0.0090, f + 0.0070), (u - 0.0035, u + 0.0035), WORN, 0.0010)
    p.cyl((-0.0195, f, u), (-0.0350, f + 0.0040, u + 0.0045), 0.0048, 0.0056, WORN)
    p.cyl((-0.0345, f + 0.0039, u + 0.0043), (-0.0395, f + 0.0052, u + 0.0058), 0.0068, 0.0058, METAL)

    # 13. Selector: flat lever above the grip, on both sides.
    p = part("SelectorLever")
    for s in (-1, 1):
        p.plate([(-0.0520, -0.0260), (-0.0440, -0.0290), (-0.0360, -0.0270), (-0.0130, -0.0215), (-0.0110, -0.0180),
                 (-0.0140, -0.0160), (-0.0420, -0.0165), (-0.0500, -0.0190)], *sorted((s * 0.0162, s * 0.0200)), WORN)
        p.cyl((s * 0.0190, -0.0435, -0.0225), (s * 0.0218, -0.0435, -0.0225), 0.0052, 0.0044, METAL)
        p.box(sorted((s * 0.0190, s * 0.0226)), (-0.0165, -0.0130), (-0.0200, -0.0172), WORN)

    # 14. Sling loops.
    p = part("SlingLoopFront")
    p.box((-0.0055, 0.0055), (0.3340, 0.3460), (-0.0390, -0.0330), METAL)
    p.ring((0, 0.3400, -0.0465), (1, 0, 0), (0, 0, 1), 0.0100, 0.0090, 0.0030, WORN, 6)
    p = part("SlingLoopRear")
    p.box((-0.0055, 0.0055), (-0.2400, -0.2270), (-0.0700, -0.0560), METAL)
    p.ring((0, -0.2335, -0.0770), (1, 0, 0), (0, 0, 1), 0.0100, 0.0090, 0.0030, WORN, 6)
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
    root = bpy.data.objects.new("UMP45_Root", None)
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
    print("\n== UMP-45 quality check ==")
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
            shells.append((name, BVHTree.FromPolygons(pts, polys), pts, polys))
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

    for a, b in (("Magazine", "TriggerGuard"), ("Magazine", "Handguard"), ("Trigger", "TriggerGuard"),
                 ("Trigger", "PistolGrip"), ("Trigger", "Magazine"), ("ChargingHandle", "Handguard"),
                 ("ChargingHandle", "TopRail"), ("SelectorLever", "Trigger"), ("RearSight", "Stock"),
                 ("FrontSight", "Muzzle"), ("Muzzle", "Handguard"), ("Stock", "PistolGrip"),
                 ("SlingLoopFront", "Barrel")):
        clash(a, b, "at rest")
    # Nothing on the left side may stand in the charging handle's way.
    back = Matrix.Translation((0, HANDLE_TRAVEL, 0))
    for b in ("SelectorLever", "TopRail", "Handguard"):
        clash("ChargingHandle", b, "when pulled back", back)
    # The magazine drops straight out of the hollow magwell (the receiver's third shell).
    well = [s for s in shells if s[0] == "Receiver"][2]
    for step in range(33):
        move = Matrix.Translation((0, 0, -step * 0.005))
        for s in (s for s in shells if s[0] == "Magazine"):
            if BVHTree.FromPolygons([move @ v for v in s[2]], s[3]).overlap(well[1]):
                errors.append("Magazine scrapes the magwell %d mm out" % (step * 5))
        clash("Magazine", "TriggerGuard", "%d mm out" % (step * 5), move)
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
    centre = to_blender((0, (BUTT + TIP) / 2, -0.055))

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
    shot("side", centre + Vector((-2, 0, 0)), centre, z, 0.74)
    shot("side_left", centre + Vector((2, 0, 0)), centre, z, 0.74)
    shot("top", centre + Vector((0, 0, 2)), centre, Vector((-1, 0, 0)), 0.74)
    shot("front", centre + Vector((0, -2, 0)), centre, z, 0.32)
    shot("first_person", to_blender((0.20, -0.40, 0.19)), to_blender((0.02, 0.02, -0.02)), z, 0, 68)
    shot("ads", to_blender((0, REAR_SIGHT_F - 0.22, SIGHT_U)), to_blender((0, 1.0, SIGHT_U)), z, 0, 30)
    shot("three_quarter", to_blender((-0.72, 0.72, 0.26)), centre, z, 0, 42)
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
    shutil.copyfile(glb, os.path.join(folder, "smg.glb"))

    def side(v):
        return [round(v[1], 4), round(v[2], 4), round(v[0], 4)]

    own = {"Mag": ["Magazine"], "Action": ["ChargingHandle"], "Trigger": ["Trigger"]}
    taken = {n for names in own.values() for n in names}
    body = [n for n, o in objs.items() if o.type == "MESH" and n not in taken]
    meta = {
        "real": "UMP-45, built by tools/weapons/ump45/build_ump45.py",
        "length": LENGTH, "sight_kind": "iron", "round": "",
        "forward": "-z", "origin": side(GRIP), "parts": {"Body": body, **own},
        "markers": {"Muzzle": side(EMPTIES["Muzzle_Point"]), "Sight": side(EMPTIES["ADS_Point"]),
                    "GripR": side((0, -0.050, -0.076)), "GripL": side((0, 0.272, -0.030))},
    }
    with open(os.path.join(folder, "smg.json"), "w", encoding="utf-8", newline="\n") as f:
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
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "ump45.blend"))
    glb = os.path.join(out, "UMP45.glb")
    export_glb(glb, root, objs)
    if opt("--game"):
        install(opt("--game"), glb, objs)
    print("wrote", glb)


if __name__ == "__main__":
    main()
