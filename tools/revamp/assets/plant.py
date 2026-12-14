"""Process plant, air handling and electrical equipment."""
import math
from mathutils import Vector as V, Matrix, noise
from forge import geo, hardware as hw, parts as P, kit as K
from forge.registry import prop
from forge.surface import painted, bare, plastic, rubber, fabric, paper, concrete, ceramic, film

F, B, U, R_, L_ = (0, -1, 0), (0, 1, 0), (0, 0, 1), (1, 0, 0), (-1, 0, 0)


def ring(a, mat, c, axis, r0, r1, t, n=40, node="Body"):
    """A flat flange or retaining ring."""
    a.lathe(mat, [(r0, 0), (r1, 0), (r1, t), (r0, t), (r0, 0)], c, axis, n, node=node)


def bolts(a, c, axis, r, count, size=0.008, mat="steel", start=0.0, node="Body"):
    m = geo.aim(axis)
    for k in range(count):
        t = 2 * math.pi * k / count + start
        a.bolt(mat, V(c) + m @ V((r * math.cos(t), r * math.sin(t), 0)), axis, size, washer=False, node=node)


def fan_guard(a, mat, c, axis, r, rings=6, spokes=8, wire=0.0022, node="Body", dome=0.0):
    """Welded wire finger guard."""
    m, c = geo.aim(axis), V(c)
    for k in range(1, rings + 1):
        q = r * k / rings
        z = dome * (1 - (q / r) ** 2)
        a.tube(mat, [c + m @ V((q * math.cos(t), q * math.sin(t), z)) for t in [2 * math.pi * i / 40 for i in range(40)]], wire, 5, closed=True, texel=0.5, node=node)
    for k in range(spokes):
        t = 2 * math.pi * k / spokes
        pts = [c + m @ V((q * math.cos(t), q * math.sin(t), dome * (1 - (q / r) ** 2) + wire * 1.6)) for q in [r * i / 5 for i in range(6)]]
        a.tube(mat, pts, wire * 1.15, 5, texel=0.5, node=node)


def blades(a, mat, c, axis, r, hub, count=5, pitch=32, chord=0.5, node="Body", t=0.002):
    """Pressed axial-fan blades on a hub."""
    m, c = geo.aim(axis), V(c)
    for k in range(count):
        g = 2 * math.pi * k / count + 0.3
        rows = []
        for i in range(6):
            q = hub * 0.9 + (r - hub * 0.9) * i / 5
            p = math.radians(pitch * (1.25 - 0.55 * i / 5))
            w = r * chord * (0.62 + 0.45 * math.sin(math.pi * (0.2 + 0.65 * i / 5)))
            row = []
            for j in range(6):
                s = (j / 5 - 0.5)
                arc = s * w / q
                row.append(c + m @ V((q * math.cos(g + arc * math.cos(p)), q * math.sin(g + arc * math.cos(p)), -s * w * math.sin(p) + 0.06 * w * (1 - 4 * s * s))))
            rows.append(row)
        ob = geo.grid_skin(rows, False)
        geo.modify(ob, ("SOLIDIFY", {"thickness": t, "offset": 0}))
        a.add(geo.smooth(ob, 50), mat, node=node)
    a.lathe(mat, [(0, -0.030), (hub, -0.030), (hub, 0.020), (hub * 0.7, 0.034), (0, 0.036)], c, axis, 24, node=node)


# ---------------------------------------------------------------- conveying and storage

@prop("conveyor_section", density=300, views={"detail": dict(az=-30, el=14, fov=38, at=(0.6, -0.4, 0.75), dist=1.9)})
def conveyor_section(a):
    """Powered belt conveyor: channel side frames, slack belt over rollers, drive, e-stop post, stray carton."""
    a.mat("frame", painted("2f5069", wear=0.6, rust=0.5, rough=0.48, dirt=0.6))
    a.mat("belt", rubber("232323", 0.72, 0.7))
    a.mat("guard", painted("a67d1d", wear=0.6, rust=0.4, rough=0.5, dirt=0.5))
    X, yw, zt = 1.490, 0.385, 0.875
    for s in (-1, 1):
        y = s * yw
        o = [(0.0, -0.085), (0.034, -0.085), (0.034, -0.079), (0.006, -0.079), (0.006, 0.079), (0.034, 0.079), (0.034, 0.085), (0.0, 0.085)]
        a.add(geo.sweep([(-X, y, zt - 0.02), (X, y, zt - 0.02)], [(q * s * -1, z) for q, z in (o if s < 0 else o[::-1])] if s > 0 else o[::1], up=U), "frame", grain="x")
        for k in range(9):
            x = -1.36 + 0.34 * k
            a.lathe("zinc", [(0, 0), (0.016, 0), (0.016, 0.004), (0.009, 0.006), (0.009, 0.012), (0, 0.012)], (x, y - s * 0.0 + s * 0.0355, zt + 0.025), (0, s, 0), 14)
        a.slab("frame", -X, X, y + s * 0.030 - 0.006, y + s * 0.030 + 0.006, zt + 0.095, zt + 0.118, 0.003)
        for x in (-1.30, -0.45, 0.45, 1.30):
            a.bar("zinc", (x, y + s * 0.034, zt + 0.02), (x, y + s * 0.034, zt + 0.112), 0.030, 0.005, 0.001, up=(0, 1, 0))
    # Slack belt: the run sags slightly between rollers, then wraps the end drums.
    prof = []
    n = 72
    for k in range(n + 1):
        x = -1.43 + 2.86 * k / n
        prof.append((x, zt + 0.054 - 0.0045 * abs(math.sin((x + 1.36) / 0.34 * math.pi))))
    end = lambda s: [(s * 1.43 + s * 0.062 * math.sin(t), zt - 0.008 + 0.062 * math.cos(t)) for t in [math.pi * k / 10 for k in range(1, 10)]]
    low = [(1.43 - 2.86 * k / 24, zt - 0.070 - 0.030 * math.sin(math.pi * k / 24)) for k in range(25)]
    loop = prof + end(1) + low + end(-1)[::-1]
    rows = [[(x, y, z) for x, z in loop] for y in (-0.355, -0.30, -0.15, 0.0, 0.15, 0.30, 0.355)]
    ob = geo.grid_skin(rows, True, (False, False))
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.005, "offset": -1}))
    a.add(geo.smooth(ob, 40), "belt")
    for x in (-1.43, 1.43):
        a.rod("steel", (x, -0.395, zt - 0.008), (x, 0.395, zt - 0.008), 0.0555, 24)
        for s in (-1, 1):
            a.box("iron", (0.100, 0.028, 0.100), (x, s * 0.405, zt - 0.008), r=0.012, seg=2)
            a.lathe("iron", [(0, 0), (0.034, 0), (0.034, 0.010), (0.016, 0.014), (0, 0.014)], (x, s * 0.419, zt - 0.008), (0, s, 0), 18)
    for k in range(9):
        a.rod("zinc", (-1.36 + 0.34 * k, -0.375, zt + 0.018), (-1.36 + 0.34 * k, 0.375, zt + 0.018), 0.030, 16)
    for x in (-0.8, 0.0, 0.8):
        a.rod("zinc", (x, -0.375, zt - 0.135), (x, 0.375, zt - 0.135), 0.022, 14)
    # Legs with levelling feet and braces.
    for x in (-1.200, 1.200):
        for s in (-1, 1):
            a.slab("frame", x - 0.035, x + 0.035, s * yw - 0.030, s * yw + 0.030, 0.085, zt - 0.10, 0.004)
            a.rod("zinc", (x, s * yw, 0.02), (x, s * yw, 0.12), 0.011, 10)
            a.lathe("iron", [(0, 0), (0.050, 0), (0.050, 0.008), (0.018, 0.022), (0, 0.022)], (x, s * yw, 0), n=20)
            a.bolt("zinc", (x, s * yw, 0.070), U, 0.017, washer=False)
        a.bar("frame", (x, -yw, 0.26), (x, yw, 0.26), 0.040, 0.040, 0.004)
        a.bar("frame", (x + 0.028, -yw, 0.32), (x + 0.028, yw, 0.68), 0.005, 0.034, 0.001, up=(0, -0.3, 0.9))
    for s in (-1, 1):
        a.bar("frame", (-1.17, s * yw, 0.26), (1.17, s * yw, 0.26), 0.030, 0.040, 0.003)
    # Drive: gear motor under the discharge end, chain guard outside.
    P.motor(a, "frame", (0.66, -0.06, 0.590), (0, 1, 0), 0.080, 0.25, U, True, 18, base=0.095)
    a.slab("frame", 0.52, 0.80, -0.24, 0.14, 0.480, 0.492, 0.002)
    for q in (0.545, 0.775):
        a.bar("frame", (q, -0.2, 0.486), (q, -0.355, 0.800), 0.030, 0.010, 0.002)
    o = [(1.43 + 0.095 * math.cos(t), zt - 0.008 + 0.095 * math.sin(t)) for t in [-math.pi / 2 + math.pi * k / 12 for k in range(13)]] + [(0.66 + 0.080 * math.cos(t), 0.590 + 0.080 * math.sin(t)) for t in [math.pi * 0.62 + math.pi * k / 12 for k in range(12)]]
    P.prism(a, "guard", o[::-1], -0.480, -0.425, "y", r=0.006, seg=2)
    for x, z in ((1.46, zt - 0.02), (0.63, 0.585), (1.05, 0.765)):
        a.bolt("zinc", (x, -0.480, z), F, 0.009)
    a.rod("steel", (0.66, -0.43, 0.590), (0.66, -0.18, 0.590), 0.014, 12)
    a.sheet(120, 60, [["poly", [[30, 6], [56, 54], [4, 54]], "a67d1d", "1d1b18", 3], ["text", 88, 22, "CHAIN", 13, "1d1b18", "cond", "mm", 0], ["text", 88, 40, "DRIVE", 13, "1d1b18", "cond", "mm", 0]], (1.05, -0.4805, 0.700), (0.17, 0.085), part=False, mats=("guard",), wear=0.28)
    # Control post with e-stop leaning out towards the operator.
    a.tube("frame", geo.fillet([(-0.95, -0.40, 0.62), (-0.95, -0.555, 0.62), (-0.95, -0.555, 0.985)], 0.05, 5), 0.016, 12)
    a.box("guard", (0.085, 0.075, 0.130), (-0.95, -0.570, 1.035), r=0.008, seg=2)
    a.lathe("red", [(0, 0), (0.012, 0), (0.012, 0.010), (0.022, 0.012), (0.024, 0.020), (0.018, 0.027), (0, 0.029)], (-0.95, -0.589, 1.065), F, 22)
    a.lathe("green", [(0, 0), (0.011, 0), (0.011, 0.005), (0, 0.006)], (-0.95, -0.6075, 1.010), F, 14)
    hw.cable(a, "black", [(-0.95, -0.555, 0.63), (-0.94, -0.48, 0.56), (-0.80, -0.36, 0.48), (-0.1, -0.35, 0.40), (0.45, -0.22, 0.46), (0.58, -0.06, 0.68)], 0.008, 8, 8)
    P.carton(a, (0.34, 0.30, 0.200), (-0.72, -0.040, zt + 0.0545), 9, "HX-40")
    a.box("card", (0.18, 0.14, 0.09), (0.35, 0.12, zt + 0.099), (0, 0, -24), r=0.005, seg=1)


@prop("chemical_tank", density=280, views={"front": dict(az=-35, el=12), "detail": dict(az=-30, el=6, fov=40, at=(-0.2, -0.7, 1.1), dist=2.6), "back": dict(az=150, el=16)})
def chemical_tank(a):
    """Moulded dosing tank in a concrete bund: domed lid, level stripe, caged-off ladder, valve and hazard boards."""
    a.mat("shell", plastic("a5a592", 0.42, wear=0.4, dirt=0.65, texture=0.5, splash=0.2))
    a.mat("steelp", painted("a57c1d", wear=0.6, rust=0.6, rough=0.5, dirt=0.55))
    a.mat("redp", painted("84281b", wear=0.6, rust=0.5, rough=0.45, dirt=0.5))
    a.mat("bund", concrete("7f7c73", dirt=0.65, splash=0.3, damage=0.5))
    # Bund: four walls and a floor.
    o, t, h = 0.945, 0.110, 0.240
    a.slab("bund", -o, o, -o, o, 0.0, 0.050, 0.004)
    for s in (-1, 1):
        a.slab("bund", -o, o, s * (o - t / 2) - t / 2, s * (o - t / 2) + t / 2, 0.02, h, 0.012, 2)
        a.slab("bund", s * (o - t / 2) - t / 2, s * (o - t / 2) + t / 2, -o + t - 0.004, o - t + 0.004, 0.02, h - 0.0025, 0.012, 2)
    a.lathe("bund", [(0, 0.04), (0.735, 0.04), (0.735, 0.095), (0.725, 0.105), (0, 0.105)], (0, 0, 0), n=48)
    # Tank: ribbed cylinder, shoulder, dome, manway.
    r = 0.700
    prof = [(0, 0.106), (r - 0.03, 0.106), (r - 0.006, 0.116), (r, 0.145)]
    for k in range(6):
        z = 0.36 + 0.285 * k
        prof += [(r, z - 0.030), (r + 0.010, z - 0.018), (r + 0.010, z + 0.018), (r, z + 0.030)]
    prof += [(r, 1.940), (r - 0.010, 1.985), (r - 0.055, 2.045), (r - 0.20, 2.130), (0.32, 2.195), (0.262, 2.205), (0.262, 2.255), (0, 2.255)]
    a.lathe("shell", prof, (0, 0, 0), n=64, angle=40)
    a.lathe("charcoal", [(0, 2.252), (0.285, 2.252), (0.292, 2.260), (0.292, 2.292), (0.280, 2.304), (0.10, 2.316), (0, 2.316)], (0, 0, 0), n=44)
    for k in range(16):
        g = 2 * math.pi * k / 16
        a.box("charcoal", (0.018, 0.014, 0.034), (0.2945 * math.cos(g), 0.2945 * math.sin(g), 2.275), (0, 0, math.degrees(g)), r=0.004, seg=1)
    a.tube("shell", geo.fillet([(-0.38, 0.25, 2.10), (-0.38, 0.25, 2.425), (-0.50, 0.25, 2.425), (-0.50, 0.25, 2.340)], 0.05, 5), 0.0240, 14)
    ring(a, "charcoal", (-0.38, 0.25, 2.145), U, 0.02, 0.052, 0.016, 22)
    # Fill pipe down the side.
    a.tube("gray", geo.fillet([(0.42, 0.18, 2.10), (0.42, 0.18, 2.36), (0.60, 0.52, 2.36), (0.60, 0.52, 0.32), (0.60, 0.835, 0.32)], 0.07, 6), 0.030, 14)
    ring(a, "gray", (0.42, 0.18, 2.135), U, 0.028, 0.060, 0.018, 22)
    for z in (0.75, 1.35, 1.85):
        a.box("zinc", (0.05, 0.030, 0.030), (0.548, 0.475, z), (0, 0, 41), r=0.004)
    ring(a, "gray", (0.60, 0.800, 0.32), B, 0.028, 0.062, 0.018, 24)
    # Outlet valve at the front, over the bund.
    a.rod("gray", (0.36, -0.58, 0.300), (0.36, -0.86, 0.300), 0.032, 18)
    ring(a, "charcoal", (0.36, -0.612, 0.300), F, 0.030, 0.070, 0.018, 26)
    bolts(a, (0.36, -0.630, 0.300), F, 0.055, 6, 0.007)
    P.gate_valve(a, "redp", (0.36, -0.775, 0.300), F, U, 0.032, "redp")
    # Sight stripe and lettering.
    g = math.radians(-58)
    cx, cy = math.cos(g), math.sin(g)
    a.tube("clear", [(cx * (r + 0.040), cy * (r + 0.040), z) for z in (0.30, 1.0, 1.90)], 0.012, 10)
    for z in (0.30, 1.90):
        a.tube("gray", [(cx * (r - 0.01), cy * (r - 0.01), z), (cx * (r + 0.040), cy * (r + 0.040), z)], 0.014, 10)
        a.lathe("gray", [(0, -0.02), (0.020, -0.02), (0.020, 0.02), (0, 0.02)], (cx * (r + 0.040), cy * (r + 0.040), z), U, 14)
    a.add(geo.grid_skin([[(cx * (r + 0.0285) + 0.022 * q * -cy * 0 + (-cy) * 0.020 * q, cy * (r + 0.0285) + cx * 0.020 * q, z) for q in (-1, 1)] for z in (0.34, 1.86)], False), "white")
    for k in range(16):
        z = 0.40 + 0.09 * k
        a.box("void", (0.034 if k % 5 == 0 else 0.018, 0.001, 0.004), (cx * (r + 0.0292), cy * (r + 0.0292), z), (0, 0, math.degrees(g) + 90), r=0, seg=1, texel=0.6)
    # Ladder on the front left, standing off on brackets.
    lx, ly = -0.420, -0.800
    for s in (-1, 1):
        a.tube("steelp", geo.fillet([(lx + s * 0.205, ly, 0.240), (lx + s * 0.205, ly, 2.200), (lx + s * 0.205, ly + 0.10, 2.250), (lx + s * 0.205, ly + 0.30, 2.250)], 0.06, 5), 0.0165, 12)
        a.box("steel", (0.075, 0.075, 0.008), (lx + s * 0.205, ly - 0.02, 0.244), r=0.001)
        for z in (0.70, 1.75):
            yb = -math.sqrt(max(0.0, (r + 0.012) ** 2 - (lx + s * 0.205) ** 2))
            a.bar("steelp", (lx + s * 0.205, ly, z), (lx + s * 0.205, yb + 0.02, z), 0.030, 0.006, 0.001)
    for k in range(7):
        z = 0.46 + 0.270 * k
        a.rod("steelp", (lx - 0.205, ly, z), (lx + 0.205, ly, z), 0.0125, 10)
        for q in range(7):
            a.box("steelp", (0.006, 0.026, 0.004), (lx - 0.15 + 0.05 * q, ly, z + 0.0125), r=0.001, seg=1, texel=0.6)
    # Placards.
    a.add(geo.plate(geo.rrect(0.34, 0.44, 0.012), 0.004), "white", (0.16, -0.7155, 1.36), geo.aim(F))
    a.sheet(340, 440, [["box", 0, 0, 340, 440, "c4bfa9"], ["box", 0, 0, 340, 92, "a6251c"], ["text", 170, 46, "DANGER", 58, "ddd7c4", "slab", "mm", 2], ["text", 170, 135, "SODIUM", 40, "1f1d1a", "cond", "mm", 1], ["text", 170, 180, "HYPOCHLORITE", 40, "1f1d1a", "cond", "mm", 1], ["poly", [[170, 220], [254, 304], [170, 388], [86, 304]], "d8d1ba", "1f1d1a", 5], ["text", 170, 296, "8", 70, "1f1d1a", "slab", "mm", 0], ["text", 170, 412, "EYE PROTECTION REQUIRED", 20, "1f1d1a", "cond", "mm", 0.5]], (0.16, -0.7180, 1.36), (0.33, 0.43), wear=0.22)
    a.text("T-402", (0.0, 0.7105, 1.62), 0.17, "3b3d3a", "slab", B, mats=("shell",), wear=0.34, depth=0.03, wrap=r + 0.006)
    a.sheet(1900, 60, [["poly", [[k * 80, 0], [k * 80 + 40, 0], [k * 80 + 0, 60], [k * 80 - 40, 60]], "b08a22"] for k in range(25)], (0, -o, 0.205), (1.89, 0.060), part=False, mats=("bund",), wear=0.42, depth=0.015)


