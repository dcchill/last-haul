"""Second parts shelf: moulded tubs and cases, latches, hand tools, ammunition cans, sacks, rope and
straps. Front is -y, as in parts.py."""
import math
from mathutils import Vector, Matrix, noise
from . import geo, hardware as hw, parts as P

V = Vector
F, U = (0, -1, 0), (0, 0, 1)


def tub(a, mat, rings, at=(0, 0, 0), rot=(0, 0, 0), n=4, node="Body", angle=35, caps=(True, True), **kw):
    """One skin through rounded rectangles (w, d, r, z[, x, y]), running up the outside and down
    the inside or, for a lid, from its ceiling down, round the rim and over the top."""
    out = []
    for q in rings:
        w, d, r, z = q[:4]
        x, y = q[4:6] if len(q) > 4 else (0, 0)
        out.append([(px + x, py + y, z) for px, py in geo.rrect(w, d, r, n)])
    return a.add(geo.smooth(geo.grid_skin(out, True, caps, orient=False), angle), mat, at, rot, node=node, **kw)


def latch(a, at, w=0.032, h=0.05, normal=F, up=U, steel="zinc", node="Body", lid=None, split=0.0, depth=0.011):
    """Over-centre draw latch: keeper on the lid, lever and wire bail on the body. `at` is on the
    joint line."""
    f, R = P.fr(at, normal, up)
    a.add(geo.plate(geo.rrect(w, h * 0.62, 0.003), 0.0016, r=0.0005), steel, f(0, -h * 0.42, 0.0008), R, node=node)
    a.add(geo.sweep([(0, -h * 0.70, 0.004), (0, -h * 0.30, 0.0065), (0, -h * 0.06, depth * 0.75)], geo.rrect(w * 0.72, 0.0022, 0.0008), up=(0, 0, 1)), steel, f(0, 0, 0), R, node=node)
    for s in (-1, 1):
        a.rod(steel, f(s * w * 0.40, -h * 0.28, 0.0055), f(s * w * 0.40, h * 0.17, 0.0065), 0.0013, 6, node=node, texel=0.6)
        a.bolt(steel, f(s * w * 0.30, -h * 0.62, 0.0016), normal, 0.0028, "pan", False, node=node)
    a.rod(steel, f(-w * 0.42, h * 0.17, 0.0065), f(w * 0.42, h * 0.17, 0.0065), 0.0013, 6, node=node, texel=0.6)
    a.add(geo.plate(geo.rrect(w * 0.8, h * 0.30, 0.002), 0.0016, r=0.0005), steel, f(0, h * 0.26, 0.0008), R, node=lid or node)
    a.add(geo.sweep([(-w * 0.3, h * 0.145, 0.005), (w * 0.3, h * 0.145, 0.005)], geo.rrect(0.009, 0.0045, 0.002), up=(0, 0, 1)), steel, f(0, 0, 0), R, node=lid or node)


def moulded_latch(a, at, w=0.055, h=0.075, normal=F, up=U, mat="black", node="Body", d=0.012):
    """The wide plastic clamp of a waterproof equipment case."""
    f, R = P.fr(at, normal, up)
    a.add(geo.rounded_box((w, h, d), 0.004, 2, (0.92, 0.90)), mat, f(0, -h * 0.05, d / 2), R, node=node)
    a.add(geo.rounded_box((w * 0.70, h * 0.30, 0.003), 0.002, 1), mat, f(0, -h * 0.28, d + 0.0005), R, node=node)
    a.add(geo.sweep([(-w * 0.30, -h * 0.50, 0.004), (w * 0.30, -h * 0.50, 0.004)], geo.circle(0.0045, 8), up=(0, 0, 1)), mat, f(0, 0, 0), R, node=node)
    for s in (-1, 1):
        a.cyl("zinc", 0.0026, 0.003, f(s * w * 0.46, h * 0.18, d * 0.4), R @ V((1, 0, 0)), 8, node=node, texel=0.5)


