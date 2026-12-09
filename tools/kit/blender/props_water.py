"""
Everglades water and fieldwork dressing (garden batch requirements 21-40; the crab trap, 29,
and the channel buoy, 39, are the existing code-built props, rematerialed). Frame and
registration as in props.py: origin on the floor, front +z; wall props back at z = 0.
"""
import math

from mathutils import Vector

import components as C
from props import GALV, PL_BLACK, PL_BLUE, PL_WHITE, PL_YELLOW, RUBBER, STAIN, STEEL, dressing
from props_garden import (BRASS, DARKWOOD, P_GREY, PL_BEIGE, PL_GREEN, PL_RED, STRAP, TWINE,
                          loft, smooth, torus, tub)


@dressing("dock_cleat", "small", ((-0.15, 0.0, -0.045), (0.15, 0.092, 0.045)))
def dock_cleat(a):
    """Horn cleat: bolted foot plate, two waisted posts and a tapered cross bar."""
    p = a.body
    p.box(GALV, (0, 0.008, 0), (0.19, 0.016, 0.09), 0.005)
    for x in (-0.07, 0.07):
        for z in (-0.027, 0.027):
            p.tube(STEEL, (x, 0.014, z), (x, 0.024, z), 0.009, sides=6, caps="b")
    for x in (-0.04, 0.04):
        p.tube(GALV, (x, 0.015, 0), (x * 1.1, 0.065, 0), 0.022, 0.017, sides=8)
    p.tube(GALV, (-0.07, 0.073, 0), (0.07, 0.073, 0), 0.019, sides=8)
    for s in (-1, 1):
        p.tube(GALV, (s * 0.069, 0.073, 0), (s * 0.15, 0.081, 0), 0.019, 0.01, sides=8)


@dressing("mooring_rope_coil", "medium", ((-0.26, 0.0, -0.26), (0.5, 0.13, 0.26)), surface="wood")
def mooring_rope_coil(a):
    """Heavy line flaked into a coil, a spliced eye on the loose end."""
    p = a.body
    for k, (R, y, x, z) in enumerate(((0.24, 0.022, 0, 0), (0.19, 0.024, 0.008, -0.006), (0.14, 0.022, -0.006, 0.01),
                                      (0.22, 0.062, -0.01, 0.008), (0.17, 0.064, 0.012, 0), (0.2, 0.102, 0.004, -0.012))):
        torus(p, TWINE, (x, y, z), R, 0.023, n=16, m=5)
    p.path(TWINE, smooth([(0.2, 0.11, 0.02), (0.25, 0.08, 0.14), (0.28, 0.022, 0.22), (0.37, 0.022, 0.2)]), 0.022, sides=6)
    torus(p, TWINE, (0.43, 0.022, 0.19), 0.055, 0.021, n=10, m=5, squash=0.7)


@dressing("life_ring", "medium", ((-0.4, 0.0, 0.0), (0.4, 0.84, 0.15)), anchor="wall", surface="wood")
def life_ring(a):
    """Quartered life ring with its grab line, resting in a wall bracket."""
    p = a.body
    c = (0, 0.42, 0.085)
    p.box(P_GREY, (0, 0.42, 0.01), (0.14, 0.84, 0.02), 0.004)
    p.box(P_GREY, (0, 0.42, 0.0125), (0.62, 0.09, 0.019), 0.004)
    p.box(P_GREY, (0, 0.125, 0.07), (0.24, 0.025, 0.12), 0.004)
    p.box(P_GREY, (0, 0.145, 0.142), (0.24, 0.065, 0.016), 0.004)
    p.box(P_GREY, (0, 0.72, 0.05), (0.06, 0.03, 0.08), 0.004)
    torus(p, PL_RED, c, 0.28, 0.065, n=24, m=8, axis="z", mats=lambda i: PL_WHITE if (i + 1) % 6 < 2 else PL_RED)
    corners = [math.radians(45 + 90 * k) for k in range(4)]
    for k, t in enumerate(corners):
        here = (0.348 * math.cos(t), c[1] + 0.348 * math.sin(t), c[2])
        u = t + math.pi / 2
        there = (0.348 * math.cos(u), c[1] + 0.348 * math.sin(u), c[2])
        m = t + math.pi / 4
        sag = (0.385 * math.cos(m), c[1] + 0.385 * math.sin(m), c[2])
        p.path(PL_WHITE, [here, sag, there], 0.009, sides=5)
        C.strut(p, PL_WHITE, (0.31 * math.cos(t), c[1] + 0.31 * math.sin(t), c[2]), here, 0.03, 0.05, side=(0, 0, 1))


