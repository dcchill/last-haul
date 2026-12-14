"""Wave 2: home and office furniture, appliances and fittings."""
import math


# ---------------------------------------------------------------- shared pieces

def legs(b, mat, xs, zs, h, t, y0=0.0):
    for x in xs:
        for z in zs:
            b.box(mat, (x, y0 + h / 2, z), (t, h, t), skip="+y")


def drawer(m, name, mat, inner, c, w, h, d, out, handle):
    """Drawer with its front face at c.z. c is the middle of the front."""
    x, y, z = c
    p = m.part(name, (x, y, z)).slide((0, 0, out))
    p.box(mat, (x, y, z - 0.01), (w, h, 0.02), 0.006)
    p.shell(mat, inner, (x, y - h * 0.08, z - 0.02 - d / 2), (w - 0.04, h * 0.66, d), "+y", 0.012)
    p.pull(handle, x, y + h * 0.1, z, min(w * 0.3, 0.16))
    return p


def door(m, name, mat, c, w, h, t, hinge, deg, ch=0.008):
    """Flat door, front face at c.z. hinge: -1 left edge, +1 right edge. deg > 0 opens outwards."""
    x, y, z = c
    p = m.part(name, (x + hinge * w / 2, y, z - t)).swing((0, 1, 0), deg * hinge)
    p.box(mat, (x, y, z - t / 2), (w, h, t), ch)
    return p


def screen(p, frame, glass, x, y, z, w, h, edge, recess=0.012):
    """Recessed screen or window whose surround lies at z."""
    p.pane(frame, glass, [(x - w / 2, y - h / 2, z), (x + w / 2, y - h / 2, z), (x + w / 2, y + h / 2, z), (x - w / 2, y + h / 2, z)],
           (0, 0, 1), edge, recess, frame)


def flat(p, mat, x, y, z, w, h):
    p.quad(mat, [(x - w / 2, y - h / 2, z), (x + w / 2, y - h / 2, z), (x + w / 2, y + h / 2, z), (x - w / 2, y + h / 2, z)], (0, 0, 1))


def sheet(p, mat, x, y, z, w, d, rot):
    p.box(mat, (x, y, z), (w, 0.008, d), rot=(0, rot, 0), skip="-y")


# ---------------------------------------------------------------- seating

def chair(m):
    b = m.body
    b.box("fabric_grey", (0, 0.465, 0.02), (0.47, 0.08, 0.45), 0.028)
    with b.at((0, 0.5, -0.185), (-8, 0, 0)):
        b.box("fabric_grey", (0, 0.29, 0), (0.43, 0.44, 0.06), 0.024)
        b.box("polymer", (0, 0.10, -0.035), (0.06, 0.34, 0.02))
    b.box("polymer", (0, 0.425, -0.08), (0.07, 0.025, 0.3))
    b.box("polymer", (0, 0.41, 0), (0.24, 0.035, 0.2))
    b.tube("steel_dark", (0, 0.1, 0), (0, 0.41, 0), 0.026, sides=14, caps="")
    b.tube("polymer", (0, 0.07, 0), (0, 0.25, 0), 0.042, 0.036, 14)
    b.tube("steel_dark", (0.06, 0.407, 0), (0.204, 0.375, 0.04), 0.005)
    b.box("polymer", (0.205, 0.375, 0.04), (0.044, 0.016, 0.072), 0.006)
    for i in range(5):
        a = math.tau * i / 5
        c, s = math.cos(a), math.sin(a)
        b.tube("polymer", (c * 0.02, 0.1, s * 0.02), (c * 0.255, 0.075, s * 0.255), 0.026, 0.018, 4)
        with b.at((c * 0.25, 0, s * 0.25), (0, -math.degrees(a), 0)):
            b.box("polymer", (0, 0.052, 0), (0.03, 0.05, 0.028), 0.005)
            for side in (-1, 1):
                b.tube("polymer", (0.008, 0.029, side * 0.011), (0.008, 0.029, side * 0.026), 0.029, sides=12, ch=0.003)


def couch(m, w, mat, seats):
    b = m.body
    b.box(mat, (0, 0.17, 0), (w - 0.1, 0.22, 0.82), 0.03)
    legs(b, mat, (-w / 2 + 0.1, w / 2 - 0.1), (-0.36, 0.36), 0.1, 0.08)
    inner = w - 0.4
    sw = inner / seats
    for i in range(seats):
        x = -inner / 2 + sw * (i + 0.5)
        b.box(mat, (x, 0.345, 0.07), (sw - 0.012, 0.15, 0.68), 0.04)
        # Sewn piping follows the clipped cushion corners.
        half = sw * 0.5 - 0.006
        seam = [(-half, 0.37), (-half + 0.04, 0.41), (half - 0.04, 0.41), (half, 0.37)]
        b.path(mat, [(x + dx, 0.373, z) for dx, z in seam], 0.004)
        with b.at((x, 0.42, -0.2), (-12, 0, 0)):
            b.box(mat, (0, 0.18, -0.03), (sw - 0.02, 0.38, 0.17), 0.05)
    b.box(mat, (0, 0.55, -0.37), (w - 0.06, 0.70, 0.17), 0.05)
    for s in (-1, 1):
        b.box(mat, (s * (w / 2 - 0.11), 0.31, 0.02), (0.2, 0.5, 0.84), 0.03)
        b.box(mat, (s * (w / 2 - 0.11), 0.57, 0.02), (0.22, 0.1, 0.86), 0.035)


def sofa(m):
    couch(m, 2.0, "fabric_grey", 3)


def sofa_red(m):
    couch(m, 2.0, "fabric_red", 2)


def armchair(m):
    couch(m, 0.94, "fabric_green", 1)


def wood_chair(b, seat, leg, x, z, rot):
    with b.at((x, 0, z), (0, rot, 0)):
        b.box(seat, (0, 0.455, 0), (0.42, 0.035, 0.42), 0.01)
        for s in (-1, 1):
            b.box(leg, (s * 0.18, 0.22, -0.18), (0.042, 0.44, 0.042), skip="+y")
            b.box(leg, (s * 0.18, 0.5, 0.185), (0.042, 1.0, 0.042))
            b.box(leg, (s * 0.18, 0.2, 0), (0.024, 0.03, 0.33), skip="+z -z")
        b.box(seat, (0, 0.95, 0.185), (0.32, 0.1, 0.028), skip="+x -x")
        b.box(seat, (0, 0.72, 0.185), (0.32, 0.07, 0.024), skip="+x -x")


def dining_chair(m):
    b = m.body
    b.box("wood", (0, 0.46, 0), (0.43, 0.035, 0.44), 0.012)
    b.box("wood_dark", (0, 0.425, 0), (0.38, 0.05, 0.38), skip="+y")
    for s in (-1, 1):
        b.tube("wood", (s * 0.195, 0, 0.19), (s * 0.185, 0.45, 0.185), 0.019, 0.028, 4)
        b.tube("wood", (s * 0.19, 0, -0.23), (s * 0.18, 0.46, -0.19), 0.02, 0.026, 4)
        b.tube("wood", (s * 0.18, 0.44, -0.19), (s * 0.17, 0.92, -0.215), 0.026, 0.02, 4)
        b.box("wood_dark", (s * 0.19, 0.2, -0.01), (0.02, 0.025, 0.4), skip="+z -z")
    b.box("wood_dark", (0, 0.27, 0.185), (0.36, 0.025, 0.02), skip="+x -x")
    b.box("wood", (0, 0.88, -0.213), (0.38, 0.11, 0.028), 0.01)
    b.box("wood", (0, 0.6, -0.2), (0.34, 0.045, 0.02), skip="+x -x")
    for x in (-0.1, 0, 0.1):
        b.box("wood_dark", (x, 0.73, -0.208), (0.042, 0.24, 0.014), skip="+y -y")


# ---------------------------------------------------------------- tables

