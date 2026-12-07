"""
Original representative props, for the requirements where no suitable free asset was found
(see the research-gap rows in the acquisition catalog). Adapted third-party props are built by
adapt.py. Origin on the floor, front towards +z. Registered in MODULES as arch.py does; each
entry also states the size it was designed to, which the build checks.
"""
import math

from mathutils import Vector

import components as C

WHITE = "pbr_metal_painted_white"
GREY = "pbr_metal_painted_grey"
BLUE = "pbr_metal_painted_blue"
RED = "pbr_metal_painted_red@aged"
STAIN = "pbr_stainless_brushed"
STEEL = "pbr_steel_dark"
GALV = "pbr_steel_galvanised"
RUBBER = "pbr_rubber_black"
GLASS = "pbr_glass_clear@aged"
PL_WHITE = "pbr_plastic_white"
PL_BLUE = "pbr_plastic_blue"
PL_YELLOW = "pbr_plastic_yellow"

PL_BLACK = "pbr_plastic_black"

MODULES = {}


def prop(name, cls, bounds, anchor="floor"):
    def deco(fn):
        MODULES[name] = (fn, cls, anchor, bounds)
        return fn
    return deco


def family(name, cls, bounds, variants=("",), anchor="floor"):
    """One generator, several related props: `fn(a, variant)` is registered as `name` for
    the variant "" and as `name_<variant>` for each other. Variants change shape (damage,
    a missing door, an open drawer); colour and wear stay runtime options in KitLib, so
    they never need their own model. `bounds` is a tuple, or a dict per variant."""
    def deco(fn):
        for v in variants:
            key = name if v == "" else "%s_%s" % (name, v)
            b = bounds[v] if isinstance(bounds, dict) else bounds
            MODULES[key] = ((lambda a, _v=v: fn(a, _v)), cls, anchor, b)
        return fn
    return deco


@prop("medical_cabinet", "large", ((-0.45, 0.0, -0.22), (0.45, 1.9, 0.252)))
def medical_cabinet(a):
    """Glazed medical supply cabinet: two glass doors over two solid ones, stocked shelves."""
    w, d = 0.9, 0.44
    for x in (-0.44, 0.44):
        a.solid(WHITE, (x, 0.97, 0), (0.02, 1.86, d), 0.004)
    for y in (0.07, 0.8, 1.89):
        a.solid(WHITE, (0, y, 0), (w, 0.02 if y != 0.07 else 0.06, d), 0.004)
    a.solid(WHITE, (0, 0.98, -0.212), (0.86, 1.82, 0.016))
    a.solid(WHITE, (0, 0.02, -0.01), (0.86, 0.04, 0.4), 0.004)
    for y in (1.16, 1.52):
        a.solid(STAIN, (0, y, -0.015), (0.86, 0.012, 0.37), 0.002)
    for y, items in ((0.81, 5), (1.166, 4), (1.526, 5)):
        for i in range(items):
            x = -0.33 + i * (0.66 / (items - 1))
            tall = 0.1 + 0.05 * ((i * 3 + int(y * 10)) % 3)
            mat = PL_WHITE if (i + int(y * 7)) % 3 else PL_BLUE
            if (i + int(y * 3)) % 2:
                a.body.tube(mat, (x, y + 0.004, -0.05), (x, y + tall, -0.05), 0.042, sides=14, ch=0.008)
            else:
                a.solid(mat, (x, y + 0.004 + tall / 2, -0.07), (0.11, tall, 0.14), 0.008)
    for s, name in ((-1, "DoorL"), (1, "DoorR")):
        hinge = (s * 0.44, 0.0, 0.22)
        upper = a.part(name, hinge).swing((0, 1, 0), 105 * s)
        cx = s * 0.221
        for x in (s * 0.416, s * 0.027):
            upper.box(WHITE, (x, 1.345, 0.232), (0.046, 1.07, 0.022), 0.004)
        for y in (0.834, 1.856):
            upper.box(WHITE, (cx, y, 0.232), (0.344, 0.048, 0.022), 0.004)
        upper.quad(GLASS, [(s * 0.052, 0.855, 0.232), (s * 0.395, 0.855, 0.232), (s * 0.395, 1.835, 0.232), (s * 0.052, 1.835, 0.232)], (0, 0, 1))
        upper.box(STAIN, (s * 0.027, 1.2, 0.248), (0.014, 0.13, 0.012), 0.003)
        lower = a.part(name + "Low", hinge).swing((0, 1, 0), 105 * s)
        lower.box(WHITE, (cx, 0.445, 0.232), (0.434, 0.69, 0.022), 0.006)
        lower.box(STAIN, (s * 0.04, 0.6, 0.248), (0.014, 0.13, 0.012), 0.003)
    a.col((0, 0.95, 0.012), (w, 1.9, 0.47))
    a.surface, a.pen = "metal", 20.0


