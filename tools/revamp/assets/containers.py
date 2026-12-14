"""Drums, bins, refuse, racking, reels, bags and the shipping container."""
import math
from mathutils import Vector as V, Matrix, noise
from forge import geo, hardware as hw, parts as P, kit as K
from forge.registry import prop
from forge.surface import painted, bare, plastic, paper, fabric, wood, film, rusted, rubber

F, U = (0, -1, 0), (0, 0, 1)
B = (0, 1, 0)


def drum_profile(r, h, hoops=(0.335, 0.665), bead=0.011):
    """Steel drum wall: chimes top and bottom, rolling hoops, sunk head."""
    p = [(0, 0.014), (r - 0.016, 0.014), (r - 0.013, 0.002), (r - 0.004, 0.0), (r, 0.004), (r, 0.013), (r - 0.010, 0.020)]
    for f in hoops:
        z = h * f
        p += [(r - 0.010, z - 0.024), (r - 0.004, z - 0.014), (r + bead - 0.010, z), (r - 0.004, z + 0.014), (r - 0.010, z + 0.024)]
    p += [(r - 0.010, h - 0.020), (r, h - 0.013), (r, h - 0.004), (r - 0.004, h), (r - 0.013, h - 0.002), (r - 0.016, h - 0.016), (0, h - 0.016)]
    return p


@prop("barrel", limit=1024, density=520, views={"detail": dict(az=-30, el=30, fov=34, at=(0, -0.1, 0.75), dist=1.1)})
def barrel(a):
    """200-litre steel drum: rolled chimes, two hoops, bungs, hazard diamond, rust bitten in at the seams."""
    a.mat("red", painted("7a261b", wear=0.7, rust=0.95, rough=0.50, dirt=0.65, splash=0.14))
    ob = geo.lathe(drum_profile(0.289, 0.90), 52, (False, False), 40)
    geo.dent(ob, [((0.20, -0.24, 0.16), 0.14, (-0.012, 0.016, 0)), ((-0.30, 0.02, 0.55), 0.12, (0.018, 0, 0)), ((0.1, 0.29, 0.74), 0.11, (0, -0.016, 0))])
    a.add(ob, "red", grain="z")
    a.box("red", (0.004, 0.0035, 0.84), (0.2795 * math.cos(2.4), 0.2795 * math.sin(2.4), 0.45), (0, 0, math.degrees(2.4)), r=0.001)
    for x, y, r in ((0.19, 0.06, 0.034), (-0.20, -0.05, 0.020)):
        a.lathe("zinc", [(0, 0), (r * 1.25, 0), (r * 1.25, 0.004), (r, 0.005), (r, 0.012), (r * 0.8, 0.013), (r * 0.78, 0.006), (0, 0.006)], (x, y, 0.884), n=20)
        a.box("zinc", (r * 1.5, 0.006, 0.006), (x, y, 0.893), (0, 0, 30), r=0.001)
    a.sheet(200, 200, [["poly", [[100, 4], [196, 100], [100, 196], [4, 100]], "c4511f", "1f1c1a", 5], ["poly", [[100, 40], [124, 84], [116, 108], [132, 96], [128, 126], [100, 146], [72, 126], [70, 100], [84, 108], [88, 70]], "1f1c1a"], ["text", 100, 164, "3", 22, "1f1c1a", "slab", "mm", 0]], (0.0, -0.279, 0.60), (0.20, 0.20), part=False, mats=("red",), wear=0.32, depth=0.02, wrap=0.279)
    a.text("SOLVENT 41-B", (0, -0.279, 0.40), 0.044, "c9c3b0", "cond", mats=("red",), wear=0.40, depth=0.02, wrap=0.279)
    a.sheet(300, 180, [["rows", 12, 60, 190, 8, 13, "3a3a38", 1.4], ["text", 150, 28, "WASTE MANIFEST", 22, "26262a", "cond", "mm", 0.4]], (0.0, 0.279, 0.62), (0.20, 0.12), B, part=False, mats=("red",), wear=0.22, depth=0.02, bg="b9b39f", wrap=0.279)


@prop("plastic_chemical_barrel", limit=1024, density=520, views={"detail": dict(az=-30, el=32, fov=34, at=(0.1, -0.1, 0.85), dist=1.1)})
def plastic_chemical_barrel(a):
    """Blue HDPE open-top drum: steel clamp ring with over-centre lever, moulded grips, dried overflow."""
    a.mat("hdpe", plastic("234a70", 0.46, wear=0.55, dirt=0.55, texture=0.7, splash=0.10))
    r, h = 0.278, 0.900
    prof = [(0, 0.012), (r - 0.05, 0.010), (r - 0.034, 0.0), (r - 0.016, 0.004), (r - 0.006, 0.026), (r, 0.060), (r, 0.255), (r + 0.008, 0.270), (r + 0.008, 0.300), (r, 0.315), (r, 0.585), (r + 0.008, 0.600), (r + 0.008, 0.630), (r, 0.645), (r, 0.800), (r - 0.012, 0.845), (r - 0.012, 0.880), (r + 0.006, 0.892), (r + 0.006, h + 0.012), (0, h + 0.012)]
    a.lathe("hdpe", prof, (0, 0, 0), n=48, angle=40)
    a.lathe("black", [(0, h + 0.020), (r - 0.060, h + 0.020), (r - 0.050, h + 0.030), (r - 0.034, h + 0.052), (r - 0.010, h + 0.058), (r + 0.011, h + 0.052), (r + 0.011, h + 0.022), (r - 0.02, h + 0.008)], (0, 0, 0), n=44, angle=40)
    for k in range(8):
        t = k * math.pi / 4
        a.box("black", (0.12, 0.010, 0.010), (0.13 * math.cos(t), 0.13 * math.sin(t), h + 0.022), (0, 0, math.degrees(t)), r=0.003)
    # Clamp ring: a channel round the rim with its lever lying back against it.
    rr = r + 0.0135
    ring = [(rr * math.cos(t), rr * math.sin(t), h + 0.020) for t in [0.16 + (2 * math.pi - 0.32) * k / 48 for k in range(49)]]
    a.add(geo.sweep(ring, [(-0.0065, -0.019), (0.004, -0.019), (0.0065, -0.013), (0.0065, 0.027), (0.004, 0.033), (-0.0065, 0.033)], up=U), "zinc")
    lever = [((rr + 0.009) * math.cos(t), (rr + 0.009) * math.sin(t), h + 0.026) for t in [-0.20 + 0.085 * k for k in range(9)]]
    a.add(geo.sweep(lever, geo.rrect(0.005, 0.020, 0.002), up=U), "zinc")
    for t in (-0.17, 0.15):
        a.box("zinc", (0.012, 0.036, 0.030), ((rr + 0.0065) * math.cos(t), (rr + 0.0065) * math.sin(t), h + 0.026), (0, 0, math.degrees(t)), r=0.003)
    a.cyl("steel", 0.004, 0.034, ((rr + 0.010) * math.cos(-0.17), (rr + 0.010) * math.sin(-0.17), h + 0.026), n=10)
    for s in (-1, 1):
        for q in range(3):
            a.box("hdpe", (0.014, 0.11, 0.012), (s * (r - 0.004), 0, 0.745 + q * 0.018), r=0.004, seg=2)
    a.sheet(240, 300, [["box", 0, 0, 240, 300, "c9c3ae"], ["box", 0, 0, 240, 46, "a6251c"], ["text", 120, 24, "CORROSIVE", 26, "e2dcc8", "cond", "mm", 0.5], ["poly", [[120, 62], [176, 118], [120, 174], [64, 118]], "e0d9c4", "1c1c1c", 4], ["poly", [[84, 108], [112, 98], [116, 106], [92, 118]], "1c1c1c"], ["poly", [[156, 108], [128, 98], [124, 106], [148, 118]], "1c1c1c"], ["box", 92, 130, 56, 8, "1c1c1c"], ["rows", 20, 196, 190, 6, 14, "4a4a46", 1.4], ["text", 120, 286, "UN 1830", 18, "1c1c1c", "slab", "mm", 0]],
            (0, -0.278, 0.455), (0.20, 0.25), part=False, mats=("hdpe",), wear=0.28, depth=0.02, wrap=0.278)
    a.text("HX-ACID 50", (0, 0.278, 0.455), 0.050, "c8c8c0", "cond", B, mats=("hdpe",), wear=0.36, depth=0.02, wrap=0.278)


