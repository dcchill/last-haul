"""Kitchen, bathroom and break-room fixtures."""
import math
from mathutils import Vector as V, Matrix, noise
from forge import geo, hardware as hw, parts as P
from forge.registry import prop
from forge.surface import painted, bare, plastic, paper, fabric, wood, ceramic

F, U = (0, -1, 0), (0, 0, 1)
SIDE = {"L": -1, "R": 1}


def panel_door(a, n, mat, x0, x1, z0, z1, y, side, pull=True, steel="zinc", t=0.019, low=False):
    """Framed cabinet door with a bevelled centre panel, concealed hinges and a bar pull."""
    P.leaf(a, mat, x0, x1, z0, z1, y, t, n, 0.003, 0.004, holes=[geo.rrect(x1 - x0 - 0.11, z1 - z0 - 0.11, 0.003)], grain="y")
    a.add(geo.plate(geo.rrect(x1 - x0 - 0.108, z1 - z0 - 0.108, 0.003), 0.010, r=0.0045, seg=2), mat, ((x0 + x1) / 2, y + 0.0125, (z0 + z1) / 2), geo.aim(F), node=n, grain="y")
    if n != "Body":
        hx = x0 if side == "L" else x1
        a.pivot(n, (hx, y + t, z0))
        for z in (z0 + 0.09, z1 - 0.09):
            s = 1 if side == "L" else -1
            a.cyl(steel, 0.016, 0.006, (hx + s * 0.024, y + t + 0.003, z), (0, 1, 0), 14, node=n, texel=0.6)
            a.box(steel, (0.045, 0.014, 0.014), (hx + s * 0.020, y + t + 0.010, z), r=0.002, node=n, texel=0.6)
    if pull:
        s = 1 if side == "L" else -1
        px = (x1 if side == "L" else x0) - s * 0.032
        P.d_pull(a, "chrome", V((px, y, (z0 + 0.12) if low else (z1 - 0.12))), 0.096, 0.012, 0.0036, vertical=True, node=n)


@prop("kitchen_counter", views={"detail": dict(az=-35, el=30, fov=36, at=(0.45, -0.05, 0.95), dist=1.5), "open": dict(az=-20, el=8)})
def kitchen_counter(a):
    """Fitted kitchen run: four base doors hanging at odd angles, pressed sink, tiled splash, wall cupboards."""
    a.mat("face", painted("8f927f", wear=0.25, rust=0.0, rough=0.52, dirt=0.55, base="a98a5e"))
    a.mat("carcass", wood("a98b63", "7b5a35", 0.1, wear=0.4, dirt=0.65))
    a.mat("top", plastic("6a655a", 0.42, wear=0.6, dirt=0.6, texture=0.7))
    a.mat("tile", ceramic("c3bda9", 0.22, dirt=0.6, wear=0.35))
    a.mat("grout", paper("6d6557", 0.95, 0.8))
    y0, y1, zt = -0.300, 0.310, 0.870
    a.slab("charcoal", -1.18, 1.18, y0 + 0.05, y0 + 0.066, 0.01, 0.11, 0.001)
    for x in (-1.191, -0.6, 0.0, 0.6, 1.191):
        a.slab("carcass", x - 0.009, x + 0.009, y0, y1, 0.012 if abs(x) > 1 else 0.10, zt if x != 0.6 else 0.715, 0.0015, grain="z")
    a.slab("carcass", -1.19, 1.19, y0 + 0.002, y1, 0.105, 0.122, 0.001)
    a.slab("carcass", -1.19, 1.19, y1 - 0.006, y1 - 0.001, 0.11, zt, 0, texel=0.5)
    for k in (0, 1, 3):
        a.slab("carcass", -1.19 + k * 0.6, -0.61 + k * 0.6, y0 + 0.06, y1 - 0.006, 0.47, 0.486, 0.001)
    a.slab("carcass", -1.19, 1.19, y0, y0 + 0.018, zt - 0.05, zt, 0.001)
    # Worktop with a rolled front edge and a sink cut-out.
    cx = 0.4975
    edge = [(y0 - 0.032, zt + 0.003), (y0 - 0.030, zt), (y1 + 0.006, zt), (y1 + 0.006, zt + 0.038), (y0 - 0.018, zt + 0.038), (y0 - 0.028, zt + 0.034), (y0 - 0.032, zt + 0.024)]
    cut = [(min(y, -0.195), z) for y, z in edge]
    for x0, x1 in ((-1.215, cx - 0.27), (cx + 0.27, 1.215)):
        P.prism(a, "top", edge, x0, x1, r=0)
    P.prism(a, "top", cut, cx - 0.2695, cx + 0.2695, r=0)
    a.slab("top", cx - 0.2695, cx + 0.2695, 0.195, y1 + 0.006, zt, zt + 0.038)
    # Pressed sink: rolled flange, tapering bowl, drainer ribs on the left.
    P.shell(a, "stainless", [(0.565, 0.43, 12, cx, 0, zt + 0.0385), (0.575, 0.44, 12, cx, 0, zt + 0.0400), (0.570, 0.435, 12, cx, 0, zt + 0.0425), (0.520, 0.375, 10, cx, 0, zt + 0.0425), (0.505, 0.36, 9, cx, 0, zt + 0.034), (0.480, 0.335, 8, cx, 0, zt - 0.06), (0.455, 0.31, 7, cx, 0, zt - 0.115), (0.40, 0.26, 5, cx, 0, zt - 0.129), (0.10, 0.08, 2, cx, 0, zt - 0.133)], 44)
    a.lathe("chrome", [(0.016, 0.001), (0.040, 0.001), (0.042, 0.003), (0.030, 0.0035), (0.020, 0.0015)], (cx, 0, zt - 0.1335), n=22)
    a.cyl("void", 0.019, 0.001, (cx, 0, zt - 0.1325), n=16, bevel=0)
    for k in range(9):
        a.add(geo.sweep([(cx - 0.31, -0.15 + k * 0.034, zt + 0.0385), (cx - 0.68, -0.15 + k * 0.034, zt + 0.0385)], geo.circle(0.0035, 6), up=U), "stainless", texel=0.6)
    a.slab("stainless", cx - 0.70, cx - 0.29, -0.175, 0.150, zt + 0.0385, zt + 0.0405, 0.0008)
    P.tap(a, (cx, 0.235, zt + 0.039), 0.17, 0.235, spread=0.10)
    for k in range(3):
        a.tube("copper" if k < 2 else "ivory", geo.fillet([(cx - 0.08 + k * 0.08, 0.22 - 0.05 * (k == 2), 0.73), (cx - 0.08 + k * 0.08, 0.22 - 0.05 * (k == 2), 0.46 + 0.1 * (k == 2)), (cx + 0.02 + k * 0.08, y1 - 0.01, 0.44 + 0.1 * (k == 2))], 0.05, 6), 0.0075 if k < 2 else 0.020, 10, texel=0.7)
    # Things left in the cupboards.
    for x, y, r, h, m in ((-0.98, -0.10, 0.037, 0.11, "zinc"), (-0.89, -0.06, 0.037, 0.11, "red"), (-0.94, 0.02, 0.037, 0.11, "zinc"), (-0.80, -0.12, 0.05, 0.075, "green")):
        P.can(a, m, (x, y, 0.486), r, h)
    P.carton(a, (0.30, 0.24, 0.20), (-0.88, 0.0, 0.122), 5, "DRY GOODS")
    P.bottle(a, "white", (0.30, -0.12, 0.122), 0.042, 0.25, 0.35, "red", label="4d6b8a")
    P.bottle(a, "green", (0.40, -0.05, 0.122), 0.038, 0.21, 0.35, "white")
    a.lathe("gray", [(0, 0), (0.10, 0), (0.125, 0.20), (0.13, 0.20), (0.13, 0.208), (0.118, 0.205), (0.096, 0.01), (0, 0.01)], (0.28, 0.08, 0.122), n=24)
    for k, (m, w) in enumerate((("ivory", 0.12), ("ivory", 0.12), ("ivory", 0.118), ("iron", 0.10))):
        a.lathe(m, [(0, 0), (w * 0.6, 0), (w, 0.014), (w * 1.02, 0.018), (w * 0.62, 0.007), (0, 0.007)], (0.90, -0.05, 0.486 + k * 0.010), n=26)
    for k, (s, g) in enumerate((("L", 0), ("R", 0), ("L", 0), ("R", 0))):
        x0 = -1.196 + k * 0.6 + (0.0 if k else 0.0)
        panel_door(a, f"Door{k + 1}", "face", x0, x0 + 0.594, 0.127, zt - 0.005, y0 - 0.0205, s)
    # Splash back: two courses of hand-sized tile, some gone.
    a.slab("grout", -1.19, 1.19, y1 - 0.004, y1 + 0.002, zt + 0.038, 1.140, 0)
    for j in range(2):
        for i in range(21):
            if (i * 7 + j * 5) % 23 in (4, 11):
                continue
            a.add(geo.rounded_box((0.1095, 0.112, 0.007), 0.002, 1), "tile", (-1.1325 + i * 0.1133, y1 - 0.0065, zt + 0.099 + j * 0.1155), geo.aim(F))
    # Wall cupboards: closed, one door dropped on its hinge.
    wz0, wz1, wy = 1.405, 2.10, 0.022
    for x in (-1.19, 0.0, 1.19):
        a.slab("carcass" if x == 0 else "face", x - 0.009, x + 0.009, wy, y1 + 0.008, wz0, wz1 - 0.02, 0.0015, grain="z")
    a.slab("face", -1.199, 1.199, wy, y1 + 0.008, wz0, wz0 + 0.018, 0.0015)
    a.slab("face", -1.215, 1.215, wy - 0.034, y1 + 0.008, wz1 - 0.024, wz1, 0.005, 2)
    for k in range(4):
        x0 = -1.196 + k * 0.6
        s = "LRLR"[k]
        if k == 3:
            with a.frame((x0 + 0.594, 0, wz1 - 0.03), (0, -1.6, 0)):
                panel_door(a, "Body", "face", -0.590, 0.0, -0.655, -0.004, wy - 0.0205, s, low=True)
        else:
            panel_door(a, "Body", "face", x0, x0 + 0.594, wz0 + 0.004, wz1 - 0.030, wy - 0.0205, s, low=True)
    # On the worktop.
    a.lathe("iron", [(0, 0), (0.095, 0), (0.118, 0.018), (0.122, 0.045), (0.126, 0.047), (0.118, 0.046), (0.112, 0.018), (0, 0.010)], (-0.75, 0.0, zt + 0.0385), n=28)
    a.bar("iron", (-0.75, -0.11, zt + 0.075), (-0.70, -0.27, zt + 0.095), 0.022, 0.010, 0.004, 2)
    a.slab("pine", -0.42, -0.10, -0.12, 0.10, zt + 0.0385, zt + 0.056, 0.005, 2)
    P.bottle(a, "bottle", (-1.02, 0.18, zt + 0.0385), 0.034, 0.23, 0.36, "black", label="c9bd97")
    P.can(a, "zinc", (-1.10, 0.05, zt + 0.0385), 0.037, 0.11)


