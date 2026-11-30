"""Wave 6: loot containers. Every one of them opens."""
import math

from mathutils import Vector

from kinds_home import door, flat, screen
from kinds_medical import bottle, caster, dots
from kinds_street import jitter, ring
from kinds_vehicles import loft


# ---------------------------------------------------------------- shared pieces

def hollow(b, mat, top, low):
    """Inside of an open vessel: walls from the rim `top` down to the floor `low`."""
    c = sum((Vector(p) for p in top), Vector()) / len(top)
    n = len(top)
    for i in range(n):
        j = (i + 1) % n
        mid = (Vector(top[i]) + Vector(top[j])) / 2
        b.quad(mat, [top[i], top[j], low[j], low[i]], c - mid)
    b.quad(mat, low, (0, 1, 0))


def slider(m, name, mat, inner, x, y, z, w, h, d, out, handle, hw):
    """Tool drawer: front face at z, lip handle hw wide along its top."""
    p = m.part(name, (x, y, z)).slide((0, 0, out))
    p.box(mat, (x, y, z - 0.008), (w, h, 0.016), 0.004, skip="-z")
    p.shell(mat, inner, (x, y - h * 0.1, z - 0.016 - d / 2), (w - 0.03, h * 0.7, d), "+y", 0.012)
    p.box(handle, (x, y + h / 2 - 0.018, z + 0.008), (hw, 0.018, 0.018), 0.004, skip="-z")
    return p


def grip(b, mat, x, y, z, w, out, r=0.011):
    """Carry handle on a front face, hanging from two lugs."""
    b.path(mat, [(x - w / 2, y, z), (x - w / 2 + 0.01, y - out, z + out), (x + w / 2 - 0.01, y - out, z + out), (x + w / 2, y, z)], r, 5)


def side_grip(b, mat, s, x, y, w, out, r=0.011):
    b.path(mat, [(s * x, y, -w / 2), (s * (x + out), y, -w / 2 + 0.01), (s * (x + out), y, w / 2 - 0.01), (s * x, y, w / 2)], r, 5)


def case(m, mat, inner, w, h, d, seam, latches, latch, wall=0.02, ch=0.012, y0=0.0, deg=-102):
    """Hard case with a hollow base and lid."""
    b = m.body
    b.shell(mat, inner, (0, (y0 + seam) / 2, 0), (w, seam - y0, d), "+y", wall, ch, seam - y0 - wall)
    lid = m.part("Lid", (0, seam, -d / 2)).swing((1, 0, 0), deg)
    lid.shell(mat, inner, (0, (seam + h) / 2, 0), (w, h - seam, d), "-y", wall, ch, h - seam - wall)
    for x in latches:
        lid.box(latch, (x, seam + 0.004, d / 2 + 0.008), (0.05, 0.06, 0.016), 0.004)
        lid.box("steel_dark", (x, seam + 0.014, d / 2 + 0.018), (0.03, 0.014, 0.008), skip="-z")
    for s in (-1, 1):
        b.box("steel_dark", (s * w * 0.3, seam - 0.004, -d / 2 - 0.004), (0.06, 0.022, 0.012))
    return lid


def corners(b, mat, w, d, y0, y1, t, o, ch=0.005):
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.box(mat, (sx * (w / 2 - t / 2 + o), (y0 + y1) / 2, sz * (d / 2 - t / 2 + o)), (t, y1 - y0, t), ch)


# ---------------------------------------------------------------- crates and cases

def metal_crate(m):
    b = m.body
    g, d = "metal_grey", "steel_dark"
    b.shell(g, d, (0, 0.455, 0), (1.3, 0.71, 0.9), "+y", 0.03, 0.012)
    for k in range(6):
        x = -0.5 + k * 0.2
        for s in (-1, 1):
            b.box(g, (x, 0.42, s * 0.457), (0.07, 0.54, 0.022), 0.008)
    for k in range(3):
        for s in (-1, 1):
            b.box(g, (s * 0.657, 0.42, -0.24 + k * 0.24), (0.022, 0.54, 0.07), 0.008)
    corners(b, d, 1.3, 0.9, 0.09, 0.8, 0.09, 0.024, 0.012)
    for s in (-1, 1):
        b.box(d, (s * 0.4, 0.05, 0), (0.15, 0.1, 0.92), 0.01)
        b.box(d, (0, 0.14, s * 0.456), (1.2, 0.05, 0.03))
        b.box(d, (s * 0.656, 0.14, 0), (0.03, 0.05, 0.8))
        b.box(d, (s * 0.668, 0.585, 0), (0.016, 0.07, 0.3))
        side_grip(b, "steel", s, 0.67, 0.57, 0.26, 0.016, 0.012)
        b.box(d, (s * 0.34, 0.66, 0.464), (0.09, 0.07, 0.02))
    flat(b, "warning_yellow", 0.0, 0.45, 0.4735, 0.28, 0.14)
    b.box(g, (0.0, 0.45, 0.46), (0.32, 0.18, 0.02))
    flat(b, "rust", -0.2, 0.2, 0.4535, 0.12, 0.06)
    lid = m.part("Lid", (0, 0.812, -0.47)).swing((1, 0, 0), -100)
    lid.shell(g, d, (0, 0.846, 0), (1.36, 0.068, 0.95), "-y", 0.04, 0.014, 0.03)
    for x in (-0.4, 0, 0.4):
        lid.box(g, (x, 0.878, 0), (0.22, 0.012, 0.78), 0.004, skip="-y")
    for s in (-1, 1):
        lid.box("steel", (s * 0.34, 0.79, 0.483), (0.11, 0.13, 0.022), 0.006)
        lid.box(d, (s * 0.34, 0.765, 0.493), (0.06, 0.03, 0.012), skip="-z")
        b.box(d, (s * 0.45, 0.8, -0.468), (0.12, 0.06, 0.02))


def ammo_box(m):
    b = m.body
    o, d = "metal_olive", "steel_dark"
    b.shell(o, d, (0, 0.088, 0), (0.345, 0.172, 0.184), "+y", 0.014, 0.008)
    b.box(o, (0, 0.022, 0), (0.352, 0.026, 0.19), 0.004)
    for s in (-1, 1):
        b.box(o, (0, 0.145, s * 0.092), (0.352, 0.012, 0.006))
    flat(b, "paint_white", -0.02, 0.095, 0.0965, 0.18, 0.022)
    flat(b, "paint_white", -0.05, 0.068, 0.0965, 0.12, 0.014)
    for k in range(4):      # rounds in their cartons
        b.box("steel", (-0.11 + k * 0.073, 0.1, 0.0), (0.06, 0.1, 0.13), skip="-y")
    b.box(d, (0.174, 0.1, 0), (0.012, 0.05, 0.06))
    lid = m.part("Lid", (-0.175, 0.176, 0)).swing((0, 0, 1), 105)
    lid.box(o, (0, 0.19, 0), (0.36, 0.034, 0.196), 0.008)
    lid.box(d, (0, 0.17, 0), (0.31, 0.012, 0.15))
    lid.box("steel", (0.173, 0.15, 0), (0.014, 0.085, 0.08), 0.004)
    lid.box(d, (0.177, 0.118, 0), (0.012, 0.03, 0.06))
    for s in (-1, 1):
        lid.box(d, (s * 0.075, 0.213, 0), (0.016, 0.02, 0.03))
    lid.tube("steel", (-0.08, 0.232, 0), (0.08, 0.232, 0), 0.008, sides=6)
    for s in (-1, 1):
        lid.tube("steel", (s * 0.08, 0.212, 0), (s * 0.08, 0.232, 0), 0.007, sides=4, caps="")


