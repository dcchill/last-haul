"""Wave 8, first half: doors, shutters, windows and other parts of building fronts."""
import math

from mathutils import Vector

from kinds_camp import disc, dome, flange, hoopy, roll
from kinds_home import flat, screen
from kinds_street import both, ring, wall_quad
from kinds_vehicles import loft


def surround(b, mat, y0, w, h, t, d, z, ch=0.008):
    """Frame round an opening of w x h whose lower edge is at y0."""
    for s in (-1, 1):
        b.box(mat, (s * (w + t) / 2, y0 + (h + t) / 2, z), (t, h + t, d), ch)
    b.box(mat, (0, y0 + h + t / 2, z), (w + t * 2, t, d), ch)


def metal_exterior_door(m):
    b = m.body
    g, d = "metal_grey", "steel_dark"
    surround(b, d, 0, 1.0, 2.1, 0.08, 0.1, 0.05)
    b.box(d, (0, 0.0, 0.05), (1.1, 0.03, 0.1))
    p = m.part("Door", (-0.49, 1.05, 0.06)).swing((0, 1, 0), -100)
    p.box(g, (0, 1.055, 0.05), (0.97, 2.07, 0.05), 0.008)
    for y, h in ((0.58, 0.6), (1.62, 0.0)):
        if h:
            p.box(g, (0, y, 0.076), (0.74, h, 0.01), 0.004, skip="-z")
    # Wired window
    p.box(d, (0.18, 1.62, 0.076), (0.32, 0.44, 0.02), 0.006)
    flat(p, "glass_dirty", 0.18, 1.62, 0.09, 0.25, 0.37)
    for k in range(3):
        p.box("steel", (0.18, 1.5 + k * 0.12, 0.0885), (0.25, 0.01, 0.006), skip="-z")
    p.box(d, (0, 0.13, 0.077), (0.94, 0.2, 0.008), skip="-z")
    flat(p, "rust", -0.2, 0.08, 0.0845, 0.4, 0.09)
    # Panic bar and closer
    p.box("steel", (0, 1.0, 0.118), (0.82, 0.05, 0.034), 0.01)
    for x in (-0.39, 0.39):
        p.box(d, (x, 1.0, 0.095), (0.07, 0.1, 0.05), 0.008)
    p.box(d, (-0.22, 2.03, 0.1), (0.34, 0.07, 0.06), 0.01)
    p.tube("steel", (-0.1, 2.03, 0.13), (0.22, 2.01, 0.135), 0.013, sides=5)
    b.box(d, (0.22, 2.06, 0.115), (0.05, 0.08, 0.04))
    b.box(d, (0.22, 2.1, 0.105), (0.05, 0.02, 0.06))
    for y in (0.3, 1.05, 1.85):
        b.tube("steel", (-0.5, y - 0.07, 0.088), (-0.5, y + 0.07, 0.088), 0.02, sides=6)


def wooden_exterior_door(m):
    b = m.body
    surround(b, "paint_white", 0, 0.92, 2.04, 0.09, 0.11, 0.05)
    b.box("paint_white", (0, 2.115, 0.06), (1.14, 0.03, 0.14), 0.008)
    b.box("wood_dark", (0, 0.015, 0.09), (1.14, 0.06, 0.2), 0.012)
    p = m.part("Door", (-0.45, 1.05, 0.06)).swing((0, 1, 0), -100)
    p.box("siding_green", (0, 1.05, 0.05), (0.89, 1.99, 0.05), 0.006)
    for y, h in ((1.62, 0.5), (1.06, 0.48), (0.42, 0.5)):
        for s in (-1, 1):
            p.shell("plaster_green", "siding_green", (s * 0.2, y, 0.078), (0.31, h, 0.014), "+z", 0.02, 0.0, 0.012)
            p.box("siding_green", (s * 0.2, y, 0.079), (0.21, h - 0.1, 0.018), 0.007, skip="-z")
    p.box("brass", (0, 0.755, 0.082), (0.28, 0.06, 0.016), 0.004, skip="-z")
    flat(p, "polymer", 0, 0.755, 0.0935, 0.2, 0.016)
    p.box("brass", (0.37, 1.02, 0.08), (0.055, 0.17, 0.016), 0.005)
    p.tube("brass", (0.37, 1.02, 0.08), (0.37, 1.02, 0.12), 0.014, sides=6)
    roll(p, "brass", (0.37, 1.02, 0.13), 0.036, 0.04, "z", 8, 0.012)
    with p.at((-0.28, 0.12, 0.0785), (0, 0, 5)):
        flat(p, "wood", 0, 0, 0, 0.3, 0.07)
    for y in (0.3, 1.05, 1.8):
        b.tube("brass", (-0.45, y - 0.05, 0.1), (-0.45, y + 0.05, 0.1), 0.014, sides=5)


