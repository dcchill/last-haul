"""Crates, transit cases, ammunition and pallets."""
import math
from mathutils import Vector as V, Matrix, noise
from forge import geo, hardware as hw, parts as P, kit as K
from forge.registry import prop
from forge.surface import painted, bare, plastic, paper, fabric, wood, ply

F, U = (0, -1, 0), (0, 0, 1)
B = (0, 1, 0)


def foam(a, key="foam", color="2b2c2d"):
    a.mat(key, fabric(color, weave=0.0016, wear=0.1, dirt=0.3, stain=0.1, fuzz=0.9), 0.003)


@prop("crate", views={"open": dict(az=-30, el=26), "detail": dict(az=-30, el=14, fov=34, at=(-0.2, -0.5, 0.75), dist=1.3)})
def crate(a):
    """Export crate: boarded panels nailed to outside battens, skids, stencils, wood-wool packing inside."""
    a.mat("deal", wood("a88558", "6d4b2a", 0.0, wear=0.6, dirt=0.65, grey=0.30))
    a.mat("batten", wood("967349", "5e3f22", 0.0, wear=0.6, dirt=0.7, grey=0.35))
    a.mat("wool", fabric("a88f5e", weave=0.006, wear=0.3, dirt=0.4, stain=0.2, fuzz=1.0), 0.004)
    x, y, zb, zt = 0.575, 0.470, 0.130, 1.135
    for sx in (-0.48, 0.0, 0.48):
        a.slab("batten", sx - 0.045, sx + 0.045, -0.50, 0.50, 0.0, 0.085, 0.004, grain="y")
    n = 7
    for k in range(n):
        yy = -0.428 + k * 0.1427
        P.plank(a, "deal", (-x, yy, 0.097), (x, yy, 0.097), 0.136, 0.022, seg=3)
    # Boards: inner faces stay plain, gaps let light through.
    rows = 7
    hh = (zt - zb + 0.022) / rows
    for k in range(rows):
        z = zb - 0.022 + hh * (k + 0.5)
        w = hh - 0.006
        for s in (-1, 1):
            P.plank(a, "deal", (-x, s * y, z), (x, s * y, z), w, 0.021, F, bow=0.002 * (k % 3 - 1), seg=4)
            P.plank(a, "deal", (s * (x - 0.0105), -y + 0.011, z), (s * (x - 0.0105), y - 0.011, z), w, 0.021, (1, 0, 0), seg=4)
            if k in (0, 3, 6):
                for q in (-0.53, 0.53):
                    P.nails(a, [(q, s * (y + 0.0335), z - 0.02), (q + 0.02, s * (y + 0.0335), z + 0.025)], (0, s, 0), 0.004)
    for s in (-1, 1):
        for sx in (-1, 1):
            P.plank(a, "batten", (sx * 0.545, s * (y + 0.022), 0.085), (sx * 0.545, s * (y + 0.022), zt), 0.092, 0.023, F, seg=3)
            P.plank(a, "batten", (sx * (x + 0.011), s * 0.425, 0.085), (sx * (x + 0.011), s * 0.425, zt), 0.088, 0.023, (1, 0, 0), seg=3)
        for z in (0.135, zt - 0.048):
            P.plank(a, "batten", (-0.497, s * (y + 0.022), z), (0.497, s * (y + 0.022), z), 0.092, 0.0225, F, seg=3)
            P.plank(a, "batten", (s * (x + 0.011), -0.379, z), (s * (x + 0.011), 0.379, z), 0.092, 0.0225, (1, 0, 0), seg=3)
        ang = math.atan2(zt - 0.048 - 0.135 - 0.10, 0.96)
        P.plank(a, "batten", (-0.47, s * (y + 0.0215), 0.20), (0.47, s * (y + 0.0215), zt - 0.115), 0.085, 0.021, F, seg=3)
    # Lid: boards on three cross battens, hinged at the back.
    for k in range(7):
        yy = -0.431 + k * 0.1437
        P.plank(a, "deal", (-0.605, yy, zt + 0.0125), (0.605, yy, zt + 0.0125), 0.138, 0.021, node="Lid", seg=4, bow=0.0015 * (k % 2))
    for sx in (-0.50, 0.0, 0.50):
        P.plank(a, "batten", (sx, -0.498, zt + 0.036), (sx, 0.498, zt + 0.041), 0.10, 0.036, node="Lid", seg=3)
        P.nails(a, [(sx + dx, -0.431 + k * 0.1437, zt + 0.0592) for k in range(7) for dx in (-0.025, 0.025)], U, 0.004, node="Lid")
    a.pivot("Lid", (0, 0.500, zt + 0.002))
    for sx in (-0.35, 0.35):
        hw.hinge(a, "iron", (sx, 0.5035, zt + 0.002), B, (1, 0, 0), 0.11, 0.007)
    wool = geo.Soft((1.12, 0.90, 0.30), 0.05, (0, 0, 0.03), 0.04, 0.06, 4, 0, 0.02)
    a.add(wool.mesh((20, 16, 2)), "wool", (0, 0, 0.62), texel=0.6)
    P.carton(a, (0.42, 0.34, 0.24), (-0.18, 0.02, 0.66), 12, "PUMP SEALS")
    for s, tx in ((-1, "HANDLE WITH CARE"), (1, "EVERGLADES DEPOT 4")):
        n = (0, s, 0)
        a.text(tx, (0, s * (y + 0.0105), 0.40 if s < 0 else 0.86), 0.060, "2a2623", "slab", n, mats=("deal", "batten"), wear=0.38, depth=0.03)
    a.text("GROSS 210 KG", (0.17, -(y + 0.0105), 0.315), 0.034, "2a2623", "slab", F, mats=("deal", "batten"), wear=0.38, depth=0.03)
    for dx, rot in ((-0.30, 0), (-0.20, 0)):
        a.sheet(100, 130, [["poly", [[50, 8], [82, 48], [62, 48], [62, 104], [38, 104], [38, 48], [18, 48]], "2a2623"], ["box", 14, 112, 72, 8, "2a2623"]], (dx - 0.08, -(y + 0.0105), 0.86), (0.085, 0.11), part=False, mats=("deal", "batten"), wear=0.36, depth=0.03)


