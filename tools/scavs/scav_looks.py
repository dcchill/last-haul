"""
The other seven scav looks of docs/development/Scav art/scav_sheet.png in the detailed textured style, and
the parts only they wear. Built on scav_detail.py; each function takes the loaded build_scavs module as `bs`.
Chest rigs, the leather vest and packs are authored here too and exported as items by scav_gear.py.
"""
import math

from mathutils import Matrix, Vector

V = lambda *a: Vector(a)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


# --------------------------------------------------------------------------- the body in one go
def body(bs, m, s):
    d = bs.detail
    d.torso(bs, m, s)
    d.legs(bs, m, s)
    d.arms(bs, m, s)
    d.head(bs, m, s)


def as_camo(bs, m, since=0):
    """Puts every cloth part added since `since` into camouflage, hood and mask included."""
    bs.detail.remat(m, since, {"Tex_Cloth": "Tex_Camo"})


# --------------------------------------------------------------------------- headgear
def hood(bs, m, col, peak=0.0, deep=0.0):
    """Hood up, hugging the face and draping onto the shoulders, with a hem round the opening and a seam
    over the crown. peak raises a point, deep pulls the brim further forward."""
    d = bs.detail
    spec = [  # z, rx, ry front, ry back, y centre, half opening (deg), edge drop, weight
        (0.822, 0.092, 0.066, 0.083, 0.008, 34, 0.024, {"Chest": 1.0}),
        (0.850, 0.064, 0.064, 0.072, 0.006, 46, 0.008, {"Chest": 0.4, "Neck": 0.6}),
        (0.886, 0.056, 0.067, 0.065, 0.004, 55, 0.0, {"Neck": 0.3, "Head": 0.7}),
        (0.926, 0.059, 0.071 + deep, 0.069, 0.004, 54, 0.0, {"Head": 1.0}),
        (0.964, 0.0595, 0.074 + deep, 0.073, 0.005, 50, 0.0, {"Head": 1.0}),
        (0.994, 0.0525, 0.073 + deep, 0.069, 0.007, 41, 0.0, {"Head": 1.0}),
        (1.014, 0.0350, 0.064 + deep, 0.054, 0.012, 28, 0.0, {"Head": 1.0})]
    n = 13
    # radius round the back: a crease either side of the crown seam and soft folds down the sides
    crease = [1.0, 1.02, 0.975, 1.015, 0.96, 0.95, 1.075, 0.95, 0.96, 1.015, 0.975, 1.02, 1.0]
    rows, weights = [], []
    for z, rx, ryf, ryb, yc, gap, drop, w in spec:
        row = []
        for i in range(n):
            ang = math.radians(-90 + gap + i * (360 - 2 * gap) / (n - 1))
            cs, sn = math.cos(ang), math.sin(ang)
            fold = crease[i] * m.rng.uniform(0.985, 1.015) if z > 0.85 and 0 < i < n - 1 else 1.0
            dz = -drop if i in (0, n - 1) else (-drop * 0.4 if i in (1, n - 2) else 0.0)
            row.append(V(cs * rx * fold, yc + sn * (ryf if sn < 0 else ryb) * fold, z + dz))
        rows.append(row)
        weights.append(w)
    apex = V(0, 0.017 + peak * 0.6, 1.027 + peak)

    def lining(c, nrm):
        base = col(c, nrm) if callable(col) else col
        inward = nrm.x * c.x + nrm.y * (c.y - 0.008) < 0 and nrm.z < 0.4
        return bs.darker(base, 0.62) if inward else base
    m.shell("Headgear", "Tex_Cloth", rows, apex, weights, d.tint(lining), thick=0.007)
    # the peak of the opening, carried back to the point of the crown
    lip = []
    for i in range(7):
        u = i / 6.0
        arch = math.sin(math.pi * u)
        front = rows[5][0].lerp(rows[5][-1], u) + V(0, -0.012 * arch, -0.006 - 0.007 * arch)
        crown = rows[6][0].lerp(rows[6][-1], u) + V(0, -0.002 * arch, 0.008 * arch)
        lip.append([front, front + V(0, 0.001, 0.008), crown + V(0, 0, 0.004), apex + V(0, 0, 0.001),
                    apex - V(0, 0, 0.014), crown - V(0, 0, 0.011)])

    def brim(c, nrm):
        base = col(c, nrm) if callable(col) else col
        return bs.darker(base, 0.64) if nrm.z < -0.3 else base
    m.loops("Headgear", "Tex_Cloth", lip, "Head", d.tint(brim))
    for edge in (0, n - 1):                                            # stitched hem down each side
        pts = [rows[r][edge] + V(0, -0.0025, 0) for r in range(6)]
        m.sweep("Headgear", "Tex_Cloth", pts, 0.0065, 0.0095, weights[:6], d.tint(col, 0.80), side=V(1, 0, 0))
    mid = n // 2
    seam = [rows[r][mid] + V(0, 0.0012, 0) for r in range(7)] + [apex + V(0, 0.001, 0.001)]
    m.sweep("Headgear", "Tex_Cloth", seam, 0.0055, 0.0030, weights + [{"Head": 1.0}], d.tint(col, 0.84))


