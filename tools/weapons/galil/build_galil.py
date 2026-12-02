"""
Builds the modular low-poly Galil (the Collector's rifle) for Godot 4: one GLB per swappable part.

  blender -b --factory-startup -P build_galil.py -- --game assets/weapons/galil

Options after "--":  --game DIR  install the parts and their JSON    --no-render  skip the renders

Same frames, helpers and checks as tools/weapons/ar15 (r, f, u = right, forward, up; f = 0 at the
trigger, u = 0 on the bore), which this script imports. A 5.56 Galil with a 460 mm barrel, 0.84 m long
stock extended. Two looks of the same receiver:
  classic: wood handguard with a carry handle, folding tube stock (what any Galil has)
  modern:  ribbed polymer handguard with an under rail, adjustable stock (the Collector's, boss drop only)
"""
import importlib.util
import itertools
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("build_ar15", os.path.join(HERE, "..", "ar15", "build_ar15.py"))
ar = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ar)
ak = ar.ak
ar.MODULES.clear()
Module, tube, path_strip, teeth = ar.Module, ar.tube, ar.path_strip, ar.teeth
octagon, along = ak.octagon, ak.along

ak.MATERIALS = {"Wood": ((0.165, 0.056, 0.025), 0.62, 0.0), "Polymer": ((0.020, 0.021, 0.023), 0.70, 0.0),
                "Metal": ((0.042, 0.044, 0.050), 0.48, 0.55), "MetalWorn": ((0.190, 0.195, 0.205), 0.42, 0.65)}
WOOD, POLY, METAL, WORN = range(4)

GRIP = Vector((0.0, -0.052, -0.092))
ZERO = Vector((0.0, 0.0, 0.0))
LENGTH = 0.84
BUTT, TIP = -0.300, 0.540
REAR_F, SIGHT_U = -0.056, 0.068
RECV_BACK, RECV_FRONT = -0.078, 0.196
MAG_SEAT = Vector((0.0, 0.097, -0.072))
HANDLE_REST = Vector((0.0, 0.062, 0.0))
TRIGGER_PIVOT = Vector((0.0, 0.004, -0.042))
TRI_BUDGET = (1200, 3600)
FSB = 0.452                                     # front sight base on the barrel
RAIL_TOP = 0.0375                               # top of the dust cover rib: where an optic sits
OPTIC_F = 0.060                                 # the optic's mount, forward of the rear sight
SCOPE_AXIS = 0.085                              # scope sight line over the bore, above both iron sights


# ------------------------------------------------------------------ receiver


