"""
The Collector's two signature pieces, built with the scav kit: the skull mask with its rear harness, and
the Collector's Pack. Both are unique to him, so they carry more triangles than ordinary scav gear and
painted textures (tools/scavs/collector_textures.py) for the camouflage, webbing, metal and skull logo.

Used by build_collector.py (worn) and tools/props/blender/collectors_pack.py (the loose pack). Every
function takes the loaded build_scavs module as `bs`, so both builders share one Model class.

The mask is authored in fractions of the height, like the rest of the body. The pack is authored in
metres in its own space (x as the wearer's, y out from the back panel, z up from the bag's base) and
placed by a function the caller passes in.
"""
import bisect
import importlib.util
import math
import os

from mathutils import Vector, geometry

_spec = importlib.util.spec_from_file_location("scav_kit", os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                                       "scav_kit.py"))
kit = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(kit)
add, Pack = kit.add, kit.Pack

V = lambda *a: Vector(a)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def table(rows, z):
    """Linear interpolation in [(z, value)] sorted by z."""
    if z <= rows[0][0]:
        return rows[0][1]
    if z >= rows[-1][0]:
        return rows[-1][1]
    i = bisect.bisect_right([r[0] for r in rows], z)
    (a, va), (b, vb) = rows[i - 1], rows[i]
    return va + (vb - va) * (z - a) / (b - a)


# ============================================================================ the mask
# Measured off the front and side photos: half width, centre-line front, and rear edge by height.
MASK_Z0, MASK_Z1 = 0.8610, 1.0112
HALF = [(0.8610, 0.0045), (0.8632, 0.0140), (0.8680, 0.0212), (0.8775, 0.0292), (0.8880, 0.0362),
        (0.9000, 0.0434), (0.9120, 0.0472), (0.9300, 0.0497), (0.9540, 0.0502), (0.9720, 0.0482),
        (0.9860, 0.0428), (0.9980, 0.0334), (1.0062, 0.0222), (1.0100, 0.0125), (1.0112, 0.0050)]
FRONT = [(0.8610, -0.0520), (0.8660, -0.0565), (0.8750, -0.0610), (0.8900, -0.0652), (0.9050, -0.0672),
         (0.9200, -0.0672), (0.9360, -0.0650), (0.9520, -0.0642), (0.9580, -0.0662), (0.9700, -0.0638),
         (0.9850, -0.0570), (0.9980, -0.0455), (1.0060, -0.0300), (1.0112, -0.0110)]
REAR = [(0.8610, -0.0450), (0.8700, -0.0290), (0.8850, -0.0080), (0.9000, 0.0070), (0.9300, 0.0085),
        (0.9600, 0.0100), (0.9850, 0.0150), (1.0000, 0.0120), (1.0070, 0.0020), (1.0112, -0.0060)]
BOXY = 2.65
THICK = 0.0026
PLANE = 0.052                      # radians -> plane units, so the triangulation is even over the curve
UMAX = math.pi / 2 + 0.55


def px(x, y):
    """A point of the front photo (measured on a 3x crop, centre line at 490) -> (x, z)."""
    return ((x - 490) * 1.0e-4, 1.010 - y * 1.0e-4)


# One eye hole (+x), the brow ridge over it, and the cheek ridge under it.
EYE = [px(*p) for p in ((549, 718), (580, 699), (650, 686), (736, 673), (806, 668), (845, 692), (856, 748),
                        (834, 808), (790, 848), (719, 864), (655, 848), (606, 810), (571, 766))]
BROW = [px(*p) for p in ((505, 672), (585, 652), (700, 628), (795, 600), (872, 612), (925, 668))]
CHEEK = [px(*p) for p in ((565, 905), (680, 915), (800, 890), (885, 830))]
CREASE = [px(*p) for p in ((545, 560), (500, 470), (492, 340))]
TEMPLE = [px(*p) for p in ((795, 600), (860, 480), (880, 330))]
# Teeth as (z px, left px, right px) down the slat, for +x of centre; the middle one is the nose and spike.
NOSE_TOOTH = [(893, 478, 502), (915, 466, 516), (950, 453, 535), (1000, 440, 550), (1028, 428, 563),
              (1056, 449, 541), (1120, 456, 534), (1220, 464, 526), (1340, 470, 516), (1430, 473, 508),
              (1476, 478, 500)]
SIDE_TEETH = [
    [(1014, 648, 658), (1040, 646, 690), (1068, 645, 710), (1150, 639, 692), (1260, 625, 663), (1370, 608, 635),
     (1448, 600, 612)],
    [(1012, 760, 772), (1035, 752, 788), (1060, 748, 794), (1150, 742, 778), (1250, 727, 756), (1340, 712, 732),
     (1378, 705, 716)],
    [(998, 838, 848), (1022, 828, 860), (1048, 824, 864), (1120, 820, 852), (1200, 806, 832), (1265, 792, 812),
     (1298, 784, 796)]]


def mirror_pts(pts):
    return [(-x, z) for x, z in pts]


def seg_dist(p, a, b):
    ax, az = a
    dx, dz = b[0] - ax, b[1] - az
    L = dx * dx + dz * dz
    t = 0.0 if L == 0 else max(0.0, min(1.0, ((p[0] - ax) * dx + (p[1] - az) * dz) / L))
    return math.hypot(p[0] - ax - dx * t, p[1] - az - dz * t)


def line_dist(p, line, closed=False):
    pairs = list(zip(line, line[1:] + line[:1] if closed else line[1:]))
    return min(seg_dist(p, a, b) for a, b in pairs)


def inside(p, poly):
    hit = False
    for (x0, y0), (x1, y1) in zip(poly, poly[1:] + poly[:1]):
        if (y0 > p[1]) != (y1 > p[1]) and p[0] < x0 + (p[1] - y0) / (y1 - y0) * (x1 - x0):
            hit = not hit
    return hit


