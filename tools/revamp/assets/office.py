"""Office: desks, chairs, partitions, computers and machines."""
import math
from mathutils import Vector as V, Matrix
from forge import geo, hardware as hw, parts as P
from forge.registry import prop
from forge.surface import painted, bare, plastic, paper, fabric, wood, glow, leather

F, U = (0, -1, 0), (0, 0, 1)


def task_chair(a, seat="seat", shell="black", steel="zinc", h=0.47, top=1.02, arms=False, spin=0.0, worn=True, lite=False):
    """Five-star swivel chair at the local origin, facing -y."""
    base, q_ = spin, (lambda full, low: low if lite else full)
    for i in range(5):
        g = math.radians(base + 72 * i)
        d = V((math.cos(g), math.sin(g), 0))
        prof = [(-0.016, -0.011), (0.016, -0.011), (0.013, 0.011), (-0.013, 0.011)]
        a.add(geo.sweep([d * 0.03 + V((0, 0, 0.098)), d * 0.15 + V((0, 0, 0.092)), d * 0.233 + V((0, 0, 0.074))], geo.fillet(prof, 0.004, 2, True), up=U, scale=[1.5, 1.2, 0.9]), shell)
        c = d * 0.233 + V((0, 0, 0))
        q = Matrix.Rotation(g + math.radians(40 * ((i * 37) % 5) - 60), 3, "Z")
        for s in (-1, 1):
            a.lathe("black", [(0, -0.008), (0.022, -0.008), (0.026, -0.005), (0.026, 0.005), (0.022, 0.008), (0, 0.008)], c + q @ V((s * 0.0125, 0, 0)) + V((0, 0, 0.026)), q @ V((1, 0, 0)), q_(18, 8), 40)
        if not lite:
            a.add(geo.sweep([q @ V((0, 0.026 * math.sin(t), 0)) + V((0, 0, 0.026 + 0.030 * math.cos(t))) for t in [math.radians(-70 + 20 * k) for k in range(8)]], geo.rrect(0.012, 0.006, 0.002, 2)), "black", c)
        a.cyl(steel, 0.0055, 0.03, c + V((0, 0, 0.066)), n=10)
    a.lathe(shell, [(0, 0.075), (0.032, 0.075), (0.036, 0.085), (0.034, 0.118), (0.027, 0.124), (0, 0.124)], (0, 0, 0), n=q_(22, 12))
    for k, (r, z0, z1) in enumerate(((0.026, 0.12, 0.24), (0.022, 0.23, 0.30), (0.018, 0.29, 0.345))):
        a.cyl(shell if k < 2 else steel, r, z1 - z0, (0, 0, (z0 + z1) / 2), n=q_(20, 10))
    a.cyl("chrome", 0.0135, 0.10, (0, 0, h - 0.10), n=q_(18, 8))
    # Mechanism with tilt lever.
    a.box("darkmetal", (0.15, 0.22, 0.034), (0, 0.02, h - 0.058), r=0.006, seg=2)
    a.tube(steel, geo.fillet([(0.06, -0.02, h - 0.055), (0.17, -0.03, h - 0.055), (0.215, -0.045, h - 0.065)], 0.03, q_(4, 2)), 0.0045, q_(8, 5))
    a.add(geo.Soft((0.05, 0.022, 0.010), 0.0048).mesh((6, 4, 3)), "black", (0.228, -0.05, h - 0.067), (0, 10, -16))
    # Seat: moulded under-shell, cushion with waterfall front.
    a.add(geo.Soft((0.46, 0.44, 0.034), 0.016, (0, 0, 0.004)).mesh(q_((12, 12, 4), (6, 6, 2))), shell, (0, 0, h - 0.030))
    s = geo.Soft((0.465, 0.445, 0.072), 0.030, (0.004, 0.004, 0.012), 0.012 if worn else 0.004, 0.003, 4, 0.0, 0.0012)
    ob = s.mesh(q_((16, 16, 5), (8, 8, 3)))
    for v in ob.data.vertices:
        if v.co.y < -0.12:
            v.co.z -= ((-0.12 - v.co.y) / 0.11) ** 2 * 0.026
    a.add(ob, seat, (0, 0, h + 0.012))
    # Back: curved shell and pad on a bent upright.
    bz = (h + 0.16 + top) / 2
    bh = top - (h + 0.13)
    def curve(ob, dep=0.045):
        for v in ob.data.vertices:
            v.co.y -= dep * (v.co.x / 0.22) ** 2 - 0.018 * math.sin((v.co.z / bh + 0.1) * math.pi)
        return ob
    R = Matrix.Rotation(math.radians(-9), 3, "X")
    a.add(curve(geo.Soft((0.43, 0.030, bh), 0.014, (0, 0.002, 0)).mesh(q_((12, 4, 12), (6, 2, 6)))), shell, (0, 0.216, bz), R)
    a.add(curve(geo.Soft((0.42, 0.055, bh - 0.02), 0.024, (0, 0.010, 0), lump=0.003, seed=7).mesh(q_((12, 5, 12), (6, 3, 6)))), seat, (0, 0.184, bz), R)
    a.add(geo.sweep(geo.fillet([(0, 0.05, h - 0.055), (0, 0.220, h - 0.055), (0, 0.242, h + 0.10), (0, 0.242, bz)], 0.06, q_(6, 3)), geo.rrect(0.055, 0.010, 0.004, 2), up=None), "darkmetal")
    a.lathe("black", [(0, 0), (0.020, 0), (0.022, 0.004), (0.022, 0.018), (0.018, 0.022), (0, 0.022)], (0, 0.248, h + 0.17), (0, 1, 0), 10, 30)
    if arms:
        for s in (-1, 1):
            a.add(geo.sweep(geo.fillet([(s * 0.12, 0.03, h - 0.048), (s * 0.255, 0.03, h - 0.048), (s * 0.262, 0.03, h + 0.195)], 0.035, 5), geo.rrect(0.045, 0.012, 0.005, 2)), shell)
            a.add(geo.Soft((0.058, 0.25, 0.026), 0.012, (0, 0, 0.002)).mesh((5, 12, 4)), "black", (s * 0.258, 0.0, h + 0.205))


@prop("chair", views={"detail": dict(az=-40, el=30, fov=32, at=(0, -0.02, 0.62), dist=1.35)}, micro="cloth")
def chair(a):
    """Task chair: cracked arm pads, flattened foam, one lever, dust in the base."""
    a.mat("seat", fabric("4a5053", weave=0.0036, wear=0.6, dirt=0.6, stain=0.7, fuzz=0.6, second="3a4042"), 0.004)
    task_chair(a, spin=0.0)


@prop("desk", views={"detail": dict(az=-30, el=32, fov=34, at=(0.2, -0.1, 0.72), dist=1.5)})
def desk(a):
    """Single-pedestal steel desk with a worn linoleum top, modesty panel and leftover paperwork."""
    a.mat("paint", painted("6f7472", wear=0.5, rust=0.4, rough=0.5, dirt=0.65, splash=0.2))
    a.mat("inner", painted("5d6260", wear=0.3, rust=0.3, rough=0.6, dirt=0.7))
    a.mat("lino", plastic("4c4a40", 0.45, wear=0.75, dirt=0.6, texture=0.2, bleach=0.6))
    a.slab("lino", -0.692, 0.692, -0.342, 0.342, 0.752, 0.764, 0.001)
    a.slab("paint", -0.69, 0.69, -0.34, 0.34, 0.728, 0.754, 0.002)
    loop = geo.rrect(1.389, 0.689, 0.022, 4)
    a.add(geo.sweep([V((x, y, 0.748)) for x, y in loop], geo.rrect(0.010, 0.036, 0.003, 2), True, up=U), "alu", texel=0.8)
    # Pedestal with three drawers.
    x0, x1, y0, y1 = 0.295, 0.680, -0.305, 0.325
    P.carcass(a, "paint", x0, x1, y0, y1, 0.07, 0.728, 0.0018, 0.014, inner="inner", top=False)
    a.slab("darkmetal", x0 + 0.02, x1 - 0.02, y0 + 0.03, y1 - 0.02, 0.0, 0.075)
    for i, (z0, z1) in enumerate(((0.560, 0.718), (0.392, 0.550), (0.080, 0.382))):
        n = f"Drawer{i + 1}"
        P.drawer(a, n, "paint", x0 + 0.006, x1 - 0.006, z0, z1, y0 - 0.0175, 0.55, 0.017, 0.003, "inner", side=0.62, r=0.0035, corner=0.004)
        P.strap_pull(a, "chrome", ((x0 + x1) / 2, y0 - 0.0175, z1 - 0.055), 0.10, 0.018, 0.022, node=n)
    P.lock(a, (x1 - 0.045, y0 - 0.0175, 0.685), 0.0075, node="Drawer1")
    for k in range(5):
        a.box("paper", (0.20, 0.012 + 0.004 * (k % 2), 0.24), (0.487, -0.22 + k * 0.05, 0.225), (-6 + k * 2, 0, 0), r=0.001, seg=1, node="Drawer3", texel=0.6)
    a.box("card", (0.17, 0.11, 0.06), (0.42, -0.16, 0.455), (0, 0, 14), r=0.002, node="Drawer2", texel=0.7)
    # Left end frame, modesty panel and stretcher.
    a.slab("paint", -0.690, -0.655, -0.31, 0.325, 0.02, 0.728, 0.004, 2)
    a.slab("darkmetal", -0.688, -0.657, -0.31, 0.325, 0.0, 0.022, 0.003)
    a.slab("paint", -0.655, x0, 0.295, 0.313, 0.22, 0.728, 0.003)
    a.slab("paint", -0.655, x0, 0.285, 0.297, 0.22, 0.236, 0.002)
    a.slab("paint", -0.655, x0, -0.335, -0.318, 0.690, 0.728, 0.002)
    # The last day at work: ring stains are in the top, the paper never moved.
    P.paper_stack(a, (-0.26, -0.04, 0.764), 0.21, 0.297, 0.0, 10, 1, 2)