@prop("stove", views={"open": dict(az=-30, el=24)}, density=420)
def stove(a):
    """Enamelled four-burner gas cooker: cast pan stands, five taps, drop-down oven door with a clouded window."""
    a.mat("enamel", ceramic("bdb7a4", 0.24, dirt=0.75, wear=0.7, rust=0.8))
    a.mat("cast", bare("2b2a28", 0.72, rust=0.45, dirt=0.5, brushed=0.0))
    a.mat("oven", ceramic("2a2c30", 0.35, dirt=0.8, wear=0.4))
    y0, y1 = -0.285, 0.320
    for x in (-0.33, 0.33):
        for y in (-0.24, 0.27):
            P.foot(a, (x, y, 0), 0.020, 0.05)
    P.carcass(a, "enamel", -0.375, 0.375, y0, y1, 0.04, 0.885, 0.0016, 0.022, inner="oven")
    # Hob pan: shallow dish with a rolled edge, and an upstand behind.
    P.shell(a, "enamel", [(0.748, 0.618, 30, 0, 0.012, 0.878), (0.750, 0.622, 30, 0, 0.012, 0.892), (0.742, 0.614, 26, 0, 0.012, 0.897), (0.712, 0.584, 22, 0, 0.012, 0.8955), (0.700, 0.572, 20, 0, 0.012, 0.886), (0.60, 0.48, 14, 0, 0.012, 0.8845)], 44, texel=1.0)
    a.slab("enamel", -0.372, 0.372, 0.296, 0.322, 0.888, 0.940, 0.008, 3)
    for k in range(11):
        a.add(geo.plate(geo.rrect(0.034, 0.006, 0.0028), 0.0006), "void", (-0.25 + k * 0.05, 0.2958, 0.916), geo.aim(F), texel=0.5)
    for x, y, r in ((-0.18, -0.12, 0.046), (0.18, -0.12, 0.034), (-0.18, 0.15, 0.034), (0.18, 0.15, 0.040)):
        a.lathe("steel", [(0, 0), (r * 1.5, 0), (r * 1.46, 0.003), (r * 1.1, 0.004), (r * 1.1, 0.012), (0, 0.012)], (x, y, 0.8845), n=26)
        a.lathe("cast", [(0, 0), (r * 1.02, 0), (r * 1.05, 0.004), (r, 0.009), (r * 0.5, 0.011), (0, 0.011)], (x, y, 0.8965), n=26)
        a.cyl("white", 0.0035, 0.020, (x + r * 1.28, y, 0.896), n=8, bevel=0)
    for s in (-1, 1):
        z = 0.922
        # Cast grid over each pair of burners.
        loop = geo.fillet([(s * 0.035, -0.235, z), (s * 0.325, -0.235, z), (s * 0.325, 0.262, z), (s * 0.035, 0.262, z)], 0.02, 4, True)
        a.add(geo.sweep(loop, geo.rrect(0.011, 0.009, 0.0025, 2), True, up=U), "cast")
        a.bar("cast", (s * 0.035, 0.015, z), (s * 0.325, 0.015, z), 0.010, 0.010, 0.002)
        for y in (-0.12, 0.15):
            for q in range(4):
                t = math.radians(q * 90)
                d = V((math.cos(t), math.sin(t), 0))
                far = 0.135 if q % 2 == 0 else (0.112 if (q == 3) == (y < 0) else 0.130)
                a.bar("cast", V((s * 0.18, y, z + 0.004)) + d * 0.030, V((s * 0.18, y, z + 0.001)) + d * far, 0.008, 0.012, 0.002)
        for x, y in ((0.035, -0.235), (0.325, -0.235), (0.325, 0.262), (0.035, 0.262)):
            a.cyl("cast", 0.006, 0.036, (s * x * 0.985, y * 0.985, 0.903), n=8, bevel=0)
    # Control strip.
    a.slab("enamel", -0.374, 0.374, y0 - 0.026, y0 + 0.002, 0.765, 0.880, 0.010, 3)
    yy = y0 - 0.026
    for k, x in enumerate((-0.29, -0.175, -0.06, 0.055, 0.17)):
        P.dial_knob(a, "black", V((x, yy, 0.822)), 0.0215, 0.019, turn=(0, 0, 140, 0, 60)[k])
        a.text("0", (x, yy, 0.858), 0.010, "2b2b2b", "mono", mats=("enamel",), wear=0.2)
    a.lathe("chrome", [(0, 0), (0.024, 0), (0.0245, 0.004), (0.021, 0.006), (0, 0.004)], (0.285, yy, 0.822), F, 26)
    a.text("KESTREL", (0.285, yy, 0.858), 0.012, "3a3a3a", "slab", mats=("enamel",), wear=0.2)
    # Oven cavity with runners and shelf.
    P.carcass(a, "oven", -0.285, 0.285, y0 + 0.004, 0.22, 0.262, 0.735, 0.0016, 0.0)
    for x0, x1, z0, z1 in ((-0.373, -0.284, 0.245, 0.762), (0.284, 0.373, 0.245, 0.762), (-0.373, 0.373, 0.238, 0.264), (-0.373, 0.373, 0.734, 0.765)):
        a.slab("oven", x0, x1, y0 - 0.001, y0 + 0.004, z0, z1, 0.0005, texel=0.7)
    a.rod("zinc", (-0.275, y0 + 0.05, 0.47), (0.275, y0 + 0.05, 0.47), 0.0035, 8)
    a.rod("zinc", (-0.275, 0.19, 0.47), (0.275, 0.19, 0.47), 0.0035, 8)
    for k in range(13):
        a.rod("zinc", (-0.264 + k * 0.044, y0 + 0.05, 0.4735), (-0.264 + k * 0.044, 0.19, 0.4735), 0.0020, 6, texel=0.6)
    a.lathe("iron", [(0, 0), (0.10, 0), (0.125, 0.03), (0.13, 0.032), (0.12, 0.03), (0.096, 0.008), (0, 0.008)], (0.06, -0.06, 0.476), n=26)
    # Door.
    n, d0 = "OvenDoor", y0 - 0.0265
    o = geo.rrect(0.744, 0.508, 0.012)
    w = geo.rrect(0.47, 0.235, 0.022, at=(0, 0.02))
    a.add(geo.plate(o, 0.026, [w], 0.006, 3), "enamel", (0, d0 + 0.0125, 0.504), geo.aim(F), node=n)
    a.add(geo.plate(geo.rrect(0.474, 0.239, 0.022), 0.003), "pane_dark", (0, d0 + 0.008, 0.524), geo.aim(F), node=n)
    a.add(geo.plate(geo.rrect(0.60, 0.42, 0.02), 0.012, [geo.rrect(0.44, 0.20, 0.015, at=(0, 0.02))], 0.003), "oven", (0, d0 + 0.0295, 0.504), geo.aim((0, 1, 0)), node=n)
    P.d_pull(a, "chrome", V((0, d0, 0.712)), 0.52, 0.0125, 0.0075, node=n)
    a.pivot(n, (0, y0 - 0.001, 0.254))
    for s in (-1, 1):
        a.cyl("zinc", 0.007, 0.05, (s * 0.30, y0 - 0.004, 0.246), (1, 0, 0), 10)
    # Warming drawer.
    P.leaf(a, "enamel", -0.372, 0.372, 0.062, 0.240, y0 - 0.0245, 0.022, r=0.006, corner=0.010, seg=3)
    a.add(geo.rounded_box((0.30, 0.012, 0.018), 0.005, 2), "chrome", (0, y0 - 0.029, 0.208))
    a.tube("brass", geo.fillet([(0.28, 0.315, 0.10), (0.28, 0.318, 0.70), (0.20, 0.318, 0.76)], 0.03, 4), 0.006, 8)