def relief(x, z):
    """How far the sculpted shell stands proud of the plain dome at (x, z)."""
    p = (abs(x), z)
    bump = lambda d, w: math.exp(-(d / w) ** 2)
    o = 0.0064 * bump(line_dist(p, BROW), 0.0042)
    o += 0.0026 * bump(line_dist(p, CHEEK), 0.0040)
    o -= 0.0014 * bump(line_dist(p, CREASE), 0.0022)
    o += 0.0012 * bump(line_dist(p, TEMPLE), 0.0030)
    o += 0.0022 * bump(math.hypot(p[0] * 1.6, z - px(490, 790)[1]), 0.0085)          # nose bridge
    o -= 0.0040 * bump(math.hypot(p[0] - 0.034, (z - px(0, 950)[1]) * 1.4), 0.0095)  # hollow under the cheekbone
    o -= 0.0022 * bump(line_dist(p, EYE, True), 0.0030)                              # sunk eye rims
    return o


def shell_point(u, z, depth=0.0):
    """The mask surface: u is the angle round from the centre line (sign = side), past a quarter turn it
    runs back to the rear edge. depth sinks the point towards the middle of the head."""
    a, front, rear = table(HALF, z), table(FRONT, z), table(REAR, z)
    mid = min(0.0, rear - 0.004)
    s = 1.0 if u >= 0 else -1.0
    t = abs(u)
    if t <= math.pi / 2:
        x = a * max(0.0, math.sin(t)) ** (2 / BOXY)
        y = mid - (mid - front) * max(0.0, math.cos(t)) ** (2 / BOXY)
    else:
        k = (t - math.pi / 2) / (UMAX - math.pi / 2)
        x = a * (1.0 - 0.075 * k * k)
        y = mid + (rear - mid) * k
    fade = max(0.0, min(1.0, (math.pi / 2 - t) / 0.35))
    y -= relief(x, z) * fade
    if depth:
        c = V(0.0, 0.004, min(0.975, max(0.885, z)))
        q = V(s * x, y, z)
        q += (c - q).normalized() * depth
        return q
    return V(s * x, y, z)


def u_of(x, z):
    """The surface angle under a front-view x."""
    a = table(HALF, z)
    t = math.asin(min(1.0, abs(x) / a) ** (BOXY / 2))
    return math.copysign(t, x)


def surf_y(x, z):
    return shell_point(u_of(x, z), z).y


def shell(m):
    """The sculpted face plate: a triangulation over (angle, height) with the eye holes cut through, given
    an inner skin and a rim."""
    pts, edges = [], []

    def loop(seq, closed=True):
        base = len(pts)
        for u, z in seq:
            pts.append(Vector((u * PLANE, z)))
        n = len(seq)
        edges.extend((base + i, base + (i + 1) % n) for i in range(n if closed else n - 1))

    def dense(seq, step, closed=True):
        out = []
        pairs = list(zip(seq, seq[1:] + seq[:1] if closed else seq[1:]))
        for a, b in pairs:
            L = math.hypot((b[0] - a[0]) * PLANE, b[1] - a[1])
            n = max(1, int(math.ceil(L / step)))
            out += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]
        if not closed:
            out.append(seq[-1])
        return out

    zs = [r[0] for r in HALF]
    outline = [(UMAX, z) for z in zs] + [(-UMAX, z) for z in zs[::-1]]
    outline = dense(outline, 0.0075)
    loop(outline)
    holes = []
    for side in (EYE, mirror_pts(EYE)):
        hole = dense([(u_of(x, z), z) for x, z in side], 0.0045)
        holes.append(hole)
        loop(hole)
    for line in (BROW, CHEEK, CREASE, TEMPLE):
        for side in (line, mirror_pts(line)):
            for u, z in dense([(u_of(x, z), z) for x, z in side], 0.0040, closed=False):
                p = Vector((u * PLANE, z))
                if all((p - q).length > 0.0018 for q in pts):
                    pts.append(p)
    keep_clear = [list(p) for p in ([(u * PLANE, z) for u, z in outline],
                                    *[[(u * PLANE, z) for u, z in h] for h in holes])]
    step = 0.0062
    row, z = 0, MASK_Z0 + 0.003
    while z < MASK_Z1 - 0.001:
        u = -UMAX + (0.5 if row % 2 else 0.0) * step / PLANE
        while u < UMAX:
            p = (u * PLANE, z)
            if all(line_dist(p, loop_, True) > 0.0028 for loop_ in keep_clear) \
                    and not any(inside((u, z), h) for h in holes):
                pts.append(Vector(p))
            u += step / PLANE
        z += step * 0.9
        row += 1

    out_v, _, out_f, _, _, _ = geometry.delaunay_2d_cdt(pts, edges, [], 0, 1e-7)
    flat = [(p.x / PLANE, p.y) for p in out_v]
    tris = []
    for f in out_f:
        c = (sum(flat[i][0] for i in f) / 3, sum(flat[i][1] for i in f) / 3)
        if inside(c, outline) and not any(inside(c, h) for h in holes):
            tris.append(tuple(f))
    used = sorted({i for f in tris for i in f})
    remap = {old: new for new, old in enumerate(used)}
    flat = [flat[i] for i in used]
    tris = [tuple(remap[i] for i in f) for f in tris]
    n = len(flat)

    verts = [shell_point(u, z) for u, z in flat] + [shell_point(u, z, THICK) for u, z in flat]
    uv = [(0.5 + u / (2 * UMAX), (z - MASK_Z0) / (MASK_Z1 - MASK_Z0)) for u, z in flat]
    teeth = [tooth_outline(t) for t in tooth_tables()]

    def paint(u, z):
        """Baked shading: darkest in the eye rims and round the slats, light catching the brow."""
        p = (shell_point(u, z).x, z)
        k = 0.93
        if abs(u) < math.pi / 2:
            ax = (abs(p[0]), z)
            bridge = min(1.0, max(0.25, (ax[0] - 0.001) / 0.007))
            k *= 1.0 - 0.58 * bridge * math.exp(-(line_dist(ax, EYE, True) / 0.0026) ** 2)
            k *= 1.0 + 0.16 * math.exp(-(line_dist(ax, BROW) / 0.0022) ** 2)
            k *= 1.0 - 0.36 * math.exp(-(line_dist((ax[0], z + 0.0045), BROW) / 0.0030) ** 2)
            k *= 1.0 - 0.24 * math.exp(-(line_dist(ax, CHEEK) / 0.0030) ** 2) * (1.0 if z < table(
                [(c[0], c[1]) for c in CHEEK], ax[0]) else 0.0)
            d = min(line_dist(p, o, True) for o in teeth)
            k *= 1.0 - 0.42 * math.exp(-(d / 0.0017) ** 2)
        k *= 0.84 + 0.16 * min(1.0, (z - MASK_Z0) / 0.05)
        return min(1.0, k)
    vcol = [paint(u, z) for u, z in flat] + [0.14] * n

    faces = list(tris) + [tuple(n + i for i in f[::-1]) for f in tris]
    count = {}
    for f in tris:
        for a, b in ((f[0], f[1]), (f[1], f[2]), (f[2], f[0])):
            count[frozenset((a, b))] = count.get(frozenset((a, b)), 0) + 1
    for f in tris:
        for a, b in ((f[0], f[1]), (f[1], f[2]), (f[2], f[0])):
            if count[frozenset((a, b))] == 1:
                faces.append((b, a, a + n, b + n))
    add(m, "Headgear", "Tex_Mask", verts, faces, "Head", (1.0, 1.0, 1.0), uv=uv + uv, vcol=vcol, smooth=True)


