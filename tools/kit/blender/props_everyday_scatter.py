"""Everyday litter, broken furnishings and small environmental set pieces."""

import itertools
from math import cos, sin, tau

from mathutils import Vector
from mathutils.geometry import tessellate_polygon
from scatter_geometry import (
    BARK,
    BLACK,
    CERAMIC,
    DRY,
    INK,
    PAPER,
    RUBBER,
    STEEL,
    WHITE,
    WOOD,
    ZINC,
    bowl,
    chip,
    connect,
    faces,
    prism,
    ring,
    scatter,
    scrap,
    sheet,
    sweep,
)


@scatter((0.32, 0.026, 0.27))
def scattered_plastic_cutlery(p, rng):
    with p.at((-0.064, 0, 0.066), (0, 27, 0)):
        p.box(WHITE, (0, 0.006, -0.035), (0.013, 0.01, 0.126), 0.002)
        p.box(WHITE, (0, 0.009, 0.034), (0.029, 0.01, 0.030), 0.003)
        for x in (-0.011, -0.004, 0.004, 0.011):
            p.box(WHITE, (x, 0.012, 0.056), (0.004, 0.004, 0.025), 0.001)
    with p.at((0.081, 0, -0.034), (0, -36, 0)):
        p.box(WHITE, (0, 0.006, -0.035), (0.014, 0.010, 0.114), 0.002)
        prism(
            p,
            WHITE,
            [(-0.007, 0.003, 0.004), (0.024, 0.004, 0.041), (0.018, 0.003, 0.083), (-0.006, 0.004, 0.085)],
            0.008,
        )
    with p.at((0.105, 0, 0.076), (0, 73, 0)):
        p.box(WHITE, (0, 0.006, -0.032), (0.012, 0.011, 0.102), 0.002)
        outline = [
            (
                0.020 * cos(tau * i / 10),
                0.008 + 0.004 * cos(tau * i / 10) ** 2,
                0.04 + 0.032 * sin(tau * i / 10),
            )
            for i in range(10)
        ]
        prism(p, WHITE, outline, 0.007)


@scatter((0.123, 0.107, 0.088))
def chipped_ceramic_mug(p, rng):
    outer = ring(0, 0.008, 0, 0.038, 12)
    rim = ring(0, 0.103, 0, 0.045, 12)
    inner = ring(0, 0.106, 0, 0.039, 12)
    for band in (rim, inner):
        band[2].y -= 0.014
        band[3].y -= 0.022
    base = ring(0, 0, 0, 0.033, 12)
    bottom = ring(0, 0.014, 0, 0.032, 12)
    faces(
        p,
        CERAMIC,
        [base]
        + connect(base, outer)
        + connect(outer, rim)
        + connect(rim, inner)
        + connect(inner, bottom)
        + [bottom[::-1]],
    )
    sweep(
        p,
        CERAMIC,
        [
            (0.032, 0.034, 0),
            (0.059, 0.031, 0),
            (0.075, 0.045, 0),
            (0.079, 0.072, 0),
            (0.061, 0.089, 0),
            (0.035, 0.09, 0),
        ],
        0.008,
        8,
    )


@scatter((0.29, 0.033, 0.27))
def cracked_dinner_plate(p, rng):
    bowl(
        p,
        CERAMIC,
        [(0.094, 0), (0.119, 0.013), (0.137, 0.027), (0.135, 0.032), (0.111, 0.021), (0.083, 0.012)],
        14,
    )
    crack = [
        (-0.121, 0.030, 0.017),
        (-0.100, 0.022, 0.023),
        (-0.077, 0.014, 0.013),
        (-0.036, 0.014, 0.017),
        (-0.015, 0.014, -0.004),
        (0.014, 0.014, -0.002),
    ]
    sweep(p, INK, crack, 0.0012, 5)
    chip(p, rng, CERAMIC, (0.138, 0, -0.04), (0.035, 0.020, 0.040), count=3)


@scatter((0.15, 0.015, 0.078))
def empty_blister_pack(p, rng):
    p.box(ZINC, (0, 0.0019, 0), (0.148, 0.0038, 0.076), 0.001)
    # Clear vacuum-formed domes remain after the foil is pushed through.
    for x in (-0.052, -0.017, 0.017, 0.052):
        for z in (-0.017, 0.017):
            with p.at((x, 0.002, z)):
                bowl(
                    p,
                    "pbr_glass_clear",
                    [(0.012, 0), (0.010, 0.003), (0.009, 0.008), (0.005, 0.012), (0.001, 0.013)],
                    6,
                )


@scatter((0.144, 0.026, 0.073))
def used_bandage_wrapper(p, rng):
    scrap(p, PAPER, (0, 0, 0), 0.147, 0.076, 0.024, 0.06)
    p.box(INK, (-0.029, 0.008, 0.004), (0.048, 0.0025, 0.008), rot=(3, 8, 4))
    p.box(INK, (-0.029, 0.011, 0.018), (0.035, 0.0025, 0.004), rot=(3, 8, 4))


