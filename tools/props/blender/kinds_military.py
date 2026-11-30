"""Wave 4: checkpoint, military and utility props. (Street and yard furniture is in kinds_street.py.)"""
import math

from mathutils import Vector

from kinds_home import door, drawer, flat, screen
from kinds_street import both, jitter, ring, slab, wall_quad
from kinds_vehicles import hoop, loft


# ---------------------------------------------------------------- barriers

def concrete_roadblock(m):
    b, c, d = m.body, "concrete", "concrete_dark"
    b.box(d, (0, 0.05, 0), (1.3, 0.1, 1.1), 0.03, skip="-y")
    loft(b, c, [[(0.6, 0.09, 0.5), (-0.6, 0.09, 0.5), (-0.6, 0.09, -0.5), (0.6, 0.09, -0.5)],
                [(0.6, 0.8, 0.5), (-0.6, 0.8, 0.5), (-0.6, 0.8, -0.5), (0.6, 0.8, -0.5)]], "")
    loft(b, c, [[(0.6, 0.8, 0.5), (-0.6, 0.8, 0.5), (-0.6, 0.8, -0.5), (0.6, 0.8, -0.5)],
                [(0.52, 0.9, 0.42), (-0.52, 0.9, 0.42), (-0.52, 0.9, -0.42), (0.52, 0.9, -0.42)]], "b", 0.8)
    b.box("concrete_panel", (0, 0.905, 0), (0.96, 0.03, 0.76), 0.012, skip="-y")
    for x in (-0.36, 0.36):
        b.box("asphalt", (x, 0.04, 0), (0.22, 0.08, 1.12), skip="-y")
        for k in range(4):
            t, u = math.pi * k / 4, math.pi * (k + 1) / 4
            b.tube("rust", (x + math.cos(t) * 0.09, 0.915 + math.sin(t) * 0.1, 0), (x + math.cos(u) * 0.09, 0.915 + math.sin(u) * 0.1, 0), 0.017, sides=5, caps="")
    for s in (-1, 1):
        b.quad("paint_orange", [(-0.55, 0.5, s * 0.504), (0.05, 0.5, s * 0.504), (0.05, 0.64, s * 0.504), (-0.55, 0.64, s * 0.504)], (0, 0, s))
        b.quad("crack", [(0.2, 0.2, s * 0.504), (0.23, 0.2, s * 0.504), (0.32, 0.5, s * 0.504), (0.29, 0.5, s * 0.504)], (0, 0, s))
        b.quad("crack", [(0.29, 0.5, s * 0.504), (0.32, 0.5, s * 0.504), (0.28, 0.78, s * 0.504), (0.25, 0.78, s * 0.504)], (0, 0, s))
    slab(b, d, (0.55, 0.8, 0.45), (0.24, 0.16, 0.2), (20, 30, 15), 4)
    slab(b, d, (-0.55, 0.12, 0.46), (0.2, 0.12, 0.16), (0, 60, 8), 9)


def twall(m):
    b, c, d = m.body, "concrete", "concrete_dark"
    b.extrude(c, [(-0.6, 0), (0.6, 0), (0.6, 0.14), (0.22, 0.34), (0.15, 0.5), (0.13, 3.64), (0.09, 3.7), (-0.09, 3.7), (-0.13, 3.64), (-0.15, 0.5), (-0.22, 0.34), (-0.6, 0.14)], 1.5, "z", 0.02)
    for s in (-1, 1):
        # Stencil band, form seam and forklift pockets
        b.quad(d, [(s * 0.1365, 3.14, -0.62), (s * 0.1365, 3.14, 0.62), (s * 0.1345, 3.46, 0.62), (s * 0.1345, 3.46, -0.62)], (s, 0, 0))
        b.quad(d, [(s * 0.1465, 1.84, -0.74), (s * 0.1465, 1.84, 0.74), (s * 0.1465, 1.87, 0.74), (s * 0.1465, 1.87, -0.74)], (s, 0, 0))
        for z in (-0.38, 0.38):
            b.box(d, (s * 0.602, 0.065, z), (0.012, 0.09, 0.26), skip="-x" if s > 0 else "+x")


def sandbags(m):
    b = m.body
    for row in range(3):
        for k in range(5 - row % 2):
            x = -1.0 + k * 0.5 + (0.25 if row % 2 else 0.0)
            i = row * 5 + k
            w, d = 0.262 + jitter(i) * 0.006, 0.205 + jitter(i, 2) * 0.012
            with b.at((x, 0.135 + row * 0.235, 0), (jitter(i, 3) * 2, jitter(i, 4) * 5, jitter(i, 5) * 2)):
                # Pillow: square-cut ends, slumped middle
                def sec(q, sy, sz):
                    return [(q, -0.12 * sy, 0.75 * d * sz), (q, 0.0, d * sz), (q, 0.12 * sy, 0.7 * d * sz), (q, 0.12 * sy, -0.7 * d * sz), (q, 0.0, -d * sz), (q, -0.12 * sy, -0.75 * d * sz)]
                loft(b, "sandbag", [sec(-w, 0.78, 0.86), sec(-w * 0.74, 1.04, 1.0), sec(w * 0.74, 1.04, 1.0), sec(w, 0.78, 0.86)])


def tent_mil(m):
    b, t, c, g = m.body, "tarp_olive", "canvas", "metal_grey"
    # Two roof sheets in panels that sag between the poles
    zs = [-2.48, -1.24, 0.0, 1.24, 2.48]
    sag = [0.0, 0.06, 0.0, 0.06, 0.0]
    for s in (-1, 1):
        for (z0, d0), (z1, d1) in zip(list(zip(zs, sag)), list(zip(zs, sag))[1:]):
            rows = [((0.02, 2.25), 0.0), ((1.1, 1.06), 1.0), ((2.08, 0.02), 0.0)]
            for ((xa, ya), ka), ((xb, yb), kb) in zip(rows, rows[1:]):
                q = [(s * (xa - d0 * ka), ya - d0 * ka, z0), (s * (xb - d0 * kb), yb - d0 * kb, z0), (s * (xb - d1 * kb), yb - d1 * kb, z1), (s * (xa - d1 * ka), ya - d1 * ka, z1)]
                both(b, t, q, (s, 0.9, 0), 0.02)
        # Mud skirt, guy lines and pegs
        b.box(t, (s * 2.06, 0.05, 0), (0.07, 0.1, 4.96), skip="-y")
        for z in (-2.48, 2.48):
            b.box(c, (s * 1.05, 1.13, z), (0.05, 3.06, 0.04), rot=(0, 0, s * 42.6))
        b.quad(t, [(s * 0.02, 2.2, 2.46), (s * 1.9, 0.18, 2.46), (s * 1.5, 0.06, 2.49), (s * 0.95, 1.05, 2.48)], (0, 0, 1))
        b.quad(t, [(s * 0.02, 2.2, 2.45), (s * 1.9, 0.18, 2.45), (s * 1.5, 0.06, 2.48), (s * 0.95, 1.05, 2.47)], (0, 0, -1))
    both(b, t, [(-2.04, 0.02, -2.46), (2.04, 0.02, -2.46), (0, 2.22, -2.46)], (0, 0, -1), 0.02)
    b.box(c, (0, 2.22, 0), (0.1, 0.09, 4.98), 0.02)
    for z in (-2.42, 0, 2.42):
        b.tube(g, (0, 0, z), (0, 2.2, z), 0.032, sides=6, caps="")
        b.box(g, (0, 0.02, z), (0.16, 0.04, 0.16), skip="-y")


