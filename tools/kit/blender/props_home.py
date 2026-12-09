"""
Everyday life, evacuation and survivor dressing (batch requirements 81-100). Frame and
registration as in props.py: origin on the floor (or counter), front +z; wall props have
their back at z = 0.
"""
import math

import components as C
from props import GALV, PL_BLACK, PL_BLUE, PL_WHITE, PL_YELLOW, RUBBER, STAIN, STEEL, dressing

WHITE = "pbr_metal_painted_white"
GREEN = "pbr_metal_painted_green"
CHROME = "pbr_steel_chrome"
BRASS = "pbr_steel_brass"
CLEAR = "pbr_glass_clear"
SMOKED = "pbr_glass_smoked"
PL_RED = "pbr_plastic_red"
PL_GREY = "pbr_plastic_grey"
PL_BEIGE = "pbr_plastic_beige"
F_BLUE = "pbr_fabric_blue"
F_RED = "pbr_fabric_red"
F_GREY = "pbr_fabric_grey"
F_OLIVE = "pbr_fabric_olive"
OAK = "pbr_wood_oak"
PAPER = "pbr_drywall_cream"
LAMP = "light_warm"


def _rod(p, mat, pts, r, sides=6):
    p.path(mat, pts, r, sides=sides)


@dressing("drying_stand", "medium", ((-0.78, 0.0, -0.3), (0.78, 1.03, 0.3)), pen=3.0)
def drying_stand(a):
    """Winged folding airer: crossed legs, flat rails, two raised wings and forgotten washing."""
    p = a.body
    for x in (-0.36, 0.36):
        _rod(p, WHITE, [(x, 0.012, 0.28), (x, 0.92, -0.26)], 0.012)
        _rod(p, WHITE, [(x, 0.012, -0.28), (x, 0.92, 0.26)], 0.012)
    for y, z in ((0.012, 0.28), (0.012, -0.28), (0.92, -0.26), (0.92, 0.26)):
        _rod(p, WHITE, [(-0.37, y, z), (0.37, y, z)], 0.011)
    for z in (-0.17, -0.085, 0.0, 0.085, 0.17):
        _rod(p, WHITE, [(-0.37, 0.92, z), (0.37, 0.92, z)], 0.006, sides=5)
    for x in (-0.37, 0.37):
        _rod(p, WHITE, [(x, 0.92, -0.265), (x, 0.92, 0.265)], 0.009)
    for s in (-1, 1):
        for z in (-0.25, 0.25):
            _rod(p, WHITE, [(s * 0.37, 0.92, z), (s * 0.77, 1.02, z)], 0.009)
        for f in (0.45, 1.0):
            x, y = s * (0.37 + 0.4 * f), 0.92 + 0.1 * f
            _rod(p, WHITE, [(x, y, -0.25), (x, y, 0.25)], 0.007, sides=5)
    # a towel and a shirt over the bars
    for mat, x, z, w, front, back in ((F_BLUE, -0.12, 0.085, 0.3, 0.5, 0.3), (F_RED, 0.2, -0.085, 0.2, 0.3, 0.38)):
        p.box(mat, (x, 0.932, z), (w, 0.012, 0.03), 0.004)
        p.box(mat, (x, 0.93 - front / 2, z + 0.016), (w, front, 0.008))
        p.box(mat, (x, 0.93 - back / 2, z - 0.016), (w, back, 0.008))
    a.col((0, 0.47, 0), (0.76, 0.94, 0.54))


