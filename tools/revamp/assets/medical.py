"""Ward, theatre and laboratory equipment."""
import math
from mathutils import Vector as V, Matrix, noise
from forge import geo, hardware as hw, parts as P, kit as K
from forge.registry import prop
from forge.surface import painted, bare, plastic, paper, fabric, rubber, film, wood, glow

F, B, U, R_, L_ = (0, -1, 0), (0, 1, 0), (0, 0, 1), (1, 0, 0), (-1, 0, 0)


def common(a, enamel="b9b9ad", vinyl="3e5560"):
    """Finishes shared by ward furniture: hospital enamel, sealed vinyl, washed linen."""
    a.mat("enamel", painted(enamel, wear=0.5, rust=0.55, rough=0.42, dirt=0.5, splash=0.03))
    a.mat("vinyl", plastic(vinyl, 0.44, wear=0.5, dirt=0.5, texture=0.5), 0.004)
    a.mat("linen", fabric("aeb0a4", weave=0.0016, wear=0.3, dirt=0.5, stain=0.95, fuzz=0.3), 0.004)
    a.mat("blanket", fabric("5f7478", weave=0.0045, wear=0.4, dirt=0.5, stain=0.4, fuzz=0.9, stripe=("9aa09a", 0.40, 0.14)), 0.004)


def stain(a, at, w, h, normal, up, mats, seed=1, color="3f1714", alpha=0.8, n=12, depth=0.03):
    """An old spill soaked into cloth or dried on enamel."""
    ops = []
    for k in range(n):
        t = k * 2.4 + seed
        d = 60 * (k / n) ** 0.8
        ops.append(["disc", 100 + d * math.cos(t) * (1 + 0.3 * math.sin(k * 3 + seed)), 100 + d * math.sin(t), 34 * (1 - 0.8 * k / n) + 4 * ((k * 7 + seed) % 3), color + "a0"])
    a.sheet(200, 200, ops, at, (w, h), normal, up, part=False, mats=mats, wear=0.34, depth=depth, rough=0.55, alpha=alpha)


def side_rail(a, x, y0, y1, zt, zb, s, posts=3, mat="steel"):
    """Drop-side safety rail: bent tube frame, inner bars, pivots on the deck."""
    path = geo.fillet([(x, y0, zb), (x, y0, zt), (x, y1, zt), (x, y1, zb)], 0.05, 5)
    a.tube(mat, path, 0.0125, 10)
    a.rod(mat, (x, y0, (zt + zb) / 2), (x, y1, (zt + zb) / 2), 0.008, 10)
    for k in range(1, posts + 1):
        y = y0 + (y1 - y0) * k / (posts + 1)
        a.rod(mat, (x, y, zb - 0.01), (x, y, zt), 0.008, 10)
    a.bar(mat, (x, y0 - 0.02, zb), (x, y1 + 0.02, zb), 0.014, 0.030, 0.003)


# ---------------------------------------------------------------- beds

@prop("hospital_bed", views={"detail": dict(az=-38, el=24, fov=36, at=(0, 0.35, 0.7), dist=2.0), "low": dict(az=-60, el=6, fov=40, at=(0, 0, 0.35), dist=2.6)})
def hospital_bed(a):
    """Ward bed with raised back section: enamel ends, drop rails, hydraulic lift, stained linen."""
    common(a)
    a.mat("panel", plastic("9a8f76", 0.42, wear=0.5, dirt=0.45, texture=0.4))
    # Ends.
    for y, zt, o in ((1.000, 1.150, 1), (-0.982, 0.915, -1)):
        a.tube("enamel", geo.fillet([(-0.430, y, 0.36), (-0.430, y, zt - 0.016), (0.430, y, zt - 0.016), (0.430, y, 0.36)], 0.085, 6), 0.0165, 12)
        a.add(geo.plate(geo.rrect(0.80, zt - 0.60, 0.05, 5), 0.016, r=0.004, seg=2), "panel", (0, y, (zt + 0.53) / 2), geo.aim((0, o, 0)))
        for s in (-1, 1):
            a.lathe("rubber", [(0.018, -0.02), (0.045, -0.02), (0.050, -0.013), (0.050, 0.013), (0.045, 0.02), (0.018, 0.02)], (s * 0.430, y, 0.40), n=20)
            a.bar("enamel", (s * 0.430, y - o * 0.01, 0.445), (s * 0.430, y - o * 0.09, 0.445), 0.030, 0.05, 0.003)
    # Deck: side rails, cross members, raised back leaf on its gas strut.
    for s in (-1, 1):
        a.bar("enamel", (s * 0.400, -0.93, 0.445), (s * 0.400, 0.95, 0.445), 0.030, 0.050, 0.004)
        a.bar("enamel", (s * 0.350, 0.17, 0.500), (s * 0.350, 0.865, 0.795), 0.025, 0.030, 0.003, up=(0, -0.4, 0.9))
    for y in (-0.90, -0.45, 0.14, 0.60, 0.92):
        a.bar("enamel", (-0.385, y, 0.440), (0.385, y, 0.440), 0.030, 0.034, 0.003)
    a.slab("enamel", -0.385, 0.385, -0.92, 0.155, 0.469, 0.475, 0.001)
    f, q = P.fr((0, 0.515, 0.655), (0, -math.sin(0.40), math.cos(0.40)), (0, 1, 0))
    a.add(geo.plate(geo.rrect(0.74, 0.76, 0.01), 0.006), "enamel", f(0, 0, 0.008), q)
    a.rod("steel", (0, 0.10, 0.425), (0, 0.50, 0.640), 0.016, 14)
    a.rod("chrome", (0, 0.40, 0.586), (0, 0.62, 0.705), 0.008, 12)
    # Lift: base frame, two arms, hydraulic foot pedal.
    for s in (-1, 1):
        a.bar("enamel", (s * 0.300, -0.80, 0.185), (s * 0.300, 0.80, 0.185), 0.04, 0.06, 0.004)
        for y0, y1 in ((-0.62, -0.34), (0.30, 0.58)):
            a.bar("enamel", (s * 0.262, y0, 0.195), (s * 0.262, y1, 0.425), 0.016, 0.055, 0.004)
            for yy, zz in ((y0, 0.195), (y1, 0.425)):
                a.cyl("steel", 0.017, 0.030, (s * 0.262, yy, zz), R_, 16)
    for y in (-0.80, 0.80):
        a.bar("enamel", (-0.36, y, 0.185), (0.36, y, 0.185), 0.05, 0.06, 0.004)
        for s in (-1, 1):
            P.caster(a, (s * 0.345, y, 0.160), 0.073, 0.032, 25 * s + (90 if y > 0 else -30), brake=s < 0)
    a.rod("black", (0.10, -0.55, 0.205), (0.10, 0.12, 0.395), 0.027, 16)
    a.rod("chrome", (0.10, 0.02, 0.367), (0.10, 0.26, 0.435), 0.012, 12)
    a.box("enamel", (0.20, 0.30, 0.10), (-0.06, -0.48, 0.245), r=0.012)
    a.bar("steel", (-0.35, -0.50, 0.215), (-0.42, -0.50, 0.155), 0.030, 0.010, 0.003)
    a.box("rubber", (0.07, 0.10, 0.016), (-0.425, -0.50, 0.152), r=0.005)
    # Mattress, sheet, blanket, pillow.
    info = K.pad(a, "vinyl", [(-0.925, 0.478), (-0.45, 0.478), (0.10, 0.480), (0.24, 0.520), (0.52, 0.655), (0.850, 0.805)], 0.78, 0.125, 0.032, 0.006, 3, steps=34, piping="black", crown=0.010)
    n = len(info)
    K.cover(a, "linen", info, 0.78, 0.128, int(n * 0.18), n - 2, (0.09, 0.055), 4, 0.002, fold=0.006)
    K.cover(a, "blanket", info, 0.79, 0.142, int(n * 0.03), int(n * 0.42), (0.22, 0.13), 9, 0.005, fold=0.014, skew=0.10)
    a.add(geo.Soft((0.56, 0.34, 0.12), 0.045, (0.01, 0.01, 0.030), 0.030, 0.014, 5, 0.25, 0.005).mesh((16, 12, 5)), "linen", (0.02, 0.665, 0.915), (25, 0, 4))
    stain(a, (0.05, 0.10, 0.63), 0.34, 0.30, U, B, ("linen",), 3, depth=0.07)
    # Rails: near side dropped, far side up.
    side_rail(a, 0.452, -0.36, 0.40, 0.850, 0.50, 1)
    side_rail(a, -0.450, -0.36, 0.40, 0.435, 0.185, -1)
    for s in (-1, 1):
        for y in (-0.22, 0.26):
            a.box("enamel", (0.040, 0.05, 0.06), (s * 0.430, y, 0.455), r=0.006)
    # Hand control, chart.
    a.box("black", (0.028, 0.055, 0.125), (0.477, 0.02, 0.80), (0, 4, 0), r=0.008)
    for k in range(4):
        a.box("gray", (0.003, 0.016, 0.012), (0.4925, 0.006 + 0.028 * (k % 2), 0.83 - 0.028 * (k // 2)), (0, 4, 0), r=0.001, seg=1)
    hw.cable(a, "black", [(0.475, 0.02, 0.740), (0.465, 0.10, 0.62), (0.448, 0.24, 0.54), (0.40, 0.36, 0.40), (0.30, 0.30, 0.22)], 0.0045, 8, 8)
    a.add(geo.plate(geo.rrect(0.235, 0.315, 0.006), 0.004), "steel", (0.0, -0.9935, 0.735), geo.aim(F))
    a.sheet(210, 297, [["text", 105, 16, "PATIENT OBSERVATION", 10, "2a2a2a", "cond", "mm", 0.5], ["rows", 12, 34, 186, 17, 14, "8b8a80", 0.7], ["scrawl", 14, 46, 120, 8, 28, "2a3450", 5]], (0.0, -0.9960, 0.725), (0.200, 0.275), bg="c9c3ae")
    a.box("steel", (0.10, 0.006, 0.022), (0, -0.9975, 0.882), r=0.002)


@prop("gurney", views={"detail": dict(az=-38, el=22, fov=36, at=(0, 0.4, 0.7), dist=1.7)})
def gurney(a):
    """Emergency stretcher: folding X undercarriage, vinyl pad, buckled straps, head end raised."""
    gurney_parts(a)


def gurney_parts(a, z_wheel=0.080, straps=True):
    common(a)
    a.mat("frame", painted("a97a1c", wear=0.6, rust=0.4, rough=0.42, dirt=0.5))
    a.mat("strap", fabric("7a2a1f", weave=0.002, wear=0.5, dirt=0.5, stain=0.3, fuzz=0.3), 0.002)
    z = 0.645
    # Deck tube with rounded ends.
    loop = geo.fillet([(-0.275, -0.925, z), (0.275, -0.925, z), (0.275, 0.925, z), (-0.275, 0.925, z)], 0.10, 6, True)
    a.tube("frame", loop, 0.0165, 12, closed=True)
    for y in (-0.62, -0.20, 0.20, 0.55):
        a.bar("alu", (-0.265, y, z - 0.004), (0.265, y, z - 0.004), 0.034, 0.018, 0.003)
    a.slab("alu", -0.235, 0.235, -0.80, 0.19, z + 0.006, z + 0.010, 0.001)
    a.add(geo.plate(geo.rrect(0.47, 0.64, 0.03), 0.004), "alu", (0, 0.505, z + 0.072), geo.aim((0, -math.sin(0.20), math.cos(0.20)), B))
    for s in (-1, 1):
        a.bar("steel", (s * 0.20, 0.46, z - 0.005), (s * 0.20, 0.62, z + 0.086), 0.010, 0.020, 0.002)
    info = K.pad(a, "vinyl", [(-0.86, z + 0.012), (-0.30, z + 0.012), (0.15, z + 0.014), (0.30, z + 0.036), (0.60, z + 0.100), (0.845, z + 0.148)], 0.50, 0.072, 0.024, 0.004, 6, steps=30, piping="black", crown=0.006)
    K.cover(a, "linen", info, 0.50, 0.076, 3, int(len(info) * 0.80), (0.06, 0.035), 2, 0.002, fold=0.006, off=0.006)
    # Undercarriage.
    b = z_wheel + 0.105
    for s in (-1, 1):
        x = s * 0.235
        a.bar("frame", (x, -0.72, b + 0.015), (x, 0.60, z - 0.035), 0.020, 0.034, 0.004)
        a.bar("frame", (x * 0.89, 0.72, b + 0.015), (x * 0.89, -0.60, z - 0.035), 0.020, 0.034, 0.004)
        a.bolt("zinc", (x + s * 0.012, 0.0, (b + z) / 2 - 0.01), (s, 0, 0), 0.015)
        a.rod("zinc", (x * 0.8, 0.0, (b + z) / 2 - 0.01), (x, 0.0, (b + z) / 2 - 0.01), 0.010, 10)
        a.bar("alu", (s * 0.262, -0.66, z - 0.030), (s * 0.262, 0.66, z - 0.030), 0.016, 0.026, 0.002)
        # Fold-down side arm.
        a.tube("alu", geo.fillet([(s * 0.294, -0.16, z + 0.01), (s * 0.2985, -0.16, z - 0.15), (s * 0.2985, 0.26, z - 0.15), (s * 0.294, 0.26, z + 0.01)], 0.04, 5), 0.0095, 9)
    for y in (-0.72, 0.72):
        a.bar("frame", (-0.24, y, b + 0.015), (0.24, y, b + 0.015), 0.030, 0.034, 0.004)
        for s in (-1, 1):
            P.caster(a, (s * 0.215, y, b), 0.082, 0.030, 70 * s - (40 if y > 0 else 0), brake=(s > 0) == (y > 0))
    a.rod("chrome", (0.0, -0.62, b + 0.03), (0.0, -0.18, z - 0.03), 0.013, 12)
    a.rod("black", (0.0, -0.62, b + 0.03), (0.0, -0.38, (b + z) / 2 + 0.01), 0.021, 14)
    for y0 in (-0.928, 0.928):
        for s in (-1, 1):
            a.cyl("rubber", 0.0200, 0.11, (s * 0.12, y0, z), R_, 14, bevel=0.004)
    if straps:
        for y, off in ((-0.46, 0.0), (0.06, 0.02), (0.46, 0.0)):
            j = min(range(len(info)), key=lambda i: abs(info[i][0].y - y))
            p, nn = info[j]
            top = p + nn * 0.094
            pts = [V((-0.279, y, z)), V((-0.262, y, z + 0.055)), V((-0.21, y, top.z + 0.000)), V((-0.10, y + off, top.z + 0.008)), V((0.03, y + off, top.z + 0.010)), V((0.14, y + off, top.z + 0.008)), V((0.21, y, top.z)), V((0.262, y, z + 0.055)), V((0.279, y, z))]
            P.strap(a, "strap", pts, 0.048, 0.0024, up=U)
            with a.frame((0.03, y + off, top.z + 0.013), (0, 0, 0)):
                a.add(geo.plate(geo.rrect(0.062, 0.058, 0.006), 0.005, [geo.rrect(0.012, 0.046, 0.002, at=(0.017, 0))], 0.001), "chrome", (0, 0, 0.002))
                a.box("red", (0.018, 0.030, 0.006), (-0.012, 0, 0.006), r=0.002)
    for s in (-1, 1):
        a.text("HX-MED 09", (s * 0.2702, 0.40, z - 0.030), 0.016, "2a2826", "cond", (s, 0, 0), mats=("alu",), wear=0.3)
    stain(a, (0.03, -0.12, z + 0.095), 0.30, 0.36, U, B, ("linen", "vinyl"), 5, depth=0.04)


@prop("gurney_tipped", views={"detail": dict(az=-60, el=20, fov=38, at=(0, 0, 0.3), dist=2.2), "front": dict(az=-50, el=14)}, floor=True)
def gurney_tipped(a):
    """The same stretcher on its side, undercarriage folded, mattress sliding out."""
    # The recorded box is 0.31 x 1.96 x 0.62: a folded stretcher resting on one deck rail.
    common(a)
    a.mat("frame", painted("a97a1c", wear=0.6, rust=0.4, rough=0.42, dirt=0.5))
    a.mat("strap", fabric("7a2a1f", weave=0.002, wear=0.5, dirt=0.5, stain=0.3, fuzz=0.3), 0.002)
    with a.frame((0.030, 0, 0.308), (0, -90, 0)):   # deck normal +z turns to -x; deck +x stands up
        loop = geo.fillet([(-0.287, -0.925, 0), (0.287, -0.925, 0), (0.287, 0.925, 0), (-0.287, 0.925, 0)], 0.10, 6, True)
        a.tube("frame", loop, 0.0165, 12, closed=True)
        for y in (-0.62, -0.20, 0.20, 0.55):
            a.bar("alu", (-0.275, y, -0.004), (0.275, y, -0.004), 0.034, 0.018, 0.003)
        a.slab("alu", -0.245, 0.245, -0.80, 0.80, 0.006, 0.010, 0.001)
        for s in (-1, 1):
            x = s * 0.235
            a.bar("frame", (x, -0.70, -0.028), (x, 0.60, -0.020), 0.020, 0.030, 0.004)
            a.bar("frame", (x * 0.88, 0.70, -0.028), (x * 0.88, -0.60, -0.020), 0.020, 0.030, 0.004)
            a.bar("alu", (s * 0.262, -0.66, -0.030), (s * 0.262, 0.66, -0.030), 0.016, 0.026, 0.002)
        for y in (-0.70, 0.70):
            a.bar("frame", (-0.24, y, -0.030), (0.24, y, -0.030), 0.030, 0.026, 0.004)
        # Straps hanging free.
        for x, y in ((0.26, -0.40), (0.26, 0.30)):
            P.strap(a, "strap", [(x + 0.030, y, 0.0), (x + 0.044, y, 0.022), (x + 0.02, y + 0.01, 0.058), (x - 0.16, y + 0.03, 0.075), (x - 0.34, y - 0.02, 0.070)], 0.046, 0.0024, up=(0.3, 0, 1))
    # Wheels, folded flat against the frame.
    for y in (-0.70, 0.70):
        for z, t in ((0.125, 20), (0.490, -35)):
            P.tyre(a, (0.054, y + (0.10 if y < 0 else -0.10), z), R_, 0.075, 0.028, 0.66, hub="gray", style="slick", n=26, nuts=0, dish=0.3)
            a.bar("zinc", (0.037, y, z), (0.037, y + (0.10 if y < 0 else -0.10), z), 0.004, 0.05, 0.001)
    # Pad slumped off the deck, folding on to the floor, and a sheet trailing.
    ob = geo.Soft((0.070, 1.62, 0.46), 0.024, (0.006, 0, 0), lump=0.008, seed=4).mesh((4, 34, 12))
    for v in ob.data.vertices:
        z, y = v.co.z + 0.23, v.co.y
        lean = 0.085 * max(0, 1 - z / 0.46) ** 1.6 + 0.018 * math.sin(y * 3.1)
        v.co.x -= lean
        v.co.z = z - 0.23
    a.add(geo.smooth(ob, 70), "vinyl", (-0.030, -0.04, 0.236), (0, 0, 0))
    g = []
    for i in range(27):
        y = -0.72 + 0.95 * i / 26
        row = []
        for k in range(17):
            u = k / 16
            w1 = 0.012 * math.sin(y * 24 + 3 * noise.noise(V((y * 3, 1, u * 2))))
            if u < 0.62:
                q = u / 0.62
                row.append((-0.078 - 0.040 * q ** 2 - 0.028 * q + w1 * (0.4 + q), y + 0.02 * math.sin(q * 4), 0.485 * (1 - q) + 0.022 * q + 0.010 * noise.noise(V((y * 8, u * 5, 2)))))
            else:
                q = (u - 0.62) / 0.38
                row.append((-0.146 - 0.085 * q + 0.4 * w1, y + 0.05 * q * noise.noise(V((y * 5, 2, 7))), 0.020 - 0.012 * q + 0.014 * abs(noise.noise(V((y * 10, q * 4, 5))))))
        g.append(row)
    ob = geo.grid_skin(g, False)
    if sum(p.normal.x for p in ob.data.polygons) > 0:
        ob.data.flip_normals()
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.0025, "offset": 1}))
    a.add(geo.smooth(ob, 70), "linen")
    stain(a, (-0.13, -0.30, 0.22), 0.36, 0.30, L_, U, ("linen",), 8, depth=0.09)