@prop("guard_desk", views={"rear": dict(az=160, el=30), "detail": dict(az=200, el=28, fov=34, at=(0.2, 0.0, 0.9), dist=1.9)})
def guard_desk(a):
    """Checkpoint counter: plate-faced front, writing shelf, return pedestal, radio and log sheets."""
    a.mat("paint", painted("4a5a66", wear=0.6, rust=0.45, rough=0.5, dirt=0.65, splash=0.3))
    a.mat("grey", painted("787b79", wear=0.5, rust=0.35, rough=0.5, dirt=0.6))
    a.mat("top", wood("7b5532", "452a15", 0.55, wear=0.6, dirt=0.5))
    # Front: folded steel bays over a kick plate, capped by a transaction ledge.
    a.slab("darkmetal", -1.02, 1.02, -0.405, -0.245, 0, 0.09)
    for i in range(4):
        x0 = -1.04 + i * 0.52
        a.slab("paint", x0 + 0.002, x0 + 0.518, -0.430, -0.416, 0.085, 1.09, 0.005, 2)
        a.add(geo.plate(geo.rrect(0.43, 0.84, 0.02), 0.006, r=0.0028, seg=2), "paint", (x0 + 0.26, -0.4325, 0.60), geo.aim(F))
        for z in (0.14, 1.05):
            for s in (-1, 1):
                a.bolt("steel", (x0 + 0.26 + s * 0.232, -0.430, z), F, 0.006, "pan", False)
    for x in (-1.035, 1.035):
        a.slab("paint", x - 0.005, x + 0.005, -0.430, -0.235, 0.085, 1.09, 0.002)
    a.slab("grey", -1.03, 1.03, -0.247, -0.235, 0.09, 1.09, 0.002)
    a.slab("top", -1.04, 1.04, -0.468, -0.205, 1.09, 1.130, 0.006, 3)
    # Work surface behind it.
    a.slab("top", -1.0, 1.0, -0.235, 0.29, 0.742, 0.772, 0.005, 2)
    a.slab("black", -1.0, 1.0, 0.288, 0.294, 0.744, 0.770, 0.002)
    for x0, x1, y1 in ((-1.02, -0.985, 0.80), (0.94, 1.0, 0.29)):
        a.slab("grey", x0, x1, -0.235, y1, 0.02, 0.742, 0.004, 2)
        a.slab("darkmetal", x0 + 0.004, x1 - 0.004, -0.235, y1 - 0.01, 0, 0.022, 0.002)
    # Return pedestal; its drawers face the guard.
    with a.frame((-0.68, 0.50, 0), (0, 0, 180)):
        a.slab("top", -0.315, 0.315, -0.31, 0.215, 0.742, 0.772, 0.005, 2)
        P.carcass(a, "grey", -0.30, 0.30, -0.285, 0.30, 0.07, 0.742, 0.0018, 0.014, top=False)
        a.slab("darkmetal", -0.28, 0.28, -0.26, 0.28, 0, 0.075)
        for i, (z0, z1) in enumerate(((0.565, 0.732), (0.390, 0.555), (0.080, 0.380))):
            n = f"Drawer{i + 1}"
            P.drawer(a, n, "grey", -0.293, 0.293, z0, z1, -0.3025, 0.52, 0.017, 0.003, side=0.6, r=0.0035)
            P.cup_pull(a, "darkmetal", (0, -0.3025, z1 - 0.05), 0.11, 0.028, 0.0075, node=n)
        P.carton(a, (0.20, 0.15, 0.07), (-0.1, -0.16, 0.586), 10, "BADGES", node="Drawer1")
    # Desk set: monitor, handset, log book, stamp, key tray.
    a.box("black", (0.22, 0.16, 0.014), (0.30, -0.06, 0.779), (0, 0, 190), r=0.004, seg=2)
    a.rod("black", (0.30, -0.075, 0.78), (0.30, -0.085, 0.94), 0.016, 14)
    with a.frame((0.30, -0.075, 1.022), (0, 0, 190)):
        P.screen(a, (0, 0, 0), 0.46, 0.29, F, depth=0.035, bezel=0.02)
        a.box("black", (0.30, 0.05, 0.18), (0, 0.055, 0), r=0.015, seg=3)
    P.keyboard(a, (0.28, 0.13, 0.772), 0.42, 0.14, 178, "charcoal", "gray")
    a.box("charcoal", (0.17, 0.21, 0.045), (-0.22, 0.02, 0.795), (4, 0, 172), r=0.012, seg=3)
    with a.frame((-0.265, 0.02, 0.828), (4, 0, 172)):
        a.add(geo.sweep(geo.spline([(0, -0.10, -0.004), (0, -0.07, 0.014), (0, 0, 0.020), (0, 0.07, 0.014), (0, 0.10, -0.004)], 5), geo.rrect(0.044, 0.024, 0.010, 3)), "black")
    P.paper_stack(a, (0.72, 0.04, 0.772), 0.21, 0.297, 0.016, 186, 1, 3)
    P.book(a, (-0.55, 0.12, 0.789), (0.034, 0.23, 0.31), (0, 90, 90), "2d3d4b")
    a.sheet(900, 120, [["text", 450, 60, "CHECKPOINT  /  PRESENT ID", 78, "d9d4c2", "cond", "mm", 6]], (0, -0.4357, 0.86), (1.28, 0.17), part=False, mats=("paint",), wear=0.34)
    a.sheet(300, 200, [["box", 0, 0, 300, 200, "cfc8b0"], ["box", 12, 12, 276, 46, "9e261e"], ["text", 150, 36, "NO ENTRY WITHOUT ESCORT", 20, "pale", "cond", "mm", 1], ["rows", 24, 84, 250, 6, 17, "6c675a", 2]], (-0.78, -0.4357, 0.50), (0.27, 0.18))


def partition(a, x0, x1, z1, cloth="cloth", frame="frame", t=0.045):
    """Fabric office screen in the local xz plane, centred on y 0."""
    a.slab(cloth, x0 + 0.018, x1 - 0.018, -t * 0.36, t * 0.36, 0.11, z1 - 0.02, 0.006, 2)
    for x in (x0 + 0.011, x1 - 0.011):
        a.slab(frame, x - 0.011, x + 0.011, -t / 2, t / 2, 0.02, z1, 0.003)
    a.slab(frame, x0, x1, -t / 2, t / 2, z1 - 0.022, z1, 0.004, 2)
    a.slab(frame, x0 + 0.02, x1 - 0.02, -t * 0.42, t * 0.42, 0.015, 0.11, 0.003)
    for x in (x0 + 0.05, x1 - 0.05):
        P.foot(a, (x, 0, 0), 0.016, 0.026)


