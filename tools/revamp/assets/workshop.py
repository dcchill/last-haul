"""Machine-shop equipment: presses, lathe, drill, welder, compressors, chests, lifting gear."""
import math
from mathutils import Vector as V, Matrix, noise
from forge import geo, hardware as hw, parts as P, kit as K
from forge.registry import prop
from forge.surface import painted, bare, plastic, rubber, wood, ply, fabric, paper

F, B, U, R_, L_ = (0, -1, 0), (0, 1, 0), (0, 0, 1), (1, 0, 0), (-1, 0, 0)


def cast(a, color="4f5d57", key="cast", wear=0.55, dirt=0.65):
    """Machine enamel over sand casting: heavy film, oil-dark recesses."""
    return a.mat(key, painted(color, wear=wear, rust=0.40, rough=0.46, dirt=dirt, texture=1.0))


def swarf(a, at, r, n=40, seed=1, mat="steel"):
    """Curls of cut metal."""
    import random
    g = random.Random(seed)
    for k in range(n):
        d, t = r * g.random() ** 0.6, g.uniform(0, 6.28)
        c = V(at) + V((d * math.cos(t), d * math.sin(t), 0.002 + 0.003 * g.random()))
        q, rr, h = g.uniform(0, 6.28), g.uniform(0.003, 0.007), g.uniform(0.006, 0.016)
        ax = V((math.cos(q), math.sin(q), 0.15))
        side = V((-math.sin(q), math.cos(q), 0))
        pts = [c + ax * h * i / 8 + side * rr * math.cos(i * 1.2) + V((0, 0, rr + rr * math.sin(i * 1.2))) for i in range(9)]
        a.add(geo.sweep(pts, [(-0.0012, 0), (0.0012, 0), (0, 0.0006)], caps=(False, False)), mat, texel=0.4)


# ---------------------------------------------------------------- machines

@prop("drill_press", limit=1024, density=520, views={"detail": dict(az=-35, el=10, fov=34, at=(0, -0.1, 1.2), dist=1.5)})
def drill_press(a):
    """Floor-standing pillar drill: ribbed base, rack column, round table, cast head, belt cover and motor."""
    cast(a)
    a.mat("guard", painted("a37c1d", wear=0.6, rust=0.3, rough=0.5, dirt=0.5))
    # Base with tee slots and bolt-down ears.
    K.tub(a, "cast", [(0.415, 0.570, 0.035, 0.0), (0.418, 0.574, 0.037, 0.006), (0.412, 0.568, 0.036, 0.042), (0.385, 0.540, 0.034, 0.050)], at=(0, -0.030, 0), n=5)
    for x in (-0.085, 0.085):
        a.slab("void", x - 0.008, x + 0.008, -0.290, 0.020, 0.0495, 0.0510, 0, texel=0.6)
    for x in (-0.165, 0.165):
        for y in (-0.270, 0.205):
            a.bolt("steel", (x, y, 0.050), U, 0.013)
    cy = 0.130
    a.lathe("cast", [(0, 0.048), (0.092, 0.048), (0.092, 0.056), (0.066, 0.072), (0.058, 0.100), (0.058, 0.165), (0.054, 0.170), (0, 0.170)], (0, cy, 0), n=34)
    a.mat("ground", bare("8e9090", 0.28, rust=0.30, dirt=0.55, brushed=0.6, oil=0.5))
    a.rod("ground", (0, cy, 0.14), (0, cy, 1.56), 0.0455, 34)
    # Rack down the column.
    a.slab("ground", -0.011, 0.011, cy + 0.041, cy + 0.056, 0.20, 1.10, 0.001)
    for k in range(60):
        a.slab("void", -0.011, 0.011, cy + 0.0562, cy + 0.0566, 0.205 + 0.0148 * k, 0.211 + 0.0148 * k, 0, texel=0.4)
    # Table bracket, clamp, crank and slotted table with a vice.
    tz = 0.790
    a.lathe("cast", [(0.0455, -0.075), (0.070, -0.075), (0.073, -0.070), (0.073, 0.028), (0.070, 0.034), (0.0455, 0.034)], (0, cy, tz - 0.05), n=30)
    P.prism(a, "cast", [(cy - 0.06, tz - 0.115), (cy - 0.06, tz - 0.028), (-0.215, tz - 0.028), (-0.215, tz - 0.046), (-0.10, tz - 0.056)], -0.030, 0.030, r=0.006, seg=2)
    a.lathe("cast", [(0, -0.040), (0.045, -0.040), (0.060, -0.030), (0.150, -0.022), (0.160, -0.018), (0.160, 0.0), (0.157, 0.003), (0, 0.003)], (0, -0.120, tz), n=44)
    a.lathe("ground", [(0.0, 0.0036), (0.1565, 0.0036)], (0, -0.120, tz), n=44)
    a.lathe("void", [(0, 0.0042), (0.016, 0.0042)], (0, -0.120, tz), n=16, texel=0.5)
    for k in range(4):
        t = math.pi / 4 + k * math.pi / 2
        a.box("void", (0.100, 0.013, 0.0006), (0.085 * math.cos(t), -0.120 + 0.085 * math.sin(t), tz + 0.0044), (0, 0, math.degrees(t)), r=0, texel=0.5)
    a.rod("steel", (0.060, cy + 0.02, tz - 0.065), (0.115, cy + 0.02, tz - 0.065), 0.009, 12)
    a.bar("steel", (0.112, cy + 0.02, tz - 0.065), (0.118, cy - 0.055, tz - 0.105), 0.008, 0.018, 0.002)
    P.knob(a, "black", (0.121, cy - 0.052, tz - 0.104), 0.013, 0.055, R_)
    a.box("iron", (0.175, 0.085, 0.030), (0, -0.120, tz + 0.0195), r=0.004)
    for x in (-0.030, 0.062):
        a.box("iron", (0.026, 0.092, 0.036), (x, -0.120, tz + 0.052), r=0.003)
        a.box("ground", (0.004, 0.090, 0.028), (x + (0.0145 if x < 0 else -0.0145), -0.120, tz + 0.054), r=0.0008, seg=1)
    a.box("oak", (0.060, 0.150, 0.022), (0.016, -0.115, tz + 0.056), r=0.002)
    a.rod("ground", (0.070, -0.120, tz + 0.050), (0.135, -0.120, tz + 0.050), 0.008, 12)
    a.rod("steel", (0.128, -0.170, tz + 0.050), (0.128, -0.070, tz + 0.050), 0.0045, 8)
    # Head casting: rounded box with a nose for the quill.
    hz = 1.300
    K.tub(a, "cast", [(0.170, 0.350, 0.040, hz - 0.095), (0.190, 0.375, 0.050, hz - 0.085), (0.205, 0.390, 0.055, hz), (0.205, 0.390, 0.055, hz + 0.110), (0.196, 0.380, 0.050, hz + 0.118)], at=(0, 0.020, 0), n=6)
    a.lathe("cast", [(0.0455, 0), (0.066, 0), (0.070, 0.006), (0.070, 0.10), (0.0455, 0.11)], (0, cy, hz - 0.165), n=30)
    qy = -0.120
    a.lathe("cast", [(0.030, -0.050), (0.052, -0.050), (0.056, -0.044), (0.060, 0.05), (0.060, 0.17)], (0, qy, hz - 0.095), n=28)
    a.rod("ground", (0, qy, hz - 0.235), (0, qy, hz - 0.10), 0.027, 26)
    a.lathe("ground", [(0, 0), (0.0145, 0), (0.021, 0.018), (0.0255, 0.030), (0.0255, 0.052), (0.022, 0.056), (0.022, 0.066), (0.016, 0.070), (0, 0.070)], (0, qy, hz - 0.302), n=24)
    for k in range(12):
        t = 2 * math.pi * k / 12
        a.box("void", (0.0015, 0.0022, 0.014), (0.0256 * math.cos(t), qy + 0.0256 * math.sin(t), hz - 0.260), (0, 0, math.degrees(t)), r=0, seg=1, texel=0.4)
    a.lathe("steel", [(0, 0), (0.0005, 0), (0.0048, 0.006), (0.0048, 0.085), (0, 0.085)], (0, qy, hz - 0.385), n=10)
    # Feed hub with three capstan arms; depth scale; switch.
    a.lathe("cast", [(0, 0), (0.044, 0), (0.044, 0.012), (0.036, 0.018), (0, 0.018)], (0.100, qy + 0.035, hz - 0.015), R_, 26)
    a.lathe("ground", [(0, 0), (0.026, 0), (0.026, 0.030), (0.022, 0.034), (0, 0.034)], (0.118, qy + 0.035, hz - 0.015), R_, 22)
    for k in range(3):
        t = math.radians(80 + 120 * k)
        d = V((0.12, math.cos(t), math.sin(t))).normalized()
        o = V((0.140, qy + 0.035, hz - 0.015))
        a.rod("chrome", o + d * 0.018, o + d * 0.165, 0.0062, 10)
        a.lathe("black", [(0, 0), (0.009, 0), (0.014, 0.010), (0.0165, 0.022), (0.012, 0.035), (0, 0.038)], o + d * 0.158, d, 14)
    a.box("red", (0.004, 0.040, 0.060), (-0.1045, -0.085, hz + 0.03), r=0.003)
    for k, m in enumerate(("green", "red")):
        a.lathe(m, [(0, 0), (0.011, 0), (0.011, 0.006), (0.009, 0.008), (0, 0.008)], (-0.1065, -0.085, hz + 0.045 - 0.030 * k), L_, 14)
    # Belt cover: stadium-shaped pressing over both pulleys, hinge and knob.
    o = []
    for k in range(13):
        t = math.pi * k / 12
        o.append((0.100 * math.cos(t), 0.275 + 0.085 * math.sin(t)))
    for k in range(13):
        t = math.pi + math.pi * k / 12
        o.append((0.118 * math.cos(t), -0.105 + 0.118 * math.sin(t)))
    def lift(s, z):
        c = V((0, 0.075))
        return [(c.x + (x - c.x) * s, c.y + (y - c.y) * s, z) for x, y in o]
    a.add(geo.smooth(geo.grid_skin([lift(0.96, hz + 0.119), lift(1.0, hz + 0.124), lift(1.0, hz + 0.205), lift(0.985, hz + 0.222), lift(0.94, hz + 0.232), lift(0.5, hz + 0.236)], True, (True, True)), 45), "guard")
    P.knob(a, "black", (0, -0.224, hz + 0.180), 0.012, 0.022, F)
    P.vents(a, "guard", (0.1005, 0.10, hz + 0.17), 0.15, 3, 0.016, 0.005, R_)
    a.lathe("ground", [(0, 0), (0.018, 0), (0.018, 0.030), (0.013, 0.036), (0, 0.036)], (0, qy, hz + 0.232), n=18)
    # Motor slung behind on its tension plate.
    P.motor(a, "cast", (0, 0.335, hz + 0.02), U, 0.076, 0.205, up=(0, 1, 0), feet=False, fins=20)
    a.slab("steel", -0.055, 0.055, 0.212, 0.262, hz - 0.045, hz + 0.075, 0.003)
    hw.cable(a, "rubber", [(-0.045, 0.405, hz - 0.02), (-0.075, 0.36, hz - 0.16), (-0.055, 0.22, hz - 0.28), (-0.050, 0.165, hz - 0.50), (-0.052, 0.150, 0.60), (-0.056, 0.170, 0.25), (-0.11, 0.24, 0.062), (-0.16, 0.20, 0.060)], 0.0055, 8, 8)
    a.tag("CALDER MACHINE TOOL", [["MODEL", "PD-20"], ["SPEEDS", "180 - 2400"], ["S/N", "71180"]], (0, -0.1765, hz + 0.045), 0.085)
    a.warn("ROTATING PARTS", ["NO LOOSE CLOTHING"], (-0.1030, 0.055, hz + 0.040), 0.11, L_)
    swarf(a, (0.02, -0.16, tz + 0.004), 0.10, 14, 3)
    swarf(a, (0.02, -0.16, 0.052), 0.13, 26, 4)