def beanie(bs, m, col):
    """A ribbed knit cap: turned-up cuff, crown slouching to the back."""
    d = bs.detail
    n = 20

    def ribbed(z, rx, ryf, ryb, yc, dip, depth=0.025):
        loop = bs.oval(z, rx, ryf, ryb, yc, dip, n=n)
        return [V(p.x * (1 - depth * (i % 2)), yc + (p.y - yc) * (1 - depth * (i % 2)), p.z) for i, p in enumerate(loop)]

    def knit(base):
        return lambda c, nrm: tuple(x * (1.0 if int((math.atan2(c.x, -c.y) + math.pi) / (math.pi / 10)) % 2 else 0.88)
                                    for x in base)
    m.loops("Headgear", "Tex_Cloth", [ribbed(0.961, 0.0478, 0.0583, 0.0553, 0.001, 0.020),
                                      ribbed(0.965, 0.0510, 0.0620, 0.0590, 0.001, 0.020),
                                      ribbed(0.983, 0.0505, 0.0606, 0.0596, 0.001, 0.015),
                                      ribbed(0.986, 0.0472, 0.0562, 0.0562, 0.001, 0.015)], "Head",
            d.tint(knit(bs.darker(col, 0.86))))
    m.loops("Headgear", "Tex_Cloth", [ribbed(0.981, 0.0478, 0.0565, 0.0572, 0.002, 0.016),
                                      ribbed(1.000, 0.0462, 0.0512, 0.0585, 0.005, 0.010),
                                      ribbed(1.014, 0.0350, 0.0350, 0.0510, 0.013, 0.004),
                                      ribbed(1.023, 0.0140, 0.0130, 0.0235, 0.030, 0.0)], "Head", d.tint(knit(col)))
    m.box("Headgear", "Gear", V(0.020, -0.0588, 0.9715), (0.011, 0.0030, 0.0085), "Head", rgb("3a342a"),
          rot=(0, 0, 22))


# --------------------------------------------------------------------------- odds and ends
def cross_strap(bs, m, s, col, from_left=True, width=0.019):
    """A leather strap from one shoulder across the chest and back to the opposite hip, with its buckle."""
    d = bs.detail
    bulk = s["bulk"] + (0.004 if s.get("quilt") else 0.0)
    sd = 1 if from_left else -1
    gap = 0.0055
    blend = [{"Chest": 1.0}] * 3 + [{"Spine": 0.5, "Chest": 0.5}, {"Hips": 0.5, "Spine": 0.5}]
    front = [V(sd * 0.072, 0.018, 0.846 + bulk), V(sd * 0.068, -0.030, 0.838 + bulk),
             V(sd * 0.048, bs.front_y(0.775, bulk, gap), 0.775), V(0, bs.front_y(0.685, bulk, gap), 0.685),
             V(-sd * 0.060, bs.front_y(0.585, bulk, gap), 0.575)]
    m.sweep("Body", "Tex_Leather", front, width, 0.0060, blend, d.tint(col))
    back = [V(sd * 0.072, 0.018, 0.846 + bulk), V(sd * 0.040, bs.back_y(0.76, bulk, gap), 0.76),
            V(-sd * 0.010, bs.back_y(0.68, bulk, gap), 0.68), V(-sd * 0.060, bs.back_y(0.585, bulk, gap), 0.575)]
    m.sweep("Body", "Tex_Leather", back, width, 0.0060, [blend[0]] * 2 + blend[3:], d.tint(col))
    at = front[3].lerp(front[4], 0.90) + V(0, -0.0045, 0)       # below any chest rig
    tilt = (0, sd * 30, 0)
    m.box("Body", "Gear", at, (0.026, 0.0055, 0.019), blend[4], rgb("8a8062"), rot=tilt, chamfer=0.0015)
    m.box("Body", "Gear", at + V(0, -0.0030, 0), (0.016, 0.0030, 0.009), blend[4], rgb("25211a"), rot=tilt)


def bottle(bs, m, group, base, height, bone, glass, label, lean=0.0):
    """A glass bottle: body, shoulder, neck, cap and a paper label."""
    def ring(z, r):
        return [base + V(math.cos(2 * math.pi * i / 10) * r + lean * z, math.sin(2 * math.pi * i / 10) * r, z)
                for i in range(10)]
    bs.detail.add(m, group, "Gear", [p for z, r in ((0, 0.0135), (0.006, 0.0172), (height * 0.60, 0.0172),
                                                   (height * 0.72, 0.0120), (height * 0.80, 0.0068),
                                                   (height * 0.96, 0.0068)) for p in ring(z, r)],
                  [(r * 10 + i, r * 10 + (i + 1) % 10, (r + 1) * 10 + (i + 1) % 10, (r + 1) * 10 + i)
                   for r in range(5) for i in range(10)] + [tuple(range(10))[::-1], tuple(range(50, 60))],
                  [{bone: 1.0}] * 60, glass, smooth=True)
    m.loops(group, "Tex_Cloth", [ring(height * 0.18, 0.0179), ring(height * 0.44, 0.0179)], bone,
            bs.detail.tint(label))
    m.loops(group, "Gear", [ring(height * 0.95, 0.0080), ring(height * 1.02, 0.0076)], bone, rgb("6a6048"))