@prop("surgical_table", views={"detail": dict(az=-38, el=22, fov=36, at=(0, 0.1, 0.75), dist=1.9)})
def surgical_table(a):
    """Operating table: stepped column on a cast base, four-section vinyl top, arm board, side rails."""
    common(a, vinyl="1f2a30")
    a.mat("base", painted("8f9189", wear=0.5, rust=0.4, rough=0.35, dirt=0.5))
    # T base.
    K.tub(a, "base", [(0.600, 1.080, 0.10, 0.020), (0.612, 1.092, 0.105, 0.028), (0.612, 1.092, 0.105, 0.075), (0.560, 1.040, 0.10, 0.098), (0.40, 0.62, 0.09, 0.112), (0.335, 0.335, 0.06, 0.135)], n=6)
    for s in (-1, 1):
        for y in (-0.44, 0.44):
            P.foot(a, (s * 0.22, y, 0.0), 0.030, 0.026)
    for k, (w, z0, z1) in enumerate(((0.290, 0.13, 0.33), (0.262, 0.33, 0.50), (0.236, 0.50, 0.665))):
        K.tub(a, "stainless", [(w, w, 0.03, z0), (w, w, 0.03, z1 - 0.004), (w - 0.008, w - 0.008, 0.028, z1)], n=4, grain="z")
    a.slab("base", -0.20, 0.20, -0.26, 0.26, 0.660, 0.720, 0.012, 3)
    # Top sections.
    secs = ((-0.895, -0.46), (-0.450, 0.085), (0.095, 0.615), (0.640, 0.895))
    for k, (y0, y1) in enumerate(secs):
        w = 0.52 if k < 3 else 0.30
        a.slab("stainless", -w / 2, w / 2, y0, y1, 0.735, 0.765, 0.006, 2)
        a.add(geo.Soft((w - 0.01, y1 - y0 - 0.006, 0.075), 0.022, (0.002, 0.0, 0.006), lump=0.003, seed=k + 2, gather=0.0008).mesh((12, 12, 4)), "vinyl", (0, (y0 + y1) / 2, 0.802))
        for s in (-1, 1):
            if k < 3:
                a.slab("stainless", s * (w / 2 + 0.034) - 0.005, s * (w / 2 + 0.034) + 0.005, y0 + 0.03, y1 - 0.03, 0.735, 0.765, 0.002)
                for y in (y0 + 0.09, y1 - 0.09):
                    a.cyl("stainless", 0.009, 0.034, (s * (w / 2 + 0.015), y, 0.750), R_, 12)
    for y in (-0.455, 0.090):
        for s in (-1, 1):
            a.cyl("steel", 0.020, 0.030, (s * 0.215, y, 0.742), R_, 16)
    for s in (-1, 1):
        a.rod("chrome", (s * 0.10, 0.58, 0.748), (s * 0.10, 0.72, 0.748), 0.009, 10)
    P.knob(a, "black", (0.265, -0.20, 0.690), 0.024, 0.042, R_)
    a.cyl("steel", 0.010, 0.07, (0.228, -0.20, 0.690), R_, 12)
    # Head rest and anaesthetic screen; arm board swung back beside the top.
    a.tube("chrome", geo.fillet([(-0.303, 0.50, 0.700), (-0.303, 0.50, 0.893), (-0.150, 0.62, 0.893)], 0.05, 5), 0.0065, 9)
    a.box("steel", (0.028, 0.045, 0.050), (-0.296, 0.50, 0.750), r=0.005)
    a.box("steel", (0.028, 0.045, 0.050), (0.296, -0.06, 0.750), r=0.005)
    # Pedals and hose at the foot of the column.
    for s in (-1, 1):
        a.bar("steel", (s * 0.07, -0.16, 0.16), (s * 0.07, -0.30, 0.140), 0.022, 0.010, 0.003)
        a.box("rubber", (0.085, 0.075, 0.018), (s * 0.07, -0.325, 0.140), (8, 0, 0), r=0.006)
    a.warn("PINCH POINT", ["KEEP HANDS CLEAR", "OF COLUMN"], (0, -0.1325, 0.42), 0.09)
    a.tag("HALCYON SURGICAL", [["MODEL", "OT-4"], ["LOAD", "225 KG"], ["S/N", "HX 0417"]], (0, -0.1470, 0.22), 0.085)
    # Folded drape left over the knees.
    rows = []
    for i in range(22):
        y = -0.40 + 0.46 * i / 21
        row = []
        for k in range(25):
            u = -1 + 2 * k / 24
            x = u * 0.345
            if abs(x) < 0.262:
                z = 0.846 + 0.008 * noise.noise(V((x * 12, y * 12, 2))) + 0.004
                xx = x
            else:
                d = abs(x) - 0.262
                z = 0.846 - d * 1.9
                xx = math.copysign(0.262 + 0.020 + 0.010 * math.sin(y * 30 + u) * d * 10, x)
            row.append((xx, y + 0.05 * u * 0.3, z))
        rows.append(row)
    ob = geo.grid_skin(rows, False)
    if sum(p.normal.z for p in ob.data.polygons) < 0:
        ob.data.flip_normals()
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.0025, "offset": 1}))
    a.mat("drape", fabric("3d5f6b", weave=0.0016, wear=0.3, dirt=0.5, stain=0.6, fuzz=0.3), 0.003)
    a.add(geo.smooth(ob, 70), "drape")
    stain(a, (0.04, -0.14, 0.853), 0.28, 0.30, U, B, ("drape", "vinyl"), 2, depth=0.05)
    a.add(geo.Soft((0.22, 0.090, 0.060), 0.026, (0.0, 0.004, 0.008), lump=0.004, seed=9).mesh((9, 6, 4)), "vinyl", (0, 0.952, 0.800))
    a.rod("chrome", (-0.07, 0.86, 0.750), (-0.07, 0.95, 0.772), 0.007, 8)
    a.rod("chrome", (0.07, 0.86, 0.750), (0.07, 0.95, 0.772), 0.007, 8)


# ---------------------------------------------------------------- stands and carts

