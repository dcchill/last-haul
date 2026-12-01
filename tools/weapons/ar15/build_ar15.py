"""
Builds the modular low-poly M4 Carbine / M16 for Godot 4: one GLB per swappable part.

  blender -b --factory-startup -P build_ar15.py -- --game assets/weapons/ar15

Options after "--":  --game DIR  install the parts and their JSON    --no-render  skip the renders
Geometry helpers and the frames (r, f, u = right, forward, up; f = 0 at the trigger, u = 0 on the bore)
come from ../ak47/build_ak47.py. Barrels, handguards, stocks and rear sights are authored in the gun's
own frame, so they mount at identity. Rail and muzzle attachments are authored around their mount point.
"""
import importlib.util
import itertools
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("build_ak47", os.path.join(HERE, "..", "ak47", "build_ak47.py"))
ak = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ak)
Part, octagon, along = ak.Part, ak.octagon, ak.along

GRIP = Vector((0.0, -0.052, -0.092))
ZERO = Vector((0.0, 0.0, 0.0))
SIGHT_U, REAR_F, RAIL_U, FACE = 0.080, -0.030, 0.036, 0.162
MAG_SEAT = Vector((0.0, 0.097, -0.072))
HANDLE_REST = Vector((0.0, -0.062, 0.027))
TRIGGER_PIVOT = Vector((0.0, 0.004, -0.042))
TRI_BUDGET, TRI_BUDGET_RAILED = (1500, 3000), 4500
BARRELS = {"barrel_145": (0.345, 0.545), "barrel_20": (0.485, 0.685)}  # front sight base, muzzle tip
LENGTHS = {"m4": 0.84, "m16": 1.00}
ak.MATERIALS = {"Polymer": ((0.020, 0.021, 0.023), 0.70, 0.0), "Metal": ((0.042, 0.044, 0.050), 0.48, 0.55),
                "MetalWorn": ((0.190, 0.195, 0.205), 0.42, 0.65)}
POLY, METAL, WORN = range(3)

MODULES = {}


class Module:
    def __init__(self, name, pivot=GRIP, **meta):
        self.name, self.pivot, self.parts, self.meta = name, Vector(pivot), [], meta
        MODULES[name] = self

    def part(self, name, origin=None):
        p = Part(name, self.pivot if origin is None else origin)
        self.parts.append(p)
        return p


def teeth(p, f0, f1, at, axis, half=0.0100, pitch=0.0170):
    """Rail teeth along f. `axis` is the outward direction (r, u), `at` the distance of the rail base."""
    ar, au = axis
    for i in range(int((f1 - f0) / pitch)):
        f = f0 + i * pitch
        lo, hi = at - 0.0008, at + 0.0048
        if ar:
            p.box(sorted((ar * lo, ar * hi)), (f, f + 0.0080), (-half, half), METAL)
        else:
            p.box((-half, half), (f, f + 0.0080), sorted((au * lo, au * hi)), METAL)


def tube(p, stations, mat, sides=8):
    """Round section along f from [(f, radius)], centred on the bore."""
    p.loft([[(math.cos(t) * r, f, math.sin(t) * r) for t in ((i + 0.5) * math.tau / sides for i in range(sides))]
            for f, r in stations], mat)


def path_strip(p, path, half_w, thick, mat):
    out, inn = [], []
    for i, (f, u) in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        d = Vector((b[0] - a[0], b[1] - a[1])).normalized() * thick * 0.5
        out.append((f + d.y, u - d.x))
        inn.append((f - d.y, u + d.x))
    p.loft([[(-half_w, *o), (half_w, *o), (half_w, *i), (-half_w, *i)] for o, i in zip(out, inn)], mat)


# ------------------------------------------------------------------ receiver