@prop("cubicle", views={"front": dict(az=-38, el=26), "detail": dict(az=20, el=26, fov=34, at=(-0.2, 0.75, 0.95), dist=1.9)}, micro="cloth")
def cubicle(a):
    """Corner workstation: cloth screens, laminate top on a bracket, dead monitor, pinned notes."""
    a.mat("cloth", fabric("6d7270", weave=0.004, wear=0.4, dirt=0.65, stain=0.7, fuzz=0.6), 0.004)
    a.mat("frame", painted("5d6163", wear=0.45, rust=0.2, rough=0.45, dirt=0.55))
    a.mat("lam", plastic("9c9788", 0.40, wear=0.6, dirt=0.6, texture=0.1))
    for x0, x1 in ((-1.205, 0.0), (0.0, 1.205)):
        with a.frame((0, 1.185, 0)):
            partition(a, x0, x1, 1.44)
    for x0, x1 in ((-1.165, -0.02), (-0.02, 1.165)):
        with a.frame((-1.185, 0.0, 0), (0, 0, 90)):
            partition(a, x0, x1, 1.44)
    # Worktop, cantilever brackets and a pedestal.
    a.slab("lam", -1.15, 0.85, 0.485, 1.155, 0.728, 0.756, 0.004, 2)
    a.slab("black", -1.15, 0.85, 0.480, 0.486, 0.729, 0.755, 0.002)
    for x in (-0.6, 0.2, 0.83):
        a.bar("frame", (x, 1.15, 0.715), (x, 0.56, 0.715), 0.004, 0.026, 0.001)
        a.bar("frame", (x, 1.15, 0.42), (x, 0.70, 0.70), 0.004, 0.026, 0.001)
    a.slab("frame", 0.826, 0.846, 0.52, 1.14, 0.0, 0.728, 0.003)
    with a.frame((-0.88, 0.80, 0)):
        P.carcass(a, "frame", -0.21, 0.21, -0.26, 0.28, 0.05, 0.70, 0.0016, 0.012)
        for z0, z1 in ((0.52, 0.688), (0.345, 0.512), (0.062, 0.337)):
            P.leaf(a, "frame", -0.205, 0.205, z0, z1, -0.278, 0.018, r=0.0035)
            P.cup_pull(a, "black", (0, -0.278, z1 - 0.045), 0.10, 0.026, 0.016)
        for x in (-0.17, 0.17):
            for y in (-0.21, 0.23):
                P.foot(a, (x, y, 0), 0.02, 0.05)
    # Monitor, keyboard, mug, overhead bin with a paper tray.
    a.lathe("black", [(0, 0), (0.12, 0), (0.12, 0.006), (0.03, 0.014), (0.022, 0.03), (0.020, 0.14), (0, 0.14)], (-0.22, 0.95, 0.756), n=28)
    with a.frame((-0.22, 0.925, 1.06), (-4, 0, 8)):
        P.screen(a, (0, 0, 0), 0.50, 0.32, depth=0.03, bezel=0.018)
        a.box("black", (0.32, 0.05, 0.2), (0, 0.05, 0), r=0.018, seg=3)
    P.keyboard(a, (-0.22, 0.66, 0.756), 0.43, 0.14, 6, "charcoal", "gray")
    a.add(geo.Soft((0.06, 0.10, 0.032), 0.014, (0, 0, 0.004)).mesh((6, 8, 4)), "charcoal", (0.10, 0.64, 0.772), (0, 0, -14))
    a.lathe("ivory", [(0, 0.003), (0.036, 0.003), (0.0385, 0.0), (0.041, 0.004), (0.041, 0.092), (0.0375, 0.094), (0.0365, 0.02), (0, 0.02)], (0.36, 0.72, 0.756), n=24)
    a.tube("ivory", geo.spline([(0.399, 0.72, 0.832), (0.425, 0.72, 0.825), (0.428, 0.72, 0.795), (0.399, 0.72, 0.778)], 5), 0.0045, 8)
    P.paper_stack(a, (0.55, 0.84, 0.756), 0.21, 0.297, 0.028, -7, 2, 3)
    P.paper_stack(a, (0.16, 0.90, 0.756), 0.21, 0.297, 0.0, 22, 1, 1)
    for k, (x, z, w, h, g) in enumerate(((0.35, 1.18, 0.21, 0.297, 3), (0.62, 1.22, 0.15, 0.10, -6), (0.66, 1.06, 0.12, 0.16, 4), (-0.70, 1.20, 0.297, 0.21, -2))):
        up = Matrix.Rotation(math.radians(g), 3, "Y") @ V((0, 0, 1))
        ops = [["rows", 14, 60, 170, 14, 14, "8a8578", 0.8], ["text", 14, 30, ("ROTA  WK 14", "CALL BACK", "PARKING", "FLOOR 2 PLAN")[k], 15, "26282a", "cond"], ["scrawl", 18, 56, 130, 7, 14, "2c3656", k + 3]]
        a.sheet(200, int(200 * h / w), ops, (x, 1.1678, z), (w, h), F, up, bg="cfc9b4" if k != 1 else "c9b45c", thick=0.0005, texel=1.5)
        a.lathe("red", [(0, 0), (0.005, 0), (0.0035, 0.004), (0.0048, 0.008), (0, 0.009)], V((x, 1.1674, z)) + up * h * 0.44, F, 10)
    a.slab("frame", -1.16, -1.04, 0.50, 1.14, 1.10, 1.115, 0.002)
    for k in range(5):
        P.book(a, (-1.095, 0.60 + k * 0.052, 1.115 + 0.125), (0.036, 0.10, 0.25), (0, 0, 90))


@prop("conference_table", views={"detail": dict(az=-30, el=22, fov=36, at=(-0.9, -0.5, 0.75), dist=2.4)})
def conference_table(a):
    """Four-metre boardroom table in split veneer, with the chairs as the meeting left them."""
    a.mat("top", wood("6d452a", "38200f", 0.75, wear=0.5, dirt=0.5))
    a.mat("edge", wood("5c3822", "2d190c", 0.6, wear=0.7, dirt=0.5))
    a.mat("seat", fabric("494d50", weave=0.0036, wear=0.5, dirt=0.6, stain=0.5, fuzz=0.6), 0.004)
    # Boat-shaped top in two leaves with a cable tray down the middle.
    def edge(x):
        return 0.60 + 0.10 * (1 - (x / 2.0) ** 2)
    for s in (-1, 1):
        n = 10
        pts = [(s * 2.0 * i / n, -edge(2.0 * i / n)) for i in range(n + 1)] + [(s * 2.0 * i / n, edge(2.0 * i / n)) for i in range(n, -1, -1)]
        pts = [(x + s * 0.0015 if abs(x) < 0.01 else x, y) for x, y in pts]
        if s < 0:
            pts = pts[::-1]
        a.add(geo.plate(pts, 0.034, r=0.006, seg=2), "top", (0, 0, 0.743))
    a.slab("edge", -1.75, 1.75, -0.48, 0.48, 0.685, 0.727, 0.004)
    a.slab("black", -0.42, 0.42, -0.07, 0.07, 0.758, 0.7625, 0.002, 2)
    for k in range(3):
        a.slab("gray", -0.30 + k * 0.22, -0.16 + k * 0.22, -0.04, 0.04, 0.7618, 0.764, 0.002)
    for s in (-1, 1):
        a.slab("edge", s * 1.22 - 0.05, s * 1.22 + 0.05, -0.36, 0.36, 0.05, 0.69, 0.006, 2)
        a.slab("darkmetal", s * 1.22 - 0.09, s * 1.22 + 0.09, -0.46, 0.46, 0.0, 0.055, 0.008, 2)
    a.slab("edge", -1.17, 1.17, -0.02, 0.02, 0.20, 0.60, 0.003)
    for k, (x, s, g, pull) in enumerate(((-1.35, -1, 8, 0.0), (-0.45, -1, -14, 0.0), (0.45, -1, 5, 0.0), (1.3, -1, -22, 0.0), (-1.3, 1, 4, 0.0), (-0.35, 1, 18, 0.0), (0.55, 1, -8, 0.0), (1.38, 1, 2, 0.0))):
        with a.frame((x, s * 0.935, 0), (0, 0, (180 if s < 0 else 0) + g * 0.8)):
            task_chair(a, spin=k * 17, h=0.46, top=1.02, lite=True)
    P.paper_stack(a, (-0.95, -0.38, 0.760), 0.21, 0.297, 0.006, 4, 1, 3)
    P.paper_stack(a, (0.85, 0.36, 0.760), 0.21, 0.297, 0.0, 170, 2, 2)
    P.paper_stack(a, (1.45, -0.12, 0.760), 0.21, 0.297, 0.0, 95, 3, 2)
    a.lathe("clear", [(0, 0.004), (0.028, 0.004), (0.033, 0.11), (0.0335, 0.11), (0.030, 0.0), (0, 0.0)], (-0.55, -0.34, 0.760), n=20)


