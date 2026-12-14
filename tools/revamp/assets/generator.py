"""Skid-mounted diesel standby set. Built as a folded-steel acoustic canopy bolted to a fuel-tank
base on channel rails. Sun-bleached ochre above, road grime and rust at the skid, soot at the stack."""
import math, os
from forge import geo, hardware as hw
from forge.asset import Asset
from forge.surface import painted, bare, rusted, plastic, rubber
import specs

VIEWS = {"panel": dict(az=-28, el=14, fov=30, at=(-0.74, -0.5, 0.78), dist=1.35),
         "end": dict(az=62, el=20, fill=1.1), "stack": dict(az=24, el=24, fov=30, at=(0.72, -0.25, 1.25), dist=1.7)}


def build(work):
    L = lambda n: os.path.join(work, f"label_{n}.png")
    a = Asset("generator", specs.blender_bounds("generator"), 2048, 0.0025, 0.25)
    a.mat("shell", painted("ab7d27", wear=0.55, rust=0.5, rough=0.46, dirt=0.75, splash=0.55, fade=0.7))
    a.mat("skid", painted("2c2e2e", wear=0.6, rust=0.62, rough=0.6, dirt=0.75, splash=0.30))
    a.mat("trim", painted("33383a", wear=0.45, rust=0.3, rough=0.5, dirt=0.5))
    a.mat("board", plastic("34393b", 0.6, wear=0.3, dirt=0.4))
    a.mat("steel", bare("8a8c8b", 0.42, rust=0.35, dirt=0.45))
    a.mat("stack", rusted("3a2219", "7d4a2a", keep=0.25, paint="4c4843"))
    a.mat("void", plastic("0a0a0a", 0.95, wear=0.0, dirt=0.0, bleach=0.0))
    a.mat("poly", plastic("1c1d1e", 0.5, wear=0.4, dirt=0.4))
    a.mat("red", plastic("9c231b", 0.42, wear=0.3, dirt=0.3))
    a.mat("green", plastic("2f6b3c", 0.42, wear=0.3, dirt=0.3))
    a.mat("face", plastic("b9b4a2", 0.6, wear=0.0, dirt=0.15))
    a.mat("rubber", rubber(dirt=0.6))
    a.keep = ("void",)
    a.glass("pane", (0.30, 0.34, 0.32), 0.16, 0.10)

    front = -0.485
    # ---- skid: channel rails, outriggers, fork pockets
    for s in (-1, 1):
        sec = hw.channel(0.065, 0.14, 0.008)
        a.add(geo.sweep([(-1.145, 0, 0), (1.145, 0, 0)], [(x * s, y) for x, y in (sec if s > 0 else sec[::-1])], up=(0, 0, 1)), "skid", (0, s * 0.51, 0.07), texel=0.75)
        for x in (-1.06, 1.06):
            a.box("skid", (0.12, 0.085, 0.010), (x, s * 0.5, 0.005), r=0.002)
            a.bolt("steel", (x - 0.03, s * 0.5, 0.010), (0, 0, 1), 0.011)
        for x in (-0.42, 0.42):
            a.plate("skid", geo.rrect(0.20, 0.10, 0.012), 0.006, (x, s * 0.5455, 0.07), (0, s, 0), holes=[geo.rrect(0.17, 0.07, 0.008)], r=0.001)
            a.box("void", (0.175, 0.002, 0.074), (x, s * 0.5435, 0.07), r=0)
    for x in (-1.12, -0.7, 0.0, 0.7, 1.12):
        a.box("skid", (0.05, 0.96, 0.10), (x, 0, 0.075), r=0.004, texel=0.5)
    # ---- fuel tank base with folded flange, filler, sight gauge and drain
    a.box("skid", (2.12, 0.93, 0.155), (0, 0, 0.2175), r=0.012, seg=3)
    a.box("trim", (2.18, 0.985, 0.014), (0, 0, 0.302), r=0.004)
    for i in range(7):
        a.bolt("steel", (-1.02 + i * 0.34, -0.4935, 0.302), (0, -1, 0), 0.0065, washer=False)
    a.cyl("steel", 0.034, 0.06, (-0.93, -0.478, 0.225), (0, -1, 0.35), 20, 0.003)
    a.lathe("trim", [(0, 0), (0.044, 0), (0.046, 0.004), (0.046, 0.018), (0.040, 0.026), (0.018, 0.028), (0, 0.028)], (-0.93, -0.505, 0.2345), (0, -1, 0.35), 20)
    a.cyl("steel", 0.012, 0.03, (0.93, -0.475, 0.172), (0, -1, 0), 12)
    a.bolt("steel", (0.93, -0.49, 0.172), (0, -1, 0), 0.013, washer=False)

    # ---- canopy shell: corner posts, ends, roof
    z0, z1 = 0.309, 1.085
    mid = (z0 + z1) / 2
    post = geo.fillet([(0, 0), (0.075, 0), (0.075, 0.03), (0.03, 0.03), (0.03, 0.075), (0, 0.075)], [0.022, 0.003, 0.003, 0.008, 0.003, 0.003], 5, True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            sec = [(x * -sx, y * -sy) for x, y in post]
            if sx * sy < 0:
                sec = sec[::-1]
            a.add(geo.sweep([(0, 0, -(z1 - z0) / 2), (0, 0, (z1 - z0) / 2)], [(-y, x) for x, y in sec], up=(1, 0, 0)), "shell", (sx * 1.075, sy * 0.49, mid))
    # Sills, header and the mullions between bays.
    for z, h in ((z0 + 0.022, 0.044), (z1 - 0.022, 0.044)):
        for s in (-1, 1):
            a.box("shell", (2.02, 0.022, h), (0, s * 0.474, z), r=0.003)
    bays = [(-0.755, 0.50), (-0.075, 0.80), (0.695, 0.68)]
    for x in (-0.490, 0.340):
        a.box("shell", (0.040, 0.022, z1 - z0 - 0.08), (x, -0.474, mid), r=0.003)
        a.box("shell", (0.040, 0.022, z1 - z0 - 0.08), (-x, 0.474, mid), r=0.003)
    # Roof: crowned pressing with a drip edge and two stiffening swages.
    ring = lambda w, d, z: [(x, y, z) for x, y in geo.rrect(w, d, 0.035, 5)]
    a.add(geo.smooth(geo.grid_skin([ring(2.17, 1.0, 1.078), ring(2.196, 1.026, 1.081), ring(2.2, 1.03, 1.092), ring(2.196, 1.026, 1.104), ring(2.16, 0.99, 1.118), ring(1.9, 0.74, 1.130)], True, (True, True)), 40), "shell")
    for y in (-0.26, 0.26):
        a.box("shell", (1.62, 0.07, 0.014), (-0.14, y, 1.128), r=0.006, seg=3)
    # Lifting eyes on doubler plates.
    for x in (-0.92, 0.42):
        for y in (-0.36, 0.36):
            a.box("trim", (0.10, 0.07, 0.008), (x, y, 1.130), r=0.002)
            a.add(geo.tube([(0.026 * math.cos(t * math.pi / 8 - 0.35), 0, 0.026 * math.sin(t * math.pi / 8 - 0.35)) for t in range(11)], 0.0075, 10), "steel", (x, y, 1.152))
            for k in (-1, 1):
                a.bolt("steel", (x + k * 0.036, y, 1.134), (0, 0, 1), 0.006, washer=False)

    # ---- access doors, front and back: folded skins, gasket shadow, louvres, latches, hinges
    def door(x, w, side, louvres, latch):
        y = side * 0.4845
        n = (0, side, 0)
        h = z1 - z0 - 0.10
        a.box("void", (w - 0.004, 0.006, h + 0.012), (x, side * 0.470, mid), r=0, texel=0.2)
        skin = geo.plate(geo.rrect(w - 0.014, h, 0.010), 0.018, r=0.004, seg=2)
        a.add(skin, "shell", (x, y, mid), geo.aim(n))
        # A raised field stops the sheet drumming.
        a.add(geo.plate(geo.rrect(w - 0.11, h - 0.12, 0.03), 0.004, r=0.0019), "shell", (x, y + side * 0.0105, mid), geo.aim(n))
        for i in range(louvres):
            hw.louvre(a, "shell", (x, y + side * 0.0124, mid + 0.215 - i * 0.062), w - 0.20, 0.044, 0.017, n, "void")
        hw.paddle(a, "shell", "void", "steel", (x + latch * (w / 2 - 0.10), y + side * 0.0124, mid - 0.18), 0.115, 0.088, n)
        for z in (z0 + 0.13, z1 - 0.13):
            hw.hinge(a, "trim", (x - latch * (w / 2 - 0.001) * 1.0, y + side * 0.006, z), n, (0, 0, 1), 0.085, 0.0075)

    door(bays[1][0], bays[1][1] - 0.02, -1, 5, 1)
    door(bays[2][0], bays[2][1] - 0.04, -1, 5, -1)
    door(-bays[1][0], bays[1][1] - 0.02, 1, 5, 1)
    door(-bays[2][0], bays[2][1] - 0.04, 1, 5, -1)
    door(-bays[0][0], bays[0][1], 1, 0, -1)

    # ---- control bay
    cx, cw = bays[0][0], 0.492
    n = (0, -1, 0)
    f = hw.facing((cx, -0.4935, 0), n)
    a.add(geo.plate(geo.rrect(cw, 0.686, 0.010), 0.018, [geo.rrect(0.37, 0.27, 0.014, at=(0, 0.16)), geo.rrect(0.37, 0.20, 0.010, at=(0, -0.195))], 0.003, 2), "shell", f(0, mid, -0.009), geo.aim(n))
    a.box("trim", (0.40, 0.006, 0.30), f(0, mid + 0.16, -0.062), r=0)
    for dx, sx in ((-0.186, 1), (0.186, -1)):
        a.box("trim", (0.004, 0.056, 0.275), f(dx, mid + 0.16, -0.037), r=0)
    for dz in (0.2965, 0.0235):
        a.box("trim", (0.376, 0.056, 0.004), f(0, mid + dz, -0.037), r=0)
    for k, d in enumerate(("dial_v", "dial_hz", "dial_t")):
        p = f(-0.115 + k * 0.115, mid + 0.225, -0.0585)
        hw.gauge(a, "poly", "face", p, 0.036, n, "pane")
        a.decal(L(d), p, (0.062, 0.062), n, mats=("face",), wear=0.0, depth=0.01, rough=0.5)
    a.box("poly", (0.10, 0.010, 0.038), f(-0.115, mid + 0.145, -0.055), r=0.003)
    a.box("void", (0.084, 0.002, 0.026), f(-0.115, mid + 0.145, -0.0495), r=0)
    for k, m in enumerate(("green", "red", "poly", "poly")):
        a.cyl("steel", 0.0135, 0.007, f((-0.088, -0.030, 0.034, 0.088)[k], mid + 0.085, -0.056), n, 18, 0.001)
        if m == "poly":
            a.lathe("poly", [(0, 0), (0.011, 0), (0.0105, 0.012), (0.009, 0.0135), (0, 0.0135)], f((-0.088, -0.030, 0.034, 0.088)[k], mid + 0.085, -0.0525), n, 16)
            a.box("poly", (0.005, 0.010, 0.022), f((-0.088, -0.030, 0.034, 0.088)[k], mid + 0.085, -0.036), (0, 0, 0), r=0.001)
        else:
            a.cyl(m, 0.0105, 0.010, f((-0.088, -0.030, 0.034, 0.088)[k], mid + 0.085, -0.050), n, 18, 0.002)
    a.lathe("red", [(0, 0), (0.010, 0), (0.010, 0.014), (0.021, 0.017), (0.0225, 0.022), (0.019, 0.030), (0, 0.034)], f(0.125, mid + 0.140, -0.058), n, 24)
    a.box("board", (0.364, 0.002, 0.262), f(0, mid + 0.16, -0.0582), r=0, texel=2.6)
    a.decal(L("panel"), f(0.0, mid + 0.088, -0.058), (0.24, 0.096), n, mats=("board",), wear=0.0, depth=0.004)
    # Hinged window over the instruments, propped by its own frame.
    a.add(geo.plate(geo.rrect(0.396, 0.296, 0.018), 0.010, [geo.rrect(0.345, 0.245, 0.010)], 0.002), "trim", f(0, mid + 0.16, 0.005), geo.aim(n))
    a.add(geo.plate(geo.rrect(0.350, 0.250, 0.011), 0.003), "pane", f(0, mid + 0.16, 0.004), geo.aim(n))
    for k in (-0.13, 0.13):
        a.bolt("steel", f(k, mid + 0.297, 0.010), n, 0.006, "pan", False)
    a.lathe("poly", [(0, 0), (0.012, 0), (0.011, 0.012), (0.006, 0.014), (0, 0.014)], f(0, mid + 0.024, 0.010), n, 16)
    # Outlets behind spring flaps, one lost, and the output cable.
    a.box("trim", (0.384, 0.006, 0.214), f(0, mid - 0.195, -0.022), r=0)
    for k in range(3):
        p = f(-0.12 + k * 0.12, mid - 0.185, -0.019)
        a.add(geo.plate(geo.rrect(0.092, 0.112, 0.010), 0.010, [geo.circle(0.027, 24)], 0.002), "poly", p + geo.Vector((0, -0.005, 0)), geo.aim(n))
        a.cyl("void", 0.027, 0.002, p + geo.Vector((0, -0.002, 0)), n, 20, 0)
        for j in range(5):
            t = math.radians(90 + j * 72)
            a.cyl("steel", 0.0032, 0.006, p + geo.Vector((0.016 * math.cos(t), -0.005, 0.016 * math.sin(t))), n, 8, 0.0005)
        if k != 1:
            a.lathe("red" if k == 2 else "poly", [(0, 0.016), (0.020, 0.016), (0.031, 0.013), (0.033, 0.006), (0.031, 0.0)], p + geo.Vector((0, -0.0105, 0)), n, 24)
        a.tube("steel", [p + geo.Vector((-0.030, -0.014, 0.038)), p + geo.Vector((0.030, -0.014, 0.038))], 0.0035, 8)
    p = f(0, mid - 0.185, -0.019)
    a.lathe("rubber", [(0, 0), (0.025, 0), (0.027, 0.004), (0.027, 0.018), (0.020, 0.028), (0.0125, 0.048), (0, 0.048)], p + geo.Vector((0, -0.006, 0)), n, 20)
    hw.cable(a, "rubber", [p + geo.Vector((0, -0.05, 0)), p + geo.Vector((0.0, -0.032, -0.0)) + geo.Vector((0.004, -0.0, -0.06)), (cx + 0.02, -0.530, 0.42), (cx + 0.07, -0.524, 0.30), (cx + 0.05, -0.536, 0.17), (cx + 0.10, -0.538, 0.05), (cx + 0.24, -0.5385, 0.0125), (cx + 0.52, -0.5385, 0.0125)], 0.0115, 12)

    # ---- radiator end: frame, wire guard over blades
    xr = 1.062
    a.box("void", (0.004, 0.86, 0.64), (xr - 0.02, 0, mid), r=0, texel=0.2)
    a.add(geo.plate(geo.rrect(0.93, 0.74, 0.012), 0.022, [geo.rrect(0.80, 0.58, 0.02)], 0.004, 2), "shell", (xr, 0, mid), geo.aim((1, 0, 0)))
    hw.slats(a, "trim", (xr - 0.004, 0, mid), 0.80, 0.58, 13, 0.034, 0.002, 40, (1, 0, 0))
    for i in range(9):
        a.tube("steel", [(xr + 0.016, -0.40 + i * 0.10, mid - 0.295), (xr + 0.016, -0.40 + i * 0.10, mid + 0.295)], 0.0026, 6)
    for z in (-0.26, 0.0, 0.26):
        a.tube("steel", [(xr + 0.0205, -0.415, mid + z), (xr + 0.0205, 0.415, mid + z)], 0.0034, 6)
        for s in (-1, 1):
            a.bolt("steel", (xr + 0.011, s * 0.432, mid + z), (1, 0, 0), 0.007)
    # Plain intake end.
    a.add(geo.plate(geo.rrect(0.93, 0.74, 0.012), 0.022, r=0.004, seg=2), "shell", (-xr, 0, mid), geo.aim((-1, 0, 0)))
    for c in (-0.2, 0.2):
        for i in range(8):
            hw.louvre(a, "shell", (-xr - 0.011, c, mid + 0.19 - i * 0.052), 0.32, 0.040, 0.016, (-1, 0, 0), "void")
    for s in (-1, 1):
        for z in (-0.32, 0.32):
            a.bolt("steel", (-xr - 0.011, s * 0.43, mid + z), (-1, 0, 0), 0.007)

    # ---- exhaust: roof flange, stack in a slotted heat guard, hinged rain cap
    ex, ey = 0.80, -0.20
    a.lathe("stack", [(0.11, 0), (0.11, 0.006), (0.062, 0.008), (0.058, 0.03), (0.054, 0.034)], (ex, ey, 1.124), n=28)
    for k in range(6):
        t = math.radians(k * 60 + 15)
        a.bolt("steel", (ex + 0.092 * math.cos(t), ey + 0.092 * math.sin(t), 1.130), (0, 0, 1), 0.007, washer=False)
    a.lathe("stack", [(0.048, 0), (0.048, 0.475), (0.0485, 0.480), (0.043, 0.480), (0.043, 0.36)], (ex, ey, 1.135), n=28)
    a.cyl("void", 0.0435, 0.003, (ex, ey, 1.50), n=20, bevel=0)
    for k in range(10):
        t0 = 2 * math.pi * k / 10
        pts = [[(0.066 * math.cos(t0 + d), 0.066 * math.sin(t0 + d), z) for d in (-0.20, -0.07, 0.07, 0.20)] for z in (0, 0.30)]
        g = geo.grid_skin(pts, False)
        geo.modify(g, ("SOLIDIFY", {"thickness": 0.0025, "offset": 0}))
        a.add(geo.smooth(g, 50), "steel", (ex, ey, 1.19))
    for z in (1.20, 1.335, 1.48):
        a.lathe("steel", [(0.0655, -0.011), (0.0695, -0.010), (0.0695, 0.010), (0.0655, 0.011), (0.0655, -0.011)], (ex, ey, z), n=30)
    cap = geo.lathe([(0, 0.004), (0.050, 0.0), (0.060, -0.004), (0.061, -0.0015), (0.050, 0.004), (0, 0.0085)], 28, (False, False))
    a.add(cap, "stack", (ex + 0.013, ey, 1.6525), (0, -38, 0))
    a.box("stack", (0.018, 0.022, 0.030), (ex - 0.053, ey, 1.612), r=0.002)
    a.cyl("steel", 0.0045, 0.034, (ex - 0.050, ey, 1.6215), (0, 1, 0), 10)

    # ---- print
    a.decal(L("brand"), (-0.075, -0.50, 0.432), (0.56, 0.108), mats=("shell",), wear=0.28, depth=0.03)
    a.decal(L("unit"), (0.695, -0.50, 0.432), (0.26, 0.095), mats=("shell",), wear=0.27, depth=0.03, alpha=0.9)
    a.label(L("volt"), (cx - 0.15, -0.4935, 0.392), (0.11, 0.060))
    a.label(L("hot"), (0.56, -0.05, 1.130), (0.15, 0.083), (0, 0, 1), (0, 1, 0))
    a.decal(L("diesel"), (-0.70, -0.465, 0.225), (0.20, 0.052), mats=("skid",), wear=0.46, depth=0.01)
    a.label(L("plate"), (0.56, -0.465, 0.222), (0.094, 0.061), thick=0.0015, rough=0.38)
    return a
