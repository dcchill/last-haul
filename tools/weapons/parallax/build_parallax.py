"""
Builds the Eidolon M-77 Parallax (the Overseer's bullpup bolt-action sniper rifle) for Godot 4: a receiver
module plus its integrated thermal scope, one GLB and JSON each.

  blender -b --factory-startup -P build_parallax.py -- --game assets/weapons/parallax

Options after "--":  --game DIR  install the modules and their JSON    --no-render  skip the renders

Same frames, helpers and checks as tools/weapons/ar15 and galil (r, f, u = right, forward, up; f = 0 at the
trigger, u = 0 on the bore). Proportions are read off the owner's reference side view (1220 px = 1.00 m,
trigger at x 600 px, bore at y 315 px), so X() and Y() below take reference pixels.

The rifle is a bullpup: the magazine and the bolt sit behind the pistol grip, the integrated suppressor is
almost half the length, and the digital thermal scope is part of the rifle (no optic or muzzle slot). The
scope module is loaded through the receiver's "integrated" list, so WeaponModels gives it the Optic node and
ScopeLens marker the scope display needs. Optional parts borrow the AR-15 bipod, light and laser at the
"under" and "side" mounts.
"""
import importlib.util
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
BORROWED = {k: ar.MODULES[k] for k in ("bipod", "laser_sight", "weapon_light")}
ar.MODULES.clear()
Module, tube, path_strip, teeth = ar.Module, ar.tube, ar.path_strip, ar.teeth
octagon, along = ak.octagon, ak.along

# Linear base colour, roughness, metallic. Grey painted housing with olive furniture, as in the reference.
ak.MATERIALS = {"Housing": ((0.120, 0.118, 0.110), 0.58, 0.15), "Polymer": ((0.030, 0.030, 0.031), 0.72, 0.0),
                "Metal": ((0.085, 0.080, 0.072), 0.46, 0.55), "MetalWorn": ((0.230, 0.230, 0.225), 0.42, 0.6),
                "Olive": ((0.120, 0.128, 0.072), 0.66, 0.0)}
HOUSING, POLY, METAL, WORN, OLIVE = range(5)
# The borrowed AR-15 parts were authored with POLY, METAL, WORN = 0, 1, 2.
for _m in BORROWED.values():
    for _p in _m.parts:
        _p.mats = [{0: POLY, 1: METAL, 2: WORN}[i] for i in _p.mats]

K = 1.0 / 1220.0                                   # metres per reference pixel


def X(px):
    return (px - 600) * K


def Y(py):
    return (315 - py) * K


LENGTH = 1.00
BUTT, TIP = X(120), X(1340)
GRIP = Vector((0.0, -0.059, -0.092))               # pivot: middle of the pistol grip
ZERO = Vector((0.0, 0.0, 0.0))
W = 0.028                                          # receiver half width
BODY_BACK, BODY_FRONT = X(150), X(812)
BODY_LO, BODY_HI = Y(346), Y(260)
RAIL_TOP = Y(250)
OPTIC = Vector((0.0, X(640), RAIL_TOP))            # where the scope's mount sits on the rail
MAG_SEAT = Vector((0.0, X(376), Y(405)))
HANDLE_REST = Vector((0.0285, X(395), Y(298)))
BOLT_TRAVEL = 0.09                                 # PlayerWeapons._pump pulls Action back this far
TRIGGER_PIVOT = Vector((0.0, X(598), -0.030))
UNDER = Vector((0.0, X(740), Y(396) - 0.0051))
SIDE = Vector((-0.035, X(745), -0.0357))
TRI_BUDGET = (1500, 4500)
# Scope frame, absolute. The eyepiece is an open tube; the lens picture is drawn at its rear.
SCOPE_AXIS = Y(190)
EYE_IN, EYE_OUT = 0.0160, 0.0205
EYE_BACK = X(445)


def rel(v):
    """Absolute design point -> the scope module's frame (its mount point)."""
    return tuple(Vector(v) - OPTIC)


# ------------------------------------------------------------------ receiver


