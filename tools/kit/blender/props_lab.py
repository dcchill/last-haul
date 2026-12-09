"""
Research and medical dressing (batch requirements 41-60). Frame and registration as in
props.py: origin on the floor (or counter), front +z; wall props have their back at z = 0.
"""
import math

import components as C
from props import GALV, PL_BLACK, PL_BLUE, PL_WHITE, PL_YELLOW, RUBBER, STAIN, dressing

CHROME = "pbr_steel_chrome"
CLEAR = "pbr_glass_clear"
SMOKED = "pbr_glass_smoked"
FROSTED = "pbr_glass_frosted"
PL_GREY = "pbr_plastic_grey"
PL_RED = "pbr_plastic_red"
AGAR = "pbr_biological_pale"
WHITE = "pbr_metal_painted_white"
BLUE = "pbr_metal_painted_blue"
CURTAIN = "pbr_fabric_green"


@dressing("pipette_stand", "small", (0.174, 0.36, 0.174), surface="wood")
def pipette_stand(a):
    """Round carousel: weighted foot, spindle, a crown holding four hanging micropipettes."""
    p = a.body
    C.lathe(p, PL_WHITE, (0, 0, 0), [(0, 0), (0.09, 0), (0.09, 0.012), (0.06, 0.028), (0, 0.028)])
    p.tube(PL_WHITE, (0, 0.02, 0), (0, 0.3, 0), 0.016, sides=8)
    C.lathe(p, PL_WHITE, (0, 0, 0), [(0, 0.276), (0.062, 0.276), (0.062, 0.296), (0, 0.296)], sides=8)
    for k in range(4):
        with p.at((0, 0, 0), (0, 45 + k * 90, 0)):
            z = 0.085
            p.box(PL_WHITE, (0, 0.286, 0.066), (0.016, 0.01, 0.03))
            p.box(PL_BLUE, (0, 0.295, z), (0.03, 0.018, 0.03))      # finger rest and collar
            p.tube(PL_BLUE, (0, 0.3, z), (0, 0.34, z), 0.008, sides=6)       # plunger
            p.tube(PL_BLUE, (0, 0.34, z), (0, 0.36, z), 0.012, sides=6)      # button
            p.tube(PL_WHITE, (0, 0.18, z), (0, 0.29, z), 0.011, 0.014, sides=8)
            p.tube(PL_WHITE, (0, 0.105, z), (0, 0.182, z), 0.004, 0.008, sides=6)


@dressing("tip_box", "small", ((-0.062, 0.0, -0.058), (0.062, 0.162, 0.043)), surface="wood")
def tip_box(a):
    """Rack of pipette tips in a shallow box, its lid hinged up at the back."""
    p = a.body
    p.shell(PL_BLUE, PL_BLUE, (0, 0.033, 0), (0.12, 0.066, 0.082), "+y", 0.006, 0.003, depth=0.024)
    for i in range(6):
        for j in range(4):
            x, z = -0.043 + i * 0.0172, -0.026 + j * 0.0172
            p.tube(PL_WHITE, (x, 0.04, z), (x, 0.074, z), 0.0035, 0.0062, sides=5, caps="b")
    lid = a.part("Lid", (0, 0.066, -0.041)).swing((1, 0, 0), 100)
    with lid.at((0, 0.064, -0.041), (-14, 0, 0)):
        lid.box(PL_BLUE, (0, 0.05, -0.004), (0.122, 0.1, 0.008), 0.002)
        for x in (-0.058, 0.058):
            lid.box(PL_BLUE, (x, 0.05, 0.004), (0.006, 0.1, 0.014))


@dressing("test_tube_rack", "small", (0.26, 0.145, 0.1), surface="glass")
def test_tube_rack(a):
    """Two-tier rack with eight capped tubes, a gap or two where one was taken."""
    p = a.body
    for x in (-0.123, 0.123):
        p.box(PL_BLUE, (x, 0.045, 0), (0.014, 0.09, 0.1), 0.003)
    p.box(PL_BLUE, (0, 0.014, 0), (0.24, 0.008, 0.094))
    for z in (-0.03, 0.03):
        p.box(PL_BLUE, (0, 0.074, z), (0.24, 0.008, 0.02))
    for i, tall in enumerate((0.12, 0.12, None, 0.12, 0.135, 0.12, None, 0.12, 0.135, 0.12)):
        if tall is None:
            continue
        x = -0.1 + i * 0.0222
        C.lathe(p, CLEAR, (x, 0, 0), [(0, 0.016), (0.0075, 0.024), (0.0085, 0.034), (0.0085, tall)], sides=6)
        p.tube(PL_BLUE, (x, tall - 0.004, 0), (x, tall + 0.01, 0), 0.0105, sides=6)


