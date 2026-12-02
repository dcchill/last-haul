"""
The detailed textured scavs (last-haul-humans). A look listed here is built from these parts instead of the
plain ones in build_scavs.py. This module has the shared parts and the militia; the other looks are in
scav_looks.py. Every function takes the loaded build_scavs module as `bs`, so the body, its gear items and
anything that patches bs share one Model. What a look wears differently is switched by keys of its dict `s`.

Body parts are authored in fractions of the height, like the rest of the kit. The chest rig is authored in
metres standing on the ground and the pack in metres off the wearer's back, both placed through unwarp_z so
the longer-leg warp does not stretch them. Textures are painted by scav_textures.py.
"""
import importlib.util
import math
import os

from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("scav_kit", os.path.join(HERE, "scav_kit.py"))
kit = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(kit)
add, Pack, rgb, BLACK = kit.add, kit.Pack, kit.rgb, kit.BLACK
V = lambda *a: Vector(a)

TEXTURE_DIR = os.path.join(HERE, "textures_scav")
MATERIALS = ["Tex_Cloth", "Tex_Webbing", "Tex_Leather", "Tex_Decal", "Tex_Camo"]
TEXTURES = {"Tex_%s" % n.title(): os.path.join(TEXTURE_DIR, n + ".png")
            for n in ("cloth", "webbing", "leather", "decal", "camo")}
TILES = {"Tex_Cloth": (0.30, 0.30), "Tex_Webbing": (0.15, 0.05), "Tex_Leather": (0.22, 0.22),
         "Tex_Camo": (0.42, 0.42)}
## Regions of the decal atlas in pixels of 256: x0, y0, x1, y1 (painted by scav_textures.decal).
DECALS = {"unit": (0, 0, 128, 128), "tab": (0, 128, 128, 256), "badge": (128, 0, 192, 64), "laces": (192, 0, 256, 160)}
## A textured part's vertex colour is lifted by this much to make up for the paint under it.
LIFT = 1.17
C = math.cos(math.pi / 8)
S = math.sin(math.pi / 8)


def tint(col, k=1.0):
    k *= LIFT
    if callable(col):
        return lambda c, n: tuple(min(1.0, x * k) for x in col(c, n))
    return tuple(min(1.0, x * k) for x in col)


def retag(m, since, table):
    """Moves the plain parts added since index `since` onto textured materials: {old: new}."""
    for i in range(since, len(m.parts)):
        g, mat, verts, faces, w, col = m.parts[i]
        if mat in table and id(m.parts[i]) not in m.extra:
            new = table[mat]
            m.parts[i] = (g, new, verts, faces, w, tint(col) if new.startswith("Tex_") else col)


def remat(m, since, table):
    """Swaps materials on the parts added since index `since`, keeping their colour and extras: {old: new}."""
    for i in range(since, len(m.parts)):
        part = m.parts[i]
        extra = m.extra.pop(id(part), None)
        if extra and extra.get("face_mats"):
            extra["face_mats"] = [table.get(x, x) for x in extra["face_mats"]]
        g, mat, verts, faces, w, col = part
        m.parts[i] = (g, table.get(mat, mat), verts, faces, w, col)
        if extra is not None:
            m.extra[id(m.parts[i])] = extra


def muddy(m, since, uv=None):
    """Mud climbing from the ground, baked into the textured parts added since `since`."""
    for part in m.parts[since:]:
        if part[1].startswith("Tex_") and part[1] != "Tex_Decal":
            extra = m.extra.setdefault(id(part), {})
            if not extra.get("vcol"):
                extra["vcol"] = [(0.80 + v.z if v.z < 0.20 else 1.0) * (0.95 + 0.08 * m.rng.random()) for v in part[2]]


