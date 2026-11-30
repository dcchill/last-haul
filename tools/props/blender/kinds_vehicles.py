"""Wave 3: vehicles. All are drawn nose at -z; catalog vehicles are turned to point +x at the end."""
import math

from mathutils import Vector

import kinds_pilot


# ---------------------------------------------------------------- helpers

def remap(m, table):
    """Swap materials on a finished model: every extra one costs a draw call."""
    for p in m.parts:
        p.faces = [(pts, table.get(mat, mat), wear) for pts, mat, wear in p.faces]


def turn(m):
    """Point a vehicle drawn along -z down +x instead."""
    def r(v):
        return Vector((-v[2], v[1], v[0]))
    for p in m.parts:
        p.faces = [([r(q) for q in pts], mat, wear) for pts, mat, wear in p.faces]
        p.pivot = r(p.pivot)
        p.prims = [(Vector(map(min, r(a), r(b))), Vector(map(max, r(a), r(b)))) for a, b in p.prims]
        if p.open:
            p.open = dict(axis=list(r(p.open["axis"])), deg=p.open["deg"], slide=list(r(p.open["slide"])))
    m.empties = [(n, tuple(r(q))) for n, q in m.empties]


def arch(z, y, rad, bottom):
    """Wheel arch from rear to front as (z, y), cut off at the sill."""
    a0 = math.degrees(math.asin(max(min((bottom - y) / rad, 1), -1)))
    n = 5
    ang = [a0 + (180 - 2 * a0) * i / n for i in range(n + 1)]
    return [(z + math.cos(math.radians(a)) * rad, y + math.sin(math.radians(a)) * rad) for a in ang][::-1]


def hull(b, paint, nose, axles, wy, rad, sill, tail, width, ch=0.04, dark="polymer"):
    """Lower body: nose outline, a sill with wheel arches, tail outline. Dark wells behind the arches."""
    prof = list(nose)
    for z in axles:
        prof += arch(z, wy, rad, sill)
    b.extrude(paint, prof + list(tail), width, "x", ch)
    for z in axles:
        b.box(dark, (0, wy + rad * 0.45, z), (width - 0.32, rad * 1.1, rad * 2.1), skip="-y")


def glasshouse(b, paint, glass, lo, hi, posts, edge=0.06, rear=True, crown=0.04, back="polymer", blank=()):
    """Cabin above the waistline. lo and hi: dict f, r (z), x (half width), yf, yr. posts: (z at the
    waist, z at the roof) between side windows. blank: side windows filled with bodywork."""
    def c(d, s, e):
        return (s * d["x"], d["y" + e], d[e])
    b.pane(paint, glass, [c(lo, -1, "f"), c(lo, 1, "f"), c(hi, 1, "f"), c(hi, -1, "f")], (0, 0.4, -1), edge, 0.016, back)
    back_face = [c(lo, -1, "r"), c(lo, 1, "r"), c(hi, 1, "r"), c(hi, -1, "r")]
    if rear:
        b.pane(paint, glass, back_face, (0, 0.2, 1), edge, 0.016, back)
    else:
        b.quad(paint, back_face, (0, 0.1, 1))
    for s in (-1, 1):
        cols = [(c(lo, s, "f"), c(hi, s, "f"))]
        for zl, zh in posts:
            kl = (zl - lo["f"]) / (lo["r"] - lo["f"])
            kh = (zh - hi["f"]) / (hi["r"] - hi["f"])
            cols.append(((s * lo["x"], lo["yf"] + (lo["yr"] - lo["yf"]) * kl, zl), (s * hi["x"], hi["yf"] + (hi["yr"] - hi["yf"]) * kh, zh)))
        cols.append((c(lo, s, "r"), c(hi, s, "r")))
        for i in range(len(cols) - 1):
            q = [cols[i][0], cols[i + 1][0], cols[i + 1][1], cols[i][1]]
            if i in blank:
                b.quad(paint, q, (s, 0.2, 0))
            else:
                b.pane(paint, glass, q, (s, 0.2, 0), edge, 0.014, back)
    roof = [c(hi, 1, "f"), c(hi, 1, "r"), c(hi, -1, "r"), c(hi, -1, "f")]
    d = 0.1
    top = [(hi["x"] - d, hi["yf"] + crown, hi["f"] + d), (hi["x"] - d, hi["yr"] + crown, hi["r"] - d),
           (-hi["x"] + d, hi["yr"] + crown, hi["r"] - d), (-hi["x"] + d, hi["yf"] + crown, hi["f"] + d)]
    for i in range(4):
        j = (i + 1) % 4
        b.quad(paint, [roof[i], roof[j], top[j], top[i]], (0, 1, 0), 0.8)
    b.quad(paint, top, (0, 1, 0))


def seam(b, mat, x, z, y0, y1, w=0.014):
    """Upright shut line on a side panel; x carries the side."""
    b.quad(mat, [(x, y0, z - w / 2), (x, y0, z + w / 2), (x, y1, z + w / 2), (x, y1, z - w / 2)], (x, 0, 0))


def rail(b, mat, x, y, z0, z1, h=0.014):
    b.quad(mat, [(x, y - h / 2, z0), (x, y - h / 2, z1), (x, y + h / 2, z1), (x, y + h / 2, z0)], (x, 0, 0))


def wheels(m, x, axles, y, r, w, rim="steel", nut="steel_dark", spokes=5):
    names = ["F", "B"] if len(axles) == 2 else ["F", "B", "R"]
    for n, z in zip(names, axles):
        for s, side in ((-1, "L"), (1, "R")):
            p = m.part("Wheel_" + n + side, (s * x, y, z))
            p.wheel((s * x, y, z), r, w, s, 10, rim, spokes, nut)
            m.empty("WheelPoint_" + n + side, (s * x, y, z))


def loft(b, mat, rings, caps="ab", wear=0.0):
    """Skin through outlines of equal length, given as lists of 3D points."""
    f = []
    for k in range(len(rings) - 1):
        p, q = [Vector(v) for v in rings[k]], [Vector(v) for v in rings[k + 1]]
        c = (sum(p, Vector()) + sum(q, Vector())) / (len(p) * 2)
        for i in range(len(p)):
            j = (i + 1) % len(p)
            quad = [p[i], p[j], q[j], q[i]]
            f.append((b._toward(quad, sum(quad, Vector()) / 4 - c), mat, wear))
    c0 = sum((Vector(v) for v in rings[0]), Vector()) / len(rings[0])
    c1 = sum((Vector(v) for v in rings[-1]), Vector()) / len(rings[-1])
    if "a" in caps:
        f.append((b._toward([Vector(v) for v in rings[0]], c0 - c1), mat, 0.0))
    if "b" in caps:
        f.append((b._toward([Vector(v) for v in rings[-1]], c1 - c0), mat, 0.0))
    b._emit(f)


def ellipse(z, cx, cy, rx, ry, n=10):
    return [(cx + math.cos((i + 0.5) * math.tau / n) * rx, cy + math.sin((i + 0.5) * math.tau / n) * ry, z) for i in range(n)]


def hoop(b, mat, c, r, thick, w, sides=14, ch=0.0):
    """Ring standing in the y-z plane, outer radius r."""
    def ring(x, rad):
        return [Vector((c[0] + x, c[1] + math.sin(t) * rad, c[2] + math.cos(t) * rad))
                for t in ((i + 0.5) * math.tau / sides for i in range(sides))]
    prof = [(-w / 2, r - thick), (-w / 2, r - ch), (0, r), (w / 2, r - ch), (w / 2, r - thick)] if ch else \
        [(-w / 2, r - thick), (-w / 2, r), (w / 2, r), (w / 2, r - thick)]
    rings = [ring(*p) for p in prof]
    f = []
    for k in range(len(prof)):
        l = (k + 1) % len(prof)
        dx, dr = prof[l][0] - prof[k][0], prof[l][1] - prof[k][1]
        for i in range(sides):
            j = (i + 1) % sides
            q = [rings[k][i], rings[k][j], rings[l][j], rings[l][i]]
            rad = (rings[k][i] + rings[k][j]) / 2 - Vector(c)
            rad.x = 0
            f.append((b._toward(q, rad.normalized() * dx + Vector((-dr, 0, 0))), mat, 0.3 if ch and 0 < k < 3 else 0.0))
    b._emit(f)


def spokes(b, mat, c, r, n, t):
    for i in range(n):
        with b.at(c, (i * 360 / n, 0, 0)):
            b.box(mat, (0, r / 2, 0), (t, r, t), skip="+y -y")


# ---------------------------------------------------------------- sedans

SEDAN = {"polymer": "rubber", "steel_dark": "rubber", "plastic_yellow": "light_amber", "plastic_red": "rust",
         "plastic_white": "chrome", "paper": "chrome"}


def sedan(paint, table=()):
    def draw(m):
        kinds_pilot.sedan(m, paint)
        remap(m, dict(SEDAN, **dict(table)))
    return draw


def police_car(m):
    kinds_pilot.sedan(m, "police_blue")
    remap(m, {"polymer": "metal_black", "steel_dark": "metal_black", "plastic_yellow": "light_amber", "plastic_red": "light_red",
              "plastic_white": "chrome", "paper": "paint_white"})
    b = m.body
    for s in (-1, 1):
        # White doors, split by the shut lines, and a push bar
        for z0, z1 in ((-0.73, 0.35), (0.37, 0.96)):
            b.quad("paint_white", [(s * 0.863, 0.60, z0), (s * 0.863, 0.60, z1), (s * 0.863, 0.865, z1), (s * 0.863, 0.865, z0)], (s, 0, 0))
        b.box("metal_black", (s * 0.4, 0.55, -2.235), (0.05, 0.4, 0.03))
        b.box("metal_black", (s * 0.52, 1.39, 0.4), (0.06, 0.05, 0.1))
    b.box("metal_black", (0, 0.72, -2.235), (0.86, 0.05, 0.03))
    b.box("metal_black", (0, 1.415, 0.4), (1.2, 0.05, 0.26), 0.01)
    b.box("light_red", (0.33, 1.48, 0.4), (0.5, 0.1, 0.22), 0.025)
    b.box("plastic_blue", (-0.33, 1.48, 0.4), (0.5, 0.1, 0.22), 0.025)
    b.box("metal_black", (0, 1.475, 0.4), (0.16, 0.08, 0.2), 0.01)


# ---------------------------------------------------------------- work vehicles