@prop("whiteboard", floor=False, views={"detail": dict(az=-20, el=6, fov=32, at=(-0.2, -0.02, 1.2), dist=1.4)})
def whiteboard(a):
    """Two-metre board with ghosted plans, a pen tray and the last count nobody wiped."""
    a.mat("enamel", painted("c9cac4", wear=0.12, rust=0.2, rough=0.20, dirt=0.35, texture=0.0))
    f, R = P.fr((0, 0.003, 1.515))
    a.add(geo.rounded_box((1.96, 1.13, 0.012), 0.001, 1), "enamel", f(0, 0, 0), R)
    loop = [f(x, y, 0.0) for x, y in geo.rrect(1.975, 1.145, 0.016, 3)]
    a.add(geo.sweep(loop, geo.rrect(0.026, 0.024, 0.005, 2), True, up=F), "alu")
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.add(geo.Soft((0.046, 0.046, 0.030), 0.012).mesh((5, 5, 4)), "gray", f(sx * 0.977, sy * 0.562, 0.0), R)
    # Extruded pen tray.
    tray = geo.fillet([(0, 0), (0.0, -0.030), (0.078, -0.030), (0.086, -0.018), (0.082, -0.016), (0.074, -0.025), (0.004, -0.025), (0.004, 0)], 0.003, 2, True)
    a.add(geo.sweep([(-0.55, -0.020, 0.932), (0.55, -0.020, 0.932)], [(-x, y) for x, y in tray][::-1], up=U), "alu")
    for k, (x, m, g) in enumerate(((-0.3, "red", 4), (-0.16, "black", -3), (-0.02, "blue", 8))):
        with a.frame((x, -0.058, 0.916), (0, 0, g)):
            a.cyl("white", 0.0085, 0.095, (0, 0, 0), (1, 0, 0), 14)
            a.cyl(m, 0.0095, 0.042, (0.062, 0, 0), (1, 0, 0), 14, 0.002)
    a.box("charcoal", (0.13, 0.05, 0.030), (0.28, -0.054, 0.922), (0, 0, -5), r=0.006, seg=2)
    W, H = 1900, 1070
    ops = [["text", 90, 110, "SECTOR COUNTS", 74, "2b3f63", "pen", "lm"], ["line", [[80, 165], [760, 160]], "2b3f63", 6]]
    for i, (n, v) in enumerate((("GATE", "41"), ("WARD B", "17"), ("SUBLEVEL", "??"), ("MOTOR POOL", "9"))):
        ops += [["text", 110, 250 + i * 105, n, 60, "2b3f63", "pen", "lm"], ["text", 690, 250 + i * 105, v, 66, "8c2a22" if v == "??" else "2b3f63", "pen", "lm"]]
    ops += [["line", [[105, 250], [430, 246]], "8c2a22", 7], ["line", [[1010, 180], [1010, 900]], "343638", 5]]
    ops += [["box", 1110, 190, 620, 400, None, "343638", 6], ["box", 1110, 190, 230, 180, None, "343638", 6], ["box", 1480, 380, 250, 210, None, "343638", 6],
            ["line", [[1230, 700], [1300, 590], [1380, 470], [1560, 330]], "8c2a22", 8], ["poly", [[1560, 320], [1600, 290], [1580, 350]], "8c2a22"], ["text", 1140, 290, "B2", 60, "343638", "pen", "lm"], ["text", 1150, 770, "stairs are gone", 64, "8c2a22", "pen", "lm"], ["text", 1150, 870, "use duct  >", 64, "8c2a22", "pen", "lm"]]
    a.sheet(W, H, ops, f(0, 0, 0.006), (1.9, 1.07), part=False, mats=("enamel",), wear=0.30, alpha=0.85)


@prop("reception_desk", views={"rear": dict(az=160, el=30)})
def reception_desk(a):
    """Curved-front lobby counter: veneer panels over a recessed kick, steel reveal, stone-look ledge."""
    a.mat("veneer", wood("8c6038", "55341b", 0.6, wear=0.45, dirt=0.5))
    a.mat("ledge", plastic("8d8c86", 0.30, wear=0.4, dirt=0.55, texture=0.1))
    a.mat("grey", plastic("63676a", 0.5, wear=0.4, dirt=0.5, texture=0.4))
    a.slab("darkmetal", -1.80, 1.80, -0.28, -0.22, 0, 0.10)
    for i in range(5):
        x0, x1 = -1.83 + i * 0.732, -1.83 + (i + 1) * 0.732
        a.slab("veneer", x0 + 0.004, x1 - 0.004, -0.325, -0.303, 0.10, 0.80, 0.003, 2, grain="z")
        a.slab("veneer", x0 + 0.004, x1 - 0.004, -0.325, -0.303, 0.83, 1.06, 0.003, 2)
        a.slab("black", x0 - 0.004, x0 + 0.004, -0.309, -0.303, 0.10, 1.06, 0, texel=0.5)
    a.slab("stainless", -1.83, 1.83, -0.316, -0.303, 0.80, 0.83, 0.002)
    a.slab("grey", -1.83, 1.83, -0.303, -0.285, 0.0, 1.06, 0.001, texel=0.7)
    a.add(geo.plate(geo.rrect(3.70, 0.30, 0.02), 0.040, r=0.008, seg=3), "ledge", (0, -0.222, 1.080))
    for s in (-1, 1):
        a.slab("veneer", s * 1.82 - 0.028, s * 1.82 + 0.028, -0.30, 0.845, 0.02, 1.06, 0.004, 2, grain="y")
        a.slab("ledge", min(s * 1.70, s * 1.85), max(s * 1.70, s * 1.85), -0.074, 0.85, 1.060, 1.100, 0.008, 3)
        a.slab("grey", min(s * 1.17, s * 1.79), max(s * 1.17, s * 1.79), -0.28, 0.30, 0.05, 0.73, 0.004, 2)
        for k in range(3):
            z0 = 0.07 + k * 0.22
            with a.frame((s * 1.48, 0.30, 0), (0, 0, 180)):
                P.leaf(a, "veneer", -0.30, 0.30, z0, z0 + 0.21, -0.018, 0.018, r=0.003)
                P.d_pull(a, "stainless", (0, -0.018, z0 + 0.15), 0.14, 0.022, 0.005)
    a.slab("ledge", -1.79, 1.79, -0.285, 0.33, 0.735, 0.765, 0.004, 2)
    for x in (-0.75, 0.6):
        with a.frame((x, 0.0, 0.765), (0, 0, 180 + x * 14)):
            a.lathe("black", [(0, 0), (0.11, 0), (0.11, 0.006), (0.028, 0.014), (0.02, 0.03), (0.018, 0.13), (0, 0.13)], (0, 0.06, 0), n=26)
            with a.frame((0, 0.03, 0.235), (-4, 0, 0)):
                P.screen(a, (0, 0, 0), 0.46, 0.27, depth=0.03, bezel=0.016)
                a.box("black", (0.3, 0.045, 0.16), (0, 0.045, 0), r=0.016, seg=3)
            P.keyboard(a, (0.02, -0.19, 0), 0.42, 0.14, 0, "charcoal", "gray")
    P.paper_stack(a, (0.05, 0.06, 0.765), 0.21, 0.297, 0.02, 184, 0, 3)
    P.paper_stack(a, (-0.35, -0.22, 1.10), 0.21, 0.15, 0.004, 4, 2, 2)
    a.lathe("brass", [(0, 0), (0.042, 0), (0.044, 0.003), (0.037, 0.008), (0.038, 0.011), (0.033, 0.026), (0.013, 0.034), (0.0045, 0.036), (0.0045, 0.0425), (0, 0.0430)], (0.62, -0.26, 1.10), n=28)
    a.sheet(760, 120, [["text", 380, 60, "HELIX  BIOSYSTEMS", 74, "cfd2d0", "cond", "mm", 10]], (0, -0.3252, 0.945), (0.98, 0.155), part=False, mats=("veneer",), wear=0.2)


