"""
Maintenance, industrial and infrastructure dressing (batch requirements 61-80). Frame and
registration as in props.py: origin on the floor, front +z; wall props back at z = 0.
"""
import math

import components as C
from props import BLUE, GALV, PL_BLACK, PL_YELLOW, RUBBER, STAIN, STEEL, dressing

CHROME = "pbr_steel_chrome"
BLUED = "pbr_steel_blued"
RED = "pbr_metal_painted_red"
YELLOW = "pbr_metal_painted_yellow"
BLACK = "pbr_metal_painted_black"
GREEN = "pbr_metal_painted_green"
PL_RED = "pbr_plastic_red"
PL_BLUE = "pbr_plastic_blue"
FOAM = "pbr_rubber_grey"
PLEAT = "pbr_fabric_white"
NET = "pbr_fabric_olive"
TIMBER = "pbr_wood_dark@weathered"
LAMP = "light_warm"


def _ring_path(p, mat, c, r, thick, sides=12, axis="y", arc=1.0):
    pts = []
    for k in range(int(round(sides * arc)) + 1):
        t = k * math.tau / sides
        u, v = r * math.cos(t), r * math.sin(t)
        q = {"x": (0, u, v), "y": (u, 0, v), "z": (u, v, 0)}[axis]
        pts.append((c[0] + q[0], c[1] + q[1], c[2] + q[2]))
    p.path(mat, pts, thick, sides=6)


@dressing("stepladder", "medium", ((-0.3, 0.0, -0.485), (0.3, 1.55, 0.43)), pen=8.0)
def stepladder(a):
    """A-frame stepladder: five treads in front, braced rear legs, red top cap."""
    p = a.body
    for s in (-1, 1):
        C.strut(p, GALV, (s * 0.27, 0.02, 0.4), (s * 0.18, 1.5, 0.04), 0.03, 0.06)
        C.strut(p, GALV, (s * 0.27, 0.02, -0.46), (s * 0.18, 1.5, -0.04), 0.03, 0.045)
        p.box(RUBBER, (s * 0.27, 0.02, 0.4), (0.045, 0.04, 0.07), 0.006)
        p.box(RUBBER, (s * 0.27, 0.02, -0.46), (0.045, 0.04, 0.055), 0.006)
        C.strut(p, GALV, (s * 0.23, 0.72, -0.255), (s * 0.23, 0.72, 0.22), 0.012, 0.028)
    for i in range(5):
        f = (i + 1) / 6.0
        y, x, z = 0.02 + 1.48 * f, 0.27 - 0.09 * f, 0.4 - 0.36 * f
        p.box(GALV, (0, y, z), (2 * x, 0.028, 0.09), 0.004)
    for f in (0.25, 0.7):
        y, x, z = 0.02 + 1.48 * f, 0.27 - 0.09 * f, -0.46 + 0.42 * f
        p.box(GALV, (0, y, z), (2 * x, 0.035, 0.022), 0.003)
    p.box(PL_RED, (0, 1.52, 0), (0.43, 0.06, 0.16), 0.012)
    for f in (0.17, 0.5, 0.83):
        a.col((0, 0.02 + 1.48 * f, 0.4 - 0.36 * f), (0.54, 0.5, 0.1))
        a.col((0, 0.02 + 1.48 * f, -0.46 + 0.42 * f), (0.54, 0.5, 0.07))


@dressing("extension_ladder", "large", ((-0.25, 0.0, -0.49), (0.25, 3.52, 0.51)), pen=8.0)
def extension_ladder(a):
    """Two-section ladder leaning back about 74 degrees; place its top against a wall."""
    p = a.body
    lean = math.atan2(0.95, 3.4)

    def at(y):                      # z on the base section at height y
        return 0.475 - y * math.tan(lean)
    for s in (-1, 1):
        C.strut(p, GALV, (s * 0.23, 0.02, at(0.02)), (s * 0.23, 2.5, at(2.5)), 0.026, 0.07)
        C.strut(p, GALV, (s * 0.2, 1.4, at(1.4) + 0.055), (s * 0.2, 3.5, at(3.5) + 0.055), 0.026, 0.05)
        p.box(RUBBER, (s * 0.23, 0.025, at(0.02)), (0.04, 0.05, 0.09), 0.008)
        p.box(PL_BLACK, (s * 0.2, 3.48, at(3.5) + 0.055), (0.036, 0.08, 0.07), 0.01)
        for y in (1.55, 2.4):       # guide brackets holding the sections together
            p.box(STEEL, (s * 0.23, y, at(y) + 0.045), (0.034, 0.06, 0.085))
    for k in range(9):
        y = 0.28 + k * 0.28
        if y < 2.45:
            p.box(GALV, (0, y, at(y)), (0.45, 0.028, 0.05), 0.004)
    for k in range(7):
        y = 1.52 + k * 0.28
        p.box(GALV, (0, y, at(y) + 0.055), (0.39, 0.026, 0.038), 0.004)
    p.tube(STEEL, (-0.02, 2.45, at(2.45)), (0.02, 2.45, at(2.45)), 0.04, sides=10)
    p.path(PL_BLACK, [(0, 2.45, at(2.45) + 0.04), (0.02, 1.2, at(1.2) + 0.06), (0.02, 1.55, at(1.55) + 0.08)], 0.008, sides=6)
    for i in range(6):
        y = 0.29 + i * 0.583
        a.col((0, y, at(y) + 0.02), (0.5, 0.583, 0.2))