def ambulance(m):
    b, w, d = m.body, "metal_white", "steel_dark"
    AX = (-1.7, 1.6)
    # Patient box with a cavity, and the skirt below it with the rear arch
    b.shell(w, "polymer", (0, 1.71, 0.6), (2.1, 1.58, 3.6), "+z", (0.06, 0.1), 0.045, 3.0)
    hull(b, w, [(-1.2, 0.95), (-1.2, 0.36)], [AX[1]], 0.38, 0.47, 0.36, [(2.36, 0.36), (2.36, 0.95)], 2.04, 0.02)
    hull(b, w, [(-2.5, 0.42)], [AX[0]], 0.38, 0.47, 0.36, [(-1.2, 0.36), (-1.2, 1.28), (-2.1, 1.22), (-2.42, 1.08), (-2.52, 0.8)], 1.96, 0.05)
    glasshouse(b, w, "glass_dirty", dict(f=-2.14, r=-1.16, x=0.95, yf=1.2, yr=1.26), dict(f=-1.56, r=-1.16, x=0.84, yf=1.96, yr=2.0),
               [], 0.07, False)
    b.box(d, (0, 0.34, 0.2), (1.5, 0.16, 4.6))
    b.box(d, (0, 0.44, -2.56), (1.9, 0.2, 0.2), 0.04)
    b.box(d, (0, 0.40, 2.44), (2.0, 0.1, 0.24), 0.02)
    b.box("polymer", (0, 0.84, -2.51), (0.9, 0.22, 0.04), 0.01)
    for k in range(3):
        b.box(d, (0, 0.78 + k * 0.06, -2.535), (0.8, 0.02, 0.02), skip="+z")
    for s in (-1, 1):
        b.box("polymer", (s * 0.72, 0.84, -2.5), (0.4, 0.2, 0.05), 0.02)
        b.box("light_amber", (s * 0.72, 0.84, -2.53), (0.3, 0.13, 0.02), skip="+z")
        # Red band round the sides, cross on the box
        for z0, z1 in ((-1.1, 2.32),):
            b.quad("medical_red", [(s * 1.054, 1.2, z0), (s * 1.054, 1.2, z1), (s * 1.054, 1.38, z1), (s * 1.054, 1.38, z0)], (s, 0, 0))
        rail(b, "medical_red", s * 0.984, 1.02, -2.06, -1.26, 0.12)
        b.box("medical_red", (s * 1.054, 2.0, 0.6), (0.014, 0.5, 0.15))
        b.box("medical_red", (s * 1.054, 2.0, 0.6), (0.012, 0.15, 0.5))
        seam(b, d, s * 0.984, -1.95, 0.9, 1.15)
        seam(b, d, s * 0.984, -1.24, 0.5, 1.2)
        b.box("polymer", (s * 0.985, 1.1, -1.36), (0.03, 0.035, 0.14), 0.008)
        b.box("polymer", (s * 0.99, 1.42, -1.98), (0.13, 0.24, 0.07), 0.02)
        b.box(d, (s * 0.96, 1.3, -1.98), (0.05, 0.06, 0.05))
        b.box("polymer", (s * 1.05, 2.42, -1.0), (0.03, 0.08, 0.2))
        b.box("light_amber" if s < 0 else "light_red", (s * 0.6, 2.535, -0.98), (0.5, 0.07, 0.2), 0.02)
        b.box("light_red", (s * 0.97, 0.72, 2.365), (0.07, 0.16, 0.02))
    b.box("polymer", (0, 2.51, -0.98), (1.8, 0.04, 0.26), 0.01)
    seam(b, d, 1.056, 0.0, 1.0, 2.3)
    seam(b, d, 1.056, -0.9, 1.0, 2.3)
    b.box("polymer", (1.06, 1.5, -0.12), (0.03, 0.14, 0.04), 0.008)
    # Inside: stretcher and lockers
    b.box(w, (-0.72, 1.28, 1.1), (0.42, 0.56, 2.2), 0.01, skip="-y -x")
    b.box(d, (0.3, 1.25, 1.2), (0.5, 0.06, 1.9))
    b.box(w, (0.3, 1.33, 1.2), (0.54, 0.12, 1.9), 0.03)
    for z in (0.5, 1.9):
        b.box(d, (0.3, 1.1, z), (0.4, 0.3, 0.05))

    def door(p, hand):
        # drawn from the hinge towards +x * hand, outer face at +z
        p.box(w, (hand * 0.4, 0, 0.02), (0.8, 1.48, 0.05), 0.014)
        p.box("glass_dirty", (hand * 0.4, 0.45, 0.02), (0.5, 0.46, 0.066))
        p.box("medical_red", (hand * 0.4, -0.27, 0.02), (0.78, 0.18, 0.06))
        p.box("polymer", (hand * 0.7, -0.5, 0.05), (0.05, 0.2, 0.03), 0.008)
    with b.at((1.0, 1.71, 2.41), (0, -24, 0)):
        door(b, 1)
    p = m.part("DoorL", (-1.0, 1.71, 2.41)).swing((0, 1, 0), -115)
    with p.at((-1.0, 1.71, 2.41)):
        door(p, 1)
    wheels(m, 0.94, AX, 0.38, 0.38, 0.26, d, "polymer")
    m.empty("Driver_Point", (-0.4, 1.5, -1.5))


def truck_box(m):
    b, w, o, d = m.body, "metal_white", "metal_olive", "steel_dark"
    AX = (-2.6, 2.0, 3.0)
    b.shell(w, d, (0, 2.04, 0.98), (2.4, 2.72, 5.46), "+z", 0.07, 0.04)
    # Ribs down the cargo box and its rails
    for s in (-1, 1):
        for k in range(8):
            b.box(w, (s * 1.205, 2.06, -1.4 + k * 0.68), (0.02, 2.4, 0.07), skip="-x" if s > 0 else "+x")
        b.box(d, (s * 1.2, 0.74, 0.98), (0.04, 0.1, 5.4))
        b.box("rust", (s * 1.213, 1.3, 1.7), (0.012, 0.5, 0.55))
        b.box(d, (s * 0.45, 0.58, 0.3), (0.12, 0.24, 6.8))
        # Side guard and mudflaps
        b.box(d, (s * 1.08, 0.6, 0.3), (0.04, 0.1, 2.3))
        for z in (-0.6, 1.2):
            b.box(d, (s * 1.08, 0.68, z), (0.04, 0.2, 0.06))
        b.box("rubber", (s * 0.98, 0.42, 3.6), (0.42, 0.5, 0.02))
    # Cab over the front axle
    hull(b, o, [(-3.84, 1.5), (-3.9, 1.1), (-3.9, 0.5)], [AX[0]], 0.5, 0.62, 0.5, [(-1.8, 0.5), (-1.8, 1.55)], 2.24, 0.05, "rubber")
    glasshouse(b, o, "glass_dirty", dict(f=-3.82, r=-1.82, x=1.1, yf=1.5, yr=1.54), dict(f=-3.5, r=-1.82, x=1.0, yf=2.36, yr=2.4),
               [(-2.5, -2.5)], 0.08, False, 0.05, "rubber", (1,))
    b.box(d, (0, 0.62, -3.92), (2.26, 0.3, 0.2), 0.04)
    b.box(d, (0, 1.12, -3.905), (1.2, 0.4, 0.04), 0.01)
    for k in range(4):
        b.box(o, (0, 0.98 + k * 0.09, -3.93), (1.1, 0.03, 0.02), skip="+z")
    for s in (-1, 1):
        b.box(d, (s * 0.86, 1.1, -3.905), (0.36, 0.26, 0.05), 0.015)
        b.box("glass_dirty", (s * 0.86, 1.1, -3.935), (0.26, 0.17, 0.016), skip="+z")
        b.box("rust", (s * 1.08, 1.1, -3.9), (0.08, 0.18, 0.04))
        seam(b, d, s * 1.124, -3.3, 0.9, 1.48)
        seam(b, d, s * 1.124, -1.95, 0.7, 1.5)
        b.box(d, (s * 1.12, 1.36, -2.1), (0.03, 0.035, 0.16), 0.008)
        b.box(d, (s * 1.17, 1.85, -3.6), (0.08, 0.5, 0.16), 0.02)
        b.box(d, (s * 1.1, 1.62, -3.62), (0.16, 0.05, 0.05))
        b.box(d, (s * 1.05, 0.42, -1.9), (0.2, 0.06, 0.4))
    b.box(w, (0, 2.72, -1.95), (1.9, 0.5, 0.5), 0.12)
    # Fuel tank and battery box
    b.tube(d, (-0.86, 0.66, -0.9), (-0.86, 0.66, 0.2), 0.24, sides=8, ch=0.03)
    b.box(d, (0.86, 0.66, -0.4), (0.4, 0.4, 0.8), 0.02)
    b.tube("rust", (0.53, 0.44, -0.8), (0.53, 0.44, 1.0), 0.05, sides=6)
    b.box(d, (0, 0.6, 3.62), (2.2, 0.14, 0.12), 0.02)
    for s, name in ((-1, "DoorL"), (1, "DoorR")):
        p = m.part(name, (s * 1.16, 2.04, 3.7)).swing((0, 1, 0), s * (105 if s < 0 else 78))
        p.box(w, (s * 0.583, 2.04, 3.725), (1.15, 2.6, 0.05), 0.012)
        p.tube(d, (s * 0.25, 0.8, 3.76), (s * 0.25, 3.3, 3.76), 0.018, sides=5)
        p.box(d, (s * 0.3, 1.5, 3.765), (0.2, 0.05, 0.024))
        for y in (1.0, 2.04, 3.1):
            p.box(d, (s * 1.06, y, 3.752), (0.22, 0.06, 0.012))
        p.box("rust", (s * 0.8, 0.86, 3.752), (0.5, 0.14, 0.008))
    wheels(m, 1.0, AX, 0.5, 0.5, 0.32, d, "rust")
    for s in (-1, 1):
        b.tube("rubber", (s * 0.56, 0.5, 2.0), (s * 0.8, 0.5, 2.0), 0.48, sides=10)
        b.tube("rubber", (s * 0.56, 0.5, 3.0), (s * 0.8, 0.5, 3.0), 0.48, sides=10)
    m.empty("Driver_Point", (-0.5, 2.0, -2.8))


def bus(m):
    b, w, d = m.body, "metal_white", "steel_dark"
    AX = (-3.6, 3.4)
    hull(b, w, [(-5.42, 1.5), (-5.48, 1.2), (-5.46, 0.42)], AX, 0.5, 0.66, 0.42, [(5.42, 0.42), (5.46, 0.6), (5.44, 1.5)], 2.5, 0.05, "rubber")
    # Window band: one pane per bay, with the pillars between them
    n = 8
    z0, z1 = -5.38, 5.42
    for s in (-1, 1):
        for i in range(n):
            a, c = z0 + (z1 - z0) * i / n, z0 + (z1 - z0) * (i + 1) / n
            q = [(s * 1.24, 1.5, a), (s * 1.24, 1.5, c), (s * 1.19, 2.62, c), (s * 1.19, 2.62, a)]
            if s > 0 and i == 0:      # front door is drawn separately
                b.pane(w, "glass_dirty", q, (s, 0, 0), 0.05, 0.02, "screen_off")
            else:
                b.pane(w, "glass_dirty", q, (s, 0, 0), (0.08, 0.06, 0.16, 0.06), 0.02, "screen_off")
                if i % 2:
                    rail(b, w, s * 1.222, 1.95, a + 0.06, c - 0.06, 0.03)
        # Blue stripe in three runs, clear of the arches
        for a, c in ((-5.38, -4.3), (-2.9, 2.7), (4.1, 5.36)):
            b.quad("metal_blue", [(s * 1.254, 0.9, a), (s * 1.254, 0.9, c), (s * 1.254, 1.22, c), (s * 1.254, 1.22, a)], (s, 0, 0))
        rail(b, "metal_blue", s * 1.254, 1.32, -5.38, 5.36, 0.08)
        rail(b, d, s * 1.254, 0.48, -2.9, 2.7, 0.1)
        for k in range(5):
            seam(b, d, s * 1.254, -2.4 + k * 1.15, 0.5, 0.88)
        b.box("rust", (s * 1.25, 0.62, 2.2), (0.016, 0.2, 0.7))
        b.box(w, (s * 0.85, 0.96, -5.475), (0.5, 0.3, 0.05), 0.02)
        for k in (0, 0.2):
            b.box("glass_dirty", (s * (0.75 + k), 0.96, -5.505), (0.16, 0.16, 0.014), skip="+z")
        b.box("rust", (s * 1.05, 1.0, 5.45), (0.16, 0.4, 0.03))
        b.box(d, (s * 1.16, 2.2, -5.46), (0.16, 0.4, 0.1), 0.03)
        b.box(d, (s * 1.12, 2.5, -5.4), (0.05, 0.24, 0.08))
    # Roof: chamfered cap and two hatches
    b.extrude(w, [(-1.2, 2.6), (1.2, 2.6), (1.16, 2.86), (0.98, 3.02), (-0.98, 3.02), (-1.16, 2.86)], 10.84, "z", 0.06)
    for z in (-2.2, 2.4):
        b.box(w, (0, 3.045, z), (0.8, 0.07, 0.8), 0.02, skip="-y")
    b.box(w, (0, 3.06, 4.4), (1.6, 0.08, 1.2), 0.03, skip="-y")
    # Front: split windscreen, sign, bumper
    for s in (-1, 1):
        b.pane(w, "glass_dirty", [(0, 1.5, -5.42), (s * 1.24, 1.5, -5.42), (s * 1.19, 2.62, -5.36), (0, 2.62, -5.36)], (0, 0, -1), 0.05, 0.02, "screen_off")
        b.box("screen_off", (s * 0.6, 1.56, -5.43), (0.8, 0.02, 0.03), rot=(0, 0, s * 6))
    b.box(w, (0, 2.78, -5.42), (1.9, 0.34, 0.14), 0.03)
    b.box("screen_off", (0, 2.78, -5.492), (1.7, 0.24, 0.012), skip="+z")
    b.box(d, (0, 0.55, -5.46), (2.46, 0.26, 0.1), 0.03)
    b.box(d, (0, 0.96, -5.475), (0.9, 0.2, 0.02))
    b.box("metal_blue", (0, 1.32, -5.46), (2.3, 0.09, 0.04))
    # Back: window, engine grille, bumper
    b.pane(w, "glass_dirty", [(-1.24, 1.5, 5.42), (1.24, 1.5, 5.42), (1.19, 2.62, 5.42), (-1.19, 2.62, 5.42)], (0, 0, 1), (0.24, 0.24, 0.16, 0.24), 0.02, "screen_off")
    b.box(d, (0, 1.0, 5.45), (1.5, 0.5, 0.03), 0.01)
    for k in range(5):
        b.box("screen_off", (0, 0.82 + k * 0.09, 5.468), (1.4, 0.03, 0.012), skip="-z")
    b.box(d, (0, 0.55, 5.45), (2.46, 0.24, 0.1), 0.03)
    # Folding door by the front wheel
    for k in (0, 1):
        z = -5.02 + k * 0.42
        b.box(w, (1.252, 0.98, z), (0.03, 1.02, 0.4), 0.008)
        b.box("glass_dirty", (1.262, 1.05, z), (0.018, 0.72, 0.26))
    b.box(d, (0, 0.42, 0), (2.1, 0.2, 10.0))
    wheels(m, 1.08, AX, 0.5, 0.5, 0.3, d, "screen_off")
    m.empty("Driver_Point", (-0.7, 2.0, -4.8))


