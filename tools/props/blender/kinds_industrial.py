"""Wave 8, second half: workshop machines, plant and utilities."""
import math

from mathutils import Vector

from kinds_camp import disc, dome, flange, frame_axis, gauge, handwheel, hoopy, roll, tyre
from kinds_home import flat, screen
from kinds_medical import caster
from kinds_street import ring


def knob(b, mat, c, r):
    roll(b, mat, c, r, r * 1.9, "y", 6, r * 0.4)


def hook(b, mat, c, r, t):
    """Forged hook in the x-y plane; c is the centre of the throat."""
    c = Vector(c)
    b.tube(mat, c + Vector((0, r * 1.75, 0)), c + Vector((r, r * 0.2, 0)), t * 0.85, t, 6)
    n = 7
    pts = [(1, 0.2, 0)] + [(math.cos(a), math.sin(a), k / n) for k, a in ((k, -k / n * math.radians(215)) for k in range(n + 1))]
    for (x0, y0, k0), (x1, y1, k1) in zip(pts, pts[1:]):
        b.tube(mat, c + Vector((x0, y0, 0)) * r, c + Vector((x1, y1, 0)) * r, t * (1 - 0.7 * k0), t * (1 - 0.7 * k1), 6, caps="b" if k1 == 1 else "")


# ---------------------------------------------------------------- workshop

def industrial_lathe(m):
    b = m.body
    g, d = "plaster_green", "steel_dark"
    for x in (-0.82, 0.82):
        with b.at((x, 0, 0)):
            b.extrude(g, [(-0.3, 0.0), (0.3, 0.0), (0.3, 0.07), (0.22, 0.1), (0.16, 0.84), (-0.16, 0.84), (-0.22, 0.1), (-0.3, 0.07)], 0.44, "x", 0.012)
        b.box(d, (x, 0.45, 0.185), (0.26, 0.36, 0.06), 0.01, rot=(-4, 0, 0))
    b.box(d, (0, 0.745, 0.03), (1.5, 0.06, 0.52), 0.012)
    b.box("rust", (0, 0.776, 0.03), (1.3, 0.012, 0.44), skip="-y")
    b.box(g, (0.06, 0.93, 0), (2.3, 0.2, 0.42), 0.024)
    for k in range(5):
        b.box(g, (-0.3 + k * 0.28, 0.93, 0.205), (0.16, 0.1, 0.02), 0.008)
    for z in (-0.14, 0.14):
        b.box("steel", (0.12, 1.045, z), (2.1, 0.05, 0.08), 0.015)
    b.tube("steel", (-0.8, 0.86, 0.228), (1.12, 0.86, 0.228), 0.014, sides=6)
    b.tube(d, (-0.8, 0.9, 0.224), (1.12, 0.9, 0.224), 0.012, sides=5)
    b.box(d, (1.13, 0.88, 0.215), (0.06, 0.12, 0.06), 0.008)
    # Headstock
    with b.at((-0.78, 1.03, 0)):
        b.extrude(g, [(-0.25, 0.0), (0.25, 0.0), (0.25, 0.3), (0.18, 0.44), (-0.18, 0.44), (-0.25, 0.3)], 0.62, "x", 0.016)
    b.box(d, (-0.78, 1.2, 0.252), (0.5, 0.22, 0.014), 0.005, skip="-z")
    for i in range(3):
        x = -0.93 + i * 0.15
        roll(b, "polymer", (x, 1.2, 0.272), 0.034, 0.03, "z", 7)
        b.tube("steel", (x, 1.2, 0.285), (x + 0.03, 1.27, 0.34), 0.009, sides=4)
        knob(b, "polymer", (x + 0.03, 1.28, 0.342), 0.018)
    # Spindle, three-jaw chuck and the work
    roll(b, d, (-0.43, 1.25, 0), 0.09, 0.1, "x", 10)
    roll(b, "steel", (-0.32, 1.25, 0), 0.138, 0.12, "x", 12, 0.014)
    for i in range(3):
        a = math.tau * i / 3 + 0.5
        with b.at((-0.25, 1.25, 0), (math.degrees(-a), 0, 0)):
            b.box(d, (0, 0, 0.075), (0.06, 0.036, 0.1), 0.006)
    b.tube("steel", (-0.26, 1.25, 0), (0.1, 1.25, 0), 0.028, sides=8)
    # Carriage, apron, cross slide and tool post
    b.box(g, (0.22, 1.085, 0), (0.42, 0.07, 0.56), 0.012)
    b.box(g, (0.22, 0.91, 0.262), (0.46, 0.32, 0.08), 0.016)
    handwheel(b, (0.1, 0.9, 0.325), 0.075, "z")
    roll(b, d, (0.33, 0.96, 0.31), 0.028, 0.03, "z", 6)
    b.tube("steel", (0.33, 0.96, 0.315), (0.37, 0.88, 0.36), 0.009, sides=4)
    knob(b, "polymer", (0.37, 0.87, 0.36), 0.018)
    b.box(d, (0.22, 1.14, 0.02), (0.2, 0.05, 0.44), 0.01)
    b.box("steel", (0.22, 1.18, -0.02), (0.16, 0.05, 0.2), 0.01)
    b.box(d, (0.22, 1.24, -0.03), (0.11, 0.09, 0.11), 0.012)
    b.box("steel", (0.19, 1.24, 0.05), (0.026, 0.022, 0.16))
    b.tube("steel", (0.22, 1.28, -0.03), (0.3, 1.33, 0.08), 0.01, sides=4)
    knob(b, "polymer", (0.3, 1.335, 0.085), 0.022)
    handwheel(b, (0.22, 1.14, 0.28), 0.055, "z")
    # Tailstock
    b.box(g, (0.96, 1.1, 0), (0.26, 0.08, 0.34), 0.014)
    b.box(g, (0.96, 1.19, 0), (0.24, 0.16, 0.2), 0.02)
    roll(b, g, (0.96, 1.25, 0), 0.08, 0.28, "x", 9, 0.012)
    b.tube("steel", (0.84, 1.25, 0), (0.72, 1.25, 0), 0.032, 0.006, 8)
    b.tube("steel", (1.08, 1.25, 0), (1.18, 1.25, 0), 0.018, sides=6)
    handwheel(b, (1.165, 1.25, 0), 0.075, "x", knob=None)


def welding_station(m):
    b = m.body
    d = "steel_dark"
    b.box(d, (0, 0.2, 0), (0.56, 0.04, 0.86), 0.01)
    b.box(d, (0, 0.56, 0.12), (0.5, 0.03, 0.56), 0.008)
    for s in (-1, 1):
        b.tube(d, (s * 0.24, 0.2, 0.37), (s * 0.24, 0.56, 0.37), 0.016, sides=5)
        b.tube("steel", (s * 0.25, 0.2, -0.4), (s * 0.25, 1.12, -0.42), 0.018, sides=6)
        tyre(b, (s * 0.32, 0.14, -0.3), 0.14, 0.05)
        caster(b, s * 0.22, 0.34, 0.185, 0.06)
    b.tube("steel", (-0.25, 1.12, -0.42), (0.25, 1.12, -0.42), 0.018, sides=6)
    b.tube(d, (-0.3, 0.14, -0.3), (0.3, 0.14, -0.3), 0.016, sides=5)
    b.box(d, (0, 0.17, -0.3), (0.1, 0.06, 0.06))
    # Welder
    b.box("metal_blue", (0, 0.74, 0.12), (0.36, 0.33, 0.52), 0.022)
    b.box("polymer", (0, 0.74, 0.385), (0.33, 0.3, 0.02), 0.008)
    gauge(b, -0.08, 0.81, 0.4, 0.04)
    roll(b, "plastic_grey", (0.08, 0.81, 0.405), 0.036, 0.03, "z", 8, 0.006)
    roll(b, "steel", (-0.09, 0.66, 0.405), 0.022, 0.03, "z", 7)
    roll(b, "brass", (0.09, 0.66, 0.405), 0.022, 0.03, "z", 7)
    for s in (-1, 1):
        for k in range(4):
            b.box(d, (s * 0.181, 0.66 + k * 0.045, 0.12), (0.01, 0.02, 0.3), skip="-x" if s > 0 else "+x")
    b.path("polymer", [(-0.13, 0.9, 0.12), (-0.11, 0.935, 0.12), (0.11, 0.935, 0.12), (0.13, 0.9, 0.12)], 0.014, 5)
    # Gas cylinder chained to the frame
    b.tube("metal_olive", (0, 0.22, -0.3), (0, 1.12, -0.3), 0.108, sides=10, caps="a")
    dome(b, "metal_olive", (0, 1.12, -0.3), 0.108, 0.1, "y", 10)
    b.tube("brass", (0, 1.2, -0.3), (0, 1.26, -0.3), 0.028, sides=6)
    b.tube(d, (0, 1.258, -0.3), (0, 1.278, -0.3), 0.045, sides=7)
    b.tube("brass", (0, 1.235, -0.3), (0.05, 1.235, -0.24), 0.014, sides=5)
    gauge(b, 0.05, 1.235, -0.22, 0.034, False)
    for s in (-1, 1):
        for k in range(5):
            u0, u1 = k / 5, (k + 1) / 5
            p = lambda u: Vector((s * 0.25 * (1 - u), 0.92, -0.415 + 0.23 * u))
            b.tube("steel", p(u0), p(u1), 0.01 if k % 2 else 0.006, sides=4, caps="")
    # Coiled lead and torch on the side hook
    for k, r in ((0, 0.11), (1, 0.1), (2, 0.115)):
        hoopy(b, "polymer", (0.2 + k * 0.02, 0.73 - k * 0.006, 0.14), r, 0.013, "x", 9)
    b.box(d, (0.21, 0.83, 0.14), (0.08, 0.02, 0.03))
    b.tube("polymer", (0.24, 0.63, 0.14), (0.28, 0.42, 0.26), 0.012, sides=4)
    b.tube("metal_yellow", (0.28, 0.42, 0.26), (0.285, 0.32, 0.31), 0.02, sides=6)
    b.tube("brass", (0.285, 0.32, 0.31), (0.29, 0.25, 0.39), 0.012, 0.006, 5)
    b.box("medical_red", (-0.12, 0.85, 0.3835), (0.04, 0.02, 0.024), skip="-z")


