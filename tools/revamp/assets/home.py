"""Home furniture: seating, beds, cabinets and tables."""
import math
from mathutils import Vector as V, Matrix, noise
from forge import geo, hardware as hw, parts as P
from forge.registry import prop
from forge.surface import painted, bare, plastic, paper, fabric, wood, leather

F, U = (0, -1, 0), (0, 0, 1)


def leg(a, mat, p, q, w, d=None, taper=0.7, r=0.004, **kw):
    """A tapering square leg from the frame at p down to the floor at q."""
    d = d or w
    a.add(geo.sweep([V(p), V(q)], geo.rrect(w, d, r, 2), up=(0, 1, 0), scale=[1.0, taper]), mat, grain="z", **kw)


# ---------------------------------------------------------------- seating

@prop("sofa", "sofa_red", views={"detail": dict(az=-35, el=30, fov=34, at=(-0.45, -0.15, 0.5), dist=1.7)}, micro="cloth")
def sofa(a):
    """Three-seat track-arm sofa: sagging centre cushion, piped seams, one cushion turned to its lining."""
    red = a.name == "sofa_red"
    main, second, pipe = ("6b2f2a", "572320", "4b1f1c") if red else ("6f6b60", "5b574c", "55514a")
    weave = dict(weave=0.0042, wear=0.6, dirt=0.55, fuzz=0.8)
    a.mat("cloth", fabric(main, second=second, stain=0.5, splash=0.10, **weave), 0.005)
    a.mat("seat", fabric(main, second=second, stain=0.8, **weave), 0.005)
    a.mat("piping", fabric(pipe, weave=0.003, wear=0.5, dirt=0.5, stain=0.2, fuzz=0.6), 0.002)
    a.mat("leg", wood("6b4327", "351e10", 0.6, wear=0.6, dirt=0.5))
    a.keep = ("void",)
    for sx in (-1, 1):
        for y in (-0.38, 0.38):
            leg(a, "leg", (sx * 0.88, y, 0.125), (sx * 0.90, y * 1.02, 0.0), 0.055, taper=0.62)
    leg(a, "leg", (0, 0.0, 0.125), (0, 0, 0.0), 0.05, taper=0.8)
    # Base, arms and back each with their own crowned skin.
    a.add(geo.Soft((1.97, 0.80, 0.19), 0.022, (0.004, 0.006, 0.0), lump=0.003, seed=3, gather=0.0016).mesh((30, 12, 5)), "cloth", (0, 0.005, 0.212))
    for s in (-1, 1):
        arm = geo.Soft((0.185, 0.885, 0.46), 0.034, (0.006, 0.006, 0.010), 0.012, 0.005, 4 + s, 0.0, 0.0022)
        a.add(arm.mesh((8, 22, 12)), "cloth", (s * 0.895, 0.0, 0.350))
        for side in (-1, 1):
            a.add(geo.tube([p + V((s * 0.895, 0.0, 0.350)) for p in arm.seam(side, 14, 0.001, axis=1)], 0.0045, 6, True), "piping")
    lean = Matrix.Rotation(math.radians(-9), 3, "X")
    back = geo.Soft((1.66, 0.20, 0.60), 0.05, (0.0, 0.010, 0.008), 0.0, 0.004, 9, 0.0, 0.002)
    a.add(back.mesh((28, 7, 12)), "cloth", (0, 0.317, 0.592), lean)
    w = 0.532
    g = a.rng
    for i in range(3):
        x = (i - 1) * (w + 0.006)
        sag = (0.020, 0.034, 0.014)[i]
        s = P.cushion(a, "seat", (w, 0.62, 0.165), (x, -0.115, 0.388), (0, 0, (0.6, -0.8, 1.4)[i]), 0.045, (0.006, 0.010, 0.020), 0.006, sag, (14, 16, 6), "piping", 11 + i, 0.02, 0.0042, gather=0.0028)
        slump = ((-13, 1.5), (-15, -2.0), (-21, 5.0))[i]
        R = Matrix.Rotation(math.radians(slump[0]), 3, "X") @ Matrix.Rotation(math.radians(slump[1]), 3, "Y")
        P.cushion(a, "cloth", (w - 0.01, 0.17, 0.42), (x, (0.175, 0.170, 0.135)[i], 0.655 - (0.0, 0.006, 0.02)[i]), R, 0.055, (0.010, 0.030, 0.012), 0.009, 0.0, (14, 6, 12), "piping", 21 + i, 0.05, 0.0042, gather=0.004)
    if red:
        # Something dragged its claws down one arm: slits with wadding showing.
        for k in range(4):
            a.add(geo.Soft((0.006, 0.15 + 0.02 * (k % 2), 0.004), 0.0018, lump=0.002, seed=k).mesh((3, 12, 2)), "ivory", (0.865 + k * 0.022, -0.16 + k * 0.012, 0.5875 - 0.011), (0, 0, 8 + k))
    else:
        a.mat("throw", fabric("4f5a52", weave=0.006, wear=0.3, dirt=0.5, stain=0.4, fuzz=1.0, stripe=("8d8468", 0.11, 0.22)), 0.004)
        for k in range(3):
            a.add(geo.Soft((0.40 - k * 0.012, 0.34 - k * 0.010, 0.030), 0.0135, (0.002, 0.004, 0.003), 0, 0.006, 8 + k, 0.0, 0.003).mesh((14, 12, 4)), "throw", (-0.56, -0.12 + k * 0.006, 0.480 + k * 0.026), (0, 0, 9 - k * 3))


def mattress_pad(a, mat, size, at, piping="piping", seed=2, tuft=(4, 8), sag=0.02, node="Body"):
    """Sprung mattress with border piping and pulled tufts."""
    s = geo.Soft(size, min(0.045, size[2] * 0.35), (0.003, 0.003, 0.012), sag, 0.006, seed, 0.0, 0.0012)
    ob = s.mesh((tuft[0] * 5, tuft[1] * 4, 5))
    pts = [((i + 0.5) / tuft[0] - 0.5, (j + 0.5) / tuft[1] - 0.5) for i in range(tuft[0]) for j in range(tuft[1])]
    for v in ob.data.vertices:
        if v.co.z > 0:
            for p, q in pts:
                d = math.hypot(v.co.x - p * size[0], v.co.y - q * size[1])
                v.co.z -= 0.016 * math.exp(-(d / 0.045) ** 2)
    a.add(ob, mat, at, node=node)
    for side in (1, -1):
        a.add(geo.tube(s.seam(side, 16, 0.001), 0.005, 6, True), piping, at, node=node)
    for p, q in pts:
        a.lathe(piping, [(0, 0), (0.008, 0), (0.007, 0.002), (0, 0.003)], V(at) + V((p * size[0], q * size[1], size[2] / 2 - 0.012 - sag * max(0, 1 - (2.3 * p) ** 2) * max(0, 1 - (2.3 * q) ** 2))), U, 8, node=node, texel=0.6)