@prop("hydraulic_press", density=300, views={"detail": dict(az=-30, el=8, fov=38, at=(0.1, -0.1, 1.35), dist=2.2)})
def hydraulic_press(a):
    """Fifty-tonne H-frame press: channel uprights, pinned bed, ram with return springs, hand pump and gauge."""
    a.mat("frame", painted("7e2b1e", wear=0.65, rust=0.55, rough=0.48, dirt=0.6, texture=0.8))
    a.mat("ram", bare("a4a6a6", 0.18, rust=0.12, dirt=0.4, brushed=0.3, oil=0.6))
    cast(a, "4b5357")
    X = 0.520
    for s in (-1, 1):
        # Each upright is a pair of channels back to back with a row of pin holes.
        for y in (-0.052, 0.052):
            o = [(-0.055, -0.026), (0.055, -0.026), (0.055, -0.018), (-0.045, -0.018), (-0.045, 0.018), (0.055, 0.018), (0.055, 0.026), (-0.055, 0.026)]
            a.slab("frame", s * X - 0.056, s * X + 0.056, y - 0.027, y + 0.027, 0.05, 1.995, 0.004)
        a.slab("void", s * X - 0.040, s * X + 0.040, -0.0245, 0.0245, 0.06, 1.99, 0, texel=0.3)
        for k in range(8):
            z = 0.45 + 0.150 * k
            for y, n in ((-0.0793, F), (0.0793, B)):
                a.lathe("void", [(0, 0), (0.0175, 0), (0.0175, 0.0005), (0, 0.0005)], (s * X, y, z), n, 18, texel=0.5)
                a.lathe("frame", [(0.0175, 0), (0.024, 0), (0.023, 0.003), (0.0175, 0.003)], (s * X, y, z), n, 20)
        # Foot: angle iron with gusset and floor bolts.
        a.slab("frame", s * X - 0.085, s * X + 0.085, -0.388, 0.388, 0.0, 0.012, 0.002)
        a.slab("frame", s * (X + 0.060) - 0.006, s * (X + 0.060) + 0.006, -0.370, 0.370, 0.010, 0.075, 0.002)
        for q in (-1, 1):
            P.prism(a, "frame", [(q * 0.080, 0.012), (q * 0.320, 0.012), (q * 0.080, 0.300)] if q > 0 else [(-0.320, 0.012), (-0.080, 0.012), (-0.080, 0.300)], s * X - 0.005, s * X + 0.005, r=0.001)
            a.bolt("steel", (s * X - s * 0.03, q * 0.345, 0.012), U, 0.014)
        # Head bolts.
        for z in (1.84, 1.95):
            for y, n in ((-0.103, F), (0.103, B)):
                a.bolt("steel", (s * X, y, z), n, 0.017)
    # Head beams and bed beams.
    for y in (-0.091, 0.091):
        a.slab("frame", -0.600, 0.600, y - 0.012, y + 0.012, 1.805, 1.990, 0.004)
        a.slab("frame", -0.595, 0.595, y - 0.012, y + 0.012, 0.790, 0.950, 0.004)
    a.slab("frame", -0.465, 0.465, -0.080, 0.080, 1.985, 1.998, 0.002)
    for x in (-0.22, 0.22):
        a.slab("frame", x - 0.008, x + 0.008, -0.080, 0.080, 1.81, 1.985, 0.001)
        a.slab("frame", x - 0.008, x + 0.008, -0.080, 0.080, 0.80, 0.94, 0.001)
    for s in (-1, 1):
        a.rod("ram", (s * X, -0.145, 0.755), (s * X, 0.145, 0.755), 0.0165, 18)
        a.lathe("steel", [(0.0165, 0), (0.026, 0), (0.026, 0.005), (0.0165, 0.005)], (s * X, -0.128, 0.755), F, 18)
    # Press plates and arbor blocks.
    a.slab("iron", -0.155, -0.015, -0.130, 0.130, 0.951, 0.985, 0.004)
    a.slab("iron", 0.030, 0.170, -0.130, 0.130, 0.951, 0.985, 0.004)
    a.lathe("steel", [(0.022, 0), (0.052, 0), (0.054, 0.003), (0.054, 0.030), (0.050, 0.034), (0.024, 0.034)], (0.008, 0.0, 0.986), n=26)
    # Cylinder and ram.
    a.lathe("cast", [(0, 1.80), (0.105, 1.80), (0.105, 1.785), (0.082, 1.775), (0.082, 1.440), (0.088, 1.435), (0.088, 1.400), (0.080, 1.392), (0.046, 1.392)], (0, 0, 0), n=36)
    for k in range(8):
        t = 2 * math.pi * k / 8
        a.bolt("steel", (0.094 * math.cos(t), 0.094 * math.sin(t), 1.785), (0, 0, -1), 0.009, washer=False)
    a.rod("ram", (0, 0, 1.175), (0, 0, 1.40), 0.044, 32)
    a.lathe("steel", [(0, 1.130), (0.048, 1.130), (0.054, 1.136), (0.054, 1.180), (0.046, 1.190), (0, 1.190)], (0, 0, 0), n=28)
    a.slab("frame", -0.150, 0.150, -0.016, 0.016, 1.192, 1.222, 0.003)
    for s in (-1, 1):
        pts = [(s * 0.128 + 0.0125 * math.cos(k * 0.9), 0.0125 * math.sin(k * 0.9), 1.225 + (1.76 - 1.225) * k / 130) for k in range(131)]
        a.tube("steel", pts, 0.0021, 5, texel=0.5)
        a.rod("steel", (s * 0.128, 0, 1.74), (s * 0.128, 0, 1.80), 0.005, 8)
    # Pump unit on the right upright with hose, lever and gauge.
    px = 0.680
    a.slab("steel", 0.576, 0.612, -0.060, 0.060, 1.10, 1.40, 0.002)
    K.tub(a, "cast", [(0.120, 0.130, 0.016, 1.085), (0.130, 0.140, 0.020, 1.095), (0.130, 0.140, 0.020, 1.330), (0.118, 0.128, 0.018, 1.342)], at=(px, 0, 0))
    a.lathe("steel", [(0, 0), (0.018, 0), (0.018, 0.012), (0.012, 0.018), (0, 0.018)], (px - 0.02, 0.02, 1.342), n=16)
    a.rod("ram", (px + 0.030, -0.030, 1.335), (px + 0.030, -0.030, 1.405), 0.011, 16)
    a.box("frame", (0.085, 0.026, 0.030), (px + 0.030, -0.030, 1.415), r=0.005)
    a.rod("chrome", (px + 0.050, -0.030, 1.415), (px + 0.270, -0.030, 1.530), 0.0105, 14)
    a.lathe("rubber", [(0, 0), (0.0145, 0), (0.0155, 0.008), (0.0145, 0.100), (0.012, 0.108), (0, 0.108)], (px + 0.222, -0.030, 1.505), (0.886, 0, 0.463), 14)
    P.knob(a, "black", (px + 0.030, -0.070, 1.160), 0.014, 0.030, F)
    hw.cable(a, "rubber", [(px - 0.030, 0.050, 1.342), (px - 0.035, 0.085, 1.46), (px - 0.10, 0.130, 1.62), (px - 0.30, 0.135, 1.66), (0.18, 0.115, 1.585), (0.084, 0.055, 1.560)], 0.0105, 10, 8)
    a.lathe("brass", [(0, 0), (0.016, 0), (0.016, 0.022), (0.011, 0.024), (0.011, 0.036), (0, 0.036)], (0.070, 0.045, 1.560), (0.84, 0.54, 0), 14)
    K.dial(a, (0.0, -0.118, 1.895), 0.062, 0, 60, "TONNES", 0.02, 0.8, ring="chrome")
    a.text("CALDER 50 T", (0.30, -0.1032, 1.900), 0.050, "cfc7b2", "cond", mats=("frame",), wear=0.34)
    a.text("50", (-0.34, -0.1032, 1.900), 0.100, "cfc7b2", "slab", mats=("frame",), wear=0.34)
    a.warn("CRUSH HAZARD", ["KEEP HANDS CLEAR", "WEAR FACE SHIELD"], (-0.26, -0.1035, 0.870), 0.15)
    a.sheet(400, 30, [["poly", [[k * 40, 0], [k * 40 + 20, 0], [k * 40, 30], [k * 40 - 20, 30]], "b08a22"] for k in range(11)], (0.20, -0.1032, 0.930), (0.40, 0.030), part=False, mats=("frame",), wear=0.36)


