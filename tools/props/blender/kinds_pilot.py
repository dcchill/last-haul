"""Wave 1, the pilot: one or more props from every family."""
import math


def drawer(m, name, mat, x, y, z, w, h, d, out, handle="steel"):
    """Drawer whose front face lies at z. Slides out by `out`."""
    p = m.part(name, (x, y, z)).slide((0, 0, out))
    p.box(mat, (x, y, z - 0.01), (w, h, 0.02), 0.006)
    p.shell(mat, "steel_dark", (x, y - h * 0.08, z - 0.02 - d / 2), (w - 0.03, h * 0.7, d), "+y", 0.012)
    p.pull(handle, x, y + h * 0.18, z, min(w * 0.34, 0.14))
    return p


def desk(m):
    b = m.body
    b.box("wood", (0, 0.741, 0), (1.4, 0.038, 0.7), 0.004)
    b.box("steel_dark", (0, 0.719, 0), (1.38, 0.006, 0.68))
    b.box("wood_dark", (0, 0.732, 0.35), (1.39, 0.006, 0.002))
    # Clipboard spring, ruled work slip and pencil.
    with b.at((-0.2, 0.769, 0.05), (0, 12, 0)):
        b.box("steel", (0, 0.002, -0.134), (0.076, 0.004, 0.025), 0.001)
        for row in range(9):
            b.box("steel_dark", (-0.012, 0.00045, -0.082 + row * 0.019), (0.14, 0.0006, 0.0015))
        b.tube("wood", (0.084, 0.004, -0.057), (0.084, 0.004, 0.109), 0.004, sides=6)
    # Drawer pedestal and the panel leg
    b.shell("metal_grey", "steel_dark", (0.48, 0.378, -0.015), (0.4, 0.676, 0.63), "+z", 0.02, 0.008)
    b.box("steel_dark", (0.48, 0.02, -0.03), (0.36, 0.04, 0.56), skip="+y -y")
    b.box("metal_grey", (-0.655, 0.36, -0.01), (0.05, 0.72, 0.62), 0.012)
    b.box("steel", (-0.655, 0.015, -0.01), (0.07, 0.03, 0.66), 0.006)
    # Modesty panel, set in from the back, and the knee rail
    b.box("metal_grey", (-0.175, 0.47, -0.28), (0.93, 0.5, 0.025), skip="+y")
    b.box("metal_grey", (-0.175, 0.69, 0.27), (0.93, 0.06, 0.03))
    for i, (h, out) in enumerate([(0.17, 0.0), (0.17, 0.3), (0.26, 0.18)]):
        y = [0.60, 0.415, 0.185][i]
        drawer(m, "Drawer%d" % (i + 1), "metal_grey", 0.48, y, 0.318, 0.35, h, 0.4, out + (0.1 if i == 0 else 0))
    # Papers left on top
    b.box("paper", (-0.2, 0.7645, 0.05), (0.22, 0.009, 0.3), rot=(0, 12, 0), skip="-y")
    b.box("paper", (-0.34, 0.762, -0.08), (0.21, 0.005, 0.29), rot=(0, -24, 0), skip="-y")


def locker(m):
    b = m.body
    b.box("steel_dark", (0, 0.03, -0.01), (1.24, 0.06, 0.46), skip="+y")
    for i, deg in enumerate([-105, -62, -18]):
        x = -0.425 + i * 0.425
        b.shell("metal_blue", "steel_dark", (x, 0.95, -0.012), (0.425, 1.78, 0.476), "+z", (0.025, 0.04), 0.012)
        b.box("steel_dark", (x, 1.56, -0.03), (0.375, 0.02, 0.42))
        d = m.part("Door%d" % (i + 1), (x - 0.19, 0.95, 0.224)).swing((0, 1, 0), deg)
        d.box("metal_blue", (x, 0.95, 0.236), (0.385, 1.71, 0.024), 0.007)
        for y in (0.36, 0.94, 1.52):
            d.tube("steel", (x - 0.19, y, 0.247), (x - 0.19, y + 0.083, 0.247), 0.008)
        for sy in (-1, 1):
            d.box("steel", (x, 1.45 + sy * 0.018, 0.254), (0.104, 0.005, 0.007))
            d.tube("steel", (x + 0.135, 1 + sy * 0.062, 0.254), (x + 0.135, 1 + sy * 0.062, 0.257), 0.005)
        # Louvres, top and bottom, as slanted lips
        for y in (1.66, 1.615, 1.57, 0.30, 0.255):
            d.quad("steel_dark", [(x - 0.11, y, 0.2515), (x + 0.11, y, 0.2515), (x + 0.11, y + 0.022, 0.2515), (x - 0.11, y + 0.022, 0.2515)], (0, 0, 1))
            d.quad("metal_blue", [(x - 0.11, y + 0.026, 0.2515), (x + 0.11, y + 0.026, 0.2515), (x + 0.11, y + 0.006, 0.259), (x - 0.11, y + 0.006, 0.259)], (0, 0.5, 1), 1.0)
        d.box("steel_dark", (x + 0.135, 1.0, 0.25), (0.05, 0.16, 0.008), skip="-z")
        d.box("steel", (x + 0.135, 0.985, 0.257), (0.022, 0.09, 0.016), skip="-z")
        d.box("steel", (x, 1.45, 0.25), (0.09, 0.03, 0.006), skip="-z")


