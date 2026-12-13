"""Wave 4: street and yard furniture. (Checkpoint, military and utilities are in kinds_military.py.)"""
import math

from mathutils import Vector

import kinds_pilot
from kinds_home import door, flat, screen
from kinds_vehicles import ellipse, loft


# ---------------------------------------------------------------- helpers

def ring(y, cx, cz, rx, rz, n=8, turn=0.5):
    return [(cx + math.cos((i + turn) * math.tau / n) * rx, y, cz + math.sin((i + turn) * math.tau / n) * rz) for i in range(n)]


def jitter(i, k=0):
    """Repeatable noise, -1..1."""
    v = math.sin(i * 127.1 + k * 311.7) * 43758.5453
    return (v - math.floor(v)) * 2 - 1


def bag(b, mat, c, r, seed, n=6, knot=True):
    """Slumped bin bag: flat base, fat middle, gathered neck."""
    x, y, z = c
    rx, ry, rz = r
    rows = []
    for j, (h, s) in enumerate(((-1.0, 0.72), (-0.25, 1.0), (0.82, 0.5))):
        row = ring(y + h * ry, x, z, rx * s, rz * s, n, 0.5 + seed * 0.37)
        rows.append([(p[0] + jitter(i + seed * 9, j) * rx * 0.09, p[1] + (jitter(i + seed * 5, j + 4) * ry * 0.1 if j else 0),
                      p[2] + jitter(i + seed * 7, j + 8) * rz * 0.09) for i, p in enumerate(row)])
    loft(b, mat, rows)
    if knot:
        b.tube(mat, (x, y + ry * 0.78, z), (x + 0.03, y + ry * 1.22, z + 0.02), 0.035, 0.065, 4, caps="b")


def slab(b, mat, c, size, rot, seed, ch=0.02):
    """Broken lump: an uneven five-sided prism lying in the x-z plane."""
    w, h, d = size
    pts = [(math.cos((i + 0.5) * math.tau / 5) * w / 2 * (1 + jitter(i + seed, 1) * 0.16),
            math.sin((i + 0.5) * math.tau / 5) * d / 2 * (1 + jitter(i + seed, 2) * 0.16)) for i in range(5)]
    with b.at(c, rot):
        with b.at((0, 0, 0), (90, 0, 0)):
            b.extrude(mat, pts, h, "z", min(ch, h * 0.3))


def wall_quad(b, mat, x0, z0, x1, z1, y0, y1):
    """Upright sheet between two points. Two layers: see-through materials need both to look dense enough."""
    n = (z1 - z0, 0.0, -(x1 - x0))
    both(b, mat, [(x0, y0, z0), (x1, y0, z1), (x1, y1, z1), (x0, y1, z0)], n)


def both(b, mat, pts, hint, t=0.006):
    """Thin sheet with a face on each side."""
    n = Vector(hint).normalized() * t / 2
    # Split the same way on both sides, or a bent sheet would cut through itself
    for i in range(1, len(pts) - 1):
        tri = [Vector(pts[0]), Vector(pts[i]), Vector(pts[i + 1])]
        b.quad(mat, [p + n for p in tri], n)
        b.quad(mat, [p - n for p in tri], -n)


# ---------------------------------------------------------------- street

def streetlight_lit(m):
    kinds_pilot.streetlight_model(m, "light_sodium")
    for p in m.parts:
        p.faces = [(q, "metal_grey" if mat == "rust" else mat, w) for q, mat, w in p.faces]


def traffic_light(m):
    b, g, k = m.body, "metal_grey", "metal_black"
    b.tube(g, (0, 0, 0), (0, 0.14, 0), 0.155, sides=8, ch=0.02)
    b.tube(g, (0, 0.12, 0), (0, 0.5, 0), 0.135, 0.12, 8, caps="b")
    b.tube(g, (0, 0.5, 0), (0, 6.0, 0), 0.105, 0.08, 8, caps="b")
    b.tube(g, (0, 5.72, 0), (0, 5.88, 0), 0.115, sides=8)
    b.tube(g, (0, 5.8, 0), (0, 5.84, 5.5), 0.07, 0.045, 6)
    b.tube(g, (0, 5.2, 0.06), (0, 5.78, 0.9), 0.026, sides=5)
    for z in (2.8, 5.2):
        b.box(g, (0, 5.8, z), (0.1, 0.16, 0.1))
        b.box(k, (0, 5.3, z), (0.3, 0.94, 0.24), 0.03)
        for i in range(3):
            y = 5.6 - i * 0.3
            b.tube("light_red" if i == 0 else "screen_off", (0, y, z + 0.11), (0, y, z + 0.145), 0.1, sides=8, caps="b")
            # hood over the lens
            with b.at((0, y, z + 0.2)):
                b.box(k, (0, 0.115, 0), (0.18, 0.02, 0.18), rot=(8, 0, 0))
                for s in (-1, 1):
                    b.box(k, (s * 0.115, 0.04, -0.02), (0.02, 0.16, 0.14))
    b.box(k, (0, 2.6, 0.15), (0.26, 0.62, 0.2), 0.025)
    for y in (2.74, 2.46):
        b.box("screen_off", (0, y, 0.253), (0.17, 0.2, 0.01), skip="-z")
    b.box(k, (0, 1.15, 0.12), (0.12, 0.2, 0.07), 0.015)
    b.tube("screen_off", (0, 1.15, 0.15), (0, 1.15, 0.165), 0.025, sides=6, caps="b")


def bus_shelter(m):
    b, g, gl = m.body, "metal_grey", "glass_dirty"
    for x in (-1.7, 1.7):
        for z in (-0.65, 0.65):
            b.box(g, (x, 1.2, z), (0.08, 2.4, 0.08), 0.012)
            b.box(g, (x, 0.02, z), (0.18, 0.04, 0.18), skip="-y")
    b.extrude(g, [(-0.8, 2.38), (0.8, 2.38), (0.8, 2.44), (0.5, 2.5), (-0.5, 2.5), (-0.8, 2.44)], 3.7, "x", 0.02)
    for z in (-0.65, 0.65):
        b.box(g, (0, 2.34, z), (3.4, 0.08, 0.06))
    # Back and end glazing in frames
    for y in (0.3, 2.24):
        b.box(g, (0, y, -0.65), (3.34, 0.05, 0.04))
        b.box(g, (-1.7, y, 0), (0.04, 0.05, 1.24))
    for x in (-0.56, 0.56):
        b.box(g, (x, 1.27, -0.65), (0.05, 1.92, 0.04))
    for i in range(3):
        wall_quad(b, gl, -1.66 + i * 1.12, -0.65, -0.58 + i * 1.12, -0.65, 0.32, 2.22)
    wall_quad(b, gl, -1.7, -0.6, -1.7, 0.6, 0.32, 2.22)
    # Slatted bench on two legs
    for i in range(3):
        b.box(g, (-0.1, 0.46, -0.52 + i * 0.14), (2.6, 0.04, 0.11), 0.008)
    for x in (-1.1, 0.9):
        b.box(g, (x, 0.22, -0.4), (0.06, 0.44, 0.3), 0.01, skip="-y")
        b.box(g, (x, 0.42, -0.42), (0.06, 0.05, 0.44))
    # Timetable case with posted sheets
    b.box(g, (1.1, 1.45, -0.62), (0.86, 1.2, 0.05), 0.012)
    b.box("paper", (1.1, 1.45, -0.593), (0.74, 1.06, 0.008), skip="-z")
    b.box("paper", (0.25, 1.5, -0.64), (0.3, 0.4, 0.008), rot=(0, 0, 7))
    b.box(g, (1.1, 1.15, -0.588), (0.6, 0.03, 0.006), skip="-z")
    b.box(g, (1.1, 1.85, -0.588), (0.6, 0.06, 0.006), skip="-z")