def bed(a, w, quilt, stripe, seed):
    """Timber bed: panelled head and foot, side rails, slumped mattress, pillow and thrown-back blanket."""
    a.mat("ticking", fabric("a89f88", weave=0.0026, wear=0.4, dirt=0.5, stain=0.9, fuzz=0.3, stripe=("5f6d7c", 0.045, 0.16)), 0.004)
    a.mat("piping", fabric("8d8672", weave=0.003, wear=0.5, dirt=0.5, stain=0.2, fuzz=0.6), 0.002)
    a.mat("linen", fabric("b3ab98", weave=0.0016, wear=0.3, dirt=0.5, stain=1.0, fuzz=0.3), 0.004)
    a.mat("quilt", fabric(quilt, weave=0.0034, wear=0.4, dirt=0.5, stain=0.5, fuzz=0.8, stripe=(stripe, 0.16, 0.30)), 0.004)
    a.mat("frame", wood("7d5435", "432815", 0.6, wear=0.5, dirt=0.5))
    h = w / 2
    for s in (-1, 1):
        for y, top in ((1.015, 1.165), (-0.990, 0.62)):
            a.slab("frame", s * (h - 0.035) - 0.034, s * (h - 0.035) + 0.034, y - 0.034, y + 0.034, 0, top, 0.006, 2, grain="z")
            a.lathe("frame", [(0, 0), (0.026, 0), (0.030, 0.006), (0.022, 0.014), (0.028, 0.026), (0.018, 0.035), (0, 0.036)], (s * (h - 0.035), y, top - 0.001), n=18)
        a.slab("frame", s * (h - 0.030) - 0.013, s * (h - 0.030) + 0.013, -0.96, 0.985, 0.22, 0.39, 0.004, 2, grain="y")
    for y, z0, z1 in ((1.015, 0.40, 1.08), (-0.990, 0.24, 0.55)):
        for z, hh in ((z1, 0.09), (z0, 0.08)):
            a.slab("frame", -h + 0.065, h - 0.065, y - 0.018, y + 0.018, z - hh / 2, z + hh / 2, 0.004, 2)
        n = max(2, round(w / 0.42))
        for k in range(n):
            x0 = -h + 0.07 + (w - 0.14) * k / n
            x1 = -h + 0.07 + (w - 0.14) * (k + 1) / n
            a.slab("frame", x0 + 0.022, x1 - 0.022, y - 0.009, y + 0.009, z0 + 0.03, z1 - 0.03, 0.003, grain="z")
            if k:
                a.slab("frame", x0 - 0.024, x0 + 0.024, y - 0.016, y + 0.016, z0 + 0.03, z1 - 0.03, 0.003, grain="z")
    for k in range(9):
        a.slab("pine", -h + 0.05, h - 0.05, -0.87 + k * 0.215, -0.79 + k * 0.215, 0.335, 0.352, 0.002, texel=0.5)
    mw = w - 0.15
    mattress_pad(a, "ticking", (mw, 1.92, 0.20), (0, 0.01, 0.452), seed=seed, tuft=(max(3, round(mw / 0.28)), 7), sag=0.018)
    for k in range(2 if w > 1.2 else 1):
        x = (0.34 if k else -0.34) if w > 1.2 else 0.03
        s = geo.Soft((0.62 if w > 1.2 else 0.60, 0.40, 0.15), 0.06, (0.004, 0.004, 0.045), 0.030, 0.014, 6 + k + seed, 0.35, 0.004)
        a.add(s.mesh((16, 12, 6)), "linen", (x, 0.74, 0.612), (14 if k else 8, 0, (5, -9)[k]))
    # Blanket thrown back from the head end.
    top = 0.552
    n = (34 if w > 1.2 else 26, 34)
    g = P.drape(*P.sheet_grid(mw + 0.20, 1.30, n[0], n[1], (0.0, -0.22, top + 0.085), 0.030, seed), hard=[P.proxy((mw + 0.012, 1.93, 0.22), (0, 0.01, 0.464), 0.04), P.proxy((w - 0.05, 0.06, 0.60), (0, -0.990, 0.30), 0.006)], frames=45, stiff=6, size=0.007, thick=0.010,
                keep=lambda p: V((max(-h + 0.006, min(h - 0.006, p.x)), max(-0.952, p.y), max(0.20, p.z))))
    a.add(g, "quilt", texel=0.8)
    fold = geo.Soft((mw + 0.03, 0.22, 0.06), 0.026, (0.002, 0.01, 0.006), 0.012, 0.012, seed + 4, 0.0, 0.006)
    a.add(fold.mesh((26, 10, 5)), "linen", (0.0, 0.405, 0.606), (0, 0, -3))


@prop("bed_double", views={"detail": dict(az=-40, el=32, fov=36, at=(0, 0.45, 0.62), dist=2.0)}, micro="cloth")
def bed_double(a):
    """Double bed left in a hurry: ticking mattress, two flattened pillows, banded blanket."""
    bed(a, 1.64, "48566a", "7d8188", 3)


@prop("bed_single", views={"detail": dict(az=-40, el=32, fov=36, at=(0, 0.45, 0.62), dist=1.8)}, micro="cloth")
def bed_single(a):
    """Single bed with a green service blanket."""
    bed(a, 1.04, "4c5842", "7b7a5e", 7)


@prop("mattress", views={"front": dict(az=-35, el=30)}, micro="cloth", limit=1024)
def mattress(a):
    """Bare single mattress on the floor, stained through and burst at one corner."""
    a.mat("ticking", fabric("a39a84", weave=0.0026, wear=0.5, dirt=0.75, stain=1.0, fuzz=0.3, stripe=("5b6878", 0.045, 0.16)), 0.004)
    a.mat("piping", fabric("7d7662", weave=0.003, wear=0.6, dirt=0.6, stain=0.3, fuzz=0.6), 0.002)
    mattress_pad(a, "ticking", (0.893, 1.893, 0.178), (0, 0, 0.1045), seed=5, tuft=(3, 7), sag=0.030)
    old = [["disc", 200 + 34 * math.cos(k * 0.9) * (1 + k % 3 * 0.35), 150 + 26 * math.sin(k * 1.7) * (1 + k % 2 * 0.5), 46 + 13 * (k % 4), "4a1c1490"] for k in range(11)]
    a.sheet(400, 300, old, (0.12, 0.28, 0.17), (0.62, 0.46), U, (0, 1, 0), part=False, mats=("ticking",), wear=0.36, depth=0.08, rough=0.8, alpha=0.8)
    for k in range(5):
        a.add(geo.Soft((0.05, 0.045, 0.035), 0.016, lump=0.012, seed=k).mesh((6, 6, 4)), "ivory", (0.395 + 0.011 * (k % 3), -0.885 + 0.022 * k, 0.150 + 0.010 * (k % 2)), (k * 20, k * 31, 0), texel=0.6)


