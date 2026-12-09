"""
Greenhouse and grounds-keeping dressing (garden batch requirements 1-20). Frame and
registration as in props.py: origin on the floor, front +z; wall props back at z = 0.
The shared shapes here (torus, tub, loft) are also used by props_water.py.
"""
import math

from mathutils import Vector

import components as C
from props import GALV, PL_BLACK, PL_WHITE, PL_YELLOW, RUBBER, STAIN, STEEL, dressing

PINE = "pbr_wood_pine"
DARKWOOD = "pbr_wood_dark@weathered"
PLAIN = "pbr_steel_plain"
BRASS = "pbr_steel_brass"
SOIL = "pbr_soil_brown"
SOIL_DARK = "pbr_soil_dark"
LEAF = "pbr_fabric_green"
SPROUT = "pbr_plastic_green"
TWINE = "pbr_fabric_tan"
STRAP = "pbr_fabric_olive"
SACK = "pbr_fabric_white"
PL_RED = "pbr_plastic_red"
PL_GREEN = "pbr_plastic_green"
PL_GREY = "pbr_plastic_grey"
PL_BEIGE = "pbr_plastic_beige"
P_GREEN = "pbr_metal_painted_green"
P_GREY = "pbr_metal_painted_grey"
P_WHITE = "pbr_metal_painted_white"


# ------------------------------------------------------------ shared shapes

def torus(p, mat, c, R, r, n=14, m=5, axis="y", mats=None, arc=1.0, squash=1.0):
    """A ring of tube radius r about `axis` through c. mats(i) picks the material of the
    i-th of n sectors; arc < 1 leaves it open. squash scales the ring's second plan axis."""
    def pt(i, j):
        t = i * math.tau / n
        u = j * math.tau / m + math.pi / m
        rr = R + r * math.cos(u)
        a, b, h = rr * math.cos(t), rr * math.sin(t) * squash, r * math.sin(u)
        q = {"x": (h, a, b), "y": (a, h, b), "z": (a, b, h)}[axis]
        return Vector((c[0] + q[0], c[1] + q[1], c[2] + q[2]))

    def core(i):
        t = i * math.tau / n
        a, b = R * math.cos(t), R * math.sin(t) * squash
        q = {"x": (0, a, b), "y": (a, 0, b), "z": (a, b, 0)}[axis]
        return Vector((c[0] + q[0], c[1] + q[1], c[2] + q[2]))
    faces = []
    for i in range(int(round(n * arc))):
        key = mats(i) if mats else mat
        mid = (core(i) + core(i + 1)) / 2
        for j in range(m):
            quad = [pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)]
            faces.append((p._toward(quad, sum(quad, Vector()) / 4 - mid), key, 0.0))
    p._emit(faces)


def tub(p, mat, low, high, wall=0.012, inner=None):
    """An open tapered tray: `low` and `high` are (x0, x1, z0, z1, y) of its foot and rim."""
    def loop(r, inset=0.0, dy=0.0):
        x0, x1, z0, z1, y = r
        return [Vector((x0 + inset, y + dy, z0 + inset)), Vector((x1 - inset, y + dy, z0 + inset)),
                Vector((x1 - inset, y + dy, z1 - inset)), Vector((x0 + inset, y + dy, z1 - inset))]
    ob, ot = loop(low), loop(high)
    ib, it = loop(low, wall, wall), loop(high, wall)
    inner = inner or mat
    faces = [(p._toward(ob, Vector((0, -1, 0))), mat, 0.0), (p._toward(ib, Vector((0, 1, 0))), inner, 0.0)]
    for i in range(4):
        j = (i + 1) % 4
        out = (ob[i] + ob[j]) / 2 - Vector(((low[0] + low[1]) / 2, low[4], (low[2] + low[3]) / 2))
        out.y = 0
        faces.append((p._toward([ob[i], ob[j], ot[j], ot[i]], out), mat, 0.0))
        faces.append((p._toward([ib[i], ib[j], it[j], it[i]], -out), inner, 0.0))
        faces.append((p._toward([ot[i], ot[j], it[j], it[i]], Vector((0, 1, 0))), mat, 0.5))
    p._emit(faces)


def loft(p, mat, rings, mats=None, cap=True):
    """Joins rings of equal point count into a skin; mats(k) is the material of band k."""
    faces = []
    for k in range(len(rings) - 1):
        a, b = [Vector(v) for v in rings[k]], [Vector(v) for v in rings[k + 1]]
        mid = (sum(a, Vector()) + sum(b, Vector())) / (len(a) * 2)
        key = mats(k) if mats else mat
        for i in range(len(a)):
            j = (i + 1) % len(a)
            quad = [a[i], a[j], b[j], b[i]]
            faces.append((p._toward(quad, sum(quad, Vector()) / 4 - mid), key, 0.0))
    if cap:
        ends = [sum((Vector(v) for v in r), Vector()) / len(r) for r in (rings[0], rings[-1])]
        faces.append((p._toward([Vector(v) for v in rings[0]], ends[0] - ends[1]), mats(0) if mats else mat, 0.0))
        faces.append((p._toward([Vector(v) for v in rings[-1]], ends[1] - ends[0]),
                      mats(len(rings) - 2) if mats else mat, 0.0))
    p._emit(faces)


def smooth(points, steps=3):
    """A Catmull-Rom run through `points`, for hoses and lines that must not kink."""
    pts = [Vector(v) for v in points]
    out = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(steps):
            t = k / steps
            v = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
            v.y = max(v.y, min(b.y, c.y))
            out.append(v)
    return out + [pts[-1]]


