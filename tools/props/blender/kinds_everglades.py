"""Wave 9: boats, fishing gear and freight for the Everglades."""
import math

from mathutils import Vector


def _hull_side(b, mat, s, stations):
    """One side of an open hull. stations: (z, half width at the keel, half width at the rail, rail height)."""
    for (z0, k0, r0, h0), (z1, k1, r1, h1) in zip(stations, stations[1:]):
        for off, mt, flip in ((0.0, mat, 1), (0.035, "wood_dark", -1)):
            pts = [(s * (k0 - off), 0.06 + off, z0), (s * (k1 - off), 0.06 + off, z1),
                   (s * (r1 - off), h1, z1), (s * (r0 - off), h0, z0)]
            b.quad(mt, pts, (s * flip, -0.3 * flip, 0))
        b.quad("wood", [(s * r0, h0, z0), (s * r1, h1, z1), (s * (r1 - 0.035), h1, z1), (s * (r0 - 0.035), h0, z0)], (0, 1, 0))
        b.tube("wood", (s * (r0 - 0.012), h0, z0), (s * (r1 - 0.012), h1, z1), 0.028, sides=4, caps="ab")


def skiff(m):
    """Flat-bottomed aluminium fishing skiff, bow towards +z."""
    b = m.body
    st = [(-2.1, 0.6, 0.78, 0.55), (-0.7, 0.66, 0.8, 0.55), (0.7, 0.6, 0.76, 0.58), (1.55, 0.34, 0.5, 0.64), (2.1, 0.02, 0.05, 0.7)]
    for s in (-1, 1):
        _hull_side(b, "metal_galv", s, st)
    for (z0, k0, _, _), (z1, k1, _, _) in zip(st, st[1:]):
        b.quad("metal_galv", [(-k0, 0.06, z0), (k0, 0.06, z0), (k1, 0.06, z1), (-k1, 0.06, z1)], (0, -1, 0))
        b.quad("wood_dark", [(-k0 + 0.03, 0.095, z0), (k0 - 0.03, 0.095, z0), (k1 - 0.03, 0.095, z1), (-k1 + 0.03, 0.095, z1)], (0, 1, 0))
    b.box("wood", (0, 0.38, 2.085), (0.1, 0.64, 0.03), 0.006)
    # transom
    b.box("metal_galv", (0, 0.32, -2.085), (1.36, 0.52, 0.03))
    b.box("wood", (0, 0.57, -2.07), (1.5, 0.05, 0.06), 0.008)
    for z, w in ((-1.45, 1.46), (-0.1, 1.46), (1.1, 1.2)):
        b.box("wood", (0, 0.36, z), (w, 0.045, 0.28), 0.008)
        for s in (-1, 1):
            b.box("metal_galv", (s * (w / 2 - 0.12), 0.21, z), (0.04, 0.27, 0.2))
    # keel strips on the ground
    for s in (-1, 1):
        b.box("rust", (s * 0.28, 0.03, -0.45), (0.07, 0.06, 3.2), 0.008)
    b.tube("wood", (-0.5, 0.42, -0.9), (0.36, 0.42, 1.15), 0.022, sides=5)
    b.box("wood", (0.44, 0.42, 1.34), (0.15, 0.02, 0.42), 0.006, (0, 22, 0))