def receiver():
    m = Module("receiver", GRIP, markers={"GripR": (0, -0.050, -0.078), "GripL": (0, 0.250, -0.034),
                                          "Muzzle": (0, TIP, 0), "Sight": (0, REAR_F, SIGHT_U)},
               mounts={"optic": (0, OPTIC_F, RAIL_TOP)},
               optic_hides=["RearSight"])
    p = m.part("Receiver")
    p.loft([ak.arch(f, -0.040, 0.012, 0.0345, 0.0185, 0.55) for f in (RECV_BACK, 0.172)], METAL, 0.0010)
    p.box((-0.0200, 0.0200), (0.150, RECV_FRONT), (-0.036, 0.030), METAL, 0.0012)           # front trunnion
    p.box((-0.0185, 0.0185), (-0.092, RECV_BACK + 0.004), (-0.040, 0.030), METAL, 0.0010)    # rear trunnion
    p.box((-0.0166, 0.0166), (-0.076, 0.062), (-0.050, -0.036), METAL, 0.0010)               # trigger housing
    p.box((-0.0166, 0.0166), (0.050, 0.142), (-0.080, -0.040), METAL, 0.0010)                # magazine well
    p.box((0.0178, 0.0200), (0.040, 0.112), (-0.006, 0.020), WORN)                           # ejection port
    p.box((0.0178, 0.0215), (-0.050, 0.030), (-0.014, -0.006), WORN)                         # safety lever
    for s, f in itertools.product((-1, 1), (-0.082, 0.190)):
        p.rivet(s, f, 0.014, 0.0190, 0.0045)
    p = m.part("DustCover")
    p.box((-0.0100, 0.0100), (-0.030, 0.150), (0.0335, 0.0375), WORN, 0.0008)                # cover rib

    p = m.part("RearSight")
    p.box((-0.0100, 0.0100), (REAR_F - 0.012, REAR_F + 0.012), (0.0335, 0.0450), METAL, 0.0010)
    p.ring((0, REAR_F, SIGHT_U), (0, 1, 0), (0, 0, 1), 0.0085, 0.0085, 0.0040, METAL, 6)
    p.box((-0.0030, 0.0030), (REAR_F - 0.0040, REAR_F + 0.0040), (0.0440, SIGHT_U - 0.0098), METAL)
    for s in (-1, 1):                                                                        # guard ears
        p.box(sorted((s * 0.0098, s * 0.0124)), (REAR_F - 0.0065, REAR_F + 0.0065), (0.0420, SIGHT_U + 0.0030), METAL)

    p = m.part("TriggerGuard")
    path_strip(p, [(-0.016, -0.047), (-0.015, -0.066), (-0.007, -0.074), (0.038, -0.075), (0.056, -0.074)], 0.0060, 0.0036, METAL)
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

    p = m.part("Magazine", MAG_SEAT)
    c, st = Vector((0.0965, -0.0300)), []
    for h in (3, 5, 11, 17, 23, 27):
        st.append((c.copy(), h))
        c = c + Vector((math.sin(math.radians(h)), -math.cos(math.radians(h)))) * 0.0335
    st.append((c.copy(), 28))
    p.loft([along(q, h, 0.0740, 0.0120, 0.0030) for q, h in st], METAL)
    for k, s in itertools.product((-0.015, 0.013), (-1, 1)):                                 # pressed ribs
        rings = []
        for q, h in st[1::2]:
            ax = Vector((math.cos(math.radians(h)), math.sin(math.radians(h))))
            e0, e1 = q + ax * (k - 0.0032), q + ax * (k + 0.0032)
            rings.append([(s * 0.0108, *e0), (s * 0.0108, *e1), (s * 0.0134, *e1), (s * 0.0134, *e0)])
        p.loft(rings, METAL)
    q, h = st[-1]
    d = Vector((math.sin(math.radians(h)), -math.cos(math.radians(h))))
    p.loft([along(q - d * 0.004, h, 0.0790, 0.0138, 0.003), along(q + d * 0.005, h, 0.0790, 0.0138, 0.003)], WORN)

    p = m.part("ChargingHandle", HANDLE_REST)       # the Galil's bent cocking handle, left side
    p.cyl((-0.0180, 0.062, 0.006), (-0.0360, 0.062, 0.006), 0.0055, 0.0055, METAL, 6)
    p.cyl((-0.0360, 0.062, 0.004), (-0.0360, 0.062, 0.050), 0.0055, 0.0055, METAL, 6)
    p.cyl((-0.0360, 0.062, 0.048), (-0.0360, 0.062, 0.063), 0.0085, 0.0090, POLY, 6)


# ------------------------------------------------------------------ barrel


def barrel():
    m = Module("barrel_long", GRIP, markers={"Muzzle": (0, TIP, 0)}, mounts={"muzzle": (0, TIP - 0.038, 0)})
    p = m.part("Barrel")
    tube(p, [(RECV_FRONT - 0.004, 0.0120), (0.300, 0.0108), (FSB, 0.0098), (TIP - 0.075, 0.0094)], METAL)
    p.cyl((0, RECV_FRONT - 0.004, 0.0185), (0, 0.386, 0.0185), 0.0052, 0.0052, WORN, 6)      # gas tube
    p = m.part("GasBlock")
    p.box((-0.0112, 0.0112), (0.382, 0.420), (-0.0120, 0.0245), METAL, 0.0010)
    p = m.part("FlashHider")
    tube(p, [(TIP - 0.078, 0.0094), (TIP - 0.074, 0.0125), (TIP - 0.030, 0.0125), (TIP - 0.004, 0.0105), (TIP, 0.0085),
             (TIP - 0.001, 0.0058), (TIP - 0.020, 0.0058)], METAL)
    for i in range(4):
        a = i * math.tau / 4 + math.tau / 8
        c, s, r0, r1, w = math.cos(a), math.sin(a), 0.0105, 0.0132, 0.0020
        p.loft([[(c * r - s * k, f, s * r + c * k) for r, k in ((r0, -w), (r0, w), (r1, w), (r1, -w))]
                for f in (TIP - 0.056, TIP - 0.012)], POLY)
    p = m.part("FrontSight")
    p.box((-0.0075, 0.0075), (FSB - 0.006, FSB + 0.024), (0.0020, 0.0170), METAL, 0.0008)
    p.box((-0.0036, 0.0036), (FSB - 0.001, FSB + 0.012), (0.0150, SIGHT_U), METAL)
    p.ring((0, FSB + 0.0055, SIGHT_U), (0, 1, 0), (0, 0, 1), 0.0098, 0.0098, 0.0044, METAL, 6)   # the Galil's hood
    