@prop("filing_cabinet", "medium", ((-0.235, 0.0, -0.31), (0.235, 1.32, 0.336)))
def filing_cabinet(a):
    """Four-drawer steel filing cabinet, same footprint as the existing prop."""
    for x in (-0.226, 0.226):
        a.solid(GREY, (x, 0.66, -0.01), (0.018, 1.32, 0.6), 0.004)
    a.solid(GREY, (0, 1.309, -0.01), (0.452, 0.022, 0.6), 0.004)
    a.solid(GREY, (0, 0.02, -0.01), (0.452, 0.04, 0.6), 0.004)
    a.solid(GREY, (0, 0.66, -0.3), (0.45, 1.28, 0.012))
    for i in range(4):
        y = 0.048 + i * 0.312
        # one drawer is a separate part, so a looted cabinet can show it pulled out
        part = a.part("Drawer3", (0, y, 0.29)).slide((0, 0, 0.38)) if i == 2 else a.body
        part.box(GREY, (0, y + 0.15, 0.3), (0.43, 0.3, 0.022), 0.006)
        part.box(STEEL, (0, y + 0.11, 0.02), (0.4, 0.17, 0.54), 0.004)
        part.box(STAIN, (0, y + 0.226, 0.326), (0.15, 0.022, 0.016), 0.004)
        for x in (-0.062, 0.062):
            part.box(STAIN, (x, y + 0.226, 0.315), (0.018, 0.018, 0.012), 0.002)
        part.box(STAIN, (0, y + 0.17, 0.313), (0.09, 0.04, 0.004), 0.001)
        part.box(STEEL, (0, y + 0.17, 0.318), (0.074, 0.028, 0.002))
    a.body.tube(STAIN, (0.17, 1.27, 0.31), (0.17, 1.27, 0.32), 0.012, sides=14, caps="b")
    a.col((0, 0.66, 0.012), (0.47, 1.32, 0.62))
    a.surface, a.pen = "metal", 18.0


@prop("laboratory_centrifuge", "small", ((-0.18, 0, -0.204), (0.18, 0.267, 0.209)))
def laboratory_centrifuge(a):
    """Benchtop enclosure based on the existing lab bench's centrifuge."""
    a.solid(PL_BLACK, (0, 0.015, 0), (0.326, 0.03, 0.362), 0.008)
    a.solid(PL_WHITE, (0, 0.114, 0), (0.36, 0.181, 0.408), 0.035)
    a.solid(PL_BLACK, (0, 0.12, 0.19), (0.224, 0.066, 0.043), 0.009)
    a.solid(PL_WHITE, (0.054, 0.12, 0.21), (0.041, 0.027, 0.008), 0.004)
    a.solid(PL_BLACK, (0, 0.211, -0.115), (0.09, 0.045, 0.12), 0.006)
    lid = a.part("Lid", (0, 0.222, -0.148)).swing((1, 0, 0), -95)
    lid.tube(PL_BLACK, (0, 0.198, -0.02), (0, 0.228, -0.02), 0.151, sides=12, ch=0.004)
    lid.tube(PL_WHITE, (0, 0.226, -0.02), (0, 0.258, -0.02), 0.145, sides=12, ch=0.012)
    lid.tube(PL_BLACK, (0, 0.255, -0.02), (0, 0.267, -0.02), 0.058, sides=12, ch=0.004)
    a.col((0, 0.128, 0), (0.35, 0.256, 0.398))
    a.surface, a.pen = "plastic", 8.0