def medical_case(m):
    b = m.body
    lid = case(m, "plastic_white", "plastic_grey", 0.56, 0.243, 0.36, 0.14, (-0.168, 0.168), "steel", 0.026, 0.02)
    for x in (-0.08, 0.08):
        b.box("steel_dark", (x, 0.12, 0.186), (0.028, 0.028, 0.016))
    grip(b, "polymer", 0, 0.12, 0.19, 0.16, 0.02, 0.012)
    corners(b, "plastic_grey", 0.56, 0.36, 0.0, 0.135, 0.06, 0.005)
    corners(lid, "plastic_grey", 0.56, 0.36, 0.145, 0.247, 0.06, 0.005)
    flat(b, "medical_red", -0.0, 0.05, 0.1835, 0.07, 0.025)
    for w, h in ((0.2, 0.06), (0.06, 0.2)):
        lid.box("medical_red", (0, 0.243 + (0.001 if w > h else 0.0), 0), (w, 0.01, h), skip="-y")
    lid.box("medical_red", (0, 0.2, 0.181), (0.11, 0.034, 0.006), skip="-z")
    lid.box("medical_red", (0, 0.2, 0.182), (0.034, 0.07, 0.006), skip="-z")
    # Dressings, bottles and an instrument roll
    b.box("plastic_white", (-0.16, 0.08, -0.02), (0.16, 0.12, 0.2), 0.008)
    b.box("medical_red", (-0.16, 0.142, -0.02), (0.1, 0.006, 0.03), skip="-y")
    b.box("polymer", (0.04, 0.06, 0.04), (0.14, 0.08, 0.14), 0.01)
    for k in range(3):
        bottle(b, "plastic_white", "medical_red", -0.02 + k * 0.07, 0.026, -0.1, 0.026, 0.11, 5)
    b.tube("plastic_white", (0.19, 0.07, -0.12), (0.19, 0.07, 0.11), 0.044, sides=7)


def first_aid_cabinet(m):
    m.anchors = "wall"
    b = m.body
    b.shell("metal_white", "metal_white", (0, 0.28, 0.07), (0.46, 0.56, 0.14), "+z", 0.02, 0.008)
    b.box("steel_dark", (0, 0.28, 0.06), (0.42, 0.012, 0.1))
    for k in range(3):
        bottle(b, "plastic_green" if k % 2 else "metal_white", "polymer", -0.13 + k * 0.08, 0.286, 0.06, 0.028, 0.13, 6)
    b.box("paper", (0.12, 0.34, 0.06), (0.12, 0.1, 0.07), skip="-y")
    b.box("metal_white", (-0.1, 0.09, 0.06), (0.16, 0.14, 0.08), skip="-y")
    b.box("plastic_green", (-0.1, 0.09, 0.102), (0.08, 0.02, 0.005), skip="-z")
    b.tube("paper", (0.1, 0.02, 0.06), (0.1, 0.1, 0.06), 0.045, sides=7)
    d = door(m, "Door", "metal_white", (0, 0.28, 0.166), 0.45, 0.55, 0.024, -1, 110, 0.007)
    d.box("plastic_green", (0, 0.32, 0.166), (0.22, 0.22, 0.008), 0.003, skip="-z")
    flat(d, "paint_white", 0, 0.32, 0.1735, 0.16, 0.05)
    for s in (-1, 1):
        flat(d, "paint_white", 0, 0.32 + s * 0.0525, 0.1735, 0.05, 0.055)
    flat(d, "paper", 0, 0.1, 0.1695, 0.22, 0.06)
    d.box("steel", (0.185, 0.28, 0.172), (0.026, 0.09, 0.018), 0.005, skip="-z")
    dots(d, "polymer", 0.185, 0.3, 0.178, 0.009, 0.005, 5)
    for y in (0.1, 0.46):
        b.tube("steel", (-0.222, y - 0.03, 0.148), (-0.222, y + 0.03, 0.148), 0.01, sides=6)


def pharma_case(m):
    b = m.body
    b.shell("plastic_white", "polymer", (0, 0.152, 0), (0.62, 0.3, 0.42), "+y", 0.03, 0.022, 0.24)
    b.box("plastic_blue", (0, 0.05, 0), (0.634, 0.05, 0.434), 0.01)
    b.box("rubber", (0, 0.012, 0), (0.54, 0.024, 0.34), skip="+y")
    for r in range(2):
        for k in range(5):
            bottle(b, "plastic_white", "plastic_blue", -0.2 + k * 0.1, 0.06, -0.08 + r * 0.15, 0.036, 0.2, 6)
    b.box("polymer", (0, 0.16, 0.21), (0.18, 0.1, 0.02), 0.006)
    flat(b, "screen", 0, 0.17, 0.2235, 0.12, 0.05)
    dots(b, "light_green", 0.06, 0.13, 0.219, 0.007, 0.006, 5)
    for s in (-1, 1):
        side_grip(b, "polymer", s, 0.308, 0.2, 0.2, 0.02, 0.013)
    lid = m.part("Lid", (0, 0.306, -0.22)).swing((1, 0, 0), -100)
    lid.box("rubber", (0, 0.309, 0), (0.6, 0.014, 0.4), skip="+y")
    lid.box("plastic_blue", (0, 0.356, 0), (0.65, 0.086, 0.45), 0.024)
    lid.box("plastic_white", (0, 0.402, 0), (0.48, 0.014, 0.3), 0.005, skip="-y")
    for s in (-1, 1):
        lid.box("steel", (s * 0.2, 0.31, 0.226), (0.07, 0.11, 0.016), 0.005)
        lid.box("steel_dark", (s * 0.2, 0.34, 0.235), (0.05, 0.018, 0.008), skip="-z")
        b.box("steel_dark", (s * 0.2, 0.29, -0.216), (0.08, 0.04, 0.012))


def electronics_case(m):
    b = m.body
    lid = case(m, "polymer", "plastic_grey", 0.52, 0.22, 0.38, 0.128, (-0.156, 0.156), "metal_yellow", 0.026, 0.014)
    for x in (-0.07, 0.07):
        b.box("steel_dark", (x, 0.108, 0.196), (0.028, 0.026, 0.016))
    grip(b, "polymer", 0, 0.106, 0.2, 0.16, 0.018, 0.012)
    corners(b, "steel_dark", 0.52, 0.38, -0.002, 0.122, 0.05, 0.005)
    corners(lid, "steel_dark", 0.52, 0.38, 0.134, 0.223, 0.05, 0.005)
    for k in range(5):
        lid.box("plastic_grey", (-0.16 + k * 0.08, 0.2215, 0), (0.03, 0.009, 0.28), 0.003, skip="-y")
    lid.box("paper", (0.16, 0.221, 0.0), (0.1, 0.016, 0.12), skip="-y")
    for k in range(2):
        b.box("plastic_grey", (0, 0.03 + k * 0.022, 0.19), (0.2, 0.01, 0.01), skip="-z")
    dots(b, "metal_yellow", -0.195, 0.06, 0.188, 0.02, 0.008)
    # Foam with cut-outs: a meter, boards and a cable coil
    b.box("polymer", (0, 0.06, 0), (0.46, 0.07, 0.32), skip="-y")
    b.box("metal_yellow", (-0.12, 0.105, -0.02), (0.13, 0.05, 0.2), 0.01)
    b.box("plastic_grey", (-0.12, 0.131, -0.07), (0.09, 0.006, 0.06), skip="-y")
    dots_up(b, "steel_dark", -0.12, 0.13, 0.03, 0.03, 0.01)
    for k in range(3):
        b.box("steel_dark", (0.04 + k * 0.04, 0.105, -0.07), (0.02, 0.04, 0.13), skip="-y")
    b.tube("plastic_grey", (0.12, 0.094, 0.08), (0.12, 0.12, 0.08), 0.065, sides=8)
    b.tube("polymer", (0.12, 0.118, 0.08), (0.12, 0.124, 0.08), 0.03, sides=6, caps="b")


def dots_up(b, mat, x, y, z, r, t=0.01, sides=7):
    b.tube(mat, (x, y, z), (x, y + t, z), r, sides=sides, caps="b")