def crumple(m, index, sides, amount):
    """Folds: pushes the vertices of a loft's inner rings in and out. The end rings are left to meet."""
    verts = m.parts[index][2]
    for r in range(1, len(verts) // sides - 1):
        ring = verts[r * sides:(r + 1) * sides]
        mid = sum(ring, V(0, 0, 0)) / sides
        for i in range(sides):
            verts[r * sides + i] = ring[i] + (ring[i] - mid).normalized() * m.rng.uniform(-amount, amount)


def frame(origin, out, up=V(0, 0, 1)):
    """A local space on a surface: x across (to the right of someone looking at it), y out, z up."""
    out = out.normalized()
    up = (up - out * up.dot(out)).normalized()
    across = up.cross(out)
    return lambda v: origin + across * v[0] + out * v[1] + up * v[2]


def rounded(cx, cy, z, hx, hy, sides, power):
    sq = lambda v: math.copysign(abs(v) ** power, v) if abs(v) > 1e-6 else 0.0
    return [V(cx + sq(math.cos(2 * math.pi * (i + 0.5) / sides)) * hx,
              cy + sq(math.sin(2 * math.pi * (i + 0.5) / sides)) * hy, z) for i in range(sides)]


def pouch(p, w, h, d, colour, sides=8, tab=True, snap=True, mat="Tex_Cloth"):
    """A soft pouch in p's space, its back on y = 0 and centred on x and z: bellied body, overhanging flap,
    pull tab and snap."""
    def loft(rows, col):
        p.loft(mat, [rounded(0, d / 2 + shift, z, w / 2 * a, d / 2 * b, sides, 0.42)
                             for z, a, b, shift in rows], col)
    loft([(-h / 2, 0.84, 0.80, 0), (-h / 2 + h * 0.08, 0.99, 1.00, 0), (h * 0.12, 1.0, 1.06, 0.001),
          (h / 2 - h * 0.05, 0.94, 0.92, 0)], tint(colour))
    loft([(h * 0.13, 1.06, 1.08, 0.004), (h * 0.17, 1.09, 1.16, 0.004), (h / 2 - h * 0.02, 1.05, 1.08, 0.001),
          (h / 2 + h * 0.05, 0.70, 0.66, 0)], tint(colour, 1.10))
    front = d + 0.004 + d * 0.08
    if tab:
        p.strap([V(0, front - 0.001, h * 0.22), V(0, front + 0.001, h * 0.10), V(0, front - 0.004, -h * 0.28)],
                w * 0.22, 0.004, tint(colour, 0.78))
    if snap:
        p.prism("Gear", V(0, front - 0.001, h * 0.20), V(0, front + 0.006, h * 0.20), w * 0.075, w * 0.060,
                rgb("8a8062"), sides=4)


def decal(m, group, region, origin, out, up, w, h, weights, lift=0.0016):
    """A patch from the atlas, proud of a surface."""
    x0, y0, x1, y1 = DECALS[region]
    place = frame(origin, out, up)
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    verts = [place((x * w / 2, y, z * h / 2)) for y in (lift, -0.003) for x, z in corners]
    faces = [(0, 1, 2, 3), (7, 6, 5, 4)] + [(i, 4 + i, 4 + (i + 1) % 4, (i + 1) % 4) for i in range(4)]
    uv = [((x0 if x < 0 else x1) / 256.0, 1.0 - (y1 if z < 0 else y0) / 256.0) for x, z in corners] * 2
    add(m, group, "Tex_Decal", verts, faces, weights, (1.0, 1.0, 1.0), uv=uv)


# --------------------------------------------------------------------------- torso
def girdle(bs, z, bulk, gap=0.0, push=1.012):
    """A 16-point loop round the torso: the plain body's eight corners and a slightly full middle to each side."""
    rx, f, b = bs.torso_at(z, bulk)
    corners = []
    for i in range(8):
        a = -math.pi / 2 + math.pi / 8 + i * math.pi / 4
        cs, sn = math.cos(a), math.sin(a)
        corners.append(V(cs * (rx + gap), sn * ((f if sn < 0 else b) + gap), z))
    out = []
    for i in range(8):
        a, b2 = corners[i], corners[(i + 1) % 8]
        mid = (a + b2) / 2
        out += [a, V(mid.x * push, mid.y * push, z)]
    return out


# (height, extra puff) of a quilted jacket: baffles with pinched seams between
QUILT = [(0.492, 0.0), (0.520, 0.0), (0.543, 0.0), (0.548, 0.0), (0.576, 0.0055), (0.600, -0.0008), (0.624, 0.0055),
         (0.652, 0.0055), (0.673, -0.0008), (0.697, 0.0055), (0.722, 0.0055), (0.743, -0.0008), (0.768, 0.0045),
         (0.788, 0.0030), (0.805, 0.0), (0.835, 0.0)]


def torso(bs, m, s):
    bulk, jacket, pants = s["bulk"], s["jacket"], s["pants"]
    shirt, quilt = s.get("shirt"), s.get("quilt")
    if quilt:
        zs, puff = [z for z, _ in QUILT], dict(QUILT)
    else:
        zs = [0.492, 0.520, 0.543, 0.548, 0.566, 0.600, 0.646, 0.690, 0.720, 0.750, 0.780, 0.805, 0.835]
        puff = {0.566: 0.0045}                                      # the jacket bunched over the belt
    loops, weights = [], []
    for k, z in enumerate(zs):
        loop = girdle(bs, z, bulk, puff.get(z, 0.0))
        if 0 < k < len(zs) - 1:
            for i, p in enumerate(loop):
                if i not in (14, 15, 0):                             # the front stays true for the zip
                    loop[i] = p + V(p.x, p.y, 0).normalized() * m.rng.uniform(-0.0016, 0.0016)
        loops.append(loop)
        weights.append(bs.torso_weights(z))

    def colour(c, n):
        if c.z < 0.545:
            return pants(c, n) if callable(pants) else pants
        if shirt is not None and n.y < -0.8 and abs(c.x) < 0.024 and c.z > 0.585:
            return shirt
        return jacket(c, n) if callable(jacket) else jacket
    m.loops("Body", "Tex_Cloth", loops, weights, tint(colour))
    if "pants_mat" in s:
        _g, _mat, verts, faces, _w, _c = m.parts[-1]
        m.extra[id(m.parts[-1])] = {"face_mats": [
            s["pants_mat"] if sum(verts[i].z for i in f) / len(f) < 0.545 else "Tex_Cloth" for f in faces]}

    if shirt is None:
        for z0, z1 in ((0.560, 0.625), (0.625, 0.700), (0.700, 0.760), (0.760, 0.815)):    # the zip placket
            m.sweep("Body", "Tex_Cloth", [V(0, bs.front_y(z0, bulk, 0.003), z0), V(0, bs.front_y(z1, bulk, 0.003), z1)],
                    0.0125, 0.0045, bs.torso_weights((z0 + z1) / 2), tint(jacket, 0.80))
        m.box("Body", "Gear", V(0, bs.front_y(0.800, bulk, 0.007), 0.797), (0.006, 0.004, 0.014), "Chest",
              rgb("8c8468"))
    else:                                                                  # hanging open over the shirt
        for sd in (1, -1):
            m.sweep("Body", "Tex_Cloth", [V(sd * 0.032, bs.front_y(0.578, bulk, 0.004), 0.576),
                                          V(sd * 0.027, bs.front_y(0.690, bulk, 0.005), 0.690),
                                          V(sd * 0.030, bs.front_y(0.760, bulk, 0.006), 0.760),
                                          V(sd * 0.046, bs.front_y(0.806, bulk, 0.006), 0.808)],
                    0.015, 0.0085, [bs.torso_weights(0.58), bs.torso_weights(0.69), {"Chest": 1.0}, {"Chest": 1.0}],
                    tint(jacket, 0.84))
        for z0, z1 in ((0.590, 0.690), (0.690, 0.800)):
            m.sweep("Body", "Tex_Cloth", [V(0.004, bs.front_y(z0, bulk, 0.002), z0),
                                          V(0.004, bs.front_y(z1, bulk, 0.002), z1)], 0.0065, 0.0030,
                    bs.torso_weights((z0 + z1) / 2), tint(shirt, 0.82))
    if s.get("pockets", True):                                             # breast pockets
        for sd in (1, -1):
            x = sd * (0.036 if shirt is None else 0.056)
            y = bs.front_y(0.776, bulk, 0.003) + 0.003 + (0.0 if shirt is None else 0.008)
            m.box("Body", "Tex_Cloth", V(x, y, 0.756), (0.034, 0.008, 0.036), "Chest", tint(jacket, 0.93),
                  rot=(-6, 0, sd * (9 if shirt is None else 20)))
            m.box("Body", "Tex_Cloth", V(x, y - 0.003, 0.776), (0.037, 0.008, 0.011), "Chest", tint(jacket, 0.80),
                  rot=(-8, 0, sd * (9 if shirt is None else 20)), chamfer=0.002)
            m.prism("Body", "Gear", V(x, y - 0.006, 0.774), V(x, y - 0.010, 0.774), 0.0032, 0.0028, "Chest",
                    rgb("37301f"), sides=6)

    # belt: webbing right round, loops, and a squared buckle
    belt = Pack(m, lambda v: Vector(v), "Hips", "Body", tile=0.150 / m.h)
    ring = girdle(bs, 0.541, bulk, 0.0075)
    belt.strap(ring[15:] + ring[:15] + [ring[15]], 0.019, 0.0055, tint(s["belt"]), side=V(0, 0, 1))
    y = bs.front_y(0.541, bulk, 0.0095)
    for dx, dz, w, h in ((0, 0.0105, 0.030, 0.0042), (0, -0.0105, 0.030, 0.0042), (-0.0135, 0, 0.0042, 0.021),
                         (0.0135, 0, 0.0042, 0.021), (0.001, 0, 0.0035, 0.019)):
        m.box("Body", "Gear", V(dx, y - 0.003, 0.541 + dz), (w, 0.006, h), "Hips", rgb("8a8266"))
    for i in (2, 6, 10, 12):
        p = ring[i]
        m.box("Body", "Tex_Cloth", p * 1.0 + V(p.x, p.y, 0).normalized() * 0.003, (0.010, 0.006, 0.027), "Hips",
              tint(pants, 0.88), rot=(0, 0, math.degrees(math.atan2(p.x, -p.y))))

    # hem drawcord and the seat pockets
    for sd in (1, -1):
        if shirt is None:
            m.sweep("Body", "Tex_Cloth", [V(sd * 0.012, bs.front_y(0.566, bulk, 0.007), 0.566),
                                          V(sd * 0.055, bs.front_y(0.567, bulk, 0.004), 0.567)], 0.006, 0.004,
                    bs.torso_weights(0.566), tint(jacket, 0.76), side=V(0, 0, 1))
        if s.get("cargo", True):
            y = bs.back_y(0.505, bulk, 0.002)
            m.box("Body", "Tex_Cloth", V(sd * 0.036, y, 0.498), (0.046, 0.008, 0.036), "Hips", tint(pants, 0.92))
            m.box("Body", "Tex_Cloth", V(sd * 0.036, y + 0.003, 0.517), (0.049, 0.008, 0.011), "Hips", tint(pants, 0.80))


def collar(bs, m, s, hood=True):
    """A stand-up collar open at the throat, and the hood rolled down behind it."""
    jacket = s["jacket"]
    rows = []
    for z, rx, ry, gap in ((0.808, 0.062, 0.058, 30), (0.834, 0.057, 0.055, 38), (0.855, 0.050, 0.047, 52)):
        row = []
        for i in range(11):
            a = math.radians(-90 + gap + i * (360 - 2 * gap) / 10)
            k = 1.0 + (0.04 if i % 2 else -0.02)
            row.append(V(math.cos(a) * rx * k, math.sin(a) * ry * k + 0.002, z + (0.006 if math.sin(a) > 0.5 else 0.0)))
        rows.append(row)
    m.shell("Body", "Tex_Cloth", rows, None, "Chest", tint(jacket, 0.92), thick=0.008)
    if not hood:
        return
    loops = []
    for x, y, z, ry, rz in ((-0.060, 0.046, 0.834, 0.007, 0.007), (-0.048, 0.056, 0.828, 0.016, 0.016),
                            (-0.022, 0.063, 0.821, 0.019, 0.024), (0.0, 0.064, 0.817, 0.018, 0.028),
                            (0.024, 0.062, 0.822, 0.020, 0.023), (0.048, 0.056, 0.828, 0.015, 0.016),
                            (0.060, 0.046, 0.834, 0.007, 0.007)):
        loops.append([V(x, y + math.cos(a) * ry * m.rng.uniform(0.86, 1.1), z + math.sin(a) * rz)
                      for a in (2 * math.pi * i / 7 for i in range(7))])
    m.loops("Body", "Tex_Cloth", loops, "Chest", tint(jacket, 0.86))


# --------------------------------------------------------------------------- arms and hands
def hand(bs, m, s, sd):
    """A fingerless glove (palm, knuckle pad, four fingers and a thumb with bare tips), or a bare hand."""
    bone = "Hand" + bs.sfx(sd)
    w = bs.mirrored(bs.WRIST, sd)
    fr, d, fwd, side = bs.hand_frame(sd)
    skin = s["skin"]
    bare = "gloves" not in s
    glove = skin if bare else s["gloves"]
    mat = "Skin" if bare else "Tex_Leather"
    base = (lambda k=1.0: bs.darker(skin, min(1.0, k))) if bare else (lambda k=1.0: tint(glove, k))
    m.box("Body", mat, w + d * 0.027, (0.025, 0.045, 0.052), bone, base(), rot=fr, chamfer=0.006)
    inward = V(-sd, 0, -0.5)
    inward = (inward - d * inward.dot(d)).normalized()
    if not bare:
        m.box("Body", mat, w + d * 0.043 - inward * 0.0125, (0.006, 0.041, 0.015), bone, base(1.2), rot=fr)
    for i, (off, ln) in enumerate(((0.0158, 0.92), (0.0052, 1.0), (-0.0054, 0.96), (-0.0158, 0.80))):
        a = w + d * 0.050 + fwd * off
        b = a + (d + inward * (0.32 + 0.05 * i)).normalized() * 0.021 * ln
        c = b + (d * 0.55 + inward).normalized() * 0.019 * ln
        m.prism("Body", mat, a, b, 0.0066, 0.0062, bone, base(0.95), sides=4)
        m.prism("Body", "Skin", b - (b - a).normalized() * 0.001, c, 0.0056, 0.0044, bone, skin, sides=4)
    a = w + d * 0.016 + fwd * 0.017
    b = w + d * 0.037 + fwd * 0.031 + inward * 0.004
    c = b + (d * 0.9 + inward * 0.5).normalized() * 0.018
    m.prism("Body", mat, a, b, 0.0100, 0.0075, bone, base(), sides=5)
    m.prism("Body", "Skin", b - (b - a).normalized() * 0.001, c, 0.0066, 0.0050, bone, skin, sides=4)


# (t along the segment, radius) of the sleeve's inner rings: plain cloth folds, or quilted baffles
UPPER = [(0.18, 0.0375), (0.42, 0.0357), (0.58, 0.0322), (0.69, 0.0345), (0.82, 0.0310)]
FORE = [(0.2, 0.0308), (0.32, 0.0330), (0.47, 0.0298), (0.66, 0.0284), (0.79, 0.0282), (0.97, 0.0250)]
UPPER_QUILT = [(0.17, 0.0400), (0.29, 0.0342), (0.36, 0.0394), (0.50, 0.0388), (0.57, 0.0330), (0.66, 0.0380),
               (0.82, 0.0318)]
FORE_QUILT = [(0.2, 0.0312), (0.28, 0.0354), (0.42, 0.0346), (0.49, 0.0292), (0.57, 0.0336), (0.72, 0.0322),
              (0.79, 0.0272), (0.97, 0.0252)]


def arms(bs, m, s):
    jacket = s.get("sleeve", s["jacket"])
    pad = s["bulk"] * 0.6 + 0.001
    quilt, rolled = s.get("quilt"), s.get("rolled")
    patches = s.get("patches", {})
    armband = s.get("armband")                                     # (side, colour)
    for sd in (1, -1):
        up, lo, sh = "UpperArm" + bs.sfx(sd), "LowerArm" + bs.sfx(sd), "Shoulder" + bs.sfx(sd)
        a, e, w = bs.mirrored(bs.SHOULDER, sd), bs.mirrored(bs.ELBOW, sd), bs.mirrored(bs.WRIST, sd)
        d1, d2 = (e - a).normalized(), (w - e).normalized()

        def ring(c, r, wt):
            r = r * 0.95 + pad * 0.8
            return (c, r, r, r, wt)

        def ring_at(c, r, wt):
            return (c, r, r, r, wt)

        def sleeve(rings, axis, col):
            m.loft("Body", "Tex_Cloth", rings, tint(col), sides=8, axis=axis)
            crumple(m, len(m.parts) - 1, 8, 0.0018)
        sleeve([ring(a - d1 * 0.034 + V(-sd * 0.010, 0, -0.013), 0.030, {"Chest": 0.5, sh: 0.5}),
                ring(a + d1 * 0.008 + V(0, 0, -0.004), 0.0385, {sh: 0.5, up: 0.5})]
               + [ring(a.lerp(e, t), r, up) for t, r in (UPPER_QUILT if quilt else UPPER)], d1, jacket)
        sleeve([ring(a.lerp(e, 0.82), 0.0310, up), ring(a.lerp(e, 0.92), 0.0338, up),
                ring(e, 0.0306, {up: 0.5, lo: 0.5}), ring(e.lerp(w, 0.09), 0.0336, lo),
                ring(e.lerp(w, 0.2), 0.0308, lo)], (d1 + d2).normalized(), jacket)
        out = V(sd, -0.55, 0)
        out = (out - d1 * out.dot(d1)).normalized()
        if rolled:
            m.loft("Body", "Tex_Cloth", [ring(e.lerp(w, t), r, lo) for t, r in ((0.10, 0.0338), (0.15, 0.0362),
                                                                               (0.21, 0.0330), (0.27, 0.0348),
                                                                               (0.31, 0.0300))],
                   tint(jacket, 0.82), sides=8, axis=d2)
            m.loft("Body", "Skin", [(e.lerp(w, t), r, r, r, lo) for t, r in ((0.22, 0.0240), (0.42, 0.0262),
                                                                           (0.66, 0.0222), (0.88, 0.0176),
                                                                           (1.0, 0.0180))],
                   s["skin"], sides=8, axis=d2)
        else:
            sleeve([ring(e.lerp(w, t), r, lo) for t, r in (FORE_QUILT if quilt else FORE)], d2, jacket)
            m.loft("Body", "Tex_Cloth", [ring(e.lerp(w, t), r, lo) for t, r in ((0.84, 0.0272), (0.87, 0.0296),
                                                                               (1.0, 0.0268))],
                   tint(jacket, 0.78), sides=8, axis=d2)
        if "gloves" in s:
            m.loft("Body", "Tex_Leather", [ring(w - d2 * 0.004, 0.0262, lo), ring(w + d2 * 0.008, 0.0235, lo)],
                   tint(s["gloves"], 1.1), sides=8, axis=d2)
        if s.get("elbow", True) and not rolled and not quilt:
            back = V(0, 1, 0) - d1 * d1.y
            mend = s.get("elbow_patch", {}).get(sd)                       # a patch in another cloth
            m.box("Body", "Tex_Cloth", e + back.normalized() * 0.0315 + out * 0.004, (0.032, 0.007, 0.056),
                  {up: 0.5, lo: 0.5}, tint(jacket, 0.80) if mend is None else tint(mend),
                  rot=d1.rotation_difference(V(0, 0, -1)).inverted().to_matrix())
        if not rolled:
            m.box("Body", "Tex_Cloth", e.lerp(w, 0.915) + out * 0.0288, (0.007, 0.022, 0.012), lo, tint(jacket, 0.92),
                  rot=d2.rotation_difference(V(0, 0, -1)).inverted().to_matrix())

        def band():
            r = 0.0352 * 0.95 + pad * 0.8 + 0.0016 + (0.003 if quilt else 0.0)
            m.loft("Body", "Tex_Cloth", [ring_at(a.lerp(e, t), k, up) for t, k in ((0.63, r), (0.79, r - 0.0022))],
                   tint(armband[1]), sides=8, axis=d1)
        banded = armband is not None and armband[0] == sd
        if sd in patches:                                   # a shoulder pocket with its patch
            region, size = patches[sd]
            c = a.lerp(e, 0.43)
            r = 0.0352 * 0.95 + pad * 0.8 + (0.003 if quilt else 0.0)
            place = frame(c + out * (r - 0.003), out, -d1)
            pk = Pack(m, place, up, "Body", tile=0.150 / m.h)
            pk.box("Tex_Cloth", V(0, 0.003, -0.002), (0.040, 0.008, 0.052), tint(jacket, 0.90))
            decal(m, "Body", region, c + out * (r + 0.0044), out, -d1, size, size, up)
            if banded:
                band()
            pk.box("Tex_Cloth", V(0, 0.004, 0.027), (0.043, 0.008, 0.009), tint(jacket, 0.80))
        elif banded:
            band()
        hand(bs, m, s, sd)


# --------------------------------------------------------------------------- legs and boots
LEG = [(-0.05, 0.0430, 0.0460), (0.14, 0.0415, 0.0440), (0.38, 0.0375, 0.0378), (0.62, 0.0345, 0.0348),
       (0.84, 0.0325, 0.0328), (1.0, 0.0340, 0.0342)]


def leg_radius(bs, t):
    """(side, front-back) radius of a trouser leg at t from hip (0) to knee (1), girth applied."""
    for a, b in zip(LEG, LEG[1:]):
        if t <= b[0]:
            k = max(0.0, (t - a[0]) / (b[0] - a[0]))
            return tuple((a[i] + (b[i] - a[i]) * k) * bs.LEG_GIRTH for i in (1, 2))
    return tuple(LEG[-1][i] * bs.LEG_GIRTH for i in (1, 2))


def boots(bs, m, s, sd):
    since = len(m.parts)
    bs.boot_mesh(m, sd, bs.darker(s["boots"], 1.20))
    g, _mat, verts, faces, w, col = m.parts[since + 1]                    # the sole is rubber, not leather
    m.parts[since + 1] = (g, "Gear", verts, faces, w, col)
    retag(m, since, {"Boots": "Tex_Leather"})
    lo, foot = "LowerLeg" + bs.sfx(sd), "Foot" + bs.sfx(sd)
    pivot = V(sd * bs.ANKLE.x, bs.ANKLE.y, 0)
    toe_out = Matrix.Rotation(math.radians(7 * sd), 3, "Z")

    def at(x, y, z):
        return pivot + toe_out @ V(x * bs.BOOT_GIRTH + sd * 0.002, y - bs.ANKLE.y, 0) + V(0, 0, z)
    rows = [(0.0100, -0.0447, 0.1405, lo), (0.0112, -0.0427, 0.1000, lo), (0.0132, -0.0508, 0.0705, foot),
            (0.0128, -0.0630, 0.0568, foot), (0.0118, -0.0820, 0.0528, foot)]
    x0, y0, x1, y1 = DECALS["laces"]
    verts, uv, weights = [], [], []
    for k, (hw, y, z, bone) in enumerate(rows):
        v = 1.0 - (y0 + (y1 - y0) * k / (len(rows) - 1)) / 256.0
        for x, dy, dz, u in ((-hw, 0, 0, x0), (hw, 0, 0, x1), (hw, 0.004, -0.003, x1), (-hw, 0.004, -0.003, x0)):
            verts.append(at(x, y + dy, z + dz))
            uv.append((u / 256.0, v))
            weights.append({bone: 1.0})
    faces = [(i * 4 + k, i * 4 + (k + 1) % 4, (i + 1) * 4 + (k + 1) % 4, (i + 1) * 4 + k)
             for i in range(len(rows) - 1) for k in range(4)]
    faces += [(3, 2, 1, 0), tuple((len(rows) - 1) * 4 + k for k in range(4))]
    add(m, "Body", "Tex_Decal", verts, faces, weights, tint(s["boots"], 1.35), uv=uv)
    # ankle strap and the heel tab
    knee, ankle = bs.mirrored(bs.KNEE, sd), bs.mirrored(bs.ANKLE, sd)
    c = knee.lerp(ankle, (knee.z - 0.101) / (knee.z - ankle.z))
    m.loft("Body", "Tex_Leather", [(c + V(0, 0, 0.005), 0.0422, 0.0452, 0.0458, lo),
                                   (c - V(0, 0, 0.005), 0.0418, 0.0452, 0.0458, lo)],
           tint(s["boots"], 0.86), sides=8)
    m.box("Body", "Gear", c + V(sd * 0.041, -0.008, 0), (0.006, 0.012, 0.014), lo, rgb("6d6650"))
    muddy(m, since)


def legs(bs, m, s):
    pants = s["pants"]
    for sd in (1, -1):
        up, lo = "UpperLeg" + bs.sfx(sd), "LowerLeg" + bs.sfx(sd)
        h, k, a = bs.mirrored(bs.HIP, sd), bs.mirrored(bs.KNEE, sd), bs.mirrored(bs.ANKLE, sd)
        g = bs.LEG_GIRTH

        def ring(c, rx, ry, wt):
            return (c, rx, ry, ry, wt)
        rings = [ring(h + V(-sd * 0.006, 0, 0.012), 0.043 * g, 0.046 * g, {"Hips": 0.5, up: 0.5})]
        for t, swell in ((0.12, 1.00), (0.30, 1.03), (0.50, 0.99), (0.70, 1.03), (0.83, 0.96), (0.93, 1.06)):
            rx, ry = leg_radius(bs, t)
            rings.append(ring(h.lerp(k, t), rx * swell, ry * swell, up))
        rings.append(ring(k, 0.034 * g, 0.0342 * g, {up: 0.5, lo: 0.5}))
        for t, rx, ry in ((0.07, 0.0316, 0.0330), (0.16, 0.0346, 0.0356), (0.27, 0.0326, 0.0344),
                          (0.42, 0.0358, 0.0382), (0.51, 0.0398, 0.0425),
                          (0.555, 0.0385, 0.0410), (0.59, 0.0300, 0.0300)):    # bloused over the boot
            rings.append(ring(k.lerp(a, t), rx * g, ry * g, lo))
        since = len(m.parts)
        m.loft("Body", "Tex_Cloth", rings, tint(pants), sides=8)
        flat = pants((h + k) / 2, V(0, -1, 0)) if callable(pants) else pants   # one tone for the pockets
        crumple(m, since, 8, 0.0022)
        if s.get("cargo", True):                                   # pocket on the outside of the thigh
            t = 0.68
            c = h.lerp(k, t)
            rx = leg_radius(bs, t)[0] * C
            p = Pack(m, frame(c + V(sd * (rx - 0.004), 0.002, 0), V(sd, 0, 0)), up, "Body", tile=0.150 / m.h)
            pouch(p, 0.062, 0.074, 0.017, tuple(x * 0.93 for x in flat), tab=False, snap=False)
            for dx in (0.017,):
                p.box("Tex_Cloth", V(dx, 0.0195, -0.012), (0.005, 0.003, 0.044), tint(flat, 0.78))
        ry = leg_radius(bs, 1.0)[1] * C
        if sd in s.get("kneepads", ()):                            # a hard pad strapped over the knee
            m.box("Body", "Gear", k + V(0, -ry - 0.006, -0.006), (0.058, 0.017, 0.068), lo, s["pad"], chamfer=0.007,
                  taper=0.74)
            m.box("Body", "Gear", k + V(0, -ry - 0.016, -0.002), (0.034, 0.006, 0.040), lo,
                  bs.darker(s["pad"], 1.2), chamfer=0.002, taper=0.8)
            rx = leg_radius(bs, 1.0)[0]
            m.loft("Body", "Gear", [(k + V(0, 0, z), rx + 0.004, ry + 0.008, ry + 0.008, lo) for z in (-0.024, -0.013)],
                   bs.darker(s["pad"], 0.7), sides=8)
        elif s.get("knee_patch", True):                            # knee reinforcement and the seams round it
            m.box("Body", "Tex_Cloth", k + V(0, -ry + 0.0005, -0.004), (0.052, 0.009, 0.074), lo, tint(flat, 0.82),
                  chamfer=0.0035, taper=0.84)
            for z in (0.026, -0.040):
                m.box("Body", "Tex_Cloth", k + V(0, -ry - 0.001, z), (0.055, 0.007, 0.0065), lo, tint(flat, 0.70))
        muddy(m, since)
        boots(bs, m, s, sd)


# --------------------------------------------------------------------------- head
def head(bs, m, s):
    since = len(m.parts)
    bs.head(m, s)
    retag(m, since, {"Cloth": "Tex_Cloth"})
    skin, mask = s["skin"], s.get("mask")
    covered = "balaclava" in s or s.get("hooded")
    for sd in (1, -1):
        for off in (-0.0056, 0.0056):                                     # whites either side of the iris
            m.box("Body", "Skin", V(sd * 0.0182 + off, -0.0435 + abs(off) * 0.05, 0.9436), (0.0040, 0.0018, 0.0036),
                  "Head", rgb("a89a88"), rot=(0, 0, sd * 3))
        if covered:
            continue
        m.box("Body", "Skin", V(sd * 0.0498, 0.006, 0.936), (0.0028, 0.0080, 0.0130), "Head", bs.darker(skin, 0.62),
              rot=(8, 0, sd * -12))
        if mask is not None:                                              # the mask's strap back over the ear
            m.sweep("Body", "Tex_Cloth", [V(sd * 0.0455, -0.018, 0.928), V(sd * 0.0500, 0.010, 0.9265),
                                          V(sd * 0.0400, 0.044, 0.926)], 0.0075, 0.0030, "Head", tint(mask, 0.80),
                    side=V(0, 0, 1))


CAP = [(0.964, 0.0492, 0.0592, 0.0572, 0.001, 0.014), (0.9705, 0.0496, 0.0600, 0.0576, 0.001, 0.013),
       (0.9925, 0.0480, 0.0586, 0.0546, 0.002, 0.009), (1.0065, 0.0420, 0.0522, 0.0486, 0.0025, 0.005),
       (1.0150, 0.0300, 0.0362, 0.0350, 0.003, 0.002), (1.0180, 0.0095, 0.0112, 0.0118, 0.004, 0.0)]


def cap_front(x, z):
    """y of the cap's front surface at (x, z)."""
    for a, b in zip(CAP, CAP[1:]):
        if z <= b[0]:
            break
    k = max(0.0, min(1.0, (z - a[0]) / (b[0] - a[0])))
    rx, ryf, yc = (a[i] + (b[i] - a[i]) * k for i in (1, 2, 4))
    sn = min(0.999, abs(x) / rx) ** (1 / 0.72)
    return yc - math.cos(math.asin(sn)) ** 0.72 * ryf


def cap(bs, m, col):
    def panels(c, n):
        a = math.atan2(c.x, -c.y)
        return tuple(x * (1.07 if abs(a) < 0.8 else (0.94 if int((a + math.pi) * 2.2) % 2 else 1.0)) for x in col)
    m.loops("Headgear", "Tex_Cloth", [bs.oval(z, rx, f, b, yc, dip, n=14) for z, rx, f, b, yc, dip in CAP], "Head",
            tint(panels))
    # sweat band round the edge
    m.loops("Headgear", "Tex_Cloth", [bs.oval(0.9632, 0.0505, 0.0606, 0.0586, 0.001, 0.014, n=14),
                                      bs.oval(0.9690, 0.0507, 0.0610, 0.0588, 0.001, 0.013, n=14)], "Head",
            tint(col, 0.76))
    brim = []
    n = 11
    for i in range(n):
        a = math.radians(-64 + i * 128 / (n - 1))
        edge = (abs(i - 5) / 5.0) ** 2                                        # the sides curl down
        inner = V(math.sin(a) * 0.047, -math.cos(a) * 0.056, 0.9700 - 0.004 * edge)
        outer = V(math.sin(a) * 0.052, -math.cos(a) * 0.056 - 0.049 * math.cos(a * 1.22), 0.9665 - 0.0135 * edge)
        mid = inner.lerp(outer, 0.55) + V(0, 0, 0.0015)
        brim.append([inner + V(0, 0, 0.0052), mid + V(0, 0, 0.0048), outer + V(0, 0, 0.0032), outer, mid, inner])
    m.loops("Headgear", "Tex_Cloth", brim, "Head", tint(lambda c, n_: tuple(x * (0.66 if n_.z < -0.3 else 0.86)
                                                                            for x in col)))
    m.prism("Headgear", "Tex_Cloth", V(0, 0.004, 1.0165), V(0, 0.004, 1.0215), 0.0055, 0.0038, "Head",
            tint(col, 0.8), sides=8)
    m.box("Headgear", "Gear", V(0, 0.0568, 0.9605), (0.030, 0.004, 0.0062), "Head", rgb("26231a"), chamfer=0.001)
    m.box("Headgear", "Gear", V(0.006, 0.0590, 0.9605), (0.008, 0.003, 0.0085), "Head", rgb("6b634a"), chamfer=0.001)
    # the badge, bent round the front panel
    xs = (-0.0125, -0.0042, 0.0042, 0.0125)
    zs = (0.9728, 0.9840, 0.9945)
    x0, y0, x1, y1 = DECALS["badge"]
    verts, uv = [], []
    for lift in (0.0022, -0.0030):
        for j, z in enumerate(zs):
            for i, x in enumerate(xs):
                verts.append(V(x, cap_front(x, z) - lift, z))
                uv.append(((x0 + (x1 - x0) * i / 3) / 256.0, 1.0 - (y1 - (y1 - y0) * j / 2) / 256.0))
    faces = []
    for base in (0, 12):
        faces += [(base + j * 4 + i, base + j * 4 + i + 1, base + (j + 1) * 4 + i + 1, base + (j + 1) * 4 + i)
                  for j in range(2) for i in range(3)]
    rim = [0, 1, 2, 3, 7, 11, 10, 9, 8, 4]
    faces += [(a, b, b + 12, a + 12) for a, b in zip(rim, rim[1:] + rim[:1])]
    add(m, "Headgear", "Tex_Decal", verts, faces, "Head", (1.0, 1.0, 1.0), uv=uv)


# --------------------------------------------------------------------------- belt kit
def belt_kit(bs, m, s, colour, where):
    """Pouches on the belt. where: angles in degrees, 0 = left side, -90 = front, 180 = right side."""
    rx, f, b = bs.torso_at(0.541, s["bulk"])
    for deg, wide in where:
        a = math.radians(deg)
        ry = f if math.sin(a) < 0 else b
        at = V(math.cos(a) * (rx + 0.007), math.sin(a) * (ry + 0.007), 0.520)
        out = V(math.cos(a) / rx, math.sin(a) / ry, 0)
        p = Pack(m, frame(at, out), "Hips", "Body", tile=0.150 / m.h)
        pouch(p, wide, 0.052, 0.024, colour)
        p.strap([V(0, -0.001, 0.016), V(0, 0.002, 0.033), V(0, -0.003, 0.036)], wide * 0.4, 0.004, tint(colour, 0.7))


def holster(bs, m, s, colour):
    """Drop-leg holster on the right thigh with the pistol seated in it."""
    sd, up = -1, "UpperLeg.R"
    h, k = bs.mirrored(bs.HIP, sd), bs.mirrored(bs.KNEE, sd)

    def on_leg(z):
        t = (h.z - z) / (h.z - k.z)
        return h.lerp(k, t), leg_radius(bs, t)
    wrap = Pack(m, lambda v: Vector(v), up, "Body", tile=0.150 / m.h)
    for z in (0.468, 0.412):
        c, (rx, ry) = on_leg(z)
        pts = [c + V(math.cos(a) * (rx + 0.0035), math.sin(a) * (ry + 0.0035), 0)
               for a in (-math.pi / 2 + math.pi / 8 + i * math.pi / 4 for i in range(9))]
        wrap.strap(pts, 0.0105, 0.0040, tint(colour, 0.86), side=V(0, 0, 1))
    c, (rx, ry) = on_leg(0.445)
    x = c.x - (rx * C + 0.012)
    loops = [[V(x + dx, y, z) for dx, y in ((-0.012, -0.020 * k2), (-0.012, 0.022 * k2), (0.009, 0.025 * k2),
                                            (0.009, -0.024 * k2))]
             for z, k2 in ((0.399, 0.62), (0.406, 0.76), (0.462, 1.0), (0.478, 1.06))]
    m.loops("Body", "Tex_Leather", loops, up, tint(colour))
    m.box("Body", "Tex_Leather", V(x - 0.013, 0.0, 0.468), (0.005, 0.014, 0.036), up, tint(colour, 0.72), chamfer=0.0012)
    m.prism("Body", "Gear", V(x - 0.016, 0.0, 0.478), V(x - 0.020, 0.0, 0.478), 0.0036, 0.0032, up, rgb("8a8062"), sides=4)
    # pistol: slide, beavertail and a raked grip
    metal = rgb("232324")
    m.box("Body", "Gear", V(x, -0.001, 0.485), (0.016, 0.040, 0.016), up, metal, rot=(-10, 0, 0), chamfer=0.002)
    m.box("Body", "Gear", V(x, 0.017, 0.502), (0.0155, 0.019, 0.034), up, rgb("2e2b26"), rot=(-28, 0, 0), chamfer=0.004)
    m.box("Body", "Gear", V(x, 0.027, 0.519), (0.0165, 0.022, 0.006), up, metal, rot=(-28, 0, 0), chamfer=0.0015)
    wrap.strap([V(x + 0.006, 0.0, 0.468), V(x + 0.012, -0.004, 0.505),
                V(-bs.torso_at(0.538, s["bulk"])[0] * C - 0.010, -0.004, 0.538)], 0.020, 0.0045, tint(colour, 0.80),
               side=V(0, 1, 0))


# --------------------------------------------------------------------------- the chest rig
def unwarp_z(bs, z):
    for (a, wa), (b, wb) in zip(bs.WARP, bs.WARP[1:]):
        if z <= wb:
            return a + (z - wa) * (b - a) / (wb - wa)
    return z


class Wearer:
    """The torso's surface in metres, for gear authored standing on the ground."""

    def __init__(self, bs, m, bulk):
        self.bs, self.m, self.bulk = bs, m, bulk

    def place(self, v):
        return V(v[0] / self.m.h, v[1] / self.m.h, unwarp_z(self.bs, v[2] / self.m.h))

    def z(self, f):
        """Height in metres of a height authored as a fraction of the body."""
        return self.bs.warp_z(f) * self.m.h

    def skin(self, x, z, side=-1, gap=0.0):
        """y of the clothed torso at (x, z) in metres: side -1 is the front, 1 the back."""
        rx, f, b = (v * self.m.h for v in self.bs.torso_at(unwarp_z(self.bs, z / self.m.h), self.bulk))
        d = f if side < 0 else b
        a, e, ax = rx * S, rx * C, abs(x)
        if ax <= a:
            y = d * C
        else:
            y = d * (C - min(1.0, (ax - a) / (e - a)) * (C - S))
        return side * (y + gap)

    def normal(self, x, z, side=-1):
        dx = 0.012
        slope = (self.skin(x + dx, z, side) - self.skin(x - dx, z, side)) / (2 * dx)
        return V(-slope * side * 0.8, side, 0).normalized()


def slab(w, p, rows, inner, outer, side, colour, cols=9):
    """A panel hugging the front or back: rows of (height fraction, half width in metres)."""
    loops = []
    for f, hw in rows:
        z = w.z(f)
        xs = [-hw + 2 * hw * i / (cols - 1) for i in range(cols)]
        loops.append([V(x, w.skin(x, z, side, outer), z) for x in xs]
                     + [V(x, w.skin(x, z, side, inner), z) for x in xs[::-1]])
    p.loft("Tex_Cloth", loops, tint(colour), smooth=False)


def band(w, p, f, hw, gap, side, height, colour, cols=9):
    """A run of webbing sewn across a panel."""
    z = w.z(f)
    p.strap([V(x, w.skin(x, z, side, gap), z) for x in (-hw + 2 * hw * i / (cols - 1) for i in range(cols))],
            height, 0.0045, tint(colour), side=V(0, 0, 1))


def chest_rig(bs, m, s, colour, pouch_colour, strap_colour, mags=4, mag_width=0.062, spacing=0.069, upper=True,
              radio=True, bulk=None):
    bulk = s["bulk"] if bulk is None else bulk
    w = Wearer(bs, m, bulk)
    p = Pack(m, w.place, "Chest", "Vest")
    h = m.h
    # the wrap round the ribs, bound top and bottom
    loops = []
    for f, gap in ((0.606, 0.004), (0.611, 0.0085), (0.690, 0.0085), (0.697, 0.004)):
        loops.append(girdle(bs, f, bulk, gap, 1.01))
    m.loops("Vest", "Tex_Cloth", loops, "Chest", tint(colour))
    ring = girdle(bs, 0.680, bulk, 0.0100, 1.01)
    belt = Pack(m, lambda v: Vector(v), "Chest", "Vest", tile=0.150 / h)
    belt.strap(ring[15:] + ring[:15] + [ring[15]], 0.0085, 0.0032, tint(strap_colour), side=V(0, 0, 1))
    slab(w, p, ((0.686, 0.138), (0.705, 0.130), (0.735, 0.116), (0.750, 0.100)), 0.006, 0.019, -1, colour, cols=7)
    slab(w, p, ((0.686, 0.132), (0.720, 0.128), (0.775, 0.112), (0.795, 0.086)), 0.005, 0.021, 1, colour, cols=7)
    for f, hw in ((0.706, 0.116), (0.737, 0.104), (0.768, 0.090), (0.640, 0.128)):
        band(w, p, f, hw, 0.0245 if f > 0.69 else 0.0185, 1, 0.027, tuple(x * 0.9 for x in pouch_colour), cols=5)
    # the magazine pouches, the pale face of the rig
    for i in range(mags):
        x = (i - (mags - 1) / 2) * spacing
        z = w.z(0.649)
        at = V(x, w.skin(x, z, -1, 0.013), z)
        q = Pack(m, lambda v, t=frame(at, w.normal(x, z) + V(0, -0.5, 0)): w.place(t(v)), "Chest", "Vest")
        tone = tuple(c * (1.0 + 0.05 * ((i % 2) * 2 - 1)) for c in pouch_colour)
        pouch(q, mag_width, 0.128, 0.040, tone)
    # two utility pouches above, webbing between them
    for sd in (1, -1) if upper else ():
        x, z = sd * 0.064, w.z(0.718)
        at = V(x, w.skin(x, z, -1, 0.018), z)
        q = Pack(m, lambda v, t=frame(at, w.normal(x, z) + V(0, -0.7, 0)): w.place(t(v)), "Chest", "Vest")
        pouch(q, 0.060, 0.068, 0.026, tuple(c * 0.92 for c in pouch_colour), tab=False, snap=False)
    for f in (0.702, 0.718, 0.734):
        z = w.z(f)
        p.strap([V(x, w.skin(x, z, -1, 0.0215), z) for x in (-0.030, -0.012, 0.012, 0.030)], 0.019, 0.0045,
                tint(pouch_colour, 0.9), side=V(0, 0, 1))
    # side pouches on the ribs
    for sd in (1, -1):
        z = w.z(0.648)
        rx = bs.torso_at(0.648, bulk)[0] * C * h
        at = V(sd * (rx + 0.011), -0.020, z)
        q = Pack(m, lambda v, t=frame(at, V(sd, -0.12, 0)): w.place(t(v)), "Chest", "Vest")
        pouch(q, 0.090, 0.112, 0.034, tuple(c * 0.88 for c in pouch_colour), tab=False, snap=False)
    # shoulder straps: a padded yoke with webbing over it and a ladder adjuster each side
    for sd in (1, -1):
        def path(gap, lift):
            return [
                V(sd * 0.066, bs.front_y(0.738, bulk, gap + 0.004), 0.738),
                V(sd * 0.067, bs.front_y(0.772, bulk, gap), 0.772),
                V(sd * 0.068, bs.front_y(0.803, bulk, gap), 0.804),
                V(sd * 0.070, -0.024, 0.8390 + bulk + lift), V(sd * 0.070, 0.027, 0.8395 + bulk + lift),
                V(sd * 0.068, bs.back_y(0.803, bulk, gap), 0.804), V(sd * 0.064, bs.back_y(0.772, bulk, gap + 0.003), 0.772)]
        yoke = Pack(m, lambda v: Vector(v), "Chest", "Vest", tile=0.150 / h)
        yoke.strap(path(0.0075, 0.0), 0.027, 0.0080, tint(colour, 0.90), mat="Tex_Cloth")
        yoke.strap(path(0.0125, 0.0050), 0.0135, 0.0036, tint(strap_colour))
        y = bs.front_y(0.772, bulk, 0.0150)                                    # ladder adjuster
        for dz in (0.0048, -0.0048):
            m.box("Vest", "Gear", V(sd * 0.067, y, 0.772 + dz), (0.022, 0.0048, 0.0036), "Chest", BLACK)
        for dx in (0.0095, -0.0095):
            m.box("Vest", "Gear", V(sd * 0.067 + dx, y, 0.772), (0.0035, 0.0048, 0.0130), "Chest", BLACK)
    # sternum strap with its clip
    y = bs.front_y(0.766, bulk, 0.0135)
    sternum = Pack(m, lambda v: Vector(v), "Chest", "Vest", tile=0.150 / h)
    sternum.strap([V(-0.064, y + 0.003, 0.767), V(-0.025, y - 0.001, 0.765), V(0.025, y - 0.001, 0.765),
                   V(0.064, y + 0.003, 0.767)], 0.0075, 0.0030, tint(strap_colour), side=V(0, 0, 1))
    for dx, wd in ((-0.006, 0.011), (0.0065, 0.010)):
        m.box("Vest", "Gear", V(dx, y - 0.004, 0.765), (wd, 0.006, 0.0125), "Chest", BLACK, chamfer=0.0018)
    if not radio:
        return
    # handheld radio on the left strap: body, screen, knobs, whip antenna and its lead
    z = w.z(0.779)
    x, y = 0.121, bs.front_y(0.779, bulk, 0.0215) * h
    p.box("Gear", V(x, y, z), (0.044, 0.030, 0.092), rgb("262722"), chamfer=0.006)
    p.box("Gear", V(x, y - 0.0165, z + 0.016), (0.030, 0.004, 0.026), rgb("46543f"), chamfer=0.001)
    for dz in (-0.014, -0.030):
        p.box("Gear", V(x, y - 0.016, z + dz), (0.026, 0.004, 0.0045), rgb("121310"))
    p.prism("Gear", V(x - 0.010, y, z + 0.045), V(x - 0.010, y, z + 0.060), 0.0070, 0.0062, rgb("3a3b34"), sides=8)
    p.tube([V(x + 0.011, y, z + 0.044), V(x + 0.013, y + 0.004, z + 0.090), V(x + 0.019, y + 0.016, z + 0.175)],
           0.0042, rgb("171814"), sides=5, steps=2)
    p.box("Tex_Webbing", V(x, y - 0.001, z - 0.018), (0.049, 0.036, 0.018), tint(strap_colour), chamfer=0.002)
    p.tube([V(x - 0.022, y, z + 0.030), V(x - 0.046, y - 0.012, z - 0.010), V(x - 0.040, y - 0.014, z - 0.070),
            V(x - 0.020, y + 0.006, z - 0.120)], 0.0035, rgb("1a1b17"), sides=4, steps=2)


# --------------------------------------------------------------------------- the assault pack
# z, half width, depth of the bag, metres from its base
BAG = [(0.000, 0.108, 0.092), (0.014, 0.130, 0.120), (0.070, 0.140, 0.134), (0.180, 0.138, 0.136),
       (0.290, 0.134, 0.128), (0.350, 0.124, 0.114), (0.388, 0.096, 0.086)]


def table(z, i):
    if z <= BAG[0][0]:
        return BAG[0][i]
    for a, b in zip(BAG, BAG[1:]):
        if z <= b[0]:
            return a[i] + (b[i] - a[i]) * (z - a[0]) / (b[0] - a[0])
    return BAG[-1][i]


def bag_front(x, z):
    a, d = table(z, 1), table(z, 2)
    k = min(0.999, abs(x) / a)
    return d / 2 + d / 2 * (1.0 - k ** 4) ** 0.25


def assault_pack(bs, m, s, colour, trim, strap_colour, scale=(1.0, 1.0, 1.0), base_f=0.612, molle=True,
                 side_pouches=True, clips=True, bulk=None, straps=True):
    """A rucksack on the BAG profile, stretched by scale. Returns its Pack, for what each look lashes on."""
    bulk = s["bulk"] if bulk is None else bulk
    w = Wearer(bs, m, bulk)
    y0 = bs.back_y(0.72, bulk, 0.0165) * m.h
    base = w.z(base_f)
    sx, sy, sz = scale
    p = Pack(m, lambda v: w.place((v[0] * sx, y0 + v[1] * sy, base + v[2] * sz)), "Chest", "Backpack")
    loops = []
    for z, a, d in BAG:
        lp = rounded(0, d / 2, z, a, d / 2, 18, 0.5)
        if 0.01 < z < 0.37:
            lp = [q + V(q.x, q.y - d / 2, 0).normalized() * m.rng.uniform(-0.003, 0.003) for q in lp]
        loops.append(lp)
    p.loft("Tex_Cloth", loops, tint(colour))
    # lid, overhanging the top
    p.loft("Tex_Cloth", [rounded(0, d / 2 + 0.004, z, a, d / 2, 18, 0.5) for z, a, d in
                         ((0.305, 0.142, 0.142), (0.318, 0.145, 0.146), (0.360, 0.136, 0.134),
                          (0.395, 0.112, 0.108), (0.410, 0.070, 0.064))], tint(colour, 1.10))
    # binding round the lid's edge
    p.tube([V(x, bag_front(x, 0.305) + 0.012, 0.309 - 0.006 * (abs(x) > 0.1)) for x in
            (-0.136, -0.112, -0.060, 0.0, 0.060, 0.112, 0.136)], 0.0045, tint(trim, 0.8), sides=4, mat="Tex_Cloth",
           steps=1)
    # front pocket
    q = Pack(m, lambda v: p.place((v[0], bag_front(0, 0.110) - 0.006 + v[1], 0.108 + v[2])), "Chest", "Backpack")
    pouch(q, 0.172, 0.168, 0.044, tuple(c * 0.95 for c in colour), sides=14, tab=False, snap=False)
    q.strap([V(-0.060, 0.0555, 0.020), V(0, 0.0560, 0.020), V(0.060, 0.0555, 0.020)], 0.011, 0.003, tint(strap_colour, 0.8),
            side=V(0, 0, 1))
    q.box("Gear", V(0.052, 0.060, 0.012), (0.008, 0.005, 0.024), rgb("6f6850"), chamfer=0.0015)
    for z in (0.015, -0.030):
        q.strap([V(x, 0.0535 - abs(x) * 0.05, z - 0.028) for x in (-0.072, -0.036, 0.0, 0.036, 0.072)], 0.022, 0.0045,
                tint(trim), side=V(0, 0, 1))
    # webbing across the face between pocket and lid
    for z in (0.218, 0.250, 0.282) if molle else ():
        p.strap([V(x, bag_front(x, z) + 0.0055, z) for x in (-0.092, -0.060, -0.030, 0.0, 0.030, 0.060, 0.092)],
                0.022, 0.0048, tint(trim, 1.02), side=V(0, 0, 1))
    for x, z in ((-0.045, 0.266), (0.030, 0.234)) if molle else ():
        p.box("Gear", V(x, bag_front(x, z) + 0.011, z), (0.009, 0.006, 0.030), BLACK, chamfer=0.002)
    # compression straps down off the lid, with buckles
    for sd in (1, -1):
        x = sd * 0.112
        p.strap([V(x, 0.055, 0.416), V(x, bag_front(x, 0.385) + 0.006, 0.392), V(x, bag_front(x, 0.345) + 0.015, 0.350),
                 V(x, bag_front(x, 0.300) + 0.017, 0.298), V(x, bag_front(x, 0.250) + 0.014, 0.248)],
                0.024, 0.0050, tint(strap_colour, 1.05))
        if clips:
            p.clip(V(x, bag_front(x, 0.214) + 0.017, 0.214), 0.032, 0.050)
        else:
            p.box("Gear", V(x, bag_front(x, 0.214) + 0.017, 0.214), (0.030, 0.010, 0.026), BLACK, chamfer=0.003)
        p.strap([V(x, bag_front(x, z) + 0.011, z) for z in (0.188, 0.130, 0.070, 0.022)] + [V(x, 0.070, -0.004)],
                0.020, 0.0048, tint(strap_colour, 0.92))
    # side pouches and the straps over them
    for sd in (1, -1) if side_pouches else ():
        q = Pack(m, lambda v, t=frame(V(sd * 0.134, 0.064, 0.112), V(sd, 0, 0)): p.place(t(v)), "Chest", "Backpack")
        pouch(q, 0.086, 0.150, 0.040, tuple(c * 0.90 for c in colour), sides=12)
        for z in (0.222, 0.285):
            a, d = table(z, 1), table(z, 2)
            p.strap([V(sd * a * 0.95, d * 0.90, z), V(sd * (a + 0.006), d * 0.62, z), V(sd * (a + 0.006), d * 0.28, z),
                     V(sd * a * 0.98, 0.006, z)], 0.017, 0.0045, tint(strap_colour), side=V(0, 0, 1))
        p.box("Gear", V(sd * (table(0.285, 1) + 0.010), 0.070, 0.285), (0.007, 0.026, 0.024), BLACK, chamfer=0.002)
    # grab handle
    p.tube([V(-0.052, 0.040, 0.396), V(-0.040, 0.028, 0.436), V(0.0, 0.026, 0.446), V(0.040, 0.028, 0.436),
            V(0.052, 0.040, 0.396)], 0.0075, tint(strap_colour, 0.8), sides=6, mat="Tex_Cloth", steps=2)
    # padded back
    for z0, z1 in ((0.030, 0.170), (0.185, 0.340)):
        p.box("Tex_Cloth", V(0, -0.002, (z0 + z1) / 2), (0.205, 0.020, z1 - z0), tint(colour, 0.66), chamfer=0.007)
    if straps:
        bs.pack_straps(m, lambda: pack_straps(bs, m, s, strap_colour, y0 / m.h, bulk))
    return p


def pack_straps(bs, m, s, colour, y0, bulk):
    """The shoulder straps of a worn pack, over the shoulders and back under the arms."""
    p = Pack(m, lambda v: Vector(v), "Chest", "Backpack", tile=0.150 / m.h)
    for sd in (1, -1):
        front = lambda z, g: V(sd * 0.073, bs.front_y(z, bulk, g), z)
        over = [V(sd * 0.068, y0 + 0.004, 0.815), V(sd * 0.072, 0.036, 0.8465 + bulk),
                V(sd * 0.073, -0.022, 0.8475 + bulk), front(0.806, 0.0185), front(0.770, 0.0185)]
        p.strap(over, 0.0225, 0.0062, tint(colour, 0.90), mat="Tex_Cloth")
        p.strap([front(0.771, 0.020), front(0.720, 0.0215), front(0.672, 0.0215)], 0.0125, 0.0038, tint(colour))
        for dz in (0.0, -0.030):
            m.box("Backpack", "Gear", front(0.748 + dz, 0.024), (0.018, 0.0055, 0.0075), "Chest", BLACK, chamfer=0.0015)
        p.strap([front(0.674, 0.019), V(sd * 0.106, -0.040, 0.645), V(sd * 0.108, 0.034, 0.632),
                 V(sd * 0.068, y0 + 0.008, 0.628)], 0.0120, 0.0038, tint(colour, 0.85), side=V(0, 0, 1))


# --------------------------------------------------------------------------- looks
def militia(bs, m):
    uni = rgb("6b5a3b")
    s = {"skin": bs.SKIN, "jacket": uni, "pants": rgb("594b33"), "boots": rgb("4a3826"), "belt": rgb("44381f"),
         "gloves": rgb("3a342a"), "mask": rgb("4d4933"), "scarf": rgb("575038"), "bulk": 0.003, "collar": True,
         "patches": {-1: ("unit", 0.040), 1: ("tab", 0.030)},
         "armband": (1, rgb("8c3027"))}                      # the red band that marks them out
    torso(bs, m, s)
    legs(bs, m, s)
    arms(bs, m, s)
    head(bs, m, s)
    collar(bs, m, s)
    belt_kit(bs, m, s, rgb("5e5035"), [(-44, 0.040), (6, 0.048), (150, 0.042)])
    holster(bs, m, s, rgb("453722"))
    cap(bs, m, rgb("574f37"))
    chest_rig(bs, m, s, rgb("51462d"), rgb("877349"), rgb("493f29"))
    assault_pack(bs, m, s, rgb("565036"), rgb("69603f"), rgb("463f2b"))