@prop("fridge", views={"open": dict(az=-22, el=12), "detail": dict(az=-25, el=8, fov=34, at=(0.1, -0.35, 1.35), dist=1.3)})
def fridge(a):
    """Rounded two-door refrigerator with notes still held by magnets; racks, crisper and spoiled food inside."""
    a.mat("enamel", ceramic("c6c2b3", 0.30, dirt=0.6, wear=0.6, rust=0.7), 0.004)
    a.mat("liner", plastic("b9bcb2", 0.35, wear=0.2, dirt=0.75))
    y0, y1 = -0.270, 0.346
    for x in (-0.31, 0.31):
        P.foot(a, (x, y0 + 0.05, 0), 0.022, 0.04)
        P.foot(a, (x, y1 - 0.06, 0), 0.022, 0.04)
    # Cabinet as a deep open shell with soft shoulders.
    o, i = geo.rrect(0.75, 1.765, 0.05, 5), geo.rrect(0.66, 1.675, 0.03, 5)
    rings = [[(x, y, 0.9165 + z) for x, z in q] for q, y in ((geo.rrect(0.73, 1.745, 0.045, 5), y1), (o, y1 - 0.012), (o, y0 + 0.004), (geo.rrect(0.744, 1.759, 0.048, 5), y0), (i, y0), (i, y0 + 0.002), (geo.rrect(0.64, 1.655, 0.025, 5), 0.25))]
    a.add(geo.smooth(geo.grid_skin(rings, True, (True, True)), 40), "enamel")
    # Plastic liner boxes sit just inside, split by the freezer floor.
    for z0, z1 in ((1.305, 1.742), (0.095, 1.245)):
        P.carcass(a, "liner", -0.318, 0.318, y0 + 0.004, 0.235, z0, z1, 0.0016, 0.0)
        for s in (-1, 1):
            a.slab("liner", s * 0.318 - 0.0135 * (s > 0), s * 0.318 + 0.0135 * (s < 0), y0 + 0.004, y0 + 0.012, z0, z1, 0.001)
    a.slab("liner", -0.33, 0.33, y0 + 0.001, 0.235, 1.244, 1.306, 0.004)
    for z in (0.42, 0.68, 0.96):
        for y in (y0 + 0.05, 0.02, 0.21):
            a.rod("chrome", (-0.313, y, z), (0.313, y, z), 0.0034, 8, texel=0.7)
        for k in range(17):
            a.rod("chrome", (-0.288 + k * 0.036, y0 + 0.05, z + 0.0045), (-0.288 + k * 0.036, 0.21, z + 0.0045), 0.0016, 5, texel=0.5)
    a.slab("pane_green", -0.30, 0.30, y0 + 0.04, y0 + 0.046, 0.11, 0.30, 0.002)
    a.slab("liner", -0.305, 0.305, y0 + 0.032, y0 + 0.052, 0.292, 0.312, 0.004)
    for p, r, h, m in (((-0.20, -0.06, 0.966), 0.037, 0.11, "zinc"), ((-0.11, -0.10, 0.966), 0.037, 0.11, "red"), ((0.18, -0.05, 0.686), 0.05, 0.08, "green")):
        P.can(a, m, p, r, h)
    P.bottle(a, "bottle", (0.14, -0.08, 0.966), 0.034, 0.22, 0.34, "black", label="b9b193")
    P.carton(a, (0.20, 0.24, 0.12), (-0.16, -0.04, 0.686), 8)
    P.carton(a, (0.30, 0.26, 0.14), (0.10, -0.02, 0.426), -4)
    # Frosted tray in the freezer.
    a.box("stainless", (0.30, 0.24, 0.05), (-0.10, 0.0, 1.334), r=0.006)
    P.carton(a, (0.22, 0.17, 0.09), (0.16, -0.03, 1.310), 12)
    # Doors: crowned skins with a gasket and shelved liners.
    for n, z0, z1 in (("DoorFreezer", 1.300, 1.797), ("DoorMain", 0.048, 1.288)):
        h, zc = z1 - z0, (z0 + z1) / 2
        rg = [[(x, y, zc + z) for x, z in q] for q, y in ((geo.rrect(0.742, h - 0.008, 0.044, 5), y0 - 0.010), (geo.rrect(0.75, h, 0.048, 5), y0 - 0.016), (geo.rrect(0.75, h, 0.048, 5), y0 - 0.052), (geo.rrect(0.738, h - 0.012, 0.044, 5), y0 - 0.064), (geo.rrect(0.700, h - 0.05, 0.036, 5), y0 - 0.0705), (geo.rrect(0.45, h * 0.6, 0.02, 5), y0 - 0.0745))]
        a.add(geo.smooth(geo.grid_skin(rg, True, (True, True)), 50), "enamel", node=n)
        loop = [(x, y0 - 0.0055, zc + z) for x, z in geo.rrect(0.690, h - 0.055, 0.03, 4)]
        a.add(geo.sweep(loop, geo.rrect(0.016, 0.012, 0.003, 2), True, up=(0, 1, 0)), "gray", node=n, texel=0.6)
        for k in range(1 if n == "DoorFreezer" else 4):
            zz = z0 + 0.09 + k * 0.27
            a.slab("liner", -0.27, 0.27, y0 + 0.0, y0 + 0.085, zz, zz + 0.006, 0.002, node=n, texel=0.7)
            a.slab("liner", -0.27, 0.27, y0 + 0.080, y0 + 0.086, zz, zz + 0.065, 0.002, node=n, texel=0.7)
        a.slab("liner", -0.30, 0.30, y0 - 0.010, y0 + 0.001, z0 + 0.06, z1 - 0.06, 0.003, node=n, texel=0.7)
        a.pivot(n, (-0.352, y0 - 0.012, zc))
        # Long cast handle on the right, freezer pull meets it in the middle.
        hz = (z0 + 0.06, z0 + 0.30) if n == "DoorFreezer" else (z1 - 0.46, z1 - 0.06)
        a.add(geo.sweep(geo.spline([(0.315, y0 - 0.070, hz[0]), (0.315, y0 - 0.101, hz[0] + 0.03), (0.315, y0 - 0.1045, (hz[0] + hz[1]) / 2), (0.315, y0 - 0.101, hz[1] - 0.03), (0.315, y0 - 0.070, hz[1])], 5), geo.rrect(0.020, 0.010, 0.004, 3), up=(1, 0, 0)), "chrome", node=n)
    for z in (0.046, 1.294):
        a.box("chrome", (0.07, 0.05, 0.010), (-0.335, y0 - 0.02, z), r=0.002)
    a.text("Polarwind", (-0.16, y0 - 0.0735, 1.70), 0.034, "4c4a44", "slab", mats=("enamel",), wear=0.12)
    yy = y0 - 0.0748
    notes = [(-0.02, 1.08, 5, 130, 170, [["rows", 10, 14, 110, 12, 10, "3a3a48", 0.8]], "cfc59a"), (0.11, 0.96, -7, 105, 105, [["scrawl", 8, 20, 90, 3, 26, "26324e", 3]], "d2c76a"), (-0.17, 0.97, -3, 140, 100, [["scrawl", 10, 14, 120, 7, 12, "3a3a3a", 5]], "cfcabb")]
    for x, z, g, w, h, ops, c in notes:
        up = (math.sin(math.radians(g)), 0, math.cos(math.radians(g)))
        a.sheet(w, h, ops, (x, yy, z), normal=F, up=up, bg=c, thick=0.0005, node="DoorMain")
        a.cyl("red" if x < 0 else "blue", 0.010, 0.005, (x, yy - 0.003, z + h / 2200), F, 16, node="DoorMain")