def outboard_motor(m):
    """Outboard engine clamped to a wooden stand."""
    b = m.body
    with b.at((0, 0, -0.025)):
        for s in (-1, 1):
            b.box("wood", (s * 0.2, 0.36, 0.05), (0.06, 0.72, 0.06), 0.008)
            b.box("wood", (s * 0.2, 0.03, 0.0), (0.09, 0.06, 0.56), 0.01)
        b.box("wood", (0, 0.72, 0.05), (0.5, 0.1, 0.07), 0.01)
        # clamp bracket, leg, gear case and prop
        b.box("steel_dark", (0, 0.72, -0.02), (0.2, 0.16, 0.09), 0.012)
        b.box("metal_black", (0, 0.58, -0.11), (0.1, 0.64, 0.11), 0.018)
        b.tube("metal_black", (0, 0.24, -0.24), (0, 0.24, 0.02), 0.055, 0.035, sides=8, ch=0.01)
        b.box("metal_black", (0, 0.33, -0.11), (0.2, 0.025, 0.24), 0.006)
        b.box("metal_black", (0, 0.15, -0.1), (0.025, 0.13, 0.12), 0.006)
        for a in (0, 120, 240):
            with b.at((0, 0.24, -0.25), (0, 0, a)):
                b.box("steel_dark", (0, 0.07, 0), (0.055, 0.12, 0.012), 0.003, (0, 28, 0))
        # powerhead
        b.box("metal_blue", (0, 1.03, -0.09), (0.34, 0.3, 0.44), 0.07)
        b.box("metal_black", (0, 0.88, -0.09), (0.3, 0.05, 0.4), 0.012)
        b.box("metal_black", (0, 1.19, -0.09), (0.24, 0.04, 0.3), 0.012)
        b.tube("steel_dark", (0, 0.86, 0.1), (0.06, 0.9, 0.3), 0.022, sides=6)
        b.tube("polymer", (0.06, 0.9, 0.28), (0.07, 0.91, 0.36), 0.03, sides=8, ch=0.006)


def crab_trap(m):
    """Wire crab pot with a rope bridle and a cork float inside."""
    b = m.body
    hw, h = 0.31, 0.42
    for y in (0.015, h - 0.015):
        for s in (-1, 1):
            b.tube("rust", (-hw, y, s * hw), (hw, y, s * hw), 0.015, sides=4)
            b.tube("rust", (s * hw, y, -hw), (s * hw, y, hw), 0.015, sides=4)
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.tube("rust", (sx * hw, 0.015, sz * hw), (sx * hw, h - 0.015, sz * hw), 0.015, sides=4)
    for i in range(1, 4):
        t = -hw + i * hw / 2
        for s in (-1, 1):
            b.tube("steel_dark", (t, 0.015, s * hw), (t, h - 0.015, s * hw), 0.006, sides=3)
            b.tube("steel_dark", (s * hw, 0.015, t), (s * hw, h - 0.015, t), 0.006, sides=3)
        b.tube("steel_dark", (t, h - 0.015, -hw), (t, h - 0.015, hw), 0.006, sides=3)
        b.tube("steel_dark", (t, 0.015, -hw), (t, 0.015, hw), 0.006, sides=3)
    for s in (-1, 1):
        b.tube("steel_dark", (-hw, 0.21, s * hw), (hw, 0.21, s * hw), 0.006, sides=3)
        b.tube("steel_dark", (s * hw, 0.21, -hw), (s * hw, 0.21, hw), 0.006, sides=3)
    for sx in (-1, 1):
        b.tube("canvas", (sx * hw, h - 0.015, 0), (0, h + 0.03, 0), 0.01, sides=4)
    b.tube("plastic_yellow", (-0.09, 0.07, 0.05), (0.08, 0.07, 0.08), 0.055, sides=7, ch=0.012)


def fishing_net_rack(m):
    """Drying frame with torn net hanging from it and floats along the foot."""
    b = m.body
    for x in (-1.15, 1.15):
        b.box("wood_dark", (x, 0.95, 0), (0.1, 1.9, 0.1), 0.014)
        b.box("wood_dark", (x, 0.05, 0), (0.1, 0.1, 0.7), 0.014)
        for s in (-1, 1):
            b.tube("wood_dark", (x, 0.08, s * 0.3), (x, 0.6, 0), 0.03, sides=5)
    b.box("wood", (0, 1.82, 0), (2.4, 0.08, 0.09), 0.012)
    b.box("wood", (0, 0.5, -0.02), (2.3, 0.05, 0.04), 0.008)
    # the net: slack verticals and sagging rows
    xs = [-1.02 + i * 0.17 for i in range(13)]

    def sag(x, k):
        return math.sin((x + 1.02) / 2.04 * math.pi) * 0.14 * k
    for i, x in enumerate(xs):
        torn = 0.55 if i in (8, 9) else 0.0
        low = 0.5 + torn - sag(x, 1.0) * (0 if torn else 1)
        b.tube("canvas", (x, 1.8, 0.04), (x + 0.02, max(low, 0.36), 0.07), 0.006, sides=3)
    for row, y in enumerate((1.55, 1.28, 1.0, 0.74)):
        for i in range(12):
            if row >= 2 and i in (7, 8):
                continue
            a, c = xs[i], xs[i + 1]
            k = (row + 1) / 4
            b.tube("canvas", (a, y - sag(a, k), 0.05), (c, y - sag(c, k), 0.05), 0.006, sides=3)
    for x in (-0.8, -0.35, 0.15):
        b.tube("plastic_red", (x, 0.34, 0.07), (x, 0.52, 0.07), 0.065, 0.05, sides=7, ch=0.014)
        b.tube("canvas", (x, 0.5, 0.06), (x, 0.62 - sag(x, 1.0), 0.06), 0.008, sides=3)