def crate(m):
    b = m.body
    b.shell("wood", "wood_dark", (0, 0.58, 0), (1.14, 1.06, 0.94), "+y", 0.035)
    for sign in (-1, 1):
        for i in range(-3, 4):
            b.box("wood_dark", (i * 0.145, 0.58, sign * 0.47), (0.003, 1.03, 0.002))
        for y in (0.12, 1.03):
            for x in (-0.47, 0.47):
                b.tube("steel", (x, y, sign * 0.51), (x, y, sign * 0.514), 0.009)
    # Skids, corner posts, and rails standing proud of the boards
    for x in (-0.42, 0.42):
        b.box("wood_dark", (x, 0.03, 0), (0.12, 0.06, 0.98), skip="+y")
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.box("wood_dark", (sx * 0.56, 0.58, sz * 0.465), (0.1, 1.04, 0.1), 0.012)
    for sz in (-1, 1):
        for y in (0.12, 1.03):
            b.box("wood_dark", (0, y, sz * 0.485), (1.02, 0.12, 0.05), skip="-z" if sz > 0 else "+z")
        a = math.degrees(math.atan2(0.79, 1.02))
        b.box("wood_dark", (0, 0.575, sz * 0.481), (1.2, 0.1, 0.04), rot=(0, 0, a * sz))
    for sx in (-1, 1):
        for y in (0.12, 1.03):
            b.box("wood_dark", (sx * 0.583, y, 0), (0.05, 0.12, 0.83), skip="-x" if sx > 0 else "+x")
        b.box("wood_dark", (sx * 0.583, 0.575, 0), (0.045, 0.79, 0.1), skip="-x" if sx > 0 else "+x")
    lid = m.part("Lid", (0, 1.11, -0.5)).swing((1, 0, 0), -68)
    for i in range(5):
        lid.box("wood", (0, 1.137, -0.4 + i * 0.2), (1.2, 0.074, 0.188), 0.01)
    for x in (-0.44, 0.44):
        lid.box("wood_dark", (x, 1.187, 0), (0.11, 0.026, 0.98), 0.006, skip="-y")


def crate_mil(m):
    b = m.body
    b.shell("metal_olive", "steel_dark", (0, 0.25, 0), (1.1, 0.42, 0.53), "+y", 0.02, 0.025)
    for x in (-0.36, 0.36):
        b.box("metal_olive", (x, 0.03, 0), (0.14, 0.06, 0.5), 0.01)
        b.box("metal_olive", (x, 0.25, 0.266), (0.1, 0.36, 0.022), 0.008)
        b.box("metal_olive", (x, 0.25, -0.266), (0.1, 0.36, 0.022), 0.008)
    b.quad("warning_yellow", [(-0.16, 0.30, 0.269), (0.16, 0.30, 0.269), (0.16, 0.36, 0.269), (-0.16, 0.36, 0.269)], (0, 0, 1))
    b.quad("warning_yellow", [(-0.16, 0.25, 0.269), (0.06, 0.25, 0.269), (0.06, 0.28, 0.269), (-0.16, 0.28, 0.269)], (0, 0, 1))
    for s in (-1, 1):
        b.box("steel_dark", (s * 0.552, 0.33, 0), (0.012, 0.1, 0.22), skip="-x" if s > 0 else "+x")
        b.path("steel_dark", [(s * 0.552, 0.35, -0.09), (s * 0.575, 0.29, -0.08), (s * 0.575, 0.29, 0.08), (s * 0.552, 0.35, 0.09)], 0.011, 5)
    lid = m.part("Lid", (0, 0.462, -0.265)).swing((1, 0, 0), -100)
    lid.box("metal_olive", (0, 0.5, 0), (1.14, 0.08, 0.57), 0.025)
    for x in (-0.36, 0.36):
        lid.box("metal_olive", (x, 0.541, 0), (0.1, 0.018, 0.46), 0.006, skip="-y")
        lid.box("steel_dark", (x, 0.455, 0.285), (0.075, 0.12, 0.016), 0.005)
        lid.box("steel_dark", (x, 0.43, 0.292), (0.05, 0.03, 0.014))


