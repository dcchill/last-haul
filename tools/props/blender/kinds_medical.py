"""Wave 5: medical, lab, store and civic props."""
import math

from kinds_home import door, drawer, flat, screen, sheet
from kinds_street import both
from kinds_vehicles import hoop, loft, spokes


# ---------------------------------------------------------------- shared pieces

def caster(b, x, z, top, r, fork="steel_dark", tyre="rubber", sides=7):
    """Swivel caster under `top`, wheel on the floor, axle along x."""
    w = r * 0.75
    b.box(fork, (x, top - 0.012, z), (r * 1.4, 0.024, r * 1.4))
    if top - 0.024 > r * 1.5:
        b.tube(fork, (x, r * 1.4, z), (x, top - 0.02, z), r * 0.35, sides=5, caps="")
    for s in (-1, 1):
        y0, y1 = r * 0.7, max(r * 1.5, top - 0.02) if top < r * 2.2 else r * 1.6
        b.box(fork, (x + s * r * 0.52, (y0 + y1) / 2, z), (r * 0.16, y1 - y0, r * 0.5))
    b.tube(tyre, (x - w / 2, r, z), (x + w / 2, r, z), r, sides=sides, ch=r * 0.16)


def bottle(b, mat, cap, x, y, z, r, h, sides=6):
    b.tube(mat, (x, y, z), (x, y + h * 0.72, z), r, sides=sides, caps="")
    b.tube(mat, (x, y + h * 0.72, z), (x, y + h * 0.84, z), r, r * 0.5, sides, caps="")
    b.tube(cap, (x, y + h * 0.84, z), (x, y + h, z), r * 0.55, sides=sides, caps="b")


def dots(b, mat, x, y, z, r, t=0.01, sides=6):
    b.tube(mat, (x, y, z), (x, y, z + t), r, sides=sides, caps="b")


def trace(b, mat, pts, z, t):
    """Line of thin quads on a screen facing +z."""
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        k = t / 2
        l = math.hypot(x1 - x0, y1 - y0)
        ox, oy = -(y1 - y0) / l * k, (x1 - x0) / l * k
        b.quad(mat, [(x0 - ox, y0 - oy, z), (x1 - ox, y1 - oy, z), (x1 + ox, y1 + oy, z), (x0 + ox, y0 + oy, z)], (0, 0, 1))


# ---------------------------------------------------------------- hospital

def med_cabinet(m):
    b = m.body
    b.box("metal_white", (0, 0.04, -0.01), (0.84, 0.08, 0.4))
    b.box("metal_white", (0, 1.965, 0), (0.9, 0.07, 0.45), 0.014)
    b.shell("metal_white", "metal_white", (0, 0.515, -0.015), (0.9, 0.87, 0.41), "+z", 0.035, 0.01)
    b.shell("metal_white", "metal_white", (0, 1.44, -0.015), (0.9, 0.98, 0.41), "+z", 0.035, 0.01)
    b.box("metal_white", (0, 0.5, -0.02), (0.83, 0.02, 0.34))
    for s in range(3):
        y = 1.1 + s * 0.3
        if s:
            b.box("metal_white", (0, y, -0.02), (0.83, 0.02, 0.36))
        else:
            b.box("metal_white", (0, 1.04, -0.02), (0.83, 0.14, 0.36))
        top = y + 0.01
        for k in range(4):
            x = -0.3 + k * 0.18
            mat = "plastic_white" if (k + s) % 2 == 0 else "plastic_blue"
            if (k * 3 + s) % 4 == 1:
                bottle(b, mat, "plastic_blue" if mat == "plastic_white" else "plastic_white", x, top, 0.02, 0.04, 0.17)
            else:
                h = 0.1 + 0.05 * ((k + s * 2) % 3) / 2
                b.box(mat, (x, top + h / 2, 0.02), (0.1 + 0.03 * (k % 2), h, 0.1), skip="-y")
    for s in (-1, 1):
        n = "L" if s < 0 else "R"
        x = s * 0.223
        d = door(m, "DoorLow" + n, "metal_white", (x, 0.515, 0.212), 0.436, 0.85, 0.022, s, 105, 0.006)
        d.box("plastic_blue", (s * 0.045, 0.62, 0.218), (0.022, 0.16, 0.016), 0.004)
        if s > 0:
            flat(d, "medical_red", 0.22, 0.62, 0.2155, 0.18, 0.05)
            flat(d, "medical_red", 0.22, 0.67, 0.2155, 0.05, 0.05)
            flat(d, "medical_red", 0.22, 0.57, 0.2155, 0.05, 0.05)
        u = m.part("DoorTop" + n, (s * 0.441, 1.44, 0.19)).swing((0, 1, 0), 110 * s)
        for e in (-1, 1):
            u.box("metal_white", (x + e * 0.198, 1.44, 0.202), (0.04, 0.95, 0.024), 0.006)
            u.box("metal_white", (x, 1.44 + e * 0.455, 0.202), (0.37, 0.04, 0.022))
        u.box("glass_dirty", (x, 1.44, 0.201), (0.36, 0.875, 0.008), skip="+x -x +y -y")
        u.box("plastic_blue", (s * 0.028, 1.4, 0.218), (0.022, 0.12, 0.016), 0.004)
    dots(b, "plastic_white", 0, 1.965, 0.222, 0.02, 0.006)


def gurney(m):
    b = m.body
    for s in (-1, 1):
        b.box("metal_grey", (s * 0.285, 0.78, 0), (0.05, 0.055, 1.9), 0.012)
        for z in (-0.85, 0.85):
            b.tube("steel", (s * 0.26, 0.15, z), (s * 0.26, 0.77, z), 0.02, sides=6, caps="")
            b.box("metal_grey", (s * 0.26, 0.15, z), (0.06, 0.03, 0.07))
            b.tube("metal_grey", (s * 0.26 - 0.02, 0.105, z), (s * 0.26 + 0.02, 0.105, z), 0.052, sides=8, ch=0.01)
        b.tube("steel", (s * 0.26, 0.24, -0.84), (s * 0.26, 0.74, 0.84), 0.014, sides=5)
        # Folded side rail
        b.tube("steel", (s * 0.292, 0.7, -0.5), (s * 0.292, 0.7, 0.5), 0.012, sides=5)
        for z in (-0.5, 0, 0.5):
            b.box("steel", (s * 0.29, 0.73, z), (0.018, 0.07, 0.024))
    for z in (-0.925, 0.925):
        b.box("metal_grey", (0, 0.78, z), (0.54, 0.055, 0.05), 0.012)
    b.box("metal_grey", (0, 0.785, 0), (0.54, 0.02, 1.8))
    for z in (-0.85, 0.85):
        b.box("steel", (0, 0.24, z), (0.52, 0.03, 0.03))
    b.box("steel", (0, 0.73, 0), (0.54, 0.03, 0.05))
    b.box("mattress", (0, 0.835, 0.3), (0.56, 0.075, 1.2), 0.022)
    b.box("mattress", (0, 0.84, -0.61), (0.56, 0.08, 0.6), 0.024)
    for z in (-0.15, 0.55):      # straps
        b.box("metal_grey", (0, 0.83, z), (0.585, 0.1, 0.05), 0.008)