@prop("iv_stand", limit=1024, density=700, views={"detail": dict(az=-30, el=6, fov=32, at=(0, 0, 1.65), dist=1.3)})
def iv_stand(a):
    """Drip stand on a five-star base: telescoping pole, four hooks, saline bag and line, clamp pump."""
    a.mat("shell", plastic("b7b4a5", 0.42, wear=0.4, dirt=0.45, texture=0.4))
    a.glass("saline", (0.70, 0.76, 0.76), 0.42, 0.10)
    for k in range(5):
        t = 2 * math.pi * k / 5 + math.pi / 2
        c, s = math.cos(t), math.sin(t)
        a.add(geo.sweep([(c * 0.02, s * 0.02, 0.118), (c * 0.14, s * 0.14, 0.108), (c * 0.272, s * 0.272, 0.088)], geo.rrect(0.034, 0.022, 0.007, 3), up=U, scale=[1.0, 0.9, 0.72]), "alu")
        P.caster(a, (c * 0.262, s * 0.262, 0.081), 0.027, 0.018, math.degrees(t) + (35 if k % 2 else -50), plate=False)
    a.lathe("alu", [(0, 0.095), (0.034, 0.095), (0.040, 0.102), (0.040, 0.126), (0.026, 0.140), (0.021, 0.185), (0, 0.185)], (0, 0, 0), n=26)
    a.rod("chrome", (0, 0, 0.15), (0, 0, 1.12), 0.0125, 16)
    a.rod("chrome", (0, 0, 1.10), (0, 0, 1.860), 0.0085, 14)
    a.lathe("black", [(0.0125, 0), (0.021, 0), (0.023, 0.006), (0.021, 0.055), (0.0135, 0.062)], (0, 0, 1.075), n=20)
    P.knob(a, "black", (0.016, 0, 1.105), 0.015, 0.028, R_)
    a.lathe("chrome", [(0, 0), (0.014, 0), (0.014, 0.022), (0, 0.026)], (0, 0, 1.845), n=16)
    for k in range(4):
        t = math.pi / 2 * k
        c, s = math.cos(t), math.sin(t)
        a.tube("chrome", geo.spline([(c * 0.008, s * 0.008, 1.858), (c * 0.045, s * 0.045, 1.874), (c * 0.082, s * 0.082, 1.858), (c * 0.092, s * 0.092, 1.872), (c * 0.094, s * 0.094, 1.892)], 5), 0.0035, 8)
    # Saline bag and giving set.
    bag = geo.Soft((0.115, 0.034, 0.185), 0.015, (0.0, 0.010, 0.0), lump=0.004, seed=3, pinch=0.1).mesh((10, 5, 10))
    a.add(bag, "saline", (0.082, 0.0, 1.730), (0, 2, 0))
    a.add(geo.plate(geo.rrect(0.112, 0.022, 0.006), 0.003, [geo.circle(0.006, 12)], 0.0005), "white", (0.084, 0, 1.834), geo.aim(F))
    a.sheet(80, 110, [["box", 0, 0, 80, 110, "c9c8bd"], ["text", 40, 16, "0.9%", 16, "26426a", "slab", "mm", 0], ["text", 40, 34, "SODIUM CHLORIDE", 7, "26426a", "cond", "mm", 0.3], ["rows", 10, 50, 60, 4, 8, "7e8a98", 0.6], ["text", 40, 94, "1000 ML", 9, "a3302a", "cond", "mm", 0.2]], (0.082, -0.0285, 1.735), (0.062, 0.085), part=True)
    for x in (0.060, 0.100):
        a.cyl("white", 0.0055, 0.030, (x, 0, 1.626), n=12)
    a.cyl("clear", 0.010, 0.060, (0.060, 0, 1.580), n=14)
    a.cyl("white", 0.0105, 0.008, (0.060, 0, 1.612), n=14)
    a.cyl("white", 0.008, 0.012, (0.060, 0, 1.546), n=12)
    hw.cable(a, "white", [(0.060, 0, 1.545), (0.062, -0.01, 1.48), (0.055, -0.05, 1.40), (0.030, -0.065, 1.36)], 0.0024, 6, 7)
    # Infusion pump clamped to the pole.
    a.add(geo.rounded_box((0.110, 0.085, 0.190), 0.012, 3), "shell", (0, -0.068, 1.290))
    a.box("black", (0.050, 0.046, 0.050), (0, -0.010, 1.300), r=0.006)
    P.knob(a, "black", (0.026, -0.004, 1.300), 0.014, 0.026, R_)
    a.sheet(70, 34, [["box", 0, 0, 70, 34, "111a17"], ["text", 6, 12, "RATE  125", 9, "4f7a56", "mono", "lm", 0], ["text", 6, 25, "VOL  0.0", 9, "4f7a56", "mono", "lm", 0]], (0, -0.1112, 1.338), (0.078, 0.038))
    for k in range(9):
        a.box("gray" if k < 8 else "red", (0.018, 0.003, 0.012), (-0.026 + 0.026 * (k % 3), -0.1115, 1.295 - 0.019 * (k // 3)), r=0.001, seg=1)
    hw.cable(a, "white", [(0.030, -0.065, 1.195), (0.050, -0.08, 1.05), (0.045, -0.05, 0.86), (0.012, -0.030, 0.74), (-0.012, -0.018, 0.80), (0.010, -0.020, 0.92)], 0.0024, 6, 8)
    hw.cable(a, "black", [(-0.02, -0.04, 1.196), (-0.035, 0.0, 1.10), (-0.018, 0.016, 0.95), (0.014, 0.018, 0.80), (0.018, -0.012, 0.66), (-0.016, -0.016, 0.50), (-0.02, 0.012, 0.36)], 0.0034, 7, 8)


def med_bottle(a, at, r=0.018, h=0.07, m="bottle", cap="white", label="c9c3b0", node="Body"):
    a.lathe(m, [(0, 0), (r, 0), (r, h * 0.70), (r * 0.62, h * 0.80), (r * 0.62, h * 0.86), (0, h * 0.86)], at, n=14, node=node, texel=0.7)
    a.lathe(cap, [(0, h * 0.80), (r * 0.72, h * 0.80), (r * 0.72, h), (0, h)], at, n=14, node=node, texel=0.7)
    if label:
        a.lathe("paper", [(r * 1.02, h * 0.12), (r * 1.02, h * 0.60)], at, n=14, node=node, texel=0.7)


@prop("medical_cart", limit=1024, density=620, views={"open": dict(az=-30, el=28), "detail": dict(az=-30, el=24, fov=36, at=(0, -0.1, 0.95), dist=1.5)})
def medical_cart(a):
    """Crash cart: five coloured drawers, push handle, moulded top with rim, sharps bin, oxygen bottle."""
    common(a, enamel="b4b3a8")
    a.mat("redp", painted("8c241b", wear=0.5, rust=0.4, rough=0.4, dirt=0.45))
    a.mat("trim", plastic("5f6b70", 0.48, wear=0.4, dirt=0.4))
    x0, x1, yf, yb = -0.320, 0.320, -0.215, 0.235
    P.carcass(a, "enamel", x0, x1, yf, yb, 0.145, 0.920, inner="enamel")
    K.tub(a, "trim", [(0.690, 0.520, 0.04, 0.110), (0.700, 0.530, 0.045, 0.118), (0.700, 0.530, 0.045, 0.140), (0.680, 0.510, 0.04, 0.148)], at=(0, 0.01, 0))
    for s in (-1, 1):
        for y in (-0.19, 0.21):
            P.caster(a, (s * 0.275, y, 0.112), 0.050, 0.026, 30 * s + 60 * (y > 0), brake=y < 0)
        a.slab("trim", s * 0.339 - 0.010, s * 0.339 + 0.010, -0.19, 0.21, 0.30, 0.345, 0.006, 2)
    # Top tray with raised lip.
    K.tub(a, "trim", [(0.660, 0.470, 0.03, 0.920), (0.700, 0.510, 0.04, 0.926), (0.708, 0.518, 0.042, 0.960), (0.700, 0.510, 0.040, 0.966), (0.684, 0.494, 0.036, 0.960), (0.672, 0.482, 0.034, 0.938), (0.60, 0.42, 0.03, 0.936)], at=(0, 0.01, 0), n=5)
    rows = ((0.790, 0.915, "redp"), (0.660, 0.785, "redp"), (0.500, 0.655, "enamel"), (0.335, 0.495, "enamel"), (0.155, 0.330, "enamel"))
    names = ("AIRWAY", "CARDIAC DRUGS", "IV ACCESS", "CIRCULATION", "LINEN")
    for k, (z0, z1, m) in enumerate(rows):
        n = f"Drawer{k}"
        P.drawer(a, n, m, x0 + 0.008, x1 - 0.008, z0, z1, yf - 0.018, 0.40, 0.018, gap=0.004, inner="zinc")
        P.strap_pull(a, "stainless", (0, yf - 0.018, z1 - 0.034), 0.22, 0.016, 0.022, node=n)
        a.text(names[k], (-0.215, yf - 0.019, z1 - 0.030), 0.014, "e0dac8" if m == "redp" else "2c2d2c", "cond", mats=(m,), wear=0.28)
        P.lock(a, (0.275, yf - 0.018, z1 - 0.032), 0.007, node=n)
        zb = z0 + (z1 - z0) * 0.08 + 0.003
        if k in (0, 1, 3):
            for i in range(7):
                med_bottle(a, (-0.25 + 0.083 * i, yf + 0.045 + 0.05 * (i % 2), zb), 0.015 + 0.004 * (i % 3), 0.060 + 0.012 * (i % 2), ("bottle", "white", "blue")[i % 3], ("white", "red", "black")[(i + k) % 3], node=n)
        if k == 3:
            for i in range(3):
                a.box("linen", (0.15, 0.09, 0.045), (-0.18 + 0.18 * i, yf + 0.14, zb + 0.0225), (0, 0, 4 * i), r=0.014, seg=3, node=n)
    a.sheet(60, 60, [["box", 22, 4, 16, 52, "d8d3c2"], ["box", 4, 22, 52, 16, "d8d3c2"]], (0.17, yf - 0.019, 0.722), (0.06, 0.06), part=False, mats=("redp",), wear=0.3)
    # Push handle behind, sharps bin, oxygen bottle strapped to the side.
    a.tube("stainless", geo.fillet([(-0.28, 0.235, 0.86), (-0.28, 0.335, 0.955), (0.28, 0.335, 0.955), (0.28, 0.235, 0.86)], 0.05, 5), 0.0125, 12)
    a.mat("sharps", plastic("a5861d", 0.42, wear=0.4, dirt=0.4))
    K.tub(a, "sharps", [(0.105, 0.085, 0.012, 0.945), (0.120, 0.098, 0.014, 1.055), (0.126, 0.104, 0.015, 1.060), (0.126, 0.104, 0.015, 1.068)], at=(0.245, 0.135, 0))
    K.tub(a, "red", [(0.122, 0.100, 0.014, 1.066), (0.122, 0.100, 0.014, 1.082), (0.09, 0.07, 0.012, 1.100), (0.07, 0.034, 0.012, 1.112)], at=(0.245, 0.135, 0))
    a.text("SHARPS", (0.245, 0.0785, 1.00), 0.018, "2a1f18", "slab", mats=("sharps",), wear=0.25, depth=0.02)
    a.add(geo.plate(geo.rrect(0.24, 0.32, 0.008), 0.004), "trim", (-0.16, 0.02, 0.9425), geo.aim(U, (0.15, 1, 0)))
    P.paper_stack(a, (-0.16, 0.015, 0.9447), 0.20, 0.28, 0.0, -8, 4, 2)
    for i, (x, y) in enumerate(((0.06, 0.12), (0.095, 0.155), (0.10, 0.10), (0.05, 0.17))):
        med_bottle(a, (x, y, 0.937), 0.016 + 0.003 * (i % 2), 0.065 + 0.01 * i, ("bottle", "clear", "white", "bottle")[i], ("white", "blue", "red", "white")[i])
    a.lathe("linen", [(0, 0), (0.034, 0), (0.036, 0.004), (0.036, 0.051), (0.034, 0.055), (0.012, 0.055), (0.012, 0.046), (0, 0.046)], (0.10, -0.08, 0.937), n=22)
    a.add(geo.sweep([(0.02, -0.13, 0.941), (0.10, -0.125, 0.9425), (0.16, -0.09, 0.942)], geo.rrect(0.055, 0.0025, 0.001), up=U), "linen")
    a.tube("stainless", geo.fillet([(0.322, -0.14, 0.60), (0.385, -0.14, 0.60), (0.385, 0.16, 0.60), (0.322, 0.16, 0.60)], 0.03, 4), 0.0045, 8)
    a.tube("stainless", geo.fillet([(0.322, -0.14, 0.50), (0.385, -0.14, 0.50), (0.385, 0.16, 0.50), (0.322, 0.16, 0.50)], 0.03, 4), 0.0045, 8)
    a.slab("stainless", 0.324, 0.386, -0.14, 0.16, 0.452, 0.455, 0.0008)
    for k, (y, m) in enumerate(((-0.09, "white"), (-0.01, "bottle"), (0.07, "blue"))):
        P.bottle(a, m, (0.352, y, 0.455), 0.026, 0.17, 0.4, "white", label="c9c3b0")
    a.tube("stainless", geo.fillet([(-0.322, -0.14, 0.62), (-0.384, -0.14, 0.62), (-0.384, 0.16, 0.62), (-0.322, 0.16, 0.62)], 0.03, 4), 0.0045, 8)
    for k in range(6):
        hw.cable(a, "black", [(-0.384, -0.08 + 0.03 * k, 0.628), (-0.376, -0.08 + 0.03 * k, 0.57 - 0.03 * (k % 2)), (-0.358, -0.07 + 0.03 * k, 0.42 - 0.04 * (k % 3)), (-0.344, -0.08 + 0.03 * k, 0.56)], 0.0032, 6, 5)


@prop("instrument_tray", limit=1024, density=800, views={"detail": dict(az=-30, el=36, fov=32, at=(0, 0, 1.0), dist=1.15)})
def instrument_tray(a):
    """Mayo stand: offset column, rimmed steel tray, cloth and laid-out instruments."""
    a.mat("cloth", fabric("3f626d", weave=0.0016, wear=0.3, dirt=0.5, stain=0.7, fuzz=0.3), 0.003)
    # U foot, column at the rear (+y), tray reaching forward.
    z = 0.052
    foot = geo.fillet([(-0.255, -0.305, z), (-0.255, 0.285, z), (0.255, 0.285, z), (0.255, -0.305, z)], 0.06, 5)
    a.add(geo.sweep(foot, geo.rrect(0.030, 0.024, 0.006, 3), up=U), "stainless")
    for x, y, t in ((-0.255, -0.300, 20), (0.255, -0.300, 200), (-0.235, 0.270, 130), (0.235, 0.270, -40)):
        P.caster(a, (x, y, z - 0.006), 0.022, 0.016, t, plate=False)
    a.rod("stainless", (0, 0.285, z), (0, 0.285, 0.72), 0.0165, 18)
    a.rod("chrome", (0, 0.285, 0.70), (0, 0.285, 0.955), 0.0115, 16)
    a.lathe("black", [(0.0165, 0), (0.026, 0), (0.026, 0.045), (0.013, 0.050)], (0, 0.285, 0.690), n=20)
    P.knob(a, "black", (0.024, 0.285, 0.712), 0.017, 0.030, R_)
    a.tube("chrome", geo.fillet([(0, 0.285, 0.93), (0, 0.285, 0.968), (0, 0.16, 0.968)], 0.02, 4), 0.0115, 14)
    loop = geo.fillet([(-0.270, -0.235, 0.968), (0.270, -0.235, 0.968), (0.270, 0.160, 0.968), (-0.270, 0.160, 0.968)], 0.05, 5, True)
    a.tube("chrome", loop, 0.0065, 10, closed=True)
    K.tub(a, "stainless", [(0.555, 0.395, 0.045, 0.9740), (0.575, 0.415, 0.052, 0.978), (0.590, 0.430, 0.056, 0.995), (0.622, 0.456, 0.066, 0.9985), (0.630, 0.464, 0.070, 0.9965), (0.628, 0.462, 0.070, 1.0000), (0.588, 0.428, 0.056, 0.9975), (0.572, 0.412, 0.050, 0.9800), (0.50, 0.34, 0.04, 0.9775)], at=(0, -0.037, 0), n=6)
    top = 0.9778
    rows = []
    for i in range(19):
        x = -0.225 + 0.45 * i / 18
        rows.append([(x + 0.006 * noise.noise(V((i * 0.3, k * 0.3, 1))), -0.205 + 0.335 * k / 14 + 0.008 * noise.noise(V((i * 0.4, k * 0.1, 4))), top + 0.0035 + 0.0035 * noise.noise(V((i * 0.5, k * 0.5, 2)))) for k in range(15)])
    ob = geo.grid_skin(rows, False)
    if sum(p.normal.z for p in ob.data.polygons) < 0:
        ob.data.flip_normals()
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.0018, "offset": 1}))
    a.add(geo.smooth(ob, 70), "cloth")
    t = top + 0.0095
    def scissors(x, y, rot, l=0.15, curve=0.0, blunt=False):
        with a.frame((x, y, t), (0, 0, rot)):
            for s in (-1, 1):
                a.add(geo.sweep([(s * 0.017, -l * 0.42, 0.001), (s * 0.006, -l * 0.15, 0.001), (0, 0, 0.001), (-s * 0.004 + curve * 0.5, l * 0.25, 0.001), (-s * 0.001 + curve, l * 0.5, 0.001)], geo.rrect(0.0075, 0.0028, 0.001), up=U, scale=[0.8, 0.8, 1.2, 1.0, 0.45 if not blunt else 0.8]), "chrome", (0, 0, s * 0.0013))
                a.tube("chrome", [(s * 0.019 + 0.0125 * math.cos(g), -l * 0.5 + 0.0165 * math.sin(g), 0.002) for g in [2 * math.pi * k / 14 for k in range(14)]], 0.0021, 6, closed=True)
            a.cyl("steel", 0.004, 0.007, (0, 0, 0.001), n=10, bevel=0.0008)
    scissors(-0.185, -0.05, 4, 0.17)
    scissors(-0.130, -0.04, -3, 0.15, 0.012)
    scissors(-0.075, -0.045, 2, 0.14, 0.0, True)
    for k in range(2):
        with a.frame((-0.022 + 0.034 * k, -0.04, t), (0, 0, 3 - 8 * k)):
            a.add(geo.sweep([(0, -0.075, 0), (0, 0.02, 0.0005), (0, 0.032, 0.001)], geo.rrect(0.008, 0.0035, 0.001), up=U), "chrome")
            a.add(geo.plate([(-0.003, 0.028), (0.0035, 0.028), (0.0045, 0.045), (0.002, 0.066), (-0.0005, 0.068), (-0.003, 0.055)], 0.0006), "stainless", (0, 0, 0.001))
    for s in (-1, 1):
        a.add(geo.sweep([(0.062, 0.045, t), (0.062 + s * 0.008, 0.0, t), (0.062 + s * 0.005, -0.055, t), (0.062 + s * 0.0005, -0.090, t)], geo.rrect(0.006, 0.0022, 0.0008), up=U, scale=[1, 1.5, 1.2, 0.4]), "chrome")
    # Kidney dish with gauze and a loaded syringe.
    ring = []
    for w, z0 in ((0.80, top + 0.004), (0.92, top + 0.008), (1.0, top + 0.036), (1.04, top + 0.038), (0.97, top + 0.034), (0.86, top + 0.009), (0.4, top + 0.008)):
        o = []
        for k in range(30):
            g = 2 * math.pi * k / 30
            x, y = 0.076 * w * math.cos(g), 0.044 * w * math.sin(g)
            o.append((0.165 + x, 0.065 + y + 0.030 * (1 - (x / 0.076) ** 2) - 0.012, z0))
        ring.append(o)
    a.add(geo.smooth(geo.grid_skin(ring, True, (True, True), orient=False), 45), "stainless")
    a.add(geo.Soft((0.07, 0.045, 0.020), 0.009, (0, 0, 0.004), lump=0.008, seed=2).mesh((8, 6, 3)), "white", (0.155, 0.080, top + 0.020), (0, 0, 20))
    with a.frame((0.160, -0.075, t + 0.004), (0, 0, -62)):
        a.lathe("clear", [(0, 0), (0.0075, 0), (0.0075, 0.070), (0.003, 0.074), (0.003, 0.080), (0, 0.080)], (0, -0.04, 0), B, 14)
        a.lathe("white", [(0, 0), (0.010, 0), (0.010, 0.0015), (0.0025, 0.002), (0.0025, 0.035), (0.0065, 0.036), (0.0065, 0.042), (0, 0.042)], (0, -0.066, 0), B, 14)
        a.rod("chrome", (0, 0.04, 0), (0, 0.075, 0), 0.0006, 5, texel=0.5)
        a.lathe("orange", [(0, 0), (0.0035, 0), (0.0035, 0.010), (0, 0.011)], (0, 0.038, 0), B, 10)
    for k in range(3):
        med_bottle(a, (0.225 - 0.034 * k, -0.170, top + 0.004), 0.011, 0.040, "clear", ("blue", "red", "gray")[k], "c9c3b0")
    stain(a, (-0.05, -0.02, top + 0.006), 0.22, 0.20, U, B, ("cloth",), 4, depth=0.012)