@dressing("pipe_threader", "medium", ((-0.62, 0.0, -0.3), (0.62, 1.15, 0.34)), pen=22.0)
def pipe_threader(a):
    """Threading machine on its stand: motor head with chuck, carriage on two rails, die head
    and a pipe held through both."""
    p = a.body
    for x in (-0.44, 0.44):
        for z in (-0.24, 0.24):
            C.strut(p, STEEL, (x * 1.1, 0.0, z * 1.15), (x, 0.7, z), 0.045, 0.045)
    p.box(STEEL, (0, 0.3, 0), (0.95, 0.035, 0.46), 0.006)
    p.box(RED, (0, 0.72, 0), (0.98, 0.09, 0.52), 0.012)
    p.box(RED, (-0.27, 0.92, -0.03), (0.34, 0.34, 0.34), 0.05)
    p.tube(RED, (-0.47, 0.92, -0.03), (-0.43, 0.92, -0.03), 0.11, sides=12, ch=0.012)
    p.tube(STEEL, (-0.11, 0.92, -0.03), (-0.03, 0.92, -0.03), 0.12, sides=14, ch=0.01)
    for k in range(3):
        t = math.radians(90 + k * 120)
        p.box(GALV, (-0.025, 0.92 + 0.07 * math.sin(t), -0.03 + 0.07 * math.cos(t)), (0.03, 0.05, 0.05), 0.006)
    for z in (-0.19, 0.17):
        p.tube(GALV, (-0.12, 0.8, z), (0.46, 0.8, z), 0.018, sides=8)
        p.box(RED, (0.46, 0.785, z), (0.05, 0.07, 0.06), 0.006)
    p.box(RED, (0.22, 0.826, -0.01), (0.14, 0.07, 0.44), 0.012)
    p.box(RED, (0.22, 0.87, -0.15), (0.1, 0.12, 0.09), 0.012)
    p.box(STEEL, (0.2, 0.95, -0.03), (0.09, 0.19, 0.19), 0.02)          # die head
    p.tube(GALV, (0.19, 1.04, -0.03), (0.19, 1.15, -0.1), 0.012, sides=6)
    p.tube(GALV, (-0.62, 0.92, -0.03), (0.62, 0.92, -0.03), 0.032, sides=10, cap_mat=STEEL)
    p.tube(GALV, (0.54, 0.74, -0.03), (0.54, 0.9, -0.03), 0.018, sides=8)  # pipe rest
    p.box(GALV, (0.49, 0.74, -0.03), (0.12, 0.03, 0.05))
    _ring_path(p, STEEL, (0.28, 0.8, 0.3), 0.08, 0.01, sides=10, axis="z")
    p.tube(STEEL, (0.28, 0.8, 0.2), (0.28, 0.8, 0.31), 0.018, sides=8)
    for t in (0, 1, 2):
        u = math.radians(90 + t * 120)
        C.strut(p, STEEL, (0.28, 0.8, 0.3), (0.28 + 0.078 * math.cos(u), 0.8 + 0.078 * math.sin(u), 0.3), 0.012, 0.01, side=(0, 0, 1))
    p.box(STEEL, (-0.33, 0.9, 0.145), (0.1, 0.06, 0.016), 0.004)         # switch plate
    a.col((0, 0.38, 0), (0.98, 0.76, 0.54))
    a.col((-0.22, 0.93, -0.03), (0.52, 0.34, 0.34))
    a.col((0.22, 0.92, -0.03), (0.16, 0.26, 0.3))


@dressing("bench_grinder", "small", ((-0.2, 0.0, -0.11), (0.2, 0.25, 0.12)))
def bench_grinder(a):
    """Double-ended grinder: central motor, two stone wheels under half guards, tool rests."""
    p = a.body
    p.box(BLUE, (0, 0.016, 0), (0.17, 0.032, 0.19), 0.008)
    p.box(BLUE, (0, 0.06, -0.01), (0.09, 0.07, 0.11))
    p.tube(BLUE, (-0.105, 0.135, -0.01), (0.105, 0.135, -0.01), 0.068, sides=12, ch=0.008)
    for s in (-1, 1):
        x = s * 0.15
        p.tube(GALV, (x - 0.016, 0.135, 0), (x + 0.016, 0.135, 0), 0.087, sides=12)
        p.tube(GALV, (x - 0.05, 0.135, 0), (x + 0.05, 0.135, 0), 0.016, sides=6)
        # guard: top and back of the wheel
        arc = [(0.098 * math.cos(math.radians(d)), 0.098 * math.sin(math.radians(d))) for d in (30, 75, 120, 165, 215)]
        for (z0, y0), (z1, y1) in zip(arc, arc[1:]):
            C.strut(p, BLUE, (x, 0.135 + y0, z0), (x, 0.135 + y1, z1), 0.05, 0.01)
        p.box(BLUE, (s * 0.1, 0.135, -0.04), (0.052, 0.04, 0.04))
        p.box(GALV, (x, 0.095, 0.101), (0.05, 0.01, 0.038))
        p.box(BLUE, (s * 0.105, 0.07, 0.075), (0.045, 0.045, 0.02))
        p.box(BLUE, (x - s * 0.02, 0.083, 0.084), (0.05, 0.016, 0.018))