@prop("terminal", "computer_workstation", views={"detail": dict(az=-18, el=14, fov=30, at=(0, -0.1, 0.28), dist=0.95)}, limit=1024, density=600)
def terminal(a):
    """Desk computer."""
    if a.name == "terminal":
        return site_terminal(a)
    a.mat("case", plastic("a39b83", 0.50, wear=0.4, dirt=0.65, texture=0.7, bleach=0.5))
    a.mat("glass", plastic("171d1c", 0.12, wear=0.15, dirt=0.35, texture=0.0, bleach=0.0))
    with a.frame((-0.1, 0.11, 0)):
        # CRT monitor on a swivel foot.
        a.lathe("case", [(0, 0), (0.135, 0), (0.14, 0.006), (0.135, 0.018), (0.09, 0.028), (0.085, 0.075), (0, 0.075)], (0, 0.0, 0), n=32)
        ring = lambda w, h, y, r, dz=0.0: [(x, y, z + 0.278 + dz) for x, z in geo.rrect(w, h, r, 5)]
        body = geo.grid_skin([r[::-1] for r in (ring(0.43, 0.40, -0.185, 0.022), ring(0.442, 0.412, -0.178, 0.028), ring(0.442, 0.412, -0.120, 0.028), ring(0.43, 0.40, -0.112, 0.028), ring(0.39, 0.35, 0.02, 0.05, 0.004), ring(0.29, 0.25, 0.17, 0.05, 0.004), ring(0.25, 0.21, 0.225, 0.045, 0.004))][::-1], True, (True, False))
        a.add(geo.smooth(body, 40), "case")
        a.add(geo.plate(geo.rrect(0.432, 0.402, 0.022), 0.012, [geo.rrect(0.342, 0.272, 0.03, at=(0, 0.026))], 0.004, 2), "case", (0, -0.186, 0.278), geo.aim(F))
        # Bulged tube.
        rows = []
        for j in range(9):
            rows.append([V((-0.180 + 0.360 * i / 10, -0.170 - 0.013 * (1 - ((i - 5) / 5) ** 2) * (1 - ((j - 4) / 4) ** 2) ** 0.6, 0.160 + 0.290 * j / 8)) for i in range(11)])
        a.add(geo.smooth(geo.grid_skin(rows, False), 80), "glass", texel=0.8)
        for k in range(4):
            a.box("charcoal", (0.018, 0.006, 0.008), (0.07 + k * 0.026, -0.193, 0.112), r=0.0015, seg=1)
        a.lathe("led_green", [(0, 0), (0.0025, 0), (0.0025, 0.002), (0, 0.002)], (0.190, -0.192, 0.112), F, 8)
    with a.frame((0.372, 0.07, 0)):
        tower(a)
    P.keyboard(a, (-0.10, -0.205, 0), 0.45, 0.155, 0, "case", "case")
    a.add(geo.Soft((0.062, 0.105, 0.034), 0.015, (0, 0, 0.004)).mesh((6, 8, 4)), "case", (0.21, -0.205, 0.017), (0, 0, -8))
    a.tube("charcoal", geo.spline([(0.21, -0.152, 0.012), (0.20, -0.09, 0.004), (0.235, -0.03, 0.004), (0.24, 0.06, 0.004), (0.22, 0.20, 0.004)], 6), 0.0022, 6)


def tower(a, w=0.185, d=0.44, h=0.43, case="case", open_side=False):
    """Upright PC case at the local origin."""
    y0, y1 = -d / 2, d / 2
    for s in (-1, 1):
        for y in (y0 + 0.06, y1 - 0.05):
            a.slab("rubber", s * (w / 2 - 0.03) - 0.012, s * (w / 2 - 0.03) + 0.012, y - 0.012, y + 0.012, 0, 0.008, 0.002)
    a.slab("zinc", -w / 2 + 0.003, w / 2 - 0.003, y0 + 0.03, y1, 0.008, h - 0.004, 0.001)
    a.slab(case, -w / 2, w / 2, y0 + 0.024, y1 - 0.006, 0.010, h, 0.004, 2)
    a.slab(case, -w / 2, w / 2, y0, y0 + 0.026, 0.008, h, 0.010, 3)
    f, R = P.fr((0, y0, 0))
    for k in range(2):
        a.add(geo.rounded_box((0.148, 0.041, 0.004), 0.0015, 1), case, f(0, h - 0.045 - k * 0.046, 0.0008), R)
        a.add(geo.rounded_box((0.134, 0.002, 0.001), 0), "void", f(0, h - 0.040 - k * 0.046, 0.0030), R)
        a.add(geo.rounded_box((0.012, 0.005, 0.002), 0.0005, 1), "charcoal", f(0.055, h - 0.057 - k * 0.046, 0.0032), R)
    a.add(geo.rounded_box((0.10, 0.026, 0.003), 0.001, 1), "charcoal", f(0, h - 0.140, 0.0008), R)
    a.lathe("charcoal", [(0, 0), (0.015, 0), (0.015, 0.002), (0.011, 0.004), (0, 0.004)], f(0, h * 0.50), F, 20)
    for x, m in ((-0.03, "led_green"), (0.03, "led_amber")):
        a.add(geo.plate(geo.circle(0.0025, 8), 0.001), m, f(x, h * 0.50, 0.0006), R)
    for k in range(8):
        a.add(geo.rounded_box((0.11, 0.005, 0.001), 0), "void", f(0, 0.045 + k * 0.013, 0.0004), R, texel=0.4)
    b, Rb = P.fr((0, y1, 0), (0, 1, 0))
    a.add(geo.rounded_box((w - 0.05, 0.085, 0.002), 0.0005, 1), "charcoal", b(0, h - 0.06, 0.0005), Rb)
    for k in range(5):
        a.add(geo.rounded_box((w - 0.08, 0.016, 0.001), 0), "void", b(0.01, 0.05 + k * 0.021, 0.0004), Rb, texel=0.4)


def site_terminal(a):
    """HELIX site terminal: moulded one-piece housing, deep-set phosphor tube and raked keyboard."""
    a.mat("shell", plastic("7f8379", 0.50, wear=0.45, dirt=0.6, texture=0.9, bleach=0.4))
    a.mat("keys", plastic("4a4d4b", 0.5, wear=0.7, dirt=0.5, texture=0.4))
    z = 0.005
    # Side profile swept across the width: foot, keyboard deck, hood over the tube.
    prof = [(-0.322, z), (0.085, z), (0.088, z + 0.02), (0.088, 0.40), (0.070, 0.470), (0.030, 0.488), (-0.060, 0.488), (-0.085, 0.470), (-0.030, 0.150), (-0.045, 0.118), (-0.300, 0.052), (-0.322, 0.036)]
    side = geo.fillet(prof, [0.006, 0.01, 0.005, 0.05, 0.035, 0.02, 0.012, 0.012, 0.02, 0.02, 0.012, 0.01], 4, True)
    for s in (-1, 1):
        a.add(geo.plate([(p * -1, q) for p, q in side][::-1], 0.030, r=0.006, seg=3), "shell", (s * 0.243, 0, 0), geo.aim((-1, 0, 0)))
    inner = geo.fillet([(-0.312, z + 0.006), (0.084, z + 0.006), (0.084, 0.41), (0.062, 0.474), (0.026, 0.482), (-0.066, 0.482), (-0.072, 0.465), (-0.005, 0.145), (-0.028, 0.110), (-0.292, 0.044)], [0.004, 0.01, 0.05, 0.03, 0.02, 0.006, 0.02, 0.02, 0.02, 0.01], 4, True)
    a.add(geo.plate([(p * -1, q) for p, q in inner][::-1], 0.457, r=0.0), "shell", (0, 0, 0), geo.aim((-1, 0, 0)))
    # Screen plane leans back 12 degrees.
    n = V((0, -math.cos(math.radians(12)), -math.sin(math.radians(12))))
    up = V((0, -math.sin(math.radians(12)), math.cos(math.radians(12))))
    c = V((0, -0.040, 0.308))
    R = geo.aim(n, up)
    f = lambda x, y, zz=0.0: c + R @ V((x, y, zz))
    a.add(geo.plate(geo.rrect(0.440, 0.300, 0.030), 0.020, [geo.rrect(0.345, 0.232, 0.028, at=(-0.032, 0.0))], 0.006, 3), "shell", f(0, 0, 0.010), R)
    ops = [["box", 0, 0, 345, 232, "071109"]]
    for i, l in enumerate(("HELIX SITE NET  v4.11", "NODE 04   LINK LOST", "", "> LAST SYNC   0417 DAYS", "> RESERVE CELL  11%", "> QUARANTINE    ACTIVE", "> DOOR B2       SEALED", "", "AWAITING OPERATOR_")):
        ops.append(["text", 22, 30 + i * 21, l, 13.5, "58d07c" if i != 1 else "a8f0ba", "mono", "lm"])
    path, k = a.art("sheet", w=345, h=232, ops=ops, bg="071109")
    from forge.graph import S
    def tube(c_):
        g = c_.g
        col, _ = c_.printed("08120c", 0.1)
        return {"color": g.mix(0.75, col, "0a1410"), "rough": 0.10, "metal": 0.0, "height": 0.0, "depth": 0.0001, "emit": col, "power": 1.0}
    a.mat("tube", tube, 0.001)
    rows = []
    for j in range(9):
        rows.append([f(-0.032 - 0.1765 + 0.353 * i / 12, -0.120 + 0.240 * j / 8, 0.002 + 0.012 * (1 - ((i - 6) / 6) ** 2) * (1 - ((j - 4) / 4) ** 2)) for i in range(13)])
    a.add(geo.smooth(geo.grid_skin(rows, False), 80), "tube", texel=2.0)
    a.decal(path, f(-0.032, 0, 0.008), (0.325, 0.215), n, up, ("tube",), 0.0, 0.03, 0.1)
    for k_, m in enumerate(("charcoal", "charcoal", "red")):
        a.lathe(m, [(0, 0), (0.011, 0), (0.011, 0.005), (0.009, 0.007), (0, 0.007)], f(0.185, 0.07 - k_ * 0.034, 0.020), n, 18)
    a.lathe("led_green", [(0, 0), (0.003, 0), (0.0025, 0.002), (0, 0.0025)], f(0.185, 0.105, 0.020), n, 10)
    for q in range(6):
        a.add(geo.rounded_box((0.034, 0.0035, 0.001), 0), "void", f(0.187, -0.06 - q * 0.009, 0.0202), R, texel=0.5)
    # Keyboard deck.
    tilt = math.degrees(math.atan2(0.118 - 0.052, 0.255))
    with a.frame((0, -0.172, 0.0905), (tilt, 0, 0)):
        a.box("void", (0.42, 0.205, 0.003), (0, 0, 0.0), r=0, texel=0.4)
        P_keys(a)
    a.text("HELIX", f(-0.175, -0.134, 0.0202), 0.014, "c9ccc6", mats=("shell",), normal=n, up=up, wear=0.15, track=2.0)
    for s in (-1, 1):
        a.slab("rubber", s * 0.2 - 0.02, s * 0.2 + 0.02, -0.29, -0.25, 0.005, 0.008, 0.001)
    b, Rb = P.fr((0, 0.088, 0.25), (0, 1, 0))
    for q in range(14):
        a.add(geo.rounded_box((0.34, 0.006, 0.001), 0), "void", b(0, 0.11 - q * 0.013, 0.0004), Rb, texel=0.4)