def filing_cabinet(m):
    b = m.body
    b.shell("metal_olive", "steel_dark", (0, 0.68, -0.01), (0.47, 1.28, 0.6), "+z", (0.02, 0.025), 0.01)
    b.box("steel_dark", (0, 0.02, -0.02), (0.43, 0.04, 0.54), skip="+y")
    for i in range(4):
        y = 0.213 + i * 0.311
        p = m.part("Drawer%d" % (i + 1), (0, y, 0.3)).slide((0, 0, [0.05, 0.34, 0.12, 0.42][i]))
        p.box("metal_olive", (0, y, 0.294), (0.424, 0.296, 0.026), 0.01)
        p.shell("metal_olive", "steel_dark", (0, y - 0.02, 0.06), (0.39, 0.22, 0.44), "+y", 0.012)
        p.box("steel", (0, y + 0.02, 0.318), (0.15, 0.026, 0.024), 0.006)
        p.box("steel", (0, y + 0.095, 0.309), (0.11, 0.05, 0.006), skip="-z")
        p.box("steel_dark", (0, y + 0.095, 0.3125), (0.09, 0.032, 0.003), skip="-z")


def fridge(m):
    b = m.body
    b.shell("metal_white", "plastic_grey", (0, 0.93, -0.05), (0.75, 1.74, 0.6), "+z", 0.045, 0.025)
    b.box("plastic_grey", (0, 0.05, -0.04), (0.68, 0.1, 0.56), skip="+y")
    for i in range(3):
        b.box("steel_dark", (0, 0.025 + i * 0.025, 0.243), (0.6, 0.01, 0.01), skip="-z")
    b.box("plastic_grey", (0, 1.21, -0.06), (0.66, 0.05, 0.54))
    for y in (0.36, 0.62, 0.9):
        b.box("steel", (0, y, -0.08), (0.66, 0.014, 0.48))
    b.box("steel", (0, 1.49, -0.08), (0.66, 0.014, 0.48))
    b.box("plastic_red", (-0.15, 0.43, -0.08), (0.12, 0.12, 0.12), 0.01)
    b.box("plastic_white", (0.14, 0.71, -0.1), (0.1, 0.17, 0.1), 0.015)
    for name, y0, y1, deg in (("DoorFreezer", 1.215, 1.8, -28), ("DoorMain", 0.1, 1.2, -112)):
        d = m.part(name, (-0.365, y0, 0.262)).swing((0, 1, 0), deg)
        c, h = (y0 + y1) / 2, y1 - y0
        d.box("plastic_grey", (0, c, 0.262), (0.69, h - 0.05, 0.02), skip="+z")
        d.box("metal_white", (0, c, 0.308), (0.75, h, 0.076), 0.024)
        hy = y0 + 0.2 if name == "DoorFreezer" else y1 - 0.24
        d.box("chrome", (0.3, hy, 0.373), (0.032, 0.3, 0.024), 0.008)
        for e in (-0.13, 0.13):
            d.box("chrome", (0.3, hy + e, 0.353), (0.026, 0.03, 0.026), skip="-z")
        if name == "DoorMain":
            for y in (0.36, 0.78):
                d.box("plastic_grey", (0, y, 0.225), (0.6, 0.1, 0.07))
        else:
            d.quad("paper", [(-0.22, 1.42, 0.3495), (-0.07, 1.43, 0.3495), (-0.085, 1.64, 0.3495), (-0.235, 1.63, 0.3495)], (0, 0, 1))