def drill_press(m):
    b = m.body
    g, d = "metal_blue", "steel_dark"
    b.box(g, (0, 0.04, 0.03), (0.42, 0.08, 0.58), 0.02)
    b.box(d, (0, 0.085, 0.14), (0.26, 0.016, 0.26), 0.004, skip="-y")
    b.tube(g, (0, 0.07, -0.13), (0, 0.14, -0.13), 0.09, 0.07, 8)
    b.tube("chrome", (0, 0.12, -0.13), (0, 1.4, -0.13), 0.042, sides=8, caps="")
    # Work table on its collar
    b.tube(g, (0, 0.65, -0.13), (0, 0.79, -0.13), 0.07, sides=8, ch=0.008)
    b.box(g, (0, 0.74, 0.0), (0.11, 0.07, 0.24), 0.012)
    b.tube(g, (0, 0.71, 0.13), (0, 0.785, 0.13), 0.05, 0.08, 8)
    b.box("steel", (0, 0.79, 0.15), (0.32, 0.03, 0.32), 0.008)
    for k in range(3):
        b.box(d, (-0.09 + k * 0.09, 0.805, 0.15), (0.024, 0.008, 0.26), skip="-y")
    b.tube("steel", (0.05, 0.72, -0.13), (0.14, 0.72, -0.13), 0.012, sides=4)
    roll(b, "polymer", (0.15, 0.72, -0.13), 0.022, 0.03, "x", 6)
    # Head, belt guard and motor
    b.box(g, (0, 1.32, -0.03), (0.22, 0.28, 0.46), 0.04)
    b.box(g, (0, 1.535, -0.09), (0.28, 0.13, 0.62), 0.045)
    b.box(d, (0, 1.465, -0.09), (0.27, 0.02, 0.6))
    b.tube("metal_grey", (0, 1.19, -0.34), (0, 1.46, -0.34), 0.11, sides=10, ch=0.012)
    for k in range(5):
        a = math.tau * (k + 0.5) / 10 + math.pi
        b.box(d, (math.cos(a) * 0.104, 1.32, -0.34 + math.sin(a) * 0.104), (0.018, 0.18, 0.018), rot=(0, -math.degrees(a), 0))
    b.box("metal_grey", (0, 1.33, -0.25), (0.12, 0.12, 0.08), 0.01)
    b.tube("steel", (0, 1.12, 0.13), (0, 1.24, 0.13), 0.04, sides=8)
    b.tube("steel", (0, 1.13, 0.13), (0, 1.03, 0.13), 0.034, 0.026, 8)
    b.tube(d, (0, 1.04, 0.13), (0, 0.97, 0.13), 0.03, 0.014, 7)
    b.tube("steel", (0, 0.98, 0.13), (0, 0.84, 0.13), 0.007, 0.003, 5)
    # Three-spoke feed handle
    roll(b, d, (0.13, 1.28, 0.05), 0.04, 0.07, "x", 8)
    for i in range(3):
        a = math.tau * i / 3 + 0.5
        tip = Vector((0.162, 1.28 + math.sin(a) * 0.16, 0.05 + math.cos(a) * 0.16))
        b.tube("steel", (0.155, 1.28, 0.05), tip, 0.011, sides=5)
        roll(b, "polymer", tip + Vector((0.016, 0, 0)), 0.02, 0.05, "x", 6)
    b.quad("paint_white", [(0.1135, 1.34, -0.1), (0.1135, 1.34, 0.02), (0.1135, 1.4, 0.02), (0.1135, 1.4, -0.1)], (1, 0, 0))
    b.box(d, (0, 1.36, 0.2), (0.12, 0.1, 0.014), 0.004)
    b.quad("rust", [(0.2135, 0.03, -0.2), (0.2135, 0.03, -0.05), (0.2135, 0.06, -0.05), (0.2135, 0.06, -0.2)], (1, 0, 0))


def hydraulic_press(m):
    b = m.body
    r_, d = "metal_red", "steel_dark"
    for s in (-1, 1):
        for z in (-0.055, 0.055):
            b.box(r_, (s * 0.52, 0.99, z), (0.1, 2.0, 0.035), 0.008)
        b.box(d, (s * 0.52, 0.02, 0), (0.2, 0.08, 0.74), 0.014)
        for k in (-1, 1):
            b.box(r_, (s * 0.52, 0.2, k * 0.17), (0.035, 0.34, 0.3), rot=(-k * 38, 0, 0))
        for k in range(6):
            roll(b, d, (s * 0.52, 0.55 + k * 0.2, 0), 0.02, 0.17, "z", 6)
        b.tube("steel", (s * 0.52, 0.76, 0.11), (s * 0.52, 0.76, -0.11), 0.026, sides=7)
    for z in (-0.075, 0.075):
        b.box(r_, (0, 1.91, z), (1.12, 0.15, 0.04), 0.01)
        b.box(r_, (0, 0.86, z), (1.02, 0.12, 0.036), 0.01)
        for s in (-1, 1):
            b.box("steel", (s * 0.52, 1.91, z * 1.3), (0.05, 0.05, 0.02), 0.006)
    b.box(d, (0, 1.84, 0), (0.2, 0.04, 0.22), 0.008)
    b.box("steel", (0, 0.935, 0), (0.5, 0.045, 0.22), 0.01)
    b.box(d, (0.05, 0.965, 0.02), (0.18, 0.024, 0.11), 0.005, rot=(0, 22, 0))
    # Jack, ram and return springs
    b.tube(d, (0, 1.78, 0), (0, 1.83, 0), 0.09, sides=9)
    b.tube("metal_yellow", (0, 1.45, 0), (0, 1.79, 0), 0.08, sides=9, ch=0.01)
    b.tube(d, (0, 1.43, 0), (0, 1.47, 0), 0.092, sides=9)
    b.tube("chrome", (0, 1.16, 0), (0, 1.44, 0), 0.042, sides=8, caps="")
    b.tube(d, (0, 1.12, 0), (0, 1.18, 0), 0.08, sides=9, ch=0.008)
    b.box(d, (0, 1.165, 0), (0.46, 0.03, 0.07), 0.006)
    for s in (-1, 1):
        for k in range(6):
            b.tube("steel", (s * (0.2 - k * 0.0), 1.18 + k * 0.11, 0), (s * 0.2, 1.18 + k * 0.11 + 0.06, 0), 0.02, sides=5)
        b.tube("steel", (s * 0.2, 1.17, 0), (s * 0.2, 1.88, 0), 0.009, sides=4)
    # Pump, lever, hose and gauge
    b.box(d, (0.66, 1.12, 0), (0.18, 0.22, 0.14), 0.018)
    b.tube("steel", (0.68, 1.2, 0), (0.68, 1.3, 0), 0.034, sides=7)
    b.tube("steel", (0.68, 1.28, 0), (0.93, 1.47, 0.05), 0.016, sides=5)
    b.tube("polymer", (0.92, 1.46, 0.05), (1.0, 1.52, 0.06), 0.024, sides=6)
    b.path("polymer", [(0.63, 1.2, 0.07), (0.44, 1.3, 0.11), (0.28, 1.6, 0.11), (0.06, 1.66, 0.05)], 0.012, 5)
    b.tube("steel", (0.68, 1.22, 0.04), (0.68, 1.4, 0.04), 0.01, sides=4)
    gauge(b, 0.68, 1.44, 0.05, 0.06)
    flat(b, "rust", -0.52, 0.45, 0.0765, 0.07, 0.26)