def forklift(m):
    b, y, d, k_ = m.body, "metal_yellow", "steel_dark", "polymer"
    # Chassis: counterweight at the back, stepped floor in front
    b.extrude(y, [(-0.42, 0.22), (0.62, 0.22), (1.02, 0.34), (1.08, 0.62), (1.02, 1.0), (0.82, 1.14), (0.22, 1.14), (0.14, 0.62), (-0.32, 0.56), (-0.42, 0.7)], 1.06, "x", 0.05)
    b.box(d, (0, 0.575, -0.1), (0.84, 0.03, 0.44))
    b.box(k_, (0, 0.8, 1.06), (0.6, 0.2, 0.05), 0.01)
    for k in range(3):
        b.box(d, (0, 0.74 + k * 0.06, 1.086), (0.5, 0.02, 0.014), skip="-z")
    for s in (-1, 1):
        b.box(d, (s * 0.55, 0.4, 0.2), (0.12, 0.06, 0.4))
        for q in range(3):
            b.box(k_, (s * 0.531, 0.8, 0.45 + q * 0.14), (0.012, 0.2, 0.06))
        # Overhead guard: two posts each side and the roof rails
        b.box(y, (s * 0.49, 1.35, 0.78), (0.07, 1.66, 0.08), 0.012, rot=(-4, 0, 0))
        b.box(y, (s * 0.49, 1.4, -0.36), (0.07, 1.62, 0.07), 0.012)
        b.box(y, (s * 0.49, 2.185, 0.17), (0.07, 0.07, 1.2), 0.012)
        # Mast: outer channel, inner channel, chain, fork
        b.box(d, (s * 0.4, 1.12, -0.5), (0.09, 2.14, 0.13), 0.012)
        b.box(d, (s * 0.3, 1.1, -0.52), (0.07, 2.04, 0.08))
        b.box(d, (s * 0.1, 1.1, -0.5), (0.03, 1.9, 0.02))
        b.box(d, (s * 0.3, 0.36, -0.665), (0.12, 0.62, 0.05), 0.008)
        b.box(y, (s * 0.46, 2.0, -0.4), (0.06, 0.14, 0.14))
        b.tube(d, (s * 0.46, 0.5, -0.05), (s * 0.44, 1.0, -0.42), 0.04, sides=6)
        # Head lamps
        b.box(k_, (s * 0.49, 1.9, -0.43), (0.12, 0.12, 0.08), 0.02)
    for s in (-1, 1):
        with b.at((s * 0.3, 0, 0)):
            b.extrude(d, [(-0.64, 0.06), (-1.55, 0.085), (-1.55, 0.1), (-0.64, 0.13)], 0.12, "x", 0.006)
    for z in (-0.36, -0.12, 0.12, 0.36, 0.6, 0.72):
        b.box(y, (0, 2.2, z), (0.94, 0.04, 0.05))
    for yy in (0.2, 0.58):
        b.box(d, (0, yy, -0.6), (0.92, 0.09, 0.13), 0.01)
    for yy in (0.25, 1.15, 2.12):
        b.box(d, (0, yy, -0.52), (0.8, 0.07, 0.1))
    # Load backrest
    for q in range(5):
        b.box(d, (-0.4 + q * 0.2, 0.9, -0.63), (0.03, 0.6, 0.025))
    b.box(d, (0, 1.2, -0.63), (0.86, 0.04, 0.03))
    b.tube(d, (0, 0.25, -0.46), (0, 1.5, -0.46), 0.045, sides=8)
    # Seat, wheel, levers, gas bottle behind
    b.box(k_, (0, 1.19, 0.44), (0.5, 0.12, 0.44), 0.04)
    b.box(k_, (0, 1.48, 0.66), (0.46, 0.5, 0.1), 0.04, rot=(8, 0, 0))
    b.box(k_, (0, 0.82, -0.28), (0.6, 0.54, 0.14), 0.03)
    b.tube(d, (0, 1.0, -0.22), (0, 1.22, -0.02), 0.025, sides=6)
    with b.at((0, 1.22, -0.02), (0, 0, 0)):
        b.tube(k_, (0, -0.01, -0.01), (0, 0.016, 0.014), 0.16, sides=10)
    for q in range(3):
        b.tube(d, (0.14 + q * 0.07, 1.06, -0.28), (0.14 + q * 0.07, 1.24, -0.2), 0.012, sides=4)
        b.box(k_, (0.14 + q * 0.07, 1.25, -0.195), (0.03, 0.04, 0.03))
    b.tube(d, (-0.36, 1.28, 0.88), (0.36, 1.28, 0.88), 0.15, sides=8, ch=0.04)
    for x in (-0.22, 0.22):
        b.box(y, (x, 1.2, 0.88), (0.05, 0.34, 0.33), 0.01)
    for n, z, r in (("F", -0.2, 0.3), ("B", 0.72, 0.25)):
        for s, side in ((-1, "L"), (1, "R")):
            p = m.part("Wheel_" + n + side, (s * 0.54, r, z))
            p.wheel((s * 0.54, r, z), r, 0.2, s, 10, y, 5, d)
            m.empty("WheelPoint_" + n + side, (s * 0.54, r, z))
    m.empty("Driver_Point", (0, 1.9, 0.4))


def helicopter_wreck(m):
    b, o, d = m.body, "metal_olive", "steel_dark"

    def ring(z, w, y0, y1, k=0.3):
        h = y1 - y0
        return [(w, y0 + h * k, z), (w, y1 - h * k, z), (w * 0.62, y1, z), (-w * 0.62, y1, z),
                (-w, y1 - h * k, z), (-w, y0 + h * k, z), (-w * 0.62, y0, z), (w * 0.62, y0, z)]
    loft(b, o, [ring(-1.95, 1.0, 0.42, 2.1), ring(-1.2, 1.1, 0.32, 2.3), ring(1.6, 1.1, 0.32, 2.3), ring(2.5, 0.85, 0.7, 2.2), ring(3.1, 0.48, 1.2, 2.05)])
    # Nose: solid chin, glass above in four flat panes
    loft(b, o, [[(0.5, 0.75, -3.1), (-0.5, 0.75, -3.1), (-0.36, 0.5, -3.0), (0.36, 0.5, -3.0)],
                [(0.98, 1.15, -1.95), (-0.98, 1.15, -1.95), (-0.62, 0.42, -1.95), (0.62, 0.42, -1.95)]], "ab")
    top = [(-0.62, 2.1, -1.95), (0.62, 2.1, -1.95)]
    nose = [(-0.46, 1.1, -3.22), (0.46, 1.1, -3.22)]
    b.pane(o, "glass_dirty", [(-0.46, 1.1, -3.22), (0, 1.1, -3.26), (0, 2.1, -1.95), top[0]], (0, 1, -1), 0.05, 0.015, "char")
    b.pane(o, "glass_dirty", [(0, 1.1, -3.26), (0.46, 1.1, -3.22), top[1], (0, 2.1, -1.95)], (0, 1, -1), 0.05, 0.015, "char")
    for s in (-1, 1):
        b.pane(o, "glass_dirty", [(s * 0.46, 1.1, -3.22), (s * 0.98, 1.15, -1.95), (s * 1.0, 1.6, -1.95), (s * 0.62, 2.1, -1.95)], (s, 0.4, -0.3), 0.05, 0.012, "char")
        b.quad(o, [(s * 0.46, 1.1, -3.22), (s * 0.98, 1.15, -1.95), (s * 0.5, 0.75, -3.1)], (s, 0, -0.5))
        # Cabin doorway: burnt out on the right, sealed on the left
        b.quad("char", [(s * 1.104, 0.98, -0.4), (s * 1.104, 0.98, 1.3), (s * 1.104, 1.68, 1.3), (s * 1.104, 1.68, -0.4)], (s, 0, 0))
        b.box(o, (s * 1.1, 1.7, 0.45), (0.05, 0.06, 2.0), 0.01)
        b.box(o, (s * 1.1, 0.95, 0.45), (0.05, 0.06, 2.0), 0.01)
        if s < 0:
            b.box(o, (-1.115, 1.33, 0.5), (0.04, 0.7, 1.55), 0.015)
            b.box("glass_dirty", (-1.14, 1.4, 0.2), (0.014, 0.34, 0.5))
        b.box("medical_red", (s * 1.11, 1.33, 1.5), (0.014, 0.3, 0.1))
        b.box("medical_red", (s * 1.11, 1.33, 1.5), (0.012, 0.1, 0.3))
        # Skids: one bent under the wreck
        b.tube("metal_grey", (s * 1.12, 0.06, -1.5), (s * 1.12, 0.06, 2.0), 0.06, sides=6)
        b.tube("metal_grey", (s * 1.12, 0.06, -1.5), (s * 1.12, 0.22, -1.85), 0.06, 0.04, 6)
        for z in (-0.9, 1.3):
            b.tube("metal_grey", (s * 1.12, 0.06, z), (s * 0.7, 0.5, z), 0.045, sides=6)
        # Engine pods with scorched intakes
        b.tube(o, (s * 0.5, 2.34, 0.5), (s * 0.5, 2.3, 2.1), 0.26, 0.2, 8, ch=0.03)
        b.tube("char", (s * 0.5, 2.345, 0.47), (s * 0.5, 2.34, 0.52), 0.19, sides=8)
        b.tube("char", (s * 0.52, 2.3, 2.06), (s * 0.66, 2.3, 2.34), 0.15, 0.17, 8)
    # Scorching on the right flank and hull ribs
    b.quad("char", [(1.103, 1.02, 1.3), (1.103, 1.02, 1.58), (1.103, 1.5, 1.58), (1.103, 1.66, 1.3)], (1, 0, 0))
    b.box("metal_grey", (0, 0.34, 0.4), (1.1, 0.06, 2.6), 0.02)
    # Tail boom, fin, stabiliser and tail rotor
    loft(b, o, [ellipse(2.8, 0, 1.64, 0.48, 0.44, 8), ellipse(6.0, 0, 1.74, 0.32, 0.3, 8), ellipse(8.55, 0, 1.9, 0.18, 0.17, 8)])
    b.extrude(o, [(7.9, 1.9), (8.55, 1.75), (8.8, 2.0), (9.02, 3.2), (8.9, 3.46), (8.6, 3.46), (8.2, 2.5)], 0.12, "x", 0.02)
    b.box(o, (0, 1.95, 7.3), (1.7, 0.06, 0.5), 0.015)
    for s in (-1, 1):
        b.box(o, (s * 0.85, 2.0, 7.3), (0.05, 0.44, 0.56), 0.012)
    b.tube(d, (0.05, 3.1, 8.75), (0.22, 3.1, 8.75), 0.07, sides=6)
    b.box(d, (0.2, 3.1, 8.75), (0.03, 0.66, 0.1), rot=(30, 0, 0))
    for z in (4.2, 5.6, 7.0):
        k = (z - 2.8) / 5.75
        loft(b, d, [ellipse(z, 0, 1.64 + 0.26 * k, 0.495 - 0.3 * k, 0.455 - 0.27 * k, 8), ellipse(z + 0.05, 0, 1.64 + 0.26 * k, 0.495 - 0.3 * k, 0.455 - 0.27 * k, 8)])
    # Rotor head and the three broken blades
    b.box(o, (0, 2.36, 0.4), (0.8, 0.24, 1.3), 0.05)
    b.tube(d, (0, 2.3, 0.2), (0, 2.66, 0.2), 0.24, 0.18, 8, ch=0.02)
    b.tube(d, (0, 2.6, 0.2), (0, 2.78, 0.2), 0.1, sides=6)
    for c, a, t, l in (((2.5, 2.55, 0.8), 25, -6, 5.5), ((-2.0, 2.45, -0.6), -40, 10, 4.5), ((-1.2, 0.08, 4.5), 70, 4, 4.0)):
        with b.at(c, (0, a, 0)):
            b.box(d, (0, 0, 0), (l, 0.06, 0.4), 0.014, rot=(0, 0, t))
    # Torn cowling on the ground
    b.box(o, (1.6, 0.1, 2.9), (0.9, 0.04, 0.7), 0.01, rot=(8, 30, 6))