def boom_gate(m):
    b, w, r = m.body, "metal_white", "metal_red"
    b.box(w, (0, 0.05, 0), (0.4, 0.1, 0.4), 0.012, skip="-y")
    b.box(w, (0, 0.54, 0), (0.34, 0.92, 0.36), 0.025)
    b.box(r, (0, 0.62, 0.183), (0.22, 0.4, 0.012), 0.004, skip="-z")
    b.box(w, (0, 1.0, 0), (0.24, 0.2, 0.28), 0.02)
    for i in range(9):
        b.box(r if i % 2 == 0 else w, (0.12 + (i + 0.5) * 4.98 / 9, 1.0, 0), (4.98 / 9, 0.1 - i * 0.003, 0.09), 0, skip="-x +x" if 0 < i < 8 else ("+x" if i == 0 else "-x"))
    b.box(r, (-0.16, 1.0, 0), (0.08, 0.16, 0.14), 0.015)
    b.box(w, (4.95, 0.5, 0), (0.06, 1.0, 0.06), skip="-y")
    b.box(w, (4.95, 0.02, 0), (0.26, 0.04, 0.26), skip="-y")


def booth(m):
    b, w, r, g = m.body, "metal_white", "metal_red", "glass_dirty"
    b.box(w, (0, 0.05, 0), (2.24, 0.1, 2.24), 0.02, skip="-y")
    for c, s in (((0, 0.58, -1.05), (2.2, 0.98, 0.1)), ((-1.05, 0.58, 0), (0.1, 0.98, 2.2)), ((1.05, 0.58, 0), (0.1, 0.98, 2.2)), ((-0.6, 0.58, 1.05), (1.0, 0.98, 0.1))):
        b.box(w, c, s, 0.012)
    for x, z in ((-1.05, -1.05), (1.05, -1.05), (-1.05, 1.05), (1.05, 1.05)):
        b.box(w, (x, 1.1, z), (0.14, 2.1, 0.14), 0.02)
    b.box(w, (-0.12, 1.1, 1.05), (0.08, 2.1, 0.1), 0.01)
    b.box(w, (0, 2.08, 1.05), (2.1, 0.12, 0.1), 0.01)
    # Red band and panel ribs
    for s in (-1, 1):
        b.box(r, (s * 1.103, 0.86, 0), (0.012, 0.14, 1.94))
        for z in (-0.5, 0, 0.5):
            b.box(w, (s * 1.104, 0.42, z), (0.016, 0.6, 0.05))
        b.box(w, (s * 1.05, 2.08, 0), (0.1, 0.12, 2.1), 0.01)
    b.box(r, (0, 0.86, -1.103), (1.94, 0.14, 0.012))
    b.box(r, (-0.6, 0.86, 1.103), (0.86, 0.14, 0.012))
    b.box(w, (0, 2.08, -1.05), (2.1, 0.12, 0.1), 0.01)
    wall_quad(b, g, -0.98, -1.05, 0.98, -1.05, 1.07, 2.02)
    wall_quad(b, g, -1.05, -0.98, -1.05, 0.98, 1.07, 2.02)
    wall_quad(b, g, 1.05, -0.98, 1.05, 0.98, 1.07, 2.02)
    for c, s in (((0, 1.07, -1.05), (2.0, 0.05, 0.14)), ((-1.05, 1.07, 0), (0.14, 0.05, 2.0)), ((1.05, 1.07, 0), (0.14, 0.05, 2.0)),
                 ((0, 1.55, -1.05), (0.05, 0.96, 0.06)), ((-1.05, 1.55, 0), (0.06, 0.96, 0.05))):
        b.box(w, c, s)
    # Counter and a stool inside
    b.box(w, (0, 0.98, -0.78), (1.96, 0.05, 0.44), 0.01)
    b.box(w, (0.4, 0.7, -0.75), (0.4, 0.5, 0.36), 0.01)
    b.box(r, (0.1, 0.62, -0.1), (0.36, 0.07, 0.36), 0.02)
    b.tube(w, (0.1, 0.09, -0.1), (0.1, 0.6, -0.1), 0.04, sides=6, caps="")
    b.tube(w, (0.1, 0.09, -0.1), (0.1, 0.13, -0.1), 0.18, 0.14, 8, caps="b")
    b.box(w, (0, 2.2, 0), (2.5, 0.13, 2.5), 0.025)
    b.box(r, (0, 2.29, 0), (2.1, 0.09, 2.1), 0.025, skip="-y")


def floodlight(m):
    b, g = m.body, "metal_grey"
    b.tube(g, (0, 0.0, 0), (0, 4.2, 0), 0.058, 0.04, 8, caps="b")
    b.tube(g, (0, 1.2, 0), (0, 1.3, 0), 0.075, sides=8)
    for s in (-1, 1):
        b.tube(g, (0, 0.012, 0), (s * 0.6, 0.012, 0.6), 0.028, sides=5)
        b.tube(g, (s * 0.46, 0.02, 0.46), (0, 1.22, 0.02), 0.02, sides=5)
        b.box(g, (s * 0.58, 0.012, 0.58), (0.08, 0.04, 0.08), 0.008)
    b.box(g, (0, 4.14, 0.02), (0.9, 0.05, 0.05), 0.008)
    for s in (-1, 1):
        with b.at((s * 0.25, 4.24, 0.11), (25, 0, 0)):
            b.box(g, (0, 0, -0.03), (0.36, 0.26, 0.08), 0.025)
            b.shell(g, g, (0, 0, 0.035), (0.4, 0.3, 0.07), "+z", 0.025, 0.006, 0.05)
            for k in range(3):
                b.box(g, (0, -0.07 + k * 0.07, 0.062), (0.36, 0.01, 0.012))
            for x in (-0.1, 0, 0.1):
                b.box(g, (x, 0, -0.085), (0.02, 0.2, 0.04))
        b.box(g, (s * 0.25, 4.14, 0.07), (0.05, 0.12, 0.05))
    b.box(g, (0, 0.95, 0.07), (0.16, 0.22, 0.08), 0.012)


def barricade(m):
    b = m.body
    tilt = [(-4, 2.4), (3, 2.36), (-1.5, 2.4), (5, 2.3)]
    for i, (a, w) in enumerate(tilt):
        b.box("plywood", (0, 0.34 + i * 0.33, 0), (w, 0.26, 0.04), 0, rot=(0, 0, a))
    for x, a in ((-0.9, 1), (0.92, -2)):
        b.box("wood", (x, 0.8, -0.058), (0.1, 1.58, 0.08), 0, rot=(0, 0, a))


def razor_wire(m):
    b, g, d = m.body, "metal_galv", "steel_dark"
    L, r, turns, per = 3.0, 0.46, 9, 10
    n = turns * per
    pts = []
    for i in range(n + 1):
        t = i / n
        a = math.tau * turns * t
        q = r + 0.025 * math.sin(t * 37)
        pts.append(Vector((-L / 2 + L * t, 0.49 + math.sin(a) * q, math.cos(a) * q)))
    for i in range(n):
        p, q = pts[i], pts[i + 1]
        out = Vector((0, (p.y + q.y) / 2 - 0.49, (p.z + q.z) / 2)).normalized()
        # flat ribbon, seen from both sides
        both(b, g, [p - out * 0.007, q - out * 0.007, q + out * 0.007, p + out * 0.007], (1, 0, 0), 0.004)
        if i % 2 == 0:
            e = (q - p).normalized()
            c = (p + q) / 2
            b.quad("steel", [c - e * 0.03, c - e * 0.012 + out * 0.035, c + e * 0.012 + out * 0.035, c + e * 0.03], (1, 0, 0))
            b.quad("steel", [c - e * 0.03, c - e * 0.012 - out * 0.03, c + e * 0.012 - out * 0.03, c + e * 0.03], (-1, 0, 0))
    for x in (-1.42, 0.0, 1.42):
        for s in (-1, 1):
            b.tube(d, (x, 0.0, s * 0.42), (x, 0.97, -s * 0.42), 0.02, sides=5)
            b.box(d, (x, 0.012, s * 0.42), (0.12, 0.024, 0.15), skip="-y")
        b.box("rust", (x, 0.49, 0), (0.06, 0.07, 0.07), 0.01)
    b.tube(d, (-1.42, 0.49, 0), (1.42, 0.49, 0), 0.014, sides=4)