def slung_belt(bs, m, s, col):
    """A second belt riding low over one hip, with cartridge loops."""
    d = bs.detail
    bulk = s["bulk"]
    rx = bs.torso_at(0.52, bulk)[0]
    pts = [V(-rx - 0.006, -0.015, 0.536), V(-0.075, bs.front_y(0.52, bulk, 0.012), 0.518),
           V(-0.020, bs.front_y(0.51, bulk, 0.014), 0.506), V(0.045, bs.front_y(0.505, bulk, 0.014), 0.501),
           V(0.085, -0.050, 0.505), V(rx + 0.008, -0.008, 0.514), V(0.075, bs.back_y(0.52, bulk, 0.010), 0.526),
           V(0, bs.back_y(0.53, bulk, 0.008), 0.532), V(-0.075, bs.back_y(0.54, bulk, 0.010), 0.536),
           V(-rx - 0.006, -0.015, 0.536)]
    m.sweep("Body", "Tex_Leather", pts, 0.0145, 0.0065, "Hips", d.tint(col), side=V(0, 0, 1))
    for i, x in enumerate((-0.052, -0.038, -0.024, 0.016, 0.030)):
        z = 0.512 - (x + 0.052) * 0.13
        m.prism("Body", "Gear", V(x, bs.front_y(0.51, bulk, 0.021), z - 0.009),
                V(x, bs.front_y(0.51, bulk, 0.021), z + 0.011), 0.0044, 0.0038, "Hips", rgb("8c6f38"), sides=5)


def bedroll(p, x0, x1, y, z, r, colour, strap):
    """A rolled blanket lying across the top of a pack, lashed with two straps."""
    d = p.detail
    loops = []
    for t, k in ((0.0, 0.84), (0.05, 1.0), (0.30, 0.95), (0.52, 1.03), (0.76, 0.96), (0.95, 1.0), (1.0, 0.84)):
        x = x0 + (x1 - x0) * t
        loops.append([V(x, y + math.cos(2 * math.pi * i / 10) * r * k,
                        z + math.sin(2 * math.pi * i / 10) * r * k) for i in range(10)])
    p.loft("Tex_Cloth", loops, d.tint(colour))
    for x, s in ((x0, -1), (x1, 1)):
        for k, depth, tone in ((0.62, 0.004, 0.62), (0.30, 0.008, 0.85)):
            p.prism("Tex_Cloth", V(x - s * 0.004, y, z), V(x + s * depth, y, z), r * k, r * k * 0.9,
                    d.tint(colour, tone), sides=8)
    for t in (0.20, 0.80):
        x = x0 + (x1 - x0) * t
        pts = [V(x, y + math.cos(a) * (r + 0.004), z + math.sin(a) * (r + 0.004))
               for a in (math.radians(v) for v in range(-100, 235, 42))]
        p.strap([V(x, y + 0.012, z - r - 0.030)] + pts + [V(x, y - 0.030, z - r - 0.030)], 0.019, 0.0045,
                d.tint(strap))
        p.box("Gear", V(x, y + r + 0.007, z), (0.024, 0.010, 0.020), rgb("1d1c18"), chamfer=0.002)


# --------------------------------------------------------------------------- outlaw
def outlaw(bs, m):
    d = bs.detail
    jacket = rgb("4d4a47")
    s = {"skin": rgb("8c6048"), "jacket": jacket, "pants": rgb("493b2f"), "boots": rgb("4a3425"),
         "belt": rgb("33281f"), "gloves": rgb("332f2c"), "mask": rgb("3a3735"), "bulk": 0.006, "hooded": True,
         "kneepads": (-1,), "pad": rgb("3d3730"), "armband": (-1, rgb("a02c24")), "pockets": True}
    body(bs, m, s)
    hood(bs, m, rgb("47443f"), peak=0.005, deep=0.008)
    cross_strap(bs, m, s, rgb("2c221a"), from_left=True)
    slung_belt(bs, m, s, rgb("3c2c1e"))
    d.belt_kit(bs, m, s, rgb("55452f"), [(-35, 0.042), (195, 0.046), (120, 0.040)])
    d.chest_rig(bs, m, s, rgb("463a2d"), rgb("6b573c"), rgb("33291e"), mags=3, mag_width=0.073, spacing=0.081,
                upper=False, radio=False)


# --------------------------------------------------------------------------- trader
def holdall(bs, m, s, colour, strap):
    """The soft bag slung on the right hip, part of the trader's pack item."""
    d = bs.detail
    p = d.Pack(m, lambda v: Vector(v), "Hips", "Backpack", tile=0.150 / m.h)

    def block(x, z, hx, hz, hy):
        return [V(x + (v.x), v.y, z + v.z) for v in
                (V(math.copysign(abs(math.cos(a)) ** 0.45, math.cos(a)) * hx, hy,
                   math.copysign(abs(math.sin(a)) ** 0.45, math.sin(a)) * hz)
                 for a in (2 * math.pi * (i + 0.5) / 12 for i in range(12)))]
    x = -0.164
    p.loft("Tex_Cloth", [block(x, 0.462, hx, hz, y) for y, hx, hz in
                         ((-0.068, 0.026, 0.040), (-0.056, 0.036, 0.052), (0.010, 0.038, 0.050),
                          (0.080, 0.036, 0.052), (0.092, 0.026, 0.040))], d.tint(colour))
    p.loft("Tex_Cloth", [block(x - 0.002, 0.506, hx, 0.011, y) for y, hx in
                         ((-0.062, 0.032), (-0.050, 0.043), (0.074, 0.043), (0.086, 0.032))], d.tint(colour, 1.14))
    q = d.Pack(m, d.frame(V(x - 0.035, 0.012, 0.452), V(-1, 0, 0)), "Hips", "Backpack", tile=0.150 / m.h)
    d.pouch(q, 0.092, 0.056, 0.016, tuple(c * 0.86 for c in colour), snap=True, tab=False)
    for y in (-0.040, 0.064):                                       # webbing right round, with buckles
        p.strap([V(x + 0.030, y, 0.420), V(x - 0.036, y, 0.420), V(x - 0.046, y, 0.462), V(x - 0.046, y, 0.512),
                 V(x + 0.020, y, 0.520)], 0.0105, 0.0040, d.tint(strap), side=V(0, 1, 0))
        p.box("Gear", V(x - 0.050, y, 0.492), (0.005, 0.014, 0.012), rgb("1d1b15"), chamfer=0.001)
    p.strap([V(x, -0.044, 0.512), V(x + 0.012, -0.050, 0.545), V(-0.115, -0.026, 0.568), V(-0.113, 0.034, 0.568),
             V(x + 0.012, 0.062, 0.545), V(x, 0.058, 0.512)], 0.0115, 0.0045, d.tint(strap, 0.9), side=V(0, 1, 0))