@prop("pressure_vessel", density=360, views={"detail": dict(az=-30, el=14, fov=38, at=(0.1, -0.3, 1.1), dist=1.9), "back": dict(az=150, el=14)})
def pressure_vessel(a):
    """Vertical receiver on three legs: dished heads, bolted manway, side nozzle, relief valve, gauge."""
    a.mat("shell", painted("5a6f5c", wear=0.6, rust=0.65, rough=0.48, dirt=0.6, splash=0.1))
    r = 0.370
    a.lathe("shell", [(0, 0.290), (0.12, 0.293), (0.24, 0.318), (0.325, 0.372), (0.360, 0.432), (r, 0.480), (r, 0.985), (r + 0.003, 0.990), (r + 0.003, 0.998), (r, 1.003), (r, 1.365), (0.360, 1.412), (0.325, 1.470), (0.24, 1.523), (0.12, 1.548), (0, 1.552)], (0, 0, 0), n=52, angle=50)
    for z in (0.480, 1.365):
        hw.weld_bead(a, "shell", [(r * math.cos(t), r * math.sin(t), z) for t in [2 * math.pi * k / 40 for k in range(41)]], 0.0042)
    for k in range(3):
        t = math.radians(90 + 120 * k)
        d = V((math.cos(t), math.sin(t), 0))
        q = Matrix.Rotation(t, 3, "Z")
        a.add(geo.rounded_box((0.075, 0.095, 0.62), 0.003, 1), "shell", d * 0.345 + V((0, 0, 0.318)), q)
        a.add(geo.rounded_box((0.055, 0.096, 0.60), 0.001, 1), "void", d * 0.325 + V((0, 0, 0.31)), q, texel=0.3) if k == 9 else None
        a.add(geo.rounded_box((0.15, 0.17, 0.012), 0.002, 1), "shell", d * 0.350 + V((0, 0, 0.006)), q)
        a.add(geo.rounded_box((0.012, 0.14, 0.18), 0.003, 1), "shell", d * 0.372 + V((0, 0, 0.60)), q)
        for s in (-1, 1):
            a.bolt("steel", d * 0.395 + q @ V((0, s * 0.060, 0.012)), U, 0.011)
    # Manway on the front with davit arm.
    mz = 0.966
    a.lathe("shell", [(0.185, 0.30), (0.185, 0.475), (0.215, 0.475), (0.215, 0.500), (0, 0.500)], (0, 0, mz), F, 40)
    a.lathe("shell", [(0, 0.5025), (0.215, 0.5025), (0.215, 0.530), (0.205, 0.536), (0, 0.536)], (0, 0, mz), F, 40)
    bolts(a, (0, -0.536, mz), F, 0.192, 16, 0.0105)
    P.d_pull(a, "shell", (0, -0.536, mz), 0.16, 0.040, 0.008)
    a.tube("shell", geo.fillet([(-0.235, -0.455, mz + 0.02), (-0.235, -0.455, mz + 0.275), (0.0, -0.520, mz + 0.275), (0.0, -0.520, mz + 0.216)], 0.05, 5), 0.0115, 12)
    for z in (0.05, 0.18):
        a.box("shell", (0.046, 0.055, 0.030), (-0.235, -0.430, mz + z), r=0.005)
    # Right-hand nozzle and gate valve.
    a.rod("shell", (0.30, 0, 0.720), (0.440, 0, 0.720), 0.040, 22)
    P.gate_valve(a, "iron", (0.505, 0, 0.720), R_, U, 0.028, "red")
    # Top: relief valve, gauge syphon, lifting lugs.
    a.lathe("shell", [(0.036, 0), (0.042, 0), (0.042, 0.050), (0.070, 0.052), (0.070, 0.068), (0, 0.068)], (0, 0, 1.535), n=26)
    bolts(a, (0, 0, 1.603), U, 0.057, 6, 0.006)
    a.lathe("brass", [(0, 0), (0.024, 0), (0.024, 0.030), (0.032, 0.034), (0.032, 0.085), (0.024, 0.092), (0.022, 0.140), (0.013, 0.146), (0.013, 0.170), (0, 0.172)], (0, 0, 1.602), n=22)
    a.lathe("brass", [(0, 0), (0.018, 0), (0.018, 0.045), (0.024, 0.046), (0.024, 0.060), (0.017, 0.060), (0.017, 0.030), (0, 0.030)], (0, 0, 1.655), R_, 18)
    a.add(geo.sweep([(0.012, 0, 1.755), (0.055, 0, 1.770), (0.075, 0, 1.735)], geo.rrect(0.012, 0.005, 0.0015), up=(0, 0, 1)), "steel")
    a.tube("copper", [(-0.20, -0.16, 1.505), (-0.20, -0.16, 1.560)] + [(-0.20 + 0.020 - 0.020 * math.cos(t), -0.16, 1.560 + 0.020 * math.sin(t) + 0.006 * t / 6.28) for t in [2 * math.pi * k / 14 for k in range(1, 14)]] + [(-0.20, -0.16, 1.600), (-0.20, -0.16, 1.625)], 0.0058, 10)
    K.dial(a, (-0.20, -0.172, 1.672), 0.048, 0, 25, "BAR", 0.03, 0.72, ring="chrome")
    for s in (-1, 1):
        a.add(geo.plate(geo.fillet([(-0.04, 0), (0.04, 0), (0.030, 0.075), (-0.030, 0.075)], 0.018, 4, True), 0.012, [geo.circle(0.014, 14, (0, 0.046))], 0.002), "shell", (s * 0.235, 0.12, 1.500), geo.aim(F))
    a.lathe("iron", [(0, 0), (0.022, 0), (0.022, 0.055), (0.030, 0.056), (0.030, 0.070), (0, 0.070)], (0, 0, 0.300), (0, 0, -1), 18)
    a.tag("ASME PRESSURE VESSEL", [["VOL", "420 L"], ["MAWP", "16 BAR"], ["MDMT", "-29 C"], ["S/N", "HX 5521"]], (0.275, -0.2520, 1.220), 0.13, (0.74, -0.67, 0))
    a.warn("HIGH PRESSURE", ["DEPRESSURISE BEFORE", "OPENING MANWAY"], (-0.262, -0.2660, 0.640), 0.15, (-0.70, -0.71, 0))
    a.text("V-118", (0, 0.370, 1.19), 0.12, "c9c5b4", "slab", B, mats=("shell",), wear=0.34, depth=0.02, wrap=r)


@prop("valve_assembly", density=420, views={"detail": dict(az=-30, el=16, fov=36, at=(0, -0.1, 0.65), dist=1.7)})
def valve_assembly(a):
    """Line gate valve in a flanged spool: bolted bonnet, yoke, rising stem, big handwheel, two supports."""
    a.mat("pipe", painted("51606a", wear=0.6, rust=0.75, rough=0.5, dirt=0.6))
    a.mat("body", painted("2d4f6c", wear=0.6, rust=0.55, rough=0.46, dirt=0.6, texture=1.0))
    a.mat("wheel", painted("8a2a1d", wear=0.7, rust=0.45, rough=0.45, dirt=0.5))
    zc, r = 0.340, 0.112
    for s in (-1, 1):
        a.lathe("pipe", [(r - 0.010, 0.180), (r, 0.180), (r, 0.965), (r - 0.010, 0.965)], (0, 0, zc), (s, 0, 0), 40)
        for x, t in ((0.212, 0.024), (0.9615, 0.0240)):
            a.lathe("pipe", [(r - 0.010, x), (0.178, x), (0.180, x + 0.002), (0.180, x + t - 0.002), (0.178, x + t), (r - 0.010, x + t), (r - 0.010, x)] if x > 0.5 else [(r - 0.004, x - 0.002), (0.178, x), (0.180, x + 0.002), (0.180, x + t - 0.002), (0.178, x + t), (r + 0.022, x + t), (r + 0.001, x + t + 0.035)], (0, 0, zc), (s, 0, 0), 44)
        # Mating flange of the valve and its studs.
        a.lathe("body", [(0.09, 0.183), (0.178, 0.183), (0.180, 0.185), (0.180, 0.2075), (0.178, 0.2090), (0.09, 0.2090)], (0, 0, zc), (s, 0, 0), 44)
        for k in range(8):
            g = 2 * math.pi * (k + 0.5) / 8
            y, z = 0.150 * math.cos(g), zc + 0.150 * math.sin(g)
            a.bolt("steel", (s * 0.2360, y, z), (s, 0, 0), 0.0135, washer=False)
            a.bolt("steel", (s * 0.183, y, z), (-s, 0, 0), 0.0135, washer=False)
            a.cyl("void", 0.0125, 0.001, (s * 0.9858, y, z), (s, 0, 0), 12, bevel=0, texel=0.5)
        a.cyl("void", r - 0.012, 0.002, (s * 0.80, 0, zc), (s, 0, 0), 24, bevel=0, texel=0.2)
        # Pipe stands.
        x = s * 0.640
        a.slab("pipe", x - 0.070, x + 0.070, -0.170, 0.170, 0.0, 0.012, 0.002)
        a.slab("pipe", x - 0.006, x + 0.006, -0.060, 0.060, 0.010, 0.225, 0.001)
        a.slab("pipe", x - 0.050, x + 0.050, -0.006, 0.006, 0.010, 0.222, 0.001)
        saddle = [(x, (r + 0.005) * math.sin(q), zc - (r + 0.005) * math.cos(q)) for q in [math.radians(-62 + 124 * k / 14) for k in range(15)]]
        a.add(geo.sweep(saddle, geo.rrect(0.090, 0.010, 0.002)), "pipe")
        strap = [(x, (r + 0.004) * math.cos(q), zc + (r + 0.004) * math.sin(q)) for q in [math.radians(-12 + 204 * k / 18) for k in range(19)]]
        a.add(geo.sweep(strap, geo.rrect(0.040, 0.005, 0.001)), "steel")
        for q in (-1, 1):
            a.bolt("steel", (x, q * 0.140, 0.012), U, 0.012)
    # Valve body: bulged oval casting, bonnet neck, bolted bonnet, yoke, stem, wheel.
    a.lathe("body", [(0.09, -0.185), (r + 0.004, -0.185), (r + 0.008, -0.140), (0.135, -0.090), (0.146, -0.045), (0.148, 0), (0.146, 0.045), (0.135, 0.090), (r + 0.008, 0.140), (r + 0.004, 0.185), (0.09, 0.185)], (0, 0, zc), R_, 44, 50)
    K.tub(a, "body", [(0.215, 0.165, 0.06, zc + 0.05), (0.205, 0.155, 0.060, zc + 0.170), (0.200, 0.150, 0.06, zc + 0.205)], n=7, caps=(False, False))
    for z0, z1, w, d in ((0.545, 0.565, 0.285, 0.232), (0.568, 0.590, 0.285, 0.232)):
        K.tub(a, "body", [(w - 0.004, d - 0.004, 0.050, z0), (w, d, 0.052, z0 + 0.002), (w, d, 0.052, z1 - 0.002), (w - 0.004, d - 0.004, 0.050, z1)], n=6)
    for x, y in ((-0.118, 0), (0.118, 0), (-0.092, -0.092), (0.092, -0.092), (-0.092, 0.092), (0.092, 0.092), (0, -0.096), (0, 0.096)):
        a.bolt("steel", (x, y, 0.590), U, 0.0115)
        a.bolt("steel", (x, y, 0.545), (0, 0, -1), 0.0115, washer=False)
    K.tub(a, "body", [(0.175, 0.130, 0.05, 0.588), (0.130, 0.105, 0.045, 0.640), (0.098, 0.090, 0.040, 0.690)], n=6, caps=(False, True))
    a.lathe("steel", [(0, 0), (0.038, 0), (0.038, 0.014), (0.024, 0.020), (0.024, 0.032), (0, 0.032)], (0, 0, 0.690), n=22)
    for s in (-1, 1):
        a.add(geo.sweep(geo.spline([(s * 0.052, 0, 0.675), (s * 0.072, 0, 0.740), (s * 0.072, 0, 0.840), (s * 0.034, 0, 0.895)], 5), geo.rrect(0.040, 0.016, 0.005, 2), up=(s, 0, 0.3)), "body")
        a.bolt("steel", (0, s * 0.032, 0.704), U, 0.007)
    a.lathe("body", [(0, 0), (0.044, 0), (0.044, 0.032), (0.034, 0.040), (0, 0.040)], (0, 0, 0.884), n=24)
    a.rod("chrome", (0, 0, 0.700), (0, 0, 1.055), 0.0155, 18)
    for k in range(34):
        a.lathe("steel", [(0.0154, 0), (0.0170, 0.0015), (0.0154, 0.003)], (0, 0, 0.726 + 0.0045 * k), n=14, texel=0.5)
    P.handwheel(a, "wheel", (0, 0, 0.925), U, 0.172, 0.040, 6)
    a.text("CALDER  PN16  DN200", (0, -0.1480, zc - 0.005), 0.024, "c3c3b6", "cond", mats=("body",), wear=0.3, depth=0.03)
    a.add(geo.plate(geo.circle(0.030, 20), 0.0015, [geo.circle(0.003, 8, (0, 0.023))]), "brass", (0.055, -0.1215, 0.600), geo.aim((0.1, -1, 0.1)))
    a.text("XV-07", (0.055, -0.1226, 0.600), 0.013, "2a2418", "cond", (0.1, -1, 0.1), mats=("brass",), wear=0.1, depth=0.004)
    a.text("FIREWATER >", (-0.42, -r, zc + 0.01), 0.055, "c9c5b4", "cond", mats=("pipe",), wear=0.34, depth=0.012)