# ---------------------------------------------------------------- catalog cars

def hatchback(m):
    b, p, k, d = m.body, "metal_blue", "polymer", "steel_dark"
    AX = (-1.24, 1.24)
    hull(b, p, [(-1.02, 0.98), (-1.78, 0.86), (-1.93, 0.62), (-1.9, 0.34)], AX, 0.31, 0.39, 0.3,
         [(1.88, 0.34), (1.94, 0.6), (1.92, 0.9), (1.76, 1.0)], 1.7, 0.05)
    glasshouse(b, p, "glass_dirty", dict(f=-1.0, r=1.78, x=0.8, yf=0.965, yr=0.99), dict(f=-0.4, r=1.14, x=0.64, yf=1.4, yr=1.42),
               [(0.18, 0.14), (1.02, 0.84)], 0.055)
    b.box(p, (0, 1.44, 1.2), (1.2, 0.04, 0.3), 0.012, rot=(6, 0, 0))
    with b.at((0, 0.93, -1.4), (-8.5, 0, 0)):
        b.box(p, (0, -0.002, 0), (1.34, 0.03, 0.72), 0.012, skip="-y")
    b.box(d, (0, 0.26, 0), (1.4, 0.12, 1.5))
    for z, s in ((-1.94, -1), (1.94, 1)):
        b.box("plastic_grey", (0, 0.45, z), (1.66, 0.22, 0.14), 0.035)
        b.box("steel", (0, 0.48, z + s * 0.068), (0.36, 0.1, 0.01))
        b.box(k, (0, 0.38, z + s * 0.066), (1.1, 0.06, 0.012))
    b.box(k, (0, 0.67, -1.945), (0.8, 0.1, 0.03))
    for i in range(2):
        b.box("steel", (0, 0.65 + i * 0.035, -1.963), (0.76, 0.012, 0.01), skip="+z")
    b.tube("steel", (0, 0.78, -1.9), (0, 0.78, -1.94), 0.045, sides=8)
    for s in (-1, 1):
        b.box(k, (s * 0.62, 0.7, -1.91), (0.36, 0.17, 0.06), 0.02)
        b.box("glass_blue", (s * 0.6, 0.7, -1.943), (0.26, 0.11, 0.014), skip="+z")
        b.box("light_red", (s * 0.7, 0.8, 1.93), (0.18, 0.26, 0.03), 0.01)
        b.box("plastic_grey", (s * 0.7, 0.63, 1.93), (0.18, 0.06, 0.03))
        for z, y0, y1 in ((-0.86, 0.4, 0.95), (0.18, 0.36, 0.96), (1.02, 0.72, 0.97)):
            seam(b, d, s * 0.854, z, y0, y1 - 0.04)
        for z in (0.06, 0.88):
            b.box(k, (s * 0.852, 0.86, z), (0.026, 0.03, 0.14), 0.006)
        b.box("plastic_grey", (s * 0.85, 0.5, 0.0), (0.024, 0.07, 1.5), 0.008)
        b.box("rust", (s * 0.848, 0.33, 0.05), (0.024, 0.05, 1.5), 0.006)
        b.box(k, (s * 0.93, 1.02, -0.8), (0.12, 0.11, 0.08), 0.02)
        b.box(k, (s * 0.84, 0.99, -0.8), (0.12, 0.04, 0.05))
        b.box(k, (s * 0.2 - 0.12, 1.0, -0.955), (0.4, 0.014, 0.02), rot=(0, 0, 5))
    b.box(p, (0, 0.98, 1.89), (0.5, 0.03, 0.04))
    b.box(k, (0, 0.88, 1.93), (0.3, 0.04, 0.03))
    b.box(k, (0, 1.1, 1.745), (0.5, 0.014, 0.02), rot=(0, 0, 9))
    b.tube(d, (-0.45, 0.27, 1.5), (-0.45, 0.27, 1.98), 0.03, sides=6)
    wheels(m, 0.76, AX, 0.295, 0.32, 0.2, "steel", d)
    m.empty("Driver_Point", (-0.36, 1.14, 0.0))
    turn(m)


def pickup_truck(m):
    b, p, k, d = m.body, "metal_red", "polymer", "steel_dark"
    AX = (-1.88, 1.74)
    hull(b, p, [(-1.54, 1.3), (-2.6, 1.22), (-2.74, 1.08), (-2.74, 0.58)], [AX[0]], 0.42, 0.53, 0.5, [(0.7, 0.5), (0.7, 1.32)], 1.9, 0.05)
    glasshouse(b, p, "glass_dirty", dict(f=-1.5, r=0.7, x=0.89, yf=1.295, yr=1.315), dict(f=-0.88, r=0.58, x=0.74, yf=1.86, yr=1.88),
               [(-0.38, -0.36)], 0.065)
    # Bed: outer sides with the rear arch, liner floor, inner walls
    for s in (-1, 1):
        prof = [(0.74, 0.5)] + arch(AX[1], 0.42, 0.53, 0.5) + [(2.78, 0.56), (2.78, 1.2), (0.74, 1.2)]
        with b.at((s * 0.91, 0, 0)):
            b.extrude(p, prof, 0.08, "x", 0.012)
        b.box(d, (s * 0.91, 1.21, 1.76), (0.1, 0.03, 2.06), 0.008)
        b.box(p, (s * 0.8, 0.9, AX[1]), (0.16, 0.24, 0.9), 0.04)
        b.box(k, (s * 0.8, 0.6, AX[1]), (0.2, 0.36, 1.02), skip="-y")
        b.box("light_red", (s * 0.89, 1.0, 2.79), (0.1, 0.26, 0.03), 0.008)
    b.box(p, (0, 0.68, 1.75), (1.76, 0.14, 2.04))
    b.box("rubber", (0, 0.757, 1.75), (1.7, 0.014, 2.0), skip="-y")
    for i in range(5):
        b.box(d, (-0.56 + i * 0.28, 0.77, 1.75), (0.06, 0.014, 1.96), skip="-y")
    b.box(p, (0, 0.96, 0.75), (1.76, 0.48, 0.05))
    g = m.part("Tailgate", (0, 0.76, 2.76)).swing((1, 0, 0), 88)
    g.box(p, (0, 0.98, 2.775), (1.72, 0.44, 0.06), 0.012)
    g.box(p, (0, 0.96, 2.808), (1.3, 0.2, 0.012), 0.004, skip="-z")
    g.box(k, (0, 1.13, 2.81), (0.22, 0.05, 0.02))
    b.box(d, (0, 0.46, 0), (1.1, 0.14, 5.0))
    with b.at((0, 1.275, -2.06), (-4.3, 0, 0)):
        b.box(p, (0, 0, 0), (1.5, 0.04, 0.94), 0.014, skip="-y")
        b.box(p, (0, 0.018, 0.05), (0.6, 0.03, 0.8), 0.012, skip="-y")
    # Face
    b.box(k, (0, 0.96, -2.745), (1.04, 0.34, 0.06), 0.012)
    for i in range(4):
        b.box("chrome", (0, 0.845 + i * 0.077, -2.78), (0.94, 0.026, 0.014), skip="+z")
    b.box("chrome", (0, 0.6, -2.80), (1.92, 0.2, 0.16), 0.035)
    b.box("chrome", (0, 0.62, 2.84), (1.92, 0.16, 0.12), 0.025)
    b.box(d, (0, 0.54, 2.7), (1.0, 0.1, 0.2))
    for s in (-1, 1):
        b.box(k, (s * 0.72, 0.98, -2.74), (0.38, 0.28, 0.05), 0.02)
        b.box("glass_blue", (s * 0.72, 1.0, -2.77), (0.28, 0.15, 0.02), skip="+z")
        for z, y0, y1 in ((-1.42, 0.98, 1.24), (-0.38, 0.56, 1.26), (0.6, 0.56, 1.27)):
            seam(b, d, s * 0.954, z, y0, y1)
        for z in (-0.52, 0.48):
            b.box(k, (s * 0.952, 1.18, z), (0.03, 0.035, 0.16), 0.008)
        b.box(k, (s * 1.02, 1.46, -1.3), (0.16, 0.2, 0.08), 0.025)
        b.box(d, (s * 0.92, 1.38, -1.3), (0.12, 0.04, 0.05))
        b.tube(d, (s * 1.0, 0.48, -1.2), (s * 1.0, 0.48, 0.7), 0.045, sides=6)
        for z in (-1.0, 0.5):
            b.box(d, (s * 0.94, 0.52, z), (0.12, 0.05, 0.06))
        b.box("rust", (s * 0.948, 0.6, 0.15), (0.022, 0.1, 0.8), 0.006)
        b.box(k, (s * 0.2 - 0.1, 1.32, -1.46), (0.46, 0.014, 0.02), rot=(0, 0, 5))
        for z in AX:
            rail(b, k, s * 0.956, 0.99, z - 0.36, z + 0.36, 0.06)
    wheels(m, 0.82, AX, 0.4, 0.42, 0.26, "steel", d)
    m.empty("Driver_Point", (-0.4, 1.6, -0.6))
    turn(m)