@prop("propane_cylinder", limit=1024, density=800, views={"detail": dict(az=-30, el=28, fov=32, at=(0, 0, 0.62), dist=0.8)})
def propane_cylinder(a):
    """Forklift-size gas bottle: foot ring, girth weld, guard collar with hand slots, brass valve."""
    a.mat("shell", painted("8a2a1d", wear=0.65, rust=0.65, rough=0.45, dirt=0.55, splash=0.08))
    r, z0, z1 = 0.1595, 0.030, 0.570
    prof = [(0, z0)]
    for k in range(1, 9):
        t = math.pi / 2 * k / 8
        prof.append((r * math.sin(t) ** 0.8, z0 + 0.09 * (1 - math.cos(t))))
    top = [(q, z1 - (z - z0)) for q, z in prof[::-1]]
    a.lathe("shell", prof + [(r, 0.295), (r + 0.0035, 0.298), (r + 0.0035, 0.306), (r, 0.309)] + top, (0, 0, 0), n=40, angle=50)
    a.lathe("shell", [(0.142, 0.0), (0.158, 0.0), (0.159, 0.004), (0.148, 0.008), (0.145, 0.075), (0.140, 0.075), (0.140, 0.003), (0.142, 0.0)], (0, 0, 0), n=36)
    for k in range(4):
        a.cyl("void", 0.011, 0.004, (0.145 * math.cos(0.8 + k * 1.57), 0.145 * math.sin(0.8 + k * 1.57), 0.04), (math.cos(0.8 + k * 1.57), math.sin(0.8 + k * 1.57), 0), 12, bevel=0)
    # Collar: rolled band, open at the valve, with two hand slots.
    zc0, zc1 = 0.553, 0.722
    g0, g1 = math.radians(-60), math.radians(240)
    stops = [-60, -51, -42] + [-42 + 10 * k for k in range(1, 8)] + [38, 50, 62] + [62 + 8 * k for k in range(1, 7)] + [118, 130, 142] + [142 + 10 * k for k in range(1, 8)] + [222, 231, 240]
    ob = geo.grid_skin([[(0.105 * math.cos(math.radians(g)), 0.105 * math.sin(math.radians(g)), z) for g in stops] for z in (zc0, zc0 + 0.085, zc1 - 0.034, zc1)], False)
    slots = ((-42, 38), (62, 118), (142, 222))
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    gone = []
    for f in bm.faces:
        c = f.calc_center_median()
        g = math.degrees(math.atan2(c.y, c.x))
        g += 360 if g < -60 else 0
        if zc0 + 0.085 < c.z < zc1 - 0.034 and any(p < g < q for p, q in slots):
            gone.append(f)
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.0034, "offset": 0}))
    a.add(geo.smooth(ob, 40), "shell")
    rim = [(0.105 * math.cos(g0 + (g1 - g0) * k / 32), 0.105 * math.sin(g0 + (g1 - g0) * k / 32), zc1 + 0.002) for k in range(33)]
    a.tube("shell", rim, 0.0068, 8)
    a.lathe("brass", [(0, 0), (0.021, 0), (0.021, 0.012), (0.013, 0.016), (0.013, 0.050), (0.017, 0.054), (0.017, 0.072), (0.008, 0.078), (0, 0.078)], (0, 0, 0.566), n=18)
    a.lathe("brass", [(0, 0), (0.010, 0), (0.010, 0.030), (0.0135, 0.031), (0.0135, 0.046), (0.0075, 0.047), (0, 0.044)], (0, -0.010, 0.604), F, 16)
    P.handwheel(a, "black", (0, 0, 0.640), U, 0.026, 0.020, 5)
    a.lathe("zinc", [(0, 0), (0.007, 0), (0.007, 0.022), (0, 0.024)], (0.010, 0.0, 0.612), (1, 0, 0), 10)
    a.text("PROPANE 14 KG", (0, -0.1595, 0.385), 0.030, "d0cab6", "cond", mats=("shell",), wear=0.34, depth=0.012, wrap=0.1595)
    a.sheet(100, 100, [["poly", [[50, 3], [97, 50], [50, 97], [3, 50]], "a3251c", "d8d2c0", 3], ["poly", [[50, 22], [63, 46], [58, 58], [67, 52], [64, 68], [50, 78], [36, 68], [35, 54], [42, 58], [44, 38]], "d8d2c0"]], (0.0, -0.1595, 0.235), (0.095, 0.095), part=False, mats=("shell",), wear=0.28, depth=0.012, wrap=0.1595)


@prop("trash_can", limit=1024, density=560, views={"open": dict(az=-30, el=26), "detail": dict(az=-30, el=24, fov=34, at=(0, -0.1, 0.8), dist=1.1)})
def trash_can(a):
    """Galvanised dustbin: pressed flutes, drop handles, dished lid over a split liner."""
    a.mat("galv", bare("888b89", 0.48, rust=0.42, dirt=0.6, brushed=0.0, splash=0.12))
    a.mat("liner", film("1c1d1e", 0.32, 0.45))
    n, rings = 84, []
    for z, r, f in ((0.0, 0.208, 0), (0.004, 0.212, 0), (0.045, 0.214, 0), (0.050, 0.209, 0), (0.095, 0.214, 0), (0.125, 0.219, 1), (0.40, 0.234, 1), (0.60, 0.245, 1), (0.63, 0.248, 0), (0.745, 0.254, 0), (0.752, 0.260, 0), (0.775, 0.260, 0), (0.782, 0.254, 0), (0.850, 0.258, 0), (0.858, 0.266, 0), (0.868, 0.262, 0), (0.862, 0.252, 0), (0.60, 0.240, 0), (0.30, 0.224, 0)):
        rings.append([((r + f * 0.0055 * math.cos(21 * t)) * math.cos(t), (r + f * 0.0055 * math.cos(21 * t)) * math.sin(t), z) for t in [2 * math.pi * k / n for k in range(n)]])
    a.add(geo.smooth(geo.grid_skin(rings, True, (True, True)), 32), "galv", grain="z")
    for s in (-1, 1):
        for dz in (0,):
            a.box("galv", (0.012, 0.060, 0.044), (s * 0.258, 0, 0.700), r=0.005)
            a.tube("steel", geo.fillet([(s * 0.262, -0.050, 0.706), (s * 0.295, -0.060, 0.655), (s * 0.295, 0.060, 0.655), (s * 0.262, 0.050, 0.706)], 0.020, 4), 0.0050, 9)
    lz = 0.856
    ob = geo.lathe([(0.2755, lz - 0.016), (0.2835, lz - 0.014), (0.284, lz + 0.004), (0.268, lz + 0.012), (0.20, lz + 0.030), (0.10, lz + 0.048), (0.045, lz + 0.054), (0, lz + 0.054)], 48, (False, False), 40)
    geo.dent(ob, [((0.12, -0.12, lz + 0.04), 0.10, (0, 0, -0.016))])
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.0015, "offset": -1}))
    a.add(geo.smooth(ob, 40), "galv", node="Lid")
    a.tube("galv", geo.fillet([(-0.052, 0, lz + 0.048), (-0.044, 0, lz + 0.090), (0.044, 0, lz + 0.090), (0.052, 0, lz + 0.048)], 0.016, 5), 0.0078, 10, node="Lid")
    a.pivot("Lid", (0, 0.282, lz - 0.004))
    a.add(geo.smooth(geo.grid_skin([[(r * math.cos(t) * (1 + 0.06 * noise.noise(V((math.cos(t) * 3, math.sin(t) * 3, z * 9)))), r * math.sin(t) * (1 + 0.06 * noise.noise(V((math.sin(t) * 3, math.cos(t) * 3, z * 9)))), z + 0.02 * noise.noise(V((math.cos(t) * 4, math.sin(t) * 4, r * 8)))) for t in [2 * math.pi * k / 28 for k in range(28)]] for r, z in ((0.250, 0.80), (0.240, 0.74), (0.215, 0.70), (0.14, 0.72), (0.06, 0.70))], True, (False, True)), 70), "liner")
    P.can(a, "red", (0.06, -0.06, 0.725), 0.033, 0.12, (70, 0, 40))
    P.bottle(a, "pane_green", (-0.08, 0.04, 0.735), 0.033, 0.22, 0.36, "zinc", rot=(75, 0, 100))
    P.carton(a, (0.12, 0.08, 0.10), (-0.03, -0.11, 0.70), 24)


@prop("trash_bags", limit=1024, density=520, views={"detail": dict(az=-30, el=26, fov=36, at=(0.05, -0.1, 0.25), dist=1.4)})
def trash_bags(a):
    """Heap of knotted refuse sacks, one torn."""
    a.mat("black", film("1a1b1c", 0.27, 0.45))
    a.mat("blue", film("27405a", 0.30, 0.45))
    for x, y, z, r, h, rot, m, s in ((-0.275, 0.02, 0.0, 0.290, 0.50, (0, 0, 0), "black", 1), (0.21, 0.075, 0.0, 0.265, 0.44, (0, 0, 60), "black", 2), (0.515, -0.07, 0.0, 0.225, 0.35, (0, 0, 150), "blue", 3), (0.02, -0.29, 0.0, 0.225, 0.32, (0, 0, 210), "black", 4), (0.06, 0.02, 0.265, 0.215, 0.285, (9, -8, 30), "black", 5)):
        K.bag(a, m, r, h, (x, y, z), rot, s)
    P.can(a, "zinc", (0.30, -0.385, 0.036), 0.033, 0.11, (90, 0, 25))
    P.paper_stack(a, (-0.30, -0.40, 0.003), 0.15, 0.21, 0.0, 30, 2, 1)