def _dish(p, c, rot=(0, 0, 0), lid=True):
    with p.at(c, rot):
        C.lathe(p, CLEAR, (0, 0, 0), [(0, 0), (0.044, 0), (0.044, 0.014)] + ([(0.046, 0.014), (0, 0.016)] if lid else [(0.041, 0.014), (0.041, 0.003)]), sides=12)
        C.lathe(p, AGAR, (0, 0, 0), [(0.038, 0.002), (0.038, 0.007), (0, 0.007)], sides=12)


@dressing("petri_stack", "small", {"": ((-0.056, 0.0, -0.047), (0.052, 0.08, 0.047)),
          "disturbed": ((-0.151, 0.0, -0.101), (0.15, 0.084, 0.09))}, surface="glass", variants=("", "disturbed"))
def petri_stack(a, variant):
    """Stack of lidded dishes with agar; "disturbed" has toppled and scattered ones."""
    p = a.body
    if variant == "":
        for i, (x, z) in enumerate(((0, 0), (0.004, 0.002), (-0.005, 0), (0.003, -0.001), (-0.01, 0))):
            _dish(p, (x, i * 0.0158, z))
        return
    for i, (x, z) in enumerate(((-0.01, -0.02), (0.002, -0.014))):
        _dish(p, (x - 0.02, i * 0.0158, z))
    _dish(p, (0.103, 0.0, -0.05), lid=False)
    _dish(p, (-0.105, 0.0, 0.043))
    _dish(p, (0.055, 0.043, 0.035), (0, 0, 68))


@dressing("wash_bottle", "small", ((-0.037, 0.0, -0.037), (0.082, 0.235, 0.037)), surface="wood")
def wash_bottle(a):
    """Squeeze bottle with a red screw cap and the long bent delivery spout."""
    p = a.body
    C.lathe(p, PL_WHITE, (0, 0, 0), [(0, 0), (0.033, 0), (0.037, 0.008), (0.037, 0.13), (0.03, 0.155), (0.017, 0.168), (0.017, 0.18)])
    p.tube(PL_RED, (0, 0.175, 0), (0, 0.197, 0), 0.022, sides=12, ch=0.003)
    p.path(PL_RED, [(0, 0.19, 0), (0, 0.225, 0), (0.022, 0.235, 0), (0.08, 0.2, 0)], 0.0045, sides=6)


def _knob(p, mat, mark, x, y, z, r):
    p.tube(mat, (x, y, z), (x, y, z + 0.018), r, sides=10, ch=0.003)
    p.box(mark, (x, y + r * 0.45, z + 0.0185), (0.004, r * 0.8, 0.004))


@dressing("magnetic_stirrer", "small", ((-0.095, 0.0, -0.115), (0.095, 0.25, 0.133)))
def magnetic_stirrer(a):
    """Low square drive base with two front knobs and a conical flask on the plate."""
    p = a.body
    p.box(STAIN, (0, 0.042, 0), (0.19, 0.072, 0.23), 0.012)
    for x in (-0.07, 0.07):
        for z in (-0.09, 0.09):
            p.tube(STAIN, (x, 0, z), (x, 0.012, z), 0.012, sides=6)
    C.lathe(p, STAIN, (0, 0, -0.025), [(0.08, 0.074), (0.08, 0.09), (0, 0.09)], sides=14)
    for x in (-0.045, 0.045):
        _knob(p, STAIN, STAIN, x, 0.04, 0.115, 0.022)
    C.lathe(p, CLEAR, (0, 0, -0.025), [(0, 0.092), (0.052, 0.092), (0.056, 0.104), (0.019, 0.197), (0.017, 0.24), (0.022, 0.25)], sides=12)
    p.box(CLEAR, (0, 0.097, -0.025), (0.036, 0.008, 0.01))