def delivery_van(m):
    b, p, k, d = m.body, "metal_white", "polymer", "steel_dark"
    AX = (-1.62, 1.62)
    # Solid cab end; the cargo box behind it is hollow so the rear doors have something to open on
    hull(b, p, [(-1.7, 1.3), (-2.24, 1.2), (-2.58, 1.0), (-2.62, 0.62), (-2.58, 0.42)], [AX[0]], 0.37, 0.47, 0.36,
         [(-0.5, 0.36), (-0.5, 1.36)], 1.96, 0.05)
    glasshouse(b, p, "glass_dirty", dict(f=-1.68, r=-0.5, x=0.95, yf=1.29, yr=1.34), dict(f=-0.96, r=-0.5, x=0.88, yf=2.26, yr=2.34),
               [(-0.64, -0.64)], 0.07, False, 0.06, k, (1,))
    b.shell(p, "metal_grey", (0, 1.64, 1.02), (1.96, 1.52, 3.1), "+z", (0.06, 0.08), 0.045)
    hull(b, p, [(-0.5, 0.9), (-0.5, 0.36)], [AX[1]], 0.37, 0.47, 0.36, [(2.56, 0.42), (2.58, 0.9)], 1.94, 0.02)
    b.box(d, (0, 0.34, 0), (1.5, 0.16, 4.7))
    with b.at((0, 1.265, -1.96), (-11, 0, 0)):
        b.box(p, (0, 0.0, 0), (1.5, 0.05, 0.56), 0.014, skip="-y")
    b.box(k, (0, 0.84, -2.61), (0.94, 0.22, 0.06), 0.01)
    for i in range(3):
        b.box(d, (0, 0.78 + i * 0.06, -2.645), (0.84, 0.02, 0.014), skip="+z")
    b.box("plastic_grey", (0, 0.47, -2.64), (1.94, 0.22, 0.16), 0.035)
    b.box("plastic_grey", (0, 0.46, 2.65), (1.94, 0.17, 0.14), 0.025)
    for s in (-1, 1):
        b.box(k, (s * 0.7, 0.92, -2.58), (0.42, 0.24, 0.06), 0.02)
        b.box("glass_blue", (s * 0.66, 0.94, -2.615), (0.26, 0.15, 0.016), skip="+z")
        b.box("light_amber", (s * 0.86, 0.94, -2.612), (0.08, 0.14, 0.016), skip="+z")
        b.box("light_red", (s * 0.93, 1.1, 2.575), (0.07, 0.42, 0.03), 0.008)
        seam(b, d, s * 0.984, -1.5, 0.86, 1.26)
        seam(b, d, s * 0.984, -0.55, 0.5, 1.3)
        seam(b, d, s * 0.986, 0.72, 0.92, 2.2)
        seam(b, d, s * 0.986, -0.42, 0.92, 2.2)
        rail(b, d, s * 0.986, 1.5, 0.72, 2.3, 0.04)
        rail(b, d, s * 0.986, 2.2, -0.42, 0.72, 0.02)
        b.box(k, (s * 0.985, 1.2, -0.7), (0.03, 0.035, 0.16), 0.008)
        b.box(k, (s * 0.985, 1.3, -0.3), (0.03, 0.035, 0.16), 0.008)
        for z0, z1 in ((-1.1, 1.1),):
            b.box("plastic_grey", (s * 0.98, 0.54, (z0 + z1) / 2), (0.03, 0.16, z1 - z0), 0.01)
        b.box("plastic_grey", (s * 0.98, 0.54, 2.34), (0.03, 0.16, 0.44), 0.01)
        b.box(k, (s * 1.06, 1.56, -1.5), (0.16, 0.26, 0.08), 0.025)
        b.box(k, (s * 0.96, 1.44, -1.5), (0.14, 0.04, 0.05))
        b.box("rust", (s * 0.97, 0.865, 1.62), (0.02, 0.04, 0.7))
        b.box("stain", (s * 0.972, 0.76, 0.3), (0.012, 0.1, 0.9))
        b.box(k, (s * 0.24 - 0.1, 1.34, -1.64), (0.5, 0.014, 0.02), rot=(0, 0, 5))
    for z in (1.9, 0.8, -0.3):
        b.box(d, (0, 2.42, z), (1.72, 0.05, 0.06), 0.01, skip="-y")
    # Load space: shelf rack down one side
    for y in (1.2, 1.6, 2.0):
        b.box(d, (-0.74, y, 1.1), (0.3, 0.03, 2.4))
    for s, name in ((-1, "DoorL"), (1, "DoorR")):
        g = m.part(name, (s * 0.9, 1.64, 2.56)).swing((0, 1, 0), s * (110 if s < 0 else 85))
        g.box(p, (s * 0.455, 1.64, 2.59), (0.89, 1.42, 0.05), 0.014)
        g.box("glass_dirty", (s * 0.45, 1.9, 2.59), (0.6, 0.46, 0.064), 0.004)
        g.box(p, (s * 0.45, 1.28, 2.62), (0.6, 0.46, 0.012), 0.004, skip="-z")
        g.box(k, (s * 0.08 + (0.02 if s > 0 else -0.02), 1.46, 2.63), (0.05, 0.16, 0.03), 0.008)
        for y in (1.05, 2.2):
            g.box(d, (s * 0.86, y, 2.62), (0.08, 0.1, 0.02))
    wheels(m, 0.84, AX, 0.36, 0.38, 0.24, "metal_grey", d)
    m.empty("Driver_Point", (-0.42, 1.75, -0.9))
    turn(m)


def military_truck(m):
    b, p, k, d = m.body, "metal_olive", "polymer", "steel_dark"
    AX = (-2.64, 1.26, 2.74)
    for s in (-1, 1):
        b.box(d, (s * 0.48, 0.82, 0.0), (0.12, 0.22, 7.2))
    for z in (-3.2, -1.5, 0.0, 1.9, 3.4):
        b.box(d, (0, 0.82, z), (0.96, 0.16, 0.1))
    # Bonnet block and flat-sided cab
    b.extrude(p, [(-3.46, 0.94), (-1.24, 0.94), (-1.24, 1.86), (-2.42, 1.84), (-3.4, 1.74), (-3.5, 1.6)], 1.5, "x", 0.05)
    b.extrude(p, [(-2.3, 0.94), (-1.24, 0.94), (-1.24, 1.88), (-2.42, 1.86), (-2.42, 1.2)], 2.1, "x", 0.03)
    glasshouse(b, p, "glass_dirty", dict(f=-2.4, r=-1.24, x=1.02, yf=1.85, yr=1.87), dict(f=-2.14, r=-1.24, x=0.94, yf=2.7, yr=2.72),
               [(-1.4, -1.4)], 0.09, False, 0.06, k, (1,))
    b.box(k, (0, 1.4, -3.49), (0.94, 0.46, 0.05), 0.01)
    for i in range(6):
        b.box(d, (-0.36 + i * 0.145, 1.4, -3.52), (0.05, 0.42, 0.02), skip="+z")
    b.box(d, (0, 0.94, -3.62), (2.46, 0.24, 0.2), 0.03)
    for s in (-1, 1):
        # Fenders over the front wheels, lamps, tow hooks, steps, mirrors
        with b.at((s * 1.02, 0, 0)):
            b.extrude(p, [(-3.5, 1.1), (-3.5, 1.22), (-3.3, 1.4), (-2.0, 1.4), (-1.75, 1.15), (-1.85, 1.1), (-2.05, 1.32), (-3.22, 1.32), (-3.42, 1.1)], 0.44, "x", 0.012)
        b.box(p, (s * 0.74, 1.46, -3.42), (0.34, 0.3, 0.16), 0.03)
        b.box("glass_blue", (s * 0.74, 1.46, -3.505), (0.2, 0.18, 0.016), skip="+z")
        b.tube("steel", (s * 0.5, 0.98, -3.7), (s * 0.5, 0.98, -3.8), 0.05, sides=6)
        b.box("steel", (s * 1.1, 0.8, -1.6), (0.24, 0.05, 0.5))
        b.box("steel", (s * 1.1, 1.08, -1.5), (0.16, 0.04, 0.4))
        b.box(d, (s * 1.1, 0.92, -1.4), (0.04, 0.34, 0.04))
        seam(b, d, s * 1.054, -1.36, 1.0, 1.8)
        seam(b, d, s * 1.054, -2.2, 1.45, 1.8)
        b.box(k, (s * 1.055, 1.72, -1.5), (0.03, 0.04, 0.16), 0.008)
        b.box(k, (s * 1.22, 2.2, -2.3), (0.15, 0.32, 0.06), 0.015)
        b.tube(d, (s * 0.98, 2.3, -2.22), (s * 1.18, 2.3, -2.3), 0.016, sides=5)
        b.box(k, (s * 0.4, 1.9, -2.41), (0.5, 0.016, 0.02), rot=(0, 0, 6))
        for i in range(4):
            b.box(d, (s * 0.755, 1.5, -2.9 + i * 0.12), (0.014, 0.2, 0.05))
    with b.at((0, 1.81, -2.9), (-5.5, 0, 0)):
        b.box(p, (0, 0, 0), (1.2, 0.04, 0.9), 0.014, skip="-y")
    b.tube(d, (0.94, 1.1, -1.17), (0.94, 2.96, -1.17), 0.06, sides=8, cap_mat=k)
    b.tube("steel", (0.94, 1.5, -1.17), (0.94, 2.2, -1.17), 0.085, sides=8)
    b.box(d, (0.94, 1.0, -1.18), (0.14, 0.34, 0.14))
    # Cargo bed: planks in steel frames, canvas over hoops
    b.box("wood_dark", (0, 1.0, 1.72), (2.4, 0.1, 4.4), 0.012)
    for s in (-1, 1):
        for i in range(3):
            b.box("wood", (s * 1.175, 1.16 + i * 0.16, 1.72), (0.04, 0.14, 4.36))
        for i in range(5):
            b.box(d, (s * 1.2, 1.32, -0.38 + i * 1.05), (0.03, 0.62, 0.08))
        b.box(d, (s * 1.19, 1.0, 1.72), (0.05, 0.12, 4.42))
        b.box("wood", (s * 0.92, 1.32, 1.72), (0.36, 0.05, 4.2))
        b.box("wood_dark", (s * 0.8, 1.18, 1.72), (0.05, 0.28, 4.0))
        b.box("rubber", (s * 0.95, 0.62, 3.45), (0.46, 0.56, 0.02))
        b.box(d, (s * 0.95, 0.93, 3.45), (0.46, 0.06, 0.04))
    for i in range(3):
        b.box("wood", (0, 1.16 + i * 0.16, -0.46), (2.3, 0.14, 0.04), 0.008)
    out = [(math.cos(a) * 1.18, 1.56 + math.sin(a) * 1.28) for a in [math.pi * i / 8 for i in range(9)]]
    inn = [(x * 0.975, 1.56 + (y - 1.56) * 0.975) for x, y in out]
    zs = [-0.46, 1.0, 2.5, 3.9]
    f = []
    for i in range(8):
        for q in range(3):
            quad = [(out[i][0], out[i][1], zs[q]), (out[i + 1][0], out[i + 1][1], zs[q]), (out[i + 1][0], out[i + 1][1], zs[q + 1]), (out[i][0], out[i][1], zs[q + 1])]
            mx, my = (out[i][0] + out[i + 1][0]) / 2, (out[i][1] + out[i + 1][1]) / 2 - 1.5
            f.append((b._toward([Vector(v) for v in quad], Vector((mx, my, 0))), "tarp_olive", 0.0))
        quad = [(inn[i][0], inn[i][1], zs[0]), (inn[i + 1][0], inn[i + 1][1], zs[0]), (inn[i + 1][0], inn[i + 1][1], zs[-1]), (inn[i][0], inn[i][1], zs[-1])]
        mx, my = (inn[i][0] + inn[i + 1][0]) / 2, (inn[i][1] + inn[i + 1][1]) / 2 - 1.5
        f.append((b._toward([Vector(v) for v in quad], Vector((-mx, -my, 0))), "fabric_olive", 0.0))
        for z, s in ((zs[0], -1), (zs[-1], 1)):
            f.append((b._toward([Vector((*out[i], z)), Vector((*out[i + 1], z)), Vector((*inn[i + 1], z)), Vector((*inn[i], z))], Vector((0, 0, s))), "tarp_olive", 0.5))
    f.append((b._toward([Vector((x, y, zs[0] + 0.02)) for x, y in inn], Vector((0, 0, -1))), "tarp_olive", 0.0))
    f.append((b._toward([Vector((x, y, zs[0] + 0.025)) for x, y in inn], Vector((0, 0, 1))), "fabric_olive", 0.0))
    b._emit(f)
    for z in zs[:1] + [1.72] + zs[-1:]:
        z = min(max(z, -0.42), 3.86)
        for i in range(8):
            b.tube("fabric_tan", (out[i][0] * 1.008, 1.56 + (out[i][1] - 1.56) * 1.01, z), (out[i + 1][0] * 1.008, 1.56 + (out[i + 1][1] - 1.56) * 1.01, z), 0.02, sides=4, caps="")
    for s in (-1, 1):
        b.tube("fabric_tan", (s * 1.2, 1.5, -0.4), (s * 1.2, 1.5, 3.86), 0.014, sides=4, caps="")
    g = m.part("Tailgate", (0, 1.06, 3.91)).swing((1, 0, 0), 165)
    for i in range(3):
        g.box("wood", (0, 1.16 + i * 0.16, 3.9), (2.3, 0.14, 0.04), 0.008)
    for x in (-0.9, 0, 0.9):
        g.box(d, (x, 1.3, 3.928), (0.08, 0.5, 0.02))
    g.box(k, (0, 1.32, 3.945), (0.5, 0.05, 0.02))
    b.box(d, (0, 0.8, 3.64), (2.2, 0.14, 0.1), 0.02)
    for z in AX:
        b.tube(d, (-1.0, 0.58, z), (1.0, 0.58, z), 0.07, sides=6, caps="")
        b.tube(d, (0, 0.58, z - 0.18), (0, 0.58, z + 0.18), 0.17, sides=8, ch=0.05)
        for s in (-1, 1):
            b.box("steel", (s * 0.48, 0.68, z), (0.08, 0.06, 1.0))
    b.box("metal_grey", (1.0, 0.72, 0.0), (0.4, 0.46, 0.74), 0.03)
    b.box(d, (1.0, 0.72, 0.0), (0.42, 0.5, 0.06))
    b.tube(p, (-0.92, 0.66, -0.46), (-0.92, 0.66, 0.5), 0.27, sides=10, ch=0.03)
    for z in (-0.2, 0.24):
        b.box(d, (-0.92, 0.74, z), (0.57, 0.4, 0.05))
    wheels(m, 0.98, AX, 0.58, 0.61, 0.42, p, d)
    m.empty("Driver_Point", (-0.5, 2.2, -1.7))
    turn(m)