@prop("garbage_pile", views={"detail": dict(az=-30, el=28, fov=38, at=(0, -0.2, 0.3), dist=2.2)}, density=430)
def garbage_pile(a):
    """Fly-tipped heap: sacks, sodden cartons, a split pallet, broken shelving and bottles."""
    a.mat("black", film("1a1b1c", 0.27, 0.5))
    a.mat("blue", film("27405a", 0.30, 0.5))
    a.mat("clearbag", film("a9a99e", 0.34, 0.6))
    a.mat("wet", paper("7d6243", 0.85, 0.9))
    a.mat("deal", wood("9a7a50", "5e4124", 0.0, wear=0.7, dirt=0.8, grey=0.6))
    for x, y, z, r, h, rot, m, s in ((-0.52, 0.10, 0.0, 0.31, 0.52, (0, 0, 0), "black", 1), (0.08, 0.36, 0.0, 0.32, 0.55, (0, 0, 60), "black", 2), (0.62, 0.22, 0.0, 0.28, 0.44, (0, 0, 130), "blue", 3), (-0.22, -0.34, 0.0, 0.27, 0.40, (0, 0, 210), "black", 4), (0.42, -0.36, 0.0, 0.25, 0.36, (0, 0, 20), "clearbag", 6), (-0.16, 0.10, 0.40, 0.27, 0.42, (7, -10, 30), "black", 5), (0.34, 0.06, 0.34, 0.25, 0.36, (-6, 12, 300), "blue", 8)):
        K.bag(a, m, r, h, (x, y, z), rot, s)
    for size, at, rot, s in (((0.42, 0.34, 0.26), (0.06, -0.50, 0.125), (3, -3, 18), 2), ((0.34, 0.30, 0.22), (-0.66, -0.36, 0.105), (-4, 5, -25), 7), ((0.36, 0.26, 0.20), (0.06, 0.08, 0.80), (14, 9, 40), 11)):
        box = geo.ripple(geo.Soft(size, 0.006, (-0.004, -0.005, -0.014), 0.012, 0.007, s, 0.03).mesh((12, 10, 8)), 0.007, 7, s)
        with a.frame(at, rot):
            a.add(box, "wet")
            w, d, h = size
            for q in (-1, 1):
                a.add(geo.ripple(geo.Soft((w * 0.98, d * 0.49, 0.004), 0.0015, lump=0.004, seed=s + q).mesh((10, 5, 1)), 0.004, 8, s), "wet", (0, q * d * 0.485, h / 2 + 0.026 + 0.012 * q), (q * (18 if q > 0 else 9), 0, 0))
    P.plank(a, "deal", (-0.93, -0.14, 0.05), (0.14, 0.02, 0.60), 0.10, 0.020, bow=0.01, rough=0.004)
    P.plank(a, "deal", (0.90, -0.50, 0.03), (0.30, 0.50, 0.56), 0.09, 0.020, rough=0.004)
    P.plank(a, "deal", (-0.86, -0.56, 0.015), (0.20, -0.74, 0.02), 0.12, 0.020, rough=0.004)
    a.add(geo.rounded_box((0.62, 0.34, 0.018), 0.002, 1), "ivory", (0.80, -0.16, 0.235), (62, 0, 58))
    P.bottle(a, "pane_green", (0.14, -0.79, 0.035), 0.034, 0.24, 0.36, "zinc", rot=(90, 0, 70))
    P.bottle(a, "white", (-0.46, -0.76, 0.04), 0.042, 0.23, 0.36, "red", rot=(88, 0, -30), label="4d6b8a")
    for x, y, r, m in ((0.50, -0.70, 20, "zinc"), (0.62, -0.58, 110, "red"), (-0.10, -0.80, -40, "zinc")):
        P.can(a, m, (x, y, 0.033), 0.033, 0.11, (90, 0, r))
    P.paper_stack(a, (0.40, -0.60, 0.002), 0.21, 0.29, 0.0, 40, 1, 2)


@prop("dumpster", views={"open": dict(az=-30, el=24), "detail": dict(az=-40, el=14, fov=36, at=(0.4, -0.5, 0.7), dist=2.0)})
def dumpster(a):
    """Front-load skip: ribbed steel hopper, fork pockets, two rotomoulded lids, castors, overflowing sacks."""
    a.mat("shell", painted("414b36", wear=0.6, rust=0.9, rough=0.55, dirt=0.75, splash=0.35))
    a.mat("lid", plastic("26282a", 0.58, wear=0.6, dirt=0.65, texture=0.8))
    a.mat("black", film("1a1b1c", 0.27, 0.5))
    z0, zf, zb = 0.155, 1.135, 1.300
    yf, yb, yt = -0.440, 0.520, -0.505
    w = 0.880
    # Side profile: front wall leans out, rear stands upright, top slopes forward.
    side = [(yf, z0), (yb, z0), (yb, zb), (yt, zf)]
    for s in (-1, 1):
        P.prism(a, "shell", side, s * w - 0.002, s * w + 0.002, r=0.001)
        for y0 in (-0.22, 0.05, 0.32):
            zt = zf + (zb - zf) * (y0 - yt) / (yb - yt)
            a.slab("shell", s * (w + 0.0155) - 0.0135, s * (w + 0.0155) + 0.0135, y0 - 0.028, y0 + 0.028, z0 + 0.02, zt - 0.05, 0.005)
        # Fork pocket.
        for zz in (0.60, 0.78):
            a.slab("shell", s * (w + 0.035) - 0.035, s * (w + 0.035) + 0.035, -0.46, 0.46, zz - 0.004, zz + 0.004, 0.001)
        a.slab("shell", s * (w + 0.072) - 0.004, s * (w + 0.072) + 0.004, -0.46, 0.46, 0.596, 0.784, 0.002)
        a.slab("void", s * (w + 0.036) - 0.032, s * (w + 0.036) + 0.032, -0.455, -0.453, 0.604, 0.776, 0, texel=0.4)
    n = V((0, -(zf - z0), yt - yf)).normalized()
    f, R = P.fr((0, (yf + yt) / 2, (z0 + zf) / 2), n)
    L = math.hypot(zf - z0, yt - yf)
    a.add(geo.rounded_box((2 * w, L, 0.004), 0.001, 1), "shell", f(0, 0, 0), R)
    for k in range(5):
        a.add(geo.rounded_box((0.060, L - 0.12, 0.022), 0.005, 1), "shell", f(-0.68 + k * 0.34, 0.0, 0.012), R)
    a.slab("shell", -w, w, yb - 0.004, yb, z0, zb, 0.001)
    for k in range(4):
        a.slab("shell", -0.60 + k * 0.40 - 0.028, -0.60 + k * 0.40 + 0.028, yb, yb + 0.022, z0 + 0.04, zb - 0.06, 0.004)
    a.slab("shell", -w, w, yf, yb, z0 - 0.004, z0 + 0.002, 0.001)
    # Rolled top rail.
    top = [(-w, yt, zf), (w, yt, zf), (w, yb, zb), (-w, yb, zb)]
    a.add(geo.sweep(top, geo.rrect(0.050, 0.050, 0.010, 2), True, up=U), "shell")
    for sx in (-0.70, 0.70):
        a.slab("shell", sx - 0.08, sx + 0.08, yf + 0.02, yb - 0.02, 0.135, z0, 0.004)
        for sy, g in ((-0.32, 20), (0.36, 150)):
            P.caster(a, (sx, sy, 0.137), 0.061, 0.046, g, hub="iron", steel="steel")
    # Lids: ribbed skins hinged along the back.
    rod = (0, yb + 0.022, zb + 0.012)
    a.rod("steel", (-w - 0.01, rod[1], rod[2]), (w + 0.01, rod[1], rod[2]), 0.0095, 12)
    slope = math.atan2(zf - zb, yt - yb)
    for node, x0, x1 in (("LidL", -w - 0.012, -0.006), ("LidR", 0.006, w + 0.012)):
        cx, lw = (x0 + x1) / 2, x1 - x0
        d = math.hypot(yb - yt, zb - zf) + 0.055
        q = Matrix.Rotation(math.atan2(zb - zf, yb - yt), 3, "X")
        o = V(rod)
        g = lambda x, y, z: o + q @ V((x, y, z))
        K.tub(a, "lid", [(lw - 0.030, d - 0.030, 0.030, 0.010), (lw - 0.008, d - 0.008, 0.035, -0.004), (lw, d, 0.038, -0.004), (lw, d, 0.038, 0.010), (lw - 0.018, d - 0.018, 0.034, 0.022), (lw - 0.070, d - 0.070, 0.030, 0.024)], g(cx, -d / 2 + 0.012, 0.014), q, node=node)
        for k in range(3):
            a.add(geo.Soft((lw * 0.19, d - 0.20, 0.034), 0.014, (0, 0, 0.004)).mesh((5, 8, 3)), "lid", g(cx - lw * 0.28 + k * lw * 0.28, -d / 2 + 0.01, 0.040), q, node=node)
        for k in (-1, 1):
            a.cyl("lid", 0.020, 0.09, g(cx + k * lw * 0.32, 0, 0), (1, 0, 0), 14, node=node)
        a.pivot(node, (cx, rod[1], rod[2]))
    for x, y, z, r, h, m, s in ((-0.50, 0.10, 0.60, 0.28, 0.50, "black", 1), (0.06, 0.14, 0.62, 0.28, 0.50, "black", 3), (0.53, 0.10, 0.58, 0.28, 0.46, "black", 4), (-0.20, -0.14, 0.58, 0.22, 0.40, "black", 6)):
        K.bag(a, m, r, h, (x, y, z), (0, 0, s * 70), s, n=24, m=12)
    P.carton(a, (0.40, 0.30, 0.22), (0.36, -0.24, 0.72), 20)
    a.slab("void", -w + 0.01, w - 0.01, yf + 0.02, yb - 0.01, 0.56, 0.565, 0, texel=0.3)
    a.text("BAYOU SANITATION", (0, (yf + yt) / 2 - 0.024, 0.86), 0.085, "bdb9a6", "cond", tuple(n), (0, 0, 1), mats=("shell",), wear=0.42, depth=0.06)
    a.text("NO DUMPING  UNIT 117", (0, (yf + yt) / 2 - 0.010, 0.50), 0.045, "bdb9a6", "cond", tuple(n), (0, 0, 1), mats=("shell",), wear=0.44, depth=0.06)


