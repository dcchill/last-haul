"""Assemblies shared by many props: folded cabinets, doors, drawers, pulls, casters, pipework,
motors, timber, bedding and clutter. Front is -y. Each call adds finished parts to an Asset."""
import math
import bpy
from mathutils import Vector, Matrix, noise
from . import geo, hardware as hw

V = Vector
F = (0, -1, 0)


def fr(at, normal=F, up=(0, 0, 1)):
    """(place, rotation) for building on a face: place(x right, y up, z out)."""
    return hw.facing(at, normal, up), geo.aim(normal, up)


# ---------------------------------------------------------------- sheet-metal and board carcasses

def carcass(a, mat, x0, x1, y0, y1, z0, z1, t=0.0016, lip=0.018, back=True, top=True, bottom=True, inner=None, r=0.0012, **kw):
    """Open-fronted box with returned front edges, so the metal shows a real thickness."""
    inner = inner or mat
    for x, s in ((x0, 1), (x1, -1)):
        a.slab(mat, min(x, x + s * t), max(x, x + s * t), y0, y1, z0, z1, r, **kw)
        if lip:
            a.slab(mat, min(x, x + s * lip), max(x, x + s * lip), y0, y0 + t * 2, z0, z1, r, **kw)
    if top:
        a.slab(mat, x0, x1, y0, y1, z1 - t, z1, r, **kw)
    if bottom:
        a.slab(mat, x0 + t, x1 - t, y0, y1, z0, z0 + t, r, **kw)
    if lip:
        a.slab(mat, x0 + lip, x1 - lip, y0, y0 + t * 2, z1 - lip, z1 - t, r, **kw)
        a.slab(mat, x0 + lip, x1 - lip, y0, y0 + t * 2, z0 + t, z0 + lip, r, **kw)
    if back:
        a.slab(inner, x0 + t, x1 - t, y1 - t, y1, z0 + t, z1 - t, 0, **kw)


def leaf(a, mat, x0, x1, z0, z1, y, t=0.018, node="Body", r=0.002, corner=0.003, seg=2, holes=(), **kw):
    """A door or drawer front whose outer face lies at y. holes are outlines about its centre."""
    c = V(((x0 + x1) / 2, y + t / 2, (z0 + z1) / 2))
    a.add(geo.plate(geo.rrect(x1 - x0, z1 - z0, corner), t, holes, min(r, t * 0.45), seg), mat, c, geo.aim(F), node=node, **kw)
    return c


def pivot(a, node, x, y, z=0.0):
    """Hinge line of a moving part."""
    a.pivot(node, (x, y, z))


def door(a, node, mat, x0, x1, z0, z1, y, t=0.018, side="L", hinges=2, steel="zinc", hr=0.006, hh=0.07, **kw):
    """A hinged leaf whose outer face lies at y, with barrel hinges at its outer edge."""
    c = leaf(a, mat, x0, x1, z0, z1, y, t, node, **kw)
    hx = x0 if side == "L" else x1
    pivot(a, node, hx, y, z0)
    for i in range(hinges):
        z = z0 + (z1 - z0) * (0.5 if hinges == 1 else 0.12 + 0.76 * i / (hinges - 1))
        hw.hinge(a, steel, (hx, y + hr * 0.5, z), F, (0, 0, 1), hh, hr)
    return c


def drawer(a, node, mat, x0, x1, z0, z1, y, depth, face=0.016, gap=0.0, inner=None, pull=None, t=0.0016, side=0.8, corner=0.002, r=0.0018, lined=None, fr_kw=None):
    """Drawer front plus its tray, pivoted at the front. `side` is the tray height share."""
    inner = inner or mat
    leaf(a, mat, x0, x1, z0, z1, y, face, node, r, corner, **(fr_kw or {}))
    w = 0.012 + gap
    h = (z1 - z0) * side
    b0, b1 = y + face, y + depth
    zb = z0 + (z1 - z0) * 0.08
    for x, s in ((x0 + w, 1), (x1 - w, -1)):
        a.slab(inner, min(x, x + s * t), max(x, x + s * t), b0, b1, zb, zb + h, 0.0004, node=node, texel=0.6)
        a.slab("zinc", min(x - s * 0.008, x - s * 0.001), max(x - s * 0.008, x - s * 0.001), b0 + 0.01, b1, zb + h * 0.4, zb + h * 0.4 + min(0.035, h * 0.3), 0.001, node=node, texel=0.5)
    a.slab(inner, x0 + w, x1 - w, b1 - t, b1, zb, zb + h, 0.0004, node=node, texel=0.6)
    a.slab(lined or inner, x0 + w + t, x1 - w - t, b0, b1 - t, zb, zb + t, 0, node=node, texel=0.6)
    pivot(a, node, (x0 + x1) / 2, y, (z0 + z1) / 2)
    if pull:
        pull(a, V(((x0 + x1) / 2, y, (z0 + z1) / 2)), node)


def d_pull(a, mat, at, w=0.10, stand=0.028, r=0.0045, normal=F, up=(0, 0, 1), vertical=False, node="Body", flat=0.0):
    """A bent-rod handle on two flanges. flat > 0 makes it strap steel of that width."""
    f, R = fr(at, normal, up)
    ax = (lambda s, z: f(0, s, z)) if vertical else (lambda s, z: f(s, 0, z))
    pts = geo.fillet([ax(-w / 2, 0), ax(-w / 2, stand), ax(w / 2, stand), ax(w / 2, 0)], stand * 0.5, 5)
    if flat:
        a.add(geo.sweep(pts, geo.rrect(flat, r * 1.4, r * 0.5, 2)), mat, node=node)
    else:
        a.tube(mat, pts, r, 10, node=node)
    for s in (-1, 1):
        a.lathe(mat, [(0, 0), (r * 2.1, 0), (r * 2.0, r * 0.5), (r * 1.1, r * 0.8)], ax(s * w / 2, 0), normal, 14, node=node)