def _fender(p, x0, axis):
    """A cylindrical fender 0.5 m long from x0 along `axis`, blue bands and tie eyes."""
    c = (x0, 0.11, 0) if axis == "x" else (0, x0, 0.115)
    C.lathe(p, PL_WHITE, c, [(0, 0), (0.03, 0.0), (0.035, 0.03), (0.09, 0.065), (0.11, 0.12), (0.11, 0.38),
                             (0.09, 0.435), (0.035, 0.47), (0.03, 0.5), (0, 0.5)], sides=12, axis=axis,
            mats=lambda i: PL_BLUE if i in (1, 2, 6, 7) else PL_WHITE)


@dressing("boat_fender", "medium", ((-0.3, 0.0, -0.12), (0.45, 0.22, 0.24)), surface="wood")
def boat_fender(a):
    """Fender lying on its side with its lanyard trailing."""
    p = a.body
    _fender(p, -0.27, "x")
    torus(p, PL_BLUE, (-0.275, 0.11, 0), 0.026, 0.008, n=8, m=4, axis="z")
    torus(p, PL_BLUE, (0.25, 0.11, 0), 0.026, 0.008, n=8, m=4, axis="z")
    p.path(TWINE, smooth([(0.26, 0.11, 0), (0.34, 0.015, 0.03), (0.43, 0.012, 0.1), (0.3, 0.012, 0.18), (0.16, 0.012, 0.22)]), 0.011, sides=5)


@dressing("boat_fender_hung", "medium", ((-0.11, 0.0, 0.0), (0.11, 1.02, 0.23)), anchor="wall", surface="wood")
def boat_fender_hung(a):
    """Fender hanging by its lanyard from a wall hook."""
    p = a.body
    _fender(p, 0.0, "y")
    p.box(GALV, (0, 0.975, 0.009), (0.06, 0.09, 0.018), 0.004)
    p.path(GALV, [(0, 0.96, 0.01), (0, 0.95, 0.06), (0, 0.99, 0.07)], 0.009, sides=6)
    torus(p, PL_BLUE, (0, 0.505, 0.115), 0.025, 0.008, n=8, m=4, axis="z")
    p.path(PL_BLUE, [(0, 0.52, 0.115), (-0.014, 0.76, 0.09), (0, 0.965, 0.05), (0.014, 0.76, 0.09), (0.003, 0.52, 0.115)], 0.008, sides=5)


@dressing("boat_paddle", "medium", ((-0.62, 0.0, -0.095), (0.62, 0.045, 0.095)))
def boat_paddle(a):
    """Telescoping paddle: T grip, two shaft sections joined by a locking collar, wide blade."""
    p = a.body
    p.box(PL_BLACK, (-0.6, 0.02, 0), (0.035, 0.032, 0.12), 0.01)
    p.tube(GALV, (-0.59, 0.02, 0), (-0.08, 0.02, 0), 0.017, sides=8)
    p.tube(PL_BLACK, (-0.11, 0.02, 0), (-0.03, 0.02, 0), 0.023, sides=8, ch=0.004)
    p.box(PL_YELLOW, (-0.07, 0.04, 0), (0.035, 0.01, 0.016), 0.002)
    p.tube(GALV, (-0.04, 0.02, 0), (0.25, 0.02, 0), 0.0145, sides=8)
    p.tube(PL_BLACK, (-0.46, 0.02, 0), (-0.34, 0.02, 0), 0.021, sides=8)
    p.tube(PL_YELLOW, (0.2, 0.02, 0), (0.3, 0.02, 0), 0.02, 0.017, sides=8)
    C.prism(p, PL_YELLOW, [(0.28, -0.022), (0.4, -0.085), (0.59, -0.092), (0.62, -0.07), (0.62, 0.07), (0.59, 0.092), (0.4, 0.085), (0.28, 0.022)], 0.012, 0.025)
    C.strut(p, PL_YELLOW, (0.28, 0.026, 0), (0.55, 0.027, 0), 0.016, 0.01, side=(0, 0, 1))