def shutter(m, w, h, slat, trim, pitch, padlock):
    b = m.body
    n = int(h / pitch)
    step = h / n
    # The curtain is in three runs that slide up behind each other
    runs = [m.part("Curtain%d" % k, (0, 0, 0)) for k in range(3)]
    per = n / 3
    for k in (0, 1):
        runs[k].slide((0, (2 - k) * round(per) * step, (2 - k) * -0.012))
    for i in range(n):
        p = runs[min(int(i / per), 2)]
        y = (i + 0.5) * step
        prof = [(0.05, -step * 0.4), (0.076, -step * 0.28), (0.076, step * 0.24), (0.05, step * 0.38)]
        pts = [(z, y + dy) for z, dy in prof]
        for (z0, y0), (z1, y1), mat in ((pts[0], pts[1], slat), (pts[1], pts[2], slat), (pts[2], pts[3], slat)):
            p.quad(mat, [(-w / 2, y0, z0), (w / 2, y0, z0), (w / 2, y1, z1), (-w / 2, y1, z1)], (0, 0, 1) if y1 - y0 > step * 0.2 else (0, y0 - y if y0 < y and y1 < y else 1, 1))
        p.quad(trim, [(-w / 2, y + step * 0.36, 0.0485), (w / 2, y + step * 0.36, 0.0485), (w / 2, y + step * 0.64, 0.0485), (-w / 2, y + step * 0.64, 0.0485)], (0, 0, 1))
        p.quad(slat, [(-w / 2, y - step / 2, 0.035), (w / 2, y - step / 2, 0.035), (w / 2, y + step / 2, 0.035), (-w / 2, y + step / 2, 0.035)], (0, 0, -1))
    for s in (-1, 1):
        x = s * (w / 2 + 0.05)
        b.box("steel_dark", (x, h / 2, 0.06), (0.11, h, 0.12), 0.01)
        b.box("steel", (x + s * 0.052, h / 2, 0.06), (0.016, h - 0.1, 0.06))
        b.box("steel_dark", (s * (w / 2 + 0.13), h + 0.17, 0.16), (0.02, 0.37, 0.32), 0.006)
        for y in (0.25, h * 0.5, h - 0.25):
            b.box("steel", (x, y, 0.121), (0.04, 0.04, 0.012), skip="-z")
    b.box("metal_grey", (0, h + 0.17, 0.16), (w + 0.26, 0.36, 0.31), 0.035)
    b.box("steel_dark", (0, h - 0.015, 0.2), (w + 0.22, 0.04, 0.1), 0.008)
    r = runs[0]
    r.box("steel_dark", (0, 0.06, 0.07), (w, 0.1, 0.055), 0.01)
    r.box("rubber", (0, 0.014, 0.07), (w, 0.028, 0.07))
    r.box("steel", (0.25, 0.14, 0.1), (0.22, 0.04, 0.036), 0.008)
    for x in (0.17, 0.33):
        r.box("steel", (x, 0.14, 0.085), (0.03, 0.05, 0.04))
    if padlock:
        r.box("steel", (-w * 0.32, 0.085, 0.105), (0.12, 0.05, 0.026), 0.005)
        r.box("brass", (-w * 0.32, 0.055, 0.124), (0.06, 0.055, 0.026), 0.006)
        r.path("steel", [(-w * 0.32 - 0.02, 0.08, 0.124), (-w * 0.32 - 0.016, 0.115, 0.124), (-w * 0.32 + 0.016, 0.115, 0.124), (-w * 0.32 + 0.02, 0.08, 0.124)], 0.007, 4)
    flat(r, "rust", w * 0.28, 0.06, 0.1015, w * 0.25, 0.04)
    flat(b, "rust", w / 2 + 0.05, 0.1, 0.1235, 0.07, 0.18)
    m.open_cols = [[[s * (w / 2 + 0.06), h / 2, 0.07], [0.12, h, 0.14]] for s in (-1, 1)] + [
        [[0, h - (h / 3) / 2, 0.07], [w + 0.2, h / 3, 0.14]], [[0, h + 0.17, 0.16], [w + 0.26, 0.36, 0.32]]]


def rollup_garage_door(m):
    shutter(m, 3.0, 2.9, "metal_galv", "steel_dark", 0.14, False)


def storefront_shutter(m):
    shutter(m, 2.6, 2.5, "metal_grey", "steel_dark", 0.1, True)