def strap_pull(a, mat, at, w=0.11, h=0.022, stand=0.024, normal=F, up=(0, 0, 1), node="Body", t=0.0025):
    """Pressed steel bow handle with screwed ears."""
    f, R = fr(at, normal, up)
    prof = geo.fillet([(-w / 2 - 0.016, t / 2), (-w / 2, t / 2), (-w / 2 + stand * 0.35, stand), (w / 2 - stand * 0.35, stand), (w / 2, t / 2), (w / 2 + 0.016, t / 2)], 0.006, 3)
    a.add(geo.sweep([V((x, 0, z)) for x, z in prof], geo.rrect(h, t, t * 0.45, 2), up=None), mat, at, R, node=node)
    for s in (-1, 1):
        a.bolt(mat, f(s * (w / 2 + 0.009), 0, t), normal, 0.0035, "pan", False, node=node)


def cup_pull(a, mat, at, w=0.09, h=0.030, d=0.022, normal=F, node="Body"):
    """Half-round bin pull, open below."""
    f, R = fr(at, normal)
    rings = []
    for i in range(13):
        t = i / 12
        x = -w / 2 + w * t
        e = math.sin(math.pi * t) ** 0.42 if 0 < t < 1 else 0.0
        rings.append([V((x, h / 2 - h * (1 - math.cos(u)) * 0.5 * (0.35 + 0.65 * e), d * e * math.sin(u) ** 0.8)) for u in [math.pi * 0.62 * k / 6 for k in range(7)]])
    ob = geo.grid_skin(rings, False)
    geo.modify(ob, ("SOLIDIFY", {"thickness": 0.0016, "offset": -1}))
    a.add(geo.smooth(ob, 50), mat, at, R, node=node)
    a.add(geo.plate(geo.rrect(w + 0.012, 0.010, 0.003), 0.0016, r=0.0004), mat, f(0, h / 2 + 0.003, 0.0008), R, node=node)


def knob(a, mat, at, r=0.014, l=0.026, normal=F, node="Body", n=20):
    a.lathe(mat, [(0, 0), (r * 0.62, 0), (r * 0.55, l * 0.1), (r * 0.42, l * 0.35), (r * 0.8, l * 0.55), (r, l * 0.72), (r * 0.9, l * 0.92), (r * 0.4, l), (0, l)], at, normal, n, 50, node=node)


def dial_knob(a, mat, at, r=0.018, l=0.016, normal=F, node="Body", turn=0.0, mark="pale"):
    """Skirted pointer knob."""
    f, R = fr(at, normal)
    a.lathe(mat, [(0, 0), (r, 0), (r, l * 0.25), (r * 0.80, l * 0.35), (r * 0.74, l * 0.94), (r * 0.66, l), (0, l)], at, normal, 22, 40, node=node)
    q = R @ Matrix.Rotation(math.radians(turn), 3, "Z")
    a.add(geo.rounded_box((r * 0.16, r * 0.62, 0.001), 0), "ivory", at + V(normal) * (l + 0.0004) + q @ V((0, r * 0.32, 0)), q, node=node)


def lock(a, at, r=0.0085, normal=F, node="Body", mat="chrome"):
    f, R = fr(at, normal)
    a.lathe(mat, [(0, 0), (r * 1.25, 0), (r * 1.25, 0.002), (r, 0.0035), (r, 0.006), (r * 0.8, 0.007), (0, 0.007)], at, normal, 18, 40, node=node)
    a.add(geo.rounded_box((0.002, r * 1.0, 0.001), 0), "void", f(0, 0, 0.0072), R, node=node)


def card_frame(a, at, w=0.07, h=0.035, normal=F, node="Body", mat="steel", line="4"):
    """Label holder with a yellowed index card."""
    f, R = fr(at, normal)
    a.add(geo.plate(geo.rrect(w, h, 0.002), 0.0022, [geo.rrect(w - 0.012, h - 0.012, 0.001)], 0.0005), mat, f(0, 0, 0.0011), R, node=node)
    ops = [["rows", 4, 9, 48, 3, 6, "8d8876", 0.2], ["scrawl", 6, 8, 40, 2, 7, "2a3550", hash(line) % 999 if not line.isdigit() else int(line)]]
    path, k = a.art("sheet", w=58, h=26, ops=ops, bg="cfc6a8")
    a.label(path, f(0, 0, 0.0001), (w - 0.008, h - 0.008), normal, node=node, texel=2.0)


def vents(a, mat, at, w, rows, pitch=0.016, h=0.005, normal=F, node="Body", dark="void", cols=1, gap=0.03):
    """Punched slots shown as recessed dark strips with a rolled lower lip."""
    f, R = fr(at, normal)
    cw = (w - gap * (cols - 1)) / cols
    for j in range(cols):
        x = -w / 2 + cw / 2 + j * (cw + gap)
        for i in range(rows):
            y = (rows - 1) * pitch / 2 - i * pitch
            a.add(geo.plate(geo.rrect(cw, h, h * 0.48, 3), 0.0006), dark, f(x, y, 0.0003), R, node=node, texel=0.5)
            a.add(geo.sweep([(-cw / 2 + h * 0.4, 0, 0), (cw / 2 - h * 0.4, 0, 0)], geo.circle(h * 0.32, 6), up=(0, 0, 1)), mat, f(x, y + h * 0.62, 0.0006), R, node=node, texel=0.7)


def shell(a, mat, rings, n=36, node="Body", angle=60, caps=(True, True), egg=0.0, at=(0, 0, 0), rot=(0, 0, 0), **kw):
    """Moulded ware: one continuous skin through outlines (width, depth, squareness, x, y, z), from
    the foot up the outside, over the rim and down into the bowl. egg narrows the front (-y).
    The first outline must be below the second. A bowl deeper than its start stays open beneath."""
    caps = (caps[0] and rings[-1][5] >= rings[0][5], caps[1])
    out = []
    for w, d, p, x, y, z in rings:
        ring = []
        for u, v in geo.superellipse(w, d, p, n):
            u *= 1 - egg * max(0.0, -v / d) ** 1.5 if egg else 1
            ring.append((x + u, y + v, z))
        out.append(ring)
    a.add(geo.smooth(geo.grid_skin(out, True, caps, orient=False), angle), mat, at, rot, node=node, **kw)


def prism(a, mat, outline, p0, p1, axis="x", r=0.001, seg=1, **kw):
    """Extrude a profile: (y, z) points along x, or (x, z) points along y, from p0 to p1."""
    mid = (p0 + p1) / 2
    n, at = ((1, 0, 0), (mid, 0, 0)) if axis == "x" else ((0, -1, 0), (0, mid, 0))
    area = sum(u[0] * v[1] - v[0] * u[1] for u, v in zip(outline, outline[1:] + outline[:1]))
    a.add(geo.plate(outline if area > 0 else outline[::-1], abs(p1 - p0), r=r, seg=seg), mat, at, geo.aim(n), **kw)