def bail(a, at, w=0.13, drop=0.035, normal=F, up=U, mat="black", node="Body", r=0.0075, steel="zinc", down=True):
    """A folding carry handle lying against the face."""
    f, R = P.fr(at, normal, up)
    k = -1 if down else 1
    path = geo.fillet([f(-w / 2, 0, r * 1.1), f(-w / 2 + 0.006, k * drop, r * 1.25), f(w / 2 - 0.006, k * drop, r * 1.25), f(w / 2, 0, r * 1.1)], drop * 0.42, 5)
    a.add(geo.sweep(path, geo.rrect(r * 2.2, r * 1.5, r * 0.6, 3), up=normal), mat, node=node)
    for s in (-1, 1):
        a.add(geo.rounded_box((0.016, 0.022, r * 1.8), 0.003, 2), steel, f(s * w / 2, 0, r * 0.9), R, node=node)
        a.rod(steel, f(s * w / 2 - 0.010, 0, r), f(s * w / 2 + 0.010, 0, r), 0.0026, 8, node=node, texel=0.6)


def hardcase(a, mat, x0, x1, y0, y1, h, split, r=0.030, trim="black", ribs=3, latches=(-0.16, 0.16), handle=0.15, side_ribs=1, foam="foam", depth=None, lid_foam=True, top=True, texel=1.0, name=False):
    """Rotomoulded equipment case; `name` leaves the lid front clear for lettering. Returns the height of the foam surface inside."""
    w, d, cx, cy = x1 - x0, y1 - y0, (x0 + x1) / 2, (y0 + y1) / 2
    at = (cx, cy, 0)
    t = 0.008
    tub(a, mat, [(w - 0.034, d - 0.034, r, 0.0), (w - 0.020, d - 0.020, r, 0.006), (w - 0.012, d - 0.012, r, 0.020), (w - 0.010, d - 0.010, r, split - 0.020), (w, d, r + 0.004, split - 0.016), (w, d, r + 0.004, split - 0.001),
                 (w - 0.014, d - 0.014, r - 0.004, split - 0.0008), (w - 0.026, d - 0.026, r - 0.008, split - 0.004), (w - 0.030, d - 0.030, r - 0.009, 0.016)], at, texel=texel)
    tub(a, mat, [(w - 0.032, d - 0.032, r - 0.009, h - 0.012), (w - 0.026, d - 0.026, r - 0.008, split + 0.005), (w - 0.014, d - 0.014, r - 0.004, split + 0.001), (w, d, r + 0.004, split + 0.001), (w, d, r + 0.004, split + 0.016), (w - 0.010, d - 0.010, r, split + 0.020),
                 (w - 0.013, d - 0.013, r, h - 0.018), (w - 0.022, d - 0.022, r, h - 0.005), (w - 0.040, d - 0.040, r, h)], at, node="Lid", texel=texel)
    # Moulded ribs: front and back, then the ends.
    for k in range(ribs):
        x = cx + (k - (ribs - 1) / 2) * (w - 0.10) / max(1, ribs - 1) if ribs > 1 else cx
        for y, s in ((y0 + 0.005, -1), (y1 - 0.005, 1)):
            a.slab(mat, x - 0.016, x + 0.016, y - 0.005, y + 0.005, 0.016, split - 0.017, 0.003, node="Body", texel=0.8)
            if h - split > 0.05 and not (name and s < 0 and abs(x - cx) < 0.02):
                a.slab(mat, x - 0.016, x + 0.016, y - 0.005, y + 0.005, split + 0.017, h - 0.012, 0.003, node="Lid", texel=0.8)
    for k in range(side_ribs):
        y = cy + (k - (side_ribs - 1) / 2) * d * 0.5
        for x in (x0 + 0.005, x1 - 0.005):
            a.slab(mat, x - 0.005, x + 0.005, y - 0.02, y + 0.02, 0.016, split - 0.017, 0.003, texel=0.8)
    if top:
        o = geo.rrect(w - 0.11, d - 0.11, 0.018)
        a.add(geo.plate(o, 0.005, [geo.rrect(w - 0.134, d - 0.134, 0.010)], 0.002, 2), mat, (cx, cy, h + 0.0012), node="Lid")
    for x in latches:
        moulded_latch(a, (cx + x, y0, split + 0.004), mat=trim, node="Lid")
    if handle:
        bail(a, (cx, y0 + 0.004, split - 0.034), handle, min(0.042, split * 0.35), mat=trim)
    for x in (x0 + w * 0.22, x1 - w * 0.22):
        a.cyl(trim, 0.0065, 0.075, (x, y1 + 0.004, split), (1, 0, 0), 12)
        for s in (-1, 1):
            a.slab(trim, x - 0.034, x + 0.034, y1 - 0.004, y1 + 0.006, split + (0.002 if s > 0 else -0.020), split + (0.020 if s > 0 else -0.002), 0.002, node="Lid" if s > 0 else "Body")
    a.lathe("gray", [(0, 0), (0.011, 0), (0.010, 0.004), (0.006, 0.005), (0, 0.005)], (cx + w * 0.30 if not latches or abs(w * 0.3 - max(latches)) > 0.05 else cx + w * 0.10, y0 + 0.001, split - 0.030), F, 14)
    # A black seal sits in the rim.
    loop = [(px + cx, py + cy, split - 0.0012) for px, py in geo.rrect(w - 0.020, d - 0.020, r - 0.006, 4)]
    a.add(geo.sweep(loop, geo.circle(0.0024, 6), True, up=U), "rubber", texel=0.5)
    a.pivot("Lid", (cx, y1 + 0.004, split))
    top_z = split - (depth if depth is not None else 0.012)
    if lid_foam:
        ob = geo.rounded_box((w - 0.036, d - 0.036, 0.016), 0.004, 1)
        a.add(ob, foam, (cx, cy, h - 0.020), node="Lid", texel=0.7)
    return top_z