@dressing("laundry_basket", "medium", ((-0.3, 0.0, -0.22), (0.3, 0.495, 0.258)), surface="wood", pen=3.0)
def laundry_basket(a):
    """Tapered slatted basket with a rolled rim and hand grips, clothes heaped over the edge."""
    p = a.body
    p.extrude(PL_WHITE, [(-0.24, 0.0), (0.24, 0.0), (0.243, 0.04), (-0.243, 0.04)], 0.34)
    for s in (-1, 1):
        for i in range(7):
            f = -1 + i / 3.0
            C.strut(p, PL_WHITE, (f * 0.225, 0.02, s * 0.162), (f * 0.265, 0.37, s * 0.192), 0.036, 0.012)
        for i in range(1, 4):
            f = -1 + i / 2.0
            C.strut(p, PL_WHITE, (s * 0.236, 0.02, f * 0.16), (s * 0.276, 0.37, f * 0.19), 0.036, 0.012, side=(0, 0, 1))
        p.box(PL_WHITE, (0, 0.2, s * 0.178), (0.52, 0.028, 0.014))
        p.box(PL_WHITE, (s * 0.258, 0.2, 0), (0.014, 0.028, 0.356))
        p.box(PL_WHITE, (0, 0.375, s * 0.2), (0.57, 0.035, 0.028), 0.008)
        p.box(PL_WHITE, (s * 0.285, 0.375, 0), (0.03, 0.035, 0.428), 0.008)
    p.box(F_BLUE, (0, 0.18, 0), (0.43, 0.3, 0.3), 0.06)
    p.box(F_RED, (-0.1, 0.36, -0.02), (0.27, 0.12, 0.25), 0.045, rot=(0, 22, 8))
    p.box(F_BLUE, (0.11, 0.39, 0.03), (0.25, 0.11, 0.22), 0.045, rot=(6, -30, -10))
    p.box(F_RED, (0.04, 0.44, -0.04), (0.2, 0.08, 0.17), 0.032, rot=(0, 50, 0))
    p.box(F_BLUE, (0.1, 0.4, 0.2), (0.13, 0.035, 0.08), 0.01)           # sleeve over the rim
    p.box(F_BLUE, (0.1, 0.31, 0.23), (0.12, 0.2, 0.016), 0.005)
    a.col((0, 0.2, 0), (0.56, 0.4, 0.42))


@dressing("ironing_board", "medium", ((-0.72, 0.0, -0.2), (0.7, 0.96, 0.2)), pen=4.0)
def ironing_board(a):
    """Board with its pointed nose, padded cover, X legs, iron rest and a left-behind iron."""
    p = a.body
    out = [(-0.5, -0.19), (0.25, -0.19), (0.45, -0.15), (0.62, -0.08), (0.7, 0.0), (0.62, 0.08), (0.45, 0.15), (0.25, 0.19), (-0.5, 0.19)]
    C.prism(p, F_BLUE, out, 0.862, 0.9, ch=0.008)
    C.prism(p, GALV, [(x * 0.95, z * 0.9) for x, z in out], 0.845, 0.868)
    for z, x0, x1 in ((-0.13, -0.45, 0.38), (0.13, 0.38, -0.45)):
        _rod(p, GALV, [(x0, 0.02, z), (x1, 0.85, z)], 0.014, sides=8)
    for x in (-0.45, 0.38):
        _rod(p, GALV, [(x, 0.02, -0.18), (x, 0.02, 0.18)], 0.014, sides=8)
        for z in (-0.18, 0.18):
            p.box(RUBBER, (x, 0.018, z), (0.036, 0.036, 0.04), 0.006)
    p.tube(GALV, (-0.035, 0.435, -0.14), (-0.035, 0.435, 0.14), 0.012, sides=8)
    # iron rest at the square end, iron stood on it
    for z in (-0.09, 0.09):
        _rod(p, GALV, [(-0.49, 0.86, z), (-0.71, 0.86, z)], 0.008)
    for x in (-0.55, -0.63, -0.71):
        _rod(p, GALV, [(x, 0.86, -0.095), (x, 0.86, 0.095)], 0.006, sides=5)
    p.extrude(GALV, [(-0.69, 0.863), (-0.53, 0.863), (-0.54, 0.876), (-0.69, 0.876)], 0.11)
    p.extrude(F_BLUE, [(-0.68, 0.873), (-0.54, 0.873), (-0.58, 0.905), (-0.68, 0.915)], 0.095, ch=0.006)
    _rod(p, F_BLUE, [(-0.665, 0.91, 0), (-0.66, 0.955, 0), (-0.58, 0.948, 0), (-0.575, 0.897, 0)], 0.012, sides=8)
    a.col((0, 0.87, 0), (1.2, 0.07, 0.38))
    a.col((0, 0.43, 0), (0.86, 0.82, 0.3))