def receiver():
    m = Module("receiver", GRIP,
               markers={"GripR": (0, -0.055, -0.080), "GripL": (0, X(730), -0.050), "Muzzle": (0, TIP, 0),
                        "Sight": (0, EYE_BACK + 0.009, SCOPE_AXIS)},
               mounts={"optic": tuple(OPTIC), "under": tuple(UNDER), "side": tuple(SIDE)},
               integrated={"scope_thermal": "optic"})

    p = m.part("Receiver")
    p.loft([octagon(f, BODY_LO, BODY_HI, W, 0.0060) for f in (BODY_BACK, BODY_FRONT)], HOUSING, 0.0015)
    for s in (-1, 1):                                                                       # vent slots
        for x in (606, 640, 674):
            p.box(sorted((s * (W - 0.0004), s * (W + 0.0012))), (X(x), X(x + 24)), (Y(277), Y(268)), POLY)
    p.box((W - 0.0004, W + 0.0010), (X(442), X(474)), (Y(306), Y(284)), WORN)            # maker's badge
    for s in (-1, 1):
        for x, y in ((185, 372), (262, 372), (282, 372)):
            p.rivet(s, X(x), Y(y), 0.0265 if x < 300 else W, 0.0030)

    p = m.part("StockLower")
    p.plate([(X(148), Y(300)), (X(458), Y(300)), (X(458), Y(345)), (X(447), Y(440)), (X(300), Y(440)),
             (X(290), Y(447)), (X(165), Y(447)), (X(148), Y(430))], -0.0265, 0.0265, HOUSING, 0.0016)
    for s in (-1, 1):                                                                       # inset side panels
        p.plate([(X(160), Y(352)), (X(238), Y(352)), (X(246), Y(372)), (X(214), Y(434)), (X(160), Y(434))],
                *sorted((s * 0.0260, s * 0.0282)), POLY)

    p = m.part("ButtPad")
    p.loft([octagon(f, Y(450), Y(262), 0.0295, 0.0090) for f in (BUTT, BODY_BACK + 0.003)], POLY)
    m.part("CheekPad").box((-0.0200, 0.0200), (X(195), X(345)), (BODY_HI - 0.001, Y(249)), OLIVE, 0.0020)

    p = m.part("TopRail")
    p.box((-0.0120, 0.0120), (X(440), X(782)), (BODY_HI - 0.001, RAIL_TOP), METAL, 0.0010)
    for x in (452, 768):
        p.box((-0.0125, 0.0125), (X(x), X(x + 10)), (RAIL_TOP - 0.002, RAIL_TOP + 0.0012), WORN)

    p = m.part("ElectronicsHousing")                                                        # battery and processor
    for s in (-1, 1):
        p.plate([(X(662), Y(298)), (X(800), Y(298)), (X(807), Y(310)), (X(807), Y(337)), (X(662), Y(337))],
                *sorted((s * (W - 0.0010), s * (W + 0.0030))), OLIVE, 0.0012)
        for x in (742, 757, 772):
            p.box(sorted((s * (W + 0.0025), s * (W + 0.0055))), (X(x), X(x) + 0.006), (Y(332), Y(303)), METAL)
    p.cyl((-(W + 0.0025), X(690), Y(318)), (-(W + 0.0085), X(690), Y(318)), 0.0090, 0.0085, POLY, 8)  # battery cap

    p = m.part("Handguard")
    p.plate([(X(650), Y(333)), (X(808), Y(333)), (X(808), Y(352)), (X(790), Y(378)), (X(700), Y(388)), (X(655), Y(388)),
             (X(648), Y(370))], -0.0260, 0.0260, OLIVE, 0.0020)
    p = m.part("RailUnder")
    p.box((-0.0085, 0.0085), (X(690), X(792)), (Y(396), Y(388) + 0.0006), METAL)
    teeth(p, X(694), X(788), -Y(396) - 0.0008, (0, -1), 0.0085, 0.0205)
    m.part("RailSide").box((-0.0310, -0.0250), (X(700), X(792)), (Y(372), Y(345)), METAL)

    p = m.part("Suppressor")
    p.loft([octagon(f, -w, w, w, w * 0.32) for f, w in ((BODY_FRONT - 0.002, 0.0320), (X(818), 0.0380), (X(1324), 0.0380),
                                                       (X(1336), 0.0310))], METAL)
    p = m.part("SuppressorCollar")
    p.loft([octagon(f, -0.0392, 0.0392, 0.0392, 0.0125) for f in (X(822), X(832))], WORN)
    p = m.part("MuzzleCap")                                                                 # open bore, dark inside
    st = ((X(1330), 0.0150), (TIP, 0.0150), (TIP, 0.0082), (X(1330), 0.0082))
    verts = [(math.cos((i + 0.5) * math.tau / 8) * r, f, math.sin((i + 0.5) * math.tau / 8) * r) for f, r in st for i in range(8)]
    faces = [[k * 8 + i, k * 8 + (i + 1) % 8, ((k + 1) % 4) * 8 + (i + 1) % 8, ((k + 1) % 4) * 8 + i] for k in range(4) for i in range(8)]
    p.shell(verts, faces, WORN)
    m.part("Bore").cyl((0, X(1324), 0), (0, X(1332), 0), 0.0090, 0.0090, POLY, 8)

    p = m.part("BoltSlot")                                                                  # right side, behind the grip
    p.box((W - 0.0008, W + 0.0006), (X(262), X(410)), (Y(310), Y(286)), POLY)

    p = m.part("PistolGrip")
    rake = math.radians(15)

    def at(t):
        return (X(550) - math.sin(rake) * t, Y(345) - math.cos(rake) * t)

    p.loft([along(at(-0.004), -8, 0.050, 0.0130, 0.005), along(at(0.020), -15, 0.050, 0.0138, 0.006),
            along(at(0.050), -15, 0.045, 0.0145, 0.006), along(at(0.085), -15, 0.050, 0.0150, 0.006),
            along(at(0.118), -15, 0.046, 0.0150, 0.006), along(at(0.142), -15, 0.044, 0.0140, 0.006)], POLY)
    for t in (0.035, 0.068, 0.100):                                                         # finger ridges
        c = at(t)
        p.plate([(c[0] + 0.020, c[1] + 0.006), (c[0] + 0.0275, c[1] - 0.001), (c[0] + 0.020, c[1] - 0.008)],
                -0.0120, 0.0120, POLY)

    p = m.part("TriggerGuard")
    path_strip(p, [(-0.034, -0.060), (-0.026, -0.076), (0.000, -0.0805), (0.034, -0.0785), (0.049, -0.069), (0.052, -0.054)],
               0.0060, 0.0045, POLY)
    p = m.part("Trigger", TRIGGER_PIVOT)
    p.plate([(-0.0050, -0.024), (0.0060, -0.024), (0.0040, -0.050), (0.0062, -0.062), (0.0010, -0.068), (-0.0040, -0.056)],
            -0.0035, 0.0035, WORN)
    m.part("Selector").plate([(X(546), Y(343)), (X(580), Y(340)), (X(580), Y(349)), (X(546), Y(353))], W - 0.002, W + 0.0035, WORN)

    p = m.part("Magazine", MAG_SEAT)
    st = [((X(376), Y(405)), 4, 0.098), ((X(380), Y(480)), 4, 0.094), ((X(386), Y(552)), 4, 0.090)]
    p.loft([along(c, h, d, 0.0165, 0.004) for c, h, d in st], POLY)
    for s in (-1, 1):
        p.box(sorted((s * 0.0160, s * 0.0180)), (X(352), X(358)), (Y(540), Y(450)), POLY)
    p.loft([along((X(387), Y(551)), 4, 0.096, 0.0180, 0.004), along((X(388), Y(562)), 4, 0.094, 0.0175, 0.004)], WORN)

    p = m.part("ChargingHandle", HANDLE_REST)                                               # bolt handle
    p.box((0.0230, 0.0295), (X(386), X(406)), (Y(308), Y(288)), METAL)
    p.cyl((0.0280, X(396), Y(298)), (0.0470, X(398), Y(302)), 0.0042, 0.0042, METAL, 6)
    p.cyl((0.0450, X(398), Y(302)), (0.0560, X(398), Y(303)), 0.0080, 0.0075, POLY, 8)