def coffee_table(m):
    b = m.body
    b.box("wood", (0, 0.4, 0), (1.1, 0.05, 0.6), 0.014)
    b.box("wood_dark", (0, 0.35, 0), (0.98, 0.06, 0.48), skip="+y")
    legs(b, "wood_dark", (-0.48, 0.48), (-0.24, 0.24), 0.38, 0.065)
    b.box("wood", (0, 0.13, 0), (0.95, 0.025, 0.47))
    sheet(b, "paper", 0.2, 0.429, 0.05, 0.23, 0.3, 20)
    sheet(b, "paper", 0.16, 0.436, 0.03, 0.22, 0.29, -8)


def tv_stand(m):
    b = m.body
    b.box("wood_dark", (0, 0.475, 0), (1.4, 0.05, 0.44), 0.012)
    b.box("wood_dark", (0, 0.055, 0), (1.4, 0.05, 0.44), 0.012)
    for x in (-0.67, -0.24, 0.24, 0.67):
        b.box("wood_dark", (x, 0.265, -0.005), (0.04, 0.37, 0.4), skip="+y -y")
    b.box("wood_dark", (0, 0.265, -0.2), (1.34, 0.37, 0.015), skip="+y -y")
    legs(b, "polymer", (-0.6, 0.6), (-0.15, 0.15), 0.035, 0.07)
    b.box("wood_dark", (0.455, 0.265, 0.185), (0.385, 0.36, 0.02), 0.008)
    b.box("polymer", (0, 0.27, -0.01), (0.45, 0.03, 0.34))
    b.box("polymer", (0, 0.12, 0.02), (0.36, 0.08, 0.28), 0.01)
    b.box("polymer", (0, 0.515, -0.05), (0.42, 0.03, 0.2), 0.01)
    b.box("polymer", (0, 0.56, -0.06), (0.1, 0.1, 0.04), skip="+y -y")
    b.box("polymer", (0, 0.83, -0.062), (1.1, 0.6, 0.06), 0.012, skip="+z")
    screen(b, "polymer", "screen_off", 0, 0.83, -0.032, 1.076, 0.576, 0.032, 0.008)
    b.box("polymer", (0, 0.83, -0.105), (0.6, 0.34, 0.03), skip="+z")


def dining_table(m):
    b = m.body
    b.box("wood", (0, 0.74, 0), (1.6, 0.05, 0.9), 0.014)
    for s in (-1, 1):
        b.box("wood_dark", (0, 0.675, s * 0.37), (1.4, 0.08, 0.025), skip="+y")
        b.box("wood_dark", (s * 0.71, 0.675, 0), (0.025, 0.08, 0.72), skip="+y")
    legs(b, "wood_dark", (-0.72, 0.72), (-0.38, 0.38), 0.72, 0.075)
    for x in (-0.45, 0.45):
        for s in (-1, 1):
            wood_chair(b, "wood", "wood_dark", x, s * 0.62, 0 if s > 0 else 180)
    b.tube("plastic_white", (0.2, 0.764, 0.1), (0.2, 0.79, 0.1), 0.07, 0.115, 8)


def office_chair(b, x, z, rot, lean):
    with b.at((x, 0, z), (0, rot, 0)):
        b.box("fabric_grey", (0, 0.46, 0), (0.46, 0.08, 0.44), 0.025)
        b.box("fabric_grey", (0, 0.78, 0.2), (0.44, 0.48, 0.06), 0.024, rot=(lean, 0, 0))
        b.box("steel_dark", (0, 0.5, 0.235), (0.06, 0.34, 0.02))
        b.box("steel_dark", (0, 0.41, 0.06), (0.1, 0.03, 0.36))
        b.tube("steel_dark", (0, 0.04, 0), (0, 0.41, 0), 0.03, sides=5, caps="")
        for a in (0, 60, 120):
            b.box("steel_dark", (0, 0.04, 0), (0.46, 0.04, 0.05), rot=(0, a, 0))


def conference_table(m):
    b = m.body
    b.extrude("wood_dark", [(-2.0, 0.71), (2.0, 0.71), (2.0, 0.77), (-2.0, 0.77)], 1.4, "z", 0.02)
    for x in (-1.4, 1.4):
        b.box("metal_grey", (x, 0.37, 0), (0.12, 0.68, 0.7), 0.015)
        b.box("metal_grey", (x, 0.02, 0), (0.2, 0.04, 0.9), 0.01)
    b.box("metal_grey", (0, 0.3, 0), (2.7, 0.12, 0.05))
    for i in range(4):
        for s in (-1, 1):
            office_chair(b, -1.5 + i, s * 0.97, (i * 23 + (7 if s > 0 else 15)) % 19 - 9 + (0 if s > 0 else 180), 5)
    sheet(b, "paper", 0.6, 0.776, 0.2, 0.22, 0.3, 12)
    sheet(b, "paper", -0.9, 0.776, -0.3, 0.22, 0.3, -20)


def workbench(m):
    b = m.body
    for z in (-0.234, 0, 0.234):
        b.box("wood", (0, 0.9, z), (2.0, 0.06, 0.226), 0.01)
    legs(b, "wood_dark", (-0.92, 0.92), (-0.29, 0.29), 0.87, 0.1)
    for z in (-0.3, 0.3):
        b.box("wood_dark", (0, 0.81, z), (1.8, 0.1, 0.04), skip="+y")
    b.box("plywood", (0, 0.25, 0), (1.9, 0.03, 0.62))
    b.box("plywood", (0, 1.54, -0.335), (2.0, 1.22, 0.03))
    # Pegboard tools: hammer, saw, wrenches, pliers
    z = -0.305
    b.box("wood", (-0.8, 1.5, z), (0.035, 0.3, 0.03))
    b.box("steel_dark", (-0.8, 1.67, z), (0.14, 0.05, 0.04))
    b.quad("steel_dark", [(-0.6, 1.5, z), (-0.1, 1.6, z), (-0.1, 1.64, z), (-0.6, 1.64, z)], (0, 0, 1))
    b.box("wood", (-0.62, 1.57, z), (0.11, 0.15, 0.03))
    for i, r in enumerate((-8, 0, 12)):
        b.box("steel_dark", (0.12 + i * 0.16, 1.6, z), (0.032, 0.28 - i * 0.04, 0.02), rot=(0, 0, r))
        b.box("steel_dark", (0.12 + i * 0.16, 1.75 - i * 0.02, z), (0.065, 0.05, 0.02), rot=(0, 0, r))
    b.box("metal_red", (0.72, 1.62, z), (0.04, 0.2, 0.03), rot=(0, 0, 15))
    b.box("wood", (0, 1.25, -0.27), (1.6, 0.03, 0.12))
    # Vice, toolbox and stored box
    b.box("steel_dark", (-0.7, 0.96, 0.2), (0.12, 0.06, 0.16), 0.01)
    b.box("steel_dark", (-0.7, 1.02, 0.12), (0.18, 0.1, 0.05), 0.01)
    b.box("steel_dark", (-0.7, 1.02, 0.26), (0.18, 0.1, 0.05), 0.01)
    b.box("metal_red", (0.55, 0.99, 0.02), (0.5, 0.12, 0.22), 0.012)
    b.box("metal_red", (0.55, 1.07, 0.02), (0.46, 0.04, 0.18), 0.012)
    b.box("steel_dark", (0.55, 1.1, 0.02), (0.2, 0.025, 0.03))
    b.box("cardboard", (-0.5, 0.4, 0.05), (0.5, 0.28, 0.4), 0.01)
    b.box("cardboard", (0.4, 0.36, -0.02), (0.36, 0.2, 0.36), 0.01, rot=(0, 9, 0))


# ---------------------------------------------------------------- bedroom