def bench(m):
    b, w, k = m.body, "wood", "metal_black"
    for i in range(4):
        b.box(w, (0, 0.45, -0.19 + i * 0.128), (1.8, 0.045, 0.108))
    with b.at((0, 0.47, -0.25), (-12, 0, 0)):
        for i in range(3):
            b.box(w, (0, 0.1 + i * 0.125, 0.015), (1.8, 0.1, 0.04))
    for x in (-0.74, 0.74):
        with b.at((x, 0, 0)):
            b.extrude(k, [(-0.3, 0), (-0.22, 0), (-0.17, 0.38), (0.15, 0.38), (0.17, 0), (0.25, 0), (0.24, 0.43), (-0.22, 0.43),
                          (-0.3, 0.84), (-0.33, 0.84), (-0.27, 0.43)], 0.06, "x", 0.008)
            b.box(k, (0, 0.64, 0.02), (0.06, 0.035, 0.44), 0.008)
            b.box(k, (0, 0.53, 0.22), (0.05, 0.22, 0.04))
    b.box(k, (0, 0.4, 0), (1.46, 0.03, 0.05))


def hydrant(m):
    b, r, n = m.body, "metal_red", "brass"
    b.tube(r, (0, 0, 0), (0, 0.05, 0), 0.125, sides=8, ch=0.01)
    b.tube(r, (0, 0.04, 0), (0, 0.6, 0), 0.098, sides=8, caps="")
    for y in (0.3, 0.58):
        b.tube(r, (0, y, 0), (0, y + 0.05, 0), 0.12, sides=8, ch=0.01)
    b.tube(r, (0, 0.62, 0), (0, 0.72, 0), 0.108, 0.07, 8, caps="")
    b.tube(r, (0, 0.72, 0), (0, 0.76, 0), 0.07, 0.045, 8, caps="b")
    b.tube(n, (0, 0.75, 0), (0, 0.81, 0), 0.028, sides=5, caps="b")
    for s in (-1, 1):
        b.tube(r, (s * 0.07, 0.46, 0), (s * 0.16, 0.46, 0), 0.055, sides=6, caps="")
        b.tube(n, (s * 0.15, 0.46, 0), (s * 0.2, 0.46, 0), 0.066, 0.055, 6, caps="b")
    b.tube(r, (0, 0.45, 0.07), (0, 0.45, 0.12), 0.07, sides=8, caps="")
    b.tube(n, (0, 0.45, 0.11), (0, 0.45, 0.16), 0.08, 0.066, 8, caps="b")
    for i in range(4):
        a = (i + 0.5) * math.tau / 4
        b.box(n, (math.cos(a) * 0.1, 0.058, math.sin(a) * 0.1), (0.03, 0.02, 0.03), skip="-y")


def trash_can(m):
    b, g = m.body, "metal_galv"
    n = 10
    b.tube(g, (0, 0, 0), (0, 0.88, 0), 0.22, 0.27, n, caps="a")
    b.tube(g, (0, 0.86, 0), (0, 0.9, 0), 0.285, sides=n, caps="a")
    for y in (0.3, 0.62):
        r = 0.22 + 0.05 * y / 0.88
        b.tube(g, (0, y - 0.015, 0), (0, y + 0.015, 0), r + 0.012, sides=n)
    # Inside, seen when the lid is off
    inner, floor = ring(0.9, 0, 0, 0.255, 0.255, n, 0.0), ring(0.35, 0, 0, 0.21, 0.21, n, 0.0)
    for i in range(n):
        j = (i + 1) % n
        b.quad(g, [inner[i], inner[j], floor[j], floor[i]], (-inner[i][0], 0, -inner[i][2]))
    b.quad(g, floor, (0, 1, 0))
    outer = ring(0.9, 0, 0, 0.285, 0.285, n, 0.0)
    for i in range(n):
        j = (i + 1) % n
        b.quad(g, [outer[i], outer[j], inner[j], inner[i]], (0, 1, 0), 0.5)
    for s in (-1, 1):
        b.box(g, (s * 0.28, 0.72, 0), (0.04, 0.03, 0.16), 0.006)
    p = m.part("Lid", (0, 0.9, -0.28)).swing((1, 0, 0), -62)
    p.tube(g, (0, 0.89, 0), (0, 0.925, 0), 0.295, sides=n, caps="a")
    p.tube(g, (0, 0.925, 0), (0, 0.945, 0), 0.295, 0.2, n, caps="b")
    p.box(g, (0, 0.95, 0), (0.14, 0.02, 0.03))


def utility_pole(m):
    b, w, g, c = m.body, "wood_dark", "metal_grey", "plastic_white"
    b.tube(w, (0, 0, 0), (0, 9.0, 0), 0.14, 0.1, 8, caps="b")
    b.box(w, (0, 8.4, 0.1), (2.2, 0.13, 0.11), 0.012)
    b.box(w, (0, 7.75, 0.1), (1.5, 0.11, 0.1), 0.012)
    for s in (-1, 1):
        b.box(g, (s * 0.3, 8.17, 0.11), (0.72, 0.03, 0.025), rot=(0, 0, s * 33))
    for x in (-0.95, -0.35, 0.35, 0.95):
        b.tube(g, (x, 8.46, 0.1), (x, 8.52, 0.1), 0.018, sides=4, caps="")
        b.tube(c, (x, 8.5, 0.1), (x, 8.58, 0.1), 0.055, sides=6)
        b.tube(c, (x, 8.58, 0.1), (x, 8.66, 0.1), 0.04, sides=6, caps="b")
    for x in (-0.6, 0.6):
        b.tube(c, (x, 7.8, 0.1), (x, 7.92, 0.1), 0.045, sides=6, caps="b")
    # Transformer can
    b.tube(g, (0.22, 6.8, 0.2), (0.22, 7.5, 0.2), 0.22, sides=8, ch=0.025)
    b.tube(g, (0.22, 7.48, 0.2), (0.22, 7.54, 0.2), 0.23, 0.18, 8)
    for x in (0.14, 0.3):
        b.tube(c, (x, 7.52, 0.2), (x, 7.68, 0.2), 0.035, 0.025, 6, caps="b")
    for y in (6.95, 7.35):
        b.box(g, (0.05, y, 0.1), (0.26, 0.07, 0.07))
    # Rungs, meter box and conduit
    for i in range(8):
        s = 1 if i % 2 else -1
        b.box(g, (s * 0.17, 2.4 + i * 0.42, 0), (0.16, 0.025, 0.025))
    b.box(g, (0, 1.5, 0.17), (0.2, 0.32, 0.1), 0.012)
    b.tube(g, (0.06, 1.6, 0.135), (0.06, 6.9, 0.1), 0.02, sides=5, caps="")
    b.tube(g, (0, 2.1, 0), (0, 2.16, 0), 0.136, sides=8)


def traffic_cone(m):
    b = m.body
    b.box("plastic_red", (0, 0.02, 0), (0.4, 0.04, 0.4), 0.008, skip="-y")
    b.tube("plastic_red", (0, 0.038, 0), (0, 0.054, 0), 0.158, 0.151, 20, caps="b")
    b.tube("plastic_red", (0, 0.035, 0), (0, 0.33, 0), 0.15, 0.096, 8, caps="")
    b.tube("paint_white", (0, 0.33, 0), (0, 0.48, 0), 0.096, 0.067, 8, caps="")
    b.tube("plastic_red", (0, 0.48, 0), (0, 0.7, 0), 0.067, 0.028, 8, caps="b")


