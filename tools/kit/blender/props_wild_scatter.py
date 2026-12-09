"""Low-poly plant patches and deadwood. Leaves carry a folded silhouette at close range."""

from math import cos, sin, tau

from mathutils import Vector
from scatter_geometry import (
    BARK,
    CONCRETE,
    DRY,
    LEAF,
    OLIVE,
    STRAW,
    WOOD,
    chip,
    connect,
    faces,
    ring,
    scatter,
    sheet,
    sweep,
)

BLOOM = "pbr_foliage_bloom"
CREAM = "pbr_foliage_cream"


def blade(p, mat, a, b, width, bend=0.012, side=None, serrated=False):
    a, b = Vector(a), Vector(b)
    d = b - a
    if side is None:
        side = d.cross(Vector((0, 1, 0)))
        if side.length < 0.001:
            side = d.cross(Vector((1, 0, 0)))
    side = Vector(side).normalized() * width / 2
    normal = side.cross(d).normalized()
    mid = a + d * 0.52
    if serrated:
        points = [
            a,
            a + d * 0.18 + side * 0.56,
            a + d * 0.33 + side * 0.39,
            mid + side,
            a + d * 0.69 + side * 0.47,
            a + d * 0.76 + side * 0.65,
            b,
            a + d * 0.76 - side * 0.65,
            a + d * 0.69 - side * 0.47,
            mid - side,
            a + d * 0.33 - side * 0.39,
            a + d * 0.18 - side * 0.56,
            mid + normal * bend,
        ]
        sheet(p, mat, points, [(i, (i + 1) % 12, 12) for i in range(12)])
    else:
        sheet(
            p,
            mat,
            [a, mid + side, b, mid - side, mid + normal * bend],
            [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)],
        )


def grasses(p, rng, bases, height, length, count, dry=False, *, tip_drop=0.0, lean=0.0):
    for x, z in bases:
        for i in range(count):
            t = rng.uniform(0, tau)
            h = rng.uniform(0.48, 1) * height
            reach = rng.uniform(0.42, 1) * length
            dx, dz = cos(t), sin(t)
            a = Vector((x + rng.uniform(-0.028, 0.028), 0, z + rng.uniform(-0.028, 0.028)))
            mid = a + Vector((dx * reach * 0.34 + lean * 0.34, h * 0.68, dz * reach * 0.34))
            b = a + Vector((dx * reach + lean, h * (1.0 - tip_drop), dz * reach))
            w = rng.uniform(0.0035, 0.013)
            side = Vector((-dz, 0, dx)) * w
            mat = (STRAW if i % 3 else DRY) if dry else (OLIVE if i % 3 else LEAF)
            points = [a - side * 0.31, a + side * 0.31, mid + side * 0.58, mid - side * 0.58, b]
            triangles = [(0, 1, 2), (0, 2, 3), (3, 2, 4)]
            if tip_drop:
                crown = a + Vector(((dx * reach + lean) * 0.66, h * 0.75, dz * reach * 0.66))
                points.extend([crown + side * 0.35, crown - side * 0.35])
                triangles[2:] = [(3, 2, 5), (3, 5, 6), (6, 5, 4)]
            sheet(p, mat, points, triangles)


@scatter((0.54, 0.26, 0.39), "medium")
def dry_grass_tufts(p, rng):
    grasses(p, rng, [(-0.15, -0.01), (0.05, 0.10), (0.15, -0.07)], 0.26, 0.14, 9, True)


@scatter((0.67, 0.098, 0.51), "medium")
def flattened_grass_patch(p, rng):
    grasses(p, rng, [(-0.16, -0.08), (0.10, 0.11), (0.17, -0.105), (-0.14, 0.09)], 0.098, 0.21, 10)


@scatter((0.22, 0.14, 0.22))
def grass_tuft_compact(p, rng):
    grasses(p, rng, [(-0.026, -0.018), (0.026, 0.018)], 0.14, 0.095, 12)