def conveyor_section(m):
    b = m.body
    L, hw, y = 3.0, 0.38, 0.86
    d = "steel_dark"
    b.box("rubber", (0, y + 0.03, 0), (L - 0.06, 0.018, 0.7))
    b.box("rubber", (0, y - 0.1, 0), (L - 0.06, 0.014, 0.7))
    for s in (-1, 1):
        roll(b, "rubber", (s * 1.47, y - 0.035, 0), 0.074, 0.7, "z", 10)
        roll(b, "steel", (s * 1.47, y - 0.035, 0), 0.05, 0.74, "z", 8)
        roll(b, d, (s * 1.47, y - 0.035, 0), 0.026, 0.84, "z", 6)
        b.box("metal_yellow", (0, y, s * hw), (L, 0.14, 0.04), 0.01)
        b.box(d, (0, y + 0.08, s * 0.365), (L, 0.022, 0.07), 0.005)
        for k in range(7):
            b.box("steel", (-1.28 + k * 0.43, y, s * 0.402), (0.03, 0.03, 0.012), skip="-z" if s > 0 else "+z")
    for k in range(5):
        roll(b, d, (-1.1 + k * 0.55, y - 0.04, 0), 0.04, 0.73, "z", 6)
    for x in (-1.2, 1.2):
        for s in (-1, 1):
            b.box(d, (x, 0.4, s * 0.385), (0.06, 0.8, 0.06), 0.008)
            b.box("steel", (x, 0.014, s * 0.385), (0.13, 0.028, 0.11), 0.004)
        b.box(d, (x, 0.26, 0), (0.04, 0.04, 0.76))
        b.tube(d, (x, 0.08, -hw), (x, 0.72, hw), 0.014, sides=4)
    for s in (-1, 1):
        b.box(d, (0, 0.26, s * hw), (2.4, 0.04, 0.036))
    # Drive motor and belt guard
    roll(b, "metal_blue", (1.02, 0.56, 0.5), 0.1, 0.22, "z", 9, 0.012)
    b.box("metal_blue", (1.02, 0.56, 0.405), (0.22, 0.22, 0.05), 0.012)
    b.box(d, (1.02, 0.4, 0.41), (0.2, 0.28, 0.03))
    with b.at((1.24, 0.69, 0.415), (0, 0, 31)):
        b.box("metal_yellow", (0, 0, 0), (0.6, 0.15, 0.05), 0.02)
    flat(b, "rust", -0.4, y - 0.03, 0.4035, 0.5, 0.04)
    with b.at((-0.72, y + 0.144, 0.04), (0, 12, 0)):
        b.box("cardboard", (0, 0, 0), (0.34, 0.21, 0.3), skip="-y")
        b.box("cardboard", (0, 0.1, 0), (0.06, 0.016, 0.302), skip="-y")


def compressor_unit(m):
    b = m.body
    r_, d = "metal_red", "steel_dark"
    roll(b, r_, (0, 0.4, 0), 0.25, 1.25, "x", 12, caps="")
    dome(b, r_, (0.625, 0.4, 0), 0.25, 0.115, "x", 12)
    dome(b, r_, (-0.625, 0.4, 0), 0.25, 0.115, "x", 12, -1)
    for x in (-0.45, 0.45):
        roll(b, d, (x, 0.4, 0), 0.256, 0.05, "x", 12)
        b.box(d, (x, 0.1, 0), (0.1, 0.2, 0.38), 0.014)
        b.box("steel", (x, 0.016, 0), (0.17, 0.032, 0.49), 0.006)
        b.box(d, (x, 0.63, 0), (0.08, 0.08, 0.36))
    b.tube("steel", (0.67, 0.22, 0), (0.67, 0.08, 0.02), 0.016, sides=5)
    b.box("brass", (0.67, 0.08, 0.02), (0.05, 0.036, 0.05), 0.006)
    # Deck, motor, belt guard and twin-cylinder pump
    b.box(d, (0, 0.665, 0), (0.95, 0.03, 0.42), 0.008)
    roll(b, "metal_grey", (-0.28, 0.8, -0.02), 0.115, 0.3, "x", 10, 0.012)
    b.box("metal_grey", (-0.28, 0.69, -0.02), (0.22, 0.05, 0.22), 0.008)
    for k in range(4):
        roll(b, d, (-0.37 + k * 0.06, 0.8, -0.02), 0.121, 0.02, "x", 10)
    b.box("metal_grey", (-0.28, 0.91, 0.02), (0.14, 0.06, 0.12), 0.01)
    b.box("metal_yellow", (0.0, 0.81, 0.17), (0.62, 0.26, 0.06), 0.028)
    b.box(d, (0, 0.81, 0.196), (0.52, 0.16, 0.014), 0.004, skip="-z")
    for k in range(4):
        b.box("metal_yellow", (-0.18 + k * 0.12, 0.81, 0.203), (0.03, 0.15, 0.008), skip="-z")
    b.box("metal_blue", (0.28, 0.75, -0.01), (0.24, 0.16, 0.24), 0.022)
    for z in (-0.07, 0.06):
        b.tube(d, (0.28, 0.82, z), (0.28, 1.03, z), 0.06, sides=8)
        for k in range(4):
            b.box("steel", (0.28, 0.86 + k * 0.045, z), (0.16, 0.018, 0.125))
        b.box("metal_grey", (0.28, 1.05, z), (0.14, 0.04, 0.124), 0.008)
    b.path("steel", [(0.3, 1.04, -0.1), (0.48, 1.05, -0.12), (0.55, 0.62, -0.12)], 0.014, 5)
    b.tube(d, (0.28, 1.06, 0.06), (0.28, 1.11, 0.06), 0.05, sides=8)
    b.tube("steel", (0.56, 0.57, 0.14), (0.56, 0.77, 0.14), 0.014, sides=5)
    gauge(b, 0.56, 0.8, 0.14, 0.05)
    with b.at((-0.2, 0.23, 0.188), (45, 0, 0)):
        flat(b, "rust", 0, 0, 0.004, 0.3, 0.05)


# ---------------------------------------------------------------- tanks and pipes

def chemical_tank(m):
    b = m.body
    r, base, body = 0.8, 0.28, 1.72
    d = "steel_dark"
    b.box(d, (0, 0.05, 0), (1.9, 0.1, 1.9), 0.02)
    for s in (-1, 1):
        b.box("metal_yellow", (s * 0.74, 0.17, 0), (0.12, 0.16, 1.82), 0.014)
        b.box("metal_yellow", (0, 0.17, s * 0.74), (1.4, 0.14, 0.11), 0.014)
    b.tube("plastic_grey", (0, 0.2, 0), (0, 0.3, 0), r * 0.9, r, 16)
    b.tube("plastic_white", (0, 0.3, 0), (0, 2.0, 0), r, sides=16, caps="")
    dome(b, "plastic_white", (0, 2.0, 0), r, 0.36, "y", 16)
    for y in (0.7, 1.26, 1.82):
        b.tube(d, (0, y - 0.03, 0), (0, y + 0.03, 0), r + 0.014, sides=16, caps="ab")
    n = r * math.cos(math.pi / 16)
    p = m.body
    with p.at((0, 1.26, 0.82), (0, 0, 0)):
        with p.at((0, 0, 0), (0, 0, 45)):
            p.box("warning_yellow", (0, 0, 0), (0.42, 0.42, 0.06), 0.008)
        p.box("warning_stripe", (0, 0.05, 0.032), (0.07, 0.2, 0.01), skip="-z")
        p.box("warning_stripe", (0, -0.11, 0.032), (0.07, 0.06, 0.01), skip="-z")
    # Hatch with clamps, vent pipe
    b.tube("steel", (0, 2.3, 0), (0, 2.39, 0), 0.25, sides=10, ch=0.01)
    b.tube(d, (0, 2.38, 0), (0, 2.43, 0), 0.2, 0.18, 10)
    for k in range(6):
        a = math.tau * k / 6
        b.box("steel", (math.cos(a) * 0.22, 2.395, math.sin(a) * 0.22), (0.06, 0.04, 0.04), rot=(0, -math.degrees(a), 0))
    b.path("steel", [(0.45, 2.2, 0), (0.45, 2.42, 0), (0.45, 2.42, 0.18)], 0.034, 7)
    # Ladder
    lx, lz = -0.42, 0.86
    for s in (-1, 1):
        b.tube(d, (lx + s * 0.2, 0.1, lz), (lx + s * 0.2, 2.25, lz), 0.018, sides=5)
        for y in (0.7, 1.26, 1.82):
            b.box(d, (lx + s * 0.2, y, lz - 0.12), (0.026, 0.026, 0.26))
    for k in range(11):
        b.tube(d, (lx - 0.2, 0.34 + k * 0.18, lz), (lx + 0.2, 0.34 + k * 0.18, lz), 0.014, sides=4, caps="")
    # Outlet and valve
    b.tube("steel", (0.46, 0.42, 0.5), (0.7, 0.42, 0.84), 0.045, sides=8)
    b.tube(d, (0.575, 0.42, 0.665), (0.595, 0.42, 0.69), 0.08, sides=9)
    b.tube("steel", (0.64, 0.42, 0.755), (0.64, 0.52, 0.755), 0.016, sides=5)
    b.tube("metal_red", (0.64, 0.5, 0.755), (0.64, 0.525, 0.755), 0.06, sides=8, ch=0.005)