@prop("portable_water_pump", "medium", ((-0.29, 0, -0.215), (0.29, 0.48, 0.215)))
def portable_water_pump(a):
    """A compact outdoor transfer pump with a carry cage and a readable intake."""
    olive = "pbr_metal_painted_olive"
    for z in (-0.192, 0.192):
        a.solid(olive, (0, 0.046, z), (0.574, 0.05, 0.037), 0.006)
        for s in (-1, 1):
            a.solid(STEEL, (s * 0.225, 0.015, z), (0.084, 0.03, 0.048), 0.004)
        _pump_frame_side(a.body, olive, z)
    for x in (-0.215, 0.215):
        a.solid(olive, (x, 0.067, 0), (0.05, 0.032, 0.38), 0.005)
        a.body.tube(olive, (x, 0.445, -0.192), (x, 0.445, 0.192), 0.017, sides=8)
    a.solid(STEEL, (-0.111, 0.103, -0.045), (0.245, 0.054, 0.286), 0.011)
    a.solid(STEEL, (-0.11, 0.19, -0.046), (0.236, 0.15, 0.238), 0.016)
    a.solid(olive, (-0.115, 0.316, -0.055), (0.248, 0.128, 0.245), 0.022)
    a.body.tube(STEEL, (-0.17, 0.373, -0.081), (-0.17, 0.407, -0.081), 0.035, sides=10, ch=0.004)
    a.body.tube(STEEL, (-0.112, 0.186, 0.068), (-0.112, 0.186, 0.116), 0.084, sides=12, ch=0.008)
    for y in (0.148, 0.167, 0.186, 0.205, 0.224):
        a.solid(STEEL, (-0.112, y, 0.115), (0.104, 0.006, 0.012))
    a.solid(BLUE, (0.13, 0.116, -0.021), (0.167, 0.083, 0.247), 0.013)
    a.body.tube(BLUE, (0.13, 0.214, -0.116), (0.13, 0.214, 0.111), 0.106, sides=12, ch=0.012)
    a.body.tube(BLUE, (0.15, 0.286, -0.043), (0.15, 0.357, -0.043), 0.047, sides=10)
    _pump_coupling(a.body, (0.13, 0.214, 0.100), (0.13, 0.214, 0.184), 0.049)
    _pump_coupling(a.body, (0.15, 0.346, -0.043), (0.15, 0.417, -0.043), 0.045)
    for z in (-0.192, 0.192):
        a.col((0, 0.041, z), (0.574, 0.082, 0.048))
    a.col((0, 0.233, -0.03), (0.477, 0.302, 0.285))
    a.info["attachments"] = {"inlet": [0.13, 0.214, 0.184], "outlet": [0.15, 0.417, -0.043]}


def _pump_frame_side(part, material, z):
    """One welded hoop with mitred joins and a single ring at each bend."""
    points = [Vector((x, y, z)) for x, y in (
        (-0.267, 0.052), (-0.267, 0.37), (-0.205, 0.451),
        (0.205, 0.451), (0.267, 0.37), (0.267, 0.052)
    )]
    across = Vector((0, 0, 1))
    normals = [across.cross((b - a).normalized()) for a, b in zip(points, points[1:])]
    rings = []
    for i, centre in enumerate(points):
        before = normals[max(i - 1, 0)]
        after = normals[min(i, len(normals) - 1)]
        mitre = (before + after) / (1 + before.dot(after))
        rings.append([centre + 0.021 * (mitre * math.cos(angle) + across * math.sin(angle))
                      for angle in ((j + 0.5) * math.tau / 8 for j in range(8))])
    for i, (a, b) in enumerate(zip(rings, rings[1:])):
        for j in range(8):
            k = (j + 1) % 8
            outward = a[j] + a[k] + b[j] + b[k] - 2 * (points[i] + points[i + 1])
            part.quad(material, [a[j], a[k], b[k], b[j]], outward)