def shelf_metal(m):
    b = m.body
    for sx in (-1, 1):
        for sz in (-1, 1):
            # L-section uprights
            b.box("metal_galv", (sx * 0.94, 1.0, sz * 0.293), (0.06, 2.0, 0.012), skip="-y")
            b.box("metal_galv", (sx * 0.963, 1.0, sz * 0.272), (0.012, 2.0, 0.054), skip="-y")
            b.box("steel_dark", (sx * 0.945, 0.008, sz * 0.278), (0.04, 0.016, 0.036), skip="-y")
        b.box("metal_galv", (sx * 0.95, 1.0, 0), (0.012, 0.03, 0.96), rot=(58, 0, 0))
    for i in range(4):
        y = 0.12 + i * 0.6
        b.box("metal_galv", (0, y, 0), (1.9, 0.02, 0.57))
        for sz in (-1, 1):
            b.box("metal_galv", (0, y - 0.012, sz * 0.281), (1.88, 0.05, 0.012))
        if i == 3:
            continue
        for k in range(3):
            if (i + k) % 3 == 1:
                continue
            w, h, d = 0.5, 0.32 - 0.05 * ((i * 2 + k) % 3), 0.44
            with b.at((-0.6 + k * 0.6, y + 0.01 + h / 2, 0.02), (0, (i * 37 + k * 53) % 13 - 6, 0)):
                b.box("cardboard", (0, 0, 0), (w, h, d), 0.01, skip="-y")
                b.quad("paper", [(-0.035, h / 2 + 0.004, -d / 2 + 0.01), (0.035, h / 2 + 0.004, -d / 2 + 0.01), (0.035, h / 2 + 0.004, d / 2 - 0.01), (-0.035, h / 2 + 0.004, d / 2 - 0.01)], (0, 1, 0))
                b.quad("paper", [(0.08, -0.05, d / 2 + 0.004), (0.2, -0.05, d / 2 + 0.004), (0.2, 0.05, d / 2 + 0.004), (0.08, 0.05, d / 2 + 0.004)], (0, 0, 1))


def barrel(m):
    b = m.body
    n = 32
    b.tube("metal_red", (0, 0.03, 0), (0, 0.87, 0), 0.278, sides=n, caps="")
    for y in (0.0, 0.86):
        b.tube("rust", (0, y, 0), (0, y + 0.04, 0), 0.296, sides=n, ch=0.012, caps="ab" if y == 0 else "a")
    for y in (0.31, 0.60):
        b.tube("metal_red", (0, y - 0.03, 0), (0, y, 0), 0.278, 0.296, sides=n, caps="")
        b.tube("metal_red", (0, y, 0), (0, y + 0.03, 0), 0.296, 0.278, sides=n, caps="")
    # Recessed lid with two bungs
    lid, rim = [], []
    for i in range(n):
        t = (i + 0.5) * math.tau / n
        rim.append((math.cos(t) * 0.284, 0.9, math.sin(t) * 0.284))
        lid.append((math.cos(t) * 0.262, 0.872, math.sin(t) * 0.262))
    for i in range(n):
        j = (i + 1) % n
        b.quad("rust", [rim[i], rim[j], lid[j], lid[i]], (-rim[i][0], 0.3, -rim[i][2]), 0.4)
    b.quad("metal_red", lid, (0, 1, 0))
    b.tube("steel_dark", (0.15, 0.865, 0.06), (0.15, 0.893, 0.06), 0.045, sides=6, caps="b")
    b.tube("steel_dark", (-0.17, 0.865, -0.05), (-0.17, 0.885, -0.05), 0.025, sides=6, caps="b")


def jersey(m):
    b = m.body
    prof = [(-0.3, 0), (0.3, 0), (0.3, 0.07), (0.145, 0.32), (0.1, 0.8), (0.08, 0.82), (-0.08, 0.82), (-0.1, 0.8), (-0.145, 0.32), (-0.3, 0.07)]
    b.extrude("concrete", prof, 3.0, "z", 0.018)
    for s in (-1, 1):
        # Reflector patch on each face, following the slope
        pts = [(0.1270, 0.56), (0.1165, 0.67)]
        b.quad("warning_yellow", [(s * pts[0][0], 0.56, -0.5), (s * pts[0][0], 0.56, 0.5), (s * pts[1][0], 0.67, 0.5), (s * pts[1][0], 0.67, -0.5)], (s, 0.2, 0))
        b.quad("concrete_dark", [(s * 0.304, 0.0, -0.95), (s * 0.304, 0.0, -0.6), (s * 0.304, 0.065, -0.63), (s * 0.304, 0.065, -0.92)], (s, 0, 0))
        b.quad("concrete_dark", [(s * 0.304, 0.0, 0.95), (s * 0.304, 0.0, 0.6), (s * 0.304, 0.065, 0.63), (s * 0.304, 0.065, 0.92)], (s, 0, 0))