@dressing("fuel_line", "medium", ((-0.34, 0.0, -0.17), (0.21, 0.08, 0.17)), surface="wood")
def fuel_line(a):
    """Outboard fuel hose in a loose double bend, primer bulb in the middle, brass fittings."""
    p = a.body
    p.path(RUBBER, smooth([(-0.3, 0.016, -0.12), (-0.18, 0.012, -0.155), (-0.07, 0.012, -0.1), (-0.12, 0.012, -0.02), (-0.09, 0.025, 0.02), (-0.07, 0.038, 0.02)]), 0.012, sides=6)
    p.path(RUBBER, smooth([(0.09, 0.038, 0.02), (0.13, 0.014, 0.025), (0.2, 0.012, 0.09), (0.12, 0.012, 0.155), (-0.05, 0.012, 0.13), (-0.2, 0.012, 0.155), (-0.29, 0.016, 0.12)]), 0.012, sides=6)
    C.lathe(p, RUBBER, (0.01, 0.04, 0.02), [(0, -0.085), (0.017, -0.085), (0.04, -0.04), (0.04, 0.035), (0.018, 0.08), (0, 0.08)], sides=10, axis="x")
    for x, z, d in ((-0.3, -0.12, -1), (-0.29, 0.12, -1)):
        p.tube(BRASS, (x + 0.01, 0.016, z), (x - 0.04, 0.016, z), 0.017, sides=8, ch=0.003)
        p.box(BRASS, (x - 0.02, 0.016, z), (0.014, 0.032, 0.044), 0.003)
    p.tube(BRASS, (0.085, 0.04, 0.02), (0.108, 0.033, 0.022), 0.018, sides=8)


@dressing("tackle_box", "medium", ((-0.23, 0.0, -0.175), (0.23, 0.365, 0.15)), surface="wood", pen=8.0)
def tackle_box(a):
    """Open tackle box: lid thrown back, two cantilever trays stepped up and forward, lures in
    their compartments."""
    p = a.body
    tub(p, PL_GREEN, (-0.21, 0.21, -0.1, 0.1, 0.0), (-0.23, 0.23, -0.11, 0.11, 0.14))
    p.box(PL_BEIGE, (0, 0.04, 0), (0.4, 0.056, 0.17))
    with p.at((0, 0.14, -0.108), (-12, 0, 0)):
        p.box(PL_GREEN, (0, 0.11, -0.012), (0.46, 0.22, 0.022), 0.008)
        p.box(PL_BEIGE, (0, 0.11, 0.003), (0.4, 0.17, 0.006))
        p.box(PL_BEIGE, (0, 0.222, -0.012), (0.12, 0.014, 0.016), 0.004)
    for n, (y, z) in enumerate(((0.19, -0.015), (0.245, 0.09))):
        tub(p, PL_BEIGE, (-0.2, 0.2, z - 0.05, z + 0.05, y), (-0.205, 0.205, z - 0.056, z + 0.056, y + 0.035), wall=0.006)
        for x in (-0.067, 0.067):
            p.box(PL_BEIGE, (x, y + 0.019, z), (0.005, 0.026, 0.102))
        for k, x in enumerate((-0.135, -0.005, 0.13)):
            p.tube(PL_RED, (x - 0.035, y + 0.016, z - 0.02 + 0.02 * k), (x + 0.04, y + 0.016, z + 0.025 - 0.02 * n), 0.01, 0.004, sides=6)
    for x in (-0.213, 0.213):
        C.strut(p, PL_GREEN, (x, 0.1, -0.06), (x, 0.25, 0.1), 0.006, 0.014)
        C.strut(p, PL_GREEN, (x, 0.1, 0.03), (x, 0.2, -0.015), 0.006, 0.014)
    for x in (-0.12, 0.12):
        p.box(PL_BEIGE, (x, 0.122, 0.116), (0.045, 0.04, 0.012), 0.003)
    a.col((0, 0.07, 0), (0.46, 0.14, 0.22))
    a.col((0, 0.25, -0.13), (0.46, 0.23, 0.06))