@prop("crate_mil", views={"open": dict(az=-30, el=26), "detail": dict(az=-30, el=18, fov=34, at=(0, -0.2, 0.35), dist=1.2)})
def crate_mil(a):
    """Olive munitions box: painted boards in steel corner straps, rope beckets, two hasps."""
    a.mat("olive", painted("4c5237", wear=0.65, rust=0.0, rough=0.72, dirt=0.6, base="9d7d50", primer="7d6038"))
    a.mat("strap", painted("3d4230", wear=0.6, rust=0.6, rough=0.6, dirt=0.5))
    a.mat("rope", fabric("8a774f", weave=0.003, wear=0.3, dirt=0.6, stain=0.3, fuzz=1.0), 0.002)
    foam(a)
    x, y, z0, z1, h = 0.520, 0.267, 0.045, 0.440, 0.545
    for sx in (-0.36, 0.36):
        a.slab("olive", sx - 0.04, sx + 0.04, -0.262, 0.262, 0.0, 0.046, 0.004, grain="y")
    for k in range(3):
        a.slab("olive", -x, x, -0.255 + k * 0.171, -0.255 + k * 0.171 + 0.168, 0.045, 0.063, 0.002)
        z = z0 + (z1 - z0) * (k + 0.5) / 3
        for s in (-1, 1):
            P.plank(a, "olive", (-x, s * (y - 0.011), z), (x, s * (y - 0.011), z), 0.1235, 0.022, F, seg=3, rough=0.0007)
            P.plank(a, "olive", (s * (x - 0.011), -y + 0.022, z), (s * (x - 0.011), y - 0.022, z), 0.1235, 0.022, (1, 0, 0), seg=3, rough=0.0007)
    for s in (-1, 1):
        # End cleats carry the rope handles.
        a.slab("olive", s * (x + 0.013) - 0.013, s * (x + 0.013) + 0.013, -0.240, 0.240, 0.285, 0.345, 0.004, grain="y")
        a.slab("olive", s * (x + 0.013) - 0.013, s * (x + 0.013) + 0.013, -0.240, 0.240, 0.075, 0.130, 0.004, grain="y")
        K.rope(a, [(s * 0.540, -0.10, 0.300), (s * 0.556, -0.105, 0.272), (s * 0.5585, -0.05, 0.215), (s * 0.5585, 0.05, 0.213), (s * 0.556, 0.105, 0.270), (s * 0.540, 0.10, 0.300)], 0.0095)
    for s in (-1, 1):
        for sx in (-1, 1):
            a.slab("strap", sx * x - 0.048 * (sx > 0) - 0.0015 * (sx < 0), sx * x + 0.048 * (sx < 0) + 0.0015 * (sx > 0), s * y - (0.0015 if s < 0 else 0), s * y + (0.0015 if s > 0 else 0), z0 + 0.012, z1 - 0.012, 0.0005)
            for zz in (0.10, 0.20, 0.30, 0.385):
                a.bolt("strap", (sx * (x - 0.030), s * (y + 0.0015), zz), (0, s, 0), 0.0045, "pan", False)
        for sx in (-0.22, 0.22):
            a.slab("strap", sx - 0.020, sx + 0.020, s * (y + 0.00075) - 0.00075, s * (y + 0.00075) + 0.00075, z0 + 0.008, z1 - 0.004, 0.0005)
    # Lid.
    n = "Lid"
    for k in range(3):
        a.slab("olive", -0.545, 0.545, -0.2745 + k * 0.1835, -0.2745 + k * 0.1835 + 0.181, z1 + 0.066, z1 + 0.086, 0.003, node=n)
    for s in (-1, 1):
        a.slab("olive", -0.545, 0.545, s * 0.265 - 0.0105, s * 0.265 + 0.0105, z1 + 0.002, z1 + 0.066, 0.002, node=n)
        a.slab("olive", s * 0.534 - 0.011, s * 0.534 + 0.011, -0.254, 0.254, z1 + 0.002, z1 + 0.066, 0.002, node=n, grain="y")
    for sx in (-0.40, 0.0, 0.40):
        a.slab("olive", sx - 0.038, sx + 0.038, -0.268, 0.268, z1 + 0.086, z1 + 0.107, 0.003, node=n, grain="y")
        for y0 in (-0.22, -0.04, 0.04, 0.22):
            a.bolt("strap", (sx, y0, z1 + 0.107), U, 0.005, "pan", False, node=n)
    a.pivot(n, (0, 0.2765, z1 + 0.001))
    for sx in (-0.33, 0.33):
        hw.hinge(a, "strap", (sx, 0.2805, z1 + 0.001), B, (1, 0, 0), 0.10, 0.0065)
        K.latch(a, (sx, -0.2760, z1 + 0.002), 0.045, 0.085, steel="strap", lid=n)
    for s in (-1, 1):
        m = (0, s, 0)
        a.text("7.62 MM  BALL  M80", (0, s * y, 0.295), 0.044, "c9b65a", "cond", m, mats=("olive", "strap"), wear=0.36, depth=0.02)
        a.text("420 RDS   LOT HX 88-114", (0, s * y, 0.228), 0.028, "c9b65a", "cond", m, mats=("olive", "strap"), wear=0.36, depth=0.02)
    K.foam_bed(a, (0, 0, 0), 0.99, 0.48, 0.20, 0.36, [geo.rrect(0.30, 0.17, 0.02, at=(-0.30, 0.0)), geo.rrect(0.30, 0.17, 0.02, at=(0.04, 0.0)), geo.rrect(0.16, 0.30, 0.02, at=(0.36, 0.0))])
    for cx in (-0.30, 0.04):
        for k in range(4):
            a.box("card", (0.066, 0.145, 0.10), (cx - 0.105 + k * 0.070, 0, 0.252), (0, 0, 0), r=0.002, seg=1)
    K.rounds(a, (0.36, 0.0, 0.225), 0.14, 0.2)