@prop("industrial_lathe", density=300, views={"detail": dict(az=-30, el=16, fov=38, at=(-0.3, -0.1, 1.15), dist=2.0), "back": dict(az=150, el=16)})
def industrial_lathe(a):
    """Centre lathe: cast bed on cabinet legs, geared headstock, chuck, carriage, tailstock, lead screw."""
    cast(a, "57695a")
    a.mat("ground", bare("8b8d8c", 0.26, rust=0.35, dirt=0.6, brushed=0.7, oil=0.7))
    a.mat("way", bare("7d7f7d", 0.30, rust=0.45, dirt=0.6, brushed=0.9, oil=0.6))
    # Cabinet legs and chip tray.
    for x0, x1 in ((-1.080, -0.480), (0.760, 1.200)):
        cx, w = (x0 + x1) / 2, x1 - x0
        K.tub(a, "cast", [(w, 0.560, 0.030, 0.0), (w, 0.560, 0.030, 0.050), (w - 0.030, 0.520, 0.030, 0.062), (w - 0.040, 0.500, 0.030, 0.640), (w - 0.020, 0.540, 0.030, 0.665)], at=(cx, 0, 0))
        a.add(geo.plate(geo.rrect(w - 0.14, 0.43, 0.02), 0.006, r=0.002), "cast", (cx, -0.258, 0.33), geo.aim(F))
        P.lock(a, (cx + w / 2 - 0.11, -0.262, 0.47), 0.010)
        a.box("steel", (0.10, 0.020, 0.10), (cx - 0.1, -0.250, 0.05), r=0.004)
    K.tub(a, "cast", [(2.250, 0.560, 0.030, 0.664), (2.290, 0.600, 0.035, 0.700), (2.290, 0.600, 0.035, 0.722), (2.278, 0.588, 0.033, 0.722), (2.240, 0.550, 0.030, 0.686), (2.0, 0.40, 0.03, 0.680)], at=(0.060, 0, 0))
    # Bed: deep box section with two prismatic ways and openings.
    for y in (-0.115, 0.115):
        a.slab("cast", -1.04, 1.18, y - 0.038, y + 0.038, 0.70, 0.975, 0.006)
        P.prism(a, "way", [(y - 0.030, 0.975), (y + 0.030, 0.975), (y + 0.030, 0.986), (y + 0.010, 0.988), (y, 1.000), (y - 0.010, 0.988), (y - 0.030, 0.986)], -0.45, 1.18)
    for k in range(7):
        a.slab("cast", -0.36 + 0.24 * k, -0.30 + 0.24 * k, -0.08, 0.08, 0.80, 0.965, 0.008)
    # Headstock.
    K.tub(a, "cast", [(0.560, 0.420, 0.030, 0.965), (0.570, 0.430, 0.035, 0.975), (0.570, 0.430, 0.040, 1.370), (0.545, 0.405, 0.040, 1.395), (0.48, 0.34, 0.03, 1.400)], at=(-0.760, 0.0, 0), n=5)
    a.slab("cast", -1.088, -1.040, -0.200, 0.200, 0.86, 1.360, 0.020, 3)
    zc = 1.200
    a.lathe("cast", [(0, 0), (0.098, 0), (0.098, 0.018), (0.080, 0.026), (0, 0.026)], (-0.476, 0, zc), R_, 34)
    a.lathe("ground", [(0.030, 0.0), (0.112, 0.0), (0.116, 0.005), (0.116, 0.072), (0.110, 0.078), (0.100, 0.080), (0.030, 0.080)], (-0.450, 0, zc), R_, 44)
    for k in range(3):
        t = 2 * math.pi * k / 3 + 0.5
        d = V((0, math.cos(t), math.sin(t)))
        R = Matrix.Rotation(t, 3, "X")
        a.add(geo.rounded_box((0.044, 0.062, 0.030), 0.003, 1), "steel", V((-0.356, 0, zc)) + d * 0.066, R)
        a.add(geo.rounded_box((0.030, 0.030, 0.029), 0.002, 1), "steel", V((-0.338, 0, zc)) + d * 0.042, R)
        a.lathe("void", [(0, 0), (0.009, 0), (0.009, 0.0006), (0, 0.0006)], V((-0.410, 0, zc)) + V((0, math.cos(t + 1.0), math.sin(t + 1.0))) * 0.1160, (0, math.cos(t + 1.0), math.sin(t + 1.0)), 12, texel=0.5)
    # Workpiece turned down in steps, to the tailstock centre.
    a.lathe("ground", [(0, 0), (0.028, 0), (0.028, 0.20), (0.022, 0.202), (0.022, 0.42), (0.016, 0.422), (0.016, 0.98), (0.015, 0.985), (0, 0.985)], (-0.340, 0, zc), R_, 26)
    for k, (x, z) in enumerate(((-0.93, 1.275), (-0.80, 1.275), (-0.93, 1.130), (-0.80, 1.130))):
        a.lathe("ground", [(0, 0), (0.030, 0), (0.030, 0.006), (0.018, 0.010), (0.018, 0.030), (0, 0.030)], (x, -0.215, z), F, 20)
        t = math.radians((30, -20, 60, 10)[k])
        c = V((x, -0.238, z))
        d = V((math.sin(t), -0.1, math.cos(t)))
        a.rod("chrome", c, c + d * 0.095, 0.006, 10)
        P.knob(a, "black", c + d * 0.088, 0.012, 0.026, d)
        a.sheet(60, 60, [["line", [[30 + 26 * math.cos(g), 30 + 26 * math.sin(g)] for g in [math.pi * (1.15 + 0.7 * i / 12) for i in range(13)]], "c9c4b0", 1.5]] + [["text", 30 + 20 * math.cos(math.pi * (1.2 + 0.2 * i)), 30 + 20 * math.sin(math.pi * (1.2 + 0.2 * i)), str(i + 1), 7, "c9c4b0", "cond", "mm", 0] for i in range(4)], (x, -0.2160, z), (0.12, 0.12), part=False, mats=("cast",), wear=0.2)
    a.slab("alu", -0.70, -0.50, -0.2185, -0.2155, 1.045, 1.255, 0.001)
    a.sheet(100, 105, [["text", 50, 8, "FEEDS  mm/rev", 7, "1f1f1f", "cond", "mm", 0]] + [["line", [[4, 14 + 11 * k], [96, 14 + 11 * k]], "2a2a2a", 0.6] for k in range(9)] + [["line", [[4 + 18.4 * k, 14], [4 + 18.4 * k, 102]], "2a2a2a", 0.6] for k in range(6)], (-0.60, -0.2187, 1.150), (0.185, 0.195), part=False, mats=("alu",), wear=0.2)
    # Apron, saddle, cross slide, toolpost.
    sx = 0.220
    a.slab("cast", sx - 0.150, sx + 0.150, -0.190, 0.190, 0.998, 1.040, 0.010, 2)
    a.slab("cast", sx - 0.145, sx + 0.145, -0.255, -0.160, 0.800, 1.030, 0.012, 3)
    a.slab("way", sx - 0.065, sx + 0.065, -0.235, 0.190, 1.040, 1.075, 0.004)
    a.slab("cast", sx - 0.055, sx + 0.055, -0.180, 0.020, 1.075, 1.115, 0.005, 2)
    a.box("ground", (0.080, 0.080, 0.070), (sx - 0.01, -0.090, 1.152), (0, 0, 8), r=0.003)
    a.slab("void", sx - 0.053, sx + 0.034, -0.133, -0.046, 1.146, 1.160, 0, texel=0.4)
    a.rod("ground", (sx - 0.01, -0.090, 1.185), (sx - 0.01, -0.090, 1.222), 0.011, 14)
    a.rod("chrome", (sx - 0.01, -0.090, 1.215), (sx + 0.075, -0.145, 1.245), 0.0065, 10)
    P.knob(a, "black", (sx + 0.070, -0.142, 1.243), 0.013, 0.030, (0.8, -0.52, 0.28))
    a.bar("steel", (sx - 0.045, -0.050, 1.155), (sx - 0.065, 0.000, 1.190), 0.014, 0.014, 0.001)
    P.handwheel(a, "ground", (sx - 0.075, -0.255, 0.905), F, 0.078, 0.034, 3)
    P.knob(a, "black", (sx - 0.075, -0.292, 0.975), 0.012, 0.042, F)
    P.handwheel(a, "ground", (sx, -0.235, 1.056), F, 0.042, 0.050, 3)
    for k, t in enumerate((-35, 25)):
        c = V((sx + 0.055 + 0.055 * k, -0.262, 0.90))
        d = V((math.sin(math.radians(t)), -0.15, math.cos(math.radians(t))))
        a.lathe("ground", [(0, 0), (0.018, 0), (0.018, 0.008), (0, 0.010)], c + V((0, 0.006, 0)), F, 16)
        a.rod("chrome", c, c + d * 0.085, 0.0055, 8)
        a.lathe("red" if k else "black", [(0, 0), (0.008, 0), (0.0125, 0.010), (0.011, 0.024), (0, 0.027)], c + d * 0.080, d, 12)
    # Tailstock.
    tx = 0.900
    a.slab("cast", tx - 0.120, tx + 0.120, -0.165, 0.165, 0.998, 1.055, 0.010, 2)
    K.tub(a, "cast", [(0.200, 0.180, 0.03, 1.050), (0.170, 0.130, 0.035, 1.100), (0.180, 0.130, 0.040, 1.160), (0.180, 0.110, 0.04, 1.262), (0.160, 0.085, 0.035, 1.274)], at=(tx, 0, 0), n=5)
    a.lathe("cast", [(0, -0.135), (0.044, -0.135), (0.052, -0.125), (0.052, 0.115), (0.046, 0.125), (0, 0.125)], (tx, 0, zc), R_, 28)
    a.rod("ground", (tx - 0.215, 0, zc), (tx - 0.13, 0, zc), 0.026, 24)
    a.lathe("ground", [(0.026, 0), (0.026, 0.004), (0.016, 0.010), (0, 0.044)], (tx - 0.214, 0, zc), L_, 20)
    P.handwheel(a, "ground", (tx + 0.125, 0, zc), R_, 0.072, 0.070, 3)
    P.knob(a, "black", (tx + 0.200, -0.062, zc + 0.02), 0.011, 0.040, R_)
    a.rod("chrome", (tx - 0.04, -0.040, 1.262), (tx - 0.06, -0.085, 1.345), 0.006, 10)
    P.knob(a, "black", (tx - 0.059, -0.083, 1.340), 0.012, 0.026, (-0.15, -0.45, 0.85))
    # Lead screw, feed rod, control rod.
    for k, (z, r, m) in enumerate(((0.900, 0.0150, "steel"), (0.850, 0.0105, "ground"), (0.805, 0.0090, "ground"))):
        a.rod(m, (-0.50, -0.205, z), (1.15, -0.205, z), r, 14)
    a.slab("cast", 1.120, 1.175, -0.240, -0.145, 0.775, 0.930, 0.008, 2)
    a.slab("cast", -0.540, -0.480, -0.245, -0.145, 0.775, 0.960, 0.008, 2)
    # Chip guard behind, lamp on a jointed arm, coolant hose.
    a.slab("cast", -0.440, 1.150, 0.270, 0.2745, 0.722, 1.080, 0.001)
    a.slab("cast", -0.440, 1.150, 0.262, 0.2755, 1.066, 1.086, 0.004)
    a.rod("steel", (-0.52, 0.16, 1.395), (-0.50, 0.17, 1.435), 0.008, 10)
    a.rod("steel", (-0.50, 0.17, 1.435), (-0.18, 0.12, 1.455), 0.007, 10)
    for p in ((-0.50, 0.17, 1.435), (-0.18, 0.12, 1.455)):
        a.cyl("black", 0.013, 0.022, p, B, 14)
    a.lathe("cast", [(0.016, 0.02), (0.030, 0.0), (0.056, -0.055), (0.058, -0.058), (0.053, -0.054), (0.026, -0.002), (0, 0.010)], (-0.165, 0.085, 1.405), (0, 0.35, 1), 24)
    a.rod("steel", (-0.175, 0.112, 1.448), (-0.166, 0.092, 1.425), 0.006, 8)
    a.lathe("white", [(0, -0.040), (0.018, -0.034), (0.024, -0.020), (0.014, 0.0), (0, 0.0)], (-0.165, 0.085, 1.405), (0, 0.35, 1), 16)
    hw.cable(a, "black", [(0.36, 0.180, 1.02), (0.36, 0.20, 1.10), (0.31, 0.12, 1.235), (0.24, 0.02, 1.262), (0.215, -0.020, 1.245)], 0.0085, 8, 7)
    a.text("CALDER  MARINE 360", (-0.76, -0.2185, 1.345), 0.026, "c9c4b0", "cond", mats=("cast",), wear=0.3)
    a.warn("ENTANGLEMENT", ["STOP SPINDLE BEFORE", "MEASURING"], (-0.965, -0.2165, 1.205), 0.09)
    swarf(a, (0.15, -0.02, 0.684), 0.20, 46, 7)
    for k in range(3):
        a.cyl("ground", 0.020 + 0.004 * k, 0.10 - 0.02 * k, (0.62 + 0.09 * k, -0.17, 0.705 + 0.004 * k), R_, 18)


# ---------------------------------------------------------------- mobile plant