def tap(a, at, reach=0.11, h=0.14, normal=F, mat="chrome", handles="cross", node="Body", spread=0.0, r=0.0095):
    """Swan-neck spout with one or two handles, standing on a deck at `at`."""
    at, d = V(at), V(normal)
    s = V((0, 0, 1)).cross(d)
    a.lathe(mat, [(0, 0), (r * 2.5, 0), (r * 2.5, 0.004), (r * 1.6, 0.010), (r * 1.4, 0.030), (0, 0.030)], at, n=20, node=node)
    a.tube(mat, geo.spline([at + V((0, 0, 0.02)), at + V((0, 0, h * 0.72)), at + d * reach * 0.25 + V((0, 0, h)), at + d * reach * 0.75 + V((0, 0, h * 0.96)), at + d * reach + V((0, 0, h * 0.66))], 6), r, 12, node=node)
    a.lathe(mat, [(0, -0.006), (r * 1.15, -0.006), (r * 1.25, 0.010), (0, 0.010)], at + d * reach + V((0, 0, h * 0.66)), n=14, node=node)
    for k in ((-1, 1) if spread else ()):
        tap_handle(a, at + s * k * spread, mat, handles, node, 20 * k)


def tap_handle(a, at, mat="chrome", style="cross", node="Body", turn=0, r=0.026, h=0.045):
    at = V(at)
    a.lathe(mat, [(0, 0), (r * 0.8, 0), (r * 0.8, 0.004), (r * 0.5, 0.009), (r * 0.42, h * 0.7), (0, h * 0.7)], at, n=16, node=node)
    if style == "cross":
        for q in (0, 90):
            t = math.radians(q + turn)
            e = V((math.cos(t), math.sin(t), 0)) * r
            a.add(geo.sweep([at + e * -1 + V((0, 0, h * 0.85)), at + e * -0.4 + V((0, 0, h * 0.85)), at + e * 0.4 + V((0, 0, h * 0.85)), at + e + V((0, 0, h * 0.85))], geo.circle(0.0048, 8), up=(0, 0, 1), scale=[1.15, 0.8, 0.8, 1.15]), mat, node=node)
        a.lathe(mat, [(0, 0), (0.010, 0), (0.011, 0.007), (0.008, 0.013), (0, 0.014)], at + V((0, 0, h * 0.76)), n=14, node=node)
    else:
        t = math.radians(turn)
        a.add(geo.sweep([at + V((0, 0, h * 0.8)), at + V((math.cos(t), math.sin(t), 0.25)) * r * 2.2 + V((0, 0, h * 0.85))], geo.rrect(0.016, 0.008, 0.003), up=(0, 0, 1), scale=[1, 0.7]), mat, node=node)


def foot(a, at, r=0.016, h=0.02, mat="black", stem="zinc"):
    """Levelling foot; `at` is on the ground."""
    at = V(at)
    a.lathe(mat, [(0, 0), (r * 0.94, 0), (r, 0.002), (r, h * 0.35), (r * 0.6, h * 0.55), (0, h * 0.55)], at, n=16)
    a.cyl(stem, r * 0.32, h * 0.6, at + V((0, 0, h * 0.75)), n=10, bevel=0)


def caster(a, at, r=0.05, w=0.026, turn=0.0, tyre="rubber", hub="gray", steel="zinc", brake=False, plate=True, node="Body"):
    """Swivel caster; `at` is the mounting face above it, `r` the wheel radius, turn its swivel."""
    R = Matrix.Rotation(math.radians(turn), 3, "Z")
    at = V(at)
    top = at.z
    c = V((0, r * 0.45, r - top))  # wheel centre relative to mount, ground at 0
    f = lambda p: at + R @ V(p)
    if plate:
        a.add(geo.plate(geo.rrect(r * 1.5, r * 1.25, 0.004), 0.003, r=0.0008), steel, f((0, 0, -0.0015)), R, node=node)
    a.lathe(steel, [(0, 0), (r * 0.42, 0), (r * 0.46, 0.004), (r * 0.42, 0.012), (0, 0.012)], f((0, 0, -0.015)), n=18, node=node)
    fork = top - r
    for s in (-1, 1):
        o = [(-r * 0.40, -0.013), (r * 0.40, -0.013), (r * 0.62, -fork + r * 0.1), (r * 0.45, -fork - r * 0.22), (r * 0.18, -fork - r * 0.05)]
        ob = geo.plate(geo.fillet(o[::-1], r * 0.12, 3, True), 0.0028, r=0.0006)
        a.add(ob, steel, f((s * (w / 2 + 0.004), 0, 0)), R @ geo.aim((1, 0, 0), (0, 0, 1)), node=node)
    a.lathe(tyre, [(r * 0.70, -w / 2), (r * 0.93, -w / 2), (r, -w * 0.30), (r, w * 0.30), (r * 0.93, w / 2), (r * 0.70, w / 2), (r * 0.70, -w / 2)], f(c), R @ V((1, 0, 0)), 26, 40, node=node)
    a.lathe(hub, [(0, -w * 0.44), (r * 0.22, -w * 0.44), (r * 0.26, -w * 0.2), (r * 0.70, -w * 0.28), (r * 0.70, w * 0.28), (r * 0.26, w * 0.2), (r * 0.22, w * 0.44), (0, w * 0.44)], f(c), R @ V((1, 0, 0)), 22, 40, node=node)
    for s in (-1, 1):
        a.bolt(steel, f((s * (w / 2 + 0.0055), c.y, c.z)), R @ V((s, 0, 0)), r * 0.13, washer=False, node=node)
    if brake:
        a.add(geo.rounded_box((w * 1.2, r * 0.8, 0.003), 0.001, 1), "red", f((0, r * 1.05, -fork * 0.35)), R @ Matrix.Rotation(math.radians(-24), 3, "X"), node=node)