def _pump_coupling(part, base, tip, radius):
    """Short circular recess with a wall and annular metal lip."""
    base, tip = Vector(base), Vector(tip)
    normal = (tip - base).normalized()
    right = Vector((1, 0, 0))
    up = normal.cross(right)
    directions = [right * math.cos(i * math.tau / 12) + up * math.sin(i * math.tau / 12)
                  for i in range(12)]
    throat = radius * 0.68
    for i, u in enumerate(directions):
        v = directions[(i + 1) % len(directions)]
        part.quad(STEEL, [base + u * radius, base + v * radius, tip + v * radius, tip + u * radius], u + v)
        part.quad(STEEL, [tip + u * radius, tip + v * radius, tip + v * throat, tip + u * throat], normal)
        part.quad(STEEL, [tip + u * throat, tip + v * throat, base + v * throat, base + u * throat], -u - v)


@prop("hand_tool_assortment", "small", ((-0.145, 0, -0.12), (0.176, 0.048, 0.134)), "table")
def hand_tool_assortment(a):
    """Grouped bench dressing. Each tool can be separated at its own origin."""
    grip = "pbr_plastic_red"
    tool_steel = "pbr_steel_plain"
    hammer = a.part("Hammer", (-0.105, 0, 0.016))
    with hammer.at((-0.105, 0, 0.016), (0, -12, 0)):
        hammer.box(grip, (0, 0.014, 0.03), (0.031, 0.028, 0.178), 0.007)
        hammer.box(tool_steel, (0, 0.016, -0.069), (0.021, 0.018, 0.083), 0.003)
        hammer.box(tool_steel, (0, 0.024, -0.107), (0.09, 0.048, 0.031), 0.007)
        hammer.tube(tool_steel, (-0.04, 0.024, -0.107), (-0.058, 0.024, -0.107), 0.021, sides=8)
    wrench = a.part("OpenSpanner", (0.015, 0, 0))
    with wrench.at((0.015, 0.01, 0), (90, -15, 0)):
        wrench.extrude(tool_steel, [(-0.012, -0.116), (0.012, -0.116), (0.014, 0.063),
                               (0.028, 0.09), (0.027, 0.125), (0.013, 0.125),
                               (0.011, 0.094), (-0.011, 0.094), (-0.013, 0.125),
                               (-0.027, 0.125), (-0.028, 0.09), (-0.014, 0.063)],
                        0.02, ch=0.002)
    driver = a.part("Screwdriver", (0.124, 0, 0.018))
    with driver.at((0.124, 0, 0.018), (0, 23, 0)):
        driver.tube(grip, (0, 0.017, 0.098), (0, 0.017, -0.009), 0.018, 0.014, sides=8, ch=0.004)
        driver.tube(tool_steel, (0, 0.017, -0.006), (0, 0.009, -0.111), 0.005, sides=6)
    a.info["attachments"] = {"placement": [0, 0, 0]}