def pipe_section(m):
    b = m.body
    y, d = 0.62, "steel_dark"
    roll(b, "metal_grey", (0, y, 0), 0.22, 2.96, "x", 12, caps="")
    for x in (-1.5, 0.0, 1.5):
        flange(b, (x, y, 0), 0.29, 0.05, "x", d, 8, 12)
    for s in (-1, 1):
        disc(b, "steel_dark", (s * 1.5285, y, 0), 0.2, "x", 12, s)
    for x in (-0.82, 0.82):
        roll(b, d, (x, y, 0), 0.23, 0.09, "x", 12)
        b.box(d, (x, 0.2, 0), (0.11, 0.4, 0.34), 0.012)
        b.box("steel", (x, 0.02, 0), (0.24, 0.04, 0.57), 0.008)
        b.box(d, (x, 0.4, 0), (0.18, 0.06, 0.46), 0.01)
        for s in (-1, 1):
            b.box("steel", (x, 0.045, s * 0.23), (0.04, 0.04, 0.04), 0.005)
    roll(b, "warning_yellow", (-0.45, y, 0), 0.224, 0.12, "x", 12, caps="")
    n = 0.22 * math.cos(math.pi / 12)
    with b.at((0.4, y, 0), (-15, 0, 0)):
        flat(b, "paint_white", 0, 0, n + 0.0035, 0.4, 0.09)
    with b.at((-0.16, y, 0), (15, 0, 0)):
        flat(b, "rust", 0, 0, n + 0.0035, 0.16, 0.09)


def valve_assembly(m):
    b = m.body
    y, d, c = 0.34, "steel_dark", "metal_blue"
    for s in (-1, 1):
        roll(b, "metal_grey", (s * 0.61, y, 0), 0.11, 0.7, "x", 10)
        for x in (0.26, 0.965):
            flange(b, (s * x, y, 0), 0.185, 0.045, "x", d, 6, 10)
        b.box(d, (s * 0.36, 0.08, 0), (0.06, 0.16, 0.26), 0.01)
        b.box("steel", (s * 0.36, 0.013, 0), (0.15, 0.026, 0.35), 0.005)
        b.box(d, (s * 0.36, 0.2, 0), (0.06, 0.12, 0.12), 0.01)
    roll(b, c, (0, y, 0), 0.165, 0.5, "x", 10, 0.02)
    b.tube(c, (0, y, 0), (0, y + 0.3, 0), 0.185, 0.12, 10)
    flange(b, (0, y + 0.31, 0), 0.15, 0.04, "y", d, 6, 10)
    b.tube(c, (0, y + 0.33, 0), (0, y + 0.47, 0), 0.09, 0.055, 8)
    for s in (-1, 1):
        b.tube(c, (s * 0.11, y + 0.33, 0), (s * 0.07, y + 0.54, 0), 0.022, 0.018, 5)
    b.box(c, (0, y + 0.54, 0), (0.18, 0.04, 0.06), 0.008)
    b.tube("chrome", (0, y + 0.46, 0), (0, y + 0.72, 0), 0.02, sides=7)
    handwheel(b, (0, y + 0.65, 0), 0.17, "y", "metal_red", "metal_red", 10, None)
    with b.at((0.1, y, 0), (36, 0, 0)):
        flat(b, "rust", 0, 0, 0.1615, 0.2, 0.06)
    with b.at((0.6, y, 0), (-18, 0, 0)):
        flat(b, "paint_white", 0, 0, 0.1085, 0.3, 0.05)


def pressure_vessel(m):
    b = m.body
    r, bot, body = 0.42, 0.46, 0.92
    c, d = "plaster_green", "steel_dark"
    b.tube(c, (0, bot, 0), (0, bot + body, 0), r, sides=14, caps="")
    dome(b, c, (0, bot + body, 0), r, 0.25, "y", 14)
    dome(b, c, (0, bot, 0), r, 0.23, "y", 14, -1)
    for y in (bot, bot + body / 2, bot + body):
        b.tube(d, (0, y - 0.02, 0), (0, y + 0.02, 0), r + 0.01, sides=14, caps="ab")
    for i in range(3):
        a = math.tau * i / 3 + math.pi / 2
        v = Vector((math.cos(a), 0, math.sin(a)))
        b.tube(d, v * (r - 0.05) + Vector((0, bot + 0.12, 0)), v * (r + 0.02) + Vector((0, 0.02, 0)), 0.042, sides=6)
        b.box("steel", v * (r + 0.0) + Vector((0, 0.012, 0)), (0.16, 0.024, 0.16), 0.004)
        b.box(d, v * (r - 0.01) + Vector((0, bot + 0.1, 0)), (0.12, 0.18, 0.1), 0.01, rot=(0, -math.degrees(a), 0))
    # Bolted manway
    my = bot + body * 0.55
    b.tube(d, (0, my, r - 0.06), (0, my, r + 0.08), 0.2, sides=10)
    flange(b, (0, my, r + 0.07), 0.24, 0.04, "z", "metal_grey", 8, 12)
    roll(b, c, (0, my, r + 0.1), 0.16, 0.04, "z", 10, 0.01)
    b.path("steel", [(-0.09, my, r + 0.11), (-0.08, my, r + 0.15), (0.08, my, r + 0.15), (0.09, my, r + 0.11)], 0.014, 5)
    # Relief valve and gauge on top
    ty = bot + body
    b.tube("steel", (0, ty + 0.2, 0), (0, ty + 0.32, 0), 0.034, sides=7)
    flange(b, (0, ty + 0.31, 0), 0.075, 0.024, "y", d, 4, 8)
    b.tube("brass", (0, ty + 0.32, 0), (0, ty + 0.4, 0), 0.03, 0.022, 7)
    b.tube("brass", (0, ty + 0.37, 0), (0.09, ty + 0.37, 0), 0.018, sides=6)
    b.tube("steel", (-0.12, ty + 0.15, 0.1), (-0.17, ty + 0.32, 0.14), 0.016, sides=5)
    gauge(b, -0.17, ty + 0.33, 0.15, 0.065)
    b.tube("steel", (r - 0.06, bot + 0.16, 0.16), (r + 0.16, bot + 0.16, 0.16), 0.032, sides=7)
    flange(b, (r + 0.15, bot + 0.16, 0.16), 0.07, 0.028, "x", d, 4, 8)
    a = math.radians(90 - 360 / 14)
    with b.at((0, bot + body * 0.27, 0), (0, 360 / 14, 0)):
        flat(b, "warning_yellow", 0, 0, r * math.cos(math.pi / 14) + 0.004, 0.16, 0.11)
    with b.at((0, bot + 0.07, 0), (0, -360 / 14 * 1, 0)):
        flat(b, "rust", 0, 0, r * math.cos(math.pi / 14) + 0.004, 0.16, 0.06)


def plastic_chemical_barrel(m):
    b = m.body
    c, r, n = "plastic_blue", 0.29, 12
    b.tube(c, (0, 0, 0), (0, 0.03, 0), r * 0.92, r, n, caps="a")
    ys = [(0.03, r), (0.29, r), (0.32, r + 0.016), (0.35, r), (0.59, r), (0.62, r + 0.016), (0.65, r), (0.88, r), (0.91, r * 0.92)]
    for (y0, r0), (y1, r1) in zip(ys, ys[1:]):
        b.tube(c, (0, y0, 0), (0, y1, 0), r0, r1, n, caps="")
    b.tube(c, (0, 0.905, 0), (0, 0.94, 0), r + 0.01, sides=n, ch=0.008, caps="a")
    for i in range(n):      # rim round a sunken top
        at = frame_axis((0, 0, 0), "y")
        a0, a1 = (i + 0.5) * math.tau / n, (i + 1.5) * math.tau / n
        o0, o1, q0, q1 = at(a0, r + 0.002, 0.94), at(a1, r + 0.002, 0.94), at(a0, r - 0.03, 0.94), at(a1, r - 0.03, 0.94)
        b.quad(c, [o0, o1, q1, q0], (0, 1, 0), 0.8)
        b.quad("plastic_grey", [q0, q1, q1 - Vector((0, 0.016, 0)), q0 - Vector((0, 0.016, 0))], -(q0 + q1 - Vector((0, 1.88, 0))))
    disc_pts = [frame_axis((0, 0.924, 0), "y")((i + 0.5) * math.tau / n, r - 0.03) for i in range(n)]
    b.quad("plastic_grey", disc_pts, (0, 1, 0))
    for x, z in ((0.14, 0.06), (-0.15, -0.06)):
        b.tube("plastic_white", (x, 0.92, z), (x, 0.952, z), 0.044, sides=7, ch=0.005, caps="b")
        b.box("plastic_grey", (x, 0.952, z), (0.06, 0.014, 0.016), skip="-y")
    z = r * math.cos(math.pi / n) + 0.0035
    with b.at((0, 0, 0), (0, 0, 0)):
        flat(b, "paper", 0, 0.47, z, 0.14, 0.16)
        b.quad("warning_yellow", [(0, 0.43, z + 0.0035), (0.05, 0.48, z + 0.0035), (0, 0.53, z + 0.0035), (-0.05, 0.48, z + 0.0035)], (0, 0, 1))
    with b.at((0, 0, 0), (0, 30, 0)):
        b.quad("stain", [(-0.02, 0.68, z), (0.03, 0.66, z), (0.05, 0.86, z), (-0.04, 0.86, z)], (0, 0, 1))