def weapon_case(m):
    b = m.body
    lid = case(m, "metal_black", "polymer", 1.26, 0.15, 0.4, 0.087, (-0.378, -0.126, 0.126, 0.378), "steel", 0.022, 0.012)
    for x in (-0.07, 0.07):
        b.box("steel_dark", (x, 0.06, 0.206), (0.026, 0.026, 0.016))
    grip(b, "polymer", 0, 0.06, 0.211, 0.17, 0.018, 0.012)
    corners(b, "steel_dark", 1.26, 0.4, -0.002, 0.08, 0.07, 0.006)
    corners(lid, "steel_dark", 1.26, 0.4, 0.094, 0.153, 0.07, 0.006)
    for k in range(7):
        lid.box("plastic_grey", (-0.48 + k * 0.16, 0.151, 0), (0.04, 0.01, 0.3), 0.003, skip="-y")
    dots(b, "steel", -0.54, 0.045, 0.198, 0.018, 0.008)
    side_grip(b, "polymer", 1, 0.625, 0.045, 0.14, 0.012, 0.011)
    # Foam with the cut-outs of a rifle that is no longer in it, and two magazines that are
    b.box("plastic_grey", (0, 0.045, 0), (1.2, 0.05, 0.34), skip="-y")
    for x, z, w, d in ((-0.12, -0.02, 0.5, 0.07), (0.3, -0.02, 0.4, 0.03), (-0.45, -0.01, 0.18, 0.11), (-0.16, 0.07, 0.07, 0.12)):
        b.box("polymer", (x, 0.071, z), (w, 0.005, d), skip="-y")
    for k in range(2):
        b.box("steel_dark", (0.18 + k * 0.13, 0.078, 0.1), (0.09, 0.022, 0.06), 0.005)


def research_case(m):
    b = m.body
    lid = case(m, "plastic_white", "polymer", 0.58, 0.28, 0.42, 0.162, (-0.174, 0.174), "steel_dark", 0.028, 0.014)
    for x in (-0.07, 0.07):
        b.box("steel_dark", (x, 0.135, 0.216), (0.028, 0.028, 0.016))
    grip(b, "polymer", 0, 0.135, 0.221, 0.17, 0.022, 0.012)
    b.box("plastic_green", (0, 0.06, 0), (0.592, 0.05, 0.432), 0.006)
    lid.box("plastic_green", (0, 0.281, 0), (0.46, 0.012, 0.3), 0.004, skip="-y")
    corners(b, "steel", 0.58, 0.42, -0.005, 0.156, 0.06, 0.008)
    corners(lid, "steel", 0.58, 0.42, 0.168, 0.286, 0.06, 0.008)
    lid.box("polymer", (0.1, 0.29, 0.02), (0.18, 0.012, 0.22), 0.004, skip="-y")
    with lid.at((0.1, 0.2995, -0.05), (-90, 0, 0)):
        flat(lid, "screen", 0, 0, 0, 0.12, 0.045)
    for r in range(3):
        for c in range(3):
            lid.box("plastic_grey", (0.062 + c * 0.038, 0.2975, 0.005 + r * 0.04), (0.028, 0.008, 0.03), skip="-y")
    dots_up(lid, "light_red", 0.172, 0.295, -0.05, 0.009, 0.006, 5)
    lid.box("steel", (-0.13, 0.286, 0), (0.16, 0.01, 0.11), skip="-y")
    for z, w in ((-0.02, 0.12), (0.018, 0.09)):
        lid.box("paint_white", (-0.13, 0.291, z), (w, 0.007, 0.014), skip="-y")
    with b.at((-0.17, 0.122, 0.2135), (0, 0, 45)):
        flat(b, "warning_yellow", 0, 0, 0, 0.048, 0.048)
    # Sample vials in foam
    b.box("plastic_green", (0, 0.07, 0), (0.5, 0.08, 0.34), skip="-y")
    for r in range(2):
        for c in range(4):
            x, z = -0.18 + c * 0.09, -0.08 + r * 0.14
            b.tube("plastic_white", (x, 0.108, z), (x, 0.145, z), 0.028, sides=6, caps="")
            b.tube("steel", (x, 0.145, z), (x, 0.158, z), 0.03, sides=6, caps="b")
    b.box("steel_dark", (0.19, 0.12, 0.0), (0.07, 0.03, 0.24), 0.008)


def high_security_container(m):
    b = m.body
    g, d = "metal_grey", "steel_dark"
    b.shell(g, d, (0, 0.67, -0.02), (1.5, 1.06, 1.06), "+z", (0.16, 0.14), 0.02, 0.9)
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.box(d, (sx * 0.73, 0.67, sz * 0.53), (0.12, 0.98, 0.12), 0.02)
    for y in (0.14, 1.2):
        for s in (-1, 1):
            b.box(d, (0, y, s * 0.53), (1.35, 0.11, 0.12), 0.02)
            b.box(d, (s * 0.73, y, 0), (0.12, 0.11, 0.96), 0.02)
            for z in (-1, 1):
                b.box(d, (s * 0.73, y, z * 0.53), (0.135, 0.13, 0.135), 0.03)
    for s in (-1, 1):
        b.box(d, (s * 0.48, 0.07, 0), (0.2, 0.14, 1.14), 0.014)
        for k in range(2):
            b.box(g, (s * 0.755, 0.67, -0.2 + k * 0.4), (0.03, 0.7, 0.2), 0.01)
        for t in (-1, 1):       # lifting eyes
            x, z = s * 0.56, t * 0.4
            b.box(d, (x, 1.215, z), (0.12, 0.05, 0.08), 0.008)
            b.box("steel", (x - 0.045, 1.275, z), (0.022, 0.09, 0.03))
            b.box("steel", (x + 0.045, 1.275, z), (0.022, 0.09, 0.03))
            b.box("steel", (x, 1.33, z), (0.112, 0.028, 0.03), 0.008)
    b.box(g, (0, 1.2, 0), (0.9, 0.03, 0.7), 0.01)
    flat(b, "rust", 0.34, 0.185, 0.5925, 0.42, 0.03)
    # Two locked racks inside
    for y in (0.42, 0.78):
        b.box("steel", (0, y, -0.06), (1.18, 0.025, 0.8))
    b.box("plastic_grey", (-0.25, 0.52, 0.0), (0.44, 0.17, 0.4), 0.02)
    b.box("polymer", (0.28, 0.53, 0.02), (0.34, 0.19, 0.36), 0.02)
    b.box(g, (0.1, 0.89, 0.0), (0.6, 0.19, 0.34), 0.02)
    b.box("warning_yellow", (0.1, 0.89, 0.171), (0.2, 0.06, 0.006), skip="-z")
    # Armoured door
    for y in (0.4, 0.94):
        b.tube(d, (-0.63, y - 0.11, 0.625), (-0.63, y + 0.11, 0.625), 0.035, sides=7)
        b.box("steel", (-0.66, y, 0.6), (0.09, 0.17, 0.05), 0.01)
    p = m.part("Door", (-0.62, 0.67, 0.625)).swing((0, 1, 0), -105)
    p.box(g, (0, 0.67, 0.57), (1.18, 0.78, 0.08), 0.02)
    p.box(d, (0, 0.67, 0.613), (1.06, 0.66, 0.012), 0.004, skip="-z")
    for s in (-1, 1):
        p.box("steel", (s * 0.38, 0.67, 0.632), (0.3, 0.06, 0.04), 0.01)
        for t in (-1, 1):
            p.box("steel", (s * 0.1, 0.67 + t * 0.22, 0.632), (0.055, 0.2, 0.04), 0.01)
        for y in (0.4, 0.94):
            if s < 0:
                p.box("steel", (-0.56, y, 0.625), (0.1, 0.12, 0.04), 0.008)
    p.tube("steel", (0, 0.67, 0.61), (0, 0.67, 0.68), 0.12, 0.1, 10)
    n = 10
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        p.tube("steel", (math.cos(a0) * 0.19, 0.67 + math.sin(a0) * 0.19, 0.735), (math.cos(a1) * 0.19, 0.67 + math.sin(a1) * 0.19, 0.735), 0.022, sides=5, caps="")
    for i in range(3):
        a = math.tau * (i + 0.25) / 3
        p.tube("steel", (0, 0.67, 0.72), (math.cos(a) * 0.18, 0.67 + math.sin(a) * 0.18, 0.735), 0.018, 0.015, 5, caps="")
    p.tube(d, (0, 0.67, 0.67), (0, 0.67, 0.76), 0.045, 0.035, 7)
    p.box("polymer", (0.42, 0.92, 0.625), (0.16, 0.16, 0.03), 0.008)
    flat(p, "screen", 0.42, 0.96, 0.6435, 0.12, 0.045)
    for r in range(2):
        for c in range(3):
            p.box("plastic_grey", (0.38 + c * 0.04, 0.91 - r * 0.035, 0.64), (0.028, 0.024, 0.01), skip="-z")
    flat(p, "warning_yellow", -0.36, 0.93, 0.6225, 0.26, 0.09)
    flat(p, "warning_stripe", -0.36, 0.93, 0.626, 0.26, 0.028)