@prop("metal_crate", nudge=(0, -0.006, 0), views={"open": dict(az=-28, el=24), "detail": dict(az=-30, el=12, fov=34, at=(0.2, -0.45, 0.6), dist=1.3)})
def metal_crate(a):
    """Steel site chest: swaged panels, forklift skids, recessed lock pockets, gas-strut lid."""
    a.mat("shell", painted("59605e", wear=0.6, rust=0.65, rough=0.55, dirt=0.6, splash=0.25))
    a.mat("edge", painted("a9801f", wear=0.6, rust=0.5, rough=0.5, dirt=0.5))
    x, y, z0, z1, h = 0.665, 0.465, 0.105, 0.770, 0.865
    for sy in (-0.30, 0.30):
        P.prism(a, "shell", [(-0.665, 0), (0.665, 0), (0.665, 0.102), (0.50, 0.102), (0.44, 0.030), (0.16, 0.030), (0.10, 0.102), (-0.10, 0.102), (-0.16, 0.030), (-0.44, 0.030), (-0.50, 0.102), (-0.665, 0.102)], sy - 0.045, sy + 0.045, "y", r=0.003)
    P.carcass(a, "shell", -x, x, -y, y, z0, z1, 0.0025, 0, top=False, back=True)
    a.slab("shell", -x + 0.0025, x - 0.0025, -y, -y + 0.0025, z0, z1, 0)
    # Swaged panels: raised frames on each side.
    for n, l, c in ((F, 1.33, (0, -y, 0)), (B, 1.33, (0, y, 0)), ((1, 0, 0), 0.93, (x, 0, 0)), ((-1, 0, 0), 0.93, (-x, 0, 0))):
        f, R = P.fr((c[0], c[1], (z0 + z1) / 2), n)
        cells = 3 if l > 1 else 2
        w = l / cells
        for i in range(cells):
            cx = -l / 2 + w * (i + 0.5)
            o = geo.rrect(w - 0.07, 0.50, 0.03)
            a.add(geo.plate(o, 0.016, [geo.rrect(w - 0.115, 0.455, 0.022)], 0.006, 2), "shell", f(cx, -0.01, 0.0035), R)
        a.add(geo.rounded_box((l + 0.006, 0.034, 0.010), 0.003, 2), "shell", f(0, 0.316, 0.005), R)
        a.add(geo.rounded_box((l + 0.006, 0.030, 0.008), 0.003, 2), "shell", f(0, -0.317, 0.004), R)
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("edge", (0.055, 0.055, 0.10), (sx * (x - 0.021), sy * (y - 0.021), z0 + 0.05), r=0.006)
            a.box("edge", (0.055, 0.055, 0.07), (sx * (x - 0.021), sy * (y - 0.021), z1 - 0.036), r=0.006)
    # Lid.
    n = "Lid"
    K.tub(a, "shell", [(1.366, 0.950, 0.012, h - 0.014), (1.370, 0.954, 0.012, z1 - 0.014), (1.386, 0.962, 0.016, z1 - 0.014), (1.386, 0.962, 0.016, h - 0.016), (1.374, 0.950, 0.016, h - 0.003), (1.340, 0.916, 0.014, h)], (0.0, -0.0, 0), node=n)
    for k in range(3):
        a.add(geo.plate(geo.rrect(0.36, 0.72, 0.03), 0.014, [geo.rrect(0.315, 0.675, 0.022)], 0.005, 2), "shell", (-0.43 + k * 0.43, 0, h + 0.002), node=n)
    a.pivot(n, (0, 0.472, z1 + 0.004))
    for sx in (-0.45, 0.0, 0.45):
        a.cyl("steel", 0.0075, 0.13, (sx, 0.4745 - 0.007, z1 - 0.022), (1, 0, 0), 12)
    for sx in (-0.42, 0.42):
        f, R = P.fr((sx, -0.480, z1 - 0.055))
        a.add(geo.plate(geo.rrect(0.12, 0.12, 0.012), 0.018, [geo.rrect(0.088, 0.088, 0.008)], 0.004, 2), "shell", f(0, 0, 0.002), R)
        a.add(geo.rounded_box((0.088, 0.088, 0.002), 0), "void", f(0, 0, -0.005), R, texel=0.5)
        a.add(geo.rounded_box((0.034, 0.044, 0.018), 0.004, 2), "brass", f(0, -0.010, 0.003), R)
        a.tube("chrome", geo.fillet([f(-0.011, 0.010, 0.003), f(-0.011, 0.034, 0.003), f(0.011, 0.034, 0.003), f(0.011, 0.010, 0.003)], 0.010, 4), 0.0032, 8)
    for s in (-1, 1):
        K.bail(a, (s * (x + 0.004), 0, 0.55), 0.16, 0.055, (s, 0, 0), mat="steel", r=0.0065, steel="steel")
        a.rod("chrome", (s * 0.60, 0.36, z1 - 0.04), (s * 0.60, 0.05, z1 - 0.22), 0.006, 10)
        a.rod("black", (s * 0.60, 0.16, z1 - 0.155), (s * 0.60, 0.0, z1 - 0.248), 0.010, 10)
    a.text("PLANT 3 / TOOLS", (0, -y - 0.0036, 0.44), 0.062, "c9c5b4", "cond", mats=("shell",), wear=0.38, depth=0.014)
    a.warn("PINCH HAZARD", ["Support lid before", "reaching inside."], (0.47, -y - 0.003, 0.50), 0.12, symbol="x")
    # Contents: cable, a tarp, boxes of fixings.
    a.mat("tarp", fabric("3f5060", weave=0.003, wear=0.3, dirt=0.5, stain=0.4, fuzz=0.3), 0.004)
    a.slab("void", -x + 0.003, x - 0.003, -y + 0.003, y - 0.003, 0.36, 0.362, 0, texel=0.3)
    a.add(geo.Soft((0.50, 0.70, 0.16), 0.05, (0.01, 0.01, 0.03), 0, 0.05, 5, 0.1, 0.012).mesh((14, 18, 4)), "tarp", (0.36, 0.02, 0.43))
    a.tube("orange", hw.coil((-0.36, 0.14, 0.40), 0.16, 5, 0.018, 2, 22, 0.02, 3), 0.009, 7)
    P.carton(a, (0.34, 0.24, 0.16), (-0.35, -0.26, 0.362), 5, "M12 x 40")
    K.hammer(a, (0.0, -0.10, 0.378), (0, 0, 60), 0.5, big=1.6)
    K.spanner(a, (0.0, 0.22, 0.372), (0, 0, 100), 0.34)


@prop("ammo_box", limit=1024, density=900, views={"open": dict(az=-35, el=28), "detail": dict(az=-30, el=24, fov=30, at=(0.05, 0, 0.15), dist=0.55)})
def ammo_box(a):
    """Belted-ammunition can, lid sprung open over brass."""
    a.mat("olive", painted("474d35", wear=0.7, rust=0.6, rough=0.55, dirt=0.5))
    K.ammo_can(a, (0, 0, 0), 0, 0.345, 0.1895, 0.2445)


@prop("ammo_pallet", views={"open": dict(az=-30, el=28), "detail": dict(az=-30, el=24, fov=34, at=(0.2, -0.3, 0.8), dist=1.3)})
def ammo_pallet(a):
    """Palletised ammunition cans, forty-five to a load, strapped; two opened on top."""
    a.mat("olive", painted("474d35", wear=0.55, rust=0.5, rough=0.58, dirt=0.55))
    a.mat("deal", wood("a58254", "6a4827", 0.0, wear=0.6, dirt=0.65, grey=0.35))
    pallet_body(a, 0.145, "deal")
    ch = 0.2795
    for k in range(3):
        for i in range(3):
            for j in range(5):
                if k == 2 and (i, j) in ((2, 4), (2, 3), (1, 4)):
                    continue
                name = {(2, 1): "Lid21", (0, 2): "Lid02"}.get((i, j)) if k == 2 else None
                x, y = (i - 1) * 0.378 + a.rng.uniform(-0.003, 0.003), (j - 2) * 0.192 + a.rng.uniform(-0.002, 0.002)
                K.ammo_can(a, (x, y, 0.147 + k * ch), a.rng.uniform(-0.8, 0.8), 0.350, 0.182, 0.2785, lid=name or "Body", lite=not name, full=bool(name), mark=("5.45 x 39", ) if j == 0 else None)
    for y in (-0.27, 0.27):
        z = 0.147 + 2 * ch - 0.0005
        K.band(a, "steel", [(-0.5665, y, 0.02), (-0.5665, y, z), (0.5665, y, z), (0.5665, y, 0.02)], normal_from=(0, y, 0.4))


def pallet_body(a, h=0.132, mat="deal", w=1.2, d=1.0, z=0.0, broken=False, node="Body", at=(0, 0), turn=0.0, lite=False):
    """Stringer pallet: seven deck boards, three notched bearers, three runners."""
    with a.frame((at[0], at[1], z), (0, 0, turn)):
        t = 0.020
        n = 7
        for k in range(n):
            x = -w / 2 + 0.0475 + (w - 0.095) * k / (n - 1)
            P.plank(a, mat, (x, -d / 2, h - t / 2), (x, d / 2, h - t / 2), 0.094 if k % 2 == 0 else 0.102, t, seg=2 if lite else 4, bow=0.0)
            if not lite:
                P.nails(a, [(x + dx, y, h) for y in (-d / 2 + 0.03, 0.0, d / 2 - 0.03) for dx in (-0.025, 0.025)], U, 0.0038, node=node)
        for y in (-d / 2 + 0.035, 0, d / 2 - 0.035):
            o = [(-w / 2, t), (w / 2, t), (w / 2, h - t), (-w / 2, h - t)]
            if not lite:
                o = geo.fillet([(-w / 2, t), (-0.42, t), (-0.42, 0.058), (-0.18, 0.058), (-0.18, t), (0.18, t), (0.18, 0.058), (0.42, 0.058), (0.42, t), (w / 2, t), (w / 2, h - t), (-w / 2, h - t)], [0, 0.002, 0.018, 0.018, 0.002, 0.002, 0.018, 0.018, 0.002, 0, 0, 0], 3, True)
            P.prism(a, mat, o, y - 0.022, y + 0.022, "y", r=0.0015)
        for x in (-w / 2 + 0.048, 0, w / 2 - 0.048):
            P.plank(a, mat, (x, -d / 2, t / 2), (x, d / 2, t / 2), 0.095, t, seg=2 if lite else 3)