def window_frame(m):
    m.anchors = "wall"
    b = m.body
    surround(b, "paint_white", 0.07, 0.92, 1.36, 0.08, 0.1, 0.05)
    b.box("paint_white", (0, 0.04, 0.09), (1.2, 0.05, 0.2), 0.012)
    b.box("wood", (0, 0.012, 0.05), (1.1, 0.03, 0.09))
    b.box("glass_dirty", (0, 0.75, 0.04), (0.9, 1.34, 0.008))
    b.box("plaster", (0, 0.1, 0.05), (0.92, 0.06, 0.05), 0.006)
    # Two sashes; the lower one slides up
    b.box("plaster", (0, 1.4, 0.05), (0.92, 0.06, 0.04), 0.006)
    b.box("plaster", (0, 0.765, 0.05), (0.92, 0.05, 0.04), 0.006)
    b.box("plaster", (0, 1.08, 0.05), (0.026, 0.6, 0.03))
    p = m.part("Sash", (0, 0.43, 0.07)).slide((0, 0.42, 0.014))
    for s in (-1, 1):
        b.box("plaster", (s * 0.43, 1.08, 0.05), (0.06, 0.62, 0.04), 0.006)
        p.box("plaster", (s * 0.43, 0.44, 0.067), (0.06, 0.66, 0.036), 0.006)
    for y in (0.135, 0.745):
        p.box("plaster", (0, y, 0.067), (0.8, 0.05, 0.036), 0.006)
    p.box("plaster", (0, 0.44, 0.067), (0.026, 0.58, 0.026))
    p.box("glass_dirty", (0, 0.44, 0.064), (0.8, 0.58, 0.006), skip="+x -x +y -y")
    p.box("brass", (0, 0.775, 0.075), (0.09, 0.026, 0.026), 0.006)
    p.box("brass", (0, 0.135, 0.092), (0.12, 0.02, 0.016), 0.004)


def exterior_air_conditioner(m):
    b = m.body
    b.box("plastic_white", (0, 0.42, 0), (0.9, 0.68, 0.36), 0.022)
    b.box("metal_grey", (0, 0.775, 0), (0.94, 0.04, 0.4), 0.012)
    c = (-0.12, 0.42, 0)
    roll(b, "metal_grey", (-0.12, 0.42, 0.18), 0.305, 0.03, "z", 14)
    disc(b, "steel_dark", (-0.12, 0.42, 0.1985), 0.285, "z", 14)
    for i in range(4):
        with b.at((-0.12, 0.42, 0.204), (0, 0, i * 90 + 17)):
            b.quad("metal_grey", [(0.04, -0.02, 0), (0.26, -0.075, 0.0), (0.265, 0.06, 0.006), (0.04, 0.03, 0.004)], (0, 0, 1))
    roll(b, "steel", (-0.12, 0.42, 0.205), 0.05, 0.03, "z", 8)
    for r in (0.12, 0.21, 0.29):
        hoopy(b, "steel", (-0.12, 0.42, 0.22), r, 0.006, "z", 12, 3)
    for k in range(4):
        t = math.tau * k / 8
        d = Vector((math.cos(t) * 0.295, math.sin(t) * 0.295, 0))
        b.tube("steel", Vector((-0.12, 0.42, 0.218)) - d, Vector((-0.12, 0.42, 0.218)) + d, 0.006, sides=3)
    for k in range(8):
        b.box("metal_grey", (0.32, 0.17 + k * 0.06, 0.186), (0.2, 0.026, 0.02), rot=(24, 0, 0), skip="-z")
    b.box("metal_grey", (0.32, 0.67, 0.184), (0.16, 0.05, 0.014), 0.004, skip="-z")
    b.box("plastic_white", (0.46, 0.32, 0.02), (0.03, 0.3, 0.22), 0.008)
    b.path("brass", [(0.46, 0.2, 0.08), (0.57, 0.2, 0.08), (0.57, 0.72, 0.03)], 0.016, 6)
    b.path("polymer", [(0.46, 0.27, 0.0), (0.53, 0.27, 0.0), (0.53, 0.74, -0.02)], 0.026, 6)
    for x in (-0.34, 0.34):
        b.box("steel_dark", (x, 0.055, 0), (0.09, 0.09, 0.42), 0.01)
        b.box("rubber", (x, 0.012, 0), (0.1, 0.024, 0.46), skip="+y")
    flat(b, "rust", -0.28, 0.105, 0.1835, 0.3, 0.03)
    for k in range(4):
        b.box("metal_grey", (-0.451, 0.28 + k * 0.1, 0), (0.012, 0.04, 0.24), skip="+x")