@prop("water_pump", density=480, limit=1024, views={"detail": dict(az=-30, el=16, fov=36, at=(0.2, -0.1, 0.45), dist=1.4), "back": dict(az=150, el=18)})
def water_pump(a):
    """End-suction centrifugal pump: volute, coupling guard and motor on a channel skid with a gauged riser."""
    a.mat("pump", painted("2d4f6c", wear=0.6, rust=0.55, rough=0.46, dirt=0.65, texture=1.0))
    a.mat("skid", painted("4a4d4b", wear=0.6, rust=0.65, rough=0.52, dirt=0.65))
    a.mat("guard", painted("a67d1d", wear=0.6, rust=0.4, rough=0.5, dirt=0.5))
    for s in (-1, 1):
        y = s * 0.185
        a.slab("skid", -0.645, 0.645, y - 0.030, y + 0.030, 0.0, 0.008, 0.001)
        a.slab("skid", -0.645, 0.645, y - 0.030, y + 0.030, 0.082, 0.090, 0.001)
        a.slab("skid", -0.645, 0.645, y + s * 0.022 - 0.004, y + s * 0.022 + 0.004, 0.0, 0.09, 0.001)
        for x in (-0.55, 0.55):
            a.bolt("steel", (x, y - s * 0.010, 0.008), U, 0.012)
    for x in (-0.60, -0.05, 0.38, 0.60):
        a.slab("skid", x - 0.030, x + 0.030, -0.175, 0.175, 0.078, 0.088, 0.001)
    zc = 0.285
    P.motor(a, "pump", (-0.385, 0, zc), (-1, 0, 0), 0.142, 0.44, U, True, 26, base=0.193)
    # Coupling under an expanded-metal guard.
    a.rod("steel", (-0.17, 0, zc), (0.12, 0, zc), 0.020, 16)
    for x in (-0.098, -0.052):
        a.lathe("iron", [(0, -0.018), (0.048, -0.018), (0.052, -0.014), (0.052, 0.014), (0.048, 0.018), (0, 0.018)], (x, 0, zc), R_, 24)
    arch = [(0.075 * math.cos(t), zc + 0.075 * math.sin(t)) for t in [math.pi * k / 12 for k in range(13)]]
    prof = [(0.079, 0.10)] + arch + [(-0.079, 0.10)]
    ob = geo.grid_skin([[(x, y, z) for y, z in prof] for x in (-0.135, -0.015)], False)
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.002, "offset": 0}))
    a.add(geo.smooth(ob, 35), "guard")
    for k in range(5):
        for s in (-1, 1):
            a.add(geo.plate(geo.rrect(0.012, 0.055, 0.006), 0.0006), "void", (-0.115 + 0.020 * k, s * 0.0805, 0.235), geo.aim((0, s, 0)), texel=0.5)
    # Bearing pedestal and volute.
    a.lathe("pump", [(0, -0.01), (0.058, -0.01), (0.064, 0.0), (0.064, 0.085), (0.050, 0.100), (0.050, 0.145), (0.110, 0.185)], (-0.005, 0, zc), R_, 30)
    a.slab("pump", 0.010, 0.060, -0.070, 0.070, 0.088, 0.110, 0.004)
    a.slab("pump", 0.026, 0.046, -0.045, 0.045, 0.10, 0.240, 0.006)
    vx = 0.270
    rings = []
    for k in range(37):
        t = 2 * math.pi * k / 36 + math.pi / 2
        q = k / 36
        R0, rr = 0.098 + 0.040 * q, 0.034 + 0.026 * q
        ring_ = []
        for j in range(14):
            g = 2 * math.pi * j / 14
            d = R0 + rr * math.cos(g)
            ring_.append((vx + rr * 1.05 * math.sin(g), d * math.cos(t), zc + d * math.sin(t)))
        rings.append(ring_)
    a.add(geo.smooth(geo.grid_skin(rings, True, (True, True)), 60), "pump")
    a.lathe("pump", [(0, -0.066), (0.112, -0.066), (0.118, -0.058), (0.118, 0.044), (0.090, 0.060), (0, 0.060)], (vx, 0, zc), R_, 36)
    bolts(a, (vx - 0.066, 0, zc), L_, 0.100, 8, 0.008)
    for s in (-1, 1):
        a.slab("pump", vx - 0.045, vx + 0.045, s * 0.085 - 0.030, s * 0.085 + 0.030, 0.088, 0.110, 0.004)
        a.slab("pump", vx - 0.008, vx + 0.008, s * 0.075 - 0.020, s * 0.075 + 0.020, 0.105, 0.185, 0.003)
    # Suction flange with a blanked stub, discharge riser with check valve and gauge.
    a.lathe("pump", [(0.052, 0.055), (0.058, 0.055), (0.058, 0.130), (0.094, 0.132), (0.094, 0.150), (0.052, 0.150)], (vx, 0, zc), R_, 30)
    a.lathe("pump", [(0.050, 0.1525), (0.094, 0.1525), (0.094, 0.170), (0.060, 0.172), (0.058, 0.240), (0.050, 0.240), (0.050, 0.1525)], (vx, 0, zc), R_, 30)
    bolts(a, (vx + 0.1725, 0, zc), R_, 0.078, 6, 0.0085)
    a.lathe("rubber", [(0.058, 0.236), (0.066, 0.238), (0.066, 0.372), (0.052, 0.374), (0.052, 0.26)], (vx, 0, zc), R_, 28)
    a.lathe("steel", [(0.0665, 0), (0.069, 0.001), (0.069, 0.012), (0.0665, 0.013)], (vx + 0.252, 0, zc), R_, 28)
    ry = -0.120
    a.lathe("pump", [(0.040, 0), (0.046, 0.02), (0.046, 0.085), (0.080, 0.087), (0.080, 0.103), (0.040, 0.103)], (vx + 0.010, ry, zc + 0.010), U, 28)
    a.add(geo.smooth(geo.grid_skin([[(vx + 0.010 + 0.050 * math.cos(g), ry + 0.02 + 0.05 * math.sin(g), zc - 0.05) for g in [2 * math.pi * k / 18 for k in range(18)]], [(vx + 0.010 + 0.046 * math.cos(g), ry + 0.046 * math.sin(g), zc + 0.035) for g in [2 * math.pi * k / 18 for k in range(18)]]], True, (False, False)), 60), "pump")
    z0 = zc + 0.1155
    a.lathe("skid", [(0.040, 0), (0.080, 0), (0.080, 0.016), (0.052, 0.018), (0.066, 0.050), (0.070, 0.085), (0.060, 0.125), (0.046, 0.140), (0.046, 0.165), (0.080, 0.167), (0.080, 0.183), (0.040, 0.183)], (vx + 0.010, ry, z0), U, 30)
    a.lathe("pump", [(0.036, 0.1855), (0.080, 0.1855), (0.080, 0.2015), (0.048, 0.2035), (0.048, 0.385), (0.036, 0.385)], (vx + 0.010, ry, z0), U, 28)
    for z, d in ((zc + 0.097, (0, 0, -1)), (z0 + 0.016, U), (z0 + 0.167, (0, 0, -1)), (z0 + 0.2015, U)):
        bolts(a, (vx + 0.010, ry, z), d, 0.066, 6, 0.007)
    a.text(">", (vx + 0.010, ry - 0.0695, z0 + 0.085), 0.034, "c9c5b4", "slab", up=(-1, 0, 0), mats=("skid",), wear=0.2, depth=0.02)
    a.rod("brass", (vx + 0.010, ry - 0.040, z0 + 0.270), (vx + 0.010, ry - 0.085, z0 + 0.270), 0.0085, 12)
    K.dial(a, (vx + 0.010, ry - 0.108, z0 + 0.318), 0.040, 0, 10, "BAR", 0.0, ring="chrome")
    a.lathe("brass", [(0, 0), (0.010, 0), (0.010, 0.022), (0, 0.022)], (vx + 0.010, ry - 0.085, z0 + 0.262), U, 12)
    a.tag("HOLT PUMPS", [["MODEL", "ES 80-200"], ["FLOW", "60 M3/H"], ["HEAD", "32 M"]], (vx + 0.0, -0.1545, zc - 0.06), 0.0001 + 0.075) if False else a.tag("HOLT PUMPS", [["MODEL", "ES 80-200"], ["FLOW", "60 M3/H"], ["HEAD", "32 M"]], (-0.385, -0.1500, zc + 0.02), 0.095)
    a.warn("AUTO START", ["ISOLATE AT PANEL", "BEFORE SERVICE"], (-0.075, -0.0820, 0.165), 0.085)
    hw.cable(a, "black", [(-0.40, -0.070, zc + 0.175), (-0.40, -0.16, zc + 0.16), (-0.42, -0.215, 0.18), (-0.50, -0.235, 0.030), (-0.63, -0.245, 0.014)], 0.0095, 9, 8)


@prop("water_filtration", density=330, views={"detail": dict(az=-30, el=10, fov=38, at=(0.1, -0.2, 1.0), dist=2.0), "back": dict(az=150, el=14)})
def water_filtration(a):
    """Skid-mounted treatment set: two media vessels, cartridge housings, pump, pipework and control panel."""
    a.mat("frame", painted("a9aaa1", wear=0.5, rust=0.5, rough=0.42, dirt=0.55))
    a.mat("wrap", plastic("2b5069", 0.42, wear=0.45, dirt=0.5, texture=0.6))
    a.mat("pvc", plastic("7c8284", 0.40, wear=0.4, dirt=0.5, texture=0.3))
    a.mat("bowl", plastic("27507a", 0.22, wear=0.4, dirt=0.4, texture=0.1))
    X, Y = 0.780, 0.330
    for x in (-X, X):
        for y in (-Y, Y):
            a.slab("frame", x - 0.020, x + 0.020, y - 0.020, y + 0.020, 0.055, 1.800 if y > 0 else 0.34, 0.003)
            a.lathe("black", [(0, 0), (0.028, 0), (0.028, 0.010), (0.012, 0.018), (0, 0.018)], (x, y, 0.040), n=16)
        for z in (0.11, 0.32):
            a.bar("frame", (x, -Y, z), (x, Y, z), 0.036, 0.036, 0.003)
    for y in (-Y, Y):
        for z in ((0.11, 0.32) if y < 0 else (0.11, 0.32, 1.78)):
            a.bar("frame", (-X, y, z), (X, y, z), 0.036, 0.036, 0.003)
    a.slab("stainless", -X, X, -Y, Y, 0.128, 0.133, 0.001)
    # Media vessels.
    for k, x in enumerate((-0.560, -0.180)):
        r, z0, z1 = 0.162, 0.135, 1.400
        a.lathe("black", [(0, 0), (r + 0.012, 0), (r + 0.012, 0.060), (r - 0.01, 0.075), (0, 0.075)], (x, 0.050, z0), n=34)
        prof = [(0, z0 + 0.03), (r * 0.80, z0 + 0.04), (r, z0 + 0.12)] + [(r, z1 - 0.20), (r * 0.985, z1 - 0.15), (r * 0.90, z1 - 0.09), (r * 0.70, z1 - 0.035), (r * 0.42, z1 - 0.006), (r * 0.36, z1), (0, z1)]
        a.lathe("wrap", prof, (x, 0.050, 0), n=40, angle=50)
        a.lathe("black", [(0, 0), (0.068, 0), (0.072, 0.006), (0.072, 0.028), (0.062, 0.034), (0, 0.034)], (x, 0.050, z1 - 0.006), n=28)
        K.tub(a, "charcoal", [(0.130, 0.170, 0.02, z1 + 0.026), (0.150, 0.190, 0.025, z1 + 0.040), (0.150, 0.190, 0.025, z1 + 0.180), (0.130, 0.160, 0.02, z1 + 0.200)], at=(x, 0.030, 0))
        a.sheet(70, 40, [["box", 0, 0, 70, 40, "101713"], ["text", 35, 20, ("12:04", "-- --")[k], 18, "31553c", "mono", "mm", 0]], (x, -0.0657, z1 + 0.135), (0.085, 0.048))
        for q in range(3):
            a.lathe("gray", [(0, 0), (0.008, 0), (0.008, 0.003), (0, 0.004)], (x - 0.030 + 0.030 * q, -0.065, z1 + 0.075), F, 12)
        a.text(("SAND", "CARBON")[k], (x, 0.050 - r, 0.98), 0.052, "c5c8c0", "cond", mats=("wrap",), wear=0.28, depth=0.02, wrap=r)
        a.sheet(100, 140, [["box", 0, 0, 100, 140, "c4c1ae"], ["rows", 8, 20, 84, 8, 14, "55544c", 0.8], ["scrawl", 10, 20, 70, 6, 14, "26324e", 3 + k]], (x, 0.050 - r - 0.0004, 0.70), (0.100, 0.140), part=False, mats=("wrap",), wear=0.2, depth=0.02, wrap=r)
    # Header pipework: PVC with fittings, unions and lever valves.
    zi, zo = 1.505, 1.595
    yv = 0.135
    def pipe(pts, r=0.0205):
        a.tube("pvc", geo.fillet(pts, 0.035, 5), r, 14)
        for p in pts[1:-1]:
            a.add(geo.smooth(geo.bm_sphere(r * 1.42), 60) if hasattr(geo, "bm_sphere") else geo.lathe([(0, -r * 1.42)] + [(r * 1.42 * math.cos(t), r * 1.42 * math.sin(t)) for t in [math.radians(-75 + 15 * i) for i in range(11)]] + [(0, r * 1.42)], 14, (False, False), 60), "pvc", p)
    for k, x in enumerate((-0.560, -0.180)):
        pipe([(x - 0.045, 0.115, zi), (x - 0.045, 0.235, zi)])
        pipe([(x + 0.045, 0.115, zo - 0.04), (x + 0.045, 0.275, zo - 0.04)])
    pipe([(-0.720, 0.235, zi), (0.470, 0.235, zi)])
    pipe([(-0.135, 0.275, zo - 0.04), (0.120, 0.275, zo - 0.04), (0.120, 0.275, 1.315), (0.120, 0.060, 1.315), (0.150, 0.060, 1.315)])
    pipe([(0.470, 0.235, zi), (0.470, 0.235, 0.36), (0.470, 0.060, 0.36)])
    for x in (-0.36, 0.28):
        a.lathe("pvc", [(0.02, -0.030), (0.034, -0.030), (0.036, -0.026), (0.036, 0.026), (0.034, 0.030), (0.02, 0.030)], (x, 0.235, zi), R_, 18)
        a.lathe("red", [(0, 0), (0.012, 0), (0.012, 0.024), (0, 0.024)], (x, 0.235, zi + 0.034), U, 12)
        a.box("red", (0.085, 0.018, 0.008), (x + 0.018, 0.235, zi + 0.060), r=0.003)
    # Cartridge housings on a bracket.
    a.slab("frame", 0.130, 0.640, 0.085, 0.100, 1.255, 1.375, 0.003)
    for x in (0.16, 0.61):
        a.slab("frame", x - 0.018, x + 0.018, 0.095, 0.320, 1.29, 1.33, 0.002)
    for k in range(3):
        x = 0.205 + 0.155 * k
        a.lathe("black", [(0, 0.075), (0.050, 0.075), (0.064, 0.065), (0.068, 0.0), (0.068, -0.028), (0, -0.028)], (x, 0.010, 1.310), n=28)
        for q in range(12):
            t = 2 * math.pi * q / 12
            a.box("black", (0.010, 0.006, 0.026), (x + 0.0685 * math.cos(t), 0.010 + 0.0685 * math.sin(t), 1.297), (0, 0, math.degrees(t)), r=0.002, seg=1)
        a.lathe("bowl", [(0.062, 0), (0.062, -0.030), (0.058, -0.320), (0.052, -0.345), (0.020, -0.355), (0, -0.356)], (x, 0.010, 1.284), n=28, angle=45)
        a.lathe("red", [(0, 0), (0.009, 0), (0.009, 0.008), (0, 0.010)], (x, 0.010, 1.385), n=12)
        if k < 2:
            a.rod("pvc", (x + 0.064, 0.010, 1.310), (x + 0.091, 0.010, 1.310), 0.019, 12)
        K.dial(a, (x, -0.030, 1.418), 0.026, 0, 10, "BAR", 0.0)
        a.rod("brass", (x, -0.022, 1.375), (x, -0.022, 1.396), 0.006, 10)
        a.text(("20 um", "5 um", "1 um")[k], (x, 0.010 - 0.0595, 1.12), 0.020, "c9ccc6", "cond", mats=("bowl",), wear=0.2, depth=0.012)
    # UV lamp tube, pump and brine tub at the base.
    a.lathe("stainless", [(0, 0), (0.044, 0), (0.044, 0.010), (0.036, 0.014), (0.036, 0.520), (0.044, 0.524), (0.044, 0.534), (0, 0.534)], (0.110, 0.010, 0.800), R_, 26)
    for x in (0.18, 0.56):
        a.add(geo.sweep([(x, 0.010 + 0.0385 * math.cos(t), 0.800 + 0.0385 * math.sin(t)) for t in [2 * math.pi * k / 20 for k in range(20)]], geo.rrect(0.020, 0.003, 0.001), True), "zinc")
        a.bar("frame", (x, 0.045, 0.800), (x, 0.310, 0.800), 0.020, 0.020, 0.002)
    P.motor(a, "wrap", (0.30, 0.050, 0.245), R_, 0.070, 0.230, U, True, 16, base=0.110)
    a.lathe("iron", [(0, 0), (0.064, 0), (0.078, 0.010), (0.078, 0.060), (0.060, 0.076), (0.030, 0.080), (0.030, 0.105), (0, 0.105)], (0.430, 0.050, 0.245), R_, 28)
    K.tub(a, "pvc", [(0.215, 0.215, 0.05, 0.135), (0.225, 0.225, 0.055, 0.145), (0.240, 0.240, 0.060, 0.500), (0.262, 0.262, 0.065, 0.505), (0.262, 0.262, 0.065, 0.535), (0.20, 0.20, 0.05, 0.548)], at=(0.630, -0.140, 0), n=6)
    a.text("SALT", (0.630, -0.2555, 0.33), 0.060, "34393a", "cond", mats=("pvc",), wear=0.3, depth=0.02)
    # Panel on the rear posts.
    a.slab("frame", 0.480, 0.785, 0.170, 0.308, 0.880, 1.230, 0.005, 2) if False else None
    a.slab("gray", 0.610, 0.800 - 0.004, -0.02, 0.16, 0.900, 1.180, 0.008, 2)
    a.add(geo.plate(geo.rrect(0.165, 0.255, 0.006), 0.004, r=0.001), "gray", (0.703, -0.022, 1.040), geo.aim(F))
    a.sheet(100, 40, [["box", 0, 0, 100, 40, "101713"], ["text", 50, 20, "OFFLINE", 18, "6a2b20", "mono", "mm", 0]], (0.703, -0.0245, 1.110), (0.12, 0.048))
    for k, m in enumerate(("green", "orange", "red")):
        a.lathe(m, [(0, 0), (0.010, 0), (0.010, 0.006), (0, 0.009)], (0.660 + 0.042 * k, -0.024, 1.045), F, 14)
    P.dial_knob(a, "black", (0.703, -0.024, 0.965), 0.022, 0.018, turn=-45)
    a.bar("frame", (0.703, 0.16, 1.04), (0.703, 0.318, 1.04), 0.040, 0.040, 0.003)
    a.text("POTABLE WATER UNIT 2", (0.0, -0.3485, 0.320), 0.026, "3d4a52", "cond", mats=("frame",), wear=0.28, depth=0.006)
    hw.cable(a, "black", [(0.66, 0.10, 0.90), (0.62, 0.16, 0.70), (0.52, 0.14, 0.42), (0.34, 0.06, 0.345)], 0.007, 8, 8)


