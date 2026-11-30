"""Wave 7: camps and shelters."""
import math

from mathutils import Vector

from kinds_home import flat
from kinds_loot import hollow
from kinds_street import both, jitter, ring
from kinds_vehicles import loft


# ---------------------------------------------------------------- shared pieces (also used by wave 8)

def frame_axis(c, axis):
    """Point maker for discs and rings around c, facing along the axis x, y or z."""
    c = Vector(c)

    def at(a, r, d=0.0):
        u, v = math.cos(a) * r, math.sin(a) * r
        return c + Vector({"x": (d, v, u), "y": (u, d, v), "z": (u, v, d)}[axis])
    return at


def disc(b, mat, c, r, axis="z", n=8, s=1):
    """Flat n-sided face."""
    at = frame_axis(c, axis)
    b.quad(mat, [at(i * math.tau / n, r) for i in range(n)], Vector({"x": (s, 0, 0), "y": (0, s, 0), "z": (0, 0, s)}[axis]))


def roll(b, mat, c, r, w, axis="z", sides=8, ch=0.0, caps="ab"):
    """Short cylinder centred on c."""
    d = Vector({"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[axis]) * w / 2
    b.tube(mat, Vector(c) - d, Vector(c) + d, r, sides=sides, ch=ch, caps=caps)


def hoopy(b, mat, c, r, t, axis="y", n=10, sides=4):
    """Ring of rod."""
    at = frame_axis(c, axis)
    for i in range(n):
        b.tube(mat, at(i * math.tau / n, r), at((i + 1) * math.tau / n, r), t, sides=sides, caps="")


def dome(b, mat, c, r, h, axis="y", n=10, s=1):
    """Faceted cap: three rings ending in a small flat."""
    at = frame_axis(c, axis)
    loft(b, mat, [[at((i + 0.5) * math.tau / n, r * k, s * h * d) for i in range(n)] for k, d in ((1, 0), (0.82, 0.5), (0.4, 0.92))], caps="b")


def gauge(b, x, y, z, r, needle=True):
    roll(b, "steel", (x, y, z), r, r * 0.5, "z", 8, r * 0.1)
    disc(b, "paper", (x, y, z + r * 0.25 + 0.0035), r * 0.76, "z", 8)
    if needle:
        with b.at((x + r * 0.2, y + r * 0.18, z + r * 0.25 + 0.007), (0, 0, 42)):
            flat(b, "medical_red", 0, 0, 0, r * 0.7, r * 0.16)


def flange(b, c, r, t, axis, mat="steel_dark", bolts=6, n=10, bolt="steel"):
    roll(b, mat, c, r, t, axis, n)
    at = frame_axis(c, axis)
    for i in range(bolts):
        roll(b, bolt, at((i + 0.5) * math.tau / bolts, r * 0.8), r * 0.11, t * 1.5, axis, 4)


def handwheel(b, c, r, axis="z", mat="steel_dark", hub="steel", n=8, knob="polymer"):
    hoopy(b, mat, c, r, r * 0.12, axis, n, 4)
    at = frame_axis(c, axis)
    for i in range(3):
        b.tube(mat, c, at((i + 0.25) * math.tau / 3, r), r * 0.09, sides=4, caps="")
    roll(b, hub, c, r * 0.22, r * 0.4, axis, 6)
    if knob:
        p = at(0.6, r)
        roll(b, knob, p + Vector({"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[axis]) * r * 0.25, r * 0.12, r * 0.5, axis, 5)


def tyre(b, c, r, w, axis="x", hub="steel_dark", sides=9):
    roll(b, "rubber", c, r, w, axis, sides, r * 0.16)
    roll(b, hub, c, r * 0.55, w * 1.1, axis, 6)


def lump(b, mat, c, r, seed, n=6):
    """Rough stone or crushed scrap."""
    x, y, z = c
    rows = []
    for j, (h, s) in enumerate(((-1, 0.7), (-0.1, 1.0), (0.7, 0.75), (1.0, 0.3))):
        rows.append([(p[0] + jitter(i + seed, j) * r[0] * 0.14, p[1] + jitter(i + seed * 3, j + 5) * r[1] * 0.12, p[2] + jitter(i + seed * 2, j + 9) * r[2] * 0.14)
                     for i, p in enumerate(ring(y + r[1] * h, x, z, r[0] * s, r[2] * s, n, seed * 0.37))])
    loft(b, mat, rows)


# ---------------------------------------------------------------- fire and beds

def campfire(m):
    b = m.body
    for i in range(8):
        a = math.tau * i / 8
        lump(b, "concrete_dark", (math.cos(a) * 0.44, 0.065, math.sin(a) * 0.44), (0.125 + jitter(i) * 0.015, 0.085 + jitter(i, 2) * 0.02, 0.11), i + 1, 5)
    disc(b, "concrete_dark", (0, 0.012, 0), 0.38, "y", 8)
    for i in range(5):
        a = math.tau * i / 5 + 0.3
        b.tube("bark", (math.cos(a) * 0.34, 0.02, math.sin(a) * 0.34), (math.cos(a + 0.5) * 0.04, 0.27, math.sin(a + 0.5) * 0.04), 0.05, 0.038, 5)
    b.tube("bark", (-0.2, 0.05, 0.12), (0.24, 0.05, 0.02), 0.045, sides=5)
    for i in range(4):      # flames
        a = math.tau * i / 4 + 0.7
        x, z, h = math.cos(a) * 0.08, math.sin(a) * 0.08, (0.32, 0.24, 0.29, 0.21)[i]
        loft(b, "fire", [ring(0.03, x, z, 0.07, 0.07, 5, i), ring(h * 0.45, x * 1.2, z * 1.2, 0.08, 0.08, 5, i + 0.3), ring(h, x * 0.5, z * 0.5, 0.012, 0.012, 5, i + 0.6)], caps="b")


def tarp_shelter(m):
    b = m.body
    for s in (-1, 1):
        b.tube("bark", (s * 1.8, 0, -1.3), (s * 1.8, 2.28, -1.3), 0.065, 0.05, 6)
        b.tube("bark", (s * 1.8, 0, 1.3), (s * 1.8, 1.5, 1.3), 0.065, 0.05, 6)
        b.tube("bark", (s * 1.8, 2.16, -1.34), (s * 1.8, 1.36, 1.32), 0.035, sides=5)
        for z, y in ((-1.3, 2.16), (1.3, 1.38)):
            b.box("tarp", (s * 1.8, y - 0.06, z), (0.14, 0.05, 0.14))
    b.tube("bark", (-1.86, 2.2, -1.3), (1.86, 2.2, -1.3), 0.045, sides=5)
    b.tube("bark", (-1.86, 1.42, 1.3), (1.86, 1.42, 1.3), 0.045, sides=5)
    # Sagging sheet, high at the back
    nx, nz = 6, 3
    def p(i, k):
        u, v = i / nx, k / nz
        sag = 0.17 * math.sin(math.pi * v) * (0.6 + 0.4 * math.sin(math.pi * u)) + (0.03 if i % 2 and k in (0, nz) else 0.0)
        return Vector((-1.95 + 3.9 * u, 2.32 - 0.87 * v - sag, -1.38 + 2.76 * v))
    for i in range(nx):
        for k in range(nz):
            both(b, "tarp", [p(i, k), p(i + 1, k), p(i + 1, k + 1), p(i, k + 1)], (0, 1, 0.3), 0.012)
    for i in range(nx):     # hem turned down at the front
        a, c = p(i, nz), p(i + 1, nz)
        both(b, "tarp", [a, c, c - Vector((0, 0.15 + (0.04 if i % 2 else 0), 0)), a - Vector((0, 0.15 + (0.0 if i % 2 else 0.04), 0))], (0, 0, 1), 0.01)


def cot(m):
    b = m.body
    for i in range(4):
        z0, z1 = -0.92 + i * 0.46, -0.46 + i * 0.46
        b.box("canvas", (0, 0.415, (z0 + z1) / 2), (0.62, 0.035, 0.455), 0.01)
    for s in (-1, 1):
        b.tube("metal_olive", (s * 0.325, 0.425, -0.945), (s * 0.325, 0.425, 0.945), 0.024, sides=6)
        b.box("canvas", (s * 0.31, 0.43, 0), (0.07, 0.04, 1.84), 0.012)
    for z in (-0.8, 0, 0.8):
        for s in (-1, 1):
            b.tube("metal_olive", (-0.31 * s, 0.005, z + s * 0.018), (0.31 * s, 0.415, z + s * 0.018), 0.017, sides=5)
    for z in (-0.93, 0.93):
        b.tube("metal_olive", (-0.31, 0.425, z), (0.31, 0.425, z), 0.02, sides=5)
    b.box("fabric_grey", (0.02, 0.475, 0.3), (0.62, 0.09, 1.0), 0.03)
    b.box("fabric_grey", (0.02, 0.5, -0.16), (0.64, 0.04, 0.16), 0.015)
    b.box("canvas", (0, 0.475, -0.66), (0.46, 0.09, 0.32), 0.04)


def scavenger_tent(m):
    b = m.body
    hw, h, L = 1.15, 1.5, 2.5
    # Two roof panels with a slight sag, open at the front
    ang = math.degrees(math.atan2(h, hw))
    for s in (-1, 1):
        rows = []
        for t, sag in ((0.0, 0.0), (0.35, 0.045), (0.7, 0.045), (1.0, 0.0)):
            rows.append((s * (hw * (1 - t) + 0.02 * t - sag * 0.79), 0.01 + (h - 0.01) * t - sag * 0.61))
        for (x0, y0), (x1, y1) in zip(rows, rows[1:]):
            both(b, "canvas", [(x0, y0, -L / 2), (x0, y0, L / 2), (x1, y1, L / 2), (x1, y1, -L / 2)], (s, 0.7, 0), 0.02)
    both(b, "canvas", [(-hw, 0.01, -L / 2), (hw, 0.01, -L / 2), (0, h, -L / 2)], (0, 0, -1), 0.02)
    b.box("polymer", (0, 0.015, 0), (2.1, 0.02, 2.4), skip="-y")
    # Patches and stitching
    with b.at((hw * 0.52 - 0.0, h * 0.45, 0), (0, 0, -ang)):
        b.box("tarp", (0, -0.005, -0.5), (0.7, 0.03, 0.9))
        b.box("fabric_olive", (0.1, 0.0, 0.62), (0.48, 0.03, 0.5))
        for k in range(5):
            b.box("polymer", (-0.12 + k * 0.1, 0.014, 0.37), (0.03, 0.012, 0.07), skip="-y")
    with b.at((-hw * 0.52, h * 0.45, 0), (0, 0, ang)):
        b.box("tarp_olive", (0.05, -0.005, 0.2), (0.86, 0.03, 1.2))
        b.box("fabric_tan", (-0.1, 0.0, -0.76), (0.5, 0.03, 0.46))
    # Front flaps, one tied back
    z = L / 2
    both(b, "canvas", [(0.0, 1.46, z), (hw - 0.02, 0.02, z), (0.5, 0.02, z + 0.02)], (0, 0, 1), 0.02)
    both(b, "fabric_tan", [(0.0, 1.46, z), (-hw + 0.02, 0.02, z), (-0.78, 0.02, z + 0.05), (-0.42, 0.62, z + 0.03)], (0, 0, 1), 0.02)
    b.box("fabric_tan", (-0.66, 0.6, z + 0.02), (0.07, 0.07, 0.06), 0.01)
    b.box("fabric_olive", (0.1, 0.07, -0.3), (0.66, 0.09, 1.5), 0.03)
    for e in (-1, 1):
        b.tube("wood_dark", (0, 0, e * (z + 0.03)), (0, h + 0.06, e * (z + 0.03)), 0.026, 0.02, 6)
    b.tube("wood_dark", (0, h + 0.02, -z - 0.04), (0, h + 0.02, z + 0.04), 0.022, sides=6)
    for s in (-1, 1):
        for e in (-1, 0, 1):
            ez = e * (z - 0.05)
            peg = Vector((s * (hw + 0.48), 0.06, ez + e * 0.18))
            b.tube("fabric_tan", (s * hw * 0.6, h * 0.4, ez), peg, 0.008, sides=3)
            b.tube("wood", peg - Vector((0, 0.06, 0)), peg + Vector((s * 0.03, 0.05, 0)), 0.02, 0.014, 4)
    for e in (-1, 1):
        peg = Vector((0, 0.06, e * (z + 0.6)))
        b.tube("fabric_tan", (0, h + 0.04, e * (z + 0.03)), peg, 0.008, sides=3)
        b.tube("wood", peg - Vector((0, 0.06, 0)), peg + Vector((0, 0.05, e * 0.02)), 0.02, 0.014, 4)


def bedroll(m):
    b = m.body
    roll(b, "fabric_olive", (0, 0.15, 0), 0.153, 0.82, "x", 10, 0.02)
    for s, mat in ((-1, "fabric_grey"), (1, "canvas")):
        x = s * 0.4135
        disc(b, mat, (x, 0.15, 0), 0.118, "x", 10, s)
        pts = [(x + s * 0.004, 0.15 + math.sin(k * 0.9) * (0.015 + k * 0.0085), math.cos(k * 0.9) * (0.015 + k * 0.0085)) for k in range(12)]
        for p, q in zip(pts, pts[1:]):
            b.tube("fabric_tan", p, q, 0.005, sides=3, caps="")
        roll(b, "leather", (s * 0.22, 0.15, 0), 0.162, 0.05, "x", 10)
        b.box("brass", (s * 0.22, 0.17, 0.155), (0.06, 0.045, 0.016), 0.004)
        b.box("leather", (s * 0.22, 0.1, 0.152), (0.03, 0.09, 0.02))
    b.path("leather", [(-0.22, 0.305, 0), (-0.1, 0.366, 0.02), (0.1, 0.366, 0.02), (0.22, 0.305, 0)], 0.012, 5)
    b.box("fabric_olive", (0, 0.05, 0.12), (0.8, 0.02, 0.05), 0.008)


# ---------------------------------------------------------------- stoves

def makeshift_stove(m):
    b = m.body
    r = 0.27
    roll(b, "rust", (0, 0.52, 0), r, 0.8, "x", 12)
    for x in (-0.395, 0.395):
        roll(b, "steel_dark", (x, 0.52, 0), r + 0.014, 0.03, "x", 12, 0.006)
    for x in (-0.14, 0.14):
        roll(b, "steel_dark", (x, 0.52, 0), r + 0.008, 0.026, "x", 12, caps="ab")
    for x in (-0.3, 0.3):
        for s in (-1, 1):
            b.box("steel_dark", (x, 0.14, s * 0.2), (0.045, 0.3, 0.045), rot=(s * -14, 0, 0))
        b.box("steel_dark", (x, 0.26, 0), (0.04, 0.04, 0.42))
    b.box("steel_dark", (0, 0.1, 0), (0.62, 0.03, 0.04))
    # Fire door, ajar
    b.box("steel_dark", (0, 0.47, r - 0.01), (0.36, 0.24, 0.03), 0.006)
    b.box("fire", (0.0, 0.47, r - 0.004), (0.3, 0.16, 0.03), skip="-z")
    d = m.part("Door", (-0.19, 0.47, r + 0.008)).swing((0, 1, 0), -95)
    d.box("steel_dark", (-0.04, 0.47, r + 0.015), (0.28, 0.22, 0.016), 0.005)
    d.box("steel", (0.06, 0.47, r + 0.027), (0.026, 0.1, 0.012), 0.004)
    for y in (0.4, 0.54):
        b.tube("steel", (-0.19, y - 0.03, r + 0.01), (-0.19, y + 0.03, r + 0.01), 0.012, sides=5)
    # Cooking top of welded rebar with a pot
    b.box("steel_dark", (-0.08, 0.805, 0), (0.6, 0.03, 0.38), 0.006)
    for k in range(8):
        b.box("rust", (-0.32 + k * 0.066, 0.83, 0), (0.02, 0.024, 0.36), skip="-y")
    b.tube("metal_grey", (-0.18, 0.842, 0.02), (-0.18, 1.0, 0.02), 0.09, 0.098, 9, caps="a")
    hollow(b, "steel_dark", ring(1.0, -0.18, 0.02, 0.098, 0.098, 9), ring(0.95, -0.18, 0.02, 0.085, 0.085, 9))
    for s in (-1, 1):
        b.path("steel", [(-0.18 + s * 0.09, 0.96, -0.01), (-0.18 + s * 0.13, 0.965, 0.02), (-0.18 + s * 0.09, 0.96, 0.05)], 0.008, 4)
    # Chimney
    b.tube("steel_dark", (0.3, 0.72, 0), (0.3, 1.5, 0), 0.062, sides=8)
    b.tube("rust", (0.3, 1.1, 0), (0.3, 1.14, 0), 0.07, sides=8)
    b.tube("steel_dark", (0.3, 0.76, 0), (0.3, 0.8, 0), 0.085, sides=8)
    for k in range(3):
        a = k * 2.1
        b.box("steel_dark", (0.3 + math.cos(a) * 0.055, 1.53, math.sin(a) * 0.055), (0.012, 0.08, 0.012))
    b.tube("steel", (0.3, 1.55, 0), (0.3, 1.63, 0), 0.12, 0.02, 8)


def improvised_heater(m):
    b = m.body
    for k in range(4):
        a = 0.4 + k * 1.6
        b.box("brick", (math.cos(a) * 0.19, 0.05, math.sin(a) * 0.19), (0.2, 0.1, 0.11), 0.01, rot=(0, -math.degrees(a), 0))
    b.tube("rust", (0, 0.1, 0), (0, 0.975, 0), 0.28, sides=12)
    for y in (0.11, 0.4, 0.69, 0.965):
        b.tube("steel_dark", (0, y - 0.014, 0), (0, y + 0.014, 0), 0.292, sides=12)
    b.tube("steel_dark", (0, 0.975, 0), (0, 0.99, 0), 0.27, sides=12, caps="b")
    for r in range(2):      # vent holes with embers behind them
        for c in range(5):
            a = math.tau * (1 + c + (c > 5)) / 12 + 0
            n = Vector((math.cos(a), 0, math.sin(a)))
            p = n * 0.2735 + Vector((0, 0.5 + r * 0.12, 0))
            u = Vector((-n.z, 0, n.x))
            b.quad("fire", [p + u * math.cos(t) * 0.032 + Vector((0, math.sin(t) * 0.032, 0)) + n * 0.01 for t in (i * math.tau / 6 for i in range(6))], n)
    b.box("steel_dark", (0, 0.25, 0.27), (0.28, 0.2, 0.04), 0.008)
    b.box("fire", (0.0, 0.25, 0.278), (0.2, 0.13, 0.03), skip="-z")
    d = m.part("Door", (-0.13, 0.25, 0.3)).swing((0, 1, 0), -100)
    d.box("steel_dark", (-0.035, 0.25, 0.3), (0.19, 0.17, 0.014), 0.005)
    d.box("steel", (0.03, 0.25, 0.315), (0.02, 0.07, 0.024), 0.005)
    # Flue with an elbow
    b.tube("steel_dark", (0.1, 0.98, 0), (0.1, 1.5, 0), 0.052, sides=8)
    b.tube("rust", (0.1, 1.23, 0), (0.1, 1.27, 0), 0.06, sides=8)
    b.tube("steel", (0.1, 1.49, -0.01), (0.1, 1.55, 0.1), 0.054, sides=8)
    b.tube("steel_dark", (0.1, 1.0, 0), (0.1, 1.03, 0), 0.075, sides=8)


# ---------------------------------------------------------------- camp furniture

def scavenger_workbench(m):
    b = m.body
    for x, mat in ((-0.72, "rust"), (0.72, "metal_blue")):
        b.tube(mat, (x, 0.01, 0), (x, 0.77, 0), 0.26, sides=10, caps="")
        for y in (0.02, 0.27, 0.52, 0.765):
            b.tube("steel_dark", (x, y - 0.014, 0), (x, y + 0.01, 0), 0.272, sides=10, caps="ab" if y > 0.7 else "")
    # Salvaged door as the top
    b.box("siding_green", (0, 0.8, 0), (2.04, 0.05, 0.84), 0.01)
    for s in (-1, 1):
        b.box("plaster_green", (s * 0.48, 0.828, 0), (0.82, 0.012, 0.62), 0.005, skip="-y")
    b.tube("brass", (0, 0.82, 0.36), (0, 0.85, 0.36), 0.026, 0.034, 7)
    b.box("wood_dark", (0, 0.745, 0), (1.0, 0.06, 0.1))
    # Pegboard on a scrap frame
    for x in (-0.98, 0.98):
        b.box("wood", (x, 1.2, -0.39), (0.07, 0.82, 0.05), 0.008)
    b.box("plywood", (0, 1.3, -0.4), (1.96, 0.62, 0.022))
    b.box("wood", (0, 1.6, -0.4), (2.03, 0.04, 0.04))
    b.box("rust", (0.6, 1.2, -0.388), (0.6, 0.3, 0.014), rot=(0, 0, 3), skip="-z")
    b.box("steel", (-0.68, 1.4, -0.38), (0.05, 0.24, 0.016))         # saw
    b.box("wood", (-0.68, 1.23, -0.38), (0.07, 0.13, 0.026), 0.006)
    b.box("steel_dark", (-0.4, 1.42, -0.375), (0.14, 0.05, 0.034), 0.006)   # hammer
    b.box("wood", (-0.4, 1.29, -0.38), (0.03, 0.22, 0.024))
    b.box("metal_red", (-0.1, 1.38, -0.375), (0.28, 0.1, 0.03), 0.008)      # drill
    b.box("polymer", (-0.2, 1.29, -0.375), (0.055, 0.12, 0.03), 0.006)
    b.box("steel", (0.07, 1.38, -0.375), (0.08, 0.02, 0.02))
    hoopy(b, "polymer", (0.28, 1.34, -0.375), 0.12, 0.018, "z", 9)
    for k in range(3):      # screwdrivers
        x = 0.62 + k * 0.1
        b.box("metal_red" if k % 2 else "polymer", (x, 1.5, -0.375), (0.03, 0.1, 0.03), 0.006)
        b.box("steel", (x, 1.41, -0.378), (0.012, 0.1, 0.014))
    # Vice
    b.box("metal_blue", (-0.72, 0.86, 0.28), (0.14, 0.08, 0.2), 0.012)
    for z in (0.2, 0.34):
        b.box("metal_blue", (-0.72, 0.93, z), (0.18, 0.08, 0.06), 0.01)
        b.box("steel", (-0.72, 0.962, z + (0.03 if z < 0.3 else -0.03)), (0.17, 0.03, 0.014))
    b.tube("steel", (-0.72, 0.91, 0.3), (-0.72, 0.91, 0.48), 0.015, sides=6)
    b.tube("steel", (-0.8, 0.91, 0.475), (-0.64, 0.91, 0.475), 0.01, sides=5)
    # Oil can and a salvaged battery
    b.tube("metal_red", (0.1, 0.834, 0.1), (0.1, 0.95, 0.1), 0.055, 0.045, 8)
    b.tube("metal_red", (0.1, 0.94, 0.1), (0.18, 1.04, 0.1), 0.022, 0.006, 5)
    b.box("polymer", (0.54, 0.88, 0.08), (0.22, 0.1, 0.15), 0.012)
    for x in (0.46, 0.62):
        b.tube("steel", (x, 0.925, 0.08), (x, 0.95, 0.08), 0.014, sides=6, caps="b")


def rainwater_collector(m):
    b = m.body
    hw = 0.42
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.box("wood", (sx * hw, 0.84, sz * hw), (0.075, 1.68, 0.075), 0.01)
    for y in (0.3, 1.66):
        for s in (-1, 1):
            b.box("wood_dark", (0, y, s * hw), (0.93, 0.07, 0.045))
            b.box("wood_dark", (s * hw, y, 0), (0.045, 0.07, 0.93))
    for k in range(5):
        b.box("plywood", (-0.3 + k * 0.15, 0.338, 0), (0.135, 0.03, 0.84))
    b.tube("wood_dark", (-hw, 0.06, hw + 0.02), (hw, 0.28, hw + 0.02), 0.02, sides=4)
    b.tube("wood_dark", (hw, 0.06, -hw - 0.02), (-hw, 0.28, -hw - 0.02), 0.02, sides=4)
    # Barrel and its spigot
    c = "plastic_blue"
    b.tube(c, (0, 0.355, 0), (0, 1.2, 0), 0.285, sides=12, ch=0.03)
    for y in (0.62, 0.94):
        b.tube(c, (0, y - 0.025, 0), (0, y + 0.025, 0), 0.303, sides=12)
    b.tube("plastic_grey", (0, 1.19, 0), (0, 1.22, 0), 0.265, sides=12, caps="b")
    b.tube("brass", (0, 0.46, 0.26), (0, 0.46, 0.4), 0.02, sides=6)
    b.tube("brass", (0, 0.47, 0.39), (0, 0.41, 0.42), 0.018, 0.015, 6)
    b.box("metal_red", (0, 0.5, 0.37), (0.07, 0.018, 0.024), 0.004)
    b.box("brass", (0, 0.485, 0.37), (0.014, 0.03, 0.014))
    # Tarp funnel emptying into the barrel
    top, low = 1.7, 1.26
    cs = [(-hw, -hw), (0, -hw - 0.0), (hw, -hw), (hw, 0), (hw, hw), (0, hw), (-hw, hw), (-hw, 0)]
    for i in range(8):
        (x0, z0), (x1, z1) = cs[i], cs[(i + 1) % 8]
        y0, y1 = (top if i % 2 == 0 else top - 0.06), (top if i % 2 else top - 0.06)
        a, d = Vector((x0, y0, z0)), Vector((x1, y1, z1))
        pa, pd = Vector((x0 * 0.28, low, z0 * 0.28)), Vector((x1 * 0.28, low, z1 * 0.28))
        n = Vector((-(x0 + x1), 1.0, -(z0 + z1)))
        for tri in ((a, d, pd), (a, pd, pa)):
            b.quad("tarp", list(tri), n)
            b.quad("tarp_olive", [v - Vector((0, 0.008, 0)) for v in tri], -n)
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.tube("fabric_tan", (sx * hw, 1.67, sz * hw), (sx * hw, 1.735, sz * hw), 0.025, 0.016, 5)
    b.tube("polymer", (0, 1.2, 0), (0, 1.27, 0), 0.12, 0.13, 8)


def drying_rack(m):
    b = m.body
    top = 1.5
    for s in (-1, 1):
        x = s
        b.tube("wood", (x, 0, 0.5), (x + s * 0.02, top + 0.08, -0.06), 0.03, 0.022, 5)
        b.tube("wood", (x, 0, -0.5), (x + s * 0.02, top + 0.08, 0.06), 0.03, 0.022, 5)
        b.tube("wood_dark", (x, 0.55, 0.32), (x, 0.55, -0.32), 0.018, sides=5)
        roll(b, "fabric_tan", (x + s * 0.015, top, 0), 0.05, 0.06, "x", 6)
    b.tube("wood_dark", (-1.06, top, 0), (1.06, top, 0), 0.026, sides=6)
    for z in (0.3, -0.3):
        b.tube("wood", (-1.0, 0.82, z), (1.0, 0.82, z), 0.018, sides=5)
    for x, w, h, mat in ((-0.62, 0.42, 0.72, "fabric_blue"), (-0.12, 0.34, 0.54, "fabric_red"), (0.42, 0.52, 0.88, "canvas")):
        n = 3
        for side in (-1, 1):
            for i in range(n):
                u0, u1 = i / n, (i + 1) / n
                x0, x1 = x - w / 2 + w * u0, x - w / 2 + w * u1
                d = [top - h * (0.94 + 0.07 * ((i + k) % 2)) * (1 if side > 0 else 0.8) for k in (0, 1)]
                z0 = [0.03 + 0.03 * ((i + k) % 2) for k in (0, 1)]
                both(b, mat, [(x0, top + 0.02, side * 0.018), (x1, top + 0.02, side * 0.018), (x1 - 0.01, d[1], side * z0[1]), (x0 + 0.01, d[0], side * z0[0])], (0, 0, side), 0.008)
        b.box(mat, (x, top + 0.026, 0), (w, 0.012, 0.05), skip="-y")
        for k in (-1, 1):
            b.box("wood_dark", (x + k * w * 0.32, top + 0.02, 0), (0.024, 0.08, 0.064))
    for k in range(3):
        b.box("fabric_grey", (-0.5 + k * 0.48, 0.67, 0.3), (0.28, 0.33, 0.05), 0.012)


def watch_post(m):
    b = m.body
    hw, deck, top = 0.95, 2.1, 3.15
    W, D = "wood", "wood_dark"
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.tube(D, (sx * 1.09, 0, sz * 1.09), (sx * hw, top, sz * hw), 0.075, 0.058, 6)
            b.box("concrete_dark", (sx * 1.09, 0.05, sz * 1.09), (0.3, 0.1, 0.3), 0.02)
    for s in (-1, 1):
        for k in (-1, 1):
            b.tube(W, (k * 1.07, 0.2, s * (1.08 + k * 0.02)), (-k * 0.98, deck - 0.1, s * (0.99 + k * 0.02)), 0.032, sides=5)
            b.tube(W, (s * (1.08 + k * 0.02), 0.2, k * 1.07), (s * (0.99 + k * 0.02), deck - 0.1, -k * 0.98), 0.032, sides=5)
        b.box(D, (0, deck - 0.06, s * hw), (2.1, 0.12, 0.11), 0.01)
        b.box(D, (s * hw, deck - 0.06, 0), (0.11, 0.12, 2.1), 0.01)
    for k in range(12):
        b.box("plywood" if k % 3 == 0 else W, (-hw + 0.07 + k * 0.164, deck + 0.015, (k % 4) * 0.012 - 0.02), (0.154, 0.034, 2.06))
    # Waist-high walls from whatever was on hand
    y = deck + 0.52
    b.box("metal_galv", (0, y, -hw - 0.02), (1.9, 0.96, 0.018))
    for k in range(6):
        b.box("steel_dark", (-hw + 0.16 + k * 0.33, y, -hw - 0.035), (0.06, 0.96, 0.02), skip="+z")
    b.box("rust", (-hw - 0.02, y, 0), (0.018, 0.96, 1.9))
    for k in range(4):
        b.box("rust", (-hw - 0.035, y, -0.7 + k * 0.46), (0.02, 0.96, 0.1), skip="+x")
    b.box("metal_blue", (hw + 0.02, y, -0.1), (0.018, 0.96, 1.62))
    b.box("metal_blue", (hw + 0.035, y, -0.1), (0.02, 0.1, 1.5), 0.005)
    b.box("plywood", (-0.42, y, hw + 0.02), (1.04, 0.96, 0.024))
    b.box(W, (-0.42, y, hw + 0.035), (0.98, 0.08, 0.022), rot=(0, 0, 40))
    b.box(D, (0, deck + 1.02, hw), (1.95, 0.06, 0.07), 0.01)
    b.box(D, (0, deck + 1.02, -hw), (1.95, 0.06, 0.07), 0.01)
    for s in (-1, 1):
        b.box(D, (s * hw, deck + 1.02, 0), (0.07, 0.06, 1.8))
    # Corrugated roof sloping to the back
    with b.at((0, top + 0.08, 0), (7, 0, 0)):
        for k in range(15):
            b.box("metal_galv" if k % 2 == 0 else "metal_grey", (-1.15 + k * 0.164, 0.016 * (k % 2), 0), (0.17, 0.026, 2.36))
        for s in (-1, 1):
            b.box(D, (0, -0.055, s * 0.76), (2.28, 0.09, 0.09), 0.01)
    # Ladder to the opening in the front wall
    lx, z0, z1, h = 0.56, hw + 0.72, hw + 0.05, deck + 0.55
    for s in (-1, 1):
        b.tube(W, (lx + s * 0.22, 0, z0), (lx + s * 0.22, h, z1), 0.034, sides=5)
    for k in range(8):
        t = (k + 1) / 9
        p = Vector((lx, h * t, z0 + (z1 - z0) * t))
        b.tube(D, p - Vector((0.22, 0, 0)), p + Vector((0.22, 0, 0)), 0.022, sides=5, caps="")


def scrap_storage(m):
    b = m.body
    for (x, y, z), mat, rot in (((-0.42, 0, 0.0), "plastic_blue", 5), ((0.22, 0, -0.04), "plastic_grey", -7), ((-0.28, 0.32, -0.02), "plastic_red", -3)):
        with b.at((x, y, z), (0, rot, 0)):
            b.shell(mat, "polymer", (0, 0.168, 0), (0.56, 0.31, 0.42), "+y", 0.024, 0.012)
            b.box(mat, (0, 0.295, 0.212), (0.56, 0.04, 0.02), 0.006)
            b.box(mat, (0, 0.295, -0.212), (0.56, 0.04, 0.02), 0.006)
            b.box("polymer", (0, 0.24, 0.21), (0.16, 0.045, 0.008), skip="-z")
            for k in range(3):
                b.box("steel_dark", (-0.17 + k * 0.17, 0.12, 0.21), (0.1, 0.1, 0.008), skip="-z")
            if y > 0 or x > 0:
                b.box("rust", (-0.12, 0.23, -0.03), (0.22, 0.12, 0.2), 0.012, rot=(8, 22, -8))
                b.box("metal_grey", (0.12, 0.23, 0.05), (0.2, 0.07, 0.16), 0.01, rot=(-12, -14, 10))
                b.tube("steel", (0.05, 0.16, -0.11), (0.08, 0.31, -0.1), 0.05, sides=7)
                b.tube("steel_dark", (0.2, 0.12, -0.08), (0.16, 0.32, 0.06), 0.025, sides=6)
    # Car battery
    b.box("polymer", (0.78, 0.11, 0.17), (0.28, 0.22, 0.18), 0.012)
    b.box("plastic_grey", (0.78, 0.222, 0.17), (0.29, 0.024, 0.19), 0.006)
    for x, mat in ((0.68, "medical_red"), (0.88, "steel")):
        b.tube(mat, (x, 0.23, 0.14), (x, 0.26, 0.14), 0.02, 0.016, 6, caps="b")
    hoopy(b, "polymer", (0.82, 0.03, -0.14), 0.13, 0.022, "y", 9)
    hoopy(b, "plastic_red", (0.82, 0.07, -0.14), 0.12, 0.02, "y", 9)
    for k in range(4):      # pipes
        y, z = (0.045, -0.5 - k * 0.085) if k < 3 else (0.12, -0.58)
        roll(b, "metal_grey" if k % 2 == 0 else "rust", (0.28, y, z), 0.044, 1.46 - (k % 2) * 0.08, "x", 7)
        disc(b, "polymer", (1.0135 if k % 2 == 0 else 0.9735, y, z), 0.028, "x", 6)


def notice_board(m):
    b = m.body
    w = 1.6
    for s in (-1, 1):
        x = s * 0.85
        b.box("wood_dark", (x, 0.92, 0), (0.11, 1.84, 0.11), 0.014)
        for k in (-1, 1):
            b.tube("wood", (x, 0.0, k * 0.37), (x, 0.46, k * 0.03), 0.032, 0.028, 5)
        b.box("wood_dark", (x, 1.82, 0), (0.07, 0.07, 0.72), 0.01)
    for k in range(6):
        b.box("wood" if k % 2 == 0 else "plywood", (0, 0.72 + k * 0.16, (k % 3) * 0.003), (w, 0.154, 0.032), 0.004)
    b.box("wood_dark", (0, 0.62, 0.012), (1.62, 0.06, 0.07), 0.01)
    b.box("wood_dark", (0, 1.63, 0.012), (1.62, 0.05, 0.07), 0.01)
    papers = ((-0.55, 1.28, 0.34, 0.44, -4), (-0.14, 1.34, 0.28, 0.36, 3), (0.24, 1.24, 0.36, 0.5, -2), (0.6, 1.34, 0.24, 0.32, 6),
              (-0.4, 0.88, 0.42, 0.3, 2), (0.06, 0.88, 0.26, 0.34, -6), (0.48, 0.86, 0.36, 0.3, 3))
    for i, (x, y, pw, ph, rot) in enumerate(papers):
        with b.at((x, y, 0.028), (0, 0, rot)):
            b.box("paper" if i % 3 != 1 else "canvas", (0, 0, 0), (pw, ph, 0.012), skip="-z")
            for l in range(3):
                flat(b, "steel_dark", -pw * 0.04 * (l == 2), 0.07 - l * 0.065, 0.0095, pw * (0.7 - 0.16 * (l == 2)), 0.014)
            b.box("metal_red" if i % 2 == 0 else "steel", (0, ph * 0.42, 0.01), (0.026, 0.026, 0.02), 0.005)
    for s in (-1, 1):
        for k in range(2):
            b.box("shingle", (0, 1.965 - k * 0.07, s * (0.1 + k * 0.17)), (1.96, 0.024, 0.24), 0.005, rot=(s * 20, 0, 0))
    b.box("wood_dark", (0, 2.0, 0), (1.98, 0.05, 0.06), 0.01)


def supply_stash(m):
    b = m.body
    loft(b, "dirt", [[(p[0] * (1 + jitter(i, j) * 0.08), p[1], p[2] * (1 + jitter(i, j) * 0.08)) for i, p in enumerate(ring(y, 0, 0, r * 0.8, r * 0.62, 11))]
                     for j, (y, r) in enumerate(((-0.13, 0.7), (0.0, 0.96), (0.07, 0.9), (0.12, 0.6)))])
    with b.at((0, 0, 0), (0, 8, 0)):
        b.shell("wood_dark", "wood_dark", (0, 0.2, 0), (0.86, 0.35, 0.54), "+y", 0.03, 0.01)
        for x in (-0.36, 0.36):
            b.box("wood", (x, 0.2, 0.275), (0.07, 0.34, 0.02))
        b.box("fabric_tan", (-0.15, 0.2, 0), (0.4, 0.24, 0.34), 0.03)
        b.box("cardboard", (0.22, 0.2, 0.02), (0.26, 0.24, 0.3))
        lid = m.part("Lid", (0, 0.378, -0.27)).swing((1, 0, 0), -80)
    with lid.at((0, 0, 0), (0, 8, 0)):
        lid.box("wood", (0, 0.392, 0), (0.9, 0.032, 0.58), 0.008)
        lid.box("steel", (0.05, 0.345, 0.287), (0.08, 0.07, 0.014), 0.004)
        lid.box("tarp_olive", (-0.02, 0.418, -0.02), (0.84, 0.024, 0.5), 0.008)
        lid.box("fabric_olive", (0.22, 0.432, 0.06), (0.4, 0.016, 0.36), rot=(0, 14, 0), skip="-y")
    # Camouflage sheet draped down the sides
    T, F = "tarp_olive", "fabric_olive"
    both(b, T, [(-0.47, 0.37, 0.32), (0.1, 0.36, 0.3), (0.04, 0.1, 0.44), (-0.6, 0.08, 0.46)], (0, 0.3, 1), 0.012)
    both(b, F, [(-0.48, 0.385, -0.22), (-0.47, 0.375, 0.32), (-0.62, 0.08, 0.44), (-0.76, 0.06, -0.12)], (-1, 0.4, 0), 0.012)
    both(b, T, [(0.47, 0.37, -0.33), (-0.4, 0.375, -0.22), (-0.52, 0.08, -0.4), (0.56, 0.08, -0.5)], (0, 0.3, -1), 0.012)
    both(b, F, [(0.5, 0.375, 0.18), (0.47, 0.375, -0.33), (0.62, 0.08, -0.48), (0.68, 0.07, 0.2)], (1, 0.4, 0), 0.012)
    # Branches thrown on top, and leaf litter
    for i in range(6):
        a = i * 2.3
        c = Vector((math.cos(a) * 0.26, 0.446 + (i % 3) * 0.012, math.sin(a) * 0.14))
        d = Vector((math.cos(a + 1.3), 0.06 * jitter(i), math.sin(a + 1.3))) * 0.26
        lid.tube("bark", c - d, c + d, 0.02, 0.009, 5)
        lid.tube("bark", c + d * 0.2, c + d * 0.2 + Vector((d.z, 0.16, -d.x)) * 0.5, 0.011, 0.004, 4)
    for i in range(26):
        a, r = i * 2.4, 0.5 + jitter(i, 3) * 0.16
        x, z = math.cos(a) * r * 1.08, math.sin(a) * r * 0.82
        y = 0.1
        on = i % 4 == 0
        if on:
            x, z, y = x * 0.5, z * 0.35, 0.445
        (lid if on else b).box(("grass_dry", "fabric_tan", "vegetation_dark", "cardboard")[(i + i // 4) % 4], (x, y, z), (0.1, 0.014, 0.06),
                               rot=(jitter(i, 4) * 10, i * 53, jitter(i, 5) * 14), skip="-y")


def scrap_metal_heap(m):
    b = m.body
    for i, (c, r, mat) in enumerate((((-0.42, 0.2, 0.12), (0.46, 0.26, 0.4), "rust"), ((0.36, 0.17, 0.18), (0.45, 0.22, 0.38), "steel_dark"),
                                     ((0.1, 0.26, -0.3), (0.52, 0.3, 0.38), "rust"), ((-0.2, 0.42, -0.08), (0.4, 0.28, 0.32), "steel_dark"),
                                     ((0.62, 0.1, -0.22), (0.3, 0.15, 0.26), "metal_grey"), ((-0.7, 0.1, -0.26), (0.24, 0.14, 0.24), "rust"))):
        lump(b, mat, c, r, i + 2, 7)
    for c, s, rot, mat in (((0.28, 0.5, 0.14), (0.98, 0.02, 0.6), (22, 18, -28), "metal_grey"), ((-0.42, 0.52, 0.2), (0.8, 0.02, 0.56), (-30, -24, 34), "rust"),
                           ((0.05, 0.72, -0.26), (0.66, 0.02, 0.5), (48, 8, 12), "metal_blue"), ((0.66, 0.24, -0.28), (0.56, 0.02, 0.44), (-18, 42, 38), "rust")):
        with b.at(c, rot):
            b.box(mat, (0, 0, 0), s)
            for k in (-1, 0, 1):
                b.box(mat, (k * s[0] * 0.3, 0.014, 0), (0.06, 0.016, s[2] * 0.96), skip="-y")
    for p, q, r in (((-0.9, 0.1, 0.4), (0.3, 0.72, -0.34), 0.045), ((0.8, 0.1, 0.5), (-0.28, 0.86, -0.1), 0.035), ((-0.56, 0.06, -0.66), (0.5, 0.44, 0.1), 0.05)):
        b.tube("steel_dark", p, q, r, sides=7, cap_mat="polymer")
    # Car wheel and an angle iron
    with b.at((0.6, 0.36, 0.5), (62, 26, 0)):
        roll(b, "steel", (0, 0, 0), 0.24, 0.13, "y", 10, 0.025)
        roll(b, "steel_dark", (0, 0, 0), 0.16, 0.15, "y", 8)
        roll(b, "rust", (0, 0, 0), 0.06, 0.18, "y", 6)
    with b.at((-0.2, 0.86, 0.0), (14, 44, 18)):
        b.box("rust", (0, 0, 0), (0.86, 0.018, 0.09))
        b.box("rust", (0, 0.05, 0), (0.86, 0.1, 0.018))
        b.box("rust", (0, 0.1, 0), (0.86, 0.018, 0.09))
    b.box("metal_blue", (-0.62, 0.22, 0.42), (0.34, 0.24, 0.3), 0.03, rot=(16, 24, 10))
    b.box("polymer", (0.2, 0.12, 0.56), (0.28, 0.1, 0.2), 0.02, rot=(0, 30, 8))


KINDS = {f.__name__: f for f in (
    campfire, tarp_shelter, cot, scavenger_tent, makeshift_stove, scavenger_workbench, rainwater_collector, drying_rack, bedroll, watch_post,
    scrap_storage, notice_board, improvised_heater, supply_stash, scrap_metal_heap)}