def roll(a, mat, at, r, l, seed=1, turns=3.2, axis=(1, 0, 0), cap=None):
    """A rolled bedding bundle: lumpy cylinder with the spiral showing at both ends."""
    R = geo.aim(axis, U)
    rings = []
    n, m = 30, 16
    for i in range(m + 1):
        z = -l / 2 + l * i / m
        e = min(1.0, min(i, m - i) / 1.4)
        ring = []
        for k in range(n):
            t = 2 * math.pi * k / n
            q = V((math.cos(t) * 1.6, math.sin(t) * 1.6, z * 7 + seed))
            rr = r * (0.955 + 0.045 * e) * (1 + 0.035 * noise.noise(q) + 0.02 * noise.noise(q * 2.7))
            rr -= 0.05 * r * max(0, 1 - abs(math.degrees(math.atan2(math.sin(t - 0.9), math.cos(t - 0.9)))) / 12)
            ring.append((rr * math.cos(t), rr * math.sin(t), z))
        rings.append(ring)
    a.add(geo.smooth(geo.grid_skin(rings, True, (True, True)), 60), mat, at, R, grain="z")
    for s in (-1, 1):
        pts = []
        for k in range(int(turns * 16)):
            t = 2 * math.pi * k / 16
            rr = r * 0.93 * (1 - k / (turns * 16)) + 0.004
            pts.append((rr * math.cos(t), rr * math.sin(t), s * (l / 2 + 0.001)))
        a.add(geo.tube(pts, r * 0.055, 5), cap or mat, at, R, texel=0.7)


@prop("bedroll", views={"front": dict(az=-35, el=24)}, micro="cloth", limit=1024, density=520)
def bedroll(a):
    """Canvas bedroll with a blanket strapped on top: buckled leather, frayed ends."""
    a.mat("canvas", fabric("6b6746", weave=0.0026, wear=0.6, dirt=0.65, stain=0.6, fuzz=0.4), 0.004)
    a.mat("wool", fabric("5a5549", weave=0.005, wear=0.4, dirt=0.5, stain=0.4, fuzz=1.0, stripe=("7c4436", 0.30, 0.10)), 0.004)
    roll(a, "canvas", (0, 0.0, 0.1350), 0.130, 0.82, 2, cap="wool")
    roll(a, "wool", (0.015, 0.0, 0.303), 0.058, 0.62, 5, 2.2)
    for x in (-0.24, 0.24):
        loop = [V((x, (0.134 + 0.0) * math.cos(t), 0.1335 + 0.1315 * math.sin(t))) for t in [math.radians(60 - k * 20) for k in range(16)]]
        over = [V((x, 0.063 * math.cos(t), 0.305 + 0.063 * math.sin(t))) for t in [math.radians(200 - k * 22) for k in range(10)]]
        path = geo.spline([loop[0] + V((0, 0, 0.0))] + loop[1:] + over, 2, True)
        c = V((x, 0, 0.2))
        a.add(geo.sweep(path, geo.rrect(0.0035, 0.028, 0.0015, 2), True, up=None), "leather")
        with a.frame((x, -0.128, 0.16), (-12, 0, 0)):
            a.add(geo.plate(geo.rrect(0.042, 0.036, 0.004), 0.0035, [geo.rrect(0.030, 0.022, 0.002)], 0.0012), "brass", (0, -0.0065, 0), geo.aim(F))
            a.rod("brass", (0, -0.009, -0.016), (0, -0.009, 0.014), 0.0017, 6)
            a.box("leather", (0.026, 0.0035, 0.10), (0, -0.0075, -0.052), (-4, 0, 3), r=0.0012, seg=1)


@prop("cot", views={"detail": dict(az=-50, el=24, fov=34, at=(0.0, 0.5, 0.45), dist=1.5)}, micro="cloth")
def cot(a):
    """Folding field cot: timber rails, crossed legs, laced canvas, folded blanket and thin pillow."""
    a.mat("canvas", fabric("6a6847", weave=0.0028, wear=0.6, dirt=0.65, stain=0.8, fuzz=0.4), 0.004)
    a.mat("blanket", fabric("57544a", weave=0.005, wear=0.3, dirt=0.5, stain=0.3, fuzz=1.0, stripe=("6f3d33", 0.36, 0.08)), 0.004)
    a.mat("linen", fabric("a89f89", weave=0.0018, wear=0.3, dirt=0.6, stain=0.9, fuzz=0.3), 0.004)
    a.mat("rail", wood("9a774c", "64441f", 0.35, wear=0.6, dirt=0.6))
    for s in (-1, 1):
        a.slab("rail", s * 0.330 - 0.018, s * 0.330 + 0.018, -0.945, 0.945, 0.385, 0.421, 0.005, 2, grain="y")
        for y in (-0.02,):
            a.slab("zinc", s * 0.330 - 0.0195, s * 0.330 + 0.0195, y - 0.06, y + 0.06, 0.384, 0.422, 0.002)
        a.slab("rail", -0.31, 0.31, s * 0.925 - 0.014, s * 0.925 + 0.014, 0.385, 0.418, 0.004, 2)
    for y in (-0.78, 0.0, 0.78):
        for s in (-1, 1):
            p, q = V((s * 0.322, y + s * 0.017, 0.392)), V((-s * 0.325, y + s * 0.017, 0.006))
            a.bar("rail", p, q, 0.028, 0.032, 0.005, 2, up=(0, 1, 0))
            a.box("rubber", (0.05, 0.034, 0.016), (-s * 0.322, y + s * 0.017, 0.008), r=0.004)
        a.rod("zinc", (0, y - 0.036, 0.199), (0, y + 0.036, 0.199), 0.0055, 10)
        for s in (-1, 1):
            a.lathe("zinc", [(0, 0), (0.014, 0), (0.012, 0.004), (0, 0.006)], (0, y + s * 0.034, 0.199), (0, s, 0), 12)
    # Canvas slung between the rails, hollowed by use.
    rows, n = [], 22
    for j in range(31):
        y = -0.925 + 1.85 * j / 30
        row = []
        for i in range(n + 1):
            t = -1 + 2 * i / n
            z = 0.424 - 0.040 * (1 - t * t) * (0.65 + 0.35 * math.cos((y - 0.1) * 1.7)) + 0.003 * noise.noise(V((t * 4, y * 6, 1)))
            x = t * 0.343
            if abs(t) > 0.955:
                z = 0.424
            row.append((x, y, z))
        rows.append(row)
    ob = geo.grid_skin(rows, False)
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.0025, "offset": 0}))
    a.add(geo.smooth(ob, 60), "canvas")
    for s in (-1, 1):
        a.slab("canvas", s * 0.344 - 0.0045, s * 0.344 + 0.0045, -0.90, 0.90, 0.380, 0.425, 0.003, 2, grain="y")
        for k in range(13):
            a.lathe("brass", [(0.0035, 0.001), (0.0075, 0.001), (0.0065, 0.0024), (0.0035, 0.0012)], (s * 0.3488 - (0.0005 * s), -0.84 + k * 0.14, 0.400), (s, 0, 0), 10, texel=0.6)
    P.cushion(a, "linen", (0.46, 0.28, 0.10), (0.01, 0.74, 0.440), (5, 0, -5), 0.04, (0.004, 0.004, 0.03), 0.010, 0.022, (14, 10, 5), None, 4, 0.3, gather=0.004)
    for k in range(3):
        a.add(geo.Soft((0.50 - k * 0.012, 0.34 - k * 0.015, 0.034), 0.015, (0.002, 0.004, 0.003), 0, 0.005, 8 + k, 0.0, 0.002).mesh((14, 10, 4)), "blanket", (-0.01, -0.66 + k * 0.008, 0.421 + k * 0.030), (0, 0, 3 - k * 2))