def foam_bed(a, at, w, d, z0, z1, holes=(), mat="foam", r=0.004, node="Body"):
    """Foam with cut-outs: outlines about the bed's centre. The floor shows in the holes."""
    c = V(at)
    a.add(geo.plate(geo.rrect(w, d, 0.018), z1 - z0, holes, r), mat, c + V((0, 0, (z0 + z1) / 2)), texel=0.8, node=node)
    a.slab(mat, c.x - w / 2 + 0.002, c.x + w / 2 - 0.002, c.y - d / 2 + 0.002, c.y + d / 2 - 0.002, z0 - 0.002, z0 + 0.001, 0, texel=0.6, node=node)


def ammo_can(a, at=(0, 0, 0), turn=0.0, w=0.345, d=0.180, h=0.236, mat="olive", lid="Lid", lite=False, node="Body", mark=("CAL .30 LINKED", "LOT HX-2207"), full=True, hinge=True):
    """Steel ammunition can: hinge at -x, latch at +x, folding handle on the lid."""
    with a.frame(at, (0, 0, turn)):
        s = 1 if lite else 2
        z1 = h - 0.034
        tub(a, mat, [(w - 0.020, d - 0.014, 0.010, 0.0), (w - 0.014, d - 0.008, 0.012, 0.004), (w - 0.014, d - 0.008, 0.012, z1 - 0.010), (w - 0.008, d - 0.002, 0.013, z1 - 0.006), (w - 0.008, d - 0.002, 0.013, z1),
                     (w - 0.018, d - 0.012, 0.010, z1 + 0.001), (w - 0.018, d - 0.012, 0.010, 0.006)], n=2 if lite else 3, node=node)
        # Pressed panel on the long sides.
        if not lite:
            for y in (-d / 2 + 0.0038, d / 2 - 0.0038):
                a.add(geo.plate(geo.rrect(w - 0.07, z1 - 0.06, 0.012), 0.004, [geo.rrect(w - 0.094, z1 - 0.084, 0.008)], 0.0016, 2), mat, (0, y, z1 * 0.48), geo.aim((0, y, 0)), node=node)
        tub(a, mat, [(w - 0.012, d - 0.006, 0.012, h - 0.020), (w - 0.009, d - 0.003, 0.012, z1 - 0.004), (w, d + 0.004, 0.014, z1 - 0.004), (w, d + 0.004, 0.014, h - 0.022), (w - 0.006, d - 0.002, 0.013, h - 0.016), (w - 0.030, d - 0.026, 0.010, h - 0.0145)], n=2 if lite else 3, node=lid)
        a.add(geo.rounded_box((w - 0.09, d - 0.085, 0.004), 0.002, 1), mat, (0, 0, h - 0.0135), node=lid)
        # Handle folded flat, with its two staples.
        path = geo.fillet([(-0.062, 0, h - 0.012), (-0.056, 0.030, h - 0.0065), (0.056, 0.030, h - 0.0065), (0.062, 0, h - 0.012)], 0.014, 2 if lite else 4)
        a.tube("steel", path, 0.0036, 6 if lite else 8, node=lid)
        for k in (-1, 1):
            a.add(geo.rounded_box((0.018, 0.014, 0.008), 0.003, s), "steel", (k * 0.062, 0, h - 0.0115), node=lid, texel=0.7)
        # Latch at the +x end.
        x = w / 2
        a.add(geo.sweep([(x - 0.004, 0, z1 * 0.62), (x + 0.006, 0, z1 * 0.66), (x + 0.0075, 0, z1 - 0.012), (x + 0.004, 0, h - 0.018), (x - 0.010, 0, h - 0.013)], geo.rrect(0.042, 0.003, 0.0012), up=(1, 0, 0.01)), "steel", node=lid)
        a.cyl("steel", 0.005, 0.052, (x - 0.001, 0, z1 * 0.74), (0, 1, 0), 10, node=node, texel=0.7)
        if hinge:
            a.cyl("steel", 0.0048, d * 0.62, (-x + 0.001, 0, z1 + 0.002), (0, 1, 0), 10, node=node, texel=0.7)
        if lid != node:
            a.pivot(lid, (-x + 0.001, 0, z1 + 0.002))
        for y in ((-d / 2, d / 2) if not lite else (-d / 2,)):
            n = (0, math.copysign(1, y), 0)
            if mark:
                a.text(mark[0], (0, y, z1 * 0.60), 0.019, "c9b24a", "cond", n, mats=(mat,), wear=0.34, depth=0.010)
                if len(mark) > 1:
                    a.text(mark[1], (0, y, z1 * 0.44), 0.014, "c9b24a", "cond", n, mats=(mat,), wear=0.36, depth=0.010)
        if full:
            rounds(a, (0, 0, z1 - 0.030), w - 0.05, d - 0.03, node)