# ---------------------------------------------------------------- air

@prop("industrial_fan", density=320, views={"detail": dict(az=-30, el=6, fov=38, at=(-0.2, -0.2, 0.9), dist=1.9), "back": dict(az=150, el=12)})
def industrial_fan(a):
    """Drum fan on a wheeled cradle: spun shroud, pressed blades, wire guards, belt-side motor."""
    a.mat("shroud", painted("a67d1d", wear=0.6, rust=0.45, rough=0.45, dirt=0.6))
    a.mat("blade", bare("8d9090", 0.40, rust=0.15, dirt=0.6, brushed=0.4))
    cy, zc, r = 0.000, 0.820, 0.600
    tilt = -0.06
    ax = V((0, -math.cos(tilt), math.sin(-tilt))).normalized()
    a.lathe("shroud", [(r - 0.006, -0.150), (r + 0.010, -0.150), (r + 0.012, -0.140), (r, -0.128), (r, -0.055), (r + 0.008, -0.048), (r + 0.008, 0.048), (r, 0.055), (r, 0.128), (r + 0.012, 0.140), (r + 0.010, 0.150), (r - 0.006, 0.150), (r - 0.006, -0.150)], (0, cy, zc), ax, 64, 40)
    fan_guard(a, "zinc", V((0, cy, zc)) + ax * 0.147, ax, r - 0.008, 9, 12, 0.0024, dome=0.0)
    fan_guard(a, "zinc", V((0, cy, zc)) - ax * 0.147, -ax, r - 0.008, 7, 8, 0.0024)
    blades(a, "blade", V((0, cy, zc)) + ax * 0.02, ax, r - 0.030, 0.095, 6, 30, 0.56)
    a.lathe("shroud", [(0, 0), (0.085, 0), (0.085, 0.006), (0, 0.010)], V((0, cy, zc)) + ax * 0.1495, ax, 26)
    a.text("HOLT AIR", V((0, cy, zc)) + ax * 0.1600, 0.022, "1d1b18", "slab", tuple(ax), mats=("shroud",), wear=0.2, depth=0.01)
    # Struts and motor behind the blades.
    for g in (0.0, math.pi / 2):
        m = geo.aim(ax)
        d = m @ V((math.cos(g), math.sin(g), 0))
        a.bar("shroud", V((0, cy, zc)) - ax * 0.105 - d * (r - 0.004), V((0, cy, zc)) - ax * 0.105 + d * (r - 0.004), 0.034, 0.006, 0.001, up=tuple(ax))
    P.motor(a, "charcoal", V((0, cy, zc)) - ax * 0.215, tuple(ax), 0.095, 0.200, U, False, 18)
    # Cradle: side uprights with pivots and locking knobs, base tubes, wheels at the rear.
    for s in (-1, 1):
        x = s * 0.650
        a.tube("shroud", geo.fillet([(x, -0.470, 0.048), (x, -0.06, 0.880), (x, 0.06, 0.880), (x, 0.400, 0.110)], 0.06, 5), 0.0190, 14)
        a.bar("shroud", (x, -0.36, 0.270), (x, 0.315, 0.300), 0.026, 0.026, 0.003)
        a.lathe("steel", [(0, 0), (0.030, 0), (0.030, 0.016), (0, 0.018)], (x - s * 0.030, 0, 0.872), (-s, 0, 0), 18)
        a.rod("steel", (s * (r + 0.004), 0, zc + 0.012), (x + s * 0.02, 0, 0.872), 0.011, 12)
        P.knob(a, "black", (x + s * 0.018, 0, 0.872), 0.026, 0.054, (s, 0, 0))
        P.tyre(a, (s * 0.690, 0.365, 0.095), (s, 0, 0), 0.095, 0.045, 0.62, hub="gray", style="slick", n=28, nuts=0, dish=0.25)
        a.lathe("rubber", [(0, 0), (0.026, 0), (0.028, 0.004), (0.026, 0.048), (0.020, 0.050)], (x, -0.4650, 0.0), (0, 0, 1), 16)
    a.rod("steel", (-0.67, 0.365, 0.095), (0.67, 0.365, 0.095), 0.010, 12)
    for y, z in ((-0.445, 0.098), (0.335, 0.235)):
        a.rod("shroud", (-0.650, y, z), (0.650, y, z), 0.0170, 14)
    a.box("black", (0.11, 0.06, 0.13), (0.40, 0.272, 0.27), r=0.008)
    P.dial_knob(a, "red", (0.40, 0.302, 0.285), 0.022, 0.016, B, turn=30)
    hw.cable(a, "black", [(0.36, 0.26, 0.30), (0.20, 0.24, 0.36), (0.05, 0.24, 0.50), (0.02, 0.215, 0.70)], 0.0065, 8, 8)
    a.tube("black", hw.coil((-0.46, 0.335, 0.17), 0.085, 4, 0.006, 1, 20, 0.08, 4), 0.0055, 8)
    a.warn("ROTATING BLADES", ["DISCONNECT BEFORE", "REMOVING GUARD"], (0.40, 0.2415, 0.278), 0.095, F)


@prop("ventilation_duct", density=380, views={"front": dict(az=-35, el=20), "detail": dict(az=-40, el=16, fov=38, at=(-0.7, -0.1, 0.35), dist=1.7)})
def ventilation_duct(a):
    """Length of fallen galvanised duct: cross-broken panels, slip flanges, torn lagging, branch collar."""
    a.mat("galv", bare("8e9291", 0.42, rust=0.35, dirt=0.65, brushed=0.1, splash=0.05))
    a.mat("foil", bare("a5a7a4", 0.30, rust=0.0, dirt=0.5, brushed=0.0), 0.002)
    a.mat("wool", fabric("8b7a45", weave=0.007, wear=0.4, dirt=0.6, stain=0.4, fuzz=1.0), 0.003)
    Y, Z0, Z1 = 0.292, 0.030, 0.435
    zc, hz = (Z0 + Z1) / 2, (Z1 - Z0) / 2
    for x0, x1, s in ((-0.985, -0.015, 1), (0.015, 0.985, 2)):
        cx, L = (x0 + x1) / 2, x1 - x0
        for n, w in (((0, -1, 0), Z1 - Z0), ((0, 1, 0), Z1 - Z0), (U, 2 * Y), ((0, 0, -1), 2 * Y)):
            v = V(n)
            c = V((cx, v.y * Y, zc + v.z * hz))
            side = V((0, 0, 1)) if abs(v.y) > 0.5 else V((0, 1, 0))
            rows = []
            for i in range(13):
                row = []
                for k in range(9):
                    p, q = -1 + i / 6, -1 + k / 4
                    cross = 0.011 * (1 - max(abs(p), abs(q)))      # cross-break crown
                    dent = -0.020 * math.exp(-((p - 0.35 * s + 0.6) ** 2 + (q + 0.2) ** 2) * 9) * (1 if v.y < 0 else 0)
                    row.append(c + V((p * L / 2, 0, 0)) + side * (q * w / 2) + v * (cross + dent))
                rows.append(row)
            ob = geo.grid_skin(rows, False)
            if sum(f.normal.dot(v) for f in ob.data.polygons) < 0:
                ob.data.flip_normals()
            geo.modify(ob, ("SOLIDIFY", {"thickness": 0.0016, "offset": -1}))
            a.add(geo.smooth(ob, 16), "galv")
        # Seam along the top edges.
        for q in (-1, 1):
            a.bar("galv", (x0, q * (Y - 0.004), Z1 + 0.004), (x1, q * (Y - 0.004), Z1 + 0.004), 0.010, 0.008, 0.001)
    # Slip flanges with corner bolts at the joints.
    for x, w in ((-0.995, 0.024), (-0.0135, 0.020), (0.0135, 0.020), (0.995, 0.024)):
        a.add(geo.sweep([(x, -Y - 0.014, Z0 - 0.014), (x, Y + 0.014, Z0 - 0.014), (x, Y + 0.014, Z1 + 0.014), (x, -Y - 0.014, Z1 + 0.014)], geo.rrect(0.030, w, 0.002), True, up=R_), "galv")
        for y in (-1, 1):
            for z in (Z0 - 0.012, Z1 + 0.012):
                s = math.copysign(1, x) if abs(x) > 0.5 else 0
                if s:
                    a.bolt("zinc", (x + s * 0.012, y * (Y + 0.012), z), (s, 0, 0), 0.007)
    for k, (y, n) in enumerate(((-Y - 0.030, F), (Y + 0.030, B))):
        for x in (-0.55, 0.05, 0.60):
            a.box("galv", (0.030, 0.006, 0.045), (x + 0.02 * k, y * 0.975, Z1 + 0.010), r=0.001)
    a.slab("void", -0.60, 0.60, -0.20, 0.20, 0.10, 0.105, 0, texel=0.2)
    # Branch collar on top with a damper lever and torn flexible connector.
    bx = 0.46
    a.lathe("galv", [(0.150, 0), (0.172, 0.001), (0.172, 0.004), (0.152, 0.006), (0.150, 0.085), (0.154, 0.090), (0.150, 0.095), (0.150, 0.150), (0.147, 0.150), (0.147, 0)], (bx, 0, Z1 + 0.010), n=40)
    for k in range(8):
        t = 2 * math.pi * k / 8
        a.bolt("zinc", (bx + 0.162 * math.cos(t), 0.162 * math.sin(t), Z1 + 0.014), U, 0.0045, "pan", False)
    rings = []
    for i in range(9):
        z = Z1 + 0.112 + 0.0100 * i
        rr = 0.1535 + (0.008 if i % 2 else 0.0) + 0.010 * (i / 8)
        rings.append([(bx + rr * math.cos(t), rr * math.sin(t), min(0.628, z + (0.018 * noise.noise(V((math.cos(t) * 4, math.sin(t) * 4, 1))) if i > 5 else 0))) for t in [2 * math.pi * k / 40 for k in range(40)]])
    ob = geo.grid_skin(rings, True, (False, False))
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.0012, "offset": 0}))
    a.add(geo.smooth(ob, 50), "foil")
    a.add(geo.sweep([(bx + 0.158 * math.cos(t), 0.158 * math.sin(t), Z1 + 0.108) for t in [2 * math.pi * k / 40 for k in range(40)]], geo.rrect(0.012, 0.0015, 0.0005), True, up=None), "zinc")
    a.rod("steel", (bx - 0.175, 0, Z1 + 0.055), (bx - 0.145, 0, Z1 + 0.055), 0.006, 10)
    a.add(geo.rounded_box((0.004, 0.090, 0.016), 0.0015, 1), "steel", (bx - 0.174, 0.030, Z1 + 0.062), (18, 0, 0))
    # Torn lagging on the far section: quilted blanket under foil facing.
    rows = []
    for i in range(23):
        x = -0.90 + 0.62 * i / 22
        row = []
        fray = 0.05 * noise.noise(V((x * 9, 0, 2)))
        stops = [(-Y - 0.017, 0.15 + fray), (-Y - 0.020, 0.30), (-Y - 0.018, Z1 - 0.02), (-Y + 0.01, Z1 + 0.022), (-Y + 0.15, Z1 + 0.028), (0.0, Z1 + 0.032), (0.15, Z1 + 0.028), (0.23 + fray, Z1 + 0.026)]
        for y, z in geo.spline(stops, 3):
            b = 0.006 * noise.noise(V((x * 8, y * 8, z * 8)))
            row.append((x, y + (b if z < Z1 else 0), z + (b if z > Z1 else 0)))
        rows.append(row)
    ob = geo.grid_skin(rows, False)
    if sum(f.normal.z for f in ob.data.polygons) < 0:
        ob.data.flip_normals()
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.012, "offset": 1}))
    a.add(geo.smooth(ob, 60), "foil")
    for k in range(14):
        x = -0.88 + 0.045 * k
        a.add(geo.Soft((0.055, 0.030, 0.026), 0.011, lump=0.018, seed=k).mesh((5, 4, 3)), "wool", (x, 0.238 + 0.012 * math.sin(k * 2), Z1 + 0.028), (0, 0, k * 40), texel=0.7)
        if k % 2:
            a.add(geo.Soft((0.050, 0.022, 0.030), 0.010, lump=0.016, seed=k + 20).mesh((5, 3, 4)), "wool", (x, -Y - 0.018, 0.145 + 0.02 * math.sin(k)), (0, k * 30, 0), texel=0.7)
    a.text("SUPPLY 4 >", (0.45, -Y - 0.006, zc + 0.02), 0.070, "33363a", "cond", mats=("galv",), wear=0.36, depth=0.03)
    # Broken hanger straps.
    for x in (-0.30, 0.82):
        a.add(geo.sweep(geo.spline([(x, -Y - 0.012, Z1 - 0.10), (x, -Y - 0.015, Z1 + 0.02), (x + 0.02, -Y + 0.02, Z1 + 0.060), (x + 0.05, -Y + 0.06, Z1 + 0.085)], 5), geo.rrect(0.025, 0.002, 0.0006), up=(0, -1, 0.4)), "zinc")