# ---------------------------------------------------------------- two wheels

def motorcycle(m):
    b, k, d, c = m.body, "metal_black", "steel_dark", "chrome"
    f, r = (0, 0.32, -0.74), (0, 0.32, 0.72)
    for n, q, w in (("Wheel_Front", f, 0.12), ("Wheel_Rear", r, 0.15)):
        p = m.part(n, q)
        hoop(p, "rubber", q, 0.32, 0.075, w, 14, 0.035)
        hoop(p, "steel", q, 0.25, 0.04, w * 0.7, 14)
        spokes(p, "steel", q, 0.215, 8, 0.016)
        p.tube(c, (-0.06, q[1], q[2]), (0.06, q[1], q[2]), 0.045, sides=8)
        p.tube("steel", (0.064, q[1], q[2]), (0.074, q[1], q[2]), 0.13, sides=10)
        m.empty("WheelPoint_" + n[6:], q)
    # Fenders: flat strips following the tyre
    for q, w, a0, a1 in ((f, 0.12, 40, 150), (r, 0.17, 30, 140)):
        n = 5
        pts = [(q[1] + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * 0.36, q[2] + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * 0.36) for i in range(n + 1)]
        for i in range(n):
            (y0, z0), (y1, z1) = pts[i], pts[i + 1]
            with b.at((0, (y0 + y1) / 2, (z0 + z1) / 2), (math.degrees(math.atan2(-(y1 - y0), z1 - z0)), 0, 0)):
                b.box(k, (0, 0, 0), (w, 0.02, math.hypot(y1 - y0, z1 - z0) + 0.012))
    head, seat, low = (0, 0.92, -0.44), (0, 0.76, 0.34), (0, 0.26, 0.1)
    b.tube(k, (0, 0.86, -0.45), (0, 1.04, -0.41), 0.045, sides=8)
    b.tube(k, head, seat, 0.032, sides=6)
    b.tube(k, seat, (0, 0.72, 0.66), 0.03, sides=6)
    for s in (-1, 1):
        x = s * 0.05
        b.tube(k, (x, 0.88, -0.42), (x, 0.3, -0.3), 0.022, sides=6)
        b.tube(k, (x, 0.3, -0.3), (x, 0.26, 0.12), 0.022, sides=6)
        b.tube(k, (x, 0.26, 0.12), (x, 0.74, 0.34), 0.022, sides=6)
        b.box("steel", (s * 0.095, 0.31, 0.42), (0.03, 0.05, 0.66), 0.008)
        b.tube(c, (s * 0.105, 0.36, 0.66), (s * 0.105, 0.7, 0.5), 0.028, sides=6)
        b.tube(c, (s * 0.09, 0.32, -0.74), (s * 0.09, 1.02, -0.46), 0.024, sides=6)
        b.tube(d, (s * 0.09, 0.3, -0.75), (s * 0.09, 0.55, -0.65), 0.034, sides=6)
        # Bars, grips, levers, mirrors
        b.tube(c, (s * 0.06, 1.06, -0.44), (s * 0.24, 1.12, -0.46), 0.015, sides=5)
        b.tube("rubber", (s * 0.24, 1.12, -0.46), (s * 0.41, 1.1, -0.37), 0.022, sides=6)
        b.tube("steel", (s * 0.22, 1.13, -0.47), (s * 0.26, 1.24, -0.46), 0.009, sides=4)
        b.box(c, (s * 0.27, 1.265, -0.46), (0.12, 0.07, 0.02), 0.01)
        b.box(d, (s * 0.15, 0.22, 0.04), (0.18, 0.03, 0.04))
        b.box(k, (s * 0.1, 0.6, 0.3), (0.05, 0.2, 0.26), 0.02)
    for y in (0.94, 1.04):
        b.box(c, (0, y, -0.46), (0.24, 0.03, 0.09), 0.008)
    # Engine: crankcase, two finned cylinders, carburettor
    b.box(d, (0, 0.34, -0.1), (0.24, 0.2, 0.38), 0.05)
    for s in (-1, 1):
        b.tube("metal_grey", (s * 0.11, 0.34, -0.1), (s * 0.145, 0.34, -0.1), 0.09, 0.075, 8, caps="b" if s > 0 else "b")
    for lean, z in ((24, -0.16), (-24, -0.02)):
        with b.at((0, 0.42, z), (-lean, 0, 0)):
            b.box(d, (0, 0.12, 0), (0.1, 0.26, 0.1))
            for i in range(5):
                b.box("metal_grey", (0, 0.04 + i * 0.045, 0), (0.17, 0.02, 0.16))
            b.box("metal_grey", (0, 0.27, 0), (0.13, 0.05, 0.12), 0.015)
    b.box("polymer", (0.0, 0.58, 0.06), (0.14, 0.12, 0.1), 0.02)
    b.tube("polymer", (0.08, 0.58, -0.02), (0.14, 0.58, -0.02), 0.06, sides=8)
    # Exhaust
    b.tube(c, (0.08, 0.5, -0.24), (0.14, 0.22, -0.2), 0.026, sides=6)
    b.tube(c, (0.14, 0.22, -0.2), (0.16, 0.26, 0.4), 0.028, sides=6)
    b.tube(c, (0.16, 0.26, 0.38), (0.17, 0.34, 1.0), 0.042, 0.05, 8, cap_mat=d)
    # Tank, seat, tail, headlight
    def tank(z, w, y0, y1):
        return [(w, y0, z), (w, (y0 + y1) / 2 + 0.02, z), (w * 0.55, y1, z), (-w * 0.55, y1, z), (-w, (y0 + y1) / 2 + 0.02, z), (-w, y0, z)]
    loft(b, "metal_red", [tank(-0.4, 0.07, 0.86, 0.98), tank(-0.3, 0.14, 0.8, 1.02), tank(-0.08, 0.14, 0.8, 1.01), tank(0.1, 0.08, 0.8, 0.9)])
    b.tube(c, (0, 1.0, -0.2), (0, 1.035, -0.2), 0.035, sides=8, caps="b")
    for s in (-1, 1):
        b.box(c, (s * 0.135, 0.87, -0.2), (0.02, 0.03, 0.16))
    b.box("leather", (0, 0.83, 0.22), (0.24, 0.1, 0.36), 0.03)
    b.box("leather", (0, 0.88, 0.52), (0.2, 0.1, 0.28), 0.03)
    b.box("metal_red", (0, 0.77, 0.62), (0.14, 0.08, 0.3), 0.02)
    b.box("light_red", (0, 0.77, 0.78), (0.12, 0.06, 0.03), 0.01)
    b.tube(c, (0, 0.95, -0.62), (0, 0.95, -0.5), 0.1, 0.06, 8, caps="b")
    b.tube("glass_blue", (0, 0.95, -0.635), (0, 0.95, -0.615), 0.085, sides=8)
    b.box(k, (0, 1.06, -0.52), (0.1, 0.06, 0.06), 0.015)
    b.tube(d, (-0.08, 0.26, 0.08), (-0.3, 0.012, 0.16), 0.016, sides=5)
    b.box(d, (-0.3, 0.01, 0.16), (0.05, 0.02, 0.06))
    turn(m)