# ---------------------------------------------------------------- tools

def tool_box(m):
    b = m.body
    r, d = "metal_red", "steel_dark"
    b.shell(r, d, (0, 0.085, 0), (0.5, 0.17, 0.22), "+y", 0.014, 0.008)
    b.box(d, (0, 0.012, 0), (0.505, 0.024, 0.225))
    b.box("steel", (0, 0.1, 0.0), (0.44, 0.016, 0.16))
    b.box(d, (-0.12, 0.12, -0.02), (0.18, 0.03, 0.04), 0.006)
    b.box("polymer", (0.1, 0.12, 0.03), (0.12, 0.036, 0.036), 0.006)
    b.tube("steel", (0.0, 0.125, -0.05), (0.2, 0.125, -0.03), 0.012, sides=5)
    lid = m.part("Lid", (0, 0.172, -0.11)).swing((1, 0, 0), -105)
    lid.extrude(r, [(-0.114, 0.172), (0.114, 0.172), (0.114, 0.207), (0.04, 0.25), (-0.04, 0.25), (-0.114, 0.207)], 0.506, "x", 0.008)
    lid.box(d, (0, 0.178, 0), (0.512, 0.014, 0.234))
    for s in (-1, 1):
        lid.box(d, (s * 0.1, 0.262, 0), (0.022, 0.036, 0.024))
        lid.box("steel", (s * 0.17, 0.162, 0.114), (0.05, 0.075, 0.014), 0.004)
        lid.box(d, (s * 0.17, 0.175, 0.122), (0.028, 0.02, 0.01), skip="-z")
        b.box(d, (s * 0.15, 0.165, -0.113), (0.08, 0.03, 0.012))
    lid.tube("polymer", (-0.115, 0.284, 0), (0.115, 0.284, 0), 0.016, sides=6)
    flat(b, "rust", 0.17, 0.05, 0.1135, 0.09, 0.03)
    b.box("steel", (-0.02, 0.1, 0.109), (0.12, 0.03, 0.008), skip="-z")


def tool_chest(m):
    b = m.body
    c, d = "metal_blue", "steel_dark"
    b.shell(c, d, (0, 0.51, -0.005), (1.04, 0.76, 0.49), "+z", 0.02, 0.012)
    b.box(c, (0.168, 0.515, 0.23), (0.024, 0.74, 0.02))
    heights = (0.21, 0.15, 0.12, 0.09, 0.09, 0.07)
    outs = (0.06, 0.1, 0.3, 0.0, 0.2, 0.12)
    y = 0.148
    for i, h in enumerate(heights):
        slider(m, "Drawer%d" % i, c, d, -0.165, y + h / 2, 0.256, 0.655, h - 0.008, 0.4, outs[i], "steel", 0.56)
        y += h
    for i in range(2):
        slider(m, "Side%d" % i, c, d, 0.34, 0.148 + i * 0.365 + 0.183, 0.256, 0.32, 0.357, 0.4, (0.04, 0.16)[i], "steel", 0.24)
    b.box(d, (0, 0.9, 0), (1.07, 0.03, 0.53), 0.008)
    b.box(d, (0, 0.14, -0.005), (0.98, 0.03, 0.46))
    # Top chest
    b.shell(c, d, (0, 1.034, -0.02), (1.0, 0.24, 0.44), "+y", 0.016, 0.01, 0.14)
    for k in range(3):
        b.box(c, (-0.315 + k * 0.315, 0.995, 0.204), (0.3, 0.13, 0.016), 0.005, skip="-z")
        b.box("steel", (-0.315 + k * 0.315, 1.04, 0.214), (0.2, 0.016, 0.014), skip="-z")
    b.box("steel", (-0.2, 1.06, -0.06), (0.4, 0.05, 0.12), 0.01)
    b.box(d, (0.22, 1.055, 0.04), (0.3, 0.04, 0.1), 0.008)
    b.tube("steel", (0.05, 1.06, -0.15), (0.4, 1.06, -0.12), 0.018, sides=6)
    lid = m.part("Lid", (0, 1.156, -0.24)).swing((1, 0, 0), -85)
    lid.shell(c, d, (0, 1.2, -0.02), (1.02, 0.088, 0.46), "-y", 0.022, 0.016, 0.06)
    lid.box("rubber", (0, 1.246, -0.02), (0.88, 0.01, 0.34), 0.003, skip="-y")
    lid.box("steel", (0, 1.17, 0.213), (0.1, 0.06, 0.014), 0.004)
    for z in (-0.16, 0.16):
        b.tube("steel", (-0.51, 0.82, z), (-0.58, 0.82, z), 0.013, sides=5)
    b.tube("steel", (-0.574, 0.82, -0.17), (-0.574, 0.82, 0.17), 0.016, sides=6)
    for x in (-0.44, 0.44):
        for z in (-0.18, 0.18):
            caster(b, x, z, 0.14, 0.055)
    flat(b, "rust", 0.5, 0.2, 0.2435, 0.02, 0.1)


def tool_trolley(m):
    b = m.body
    r, d = "metal_red", "steel_dark"
    b.shell(r, d, (0, 0.53, -0.005), (0.72, 0.69, 0.45), "+z", (0.022, 0.03), 0.01)
    b.box(d, (0, 0.885, 0), (0.76, 0.04, 0.5), 0.012)
    b.box("rubber", (0, 0.908, 0), (0.68, 0.01, 0.42), skip="-y")
    y = 0.215
    for i, h in enumerate((0.17, 0.15, 0.12, 0.09, 0.09)):
        slider(m, "Drawer%d" % i, r, d, 0, y + h / 2, 0.238, 0.665, h - 0.01, 0.38, (0.05, 0.22, 0.1, 0.0, 0.16)[i], "steel", 0.56)
        y += h
    for z in (-0.17, 0.17):
        b.tube("steel", (-0.35, 0.76, z), (-0.45, 0.76, z), 0.013, sides=5)
    b.tube("steel", (-0.444, 0.76, -0.19), (-0.444, 0.76, 0.19), 0.016, sides=6)
    for x in (-0.3, 0.3):
        for z in (-0.17, 0.17):
            caster(b, x, z, 0.19, 0.065)
    flat(b, "rust", -0.2, 0.2, 0.2235, 0.2, 0.026)
    with b.at((0.14, 0.922, 0.05), (0, 24, 0)):       # spanner
        b.box("steel", (0, 0, 0), (0.2, 0.018, 0.03), 0.004)
        for s in (-1, 1):
            b.box("steel", (s * 0.11, 0, 0.0), (0.05, 0.02, 0.06), 0.005)


# ---------------------------------------------------------------- bags