@prop("patient_monitor", limit=1024, density=700, views={"detail": dict(az=-25, el=10, fov=32, at=(0, -0.05, 1.15), dist=1.2), "back": dict(az=150, el=12)})
def patient_monitor(a):
    """Vital-signs monitor on a wheeled stand: dead trace screen, jog dial, lead bundle, wire basket."""
    a.mat("shell", plastic("aaa794", 0.42, wear=0.45, dirt=0.45, texture=0.5))
    a.mat("dark", plastic("3b4144", 0.5, wear=0.4, dirt=0.4))
    for k in range(5):
        t = 2 * math.pi * k / 5 - math.pi / 2
        c, s = math.cos(t), math.sin(t)
        a.add(geo.sweep([(c * 0.02, s * 0.02, 0.122), (c * 0.14, s * 0.14, 0.112), (c * 0.270, s * 0.270, 0.092)], geo.rrect(0.046, 0.028, 0.010, 3), up=U, scale=[1.05, 0.9, 0.7]), "dark")
        P.caster(a, (c * 0.258, s * 0.258, 0.083), 0.030, 0.020, math.degrees(t) + (40 if k % 2 else -25), plate=False)
    a.lathe("dark", [(0, 0.095), (0.048, 0.095), (0.056, 0.104), (0.056, 0.130), (0.036, 0.145), (0.028, 0.190), (0, 0.190)], (0, 0, 0), n=28)
    a.rod("alu", (0, 0, 0.16), (0, 0, 0.965), 0.0190, 20)
    # Basket.
    for zz, g in ((0.640, 0.0), (0.700, 0.008), (0.760, 0.016)):
        a.tube("chrome", geo.fillet([(-0.130 - g, -0.190 - g, zz), (0.130 + g, -0.190 - g, zz), (0.130 + g, -0.030, zz), (-0.130 - g, -0.030, zz)], 0.02, 3, True), 0.0030 if zz < 0.75 else 0.0042, 7, closed=True)
    for k in range(9):
        x = -0.12 + 0.03 * k
        a.tube("chrome", geo.fillet([(x * 1.10, -0.2045, 0.760), (x, -0.189, 0.640), (x, -0.030, 0.640), (x * 1.1, -0.030, 0.760)], 0.008, 2), 0.0020, 6)
    for zz in (0.66, 0.75):
        a.lathe("dark", [(0.019, 0), (0.030, 0), (0.030, 0.022), (0.019, 0.022)], (0, 0, zz), n=20)
        a.box("dark", (0.03, 0.02, 0.018), (0, -0.026, zz + 0.011), r=0.003)
    a.add(geo.Soft((0.16, 0.10, 0.075), 0.025, (0, 0, 0.01), lump=0.02, seed=4, gather=0.008).mesh((10, 8, 5)), "dark", (0.01, -0.11, 0.684))
    P.carton(a, (0.10, 0.06, 0.05), (-0.06, -0.10, 0.722), 14, tape=False)
    # Tilting yoke and head.
    a.add(geo.rounded_box((0.12, 0.10, 0.030), 0.008, 3), "dark", (0, 0, 0.965))
    with a.frame((0, -0.010, 1.170), (-7, 0, 0)):
        K.tub(a, "shell", [(0.395, 0.315, 0.030, -0.085), (0.425, 0.350, 0.034, -0.070), (0.440, 0.360, 0.036, 0.040), (0.440, 0.360, 0.036, 0.072), (0.428, 0.348, 0.032, 0.080), (0.405, 0.325, 0.024, 0.080), (0.398, 0.318, 0.022, 0.066), (0.30, 0.22, 0.02, 0.065)], rot=geo.aim(F), n=5)
        a.add(geo.plate(geo.rrect(0.396, 0.316, 0.02), 0.004), "dark", (0, -0.0675, 0), geo.aim(F))
        a.add(geo.plate(geo.rrect(0.272, 0.212, 0.008), 0.005, [geo.rrect(0.250, 0.190, 0.004)], 0.0015), "dark", (-0.052, -0.072, 0.040), geo.aim(F))
        ops = [["box", 0, 0, 250, 190, "0c1311"]]
        for k, (c, y, amp) in enumerate((("2f5a3a", 34, 20), ("6b5a24", 78, 9), ("27475f", 118, 12))):
            ops.append(["line", [[8, y], [160, y]], c, 1.3])
            ops.append(["text", 240, y, "--", 20, c, "mono", "rm", 0])
            ops.append(["text", 172, y - 13, ("ECG", "SpO2", "RESP")[k], 6.5, c, "sans", "lm", 0])
        ops += [["text", 125, 160, "LEADS OFF", 15, "7a2a20", "slab", "mm", 1.0], ["line", [[166, 10], [166, 140]], "1e2b27", 0.7]]
        a.sheet(250, 190, ops, (-0.052, -0.0700, 0.040), (0.250, 0.190), rough=0.12)
        for k in range(6):
            a.box(("gray", "gray", "yellow", "gray", "gray", "red")[k], (0.030, 0.006, 0.016), (-0.165 + 0.040 * k, -0.0715, -0.098), r=0.002)
        P.dial_knob(a, "gray", (0.145, -0.0695, -0.030), 0.026, 0.018, turn=40)
        for k, m in enumerate(("led_green", "led_amber", "led_red")):
            a.cyl("gray", 0.0045, 0.003, (0.120 + 0.025 * k, -0.0705, 0.115), F, 10, bevel=0.0005)
        for k in range(3):
            a.box("dark", (0.060, 0.004, 0.014), (0.145, -0.0705, 0.075 - 0.024 * k), r=0.002)
        a.text("VITALINK 6", (-0.125, -0.0698, 0.150), 0.010, "b9b6a6", "cond", mats=("dark",), wear=0.2)
        # Carry handle, connector block.
        a.tube("dark", geo.fillet([(-0.12, 0.0, 0.176), (-0.115, 0.0, 0.196), (0.115, 0.0, 0.196), (0.12, 0.0, 0.176)], 0.014, 4), 0.0085, 10)
        a.slab("dark", -0.228, -0.216, -0.035, 0.050, -0.10, 0.09, 0.004)
        for k in range(4):
            a.lathe(("green", "blue", "gray", "white")[k], [(0, 0), (0.0105, 0), (0.0105, 0.012), (0.0065, 0.014), (0.0055, 0.034), (0, 0.034)], (-0.228, 0.005, 0.065 - 0.045 * k), L_, 14)
        P.vents(a, "shell", (0, 0.0855, 0.02), 0.26, 6, 0.016, 0.005, B)
    for k, m in enumerate(("green", "black", "gray")):
        z = 1.232 - 0.045 * k
        hw.cable(a, m, [(-0.262, 0.0, z), (-0.288, -0.02, z - 0.03), (-0.280, -0.06, z - 0.16), (-0.225, -0.14, 0.86 - 0.03 * k), (-0.150, -0.18, 0.80), (-0.10, -0.13, 0.735)], 0.0036, 7, 7)
    hw.cable(a, "black", [(0.06, 0.07, 1.10), (0.07, 0.10, 1.00), (0.03, 0.05, 0.85), (-0.022, 0.018, 0.62), (0.018, 0.024, 0.42), (0.03, 0.03, 0.22), (0.10, 0.10, 0.14), (0.14, 0.17, 0.11)], 0.0042, 7, 7)


@prop("oxygen_rack", views={"detail": dict(az=-30, el=14, fov=34, at=(-0.3, -0.1, 1.2), dist=1.5)})
def oxygen_rack(a):
    """Cylinder store: five tall oxygen bottles chained in a steel rack, regulators, one empty bay."""
    a.mat("rackp", painted("4d5254", wear=0.6, rust=0.55, rough=0.5, dirt=0.55, splash=0.08))
    a.mat("green", painted("2c5340", wear=0.6, rust=0.45, rough=0.42, dirt=0.5, splash=0.06))
    a.mat("white", painted("b5b4a8", wear=0.5, rust=0.4, rough=0.42, dirt=0.5))
    x0, x1, y0, y1 = -0.600, 0.600, -0.165, 0.172
    for x in (x0 + 0.018, x1 - 0.018):
        for y in (y0 + 0.018, y1 - 0.018):
            a.slab("rackp", x - 0.018, x + 0.018, y - 0.018, y + 0.018, 0.0, 1.06 if y > 0 else 0.90, 0.003)
        a.bar("rackp", (x, y0 + 0.02, 0.885), (x, y1 - 0.02, 1.045), 0.030, 0.030, 0.003)
        a.bar("rackp", (x, y0 + 0.02, 0.085), (x, y1 - 0.02, 0.085), 0.030, 0.030, 0.003)
    a.slab("rackp", x0, x1, y0, y1, 0.060, 0.072, 0.002)
    a.slab("rackp", x0, x1, y0, y0 + 0.004, 0.055, 0.125, 0.0015)
    for z in (0.46, 1.03):
        a.bar("rackp", (x0 + 0.03, y1 - 0.018, z), (x1 - 0.03, y1 - 0.018, z), 0.030, 0.040, 0.003)
    n, pitch, r = 5, 0.228, 0.100
    xs = [-0.456 + pitch * k for k in range(n)]
    for z in (0.40, 0.84):
        for k in range(n + 1):
            x = -0.570 + pitch * k
            a.slab("rackp", x - 0.003, x + 0.003, y0 + 0.02, y1 - 0.03, z - 0.018, z + 0.018, 0.001)
        a.bar("rackp", (x0 + 0.03, y0 + 0.018, z - 0.03), (x1 - 0.03, y0 + 0.018, z - 0.03), 0.012, 0.035, 0.002) if z < 0.6 else None
    for k, x in enumerate(xs):
        if k == 3:
            continue
        h = 1.13
        prof = [(0, 0), (r - 0.012, 0), (r - 0.003, 0.006), (r, 0.020), (r, h - 0.17), (r * 0.97, h - 0.125), (r * 0.80, h - 0.065), (r * 0.52, h - 0.025), (r * 0.34, h - 0.010), (r * 0.32, h), (0, h)]
        a.lathe("green" if k != 4 else "white", prof, (x, 0.005, 0.074), n=34, angle=50)
        zt = 0.074 + h
        a.lathe("iron", [(r * 0.32, -0.004), (r * 0.42, -0.004), (r * 0.42, 0.018), (r * 0.30, 0.020)], (x, 0.005, zt), n=22)
        if k in (1, 4):
            # Guard cap.
            a.lathe("rackp", [(0.044, 0.012), (0.046, 0.016), (0.046, 0.115), (0.040, 0.135), (0.022, 0.145), (0, 0.146)], (x, 0.005, zt), n=26, angle=40)
            for s in (-1, 1):
                a.add(geo.plate(geo.rrect(0.022, 0.045, 0.011), 0.002), "void", (x, 0.005 + s * 0.0465, zt + 0.06), geo.aim((0, s, 0)))
            continue
        a.lathe("brass", [(0, 0), (0.017, 0), (0.017, 0.024), (0.012, 0.028), (0.012, 0.070), (0.016, 0.074), (0.016, 0.092), (0.007, 0.098), (0, 0.098)], (x, 0.005, zt + 0.018), n=18)
        P.handwheel(a, "black", (x, 0.005, zt + 0.112), U, 0.030, 0.022, 5)
        a.lathe("brass", [(0, 0), (0.011, 0), (0.011, 0.030), (0.016, 0.031), (0.016, 0.050), (0, 0.050)], (x, -0.004, zt + 0.062), F, 14)
        if k == 0:
            a.lathe("brass", [(0, 0), (0.026, 0), (0.030, 0.006), (0.030, 0.030), (0.022, 0.044), (0.012, 0.052), (0.012, 0.072), (0, 0.072)], (x, -0.052, zt + 0.062), F, 22)
            K.dial(a, (x - 0.045, -0.085, zt + 0.100), 0.025, 0, 200, "bar", 0.08, 0.8)
            K.dial(a, (x + 0.045, -0.085, zt + 0.100), 0.025, 0, 16, "bar", 0.0)
            for s in (-1, 1):
                a.rod("brass", (x, -0.072, zt + 0.062), (x + s * 0.045, -0.076, zt + 0.092), 0.0055, 10)
            hw.cable(a, "green", [(x, -0.100, zt + 0.040), (x + 0.01, -0.130, zt - 0.06), (x - 0.03, -0.135, zt - 0.30), (x + 0.04, -0.140, zt - 0.52), (x + 0.10, -0.145, zt - 0.44), (x + 0.07, -0.140, zt - 0.24)], 0.0055, 8, 8)
    # Retaining chains.
    for z in (0.80,):
        pts = []
        for k in range(45):
            x = -0.57 + 1.14 * k / 44
            pts.append((x, -0.1085 - 0.010 * math.cos((x + 0.456) / pitch * 2 * math.pi), z - 0.020 * abs(math.sin((x + 0.57) / pitch * math.pi))))
        for k in range(0, 44):
            p, q = V(pts[k]), V(pts[k + 1])
            m = (p + q) / 2
            d = (q - p).normalized()
            link = [m + d * (0.0165 * math.cos(g)) + (V((0, 0, 1)) if k % 2 else V((0, 1, 0))) * (0.0075 * math.sin(g)) for g in [2 * math.pi * i / 8 for i in range(8)]]
            a.tube("zinc", link, 0.0025, 5, closed=True, texel=0.5)
    for k, x in enumerate(xs):
        if k in (0, 1, 2):
            a.text("OXYGEN", (x, -0.0955, 0.62), 0.030, "cfcab8", "cond", mats=("green",), wear=0.34, depth=0.03)
    a.sheet(60, 100, [["disc", 30, 10, 4, "c9c3ae", "6b675a", 0.5], ["text", 30, 30, "EMPTY", 12, "9c2d22", "slab", "mm", 0], ["rows", 8, 46, 44, 5, 9, "6f6b60", 0.7], ["scrawl", 10, 45, 38, 3, 9, "2c3550", 4]], (xs[2] + 0.02, -0.112, 1.10), (0.055, 0.092), F, (0.10, 0, 1), bg="c9b88a")
    a.warn("OXIDISING GAS", ["NO SMOKING", "NO OIL OR GREASE"], (0.18, y0 - 0.001, 0.090), 0.11)