@dressing("vacuum_cleaner", "medium", ((-0.17, 0.0, -0.17), (0.17, 1.15, 0.21)), surface="wood")
def vacuum_cleaner(a):
    """Upright cleaner: wide floor head, motor housing, clear dust cup, long handle, hose."""
    p = a.body
    p.extrude(PL_RED, [(-0.04, 0.02), (0.21, 0.012), (0.21, 0.045), (0.09, 0.1), (-0.04, 0.1)], 0.34, axis="x", ch=0.012)
    p.box(PL_BLACK, (0, 0.014, 0.17), (0.3, 0.016, 0.06))
    for x in (-0.145, 0.145):
        p.tube(PL_BLACK, (x - 0.018, 0.055, -0.07), (x + 0.018, 0.055, -0.07), 0.055, sides=10)
    p.box(PL_BLACK, (0, 0.07, -0.05), (0.27, 0.045, 0.06))
    p.box(PL_RED, (0, 0.24, -0.07), (0.23, 0.3, 0.16), 0.05)
    C.lathe(p, SMOKED, (0, 0.38, -0.05), [(0, 0), (0.085, 0), (0.09, 0.25), (0, 0.25)], sides=12)
    p.tube(PL_RED, (0, 0.625, -0.05), (0, 0.69, -0.05), 0.092, 0.065, sides=12)
    p.box(PL_BLACK, (0, 0.5, -0.135), (0.09, 0.4, 0.04), 0.01)
    p.tube(PL_BLACK, (0, 0.65, -0.12), (0, 1.03, -0.13), 0.019, sides=10)
    _rod(p, PL_BLACK, [(0, 1.0, -0.13), (0, 1.07, -0.155), (0, 1.14, -0.12), (0, 1.12, -0.05), (0, 1.04, -0.06), (0, 1.0, -0.13)], 0.018, sides=8)
    _rod(p, PL_BLACK, [(0.1, 0.2, -0.13), (0.15, 0.4, -0.13), (0.14, 0.68, -0.14), (0.05, 0.8, -0.13), (0.0, 0.76, -0.12)], 0.02, sides=8)
    a.col((0, 0.1, 0.02), (0.34, 0.2, 0.36))
    a.col((0, 0.62, -0.08), (0.24, 0.9, 0.18))


@dressing("mop_bucket", "medium", ((-0.55, 0.0, -0.18), (0.35, 1.37, 0.18)), surface="wood")
def mop_bucket(a):
    """Yellow janitor bucket on casters with its lever wringer, mop leaning in the water."""
    p = a.body
    for x in (-0.17, 0.17):
        for z in (-0.12, 0.12):
            C.caster(p, F_GREY, PL_YELLOW, x, z, 0.032, sides=8)
    p.shell(PL_YELLOW, PL_YELLOW, (0, 0.225, 0), (0.46, 0.29, 0.34), "+y", 0.018, 0.03, depth=0.26)
    # wringer saddle over the right half
    for z in (-0.145, 0.145):
        p.box(PL_YELLOW, (0.11, 0.44, z), (0.22, 0.16, 0.026), 0.008)
    for x in (0.02, 0.2):
        p.box(PL_YELLOW, (x, 0.45, 0), (0.022, 0.13, 0.27), 0.006)
    _rod(p, GALV, [(0.16, 0.48, 0.165), (0.2, 0.62, 0.165), (0.235, 0.8, 0.165)], 0.013, sides=8)
    p.tube(PL_YELLOW, (0.228, 0.76, 0.165), (0.243, 0.84, 0.165), 0.02, sides=8, ch=0.005)
    _rod(p, GALV, [(-0.23, 0.35, -0.15), (-0.31, 0.43, -0.15), (-0.31, 0.43, 0.15), (-0.23, 0.35, 0.15)], 0.012, sides=8)
    # mop: head spread on the floor beside the bucket, handle leaning on the rim
    p.tube(GALV, (-0.43, 0.05, 0.036), (0.34, 1.35, 0.036), 0.014, sides=8)
    p.box(F_GREY, (-0.43, 0.045, 0.03), (0.09, 0.05, 0.08), 0.012)
    for k in range(10):
        t = k * math.tau / 10
        x, z = -0.43 + 0.11 * math.cos(t), 0.03 + 0.11 * math.sin(t)
        _rod(p, F_GREY, [(-0.43, 0.045, 0.03), ((x - 0.43) / 2, 0.036, (z + 0.03) / 2), (x, 0.018, z)], 0.018, sides=5)
    a.col((0, 0.26, 0), (0.46, 0.52, 0.34))


@dressing("paper_towel_dispenser", "small", (0.28, 0.43, 0.119), anchor="wall", surface="wood")
def paper_towel_dispenser(a):
    """Wall cabinet with a level window and a lock, a towel hanging from the slot."""
    p = a.body
    p.extrude(PL_WHITE, [(0.0, 0.07), (0.08, 0.07), (0.115, 0.13), (0.115, 0.4), (0.09, 0.43), (0.0, 0.43)], 0.28, axis="x", ch=0.008)
    p.box(SMOKED, (0, 0.26, 0.1155), (0.05, 0.17, 0.006))
    p.box(SMOKED, (0, 0.395, 0.1155), (0.022, 0.016, 0.004))
    p.box(SMOKED, (0, 0.069, 0.055), (0.2, 0.004, 0.025))
    with p.at((0, 0.072, 0.056), (6, 0, 0)):
        p.box(PL_WHITE, (0, -0.034, 0), (0.17, 0.076, 0.002))