def mound(p, mat, c, rx, rz, h, sides=9):
    """A low heap of loose material with an uneven foot."""
    rings = []
    for scale, y in ((1.0, 0.0), (0.68, h * 0.62), (0.28, h)):
        ring = []
        for k in range(sides):
            t = k * math.tau / sides
            w = scale * (1.0 + 0.16 * math.sin(k * 2.4 + scale * 5))
            ring.append((c[0] + rx * w * math.cos(t), c[1] + y, c[2] + rz * w * math.sin(t)))
        rings.append(ring)
    loft(p, mat, rings)


def leaf(p, mat, base, tip, width):
    """A flat two-sided blade from base to tip."""
    a, b = Vector(base), Vector(tip)
    side = (b - a).cross(Vector((0, 1, 0)))
    side = side.normalized() if side.length > 1e-5 else Vector((1, 0, 0))
    mid = a.lerp(b, 0.5)
    up = side.cross(b - a).normalized()
    if up.y < 0:
        up = -up
    pts = [a, mid + side * width / 2, b, mid - side * width / 2]
    p.quad(mat, pts, up)
    p.quad(mat, [v - up * 0.0012 for v in pts], -up)


# ------------------------------------------------------------ 1-8 potting and hand tools

@dressing("potting_bench", "large", ((-0.72, 0.0, -0.34), (0.72, 1.4, 0.34)), surface="wood", pen=10.0)
def potting_bench(a):
    """Timber potting bench: galvanised soil tray on top, slatted shelf below, back rail with
    an upper shelf holding two pots."""
    p = a.body
    for x in (-0.68, 0.68):
        p.box(PINE, (x, 0.43, 0.27), (0.07, 0.86, 0.07), 0.008)
        p.box(PINE, (x, 0.69, -0.29), (0.07, 1.38, 0.07), 0.008)
        p.box(PINE, (x, 0.2, -0.01), (0.04, 0.07, 0.52))
    for z in (-0.26, 0.285):
        p.box(PINE, (0, 0.82, z), (1.3, 0.09, 0.025), 0.004)
    for k in range(4):
        p.box(PINE, (0, 0.245, -0.22 + k * 0.145), (1.38, 0.022, 0.11), 0.004)
    p.box(PINE, (0, 0.872, 0.0), (1.44, 0.025, 0.64), 0.005)
    tub(p, GALV, (-0.66, 0.2, -0.27, 0.27, 0.884), (-0.7, 0.24, -0.31, 0.31, 1.0))
    p.box(SOIL, (-0.23, 0.915, 0), (0.85, 0.04, 0.5))
    mound(p, SOIL, (-0.42, 0.93, -0.06), 0.2, 0.16, 0.09)
    for y in (1.13, 1.3):
        p.box(PINE, (0, y, -0.315), (1.36, 0.1, 0.022), 0.004)
    p.box(PINE, (0, 1.19, -0.24), (1.36, 0.022, 0.15), 0.004)
    for x in (-0.64, 0.0, 0.64):
        C.strut(p, PINE, (x, 1.1, -0.3), (x, 1.185, -0.19), 0.025, 0.025)
    for x, r in ((0.36, 0.065), (0.52, 0.05)):
        C.lathe(p, PL_BLACK, (x, 1.2, -0.23), [(0, 0), (r * 0.72, 0), (r, r * 1.7), (r * 0.84, r * 1.7), (r * 0.62, 0.012), (0, 0.012)], sides=9)
    a.col((0, 0.5, 0), (1.44, 1.0, 0.65))
    a.col((0, 1.2, -0.27), (1.44, 0.4, 0.12))