def trader(bs, m):
    d = bs.detail
    jacket = rgb("485162")
    s = {"skin": bs.SKIN, "jacket": jacket, "pants": rgb("5a4a39"), "boots": rgb("47321f"), "belt": rgb("3a2d1f"),
         "gloves": rgb("34302a"), "mask": rgb("733229"), "scarf": rgb("7c372c"), "bulk": 0.010, "quilt": True,
         "pockets": False, "elbow": False}
    body(bs, m, s)
    d.collar(bs, m, s)
    beanie(bs, m, rgb("63646a"))
    d.belt_kit(bs, m, s, rgb("5d4b32"), [(-40, 0.044), (-142, 0.038)])
    worn = s["bulk"] + 0.007                                        # gear sits out over the quilting
    d.chest_rig(bs, m, s, rgb("50422f"), rgb("826a45"), rgb("3f3426"), mags=3, mag_width=0.068, spacing=0.077,
                upper=True, radio=False, bulk=worn)
    pack, strap = rgb("52565a"), rgb("38342b")
    p = d.assault_pack(bs, m, s, pack, rgb("63604f"), strap, scale=(1.12, 1.14, 1.04), base_f=0.585, molle=False,
                       side_pouches=False, bulk=worn)
    p.detail = d
    bedroll(p, -0.158, 0.158, 0.052, 0.455, 0.043, rgb("665a43"), strap)
    holdall(bs, m, s, rgb("67553a"), strap)


# --------------------------------------------------------------------------- hunter
def tatters(bs, m, tones):
    """Ghillie strips hanging from the hood, the shoulders, arms, back and thighs."""
    d = bs.detail
    r = m.rng
    paint = d.tint(bs.mixed(m, tones))

    def tuft(group, root, out, ln, wt, w=0.030, flare=(0.022, 0.054)):
        if group == "Headgear":
            flare = (0.006, 0.022)
        m.shred(group, "Tex_Camo", root, out, ln * r.uniform(0.8, 1.5), w * r.uniform(0.75, 1.25), wt, paint,
                flare=flare)
    for z, rx, ry, count in ((1.012, 0.040, 0.056, 8), (0.978, 0.056, 0.067, 9), (0.945, 0.060, 0.070, 8),
                             (0.910, 0.058, 0.067, 8), (0.870, 0.062, 0.069, 7)):
        for i in range(count):
            a = math.radians(-35 + 250 * (i + r.uniform(0.2, 0.8)) / count)
            tuft("Headgear", V(math.cos(a) * rx, 0.006 + math.sin(a) * ry, z + r.uniform(-0.01, 0.01)),
                 V(math.cos(a), math.sin(a), 0), 0.050, "Head")
    for z, count, a0, a1 in ((0.826, 18, -38, 218), (0.795, 12, -30, 210), (0.766, 9, -10, 190),
                             (0.712, 8, -5, 185), (0.660, 7, 0, 180), (0.605, 11, -12, 192)):
        for i in range(count):
            a = math.radians(a0 + (a1 - a0) * (i + r.uniform(0.2, 0.8)) / count)
            rx, f, b = bs.torso_at(z, 0.014)
            sn = math.sin(a)
            tuft("Body", V(math.cos(a) * rx, sn * (b if sn > 0 else f), z), V(math.cos(a), sn, 0), 0.068,
                 bs.torso_weights(z), 0.040)
    for sd in (1, -1):
        a, e, w = bs.mirrored(bs.SHOULDER, sd), bs.mirrored(bs.ELBOW, sd), bs.mirrored(bs.WRIST, sd)
        for i in range(20):
            up = i < 12
            p, q = (a, e) if up else (e, w)
            t = r.uniform(0.02, 0.80) if up else r.uniform(0.14, 0.74)
            out = V(sd * r.uniform(0.2, 1.0), r.uniform(-0.5, 1.0), r.uniform(-0.3, 0.5)).normalized()
            tuft("Body", p.lerp(q, t) + out * 0.028, out, 0.050, ("UpperArm" if up else "LowerArm") + bs.sfx(sd))
        h, k = bs.mirrored(bs.HIP, sd), bs.mirrored(bs.KNEE, sd)
        for i in range(9):
            ang = math.radians(-25 + 230 * (i + r.uniform(0.2, 0.8)) / 9)
            out = V(sd * math.cos(ang), math.sin(ang), 0)
            tuft("Body", h.lerp(k, r.uniform(0.08, 0.46)) + out * 0.048, out, 0.058, "UpperLeg" + bs.sfx(sd))