# ---------------------------------------------------------------- checkpoint

def searchlight(m):
    b, o, d = m.body, "metal_olive", "steel_dark"
    b.tube(d, (0, 0.0, 0), (0, 0.06, 0), 0.36, 0.3, 10)
    b.tube(o, (0, 0.05, 0), (0, 0.46, 0), 0.12, 0.085, 8, caps="")
    for i in range(4):
        with b.at((0, 0, 0), (0, 45 + i * 90, 0)):
            b.extrude(o, [(0.08, 0.05), (0.26, 0.05), (0.08, 0.28)], 0.02, "z")
    b.tube(d, (0, 0.44, 0), (0, 0.5, 0), 0.2, 0.17, 10, ch=0.01)
    b.box(o, (0, 0.52, 0), (0.7, 0.06, 0.15), 0.012)
    for s in (-1, 1):
        b.box(o, (s * 0.335, 0.74, 0), (0.05, 0.46, 0.13), 0.012)
        b.tube(d, (s * 0.29, 0.86, 0), (s * 0.375, 0.86, 0), 0.06, sides=8)
    with b.at((0, 0.86, 0), (-18, 0, 0)):
        n = 12
        loft(b, o, [[(x, y, z) for x, z, y in [(p[0], z0, p[2]) for p in ring(0, 0, 0, q, q, n)]] for z0, q in ((-0.4, 0.11), (-0.33, 0.22), (-0.24, 0.29), (0.18, 0.3))], "a")
        for z in (-0.18, -0.1, -0.02):
            hoop_z(b, d, z, 0.318, 0.02, 0.03, n)
        hoop_z(b, d, 0.2, 0.335, 0.05, 0.07, n)
        b.tube("metal_white", (0, 0, 0.05), (0, 0, 0.17), 0.1, 0.28, n, caps="")
        b.quad("metal_white", [(p[0], p[2], 0.16) for p in ring(0, 0, 0, 0.285, 0.285, n)], (0, 0, 1))
        b.tube("light_warm", (0, 0, 0.15), (0, 0, 0.195), 0.09, 0.07, 8, caps="b")
        b.quad("glass", [(p[0], p[2], 0.215) for p in ring(0, 0, 0, 0.29, 0.29, n)], (0, 0, 1))
        for x in (-0.14, 0, 0.14):
            b.box(d, (x, 0, 0.232), (0.012, 0.52 if x else 0.58, 0.01))
        b.box("steel", (0, 0.345, -0.1), (0.24, 0.02, 0.025), 0.005)
        for s in (-1, 1):
            b.box("steel", (s * 0.11, 0.315, -0.1), (0.02, 0.06, 0.02))
    b.path("polymer", [(0.1, 0.46, -0.08), (0.2, 0.25, -0.2), (0.22, 0.03, -0.26)], 0.014, 5)


def hoop_z(b, mat, z, r, thick, w, n=12):
    """Ring round the z axis, outer radius r."""
    rows = [[(p[0], p[2], zz) for p in ring(0, 0, 0, rr, rr, n)] for zz, rr in ((z - w / 2, r - thick), (z - w / 2, r), (z + w / 2, r), (z + w / 2, r - thick))]
    for k in range(3):
        p, q = rows[k], rows[k + 1]
        for i in range(n):
            j = (i + 1) % n
            rad = Vector((p[i][0] + p[j][0], p[i][1] + p[j][1], 0))
            b.quad(mat, [p[i], p[j], q[j], q[i]], (0, 0, -1) if k == 0 else rad if k == 1 else (0, 0, 1), 0.5 if k != 1 else 0)
    p, q = rows[3], rows[0]
    for i in range(n):
        j = (i + 1) % n
        b.quad(mat, [p[i], p[j], q[j], q[i]], (-p[i][0] - p[j][0], -p[i][1] - p[j][1], 0))


def ballistic_shield(m):
    b, k, d = m.body, "metal_black", "steel_dark"
    with b.at((0, 0, 0), (-9, 0, 0)):
        out = [(-0.27, 0.03), (0.27, 0.03), (0.3, 0.1), (0.3, 1.04), (0.21, 1.2), (-0.21, 1.2), (-0.3, 1.04), (-0.3, 0.1)]
        b.extrude(k, out, 0.036, "z", 0.01)
        b.box(d, (0, 1.0, 0.02), (0.38, 0.19, 0.03), 0.01)
        b.box("glass_blue", (0, 1.0, 0.034), (0.29, 0.11, 0.008))
        b.box(d, (0, 1.0, -0.02), (0.36, 0.17, 0.02), 0.006)
        b.box("plastic_grey", (0, 0.5, 0.02), (0.42, 0.1, 0.008), 0.003, skip="-z")
        for s in (-1, 1):
            b.box("rubber", (s * 0.285, 0.57, 0), (0.035, 0.94, 0.05), 0.006)
            for y in (0.2, 0.75):
                b.box(d, (s * 0.2, y, 0.02), (0.03, 0.03, 0.012), skip="-z")
        b.box("rubber", (0, 0.045, 0), (0.54, 0.05, 0.05), 0.006)
        b.box(d, (0, 0.6, -0.035), (0.07, 0.3, 0.04), 0.006)
        b.tube("polymer", (-0.09, 0.6, -0.11), (0.09, 0.6, -0.11), 0.022, sides=6)
        for s in (-1, 1):
            b.box(d, (s * 0.085, 0.6, -0.06), (0.02, 0.03, 0.1))
        b.box("fabric_grey", (0, 0.8, -0.045), (0.22, 0.14, 0.06), 0.02)
        b.box("fabric_grey", (0, 0.4, -0.04), (0.16, 0.06, 0.05), 0.015)
    for s in (-1, 1):
        b.tube(d, (s * 0.14, 0.62, -0.1), (s * 0.2, 0.012, -0.455), 0.015, sides=5)
        b.box(d, (s * 0.14, 0.62, -0.11), (0.05, 0.05, 0.03))
    b.tube(d, (-0.2, 0.014, -0.455), (0.2, 0.014, -0.455), 0.014, sides=5)