def bed(m, w, blanket):
    b = m.body
    for s in (-1, 1):
        b.box("wood", (s * (w / 2 - 0.03), 0.24, 0), (0.06, 0.2, 2.0), 0.012)
    b.box("wood", (0, 0.24, 0.99), (w, 0.24, 0.06), 0.012)
    b.box("wood", (0, 0.2, 0), (w - 0.1, 0.06, 1.96), skip="+y")
    legs(b, "wood_dark", (-w / 2 + 0.05, w / 2 - 0.05), (0.96,), 0.16, 0.08)
    b.box("mattress", (0, 0.42, 0.0), (w - 0.08, 0.22, 1.94), 0.05)
    b.box(blanket, (0, 0.53, 0.37), (w - 0.02, 0.06, 1.25), 0.025, rot=(0, 2, 0))
    b.box(blanket, (0.01, 0.565, -0.22), (w - 0.04, 0.05, 0.2), 0.022, rot=(0, 4, 0))
    for s in (-1, 1):
        b.box(blanket, (s * (w / 2 - 0.022), 0.45, 0.4), (0.02, 0.18, 1.1), skip="+y")
    b.box("wood_dark", (0, 0.68, -1.01), (w - 0.08, 0.8, 0.04), skip="-y")
    b.box("wood_dark", (0, 1.13, -1.01), (w + 0.04, 0.14, 0.08), 0.02)
    for s in (-1, 1):
        b.box("wood_dark", (s * (w / 2 - 0.03), 0.56, -1.01), (0.09, 1.12, 0.07), 0.012)
    for i in range(2 if w > 1.2 else 1):
        x = 0.0 if w <= 1.2 else -0.38 + i * 0.76
        b.box("plastic_white", (x, 0.585, -0.75), (0.62, 0.13, 0.38), 0.05, rot=(10, 4 - i * 9, 0))


def bed_double(m):
    bed(m, 1.6, "fabric_blue")


def bed_single(m):
    bed(m, 1.0, "fabric_green")


def wardrobe(m):
    b = m.body
    b.box("wood_dark", (0, 0.05, 0), (1.22, 0.1, 0.62), 0.01)
    b.shell("wood", "wood_dark", (0, 1.02, -0.015), (1.18, 1.86, 0.57), "+z", 0.03, 0.008)
    b.box("wood_dark", (0, 1.97, 0), (1.22, 0.06, 0.62), 0.014)
    b.box("wood_dark", (0, 1.7, -0.04), (1.12, 0.025, 0.46))
    b.tube("brass", (-0.56, 1.6, 0), (0.56, 1.6, 0), 0.015, sides=5, caps="")
    for i, x in enumerate((-0.36, -0.18, 0.1)):
        b.box("wood_dark", (x, 1.28, 0), (0.05, 0.64, 0.38), 0.015, rot=(0, i * 7 - 6, 0))
    for s, deg in ((-1, 96), (1, 34)):
        d = door(m, "DoorL" if s < 0 else "DoorR", "wood", (s * 0.295, 1.02, 0.295), 0.578, 1.82, 0.024, s, deg)
        for y, h in ((1.48, 0.72), (0.58, 0.72)):
            d.pane("wood", "wood", [(s * 0.295 - 0.22, y - h / 2, 0.297), (s * 0.295 + 0.22, y - h / 2, 0.297), (s * 0.295 + 0.22, y + h / 2, 0.297), (s * 0.295 - 0.22, y + h / 2, 0.297)], (0, 0, 1), 0.02, -0.006, "wood")
        d.box("brass", (s * 0.045, 1.05, 0.305), (0.02, 0.14, 0.02), skip="-z")


def nightstand(m):
    b = m.body
    b.box("wood_dark", (0, 0.545, 0), (0.5, 0.035, 0.46), 0.01)
    b.shell("wood", "wood_dark", (0, 0.3, -0.01), (0.46, 0.46, 0.4), "+z", 0.02, 0.008)
    legs(b, "wood_dark", (-0.19, 0.19), (-0.17, 0.15), 0.08, 0.05)
    for i, out in enumerate((0.06, 0.22)):
        drawer(m, "Drawer%d" % (i + 1), "wood", "wood_dark", (0, 0.195 + i * 0.213, 0.203), 0.41, 0.2, 0.3, out, "brass")


def dresser(m):
    b = m.body
    b.box("wood", (0, 0.885, 0), (1.2, 0.03, 0.5), 0.01)
    b.shell("wood", "wood_dark", (0, 0.47, -0.01), (1.16, 0.8, 0.47), "+z", 0.03, 0.01)
    b.box("wood_dark", (0, 0.035, -0.01), (1.12, 0.07, 0.42), skip="+y")
    outs = ((0.05, 0.3), (0.14, 0.0), (0.0, 0.1))
    for r in range(3):
        for c in range(2):
            drawer(m, "Drawer%d" % (r * 2 + c + 1), "wood", "wood_dark", (-0.275 + c * 0.55, 0.22 + r * 0.25, 0.239), 0.53, 0.235, 0.3, outs[r][c], "brass")
    for s in (-1, 1):
        b.box("wood_dark", (s * 0.405, 1.3, -0.215), (0.05, 0.84, 0.04), 0.01)
    b.box("wood_dark", (0, 1.71, -0.215), (0.86, 0.04, 0.04), 0.01)
    b.box("wood_dark", (0, 0.97, -0.215), (0.78, 0.05, 0.04))
    b.box("glass_dirty", (0, 1.345, -0.212), (0.77, 0.7, 0.012))
    b.box("wood_dark", (0, 1.345, -0.228), (0.77, 0.7, 0.01))


def mattress(m):
    b = m.body
    b.box("mattress", (0, 0.1, 0), (0.9, 0.16, 1.9), 0.05)
    for y in (0.025, 0.175):
        b.box("mattress", (0, y, 0), (0.86, 0.04, 1.86), 0.015)
    outline = [(-0.16, 0.0), (-0.1, -0.22), (0.06, -0.28), (0.22, -0.18), (0.3, 0.06), (0.2, 0.26), (0.02, 0.3), (-0.12, 0.2)]
    b.quad("blood", [(0.08 + x, 0.1985, 0.2 + z) for x, z in outline], (0, 1, 0))
    b.quad("blood", [(-0.22 + x * 0.3, 0.1985, -0.2 + z * 0.35) for x, z in outline], (0, 1, 0))


def bookshelf(m):
    b = m.body
    b.box("wood_dark", (0, 0.95, -0.155), (0.96, 1.88, 0.03))
    for s in (-1, 1):
        b.box("wood_dark", (s * 0.48, 0.95, 0), (0.04, 1.9, 0.34), 0.008)
    books = ["fabric_red", "fabric_blue", "fabric_green", "paper", "fabric_tan"]
    for i in range(5):
        y = 0.06 + i * 0.44
        b.box("wood_dark", (0, y, -0.005), (0.92, 0.035, 0.32), skip="+x -x")
        if i == 4:
            continue
        x, k = -0.44, 0
        while x < 0.3 - 0.1 * (i % 2):
            w = 0.055 + ((k * 7 + i * 3) % 5) * 0.015
            h = 0.23 + ((k * 5 + i) % 4) * 0.03
            lean = -13 if (k + i * 2) % 9 == 8 else 0
            b.box(books[(k + i) % 5], (x + w / 2 + (0.02 if lean else 0), y + 0.0175 + h / 2, 0.01), (w, h, 0.23), rot=(0, 0, -lean), skip="-y -z")
            x += w + (0.05 if lean else 0.004)
            k += 1
        # a couple left lying flat
        if i % 2:
            b.box(books[i], (0.32, y + 0.04, 0.02), (0.2, 0.045, 0.24), skip="-y")
            b.box(books[(i + 2) % 5], (0.33, y + 0.08, 0.02), (0.18, 0.035, 0.22), rot=(0, 12, 0), skip="-y")
    b.box("wood_dark", (0, 0.025, 0.14), (0.92, 0.05, 0.02), skip="+x -x")


# ---------------------------------------------------------------- kitchen and bathroom