@prop("washer", limit=1024, views={"open": dict(az=-25, el=16)}, density=420)
def washer(a):
    """Front-loading washing machine, porthole sprung and the last load left to rot."""
    a.mat("case", ceramic("c2bfb3", 0.32, dirt=0.65, wear=0.6, rust=0.8))
    a.mat("cloth", fabric("323a48", weave=0.003, wear=0.4, dirt=0.6, stain=0.8, fuzz=0.6), 0.004)
    a.mat("rag", fabric("54463a", weave=0.003, wear=0.4, dirt=0.6, stain=0.8, fuzz=0.6), 0.004)
    y0, y1, zc, r = -0.255, 0.298, 0.40, 0.205
    for x in (-0.25, 0.25):
        for y in (-0.21, 0.25):
            P.foot(a, (x, y, 0), 0.020, 0.032)
    P.carcass(a, "case", -0.298, 0.298, y0 + 0.016, y1, 0.026, 0.832, 0.0016, 0.0)
    a.slab("case", -0.30, 0.30, y0 - 0.012, y1 + 0.002, 0.832, 0.860, 0.006, 3)
    # Pressed front with the port dished inwards.
    a.add(geo.plate(geo.rrect(0.596, 0.650, 0.006), 0.020, [geo.circle(r, 44, at=(0, zc - 0.365))], 0.003, 2), "case", (0, y0 + 0.010, 0.365), geo.aim(F))
    a.lathe("case", [(r + 0.001, 0.0), (r - 0.012, -0.020), (r - 0.030, -0.030)], (0, y0, zc), F, 44, 60)
    a.lathe("rubber", [(r - 0.028, -0.026), (r - 0.034, -0.018), (r - 0.046, -0.022), (r - 0.046, -0.050), (r - 0.034, -0.060), (r - 0.030, -0.075)], (0, y0, zc), F, 40, 60)
    a.lathe("stainless", [(r - 0.036, -0.066), (r + 0.015, -0.072), (r + 0.015, -0.40), (0, -0.41)], (0, y0, zc), F, 40, 40)
    for k in range(3):
        t = k * 2.094 + 0.5
        a.box("stainless", (0.05, 0.26, 0.030), (math.cos(t) * (r - 0.005), y0 + 0.23, zc + math.sin(t) * (r - 0.005)), (0, 90 - math.degrees(t), 0), r=0.010, seg=2)
    for k, (x, y, z, w, m) in enumerate(((0.0, 0.22, -0.140, 0.25, "cloth"), (-0.075, 0.13, -0.120, 0.15, "rag"), (0.035, 0.11, -0.125, 0.16, "cloth"), (0.09, 0.17, -0.095, 0.15, "rag"))):
        a.add(geo.Soft((w, 0.15, 0.085), 0.034, (0.01, 0.015, 0.012), lump=0.05, seed=3 + k, gather=0.02, pinch=0.2).mesh((12, 9, 6)), m, (x, y0 + y, zc + z), (k * 17 - 20, (x * -220), 40 * k))
    # Control panel.
    a.slab("gray", -0.298, 0.298, y0 - 0.020, y0 + 0.016, 0.694, 0.830, 0.008, 3)
    yy = y0 - 0.020
    a.slab("white", -0.285, -0.095, yy - 0.003, yy + 0.002, 0.712, 0.812, 0.005, 2)
    a.slab("gray", -0.22, -0.16, yy - 0.005, yy, 0.716, 0.728, 0.002)
    a.lathe("white", [(0, 0), (0.046, 0), (0.046, 0.004), (0.034, 0.006), (0.032, 0.022), (0.028, 0.025), (0, 0.025)], (0.185, yy, 0.762), F, 34)
    a.add(geo.rounded_box((0.005, 0.024, 0.002), 0.0005, 1), "charcoal", (0.185, yy - 0.0255, 0.776), geo.aim(F))
    for k in range(5):
        a.add(geo.rounded_box((0.020, 0.013, 0.006), 0.003, 2), "white", (-0.055 + k * 0.029, yy - 0.003, 0.735), geo.aim(F))
    a.cyl("red", 0.004, 0.003, (0.075, yy - 0.001, 0.790), F, 10)
    a.text("AQUALIS 600", (-0.005, yy, 0.790), 0.013, "d6d4ca", "cond", mats=("gray",), wear=0.12)
    # Door: chrome-grey ring, glass bowl, latch.
    n = "Door"
    a.lathe("gray", [(0.142, -0.006), (r - 0.010, -0.006), (r + 0.004, 0.0), (r + 0.006, 0.012), (r - 0.006, 0.024), (0.160, 0.027), (0.142, 0.018), (0.142, -0.006)], (0, y0 - 0.005, zc), F, 44, 50, node=n)
    a.lathe("pane_dark", [(0.143, 0.012), (0.132, 0.006), (0.126, -0.06), (0.10, -0.082), (0, -0.088)], (0, y0 - 0.005, zc), F, 36, 60, node=n)
    a.box("gray", (0.040, 0.016, 0.075), (0.176, y0 - 0.0285, zc), r=0.005, seg=2, node=n)
    a.pivot(n, (-r - 0.006, y0 - 0.008, zc))
    a.box("zinc", (0.020, 0.018, 0.11), (-r - 0.012, y0 - 0.004, zc), r=0.003)
    a.slab("case", -0.285, 0.285, y0 - 0.003, y0 + 0.002, 0.045, 0.130, 0.002)
    a.lathe("gray", [(0, 0), (0.030, 0), (0.028, 0.004), (0, 0.004)], (0.21, y0 - 0.003, 0.088), F, 20)


@prop("pantry_cabinet", views={"open": dict(az=-12, el=10), "detail": dict(az=-20, el=10, fov=34, at=(0.1, -0.1, 1.35), dist=1.5)})
def pantry_cabinet(a):
    """Tall larder cupboard, four panelled doors thrown wide over shelves of tins, jars and spilled flour."""
    a.mat("wood", wood("86623e", "503418", 0.4, wear=0.6, dirt=0.6))
    a.mat("inner", wood("a98b63", "7b5a35", 0.05, wear=0.4, dirt=0.65))
    a.mat("flour", paper("b9b2a0", 0.96, 0.4))
    y0, y1 = -0.236, 0.268
    for s in (-1, 1):
        a.slab("wood", s * 0.461 - 0.011, s * 0.461 + 0.011, y0, y1, 0, 2.02, 0.003, grain="z")
    a.slab("wood", -0.48, 0.48, y0 - 0.030, y1 + 0.002, 2.018, 2.060, 0.010, 3)
    a.slab("wood", -0.45, 0.45, y0 + 0.004, y0 + 0.022, 0, 0.09, 0.002)
    a.slab("inner", -0.45, 0.45, y1 - 0.010, y1 - 0.004, 0.06, 2.02, 0, texel=0.6)
    a.slab("wood", -0.45, 0.45, y0, y1 - 0.01, 0.852, 0.882, 0.002)
    shelves = (0.092, 0.46, 0.882, 1.24, 1.61)
    for z in shelves:
        a.slab("inner", -0.45, 0.45, y0 + 0.024, y1 - 0.01, z - 0.016, z, 0.001)
    g = a.rng
    for z, kind in zip(shelves, ("box", "jar", "tin", "tin", "box")):
        x = -0.40
        while x < 0.40:
            if g.random() < 0.24:
                x += g.uniform(0.08, 0.2)
                continue
            y = g.uniform(-0.12, 0.03)
            if kind == "tin":
                r = g.choice((0.034, 0.037, 0.048))
                h = r * g.choice((2.2, 2.9, 1.4))
                m = g.choice(("zinc", "red", "green", "blue", "yellow", "zinc"))
                for k in range(g.randint(1, 2)):
                    P.can(a, m, (x + r, y, z + k * (h + 0.001)), r, h)
                x += 2 * r + g.uniform(0.006, 0.03)
            elif kind == "jar":
                r = g.uniform(0.036, 0.046)
                h = g.uniform(0.11, 0.17)
                a.lathe("pane_green" if g.random() < 0.5 else "bottle", [(0, 0), (r * 0.96, 0), (r, 0.006), (r, h * 0.78), (r * 0.8, h * 0.9), (r * 0.8, h)], (x + r, y, z), n=16)
                a.lathe("zinc", [(0, 0), (r * 0.86, 0), (r * 0.88, 0.012), (r * 0.8, 0.015), (0, 0.015)], (x + r, y, z + h - 0.008), n=16)
                x += 2 * r + g.uniform(0.01, 0.04)
            else:
                w = g.uniform(0.16, 0.26)
                if x + w > 0.44:
                    break
                P.carton(a, (w, g.uniform(0.18, 0.26), g.uniform(0.13, 0.22)), (x + w / 2, 0.02, z), g.uniform(-6, 6), g.choice((None, "RATION", "SALT", "RICE")))
                x += w + 0.02
    a.add(geo.Soft((0.17, 0.11, 0.22), 0.035, (0.012, 0.012, 0.006), lump=0.014, seed=3, gather=0.006).mesh((7, 6, 8)), "flour", (0.30, -0.05, 0.882 + 0.105), (0, 4, 14))
    for n, x0, x1, z0, z1, s in (("TopL", -0.4725, -0.0015, 0.872, 2.012, "L"), ("TopR", 0.0015, 0.4725, 0.872, 2.012, "R"), ("LowL", -0.4725, -0.0015, 0.094, 0.866, "L"), ("LowR", 0.0015, 0.4725, 0.094, 0.866, "R")):
        panel_door(a, n, "wood", x0, x1, z0, z1, y0 - 0.0205, s, pull=False, steel="brass")
        k = 1 if s == "R" else -1
        a.lathe("brass", [(0, 0), (0.013, 0), (0.012, 0.003), (0.006, 0.005), (0.0055, 0.012), (0.0115, 0.017), (0.012, 0.022), (0.008, 0.026), (0, 0.027)], (k * 0.030, y0 - 0.0205, 1.02 if n[0] == "T" else 0.72), F, 18, node=n)