def rain_gutter(m):
    m.anchors = "wall"
    b = m.body
    u = [(0.0, 0.14), (0.014, 0.14), (0.014, 0.05), (0.04, 0.02), (0.09, 0.02), (0.116, 0.05), (0.124, 0.12), (0.112, 0.145), (0.142, 0.145), (0.132, 0.04), (0.098, 0.0), (0.03, 0.0), (0.0, 0.04)]
    b.extrude("metal_grey", u, 3.0, "x")
    for s in (-1, 1):
        b.box("steel_dark", (s * 1.5, 0.075, 0.07), (0.016, 0.15, 0.14), 0.004)
    for x in (-1.2, -0.4, 0.4, 1.2):
        b.box("steel_dark", (x, 0.142, 0.07), (0.035, 0.012, 0.14))
        b.box("steel_dark", (x, 0.09, 0.002), (0.045, 0.11, 0.014))
    b.tube("metal_grey", (1.1, 0.02, 0.07), (1.1, -0.1, 0.07), 0.042, 0.036, 8)
    b.tube("steel_dark", (1.1, -0.05, 0.07), (1.1, -0.085, 0.07), 0.046, sides=8)
    b.box("stain", (-0.55, 0.02, 0.066), (0.9, 0.01, 0.05), skip="-y")
    b.box("rust", (0.2, 0.08, 0.134), (0.3, 0.06, 0.01), rot=(-6, 0, 0), skip="-z")


def drainpipe(m):
    m.anchors = "wall"
    b = m.body
    r = 0.045
    g, d = "metal_grey", "steel_dark"
    b.tube(g, (0, 0.14, 0.075), (0, 2.62, 0.075), r, sides=8, caps="")
    b.tube(g, (0, 2.6, 0.075), (0.135, 2.8, 0.14), r, sides=8)
    b.tube(g, (0.135, 2.78, 0.14), (0.135, 3.0, 0.14), r, sides=8)
    b.tube(g, (0, 0.16, 0.07), (0, 0.05, 0.19), r, r * 1.15, 8, cap_mat="steel_dark")
    for y in (0.45, 1.3, 2.15):
        b.tube(d, (0, y - 0.02, 0.075), (0, y + 0.02, 0.075), r + 0.01, sides=8)
        b.box(d, (0, y, 0.02), (0.14, 0.04, 0.04), 0.006)
        for s in (-1, 1):
            b.box("steel", (s * 0.055, y, 0.041), (0.016, 0.016, 0.01), skip="-z")
    for y in (0.2, 1.72, 2.56):
        b.tube(d, (0, y - 0.025, 0.075), (0, y + 0.025, 0.075), r + 0.007, sides=8)
    b.box("rust", (0.0, 0.62, 0.115), (0.034, 0.2, 0.008), skip="-z")


def fire_escape_ladder(m):
    b = m.body
    k_, d = "metal_black", "steel_dark"
    deck = 3.0
    l = m.part("Ladder", (0, 0, 0)).slide((0, 0.95, 0))
    for s in (-1, 1):
        l.box(k_, (s * 0.26, 1.71, 0.74), (0.05, 3.42, 0.026), 0.006)
        l.box(d, (s * 0.26, 0.02, 0.74), (0.07, 0.04, 0.05))
        b.box(d, (s * 0.31, 2.96, 0.75), (0.06, 0.1, 0.06), 0.01)
        b.box(k_, (s * 0.62, deck, 0.45), (0.045, 0.1, 0.9), 0.01)
        for z in (0.06, 0.86):
            b.tube(k_, (s * 0.62, deck, z), (s * 0.62, deck + 0.98, z), 0.017, sides=5)
        b.tube(k_, (s * 0.62, deck + 0.98, 0.87), (s * 0.62, deck + 0.98, 0.0), 0.02, sides=6)
        b.tube(k_, (s * 0.62, deck + 0.52, 0.86), (s * 0.62, deck + 0.52, 0.0), 0.014, sides=4)
        b.tube(k_, (s * 0.62, deck - 0.03, 0.82), (s * 0.62, deck - 0.46, 0.02), 0.022, sides=5)
        b.box(k_, (s * 0.62, deck - 0.42, 0.014), (0.07, 0.2, 0.028), 0.006)
        for z in (0.33, 0.6):
            b.tube(k_, (s * 0.62, deck, z), (s * 0.62, deck + 0.98, z), 0.011, sides=4)
    for i in range(12):
        l.tube(d, (-0.26, 0.24 + i * 0.27, 0.74), (0.26, 0.24 + i * 0.27, 0.74), 0.016, sides=5, caps="")
    for i in range(11):     # deck grating, with a gap for the ladder
        x = -0.56 + i * 0.112
        z1 = 0.87 if abs(x) > 0.3 else 0.69
        b.box(d, (x, deck + 0.01, (0.03 + z1) / 2), (0.055, 0.03, z1 - 0.03))
    b.box(d, (0, deck + 0.0, 0.69), (0.66, 0.05, 0.03))
    b.box(k_, (0, deck, 0.89), (1.26, 0.09, 0.04), 0.008)
    b.box(k_, (0, deck, 0.02), (1.26, 0.09, 0.04), 0.008)
    for s in (-1, 1):
        b.tube(k_, (s * 0.32, deck + 0.05, 0.86), (s * 0.32, deck + 0.98, 0.86), 0.014, sides=4)
        for y in (0.52, 0.98):
            b.tube(k_, (s * 0.63, deck + y, 0.86), (s * 0.3, deck + y, 0.86), 0.015, sides=4)
    l.box("rust", (0.26, 1.3, 0.753), (0.04, 0.5, 0.008), skip="-z")