def P_keys(a):
    u = 0.0252
    for r in range(5):
        x = -0.2
        cells = [1.4] + [1] * 13 + [1.5] if r < 4 else [1.6, 1.3, 7.6, 1.3, 1.6, 2.5]
        k = 15.9 / sum(cells)
        for i, c in enumerate(cells):
            w = u * c * k
            a.add(geo.rounded_box((w - 0.0025, 0.0335, 0.011), 0.002, 1, (0.84, 0.80)), "red" if (r, i) == (0, 0) else "keys", (x + w / 2, 0.080 - r * 0.0385, 0.008), node="Body")
            x += w


@prop("computer_tower", limit=1024, density=600, views={"open": dict(az=58, el=18)})
def computer_tower(a):
    """Upright case with its side panel hinged off: board, drive cage, ribbon leads and dust."""
    a.mat("case", plastic("a39b83", 0.50, wear=0.45, dirt=0.65, texture=0.7, bleach=0.5))
    a.mat("pcb", plastic("2c4a34", 0.5, wear=0.1, dirt=0.6, texture=0.2))
    a.mat("ribbon", plastic("8b8d88", 0.5, wear=0.1, dirt=0.5))
    x0, x1, y0, y1, h = -0.093, 0.093, -0.236, 0.220, 0.452
    for s in (-1, 1):
        for y in (y0 + 0.07, y1 - 0.05):
            a.slab("rubber", s * 0.065 - 0.012, s * 0.065 + 0.012, y - 0.012, y + 0.012, 0, 0.009, 0.002)
    t = 0.0016
    a.slab("case", x0, x0 + t, y0 + 0.026, y1, 0.009, h, 0.0008)
    a.slab("case", x0, x1, y0 + 0.026, y1, h - t, h, 0.0008)
    a.slab("zinc", x0, x1 - 0.001, y0 + 0.026, y1, 0.009, 0.011, 0)
    a.slab("zinc", x0, x1 - 0.001, y1 - 0.002, y1, 0.009, h - t, 0)
    a.slab("zinc", x1 - 0.012, x1 - 0.002, y0 + 0.028, y0 + 0.030, 0.011, h - t, 0)
    for z0, z1 in ((0.011, 0.020), (h - 0.012, h - t)):
        a.slab("zinc", x1 - 0.003, x1 - 0.0014, y0 + 0.03, y1 - 0.002, z0, z1, 0)
    a.slab("case", x0, x1, y0, y0 + 0.028, 0.008, h, 0.010, 3)
    f, R = P.fr((0, y0, 0))
    for k in range(3):
        a.add(geo.rounded_box((0.150, 0.041, 0.004), 0.0015, 1), "case", f(0, h - 0.045 - k * 0.046, 0.0), R)
        if k < 2:
            a.add(geo.rounded_box((0.134, 0.002, 0.001), 0), "void", f(0, h - 0.040 - k * 0.046, 0.0022), R)
            a.add(geo.rounded_box((0.012, 0.005, 0.002), 0.0005, 1), "charcoal", f(0.055, h - 0.057 - k * 0.046, 0.0024), R)
    a.lathe("charcoal", [(0, 0), (0.015, 0), (0.015, 0.002), (0.011, 0.0035), (0, 0.0035)], f(0, 0.235), F, 20)
    for x, m in ((-0.03, "led_green"), (0.03, "led_amber")):
        a.add(geo.plate(geo.circle(0.0025, 8), 0.001), m, f(x, 0.235, 0.0006), R)
    for k in range(9):
        a.add(geo.rounded_box((0.11, 0.005, 0.001), 0), "void", f(0, 0.045 + k * 0.014, 0.0004), R, texel=0.4)
    # Guts: board on the far wall, cards, PSU, drive cage and loom.
    a.slab("pcb", x0 + 0.007, x0 + 0.009, -0.10, y1 - 0.01, 0.05, 0.31, 0)
    a.box("charcoal", (0.045, 0.07, 0.07), (x0 + 0.032, 0.06, 0.24), r=0.003)
    a.lathe("black", [(0, 0), (0.033, 0), (0.033, 0.012), (0.026, 0.012), (0.026, 0.002), (0.011, 0.002), (0.011, 0.011), (0, 0.011)], (x0 + 0.055, 0.06, 0.24), (1, 0, 0), 24)
    for k in range(3):
        a.box("pcb", (0.085, 0.16, 0.0016), (x0 + 0.053, 0.125, 0.085 + k * 0.034), r=0)
        for j in range(4):
            a.box("black", (0.014, 0.014, 0.003), (x0 + 0.03 + 0.016 * j, 0.10 + 0.02 * (j % 3), 0.0875 + k * 0.034), r=0.0005, seg=1)
    for k in range(3):
        a.box("black" if k else "blue", (0.028, 0.13, 0.004), (x0 + 0.024, -0.03 + 0.0, 0.16 + k * 0.011), r=0, texel=0.8)
    for k in range(16):
        a.cyl("zinc" if k % 3 else "blue", 0.004, 0.014, (x0 + 0.015, -0.08 + (k * 37 % 11) * 0.026, 0.07 + (k * 53 % 13) * 0.018), (1, 0, 0), 8, 0.0005, texel=0.6)
    a.box("zinc", (0.15, 0.14, 0.086), (0.0, y1 - 0.075, h - 0.050), r=0.002)
    a.lathe("void", [(0, 0), (0.034, 0), (0.034, 0.0006), (0, 0.0006)], (0.0752, y1 - 0.075, h - 0.05), (1, 0, 0), 22, texel=0.4)
    a.box("zinc", (0.150, 0.14, 0.135), (0.0, y0 + 0.105, h - 0.085), r=0.002)
    a.box("charcoal", (0.105, 0.145, 0.026), (0.0, y0 + 0.108, 0.23), r=0.002)
    a.box("charcoal", (0.105, 0.145, 0.026), (0.0, y0 + 0.108, 0.185), r=0.002)
    a.add(geo.sweep(geo.spline([(0.03, y0 + 0.18, 0.23), (0.05, -0.02, 0.22), (0.055, 0.0, 0.17), (0.02, 0.0, 0.11), (-0.07, 0.0, 0.10)], 6), geo.rrect(0.045, 0.0012, 0.0005, 1)), "ribbon")
    for k, m in enumerate(("red", "yellow", "black", "black")):
        a.tube(m, geo.spline([(0.01 + k * 0.004, y1 - 0.145, h - 0.07), (0.045, y1 - 0.17, 0.31 - k * 0.008), (0.05, 0.02 - k * 0.006, 0.27), (0.04, y0 + 0.18, 0.20 + k * 0.004)], 6), 0.0016, 5)
    n = "Panel"
    a.slab("case", x1 - 0.0014, x1 + 0.0025, y0 + 0.030, y1 - 0.001, 0.010, h - 0.002, 0.0012, node=n)
    a.slab("zinc", x1 - 0.0026, x1 - 0.0015, y0 + 0.036, y1 - 0.008, 0.016, h - 0.008, 0, node=n, texel=0.6)
    a.pivot(n, (x1 + 0.0025, y1 - 0.001, 0.010))
    b, Rb = P.fr((0, y1, 0), (0, 1, 0))
    for k in range(5):
        a.add(geo.rounded_box((0.11, 0.016, 0.001), 0), "void", b(0.01, 0.06 + k * 0.021, 0.0002), Rb, texel=0.4)