def receiver():
    m = Module("receiver", markers={"GripR": (0, -0.050, -0.078), "GripL": (0, 0.138, -0.060),
                                    "Muzzle": (0, FACE + 0.008, 0), "Sight": (0, REAR_F, SIGHT_U)},
               mounts={"optic": (0, 0.062, RAIL_U + 0.004)})
    p = m.part("UpperReceiver")
    p.loft([octagon(-0.070, -0.014, 0.029, 0.0165, 0.008), octagon(0.142, -0.014, 0.029, 0.0165, 0.008),
            octagon(FACE, -0.017, 0.024, 0.0165, 0.008)], METAL)
    p.box((-0.0085, 0.0085), (-0.066, FACE - 0.005), (0.026, 0.0335), METAL)
    teeth(p, -0.065, FACE - 0.002, 0.0330, (0, 1))
    tube(p, [(FACE - 0.002, 0.0135), (FACE + 0.008, 0.0135)], WORN)
    p.box((0.0158, 0.0178), (0.056, 0.112), (-0.008, 0.013), METAL)       # ejection port cover
    p.box((0.0172, 0.0184), (0.062, 0.106), (-0.004, 0.009), WORN)
    p.plate([(0.026, -0.004), (0.052, -0.004), (0.052, 0.010), (0.026, 0.018)], 0.0160, 0.0235, METAL)  # deflector
    p.cyl((0.0150, 0.006, 0.010), (0.0240, -0.016, 0.010), 0.0075, 0.0065, METAL)  # forward assist
    p.cyl((0.0235, -0.015, 0.010), (0.0262, -0.021, 0.010), 0.0052, 0.0052, WORN, 5)

    p = m.part("LowerReceiver")
    p.plate([(-0.072, 0.006), (-0.072, -0.026), (-0.060, -0.043), (-0.020, -0.046), (0.056, -0.046), (0.056, -0.012),
             (-0.060, -0.012)], -0.0155, 0.0155, METAL, 0.0022)
    p.plate([(0.052, -0.012), (0.052, -0.076), (0.142, -0.068), (0.146, -0.044), (0.157, -0.034), (0.157, -0.012)], -0.0172, 0.0172, METAL, 0.0022)
    p.plate([(0.0495, -0.0735), (0.1445, -0.0650), (0.1440, -0.0715), (0.0495, -0.0800)], -0.0188, 0.0188, METAL)       # flared lip
    for s in (-1, 1):
        p.box(sorted((s * 0.0168, s * 0.0182)), (0.066, 0.132), (-0.058, -0.022), METAL)
        for f, u in ((-0.061, -0.022), (0.149, -0.024)):
            p.rivet(s, f, u, 0.0155 if f < 0.1 else 0.0172, 0.0050 if f > 0.1 else 0.0036)
    tube(p, [(-0.076, 0.0172), (-0.068, 0.0172)], METAL)                            # castle nut

    p = m.part("ControlsLeft")
    p.box((-0.0192, -0.0150), (0.052, 0.060), (-0.034, -0.016), WORN)       # bolt catch
    p.box((-0.0212, -0.0185), (0.050, 0.063), (-0.020, -0.014), WORN)
    p.box((-0.0200, -0.0165), (0.064, 0.094), (-0.034, -0.029), WORN)               # magazine release bar
    p = m.part("SelectorLever")
    p.cyl((-0.0150, -0.034, -0.027), (-0.0195, -0.034, -0.027), 0.0060, 0.0055, WORN)
    p.plate([(-0.036, -0.030), (-0.030, -0.025), (-0.014, -0.019), (-0.011, -0.023), (-0.028, -0.032)], -0.0215, -0.0180, WORN)
    p = m.part("MagRelease")
    p.cyl((0.0160, 0.060, -0.034), (0.0205, 0.060, -0.034), 0.0055, 0.0050, WORN, 6)

    p = m.part("TriggerGuard")
    path_strip(p, [(-0.016, -0.045), (-0.015, -0.066), (-0.007, -0.074), (0.038, -0.075), (0.053, -0.074)], 0.0060, 0.0036, METAL)
    p = m.part("Trigger", TRIGGER_PIVOT)
    p.plate([(0.000, -0.043), (0.010, -0.043), (0.0075, -0.052), (0.0070, -0.060), (0.0115, -0.070), (0.0070, -0.0695),
             (0.0022, -0.060), (0.0015, -0.051)], -0.0036, 0.0036, WORN)

    p = m.part("PistolGrip")
    rake = math.radians(24)

    def at(t):
        return (-0.0370 - math.sin(rake) * t, -0.042 - math.cos(rake) * t)

    p.loft([along(at(-0.004), -10, 0.046, 0.0125, 0.005), along(at(0.014), -22, 0.043, 0.0138, 0.006),
            along(at(0.050), -24, 0.038, 0.0150, 0.007), along(at(0.092), -24, 0.043, 0.0160, 0.007),
            along(at(0.102), -24, 0.041, 0.0150, 0.006)], POLY)
    c = at(0.040)
    p.plate([(c[0] + 0.016, c[1] + 0.012), (c[0] + 0.0275, c[1] + 0.003), (c[0] + 0.013, c[1] - 0.005)], -0.0090, 0.0090, POLY)
    a, b = at(0.028), at(0.088)
    for s in (-1, 1):
        p.plate([(a[0] - 0.013, a[1] - 0.004), (a[0] + 0.011, a[1] + 0.004), (b[0] + 0.011, b[1] + 0.004), (b[0] - 0.013, b[1] - 0.004)],
                *sorted((s * 0.0135, s * 0.0166)), POLY)

    p = m.part("Magazine", MAG_SEAT)
    c, st = Vector((0.0965, -0.0300)), []
    for h in (3, 4, 9, 14, 19):
        st.append((c.copy(), h))
        c = c + Vector((math.sin(math.radians(h)), -math.cos(math.radians(h)))) * 0.0345
    st.append((c.copy(), 20))
    p.loft([along(q, h, 0.0730, 0.0118, 0.0030) for q, h in st], METAL)
    for k, s in itertools.product((-0.015, 0.013), (-1, 1)):                   # pressed vertical ribs
        rings = []
        for q, h in st[1::2]:
            ax = Vector((math.cos(math.radians(h)), math.sin(math.radians(h))))
            e0, e1 = q + ax * (k - 0.0032), q + ax * (k + 0.0032)
            rings.append([(s * 0.0105, *e0), (s * 0.0105, *e1), (s * 0.0132, *e1), (s * 0.0132, *e0)])
        p.loft(rings, METAL)
    q, h = st[-1]
    d = Vector((math.sin(math.radians(h)), -math.cos(math.radians(h))))
    p.loft([along(q - d * 0.004, h, 0.0775, 0.0135, 0.003), along(q + d * 0.005, h, 0.0775, 0.0135, 0.003)], WORN)

    p = m.part("ChargingHandle", HANDLE_REST)
    p.box((-0.0055, 0.0055), (-0.072, -0.032), (0.0205, 0.0265), METAL)
    p.plate([(-0.078, 0.0195), (-0.068, 0.0195), (-0.068, 0.0285), (-0.078, 0.0285)], -0.0240, 0.0240, METAL, 0.0014)
    p.box((-0.0265, -0.0160), (-0.075, -0.059), (0.0205, 0.0275), METAL)


# ------------------------------------------------------------------ barrels


