"""Fabrication parts shared by many assets: louvres, hinges, latches, gauges, grilles, cable."""
import math
from mathutils import Vector, Matrix
from . import geo


def facing(at, normal, up=(0, 0, 1)):
    """Maps (right, up, out) in front of a panel to world space."""
    m = geo.aim(normal, up)
    at = Vector(at)
    return lambda x, y, z=0.0: at + m @ Vector((x, y, z))


def louvre(a, mat, at, w, h=0.045, d=0.018, normal=(0, -1, 0), dark=None, **kw):
    """A pressed louvre: the sheet bulges out and down, closed at both ends, open below."""
    cols, rows = 8, 4
    rings = []
    for i in range(cols + 1):
        x = -w / 2 + w * i / cols
        e = min(1.0, min(i, cols - i) / 1.6)
        e = math.sin(e * math.pi / 2)
        col = []
        for k in range(rows + 1):
            t = k / rows
            z = d * e * math.sin(t * math.pi * 0.5) ** 1.4
            col.append((x, h / 2 - h * t, z))
        col.append((x, -h / 2 + 0.002, d * e * 0.82))
        col.append((x, -h / 2 + h * 0.16, d * e * 0.60))
        rings.append(col)
    ob = geo.smooth(geo.grid_skin(rings, False), 50)
    a.add(ob, mat, at, geo.aim(normal), **kw)
    if dark:
        f = facing(at, normal)
        a.add(geo.rounded_box((w * 0.84, h * 0.26, 0.0016), 0), dark, f(0, -h * 0.35, 0.0008), geo.aim(normal), texel=0.5, **kw)


def hinge(a, mat, at, normal=(0, -1, 0), along=(0, 0, 1), h=0.09, r=0.008, **kw):
    """A barrel hinge with three knuckles and a pin."""
    v = Vector(along)
    for k, (o, l) in enumerate(((-0.34, 0.31), (0.0, 0.33), (0.34, 0.31))):
        a.cyl(mat, r, h * l, Vector(at) + v * h * o + Vector(normal) * r * 0.6, along, 12, 0.001, **kw)
    a.cyl(mat, r * 0.6, h * 1.08, Vector(at) + Vector(normal) * r * 0.6, along, 10, 0.001, **kw)


def paddle(a, body, dark, steel, at, w=0.13, h=0.10, normal=(0, -1, 0), **kw):
    """A recessed paddle latch: flange, dish, lifting blade and key barrel."""
    f, R = facing(at, normal), geo.aim(normal)
    a.add(geo.plate(geo.rrect(w, h, 0.014), 0.005, [geo.rrect(w * 0.80, h * 0.72, 0.010)], 0.0012), steel, f(0, 0, 0.0025), R, **kw)
    a.add(geo.plate(geo.rrect(w * 0.82, h * 0.74, 0.010), 0.002), dark, f(0, 0, 0.0008), R, **kw)
    blade = geo.sweep([(-w * 0.30, 0, 0), (w * 0.30, 0, 0)], [p for p in geo.fillet([(-0.0, 0.0), (h * 0.30, 0.002), (h * 0.44, 0.010), (h * 0.42, 0.0125), (h * 0.26, 0.0065), (0.0, 0.004)], 0.002, 3, True)], up=(0, 0, 1))
    a.add(blade, steel, f(-w * 0.05, h * 0.24, 0.002), R @ Matrix.Rotation(0, 3, "Z"), **kw)
    a.lathe(steel, [(0, 0), (0.0085, 0), (0.0085, 0.005), (0.007, 0.0065), (0, 0.0065)], f(w * 0.30, -h * 0.02, 0.001), normal, 16, **kw)
    a.add(geo.rounded_box((0.0022, 0.009, 0.002), 0), dark, f(w * 0.30, -h * 0.02, 0.0075), R, **kw)


def gauge(a, ring, face, at, r=0.032, normal=(0, -1, 0), glass=None, **kw):
    """A dial in a rolled bezel. Print the face with a decal."""
    a.lathe(ring, [(r * 0.86, 0), (r, 0), (r * 1.06, r * 0.10), (r, r * 0.30), (r * 0.90, r * 0.32), (r * 0.86, r * 0.18), (r * 0.86, 0)], at, normal, 28, 50, **kw)
    a.lathe(face, [(0, 0.0015), (r * 0.87, 0.0015), (r * 0.87, 0.0)], at, normal, 24, texel=4.0, **kw)
    if glass:
        a.lathe(glass, [(r * 0.87, r * 0.20), (r * 0.5, r * 0.235), (0, r * 0.245)], at, normal, 20, **kw)


def slats(a, mat, at, w, h, count, depth=0.03, t=0.0025, tilt=38, normal=(0, -1, 0), **kw):
    """Horizontal fixed blades across an opening."""
    f, R = facing(at, normal), geo.aim(normal)
    for i in range(count):
        y = -h / 2 + h * (i + 0.5) / count
        a.add(geo.rounded_box((w, t, depth), min(0.0008, t * 0.4), 1), mat, f(0, y, 0), R @ Matrix.Rotation(math.radians(tilt), 3, "X"), **kw)


def cable(a, mat, points, r=0.008, n=10, steps=10, **kw):
    """A cable or hose through the points."""
    a.tube(mat, geo.spline(points, steps), r, n, **kw)


def coil(center, r, turns, pitch, axis=2, n=20, wobble=0.0, seed=1):
    """Points of a loose coil about an axis."""
    from mathutils import noise
    out = []
    for i in range(int(turns * n) + 1):
        t = 2 * math.pi * i / n
        w = 1 + wobble * noise.noise(Vector((t * 0.4, seed, 0)))
        p = [r * w * math.cos(t), r * w * math.sin(t)]
        p.insert(axis, pitch * i / n + wobble * r * 0.5 * noise.noise(Vector((t * 0.6, seed, 5))))
        out.append(Vector(center) + Vector(p))
    return out


def weld_bead(a, mat, path, r=0.004, **kw):
    """A run of weld as a lumpy tube."""
    pts = geo.spline(path, 10) if len(path) > 2 else [Vector(path[0]).lerp(Vector(path[1]), i / 16) for i in range(17)]
    a.tube(mat, pts, r, 6, **kw)


def channel(w, h, t):
    """C-channel section, open to +x."""
    return [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, -h / 2 + t), (-w / 2 + t, -h / 2 + t), (-w / 2 + t, h / 2 - t), (w / 2, h / 2 - t), (w / 2, h / 2), (-w / 2, h / 2)]


def angle_iron(w, h, t):
    return [(0, 0), (w, 0), (w, t), (t, t), (t, h), (0, h)]