def tooth_tables():
    out = [NOSE_TOOTH]
    for t in SIDE_TEETH:
        out.append(t)
        out.append([(y, 980 - r, 980 - l) for y, l, r in t])
    return out


def tooth_outline(t):
    return [px(l, y) for y, l, r in t] + [px(r, y) for y, l, r in t[::-1]]


def slats(m):
    """Raised metal teeth following the curve of the shell, each with a ridge down its middle."""
    for t in tooth_tables():
        rows = []
        for (y0, l0, r0), (y1, l1, r1) in zip(t, t[1:]):
            n = max(1, int((y1 - y0) / 45))
            rows += [(y0 + (y1 - y0) * i / n, l0 + (l1 - l0) * i / n, r0 + (r1 - r0) * i / n) for i in range(n)]
        rows.append(t[-1])
        loops, uv = [], []
        top, bottom = rows[0][0], rows[-1][0]
        for y, l, r in rows:
            xl, z = px(l, y)
            xr = px(r, y)[0]
            cx = (xl + xr) / 2
            wl, wr = (xl - cx) * 0.9 + cx, (xr - cx) * 0.9 + cx
            high = 0.0036 if t is NOSE_TOOTH else 0.0029
            loop = [V(wl, surf_y(wl, z) + 0.0010, z), V(wl, surf_y(wl, z) - 0.0012, z),
                    V(cx, surf_y(cx, z) - high, z), V(wr, surf_y(wr, z) - 0.0012, z),
                    V(wr, surf_y(wr, z) + 0.0010, z)]
            loops.append(loop)
            v = 1.0 - (y - top) / (bottom - top)
            uv += [(0.05, v), (0.15, v), (0.5, v), (0.85, v), (0.95, v)]
        k = len(loops[0])
        verts = [p for lp in loops for p in lp]
        faces = [(r * k + i, r * k + (i + 1) % k, (r + 1) * k + (i + 1) % k, (r + 1) * k + i)
                 for r in range(len(loops) - 1) for i in range(k)]
        faces += [tuple(range(k))[::-1], tuple((len(loops) - 1) * k + i for i in range(k))]
        add(m, "Headgear", "Tex_Teeth", verts, faces, "Head", (1.0, 1.0, 1.0), uv=uv)


def lenses(m):
    """Dark goggle glass set back behind each eye hole, with a dull reflection across it."""
    for sd in (1, -1):
        pts = [(sd * x, z) for x, z in EYE]
        cx = sum(p[0] for p in pts) / len(pts)
        cz = sum(p[1] for p in pts) / len(pts)

        def at(x, z, depth):
            return V(x, surf_y(x, z) + depth, z)
        verts, faces = [], []
        n = len(pts)
        for scale, depth in ((1.22, 0.0048), (0.62, 0.0052), (1.22, 0.0062), (0.62, 0.0066)):
            verts += [at(cx + (x - cx) * scale, cz + (z - cz) * scale, depth) for x, z in pts]
        for base in (0, 2 * n):
            faces += [(base + i, base + (i + 1) % n, base + n + (i + 1) % n, base + n + i) for i in range(n)]
            faces.append(tuple(base + n + i for i in range(n)))
        faces += [(i, 2 * n + i, 2 * n + (i + 1) % n, (i + 1) % n) for i in range(n)]

        def glass(c, nrm, cx=cx, cz=cz, sd=sd):
            glint = abs((c.x - cx) * sd + (c.z - cz) * 1.3 + 0.002) < 0.0017
            return rgb("22282a") if glint else rgb("0b0d0e")
        add(m, "Headgear", "Gear", verts, faces, "Head", glass)