def exterior_staircase(m):
    b = m.body
    rise, run, steps = 3.0, 3.6, 16
    deg = math.degrees(math.atan2(rise, run))
    L = math.hypot(rise, run)
    for s in (-1, 1):
        with b.at((s * 0.56, 1.44, 0), (deg, 0, 0)):
            b.box("metal_grey", (0, 0, 0), (0.05, 0.25, L - 0.02), 0.01)
            for k in (-1, 1):
                b.box("metal_grey", (s * 0.024, k * 0.115, 0), (0.05, 0.022, L - 0.04))
        b.tube("steel_dark", (s * 0.56, 0.98, 1.8), (s * 0.56, 3.96, -1.8), 0.026, sides=6)
        for k in range(6):
            t = k / 5
            b.tube("steel_dark", (s * 0.56, t * rise * 0.99 + 0.0, 1.8 - t * run), (s * 0.56, t * rise * 0.99 + 0.97, 1.8 - t * run), 0.02, sides=5)
        b.tube("steel_dark", (s * 0.56, 0.52, 1.8), (s * 0.56, 3.5, -1.8), 0.015, sides=5)
        b.box("concrete_dark", (s * 0.56, 0.05, 1.82), (0.2, 0.1, 0.24), 0.015)
    for i in range(steps):
        t = (i + 0.5) / steps
        y, z = t * rise, 1.8 - t * run
        b.box("steel_dark", (0, y, z), (1.08, 0.03, 0.25))
        b.box("metal_galv", (0, y + 0.012, z + 0.1), (1.08, 0.026, 0.05), 0.006)
        b.box("metal_galv", (0, y + 0.012, z - 0.04), (1.0, 0.016, 0.09), skip="-y")
    with b.at((0.604, 1.54, 0), (deg, 0, 0)):
        b.box("rust", (0, 0, 0), (0.012, 0.05, 1.2), skip="-x")


def building_awning(m):
    m.anchors = "wall"
    b = m.body
    w, d, n = 3.0, 1.15, 10
    step = w / n
    for i in range(n):
        x0, x1 = -w / 2 + i * step, -w / 2 + (i + 1) * step
        mat = "fabric_red" if i % 2 == 0 else "canvas"
        pts = [(1.1, 0.0), (0.79, 0.55), (0.55, d)]
        for (y0, z0), (y1, z1) in zip(pts, pts[1:]):
            both(b, mat, [(x0, y0, z0), (x1, y0, z0), (x1, y1, z1), (x0, y1, z1)], (0, 1, 0.5), 0.012)
        xm = (x0 + x1) / 2
        both(b, mat, [(x0, 0.55, d), (x1, 0.55, d), (x1, 0.42, d + 0.006), (xm, 0.34, d + 0.01), (x0, 0.42, d + 0.006)], (0, 0, 1), 0.01)
    b.tube("steel_dark", (-w / 2, 0.54, d - 0.02), (w / 2, 0.54, d - 0.02), 0.02, sides=6)
    b.box("steel_dark", (0, 1.11, 0.02), (w + 0.06, 0.06, 0.04), 0.01)
    for s in (-1, 1):
        x = s * 1.485
        b.tube("steel_dark", (x, 1.09, 0.02), (x, 0.78, 0.55), 0.016, sides=5)
        b.tube("steel_dark", (x, 0.78, 0.55), (x, 0.54, d - 0.02), 0.016, sides=5)
        b.tube("steel_dark", (x, 0.32, 0.02), (x, 0.54, d - 0.02), 0.016, sides=5)
        b.box("steel_dark", (x, 0.33, 0.014), (0.07, 0.12, 0.028), 0.006)
        both(b, "fabric_red" if s < 0 else "canvas", [(x, 1.09, 0.02), (x, 0.78, 0.55), (x, 0.54, d), (x, 0.43, d), (x, 0.62, 0.55), (x, 0.8, 0.02)], (s, 0, 0), 0.008)


