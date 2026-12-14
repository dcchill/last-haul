"""Metal storage: lockers, files, safes, racks and wall cabinets."""
import math
from mathutils import Vector as V, Matrix
from forge import geo, hardware as hw, parts as P
from forge.registry import prop
from forge.surface import painted, bare, plastic, paper, fabric

F = (0, -1, 0)


@prop("locker", views={"detail": dict(az=-20, el=8, fov=30, at=(-0.2, -0.25, 1.35), dist=1.5)})
def locker(a):
    """Three-bay staff locker: folded doors, pressed louvres, number plates and one bay left open."""
    a.mat("paint", painted("55666d", wear=0.6, rust=0.5, rough=0.48, dirt=0.65, splash=0.28))
    a.mat("inner", painted("66777d", wear=0.35, rust=0.4, rough=0.6, dirt=0.8))
    a.mat("towel", fabric("8f8a78", weave=0.004, wear=0.3, dirt=0.6, stain=0.8, fuzz=1.0))
    y0, y1 = -0.238, 0.25
    a.slab("darkmetal", -0.625, 0.625, y0 + 0.03, y1 - 0.01, 0, 0.075)
    w = 1.28 / 3
    for i in range(3):
        x0, x1 = -0.64 + i * w + 0.0006, -0.64 + (i + 1) * w - 0.0006
        n = f"Door{i + 1}"
        P.carcass(a, "paint", x0, x1, y0, y1, 0.07, 1.84, 0.0018, 0.022, inner="inner")
        a.slab("inner", x0 + 0.003, x1 - 0.003, y0 + 0.02, y1 - 0.003, 1.500, 1.502, 0)
        a.slab("inner", x0 + 0.003, x1 - 0.003, y0 + 0.02, y0 + 0.022, 1.478, 1.502, 0)
        a.bar("zinc", (x0 + 0.01, 0.05, 1.455), (x1 - 0.01, 0.05, 1.455), 0.003, 0.022)
        for k in range(3):
            hx = x0 + w * (0.25 + 0.25 * k)
            a.tube("zinc", [V((hx, 0.046, 1.458)), V((hx, 0.035, 1.43)), V((hx, 0.015, 1.415)), V((hx, 0.0, 1.425)), V((hx, -0.004, 1.44))], 0.0028, 6)
        d0, d1, z0, z1 = x0 + 0.005, x1 - 0.005, 0.078, 1.832
        c = P.door(a, n, "paint", d0, d1, z0, z1, y0 - 0.0185, 0.018, "L", 3, "paint", 0.0055, 0.065)
        f, R = P.fr((c.x, y0 - 0.0185, 0))
        for z in (1.60, 1.565, 1.53, 0.36, 0.325, 0.29):
            hw.louvre(a, "paint", f(0, z), 0.19, 0.026, 0.0075, F, "void", node=n)
        a.add(geo.plate(geo.rrect(0.062, 0.030, 0.004), 0.0012, r=0.0004), "alu", f(0, 1.70, 0.0006), R, node=n, texel=2.0)
        a.text(str(117 + i), f(0, 1.70, 0.0012), 0.017, "1a1b1c", "slab", mats=("alu",), wear=0.15, depth=0.004)
        for s in (-1, 1):
            a.bolt("steel", f(s * 0.026, 1.70, 0.0012), F, 0.002, "pan", False, node=n)
        # Recessed latch plate with a lift handle.
        g = f(w / 2 - 0.052, 1.02)
        a.add(geo.plate(geo.rrect(0.040, 0.125, 0.006), 0.002, [geo.rrect(0.027, 0.100, 0.004)], 0.0006), "zinc", g + V((0, -0.001, 0)), R, node=n)
        a.add(geo.plate(geo.rrect(0.028, 0.101, 0.004), 0.0008), "void", g + V((0, -0.0004, 0)), R, node=n)
        a.add(geo.rounded_box((0.019, 0.070, 0.006), 0.0018, 2), "zinc", g + V((0, -0.0040, -0.008)), R, node=n)
        a.slab("inner", d0 + 0.03, d1 - 0.03, y0 - 0.0006, y0 + 0.0006, z0 + 0.06, z1 - 0.06, 0, node=n, texel=0.6)
    # Left bay: what its last user never came back for.
    x = -0.42
    a.add(P.drape(*P.sheet_grid(0.26, 0.42, 14, 22, (x, 0.02, 1.52)), hard=[P.proxy((0.34, 0.30, 0.02), (x, 0.06, 1.492))], frames=40, stiff=6, thick=0.004), "towel", texel=0.7)
    P.can(a, "ivory", (x - 0.1, 0.1, 1.503), 0.04, 0.13)
    for s in (-1, 1):
        a.add(geo.Soft((0.10, 0.29, 0.085), 0.035, (0, 0, 0.01), seed=s + 2).mesh((8, 12, 5)), "black", (x + s * 0.07, 0.02, 0.118), (0, 0, s * 4))
        a.add(geo.Soft((0.095, 0.12, 0.20), 0.035, (0, 0, 0.0), seed=s + 5, lump=0.006).mesh((6, 6, 6)), "black", (x + s * 0.07, 0.10, 0.22), (-4, 0, s * 4))
    a.warn("KEEP EXIT CLEAR", ["Lockers are inspected monthly.", "Cut locks will not be replaced."], (0.43, y0 - 0.0186, 1.20), 0.12, word="NOTICE", tone="blue", symbol="x", node="Door3")


@prop("military_locker", views={"detail": dict(az=-25, el=12, fov=30, at=(0.0, -0.3, 1.35), dist=1.4)})
def military_locker(a):
    """Field wall locker in heavy sheet, welded corners, hasp and stencilled number."""
    a.mat("paint", painted("565a3e", wear=0.62, rust=0.55, rough=0.62, dirt=0.7, splash=0.3, texture=0.8))
    a.mat("inner", painted("6a6b4c", wear=0.4, rust=0.45, rough=0.7, dirt=0.8))
    a.mat("blanket", fabric("55523f", weave=0.005, wear=0.3, dirt=0.5, stain=0.3, fuzz=1.0))
    y0, y1 = -0.285, 0.295
    for x in (-0.27, 0.27):
        a.bar("paint", (x, y0 + 0.02, 0.03), (x, y1 - 0.02, 0.03), 0.06, 0.06, 0.004)
    P.carcass(a, "paint", -0.33, 0.33, y0, y1, 0.06, 1.90, 0.0028, 0.035, inner="inner")
    # Roof cap with a turned edge, riveted at the sides.
    a.slab("paint", -0.33, 0.33, y0 - 0.012, y1, 1.895, 1.93, 0.005, 2)
    for s in (-1, 1):
        for k in range(5):
            z = 0.25 + k * 0.38
            a.bar("paint", (s * 0.3295, y0 + 0.05, z), (s * 0.3295, y1 - 0.05, z), 0.004, 0.030, 0.0018)
    for z in (1.50, 0.62):
        a.slab("inner", -0.325, 0.325, y0 + 0.03, y1 - 0.004, z, z + 0.003, 0)
        a.slab("inner", -0.325, 0.325, y0 + 0.03, y0 + 0.033, z - 0.025, z + 0.003, 0)
    a.rod("zinc", (-0.326, 0.02, 1.42), (0.326, 0.02, 1.42), 0.011)
    for k, x in enumerate((-0.14, -0.06, 0.10)):
        a.tube("zinc", geo.spline([(x, 0.02, 1.434), (x, 0.006, 1.428), (x, 0.008, 1.41), (x, 0.02, 1.395), (x, 0.02, 1.38)], 4), 0.002, 6)
        a.tube("zinc", geo.fillet([(x, -0.17, 1.30), (x, 0.02, 1.38), (x, 0.21, 1.30)], 0.02, 4), 0.0022, 6)
        if k < 2:
            a.add(geo.Soft((0.055, 0.40, 0.62), 0.022, (0.006, 0, 0), lump=0.010, seed=k + 3, gather=0.006).mesh((4, 12, 16)), "blanket", (x, 0.02, 1.015), (0, 0, 3 - k * 5))
    a.add(geo.Soft((0.46, 0.34, 0.12), 0.05, (0.004, 0.01, 0.004), lump=0.006, seed=9, gather=0.004).mesh((12, 10, 5)), "blanket", (0.02, 0.05, 1.565))
    P.door(a, "Door", "paint", -0.296, 0.296, 0.098, 1.860, y0 - 0.024, 0.024, "L", 3, "darkmetal", 0.008, 0.11)
    n, f, R = "Door", *P.fr((0, y0 - 0.024, 0))
    for z in (1.18, 0.70):
        a.add(geo.plate(geo.rrect(0.46, 0.36 if z > 1 else 0.44, 0.02), 0.006, r=0.0028, seg=2), "paint", f(0, z, 0.0024), R, node=n)
    for k in range(4):
        hw.louvre(a, "paint", f(0, 1.70 - k * 0.05), 0.30, 0.036, 0.012, F, "void", node=n)
        hw.louvre(a, "paint", f(0, 0.36 - k * 0.05), 0.30, 0.036, 0.012, F, "void", node=n)
    a.add(geo.plate(geo.rrect(0.07, 0.15, 0.006), 0.004, r=0.001), "darkmetal", f(0.235, 0.96, 0.002), R, node=n)
    P.d_pull(a, "darkmetal", f(0.235, 0.96, 0.004), 0.10, 0.026, 0.006, vertical=True, node=n)
    a.add(geo.plate(geo.rrect(0.10, 0.038, 0.006), 0.003, [geo.rrect(0.026, 0.008, 0.003, at=(0.028, 0))], 0.0008), "zinc", f(0.255, 1.12, 0.0015), R, node=n)
    a.add(geo.sweep([V((0, 0, 0)), V((0, 0, 0.018))], geo.rrect(0.018, 0.005, 0.002, 2)), "zinc", f(0.283, 1.12, 0.002), R, node=n)
    # Brass padlock hanging in the staple.
    a.add(geo.rounded_box((0.040, 0.034, 0.016), 0.004, 2), "brass", f(0.283, 1.075, 0.016), R, node=n)
    a.tube("chrome", geo.fillet([f(0.270, 1.088, 0.016), f(0.270, 1.125, 0.016), f(0.296, 1.125, 0.016), f(0.296, 1.088, 0.016)], 0.012, 5), 0.0032, 8, node=n)
    a.text("A-14", f(-0.10, 1.50, 0.0), 0.075, "c9c4ac", "slab", mats=("paint",), wear=0.40, depth=0.03)
    a.text("QM STORES", f(-0.02, 0.90, 0.0), 0.032, "c9c4ac", "slab", mats=("paint",), wear=0.43, depth=0.03)
    P.card_frame(a, f(-0.18, 1.395, 0.0), 0.08, 0.036, node=n, line="31")