def leg_frame(a, mat, x0, x1, y0, y1, z1, s=0.03, z0=0.0, rails=(), r=0.002, feet="black", inset=0.0, up_rail=True, **kw):
    """Four square legs with rails at the listed heights and plastic end caps."""
    for x in (x0 + s / 2, x1 - s / 2):
        for y in (y0 + s / 2, y1 - s / 2):
            a.slab(mat, x - s / 2, x + s / 2, y - s / 2, y + s / 2, z0 + (0.006 if feet else 0), z1, r, **kw)
            if feet:
                a.slab(feet, x - s / 2 - 0.001, x + s / 2 + 0.001, y - s / 2 - 0.001, y + s / 2 + 0.001, z0, z0 + 0.014, 0.0015)
    for z in ((z1 - s * 0.5,) if up_rail else ()) + tuple(rails):
        for y in (y0 + s / 2, y1 - s / 2):
            a.bar(mat, (x0 + s, y, z), (x1 - s, y, z), s * 0.8, s * 0.9, r, **kw)
        for x in (x0 + s / 2, x1 - s / 2):
            a.bar(mat, (x, y0 + s, z), (x, y1 - s, z), s * 0.8, s * 0.9, r, **kw)


# ---------------------------------------------------------------- timber

def plank(a, mat, p, q, w, t, up=(0, 0, 1), bow=0.0, twist=0.0, rough=0.0012, seed=None, split=0.0, seg=8, **kw):
    """A sawn board from p to q: slight bow, wandering edges, square-cut ends. `up` is the direction
    of its thickness t."""
    p, q = V(p), V(q)
    L = (q - p).length
    d = (q - p) / L
    u = V(up)
    if abs(d.dot(u)) > 0.98:
        u = V((0, 1, 0)) if abs(d.y) < 0.9 else V((1, 0, 0))
    u = (u - d * u.dot(d)).normalized()
    m = Matrix((d, u.cross(d), u)).transposed()
    k = a.rng.random() * 50 if seed is None else seed
    c = min(t * 0.16, 0.003)
    rings = []
    for i in range(seg + 1):
        f = i / seg
        x = -L / 2 + L * f
        b = bow * (1 - (2 * f - 1) ** 2)
        tw = math.radians(twist) * (f - 0.5)
        ring = []
        for yy, zz in ((-w / 2 + c, -t / 2), (w / 2 - c, -t / 2), (w / 2, -t / 2 + c), (w / 2, t / 2 - c), (w / 2 - c, t / 2), (-w / 2 + c, t / 2), (-w / 2, t / 2 - c), (-w / 2, -t / 2 + c)):
            n1 = noise.noise(V((x * 3.1 + k, yy * 4, zz * 9 + k))) * rough * 2.2
            n2 = noise.noise(V((x * 2.7 - k, yy * 4 + 9, zz * 9))) * rough * 1.4
            y2, z2 = yy + n1, zz + n2 + b
            ring.append((x, y2 * math.cos(tw) - z2 * math.sin(tw), y2 * math.sin(tw) + z2 * math.cos(tw)))
        rings.append(ring)
    return a.add(geo.smooth(geo.grid_skin(rings, True, (True, True)), 34), mat, (p + q) / 2, m, **kw)


def nails(a, pts, normal=(0, 0, 1), r=0.0035, mat="iron", node="Body"):
    for p in pts:
        a.lathe(mat, [(0, 0), (r, 0), (r * 0.9, 0.0009), (0, 0.0013)], p, normal, 8, texel=0.6, node=node)


# ---------------------------------------------------------------- pipework and machinery

def flange(a, mat, at, axis, r, t=0.012, pipe=None, bolts=6, steel="steel", node="Body"):
    """Two mating plates with a gasket and a ring of bolts, centred on `at`."""
    ax = V(axis).normalized()
    at = V(at)
    for s in (-1, 1):
        a.lathe(mat, [(0, 0.001), (r, 0.001), (r, t - 0.001), (r - 0.001, t), ((pipe or r * 0.6) * 1.18, t), ((pipe or r * 0.6) * 1.02, t * 1.9), (0, t * 1.9)], at, ax * s, 28, 40, node=node)
    a.lathe("rubber", [(0, -0.0012), (r * 0.96, -0.0012), (r * 0.96, 0.0012), (0, 0.0012)], at, ax, 24, texel=0.6, node=node)
    m = geo.aim(ax)
    for i in range(bolts):
        g = 2 * math.pi * (i + 0.5) / bolts
        o = m @ V((math.cos(g), math.sin(g), 0)) * r * 0.80
        for s in (-1, 1):
            a.bolt(steel, at + o + ax * s * t, ax * s, min(0.011, r * 0.11), washer=False, node=node)


def handwheel(a, mat, at, axis=(0, 0, 1), r=0.09, stem=0.07, spokes=5, steel="steel", node="Body"):
    """Cast valve wheel; `at` is where the stem leaves the bonnet."""
    ax = V(axis).normalized()
    m = geo.aim(ax)
    c = V(at) + ax * stem
    a.cyl(steel, r * 0.10, stem * 1.18, V(at) + ax * stem * 0.59, ax, 12, node=node)
    ring = [c + m @ V((r * math.cos(t), r * math.sin(t), 0)) for t in [2 * math.pi * i / 28 for i in range(28)]]
    a.tube(mat, ring, r * 0.095, 9, closed=True, node=node)
    a.lathe(mat, [(0, -r * 0.10), (r * 0.22, -r * 0.10), (r * 0.24, 0), (r * 0.20, r * 0.10), (0, r * 0.10)], c, ax, 16, node=node)
    for i in range(spokes):
        t = 2 * math.pi * i / spokes
        d = m @ V((math.cos(t), math.sin(t), 0))
        a.rod(mat, c + d * r * 0.18, c + d * r * 0.97, r * 0.062, 8, node=node)
    a.bolt(steel, c + ax * r * 0.10, ax, r * 0.11, washer=False, node=node)