def kitchen_counter(m):
    b = m.body
    m.wall_hung = True
    b.box("wood_dark", (0, 0.06, -0.03), (2.36, 0.1, 0.52), skip="+y")
    b.shell("wood", "wood_dark", (0, 0.44, -0.02), (2.4, 0.66, 0.6), "+z", 0.03, 0.008)
    # Apron above the carcass, open in the middle so the basin can drop in
    for z in (-0.31, 0.27):
        b.box("wood", (0, 0.815, z), (2.4, 0.12, 0.02), skip="+y -y")
    for x in (-1.19, 1.19):
        b.box("wood", (x, 0.815, -0.02), (0.02, 0.12, 0.6), skip="+y -y")
    for x in (-0.6, 0, 0.6):
        b.box("wood", (x, 0.44, 0.0), (0.04, 0.62, 0.5), skip="+y -y")
    b.box("wood_dark", (0, 0.45, -0.06), (2.32, 0.02, 0.44))
    # Worktop in strips round the sink
    b.box("plastic_grey", (-0.505, 0.9, 0.01), (1.43, 0.05, 0.66), 0.012)
    b.box("plastic_grey", (1.0, 0.9, 0.01), (0.43, 0.05, 0.66), 0.012)
    b.box("plastic_grey", (0.4975, 0.9, 0.275), (0.575, 0.05, 0.13), 0.012)
    b.box("plastic_grey", (0.4975, 0.9, -0.255), (0.575, 0.05, 0.13), 0.012)
    b.shell("steel", "steel", (0.4975, 0.85, 0.01), (0.575, 0.15, 0.42), "+y", 0.03)
    b.box("plastic_grey", (0, 0.975, -0.31), (2.4, 0.1, 0.02), skip="-y")
    b.path("chrome", [(0.5, 0.92, -0.24), (0.5, 1.14, -0.24), (0.5, 1.17, -0.18), (0.5, 1.12, -0.06)], 0.016, 5)
    for s in (-1, 1):
        b.box("chrome", (0.5 + s * 0.09, 0.94, -0.24), (0.05, 0.04, 0.03))
    # Wall cupboards
    b.box("wood", (0, 1.75, -0.16), (2.4, 0.7, 0.3), 0.012)
    for i in range(4):
        x = -0.9 + i * 0.6
        s = -1 if i % 2 == 0 else 1
        d = door(m, "Door%d" % (i + 1), "wood", (x, 0.49, 0.302), 0.56, 0.72, 0.02, s, (70, 8, 100, 22)[i])
        d.box("wood_dark", (x, 0.49, 0.304), (0.44, 0.58, 0.008), skip="-z")
        d.box("steel", (x - s * 0.2, 0.76, 0.314), (0.1, 0.022, 0.02), skip="-z")
        b.box("wood_dark", (x, 1.75, -0.006), (0.55, 0.64, 0.014), skip="-z")
        b.box("steel", (x - s * 0.2, 1.5, 0.01), (0.1, 0.022, 0.02), skip="-z")


def stove(m):
    b = m.body
    b.shell("metal_white", "steel_dark", (0, 0.43, -0.015), (0.75, 0.86, 0.6), "+z", (0.06, 0.15), 0.012, 0.5)
    b.box("metal_white", (0, 0.89, 0), (0.76, 0.06, 0.64), 0.014)
    b.box("steel_dark", (0, 0.921, 0.01), (0.68, 0.008, 0.54), skip="-y")
    for x in (-0.17, 0.17):
        for z in (-0.12, 0.14):
            b.tube("steel", (x, 0.922, z), (x, 0.938, z), 0.1, 0.085, 8, caps="b", cap_mat="steel_dark")
    b.box("metal_white", (0, 0.8, 0.29), (0.74, 0.1, 0.03), 0.008)
    for i in range(5):
        b.tube("steel_dark", (-0.26 + i * 0.13, 0.8, 0.3), (-0.26 + i * 0.13, 0.8, 0.33), 0.025, 0.02, 6, caps="b")
    b.box("metal_white", (0, 0.08, 0.295), (0.7, 0.12, 0.03), 0.008)
    b.box("steel", (0, 0.4, -0.02), (0.62, 0.01, 0.42))
    d = m.part("OvenDoor", (0, 0.15, 0.285)).swing((1, 0, 0), 78)
    d.box("metal_white", (0, 0.45, 0.296), (0.7, 0.58, 0.025), 0.008, skip="+z")
    d.pane("metal_white", "glass_dirty", [(-0.34, 0.17, 0.309), (0.34, 0.17, 0.309), (0.34, 0.73, 0.309), (-0.34, 0.73, 0.309)], (0, 0, 1), (0.1, 0.08, 0.14, 0.08), 0.008, "steel_dark")
    d.box("steel", (0, 0.685, 0.335), (0.56, 0.025, 0.02), 0.006)
    for x in (-0.25, 0.25):
        d.box("steel", (x, 0.685, 0.318), (0.02, 0.022, 0.02), skip="+z")


def molded_basin(b, profile, steps=7):
    """Trace the outside up, over the rolled lip and down to the drain floor.

    Each station gives height, half width, back and front Z, corner radius.
    Independent end positions allow a steep tap end and a reclining back.
    """
    rings = []
    for y, width, back, front, radius in profile:
        assert 0 < radius < min(width, (front - back) / 2)
        ring = []
        for corner, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
            x = sx * (width - radius)
            z = front - radius if sz > 0 else back + radius
            for i in range(steps + 1):
                angle = (corner + i / steps) * math.pi / 2
                ring.append((x + radius * math.cos(angle), y, z + radius * math.sin(angle)))
        rings.append(ring)
    faces = []
    top = max(row[0] for row in profile)
    for lower, upper in zip(rings, rings[1:]):
        wear = 0.55 if max(lower[0][1], upper[0][1]) == top else 0.0
        for i in range(len(lower)):
            faces.append(([lower[i-1], upper[i-1], upper[i], lower[i]], "plastic_white", wear))
    b.round_faces.append((len(b.faces), len(faces)))
    faces.append((rings[0], "plastic_white", 0.0))
    faces.append((rings[-1][::-1], "plastic_white", 0.0))
    b._emit(faces)


def basin_fittings(b, deck, z, reach, rise, spacing, floor, drain_z):
    """Bent chrome spout, mounting collars, twin lever taps and inset plug."""
    metal = "chrome"
    radius = reach / 2
    shoulder = deck + rise - radius
    b.tube(metal, (0, deck, z), (0, deck + .013, z), .029, .022, caps="b")
    # Sweep one continuous tube around the bend so adjacent segments share normals.
    def section(y, depth, angle):
        return [(.014 * math.cos(t), y + .014 * math.sin(t) * math.sin(angle),
                 depth - .014 * math.sin(t) * math.cos(angle))
                for t in (math.tau * i / 12 for i in range(12))]

    rings = [section(deck + .012, z, 0)]
    for i in range(15):
        angle = math.pi * i / 14
        rings.append(section(shoulder + radius * math.sin(angle),
                             z + radius * (1 - math.cos(angle)), angle))
    faces = []
    for a, c in zip(rings, rings[1:]):
        for i in range(len(a)):
            faces.append(([a[i-1], a[i], c[i], c[i-1]], metal, .25))
    b.round_faces.append((len(b.faces), len(faces)))
    b._emit(faces)
    end = z + reach
    b.tube(metal, (0, shoulder, end), (0, shoulder - .018, end), .016, caps="ab")
    for side in (-1, 1):
        x = side * spacing
        b.tube(metal, (x, deck, z), (x, deck + .012, z), .029, .023, caps="b")
        b.tube(metal, (x, deck + .012, z), (x, deck + .056, z), .017, .013, caps="b")
        b.tube(metal, (x, deck + .046, z), (x + side * .054, deck + .054, z), .009, .007, caps="b")
    b.tube(metal, (0, floor, drain_z), (0, floor + .003, drain_z), .035, .031, 20, caps="b")
    b.tube(metal, (0, floor + .003, drain_z), (0, floor + .006, drain_z), .022, sides=16, caps="b")


def bathtub(m):
    b = m.body
    molded_basin(b, [
        (.000, .326, -.775, .775, .155),
        (.038, .326, -.775, .775, .155),
        (.045, .349, -.798, .798, .168),
        (.063, .360, -.809, .809, .174),
        (.120, .365, -.814, .814, .177),
        (.506, .383, -.833, .833, .186),
        (.519, .385, -.835, .835, .188),
        (.527, .396, -.846, .846, .199),
        (.538, .400, -.850, .850, .203),
        (.552, .395, -.845, .845, .198),
        (.560, .382, -.832, .832, .185),
        (.560, .351, -.733, .801, .218),
        (.554, .339, -.721, .789, .215),
        (.539, .332, -.714, .782, .214),
        (.500, .327, -.709, .765, .212),
        (.223, .295, -.675, .596, .192),
        (.166, .278, -.655, .545, .186),
        (.131, .250, -.625, .495, .178),
        (.115, .213, -.588, .452, .151),
        (.112, .180, -.555, .414, .130),
    ], steps=9)
    basin_fittings(b, .560, -.783, .192, .175, .116, .112, -.488)