# ---------------------------------------------------------------- case goods

def turned_pull(a, at, node="Body", mat="brass", r=0.013):
    a.lathe(mat, [(0, 0), (r * 1.25, 0), (r * 1.15, 0.003), (r * 0.55, 0.005), (r * 0.5, 0.012), (r * 0.95, 0.017), (r, 0.022), (r * 0.7, 0.027), (0, 0.028)], at, F, 18, 50, node=node)


def swing_pull(a, at, node="Body", w=0.075, mat="brass"):
    """Back plate with a drop bail handle."""
    f, R = P.fr(at)
    o = geo.fillet([(-w / 2 - 0.012, 0), (-w / 2 + 0.004, 0.013), (0, 0.016), (w / 2 - 0.004, 0.013), (w / 2 + 0.012, 0), (w / 2 - 0.004, -0.013), (0, -0.018), (-w / 2 + 0.004, -0.013)], 0.006, 3, True)
    a.add(geo.plate(o[::-1], 0.0016, r=0.0005), mat, f(0, 0, 0.0008), R, node=node)
    a.tube(mat, geo.spline([f(-w / 2 + 0.008, 0.002, 0.007), f(-w * 0.40, -0.018, 0.010), f(-w * 0.16, -0.026, 0.012), f(w * 0.16, -0.026, 0.012), f(w * 0.40, -0.018, 0.010), f(w / 2 - 0.008, 0.002, 0.007)], 4), 0.0026, 7, node=node)
    for s in (-1, 1):
        a.lathe(mat, [(0, 0), (0.005, 0), (0.0045, 0.006), (0.0055, 0.009), (0, 0.011)], f(s * (w / 2 - 0.008), 0.002, 0.001), F, 10, node=node)


@prop("wardrobe", views={"open": dict(az=-20, el=14)})
def wardrobe(a):
    """Two-door wardrobe: framed panels, hanging rail, three abandoned garments and a shoe shelf."""
    a.mat("ven", wood("6d492f", "38210f", 0.6, wear=0.45, dirt=0.5))
    a.mat("inner", wood("a1815a", "6f4f2c", 0.1, wear=0.3, dirt=0.6))
    for i, c in enumerate(("3c4552", "5d4a38", "4a3a3c")):
        a.mat(f"coat{i}", fabric(c, weave=0.003, wear=0.3, dirt=0.5, stain=0.3, fuzz=0.7), 0.004)
    y0, y1 = -0.265, 0.310
    for s in (-1, 1):
        a.slab("ven", s * 0.590 - 0.011, s * 0.590 + 0.011, y0, y1, 0.0, 1.96, 0.003, grain="z")
        a.slab("inner", s * 0.578 - 0.0008, s * 0.578 + 0.0008, y0 + 0.004, y1 - 0.01, 0.09, 1.93, 0, grain="z", texel=0.6)
    a.slab("ven", -0.61, 0.61, y0 - 0.040, y1, 1.955, 1.985, 0.008, 3)
    a.slab("ven", -0.585, 0.585, y0 - 0.020, y1 - 0.01, 1.985, 2.0, 0.004, 2)
    a.slab("ven", -0.579, 0.579, y0 - 0.008, y0 + 0.012, 0.0, 0.085, 0.003)
    a.slab("inner", -0.578, 0.578, y0 + 0.005, y1 - 0.006, 0.083, 0.099, 0.001)
    a.slab("inner", -0.578, 0.578, y0 + 0.03, y1 - 0.006, 1.655, 1.671, 0.001)
    a.slab("inner", -0.578, 0.578, y1 - 0.010, y1 - 0.004, 0.09, 1.95, 0, texel=0.6)
    a.rod("chrome", (-0.578, 0.03, 1.60), (0.578, 0.03, 1.60), 0.0125, 16)
    for k, (x, g, n) in enumerate(((-0.36, 4, 0), (-0.24, -7, 1), (0.14, 10, 2))):
        a.tube("zinc", geo.spline([(x, 0.03, 1.555), (x, 0.03, 1.585), (x, 0.016, 1.608), (x, 0.034, 1.619), (x, 0.050, 1.604)], 5), 0.0018, 6)
        with a.frame((x, 0.03, 0), (0, 0, g)):
            a.tube("inner", geo.fillet([(0, -0.20, 1.485), (0, 0, 1.555), (0, 0.20, 1.485)], 0.05, 6), 0.009, 8)
            rings = []
            for j in range(12):
                t = j / 11
                z = 1.545 - t * (0.82 + 0.1 * n)
                hw_ = 0.05 + 0.17 * min(1, t * 6) ** 0.6 + 0.02 * t
                th = 0.016 + 0.026 * min(1, t * 4)
                ring = []
                for i in range(26):
                    q = 2 * math.pi * i / 26
                    fold = 1 + 0.45 * t * math.sin(q * 9 + n) * 0.5
                    ring.append((th * math.cos(q) * fold, hw_ * math.copysign(abs(math.sin(q)) ** 0.8, math.sin(q)), z + (0.028 * (1 - abs(math.sin(q))) if j == 0 else 0)))
                rings.append(ring)
            a.add(geo.smooth(geo.grid_skin(rings, True, (True, True)), 75), f"coat{n}")
            for s in (-1, 1):
                a.add(geo.Soft((0.055, 0.085, 0.58), 0.024, (0.004, 0, 0), lump=0.012, seed=n * 3 + s, gather=0.006).mesh((4, 5, 12)), f"coat{n}", (0, s * 0.215, 1.20), (s * 3, 0, 0))
    for s in (-1, 1):
        a.add(geo.Soft((0.095, 0.27, 0.075), 0.03, (0, 0, 0.006), seed=s + 2, lump=0.004).mesh((6, 10, 4)), "leather", (0.34 + s * 0.06, -0.02, 0.140), (0, 0, s * 6))
    P.carton(a, (0.42, 0.34, 0.17), (-0.26, 0.05, 1.672), 3, "WINTER")
    P.carton(a, (0.30, 0.28, 0.13), (0.28, 0.02, 1.672), -8)
    for n, side, x0, x1, s in (("DoorL", "L", -0.604, -0.0015, -1), ("DoorR", "R", 0.0015, 0.604, 1)):
        yy = y0 - 0.0225
        cx, w = (x0 + x1) / 2, x1 - x0
        h0, h1 = 0.092, 1.948
        a.slab("inner", x0 + 0.05, x1 - 0.05, yy + 0.008, yy + 0.016, h0 + 0.05, h1 - 0.05, 0.001, node=n, grain="z")
        for x in (x0 + 0.035, x1 - 0.035):
            a.slab("ven", x - 0.035, x + 0.035, yy, yy + 0.022, h0, h1, 0.003, 2, node=n, grain="z")
        for z, hh in ((h0 + 0.045, 0.09), (h1 - 0.04, 0.08), (0.86, 0.08)):
            a.slab("ven", x0 + 0.07, x1 - 0.07, yy, yy + 0.022, z - hh / 2, z + hh / 2, 0.003, 2, node=n)
        for z0, z1 in ((h0 + 0.09, 0.82), (0.90, h1 - 0.08)):
            a.add(geo.plate(geo.rrect(w - 0.17, z1 - z0 - 0.03, 0.004), 0.010, r=0.0045, seg=2), "ven", (cx, yy + 0.0065, (z0 + z1) / 2), geo.aim(F), node=n, grain="y")
        a.pivot(n, (x0 if s < 0 else x1, yy, h0))
        for z in (0.30, 1.75):
            hw.hinge(a, "brass", (x0 if s < 0 else x1, yy + 0.004, z), F, U, 0.06, 0.004)
        turned_pull(a, V((s * 0.036, yy, 0.98)), n)
    a.add(geo.plate(geo.rrect(0.016, 0.034, 0.007), 0.0015), "brass", (0.036, y0 - 0.0230, 0.92), geo.aim(F), node="DoorR")