@dressing("lab_hot_plate", "small", ((-0.115, 0.0, -0.135), (0.115, 0.108, 0.148)))
def lab_hot_plate(a):
    """Square ceramic heating top standing proud on a sloped-front control body."""
    p = a.body
    with p.at((0, 0, 0)):
        p.extrude(WHITE, [(-0.135, 0.012), (0.135, 0.012), (0.135, 0.035), (0.095, 0.082), (-0.135, 0.082)], 0.23, axis="x", ch=0.004)
    for x in (-0.09, 0.09):
        for z in (-0.11, 0.11):
            p.tube(PL_BLACK, (x, 0, z), (x, 0.016, z), 0.014, sides=6)
    p.box(PL_BLACK, (0, 0.087, -0.028), (0.17, 0.012, 0.17))
    p.box(PL_BLACK, (0, 0.099, -0.028), (0.215, 0.018, 0.2), 0.004)
    with p.at((0, 0.059, 0.115), (-40, 0, 0)):
        for x in (-0.065, 0.065):
            _knob(p, PL_BLACK, WHITE, x, 0, 0, 0.02)
        p.box(PL_BLACK, (0, 0.002, 0.002), (0.055, 0.025, 0.008))


@dressing("vortex_mixer", "small", (0.15, 0.17, 0.17))
def vortex_mixer(a):
    """Squat weighted foot, tapered motor body and the rubber cup that takes the tube."""
    p = a.body
    for x in (-0.055, 0.055):
        for z in (-0.065, 0.065):
            p.tube(RUBBER, (x, 0, z), (x, 0.018, z), 0.016, sides=8)
    p.box(BLUE, (0, 0.036, 0), (0.15, 0.042, 0.17), 0.014)
    C.lathe(p, BLUE, (0, 0, -0.008), [(0.064, 0.05), (0.048, 0.12), (0, 0.12)], sides=12)
    p.tube(RUBBER, (0, 0.115, -0.008), (0, 0.135, -0.008), 0.018, sides=10)
    C.lathe(p, RUBBER, (0, 0, -0.008), [(0, 0.13), (0.026, 0.132), (0.04, 0.17), (0.032, 0.17), (0.012, 0.145), (0, 0.145)], sides=12)
    p.tube(RUBBER, (0, 0.037, 0.082), (0, 0.037, 0.0875), 0.016, sides=10, caps="b")


@dressing("analytical_balance", "small", ((-0.11, 0.0, -0.17), (0.11, 0.335, 0.17)), surface="glass")
def analytical_balance(a):
    """Precision balance: sloped control front, round pan inside a glazed draft shield."""
    p = a.body
    p.extrude(PL_WHITE, [(-0.17, 0.014), (0.17, 0.014), (0.17, 0.045), (0.09, 0.095), (-0.17, 0.095)], 0.22, axis="x", ch=0.005)
    for x in (-0.085, 0.085):
        for z in (-0.14, 0.14):
            p.tube(PL_WHITE, (x, 0, z), (x, 0.018, z), 0.014, sides=8)
    with p.at((0, 0.07, 0.13), (-58, 0, 0)):
        p.box(SMOKED, (0, 0.006, 0.002), (0.1, 0.036, 0.008))
        for x in (-0.08, -0.062, 0.062, 0.08):
            p.box(PL_WHITE, (x, 0.0, 0.004), (0.013, 0.018, 0.008))
    # pan
    p.tube(PL_WHITE, (0, 0.09, -0.04), (0, 0.125, -0.04), 0.008, sides=8)
    p.tube(PL_WHITE, (0, 0.123, -0.04), (0, 0.131, -0.04), 0.045, sides=12, ch=0.002)
    # shield: corner posts, panes, roof; the right-hand pane slides back
    x0, z0, z1, top = 0.095, -0.15, 0.07, 0.32
    for x in (-x0, x0):
        for z in (z0, z1):
            p.box(PL_WHITE, (x, (0.09 + top) / 2, z), (0.014, top - 0.09, 0.014))
    p.box(PL_WHITE, (0, top + 0.006, (z0 + z1) / 2), (0.208, 0.018, z1 - z0 + 0.018), 0.004)
    for z, hint in ((z1, 1), (z0, -1)):
        p.quad(SMOKED, [(-x0, 0.095, z), (x0, 0.095, z), (x0, top, z), (-x0, top, z)], (0, 0, hint))
    p.quad(SMOKED, [(-x0, 0.095, z0), (-x0, 0.095, z1), (-x0, top, z1), (-x0, top, z0)], (-1, 0, 0))
    door = a.part("Shield", (x0, 0.095, z1)).slide((0, 0, -0.14))
    door.quad(SMOKED, [(x0, 0.095, z0), (x0, 0.095, z1), (x0, top, z1), (x0, top, z0)], (1, 0, 0))
    door.box(PL_WHITE, (x0 + 0.008, 0.2, z1 - 0.03), (0.008, 0.045, 0.012), 0.002)
    p.tube(PL_WHITE, (0, top + 0.012, -0.04), (0, top + 0.015, -0.04), 0.02, sides=8, caps="b")