@prop("filing_cabinet", views={"open": dict(az=-25, el=30, fov=32)})
def filing_cabinet(a):
    """Four-drawer office file with bow pulls, card frames, thumb latches and abandoned folders."""
    a.mat("paint", painted("6b7060", wear=0.5, rust=0.4, rough=0.45, dirt=0.6, splash=0.22))
    a.mat("inner", painted("5c6053", wear=0.3, rust=0.35, rough=0.6, dirt=0.7))
    a.mat("folder", paper("b89d63", 0.85, 0.5))
    a.mat("folder2", paper("8b9377", 0.85, 0.5))
    y0, y1 = -0.284, 0.31
    a.slab("darkmetal", -0.222, 0.222, y0 + 0.02, y1 - 0.004, 0, 0.05)
    P.carcass(a, "paint", -0.235, 0.235, y0, y1, 0.045, 1.32, 0.0018, 0.016, inner="inner")
    a.slab("paint", -0.235, 0.235, y0 - 0.018, y1, 1.306, 1.32, 0.004, 2)
    h = 0.304
    for i in range(4):
        z1 = 1.296 - i * (h + 0.0065)
        z0 = z1 - h
        n = f"Drawer{i + 1}"
        a.slab("inner", -0.22, 0.22, y0 + 0.004, y1 - 0.01, z0 - 0.006, z0 - 0.003, 0, texel=0.5)
        P.drawer(a, n, "paint", -0.228, 0.228, z0, z1, y0 - 0.0185, 0.555, 0.018, 0.004, "inner", side=0.58, r=0.004, corner=0.005)
        f, R = P.fr((0, y0 - 0.0185, (z0 + z1) / 2))
        P.strap_pull(a, "chrome", f(0, 0.035), 0.105, 0.020, 0.024, node=n)
        P.card_frame(a, f(0, 0.098), 0.078, 0.036, node=n, line=str(i + 4))
        a.add(geo.rounded_box((0.016, 0.030, 0.008), 0.002, 2), "chrome", f(0.085, 0.030, 0.003), R, node=n)
        # Hanging folders, uneven and half emptied.
        g = a.rng
        y = y0 + 0.02
        k = 0
        while y < y0 + 0.50:
            th = g.uniform(0.003, 0.016)
            if g.random() < 0.86:
                hh = h * g.uniform(0.60, 0.72)
                a.add(geo.rounded_box((0.405, th, hh), 0.0006, 1), "folder" if g.random() < 0.7 else "folder2", (g.uniform(-0.004, 0.004), y + th / 2, z0 + 0.028 + hh / 2), (g.uniform(-7, 4), 0, 0), node=n, texel=0.8)
                a.add(geo.rounded_box((0.055, 0.0012, 0.014), 0), "paper", (-0.15 + (k % 5) * 0.075, y + th / 2, z0 + 0.028 + hh + 0.006), (g.uniform(-7, 4), 0, 0), node=n, texel=1.2)
                k += 1
            y += th + g.uniform(0.001, 0.02)
    P.lock(a, (0.195, y0 - 0.018, 1.278), 0.0075, node="Drawer1")
    a.text("PERSONNEL  K-R", (0, y0 - 0.0186, 1.04), 0.016, "cfc9b4", mats=("paint",), wear=0.2)


@prop("shelf_metal", views={"detail": dict(az=-30, el=10, fov=34, at=(-0.5, -0.2, 1.4), dist=1.6)})
def shelf_metal(a):
    """Bolted slotted-angle racking with galvanised decks, corner gussets and a few goods left."""
    a.mat("post", painted("565b5d", wear=0.5, rust=0.5, rough=0.5, dirt=0.6, splash=0.3))
    a.mat("deck", bare("8d908e", 0.5, rust=0.35, dirt=0.6, brushed=0.2))
    for sx in (-1, 1):
        for sy in (-1, 1):
            sec = [(-sx * x, -sy * y) for x, y in hw.angle_iron(0.045, 0.045, 0.0028)]
            if sx * sy < 0:
                sec = sec[::-1]
            ob = geo.sweep([(0, 0, 0.006), (0, 0, 2.0)], [(-y, x) for x, y in sec], up=(1, 0, 0))
            a.add(ob, "post", (sx * 0.967, sy * 0.297, 0))
            a.slab("black", sx * 0.965 - (0.05 if sx > 0 else 0.004), sx * 0.965 + (0.004 if sx > 0 else 0.05), sy * 0.296 - (0.05 if sy > 0 else 0.004), sy * 0.296 + (0.004 if sy > 0 else 0.05), 0, 0.012, 0.002)
            for k in range(26):
                z = 0.08 + k * 0.075
                a.add(geo.plate(geo.rrect(0.009, 0.024, 0.0044, 3), 0.0005), "void", (sx * (0.965 - 0.026), sy * 0.2972, z), geo.aim((0, sy, 0)), texel=0.5)
    zs = (0.11, 0.58, 1.05, 1.52, 1.955)
    for j, z in enumerate(zs):
        a.slab("deck", -0.96, 0.96, -0.286, 0.286, z, z + 0.0016, 0, texel=0.8)
        for s in (-1, 1):
            a.slab("deck", -0.962, 0.962, s * 0.2885 - 0.0012, s * 0.2885 + 0.0012, z - 0.034, z + 0.0016, 0.0006)
            a.slab("deck", -0.962, 0.962, min(s * 0.276, s * 0.288), max(s * 0.276, s * 0.288), z - 0.034, z - 0.032, 0)
            a.slab("deck", s * 0.9605 - 0.001, s * 0.9605 + 0.001, -0.288, 0.288, z - 0.034, z + 0.0016, 0)
            for sx in (-1, 1):
                for dz in (-0.010, -0.025):
                    a.bolt("steel", (sx * (0.965 - 0.026), s * 0.2965, z + dz), (0, s, 0), 0.0045, "pan", False)
        a.slab("deck", -0.94, 0.94, -0.02, 0.02, z - 0.022, z - 0.0005, 0.002, texel=0.5)
    for s in (-1, 1):
        a.bar("post", (s * 0.94, 0.2955, 0.08), (-s * 0.94, 0.2955, 1.92), 0.0022, 0.020, 0.0004)
    for sx in (-1, 1):
        a.bar("post", (sx * 0.9655, -0.27, 0.15), (sx * 0.9655, 0.27, 0.95), 0.0022, 0.020, 0.0004)
        a.bar("post", (sx * 0.9655, 0.27, 1.05), (sx * 0.9655, -0.27, 1.88), 0.0022, 0.020, 0.0004)
    P.carton(a, (0.42, 0.36, 0.30), (-0.62, 0.02, zs[1] + 0.002), 4, "FILTERS  12 EA")
    P.carton(a, (0.34, 0.30, 0.22), (-0.16, 0.04, zs[1] + 0.002), -9, "GASKET SET")
    P.carton(a, (0.46, 0.38, 0.26), (0.55, 0.0, zs[0] + 0.002), -3, "FRAGILE")
    P.carton(a, (0.38, 0.32, 0.28), (0.46, 0.02, zs[2] + 0.002), 7, "LOT 7731")
    P.carton(a, (0.30, 0.26, 0.12), (0.49, 0.02, zs[2] + 0.292), -12)
    P.carton(a, (0.40, 0.34, 0.24), (-0.5, 0.0, zs[3] + 0.002), 2, "SITE 04 STORES")
    for k, (x, y) in enumerate(((-0.02, -0.12), (0.07, -0.05), (-0.06, 0.05), (0.14, 0.08))):
        P.can(a, ("red", "blue", "gray", "green")[k], (x, y, zs[2] + 0.0017), 0.052, 0.135)
    a.lathe("gray", [(0, 0), (0.115, 0), (0.13, 0.25), (0.137, 0.252), (0.137, 0.262), (0.128, 0.262), (0.118, 0.02), (0, 0.02)], (-0.55, -0.02, zs[2] + 0.002), n=28)