@prop("privacy_curtain", views={"front": dict(az=-25, el=4), "open": dict(az=-25, el=4), "detail": dict(az=-30, el=-4, fov=34, at=(0.5, 0, 2.1), dist=1.5)}, floor=False, micro="cloth")
def privacy_curtain(a):
    """Ceiling-track cubicle curtain in two leaves: mesh header, hooks on runners, stained hem."""
    a.mat("cloth", fabric("6c8286", weave=0.0022, wear=0.35, dirt=0.5, stain=0.7, fuzz=0.4, stripe=("8b9a97", 0.42, 0.10)), 0.004)
    a.mat("mesh", fabric("a9aca2", weave=0.006, wear=0.3, dirt=0.5, stain=0.4, fuzz=0.2), 0.003)
    a.add(geo.sweep([(-1.105, -0.022, 2.262), (1.105, -0.022, 2.262)], [(-0.014, -0.012), (-0.005, -0.012), (-0.005, -0.008), (-0.010, -0.008), (-0.010, 0.008), (0.010, 0.008), (0.010, -0.008), (0.005, -0.008), (0.005, -0.012), (0.014, -0.012), (0.014, 0.012), (-0.014, 0.012)], up=U), "alu")
    for x in (-1.0, 0.0, 1.0):
        a.rod("alu", (x, -0.022, 2.27), (x, -0.022, 2.305), 0.008, 10)
        a.cyl("alu", 0.024, 0.006, (x, -0.022, 2.310), n=18, bevel=0.001)
    def leafy(x0, x1, node, seed, folds):
        n = int(folds * 12)
        top, bot = 2.205, 0.405
        zs = [top, 2.10, 1.96, 1.955, 1.60, 1.25, 0.90, 0.62, 0.46, bot]
        rows = []
        for z in zs:
            d = (top - z) / (top - bot)
            row = []
            for k in range(n + 1):
                u = k / n
                ph = u * folds * 2 * math.pi + 0.7 * math.sin(u * 9 + seed) + 0.5 * d * noise.noise(V((u * 6, z * 1.5, seed)))
                amp = 0.0235 * (0.55 + 0.45 * noise.noise(V((u * 8, seed, 1))) + 0.35 * d)
                row.append((x0 + (x1 - x0) * u + 0.012 * math.sin(ph * 2) * d + 0.010 * d * noise.noise(V((u * 5, z, seed))), max(-0.056, min(0.012, -0.022 + amp * math.sin(ph))), z + (0.010 * noise.noise(V((u * 7, seed, 3))) if z == bot else 0)))
            rows.append(row)
        for i0, i1, m in ((2, 0, "mesh"), (9, 3, "cloth")):
            ob = geo.grid_skin(rows[i1:i0 + 1][::-1], False)
            geo.modify(ob, ("SOLIDIFY", {"thickness": 0.0016 if m == "cloth" else 0.0009, "offset": 0}))
            a.add(geo.smooth(ob, 75), m, node=node)
        for k in range(int(folds) + 1):
            kk = min(n, int((k + 0.25) * 12))
            p = V(rows[0][kk])
            a.tube("white", [(p.x, -0.022, 2.253), (p.x, p.y * 0.4 - 0.013, 2.232), (p.x, p.y, 2.214), (p.x, p.y, 2.196)], 0.0022, 6, node=node)
            a.cyl("white", 0.0058, 0.011, (p.x, -0.022, 2.254), n=10, node=node, texel=0.6)
        hem = [V(q) + V((0, 0, 0.004)) for q in rows[-1]]
        a.add(geo.sweep(hem, geo.rrect(0.0042, 0.034, 0.001), up=U), "cloth", node=node)
    leafy(-1.095, -0.005, "Body", 2, 9)
    leafy(0.005, 1.095, "CurtainB", 7, 10)
    stain(a, (-0.45, -0.03, 1.05), 0.30, 0.42, F, U, ("cloth",), 6, depth=0.05, alpha=0.75)


@prop("wheelchair", limit=1024, density=640, views={"detail": dict(az=-40, el=22, fov=36, at=(0, -0.05, 0.55), dist=1.7), "back": dict(az=145, el=14)})
def wheelchair(a):
    """Folding wheelchair: spoked rear wheels with hand rims, sling seat, flip-up footplates."""
    a.mat("sling", plastic("2d3b47", 0.52, wear=0.5, dirt=0.5, texture=0.5), 0.003)
    a.mat("grip", rubber("202020", 0.7, 0.5))
    # Rear wheels: tyre, rim, spokes, hand rim.
    for s in (-1, 1):
        x, y, z, r = s * 0.252, 0.110, 0.302, 0.296
        a.lathe("rubber", [(r - 0.020, -0.011), (r - 0.008, -0.0125), (r, -0.005), (r, 0.005), (r - 0.008, 0.0125), (r - 0.020, 0.011)], (x, y, z), (s, 0, 0), 56, 50, texel=0.8)
        a.lathe("chrome", [(r - 0.031, -0.008), (r - 0.019, -0.012), (r - 0.019, 0.012), (r - 0.031, 0.008), (r - 0.031, -0.008)], (x, y, z), (s, 0, 0), 56, 40, texel=0.8)
        a.lathe("chrome", [(0, -0.026), (0.018, -0.026), (0.018, -0.020), (0.011, -0.017), (0.011, 0.017), (0.018, 0.020), (0.018, 0.026), (0.010, 0.030), (0, 0.030)], (x, y, z), (s, 0, 0), 18)
        for k in range(28):
            g = 2 * math.pi * k / 28
            h = g + (0.35 if k % 4 < 2 else -0.35)
            sd = 0.018 if k % 2 else -0.018
            a.rod("chrome", (x + s * sd, y + 0.016 * math.cos(h), z + 0.016 * math.sin(h)), (x, y + (r - 0.028) * math.cos(g), z + (r - 0.028) * math.sin(g)), 0.0013, 5, texel=0.4)
        hr = [(x + s * 0.032, y + 0.262 * math.cos(t), z + 0.262 * math.sin(t)) for t in [2 * math.pi * k / 52 for k in range(52)]]
        a.tube("chrome", hr, 0.0072, 8, closed=True, texel=0.7)
        for k in range(6):
            g = 2 * math.pi * k / 6
            a.rod("chrome", (x + s * 0.008, y + 0.270 * math.cos(g), z + 0.270 * math.sin(g)), (x + s * 0.032, y + 0.262 * math.cos(g), z + 0.262 * math.sin(g)), 0.003, 6, texel=0.5)
        # Front castor and fork.
        cx, cy = s * 0.205, -0.205
        P.tyre(a, (cx, cy, 0.083), (s, 0, 0), 0.077, 0.026, 0.62, hub="gray", style="slick", n=26, nuts=0, dish=0.3)
        for q in (-1, 1):
            a.bar("chrome", (cx + q * 0.020, cy, 0.083), (cx + q * 0.016, cy - 0.028, 0.178), 0.003, 0.018, 0.001, up=(0, 1, 0))
        a.box("chrome", (0.042, 0.030, 0.006), (cx, cy - 0.028, 0.180), r=0.002)
        a.rod("chrome", (cx, cy - 0.030, 0.18), (cx, cy - 0.030, 0.265), 0.011, 12)
        # Side frame.
        fx = s * 0.205
        t = 0.0110
        a.tube("chrome", geo.fillet([(fx, 0.165, 0.10), (fx, 0.165, 0.80), (fx, 0.185, 0.905), (fx, 0.325, 0.918)], 0.045, 5), t, 12)
        a.tube("chrome", geo.fillet([(fx, 0.165, 0.470), (fx, -0.235, 0.470), (fx, -0.235, 0.225), (fx, 0.165, 0.225)], 0.045, 5), t, 12)
        a.tube("chrome", geo.fillet([(fx, 0.165, 0.700), (fx, -0.160, 0.700), (fx, -0.160, 0.470)], 0.05, 5), t * 0.9, 11)
        a.add(geo.rounded_box((0.048, 0.255, 0.030), 0.012, 3), "sling", (fx, -0.005, 0.722))
        a.add(geo.plate(geo.rrect(0.29, 0.195, 0.02), 0.003), "sling", (fx, 0.0, 0.588), geo.aim((s, 0, 0)))
        a.lathe("grip", [(0.011, 0), (0.0165, 0), (0.0165, 0.090), (0.014, 0.098), (0, 0.098)], (fx, 0.236, 0.9115), (0, 1, 0.07), 16)
        for k in range(6):
            a.lathe("grip", [(0.0165, 0), (0.0178, 0.002), (0.0178, 0.006), (0.0165, 0.008)], (fx, 0.245 + 0.013 * k, 0.9122 + 0.0009 * k), (0, 1, 0.07), 16, texel=0.5)
        # Brake, leg rest, footplate.
        a.bar("steel", (s * 0.224, -0.150, 0.455), (s * 0.238, -0.205, 0.575), 0.006, 0.018, 0.002)
        P.knob(a, "red" if s > 0 else "black", (s * 0.239, -0.208, 0.580), 0.011, 0.024, (0, -0.4, 0.9))
        a.box("steel", (0.020, 0.070, 0.034), (s * 0.226, -0.145, 0.452), r=0.004)
        a.tube("chrome", geo.fillet([(s * 0.188, -0.250, 0.455), (s * 0.186, -0.290, 0.440), (s * 0.170, -0.335, 0.150), (s * 0.160, -0.335, 0.118)], 0.03, 4), 0.0095, 11)
        if s < 0:
            a.add(geo.plate(geo.rrect(0.135, 0.105, 0.02), 0.007, r=0.002), "alu", (-0.092, -0.318, 0.118), geo.aim((0, 0.18, 1), B))
            for k in range(5):
                a.box("rubber", (0.11, 0.005, 0.0025), (-0.092, -0.350 + 0.015 * k, 0.1275 - 0.0027 * k + 0.0), r=0.0008, seg=1, texel=0.6)
        else:
            a.add(geo.plate(geo.rrect(0.105, 0.135, 0.02), 0.007, r=0.002), "alu", (0.150, -0.318, 0.185), geo.aim((-1, 0, 0.08), U))
    # X brace.
    for s in (-1, 1):
        a.bar("chrome", (s * 0.198, 0.02 + s * 0.010, 0.232), (-s * 0.198, 0.02 + s * 0.010, 0.468), 0.016, 0.026, 0.004, up=(s * 0.5, 0, 1))
    a.bolt("zinc", (0, -0.002, 0.350), F, 0.010)
    # Slings.
    def sling(p0, p1, depth, size, mat="sling"):
        rows = []
        for i in range(15):
            u = i / 14
            row = []
            for k in range(13):
                v = k / 12
                s = 4 * v * (1 - v)
                row.append(p0(u, v) + p1 * (depth * s * (0.75 + 0.25 * math.sin(u * 3)) + 0.004 * noise.noise(V((u * 7, v * 7, size)))))
            rows.append(row)
        ob = geo.grid_skin(rows, False)
        geo.modify(ob, ("SOLIDIFY", {"thickness": 0.004, "offset": 0}))
        a.add(geo.smooth(ob, 60), mat)
    sling(lambda u, v: V((-0.205 + 0.41 * v, -0.215 + 0.37 * u, 0.4815)), V((0, 0, -1)), 0.038, 1.0)
    sling(lambda u, v: V((-0.205 + 0.41 * v, 0.1535 + 0.012 * u, 0.520 + 0.34 * u)), V((0, 1, 0)), 0.036, 2.0)
    for k in range(4):
        for s in (-1, 1):
            a.bolt("chrome", (s * 0.203, -0.17 + 0.10 * k, 0.4855), U, 0.0045, "pan", False)
    a.text("PROPERTY OF GLADES GENERAL", (0, 0.190, 0.80), 0.020, "b9b6a6", "cond", B, mats=("sling",), wear=0.34, depth=0.05)
    # A drip pole clipped to the back post carries the height to the recorded 1.03 m.
    a.rod("chrome", (0.226, 0.172, 0.52), (0.226, 0.172, 1.010), 0.0065, 10)
    a.tube("chrome", [(0.226, 0.172, 1.008), (0.212, 0.172, 1.024), (0.194, 0.172, 1.018), (0.190, 0.172, 1.000)], 0.0038, 8)
    for z in (0.58, 0.82):
        a.box("black", (0.040, 0.026, 0.020), (0.214, 0.170, z), r=0.004)