def duffel_bag(m):
    b = m.body
    o, t = "fabric_olive", "fabric_tan"

    def oval(x, k, y=0.0):
        return [(x, 0.168 + math.sin(a) * 0.178 * k + y, math.cos(a) * 0.21 * k) for a in ((i + 0.5) * math.tau / 8 for i in range(8))]
    for s in (-1, 1):
        loft(b, o, [oval(s * 0.31, 1.0), oval(s * 0.42, 0.96), oval(s * 0.49, 0.78), oval(s * 0.52, 0.45)], caps="ab")
        loft(b, "leather", [oval(s * 0.415, 0.99), oval(s * 0.44, 0.97)], caps="")
    # Middle with an open top, closed by the zip flap
    p, q = oval(-0.31, 1.0), oval(0.31, 1.0)
    for i in range(8):
        j = (i + 1) % 8
        if i == 1:
            continue
        mid = (Vector(p[i]) + Vector(p[j])) / 2 - Vector((-0.31, 0.168, 0))
        b.quad(o, [p[i], p[j], q[j], q[i]], mid)
    rim = [p[1], p[2], q[2], q[1]]
    hollow(b, "polymer", rim, [(x * 0.98, 0.1, z * 1.6) for x, _, z in rim])
    for s in (-1, 1):       # webbing round the bag, below the opening
        pts = oval(0, 1.02)
        for i in (2, 3, 7, 0):
            j = (i + 1) % 8
            x0 = s * 0.2
            pa, pb = pts[i], pts[j]
            b.quad(t, [(x0 - 0.028, pa[1], pa[2]), (x0 + 0.028, pa[1], pa[2]), (x0 + 0.028, pb[1], pb[2]), (x0 - 0.028, pb[1], pb[2])],
                   (0, (pa[1] + pb[1]) / 2 - 0.168, (pa[2] + pb[2]) / 2))
    b.box(t, (0, 0.16, 0.0), (0.5, 0.13, 0.14), 0.02)       # folded clothes inside
    b.box(o, (-0.06, 0.24, 0.01), (0.24, 0.05, 0.12), 0.015)
    top = 0.168 + 0.178 * math.sin(math.radians(67.5))
    f = m.part("Flap", (0, top, -0.082)).swing((1, 0, 0), -125)
    f.box(o, (0, top + 0.002, 0), (0.62, 0.016, 0.166), 0.005)
    f.box("polymer", (0, top + 0.012, 0), (0.6, 0.008, 0.026), skip="-y")
    f.box("steel", (0.22, top + 0.018, 0), (0.028, 0.014, 0.022), 0.003)
    f.box("steel", (0.235, top + 0.014, 0.022), (0.014, 0.01, 0.034))
    for s in (-1, 1):
        g = f if s < 0 else b
        g.path(t, [(-0.2, 0.31, s * 0.1), (-0.09, 0.37, s * 0.06), (0.09, 0.37, s * 0.06), (0.2, 0.31, s * 0.1)], 0.012, 4)
        g.box("leather", (0, 0.368, s * 0.06), (0.14, 0.026, 0.034), 0.006)
    b.box(o, (0.0, 0.15, 0.2), (0.3, 0.17, 0.03), 0.01)
    b.box("polymer", (0, 0.215, 0.216), (0.24, 0.012, 0.008), skip="-z")
    b.path(t, [(0.42, 0.24, 0.15), (0.28, 0.018, 0.36), (-0.3, 0.018, 0.375), (-0.42, 0.24, 0.15)], 0.014, 4)
    b.box("leather", (0, 0.02, 0.368), (0.16, 0.024, 0.04), 0.006)


def backpack(m):
    b = m.body
    g, o = "fabric_green", "fabric_olive"
    b.shell(g, "polymer", (0, 0.27, -0.015), (0.36, 0.44, 0.2), "+y", 0.055, 0.045, 0.2)
    b.box("fabric_grey", (0, 0.4, -0.015), (0.22, 0.12, 0.08), 0.03)
    b.box(o, (0, 0.16, 0.1), (0.28, 0.2, 0.07), 0.026)
    b.box("polymer", (0, 0.232, 0.134), (0.2, 0.012, 0.01))
    b.box("steel", (0.08, 0.226, 0.137), (0.018, 0.03, 0.008))
    for s in (-1, 1):
        b.box(o, (s * 0.195, 0.16, -0.01), (0.05, 0.22, 0.14), 0.02)
        b.box("leather", (s * 0.186, 0.31, -0.01), (0.02, 0.026, 0.16))
        # Shoulder straps
        b.path("polymer", [(s * 0.1, 0.46, -0.11), (s * 0.115, 0.4, -0.155), (s * 0.13, 0.25, -0.17), (s * 0.135, 0.08, -0.11)], 0.018, 4)
    b.box("fabric_grey", (0, 0.28, -0.12), (0.28, 0.36, 0.04), 0.014)
    # Rolled mat underneath
    b.tube("fabric_tan", (-0.17, 0.035, 0), (0.17, 0.035, 0), 0.053, sides=8)
    for s in (-1, 1):
        b.tube("leather", (s * 0.1 - 0.012, 0.035, 0), (s * 0.1 + 0.012, 0.035, 0), 0.057, sides=8)
    b.box("leather", (0, 0.47, -0.112), (0.26, 0.07, 0.024), 0.008)
    f = m.part("Flap", (0, 0.478, -0.1)).swing((1, 0, 0), -105)
    f.box(o, (0, 0.518, -0.003), (0.37, 0.085, 0.23), 0.034)
    f.box(o, (0, 0.43, 0.105), (0.3, 0.16, 0.026), 0.01, rot=(-4, 0, 0))
    for s in (-1, 1):
        f.box("leather", (s * 0.09, 0.4, 0.118), (0.03, 0.24, 0.01), rot=(-3, 0, 0), skip="-z")
        f.box("steel", (s * 0.09, 0.35, 0.124), (0.044, 0.034, 0.012), 0.003)
    f.path("leather", [(-0.05, 0.545, -0.07), (-0.03, 0.583, -0.07), (0.03, 0.583, -0.07), (0.05, 0.545, -0.07)], 0.009, 4)


def suitcase(m):
    b = m.body
    c = "plastic_blue"
    p = m.part("Front", (-0.225, 0.37, 0.004)).swing((0, 1, 0), -100)
    for part, s in ((b, -1), (p, 1)):
        part.shell(c, "polymer", (0, 0.37, s * 0.067), (0.46, 0.62, 0.126), "-z" if s > 0 else "+z", 0.04, 0.032, 0.1)
        for k in range(5):
            part.box(c, (-0.15 + k * 0.075, 0.37, s * 0.131), (0.036, 0.5, 0.016), 0.005, skip="-z" if s > 0 else "+z")
        for x in (-0.18, 0.18):
            part.box("polymer", (x, 0.05, s * 0.095), (0.05, 0.034, 0.05), 0.008)
            part.tube("rubber", (x - 0.016, 0.028, s * 0.1), (x + 0.016, 0.028, s * 0.1), 0.028, sides=7)
        part.box("steel_dark", (0, 0.685, s * 0.016), (0.3, 0.012, 0.014))
    for s in (-1, 1):       # seam frame between the halves
        b.box("steel_dark", (0, 0.37 + s * 0.288, 0), (0.4, 0.026, 0.06))
        b.box("steel_dark", (s * 0.208, 0.37, 0), (0.026, 0.56, 0.06))
    for y in (0.2, 0.54):
        b.box("steel_dark", (-0.23, y, 0), (0.014, 0.08, 0.04))
        p.box("steel", (0.23, y, 0), (0.016, 0.06, 0.04), 0.004)
    # Packed clothes held by a strap
    b.box("paper", (0, 0.27, -0.03), (0.34, 0.34, 0.1), 0.03)
    b.box(c, (0.02, 0.55, -0.04), (0.32, 0.16, 0.09), 0.03)
    b.box("rubber", (0, 0.4, -0.012), (0.37, 0.03, 0.12))
    for s in (-1, 1):
        b.tube("steel", (s * 0.08, 0.67, -0.1), (s * 0.08, 0.95, -0.1), 0.012, sides=5, caps="")
        b.box("steel_dark", (s * 0.08, 0.685, -0.1), (0.04, 0.02, 0.034))
    b.box("polymer", (0, 0.95, -0.1), (0.21, 0.04, 0.042), 0.01)
    b.box("polymer", (0, 0.695, -0.04), (0.16, 0.03, 0.026), 0.008)
    with p.at((0.112, 0.45, 0.142), (0, 0, -7)):
        p.box("paper", (0, 0, 0), (0.09, 0.06, 0.01), skip="-z")


# ---------------------------------------------------------------- home and shop