@scatter((0.16, 0.33, 0.16))
def grass_tuft_upright(p, rng):
    grasses(p, rng, [(0, 0)], 0.34, 0.075, 17)


@scatter((0.43, 0.20, 0.50))
def grass_tuft_arching(p, rng):
    grasses(p, rng, [(-0.026, 0.012), (0.026, -0.012)], 0.28, 0.24, 10, tip_drop=0.46)


@scatter((0.36, 0.23, 0.23))
def grass_tuft_windswept(p, rng):
    grasses(p, rng, [(-0.038, -0.038), (0.034, 0.036)], 0.24, 0.10, 11, lean=0.17)


@scatter((0.23, 0.27, 0.15))
def grass_tuft_sparse_dry(p, rng):
    grasses(p, rng, [(-0.036, -0.012), (0.044, 0.026)], 0.27, 0.14, 6, dry=True)


def stems(p, rng, bases, height, width, serrated=False, flower=None):
    for x, z in bases:
        tall = height * rng.uniform(0.74, 1.0)
        lean = rng.uniform(-0.061, 0.061)
        base = Vector((x, 0, z))
        tip = Vector((x + lean, tall, z + 0.024))
        sweep(p, OLIVE, [base, base.lerp(tip, 0.53), tip], 0.0035, 5, end_radius=0.0025)
        for i in range(4):
            t = rng.uniform(0, tau) + i * 2.4
            origin = base.lerp(tip, (i + 1) / 5)
            length = width * (1.30 - i * 0.14)
            end = origin + Vector((cos(t) * length, height * 0.14, sin(t) * length))
            blade(p, LEAF, origin, end, length * 0.55, min(0.012, length * 0.12), serrated=serrated)
        if flower:
            if flower == BLOOM:
                p.tube(OLIVE, tip, tip + Vector((0, 0.017, 0)), 0.012, 0.017, sides=7)
            for i in range(6):
                t = tau * i / 6
                edge = tip + Vector((cos(t) * width * 0.36, 0.023, sin(t) * width * 0.36))
                blade(p, flower, tip, edge, width * 0.26, width * 0.035)


@scatter((0.59, 0.20, 0.30), "medium")
def weeds_through_pavement(p, rng):
    for x, z, angle in [(-0.21, -0.019, -6), (0.14, -0.025, 6)]:
        with p.at((x, 0, z), (0, angle, 0)):
            chip(p, rng, CONCRETE, (0, 0, 0), (0.36, 0.035, 0.33), bevel=0.005)
    grasses(p, rng, [(-0.09, 0.059), (0.045, 0.050), (0.015, -0.06)], 0.20, 0.13, 10)


@scatter((0.53, 0.30, 0.35), "medium")
def foundation_broadleaf_weeds(p, rng):
    stems(p, rng, [(-0.18, 0), (0.02, -0.069), (0.16, 0), (-0.09, 0.08)], 0.32, 0.12)


@scatter((0.55, 0.49, 0.39), "medium")
def nettle_patch(p, rng):
    stems(p, rng, [(-0.19, 0.005), (-0.07, 0.055), (0.09, -0.11), (0.15, 0.067)], 0.50, 0.12, True)


@scatter((0.54, 0.57, 0.37), "medium")
def thistle_cluster(p, rng):
    stems(p, rng, [(-0.18, -0.05), (-0.03, 0.067), (0.14, -0.02)], 0.57, 0.11, True, BLOOM)


@scatter((0.51, 0.34, 0.34), "medium")
def muted_wildflower_patch(p, rng):
    stems(
        p,
        rng,
        [(-0.16, 0), (-0.071, -0.06), (0.09, 0.08), (0.17, -0.05), (0.03, -0.10)],
        0.34,
        0.075,
        False,
        CREAM,
    )