def gurney_tipped(m):
    b = m.body
    with b.at((0, 0.31, 0), (0, 0, 80)):
        for s in (-1, 1):
            b.box("metal_grey", (s * 0.285, 0, 0), (0.05, 0.05, 1.9), 0.012)
            b.box("metal_grey", (s * 0.2, -0.035, 0), (0.02, 0.03, 1.5), skip="+y")
            for z in (-0.85, 0.85):
                b.box("metal_grey", (s * 0.24, -0.028, z * 0.94), (0.05, 0.05, 0.11))
        for z in (-0.925, 0.925):
            b.box("metal_grey", (0, 0, z), (0.54, 0.05, 0.05), 0.012)
        b.box("metal_grey", (0, 0.004, 0), (0.54, 0.02, 1.8))
        for z in (-0.45, 0, 0.45):
            b.box("metal_grey", (0, -0.02, z), (0.54, 0.03, 0.04), skip="+y")
        for z in (-0.5, 0.5):      # folded legs
            b.box("metal_grey", (0, -0.05, z * 1.5), (0.46, 0.028, 0.028))
    with b.at((-0.1, 0.33, 0.1), (0, 6, 0)):
        with b.at((0, 0, 0), (0, 0, 88)):
            b.box("mattress", (0, 0, -0.46), (0.58, 0.07, 0.86), 0.022)
            b.box("mattress", (0, 0, 0.44), (0.58, 0.07, 0.94), 0.022)


def lab_bench(m):
    b = m.body
    b.box("plastic_grey", (0, 0.92, 0), (2.4, 0.05, 0.8), 0.012)
    b.box("plastic_grey", (0, 0.975, -0.385), (2.4, 0.07, 0.03), 0.006)
    b.box("steel_dark", (0, 0.06, -0.02), (2.2, 0.08, 0.64))
    for s in (-1, 1):
        b.shell("metal_white", "steel_dark", (s * 0.575, 0.495, -0.01), (1.15, 0.8, 0.72), "+z", 0.025, 0.008)
        for k in (-1, 1):
            x = s * 0.575 + k * 0.28
            name = "%s%s" % ("L" if s < 0 else "R", "L" if k < 0 else "R")
            d = door(m, "Door" + name, "metal_white", (x, 0.41, 0.372), 0.54, 0.6, 0.022, k, 105)
            d.box("steel", (x - k * 0.2, 0.6, 0.38), (0.03, 0.12, 0.018), skip="-z")
            drawer(m, "Drawer" + name, "metal_white", "steel_dark", (x, 0.805, 0.372), 0.54, 0.16, 0.5, 0.3, "steel")
    # Reagent shelf
    for x in (-1.13, 0, 1.13):
        b.box("metal_white", (x, 1.27, -0.37), (0.04, 0.66, 0.05))
        b.box("metal_white", (x, 1.555, -0.35), (0.03, 0.06, 0.26))
    b.box("metal_white", (0, 1.6, -0.35), (2.4, 0.04, 0.3), 0.008)
    b.box("steel", (0, 1.3, -0.37), (2.24, 0.025, 0.025))
    # Microscope
    with b.at((-0.7, 0.945, 0)):
        b.box("metal_white", (0, 0.022, 0), (0.2, 0.045, 0.28), 0.012)
        b.box("polymer", (0, 0.15, 0.03), (0.16, 0.02, 0.14), 0.004)
        b.box("metal_white", (0, 0.1, -0.09), (0.07, 0.14, 0.06), 0.01)
        b.box("metal_white", (0, 0.24, -0.1), (0.06, 0.2, 0.06), 0.012, rot=(6, 0, 0))
        b.box("metal_white", (0, 0.325, -0.02), (0.08, 0.06, 0.16), 0.012)
        b.box("polymer", (0, 0.15, -0.05), (0.06, 0.02, 0.1))
        b.tube("polymer", (0, 0.31, 0.03), (0, 0.2, 0.03), 0.026, 0.014, 6)
        b.tube("polymer", (0, 0.34, 0.03), (0, 0.4, 0.12), 0.02, 0.026, 6)
        for s in (-1, 1):
            b.tube("polymer", (s * 0.035, 0.12, -0.09), (s * 0.06, 0.12, -0.09), 0.026, sides=6, caps="ab")
    # Sample rack
    for y in (0.953, 1.04):
        b.box("plastic_blue", (0.3, y, 0.05), (0.36, 0.016, 0.14))
    for s in (-1, 1):
        b.box("plastic_blue", (0.3 + s * 0.172, 0.99, 0.05), (0.016, 0.09, 0.14))
    for k in range(5):
        b.tube("glass", (0.18 + k * 0.06, 0.962, 0.05), (0.18 + k * 0.06, 1.1, 0.05), 0.015, sides=6)
    # Flask and a bottle tray
    b.tube("glass", (0.8, 0.946, -0.1), (0.8, 1.06, -0.1), 0.075, 0.026, 8, caps="a")
    b.tube("glass", (0.8, 1.06, -0.1), (0.8, 1.15, -0.1), 0.026, 0.026, 8, caps="b")
    b.box("steel", (0.95, 0.953, 0.14), (0.22, 0.016, 0.16), 0.004)
    bottle(b, "plastic_blue", "polymer", 0.9, 0.96, 0.14, 0.034, 0.15)
    bottle(b, "glass", "polymer", 1.0, 0.96, 0.15, 0.03, 0.13)


def iv_stand(m):
    b = m.body
    b.tube("steel", (0, 0.06, 0), (0, 1.1, 0), 0.02, sides=6)
    b.tube("steel", (0, 1.1, 0), (0, 1.86, 0), 0.013, sides=6)
    b.tube("plastic_white", (0, 1.06, 0), (0, 1.14, 0), 0.03, sides=6, ch=0.006)
    b.tube("steel", (0, 0.045, 0), (0, 0.13, 0), 0.045, 0.03, 6)
    for i in range(4):
        a = math.tau * i / 4
        c, s = math.cos(a), math.sin(a)
        b.tube("steel", (c * 0.02, 0.09, s * 0.02), (c * 0.27, 0.065, s * 0.27), 0.02, 0.014, 4)
        b.tube("plastic_white", (c * 0.27 - 0.014, 0.042, s * 0.27), (c * 0.27 + 0.014, 0.042, s * 0.27), 0.03, sides=6)
    # Hook, bag and drip line
    for s in (-1, 1):
        b.tube("steel", (0, 1.85, 0), (s * 0.12, 1.88, 0), 0.009, 0.008, 4)
        b.tube("steel", (s * 0.12, 1.872, 0), (s * 0.12, 1.9, 0), 0.009, sides=4)
    b.box("steel", (0.1, 1.86, 0), (0.02, 0.06, 0.012))
    loft(b, "glass", [[(0.1 + x * w, y, z) for x, z in ((-1, -t), (1, -t), (1, t), (-1, t))]
                      for y, w, t in ((1.62, 0.02, 0.01), (1.67, 0.055, 0.026), (1.78, 0.06, 0.02), (1.845, 0.05, 0.004))])
    b.box("plastic_white", (0.1, 1.845, 0), (0.06, 0.012, 0.012))
    b.tube("plastic_white", (0.1, 1.57, 0), (0.1, 1.63, 0), 0.016, 0.02, 5)
    b.path("plastic_white", [(0.1, 1.58, 0), (0.12, 1.2, 0.06), (0.11, 0.92, 0.16), (0.04, 1.08, 0.02)], 0.006, 3)