def screw(m, group, at, normal, r, bone="Head"):
    n = normal.normalized()
    m.prism(group, "Gear", at - n * 0.0010, at + n * 0.0016, r, r * 0.88, bone, rgb("b9b8ae"), sides=8)
    side = n.orthogonal().normalized()
    m.box(group, "Gear", at + n * 0.0018, (r * 1.5, r * 0.28, r * 0.28), bone, rgb("55544d"),
          rot=side.to_track_quat("X", "Z").to_matrix())


def buckle(m, group, c, along, out, length, width, bone="Head"):
    """A side-release buckle: body, centre latch and the two sprung prongs."""
    along = along.normalized()
    out = (out - along * out.dot(along)).normalized()
    across = out.cross(along).normalized()
    from mathutils import Matrix
    rot = Matrix((across, along, out)).transposed()
    black = rgb("17171a")
    m.box(group, "Gear", c - along * length * 0.22, (width, length * 0.52, width * 0.34), bone, black, rot=rot,
          chamfer=width * 0.09)
    m.box(group, "Gear", c + along * length * 0.27, (width * 0.86, length * 0.40, width * 0.28), bone, rgb("232327"),
          rot=rot, chamfer=width * 0.07)
    for s in (1, -1):
        m.box(group, "Gear", c + across * (s * width * 0.45) + along * length * 0.05,
              (width * 0.16, length * 0.34, width * 0.22), bone, rgb("0e0e10"), rot=rot)
    m.box(group, "Gear", c - along * length * 0.06 + out * width * 0.18, (width * 0.34, length * 0.30, width * 0.08),
          bone, rgb("303036"), rot=rot)


def harness(m):
    """Black webbing round the back of the head to a screwed-on plate."""
    black = rgb("141416")
    cz = 0.936
    # plate: an octagon bent round the skull
    ring = [(-0.014, 0.029), (0.014, 0.029), (0.027, 0.015), (0.029, -0.015), (0.018, -0.028), (-0.018, -0.028),
            (-0.029, -0.015), (-0.027, 0.015)]
    py = lambda x, z: 0.0575 - (x / 0.030) ** 2 * 0.0080 - ((z - cz) / 0.030) ** 2 * 0.0035
    verts = [V(x, py(x, cz + z), cz + z) for x, z in ring] + [V(0, py(0, cz) + 0.0008, cz)]
    verts += [v - V(0, 0.0040, 0) for v in verts]
    faces = [(i, (i + 1) % 8, 8) for i in range(8)]
    faces += [(9 + (i + 1) % 8, 9 + i, 17) for i in range(8)]
    faces += [((i + 1) % 8, i, 9 + i, 9 + (i + 1) % 8) for i in range(8)]
    add(m, "Headgear", "Gear", verts, faces, "Head", rgb("1d1d20"))
    for x, z in ((0.0, 0.021), (0.018, 0.009), (-0.018, 0.009), (0.017, -0.017), (-0.017, -0.017)):
        screw(m, "Headgear", V(x, py(x, cz + z) + 0.0006, cz + z), V(x * 8, 1, 0), 0.0033)

    def run(pts, width, at, out, side):
        m.sweep("Headgear", "Gear", pts, width, 0.0028, "Head", black, side=side)
        i, t = at
        p = pts[i].lerp(pts[i + 1], t)
        buckle(m, "Headgear", p + out.normalized() * 0.0030, pts[i + 1] - pts[i], out, 0.022, width * 1.35)

    crown = [V(0, -0.0105, 1.0100), V(0, 0.0100, 1.0052), V(0, 0.0280, 0.9955), V(0, 0.0430, 0.9820),
             V(0, 0.0525, 0.9705), V(0, 0.0562, 0.9615)]
    run(crown, 0.0110, (2, 0.60), V(0, 0.75, 0.65), V(1, 0, 0))
    for sd in (1, -1):
        up = shell_point(sd * (UMAX - 0.06), 0.9575, 0.0012)
        run([up, V(sd * 0.0505, 0.0280, 0.9560), V(sd * 0.0420, 0.0475, 0.9520), V(sd * 0.0240, 0.0575, 0.9470)],
            0.0105, (1, 0.30), V(sd, 0.9, 0), V(0, 0, 1))
        low = shell_point(sd * (UMAX - 0.10), 0.8920, 0.0012)
        run([low, V(sd * 0.0465, 0.0250, 0.9020), V(sd * 0.0390, 0.0440, 0.9110), V(sd * 0.0210, 0.0555, 0.9200)],
            0.0105, (1, 0.25), V(sd, 0.9, -0.2), V(sd * -0.4, 0, 1))
        for z in (0.9575, 0.8950):                                         # screws that hold the webbing on
            u = sd * (UMAX - 0.20)
            at = shell_point(u, z)
            normal = (at - shell_point(u, z, 0.004)).normalized()
            screw(m, "Headgear", at + normal * 0.0002, normal, 0.0030)


def skull_mask(m):
    shell(m)
    slats(m)
    lenses(m)
    harness(m)


# ============================================================================ the pack
PACK_H = 0.520                     # the bag itself, metres; frame, roll and handle stand outside it
# z, half width, depth of the bag
BAG = [(0.000, 0.120, 0.110), (0.014, 0.146, 0.148), (0.050, 0.160, 0.168), (0.140, 0.166, 0.176),
       (0.260, 0.160, 0.170), (0.380, 0.158, 0.172), (0.460, 0.148, 0.160), (0.502, 0.128, 0.132),
       (0.520, 0.100, 0.095)]
WHITE = (1.0, 1.0, 1.0)
TUBE = [rgb("26282a"), rgb("2d2f30"), rgb("222324"), rgb("37322a")]
BLACK = rgb("1a1a18")
TAN = (1.0, 0.99, 0.96)
DUSK = (0.80, 0.80, 0.77)


def bag_half(z):
    return table([(r[0], r[1]) for r in BAG], z)