@prop("gun_safe", views={"detail": dict(az=-10, el=8, fov=30, at=(0.05, -0.3, 0.85), dist=1.2)})
def gun_safe(a):
    """Heavy long-gun safe: thick plate door, spoked handle, combination dial, felt-lined rack."""
    a.mat("paint", painted("26292a", wear=0.35, rust=0.35, rough=0.36, dirt=0.55, splash=0.2, texture=0.9))
    a.mat("felt", fabric("3a2a26", weave=0.0016, wear=0.3, dirt=0.4, stain=0.2, fuzz=1.0))
    a.mat("pin", painted("a08a4a", wear=0.2, rust=0.0, rough=0.4, dirt=0.3))
    y0, y1, t = -0.276, 0.30, 0.045
    for x in (-0.27, 0.27):
        for y in (y0 + 0.07, y1 - 0.07):
            a.cyl("black", 0.035, 0.022, (x, y, 0.011), n=20)
    for x0, x1 in ((-0.35, -0.35 + t), (0.35 - t, 0.35)):
        a.slab("paint", x0, x1, y0, y1, 0.02, 1.5, 0.010, 3)
    a.slab("paint", -0.35 + t * 0.5, 0.35 - t * 0.5, y0, y1, 1.5 - t, 1.5, 0.010, 3)
    a.slab("paint", -0.35 + t * 0.5, 0.35 - t * 0.5, y0, y1, 0.02, 0.02 + t, 0.010, 3)
    a.slab("felt", -0.31, 0.31, y1 - 0.05, y1 - 0.04, 0.06, 1.46, 0, texel=0.7)
    for s in (-1, 1):
        a.slab("felt", min(s * 0.3045, s * 0.300), max(s * 0.3045, s * 0.300), y0 + 0.07, y1 - 0.04, 0.066, 1.452, 0, texel=0.7)
    a.slab("paint", -0.31, 0.31, y1 - 0.004, y1, 0.06, 1.46, 0)
    a.slab("felt", -0.30, 0.30, y0 + 0.07, y1 - 0.04, 0.065, 0.085, 0.004, texel=0.7)
    a.slab("felt", -0.30, 0.30, y0 + 0.10, y1 - 0.04, 1.14, 1.165, 0.005, texel=0.7)
    rack = [(-0.295, -0.04), (0.295, -0.04), (0.295, 0.04)]
    for k in range(5, -1, -1):
        cx = -0.24 + k * 0.096
        rack += [(cx + 0.024, 0.04), (cx + 0.021, 0.004), (cx, -0.012), (cx - 0.021, 0.004), (cx - 0.024, 0.04)]
    rack += [(-0.295, 0.04)]
    a.add(geo.plate(rack, 0.03, r=0.004), "felt", (0, 0.13, 0.80), geo.aim((0, 0, 1), (0, -1, 0)))
    for x in (-0.18, 0.11):
        P.carton(a, (0.17, 0.16, 0.10), (x, 0.06, 1.166), 8 if x < 0 else -5, "5.45 x 39")
    d = "Door"
    P.leaf(a, "paint", -0.301, 0.301, 0.069, 1.451, y0 - 0.008, 0.055, d, 0.006, 0.006, 3)
    P.leaf(a, "paint", -0.283, 0.283, 0.087, 1.433, y0 + 0.046, 0.030, d, 0.003, 0.004)
    P.pivot(a, d, -0.301, y0 - 0.008)
    for z in (0.30, 1.22):
        a.cyl("paint", 0.016, 0.11, (-0.310, y0 - 0.008, z), n=18, node=d)
        a.lathe("chrome", [(0, 0), (0.016, 0), (0.013, 0.006), (0, 0.008)], (-0.310, y0 - 0.008, z + 0.055), n=18, node=d)
    for z in (0.28, 0.52, 0.76, 1.00, 1.24):
        a.cyl("chrome", 0.014, 0.05, (0.287, y0 + 0.061, z), (1, 0, 0), 18, node=d)
    for z in (0.22, 1.30):
        a.add(geo.plate(geo.rrect(0.50, 0.005, 0.002), 0.0012), "pin", (0, y0 - 0.0086, z), geo.aim(F), node=d)
    for x in (-0.25, 0.25):
        a.add(geo.plate(geo.rrect(0.005, 1.085, 0.002), 0.0012), "pin", (x, y0 - 0.0086, 0.76), geo.aim(F), node=d)
    f, R = P.fr((0.02, y0 - 0.008, 0.80))
    a.lathe("chrome", [(0, 0), (0.048, 0), (0.048, 0.004), (0.030, 0.010), (0.022, 0.030), (0.024, 0.044), (0.018, 0.050), (0, 0.051)], f(0, 0), F, 28, node=d)
    for k in range(3):
        g = math.radians(20 + 120 * k)
        p, q = f(0.02 * math.cos(g), 0.02 * math.sin(g), 0.038), f(0.125 * math.cos(g), 0.125 * math.sin(g), 0.044)
        a.rod("chrome", p, q, 0.0075, 14, node=d)
        a.lathe("black", [(0, -0.016), (0.012, -0.010), (0.0155, 0.004), (0.012, 0.016), (0, 0.019)], q, q - p, 16, 60, node=d)
    c = f(0, 0.21)
    a.lathe("black", [(0, 0), (0.052, 0), (0.052, 0.006), (0.047, 0.010), (0, 0.010)], c, F, 36, node=d)
    ops = [["disc", 50, 50, 50, "17181a"]]
    ops += [["line", [[50 + 47 * math.sin(i * math.pi / 50), 50 - 47 * math.cos(i * math.pi / 50)], [50 + (40 if i % 10 else 34) * math.sin(i * math.pi / 50), 50 - (40 if i % 10 else 34) * math.cos(i * math.pi / 50)]], "dcd8c8", 0.8] for i in range(0, 100, 2)]
    ops += [["text", 50 + 27 * math.sin(i * math.pi / 5), 50 - 27 * math.cos(i * math.pi / 5), str(i * 10), 8, "dcd8c8", "cond", "mm"] for i in range(10)]
    a.sheet(100, 100, ops, c + V((0, -0.0100, 0)), (0.086, 0.086), thick=0.0008, r=0.043, node=d)
    P.knob(a, "chrome", c + V((0, -0.0108, 0)), 0.018, 0.020, node=d)
    a.sheet(120, 34, [["text", 60, 12, "ARDENT", 15, "b99c4c", "slab", "mm", 1.5], ["text", 60, 26, "FIRE RATED  60 MIN", 6, "b99c4c", "cond", "mm", 0.6]], (0.02, y0 - 0.0082, 1.17), part=False, mats=("paint",), wear=0.2)