def nurse_station(m):
    b = m.body
    b.box("plastic_grey", (0.02, 0.05, 0), (3.14, 0.1, 0.44))
    b.box("plastic_white", (0, 0.6, -0.01), (3.2, 1.02, 0.44), 0.014)
    for k in range(4):
        x = -1.2 + k * 0.8
        b.box("plastic_white", (x, 0.64, 0.225), (0.76, 0.82, 0.035), 0.012)
        b.box("plastic_blue", (x, 0.17, 0.222), (0.76, 0.06, 0.025), 0.006)
    b.box("plastic_blue", (0, 1.12, 0.05), (3.3, 0.05, 0.62), 0.014)
    b.box("plastic_white", (0, 1.085, 0.2), (3.1, 0.03, 0.14))
    # Return
    b.box("plastic_grey", (-1.35, 0.05, -1.0), (0.44, 0.1, 1.5))
    b.box("plastic_white", (-1.35, 0.575, -1.02), (0.46, 0.97, 1.56), 0.014)
    b.box("plastic_blue", (-1.35, 1.08, -1.02), (0.5, 0.04, 1.56), 0.01)
    for k in range(2):
        b.box("plastic_white", (-1.585, 0.64, -0.64 - k * 0.76), (0.03, 0.82, 0.72), 0.01)
    # Staff desk with drawers
    b.box("plastic_grey", (0.02, 0.73, -0.545), (2.4, 0.04, 0.61), 0.008)
    b.box("plastic_white", (1.17, 0.36, -0.5), (0.05, 0.72, 0.52))
    for x in (0.9, -0.6):
        b.box("plastic_white", (x, 0.365, -0.5), (0.42, 0.69, 0.5), 0.006)
        for k in range(3):
            y = 0.14 + k * 0.215
            b.box("plastic_white", (x, y, -0.758), (0.4, 0.2, 0.02), 0.006)
            b.box("plastic_blue", (x, y + 0.03, -0.772), (0.14, 0.022, 0.016), skip="+z")
    # Monitor, keyboard and papers face the staff side
    with b.at((0.4, 0.75, -0.48), (0, 180, 0)):
        b.box("plastic_grey", (0, 0.01, 0), (0.22, 0.02, 0.16), 0.006)
        b.box("plastic_grey", (0, 0.08, -0.03), (0.05, 0.14, 0.03))
        b.box("plastic_grey", (0, 0.2, 0), (0.48, 0.32, 0.03), 0.01, skip="+z")
        screen(b, "plastic_grey", "screen_off", 0, 0.2, 0.0155, 0.46, 0.3, 0.02, 0.008)
        b.box("plastic_grey", (0, 0.012, 0.2), (0.4, 0.024, 0.14), 0.006)
    sheet(b, "paper", -0.4, 0.754, -0.5, 0.3, 0.24, 22)
    sheet(b, "paper", -0.2, 0.754, -0.62, 0.21, 0.29, -10)
    b.box("plastic_blue", (-0.85, 0.775, -0.5), (0.24, 0.05, 0.3), 0.008)
    b.box("paper", (-0.84, 0.804, -0.5), (0.21, 0.012, 0.27), rot=(0, 5, 0))