def shop_sign(m):
    m.anchors = "wall"
    b = m.body
    k_ = "metal_black"
    for s in (-1, 1):
        b.box(k_, (0, 0.5 + s * 0.41, 0.62), (0.21, 0.05, 0.98), 0.012)
        b.box(k_, (0, 0.5, 0.62 + s * 0.465), (0.21, 0.8, 0.05), 0.012)
    b.box("paper", (0, 0.5, 0.62), (0.18, 0.78, 0.9))
    for s in (-1, 1):
        b.box("metal_red", (s * 0.092, 0.72, 0.62), (0.014, 0.16, 0.74), skip="-x" if s > 0 else "+x")
        b.box("metal_red", (s * 0.092, 0.3, 0.62), (0.012, 0.04, 0.6), skip="-x" if s > 0 else "+x")
        b.box("metal_red", (s * 0.092, 0.5, 0.62), (0.012, 0.12, 0.34), skip="-x" if s > 0 else "+x")
        b.quad("stain", [(s * 0.0945, 0.18, 0.46), (s * 0.0945, 0.18, 0.53), (s * 0.0945, 0.46, 0.5), (s * 0.0945, 0.46, 0.48)], (s, 0, 0))
    b.tube("steel_dark", (0, 0.97, 0.02), (0, 0.97, 1.08), 0.024, sides=6)
    b.tube("steel_dark", (0, 0.9, 0.02), (0, 0.97, 0.16), 0.02, sides=5)
    for z in (0.32, 0.92):
        b.box("steel_dark", (0, 0.945, z), (0.06, 0.05, 0.03))
    b.box("steel_dark", (0, 0.76, 0.014), (0.15, 0.5, 0.028), 0.006)
    b.box("steel_dark", (0, 0.6, 0.08), (0.05, 0.04, 0.14))
    for y in (0.56, 0.96):
        b.box("steel_dark", (0.045, y, 0.03), (0.024, 0.024, 0.016))


def security_camera(m):
    m.anchors = "wall"
    b = m.body
    b.box("plastic_grey", (0, 0.12, 0.012), (0.1, 0.14, 0.024), 0.008)
    b.path("plastic_white", [(0, 0.12, 0.02), (0, 0.12, 0.1), (0, 0.17, 0.14)], 0.02, 6)
    roll(b, "plastic_grey", (0, 0.13, 0.12), 0.03, 0.06, "x", 7)
    with b.at((0, 0.2, 0.17), (0, 12, 0)):
        with b.at((0, 0, 0), (18, 0, 0)):
            b.box("plastic_white", (0, 0, 0), (0.09, 0.09, 0.25), 0.016)
            b.box("plastic_grey", (0, 0.051, 0.03), (0.11, 0.016, 0.3), 0.005)
            b.box("polymer", (0, 0, 0.126), (0.08, 0.08, 0.016), 0.005)
            roll(b, "polymer", (0, 0, 0.138), 0.034, 0.02, "z", 8)
            disc(b, "glass_blue", (0, 0, 0.1515), 0.026, "z", 8)
            disc(b, "light_red", (0.03, -0.03, 0.1375), 0.007, "z", 5)
            b.path("polymer", [(0, -0.02, -0.12), (0, -0.05, -0.15), (0, -0.1, -0.13)], 0.008, 4)


def electrical_box(m):
    b = m.body
    g, d = "metal_grey", "steel_dark"
    b.shell(g, d, (0, 0.42, 0.095), (0.6, 0.76, 0.19), "+z", 0.02, 0.01, 0.17)
    b.box(d, (0, 0.8, 0.14), (0.66, 0.03, 0.28), 0.008, rot=(6, 0, 0))
    # Breakers inside
    b.box(g, (0, 0.44, 0.04), (0.48, 0.6, 0.02))
    for r in range(2):
        for c in range(4):
            b.box("polymer", (-0.15 + c * 0.1, 0.56 - r * 0.2, 0.07), (0.07, 0.13, 0.05), 0.006)
            b.box("steel", (-0.15 + c * 0.1, 0.57 - r * 0.2, 0.1), (0.022, 0.04, 0.02), skip="-z")
    b.box("steel", (0, 0.18, 0.06), (0.4, 0.03, 0.03))
    p = m.part("Door", (-0.29, 0.42, 0.2)).swing((0, 1, 0), -110)
    p.box(g, (0, 0.42, 0.204), (0.57, 0.72, 0.022), 0.006)
    p.box(g, (0, 0.42, 0.214), (0.44, 0.58, 0.01), 0.004, skip="-z")
    p.box(d, (0.22, 0.42, 0.222), (0.05, 0.13, 0.016), 0.004, skip="-z")
    p.box("polymer", (0.22, 0.4, 0.234), (0.024, 0.08, 0.022), 0.006)
    flat(p, "warning_yellow", 0, 0.6, 0.2225, 0.15, 0.13)
    p.quad("warning_stripe", [(-0.045, 0.56, 0.226), (0.045, 0.56, 0.226), (0, 0.64, 0.226)], (0, 0, 1))
    for k in range(4):
        p.box(d, (-0.06, 0.2 + k * 0.035, 0.22), (0.24, 0.014, 0.008), skip="-z")
    flat(p, "rust", -0.17, 0.095, 0.2185, 0.18, 0.04)
    for y in (0.2, 0.64):
        b.tube("steel", (-0.29, y - 0.04, 0.208), (-0.29, y + 0.04, 0.208), 0.014, sides=6)
    b.tube("steel", (0.12, 0.06, 0.1), (0.12, -0.0, 0.1), 0.038, sides=8)
    b.tube(d, (0.12, 0.06, 0.1), (0.12, 0.03, 0.1), 0.05, sides=6)
    b.tube("steel", (-0.14, 0.06, 0.08), (-0.14, 0.0, 0.08), 0.026, sides=7)