def propane_cylinder(m):
    b = m.body
    r, c, d = 0.158, "plastic_white", "steel_dark"
    b.tube("metal_grey", (0, 0, 0), (0, 0.13, 0), r * 0.9, r * 0.86, 10)
    for k in range(3):
        a = math.tau * k / 3 + math.pi / 2
        b.box(d, (math.cos(a) * r * 0.86, 0.06, math.sin(a) * r * 0.86), (0.012, 0.05, 0.07), rot=(0, -math.degrees(a), 0))
    dome(b, c, (0, 0.2, 0), r, 0.11, "y", 12, -1)
    b.tube(c, (0, 0.2, 0), (0, 0.58, 0), r, sides=12, caps="")
    dome(b, c, (0, 0.58, 0), r, 0.1, "y", 12)
    b.tube(d, (0, 0.38, 0), (0, 0.4, 0), r + 0.004, sides=12)
    # Collar, open at the front
    n, at = 10, frame_axis((0, 0, 0), "y")
    for i in range(n):
        a0, a1 = i * math.tau / n, (i + 1) * math.tau / n
        mid = (a0 + a1) / 2
        top = 0.67 if abs(mid - math.pi / 2) < 0.5 else 0.735
        o = Vector((math.cos(mid), 0, math.sin(mid)))
        p0, p1 = at(a0, 0.105, 0.62), at(a1, 0.105, 0.62)
        q0, q1 = at(a0, 0.1, top), at(a1, 0.1, top)
        b.quad("metal_grey", [p0, p1, q1, q0], o)
        i0, i1 = at(a0, 0.09, top), at(a1, 0.09, top)
        b.quad("metal_grey", [q0, q1, i1, i0], (0, 1, 0), 1.0)
        b.quad(d, [at(a0, 0.092, 0.62), at(a1, 0.092, 0.62), i1, i0], -o)
    b.tube("brass", (0, 0.65, 0), (0, 0.72, 0), 0.028, sides=7)
    b.tube("metal_red", (0, 0.715, 0), (0, 0.74, 0), 0.046, sides=8, ch=0.004)
    b.tube("brass", (0, 0.68, 0), (0.055, 0.68, 0.04), 0.016, 0.013, 5)
    with b.at((0, 0, 0), (0, 30, 0)):
        flat(b, "rust", 0, 0.24, r * math.cos(math.pi / 12) + 0.0035, 0.07, 0.06)


# ---------------------------------------------------------------- electrics

def control_console(m):
    b = m.body
    w, g, d = 1.5, "metal_grey", "steel_dark"
    b.extrude(g, [(-0.4, 0.08), (0.4, 0.08), (0.42, 0.9), (0.14, 1.26), (-0.1, 1.42), (-0.4, 1.42)], w - 0.04, "x", 0.012)
    for s in (-1, 1):
        with b.at((s * (w / 2 - 0.012), 0, 0)):
            b.extrude("metal_blue", [(-0.41, 0.08), (0.41, 0.08), (0.435, 0.91), (0.15, 1.275), (-0.095, 1.435), (-0.41, 1.435)], 0.028, "x", 0.006)
    b.box(d, (0, 0.04, 0), (1.54, 0.08, 0.76), 0.01)
    b.box(d, (0, 1.43, -0.25), (1.5, 0.03, 0.3), 0.008)
    for s in (-1, 1):
        p = m.part("Door" + ("L" if s < 0 else "R"), (s * 0.7, 0.5, 0.41)).swing((0, 1, 0), s * 100)
        with p.at((s * 0.355, 0.48, 0.414), (-1.4, 0, 0)):
            p.box(g, (0, 0, 0), (0.68, 0.72, 0.022), 0.006)
            p.box("steel", (-s * 0.28, 0.02, 0.016), (0.026, 0.14, 0.024), 0.005)
            for k in range(5):
                p.box(d, (0, -0.28 + k * 0.045, 0.011), (0.4, 0.02, 0.008), skip="-z")
            if s < 0:
                flat(p, "rust", 0.1, -0.33, 0.0145, 0.4, 0.04)
    with b.at((0, 0.48, 0.404), (-1.4, 0, 0)):
        b.box(d, (0, 0, 0), (1.36, 0.7, 0.006), skip="-z")
    # Sloped desk
    with b.at((0, 1.083, 0.283), (-52.1, 0, 0)):
        b.box(d, (0, 0, 0.0), (1.4, 0.42, 0.014), skip="-z")
        b.box("polymer", (-0.42, 0.02, 0.01), (0.5, 0.34, 0.018), 0.006, skip="-z +z")
        screen(b, "polymer", "screen", -0.42, 0.02, 0.0185, 0.488, 0.328, 0.03, 0.004)
        for k in range(4):
            flat(b, "light_green", -0.56 + k * 0.09, -0.05 + k * 0.03, 0.0185, 0.06, 0.016)
        for r in range(2):
            for c in range(4):
                mat = "plastic_green" if c == 0 else ("plastic_red" if c == 3 else "plastic_yellow")
                x, y = 0.02 + c * 0.11, 0.09 - r * 0.14
                roll(b, "steel", (x, y, 0.01), 0.038, 0.016, "z", 7)
                roll(b, mat, (x, y, 0.022), 0.027, 0.022, "z", 6)
        roll(b, "metal_yellow", (0.58, 0.0, 0.012), 0.085, 0.02, "z", 10)
        roll(b, "metal_red", (0.58, 0.0, 0.032), 0.055, 0.04, "z", 8, 0.01)
    with b.at((0, 1.345, 0.028), (-33.7, 0, 0)):
        for i in range(4):
            gauge(b, -0.5 + i * 0.33, 0, 0.012, 0.062)
    # Stack light and conduit
    b.tube("steel", (0.62, 1.43, -0.25), (0.62, 1.57, -0.25), 0.014, sides=5)
    for k, mat in enumerate(("light_red", "light_amber", "light_green")):
        b.tube(mat, (0.62, 1.56 + k * 0.055, -0.25), (0.62, 1.612 + k * 0.055, -0.25), 0.038, sides=8)
    b.tube("steel", (-0.6, 1.43, -0.34), (-0.6, 1.75, -0.34), 0.028, sides=7)


def industrial_fan(m):
    b = m.body
    c, r, n = Vector((0, 0.82, 0)), 0.6, 16
    d = "steel_dark"
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        o = Vector((math.cos((a0 + a1) / 2), math.sin((a0 + a1) / 2), 0))
        def p(a, rad, z):
            return c + Vector((math.cos(a) * rad, math.sin(a) * rad, z))
        b.quad("metal_grey", [p(a0, r, -0.14), p(a1, r, -0.14), p(a1, r, 0.14), p(a0, r, 0.14)], o)
        b.quad(d, [p(a0, r - 0.015, -0.14), p(a1, r - 0.015, -0.14), p(a1, r - 0.015, 0.14), p(a0, r - 0.015, 0.14)], -o)
    for z in (-0.14, 0.14):
        hoopy(b, d, c + Vector((0, 0, z)), r, 0.02, "z", n)
        for gr in (0.17, 0.31, 0.45):
            hoopy(b, "steel", c + Vector((0, 0, z * 1.05)), gr, 0.007, "z", 12, 3)
        for k in range(4):
            t = math.tau * k / 8
            v = Vector((math.cos(t) * r, math.sin(t) * r, 0))
            b.tube("steel", c - v + Vector((0, 0, z)), c + v + Vector((0, 0, z)), 0.008, sides=4)
    # Rotor
    roll(b, "polymer", c + Vector((0, 0, -0.04)), 0.14, 0.19, "z", 9, 0.02)
    roll(b, "steel", c + Vector((0, 0, 0.07)), 0.06, 0.06, "z", 7)
    for i in range(5):
        with b.at(c + Vector((0, 0, 0.02)), (0, 0, 72 * i + 12)):
            with b.at((0.32, 0, 0), (28, 0, 0)):
                b.extrude("metal_galv", [(-0.2, -0.05), (0.14, -0.14), (0.23, -0.08), (0.23, 0.1), (-0.2, 0.05)], 0.016, "z")
    # Yoke on a wheeled base
    for s in (-1, 1):
        x = s * 0.65
        b.box("metal_yellow", (x, 0.5, 0), (0.06, 0.92, 0.09), 0.012)
        roll(b, d, c + Vector((s * 0.63, 0, 0)), 0.055, 0.1, "x", 8)
        roll(b, "polymer", c + Vector((s * 0.695, 0, 0)), 0.045, 0.05, "x", 6)
        tyre(b, (x, 0.085, -0.34), 0.085, 0.05)
        b.box(d, (x, 0.07, 0.04), (0.075, 0.05, 0.9), 0.008)
        b.box("rubber", (x, 0.025, 0.44), (0.08, 0.05, 0.1), 0.006)
    b.box("metal_yellow", (0, 0.08, 0.05), (1.28, 0.06, 0.08), 0.012)
    b.tube("steel", (-0.65, 0.48, -0.04), (-0.65, 0.5, -0.44), 0.015, sides=5)
    b.tube("steel", (0.65, 0.48, -0.04), (0.65, 0.5, -0.44), 0.015, sides=5)
    b.tube("polymer", (-0.65, 0.5, -0.44), (0.65, 0.5, -0.44), 0.02, sides=5)
    b.path("polymer", [(-0.69, 0.08, 0.2), (-0.69, 0.26, 0.16), (-0.69, 0.46, 0.04)], 0.014, 4)