# ------------------------------------------------------------------ integrated thermal scope


def scope_thermal():
    m = Module("scope_thermal", ZERO,
               markers={"Sight": rel((0, EYE_BACK + 0.009, SCOPE_AXIS)), "ScopeLens": rel((0, EYE_BACK + 0.003, SCOPE_AXIS))},
               lens_radius=EYE_IN)
    p = m.part("ScopeMount")
    p.box((-0.0170, 0.0170), (rel((0, X(570), 0))[1], rel((0, X(705), 0))[1]), (-0.0010, Y(232) - RAIL_TOP + 0.0008), METAL, 0.0015)
    for f in (X(585), X(680)):                                                              # clamp bolts
        p.cyl(rel((0.0165, f, RAIL_TOP + 0.007)), rel((0.0205, f, RAIL_TOP + 0.007)), 0.0040, 0.0040, WORN, 6)
    p = m.part("ScopeBody")
    p.loft([[rel(v) for v in octagon(f, lo, hi, w, c)] for f, lo, hi, w, c in (
        (X(498), Y(228), Y(160), 0.0225, 0.0070), (X(700), Y(232), Y(155), 0.0250, 0.0075),
        (X(765), Y(229), Y(158), 0.0245, 0.0080))], HOUSING, 0.0010)
    p = m.part("ScopeFrontLens")
    p.cyl(rel((0, X(763), SCOPE_AXIS - 0.002)), rel((0, X(768), SCOPE_AXIS - 0.002)), 0.0165, 0.0160, POLY, 8)
    p = m.part("ScopeWindow")                                                               # status display, right side
    p.box((0.0238, 0.0262), (rel((0, X(705), 0))[1], rel((0, X(745), 0))[1]), (Y(200) - RAIL_TOP, Y(174) - RAIL_TOP), POLY)
    p = m.part("ScopeKnob")
    p.cyl(rel((0.0230, X(545), Y(185))), rel((0.0320, X(545), Y(185))), 0.0120, 0.0120, METAL, 8)
    p.cyl(rel((0.0318, X(545), Y(185))), rel((0.0345, X(545), Y(185))), 0.0095, 0.0085, WORN, 8)
    p = m.part("ScopeEyepiece")
    for (f0, f1, r_out, mat) in ((X(500), EYE_BACK + 0.006, EYE_OUT, METAL), (EYE_BACK + 0.0065, EYE_BACK, EYE_OUT + 0.0020, POLY)):
        st = ((f1, r_out), (f0, r_out), (f0, EYE_IN), (f1, EYE_IN))
        verts = [rel((math.cos((i + 0.5) * math.tau / 8) * r, f, SCOPE_AXIS + math.sin((i + 0.5) * math.tau / 8) * r))
                 for f, r in st for i in range(8)]
        faces = [[k * 8 + i, k * 8 + (i + 1) % 8, ((k + 1) % 4) * 8 + (i + 1) % 8, ((k + 1) % 4) * 8 + i] for k in range(4) for i in range(8)]
        p.shell(verts, faces, mat)