@prop("nightstand", limit=1024, views={"open": dict(az=-30, el=28)})
def nightstand(a):
    """Two-drawer bedside chest on turned feet, ring-marked top."""
    a.mat("ven", wood("6d492f", "38210f", 0.6, wear=0.55, dirt=0.5))
    a.mat("inner", wood("a1815a", "6f4f2c", 0.1, wear=0.3, dirt=0.6))
    for x in (-0.195, 0.195):
        for y in (-0.165, 0.185):
            a.lathe("ven", [(0, 0), (0.013, 0), (0.016, 0.008), (0.019, 0.05), (0.026, 0.070), (0.020, 0.078), (0.026, 0.088), (0, 0.088)], (x, y, 0), n=18)
    y0, y1 = -0.200, 0.222
    for s in (-1, 1):
        a.slab("ven", s * 0.225 - 0.009, s * 0.225 + 0.009, y0, y1, 0.085, 0.540, 0.003, grain="z")
    a.slab("ven", -0.216, 0.216, y0, y1, 0.085, 0.103, 0.002)
    a.slab("inner", -0.216, 0.216, y1 - 0.008, y1 - 0.002, 0.10, 0.54, 0)
    a.slab("ven", -0.216, 0.216, y0, y0 + 0.05, 0.318, 0.334, 0.002)
    a.slab("ven", -0.216, 0.216, y0, y0 + 0.05, 0.520, 0.540, 0.002)
    a.slab("ven", -0.25, 0.25, -0.228, 0.230, 0.540, 0.565, 0.008, 3)
    for n, z0, z1 in (("Drawer1", 0.338, 0.516), ("Drawer2", 0.107, 0.314)):
        P.drawer(a, n, "ven", -0.2125, 0.2125, z0, z1, y0 - 0.004, 0.38, 0.018, 0.0, "inner", side=0.68, r=0.0035, corner=0.003, t=0.008)
        swing_pull(a, V((0, y0 - 0.004, (z0 + z1) / 2 + 0.006)), n, 0.07)
    P.bottle(a, "bottle", (-0.06, -0.06, 0.145), 0.022, 0.085, 0.6, label="cbbf98", node="Drawer2")
    P.book(a, (0.08, -0.04, 0.150), (0.022, 0.13, 0.19), (0, 90, 8), "5a2a22", node="Drawer2")
    P.paper_stack(a, (0.0, -0.06, 0.140), 0.15, 0.21, 0.0, 80, 3, 1, node="Drawer2")


@prop("dresser", views={"open": dict(az=-25, el=20)})
def dresser(a):
    """Six-drawer dressing chest with a tilting mirror gone cloudy at the edges."""
    a.mat("ven", wood("704c30", "3b2412", 0.6, wear=0.5, dirt=0.5))
    a.mat("inner", wood("a1815a", "6f4f2c", 0.1, wear=0.3, dirt=0.6))
    a.mat("mirror", bare("9aa09e", 0.07, rust=0.0, dirt=0.55, brushed=0.0))
    a.mat("cloth", fabric("7c7666", weave=0.003, wear=0.3, dirt=0.4, stain=0.4, fuzz=0.6), 0.004)
    y0, y1 = -0.225, 0.245
    for s in (-1, 1):
        a.slab("ven", s * 0.570 - 0.011, s * 0.570 + 0.011, y0, y1, 0.07, 0.865, 0.003, grain="z")
        for y in (y0 + 0.03, y1 - 0.03):
            leg(a, "ven", (s * 0.545, y, 0.075), (s * 0.552, y, 0.0), 0.055, taper=0.6)
    a.slab("ven", -0.559, 0.559, y0, y1, 0.07, 0.092, 0.002)
    a.slab("ven", -0.559, 0.559, y0, y0 + 0.02, 0.846, 0.865, 0.002)
    a.slab("ven", -0.009, 0.009, y0, y0 + 0.03, 0.09, 0.85, 0.002, grain="z")
    a.slab("inner", -0.559, 0.559, y1 - 0.008, y1 - 0.002, 0.08, 0.86, 0, texel=0.6)
    a.slab("ven", -0.60, 0.60, -0.268, 0.250, 0.865, 0.892, 0.009, 3)
    k = 1
    for row, (z0, z1) in enumerate(((0.632, 0.842), (0.366, 0.618), (0.096, 0.352))):
        a.slab("ven", -0.559, 0.559, y0, y0 + 0.03, z0 - 0.014, z0 - 0.002, 0.001)
        for x0, x1 in ((-0.556, -0.012), (0.012, 0.556)):
            n = f"Drawer{k}"
            P.drawer(a, n, "ven", x0, x1, z0, z1, y0 - 0.0055, 0.42, 0.019, 0.0, "inner", side=0.66, r=0.0035, t=0.008)
            for s in (-1, 1):
                swing_pull(a, V(((x0 + x1) / 2 + s * 0.14, y0 - 0.0055, (z0 + z1) / 2 + 0.008)), n, 0.078)
            if k in (2, 3):
                a.add(geo.Soft((0.44, 0.30, 0.09), 0.03, (0.004, 0.01, 0.01), lump=0.018, seed=k, gather=0.008).mesh((14, 12, 4)), "cloth", ((x0 + x1) / 2, y0 + 0.18, z0 + 0.085), node=n, texel=0.7)
            k += 1
    # Mirror on uprights.
    for s in (-1, 1):
        a.add(geo.sweep([(s * 0.43, 0.205, 0.885), (s * 0.43, 0.205, 1.30)], geo.rrect(0.034, 0.026, 0.006, 2), up=(0, 1, 0), scale=[1, 0.7]), "ven", grain="z")
        a.lathe("brass", [(0, 0), (0.016, 0), (0.014, 0.008), (0.006, 0.012), (0, 0.013)], (s * 0.449, 0.200, 1.29), (s, 0, 0), 16)
    with a.frame((0, 0.196, 1.305), (-4, 0, 0)):
        o = geo.fillet([(-0.395, -0.385), (0.395, -0.385), (0.395, 0.30), (0.28, 0.425), (-0.28, 0.425), (-0.395, 0.30)], [0.03, 0.03, 0.08, 0.10, 0.10, 0.08], 5, True)
        i = [(x * 0.885, y * 0.885) for x, y in o]
        a.add(geo.plate(o, 0.026, [i], 0.006, 3), "ven", (0, 0, 0), geo.aim(F))
        a.add(geo.plate(i, 0.004), "mirror", (0, 0.002, 0), geo.aim(F), texel=0.8)
        a.add(geo.plate([(x * 0.97, y * 0.97) for x, y in o], 0.005), "mdf", (0, 0.013, 0), geo.aim(F), texel=0.5)
    for x, r, h in ((-0.42, 0.018, 0.10), (-0.36, 0.015, 0.07)):
        P.bottle(a, "bottle" if x < -0.4 else "pane_green", (x, -0.02, 0.892), r, h, 0.5, "brass")
    a.lathe("ivory", [(0, 0), (0.055, 0), (0.06, 0.006), (0.058, 0.02), (0.052, 0.02), (0.05, 0.008), (0, 0.008)], (0.34, -0.05, 0.892), n=24)