@prop("medical_cart", "medium", ((-0.43, 0.0, -0.28), (0.455, 1.075, 0.28)))
def medical_cart(a):
    """Resuscitation cart: drawers, top tray with a rail, push handle, braked castors."""
    for x in (-0.32, 0.32):
        for z in (-0.2, 0.2):
            a.body.tube(RUBBER, (x - 0.022, 0.065, z), (x + 0.022, 0.065, z), 0.065, sides=10)
            a.body.tube(STAIN, (x - 0.032, 0.065, z), (x + 0.032, 0.065, z), 0.018, sides=8)
            for s in (-1, 1):
                a.solid(STAIN, (x + s * 0.029, 0.11, z), (0.008, 0.1, 0.036), 0.002)
            a.solid(STAIN, (x, 0.166, z), (0.07, 0.016, 0.06), 0.003)
    a.solid(STAIN, (0, 0.19, 0), (0.76, 0.034, 0.52), 0.008)
    a.solid(RED, (0, 0.55, -0.01), (0.72, 0.69, 0.47), 0.012)
    y = 0.225
    for i, tall in enumerate((0.23, 0.17, 0.13, 0.11)):
        a.solid(RED, (0, y + tall / 2, 0.236), (0.68, tall - 0.012, 0.022), 0.006)
        a.solid(STAIN, (0, y + tall - 0.038, 0.262), (0.4, 0.018, 0.014), 0.004)
        for x in (-0.19, 0.19):
            a.solid(STAIN, (x, y + tall - 0.038, 0.25), (0.018, 0.016, 0.014), 0.002)
        y += tall
    a.solid(STAIN, (0, 0.911, 0), (0.76, 0.026, 0.52), 0.006)
    for x in (-0.373, 0.373):
        a.solid(STAIN, (x, 0.945, 0), (0.014, 0.044, 0.52), 0.003)
    a.solid(STAIN, (0, 0.945, -0.253), (0.735, 0.044, 0.014), 0.003)
    a.body.path(STAIN, [(0.352, 0.84, -0.17), (0.44, 0.84, -0.17), (0.44, 0.84, 0.17), (0.352, 0.84, 0.17)], 0.015, sides=8)
    a.body.tube(STAIN, (-0.34, 0.92, -0.23), (-0.34, 1.06, -0.23), 0.012, sides=8)
    a.body.tube(STAIN, (-0.41, 1.06, -0.23), (-0.27, 1.06, -0.23), 0.012, sides=8)
    a.solid(RUBBER, (0.06, 0.936, 0.02), (0.42, 0.025, 0.3), 0.006)
    a.body.tube(RUBBER, (-0.392, 0.19, 0.23), (-0.392, 0.19, -0.23), 0.016, sides=8)
    a.col((0, 0.5, 0), (0.78, 0.98, 0.54))
    a.surface, a.pen = "metal", 14.0


@prop("industrial_workbench", "large", ((-0.9, 0.0, -0.39), (0.9, 1.9, 0.39)))
def workbench(a):
    """Heavy workbench: tube frame, steel top, lower shelf, tool panel, vice and lamp rail."""
    for x in (-0.86, 0.86):
        for z in (-0.34, 0.34):
            a.solid(BLUE, (x, 0.437, z), (0.06, 0.846, 0.06), 0.008)
            a.solid(STEEL, (x, 0.006, z), (0.09, 0.012, 0.09), 0.003)
        a.solid(BLUE, (x, 0.22, 0), (0.04, 0.05, 0.64), 0.006)
    for z in (-0.34, 0.34):
        a.solid(BLUE, (0, 0.82, z), (1.68, 0.07, 0.035), 0.006)
    a.solid(BLUE, (0, 0.22, -0.34), (1.68, 0.05, 0.04), 0.006)
    a.solid(GALV, (0, 0.254, 0), (1.68, 0.018, 0.62), 0.004)
    a.solid(STEEL, (0, 0.885, 0), (1.8, 0.05, 0.78), 0.008)
    a.solid(BLUE, (-0.5, 0.74, 0.1), (0.5, 0.17, 0.5), 0.008)
    a.solid(GALV, (-0.5, 0.78, 0.362), (0.22, 0.018, 0.02), 0.004)
    for x in (-0.86, 0.86):
        a.solid(BLUE, (x, 1.39, -0.34), (0.05, 1.0, 0.05), 0.006)
    a.solid(GREY, (0, 1.4, -0.345), (1.67, 0.76, 0.018), 0.003)
    a.solid(BLUE, (0, 1.875, -0.3), (1.77, 0.05, 0.12), 0.008)
    a.solid(PL_YELLOW, (0.32, 1.05, -0.317), (0.7, 0.07, 0.042), 0.008)
    for i in range(5):
        a.solid(STEEL, (0.06 + i * 0.13, 1.05, -0.295), (0.05, 0.045, 0.006), 0.001)
    # tools hung on the panel
    for i, h in enumerate((0.3, 0.26, 0.22, 0.18)):
        x = -0.72 + i * 0.1
        a.body.tube(GALV, (x, 1.62 - h, -0.325), (x, 1.62, -0.325), 0.012, sides=12)
        a.solid(GALV, (x, 1.635, -0.325), (0.055, 0.035, 0.022), 0.006)
    a.body.tube(PL_YELLOW, (-0.2, 1.36, -0.322), (-0.2, 1.52, -0.322), 0.018, sides=12, ch=0.004)
    a.solid(STEEL, (-0.2, 1.56, -0.322), (0.15, 0.075, 0.036), 0.01)
    a.solid(GALV, (0.45, 1.5, -0.303), (0.62, 0.016, 0.07), 0.003)
    for i in range(4):
        a.solid(PL_YELLOW if i % 2 else GREY, (0.22 + i * 0.155, 1.565, -0.303), (0.12, 0.115, 0.066), 0.012)
    # vice
    a.solid(BLUE, (0.62, 0.935, 0.24), (0.14, 0.05, 0.18), 0.012)
    for z in (0.2, 0.31):
        a.solid(BLUE, (0.62, 1.0, z), (0.15, 0.09, 0.045), 0.014)
        a.solid(STEEL, (0.62, 1.05, z + (0.012 if z < 0.25 else -0.012)), (0.152, 0.02, 0.03), 0.003)
    a.body.tube(GALV, (0.62, 0.975, 0.18), (0.62, 0.975, 0.385), 0.015, sides=12)
    a.body.tube(GALV, (0.55, 0.975, 0.378), (0.69, 0.975, 0.378), 0.008, sides=10)
    a.col((0, 0.455, 0), (1.8, 0.91, 0.78))
    a.col((0, 1.4, -0.34), (1.76, 0.98, 0.06))
    a.surface, a.pen = "metal", 22.0