@prop("xray_unit", views={"front": dict(az=-35, el=10), "detail": dict(az=-30, el=8, fov=36, at=(-0.2, 0.4, 1.45), dist=2.2)}, density=300)
def xray_unit(a):
    """Radiography table with floor-to-ceiling column, counterbalanced tube arm and collimator."""
    common(a, enamel="aeb0a6", vinyl="2c3438")
    a.mat("mark", painted("b08b25", wear=0.5, rust=0.3, rough=0.45, dirt=0.45))
    # Table: pedestal, bucky drawer, floating top.
    K.tub(a, "enamel", [(0.560, 1.500, 0.06, 0.0), (0.560, 1.500, 0.06, 0.070), (0.520, 1.460, 0.05, 0.078), (0.500, 1.440, 0.05, 0.40), (0.560, 1.60, 0.05, 0.60), (0.600, 1.700, 0.04, 0.700), (0.600, 1.700, 0.04, 0.820)], at=(0.02, 0, 0), n=5)
    for s in (-1, 1):
        a.slab("stainless", 0.02 + s * 0.335 - 0.012, 0.02 + s * 0.335 + 0.012, -0.96, 0.96, 0.830, 0.868, 0.004, 2)
    for y in (-0.975, 0.975):
        a.slab("stainless", -0.335, 0.375, y - 0.010, y + 0.010, 0.826, 0.872, 0.004, 2)
    a.slab("black", -0.315, 0.355, -0.970, 0.970, 0.838, 0.862, 0.003)
    info = K.pad(a, "vinyl", [(-0.955, 0.864), (-0.3, 0.864), (0.3, 0.864), (0.955, 0.864)], 0.64, 0.070, 0.022, 0.004, 4, steps=30, piping="black", crown=0.006)
    K.cover(a, "linen", info, 0.64, 0.074, 12, 28, (0.05, 0.10), 5, 0.002, fold=0.006, off=0.004)
    a.slab("stainless", 0.318, 0.345, -0.30, 0.16, 0.700, 0.790, 0.006, 2)
    a.slab("black", 0.342, 0.346, -0.28, 0.14, 0.712, 0.778, 0.002)
    P.d_pull(a, "chrome", (0.346, -0.07, 0.745), 0.16, 0.030, 0.0055, R_)
    for s in (-1, 1):
        a.box("rubber", (0.10, 0.06, 0.030), (0.28, s * 0.16 - 0.45, 0.03), (0, -8, 0), r=0.010)
    # Column with rail slot, carriage and counterweight cable.
    cx, cy = -0.585, 0.600
    a.slab("enamel", cx - 0.095, cx + 0.095, cy - 0.095, cy + 0.095, 0.02, 2.380, 0.012, 3)
    a.slab("stainless", cx + 0.093, cx + 0.103, cy - 0.065, cy - 0.040, 0.06, 2.34, 0.002)
    a.slab("stainless", cx + 0.093, cx + 0.103, cy + 0.040, cy + 0.065, 0.06, 2.34, 0.002)
    a.slab("void", cx + 0.0945, cx + 0.0965, cy - 0.030, cy + 0.030, 0.08, 2.30, 0)
    a.rod("steel", (cx + 0.101, cy, 0.10), (cx + 0.101, cy, 2.30), 0.0028, 6)
    a.slab("enamel", cx - 0.107, cx + 0.107, cy - 0.12, cy + 0.12, 0.0, 0.030, 0.004)
    a.slab("enamel", cx - 0.107, cx + 0.107, cy - 0.12, cy + 0.12, 2.375, 2.400, 0.004)
    for s in (-1, 1):
        for t in (-1, 1):
            a.bolt("steel", (cx + s * 0.085, cy + t * 0.108, 0.030), U, 0.0085)
    zc = 1.560
    a.slab("enamel", cx - 0.107, cx + 0.140, cy - 0.125, cy + 0.125, zc - 0.17, zc + 0.17, 0.018, 3)
    P.handwheel(a, "black", (cx + 0.02, cy - 0.125, zc - 0.06), F, 0.052, 0.030, 3)
    # Arm across the table, tube head, collimator.
    a.rod("stainless", (cx + 0.12, cy, zc + 0.03), (0.02, cy, zc + 0.03), 0.042, 28)
    a.lathe("enamel", [(0, -0.07), (0.066, -0.07), (0.072, -0.062), (0.072, 0.062), (0.066, 0.07), (0, 0.07)], (-0.12, cy, zc + 0.03), R_, 30)
    a.lathe("mark", [(0.0735, -0.016), (0.0735, 0.016)], (-0.12, cy, zc + 0.03), R_, 30)
    ty = cy - 0.02
    a.lathe("enamel", [(0, -0.215), (0.070, -0.215), (0.088, -0.200), (0.098, -0.165), (0.098, 0.165), (0.088, 0.200), (0.070, 0.215), (0, 0.215)], (0.02, ty, zc + 0.03), B, 34)
    for y in (-0.10, 0.10):
        a.lathe("stainless", [(0.098, -0.010), (0.102, -0.008), (0.102, 0.008), (0.098, 0.010)], (0.02, ty + y, zc + 0.03), B, 34)
    a.lathe("stainless", [(0, 0), (0.060, 0), (0.060, 0.040), (0, 0.040)], (0.02, ty, zc - 0.105), U, 26)
    K.tub(a, "enamel", [(0.175, 0.175, 0.020, zc - 0.270), (0.190, 0.190, 0.024, zc - 0.262), (0.190, 0.190, 0.024, zc - 0.125), (0.150, 0.150, 0.020, zc - 0.100)], at=(0.02, ty, 0), n=4)
    a.slab("clear", -0.050, 0.090, ty - 0.070, ty + 0.070, zc - 0.2735, zc - 0.2705, 0)
    for s in (-1, 1):
        P.dial_knob(a, "black", (0.02 + s * 0.048, ty - 0.095, zc - 0.21), 0.017, 0.015, turn=s * 40)
    a.sheet(80, 30, [["line", [[4, 15], [76, 15]], "2a2a2a", 0.8]] + [["line", [[4 + 9 * k, 15], [4 + 9 * k, 24]], "2a2a2a", 0.8] for k in range(9)], (0.02, ty - 0.0955, zc - 0.150), (0.12, 0.045), part=False, mats=("enamel",), wear=0.2)
    a.tube("stainless", geo.fillet([(-0.115, ty - 0.12, zc + 0.03), (-0.115, ty - 0.22, zc - 0.06), (0.155, ty - 0.22, zc - 0.06), (0.155, ty - 0.12, zc + 0.03)], 0.04, 5), 0.0085, 10)
    for y in (-0.212, 0.212):
        hw.cable(a, "black", [(0.02, ty + y, zc + 0.085), (0.00, ty + y * 1.15, zc + 0.20), (-0.18, ty + y * 0.9, zc + 0.36), (-0.36, cy + y * 0.4, zc + 0.48), (cx + 0.08, cy + y * 0.25, zc + 0.64), (cx + 0.07, cy + y * 0.2, zc + 0.74)], 0.013, 10, 8)
    a.warn("X-RAY RADIATION", ["AUTHORISED OPERATORS", "ONLY"], (cx + 0.1415, cy, zc + 0.11), 0.13, R_, symbol="bolt")
    a.sheet(90, 90, [["disc", 45, 45, 43, "b08b25", "1d1b18", 3], ["disc", 45, 45, 8, "1d1b18"]] + [["poly", [[45 + 14 * math.cos(math.radians(g - 30)), 45 + 14 * math.sin(math.radians(g - 30))], [45 + 36 * math.cos(math.radians(g - 30)), 45 + 36 * math.sin(math.radians(g - 30))], [45 + 39 * math.cos(math.radians(g)), 45 + 39 * math.sin(math.radians(g))], [45 + 36 * math.cos(math.radians(g + 30)), 45 + 36 * math.sin(math.radians(g + 30))], [45 + 14 * math.cos(math.radians(g + 30)), 45 + 14 * math.sin(math.radians(g + 30))]], "1d1b18"] for g in (90, 210, 330)], (0.02, ty - 0.099, zc + 0.03), (0.10, 0.10), part=False, mats=("enamel",), wear=0.24, depth=0.03)
    a.tag("HALCYON IMAGING", [["TYPE", "RADIOGRAPH 2"], ["KVP", "125 MAX"], ["S/N", "HX 2290"]], (0.02, -0.7505, 0.20), 0.10)


# ---------------------------------------------------------------- pharmacy and lab

@prop("pharma_fridge", limit=1024, density=520, views={"open": dict(az=-30, el=10), "detail": dict(az=-25, el=6, fov=36, at=(0, -0.3, 1.5), dist=1.6)})
def pharma_fridge(a):
    """Glass-door vaccine refrigerator: digital head, five wire shelves of stock, foot grille."""
    common(a, enamel="b6b7ae")
    a.mat("liner", plastic("b9bab2", 0.40, wear=0.2, dirt=0.5, texture=0.2))
    x0, x1, yf, yb = -0.335, 0.335, -0.305, 0.335
    t = 0.045
    a.slab("enamel", x0, x0 + t, yf, yb, 0.035, 1.900, 0.004)
    a.slab("enamel", x1 - t, x1, yf, yb, 0.035, 1.900, 0.004)
    a.slab("enamel", x0 + t, x1 - t, yb - t, yb, 0.035, 1.900, 0.002)
    a.slab("enamel", x0 + t, x1 - t, yf, yb - t, 0.035, 0.200, 0.002)
    a.slab("enamel", x0 + t, x1 - t, yf, yb - t, 1.690, 1.900, 0.002)
    for x, s in ((x0 + t, 1), (x1 - t, -1)):
        a.slab("liner", min(x, x + s * 0.004), max(x, x + s * 0.004), yf + 0.03, yb - t - 0.004, 0.205, 1.686, 0.0005)
        for k in range(2):
            a.slab("zinc", x + s * 0.004 - 0.002, x + s * 0.004 + 0.004 * s + 0.002, yf + 0.06 + 0.40 * k, yf + 0.075 + 0.40 * k, 0.24, 1.66, 0.0005)
    a.slab("liner", x0 + t, x1 - t, yb - t - 0.004, yb - t, 0.205, 1.686, 0.0005)
    a.slab("liner", x0 + t, x1 - t, yf + 0.02, yb - t, 0.201, 0.206, 0.0005)
    a.slab("liner", x0 + t, x1 - t, yf + 0.02, yb - t, 1.684, 1.689, 0.0005)
    # Head: controller, name, lock.
    a.slab("black", x0 + 0.02, x1 - 0.02, yf - 0.006, yf, 1.715, 1.885, 0.003)
    a.sheet(90, 40, [["box", 0, 0, 90, 40, "120c0a"], ["text", 45, 20, "8.8", 34, "5b1d14", "mono", "mm", 0]], (-0.19, yf - 0.0068, 1.80), (0.12, 0.055))
    for k in range(4):
        a.box("gray", (0.022, 0.004, 0.014), (-0.085 + 0.032 * k, yf - 0.008, 1.785), r=0.001, seg=1)
    for k, m in enumerate(("green", "red")):
        a.cyl(m, 0.0045, 0.004, (-0.080 + 0.03 * k, yf - 0.008, 1.822), F, 10, bevel=0.001)
    a.text("HELIX COLD CHAIN", (0.165, yf - 0.0068, 1.82), 0.018, "a9b4b2", "cond", mats=("black",), wear=0.25)
    a.text("+2 / +8 C", (0.165, yf - 0.0068, 1.785), 0.013, "a9b4b2", "cond", mats=("black",), wear=0.25)
    P.vents(a, "enamel", (0, yf, 0.115), 0.46, 6, 0.018, 0.006)
    for s in (-1, 1):
        for y in (-0.25, 0.28):
            P.foot(a, (s * 0.28, y, 0), 0.020, 0.040)
    # Shelves and stock.
    lv = (0.225, 0.500, 0.775, 1.050, 1.325)
    for k, z in enumerate(lv):
        if k:
            for y in (yf + 0.045, yb - t - 0.02):
                a.rod("white", (x0 + t + 0.006, y, z), (x1 - t - 0.006, y, z), 0.0035, 7)
            for i in range(15):
                x = x0 + t + 0.025 + i * (x1 - x0 - 2 * t - 0.05) / 14
                a.rod("white", (x, yf + 0.045, z + 0.003), (x, yb - t - 0.02, z + 0.003), 0.0019, 5, texel=0.5)
        zs = z + 0.006
        x = x0 + t + 0.035
        i = k
        while x < x1 - t - 0.05:
            w = (0.062, 0.095, 0.045, 0.078)[i % 4]
            if i % 5 == 3:
                for j in range(2):
                    med_bottle(a, (x + 0.02, yf + 0.10 + 0.07 * j, zs), 0.019, 0.085, ("bottle", "white")[j], ("white", "blue")[j])
                w = 0.045
            elif i % 7 == 5:
                w = 0.06
            else:
                h = (0.11, 0.07, 0.15, 0.09)[(i + k) % 4]
                a.box(("white", "blue", "ivory", "card")[(i * 3 + k) % 4], (w - 0.006, 0.12, h), (x + w / 2, yf + 0.135, zs + h / 2), (0, 0, a.rng.uniform(-5, 5)), r=0.002, seg=1)
                a.add(geo.plate(geo.rrect(w * 0.7, h * 0.35, 0.001), 0.0008), "paper", (x + w / 2, yf + 0.072, zs + h * 0.55), geo.aim(F), texel=0.8)
            x += w + 0.008
            i += 1
    # Door: framed insulated glass.
    n = "Door"
    yd = yf - 0.048
    a.add(geo.plate(geo.rrect(x1 - x0, 1.490, 0.010), 0.044, [geo.rrect(x1 - x0 - 0.120, 1.370, 0.012)], 0.004, 2), "enamel", (0, yd + 0.022, 0.955), geo.aim(F), node=n)
    a.add(geo.plate(geo.rrect(x1 - x0 - 0.106, 1.384, 0.012), 0.010, [geo.rrect(x1 - x0 - 0.128, 1.362, 0.010)], 0.002), "black", (0, yd + 0.004, 0.955), geo.aim(F), node=n)
    a.add(geo.plate(geo.rrect(x1 - x0 - 0.11, 1.38, 0.01), 0.003), "pane", (0, yd + 0.012, 0.955), geo.aim(F), node=n)
    a.add(geo.plate(geo.rrect(x1 - x0 - 0.03, 1.46, 0.01), 0.006, [geo.rrect(x1 - x0 - 0.10, 1.39, 0.012)], 0.002), "rubber", (0, yd + 0.046, 0.955), geo.aim(F), node=n)
    a.add(geo.rounded_box((0.026, 0.028, 0.42), 0.010, 3), "black", (0.295, yd - 0.014, 1.02), node=n)
    P.lock(a, (0.295, yd, 0.40), 0.008, node=n)
    for z in (0.235, 1.675):
        a.cyl("zinc", 0.009, 0.030, (x0 + 0.012, yd + 0.020, z), n=12, node=n)
    a.sheet(150, 100, [["box", 0, 0, 150, 100, "c5c9c4"], ["box", 0, 0, 150, 26, "2d5a68"], ["text", 75, 13, "VACCINE STORAGE", 13, "dfe2dc", "cond", "mm", 0.4], ["rows", 12, 42, 126, 4, 13, "57605f", 1.0]], (0.0, yf - 0.001, 0.0), (0.001, 0.001), part=False, mats=("liner",))
    a.pivot(n, (x0 + 0.004, yd + 0.030, 0.955))