def rounds(a, at, w, d, node="Body"):
    """A layer of linked cartridges."""
    n = int(w / 0.0135)
    c = V(at)
    for k in range(n):
        x = c.x - w / 2 + (k + 0.5) * w / n
        y = c.y + 0.004 * math.sin(k * 0.55)
        z = c.z + 0.003 * math.sin(k * 0.9)
        a.add(geo.lathe([(0, 0), (0.0058, 0), (0.0058, 0.050), (0.0040, 0.056), (0.0038, 0.062)], 8, (False, False)), "brass", (x, y + 0.036, z), geo.aim((0, -1, 0)), node=node, texel=0.8)
        a.add(geo.lathe([(0.0038, 0.062), (0.0038, 0.068), (0.0022, 0.080), (0, 0.086)], 8, (False, False), 50), "copper", (x, y + 0.036, z), geo.aim((0, -1, 0)), node=node, texel=0.8)
        if k % 2 == 0:
            a.box("darkmetal", (0.016, 0.014, 0.0135), (x + 0.0065, y + 0.002, z), r=0.004, seg=1, node=node, texel=0.6)


# ---------------------------------------------------------------- hand tools

def spanner(a, at, rot=(0, 0, 0), l=0.20, mat="chrome", node="Body"):
    k = l / 0.2
    jaw = [(-0.004, -0.010), (-0.0165, -0.006), (-0.0175, 0.006), (-0.010, 0.016), (-0.0065, 0.012), (-0.0065, 0.002), (0.0065, 0.002), (0.0065, 0.012), (0.010, 0.016), (0.0175, 0.006), (0.0165, -0.006), (0.004, -0.010)]
    top = [(x * k, (0.096 - 0.016 + y) * k) for x, y in jaw]
    ring = geo.circle(0.0145 * k, 16, (0, -0.0855 * k))
    with a.frame(at, rot):
        a.add(geo.plate([p for p in top], 0.0060 * k, r=0.001), mat, node=node)
        a.add(geo.plate([(-0.0045 * k, -0.074 * k), (0.0045 * k, -0.074 * k), (0.0048 * k, 0.073 * k), (-0.0048 * k, 0.073 * k)], 0.0042 * k, r=0.0012), mat, node=node)
        a.add(geo.plate(ring, 0.0062 * k, [geo.circle(0.0085 * k, 12, (0, -0.0855 * k))], 0.001), mat, node=node)