def road_barrier(m):
    b = m.body
    for x in (-0.9, 0.9):
        for s in (-1, 1):
            b.box("wood", (x, 0.515, s * 0.185), (0.07, 1.1, 0.05), rot=(-s * 18.5, 0, 0))
        b.box("wood", (x, 0.3, 0), (0.05, 0.06, 0.5))
        b.box("wood", (x, 0.74, -0.005), (0.07, 0.58, 0.05))
    for y in (0.97, 0.6):
        b.box("paint_white", (0, y, 0.035), (2.1, 0.2, 0.03))
        for k in range(4):
            x = -0.85 + k * 0.5
            b.quad("paint_orange", [(x, y - 0.1, 0.054), (x + 0.2, y - 0.1, 0.054), (x + 0.36, y + 0.1, 0.054), (x + 0.16, y + 0.1, 0.054)], (0, 0, 1))
            b.quad("paint_orange", [(x, y - 0.1, 0.016), (x + 0.2, y - 0.1, 0.016), (x + 0.36, y + 0.1, 0.016), (x + 0.16, y + 0.1, 0.016)], (0, 0, -1))


def stop_sign(m):
    b = m.body
    b.box("metal_galv", (0, 1.4, 0), (0.06, 2.8, 0.03), 0.006, skip="-y")
    oc = [(math.cos((i + 0.5) * math.tau / 8) * 0.375, 2.45 + math.sin((i + 0.5) * math.tau / 8) * 0.375) for i in range(8)]
    with b.at((0, 0, 0.028)):
        b.extrude("metal_red", oc, 0.02, "z", 0.006)
    # Reflective border and painted lettering.
    for i in range(8):
        j = (i + 1) % 8
        k = 0.93
        q = [(x * k, 2.45 + (y - 2.45) * k) for x, y in (oc[i], oc[j])]
        k = 0.87
        r = [(x * k, 2.45 + (y - 2.45) * k) for x, y in (oc[j], oc[i])]
        b.quad("metal_galv", [(x, y, 0.0415) for x, y in q + r], (0, 0, 1))
    for i, letter in enumerate("STOP"):
        x = (i - 1.5) * 0.137
        for row in {"S": (-1, 0, 1), "T": (1,), "O": (-1, 1), "P": (0, 1)}[letter]:
            flat(b, "metal_galv", x, 2.45 + row * 0.084, 0.0415, 0.11, 0.022)
        for side, row in {"S": [(-1, 1), (1, -1)], "T": [(0, 1), (0, -1)],
                          "O": [(-1, 1), (-1, -1), (1, 1), (1, -1)],
                          "P": [(-1, 1), (-1, -1), (1, 1)]}[letter]:
            gap = letter == "T" or (letter in "OP" and row == -1)
            y = 2.45 + row * (0.0365 if gap else 0.042)
            flat(b, "metal_galv", x + side * 0.044, y, 0.0415, 0.022, 0.073 if gap else 0.062)
    for y in (2.22, 2.68):
        b.box("metal_galv", (0, y, 0.041), (0.03, 0.03, 0.008), skip="-z")


def manhole(m):
    b, d = m.body, "steel_dark"
    n = 12
    o, i_, f = ring(0.016, 0, 0, 0.395, 0.395, n), ring(0.016, 0, 0, 0.335, 0.335, n), ring(0.0, 0, 0, 0.4, 0.4, n)
    for i in range(n):
        j = (i + 1) % n
        b.quad(d, [o[i], o[j], i_[j], i_[i]], (0, 1, 0), 0.6)
        b.quad(d, [f[i], f[j], o[j], o[i]], (o[i][0], 0.1, o[i][2]))
    b.quad("polymer", ring(0.004, 0, 0, 0.34, 0.34, n), (0, 1, 0))
    p = m.part("Lid", (0, 0.004, 0)).swing((0, 1, 0), 24)
    p.open["slide"] = [0.62, 0.016, 0.1]
    p.tube(d, (0, 0.005, 0), (0, 0.018, 0), 0.328, sides=n, caps="b")
    for k in range(5):
        w = math.sqrt(max(0.28 ** 2 - (k * 0.11 - 0.22) ** 2, 0.004)) * 1.7
        p.box(d, (0, 0.02, -0.22 + k * 0.11), (w, 0.008, 0.045), skip="-y")


def mailbox(m):
    b, k = m.body, "metal_black"
    b.box("wood", (0, 0.53, 0), (0.09, 1.06, 0.09), 0.01, skip="-y")
    b.box("wood", (0, 1.04, 0.05), (0.11, 0.035, 0.4), 0.006)
    b.box("wood", (0, 0.92, 0.11), (0.06, 0.06, 0.26), rot=(-38, 0, 0))
    # Arched box, hollow towards the front
    out = [(-0.105, 1.06), (0.105, 1.06), (0.105, 1.22), (0.075, 1.3), (0.03, 1.33), (-0.03, 1.33), (-0.075, 1.3), (-0.105, 1.22)]
    inn = [(x * 0.88, 1.19 + (y - 1.19) * 0.9) for x, y in out]
    n = len(out)
    for i in range(n):
        j = (i + 1) % n
        mx, my = (out[i][0] + out[j][0]) / 2, (out[i][1] + out[j][1]) / 2 - 1.19
        b.quad(k, [(*out[i], -0.19), (*out[j], -0.19), (*out[j], 0.27), (*out[i], 0.27)], (mx, my, 0))
        b.quad(k, [(*inn[i], -0.1), (*inn[j], -0.1), (*inn[j], 0.27), (*inn[i], 0.27)], (-mx, -my, 0))
        b.quad(k, [(*out[i], 0.27), (*out[j], 0.27), (*inn[j], 0.27), (*inn[i], 0.27)], (0, 0, 1), 0.6)
    b.quad(k, [(x, y, -0.19) for x, y in out], (0, 0, -1))
    b.quad(k, [(x, y, -0.1) for x, y in inn], (0, 0, 1))
    b.box("metal_red", (0.115, 1.2, 0.0), (0.016, 0.03, 0.03))
    b.box("metal_red", (0.118, 1.27, 0.0), (0.012, 0.15, 0.025))
    b.box("metal_red", (0.118, 1.32, 0.03), (0.012, 0.05, 0.06))
    p = m.part("Flap", (0, 1.06, 0.272)).swing((1, 0, 0), 100)
    with p.at((0, 0, 0.278)):
        p.extrude(k, out, 0.014, "z", 0.004)
    p.box(k, (0, 1.28, 0.289), (0.04, 0.03, 0.014))