# ------------------------------------------------------------------ handguards


def handguard_classic():
    f0, f1 = RECV_FRONT - 0.004, 0.388
    m = Module("handguard_classic", GRIP, markers={"GripL": (0, 0.292, -0.030)})
    p = m.part("Handguard")
    p.loft([octagon(f, -0.0300, 0.0290, 0.0292, 0.0120) for f in (f0 + 0.006, f1)], WOOD, 0.0010)
    for s in (-1, 1):
        for u in (-0.0150, -0.0010, 0.0130):                                                  # the grooves, as ridges
            p.box(sorted((s * 0.0290, s * 0.0304)), (f0 + 0.030, f1 - 0.024), (u - 0.0035, u + 0.0035), WOOD)
        for f, u in ((f0 + 0.020, 0.0100), (f0 + 0.020, -0.0120)):
            p.rivet(s, f, u, 0.0304, 0.0040)
    tube(m.part("HandguardRing"), [(f0, 0.0262), (f0 + 0.006, 0.0262)], METAL)
    tube(m.part("HandguardCap"), [(f1 - 0.001, 0.0300), (f1 + 0.008, 0.0260)], METAL)
    p = m.part("CarryHandle")                                                                 # bent wire handle, left of the sight line
    x = -0.0185
    p.cyl((x, f0 + 0.020, 0.024), (x, f0 + 0.020, 0.070), 0.0048, 0.0048, METAL, 6)
    p.cyl((x, f1 - 0.030, 0.024), (x, f1 - 0.030, 0.070), 0.0048, 0.0048, METAL, 6)
    p.cyl((x, f0 + 0.018, 0.0690), (x, f1 - 0.028, 0.0690), 0.0105, 0.0105, POLY, 6)          # grip
    for f in (f0 + 0.020, f1 - 0.030):
        p.box((x - 0.006, 0.004), (f - 0.006, f + 0.006), (0.020, 0.030), METAL)


def handguard_modern():
    f0, f1 = RECV_FRONT - 0.004, 0.398
    m = Module("handguard_modern", GRIP, markers={"GripL": (0, 0.300, -0.0335)},
               mounts={"under": (0, 0.318, -0.0345), "side": (-0.033, 0.318, 0)})
    ring = m.part("HandguardRing")
    tube(ring, [(f0, 0.0272), (f0 + 0.004, 0.0300), (f0 + 0.014, 0.0300), (f0 + 0.018, 0.0275)], METAL)
    p = m.part("Handguard")
    st = [(f0 + 0.016, 0.0275), (f0 + 0.024, 0.0295)]
    ribs, pitch = 7, (f1 - f0 - 0.046) / 7
    for i in range(ribs):
        f = f0 + 0.030 + i * pitch
        st += [(f, 0.0290), (f + pitch * 0.22, 0.0322), (f + pitch * 0.78, 0.0322)]
    tube(p, st + [(f1 - 0.010, 0.0300), (f1 - 0.001, 0.0270)], POLY)
    tube(m.part("HandguardCap"), [(f1 - 0.003, 0.0265), (f1 + 0.006, 0.0235)], METAL)
    p = m.part("RailUnder")
    p.box((-0.0082, 0.0082), (f0 + 0.090, f1 - 0.016), (-0.0345, -0.0275), METAL)
    teeth(p, f0 + 0.092, f1 - 0.018, -0.0338, (0, -1))
    for s in (-1, 1):                                                                         # side vents
        for i in range(4):
            f = f0 + 0.050 + i * 0.034
            p.box(sorted((s * 0.0280, s * 0.0330)), (f, f + 0.022), (-0.0050, 0.0050), POLY)