def sedan(m, paint):
    """Three-box car, nose at -z, 4.48 m long. Shared by every sedan colour."""
    b = m.body
    R, AX = 0.36, (-1.36, 1.34)       # wheel arch radius and axle positions (z)

    def arch(z, rev):
        pts = [(z + math.cos(t) * R, 0.33 + math.sin(t) * R) for t in [math.radians(a) for a in (-14, 18, 54, 90, 126, 162, 194)]]
        return pts[::-1] if rev else pts
    # Lower body, seen from the side: (z, y), from the nose along the sill to the tail and back
    prof = [(-2.17, 0.36), (-2.0, 0.24)] + arch(AX[0], True) + arch(AX[1], True) + \
        [(2.03, 0.26), (2.18, 0.40), (2.19, 0.80), (2.10, 0.93), (1.42, 0.97), (-0.62, 0.93), (-1.95, 0.80), (-2.17, 0.70)]
    b.extrude(paint, prof, 1.72, "x", 0.05)
    # Dark wheel wells and floor, inside the arches
    for z in AX:
        b.box("polymer", (0, 0.49, z), (1.40, 0.50, 0.76), skip="-y")
    b.box("steel_dark", (0, 0.27, 0), (1.5, 0.1, 1.9), skip="+y")
    # Cabin
    lo = dict(f=-0.80, r=1.52, x=0.80, yf=0.935, yr=0.955)
    hi = dict(f=-0.02, r=0.92, x=0.615, y=1.335)
    fl, fr = (-lo["x"], lo["yf"], lo["f"]), (lo["x"], lo["yf"], lo["f"])
    rl, rr = (-lo["x"], lo["yr"], lo["r"]), (lo["x"], lo["yr"], lo["r"])
    tfl, tfr = (-hi["x"], hi["y"], hi["f"]), (hi["x"], hi["y"], hi["f"])
    trl, trr = (-hi["x"], hi["y"], hi["r"]), (hi["x"], hi["y"], hi["r"])
    b.pane(paint, "glass_dirty", [fl, fr, tfr, tfl], (0, 0.5, -1), 0.065, 0.018)
    b.pane(paint, "glass_dirty", [rl, rr, trr, trl], (0, 0.5, 1), 0.07, 0.018)
    for s in (-1, 1):
        # Door windows meet at a chunky B pillar
        bl, bh = (s * 0.80, 0.945, 0.36), (s * hi["x"], hi["y"], 0.42)
        f0, f1 = (fr, tfr) if s > 0 else (fl, tfl)
        r0, r1 = (rr, trr) if s > 0 else (rl, trl)
        b.pane(paint, "glass_dirty", [f0, bl, bh, f1], (s, 0.3, 0), 0.055, 0.015)
        b.pane(paint, "glass_dirty", [bl, r0, r1, bh], (s, 0.3, 0), 0.055, 0.015)
    roof = [(0.615, 1.335, -0.02), (0.615, 1.335, 0.92), (-0.615, 1.335, 0.92), (-0.615, 1.335, -0.02)]
    crown = [(0.52, 1.378, 0.1), (0.52, 1.378, 0.82), (-0.52, 1.378, 0.82), (-0.52, 1.378, 0.1)]
    for i in range(4):
        j = (i + 1) % 4
        b.quad(paint, [roof[i], roof[j], crown[j], crown[i]], (0, 1, 0), 0.8)
    b.quad(paint, crown, (0, 1, 0))
    # Bonnet and boot panels stand a little proud, so their shut lines catch light
    b.quad("steel_dark", [(-0.76, 0.925, -0.87), (0.76, 0.925, -0.87), (0.76, 0.933, -0.81), (-0.76, 0.933, -0.81)], (0, 1, -0.1))
    with b.at((0, 0.868, -1.38), (math.degrees(-math.atan2(0.13, 1.33)), 0, 0)):
        b.box(paint, (0, 0.004, 0), (1.36, 0.028, 0.98), 0.012, skip="-y")
    with b.at((0, 0.953, 1.79), (3.4, 0, 0)):
        b.box(paint, (0, 0.0, 0), (1.38, 0.026, 0.5), 0.011, skip="-y")
    # Bumpers
    for z, s in ((-2.165, -1), (2.165, 1)):
        b.box("polymer", (0, 0.42, z), (1.68, 0.2, 0.15), 0.035)
        b.box("chrome", (0, 0.46, z + s * 0.068), (1.5, 0.06, 0.016), 0.005)
    # Face: grille and lamps
    b.box("polymer", (0, 0.605, -2.172), (0.82, 0.13, 0.03))
    for i in range(3):
        b.box("chrome", (0, 0.57 + i * 0.036, -2.19), (0.78, 0.012, 0.012), skip="+z")
    for s in (-1, 1):
        b.box("chrome", (s * 0.625, 0.61, -2.165), (0.4, 0.15, 0.04), 0.012)
        b.box("light_amber", (s * 0.60, 0.61, -2.187), (0.29, 0.10, 0.012), skip="+z")
        b.box("plastic_yellow", (s * 0.79, 0.61, -2.187), (0.06, 0.10, 0.012), skip="+z")
        b.box("plastic_red", (s * 0.62, 0.69, 2.182), (0.4, 0.13, 0.03), 0.01)
        b.box("plastic_white", (s * 0.36, 0.69, 2.18), (0.1, 0.11, 0.02))
        # Doors: shut lines, handles and a rub strip
        for z, y0, y1 in ((-0.74, 0.4, 0.92), (0.36, 0.3, 0.93), (1.17, 0.74, 0.94)):
            b.quad("steel_dark", [(s * 0.864, y0, z - 0.007), (s * 0.864, y0, z + 0.007), (s * 0.864, y1 - 0.06, z + 0.007), (s * 0.864, y1 - 0.06, z - 0.007)], (s, 0, 0))
        b.box("polymer", (s * 0.862, 0.56, 0.0), (0.02, 0.05, 1.9), 0.006)
        for z in (0.22, 1.02):
            b.box("chrome", (s * 0.864, 0.80, z), (0.024, 0.03, 0.14), 0.006)
        b.box("rust", (s * 0.855, 0.285, 0.0), (0.03, 0.05, 1.7), 0.008)
        # Mirror
        b.box(paint, (s * 0.83, 0.99, -0.60), (0.12, 0.10, 0.07), 0.02)
        b.quad("glass_dirty", [(s * 0.79, 0.96, -0.564), (s * 0.87, 0.96, -0.564), (s * 0.87, 1.02, -0.564), (s * 0.79, 1.02, -0.564)], (0, 0, 1))
    # Plates, wipers, exhaust
    b.box("paper", (0, 0.43, -2.248), (0.34, 0.1, 0.01), skip="+z")
    b.box("paper", (0, 0.62, 2.192), (0.36, 0.11, 0.012), skip="-z")
    for x in (-0.36, 0.22):
        b.box("polymer", (x, 0.99, -0.725), (0.5, 0.014, 0.014), rot=(0, 0, 7))
    b.tube("steel_dark", (-0.5, 0.27, 1.75), (-0.5, 0.27, 2.2), 0.035, sides=6)
    for name, x, z in (("FL", -1, AX[0]), ("FR", 1, AX[0]), ("BL", -1, AX[1]), ("BR", 1, AX[1])):
        w = m.part("Wheel_" + name, (x * 0.77, 0.32, z))
        w.wheel((x * 0.77, 0.32, z), 0.325, 0.21, x)
        m.empty("WheelPoint_" + name, (x * 0.77, 0.32, z))
    m.empty("Driver_Point", (-0.36, 1.12, 0.1))