def newspaper_dispenser(m):
    b, u, d = m.body, "metal_blue", "steel_dark"
    for x in (-0.22, 0.22):
        for z in (-0.17, 0.17):
            b.box(d, (x, 0.16, z), (0.04, 0.32, 0.04), skip="+y -y")
            b.box("rubber", (x, 0.012, z), (0.07, 0.024, 0.07), skip="-y")
    for z in (-0.17, 0.17):
        b.box(d, (0, 0.1, z), (0.42, 0.025, 0.025))
    b.shell(u, d, (0, 0.66, 0), (0.52, 0.74, 0.44), "+z", 0.03, 0.014)
    with b.at((0, 0, 0)):
        b.extrude(u, [(-0.22, 1.02), (0.23, 1.02), (0.23, 1.07), (-0.2, 1.14), (-0.22, 1.12)], 0.54, "x", 0.012)
    b.box("paper", (0, 0.6, 0.0), (0.34, 0.5, 0.3), rot=(-4, 0, 2), skip="-y")
    p = m.part("Door", (0, 0.32, 0.2)).swing((1, 0, 0), 78)
    for x in (-0.205, 0.205):
        p.box(u, (x, 0.66, 0.216), (0.05, 0.66, 0.03), 0.006)
    p.box(u, (0, 0.46, 0.216), (0.36, 0.26, 0.03), 0.006)
    p.box(u, (0, 0.96, 0.216), (0.36, 0.06, 0.03), 0.006)
    both(p, "glass_dirty", [(-0.18, 0.59, 0.216), (0.18, 0.59, 0.216), (0.18, 0.93, 0.216), (-0.18, 0.93, 0.216)], (0, 0, 1))
    p.box("paper", (0, 0.76, 0.203), (0.28, 0.32, 0.008), rot=(0, 0, 2))
    p.box("chrome", (0, 0.555, 0.246), (0.2, 0.03, 0.028), 0.008)
    p.box("rust", (-0.1, 0.37, 0.232), (0.18, 0.05, 0.004), skip="-z")
    b.box("steel", (0.17, 1.1, 0.14), (0.12, 0.09, 0.14), 0.012)
    b.box(d, (0.17, 1.11, 0.212), (0.04, 0.01, 0.006), skip="-z")
    b.box("chrome", (0.17, 1.075, 0.214), (0.04, 0.03, 0.01), skip="-z")


def parking_meter(m):
    b, g, d = m.body, "metal_grey", "steel_dark"
    b.tube("concrete_dark", (0, 0, 0), (0, 0.04, 0), 0.13, 0.12, 8, caps="b")
    b.tube(d, (0, 0.035, 0), (0, 0.09, 0), 0.065, 0.05, 8, caps="b")
    b.tube(g, (0, 0.08, 0), (0, 1.1, 0), 0.034, sides=8, caps="")
    b.tube(d, (0, 1.06, 0), (0, 1.14, 0), 0.045, 0.06, 8)
    head = [(-0.075, 1.13), (0.075, 1.13), (0.115, 1.18), (0.125, 1.33), (0.09, 1.43), (0.04, 1.465), (-0.04, 1.465), (-0.09, 1.43), (-0.125, 1.33), (-0.115, 1.18)]
    b.extrude(g, head, 0.16, "z", 0.015)
    b.extrude(d, [(-0.126, 1.215), (0.126, 1.215), (0.126, 1.235), (-0.126, 1.235)], 0.17, "z")
    for s in (-1, 1):
        b.box("steel", (0, 1.36, s * 0.083), (0.16, 0.1, 0.012), 0.004)
        b.box("glass_dirty", (0, 1.36, s * 0.09), (0.125, 0.07, 0.006))
        b.box("paint_white", (-0.01, 1.36, s * 0.0945), (0.07, 0.012, 0.003), rot=(0, 0, 28))
    b.box("steel", (0, 1.275, 0.084), (0.1, 0.05, 0.016), 0.004)
    b.box("polymer", (0, 1.275, 0.0935), (0.04, 0.01, 0.004), skip="-z")
    b.tube("chrome", (0, 1.18, 0.07), (0, 1.18, 0.105), 0.028, sides=8, caps="b")
    b.box("chrome", (0, 1.18, 0.108), (0.014, 0.05, 0.012))


def garbage_pile(m):
    b = m.body
    b.quad("stain", [(x, 0.006, z) for x, _, z in ring(0, 0, 0, 0.98, 0.78, 10)], (0, 1, 0))
    b.quad("stain", [(x, -0.055, z) for x, _, z in ring(0, 0, 0, 0.6, 0.5, 4)], (0, 1, 0))
    for i, (c, r, k) in enumerate([((-0.42, 0.26, 0.05), (0.44, 0.27, 0.4), "polymer"), ((0.28, 0.26, -0.22), (0.48, 0.27, 0.44), "polymer"),
                                   ((-0.05, 0.62, -0.1), (0.4, 0.24, 0.38), "plastic_grey"), ((0.6, 0.18, 0.34), (0.31, 0.19, 0.29), "polymer"),
                                   ((-0.72, 0.16, -0.32), (0.27, 0.17, 0.27), "plastic_blue"), ((-0.62, 0.17, 0.5), (0.26, 0.18, 0.24), "plastic_grey")]):
        bag(b, k, c, r, i + 1, 7)
    with b.at((0.14, 0.19, 0.5), (4, 24, -7)):
        b.shell("cardboard", "cardboard", (0, 0, 0), (0.5, 0.36, 0.4), "+y", 0.012)
        b.box("cardboard", (0, 0.2, 0.26), (0.48, 0.012, 0.16), rot=(40, 0, 0))
        b.box("plastic_white", (0.05, 0.12, 0.0), (0.3, 0.2, 0.24), rot=(10, 20, 5))
    b.box("cardboard", (-0.3, 0.04, 0.6), (0.6, 0.025, 0.42), rot=(2, -18, 3))
    # Broken chair leg and slats
    b.box("wood", (-0.5, 0.6, 0.2), (0.05, 0.75, 0.05), rot=(14, 20, 48))
    b.box("wood_dark", (-0.44, 0.58, 0.28), (0.4, 0.03, 0.07), rot=(0, 12, 34))
    for i, (x, z, a) in enumerate(((0.76, 0.02, 20), (-0.1, 0.8, -50), (0.66, -0.5, 75))):
        with b.at((x, 0.035, z), (0, a, 0)):
            b.tube("plastic_white", (-0.08, 0, 0), (0.06, 0, 0), 0.035, sides=6)
            b.tube("plastic_white", (0.06, 0, 0), (0.1, 0, 0), 0.035, 0.015, 6)
            b.tube("plastic_blue", (0.1, 0, 0), (0.125, 0, 0), 0.018, sides=5)


def trash_bags(m):
    b = m.body
    bag(b, "polymer", (0, 0.26, 0), (0.4, 0.26, 0.36), 1)
    bag(b, "polymer", (0.42, 0.18, 0.21), (0.3, 0.18, 0.31), 2)
    bag(b, "plastic_blue", (-0.3, 0.16, 0.26), (0.3, 0.17, 0.26), 3)


def debris(m):
    b = m.body
    rows = [((-0.55, 0.13, -0.3), (0.75, 0.24, 0.6), (4, 20, 6)), ((0.45, 0.14, 0.25), (0.8, 0.24, 0.7), (-6, 70, 8)),
            ((-0.2, 0.3, 0.2), (0.6, 0.18, 0.55), (14, 140, -12)), ((0.65, 0.1, -0.45), (0.55, 0.2, 0.55), (6, 30, -4)),
            ((0.15, 0.28, -0.3), (0.65, 0.16, 0.5), (-16, 10, 14)), ((-0.8, 0.08, 0.5), (0.5, 0.16, 0.5), (3, 95, 5)),
            ((0.1, 0.07, 0.65), (0.4, 0.14, 0.36), (5, 160, 0)), ((-0.1, 0.07, -0.64), (0.5, 0.14, 0.34), (0, 50, 4)),
            ((0.85, 0.06, 0.05), (0.34, 0.12, 0.3), (0, 20, 6))]
    for i, (c, s, r) in enumerate(rows):
        if i in (3, 6, 8):
            with b.at(c, r):
                b.box("brick", (0, 0, 0), (s[0] * 0.8, s[1], s[2] * 0.7), 0.02)
        else:
            slab(b, "concrete", c, s, r, i * 5)
    b.tube("rust", (-0.7, 0.2, 0.3), (0.9, 0.44, -0.2), 0.02, sides=4)
    b.tube("rust", (-0.35, 0.3, 0.2), (-0.75, 0.44, -0.1), 0.016, sides=3)