@prop("welding_station", limit=1024, density=520, views={"detail": dict(az=-30, el=18, fov=36, at=(0, -0.15, 0.7), dist=1.7), "back": dict(az=150, el=18)})
def welding_station(a):
    """MIG welder on its trolley: louvred case, wire drawer, shielding gas bottle chained behind, coiled torch."""
    a.mat("case", painted("2c4d66", wear=0.6, rust=0.35, rough=0.48, dirt=0.6))
    a.mat("gas", painted("5d6650", wear=0.6, rust=0.5, rough=0.45, dirt=0.55))
    a.mat("trolley", painted("2a2c2d", wear=0.65, rust=0.5, rough=0.55, dirt=0.6))
    # Trolley.
    a.slab("trolley", -0.250, 0.250, -0.385, 0.430, 0.135, 0.165, 0.004)
    for s in (-1, 1):
        P.tyre(a, (s * 0.305, 0.235, 0.112), (s, 0, 0), 0.112, 0.050, 0.60, hub="gray", style="slick", n=30, nuts=0, dish=0.25)
        P.caster(a, (s * 0.200, -0.325, 0.137), 0.055, 0.028, 30 * s)
    a.rod("steel", (-0.30, 0.235, 0.112), (0.30, 0.235, 0.112), 0.010, 12)
    for s in (-1, 1):
        a.slab("trolley", s * 0.20 - 0.015, s * 0.20 + 0.015, 0.215, 0.255, 0.10, 0.140, 0.002)
    # Power source: case, louvres, sloped front, handle.
    x, y0, y1, z0, z1 = 0.225, -0.375, 0.145, 0.168, 0.800
    P.prism(a, "case", geo.fillet([(y0, z0), (y1, z0), (y1, z1), (y0 + 0.075, z1), (y0, z1 - 0.21)], 0.010, 2, True), -x, x, r=0.004, seg=2)
    for s in (-1, 1):
        for c in (0, 1):
            for k in range(5):
                hw.louvre(a, "case", (s * (x + 0.0005), -0.15 + 0.19 * c, 0.50 + 0.045 * k), 0.15, 0.028, 0.012, (s, 0, 0))
        a.add(geo.plate(geo.rrect(0.43, 0.27, 0.006), 0.003, r=0.001), "case", (s * (x + 0.001), -0.11, 0.325), geo.aim((s, 0, 0)))
        for q in (-1, 1):
            for z in (0.205, 0.445):
                a.bolt("zinc", (s * (x + 0.0025), -0.11 + q * 0.195, z), (s, 0, 0), 0.006, "pan", False)
        a.text("ARCWELL 280", (s * (x + 0.0028), -0.11, 0.335), 0.046, "c9c4b2", "cond", (s, 0, 0), mats=("case",), wear=0.32)
    # Control fascia on the slope and connectors below.
    n = V((0, -0.21, 0.075)).normalized()
    f, R = P.fr((0, y0 + 0.0375, z1 - 0.105), n)
    a.add(geo.plate(geo.rrect(0.40, 0.185, 0.006), 0.003, r=0.001), "black", f(0, 0, 0.0008), R)
    for k, xx in enumerate((-0.105, 0.0)):
        P.dial_knob(a, "gray", f(xx, -0.020, 0.0023), 0.026, 0.018, tuple(n), turn=(-60, 35)[k])
        a.sheet(70, 70, [["line", [[35 + r * math.cos(g), 35 + r * math.sin(g)] for r in (27, 32)], "c9c4b2", 1.2] for g in [math.radians(135 + 27 * i) for i in range(11)]], f(xx, -0.020, 0.0026), (0.085, 0.085), tuple(n), part=False, mats=("black",), wear=0.2, depth=0.004)
    a.sheet(70, 26, [["box", 0, 0, 70, 26, "140d0b"], ["text", 35, 13, "---", 20, "5a2016", "mono", "mm", 0]], f(-0.05, 0.062, 0.0030), (0.090, 0.034), tuple(n))
    a.box("red", (0.030, 0.018, 0.044), f(0.130, 0.020, 0.007), R, r=0.003)
    for k, m in enumerate(("green", "orange")):
        a.lathe(m, [(0, 0), (0.006, 0), (0.006, 0.003), (0, 0.005)], f(0.085 + 0.030 * k, -0.065, 0.0023), tuple(n), 12)
    for k, xx in enumerate((-0.12, 0.12)):
        a.lathe("black", [(0, 0), (0.030, 0), (0.030, 0.006), (0.021, 0.010), (0.021, 0.028), (0.013, 0.030), (0, 0.022)], (xx, y0, 0.290), F, 22)
        a.lathe("brass", [(0, 0), (0.012, 0), (0.012, 0.034), (0, 0.034)], (xx, y0, 0.290), F, 14)
    a.warn("ARC FLASH", ["WEAR FILTER SHADE 11", "ISOLATE BEFORE SERVICE"], (0, y0 - 0.0005, 0.465), 0.13)
    P.d_pull(a, "trolley", (0, -0.02, z1), 0.30, 0.060, 0.012, U, (1, 0, 0), vertical=True)
    # Gas bottle in a cradle with chain and regulator.
    bx, by = 0.0, 0.300
    a.lathe("gas", [(0, 0), (0.098, 0), (0.106, 0.004), (0.110, 0.016), (0.110, 0.80), (0.104, 0.850), (0.080, 0.905), (0.048, 0.935), (0.038, 0.945), (0.036, 0.955), (0, 0.955)], (bx, by, 0.166), n=34, angle=50)
    a.lathe("iron", [(0.030, 0), (0.042, 0), (0.042, 0.018), (0.030, 0.020)], (bx, by, 1.115), n=20)
    a.lathe("brass", [(0, 0), (0.016, 0), (0.016, 0.030), (0.012, 0.034), (0.012, 0.075), (0.016, 0.080), (0.016, 0.095), (0, 0.100)], (bx, by, 1.130), n=16)
    P.handwheel(a, "black", (bx, by, 1.228), U, 0.030, 0.022, 5)
    a.lathe("brass", [(0, 0), (0.010, 0), (0.010, 0.026), (0.018, 0.027), (0.018, 0.045), (0.026, 0.047), (0.028, 0.072), (0.018, 0.088), (0, 0.088)], (bx, by, 1.180), F, 20)
    K.dial(a, (bx - 0.040, by - 0.070, 1.213), 0.024, 0, 300, "bar", 0.35, 0.8)
    K.dial(a, (bx + 0.040, by - 0.070, 1.213), 0.024, 0, 30, "L/min", 0.0)
    for s in (-1, 1):
        a.rod("brass", (bx, by - 0.060, 1.182), (bx + s * 0.040, by - 0.064, 1.205), 0.005, 8)
        a.slab("trolley", s * 0.135 - 0.004, s * 0.135 + 0.004, 0.146, 0.300, 0.62, 0.66, 0.002)
        a.slab("trolley", s * 0.175 - 0.012, s * 0.175 + 0.012, 0.146, 0.170, 0.16, 0.95, 0.003)
    a.slab("trolley", -0.187, 0.187, 0.146, 0.170, 0.93, 0.955, 0.003)
    arc = [(0.140 * math.cos(math.radians(g)) * 1.0, 0.300 + 0.1195 * math.sin(math.radians(g)), 0.64 - 0.012 * math.sin(math.radians(g))) for g in range(0, 181, 6)]
    for k in range(len(arc) - 1):
        p, q = V(arc[k]), V(arc[k + 1])
        m, d = (p + q) / 2, (q - p).normalized()
        o = V((0, 0, 1)) if k % 2 else d.cross(V((0, 0, 1)))
        a.tube("zinc", [m + d * 0.0115 * math.cos(g) + o * 0.0062 * math.sin(g) for g in [2 * math.pi * i / 8 for i in range(8)]], 0.0021, 5, closed=True, texel=0.5)
    a.text("ARGON / CO2", (bx, by + 0.110, 0.75), 0.034, "cfcab8", "cond", B, mats=("gas",), wear=0.34, depth=0.03)
    hw.cable(a, "red", [(bx, by - 0.085, 1.160), (bx - 0.03, by - 0.13, 1.05), (bx - 0.10, 0.175, 0.90), (bx - 0.14, 0.160, 0.60), (bx - 0.12, 0.150, 0.40)], 0.0048, 8, 8)
    # Torch lead coiled over the handle, gun hanging at the front; earth clamp on the floor of the trolley.
    coil = []
    for k in range(92):
        t = 2 * math.pi * k / 22
        w = 1 + 0.06 * math.sin(k * 0.37)
        coil.append((-0.245 - 0.018 - 0.010 * math.sin(k * 0.21), -0.06 + 0.135 * w * math.cos(t), 0.640 + 0.165 * w * math.sin(t)))
    a.tube("rubber", geo.spline([(-0.120, y0 - 0.03, 0.290), (-0.15, y0 - 0.055, 0.31), (-0.235, y0 - 0.03, 0.40), (-0.265, -0.20, 0.50)] + coil[4:], 1), 0.0105, 8)
    a.tube("trolley", geo.fillet([(-0.222, -0.06, 0.800), (-0.262, -0.06, 0.820), (-0.300, -0.06, 0.805), (-0.300, -0.06, 0.850)], 0.015, 3), 0.006, 8)
    with a.frame((-0.268, -0.205, 0.690), (0, 12, 0)):
        a.lathe("black", [(0, 0), (0.015, 0), (0.018, 0.02), (0.016, 0.09), (0.013, 0.11), (0, 0.11)], (0, 0, -0.05), n=14)
        a.tube("copper", geo.spline([(0, 0, 0.055), (0, -0.01, 0.10), (0, -0.040, 0.135)], 5), 0.0078, 10)
        a.lathe("brass", [(0, 0), (0.010, 0), (0.0115, 0.006), (0.0095, 0.048), (0.007, 0.048), (0.007, 0.040), (0, 0.040)], (0, -0.036, 0.130), (0, -0.78, 0.62), 14)
        a.box("red", (0.008, 0.012, 0.035), (0, -0.018, 0.010), r=0.003)
    hw.cable(a, "rubber", [(0.120, y0 - 0.03, 0.290), (0.16, y0 - 0.050, 0.27), (0.255, -0.36, 0.25), (0.262, -0.20, 0.180), (0.258, 0.02, 0.176), (0.240, 0.10, 0.178)], 0.0095, 8, 8)
    with a.frame((0.215, 0.140, 0.180), (0, 0, 110)):
        for s in (-1, 1):
            a.add(geo.sweep([(0, s * 0.005, 0), (0.05, s * 0.011, 0), (0.095, s * 0.009, 0), (0.125, s * 0.002, 0)], geo.rrect(0.020, 0.004, 0.0015), up=(0, s, 0)), "copper")
    a.add(geo.plate(geo.rrect(0.09, 0.035, 0.006), 0.004), "void", (0.10, y1 + 0.001, 0.62), geo.aim(B))