@dressing("fishing_rod_holder", "large", ((-0.36, 0.0, 0.0), (0.36, 1.71, 0.17)), anchor="wall", surface="wood")
def fishing_rod_holder(a):
    """Wall board with three angled rod tubes, two spinning rods left standing in them."""
    p = a.body
    with p.at((0, -0.24, 0)):
        for y in (0.34, 0.8):
            p.box(DARKWOOD, (0, y, 0.016), (0.72, 0.11, 0.032), 0.006)
        for k, x in enumerate((-0.24, 0.0, 0.24)):
            for y in (0.34, 0.8):
                torus(p, PL_WHITE, (x, y, 0.07), 0.033, 0.008, n=10, m=4)
                p.box(PL_WHITE, (x, y, 0.037), (0.04, 0.016, 0.018))
            p.tube(PL_WHITE, (x, 0.24, 0.07), (x, 0.86, 0.07), 0.028, sides=10, caps="a")
        for x, top in ((-0.24, 1.95), (0.24, 1.78)):
            p.tube(STRAP, (x, 0.25, 0.07), (x, 0.99, 0.07), 0.016, sides=8)
            p.tube(PL_WHITE, (x, 0.9, 0.07), (x, 0.93, 0.07), 0.019, sides=8)
            p.tube(STEEL, (x, 0.98, 0.07), (x + 0.02, top, 0.075), 0.008, 0.003, sides=6)
            p.box(STEEL, (x, 0.955, 0.1), (0.016, 0.03, 0.05), 0.003)
            p.tube(STEEL, (x - 0.028, 0.955, 0.14), (x + 0.028, 0.955, 0.14), 0.034, sides=10, ch=0.005)
            p.box(STEEL, (x + 0.045, 0.955, 0.14), (0.03, 0.01, 0.01))
            for f in (0.3, 0.65, 1.0):
                y = 0.98 + (top - 0.98) * f
                torus(p, STEEL, (x + 0.02 * f, y, 0.088), 0.012 - 0.004 * f, 0.0025, n=6, m=3, axis="y")


@dressing("landing_net", "medium", ((-0.23, 0.0, 0.0), (0.23, 1.45, 0.2)), anchor="wall", surface="wood")
def landing_net(a):
    """Long-handled landing net hung by its grip: rounded hoop and a slack mesh bag."""
    p = a.body
    p.box(PL_BLACK, (0, 1.42, 0.012), (0.07, 0.06, 0.024), 0.004)
    p.tube(PL_BLACK, (0, 1.42, 0.02), (0, 1.42, 0.07), 0.009, sides=6)
    p.tube(PL_BLACK, (0, 1.2, 0.055), (0, 1.45, 0.055), 0.019, sides=8, ch=0.004)
    p.tube(GALV, (0, 0.66, 0.055), (0, 1.22, 0.055), 0.013, sides=8)
    p.box(PL_BLACK, (0, 0.65, 0.055), (0.07, 0.05, 0.035), 0.008)
    hoop = [(0.0, 0.65), (-0.13, 0.6), (-0.215, 0.45), (-0.2, 0.28), (-0.11, 0.19), (0.0, 0.17),
            (0.11, 0.19), (0.2, 0.28), (0.215, 0.45), (0.13, 0.6)]
    ring = [Vector((x, y, 0.055)) for x, y in hoop]
    p.path(GALV, ring + [ring[0]], 0.009, sides=6)
    low = [Vector((v.x * 0.45, 0.02 + (v.y - 0.17) * 0.3, 0.15 + 0.035 * (v.x == 0))) for v in ring]
    mid = [a0.lerp(b0, 0.52) + Vector((0, -0.02, 0.025)) for a0, b0 in zip(ring, low)]
    for rows in (ring, mid), (mid, low):
        for i in range(len(ring)):
            j = (i + 1) % len(ring)
            C.strut(p, STRAP, rows[0][i], rows[1][j], 0.005, 0.005)
            C.strut(p, STRAP, rows[0][j], rows[1][i], 0.005, 0.005)
    for row in (mid, low):
        for i in range(len(ring)):
            C.strut(p, STRAP, row[i], row[(i + 1) % len(ring)], 0.005, 0.005)