def privacy_curtain(m):
    m.anchors = "ceiling"
    b = m.body
    b.tube("steel", (-1.1, 2.295, 0.012), (1.1, 2.295, 0.012), 0.016, sides=6)
    for s in (-1, 1):
        b.box("steel", (s * 1.08, 2.29, 0.012), (0.04, 0.045, 0.045))
    n, w = 16, 2.2 / 16
    for half in range(2):
        p = m.part("Curtain" + "AB"[half], (0, 2.2, 0))
        if half:
            p.slide((-1.1, 0, 0.032))
        for i in range(half * 8, half * 8 + 8):
            x0, x1 = -1.1 + i * w, -1.1 + (i + 1) * w
            z0, z1 = (0.0, 0.05) if i % 2 == 0 else (0.05, 0.0)
            mat = "fabric_blue" if (i // 2) % 2 else "canvas"
            both(p, mat, [(x0, 0.4, z0), (x1, 0.4, z1), (x1, 2.2, z1), (x0, 2.2, z0)], (0, 0, 1), 0.004)
            if i % 2 == 0:
                p.box("steel", (x1, 2.235, 0.026), (0.014, 0.09, 0.014), skip="-y")


def xray_unit(m):
    b = m.body
    W = "metal_white"
    b.box(W, (0, 0.04, 0), (0.8, 0.08, 2.0), 0.02)
    b.box(W, (0, 0.4, 0), (0.56, 0.66, 1.5), 0.04)
    b.box(W, (0, 0.5, 0.0), (0.6, 0.26, 1.2), 0.02)
    b.box(W, (0, 0.81, 0), (0.8, 0.18, 2.0), 0.045)
    for s in (-1, 1):
        b.box(W, (s * 0.395, 0.81, 0), (0.03, 0.06, 1.7), 0.01)
    b.box("mattress", (0, 0.93, 0), (0.74, 0.06, 1.9), 0.022)
    b.box("mattress", (0, 0.955, -0.76), (0.46, 0.04, 0.3), 0.018)
    b.box("warning_yellow", (0.283, 0.5, 0.5), (0.04, 0.12, 0.12), skip="-x")
    # Column on a floor plate, with a carriage that carries the arm
    b.box(W, (-0.58, 0.03, -0.6), (0.2, 0.06, 0.44), 0.012)
    b.tube(W, (-0.59, 0.05, -0.6), (-0.59, 2.4, -0.6), 0.095, sides=8, ch=0.012)
    b.box(W, (-0.565, 1.2, -0.515), (0.06, 2.1, 0.05))
    b.box(W, (-0.58, 2.2, -0.58), (0.23, 0.34, 0.26), 0.03)
    b.tube(W, (-0.56, 2.2, -0.56), (0.0, 2.2, 0.0), 0.07, sides=6)
    b.tube(W, (-0.56, 2.06, -0.56), (-0.12, 2.18, -0.12), 0.03, sides=5)
    # Tube head and collimator
    b.tube(W, (0, 2.1, 0), (0, 2.3, 0), 0.11, 0.09, 8, ch=0.02)
    b.box(W, (0, 1.99, 0), (0.5, 0.27, 0.5), 0.05)
    b.tube(W, (-0.34, 1.99, 0), (0.34, 1.99, 0), 0.09, sides=8, ch=0.02)
    b.box(W, (0, 1.835, 0), (0.3, 0.08, 0.3), 0.02)
    b.box(W, (0, 1.79, 0), (0.22, 0.04, 0.22), 0.01)
    flat(b, "warning_yellow", 0, 1.99, 0.254, 0.14, 0.12)
    for s in (-1, 1):
        b.tube(W, (s * 0.2, 1.92, 0.24), (s * 0.2, 1.92, 0.32), 0.016, sides=5)
    b.tube(W, (-0.2, 1.92, 0.31), (0.2, 1.92, 0.31), 0.02, sides=6)
    # Cable from the head back to the column
    b.path(W, [(-0.2, 2.05, -0.2), (-0.36, 1.8, -0.4), (-0.52, 1.95, -0.56)], 0.02, 4)


def decon_shower(m):
    b = m.body
    for x in (-1, 1):
        for z in (-1, 1):
            b.tube("metal_white", (x, 0, z), (x, 2.4, z), 0.032, sides=6, caps="")
            b.box("metal_white", (x, 0.02, z), (0.1, 0.04, 0.1), skip="-y")
            b.tube("metal_white", (x, 2.0, z), (x, 2.38, z * 0.62), 0.016, sides=4, caps="")
        for y in (0.3, 2.28):
            b.tube("metal_white", (x, y, -1), (x, y, 1), 0.018, sides=5, caps="")
        n = 6
        for i in range(n):
            z0, z1 = -0.97 + i * 1.94 / n, -0.97 + (i + 1) * 1.94 / n
            o = [0.0, 0.035, -0.015, 0.03, -0.02, 0.03, 0.0]
            x0, x1 = x * (1.0 - o[i]), x * (1.0 - o[i + 1])
            both(b, "tarp", [(x0, 0.3, z0), (x1, 0.3, z1), (x * 1.0, 2.3, z1), (x * 1.0, 2.3, z0)], (x, 0, 0), 0.008)
    b.box("metal_white", (0, 2.42, 0), (2.1, 0.06, 2.1), 0.02)
    for z in (-1, 1):
        b.box("metal_white", (0, 2.36, z), (1.96, 0.07, 0.04))
    # Overhead pipe and three roses, valve on the right wall
    b.tube("chrome", (0, 2.34, -0.96), (0, 2.34, 0.96), 0.022, sides=6)
    for z in (-0.55, 0, 0.55):
        b.tube("chrome", (0, 2.34, z), (0, 2.27, z), 0.025, 0.12, 8, caps="b")
        b.tube("metal_white", (0, 2.36, z), (0, 2.395, z), 0.03, sides=5, caps="")
    b.tube("chrome", (0, 2.34, -0.96), (0.96, 2.34, -0.96), 0.02, sides=5)
    b.tube("chrome", (0.95, 2.36, -0.955), (0.95, 1.05, -0.955), 0.02, sides=5)
    b.tube("chrome", (0.87, 1.15, -0.955), (0.93, 1.15, -0.955), 0.06, sides=8)
    b.box("chrome", (0.95, 1.1, -0.955), (0.06, 0.14, 0.06), 0.01)
    # Floor mat with a raised rim
    b.box("rubber", (0, 0.014, 0), (1.9, 0.028, 1.9), skip="-y")
    for s in (-1, 1):
        b.box("rubber", (s * 0.91, 0.024, 0), (0.08, 0.048, 1.9), 0.014, skip="-y")
        b.box("rubber", (0, 0.024, s * 0.91), (1.74, 0.048, 0.08), 0.014, skip="-y")
    for k in range(5):
        b.box("rubber", (0, 0.032, -0.6 + k * 0.3), (1.6, 0.018, 0.06), skip="-y")


def wheelchair(m):
    b = m.body
    b.box("fabric_blue", (0, 0.5, 0), (0.43, 0.05, 0.44), 0.016)
    b.box("fabric_blue", (0, 0.765, -0.225), (0.42, 0.42, 0.04), 0.014)
    for s in (-1, 1):
        x = s * 0.265
        hoop(b, "rubber", (x, 0.31, -0.05), 0.29, 0.035, 0.036, 14)
        hoop(b, "steel", (s * 0.281, 0.31, -0.05), 0.245, 0.02, 0.014, 10)
        spokes(b, "steel", (x, 0.31, -0.05), 0.262, 6, 0.012)
        b.tube("steel", (s * 0.22, 0.31, -0.05), (s * 0.288, 0.31, -0.05), 0.032, sides=6)
        # Side frame
        fx = s * 0.22
        b.path("steel", [(fx, 0.31, -0.22), (fx, 1.0, -0.235), (fx, 1.01, -0.32)], 0.014, 5)
        b.tube("rubber", (fx, 1.01, -0.26), (fx, 1.01, -0.34), 0.02, sides=6)
        b.path("steel", [(fx, 0.5, -0.22), (fx, 0.5, 0.2), (fx * 0.9, 0.16, 0.3)], 0.014, 5)
        b.path("steel", [(fx, 0.31, -0.22), (fx, 0.27, 0.2), (fx, 0.5, 0.2)], 0.012, 5)
        b.path("steel", [(fx, 0.7, -0.23), (fx, 0.7, 0.16), (fx, 0.5, 0.2)], 0.012, 5)
        b.box("rubber", (fx, 0.72, -0.04), (0.045, 0.035, 0.28), 0.01)
        b.box("fabric_blue", (fx, 0.6, -0.02), (0.012, 0.18, 0.32))
        # Front caster and footplate
        b.tube("rubber", (s * 0.225 - 0.016, 0.085, 0.2), (s * 0.225 + 0.016, 0.085, 0.2), 0.078, sides=8, ch=0.01)
        b.box("steel", (s * 0.2, 0.17, 0.2), (0.03, 0.22, 0.03))
        b.box("steel", (s * 0.105, 0.155, 0.31), (0.16, 0.02, 0.12), 0.006)
    b.tube("steel", (-0.21, 0.3, 0.02), (0.21, 0.48, 0.02), 0.012, sides=5)
    b.tube("steel", (0.21, 0.3, 0.0), (-0.21, 0.48, 0.0), 0.012, sides=5)


def body_bag(m):
    b = m.body

    def outline(z, rx, h):
        return [(x * rx, 0.01 + y * h, z) for x, y in ((-0.82, 0), (0.82, 0), (1, 0.28), (0.72, 0.76), (0.25, 1), (-0.25, 1), (-0.72, 0.76), (-1, 0.28))]
    loft(b, "polymer", [outline(*r) for r in ((-0.93, 0.16, 0.1), (-0.84, 0.24, 0.2), (-0.64, 0.22, 0.225), (-0.5, 0.2, 0.16), (-0.3, 0.295, 0.235),
                                              (0.05, 0.29, 0.22), (0.35, 0.25, 0.185), (0.7, 0.2, 0.14), (0.82, 0.2, 0.2), (0.93, 0.15, 0.12))])
    # Zip ridge, drag handles and a toe tag
    for z0, y0, z1, y1 in ((-0.28, 0.243, 0.05, 0.229), (0.05, 0.229, 0.35, 0.195), (0.35, 0.195, 0.68, 0.154)):
        b.tube("polymer", (0.04, y0, z0), (0.04, y1, z1), 0.012, sides=4, caps="")
    for s in (-1, 1):
        for z in (-0.34, 0.3):
            b.box("polymer", (s * 0.265, 0.11, z), (0.05, 0.04, 0.2))
    with b.at((-0.07, 0.205, 0.3), (6, 0, 0)):
        b.box("warning_yellow", (0, 0, 0), (0.12, 0.016, 0.2), skip="-y")
    for s in (-1, 1):
        b.box("warning_yellow", (s * 0.15, 0.165, -0.57), (0.03, 0.02, 0.1), 0.005)


def medical_cart(m):
    b = m.body
    for s in (-1, 1):
        b.box("metal_white", (s * 0.345, 0.53, 0), (0.03, 0.7, 0.5), 0.008)
        b.box("metal_white", (s * 0.345, 0.2, 0), (0.06, 0.05, 0.5), 0.01)
    b.shell("metal_white", "steel_dark", (0, 0.53, -0.005), (0.68, 0.7, 0.485), "+z", 0.014, 0.004)
    b.box("plastic_blue", (0, 0.905, 0), (0.78, 0.055, 0.56), 0.016)
    for s in (-1, 1):
        b.box("plastic_blue", (s * 0.375, 0.94, 0), (0.03, 0.03, 0.54), 0.006)
    b.box("plastic_blue", (0, 0.94, -0.265), (0.74, 0.03, 0.03), 0.006)
    b.box("plastic_white", (0, 0.934, 0.01), (0.7, 0.01, 0.5), skip="-y")
    colors = ("medical_red", "plastic_yellow", "plastic_blue", "plastic_green", "plastic_grey")
    for i, (mat, out) in enumerate(zip(colors, (0.1, 0.3, 0.02, 0.2, 0.05))):
        y = 0.81 - i * 0.135
        p = drawer(m, "Drawer%d" % i, mat, "plastic_grey", (0, y, 0.262), 0.65, 0.124, 0.42, out, "steel")
        p.box("paper", (-0.23, y, 0.2605), (0.1, 0.05, 0.006), skip="-z")
        if i == 4:
            p.box("stain", (0.2, y + 0.005, 0.2605), (0.14, 0.07, 0.006), skip="-z")
    for s in (-1, 1):
        b.tube("steel", (s * 0.3, 0.86, -0.22), (s * 0.3, 0.86, -0.338), 0.013, sides=6)
        for z in (-0.19, 0.19):
            caster(b, s * 0.29, z, 0.185, 0.07)
    b.tube("steel", (-0.33, 0.86, -0.335), (0.33, 0.86, -0.335), 0.016, sides=6)
    # Sharps bin, glove box and a bottle
    b.box("plastic_yellow", (-0.22, 1.015, -0.08), (0.16, 0.155, 0.14), 0.014)
    b.box("medical_red", (-0.22, 1.1, -0.08), (0.17, 0.02, 0.15), 0.005)
    b.box("stain", (-0.22, 1.02, -0.008), (0.08, 0.06, 0.006), skip="-z")
    b.box("plastic_white", (0.14, 0.98, -0.1), (0.24, 0.085, 0.13), 0.006)
    b.box("plastic_blue", (0.14, 1.024, -0.1), (0.12, 0.006, 0.05), skip="-y")
    bottle(b, "plastic_white", "plastic_blue", 0.05, 0.938, 0.12, 0.032, 0.12, 7)
    # Side shelf for the oxygen key
    b.box("steel", (0.365, 0.6, 0.05), (0.02, 0.1, 0.16), 0.006)


def patient_monitor(m):
    b = m.body
    for i in range(5):
        a = math.tau * i / 5 + 0.3
        x, z = math.cos(a) * 0.255, math.sin(a) * 0.255
        b.tube("metal_grey", (0, 0.15, 0), (x, 0.115, z), 0.028, 0.02, 5)
        caster(b, x, z, 0.115, 0.045)
    b.tube("metal_grey", (0, 0.1, 0), (0, 0.2, 0), 0.06, 0.04, 8, ch=0.008)
    b.tube("steel", (0, 0.18, 0), (0, 1.04, 0), 0.024, sides=7)
    b.tube("steel_dark", (0, 0.59, 0), (0, 0.65, 0), 0.036, sides=7)
    b.box("metal_white", (0, 0.72, 0.07), (0.3, 0.022, 0.24), 0.006)
    for s in (-1, 1):
        b.box("metal_white", (s * 0.144, 0.738, 0.07), (0.014, 0.035, 0.24))
    b.box("plastic_grey", (0, 0.775, 0.08), (0.22, 0.085, 0.15), 0.012)
    b.box("steel_dark", (0, 0.775, 0.157), (0.16, 0.03, 0.006))
    with b.at((0, 1.17, 0.03), (-6, 0, 0)):
        b.box("plastic_white", (0, 0, -0.01), (0.44, 0.36, 0.12), 0.022)
        b.box("plastic_white", (0, 0, -0.085), (0.32, 0.24, 0.05), 0.016)
        b.box("polymer", (-0.03, 0.0, 0.056), (0.345, 0.3, 0.02), 0.008, skip="+z -z")
        screen(b, "polymer", "screen_off", -0.03, 0, 0.066, 0.329, 0.284, 0.014, 0.004)
        pts = ((-0.17, 0.07), (-0.1, 0.07), (-0.08, 0.1), (-0.06, 0.03), (-0.04, 0.07), (0.03, 0.07), (0.05, 0.11), (0.07, 0.03), (0.09, 0.07), (0.12, 0.07))
        trace(b, "light_green", pts, 0.0655, 0.008)
        for k in range(3):
            flat(b, "light_amber" if k == 1 else "screen", -0.135 + k * 0.08, -0.07, 0.0655, 0.06, 0.05)
        flat(b, "light_red", 0.085, -0.07, 0.0655, 0.04, 0.05)
        for k in range(5):
            dots(b, "plastic_grey", 0.18, 0.115 - k * 0.056, 0.048, 0.018, 0.02, 7)
        b.box("plastic_grey", (0, 0.188, -0.01), (0.32, 0.026, 0.036), 0.008)
        for s in (-1, 1):
            b.box("plastic_grey", (s * 0.15, 0.175, -0.01), (0.022, 0.04, 0.036))
    b.box("steel_dark", (0, 1.04, -0.01), (0.09, 0.08, 0.09), 0.01)
    b.path("polymer", [(0.2, 1.08, 0.04), (0.275, 0.9, 0.07), (0.25, 0.8, 0.1), (0.1, 0.77, 0.12)], 0.008, 4)
    # Lead clipped to the pole
    b.path("polymer", [(-0.15, 1.05, 0.03), (-0.17, 0.85, 0.06), (-0.12, 0.74, 0.1)], 0.007, 4)


def oxygen_rack(m):
    b = m.body
    b.box("steel_dark", (0, 0.035, 0), (1.18, 0.06, 0.36), 0.01)
    b.box("steel_dark", (0, 0.09, 0.145), (1.14, 0.05, 0.02))
    for s in (-1, 1):
        x = s * 0.55
        b.box("metal_grey", (x, 0.72, -0.14), (0.055, 1.38, 0.055), 0.01)
        b.box("metal_grey", (x, 0.3, 0.0), (0.03, 0.04, 0.46), rot=(58, 0, 0))
        b.box("steel", (x, 0.014, 0), (0.12, 0.028, 0.35))
        for y in (0.46, 1.08):
            b.box("metal_grey", (s * 0.545, y, -0.01), (0.03, 0.035, 0.27))
    for y in (0.46, 1.1):
        b.box("metal_grey", (0, y, -0.14), (1.1, 0.05, 0.03))
    for i in range(4):
        x = -0.39 + i * 0.26
        b.tube("plastic_green", (x, 0.065, 0), (x, 1.1, 0), 0.106, sides=10, caps="a")
        b.tube("plastic_white", (x, 1.1, 0), (x, 1.22, 0), 0.107, sides=10, caps="")
        b.tube("plastic_green", (x, 1.22, 0), (x, 1.29, 0), 0.106, 0.075, 10, caps="")
        b.tube("plastic_green", (x, 1.29, 0), (x, 1.325, 0), 0.075, 0.03, 10, caps="b")
        b.tube("brass", (x, 1.32, 0), (x, 1.39, 0), 0.024, sides=6)
        b.tube("brass", (x, 1.355, 0), (x + 0.05, 1.355, 0.035), 0.015, 0.012, 5)
        b.tube("steel_dark", (x, 1.385, 0), (x, 1.408, 0), 0.042, sides=7, ch=0.006)
        b.box("paper", (x, 0.82, 0.1035), (0.07, 0.14, 0.006), skip="-z")
    for y in (0.46, 1.08):
        n = 18
        for k in range(n):
            x0, x1 = -0.545 + 1.09 * k / n, -0.545 + 1.09 * (k + 1) / n
            w = (0.024, 0.01) if k % 2 == 0 else (0.01, 0.024)
            sag = 0.02 * math.sin(math.pi * (k + 0.5) / n)
            b.box("steel", ((x0 + x1) / 2, y - sag, 0.118), (x1 - x0 + 0.012, w[0], w[1]))


def surgical_table(m):
    b = m.body
    b.box("steel", (0, 0.05, 0), (0.62, 0.08, 1.1), 0.025)
    b.box("steel_dark", (0, 0.092, 0), (0.5, 0.012, 0.94))
    for s in (-1, 1):
        for z in (-0.45, 0.45):
            b.box("polymer", (s * 0.24, 0.012, z), (0.07, 0.024, 0.07), skip="-y")
    b.tube("metal_white", (0, 0.09, 0), (0, 0.28, 0), 0.18, 0.12, 8)
    b.tube("chrome", (0, 0.28, 0), (0, 0.68, 0), 0.085, sides=8, caps="")
    b.tube("metal_white", (0, 0.44, 0), (0, 0.48, 0), 0.105, sides=8, ch=0.008)
    b.box("metal_white", (0, 0.71, 0), (0.4, 0.1, 0.54), 0.022)
    b.box("steel", (0, 0.778, 0.14), (0.5, 0.05, 1.5), 0.012)
    b.box("fabric_blue", (0, 0.833, 0.56), (0.5, 0.075, 0.68), 0.024)
    b.box("fabric_blue", (0, 0.833, -0.2), (0.5, 0.075, 0.78), 0.024)
    with b.at((0, 0.79, -0.6), (8, 0, 0)):
        b.box("steel", (0, 0.0, -0.2), (0.3, 0.03, 0.4), 0.006)
        b.box("fabric_blue", (0, 0.05, -0.215), (0.28, 0.07, 0.35), 0.022)
    for s in (-1, 1):
        b.box("chrome", (s * 0.272, 0.78, 0.13), (0.014, 0.032, 1.48))
        for z in (-0.5, 0.13, 0.75):
            b.box("steel_dark", (s * 0.258, 0.78, z), (0.026, 0.05, 0.04))
        b.tube("polymer", (s * 0.18, 0.09, s * 0.42), (s * 0.18, 0.12, s * 0.42), 0.055, sides=8, caps="b")
    # Foot end stirrup blocks, hand control and lock pedal
    b.box("steel_dark", (0.262, 0.6, 0.0), (0.07, 0.16, 0.05), 0.012)
    b.box("steel_dark", (0.262, 0.72, 0.0), (0.02, 0.12, 0.02))
    b.box("metal_yellow", (0.262, 0.635, 0.027), (0.035, 0.05, 0.012), skip="-z")
    b.path("polymer", [(0.265, 0.53, 0), (0.295, 0.3, 0.1), (0.24, 0.09, 0.2)], 0.008, 4)
    b.box("metal_yellow", (0, 0.11, 0.49), (0.12, 0.04, 0.08), 0.01)
    b.tube("chrome", (0.1, 0.69, 0.25), (0.1, 0.66, 0.5), 0.014, sides=5)
    b.box("polymer", (0.1, 0.655, 0.52), (0.04, 0.03, 0.1), 0.008)


def instrument_tray(m):
    b = m.body
    for s in (-1, 1):
        b.tube("steel", (s * 0.25, 0.1, -0.28), (s * 0.25, 0.1, 0.33), 0.018, sides=6)
        for z in (-0.265, 0.315):
            caster(b, s * 0.25, z, 0.092, 0.04)
    b.tube("steel", (-0.25, 0.1, -0.275), (0.25, 0.1, -0.275), 0.018, sides=6)
    b.tube("steel", (0, 0.09, -0.275), (0, 0.62, -0.275), 0.026, sides=7)
    b.tube("polymer", (0, 0.59, -0.275), (0, 0.66, -0.275), 0.038, sides=7, ch=0.006)
    b.tube("polymer", (0.03, 0.625, -0.275), (0.085, 0.625, -0.275), 0.02, 0.024, 6)
    b.tube("chrome", (0, 0.64, -0.275), (0, 0.97, -0.275), 0.016, sides=6)
    b.box("steel", (0, 0.955, -0.1), (0.05, 0.022, 0.37))
    for s in (-1, 1):
        b.tube("steel", (0, 0.955, -0.1), (s * 0.24, 0.96, 0.1), 0.012, sides=4)
    b.shell("steel", "steel", (0, 0.982, 0.05), (0.63, 0.04, 0.46), "+y", 0.016, 0.004, 0.028)
    y = 0.978
    b.box("fabric_blue", (0, y, 0.05), (0.56, 0.008, 0.4), skip="-y")
    y = 0.986
    for i in range(4):
        x = -0.22 + i * 0.055
        b.box("chrome", (x, y, 0.1), (0.014, 0.012, 0.2), skip="-y")
        b.box("chrome", (x, y + 0.001, -0.03), (0.026, 0.014, 0.07), 0.003)
    for s in (-1, 1):
        b.tube("chrome", (0.06 + s * 0.016, y + 0.002, -0.08), (0.06 - s * 0.014, y + 0.002, 0.16), 0.006, 0.004, 4)
        b.tube("chrome", (0.06 + s * 0.024, y - 0.004, -0.1), (0.06 + s * 0.024, y + 0.008, -0.1), 0.021, sides=7)
    # Kidney bowl and a swab packet
    b.tube("steel", (0.2, y - 0.006, 0.03), (0.2, y + 0.036, 0.03), 0.048, 0.066, 8, caps="a")
    b.tube("steel", (0.2, y + 0.036, 0.03), (0.2, y + 0.03, 0.03), 0.066, 0.056, 8, caps="")
    b.tube("polymer", (0.2, y + 0.026, 0.03), (0.2, y + 0.031, 0.03), 0.056, sides=8, caps="b")
    b.box("paper", (0.14, y, 0.2), (0.12, 0.012, 0.06), rot=(0, 8, 0), skip="-y")


def pharma_fridge(m):
    b = m.body
    b.box("steel_dark", (0, 0.065, 0.0), (0.62, 0.1, 0.56))
    b.box("rubber", (0, 0.012, 0), (0.6, 0.024, 0.58), skip="+y -y")
    for k in range(4):
        b.box("steel", (0, 0.04 + k * 0.022, 0.283), (0.5, 0.009, 0.008), skip="-z")
    b.shell("metal_white", "metal_white", (0, 0.955, -0.03), (0.68, 1.69, 0.62), "+z", (0.045, 0.05), 0.014)
    b.box("metal_white", (0, 1.852, -0.03), (0.68, 0.116, 0.62), 0.018)
    b.box("polymer", (0, 1.852, 0.283), (0.62, 0.09, 0.016), 0.004, skip="-z")
    flat(b, "screen", -0.18, 1.855, 0.2945, 0.14, 0.055)
    dots(b, "light_green", 0.14, 1.855, 0.288, 0.014, 0.01)
    dots(b, "light_red", 0.2, 1.855, 0.288, 0.014, 0.01)
    for r in range(5):
        y = 0.34 + r * 0.31
        b.box("steel", (0, y, 0.0), (0.59, 0.012, 0.5))
        b.box("steel", (0, y + 0.012, 0.246), (0.59, 0.03, 0.01))
        for c in range(5):
            x = -0.23 + c * 0.115
            h = 0.11 + 0.05 * ((c + r) % 3) / 2
            k = (c + r) % 3
            if (c * 2 + r) % 7 == 3:
                continue
            if k == 1 and r % 2 == 0:
                bottle(b, "plastic_white", "plastic_blue", x, y + 0.006, 0.17, 0.042, h + 0.02)
            else:
                b.box(("plastic_white", "plastic_blue", "paper")[k], (x, y + h / 2 + 0.006, 0.16), (0.098, h, 0.14), skip="-y -z")
    # Glass door, hinged on the left
    d = m.part("Door", (-0.33, 0.955, 0.28)).swing((0, 1, 0), -105)
    d.box("metal_white", (-0.305, 0.955, 0.311), (0.065, 1.69, 0.056), 0.01)
    d.box("metal_white", (0.305, 0.955, 0.311), (0.065, 1.69, 0.056), 0.01)
    d.box("metal_white", (0, 1.755, 0.311), (0.55, 0.09, 0.05))
    d.box("metal_white", (0, 0.155, 0.311), (0.55, 0.09, 0.05))
    for s in (-1, 1):
        d.box("rubber", (s * 0.265, 0.955, 0.31), (0.018, 1.52, 0.044), skip="+y -y")
    d.box("glass_blue", (0, 0.955, 0.31), (0.52, 1.52, 0.012), skip="+x -x +y -y")
    d.box("steel", (0.305, 1.0, 0.367), (0.026, 0.46, 0.024), 0.006)
    for y in (0.84, 1.16):
        d.box("steel", (0.305, y, 0.348), (0.02, 0.024, 0.03))


def sample_rack(m):
    b = m.body
    b.box("plastic_white", (0, 0.009, 0), (0.38, 0.018, 0.14), 0.004)
    for y in (0.075, 0.15):
        b.box("plastic_white", (0, y, 0), (0.36, 0.014, 0.134), skip="+x -x")
    for s in (-1, 1):
        b.box("plastic_white", (s * 0.181, 0.084, 0), (0.018, 0.156, 0.14), 0.004)
    caps = ("plastic_red", "plastic_blue", "plastic_yellow", "plastic_green", "polymer")
    for r in range(2):
        for c in range(8):
            if (c * 3 + r) % 7 == 5:
                continue
            x, z = -0.147 + c * 0.042, -0.034 + r * 0.068
            b.tube("glass", (x, 0.018, z), (x, 0.198, z), 0.0155, sides=6, caps="")
            fill = 0.07 + ((c + r * 3) % 4) * 0.022
            b.tube("bio_glow" if (c + r) % 5 == 0 else "paint_red", (x, 0.02, z), (x, 0.02 + fill, z), 0.0115, sides=5, caps="b")
            b.tube(caps[(c + r * 2) % 5], (x, 0.196, z), (x, 0.22, z), 0.0185, 0.016, 6)
    flat(b, "paper", 0, 0.112, 0.0715, 0.12, 0.034)
    b.box("plastic_white", (0, 0.112, 0.066), (0.14, 0.05, 0.008), skip="-z")


def biohazard_bin(m):
    b = m.body

    def sq(y, w, d, c=0.035):
        return [(x, y, z) for x, z in ((-w + c, -d), (w - c, -d), (w, -d + c), (w, d - c), (w - c, d), (-w + c, d), (-w, d - c), (-w, -d + c))]
    loft(b, "plastic_red", [sq(0.06, 0.2, 0.22), sq(0.8, 0.246, 0.275)], caps="a")
    loft(b, "metal_red", [sq(0.8, 0.268, 0.297), sq(0.845, 0.27, 0.3)], caps="a")
    # Rim and hollow inside
    p, q = sq(0.845, 0.27, 0.3), sq(0.845, 0.235, 0.262)
    for i in range(8):
        j = (i + 1) % 8
        b.quad("metal_red", [p[i], p[j], q[j], q[i]], (0, 1, 0), 0.6)
    top, low = sq(0.845, 0.235, 0.262), sq(0.5, 0.21, 0.235)
    for i in range(8):
        j = (i + 1) % 8
        mx, mz = top[i][0] + top[j][0], top[i][2] + top[j][2]
        b.quad("polymer", [top[i], top[j], low[j], low[i]], (-mx, 0, -mz))
    b.quad("polymer", low, (0, 1, 0))
    for s in (-1, 1):
        b.box("plastic_red", (s * 0.232, 0.45, 0.0), (0.02, 0.66, 0.1), rot=(0, 0, -s * 3.6))
    lid = m.part("Lid", (0, 0.86, -0.3)).swing((1, 0, 0), -80)
    lid.box("plastic_red", (0, 0.872, -0.005), (0.53, 0.05, 0.59), 0.018)
    lid.box("metal_red", (0, 0.908, -0.005), (0.42, 0.034, 0.46), 0.014, skip="-y")
    lid.box("polymer", (0, 0.872, 0.3), (0.18, 0.03, 0.06), 0.008)
    for x in (-0.15, 0.15):
        b.tube("steel_dark", (x - 0.05, 0.862, -0.296), (x + 0.05, 0.862, -0.296), 0.016, sides=6)
        b.box("steel_dark", (x, 0.83, -0.302), (0.06, 0.05, 0.014))
    # Yellow label with a plain three-lobed mark, on the sloping front
    with b.at((0, 0.5, 0.2555), (-4.2, 0, 0)):
        b.box("warning_yellow", (0, 0, 0.0), (0.24, 0.24, 0.02), 0.006)
        for i in range(3):
            a = math.tau * i / 3 + math.pi / 2
            x, y = math.cos(a) * 0.044, math.sin(a) * 0.044
            hexa = [(x + math.cos(t) * 0.034, y + math.sin(t) * 0.034, 0.014) for t in (k * math.tau / 7 for k in range(7))]
            b.quad("warning_stripe", hexa, (0, 0, 1))
        b.quad("warning_yellow", [(math.cos(k * math.tau / 6) * 0.018, math.sin(k * math.tau / 6) * 0.018, 0.018) for k in range(6)], (0, 0, 1))
    # Pedal, lift rod and rear wheels
    b.box("steel_dark", (0, 0.04, 0.28), (0.2, 0.024, 0.12), 0.006, rot=(8, 0, 0))
    b.box("steel_dark", (0, 0.055, 0.05), (0.04, 0.02, 0.42))
    b.tube("steel_dark", (0.2, 0.1, -0.25), (0.2, 0.84, -0.294), 0.01, sides=4)
    b.tube("steel", (-0.21, 0.075, -0.225), (0.21, 0.075, -0.225), 0.014, sides=5)
    for s in (-1, 1):
        b.tube("rubber", (s * 0.215 - 0.02, 0.075, -0.225), (s * 0.215 + 0.02, 0.075, -0.225), 0.075, sides=8, ch=0.012)
        b.tube("steel", (s * 0.225, 0.075, -0.225), (s * 0.242, 0.075, -0.225), 0.034, sides=6)
        b.box("rubber", (s * 0.15, 0.032, 0.17), (0.06, 0.064, 0.06), skip="-y")


# ---------------------------------------------------------------- store and civic

def store_shelf(m):
    b = m.body
    b.box("metal_white", (0, 0.06, 0), (2.4, 0.12, 0.9), 0.016)
    b.box("metal_white", (0, 0.86, 0), (2.34, 1.5, 0.05))
    for x in (-1.175, 0, 1.175):
        b.box("metal_white", (x, 0.86, 0), (0.05, 1.56, 0.09), 0.01)
    b.box("metal_white", (0, 1.62, 0), (2.36, 0.06, 0.07), 0.014)
    mats = ("cardboard", "plastic_red", "plastic_blue", "plastic_white", "plastic_yellow", "plastic_green")
    for i in range(4):
        y = 0.2 + i * 0.4
        b.box("metal_white", (0, y, 0), (2.36, 0.03, 0.86))
        for s in (-1, 1):
            b.box("metal_white", (0, y + 0.012, s * 0.432), (2.36, 0.05, 0.014), skip="+x -x")
        h = 0.16 if i == 3 else 0.24
        for s in (-1, 1):
            for k in range(5):
                if (k + i + s) % 4 == 0:
                    continue
                mat = mats[(k * 3 + i) % 6]
                x, y0 = -0.96 + k * 0.48, y + 0.015
                v = (k * 2 + i + (s > 0)) % 4
                if v == 0:          # cans
                    for dx, dz, dy in ((-0.15, 0.27, 0), (0.0, 0.26, 0), (0.15, 0.28, 0)):
                        b.tube(mat, (x + dx, y0 + dy, s * dz), (x + dx, y0 + dy + min(h, 0.17), s * dz), 0.07, sides=6, caps="b")
                elif v == 1:        # cereal boxes
                    for j, dx in enumerate((-0.13, 0.01, 0.14)):
                        b.box(mat if j != 1 else mats[(k * 3 + i + 3) % 6], (x + dx, y0 + h / 2 - j * 0.008, s * 0.26), (0.115, h - j * 0.016, 0.22),
                              rot=(0, (j - 1) * 5, 0), skip="-y")
                elif v == 2:        # bottles
                    for dx in (-0.14, 0.0, 0.14):
                        bottle(b, mat, "plastic_white" if mat != "plastic_white" else "plastic_blue", x + dx, y0, s * (0.28 - abs(dx) * 0.2), 0.066, h, 5)
                else:               # shipping carton with a smaller one on it
                    b.box(mat, (x, y0 + h * 0.3, s * 0.23), (0.37, h * 0.6, 0.3), skip="-y")
                    b.box(mats[(k + i) % 2 * 3], (x - 0.05, y0 + h * 0.78, s * 0.22), (0.22, h * 0.36, 0.2), rot=(0, 6, 0), skip="-y")


def checkout(m):
    b = m.body
    G = "plastic_grey"
    b.box("rubber", (0, 0.05, 0), (1.72, 0.1, 0.62), skip="-y")
    b.box(G, (0, 0.46, 0), (1.76, 0.74, 0.66), 0.014)
    for x in (-0.58, 0, 0.58):
        b.box(G, (x, 0.45, 0.335), (0.54, 0.6, 0.02), 0.008)
    b.box("rubber", (0, 0.77, 0), (1.79, 0.04, 0.695), 0.008)
    for s in (-1, 1):
        b.box(G, (0, 0.85, s * 0.3), (1.8, 0.12, 0.1), 0.02)
    for x, w in ((-0.85, 0.1), (0.65, 0.5)):
        b.box(G, (x, 0.85, 0), (w, 0.1, 0.56), 0.008)
    # Belt with its end rollers
    b.box("rubber", (-0.2, 0.885, 0), (1.16, 0.07, 0.5))
    for s in (-1, 1):
        b.tube("rubber", (-0.2 + s * 0.57, 0.885, -0.25), (-0.2 + s * 0.57, 0.885, 0.25), 0.035, sides=6)
    b.box(G, (-0.5, 0.94, 0.0), (0.05, 0.04, 0.46), 0.008)
    # Register: till, keypad, screen on a post, receipt printer
    b.box(G, (0.65, 0.97, 0.01), (0.4, 0.14, 0.36), 0.016)
    b.box(G, (0.65, 1.05, 0.06), (0.36, 0.06, 0.24), 0.012, rot=(14, 0, 0))
    for r in range(3):
        for c in range(4):
            b.box("rubber", (0.53 + c * 0.06, 1.082 - r * 0.0145, 0.03 + r * 0.058), (0.044, 0.02, 0.04), rot=(14, 0, 0), skip="-y")
    b.box("rubber", (0.65, 0.965, 0.192), (0.34, 0.03, 0.01), skip="-z")
    b.box(G, (0.65, 1.1, -0.11), (0.06, 0.12, 0.05))
    with b.at((0.65, 1.2, -0.1), (-15, 0, 0)):
        b.box(G, (0, 0, -0.012), (0.32, 0.19, 0.036), 0.01, skip="+z")
        screen(b, G, "screen_off", 0, 0, 0.006, 0.302, 0.172, 0.016, 0.006)
    b.box(G, (0.83, 1.0, -0.1), (0.08, 0.12, 0.14), 0.01)
    b.box(G, (0.18, 0.95, -0.3), (0.1, 0.08, 0.08), 0.01)


def diner_booth(m):
    b = m.body
    b.box("wood", (0, 0.742, 0), (1.2, 0.046, 0.75), 0.012)
    b.box("steel", (0, 0.735, 0), (1.216, 0.024, 0.766))
    b.tube("steel", (0, 0.02, 0), (0, 0.72, 0), 0.055, sides=8, caps="")
    b.tube("steel", (0, 0, 0), (0, 0.04, 0), 0.24, 0.18, 8)
    b.box("steel", (0, 0.705, 0), (0.6, 0.03, 0.4))
    for s in (-1, 1):
        b.box("steel", (0, 0.05, s * 0.78), (1.24, 0.1, 0.42))
        b.box("wood", (0, 0.24, s * 0.76), (1.3, 0.3, 0.5), 0.012)
        b.box("wood", (0, 0.56, s * 1.02), (1.3, 1.0, 0.07), 0.012)
        for k in range(2):
            b.box("fabric_red", (-0.325 + k * 0.65, 0.445, s * 0.735), (0.645, 0.13, 0.5), 0.04)
        for k in range(5):
            b.box("fabric_red", (-0.52 + k * 0.26, 0.74, s * 0.95), (0.258, 0.5, 0.11), 0.035)
        b.box("fabric_red", (0, 1.05, s * 0.985), (1.3, 0.14, 0.15), 0.04)
        b.box("steel", (0, 0.95, s * 1.056), (1.2, 0.03, 0.008))
    # Plate, cup and shakers
    b.tube("plastic_white", (0.3, 0.764, 0.05), (0.3, 0.79, 0.05), 0.07, 0.125, 8)
    b.tube("plastic_white", (-0.3, 0.764, -0.12), (-0.3, 0.85, -0.12), 0.035, 0.042, 6)
    for s in (-1, 1):
        b.tube("plastic_white", (s * 0.03 - 0.1, 0.764, 0.0), (s * 0.03 - 0.1, 0.83, 0.0), 0.024, 0.018, 6, caps="")
        b.tube("steel", (s * 0.03 - 0.1, 0.83, 0.0), (s * 0.03 - 0.1, 0.85, 0.0), 0.02, 0.014, 6)


def display_case(m):
    b = m.body
    b.box("polymer", (0, 0.04, 0), (1.5, 0.08, 0.5), skip="-y")
    b.box("wood_dark", (0, 0.43, 0), (1.56, 0.7, 0.56), 0.012)
    for x in (-0.53, 0, 0.53):
        b.box("wood_dark", (x, 0.43, 0.285), (0.48, 0.56, 0.028), 0.012)
    for s in (-1, 1):
        b.box("wood_dark", (s * 0.785, 0.43, 0), (0.025, 0.56, 0.44), 0.01)
    b.box("wood_dark", (0, 0.785, 0), (1.6, 0.05, 0.6), 0.014)
    b.box("wood_dark", (0, 0.814, 0), (1.5, 0.014, 0.5), skip="-y")
    # Glass on a brass frame
    for s in (-1, 1):
        for z in (-1, 1):
            b.box("brass", (s * 0.775, 0.945, z * 0.275), (0.026, 0.28, 0.026))
        b.box("brass", (0, 1.087, s * 0.275), (1.576, 0.026, 0.026))
        b.box("brass", (s * 0.775, 1.087, 0), (0.026, 0.026, 0.524))
    b.box("glass", (0, 0.947, 0), (1.54, 0.272, 0.54), skip="-y")
    # Watches on a stand, a necklace bust, a knife in its box
    with b.at((-0.45, 0.82, 0.04)):
        b.box("polymer", (0, 0.04, 0), (0.36, 0.08, 0.24), 0.02)
        for k in range(3):
            b.tube("chrome", (-0.1 + k * 0.1, 0.075, 0), (-0.1 + k * 0.1, 0.11, 0), 0.044, 0.036, 8)
            b.box("chrome", (-0.1 + k * 0.1, 0.084, 0), (0.034, 0.03, 0.2), skip="-y")
    b.box("polymer", (0.08, 0.9, -0.04), (0.16, 0.18, 0.05), 0.02, rot=(-12, 0, 0))
    b.box("brass", (0.08, 0.91, 0.0), (0.12, 0.14, 0.04), 0.008, rot=(-12, 0, 0))
    with b.at((0.5, 0.82, 0.02), (0, 12, 0)):
        b.box("polymer", (0, 0.025, 0), (0.36, 0.05, 0.16), 0.01)
        b.box("chrome", (-0.06, 0.056, 0), (0.22, 0.03, 0.06), skip="-y")
        b.box("brass", (0.1, 0.062, 0), (0.13, 0.036, 0.06), 0.008)


def cell_bars(m):
    b = m.body
    for i in range(16):
        x = -1.45 + i * 2.9 / 15
        b.tube("steel", (x, 0, 0), (x, 2.6, 0), 0.021, sides=6, caps="")
    for y, h in ((0.1, 0.08), (1.2, 0.07), (2.55, 0.09)):
        b.box("steel", (0, y, 0), (3.0, h, 0.06))
    for s in (-1, 1):
        b.box("steel", (s * 1.47, 1.3, 0), (0.05, 2.58, 0.05), skip="+y -y")
    # Lock box and the hinges of the gate leaf
    b.box("steel", (0.483, 1.2, 0), (0.17, 0.26, 0.064), 0.012)
    for y in (0.34, 2.3):
        b.tube("steel", (-0.677, y - 0.07, 0.0), (-0.677, y + 0.07, 0.0), 0.034, sides=6)


KINDS = {f.__name__: f for f in (
    med_cabinet, gurney, gurney_tipped, lab_bench, iv_stand, nurse_station, privacy_curtain, xray_unit, decon_shower, wheelchair, body_bag,
    medical_cart, patient_monitor, oxygen_rack, surgical_table, instrument_tray, pharma_fridge, sample_rack, biohazard_bin, store_shelf,
    checkout, diner_booth, display_case, cell_bars)}