def ring_y(mat, b, y0, y1, outer0, outer1, inward=False):
    """Band between two outlines at heights y0 and y1."""
    n = len(outer0)
    for i in range(n):
        j = (i + 1) % n
        p, q = outer0[i], outer0[j]
        r, s = outer1[i], outer1[j]
        cx = sum(a[0] for a in outer0) / n
        cz = sum(a[1] for a in outer0) / n
        h = ((p[0] + q[0]) / 2 - cx, 0.0, (p[1] + q[1]) / 2 - cz)
        if inward:
            h = (-h[0], 0.2, -h[2])
        if abs(y1 - y0) < 1e-6:
            h = (0, 1, 0)
        b.quad(mat, [(p[0], y0, p[1]), (q[0], y0, q[1]), (s[0], y1, s[1]), (r[0], y1, r[1])], h, 0.4)


def oval(rx, rz, cz, n=10):
    return [(math.cos((i + 0.5) * math.tau / n) * rx, cz + math.sin((i + 0.5) * math.tau / n) * rz) for i in range(n)]


def toilet(m):
    b, w = m.body, "plastic_white"
    foot, waist, rim = oval(0.14, 0.2, 0.02), oval(0.12, 0.17, 0.02), oval(0.2, 0.25, 0.08)
    ring_y(w, b, 0.0, 0.14, foot, waist)
    ring_y(w, b, 0.14, 0.36, waist, rim)
    ring_y(w, b, 0.36, 0.4, rim, rim)
    seat, hole = oval(0.205, 0.25, 0.075), oval(0.12, 0.16, 0.09)
    ring_y(w, b, 0.4, 0.425, seat, seat)
    ring_y(w, b, 0.425, 0.425, seat, hole)
    bowl = oval(0.05, 0.07, 0.05)
    ring_y(w, b, 0.425, 0.25, hole, bowl, True)
    b.quad(w, [(x, 0.25, z) for x, z in bowl], (0, 1, 0))
    b.box(w, (0, 0.3, -0.2), (0.3, 0.2, 0.14), 0.02)
    b.box(w, (0, 0.59, -0.215), (0.4, 0.38, 0.17), 0.025)
    b.box(w, (0, 0.785, -0.215), (0.42, 0.035, 0.19), 0.012)
    with b.at((0, 0.43, -0.12), (-78, 0, 0)):
        b.box(w, (0, 0.0, 0.18), (0.38, 0.025, 0.36), 0.012)
    b.box(w, (-0.13, 0.7, -0.122), (0.07, 0.02, 0.025))


def bathroom_sink(m):
    b, w = m.body, "plastic_white"
    b.tube(w, (0, 0, -.04), (0, .08, -.04), .15, .11, 28, .009, caps="b")
    b.tube(w, (0, .08, -.04), (0, .66, -.05), .09, .115, 28, caps="")
    b.tube(w, (0, .62, -.05), (0, .685, -.035), .116, .145, 28, caps="a")
    molded_basin(b, [
        (.675, .153, -.196, .122, .143),
        (.690, .190, -.220, .161, .160),
        (.727, .237, -.247, .194, .180),
        (.790, .278, -.265, .215, .188),
        (.842, .290, -.270, .220, .185),
        (.860, .286, -.266, .216, .181),
        (.868, .274, -.254, .204, .169),
        (.868, .232, -.162, .181, .167),
        (.857, .222, -.152, .171, .157),
        (.803, .201, -.133, .152, .137),
        (.758, .158, -.101, .120, .106),
        (.741, .110, -.074, .093, .080),
        (.739, .080, -.060, .070, .061),
    ])
    basin_fittings(b, .868, -.205, .121, .100, .107, .739, 0)
    b.tube("steel", (0, .6, -.12), (0, .48, -.25), .02, sides=12)


def bathroom_cabinet(m):
    b = m.body
    b.box("plastic_grey", (0, 0.04, -0.03), (0.84, 0.08, 0.4), skip="+y")
    b.shell("plastic_white", "plastic_grey", (0, 0.45, -0.015), (0.9, 0.76, 0.46), "+z", 0.025, 0.008)
    b.box("plastic_grey", (0, 0.42, -0.04), (0.84, 0.02, 0.36))
    b.box("tile", (0, 0.85, 0.01), (0.94, 0.04, 0.54), 0.01)
    molded_basin(b, [
        (.870, .149, -.068, .148, .105),
        (.882, .181, -.096, .176, .132),
        (.912, .217, -.127, .207, .163),
        (.945, .230, -.140, .220, .177),
        (.952, .225, -.135, .215, .172),
        (.952, .214, -.124, .204, .161),
        (.946, .209, -.119, .199, .156),
        (.920, .191, -.101, .181, .138),
        (.898, .151, -.070, .150, .107),
        (.891, .090, -.030, .110, .068),
    ])
    basin_fittings(b, .870, -.175, .116, .140, .092, .891, .04)
    for s in (-1, 1):
        d = door(m, "DoorL" if s < 0 else "DoorR", "plastic_white", (s * 0.217, 0.45, 0.237), 0.42, 0.7, 0.02, s, 85 if s < 0 else 30)
        d.box("plastic_grey", (s * 0.217, 0.45, 0.239), (0.3, 0.56, 0.008), skip="-z")
        d.box("chrome", (s * 0.04, 0.62, 0.247), (0.02, 0.1, 0.02), skip="-z")
    # Mirror cabinet above
    b.box("tile", (0, .951, -.248), (.60, .162, .018), skip="-y")
    b.box("plastic_white", (0, 1.45, -0.235), (0.76, 0.76, 0.05), 0.01, skip="+z")
    screen(b, "plastic_white", "glass_dirty", 0, 1.45, -0.21, 0.74, 0.74, 0.035, 0.006)
    b.box("plastic_white", (0, 1.04, -0.2), (0.6, 0.016, 0.1))
    b.box("plastic_white", (0, 1.06, -0.245), (0.6, 0.06, 0.02))


def washer(m):
    b = m.body
    b.box("metal_white", (0, 0.45, 0), (0.6, 0.82, 0.58), 0.022)
    b.box("plastic_grey", (0, 0.03, 0), (0.54, 0.06, 0.5), skip="+y")
    b.box("plastic_grey", (0, 0.78, 0.285), (0.56, 0.11, 0.03), 0.01)
    b.tube("metal_white", (0.17, 0.78, 0.29), (0.17, 0.78, 0.312), 0.034, 0.03, 8, caps="b")
    b.box("metal_white", (-0.17, 0.78, 0.295), (0.17, 0.07, 0.02), 0.006)
    b.tube("plastic_grey", (0, 0.41, 0.28), (0, 0.41, 0.297), 0.225, 0.21, 10, caps="b")
    b.box("plastic_grey", (0.2, 0.1, 0.292), (0.1, 0.06, 0.008))
    d = m.part("Door", (-0.2, 0.41, 0.297)).swing((0, 1, 0), -95)
    d.tube("metal_white", (0, 0.41, 0.297), (0, 0.41, 0.314), 0.2, 0.18, 10, caps="ab")
    d.tube("glass_dirty", (0, 0.41, 0.313), (0, 0.41, 0.324), 0.135, 0.11, 10, caps="b")
    d.box("plastic_grey", (0.165, 0.41, 0.315), (0.03, 0.08, 0.02))


# ---------------------------------------------------------------- office