# ------------------------------------------------------------------ stocks


def stock_folding():
    m = Module("stock_folding", GRIP)
    p = m.part("Hinge")
    p.box((-0.0165, 0.0165), (-0.104, RECV_BACK + 0.006), (-0.0400, 0.0265), METAL, 0.0010)
    p.cyl((0.0160, -0.092, 0.0100), (0.0215, -0.092, 0.0100), 0.0070, 0.0070, WORN, 6)
    p = m.part("StockFrame")
    p.cyl((0, -0.100, 0.0125), (0, BUTT + 0.016, -0.0060), 0.0068, 0.0068, METAL, 6)
    p.cyl((0, -0.100, -0.0300), (0, BUTT + 0.016, -0.1020), 0.0068, 0.0068, METAL, 6)
    p = m.part("ButtPlate")
    p.plate([(BUTT + 0.016, 0.000), (BUTT + 0.004, -0.004), (BUTT, -0.012), (BUTT, -0.126), (BUTT + 0.010, -0.132),
             (BUTT + 0.016, -0.128)], -0.0200, 0.0200, POLY, 0.0020)
    p.box((-0.0200, 0.0200), (BUTT - 0.003, BUTT + 0.003), (-0.120, -0.018), WORN)


def stock_modern():
    butt = BUTT
    m = Module("stock_modern", GRIP)
    p = m.part("Hinge")
    p.box((-0.0170, 0.0170), (-0.108, RECV_BACK + 0.006), (-0.0400, 0.0275), METAL, 0.0010)
    p.cyl((0.0165, -0.094, 0.0090), (0.0225, -0.094, 0.0090), 0.0075, 0.0075, WORN, 6)
    p = m.part("BufferTube")
    p.cyl((0, -0.106, -0.0050), (0, -0.262, -0.0050), 0.0150, 0.0150, METAL, 8)
    p = m.part("Stock")
    p.loft([octagon(f, lo, hi, w, 0.008) for f, lo, hi, w in
            ((-0.136, -0.0210, 0.0190, 0.0165), (-0.148, -0.0265, 0.0215, 0.0190), (butt + 0.012, -0.0265, 0.0215, 0.0190))], POLY)
    p.plate([(-0.150, -0.020), (butt + 0.012, -0.020), (butt + 0.012, -0.126), (butt + 0.030, -0.128), (-0.244, -0.083),
             (-0.222, -0.052), (-0.178, -0.037), (-0.150, -0.034)], -0.0125, 0.0125, POLY, 0.0020)
    p.box((-0.0120, 0.0120), (-0.230, -0.158), (0.0200, 0.0290), POLY, 0.0015)                # cheek riser
    p = m.part("ButtPad")
    p.loft([octagon(butt + 0.014, -0.131, 0.0235, 0.0205, 0.009), octagon(butt + 0.004, -0.131, 0.0235, 0.0205, 0.009),
            octagon(butt, -0.127, 0.0205, 0.0175, 0.008)], WORN)
    for s in (-1, 1):                                                                         # slotted side panels
        ab = sorted((s * 0.0188, s * 0.0218))
        for u in (-0.0150, -0.0015, 0.0115):
            p.box(ab, (butt + 0.016, -0.150), (u - 0.0017, u + 0.0017), POLY)
    m.part("StockLever").plate([(-0.150, -0.0320), (-0.150, -0.0470), (-0.190, -0.0520), (-0.226, -0.0820), (-0.234, -0.0750),
                                (-0.200, -0.0380), (-0.182, -0.0320)], -0.0088, 0.0088, METAL)


# ------------------------------------------------------------------ optic