@prop("hvac", density=260, views={"front": dict(az=-35, el=18), "detail": dict(az=-32, el=14, fov=40, at=(0.4, -0.7, 1.1), dist=2.4), "back": dict(az=150, el=24)})
def hvac(a):
    """Packaged rooftop unit: panelled casing on a curb, two condenser fans, coil face, economiser hood."""
    a.mat("case", painted("8b8d84", wear=0.5, rust=0.65, rough=0.5, dirt=0.7, splash=0.15))
    a.mat("base", painted("3f4240", wear=0.6, rust=0.6, rough=0.55, dirt=0.7))
    a.mat("coil", bare("6e7270", 0.45, rust=0.0, dirt=0.75, brushed=0.8))
    X, Y = 1.285, 0.745
    z0, z1 = 0.130, 1.440
    for s in (-1, 1):
        a.slab("base", -1.300, 1.300, s * 0.765 - 0.030, s * 0.765 + 0.030, 0.0, 0.130, 0.004)
        a.slab("base", s * 1.270 - 0.030, s * 1.270 + 0.030, -0.735, 0.735, 0.0, 0.130, 0.004)
        for x in (-0.75, 0.75):
            a.add(geo.plate(geo.rrect(0.22, 0.060, 0.012), 0.001), "void", (x, s * 0.7955, 0.062), geo.aim((0, s, 0)), texel=0.4)
    a.slab("base", -1.25, 1.25, -0.73, 0.73, 0.118, 0.131, 0.001)
    # Corner posts and the framed panels between them.
    for x in (-X, 0.115, X):
        for y in (-Y, Y):
            a.slab("case", x - 0.028, x + 0.028, y - 0.028, y + 0.028, z0, z1, 0.004)
    a.slab("case", -X - 0.015, X + 0.015, -0.800, 0.800, z1, z1 + 0.030, 0.006, 2)
    a.slab("void", -X + 0.02, X - 0.02, -Y + 0.04, Y - 0.04, z0 + 0.01, z1 - 0.004, 0, texel=0.15)
    def panel(x0, x1, za, zb, s, handle=True):
        y = s * (Y + 0.014)
        a.add(geo.plate(geo.rrect(x1 - x0, zb - za, 0.008), 0.022, r=0.005, seg=2), "case", ((x0 + x1) / 2, y, (za + zb) / 2), geo.aim((0, s, 0)))
        for x in (x0 + 0.030, x1 - 0.030):
            for z in (za + 0.035, (za + zb) / 2, zb - 0.035):
                a.bolt("zinc", (x, y + s * 0.011, z), (0, s, 0), 0.0075)
        if handle:
            a.add(geo.plate(geo.rrect(0.115, 0.070, 0.010), 0.008, [geo.rrect(0.085, 0.040, 0.008)], 0.002), "black", ((x0 + x1) / 2, y + s * 0.013, za + 0.32), geo.aim((0, s, 0)))
            a.box("black", (0.080, 0.006, 0.014), ((x0 + x1) / 2, y + s * 0.013, za + 0.334), r=0.002)
    # Left half: supply section with two access panels; the filter door hangs open a little by its vents.
    for s in (-1, 1):
        panel(-1.250, -0.590, z0 + 0.008, z1 - 0.010, s)
        panel(-0.582, 0.080, z0 + 0.008, 0.770, s, False)
        panel(-0.582, 0.080, 0.778, z1 - 0.010, s)
        for r in range(3):
            for k in range(3):
                hw.louvre(a, "case", (-0.42 + 0.17 * k, s * (Y + 0.0255), 0.34 + 0.085 * r), 0.145, 0.045, 0.018, (0, s, 0))
    # Right half: condenser coil behind wire mesh.
    for s in (-1, 1):
        y = s * (Y - 0.012)
        a.slab("coil", 0.145, 1.255, y - 0.020, y + 0.020, z0 + 0.03, z1 - 0.03, 0.001)
        for k in range(30):
            z = z0 + 0.055 + 0.0415 * k
            a.slab("void", 0.146, 1.254, y + s * 0.0202 - 0.0002, y + s * 0.0202 + 0.0006, z, z + 0.004, 0, texel=0.5)
        for k in range(13):
            a.rod("base", (0.185 + 0.0860 * k, s * (Y + 0.016), z0 + 0.012), (0.185 + 0.0860 * k, s * (Y + 0.016), z1 - 0.010), 0.0022, 5, texel=0.5)
        for k in range(9):
            a.rod("base", (0.145, s * (Y + 0.0205), 0.22 + 0.145 * k), (1.255, s * (Y + 0.0205), 0.22 + 0.145 * k), 0.0028, 5, texel=0.5)
    y = X - 0.012
    a.slab("coil", y - 0.02, y + 0.02, -0.70, 0.70, z0 + 0.03, z1 - 0.03, 0.001)
    for k in range(17):
        a.rod("base", (X + 0.016, -0.69 + 0.0865 * k, z0 + 0.012), (X + 0.016, -0.69 + 0.0865 * k, z1 - 0.010), 0.0022, 5, texel=0.5)
    for k in range(9):
        a.rod("base", (X + 0.0115, -0.70, 0.22 + 0.145 * k), (X + 0.0115, 0.70, 0.22 + 0.145 * k), 0.0028, 5, texel=0.5)
    # Roof: two condenser fans in orifice rings.
    for k, x in enumerate((0.440, 0.960)):
        c = V((x, 0.0, z1 + 0.030))
        a.lathe("case", [(0.235, 0), (0.262, 0.0), (0.262, 0.030), (0.252, 0.060), (0.240, 0.120), (0.232, 0.122), (0.228, 0.060), (0.232, 0)], c, n=48)
        a.cyl("void", 0.232, 0.002, c + V((0, 0, 0.002)), n=36, bevel=0, texel=0.2)
        blades(a, "base", c + V((0, 0, 0.060)), U, 0.215, 0.050, 4, 28, 0.62)
        fan_guard(a, "base", c + V((0, 0, 0.118)), U, 0.236, 7, 8, 0.0024, dome=0.045)
    # Economiser hood on the left end, with bird mesh underneath; supply collar on the roof.
    hood = [(-X - 0.0, 1.330), (-X - 0.015, 1.330), (-X - 0.015, 0.700)]
    a.slab("case", -X - 0.008, -X + 0.006, -0.700, 0.700, z0 + 0.01, z1 - 0.006, 0.002)
    for k in range(6):
        hw.slats(a, "case", (-X - 0.006, 0.0, 0.50 + 0.14 * k), 1.10, 0.10, 2, 0.05, 0.002, 40, L_)
    a.slab("case", -1.020, -0.420, -0.320, 0.320, z1 + 0.028, z1 + 0.130, 0.004)
    a.slab("case", -1.050, -0.390, -0.350, 0.350, z1 + 0.128, z1 + 0.142, 0.002)
    a.add(geo.Soft((0.62, 0.66, 0.065), 0.028, (0.004, 0.004, 0.014), lump=0.010, seed=3, gather=0.006).mesh((14, 14, 3)), "charcoal", (-0.72, 0.0, z1 + 0.172))
    # Disconnect, conduit, refrigerant lines, nameplate.
    a.slab("gray", 0.040, 0.190, -0.806, -0.772, 0.620, 0.860, 0.004) if False else None
    a.slab("gray", -0.510, -0.370, -0.8055, -0.770, 0.880, 1.100, 0.004)
    a.box("red", (0.018, 0.020, 0.075), (-0.440, -0.8055, 1.015), (0, 25, 0), r=0.004)
    a.tag("HOLT CLIMATE", [["MODEL", "RTU-120"], ["COOLING", "35 KW"], ["REFRIG", "R410A"], ["S/N", "HC 88213"]], (-0.10, -0.7705, 1.200), 0.15)
    a.warn("HIGH VOLTAGE", ["DISCONNECT BEFORE", "REMOVING PANEL"], (-0.92, -0.7705, 1.180), 0.16)
    a.text("AHU-3", (-0.92, -0.7710, 0.900), 0.13, "4b4f4c", "slab", mats=("case",), wear=0.34)
    a.text("AHU-3", (-0.92, 0.7710, 0.900), 0.13, "4b4f4c", "slab", B, mats=("case",), wear=0.34)
    P.conduit(a, [(-0.440, -0.7885, 0.885), (-0.440, -0.7885, 0.15)], 0.0125, "zinc")


@prop("exterior_air_conditioner", limit=1024, density=520, views={"detail": dict(az=-30, el=12, fov=36, at=(0, -0.15, 0.45), dist=1.5), "back": dict(az=150, el=16)})
def exterior_air_conditioner(a):
    """Split-system outdoor unit: pressed case, finger-guard grille, fan, service cover, insulated lines."""
    a.mat("case", painted("aaa795", wear=0.45, rust=0.6, rough=0.44, dirt=0.65, splash=0.15))
    a.mat("coil", bare("6e7270", 0.45, rust=0.0, dirt=0.75, brushed=0.8))
    a.mat("lag", rubber("2a2a29", 0.8, 0.6))
    x0, x1, yf, yb, z0, z1 = -0.470, 0.470, -0.180, 0.180, 0.070, 0.770
    r, cx, cz = 0.268, -0.130, 0.420
    front = geo.rrect(x1 - x0, z1 - z0, 0.020, 4)
    a.add(geo.plate(front, 0.0016, [geo.circle(r, 52, (cx, cz - (z0 + z1) / 2))], 0.0004), "case", (0, yf + 0.001, (z0 + z1) / 2), geo.aim(F))
    a.lathe("case", [(r - 0.001, 0.0), (r + 0.016, 0.002), (r + 0.004, 0.014), (r - 0.010, 0.010), (r - 0.018, -0.030), (r - 0.018, -0.120), (r - 0.0195, -0.120), (r - 0.0195, -0.028)], (cx, yf, cz), F, 52, 45)
    for x, s in ((x0, 1), (x1, -1)):
        a.slab("case", min(x, x + s * 0.0016), max(x, x + s * 0.0016), yf + 0.002, yb, z0 + 0.004, z1 - 0.002, 0)
    K.tub(a, "case", [(x1 - x0 - 0.01, yb - yf - 0.01, 0.016, z1 - 0.014), (x1 - x0 + 0.018, yb - yf + 0.018, 0.022, z1 - 0.012), (x1 - x0 + 0.018, yb - yf + 0.018, 0.022, z1 + 0.012), (x1 - x0 + 0.002, yb - yf + 0.002, 0.020, z1 + 0.022), (x1 - x0 - 0.08, yb - yf - 0.08, 0.02, z1 + 0.025)], n=5)
    a.slab("case", x0, x1, yf, yb, z0 - 0.006, z0 + 0.006, 0.002)
    # Coil at the back and left end.
    a.slab("coil", x0 + 0.006, x1 - 0.12, yb - 0.030, yb - 0.004, z0 + 0.01, z1 - 0.014, 0.001)
    for k in range(22):
        z = z0 + 0.030 + 0.0305 * k
        a.slab("void", x0 + 0.008, x1 - 0.122, yb - 0.0044, yb - 0.0030, z, z + 0.004, 0, texel=0.5)
    for k in range(12):
        a.rod("case", (x0 + 0.03 + 0.070 * k, yb + 0.003, z0 + 0.01), (x0 + 0.03 + 0.070 * k, yb + 0.003, z1 - 0.02), 0.0020, 5, texel=0.5)
    for k in range(6):
        a.rod("case", (x0 + 0.01, yb + 0.0065, z0 + 0.06 + 0.115 * k), (x1 - 0.12, yb + 0.0065, z0 + 0.06 + 0.115 * k), 0.0020, 5, texel=0.5)
    a.slab("case", x1 - 0.125, x1, yb - 0.004, yb, z0, z1, 0.001)
    a.slab("void", x0 + 0.004, x1 - 0.004, 0.00, 0.004, z0 + 0.01, z1 - 0.01, 0, texel=0.2)
    blades(a, "charcoal", (cx, -0.085, cz), F, r - 0.032, 0.058, 3, 30, 0.95, t=0.004)
    fan_guard(a, "black", (cx, yf - 0.012, cz), F, r - 0.004, 9, 8, 0.0022, dome=0.018)
    a.lathe("case", [(0, 0), (0.042, 0), (0.042, 0.004), (0, 0.007)], (cx, yf - 0.034, cz), F, 24)
    # Right-hand service panel, badge, valves, lines and feet.
    a.add(geo.plate(geo.rrect(0.205, 0.640, 0.010), 0.006, r=0.002), "case", (0.350, yf - 0.002, 0.420), geo.aim(F))
    for x in (0.262, 0.438):
        for z in (0.120, 0.720):
            a.bolt("zinc", (x, yf - 0.005, z), F, 0.0048, "pan", False)
    for k in range(4):
        hw.louvre(a, "case", (0.350, yf - 0.005, 0.20 + 0.042 * k), 0.145, 0.026, 0.011)
    a.text("HOLT CLIMATE", (0.350, yf - 0.0055, 0.680), 0.018, "39597a", "slab", mats=("case",), wear=0.24)
    a.tag("SPLIT SYSTEM", [["MODEL", "SC-50"], ["SUPPLY", "230V"], ["REFRIG", "R32"]], (x1 + 0.0004, -0.04, 0.60), 0.085, R_)
    a.add(geo.rounded_box((0.052, 0.120, 0.180), 0.010, 2), "case", (x1 + 0.024, 0.085, 0.300))
    for k, (z, rr) in enumerate(((0.250, 0.011), (0.175, 0.016))):
        a.lathe("brass", [(0, 0), (rr * 1.5, 0), (rr * 1.5, 0.018), (rr, 0.020), (rr, 0.040), (0, 0.040)], (x1, 0.070 - 0.05 * k, z), R_, 14)
        a.lathe("brass", [(0, 0), (rr * 0.9, 0), (rr * 0.9, 0.022), (0, 0.024)], (x1 + 0.022, 0.070 - 0.05 * k, z), F, 12)
        a.tube("lag" if k else "copper", geo.spline([(x1 + 0.036, 0.070 - 0.05 * k, z), (x1 + 0.075, 0.075 - 0.04 * k, z - 0.010), (x1 + 0.092, 0.110 - 0.02 * k, z - 0.07), (x1 + 0.085, 0.165, 0.060 + 0.02 * k), (x1 + 0.060, 0.205, 0.030)], 6), rr if k else 0.0065, 10)
    hw.cable(a, "black", [(x1 + 0.030, 0.120, 0.215), (x1 + 0.060, 0.135, 0.12), (x1 + 0.066, 0.170, 0.05), (x1 + 0.050, 0.215, 0.020)], 0.0065, 8, 7)
    for x in (-0.320, 0.320):
        a.slab("zinc", x - 0.026, x + 0.026, -0.222, 0.222, 0.034, 0.066, 0.003)
        for y in (-0.190, 0.190):
            a.lathe("rubber", [(0, 0), (0.030, 0), (0.030, 0.010), (0.022, 0.016), (0.022, 0.026), (0.030, 0.034), (0, 0.034)], (x, y, 0), n=18)
            a.bolt("zinc", (x, y, 0.066), U, 0.008)