def field_radio(m):
    b, o, d, k = m.body, "metal_olive", "steel_dark", "polymer"
    b.box(o, (0, 0.14, 0), (0.4, 0.28, 0.24), 0.016, skip="")
    b.box(d, (0, 0.14, 0.122), (0.37, 0.24, 0.012), 0.004, skip="-z")
    b.box("screen_off", (-0.1, 0.21, 0.13), (0.14, 0.05, 0.006), skip="-z")
    for i in range(3):
        x = -0.14 + i * 0.1
        b.tube(k, (x, 0.1, 0.125), (x, 0.1, 0.152), 0.032, 0.027, 8, caps="b")
        b.box("paint_white", (x, 0.115, 0.153), (0.006, 0.02, 0.003), skip="-z")
    for r in range(3):
        for c in range(3):
            b.box(k, (0.09 + c * 0.04, 0.2 - r * 0.032, 0.131), (0.028, 0.02, 0.008), skip="-z")
    b.tube("brass", (0.15, 0.07, 0.125), (0.15, 0.07, 0.145), 0.022, sides=6, caps="b")
    b.box("light_red", (0.03, 0.21, 0.13), (0.016, 0.016, 0.008), skip="-z")
    for s in (-1, 1):
        # Guard frames at both ends, carry straps
        for z in (-0.12, 0.13):
            b.box(d, (s * 0.2, 0.145, z), (0.022, 0.3, 0.022), 0.004)
        for y in (0.01, 0.285):
            b.box(d, (s * 0.2, y, 0.005), (0.022, 0.022, 0.27), 0.004)
        b.box("fabric_olive", (s * 0.11, 0.285, 0), (0.04, 0.012, 0.25))
        b.box("fabric_olive", (s * 0.11, 0.14, -0.123), (0.04, 0.28, 0.008))
    b.box(o, (0, 0.19, -0.13), (0.26, 0.02, 0.02))
    # Handset and cord
    b.box(k, (0.23, 0.15, 0.03), (0.03, 0.17, 0.05), 0.008)
    for y in (0.25, 0.06):
        b.box(k, (0.243, y, 0.03), (0.06, 0.055, 0.07), 0.014)
    b.path(k, [(0.245, 0.04, 0.05), (0.262, 0.015, 0.1), (0.24, 0.012, 0.16), (0.16, 0.012, 0.18), (0.1, 0.04, 0.145), (0.1, 0.06, 0.125)], 0.008, 5)
    b.tube("steel", (-0.15, 0.275, -0.07), (-0.15, 0.33, -0.07), 0.022, sides=6, caps="b")
    b.tube(k, (-0.15, 0.32, -0.07), (-0.16, 0.8, -0.1), 0.008, 0.006, 4, caps="")
    b.tube(k, (-0.16, 0.8, -0.1), (-0.2, 1.3, -0.13), 0.006, 0.003, 4, caps="b")


def weapon_rack(m):
    b, o, d = m.body, "metal_olive", "steel_dark"
    b.box(o, (0, 0.05, 0), (1.3, 0.1, 0.42), 0.012, skip="-y")
    b.box("rubber", (0, 0.105, 0.05), (1.2, 0.02, 0.2), skip="-y")
    for i in range(8):
        b.box(d, (-0.63 + i * 0.18, 0.125, 0.05), (0.016, 0.03, 0.22), skip="-y")
    for s in (-1, 1):
        b.box(o, (s * 0.62, 0.72, -0.15), (0.06, 1.3, 0.06), 0.01)
        with b.at((s * 0.62, 0, 0)):
            b.extrude(o, [(-0.12, 0.09), (0.18, 0.09), (0.18, 0.13), (-0.12, 0.52)], 0.03, "x")
    b.box(o, (0, 0.5, -0.16), (1.24, 0.07, 0.03), 0.006)
    b.box(o, (0, 1.36, -0.15), (1.3, 0.04, 0.06), 0.008)
    b.box(o, (0, 1.28, -0.09), (1.26, 0.06, 0.14), 0.008)
    # Padded fork for each rifle
    for i in range(8):
        b.box(o, (-0.63 + i * 0.18, 1.28, 0.01), (0.02, 0.05, 0.1))
        if i < 7:
            b.box("polymer", (-0.54 + i * 0.18, 1.28, -0.015), (0.15, 0.05, 0.016), skip="-z")
    b.tube("steel", (-0.64, 1.3, 0.06), (0.64, 1.3, 0.06), 0.012, sides=6)
    for s in (-1, 1):
        b.box(d, (s * 0.615, 1.29, 0.03), (0.05, 0.08, 0.09), 0.006)
    b.box("brass", (0.615, 1.23, 0.06), (0.05, 0.055, 0.024), 0.006)
    for x in (-0.56, 0.56):
        for y in (0.5,):
            b.box(d, (x, y, -0.142), (0.04, 0.04, 0.008), skip="-z")


def can(p, x, y, z, lid=None, ch=0.0):
    """Ammo can, long side along x, standing at y."""
    o, d = "metal_olive", "steel_dark"
    if lid:
        p.shell(o, d, (x, y + 0.083, z), (0.3, 0.166, 0.17), "+y", 0.008)
        p.box("steel", (x, y + 0.11, z), (0.26, 0.02, 0.13))
    else:
        p.box(o, (x, y + 0.083, z), (0.3, 0.166, 0.17), 0, skip="+y -y")
    q = lid or p
    q.box(o, (x, y + 0.183, z), (0.32, 0.034, 0.185), ch)
    q.box("steel", (x, y + 0.207, z), (0.12, 0.016, 0.02), skip="-y")
    p.box("steel", (x + 0.152, y + 0.12, z), (0.012, 0.08, 0.04))
    p.box("paint_white", (x, y + 0.08, z + 0.0865), (0.16, 0.04, 0.003), skip="-z")


def ammo_pallet(m):
    b, d = m.body, "steel_dark"
    for k in range(7):
        b.box("wood", (-0.51 + k * 0.17, 0.122, 0), (0.135, 0.024, 1.0), 0)
    for z in (-0.42, 0.0, 0.42):
        b.box("wood_dark", (0, 0.055, z), (1.2, 0.11, 0.09))
    for y in range(4):
        for r in range(3):
            for c in range(3):
                x, z = -0.36 + c * 0.36, -0.3 + r * 0.3
                if y == 3 and (c + r * 2) % 4 == 3:
                    continue
                if y < 3 and r == 1 and c == 1:
                    continue        # never seen
                yy = 0.137 + y * 0.205
                if y == 3 and (c, r) in ((0, 2), (2, 1)):
                    p = m.part("Lid%d%d" % (c, r), (x - 0.155, yy + 0.166, z)).swing((0, 0, 1), 105 if c == 0 else 80)
                    can(b, x, yy, z, p, 0.008)
                else:
                    can(b, x, yy, z, None, 0.008 if y == 3 else 0)
    for z in (-0.3, 0.3):
        for s in (-1, 1):
            b.box(d, (s * 0.526, 0.52, z), (0.012, 0.8, 0.03), skip="-y")
    for x in (-0.36, 0.36):
        for s in (-1, 1):
            b.box(d, (x, 0.45, s * 0.405), (0.04, 0.66, 0.01), skip="-y")


def military_locker(m):
    b, o, d = m.body, "metal_olive", "steel_dark"
    b.box(d, (0, 0.03, 0), (0.65, 0.06, 0.58), 0.008, skip="-y")
    b.shell(o, d, (0, 0.97, -0.01), (0.62, 1.86, 0.54), "+z", 0.025, 0.012)
    for s in (-1, 1):
        for y in (0.09, 1.885):
            for z in (-0.265, 0.245):
                b.box(d, (s * 0.3, y, z), (0.045, 0.09, 0.045), 0.006)
    # Inside: shelf, rail, a kit bag
    b.box(o, (0, 1.55, -0.02), (0.57, 0.02, 0.48))
    b.tube("steel", (-0.28, 1.46, 0), (0.28, 1.46, 0), 0.012, sides=5, caps="")
    b.box(o, (-0.04, 0.22, -0.02), (0.42, 0.26, 0.36), 0.05)
    b.box(o, (0.1, 1.64, -0.04), (0.26, 0.16, 0.3), 0.02)
    p = door(m, "Door", o, (0, 0.98, 0.285), 0.57, 1.78, 0.024, -1, 108)
    p.box(o, (0, 0.98, 0.287), (0.4, 1.0, 0.008), 0.003, skip="-z")
    for k in range(5):
        for y in (1.76 - k * 0.04, 0.34 - k * 0.04):
            p.box(d, (0, y, 0.287), (0.32, 0.018, 0.008), skip="-z")
    for y in (0.36, 1.0, 1.62):
        p.tube("steel", (-0.29, y - 0.05, 0.288), (-0.29, y + 0.05, 0.288), 0.016, sides=6)
    p.box("steel", (0.22, 1.06, 0.293), (0.09, 0.16, 0.016), 0.004)
    p.box("steel", (0.22, 1.1, 0.31), (0.1, 0.024, 0.022), 0.004)
    p.box("brass", (0.22, 1.01, 0.314), (0.06, 0.06, 0.03), 0.006)
    p.box("steel", (0.22, 1.05, 0.314), (0.04, 0.03, 0.012))
    p.box("paint_white", (-0.06, 1.38, 0.293), (0.28, 0.08, 0.005), skip="-z")
    p.box("rust", (-0.1, 0.13, 0.287), (0.28, 0.04, 0.006), skip="-z")