@prop("nurse_station", views={"front": dict(az=-30, el=16), "back": dict(az=150, el=28), "detail": dict(az=-35, el=18, fov=38, at=(-0.9, -0.2, 1.0), dist=2.2)}, density=300)
def nurse_station(a):
    """L-shaped ward desk: laminate front with bumper rail, raised transaction top, working side with files."""
    a.mat("lam", wood_lam())
    a.mat("front", plastic("8f9a94", 0.42, wear=0.45, dirt=0.5, texture=0.35, splash=0.05))
    a.mat("top", plastic("4c5557", 0.36, wear=0.55, dirt=0.45, texture=0.4))
    h1, h2 = 0.760, 1.120
    # Front run: shell panels, plinth, worktop behind, raised shelf.
    for k in range(3):
        x0, x1 = -1.62 + 1.08 * k + 0.004, -1.62 + 1.08 * (k + 1) - 0.004
        a.slab("front", x0, x1, -0.318, -0.296, 0.104, h2 - 0.040, 0.003)
    a.slab("black", -1.60, 1.60, -0.300, -0.285, 0.0, h2 - 0.05, 0.001)
    a.slab("black", -1.61, 1.61, -0.290, -0.270, 0.0, 0.102, 0.002)
    for z in (0.30, 0.74):
        a.slab("lam", -1.632, 1.632, -0.338, -0.318, z - 0.05, z + 0.05, 0.007, 3)
    for s in (-1, 1):
        a.slab("lam", s * 1.625 - 0.014, s * 1.625 + 0.014, -0.305, 0.305, 0.0, h2 - 0.036, 0.003)
    a.slab("top", -1.650, 1.650, -0.360, 0.02, h2 - 0.036, h2, 0.006, 3)
    a.slab("top", -1.608, 1.608, -0.284, 0.340, h1 - 0.030, h1, 0.004, 2)
    for x in (-0.54, 0.54):
        a.slab("lam", x - 0.011, x + 0.011, -0.282, 0.300, 0.0, h1 - 0.031, 0.002)
        a.slab("lam", x - 0.009, x + 0.009, -0.282, 0.0, h1 + 0.001, h2 - 0.037, 0.002)
    a.slab("lam", -1.608, 1.608, -0.280, -0.02, 0.930, 0.946, 0.002)
    # Return.
    a.slab("front", -1.600, -1.578, 0.315, 1.755, 0.104, h2 - 0.04, 0.003)
    a.slab("black", -1.578, -1.565, 0.32, 1.75, 0.0, h2 - 0.05, 0.001)
    a.slab("lam", -1.620, -1.100, 1.756, 1.782, 0.0, h2 - 0.036, 0.003)
    a.slab("top", -1.640, -1.300, 0.0215, 1.800, h2 - 0.036, h2, 0.006, 3)
    a.slab("top", -1.563, -1.105, 0.3415, 1.754, h1 - 0.030, h1, 0.004, 2)
    for z in (0.30, 0.74):
        a.slab("lam", -1.620, -1.600, 0.31, 1.775, z - 0.05, z + 0.05, 0.007, 3)
    # Drawer pedestals on the staff side.
    for x0, x1 in ((0.60, 1.02), (1.06, 1.48)):
        a.slab("gray", x0, x1, -0.26, 0.28, 0.04, h1 - 0.034, 0.003)
        for k in range(3):
            z0 = 0.06 + 0.22 * k
            a.add(geo.plate(geo.rrect(x1 - x0 - 0.016, 0.205, 0.004), 0.016, r=0.002), "lam", ((x0 + x1) / 2, 0.289, z0 + 0.1025), geo.aim(B))
            P.d_pull(a, "chrome", ((x0 + x1) / 2, 0.297, z0 + 0.155), 0.11, 0.020, 0.004, B)
    for k in range(4):
        y0 = 0.44 + 0.31 * k
        a.add(geo.plate(geo.rrect(0.300, 0.60, 0.004), 0.016, r=0.002), "lam", (-1.118, y0 + 0.155, 0.395), geo.aim(R_))
        P.d_pull(a, "chrome", (-1.110, y0 + (0.27 if k % 2 == 0 else 0.04), 0.60), 0.11, 0.020, 0.004, R_, vertical=True)
    a.slab("gray", -1.562, -1.128, 0.44, 1.70, 0.06, h1 - 0.034, 0.002)
    # Equipment: monitor, keyboard, phone, files, tray, charts.
    with a.frame((0.10, -0.10, h1), (0, 0, 172)):
        a.lathe("black", [(0, 0), (0.11, 0), (0.115, 0.004), (0.11, 0.010), (0.03, 0.016), (0, 0.016)], (0, 0, 0), n=26)
        a.slab("black", -0.028, 0.028, 0.014, 0.030, 0.010, 0.17, 0.004)
        P.screen(a, (0, -0.012, 0.215), 0.47, 0.29, normal=(0, -1, 0.12))
    P.keyboard(a, (0.12, 0.190, h1), turn=176)
    with a.frame((-0.42, 0.06, h1), (0, 0, 190)):
        P.prism(a, "ivory", [(-0.10, 0.0), (0.10, 0.0), (0.10, 0.075), (-0.10, 0.030)], -0.085, 0.085, r=0.006, seg=2)
        a.add(geo.sweep([(-0.058, -0.095, 0.052), (-0.058, -0.05, 0.072), (-0.058, 0.05, 0.095), (-0.058, 0.10, 0.092)], geo.rrect(0.044, 0.030, 0.012, 3), up=U, scale=[1.1, 0.75, 0.75, 1.1]), "ivory")
        for r in range(4):
            for c in range(3):
                a.box("gray", (0.015, 0.012, 0.006), (0.002 + 0.023 * c, -0.060 + 0.024 * r, 0.0445 + 0.0054 * r), (12.5, 0, 0), r=0.0015, seg=1)
    for k in range(9):
        c = ("blue", "ivory", "gray", "red")[k % 4]
        a.box(c, (0.038, 0.200, 0.125), (-1.50 + 0.043 * k, -0.125, 1.0105), (0, 0, 0), r=0.003)
        a.box("paper", (0.026, 0.002, 0.060), (-1.50 + 0.043 * k, -0.0235, 1.015), r=0.0005, seg=1)
    for k in range(6):
        a.box(("ivory", "blue", "gray")[k % 3], (0.038, 0.200, 0.125), (0.70 + 0.043 * k, -0.125, 1.0105), (0, 0, 0), r=0.003)
    P.paper_stack(a, (-0.86, 0.12, h1), 0.21, 0.297, 0.028, 12, 3, 3)
    P.paper_stack(a, (0.70, 0.12, h1), 0.21, 0.297, 0.010, -20, 6, 2)
    P.paper_stack(a, (-1.32, 0.95, h1), 0.21, 0.297, 0.020, 70, 8, 2)
    a.lathe("white", [(0, 0), (0.036, 0), (0.040, 0.006), (0.041, 0.092), (0.038, 0.095), (0.036, 0.090), (0.035, 0.010), (0, 0.010)], (0.48, 0.16, h1), n=24)
    for k in range(3):
        a.add(geo.plate(geo.rrect(0.23, 0.31, 0.006), 0.0035), "lam", (-1.34, 1.35, h1 + 0.002 + 0.005 * k), geo.aim(U, (math.sin(0.3 * k), 1, 0)))
        a.box("chrome", (0.10, 0.018, 0.005), (-1.34 + 0.14 * math.sin(0.3 * k), 1.35 + 0.142, h1 + 0.0055 + 0.005 * k), (0, 0, -17 * k), r=0.001)
    # Public side: call bell, hand gel, leaflet holder, sign.
    a.lathe("chrome", [(0.030, 0), (0.030, 0.004), (0.028, 0.012), (0.018, 0.021), (0, 0.0245)], (0.55, -0.20, h2), n=22)
    a.text("NURSE STATION 3", (0.0, -0.319, 0.94), 0.095, "c6cac2", "cond", mats=("front",), wear=0.28)
    a.sheet(100, 60, [["box", 0, 0, 100, 60, "c9c5b4"], ["box", 0, 0, 100, 16, "7a2a22"], ["text", 50, 8, "VISITORS MUST REPORT HERE", 6, "ddd8c6", "cond", "mm", 0.2], ["rows", 10, 26, 80, 4, 8, "5e5c54", 0.7]], (1.10, -0.3187, 0.93), (0.21, 0.126), up=(0.04, 0, 1))
    P.paper_stack(a, (-0.35, -0.19, h2), 0.21, 0.297, 0.0, 25, 9, 2)
    a.lathe("white", [(0, 0), (0.030, 0), (0.032, 0.003), (0.032, 0.010), (0, 0.010)], (1.25, -0.16, h2), n=20)


def wood_lam():
    return wood("9a7a55", "6b4c2e", 0.75, wear=0.4, dirt=0.4, ring=0.35)


@prop("lab_bench", views={"open": dict(az=-30, el=14), "detail": dict(az=-25, el=20, fov=38, at=(-0.4, -0.1, 1.1), dist=1.9), "back": dict(az=150, el=20)}, density=340)
def lab_bench(a):
    """Laboratory bench: epoxy top with sink, steel base units, reagent shelf, microscope and glassware."""
    common(a, enamel="a9aca2")
    a.mat("epoxy", plastic("23262a", 0.34, wear=0.5, dirt=0.45, texture=0.5))
    X, yf, yb = 1.200, -0.365, 0.385
    zt = 0.940
    # Base units with a knee space in the middle.
    for s, side in ((-1, "L"), (1, "R")):
        x0, x1 = (-1.180, -0.330) if s < 0 else (0.330, 1.180)
        P.carcass(a, "enamel", x0, x1, yf + 0.02, yb, 0.120, 0.905, inner="enamel")
        a.slab("black", x0 + 0.02, x1 - 0.02, yf + 0.075, yb - 0.02, 0.020, 0.121, 0.002)
        a.slab("enamel", x0 + 0.002, x1 - 0.002, yf + 0.04, yb - 0.01, 0.450, 0.4516, 0)
        xm = (x0 + x1) / 2
        for q, xa, xb in (("L", x0 + 0.004, xm - 0.002), ("R", xm + 0.002, x1 - 0.004)):
            dn, wn = f"Door{side}{q}", f"Drawer{side}{q}"
            P.door(a, dn, "enamel", xa, xb, 0.128, 0.735, yf, 0.018, q, hinges=2)
            P.d_pull(a, "stainless", ((xb - 0.035) if q == "L" else (xa + 0.035), yf, 0.64), 0.11, 0.026, 0.0045, vertical=True, node=dn)
            P.drawer(a, wn, "enamel", xa, xb, 0.742, 0.900, yf, 0.45, 0.018, gap=0.004, inner="zinc")
            P.d_pull(a, "stainless", ((xa + xb) / 2, yf, 0.822), 0.11, 0.026, 0.0045, node=wn)
            P.card_frame(a, ((xa + xb) / 2, yf, 0.872), 0.06, 0.026, node=wn)
            for i in range(4):
                P.bottle(a, ("bottle", "white", "blue", "clear")[(i + s) % 4], (xa + 0.07 + 0.09 * i, yf + 0.16 + 0.05 * (i % 2), 0.4522), 0.032, 0.16 + 0.02 * (i % 3), 0.45, ("black", "white")[i % 2], label="c9c3b0")
            a.box("card", (0.26, 0.24, 0.20), ((xa + xb) / 2, yf + 0.20, 0.232), (0, 0, 6 * s), r=0.006)
    a.slab("enamel", -0.330, 0.330, yb - 0.02, yb - 0.004, 0.30, 0.905, 0.002)
    # Top with marine edge and cup sink.
    sk = (0.86, 0.04)
    a.add(geo.plate(geo.rrect(2.400, 0.800, 0.008), 0.035, [geo.rrect(0.36, 0.30, 0.03, at=sk)], 0.004, 2), "epoxy", (0, 0.0, zt - 0.0175), geo.aim(U, B))
    K.tub(a, "epoxy", [(0.376, 0.316, 0.035, zt - 0.20), (0.372, 0.312, 0.035, zt - 0.036), (0.352, 0.292, 0.028, zt - 0.036), (0.350, 0.290, 0.030, zt - 0.165), (0.30, 0.24, 0.03, zt - 0.185), (0.05, 0.05, 0.02, zt - 0.188)], at=(sk[0], sk[1], 0))
    a.lathe("chrome", [(0.010, 0), (0.030, 0), (0.030, 0.002), (0.010, 0.002)], (sk[0], sk[1], zt - 0.186), n=18)
    a.tube("chrome", geo.fillet([(sk[0], 0.255, zt), (sk[0], 0.255, zt + 0.30), (sk[0], 0.085, zt + 0.30), (sk[0], 0.085, zt + 0.215)], 0.07, 7), 0.0095, 12)
    a.lathe("chrome", [(0, 0), (0.026, 0), (0.026, 0.006), (0.015, 0.012), (0.014, 0.035), (0, 0.035)], (sk[0], 0.255, zt), n=18)
    for s in (-1, 1):
        P.tap_handle(a, (sk[0] + s * 0.075, 0.262, zt), "chrome", "lever", turn=s * 25)
    for k in range(2):
        a.lathe("yellow" if k else "blue", [(0, 0), (0.014, 0), (0.014, 0.05), (0.010, 0.055), (0.010, 0.085), (0, 0.085)], (0.50 + 0.07 * k, 0.28, zt), n=16)
        a.rod("chrome", (0.50 + 0.07 * k, 0.28, zt + 0.065), (0.50 + 0.07 * k, 0.215, zt + 0.075), 0.0045, 8)
        a.box("yellow" if k else "blue", (0.008, 0.034, 0.007), (0.50 + 0.07 * k, 0.28, zt + 0.092), (0, 0, 60 * k), r=0.002, seg=1)
    # Reagent shelf on two uprights; the back overhang matches the recorded envelope.
    for x in (-1.10, 0.0, 1.10):
        a.slab("stainless", x - 0.018, x + 0.018, 0.330, 0.366, zt, 1.600, 0.003)
    for z in (1.230, 1.500):
        a.slab("enamel", -1.180, 1.180, 0.235, 0.495, z, z + 0.018, 0.003)
        a.rod("stainless", (-1.17, 0.240, z + 0.050), (1.17, 0.240, z + 0.050), 0.0035, 7)
        for x in (-1.10, 0.0, 1.10):
            a.bar("stainless", (x, 0.335, z - 0.07), (x, 0.262, z - 0.003), 0.004, 0.020, 0.001)
            a.rod("stainless", (x, 0.240, z + 0.016), (x, 0.240, z + 0.052), 0.0035, 7)
    i = 0
    for z in (1.248, 1.518):
        x = -1.12
        while x < 1.10:
            r = (0.034, 0.027, 0.040, 0.030)[i % 4]
            h = min((0.17, 0.12, 0.20, 0.10)[(i * 3) % 4], 0.098 if z > 1.4 else 0.21)
            if i % 9 != 4:
                P.bottle(a, ("bottle", "clear", "white", "bottle", "clear")[i % 5], (x + r, 0.360 + 0.02 * math.sin(i * 2.1), z + 0.0005), r, h, 0.45, ("black", "white", "blue", "red")[i % 4], label="c4bda6", n=14)
            x += 2 * r + 0.018 + 0.05 * (i % 4 == 3)
            i += 1
    # Bench instruments.
    with a.frame((-0.78, 0.06, zt), (0, 0, 18)):
        P.prism(a, "ivory", [(-0.11, 0), (0.09, 0), (0.09, 0.030), (0.05, 0.036), (-0.08, 0.036), (-0.11, 0.022)], -0.075, 0.075, r=0.005, seg=2)
        a.add(geo.sweep(geo.spline([(0, 0.070, 0.03), (0, 0.078, 0.14), (0, 0.065, 0.245), (0, 0.010, 0.285), (0, -0.030, 0.280)], 5), geo.rrect(0.055, 0.042, 0.010, 3), up=(0, 1, 0)), "ivory")
        a.slab("black", -0.065, 0.065, -0.085, 0.040, 0.120, 0.130, 0.002)
        a.lathe("gray", [(0, 0), (0.022, 0), (0.024, 0.04), (0, 0.04)], (0, -0.02, 0.076), n=18)
        a.lathe("ivory", [(0, 0), (0.030, 0), (0.030, 0.022), (0.022, 0.030), (0, 0.030)], (0, -0.030, 0.232), n=20)
        for k in range(3):
            g = k * 2.094 + 1.57
            a.lathe("chrome", [(0, 0), (0.008, 0), (0.0095, 0.006), (0.0095, 0.034), (0.006, 0.048), (0, 0.048)], (0.016 * math.cos(g), -0.030 + 0.016 * math.sin(g), 0.234), (0.45 * math.cos(g), 0.45 * math.sin(g), -1), 12)
        a.rod("black", (0, -0.035, 0.282), (0, -0.105, 0.372), 0.0165, 18)
        a.lathe("black", [(0.012, 0), (0.0185, 0), (0.0205, 0.012), (0.019, 0.020), (0.012, 0.021)], (0, -0.105, 0.372), (0, -0.07, 0.09), 18)
        for s in (-1, 1):
            a.lathe("black", [(0, 0), (0.024, 0), (0.025, 0.004), (0.025, 0.012), (0.015, 0.014), (0.015, 0.024), (0, 0.024)], (s * 0.027, 0.070, 0.085), (s, 0, 0), 18)
    with a.frame((-0.28, 0.02, zt), (0, 0, -8)):
        K.tub(a, "ivory", [(0.30, 0.30, 0.05, 0.006), (0.31, 0.31, 0.055, 0.020), (0.30, 0.30, 0.055, 0.145), (0.28, 0.28, 0.05, 0.155)], n=5)
        a.lathe("gray", [(0.0, 0.185), (0.05, 0.184), (0.115, 0.172), (0.130, 0.160), (0.130, 0.152), (0, 0.152)], (0, 0, 0), n=34)
        P.knob(a, "black", (0, 0, 0.183), 0.016, 0.020, U)
        a.box("black", (0.20, 0.004, 0.06), (0, -0.154, 0.075), (-3, 0, 0), r=0.002)
        a.sheet(60, 20, [["box", 0, 0, 60, 20, "0e1512"], ["text", 30, 10, "4000", 15, "2b5a38", "mono", "mm", 0]], (-0.045, -0.1572, 0.080), (0.075, 0.025))
        for k in range(3):
            P.dial_knob(a, "gray", (0.025 + 0.030 * k, -0.1565, 0.075), 0.010, 0.010, turn=50 * k)
    test_tubes(a, (0.18, -0.06, zt), 12, 0.20)
    a.lathe("clear", [(0, 0.001), (0.045, 0.001), (0.047, 0.006), (0.020, 0.090), (0.017, 0.12), (0.021, 0.125)], (0.36, 0.06, zt), n=22)
    a.lathe("clear", [(0, 0.001), (0.036, 0.001), (0.038, 0.005), (0.038, 0.10), (0.041, 0.105)], (0.47, -0.10, zt), n=22)
    a.lathe("orange", [(0, 0.002), (0.035, 0.002), (0.0355, 0.035), (0, 0.035)], (0.47, -0.10, zt), n=20)
    P.paper_stack(a, (-0.52, -0.22, zt), 0.21, 0.297, 0.006, 22, 11, 2)
    a.warn("ACID STORAGE", ["EYE PROTECTION", "MUST BE WORN"], (1.1815, -0.10, 0.60), 0.13, R_)