@dressing("soap_dispenser", "small", (0.11, 0.255, 0.115), anchor="wall", surface="wood")
def soap_dispenser(a):
    """Wall soap unit: rounded reservoir, sight window and the push bar over the nozzle."""
    p = a.body
    p.box(PL_WHITE, (0, 0.15, 0.04), (0.11, 0.21, 0.08), 0.022)
    p.box(PL_WHITE, (0, 0.055, 0.025), (0.08, 0.04, 0.05), 0.008)
    p.box(SMOKED, (0, 0.18, 0.081), (0.034, 0.07, 0.006))
    p.box(PL_WHITE, (0, 0.085, 0.092), (0.09, 0.07, 0.03), 0.012)
    p.box(PL_WHITE, (0, 0.085, 0.074), (0.04, 0.025, 0.02))
    p.tube(SMOKED, (0, 0.0, 0.055), (0, 0.04, 0.055), 0.009, sides=8)


def _bottle(p, mat, cap, x, y, z, r, h, sides=8):
    C.lathe(p, mat, (x, y, z), [(0, 0), (r, 0), (r, h * 0.72), (r * 0.4, h * 0.86), (r * 0.4, h)], sides=sides)
    p.tube(cap, (x, y + h * 0.98, z), (x, y + h * 1.14, z), r * 0.52, sides=sides)


@dressing("shower_caddy", "small", (0.3, 0.33, 0.18))
def shower_caddy(a):
    """Chrome wire tote with a tall centre handle, holding bottles and a bar of soap."""
    p = a.body
    for y, r in ((0.006, 0.006), (0.09, 0.006)):
        _rod(p, CHROME, [(-0.144, y, -0.084), (0.144, y, -0.084), (0.144, y, 0.084), (-0.144, y, 0.084), (-0.144, y, -0.084)], r, sides=4)
    for x in (-0.144, 0.0, 0.144):
        for z in (-0.084, 0.084):
            p.box(CHROME, (x, 0.048, z), (0.008, 0.09, 0.008))
    for x in (-0.096, -0.048, 0.0, 0.048, 0.096):
        p.box(CHROME, (x, 0.006, 0), (0.006, 0.006, 0.17))
    _rod(p, CHROME, [(0, 0.09, -0.084), (0, 0.3, -0.05), (0, 0.324, 0), (0, 0.3, 0.05), (0, 0.09, 0.084)], 0.006, sides=5)
    _bottle(p, PL_BLUE, PL_BLUE, -0.09, 0.008, -0.035, 0.034, 0.19)
    _bottle(p, PL_BLUE, CHROME, -0.07, 0.008, 0.045, 0.026, 0.15)
    _bottle(p, PL_BLUE, PL_BLUE, 0.085, 0.008, -0.04, 0.028, 0.22)
    p.box(PL_BLUE, (0.08, 0.023, 0.04), (0.08, 0.03, 0.05), 0.012)


@dressing("dish_rack", "small", (0.45, 0.245, 0.34))
def dish_rack(a):
    """Wire drainer with plates stood in its slots, a cup upturned and a cutlery pot."""
    p = a.body
    for z in (-0.165, 0.165):
        p.box(STAIN, (0, 0.016, z), (0.45, 0.01, 0.01))
        p.box(STAIN, (0, 0.1, z), (0.45, 0.01, 0.01))
        for x in (-0.22, 0.22):
            p.box(STAIN, (x, 0.052, z), (0.01, 0.104, 0.01))
    for x in (-0.22, 0.22):
        p.box(STAIN, (x, 0.016, 0), (0.01, 0.01, 0.33))
        p.box(STAIN, (x, 0.1, 0), (0.01, 0.01, 0.33))
    for z in (-0.08, 0.02):
        p.box(STAIN, (0, 0.016, z), (0.43, 0.006, 0.006))
    for i in range(6):
        x = -0.19 + i * 0.048
        p.box(STAIN, (x, 0.05, -0.08), (0.005, 0.07, 0.005))
        if i < 4:
            r = 0.11 if i != 2 else 0.095
            p.tube(PL_WHITE, (x + 0.022, 0.019 + r, -0.03), (x + 0.034, 0.019 + r, -0.03), r, sides=12)
    C.lathe(p, PL_WHITE, (-0.14, 0.019, 0.1), [(0.04, 0), (0.033, 0.085), (0, 0.085)], sides=8)
    p.shell(STAIN, STAIN, (0.165, 0.07, 0.09), (0.08, 0.1, 0.11), "+y", 0.007, 0.004)
    for k, (dx, dz) in enumerate(((-0.015, 0.02), (0.01, -0.015), (0.018, 0.025))):
        p.tube(STAIN, (0.165 + dx * 0.3, 0.05, 0.09 + dz * 0.3), (0.165 + dx, 0.2 + k * 0.012, 0.09 + dz), 0.006, sides=5)