@prop("biohazard_bin", limit=1024, density=620, views={"open": dict(az=-30, el=26), "detail": dict(az=-25, el=14, fov=34, at=(0, -0.3, 0.6), dist=1.1)})
def biohazard_bin(a):
    """Wheeled clinical-waste bin: moulded body, pedal linkage, red liner and trefoil."""
    a.mat("body", plastic("a67f1e", 0.45, wear=0.55, dirt=0.55, texture=0.6, splash=0.10))
    a.mat("lid", plastic("8f2219", 0.42, wear=0.5, dirt=0.5, texture=0.6))
    a.mat("liner", film("8a241c", 0.32, 0.3))
    K.tub(a, "body", [(0.400, 0.430, 0.040, 0.045, 0, -0.02), (0.420, 0.450, 0.045, 0.055, 0, -0.02), (0.462, 0.505, 0.048, 0.600, 0, -0.010), (0.470, 0.512, 0.050, 0.790, 0, -0.008), (0.512, 0.556, 0.056, 0.800, 0, -0.005), (0.516, 0.560, 0.056, 0.828, 0, -0.005), (0.478, 0.520, 0.050, 0.830, 0, -0.005), (0.458, 0.500, 0.048, 0.780, 0, -0.008), (0.410, 0.440, 0.040, 0.075, 0, -0.02)], n=5)
    n = "Lid"
    K.tub(a, "lid", [(0.500, 0.545, 0.050, 0.866, 0, -0.005), (0.520, 0.564, 0.056, 0.833, 0, -0.005), (0.538, 0.590, 0.060, 0.833, 0, -0.008), (0.540, 0.592, 0.060, 0.858, 0, -0.008), (0.515, 0.560, 0.056, 0.898, 0, -0.008), (0.420, 0.450, 0.050, 0.920, 0, -0.005), (0.30, 0.33, 0.040, 0.924, 0, -0.005)], n=5, node=n)
    a.add(geo.rounded_box((0.17, 0.030, 0.026), 0.008, 3), "lid", (0, -0.318, 0.858), node=n)
    a.pivot(n, (0, 0.288, 0.838))
    for s in (-1, 1):
        a.box("lid", (0.05, 0.026, 0.040), (s * 0.15, 0.288, 0.840), r=0.008, seg=2, node=n)
        a.cyl("black", 0.0085, 0.12, (s * 0.15, 0.290, 0.838), (1, 0, 0), 12)
    # Axle, wheels, pedal and lift rod.
    for s in (-1, 1):
        P.tyre(a, (s * 0.222, 0.205, 0.078), (s, 0, 0), 0.078, 0.040, 0.60, hub="gray", style="slick", n=28, dish=0.35, nuts=0)
        a.box("body", (0.05, 0.10, 0.07), (s * 0.165, 0.19, 0.075), r=0.010, seg=2)
        a.box("rubber", (0.06, 0.07, 0.045), (s * 0.15, -0.17, 0.0225), r=0.010, seg=2)
    a.rod("steel", (-0.22, 0.205, 0.078), (0.22, 0.205, 0.078), 0.008, 10)
    a.add(geo.sweep(geo.fillet([(0.06, -0.12, 0.058), (0.06, -0.318, 0.050), (-0.06, -0.318, 0.050), (-0.06, -0.12, 0.058)], 0.02, 4), geo.circle(0.0055, 8)), "steel")
    a.add(geo.rounded_box((0.115, 0.050, 0.013), 0.004, 2), "rubber", (0, -0.314, 0.056), (6, 0, 0))
    for k in range(5):
        a.box("rubber", (0.100, 0.003, 0.003), (0, -0.330 + k * 0.009, 0.0635 + k * 0.0008), r=0.001, seg=1, texel=0.6)
    a.rod("steel", (0.0, 0.258, 0.06), (0.0, 0.285, 0.80), 0.005, 8)
    K.bag(a, "liner", 0.175, 0.40, (0.0, -0.01, 0.44), (0, 0, 40), 4, squash=(0.95, 1.05), tie="yellow")
    arcs = []
    cx, cy, q = 100, 92, 46
    for k in range(3):
        t = math.radians(-90 + 120 * k)
        x, y = cx + math.cos(t) * 30, cy + math.sin(t) * 30
        ring = [[x + math.cos(t + math.pi + s) * 30, y + math.sin(t + math.pi + s) * 30] for s in [math.radians(34 + 292 * i / 22) for i in range(23)]]
        arcs.append(["line", ring, "1a1816", 11])
    arcs += [["disc", cx, cy, 13, "a67f1e"], ["disc", cx, cy, 8, "1a1816"], ["line", [[cx + math.cos(u) * 27, cy + math.sin(u) * 27] for u in [2 * math.pi * i / 30 for i in range(31)]], "1a1816", 5]]
    a.sheet(200, 190, arcs, (0, -0.258, 0.540), (0.25, 0.2375), part=False, mats=("body",), wear=0.28, depth=0.05)
    a.text("BIOHAZARD", (0, -0.252, 0.370), 0.050, "1a1816", "slab", mats=("body",), wear=0.32, depth=0.05)
    a.text("INCINERATE ONLY", (0, -0.248, 0.300), 0.026, "1a1816", "cond", mats=("body",), wear=0.32, depth=0.05)


# ---------------------------------------------------------------- freight

def stacked(a, at, nx, ny, nz, size, gap=0.006, mat="card", skip=(), mark=None):
    """A block of plain cartons with tape, cheap enough for a full rack."""
    w, d, h = size
    for k in range(nz):
        for i in range(nx):
            for j in range(ny):
                if (i, j, k) in skip:
                    continue
                x = at[0] + (i - (nx - 1) / 2) * (w + gap) + a.rng.uniform(-0.004, 0.004)
                y = at[1] + (j - (ny - 1) / 2) * (d + gap) + a.rng.uniform(-0.004, 0.004)
                z = at[2] + k * (h + 0.001) + h / 2
                t = a.rng.uniform(-1.2, 1.2)
                a.box(mat, (w, d, h), (x, y, z), (0, 0, t), r=0.005, seg=1)
                if mark and j == 0 and a.rng.random() < 0.8:
                    a.text(mark, (x, y - d / 2 - 0.001, z + h * 0.1), h * 0.16, "33291f", "cond", mats=(mat,), wear=0.28, depth=0.01, alpha=0.8)


@prop("rack_pallet", views={"front": dict(az=-28, el=6), "detail": dict(az=-30, el=4, fov=40, at=(-0.6, -0.5, 1.9), dist=2.6)}, density=300)
def rack_pallet(a):
    """Three-level pallet racking: slotted posts, braced frames, box beams on hooks, mixed loads."""
    from assets.crates import pallet_body
    a.mat("post", painted("2d4560", wear=0.55, rust=0.35, rough=0.5, dirt=0.55))
    a.mat("beam", painted("a3611c", wear=0.6, rust=0.35, rough=0.5, dirt=0.55))
    a.mat("deal", wood("a58254", "6a4827", 0.0, wear=0.6, dirt=0.7, grey=0.4))
    a.mat("wrap", film("a9aba4", 0.26, 0.35))
    a.mat("tarp", fabric("4a5238", weave=0.003, wear=0.4, dirt=0.6, stain=0.5, fuzz=0.3), 0.004)
    H = 4.45
    for s in (-1, 1):
        x = s * 1.400
        for y in (-0.500, 0.500):
            sec = [(-0.045, -0.035), (0.045, -0.035), (0.045, 0.035), (0.022, 0.035), (0.022, 0.028), (0.038, 0.028), (0.038, -0.028), (-0.038, -0.028), (-0.038, 0.028), (-0.022, 0.028), (-0.022, 0.035), (-0.045, 0.035)]
            a.add(geo.sweep([(x, y, 0.006), (x, y, H)], [(px * 1.0, py * (1 if y > 0 else 1)) for px, py in sec], up=(0, 1, 0)), "post", grain="z")
            a.slab("post", x - 0.050, x + 0.050, y - 0.050, y + 0.050, 0, 0.006, 0.001)
            f, R = P.fr((x, y + (-0.0352 if y < 0 else 0.0352), 0), (0, math.copysign(1, y), 0))
            for k in range(int(H / 0.075) - 1):
                for dx in (-0.020, 0.020):
                    a.add(geo.rounded_box((0.011, 0.024, 0.0008), 0), "void", f(dx, 0.08 + k * 0.075, 0.0002), R, texel=0.3)
        for k in range(6):
            z0 = 0.20 + k * 0.70
            a.bar("post", (x, -0.46, z0), (x, 0.46, z0), 0.030, 0.030, 0.003)
            if k < 5:
                y0 = -0.46 if k % 2 else 0.46
                a.bar("post", (x, y0, z0 + 0.03), (x, -y0, z0 + 0.67), 0.026, 0.026, 0.003, up=(1, 0, 0))
    for lv, z in enumerate((1.50, 2.95)):
        for y in (-0.505, 0.505):
            a.slab("beam", -1.350, 1.350, y - 0.024, y + 0.024, z - 0.11, z, 0.004)
            for s in (-1, 1):
                a.slab("beam", s * 1.366 - 0.018, s * 1.366 + 0.018, y - 0.040, y + 0.040, z - 0.155, z + 0.040, 0.003)
        for x in (-0.60, 0.60):
            a.bar("zinc", (x, -0.48, z - 0.015), (x, 0.48, z - 0.015), 0.05, 0.028, 0.002)
        a.text("MAX 2200 KG / PAIR", (0.0, -0.529, z - 0.055), 0.046, "d8d2c0", "cond", mats=("beam",), wear=0.3)
    # Loads.
    for lx, z in ((-0.66, 0.0), (0.66, 0.0), (-0.66, 1.50), (0.66, 1.50), (-0.64, 2.95), (0.67, 2.95)):
        pallet_body(a, 0.132, "deal", z=z, at=(lx, 0), turn=a.rng.uniform(-1.5, 1.5), lite=True)
    stacked(a, (-0.66, 0, 0.133), 3, 2, 3, (0.385, 0.47, 0.34), mark="HX-40")
    a.add(geo.Soft((1.14, 0.95, 0.86), 0.06, (0.015, 0.015, 0.05), 0, 0.05, 3, 0.02, 0.02).mesh((18, 14, 12)), "tarp", (0.66, 0, 0.57))
    for y in (-0.22, 0.22):
        K.band(a, "webbing", [(0.085, y, 0.14), (0.065, y, 1.00), (1.255, y, 1.00), (1.235, y, 0.14)], 0.045, 0.002, normal_from=(0.66, y, 0.5))
    stacked(a, (-0.66, 0, 1.633), 2, 2, 2, (0.56, 0.46, 0.46), skip=((1, 0, 1),), mark="FILTERS")
    stacked(a, (0.66, 0, 1.633), 3, 3, 4, (0.37, 0.31, 0.25), mark="SALINE")
    for k in range(5):
        for j in range(5):
            P.plank(a, "deal", (-1.22, -0.36 + j * 0.18, 3.11 + k * 0.052), (-0.06, -0.36 + j * 0.18, 3.11 + k * 0.052), 0.165, 0.047, seg=2)
    for x in (-1.0, -0.28):
        K.band(a, "steel", [(x, -0.455, 3.09), (x, -0.455, 3.345), (x, 0.455, 3.345), (x, 0.455, 3.09)], normal_from=(x, 0, 3.2))
    stacked(a, (0.67, 0, 3.083), 2, 2, 3, (0.54, 0.46, 0.46), skip=((0, 1, 2),), mark="HELIX")