def _jack_stand(p, x):
    p.box(RED, (x, 0.012, 0), (0.25, 0.024, 0.23), 0.004)
    for sx in (-1, 1):
        for sz in (-1, 1):
            C.strut(p, RED, (x + sx * 0.105, 0.015, sz * 0.095), (x + sx * 0.035, 0.24, sz * 0.032), 0.03, 0.03)
    p.box(RED, (x, 0.245, 0), (0.1, 0.07, 0.09), 0.008)
    p.box(STEEL, (x, 0.32, 0), (0.045, 0.14, 0.036), 0.004)
    for k in range(3):
        p.box(STEEL, (x + 0.027, 0.3 + k * 0.03, 0), (0.014, 0.012, 0.03))
    for s in (-1, 1):
        p.box(STEEL, (x + s * 0.026, 0.402, 0), (0.016, 0.036, 0.05), 0.004)
    p.box(STEEL, (x, 0.388, 0), (0.07, 0.016, 0.05))
    C.strut(p, STEEL, (x + 0.045, 0.26, 0.0), (x + 0.12, 0.2, 0.0), 0.016, 0.016, side=(0, 0, 1))


@dressing("jack_stands", "medium", ((-0.325, 0.0, -0.115), (0.325, 0.42, 0.115)), pen=18.0)
def jack_stands(a):
    """A pair of ratcheting axle stands."""
    for x in (-0.2, 0.2):
        _jack_stand(a.body, x)
        a.col((x, 0.21, 0), (0.25, 0.42, 0.23))


@dressing("floor_jack", "medium", ((-0.19, 0.0, -0.36), (0.19, 0.86, 0.82)), pen=18.0)
def floor_jack(a):
    """Trolley jack: two deep side plates, lift arm with saddle, four wheels, long handle."""
    p = a.body
    for x in (-0.13, 0.13):
        with p.at((x, 0, 0)):
            p.extrude(RED, [(-0.34, 0.05), (0.3, 0.04), (0.3, 0.095), (0.04, 0.17), (-0.22, 0.17), (-0.34, 0.12)], 0.02, axis="x")
    p.box(RED, (0, 0.07, 0.02), (0.245, 0.03, 0.55), 0.004)
    for s in (-1, 1):
        p.tube(STEEL, (s * 0.135, 0.058, 0.27), (s * 0.185, 0.058, 0.27), 0.058, sides=12)
        p.tube(STEEL, (s * 0.135, 0.038, -0.31), (s * 0.175, 0.038, -0.31), 0.038, sides=8)
        C.strut(p, RED, (s * 0.07, 0.14, 0.12), (s * 0.05, 0.2, -0.25), 0.03, 0.05)
    p.tube(STEEL, (-0.147, 0.14, 0.12), (0.147, 0.14, 0.12), 0.022, sides=8)
    p.box(RED, (0, 0.2, -0.25), (0.12, 0.04, 0.07), 0.008)
    p.tube(STEEL, (0, 0.21, -0.25), (0, 0.235, -0.25), 0.03, sides=10)
    C.lathe(p, RUBBER, (0, 0.23, -0.25), [(0, 0), (0.07, 0), (0.07, 0.022), (0.05, 0.022), (0.04, 0.012), (0, 0.012)], sides=12)
    p.tube(STEEL, (0, 0.1, 0.08), (0, 0.13, 0.25), 0.035, sides=10)      # ram
    p.box(RED, (0, 0.13, 0.28), (0.09, 0.08, 0.07), 0.012)
    p.tube(STEEL, (0, 0.14, 0.29), (0, 0.82, 0.79), 0.017, sides=8)
    p.tube(RUBBER, (0, 0.74, 0.731), (0, 0.84, 0.805), 0.024, sides=8)
    a.col((0, 0.12, -0.03), (0.37, 0.24, 0.66))
    a.col((0, 0.48, 0.54), (0.06, 0.68, 0.5))


def _tyre(p, c, r=0.33, w=0.2, rim=False):
    h = w / 2
    C.lathe(p, RUBBER, c, [(r * 0.58, -h * 0.8), (r * 0.86, -h), (r * 0.97, -h * 0.72), (r, -h * 0.42), (r * 0.965, -h * 0.3),
                          (r * 0.965, -h * 0.12), (r, 0), (r, h * 0.42), (r * 0.97, h * 0.72), (r * 0.86, h),
                          (r * 0.58, h * 0.8), (r * 0.56, 0), (r * 0.58, -h * 0.8)], sides=14)
    if rim:
        C.lathe(p, STEEL, c, [(r * 0.57, h * 0.45), (r * 0.5, h * 0.66), (r * 0.42, h * 0.3), (r * 0.16, h * 0.52), (0, h * 0.52)], sides=14)
        for k in range(5):
            t = k * math.tau / 5
            p.tube(STEEL, (c[0] + 0.07 * math.cos(t), c[1] + h * 0.4, c[2] + 0.07 * math.sin(t)),
                   (c[0] + 0.07 * math.cos(t), c[1] + h * 0.75, c[2] + 0.07 * math.sin(t)), 0.012, sides=5, caps="b")