def whiteboard(m):
    b = m.body
    m.anchors = "wall"
    b.box("metal_white", (0, 1.5, 0), (2.0, 1.2, 0.03), 0.006, skip="+z")
    screen(b, "metal_white", "plastic_white", 0, 1.5, 0.018, 1.99, 1.19, 0.04, 0.006)
    b.box("metal_white", (0, 0.915, 0.06), (1.6, 0.02, 0.1))
    b.box("metal_white", (0, 0.93, 0.105), (1.6, 0.03, 0.012), skip="-y")
    for x, mat in ((-0.3, "paint_red"), (-0.1, "plastic_blue"), (0.12, "paint_red")):
        b.box(mat, (x, 0.934, 0.06), (0.13, 0.018, 0.02))
    z = 0.0155
    for x, y, w, mat in ((-0.45, 1.8, 0.6, "paint_red"), (-0.3, 1.68, 0.9, "plastic_blue"), (-0.4, 1.58, 0.7, "plastic_blue"),
                         (-0.25, 1.48, 1.0, "plastic_blue"), (-0.5, 1.38, 0.5, "plastic_blue")):
        flat(b, mat, x, y, z, w, 0.022)
    for p, q in (((0.5, 1.3), (0.85, 1.75)), ((0.85, 1.3), (0.5, 1.75))):
        b.quad("paint_red", [(p[0] - 0.015, p[1], z), (p[0] + 0.015, p[1], z), (q[0] + 0.015, q[1], z), (q[0] - 0.015, q[1], z)], (0, 0, 1))


def monitor(b, x, y, z, front=1):
    """Small flat monitor standing at y. front: +1 faces +z, -1 faces -z."""
    with b.at((x, y, z), (0, 0 if front > 0 else 180, 0)):
        b.box("plastic_grey", (0, 0.012, 0), (0.24, 0.024, 0.17), 0.006, skip="-y")
        b.box("plastic_grey", (0, 0.09, -0.02), (0.06, 0.16, 0.03), skip="+y -y")
        b.box("plastic_grey", (0, 0.27, 0), (0.5, 0.33, 0.04), 0.012, skip="+z")
        screen(b, "plastic_grey", "screen_off", 0, 0.27, 0.02, 0.476, 0.306, 0.03, 0.006)


def cubicle(m):
    b = m.body
    b.box("fabric_grey", (0, 0.72, -1.18), (2.36, 1.32, 0.05))
    b.box("fabric_grey", (-1.18, 0.72, 0.02), (0.05, 1.32, 2.36))
    b.box("metal_grey", (0, 1.41, -1.18), (2.42, 0.05, 0.07), 0.01)
    b.box("metal_grey", (-1.18, 1.41, 0.02), (0.07, 0.05, 2.38), 0.01)
    for x, z in ((-1.18, -1.18), (1.18, -1.18), (0, -1.18), (-1.18, 1.18), (-1.18, 0)):
        b.box("metal_grey", (x, 0.7, z), (0.06, 1.4, 0.06), skip="+y")
    b.box("metal_grey", (0, 0.05, -1.18), (2.36, 0.06, 0.056), skip="-y")
    b.box("metal_grey", (-1.18, 0.05, 0.02), (0.056, 0.06, 2.36), skip="-y")
    b.box("plastic_grey", (0, 0.73, -0.82), (2.3, 0.04, 0.68), 0.01)
    b.box("plastic_grey", (-0.82, 0.73, 0.21), (0.68, 0.04, 1.38), 0.01)
    b.box("metal_grey", (-0.5, 0.36, 0.86), (0.04, 0.7, 0.04), skip="+y")
    b.box("metal_grey", (0.6, 0.36, -0.82), (0.4, 0.7, 0.6), 0.012)
    for y in (0.59, 0.36, 0.14):
        b.box("metal_grey", (0.6, y, -0.516), (0.36, 0.19 if y > 0.2 else 0.22, 0.016), 0.005, skip="-z")
        b.box("steel_dark", (0.6, y + 0.04, -0.502), (0.12, 0.02, 0.016), skip="-z")
    monitor(b, -0.4, 0.75, -0.98)
    b.box("plastic_grey", (-0.4, 0.76, -0.7), (0.42, 0.02, 0.14), 0.006, skip="-y")
    sheet(b, "paper", 0.2, 0.755, -0.8, 0.22, 0.3, 15)
    sheet(b, "paper", -0.8, 0.755, 0.3, 0.22, 0.3, 80)
    for x, y in ((0.3, 1.15), (0.62, 1.08), (0.48, 1.2)):
        flat(b, "paper", x, y, -1.151, 0.15, 0.2)
    office_chair(b, -0.3, -0.25, 14, 4)


def copier(m):
    b = m.body
    b.box("plastic_white", (0, 0.5, 0), (0.98, 0.92, 0.68), 0.025)
    b.box("plastic_grey", (0, 0.02, 0), (0.92, 0.04, 0.62), skip="+y")
    for i in range(3):
        y = 0.16 + i * 0.19
        b.box("plastic_grey", (0, y, 0.336), (0.86, 0.165, 0.02), 0.006, skip="-z")
        b.box("plastic_white", (0, y + 0.05, 0.344), (0.2, 0.03, 0.012), skip="-z")
    b.box("plastic_grey", (-0.06, 0.985, 0), (0.86, 0.05, 0.62), 0.012)
    b.box("plastic_white", (-0.06, 1.045, -0.02), (0.82, 0.08, 0.56), 0.02)
    b.box("plastic_white", (-0.2, 1.085, -0.02), (0.4, 0.03, 0.4), 0.01)
    with b.at((0.37, 1.0, 0.25), (-25, 0, 0)):
        b.box("plastic_grey", (0, 0.02, 0), (0.22, 0.04, 0.15), 0.008)
        b.box("screen_off", (-0.02, 0.043, 0), (0.15, 0.006, 0.1), skip="-y")
    b.box("plastic_grey", (-0.54, 0.83, 0), (0.14, 0.02, 0.36), rot=(0, 0, -12))
    b.box("paper", (-0.545, 0.85, 0), (0.12, 0.015, 0.29), rot=(0, 0, -12))


def water_cooler(m):
    b = m.body
    b.box("plastic_white", (0, 0.49, 0), (0.34, 0.98, 0.33), 0.025, skip="-y")
    b.box("plastic_blue", (0, 0.8, 0.166), (0.26, 0.2, 0.01), skip="-z")
    for x in (-0.06, 0.06):
        b.box("plastic_blue" if x < 0 else "plastic_white", (x, 0.82, 0.18), (0.035, 0.05, 0.03), skip="-z")
    b.box("plastic_blue", (0, 0.66, 0.175), (0.24, 0.02, 0.025))
    b.box("plastic_white", (0, 0.36, 0.167), (0.27, 0.44, 0.01), 0.004, skip="-z")
    b.tube("plastic_white", (0, 0.97, 0), (0, 1.02, 0), 0.12, 0.09, 8, caps="b")
    b.tube("glass", (0, 1.0, 0), (0, 1.07, 0), 0.06, 0.15, 8, caps="")
    b.tube("glass", (0, 1.07, 0), (0, 1.38, 0), 0.15, sides=8, caps="")
    b.tube("glass", (0, 1.38, 0), (0, 1.43, 0), 0.15, 0.11, 8, caps="b")
    b.tube("plastic_blue", (0, 1.0, 0), (0, 1.2, 0), 0.05, 0.11, 8, caps="ab")


def server_rack(m):
    b = m.body
    b.shell("metal_black", "metal_black", (0, 1.02, -0.005), (0.62, 1.96, 0.99), "+z", (0.035, 0.05), 0.012, 0.8)
    b.box("metal_black", (0, 0.02, 0), (0.56, 0.04, 0.9), skip="+y")
    for s in (-1, 1):
        b.box("steel_dark", (s * 0.265, 1.02, 0.455), (0.03, 1.84, 0.02), skip="+y -y")
    heights = [0.2, 0.2, 0.1, 0.1, 0.2, 0.3, 0.1, 0.1, 0.2, 0.1]
    y = 0.13
    for i, h in enumerate(heights):
        c = y + h / 2
        y += h + 0.012
        if i == 6:
            continue        # an empty slot
        p = b
        if i in (3, 5):
            p = m.part("Unit%d" % i, (0, c, 0.47)).slide((0, 0, 0.34 if i == 5 else 0.2))
        p.box("steel_dark", (0, c, 0.27), (0.5, h - 0.004, 0.4), skip="-z")
        # Slotted intake and rack ears travel with each sliding unit.
        for slot in range(10):
            p.box("metal_black", (-0.199 + slot * 0.023, c, 0.471), (0.012, min(0.064, h * 0.56), 0.003), skip="-z")
        for side in (-1, 1):
            p.box("metal_black", (side * 0.236, c, 0.474), (0.018, h * 0.8, 0.01), skip="-z")
        for k in range(1 if h < 0.15 else 2):
            p.box("light_green" if (i + k) % 3 != 2 else "light_amber", (0.19 - k * 0.06, c, 0.473), (0.03, 0.02, 0.008), skip="-z")
        p.box("metal_black", (-0.1, c, 0.473), (0.22, h * 0.5, 0.008), skip="-z")
        if h >= 0.2:
            for s in (-1, 1):
                p.box("metal_black", (s * 0.225, c, 0.485), (0.018, h * 0.6, 0.03), skip="-z")