def test_tubes(a, at, n=10, w=0.20, rows=2, rack="white", node="Body"):
    """A moulded tube rack with capped samples."""
    with a.frame(at):
        for z, t in ((0.0, 0.004), (0.030, 0.004), (0.062, 0.005)):
            a.slab(rack, -w / 2, w / 2, -0.030, 0.030, z, z + t, 0.001, node=node)
        for s in (-1, 1):
            a.slab(rack, s * (w / 2 - 0.0025) - 0.0025, s * (w / 2 - 0.0025) + 0.0025, -0.030, 0.030, 0.0, 0.067, 0.001, node=node)
        for i in range(n // rows):
            for j in range(rows):
                if (i * 3 + j) % 7 == 5:
                    continue
                x, y = -w / 2 + w * (i + 0.5) / (n // rows), -0.014 + 0.028 * j
                a.lathe("clear", [(0, 0.005), (0.005, 0.0065), (0.0068, 0.011), (0.0068, 0.088)], (x, y, 0), n=10, node=node, texel=0.5)
                a.lathe(("red", "orange", "blue")[(i + j) % 3], [(0, 0.0065), (0.0058, 0.012), (0.0058, 0.030 + 0.012 * ((i * 5 + j) % 3)), (0, 0.030 + 0.012 * ((i * 5 + j) % 3))], (x, y, 0), n=8, node=node, texel=0.4)
                a.lathe(("red", "blue", "green", "yellow")[(i + 2 * j) % 4], [(0, 0.084), (0.0082, 0.084), (0.0082, 0.098), (0.006, 0.100), (0, 0.100)], (x, y, 0), n=10, node=node, texel=0.5)


@prop("sample_rack", limit=1024, density=1400, views={"detail": dict(az=-25, el=22, fov=30, at=(0, 0, 0.11), dist=0.62)})
def sample_rack(a):
    """HELIX culture rack: two tiers of capped tubes over a lit strip, bar-coded carriers, one spilled cap."""
    a.mat("body", plastic("8f9693", 0.40, wear=0.4, dirt=0.45, texture=0.4))
    a.mat("fluid", glow("86b84a", 0.35))
    W = 0.375
    K.tub(a, "body", [(W, 0.136, 0.014, 0.0), (W + 0.004, 0.140, 0.016, 0.004), (W + 0.004, 0.140, 0.016, 0.018), (W - 0.004, 0.132, 0.013, 0.023)], n=4)
    for s in (-1, 1):
        P.prism(a, "body", [(-0.062, 0.02), (0.062, 0.02), (0.062, 0.162), (0.050, 0.174), (0.006, 0.174), (-0.062, 0.102)], s * 0.184 - 0.0045, s * 0.184 + 0.0045, r=0.002, seg=2)
        a.add(geo.plate(geo.rrect(0.050, 0.018, 0.009), 0.0015), "void", (s * 0.1889, 0.022, 0.146), geo.aim((s, 0, 0)))
    tiers = ((-0.034, 0.023, 0.076, 8), (0.030, 0.023, 0.140, 8))
    for k, (y, z0, z1, n) in enumerate(tiers):
        holes = [geo.circle(0.0105, 12, at=(-0.156 + 0.0446 * i, 0)) for i in range(n)]
        a.add(geo.plate(geo.rrect(0.356, 0.046, 0.003), 0.004, holes, 0.0008), "body", (0, y, z1), geo.aim(U, B))
        a.add(geo.plate(geo.rrect(0.356, 0.046, 0.003), 0.004, holes, 0.0008), "body", (0, y, z1 - 0.030), geo.aim(U, B))
        for i in range(n):
            x = -0.156 + 0.0446 * i
            if (i + 3 * k) % 8 == 6:
                continue
            lit = (i * 5 + k) % 4 == 1
            b = z1 - 0.048
            a.lathe("clear", [(0, b), (0.006, b + 0.0015), (0.0092, b + 0.008), (0.0092, z1 + 0.030)], (x, y, 0), n=14)
            a.lathe("fluid" if lit else ("red", "ivory", "blue")[i % 3], [(0, b + 0.002), (0.0082, b + 0.009), (0.0082, b + 0.030 + 0.006 * (i % 3)), (0, b + 0.030 + 0.006 * (i % 3))], (x, y, 0), n=12)
            a.lathe(("red", "green", "blue", "yellow")[(i + k) % 4], [(0, z1 + 0.026), (0.0118, z1 + 0.026), (0.0122, z1 + 0.029), (0.0118, z1 + 0.046), (0.009, z1 + 0.049), (0, z1 + 0.049)], (x, y, 0), n=16)
            for g in range(8):
                t = g * math.pi / 4
                a.box(("red", "green", "blue", "yellow")[(i + k) % 4], (0.0012, 0.0014, 0.014), (x + 0.0121 * math.cos(t), y + 0.0121 * math.sin(t), z1 + 0.0375), (0, 0, math.degrees(t)), r=0, seg=1, texel=0.4)
            a.lathe("paper", [(0.0095, z1 + 0.003), (0.0095, z1 + 0.023)], (x, y, 0), n=12)
    # One tube stands proud, with a tall stopper to the recorded height.
    a.lathe("clear", [(0, 0.11), (0.0092, 0.115), (0.0092, 0.196)], (0.156, 0.030, 0), n=14)
    a.lathe("yellow", [(0, 0.192), (0.0118, 0.192), (0.0122, 0.195), (0.0118, 0.216), (0.009, 0.2195), (0, 0.2195)], (0.156, 0.030, 0), n=16)
    a.lathe("fluid", [(0, 0.112), (0.0082, 0.117), (0.0082, 0.158), (0, 0.158)], (0.156, 0.030, 0), n=12)
    bars = [["box", 6 + sum((3 * ((j * 7) % 4) + 2.2) for j in range(i)), 5, 1.2 + 0.8 * ((i * 3) % 3), 14, "202020"] for i in range(11)]
    a.sheet(150, 24, bars + [["text", 88, 8, "HELIX CULTURE 7-B", 7, "202020", "cond", "lm", 0.2], ["text", 88, 18, "KEEP BELOW 8 C", 6, "8e2a20", "cond", "lm", 0.2]], (-0.06, -0.0702, 0.0110), (0.10, 0.016), bg="c4c5bb")


@prop("decon_shower", views={"front": dict(az=-32, el=14), "detail": dict(az=-20, el=2, fov=42, at=(0.5, 0, 1.7), dist=2.6)}, density=260)
def decon_shower(a):
    """Walk-through decontamination frame: steel posts, coated side sheets, spray rings, drain mats."""
    a.mat("post", painted("a5a79e", wear=0.55, rust=0.6, rough=0.45, dirt=0.55, splash=0.10))
    a.mat("sheet", film("8f8a4c", 0.40, 0.7, 0.5, 0.35))
    a.mat("pipe", plastic("7d2a20", 0.42, wear=0.4, dirt=0.5))
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 1.020, sy * 1.020
            a.slab("post", x - 0.026, x + 0.026, y - 0.026, y + 0.026, 0.008, 2.380, 0.004)
            a.slab("post", x - 0.030, x + 0.030, y - 0.030, y + 0.030, 0.0, 0.008, 0.001)
        for z in (2.355, 0.10, 1.20):
            a.bar("post", (sx * 1.020, -0.995, z), (sx * 1.020, 0.995, z), 0.034, 0.040, 0.003)
        a.slab("post", sx * 1.020 - 0.020, sx * 1.020 + 0.020, -0.018, 0.018, 0.12, 2.335, 0.003)
        # Coated sheet laced inside the frame, sagging between ties.
        rows = []
        for i in range(17):
            z = 0.06 + 2.26 * i / 16
            row = []
            for k in range(33):
                y = -0.985 + 1.97 * k / 32
                tie = abs(math.sin((y + 0.985) / 1.97 * math.pi * 6))
                f = 0.022 * noise.noise(V((y * 2.2, z * 1.4, sx * 3))) + 0.010 * noise.noise(V((y * 7, z * 2.5, sx)))
                row.append((sx * (0.972 + f), y, z - (0.030 * tie if i == 0 else 0) + (0 if i < 16 else -0.028 * tie)))
            rows.append(row)
        ob = geo.grid_skin(rows, False)
        geo.modify(ob, ("SOLIDIFY", {"thickness": 0.002, "offset": 0}))
        a.add(geo.smooth(ob, 70), "sheet")
        for k in range(7):
            y = -0.985 + 1.97 * k / 6
            y = max(-0.96, min(0.96, y))
            for z0 in (2.318, 0.066):
                a.lathe("brass", [(0.006, 0), (0.012, 0), (0.012, 0.002), (0.006, 0.002)], (sx * 0.968, y, z0 - 0.02 if z0 > 1 else z0 + 0.02), (-sx, 0, 0), 14)
            a.tube("white", [(sx * 0.970, y, 2.298), (sx * 0.998, y - 0.012, 2.335), (sx * 1.020, y, 2.381), (sx * 1.042, y + 0.012, 2.335), (sx * 0.990, y + 0.008, 2.300)], 0.0035, 6)
        # Riser and spray arms.
        a.tube("pipe", geo.fillet([(sx * 0.915, 0.10, 0.16), (sx * 0.915, 0.10, 2.30), (0.0, 0.10, 2.30)], 0.10, 6), 0.0165, 12)
        for z in (0.45, 0.95, 1.45, 1.90):
            a.lathe("brass", [(0, 0), (0.013, 0), (0.013, 0.016), (0.020, 0.020), (0.022, 0.034), (0.017, 0.038), (0, 0.036)], (sx * 0.900, 0.10, z), (-sx, 0, -0.15), 14)
            a.box("post", (0.06, 0.034, 0.030), (sx * 0.938, 0.10, z + 0.10), r=0.004)
    for y in (-1.020, 1.020):
        a.bar("post", (-0.995, y, 2.360), (0.995, y, 2.360), 0.040, 0.040, 0.003)
    for x in (-0.48, 0.48):
        a.lathe("chrome", [(0, 0), (0.012, 0), (0.014, 0.05), (0.034, 0.072), (0.085, 0.085), (0.088, 0.094), (0.082, 0.098), (0, 0.098)], (x, 0.10, 2.286), (0, 0, -1), 28)
    a.tube("chrome", geo.fillet([(0.0, 0.10, 2.30), (0.0, 0.10, 2.415), (0.0, -0.98, 2.415)], 0.04, 5), 0.0140, 12)
    P.gate_valve(a, "brass", (0.915, 0.10, 1.200), U, (0, -1, 0), 0.018, "red")
    hw.cable(a, "rubber", [(-0.915, 0.10, 0.17), (-0.90, 0.02, 0.05), (-0.82, -0.25, 0.022), (-0.86, -0.60, 0.022), (-0.94, -0.92, 0.024), (-0.98, -1.03, 0.030)], 0.0165, 10, 8)
    # Drain mats: low enough to walk over.
    for k in range(2):
        y = -0.46 + 0.92 * k
        a.slab("rubber", -0.760, 0.760, y - 0.445, y + 0.445, 0.0, 0.010, 0.003)
        for i in range(16):
            x = -0.72 + 0.096 * i
            a.slab("rubber", x - 0.012, x + 0.012, y - 0.430, y + 0.430, 0.0095, 0.0175, 0.002, texel=0.8)
    a.add(geo.plate(geo.rrect(1.30, 0.17, 0.008), 0.004), "post", (0, -1.0435, 2.262), geo.aim(F))
    a.sheet(1300, 170, [["box", 0, 0, 1300, 170, "a08324"], ["box", 14, 14, 1272, 142, "a08324", "1d1b17", 5], ["text", 650, 86, "DECONTAMINATION  -  60 SECONDS  -  ARMS RAISED", 56, "1d1b17", "cond", "mm", 2.0]], (0, -1.0460, 2.262), (1.29, 0.162), wear=0.34)