def bag_depth(z):
    return table([(r[0], r[2]) for r in BAG], z)


def bag_front(x, z):
    """Outward y of the bag's front face."""
    a, d = bag_half(z), bag_depth(z)
    k = min(0.999, abs(x) / a)
    return d / 2 + d / 2 * (1.0 - k ** 4) ** 0.25


def bag(p):
    loops = []
    for z, a, d in BAG:
        lp = []
        for i in range(20):
            t = 6.2831853 * i / 20
            cs, sn = math.cos(t), math.sin(t)
            sq = lambda v: math.copysign(abs(v) ** 0.5, v) if abs(v) > 1e-6 else 0.0
            crumple = 0.0035 * math.sin(i * 2.7 + z * 61) if 0.01 < z < 0.50 else 0.0
            lp.append(V(sq(cs) * (a + crumple), d / 2 + sq(sn) * (d / 2 + (crumple if sn > 0 else 0)), z))
        loops.append(lp)
    p.loft("Tex_Canvas", loops, lambda c, n: (0.88, 0.88, 0.88))


# The lid, top-back to bottom hem: (y, z, half width)
LID = [(0.016, 0.505, 0.104), (0.045, 0.538, 0.122), (0.096, 0.551, 0.130), (0.146, 0.541, 0.134),
       (0.183, 0.514, 0.139), (0.199, 0.474, 0.143), (0.201, 0.424, 0.144), (0.199, 0.376, 0.142),
       (0.197, 0.332, 0.137), (0.196, 0.306, 0.125), (0.195, 0.291, 0.103)]
LID_T = 0.009
LID_COLS = 12


def lid_point(i, row):
    """Column i of LID_COLS across lid row `row`, outer face."""
    y, z, hw = LID[row]
    s = -1.0 + 2.0 * i / LID_COLS
    wrap = abs(s) ** 5
    return V(s * hw, y - wrap * 0.030, z - wrap * (0.016 if row < 5 else 0.0) + (abs(s) ** 4 * 0.012 if row >= 9 else 0.0))