@prop("wall_safe", views={"detail": dict(az=-30, el=14, fov=30, at=(0.05, -0.2, 0.28), dist=0.95)}, floor=False)
def wall_safe(a):
    """Small office safe on a wall bracket, keypad dead, door plate chewed around the lock."""
    a.mat("paint", painted("5c6163", wear=0.5, rust=0.35, rough=0.5, dirt=0.55, texture=1.0))
    a.mat("inner", painted("3c4042", wear=0.2, rust=0.2, rough=0.7, dirt=0.5))
    z0, z1, y0 = -0.03, 0.53, -0.198
    t = 0.022
    a.slab("darkmetal", -0.24, 0.24, -0.012, 0, z0 + 0.02, z1 - 0.02, 0.002)
    for x0, x1 in ((-0.26, -0.26 + t), (0.26 - t, 0.26)):
        a.slab("paint", x0, x1, y0, -0.006, z0, z1, 0.006, 3)
    for b0, b1 in ((z0, z0 + t), (z1 - t, z1)):
        a.slab("paint", -0.25, 0.25, y0, -0.006, b0, b1, 0.006, 3)
    a.slab("inner", -0.24, 0.24, -0.022, -0.010, z0 + 0.01, z1 - 0.01, 0)
    a.slab("inner", -0.238, 0.238, -0.17, -0.02, 0.24, 0.246, 0.001)
    P.paper_stack(a, (-0.05, -0.095, 0.246), 0.12, 0.10, 0.012, 80, 2, 1)
    P.carton(a, (0.13, 0.09, 0.05), (0.06, -0.09, z0 + t), 6)
    d = "Door"
    P.leaf(a, "paint", -0.2365, 0.2365, z0 + 0.0235, z1 - 0.0235, y0 - 0.010, 0.034, d, 0.005, 0.005, 3)
    P.leaf(a, "inner", -0.222, 0.222, z0 + 0.038, z1 - 0.038, y0 + 0.024, 0.012, d, 0.002)
    P.pivot(a, d, -0.2365, y0 - 0.010)
    for z in (0.06, 0.44):
        a.cyl("paint", 0.010, 0.06, (-0.243, y0 - 0.010, z), n=16, node=d)
    for z in (0.12, 0.25, 0.38):
        a.cyl("chrome", 0.010, 0.04, (0.226, y0 + 0.016, z), (1, 0, 0), 16, node=d)
    f, R = P.fr((0, y0 - 0.010, 0.25))
    a.add(geo.plate(geo.rrect(0.10, 0.15, 0.012), 0.012, r=0.004, seg=2), "black", f(-0.04, 0.09, 0.006), R, node=d)
    a.add(geo.plate(geo.rrect(0.078, 0.026, 0.003), 0.001), "screen", f(-0.04, 0.142, 0.0125), R, node=d)
    for r in range(4):
        for c in range(3):
            a.add(geo.rounded_box((0.019, 0.015, 0.005), 0.0015, 2), "gray", f(-0.064 + c * 0.024, 0.112 - r * 0.021, 0.0135), R, node=d, texel=2.0)
            a.text("123456789C0E"[r * 3 + c], f(-0.064 + c * 0.024, 0.112 - r * 0.021, 0.016), 0.0085, "e2decf", "sans", mats=("gray",), wear=0.12, depth=0.003)
    a.lathe("chrome", [(0, 0), (0.030, 0), (0.030, 0.003), (0.020, 0.008), (0.015, 0.026), (0, 0.026)], f(0.11, 0.0), F, 26, node=d)
    q = R @ Matrix.Rotation(math.radians(-24), 3, "Z")
    a.add(geo.Soft((0.115, 0.022, 0.016), 0.0075, (0, 0.001, 0.001)).mesh((10, 4, 4)), "chrome", f(0.11, 0.0, 0.034) + q @ V((-0.030, 0, 0)), q, node=d)
    P.lock(a, f(0.11, 0.13), 0.011, node=d)
    # Pry marks where someone tried the edge.
    for k in range(4):
        a.add(geo.rounded_box((0.020, 0.004, 0.0016), 0.0006, 1), "steel", f(0.222, 0.03 - k * 0.016, 0.0002), R @ Matrix.Rotation(math.radians(12 * k - 20), 3, "Z"), node=d)
    a.tag("ARDENT SECURITY", [["MODEL", "W-30"], ["CLASS", "S2"], ["SERIAL", "88-1147"]], f(-0.135, -0.165, 0), 0.07, node=d)


@prop("first_aid_cabinet", views={"open": dict(az=-10, el=14)}, floor=False)
def first_aid_cabinet(a):
    """White enamelled first-aid cabinet, half stocked."""
    a.mat("paint", painted("c3c1b4", wear=0.4, rust=0.45, rough=0.36, dirt=0.55, texture=0.4))
    a.mat("inner", painted("b9b7aa", wear=0.2, rust=0.3, rough=0.5, dirt=0.6))
    y0 = -0.150
    P.carcass(a, "paint", -0.232, 0.231, y0, 0, 0, 0.56, 0.0018, 0.014, inner="inner")
    for z in (0.19, 0.365):
        a.slab("inner", -0.23, 0.229, y0 + 0.012, -0.002, z, z + 0.002, 0)
        a.slab("inner", -0.23, 0.229, y0 + 0.012, y0 + 0.014, z, z + 0.016, 0)
    for k, (x, m, lab, z, h) in enumerate(((-0.17, "bottle", "cbbf98", 0.192, 0.11), (-0.115, "bottle", "cbbf98", 0.192, 0.095), (-0.06, "white", "9db3a0", 0.192, 0.12), (0.12, "white", "c99c8c", 0.367, 0.10))):
        P.bottle(a, m, (x, -0.06 - 0.01 * (k % 2), z), 0.022, h, 0.55, label=lab, n=16)
    for x, y, z, r, l, ax in ((0.04, -0.07, 0.222, 0.030, 0.075, (0, 1, 0)), (0.11, -0.06, 0.216, 0.024, 0.06, (0, 1, 0)), (0.07, -0.07, 0.264, 0.022, 0.07, (1, 0.6, 0)), (-0.14, -0.07, 0.395, 0.028, 0.08, (0, 1, 0))):
        a.cyl("paper", r, l, (x, y, z), ax, 18, 0.003)
    P.carton(a, (0.12, 0.07, 0.055), (-0.02, -0.075, 0.367), 5, "GAUZE")
    P.carton(a, (0.16, 0.09, 0.06), (-0.12, -0.075, 0.003), -4, "BURN DRESSING")
    P.carton(a, (0.13, 0.08, 0.09), (0.08, -0.07, 0.003), 9, "GLOVES  M")
    a.add(geo.rounded_box((0.10, 0.010, 0.10), 0.003, 2), "green", (0.17, -0.03, 0.06), (-12, 0, 0))
    d = "Door"
    P.door(a, d, "paint", -0.230, 0.229, 0.003, 0.557, y0 - 0.0165, 0.016, "L", 2, "zinc", 0.005, 0.05, corner=0.008, r=0.004)
    f, R = P.fr((0, y0 - 0.0165, 0.28))
    a.sheet(100, 100, [["disc", 50, 50, 50, "2c5a3c"], ["cross", 50, 50, 62, 20, "d8d5c6"]], f(0, 0.055, 0), (0.17, 0.17), part=False, mats=("paint",), wear=0.24)
    a.text("FIRST AID", f(0, -0.085, 0), 0.034, "2c5a3c", "sans", mats=("paint",), wear=0.24)
    a.text("SEAL BROKEN = RESTOCK", f(0, -0.135, 0), 0.010, "2c5a3c", "cond", mats=("paint",), wear=0.2)
    P.lock(a, f(0.197, 0.02), 0.008, node=d)
    P.knob(a, "chrome", f(0.197, -0.02), 0.009, 0.0105, node=d)
    a.slab("inner", -0.21, 0.21, y0 - 0.0006, y0, 0.03, 0.53, 0, node=d, texel=0.7)
    a.sheet(148, 210, [["box", 4, 4, 140, 22, "2c5a3c"], ["text", 74, 15, "IN AN EMERGENCY", 11, "dcd8c8", "cond", "mm", 0.6], ["rows", 10, 40, 128, 14, 11, "77736a", 0.5], ["scrawl", 12, 38, 100, 4, 11, "29324e", 4]], (0.03, y0 + 0.0002, 0.30), (0.12, 0.17), (0, 1, 0), node=d, bg="cfc9b4")