# ---------------------------------------------------------------- sanitary ware

@prop("bathtub", views={"detail": dict(az=-40, el=38, fov=38, at=(0, 0.35, 0.50), dist=1.5), "front": dict(az=-50, el=26)}, limit=2048, density=480)
def bathtub(a):
    """Enamelled steel bath in a tiled surround: rolled rim, sloped back, brown tide line, mixer and hand shower."""
    a.mat("enamel", ceramic("c8c3b2", 0.15, dirt=0.65, wear=0.35, rust=0.8, tide=0.40), 0.006)
    a.mat("tile", ceramic("9fa69a", 0.22, dirt=0.65, wear=0.4))
    a.mat("grout", paper("5e584c", 0.95, 0.9))
    w, d, zr = 0.800, 1.700, 0.560
    P.shell(a, "enamel", [
        (w - 0.030, d - 0.030, 18, 0, 0, zr - 0.052), (w - 0.006, d - 0.006, 18, 0, 0, zr - 0.046), (w, d, 18, 0, 0, zr - 0.030), (w - 0.004, d - 0.004, 18, 0, 0, zr - 0.010), (w - 0.022, d - 0.022, 16, 0, 0, zr),
        (w - 0.110, d - 0.150, 8, 0, -0.010, zr), (w - 0.142, d - 0.190, 6.5, 0, -0.010, zr - 0.012), (w - 0.165, d - 0.235, 5.5, 0, -0.002, zr - 0.060), (w - 0.205, d - 0.36, 4.6, 0, 0.034, zr - 0.22), (w - 0.245, d - 0.50, 4.0, 0, 0.068, zr - 0.345),
        (w - 0.315, d - 0.63, 3.4, 0, 0.095, zr - 0.405), (w - 0.45, d - 0.85, 3.0, 0, 0.12, zr - 0.424), (0.04, 0.10, 2, 0, 0.12, zr - 0.428)], 72, texel=1.15)
    # Tiled apron on three sides.
    for (c, n, l) in (((0, -0.820, 0), F, 0.744), ((-0.376, 0, 0), (-1, 0, 0), 1.655), ((0.376, 0, 0), (1, 0, 0), 1.655)):
        f, R = P.fr((c[0], c[1], 0.256), n)
        a.add(geo.rounded_box((l, 0.508, 0.012), 0.001, 1), "grout", f(0, 0, 0), R)
        cols = round(l / 0.1245)
        tw = l / cols
        for j in range(4):
            for i in range(cols):
                if n != F and (i * 5 + j * 7 + (n[0] > 0)) % 37 in (9, 22):
                    continue
                a.add(geo.rounded_box((tw - 0.004, 0.1235, 0.008), 0.002, 1), "tile", f(-l / 2 + tw * (i + 0.5), -0.190 + j * 0.1265, 0.009), R)
    a.lathe("chrome", [(0.018, 0.0012), (0.033, 0.0012), (0.035, 0.004), (0.026, 0.005), (0.020, 0.002)], (0, 0.46, zr - 0.4254), n=24)
    a.cyl("void", 0.020, 0.001, (0, 0.46, zr - 0.4238), n=16, bevel=0)
    a.lathe("chrome", [(0, 0.006), (0.026, 0.006), (0.030, 0.003), (0.031, 0), (0, 0)], (0, 0.700, zr - 0.115), (0, -1, 0.28), 24)
    # Deck mixer with hand shower.
    for s in (-1, 1):
        a.lathe("chrome", [(0, 0), (0.026, 0), (0.026, 0.006), (0.015, 0.012), (0.013, 0.055), (0, 0.055)], (s * 0.075, 0.785, zr), n=20)
        P.tap_handle(a, (s * 0.075, 0.785, zr + 0.078), "chrome", "cross", turn=25 * s, r=0.028, h=0.040)
    a.add(geo.sweep([(-0.095, 0.785, zr + 0.066), (0.095, 0.785, zr + 0.066)], geo.circle(0.017, 16), up=U), "chrome")
    a.tube("chrome", geo.fillet([(0, 0.785, zr + 0.066), (0, 0.66, zr + 0.066), (0, 0.645, zr + 0.030)], 0.02, 5), 0.0125, 14)
    a.lathe("chrome", [(0, 0), (0.011, 0), (0.012, 0.03), (0.016, 0.085), (0.0, 0.085)], (0, 0.785, zr + 0.080), n=14)
    a.add(geo.sweep(geo.spline([(0.125, 0.775, zr + 0.172), (0.02, 0.783, zr + 0.168), (-0.07, 0.780, zr + 0.172)], 5), geo.circle(0.010, 12), up=U, scale=[0.9 + 0.3 * (k / 10) for k in range(11)]), "chrome")
    a.lathe("chrome", [(0, 0), (0.014, 0.0), (0.034, 0.020), (0.036, 0.027), (0.030, 0.030), (0, 0.029)], (-0.078, 0.778, zr + 0.180), (-0.35, -0.2, -0.9), 20)
    hose = geo.spline([(0.125, 0.775, zr + 0.170), (0.20, 0.765, zr + 0.14), (0.235, 0.730, zr + 0.03), (0.20, 0.700, zr + 0.012), (0.13, 0.735, zr + 0.016), (0.085, 0.785, zr + 0.045)], 8)
    a.tube("steel", hose, 0.0065, 8)
    a.add(geo.Soft((0.075, 0.05, 0.024), 0.011, (0.003, 0.003, 0.003), seed=2).mesh((8, 6, 3)), "ivory", (-0.335, 0.60, zr + 0.0125), (0, 0, 70))


def egg_out(w, d, cy, p=2.3, n=40, egg=0.5):
    return [(u * (1 - egg * max(0.0, -v / d) ** 1.5), v + cy) for u, v in geo.superellipse(w, d, p, n)]