@dressing("tire_stack", "medium", ((-0.36, 0.0, -0.35), (0.36, 0.8, 0.35)), surface="wood", pen=20.0)
def tire_stack(a):
    """Four tyres stacked a little askew, the top one still on its wheel."""
    for i, (x, z) in enumerate(((0, 0), (0.028, -0.012), (-0.026, 0.012), (0.01, 0.004))):
        _tyre(a.body, (x, 0.1 + i * 0.2, z), rim=i == 3)
    a.col((0, 0.4, 0), (0.66, 0.8, 0.66))


@dressing("engine_hoist", "large", ((-0.55, 0.0, -0.77), (0.55, 2.02, 0.96)), pen=22.0)
def engine_hoist(a):
    """Folding shop crane: splayed legs on casters, upright mast, raked boom with hydraulic
    ram, chain and hook."""
    p = a.body
    for s in (-1, 1):
        C.strut(p, RED, (s * 0.2, 0.13, -0.55), (s * 0.5, 0.13, 0.9), 0.08, 0.07)
        C.caster(p, RUBBER, STEEL, s * 0.5, 0.88, 0.045)
        C.caster(p, RUBBER, STEEL, s * 0.23, -0.7, 0.045)
        C.strut(p, RED, (s * 0.2, 0.13, -0.52), (s * 0.23, 0.12, -0.7), 0.08, 0.06)
        C.strut(p, RED, (s * 0.22, 0.15, -0.45), (0, 0.72, -0.5), 0.045, 0.045)
    p.box(RED, (0, 0.13, -0.52), (0.46, 0.08, 0.1), 0.01)
    p.box(RED, (0, 0.87, -0.52), (0.11, 1.45, 0.09), 0.012)
    C.strut(p, RED, (0, 1.55, -0.66), (0, 1.97, 0.55), 0.09, 0.085)
    C.strut(p, GALV, (0, 1.925, 0.4), (0, 2.0, 0.93), 0.065, 0.06)
    p.box(STEEL, (0, 1.58, -0.52), (0.13, 0.12, 0.12), 0.012)
    p.tube(RED, (0, 0.62, -0.42), (0, 1.22, -0.17), 0.055, sides=10, ch=0.008)
    p.tube(CHROME, (0, 1.2, -0.18), (0, 1.74, 0.045), 0.03, sides=8)
    p.box(STEEL, (0, 0.61, -0.45), (0.09, 0.07, 0.1), 0.008)
    p.box(STEEL, (0, 1.74, 0.05), (0.075, 0.07, 0.07), 0.008)
    p.tube(STEEL, (0.05, 0.66, -0.42), (0.25, 0.95, -0.3), 0.012, sides=6)   # pump handle
    p.tube(RUBBER, (0.21, 0.892, -0.324), (0.27, 0.979, -0.288), 0.02, sides=8)
    for k in range(7):                                                          # chain
        _ring_path(p, STEEL, (0, 1.935 - k * 0.058, 0.91), 0.026, 0.0065, sides=6, axis="x" if k % 2 else "z")
    p.box(STEEL, (0, 1.52, 0.91), (0.05, 0.07, 0.035), 0.008)
    p.path(STEEL, [(0, 1.5, 0.91), (0, 1.43, 0.91), (0.05, 1.39, 0.91), (0.07, 1.45, 0.91)], 0.014, sides=6)
    a.col((0, 0.9, -0.52), (0.14, 1.6, 0.12))
    for s in (-1, 1):
        a.col((s * 0.35, 0.09, 0.15), (0.34, 0.18, 1.5))
    a.col((0, 1.85, 0.15), (0.12, 0.35, 1.55))


@dressing("oil_drain_pan", "small", ((-0.225, 0.0, -0.225), (0.225, 0.092, 0.31)), surface="wood")
def oil_drain_pan(a):
    """Round catch pan with a pouring spout and carry grips, old oil pooled in it."""
    p = a.body
    C.lathe(p, PL_BLACK, (0, 0, 0), [(0, 0), (0.19, 0), (0.218, 0.088), (0.226, 0.092), (0.196, 0.092), (0.172, 0.018), (0, 0.018)], sides=14)
    C.lathe(p, BLUED, (0, 0, 0), [(0.1795, 0.04), (0, 0.04)], sides=14)
    p.extrude(PL_BLACK, [(0.2, 0.06), (0.31, 0.08), (0.31, 0.088), (0.2, 0.088)], 0.05, axis="x")
    for s in (-1, 1):
        p.box(PL_BLACK, (s * 0.215, 0.08, 0), (0.02, 0.02, 0.1), 0.004)