@prop("med_cabinet", views={"detail": dict(az=-25, el=12, fov=34, at=(0.0, -0.2, 1.45), dist=1.7)})
def med_cabinet(a):
    """Two-metre dispensary cabinet: glazed upper doors, steel base, picked-over drug stock."""
    a.mat("paint", painted("b9beb6", wear=0.4, rust=0.45, rough=0.34, dirt=0.6, splash=0.25, texture=0.4))
    a.mat("inner", painted("a9afa7", wear=0.2, rust=0.3, rough=0.5, dirt=0.65))
    y0, y1 = -0.198, 0.225
    a.slab("darkmetal", -0.43, 0.43, y0 + 0.03, y1 - 0.01, 0, 0.08)
    P.carcass(a, "paint", -0.45, 0.45, y0, y1, 0.075, 0.90, 0.0018, 0.020, inner="inner")
    P.carcass(a, "paint", -0.45, 0.45, y0, y1, 0.90, 2.0, 0.0018, 0.020, inner="inner")
    a.slab("paint", -0.45, 0.45, y0 - 0.012, y1, 0.892, 0.908, 0.003, 2)
    for z in (1.17, 1.44, 1.71):
        a.slab("inner", -0.446, 0.446, y0 + 0.03, y1 - 0.004, z, z + 0.002, 0)
        a.slab("inner", -0.446, 0.446, y0 + 0.03, y0 + 0.032, z - 0.02, z + 0.002, 0)
    a.slab("inner", -0.446, 0.446, y0 + 0.03, y1 - 0.004, 0.48, 0.482, 0)
    g = a.rng
    for z in (0.911, 1.172, 1.442, 1.712):
        x = -0.40 + g.uniform(0, 0.08)
        while x < 0.40:
            k = g.random()
            y = g.uniform(-0.08, 0.10)
            if k < 0.42:
                h = g.uniform(0.09, 0.17)
                P.bottle(a, g.choice(("bottle", "bottle", "white")), (x, y, z), h * 0.21, h, g.choice((0.45, 0.62)), label=g.choice(("cbbf98", "9db3a0", "b9b7ae", "c99c8c")), n=14)
                x += h * 0.46
            elif k < 0.72:
                w = g.uniform(0.06, 0.13)
                P.carton(a, (w, g.uniform(0.06, 0.12), g.uniform(0.04, 0.11)), (x + w / 2 - 0.02, y, z), g.uniform(-12, 12), g.choice((None, "AMOXIL", "SALINE", "GAUZE", "IBU 400")), mat=g.choice(("ivory", "card", "white")), tape=False)
                x += w
            x += g.uniform(0.02, 0.14)
    for x0, x1, zz, hh in ((-0.40, -0.06, 0.077, 0.24), (0.05, 0.38, 0.077, 0.2), (-0.3, 0.05, 0.483, 0.22)):
        P.carton(a, (x1 - x0, 0.30, hh), ((x0 + x1) / 2, 0.02, zz), g.uniform(-5, 5), g.choice(("IV SETS", "LINEN", "SYRINGE 10ML")))
    for s, side, x0, x1 in ((-1, "L", -0.444, -0.0015), (1, "R", 0.0015, 0.444)):
        low, top = ("DoorLowL", "DoorTopL") if s < 0 else ("DoorLowR", "DoorTopR")
        P.door(a, low, "paint", x0, x1, 0.083, 0.886, y0 - 0.0175, 0.017, side, 2, "paint", 0.0055, 0.06, r=0.0035, corner=0.004)
        a.slab("inner", x0 + 0.03, x1 - 0.03, y0 - 0.0006, y0 + 0.0004, 0.12, 0.85, 0, node=low, texel=0.6)
        w, h = x1 - x0, 1.99 - 0.914
        c = V(((x0 + x1) / 2, y0 - 0.009, 0.914 + h / 2))
        a.add(geo.plate(geo.rrect(w, h, 0.004), 0.017, [geo.rrect(w - 0.10, h - 0.10, 0.006)], 0.003, 2), "paint", c, geo.aim(F), node=top)
        a.add(geo.plate(geo.rrect(w - 0.10, h - 0.10, 0.002), 0.004), "pane_dirty", c, geo.aim(F), node=top)
        a.add(geo.plate(geo.rrect(w - 0.088, h - 0.088, 0.006), 0.005, [geo.rrect(w - 0.108, h - 0.108, 0.006)], 0.001), "rubber", c + V((0, -0.0075, 0)), geo.aim(F), node=top, texel=0.7)
        P.pivot(a, top, x0 if s < 0 else x1, y0 - 0.0175, 0.914)
        for z in (1.04, 1.45, 1.86):
            hw.hinge(a, "paint", (x0 if s < 0 else x1, y0 - 0.0145, z), F, (0, 0, 1), 0.06, 0.0055)
        for n, z in ((low, 0.76), (top, 1.28)):
            P.d_pull(a, "chrome", (s * 0.026, y0 - 0.0175, z), 0.09, 0.0145, 0.0035, vertical=True, node=n)
    P.lock(a, (0.026, y0 - 0.0175, 0.68), 0.007, node="DoorLowR")
    P.lock(a, (0.026, y0 - 0.0175, 1.20), 0.007, node="DoorTopR")
    a.sheet(100, 100, [["cross", 50, 50, 92, 30, "8e2a22"]], (0.22, y0 - 0.0176, 0.60), (0.15, 0.15), part=False, mats=("paint",), wear=0.26)
    a.warn("CONTROLLED STOCK", ["Two signatures required.", "Log every withdrawal."], (-0.22, y0 - 0.0176, 0.62), 0.14, word="PHARMACY", tone="blue", symbol="x", node="DoorLowL")