@dressing("coffee_maker", "small", ((-0.11, 0.0, -0.14), (0.11, 0.36, 0.14)), surface="wood")
def coffee_maker(a):
    """Drip machine: rear water tower, overhanging brew head, glass jug on the warming plate."""
    p = a.body
    p.box(PL_BLACK, (0, 0.022, 0), (0.22, 0.044, 0.28), 0.012)
    p.box(PL_BLACK, (0, 0.19, -0.095), (0.2, 0.3, 0.09), 0.018)
    p.box(PL_BLACK, (0, 0.3, 0.015), (0.2, 0.12, 0.2), 0.022)
    p.tube(PL_BLACK, (0, 0.042, 0.035), (0, 0.05, 0.035), 0.075, sides=12)
    C.lathe(p, CLEAR, (0, 0.05, 0.035), [(0, 0), (0.062, 0), (0.074, 0.04), (0.07, 0.09), (0.048, 0.125), (0.052, 0.14)], sides=12)
    p.tube(PL_BLACK, (0, 0.188, 0.035), (0, 0.2, 0.035), 0.055, sides=12)
    p.tube(PL_BLACK, (0, 0.195, 0.035), (0, 0.245, 0.035), 0.05, 0.075, sides=12)
    _rod(p, PL_BLACK, [(0.045, 0.187, 0.06), (0.095, 0.18, 0.1), (0.093, 0.09, 0.1), (0.06, 0.08, 0.07)], 0.011, sides=6)
    p.box(PL_BLACK, (-0.06, 0.03, 0.14), (0.034, 0.016, 0.008))
    a.col((0, 0.18, 0), (0.22, 0.36, 0.28))


@dressing("electric_kettle", "small", ((-0.125, 0.0, -0.085), (0.13, 0.26, 0.085)))
def electric_kettle(a):
    """Cordless jug kettle: tapered steel body, spout, black loop handle and power base."""
    p = a.body
    p.tube(PL_BLACK, (0, 0, 0), (0, 0.025, 0), 0.087, sides=14, ch=0.005)
    C.lathe(p, STAIN, (0, 0, 0), [(0, 0.024), (0.078, 0.024), (0.081, 0.05), (0.062, 0.2), (0.048, 0.222), (0, 0.222)], sides=14)
    p.tube(PL_BLACK, (0, 0.218, 0), (0, 0.238, 0), 0.046, 0.035, sides=12)
    p.tube(PL_BLACK, (0, 0.236, 0), (0, 0.26, 0), 0.015, sides=8, ch=0.004)
    p.extrude(STAIN, [(0.045, 0.17), (0.13, 0.212), (0.12, 0.22), (0.045, 0.216)], 0.04)
    _rod(p, PL_BLACK, [(-0.055, 0.2, 0), (-0.11, 0.21, 0), (-0.115, 0.09, 0), (-0.07, 0.065, 0)], 0.015, sides=8)


@dressing("camp_lantern", "small", (0.17, 0.34, 0.17))
def camp_lantern(a):
    """Camping lantern: broad fuel base, lit globe in a four-post guard, vented hood, bail."""
    p = a.body
    C.lathe(p, GREEN, (0, 0, 0), [(0, 0), (0.08, 0), (0.087, 0.015), (0.08, 0.07), (0.04, 0.085), (0, 0.085)], sides=12)
    C.lathe(p, LAMP, (0, 0, 0), [(0.036, 0.082), (0.052, 0.12), (0.052, 0.165), (0.036, 0.2)], sides=10)
    for x, z in ((0.062, 0), (-0.062, 0), (0, 0.062), (0, -0.062)):
        _rod(p, GREEN, [(x * 0.8, 0.075, z * 0.8), (x, 0.1, z), (x, 0.19, z), (x * 0.8, 0.21, z * 0.8)], 0.004, sides=4)
    C.lathe(p, GREEN, (0, 0, 0), [(0, 0.196), (0.07, 0.2), (0.075, 0.212), (0.035, 0.235), (0.032, 0.256), (0.048, 0.262), (0, 0.275)], sides=12)
    _rod(p, GREEN, [(-0.066, 0.21, 0), (-0.066, 0.29, 0), (-0.035, 0.336, 0), (0.035, 0.336, 0), (0.066, 0.29, 0), (0.066, 0.21, 0)], 0.0045, sides=5)
    a.lamp((0, 0.145, 0), "ffbf73", 1.3, 5.0)