receiver()
scope_thermal()
ar.MODULES.update(BORROWED)

# ------------------------------------------------------------------ assembly and checks

ar.MOUNT.clear()
ar.MOUNT.update({"scope_thermal": "optic", "bipod": "under", "weapon_light": "side", "laser_sight": "side"})
STANDARD = ["receiver", "scope_thermal"]
BUILDS = [STANDARD, STANDARD + ["bipod"], STANDARD + ["weapon_light"], STANDARD + ["laser_sight"],
          STANDARD + ["bipod", "weapon_light"], STANDARD + ["bipod", "laser_sight"]]
RENDERS = {"parallax": STANDARD, "parallax_bipod_light": STANDARD + ["bipod", "weapon_light"]}
OWN = ("receiver", "scope_thermal")


def check_build(names):
    bad, label = [], "+".join(names[1:])
    mods, hides, marks = ar.assemble(names)
    shells, tris, lo, hi, trees = [], 0, 9.0, -9.0, {}
    for m, off in mods:
        for p in m.parts:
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
    if names == STANDARD and not TRI_BUDGET[0] <= tris <= TRI_BUDGET[1]:
        bad.append("%s: %d tris is out of budget" % (label, tris))
    if abs(hi - lo - LENGTH) > LENGTH * 0.01:
        bad.append("%s: length %.4f m" % (label, hi - lo))
    if abs(hi - marks["Muzzle"].y) > 1e-4:
        bad.append("%s: Muzzle marker is %.4f m off the tip" % (label, hi - marks["Muzzle"].y))
    # Looking down the eyepiece, the first thing the eye meets is the scope body's rear face (the display):
    # nothing in front of the eye, and nothing clips the opening.
    sight = marks["Sight"]
    for dr, du in ((0, 0), (EYE_IN * 0.8, 0), (-EYE_IN * 0.8, 0), (0, EYE_IN * 0.8), (0, -EYE_IN * 0.8)):
        eye, fwd = Vector((dr + 0.0001, sight.y - 0.22, sight.z + du + 0.0003)), Vector((0, 1, 0))
        hits = sorted((t.ray_cast(eye, fwd)[3], n) for n, t in trees.items() if t.ray_cast(eye, fwd)[0] is not None)
        if not hits or hits[0][1] != "ScopeBody":
            bad.append("%s: sight line meets %s first, not the scope display" % (label, hits[0][1] if hits else "nothing"))
    handle = next(p for m, _o in mods if m.name == "receiver" for p in m.parts if p.name == "ChargingHandle")
    back = ar.shells_of(MODULES_RECEIVER(), handle, Vector((0, -BOLT_TRAVEL, 0)))[2]
    for a, tree_a, others in (("Magazine", trees["Magazine"], ("TriggerGuard", "Trigger", "PistolGrip", "Handguard")),
                              ("Trigger", trees["Trigger"], ("TriggerGuard", "PistolGrip")),
                              ("ChargingHandle", trees["ChargingHandle"], ("CheekPad", "ScopeEyepiece", "ScopeBody", "ScopeMount", "ScopeKnob")),
                              ("ChargingHandle pulled back", back, ("CheekPad", "ButtPad", "ScopeEyepiece", "ScopeKnob", "Magazine")),
                              ("BipodLegs", trees.get("BipodLegs"), ("TriggerGuard", "Magazine", "PistolGrip")),
                              ("WeaponLight", trees.get("WeaponLight"), ("ElectronicsHousing", "TriggerGuard"))):
        for b in others:
            if tree_a is not None and b in trees and ar.touching(tree_a, trees[b]):
                bad.append("%s: %s cuts into %s" % (label, a, b))
    return bad, tris