@prop("electrical_box", floor=False, views={"open": dict(az=-12, el=10)})
def electrical_box(a):
    """Surface-mounted distribution board: breakers, busbars, glanded conduits, scorched way."""
    a.mat("paint", painted("7b807d", wear=0.5, rust=0.55, rough=0.52, dirt=0.6, texture=0.8))
    a.mat("inner", painted("8f948f", wear=0.2, rust=0.3, rough=0.6, dirt=0.6))
    a.mat("pale", plastic("b5b0a0", 0.5, wear=0.2, dirt=0.45))
    y0, x0, x1, z0, z1 = -0.245, -0.31, 0.31, 0.06, 0.76
    P.carcass(a, "paint", x0, x1, y0, -0.006, z0, z1, 0.002, 0.024, inner="inner")
    for s in (-1, 1):
        for z in (0.14, 0.68):
            a.slab("zinc", min(s * 0.285, s * 0.33), max(s * 0.285, s * 0.33), -0.006, 0, z - 0.018, z + 0.018, 0.001)
            a.bolt("steel", (s * 0.321, -0.006, z), F, 0.006)
    for x, r in ((-0.2, 0.016), (-0.1, 0.016), (0.06, 0.022), (0.19, 0.016)):
        a.lathe("zinc", [(0, 0), (r * 1.7, 0), (r * 1.7, 0.008), (r * 1.2, 0.010), (r * 1.2, 0.018), (0, 0.018)], (x, -0.11, z1), (0, 0, 1), 8, 20)
        a.cyl("zinc", r, 0.827 - z1, (x, -0.11, (z1 + 0.827) / 2), n=16)
    for x, r in ((-0.16, 0.022), (0.12, 0.022)):
        a.lathe("zinc", [(0, 0), (r * 1.6, 0), (r * 1.6, 0.008), (r * 1.2, 0.018), (0, 0.018)], (x, -0.11, z0), (0, 0, -1), 8, 20)
        a.cyl("zinc", r, z0, (x, -0.11, z0 / 2), n=16)
    # Dead front with two rows of breakers.
    f, R = P.fr((0, -0.15, 0.41))
    a.add(geo.plate(geo.rrect(0.60, 0.68, 0.003), 0.002, [geo.rrect(0.46, 0.082, 0.004, at=(0, 0.17)), geo.rrect(0.46, 0.082, 0.004, at=(0, -0.02))], 0.0005), "inner", f(0, 0), R)
    for row, y in enumerate((0.17, -0.02)):
        for k in range(12):
            x = -0.205 + k * 0.0373
            if row and k in (4, 9):
                a.add(geo.rounded_box((0.034, 0.078, 0.002), 0), "void", f(x, y, -0.012), R)
                continue
            a.add(geo.rounded_box((0.0355, 0.079, 0.022), 0.0015, 1), "pale" if (k + row) % 5 else "black", f(x, y, -0.004), R, texel=1.4)
            on = (k * 7 + row * 3) % 4
            a.add(geo.rounded_box((0.014, 0.020, 0.016), 0.002, 1), "black" if k % 6 else "red", f(x, y + (0.006 if on else -0.006), 0.010), R @ Matrix.Rotation(math.radians(-22 if on else 22), 3, "X"), texel=1.4)
            a.text("%d" % (row * 12 + k + 1), f(x, y - 0.052, 0.001), 0.011, "26282a", mats=("inner",), wear=0.1)
    a.add(geo.rounded_box((0.16, 0.10, 0.05), 0.004, 2), "black", f(0, -0.18, 0.012), R)
    a.add(geo.rounded_box((0.028, 0.055, 0.030), 0.004, 2), "red", f(0, -0.172, 0.044), R @ Matrix.Rotation(math.radians(18), 3, "X"))
    a.text("MAIN", f(0, -0.245, 0.001), 0.02, "26282a", mats=("inner",), wear=0.1)
    d = "Door"
    P.door(a, d, "paint", x0 + 0.002, x1 - 0.002, z0 + 0.003, z1 - 0.003, y0 - 0.0205, 0.020, "L", 3, "zinc", 0.006, 0.07, r=0.004, corner=0.006)
    f, R = P.fr((0, y0 - 0.0205, 0.41))
    a.add(geo.plate(geo.rrect(0.50, 0.58, 0.02), 0.005, r=0.0024, seg=2), "paint", f(0, 0, 0.0018), R, node=d)
    for y in (0.14, -0.14):
        a.lathe("zinc", [(0, 0), (0.017, 0), (0.017, 0.004), (0.013, 0.007), (0, 0.007)], f(0.278, y), F, 20, node=d)
        a.add(geo.rounded_box((0.005, 0.018, 0.010), 0.001, 1), "zinc", f(0.278, y, 0.010), R, node=d)
    a.slab("inner", x0 + 0.03, x1 - 0.03, y0 - 0.0004, y0 + 0.0006, z0 + 0.04, z1 - 0.04, 0, node=d, texel=0.6)
    a.warn("ELECTRIC SHOCK RISK", ["Isolate supply before", "removing inner cover."], f(0, 0.12, 0.0044), 0.20, word="DANGER", tone="yellow", node=d)
    a.text("DB-02", f(0, -0.10, 0.0), 0.05, "26282a", "slab", mats=("paint",), wear=0.34)
    a.sheet(148, 210, [["text", 10, 14, "CIRCUIT SCHEDULE", 10, "26282a", "cond", "lm", 0.5], ["rows", 10, 30, 128, 16, 10.5, "8a867a", 0.4], ["scrawl", 24, 27, 90, 14, 10.5, "2a3050", 12]], (0.0, y0 + 0.0008, 0.43), (0.18, 0.255), (0, 1, 0), node=d, bg="cfc9b4")