def fence_gate(m):
    b = m.body
    w, h, hw = 1.4, 1.9, 0.7
    g = "metal_galv"
    for s in (-1, 1):
        x = s * 0.79
        b.tube("steel_dark", (x, 0, 0), (x, 2.1, 0), 0.05, sides=8)
        b.tube("steel_dark", (x, 2.1, 0), (x, 2.155, 0), 0.06, 0.02, 8)
        b.tube("concrete_dark", (x, 0, 0), (x, 0.06, 0), 0.125, 0.11, 8, caps="b")
    for y in (0.32, 1.66):
        b.box("steel_dark", (-0.74, y, 0), (0.09, 0.05, 0.05), 0.008)
        b.tube("steel", (-0.73, y - 0.05, 0), (-0.73, y + 0.05, 0), 0.026, sides=6)
    p = m.part("Gate", (-0.73, 1.0, 0)).swing((0, 1, 0), -88)
    for y0, x0, y1, x1, r in ((0.08, -hw, 0.08, hw, 0.026), (h, -hw, h, hw, 0.026), (0.08, -hw, h, -hw, 0.026), (0.08, hw, h, hw, 0.026),
                              (0.08, -hw, h, hw, 0.018), (0.99, -hw, 0.99, hw, 0.018)):
        p.tube(g, (x0, y0, 0), (x1, y1, 0), r, sides=6)
    wall_quad(p, "chainlink", -hw, 0.0, hw, 0.0, 0.08, h)
    p.box("steel_dark", (hw + 0.02, 1.04, 0), (0.1, 0.06, 0.05), 0.01)
    p.tube("steel", (hw - 0.12, 1.08, 0.035), (hw + 0.1, 1.08, 0.035), 0.012, sides=5)
    p.box("steel_dark", (hw, 1.06, 0.02), (0.05, 0.05, 0.05))
    for k in range(5):
        p.box("steel_dark", (hw + 0.03 - k * 0.018, 1.02 - k * 0.026, 0.045), (0.03 if k % 2 else 0.012, 0.034, 0.012 if k % 2 else 0.03))
    p.box("brass", (hw - 0.06, 0.89, 0.05), (0.055, 0.06, 0.026), 0.006)
    m.open_cols = [[[s * 0.79, 1.0, 0], [0.12, 2.0, 0.12]] for s in (-1, 1)] + [[[-0.71, 0.95, 0.71], [0.08, 1.9, 1.42]]]


def satellite_dish(m):
    b = m.body
    for a in (0.0, 2.09, 4.19):
        f = Vector((math.cos(a), 0, math.sin(a))) * 0.42
        b.tube("steel_dark", (0, 0.46, 0), f + Vector((0, 0.04, 0)), 0.02, sides=5)
        b.box("concrete_dark", f + Vector((0, 0.035, 0)), (0.2, 0.07, 0.2), 0.018)
    b.tube("steel", (0, 0.02, 0), (0, 0.78, 0), 0.034, sides=8)
    b.tube("steel_dark", (0, 0.42, 0), (0, 0.5, 0), 0.05, sides=8)
    with b.at((0, 0.78, 0.04), (58, 0, 0)):
        R, D, n = 0.5, 0.16, 12
        prof = [(R * t, D * t * t) for t in (0.0, 0.34, 0.68, 1.0)]
        for j in range(3):
            (r0, y0), (r1, y1) = prof[j], prof[j + 1]
            for k in range(n):
                a, c = math.tau * k / n, math.tau * (k + 1) / n
                mid = Vector((math.cos((a + c) / 2), 0, math.sin((a + c) / 2)))
                up = Vector((0, 1, 0)) - mid * 0.4
                pts = [Vector((math.cos(a) * r0, y0, math.sin(a) * r0)), Vector((math.cos(c) * r0, y0, math.sin(c) * r0)),
                       Vector((math.cos(c) * r1, y1, math.sin(c) * r1)), Vector((math.cos(a) * r1, y1, math.sin(a) * r1))]
                if r0 == 0:
                    pts = pts[1:]
                b.quad("plastic_white", pts, up)
                b.quad("metal_grey", [p - Vector((0, 0.014, 0)) for p in pts], -up)
        hoopy(b, "steel_dark", (0, D - 0.004, 0), R, 0.014, "y", n)
        b.tube("steel_dark", (0, 0.0, -0.44), (0, 0.46, -0.03), 0.016, sides=5)
        for s in (-1, 1):
            b.tube("steel_dark", (s * 0.36, 0.1, 0.26), (0, 0.45, 0.02), 0.01, sides=4)
        b.box("polymer", (0, 0.47, 0), (0.08, 0.09, 0.1), 0.012)
        b.tube("plastic_white", (0, 0.43, 0), (0, 0.4, 0), 0.035, 0.045, 8)
        b.tube("steel_dark", (0, -0.07, 0), (0, 0.0, 0), 0.075, sides=8)