@prop("toilet", views={"detail": dict(az=-30, el=42, fov=34, at=(0, -0.05, 0.42), dist=1.25)}, limit=1024, density=620)
def toilet(a):
    """Close-coupled pan and cistern: lid up, stained bowl, lever flush, isolating valve at the wall."""
    a.mat("china", ceramic("cbc7ba", 0.13, dirt=0.65, wear=0.3, rust=0.5), 0.005)
    a.mat("seat", plastic("b9b5a8", 0.32, wear=0.5, dirt=0.6))
    a.mat("water", plastic("2c281b", 0.06, wear=0.0, dirt=0.3, texture=0.0, bleach=0.0))
    c = 0.40
    rings = [(0.240, 0.430, 0.030, 0.0, 3.0), (0.246, 0.436, 0.030, 0.010, 3.0), (0.236, 0.426, 0.030, 0.022, 3.0), (0.200, 0.380, 0.035, 0.060, 2.8), (0.196, 0.385, 0.030, 0.150, 2.6), (0.236, 0.430, 0.010, 0.235, 2.4),
             (0.310, 0.495, -0.030, 0.315, 2.3), (0.350, 0.530, -0.050, 0.362, 2.3), (0.362, 0.540, -0.050, 0.385, 2.3), (0.352, 0.530, -0.050, c - 0.003, 2.3), (0.340, 0.516, -0.050, c, 2.3),
             (0.262, 0.370, -0.085, c, 2.2), (0.248, 0.352, -0.085, c - 0.010, 2.2), (0.252, 0.350, -0.085, c - 0.035, 2.2), (0.225, 0.310, -0.080, 0.300, 2.1), (0.160, 0.210, -0.055, 0.235, 2.0), (0.115, 0.145, -0.030, 0.205, 2.0)]
    out = [[(x, y, z) for x, y in egg_out(w, d, cy, p)] for w, d, cy, z, p in rings]
    a.add(geo.smooth(geo.grid_skin(out, True, (True, False)), 60), "china")
    a.add(geo.plate(egg_out(0.152, 0.198, -0.055, 2.0, 28), 0.002), "water", (0, 0, 0.231))
    # Deck and trapway behind the bowl.
    a.add(geo.rounded_box((0.335, 0.165, 0.070), 0.022, 4), "china", (0, 0.215, 0.365))
    a.add(geo.Soft((0.175, 0.20, 0.34), 0.045, (0.008, 0.0, 0.0)).mesh((6, 6, 8)), "china", (0, 0.200, 0.172))
    for s in (-1, 1):
        a.lathe("seat", [(0, 0), (0.013, 0), (0.012, 0.008), (0.006, 0.012), (0, 0.012)], (s * 0.092, 0.10, 0.018), (s * 0.5, 0, 1), 12)
    # Cistern: slight taper, loose lid.
    a.add(geo.rounded_box((0.385, 0.166, 0.376), 0.022, 4), "china", (0, 0.219, 0.588))
    a.add(geo.rounded_box((0.414, 0.186, 0.036), 0.013, 4), "china", (0.002, 0.214, 0.7805), (0, 0, 1.8))
    a.lathe("chrome", [(0, 0), (0.014, 0), (0.014, 0.004), (0.007, 0.007), (0.007, 0.014), (0, 0.014)], (-0.130, 0.138, 0.690), F, 16)
    a.add(geo.sweep([(-0.130, 0.121, 0.690), (-0.075, 0.117, 0.682), (-0.050, 0.117, 0.678)], geo.rrect(0.011, 0.006, 0.0028), up=F, scale=[1, 1, 1.25]), "chrome")
    # Seat and lid.
    so, si = egg_out(0.372, 0.445, -0.0875, 2.3, 44), egg_out(0.222, 0.290, -0.090, 2.1, 36)
    a.add(geo.plate(so, 0.018, [si], 0.006, 3), "seat", (0, 0, c + 0.0125))
    with a.frame((0, 0.112, c + 0.028), (-78, 0, 0)):
        lid = [(x, y - 0.205) for x, y in egg_out(0.368, 0.352, 0.0, 2.3, 44)]
        a.add(geo.plate(lid, 0.013, r=0.0055, seg=3), "seat", (0, 0.030, 0.0))
    for s in (-1, 1):
        a.cyl("seat", 0.010, 0.045, (s * 0.075, 0.118, c + 0.020), (1, 0, 0), 14)
    a.tube("chrome", geo.fillet([(-0.150, 0.235, 0.41), (-0.150, 0.235, 0.20), (-0.150, 0.306, 0.17)], 0.035, 5), 0.006, 8)
    a.lathe("chrome", [(0, 0), (0.020, 0), (0.020, 0.003), (0.011, 0.006), (0.011, 0.028), (0, 0.028)], (-0.150, 0.308, 0.17), F, 16)
    P.tap_handle(a, (-0.150, 0.262, 0.172), "chrome", "cross", r=0.015, h=0.024)
    a.lathe("paper", [(0.020, -0.05), (0.052, -0.05), (0.052, 0.05), (0.020, 0.05), (0.020, -0.05)], (0.140, 0.02, 0.0535), (0.2, 1, 0), 20, 40)


@prop("bathroom_sink", views={"detail": dict(az=-30, el=36, fov=34, at=(0, 0, 0.84), dist=1.1), "under": dict(az=40, el=10)}, limit=1024, density=620)
def bathroom_sink(a):
    """Pedestal basin: swept bowl and column, pillar taps, lime scale and a rust run from the cold side."""
    a.mat("china", ceramic("c9c6ba", 0.13, dirt=0.6, wear=0.35, rust=0.65), 0.005)
    y = 0.023
    P.shell(a, "china", [(0.150, 0.140, 2.6, 0, 0.070, 0.700), (0.220, 0.200, 2.7, 0, 0.062, 0.715), (0.360, 0.320, 2.8, 0, 0.045, 0.748), (0.490, 0.430, 3.0, 0, 0.030, 0.790), (0.566, 0.484, 3.4, 0, y, 0.828), (0.580, 0.496, 3.6, 0, y, 0.850), (0.576, 0.492, 3.6, 0, y, 0.862), (0.556, 0.472, 3.6, 0, y, 0.868),
                          (0.456, 0.308, 3.0, 0, -0.034, 0.865), (0.436, 0.288, 2.9, 0, -0.034, 0.856), (0.405, 0.262, 2.7, 0, -0.032, 0.815), (0.330, 0.210, 2.5, 0, -0.024, 0.770), (0.190, 0.130, 2.2, 0, -0.012, 0.747), (0.055, 0.055, 2, 0, -0.005, 0.7425)], 52, texel=1.2)
    # Raised lip at the wall.
    a.add(geo.rounded_box((0.350, 0.024, 0.036), 0.010, 3), "china", (0, 0.2585, 0.872))
    P.shell(a, "china", [(0.238, 0.222, 3.4, 0, 0.070, 0.0), (0.240, 0.224, 3.4, 0, 0.070, 0.012), (0.232, 0.216, 3.4, 0, 0.070, 0.026), (0.180, 0.172, 3.0, 0, 0.074, 0.080), (0.158, 0.156, 2.8, 0, 0.076, 0.20), (0.156, 0.154, 2.8, 0, 0.076, 0.42), (0.170, 0.164, 2.8, 0, 0.074, 0.58), (0.212, 0.196, 2.8, 0, 0.068, 0.705)], 36)
    a.lathe("chrome", [(0.013, 0.0008), (0.025, 0.0008), (0.027, 0.003), (0.020, 0.004), (0.015, 0.0015)], (0, -0.005, 0.742), n=20)
    a.cyl("void", 0.0145, 0.001, (0, -0.005, 0.7432), n=14, bevel=0)
    a.lathe("void", [(0, 0), (0.012, 0), (0.012, 0.0008), (0, 0.0008)], (0, 0.0905, 0.828), (0, -1, 0.35), 14)
    for s in (-1, 1):
        x = s * 0.150
        a.lathe("chrome", [(0, 0), (0.023, 0), (0.023, 0.005), (0.014, 0.010), (0.0125, 0.045), (0.0155, 0.050), (0.0155, 0.060), (0.009, 0.066), (0, 0.066)], (x, 0.185, 0.8665), n=20)
        a.tube("chrome", geo.spline([(x, 0.180, 0.905), (x, 0.135, 0.918), (x, 0.095, 0.912), (x, 0.080, 0.893)], 5), 0.0088, 12)
        P.tap_handle(a, (x, 0.185, 0.928), "chrome", "cross", turn=12 + s * 20, r=0.030, h=0.048)
        a.lathe("blue" if s > 0 else "red", [(0, 0), (0.0065, 0), (0.006, 0.001), (0, 0.0012)], (x, 0.185, 0.979), n=12, texel=0.7)
        a.tube("copper", geo.fillet([(x * 0.6, 0.20, 0.755), (x * 0.6, 0.235, 0.60), (x * 0.6, 0.266, 0.52)], 0.04, 4), 0.0065, 8)
    a.add(geo.Soft((0.072, 0.046, 0.020), 0.009, (0.003, 0.003, 0.003), seed=4).mesh((7, 5, 3)), "ivory", (0.045, 0.190, 0.8775), (0, 0, 12))