def dumpster(m):
    b, g, k = m.body, "metal_olive", "polymer"
    # Body flares towards the rim; open at the top
    lo, hi = (0.88, 0.12, -0.5, 0.4), (0.93, 1.16, -0.53, 0.53)

    def loop(s, inset=0.0):
        x, y, z0, z1 = s
        x, z0, z1 = x - inset, z0 + inset, z1 - inset
        return [(x, y, z1), (-x, y, z1), (-x, y, z0), (x, y, z0)]
    loft(b, g, [loop(lo), loop(hi)], "a")
    top, rim, deep = loop(hi), loop(hi, 0.05), loop((0.83, 0.3, -0.44, 0.38))
    c = Vector((0, 0.7, 0))
    for i in range(4):
        j = (i + 1) % 4
        b.quad(g, [top[i], top[j], rim[j], rim[i]], (0, 1, 0), 0.6)
        mid = (Vector(rim[i]) + Vector(rim[j])) / 2 - c
        b.quad(k, [rim[i], rim[j], deep[j], deep[i]], (-mid.x, 0, -mid.z))
    b.quad(k, deep, (0, 1, 0))
    # Rim bead, ribs, fork pockets
    for z in (-0.545, 0.53):
        b.box(g, (0, 1.14, z), (1.9, 0.06, 0.04), 0.008)
    for s in (-1, 1):
        b.box(g, (s * 0.935, 1.14, 0), (0.04, 0.06, 1.1), 0.008)
        b.box(g, (s * 0.91, 0.72, -0.02), (0.1, 0.14, 0.9), 0.01)
        b.box(k, (s * 0.91, 0.72, 0.434), (0.07, 0.09, 0.006), skip="-z")
        b.box(g, (s * 0.905, 0.4, -0.05), (0.04, 0.4, 0.08))
        for z in (0.34, -0.42):
            b.tube("rubber", (s * 0.8 - 0.03, 0.085, z), (s * 0.8 + 0.03, 0.085, z), 0.08, sides=8)
            b.box(k, (s * 0.8, 0.14, z), (0.1, 0.1, 0.09))
    for x in (-0.6, -0.2, 0.2, 0.6):
        b.box(g, (x, 0.62, 0.472), (0.07, 0.92, 0.04), rot=(7.2, 0, 0))
    # Two plastic lids, hinged along the back
    for s, n in ((-1, "LidL"), (1, "LidR")):
        p = m.part(n, (s * 0.47, 1.285, -0.53)).swing((1, 0, 0), -78 if s < 0 else -24)
        with p.at((s * 0.472, 1.265, 0.005), (5, 0, 0)):
            p.box(k, (0, 0, 0), (0.925, 0.03, 1.06), 0.01)
            for x in (-0.25, 0.25):
                p.box(k, (x, 0.024, 0), (0.12, 0.024, 0.9), 0.008, skip="-y")
            p.box(k, (0, -0.02, 0.515), (0.9, 0.05, 0.03))
    b.tube(g, (-0.9, 1.285, -0.545), (0.9, 1.285, -0.545), 0.02, sides=6)
    b.box(g, (0, 1.22, -0.515), (1.86, 0.12, 0.03))
    for s in (-1, 1):
        both(b, g, [(s * 0.92, 1.15, 0.5), (s * 0.92, 1.15, -0.53), (s * 0.92, 1.295, -0.53), (s * 0.92, 1.21, 0.5)], (s, 0, 0))


def picket_fence(m):
    b, w = m.body, "paint_white"
    for i in range(13):
        x = -1.44 + i * 0.24
        with b.at((x, 0, 0)):
            b.extrude(w, [(-0.048, 0.02), (0.048, 0.02), (0.048, 0.98), (0.0, 1.06), (-0.048, 0.98)], 0.025, "z")
    for y in (0.26, 0.8):
        b.box(w, (0, y, -0.028), (3.0, 0.08, 0.03))


def shed(m):
    b, w, d, r = m.body, "wood", "wood_dark", "shingle"
    b.box(d, (0, 0.04, 0), (2.64, 0.08, 2.04), skip="-y")
    b.extrude(w, [(-1.3, 0.06), (1.3, 0.06), (1.3, 2.0), (0, 2.68), (-1.3, 2.0)], 2.0, "z")
    for s in (-1, 1):
        # Board battens, corner posts, roof slopes
        for z in (-0.6, -0.2, 0.2, 0.6):
            b.box(w, (s * 1.305, 1.04, z), (0.02, 1.9, 0.05), skip="-y")
        for z in (-1, 1):
            b.box(d, (s * 1.28, 1.02, z * 0.98), (0.09, 1.96, 0.09), 0.012, skip="-y")
        prof = [(s * 1.45, 1.98), (s * 1.45, 2.05), (0, 2.8), (0, 2.71)]
        b.extrude(r, prof, 2.3, "z", 0.012)
        for z in (-1.08, 1.08):
            with b.at((s * 0.68, 2.33, z), (0, 0, -s * 27.4)):
                b.box(d, (0, 0, 0), (1.5, 0.1, 0.04))
    b.box(r, (0, 2.79, 0), (0.16, 0.03, 2.3))
    for x in (-1.05, -0.8, 0.8, 1.05):
        b.box(w, (x, 1.05, 1.005), (0.05, 1.94, 0.02), skip="-z -y")
    # Back window and double doors with braces
    b.box(d, (0, 1.35, -1.01), (0.7, 0.6, 0.04), 0.01)
    b.box(w, (0, 1.35, -1.03), (0.56, 0.46, 0.02))
    for s in (-1, 1):
        x = s * 0.3
        b.box(d, (x, 0.98, 1.02), (0.57, 1.8, 0.04), 0.008)
        for y in (0.3, 1.0, 1.7):
            b.box(w, (x, y, 1.045), (0.55, 0.1, 0.02), 0.004, skip="-z")
        b.box(w, (x, 0.65, 1.043), (0.07, 0.76, 0.014), rot=(0, 0, -s * 34), skip="-z")
        b.box(w, (x, 1.35, 1.043), (0.07, 0.76, 0.014), rot=(0, 0, s * 34), skip="-z")
        b.box(d, (s * 0.62, 1.0, 1.02), (0.06, 1.92, 0.05))
    b.box(d, (0, 1.93, 1.02), (1.3, 0.07, 0.05))
    b.box(d, (0.0, 1.0, 1.06), (0.16, 0.05, 0.03))


def swing_set(m):
    b, r, st = m.body, "metal_red", "steel"
    for x in (-1.6, 1.6):
        for s in (-1, 1):
            b.tube(r, (x, 0.0, s * 0.7), (x, 2.2, 0), 0.04, sides=6)
            b.box("rubber", (x, 0.025, s * 0.69), (0.1, 0.06, 0.1), skip="-y")
        b.tube(r, (x, 0.9, -0.42), (x, 0.9, 0.42), 0.025, sides=5)
        b.box(r, (x, 2.18, 0), (0.1, 0.12, 0.16), 0.02)
    b.tube(r, (-1.6, 2.2, 0), (1.6, 2.2, 0), 0.048, sides=8)
    for x, tilt in ((-0.7, 0.1), (0.7, -0.14)):
        for s in (-1, 1):
            b.tube(st, (x + s * 0.2, 2.2, 0), (x + s * 0.21, 0.5, tilt), 0.012, sides=4, caps="")
            b.tube(st, (x + s * 0.2 - 0.02, 2.2, 0), (x + s * 0.2 + 0.02, 2.2, 0), 0.06, sides=6)
        b.box("rubber", (x, 0.5, tilt), (0.5, 0.035, 0.2), 0.012, rot=(math.degrees(tilt / 1.7), 0, 0))