# ------------------------------------------------------------ families from shared components
# Built from components.py, so the locker and the hood's base share carcass, doors and
# handles. Each has a damaged variant for abandoned areas: a door hanging off, glass gone.

@family("steel_locker", "medium", ((-0.45, 0.0, -0.25), (0.45, 1.95, 0.29)), variants=("", "damaged"))
def steel_locker(a, variant):
    """Two-door staff locker: louvred doors, a hat shelf and a hanging rail inside."""
    w, h, d = 0.9, 1.95, 0.5
    C.carcass(a, GREY, w, h - 0.08, d, y0=0.08)
    C.plinth(a.body, STEEL, w, d)
    C.shelf(a.body, STEEL, w - 0.04, d - 0.04, 1.6)
    a.body.box(STAIN, (0, 1.5, 0.0), (w - 0.04, 0.016, 0.016), 0.003)
    a.body.box(GREY, (0, 0.98, 0.0), (0.016, h - 0.2, d - 0.03))
    states = {"": ("shut", "shut"), "damaged": ("ajar", "hanging")}[variant]
    for i, (side, hinge_x) in enumerate(((-1, -w / 2 + 0.004), (1, w / 2 - 0.004))):
        part = C.door(a, "Door%s" % "LR"[i], GREY, hinge_x, side, w / 2 - 0.008, h - 0.1, 0.09, d / 2, pull=STAIN, state=states[i])
        if part is None:
            continue
        cx = hinge_x - side * (w / 4)
        drop = (-0.09 + 0.004) if states[i] == "hanging" else 0.0
        pose = None if states[i] == "shut" else ((hinge_x, drop, d / 2), (0, -side * (38 if states[i] == "ajar" else 70), 0))
        def louvres(part=part, cx=cx):
            for k in range(5):
                part.box(STEEL, (cx, 1.62 + k * 0.045, d / 2 + 0.024), (0.24, 0.016, 0.006), 0.002)
                part.box(STEEL, (cx, 0.22 + k * 0.045, d / 2 + 0.024), (0.24, 0.016, 0.006), 0.002)
        if pose is None:
            louvres()
        else:
            with part.at(pose[0], pose[1]):
                with part.at((-pose[0][0], 0, -pose[0][2])):
                    louvres()
    a.surface, a.pen = "metal", 16.0