@dressing("air_hose_reel", "medium", ((-0.23, 0.0, -0.23), (0.23, 0.55, 0.28)), pen=14.0)
def air_hose_reel(a):
    """Portable reel in a tube frame: spoked drum wound with yellow hose, crank and a tail."""
    p = a.body
    for x in (-0.17, 0.17):
        p.path(BLACK, [(x, 0.015, 0.2), (x, 0.015, -0.2)], 0.015, sides=6)
        for z in (-0.17, 0.17):
            C.strut(p, BLACK, (x, 0.015, z), (x, 0.26, 0), 0.022, 0.022)
        _ring_path(p, BLACK, (x * 0.82, 0.26, 0), 0.185, 0.01, sides=12, axis="x")
        for k in range(3):
            t = k * math.pi / 3
            p.path(BLACK, [(x * 0.82, 0.26 + 0.185 * math.sin(t), 0.185 * math.cos(t)), (x * 0.82, 0.26 - 0.185 * math.sin(t), -0.185 * math.cos(t))], 0.009, sides=5)
    p.tube(BLACK, (-0.2, 0.26, 0), (0.2, 0.26, 0), 0.03, sides=8)
    p.tube(PL_YELLOW, (-0.125, 0.26, 0), (0.125, 0.26, 0), 0.1, sides=12)
    for i in range(6):
        _ring_path(p, PL_YELLOW, (-0.105 + i * 0.042, 0.26, 0), 0.114 + 0.012 * (i % 2), 0.02, sides=12, axis="x")
    p.path(PL_YELLOW, [(0.06, 0.26, 0.125), (0.08, 0.1, 0.18), (0.05, 0.016, 0.23), (-0.1, 0.016, 0.25)], 0.016, sides=6)
    p.tube(GALV, (-0.1, 0.016, 0.25), (-0.17, 0.016, 0.27), 0.012, sides=6)
    p.path(GALV, [(0.19, 0.26, 0), (0.215, 0.26, 0), (0.215, 0.36, 0)], 0.012, sides=6)
    p.tube(BLACK, (0.2, 0.36, 0), (0.23, 0.36, 0), 0.018, sides=8)
    p.path(BLACK, [(-0.17, 0.26, 0), (-0.17, 0.535, 0), (0.17, 0.535, 0), (0.17, 0.26, 0)], 0.015, sides=6)
    a.col((0, 0.25, 0), (0.42, 0.5, 0.4))


def _lagging(p, c, yaw, length, tilt=0):
    """A foil-jacketed pipe insulation offcut: a hollow foam tube lying along x."""
    h = length / 2
    with p.at(c, (0, yaw, tilt)):
        C.lathe(p, FOAM, (0, 0, 0), [(0.045, -h), (0.082, -h), (0.082, h), (0.045, h), (0.045, -h)], sides=10, axis="x",
                mats=lambda i: STAIN if i == 1 else FOAM)
        for x in (-h * 0.55, h * 0.55):
            C.lathe(p, STAIN, (x, 0, 0), [(0.0845, -0.014), (0.0845, 0.014)], sides=10, axis="x")


@dressing("pipe_insulation_offcuts", "medium", ((-0.437, 0.0, -0.249), (0.415, 0.297, 0.371)), surface="wood", pen=2.0)
def pipe_insulation_offcuts(a):
    """A loose pile of lagging offcuts, one split half-shell among them."""
    p = a.body
    _lagging(p, (-0.07, 0.08, -0.13), 6, 0.72)
    _lagging(p, (0.05, 0.08, 0.06), -9, 0.6)
    _lagging(p, (-0.04, 0.215, -0.03), 24, 0.46)
    _lagging(p, (0.25, 0.08, 0.255), 14, 0.3)
    with p.at((-0.25, 0.0, 0.24), (0, -20, 0)):     # split half shell, hollow side up
        prof = [(0.082, 180 + k * 36) for k in range(6)] + [(0.048, 360 - k * 36) for k in range(6)]
        p.extrude(FOAM, [(r * math.cos(math.radians(d)), 0.082 + r * math.sin(math.radians(d))) for r, d in prof], 0.3, axis="x")
    a.col((0, 0.1, -0.02), (0.78, 0.2, 0.5))


@dressing("filter_cartridge_rack", "medium", ((-0.48, 0.0, -0.22), (0.48, 1.36, 0.22)), pen=10.0)
def filter_cartridge_rack(a):
    """Open galvanised rack of pleated replacement cartridges, one slot empty."""
    p = a.body
    for x in (-0.465, 0.465):
        for z in (-0.205, 0.205):
            p.box(GALV, (x, 0.68, z), (0.03, 1.36, 0.03))
        for y in (0.1, 0.72, 1.34):
            p.box(GALV, (x, y, 0), (0.026, 0.026, 0.4))
    for y in (0.1, 0.72):
        for z in (-0.205, 0.205):
            p.box(GALV, (0, y, z), (0.91, 0.04, 0.026))
        p.box(GALV, (0, y + 0.012, 0), (0.91, 0.012, 0.4))
    p.box(GALV, (0, 1.34, -0.205), (0.91, 0.026, 0.026))
    star = [((0.125 if k % 2 else 0.108) * math.cos(k * math.tau / 20), (0.125 if k % 2 else 0.108) * math.sin(k * math.tau / 20)) for k in range(20)]
    for y, xs in ((0.118, (-0.3, 0.0, 0.3)), (0.738, (-0.3, 0.02))):
        for x in xs:
            C.prism(p, PLEAT, [(x + u, v) for u, v in star], y + 0.03, y + 0.46)
            for y0 in (y, y + 0.455):
                p.tube(PL_BLUE, (x, y0, 0), (x, y0 + 0.035, 0), 0.133, sides=10)
    a.col((0, 0.68, 0), (0.96, 1.36, 0.44))