def barrel(name):
    fsb, tip = BARRELS[name]
    m = Module(name, markers={"Muzzle": (0, tip, 0)}, mounts={"muzzle": (0, tip, 0)})
    p = m.part("Barrel")
    neck = tip - 0.105
    tube(p, [(FACE - 0.004, 0.0105), (fsb, 0.0098), (neck, 0.0094), (neck + 0.003, 0.0078), (neck + 0.040, 0.0078),
             (neck + 0.043, 0.0094), (tip - 0.036, 0.0094)], METAL)
    p.cyl((0, FACE - 0.004, 0.0195), (0, fsb + 0.012, 0.0195), 0.0038, 0.0038, WORN, 6)  # gas tube
    p = m.part("GasBlock")
    p.box((-0.0125, 0.0125), (fsb + 0.002, fsb + 0.034), (-0.0125, 0.0245), METAL)
    p = m.part("FlashHider")
    tube(p, [(tip - 0.042, 0.0092), (tip - 0.040, 0.0112), (tip - 0.034, 0.0112), (tip - 0.031, 0.0098),
             (tip - 0.028, 0.0112), (tip - 0.003, 0.0112), (tip, 0.0098), (tip - 0.001, 0.0062), (tip - 0.010, 0.0060)], METAL)
    for i in range(4):                                                              # birdcage slots
        a = i * math.tau / 4
        c, s, r0, r1, w = math.cos(a), math.sin(a), 0.0090, 0.0116, 0.0016
        p.loft([[(c * r - s * k, f, s * r + c * k) for r, k in ((r0, -w), (r0, w), (r1, w), (r1, -w))]
                for f in (tip - 0.024, tip - 0.006)], POLY)
    p = m.part("FrontSight")
    # Triangular post: front leg, rear leg and cap, open in the middle.
    p.plate([(fsb + 0.000, 0.018), (fsb + 0.009, 0.018), (fsb + 0.024, 0.072), (fsb + 0.016, 0.072)], -0.0065, 0.0065, METAL)
    p.plate([(fsb + 0.026, 0.018), (fsb + 0.036, 0.018), (fsb + 0.035, 0.072), (fsb + 0.027, 0.072)], -0.0065, 0.0065, METAL)
    p.box((-0.0095, 0.0095), (fsb + 0.015, fsb + 0.036), (0.0660, 0.0735), METAL)
    p.box((-0.0055, 0.0055), (fsb + 0.004, fsb + 0.031), (0.0240, 0.0300), METAL)
    for s in (-1, 1):
        p.front([(s * 0.0056, 0.0710), (s * 0.0092, 0.0710), (s * 0.0112, 0.0850), (s * 0.0092, 0.0920), (s * 0.0070, 0.0920),
                 (s * 0.0080, 0.0850)], fsb + 0.018, fsb + 0.033, METAL)
    p.loft([[(x * w, fsb + 0.0255 + y * w, u) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            for w, u in ((0.0026, 0.072), (0.0022, SIGHT_U))], METAL)
    p.box((-0.0048, 0.0048), (fsb + 0.004, fsb + 0.018), (-0.0230, -0.0100), METAL)  # swivel base
    p.ring((0, fsb + 0.008, -0.0290), (0, 1, 0), (0, 0, 1), 0.0130, 0.0085, 0.0030, WORN, 6)


# ------------------------------------------------------------------ handguards


def delta_ring(m, k=1.0):
    p = m.part("DeltaRing")
    tube(p, [(f, rad * k) for f, rad in ((FACE + 0.001, 0.0235), (FACE + 0.004, 0.0262), (FACE + 0.013, 0.0275), (FACE + 0.017, 0.0250))], METAL)


def ribbed(name, end, ribs, k):
    f0 = FACE + 0.015
    m = Module(name, markers={"GripL": (0, f0 + 0.085 + (end - f0 - 0.15) * 0.35, -0.030 * k)})
    delta_ring(m, 1.0 + (k - 1.0) * 0.6)
    p = m.part("Handguard")
    pitch = (end - 0.010 - f0 - 0.010) / ribs
    st = [(f0, 0.0235 * k), (f0 + 0.008, 0.0252 * k)]
    for i in range(ribs):
        f = f0 + 0.010 + i * pitch
        st += [(f, 0.0244 * k), (f + pitch * 0.24, 0.0272 * k), (f + pitch * 0.78, 0.0272 * k)]
    tube(p, st + [(end - 0.009, 0.0246 * k), (end - 0.001, 0.0225 * k)], POLY)
    tube(m.part("HandguardCap"), [(end - 0.003, 0.0215 * k), (end + 0.004, 0.0205 * k)], METAL)


def quad_rail():
    f0, end = FACE + 0.015, 0.343
    m = Module("handguard_ris", markers={"GripL": (0, 0.272, -0.034)},
               mounts={"under": (0, 0.272, -0.0345), "side": (-0.0345, 0.303, 0.0), "front": (0, 0.324, 0.0368)})
    delta_ring(m)
    p = m.part("Handguard")
    p.loft([octagon(f, -0.0272, 0.0272, 0.0272, 0.0140) for f in (f0, end + 0.003)], METAL)
    for ar, au in ((1, 0), (-1, 0), (0, -1), (0, 1)):
        if ar:
            p.box(sorted((ar * 0.0262, ar * 0.0312)), (f0, end), (-0.0082, 0.0082), METAL)
        else:
            p.box((-0.0082, 0.0082), (f0, end), sorted((au * 0.0262, au * 0.0312)), METAL)
        teeth(p, f0 + 0.002, end, 0.0308, (ar, au))
    for sr, su in itertools.product((1, -1), (1, -1)):                              # cooling holes, diagonal faces
        d = Vector((sr, 0, su)).normalized()
        for i in range(5):
            c = Vector((sr * 0.0202, f0 + 0.022 + i * 0.0265, su * 0.0202))
            p.cyl(c - d * 0.0015, c + d * 0.0005, 0.0075, 0.0075, POLY, 6)


def slim():
    f0, end = FACE + 0.001, 0.480
    m = Module("handguard_slim", markers={"GripL": (0, 0.345, -0.030)}, hides=["FrontSight"],
               mounts={"under": (0, 0.365, -0.0262), "side": (-0.0240, 0.420, 0.001), "front": (0, 0.452, 0.0368)})
    p = m.part("Handguard")
    p.loft([octagon(f, lo, hi, w, 0.0110) for f, lo, hi, w in
            ((f0, -0.0250, 0.0270, 0.0235), (end - 0.012, -0.0250, 0.0270, 0.0235), (end, -0.0220, 0.0260, 0.0220))], METAL)
    p.box((-0.0080, 0.0080), (f0 + 0.001, end - 0.006), (0.0260, 0.0335), METAL)
    teeth(p, f0 + 0.002, end - 0.004, 0.0330, (0, 1))
    for s, i in itertools.product((-1, 1), range(7)):
        f = f0 + 0.022 + i * 0.037
        p.box(sorted((s * 0.0226, s * 0.0239)), (f, f + 0.029), (-0.0040, 0.0060), POLY)
        p.front([(s * 0.0214, -0.0166), (s * 0.0150, -0.0230), (s * 0.0135, -0.0215), (s * 0.0199, -0.0151)], f, f + 0.029, POLY)
    for s, f in itertools.product((-1, 1), (f0 + 0.009, end - 0.020)):
        p.rivet(s, f, 0.001, 0.0235, 0.0030)


# ------------------------------------------------------------------ stocks


def stock_m4():
    butt = 0.545 - LENGTHS["m4"]
    m = Module("stock_m4")
    tube(m.part("BufferTube"), [(-0.074, 0.0142), (-0.262, 0.0142)], METAL)
    p = m.part("Stock")
    p.loft([octagon(f, lo, hi, w, 0.008) for f, lo, hi, w in
            ((-0.128, -0.0200, 0.0185, 0.0165), (-0.140, -0.0250, 0.0205, 0.0185), (butt + 0.012, -0.0250, 0.0205, 0.0185))], POLY)
    # Triangular lower half, swept toward the toe.
    p.plate([(-0.150, -0.020), (butt + 0.012, -0.020), (butt + 0.012, -0.126), (butt + 0.030, -0.128), (-0.244, -0.083),
             (-0.222, -0.052), (-0.178, -0.037), (-0.150, -0.034)], -0.0120, 0.0120, POLY, 0.0020)
    p.loft([octagon(butt + 0.013, -0.131, 0.0225, 0.0200, 0.009), octagon(butt + 0.004, -0.131, 0.0225, 0.0200, 0.009),
            octagon(butt, -0.127, 0.0195, 0.0170, 0.008)], POLY)
    for s in (-1, 1):                                                               # slotted side panels
        ab = sorted((s * 0.0176, s * 0.0206))
        for u in (-0.0150, -0.0015, 0.0115):
            p.box(ab, (butt + 0.016, -0.146), (u - 0.0017, u + 0.0017), POLY)
        for i in range(5):
            f = -0.146 - i * (-0.146 - butt - 0.019) / 4
            p.box(ab, (f - 0.0025, f + 0.0015), (-0.0166, 0.0131), POLY)
    p = m.part("StockLever")
    p.plate([(-0.146, -0.0320), (-0.146, -0.0470), (-0.186, -0.0520), (-0.222, -0.0820), (-0.230, -0.0750), (-0.196, -0.0380),
             (-0.178, -0.0320)], -0.0088, 0.0088, METAL)
    p.cyl((0, -0.166, -0.044), (0, -0.166, -0.0585), 0.0050, 0.0050, WORN, 6)
    m.part("SlingLoopRear").ring((0, butt + 0.032, -0.1350), (1, 0, 0), (0, 0, 1), 0.0075, 0.0110, 0.0030, WORN, 6)


def stock_m16():
    butt = 0.685 - LENGTHS["m16"]
    m = Module("stock_m16")
    p = m.part("Stock")
    p.loft([octagon(-0.072, -0.0230, 0.0182, 0.0175, 0.008), octagon(-0.092, -0.0285, 0.0184, 0.0190, 0.008),
            octagon(-0.190, -0.0740, 0.0178, 0.0195, 0.008), octagon(butt + 0.009, -0.1290, 0.0150, 0.0200, 0.008)], POLY)
    p = m.part("ButtPlate")
    p.loft([octagon(butt + 0.010, -0.1310, 0.0170, 0.0212, 0.008), octagon(butt + 0.003, -0.1310, 0.0170, 0.0212, 0.008),
            octagon(butt + 0.0012, -0.1285, 0.0145, 0.0190, 0.007)], METAL)
    for i in range(6):
        u = -0.116 + i * 0.0200
        p.box((-0.0150, 0.0150), (butt, butt + 0.004), (u, u + 0.0050), METAL)
    p = m.part("SlingLoopRear")
    p.box((-0.0055, 0.0055), (-0.286, -0.270), (-0.1285, -0.1080), METAL)
    p.ring((0, -0.278, -0.1330), (1, 0, 0), (0, 0, 1), 0.0110, 0.0120, 0.0030, WORN, 6)


# ------------------------------------------------------------------ sights


def aperture(p, base):
    p.ring((0, REAR_F, SIGHT_U), (0, 1, 0), (0, 0, 1), 0.0092, 0.0092, 0.0028, METAL)
    p.box((-0.0022, 0.0022), (REAR_F - 0.0018, REAR_F + 0.0018), (base, SIGHT_U - 0.0088), METAL)
    for s in (-1, 1):
        p.box(sorted((s * 0.0088, s * 0.0115)), (REAR_F - 0.0016, REAR_F + 0.0016), (SIGHT_U - 0.0025, SIGHT_U + 0.0025), METAL)


def carry_handle():
    m = Module("carry_handle", markers={"Sight": (0, REAR_F, SIGHT_U)})
    p = m.part("CarryHandle")
    p.box((-0.0125, 0.0125), (-0.048, 0.138), (0.0335, 0.0405), METAL, 0.0010)
    path_strip(p, [(0.128, 0.034), (0.120, 0.056), (0.104, 0.0630), (-0.020, 0.0620)], 0.0112, 0.0140, METAL)
    p.plate([(-0.052, 0.037), (-0.004, 0.037), (-0.010, 0.066), (-0.043, 0.066)], -0.0105, 0.0105, METAL, 0.0014)
    for s in (-1, 1):
        p.plate([(-0.050, 0.045), (-0.006, 0.058), (0.100, 0.064), (0.104, 0.071), (-0.022, 0.091), (-0.036, 0.091)],
                *sorted((s * 0.0105, s * 0.0145)), METAL)
    for f in (0.018, 0.108):                                                        # thumb nuts, left
        p.cyl((-0.0110, f, 0.0385), (-0.0220, f, 0.0385), 0.0060, 0.0095, WORN, 6)
    p.cyl((0.0130, -0.034, 0.082), (0.0215, -0.034, 0.082), 0.0072, 0.0072, WORN, 6)    # windage knob
    p.cyl((0, -0.027, 0.0460), (0, -0.027, 0.0525), 0.0128, 0.0128, WORN, 6)            # elevation wheel
    p.cyl((-0.0125, -0.016, 0.064), (-0.0195, -0.016, 0.064), 0.0085, 0.0080, POLY, 6)  # sight drum, left
    aperture(m.part("RearAperture"), 0.0640)


def flip_sights():
    m = Module("flip_rear", markers={"Sight": (0, REAR_F, SIGHT_U)}, companion={"mount": "front", "model": "flip_front"})
    p = m.part("FlipBase")
    p.box((-0.0125, 0.0125), (-0.050, -0.016), (0.0335, 0.0465), METAL, 0.0014)
    p.cyl((0.0115, -0.040, 0.0410), (0.0165, -0.040, 0.0410), 0.0050, 0.0050, WORN, 6)
    p = m.part("FlipLeaf")
    for s in (-1, 1):
        p.plate([(-0.036, 0.044), (-0.024, 0.044), (-0.025, 0.089), (-0.035, 0.089)], *sorted((s * 0.0105, s * 0.0140)), METAL)
    p.box((-0.0110, 0.0110), (-0.0345, -0.0255), (0.0440, 0.0680), METAL, 0.0010)
    aperture(p, 0.0660)

    m = Module("flip_front", ZERO)  # sits at the rail top; the post reaches SIGHT_U on either handguard
    p = m.part("FlipFront")
    p.box((-0.0120, 0.0120), (-0.014, 0.014), (-0.0040, 0.0080), METAL, 0.0014)
    p.box((-0.0100, 0.0100), (-0.004, 0.006), (0.0070, 0.0310), METAL, 0.0010)
    for s in (-1, 1):
        p.front([(s * 0.0068, 0.0280), (s * 0.0105, 0.0280), (s * 0.0115, 0.0460), (s * 0.0090, 0.0550), (s * 0.0070, 0.0550),
                 (s * 0.0082, 0.0460)], -0.004, 0.006, METAL)
    p.box((-0.0022, 0.0022), (-0.001, 0.003), (0.0290, SIGHT_U - 0.0368), METAL)


def red_dot():
    axis = SIGHT_U - RAIL_U - 0.004
    m = Module("red_dot", ZERO, markers={"Sight": (0, -0.010, axis)})
    p = m.part("DotMount")
    p.box((-0.0125, 0.0125), (-0.028, 0.028), (-0.0060, 0.0050), METAL, 0.0012)
    p.plate([(-0.020, 0.004), (0.020, 0.004), (0.016, axis - 0.0165), (-0.016, axis - 0.0165)], -0.0075, 0.0075, METAL)
    p.box((-0.0185, -0.0115), (-0.012, 0.012), (-0.0030, 0.0040), WORN, 0.0010)
    p = m.part("DotTube")  # an open tube, so the sight line runs through it
    n, st = 8, [(-0.034, 0.0190), (-0.028, 0.0205), (0.026, 0.0205), (0.034, 0.0190), (0.034, 0.0155), (-0.034, 0.0155)]
    ang = [(i + 0.5) * math.tau / n for i in range(n)]
    verts = [(math.cos(a) * r, f, axis + math.sin(a) * r) for f, r in st for a in ang]
    faces = [[k * n + i, k * n + (i + 1) % n, ((k + 1) % 6) * n + (i + 1) % n, ((k + 1) % 6) * n + i] for k in range(6) for i in range(n)]
    p.shell(verts, faces, METAL)
    p.cyl((0, 0.006, axis + 0.0180), (0, 0.006, axis + 0.0260), 0.0085, 0.0075, METAL)
    p.cyl((0.0180, 0.002, axis), (0.0275, 0.002, axis), 0.0105, 0.0095, WORN)


def _scope(name, length, radius):
    axis = SIGHT_U - RAIL_U - 0.004
    m = Module(name, ZERO, markers={"Sight": (0, -length * 0.43, axis), "ScopeLens": (0, -length * 0.5, axis)})
    p = m.part("ScopeMount")
    p.box((-0.013, 0.013), (-length * 0.34, length * 0.34), (-0.004, 0.006), METAL, 0.0012)
    for f in (-length * 0.25, length * 0.22):
        p.box((-0.012, 0.012), (f - 0.006, f + 0.006), (0.003, axis - radius * 0.68), METAL)
    p = m.part("ScopeTube")
    stations = ((-length * 0.5, radius), (length * 0.5, radius),
                (length * 0.5, radius * 0.76), (-length * 0.5, radius * 0.76))
    verts = [(math.cos((i + 0.5) * math.tau / 8) * r, f, axis + math.sin((i + 0.5) * math.tau / 8) * r)
             for f, r in stations for i in range(8)]
    faces = [[k * 8 + i, k * 8 + (i + 1) % 8, ((k + 1) % 4) * 8 + (i + 1) % 8, ((k + 1) % 4) * 8 + i]
             for k in range(4) for i in range(8)]
    p.shell(verts, faces, METAL)
    p = m.part("ScopeRings")
    for f in (-length * 0.34, length * 0.34):
        p.ring((0, f, axis), (0, 1, 0), (0, 0, 1), radius * 1.13, radius * 1.13, 0.006, WORN, 8)
    p = m.part("ScopeTurrets")
    p.cyl((0, -0.004, axis + radius * 0.55), (0, -0.004, axis + radius * 1.22), radius * 0.42, radius * 0.42, METAL, 8)
    p.cyl((0, -0.004, axis + radius * 1.20), (0, -0.004, axis + radius * 1.38), radius * 0.48, radius * 0.48, WORN, 8)
    p.cyl((-radius * 0.5, -0.004, axis + radius * 0.55), (-radius * 1.15, -0.004, axis + radius * 0.55), radius * 0.34, radius * 0.34, METAL, 8)


def scopes():
    _scope("scope_6x", 0.150, 0.021)
    _scope("scope_1_4x", 0.112, 0.018)


def holo_sight():
    axis = SIGHT_U - RAIL_U - 0.004
    m = Module("holo_sight", ZERO, markers={"Sight": (0, -0.024, axis)})
    p = m.part("HoloBase")
    p.box((-0.020, 0.020), (-0.039, 0.039), (-0.004, 0.009), METAL, 0.0015)
    p.box((-0.017, 0.017), (-0.032, 0.032), (0.006, 0.012), WORN)
    p = m.part("HoloFrame")
    # A deep armored hood and broad cheeks give the optic the solid EOTech silhouette.
    points = ((-0.034, 0.004), (0.034, 0.004), (0.034, axis + 0.032), (-0.034, axis + 0.032),
              (-0.019, axis - 0.016), (0.019, axis - 0.016), (0.019, axis + 0.016), (-0.019, axis + 0.016))
    verts = [(r, f, u) for f, ring in ((-0.044, points[:4]), (0.008, points[:4]),
                                       (0.008, points[4:]), (-0.044, points[4:])) for r, u in ring]
    faces = [[k * 4 + i, k * 4 + (i + 1) % 4, ((k + 1) % 4) * 4 + (i + 1) % 4, ((k + 1) % 4) * 4 + i]
             for k in range(4) for i in range(4)]
    p.shell(verts, faces, METAL)
    p = m.part("HoloBattery")
    p.box((-0.030, 0.030), (0.006, 0.039), (0.009, axis - 0.010), POLY, 0.002)
    p.box((-0.032, 0.032), (0.019, 0.034), (axis - 0.011, axis - 0.004), METAL, 0.001)


def laser_sight():
    m = Module("laser_sight", ZERO, markers={"Laser": (-0.004, 0.030, 0.003)})
    p = m.part("LaserBody")
    p.box((-0.012, 0.012), (-0.030, 0.026), (-0.008, 0.008), METAL, 0.0015)
    p.cyl((0, 0.026, 0), (0, 0.033, 0), 0.008, 0.008, WORN, 8)
    p.box((-0.009, 0.009), (-0.022, -0.006), (0.008, 0.012), POLY, 0.001)


def bipod():
    m = Module("bipod", ZERO)
    p = m.part("BipodMount")
    p.box((-0.014, 0.014), (-0.028, 0.028), (-0.004, 0.006), METAL, 0.0012)
    p = m.part("BipodLegs")
    for s in (-1, 1):
        p.cyl((s * 0.010, -0.006, -0.002), (s * 0.016, 0.064, -0.112), 0.0055, 0.0045, METAL, 8)
        p.cyl((s * 0.016, 0.064, -0.112), (s * 0.020, 0.080, -0.120), 0.0045, 0.006, WORN, 8)
        p.box((s * 0.020 - 0.009, s * 0.020 + 0.009), (0.071, 0.092), (-0.124, -0.117), POLY, 0.001)
    p.cyl((-0.018, -0.004, -0.004), (0.018, -0.004, -0.004), 0.005, 0.005, WORN, 8)


# ------------------------------------------------------------------ attachments


def attachments():
    m = Module("grip_angled", ZERO, markers={"GripL": (0, -0.005, -0.022)})
    p = m.part("AngledGrip")
    p.plate([(-0.058, 0.000), (0.058, 0.000), (0.056, -0.012), (0.018, -0.018), (-0.028, -0.047), (-0.040, -0.047),
             (-0.050, -0.020)], -0.0120, 0.0120, POLY, 0.0024)
    p.box((-0.0135, 0.0135), (-0.058, 0.058), (-0.0050, 0.0050), POLY, 0.0012)

    m = Module("grip_vertical", ZERO, markers={"GripL": (0, 0.0, -0.048)})
    p = m.part("VerticalGrip")
    p.box((-0.0135, 0.0135), (-0.022, 0.022), (-0.0070, 0.0050), POLY, 0.0012)
    p.cyl((0, 0, -0.004), (0, 0, -0.078), 0.0150, 0.0165, POLY)
    p.cyl((0, 0, -0.076), (0, 0, -0.084), 0.0180, 0.0160, POLY)
    for u in (-0.026, -0.044, -0.062):
        p.cyl((0, 0, u), (0, 0, u - 0.006), 0.0172, 0.0172, POLY)

    m = Module("hand_stop", ZERO, markers={"GripL": (0, -0.020, -0.018)})
    m.part("HandStop").plate([(-0.032, 0.004), (0.030, 0.004), (0.036, -0.026), (0.028, -0.030), (0.012, -0.013), (-0.032, -0.006)],
                             -0.0095, 0.0095, POLY, 0.0018)

    m = Module("weapon_light", ZERO, markers={"Light": (-0.019, 0.052, 0)})
    p = m.part("WeaponLight")
    p.box((-0.0080, 0.0045), (-0.018, 0.018), (-0.0110, 0.0110), METAL, 0.0012)
    p.cyl((-0.019, -0.040, 0), (-0.019, 0.030, 0), 0.0125, 0.0125, METAL)
    p.cyl((-0.019, 0.028, 0), (-0.019, 0.050, 0), 0.0130, 0.0165, METAL)
    p.cyl((-0.019, 0.049, 0), (-0.019, 0.0510, 0), 0.0135, 0.0135, WORN)
    p.cyl((-0.019, -0.039, 0), (-0.019, -0.045, 0), 0.0105, 0.0085, WORN, 6)

    m = Module("suppressor", ZERO, markers={"Muzzle": (0, 0.135, 0)}, hides=["FlashHider"])
    p = m.part("Suppressor")
    tube(p, [(-0.040, 0.0130), (-0.036, 0.0165), (-0.012, 0.0165), (-0.010, 0.0185), (0.126, 0.0185), (0.135, 0.0160),
             (0.1345, 0.0050), (0.122, 0.0048)], METAL)
    tube(p, [(-0.026, 0.0178), (-0.018, 0.0178)], WORN)


receiver()
for _b in BARRELS:
    barrel(_b)
ribbed("handguard_m4", BARRELS["barrel_145"][0], 8, 1.08)
ribbed("handguard_m16", BARRELS["barrel_20"][0], 13, 1.26)
quad_rail()
slim()
stock_m4()
stock_m16()
carry_handle()
flip_sights()
red_dot()
scopes()
holo_sight()
laser_sight()
bipod()
attachments()

# ------------------------------------------------------------------ assembly and checks

FITS = {"handguard_m4": ["barrel_145"], "handguard_ris": ["barrel_145"], "handguard_m16": ["barrel_20"],
        "handguard_slim": list(BARRELS)}
RAILED = ("handguard_ris", "handguard_slim")
OPTICS = ("red_dot", "holo_sight", "scope_6x", "scope_1_4x")
SIGHTS = (("carry_handle",), ("flip_rear",), *((o,) for o in OPTICS), *((o, "flip_rear") for o in OPTICS))
MOUNT = {**{o: "optic" for o in OPTICS}, "grip_angled": "under", "grip_vertical": "under", "hand_stop": "under",
         "bipod": "under", "laser_sight": "side", "weapon_light": "side", "suppressor": "muzzle"}
FACTORY = {"m4": ["receiver", "barrel_145", "handguard_m4", "stock_m4", "carry_handle"],
           "m16": ["receiver", "barrel_20", "handguard_m16", "stock_m16", "carry_handle"]}
RENDERS = {**FACTORY,
           "m4_quad": ["receiver", "barrel_145", "handguard_ris", "stock_m4", "carry_handle", "grip_angled"],
           "m4_slim": ["receiver", "barrel_145", "handguard_slim", "stock_m4", "flip_rear", "red_dot", "hand_stop"],
           "m16_full": ["receiver", "barrel_20", "handguard_slim", "stock_m16", "red_dot", "grip_vertical", "weapon_light", "suppressor"],
           "m4_scope_6x": ["receiver", "barrel_145", "handguard_slim", "stock_m4", "flip_rear", "scope_6x", "bipod", "laser_sight"],
           "m4_scope_1_4x": ["receiver", "barrel_145", "handguard_ris", "stock_m4", "flip_rear", "scope_1_4x", "bipod", "laser_sight"],
           "m4_holo": ["receiver", "barrel_145", "handguard_slim", "stock_m4", "flip_rear", "holo_sight", "bipod", "laser_sight"]}


def assemble(names):
    """[(module, offset)] of a build, plus what it hides and its markers."""
    mounts, marks, hides, out = {}, {}, set(), []
    for n in names:
        mounts.update(MODULES[n].meta.get("mounts", {}))
    for n in names:
        m = MODULES[n]
        off = Vector(mounts[MOUNT[n]]) if n in MOUNT else ZERO
        out.append((m, off))
        marks.update({k: Vector(v) + off for k, v in m.meta.get("markers", {}).items()})
        hides |= set(m.meta.get("hides", []))
        c = m.meta.get("companion")
        if c and c["mount"] in mounts:
            out.append((MODULES[c["model"]], Vector(mounts[c["mount"]])))
    return out, hides, marks


def bm_of(p, off=ZERO):
    bm = bmesh.new()
    vs = [bm.verts.new(v + off) for v in p.verts]
    for f in p.faces:
        bm.faces.new([vs[i] for i in f])
    bm.normal_update()
    return bm


def check_module(m):
    bad = []
    for p in m.parts:
        bm = bm_of(p)
        if any(len(e.link_faces) != 2 for e in bm.edges):
            bad.append("%s/%s is not closed" % (m.name, p.name))
        if any(not e.is_contiguous for e in bm.edges):
            bad.append("%s/%s has inconsistent winding" % (m.name, p.name))
        if any(f.calc_area() < 1e-9 for f in bm.faces):
            bad.append("%s/%s has degenerate faces" % (m.name, p.name))
        for g in ak.islands(bm):
            vol = 0.0
            for f in g:
                q = [v.co for v in f.verts]
                vol += sum(q[0].dot(q[i].cross(q[i + 1])) for i in range(1, len(q) - 1))
            if vol <= 0.0:
                bad.append("%s/%s has a shell with inward normals" % (m.name, p.name))
        bm.free()
    return bad


_cache = {}


def shells_of(m, p, off):
    """(tris, f range, whole tree, [(centre, tree)] per shell) of a part placed at `off`."""
    key = (m.name, p.name, tuple(off))
    if key not in _cache:
        bm = bm_of(p, off)
        shells = []
        for g in ak.islands(bm):
            idx = {}
            for f in g:
                for v in f.verts:
                    idx.setdefault(v, len(idx))
            pts = [v.co.copy() for v in idx]
            shells.append((sum(pts, Vector()) / len(pts), BVHTree.FromPolygons(pts, [[idx[v] for v in f.verts] for f in g])))
        fs = [v.co.y for v in bm.verts]
        _cache[key] = (sum(len(f.verts) - 2 for f in bm.faces), (min(fs), max(fs)), BVHTree.FromBMesh(bm), shells)
        bm.free()
    return _cache[key]


_touch = {}


def touching(a, b):
    key = (id(a), id(b))
    if key not in _touch:
        _touch[key] = _touch[(id(b), id(a))] = bool(a.overlap(b))
    return _touch[key]


def check_build(names, budget, length=None):
    bad, label = [], "+".join(names[1:])
    mods, hides, marks = assemble(names)
    shells, tris, lo, hi, trees = [], 0, 9.0, -9.0, {}
    for m, off in mods:
        for p in m.parts:
            if p.name in hides:
                continue
            n, (a, b), tree, sh = shells_of(m, p, off)
            tris, lo, hi = tris + n, min(lo, a), max(hi, b)
            trees[p.name] = tree
            shells += [(p.name, c, t) for c, t in sh]
    reached, stack = {0}, [0]
    while stack:
        a = stack.pop()
        for b in range(len(shells)):
            if b not in reached and touching(shells[a][2], shells[b][2]):
                reached.add(b)
                stack.append(b)
    for i, (n, c, _t) in enumerate(shells):
        if i not in reached:
            bad.append("%s: %s floats near %s" % (label, n, [round(x, 3) for x in c]))
    if not budget[0] <= tris <= budget[1]:
        bad.append("%s: %d tris is out of budget" % (label, tris))
    if length and abs(hi - lo - length) > length * 0.01:
        bad.append("%s: length %.4f m" % (label, hi - lo))
    if abs(hi - marks["Muzzle"].y) > 1e-4:
        bad.append("%s: Muzzle marker is %.4f m off the tip" % (label, hi - marks["Muzzle"].y))
    eye, fwd = Vector((0.0001, REAR_F - 0.22, SIGHT_U + 0.0007)), Vector((0, 1, 0))
    for n, t in trees.items():
        if t.ray_cast(eye, fwd)[0] is not None:
            bad.append("%s: %s blocks the sight line" % (label, n))
    low = {n for n, t in trees.items() if t.ray_cast(eye - Vector((0, 0, 0.0014)), fwd)[0] is not None}
    front = ({"FrontSight"} - hides) | ({"FlipFront"} if "flip_rear" in names and any(n in RAILED for n in names) else set())
    if low != front:
        bad.append("%s: sight line meets %s, expected %s" % (label, sorted(low), sorted(front)))
    for a, others in (("Magazine", ("TriggerGuard", "Trigger", "Handguard", "DeltaRing", "PistolGrip")),
                      ("Trigger", ("TriggerGuard", "PistolGrip")), ("AngledGrip", ("Magazine", "FrontSight")),
                      ("DotTube", ("FlipLeaf", "FlipFront")), ("ChargingHandle", ("Stock", "BufferTube", "CarryHandle", "FlipBase"))):
        for b in others:
            if a in trees and b in trees and touching(trees[a], trees[b]):
                bad.append("%s: %s cuts into %s" % (label, a, b))
    return bad, tris


def all_checks():
    bad, count, worst = [], 0, 0
    for m in MODULES.values():
        bad += check_module(m)
        print("  %-16s %5d tris  %s" % (m.name, sum(len(f) - 2 for p in m.parts for f in p.faces),
                                       " ".join("%s:%d" % (p.name, sum(len(f) - 2 for f in p.faces)) for p in m.parts)))
    for b, h, s, sight in itertools.product(BARRELS, FITS, ("stock_m4", "stock_m16"), SIGHTS):
        if b not in FITS[h]:
            continue
        for under, lamp, muz in itertools.product(("", "grip_angled", "grip_vertical", "hand_stop", "bipod"), ("", "weapon_light", "laser_sight"), ("", "suppressor")):
            if (under or lamp) and h not in RAILED:
                continue
            e, n = check_build(["receiver", b, h, s, *sight, *[x for x in (under, lamp, muz) if x]], (1200, TRI_BUDGET_RAILED))
            bad += e
            count, worst = count + 1, max(worst, n)
    for label, names in FACTORY.items():
        e, n = check_build(names, TRI_BUDGET, LENGTHS[label])
        bad += e
        print("  %s factory: %d tris" % (label, n))
    print("  %d builds checked, largest %d tris" % (count, worst))
    for e in sorted(set(bad))[:40]:
        print("  FAIL", e)
    print("  ALL CHECKS PASSED" if not bad else "  %d PROBLEM(S)" % len(set(bad)))
    return bad


# ------------------------------------------------------------------ output


def scene_for(root_name, mods, hides, marks, pivot):
    """Blender objects for a module or a whole gun, every transform applied, pivot as the origin."""
    ak.clear_scene()
    ak.GRIP, ak.LENGTH = Vector(pivot), 1.0
    coll, mats = bpy.context.scene.collection, ak.make_materials()
    root = bpy.data.objects.new(root_name, None)
    coll.objects.link(root)
    objs = {}
    for m, off in mods:
        for p in m.parts:
            if p.name in hides:
                continue
            o0 = ak.to_blender(p.origin + off)
            mesh = bpy.data.meshes.new(p.name)
            mesh.from_pydata([ak.to_blender(v + off) - o0 for v in p.verts], [], p.faces)
            used = sorted(set(p.mats))
            for i in used:
                mesh.materials.append(mats[i])
            mesh.polygons.foreach_set("material_index", [used.index(i) for i in p.mats])
            mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))
            mesh.update()
            ak.box_uv(mesh)
            o = bpy.data.objects.new(p.name, mesh)
            o.location, o.parent = o0, root
            coll.objects.link(o)
            objs[p.name] = o
    for name, key in (("Muzzle_Point", "Muzzle"), ("ADS_Point", "Sight")):
        if key in marks:
            e = bpy.data.objects.new(name, None)
            e.empty_display_size, e.location, e.parent = 0.02, ak.to_blender(marks[key]), root
            coll.objects.link(e)
            objs[name] = e
    bpy.context.view_layer.update()
    return root, objs