def screwdriver(a, at, rot=(0, 0, 0), l=0.21, grip="red", node="Body"):
    with a.frame(at, rot):
        a.lathe(grip, [(0, 0), (0.010, 0), (0.0145, 0.006), (0.0145, 0.030), (0.0125, 0.055), (0.0150, 0.080), (0.0110, 0.092), (0.0085, 0.098), (0, 0.098)], (0, -l / 2, 0), (0, 1, 0), 10, node=node)
        a.rod("chrome", (0, -l / 2 + 0.09, 0), (0, l / 2 - 0.006, 0), 0.0032, 8, node=node)
        a.box("chrome", (0.0075, 0.012, 0.0014), (0, l / 2 - 0.006, 0), r=0.0004, seg=1, node=node)


def hammer(a, at, rot=(0, 0, 0), l=0.31, node="Body", head="iron", shaft="oak", big=1.0):
    with a.frame(at, rot):
        a.add(geo.sweep([(0, -l / 2, 0), (0, -l * 0.30, 0), (0, 0.0, 0), (0, l / 2 - 0.03, 0)], geo.rrect(0.030 * big, 0.021 * big, 0.009 * big, 3), up=U, scale=[0.95, 1.08, 0.74, 0.80]), shaft, node=node, grain="y")
        y = l / 2 - 0.022
        a.box(head, (0.040 * big, 0.026 * big, 0.026 * big), (0, y, 0), r=0.004, node=node)
        a.lathe(head, [(0, 0), (0.011 * big, 0), (0.0105 * big, 0.018 * big), (0.0145 * big, 0.024 * big), (0.0145 * big, 0.036 * big), (0.013 * big, 0.038 * big), (0, 0.038 * big)], (0.018 * big, y, 0), (1, 0, 0), 14, node=node)
        a.add(geo.sweep([(-0.016 * big, y, 0), (-0.045 * big, y, 0.001), (-0.070 * big, y - 0.012 * big, 0)], geo.rrect(0.024 * big, 0.020 * big, 0.004), up=U, scale=[1, 0.9, 0.35]), head, node=node)


def pliers(a, at, rot=(0, 0, 0), l=0.18, grip="red", node="Body"):
    with a.frame(at, rot):
        for s in (-1, 1):
            a.add(geo.sweep(geo.spline([(s * 0.030, -l / 2, 0), (s * 0.022, -l * 0.2, 0), (s * 0.006, l * 0.14, 0)], 4), geo.rrect(0.012, 0.011, 0.004, 2), up=U), grip, node=node)
            a.add(geo.sweep([(s * 0.007, l * 0.12, 0), (-s * 0.008, l * 0.22, 0), (-s * 0.005, l * 0.48, 0)], geo.rrect(0.013, 0.009, 0.002), up=U, scale=[1, 1.2, 0.5]), "steel", node=node)
        a.lathe("steel", [(0, -0.006), (0.0075, -0.006), (0.0075, 0.006), (0, 0.006)], (0, l * 0.19, 0), U, 12, node=node)


def tape_roll(a, at, r=0.048, w=0.025, mat="gray", rot=(0, 0, 0), node="Body"):
    a.add(geo.lathe([(r * 0.72, 0), (r, 0), (r, w), (r * 0.72, w), (r * 0.72, 0)], 24, (False, False), 40), mat, at, rot, node=node)
    a.add(geo.lathe([(r * 0.68, 0.0005), (r * 0.72, 0.0005), (r * 0.72, w - 0.0005), (r * 0.68, w - 0.0005), (r * 0.68, 0.0005)], 24, (False, False), 40), "card", at, rot, node=node, texel=0.7)