def crane_hook(m):
    b = m.body
    y_, d = "metal_yellow", "steel_dark"
    hook(b, y_, (0, 0.175, 0), 0.125, 0.052)
    b.tube(d, (0, 0.36, 0), (0, 0.5, 0), 0.056, sides=8)
    b.tube("steel", (0, 0.49, 0), (0, 0.56, 0), 0.08, sides=9, ch=0.008)
    for z in (-0.09, 0.09):
        with b.at((0, 0.56, z)):
            b.extrude(y_, [(-0.2, 0.0), (0.2, 0.0), (0.255, 0.08), (0.255, 0.26), (0.15, 0.36), (-0.15, 0.36), (-0.255, 0.26), (-0.255, 0.08)], 0.036, "z", 0.008)
        o = 0.02 if z > 0 else -0.02
        roll(b, "steel", (0, 0.77, z + o), 0.055, 0.02, "z", 6)
        for x in (-0.12, 0.12):
            roll(b, d, (x, 0.77, z + o), 0.03, 0.014, "z", 6)
        for k in range(4):
            roll(b, d, (-0.15 + k * 0.1, 0.6, z + o), 0.014, 0.012, "z", 5)
    for x in (-0.115, 0.115):
        roll(b, d, (x, 0.77, 0.025), 0.135, 0.03, "z", 12)
        roll(b, d, (x, 0.77, -0.025), 0.135, 0.03, "z", 12)
        roll(b, "steel", (x, 0.77, 0), 0.1, 0.1, "z", 8)
        b.tube("polymer", (x * 1.6, 0.8, 0), (x * 1.6, 1.21, 0), 0.02, sides=6)
    for x in (-0.2, 0.2):
        roll(b, d, (x, 0.62, 0), 0.018, 0.16, "z", 6)
    b.box(y_, (0, 0.58, 0), (0.22, 0.05, 0.15), 0.01)
    flat(b, "rust", 0.17, 0.63, 0.1115, 0.08, 0.03)


def chain_assembly(m):
    b = m.body
    y_, d = "metal_yellow", "steel_dark"
    hook(b, y_, (0, 0.11, 0), 0.07, 0.03)
    b.tube(d, (0, 0.22, 0), (0, 0.31, 0), 0.034, sides=7)
    n = 25
    for i in range(n):      # load chain: pairs of bars, turned a quarter each time
        y = 0.31 + (i + 0.5) * 1.41 / n
        for s in (-1, 1):
            o = (s * 0.018, 0) if i % 2 else (0, s * 0.018)
            b.box("steel", (o[0], y, o[1]), (0.014, 0.076, 0.014))
        sz = (0.046, 0.014, 0.014) if i % 2 else (0.014, 0.014, 0.046)
        b.box("steel", (0, y + 0.031, 0), sz)
    for x, y0, k in ((0.17, 0.82, 20), (0.265, 0.82, 22)):      # hand chain
        for i in range(k):
            y = y0 + (i + 0.5) * (1.74 - y0) / k
            b.box(d, (x, y, 0.03), (0.022, 0.05, 0.009) if i % 2 else (0.009, 0.05, 0.022))
    pts = [(0.2175 - math.cos(a) * 0.0475, 0.82 - math.sin(a) * 0.06, 0.03) for a in (math.pi * k / 4 for k in range(5))]
    for p, q in zip(pts, pts[1:]):
        b.tube(d, p, q, 0.008, sides=4)
    # Hoist body with its chain wheel
    b.box(y_, (0, 1.82, 0), (0.24, 0.24, 0.2), 0.045)
    roll(b, y_, (0.11, 1.82, 0), 0.13, 0.06, "x", 10, 0.012)
    roll(b, d, (0.17, 1.82, 0), 0.155, 0.02, "x", 12)
    roll(b, d, (0.2, 1.82, 0), 0.13, 0.05, "x", 10)
    roll(b, d, (0.23, 1.82, 0), 0.155, 0.02, "x", 12)
    roll(b, "steel", (0.24, 1.82, 0), 0.05, 0.03, "x", 7)
    b.box(d, (0.265, 1.74, 0.03), (0.022, 0.06, 0.03))
    for k in range(3):
        b.box(d, (-0.117, 1.745 + k * 0.075, 0), (0.014, 0.04, 0.13), skip="+x")
    b.tube(d, (0, 1.92, 0), (0, 1.99, 0), 0.034, sides=7)
    hoopy(b, "steel", (0, 2.0, 0), 0.04, 0.012, "z", 8, 5)
    flat(b, "rust", 0.0, 1.76, 0.1035, 0.1, 0.05)


def junction_panel(m):
    m.anchors = "wall"
    b = m.body
    g, d = "metal_grey", "steel_dark"
    b.shell(g, "metal_white", (0, 0.5, 0.08), (0.72, 1.0, 0.16), "+z", 0.022, 0.006, 0.135)
    for r in range(3):
        y = 0.76 - r * 0.21
        b.box("steel", (0, y, 0.034), (0.6, 0.05, 0.024), skip="-z")
        b.box(d, (0, y, 0.04), (0.6, 0.02, 0.02), skip="-z")
        for c in range(8):
            x = -0.245 + c * 0.07
            b.box("polymer", (x, y, 0.065), (0.06, 0.13, 0.05), 0.006)
            trip = (c + r * 2) % 7 == 3
            b.box("plastic_red" if trip else "plastic_white", (x, y + (-0.014 if trip else 0.014), 0.095), (0.026, 0.034, 0.02), skip="-z")
    for i, mat in enumerate(("plastic_red", "polymer", "plastic_blue", "plastic_yellow", "plastic_green")):
        x = -0.2 + i * 0.1
        b.path(mat, [(x * 0.3, 0.02, 0.08), (x, 0.16, 0.09), (x + 0.02, 0.28, 0.07)], 0.013, 5)
    b.tube(d, (0, 0.0, 0.08), (0, 0.04, 0.08), 0.08, sides=8)
    b.tube("steel", (0, 0.01, 0.08), (0, -0.12, 0.08), 0.06, sides=8)
    # The door already hangs open; opening it further lays it back
    p = m.part("Door", (-0.36, 0.5, 0.16)).swing((0, 1, 0), -50)
    with p.at((-0.36, 0.5, 0.16), (0, -112, 0)):
        p.box(g, (0.35, 0, 0), (0.7, 0.98, 0.02), 0.006)
        p.box(g, (0.35, 0, 0.012), (0.56, 0.84, 0.012), 0.005, skip="-z")
        p.box("metal_white", (0.35, 0.14, -0.012), (0.42, 0.5, 0.008), skip="+z")
        p.box(d, (0.63, 0, 0.018), (0.05, 0.13, 0.026), 0.005)
        flat(p, "rust", 0.35, -0.45, 0.0135, 0.4, 0.04)
    for y in (0.2, 0.8):
        b.tube("steel", (-0.36, y - 0.04, 0.16), (-0.36, y + 0.04, 0.16), 0.015, sides=6)


def portable_generator(m):
    b = m.body
    f, r_, d = "metal_black", "metal_red", "steel_dark"
    for s in (-1, 1):
        z = s * 0.26
        for y in (0.1, 0.595):
            b.tube(f, (-0.395, y, z), (0.395, y, z), 0.02, sides=6)
        for x in (-0.38, 0.38):
            b.tube(f, (x, 0.1, z), (x, 0.595, z), 0.02, sides=6, caps="")
        tyre(b, (-0.34, 0.1, s * 0.34), 0.1, 0.06, "z")
        b.box("rubber", (0.34, 0.04, z), (0.07, 0.08, 0.06), 0.008)
        b.tube(f, (0.38, 0.5, s * 0.2), (0.56, 0.56, s * 0.2), 0.017, sides=5)
        b.tube("rubber", (0.56, 0.56, s * 0.12), (0.56, 0.56, s * 0.22), 0.024, sides=6)
    b.tube(f, (0.56, 0.56, -0.12), (0.56, 0.56, 0.12), 0.016, sides=5)
    b.tube(d, (-0.34, 0.1, -0.31), (-0.34, 0.1, 0.31), 0.016, sides=5)
    for x in (-0.38, 0.38):
        for y in (0.1, 0.5 if x > 0 else 0.595):
            b.tube(f, (x, y, -0.26), (x, y, 0.26), 0.018, sides=5, caps="")
    b.box(d, (0, 0.12, 0), (0.76, 0.03, 0.4), 0.006)
    b.box(r_, (0, 0.505, 0), (0.64, 0.16, 0.44), 0.055)
    b.tube("polymer", (0.12, 0.575, 0), (0.12, 0.618, 0), 0.055, sides=9, ch=0.006)
    b.tube("paper", (-0.14, 0.58, 0.05), (-0.14, 0.59, 0.05), 0.03, sides=8)
    # Engine
    b.box(d, (0.14, 0.27, 0), (0.24, 0.28, 0.26), 0.03)
    for k in range(4):
        b.box("metal_grey", (0.14, 0.19 + k * 0.05, 0.0), (0.27, 0.018, 0.29))
    roll(b, r_, (0.14, 0.26, 0.15), 0.105, 0.06, "z", 10, 0.012)
    b.box("polymer", (0.14, 0.26, 0.182), (0.08, 0.026, 0.024), 0.005)
    b.box("polymer", (0.3, 0.33, 0.06), (0.1, 0.13, 0.15), 0.018)
    roll(b, "steel", (0.31, 0.19, -0.12), 0.06, 0.15, "x", 8, 0.01)
    b.tube(d, (0.38, 0.19, -0.12), (0.43, 0.19, -0.12), 0.02, sides=5)
    # Alternator and outlet panel
    roll(b, "metal_grey", (-0.16, 0.27, 0), 0.135, 0.3, "x", 10)
    roll(b, r_, (-0.31, 0.27, 0), 0.14, 0.03, "x", 10)
    b.box("polymer", (-0.17, 0.28, 0.145), (0.28, 0.2, 0.03), 0.008)
    for x in (-0.24, -0.1):
        roll(b, "plastic_grey", (x, 0.3, 0.162), 0.034, 0.014, "z", 8)
    b.box("plastic_red", (-0.17, 0.215, 0.163), (0.06, 0.028, 0.018), 0.004, skip="-z")