def lawn_chair(m):
    b, f, g = m.body, "fabric_blue", "metal_galv"
    # Woven straps on a folding tube frame
    with b.at((0, 0.36, 0.02), (-6, 0, 0)):
        for i in range(5):
            b.box(f, (-0.2 + i * 0.1, 0, 0), (0.075, 0.016, 0.42))
        for z in (-0.12, 0.08):
            b.box(f, (0, 0.012, z), (0.5, 0.012, 0.07), skip="-y")
        for s in (-1, 1):
            b.tube(g, (s * 0.265, 0, -0.22), (s * 0.265, 0, 0.23), 0.013, sides=5)
        for z in (-0.21, 0.22):
            b.tube(g, (-0.265, 0, z), (0.265, 0, z), 0.013, sides=5)
    with b.at((0, 0.36, -0.2), (-16, 0, 0)):
        for i in range(5):
            b.box(f, (-0.2 + i * 0.1, 0.3, 0), (0.075, 0.5, 0.016))
        for y in (0.2, 0.42):
            b.box(f, (0, y, 0.012), (0.5, 0.07, 0.012), skip="-z")
        for s in (-1, 1):
            b.tube(g, (s * 0.265, -0.02, 0), (s * 0.265, 0.58, 0), 0.013, sides=5)
        b.tube(g, (-0.265, 0.58, 0), (0.265, 0.58, 0), 0.013, sides=5)
    for s in (-1, 1):
        x = s * 0.265
        b.tube(g, (x, 0.0, -0.25), (x, 0.56, 0.2), 0.013, sides=5)
        b.tube(g, (x, 0.0, 0.24), (x, 0.4, -0.24), 0.013, sides=5)
        b.box(g, (x, 0.57, 0.0), (0.04, 0.025, 0.44), 0.006)


def bleachers(m):
    b, a, g = m.body, "metal_galv", "metal_grey"
    for i in range(4):
        y, z = 0.4 + i * 0.4, -0.9 + i * 0.6
        b.box(a, (0, y, z + 0.03), (6.0, 0.06, 0.44), 0.012)
        b.box(a, (0, y - 0.3, z - 0.26), (6.0, 0.04, 0.16) if i else (6.0, 0.04, 0.12))
        b.box(a, (0, y - 0.14, z + 0.23), (6.0, 0.22, 0.02))
    for x in (-2.8, -0.95, 0.95, 2.8):
        b.tube(g, (x, 0.02, -1.18), (x, 1.62, 1.1), 0.05, sides=6)
        b.tube(g, (x, 0.02, 1.08), (x, 0.95, 0.05), 0.04, sides=5)
        for i in range(4):
            y, z = 0.4 + i * 0.4, -0.9 + i * 0.6
            b.box(g, (x, (y - 0.03) / 2, z), (0.07, y - 0.03, 0.07), skip="+y -y")
        b.box(g, (x, 0.03, 0), (0.08, 0.06, 2.3), skip="-y")
        b.box(g, (x, 1.9, 1.12), (0.06, 0.6, 0.05))
    for y in (1.9, 2.18):
        b.tube(a, (-3.0, y, 1.14), (3.0, y, 1.14), 0.03, sides=6)
    for s in (-1, 1):
        b.tube(a, (s * 2.95, 0.85, -0.9), (s * 2.95, 2.18, 1.14), 0.025, sides=5)
        b.box(a, (s * 2.95, 0.6, -0.9), (0.04, 0.55, 0.04))


def backstop(m):
    b, g = m.body, "metal_galv"
    xs = [-4.0, -2.0, 0.0, 2.0, 4.0]
    pts = [(x, x * x * 0.12) for x in xs]
    for x, z in pts:
        b.tube(g, (x, 0, z), (x, 4.5, z), 0.05, sides=6, caps="b")
        b.tube(g, (x, 0, z), (x, 0.06, z), 0.09, 0.06, 6, caps="b")
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        wall_quad(b, "chainlink", x0, z0, x1, z1, 0.06, 4.42)
        for y in (0.08, 1.5, 3.0, 4.42):
            b.tube(g, (x0, y, z0), (x1, y, z1), 0.026, sides=5, caps="")


def flag_pole(m):
    b, g = m.body, "metal_galv"
    b.tube(g, (0, 0, 0), (0, 0.1, 0), 0.085, sides=6, caps="b")
    b.tube(g, (0, 0.08, 0), (0, 8.9, 0), 0.066, 0.036, 6, caps="")
    b.tube(g, (0, 8.9, 0), (0, 9.0, 0), 0.055, 0.02, 6)
    b.box(g, (0.05, 1.2, 0), (0.04, 0.14, 0.03))
    b.tube(g, (0.06, 1.2, 0), (0.055, 8.8, 0.0), 0.008, sides=3, caps="")
    # Flag in folds, sagging towards its fly
    cols = [(0.0, 0.04, 8.72, 7.86), (0.05, 0.4, 8.68, 7.8), (-0.05, 0.78, 8.64, 7.76), (0.06, 1.16, 8.6, 7.74), (-0.02, 1.55, 8.54, 7.72)]
    for (x0, z0, t0, l0), (x1, z1, t1, l1) in zip(cols, cols[1:]):
        both(b, "fabric_blue", [(x0, l0, z0), (x1, l1, z1), (x1, t1, z1), (x0, t0, z0)], (1, 0, 0.2))
    b.box("fabric_blue", (0.0, 8.3, 0.045), (0.02, 0.86, 0.05))


def sign_board(m):
    b, g, w = m.body, "metal_grey", "metal_white"
    for s in (-1, 1):
        b.box(g, (s * 1.28, 1.25, 0), (0.1, 2.5, 0.07), 0.012, skip="-y")
        b.box(g, (s * 1.28, 0.03, 0), (0.22, 0.06, 0.08), skip="-y")
    b.box(w, (0, 1.98, 0), (2.74, 0.96, 0.04), 0.008)
    for y in (1.48, 2.48):
        b.box(g, (0, y, 0), (2.8, 0.04, 0.07), 0.008)
    for x in (-1.385, 1.385):
        b.box(g, (x, 1.98, 0), (0.03, 0.96, 0.07))
    for s in (-1, 1):
        z = s * 0.024
        for y, w2 in ((2.22, 1.9), (1.98, 1.3)):
            b.box(g, (0, y, z), (w2, 0.11, 0.008), skip="+z" if s < 0 else "-z")
        b.box(g, (0, 1.72, z), (1.6, 0.05, 0.008), skip="+z" if s < 0 else "-z")


# ---------------------------------------------------------------- fences

def fence(m):
    b, g = m.body, "metal_galv"
    for x in (-1.5, 1.5):
        b.tube(g, (x, 0, 0), (x, 2.4, 0), 0.032, sides=5, caps="b")
        b.box(g, (x, 2.49, 0.04), (0.03, 0.26, 0.03), rot=(20, 0, 0), skip="-y")
    for y in (0.06, 2.3):
        b.tube(g, (-1.5, y, 0), (1.5, y, 0), 0.02, sides=4, caps="")
    both(b, "chainlink", [(-1.5, 0.05, 0), (1.5, 0.05, 0), (1.5, 2.32, 0), (-1.5, 2.32, 0)], (0, 0, 1))
    for k in range(3):
        b.tube("steel", (-1.5, 2.43 + k * 0.08, 0.02 + k * 0.026), (1.5, 2.43 + k * 0.08, 0.02 + k * 0.026), 0.007, sides=3, caps="")