@dressing("lab_timer", "small", (0.092, 0.082, 0.056), surface="wood")
def lab_timer(a):
    """Wedge-shaped bench timer: big readout over three buttons, with a top start key."""
    p = a.body
    p.extrude(PL_WHITE, [(-0.028, 0.0), (0.028, 0.0), (0.028, 0.01), (0.006, 0.074), (-0.016, 0.074)], 0.092, axis="x", ch=0.003)
    slope = -math.degrees(math.atan2(0.022, 0.064))
    with p.at((0, 0.042, 0.017), (slope, 0, 0)):
        p.box(PL_BLACK, (0, 0.01, 0.001), (0.07, 0.032, 0.006))
        for x in (-0.026, 0.0, 0.026):
            p.box(PL_BLACK, (x, -0.02, 0.002), (0.017, 0.011, 0.007), 0.002)
    p.box(PL_BLACK, (0, 0.077, -0.005), (0.036, 0.01, 0.014), 0.003)


@dressing("sharps_container", "small", (0.19, 0.27, 0.14), surface="wood")
def sharps_container(a):
    """Tapered yellow bin, red lid with its drop chute and flap."""
    p = a.body
    p.extrude(PL_YELLOW, [(-0.082, 0.0), (0.082, 0.0), (0.092, 0.2), (-0.092, 0.2)], 0.13, ch=0.008)
    p.box(PL_RED, (0, 0.213, 0), (0.19, 0.032, 0.14), 0.008)
    p.shell(PL_RED, PL_RED, (0, 0.245, -0.005), (0.12, 0.036, 0.09), "+y", 0.012, 0.004)
    flap = a.part("Flap", (0, 0.262, -0.038)).swing((1, 0, 0), 70)
    flap.box(PL_RED, (0, 0.266, -0.005), (0.11, 0.008, 0.072), 0.002)
    p.box(PL_RED, (0, 0.1, 0.067), (0.07, 0.07, 0.006))


@dressing("glove_dispenser", "small", (0.274, 0.4, 0.14), anchor="wall", surface="wood")
def glove_dispenser(a):
    """Triple wall dispenser of white glove boxes, each with an open slot showing blue gloves;
    one glove is pulled half out."""
    p = a.body
    for x in (-0.133, 0.133):
        p.box(PL_WHITE, (x, 0.2, 0.06), (0.008, 0.4, 0.12))
    for y in (0.006, 0.136, 0.266, 0.394):
        p.box(PL_WHITE, (0, y, 0.063), (0.27, 0.012, 0.126))
    for y in (0.071, 0.201, 0.331):
        p.box(PL_WHITE, (0, y, 0.058), (0.252, 0.108, 0.108), 0.006)
        with p.at((0, y, 0.114)):
            p.extrude(PL_BLUE, [(-0.065, -0.012), (-0.042, -0.028), (0.042, -0.028), (0.065, -0.012), (0.065, 0.012), (0.042, 0.028), (-0.042, 0.028), (-0.065, 0.012)], 0.006)
    with p.at((0.006, 0.205, 0.122), (-8, 0, 10)):
        p.box(PL_BLUE, (0, -0.025, 0.006), (0.056, 0.06, 0.008), 0.002)
        for k in range(4):
            p.box(PL_BLUE, (-0.021 + k * 0.014, -0.072, 0.006), (0.01, 0.045, 0.008))
        p.box(PL_BLUE, (0.034, -0.035, 0.006), (0.014, 0.034, 0.008), rot=(0, 0, 35))