@prop("wall_clock", floor=False, limit=512, density=700, views={"front": dict(az=-28, el=8), "back": dict(az=30, el=-12)})
def wall_clock(a):
    """Institution clock stopped at 4:17, domed lens, crazed face."""
    a.mat("rim", painted("2b2d2e", wear=0.4, rust=0.3, rough=0.4, dirt=0.5))
    a.mat("face", paper("c9c3ad", 0.7, 0.8))
    c = V((0, 0, 0.18))
    a.lathe("rim", [(0, 0), (0.168, 0), (0.172, 0.006), (0.172, 0.030), (0.178, 0.034), (0.178, 0.046), (0.170, 0.055), (0.160, 0.052), (0.156, 0.040), (0, 0.040)], c, F, 48, 40)
    ops = [["disc", 160, 160, 160, "c9c3ad"]]
    for i in range(60):
        t = math.radians(i * 6)
        r0 = 132 if i % 5 else 122
        ops.append(["line", [[160 + r0 * math.sin(t), 160 - r0 * math.cos(t)], [160 + 144 * math.sin(t), 160 - 144 * math.cos(t)]], "22242a", 2 if i % 5 else 6])
    for i in range(1, 13):
        t = math.radians(i * 30)
        ops.append(["text", 160 + 98 * math.sin(t), 160 - 98 * math.cos(t), str(i), 34, "22242a", "sans", "mm"])
    ops.append(["text", 160, 212, "MERIDIAN", 11, "22242a", "cond", "mm", 1.5])
    a.sheet(320, 320, ops, c + V((0, -0.0402, 0)), (0.312, 0.312), thick=0.0008, r=0.155, rough=0.7)
    for ang, l, w in ((4 * 30 + 8.5, 0.080, 0.008), (17 * 6, 0.118, 0.0055), (262, 0.125, 0.002)):
        t = math.radians(ang)
        d = V((math.sin(t), 0, math.cos(t)))
        a.bar("rim" if w > 0.003 else "red", c + V((0, -0.0435, 0)) - d * 0.022, c + V((0, -0.0435, 0)) + d * l, w, 0.0012, 0, up=F)
    a.lathe("rim", [(0, 0), (0.007, 0), (0.006, 0.004), (0, 0.004)], c + V((0, -0.043, 0)), F, 14)
    a.lathe("clear", [(0.158, 0.051), (0.12, 0.060), (0.06, 0.065), (0, 0.066)], c, F, 36)


@prop("boxes", views={"detail": dict(az=-30, el=22, fov=34, at=(0.2, -0.1, 0.55), dist=1.5)}, limit=1024)
def boxes(a):
    """A removal pile: taped shippers, one burst and one open with its packing showing."""
    P.carton(a, (0.57, 0.47, 0.42), (-0.002, 0.0, 0.0), 1.5, "RECORDS  2 OF 9")
    P.carton(a, (0.44, 0.44, 0.40), (0.60, -0.095, 0.0), -5, "FRAGILE")
    P.carton(a, (0.50, 0.40, 0.30), (0.07, 0.01, 0.428), -10, "WARD LINEN")
    with a.frame((0.59, -0.07, 0.408), (0, 0, 12)):
        w, d, h, t = 0.34, 0.30, 0.22, 0.004
        for s in (-1, 1):
            a.slab("card", s * w / 2 - t / 2, s * w / 2 + t / 2, -d / 2, d / 2, 0, h, 0.001)
            a.slab("card", -w / 2, w / 2, s * d / 2 - t / 2, s * d / 2 + t / 2, 0, h, 0.001)
        a.slab("card", -w / 2, w / 2, -d / 2, d / 2, 0.0, 0.004, 0)
        for s, ang in ((-1, 38), (1, 62)):
            a.add(geo.rounded_box((0.14, d - 0.01, t), 0.001, 1), "card", (s * (w / 2 + 0.065 * math.cos(math.radians(ang))), 0, h + 0.068 * math.sin(math.radians(ang))), (0, -s * ang, 0))
        a.add(geo.rounded_box((w - 0.01, 0.13, t), 0.001, 1), "card", (0, -d / 2 - 0.028, h + 0.056), (64, 0, 0))
        a.add(geo.Soft((w - 0.02, d - 0.02, 0.06), 0.02, (0, 0, 0.02), lump=0.03, seed=5).mesh((14, 12, 3)), "paper", (0, 0, h - 0.045))
    P.paper_stack(a, (0.10, 0.0, 0.733), 0.21, 0.15, 0.0, 14, 2, 2)
    with a.frame((-0.1, 0.0, 0.738), (0, 0, 0)):
        P.carton(a, (0.24, 0.20, 0.11), (0.0, 0.0, 0.0), 18, "TAPE")


@prop("vending", views={"detail": dict(az=14, el=6, fov=34, at=(0.1, -0.35, 1.15), dist=1.6)})
def vending(a):
    """Glass-front snack machine, raided through the flap, coils half empty."""
    a.mat("paint", painted("7c2d26", wear=0.5, rust=0.45, rough=0.36, dirt=0.6, splash=0.3, texture=0.5))
    a.mat("inner", painted("4b4f50", wear=0.2, rust=0.2, rough=0.5, dirt=0.6))
    for i, c in enumerate(("9c7a2a", "3e6a50", "8a3a2a", "c2b48c", "3a4f74")):
        a.mat(f"pack{i}", plastic(c, 0.35, wear=0.3, dirt=0.4, texture=0.1))
    y0, y1 = -0.330, 0.375
    for sx in (-1, 1):
        for y in (y0 + 0.08, y1 - 0.06):
            P.foot(a, (sx * 0.38, y, 0), 0.026, 0.05)
    t = 0.04
    for s in (-1, 1):
        a.slab("paint", min(s * 0.41, s * 0.45), max(s * 0.41, s * 0.45), y0, y1, 0.04, 1.9, 0.008, 3)
    a.slab("paint", -0.44, 0.44, y0, y1, 1.82, 1.9, 0.008, 3)
    a.slab("paint", -0.44, 0.44, y0, y1, 0.04, 0.40, 0.006, 2)
    a.slab("paint", -0.44, 0.44, y1 - 0.02, y1, 0.05, 1.88, 0.004)
    a.slab("inner", -0.41, 0.41, y1 - 0.12, y1 - 0.115, 0.40, 1.82, 0)
    a.slab("inner", 0.20, 0.41, y0 + 0.01, y1 - 0.12, 0.40, 1.82, 0.002)
    g = a.rng
    for r in range(5):
        z = 0.56 + r * 0.245
        a.slab("inner", -0.41, 0.20, y0 + 0.06, y1 - 0.13, z - 0.012, z, 0.002)
        a.slab("gray", -0.41, 0.20, y0 + 0.052, y0 + 0.061, z - 0.020, z + 0.010, 0.001)
        for c in range(5):
            x = -0.35 + c * 0.122
            a.text(f"{chr(65 + r)}{c + 1}", (x, y0 + 0.052, z - 0.005), 0.014, "26282a", mats=("gray",), wear=0.05, depth=0.004)
            pts = [V((x + 0.040 * math.cos(q), y0 + 0.08 + 0.030 * q / 6.283, z + 0.046 + 0.040 * math.sin(q))) for q in [k * 6.283 / 9 for k in range(int(9 * 8.5))]]
            a.tube("steel", pts, 0.0019, 4, texel=0.4)
            left = g.choice((0, 0, 0, 1, 2, 4))
            for k in range(left):
                yy = y0 + 0.33 - k * 0.06
                ob = geo.Soft((0.088, 0.034, 0.135), 0.012, (0, 0.010, 0), lump=0.004, seed=g.randint(1, 60), pinch=0.02, gather=0.002).mesh((6, 4, 8))
                a.add(ob, f"pack{(r * 2 + c) % 5}", (x, yy, z + 0.072), (g.uniform(-8, 4), 0, g.uniform(-5, 5)), texel=0.8)
    a.add(geo.plate(geo.rrect(0.61, 1.30, 0.02), 0.006), "pane_dirty", (-0.105, y0 + 0.004, 1.17), geo.aim(F))
    a.add(geo.plate(geo.rrect(0.88, 1.84, 0.02), 0.030, [geo.rrect(0.585, 1.28, 0.02, at=(-0.105, 0.20)), geo.rrect(0.50, 0.16, 0.012, at=(-0.105, -0.64))], 0.006, 2), "paint", (0, y0 - 0.010, 0.97), geo.aim(F))
    a.add(geo.plate(geo.rrect(0.613, 1.308, 0.026), 0.010, [geo.rrect(0.580, 1.275, 0.02)], 0.003), "black", (-0.105, y0 - 0.026, 1.17), geo.aim(F))
    # Delivery chute and its push flap, jammed inwards.
    a.slab("void", -0.36, 0.15, y0 + 0.06, y0 + 0.062, 0.25, 0.42, 0, texel=0.3)
    a.add(geo.rounded_box((0.495, 0.150, 0.006), 0.002, 1), "black", (-0.105, y0 + 0.018, 0.335), geo.aim((0, -0.94, 0.34)))
    f, R = P.fr((0.315, y0 - 0.025, 1.12))
    a.add(geo.plate(geo.rrect(0.20, 0.70, 0.012), 0.008, r=0.003, seg=2), "black", f(0, 0, 0.004), R)
    a.add(geo.plate(geo.rrect(0.15, 0.042, 0.003), 0.002), "screen", f(0, 0.29, 0.0085), R)
    for r in range(4):
        for c in range(3):
            a.add(geo.rounded_box((0.034, 0.026, 0.007), 0.002, 2), "gray", f(-0.044 + c * 0.044, 0.215 - r * 0.034, 0.0105), R)
            a.text("123456789C0E"[r * 3 + c], f(-0.044 + c * 0.044, 0.215 - r * 0.034, 0.014), 0.014, "e2decf", "sans", mats=("gray",), wear=0.15, depth=0.004)
    a.add(geo.plate(geo.rrect(0.14, 0.075, 0.006), 0.018, r=0.005, seg=2), "charcoal", f(0, 0.02, 0.012), R)
    a.add(geo.plate(geo.rrect(0.075, 0.005, 0.002), 0.001), "void", f(0, 0.025, 0.0213), R)
    a.add(geo.plate(geo.rrect(0.06, 0.06, 0.006), 0.006, r=0.002), "stainless", f(-0.03, -0.085, 0.010), R)
    a.add(geo.plate(geo.rrect(0.003, 0.028, 0.001), 0.001), "void", f(-0.03, -0.085, 0.0135), R)
    a.lathe("stainless", [(0, 0), (0.014, 0), (0.014, 0.004), (0.010, 0.007), (0, 0.007)], f(0.045, -0.085, 0.008), F, 18)
    a.add(geo.plate(geo.rrect(0.085, 0.055, 0.008), 0.004, [geo.rrect(0.068, 0.038, 0.005)], 0.001), "stainless", f(0, -0.29, 0.009), R)
    a.add(geo.plate(geo.rrect(0.07, 0.04, 0.005), 0.001), "void", f(0, -0.29, 0.0084), R)
    P.lock(a, (0.415, y0 - 0.025, 1.0), 0.012)
    for z in (0.45, 1.5):
        hw.hinge(a, "darkmetal", (-0.446, y0 + 0.004, z), F, U, 0.10, 0.008)
    a.sheet(800, 150, [["text", 400, 84, "NIGHTSTOP", 120, "e0d6b6", "slab", "mm", 4]], (-0.105, y0 - 0.0252, 0.49), (0.56, 0.105), part=False, mats=("paint",), wear=0.28)
    a.sheet(300, 110, [["text", 150, 34, "EXACT CHANGE", 30, "e0d6b6", "cond", "mm", 1], ["text", 150, 76, "NO REFUNDS", 30, "e0d6b6", "cond", "mm", 1]], (0.315, y0 - 0.0252, 0.52), (0.16, 0.058), part=False, mats=("paint",), wear=0.2)