def wall_safe(m):
    m.anchors = "wall"
    b = m.body
    g, d = "metal_grey", "steel_dark"
    b.shell(g, d, (0, 0.25, 0.085), (0.46, 0.5, 0.17), "+z", 0.035, 0.008, 0.145)
    for s in (-1, 1):
        b.box(d, (0, 0.25 + s * 0.258, 0.15), (0.52, 0.044, 0.024), 0.006)
        b.box(d, (s * 0.24, 0.25, 0.15), (0.04, 0.48, 0.024), 0.006)
    b.box("steel", (0, 0.25, 0.085), (0.4, 0.014, 0.12))
    b.box("paint_white", (-0.07, 0.07, 0.085), (0.18, 0.05, 0.1), skip="-y")
    b.box("polymer", (0.1, 0.075, 0.08), (0.12, 0.07, 0.09), 0.008)
    b.box("paint_white", (0.06, 0.275, 0.08), (0.2, 0.034, 0.1), skip="-y")
    p = door(m, "Door", g, (0, 0.25, 0.206), 0.42, 0.46, 0.04, -1, 105, 0.012)
    p.box(d, (0, 0.25, 0.205), (0.35, 0.39, 0.008), 0.003, skip="-z")
    for y in (0.1, 0.4):
        b.tube("steel", (-0.222, y - 0.05, 0.185), (-0.222, y + 0.05, 0.185), 0.02, sides=6)
    p.tube("steel", (0, 0.3, 0.2), (0, 0.3, 0.222), 0.085, 0.08, 10)
    p.tube("polymer", (0, 0.3, 0.218), (0, 0.3, 0.236), 0.058, 0.05, 8)
    for k in range(8):
        a = math.tau * k / 8
        with p.at((math.cos(a) * 0.069, 0.3 + math.sin(a) * 0.069, 0.2255), (0, 0, math.degrees(a) + 90)):
            flat(p, "paint_white", 0, 0, 0, 0.007, 0.016)
    p.box("chrome", (0, 0.3, 0.238), (0.018, 0.07, 0.018), 0.004)
    p.tube("steel", (0, 0.135, 0.2), (0, 0.135, 0.236), 0.03, sides=7)
    p.box("chrome", (0.05, 0.135, 0.24), (0.13, 0.026, 0.016), 0.005)
    for x in (-0.15, 0.15):
        for y in (0.09, 0.41):
            dots(p, "steel", x, y, 0.207, 0.012, 0.008, 5)


def cash_register(m):
    b = m.body
    g, p_ = "plastic_grey", "polymer"
    b.shell(p_, "steel_dark", (0, 0.053, -0.004), (0.42, 0.104, 0.43), "+z", 0.014, 0.008, 0.4)
    b.extrude(g, [(0.2, 0.105), (0.2, 0.15), (-0.02, 0.26), (-0.2, 0.275), (-0.2, 0.105)], 0.4, "x", 0.012)
    # Keypad on the slope
    with b.at((0, 0.208, 0.096), (26.6, 0, 0)):
        b.box(p_, (0, 0, 0), (0.36, 0.012, 0.22), skip="-y")
        for r in range(4):
            for c in range(6):
                mat = "plastic_white" if c < 4 else ("plastic_red" if r == 0 else "plastic_yellow")
                b.box(mat, (-0.145 + c * 0.058, 0.013, -0.075 + r * 0.05), (0.046, 0.016, 0.038), skip="-y")
    b.box(p_, (-0.08, 0.29, -0.09), (0.06, 0.05, 0.05))
    with b.at((-0.08, 0.35, -0.08), (-8, 0, 0)):
        b.box(p_, (0, 0, -0.004), (0.24, 0.14, 0.05), 0.012, skip="+z")
        screen(b, p_, "screen", 0, 0.0, 0.021, 0.216, 0.116, 0.022, 0.006)
    b.box(g, (0.13, 0.3, -0.12), (0.13, 0.09, 0.14), 0.012)
    b.box(p_, (0.13, 0.345, -0.08), (0.09, 0.008, 0.02), skip="-y")
    with b.at((0.13, 0.345, -0.08), (-14, 0, 0)):
        b.box("paper", (0, 0.042, 0), (0.07, 0.09, 0.006), skip="-y")
    d = m.part("Drawer", (0, 0.055, 0.218)).slide((0, 0, 0.2))
    d.box("steel_dark", (0, 0.054, 0.216), (0.386, 0.08, 0.016), 0.005)
    d.shell("steel_dark", p_, (0, 0.05, 0.02), (0.37, 0.06, 0.37), "+y", 0.012)
    d.box("steel", (0, 0.06, 0.226), (0.09, 0.022, 0.012), 0.003, skip="-z")
    for k in range(4):
        d.box(p_, (-0.11 + k * 0.073, 0.06, 0.1), (0.008, 0.04, 0.16), skip="-y")
    for k in (0, 2):
        d.box("paper", (-0.146 + k * 0.073, 0.05, 0.11), (0.055, 0.03, 0.14), skip="-y")


def cash_drawer(m):
    b = m.body
    k_, d = "metal_black", "steel_dark"
    b.shell(k_, d, (0, 0.052, -0.06), (0.42, 0.104, 0.32), "+z", 0.014, 0.008, 0.29)
    p = m.part("Drawer", (0, 0.05, 0.32)).slide((0, 0, 0.12))
    p.box(k_, (0, 0.052, 0.326), (0.41, 0.096, 0.018), 0.006)
    p.shell(d, "polymer", (0, 0.05, 0.16), (0.385, 0.07, 0.32), "+y", 0.014, 0, 0.05)
    p.box("steel", (0, 0.055, 0.338), (0.12, 0.02, 0.012), 0.004, skip="-z")
    for i in range(5):
        p.box(k_, (-0.15 + i * 0.075, 0.062, 0.21), (0.008, 0.05, 0.2), skip="-y")
    p.box(k_, (0, 0.062, 0.105), (0.357, 0.05, 0.01), skip="-y")
    for i, h in ((0, 0.03), (1, 0.018), (3, 0.024)):
        p.box("paper", (-0.1125 + i * 0.075, 0.037 + h / 2, 0.215), (0.056, h, 0.16), rot=(0, (i % 2) * 4, 0), skip="-y")
    for i in range(4):
        x = -0.135 + i * 0.09
        p.tube("brass" if i % 2 == 0 else "steel", (x, 0.036, 0.05), (x, 0.062, 0.05), 0.03, 0.02, 7, caps="b")
        if i:
            p.box(k_, (x - 0.045, 0.062, 0.055), (0.008, 0.05, 0.09), skip="-y")


def computer_tower(m):
    b = m.body
    t = "polymer_tan"
    b.shell(t, "steel_dark", (-0.004, 0.232, 0), (0.182, 0.44, 0.44), "+x", 0.02, 0.008, 0.165)
    for x in (-0.07, 0.07):
        for z in (-0.17, 0.17):
            b.box("rubber", (x, 0.008, z), (0.034, 0.016, 0.034), skip="+y")
    b.box("plastic_grey", (0, 0.232, 0.224), (0.184, 0.434, 0.014), 0.005, skip="-z")
    for k in range(2):
        b.box(t, (0, 0.39 - k * 0.058, 0.232), (0.15, 0.05, 0.01), 0.003, skip="-z")
    b.box("polymer", (0, 0.39, 0.2365), (0.11, 0.01, 0.006), skip="-z")
    b.box(t, (0, 0.272, 0.232), (0.11, 0.036, 0.01), 0.003, skip="-z")
    b.box("polymer", (0, 0.272, 0.2365), (0.06, 0.01, 0.006), skip="-z")
    dots(b, "plastic_white", -0.035, 0.21, 0.229, 0.018, 0.012, 7)
    dots(b, "plastic_white", 0.03, 0.21, 0.229, 0.01, 0.009, 5)
    dots(b, "light_green", 0.065, 0.226, 0.229, 0.006, 0.008, 5)
    dots(b, "light_amber", 0.065, 0.2, 0.229, 0.006, 0.008, 5)
    for k in range(5):
        b.box("steel_dark", (0, 0.052 + k * 0.024, 0.232), (0.14, 0.011, 0.006), skip="-z")
    b.quad("stain", [(-0.06, 0.4555, 0.02), (0.05, 0.4555, 0.02), (0.05, 0.4555, 0.18), (-0.06, 0.4555, 0.18)], (0, 1, 0))
    # Board, drive cage and power supply inside
    b.box("plastic_grey", (-0.066, 0.2, -0.04), (0.02, 0.26, 0.28), skip="-x")
    b.box("plastic_white", (-0.03, 0.22, -0.02), (0.06, 0.07, 0.07), 0.006)
    b.box("polymer", (-0.02, 0.13, -0.06), (0.1, 0.02, 0.2))
    b.box("polymer", (-0.02, 0.17, -0.06), (0.08, 0.014, 0.16))
    b.box("plastic_grey", (-0.01, 0.37, -0.13), (0.14, 0.1, 0.16), 0.006)
    b.box("plastic_grey", (-0.01, 0.34, 0.14), (0.13, 0.16, 0.1))
    b.box("polymer", (0.0, 0.27, 0.03), (0.02, 0.02, 0.16))
    p = m.part("Panel", (0.088, 0.232, -0.215)).swing((0, 1, 0), 70)
    p.box(t, (0.091, 0.232, 0), (0.011, 0.43, 0.43), 0.003)
    for k in range(4):
        p.box("steel_dark", (0.0965, 0.17 + k * 0.036, -0.05), (0.006, 0.012, 0.16), skip="-x")