def hunter(bs, m):
    d = bs.detail
    woods = bs.camo(m, [rgb("585941"), rgb("605d45"), rgb("52543d")], 20.0)
    s = {"skin": rgb("8c6048"), "jacket": woods, "pants": woods, "boots": rgb("45341f"), "belt": rgb("3a3320"),
         "gloves": rgb("3c3a2a"), "mask": rgb("4d4c37"), "bulk": 0.008, "hooded": True, "pockets": False,
         "elbow": False, "knee_patch": False}
    body(bs, m, s)
    hood(bs, m, rgb("565842"), peak=0.012, deep=0.010)
    d.belt_kit(bs, m, s, rgb("574b2f"), [(-30, 0.042), (200, 0.046)])
    as_camo(bs, m)
    tatters(bs, m, [rgb("5a5f40"), rgb("6b6749"), rgb("484d34"), rgb("756a4e"), rgb("544732")])
    d.chest_rig(bs, m, s, rgb("4c422a"), rgb("6a5a38"), rgb("3b331f"), mags=3, mag_width=0.072, spacing=0.080,
                upper=False, radio=False)


# --------------------------------------------------------------------------- bandit
def leather_vest(bs, m, s, leather):
    """An open sleeveless vest in brown leather: bound edges, four pockets, broad shoulders."""
    d = bs.detail
    bulk = 0.006
    rows, weights = [], []
    heights = (0.598, 0.628, 0.668, 0.710, 0.748, 0.778, 0.808)
    columns = 15
    for z in heights:
        rx, f, b = bs.torso_at(z, bulk)
        gap = 27 if z < 0.74 else (34 if z < 0.79 else 43)
        row = []
        for i in range(columns):
            a = math.radians(-90 + gap + i * (360 - 2 * gap) / (columns - 1))
            sn, cs = math.sin(a), math.cos(a)
            sq = lambda v: math.copysign(abs(v) ** 0.82, v)
            k = m.rng.uniform(0.99, 1.012)
            row.append(V(sq(cs) * rx * 0.99 * k, sq(sn) * (f if sn < 0 else b) * 0.99 * k, z))
        rows.append(row)
        weights.append({"Spine": 0.5, "Chest": 0.5} if z < 0.7 else {"Chest": 1.0})
    m.shell("Vest", "Tex_Leather", rows, None, weights, d.tint(leather), thick=0.009)
    for edge in (0, columns - 1):                                   # turned-back lapels down the opening
        pts = [rows[r][edge] + V(0, -0.0035, 0) for r in range(len(rows))]
        m.sweep("Vest", "Tex_Leather", pts, 0.0150, 0.0070, weights, d.tint(leather, 1.22))
    for r in (0, len(rows) - 1):
        m.sweep("Vest", "Tex_Leather", rows[r], 0.0085, 0.0100, weights[r], d.tint(leather, 0.82), side=V(0, 0, 1))
    for sd in (1, -1):
        yoke = [V(sd * 0.062, bs.front_y(0.786, bulk, 0.009), 0.786), V(sd * 0.066, -0.040, 0.826),
                V(sd * 0.068, -0.022, 0.8440), V(sd * 0.068, 0.028, 0.8445),
                V(sd * 0.064, bs.back_y(0.790, bulk, 0.008), 0.790)]
        m.sweep("Vest", "Tex_Leather", yoke, 0.034, 0.0090, "Chest", d.tint(leather, 0.94))
        for z, wide, high in ((0.640, 0.044, 0.056), (0.716, 0.036, 0.038)):
            x = sd * 0.058
            y = bs.front_y(z, bulk, 0.003) + 0.005
            p = d.Pack(m, d.frame(V(x, y, z), V(sd * 0.5, -1, 0)), "Chest", "Vest", tile=0.150 / m.h)
            d.pouch(p, wide, high, 0.020, tuple(c * (1.14 if z > 0.7 else 0.9) for c in leather), mat="Tex_Leather")
        m.box("Vest", "Gear", V(sd * 0.063, bs.front_y(0.780, bulk, 0.014), 0.779), (0.014, 0.005, 0.012), "Chest",
              rgb("8a8062"), chamfer=0.0015)
    y = bs.front_y(0.668, bulk, 0.012)                              # one strap holding it closed
    m.sweep("Vest", "Tex_Leather", [V(-0.040, y + 0.004, 0.668), V(0, y - 0.001, 0.666), V(0.040, y + 0.004, 0.668)],
            0.0115, 0.0045, "Chest", d.tint(leather, 0.72), side=V(0, 0, 1))
    m.box("Vest", "Gear", V(0.004, y - 0.005, 0.666), (0.019, 0.006, 0.016), "Chest", rgb("8a8062"), chamfer=0.002)
    m.sweep("Vest", "Tex_Leather", [V(0, bs.back_y(z, bulk, 0.003), z) for z in (0.602, 0.700, 0.800)], 0.007, 0.005,
            "Chest", d.tint(leather, 0.78))


def sheath(bs, m, col):
    """A fighting knife strapped to the left thigh."""
    d = bs.detail
    x, up = 0.121, "UpperLeg.L"
    loops = [[V(x + dx, y * k, z) for dx, y in ((-0.006, -0.015), (-0.006, 0.015), (0.008, 0.013), (0.008, -0.013))]
             for z, k in ((0.372, 0.28), (0.392, 0.70), (0.440, 0.92), (0.474, 1.0))]
    m.loops("Body", "Tex_Leather", loops, up, d.tint(col))
    m.box("Body", "Gear", V(x + 0.001, 0, 0.478), (0.012, 0.034, 0.0065), up, rgb("77735f"), chamfer=0.0015)
    m.prism("Body", "Tex_Leather", V(x + 0.001, 0, 0.481), V(x + 0.001, 0, 0.515), 0.0085, 0.0072, up,
            d.tint(rgb("2c231a")), sides=6)
    m.prism("Body", "Gear", V(x + 0.001, 0, 0.515), V(x + 0.001, 0, 0.523), 0.0092, 0.0070, up, rgb("77735f"), sides=6)
    for z in (0.462, 0.410):
        t = (bs.HIP.z - z) / (bs.HIP.z - bs.KNEE.z)
        c = bs.HIP.lerp(bs.KNEE, t)
        rx, ry = d.leg_radius(bs, t)
        pts = [c + V(math.cos(a) * (rx + 0.004), math.sin(a) * (ry + 0.004), 0)
               for a in (-math.pi / 2 + math.pi / 8 + i * math.pi / 4 for i in range(9))]
        m.sweep("Body", "Tex_Leather", pts, 0.0090, 0.0040, up, d.tint(col, 0.8), side=V(0, 0, 1))