@dressing("folded_camp_chair", "medium", ((-0.26, 0.0, -0.09), (0.26, 0.92, 0.09)), pen=5.0)
def folded_camp_chair(a):
    """Flat-folded camp chair standing on its feet: closed X frames, slung seat and back."""
    p = a.body
    for x in (-0.23, 0.23):
        _rod(p, STEEL, [(x, 0.02, 0.07), (x, 0.9, -0.012)], 0.015, sides=8)
        _rod(p, STEEL, [(x * 0.92, 0.02, -0.07), (x * 0.92, 0.7, 0.012)], 0.015, sides=8)
        for z in (-0.07, 0.07):
            p.box(RUBBER, (x * (1 if z > 0 else 0.92), 0.016, z), (0.044, 0.032, 0.04), 0.006)
        p.tube(STEEL, (x * 1.1, 0.395, 0.0), (x * 0.85, 0.395, 0.0), 0.012, sides=6)
        p.box(RUBBER, (x, 0.76, 0.028), (0.05, 0.22, 0.03), 0.008)            # armrest folded flat
    for y, z in ((0.89, -0.011), (0.09, 0.063), (0.09, -0.058)):
        _rod(p, STEEL, [(-0.23, y, z), (0.23, y, z)], 0.012, sides=6)
    p.box(F_OLIVE, (0, 0.72, 0.012), (0.43, 0.32, 0.02), 0.006)                   # back
    p.box(F_OLIVE, (0, 0.34, 0.035), (0.43, 0.36, 0.02), 0.006)                   # seat folded up
    p.box(F_OLIVE, (0, 0.34, -0.02), (0.38, 0.3, 0.03), 0.012)
    p.box(F_OLIVE, (0, 0.54, 0.022), (0.2, 0.06, 0.012))


@dressing("camp_table", "medium", ((-0.6, 0.0, -0.35), (0.6, 0.7, 0.35)), pen=5.0)
def camp_table(a):
    """Folding aluminium table: slatted top in a frame on two braced X leg pairs."""
    p = a.body
    for i in range(7):
        p.box(GALV, (0, 0.685, -0.288 + i * 0.096), (1.18, 0.03, 0.085), 0.006)
    for x in (-0.585, 0.585):
        p.box(STEEL, (x, 0.68, 0), (0.035, 0.036, 0.7), 0.006)
    for z in (-0.3, 0.3):
        p.box(STEEL, (0, 0.655, z), (1.15, 0.03, 0.025))
    for x in (-0.48, 0.48):
        _rod(p, STEEL, [(x, 0.02, -0.31), (x, 0.665, 0.28)], 0.016, sides=8)
        _rod(p, STEEL, [(x * 0.95, 0.02, 0.31), (x * 0.95, 0.665, -0.28)], 0.016, sides=8)
        for z in (-0.31, 0.31):
            p.box(RUBBER, (x * (1 if z < 0 else 0.95), 0.016, z), (0.042, 0.032, 0.042), 0.006)
    _rod(p, STEEL, [(-0.47, 0.345, 0.0), (0.47, 0.345, 0.0)], 0.012, sides=6)
    a.col((0, 0.675, 0), (1.2, 0.05, 0.7))
    for x in (-0.47, 0.47):
        a.col((x, 0.33, 0), (0.06, 0.66, 0.62))


@dressing("portable_radio", "small", ((-0.15, 0.0, -0.045), (0.15, 0.4, 0.05)), surface="wood")
def portable_radio(a):
    """Battery radio: speaker slats, tuning window and dials, folding handle, raised aerial."""
    p = a.body
    p.box(PL_BLACK, (0, 0.09, 0), (0.3, 0.18, 0.085), 0.016)
    for i in range(6):
        p.box(STAIN, (-0.065, 0.045 + i * 0.02, 0.043), (0.13, 0.008, 0.006))
    p.box(STAIN, (0.075, 0.13, 0.043), (0.11, 0.034, 0.006))
    p.box(PL_BLACK, (0.09, 0.13, 0.047), (0.004, 0.03, 0.003))
    for x in (0.05, 0.11):
        p.tube(STAIN, (x, 0.06, 0.038), (x, 0.06, 0.05), 0.022, sides=10)
    _rod(p, PL_BLACK, [(-0.11, 0.17, 0), (-0.1, 0.215, 0), (0.07, 0.215, 0), (0.08, 0.17, 0)], 0.009, sides=6)
    p.tube(STAIN, (0.125, 0.17, -0.02), (0.125, 0.19, -0.02), 0.009, sides=6)
    p.tube(STAIN, (0.125, 0.185, -0.02), (0.075, 0.3, -0.02), 0.004, sides=5)
    p.tube(STAIN, (0.077, 0.296, -0.02), (0.036, 0.398, -0.02), 0.0025, sides=5)
    a.col((0, 0.09, 0), (0.3, 0.18, 0.09))