def food_box(m):
    b = m.body
    c = "cardboard"
    b.shell(c, c, (0, 0.17, 0), (0.54, 0.34, 0.38), "+y", 0.012, 0.0)
    for s in (-1, 1):
        p = m.part("Flap" + ("A" if s < 0 else "B"), (0, 0.34, s * 0.187)).swing((1, 0, 0), s * 115)
        p.box(c, (0, 0.343, s * 0.094), (0.53, 0.008, 0.186))
        p.box("polymer_tan", (0, 0.3475, s * 0.019), (0.534, 0.006, 0.036), skip="-y")
        b.box("polymer_tan", (s * 0.27, 0.29, 0), (0.006, 0.1, 0.08), skip="+x" if s < 0 else "-x")
        b.box("wood_dark", (s * 0.27, 0.21, 0), (0.006, 0.04, 0.12), skip="+x" if s < 0 else "-x")
    flat(b, "paper", -0.12, 0.16, 0.1935, 0.2, 0.15)
    for k in range(3):
        flat(b, "steel_dark", -0.12, 0.2 - k * 0.035, 0.197, 0.15, 0.01)
    flat(b, "wood_dark", 0.14, 0.2, 0.1935, 0.12, 0.014)
    b.quad("wood_dark", [(0.1, 0.1, 0.1935), (0.18, 0.1, 0.1935), (0.14, 0.17, 0.1935)], (0, 0, 1))
    flat(b, "stain", 0.19, 0.03, 0.1935, 0.12, 0.05)
    # Tins and packets
    for x, z in ((-0.17, -0.08), (-0.05, -0.08), (0.07, -0.08), (-0.17, 0.06)):
        b.tube("steel_dark", (x, 0.012, z), (x, 0.28, z), 0.05, sides=6, caps="b")
        b.tube("paper", (x, 0.15, z), (x, 0.26, z), 0.053, sides=6, caps="")
    b.box("polymer_tan", (0.02, 0.14, 0.07), (0.2, 0.26, 0.09), skip="-y")
    b.box("paper", (0.2, 0.15, 0.0), (0.1, 0.28, 0.26), skip="-y")


def food_cooler(m):
    b = m.body
    c = "plastic_blue"
    b.shell(c, "plastic_white", (0, 0.172, 0), (0.72, 0.3, 0.4), "+y", 0.04, 0.03, 0.22)
    b.box("plastic_grey", (0, 0.012, 0), (0.66, 0.024, 0.34), skip="+y")
    b.box("plastic_grey", (0, 0.05, 0), (0.7, 0.04, 0.404), 0.01)
    for s in (-1, 1):
        b.box(c, (s * 0.366, 0.25, 0), (0.024, 0.09, 0.24), 0.008)
        side_grip(b, "polymer", s, 0.372, 0.235, 0.2, 0.014, 0.012)
    dots(b, "polymer", -0.28, 0.07, 0.198, 0.024, 0.016, 7)
    flat(b, "stain", 0.1, 0.12, 0.2035, 0.2, 0.06)
    for k in range(4):
        bottle(b, ("plastic_white", c, "plastic_grey", c)[k], "polymer", -0.2 + k * 0.13, 0.1, -0.06 + (k % 2) * 0.1, 0.05, 0.2, 6)
    b.box("plastic_grey", (0.24, 0.17, 0.06), (0.12, 0.16, 0.16), 0.01)
    lid = m.part("Lid", (0, 0.322, -0.205)).swing((1, 0, 0), -100)
    lid.shell("plastic_white", "plastic_grey", (0, 0.362, 0), (0.74, 0.08, 0.42), "-y", 0.04, 0.024, 0.02)
    lid.box("plastic_white", (0, 0.405, 0), (0.56, 0.014, 0.26), 0.005, skip="-y")
    for s in (-1, 1):
        lid.box("polymer", (s * 0.3, 0.404, 0.12), (0.04, 0.02, 0.05), 0.005)
        lid.box("plastic_white", (s * 0.18, 0.31, 0.21), (0.09, 0.1, 0.02), 0.007)
        b.box("polymer", (s * 0.22, 0.3, -0.203), (0.09, 0.04, 0.012))


def pantry_cabinet(m):
    b = m.body
    w, d = "wood", "wood_dark"
    b.box(d, (0, 0.05, 0), (0.93, 0.1, 0.51), 0.012)
    b.box(d, (0, 2.032, 0), (0.96, 0.055, 0.54), 0.016)
    b.shell(w, d, (0, 1.052, -0.006), (0.9, 1.91, 0.46), "+z", 0.025, 0.01)
    b.box(w, (0, 0.865, 0), (0.86, 0.06, 0.42))
    b.box(w, (0, 1.052, 0.212), (0.03, 1.86, 0.024))
    for y in (0.48, 1.18, 1.5, 1.78):
        b.box(w, (0, y, -0.02), (0.86, 0.024, 0.4))
    for x in (-0.25, 0.22):       # crates left on the shelves
        b.box(d, (x, 0.2, 0.0), (0.3, 0.17, 0.3), 0.01)
    b.box(d, (0.2, 1.28, -0.02), (0.24, 0.17, 0.22), 0.008)
    b.tube("steel_dark", (-0.2, 1.19, 0), (-0.2, 1.34, 0), 0.06, sides=7)
    b.tube("steel_dark", (-0.28, 1.512, 0.04), (-0.28, 1.66, 0.04), 0.05, sides=7)
    b.tube("brass", (0.12, 0.49, 0.02), (0.12, 0.64, 0.02), 0.06, sides=7)
    for s in (-1, 1):
        x = s * 0.2235
        for name, cy, h in (("Top", 1.45, 1.1), ("Low", 0.49, 0.76)):
            p = door(m, name + ("L" if s < 0 else "R"), w, (x, cy, 0.25), 0.438, h, 0.024, s, 105, 0.007)
            p.shell(w, d, (x, cy, 0.252), (0.36, h - 0.09, 0.012), "+z", 0.02, 0, 0.011)
            p.box(w, (x, cy, 0.252), (0.26, h - 0.2, 0.012), 0.006, skip="-z")
            ky = 1.0 if name == "Top" else 0.74
            p.tube("brass", (s * 0.045, ky, 0.248), (s * 0.045, ky, 0.278), 0.012, 0.022, 6)
        for y in (0.26, 0.76, 1.05, 1.82):
            b.tube("steel_dark", (s * 0.447, y - 0.03, 0.236), (s * 0.447, y + 0.03, 0.236), 0.01, sides=5)
    flat(b, "stain", -0.2, 0.05, 0.2585, 0.2, 0.05)


# ---------------------------------------------------------------- hidden