def reception_desk(m):
    b = m.body
    b.box("wood", (0, 0.57, 0.08), (3.56, 1.0, 0.34), 0.015)
    b.box("plastic_grey", (0, 0.04, 0.06), (3.5, 0.08, 0.32), skip="+y")
    for x in (-1.32, -0.44, 0.44, 1.32):
        b.box("wood", (x, 0.58, 0.255), (0.78, 0.8, 0.02), skip="-z")
    b.box("plastic_grey", (0, 1.115, 0.05), (3.7, 0.05, 0.65), 0.014)
    b.box("wood", (0, 1.075, 0.05), (3.5, 0.05, 0.4), skip="+y")
    b.box("wood", (0, 0.72, -0.42), (3.44, 0.04, 0.72), 0.01)
    for s in (-1, 1):
        b.box("wood", (s * 1.74, 0.54, -0.37), (0.08, 1.08, 0.94), 0.012)
    b.box("wood", (0.9, 0.36, -0.45), (0.5, 0.7, 0.6), 0.012)
    for i in range(3):
        b.box("plastic_grey", (0.9, 0.58 - i * 0.22, -0.755), (0.42, 0.19, 0.012), skip="+z")
    monitor(b, -0.8, 0.74, -0.35, -1)
    b.box("plastic_grey", (-0.8, 0.75, -0.6), (0.42, 0.02, 0.14), 0.006, skip="-y")
    b.box("plastic_grey", (0.3, 0.765, -0.45), (0.2, 0.05, 0.2), 0.012, skip="-y")


def terminal(m):
    b, g = m.body, "plastic_grey"
    b.box(g, (0, 0.018, 0), (0.26, 0.036, 0.18), 0.01, skip="-y")
    b.box(g, (0, 0.11, -0.01), (0.07, 0.16, 0.04), skip="+y -y")
    b.box(g, (0, 0.32, 0.02), (0.52, 0.34, 0.06), 0.014, skip="+z")
    screen(b, g, "screen", 0, 0.32, 0.05, 0.492, 0.312, (0.036, 0.024, 0.02, 0.024), 0.008)
    b.box(g, (0, 0.33, -0.03), (0.3, 0.2, 0.06), 0.016, skip="+z")
    b.box(g, (0, 0.013, 0.25), (0.44, 0.026, 0.15), 0.008, skip="-y")
    for r in range(3):
        for column in range(12):
            b.box(g, ((column - 5.5) * 0.033, 0.028, 0.2 + r * 0.045), (0.03, 0.012, 0.034), skip="-y")


def vending(m):
    b = m.body
    b.shell("metal_red", "screen_off", (0, 0.96, -0.01), (0.9, 1.88, 0.73), "+z", 0.04, 0.02, 0.3)
    b.box("metal_red", (0, 0.02, 0), (0.8, 0.04, 0.6), skip="+y")
    # Door face built round the display window
    b.box("metal_red", (0.3, 0.96, 0.345), (0.22, 1.8, 0.03), skip="-z")
    b.box("metal_red", (-0.385, 0.96, 0.345), (0.05, 1.8, 0.03), skip="-z")
    b.box("metal_red", (-0.085, 1.79, 0.345), (0.55, 0.14, 0.03), skip="-z")
    b.box("metal_red", (-0.085, 0.24, 0.345), (0.55, 0.36, 0.03), skip="-z")
    b.box("glass_dirty", (-0.085, 1.07, 0.345), (0.55, 1.3, 0.012))
    for i in range(5):
        y = 0.5 + i * 0.25
        b.box("screen_off", (-0.085, y, 0.2), (0.56, 0.015, 0.24))
        for k in range(4):
            if (i * 3 + k * 5) % 4 != 1:
                b.box("metal_red", (-0.285 + k * 0.13, y + 0.085, 0.24), (0.07, 0.15, 0.06), skip="-y -z")
    b.box("screen_off", (-0.085, 0.26, 0.362), (0.42, 0.14, 0.01), skip="-z")
    b.box("screen_off", (0.3, 1.35, 0.362), (0.15, 0.2, 0.01), skip="-z")
    for i in range(3):
        b.box("screen_off", (0.3, 1.16 - i * 0.07, 0.362), (0.12, 0.04, 0.008), skip="-z")
    b.box("screen_off", (0.3, 0.85, 0.363), (0.06, 0.14, 0.02), skip="-z")


def light_panel(m, lens):
    b = m.body
    m.anchors = "ceiling"
    b.box("metal_white", (0, 0.015, 0), (1.2, 0.03, 0.24), 0.006, skip="-y")
    for s in (-1, 1):
        b.quad("metal_white", [(-0.59, 0.002, s * 0.115), (0.59, 0.002, s * 0.115), (0.59, -0.03, s * 0.09), (-0.59, -0.03, s * 0.09)], (0, -0.5, s))
        b.box("metal_white", (s * 0.585, -0.016, 0), (0.03, 0.04, 0.23), 0.006)
    b.box(lens, (0, -0.018, 0), (1.14, 0.038, 0.18), skip="+y +x -x")
    m.empty("Light_Point", (0, -0.1, 0))


def light_ceiling(m):
    light_panel(m, "light_panel")


def light_ceiling_off(m):
    light_panel(m, "screen_off")


def light_emergency(m):
    b = m.body
    m.anchors = "wall"
    b.box("plastic_white", (0, 0, -0.01), (0.3, 0.12, 0.06), 0.012)
    b.box("plastic_white", (0, -0.045, 0.03), (0.27, 0.02, 0.03))
    b.box("light_red", (0, 0.01, 0.034), (0.23, 0.07, 0.032), 0.01, skip="-z")
    m.empty("Light_Point", (0, 0, 0.08))


def television(m):
    b = m.body
    b.extrude("plastic_grey", [(0.235, 0.03), (0.235, 0.53), (0.12, 0.53), (-0.2, 0.45), (-0.26, 0.36), (-0.26, 0.13), (-0.14, 0.03)], 0.66, "x", 0.025)
    b.box("polymer", (0, 0.28, 0.245), (0.68, 0.51, 0.04), 0.014, skip="+z")
    b.pane("polymer", "screen_off", [(-0.326, 0.039, 0.265), (0.17, 0.039, 0.265), (0.17, 0.521, 0.265), (-0.326, 0.521, 0.265)], (0, 0, 1), 0.04, 0.016)
    b.quad("polymer", [(0.17, 0.039, 0.265), (0.326, 0.039, 0.265), (0.326, 0.521, 0.265), (0.17, 0.521, 0.265)], (0, 0, 1))
    for y in (0.43, 0.31):
        b.tube("plastic_grey", (0.25, y, 0.262), (0.25, y, 0.285), 0.042, 0.034, 8, caps="b")
        b.box("paint_white", (0.25, y + 0.018, 0.286), (0.008, 0.026, 0.003), skip="-z")
    for k in range(4):
        b.box("steel_dark", (0.25, 0.12 + k * 0.03, 0.267), (0.11, 0.012, 0.005), skip="-z")
    for x in (-0.25, 0.25):
        b.box("rubber", (x, 0.02, 0.05), (0.07, 0.04, 0.32), skip="+y")
    b.tube("steel_dark", (0, 0.52, 0.17), (0, 0.555, 0.17), 0.05, 0.035, 6, caps="b")
    b.tube("steel", (0, 0.545, 0.17), (-0.24, 0.92, 0.11), 0.007, 0.004, 4)
    b.tube("steel", (0, 0.545, 0.17), (0.3, 0.84, 0.15), 0.007, 0.004, 4)