@prop("compressor_unit", density=340, views={"detail": dict(az=-30, el=16, fov=36, at=(0.0, -0.05, 0.8), dist=1.7), "back": dict(az=150, el=18)})
def compressor_unit(a):
    """Two-hundred-litre workshop compressor: welded receiver, finned V-twin pump, belt guard, motor, gauges."""
    cast(a, "3c4448")
    a.mat("tank", painted("7c2a1f", wear=0.6, rust=0.65, rough=0.42, dirt=0.55, splash=0.10))
    a.mat("guard", painted("a37c1d", wear=0.6, rust=0.35, rough=0.5, dirt=0.5))
    zc, r = 0.370, 0.228
    P.vessel(a, "tank", (-0.720, 0, zc), (0.720, 0, zc), r, 0.34, 44, 3, 0.004)
    for s in (-1, 1):
        a.lathe("brass", [(0, 0), (0.020, 0), (0.020, 0.012), (0, 0.014)], (s * 0.720, 0, zc), (s, 0, 0), 6)
    # Feet: one pair wheeled.
    for x in (-0.52, 0.52):
        P.prism(a, "tank", [(-0.205, 0.016), (-0.185, 0.016), (-0.130, 0.205), (0.130, 0.205), (0.185, 0.016), (0.205, 0.016), (0.200, 0.030), (0.155, 0.245), (-0.155, 0.245), (-0.200, 0.030)], x - 0.035, x + 0.035, r=0.002)
        for y in (-0.195, 0.195):
            a.box("rubber", (0.085, 0.055, 0.018), (x, y, 0.009), r=0.004)
            a.bolt("steel", (x, y, 0.018), U, 0.009)
    # Deck saddle.
    a.slab("tank", -0.480, 0.480, -0.175, 0.175, 0.612, 0.622, 0.002)
    for x in (-0.42, 0.0, 0.42):
        P.prism(a, "tank", [(-0.170, 0.612), (-0.170, 0.550), (-0.150, 0.535), (0.150, 0.535), (0.170, 0.550), (0.170, 0.612)], x - 0.004, x + 0.004)
    # Pump: crankcase, two finned cylinders in V, heads, air filters, finned delivery pipe.
    px = -0.235
    a.lathe("cast", [(0, -0.105), (0.088, -0.105), (0.098, -0.092), (0.098, 0.092), (0.088, 0.105), (0, 0.105)], (px, 0, 0.735), (0, 1, 0), 30)
    a.slab("cast", px - 0.105, px + 0.105, -0.115, 0.115, 0.622, 0.660, 0.006, 2)
    K.tub(a, "cast", [(0.20, 0.20, 0.02, 0.650), (0.17, 0.19, 0.03, 0.72)], at=(px, 0, 0), caps=(False, True))
    for s in (-1, 1):
        t = s * 0.50
        d = V((math.sin(t), 0, math.cos(t)))
        o = V((px, 0, 0.735)) + d * 0.085
        a.lathe("cast", [(0, 0), (0.060, 0), (0.060, 0.135), (0, 0.135)], o, d, 24)
        for k in range(8):
            a.lathe("cast", [(0.055, 0), (0.077, 0.0005), (0.077, 0.0035), (0.055, 0.004)], o + d * (0.012 + 0.0145 * k), d, 26, texel=0.7)
        R = geo.aim(d, (0, 1, 0))
        a.add(geo.rounded_box((0.150, 0.150, 0.014), 0.006, 2), "cast", o + d * 0.138, R)
        a.add(geo.rounded_box((0.140, 0.140, 0.042), 0.012, 3), "cast", o + d * 0.166, R)
        for k in range(6):
            a.add(geo.rounded_box((0.004, 0.140, 0.020), 0.001, 1), "cast", o + d * 0.194 + R @ V((-0.055 + 0.022 * k, 0, 0)), R)
        for q in (-1, 1):
            for w in (-1, 1):
                a.bolt("steel", o + d * 0.187 + R @ V((q * 0.062, w * 0.062, 0)), d, 0.007, washer=False)
        fc = o + d * 0.166 + V((0, -0.070, 0))
        a.lathe("black", [(0, 0), (0.012, 0), (0.012, 0.014), (0.034, 0.016), (0.038, 0.022), (0.038, 0.060), (0.034, 0.066), (0, 0.067)], fc, F, 22)
        for k in range(10):
            g = 2 * math.pi * k / 10
            a.box("void", (0.004, 0.034, 0.003), fc + V((0.0381 * math.cos(g), -0.041, 0.0381 * math.sin(g))), (0, 90 - math.degrees(g), 0), r=0, seg=1, texel=0.4)
        a.tube("copper", geo.spline([o + d * 0.166 + V((0, 0.070, 0)), o + d * 0.166 + V((0, 0.105, 0)), V((px + s * 0.075, 0.140, 0.80)), V((px + 0.06, 0.150, 0.69)), V((px + 0.10, 0.130, 0.60))], 6), 0.0075, 10)
    # Motor and belt guard across the rear face of both shafts.
    mx = 0.265
    P.motor(a, "cast", (mx, -0.030, 0.742), (0, 1, 0), 0.092, 0.270, U, True, 20, base=0.118)
    o = []
    for k in range(17):
        t = math.pi / 2 + math.pi * k / 16
        o.append((px + 0.165 * math.cos(t), 0.765 + 0.165 * math.sin(t)))
    for k in range(13):
        t = -math.pi / 2 + math.pi * k / 12
        o.append((mx + 0.100 * math.cos(t), 0.742 + 0.100 * math.sin(t)))
    c = V((0.0, 0.755))
    rim = lambda s, y: [(c.x + (x - c.x) * s, y, c.y + (z - c.y) * s) for x, z in o]
    ob = geo.grid_skin([rim(1.0, 0.170), rim(1.0, 0.232), rim(0.985, 0.240), rim(0.93, 0.242)], True, (False, False))
    a.add(geo.smooth(ob, 40), "guard")
    inner = [(c.x + (x - c.x) * 0.90, c.y + (z - c.y) * 0.90) for x, z in o]
    # Welded mesh window.
    for k in range(21):
        x = -0.36 + 0.034 * k
        zs = [z for (x0, z0_), (x1, z1_) in zip(inner, inner[1:] + inner[:1]) if (x0 - x) * (x1 - x) < 0 for z in [z0_ + (z1_ - z0_) * (x - x0) / (x1 - x0)]]
        if len(zs) >= 2:
            a.rod("guard", (x, 0.2395, min(zs) - 0.008), (x, 0.2395, max(zs) + 0.008), 0.0016, 5, texel=0.5)
    for k in range(10):
        z = 0.625 + 0.032 * k
        xs = [x for (x0, z0_), (x1, z1_) in zip(inner, inner[1:] + inner[:1]) if (z0_ - z) * (z1_ - z) < 0 for x in [x0 + (x1 - x0) * (z - z0_) / (z1_ - z0_)]]
        if len(xs) >= 2:
            a.rod("guard", (min(xs) - 0.008, 0.2385, z), (max(xs) + 0.008, 0.2385, z), 0.0016, 5, texel=0.5)
    a.lathe("cast", [(0.112, -0.012), (0.145, -0.012), (0.148, -0.008), (0.140, 0), (0.148, 0.008), (0.145, 0.012), (0.112, 0.012)], (px, 0.198, 0.765), B, 40)
    for k in range(5):
        t = 2 * math.pi * k / 5
        a.bar("cast", (px, 0.198, 0.765), (px + 0.118 * math.cos(t), 0.198, 0.765 + 0.118 * math.sin(t)), 0.008, 0.026, 0.002, up=(0, 1, 0))
    a.lathe("cast", [(0, -0.015), (0.045, -0.015), (0.048, -0.010), (0.040, 0), (0.048, 0.010), (0.045, 0.015), (0, 0.015)], (mx, 0.198, 0.742), B, 24)
    for s in (-1, 1):
        a.bar("rubber", (px + 0.01, 0.198, 0.765 + s * 0.146), (mx + 0.005, 0.198, 0.742 + s * 0.047), 0.011, 0.008, 0.001)
    # Pressure switch, gauges, regulator, outlet, drain.
    a.rod("brass", (0.520, -0.05, 0.585), (0.520, -0.05, 0.700), 0.011, 12)
    K.tub(a, "black", [(0.075, 0.095, 0.010, 0.690), (0.080, 0.100, 0.012, 0.696), (0.076, 0.096, 0.012, 0.790), (0.06, 0.08, 0.01, 0.796)], at=(0.520, -0.05, 0))
    P.knob(a, "red", (0.520, -0.05, 0.795), 0.013, 0.026, U)
    a.rod("brass", (0.520, -0.05, 0.645), (0.520, -0.150, 0.645), 0.010, 12)
    a.lathe("black", [(0, 0), (0.024, 0), (0.024, 0.026), (0.018, 0.034), (0, 0.034)], (0.520, -0.130, 0.658), U, 18)
    K.dial(a, (0.470, -0.150, 0.700), 0.028, 0, 16, "BAR", 0.0, 0.7)
    K.dial(a, (0.578, -0.150, 0.700), 0.028, 0, 16, "BAR", 0.0)
    a.rod("brass", (0.470, -0.135, 0.655), (0.470, -0.135, 0.682), 0.006, 10)
    a.rod("brass", (0.578, -0.135, 0.655), (0.578, -0.135, 0.682), 0.006, 10)
    a.rod("brass", (0.465, -0.135, 0.652), (0.583, -0.135, 0.652), 0.0085, 10)
    a.lathe("brass", [(0, 0), (0.012, 0), (0.012, 0.018), (0.008, 0.020), (0.008, 0.038), (0, 0.038)], (0.520, -0.150, 0.645), F, 14)
    a.lathe("brass", [(0, 0), (0.010, 0), (0.010, 0.030), (0.006, 0.034), (0.006, 0.048), (0, 0.048)], (0.0, 0.0, zc - r + 0.004), (0, 0, -1), 12)
    a.text("CALDER AIR", (0.02, -0.228, 0.395), 0.082, "cfc7b2", "cond", mats=("tank",), wear=0.34, depth=0.06)
    a.text("200 L   10 BAR", (0.02, -0.222, 0.300), 0.034, "cfc7b2", "cond", mats=("tank",), wear=0.34, depth=0.06)
    a.tag("PRESSURE VESSEL", [["VOL", "200 L"], ["MAX WP", "11 BAR"], ["TEST", "HX 03/29"]], (-0.46, -0.224, 0.405), 0.105)
    a.warn("AUTO START", ["ISOLATE AND VENT", "BEFORE SERVICE"], (mx + 0.0, -0.170, 0.760), 0.10)
    hw.cable(a, "rubber", [(0.500, -0.02, 0.695), (0.46, 0.05, 0.66), (0.40, 0.06, 0.70), (mx + 0.02, 0.02, 0.878)], 0.006, 8, 7)


@prop("portable_generator", limit=1024, density=520, views={"detail": dict(az=-35, el=18, fov=36, at=(0.1, -0.1, 0.4), dist=1.4), "back": dict(az=150, el=18)})
def portable_generator(a):
    """Open-frame petrol generator: tube cradle, red tank, finned engine, alternator end, socket panel, wheels."""
    cast(a, "3b3f40")
    a.mat("tank", painted("8a2619", wear=0.6, rust=0.4, rough=0.35, dirt=0.5))
    a.mat("tube", painted("232526", wear=0.65, rust=0.5, rough=0.45, dirt=0.55))
    x0, x1, yw, z0, z1 = -0.400, 0.420, 0.270, 0.095, 0.555
    for s in (-1, 1):
        loop = geo.fillet([(x0, s * yw, z0), (x1, s * yw, z0), (x1, s * yw, z1), (x0, s * yw, z1)], 0.075, 6, True)
        a.tube("tube", loop, 0.0150, 12, closed=True)
    for x, z in ((x0 + 0.09, z0), (x1 - 0.09, z0), (x0, 0.36), (x1, 0.36), (x0 + 0.06, z1), (x1 - 0.06, z1)):
        a.rod("tube", (x, -yw, z), (x, yw, z), 0.0135, 12)
    for y in (-0.14, 0.14):
        a.bar("tube", (x0 + 0.08, y, z0 + 0.022), (x1 - 0.08, y, z0 + 0.022), 0.045, 0.024, 0.003)
    # Tank: pressed shell with a seam, cap, gauge.
    K.tub(a, "tank", [(0.520, 0.440, 0.060, 0.445), (0.570, 0.480, 0.075, 0.460), (0.585, 0.494, 0.080, 0.500), (0.600, 0.508, 0.083, 0.504), (0.600, 0.508, 0.083, 0.509), (0.585, 0.494, 0.080, 0.513), (0.560, 0.470, 0.080, 0.575), (0.480, 0.390, 0.075, 0.598), (0.30, 0.22, 0.06, 0.603)], at=(0.010, 0, 0), n=7)
    a.lathe("black", [(0, 0), (0.042, 0), (0.042, 0.008), (0.036, 0.012), (0, 0.013)], (0.09, 0.05, 0.602), n=24)
    for k in range(12):
        t = 2 * math.pi * k / 12
        a.box("black", (0.006, 0.006, 0.008), (0.09 + 0.042 * math.cos(t), 0.05 + 0.042 * math.sin(t), 0.606), (0, 0, math.degrees(t)), r=0.001, seg=1)
    a.lathe("chrome", [(0, 0.0045), (0.016, 0.0045), (0.018, 0.0), (0.021, 0.0), (0.020, 0.005)], (-0.12, -0.06, 0.6005), n=18)
    # Engine: crankcase, slanted finned barrel, cowl with recoil starter, air box, muffler, carburettor.
    K.tub(a, "cast", [(0.190, 0.200, 0.02, 0.130), (0.215, 0.225, 0.03, 0.150), (0.215, 0.225, 0.04, 0.290), (0.17, 0.18, 0.03, 0.315)], at=(0.175, 0.0, 0), n=4)
    d = V((0.0, -0.62, 0.78)).normalized()
    o = V((0.175, -0.04, 0.255))
    R = geo.aim(d, (1, 0, 0))
    for k in range(8):
        a.add(geo.rounded_box((0.150, 0.145, 0.0045), 0.002, 1), "cast", o + d * (0.030 + 0.0155 * k), R)
    a.add(geo.rounded_box((0.115, 0.110, 0.150), 0.006, 2), "cast", o + d * 0.085, R)
    a.add(geo.rounded_box((0.110, 0.105, 0.022), 0.006, 2), "cast", o + d * 0.168, R)
    a.lathe("ivory", [(0, 0), (0.0075, 0), (0.0075, 0.012), (0.0055, 0.014), (0.0055, 0.030), (0, 0.032)], o + d * 0.176, d, 10)
    a.lathe("cast", [(0, 0), (0.145, 0), (0.150, 0.008), (0.146, 0.055), (0.120, 0.066), (0, 0.066)], (0.282, 0.0, 0.265), R_, 40)
    a.lathe("tank", [(0, 0), (0.092, 0), (0.095, 0.005), (0.088, 0.028), (0.040, 0.034), (0, 0.034)], (0.347, 0.0, 0.265), R_, 34)
    for k in range(14):
        t = 2 * math.pi * k / 14
        a.box("void", (0.0012, 0.008, 0.036), (0.3488, 0.112 * math.cos(t), 0.265 + 0.112 * math.sin(t)), (90 - math.degrees(t) * -1, 0, 0), r=0, seg=1, texel=0.5)
    a.lathe("black", [(0, 0), (0.008, 0), (0.008, 0.055), (0, 0.055)], (0.395, -0.075, 0.312), (0, -1, 0.15), 10)
    a.rod("white", (0.378, -0.066, 0.303), (0.393, -0.095, 0.314), 0.0022, 6)
    K.tub(a, "black", [(0.130, 0.110, 0.015, 0.320), (0.140, 0.120, 0.020, 0.330), (0.140, 0.120, 0.020, 0.425), (0.115, 0.095, 0.015, 0.436)], at=(0.170, 0.175, 0), n=4)
    P.knob(a, "black", (0.170, 0.235, 0.385), 0.012, 0.016, B)
    a.lathe("alu", [(0, 0), (0.022, 0), (0.022, 0.060), (0, 0.060)], (0.175, 0.075, 0.345), B, 16)
    K.tub(a, "rust", [(0.235, 0.098, 0.030, -0.052), (0.250, 0.112, 0.036, -0.042), (0.250, 0.112, 0.036, 0.042), (0.235, 0.098, 0.030, 0.052)], at=(0.05, -0.188, 0.425), rot=(90, 0, 0), n=6)
    for k in range(5):
        a.add(geo.plate(geo.rrect(0.150, 0.006, 0.003), 0.002), "void", (0.05, -0.2415, 0.395 + 0.015 * k), geo.aim(F), texel=0.5)
    a.tube("rust", geo.spline([(0.150, -0.130, 0.380), (0.135, -0.165, 0.398), (0.110, -0.180, 0.415)], 5), 0.013, 10)
    a.lathe("rust", [(0.0, 0), (0.0145, 0), (0.0145, 0.030), (0.011, 0.030), (0.011, 0.004), (0, 0.004)], (-0.075, -0.205, 0.450), (-1, -0.4, 0.1), 14)
    # Alternator.
    a.lathe("cast", [(0, 0), (0.118, 0), (0.124, 0.008), (0.124, 0.205), (0.116, 0.215), (0, 0.215)], (0.070, 0, 0.255), L_, 36)
    for k in range(20):
        t = 2 * math.pi * k / 20
        a.box("cast", (0.190, 0.004, 0.012), (-0.036, 0.1275 * math.cos(t), 0.255 + 0.1275 * math.sin(t)), (90 + math.degrees(t), 0, 0), r=0.001, seg=1)
    a.lathe("black", [(0, 0), (0.118, 0), (0.114, 0.045), (0.095, 0.058), (0, 0.058)], (-0.145, 0, 0.255), L_, 34)
    for k in range(4):
        P.vents(a, "black", (-0.2035, 0.0, 0.205 + 0.033 * k), 0.12, 1, 0.01, 0.010, L_)
    # Socket panel on the near side.
    a.slab("charcoal", -0.350, -0.075, -0.285, -0.262, 0.175, 0.395, 0.006, 2)
    for k, x in enumerate((-0.300, -0.225)):
        a.add(geo.plate(geo.rrect(0.060, 0.072, 0.006), 0.006, r=0.002), "gray", (x, -0.2875, 0.245), geo.aim(F))
        a.lathe("black", [(0, 0), (0.020, 0), (0.022, 0.003), (0.022, 0.008), (0.018, 0.010), (0, 0.006)], (x, -0.290, 0.245), F, 18)
        for q in (-1, 1):
            a.box("void", (0.003, 0.001, 0.009), (x + q * 0.007, -0.2967, 0.247), r=0, seg=1, texel=0.5)
    K.dial(a, (-0.262, -0.2855, 0.340), 0.026, 0, 300, "V AC", 0.0)
    a.box("red", (0.022, 0.012, 0.030), (-0.130, -0.2895, 0.345), r=0.002)
    for k in range(2):
        a.lathe("black", [(0, 0), (0.009, 0), (0.009, 0.010), (0.006, 0.012), (0, 0.012)], (-0.150 + 0.036 * k, -0.2855, 0.285), F, 12)
        a.lathe(("red", "black")[k], [(0, 0), (0.008, 0), (0.010, 0.006), (0.010, 0.014), (0, 0.015)], (-0.150 + 0.036 * k, -0.2855, 0.215), F, 14)
    a.warn("CARBON MONOXIDE", ["NEVER RUN INDOORS", "HOT EXHAUST"], (-0.10, -0.2455, 0.540), 0.14, (0, -1, 0.25))
    a.text("HOLT 3500", (0.06, 0.2492, 0.545), 0.040, "cfc7b2", "slab", (0, 1, 0.12), mats=("tank",), wear=0.3, depth=0.03)
    a.text("HOLT 3500", (0.14, -0.2492, 0.545), 0.036, "cfc7b2", "slab", (0, -1, 0.12), mats=("tank",), wear=0.3, depth=0.03)
    # Wheel kit and fold-up handles.
    for s in (-1, 1):
        P.tyre(a, (-0.290, s * 0.335, 0.135), (0, s, 0), 0.135, 0.072, 0.55, hub="gray", style="car", lugs=22, n=34, nuts=4, depth=0.006)
        a.box("rubber", (0.055, 0.055, 0.085), (0.325, s * 0.270, 0.0425), r=0.010, seg=3)
        a.tube("tube", geo.fillet([(0.405, s * 0.302, 0.360), (0.480, s * 0.302, 0.390), (0.560, s * 0.302, 0.390)], 0.03, 4), 0.0125, 10)
        a.lathe("rubber", [(0, 0), (0.0165, 0), (0.0165, 0.095), (0, 0.098)], (0.478, s * 0.302, 0.390), R_, 14)
        a.box("steel", (0.045, 0.030, 0.050), (0.412, s * 0.288, 0.360), r=0.004)
    a.rod("steel", (-0.290, -0.33, 0.135), (-0.290, 0.33, 0.135), 0.0095, 12)
    for s in (-1, 1):
        a.slab("tube", -0.315, -0.265, s * 0.265 - 0.004, s * 0.265 + 0.004, 0.095, 0.160, 0.002)