def buried_cache(m):
    b = m.body
    # Spoil heap round the hole
    rows = []
    for j, (y, r, jit) in enumerate(((-0.25, 0.28, 0.0), (-0.1, 0.5, 0.0), (0.0, 0.57, 0.1), (0.05, 0.47, 0.12), (0.12, 0.33, 0.08), (0.17, 0.222, 0.0))):
        cx, cz = (0.05, 0.07) if j > 3 else (0.02, 0.03)
        rows.append([(cx + (p[0]) * (1 + jitter(i, j) * jit), p[1] + jitter(i + 7, j) * jit * 0.25, cz + p[2] * (1 + jitter(i, j) * jit))
                     for i, p in enumerate(ring(y, 0, 0, r, r * 0.9, 12))])
    loft(b, "dirt", rows, caps="a")
    for i in range(14):
        a = math.tau * i / 14 + jitter(i, 1) * 0.16
        r = 0.5 + jitter(i, 2) * 0.1
        sx, sy, sz = 0.11 + jitter(i, 3) * 0.04, 0.07 + jitter(i, 4) * 0.02, 0.1 + jitter(i, 5) * 0.03
        x, z = 0.04 + math.cos(a) * r, 0.05 + math.sin(a) * r * 0.86
        loft(b, "gravel" if i % 3 == 0 else "dirt", [ring(-0.03, x, z, sx * 0.9, sz * 0.9, 5, i * 0.37), ring(sy * 0.5, x, z, sx, sz, 5, i * 0.37),
                                                     ring(sy + 0.02, x + 0.01, z, sx * 0.45, sz * 0.45, 5, i * 0.37)], caps="b")
    # Blue drum sunk at an angle, its lid on a hinge of turf
    c = "plastic_blue"
    lid = m.part("Lid", (0.083, 0.32, -0.084)).swing((1, 0, 0), -80)
    with b.at((0.04, 0.03, 0.06), (14, 0, 0)):
        with b.at((0, 0, 0), (0, 0, -10)):
            b.tube(c, (0, -0.07, 0), (0, 0.22, 0), 0.22, sides=12, caps="a")
            b.tube(c, (0, 0.15, 0), (0, 0.185, 0), 0.236, sides=12)
            b.tube(c, (0, 0.22, 0), (0, 0.25, 0), 0.22, 0.2, 12, caps="")
            hollow(b, "polymer", ring(0.25, 0, 0, 0.2, 0.2, 12), ring(0.06, 0, 0, 0.19, 0.19, 12))
            b.box("cardboard", (-0.04, 0.14, 0.02), (0.2, 0.16, 0.14), rot=(0, 24, 0), skip="-y")
            b.tube("steel", (0.09, 0.06, 0.05), (0.09, 0.2, 0.05), 0.05, sides=7)
    with lid.at((0.04, 0.03, 0.06), (14, 0, 0)):
        with lid.at((0, 0, 0), (0, 0, -10)):
            lid.tube("polymer", (0, 0.245, 0), (0, 0.3, 0), 0.212, sides=12, ch=0.012)
            for k in range(8):
                a = math.tau * k / 8
                lid.box("plastic_grey", (math.cos(a) * 0.21, 0.272, math.sin(a) * 0.21), (0.02, 0.04, 0.04), rot=(0, -math.degrees(a), 0))
            lid.box("steel", (0, 0.306, 0), (0.22, 0.016, 0.034), 0.004)
    for i in range(12):     # scattered leaves and torn turf
        a = i * 2.4
        r = 0.36 + jitter(i, 6) * 0.1
        x, z = 0.04 + math.cos(a) * r, 0.05 + math.sin(a) * r * 0.88
        y = 0.1 + 0.05 * (0.4 - r) / 0.1
        b.box("grass_dry" if i % 2 else "cardboard", (x, y, z), (0.1, 0.012, 0.07), rot=(jitter(i, 7) * 12, i * 47, 18 * math.cos(a)), skip="-y")
    b.tube("bark", (-0.5, 0.06, 0.2), (-0.12, 0.19, 0.34), 0.024, 0.01, 5)
    b.tube("bark", (-0.32, 0.11, 0.27), (-0.28, 0.18, 0.42), 0.012, 0.006, 4)


def wall_compartment(m):
    m.anchors = "wall"
    b = m.body
    P = "plaster"
    for s in (-1, 1):
        b.box(P, (s * 0.34, 0.55, 0.06), (0.22, 1.1, 0.12), 0.006)
        b.box("wood", (s * 0.22, 0.56, 0.063), (0.022, 0.44, 0.126))
    b.box(P, (0, 0.17, 0.06), (0.46, 0.34, 0.12))
    b.box(P, (0, 0.94, 0.06), (0.46, 0.32, 0.12))
    for y in (0.35, 0.77):
        b.box("wood", (0, y, 0.063), (0.46, 0.022, 0.126))
    b.box("wood_dark", (0, 0.56, 0.006), (0.46, 0.44, 0.012), skip="-z")
    for x in (-0.09, 0.09):
        b.box("wood_dark", (x, 0.56, 0.016), (0.035, 0.42, 0.02))
    # Broken plaster round the opening
    for i in range(6):
        x = (-0.25, 0.26, -0.24, 0.25, -0.05, 0.1)[i]
        y = (0.72, 0.68, 0.42, 0.45, 0.79, 0.335)[i]
        loft(b, P, [[(x + math.cos(a) * 0.04 * (1 + jitter(i, k) * 0.3), y + math.sin(a) * 0.034, z) for k, a in
                     ((k, k * math.tau / 5 + i) for k in range(5))] for z in (0.115, 0.128)], caps="b")
    for x, y in ((-0.29, 0.83), (0.31, 0.29)):
        with b.at((x, y, 0.1235), (0, 0, 32)):
            flat(b, "crack", 0, 0, 0, 0.016, 0.17)
    # Metal box hidden inside, its door on the left
    b.shell("metal_olive", "steel_dark", (-0.05, 0.442, 0.058), (0.28, 0.16, 0.082), "+z", 0.012, 0.005, 0.07)
    b.box("paper", (-0.08, 0.4, 0.058), (0.12, 0.05, 0.05), skip="-y")
    b.box("steel", (0.03, 0.41, 0.058), (0.06, 0.07, 0.04), 0.006)
    d = door(m, "BoxDoor", "metal_olive", (-0.05, 0.442, 0.112), 0.278, 0.158, 0.014, -1, 110, 0.004)
    d.box("steel", (0.05, 0.442, 0.114), (0.03, 0.05, 0.012), 0.004, skip="-z")
    for s in (-1, 1):
        b.box("steel_dark", (-0.192, 0.442 + s * 0.05, 0.1), (0.012, 0.03, 0.024))
    b.box("paper", (0.15, 0.385, 0.06), (0.1, 0.05, 0.08), rot=(0, 12, 0), skip="-y")
    # The removed panel leaning below
    with b.at((0.2, 0.25, 0.19), (-9, 0, 0)):
        with b.at((0, 0, 0), (0, 0, 4)):
            b.box(P, (0, 0, 0), (0.46, 0.5, 0.022), 0.006)
            for s in (-1, 1):
                b.box("wood", (0, s * 0.15, -0.02), (0.4, 0.035, 0.02))
            flat(b, "crack", 0.08, 0.1, 0.0145, 0.014, 0.16)
    for i in range(5):
        x, z = -0.34 + i * 0.1, 0.2 + (i % 2) * 0.05
        loft(b, P, [ring(0.0, x, z, 0.04, 0.03, 5, i * 0.3), ring(0.026, x, z, 0.02, 0.016, 5, i * 0.3)], caps="b")


KINDS = {f.__name__: f for f in (
    metal_crate, ammo_box, medical_case, first_aid_cabinet, pharma_case, tool_box, tool_chest, tool_trolley, duffel_bag, backpack, suitcase,
    wall_safe, cash_register, cash_drawer, electronics_case, computer_tower, food_box, food_cooler, pantry_cabinet, buried_cache,
    wall_compartment, weapon_case, research_case, high_security_container)}