def scope_1_4x():
    """The variable 1-4x scope on a riser over the dust cover, authored around its mount point. The tube is
    open so the sight line runs through it; its axis sits above both iron sights."""
    length, radius = 0.112, 0.018
    axis = SCOPE_AXIS - RAIL_TOP
    m = Module("scope_1_4x", ZERO, markers={"Sight": (0, -length * 0.43, axis), "ScopeLens": (0, -length * 0.5, axis)})
    p = m.part("ScopeMount")
    p.box((-0.013, 0.013), (-length * 0.34, length * 0.34), (-0.004, 0.006), METAL, 0.0012)
    for f in (-length * 0.25, length * 0.22):
        p.box((-0.012, 0.012), (f - 0.006, f + 0.006), (0.003, axis - radius * 0.68), METAL)
    p = m.part("ScopeTube")
    stations = ((-length * 0.5, radius), (length * 0.5, radius), (length * 0.5, radius * 0.76), (-length * 0.5, radius * 0.76))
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


# ------------------------------------------------------------------ grip


def grip_vertical():
    m = Module("grip_vertical", ZERO, markers={"GripL": (0, 0.0, -0.048)})
    p = m.part("VerticalGrip")
    p.box((-0.0135, 0.0135), (-0.022, 0.022), (-0.0070, 0.0050), POLY, 0.0012)
    p.cyl((0, 0, -0.004), (0, 0, -0.078), 0.0150, 0.0165, POLY)
    p.cyl((0, 0, -0.076), (0, 0, -0.084), 0.0180, 0.0160, POLY)
    for u in (-0.026, -0.044, -0.062):
        p.cyl((0, 0, u), (0, 0, u - 0.006), 0.0172, 0.0172, POLY)


receiver()
barrel()
handguard_classic()
handguard_modern()
stock_folding()
stock_modern()
grip_vertical()
scope_1_4x()

# ------------------------------------------------------------------ assembly and checks

ar.MOUNT.clear()
ar.MOUNT.update({"grip_vertical": "under", "scope_1_4x": "optic"})
FACTORY = {"galil": ["receiver", "barrel_long", "handguard_classic", "stock_folding"]}
COLLECTOR = ["receiver", "barrel_long", "handguard_modern", "stock_modern", "grip_vertical", "scope_1_4x"]
BUILDS = [["receiver", "barrel_long", h, s] for h, s in itertools.product(("handguard_classic", "handguard_modern"),
                                                                           ("stock_folding", "stock_modern"))]
BUILDS += [COLLECTOR, ["receiver", "barrel_long", "handguard_modern", "stock_folding", "grip_vertical"]]
BUILDS += [["receiver", "barrel_long", h, s, "scope_1_4x"] for h, s in itertools.product(("handguard_classic", "handguard_modern"),
                                                                                       ("stock_folding", "stock_modern"))]
RENDERS = {"galil": FACTORY["galil"], "galil_collector": COLLECTOR,
           "galil_classic_scope": ["receiver", "barrel_long", "handguard_classic", "stock_folding", "scope_1_4x"],
           "galil_modern_stock_classic_hg": ["receiver", "barrel_long", "handguard_classic", "stock_modern"]}