def fence_cut(m):
    b, g = m.body, "metal_galv"
    for x in (-1.5, 1.5):
        b.tube(g, (x, 0, 0), (x, 2.4, 0), 0.032, sides=6, caps="b")
    b.tube(g, (-1.5, 2.3, 0), (1.5, 2.3, 0), 0.02, sides=5, caps="")
    b.tube(g, (0.1, 0.06, 0), (1.5, 0.06, 0), 0.016, sides=4)
    # Mesh on the left is cut and peeled back; the right is cut off at waist height
    both(b, "chainlink", [(-1.5, 0.05, 0), (-0.95, 0.05, 0.05), (-0.75, 2.3, 0), (-1.5, 2.3, 0)], (0, 0, 1))
    both(b, "chainlink", [(-0.95, 0.05, 0.05), (-0.5, 0.25, 0.55), (-0.55, 1.4, 0.3), (-0.75, 2.3, 0)], (0, 0.2, 1))
    both(b, "chainlink", [(-0.75, 2.3, 0), (-0.3, 1.6, 0), (0.1, 1.05, 0), (0.3, 0.9, 0), (1.5, 0.85, 0), (1.5, 2.3, 0)], (0, 0, 1))
    both(b, "chainlink", [(0.3, 0.9, 0), (0.4, 0.05, 0), (1.5, 0.05, 0), (1.5, 0.85, 0)], (0, 0, 1))
    # Tarp hung over the gap
    c = [(-0.2, 0.96, 0.03, 0.0, 0.4), (0.3, 0.92, 0.06, 0.03, 0.62), (0.85, 0.94, 0.03, 0.0, 0.5), (1.4, 0.9, 0.05, 0.02, 0.6)]
    for (x0, y0, z0, e0, f0), (x1, y1, z1, e1, f1) in zip(c, c[1:]):
        both(b, "tarp", [(x0, e0 + 0.02, f0), (x1, e1 + 0.02, f1), (x1, y1, z1), (x0, y0, z0)], (0, 0.4, 1), 0.01)
    b.tube(g, (-0.2, 0.96, 0.02), (1.45, 0.92, 0.02), 0.012, sides=4)
    b.tube(g, (1.45, 0.92, 0.02), (1.5, 0.92, 0.0), 0.012, sides=4)
    b.box("tarp", (0.2, 0.95, -0.06), (0.5, 0.03, 0.16), rot=(-14, 4, 0))


def construction_fencing(m):
    b, g = m.body, "metal_galv"
    w = 1.72
    both(b, "chainlink", [(-w, 0.16, 0), (w, 0.16, 0), (w, 2.0, 0), (-w, 2.0, 0)], (0, 0, 1))
    for s in (-1, 1):
        b.tube(g, (s * w, 0.1, 0), (s * w, 2.0, 0), 0.026, sides=6, caps="b")
        b.box("concrete", (s * w, 0.07, 0), (0.22, 0.14, 0.66), 0.03)
        b.box("concrete_dark", (s * w, 0.145, 0), (0.09, 0.02, 0.1), skip="-y")
        for y in (0.7, 1.55):
            b.box("steel_dark", (s * w, y, 0), (0.1, 0.06, 0.08), 0.01)
    for y in (0.16, 1.1, 2.0):
        b.tube(g, (-w, y, 0), (w, y, 0), 0.02, sides=5, caps="")
    for x in (-0.86, 0, 0.86):
        b.tube(g, (x, 0.16, 0), (x, 2.0, 0), 0.012, sides=4, caps="")
    b.box("plastic_yellow", (-0.45, 1.3, 0.024), (0.76, 0.44, 0.012), 0.004)
    b.box("warning_stripe", (-0.45, 1.42, 0.032), (0.7, 0.1, 0.006), skip="-z")
    for y in (1.28, 1.2):
        b.box("steel_dark", (-0.45, y, 0.032), (0.56, 0.035, 0.004), skip="-z")


def pavement_slab(m):
    b = m.body
    out = [(-0.82, -0.56), (-0.3, -0.64), (0.1, -0.52), (0.72, -0.6), (0.86, -0.1), (0.7, 0.14), (0.84, 0.5), (0.28, 0.6), (-0.14, 0.48), (-0.74, 0.58), (-0.88, 0.1)]
    with b.at((0, 0.17, 0), (7, 0, 0)), b.at((0, 0, 0), (0, -5, 0)):
        with b.at((0, 0, 0), (90, 0, 0)):
            b.extrude("concrete_dark", out, 0.14, "z", 0.018)
        top = [(x * 0.96, 0.074, y * 0.96) for x, y in out]
        # the walking surface, as a fan so that the notched outline stays clean
        c = (0, 0.074, 0)
        for i in range(len(top)):
            b.quad("sidewalk", [c, top[i], top[(i + 1) % len(top)]], (0, 1, 0))
        for q in (((-0.1, -0.5), (-0.03, -0.5), (0.06, 0.0), (0.0, 0.0)), ((0, 0), (0.06, 0), (-0.08, 0.44), (-0.12, 0.44)), ((0.03, 0.0), (0.56, 0.16), (0.54, 0.19), (0.01, 0.03))):
            b.quad("crack", [(x, 0.078, z) for x, z in q], (0, 1, 0))
        for x, z in ((-0.84, 0.3), (0.82, -0.3), (-0.86, -0.28), (0.78, 0.34)):
            s = 1 if x > 0 else -1
            b.box("rust", (x, 0, z), (0.28, 0.02, 0.02), rot=(0, 8 * s, 6))
        for x, z, r in ((0.1, -0.5, 25), (-0.5, 0.54, -10)):
            b.box("concrete_dark", (x, -0.07, z), (0.4, 0.1, 0.16), rot=(0, r, 8))
    for i, (c, s) in enumerate((((0.93, 0.04, 0.32), (0.22, 0.09, 0.18)), ((-0.94, 0.03, -0.2), (0.2, 0.07, 0.22)), ((0.3, 0.03, 0.72), (0.24, 0.08, 0.18)), ((-0.5, 0.06, 0.1), (0.5, 0.14, 0.5)), ((0.45, 0.06, -0.1), (0.5, 0.16, 0.5)))):
        slab(b, "concrete_dark", c, s, (0, i * 40, 0), i * 3)
    for i in range(6):
        x = -0.5 + i * 0.09
        b.quad("grass", [(x - 0.04, 0.0, -0.72), (x + 0.04, 0.0, -0.72), (x + jitter(i) * 0.03, 0.13 + jitter(i, 3) * 0.04, -0.76 - jitter(i, 2) * 0.03)], (0, 0, -1))
        b.quad("grass", [(x - 0.04, 0.0, -0.72), (x + 0.04, 0.0, -0.72), (x + jitter(i) * 0.03, 0.13 + jitter(i, 3) * 0.04, -0.76 - jitter(i, 2) * 0.03)], (0, 0, 1))
    b.box("concrete_dark", (0, 0.0, 0), (1.2, 0.06, 0.8), skip="-y")