@dressing("water_sampling_pole", "medium", ((-0.08, 0.0, 0.0), (0.08, 2.3, 0.17)), anchor="wall", surface="metal")
def water_sampling_pole(a):
    """Extending dipper pole in two wall clips, a sample bottle clamped at an angle on top."""
    p = a.body
    for y in (0.45, 1.5):
        p.box(PL_BLACK, (0, y, 0.01), (0.09, 0.05, 0.02), 0.004)
        p.box(PL_BLACK, (0, y, 0.033), (0.045, 0.04, 0.034), 0.004)
    p.tube(GALV, (0, 0.03, 0.065), (0, 1.25, 0.065), 0.018, sides=8)
    p.tube(PL_BLACK, (0, 0.0, 0.065), (0, 0.24, 0.065), 0.023, sides=8, ch=0.005)
    p.tube(PL_BLACK, (0, 1.22, 0.065), (0, 1.3, 0.065), 0.024, sides=8, ch=0.004)
    p.tube(GALV, (0, 1.28, 0.065), (0, 2.08, 0.065), 0.013, sides=8)
    p.box(PL_BLACK, (0, 2.09, 0.07), (0.04, 0.07, 0.045), 0.008)
    C.strut(p, PL_BLACK, (0, 2.09, 0.08), (0, 2.15, 0.11), 0.025, 0.02)
    with p.at((0, 2.07, 0.105), (14, 0, 0)):
        C.lathe(p, PL_WHITE, (0, 0, 0), [(0, 0), (0.048, 0), (0.052, 0.012), (0.052, 0.15), (0.028, 0.185), (0.028, 0.2), (0, 0.2)], sides=12)
        p.tube(PL_BLACK, (0, 0.195, 0), (0, 0.222, 0), 0.033, sides=10, ch=0.003)
        torus(p, PL_BLACK, (0, 0.075, 0), 0.054, 0.007, n=12, m=4)


@dressing("secchi_disk", "medium", ((-0.11, 0.0, -0.125), (0.34, 0.07, 0.125)), surface="wood")
def secchi_disk(a):
    """Quartered black and white survey disk with eye bolt and weight, its marked line wound
    on a hand frame beside it."""
    p = a.body
    p.tube(PL_BLACK, (0, 0.0, 0), (0, 0.028, 0), 0.035, sides=10, ch=0.004)
    for q in range(4):
        pts = [(0, 0)] + [(0.11 * math.cos(math.radians(q * 90 + d)), 0.11 * math.sin(math.radians(q * 90 + d)))
                          for d in range(0, 91, 18)]
        C.prism(p, PL_WHITE if q % 2 else PL_BLACK, pts, 0.026, 0.036)
    p.tube(PL_BLACK, (0, 0.03, 0), (0, 0.052, 0), 0.007, sides=6)
    torus(p, PL_BLACK, (0, 0.06, 0), 0.012, 0.004, n=8, m=4, axis="z")
    for x in (0.2, 0.32):
        p.box(PL_BLACK, (x, 0.012, 0), (0.016, 0.024, 0.13), 0.003)
    p.box(PL_BLACK, (0.26, 0.012, 0), (0.12, 0.014, 0.016), 0.003)
    p.tube(TWINE, (0.213, 0.02, 0), (0.307, 0.02, 0), 0.019, sides=8)
    p.path(TWINE, [(0.0, 0.066, 0), (0.07, 0.04, 0.05), (0.14, 0.006, 0.08), (0.2, 0.006, 0.05), (0.25, 0.02, 0.012)], 0.005, sides=5)


@dressing("staff_gauge", "large", ((-0.09, 0.0, -0.09), (0.09, 1.82, 0.09)), pen=14.0)
def staff_gauge(a):
    """Water-level staff: white graduated board with black E-blocks and red metre marks on a
    galvanised post and bolted foot."""
    p = a.body
    p.box(GALV, (0, 0.008, 0), (0.18, 0.016, 0.18), 0.004)
    p.box(GALV, (0, 0.91, -0.025), (0.05, 1.8, 0.04), 0.006)
    p.box(PL_WHITE, (0, 1.06, 0.005), (0.12, 1.5, 0.016), 0.003)
    for k in range(14):
        y = 0.36 + k * 0.1
        mat = "pbr_metal_painted_red" if k % 5 == 4 else PL_BLACK
        x = -0.026 if k % 2 else 0.026
        p.box(mat, (x * 1.75, y + 0.025, 0.0165), (0.014, 0.05, 0.003))
        for n in range(3):
            p.box(mat, (x * 0.85, y + 0.005 + n * 0.02, 0.0165), (0.038, 0.01, 0.003))
    for y in (0.33, 1.77):
        for x in (-0.048, 0.048):
            p.tube(GALV, (x, y, 0.012), (x, y, 0.02), 0.007, sides=6)
    a.col((0, 0.91, -0.005), (0.12, 1.82, 0.08))