def cable_spool(m):
    b = m.body
    c = Vector((0, 0.545, 0))
    for s in (-1, 1):
        o = c + Vector((0, 0, s * 0.3))
        roll(b, "wood", o, 0.545, 0.05, "z", 14, 0.012)
        for k in range(5):
            h = 2 * math.sqrt(0.5 ** 2 - (-0.4 + k * 0.2) ** 2) * 0.94
            b.box("wood_dark", o + Vector((-0.4 + k * 0.2, 0, s * 0.024)), (0.014, h, 0.008), skip="-z" if s > 0 else "+z")
        roll(b, "steel_dark", o + Vector((0, 0, s * 0.026)), 0.11, 0.02, "z", 9)
        roll(b, "polymer", o + Vector((0, 0, s * 0.034)), 0.055, 0.012, "z", 8)
        for i in range(6):
            a = math.tau * i / 6
            roll(b, "steel", o + Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, s * 0.026)), 0.02, 0.016, "z", 5)
    for k in range(7):
        roll(b, "rubber", c + Vector((0, 0, -0.24 + k * 0.08)), 0.43 + (0.016 if k % 2 == 0 else 0), 0.082, "z", 12)
    b.path("rubber", [(0.38, 0.72, 0.18), (0.6, 0.36, 0.25), (0.72, 0.1, 0.33), (0.86, 0.03, 0.4), (1.12, 0.03, 0.34)], 0.028, 6)
    roll(b, "brass", (1.13, 0.03, 0.337), 0.018, 0.04, "x", 6)
    for s in (-1, 1):
        b.box("wood_dark", (s * 0.4, 0.06, 0), (0.12, 0.12, 0.5), 0.0, rot=(0, 0, s * 20))


def cable_bundle(m):
    b = m.body
    t = 0.026
    for k in range(5):
        hoopy(b, "rubber", (0, 0.028 + k * 0.036, 0), 0.2 + (0.014 if k % 2 == 0 else -0.012), t, "y", 11, 5)
    for k in range(3):
        hoopy(b, "polymer", (0, 0.05 + k * 0.05, 0), 0.15, t * 0.85, "y", 9, 4)
    for a in (0.5, 3.7):
        with b.at((math.cos(a) * 0.18, 0.1, math.sin(a) * 0.18), (0, -math.degrees(a), 0)):
            b.box("plastic_red", (0, 0, 0), (0.12, 0.2, 0.07), 0.014)
    b.path("rubber", [(0.2, 0.17, 0.06), (0.36, 0.17, 0.2), (0.5, 0.027, 0.26)], t, 5)
    b.tube("brass", (0.49, 0.027, 0.255), (0.54, 0.02, 0.28), 0.015, sides=5)
    b.tube("rubber", (-0.18, 0.03, -0.12), (-0.42, 0.026, -0.26), t, sides=5)
    b.box("steel", (-0.445, 0.03, -0.28), (0.075, 0.05, 0.06), 0.008, rot=(0, 30, 0))


def water_pump(m):
    b = m.body
    y, d, c = 0.34, "steel_dark", "metal_blue"
    b.box(d, (0, 0.03, 0), (1.3, 0.06, 0.47), 0.012)
    for k in range(3):
        b.box("steel", (-0.5 + k * 0.5, 0.066, 0.19), (0.05, 0.026, 0.05), 0.006)
    roll(b, "metal_grey", (-0.3, y, 0), 0.19, 0.5, "x", 12)
    for k in range(7):
        roll(b, d, (-0.5 + k * 0.066, y, 0), 0.2, 0.02, "x", 12)
    dome(b, "metal_grey", (-0.55, y, 0), 0.18, 0.09, "x", 12, -1)
    b.box(d, (-0.3, 0.11, 0), (0.36, 0.1, 0.34), 0.012)
    b.box("metal_grey", (-0.26, y + 0.2, 0.05), (0.15, 0.11, 0.15), 0.014)
    b.path("steel", [(-0.26, y + 0.2, 0.12), (-0.26, y + 0.14, 0.235), (-0.26, 0.06, 0.2)], 0.014, 5)
    b.box("metal_yellow", (0.05, y, 0), (0.22, 0.22, 0.22), 0.04)
    b.box(d, (0.05, 0.14, 0), (0.1, 0.16, 0.12))
    for k in range(3):
        b.box(d, (-0.005 + k * 0.055, y, 0.11), (0.026, 0.12, 0.008), skip="-z")
    # Volute casing with suction and discharge
    roll(b, c, (0.3, y, 0), 0.245, 0.18, "x", 14, 0.02)
    roll(b, c, (0.2, y, 0), 0.16, 0.1, "x", 10)
    b.box(c, (0.3, y + 0.16, 0.12), (0.16, 0.2, 0.2), 0.02)
    b.tube(c, (0.3, y + 0.2, 0.15), (0.3, y + 0.43, 0.15), 0.085, 0.075, 9)
    flange(b, (0.3, y + 0.43, 0.15), 0.135, 0.034, "y", d, 6, 10)
    b.tube(c, (0.38, y, 0), (0.54, y, 0), 0.1, sides=9)
    flange(b, (0.6, y, 0), 0.15, 0.034, "x", d, 6, 10)
    b.tube(c, (0.52, y, 0), (0.6, y, 0), 0.1, sides=9)
    b.box(d, (0.3, 0.1, 0), (0.16, 0.1, 0.3), 0.012)
    gauge(b, 0.14, y + 0.3, 0.16, 0.046)
    b.tube("steel", (0.14, y + 0.28, 0.15), (0.24, y + 0.18, 0.15), 0.011, sides=4)
    with b.at((0.3, y, 0), (51.4, 0, 0)):
        flat(b, "rust", 0, 0, 0.2425, 0.12, 0.06)


def water_filtration(m):
    b = m.body
    w, dz, d = 1.5, 0.32, "steel_dark"
    for s in (-1, 1):
        b.box(d, (0, 0.085, s * dz), (1.6, 0.09, 0.06), 0.01)
        b.box(d, (s * 0.75, 0.92, -dz), (0.055, 1.7, 0.055), 0.008)
        b.box(d, (s * 0.75, 0.08, 0), (0.06, 0.08, 0.64))
    b.box(d, (0, 1.75, -dz), (1.5, 0.055, 0.055), 0.008)
    b.box(d, (0, 0.9, -dz), (1.5, 0.04, 0.04))
    for i in range(3):
        x = -0.5 + i * 0.5
        b.tube("plastic_blue", (x, 0.35, 0), (x, 1.49, 0), 0.2, sides=12, caps="")
        dome(b, "plastic_blue", (x, 1.49, 0), 0.2, 0.11, "y", 12)
        dome(b, "plastic_blue", (x, 0.35, 0), 0.2, 0.11, "y", 12, -1)
        for y in (0.55, 1.3):
            b.tube("steel", (x, y - 0.02, 0), (x, y + 0.02, 0), 0.207, sides=12)
        b.box(d, (x, 0.9, -0.25), (0.12, 0.05, 0.16))
        b.tube(d, (x, 0.06, 0), (x, 0.26, 0), 0.05, sides=7)
        b.box(d, (x, 0.07, 0), (0.08, 0.06, 0.64))
        b.path("plastic_white", [(x, 1.57, 0), (x, 1.7, 0), (x, 1.7, 0.27)], 0.033, 7)
        b.tube("plastic_white", (x, 0.2, 0.0), (x, 0.2, 0.27), 0.033, sides=7)
        for y in (0.2, 1.7):
            roll(b, "metal_blue", (x, y, 0.15), 0.05, 0.08, "z", 7)
            b.box("steel", (x, y + 0.065, 0.15), (0.02, 0.05, 0.02))
            b.box("metal_red", (x, y + 0.092, 0.15), (0.11, 0.02, 0.028), 0.005)
        gauge(b, x + 0.06, 1.42, 0.2, 0.045)
    for y in (0.2, 1.7):
        b.tube("plastic_white", (-0.74, y, 0.27), (0.74, y, 0.27), 0.04, sides=8)
        for x in (-0.5, 0.0, 0.5):
            roll(b, "plastic_grey", (x, y, 0.27), 0.05, 0.06, "x", 8)
    flange(b, (0.76, 0.2, 0.27), 0.075, 0.026, "x", d, 4, 8)
    flange(b, (-0.76, 1.7, 0.27), 0.075, 0.026, "x", d, 4, 8)
    # Controller on the right post
    b.box("metal_white", (0.66, 1.0, -0.25), (0.24, 0.34, 0.1), 0.014)
    screen(b, "metal_white", "screen_off", 0.66, 1.07, -0.1965, 0.2, 0.13, 0.018, 0.006)
    for k in range(3):
        roll(b, "plastic_green", (0.6 + k * 0.06, 0.93, -0.196), 0.017, 0.014, "z", 6)