def buoy(m):
    """Weathered channel float with a mooring eye."""
    b = m.body
    b.tube("plastic_red", (0, 0, 0), (0, 0.14, 0), 0.14, 0.225, sides=10)
    b.tube("plastic_white", (0, 0.14, 0), (0, 0.36, 0), 0.225, sides=10, caps="")
    b.tube("plastic_red", (0, 0.36, 0), (0, 0.55, 0), 0.225, 0.07, sides=10)
    b.tube("steel_dark", (0, 0.54, 0), (0, 0.68, 0), 0.03, sides=6)
    for s in (-1, 1):
        b.tube("rust", (s * 0.02, 0.66, 0), (s * 0.06, 0.72, 0), 0.016, sides=4)
    b.tube("rust", (-0.06, 0.72, 0), (0.06, 0.72, 0), 0.016, sides=4)


def shipping_container(m):
    """20 ft freight container, doors at +z with one standing ajar."""
    b = m.body
    w, h, d = 2.44, 2.6, 6.06
    b.box("metal_red", (0, 0.2, 0), (w - 0.08, 0.1, d - 0.08), 0.015)
    b.box("metal_red", (0, h - 0.04, 0), (w - 0.1, 0.06, d - 0.1), 0.012)
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.box("rust", (sx * (w / 2 - 0.07), h / 2, sz * (d / 2 - 0.07)), (0.14, h, 0.14), 0.02)
        for y in (0.12, h - 0.07):
            b.box("rust", (sx * (w / 2 - 0.05), y, 0), (0.09, 0.14, d - 0.2), 0.012)
        # corrugated side
        b.box("metal_red", (sx * (w / 2 - 0.06), h / 2, 0), (0.03, h - 0.22, d - 0.24))
        for i in range(14):
            z = -d / 2 + 0.34 + i * (d - 0.68) / 13
            b.box("metal_red", (sx * (w / 2 - 0.032), h / 2, z), (0.03, h - 0.28, 0.2), 0.012)
    for y in (0.12, h - 0.07):
        for sz in (-1, 1):
            b.box("rust", (0, y, sz * (d / 2 - 0.05)), (w - 0.2, 0.14, 0.09), 0.012)
    b.box("metal_red", (0, h / 2, -d / 2 + 0.05), (w - 0.24, h - 0.22, 0.04))
    for i in range(6):
        b.box("metal_red", (-0.9 + i * 0.36, h / 2, -d / 2 + 0.025), (0.2, h - 0.3, 0.03), 0.012)
    for sx in (-1, 1):
        door = (sx * 0.56, h / 2, d / 2 - 0.05)
        b.box("metal_red", door, (1.08, h - 0.24, 0.05), 0.012)
        for x in (sx * 0.28, sx * 0.84):
            b.tube("steel_dark", (x, 0.24, d / 2 - 0.012), (x, h - 0.2, d / 2 - 0.012), 0.014, sides=5)
            b.box("steel_dark", (x - sx * 0.07, 1.08, d / 2 - 0.014), (0.18, 0.035, 0.028), 0.006)
    b.box("warning_yellow", (-0.52, 1.9, d / 2 - 0.022), (0.42, 0.2, 0.008))