def lid(p):
    rows, n = len(LID), LID_COLS + 1
    outer = [lid_point(i, r) for r in range(rows) for i in range(n)]
    lengths = [0.0]
    for a, b in zip(LID, LID[1:]):
        lengths.append(lengths[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    total = lengths[-1]
    inner = []
    for r in range(rows):
        y, z, _ = LID[r]
        pull = V(0, 0.085 - y, 0.43 - z).normalized() * LID_T
        inner += [outer[r * n + i] + pull for i in range(n)]
    verts = outer + inner
    off = len(outer)
    # the texture is read from behind the wearer: its right hand side is the wearer's right (-x)
    uv = [(0.5 - (-1.0 + 2.0 * i / LID_COLS) * LID[r][2] / 0.288, 1.0 - lengths[r] / total)
          for r in range(rows) for i in range(n)]
    faces, mats = [], []
    for r in range(rows - 1):
        for i in range(LID_COLS):
            q = (r * n + i, r * n + i + 1, (r + 1) * n + i + 1, (r + 1) * n + i)
            faces.append(q)
            mats.append("Tex_Flap")
            faces.append(tuple(off + v for v in q[::-1]))
            mats.append("Tex_Canvas")
    rim = [i for i in range(n)] + [r * n + n - 1 for r in range(1, rows)] + \
          [(rows - 1) * n + i for i in range(n - 2, -1, -1)] + [r * n for r in range(rows - 2, 0, -1)]
    for a, b in zip(rim, rim[1:] + rim[:1]):
        faces.append((b, a, a + off, b + off))
        mats.append("Tex_Canvas")
    p.raw("Tex_Flap", verts, faces, WHITE, uv=uv + [(u * 0.9, v * 0.9) for u, v in uv], smooth=True, face_mats=mats)
    # binding sewn along the hem and down both sides
    hem = [outer[r * n] for r in range(4, rows)] + [outer[(rows - 1) * n + i] for i in range(1, n)] + \
          [outer[r * n + n - 1] for r in range(rows - 2, 3, -1)]
    p.tube([v + V(0, 0.001, 0) for v in hem], 0.0036, rgb("2c3020"), sides=5, steps=1)


def lid_front(x, z):
    """Outward y of the lid at (x, z), for what lies on it."""
    rows = [(LID[r][1], r) for r in range(len(LID) - 1, 3, -1)]
    r = table([(a, float(b)) for a, b in rows], z)
    lo, t = int(r), r - int(r)
    hi = min(len(LID) - 1, lo + 1)
    y = LID[lo][0] + (LID[hi][0] - LID[lo][0]) * t
    hw = LID[lo][2] + (LID[hi][2] - LID[lo][2]) * t
    return y - min(1.0, abs(x) / hw) ** 5 * 0.030


def front_straps(p):
    """The two compression straps: stitched keeper on the lid, buckle below the hem, tail to the base."""
    for sd in (1, -1):
        x = sd * 0.084
        upper = [V(x, lid_front(x, z) + 0.0045, z) for z in (0.368, 0.340, 0.310, 0.292)]
        upper += [V(x, bag_front(x, 0.268) + 0.026, 0.268), V(x, bag_front(x, 0.240) + 0.024, 0.240)]
        p.strap(upper, 0.027, 0.0055, TAN)
        p.box("Tex_Webbing", V(x, lid_front(x, 0.352) + 0.0090, 0.353), (0.036, 0.006, 0.050), (0.80, 0.76, 0.70),
              chamfer=0.0015)
        p.box("Tex_Webbing", V(x, lid_front(x, 0.327) + 0.0105, 0.325), (0.040, 0.008, 0.011), DUSK, chamfer=0.002)
        p.clip(V(x, bag_front(x, 0.222) + 0.030, 0.222), 0.042, 0.062)
        lower = [V(x, bag_front(x, z) + off, z) for z, off in
                 ((0.186, 0.022), (0.150, 0.017), (0.100, 0.015), (0.055, 0.015), (0.018, 0.012))]
        lower.append(V(x, 0.110, -0.004))
        p.strap(lower, 0.023, 0.0050, (0.90, 0.88, 0.84))
        p.box("Tex_Webbing", V(x, bag_front(x, 0.070) + 0.019, 0.070), (0.033, 0.007, 0.030), TAN, chamfer=0.002)
        p.box("Gear", V(x, bag_front(x, 0.092) + 0.020, 0.092), (0.034, 0.008, 0.012), BLACK, chamfer=0.002)
    # the loose end of one strap, flapping off its adjuster
    p.strap([V(0.092, bag_front(0.092, 0.180) + 0.026, 0.180), V(0.106, bag_front(0.106, 0.140) + 0.030, 0.140),
             V(0.122, bag_front(0.122, 0.100) + 0.027, 0.098), V(0.136, bag_front(0.136, 0.066) + 0.030, 0.062)],
            0.018, 0.0040, (0.86, 0.83, 0.78))


def molle(p):
    """Rows of webbing sewn round the front, plus the narrow ones round the sides."""
    for z, h, tint in ((0.268, 0.024, DUSK), (0.222, 0.026, (0.64, 0.64, 0.62)), (0.170, 0.027, TAN),
                       (0.122, 0.027, (0.80, 0.84, 0.74)), (0.064, 0.027, TAN)):
        a = bag_half(z)
        xs = [-a + 0.004, -a * 0.90, -a * 0.72, -a * 0.48, -a * 0.24, 0.0, a * 0.24, a * 0.48, a * 0.72, a * 0.90,
              a - 0.004]
        pts = []
        for i, x in enumerate(xs):
            sag = -0.0025 * math.sin(math.pi * i / (len(xs) - 1))
            pts.append(V(x, bag_front(x, z) + 0.0062, z + sag))
        p.strap(pts, h, 0.0050, tint, side=V(0, 0, 1))
    for sd in (1, -1):
        for z in (0.300, 0.200, 0.120, 0.050):
            a, d = bag_half(z), bag_depth(z)
            p.strap([V(sd * (a * 0.965), d * 0.88, z), V(sd * (a + 0.006), d * 0.66, z),
                     V(sd * (a + 0.007), d * 0.30, z), V(sd * (a * 0.99), d * 0.08, z)],
                    0.020, 0.0045, DUSK, side=V(0, 0, 1))
    # slider keepers and a hanging D-ring on the webbing
    for x, z in ((-0.128, 0.170), (-0.122, 0.122), (0.124, 0.064), (-0.040, 0.268)):
        p.box("Gear", V(x, bag_front(x, z) + 0.011, z), (0.011, 0.007, 0.033), BLACK, chamfer=0.002)
    y = bag_front(0.040, 0.250) + 0.016
    p.tube([V(0.030, y, 0.262), V(0.026, y, 0.246), V(0.040, y, 0.240), V(0.054, y, 0.246), V(0.050, y, 0.262),
            V(0.030, y, 0.262)], 0.0024, rgb("4a4638"), sides=4, steps=1)


def frame(p):
    """The tube frame: side rails into a hoop over the lid, a bumper bent round under the base, and the
    inner hoops beside the lid, all clamped and part-wrapped in webbing."""
    tube = lambda c, n: TUBE[hash((int(c.x * 900), int(c.z * 140))) % len(TUBE)]
    rail = [V(0.178, 0.078, 0.030), V(0.181, 0.080, 0.180), V(0.179, 0.084, 0.330), V(0.172, 0.095, 0.440),
            V(0.155, 0.110, 0.522), V(0.114, 0.116, 0.567), V(0.050, 0.108, 0.578), V(0.0, 0.106, 0.579)]
    hoop = rail + [V(-q.x, q.y, q.z) for q in rail[-2::-1]]
    bumper = [V(0.178, 0.078, 0.034), V(0.181, 0.086, 0.002), V(0.172, 0.124, -0.019), V(0.145, 0.176, -0.023),
              V(0.080, 0.200, -0.024), V(0.0, 0.204, -0.024)]
    bumper = bumper + [V(-q.x, q.y, q.z) for q in bumper[-2::-1]]
    p.tube(hoop, 0.0105, tube)
    p.tube(bumper, 0.0115, tube)
    p.tube([V(0.178, 0.078, 0.030), V(0.160, 0.030, 0.018), V(0.080, 0.012, 0.014), V(0.0, 0.012, 0.014),
            V(-0.080, 0.012, 0.014), V(-0.160, 0.030, 0.018), V(-0.178, 0.078, 0.030)], 0.0085, tube, sides=6, steps=2)
    p.tube([V(0.176, 0.082, 0.400), V(0.100, 0.006, 0.430), V(0.0, -0.002, 0.434), V(-0.100, 0.006, 0.430),
            V(-0.176, 0.082, 0.400)], 0.0080, tube, sides=6, steps=2)
    for sd in (1, -1):
        p.tube([V(sd * 0.136, 0.096, 0.470), V(sd * 0.161, 0.140, 0.458), V(sd * 0.166, 0.158, 0.420),
                V(sd * 0.166, 0.158, 0.320), V(sd * 0.160, 0.152, 0.278), V(sd * 0.146, 0.118, 0.262)],
               0.0095, tube, sides=7, steps=3)
        p.collar(V(sd * 0.161, 0.140, 0.458), (sd * 0.4, 0.5, -0.6), 0.0128, 0.016, rgb("33312c"))
        for z in (0.028, 0.150, 0.318):
            x = sd * (0.178 + (0.003 if z < 0.3 else 0.001))
            p.collar(V(x, 0.0805, z), (0, 0, 1), 0.0143, 0.019, rgb("46433a"))
            p.box("Gear", V(x - sd * 0.018, 0.081, z), (0.026, 0.014, 0.013), BLACK, chamfer=0.003)
        p.collar(V(sd * 0.145, 0.176, -0.023), (sd * -0.6, 0.55, 0), 0.0148, 0.022, rgb("3e3b33"))
        p.collar(V(sd * 0.060, 0.2015, -0.024), (1, 0, 0), 0.0140, 0.016, rgb("2f2d28"))
        # webbing running up the outside of the rail and over the shoulder of the hoop
        path = [V(sd * 0.174, 0.108, 0.250), V(sd * 0.174, 0.102, 0.340), V(sd * 0.167, 0.112, 0.440),
                V(sd * 0.148, 0.126, 0.524), V(sd * 0.106, 0.130, 0.567), V(sd * 0.056, 0.121, 0.583)]
        p.strap(path, 0.022, 0.0050, (0.92, 0.88, 0.80), side=V(1, -0.2, -0.55 * sd * sd))
        # wide keeper straps lashing the rail to the bag
        p.strap([V(sd * 0.132, 0.150, 0.472), V(sd * 0.160, 0.134, 0.470), V(sd * 0.182, 0.106, 0.468),
                 V(sd * 0.185, 0.070, 0.466), V(sd * 0.150, 0.046, 0.464)], 0.030, 0.0060, DUSK, side=V(0, 0, 1))
        p.box("Gear", V(sd * 0.183, 0.109, 0.468), (0.012, 0.012, 0.036), BLACK, chamfer=0.003)
    for x in (-0.060, 0.060):
        p.collar(V(x, 0.1075, 0.5785), (1, 0, 0), 0.0140, 0.024, rgb("4c4838"))


def roll(p, x0, x1, y, z, r, colour, ends):
    """A rolled bundle lying across the top: soft sides, and the spiral of its layers showing at the ends."""
    loops = []
    for t, k in ((0.0, 0.88), (0.04, 1.0), (0.30, 0.95), (0.55, 1.03), (0.80, 0.96), (0.96, 1.0), (1.0, 0.88)):
        x = x0 + (x1 - x0) * t
        loops.append([V(x, y + math.cos(6.2831853 * i / 14) * r * k * (1 + 0.04 * math.sin(i * 2.2 + t * 9)),
                        z + math.sin(6.2831853 * i / 14) * r * k) for i in range(14)])
    p.loft("Tex_Canvas", loops, colour)
    for x, s in ((x0, -1), (x1, 1)):
        for k, depth, c in ((0.74, 0.003, ends), (0.50, 0.007, rgb("12120f")), (0.30, 0.010, ends),
                            (0.12, 0.013, rgb("0d0d0b"))):
            p.prism("Gear", V(x - s * 0.004, y, z), V(x + s * depth, y, z), r * k, r * k * 0.92, c, sides=12)


def bundle(p):
    """Bedroll and a smaller bundle on top, lashed down, with the carry handle over them."""
    roll(p, -0.196, 0.098, 0.036, 0.600, 0.047, (0.56, 0.58, 0.52), rgb("34342b"))
    roll(p, -0.176, -0.052, 0.096, 0.566, 0.025, (0.40, 0.40, 0.38), rgb("23231e"))
    for x in (-0.118, 0.044):
        ring = [V(x, 0.036 + math.cos(a) * 0.051, 0.600 + math.sin(a) * 0.051)
                for a in (math.radians(d) for d in range(-110, 215, 36))]
        p.strap([V(x, 0.060, 0.512)] + ring[::-1] + [V(x, -0.004, 0.510)], 0.026, 0.0050, (0.74, 0.70, 0.62))
        p.box("Gear", V(x, 0.087, 0.603), (0.032, 0.012, 0.026), BLACK, chamfer=0.003)
    p.collar(V(-0.162, 0.036, 0.600), (1, 0, 0), 0.0495, 0.014, rgb("2b2b24"))
    p.tube([V(-0.050, 0.076, 0.556), V(-0.044, 0.070, 0.646), V(-0.010, 0.066, 0.661), V(0.072, 0.066, 0.661),
            V(0.104, 0.070, 0.646), V(0.112, 0.082, 0.556)], 0.0078, rgb("1d1e1c"), sides=7, steps=3)
    p.collar(V(0.031, 0.066, 0.661), (1, 0, 0), 0.0108, 0.078, rgb("2a2a26"))
    for x in (-0.047, 0.108):
        p.collar(V(x, 0.074, 0.588), (0.05, -0.04, 1), 0.0112, 0.020, rgb("44402f"))


def oval_loft(p, mat, cx, cy, rows, colour, sides=12, power=0.6, smooth=True):
    """rows: [(z, half x, half y)] of a squared-off can or pouch."""
    sq = lambda v: math.copysign(abs(v) ** power, v) if abs(v) > 1e-6 else 0.0
    p.loft(mat, [[V(cx + sq(math.cos(6.2831853 * i / sides)) * a, cy + sq(math.sin(6.2831853 * i / sides)) * b, z)
                  for i in range(sides)] for z, a, b in rows], colour, smooth=smooth)


def pouch(p, cx, cy, z0, z1, hx, hy, side):
    """A utility pouch with a rounded lid, its pull tab and a seam down the middle."""
    oval_loft(p, "Tex_Canvas", cx, cy, [(z0, hx * 0.80, hy * 0.82), (z0 + 0.010, hx * 0.97, hy * 0.98),
                                        (z0 + 0.060, hx, hy * 1.04), (z1 - 0.030, hx * 0.96, hy),
                                        (z1 - 0.008, hx * 0.90, hy * 0.92)], (0.92, 0.94, 0.86), sides=14, power=0.45)
    oval_loft(p, "Tex_Canvas", cx, cy + 0.002, [(z1 - 0.050, hx * 1.07, hy * 1.12), (z1 - 0.022, hx * 1.09, hy * 1.13),
                                                (z1 - 0.004, hx * 0.98, hy * 1.00), (z1 + 0.008, hx * 0.62, hy * 0.62)],
              (1.0, 1.0, 0.94), sides=14, power=0.45)
    y = cy + hy * 1.13
    p.strap([V(cx, y + 0.003, z1 - 0.012), V(cx, y + 0.005, z1 - 0.040), V(cx, y + 0.002, z1 - 0.082)],
            0.014, 0.004, DUSK)
    p.box("Gear", V(cx, y + 0.008, z1 - 0.062), (0.012, 0.006, 0.030), BLACK, chamfer=0.002)
    p.box("Gear", V(cx, y + 0.011, z1 - 0.052), (0.020, 0.005, 0.007), rgb("45443c"))
    p.strap([V(cx, cy + hy * 1.045, z1 - 0.082), V(cx, cy + hy * 1.09, z0 + 0.060), V(cx, cy + hy * 0.99, z0 + 0.012)],
            0.0045, 0.002, (0.55, 0.56, 0.48))
    p.strap([V(cx + side * hx * 1.03, cy - hy * 0.7, z0 + 0.075), V(cx + side * hx * 1.08, cy, z0 + 0.075),
             V(cx + side * hx * 1.03, cy + hy * 0.72, z0 + 0.075)], 0.020, 0.0045, DUSK, side=V(0, 0, 1))


def canteen(p, cx, cy, z0):
    """The old tin canteen in its cup, held to the frame by a band."""
    tin = lambda c, n: [rgb("655a3b"), rgb("6d6242"), rgb("574d33"), rgb("5e5a3c"), rgb("4b3a27")][
        hash((int(c.x * 240), int(c.y * 240), int(c.z * 85))) % 5]
    oval_loft(p, "Gear", cx, cy, [(z0, 0.036, 0.040), (z0 + 0.008, 0.043, 0.049), (z0 + 0.072, 0.044, 0.050),
                                  (z0 + 0.076, 0.047, 0.053), (z0 + 0.083, 0.047, 0.053),
                                  (z0 + 0.086, 0.043, 0.049), (z0 + 0.116, 0.041, 0.047),
                                  (z0 + 0.128, 0.032, 0.037)], tin, sides=14, power=0.7, smooth=False)
    p.prism("Gear", V(cx, cy, z0 + 0.126), V(cx, cy, z0 + 0.142), 0.0125, 0.0125, rgb("3a382c"), sides=8)
    p.prism("Gear", V(cx, cy, z0 + 0.142), V(cx, cy, z0 + 0.155), 0.0155, 0.0140, rgb("222220"), sides=8)
    p.prism("Gear", V(cx, cy, z0 - 0.016), V(cx, cy, z0 + 0.002), 0.017, 0.019, rgb("282824"), sides=8)
    front = cy + 0.052
    p.tube([V(cx - 0.016, front, z0 + 0.074), V(cx - 0.013, front + 0.004, z0 + 0.034),
            V(cx + 0.013, front + 0.004, z0 + 0.034), V(cx + 0.016, front, z0 + 0.074)],
           0.0027, rgb("34322a"), sides=4, steps=2)
    p.box("Gear", V(cx, front + 0.002, z0 + 0.079), (0.044, 0.007, 0.009), rgb("45412f"))


def back_panel(p):
    """The padded panel against the spine, three channels."""
    for z0, z1 in ((0.050, 0.180), (0.195, 0.330), (0.345, 0.470)):
        p.box("Tex_Canvas", V(0, -0.004, (z0 + z1) / 2), (0.236, 0.020, z1 - z0), (0.50, 0.50, 0.50), chamfer=0.008)
    for x in (-0.136, 0.136):
        p.strap([V(x, 0.016, 0.020), V(x, -0.006, 0.120), V(x, -0.006, 0.400), V(x, 0.014, 0.490)], 0.016, 0.006,
                (0.50, 0.48, 0.44))


def collectors_pack(m, place, weights="Chest"):
    """The whole pack but its shoulder straps, which the wearer and the loose item each lay their own way."""
    p = Pack(m, place, weights)
    bag(p)
    lid(p)
    front_straps(p)
    molle(p)
    frame(p)
    bundle(p)
    canteen(p, -0.212, 0.106, 0.250)
    pouch(p, -0.208, 0.106, 0.038, 0.222, 0.040, 0.060, -1)
    pouch(p, 0.200, 0.092, 0.052, 0.200, 0.032, 0.052, 1)
    p.box("Gear", V(0.188, 0.080, 0.255), (0.016, 0.050, 0.056), rgb("2f3324"), chamfer=0.005)
    back_panel(p)
    return p


def loose_straps(p):
    """Shoulder straps hanging slack down the back panel, for the pack on the ground."""
    for sd in (1, -1):
        p.strap([V(sd * 0.062, 0.010, 0.502), V(sd * 0.070, -0.026, 0.440), V(sd * 0.084, -0.034, 0.300),
                 V(sd * 0.098, -0.030, 0.170), V(sd * 0.112, -0.014, 0.080)], 0.048, 0.014, (0.50, 0.54, 0.40),
                mat="Tex_Canvas")
        p.strap([V(sd * 0.112, -0.014, 0.082), V(sd * 0.130, -0.012, 0.045), V(sd * 0.138, 0.012, 0.022)],
                0.022, 0.0045, TAN)
        p.box("Gear", V(sd * 0.100, -0.040, 0.165), (0.034, 0.010, 0.030), BLACK, chamfer=0.003)