@prop("shipping_container", views={"front": dict(az=-32, el=10), "back": dict(az=150, el=14), "detail": dict(az=-18, el=2, fov=40, at=(0.2, -3.0, 1.3), dist=3.0)}, density=230, limit=2048)
def shipping_container(a):
    """Twenty-foot ISO box: trapezoidal side sheets, corner castings, locking bars and cams, faded livery."""
    a.mat("red", painted("6e2a1e", wear=0.6, rust=1.0, rough=0.58, dirt=0.7, splash=0.5, chip_scale=0.5))
    a.mat("rail", painted("672619", wear=0.8, rust=1.0, rough=0.6, dirt=0.75, splash=0.4, chip_scale=0.6))
    X, Y, Z = 1.219, 3.029, 2.591
    cz = (0.118, 0.178, 0.162)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for z in (cz[0] / 2, Z - cz[0] / 2):
                c = (sx * (X - cz[2] / 2), sy * (Y - cz[1] / 2), z)
                a.box("rail", (cz[2], cz[1], cz[0]), c, r=0.008, seg=2)
                a.add(geo.plate(geo.rrect(0.060, 0.076, 0.028), 0.001), "void", (sx * (X + 0.0004), c[1], z), geo.aim((sx, 0, 0)), texel=0.4)
                a.add(geo.plate(geo.rrect(0.064, 0.076, 0.028), 0.001), "void", (c[0], sy * (Y + 0.0004), z), geo.aim((0, sy, 0)), texel=0.4)
            a.add(geo.plate(geo.rrect(0.060, 0.110, 0.028), 0.001), "void", (sx * (X - cz[2] / 2), sy * (Y - cz[1] / 2), Z + 0.0004), geo.aim(U), texel=0.4)
            # Posts.
            a.slab("rail", sx * (X - 0.048) - 0.044, sx * (X - 0.048) + 0.044, sy * (Y - 0.060) - 0.055, sy * (Y - 0.060) + 0.055, cz[0], Z - cz[0], 0.006, 2)
        a.slab("rail", sx * (X - 0.034) - 0.030, sx * (X - 0.034) + 0.030, -Y + 0.17, Y - 0.17, 0.020, 0.165, 0.005)
        a.slab("rail", sx * (X - 0.034) - 0.030, sx * (X - 0.034) + 0.030, -Y + 0.17, Y - 0.17, Z - 0.085, Z - 0.015, 0.005)
        for y0 in (-1.02, 1.02):
            a.add(geo.plate(geo.rrect(0.36, 0.115, 0.006), 0.001), "void", (sx * (X - 0.0036), y0, 0.092), geo.aim((sx, 0, 0)), texel=0.4)
        pts = [(sx * (X - 0.012 + out), y) for y, out in corrugate_side()]
        K.strip(a, "red", pts, 0.165, Z - 0.085, flip=sx < 0)
        # Vents, lashing rings and placards.
        a.box("rail", (0.026, 0.20, 0.09), (sx * (X - 0.0145), 2.42, 2.30), r=0.008)
        for k in range(4):
            a.add(geo.rounded_box((0.17, 0.006, 0.001), 0), "void", (sx * (X - 0.0009), 2.42, 2.272 + k * 0.018), geo.aim((sx, 0, 0)), texel=0.4)
    # Roof, floor, nose wall.
    roof = [(y, -0.014 + 0.4 * o) for y, o in corrugate_side(0.209, 0.030, 0.10)]
    ob = geo.grid_skin([[(x, y, Z - 0.030 + o) for y, o in roof] for x in (-X + 0.06, X - 0.06)], False)
    if ob.data.polygons[0].normal.z < 0:
        ob.data.flip_normals()
    a.add(geo.smooth(ob, 28), "red", texel=0.8)
    K.strip(a, "red", [(x, Y - 0.052 + o) for x, o in K.corrugation(2.26, 0.25, 0.045, 0.085, 0.030)], 0.165, Z - 0.085, flip=True)
    for z in ((0.020, 0.165), (Z - 0.11, Z - 0.015)):
        a.slab("rail", -X + 0.16, X - 0.16, Y - 0.085, Y - 0.010, z[0], z[1], 0.005)
        a.slab("rail", -X + 0.16, X - 0.16, -Y + 0.010, -Y + 0.135, z[0] if z[0] < 1 else Z - 0.125, z[1], 0.005)
    # Doors.
    yd = -Y + 0.086
    z0, z1 = 0.178, Z - 0.134
    for s in (-1, 1):
        x0, x1 = (0.008, 1.118) if s > 0 else (-1.118, -0.008)
        cx = (x0 + x1) / 2
        loops = [(x0, x1)]
        a.add(geo.plate(geo.rrect(x1 - x0, z1 - z0, 0.006), 0.050, [geo.rrect(x1 - x0 - 0.13, (z1 - z0) / 3 - 0.06, 0.01, at=(0, (k - 1) * (z1 - z0) / 3)) for k in range(3)], 0.004, 2), "red", (cx, yd + 0.025, (z0 + z1) / 2), geo.aim(F))
        for k in range(3):
            zc = (z0 + z1) / 2 + (k - 1) * (z1 - z0) / 3
            prof = [(yy, zz) for zz, yy in ((-0.36, 0.030), (-0.25, 0.030), (-0.21, 0.006), (-0.06, 0.006), (-0.02, 0.030), (0.02, 0.030), (0.06, 0.006), (0.21, 0.006), (0.25, 0.030), (0.36, 0.030))]
            ob = geo.grid_skin([[(x, yd + yy, zc + zz) for yy, zz in prof] for x in (x0 + 0.06, x1 - 0.06)], False)
            if sum(p.normal.y for p in ob.data.polygons) > 0:
                ob.data.flip_normals()
            a.add(geo.smooth(ob, 28), "red")
        # Two locking bars per leaf with guides, cams and handles.
        for bx in (cx - 0.24 * 1, cx + 0.26):
            a.rod("zinc", (bx, yd - 0.030, 0.085), (bx, yd - 0.030, Z - 0.055), 0.0165, 14)
            for z in (0.34, 0.95, 1.70, 2.28):
                a.box("rail", (0.10, 0.034, 0.055), (bx, yd - 0.016, z), r=0.006)
                for k in (-1, 1):
                    a.bolt("steel", (bx + k * 0.038, yd - 0.033, z), F, 0.008, washer=False)
            for z in (0.092, Z - 0.062):
                a.box("steel", (0.075, 0.034, 0.045), (bx, yd - 0.030, z), r=0.008, seg=2)
                a.box("rail", (0.15, 0.030, 0.070), (bx, yd - 0.010, z), r=0.006)
            hz = 1.16 if bx < cx else 1.04
            d = 1 if bx < cx else -1
            a.add(geo.sweep(geo.fillet([(bx, yd - 0.042, hz), (bx + d * 0.06, yd - 0.056, hz), (bx + d * 0.40, yd - 0.056, hz - 0.015), (bx + d * 0.46, yd - 0.056, hz - 0.015)], 0.02, 3), geo.rrect(0.010, 0.030, 0.004, 2), up=U), "zinc")
            a.box("rail", (0.070, 0.030, 0.085), (bx + d * 0.40, yd - 0.018, hz - 0.015), r=0.006)
            if s > 0 and bx > cx:
                a.box("brass", (0.045, 0.022, 0.040), (bx + d * 0.40, yd - 0.076, hz - 0.075), r=0.005)
                a.tube("chrome", [(bx + d * 0.40 + 0.013 * math.cos(t), yd - 0.076, hz - 0.052 + 0.022 * math.sin(t)) for t in [math.pi * k / 8 for k in range(9)]], 0.004, 7)
        for z in (0.34, 0.95, 1.65, 2.25):
            a.box("rail", (0.075, 0.030, 0.10), (s * 1.125, yd - 0.002, z), r=0.006)
            a.cyl("steel", 0.013, 0.13, (s * 1.160, yd - 0.014, z), n=12)
        a.slab("rubber", x0 if s > 0 else x1 - 0.008, x0 + 0.008 if s > 0 else x1, yd - 0.010, yd + 0.012, z0, z1, 0.003, texel=0.6)
    # Livery.
    a.text("HXLU 204118 5", (0.565, yd + 0.003, 2.235), 0.062, "c9c3b2", "cond", mats=("red",), wear=0.36, depth=0.05)
    a.text("22G1", (0.565, yd + 0.003, 2.13), 0.050, "c9c3b2", "cond", mats=("red",), wear=0.36, depth=0.05)
    a.sheet(600, 620, [["text", 0, 30 + k * 66, t, 44, "c9c3b2", "cond", "lm", 0.5] for k, t in enumerate(("MAX GROSS   30 480 KG", "TARE               2 230 KG", "NET             28 250 KG", "CU CAP        33.2 CU M"))], (0.565, yd + 0.003, 1.48), (0.40, 0.413), part=False, mats=("red",), wear=0.38, depth=0.05)
    for s in (-1, 1):
        a.text("HALCYON", (s * (X - 0.012), 0.0, 1.50), 0.78, "c2bcab", "slab", (s, 0, 0), mats=("red",), wear=0.42, depth=0.07, track=2.0)
        a.text("HXLU 204118 5", (s * (X - 0.012), s * 2.20, 2.28), 0.12, "c9c3b2", "cond", (s, 0, 0), mats=("red",), wear=0.36, depth=0.07)
    a.sheet(600, 60, [["poly", [[k * 60, 0], [k * 60 + 30, 0], [k * 60 + 10, 60], [k * 60 - 20, 60]], "b08a22"] for k in range(11)], (0, -Y + 0.010, Z - 0.07), (2.0, 0.085), part=False, mats=("rail",), wear=0.40, depth=0.02)