@dressing("seedling_tray", "medium", ((-0.27, 0.0, -0.145), (0.27, 0.135, 0.145)), surface="wood")
def seedling_tray(a):
    """Propagation tray of eighteen cells: bare soil, cotyledons and leggy young plants."""
    p = a.body
    p.box(PL_BLACK, (0, 0.006, 0), (0.53, 0.012, 0.28))
    for z in (-0.142, 0.142):
        p.box(PL_BLACK, (0, 0.029, z), (0.54, 0.058, 0.007))
    for x in (-0.2665, 0.2665):
        p.box(PL_BLACK, (x, 0.029, 0), (0.007, 0.058, 0.276))
    p.box(SOIL_DARK, (0, 0.029, 0), (0.522, 0.038, 0.272))
    for i in range(1, 6):
        p.box(PL_BLACK, (-0.263 + i * 0.0877, 0.032, 0), (0.005, 0.05, 0.278))
    for j in (-1, 1):
        p.box(PL_BLACK, (0, 0.0315, j * 0.0465), (0.528, 0.049, 0.005))
    stage = (0, 1, 2, 2, 1, 0, 1, 2, 3, 1, 3, 2, 0, 1, 2, 3, 2, 1)
    for k, s in enumerate(stage):
        x = -0.219 + (k % 6) * 0.0877
        z = -0.093 + (k // 6) * 0.093
        if s == 0:
            continue
        h = (0.0, 0.022, 0.042, 0.068)[s]
        top = (x, 0.047 + h, z)
        C.strut(p, SPROUT, (x, 0.046, z), top, 0.0045, 0.0045)
        for n in range(2 if s < 2 else s + 1):
            t = k * 1.3 + n * math.tau / (2 if s < 2 else s + 1)
            y = top[1] - (0.014 if n > 1 else 0.0)
            reach = 0.022 + 0.007 * s
            leaf(p, SPROUT, (x, y, z), (x + reach * math.cos(t), y + 0.008, z + reach * math.sin(t)), 0.017 + 0.006 * s)


def _pot(p, mat, c, r, h, sides=10):
    C.lathe(p, mat, c, [(0, 0), (r * 0.72, 0), (r * 0.95, h * 0.82), (r * 1.06, h * 0.84), (r * 1.06, h),
                        (r * 0.9, h), (r * 0.68, h * 0.1), (0, h * 0.1)], sides=sides)


@dressing("nursery_pot_stack", "medium", ((-0.3, 0.0, -0.17), (0.32, 0.41, 0.145)), surface="wood")
def nursery_pot_stack(a):
    """Two nested stacks of empty nursery pots and a single one lying on its side."""
    p = a.body
    for i in range(6):
        _pot(p, PL_BLACK, (-0.17, i * 0.045, -0.02 + 0.004 * (i % 2)), 0.125, 0.18)
    for i in range(4):
        _pot(p, PL_BEIGE, (0.09, i * 0.032, 0.05), 0.09, 0.13)
    with p.at((0.2, 0.078, -0.09), (0, 25, -90)):
        _pot(p, PL_BLACK, (0, 0, 0), 0.075, 0.12)


@dressing("garden_hose_reel", "medium", ((-0.34, 0.0, -0.36), (0.34, 0.98, 0.62)), pen=12.0)
def garden_hose_reel(a):
    """Wheeled hose cart: drum wound with green hose between two flanges, push handle, hose
    tail run out across the floor."""
    p = a.body
    for s in (-1, 1):
        x = s * 0.235
        C.strut(p, P_GREY, (x, 0.012, 0.22), (x, 0.4, 0.04), 0.03, 0.03)
        C.strut(p, P_GREY, (x, 0.12, -0.24), (x, 0.4, 0.04), 0.03, 0.03)
        C.strut(p, P_GREY, (x, 0.36, 0.02), (x, 0.95, -0.27), 0.028, 0.028)
        p.box(RUBBER, (x, 0.016, 0.22), (0.045, 0.032, 0.05), 0.006)
        p.tube(RUBBER, (s * 0.27, 0.12, -0.24), (s * 0.335, 0.12, -0.24), 0.12, sides=12, ch=0.012)
        p.tube(P_GREY, (s * 0.25, 0.12, -0.24), (s * 0.34, 0.12, -0.24), 0.035, sides=8)
        p.tube(P_GREY, (s * 0.155, 0.4, 0.04), (s * 0.175, 0.4, 0.04), 0.19, sides=14)
    p.tube(P_GREY, (-0.26, 0.4, 0.04), (0.26, 0.4, 0.04), 0.022, sides=8)
    p.tube(P_GREY, (-0.24, 0.12, -0.24), (0.24, 0.12, -0.24), 0.016, sides=6)
    p.tube(RUBBER, (-0.253, 0.95, -0.27), (0.253, 0.95, -0.27), 0.026, sides=8)
    p.tube(PL_GREEN, (-0.155, 0.4, 0.04), (0.155, 0.4, 0.04), 0.09, sides=12)
    for k in range(7):
        torus(p, PL_GREEN, (-0.132 + k * 0.044, 0.4, 0.04), 0.108 + 0.012 * (k % 2), 0.022, n=12, m=5, axis="x")
    p.path(PL_GREEN, smooth([(0.05, 0.41, 0.16), (0.07, 0.2, 0.24), (0.09, 0.018, 0.33), (-0.05, 0.018, 0.5), (0.1, 0.018, 0.58)]), 0.018, sides=6)
    p.tube(P_GREY, (0.09, 0.018, 0.575), (0.17, 0.02, 0.61), 0.022, 0.016, sides=8)
    a.col((0, 0.3, -0.04), (0.68, 0.6, 0.55))
    a.col((0, 0.78, -0.2), (0.54, 0.4, 0.2))


@dressing("watering_can", "small", ((-0.15, 0.0, -0.09), (0.37, 0.33, 0.09)), surface="metal")
def watering_can(a):
    """Galvanised watering can: oval body, long spout with a rose, top and rear handles."""
    p = a.body
    C.lathe(p, GALV, (0, 0, 0), [(0, 0), (0.088, 0), (0.09, 0.012), (0.084, 0.2), (0.09, 0.212), (0.074, 0.21), (0.076, 0.03), (0, 0.03)], sides=10)
    p.tube(GALV, (0.07, 0.045, 0), (0.31, 0.235, 0), 0.026, 0.014, sides=7)
    p.tube(STEEL, (0.3, 0.227, 0), (0.355, 0.27, 0), 0.016, 0.045, sides=8)
    C.strut(p, GALV, (0.07, 0.17, 0), (0.2, 0.15, 0), 0.016, 0.006, side=(0, 0, 1))
    p.path(STEEL, [(-0.07, 0.2, 0), (-0.045, 0.3, 0), (0.035, 0.32, 0), (0.07, 0.2, 0)], 0.009, sides=6)
    p.path(STEEL, [(-0.08, 0.2, 0), (-0.14, 0.17, 0), (-0.14, 0.07, 0), (-0.084, 0.045, 0)], 0.009, sides=6)


def _sack(p, c, yaw, seed=0, mats=None):
    """A filled sack 0.62 x 0.4 x 0.14 lying flat, ends pinched into sewn seams."""
    rings = []
    for x, w, h in ((-0.31, 0.17, 0.012), (-0.28, 0.185, 0.07), (-0.17, 0.2, 0.135), (-0.07, 0.197, 0.14),
                    (0.09, 0.2, 0.128), (0.18, 0.198, 0.132), (0.285, 0.182, 0.065), (0.31, 0.168, 0.012)):
        mid = 0.07 + (0.004 if seed % 2 else -0.002) * (x > 0)
        rings.append([(x, mid + dy * h, dz * w) for dz, dy in
                      ((-1.0, -0.14), (-0.8, -0.5), (0.0, -0.5), (0.8, -0.5), (1.0, -0.14), (0.8, 0.46), (0.0, 0.5), (-0.8, 0.46))])
    with p.at(c, (0, yaw, 0)):
        loft(p, SACK, rings, mats=mats or (lambda k: LEAF if k == 3 else SACK))


@dressing("fertilizer_sacks", "medium",
          {"": ((-0.32, 0.0, -0.32), (0.34, 0.41, 0.33)), "split": ((-0.33, 0.0, -0.35), (0.47, 0.31, 0.42))},
          surface="wood", pen=20.0, variants=("", "split"))
def fertilizer_sacks(a, variant):
    """Stacked fertiliser sacks with a green product band; "split" has the top sack torn
    open and its granules run out onto the floor."""
    p = a.body
    _sack(p, (0, 0, -0.12), 0)
    _sack(p, (0.02, 0, 0.12), 3, 1)
    if variant == "":
        _sack(p, (-0.03, 0.136, 0.0), 88, 1)
        _sack(p, (0.01, 0.272, 0.0), 6)
        return
    _sack(p, (-0.03, 0.136, 0.0), 62)
    mound(p, SOIL, (0.02, 0.265, 0.02), 0.11, 0.09, 0.04, sides=8)
    for base, tip in (((-0.07, 0.27, -0.02), (-0.13, 0.31, -0.07)), ((0.09, 0.27, 0.06), (0.15, 0.305, 0.11)),
                      ((0.05, 0.27, -0.05), (0.09, 0.32, -0.11))):
        leaf(p, SACK, base, tip, 0.07)
    mound(p, SOIL, (0.24, 0.0, 0.28), 0.22, 0.13, 0.1)
    mound(p, SOIL, (0.13, 0.08, 0.2), 0.08, 0.07, 0.07, sides=7)
    for k, (x, z) in enumerate(((0.45, 0.2), (0.4, 0.39), (0.08, 0.4))):
        p.box(SOIL, (x, 0.008, z), (0.04, 0.016, 0.03), rot=(0, k * 40, 0))


@dressing("trowel_set", "medium", ((-0.17, 0.0, -0.14), (0.17, 0.07, 0.14)))
def trowel_set(a):
    """A deep soil scoop and a pointed hand trowel, both with wooden grips, lying flat."""
    p = a.body
    # scoop: rounded trough, closed at the back
    arc = [(math.cos(math.radians(d)), math.sin(math.radians(d))) for d in (180, 215, 270, 325, 360)]
    back = [(-0.02, 0.05 + 0.048 * s, -0.07 + 0.052 * c) for c, s in arc]
    front = [(0.17, 0.03 + 0.028 * s, -0.07 + 0.034 * c) for c, s in arc]
    for i in range(4):
        quad = [back[i], back[i + 1], front[i + 1], front[i]]
        n = Vector((0, (arc[i][1] + arc[i + 1][1]) / 2, (arc[i][0] + arc[i + 1][0]) / 2))
        p.quad(P_GREEN, quad, -n)
        p.quad(P_GREEN, [Vector(v) + n * 0.0025 for v in quad], n)
    p.quad(P_GREEN, back, (-1, 0, 0))
    p.tube(PINE, (-0.17, 0.046, -0.07), (-0.015, 0.046, -0.07), 0.017, 0.02, sides=8)
    # trowel
    with p.at((0.0, 0, 0.075), (0, -6, 0)):
        outline = [(-0.025, -0.012), (0.0, -0.036), (0.07, -0.036), (0.165, 0.0), (0.07, 0.036), (0.0, 0.036), (-0.025, 0.012)]
        C.prism(p, STEEL, outline, 0.006, 0.01)
        C.strut(p, STEEL, (-0.02, 0.009, 0), (-0.06, 0.028, 0), 0.014, 0.007, side=(0, 0, 1))
        p.tube(PINE, (-0.17, 0.02, 0), (-0.055, 0.029, 0), 0.019, 0.015, sides=8)


@dressing("garden_shears", "small", ((-0.3, 0.0, -0.13), (0.3, 0.036, 0.13)))
def garden_shears(a):
    """Hedge shears lying half open: two long tapered blades on a pivot bolt, red grips."""
    p = a.body
    for s, y in ((-1, 0.011), (1, 0.02)):
        blade = [(-0.01, s * 0.016), (0.08, s * 0.038), (0.295, s * 0.062), (0.285, s * 0.072), (0.04, s * 0.062), (-0.02, s * 0.03)]
        C.prism(p, PLAIN, blade, y - 0.0045, y + 0.0045)
        C.strut(p, PLAIN, (0.0, y, s * 0.024), (-0.11, y, -s * 0.05), 0.02, 0.009, side=(0, 0, 1))
        p.tube(PL_RED, (-0.1, 0.017, -s * 0.044), (-0.29, 0.017, -s * 0.115), 0.015, 0.018, sides=8)
    p.tube(PLAIN, (-0.005, 0.0, 0.0), (-0.005, 0.034, 0.0), 0.014, sides=8)
    p.box(PLAIN, (-0.005, 0.016, 0), (0.03, 0.02, 0.06), 0.004)


# ------------------------------------------------------------ 9-16 research and irrigation

@dressing("specimen_press", "medium", ((-0.23, 0.0, -0.17), (0.23, 0.2, 0.17)), surface="wood")
def specimen_press(a):
    """Plant press: two slatted frames squeezing layers of blotter and card, cinched with two
    buckled straps, a few stems poking out."""
    p = a.body
    for y in (0.0, 0.145):
        for k in range(5):
            p.box(PINE, (-0.2 + k * 0.1, y + 0.007, 0), (0.035, 0.014, 0.32), 0.002)
        for k in range(4):
            p.box(PINE, (0, y + 0.02, -0.135 + k * 0.09), (0.45, 0.012, 0.032), 0.002)
    for k in range(7):
        w = 0.41 - 0.012 * (k % 3)
        p.box(PINE if k % 3 == 1 else SACK, (0.004 * (k % 3 - 1), 0.035 + k * 0.0158, 0.003 * (k % 2)), (w, 0.0156, 0.28 - 0.01 * (k % 2)))
    for x in (-0.11, 0.11):
        for z in (-0.163, 0.163):
            p.box(STRAP, (x, 0.087, z), (0.035, 0.168, 0.006))
        p.box(STRAP, (x, 0.174, 0), (0.035, 0.006, 0.332))
        p.box(STRAP, (x, 0.183, 0.06), (0.05, 0.014, 0.045), 0.003)
        p.box(STRAP, (x + 0.008, 0.18, 0.12), (0.03, 0.006, 0.075), rot=(0, 12, 0))


@dressing("seed_packet_display", "medium", ((-0.26, 0.0, -0.26), (0.26, 1.67, 0.26)), pen=8.0)
def seed_packet_display(a):
    """Visitor-centre spinner rack: weighted foot, centre pole, four faces of seed packets in
    wire pockets, a header card."""
    p = a.body
    C.lathe(p, P_GREEN, (0, 0, 0), [(0, 0), (0.25, 0), (0.25, 0.025), (0.05, 0.06), (0, 0.06)], sides=12)
    p.tube(P_GREEN, (0, 0.05, 0), (0, 1.5, 0), 0.022, sides=8)
    for face in range(4):
        with p.at((0, 0, 0), (0, face * 90, 0)):
            for row in range(4):
                y = 0.55 + row * 0.24
                p.box(P_GREEN, (0, y, 0.17), (0.34, 0.012, 0.045))
                p.box(P_GREEN, (0, y + 0.045, 0.19), (0.34, 0.008, 0.008))
                for s in (-1, 1):
                    p.box(P_GREEN, (s * 0.166, y + 0.022, 0.19), (0.008, 0.05, 0.008))
                C.strut(p, P_GREEN, (0, y, 0.01), (0, y, 0.16), 0.012, 0.01)
                for k in range(3):
                    if (face * 5 + row * 3 + k) % 11 == 4:
                        continue
                    mat = (PL_WHITE, PL_YELLOW)[(face + row * 2 + k) % 3 % 2]
                    p.box(mat, (-0.107 + k * 0.107, y + 0.088, 0.172), (0.09, 0.14, 0.012), rot=(-7, 0, 0))
    p.box(P_GREEN, (0, 1.57, 0), (0.4, 0.17, 0.03), 0.006)
    for z in (-0.019, 0.019):
        p.box(PL_WHITE, (0, 1.57, z), (0.33, 0.1, 0.005))
    a.col((0, 0.03, 0), (0.5, 0.06, 0.5))
    a.col((0, 0.95, 0), (0.4, 1.4, 0.4))


@dressing("label_stake", "small", ((-0.075, 0.0, -0.045), (0.075, 0.31, 0.03)))
def label_stake(a):
    """Botanical bed label: a flat metal stake and a tilted plate with lines of engraving."""
    p = a.body
    p.extrude(STEEL, [(-0.004, 0.0), (0.004, 0.0), (0.012, 0.07), (0.012, 0.25), (-0.012, 0.25), (-0.012, 0.07)], 0.006)
    with p.at((0, 0.26, 0.004), (-30, 0, 0)):
        p.box(STEEL, (0, 0, 0), (0.15, 0.09, 0.008), 0.002)
        p.box(PL_WHITE, (0, 0, 0.0065), (0.136, 0.076, 0.005))
        for y, w in ((0.019, 0.1), (-0.002, 0.075), (-0.022, 0.05)):
            p.box(STEEL, (-0.056 + w / 2, y, 0.0105), (w, 0.008 if y > 0.01 else 0.005, 0.003))


@dressing("tree_stakes", "large", ((-0.45, 0.0, -0.26), (0.45, 2.18, 0.275)), surface="wood", pen=8.0)
def tree_stakes(a):
    """A young tree held between two timber stakes by webbing ties and a rubber collar."""
    p = a.body
    for s in (-1, 1):
        p.tube(PINE, (s * 0.4, 0.0, 0), (s * 0.4, 1.45, 0), 0.04, sides=8, ch=0.008)
        C.strut(p, RUBBER, (s * 0.38, 1.28, 0), (s * 0.035, 1.17, 0), 0.04, 0.008, side=(0, 1, 0))
        torus(p, RUBBER, (s * 0.4, 1.28, 0), 0.045, 0.008, n=8, m=4)
    torus(p, RUBBER, (0, 1.17, 0), 0.034, 0.012, n=8, m=5)
    p.tube(DARKWOOD, (0, 0, 0), (0.012, 0.8, 0.008), 0.045, 0.034, sides=7)
    p.tube(DARKWOOD, (0.012, 0.79, 0.008), (0, 1.55, 0), 0.034, 0.022, sides=7)
    p.tube(DARKWOOD, (0, 1.54, 0), (-0.03, 2.18, 0.02), 0.022, 0.006, sides=6)
    for x, y, z, y0 in ((0.28, 1.95, 0.06, 1.5), (-0.27, 1.85, -0.1, 1.42), (0.1, 2.05, -0.25, 1.6), (-0.06, 1.8, 0.27, 1.35)):
        p.tube(DARKWOOD, (0, y0, 0), (x, y, z), 0.013, 0.005, sides=5)
    mound(p, DARKWOOD, (0, 0, 0), 0.24, 0.24, 0.05)
    a.col((0, 0.75, 0), (0.12, 1.5, 0.12))
    for s in (-1, 1):
        a.col((s * 0.4, 0.725, 0), (0.09, 1.45, 0.09))


@dressing("garden_trellis", "large", ((-0.64, 0.0, -0.04), (0.64, 1.85, 0.04)), surface="wood", pen=6.0)
def garden_trellis(a):
    """Freestanding diamond-lattice panel between two capped posts."""
    p = a.body
    for s in (-1, 1):
        p.box(DARKWOOD, (s * 0.6, 0.9, 0), (0.065, 1.8, 0.065), 0.008)
        p.box(DARKWOOD, (s * 0.6, 1.825, 0), (0.08, 0.05, 0.08), 0.012)
    for y in (0.24, 1.7):
        p.box(DARKWOOD, (0, y, 0), (1.16, 0.06, 0.035), 0.006)
    x0, x1, y0, y1 = -0.57, 0.57, 0.26, 1.68
    step = 0.25
    for d, z in ((1, 0.007), (-1, -0.007)):
        for k in range(-5, 6):
            c = k * step
            # the line  y = d * x + b  clipped to the frame
            b = (y0 + y1) / 2 + c
            xs = sorted(((y0 - b) / d, (y1 - b) / d))
            lo, hi = max(x0, xs[0]), min(x1, xs[1])
            if hi - lo < 0.08:
                continue
            C.strut(p, PINE, (lo, d * lo + b, z), (hi, d * hi + b, z), 0.03, 0.011, side=(-d, 1, 0))
    a.col((0, 0.92, 0), (1.28, 1.85, 0.08))


@dressing("shade_cloth_roll", "medium", ((-0.95, 0.0, 0.0), (0.95, 0.56, 0.32)), anchor="wall", surface="wood")
def shade_cloth_roll(a):
    """Greenhouse shade cloth rolled on a tube across two wall brackets, tied twice, a loose
    end hanging."""
    p = a.body
    for s in (-1, 1):
        x = s * 0.86
        p.box(STEEL, (x, 0.37, 0.012), (0.04, 0.3, 0.024), 0.004)
        p.box(STEEL, (x, 0.28, 0.14), (0.035, 0.025, 0.26), 0.004)
        C.strut(p, STEEL, (x, 0.23, 0.02), (x, 0.28, 0.22), 0.02, 0.012)
        p.box(STEEL, (x, 0.32, 0.262), (0.035, 0.07, 0.016), 0.004)
    p.tube(STEEL, (-0.95, 0.4, 0.15), (0.95, 0.4, 0.15), 0.025, sides=8)
    C.lathe(p, LEAF, (0, 0.4, 0.15), [(0.027, -0.8), (0.13, -0.8), (0.14, -0.76), (0.14, 0.76), (0.13, 0.8), (0.027, 0.8)], sides=12, axis="x")
    for x in (-0.8, 0.8):
        torus(p, LEAF, (x * 1.003, 0.4, 0.15), 0.08, 0.012, n=12, m=4, axis="x")
    for x in (-0.45, 0.5):
        torus(p, TWINE, (x, 0.4, 0.15), 0.142, 0.009, n=12, m=4, axis="x")
    flap = [(-0.7, 0.4, 0.292), (0.7, 0.4, 0.292), (0.66, 0.0, 0.3), (-0.3, 0.09, 0.296)]
    p.quad(LEAF, flap, (0, 0, 1))
    p.quad(LEAF, [(x, y, z - 0.004) for x, y, z in flap], (0, 0, -1))


@dressing("drip_manifold", "medium", ((-0.43, 0.0, -0.09), (0.4, 0.33, 0.45)), surface="wood")
def drip_manifold(a):
    """Irrigation manifold: header pipe on two stakes, inlet filter, four valves with red
    handles and thin feed lines running out over the ground."""
    p = a.body
    for x in (-0.24, 0.31):
        p.box(PL_GREY, (x, 0.09, -0.035), (0.03, 0.18, 0.025))
        torus(p, PL_GREY, (x, 0.18, 0), 0.034, 0.008, n=8, m=4, axis="x")
    p.tube(PL_GREY, (-0.3, 0.18, 0), (0.37, 0.18, 0), 0.03, sides=8)
    p.tube(PL_GREY, (0.36, 0.18, 0), (0.4, 0.18, 0), 0.038, sides=8)
    # inlet: filter bowl and riser from the ground
    p.tube(PL_BLACK, (-0.36, 0.1, 0), (-0.36, 0.24, 0), 0.052, sides=10, ch=0.012)
    p.tube(PL_GREY, (-0.36, 0.23, 0), (-0.36, 0.27, 0), 0.062, sides=10, ch=0.008)
    p.tube(PL_GREY, (-0.37, 0.18, 0), (-0.28, 0.18, 0), 0.026, sides=8)
    p.path(PL_BLACK, [(-0.37, 0.18, -0.01), (-0.41, 0.17, -0.06), (-0.41, 0.0, -0.07)], 0.019, sides=6)
    for k in range(4):
        x = -0.17 + k * 0.137
        p.box(PL_GREY, (x, 0.18, 0.055), (0.055, 0.075, 0.065), 0.012)
        p.tube(PL_GREY, (x, 0.2, 0.055), (x, 0.265, 0.055), 0.016, sides=6)
        p.box(PL_RED, (x, 0.272, 0.055), (0.022, 0.02, 0.085), 0.005, rot=(0, 20 * (k % 2), 0))
        end = x + (-0.09, 0.03, -0.02, 0.07)[k]
        p.path(PL_BLACK, [(x, 0.18, 0.085), (x, 0.12, 0.15), (x, 0.012, 0.2), (end, 0.012, 0.32), (end + 0.02, 0.012, 0.44)], 0.01, sides=5)
    p.tube(PL_BLACK, (-0.36, 0.29, 0), (-0.36, 0.33, 0), 0.02, sides=8)
    p.tube(PL_BLACK, (-0.36, 0.265, 0), (-0.36, 0.3, 0), 0.012, sides=6)


@dressing("sprinkler_head", "small", ((-0.11, 0.0, -0.13), (0.11, 0.2, 0.13)))
def sprinkler_head(a):
    """Impact sprinkler on a sled base: brass head with nozzle and spring arm, hose spigot."""
    p = a.body
    for s in (-1, 1):
        p.box(PL_BLACK, (s * 0.09, 0.012, 0), (0.026, 0.024, 0.24), 0.005)
        C.strut(p, PL_BLACK, (s * 0.09, 0.018, 0), (0, 0.04, 0), 0.024, 0.016, side=(0, 0, 1))
    p.box(PL_BLACK, (0, 0.04, 0), (0.05, 0.034, 0.05), 0.006)
    p.tube(PL_BLACK, (0, 0.04, -0.02), (0, 0.04, -0.13), 0.019, sides=8)
    p.tube(BRASS, (0, 0.05, 0), (0, 0.13, 0), 0.013, sides=8)
    p.tube(BRASS, (0, 0.085, 0), (0, 0.1, 0), 0.024, sides=8)
    p.box(BRASS, (0, 0.145, 0), (0.035, 0.045, 0.04), 0.008)
    p.tube(BRASS, (0, 0.15, 0.015), (0, 0.172, 0.105), 0.012, 0.007, sides=6)
    p.tube(BRASS, (0, 0.145, -0.015), (0, 0.148, -0.06), 0.009, sides=6)
    p.tube(BRASS, (0, 0.165, 0), (0, 0.2, 0), 0.006, sides=6)
    C.strut(p, BRASS, (0, 0.188, 0), (0.055, 0.188, 0.02), 0.012, 0.006, side=(0, 0, 1))
    p.box(BRASS, (0.058, 0.18, 0.03), (0.016, 0.03, 0.03), 0.003)


# ------------------------------------------------------------ 17-20 grounds work

@dressing("wheelbarrow", "medium", ((-0.36, 0.0, -0.77), (0.36, 0.68, 0.72)), pen=14.0)
def wheelbarrow(a):
    """Contractor's barrow: deep tapered tray, single front tyre, two tube legs and long
    handles with rubber grips."""
    p = a.body
    tub(p, P_GREEN, (-0.2, 0.2, -0.2, 0.27, 0.34), (-0.36, 0.36, -0.38, 0.55, 0.65), wall=0.018)
    for s in (-1, 1):
        p.tube(STEEL, (s * 0.075, 0.19, 0.52), (s * 0.19, 0.335, 0.12), 0.02, sides=6)
        p.tube(STEEL, (s * 0.19, 0.335, 0.12), (s * 0.27, 0.5, -0.62), 0.02, sides=6)
        p.tube(RUBBER, (s * 0.262, 0.482, -0.54), (s * 0.292, 0.545, -0.76), 0.026, sides=8)
        p.tube(STEEL, (s * 0.22, 0.4, -0.18), (s * 0.24, 0.012, -0.26), 0.018, sides=6)
        p.tube(STEEL, (s * 0.24, 0.012, -0.26), (s * 0.21, 0.34, 0.03), 0.014, sides=6)
        p.box(STEEL, (s * 0.2, 0.328, 0.02), (0.045, 0.026, 0.4), 0.004)
    p.tube(STEEL, (-0.235, 0.09, -0.245), (0.235, 0.09, -0.245), 0.012, sides=5)
    p.tube(STEEL, (-0.09, 0.19, 0.52), (0.09, 0.19, 0.52), 0.014, sides=6)
    torus(p, RUBBER, (0, 0.19, 0.52), 0.14, 0.05, n=16, m=6, axis="x")
    p.tube(STEEL, (-0.03, 0.19, 0.52), (0.03, 0.19, 0.52), 0.1, sides=12, ch=0.01)
    a.col((0, 0.49, 0.08), (0.72, 0.32, 0.93))
    a.col((0, 0.18, 0.52), (0.12, 0.37, 0.38))
    a.col((0, 0.18, -0.24), (0.52, 0.36, 0.16))


@dressing("pruning_debris", "medium", ((-0.62, 0.0, -0.36), (0.61, 0.19, 0.33)), surface="wood")
def pruning_debris(a):
    """Cut branches half bundled with twine, some still loose, leaves still on them."""
    p = a.body
    stems = (((-0.55, 0.03, -0.06), (0.5, 0.05, 0.02), 0.022), ((-0.48, 0.035, 0.06), (0.56, 0.035, -0.07), 0.018),
             ((-0.6, 0.06, 0.02), (0.42, 0.1, 0.07), 0.016), ((-0.5, 0.095, -0.03), (0.52, 0.08, -0.02), 0.017),
             ((-0.42, 0.13, 0.03), (0.48, 0.12, 0.02), 0.013), ((-0.2, 0.016, 0.28), (0.6, 0.016, 0.2), 0.016),
             ((-0.62, 0.016, -0.26), (0.08, 0.016, -0.34), 0.014))
    for k, (a0, b0, r) in enumerate(stems):
        a0, b0 = Vector(a0), Vector(b0)
        p.tube(DARKWOOD, a0, b0, r, r * 0.55, sides=6)
        for n in range(5):
            f = 0.32 + 0.15 * n
            at = a0.lerp(b0, f)
            t = k * 1.7 + n * 2.4
            tip = at + Vector((0.07, 0.02 + 0.05 * abs(math.sin(t)), 0.09 * math.sin(t)))
            tip.y = min(max(tip.y, 0.012), 0.23)
            tip.z = min(max(tip.z, -0.35), 0.35)
            p.tube(DARKWOOD, at, at.lerp(tip, 0.55), 0.006, 0.004, sides=4)
            knot = at.lerp(tip, 0.45)
            leaf(p, SPROUT, knot, tip, 0.065)
            leaf(p, SPROUT, knot, (knot.x + 0.075, max(knot.y - 0.012, 0.01), knot.z - 0.03 * math.sin(t)), 0.05)
    for x in (-0.22, 0.2):
        torus(p, TWINE, (x, 0.074, 0.005), 0.068, 0.007, n=10, m=4, axis="x")


@dressing("grow_light", "medium", ((-0.43, 0.0, -0.19), (0.43, 0.66, 0.19)), pen=8.0)
def grow_light(a):
    """Portable bench grow light: two footed uprights, height collars and a reflector hood
    with two tubes."""
    p = a.body
    for s in (-1, 1):
        x = s * 0.4
        p.box(STEEL, (x, 0.012, 0), (0.045, 0.024, 0.38), 0.006)
        p.tube(STEEL, (x, 0.02, 0), (x, 0.66, 0), 0.014, sides=8)
        p.box(STEEL, (x, 0.53, 0), (0.05, 0.045, 0.045), 0.008)
        p.tube(STEEL, (x, 0.53, 0.02), (x, 0.53, 0.05), 0.014, sides=6)
        p.box(P_WHITE, (s * 0.374, 0.53, 0), (0.02, 0.07, 0.15), 0.004)
    outline = [(-0.13, 0.5), (-0.07, 0.575), (0.07, 0.575), (0.13, 0.5), (0.118, 0.495), (0.064, 0.555), (-0.064, 0.555), (-0.118, 0.495)]
    p.extrude(P_WHITE, outline, 0.74, axis="x")
    for z in (-0.045, 0.045):
        p.tube("light_warm", (-0.34, 0.535, z), (0.34, 0.535, z), 0.015, sides=8)
        for x in (-0.35, 0.35):
            p.box(P_WHITE, (x, 0.54, z), (0.026, 0.03, 0.04))
    p.path(STEEL, [(0.36, 0.57, -0.02), (0.4, 0.5, -0.04), (0.4, 0.04, -0.03), (0.33, 0.008, -0.16)], 0.006, sides=5)
    a.lamp((0, 0.48, 0), "ffd8ee", 0.5, 2.0)
    a.col((0, 0.54, 0), (0.86, 0.1, 0.27))
    for s in (-1, 1):
        a.col((s * 0.4, 0.33, 0), (0.05, 0.66, 0.38))


@dressing("compost_sifter", "medium", ((-0.41, 0.0, -0.38), (0.41, 0.59, 0.39)), surface="wood", pen=6.0)
def compost_sifter(a):
    """Timber-framed mesh screen propped on two legs over a heap of sifted compost."""
    p = a.body
    lean = 36.0
    c, s = math.cos(math.radians(lean)), math.sin(math.radians(lean))
    foot = Vector((0, 0.047, 0.34))
    up = Vector((0, s, -c))

    def at(x, d):
        v = foot + up * d
        return (x, v.y, v.z)
    for x in (-0.38, 0.38):
        C.strut(p, PINE, at(x, -0.03), at(x, 0.87), 0.06, 0.07)
    for d in (0.0, 0.84):
        C.strut(p, PINE, at(-0.352, d), at(0.352, d), 0.062, 0.058, side=tuple(up))
    for k in range(9):
        x = -0.31 + k * 0.0775
        C.strut(p, GALV, at(x, 0.02), at(x, 0.82), 0.006, 0.005)
    for k in range(1, 11):
        C.strut(p, GALV, at(-0.36, k * 0.0764), at(0.36, k * 0.0764), 0.006, 0.005, side=tuple(up))
    for x in (-0.38, 0.38):
        C.strut(p, PINE, at(x, 0.72), (x, 0.012, -0.34), 0.035, 0.035)
    mound(p, SOIL, (-0.04, 0.0, -0.08), 0.24, 0.2, 0.14)
    a.col((0, 0.27, 0.05), (0.84, 0.54, 0.56))