@prop("bathroom_cabinet", views={"open": dict(az=-25, el=14), "detail": dict(az=-30, el=30, fov=36, at=(0, 0, 0.92), dist=1.3)})
def bathroom_cabinet(a):
    """Vanity unit: inset bowl in a moulded top, mixer, mirror with a lost corner, pipes and bottles behind the doors."""
    a.mat("body", painted("a9aca2", wear=0.45, rust=0.0, rough=0.42, dirt=0.6, base="9c8259"))
    a.mat("top", ceramic("bdb8a8", 0.2, dirt=0.6, wear=0.3, rust=0.3), 0.004)
    a.mat("mirror", bare("a3a9a7", 0.06, rust=0.0, dirt=0.5, brushed=0.0))
    a.mat("tile", ceramic("9fa69a", 0.22, dirt=0.6, wear=0.4))
    y0, y1, zt = -0.245, 0.250, 0.838
    for s in (-1, 1):
        a.slab("body", s * 0.446 - 0.009, s * 0.446 + 0.009, y0, y1, 0, zt, 0.0015)
    a.slab("body", -0.437, 0.437, y0 + 0.05, y0 + 0.066, 0, 0.10, 0.001)
    a.slab("body", -0.437, 0.437, y0, y1, 0.100, 0.118, 0.001)
    a.slab("body", -0.437, 0.437, y1 - 0.008, y1 - 0.002, 0.10, zt, 0)
    a.slab("body", -0.437, 0.437, y0, y0 + 0.018, zt - 0.075, zt, 0.001)
    # Moulded top and bowl in one skin.
    P.shell(a, "top", [(0.930, 0.535, 40, 0, -0.012, zt), (0.940, 0.540, 40, 0, -0.010, zt + 0.006), (0.940, 0.540, 40, 0, -0.010, zt + 0.032), (0.930, 0.530, 36, 0, -0.010, zt + 0.0415), (0.540, 0.345, 2.9, 0, -0.055, zt + 0.0415), (0.515, 0.322, 2.8, 0, -0.055, zt + 0.032), (0.470, 0.290, 2.6, 0, -0.050, zt - 0.020), (0.370, 0.225, 2.4, 0, -0.040, zt - 0.075), (0.200, 0.130, 2.2, 0, -0.025, zt - 0.100), (0.06, 0.06, 2, 0, -0.020, zt - 0.104)], 64, texel=1.1)
    a.slab("top", -0.470, 0.470, 0.236, 0.260, zt + 0.040, zt + 0.100, 0.005, 2)
    a.lathe("chrome", [(0.013, 0.0008), (0.025, 0.0008), (0.027, 0.003), (0.020, 0.004), (0.015, 0.0015)], (0, -0.020, zt - 0.1045), n=20)
    a.cyl("void", 0.0145, 0.001, (0, -0.020, zt - 0.1032), n=14, bevel=0)
    P.tap(a, (0, 0.165, zt + 0.041), 0.125, 0.135, spread=0.10)
    # Waste trap and a burst of old bottles.
    a.tube("ivory", geo.spline([(0, -0.02, zt - 0.12), (0, -0.02, 0.60), (0, 0.00, 0.555), (0, 0.06, 0.555), (0, 0.085, 0.60), (0, 0.11, 0.635), (0, y1 - 0.01, 0.635)], 5), 0.019, 12)
    for x, c in ((-0.09, "copper"), (0.09, "copper")):
        a.tube(c, geo.fillet([(x, 0.16, zt - 0.01), (x, 0.17, 0.42), (x, y1 - 0.01, 0.40)], 0.04, 5), 0.0075, 8)
    for x, y, r, h, m, cp in ((-0.33, -0.08, 0.040, 0.23, "white", "blue"), (-0.24, -0.12, 0.030, 0.17, "bottle", "white"), (-0.27, 0.03, 0.036, 0.20, "green", "white"), (0.27, -0.06, 0.042, 0.26, "blue", "white")):
        P.bottle(a, m, (x, y, 0.118), r, h, 0.4, cp, label="c9c2a6" if m != "bottle" else None)
    P.carton(a, (0.15, 0.20, 0.12), (0.34, 0.06, 0.118), 10)
    for n, s, x0, x1 in (("DoorL", "L", -0.4525, -0.0015), ("DoorR", "R", 0.0015, 0.4525)):
        panel_door(a, n, "body", x0, x1, 0.104, zt - 0.006, y0 - 0.0205, s)
    # Mirror hung over the splash back, one corner broken away.
    z0, z1, ym = 1.02, 1.830, 0.252
    a.slab("mdf", -0.395, 0.395, ym - 0.004, ym + 0.006, z0 + 0.004, z1 - 0.004, 0.001, texel=0.6)
    gl = geo.rrect(0.80, z1 - z0, 0.012, 3)
    broken = [(-0.40, -0.40), (0.235, -0.405), (0.262, -0.318), (0.330, -0.262), (0.345, -0.190), (0.40, -0.165), (0.40, 0.405), (-0.40, 0.405)]
    a.add(geo.plate(broken, 0.005, r=0.0012), "mirror", (0, ym - 0.0075, (z0 + z1) / 2), geo.aim(F), texel=1.2)
    for x, z in ((-0.30, z0), (0.10, z0), (-0.30, z1), (0.30, z1)):
        a.box("chrome", (0.026, 0.016, 0.018), (x, ym - 0.008, z + (0.009 if z == z0 else -0.009)), r=0.002)
    a.sheet(800, 810, [["line", [[635, 811], [560, 640], [585, 520], [470, 330], [480, 190], [390, 60]], "20242440", 1.6], ["line", [[585, 520], [690, 430], [800, 400]], "20242440", 1.4], ["line", [[560, 640], [350, 690], [180, 660]], "20242440", 1.2]], (0, ym - 0.010, (z0 + z1) / 2), part=False, mats=("mirror",), wear=0.0, depth=0.006, rough=0.6)


# ---------------------------------------------------------------- break room

@prop("water_cooler", views={"detail": dict(az=-25, el=12, fov=34, at=(0, -0.1, 0.95), dist=1.1)}, limit=1024, density=640)
def water_cooler(a):
    """Bottled-water stand: blue ribbed bottle a third full, two taps over a drip tray, paper cups."""
    a.mat("case", plastic("b9b6a9", 0.42, wear=0.45, dirt=0.6, splash=0.25))
    a.glass("blue_pc", color=(0.10, 0.24, 0.36), alpha=0.42, rough=0.10)
    a.glass("water", color=(0.10, 0.17, 0.17), alpha=0.50, rough=0.04)
    y0, y1 = -0.165, 0.165
    for x in (-0.125, 0.125):
        for y in (-0.125, 0.13):
            P.foot(a, (x, y, 0), 0.016, 0.018)
    ring = lambda w, d, r, y, z: [(x, yy + y, z) for x, yy in geo.rrect(w, d, r, 5)]
    a.add(geo.smooth(geo.grid_skin([ring(0.312, 0.312, 0.03, 0, 0.014), ring(0.318, 0.318, 0.032, 0, 0.020), ring(0.318, 0.318, 0.032, 0, 0.655)], True, (True, True)), 40), "case")
    a.add(geo.smooth(geo.grid_skin([ring(0.318, 0.318, 0.032, 0, 0.895), ring(0.336, 0.332, 0.036, 0, 0.905), ring(0.338, 0.334, 0.038, 0, 1.005), ring(0.316, 0.316, 0.045, 0, 1.024), ring(0.270, 0.270, 0.08, 0, 1.030), ring(0.200, 0.200, 0.099, 0, 1.026), ring(0.120, 0.120, 0.0595, 0, 1.012)], True, (True, True)), 45), "case")
    # Dispensing alcove between the two housings.
    a.slab("case", -0.159, 0.159, -0.040, 0.159, 0.650, 0.900, 0.002)
    for s in (-1, 1):
        a.slab("case", s * 0.148 - 0.011, s * 0.148 + 0.011, -0.159, -0.040, 0.650, 0.900, 0.002, 2)
    a.slab("charcoal", -0.134, 0.134, y0 - 0.022, -0.042, 0.655, 0.678, 0.005, 2)
    for k in range(9):
        a.slab("stainless", -0.122, 0.122, y0 - 0.013 + k * 0.0145, y0 - 0.0075 + k * 0.0145, 0.678, 0.6805, 0.0008, texel=0.7)
    for x, c in ((-0.06, "red"), (0.06, "blue")):
        a.cyl("white", 0.014, 0.055, (x, -0.066, 0.850), F, 16)
        a.add(geo.rounded_box((0.026, 0.030, 0.044), 0.008, 3), "white", (x, -0.100, 0.846))
        a.lathe("white", [(0, 0), (0.008, 0), (0.010, 0.022), (0, 0.022)], (x, -0.102, 0.805), n=14)
        a.add(geo.rounded_box((0.020, 0.050, 0.009), 0.003, 2), c, (x, -0.113, 0.874), (16, 0, 0))
    a.slab("charcoal", -0.105, 0.105, y0 - 0.0035, y0 + 0.002, 0.935, 0.980, 0.004, 2)
    for k, c in enumerate(("green", "red", "red")):
        a.cyl(c, 0.0038, 0.003, (0.05 + k * 0.018, y0 - 0.0040, 0.957), F, 10)
    a.text("CLEARWELL", (-0.030, y0 - 0.0035, 0.957), 0.017, "c9d3d6", "slab", mats=("charcoal",), wear=0.12)
    # Bottle: neck down into the collar, five ribs.
    prof, r = [(0.026, -0.018), (0.028, 0.010), (0.060, 0.022), (0.118, 0.052), (0.133, 0.078)], 0.1355
    for k in range(5):
        z = 0.095 + k * 0.054
        prof += [(r, z), (r, z + 0.022), (r - 0.0065, z + 0.030), (r - 0.0065, z + 0.040)]
    prof += [(r, 0.368), (r - 0.004, 0.386), (r - 0.022, 0.3985), (0.06, 0.396), (0, 0.390)]
    a.lathe("blue_pc", prof, (0, 0, 1.030), n=36, angle=60)
    a.lathe("water", [(0, 0.012), (0.055, 0.026), (0.115, 0.056), (0.129, 0.080), (0.129, 0.172), (0, 0.172)], (0, 0, 1.030), n=28, angle=40)
    # Cup tube on the right flank, one cup on the floor of the tray.
    a.lathe("white", [(0, 0), (0.026, 0), (0.0345, 0.083), (0.036, 0.084), (0.0335, 0.083), (0.0245, 0.003), (0, 0.003)], (0.03, -0.130, 0.681), n=18)
    for k in range(2):
        a.slab("case", 0.10 * (1 - 2 * k) - 0.028, 0.10 * (1 - 2 * k) + 0.028, y0 + 0.0035, y0 + 0.010, 0.10, 0.11, 0.001)
    a.slab("case", -0.135, 0.135, y0 + 0.001, y0 + 0.010, 0.060, 0.620, 0.006, 2)
    for k in range(9):
        a.add(geo.rounded_box((0.20, 0.006, 0.001), 0), "void", (0, 0.1598, 0.14 + k * 0.022), geo.aim((0, 1, 0)), texel=0.4)
    a.tube("black", geo.spline([(0.08, 0.158, 0.09), (0.10, 0.166, 0.06), (0.12, 0.164, 0.012)], 5), 0.0035, 6)