def corrugate_side(pitch=0.278, depth=0.036, flat=0.110):
    return K.corrugation(2 * 3.029 - 0.23, pitch, depth, flat)


@prop("pipe_section", views={"detail": dict(az=-40, el=14, fov=36, at=(-1.3, -0.1, 0.62), dist=1.8)})
def pipe_section(a):
    """Flanged line pipe on two timber-faced cradles: mill stencil, end flange, sludge inside."""
    a.mat("pipe", painted("5b615f", wear=0.55, rust=0.95, rough=0.6, dirt=0.65))
    a.mat("cradle", painted("a07a1e", wear=0.6, rust=0.6, rough=0.55, dirt=0.6, splash=0.1))
    r, t, zc, L = 0.235, 0.012, 0.620, 1.520
    a.lathe("pipe", [(r - t, -L), (r, -L), (r, L), (r - t, L), (r - t, -L)], (0, 0, zc), (1, 0, 0), 48, texel=0.9)
    for s in (-1, 1):
        a.lathe("pipe", [(r - 0.001, L - 0.040), (r + 0.018, L - 0.034), (r + 0.026, L - 0.030), (0.289, L - 0.030), (0.289, L + 0.005), (0.286, L + 0.008), (r - t, L + 0.008), (r - t, L - 0.01)], (0, 0, zc), (s, 0, 0), 48)
        a.lathe("steel", [(r - t + 0.002, L + 0.008), (r + 0.010, L + 0.008), (r + 0.010, L + 0.011), (r - t + 0.002, L + 0.011)], (0, 0, zc), (s, 0, 0), 48, texel=0.7)
        for k in range(12):
            g = 2 * math.pi * k / 12
            c = V((s * (L + 0.0082), math.cos(g) * 0.266, zc + math.sin(g) * 0.266))
            if (k * 5 + s) % 7 == 0 or k in (2, 8):
                a.bolt("steel", c, (s, 0, 0), 0.013)
            else:
                a.cyl("void", 0.0115, 0.001, c, (s, 0, 0), 12, bevel=0, texel=0.5)
    for k in range(3):
        a.lathe("pipe", [(r - 0.001, -0.007), (r + 0.004, -0.003), (r + 0.004, 0.003), (r - 0.001, 0.007)], (-0.76 + k * 0.76, 0, zc), (1, 0, 0), 48, 60, texel=0.6)
    for x in (-0.82, 0.82):
        o = geo.fillet([(-0.280, 0.0), (0.280, 0.0), (0.280, 0.10), (0.235, 0.47)], 0.01, 2)
        arc = [((r + 0.020) * math.sin(q), zc - (r + 0.020) * math.cos(q)) for q in [math.radians(52 - 104 * k / 14) for k in range(15)]]
        prof = [(-0.280, 0.0), (0.280, 0.0), (0.280, 0.09)] + arc + [(-0.280, 0.09)]
        for s in (-1, 1):
            P.prism(a, "cradle", prof, x + s * 0.095 - 0.006, x + s * 0.095 + 0.006, r=0.0015)
        a.slab("cradle", x - 0.095, x + 0.095, -0.275, 0.275, 0.0, 0.010, 0.002)
        for s in (-1, 1):
            a.slab("cradle", x - 0.095, x + 0.095, s * 0.262 - 0.006, s * 0.262 + 0.006, 0.0, 0.10, 0.002)
        pad = [(x, (r + 0.010) * math.sin(q), zc - (r + 0.010) * math.cos(q)) for q in [math.radians(-50 + 100 * k / 14) for k in range(15)]]
        a.add(geo.sweep(pad, geo.rrect(0.16, 0.018, 0.003)), "rubber")
    a.text("API 5L  X52   508 x 12.7   HT 88214", (0, -r, zc + 0.02), 0.060, "c9c5b6", "cond", mats=("pipe",), wear=0.38, depth=0.06)
    a.text("EVERGLADES LATERAL 7", (0, r, zc + 0.02), 0.060, "c9c5b6", "cond", B, mats=("pipe",), wear=0.38, depth=0.06)


@prop("cable_spool", views={"detail": dict(az=-35, el=16, fov=36, at=(0.0, -0.2, 0.6), dist=1.7)})
def cable_spool(a):
    """Timber cable reel: boarded cheeks on tie rods, wound armoured cable, loose tail across the floor."""
    a.mat("deal", wood("9b7a4f", "634526", 0.0, wear=0.7, dirt=0.7, grey=0.45))
    a.mat("sheath", rubber("1c1c1c", 0.62, 0.5))
    R, zc, yc = 0.538, 0.545, 0.0
    cheek = geo.circle(R, 56)
    for s in (-1, 1):
        y = s * 0.300
        # Boards cut to the circle, then a second layer crossing them.
        for k in range(8):
            x0, x1 = -R + k * 2 * R / 8 + 0.0015, -R + (k + 1) * 2 * R / 8 - 0.0015
            edge = [(x, math.sqrt(max(0, R * R - x * x))) for x in [x0 + (x1 - x0) * i / 5 for i in range(6)]]
            o = [(x, -z) for x, z in edge] + [(x, z) for x, z in edge[::-1]]
            a.add(geo.plate(o, 0.030, r=0.002), "deal", (0, y, zc), geo.aim((0, s, 0)), grain="y")
        for k in (-2, 0, 2):
            z = k * 0.150
            hw_ = math.sqrt(R * R - (abs(z) + 0.065) ** 2) - 0.02
            a.slab("deal", -hw_, hw_, y + s * 0.0165 - (0.0 if s > 0 else 0.016), y + s * 0.0165 + (0.016 if s > 0 else 0.0), zc + z - 0.060, zc + z + 0.060, 0.003)
        a.lathe("steel", [(0.035, 0), (0.085, 0), (0.085, 0.006), (0.044, 0.007), (0.040, 0.030), (0.035, 0.030)], (0, y + s * 0.0325 - (0.0 if s > 0 else 0.0), zc), (0, s, 0), 26)
        a.cyl("void", 0.036, 0.002, (0, y + s * 0.034, zc), (0, s, 0), 20, bevel=0, texel=0.4)
        for k in range(5):
            g = 2 * math.pi * k / 5 + 0.4
            a.bolt("steel", (0.20 * math.cos(g), y + s * 0.0335, zc + 0.20 * math.sin(g)), (0, s, 0), 0.012)
        hoop = [(R * 1.001 * math.cos(t), y, zc + R * 1.001 * math.sin(t)) for t in [2 * math.pi * k / 64 for k in range(64)]]
    # Wound cable: a coarse helix drawn as rings that shift sideways, four visible layers high.
    rr, pitch = 0.0165, 0.0335
    n = int(0.565 / pitch)
    for k in range(n):
        y = -0.2825 + pitch * (k + 0.5)
        r = 0.395 + (0.012 if k % 5 == 1 else 0.0) - (0.030 if k > n - 4 else 0.0)
        ring = [(r * math.cos(t), y + pitch * 0.5 * (t / 6.283 - 0.5) * 0.6, zc + r * math.sin(t)) for t in [2 * math.pi * i / 44 for i in range(44)]]
        a.tube("sheath", ring, rr, 8, closed=True, texel=0.7)
    a.lathe("sheath", [(0.372, -0.283), (0.372, 0.283)], (0, 0, zc), (0, 1, 0), 40, texel=0.4)
    tail = geo.spline([(0.12, -0.180, zc - 0.385), (0.30, -0.190, zc - 0.36), (0.46, -0.20, 0.090), (0.58, -0.19, 0.022), (0.72, -0.08, 0.0165), (0.90, 0.02, 0.0165), (1.08, -0.04, 0.0165), (1.125, -0.20, 0.0165), (1.02, -0.32, 0.0165), (0.86, -0.36, 0.0165), (0.74, -0.385, 0.0165)], 7)
    a.tube("sheath", tail, rr, 10)
    e, d = V((0.74, -0.385, 0.0165)), V((-0.14, -0.03, 0)).normalized()
    for k, c in enumerate(("red", "blue", "yellow", "black")):
        o = V((0, math.cos(k * 1.57) * 0.006, math.sin(k * 1.57) * 0.006))
        a.tube(c, geo.spline([e + o, e + o * 1.2 + d * 0.04, e + o * 2.6 + d * 0.10], 4), 0.0045, 7)
        a.rod("copper", e + o * 2.6 + d * 0.10, e + o * 3.0 + d * 0.125, 0.0028, 7)
    a.text("HV ARMOURED 4C x 95", (0, -0.334, zc + 0.300), 0.044, "2a2622", "cond", mats=("deal",), wear=0.38, depth=0.03)
    a.text("ROLL THIS WAY", (0.0, -0.3165, zc - 0.40), 0.040, "2a2622", "cond", mats=("deal",), wear=0.38, depth=0.03)
    for s in (-1, 1):
        P.prism(a, "deal", [(s * 0.22, 0.0), (s * 0.38, 0.0), (s * 0.38, 0.095), (s * 0.355, 0.095)] if s > 0 else [(-0.38, 0.0), (-0.22, 0.0), (-0.355, 0.095), (-0.38, 0.095)], -0.335, -0.268, "y", r=0.002)