def check_build(names):
    bad, label = [], "+".join(names[1:])
    mods, hides, marks = ar.assemble(names)
    shells, tris, lo, hi, trees = [], 0, 9.0, -9.0, {}
    for m, off in mods:
        for p in m.parts:
            if p.name in hides:
                continue
            n, (a, b), tree, sh = ar.shells_of(m, p, off)
            tris, lo, hi = tris + n, min(lo, a), max(hi, b)
            trees[p.name] = tree
            shells += [(p.name, c, t) for c, t in sh]
    reached, stack = {0}, [0]
    while stack:
        a = stack.pop()
        for b in range(len(shells)):
            if b not in reached and ar.touching(shells[a][2], shells[b][2]):
                reached.add(b)
                stack.append(b)
    for i, (n, c, _t) in enumerate(shells):
        if i not in reached:
            bad.append("%s: %s floats near %s" % (label, n, [round(x, 3) for x in c]))
    if not TRI_BUDGET[0] <= tris <= TRI_BUDGET[1]:
        bad.append("%s: %d tris is out of budget" % (label, tris))
    if abs(hi - lo - LENGTH) > LENGTH * 0.01:
        bad.append("%s: length %.4f m" % (label, hi - lo))
    if abs(hi - marks["Muzzle"].y) > 1e-4:
        bad.append("%s: Muzzle marker is %.4f m off the tip" % (label, hi - marks["Muzzle"].y))
    scoped = "scope_1_4x" in names
    sight_u = marks["Sight"].z
    eye, fwd = Vector((0.0001, marks["Sight"].y - 0.22, sight_u + 0.0007)), Vector((0, 1, 0))
    for n, t in trees.items():
        if t.ray_cast(eye, fwd)[0] is not None:
            bad.append("%s: %s blocks the sight line" % (label, n))
    low = {n for n, t in trees.items() if t.ray_cast(eye - Vector((0, 0, 0.0014)), fwd)[0] is not None}
    if low != (set() if scoped else {"FrontSight"}):
        bad.append("%s: sight line meets %s, expected %s" % (label, sorted(low), "nothing" if scoped else "the front sight"))
    for a, others in (("Magazine", ("TriggerGuard", "Trigger", "Handguard", "PistolGrip")),
                      ("Trigger", ("TriggerGuard", "PistolGrip")),
                      ("ChargingHandle", ("Stock", "BufferTube", "StockFrame", "Hinge", "CarryHandle", "RearSight", "ScopeTube", "ScopeRings", "ScopeMount")),
                      ("ScopeTube", ("RearSight", "CarryHandle", "FrontSight")), ("ScopeMount", ("RearSight",)),
                      ("VerticalGrip", ("Magazine", "FrontSight", "GasBlock"))):
        for b in others:
            if a in trees and b in trees and ar.touching(trees[a], trees[b]):
                bad.append("%s: %s cuts into %s" % (label, a, b))
    return bad, tris


def all_checks():
    bad = []
    for m in ar.MODULES.values():
        bad += ar.check_module(m)
        print("  %-18s %5d tris  %s" % (m.name, sum(len(f) - 2 for p in m.parts for f in p.faces),
                                        " ".join("%s:%d" % (p.name, sum(len(f) - 2 for f in p.faces)) for p in m.parts)))
    for names in BUILDS:
        e, n = check_build(names)
        bad += e
        print("  %-60s %d tris" % ("+".join(names[1:]), n))
    for e in sorted(set(bad))[:40]:
        print("  FAIL", e)
    print("  ALL CHECKS PASSED" if not bad else "  %d PROBLEM(S)" % len(set(bad)))
    return bad


# ------------------------------------------------------------------ output


def side(v):
    return [round(v[1], 5), round(v[2], 5), round(v[0], 5)]


def install(folder):
    os.makedirs(folder, exist_ok=True)
    for m in ar.MODULES.values():
        root, objs = ar.scene_for("Galil_" + m.name, [(m, ZERO)], set(), {}, m.pivot)
        ak.export_glb(os.path.join(folder, m.name + ".glb"), root, objs)
        meta = {"real": "Galil, built by tools/weapons/galil/build_galil.py", "forward": "-z", "origin": side(m.pivot),
                "nodes": [p.name for p in m.parts],
                "markers": {k: side(v) for k, v in m.meta.get("markers", {}).items()},
                "mounts": {k: side(v) for k, v in m.meta.get("mounts", {}).items()}}
        meta.update({k: m.meta[k] for k in ("hides", "companion", "optic_hides") if k in m.meta})
        with open(os.path.join(folder, m.name + ".json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump(meta, f, indent=1)
            f.write("\n")


def render(label, names, folder):
    mods, hides, marks = ar.assemble(names)
    root, objs = ar.scene_for("Galil_Root", mods, hides, marks, GRIP)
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
    mid = ak.to_blender((0, (TIP + BUTT) / 2, -0.04))
    size, z = (TIP - BUTT) * 1.1, Vector((0, 0, 1))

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
    ads_f, ads_u = marks["Sight"].y - 0.22, marks["Sight"].z
    shot("ads", ak.to_blender((0, ads_f, ads_u)), ak.to_blender((0, 1, ads_u)), z, 0, 30)
    shot("three_quarter", ak.to_blender((-0.7, 0.8, 0.28)), mid, z, 0, 48)
    bpy.data.cameras.remove(cam.data)
    if label == "galil_collector":
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "galil.blend"))
        ak.export_glb(os.path.join(HERE, "Galil_Collector.glb"), root, objs)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    print("\n== Galil quality check ==")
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