@dressing("field_weather_station", "large", ((-0.555, 0.0, -0.31), (0.56, 2.3, 0.565)), pen=10.0)
def field_weather_station(a):
    """Survey mast on a tripod: cup anemometer and vane on a crossarm, louvred sensor shield,
    rain funnel, solar panel and logger box."""
    p = a.body
    for k in range(3):
        t = math.radians(90 + k * 120)
        foot = (0.52 * math.cos(t), 0.012, 0.52 * math.sin(t))
        C.strut(p, GALV, foot, (0, 0.72, 0), 0.032, 0.032)
        p.box(GALV, (foot[0], 0.01, foot[2]), (0.09, 0.02, 0.09), 0.004)
        C.strut(p, GALV, (foot[0] * 0.5, 0.36, foot[2] * 0.5), (0, 0.36, 0), 0.016, 0.016)
    p.tube(GALV, (0, 0.34, 0), (0, 2.12, 0), 0.027, sides=8)
    p.tube(GALV, (-0.45, 2.05, 0), (0.45, 2.05, 0), 0.016, sides=8)
    # anemometer
    p.tube(PL_BLACK, (-0.45, 2.04, 0), (-0.45, 2.2, 0), 0.021, sides=8)
    for k in range(3):
        t = k * math.tau / 3 + 0.4
        end = (-0.45 + 0.1 * math.cos(t), 2.19, 0.1 * math.sin(t))
        p.tube(PL_BLACK, (-0.45, 2.19, 0), end, 0.005, sides=5)
        p.tube(PL_BLACK, (end[0], 2.19, end[2]), (end[0] - 0.035 * math.sin(t), 2.19, end[2] + 0.035 * math.cos(t)), 0.034, 0.006, sides=8)
    # wind vane
    p.tube(PL_BLACK, (0.45, 2.04, 0), (0.45, 2.22, 0), 0.021, sides=8)
    p.tube(PL_BLACK, (0.35, 2.22, 0), (0.55, 2.22, 0), 0.007, sides=6)
    C.prism(p, PL_WHITE, [(0.33, 0.0), (0.4, -0.004), (0.4, 0.004)], 2.2, 2.3)
    p.tube(PL_BLACK, (0.52, 2.22, 0), (0.56, 2.22, 0), 0.018, 0.003, sides=6)
    # louvred radiation shield
    p.box(GALV, (0.09, 1.62, 0), (0.18, 0.02, 0.025), 0.003)
    p.tube(PL_WHITE, (0.17, 1.46, 0), (0.17, 1.64, 0), 0.025, sides=8)
    for k in range(6):
        C.lathe(p, PL_WHITE, (0.17, 1.47 + k * 0.03, 0), [(0.02, 0), (0.085, 0), (0.07, 0.016), (0.02, 0.016)], sides=10)
    # rain gauge funnel
    p.box(GALV, (-0.11, 1.28, 0), (0.22, 0.02, 0.025), 0.003)
    C.lathe(p, PL_WHITE, (-0.23, 1.262, 0), [(0, 0), (0.055, 0), (0.055, 0.13), (0.095, 0.19), (0.095, 0.205), (0.082, 0.205), (0.015, 0.13), (0, 0.13)], sides=12)
    # logger box and solar panel
    p.box(P_GREY, (0, 0.98, 0.085), (0.26, 0.32, 0.12), 0.012)
    p.box(P_GREY, (0, 0.98, 0.15), (0.22, 0.28, 0.014), 0.004)
    p.tube(PL_BLACK, (0.07, 0.98, 0.15), (0.07, 0.98, 0.17), 0.014, sides=8)
    with p.at((0, 1.52, 0.17), (-42, 0, 0)):
        p.box(GALV, (0, 0, 0), (0.42, 0.3, 0.02), 0.004)
        p.box(PL_BLACK, (0, 0, 0.013), (0.39, 0.27, 0.006))
        for x in (-0.065, 0.065):
            p.box(GALV, (x, 0, 0.018), (0.004, 0.27, 0.003))
    C.strut(p, GALV, (0, 1.46, 0.0), (0, 1.52, 0.17), 0.025, 0.02)
    p.path(PL_BLACK, [(0.17, 1.47, 0), (0.035, 1.36, 0.03), (0.035, 1.12, 0.05)], 0.006, sides=5)
    a.col((0, 0.35, 0), (0.6, 0.7, 0.6))
    a.col((0, 1.4, 0.04), (0.42, 1.4, 0.24))