@dressing("scrub_sink", "medium", ((-0.62, 0.0, -0.3), (0.62, 1.46, 0.3)), pen=14.0)
def scrub_sink(a):
    """Two-station stainless scrub trough: deep basin, tall splashback, gooseneck taps with
    elbow levers, knee panel and legs."""
    p = a.body
    p.shell(STAIN, STAIN, (0, 0.8, 0.03), (1.24, 0.34, 0.54), "+y", 0.04, 0.012, depth=0.27)
    p.box(STAIN, (0, 1.17, -0.27), (1.24, 0.5, 0.06), 0.01)
    p.box(STAIN, (0, 1.44, -0.235), (1.24, 0.04, 0.13), 0.01)
    for x in (-0.55, 0.55):
        for z in (-0.19, 0.25):
            p.tube(STAIN, (x, 0.012, z), (x, 0.66, z), 0.025, sides=8)
            p.tube(RUBBER, (x, 0.0, z), (x, 0.02, z), 0.034, sides=8)
        p.box(STAIN, (x, 0.2, 0.03), (0.03, 0.03, 0.46))
    p.box(STAIN, (0, 0.5, 0.27), (1.13, 0.26, 0.02), 0.004)
    for x in (-0.3, 0.3):
        p.box(RUBBER, (x, 0.5, 0.288), (0.3, 0.17, 0.018), 0.006)
        p.tube(CHROME, (x, 1.17, -0.245), (x, 1.17, -0.2), 0.04, sides=10)
        p.path(CHROME, [(x, 1.17, -0.21), (x, 1.31, -0.18), (x, 1.34, -0.07), (x, 1.31, 0.02), (x, 1.24, 0.03)], 0.018, sides=8)
        p.tube(CHROME, (x, 1.215, 0.03), (x, 1.245, 0.03), 0.027, sides=8)
        for s in (-1, 1):
            p.tube(CHROME, (x + s * 0.1, 1.1, -0.245), (x + s * 0.1, 1.1, -0.19), 0.018, sides=8)
            p.box(CHROME, (x + s * 0.13, 1.1, -0.18), (0.11, 0.024, 0.014), 0.004)
    for x in (-0.12, 0.12):
        p.box(CHROME, (x, 1.12, -0.222), (0.09, 0.15, 0.036), 0.008)    # soap dispensers
    a.col((0, 0.5, 0.03), (1.24, 0.95, 0.54))
    a.col((0, 1.2, -0.27), (1.24, 0.52, 0.06))


@dressing("privacy_screen", "medium", ((-0.885, 0.0, -0.144), (0.885, 1.75, 0.144)), pen=3.0)
def privacy_screen(a):
    """Three hinged fabric panels in a shallow zigzag, tube frames on casters."""
    p = a.body
    pts = [(-0.88, -0.11), (-0.3, 0.1), (0.3, -0.1), (0.88, 0.11)]
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        d = math.hypot(x1 - x0, z1 - z0)
        ux, uz = (x1 - x0) / d, (z1 - z0) / d
        ends = [(x0 + ux * 0.022, z0 + uz * 0.022), (x1 - ux * 0.022, z1 - uz * 0.022)]
        for x, z in ends:
            p.tube(STAIN, (x, 0.11, z), (x, 1.75, z), 0.016, sides=8)
            C.caster(p, RUBBER, STAIN, x, z, 0.045, sides=8)
        for y in (0.2, 1.73):
            p.tube(STAIN, (ends[0][0], y, ends[0][1]), (ends[1][0], y, ends[1][1]), 0.012, sides=6)
        # gathered curtain: shallow alternating pleats
        n = 8
        prev = None
        for i in range(n + 1):
            f = i / n
            x = ends[0][0] + (ends[1][0] - ends[0][0]) * (0.03 + 0.94 * f)
            z = ends[0][1] + (ends[1][1] - ends[0][1]) * (0.03 + 0.94 * f)
            off = 0.016 if i % 2 else -0.016
            cur = (x - uz * off, z + ux * off)
            if prev:
                for hint in ((-uz, 0, ux), (uz, 0, -ux)):
                    p.quad(CURTAIN, [(prev[0], 0.24, prev[1]), (cur[0], 0.24, cur[1]), (cur[0], 1.7, cur[1]), (prev[0], 1.7, prev[1])], hint)
            prev = cur
        for k in (1, 3, 5, 7):
            f = 0.03 + 0.94 * k / n
            x = ends[0][0] + (ends[1][0] - ends[0][0]) * f
            z = ends[0][1] + (ends[1][1] - ends[0][1]) * f
            p.box(STAIN, (x - uz * 0.008, 1.715, z + ux * 0.008), (0.02, 0.04, 0.028))
        a.col(((x0 + x1) / 2, 0.88, (z0 + z1) / 2), (abs(x1 - x0), 1.72, 0.07))