@prop("server_rack", views={"detail": dict(az=-20, el=10, fov=34, at=(0, -0.45, 1.35), dist=1.3)})
def server_rack(a):
    """Nineteen-inch rack: drive sleds, blanked bays, patch leads, two units half drawn."""
    a.mat("paint", painted("212426", wear=0.3, rust=0.2, rough=0.5, dirt=0.55, texture=0.9))
    a.mat("face", painted("303437", wear=0.3, rust=0.05, rough=0.45, dirt=0.5))
    for i, c in enumerate(("2f4d6a", "8a6a24", "5d2a26", "4b4f50")):
        a.mat(f"lead{i}", plastic(c, 0.45, wear=0.1, dirt=0.4))
    y0, y1 = -0.46, 0.50
    for x in (-0.25, 0.25):
        for y in (y0 + 0.06, y1 - 0.06):
            P.foot(a, (x, y, 0), 0.022, 0.05)
    a.slab("paint", -0.31, 0.31, y0, y1, 0.035, 0.085, 0.003, 2)
    a.slab("paint", -0.31, 0.31, y0, y1, 1.95, 2.0, 0.004, 2)
    for s in (-1, 1):
        a.slab("paint", min(s * 0.295, s * 0.31), max(s * 0.295, s * 0.31), y0 + 0.004, y1, 0.085, 1.95, 0.002)
        for yy in (y0 + 0.02, y1 - 0.06):
            a.slab("zinc", min(s * 0.235, s * 0.293), max(s * 0.235, s * 0.293), yy, yy + 0.003, 0.085, 1.95, 0.0005)
            a.slab("zinc", min(s * 0.235, s * 0.238), max(s * 0.235, s * 0.238), yy, yy + 0.05, 0.085, 1.95, 0.0005)
        for k in range(40):
            a.add(geo.plate(geo.rrect(0.0095, 0.0095, 0.001, 1), 0.0005), "void", (s * 0.2445, y0 + 0.0198, 0.11 + k * 0.0455), geo.aim(F), texel=0.4)
    a.slab("paint", -0.295, 0.295, y1 - 0.012, y1, 0.085, 1.95, 0.002)
    for k in range(22):
        a.add(geo.plate(geo.rrect(0.42, 0.018, 0.006), 0.0006), "void", (0, y1 + 0.0002, 0.35 + k * 0.058), geo.aim((0, 1, 0)), texel=0.4)
    # Units from the bottom: (height, kind)
    u = 0.0455
    z = 0.10
    names = {2: "Unit3", 4: "Unit5"}
    stack = [(4, "ups"), (4, "disk"), (4, "disk"), (2, "srv"), (4, "disk"), (2, "srv"), (2, "srv"), (1, "blank"), (2, "srv"), (1, "patch"), (1, "switch"), (1, "patch"), (1, "switch"), (3, "blank"), (4, "gap"), (2, "srv"), (2, "gap")]
    rows = []
    for i, (n, kind) in enumerate(stack):
        h = n * u
        nd = names.get(i, "Body")
        if kind == "gap":
            z += h
            continue
        yf = y0 - 0.002
        f, R = P.fr((0, yf, z + h / 2))
        depth = {"disk": 0.70, "srv": 0.70, "ups": 0.40, "switch": 0.22}.get(kind, 0.05)
        if kind != "blank":
            a.slab("zinc" if kind in ("srv", "disk") else "paint", -0.222, 0.222, yf + 0.012, yf + depth, z + 0.002, z + h - 0.002, 0.001, node=nd, texel=0.5)
        a.slab("face" if kind != "blank" else "paint", -0.2415, 0.2415, yf, yf + 0.014, z + 0.001, z + h - 0.001, 0.0025, 2, node=nd)
        if nd != "Body":
            P.pivot(a, nd, 0, yf, z + h / 2)
        for s in (-1, 1):
            a.bolt("steel", f(s * 0.234, h * 0.28 if n > 1 else 0, 0), F, 0.0035, "pan", False, node=nd)
        if kind == "disk":
            for r in range(2):
                for c in range(8):
                    x = -0.195 + c * 0.0535
                    y = h * (0.235 if r else -0.235)
                    a.add(geo.rounded_box((0.0505, h * 0.44, 0.012), 0.002, 1), "black", f(x, y, 0.003), R, node=nd, texel=0.9)
                    a.add(geo.rounded_box((0.034, h * 0.30, 0.004), 0.001, 1), "gray", f(x - 0.004, y, 0.0095), R, node=nd, texel=0.8)
                    a.add(geo.plate(geo.circle(0.0016, 8), 0.0008), "led_amber" if (r * 8 + c + i) % 7 == 0 else "void", f(x + 0.019, y + h * 0.15, 0.0094), R, node=nd)
        elif kind == "srv":
            for c in range(3):
                a.add(geo.plate(geo.rrect(0.105, h * 0.56, 0.003), 0.0008), "void", f(-0.15 + c * 0.112, -h * 0.02, 0.0004), R, node=nd, texel=0.5)
                for q in range(6):
                    a.add(geo.rounded_box((0.0035, h * 0.56, 0.004), 0), "face", f(-0.15 + c * 0.112 - 0.045 + q * 0.018, -h * 0.02, 0.0016), R, node=nd, texel=0.6)
            a.add(geo.plate(geo.rrect(0.028, 0.014, 0.002), 0.001), "screen", f(0.195, h * 0.16, 0.0006), R, node=nd)
            a.cyl("steel", 0.0055, 0.003, f(0.185, -h * 0.2, 0.001), F, 14, node=nd)
            for q in range(3):
                a.add(geo.plate(geo.circle(0.0015, 8), 0.0008), ("led_green", "void", "void")[q], f(0.200 + q * 0.007, -h * 0.2, 0.0005), R, node=nd)
            for s in (-1, 1):
                P.d_pull(a, "black", f(s * 0.229, 0, 0), h * 0.62, 0.028, 0.0035, vertical=True, node=nd)
        elif kind in ("patch", "switch"):
            rows.append(z + h / 2)
            for c in range(24):
                x = -0.205 + c * 0.0166 + (c // 6) * 0.005
                a.add(geo.plate(geo.rrect(0.0125, 0.0115, 0.001, 1), 0.0008), "void", f(x, 0.002, 0.0004), R, texel=0.5)
        elif kind == "ups":
            a.add(geo.plate(geo.rrect(0.10, 0.05, 0.004), 0.0015), "screen", f(0, h * 0.18, 0.0008), R)
            for q in range(5):
                for s in (-1, 1):
                    a.add(geo.plate(geo.rrect(0.16, 0.005, 0.002), 0.0008), "void", f(s * 0.12, -h * 0.1 - q * 0.012, 0.0004), R, texel=0.4)
            a.text("HELIX GRID UPS 6K", f(0, h * 0.36, 0), 0.014, "c8c4b4", mats=("face",), wear=0.1)
        z += h
    # Patch leads sagging between panels.
    g = a.rng
    for k in range(10):
        c0, c1 = g.randint(0, 23), g.randint(0, 23)
        xa, xb = (-0.205 + c * 0.0166 + (c // 6) * 0.005 for c in (c0, c1))
        r0 = g.randint(0, 2)
        b0, b1 = rows[r0] + 0.002, rows[r0 + 1] + 0.002
        s = g.uniform(0.016, 0.040)
        a.tube(f"lead{k % 4}", geo.spline([(xa, y0 - 0.002, b0), (xa, y0 - 0.014, b0 - 0.002), ((xa * 2 + xb) / 3, y0 - s, min(b0, b1) - g.uniform(0.01, 0.06)), ((xa + xb * 2) / 3, y0 - s, (b0 + b1) / 2 - 0.02), (xb, y0 - 0.014, b1 - 0.002), (xb, y0 - 0.002, b1)], 5), 0.0024, 6, texel=0.7)
        for x, b in ((xa, b0), (xb, b1)):
            a.box("gray", (0.0105, 0.014, 0.0085), (x, y0 - 0.006, b), r=0.001, seg=1)
    a.tag("RACK C-07", [["OWNER", "HELIX OPS"], ["FEED", "A / B"], ["LAST SVC", "03-34"]], (0, y0 - 0.0002, 1.975), 0.075)


@prop("high_security_container", views={"detail": dict(az=-25, el=14, fov=32, at=(0.1, -0.6, 0.75), dist=1.5)})
def high_security_container(a):
    """HELIX transfer vault: armoured composite shell on skids, sealed door, dead access panel."""
    a.mat("shell", painted("8c9190", wear=0.45, rust=0.15, rough=0.42, dirt=0.6, splash=0.25, texture=0.7, base="5b5f60", primer="4a4d4c"))
    a.mat("dark", painted("2c3031", wear=0.5, rust=0.3, rough=0.55, dirt=0.6))
    a.mat("haz", painted("b58d24", wear=0.6, rust=0.2, rough=0.5, dirt=0.6))
    a.mat("inner", plastic("8d9190", 0.5, wear=0.2, dirt=0.4))
    x, y0, y1, z0, z1 = 0.75, -0.585, 0.585, 0.12, 1.28
    for s in (-1, 1):
        a.add(geo.sweep([(0, y0 + 0.02, 0.06), (0, y1 - 0.02, 0.06)], geo.rrect(0.14, 0.12, 0.012, 3), up=(0, 0, 1)), "dark", (s * 0.55, 0, 0))
        for yy in (-0.3, 0.3):
            a.box("void", (0.002, 0.22, 0.075), (s * 0.621, yy, 0.062), r=0, texel=0.3)
    t = 0.075
    # Shell walls with chamfered long edges: one swept ring, front to back.
    out = geo.fillet([(-x, z0), (x, z0), (x, z1), (-x, z1)], 0.09, 5, True)
    inn = geo.fillet([(-x + t, z0 + t), (x - t, z0 + t), (x - t, z1 - t), (-x + t, z1 - t)], 0.04, 5, True)
    ring = geo.plate([(p, q - 0.7) for p, q in out], y1 - y0 - 0.02, [[(p, q - 0.7) for p, q in inn]], 0.008, 2)
    a.add(ring, "shell", (0, 0.0, 0.7), geo.aim(F))
    a.slab("shell", -x + 0.02, x - 0.02, y1 - 0.05, y1, z0 + 0.02, z1 - 0.02, 0.012, 2)
    a.slab("inner", -x + t - 0.004, x - t + 0.004, y1 - 0.07, y1 - 0.052, z0 + t - 0.004, z1 - t + 0.004, 0)
    for yy in (-0.42, 0.0, 0.42):
        o = geo.fillet([(-x, z0), (x, z0), (x, z1), (-x, z1)], 0.09, 5, True)
        loop = [V((p * 1.008, yy, 0.7 + (q - 0.7) * 1.009)) for p, q in o]
        a.add(geo.sweep(loop, geo.rrect(0.07, 0.020, 0.005, 2), True), "dark")
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("dark", (0.13, 0.13, 0.10), (sx * 0.715, sy * 0.515, z1 + 0.026), r=0.016, seg=3)
            a.box("void", (0.07, 0.132, 0.04), (sx * 0.715, sy * 0.515, z1 + 0.026), r=0.01, texel=0.4)
    # Racked sample drawers inside.
    for k in range(3):
        zz = z0 + t + 0.10 + k * 0.31
        a.slab("zinc", -x + t, x - t, -0.45, 0.50, zz, zz + 0.006, 0.001)
        for j in range(4):
            if (k, j) in ((1, 2), (2, 0)):
                continue
            cx = -0.49 + j * 0.327
            a.box("inner", (0.29, 0.55, 0.18), (cx, -0.12, zz + 0.099), r=0.012, seg=2, texel=0.7)
            P.d_pull(a, "black", (cx, -0.395, zz + 0.11), 0.11, 0.02, 0.005)
            a.text(f"S-{k}{j}", (cx, -0.395, zz + 0.055), 0.022, "2a2c2d", mats=("inner",), wear=0.1)
    d = "Door"
    yd = y0 - 0.095
    c = P.leaf(a, "shell", -x + 0.012, x - 0.012, z0 + 0.012, z1 - 0.012, yd, 0.105, d, 0.018, 0.075, 3)
    P.leaf(a, "inner", -x + t + 0.02, x - t - 0.02, z0 + t + 0.02, z1 - t - 0.02, y0 + 0.008, 0.03, d, 0.006, 0.03)
    P.leaf(a, "rubber", -x + t - 0.012, x - t + 0.012, z0 + t - 0.012, z1 - t + 0.012, y0 - 0.002, 0.014, d, 0.004, 0.045, holes=[geo.rrect(2 * x - 2 * t - 0.03, z1 - z0 - 2 * t - 0.03, 0.035)])
    P.pivot(a, d, -x + 0.012, yd + 0.04)
    for z in (0.36, 1.04):
        a.cyl("dark", 0.030, 0.17, (-0.757, yd + 0.052, z), n=20, node=d)
        a.box("dark", (0.16, 0.030, 0.12), (-0.665, yd - 0.006, z), r=0.006, seg=2, node=d)
        for k in (-1, 1):
            a.bolt("steel", (-0.665 + k * 0.045, yd - 0.021, z), F, 0.012, "allen", False, node=d)
    f, R = P.fr((0, yd, 0.70))
    a.add(geo.plate(geo.rrect(0.98, 0.62, 0.05), 0.012, r=0.005, seg=2), "shell", f(0.06, 0, 0.005), R, node=d)
    # Locking bars either side of a recessed lever.
    for z in (0.21, -0.21):
        a.rod("stainless", f(-0.36, z, 0.030), f(0.66, z, 0.030), 0.016, 18, node=d)
        for x1 in (-0.30, 0.10, 0.60):
            a.box("dark", (0.07, 0.050, 0.065), f(x1, z, 0.022), r=0.006, seg=2, node=d)
    a.lathe("dark", [(0, 0), (0.10, 0), (0.10, 0.012), (0.085, 0.020), (0, 0.020)], f(0.36, 0, 0.011), F, 32, node=d)
    q = R @ Matrix.Rotation(math.radians(-52), 3, "Z")
    a.add(geo.rounded_box((0.26, 0.045, 0.022), 0.008, 3), "stainless", f(0.36, 0, 0.046) + q @ V((0.05, 0, 0)), q, node=d)
    a.add(geo.plate(geo.rrect(0.20, 0.27, 0.014), 0.034, r=0.006, seg=2), "dark", f(-0.10, 0.0, 0.022), R, node=d)
    P.screen(a, f(-0.10, 0.07, 0.040), 0.15, 0.085, depth=0.004, bezel=0.008, node=d)
    for r in range(3):
        for k in range(4):
            a.add(geo.rounded_box((0.028, 0.022, 0.006), 0.002, 2), "gray", f(-0.1525 + k * 0.035, 0.0 - r * 0.029, 0.041), R, node=d, texel=1.5)
    a.add(geo.plate(geo.circle(0.006, 12), 0.002), "led_red", f(-0.04, -0.105, 0.040), R, node=d)
    # Hazard band along the foot of the door, with the HELIX mark above.
    ops = [["poly", [[k * 60 - 40, 60], [k * 60 - 10, 60], [k * 60 + 30, 0], [k * 60, 0]], "1c1d1e"] for k in range(0, 19)]
    a.add(geo.plate(geo.rrect(1.2, 0.07, 0.004), 0.002), "haz", f(0, -0.46, 0.001), R, node=d)
    a.sheet(1060, 60, ops, f(0, -0.46, 0.002), (1.2, 0.068), part=False, mats=("haz",), wear=0.30, depth=0.004)
    a.text("HELIX", f(-0.36, 0.42, 0), 0.085, "26292a", "cond", mats=("shell",), wear=0.28, track=3.0)
    a.text("BIOSAMPLE TRANSFER  /  LEVEL 4", f(-0.30, 0.345, 0), 0.026, "26292a", mats=("shell",), wear=0.28)
    a.warn("CONTAINMENT SEAL", ["Do not open outside a", "negative pressure room."], f(0.42, 0.40, 0), 0.26, word="BIOHAZARD", tone="orange", symbol="x", node=d)


@prop("wall_compartment", floor=False, views={"open": dict(az=-15, el=12)})
def wall_compartment(a):
    """A hidden strongbox behind a broken plaster panel: laths, torn edge and dust."""
    from forge.surface import concrete
    a.mat("plaster", concrete("b0a892", dirt=0.6, damage=0.6))
    a.mat("paint", painted("5d6348", wear=0.6, rust=0.5, rough=0.6, dirt=0.7))
    a.mat("inner", painted("4b5040", wear=0.3, rust=0.5, rough=0.7, dirt=0.7))
    g = a.rng
    # Jagged opening in the panel.
    hole, n = [], 44
    cx, cz, hw_, hh = 0.02, 0.0, 0.335, 0.375
    for p, q in geo.superellipse(hw_ * 2, hh * 2, 5, n):
        j = 1 + g.uniform(-0.075, 0.085)
        hole.append((cx + p * j, cz + q * j))
    a.add(geo.plate(geo.rrect(0.90, 1.09, 0.004), 0.026, [hole], 0.0), "plaster", (0, -0.104, 0.55), geo.aim(F))
    for s in (-1, 1):
        a.slab("pine", min(s * 0.40, s * 0.448), max(s * 0.40, s * 0.448), -0.092, 0, 0.0, 1.09, 0.002, grain="z")
        a.slab("pine", -0.40, 0.40, -0.092, 0, 0.55 + s * 0.52 - 0.022, 0.55 + s * 0.52 + 0.022, 0.002)
    a.slab("mdf", -0.40, 0.40, -0.006, 0, 0.04, 1.06, 0, texel=0.6)
    # Broken laths crossing the rim.
    for k in range(13):
        z = 0.145 + k * 0.066
        for s in (-1, 1):
            L = 0.11 + g.uniform(-0.02, 0.055)
            x0, x1 = (-0.40, -0.40 + L) if s < 0 else (0.40 - L * 0.9, 0.40)
            P.plank(a, "pine", (x0, -0.088, z), (x1, -0.088 - g.uniform(0, 0.004), z + g.uniform(-0.006, 0.006)), 0.032, 0.006, up=(0, 1, 0), rough=0.002, seg=4)
    # Strongbox set between the studs.
    x0, x1, y0, z0, z1 = -0.255, 0.275, -0.222, 0.235, 0.80
    P.carcass(a, "paint", x0, x1, y0, -0.008, z0, z1, 0.003, 0.022, inner="inner")
    a.slab("inner", x0 + 0.004, x1 - 0.004, y0 + 0.02, -0.012, 0.50, 0.503, 0)
    P.paper_stack(a, (-0.05, -0.118, 0.503), 0.15, 0.11, 0.022, 4, 1, 2)
    P.carton(a, (0.19, 0.14, 0.10), (0.14, -0.10, 0.239), -7, "9 x 18")
    a.cyl("iron", 0.028, 0.16, (-0.12, -0.10, 0.268), (1, 0.2, 0), 18, 0.004)
    d = "BoxDoor"
    P.door(a, d, "paint", x0 + 0.003, x1 - 0.003, z0 + 0.003, z1 - 0.003, y0 - 0.020, 0.020, "L", 2, "darkmetal", 0.007, 0.08, r=0.004)
    f, R = P.fr((0.01, y0 - 0.020, 0.52))
    a.add(geo.plate(geo.rrect(0.42, 0.45, 0.02), 0.005, r=0.0024, seg=2), "paint", f(0, 0, 0.0016), R, node=d)
    P.lock(a, f(0.205, 0.05, 0.004), 0.012, node=d)
    P.d_pull(a, "darkmetal", f(0.205, -0.07, 0.004), 0.10, 0.028, 0.006, vertical=True, node=d)
    # Plaster rubble on the ledge and at the foot of the panel.
    for k in range(26):
        s = g.uniform(0.012, 0.038)
        ob = geo.ripple(geo.rounded_box((s, s * g.uniform(0.6, 1.0), s * g.uniform(0.3, 0.7)), s * 0.12, 1), s * 0.25, 40, k)
        low = k < 17
        a.add(ob, "plaster", (g.uniform(-0.42, 0.42) if low else g.uniform(-0.25, 0.28), -0.14 - g.uniform(0, 0.12) if low else -0.10, s * 0.2 if low else 0.182 + s * 0.2), (g.uniform(-30, 30), g.uniform(-30, 30), g.uniform(0, 180)), texel=0.8)