@scatter((0.77, 0.42, 0.69), "medium")
def shaded_fern_cluster(p, rng):
    for i in range(8):
        t = tau * i / 8 + rng.uniform(-0.17, 0.17)
        d = Vector((cos(t), 0, sin(t)))
        side = d.cross(Vector((0, 1, 0)))
        h = rng.uniform(0.29, 0.43)
        reach = rng.uniform(0.27, 0.40)
        root = d * 0.022
        spine = [
            root + d * reach * f + Vector((0, h * sin(f * 2.21), 0))
            for f in (0, 0.24, 0.44, 0.62, 0.78, 0.90, 1)
        ]
        sweep(p, OLIVE, spine, 0.004, 5, end_radius=0.0015)
        for j, mid in enumerate(spine[1:-1], 1):
            length = (0.10 - 0.013 * j) * (1 if j > 1 else 0.79)
            for sign in (-1, 1):
                blade(p, LEAF, mid, mid + side * length * sign + d * 0.029, length * 0.40, 0.004)
        blade(p, LEAF, spine[-2], spine[-1], 0.023, 0.003)


@scatter((0.99, 0.56, 0.55), "medium")
def fence_bramble(p, rng):
    for i in range(5):
        x = -0.40 + i * 0.20
        points = [
            (x, 0, -0.12),
            (x - 0.09, 0.25, -0.10),
            (x + 0.08, 0.42 + rng.uniform(-0.08, 0.09), -0.04),
            (x + 0.13, 0.40, 0.09),
            (x + 0.06, 0.27, 0.27),
        ]
        sweep(p, BARK, points, 0.008, end_radius=0.003)
        for x, y, z in points[1:]:
            for dx, dz in [(-0.09, 0.01), (0.088, 0.04), (0.02, 0.097)]:
                blade(p, OLIVE, (x, y, z), (x + dx, y + 0.068, z + dz), 0.050, 0.007)


@scatter((0.76, 1.29, 0.085), "medium", anchor="wall")
def wall_ivy(p, rng):
    for j in range(4):
        x = -0.29 + j * 0.17
        h = 0.93 + 0.1 * j
        points = [
            (x + 0.048 * sin(i * 1.3 + j), h * i / 7, 0.006 + 0.014 * sin(i * 0.7) ** 2) for i in range(8)
        ]
        sweep(p, BARK, points, 0.005, 5)
        for i, (xx, y, z) in enumerate(points[1:]):
            dx = -0.10 if (i + j) % 2 else 0.10
            a, b = Vector((xx, y, z)), Vector((xx + dx, y + 0.077, z + 0.057))
            blade(p, LEAF, a, b, 0.095, 0.027, side=(1, -dx / 0.077, 0), serrated=True)


@scatter((0.64, 0.019, 0.42), "medium")
def moss_on_concrete(p, rng):
    for x, z, w, d in [
        (-0.18, 0, 0.32, 0.33),
        (0.12, -0.07, 0.38, 0.24),
        (0.18, 0.105, 0.23, 0.21),
        (-0.20, 0.12, 0.21, 0.16),
    ]:
        chip(p, rng, OLIVE, (x, 0, z), (w, 0.007, d), count=12, bevel=0.002)
    for i in range(37):
        x, z = rng.uniform(-0.28, 0.27), rng.uniform(-0.14, 0.16)
        chip(
            p,
            rng,
            LEAF,
            (x, 0.004, z),
            (rng.uniform(0.018, 0.070), rng.uniform(0.007, 0.016), rng.uniform(0.018, 0.063)),
            count=5,
            bevel=0.001,
        )


@scatter((0.76, 0.048, 0.55), "medium")
def fallen_leaf_drift(p, rng):
    for i in range(44):
        x, z, t = rng.uniform(-0.36, 0.36), rng.uniform(-0.25, 0.25), rng.uniform(0, tau)
        length = rng.uniform(0.042, 0.121)
        y = rng.uniform(0.001, 0.014)
        blade(
            p,
            DRY if i % 3 else STRAW,
            (x, y, z),
            (x + length * cos(t), y + 0.009, z + length * sin(t)),
            length * 0.49,
            rng.uniform(0.006, 0.027),
        )