def bandit(bs, m):
    d = bs.detail
    shirt, hide = rgb("50535a"), rgb("262524")
    camo = bs.camo(m, [rgb("665c46"), rgb("5a5340"), rgb("70654c")], 20.0)
    s = {"skin": rgb("8c6048"), "jacket": shirt, "pants": camo, "pants_mat": "Tex_Camo", "boots": rgb("42301f"),
         "belt": rgb("2e251a"), "gloves": rgb("2b2a2d"), "balaclava": rgb("302e2d"), "bulk": -0.002,
         "rolled": True, "kneepads": (1, -1), "pad": rgb("4e4838"), "patches": {-1: ("unit", 0.034)}}
    d.torso(bs, m, s)
    since = len(m.parts)
    d.legs(bs, m, s)
    # the trousers are camouflage; the boots under them are not
    d.remat(m, since, {"Tex_Cloth": "Tex_Camo"})
    d.arms(bs, m, s)
    d.head(bs, m, s)
    d.collar(bs, m, s, hood=False)
    for z, y, hw in ((0.9655, -0.0560, 0.036), (0.9295, -0.0545, 0.030)):   # hems round the eye opening
        m.sweep("Body", "Tex_Cloth", [V(-hw, y + 0.0165, z - 0.001), V(-hw * 0.5, y + 0.003, z), V(0, y, z + 0.001),
                                      V(hw * 0.5, y + 0.003, z), V(hw, y + 0.0165, z - 0.001)], 0.0052, 0.0048,
                "Head", d.tint(hide, 1.3), side=V(0, 0, 1))
    cross_strap(bs, m, s, rgb("33271c"), from_left=False, width=0.021)
    d.belt_kit(bs, m, s, rgb("52432c"), [(-45, 0.044), (-140, 0.034), (150, 0.042)])
    sheath(bs, m, rgb("3a2c1e"))
    leather_vest(bs, m, s, rgb("5c4730"))
    d.remat(m, 0, {"Tex_Webbing": "Tex_Leather"})                   # one material fewer on a camo body


# --------------------------------------------------------------------------- survivalist
def long_coat(bs, m, coat):
    """The skirt of the coat to the knees: split at the front, each half following its own leg."""
    d = bs.detail
    rows, weights = [], []
    spec = [(0.572, 0.097, 0.067, 0.069, 1.0), (0.520, 0.112, 0.074, 0.076, 0.70), (0.466, 0.124, 0.079, 0.083, 0.40),
            (0.402, 0.131, 0.081, 0.088, 0.20), (0.336, 0.139, 0.082, 0.094, 0.06), (0.268, 0.150, 0.085, 0.102, 0.0)]
    n = 17
    for k, (z, rx, f, b, hips) in enumerate(spec):
        row, w = [], []
        for i in range(n):
            a = math.radians(-90 + 17 + i * (360 - 34) / (n - 1))
            sn, cs = math.sin(a), math.cos(a)
            fold = 1.0 + (0.045 if i % 2 else -0.025) * min(1.0, k / 2.0)
            row.append(V(cs * (rx + 0.006) * fold, sn * ((f if sn < 0 else b) + 0.006) * fold,
                         z + m.rng.uniform(-0.005, 0.005)))
            left = max(0.0, min(1.0, 0.5 + cs * 1.4))
            w.append({"Hips": hips, "UpperLeg.L": (1 - hips) * left, "UpperLeg.R": (1 - hips) * (1 - left)})
        rows.append(row)
        weights.extend(w)
    paint = bs.camo(m, [coat, bs.darker(coat, 0.91), bs.darker(coat, 1.07)], 20.0)
    m.shell("Body", "Tex_Cloth", rows, None, "Hips", d.tint(paint), thick=0.0065)
    g, mat, verts, faces, _w, col = m.parts[-1]          # shell takes weights by row; the split needs them by vertex
    m.parts[-1] = (g, mat, verts, faces, weights + weights, col)
    for edge in (0, n - 1):                                         # facings down the split
        pts = [rows[r][edge] + V(0, -0.003, 0) for r in range(len(rows))]
        m.sweep("Body", "Tex_Cloth", pts, 0.014, 0.0060, [weights[r * n + edge] for r in range(len(rows))],
                d.tint(coat, 0.80))
    m.sweep("Body", "Tex_Cloth", rows[-1], 0.0100, 0.0095, weights[(len(rows) - 1) * n:], d.tint(coat, 0.76),
            side=V(0, 0, 1))
    for sd in (1, -1):                                              # big flapped pockets on the skirt
        i = 3 if sd > 0 else n - 4
        at = rows[2][i]
        p = d.Pack(m, d.frame(at, V(at.x * 1.2, at.y, 0)), "UpperLeg.L" if sd > 0 else "UpperLeg.R", "Body",
                   tile=0.150 / m.h)
        d.pouch(p, 0.048, 0.050, 0.012, tuple(c * 0.92 for c in coat), tab=False)