@dressing("insect_light_trap", "medium", ((-0.21, 0.0, -0.21), (0.21, 0.68, 0.21)), surface="wood", pen=6.0)
def insect_light_trap(a):
    """Wetland moth trap: collecting bucket with a funnel, clear baffles round an upright lamp
    tube, rain roof and hanging loop."""
    p = a.body
    C.lathe(p, PL_BLACK, (0, 0, 0), [(0, 0), (0.15, 0), (0.172, 0.24), (0.185, 0.245), (0.185, 0.262), (0.16, 0.262), (0, 0.262)], sides=14)
    C.lathe(p, PL_WHITE, (0, 0, 0), [(0.04, 0.262), (0.2, 0.34), (0.2, 0.352), (0.188, 0.352), (0.035, 0.28), (0.04, 0.262)], sides=14)
    p.tube(PL_BLACK, (0, 0.262, 0), (0, 0.31, 0), 0.035, sides=10)
    p.tube("light_cool", (0, 0.31, 0), (0, 0.55, 0), 0.022, sides=10)
    for k in range(4):
        with p.at((0, 0, 0), (0, 45 + k * 90, 0)):
            p.box(PL_WHITE, (0.11, 0.445, 0), (0.15, 0.21, 0.006))
    C.lathe(p, PL_BLACK, (0, 0.545, 0), [(0, 0), (0.21, 0), (0.21, 0.012), (0.05, 0.055), (0, 0.055)], sides=14)
    torus(p, PL_BLACK, (0, 0.636, 0), 0.04, 0.007, n=10, m=4, axis="z")
    a.lamp((0, 0.45, 0), "9db4ff", 0.4, 2.2)


@dressing("sample_bucket", "medium", ((-0.19, 0.0, -0.19), (0.19, 0.46, 0.19)), surface="wood", pen=6.0)
def sample_bucket(a):
    """Field bucket holding capped sample bottles, bail handle standing up."""
    p = a.body
    C.lathe(p, PL_WHITE, (0, 0, 0), [(0, 0), (0.14, 0), (0.17, 0.3), (0.182, 0.302), (0.182, 0.318), (0.158, 0.318), (0.13, 0.02), (0, 0.02)], sides=14)
    torus(p, PL_WHITE, (0, 0.2, 0), 0.163, 0.006, n=14, m=4)
    for k, (x, z, h) in enumerate(((-0.065, -0.04, 0.34), (0.045, -0.065, 0.3), (0.065, 0.05, 0.37), (-0.04, 0.065, 0.28))):
        C.lathe(p, PL_WHITE, (x, 0.02, z), [(0, 0), (0.042, 0), (0.042, h - 0.075), (0.022, h - 0.045), (0.022, h - 0.02), (0, h - 0.02)], sides=8)
        p.tube(PL_BLUE, (x, h - 0.008, z), (x, h + 0.022, z), 0.028, sides=8)
    arc = [(0.175 * math.cos(math.radians(d)), 0.3 + 0.15 * math.sin(math.radians(d)), 0.0) for d in range(0, 181, 30)]
    p.path(GALV, arc, 0.006, sides=5)
    p.tube(PL_BLUE, (-0.04, 0.45, 0), (0.04, 0.45, 0), 0.014, sides=8)