def gate_valve(a, body, at, axis=(1, 0, 0), up=(0, 0, 1), r=0.04, wheel="red", node="Body"):
    """Flanged gate valve: bulged body, bolted bonnet, yoke and handwheel."""
    ax, u, at = V(axis).normalized(), V(up).normalized(), V(at)
    a.lathe(body, [(0, -r * 2.3), (r * 1.05, -r * 2.3), (r * 1.05, -r * 1.5), (r * 1.5, -r * 0.9), (r * 1.65, 0), (r * 1.5, r * 0.9), (r * 1.05, r * 1.5), (r * 1.05, r * 2.3), (0, r * 2.3)], at, ax, 26, 50, node=node)
    for s in (-1, 1):
        a.lathe(body, [(0, 0), (r * 1.75, 0), (r * 1.75, r * 0.3), (0, r * 0.3)], at + ax * s * r * 2.3 - ax * (r * 0.15), ax, 26, node=node)
    a.lathe(body, [(0, 0), (r * 1.1, 0), (r * 1.0, r * 1.5), (r * 1.5, r * 1.6), (r * 1.5, r * 2.0), (r * 0.7, r * 2.1), (r * 0.55, r * 3.2), (r * 0.42, r * 3.3), (0, r * 3.3)], at, u, 24, 40, node=node)
    m = geo.aim(u)
    for i in range(6):
        g = 2 * math.pi * i / 6
        a.bolt("steel", at + m @ V((math.cos(g) * r * 1.27, math.sin(g) * r * 1.27, r * 2.0)), u, r * 0.17, washer=False, node=node)
    handwheel(a, wheel, at + u * r * 3.3, u, r * 1.9, r * 1.1, node=node)


def vessel(a, mat, p, q, r, dish=0.28, n=40, seams=2, t=0.004, bead=None, node="Body", texel=1.0):
    """A welded cylinder with dished heads between p and q (overall length)."""
    p, q = V(p), V(q)
    L = (q - p).length
    h = r * dish
    prof = [(0, 0)]
    for i in range(1, 8):
        t0 = math.pi / 2 * i / 7
        prof.append((r * math.sin(t0) ** 0.72, h * (1 - math.cos(t0) ** 1.0)))
    prof += [(r, h + 0.012), (r, L / 2)]
    prof = prof + [(x, L - z) for x, z in prof[::-1][1:]]
    ax = (q - p).normalized()
    a.lathe(mat, prof, p, ax, n, 40, node=node, texel=texel)
    for i in range(seams):
        f = (h + 0.012) if i == 0 else L - h - 0.012 if i == seams - 1 else h + (L - 2 * h) * i / (seams - 1)
        a.lathe(bead or mat, [(r - 0.001, -t), (r + t * 0.45, -t * 0.5), (r + t * 0.45, t * 0.5), (r - 0.001, t)], p + ax * f, ax, n, 60, node=node, texel=0.6)


def motor(a, mat, at, axis=(1, 0, 0), r=0.10, l=0.26, up=(0, 0, 1), feet=True, fins=18, node="Body", base=None):
    """Totally enclosed electric motor: finned barrel, end bells, fan cowl, terminal box, feet."""
    ax, at = V(axis).normalized(), V(at)
    m = geo.aim(ax, up)
    f = lambda x, y, z: at + m @ V((x, y, z))
    a.lathe(mat, [(0, -l * 0.42), (r * 0.86, -l * 0.42), (r * 0.86, l * 0.40), (0, l * 0.40)], at, ax, 30, node=node)
    for i in range(fins):
        g = 2 * math.pi * (i + 0.5) / fins
        if math.sin(g) > 0.80 or math.sin(g) < -0.86:
            continue
        a.add(geo.rounded_box((r * 0.045, r * 0.17, l * 0.66), 0.0008, 1), mat, f(math.cos(g) * r * 0.93, math.sin(g) * r * 0.93, -l * 0.02), m @ Matrix.Rotation(g - math.pi / 2, 3, "Z"), node=node, texel=0.7)
    a.lathe(mat, [(0, l * 0.5), (r * 0.30, l * 0.5), (r * 0.34, l * 0.46), (r * 0.80, l * 0.43), (r * 0.98, l * 0.40), (r * 0.98, l * 0.34), (r * 0.8, l * 0.34)], at, ax, 30, 40, node=node)
    a.lathe(mat, [(r * 0.8, -l * 0.34), (r * 0.99, -l * 0.34), (r * 0.99, -l * 0.46), (r * 0.90, -l * 0.5), (0, -l * 0.5)], at, ax, 30, 40, node=node)
    for i in range(3):
        a.lathe("void", [(r * (0.28 + i * 0.2), 0), (r * (0.36 + i * 0.2), 0), (r * (0.36 + i * 0.2), 0.0008), (r * (0.28 + i * 0.2), 0.0008)], at - ax * (l * 0.5 + 0.0002), -ax, 24, texel=0.4, node=node)
    a.add(geo.rounded_box((r * 0.62, r * 0.5, l * 0.30), 0.004, 2), mat, f(0, r * 1.06, l * 0.06), m, node=node)
    a.add(geo.rounded_box((r * 0.68, r * 0.07, l * 0.33), 0.002, 1), mat, f(0, r * 1.33, l * 0.06), m, node=node)
    for sx in (-1, 1):
        for sz in (-1, 1):
            a.bolt("steel", f(sx * r * 0.27, r * 1.365, l * 0.06 + sz * l * 0.13), m @ V((0, 1, 0)), r * 0.045, "pan", False, node=node)
    a.rod("steel", at + ax * l * 0.48, at + ax * l * 0.68, r * 0.16, 16, node=node)
    if feet:
        drop = base if base is not None else r * 1.12
        for s in (-1, 1):
            a.add(geo.rounded_box((r * 0.46, r * 0.09, l * 0.56), 0.002, 1), mat, f(s * r * 0.80, -drop + r * 0.045, 0), m, node=node)
            a.add(geo.rounded_box((r * 0.08, drop * 0.66, l * 0.5), 0.002, 1), mat, f(s * r * 0.62, -drop * 0.66, 0), m, node=node)
            for z in (-1, 1):
                a.bolt("steel", f(s * r * 0.90, -drop + r * 0.09, z * l * 0.2), m @ V((0, 1, 0)), r * 0.075, node=node)


def conduit(a, pts, r=0.011, mat="zinc", bend=0.06, clips=(), normal=F, node="Body"):
    """Rigid conduit with saddle clips at the listed points."""
    a.tube(mat, pts, r, 10, bend, node=node)
    for c, ax in clips:
        n = V(normal)
        side = n.cross(V(ax)).normalized()
        a.add(geo.plate(geo.rrect(r * 6.4, 0.016, 0.003), 0.002, r=0.0005), mat, V(c) - n * (r * 0.9) + n * 0.001, geo.aim(n, ax), node=node)
        for s in (-1, 1):
            a.bolt("steel", V(c) - n * r * 0.9 + n * 0.002 + side * s * r * 2.3, n, 0.0035, "pan", False, node=node)
        a.tube(mat, [V(c) + side * r * 1.15 * math.cos(t) + n * r * 1.15 * math.sin(t) for t in [math.pi * k / 8 for k in range(9)]], 0.0018, 6, node=node)