def bicycle(m):
    b, g, d, c = m.body, "plastic_green", "steel_dark", "chrome"
    R = 0.35
    f, r = (0, R + 0.01, -0.53), (0, R + 0.01, 0.53)
    for n, q in (("Wheel_Front", f), ("Wheel_Rear", r)):
        p = m.part(n, q)
        hoop(p, "rubber", q, R, 0.034, 0.038, 16, 0.012)
        hoop(p, "steel", q, R - 0.03, 0.018, 0.024, 16)
        spokes(p, "steel", q, R - 0.045, 10, 0.006)
        p.tube("steel", (-0.04, q[1], q[2]), (0.04, q[1], q[2]), 0.026, sides=6)
        m.empty("WheelPoint_" + n[6:], q)
    bb, seat, head, lo = (0, 0.3, 0.04), (0, 0.78, 0.2), (0, 0.8, -0.36), (0, 0.66, -0.39)
    b.tube(g, bb, seat, 0.02, sides=6)
    b.tube(g, (0, 0.74, 0.19), (0, 0.76, -0.365), 0.02, sides=6)
    b.tube(g, bb, (0, 0.68, -0.385), 0.023, sides=6)
    b.tube(g, (0, 0.83, -0.352), (0, 0.64, -0.394), 0.027, sides=6)
    for s in (-1, 1):
        b.tube(g, (s * 0.02, 0.3, 0.04), (s * 0.045, r[1], 0.53), 0.011, sides=5)
        b.tube(g, (s * 0.015, 0.72, 0.18), (s * 0.045, r[1], 0.53), 0.01, sides=5)
        b.tube(c, (s * 0.025, 0.66, -0.4), (s * 0.04, f[1], -0.53), 0.014, 0.01, 5)
        b.tube("steel", (s * 0.05, r[1], 0.53), (s * 0.06, 0.73, 0.5), 0.007, sides=4)
        b.tube("rubber", (s * 0.2, 0.935, -0.35), (s * 0.31, 0.94, -0.3), 0.019, sides=6)
        ped = (s * 0.075, 0.3 - s * 0.13, 0.04 - s * 0.06)
        b.tube("steel", (s * 0.045, 0.3, 0.04), ped, 0.011, sides=4)
        b.box("polymer", (s * 0.12, ped[1], ped[2]), (0.09, 0.024, 0.085), 0.006)
        b.box("steel", (s * 0.16, 0.925, -0.375), (0.1, 0.014, 0.05))
    b.box(c, (0, 0.65, -0.4), (0.07, 0.035, 0.04))
    b.tube(c, seat, (0, 0.89, 0.23), 0.014, sides=5)
    b.box("leather", (0, 0.905, 0.25), (0.16, 0.045, 0.14), 0.02)
    b.box("leather", (0, 0.9, 0.12), (0.06, 0.035, 0.16), 0.014)
    b.tube(c, head, (0, 0.935, -0.35), 0.016, sides=6)
    b.tube(c, (-0.21, 0.935, -0.35), (0.21, 0.935, -0.35), 0.013, sides=6)
    # Rack, mudguards, crank and chain
    b.box("steel", (0, 0.74, 0.52), (0.15, 0.014, 0.36))
    for x in (-0.05, 0, 0.05):
        b.box(d, (x, 0.75, 0.52), (0.016, 0.01, 0.36), skip="-y")
    b.box("steel", (0, 0.735, 0.27), (0.03, 0.02, 0.2))
    for q, a0, a1 in ((f, 35, 120), (r, 40, 150)):
        n = 4
        for i in range(n):
            a = math.radians(a0 + (a1 - a0) * (i + 0.5) / n)
            with b.at((0, q[1] + math.sin(a) * (R + 0.02), q[2] + math.cos(a) * (R + 0.02)), (90 - math.degrees(a), 0, 0)):
                b.box(g, (0, 0, 0), (0.05, 0.006, (R + 0.02) * math.radians((a1 - a0) / n) + 0.006))
    b.tube(d, (0.03, 0.3, 0.04), (0.042, 0.3, 0.04), 0.08, sides=10)
    b.tube("steel", (-0.05, 0.3, 0.04), (0.06, 0.3, 0.04), 0.024, sides=6)
    b.tube(d, (0.03, r[1], 0.53), (0.042, r[1], 0.53), 0.04, sides=8)
    b.tube(d, (0.036, 0.378, 0.05), (0.036, r[1] + 0.038, 0.53), 0.007, sides=4)
    b.tube(d, (0.036, 0.222, 0.05), (0.036, r[1] - 0.038, 0.53), 0.007, sides=4)
    b.tube("steel", (-0.03, 0.3, 0.1), (-0.16, 0.02, 0.18), 0.009, sides=4)
    turn(m)


# ---------------------------------------------------------------- trailers and wrecks

def fuel_tanker(m):
    b, d, g = m.body, "steel_dark", "metal_galv"
    cy, rx, ry, L = 2.28, 1.2, 1.02, 4.8
    n = 12
    loft(b, g, [ellipse(-L - 0.4, 0, cy, rx * 0.4, ry * 0.4, n), ellipse(-L - 0.28, 0, cy, rx * 0.78, ry * 0.78, n), ellipse(-L, 0, cy, rx, ry, n),
                ellipse(0, 0, cy, rx, ry, n), ellipse(L, 0, cy, rx, ry, n), ellipse(L + 0.28, 0, cy, rx * 0.78, ry * 0.78, n), ellipse(L + 0.4, 0, cy, rx * 0.4, ry * 0.4, n)])
    for i in range(5):
        z = -L + (i + 0.5) * 2 * L / 5
        loft(b, d, [ellipse(z - 0.05, 0, cy, rx + 0.02, ry + 0.02, n), ellipse(z + 0.05, 0, cy, rx + 0.02, ry + 0.02, n)], "")
        for q, s in ((z - 0.05, -1), (z + 0.05, 1)):
            o, i2 = ellipse(q, 0, cy, rx + 0.02, ry + 0.02, n), ellipse(q, 0, cy, rx - 0.01, ry - 0.01, n)
            for a in range(n):
                e = (a + 1) % n
                b.quad(d, [o[a], o[e], i2[e], i2[a]], (0, 0, s), 0.3)
        b.box("metal_grey", (0, 1.22, z), (1.5, 0.2, 0.14), 0.01)
    for s in (-1, 1):
        # Hazard placard, riding on the flat facet by the waist
        b.box("paint_white", (s * 1.17, cy, -1.6), (0.02, 0.36, 0.36), rot=(45, 0, 0))
        b.box("warning_yellow", (s * 1.183, cy, -1.6), (0.02, 0.28, 0.28), rot=(45, 0, 0))
        rail(b, "metal_red", s * 1.164, cy - 0.23, -4.6, 4.6, 0.07)
    for s in (-1, 1):
        # Catwalk with a rail
        b.box(g, (s * 0.46, cy + ry + 0.03, 0), (0.26, 0.03, 8.3))
        b.tube(d, (s * 0.58, cy + ry + 0.42, -4.15), (s * 0.58, cy + ry + 0.42, 4.15), 0.02, sides=5)
        for i in range(7):
            z = -4.15 + i * 8.3 / 6
            b.tube(d, (s * 0.58, cy + ry - 0.12, z), (s * 0.58, cy + ry + 0.42, z), 0.016, sides=4)
    for i in range(4):
        z = -3.6 + i * 2.4
        b.tube("steel", (0, cy + ry - 0.04, z), (0, cy + ry + 0.08, z), 0.3, sides=10, caps="b")
        b.tube(d, (0, cy + ry + 0.07, z), (0, cy + ry + 0.12, z), 0.24, sides=8, ch=0.015)
        b.box(d, (0, cy + ry + 0.14, z), (0.28, 0.04, 0.07))
    # Rear ladder
    for s in (-1, 1):
        b.tube(d, (s * 0.22, 1.0, 5.28), (s * 0.22, cy + ry + 0.14, 4.94), 0.02, sides=5)
    for i in range(8):
        t = (i + 0.6) / 8
        b.box(d, (0, 1.0 + (cy + ry - 0.86) * t, 5.28 - 0.34 * t), (0.44, 0.03, 0.04))
    b.box(d, (0, 1.06, 5.12), (0.5, 0.08, 0.34))
    # Frame, axles, suspension, underride guard
    for s in (-1, 1):
        b.box(d, (s * 0.5, 1.08, 0), (0.14, 0.2, 10.16), 0.012)
        b.box("rubber", (s * 1.06, 1.12, 3.55), (0.44, 0.04, 2.7))
        b.box(d, (s * 0.8, 1.12, 3.55), (0.5, 0.05, 0.1))
        b.box("rubber", (s * 1.02, 0.7, 5.01), (0.46, 0.8, 0.02))
        b.box("metal_yellow", (s * 0.54, 0.56, -2.3), (0.13, 0.92, 0.13), 0.014)
        b.box("metal_yellow", (s * 0.54, 0.8, -2.3), (0.17, 0.4, 0.17), 0.014)
        b.box(d, (s * 0.54, 0.05, -2.3), (0.32, 0.1, 0.36), 0.01)
        b.box("light_red", (s * 0.92, 0.8, 5.17), (0.26, 0.12, 0.03))
        b.box(d, (s * 0.8, 0.84, 5.08), (0.5, 0.44, 0.14))
        for z in (2.9, 4.2):
            b.box(d, (s * 0.5, 0.82, z), (0.14, 0.36, 0.26))
            b.box("steel", (s * 0.5, 0.68, z), (0.09, 0.06, 1.0))
            b.tube("rubber", (s * 0.66, 0.54, z), (s * 0.9, 0.54, z), 0.54, sides=10)
            p = m.part("Wheel_%s%s" % ("M" if z < 3 else "B", "L" if s < 0 else "R"), (s * 1.08, 0.54, z))
            p.wheel((s * 1.08, 0.54, z), 0.56, 0.32, s, 10, "steel", 5, d)
            m.empty("WheelPoint_" + p.name[6:], (s * 1.08, 0.54, z))
    for z in (2.9, 4.2):
        b.tube(d, (-1.0, 0.54, z), (1.0, 0.54, z), 0.07, sides=6, caps="")
    for z in (-4.6, -1.0, 1.4, 4.8):
        b.box(d, (0, 1.08, z), (0.9, 0.14, 0.12))
    b.box("metal_yellow", (0, 0.5, -2.3), (1.0, 0.05, 0.05))
    b.box("metal_yellow", (0, 0.62, -2.3), (1.02, 0.04, 0.03), rot=(0, 0, 22))
    b.box(d, (0, 0.62, 5.2), (2.3, 0.14, 0.1), 0.015)
    b.box("steel", (0, 0.99, -4.6), (1.3, 0.06, 0.9), 0.01)
    b.tube(d, (0, 0.86, -4.6), (0, 0.98, -4.6), 0.06, sides=8)
    # Discharge pipes, valve box, spare wheel
    for x in (-0.74, -0.36, 0.36, 0.74):
        b.tube("metal_grey", (x, 1.25, -1.6), (x, 1.25, 1.2), 0.06, sides=6)
    for s in (-1, 1):
        b.box(d, (s * 1.02, 1.04, -0.1), (0.28, 0.4, 1.3), 0.02)
        for i in range(4):
            b.tube("metal_red", (s * 1.15, 1.06, -0.54 + i * 0.29), (s * 1.2, 1.06, -0.54 + i * 0.29), 0.085, sides=8)
            b.box("steel", (s * 1.21, 1.06, -0.54 + i * 0.29), (0.02, 0.14, 0.03))
        b.box("metal_grey", (s * 0.8, 1.2, -0.1), (0.2, 0.06, 1.2))
        b.box("metal_grey", (s * 0.85, 0.84, -1.2), (0.4, 0.44, 0.6), 0.02)
        b.box(d, (s * 0.8, 1.06, -1.2), (0.5, 0.06, 0.4))
    turn(m)