@prop("pallet", limit=1024, views={"detail": dict(az=-35, el=24, fov=34, at=(-0.2, -0.3, 0.1), dist=1.1)})
def pallet(a):
    """Four-way freight pallet: split deck boards, proud nails, oil-dark corners."""
    a.mat("deal", wood("a58254", "6a4827", 0.0, wear=0.7, dirt=0.75, grey=0.55, splash=0.04))
    pallet_body(a, 0.131, "deal")
    a.text("EUR-X", (-0.02, -0.477 - 0.0005, 0.082), 0.034, "2a2420", "slab", mats=("deal",), wear=0.38)


@prop("pallet_stack", views={"detail": dict(az=-35, el=20, fov=34, at=(-0.2, -0.3, 0.45), dist=1.3)})
def pallet_stack(a):
    """Five pallets dumped in an untidy stack."""
    a.mat("deal", wood("a58254", "6a4827", 0.0, wear=0.7, dirt=0.75, grey=0.5, splash=0.05))
    h = 0.1418
    for k, (x, y, g) in enumerate(((0, 0, 0), (0.008, -0.010, 0.4), (-0.006, 0.008, -0.7), (0.004, -0.004, 0.9), (-0.004, 0.004, -0.4))):
        pallet_body(a, h - 0.0005, "deal", z=k * h, at=(x, y), turn=g, lite=k < 4)


# ---------------------------------------------------------------- hard cases

@prop("medical_case", limit=1024, density=900, views={"open": dict(az=-28, el=32), "detail": dict(az=-25, el=40, fov=32, at=(0, -0.05, 0.12), dist=0.8)})
def medical_case(a):
    """Emergency drug case: white rotomould, red latches and band, foam bed half stripped of vials."""
    a.mat("shell", plastic("b6b3a7", 0.46, wear=0.55, dirt=0.55, texture=0.7))
    foam(a)
    K.hardcase(a, "shell", -0.2845, 0.2845, -0.2055, 0.1740, 0.2415, 0.145, 0.028, "red", 3, (-0.165, 0.165), 0.15, name=True)
    z = 0.128
    vials = [geo.circle(0.0125, 14, (-0.225 + i * 0.034, 0.110 - j * 0.036)) for j in range(3) for i in range(7)]
    K.foam_bed(a, (0, -0.0125, 0), 0.520, 0.335, 0.060, z, vials + [geo.rrect(0.19, 0.110, 0.012, at=(0.135, 0.085)), geo.rrect(0.22, 0.145, 0.012, at=(-0.125, -0.080)), geo.rrect(0.20, 0.145, 0.012, at=(0.135, -0.080))])
    g = a.rng
    for j in range(3):
        for i in range(7):
            if g.random() < 0.62:
                x, y = -0.225 + i * 0.034, 0.0975 - j * 0.036
                a.lathe("bottle" if j else "clear", [(0, 0), (0.0108, 0), (0.0108, 0.040), (0.007, 0.047), (0.007, 0.052)], (x, y, 0.072), n=10)
                a.lathe(("red", "blue", "zinc")[j], [(0, 0), (0.0085, 0), (0.0085, 0.009), (0, 0.009)], (x, y, 0.124), n=10)
    a.mat("gauze", fabric("bdb6a4", weave=0.0022, wear=0.2, dirt=0.3, stain=0.3, fuzz=0.6), 0.003)
    for k in range(3):
        a.add(geo.lathe([(0.004, -0.045), (0.028, -0.045), (0.030, -0.040), (0.030, 0.040), (0.028, 0.045), (0.004, 0.045)], 18, (False, False), 40), "gauze", (-0.185 + k * 0.062, -0.092, 0.095), geo.aim((0, 1, 0)))
    for k in range(4):
        a.cyl("ivory", 0.006, 0.12, (0.135, 0.045 + k * 0.016, 0.070), (1, 0, 0), 10)
        a.cyl("orange", 0.0035, 0.045, (0.215, 0.045 + k * 0.016, 0.070), (1, 0, 0), 8)
    P.paper_stack(a, (0.135, -0.092, 0.075), 0.17, 0.12, 0.010, 4, 2, 1)
    for k, (w, h) in enumerate(((0.088, 0.026), (0.026, 0.088))):
        a.sheet(100, 100, [["box", 0, 0, 100, 100, "9c231b"]], (0, -0.0125, 0.2455), (w, h), U, (0, 1, 0), part=False, mats=("shell",), wear=0.28, depth=0.008)
    a.text("EMERGENCY MEDICAL", (0, -0.2005, 0.197), 0.017, "9c231b", "cond", mats=("shell",), wear=0.25)