@dressing("belt_pulley_assembly", "medium", ((-0.43, 0.0, -0.16), (0.43, 0.426, 0.14)), pen=20.0)
def belt_pulley_assembly(a):
    """Motor and driven shaft on a slide base, joined by a V belt over two spoked pulleys."""
    p = a.body
    p.box(STEEL, (0, 0.025, -0.01), (0.86, 0.05, 0.3), 0.008)
    big, small = (0.2, 0.25), (-0.24, 0.17)
    for (cx, cy), r in ((big, 0.17), (small, 0.08)):
        C.lathe(p, STEEL, (cx, cy, 0.1), [(r * 0.82, -0.025), (r, -0.025), (r * 0.88, 0), (r, 0.025), (r * 0.82, 0.025), (r * 0.82, -0.025)], sides=14, axis="z")
        p.tube(STEEL, (cx, cy, 0.065), (cx, cy, 0.14), r * 0.24, sides=8)
        for k in range(4 if r > 0.1 else 2):
            t = math.radians(20 + k * 90)
            C.strut(p, STEEL, (cx - r * 0.84 * math.cos(t) * (r < 0.1), cy - r * 0.84 * math.sin(t) * (r < 0.1), 0.1),
                    (cx + r * 0.84 * math.cos(t), cy + r * 0.84 * math.sin(t), 0.1), 0.02, 0.022, side=(0, 0, 1))
    # belt: along the tangents and round the far side of each pulley
    d = math.atan2(big[1] - small[1], big[0] - small[0])
    spread = math.asin((0.17 - 0.08) / math.dist(big, small))
    loop = []
    for (cx, cy), r, a0, a1 in ((big, 0.172, d - math.pi / 2 - spread, d + math.pi / 2 + spread),
                                (small, 0.082, d + math.pi / 2 + spread, d + math.pi * 1.5 - spread)):
        for k in range(7):
            t = a0 + (a1 - a0) * k / 6
            loop.append((cx + r * math.cos(t), cy + r * math.sin(t)))
    for (x0, y0), (x1, y1) in zip(loop, loop[1:] + loop[:1]):
        C.strut(p, RUBBER, (x0, y0, 0.1), (x1, y1, 0.1), 0.03, 0.016, side=(0, 0, 1))
    # motor behind the small pulley
    p.tube(GREEN, (-0.24, 0.17, -0.15), (-0.24, 0.17, 0.05), 0.105, sides=12, ch=0.01)
    for k in range(4):
        p.tube(GREEN, (-0.24, 0.17, -0.12 + k * 0.04), (-0.24, 0.17, -0.105 + k * 0.04), 0.118, sides=12)
    p.box(GREEN, (-0.24, 0.07, -0.05), (0.16, 0.06, 0.15), 0.008)
    p.box(GREEN, (-0.24, 0.285, -0.06), (0.09, 0.05, 0.09), 0.008)
    # bearing block for the driven shaft
    p.box(GREEN, (0.2, 0.15, -0.02), (0.09, 0.2, 0.07), 0.008)
    p.tube(GREEN, (0.2, 0.25, -0.07), (0.2, 0.25, 0.03), 0.065, sides=10, ch=0.008)
    p.tube(STEEL, (0.2, 0.25, -0.15), (0.2, 0.25, 0.08), 0.026, sides=8)
    a.col((0, 0.18, -0.02), (0.86, 0.36, 0.28))


@dressing("work_light_tripod", "medium", ((-0.43, 0.0, -0.31), (0.43, 1.76, 0.4)), pen=10.0)
def work_light_tripod(a):
    """Two yellow floodlight heads on a crossbar atop a telescoping tripod, cable trailing."""
    p = a.body
    for deg in (90, 210, 330):
        t = math.radians(deg)
        foot = (0.37 * math.cos(t), 0.018, 0.37 * math.sin(t))
        p.tube(BLACK, foot, (0, 0.62, 0), 0.016, sides=8)
        p.tube(BLACK, (foot[0] * 0.55, 0.3, foot[2] * 0.55), (0, 0.28, 0), 0.01, sides=6)
        p.tube(BLACK, (foot[0], 0.0, foot[2]), (foot[0], 0.035, foot[2]), 0.026, sides=8)
    p.tube(BLACK, (0, 0.25, 0), (0, 1.15, 0), 0.022, sides=10)
    p.tube(BLACK, (0, 1.1, 0), (0, 1.62, 0), 0.016, sides=8)
    p.tube(YELLOW, (0, 1.11, 0), (0, 1.17, 0), 0.032, sides=10, ch=0.006)
    p.box(BLACK, (0, 1.62, 0), (0.55, 0.03, 0.03), 0.004)
    for s in (-1, 1):
        x = s * 0.27
        p.box(BLACK, (x, 1.635, 0), (0.05, 0.045, 0.045))
        with p.at((x, 1.68, 0.01), (10, s * 12, 0)):
            p.box(YELLOW, (0, 0, 0), (0.28, 0.17, 0.085), 0.018)
            p.box(LAMP, (0, 0, 0.044), (0.22, 0.115, 0.008))
            for y in (-0.03, 0.03):
                p.box(BLACK, (0, y, 0.052), (0.25, 0.007, 0.007))
            for k in range(4):
                p.box(YELLOW, (-0.09 + k * 0.06, 0, -0.05), (0.016, 0.13, 0.02))
    p.path(BLACK, [(0, 1.6, -0.02), (0.03, 1.1, -0.05), (0.04, 0.5, -0.09), (0.08, 0.012, -0.22), (0.3, 0.012, -0.28)], 0.009, sides=5)
    a.lamp((0, 1.66, 0.2), "ffd29a", 2.2, 7.0)
    a.col((0, 0.8, 0), (0.12, 1.6, 0.12))
    a.col((0, 1.68, 0), (0.84, 0.18, 0.14))