# ---------------------------------------------------------------- utilities

def generator(m):
    b, o, d, k = m.body, "metal_olive", "steel_dark", "polymer"
    for s in (-1, 1):
        b.box(d, (0, 0.05, s * 0.46), (2.3, 0.1, 0.16), 0.014, skip="-y")
        b.box(d, (s * 1.1, 0.05, 0), (0.1, 0.1, 0.8), skip="-y")
    b.box(d, (0, 0.09, 0), (2.1, 0.06, 0.9), skip="-y")
    b.box(o, (0, 0.62, 0), (2.2, 1.0, 0.96), 0.05)
    b.box(o, (0, 1.125, 0), (2.0, 0.05, 0.8), 0.02, skip="-y")
    for s in (-1, 1):
        z = s * 0.484
        # Louvred doors on both sides
        for x0 in (-0.6, 0.45):
            b.box(o, (x0, 0.64, z), (0.95 if x0 < 0 else 0.9, 0.78, 0.02), 0.006)
        for i in range(8):
            b.box(k, (-0.95 + i * 0.1, 0.7, s * 0.497), (0.05, 0.5, 0.012), skip="+z" if s < 0 else "-z")
        b.box(d, (-0.16, 0.64, s * 0.505), (0.04, 0.14, 0.03), 0.006)
        b.box(d, (0.84, 0.64, s * 0.505), (0.04, 0.14, 0.03), 0.006)
        b.box("warning_yellow", (0.5, 0.88, s * 0.497), (0.36, 0.12, 0.008), skip="+z" if s < 0 else "-z")
        b.box(d, (s * 0.7, 1.15, 0.34), (0.1, 0.06, 0.06), 0.01)
        b.box(d, (s * 0.7, 1.15, -0.34), (0.1, 0.06, 0.06), 0.01)
        b.box(o, (s * 0.2, 0.2, z), (0.5, 0.04, 0.02))
    # Control panel, radiator end, exhaust
    b.box(d, (0.45, 0.6, 0.5), (0.5, 0.28, 0.016), 0.005, skip="-z")
    for i in range(3):
        b.tube(k, (0.3 + i * 0.15, 0.64, 0.505), (0.3 + i * 0.15, 0.64, 0.52), 0.05, sides=8, caps="b")
    b.box(k, (-1.105, 0.64, 0), (0.02, 0.7, 0.7), skip="+x")
    for i in range(6):
        b.box(d, (-1.12, 0.38 + i * 0.105, 0), (0.016, 0.03, 0.72), skip="+x")
    b.tube("rust", (0.8, 1.12, 0.2), (0.8, 1.62, 0.2), 0.055, sides=8, caps="")
    b.tube("rust", (0.8, 1.28, 0.2), (0.8, 1.5, 0.2), 0.09, sides=8, ch=0.015)
    b.box("rust", (0.8, 1.66, 0.2), (0.13, 0.02, 0.13), rot=(0, 0, -24))
    b.tube(d, (-0.7, 1.12, 0), (-0.7, 1.2, 0), 0.07, sides=8, caps="b")


def fuel_tank(m):
    b, w = m.body, "metal_white"
    n = 12

    def rz(z, q):
        return [(p[0], 1.3 + p[2], z) for p in ring(0, 0, 0, q, q, n)]
    loft(b, w, [rz(-2.5, 0.72), rz(-2.4, 0.9), rz(-2.22, 1.0), rz(2.22, 1.0), rz(2.4, 0.9), rz(2.5, 0.72)])
    for z in (-1.8, 1.8):
        with b.at((0, 0, z)):
            b.extrude("concrete", [(-0.95, 0), (0.95, 0), (0.95, 0.75), (0.85, 0.78), (0.55, 0.5), (0.2, 0.36), (-0.2, 0.36), (-0.55, 0.5), (-0.85, 0.78), (-0.95, 0.75)], 0.4, "z", 0.02)
    for z in (-1.8, -0.6, 0.6, 1.8):
        loft(b, "steel", [rz(z - 0.04, 1.008), rz(z + 0.04, 1.008)], "")
    for s in (-1, 1):
        b.box("warning_yellow", (s * 0.972, 1.3, 0.0), (0.03, 0.4, 0.95))
    b.tube("steel", (0, 2.2, 1.5), (0, 2.72, 1.5), 0.07, sides=8, caps="")
    b.tube("steel", (0, 2.7, 1.5), (0, 2.8, 1.5), 0.12, 0.05, 8)
    b.tube("steel", (0, 2.24, 0), (0, 2.36, 0), 0.28, sides=10, ch=0.02)
    b.box("steel", (0, 2.38, 0), (0.3, 0.03, 0.05))
    # Ladder, outlet valve
    for s in (-1, 1):
        b.box("steel", (s * 0.18, 1.1, 2.53), (0.04, 2.2, 0.03), skip="-y")
        b.box("steel", (s * 0.18, 2.2, 2.42), (0.04, 0.04, 0.3))
    for i in range(7):
        b.box("steel", (0, 0.25 + i * 0.3, 2.53), (0.34, 0.03, 0.025))
    b.tube("steel", (0.6, 0.62, -2.2), (0.6, 0.3, -2.2), 0.05, sides=6)
    b.tube("steel", (0.6, 0.32, -2.2), (0.6, 0.32, -2.46), 0.045, sides=6)
    b.tube("steel", (0.6, 0.4, -2.36), (0.6, 0.44, -2.36), 0.1, sides=8)
    b.tube("steel", (0.6, 0.3, -2.36), (0.6, 0.42, -2.36), 0.025, sides=5, caps="")