@dressing("exam_lamp", "medium", ((-0.27, 0.0, -0.25), (0.27, 1.72, 0.5)))
def exam_lamp(a):
    """Mobile examination lamp: five-star base, column, bent gooseneck and a bell head."""
    p = a.body
    for k in range(5):
        t = math.radians(k * 72 - 90)
        end = (math.cos(t) * 0.25, 0.075, math.sin(t) * 0.25)
        C.strut(p, WHITE, (0, 0.11, 0), end, 0.045, 0.03, side=(-math.sin(t), 0, math.cos(t)))
        p.tube(RUBBER, (end[0], 0.0, end[2]), (end[0], 0.08, end[2]), 0.028, sides=8)
    p.tube(WHITE, (0, 0.08, 0), (0, 0.16, 0), 0.05, sides=10, ch=0.008)
    p.tube(WHITE, (0, 0.15, 0), (0, 0.95, 0), 0.022, sides=10)
    p.tube(RUBBER, (0, 0.93, 0), (0, 1.02, 0), 0.032, sides=10, ch=0.006)
    p.tube(STAIN, (0, 1.0, 0), (0, 1.25, 0), 0.014, sides=8)
    p.path(STAIN, [(0, 1.24, 0), (0, 1.5, 0.02), (0, 1.65, 0.12), (0, 1.7, 0.26), (0, 1.64, 0.36)], 0.016, sides=8)
    with p.at((0, 1.59, 0.39), (-32, 0, 0)):
        C.lathe(p, WHITE, (0, 0, 0), [(0.105, -0.1), (0.1, -0.05), (0.045, 0.065), (0, 0.075)], sides=12)
        C.lathe(p, STAIN, (0, 0, 0), [(0, -0.035), (0.075, -0.055), (0.105, -0.1)], sides=12)
        p.tube(STAIN, (-0.02, 0.07, 0), (0.02, 0.07, 0), 0.012, sides=8)
    a.col((0, 0.06, 0), (0.4, 0.12, 0.4))
    a.col((0, 0.7, 0), (0.1, 1.2, 0.1))
    a.col((0, 1.6, 0.36), (0.22, 0.2, 0.24))