@scatter((0.58, 0.082, 0.43), "medium")
def pine_needles_and_cones(p, rng):
    for i in range(40):
        x, z, t = rng.uniform(-0.27, 0.27), rng.uniform(-0.20, 0.20), rng.uniform(0, tau)
        blade(p, DRY, (x, 0.002, z), (x + 0.085 * cos(t), 0.008, z + 0.085 * sin(t)), 0.004, 0.002)
    for x, z, sgn in [(-0.18, 0.04, 1), (0.04, -0.12, -1), (0.18, 0.11, 1)]:
        start = Vector((x - 0.043, 0.035, z - 0.028 * sgn))
        end = Vector((x + 0.05, 0.030, z + 0.03 * sgn))
        p.tube(BARK, start, end, 0.029, 0.009, sides=7)
        for k in range(5):
            q = start.lerp(end, (k + 0.1) / 6)
            r = 0.036 - 0.0044 * k
            p.tube(BARK, q, q.lerp(end, 0.24), r, r * 0.53, sides=7, twist=k * 0.21)


def branch(p, points, r, twigs=()):
    sweep(p, BARK, points, r, sides=7, end_radius=r * 0.31)
    for a, b, c in twigs:
        sweep(p, BARK, [a, b, c], r * 0.42, 5, end_radius=max(0.002, r * 0.078))


@scatter((0.85, 0.127, 0.61), "medium")
def broken_branches_and_twigs(p, rng):
    branch(
        p,
        [(-0.40, 0.021, -0.15), (-0.17, 0.038, -0.08), (0.115, 0.059, -0.10), (0.35, 0.027, 0.01)],
        0.024,
        [
            ((-0.17, 0.038, -0.08), (-0.02, 0.063, 0.06), (0.15, 0.019, 0.19)),
            ((0.115, 0.059, -0.10), (0.17, 0.086, -0.19), (0.22, 0.064, -0.28)),
        ],
    )
    branch(p, [(-0.28, 0.016, 0.13), (-0.03, 0.023, 0.15), (0.25, 0.016, 0.32)], 0.014)
    branch(p, [(-0.29, 0.009, -0.21), (-0.18, 0.032, -0.25), (-0.03, 0.017, -0.22)], 0.010)


@scatter((2.12, 0.49, 1.12), "large", boxes=(((-0.47, 0.13, -0.11), (1.0, 0.24, 0.27)),))
def fallen_tree_limb(p, rng):
    points = [
        (-0.99, 0.138, -0.23),
        (-0.46, 0.17, -0.17),
        (0.05, 0.16, -0.084),
        (0.49, 0.15, 0.083),
        (1.04, 0.15, 0.223),
    ]
    branch(
        p,
        points,
        0.14,
        [
            ((-0.46, 0.17, -0.17), (-0.08, 0.36, 0.26), (0.22, 0.29, 0.58)),
            ((0.05, 0.16, -0.084), (0.38, 0.25, -0.29), (0.63, 0.21, -0.55)),
            ((0.49, 0.15, 0.083), (0.64, 0.35, 0.22), (0.87, 0.41, 0.32)),
        ],
    )
    p.tube(WOOD, (-0.992, 0.138, -0.23), (-1.01, 0.133, -0.232), 0.108, 0.073, sides=8)


@scatter((0.97, 0.58, 0.82), "medium", boxes=(((0, 0.245, 0), (0.52, 0.49, 0.49)),))
def weathered_tree_stump(p, rng):
    lower = ring(0, 0, 0, 0.30, 11)
    upper = [
        q + Vector((rng.uniform(-0.036, 0.018), rng.uniform(0.37, 0.55), rng.uniform(-0.042, 0.017)))
        for q in ring(0, 0, 0, 0.237, 11)
    ]
    faces(p, BARK, connect(lower, upper) + [lower])
    heart = Vector((-0.02, 0.43, -0.04))
    faces(p, WOOD, [(upper[i], heart, upper[(i + 1) % len(upper)]) for i in range(len(upper))])
    for i in range(7):
        t = tau * i / 7
        dx, dz = cos(t), sin(t)
        sweep(
            p,
            BARK,
            [(dx * 0.18, 0.19, dz * 0.18), (dx * 0.30, 0.091, dz * 0.28), (dx * 0.47, 0.013, dz * 0.39)],
            0.061,
            5,
            end_radius=0.011,
        )