@prop("bookshelf", views={"detail": dict(az=-25, el=8, fov=34, at=(0, -0.1, 1.2), dist=1.4)})
def bookshelf(a):
    """Open bookcase, five bays of slumped hardbacks, files and gaps where things were taken."""
    a.mat("ven", wood("5f3f28", "301b0d", 0.55, wear=0.5, dirt=0.55))
    y0, y1 = -0.168, 0.168
    for s in (-1, 1):
        a.slab("ven", s * 0.488 - 0.012, s * 0.488 + 0.012, y0, y1, 0, 1.885, 0.003, grain="z")
    a.slab("ven", -0.5, 0.5, y0 - 0.002, y1 + 0.002, 1.872, 1.90, 0.005, 2)
    a.slab("ven", -0.476, 0.476, y0 + 0.02, y0 + 0.036, 0, 0.08, 0.002)
    a.slab("mdf", -0.476, 0.476, y1 - 0.006, y1 - 0.001, 0.05, 1.88, 0, texel=0.5)
    g = a.rng
    zs = [0.08, 0.45, 0.80, 1.14, 1.49]
    for b, z in enumerate(zs):
        a.slab("ven", -0.476, 0.476, y0 + 0.004, y1 - 0.006, z - 0.020, z, 0.002)
        x = -0.470
        room = (zs[b + 1] if b < 4 else 1.872) - z - 0.03
        while x < 0.44:
            run = g.randint(4, 11)
            lean = g.choice((0, 0, 0, 7, -9))
            for k in range(run):
                t = g.uniform(0.014, 0.046)
                h = min(room - 0.01, g.uniform(0.17, 0.27))
                d = g.uniform(0.13, 0.20)
                if x + t > 0.468:
                    break
                tip = lean if k > run - 3 else 0
                off = abs(math.sin(math.radians(tip))) * h * 0.5
                if x + t + off * 1.4 > 0.468:
                    x = 1
                    break
                P.book(a, (x + t / 2 + off, y0 + 0.030 + d / 2 + g.uniform(0, 0.018), z + h / 2 + abs(math.sin(math.radians(tip))) * t * 0.5), (t, d, h), (0, tip, 0))
                x += t + 0.0008 + off * 1.2
            if g.random() < 0.45 and x < 0.22:
                zz = z
                for k in range(g.randint(2, 4)):
                    t = g.uniform(0.02, 0.045)
                    P.book(a, (x + 0.125, y0 + 0.11, zz + t / 2), (t, g.uniform(0.14, 0.18), g.uniform(0.19, 0.235)), (0, 90, g.uniform(-9, 9)))
                    zz += t
                x += 0.26
            x += g.uniform(0.01, 0.16)
    P.carton(a, (0.26, 0.22, 0.15), (0.30, 0.0, zs[0]), 4, "PHOTOS")


# ---------------------------------------------------------------- tables and chairs

def side_chair(a, mat, seat=None, lite=False):
    """Ladder-back dining chair at the local origin, facing -y."""
    s_ = 1 if lite else 2
    for s in (-1, 1):
        leg(a, mat, (s * 0.180, -0.178, 0.435), (s * 0.188, -0.196, 0.0), 0.036, taper=0.72)
        post = [V((s * 0.192, 0.222, 0.0)), V((s * 0.178, 0.180, 0.28)), V((s * 0.172, 0.168, 0.45)), V((s * 0.176, 0.192, 0.72)), V((s * 0.184, 0.228, 0.935))]
        a.add(geo.sweep(geo.spline(post, 2 if lite else 4), geo.rrect(0.032, 0.026, 0.005, s_), up=(0, 1, 0)), mat, grain="z")
        a.bar(mat, (s * 0.184, -0.18, 0.16), (s * 0.184, 0.19, 0.17), 0.018, 0.024, 0.004, s_)
        a.bar(mat, (s * 0.180, -0.17, 0.405), (s * 0.175, 0.165, 0.405), 0.020, 0.055, 0.003, s_)
    a.bar(mat, (-0.175, -0.182, 0.405), (0.175, -0.182, 0.405), 0.020, 0.055, 0.003, s_)
    a.bar(mat, (-0.170, 0.172, 0.405), (0.170, 0.172, 0.405), 0.020, 0.055, 0.003, s_)
    a.bar(mat, (-0.18, -0.02, 0.165), (0.18, -0.02, 0.165), 0.018, 0.024, 0.004, s_)
    # Dished seat.
    s = geo.Soft((0.425, 0.41, 0.030), 0.010, (0.004, 0.006, 0), 0.010, 0.0, 1)
    a.add(s.mesh((7, 7, 2) if lite else (12, 12, 3)), seat or mat, (0, -0.010, 0.446), grain="y")
    for z, h in ((0.60, 0.05), (0.73, 0.055), (0.865, 0.075)):
        y = 0.168 + (z - 0.45) * 0.125
        rows = []
        n = 5 if lite else 9
        for i in range(n + 1):
            t = -1 + 2 * i / n
            c = V((t * 0.170, y + 0.020 * (1 - t * t), z))
            rows.append([c + V((0, p, q)) for p, q in geo.rrect(0.014, h * (1 - 0.14 * t * t), 0.004, s_)])
        a.add(geo.smooth(geo.grid_skin(rows, True), 40), mat)


@prop("dining_chair", views={"detail": dict(az=-30, el=26, fov=34, at=(0, 0, 0.6), dist=1.2)}, limit=1024)
def dining_chair(a):
    """Beech ladder-back, seat dished by use, varnish worn through at the rails."""
    a.mat("wood", wood("95693f", "5a3719", 0.6, wear=0.65, dirt=0.5))
    side_chair(a, "wood")