def tools(a, at, w, d, n=5, seed=1, node="Body"):
    """A loose spread of hand tools over a flat area."""
    import random
    g = random.Random(seed)
    c = V(at)
    for k in range(n):
        x, y = c.x + g.uniform(-w / 2, w / 2), c.y + g.uniform(-d / 2, d / 2)
        t, z = g.uniform(-70, 70), c.z + 0.008 + k * 0.0015
        {0: lambda: spanner(a, (x, y, z - 0.004), (0, 0, t), g.uniform(0.15, 0.22), node=node), 1: lambda: screwdriver(a, (x, y, z + 0.006), (0, 0, t), grip=g.choice(("red", "yellow", "blue")), node=node),
         2: lambda: pliers(a, (x, y, z), (0, 0, t), grip=g.choice(("red", "blue")), node=node), 3: lambda: hammer(a, (x, y, z + 0.005), (0, 0, t), 0.28, node=node), 4: lambda: tape_roll(a, (x, y, z - 0.007), node=node)}[(k + seed) % 5]()


# ---------------------------------------------------------------- rope, straps, sacks

def rope(a, pts, r=0.008, mat="rope", strands=3, smooth=8, node="Body", pitch=None):
    """Laid rope: three strands twisting round a spline."""
    path = geo.spline([V(p) for p in pts], smooth) if len(pts) > 2 else [V(pts[0]).lerp(V(pts[1]), i / 12) for i in range(13)]
    fr = geo.frames(path)
    L = 0.0
    out = [[] for _ in range(strands)]
    pitch = pitch or r * 7
    last = path[0]
    for p, t, n, b in fr:
        L += (p - last).length
        last = p
        for k in range(strands):
            g = 2 * math.pi * (L / pitch + k / strands)
            out[k].append(p + (n * math.cos(g) + b * math.sin(g)) * r * 0.46)
    for q in out:
        a.tube(mat, q, r * 0.56, 6, node=node)


def band(a, mat, pts, w=0.019, t=0.0009, node="Body", normal_from=None):
    """Steel or plastic strapping drawn tight round corners: straight runs through pts."""
    path = [V(p) for p in pts]
    c = V(normal_from) if normal_from is not None else sum(path, V()) / len(path)
    for p, q in zip(path, path[1:]):
        d = (q - p).normalized()
        m = (p + q) / 2 - c
        u = (m - d * m.dot(d)).normalized()
        a.add(geo.rounded_box(((q - p).length + t, w, t), 0), mat, (p + q) / 2 + u * t / 2, Matrix((d, u.cross(d), u)).transposed(), node=node, texel=0.7)


def sack(a, mat, size, at, rot=(0, 0, 0), seed=1, n=(10, 14, 5), node="Body", ties=True, crown=None):
    """A filled sandbag or grain sack, flattened by its neighbours, with a stitched end."""
    w, d, h = size
    s = geo.Soft(size, h * 0.42, crown or (0.004, 0.004, h * 0.10), 0.0, h * 0.10, seed, 0.30, h * 0.05)
    a.add(s.mesh(n), mat, at, rot, node=node)
    if ties:
        R = rot if isinstance(rot, Matrix) else geo.Euler([math.radians(x) for x in rot]).to_matrix()
        for k in (-1, 1):
            a.add(geo.rounded_box((w * 0.70, 0.016, 0.006), 0.0025, 1), mat, V(at) + R @ V((0, k * (d / 2 - 0.002), h * 0.06)), R, node=node, texel=0.7)


def bag(a, mat, r, h, at, rot=(0, 0, 0), seed=1, neck=True, n=30, m=15, squash=(1, 1), node="Body", tie="white"):
    """A knotted refuse sack: slumped belly on a flat base, pleats running up into the neck."""
    prof = [(0.0, 0.0), (0.62, 0.0), (0.84, 0.03), (0.97, 0.12), (1.0, 0.26), (0.97, 0.40), (0.88, 0.54), (0.72, 0.67), (0.52, 0.78), (0.33, 0.86), (0.18, 0.92), (0.085, 0.955)]
    if neck:
        prof += [(0.075, 0.97), (0.13, 1.00), (0.22, 1.045), (0.27, 1.07), (0.10, 1.03)]
    rings = []
    for rr, zz in prof:
        ring = []
        for k in range(n):
            t = 2 * math.pi * k / n
            c, s = math.cos(t), math.sin(t)
            p = V((c * 1.3, s * 1.3, zz * 1.8 + seed * 7.3))
            f = 1 + 0.20 * noise.noise(p) + 0.11 * noise.noise(p * 2.6)
            pleat = abs(math.sin(t * 7 + 3 * noise.noise(V((c, s, seed))))) - 0.5
            f += pleat * (0.05 + 0.30 * max(0, zz - 0.45) ** 1.2)
            z = h * zz + h * 0.07 * noise.noise(p * 1.7 + V((5, 0, 0))) * min(1, zz * 3) * (1 if zz < 0.9 else 0.3)
            ring.append((r * rr * f * c * squash[0], r * rr * f * s * squash[1], max(0.0, z)))
        rings.append(ring)
    a.add(geo.smooth(geo.grid_skin(rings, True, (False, False)), 70), mat, at, rot, node=node)
    if neck and tie:
        R = rot if isinstance(rot, Matrix) else geo.Euler([math.radians(x) for x in rot]).to_matrix()
        a.add(geo.tube([(r * 0.10 * math.cos(t), r * 0.10 * math.sin(t), h * 0.962) for t in [2 * math.pi * k / 10 for k in range(10)]], r * 0.018, 5, True), tie, at, R, node=node, texel=0.6)