@dressing("photo_frame", "small", ((-0.09, 0.0, -0.065), (0.09, 0.225, 0.02)), surface="wood")
def photo_frame(a):
    """Standing desk frame with a family snapshot (two adults and a child) and a back strut."""
    p = a.body
    with p.at((0, 0.004, 0.008), (-10, 0, 0)):
        for x in (-0.08, 0.08):
            p.box(OAK, (x, 0.112, 0), (0.02, 0.224, 0.018), 0.004)
        for y in (0.01, 0.214):
            p.box(OAK, (0, y, 0), (0.142, 0.02, 0.018), 0.004)
        p.box(PAPER, (0, 0.112, -0.004), (0.145, 0.19, 0.004))
        for x, r, h in ((-0.036, 0.017, 0.12), (0.032, 0.016, 0.108), (0.0, 0.011, 0.07)):
            p.extrude(OAK, [(x - r * 1.5, 0.018), (x + r * 1.5, 0.018), (x + r, 0.018 + h * 0.72), (x - r, 0.018 + h * 0.72)], 0.005)
            p.tube(OAK, (x, 0.018 + h * 0.72 + r * 0.8, -0.004), (x, 0.018 + h * 0.72 + r * 0.8, 0.002), r * 0.85, sides=8)
    C.strut(p, OAK, (0, 0.13, -0.029), (0, 0.003, -0.062), 0.04, 0.006)


@dressing("child_backpack", "small", ((-0.15, 0.0, -0.105), (0.15, 0.39, 0.1)), surface="wood")
def child_backpack(a):
    """A small round-topped school bag: bright body, front pocket with a patch, zips, straps."""
    p = a.body

    def arch(w, h, y0=0.0):
        return [(-w, y0 + 0.03), (-w + 0.03, y0), (w - 0.03, y0), (w, y0 + 0.03), (w, h * 0.65),
                (w * 0.8, h * 0.88), (w * 0.4, h), (-w * 0.4, h), (-w * 0.8, h * 0.88), (-w, h * 0.65)]
    p.extrude(F_RED, arch(0.135, 0.34), 0.13, ch=0.03)
    with p.at((0, 0, 0.073)):
        p.extrude(F_BLUE, arch(0.1, 0.2, 0.02), 0.045, ch=0.015)
    p.box(F_RED, (0, 0.11, 0.096), (0.07, 0.07, 0.008), 0.003)
    p.box(F_BLUE, (0, 0.245, 0.066), (0.19, 0.012, 0.008))
    for x in (-0.15 + 0.015, 0.15 - 0.015):
        p.box(F_BLUE, (x, 0.085, 0), (0.03, 0.11, 0.09), 0.012)
    _rod(p, F_BLUE, [(-0.04, 0.33, -0.025), (-0.028, 0.382, -0.025), (0.028, 0.382, -0.025), (0.04, 0.33, -0.025)], 0.008, sides=6)
    for x in (-0.07, 0.07):
        _rod(p, F_BLUE, [(x, 0.3, -0.06), (x * 1.15, 0.27, -0.095), (x * 1.3, 0.13, -0.093), (x * 1.45, 0.045, -0.055)], 0.012, sides=6)