def water_tank(m):
    b, w, d, r = m.body, "wood_dark", "steel_dark", "roof_felt"
    n = 12
    b.tube(w, (0, 2.16, 0), (0, 5.12, 0), 1.58, 1.52, n, caps="a")
    for y, q in ((2.4, 1.59), (3.1, 1.578), (3.8, 1.562), (4.5, 1.548)):
        b.tube(d, (0, y, 0), (0, y + 0.07, 0), q, sides=n)
    for i in range(n):
        a = i * math.tau / n
        with b.at((0, 0, 0), (0, -math.degrees(a), 0)):
            b.box(w, (1.515, 3.64, 0), (0.05, 2.94, 0.06), rot=(0, 0, 1.2))
    b.tube(r, (0, 5.06, 0), (0, 5.16, 0), 1.64, 1.62, n)
    b.tube(r, (0, 5.16, 0), (0, 5.9, 0), 1.62, 0.1, n, caps="b")
    b.tube(d, (0, 5.88, 0), (0, 6.0, 0), 0.12, 0.04, 6)
    b.box(d, (0, 2.1, 0), (2.8, 0.12, 2.8), 0.02)
    for i in range(4):
        a = (i + 0.5) * math.tau / 4
        a2 = (i + 1.5) * math.tau / 4
        p, q = (math.cos(a) * 1.5, math.sin(a) * 1.5), (math.cos(a2) * 1.5, math.sin(a2) * 1.5)
        b.tube(d, (p[0], 0, p[1]), (p[0] * 0.9, 2.1, p[1] * 0.9), 0.075, sides=6, caps="")
        b.box(d, (p[0], 0.03, p[1]), (0.26, 0.06, 0.26), 0.01, skip="-y")
        b.tube(d, (p[0] * 0.98, 0.4, p[1] * 0.98), (q[0] * 0.91, 1.9, q[1] * 0.91), 0.025, sides=5)
        b.tube(d, (q[0] * 0.98, 0.4, q[1] * 0.98), (p[0] * 0.91, 1.9, p[1] * 0.91), 0.025, sides=5)
        b.tube(d, (p[0] * 0.95, 1.1, p[1] * 0.95), (q[0] * 0.95, 1.1, q[1] * 0.95), 0.03, sides=5)
    b.tube(d, (0, 0, 0), (0, 2.2, 0), 0.09, sides=8, caps="")
    for s in (-1, 1):
        b.box(d, (s * 0.18, 3.6, 1.6), (0.04, 3.1, 0.04))
    for i in range(9):
        b.box(d, (0, 2.25 + i * 0.34, 1.6), (0.34, 0.03, 0.03))


def hvac(m):
    b, g, d, k = m.body, "metal_grey", "steel_dark", "polymer"
    for s in (-1, 1):
        b.box(d, (0, 0.06, s * 0.66), (2.56, 0.12, 0.16), 0.01, skip="-y")
    b.box(g, (0, 0.84, 0), (2.6, 1.46, 1.58), 0.05)
    for s in (-1, 1):
        x = s * 0.62
        b.tube(d, (x, 1.55, 0), (x, 1.65, 0), 0.53, sides=12, caps="")
        b.quad(k, ring(1.6, x, 0, 0.53, 0.53, 12, 0.0), (0, 1, 0))
        for i in range(5):
            with b.at((x, 1.615, 0), (0, i * 72, 0)):
                b.box(d, (0.25, 0, 0), (0.42, 0.02, 0.14), rot=(16, 0, 0))
        b.tube(d, (x, 1.59, 0), (x, 1.645, 0), 0.1, sides=8, caps="b")
        for i in range(4):
            with b.at((x, 1.645, 0), (0, i * 45, 0)):
                b.box(d, (0, 0, 0), (1.04, 0.012, 0.02))
        # Coil grilles on the long sides
        z = s * 0.792
        b.box(k, (-0.35, 0.82, z), (1.6, 1.14, 0.012), skip="+z" if s < 0 else "-z")
        for i in range(12):
            b.box(d, (-0.35, 0.3 + i * 0.094, s * 0.8), (1.6, 0.04, 0.014), skip="+z" if s < 0 else "-z")
        for xx in (-1.15, 0.45):
            b.box(g, (xx, 0.82, s * 0.8), (0.05, 1.2, 0.02))
        b.box(g, (0.86, 0.95, z), (0.66, 0.9, 0.022), 0.008)
        b.box(d, (1.1, 0.95, s * 0.806), (0.03, 0.12, 0.012))


def transformer(m):
    b, g, w = m.body, "metal_grey", "plastic_white"
    b.box(g, (0, 0.05, 0), (1.8, 0.1, 1.4), 0.015, skip="-y")
    b.box(g, (0, 1.04, -0.02), (1.7, 1.9, 1.3), 0.05)
    b.box(g, (0, 1.98, -0.02), (1.8, 0.07, 1.4), 0.015)
    for i in range(6):
        b.box(g, (-0.7 + i * 0.28, 1.05, 0.73), (0.08, 1.5, 0.2), 0.012)
        b.box(g, (-0.7 + i * 0.28, 1.05, -0.665), (0.08, 1.4, 0.05))
    for y in (0.4, 1.7):
        b.box(g, (0, y, 0.66), (1.5, 0.07, 0.07))
    for x in (-0.5, 0.0, 0.5):
        b.tube(w, (x, 2.0, 0), (x, 2.46, 0), 0.06, 0.045, 8, caps="")
        for k in range(3):
            b.tube(w, (x, 2.08 + k * 0.12, 0), (x, 2.12 + k * 0.12, 0), 0.11, 0.07, 8)
        b.tube(g, (x, 2.44, 0), (x, 2.5, 0), 0.035, sides=6, caps="b")
    b.tube(g, (-0.55, 2.12, -0.45), (0.45, 2.12, -0.45), 0.12, sides=8, ch=0.02)
    for x in (-0.35, 0.3):
        b.box(g, (x, 2.03, -0.45), (0.08, 0.12, 0.2))
    for s in (-1, 1):
        b.box("warning_yellow", (s * 0.853, 1.35, 0), (0.012, 0.36, 0.42))
        b.box(g, (s * 0.86, 1.75, 0.3), (0.06, 0.08, 0.14), 0.01)
        b.box(g, (s * 0.855, 1.75, -0.3), (0.06, 0.08, 0.14), 0.01)
    b.box(g, (0.855, 0.75, 0.2), (0.07, 0.5, 0.4), 0.015)


def switchgear_cab(m):
    b, g, d = m.body, "metal_grey", "steel_dark"
    b.box(d, (0, 0.04, 0), (2.4, 0.08, 0.56), skip="-y")
    b.box(g, (0, 1.99, 0), (2.4, 0.02, 0.6))
    for i in range(4):
        x = -0.9 + i * 0.6
        b.shell(g, d, (x, 1.03, -0.02), (0.598, 1.9, 0.54), "+z", 0.02)
        b.box(g, (x, 1.1, -0.2), (0.48, 1.5, 0.03))
        # Bus bars and breakers inside
        for k in range(3):
            b.box(d, (x - 0.12 + k * 0.12, 1.2, -0.17), (0.04, 1.0, 0.03))
        for k in range(2):
            b.box(d, (x, 0.75 + k * 0.5, -0.12), (0.34, 0.22, 0.12), 0.01)
        p = door(m, "Door%d" % (i + 1), g, (x, 1.03, 0.275), 0.572, 1.86, 0.026, -1, [0, 100, 0, 72][i] or 12)
        p.box(d, (x + 0.2, 1.05, 0.288), (0.035, 0.18, 0.026), 0.005)
        p.box("light_red", (x, 1.7, 0.286), (0.05, 0.05, 0.02), 0.006)
        p.box(d, (x, 1.45, 0.281), (0.22, 0.16, 0.01), 0.003, skip="-z")
        for k in range(4):
            p.box(d, (x, 0.28 + k * 0.05, 0.279), (0.36, 0.02, 0.008), skip="-z")
        p.box("warning_yellow", (x, 1.12, 0.28), (0.2, 0.2, 0.006), skip="-z")
        p.box(g, (x, 0.78, 0.28), (0.4, 0.34, 0.01), 0.003, skip="-z")