@prop("electronics_case", limit=1024, density=900, views={"open": dict(az=-28, el=32), "detail": dict(az=-25, el=42, fov=32, at=(0, -0.05, 0.1), dist=0.75)})
def electronics_case(a):
    """Yellow field-instrument case: handheld analyser, probes and leads in cut foam."""
    a.mat("shell", plastic("a97c1c", 0.48, wear=0.6, dirt=0.55, texture=0.7))
    foam(a)
    K.hardcase(a, "shell", -0.2645, 0.2645, -0.2155, 0.1840, 0.2205, 0.130, 0.028, "black", 3, (-0.150, 0.150), 0.14, name=True)
    K.foam_bed(a, (0, -0.0125, 0), 0.480, 0.355, 0.050, 0.113, [geo.rrect(0.125, 0.230, 0.014, at=(-0.145, 0.0)), geo.rrect(0.115, 0.135, 0.012, at=(0.0, 0.075)), geo.rrect(0.125, 0.28, 0.014, at=(0.150, 0.0)), geo.circle(0.05, 22, (0.0, -0.085))])
    with a.frame((-0.145, -0.0125, 0.0)):
        a.box("charcoal", (0.112, 0.215, 0.050), (0, 0, 0.077), r=0.010, seg=3)
        a.add(geo.plate(geo.rrect(0.086, 0.078, 0.004), 0.004, r=0.001), "screen", (0, 0.052, 0.1025))
        a.lathe("gray", [(0, 0), (0.024, 0), (0.021, 0.008), (0, 0.008)], (0, -0.022, 0.102), n=20)
        for i in range(4):
            a.cyl(("red", "black", "yellow", "black")[i], 0.006, 0.004, (-0.034 + i * 0.0225, -0.080, 0.103), n=12)
    with a.frame((0.0, 0.0625, 0.0)):
        a.mat("pcb", plastic("22432f", 0.4, wear=0.2, dirt=0.3, texture=0.2))
        a.box("pcb", (0.100, 0.118, 0.0018), (0, 0, 0.070), (0, 3, 0), r=0.0004)
        for i in range(9):
            a.box(("black", "gray", "black")[i % 3], (0.012 + 0.006 * (i % 2), 0.016, 0.005), (-0.030 + (i % 3) * 0.030, -0.038 + (i // 3) * 0.036, 0.0735), r=0.0005, seg=1)
    for k, c in enumerate(("red", "black")):
        a.tube(c, hw.coil((0.0, -0.0975, 0.056 + k * 0.010), 0.034, 3, 0.003, 2, 18, 0.05, k + 1), 0.0026, 6)
        a.cyl(c, 0.0055, 0.105, (0.128 + k * 0.036, -0.02, 0.064), (0, 1, 0), 10)
        a.rod("chrome", (0.128 + k * 0.036, 0.03, 0.064), (0.128 + k * 0.036, 0.062, 0.064), 0.0012, 6)
    a.text("SPECTRA 9 FIELD KIT", (0, -0.2105, 0.177), 0.015, "2b2723", "cond", mats=("shell",), wear=0.28)
    a.tag("HELIX INSTRUMENTS", [["S/N", "FK-90318"], ["CAL DUE", "03/31"]], (0.0, -0.0125, 0.2245), 0.10, U, (0, 1, 0), node="Lid")


@prop("research_case", limit=1024, density=800, views={"open": dict(az=-28, el=32), "detail": dict(az=-25, el=40, fov=32, at=(0, -0.05, 0.18), dist=0.9)})
def research_case(a):
    """HELIX specimen carrier: temperature readout on the rim, capped tubes nested in foam, one missing."""
    a.mat("shell", plastic("8f938f", 0.40, wear=0.45, dirt=0.5, texture=0.5))
    foam(a, "foam", "33363a")
    K.hardcase(a, "shell", -0.2965, 0.2965, -0.2355, 0.2060, 0.299, 0.193, 0.032, "charcoal", 3, (-0.180, 0.180), 0.16, side_ribs=2)
    holes = [geo.circle(0.021, 20, (-0.200 + i * 0.066, 0.085 - j * 0.066)) for j in range(2) for i in range(5)]
    K.foam_bed(a, (0, -0.011, 0), 0.545, 0.395, 0.078, 0.176, holes + [geo.rrect(0.150, 0.33, 0.014, at=(0.180, 0.0)), geo.rrect(0.30, 0.12, 0.014, at=(-0.085, -0.095))])
    a.mat("fluid", plastic("35502f", 0.18, wear=0.0, dirt=0.1, texture=0.0))
    for j in range(2):
        for i in range(5):
            if (i, j) == (3, 1):
                continue
            x, y = -0.200 + i * 0.066, 0.074 - j * 0.066
            a.lathe("clear", [(0, 0), (0.0165, 0), (0.0175, 0.006), (0.0175, 0.112)], (x, y, 0.082), n=14)
            a.lathe("fluid", [(0, 0), (0.0155, 0.002), (0.0155, 0.06 + 0.012 * (i % 3)), (0, 0.06 + 0.012 * (i % 3))], (x, y, 0.084), n=12)
            a.lathe("alu", [(0, 0), (0.0190, 0), (0.0190, 0.014), (0.016, 0.018), (0, 0.018)], (x, y, 0.188), n=16)
    with a.frame((0.180, -0.011, -0.012)):
        a.box("charcoal", (0.135, 0.30, 0.07), (0, 0, 0.133), r=0.008)
        a.add(geo.plate(geo.rrect(0.095, 0.06, 0.004), 0.004, r=0.001), "screen", (0, 0.09, 0.169))
        for i in range(3):
            a.cyl(("led_red", "gray", "gray")[i], 0.005, 0.004, (-0.03 + i * 0.03, 0.035, 0.169), n=12)
        a.text("KEEP BELOW -20", (0, -0.05, 0.1685), 0.012, "c9c5b4", "cond", U, (0, 1, 0), mats=("charcoal",), wear=0.2)
    for k in range(6):
        a.lathe("ivory", [(0, 0), (0.030, 0), (0.030, 0.008), (0, 0.008)], (-0.180 + k % 3 * 0.072, -0.106, 0.084 + (k // 3) * 0.010), n=18)
    a.text("HELIX", (-0.10, -0.011, 0.303), 0.060, "2f5f46", "slab", U, (0, 1, 0), mats=("shell",), wear=0.28, depth=0.01)
    a.warn("BIOLOGICAL SAMPLE", ["Trained staff only.", "Report any breach."], (0.145, -0.011, 0.2995), 0.11, U, (0, 1, 0), "x", node="Lid")


@prop("pharma_case", limit=1024, density=700, views={"open": dict(az=-28, el=30), "detail": dict(az=-25, el=36, fov=32, at=(0, -0.05, 0.28), dist=1.0)})
def pharma_case(a):
    """Powered cold-chain carrier: insulated lid, side vents, status panel, dosing ampoules in racks."""
    a.mat("shell", plastic("b3b4ae", 0.42, wear=0.45, dirt=0.5, texture=0.5))
    a.mat("liner", plastic("7f8d95", 0.35, wear=0.2, dirt=0.4))
    foam(a, "foam", "b0aea2")
    K.hardcase(a, "shell", -0.331, 0.331, -0.2275, 0.2135, 0.4045, 0.292, 0.034, "blue", 2, (-0.205, 0.205), 0.0, side_ribs=0)
    K.foam_bed(a, (0, -0.005, 0), 0.625, 0.393, 0.13, 0.273, [geo.rrect(0.27, 0.33, 0.016, at=(-0.150, 0)), geo.rrect(0.27, 0.33, 0.016, at=(0.150, 0))], "liner")
    for s in (-1, 1):
        a.box("ivory", (0.255, 0.315, 0.03), (s * 0.150, -0.005, 0.162), r=0.004)
        for i in range(6):
            for j in range(7):
                if a.rng.random() < 0.80:
                    x, y = s * 0.150 - 0.100 + i * 0.040, -0.005 - 0.126 + j * 0.042
                    a.lathe("clear" if (i + j) % 3 else "bottle", [(0, 0), (0.0115, 0), (0.0115, 0.052), (0.0065, 0.060), (0.0065, 0.066)], (x, y, 0.177), n=8)
                    a.lathe("alu", [(0, 0), (0.0085, 0), (0.0085, 0.009), (0, 0.009)], (x, y, 0.241), n=8)
    f, R = P.fr((0, -0.2240, 0.165))
    a.add(geo.plate(geo.rrect(0.25, 0.115, 0.012), 0.012, r=0.003, seg=2), "charcoal", f(0, 0, 0.004), R)
    a.add(geo.plate(geo.rrect(0.105, 0.060, 0.004), 0.002), "screen", f(-0.050, 0.010, 0.0105), R)
    a.text("-18.4", f(-0.050, 0.010, 0.0115), 0.030, "5f9a78", "mono", mats=("screen",), wear=0.0, depth=0.004)
    for i in range(3):
        a.add(geo.rounded_box((0.020, 0.014, 0.004), 0.003, 2), "gray", f(0.035 + i * 0.028, -0.010, 0.0115), R)
    a.cyl("led_green", 0.004, 0.003, f(0.035, 0.026, 0.011), F, 10)
    a.text("COLD CHAIN", f(0.055, -0.040, 0.010), 0.010, "c5c8c4", "cond", mats=("charcoal",), wear=0.12)
    for s in (-1, 1):
        K.bail(a, (s * 0.3285, -0.005, 0.235), 0.14, 0.045, (s, 0, 0), mat="black", r=0.006)
        P.vents(a, "shell", (s * 0.3268, -0.005, 0.105), 0.16, 6, 0.014, 0.005, (s, 0, 0))
    a.sheet(400, 60, [["box", 0, 0, 400, 60, "2f5878"], ["text", 200, 30, "PHARMACEUTICALS  /  DO NOT FREEZE", 22, "d5d5cc", "cond", "mm", 0.5]], (0, -0.2245, 0.354), (0.40, 0.045), part=False, mats=("shell",), wear=0.22)


@prop("weapon_case", limit=1024, density=640, views={"open": dict(az=-28, el=34), "detail": dict(az=-25, el=40, fov=34, at=(-0.2, -0.05, 0.08), dist=1.0)})
def weapon_case(a):
    """Long-arm case: rifle-shaped void in the foam, two magazines and a cleaning rod left behind."""
    a.mat("shell", plastic("2a2c2c", 0.5, wear=0.6, dirt=0.5, texture=0.7))
    foam(a, "foam", "3c3d3d")
    K.hardcase(a, "shell", -0.6355, 0.6455, -0.2255, 0.1950, 0.1505, 0.088, 0.034, "charcoal", 5, (-0.42, -0.14, 0.14, 0.42), 0.15, name=True)
    gun = [(-0.50, -0.045), (-0.485, -0.095), (-0.30, -0.070), (-0.22, -0.075), (-0.235, -0.150), (-0.185, -0.155), (-0.160, -0.075), (-0.100, -0.072), (-0.085, -0.150), (-0.030, -0.145), (-0.035, -0.065), (0.10, -0.055), (0.30, -0.045), (0.52, -0.030), (0.52, -0.002), (0.30, 0.008), (0.06, 0.018), (-0.02, 0.030), (-0.28, 0.022), (-0.49, -0.002)]
    gun = geo.fillet([(x, y + 0.085) for x, y in gun], 0.012, 2, True)
    K.foam_bed(a, (0.005, -0.015, 0), 1.225, 0.385, 0.026, 0.074, [gun, geo.rrect(0.085, 0.145, 0.012, at=(0.12, -0.115)), geo.rrect(0.085, 0.145, 0.012, at=(0.23, -0.115)), geo.rrect(0.20, 0.09, 0.012, at=(0.44, -0.12)), geo.rrect(0.24, 0.018, 0.006, at=(-0.42, -0.155))])
    for x in (0.12, 0.23):
        a.add(geo.sweep(geo.spline([(x - 0.004, -0.190, 0.044), (x, -0.13, 0.044), (x + 0.007, -0.072, 0.044)], 4), geo.rrect(0.056, 0.024, 0.003, 2), up=U), "darkmetal")
        for k in range(3):
            a.slab("darkmetal", x - 0.026, x + 0.026, -0.165 + k * 0.03, -0.160 + k * 0.03, 0.0555, 0.0575, 0.0008, texel=0.7)
    a.rod("brass", (-0.53, -0.170, 0.036), (-0.31, -0.170, 0.036), 0.0035, 8)
    P.bottle(a, "green", (0.40, -0.135, 0.044), 0.015, 0.075, 0.4, "black", rot=(90, 0, 90))
    a.text("HOLLIS ARMS", (0, -0.2205, 0.120), 0.015, "8d8b82", "cond", mats=("shell",), wear=0.2)


# ---------------------------------------------------------------- food, luggage, tools

@prop("food_box", limit=1024, density=800, views={"open": dict(az=-28, el=34), "detail": dict(az=-25, el=40, fov=34, at=(0, 0, 0.3), dist=0.9)})
def food_box(a):
    """Emergency ration carton, flaps up: tins, foil pouches and a water pack."""
    a.mat("board", paper("9a7a50", 0.88, 0.5))
    a.mat("foil", bare("9d9a8e", 0.32, rust=0.0, dirt=0.3, brushed=0.0), 0.002)
    w, d, h, t = 0.536, 0.376, 0.340, 0.004
    g = a.rng
    for s in (-1, 1):
        a.add(geo.ripple(geo.Soft((w, t, h), 0.0015, (0, 0.002, 0), lump=0.002, seed=s + 3).mesh((14, 1, 10)), 0.0015, 6), "board", (0, s * (d / 2 - t / 2), h / 2))
        a.add(geo.ripple(geo.Soft((t, d - 2 * t, h), 0.0015, (0.002, 0, 0), lump=0.002, seed=s + 8).mesh((1, 10, 10)), 0.0015, 6), "board", (s * (w / 2 - t / 2), 0, h / 2))
        a.add(geo.rounded_box((0.17, d - 0.02, t * 0.8), 0.001, 1), "board", (s * (w / 2 - 0.022), 0, h - 0.088), (0, s * -80, 0))
    a.slab("board", -w / 2 + t, w / 2 - t, -d / 2 + t, d / 2 - t, 0, t, 0)
    for n, s in (("FlapA", 1), ("FlapB", -1)):
        hd = d / 2 - 0.002
        a.add(geo.ripple(geo.Soft((w - 0.002, hd, t), 0.0015, (0, 0, 0.002), lump=0.003, seed=12 + s).mesh((14, 8, 1)), 0.0015, 5), "board", (0, s * (d / 2 - hd / 2), h + t * 0.6), node=n)
        a.pivot(n, (0, s * d / 2, h))
    z = 0.195
    a.slab("card", -w / 2 + 0.01, w / 2 - 0.01, -d / 2 + 0.01, d / 2 - 0.01, z - 0.004, z, 0.001, texel=0.6)
    for i in range(4):
        for j in range(3):
            if (i, j) in ((3, 0), (1, 2)):
                continue
            x, y = -0.215 + i * 0.083, -0.115 + j * 0.083
            P.can(a, ("red", "zinc", "green", "yellow")[(i + j) % 4], (x, y, z), 0.0385, 0.112 if (i + j) % 2 else 0.095)
    for k in range(6):
        a.add(geo.Soft((0.115, 0.165, 0.020), 0.009, (0.002, 0.002, 0.005), lump=0.006, seed=k + 1, gather=0.004).mesh((8, 10, 3)), "foil", (0.185 + 0.006 * (k % 2), -0.085, z + 0.012 + k * 0.019), (0, 0, g.uniform(-9, 9)))
    P.bottle(a, "clear", (0.195, 0.10, z), 0.034, 0.136, 0.36, "blue", label="3f6c8f")
    a.text("24H RATION  x12", (0, -d / 2 - 0.002, 0.205), 0.040, "2d251d", "cond", mats=("board",), wear=0.24, depth=0.012)
    a.text("CIVIL RELIEF AGENCY", (0, -d / 2 - 0.002, 0.150), 0.024, "2d251d", "cond", mats=("board",), wear=0.24, depth=0.012)
    a.sheet(60, 60, [["poly", [[30, 6], [54, 48], [6, 48]], None, "2d251d", 3], ["box", 8, 52, 44, 4, "2d251d"]], (-0.21, -d / 2 - 0.002, 0.075), (0.06, 0.06), part=False, mats=("board",), wear=0.2, depth=0.012)


@prop("food_cooler", limit=1024, density=700, views={"open": dict(az=-28, el=32), "detail": dict(az=-25, el=34, fov=34, at=(0.0, 0, 0.28), dist=1.1)})
def food_cooler(a):
    """Blow-moulded picnic cooler: swing handles, drain plug, scummed melt-water and tins inside."""
    a.mat("body", plastic("2f5573", 0.45, wear=0.55, dirt=0.55, texture=0.6, splash=0.06))
    a.mat("white", plastic("bdb9ab", 0.42, wear=0.45, dirt=0.55, texture=0.5))
    w, d, zr = 0.700, 0.405, 0.346
    K.tub(a, "body", [(w - 0.075, d - 0.065, 0.040, 0.0), (w - 0.060, d - 0.050, 0.045, 0.008), (w - 0.045, d - 0.036, 0.050, 0.075), (w - 0.040, d - 0.030, 0.050, 0.078), (w - 0.018, d - 0.010, 0.055, zr - 0.020), (w - 0.016, d - 0.008, 0.055, zr - 0.004)], n=5, caps=(True, False))
    K.tub(a, "white", [(w - 0.010, d - 0.002, 0.056, zr - 0.016), (w - 0.006, d + 0.002, 0.058, zr - 0.012), (w - 0.006, d + 0.002, 0.058, zr), (w - 0.050, d - 0.042, 0.045, zr), (w - 0.062, d - 0.054, 0.042, zr - 0.010), (w - 0.100, d - 0.092, 0.035, 0.040)], n=5, caps=(False, True))
    K.tub(a, "white", [(w - 0.054, d - 0.046, 0.044, zr + 0.045), (w - 0.052, d - 0.044, 0.044, zr + 0.003), (w + 0.004, d + 0.008, 0.060, zr + 0.003), (w + 0.006, d + 0.010, 0.061, zr + 0.016), (w - 0.004, d, 0.058, zr + 0.050), (w - 0.030, d - 0.026, 0.050, zr + 0.066), (w - 0.10, d - 0.10, 0.030, zr + 0.068), (w - 0.115, d - 0.115, 0.026, zr + 0.063)], n=5, node="Lid")
    for k in range(5):
        a.add(geo.rounded_box((0.46, 0.010, 0.006), 0.0025, 1), "white", (0, -0.10 + k * 0.05, zr + 0.0655), node="Lid")
    a.add(geo.rounded_box((0.14, 0.022, 0.018), 0.006, 2), "white", (0, -0.210, zr + 0.022), node="Lid")
    a.pivot("Lid", (0, d / 2 - 0.002, zr + 0.002))
    for s in (-0.2, 0.2):
        a.cyl("white", 0.008, 0.07, (s, d / 2 + 0.002, zr + 0.002), (1, 0, 0), 12)
    for s in (-1, 1):
        x = s * (w / 2 - 0.004)
        for y in (-0.145, 0.145):
            a.lathe("white", [(0, 0), (0.026, 0), (0.024, 0.010), (0, 0.012)], (x, y, 0.262), (s, 0, 0), 18)
        loop = geo.fillet([(x + s * 0.008, -0.145, 0.262), (x + s * 0.040, -0.145, 0.222), (x + s * 0.040, 0.145, 0.222), (x + s * 0.008, 0.145, 0.262)], 0.035, 5)
        a.add(geo.sweep(loop, geo.rrect(0.022, 0.013, 0.005, 3), up=(s, 0, 0.6)), "white")
        a.tube("white", [(x + s * 0.0395, -0.055, 0.222), (x + s * 0.0395, 0.055, 0.222)], 0.0115, 12)
    a.lathe("white", [(0, 0), (0.019, 0), (0.017, 0.010), (0.008, 0.011), (0.008, 0.016), (0, 0.016)], (w / 2 - 0.022 - 0.12, -d / 2 + 0.016, 0.040), F, 18)
    a.mat("melt", plastic("4c4a39", 0.05, wear=0.0, dirt=0.2, texture=0.0, bleach=0.0))
    a.add(geo.plate(geo.rrect(w - 0.093, d - 0.085, 0.036), 0.002), "melt", (0, 0, 0.145))
    for x, y, r, g in ((-0.20, -0.05, 14, "red"), (-0.10, 0.05, -60, "zinc"), (0.03, -0.06, 40, "green"), (0.20, 0.02, 80, "red"), (0.12, 0.07, -20, "zinc")):
        P.can(a, g, (x, y, 0.135), 0.033, 0.12, (72, 0, r))
    P.bottle(a, "bottle", (-0.02, 0.02, 0.15), 0.031, 0.22, 0.36, "yellow", rot=(80, 0, 115), label="c3b78c")
    a.text("Northcamp", (0, -d / 2 + 0.006, 0.215), 0.040, "c9c6ba", "slab", mats=("body",), wear=0.28, depth=0.02)


@prop("suitcase", limit=1024, density=760, views={"open": dict(az=-20, el=16), "detail": dict(az=-30, el=14, fov=34, at=(0, -0.05, 0.45), dist=1.1)})
def suitcase(a):
    """Cabin case on castors, handle up, clothes spilling from the front shell."""
    a.mat("abs", plastic("33475a", 0.38, wear=0.6, dirt=0.5, texture=0.7))
    a.mat("shirt", fabric("8a8474", weave=0.002, wear=0.2, dirt=0.4, stain=0.4, fuzz=0.5), 0.003)
    a.mat("knit", fabric("5c3a33", weave=0.005, wear=0.3, dirt=0.4, stain=0.3, fuzz=1.0), 0.003)
    z0, z1, w = 0.060, 0.640, 0.452
    zc, h = (z0 + z1) / 2, z1 - z0
    ym = 0.012
    ring = lambda ww, hh, r, y: [(x, y * 1.175, zc + z) for x, z in geo.rrect(ww, hh, r, 5)]
    back = [ring(w - 0.040, h - 0.040, 0.034, 0.118), ring(w - 0.014, h - 0.014, 0.046, 0.108), ring(w, h, 0.052, 0.088), ring(w, h, 0.052, ym + 0.006), ring(w - 0.010, h - 0.010, 0.048, ym + 0.006), ring(w - 0.014, h - 0.014, 0.046, 0.085), ring(w - 0.05, h - 0.05, 0.030, 0.108)]
    front = [ring(w - 0.05, h - 0.05, 0.030, -0.104), ring(w - 0.014, h - 0.014, 0.046, -0.080), ring(w - 0.010, h - 0.010, 0.048, ym - 0.006), ring(w, h, 0.052, ym - 0.006), ring(w, h, 0.052, -0.086), ring(w - 0.014, h - 0.014, 0.046, -0.106), ring(w - 0.040, h - 0.040, 0.034, -0.116)]
    a.add(geo.smooth(geo.grid_skin(back, True, (True, True)), 40), "abs")
    a.add(geo.smooth(geo.grid_skin(front, True, (True, True)), 40), "abs", node="Front")
    for k in range(7):
        x = -0.150 + k * 0.050
        a.add(geo.sweep([(x, -0.1362, z0 + 0.05), (x, -0.1362, z1 - 0.05)], geo.rrect(0.018, 0.008, 0.003, 2), up=F), "abs", node="Front")
        a.add(geo.sweep([(x, 0.1372, z0 + 0.05), (x, 0.1372, z1 - 0.05)], geo.rrect(0.018, 0.008, 0.003, 2), up=B), "abs")
    for n, y in (("Body", ym + 0.0035), ("Front", ym - 0.0035)):
        loop = [(x, y, zc + z) for x, z in geo.rrect(w + 0.003, h + 0.003, 0.053, 5)]
        a.add(geo.sweep(loop, geo.rrect(0.0065, 0.004, 0.0015), True, up=(0, 1, 0)), "rubber", node=n, texel=0.6)
    a.pivot("Front", (-w / 2, ym, zc))
    a.box("chrome", (0.012, 0.010, 0.030), (w / 2 + 0.002, ym, zc + 0.06), r=0.003)
    # Castors, side handle, telescopic handle.
    for sx in (-0.175, 0.175):
        for sy in (-0.075, 0.085):
            n = "Front" if sy < 0 else "Body"
            a.box("black", (0.050, 0.046, 0.030), (sx, sy, 0.058), r=0.008, seg=2, node=n)
            for k in (-0.011, 0.011):
                a.cyl("rubber", 0.0235, 0.014, (sx + k, sy + 0.004, 0.026), (1, 0, 0), 18, bevel=0.003, node=n)
            a.cyl("zinc", 0.004, 0.040, (sx, sy + 0.004, 0.026), (1, 0, 0), 8, node=n)
    for sx in (-0.085, 0.085):
        a.rod("alu", (sx, 0.100, z1 - 0.02), (sx, 0.100, 0.945), 0.0075, 12)
        a.box("black", (0.034, 0.030, 0.016), (sx, 0.100, z1 + 0.006), r=0.004)
    a.add(geo.sweep(geo.spline([(-0.100, 0.100, 0.944), (0, 0.100, 0.951), (0.100, 0.100, 0.944)], 5), geo.rrect(0.030, 0.026, 0.009, 4), up=U), "black")
    K.bail(a, (0.0, 0.058, z1 - 0.002), 0.15, 0.018, U, (0, 1, 0), "black", r=0.0055)
    a.add(geo.rounded_box((0.046, 0.0012, 0.075), 0.0005, 1), "card", (0.110, 0.075, z1 + 0.042), (8, 14, 10))
    a.tube("black", geo.spline([(0.075, 0.060, z1 + 0.012), (0.092, 0.068, z1 + 0.040), (0.104, 0.074, z1 + 0.074)], 4), 0.0016, 6)
    # Packed clothes held by crossed straps.
    for k, m in enumerate(("shirt", "knit", "shirt", "knit", "shirt")):
        a.add(geo.Soft((0.35 - 0.02 * (k % 2), 0.055, 0.10), 0.022, (0.006, 0.006, 0.004), lump=0.016, seed=k + 2, gather=0.006).mesh((14, 5, 6)), m, (0.004 * (k % 3), 0.045, z0 + 0.085 + k * 0.102), (0, 2 * (k % 3 - 1), 0))
    for s in (-1, 1):
        a.bar("webbing", (s * 0.19, 0.012, z0 + 0.06), (-s * 0.19, 0.012, z1 - 0.06), 0.022, 0.0016, 0.0005, up=(0, 1, 0))


@prop("tool_box", limit=1024, density=900, views={"open": dict(az=-28, el=32), "detail": dict(az=-25, el=34, fov=32, at=(0.0, 0, 0.16), dist=0.85)})
def tool_box(a):
    """Hip-roof steel toolbox, lift-out tray and a working kit underneath."""
    a.mat("red", painted("7d2219", wear=0.7, rust=0.55, rough=0.42, dirt=0.5))
    x, y, z1 = 0.2475, 0.1100, 0.168
    P.carcass(a, "red", -x, x, -y, y, 0.0, z1, 0.0012, 0, top=False)
    a.slab("red", -x + 0.0012, x - 0.0012, -y, -y + 0.0012, 0.0, z1, 0)
    for s in (-1, 1):
        a.add(geo.sweep([(-x, s * (y - 0.0004), z1), (x, s * (y - 0.0004), z1)], geo.circle(0.0028, 8)), "red")
        a.add(geo.sweep([(-x + 0.03, s * (y + 0.0005), 0.040), (x - 0.03, s * (y + 0.0005), 0.040)], geo.circle(0.0035, 8)), "red")
        a.add(geo.sweep([(-x + 0.03, s * (y + 0.0005), 0.125), (x - 0.03, s * (y + 0.0005), 0.125)], geo.circle(0.0035, 8)), "red")
    n = "Lid"
    prof = [(-y - 0.004, z1 - 0.012), (-y - 0.004, z1 + 0.018), (-0.045, z1 + 0.066), (0.045, z1 + 0.066), (y + 0.004, z1 + 0.018), (y + 0.004, z1 - 0.012)]
    skin = [[(px, py, pz) for py, pz in geo.fillet(prof, 0.008, 3)] for px in (-x - 0.004, x + 0.004)]
    ob = geo.grid_skin(skin, False)
    if ob.data.polygons[len(ob.data.polygons) // 2].normal.z < 0:
        ob.data.flip_normals()
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.0014, "offset": -1}))
    a.add(geo.smooth(ob, 40), "red", node=n)
    for s in (-1, 1):
        P.prism(a, "red", prof, s * (x + 0.0035) - 0.0007, s * (x + 0.0035) + 0.0007, r=0, node=n)
    a.pivot(n, (0, y + 0.006, z1 - 0.004))
    a.cyl("steel", 0.0045, 0.44, (0, y + 0.0065, z1 - 0.004), (1, 0, 0), 10)
    for sx in (-0.13, 0.13):
        K.latch(a, (sx, -y - 0.0045, z1 - 0.008), 0.034, 0.056, lid=n, steel="chrome", depth=0.010)
    a.tube("chrome", geo.fillet([(-0.085, 0, z1 + 0.062), (-0.085, 0, 0.292), (0.085, 0, 0.292), (0.085, 0, z1 + 0.062)], 0.016, 5), 0.0042, 10, node=n)
    a.add(geo.lathe([(0, -0.052), (0.0105, -0.052), (0.0115, -0.03), (0.0115, 0.03), (0.0105, 0.052), (0, 0.052)], 14, (False, False)), "black", (0, 0, 0.2885), geo.aim((1, 0, 0)), node=n)
    # Tray and tools.
    P.carcass(a, "red", -0.225, 0.225, -0.088, 0.088, 0.105, 0.150, 0.001, 0, top=False)
    a.slab("red", -0.224, 0.224, -0.088, -0.087, 0.105, 0.150, 0)
    a.slab("red", -0.06, -0.059, -0.087, 0.087, 0.106, 0.148, 0)
    K.spanner(a, (0.07, 0.045, 0.111), (0, 0, 86), 0.20)
    K.spanner(a, (0.09, 0.020, 0.111), (0, 0, 92), 0.17)
    K.screwdriver(a, (0.08, -0.018, 0.121), (0, 0, -88), 0.21, "yellow")
    K.screwdriver(a, (0.06, -0.052, 0.121), (0, 0, 94), 0.19, "red")
    K.tape_roll(a, (-0.140, 0.015, 0.107), 0.046, 0.024, "black")
    for k in range(7):
        a.bolt("zinc", (-0.18 + 0.02 * k, -0.062 + 0.012 * (k % 3), 0.112), (0.3, 0.4 * (k % 3 - 1), 1), 0.0065, washer=False)
    a.text("HARLAN", (0, -y - 0.0015, 0.083), 0.030, "c7c2b0", "slab", mats=("red",), wear=0.34)