def vehicle_chassis(m):
    b, d, r = m.body, "steel_dark", "rust"
    for s in (-1, 1):
        # Kicked-up rails
        prof = [(-2.1, 0.36), (-1.0, 0.36), (1.0, 0.36), (1.3, 0.42), (2.06, 0.42), (2.06, 0.55), (1.2, 0.55), (0.9, 0.49), (-2.1, 0.49)]
        with b.at((s * 0.46, 0, 0)):
            b.extrude(r, prof, 0.09, "x", 0.012)
        b.box(d, (s * 0.46, 0.49, -0.6), (0.11, 0.02, 2.9))
        for z in (-1.42, 1.42):
            for i in range(3):
                b.box("steel", (s * 0.46, 0.34 - i * 0.022, z), (0.07, 0.02, 0.9 - i * 0.24))
            b.tube(d, (s * 0.46, 0.34, z - 0.42), (s * 0.46, 0.42, z - 0.44), 0.03, sides=6)
            b.tube(d, (s * 0.46, 0.34, z + 0.42), (s * 0.46, 0.44, z + 0.44), 0.03, sides=6)
            b.tube("metal_grey", (s * 0.34, 0.34, z), (s * 0.4, 0.62, z + 0.1), 0.028, sides=6)
        # Body mounts and the bare bulkhead posts
        for z in (-1.0, 0.1, 1.1):
            b.box(r, (s * 0.56, 0.44, z), (0.14, 0.05, 0.1))
        b.box(r, (s * 0.66, 0.62, -0.68), (0.06, 0.4, 0.06), 0.01)
        b.box(r, (s * 0.62, 0.45, -0.68), (0.14, 0.05, 0.06))
        # Rear drums on blocks
        b.tube(r, (s * 0.7, 0.32, 1.42), (s * 0.82, 0.32, 1.42), 0.15, sides=10, ch=0.02)
        b.tube("steel", (s * 0.82, 0.32, 1.42), (s * 0.86, 0.32, 1.42), 0.05, sides=6)
        b.box("concrete_dark", (s * 0.6, 0.09, 1.42), (0.22, 0.18, 0.4), 0.012)
        b.box("concrete", (s * 0.6, 0.23, 1.42), (0.2, 0.1, 0.38), 0.012)
    for z in (-1.9, -0.3, 0.7, 1.8):
        b.box(r, (0, 0.42 if z < 1.5 else 0.48, z), (0.9, 0.1, 0.1), 0.01)
    for s in (-1, 1):
        b.tube(d, (s * 0.42, 0.4, 0.7), (-s * 0.42, 0.4, -0.3), 0.032, sides=6)
    b.box(r, (0, 0.82, -0.68), (1.36, 0.05, 0.06), 0.01)
    b.box("metal_grey", (0, 0.5, -2.05), (1.2, 0.26, 0.05), 0.01)
    for i in range(5):
        b.box(d, (-0.4 + i * 0.2, 0.5, -2.08), (0.05, 0.2, 0.02), skip="+z")
    # Engine, head, covers, pulley, manifold, gearbox, shaft
    b.box(d, (0, 0.6, -1.22), (0.4, 0.34, 0.64), 0.04)
    b.box(d, (0, 0.4, -1.22), (0.28, 0.12, 0.5), 0.04)
    b.box("metal_grey", (0, 0.83, -1.22), (0.34, 0.14, 0.6), 0.02)
    b.box(r, (0, 0.925, -1.22), (0.24, 0.07, 0.52), 0.02)
    b.tube(d, (0, 0.95, -1.1), (0, 0.995, -1.1), 0.05, sides=8, caps="b")
    for i in range(4):
        b.box(r, (0.22, 0.74, -1.42 + i * 0.14), (0.1, 0.06, 0.07))
    b.box(r, (0.28, 0.69, -1.21), (0.08, 0.12, 0.56), 0.02)
    b.tube(r, (0.28, 0.66, -0.98), (0.3, 0.34, -0.7), 0.035, sides=6)
    b.tube("steel", (0, 0.6, -1.6), (0, 0.6, -1.53), 0.15, sides=10)
    b.tube("steel", (0.12, 0.8, -1.6), (0.12, 0.8, -1.5), 0.07, sides=8)
    b.tube("metal_grey", (-0.24, 0.66, -1.5), (-0.24, 0.66, -1.2), 0.08, sides=8, ch=0.015)
    b.tube(d, (0, 0.58, -0.9), (0, 0.5, -0.4), 0.17, 0.1, 8)
    b.box(d, (0, 0.5, -0.3), (0.2, 0.18, 0.3), 0.03)
    b.tube("metal_grey", (0, 0.56, -0.4), (0.02, 0.84, -0.3), 0.014, sides=5)
    b.tube("steel", (0, 0.48, -0.2), (0, 0.34, 1.32), 0.038, sides=6)
    b.tube(d, (0, 0.32, 1.22), (0, 0.32, 1.58), 0.17, 0.12, 8, ch=0.03)
    b.tube(r, (-0.72, 0.32, 1.42), (0.72, 0.32, 1.42), 0.05, sides=6)
    b.tube(d, (-0.76, 0.3, -1.42), (0.76, 0.3, -1.42), 0.04, sides=6)
    for s, rim in ((1, "steel"), (-1, r)):
        p = m.part("Wheel_F" + ("L" if s < 0 else "R"), (s * 0.78, 0.31, -1.42))
        p.wheel((s * 0.78, 0.31, -1.42), 0.315, 0.2, s, 10, rim, 5, d)
        m.empty("WheelPoint_" + p.name[6:], (s * 0.78, 0.31, -1.42))
    # Steering column, bare seat frame, exhaust
    b.tube(d, (-0.3, 0.46, -0.9), (-0.3, 0.86, -0.36), 0.02, sides=5)
    with b.at((-0.3, 0.86, -0.36), (-52, 0, 0)):
        hp = [(math.cos(i * math.tau / 10) * 0.18, 0, math.sin(i * math.tau / 10) * 0.18) for i in range(10)]
        for i in range(10):
            b.tube(d, hp[i], hp[(i + 1) % 10], 0.014, sides=4, caps="")
        b.box(d, (0, 0, 0), (0.34, 0.016, 0.03))
        b.box(d, (0, 0, 0.0), (0.06, 0.02, 0.08))
    for x in (0.08, 0.4):
        b.box("steel", (x, 0.56, 0.2), (0.03, 0.03, 0.42))
        b.box("steel", (x, 0.78, 0.42), (0.03, 0.46, 0.03), rot=(8, 0, 0))
        b.box(r, (x, 0.5, 0.1), (0.04, 0.14, 0.04))
    for q in range(4):
        b.box("steel", (0.24, 0.565, 0.04 + q * 0.11), (0.34, 0.014, 0.03))
        b.box("steel", (0.24, 0.64 + q * 0.11, 0.4 + q * 0.015), (0.34, 0.03, 0.014))
    b.box(r, (0.24, 0.44, 0.1), (0.4, 0.04, 0.1))
    b.box(r, (0.24, 0.43, 0.1), (0.46, 0.03, 0.06))
    b.tube(r, (0.3, 0.34, -0.72), (0.26, 0.32, 1.1), 0.035, sides=6)
    b.tube(r, (0.26, 0.32, 1.05), (0.3, 0.36, 1.2), 0.04, sides=6)
    b.tube(r, (0.3, 0.36, 1.64), (0.32, 0.36, 2.18), 0.075, 0.06, 8, ch=0.012)
    b.tube(r, (0.3, 0.37, 1.18), (0.3, 0.37, 1.7), 0.03, sides=6)
    turn(m)


def utility_trailer(m):
    b, d, g = m.body, "steel_dark", "metal_grey"
    HW, L, Y = 0.75, 1.25, 0.56
    for i in range(6):
        b.box("wood" if i % 3 else "wood_dark", (-0.62 + i * 0.248, Y, 0), (0.235, 0.034, 2.46), 0.006)
    for s in (-1, 1):
        b.box(d, (s * HW, Y - 0.05, 0), (0.06, 0.09, 2.52), 0.008)
        b.tube(g, (s * HW, Y + 0.46, -L), (s * HW, Y + 0.46, L), 0.022, sides=6)
        b.quad("chainlink", [(s * HW, Y + 0.02, -L), (s * HW, Y + 0.02, L), (s * HW, Y + 0.45, L), (s * HW, Y + 0.45, -L)], (s, 0, 0))
        b.quad("chainlink", [(s * (HW - 0.004), Y + 0.02, -L), (s * (HW - 0.004), Y + 0.02, L), (s * (HW - 0.004), Y + 0.45, L), (s * (HW - 0.004), Y + 0.45, -L)], (-s, 0, 0))
        for i in range(6):
            b.box(g, (s * HW, Y + 0.23, -L + i * L * 0.4), (0.035, 0.46, 0.035), skip="-y")
        # Fender plates over the wheel, with folded ends
        n = 5
        for j in range(n):
            a = math.pi * (j + 0.5) / n
            with b.at((s * 0.84, 0.31 + math.sin(a) * 0.37, math.cos(a) * 0.37), (90 - math.degrees(a), 0, 0)):
                b.box("metal_black", (0, 0, 0), (0.2, 0.02, 0.25), 0.004)
        b.box("metal_black", (s * 0.755, 0.5, 0), (0.02, 0.2, 0.5))
        b.box("light_red", (s * 0.65, Y - 0.04, L + 0.03), (0.15, 0.06, 0.02))
        for i in range(3):
            b.box("steel", (s * 0.66, Y - 0.14 - i * 0.022, 0), (0.06, 0.02, 0.84 - i * 0.24))
        for z in (-0.4, 0.4):
            b.box(d, (s * 0.66, Y - 0.1, z), (0.06, 0.1, 0.06))
        p = m.part("Wheel_" + ("L" if s < 0 else "R"), (s * 0.84, 0.3, 0))
        p.wheel((s * 0.84, 0.3, 0), 0.3, 0.17, s, 10, "steel", 5, d)
        m.empty("WheelPoint_" + p.name[6:], (s * 0.84, 0.3, 0))
        # Safety chain eye and cargo hooks
        for z in (-0.8, 0.8):
            b.box("steel", (s * 0.785, Y - 0.04, z), (0.02, 0.05, 0.08))
    for z in (-L, L):
        b.box(d, (0, Y - 0.05, z), (1.5, 0.09, 0.06), 0.008)
    for z in (-0.6, 0.0, 0.6):
        b.box(d, (0, Y - 0.05, z), (1.46, 0.06, 0.05))
    b.tube(d, (-0.8, 0.3, 0), (0.8, 0.3, 0), 0.035, sides=6, caps="")
    for s in (-1, 1):
        b.box(d, (s * 0.66, 0.36, 0), (0.09, 0.12, 0.1))
    b.tube(g, (-HW, Y + 0.46, -L), (HW, Y + 0.46, -L), 0.022, sides=6)
    for off, h in ((0, -1), (0.004, 1)):
        b.quad("chainlink", [(-HW, Y + 0.02, -L + off), (HW, Y + 0.02, -L + off), (HW, Y + 0.45, -L + off), (-HW, Y + 0.45, -L + off)], (0, 0, h))
    # Ramp gate at the back
    p = m.part("Ramp", (0, Y - 0.02, L + 0.03)).swing((1, 0, 0), 118)
    for y in (Y + 0.02, Y + 0.46):
        p.tube(g, (-0.72, y, L + 0.02), (0.72, y, L + 0.02), 0.02, sides=6)
    for x in (-0.7, 0, 0.7):
        p.box(g, (x, Y + 0.24, L + 0.02), (0.035, 0.44, 0.035))
    for off, h in ((0.004, 1), (-0.004, -1)):
        p.quad("chainlink", [(-0.7, Y + 0.02, L + 0.02 + off), (0.7, Y + 0.02, L + 0.02 + off), (0.7, Y + 0.45, L + 0.02 + off), (-0.7, Y + 0.45, L + 0.02 + off)], (0, 0, h))
    # A-frame tongue, coupler, jack
    for s in (-1, 1):
        dx, dz = 0.6, 1.08
        with b.at((s * 0.31, Y - 0.05, -L - dz / 2), (0, s * math.degrees(math.atan2(dx, dz)), 0)):
            b.box(d, (0, 0, 0), (0.06, 0.08, math.hypot(dx, dz)), 0.008)
    b.box(d, (0, Y - 0.03, -2.4), (0.1, 0.09, 0.3), 0.016)
    b.box("steel", (0, Y - 0.06, -2.54), (0.09, 0.09, 0.09), 0.025)
    b.box("steel", (0, Y + 0.03, -2.42), (0.03, 0.06, 0.14), 0.008)
    b.tube("metal_yellow", (0.06, 0.12, -2.03), (0.06, Y + 0.16, -2.03), 0.034, sides=8)
    b.tube("steel", (0.06, 0.03, -2.03), (0.06, 0.16, -2.03), 0.02, sides=6)
    b.box(d, (0.06, 0.018, -2.03), (0.18, 0.036, 0.18), 0.008)
    b.tube("steel", (0.06, Y + 0.14, -2.03), (0.2, Y + 0.14, -2.03), 0.012, sides=5)
    b.tube("steel", (0.2, Y + 0.14, -2.03), (0.2, Y + 0.02, -2.03), 0.012, sides=5)
    turn(m)


KINDS = dict(
    car_rust=sedan("rust"), car_white=sedan("metal_white"), car_red=sedan("metal_red"), car_green=sedan("metal_olive"),
    car_burnt=sedan("char", {"light_amber": "screen_off", "plastic_yellow": "screen_off"}),
    police_car=police_car, ambulance=ambulance, truck_box=truck_box, bus=bus, forklift=forklift, hatchback=hatchback,
    pickup_truck=pickup_truck, delivery_van=delivery_van, military_truck=military_truck, motorcycle=motorcycle, bicycle=bicycle,
    fuel_tanker=fuel_tanker, vehicle_chassis=vehicle_chassis, utility_trailer=utility_trailer, helicopter_wreck=helicopter_wreck)