@prop("dining_table", views={"detail": dict(az=-30, el=32, fov=36, at=(0, 0, 0.75), dist=2.0)})
def dining_table(a):
    """Family table with the last meal on it and four chairs, one pushed back."""
    a.mat("top", wood("845a36", "4d2e15", 0.65, wear=0.6, dirt=0.5))
    a.mat("wood", wood("7b5331", "452912", 0.6, wear=0.55, dirt=0.5))
    for k in range(5):
        y = -0.36 + k * 0.18
        a.slab("top", -0.795, 0.795, y - 0.0893, y + 0.0893, 0.735, 0.765, 0.003, 2, pid=0.11 * k + 0.1)
    for s in (-1, 1):
        for y in (-0.37, 0.37):
            leg(a, "wood", (s * 0.70, y, 0.735), (s * 0.71, y * 1.02, 0.0), 0.066, taper=0.62, r=0.008)
        a.bar("wood", (s * 0.70, -0.34, 0.680), (s * 0.70, 0.34, 0.680), 0.022, 0.095, 0.003)
        a.bar("wood", (-0.67, s * 0.37, 0.680), (0.67, s * 0.37, 0.680), 0.022, 0.095, 0.003)
    for k, (x, s, g, y) in enumerate(((-0.36, -1, 4, 0.580), (0.37, -1, -3, 0.575), (-0.34, 1, -3, 0.575), (0.36, 1, 7, 0.565))):
        with a.frame((x, s * y, 0), (0, 0, (180 if s < 0 else 0) + g)):
            side_chair(a, "wood", lite=True)
    for x, y, g in ((-0.36, -0.22, 0), (0.37, -0.24, 0), (0.36, 0.22, 0)):
        a.lathe("ivory", [(0, 0), (0.07, 0), (0.12, 0.013), (0.125, 0.017), (0.118, 0.018), (0.072, 0.006), (0, 0.006)], (x, y, 0.765), n=28)
        a.add(geo.plate(geo.fillet([(-0.011, -0.09), (0.011, -0.09), (0.007, 0.02), (0.010, 0.09), (-0.010, 0.09), (-0.005, 0.02)], 0.004, 2, True), 0.0025, r=0.0006), "stainless", (x + 0.16, y, 0.767), geo.aim(U, (math.sin(0.1 * x), 1, 0)))
    a.lathe("iron", [(0, 0), (0.085, 0), (0.105, 0.02), (0.11, 0.095), (0.115, 0.1), (0.105, 0.1), (0.098, 0.02), (0, 0.012)], (0.0, 0.05, 0.765), n=28)
    a.lathe("iron", [(0, 0.012), (0.05, 0.010), (0.1, 0.0), (0.104, 0.004), (0.05, 0.016), (0.012, 0.018), (0.012, 0.026), (0.02, 0.036), (0, 0.038)], (0.16, 0.20, 0.767), n=24)
    a.lathe("clear", [(0, 0.004), (0.026, 0.004), (0.032, 0.10), (0.0325, 0.10), (0.029, 0.0), (0, 0.0)], (-0.16, -0.30, 0.765), n=18)
    P.bottle(a, "bottle", (-0.20, 0.16, 0.765), 0.037, 0.255, 0.36, "black", label="cbbf98")


@prop("coffee_table", limit=1024, density=460, views={"detail": dict(az=-30, el=34, fov=34, at=(0, 0, 0.42), dist=1.2)})
def coffee_table(a):
    """Low oak table: bread-board ends, magazine shelf, ring stains, scattered papers."""
    a.mat("wood", wood("7d5634", "462a14", 0.6, wear=0.6, dirt=0.5))
    for k in range(4):
        y = -0.2235 + k * 0.149
        a.slab("wood", -0.485, 0.485, y - 0.0738, y + 0.0738, 0.402, 0.426, 0.002, 2, pid=0.13 * k + 0.2)
    for s in (-1, 1):
        a.slab("wood", s * 0.517 - 0.0315, s * 0.517 + 0.0315, -0.2985, 0.2985, 0.402, 0.426, 0.003, 2, grain="y")
        for y in (-0.24, 0.24):
            leg(a, "wood", (s * 0.485, y, 0.402), (s * 0.505, y * 1.05, 0.0), 0.046, taper=0.62, r=0.006)
        a.bar("wood", (s * 0.485, -0.22, 0.368), (s * 0.485, 0.22, 0.368), 0.018, 0.06, 0.002)
        a.bar("wood", (-0.46, s * 0.24, 0.368), (0.46, s * 0.24, 0.368), 0.018, 0.06, 0.002)
    a.slab("wood", -0.48, 0.48, -0.225, 0.225, 0.135, 0.150, 0.002)
    P.paper_stack(a, (0.20, 0.02, 0.426), 0.21, 0.28, 0.004, 24, 1, 2)
    for k in range(3):
        P.book(a, (-0.22, 0.0, 0.160 + k * 0.019), (0.018, 0.20, 0.27), (0, 90, 6 - k * 9))
    P.book(a, (-0.26, -0.06, 0.4305), (0.009, 0.20, 0.27), (0, 90, -18), "6b5a3a")


# ---------------------------------------------------------------- television