@prop("cable_bundle", limit=2048, density=420, views={"detail": dict(az=-30, el=34, fov=34, at=(0, 0, 0.1), dist=1.1)})
def cable_bundle(a):
    """Salvaged extension leads: two thrown coils, an air line and a stripped plug."""
    a.mat("black_r", rubber("1b1b1b", 0.6, 0.5))
    a.mat("orange_r", rubber("8f4318", 0.55, 0.5))
    a.tube("black_r", hw.coil((-0.22, 0.02, 0.014), 0.245, 7, 0.0235, 2, 28, 0.10, 2), 0.0125, 8)
    a.tube("orange_r", hw.coil((0.23, -0.02, 0.022), 0.215, 7, 0.0235, 2, 26, 0.12, 5), 0.0095, 8)
    a.tube("black_r", geo.spline([(-0.42, -0.10, 0.10), (-0.465, -0.20, 0.03), (-0.30, -0.26, 0.013), (-0.08, -0.265, 0.013), (0.12, -0.24, 0.013), (0.30, -0.26, 0.016)], 7), 0.0125, 8)
    a.tube("orange_r", geo.spline([(0.42, 0.10, 0.14), (0.51, 0.17, 0.05), (0.44, 0.27, 0.010), (0.20, 0.295, 0.010)], 7), 0.0095, 8)
    with a.frame((0.335, -0.262, 0.022), (0, 0, 8)):
        a.lathe("yellow", [(0, 0), (0.016, 0), (0.020, 0.016), (0.026, 0.030), (0.028, 0.072), (0.026, 0.078), (0, 0.078)], (-0.02, 0, 0), (1, 0, 0), 18)
        for k in range(3):
            g = k * 2.094
            a.box("brass", (0.022, 0.0065, 0.0018), (0.068, 0.012 * math.cos(g), 0.012 * math.sin(g)), (math.degrees(g), 0, 0), r=0.0005, seg=1)
    a.lathe("brass", [(0, 0), (0.014, 0), (0.014, 0.012), (0.011, 0.014), (0.011, 0.034), (0.013, 0.036), (0.013, 0.046), (0, 0.046)], (0.21, 0.295, 0.014), (-1, 0.05, 0), 14)
    for at, d in (((-0.22, 0.265, 0.085), (1, 0, 0)), ((0.23, -0.235, 0.095), (1, 0, 0))):
        loop = [V(at) + V((0, 0.032 * math.cos(t), 0.088 * math.sin(t))) for t in [2 * math.pi * k / 14 for k in range(14)]]
        a.add(geo.sweep(loop, geo.rrect(0.003, 0.020, 0.001), True, up=None), "red")


# ---------------------------------------------------------------- bags

@prop("duffel_bag", limit=1024, density=760, views={"open": dict(az=-25, el=26), "detail": dict(az=-30, el=24, fov=34, at=(0.1, -0.15, 0.2), dist=1.1)}, micro="cloth")
def duffel_bag(a):
    """Canvas kit bag, zip run back on a jumble of clothing: webbing handles, end pockets, shoulder strap."""
    a.mat("canvas", fabric("56563d", weave=0.0024, wear=0.55, dirt=0.6, stain=0.5, fuzz=0.4), 0.004)
    a.mat("web", fabric("3c3b2c", weave=0.0022, wear=0.5, dirt=0.5, stain=0.2, fuzz=0.4), 0.002)
    for i, c in enumerate(("6d6857", "3d4750", "6b4034")):
        a.mat(f"cloth{i}", fabric(c, weave=0.003, wear=0.2, dirt=0.4, stain=0.3, fuzz=0.9), 0.003)
    L, yc, zc, ry, rz = 0.92, 0.0, 0.160, 0.178, 0.158
    lo, hi = math.radians(52), math.radians(128)
    def sec(t, x, k=1.0):
        n1 = noise.noise(V((x * 4, math.cos(t) * 1.5, math.sin(t) * 1.5))) * 0.016 + noise.noise(V((x * 11, t * 2.2, 3))) * 0.007
        y, z = (ry + n1) * math.cos(t) * k, (rz + n1) * math.sin(t) * k
        z = max(z, -zc + 0.006 + 0.004 * noise.noise(V((x * 6, y * 8, 0))))
        return V((x, yc + y, zc + z))
    def skin(t0, t1, node, m=20, n=26):
        rings = []
        for i in range(n + 1):
            x = -L / 2 + L * i / n
            e = 1 - 0.14 * max(0, abs(2 * i / n - 1) - 0.72) ** 1.5 / 0.28 ** 1.5
            rings.append([sec(t0 + (t1 - t0) * k / m, x, e) for k in range(m + 1)])
        ob = geo.grid_skin(rings, False)
        c = V((0, yc, zc))
        if sum((p.center - c).dot(p.normal) for p in ob.data.polygons) < 0:
            ob.data.flip_normals()
        geo.modify(ob, ("SOLIDIFY", {"thickness": 0.004, "offset": -1}))
        a.add(geo.smooth(ob, 70), "canvas", node=node)
    skin(hi, lo + 2 * math.pi, "Body", 26)
    skin(lo, hi, "Flap", 9)
    yb = yc + ry * math.cos(lo) - 0.01
    a.pivot("Flap", (0, yb, zc + rz * math.sin(lo)))
    for s in (-1, 1):
        rings = []
        for k, out in ((0.860, -0.012), (0.885, 0.004), (0.86, 0.016), (0.74, 0.027), (0.50, 0.034), (0.24, 0.037), (0.02, 0.038)):
            rings.append([(s * (L / 2 + out + 0.006 * noise.noise(V((math.cos(t) * 2 * k, math.sin(t) * 2 * k, s * 3)))), yc + ry * k * math.cos(t), max(0.006, zc + rz * k * math.sin(t))) for t in [2 * math.pi * i / 30 for i in range(30)]])
        a.add(geo.smooth(geo.grid_skin(rings, True, (False, True)), 70), "canvas")
        a.tube("web", [(s * (L / 2 + 0.003), yc + ry * 0.895 * math.cos(t), max(0.010, zc + rz * 0.895 * math.sin(t))) for t in [2 * math.pi * i / 36 for i in range(36)]], 0.0045, 7, closed=True)
        a.add(geo.Soft((0.022, 0.20, 0.15), 0.010, (0.010, 0, 0), lump=0.006, seed=s + 9).mesh((3, 8, 7)), "canvas", (s * (L / 2 + 0.036), yc, zc - 0.012))
        a.bar("black", (s * (L / 2 + 0.050), yc - 0.08, zc + 0.045), (s * (L / 2 + 0.050), yc + 0.08, zc + 0.045), 0.004, 0.008, 0.001)
    # Two webbing hoops run under the bag and up into carry handles.
    for s in (-1, 1):
        x = s * 0.20
        pts = [sec(t, x, 1.025) for t in [math.radians(180 - 8 + (196 + 0) * k / 16) for k in range(17)]]
        a.add(geo.sweep(pts, geo.rrect(0.003, 0.040, 0.001), up=(1, 0, 0)), "web")
    for y, t in ((-1, 172), (1, 8)):
        p0, p1 = sec(math.radians(t), -0.20, 1.03), sec(math.radians(t), 0.20, 1.03)
        out = V((0, y * 0.018, 0))
        arc = [p0, p0 + out + V((0.02, 0, 0.075)), p0 + out * 1.6 + V((0.10, 0, 0.145 if y > 0 else 0.085)), p1 + out * 1.6 + V((-0.10, 0, 0.145 if y > 0 else 0.085)), p1 + out + V((-0.02, 0, 0.075)), p1]
        a.add(geo.sweep(geo.spline(arc, 6), geo.rrect(0.034, 0.004, 0.0015), up=(0, y, 0.2)), "web")
    # Zip teeth along both lips.
    for node, t in (("Body", hi), ("Flap", hi)):
        pts = [sec(t + (0.02 if node == "Body" else -0.02), -0.42 + 0.84 * k / 20, 1.012) for k in range(21)]
        a.add(geo.sweep(pts, geo.rrect(0.012, 0.004, 0.001), up=(0, -0.6, 0.8)), "black", node=node)
    # Strap trailing over the front on to the floor.
    strap = geo.spline([(-0.485, -0.02, 0.21), (-0.50, -0.14, 0.10), (-0.42, -0.26, 0.010), (-0.20, -0.325, 0.006), (0.05, -0.30, 0.007), (0.24, -0.340, 0.006), (0.44, -0.27, 0.012), (0.500, -0.14, 0.10), (0.485, -0.02, 0.21)], 8)
    a.add(geo.sweep(strap, geo.rrect(0.040, 0.003, 0.001), up=(0, -0.35, 1)), "web")
    a.box("black", (0.055, 0.050, 0.010), (0.05, -0.302, 0.011), (0, 0, 14), r=0.003)
    for k, (x, y, w, m) in enumerate(((-0.28, 0.01, 0.26, 0), (-0.04, -0.02, 0.28, 1), (0.20, 0.02, 0.26, 2), (0.36, -0.01, 0.16, 0))):
        a.add(geo.Soft((w, 0.22, 0.10), 0.035, (0.01, 0.01, 0.02), lump=0.035, seed=k + 3, gather=0.014).mesh((12, 10, 5)), f"cloth{m}", (x, y, 0.205), (4, -5 + 4 * k, 12 * k))
    a.slab("void", -0.43, 0.43, -0.14, 0.14, 0.16, 0.162, 0, texel=0.3)