def MODULES_RECEIVER():
    return ar.MODULES["receiver"]


def all_checks():
    bad = []
    for name in OWN:
        m = ar.MODULES[name]
        bad += ar.check_module(m)
        print("  %-14s %5d tris  %s" % (m.name, sum(len(f) - 2 for p in m.parts for f in p.faces),
                                        " ".join("%s:%d" % (p.name, sum(len(f) - 2 for f in p.faces)) for p in m.parts)))
    for names in BUILDS:
        e, n = check_build(names)
        bad += e
        print("  %-44s %d tris" % ("+".join(names) if names == STANDARD else "+ " + "+".join(names[2:]), n))
    for e in sorted(set(bad))[:40]:
        print("  FAIL", e)
    print("  ALL CHECKS PASSED" if not bad else "  %d PROBLEM(S)" % len(set(bad)))
    return bad


# ------------------------------------------------------------------ output


def side(v):
    return [round(v[1], 5), round(v[2], 5), round(v[0], 5)]


def install(folder):
    os.makedirs(folder, exist_ok=True)
    for name in OWN:
        m = ar.MODULES[name]
        root, objs = ar.scene_for("Parallax_" + m.name, [(m, ZERO)], set(), {}, m.pivot)
        ak.export_glb(os.path.join(folder, m.name + ".glb"), root, objs)
        meta = {"real": "Eidolon M-77 Parallax, built by tools/weapons/parallax/build_parallax.py", "forward": "-z",
                "origin": side(m.pivot), "nodes": [p.name for p in m.parts],
                "markers": {k: side(v) for k, v in m.meta.get("markers", {}).items()},
                "mounts": {k: side(v) for k, v in m.meta.get("mounts", {}).items()}}
        meta.update({k: m.meta[k] for k in ("integrated", "lens_radius") if k in m.meta})
        with open(os.path.join(folder, m.name + ".json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump(meta, f, indent=1)
            f.write("\n")


def render(label, names, folder):
    mods, hides, marks = ar.assemble(names)
    root, objs = ar.scene_for("Parallax_Root", mods, hides, marks, GRIP)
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
    mid = ak.to_blender((0, (TIP + BUTT) / 2, -0.02))
    size, z = (TIP - BUTT) * 1.08, Vector((0, 0, 1))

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
    shot("front", mid + Vector((0, -2, 0)), mid, z, 0.30)
    shot("back", mid + Vector((0, 2, 0)), mid, z, 0.30)
    shot("first_person", ak.to_blender((0.16, -0.30, 0.19)), ak.to_blender((0.03, 0.30, 0.02)), z, 0, 62)
    sight = marks["Sight"]
    shot("ads", ak.to_blender((0, sight.y - 0.07, sight.z)), ak.to_blender((0, 1, sight.z)), z, 0, 60)
    shot("three_quarter", ak.to_blender((-0.75, 0.85, 0.30)), mid, z, 0, 48)
    shot("three_quarter_rear", ak.to_blender((0.55, -0.85, 0.30)), mid, z, 0, 48)
    bpy.data.cameras.remove(cam.data)
    if label == "parallax":
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "parallax.blend"))
        ak.export_glb(os.path.join(HERE, "Parallax.glb"), root, objs)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    print("\n== M-77 Parallax quality check ==")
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