def rack_pallet(m):
    b, u, yl = m.body, "metal_blue", "metal_yellow"
    for s in (-1, 1):
        x = s * 1.4
        for z in (-0.5, 0.5):
            b.box(u, (x, 2.25, z), (0.09, 4.5, 0.08), 0.01)
            b.box(u, (x, 0.02, z), (0.1, 0.04, 0.1), skip="-y")
        for i in range(5):
            y0 = 0.3 + i * 0.82
            e = 1 if i % 2 else -1
            b.tube(u, (x, y0, -0.48 * e), (x, y0 + 0.8, 0.48 * e), 0.02, sides=4, caps="")
        b.box(u, (x, 0.25, 0), (0.05, 0.05, 0.96))
        b.box(u, (x, 4.42, 0), (0.05, 0.05, 0.96))
    for i, y in enumerate((0.0, 1.5, 3.0)):
        for z in (-0.5, 0.5):
            b.box(yl, (0, y + 0.12, z), (2.78, 0.11, 0.06), 0.008)
            for s in (-1, 1):
                b.box(yl, (s * 1.37, y + 0.12, z + (0.02 if z > 0 else -0.02)), (0.05, 0.2, 0.06))
        for k in range(2):
            px = -0.7 + k * 1.4
            for q in range(3):
                b.box("wood", (px - 0.5 + q * 0.5, y + 0.22, 0), (0.1, 0.09, 1.0))
            for q in range(5):
                b.box("wood", (px, y + 0.28, -0.42 + q * 0.21), (1.2, 0.025, 0.15))
            if i == 2 and k == 1:
                continue
            if k == 0:
                n = 2 if i != 1 else 1
                for a in (-1, 1):
                    for c in range(n):
                        h = 0.44 if n == 2 else 0.62
                        with b.at((px + a * 0.275, y + 0.295 + h / 2 + c * (h + 0.005), 0), (0, a * 1.5 * (c + 1), 0)):
                            b.box("cardboard", (0, 0, 0), (0.53, h, 0.92), 0.012)
            else:
                # tarpaulined load, gathered in towards its top
                y0, h = y + 0.295, 0.9 - 0.2 * i
                lo, hi = (0.55, 0.475), (0.48, 0.4)
                loft(b, "tarp_olive", [[(px + s * lo[0], y0, t * lo[1]) for s, t in ((1, 1), (-1, 1), (-1, -1), (1, -1))],
                                       [(px + s * 0.54, y0 + h * 0.8, t * 0.46) for s, t in ((1, 1), (-1, 1), (-1, -1), (1, -1))],
                                       [(px + s * hi[0], y0 + h, t * hi[1]) for s, t in ((1, 1), (-1, 1), (-1, -1), (1, -1))]])
                for x in (-0.25, 0.25):
                    b.box(yl, (px + x, y0 + h * 0.4, 0.472), (0.04, h * 0.8, 0.012))


def pallet_deck(b, y, rot=0.0, full=True):
    with b.at((0, y, 0), (0, rot, 0)):
        for k in range(3):
            b.box("wood", (-0.55 + k * 0.55, 0.06 if full else 0.042, 0), (0.1, 0.08 if full else 0.116, 1.0), 0, skip="+y -y")
            if full:
                b.box("wood", (0, 0.01, -0.45 + k * 0.45), (1.2, 0.02, 0.1), skip="-y")
        for k in range(5):
            b.box("plywood", (0, 0.113, -0.43 + k * 0.215), (1.2, 0.026, 0.14), 0.0, skip="" if full else "-y")


def pallet(m):
    pallet_deck(m.body, 0.0)


def pallet_stack(m):
    for i in range(5):
        pallet_deck(m.body, i * 0.143, jitter(i, 2) * 1.8, i == 0)


# ---------------------------------------------------------------- guard room

def guard_desk(m):
    b, g, w = m.body, "metal_grey", "wood"
    b.box(g, (0, 0.55, 0.32), (2.0, 1.1, 0.07), 0.012, skip="-y")
    b.box("wood_dark", (0, 1.135, 0.34), (2.08, 0.07, 0.26), 0.014)
    b.box("metal_blue", (0, 0.86, 0.362), (1.9, 0.16, 0.02), 0.006, skip="-z")
    for x in (-0.5, 0.5):
        b.box(g, (x, 0.42, 0.36), (0.9, 0.62, 0.016), 0.006, skip="-z")
    b.box("polymer", (0, 0.04, 0.35), (2.0, 0.08, 0.04), skip="-y -z")
    b.box(g, (-0.97, 0.37, -0.25), (0.06, 0.74, 1.1), 0.01, skip="-y")
    b.box(g, (0.97, 0.37, 0.0), (0.06, 0.74, 0.6), 0.01, skip="-y")
    b.box(w, (0, 0.76, 0.0), (2.0, 0.04, 0.6), 0.01)
    b.box(w, (-0.68, 0.76, -0.5), (0.62, 0.04, 0.62), 0.01)
    # Drawer pedestal, facing the guard
    b.shell(g, "polymer", (-0.68, 0.38, -0.5), (0.54, 0.7, 0.52), "-z", 0.02)
    for k in range(3):
        y = 0.62 - k * 0.225
        p = m.part("Drawer%d" % (k + 1), (-0.68, y, -0.77)).slide((0, 0, [-0.3, -0.16, 0][k] or -0.02))
        p.box(g, (-0.68, y, -0.773), (0.5, 0.205, 0.024), 0.006)
        p.shell(g, "polymer", (-0.68, y - 0.015, -0.55), (0.46, 0.14, 0.4), "+y", 0.014)
        p.box("steel", (-0.68, y + 0.03, -0.79), (0.16, 0.022, 0.022))
    for x in (-0.34, 0.2):
        with b.at((x, 1.0, -0.02), (0, 180, 0)):
            b.box("polymer", (0, 0, -0.02), (0.4, 0.28, 0.04), 0.012)
            screen(b, "polymer", "screen_off", 0, 0, 0.025, 0.43, 0.31, 0.025, 0.01)
            b.box("polymer", (0, 0, 0.004), (0.43, 0.31, 0.02), skip="+z")
        b.box("polymer", (x, 0.83, 0.0), (0.06, 0.12, 0.04))
        b.box("polymer", (x, 0.787, 0.0), (0.22, 0.016, 0.16), 0.005)
        b.box("plastic_grey", (x, 0.787, -0.2), (0.38, 0.018, 0.13), 0.005)
    # Phone, clipboard, sign-in sheets
    b.box("plastic_grey", (0.68, 0.81, -0.06), (0.2, 0.06, 0.2), 0.016)
    b.box("polymer", (0.68, 0.855, -0.1), (0.22, 0.035, 0.05), 0.01)
    b.box("paper", (-0.68, 0.784, -0.45), (0.22, 0.008, 0.3), rot=(0, 14, 0), skip="-y")
    b.box("paper", (0.5, 1.174, 0.34), (0.3, 0.008, 0.2), rot=(0, -8, 0), skip="-y")


def metal_detector(m):
    b, p, k, d = m.body, "plastic_grey", "polymer", "steel_dark"
    for s in (-1, 1):
        x = s * 0.47
        b.box(p, (x, 1.02, 0), (0.1, 1.96, 0.5), 0.025)
        b.box(k, (x, 0.04, 0), (0.2, 0.08, 0.62), 0.016, skip="-y")
        sk = "+x" if s > 0 else "-x"
        b.box(d, (x - s * 0.051, 1.02, 0), (0.008, 1.74, 0.34), 0, skip=sk)
        for q in range(5):
            b.box(k, (x - s * 0.055, 0.35 + q * 0.33, 0), (0.01, 0.05, 0.36), skip=sk)
        b.box(k, (x, 1.45, 0.25), (0.07, 0.62, 0.02), 0.006)
        for q in range(6):
            b.box("light_green" if q < 2 else "screen_off", (x, 1.7 - q * 0.09, 0.262), (0.04, 0.06, 0.008), skip="-z")
    b.box(p, (0, 2.05, 0), (1.05, 0.14, 0.52), 0.03)
    b.box(k, (0, 2.05, 0.265), (0.46, 0.11, 0.014), 0.004)
    b.box("screen", (-0.08, 2.05, 0.274), (0.22, 0.06, 0.006), skip="-z")
    b.box("light_red", (0.11, 2.05, 0.274), (0.03, 0.03, 0.008), skip="-z")
    b.box("light_green", (0.17, 2.05, 0.274), (0.03, 0.03, 0.008), skip="-z")
    b.box("rubber", (0, 0.008, 0), (0.8, 0.016, 0.62), skip="-y")
    b.path(k, [(0.52, 0.04, -0.26), (0.66, 0.012, -0.38), (0.8, 0.012, -0.42)], 0.011, 5)