# ---------------------------------------------------------------- benches and chests

@prop("workbench", density=330, views={"detail": dict(az=-30, el=18, fov=40, at=(-0.2, -0.05, 1.15), dist=2.1)})
def workbench(a):
    """Timber bench with lower shelf, steel vice, shadow board of tools, part drawers and cartons."""
    a.mat("top", wood("94703f", "553719", 0.12, wear=0.8, dirt=0.75))
    a.mat("frame", wood("a07d4e", "64451f", 0.05, wear=0.6, dirt=0.65, grey=0.25))
    a.mat("board", ply("a08355", "71502f", wear=0.5, dirt=0.5))
    a.mat("vice", painted("2f4556", wear=0.7, rust=0.5, rough=0.5, dirt=0.6, texture=1.0))
    a.mat("redbox", painted("84281c", wear=0.6, rust=0.5, rough=0.45, dirt=0.5))
    # Legs, rails, shelf.
    for x in (-0.930, 0.930):
        for y in (-0.285, 0.285):
            a.slab("frame", x - 0.045, x + 0.045, y - 0.045, y + 0.045, 0, 0.885, 0.004, 2, grain="z")
        for z in (0.24, 0.82):
            a.slab("frame", x - 0.020, x + 0.020, -0.240, 0.240, z - 0.050, z + 0.050, 0.003, grain="y")
    for y, z, h in ((-0.310, 0.835, 0.055), (0.310, 0.835, 0.055), (-0.290, 0.235, 0.045), (0.290, 0.235, 0.045)):
        a.slab("frame", -0.885, 0.885, y - 0.020, y + 0.020, z - h, z + h, 0.003)
    for k in range(4):
        P.plank(a, "frame", (-0.975, -0.215 + 0.1435 * k, 0.291), (0.975, -0.215 + 0.1435 * k, 0.291), 0.138, 0.021, bow=0.002)
    for k in range(5):
        P.plank(a, "top", (-1.000, -0.280 + 0.140 * k, 0.912), (1.000, -0.280 + 0.140 * k, 0.912), 0.1385, 0.052, bow=0.0015, rough=0.0016, seg=10)
    P.nails(a, [(x, -0.280 + 0.140 * k + q, 0.9385) for k in range(5) for x in (-0.93, 0.93) for q in (-0.035, 0.035)], r=0.0055)
    # Back board with battens.
    a.slab("board", -0.980, 0.980, 0.318, 0.332, 0.945, 2.145, 0.002)
    for x in (-0.93, 0.0, 0.93):
        a.slab("frame", x - 0.030, x + 0.030, 0.332, 0.350, 0.60, 2.140, 0.002, grain="z")
    a.slab("frame", -0.990, 0.990, 0.200, 0.320, 1.905, 1.925, 0.003)
    for x in (-0.80, 0.0, 0.80):
        a.bar("steel", (x, 0.316, 1.80), (x, 0.215, 1.903), 0.004, 0.022, 0.001)
    # Tools hung on nails with painted outlines.
    y = 0.308
    R = geo.aim(F)
    with a.frame((0, y, 0), (90, 0, 0)):   # local x right, y up, z towards the bench front
        for k, (x, z, l) in enumerate(((-0.86, 1.62, 0.30), (-0.77, 1.60, 0.26), (-0.69, 1.585, 0.22), (-0.62, 1.575, 0.19), (-0.56, 1.565, 0.16))):
            K.spanner(a, (x, z, 0.004), (0, 0, 180), l, "steel")
        K.hammer(a, (-0.40, 1.54, 0.010), (0, 0, 0), 0.34)
        K.hammer(a, (-0.27, 1.54, 0.010), (0, 0, 0), 0.29, head="steel", shaft="pine")
        for k in range(5):
            K.screwdriver(a, (-0.10 + 0.055 * k, 1.55 - 0.012 * k, 0.008), (0, 0, 180), 0.25 - 0.022 * k, ("red", "yellow", "black")[k % 3])
        K.pliers(a, (0.26, 1.55, 0.008), (0, 0, 180), 0.20, "red")
        K.pliers(a, (0.36, 1.55, 0.008), (0, 0, 180), 0.17, "blue")
        # Hand saw.
        a.add(geo.plate([(-0.02, 0.06), (0.40, 0.02), (0.40, 0.06), (-0.02, 0.165)], 0.0012), "steel", (0.47, 1.42, 0.006))
        a.add(geo.plate(geo.fillet([(-0.115, 0.05), (0.0, 0.045), (0.01, 0.17), (-0.05, 0.185), (-0.125, 0.16)], 0.022, 4, True), 0.022, [geo.rrect(0.040, 0.072, 0.018, at=(-0.065, 0.108))], 0.005, 2), "oak", (0.47, 1.42, 0.012))
        # Square and clamp.
        a.add(geo.plate([(0, 0), (0.26, 0), (0.26, 0.032), (0.035, 0.032), (0.035, 0.18), (0, 0.18)], 0.002), "steel", (0.52, 1.18, 0.004))
        for x in (-0.80, -0.66):
            a.add(geo.plate(geo.fillet([(0, 0), (0.10, 0), (0.10, 0.030), (0.030, 0.034), (0.030, 0.150), (0.10, 0.154), (0.10, 0.184), (0, 0.184)], 0.010, 2, True), 0.014, r=0.002), "iron", (x, 1.17, 0.010))
            a.rod("steel", (x + 0.078, 1.12, 0.010), (x + 0.078, 1.29, 0.010), 0.006, 8)
            a.rod("steel", (x + 0.052, 1.125, 0.010), (x + 0.104, 1.125, 0.010), 0.003, 6)
    hooks = [(-0.86, 1.755), (-0.77, 1.715), (-0.69, 1.69), (-0.40, 1.70), (-0.27, 1.675), (0.26, 1.64), (0.36, 1.63)]
    for x, z in hooks:
        a.rod("zinc", (x, 0.318, z), (x, 0.292, z + 0.004), 0.0022, 6)
    a.tube("rubber", hw.coil((0.80, 0.300, 1.62), 0.105, 4, 0.004, 1, 24, 0.06, 3), 0.0075, 8)
    a.rod("zinc", (0.80, 0.318, 1.72), (0.80, 0.265, 1.728), 0.004, 8)
    # Small-parts drawers on the bench.
    a.slab("charcoal", 0.500, 0.920, 0.150, 0.300, 0.940, 1.150, 0.003)
    for c in range(5):
        for r in range(4):
            x, z = 0.543 + 0.0835 * c, 0.968 + 0.051 * r
            a.slab("clear", x - 0.038, x + 0.038, 0.1435, 0.1465, z - 0.022, z + 0.022, 0.001)
            a.slab(("zinc", "brass", "void", "black")[(c * 3 + r) % 4], x - 0.037, x + 0.037, 0.1468, 0.1495, z - 0.021, z + 0.004, 0, texel=0.6)
            a.box("gray", (0.018, 0.006, 0.005), (x, 0.1415, z + 0.010), r=0.001, seg=1)
    # Vice.
    with a.frame((-0.62, -0.215, 0.940)):
        a.lathe("vice", [(0, 0), (0.072, 0), (0.076, 0.004), (0.076, 0.016), (0.055, 0.026), (0.048, 0.045), (0, 0.045)], (0, 0, 0), n=30)
        K.tub(a, "vice", [(0.085, 0.130, 0.02, 0.040), (0.075, 0.120, 0.02, 0.070), (0.080, 0.125, 0.015, 0.105), (0.070, 0.115, 0.012, 0.112)], at=(0, 0.015, 0))
        a.slab("vice", -0.065, 0.065, -0.030, 0.010, 0.085, 0.160, 0.008, 2)
        a.slab("vice", -0.032, 0.032, -0.185, -0.040, 0.060, 0.105, 0.006, 2)
        a.slab("vice", -0.065, 0.065, -0.125, -0.085, 0.085, 0.160, 0.008, 2)
        for yy in (-0.0335, -0.0815):
            a.slab("steel", -0.060, 0.060, yy - 0.0035, yy + 0.0035, 0.122, 0.162, 0.001)
        a.rod("steel", (0, -0.180, 0.082), (0, -0.030, 0.082), 0.010, 14)
        a.lathe("steel", [(0, 0), (0.016, 0), (0.016, 0.022), (0, 0.024)], (0, -0.100 - 0.030, 0.082), F, 16)
    # Red cantilever box, cartons on the shelf, coffee tin, rag, papers.
    with a.frame((0.12, -0.02, 0.939), (0, 0, -9)):
        K.tub(a, "redbox", [(0.430, 0.200, 0.008, 0.0), (0.436, 0.206, 0.010, 0.004), (0.436, 0.206, 0.010, 0.150), (0.430, 0.200, 0.010, 0.154), (0.300, 0.190, 0.012, 0.195), (0.10, 0.170, 0.010, 0.200)])
        P.d_pull(a, "chrome", (0, 0, 0.199), 0.16, 0.034, 0.0055, U)
        for x in (-0.14, 0.14):
            K.latch(a, (x, -0.103, 0.130), 0.028, 0.046)
    P.carton(a, (0.46, 0.36, 0.30), (-0.60, 0.02, 0.302), 5, "BEARINGS")
    P.carton(a, (0.38, 0.32, 0.24), (-0.12, -0.02, 0.302), -8)
    P.carton(a, (0.30, 0.26, 0.18), (-0.10, 0.0, 0.543), 12, "SEALS")
    a.box("redbox", (0.42, 0.26, 0.24), (0.46, 0.0, 0.423), (0, 0, 4), r=0.006)
    a.lathe("blue", [(0, 0), (0.145, 0), (0.150, 0.005), (0.160, 0.28), (0.165, 0.285), (0.165, 0.30), (0.155, 0.30), (0.140, 0.02), (0, 0.02)], (0.78, -0.02, 0.302), n=30)
    for k, (x, r) in enumerate(((-0.88, 0.040), (-0.78, 0.034), (0.02, 0.045), (0.30, 0.036), (0.66, 0.040))):
        P.can(a, ("zinc", "red", "blue", "green", "yellow")[k], (x, 0.262, 1.925), r, 0.12 + 0.02 * (k % 2))
    P.carton(a, (0.30, 0.10, 0.14), (-0.45, 0.262, 1.925), 2)
    P.paper_stack(a, (-0.18, -0.18, 0.939), 0.21, 0.297, 0.0, 24, 3, 2)
    a.add(geo.Soft((0.18, 0.14, 0.035), 0.014, (0, 0, 0.008), lump=0.022, seed=6, gather=0.01).mesh((12, 10, 3)), "webbing", (0.40, -0.21, 0.955), (0, 0, 30))
    K.tools(a, (-0.33, -0.18, 0.940), 0.16, 0.18, 3, 8)
    P.can(a, "zinc", (0.46, 0.06, 0.939), 0.042, 0.115)