def car(m):
    sedan(m, "metal_blue")


def hospital_bed(m):
    b = m.body
    W = 0.44
    # Frame and undercarriage
    for s in (-1, 1):
        b.box("metal_white", (s * W, 0.46, 0), (0.05, 0.08, 1.96), 0.01)
        b.box("steel", (s * 0.36, 0.2, 0), (0.04, 0.05, 1.7))
    for z in (-0.8, 0.8):
        b.box("steel", (0, 0.2, z), (0.76, 0.05, 0.05))
        b.box("metal_white", (0, 0.46, z), (0.86, 0.06, 0.05))
    for s in (-1, 1):
        b.box("steel", (s * 0.345, 0.33, 0.0), (0.035, 0.035, 1.64), rot=(10 * s, 0, 0))
        for z in (-0.82, 0.82):
            b.box("steel_dark", (s * 0.36, 0.14, z), (0.05, 0.08, 0.06))
            b.tube("rubber", (s * 0.36 - 0.02, 0.07, z), (s * 0.36 + 0.02, 0.07, z), 0.066, sides=8)
    # Mattress: flat foot section and a raised back
    b.box("mattress", (0, 0.565, 0.3), (0.86, 0.13, 1.28), 0.025)
    with b.at((0, 0.54, -0.33), (18, 0, 0)):
        b.box("mattress", (0, 0.03, -0.31), (0.86, 0.12, 0.64), 0.025)
        b.box("canvas", (0.02, 0.13, -0.42), (0.6, 0.1, 0.32), 0.04)
    b.box("canvas", (0.02, 0.625, 0.5), (0.9, 0.05, 0.8), 0.02, rot=(0, 2, 0))
    b.box("canvas", (0.02, 0.645, 0.13), (0.88, 0.05, 0.14), 0.02, rot=(0, 4, 0))
    # Head and foot boards in a tube frame
    for z, top in ((-0.985, 1.14), (0.975, 0.88)):
        b.box("metal_white", (0, (top + 0.46) / 2, z), (0.8, top - 0.56, 0.03), 0.008)
        for s in (-1, 1):
            b.tube("steel", (s * 0.44, 0.42, z), (s * 0.44, top - 0.04, z), 0.02, sides=6)
            b.tube("steel", (s * 0.44, top - 0.04, z), (s * 0.40, top - 0.01, z), 0.02, sides=6)
        b.tube("steel", (-0.41, top - 0.015, z), (0.41, top - 0.015, z), 0.02, sides=6)
    # Side rails, one dropped
    for s, y in ((1, 0.78), (-1, 0.58)):
        for k in (0, 0.14):
            b.box("steel", (s * 0.475, y - k, -0.1), (0.022, 0.03, 0.9), 0.005)
        for z in (-0.5, -0.1, 0.3):
            b.box("steel", (s * 0.475, (y + 0.42) / 2, z), (0.02, y - 0.42, 0.026))