# ---------------------------------------------------------------- electrical

@prop("battery_bank", density=400, views={"detail": dict(az=-30, el=14, fov=36, at=(-0.2, -0.2, 1.0), dist=1.7)})
def battery_bank(a):
    """Standby battery rack: two stepped tiers of vented cells, copper links, monitor box, spill tray."""
    a.mat("rack", painted("5a6163", wear=0.6, rust=0.5, rough=0.5, dirt=0.55))
    a.mat("cell", plastic("9b9d92", 0.36, wear=0.4, dirt=0.5, texture=0.3))
    a.mat("lidp", plastic("33383b", 0.42, wear=0.4, dirt=0.55))
    X, Y = 0.625, 0.225
    for x in (-X + 0.02, 0.0, X - 0.02):
        for y in (-Y + 0.02, Y - 0.02):
            a.slab("rack", x - 0.020, x + 0.020, y - 0.020, y + 0.020, 0, 0.810 if y < 0 else 1.480, 0.002)
            a.slab("rack", x - 0.038, x + 0.038, y - 0.035, y + 0.035, 0, 0.008, 0.001)
        for z in (0.100, 0.790):
            a.bar("rack", (x, -Y + 0.02, z), (x, Y - 0.02, z), 0.030, 0.036, 0.002)
    a.bar("rack", (-X + 0.02, 0.213, 0.14), (0.0, 0.213, 0.76), 0.005, 0.030, 0.001, up=(0.6, 0, 0.6))
    a.bar("rack", (X - 0.02, 0.213, 0.14), (0.0, 0.213, 0.76), 0.005, 0.030, 0.001, up=(0.6, 0, 0.6))
    for z in (0.125, 0.815):
        for y in (-0.150, 0.150):
            a.slab("rack", -X, X, y - 0.026, y + 0.026, z - 0.010, z + 0.008, 0.002)
        a.slab("rack", -X, X, -Y - 0.004, -Y + 0.002, z - 0.015, z + 0.075, 0.001)
    a.slab("rack", -X, X, Y - 0.024, Y - 0.018, 1.36, 1.48, 0.001)
    # Cells.
    n, w = 6, 0.196
    for t, z0 in enumerate((0.134, 0.824)):
        for k in range(n):
            x = -0.515 + 0.206 * k
            h = 0.440
            K.tub(a, "cell", [(w - 0.006, 0.372, 0.010, z0), (w, 0.378, 0.012, z0 + 0.006), (w, 0.378, 0.012, z0 + h)], at=(x, 0, 0), n=3, caps=(True, False))
            K.tub(a, "lidp", [(w + 0.004, 0.382, 0.013, z0 + h), (w + 0.004, 0.382, 0.013, z0 + h + 0.028), (w - 0.016, 0.362, 0.010, z0 + h + 0.036)], at=(x, 0, 0), n=3)
            for q in (-1, 1):
                a.slab("cell", x + q * 0.045 - 0.006, x + q * 0.045 + 0.006, -0.1915, -0.187, z0 + 0.03, z0 + h - 0.06, 0.002)
                a.lathe("red" if q * (-1) ** k > 0 else "blue", [(0, 0), (0.019, 0), (0.019, 0.006), (0, 0.006)], (x + q * 0.058, 0.0, z0 + h + 0.034), n=18)
                a.lathe("brass", [(0, 0), (0.012, 0), (0.012, 0.020), (0, 0.020)], (x + q * 0.058, 0.0, z0 + h + 0.036), n=14)
            for q in (-0.10, 0.10):
                a.lathe("yellow", [(0, 0), (0.016, 0), (0.016, 0.014), (0.010, 0.020), (0, 0.020)], (x, q, z0 + h + 0.035), n=14)
            if k < n - 1:
                a.slab("copper", x + 0.044, x + 0.162, -0.013, 0.013, z0 + h + 0.0555, z0 + h + 0.0595, 0.001)
            for q in (-1, 1):
                a.bolt("steel", (x + q * 0.058, 0.0, z0 + h + 0.0595), U, 0.0075)
            if k % 3 == 0:
                a.sheet(60, 80, [["box", 0, 0, 60, 80, "c2bea9"], ["text", 30, 12, str(t * 6 + k + 1), 16, "26262a", "slab", "mm", 0], ["rows", 6, 28, 48, 5, 9, "66645a", 0.6], ["scrawl", 8, 27, 40, 4, 9, "27324c", k + t]], (x, -0.1920, z0 + 0.30), (0.060, 0.080))
            else:
                a.text(str(t * 6 + k + 1), (x, -0.1895, z0 + 0.33), 0.034, "3a3d3c", "slab", mats=("cell",), wear=0.28, depth=0.006)
        a.text("2V 1000AH VRLA", (0.0, -0.2295, z0 + 0.030), 0.024, "c5c6bc", "cond", mats=("rack",), wear=0.3, depth=0.006)
    # Inter-tier cables, monitor and isolator at the top.
    for y, m, x0 in ((-0.02, "red", -0.573), (0.02, "black", 0.573)):
        z = 0.824 + 0.440 + 0.056
        hw.cable(a, m, [(x0, 0.0, z), (x0 * 1.04, 0.03, z + 0.06), (x0 * 1.0, 0.13, z + 0.10), (x0 * 0.80, 0.175, 1.50), (math.copysign(0.10, x0), 0.180, 1.55)], 0.0115, 10, 7)
    hw.cable(a, "black", [(0.573, 0.0, 0.632), (0.612, -0.01, 0.70), (0.618, 0.10, 0.90), (0.610, 0.13, 1.20), (0.573, 0.02, 1.318)], 0.0115, 10, 7)
    a.slab("gray", -0.200, 0.200, 0.130, 0.225, 1.440, 1.668, 0.006, 2)
    a.add(geo.plate(geo.rrect(0.370, 0.200, 0.005), 0.004, r=0.001), "gray", (0, 0.1285, 1.554), geo.aim(F))
    P.screen(a, (-0.085, 0.126, 1.590), 0.150, 0.080, depth=0.006, bezel=0.008)
    K.dial(a, (0.060, 0.126, 1.585), 0.032, 0, 60, "V DC", 0.12)
    for k, m in enumerate(("green", "orange", "red")):
        a.lathe(m, [(0, 0), (0.0075, 0), (0.0075, 0.005), (0, 0.007)], (0.135, 0.1262, 1.620 - 0.032 * k), F, 12)
    a.box("red", (0.030, 0.026, 0.070), (-0.085, 0.118, 1.500), r=0.005)
    a.warn("BATTERY ACID", ["NO NAKED FLAME", "EXPLOSIVE GAS"], (0.065, 0.1262, 1.500), 0.11)


@prop("control_console", density=360, views={"open": dict(az=-30, el=16), "detail": dict(az=-25, el=22, fov=38, at=(-0.1, -0.1, 1.15), dist=1.8), "back": dict(az=150, el=14)})
def control_console(a):
    """Plant control desk: raked panel of gauges and breakers, switch deck, log sheets, cabinet of relays."""
    a.mat("case", painted("66727a", wear=0.55, rust=0.45, rough=0.48, dirt=0.55, splash=0.08))
    a.mat("panel", painted("9c9d90", wear=0.45, rust=0.3, rough=0.45, dirt=0.5))
    X = 0.750
    # Cabinet with two doors.
    P.carcass(a, "case", -X, X, -0.370, 0.400, 0.060, 0.800, 0.002, 0.030, inner="case")
    a.slab("black", -X + 0.03, X - 0.03, -0.330, 0.380, 0.0, 0.061, 0.002)
    for n, x0, x1, side in (("DoorL", -X + 0.006, -0.002, "L"), ("DoorR", 0.002, X - 0.006, "R")):
        P.door(a, n, "case", x0, x1, 0.070, 0.790, -0.390, 0.020, side, 2, hh=0.08)
        hw.paddle(a, "black", "void", "steel", ((x1 - 0.085) if side == "L" else (x0 + 0.085), -0.390, 0.56), 0.085, 0.11, node=n)
        for k in range(4):
            hw.louvre(a, "case", ((x0 + x1) / 2, -0.3905, 0.16 + 0.040 * k), 0.30, 0.026, 0.011, node=n)
    for k in range(3):
        z = 0.20 + 0.185 * k
        a.slab("zinc", -0.68, 0.68, 0.10, 0.104, z, z + 0.035, 0.0005)
        x = -0.64
        i = k
        while x < 0.62:
            w = (0.036, 0.052, 0.080, 0.036)[i % 4]
            a.box(("charcoal", "gray", "ivory", "black")[i % 4], (w - 0.004, 0.070, 0.085), (x + w / 2, 0.066, z + 0.018), r=0.003, seg=1)
            x += w + (0.03 if i % 5 == 4 else 0.002)
            i += 1
    for k in range(5):
        hw.cable(a, ("red", "blue", "black", "yellow", "gray")[k], [(-0.5 + 0.22 * k, 0.03, 0.26), (-0.48 + 0.22 * k, -0.03, 0.32), (-0.40 + 0.20 * k, -0.02, 0.36), (-0.36 + 0.20 * k, 0.03, 0.40)], 0.004, 6, 6)
    # Sloping deck and raked instrument panel: one folded side profile.
    side = [(-0.430, 0.800), (0.400, 0.800), (0.400, 1.700), (0.330, 1.745), (0.180, 1.745), (0.020, 1.010), (-0.430, 0.880)]
    for s in (-1, 1):
        P.prism(a, "case", side, s * X - 0.012 * (s > 0) - 0.0, s * X + 0.012 * (s < 0), r=0.003)
        a.slab("case", s * (X + 0.008) - 0.006, s * (X + 0.008) + 0.006, -0.448, 0.30, 0.795, 0.815, 0.003)
    def board(p0, p1, mat, t=0.006):
        p0, p1 = V((0, *p0)), V((0, *p1))
        d = (p1 - p0)
        n = V((0, -d.z, d.y)).normalized()
        if n.y > 0 and n.z < 0:
            n = -n
        c = (p0 + p1) / 2
        a.add(geo.plate(geo.rrect(2 * X - 0.026, d.length, 0.003), t, r=0.001), mat, c - n * t / 2, geo.aim(n, d))
        return (lambda x, y, z, c=c, n=n, u=d.normalized(): c + V((x, 0, 0)) + u * y + n * z), n, d.normalized()
    f1, n1, u1 = board((-0.428, 0.885), (0.022, 1.015), "panel")
    f2, n2, u2 = board((0.022, 1.015), (0.180, 1.742), "panel")
    a.slab("case", -X + 0.012, X - 0.012, 0.178, 0.402, 1.735, 1.750, 0.003)
    a.slab("case", -X + 0.012, X - 0.012, 0.392, 0.402, 0.80, 1.74, 0.001)
    a.slab("case", -X, X, -0.452, -0.425, 0.800, 0.892, 0.008, 3)
    P.vents(a, "case", (0, 0.402, 1.45), 1.0, 8, 0.020, 0.007, B, cols=3)
    R1, R2 = geo.aim(n1, u1), geo.aim(n2, u2)
    tn2, tu2, tn1, tu1 = tuple(n2), tuple(u2), tuple(n1), tuple(u1)
    # Raked panel: gauges, mimic diagram, breakers, annunciator.
    for k in range(4):
        K.dial(a, f2(-0.610 + 0.170 * k, 0.215, 0.0), 0.062, 0, (10, 400, 120, 60)[k], ("BAR", "A", "C", "HZ")[k], (0.0, 0.0, 0.16, 0.0)[k], 0.8, ring="black", normal=tn2, up=tu2)
    cells = []
    for r in range(2):
        for c in range(6):
            hot = (r, c) in ((0, 1), (1, 4))
            cells += [["box", 4 + c * 49, 4 + r * 32, 45, 28, ("8a2f22" if hot else "8d8463"), "1f1f1f", 0.8], ["text", 26 + c * 49, 18 + r * 32, ("FEED LOW", "SCRAM", "BUS A", "BUS B", "VENT", "PUMP 2", "TRIP 1", "TRIP 2", "COOLANT", "FIRE", "LEVEL", "SYNC")[r * 6 + c], 6.5, "1b1a18", "cond", "mm", 0]]
    a.add(geo.plate(geo.rrect(0.470, 0.120, 0.004), 0.014, r=0.003), "black", f2(0.430, 0.270, 0.007), R2)
    a.sheet(298, 68, [["box", 0, 0, 298, 68, "17181a"]] + cells, f2(0.430, 0.270, 0.0145), (0.445, 0.1015), tn2, tu2)
    mimic = [["line", [[20, 60], [120, 60], [120, 30], [260, 30], [260, 60], [400, 60]], "2f6b46", 3.5], ["line", [[60, 60], [60, 110], [220, 110], [220, 60], [260, 60]], "8a2f22", 3.5], ["line", [[320, 60], [320, 115], [430, 115]], "2c4f78", 3.5], ["box", 180, 92, 44, 36, "9c9d90", "26282a", 2], ["box", 92, 44, 40, 34, "9c9d90", "26282a", 2], ["disc", 320, 60, 16, "9c9d90", "26282a", 2], ["disc", 60, 60, 13, "9c9d90", "26282a", 2], ["text", 202, 110, "HX 1", 12, "26282a", "cond", "mm", 0], ["text", 112, 61, "T-402", 11, "26282a", "cond", "mm", 0], ["text", 225, 12, "UNIT 2  COOLING LOOP", 14, "26282a", "cond", "mm", 1]]
    a.sheet(450, 140, mimic, f2(-0.335, 0.030, 0.0), (0.720, 0.224), tn2, tu2, part=False, mats=("panel",), wear=0.22, depth=0.01)
    for x, y, m in ((-0.600, 0.046, "green"), (-0.185, 0.046, "red"), (-0.355, -0.045, "orange")):
        a.lathe(m, [(0, 0), (0.012, 0), (0.012, 0.007), (0, 0.010)], f2(x, y, 0), tn2, 14)
    for r in range(2):
        for c in range(6):
            x, y = 0.235 + 0.078 * c, 0.115 - 0.150 * r
            a.add(geo.plate(geo.rrect(0.060, 0.110, 0.004), 0.012, r=0.003), "black", f2(x, y, 0.006), R2)
            a.add(geo.rounded_box((0.020, 0.034, 0.024), 0.003, 1), ("gray", "gray", "red")[(c + r) % 3], f2(x, y + (0.012 if (c + r) % 4 else -0.014), 0.020), R2)
        a.text(("PUMPS", "HEATERS")[r], f2(0.430, 0.186 - 0.150 * r, 0.0), 0.016, "2a2c2d", "cond", tn2, tu2, mats=("panel",), wear=0.2)
    for k in range(5):
        P.dial_knob(a, "black", f2(-0.620 + 0.130 * k, -0.190, 0.0), 0.024, 0.020, tn2, turn=(-40, 20, 0, 60, -20)[k])
    for k in range(3):
        K.dial(a, f2(0.255 + 0.175 * k, -0.235, 0.0), 0.046, 0, 100, "%", (0.0, 0.3, 0.0)[k], ring="black", normal=tn2, up=tu2)
    # Deck: switch rows, joystick, key switch, emergency stop, clipboard, mug ring.
    for r in range(2):
        for c in range(9):
            p = f1(-0.640 + 0.052 * c, 0.120 - 0.075 * r, 0.0)
            a.lathe("zinc", [(0, 0), (0.0095, 0), (0.0095, 0.004), (0.006, 0.006), (0, 0.006)], p, tn1, 10)
            q = n1 * 0.9 + u1 * (0.45 if (c * 5 + r) % 3 else -0.45)
            a.rod("chrome", p + n1 * 0.004, p + n1 * 0.004 + q.normalized() * 0.022, 0.0028, 7, r2=0.0038)
        a.sheet(480, 14, [["text", 27 + 52 * c, 7, ("AUX", "FAN", "LTG", "P1", "P2", "V4", "V7", "HTR", "BYP")[c], 9, "2a2c2d", "cond", "mm", 0] for c in range(9)], f1(-0.4585, 0.146 - 0.075 * r, 0.0), (0.480, 0.014), tn1, tu1, part=False, mats=("panel",), wear=0.2)
    for c in range(5):
        a.lathe(("green", "red", "yellow", "gray", "gray")[c], [(0, 0), (0.016, 0), (0.016, 0.010), (0.013, 0.013), (0, 0.013)], f1(-0.080 + 0.052 * c, 0.105, 0.0), tn1, 18)
    a.lathe("yellow", [(0, 0), (0.044, 0), (0.044, 0.004), (0, 0.004)], f1(0.300, 0.080, 0.0), tn1, 26)
    a.lathe("red", [(0, 0.003), (0.015, 0.003), (0.015, 0.016), (0.030, 0.018), (0.032, 0.028), (0.024, 0.036), (0, 0.038)], f1(0.300, 0.080, 0.0), tn1, 26)
    a.lathe("black", [(0, 0), (0.036, 0), (0.034, 0.006), (0.022, 0.022), (0.010, 0.030), (0, 0.030)], f1(0.450, 0.060, 0.0), tn1, 22)
    a.rod("steel", f1(0.450, 0.060, 0.02), f1(0.458, 0.050, 0.085), 0.005, 10)
    P.knob(a, "black", f1(0.457, 0.052, 0.076), 0.014, 0.034, tn1)
    P.screen(a, f1(0.610, 0.060, 0.004), 0.190, 0.140, tn1, tu1, depth=0.010)
    a.add(geo.plate(geo.rrect(0.225, 0.310, 0.006), 0.004), "mdf", f1(0.100, -0.075, 0.0025), geo.aim(n1, u1 + V((0.10, 0, 0))))
    a.sheet(210, 297, [["text", 105, 14, "SHIFT LOG  UNIT 2", 10, "26262a", "cond", "mm", 0.3], ["rows", 10, 32, 190, 18, 14, "8b887c", 0.6], ["scrawl", 12, 31, 160, 13, 14, "26324e", 21]], f1(0.100, -0.082, 0.0050), (0.200, 0.283), tn1, tuple(u1 + V((0.10, 0, 0))), bg="c5bfaa")
    a.box("chrome", (0.10, 0.018, 0.006), f1(0.114, 0.066, 0.0075), geo.aim(n1, u1 + V((0.10, 0, 0))) @ Matrix.Identity(3), r=0.001)
    a.text("UNIT 2 CONTROL", (0.0, -0.4525, 0.846), 0.028, "c9c6b6", "cond", mats=("case",), wear=0.28)