@dressing("lockout_station", "medium", (0.56, 0.44, 0.072), anchor="wall", surface="wood")
def lockout_station(a):
    """Yellow shadow board: a row of red padlocks, hasps below and a tag pocket."""
    p = a.body
    p.box(PL_YELLOW, (0, 0.22, 0.01), (0.56, 0.44, 0.02), 0.006)
    p.box(PL_RED, (0, 0.395, 0.022), (0.5, 0.055, 0.008))
    for row, y in enumerate((0.31, 0.2)):
        p.box(GALV, (0, y + 0.02, 0.026), (0.48, 0.012, 0.014))
        for i in range(6):
            if (row, i) in ((0, 4), (1, 1), (1, 2)):
                continue                                    # taken
            x = -0.2 + i * 0.08
            p.path(GALV, [(x - 0.012, y - 0.008, 0.043), (x - 0.012, y + 0.022, 0.034), (x + 0.012, y + 0.022, 0.034), (x + 0.012, y - 0.008, 0.043)], 0.0045, sides=5)
            p.box(PL_RED, (x, y - 0.028, 0.042), (0.04, 0.046, 0.024), 0.006)
    for i in range(3):
        x = -0.17 + i * 0.1
        p.box(GALV, (x, 0.11, 0.03), (0.016, 0.03, 0.024))
        _ring_path(p, GALV, (x, 0.07, 0.036), 0.028, 0.006, sides=8, axis="z")
        p.box(PL_RED, (x, 0.032, 0.0395), (0.024, 0.04, 0.012), 0.003)
    p.shell(PL_RED, PL_RED, (0.17, 0.085, 0.044), (0.14, 0.11, 0.056), "+y", 0.008, 0.004)
    for k in range(3):
        p.box(PL_YELLOW, (0.145 + k * 0.026, 0.135, 0.0345 + k * 0.012), (0.075, 0.07, 0.004))


@dressing("spill_pallet", "medium", (1.32, 0.31, 1.32), surface="wood", pen=10.0)
def spill_pallet(a):
    """Bunded four-drum pallet: yellow sump with forklift feet and a black grating deck."""
    p = a.body
    for x in (-0.53, 0.0, 0.53):
        for z in (-0.53, 0.53):
            p.box(PL_YELLOW, (x, 0.05, z), (0.24, 0.1, 0.24), 0.02)
    p.shell(PL_YELLOW, PL_BLACK, (0, 0.2, 0), (1.32, 0.22, 1.32), "+y", 0.06, 0.02, depth=0.17)
    for x in (-0.3, 0.3):
        p.box(PL_BLACK, (x, 0.17, 0), (0.06, 0.21, 1.21))
    for i in range(11):
        p.box(PL_BLACK, (-0.55 + i * 0.11, 0.285, 0), (0.07, 0.025, 1.19))
    for z in (-0.4, 0.0, 0.4):
        p.box(PL_BLACK, (0, 0.27, z), (1.205, 0.014, 0.04))
    a.col((0, 0.15, 0), (1.32, 0.3, 1.32))


@dressing("dock_leveler", "large", ((-1.0, 0.0, -1.2), (1.0, 0.14, 1.55)), pen=40.0)
def dock_leveler(a):
    """Dock leveler deck: raised chequer plate, yellow side kerbs, hinged lip running down to
    the truck bed and two rubber bumpers."""
    p = a.body
    p.box(STEEL, (0, 0.055, -0.04), (1.84, 0.11, 2.32), 0.012)
    for i in range(7):
        for j in range(9):
            p.box(STEEL, (-0.72 + i * 0.24, 0.113, -1.04 + j * 0.24), (0.13, 0.008, 0.03), rot=(0, 45 if (i + j) % 2 else -45, 0))
    for x in (-0.95, 0.95):
        p.box(YELLOW, (x, 0.066, -0.05), (0.1, 0.132, 2.3), 0.012)
    p.tube(GALV, (-0.9, 0.075, 1.135), (0.9, 0.075, 1.135), 0.035, sides=10)
    p.extrude(STEEL, [(1.13, 0.085), (1.55, 0.004), (1.55, 0.022), (1.13, 0.112)], 1.76, axis="x")
    for x in (-0.82, 0.82):
        p.box(RUBBER, (x, 0.07, 1.16), (0.18, 0.14, 0.1), 0.02)
    p.box(YELLOW, (0, 0.115, -1.16), (1.8, 0.012, 0.08))
    a.col((0, 0.056, -0.04), (2.0, 0.112, 2.32))


