"""Club chair: sprung deck on a hardwood frame, rolled arms, loose seat and back cushions with
self piping. Moss tweed gone pale on the arms and flattened where someone has been sleeping."""
import math, os
from mathutils import Vector, Matrix, noise
from forge import geo
from forge.asset import Asset
from forge.surface import fabric, wood, bare, rubber, plastic
import specs

VIEWS = {"arm": dict(az=-52, el=26, fov=30, at=(-0.36, -0.30, 0.52), dist=1.25), "top": dict(az=20, el=42),
         "side": dict(az=90, el=10)}


def build(work):
    a = Asset("armchair", specs.blender_bounds("armchair"), 2048, 0.004, 0.16)
    tweed = dict(weave=0.0046, wear=0.62, dirt=0.55, second="3f4a33", fuzz=0.9)
    a.mat("cloth", fabric("5c6546", stain=0.5, splash=0.10, **tweed), 0.005)
    a.mat("seat", fabric("5c6546", stain=0.75, **tweed), 0.005)
    a.mat("piping", fabric("474f36", weave=0.0035, wear=0.8, dirt=0.5, stain=0.2, fuzz=0.6), 0.002)
    a.mat("lining", fabric("24221d", weave=0.004, wear=0.1, dirt=0.4, stain=0.1), 0.002)
    a.mat("leg", wood("8a5a32", "472a16", 0.65, wear=0.55, dirt=0.5))
    a.mat("steel", bare("8a8a86", 0.4, rust=0.3))
    a.keep = ("lining",)
    pipe = 0.0046

    # ---- turned legs on glides
    for sx in (-1, 1):
        for y, rake in ((-0.365, -1), (0.365, 1)):
            leg = geo.lathe([(0, 0), (0.0155, 0), (0.0165, 0.004), (0.0175, 0.018), (0.026, 0.086), (0.0275, 0.098), (0.0235, 0.103), (0.029, 0.108), (0.029, 0.150), (0, 0.150)], 20, (False, False))
            a.add(leg, "leg", (sx * 0.375, y, 0.004), (rake * -3, 0, sx * -2), grain="z")
            a.cyl("steel", 0.012, 0.006, (sx * 0.375, y, 0.003), n=12, bevel=0.0015)

    # ---- deck and front rail
    a.box("lining", (0.74, 0.74, 0.03), (0, -0.02, 0.135), r=0.005, texel=0.35)
    deck = geo.Soft((0.60, 0.72, 0.20), 0.030, (0, 0.008, 0.0), lump=0.003, seed=5, gather=0.002)
    a.add(deck.mesh((16, 10, 6)), "cloth", (0, -0.030, 0.228))

    # ---- arms: a rolled section carried front to back, with a stitched facing and piping
    def section(s):
        pts = [(0.088, 0.0), (0.090, 0.10), (0.088, 0.24), (0.089, 0.30), (0.098, 0.355), (0.097, 0.405), (0.074, 0.450), (0.030, 0.470),
               (-0.020, 0.468), (-0.066, 0.448), (-0.089, 0.404), (-0.088, 0.352), (-0.078, 0.302), (-0.075, 0.24), (-0.076, 0.10), (-0.074, 0.0)]
        return geo.spline([(x * s, z) for x, z in pts], 2)

    for s in (-1, 1):
        rows = []
        ys = [-0.434, -0.430, -0.415, -0.37, -0.28, -0.18, -0.08, 0.02, 0.12, 0.22, 0.32, 0.38, 0.405]
        for i, y in enumerate(ys):
            puff = 1 - 0.055 * max(0, 1 - (y + 0.434) / 0.035) ** 2 - 0.05 * max(0, (y - 0.36) / 0.045)
            ring = []
            for x, z in section(1):
                k = noise.noise(Vector((x * 9 + s * 4, y * 7, z * 9))) * 0.0055 + noise.noise(Vector((x * 25, y * 19 + s, z * 25))) * 0.0025
                # Elbows have worn a hollow in the top of the roll.
                z2 = z - 0.016 * math.exp(-((y + 0.16) / 0.16) ** 2) * max(0.0, (z - 0.40) / 0.07)
                ring.append(Vector((s * (x * puff + math.copysign(k, x)), y, 0.130 + (z2 * (1 - (1 - puff) * 0.35)) + (k if z > 0.4 else 0))))
            rows.append(ring if s < 0 else ring[::-1])
        arm = geo.smooth(geo.grid_skin(rows, True, (True, True)), 70)
        a.add(arm, "cloth", (s * 0.372, 0, 0))
        # Facing: inset panel, then piping round it.
        face = [(x * 0.80, 0.030 + z * 0.895) for x, z in section(1)]
        cx = sum(p[0] for p in face) / len(face)
        pan = geo.plate([(s * -p[0] * -1, p[1]) for p in (face if s > 0 else face[::-1])] if s > 0 else [(-p[0], p[1]) for p in face[::-1]], 0.016, r=0.006, seg=2)
        a.add(pan, "cloth", (s * 0.372, -0.4385, 0.128), geo.aim((0, -1, 0)))
        loop = [Vector((s * (p[0] * 1.075), -0.4385, 0.126 + p[1] * 1.012)) for p in face]
        loop = [v for v in loop if v.z > 0.16]
        a.add(geo.tube(loop, pipe, 7), "piping", (s * 0.372, 0, 0))
        for k in range(7):
            p = loop[int((k + 0.5) / 7 * len(loop))]
            a.lathe("steel", [(0, 0), (0.0042, 0), (0.0034, 0.0018), (0, 0.0026)], (s * 0.372 + p.x * 0.90, -0.4468, p.z * 0.985 + 0.003), (0, -1, 0), 10, texel=0.7)

    # ---- back: outer shell leaning away, then the loose cushion
    lean = math.radians(11)
    back = geo.Soft((0.70, 0.155, 0.70), 0.060, (0.004, 0.012, 0.006), lump=0.004, seed=2, gather=0.002)
    R = Matrix.Rotation(-lean, 3, "X")
    a.add(back.mesh((16, 6, 14)), "cloth", (0, 0.312, 0.530), R)
    a.add(geo.tube([R @ p + Vector((0, 0.312, 0.530)) for p in back.seam(1, 14, 0.001, axis=1)], pipe, 7, True), "piping")

    cush = geo.Soft((0.565, 0.175, 0.49), 0.055, (0.012, 0.030, 0.014), lump=0.010, seed=8, gather=0.0035, pinch=0.04)
    Rc = Matrix.Rotation(-math.radians(14), 3, "X") @ Matrix.Rotation(math.radians(1.6), 3, "Y")
    at = Vector((0.004, 0.170, 0.640))
    a.add(cush.mesh((18, 7, 16)), "seat", at, Rc)
    a.add(geo.tube([Rc @ p + at for p in cush.seam(-1, 16, 0.0015, axis=1)], pipe, 7, True), "piping")

    # ---- seat cushion: crushed in the middle, a little out of line
    seat = geo.Soft((0.580, 0.640, 0.150), 0.050, (0.010, 0.012, 0.028), sag=0.034, lump=0.010, seed=3, gather=0.0038, pinch=0.10)
    Rs = Matrix.Rotation(math.radians(-1.5), 3, "Z") @ Matrix.Rotation(math.radians(2.0), 3, "X")
    at = Vector((-0.003, -0.128, 0.405))
    a.add(seat.mesh((20, 20, 7)), "seat", at, Rs)
    for side in (1, -1):
        a.add(geo.tube([Rs @ p + at for p in seat.seam(side, 18, 0.0015)], pipe, 7, True), "piping")
    a.decal(os.path.join(work, "label_tape.png"), (0.375, -0.315, 0.60), (0.170, 0.125), (0.10, 0, 1), (0.25, 1, 0), mats=("cloth",), wear=0.0, depth=0.10, rough=0.42)
    return a
