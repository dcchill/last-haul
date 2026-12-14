"""Individual trauma pouch. Padded nylon body closed by a zip round its waist, webbing rows on
the face with a tourniquet under elastic, carry loop, red pull and shears in a side sleeve."""
import math, os
from mathutils import Vector, Matrix
from forge import geo
from forge.asset import Asset
from forge.surface import fabric, plastic, bare
import specs

VIEWS = {"face": dict(az=-12, el=24, fov=26, at=(0.0, -0.05, 0.05), dist=0.34), "top": dict(az=25, el=55), "low": dict(az=-55, el=8)}


def build(work):
    L = lambda n: os.path.join(work, f"label_{n}.png")
    a = Asset("med_kit", specs.blender_bounds("med_kit"), 1024, 0.0012, 0.02)
    a.mat("nylon", fabric("5b5a3c", weave=0.0013, rough=0.82, wear=0.5, dirt=0.5, fuzz=0.25, stain=0.45), 0.0015)
    a.mat("web", fabric("4d4b33", weave=0.0020, rough=0.80, wear=0.6, dirt=0.5, fuzz=0.3, stain=0.2), 0.0008)
    a.mat("black", fabric("1b1b1a", weave=0.0016, rough=0.85, wear=0.45, dirt=0.4, fuzz=0.3, stain=0.1), 0.0008)
    a.mat("red", fabric("9a2a20", weave=0.0018, rough=0.8, wear=0.5, dirt=0.35, fuzz=0.3, stain=0.2), 0.0008)
    a.mat("buckle", plastic("191a1a", 0.42, wear=0.45, dirt=0.35), 0.0006)
    a.mat("zip", plastic("26251f", 0.38, wear=0.5, dirt=0.35), 0.0004)
    a.mat("orange", plastic("c4581c", 0.45, wear=0.4, dirt=0.3), 0.0008)
    a.mat("steel", bare("a2a3a1", 0.3, rust=0.08), 0.0004)

    body = geo.Soft((0.200, 0.108, 0.094), 0.021, (0.004, 0.0035, 0.0030), lump=0.0028, seed=3, gather=0.0016, pinch=0.05)
    c = Vector((0, 0.004, 0.0475))
    a.add(body.mesh((22, 14, 12)), "nylon", c)
    # Binding tape along the seams.
    for side in (1, -1):
        a.add(geo.sweep([p + c for p in body.seam(side, 16, 0.0004)], geo.rrect(0.0022, 0.0052, 0.0010, 2), closed=True), "web")

    # ---- zip: two tapes, a row of teeth and the slider, round three sides at two-thirds height
    w = 0.40
    def ring(lift, dz):
        pts = []
        for p0, p1, n in (((-1, 0.55), (-1, -1), 14), ((-1, -1), (1, -1), 26), ((1, -1), (1, 0.55), 14)):
            for i in range(n):
                t = i / n
                q = body.at(p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t, w, lift)
                pts.append(Vector((q.x, q.y, 0.0475 + 0.094 / 2 * w + dz)) + Vector((0, 0.004, 0)))
        return pts
    for dz in (-0.0050, 0.0050):
        a.add(geo.sweep(ring(0.0003, dz), geo.rrect(0.0012, 0.0078, 0.0005, 2), up=(0, 0, 1)), "web")
    teeth = ring(0.0012, 0)
    step, acc, last = 0.0026, 0.0, teeth[0]
    a.add(geo.sweep(teeth, geo.rrect(0.0014, 0.0016, 0.0004, 1), up=(0, 0, 1)), "zip")
    for p, q in zip(teeth, teeth[1:]):
        d = q - p
        for k in range(max(1, int(d.length / step))):
            m = p.lerp(q, (k + 0.5) / max(1, int(d.length / step)))
            t = d.normalized()
            if abs(m.x) > 0.085 and m.y > 0.02:
                continue
            a.add(geo.rounded_box((0.0013, 0.0017, 0.0034), 0.0), "zip", m, geo.aim((0, 0, 1), t.cross(Vector((0, 0, 1)))), texel=0.5)
    sl = teeth[33]
    a.box("steel", (0.0085, 0.0040, 0.0070), sl + Vector((0, -0.0012, 0)), r=0.0012, texel=2)
    a.tube("steel", [sl + Vector((x, -0.0036, z)) for x, z in ((-0.0018, -0.001), (-0.0022, -0.008), (0.0022, -0.008), (0.0018, -0.001))], 0.0006, 6)
    a.add(geo.Soft((0.0085, 0.0022, 0.030), 0.0010).mesh((3, 2, 8)), "red", sl + Vector((0.0006, -0.0046, -0.0215)), (4, 5, 0))

    # ---- webbing rows, bar-tacked into loops
    fy = lambda u, z: body.at(u, -1, (z - 0.0475) / 0.047).y + 0.004
    for z in (0.0195, 0.0415):
        pts = []
        for i in range(49):
            x = -0.088 + 0.176 * i / 48
            bow = abs(math.sin(i / 48 * math.pi * 6)) ** 0.6 * 0.0022
            pts.append((x, fy(x / 0.1, z) - 0.0006 - bow, z))
        a.add(geo.sweep(pts, geo.rrect(0.0011, 0.0150, 0.0004, 1), up=(0, 0, 1)), "web")
        for i in range(7):
            x = -0.088 + 0.176 * i / 6
            a.box("black", (0.0016, 0.0012, 0.0138), (x, fy(x / 0.1, z) - 0.0011, z), r=0.0003)

    # ---- tourniquet: folded strap, windlass rod, clip and time tag under two elastics
    ty, tz = -0.0605, 0.0305
    for k in range(3):
        a.add(geo.Soft((0.088 - k * 0.006, 0.0032, 0.0245), 0.0014, (0, 0.0006, 0), lump=0.0006, seed=k).mesh((14, 2, 5)), "black", (-0.034 + k * 0.002, ty + 0.0022 - k * 0.0030, tz), (0, 1.5 * k - 1, 0))
    a.cyl("buckle", 0.0030, 0.062, (-0.030, ty - 0.0068 + 0.0016, tz + 0.001), (1, 0, 0.05), 12, 0.0012)
    for k in range(5):
        a.lathe("buckle", [(0.0031, -0.0008), (0.0035, 0), (0.0031, 0.0008)], (-0.052 + k * 0.004, ty - 0.0052, tz), (1, 0, 0.05), 10)
    a.add(geo.Soft((0.0215, 0.0026, 0.0250), 0.0011, seed=2).mesh((5, 2, 6)), "orange", (0.0125, ty - 0.0018, tz))
    a.decal(L("time"), (0.0125, ty - 0.003, tz), (0.019, 0.0076), mats=("orange",), wear=0.0, depth=0.004)
    for x in (-0.062, -0.010):
        pts = [(x, fy(x / 0.1, tz) , tz - 0.0150), (x, ty + 0.001, tz - 0.0142), (x, ty - 0.0048, tz - 0.0110), (x, ty - 0.0066, tz), (x, ty - 0.0048, tz + 0.0110), (x, ty + 0.001, tz + 0.0142), (x, fy(x / 0.1, tz), tz + 0.0150)]
        a.add(geo.sweep(geo.spline(pts, 4), geo.rrect(0.0085, 0.0011, 0.0004, 1), up=(1, 0, 0)), "black")

    # ---- patches
    a.add(geo.Soft((0.0420, 0.0022, 0.0420), 0.0010, (0, 0.0006, 0)).mesh((8, 2, 8)), "web", (0.0625, fy(0.6, 0.034) - 0.0030, 0.0310), texel=2.2)
    a.decal(L("cross"), (0.0625, -0.054, 0.0310), (0.0405, 0.0405), mats=("web",), wear=0.14, depth=0.02, rough=0.85)
    a.label(L("id"), (-0.048, fy(-0.48, 0.079) - 0.0006, 0.0805), (0.0580, 0.0150), up=(0, 0.30, 1), normal=(0, -1, 0.34), thick=0.0010, texel=2.2, rough=0.85)

    # ---- lid: carry loop laid over, strap and side-release buckle
    top = lambda x, y: body.at(x / 0.1, (y - 0.004) / 0.054, 1).z + 0.0475
    pts = [(x, 0.004 + y, top(x, 0.004) + z) for x, y, z in ((-0.052, 0, 0.0004), (-0.046, 0.0, 0.0022), (-0.030, 0.004, 0.0056), (0, 0.007, 0.0066), (0.030, 0.004, 0.0056), (0.046, 0.0, 0.0022), (0.052, 0, 0.0004))]
    pts = [(x, y, min(z, 0.1013)) for x, y, z in pts]
    a.add(geo.sweep(geo.spline(pts, 5), geo.rrect(0.0185, 0.0020, 0.0008, 2), up=(0, 0, 1)), "web")
    for s in (-1, 1):
        a.box("black", (0.011, 0.0165, 0.0012), (s * 0.0535, 0.004, top(s * 0.0535, 0.004) + 0.0010), r=0.0004)
    # Shears in a sleeve on the right end: steel pivot and two moulded bows.
    ex = 0.1010
    a.add(geo.Soft((0.0060, 0.034, 0.052), 0.0028, (0.001, 0, 0)).mesh((3, 8, 10)), "web", (ex, 0.004, 0.030))
    for s in (-1, 1):
        a.add(geo.sweep([Vector((0, y, z)) for y, z in geo.superellipse(0.0135, 0.020, 2.2, 18)], geo.circle(0.0021, 8), closed=True), "orange", (ex + 0.001, 0.004 + s * 0.0078, 0.0690), (s * 14, 0, 0))
        a.box("orange", (0.0040, 0.0050, 0.0100), (ex + 0.001, 0.004 + s * 0.0040, 0.0570), (s * 12, 0, 0), r=0.0014)
    a.cyl("steel", 0.0022, 0.0052, (ex + 0.0012, 0.004, 0.0535), (1, 0, 0), 10, 0.0005)
    return a