@scatter((0.225, 0.023, 0.132))
def discarded_disposable_glove(p, rng):
    blue = "pbr_plastic_blue"
    # Palm to fingertips, with each collapsed finger at a different angle.
    boundary = [
        (-0.108, 0, -0.044),
        (-0.06, 0.003, -0.04),
        (-0.012, 0.01, -0.052),
        (0.021, 0.023, -0.075),
        (0.035, 0.019, -0.068),
        (0.023, 0.012, -0.047),
        (0.038, 0.015, -0.028),
        (0.096, 0.013, -0.043),
        (0.109, 0.008, -0.035),
        (0.102, 0.009, -0.027),
        (0.051, 0.009, -0.010),
        (0.112, 0.014, -0.012),
        (0.118, 0.01, -0.004),
        (0.111, 0.011, 0.003),
        (0.053, 0.011, 0.007),
        (0.108, 0.017, 0.017),
        (0.112, 0.015, 0.025),
        (0.104, 0.012, 0.030),
        (0.047, 0.007, 0.023),
        (0.080, 0.014, 0.046),
        (0.082, 0.013, 0.052),
        (0.071, 0.007, 0.053),
        (0.014, 0.004, 0.035),
        (-0.057, 0.008, 0.037),
        (-0.103, 0, 0.043),
    ]
    # Ear-clipping here keeps fingers and the thumb separate in the exported mesh.
    projected = [Vector((x, z, 0)) for x, _, z in boundary]
    triangles = tessellate_polygon([projected])
    sheet(p, blue, boundary, triangles)
    p.box(blue, (-0.097, 0.008, 0), (0.019, 0.013, 0.080), 0.003, rot=(0, -5, 0))


@scatter((0.47, 0.257, 0.32), surface="metal")
def bent_wire_basket(p, rng):
    bottom = [(-0.185, 0.008, -0.113), (0.185, 0.008, -0.113), (0.185, 0.008, 0.113), (-0.185, 0.008, 0.113)]
    rim = [(-0.227, 0.215, -0.15), (0.228, 0.23, -0.15), (0.20, 0.17, 0.15), (-0.227, 0.233, 0.15)]
    for path in (bottom, rim):
        sweep(p, ZINC, path, 0.007, 6, closed=True)
    for x in (-0.16, -0.08, 0, 0.08, 0.16):
        sweep(
            p,
            ZINC,
            [
                (x * 1.20, 0.218, -0.15),
                (x, 0.010, -0.113),
                (x, 0.010, 0.113),
                (x * 1.17, 0.19 + 0.067 * (0.16 - x), 0.15),
            ],
            0.0045,
            5,
        )
    for z in (-0.068, 0, 0.068):
        sweep(
            p,
            ZINC,
            [(-0.225, 0.226, z * 1.4), (-0.186, 0.008, z), (0.185, 0.008, z), (0.215, 0.199, z * 1.3)],
            0.0045,
            5,
        )


@scatter((0.24, 0.070, 0.195), surface="metal")
def loose_shelf_bracket(p, rng):
    p.box(STEEL, (-0.099, 0.018, 0), (0.039, 0.022, 0.190), 0.003)
    p.box(STEEL, (0.015, 0.019, -0.075), (0.228, 0.024, 0.038), 0.003)
    sweep(
        p,
        STEEL,
        [(-0.096, 0.026, 0.065), (-0.058, 0.065, 0.023), (0.032, 0.059, -0.032), (0.101, 0.022, -0.072)],
        0.012,
        6,
    )
    for x, z in [(-0.101, 0.061), (-0.10, -0.030), (0.082, -0.073)]:
        p.tube(ZINC, (x, 0.030, z), (x, 0.036, z), 0.006, sides=6, ch=0.001)


@scatter((0.43, 0.075, 0.105))
def broken_chair_leg(p, rng):
    prism(
        p,
        WOOD,
        [
            (-0.215, 0, -0.022),
            (0.048, 0, -0.035),
            (0.179, 0, -0.040),
            (0.146, 0.016, -0.022),
            (0.205, 0.021, -0.014),
            (0.17, 0.011, 0.021),
            (0.108, 0, 0.035),
            (-0.213, 0, 0.024),
        ],
        0.047,
        bevel=0.006,
    )
    p.tube(STEEL, (0.164, 0.026, 0.012), (0.193, 0.049, 0.031), 0.004, sides=6)
    chip(p, rng, WOOD, (0.145, 0, 0.064), (0.116, 0.018, 0.057), count=3)


@scatter((0.52, 0.193, 0.436), "medium")
def detached_drawer(p, rng):
    p.shell(WOOD, WOOD, (0, 0.076, -0.018), (0.482, 0.152, 0.374), "+y", 0.016, ch=0.004)
    p.box(WOOD, (0, 0.098, 0.188), (0.518, 0.179, 0.022), 0.007)
    sweep(
        p,
        STEEL,
        [(-0.054, 0.116, 0.190), (-0.047, 0.116, 0.219), (0.044, 0.116, 0.219), (0.054, 0.116, 0.190)],
        0.007,
        8,
    )