@dressing("dry_bag", "medium", ((-0.19, 0.0, -0.17), (0.19, 0.56, 0.2)), surface="wood", pen=6.0)
def dry_bag(a):
    """Roll-top dry bag standing on its flat base: folded neck clipped at both ends, welded
    patch and carry strap."""
    p = a.body
    def ring(y, rx, rz):
        return [(rx * math.cos(k * math.tau / 12), y, rz * math.sin(k * math.tau / 12)) for k in range(12)]
    loft(p, PL_YELLOW, [ring(0.0, 0.13, 0.125), ring(0.02, 0.155, 0.15), ring(0.17, 0.162, 0.158),
                        ring(0.3, 0.15, 0.14), ring(0.41, 0.145, 0.095), ring(0.47, 0.155, 0.035)],
         mats=lambda k: PL_BLACK if k == 0 else PL_YELLOW)
    p.tube(PL_YELLOW, (-0.16, 0.49, 0.0), (0.16, 0.49, 0.0), 0.036, sides=8)
    p.box(PL_YELLOW, (0, 0.463, 0), (0.31, 0.02, 0.055), 0.004)
    for s in (-1, 1):
        p.box(PL_BLACK, (s * 0.172, 0.49, 0), (0.028, 0.055, 0.082), 0.008)
        C.strut(p, PL_BLACK, (s * 0.17, 0.47, 0), (s * 0.15, 0.4, 0), 0.03, 0.007, side=(0, 0, 1))
    C.prism(p, PL_WHITE, [(-0.05, 0.15), (0.05, 0.15), (0.05, 0.162), (-0.05, 0.162)], 0.15, 0.21)
    p.path(PL_BLACK, [(-0.07, 0.44, 0.08), (-0.1, 0.34, 0.17), (-0.095, 0.15, 0.185), (-0.07, 0.04, 0.15)], 0.014, sides=4)
    p.path(PL_BLACK, [(-0.07, 0.505, 0), (-0.05, 0.545, 0), (0.05, 0.545, 0), (0.07, 0.505, 0)], 0.012, sides=5)


@dressing("dock_ladder", "large", ((-0.28, 0.0, -0.43), (0.28, 2.3, 0.07)), pen=14.0)
def dock_ladder(a):
    """Pier access ladder: two stainless rails curving back over the deck edge, ribbed treads
    and standoffs. Place its -z side against the pier face, deck at about 1.55 m."""
    p = a.body
    for s in (-1, 1):
        x = s * 0.24
        p.path(STAIN, [(x, 0.0, 0), (x, 1.95, 0), (x, 2.2, -0.06), (x, 2.28, -0.2), (x, 2.2, -0.34), (x, 1.98, -0.4), (x, 1.55, -0.4)], 0.022, sides=8)
        p.tube(STAIN, (x, 1.55, -0.4), (x, 1.57, -0.4), 0.05, sides=8)
        for y in (0.45, 1.36):
            p.tube(STAIN, (x, y, 0), (x, y, -0.19), 0.016, sides=6)
            p.box(STAIN, (x, y, -0.195), (0.07, 0.1, 0.014), 0.004)
    for k in range(6):
        y = 0.1 + k * 0.28
        p.box(STAIN, (0, y, 0.008), (0.47, 0.03, 0.09), 0.006)
        for z in (-0.016, 0.034):
            p.box(RUBBER, (0, y + 0.018, z), (0.4, 0.008, 0.018))
    a.col((0, 1.0, 0), (0.53, 2.0, 0.1))
    a.col((0, 2.15, -0.2), (0.53, 0.28, 0.46))


@dressing("boat_launch_roller", "medium", ((-0.36, 0.0, -0.62), (0.36, 0.34, 0.62)), pen=18.0)
def boat_launch_roller(a):
    """Portable launch cradle: two skid rails with cross braces carrying three waisted keel
    rollers, a tow loop at the front."""
    p = a.body
    for s in (-1, 1):
        x = s * 0.3
        p.box(GALV, (x, 0.03, 0), (0.06, 0.06, 1.14), 0.008)
        for z in (-0.59, 0.59):
            p.box(RUBBER, (x, 0.032, z), (0.07, 0.064, 0.05), 0.01)
        for z in (-0.42, 0.0, 0.42):
            p.box(GALV, (x, 0.145, z), (0.024, 0.19, 0.075), 0.004)
            p.tube(STEEL, (s * 0.31, 0.2, z), (s * 0.335, 0.2, z), 0.022, sides=6)
    for z in (-0.5, 0.5):
        p.box(GALV, (0, 0.03, z), (0.545, 0.035, 0.05), 0.006)
    for z in (-0.42, 0.0, 0.42):
        p.tube(STEEL, (-0.3, 0.2, z), (0.3, 0.2, z), 0.016, sides=6)
        C.lathe(p, RUBBER, (0, 0.2, z), [(0.017, -0.25), (0.115, -0.25), (0.12, -0.2), (0.065, -0.03), (0.065, 0.03), (0.12, 0.2), (0.115, 0.25), (0.017, 0.25)], sides=12, axis="x")
    p.path(STEEL, [(-0.1, 0.03, 0.51), (-0.05, 0.03, 0.605), (0.05, 0.03, 0.605), (0.1, 0.03, 0.51)], 0.014, sides=6)
    a.col((0, 0.16, 0), (0.67, 0.32, 1.2))