def chest_drawer(a, n, x0, x1, z0, z1, y, mat="paint", tools=0):
    """Pressed drawer front with a full-width folded pull, tools visible when pulled."""
    P.drawer(a, n, mat, x0, x1, z0, z1, y, 0.42, 0.014, gap=0.004, inner="darkmetal", lined="rubber", corner=0.003)
    a.add(geo.sweep([(x0 + 0.02, y - 0.003, z1 - 0.012), (x1 - 0.02, y - 0.003, z1 - 0.012)], [(-0.006, -0.010), (0.004, -0.010), (0.004, 0.010), (-0.002, 0.010), (-0.002, -0.006), (-0.006, -0.006)], up=U), "alu", node=n)
    if tools:
        zb = z0 + (z1 - z0) * 0.08 + 0.004
        K.tools(a, ((x0 + x1) / 2, y + 0.17, zb), (x1 - x0) * 0.75, 0.24, tools, int(z0 * 100), node=n)


@prop("tool_chest", density=420, limit=2048, views={"open": dict(az=-28, el=22), "detail": dict(az=-30, el=18, fov=36, at=(0.1, -0.2, 0.85), dist=1.6)})
def tool_chest(a):
    """Mechanic's roll cabinet with top chest: ball-bearing drawers, hinged lid, castors, push bar, stickers."""
    a.mat("paint", painted("274862", wear=0.55, rust=0.4, rough=0.36, dirt=0.5))
    x0, x1, yf, yb = -0.535, 0.535, -0.245, 0.265
    z0, z1 = 0.135, 0.915
    P.carcass(a, "paint", x0, x1, yf, yb, z0, z1, 0.0016, 0.020, inner="darkmetal")
    a.slab("paint", x0, x1, yf, yb, z0 - 0.014, z0, 0.002)
    for x, t in ((-0.465, 25), (0.465, -40)):
        for y in (-0.185, 0.200):
            P.caster(a, (x, y, z0 - 0.014), 0.052, 0.030, t + (90 if y > 0 else 0), brake=y < 0)
    # Left bank of six, right bank of two deep drawers.
    xm = 0.205
    a.slab("paint", xm - 0.008, xm + 0.008, yf, yf + 0.02, z0 + 0.018, z1 - 0.018, 0.001)
    hs = (0.085, 0.085, 0.105, 0.125, 0.150, 0.160)
    z = z1 - 0.022
    for k, h in enumerate(hs):
        chest_drawer(a, f"Drawer{k}", x0 + 0.021, xm - 0.009, z - h, z - 0.004, yf - 0.012, tools=(4, 4, 5, 0, 4, 3)[k])
        z -= h
    z = z1 - 0.022
    for k, h in enumerate((0.300, 0.410)):
        chest_drawer(a, f"Side{k}", xm + 0.009, x1 - 0.021, z - h, z - 0.004, yf - 0.012, tools=3)
        z -= h
    # Push bar on the left end.
    a.tube("chrome", geo.fillet([(x0, -0.17, 0.80), (x0 - 0.048, -0.17, 0.80), (x0 - 0.048, 0.19, 0.80), (x0, 0.19, 0.80)], 0.03, 5), 0.0090, 12)
    for y in (-0.17, 0.19):
        a.lathe("chrome", [(0, 0), (0.020, 0), (0.019, 0.004), (0.010, 0.007)], (x0, y, 0.80), L_, 16)
    a.slab("rubber", x0 + 0.004, x1 - 0.004, yf + 0.004, yb - 0.004, z1, z1 + 0.005, 0.001)
    # Top chest.
    c0, c1, d0, d1, t0, t1 = -0.510, 0.510, -0.205, 0.250, 0.920, 1.195
    P.carcass(a, "paint", c0, c1, d0, d1, t0, t1, 0.0016, 0.018, top=False, inner="darkmetal")
    a.slab("darkmetal", c0 + 0.002, c1 - 0.002, d0 + 0.002, d1 - 0.002, 1.125, 1.127, 0)
    for r in range(2):
        for k in range(2):
            xa = c0 + 0.019 + k * 0.492
            zz = 0.940 + r * 0.094
            P.leaf(a, "paint", xa, xa + 0.489, zz, zz + 0.088, d0 - 0.012, 0.014, corner=0.003)
            a.add(geo.sweep([(xa + 0.02, d0 - 0.015, zz + 0.076), (xa + 0.469, d0 - 0.015, zz + 0.076)], [(-0.006, -0.010), (0.004, -0.010), (0.004, 0.010), (-0.002, 0.010), (-0.002, -0.006), (-0.006, -0.006)], up=U), "alu")
    a.slab("paint", c0, c1, d0, d0 + 0.0016, 1.130, t1, 0)
    K.tools(a, (-0.18, 0.02, 1.128), 0.52, 0.26, 7, 4)
    a.box("red", (0.26, 0.16, 0.05), (0.30, 0.04, 1.153), (0, 0, 6), r=0.006)
    for s in (-1, 1):
        K.bail(a, (s * 0.511, 0.02, 1.06), 0.11, 0.032, (s, 0, 0), mat="chrome", r=0.005)
    n = "Lid"
    K.tub(a, "paint", [(1.014, 0.448, 0.006, 1.236), (1.018, 0.452, 0.006, 1.198), (1.024, 0.458, 0.008, 1.197), (1.026, 0.460, 0.008, 1.200), (1.026, 0.460, 0.010, 1.232), (1.016, 0.450, 0.012, 1.244), (0.94, 0.38, 0.02, 1.246)], at=(0, 0.0225, 0), node=n)
    a.add(geo.rounded_box((0.16, 0.012, 0.018), 0.004, 2), "chrome", (0, d0 - 0.010, 1.213), node=n)
    a.pivot(n, (0, 0.2525, 1.198))
    for x in (-0.36, 0.36):
        a.cyl("zinc", 0.0055, 0.09, (x, 0.2555, 1.198), R_, 10)
    P.lock(a, (0.0, d0 - 0.0005, 1.165), 0.009)
    P.lock(a, (xm, yf - 0.0005, z1 - 0.011), 0.008)
    a.text("HALDEN PRO", (0.365, yf - 0.0125, 0.850), 0.028, "c9c4b2", "slab", mats=("paint",), wear=0.24)
    for k, (x, z, t, c, s) in enumerate(((0.28, 0.56, 8, "a3781c", "BAYOU DRAGWAY"), (0.41, 0.50, -12, "7a2a20", "TORQUE"), (0.33, 0.30, 4, "3a4f3c", "GLADES OIL"))):
        a.sheet(90, 45, [["box", 0, 0, 90, 45, c, "cfc8b4", 2], ["text", 45, 23, s, 13 if len(s) < 8 else 9.5, "d8d2bf", "slab", "mm", 0]], (x, yf - 0.0125, z), (0.085, 0.0425), up=(math.sin(math.radians(t)), 0, math.cos(math.radians(t))), node="Side1" if z < 0.58 else "Side0")