@scatter((0.62, 1.06, 0.52), "medium")
def sapling_in_rubble(p, rng):
    for i in range(12):
        chip(
            p,
            rng,
            CONCRETE,
            (rng.uniform(-0.24, 0.24), 0, rng.uniform(-0.18, 0.18)),
            (0.16, 0.067, 0.12),
            bevel=0.009,
        )
    spine = [(0, 0, 0), (-0.014, 0.44, 0.036), (0.043, 0.75, 0.056), (0.095, 1.02, 0.02)]
    sweep(p, BARK, spine, 0.018, 7, end_radius=0.003)
    for i in range(7):
        t = i * 2.39
        dx, dz = cos(t), sin(t)
        a = Vector((0.036, 0.41 + i * 0.08, 0.04))
        b = a + Vector((dx * 0.14, 0.10, dz * 0.14))
        c = b + Vector((dx * 0.09, 0.064, dz * 0.09))
        sweep(p, BARK, [a, b, c], 0.006, 5, end_radius=0.002)
        for k in (0.24, 0.63, 1):
            q = b.lerp(c, k)
            blade(p, LEAF, q, q + Vector((dx * 0.066, 0.04, dz * 0.066)), 0.041, 0.008)


@scatter((0.83, 0.65, 0.73), "medium")
def dead_shrub(p, rng):
    for i in range(7):
        t = tau * i / 7
        dx, dz = cos(t), sin(t)
        h = rng.uniform(0.37, 0.65)
        a = (dx * 0.068, 0, dz * 0.067)
        b = (dx * 0.17, h * 0.52, dz * 0.15)
        c = (dx * 0.39, h, dz * 0.34)
        branch(p, [a, b, c], 0.022, [(b, (dx * 0.22, h * 0.88, dz * 0.19), (dx * 0.19, h * 1.11, dz * 0.22))])


@scatter((0.89, 0.61, 0.82), "medium")
def low_evergreen_bush(p, rng):
    for i in range(9):
        t = tau * i / 9
        dx, dz = cos(t), sin(t)
        h = rng.uniform(0.38, 0.58)
        shoot = [
            Vector((dx * 0.055, 0, dz * 0.047)),
            Vector((dx * 0.21, h * 0.53, dz * 0.19)),
            Vector((dx * 0.33, h, dz * 0.29)),
        ]
        sweep(p, BARK, shoot, 0.018, 5, end_radius=0.004)
        for j in range(5):
            q = shoot[1].lerp(shoot[2], (j - 1) * 0.24)
            for side in (-1, 1):
                end = q + Vector((dx * 0.08 + dz * 0.13 * side, 0.10, dz * 0.08 - dx * 0.13 * side))
                blade(p, OLIVE, q, end, 0.076, 0.020)
                blade(p, LEAF, q, end + Vector((0.022, -0.055, -0.031)), 0.059, 0.015)


@scatter((0.78, 1.19, 0.48), "medium")
def waterside_reeds(p, rng):
    for x, z in [(-0.22, -0.085), (0.02, 0.01), (0.23, 0.085)]:
        grasses(p, rng, [(x, z)], 0.90, 0.19, 8)
        for i in range(3):
            xx, zz = x + rng.uniform(-0.075, 0.075), z + rng.uniform(-0.063, 0.063)
            h = rng.uniform(0.78, 1.12)
            a, b = (xx, 0, zz), (xx + 0.042, h, zz + 0.036)
            p.tube(OLIVE, a, b, 0.006, 0.004, sides=5)
            p.tube(DRY, b, (b[0] + 0.002, h + 0.12, b[2] + 0.002), 0.018, 0.014, sides=7, ch=0.003)