# ---------------------------------------------------------------- wheels

def tyre(a, at, axis, r, w, rim=0.6, mat="rubber", hub="steel", lugs=26, depth=0.012, style="car", n=44, node="Body", flat=0.0, dish=0.25, nuts=5, back=True, texel=1.0):
    """Road wheel: carcass with shoulders, tread blocks, rim with dish, slots and nuts. The outer
    side points along `axis`. `flat` squashes the tread where it meets the ground."""
    ax, at = V(axis).normalized(), V(at)
    R, h = r * rim, w / 2
    prof = [(R * 0.98, -h * 0.80), (R * 1.04, -h * 0.92), (R + (r - R) * 0.45, -h), (r - (r - R) * 0.18, -h * 0.90), (r - depth, -h * 0.74),
            (r - depth, h * 0.74), (r - (r - R) * 0.18, h * 0.90), (R + (r - R) * 0.45, h), (R * 1.04, h * 0.92), (R * 0.98, h * 0.80)]
    ob = geo.lathe(prof, n, (False, False), 40)
    m = geo.aim(ax, (0, 0, 1))
    blocks = []
    rows = {"car": ((-0.62, 0.22, 0.0), (-0.22, 0.28, 0.5), (0.22, 0.28, 0.0), (0.62, 0.22, 0.5)), "truck": ((-0.56, 0.34, 0.0), (0.0, 0.40, 0.5), (0.56, 0.34, 0.0)),
            "lug": ((-0.42, 0.74, 0.0), (0.42, 0.74, 0.5)), "slick": ()}[style]
    for c, ww, ph in rows:
        for i in range(lugs):
            g = 2 * math.pi * (i + ph) / lugs
            al = 2 * math.pi * r / lugs * (0.80 if style != "lug" else 0.46)
            b = geo.rounded_box((ww * h * 1.0, al, depth * 1.6), depth * 0.16, 1, (0.94, 0.94))
            tilt = {"lug": 24 * (1 if c < 0 else -1), "car": 8 * (1 if c < 0 else -1)}.get(style, 0)
            q = Matrix.Rotation(g, 3, "Z") @ geo.aim((1, 0, 0), (0, 1, 0)) @ Matrix.Rotation(math.radians(tilt), 3, "Z")
            blocks.append(geo.place(b, Matrix.Rotation(g, 3, "Z") @ V((r - depth * 0.85, 0, 0)) + V((0, 0, c * h)), q))
    # aim((1,0,0),(0,1,0)) maps local x to -z or z (across the tread) and local z outwards.
    for o in [ob] + blocks:
        if o is not ob:
            while o.data.uv_layers:
                o.data.uv_layers.remove(o.data.uv_layers[0])
        o.data.transform(m.to_4x4())
        if flat:
            for v in o.data.vertices:
                lim = -(r - flat)
                if v.co.z < lim:
                    over = lim - v.co.z
                    v.co.z = lim + over * 0.02
                    v.co += ax * (over * 0.5 * math.copysign(1, v.co.dot(ax)) * (0.3 + abs(v.co.dot(ax)) / h))
        a.add(o, mat, at, node=node, texel=texel * (1 if o is ob else 0.7))
    # Rim: barrel lips, dished disc, hub, hand holes and nuts.
    d = h * (1 - dish * 2)
    a.lathe(hub, [(R * 0.90, -h * 0.80), (R * 1.03, -h * 0.82), (R * 1.03, -h * 0.74), (R * 0.95, -h * 0.66), (R * 0.90, -h * 0.5), (R * 0.90, h * 0.5), (R * 0.95, h * 0.66), (R * 1.03, h * 0.74), (R * 1.03, h * 0.82), (R * 0.97, h * 0.82), (R * 0.90, h * 0.70), (R * 0.86, h * 0.5), (R * 0.84, d * 0.8),
                  (R * 0.74, d * 0.6), (R * 0.50, d * 0.9), (R * 0.40, d * 0.86), (R * 0.36, d * 0.80), (R * 0.22, d * 0.80), (R * 0.21, d * 0.80 + R * 0.12), (R * 0.15, d * 0.80 + R * 0.16), (0, d * 0.80 + R * 0.16)], at, ax, 36, 40, node=node, texel=texel)
    if back:
        a.lathe("void", [(0, 0), (R * 0.9, 0), (R * 0.9, 0.004), (0, 0.004)], at - ax * h * 0.55, ax, 18, texel=0.2, node=node)
    for i in range(nuts):
        g = 2 * math.pi * i / nuts + 0.3
        a.bolt("steel", at + m @ V((math.cos(g) * R * 0.30, math.sin(g) * R * 0.30, d * 0.80)), ax, R * 0.045, washer=False, node=node)
    holes = max(6, nuts)
    for i in range(holes):
        g = 2 * math.pi * (i + 0.5) / holes
        a.add(geo.plate(geo.rrect(R * 0.17, R * 0.12, R * 0.05), 0.002), "void", at + m @ V((math.cos(g) * R * 0.66, math.sin(g) * R * 0.66, d * 0.71)), m @ Matrix.Rotation(g + math.pi / 2, 3, "Z") @ Matrix.Rotation(math.radians(-18 if d > 0 else 18), 3, "X"), texel=0.4, node=node)


# ---------------------------------------------------------------- cloth