@scatter((0.71, 0.113, 0.49), "medium")
def curled_floor_mat(p, rng):
    vertices = []
    for x, y in [
        (-0.35, 0.056),
        (-0.30, 0.013),
        (-0.16, 0.006),
        (0.02, 0.006),
        (0.16, 0.006),
        (0.27, 0.017),
        (0.33, 0.052),
        (0.35, 0.110),
    ]:
        vertices += [(x, y, -0.239), (x, y + 0.005, 0.239)]
    sheet(
        p,
        RUBBER,
        vertices,
        [(2 * i, 2 * i + 1, 2 * i + 2) for i in range(7)]
        + [(2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(7)],
    )
    for i in range(9):
        z = -0.19 + i * 0.048
        p.box(RUBBER, (-0.034, 0.008, z), (0.45, 0.005, 0.006), 0.001)


@scatter((0.64, 0.154, 0.40), "medium")
def warning_tape_in_debris(p, rng):
    yellow = "pbr_plastic_yellow"
    chip(p, rng, ROCK, (0, 0, 0), (0.42, 0.118, 0.28), bevel=0.017, rough=0.044)
    chip(p, rng, ROCK, (0.22, 0, 0.081), (0.20, 0.066, 0.19), bevel=0.018, rough=0.025)
    sections = [
        (-0.32, 0.007, -0.14),
        (-0.21, 0.039, -0.10),
        (-0.139, 0.134, -0.068),
        (-0.025, 0.146, 0.007),
        (0.09, 0.118, 0.09),
        (0.19, 0.092, 0.127),
        (0.25, 0.072, 0.07),
        (0.26, 0.015, 0.002),
        (0.21, 0.012, -0.12),
    ]
    for i, (a, b) in enumerate(itertools.pairwise(sections)):
        points = [(x, y + dy, z + dz) for x, y, z in (a, b) for dy, dz in [(-0.003, -0.027), (0.010, 0.027)]]
        sheet(p, BLACK if i in (1, 4, 7) else yellow, points, [(0, 1, 2), (1, 3, 2)])


ROCK = "pbr_concrete_grey"


@scatter((0.29, 0.055, 0.213))
def damaged_laminated_notice(p, rng):
    points = [
        (-0.146, 0.007, -0.099),
        (0.132, 0.001, -0.102),
        (0.143, 0.023, 0.061),
        (0.091, 0.047, 0.104),
        (0.041, 0.028, 0.072),
        (-0.055, 0.012, 0.105),
        (-0.143, 0.006, 0.101),
    ]
    sheet(p, PAPER, points, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (0, 4, 5), (0, 5, 6)])
    for x, z, w, h, yaw in [
        (0, -0.059, 0.21, 0.026, 0),
        (-0.009, -0.027, 0.175, 0.008, 0),
        (-0.011, -0.005, 0.156, 0.008, 0),
        (-0.058, 0.022, 0.098, 0.008, 1),
        (-0.066, 0.045, 0.083, 0.005, 3),
    ]:
        p.box(INK, (x, 0.020 + z * 0.109, z), (w, 0.0025, h), 0.001, rot=(6, yaw, 0))


@scatter((0.88, 0.026, 0.62), "medium")
def puddle_with_leaves_and_litter(p, rng):
    outline = [
        (
            0.444 * cos(i * tau / 18) * (0.82 + rng.uniform(0, 0.21)),
            0.003,
            0.325 * sin(i * tau / 18) * (0.75 + rng.uniform(0, 0.27)),
        )
        for i in range(18)
    ]
    centre = (0, 0.004, 0)
    faces(p, "pbr_glass_puddle", [(centre, outline[(i + 1) % 18], q) for i, q in enumerate(outline)])
    for x, z, yaw in [
        (-0.22, -0.08, 0.49),
        (0.07, -0.07, 0.91),
        (-0.023, 0.10, 2.2),
        (0.23, 0.08, 0.91),
        (0.13, 0.20, -0.61),
    ]:
        scrap(p, DRY, (x, 0.008, z), 0.104, 0.047, 0.013, yaw)
    scrap(p, PAPER, (0.046, 0.009, -0.157), 0.094, 0.075, 0.017, -0.54)


@scatter((0.35, 0.138, 0.34), "medium")
def bird_nest_of_twigs(p, rng):
    for i in range(23):
        t = rng.uniform(0, tau)
        h = 0.012 + i * 0.005
        radius = 0.081 + h * 0.58 + rng.uniform(-0.015, 0.015)
        points = [
            (radius * cos(t + j * 0.40), h + 0.009 * sin(j + t), radius * sin(t + j * 0.40)) for j in range(5)
        ]
        sweep(p, BARK if i % 3 else DRY, points, 0.0055, 5)
    for i in range(5):
        a = 0.25 + i * 1.34
        sweep(
            p,
            BARK,
            [(-0.09 * cos(a), 0.014, -0.09 * sin(a)), (0, 0.018, 0), (0.105 * cos(a), 0.028, 0.105 * sin(a))],
            0.0055,
            5,
        )
    scrap(p, DRY, (0.074, 0.060, 0.022), 0.130, 0.072, 0.041, 0.84)