def ventilation_duct(m):
    b = m.body
    L, w, h, y = 2.0, 0.6, 0.42, 0.23
    d = "steel_dark"
    b.box("metal_galv", (0, y, 0), (L, h, w), 0.012)
    for x in (-1.0, -0.33, 0.33, 1.0):
        for s in (-1, 1):
            b.box("steel", (x, y + s * 0.22, 0), (0.04, 0.024, 0.65), 0.005)
            b.box("steel", (x, y, s * 0.312), (0.04, 0.42, 0.026), 0.005)
            for t in (-1, 1):
                b.box(d, (x, y + t * 0.2, s * 0.305), (0.056, 0.03, 0.03))
    for s in (-1, 1):
        b.quad("polymer", [(s * 1.0035, y - 0.17, -0.26), (s * 1.0035, y - 0.17, 0.26), (s * 1.0035, y + 0.17, 0.26), (s * 1.0035, y + 0.17, -0.26)], (s, 0, 0))
    for k in range(3):      # pressed stiffening crosses
        xc = -0.66 + k * 0.66
        for s in (-1, 1):
            with b.at((xc, y + 0.2135, 0), (0, s * 42, 0)):
                b.box("metal_grey", (0, 0, 0), (0.72, 0.012, 0.022), skip="-y")
    b.box("metal_grey", (-0.66, y, 0.302), (0.38, 0.28, 0.014), 0.004, skip="-z")
    for s in (-1, 1):
        b.box(d, (-0.66 + s * 0.15, y, 0.311), (0.024, 0.06, 0.014), skip="-z")
    b.box(d, (0.66, y, 0.303), (0.38, 0.28, 0.012), skip="-z")
    for k in range(5):
        b.box("metal_white", (0.66, y - 0.1 + k * 0.05, 0.312), (0.34, 0.036, 0.012), rot=(28, 0, 0), skip="-z")
    for x in (-0.66, 0.66):
        for s in (-1, 1):
            b.box(d, (x, y + 0.2, s * 0.306), (0.04, 0.4, 0.012))
        b.box(d, (x, y - 0.216, 0), (0.04, 0.012, 0.61))
    flat(b, "rust", 0.0, y - 0.17, 0.3035, 0.3, 0.04)


def battery_bank(m):
    b = m.body
    d = "steel_dark"
    for x in (-0.6, 0.6):
        for z in (-0.21, 0.21):
            b.box(d, (x, 0.74, z), (0.055, 1.48, 0.055), 0.008)
            b.box("steel", (x, 0.012, z), (0.1, 0.024, 0.1))
        b.box(d, (x, 1.2, 0), (0.03, 0.04, 0.4))
    for y in (0.1, 0.56, 1.02, 1.46):
        b.box("metal_grey", (0, y, 0), (1.24, 0.036, 0.46), 0.008)
    for r, y in enumerate((0.117, 0.577, 1.037)):
        for i in range(4):
            x = -0.42 + i * 0.28
            b.box("plastic_grey", (x, y + 0.135, 0), (0.25, 0.27, 0.32), 0.012)
            b.box("polymer", (x, y + 0.28, 0), (0.258, 0.034, 0.328), 0.006)
            flat(b, "paper", x, y + 0.13, 0.1635, 0.15, 0.08)
            flat(b, "plastic_green" if (i + r) % 3 != 2 else "plastic_red", x, y + 0.22, 0.1635, 0.06, 0.02)
            b.tube("metal_red", (x - 0.08, y + 0.295, 0.1), (x - 0.08, y + 0.325, 0.1), 0.02, sides=5, caps="b")
            b.tube("polymer", (x + 0.08, y + 0.295, 0.1), (x + 0.08, y + 0.325, 0.1), 0.02, sides=5, caps="b")
            if i < 3:
                b.tube("plastic_red", (x + 0.07, y + 0.325, 0.1), (x + 0.21, y + 0.325, 0.1), 0.012, sides=4)
    for y0 in (0.45, 0.91):
        b.path("plastic_red", [(0.5, y0 - 0.02, 0.1), (0.575, y0 + 0.1, 0.22), (0.575, y0 + 0.32, 0.22), (0.5, y0 + 0.44, 0.1)], 0.015, 5)
        b.path("polymer", [(-0.5, y0 - 0.02, 0.1), (-0.575, y0 + 0.1, 0.22), (-0.575, y0 + 0.32, 0.22), (-0.5, y0 + 0.44, 0.1)], 0.015, 5)
    b.box("metal_white", (0.4, 1.57, 0.0), (0.28, 0.2, 0.16), 0.014)
    screen(b, "metal_white", "screen", 0.4, 1.59, 0.0835, 0.2, 0.11, 0.018, 0.005)
    b.box("metal_red", (0.49, 1.51, 0.082), (0.03, 0.03, 0.02), skip="-z")


def radio_cabinet(m):
    b = m.body
    w, h, k_, d = 0.7, 1.85, "metal_black", "steel_dark"
    b.shell(k_, k_, (0, 0.93, -0.03), (w, 1.82, 0.56), "+z", 0.022, 0.01, 0.05)
    b.box(d, (0, 0.04, 0), (0.73, 0.08, 0.63), 0.012)
    b.box(d, (0, h - 0.01, 0), (0.73, 0.05, 0.63), 0.012)
    for s in (-1, 1):
        b.box("metal_grey", (s * 0.328, 0.93, 0.27), (0.044, 1.74, 0.05), 0.006)
        for k in range(6):
            b.box("steel", (s * 0.328, 0.2 + k * 0.29, 0.297), (0.018, 0.018, 0.012), skip="-z")
        for k in range(5):
            b.box(d, (s * 0.352, 0.5 + k * 0.06, -0.05), (0.01, 0.026, 0.3), skip="-x" if s > 0 else "+x")
    z = 0.29
    for i in range(3):      # transceivers
        y = 1.58 - i * 0.25
        b.box("metal_olive", (0, y, z - 0.03), (0.61, 0.23, 0.08), 0.01)
        screen(b, "metal_olive", "screen" if i == 0 else "screen_off", -0.17, y + 0.04, z + 0.0135, 0.2, 0.09, 0.012, 0.004)
        for k in range(3):
            roll(b, "polymer", (0.02 + k * 0.09, y + 0.04, z + 0.022), 0.032, 0.026, "z", 7)
            flat(b, "paint_white", 0.02 + k * 0.09, y + 0.058, z + 0.0385, 0.008, 0.022)
        for k in range(5):
            b.box("light_green" if k < 2 else d, (-0.24 + k * 0.05, y - 0.07, z + 0.012), (0.02, 0.02, 0.012), skip="-z")
        roll(b, "steel", (0.22, y - 0.06, z + 0.014), 0.018, 0.02, "z", 6)
        for s in (-1, 1):
            b.box("steel", (s * 0.28, y, z + 0.02), (0.016, 0.14, 0.02))
    b.box("metal_grey", (0, 0.86, z - 0.03), (0.61, 0.14, 0.07), 0.006)
    for r in range(2):      # patch panel
        for c in range(9):
            b.box("polymer", (-0.24 + c * 0.06, 0.89 - r * 0.06, z + 0.005), (0.026, 0.026, 0.01), skip="-z")
    for c in range(4):
        x = -0.24 + c * 0.12
        b.path("plastic_yellow" if c % 2 == 0 else "plastic_blue", [(x, 0.89, z + 0.01), (x + 0.03, 0.85, z + 0.045), (x + 0.06, 0.83, z + 0.01)], 0.007, 4)
    b.box(d, (0, 0.6, z - 0.03), (0.61, 0.34, 0.07), 0.008)      # speaker
    for r in range(6):
        b.box("polymer", (0, 0.47 + r * 0.052, z + 0.006), (0.5, 0.026, 0.01), skip="-z")
    b.box("metal_grey", (0, 0.26, z - 0.03), (0.61, 0.3, 0.07), 0.008)      # power supply
    b.box("plastic_red", (-0.2, 0.3, z + 0.012), (0.06, 0.09, 0.02), 0.005, skip="-z")
    gauge(b, 0.12, 0.28, z + 0.012, 0.066)
    b.tube(d, (0.2, h, -0.15), (0.2, h + 0.05, -0.15), 0.04, sides=7)
    b.tube("steel", (0.2, h + 0.04, -0.15), (0.2, h + 0.62, -0.15), 0.011, 0.005, 5)
    b.tube("polymer", (-0.24, h, -0.2), (-0.24, h + 0.18, -0.2), 0.028, sides=6)


KINDS = {f.__name__: f for f in (
    industrial_lathe, welding_station, drill_press, hydraulic_press, conveyor_section, compressor_unit, chemical_tank, pipe_section,
    valve_assembly, control_console, industrial_fan, crane_hook, chain_assembly, pressure_vessel, junction_panel, portable_generator,
    cable_spool, cable_bundle, water_pump, water_filtration, plastic_chemical_barrel, propane_cylinder, ventilation_duct, battery_bank,
    radio_cabinet)}