def side(v):
    return [round(v[1], 5), round(v[2], 5), round(v[0], 5)]


def install(folder):
    """The game's copy: markers and mounts in the side frame WeaponModels reads (x forward, y up, z right)."""
    os.makedirs(folder, exist_ok=True)
    for m in MODULES.values():
        root, objs = scene_for("AR15_" + m.name, [(m, ZERO)], set(), {}, m.pivot)
        ak.export_glb(os.path.join(folder, m.name + ".glb"), root, objs)
        meta = {"real": "AR-15 family, built by tools/weapons/ar15/build_ar15.py", "forward": "-z", "origin": side(m.pivot),
                "nodes": [p.name for p in m.parts],
                "markers": {k: side(v) for k, v in m.meta.get("markers", {}).items()},
                "mounts": {k: side(v) for k, v in m.meta.get("mounts", {}).items()}}
        meta.update({k: m.meta[k] for k in ("hides", "companion") if k in m.meta})
        with open(os.path.join(folder, m.name + ".json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump(meta, f, indent=1)
            f.write("\n")


def render(label, names, folder):
    mods, hides, marks = assemble(names)
    root, objs = scene_for({"m4": "M4Carbine_Root", "m16": "M16_Root"}.get(label, label), mods, hides, marks, GRIP)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x = sc.render.resolution_y = 512
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "Standard"
    sc.world = sc.world or bpy.data.worlds.new("World")
    sc.world.color = (0.30, 0.30, 0.31)
    sh = sc.display.shading
    sh.color_type, sh.background_type, sh.show_backface_culling = "MATERIAL", "WORLD", True
    cam = bpy.data.objects.new("ReviewCam", bpy.data.cameras.new("ReviewCam"))
    sc.collection.objects.link(cam)
    sc.camera, cam.data.clip_start = cam, 0.005
    tip = marks["Muzzle"].y
    mid = ak.to_blender((0, (tip - 0.31) / 2, -0.04))
    size, z = (tip + 0.31) * 1.05, Vector((0, 0, 1))

    def shot(name, pos, target, up, ortho=0.0, fov=60.0):
        d = (Vector(target) - Vector(pos)).normalized()
        right = d.cross(Vector(up)).normalized()
        cam.matrix_world = Matrix.Translation(pos) @ Matrix((right, right.cross(d), -d)).transposed().to_4x4()
        cam.data.type = "ORTHO" if ortho else "PERSP"
        if ortho:
            cam.data.ortho_scale = ortho
        else:
            cam.data.angle = math.radians(fov)
        for suffix, light in (("", "FLAT"), ("_shaded", "STUDIO")):
            sh.light, sh.show_cavity = light, light == "FLAT"
            sc.render.filepath = os.path.join(folder, label, name + suffix + ".png")
            bpy.ops.render.render(write_still=True)

    shot("side", mid + Vector((-2, 0, 0)), mid, z, size)
    shot("side_left", mid + Vector((2, 0, 0)), mid, z, size)
    shot("top", mid + Vector((0, 0, 2)), mid, Vector((-1, 0, 0)), size)
    shot("front", mid + Vector((0, -2, 0)), mid, z, 0.36)
    shot("first_person", ak.to_blender((-0.14, -0.40, 0.17)), ak.to_blender((0.02, 0.14, -0.02)), z, 0, 62)
    shot("ads", ak.to_blender((0, REAR_F - 0.22, SIGHT_U)), ak.to_blender((0, 1, SIGHT_U)), z, 0, 30)
    shot("three_quarter", ak.to_blender((-0.6, 0.75, 0.25)), mid, z, 0, 48)
    bpy.data.cameras.remove(cam.data)
    if label in FACTORY:
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, label + ".blend"))
        ak.export_glb(os.path.join(HERE, {"m4": "M4_Carbine.glb", "m16": "M16.glb"}[label]), root, objs)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    print("\n== M4 / M16 quality check ==")
    bad = all_checks()
    if "--no-render" not in argv:
        for label, names in RENDERS.items():
            render(label, names, os.path.join(HERE, "renders"))
    if bad:
        raise RuntimeError("Quality check failed")
    if "--game" in argv:
        install(os.path.abspath(argv[argv.index("--game") + 1]))


if __name__ == "__main__":
    main()