@prop("switchgear_cab", density=260, views={"front": dict(az=-28, el=8), "open": dict(az=-24, el=8), "detail": dict(az=-25, el=4, fov=38, at=(-0.3, -0.3, 1.3), dist=2.0)})
def switchgear_cab(a):
    """Four-bay low-voltage switchboard: breaker handles, meters, vents, busbars and wireways behind the doors."""
    a.mat("case", painted("7b7f79", wear=0.5, rust=0.5, rough=0.46, dirt=0.55, splash=0.12))
    a.mat("base", painted("2d2f2f", wear=0.6, rust=0.6, rough=0.55, dirt=0.65))
    a.mat("bakelite", plastic("3a2a20", 0.35, wear=0.4, dirt=0.5))
    W, yf, yb = 0.600, -0.270, 0.290
    a.slab("base", -1.185, 1.185, yf + 0.02, yb - 0.01, 0.0, 0.101, 0.003)
    for k in range(4):
        x0, x1 = -1.2 + W * k + 0.0015, -1.2 + W * (k + 1) - 0.0015
        P.carcass(a, "case", x0, x1, yf, yb, 0.100, 1.960, 0.002, 0.028, inner="case")
        a.slab("case", x0, x1, yf - 0.022, yb + 0.008, 1.960, 1.985, 0.004, 2)
        a.slab("zinc", x0 + 0.035, x1 - 0.035, yb - 0.060, yb - 0.056, 0.16, 1.90, 0)
        n = f"Door{k + 1}"
        side = "L"
        P.door(a, n, "case", x0 + 0.004, x1 - 0.004, 0.108, 1.952, yf - 0.020, 0.020, side, 3, hh=0.10)
        xh = x1 - 0.045
        hw.paddle(a, "black", "void", "steel", (xh - 0.010, yf - 0.020, 1.02), 0.060, 0.14, node=n)
        cx = (x0 + x1) / 2
        for z0 in (0.17, 1.72):
            for q in range(4):
                for c in (-1, 1):
                    hw.louvre(a, "case", (cx - 0.02 + c * 0.095, yf - 0.0205, z0 + 0.038 * q), 0.165, 0.026, 0.011, node=n)
        # Door furniture varies by bay.
        if k == 0:
            for q in range(3):
                K.dial(a, (cx - 0.135 + 0.130 * q, yf - 0.020, 1.555), 0.050, 0, (600, 600, 500)[q], ("A", "A", "V")[q], 0.0, 0.85, ring="black", node=n)
            for q, m in enumerate(("red", "yellow", "blue")):
                a.lathe(m, [(0, 0), (0.014, 0), (0.014, 0.008), (0, 0.011)], (cx - 0.110 + 0.085 * q, yf - 0.020, 1.430), F, 16, node=n)
            a.add(geo.plate(geo.rrect(0.21, 0.30, 0.008), 0.016, r=0.004, seg=2), "black", (cx - 0.02, yf - 0.028, 1.175), geo.aim(F), node=n)
            a.box("red", (0.050, 0.055, 0.105), (cx - 0.02, yf - 0.062, 1.205), (-18, 0, 0), r=0.008, seg=2, node=n)
        else:
            for r in range(3 if k != 3 else 2):
                z = 1.495 - 0.200 * r
                for c in (-1, 1):
                    x = cx - 0.030 + c * 0.095
                    a.add(geo.plate(geo.rrect(0.150, 0.150, 0.006), 0.012, r=0.003), "charcoal", (x, yf - 0.026, z), geo.aim(F), node=n)
                    a.box("black" if (r + c + k) % 3 else "red", (0.028, 0.040, 0.060), (x, yf - 0.046, z + (0.015 if (r + k) % 2 else -0.015)), (-20 if (r + k) % 2 else 20, 0, 0), r=0.005, node=n)
                    a.add(geo.plate(geo.rrect(0.070, 0.018, 0.001), 0.001), "ivory", (x, yf - 0.0205, z + 0.0905), geo.aim(F), node=n, texel=1.6)
                    a.text(("CHILLER 1", "LIGHTING", "PUMP P-4", "FAN F-2", "SPARE", "LIFT")[(r * 2 + (c > 0) + k) % 6], (x, yf - 0.0212, z + 0.0905), 0.009, "26262a", "cond", mats=("ivory",), wear=0.14, depth=0.003)
        a.text(f"MCC-{k + 1}", (cx - 0.02, yf - 0.0205, 1.895), 0.036, "2b2d2d", "slab", mats=("case",), wear=0.24)
        a.warn("ARC FLASH", ["415 VOLTS", "AUTHORISED PERSONS ONLY"], (cx - 0.03, yf - 0.0205, 0.62 if k % 2 else 0.80), 0.16, node=n)
        # Interior: busbars, contactors, trunking, drawing pocket.
        for q, m in enumerate(("red", "yellow", "blue")):
            a.slab("copper", x0 + 0.04, x1 - 0.04, yb - 0.095, yb - 0.089, 1.700 + 0.055 * q, 1.735 + 0.055 * q, 0.001)
            for xx in (x0 + 0.08, x1 - 0.08):
                a.lathe("bakelite", [(0, 0), (0.014, 0), (0.018, 0.010), (0.014, 0.020), (0.016, 0.028), (0, 0.028)], (xx, yb - 0.061, 1.7175 + 0.055 * q), F, 12)
            a.box(m, (0.030, 0.008, 0.037), (x0 + 0.16, yb - 0.092, 1.7175 + 0.055 * q), r=0.001, seg=1)
            a.bar("copper", (cx - 0.045 + 0.045 * q, yb - 0.085, 1.72 + 0.055 * q), (cx - 0.045 + 0.045 * q, yb - 0.085, 1.500), 0.020, 0.005, 0.001, up=(0, 1, 0))
        a.box("charcoal", (0.22, 0.13, 0.26), (cx, yb - 0.125, 1.38), r=0.006)
        a.box("red" if k % 2 else "gray", (0.032, 0.04, 0.07), (cx, yb - 0.205, 1.38), r=0.004)
        for r in range(3):
            z = 1.10 - 0.27 * r
            a.slab("gray", x0 + 0.045, x1 - 0.045, yb - 0.115, yb - 0.060, z + 0.085, z + 0.125, 0.002)
            for q in range(6):
                if (q * 7 + r * 3 + k) % 11 == 4:
                    continue
                x = x0 + 0.085 + 0.086 * q
                a.box(("ivory", "charcoal", "black")[(q + r + k) % 3], (0.066, 0.085, 0.110), (x, yb - 0.103, z), r=0.004, seg=1)
                for t in range(3):
                    a.lathe("brass", [(0, 0), (0.0045, 0), (0.0045, 0.002), (0, 0.002)], (x - 0.020 + 0.020 * t, yb - 0.1455, z + 0.040), F, 8, texel=0.5)
            for q in range(4):
                hw.cable(a, ("red", "blue", "black", "yellow")[(q + r) % 4], [(x0 + 0.10 + 0.12 * q, yb - 0.135, z - 0.055), (x0 + 0.10 + 0.12 * q, yb - 0.155, z - 0.085), (x0 + 0.12 + 0.12 * q, yb - 0.130, z - 0.125), (x0 + 0.12 + 0.12 * q, yb - 0.110, z - 0.145)], 0.0038, 6, 4)
        a.slab("case", x0 + 0.06, x1 - 0.10, yf - 0.0005, yf + 0.024, 0.75, 0.93, 0.001, node=n)
    for x in (-0.9, 0.0, 0.9):
        a.add(geo.plate(geo.fillet([(-0.035, 0), (0.035, 0), (0.025, 0.018), (-0.025, 0.018)], 0.006, 2, True), 0.008), "steel", (x, 0.0, 1.984), geo.aim(F))