def drape(points, faces, pins=(), hard=(), frames=45, stiff=18.0, gravity=1.0, thick=0.0, keep=None, size=0.006, self_hit=False, pressure=None):
    """Settle a cloth grid over obstacles with Blender's solver and return the object.
    pins are vertex indices held in place; hard are objects to fall on (removed afterwards)."""
    sc = bpy.context.scene
    ob = geo.mesh_obj("cloth", points, faces)
    if pins:
        g = ob.vertex_groups.new(name="pin")
        g.add(list(pins), 1.0, "REPLACE")
    m = ob.modifiers.new("cloth", "CLOTH")
    s = m.settings
    s.quality = 6
    s.mass = 0.35
    s.tension_stiffness = s.compression_stiffness = stiff
    s.shear_stiffness = stiff * 0.6
    s.bending_stiffness = 0.4
    s.tension_damping = s.compression_damping = 12
    s.effector_weights.gravity = gravity
    if pressure is not None:
        s.use_pressure, s.uniform_pressure_force = True, pressure
    if pins:
        s.vertex_group_mass = "pin"
    m.collision_settings.distance_min = size
    m.collision_settings.use_self_collision = self_hit
    m.collision_settings.self_distance_min = size
    m.collision_settings.collision_quality = 4
    for h in hard:
        c = h.modifiers.new("hit", "COLLISION")
        h.collision.thickness_outer = size
        h.collision.cloth_friction = 18
    m.point_cache.frame_end = frames + 2
    for f in range(1, frames + 1):
        sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    ob.modifiers.clear()
    ob.data = me
    sc.frame_set(1)
    for h in hard:
        bpy.data.objects.remove(h)
    if keep:
        for v in me.vertices:
            v.co = keep(v.co)
    if thick:
        geo.modify(ob, ("SOLIDIFY", {"thickness": thick, "offset": 0}))
    return geo.smooth(ob, 70)


def sheet_grid(w, d, nx, ny, at=(0, 0, 0), jitter=0.0, seed=1):
    """Points and faces of a flat cloth w by d."""
    pts = [V((at[0] - w / 2 + w * i / nx, at[1] - d / 2 + d * j / ny, at[2] + jitter * noise.noise(V((i * 0.31, j * 0.31, seed))))) for j in range(ny + 1) for i in range(nx + 1)]
    f = [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(ny) for i in range(nx)]
    return pts, f


def proxy(size, at, r=0.01):
    """An invisible block for cloth to land on."""
    return geo.place(geo.rounded_box(size, r, 2), at)


def cushion(a, mat, size, at, rot=(0, 0, 0), r=None, crown=None, lump=0.006, sag=0.0, n=(14, 12, 5), piping=None, seed=3, pinch=0.05, pr=0.004, node="Body", gather=0.002):
    """A stuffed pad with optional piping along both seams."""
    r = r or min(size) * 0.36
    crown = crown or (size[0] * 0.02, size[1] * 0.02, size[2] * 0.12)
    s = geo.Soft(size, r, crown, sag, lump, seed, pinch, gather)
    a.add(s.mesh(n), mat, at, rot, node=node)
    if piping:
        m = rot.to_matrix() if hasattr(rot, "to_matrix") else rot if isinstance(rot, Matrix) else None
        for side in (1, -1):
            ob = geo.tube(s.seam(side, 12, pr * 0.3), pr, 6, True)
            a.add(ob, piping, at, rot if m is None else m, node=node)
    return s


def strap(a, mat, pts, w=0.025, t=0.0016, up=None, node="Body", smooth=6, **kw):
    """Webbing laid along points; `up` points away from the surface beneath."""
    path = geo.spline(pts, smooth) if len(pts) > 2 else [V(p) for p in pts]
    a.add(geo.sweep(path, geo.rrect(w, t, t * 0.45, 2), up=up), mat, node=node, **kw)


# ---------------------------------------------------------------- clutter

def paper_stack(a, at, w=0.21, d=0.297, h=0.02, turn=0.0, seed=1, sheets=3, node="Body"):
    """Loose sheets over a squared pile; the top one is typed and annotated."""
    at = V(at)
    if h > 0.004:
        a.box("paper", (w, d, h), at + V((0, 0, h / 2)), (0, 0, turn), r=0.0008, seg=1, node=node)
    ops = [["text", 14, 16, ["TRANSFER RECORD", "SHIFT LOG", "INVENTORY", "NOTICE TO STAFF"][seed % 4], 7, "2b2b2b", "cond", "lm", 0.4], ["rows", 14, 30, 180, 20, 10, "9a9688", 0.3], ["scrawl", 16, 27, 150, 9, 10, "2c3656", seed], ["box", 14, 246, 60, 24, None, "6d6a60", 0.5]]
    path, k = a.art("sheet", w=210, h=297, ops=ops, bg="d0c9b4")
    for i in range(sheets):
        g = turn + a.rng.uniform(-14, 14)
        o = V((a.rng.uniform(-0.02, 0.02), a.rng.uniform(-0.02, 0.02), h + 0.0005 + i * 0.0007))
        up = Matrix.Rotation(math.radians(g), 3, "Z") @ V((0, 1, 0))
        a.label(path, at + o, (w, d), (0, 0, 1), up, thick=0.0004, r=0.0005, texel=1.0, node=node, rough=0.9)


def book(a, at, size, rot=(0, 0, 0), color=None, title=None, node="Body"):
    """A hardback: boards, rounded spine, page block. size is (thickness, depth, height), spine to -y."""
    t, d, h = size
    color = color or a.rng.choice(("5a2a22", "2d3d4b", "3e4a34", "6b5a3a", "43363f", "7a6f58", "2b2b2d", "71452b"))
    key = "book_" + color
    if key not in a.surfaces:
        from .surface import fabric
        a.mat(key, fabric(color, weave=0.0012, wear=0.55, dirt=0.35, stain=0.3, fuzz=0.2), 0.0015)
    R = geo.Euler([math.radians(x) for x in rot]).to_matrix()
    at = V(at)
    a.box("paper", (t - 0.004, d - 0.006, h - 0.008), at + R @ V((0, -0.001, 0)), rot, r=0, node=node, texel=0.7)
    for s in (-1, 1):
        a.box(key, (0.0022, d, h), at + R @ V((s * (t / 2 - 0.0011), 0, 0)), rot, r=0.0008, seg=1, node=node)
    sp = geo.sweep([(0, 0, -h / 2), (0, 0, h / 2)], [(math.sin(u) * t / 2, -math.cos(u) * 0.004) for u in [-math.pi / 2 + math.pi * k / 6 for k in range(7)]] + [(t / 2, 0.003), (-t / 2, 0.003)], up=(0, 1, 0))
    a.add(sp, key, at + R @ V((0, -d / 2 + 0.001, 0)), R, node=node)