@prop("notice_board", views={"detail": dict(az=-20, el=10, fov=34, at=(0, -0.1, 1.3), dist=2.0)})
def notice_board(a):
    """Roofed roadside board on timber posts, layered with missing-person sheets."""
    a.mat("post", wood("857058", "4f3e2b", 0.0, wear=0.6, dirt=0.6, grey=0.75, splash=0.3))
    a.mat("board", wood("9c8260", "6d5538", 0.0, wear=0.5, dirt=0.6, grey=0.45, ring=0.2))
    a.mat("shingle", wood("6b5b47", "3d3124", 0.0, wear=0.7, dirt=0.7, grey=0.6))
    for s in (-1, 1):
        P.plank(a, "post", (s * 0.86, 0, 0), (s * 0.86, 0, 1.80), 0.10, 0.10, up=(0, 1, 0), rough=0.003, seg=12)
        a.lathe("concrete", [(0, -0.013), (0.13, -0.013), (0.12, 0.012), (0.07, 0.030), (0, 0.032)], (s * 0.86, 0, 0), n=16)
        for y in (-1, 1):
            P.plank(a, "post", (s * 0.86, 0, 1.55), (s * 0.86, y * 0.30, 1.80), 0.05, 0.05, up=(1, 0, 0), seg=3)
    a.slab("board", -0.81, 0.81, -0.012, 0.012, 0.78, 1.62, 0.002)
    for z in (0.76, 1.64):
        P.plank(a, "post", (-0.83, -0.004, z), (0.83, -0.004, z), 0.07, 0.045, up=(0, 1, 0), seg=10)
    for s in (-1, 1):
        P.plank(a, "post", (s * 0.79, -0.004, 0.78), (s * 0.79, -0.004, 1.62), 0.05, 0.045, up=(0, 1, 0), seg=6)
    # Pitched roof: rafters, ridge, three courses of split shingles a side.
    for s in (-1, 1):
        P.plank(a, "post", (s * 0.88, 0, 1.955), (s * 0.88, -0.36, 1.765), 0.05, 0.06, up=(0, 1, 2), seg=3)
        P.plank(a, "post", (s * 0.88, 0, 1.955), (s * 0.88, 0.36, 1.765), 0.05, 0.06, up=(0, -1, 2), seg=3)
    g = a.rng
    ang = math.atan2(0.19, 0.36)
    for s in (-1, 1):
        n = V((0, s * math.sin(ang), math.cos(ang)))
        for c in range(3):
            x = -0.985
            while x < 0.95:
                w = min(g.uniform(0.09, 0.17), 0.985 - x)
                if not (s < 0 and c == 1 and 0.2 < x < 0.42):
                    t0, t1 = c * 0.130 - 0.01, c * 0.130 + 0.165
                    p = lambda t, up: V((x + w / 2, s * (0.0 + t * math.cos(ang)), 1.985 - t * math.sin(ang))) + n * up
                    P.plank(a, "shingle", p(t0, 0.002), p(t1 + 0.012 + g.uniform(-0.010, 0.0), 0.019), w - 0.006, 0.010, up=n, rough=0.003, seg=2, texel=0.8)
                x += w
    P.plank(a, "post", (-0.985, 0, 2.006), (0.985, 0, 2.006), 0.07, 0.022, up=U, seg=8)
    a.add(geo.plate(geo.rrect(0.56, 0.085, 0.006), 0.0025, r=0.0008), "zinc", (0, -0.034, 1.645), geo.aim(F))
    a.sheet(560, 85, [["text", 280, 43, "PUBLIC NOTICES", 58, "24282a", "cond", "mm", 5]], (0, -0.0354, 1.645), part=False, mats=("zinc",), wear=0.25)
    heads = (("MISSING", "9e261e"), ("EVACUATION", "25425e"), ("CURFEW 2000", "1a1b1c"), ("MISSING", "9e261e"), ("WATER POINT", "26543a"), ("HAVE YOU SEEN", "1a1b1c"), ("CHECKPOINT", "25425e"), ("MISSING", "9e261e"), ("TRADE", "1a1b1c"))
    for k, (t, c) in enumerate(heads):
        w = g.choice((0.21, 0.21, 0.18, 0.148))
        h = w * 1.4
        x, z = -0.66 + (k % 5) * 0.31 + g.uniform(-0.05, 0.05), (1.42 if k < 5 else 1.04) + g.uniform(-0.06, 0.05)
        if k >= 5:
            x += 0.14
        up = Matrix.Rotation(math.radians(g.uniform(-9, 9)), 3, "Y") @ V((0, 0, 1))
        ops = [["text", 105, 26, t, 26, c, "cond", "mm", 1]]
        ops += [["box", 45, 50, 120, 110, "8f8a7c"], ["disc", 105, 92, 26, "6a665c"], ["box", 68, 122, 74, 38, "6a665c", None, 0, 14]] if t in ("MISSING", "HAVE YOU SEEN") else [["rows", 20, 60, 170, 8, 13, "7c776a", 2]]
        ops += [["scrawl", 20, 186, 160, 6, 16, "2c3044", k + 5]]
        a.sheet(210, 294, ops, (x, -0.0126 - k * 0.0006, z), (w, h), F, up, bg=("cfc8b0", "c7c2ae", "d2ccb6")[k % 3], thick=0.0005, texel=1.6, rough=0.9)
        a.lathe("iron", [(0, 0), (0.004, 0), (0.003, 0.0015), (0, 0.002)], V((x, -0.0130 - k * 0.0006, z)) + up * h * 0.46, F, 8)