def computer_workstation(m):
    b, c = m.body, "polymer_tan"
    b.box("plastic_grey", (-0.1, 0.015, -0.12), (0.26, 0.03, 0.2), 0.008, skip="-y")
    b.tube(c, (-0.1, 0.03, -0.13), (-0.1, 0.12, -0.13), 0.06, 0.045, 6, caps="")
    with b.at((-0.1, 0, 0)):
        b.extrude(c, [(-0.04, 0.11), (-0.04, 0.49), (-0.14, 0.47), (-0.33, 0.40), (-0.33, 0.19), (-0.14, 0.12)], 0.44, "x", 0.02)
    b.box(c, (-0.1, 0.3, -0.03), (0.46, 0.38, 0.05), 0.014, skip="+z")
    screen(b, c, "screen_off", -0.1, 0.3, -0.005, 0.432, 0.352, (0.05, 0.035, 0.03, 0.035), 0.014)
    b.box("light_green", (0.07, 0.142, -0.003), (0.014, 0.01, 0.006), skip="-z")
    # Separate keycaps, a space bar and a three-column number pad
    with b.at((-0.1, 0.02, 0.2), (5, 0, 0)):
        b.box(c, (0, 0, 0), (0.46, 0.03, 0.17), 0.008)
        for r in range(4):
            z = -0.05 + r * 0.034
            for k in range(13):
                if r == 3 and 3 <= k <= 9:
                    if k == 6:
                        b.box("plastic_white", (-0.03, 0.02, z), (0.181, 0.012, 0.027), skip="-y")
                    continue
                b.box("plastic_white", (-0.186 + k * 0.026, 0.02, z), (0.023, 0.012, 0.027), skip="-y")
            for k in range(3):
                b.box("plastic_white", (0.162 + k * 0.023, 0.02, z), (0.02, 0.012, 0.027), skip="-y")
    b.box(c, (0.21, 0.016, 0.2), (0.065, 0.032, 0.11), 0.012, skip="-y")
    b.path("polymer", [(0.21, 0.015, 0.146), (0.2, 0.012, 0.06), (0.24, 0.012, -0.06)], 0.005, 4)
    # Tower
    b.box(c, (0.37, 0.215, -0.08), (0.19, 0.43, 0.42), 0.012)
    b.box("plastic_grey", (0.37, 0.215, 0.135), (0.175, 0.41, 0.016), 0.005, skip="-z")
    for k in range(2):
        b.box(c, (0.37, 0.37 - k * 0.06, 0.146), (0.15, 0.048, 0.01), skip="-z")
    b.box("polymer", (0.37, 0.265, 0.144), (0.12, 0.016, 0.004), skip="-z")
    b.box("plastic_white", (0.33, 0.2, 0.147), (0.03, 0.03, 0.01), skip="-z")
    b.box("light_green", (0.41, 0.2, 0.146), (0.012, 0.012, 0.008), skip="-z")
    for k in range(4):
        b.box("steel_dark", (0.37, 0.05 + k * 0.026, 0.145), (0.14, 0.01, 0.005), skip="-z")


def wall_clock(m):
    b = m.body
    m.anchors = "wall"
    b.tube("metal_black", (0, 0.18, 0), (0, 0.18, 0.05), 0.18, 0.18, 10, caps="a")
    n = 10
    # rim, dished in to the face; in phase with tube() along z (its ring starts on +x)

    def ring(r, z):
        return [(math.cos((i + 0.5) * math.tau / n) * r, 0.18 + math.sin((i + 0.5) * math.tau / n) * r, z) for i in range(n)]
    o, f, g = ring(0.18, 0.05), ring(0.155, 0.06), ring(0.15, 0.04)
    for i in range(n):
        j = (i + 1) % n
        b.quad("metal_black", [o[i], o[j], f[j], f[i]], (0, 0, 1), 0.8)
        b.quad("metal_black", [f[i], f[j], g[j], g[i]], (-f[i][0], 0.18 - f[i][1], 0.01))
    b.quad("paper", g, (0, 0, 1))
    for i in range(12):
        a = math.tau * i / 12
        with b.at((math.sin(a) * 0.125, 0.18 + math.cos(a) * 0.125, 0.044), (0, 0, -math.degrees(a))):
            flat(b, "metal_black", 0, 0, 0, 0.014 if i % 3 == 0 else 0.007, 0.034 if i % 3 == 0 else 0.02)
    for deg, w, l, z in ((-305, 0.016, 0.08, 0.047), (-42, 0.011, 0.115, 0.05)):
        with b.at((0, 0.18, z), (0, 0, deg)):
            flat(b, "metal_black", 0, l / 2 - 0.012, 0, w, l)
    b.tube("steel", (0, 0.18, 0.044), (0, 0.18, 0.055), 0.012, sides=6, caps="b")
    b.quad("glass", ring(0.154, 0.0595), (0, 0, 1))


def boxes(m):
    b = m.body
    for c, s, r in (((0, 0.25, 0), (0.6, 0.5, 0.5), 0), ((0.05, 0.68, 0.02), (0.46, 0.36, 0.4), 11), ((0.58, 0.2, 0.1), (0.45, 0.4, 0.42), -8)):
        with b.at(c, (0, r, 0)):
            b.box("cardboard", (0, 0, 0), s, 0.012, skip="-y")
            y, z = s[1] / 2 + 0.003, s[2] / 2
            b.quad("paper", [(-0.035, y, -z + 0.012), (0.035, y, -z + 0.012), (0.035, y, z - 0.012), (-0.035, y, z - 0.012)], (0, 1, 0))
            flat(b, "paper", 0, s[1] / 2 - 0.05, z + 0.003, 0.07, 0.08)
            flat(b, "paper", s[0] * 0.25, -s[1] * 0.15, z + 0.003, 0.12, 0.09)
    # One flap of the open box lifts
    b.box("cardboard", (0.805, 0.41, 0.06), (0.006, 0.07, 0.36), rot=(0, -8, -30))


def gun_safe(m):
    b = m.body
    b.shell("metal_black", "steel_dark", (0, 0.77, -0.02), (0.7, 1.46, 0.56), "+z", 0.06, 0.025)
    legs(b, "steel_dark", (-0.27, 0.27), (-0.24, 0.2), 0.075, 0.1)
    b.box("steel_dark", (0, 1.15, -0.05), (0.58, 0.02, 0.4))
    b.box("steel_dark", (0, 0.45, -0.05), (0.58, 0.02, 0.4))
    d = m.part("Door", (-0.31, 0.77, 0.25)).swing((0, 1, 0), -105)
    d.box("metal_black", (0, 0.77, 0.265), (0.64, 1.38, 0.07), 0.02)
    d.box("steel_dark", (0, 0.77, 0.301), (0.54, 1.26, 0.01), 0.004, skip="-z")
    d.tube("chrome", (0.1, 0.92, 0.305), (0.1, 0.92, 0.335), 0.075, 0.06, 8, caps="b")
    d.tube("chrome", (0.1, 0.68, 0.305), (0.1, 0.68, 0.345), 0.03, sides=6, caps="b")
    for k in range(3):
        a = k * math.tau / 3 + 0.4
        d.tube("chrome", (0.1, 0.68, 0.335), (0.1 + math.cos(a) * 0.12, 0.68 + math.sin(a) * 0.12, 0.335), 0.012, 0.01, 4)
    for y in (0.25, 0.77, 1.29):
        d.tube("chrome", (-0.335, y - 0.06, 0.3), (-0.335, y + 0.06, 0.3), 0.018, sides=6)


KINDS = {f.__name__: f for f in (
    chair, sofa, sofa_red, armchair, coffee_table, tv_stand, bed_double, bed_single, wardrobe, nightstand, dresser,
    kitchen_counter, stove, dining_table, bookshelf, bathtub, toilet, bathroom_cabinet, washer, workbench, gun_safe,
    bathroom_sink, mattress, cubicle, copier, water_cooler, server_rack, conference_table, whiteboard, reception_desk,
    terminal, vending, light_ceiling, light_ceiling_off, light_emergency, dining_chair, television,
    computer_workstation, wall_clock, boxes)}