def airboat(m):
    """Flat swamp boat with a caged pusher fan at the stern (-z)."""
    b = m.body
    b.extrude("metal_galv", [(-2.45, 0.28), (-2.2, 0.0), (1.5, 0.0), (2.45, 0.36), (2.45, 0.46), (-2.45, 0.46)], 2.3, axis="x", ch=0.025)
    for sx in (-1, 1):
        b.box("metal_olive", (sx * 1.12, 0.5, -0.2), (0.16, 0.12, 4.2), 0.022)
    b.box("wood_dark", (0, 0.475, 0.4), (1.9, 0.03, 3.0), 0.006)
    # raised driver's seat
    for sx in (-1, 1):
        for z in (-0.75, -0.2):
            b.tube("steel_dark", (sx * 0.34, 0.47, z), (sx * 0.28, 1.28, z), 0.028, sides=5)
    b.box("metal_olive", (0, 1.3, -0.48), (0.68, 0.06, 0.62), 0.012)
    b.box("polymer", (0, 1.37, -0.46), (0.56, 0.09, 0.46), 0.03)
    b.box("polymer", (0, 1.66, -0.72), (0.56, 0.5, 0.08), 0.03, (-8, 0, 0))
    b.tube("steel", (0.42, 0.47, -0.1), (0.4, 1.5, -0.35), 0.018, sides=5)
    # engine and fan cage
    b.box("steel_dark", (0, 0.75, -1.45), (0.7, 0.58, 0.62), 0.05)
    b.tube("steel_dark", (0, 1.0, -1.5), (0, 1.35, -1.8), 0.07, sides=7)
    cy, cz, r = 1.35, -2.0, 0.98
    pts = [(math.cos(i * math.tau / 14) * r, cy + math.sin(i * math.tau / 14) * r) for i in range(14)]
    for dz in (-0.16, 0.16):
        for i in range(14):
            a, c = pts[i], pts[(i + 1) % 14]
            b.tube("metal_olive", (a[0], a[1], cz + dz), (c[0], c[1], cz + dz), 0.025, sides=4)
    for i in range(14):
        b.tube("metal_olive", (pts[i][0], pts[i][1], cz - 0.16), (pts[i][0], pts[i][1], cz + 0.16), 0.016, sides=4)
        b.tube("steel", (0, cy, cz - 0.17), (pts[i][0], pts[i][1], cz - 0.16), 0.007, sides=3)
    # inner guard ring and the exhaust stacks
    for i in range(14):
        a, c = pts[i], pts[(i + 1) % 14]
        b.tube("steel", (a[0] * 0.56, cy + (a[1] - cy) * 0.56, cz - 0.17), (c[0] * 0.56, cy + (c[1] - cy) * 0.56, cz - 0.17), 0.012, sides=4)
    for sx in (-0.26, 0.26):
        b.tube("steel_dark", (sx, 0.9, -1.5), (sx * 1.35, 1.2, -1.45), 0.045, sides=7, ch=0.008)
        b.tube("steel_dark", (sx * 1.35, 1.18, -1.45), (sx * 1.35, 1.6, -1.35), 0.055, sides=7, ch=0.008)
    b.tube("steel", (0, cy, cz - 0.2), (0, cy, cz + 0.24), 0.09, sides=8, ch=0.02)
    for a in (35, 215):
        with b.at((0, cy, cz), (0, 0, a)):
            b.box("wood", (0, 0.47, 0), (0.18, 0.84, 0.035), 0.012, (0, 16, 0))
    for sx in (-1, 1):
        b.tube("steel_dark", (sx * 0.7, 0.46, -1.75), (sx * 0.62, cy - 0.7, cz), 0.035, sides=5)
    # rudders
    for sx in (-0.3, 0.3):
        b.box("metal_olive", (sx, 1.3, -2.34), (0.035, 1.4, 0.2), 0.008)
        b.tube("steel_dark", (sx, 0.6, -2.3), (sx, 0.46, -2.2), 0.025, sides=4)


KINDS = {"skiff": skiff, "outboard_motor": outboard_motor, "crab_trap": crab_trap, "fishing_net_rack": fishing_net_rack,
         "buoy": buoy, "shipping_container": shipping_container, "airboat": airboat}