@prop("television", limit=1024, density=520, views={"detail": dict(az=-25, el=12, fov=34, at=(0.05, -0.25, 0.3), dist=1.15)})
def television(a):
    """Wood-cased tube set: bulged dead screen, channel dials, speaker cloth, bent rabbit ears."""
    a.mat("case", wood("5f3f28", "301b0d", 0.6, wear=0.45, dirt=0.5))
    a.mat("trim", plastic("2d2c29", 0.45, wear=0.4, dirt=0.5))
    a.mat("glass", plastic("1b211f", 0.10, wear=0.2, dirt=0.4, texture=0.0, bleach=0.0))
    a.mat("grille", fabric("6a604c", weave=0.003, wear=0.3, dirt=0.6, stain=0.5, fuzz=0.3))
    for x in (-0.27, 0.27):
        for y in (-0.20, 0.17):
            a.cyl("rubber", 0.018, 0.016, (x, y, 0.008), n=14)
    z0, z1 = 0.014, 0.535
    for s in (-1, 1):
        a.slab("case", s * 0.331 - 0.009, s * 0.331 + 0.009, -0.270, 0.14, z0, z1, 0.004, 2, grain="y")
        a.slab("case", -0.322, 0.322, -0.270, 0.14, (z0 if s < 0 else z1 - 0.018), (z0 + 0.018 if s < 0 else z1), 0.003, 2)
    # Back shell steps in over the tube neck.
    ring = lambda w, h, y, r: [(x, y, z + 0.275) for x, z in geo.rrect(w, h, r, 4)]
    a.add(geo.smooth(geo.grid_skin([ring(0.63, 0.49, 0.136, 0.02), ring(0.63, 0.49, 0.150, 0.02), ring(0.50, 0.40, 0.205, 0.04), ring(0.30, 0.28, 0.250, 0.04), ring(0.28, 0.26, 0.258, 0.03)], True, (False, True)), 40), "trim")
    for k in range(7):
        a.add(geo.rounded_box((0.24, 0.006, 0.001), 0), "void", (0, 0.2585, 0.22 + k * 0.018), geo.aim((0, 1, 0)), texel=0.4)
    f, R = P.fr((0, -0.262, 0.275))
    a.add(geo.plate(geo.rrect(0.642, 0.486, 0.006), 0.016, [geo.rrect(0.428, 0.350, 0.05, at=(-0.075, 0.028))], 0.004, 2), "trim", f(0, 0, 0), R)
    a.add(geo.plate(geo.rrect(0.446, 0.368, 0.056), 0.012, [geo.rrect(0.410, 0.332, 0.05)], 0.0045, 3), "chrome", f(-0.075, 0.028, 0.006), R)
    rows = []
    for j in range(11):
        rows.append([f(-0.075 - 0.214 + 0.428 * i / 12, 0.028 - 0.175 + 0.35 * j / 10, -0.004 + 0.022 * (1 - ((i - 6) / 6) ** 2) * (1 - ((j - 5) / 5) ** 2)) for i in range(13)])
    a.add(geo.smooth(geo.grid_skin(rows, False), 80), "glass", texel=0.8)
    for y, r in ((0.14, 0.032), (0.045, 0.032)):
        a.lathe("chrome", [(0, 0), (r * 1.2, 0), (r * 1.2, 0.002), (r, 0.003), (0, 0.003)], f(0.236, y, 0.008), F, 26)
        a.lathe("trim", [(0, 0), (r * 0.62, 0), (r * 0.58, 0.007), (0, 0.007)], f(0.236, y, 0.0105), F, 20)
        a.add(geo.rounded_box((0.007, r * 1.12, 0.010), 0.002, 2), "chrome", f(0.236, y, 0.0185), R @ Matrix.Rotation(math.radians(40 + y * 300), 3, "Z"))
    a.add(geo.plate(geo.rrect(0.125, 0.165, 0.004), 0.002), "grille", f(0.238, -0.115, 0.0085), R)
    for k in range(7):
        a.add(geo.rounded_box((0.128, 0.004, 0.005), 0.001, 1), "chrome", f(0.238, -0.183 + k * 0.0225, 0.0105), R, texel=0.7)
    for k in range(3):
        a.lathe("chrome", [(0, 0), (0.006, 0), (0.0055, 0.006), (0, 0.007)], f(-0.23 + k * 0.03, -0.195, 0.008), F, 12)
    a.text("ORION", f(0.02, -0.195, 0.008), 0.016, "b9b6aa", "slab", mats=("trim",), wear=0.15)
    # Rabbit ears.
    a.lathe("trim", [(0, 0), (0.062, 0), (0.062, 0.010), (0.04, 0.030), (0.018, 0.040), (0, 0.042)], (0.02, 0.02, z1), n=24)
    for s, p in ((-1, (-0.26, 0.05, 0.916)), (1, (0.23, -0.03, 0.82))):
        q = V((0.02 + s * 0.012, 0.02, z1 + 0.034))
        a.cyl("trim", 0.008, 0.022, q, (s, 0, 0.3), 12)
        mid = q.lerp(V(p), 0.5) + V((0, 0, -0.012 if s < 0 else 0.020))
        a.tube("chrome", geo.spline([q, mid, V(p)], 5), 0.0024, 7)
        a.lathe("chrome", [(0, -0.005), (0.0045, -0.003), (0.005, 0.001), (0, 0.006)], p, V(p) - q, 10)


@prop("tv_stand", views={"detail": dict(az=-30, el=16, fov=34, at=(-0.1, -0.1, 0.6), dist=1.7)})
def tv_stand(a):
    """Low media unit with a flat television, cracked corner to corner."""
    a.mat("ven", wood("54382a", "2b190f", 0.5, wear=0.45, dirt=0.5))
    a.mat("glass", plastic("0c0f10", 0.09, wear=0.35, dirt=0.35, texture=0.0, bleach=0.0))
    for s in (-1, 1):
        a.slab("ven", s * 0.688 - 0.011, s * 0.688 + 0.011, -0.22, 0.22, 0.05, 0.470, 0.003, grain="z")
        for y in (-0.16, 0.16):
            a.cyl("black", 0.022, 0.05, (s * 0.62, y, 0.025), n=16)
    a.slab("ven", -0.70, 0.70, -0.225, 0.225, 0.468, 0.498, 0.005, 2)
    a.slab("ven", -0.677, 0.677, -0.215, 0.215, 0.05, 0.070, 0.002)
    a.slab("mdf", -0.677, 0.677, 0.205, 0.211, 0.06, 0.47, 0, texel=0.5)
    for x in (-0.235, 0.235):
        a.slab("ven", x - 0.009, x + 0.009, -0.21, 0.205, 0.07, 0.468, 0.002, grain="z")
    a.slab("ven", -0.226, 0.226, -0.20, 0.205, 0.265, 0.281, 0.002)
    for s in (-1, 1):
        a.slab("ven", s * 0.456 - 0.208, s * 0.456 + 0.208, -0.224, -0.206, 0.074, 0.462, 0.003, 2, grain="z")
        a.add(geo.plate(geo.rrect(0.012, 0.10, 0.004), 0.003), "brass", (s * 0.272, -0.2240, 0.33), geo.aim(F))
    a.box("charcoal", (0.40, 0.26, 0.055), (0.0, -0.05, 0.310), (0, 0, 2), r=0.003)
    a.slab("screen", -0.10, 0.10, -0.1815, -0.1795, 0.302, 0.322, 0)
    for k in range(7):
        P.book(a, (-0.17 + k * 0.021, -0.08, 0.070 + 0.095), (0.016, 0.135, 0.19), (0, 0, 0))
    P.book(a, (0.08, -0.06, 0.0785), (0.016, 0.135, 0.19), (0, 90, 14))
    # Panel on a low foot.
    a.add(geo.plate(geo.rrect(0.50, 0.22, 0.05), 0.010, r=0.003, seg=2), "black", (0, 0.0, 0.503), geo.aim(U, (0, 1, 0)))
    a.slab("black", -0.05, 0.05, 0.0, 0.02, 0.50, 0.60, 0.004)
    with a.frame((0, -0.006, 0.852), (-1.5, 0, 0)):
        P.screen(a, (0, 0, 0), 0.97, 0.552, depth=0.022, bezel=0.012, glass="glass", r=0.006)
        a.box("black", (0.62, 0.045, 0.34), (0, 0.040, -0.03), r=0.016, seg=3)
        rays = []
        g = a.rng
        for k in range(17):
            t = k * 6.283 / 17 + g.uniform(-0.12, 0.12)
            p = [640, 170]
            pts = [list(p)]
            for j in range(g.randint(4, 8)):
                t += g.uniform(-0.16, 0.16)
                d = g.uniform(38, 86)
                p = [p[0] + d * math.cos(t), p[1] + d * math.sin(t)]
                pts.append(list(p))
            rays.append(["line", pts, "b9c2c4d8", 1.6])
        for r in (22, 46, 78):
            rays.append(["line", [[640 + r * (1 + 0.16 * math.sin(q * 5)) * math.cos(q), 170 + r * math.sin(q) * (1 + 0.12 * math.cos(q * 3))] for q in [2 * math.pi * i / 16 for i in range(17)]], "aab4b6c0", 1.2])
        a.sheet(946, 528, rays, (0, -0.0015, 0), (0.946, 0.528), part=False, mats=("glass",), wear=0.0, depth=0.006, rough=0.5)