@prop("transformer", density=280, views={"front": dict(az=-35, el=12), "detail": dict(az=-30, el=10, fov=40, at=(0.1, -0.5, 1.5), dist=2.6), "back": dict(az=150, el=20)})
def transformer(a):
    """Oil-filled distribution transformer: finned radiators, conservator, porcelain bushings, cable box."""
    a.mat("tank", painted("6c736d", wear=0.5, rust=0.6, rough=0.5, dirt=0.65, splash=0.1))
    a.mat("porcelain", ceramic("6b3a22", 0.16, 0.5, 0.2))
    a.mat("pad", concrete("7d7a72", dirt=0.7, splash=0.3))
    X, Y = 0.640, 0.370
    z0, z1 = 0.200, 1.620
    for s in (-1, 1):
        a.slab("tank", -0.800, 0.800, s * 0.350 - 0.040, s * 0.350 + 0.040, 0.0, 0.012, 0.002)
        a.slab("tank", -0.800, 0.800, s * 0.350 - 0.040, s * 0.350 + 0.040, 0.128, 0.140, 0.002)
        a.slab("tank", -0.800, 0.800, s * 0.350 - 0.005, s * 0.350 + 0.005, 0.01, 0.13, 0.001)
        for x in (-0.62, 0.62):
            a.lathe("iron", [(0.02, -0.030), (0.074, -0.030), (0.082, -0.024), (0.070, -0.018), (0.070, 0.026), (0.02, 0.026)], (x, s * 0.350, 0.070), B, 26)
    for x in (-0.60, 0.0, 0.60):
        a.slab("tank", x - 0.035, x + 0.035, -0.40, 0.40, 0.140, 0.200, 0.003)
    # Tank with stiffeners and a bolted cover.
    K.tub(a, "tank", [(2 * X - 0.01, 2 * Y - 0.01, 0.030, z0), (2 * X, 2 * Y, 0.035, z0 + 0.006), (2 * X, 2 * Y, 0.035, z1 - 0.02)], n=4, caps=(True, False))
    for z in (z1 - 0.022, z1 + 0.0035):
        K.tub(a, "tank", [(2 * X + 0.110, 2 * Y + 0.110, 0.030, z), (2 * X + 0.114, 2 * Y + 0.114, 0.032, z + 0.002), (2 * X + 0.114, 2 * Y + 0.114, 0.032, z + 0.018), (2 * X + 0.110, 2 * Y + 0.110, 0.030, z + 0.020)], n=4)
    for k in range(11):
        for s in (-1, 1):
            a.bolt("steel", (-0.62 + 0.124 * k, s * (Y + 0.036), z1 + 0.0235), U, 0.010)
    for k in range(6):
        for s in (-1, 1):
            a.bolt("steel", (s * (X + 0.036), -0.32 + 0.128 * k, z1 + 0.0235), U, 0.010)
    # Radiators: fin packs on header pipes, front and back.
    for s, yo, cnt in ((-1, 0.800, 13), (1, 0.690, 13)):
        for zz in (0.42, 1.40):
            a.rod("tank", (-0.46, s * (Y + 0.075), zz), (0.46, s * (Y + 0.075), zz), 0.034, 18)
            for x in (-0.30, 0.30):
                a.rod("tank", (x, s * (Y - 0.01), zz), (x, s * (Y + 0.075), zz), 0.034, 16)
                ring(a, "tank", (x, s * (Y + 0.016), zz), (0, s, 0), 0.03, 0.060, 0.014, 20)
        for k in range(cnt):
            x = -0.456 + 0.076 * k
            y0, y1 = s * (Y + 0.062), s * yo
            o = geo.fillet([(min(y0, y1), 0.340), (max(y0, y1), 0.340), (max(y0, y1), 1.480), (min(y0, y1), 1.480)], 0.045, 4, True)
            P.prism(a, "tank", o, x - 0.0045, x + 0.0045, r=0.003)
            for q in (0.35, 0.62, 0.88):
                yy = y0 + (y1 - y0) * q
                a.slab("tank", x - 0.0075, x + 0.0075, yy - 0.022, yy + 0.022, 0.385, 1.435, 0.005, 1)
        for zz in (0.60, 1.22):
            a.bar("tank", (-0.480, s * (yo - 0.008), zz), (0.480, s * (yo - 0.008), zz), 0.010, 0.030, 0.001)
    # High-voltage bushings with shed porcelain, three low-voltage ones, conservator and breather.
    def bushing(x, y, h, r, sheds):
        a.lathe("tank", [(0, 0), (r * 1.6, 0), (r * 1.6, 0.020), (r * 1.25, 0.034), (r * 1.15, 0.040)], (x, y, z1 + 0.0235), n=24)
        prof = [(r * 0.9, 0.034)]
        for k in range(sheds):
            z = 0.045 + (h - 0.09) * k / sheds
            p = (h - 0.09) / sheds
            rr = r * (1.0 - 0.15 * k / sheds)
            prof += [(rr * 0.82, z), (rr * 1.55, z + p * 0.22), (rr * 1.58, z + p * 0.32), (rr * 0.90, z + p * 0.75)]
        prof += [(r * 0.62, h - 0.040), (0, h - 0.036)]
        a.lathe("porcelain", prof, (x, y, z1 + 0.0235), n=26, angle=50)
        a.lathe("brass", [(0, 0), (r * 0.40, 0), (r * 0.40, 0.030), (r * 0.26, 0.034), (r * 0.26, 0.070), (0, 0.072)], (x, y, z1 + 0.0235 + h - 0.042), n=14)
        a.bolt("steel", (x, y, z1 + h + 0.008), U, r * 0.30, washer=False)
    for x in (-0.36, -0.05, 0.26):
        bushing(x, -0.16, 0.640 if x != -0.05 else 0.640, 0.052, 8)
    for x in (-0.42, -0.24, -0.06, 0.12):
        bushing(x, 0.20, 0.260, 0.036, 3)
    for k, x in enumerate((-0.42, -0.24, -0.06, 0.12)):
        hw.cable(a, "black", [(x, 0.20, z1 + 0.300), (x - 0.03, 0.26, z1 + 0.33), (x - 0.10, 0.34, z1 + 0.26), (-0.60 - 0.02 * k, 0.30 - 0.05 * k, z1 + 0.16), (-0.715, 0.24 - 0.10 * k, z1 - 0.02), (-0.745, 0.22 - 0.10 * k, 1.36)], 0.0135, 9, 7)
    P.vessel(a, "tank", (0.610, -0.36, 2.000), (0.610, 0.36, 2.000), 0.150, 0.20, 34, 2)
    for y in (-0.22, 0.22):
        a.slab("tank", 0.585, 0.635, y - 0.020, y + 0.020, z1 + 0.02, 1.870, 0.003)
    a.tube("tank", geo.fillet([(0.610, 0.0, 1.86), (0.610, 0.0, 1.76), (0.46, 0.0, 1.76), (0.46, 0.0, z1 + 0.02)], 0.04, 5), 0.020, 12)
    K.dial(a, (0.610, -0.3640, 2.000), 0.060, 0, 4, "LEVEL", 0.4, ring="black")
    a.tube("tank", geo.fillet([(0.70, 0.28, 1.90), (0.78, 0.28, 1.90), (0.78, 0.28, 1.50)], 0.04, 5), 0.0105, 10)
    a.lathe("clear", [(0.034, 0), (0.034, 0.135)], (0.78, 0.28, 1.365), n=20)
    a.lathe("orange", [(0, 0.004), (0.031, 0.004), (0.031, 0.110), (0, 0.112)], (0.78, 0.28, 1.365), n=18)
    for z in (1.355, 1.500):
        a.lathe("black", [(0, 0), (0.040, 0), (0.040, 0.014), (0, 0.014)], (0.78, 0.28, z), n=20)
    # Cable box on the left end, marshalling box on the right, plates and hazard signs.
    a.slab("tank", -0.860, -0.655, -0.260, 0.280, 0.62, 1.400, 0.010, 2)
    a.add(geo.plate(geo.rrect(0.48, 0.70, 0.010), 0.010, r=0.003), "tank", (-0.865, 0.010, 1.010), geo.aim(L_))
    for y in (-0.20, 0.22):
        for z in (0.70, 1.01, 1.32):
            a.bolt("steel", (-0.870, y, z), L_, 0.009)
    for y in (-0.14, 0.01, 0.16):
        a.lathe("iron", [(0, 0), (0.040, 0), (0.040, 0.030), (0.030, 0.040), (0.028, 0.080), (0, 0.080)], (-0.76, y, 0.62), (0, 0, -1), 18)
        a.rod("rubber", (-0.76, y, 0.56), (-0.76, y, 0.02), 0.024, 14)
    a.slab("tank", 0.645, 0.800, -0.24, 0.08, 0.82, 1.260, 0.008, 2)
    P.lock(a, (0.800, -0.18, 1.04), 0.014, R_)
    a.add(geo.plate(geo.rrect(0.32, 0.32, 0.006), 0.003), "yellow", (0.8030, -0.08, 1.13 - 0.02), geo.aim(R_)) if False else None
    sign = [["poly", [[150, 14], [290, 256], [10, 256]], "b08a22", "1d1b18", 10], ["poly", [[164, 80], [122, 168], [150, 168], [132, 232], [186, 146], [156, 146], [178, 80]], "1d1b18"]]
    a.sheet(300, 340, [["box", 0, 0, 300, 340, "b7ad86"]] + sign + [["text", 150, 300, "DANGER  11 000 V", 30, "1d1b18", "cond", "mm", 1]], (-0.8705, 0.010, 1.03), (0.30, 0.34), L_, wear=0.2) if False else None
    a.sheet(300, 340, [["box", 0, 0, 300, 340, "b7ad86"]] + sign + [["text", 150, 300, "DANGER  11 000 V", 30, "1d1b18", "cond", "mm", 1]], (0.0, -0.8012, 0.90), (0.26, 0.295))
    a.sheet(300, 340, [["box", 0, 0, 300, 340, "b7ad86"]] + sign + [["text", 150, 300, "DANGER  11 000 V", 30, "1d1b18", "cond", "mm", 1]], (-0.8702, 0.010, 1.05), (0.26, 0.295), L_)
    a.tag("HOLT ELECTRIC", [["KVA", "1000"], ["HV/LV", "11000 / 415"], ["OIL", "680 L"], ["MASS", "2980 KG"]], (0.8002, -0.08, 1.12), 0.15, R_)
    a.lathe("iron", [(0, 0), (0.026, 0), (0.026, 0.05), (0.034, 0.052), (0.034, 0.066), (0, 0.066)], (0.30, -Y + 0.004, 0.270), F, 18)
    for x in (-X, X):
        for s in (-1, 1):
            a.add(geo.plate(geo.fillet([(-0.05, -0.02), (0.05, -0.02), (0.05, 0.05), (-0.05, 0.05)], 0.02, 4, True), 0.014, [geo.circle(0.020, 16, (0, 0.016))], 0.003), "tank", (x * 0.96, s * (Y + 0.010), 1.50), geo.aim((0, s, 0)))


@prop("junction_panel", density=520, limit=1024, views={"front": dict(az=-20, el=8), "back": dict(az=30, el=14), "open": dict(az=-10, el=8), "detail": dict(az=14, el=6, fov=36, at=(0, -0.1, 0.55), dist=1.2)}, floor=False)
def junction_panel(a):
    """Wall enclosure hanging open: terminal strips, breakers, loomed wires, glands and conduit stubs below."""
    a.mat("case", painted("80847d", wear=0.5, rust=0.5, rough=0.45, dirt=0.55))
    X, yf, Z = 0.350, -0.155, 0.985
    a.slab("case", -X, X, -0.0035, 0.0, 0.012, Z, 0)
    for s in (-1, 1):
        a.slab("case", s * X - 0.002, s * X + 0.002, yf, -0.002, 0.012, Z, 0.0005)
    a.slab("case", -X, X, yf, -0.002, 0.012, 0.016, 0.0005)
    a.slab("case", -X, X, yf, -0.002, Z - 0.004, Z, 0.0005)
    a.slab("case", -X - 0.008, X + 0.008, yf - 0.030, 0.0, Z, Z + 0.012, 0.003)
    for x0, x1, z0, z1 in ((-X, X, 0.012, 0.034), (-X, X, Z - 0.022, Z), (-X, -X + 0.020, 0.03, Z - 0.02), (X - 0.020, X, 0.03, Z - 0.02)):
        a.slab("case", x0, x1, yf, yf + 0.003, z0, z1, 0.0005)
    loop = [(-X + 0.012, yf - 0.002, 0.024), (X - 0.012, yf - 0.002, 0.024), (X - 0.012, yf - 0.002, Z - 0.012), (-X + 0.012, yf - 0.002, Z - 0.012)]
    a.add(geo.sweep(loop, geo.rrect(0.010, 0.006, 0.002), True, up=(0, 1, 0)), "rubber", texel=0.6)
    a.slab("zinc", -X + 0.03, X - 0.03, -0.016, -0.012, 0.05, Z - 0.04, 0.0005)
    # Backplate equipment.
    y = -0.016
    for k in range(9):
        x = -0.245 + 0.054 * k
        a.box("ivory" if k % 4 else "charcoal", (0.050, 0.066, 0.100), (x, y - 0.033, 0.845), r=0.003)
        a.box("black" if k != 5 else "red", (0.014, 0.016, 0.026), (x, y - 0.073, 0.845 + (0.008 if k != 5 else -0.010)), (-20 if k != 5 else 20, 0, 0), r=0.002, seg=1)
        for q in (-1, 1):
            a.lathe("brass", [(0, 0), (0.005, 0), (0.005, 0.002), (0, 0.002)], (x, y - 0.066, 0.845 + q * 0.040), F, 8)
    for x, w, h, m in ((-0.205, 0.13, 0.15, "charcoal"), (-0.060, 0.11, 0.15, "ivory"), (0.085, 0.13, 0.17, "charcoal"), (0.225, 0.09, 0.14, "black")):
        a.box(m, (w, 0.080, h), (x, y - 0.040, 0.620), r=0.005)
        a.add(geo.plate(geo.rrect(w * 0.7, h * 0.28, 0.002), 0.001), "paper", (x, y - 0.0806, 0.640), geo.aim(F), texel=0.8)
        for q in range(3):
            for r in (-1, 1):
                a.lathe("brass", [(0, 0), (0.0055, 0), (0.0055, 0.002), (0, 0.002)], (x + (q - 1) * w * 0.28, y - 0.080, 0.620 + r * h * 0.40), F, 8)
    for z in (0.725, 0.505, 0.275):
        a.slab("gray", -0.300, 0.300, y - 0.050, y, z - 0.016, z + 0.016, 0.002)
    for k in range(22):
        x = -0.27 + 0.0255 * k
        a.box(("gray", "gray", "gray", "blue", "green", "yellow")[(k * 5) % 6 if k % 5 == 0 else 0], (0.0235, 0.036, 0.048), (x, y - 0.018, 0.400), r=0.002, seg=1)
        a.lathe("zinc", [(0, 0), (0.0042, 0), (0.0042, 0.001), (0, 0.001)], (x, y - 0.036, 0.408), F, 8, texel=0.6)
    cols = ("red", "blue", "yellow", "black", "green", "white")
    g = a.rng
    for k in range(18):
        x0 = -0.26 + 0.030 * k
        x1 = x0 + g.uniform(-0.05, 0.05)
        hw.cable(a, cols[k % 6], [(x0, y - 0.030, 0.378), (x0, y - 0.045, 0.350), ((x0 + x1) / 2, y - 0.060 - 0.012 * g.random(), 0.315), (x1, y - 0.035, 0.290)], 0.0030, 6, 4)
        if k % 2:
            hw.cable(a, cols[(k + 2) % 6], [(x0, y - 0.030, 0.425), (x0, y - 0.050, 0.455), (x1, y - 0.055, 0.475), (x1, y - 0.030, 0.495)], 0.0030, 6, 4)
        if k % 3 == 0:
            hw.cable(a, cols[(k + 1) % 6], [(x0, y - 0.068, 0.802), (x0, y - 0.090, 0.775), (x1, y - 0.085, 0.750), (x1, y - 0.045, 0.735)], 0.0030, 6, 4)
    for k in range(5):
        x = -0.15 + 0.07 * k
        hw.cable(a, cols[k], [(x, y - 0.045, 0.265), (x + 0.02, y - 0.085, 0.215), (x + 0.04 * (k - 2), y - 0.110 - 0.01 * k, 0.130 - 0.015 * k), (x + 0.07 * (k - 2), y - 0.085, 0.075), (x + 0.05 * (k - 2), y - 0.060, 0.120)], 0.0034, 6, 6)
    # Glands, conduits and drooping tails below.
    for k, (x, r) in enumerate(((-0.235, 0.016), (-0.120, 0.016), (0.0, 0.020), (0.125, 0.013), (0.235, 0.016))):
        a.lathe("zinc", [(0, 0), (r * 1.6, 0), (r * 1.6, 0.010), (r * 1.25, 0.012), (r * 1.25, 0.030), (0, 0.030)], (x, -0.080, 0.013), (0, 0, -1), 14)
        if k in (0, 2, 4):
            a.rod("zinc", (x, -0.080, -0.010), (x, -0.080, -0.118), r, 14)
        else:
            hw.cable(a, "black", [(x, -0.080, -0.012), (x + 0.004, -0.083, -0.050), (x + 0.015, -0.090, -0.085), (x + 0.030, -0.095, -0.112)], r * 0.62, 9, 6)
            for q in range(3):
                d = V((0.018 * (q - 1), 0.010 * ((q % 2) * 2 - 1), 0))
                a.tube(cols[q], geo.spline([V((x + 0.029, -0.095, -0.106)), V((x + 0.034, -0.096, -0.112)) + d * 0.4, V((x + 0.040, -0.096, -0.1165)) + d], 3), 0.0026, 6)
    # Door on the left hinge, resting 112 degrees open as placed in the maps.
    n = "Door"
    hx, hy = -X, yf - 0.004
    ang = -112.0
    W = 2 * X + 0.004
    with a.frame((hx, hy, 0.0), (0, 0, ang)):
        a.add(geo.plate(geo.rrect(W, Z - 0.004, 0.006), 0.003, r=0.0008), "case", (W / 2, -0.0215, Z / 2 + 0.004), geo.aim(F), node=n)
        for x0, x1, z0, z1 in ((0.002, W - 0.002, 0.010, 0.013), (0.002, W - 0.002, Z - 0.005, Z - 0.002), (0.0, 0.003, 0.012, Z - 0.004), (W - 0.003, W, 0.012, Z - 0.004)):
            a.slab("case", x0, x1, -0.021, -0.001, z0, z1, 0.0004, node=n)
        hw.paddle(a, "black", "void", "steel", (W - 0.065, -0.023, 0.50), 0.065, 0.15, node=n)
        a.add(geo.plate(geo.rrect(0.30, 0.20, 0.006), 0.010, [geo.rrect(0.28, 0.185, 0.003)], 0.002), "case", (W / 2 - 0.05, -0.012, 0.62), geo.aim(B), node=n)
        a.sheet(210, 297, [["text", 105, 14, "JP-14 WIRING", 11, "26262a", "cond", "mm", 0.3], ["line", [[20, 40], [20, 120], [90, 120], [90, 60], [180, 60]], "3a3a3a", 1.2], ["line", [[60, 40], [60, 200], [150, 200], [150, 100], [185, 100]], "3a3a3a", 1.2], ["box", 70, 140, 50, 30, None, "3a3a3a", 1.2], ["rows", 16, 220, 170, 5, 12, "7c7a70", 0.7], ["scrawl", 18, 219, 120, 4, 12, "7a2a20", 4]], (W / 2 - 0.05, -0.0185, 0.56), (0.20, 0.283), B, (0.06, 0, 1), bg="c3bda8", node=n)
        sign = [["poly", [[150, 14], [290, 256], [10, 256]], "b08a22", "1d1b18", 10], ["poly", [[164, 80], [122, 168], [150, 168], [132, 232], [186, 146], [156, 146], [178, 80]], "1d1b18"]]
        a.sheet(300, 270, sign, (W / 2 - 0.02, -0.0232, 0.74), (0.20, 0.18), F, node=n, bg="80847d")
        a.text("JP-14", (W / 2 - 0.02, -0.0232, 0.60), 0.050, "2b2d2d", "slab", F, mats=("case",), wear=0.26)
    a.pivot(n, (hx, hy, 0.5))
    for z in (0.14, 0.50, 0.86):
        hw.hinge(a, "zinc", (hx, hy, z), F, U, 0.07, 0.006)