@dressing("diagnostic_set", "medium", (0.56, 0.332, 0.083), anchor="wall", surface="wood")
def diagnostic_set(a):
    """Wall rail with two handles in charging cradles (otoscope and ophthalmoscope), coiled
    leads, a specula dispenser and a round pressure gauge."""
    p = a.body
    with p.at((0, -0.062, 0)):      # bottom edge (the lowest coil) on y = 0
        p.box(PL_WHITE, (0, 0.26, 0.012), (0.56, 0.18, 0.024), 0.008)
        for x, head in ((-0.17, "oto"), (-0.04, "oph")):
            p.box(PL_WHITE, (x, 0.22, 0.045), (0.075, 0.09, 0.055), 0.012)     # cradle
            p.tube(PL_BLACK, (x, 0.2, 0.062), (x, 0.31, 0.062), 0.019, sides=10, ch=0.004)
            p.tube(STAIN, (x, 0.305, 0.062), (x, 0.335, 0.062), 0.012, sides=8)
            if head == "oto":
                C.lathe(p, PL_BLACK, (x, 0.35, 0.045), [(0, 0), (0.026, 0), (0.026, 0.022), (0.006, 0.038), (0, 0.038)], sides=10, axis="z")
                p.box(PL_BLACK, (x, 0.34, 0.058), (0.026, 0.02, 0.024))
            else:
                p.box(PL_BLACK, (x, 0.362, 0.06), (0.046, 0.065, 0.028), 0.012)
                p.tube(STAIN, (x, 0.372, 0.07), (x, 0.372, 0.079), 0.012, sides=8, caps="b")
            loop = [(x, 0.18, 0.045)]
            for k in range(9):
                loop.append((x + (0.018 if k % 2 else -0.018), 0.162 - k * 0.012, 0.035))
            loop.append((x + 0.01, 0.17, 0.02))
            p.path(PL_BLACK, loop, 0.004, sides=5)
        # specula dispenser
        p.box(PL_WHITE, (0.08, 0.255, 0.045), (0.07, 0.12, 0.045), 0.008)
        for i in range(3):
            p.tube(PL_BLACK, (0.08, 0.22 + i * 0.035, 0.066), (0.08, 0.22 + i * 0.035, 0.072), 0.012, sides=8, caps="b")
        C.lathe(p, STAIN, (0.2, 0.27, 0.024), [(0.065, 0.0), (0.065, 0.025), (0.056, 0.032), (0.052, 0.024)], sides=14, axis="z")
        C.lathe(p, PL_WHITE, (0.2, 0.27, 0.024), [(0.054, 0.022), (0, 0.022)], sides=14, axis="z")
        C.strut(p, PL_BLACK, (0.2, 0.27, 0.047), (0.228, 0.298, 0.047), 0.006, 0.004)


@dressing("medication_tray", "small", (0.36, 0.1, 0.26), surface="wood")
def medication_tray(a):
    """Blue dispensing tray with paper pill cups, vials and a syringe left on it."""
    p = a.body
    p.shell(PL_BLUE, PL_BLUE, (0, 0.016, 0), (0.36, 0.032, 0.26), "+y", 0.01, 0.003, depth=0.024)
    for x, z in ((-0.13, -0.075), (-0.075, -0.08), (-0.12, -0.015), (-0.02, -0.07)):
        C.lathe(p, PL_WHITE, (x, 0.006, z), [(0, 0), (0.016, 0), (0.024, 0.034), (0.021, 0.034), (0.015, 0.006), (0, 0.006)], sides=6)
    for x, z, tall in ((0.07, -0.07, 0.08), (0.125, -0.06, 0.065)):
        p.tube(PL_WHITE, (x, 0.006, z), (x, tall, z), 0.026, sides=10, ch=0.005)
        p.tube(PL_WHITE, (x, tall - 0.003, z), (x, tall + 0.018, z), 0.018, sides=10)
    p.tube(PL_WHITE, (-0.09, 0.018, 0.06), (0.04, 0.018, 0.085), 0.011, sides=8)
    p.tube(PL_WHITE, (0.036, 0.018, 0.0842), (0.1, 0.018, 0.0965), 0.0025, sides=5)
    p.tube(PL_WHITE, (-0.12, 0.018, 0.0542), (-0.088, 0.018, 0.0604), 0.006, sides=6)
    p.box(PL_WHITE, (0.1, 0.012, 0.025), (0.09, 0.012, 0.055), 0.002, rot=(0, -18, 0))


@dressing("specimen_bag_tray", "small", ((-0.18, 0.0, -0.13), (0.196, 0.101, 0.13)), surface="wood")
def specimen_bag_tray(a):
    """Yellow collection tray holding sealed bags with tubes inside; one hangs over the lip."""
    p = a.body
    p.shell(PL_YELLOW, PL_YELLOW, (0, 0.025, 0), (0.36, 0.05, 0.26), "+y", 0.012, 0.004, depth=0.04)

    def bag(c, rot):
        with p.at(c, rot):
            p.box(FROSTED, (0, 0, 0), (0.11, 0.016, 0.15))
            p.box(FROSTED, (0, 0.004, -0.087), (0.112, 0.006, 0.03))
            p.box(PL_YELLOW, (0, 0.009, -0.062), (0.1, 0.004, 0.012))      # seal strip
            for x in (-0.018, 0.016):
                p.tube(FROSTED, (x, 0.012, -0.035), (x + 0.008, 0.012, 0.05), 0.009, sides=6)
                p.tube(PL_YELLOW, (x - 0.0014, 0.012, -0.052), (x, 0.012, -0.032), 0.011, sides=6)
    bag((-0.09, 0.018, 0.002), (0, 12, 0))
    bag((0.03, 0.027, 0.0), (0, -24, 4))
    bag((-0.03, 0.044, 0.01), (4, 71, 0))
    bag((0.122, 0.06, 0.04), (0, 82, 24))