def highway_guardrail(m):
    b, g = m.body, "metal_galv"
    # W-beam profile, (z, y), drawn out along x and flared at the far end
    prof = [(0.06, 0.77), (0.105, 0.72), (0.15, 0.67), (0.15, 0.63), (0.085, 0.58), (0.085, 0.56), (0.15, 0.51), (0.15, 0.47), (0.105, 0.42), (0.06, 0.37)]

    def sec(x, dz=0.0, s=1.0):
        return [(x, 0.57 + (y - 0.57) * s, z + dz) for z, y in prof]
    secs = [sec(-1.9), sec(1.78), sec(2.05, -0.04, 0.95), sec(2.24, -0.1, 0.9), sec(2.28, -0.15, 0.85)]
    for p, q in zip(secs, secs[1:]):
        for i in range(len(prof) - 1):
            quad = [p[i], q[i], q[i + 1], p[i + 1]]
            mid = (prof[i][1] + prof[i + 1][1]) / 2 - 0.57
            both(b, g, quad, (0.0, mid * 0.2 if abs(mid) < 0.09 else mid, 0.5), 0.005)
    for x in (-1.4, 0.0, 1.4):
        b.box("wood_dark", (x, 0.37, -0.03), (0.13, 0.78, 0.13), 0.014)
        b.box("wood_dark", (x, 0.57, 0.055), (0.11, 0.32, 0.06), 0.008)
        b.tube("steel", (x, 0.57, 0.08), (x, 0.57, 0.1), 0.025, sides=6, caps="b")
        b.box("steel_dark", (x, 0.57, -0.1), (0.05, 0.05, 0.012))
    for k in (-0.06, 0.06):
        for y in (0.65, 0.49):
            b.box("steel", (0.2 + k, y, 0.153), (0.03, 0.03, 0.01), skip="-z")
    b.box("rust", (-0.7, 0.65, 0.1525), (0.5, 0.035, 0.006), skip="-z")
    b.box("rust", (0.9, 0.49, 0.1525), (0.3, 0.035, 0.006), skip="-z")


def drainage_grate(m):
    b, d = m.body, "steel_dark"
    for s in (-1, 1):
        b.box("concrete_dark", (s * 0.282, 0.042, 0), (0.075, 0.085, 0.64), 0.012, skip="-y")
        b.box("concrete_dark", (0, 0.042, s * 0.282), (0.49, 0.085, 0.075), 0.012, skip="-y")
        b.box(d, (s * 0.235, 0.07, 0), (0.03, 0.035, 0.49))
        b.box(d, (0, 0.07, s * 0.235), (0.44, 0.035, 0.03))
    b.quad("polymer", [(-0.24, 0.006, -0.24), (0.24, 0.006, -0.24), (0.24, 0.006, 0.24), (-0.24, 0.006, 0.24)], (0, 1, 0))
    for i in range(8):
        b.box(d, (-0.189 + i * 0.054, 0.065, 0), (0.026, 0.045, 0.46), 0)
    for z in (-0.08, 0.1):
        b.box(d, (0, 0.035, z), (0.46, 0.03, 0.03))
    b.box("rust", (-0.06, 0.053, 0.1), (0.24, 0.006, 0.034), skip="-y")


def shopping_cart(m):
    b, g, st, d = m.body, "metal_galv", "steel", "steel_dark"

    def p(s, u, v):
        hw = 0.2 + 0.07 * u + 0.018 * v
        z0, z1 = 0.42 + 0.05 * v, -0.42 - 0.02 * v
        return Vector((s * hw, 0.5 + 0.4 * v + 0.015 * u, z0 + (z1 - z0) * u))

    def wire(q, r, t=0.005, mat=g):
        b.tube(mat, q, r, t, sides=3, caps="")
    for s in (-1, 1):
        for k in range(8):
            wire(p(s, k / 7, 0), p(s, k / 7, 1))
        for v in (0.0, 0.33, 0.66):
            wire(p(s, 0, v), p(s, 1, v), 0.006)
        b.tube(st, p(s, 0, 1), p(s, 1, 1), 0.014, sides=5)
    for u in (0.0, 1.0):
        for k in range(1, 6):
            wire(p(-1, u, 0).lerp(p(1, u, 0), k / 6), p(-1, u, 1).lerp(p(1, u, 1), k / 6))
        for v in (0.0, 0.33, 0.66):
            wire(p(-1, u, v), p(1, u, v), 0.006)
        b.tube(st, p(-1, u, 1), p(1, u, 1), 0.014, sides=5)
    for k in range(1, 7):
        wire(p(-1, k / 7, 0), p(1, k / 7, 0))
    for k in range(1, 5):
        wire(p(-1, 0, 0).lerp(p(1, 0, 0), k / 5), p(-1, 1, 0).lerp(p(1, 1, 0), k / 5))
    b.box("plastic_red", (0, 0.74, -0.385), (0.4, 0.26, 0.018), 0.006, rot=(14, 0, 0))
    for s in (-1, 1):
        rear, front = Vector((s * 0.25, 0.16, -0.45)), Vector((s * 0.17, 0.16, 0.45))
        b.tube(st, rear, front, 0.016, sides=6)
        b.tube(st, rear, p(s, 1, 0), 0.016, sides=6)
        b.tube(st, (s * 0.24, 0.16, -0.26), p(s, 0.72, 0), 0.011, sides=5)
        b.tube(st, p(s, 1, 0.0), p(s, 1, 1), 0.015, sides=5)
        b.tube(st, p(s, 1, 1), (s * 0.28, 1.04, -0.53), 0.015, sides=6)
        for c in (rear, front):
            b.box(d, (c.x, 0.135, c.z), (0.05, 0.04, 0.06), 0.006)
            for q in (-1, 1):
                b.box(d, (c.x + q * 0.026, 0.09, c.z - 0.008), (0.008, 0.1, 0.045))
            b.tube("rubber", (c.x - 0.019, 0.056, c.z), (c.x + 0.019, 0.056, c.z), 0.056, sides=8)
    b.tube(st, (-0.25, 0.16, -0.45), (0.25, 0.16, -0.45), 0.014, sides=5)
    b.tube(st, (-0.17, 0.16, 0.45), (0.17, 0.16, 0.45), 0.014, sides=5)
    for k in range(1, 6):
        wire((-0.25 + k / 6 * 0.5, 0.17, -0.45), (-0.17 + k / 6 * 0.34, 0.17, 0.45))
    b.tube("plastic_red", (-0.29, 1.035, -0.53), (0.29, 1.035, -0.53), 0.024, sides=6)
    for s in (-1, 1):
        b.box(d, (s * 0.285, 1.035, -0.53), (0.03, 0.055, 0.055), 0.008)


KINDS = dict(
    streetlight_lit=streetlight_lit, traffic_light=traffic_light, bus_shelter=bus_shelter, bench=bench, hydrant=hydrant,
    trash_can=trash_can, utility_pole=utility_pole, traffic_cone=traffic_cone, road_barrier=road_barrier, stop_sign=stop_sign,
    manhole=manhole, mailbox=mailbox, newspaper_dispenser=newspaper_dispenser, parking_meter=parking_meter,
    garbage_pile=garbage_pile, trash_bags=trash_bags, debris=debris, dumpster=dumpster, picket_fence=picket_fence, shed=shed,
    swing_set=swing_set, lawn_chair=lawn_chair, bleachers=bleachers, backstop=backstop, flag_pole=flag_pole,
    sign_board=sign_board, fence=fence, fence_cut=fence_cut, construction_fencing=construction_fencing,
    pavement_slab=pavement_slab, highway_guardrail=highway_guardrail, drainage_grate=drainage_grate, shopping_cart=shopping_cart)