@dressing("pet_carrier", "medium", ((-0.19, 0.0, -0.275), (0.19, 0.38, 0.285)), surface="wood", pen=5.0)
def pet_carrier(a):
    """Two-part plastic carrier: side vents, carry handle, latches and a wire door."""
    p = a.body
    p.shell(PL_GREY, PL_GREY, (0, 0.085, -0.01), (0.35, 0.17, 0.52), "+z", 0.022, 0.028, depth=0.49)
    p.shell(PL_BEIGE, PL_BEIGE, (0, 0.235, -0.01), (0.35, 0.13, 0.52), "+z", 0.022, 0.035, depth=0.49)
    p.box(PL_GREY, (0, 0.17, -0.012), (0.372, 0.024, 0.536), 0.006)
    for s in (-1, 1):
        for k in range(5):
            p.box(PL_GREY, (s * 0.175, 0.23, -0.18 + k * 0.075), (0.008, 0.075, 0.026), 0.002)
        for z in (-0.2, 0.2):
            p.box(PL_GREY, (s * 0.186, 0.17, z), (0.008, 0.05, 0.035), 0.002)
    _rod(p, PL_GREY, [(0, 0.29, -0.11), (0, 0.365, -0.07), (0, 0.365, 0.05), (0, 0.29, 0.09)], 0.016, sides=8)
    door = a.part("Door", (-0.15, 0.04, 0.262)).swing((0, 1, 0), -110)
    for x in (-0.145, 0.145):
        door.box(GALV, (x, 0.16, 0.262), (0.012, 0.25, 0.012))
    for y in (0.04, 0.165, 0.28):
        door.box(GALV, (0, y, 0.262), (0.3, 0.01, 0.01))
    for k in range(5):
        door.box(GALV, (-0.096 + k * 0.048, 0.16, 0.265), (0.008, 0.245, 0.008))
    door.box(PL_GREY, (0.11, 0.165, 0.275), (0.04, 0.03, 0.018), 0.004)
    a.col((0, 0.15, -0.01), (0.37, 0.3, 0.54))


@dressing("luggage_cart", "medium", ((-0.56, 0.0, -0.33), (0.56, 1.78, 0.33)), pen=12.0)
def luggage_cart(a):
    """Birdcage luggage trolley: carpeted deck on four wheels, two brass arches and a rail."""
    p = a.body
    for x in (-0.44, 0.44):
        for z in (-0.25, 0.25):
            C.caster(p, RUBBER, BRASS, x, z, 0.07, sides=10)
    p.box(BRASS, (0, 0.2, 0), (1.08, 0.065, 0.62), 0.02)
    p.box(F_RED, (0, 0.24, 0), (0.96, 0.03, 0.54), 0.01)
    p.box(RUBBER, (0, 0.2, 0), (1.12, 0.03, 0.66), 0.012)
    for x in (-0.47, 0.47):
        p.path(BRASS, [(x, 0.22, -0.26), (x, 1.48, -0.26), (x, 1.66, -0.19), (x, 1.76, 0.0), (x, 1.66, 0.19), (x, 1.48, 0.26), (x, 0.22, 0.26)], 0.02, sides=8)
        for z in (-0.26, 0.26):
            p.tube(BRASS, (x, 0.23, z), (x, 0.28, z), 0.034, sides=8, ch=0.008)
    p.tube(BRASS, (-0.47, 1.6, 0), (0.47, 1.6, 0), 0.016, sides=8)
    p.path(BRASS, [(0, 1.6, 0), (0, 1.64, 0)], 0.012, sides=6)
    for x in (-0.47, 0.47):
        p.tube(BRASS, (x, 1.6, 0), (x, 1.74, 0), 0.012, sides=6)
    a.col((0, 0.13, 0), (1.12, 0.26, 0.66))
    for x in (-0.47, 0.47):
        a.col((x, 1.0, 0), (0.05, 1.5, 0.54))


@dressing("wristband_tray", "small", (0.36, 0.055, 0.25), surface="wood")
def wristband_tray(a):
    """Registration tray in three compartments of rolled and loose wristbands, with a marker."""
    p = a.body
    p.shell(PL_WHITE, PL_WHITE, (0, 0.017, 0), (0.36, 0.034, 0.25), "+y", 0.009, 0.003, depth=0.027)
    for x in (-0.058, 0.058):
        p.box(PL_WHITE, (x, 0.019, 0), (0.007, 0.028, 0.236))

    def roll(x, y, z):
        C.lathe(p, PL_RED, (x, y, z), [(0.02, 0), (0.027, 0), (0.027, 0.018), (0.02, 0.018), (0.02, 0)], sides=8)
    for x, y, z in ((-0.14, 0.007, -0.07), (-0.093, 0.007, -0.04), (-0.13, 0.007, 0.0), (-0.118, 0.025, -0.038)):
        roll(x, y, z)
    for k, yaw in enumerate((4, -7, 11, -3, 8)):
        p.box(PL_RED, (0.002 * k, 0.01 + k * 0.004, -0.005 + 0.006 * k), (0.016, 0.004, 0.19), rot=(0, yaw, 0))
    p.tube(PL_WHITE, (0.1, 0.018, -0.08), (0.14, 0.018, 0.05), 0.011, sides=8)
    p.tube(PL_RED, (0.138, 0.018, 0.0435), (0.15, 0.018, 0.0825), 0.0135, sides=8)
    p.box(PL_RED, (-0.1, 0.038, 0.12), (0.012, 0.004, 0.07), rot=(0, 55, 0))   # one hanging over the lip