@prop("tool_trolley", limit=1024, density=520, views={"open": dict(az=-28, el=24), "detail": dict(az=-30, el=26, fov=36, at=(0, -0.1, 0.85), dist=1.4)})
def tool_trolley(a):
    """Red five-drawer service trolley: deep top tray of tools and parts, side handle, castors, rag."""
    a.mat("paint", painted("84281b", wear=0.6, rust=0.45, rough=0.38, dirt=0.5))
    x0, x1, yf, yb = -0.380, 0.380, -0.236, 0.250
    z0, z1 = 0.135, 0.800
    P.carcass(a, "paint", x0, x1, yf, yb, z0, z1, 0.0016, 0.020, inner="darkmetal")
    a.slab("paint", x0, x1, yf, yb, z0 - 0.012, z0, 0.002)
    for x, t in ((-0.315, 35), (0.315, -20)):
        for y in (-0.175, 0.190):
            P.caster(a, (x, y, z0 - 0.012), 0.052, 0.028, t + (70 if y > 0 else 0), brake=y < 0)
    z = z1 - 0.020
    for k, h in enumerate((0.100, 0.100, 0.115, 0.145, 0.165)):
        chest_drawer(a, f"Drawer{k}", x0 + 0.021, x1 - 0.021, z - h, z - 0.004, yf - 0.012, tools=(4, 5, 4, 0, 3)[k])
        z -= h
    # Top tray: a folded rim with rounded corners and a ribbed mat.
    K.tub(a, "paint", [(0.752, 0.478, 0.016, 0.800), (0.758, 0.484, 0.018, 0.802), (0.758, 0.484, 0.018, 0.865), (0.752, 0.478, 0.016, 0.870), (0.740, 0.466, 0.014, 0.866), (0.738, 0.464, 0.013, 0.812), (0.60, 0.36, 0.01, 0.810)], at=(0, 0.007, 0))
    a.slab("rubber", -0.360, 0.360, -0.215, 0.230, 0.810, 0.813, 0.001)
    for k in range(14):
        a.slab("rubber", -0.355, 0.355, -0.205 + 0.031 * k, -0.197 + 0.031 * k, 0.8128, 0.8142, 0, texel=0.6)
    K.tools(a, (-0.12, -0.02, 0.8145), 0.40, 0.34, 8, 5)
    with a.frame((0.24, 0.09, 0.814), (0, 0, 12)):
        K.tub(a, "charcoal", [(0.20, 0.14, 0.015, 0.0), (0.215, 0.155, 0.018, 0.045), (0.222, 0.162, 0.020, 0.046), (0.218, 0.158, 0.019, 0.050), (0.208, 0.148, 0.016, 0.046), (0.195, 0.135, 0.014, 0.006)])
        for k in range(16):
            x, y = -0.070 + 0.045 * (k % 4) + 0.006 * math.sin(k * 5), -0.045 + 0.030 * (k // 4)
            a.bolt(("zinc", "steel")[k % 2], (x, y, 0.010), (math.sin(k * 2.0), math.cos(k * 2.0), 0.7), 0.009)
    P.can(a, "blue", (0.31, -0.13, 0.814), 0.033, 0.118)
    a.lathe("yellow", [(0, 0), (0.026, 0), (0.028, 0.003), (0.028, 0.085), (0.010, 0.105), (0.004, 0.116), (0, 0.117)], (0.22, -0.15, 0.814), n=18)
    a.add(geo.Soft((0.20, 0.13, 0.030), 0.012, (0, 0, 0.006), lump=0.022, seed=9, gather=0.01).mesh((12, 9, 3)), "webbing", (-0.27, 0.15, 0.828), (0, 0, -20))
    a.tube("chrome", geo.fillet([(x0, -0.175, 0.775), (x0 - 0.072, -0.175, 0.800), (x0 - 0.072, 0.185, 0.800), (x0, 0.185, 0.775)], 0.035, 5), 0.0095, 12)
    a.text("HALDEN PRO", (0.25, yf - 0.0125, 0.715), 0.020, "cfc7b2", "slab", mats=("paint",), wear=0.24)
    P.lock(a, (x1 - 0.011, yf - 0.0005, z1 - 0.030), 0.007)


# ---------------------------------------------------------------- lifting gear

def chain(a, pts, link=0.034, r=0.0042, w=0.0115, mat="steel", node="Body", n=9, m=5):
    """Welded link chain hanging through the points."""
    path = geo.spline([V(p) for p in pts], 12) if len(pts) > 2 else [V(p) for p in pts]
    d, out, acc = [0.0], [path[0]], 0.0
    for p, q in zip(path, path[1:]):
        d.append(d[-1] + (q - p).length)
    total, step = d[-1], link - 2 * r * 1.05
    count = int(total / step)
    def at(s):
        for i in range(len(d) - 1):
            if d[i + 1] >= s:
                return path[i].lerp(path[i + 1], (s - d[i]) / max(1e-9, d[i + 1] - d[i]))
        return path[-1]
    for k in range(count):
        c0, c1 = at(k * step), at((k + 1) * step)
        c, t = (c0 + c1) / 2, (c1 - c0).normalized()
        ref = V((1, 0, 0)) if abs(t.x) < 0.8 else V((0, 1, 0))
        s0 = t.cross(ref).normalized()
        s1 = t.cross(s0).normalized()
        q = (s0 + s1).normalized() if k % 2 else (s0 - s1).normalized()
        h = link / 2 - w * 0.75
        loop = []
        for i in range(n):
            g = 2 * math.pi * i / n
            y = h * math.copysign(1, math.sin(g)) if abs(math.sin(g)) > 1e-6 else 0
            loop.append(c + q * (w * 0.72 * math.cos(g)) + t * (y + (w * 0.72) * math.sin(g)))
        a.tube(mat, loop, r, m, closed=True, node=node, texel=0.6)


def hook(a, c, size, axis=R_, mat="iron", node="Body", swivel=True):
    """Forged load hook in the x-z plane (or y-z): shank at c, pointing down. size is the throat."""
    ax = V(axis)
    path = [(0, 0), (0, -0.55), (0.10, -0.95), (0.42, -1.25), (0.78, -1.62), (0.74, -2.12), (0.30, -2.42), (-0.25, -2.34), (-0.62, -1.98), (-0.74, -1.56)]
    pts = [V(c) + ax * (x * size) + V((0, 0, z * size)) for x, z in geo.spline(path, 5)]
    n = len(pts)
    sc = [0.62 + 0.55 * math.sin(math.pi * min(1, (k / (n - 1)) * 1.25)) ** 1.2 if k < n * 0.78 else 0.62 + 0.55 * math.sin(math.pi * min(1, (k / (n - 1)) * 1.25)) ** 1.2 * 0.6 for k in range(n)]
    sc[-1] = 0.30
    a.add(geo.sweep(pts, geo.superellipse(size * 0.48, size * 0.62, 2.3, 14), up=V((0, 1, 0)) if abs(ax.x) > 0.5 else V((1, 0, 0)), scale=sc), mat, node=node)
    if swivel:
        a.lathe(mat, [(0, 0), (size * 0.44, 0), (size * 0.50, size * 0.10), (size * 0.50, size * 0.36), (size * 0.36, size * 0.50), (0, size * 0.50)], V(c) + V((0, 0, -size * 0.18)), n=22, node=node)
    # Spring latch across the mouth.
    side = V((0, 1, 0)) if abs(ax.x) > 0.5 else V((1, 0, 0))
    p, q = V(c) + ax * size * 0.02 + V((0, 0, -size * 0.80)), V(c) - ax * size * 0.66 + V((0, 0, -size * 1.66))
    a.add(geo.sweep([p, (p + q) / 2, q], geo.rrect(size * 0.34, size * 0.035, size * 0.01), up=(q - p).cross(side)), "zinc", node=node)


@prop("crane_hook", limit=1024, density=560, views={"detail": dict(az=-30, el=6, fov=34, at=(0, 0, 0.35), dist=1.5)})
def crane_hook(a):
    """Overhead-crane hook block: twin sheaves between striped cheek plates, wire rope, forged hook."""
    a.mat("cheek", painted("a87f1c", wear=0.65, rust=0.6, rough=0.5, dirt=0.55))
    a.mat("wire", bare("5d5b55", 0.5, rust=0.5, dirt=0.6, brushed=0.0, oil=0.6))
    zc = 0.735
    o = []
    for k in range(25):
        t = math.radians(-18 + 216 * k / 24)
        o.append((0.245 * math.cos(t) * 1.04, zc + 0.185 * math.sin(t)))
    o += [(-0.150, 0.545), (-0.110, 0.525), (0.110, 0.525), (0.150, 0.545)]
    for s in (-1, 1):
        P.prism(a, "cheek", o, s * 0.098 - 0.007, s * 0.098 + 0.007, "y", r=0.004, seg=2)
        for x in (-0.13, 0.13):
            a.lathe("steel", [(0, 0), (0.052, 0), (0.050, 0.004), (0.034, 0.006), (0.030, 0.014), (0, 0.015)], (x, s * 0.105, zc + 0.02), (0, s, 0), 24)
        a.bolt("steel", (0, s * 0.105, 0.580), (0, s, 0), 0.020)
        for x in (-0.215, 0.215):
            a.bolt("steel", (x, s * 0.105, zc + 0.05), (0, s, 0), 0.012)
        a.sheet(500, 90, [["poly", [[k * 90, 0], [k * 90 + 45, 0], [k * 90 + 5, 90], [k * 90 - 40, 90]], "1d1b18"] for k in range(7)], (0, s * 0.1052, 0.665), (0.50, 0.09), (0, s, 0), part=False, mats=("cheek",), wear=0.34)
        a.text("SWL 10 T", (0, s * 0.1052, 0.825), 0.050, "1d1b18", "slab", (0, s, 0), mats=("cheek",), wear=0.30)
    for x in (-0.13, 0.13):
        for y in (-0.040, 0.040):
            a.lathe("iron", [(0.028, -0.030), (0.110, -0.030), (0.112, -0.026), (0.094, -0.009), (0.090, 0), (0.094, 0.009), (0.112, 0.026), (0.110, 0.030), (0.028, 0.030)], (x, y, zc + 0.02), B, 36)
    # Falls of rope coming up from the sheaves.
    for x in (-0.13, 0.13):
        for y in (-0.040, 0.040):
            for s in (-1, 1):
                pts = [(x + s * 0.097 * math.cos(t), y, zc + 0.02 + 0.097 * math.sin(t)) for t in [-math.pi / 2 + math.pi / 2 * k / 8 for k in range(9)]]
                pts += [(x + s * (0.097 - 0.012 * k / 6), y, zc + 0.02 + (1.220 - zc - 0.02) * k / 6) for k in range(1, 7)]
                K.rope(a, pts, 0.0082, "wire", 3, 1, pitch=0.05)
    a.box("iron", (0.200, 0.165, 0.060), (0, 0, 0.555), r=0.012, seg=3)
    a.lathe("steel", [(0, 0), (0.050, 0), (0.056, 0.006), (0.056, 0.020), (0.050, 0.026), (0, 0.026)], (0, 0, 0.500), n=26)
    hook(a, (0, 0, 0.490), 0.195)


@prop("chain_assembly", limit=1024, density=620, views={"detail": dict(az=-30, el=-4, fov=34, at=(0.05, 0, 1.8), dist=1.4)})
def chain_assembly(a):
    """Hand chain hoist on its hook: geared body, load wheel covers, long hand loop, load hook low down."""
    a.mat("cover", painted("a87f1c", wear=0.6, rust=0.5, rough=0.42, dirt=0.5))
    a.mat("link", bare("6f706d", 0.42, rust=0.45, dirt=0.5, brushed=0.0, oil=0.5))
    zc = 1.800
    ax = B
    # Body: stacked drums along y with a flat hand-wheel cover at the front.
    a.lathe("cover", [(0, -0.060), (0.100, -0.060), (0.110, -0.052), (0.110, -0.004), (0.104, 0.002), (0.104, 0.060), (0, 0.060)], (0.03, 0.035, zc), B, 40)
    a.lathe("cover", [(0, 0), (0.092, 0), (0.092, 0.018), (0.078, 0.034), (0.030, 0.040), (0, 0.040)], (0.03, 0.095, zc), B, 34)
    a.lathe("cover", [(0.118, 0), (0.142, 0), (0.148, 0.006), (0.148, 0.046), (0.140, 0.054), (0.060, 0.062), (0, 0.062)], (0.03, -0.030, zc), F, 48)
    a.lathe("steel", [(0, 0), (0.034, 0), (0.034, 0.010), (0.026, 0.014), (0, 0.014)], (0.03, -0.090, zc), F, 22)
    a.lathe("iron", [(0.115, 0), (0.145, 0.002), (0.130, 0.014), (0.145, 0.026), (0.115, 0.028)], (0.03, -0.104, zc), F, 40)
    for k in range(6):
        t = 2 * math.pi * k / 6
        a.bar("iron", (0.03, -0.118, zc), (0.03 + 0.120 * math.cos(t), -0.118, zc + 0.120 * math.sin(t)), 0.010, 0.022, 0.003, up=(0, 1, 0))
        a.bolt("steel", (0.03 + 0.080 * math.cos(t + 0.5), 0.1135, zc + 0.080 * math.sin(t + 0.5)), B, 0.008)
    a.lathe("steel", [(0, 0), (0.020, 0), (0.020, 0.018), (0.013, 0.024), (0, 0.024)], (0.03, -0.130, zc), F, 18)
    # Top yoke and hook (upright, so drawn inverted).
    a.box("iron", (0.090, 0.085, 0.034), (0.03, 0.0, zc + 0.122), r=0.008, seg=2)
    path = [(0, 0), (0, 0.030), (0.020, 0.050), (0.040, 0.078), (0.032, 0.112), (0.0, 0.124), (-0.030, 0.108), (-0.040, 0.082)]
    pts = [V((0.03 + x, 0, zc + 0.132 + z)) for x, z in geo.spline(path, 5)]
    a.add(geo.sweep(pts, geo.superellipse(0.022, 0.028, 2.3, 12), up=(0, 1, 0), scale=[1.0 - 0.45 * (k / (len(pts) - 1)) ** 2 for k in range(len(pts))]), "iron")
    a.sheet(100, 100, [["text", 50, 34, "1.5 T", 32, "1d1b18", "slab", "mm", 0], ["text", 50, 64, "HALDEN LIFT", 13, "1d1b18", "cond", "mm", 0]], (0.03, 0.1352, zc), (0.12, 0.12), B, part=False, mats=("cover",), wear=0.26, depth=0.04)
    # Load chain to the lower hook.
    chain(a, [(0.065, 0.035, zc - 0.095), (0.065, 0.035, 0.560)], 0.038, 0.0046, 0.0125, "link")
    a.box("iron", (0.050, 0.044, 0.050), (0.065, 0.035, 0.535), r=0.010, seg=3)
    hook(a, (0.065, 0.035, 0.510), 0.062)
    # Slack side ends in a stop ring.
    chain(a, [(-0.005, 0.035, zc - 0.095), (-0.008, 0.035, 1.30), (-0.004, 0.035, 1.05)], 0.038, 0.0046, 0.0125, "link")
    a.tube("iron", [(-0.004 + 0.018 * math.cos(t), 0.035, 1.030 + 0.018 * math.sin(t)) for t in [2 * math.pi * k / 14 for k in range(14)]], 0.005, 7, closed=True)
    # Hand loop from the front wheel down to the floor.
    x0, x1 = 0.03 - 0.128, 0.03 + 0.128
    y = -0.118
    chain(a, [(x1, y, zc), (x1 + 0.010, y, 1.30), (x1 + 0.050, y - 0.005, 0.70), (x1 + 0.090, y - 0.010, 0.16), (x1 + 0.060, y - 0.01, 0.030), (0.10, y, 0.012), (-0.02, y + 0.01, 0.012), (-0.085, y, 0.06), (x0 + 0.005, y, 0.60), (x0, y, 1.20), (x0, y, zc)], 0.036, 0.0032, 0.0115, "link", n=8, m=4)