def window_barricade(m):
    m.anchors = "wall"
    b = m.body
    surround(b, "plaster", 0.07, 0.92, 1.36, 0.08, 0.08, 0.04)
    b.box("plaster", (0, 0.04, 0.07), (1.18, 0.05, 0.16), 0.01)
    b.box("polymer", (0, 0.75, 0.012), (0.94, 1.38, 0.016), skip="-z")
    for i, (y, w, rot, mat) in enumerate(((0.26, 1.24, -2, "wood"), (0.56, 1.3, 3, "plywood"), (0.84, 1.22, -4, "wood_dark"), (1.12, 1.3, 2, "wood"), (1.38, 1.2, -3, "plywood"))):
        with b.at((0.02, y, 0.098 + (i % 2) * 0.004), (0, 0, rot)):
            b.box(mat, (0, 0, 0), (w, 0.2, 0.034), 0.007)
            for s in (-1, 1):
                for k in (-1, 1):
                    b.box("steel", (s * 0.52, k * 0.05, 0.018), (0.02, 0.02, 0.012), skip="-z")
    with b.at((0.02, 0.76, 0.133), (0, 0, 49)):
        b.box("wood_dark", (0, 0, 0), (1.56, 0.17, 0.032), 0.007)
        for s in (-1, 1):
            for k in (-1, 1):
                b.box("steel", (s * 0.66, k * 0.04, 0.016), (0.02, 0.02, 0.01), skip="-z")


def entrance_canopy(m):
    b = m.body
    w, d, top = 3.6, 2.2, 3.2
    b.box("concrete", (0, top - 0.14, d / 2), (w, 0.28, d), 0.03)
    b.box("concrete_panel", (0, top + 0.02, d / 2 - 0.01), (w - 0.14, 0.07, d - 0.16), 0.016)
    b.box("concrete_dark", (0, top - 0.295, d / 2), (w - 0.22, 0.05, d - 0.22), 0.01)
    b.box("steel_dark", (0, top - 0.14, d), (w - 0.1, 0.07, 0.014), skip="-z")
    for s in (-1, 1):
        b.box("steel_dark", (s * w / 2, top - 0.14, d / 2), (0.014, 0.07, d - 0.1), skip="-x" if s > 0 else "+x")
    for x in (-0.9, 0.0, 0.9):
        b.box("metal_white", (x, top - 0.335, d * 0.55), (0.52, 0.04, 0.18), 0.008)
        b.box("screen_off", (x, top - 0.355, d * 0.55), (0.44, 0.012, 0.11), skip="+y")
    for s in (-1, 1):
        x, z = s * (w / 2 - 0.24), d - 0.26
        b.box("concrete_white", (x, 1.46, z), (0.32, 2.92, 0.32), 0.035)
        b.box("concrete_dark", (x, 0.09, z), (0.42, 0.18, 0.42), 0.03)
        b.box("concrete_panel", (x, top - 0.34, z), (0.42, 0.13, 0.42), 0.025)
        for k in (-1, 1):
            b.box("concrete_panel", (x, 1.4, z + k * 0.158), (0.14, 2.2, 0.014), 0.004)
    b.tube("metal_grey", (w / 2 - 0.1, top - 0.02, 0.2), (w / 2 - 0.1, 0.02, 0.2), 0.042, sides=7)
    for y in (0.6, 1.8):
        b.tube("steel_dark", (w / 2 - 0.1, y, 0.2), (w / 2 - 0.1, y + 0.05, 0.2), 0.052, sides=7)
    with b.at((-0.7, top - 0.14, d + 0.0105), (0, 0, 18)):
        flat(b, "crack", 0, 0, 0, 0.016, 0.22)


KINDS = {f.__name__: f for f in (
    metal_exterior_door, wooden_exterior_door, rollup_garage_door, storefront_shutter, window_frame, exterior_air_conditioner, rain_gutter,
    drainpipe, fire_escape_ladder, exterior_staircase, building_awning, shop_sign, security_camera, electrical_box, fence_gate, satellite_dish,
    window_barricade, entrance_canopy)}