def jerrycan(bs, p, at, col):
    d = p.detail
    p.box("Gear", at, (0.058, 0.082, 0.150), col, chamfer=0.012)
    side = at + V(-0.031, 0, -0.006)
    for tilt in (33, -33):
        p.box("Gear", side, (0.006, 0.011, 0.128), bs.darker(col, 1.2), rot=(tilt, 0, 0), chamfer=0.002)
    p.box("Gear", at + V(0, -0.016, 0.082), (0.026, 0.030, 0.018), bs.darker(col, 0.8), chamfer=0.004)
    p.prism("Gear", at + V(0, 0.024, 0.074), at + V(0, 0.030, 0.098), 0.013, 0.011, rgb("2a2a20"), sides=7)
    p.strap([at + V(0.034, -0.044, -0.020), at + V(-0.036, -0.044, -0.020), at + V(-0.037, 0.044, -0.020),
             at + V(0.030, 0.046, -0.020)], 0.020, 0.0045, d.tint(rgb("3a3326")), side=V(0, 0, 1))


def crowbar(p, x, col):
    p.tube([V(x, 0.052, -0.080), V(x, 0.064, -0.040), V(x, 0.070, 0.180), V(x, 0.072, 0.440), V(x, 0.062, 0.482),
            V(x, 0.036, 0.494), V(x, 0.014, 0.478)], 0.0085, col, sides=6, steps=2)
    p.box("Gear", V(x, 0.010, 0.472), (0.020, 0.012, 0.008), col, rot=(35, 0, 0), chamfer=0.0015)
    for z in (0.070, 0.300):
        p.strap([V(x - 0.016, 0.062, z), V(x + 0.006, 0.083, z), V(x + 0.013, 0.070, z), V(x + 0.006, 0.056, z),
                 V(x - 0.016, 0.052, z)], 0.017, 0.0045, p.detail.tint(rgb("342c20")), side=V(0, 0, 1))


def survivalist(bs, m):
    d = bs.detail
    coat = rgb("765a38")
    s = {"skin": bs.SKIN, "jacket": coat, "pants": rgb("493e2c"), "boots": rgb("412f1d"), "belt": rgb("33261a"),
         "gloves": rgb("3d3020"), "mask": rgb("54492f"), "bulk": 0.010, "hooded": True, "cargo": False}
    body(bs, m, s)
    hood(bs, m, rgb("806643"), peak=0.004, deep=0.006)
    long_coat(bs, m, coat)
    cross_strap(bs, m, s, rgb("362719"), from_left=True, width=0.022)
    d.belt_kit(bs, m, s, rgb("5a482b"), [(-40, 0.044), (195, 0.046)])
    d.chest_rig(bs, m, s, rgb("52402a"), rgb("6b5634"), rgb("3a2c1b"), mags=2, mag_width=0.088, spacing=0.100,
                upper=False, radio=False)
    pack, strap = rgb("665332"), rgb("3c3020")
    p = d.assault_pack(bs, m, s, pack, rgb("75603a"), strap, scale=(1.06, 1.04, 1.12), base_f=0.598, molle=False,
                       side_pouches=False, clips=False)
    p.detail = d
    bedroll(p, -0.155, 0.150, 0.050, 0.452, 0.045, rgb("726a47"), strap)
    jerrycan(bs, p, V(-0.168, 0.070, 0.085), rgb("5f5b38"))
    crowbar(p, 0.152, rgb("6b3526"))


# --------------------------------------------------------------------------- scavenger
def hood_down(bs, m, col):
    """A bulky hood lying across the back of the shoulders."""
    loops = []
    for x, y, z, ry, rz in ((-0.072, 0.040, 0.832, 0.008, 0.008), (-0.056, 0.057, 0.824, 0.019, 0.019),
                            (-0.026, 0.067, 0.812, 0.023, 0.032), (0.0, 0.069, 0.806, 0.022, 0.040),
                            (0.028, 0.066, 0.813, 0.024, 0.031), (0.056, 0.057, 0.824, 0.018, 0.019),
                            (0.072, 0.040, 0.832, 0.008, 0.008)):
        loops.append([V(x, y + math.cos(a) * ry * m.rng.uniform(0.86, 1.1), z + math.sin(a) * rz)
                      for a in (2 * math.pi * i / 8 for i in range(8))])
    m.loops("Body", "Tex_Cloth", loops, "Chest", bs.detail.tint(col))