@family("lab_fume_hood", "large", ((-0.76, 0.0, -0.425), (0.76, 2.65, 0.475)), variants=("", "damaged"))
def lab_fume_hood(a, variant):
    """Bench-mounted fume cupboard: base cabinet, epoxy worktop, glazed rising sash, extract
    hood with its duct stub. The sash slides up (moving part)."""
    w, d = 1.5, 0.85
    damaged = variant == "damaged"
    # base cabinet from the shared parts
    C.carcass(a, WHITE, w, 0.78, d - 0.1, y0=0.08)
    C.plinth(a.body, STEEL, w, d - 0.1)
    states = ("shut", "hanging") if damaged else ("shut", "shut")
    for i, (side, hinge_x) in enumerate(((-1, -w / 2 + 0.004), (1, w / 2 - 0.004))):
        C.door(a, "Base%s" % "LR"[i], WHITE, hinge_x, side, w / 2 - 0.008, 0.74, 0.1, (d - 0.1) / 2, pull=STAIN, state=states[i])
    # worktop, lipped
    a.body.box(PL_BLACK, (0, 0.875, 0.0), (w + 0.02, 0.03, d), 0.006)
    a.body.box(PL_BLACK, (0, 0.9, -d / 2 + 0.04), (w - 0.14, 0.02, 0.02), 0.003)
    # superstructure: side posts, back, top hood
    for x in (-w / 2 + 0.035, w / 2 - 0.035):
        a.body.box(WHITE, (x, 1.6, 0.0), (0.07, 1.41, d), 0.008)
    a.body.box(WHITE, (0, 1.6, -d / 2 + 0.01), (w - 0.14, 1.41, 0.02))
    for y in (1.12, 1.5, 1.9):
        a.body.box(STEEL, (0, y, -d / 2 + 0.03), (w - 0.2, 0.018, 0.02), 0.002)
    a.body.box(WHITE, (0, 2.4, 0.0), (w, 0.3, d), 0.012)
    a.body.box(STAIN, (0, 2.27, d / 2 + 0.004), (w - 0.02, 0.05, 0.012), 0.003)
    a.body.tube(STEEL, (0, 2.55, -0.1), (0, 2.65, -0.1), 0.15, sides=12)
    # services on the right post
    a.body.box(STAIN, (w / 2 - 0.035, 1.55, d / 2 + 0.01), (0.05, 0.3, 0.02), 0.003)
    for k in range(3):
        a.body.tube(PL_BLACK, (w / 2 - 0.035, 1.45 + k * 0.1, d / 2 + 0.02), (w / 2 - 0.035, 1.45 + k * 0.1, d / 2 + 0.05), 0.014, sides=8)
    # sash: a frame with glass, sliding up into the hood
    sash = a.part("Sash", (0, 1.0, d / 2 - 0.03)).slide((0, 0.55, 0))
    lo, hi = 1.0, 1.85
    for x in (-w / 2 + 0.09, w / 2 - 0.09):
        sash.box(STAIN, (x, (lo + hi) / 2, d / 2 - 0.03), (0.04, hi - lo, 0.03), 0.004)
    for y in (lo + 0.02, hi - 0.02):
        sash.box(STAIN, (0, y, d / 2 - 0.03), (w - 0.22, 0.04, 0.03), 0.004)
    sash.box(STAIN, (0, lo + 0.045, d / 2 - 0.012), (0.5, 0.02, 0.02), 0.003)
    g0, g1 = -w / 2 + 0.11, w / 2 - 0.11
    if not damaged:
        sash.quad(GLASS, [(g0, lo + 0.04, d / 2 - 0.03), (g1, lo + 0.04, d / 2 - 0.03), (g1, hi - 0.04, d / 2 - 0.03), (g0, hi - 0.04, d / 2 - 0.03)], (0, 0, 1))
    else:
        # the pane is out; a jagged strip is left along the bottom rail
        sash.quad(GLASS, [(g0, lo + 0.04, d / 2 - 0.03), (g1, lo + 0.04, d / 2 - 0.03), (g1 - 0.3, lo + 0.13, d / 2 - 0.03), (-0.1, lo + 0.07, d / 2 - 0.03), (g0 + 0.2, lo + 0.16, d / 2 - 0.03)], (0, 0, 1))
    a.col((0, 0.45, -0.05), (w, 0.9, d - 0.1))
    a.col((0, 1.65, -0.05), (w, 1.5, d))
    a.surface, a.pen = "metal", 18.0