def carton(a, size, at, turn=0.0, mark=None, node="Body", tape=True, mat="card", lid=True):
    """A shipping box with flap seam, tape, rounded crush at the corners and printed marks."""
    w, d, h = size
    at = V(at)
    R = Matrix.Rotation(math.radians(turn), 3, "Z")
    f = lambda x, y, z: at + R @ V((x, y, z))
    s = geo.Soft(size, 0.004, (0.004, 0.004, 0.003), 0.004, 0.002, a.rng.randint(1, 90))
    a.add(s.mesh((6, 6, 5)), mat, f(0, 0, h / 2), R, node=node)
    if lid:
        a.add(geo.rounded_box((w * 0.97, 0.0022, 0.0012), 0), "void", f(0, 0, h + 0.0012), R, node=node, texel=0.5)
    if tape:
        key = "tape_brown"
        if key not in a.surfaces:
            from .surface import plastic
            a.mat(key, plastic("8a6a3c", 0.28, wear=0.3, dirt=0.35, texture=0.1), 0.0004)
        a.add(geo.rounded_box((w * 1.0, 0.05, 0.0006), 0), key, f(0, 0, h + 0.0034), R, node=node)
        for s2 in (-1, 1):
            a.add(geo.rounded_box((0.0006, 0.05, h * 0.22), 0), key, f(s2 * (w / 2 + 0.0044), 0, h * 0.89), R, node=node)
    if mark:
        a.text(mark, f(0, -d / 2 - 0.004, h * 0.55), min(h * 0.16, w * 0.12, w * 1.15 / len(mark)), "33291f", "cond", R @ V((0, -1, 0)), mats=(mat,), wear=0.25, depth=0.012, alpha=0.8)


def bottle(a, mat, at, r=0.035, h=0.2, neck=0.4, cap="white", node="Body", rot=(0, 0, 0), label=None, n=18):
    """Round bottle with shoulder, neck and cap."""
    R = geo.Euler([math.radians(x) for x in rot]).to_matrix()
    at = V(at)
    b = h * 0.62
    a.add(geo.lathe([(0, 0), (r * 0.92, 0), (r, r * 0.12), (r, b), (r * 0.9, b + r * 0.35), (r * neck, b + r * 0.95), (r * neck, h * 0.92), (0, h * 0.92)], n, (False, False), 46), mat, at, R, node=node, grain="z")
    a.add(geo.lathe([(0, h * 0.87), (r * neck * 1.25, h * 0.87), (r * neck * 1.25, h * 0.99), (r * neck * 1.1, h), (0, h)], n, (False, False)), cap, at, R, node=node, grain="z")
    if label:
        key = "lab_" + label
        if key not in a.surfaces:
            from .surface import paper
            a.mat(key, paper(label, 0.6, 0.4), 0.0005)
        a.add(geo.lathe([(r * 1.004, b * 0.18), (r * 1.016, b * 0.185), (r * 1.016, b * 0.80), (r * 1.004, b * 0.805)], n, (False, False), 60), key, at, R, node=node, grain="z")


def can(a, mat, at, r=0.037, h=0.11, rot=(0, 0, 0), node="Body", top="zinc"):
    """Food tin: paper-wrapped or painted body with beaded rims."""
    R = geo.Euler([math.radians(x) for x in rot]).to_matrix()
    a.add(geo.lathe([(r * 0.985, 0.004), (r * 0.985, h - 0.004)], 20, (False, False)), mat, at, R, node=node, grain="z")
    for z0, s in ((0, 1), (h, -1)):
        a.add(geo.lathe([(0, z0 + s * 0.003), (r * 0.9, z0 + s * 0.003), (r * 0.94, z0), (r, z0 + s * 0.001), (r, z0 + s * 0.004), (r * 0.98, z0 + s * 0.006)], 20, (False, False), 50), top, at, R, node=node, grain="z")


def screen(a, at, w, h, normal=F, up=(0, 0, 1), body="black", depth=0.02, bezel=0.014, glass="screen", node="Body", lit=None, r=0.004):
    """A flat display: housing, bezel and glass."""
    f, R = fr(at, normal, up)
    a.add(geo.plate(geo.rrect(w, h, r), depth, r=min(0.003, depth * 0.3), seg=2), body, f(0, 0, -depth / 2), R, node=node)
    a.add(geo.plate(geo.rrect(w, h, r), 0.004, [geo.rrect(w - bezel * 2, h - bezel * 2, 0.002)], 0.001), body, f(0, 0, 0.002), R, node=node)
    a.add(geo.plate(geo.rrect(w - bezel * 2, h - bezel * 2, 0.002), 0.001), lit or glass, f(0, 0, 0.0007), R, node=node, texel=0.8)


def keyboard(a, at, w=0.44, d=0.14, turn=0.0, body="ivory", keys="ivory", node="Body", tilt=4):
    """Full-size keyboard with individual key rows."""
    R = Matrix.Rotation(math.radians(turn), 3, "Z") @ Matrix.Rotation(math.radians(tilt), 3, "X")
    at = V(at)
    f = lambda x, y, z: at + R @ V((x, y, z))
    a.add(geo.rounded_box((w, d, 0.016), 0.004, 2), body, f(0, 0, 0.012), R, node=node)
    u = w / 23.2
    for row in range(6):
        y = d / 2 - 0.018 - row * (d - 0.03) / 5.4
        blocks = [(0.6, 15), (16.1, 3), (19.6, 3.0)] if row else [(0.6, 1), (2.6, 4), (7.1, 4), (11.6, 4), (16.1, 3)]
        for x0, n in blocks:
            if row == 5 and n == 15:
                cells = [(0, 1.4), (1.4, 1.2), (2.6, 1.2), (3.8, 6.2), (10.0, 1.2), (11.2, 1.2), (12.4, 2.6)]
            elif n == 15 and row:
                cells = [(0, 0.9 + row * 0.22)] + [(0.9 + row * 0.22 + i, 1) for i in range(12)] + [(12.9 + row * 0.22, 2.1 - row * 0.22)]
            else:
                cells = [(i, 1) for i in range(int(n))]
            for c, cw in cells:
                a.add(geo.rounded_box((u * cw * 0.88, u * 0.84, 0.009), 0.0012, 1, (0.86, 0.84)), keys, f(-w / 2 + (x0 + c + cw / 2) * u, y, 0.0225), R, node=node, texel=0.8)