@dressing("wheel_chocks", "medium", ((-0.33, 0.0, -0.13), (0.33, 0.17, 0.2)), surface="wood", pen=8.0)
def wheel_chocks(a):
    """Two ribbed wedges with grip bars, linked by a slack chain."""
    p = a.body
    for x, yaw in ((-0.22, 7), (0.22, -12)):
        with p.at((x, 0, 0), (0, yaw, 0)):
            p.extrude(PL_YELLOW, [(-0.11, 0.0), (0.12, 0.0), (0.12, 0.018), (0.06, 0.16), (0.02, 0.16), (-0.02, 0.07)], 0.18, axis="x", ch=0.008)
            for s in (-1, 1):
                p.box(PL_YELLOW, (s * 0.07, 0.014, 0), (0.03, 0.028, 0.24), 0.005)
            p.tube(STEEL, (-0.05, 0.075, 0.1), (0.05, 0.075, 0.1), 0.012, sides=6)
            for s in (-1, 1):
                p.box(STEEL, (s * 0.045, 0.075, 0.092), (0.012, 0.016, 0.035))
        a.col((x, 0.08, 0), (0.18, 0.16, 0.23))
    pts = [(-0.21, 0.075, 0.1), (-0.15, 0.012, 0.17), (-0.03, 0.012, 0.19), (0.1, 0.012, 0.15), (0.21, 0.075, 0.1)]
    p.path(STEEL, pts, 0.009, sides=6)


@dressing("cargo_net_bundle", "medium", ((-0.55, 0.0, -0.43), (0.55, 0.34, 0.43)), surface="wood", pen=3.0)
def cargo_net_bundle(a):
    """A freight net dumped in a heap: a crossed lattice of webbing over its own folds, with
    steel hooks poking out of the edges."""
    p = a.body

    def h(x, z):
        r = (x / 0.5) ** 2 + (z / 0.39) ** 2
        fold = 0.06 * math.sin(x * 13 + z * 6) + 0.035 * math.cos(z * 17 - x * 5)
        return max(0.012, (0.27 + fold) * max(0.0, 1.0 - r) + 0.012)
    nx, nz = 10, 8

    def pt(i, j):
        x = -0.5 + i / nx + 0.025 * math.sin(j * 2.1)
        z = -0.39 + j * 0.78 / nz + 0.02 * math.sin(i * 1.7)
        return (x, h(x, z), z)
    for i in range(nx + 1):
        for j in range(nz + 1):
            if i < nx and 0 < j < nz:
                C.strut(p, NET, pt(i, j), pt(i + 1, j), 0.04, 0.012, side=(0, 0, 1))
            if j < nz and 0 < i < nx:
                C.strut(p, NET, pt(i, j), pt(i, j + 1), 0.04, 0.012, side=(1, 0, 0))
    # folded layer underneath
    C.lathe(p, NET, (0.02, 0, 0), [(0, 0), (0.3, 0), (0.26, 0.07), (0.12, 0.13), (0, 0.14)], sides=10)
    for i, j in ((0, 2), (0, 6), (10, 3), (10, 6), (4, 0), (7, 8)):
        x, y, z = pt(i, j)
        inx, inz = (x * 0.85, z * 0.85)
        p.path(GALV, [(inx, h(inx, inz), inz), (x, 0.014, z), (x * 1.08, 0.014, z * 1.08), (x * 1.07 + 0.04, 0.014, z * 1.06)], 0.012, sides=5)
    a.col((0, 0.09, 0), (0.8, 0.18, 0.6))


@dressing("rail_switch_stand", "medium", ((-0.45, 0.0, -0.38), (0.55, 1.62, 0.38)), pen=30.0)
def rail_switch_stand(a):
    """Trackside ground throw on two sleeper ends: cast base with throw rod, spindle with red
    target blades and lamp pot, and the weighted lever."""
    p = a.body
    for z in (-0.28, 0.28):
        p.box(TIMBER, (0.05, 0.06, z), (1.0, 0.12, 0.2), 0.012)
    p.box(STEEL, (0, 0.14, 0), (0.46, 0.04, 0.66), 0.008)
    p.extrude(STEEL, [(-0.18, 0.15), (0.18, 0.15), (0.08, 0.42), (-0.08, 0.42)], 0.24, ch=0.012)
    p.box(STEEL, (0.34, 0.15, 0), (0.42, 0.04, 0.05), 0.006)                  # throw rod
    p.tube(STEEL, (0, 0.4, 0), (0, 1.45, 0), 0.032, sides=10)
    p.tube(STEEL, (0, 0.58, 0), (0, 0.62, 0), 0.05, sides=10)
    target = a.part("Target", (0, 1.25, 0)).swing((0, 1, 0), 90)
    for s in (-1, 1):
        with target.at((0, 1.24, 0)):
            target.extrude(RED, [(s * 0.025, -0.07), (s * 0.3, -0.12), (s * 0.3, 0.12), (s * 0.025, 0.07)], 0.014)
    p.box(RED, (0, 1.52, 0), (0.15, 0.15, 0.15), 0.025)
    p.tube(STEEL, (0, 1.59, 0), (0, 1.62, 0), 0.05, sides=10)
    for s in (-1, 1):
        p.tube(STEEL, (0, 1.52, s * 0.07), (0, 1.52, s * 0.092), 0.045, sides=10)
    p.box(STEEL, (0, 0.34, 0.14), (0.07, 0.09, 0.06), 0.012)
    p.tube(STEEL, (0, 0.34, 0.17), (-0.34, 0.72, 0.17), 0.022, sides=8)
    p.tube(RED, (-0.31, 0.687, 0.17), (-0.41, 0.8, 0.17), 0.036, sides=8, ch=0.006)
    p.tube(STEEL, (-0.19, 0.552, 0.135), (-0.19, 0.552, 0.205), 0.075, sides=12, ch=0.012)
    a.col((0.05, 0.1, 0), (1.0, 0.2, 0.76))
    a.col((0, 0.9, 0), (0.14, 1.45, 0.14))