def scavenger(bs, m):
    d = bs.detail
    jacket = rgb("525a3b")
    s = {"skin": bs.SKIN, "jacket": jacket, "shirt": rgb("52534d"), "pants": rgb("594e36"), "boots": rgb("43311f"),
         "belt": rgb("332a1b"), "gloves": rgb("353126"), "mask": rgb("323236"), "scarf": rgb("3a3a37"),
         "bulk": 0.007, "kneepads": (1,), "pad": rgb("423f2e"), "patches": {-1: ("unit", 0.036)}}
    body(bs, m, s)
    d.collar(bs, m, s, hood=False)
    hood_down(bs, m, bs.darker(jacket, 0.94))
    beanie(bs, m, rgb("6b6c70"))
    d.belt_kit(bs, m, s, rgb("554729"), [(-135, 0.040), (18, 0.046)])
    # a flask and a lamp-oil bottle hooked to the right side of the belt
    bottle(bs, m, "Body", V(-0.128, -0.036, 0.418), 0.116, "Hips", rgb("33443a"), rgb("9a9078"))
    p = d.Pack(m, d.frame(V(-0.116, 0.018, 0.466), V(-1, 0.1, 0)), "Hips", "Body", tile=0.150 / m.h)
    d.pouch(p, 0.058, 0.076, 0.030, rgb("333336"), tab=False)
    m.sweep("Body", "Tex_Leather", [V(-0.114, -0.034, 0.536), V(-0.128, -0.036, 0.548), V(-0.128, -0.036, 0.528)],
            0.0085, 0.0050, "Hips", d.tint(rgb("2c2418")))
    d.chest_rig(bs, m, s, rgb("4a3d25"), rgb("6e5a35"), rgb("352c1a"), mags=3, mag_width=0.073, spacing=0.081,
                upper=False, radio=False)
    pack, strap = rgb("575638"), rgb("38331f")
    p = d.assault_pack(bs, m, s, pack, rgb("686343"), strap, scale=(1.12, 1.14, 1.17), base_f=0.580)
    p.detail = d
    # a coil of rope and a spare pouch hanging low off the left of the pack
    for k, r in enumerate((0.052, 0.045)):
        ring = [V(0.178 + k * 0.007, 0.062 + math.cos(a) * r, 0.238 - 0.004 * k + math.sin(a) * r)
                for a in (2 * math.pi * i / 8 for i in range(9))]
        p.tube(ring, 0.0070, rgb("8a7a52"), sides=4, steps=1)
    q = d.Pack(m, lambda v, t=d.frame(V(0.100, 0.124, 0.040), V(0.25, 1, 0)): p.place(t(v)), "Chest", "Backpack")
    d.pouch(q, 0.070, 0.086, 0.040, rgb("665334"))


# --------------------------------------------------------------------------- the drunk
def drunk(bs, m):
    d = bs.detail
    jacket = rgb("654c34")
    s = {"skin": rgb("9a6650"), "jacket": jacket, "shirt": rgb("833128"), "pants": rgb("404348"),
         "boots": rgb("46321f"), "belt": rgb("33251a"), "beard": rgb("3f3126"), "bulk": 0.002, "cargo": False,
         "knee_patch": False, "patches": {1: ("tab", 0.030)}, "elbow_patch": {1: rgb("857250")}}
    body(bs, m, s)
    d.collar(bs, m, s, hood=False)
    beanie(bs, m, rgb("7d7261"))
    bulk = s["bulk"]
    for z in (0.610, 0.645, 0.680, 0.715, 0.750):                    # shirt buttons
        m.prism("Body", "Gear", V(0.004, bs.front_y(z, bulk, 0.004), z), V(0.004, bs.front_y(z, bulk, 0.0068), z),
                0.0036, 0.0031, bs.torso_weights(z), rgb("3a1c16"), sides=6)
    for sd in (1, -1):
        # shirt collar points, a hanging cord and the jacket's slanted hip pockets
        m.box("Body", "Tex_Cloth", V(sd * 0.026, bs.front_y(0.800, bulk, 0.011), 0.801), (0.030, 0.007, 0.017),
              "Chest", d.tint(s["shirt"], 1.1), rot=(-14, sd * 30, sd * 14), chamfer=0.0015)
        m.sweep("Body", "Tex_Leather", [V(sd * 0.030, -0.043, 0.836), V(sd * 0.012, bs.front_y(0.775, bulk, 0.009), 0.775),
                                        V(0, bs.front_y(0.732, bulk, 0.009), 0.732)], 0.0042, 0.0032, "Chest",
                d.tint(rgb("2a2218")))
        p = d.Pack(m, d.frame(V(sd * 0.062, bs.front_y(0.618, bulk, 0.0) + 0.012, 0.618), V(sd * 0.42, -1, 0)),
                   "Spine", "Body", tile=0.150 / m.h)
        d.pouch(p, 0.044, 0.048, 0.011, tuple(c * 0.86 for c in jacket), tab=False, snap=False)
    m.box("Body", "Gear", V(0, bs.front_y(0.725, bulk, 0.012), 0.722), (0.014, 0.005, 0.021), "Chest", rgb("8a8062"),
          chamfer=0.0018)
    # patches stitched on the knee and the thigh
    for sd, z, tone in ((1, 0.318, "57503f"), (-1, 0.190, "50473a")):
        t = (bs.HIP.z - z) / (bs.HIP.z - bs.KNEE.z) if z > bs.KNEE.z else None
        y = -(d.leg_radius(bs, t if t is not None else 1.0)[1]) + 0.002
        m.box("Body", "Tex_Cloth", V(sd * 0.065, y - 0.004, z), (0.040, 0.008, 0.040),
              ("UpperLeg" if z > bs.KNEE.z else "LowerLeg") + bs.sfx(sd), d.tint(rgb(tone)), rot=(0, sd * 8, 0),
              chamfer=0.0015)
    d.belt_kit(bs, m, s, rgb("57432c"), [(165, 0.044)])
    # a bottle stuffed through the belt, sticking out where his hand can find it
    bottle(bs, m, "Body", V(0.088, -0.074, 0.482), 0.130, "Hips", rgb("55421a"), rgb("bcae8c"), lean=0.10)


LOOKS = {"outlaw": outlaw, "trader": trader, "hunter": hunter, "bandit": bandit, "survivalist": survivalist,
         "scavenger": scavenger, "drunk": drunk}