@prop("copier", views={"detail": dict(az=-30, el=32, fov=36, at=(0, -0.1, 0.95), dist=1.7)})
def copier(a):
    """Floor-standing copier: paper decks, side tray with a dropped job, feeder lid ajar, dead touch panel."""
    a.mat("case", plastic("aaa795", 0.48, wear=0.5, dirt=0.6))
    a.mat("trim", plastic("4b4d4c", 0.5, wear=0.45, dirt=0.5))
    x0, x1, y0, y1 = -0.49, 0.49, -0.315, 0.335
    for x in (-0.43, 0.43):
        for y in (-0.26, 0.28):
            P.caster(a, (x, y, 0.062), 0.028, 0.020, 30 if x < 0 else -20)
    a.slab("trim", x0 + 0.01, x1 - 0.01, y0 + 0.02, y1 - 0.005, 0.058, 0.100, 0.008, 2)
    a.slab("case", x0, x1, y0 + 0.018, y1, 0.098, 0.775, 0.010, 3)
    # Paper decks and the side door seam.
    for k, (z0, z1) in enumerate(((0.108, 0.262), (0.268, 0.382), (0.388, 0.502))):
        P.leaf(a, "case", x0 + 0.008, 0.30, z0, z1, y0 - 0.002, 0.024, r=0.006, corner=0.010, seg=2)
        a.add(geo.plate(geo.rrect(0.26, 0.028, 0.010), 0.001), "trim", (-0.09, y0 - 0.0025, z1 - 0.034), geo.aim(F))
        a.add(geo.sweep([(-0.215, 0, 0), (0.035, 0, 0)], geo.rrect(0.007, 0.007, 0.0025), up=U), "case", (0, y0 - 0.0055, z1 - 0.019))
        a.text("A3" if k == 0 else "A4", (0.245, y0 - 0.002, z1 - 0.032), 0.018, "4a4a46", "slab", mats=("case",), wear=0.15)
        a.slab("white", 0.262, 0.274, y0 - 0.0035, y0, z0 + 0.018, z1 - 0.052, 0.001)
    P.leaf(a, "case", 0.308, x1 - 0.006, 0.108, 0.502, y0 - 0.002, 0.022, r=0.006, corner=0.010)
    P.leaf(a, "case", x0 + 0.008, x1 - 0.006, 0.510, 0.768, y0 - 0.002, 0.024, r=0.007, corner=0.012)
    a.add(geo.plate(geo.rrect(0.16, 0.020, 0.009), 0.0012), "trim", (0.36, y0 - 0.0026, 0.735), geo.aim(F))
    a.warn("HOT SURFACE", ["Fuser inside. Let cool", "before clearing jams."], (-0.36, y0 - 0.002, 0.715), 0.10, symbol="hot")
    # Scanner deck, with the control wedge leaning out at the front.
    a.slab("case", x0 - 0.005, x1 + 0.005, y0 + 0.060, y1 + 0.005, 0.782, 0.905, 0.012, 3)
    a.slab("trim", x0 + 0.015, x1 - 0.015, y0 + 0.03, y1 - 0.01, 0.772, 0.786, 0.002)
    wedge = geo.fillet([(y0 - 0.034, 0.800), (y0 + 0.066, 0.786), (y0 + 0.066, 0.906), (y0 - 0.034, 0.873)], 0.010, 3, True)
    P.prism(a, "trim", wedge, x0 + 0.02, x1 - 0.02, r=0.003, seg=2)
    n = V((0, -0.33, 1)).normalized()
    f, R = P.fr((0.10, y0 + 0.014, 0.8905), n, (0, 1, 0))
    a.add(geo.plate(geo.rrect(0.235, 0.078, 0.006), 0.005, r=0.0015), "black", f(0.02, 0, 0.002), R)
    a.add(geo.plate(geo.rrect(0.205, 0.060, 0.003), 0.001), "screen", f(0.02, 0, 0.0049), R)
    for i in range(4):
        for j in range(3):
            a.add(geo.rounded_box((0.016, 0.013, 0.006), 0.003, 2), "ivory" if i < 3 else "gray", f(-0.22 + i * 0.023, 0.024 - j * 0.022, 0.002), R)
    a.add(geo.rounded_box((0.034, 0.024, 0.007), 0.005, 2), "green", f(0.185, -0.010, 0.002), R)
    a.add(geo.rounded_box((0.020, 0.014, 0.007), 0.004, 2), "red", f(0.185, 0.022, 0.002), R)
    # Glass and the feeder lid, propped a few degrees.
    a.slab("trim", x0 + 0.05, x1 - 0.05, y0 + 0.085, y1 - 0.03, 0.9045, 0.908, 0.001)
    a.slab("screen", x0 + 0.08, x1 - 0.12, y0 + 0.115, y1 - 0.055, 0.9075, 0.9092, 0)
    with a.frame((0, y1 - 0.005, 0.908), (-7.6, 0, 0)):
        a.slab("white", x0 + 0.06, x1 - 0.06, -0.50, -0.02, 0.0, 0.010, 0.003)
        a.slab("case", x0 + 0.02, x1 - 0.02, -0.545, 0.0, 0.008, 0.048, 0.012, 3)
        P.prism(a, "case", geo.fillet([(-0.46, 0.04), (-0.155, 0.04), (-0.20, 0.118), (-0.42, 0.118), (-0.46, 0.085)], [0.002, 0.002, 0.016, 0.016, 0.016], 4, True), -0.50, -0.03, "y", r=0.004, seg=2)
        a.slab("trim", -0.16, 0.42, -0.47, -0.06, 0.060, 0.066, 0.003)
        P.paper_stack(a, (0.10, -0.27, 0.067), 0.28, 0.20, 0.006, 4, 2, 2)
        for k in range(8):
            a.slab("trim", -0.44 + k * 0.03, -0.43 + k * 0.03, -0.44, -0.10, 0.1175, 0.1195, 0.0006, texel=0.6)
    # Output tray: ribbed blade on the left with sheets sliding off.
    with a.frame((x0, 0, 0.600), (0, 14, 0)):
        a.slab("trim", -0.122, 0.0, -0.18, 0.19, -0.006, 0.006, 0.004, 2)
        a.slab("trim", -0.122, -0.114, -0.18, 0.19, 0.0, 0.026, 0.003, 2)
        a.slab("paper", -0.110, 0.06, -0.13, 0.13, 0.007, 0.018, 0.001)
    a.slab("void", x0 - 0.002, x0 + 0.004, -0.16, 0.17, 0.606, 0.650, 0.001)
    for k in range(10):
        a.add(geo.rounded_box((0.18, 0.006, 0.001), 0), "void", (x1 + 0.0006, 0.10, 0.18 + k * 0.016), geo.aim((1, 0, 0)), texel=0.4)
    a.text("REPLICA 4020", (-0.30, y0 - 0.002, 0.54), 0.018, "55554f", "cond", mats=("case",), wear=0.12)