def streetlight_model(m, lens):
    b = m.body
    b.tube("concrete", (0, 0, 0), (0, 0.22, 0), 0.22, 0.2, 8, ch=0.02, caps="ab")
    b.tube("metal_grey", (0, 0.2, 0), (0, 0.28, 0), 0.17, 0.15, 8, caps="b")
    b.tube("metal_grey", (0, 0.27, 0), (0, 1.3, 0), 0.12, 0.11, 8, caps="")
    b.tube("metal_grey", (0, 1.28, 0), (0, 1.36, 0), 0.122, 0.1, 8)
    b.tube("metal_grey", (0, 1.3, 0), (0, 6.9, 0), 0.095, 0.06, 8, caps="b")
    b.box("metal_grey", (0, 0.8, 0.112), (0.1, 0.3, 0.02), 0.006)
    b.box("rust", (0, 0.8, 0.124), (0.02, 0.05, 0.008))
    # Curved mast arm
    pts = [(0, 6.5, 0), (0, 6.95, 0.28), (0, 7.18, 0.8), (0, 7.26, 1.5)]
    for i in range(3):
        b.tube("metal_grey", pts[i], pts[i + 1], 0.048 - i * 0.004, 0.044 - i * 0.004, 6, caps="ab")
    b.tube("metal_grey", (0, 6.46, 0), (0, 6.58, 0), 0.085, sides=8)
    b.tube("metal_grey", (0, 6.05, 0), (0, 6.97, 0.36), 0.022, sides=5)
    # Cobra head
    b.extrude("metal_grey", [(1.42, 7.21), (2.12, 7.18), (2.15, 7.22), (1.98, 7.32), (1.62, 7.335), (1.42, 7.29)], 0.32, "x", 0.04)
    b.box(lens, (0, 7.18, 1.82), (0.22, 0.045, 0.48), 0.015)
    m.empty("Light_Point", (0, 7.12, 1.82))


def streetlight(m):
    streetlight_model(m, "screen_off")


KINDS = dict(desk=desk, locker=locker, crate=crate, crate_mil=crate_mil, filing_cabinet=filing_cabinet, fridge=fridge,
             shelf_metal=shelf_metal, barrel=barrel, jersey=jersey, car=car, hospital_bed=hospital_bed,
             streetlight=streetlight)