def surveillance_station(m):
    b, g, d, k = m.body, "metal_grey", "steel_dark", "polymer"
    b.box(g, (0, 0.37, -0.02), (1.8, 0.74, 0.68), 0.014, skip="-y +y")
    b.box("wood_dark", (0, 0.76, 0.03), (1.86, 0.04, 0.82), 0.012)
    b.box(d, (0, 0.04, 0.325), (1.76, 0.08, 0.03), skip="-y")
    for s in (-1, 1):
        x = s * 0.56
        b.box(d, (x, 0.4, 0.325), (0.62, 0.6, 0.02), 0.005, skip="-z")
        for q in range(5):
            b.box(g, (x, 0.18 + q * 0.11, 0.338), (0.54, 0.06, 0.014), skip="-z")
            b.box("light_green" if (q + s) % 3 else "light_red", (x + 0.22, 0.18 + q * 0.11, 0.3465), (0.02, 0.016, 0.004), skip="-z")
        b.box(d, (s * 0.84, 0.98, -0.28), (0.07, 0.42, 0.08), 0.008)
    b.box(g, (0, 0.4, 0.325), (0.4, 0.6, 0.02), 0.005, skip="-z")
    b.box("steel", (0.12, 0.45, 0.34), (0.03, 0.12, 0.02))
    b.box(d, (0, 1.17, -0.29), (1.74, 0.8, 0.06), 0.012)
    for r in range(2):
        for c in range(3):
            x, y = -0.57 + c * 0.57, 1.37 - r * 0.385
            on = (c + r) % 3 != 2
            b.box(k, (x, y, -0.235), (0.5, 0.33, 0.07), 0.02)
            screen(b, k, "screen" if on else "screen_off", x, y, -0.185, 0.54, 0.36, 0.028, 0.012)
            b.box(k, (x, y, -0.205), (0.54, 0.36, 0.036), skip="+z")
            if on:
                flat(b, "screen_off", x + 0.1, y - 0.07, -0.194, 0.18, 0.1)
                flat(b, "screen_off", x - 0.14, y + 0.07, -0.194, 0.12, 0.06)
            b.box("light_green" if on else "light_red", (x + 0.22, y - 0.166, -0.183), (0.02, 0.01, 0.006), skip="-z")
    # Keyboard, joystick controller, mug, logbook
    b.box(k, (-0.1, 0.792, 0.16), (0.52, 0.026, 0.2), 0.008)
    for r in range(4):
        b.box("plastic_grey", (-0.1, 0.808, 0.09 + r * 0.044), (0.48, 0.01, 0.03), skip="-y")
    b.box(k, (0.42, 0.805, 0.14), (0.3, 0.05, 0.22), 0.016)
    b.tube("steel", (0.42, 0.82, 0.12), (0.43, 0.91, 0.12), 0.014, sides=6, caps="")
    b.tube(k, (0.43, 0.9, 0.12), (0.435, 0.95, 0.12), 0.03, 0.022, 6)
    for q in range(3):
        b.box("light_red" if q == 0 else "plastic_grey", (0.33 + q * 0.05, 0.834, 0.21), (0.03, 0.012, 0.025), skip="-y")
    b.tube("plastic_white", (-0.66, 0.78, 0.18), (-0.66, 0.89, 0.18), 0.045, sides=8, caps="")
    b.tube("plastic_white", (-0.66, 0.78, 0.18), (-0.66, 0.872, 0.18), 0.04, sides=8, caps="b")
    b.box("plastic_white", (-0.6, 0.835, 0.18), (0.05, 0.06, 0.014))
    b.box("wood_dark", (0.76, 0.79, 0.2), (0.22, 0.03, 0.3), 0.006, rot=(0, 12, 0))
    b.box("plastic_white", (0.76, 0.806, 0.2), (0.19, 0.008, 0.26), rot=(0, 12, 0), skip="-y")


def alarm_beacon(m):
    b, g, d = m.body, "metal_grey", "steel_dark"
    m.anchors = "wall"
    b.box(g, (0, 0.16, 0.013), (0.16, 0.32, 0.026), 0.006)
    for x in (-0.055, 0.055):
        for y in (0.03, 0.29):
            b.box("steel", (x, y, 0.028), (0.016, 0.016, 0.008), skip="-z")
    b.box(d, (0, 0.23, 0.065), (0.06, 0.05, 0.09), 0.008)
    b.tube(g, (0, 0.24, 0.1), (0, 0.268, 0.1), 0.058, sides=8, ch=0.006)
    b.tube("light_red", (0, 0.265, 0.1), (0, 0.315, 0.1), 0.05, 0.046, 8, caps="")
    b.tube("light_red", (0, 0.315, 0.1), (0, 0.345, 0.1), 0.046, 0.024, 8, caps="b")
    for i in range(4):
        a = (i + 0.5) * math.tau / 4
        b.box(d, (math.cos(a) * 0.053, 0.295, 0.1 + math.sin(a) * 0.053), (0.008, 0.07, 0.008))
    b.tube(d, (0, 0.3, 0.1), (0, 0.306, 0.1), 0.056, sides=8, caps="ab")
    # Horn
    b.tube("plastic_grey", (0, 0.11, 0.02), (0, 0.11, 0.1), 0.06, 0.05, 8, caps="")
    b.tube("plastic_grey", (0, 0.11, 0.1), (0, 0.11, 0.155), 0.05, 0.08, 8, caps="")
    b.tube(d, (0, 0.11, 0.15), (0, 0.11, 0.156), 0.08, 0.074, 8, caps="", cap_mat=d)
    b.quad(d, [(p[0], 0.11 + p[2], 0.14) for p in ring(0, 0, 0, 0.072, 0.072, 8, 0.0)], (0, 0, 1))
    b.tube("steel", (0, 0.11, 0.13), (0, 0.11, 0.15), 0.025, 0.015, 6, caps="b")


KINDS = dict(
    concrete_roadblock=concrete_roadblock, twall=twall, sandbags=sandbags, tent_mil=tent_mil, boom_gate=boom_gate, booth=booth,
    floodlight=floodlight, barricade=barricade, razor_wire=razor_wire, searchlight=searchlight, ballistic_shield=ballistic_shield,
    field_radio=field_radio, weapon_rack=weapon_rack, ammo_pallet=ammo_pallet, military_locker=military_locker, generator=generator,
    fuel_tank=fuel_tank, water_tank=water_tank, hvac=hvac, transformer=transformer, switchgear_cab=switchgear_cab,
    rack_pallet=rack_pallet, pallet=pallet, pallet_stack=pallet_stack, guard_desk=guard_desk, metal_detector=metal_detector,
    surveillance_station=surveillance_station, alarm_beacon=alarm_beacon)