@dressing("spill_kit", "small", (0.46, 0.36, 0.33), surface="wood")
def spill_kit(a):
    """Lidded yellow response case: black latches and carry handle, absorbent sock strapped
    along the front."""
    p = a.body
    p.extrude(PL_YELLOW, [(-0.2, 0.0), (0.2, 0.0), (0.215, 0.25), (-0.215, 0.25)], 0.27, ch=0.012)
    lid = a.part("Lid", (0, 0.25, -0.145)).swing((1, 0, 0), -105)
    lid.box(PL_YELLOW, (0, 0.272, -0.01), (0.45, 0.05, 0.29), 0.012)
    for x in (-0.09, 0.09):
        lid.box(PL_BLACK, (x, 0.315, -0.01), (0.03, 0.045, 0.04), 0.006)
    lid.box(PL_BLACK, (0, 0.345, -0.01), (0.22, 0.03, 0.034), 0.01)
    for x in (-0.14, 0.14):
        p.box(PL_BLACK, (x, 0.24, 0.14), (0.045, 0.075, 0.016), 0.004)
    p.tube(PL_BLACK, (-0.19, 0.075, 0.15), (0.19, 0.075, 0.15), 0.03, sides=8, ch=0.012)
    for x in (-0.11, 0.11):
        p.box(PL_YELLOW, (x, 0.075, 0.157), (0.028, 0.072, 0.052), 0.004)
    p.box(PL_BLACK, (0, 0.165, 0.136), (0.15, 0.06, 0.006))
    a.col((0, 0.15, 0), (0.45, 0.3, 0.3))


@dressing("field_wash_station", "medium", ((-0.31, 0.0, -0.27), (0.31, 1.33, 0.27)))
def field_wash_station(a):
    """Portable hand-wash setup: folding stand, white basin, raised water drum with tap and a
    waste jerrycan underneath."""
    p = a.body
    for x in (-0.29, 0.29):
        C.strut(p, GALV, (x, 0.0, 0.25), (x, 0.82, -0.2), 0.028, 0.028)
        C.strut(p, GALV, (x, 0.0, -0.25), (x, 0.82, 0.2), 0.028, 0.028)
        p.box(GALV, (x, 0.815, 0), (0.03, 0.03, 0.5))
        p.box(GALV, (x, 1.0, -0.22), (0.028, 0.4, 0.028))
    for z in (-0.22, 0.22):
        p.box(GALV, (0, 0.815, z), (0.58, 0.026, 0.026))
    p.box(GALV, (0, 1.19, -0.17), (0.608, 0.024, 0.15))
    p.box(GALV, (0, 0.412, 0.0), (0.58, 0.022, 0.022))
    p.shell(PL_WHITE, PL_WHITE, (0, 0.855, 0.04), (0.52, 0.13, 0.4), "+y", 0.025, 0.012, depth=0.11)
    p.box(PL_BLUE, (0, 1.26, -0.17), (0.38, 0.14, 0.17), 0.035)
    p.tube(PL_BLUE, (0.13, 1.31, -0.17), (0.13, 1.33, -0.17), 0.035, sides=10)
    p.tube(PL_BLUE, (0, 1.215, -0.1), (0, 1.215, -0.04), 0.016, sides=8)
    p.tube(PL_BLUE, (0, 1.165, -0.048), (0, 1.22, -0.048), 0.012, sides=8)
    p.box(PL_BLUE, (0, 1.242, -0.055), (0.07, 0.016, 0.016), 0.004)
    p.box(PL_BLUE, (0, 0.17, 0.0), (0.28, 0.34, 0.17), 0.03)
    p.tube(PL_BLUE, (0, 0.33, 0.0), (0, 0.79, 0.0), 0.017, sides=8)     # drain hose from the basin
    a.col((0, 0.45, 0), (0.62, 0.9, 0.52))
    a.col((0, 1.2, -0.17), (0.6, 0.26, 0.18))