@prop("backpack", limit=1024, density=900, views={"open": dict(az=-28, el=22), "detail": dict(az=-30, el=12, fov=32, at=(0, -0.08, 0.32), dist=1.0), "back": dict(az=150, el=16)}, micro="cloth")
def backpack(a):
    """Field rucksack: lidded main sack, three pockets, strapped bedroll, padded harness."""
    a.mat("canvas", fabric("565a3c", weave=0.0022, wear=0.6, dirt=0.6, stain=0.5, fuzz=0.4), 0.004)
    a.mat("dark", fabric("3a3c30", weave=0.0022, wear=0.5, dirt=0.5, stain=0.3, fuzz=0.4), 0.003)
    a.mat("roll", fabric("77705c", weave=0.0045, wear=0.4, dirt=0.5, stain=0.4, fuzz=1.0, stripe=("5d3a30", 0.13, 0.16)), 0.004)
    body = geo.Soft((0.315, 0.195, 0.420), 0.062, (0.012, 0.020, 0.010), lump=0.016, seed=2, gather=0.006)
    a.add(body.mesh((14, 10, 16)), "canvas", (0, 0.020, 0.290))
    a.add(geo.Soft((0.300, 0.180, 0.030), 0.013, (0, 0, 0.0), lump=0.02, seed=6, gather=0.02).mesh((14, 10, 2)), "dark", (0, 0.020, 0.500))
    # Lid: a cupped pad falling over the front.
    rows = []
    for i in range(19):
        u = 2 * i / 18 - 1
        x = math.copysign(min(0.168, abs(u) * 0.215), u)
        d = max(0.0, abs(u) - 0.78) / 0.22          # side skirts fold down over the body
        fall = 0.060 * d + 0.010 * abs(u) ** 2
        x += math.copysign(0.005 * d, u)
        rows.append([(x, 0.122 - 0.010 * d, 0.502 - fall), (x, 0.080, 0.536 - fall), (x, 0.010, 0.555 - fall), (x, -0.055, 0.546 - fall), (x, -0.096 + 0.006 * d, 0.508 - fall), (x, -0.110 + 0.030 * d, 0.450 - 0.4 * fall), (x, -0.113 + 0.055 * d, 0.396 + 0.020 * d + 0.006 * math.sin(u * 9))])
    ob = geo.grid_skin([geo.spline(r, 3) for r in rows], False)
    if sum(p.normal.z for p in ob.data.polygons) < 0:
        ob.data.flip_normals()
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.009, "offset": 1}))
    a.add(geo.ripple(geo.smooth(ob, 60), 0.004, 14, 3), "canvas", node="Flap")
    a.add(geo.Soft((0.21, 0.12, 0.024), 0.011, (0.004, 0.004, 0.004), lump=0.005, seed=5).mesh((10, 7, 3)), "canvas", (0, 0.012, 0.569), (-2, 0, 0), node="Flap")
    a.bar("black", (-0.085, -0.052, 0.566), (0.085, -0.052, 0.566), 0.008, 0.004, 0.001, node="Flap")
    a.pivot("Flap", (0, 0.124, 0.500))
    # Pockets.
    for s in (-1, 1):
        a.add(geo.Soft((0.062, 0.135, 0.215), 0.026, (0.008, 0.006, 0.006), lump=0.010, seed=s + 7, gather=0.005).mesh((5, 8, 10)), "canvas", (s * 0.181, 0.015, 0.260))
        a.add(geo.Soft((0.068, 0.142, 0.060), 0.016, (0.003, 0.003, 0.003), lump=0.006, seed=s + 8).mesh((5, 8, 3)), "canvas", (s * 0.183, 0.015, 0.352))
        P.strap(a, "dark", [(s * 0.2165, 0.015, 0.370), (s * 0.2180, 0.015, 0.325), (s * 0.2165, 0.015, 0.270)], 0.020, 0.002, up=(s, 0, 0))
        a.box("black", (0.006, 0.028, 0.022), (s * 0.2185, 0.015, 0.318), r=0.002)
    a.add(geo.Soft((0.225, 0.055, 0.185), 0.024, (0.006, 0.008, 0.004), lump=0.010, seed=12, gather=0.005).mesh((12, 5, 9)), "canvas", (0, -0.095, 0.215))
    a.add(geo.Soft((0.232, 0.060, 0.062), 0.016, (0.003, 0.004, 0.003), lump=0.006, seed=13).mesh((12, 5, 3)), "canvas", (0, -0.0975, 0.298))
    for x in (-0.085, 0.085):
        P.strap(a, "dark", [(x, -0.1210, 0.405), (x, -0.1300, 0.345), (x, -0.1330, 0.290), (x, -0.1295, 0.215), (x, -0.120, 0.150)], 0.022, 0.0022, up=F)
        a.add(geo.plate(geo.rrect(0.034, 0.026, 0.004), 0.004, [geo.rrect(0.024, 0.007, 0.002, at=(0, 0.006)), geo.rrect(0.024, 0.007, 0.002, at=(0, -0.006))], 0.001), "black", (x, -0.1345, 0.262), geo.aim(F))
    # Bedroll under the sack.
    from assets.home import roll
    roll(a, "roll", (0, -0.010, 0.048), 0.056, 0.40, 4, 2.4)
    for x in (-0.125, 0.125):
        loop = [(x, -0.010 + 0.0605 * math.cos(t), 0.048 + 0.0605 * math.sin(t)) for t in [2 * math.pi * k / 18 for k in range(18)]]
        a.add(geo.sweep(loop, geo.rrect(0.022, 0.0025, 0.001), True), "dark")
        a.box("black", (0.028, 0.006, 0.022), (x, -0.0725, 0.052), r=0.002)
    # Harness on the back.
    a.add(geo.Soft((0.25, 0.026, 0.32), 0.012, (0, 0.006, 0), lump=0.004, seed=3).mesh((9, 3, 10)), "dark", (0, 0.130, 0.290))
    for s in (-1, 1):
        arc = geo.spline([(s * 0.055, 0.130, 0.478), (s * 0.070, 0.168, 0.465), (s * 0.085, 0.187, 0.390), (s * 0.100, 0.184, 0.290), (s * 0.110, 0.165, 0.200)], 6)
        a.add(geo.sweep(arc, geo.rrect(0.056, 0.013, 0.005, 3), up=(0, 1, 0.2), scale=[0.8 + 0.2 * min(1, k / 6) for k in range(len(arc))]), "canvas")
        P.strap(a, "dark", [(s * 0.110, 0.165, 0.205), (s * 0.128, 0.150, 0.140), (s * 0.135, 0.105, 0.105)], 0.022, 0.002, up=(0, 1, 0.2))
        a.box("black", (0.030, 0.008, 0.026), (s * 0.111, 0.1665, 0.190), r=0.002)
    a.add(geo.sweep(geo.spline([(-0.040, 0.128, 0.492), (-0.025, 0.146, 0.526), (0.025, 0.146, 0.526), (0.040, 0.128, 0.492)], 5), geo.rrect(0.022, 0.004, 0.0015), up=(0, 1, 0.3)), "dark")


@prop("body_bag", limit=1024, density=520, views={"front": dict(az=-40, el=26), "detail": dict(az=-30, el=34, fov=34, at=(0, -0.6, 0.2), dist=1.3)})
def body_bag(a):
    """Occupied remains pouch: coated fabric settled over the body, long zip, carry loops, toe tag."""
    a.mat("pvc", film("202224", 0.36, 0.5, 0.35))
    a.mat("web", fabric("8d7320", weave=0.0022, wear=0.5, dirt=0.5, stain=0.4, fuzz=0.3), 0.002)
    # Half-width and height along the body, head at +y.
    prof = [(-0.923, 0.02, 0.012), (-0.905, 0.15, 0.04), (-0.86, 0.19, 0.155), (-0.80, 0.195, 0.188), (-0.70, 0.185, 0.125), (-0.50, 0.20, 0.115), (-0.28, 0.225, 0.135), (-0.08, 0.255, 0.165), (0.10, 0.270, 0.175), (0.28, 0.285, 0.190), (0.45, 0.292, 0.205), (0.58, 0.255, 0.165), (0.66, 0.195, 0.150), (0.74, 0.180, 0.212), (0.82, 0.175, 0.218), (0.885, 0.150, 0.10), (0.923, 0.02, 0.015)]
    path = geo.spline([V(p) for p in prof], 3)
    n = 34
    def surf(y, w, h, t, lift=0.0):
        c, s = math.cos(t), math.sin(t)
        f = 1 + 0.07 * noise.noise(V((c * 2.2, y * 6, s * 2.2))) + 0.05 * noise.noise(V((c * 5, y * 15, s * 5 + 4)))
        legs = 0.024 * math.exp(-((c * w) / 0.045) ** 2) * max(0, min(1, (-0.15 - y) * 4)) if s > 0.3 else 0
        z = 0.012 + h * max(0, s) ** 0.85 * f - legs if s > 0 else 0.010
        return V((c * abs(c) ** -0.12 * w * f if abs(c) > 1e-3 else 0.0, y, z + lift))
    a.add(geo.smooth(geo.grid_skin([[surf(y, w, h, 2 * math.pi * k / n) for k in range(n)] for y, w, h in path], True, (True, True)), 75), "pvc")
    # The zip wanders a little but always lies on the cloth.
    zip_ = [surf(y, w, h, math.pi / 2 - 0.10 * math.sin(y * 3), 0.0045) for y, w, h in path if -0.84 < y < 0.84]
    zip_ = geo.spline(zip_, 2)
    a.add(geo.sweep(zip_, geo.rrect(0.030, 0.0065, 0.002), up=U), "web")
    a.add(geo.sweep(zip_, geo.rrect(0.009, 0.0105, 0.002), up=U), "black")
    for s in (-1, 1):
        for y in (-0.58, 0.0, 0.50):
            w = next(p[1] for p in path if p[0] >= y)
            a.add(geo.sweep(geo.spline([(s * (w - 0.02), y - 0.085, 0.050), (s * (w + 0.008), y - 0.05, 0.022), (s * (w + 0.012), y, 0.015), (s * (w + 0.008), y + 0.05, 0.022), (s * (w - 0.02), y + 0.085, 0.050)], 5), geo.rrect(0.034, 0.004, 0.0015), up=(s, 0, 0.8)), "web")
    a.sheet(80, 120, [["text", 40, 18, "HX-MORTUARY", 10, "26262a", "cond", "mm", 0.2], ["rows", 8, 40, 64, 6, 12, "5d5a50", 0.6], ["scrawl", 10, 36, 56, 4, 12, "26324e", 7]], tuple(surf(-0.815, 0.197, 0.188, math.radians(62), 0.006)), (0.06, 0.090), (0.45, -0.05, 1), (0.3, 1, 0), bg="c2b78f")