def strip(a, mat, path, z0, z1, flip=False, node="Body", smooth_angle=28, **kw):
    """A folded sheet: a polyline in plan (x, y) raised from z0 to z1. Corrugated walls."""
    ob = geo.grid_skin([[(x, y, z) for x, y in path] for z in (z0, z1)], False)
    if flip:
        ob.data.flip_normals()
    return a.add(geo.smooth(ob, smooth_angle), mat, node=node, **kw)


def corrugation(length, pitch=0.278, depth=0.036, flat=0.110, slope=0.034, start=0.0):
    """(along, out) points of a trapezoidal container profile centred on 0."""
    pts = [(-length / 2, 0.0)]
    n = int((length - 0.06) / pitch)
    s = -n * pitch / 2 + start
    for k in range(n):
        x = s + k * pitch
        pts += [(x + (pitch / 2 - flat / 2 - slope), 0.0), (x + pitch / 2 - flat / 2, -depth), (x + pitch / 2 + flat / 2, -depth), (x + pitch / 2 + flat / 2 + slope, 0.0)]
    return pts + [(length / 2, 0.0)]


def pad(a, mat, path, w, h, r=0.03, lump=0.006, seed=1, node="Body", steps=26, piping=None, crown=0.006):
    """An upholstered slab bent along a path of (y, z) points: hospital mattresses, seat squabs.
    The path is its underside, x is its width. Returns the path as vectors with normals."""
    line = geo.spline([V((0, y, z)) for y, z in path], max(2, steps // max(1, len(path) - 1))) if len(path) > 2 else [V((0, path[0][0], path[0][1])).lerp(V((0, path[1][0], path[1][1])), i / steps) for i in range(steps + 1)]
    sec = []
    m = 9
    hw_ = w / 2
    for k in range(m + 1):
        sec.append((-hw_ + r + (w - 2 * r) * k / m, h, 1))
    for k in range(1, 5):
        t = math.pi / 2 * (1 - k / 4)
        sec.append((hw_ - r + r * math.cos(t), h - r + r * math.sin(t), 1))
    for k in range(5):
        t = -math.pi / 2 * k / 4
        sec.append((hw_ - r + r * math.cos(t), r + r * math.sin(t), 0))
    sec.append((0, 0, 0))
    for k in range(5):
        t = -math.pi / 2 - math.pi / 2 * k / 4
        sec.append((-hw_ + r + r * math.cos(t), r + r * math.sin(t), 0))
    for k in range(4):
        t = math.pi - math.pi / 2 * k / 4
        sec.append((-hw_ + r + r * math.cos(t), h - r + r * math.sin(t), 1))
    rings, info = [], []
    n = len(line)
    for i, p in enumerate(line):
        t = (line[min(n - 1, i + 1)] - line[max(0, i - 1)]).normalized()
        nn = V((0, -t.z, t.y))
        if nn.z < 0:
            nn = -nn
        info.append((p, nn))
        e = min(i, n - 1 - i)
        shrink = {0: 0.0, 1: 0.55}.get(e, 1.0)
        ring = []
        for x, z, top in sec:
            f = noise.noise(V((x * 5 + seed, p.y * 5, z * 4 + p.z))) + 0.4 * noise.noise(V((x * 13, p.y * 13 + seed, z * 9)))
            zz = z + top * (crown * (1 - (x / hw_) ** 2) + lump * f)
            if e < 2:
                x2 = x * (1 - (1 - shrink) * r * 0.55 / hw_)
                zz = h / 2 + (zz - h / 2) * (1 - (1 - shrink) * r * 1.1 / h)
            else:
                x2 = x * (1 + 0.3 * lump * f)
            q = p + V((x2, 0, 0)) + nn * zz
            ring.append(q)
        rings.append(ring)
    a.add(geo.smooth(geo.grid_skin(rings, True, (True, True)), 60), mat, node=node)
    if piping:
        for side in (-1, 1):
            a.tube(piping, [p + V((side * (hw_ - 0.001), 0, 0)) + nn * (h - r * 0.55) for p, nn in info[1:-1]], 0.0035, 6, node=node)
    return info


def cover(a, mat, info, w, h, i0, i1, hang=(0.18, 0.12), seed=1, t=0.003, node="Body", fold=0.012, skew=0.0, off=0.010, turn=0.0):
    """A sheet or blanket over a pad: lies on top, folds down both sides, hem wandering."""
    rows = []
    hw_ = w / 2 + 0.006
    span = info[i0:i1 + 1]
    for i, (p, nn) in enumerate(span):
        u = i / max(1, len(span) - 1)
        row = []
        l, r = hang[0] * (1 + 0.25 * noise.noise(V((p.y * 3, seed, 0)))), hang[1] * (1 + 0.25 * noise.noise(V((p.y * 3, seed, 9))))
        pts = [(-hw_, h - l * k / 6, 1 + k) for k in range(6, 0, -1)] + [(-hw_ + 0.012, h - 0.004, 0), (-hw_ + 0.035, h + 0.006, 0)]
        pts += [(-hw_ + 0.035 + (w - 0.058) * k / 12, h + 0.007, 0) for k in range(1, 12)]
        pts += [(hw_ - 0.035, h + 0.006, 0), (hw_ - 0.012, h - 0.004, 0)] + [(hw_, h - r * k / 6, 1 + k) for k in range(1, 7)]
        for x, z, dn in pts:
            f = noise.noise(V((x * 7 + seed * 3, p.y * 7, 1))) + 0.6 * noise.noise(V((x * 15, p.y * 15, seed)))
            out = math.copysign(1, x) * (dn / 7) ** 0.8 * fold * (1.2 + 2.2 * math.sin(p.y * 34 + seed + 3 * noise.noise(V((p.y * 4, seed, x))))) if dn else 0
            row.append(p + V((x + out, skew * x, 0)) + nn * (z if not dn else h) + nn * (off + (0.007 + fold * 0.6) * f * (0 if dn else 1)) + V((0, 0, (z - h) if dn else 0)))
        rows.append(row)
    ob = geo.grid_skin(rows, False)
    if sum(f.normal.z for f in ob.data.polygons) < 0:
        ob.data.flip_normals()
    geo.modify(ob, ("SOLIDIFY", {"thickness": t, "offset": 1}))
    a.add(geo.smooth(ob, 70), mat, node=node)


def dial(a, at, r, lo, hi, unit, needle=0.4, red=None, ring="chrome", normal=F, up=U, node="Body", glass=True, stem=None):
    """Pressure gauge with a printed face. stem draws a brass connection of that length below."""
    hw.gauge(a, ring, "ivory", at, r, normal, "clear" if glass else None, node=node)
    path, _ = a.art("dial", lo=lo, hi=hi, unit=unit, needle=needle, red=red)
    n = V(normal).normalized()
    a.lathe(ring, [(r * 0.98, 0.0), (r * 0.98, -r * 0.45), (r * 0.5, -r * 0.5), (0, -r * 0.5)], at, normal, 28, 50, node=node)
    a.decal(path, V(at) + n * 0.0015, (r * 1.72, r * 1.72), normal, up, mats=("ivory",), wear=0.12, depth=0.0016)
    if stem:
        u = V(up).normalized()
        a.lathe("brass", [(0, 0), (r * 0.26, 0), (r * 0.26, stem * 0.4), (r * 0.18, stem * 0.45), (r * 0.18, stem), (0, stem)], V(at) - n * r * 0.22 - u * (r * 0.92), -u, 12, node=node)
