"""Discarded retail, household, and clinical packaging."""

import itertools
from math import cos, sin, tau

from scatter_geometry import (
    BLACK,
    BOARD,
    GREEN_GLASS,
    PAPER,
    PLASTIC,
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
    sweep,
)

RED = "pbr_plastic_red"
BLUE = "pbr_plastic_blue"


@scatter((0.58, 0.211, 0.43), "medium")
def collapsed_plastic_bin(p, rng):
    lower = [(-0.27, 0.008, -0.184), (0.26, 0.008, -0.18), (0.26, 0.008, 0.17), (-0.265, 0.008, 0.185)]
    upper = [(-0.28, 0.203, -0.182), (0.25, 0.12, -0.179), (0.303, 0.057, 0.224), (-0.29, 0.184, 0.18)]
    inner = [(-0.264, 0.188, -0.166), (0.234, 0.107, -0.163), (0.283, 0.046, 0.200), (-0.272, 0.169, 0.164)]
    bottom = [(-0.253, 0.027, -0.167), (0.243, 0.027, -0.165), (0.241, 0.027, 0.151), (-0.246, 0.027, 0.168)]
    faces(
        p,
        BLUE,
        [lower] + connect(lower, upper) + connect(upper, inner) + connect(inner, bottom) + [bottom[::-1]],
    )
    for x, y, z in [(-0.21, 0.14, 0.185), (-0.101, 0.113, 0.192), (0.015, 0.084, 0.20), (0.134, 0.061, 0.207)]:
        p.box(BLUE, (x, y * 0.54, z), (0.012, y, 0.016), 0.003, rot=(6, 0, 0))
    p.box(PLASTIC, (-0.131, 0.104, 0.194), (0.093, 0.032, 0.005), 0.001, rot=(0, -4, -11))
    with p.at((0.159, 0.016, 0.13), (5, 25, 6)):
        p.box(BLUE, (0, 0.022, 0.02), (0.34, 0.011, 0.204), 0.005)


@scatter((0.17, 0.22, 0.17))
def open_paint_tin(p, rng):
    profile = [
        (0.08, 0),
        (0.083, 0.009),
        (0.082, 0.126),
        (0.088, 0.132),
        (0.087, 0.143),
        (0.076, 0.144),
        (0.073, 0.131),
        (0.074, 0.011),
    ]
    bowl(p, ZINC, profile)
    # A partial label wraps over the outer wall and leaves the rolled rims uncovered.
    lower, upper = [ring(0, y, 0, 0.088, 12) for y in (0.043, 0.102)]
    faces(p, "pbr_metal_painted_blue", connect(lower, upper)[1:10])
    pts = [(0.081 * cos(i * tau / 16), 0.126 + 0.091 * sin(i * tau / 16), 0) for i in range(9)]
    sweep(p, ZINC, pts, 0.003, 6)


@scatter((0.108, 0.057, 0.081))
def crushed_food_tin(p, rng):
    with p.at((-0.005, 0.029, 0), (0, 0, 90)):
        profile = [
            (0.028, -0.048, 0.037),
            (0.028, -0.043, 0.038),
            (0.023, -0.040, 0.036),
            (0.021, -0.028, 0.033),
            (0.022, -0.024, 0.035),
            (0.019, -0.019, 0.033),
            (0.023, -0.010, 0.036),
            (0.024, -0.006, 0.037),
            (0.021, -0.002, 0.035),
            (0.025, 0.009, 0.037),
            (0.026, 0.014, 0.039),
            (0.023, 0.018, 0.036),
            (0.025, 0.029, 0.036),
            (0.022, 0.038, 0.033),
            (0.017, 0.038, 0.029),
            (0.018, 0.013, 0.029),
        ]
        rings = []
        for r, y, width in profile:
            rings.append(
                [
                    (
                        cos(tau * i / 10) * r + 0.003 * sin(i),
                        y + 0.005 * sin(i + 1),
                        sin(tau * i / 10) * width + 0.003 * sin(i * 2),
                    )
                    for i in range(10)
                ]
            )
        polygons = [rings[0]]
        for a, b in itertools.pairwise(rings):
            polygons.extend(connect(a, b))
        faces(p, ZINC, polygons + [rings[-1][::-1]])


@scatter((0.098, 0.143, 0.098))
def open_glass_jar(p, rng):
    glass = "pbr_glass_clear"
    bowl(
        p,
        glass,
        [
            (0.041, 0),
            (0.049, 0.009),
            (0.049, 0.105),
            (0.042, 0.118),
            (0.042, 0.142),
            (0.035, 0.143),
            (0.035, 0.12),
            (0.043, 0.101),
            (0.043, 0.009),
        ],
        12,
    )
    rim = ring(0, 0.129, 0, 0.042, 14)
    sweep(p, glass, rim, 0.002, 6, closed=True)
    sweep(p, glass, ring(0, 0.137, 0, 0.042, 14), 0.002, 6, closed=True)


@scatter((0.33, 0.086, 0.19))
def broken_glass_bottle(p, rng):
    with p.at((0.092, 0.034, 0.043), (0, -12, 88)):
        bowl(
            p,
            GREEN_GLASS,
            [
                (0.031, 0),
                (0.036, 0.007),
                (0.037, 0.042),
                (0.027, 0.062),
                (0.027, 0.051),
                (0.029, 0.014),
                (0.024, 0.009),
            ],
            10,
        )
    with p.at((-0.061, 0.023, -0.054), (0, -39, 82)):
        bowl(
            p,
            GREEN_GLASS,
            [
                (0.034, 0),
                (0.034, 0.015),
                (0.018, 0.038),
                (0.016, 0.075),
                (0.020, 0.080),
                (0.019, 0.088),
                (0.013, 0.088),
                (0.011, 0.044),
                (0.025, 0.010),
            ],
            10,
        )
    for x, z in [(-0.166, 0.01), (0.012, 0.07), (0.020, -0.084), (-0.03, -0.028)]:
        chip(p, rng, GREEN_GLASS, (x, 0, z), (0.058, 0.008, 0.044), count=3)


@scatter((0.18, 0.30, 0.097))
def empty_detergent_bottle(p, rng):
    p.box(WHITE, (-0.028, 0.099, 0), (0.119, 0.198, 0.096), 0.019)
    p.box(WHITE, (0.015, 0.188, 0), (0.143, 0.036, 0.088), 0.012, rot=(0, 0, -9))
    sweep(
        p,
        WHITE,
        [(0.044, 0.054, 0), (0.078, 0.078, 0), (0.082, 0.155, 0), (0.066, 0.200, 0), (0.019, 0.206, 0)],
        0.012,
        8,
    )
    p.tube(WHITE, (-0.043, 0.201, 0), (-0.043, 0.251, 0), 0.024, 0.019, sides=8, ch=0.004)
    p.tube(BLUE, (-0.043, 0.241, 0), (-0.043, 0.275, 0), 0.024, sides=12, ch=0.005)
    p.box(BLUE, (-0.028, 0.103, 0.049), (0.079, 0.086, 0.002), 0.001)


@scatter((0.76, 0.28, 0.51), "medium")
def torn_refuse_sack(p, rng):
    lower = ring(-0.135, 0.004, 0, 0.17, 10)
    upper = [
        (x + 0.025 * rng.random(), 0.14 + rng.uniform(-0.047, 0.083), z)
        for x, _, z in ring(-0.13, 0, 0, 0.24, 10)
    ]
    neck = [(x, 0.267 - rng.uniform(0, 0.04), z) for x, _, z in ring(-0.245, 0, -0.069, 0.055, 10)]
    faces(p, BLACK, [lower] + connect(lower, upper) + connect(upper, neck) + [neck[::-1]])
    scrap(p, BLACK, (0.005, 0.008, 0.01), 0.43, 0.36, 0.18, -0.41)
    for x, z, w, d, yaw in [
        (0.10, 0.12, 0.21, 0.17, 0.61),
        (0.28, 0.02, 0.19, 0.23, -0.45),
        (0.20, -0.17, 0.26, 0.14, 1.23),
    ]:
        scrap(p, BOARD, (x, 0, z), w, d, 0.061, yaw)
    chip(p, rng, BOARD, (0.11, 0, -0.035), (0.26, 0.07, 0.17), bevel=0.018)


@scatter((0.44, 0.085, 0.33))
def folded_burlap_sack(p, rng):
    fabric = "pbr_fabric_tan"
    p.box(fabric, (0, 0.026, 0), (0.43, 0.052, 0.31), 0.019)
    p.box(fabric, (-0.073, 0.057, -0.005), (0.265, 0.051, 0.287), 0.018, (1, 4, 2))
    scrap(p, fabric, (0.085, 0.037, 0.015), 0.29, 0.28, 0.034, -0.13)
    p.box(fabric, (-0.137, 0.076, 0), (0.015, 0.010, 0.248), 0.003)


@scatter((0.46, 0.093, 0.36))
def damaged_foam_insert(p, rng):
    p.shell(WHITE, WHITE, (-0.073, 0.042, 0), (0.312, 0.084, 0.35), "+y", 0.034, ch=0.005)
    for z in (-0.098, 0.08):
        p.box(WHITE, (-0.099, 0.022, z), (0.218, 0.044, 0.051), 0.007)
    for i in range(4):
        chip(
            p, rng, WHITE, (0.12 + 0.04 * i, 0, -0.105 + 0.063 * i), (0.10, 0.036, 0.093), count=5, bevel=0.005
        )


@scatter((0.57, 0.258, 0.40), "medium")
def broken_produce_crate(p, rng):
    for z in (-0.131, 0, 0.131):
        p.box(WOOD, (0, 0.014, z), (0.54, 0.027, 0.098), 0.005)
    for x in (-0.25, 0.25):
        for z in (-0.16, 0.16):
            p.box(WOOD, (x, 0.129, z), (0.037, 0.256, 0.037), 0.004)
    for y in (0.066, 0.141, 0.223):
        p.box(WOOD, (0, y, -0.177), (0.548, 0.053, 0.018), 0.005)
        for x in (-0.271, 0.271):
            p.box(WOOD, (x, y, 0), (0.021, 0.052, 0.36), 0.004)
    p.box(WOOD, (-0.149, 0.075, 0.174), (0.252, 0.051, 0.018), 0.004)
    prism(p, WOOD, [(0.02, 0, 0.20), (0.30, 0, 0.184), (0.15, 0.018, 0.226), (0.047, 0, 0.235)], 0.027)


@scatter((0.31, 0.057, 0.23))
def empty_egg_carton(p, rng):
    for row in (-1, 1):
        for i in range(6):
            with p.at(((i - 2.5) * 0.045, 0, 0.03 + row * 0.025)):
                bowl(p, BOARD, [(0.013, 0), (0.022, 0.027), (0.019, 0.031), (0.014, 0.013)], 5)
    p.shell(BOARD, BOARD, (0, 0.019, -0.060), (0.298, 0.038, 0.109), "+y", 0.009, ch=0.006)
    p.box(BOARD, (0, 0.034, -0.009), (0.29, 0.009, 0.027), 0.003)
    for x in (-0.087, 0, 0.087):
        p.tube(BOARD, (x, 0.019, 0.030), (x, 0.052, 0.030), 0.013, 0.004, sides=6)


@scatter((0.37, 0.084, 0.32))
def flattened_drink_carrier(p, rng):
    p.shell(BOARD, BOARD, (0, 0.024, 0.031), (0.254, 0.048, 0.19), "+y", 0.011, ch=0.007)
    for x in (-0.061, 0.061):
        for z in (-0.01, 0.073):
            with p.at((x, 0, z)):
                bowl(p, BOARD, [(0.024, 0.008), (0.054, 0.028), (0.05, 0.033), (0.029, 0.012)], 8)
    scrap(p, BOARD, (0.026, 0.023, -0.033), 0.35, 0.24, 0.055, 0.23)


@scatter((0.26, 0.023, 0.21))
def bottle_caps_and_pull_tabs(p, rng):
    for x, z, yaw in [(-0.094, 0.028, -6), (0.026, -0.070, 8), (0.109, 0.047, -19), (-0.025, 0.092, 4)]:
        with p.at((x, 0.002, z), (0, yaw, 12)):
            bowl(p, RED, [(0.013, 0.002), (0.015, 0.005), (0.0145, 0.013), (0.011, 0.012), (0.011, 0.005)], 7)
    for x, z in [(-0.034, -0.049), (0.058, 0.042), (0.071, -0.028)]:
        pts = [(x + 0.014 * cos(tau * i / 7), 0.003, z + 0.008 * sin(tau * i / 7)) for i in range(7)]
        sweep(p, ZINC, pts, 0.002, 4, closed=True)
        p.box(ZINC, (x, 0.0036, z), (0.003, 0.003, 0.015), 0.001)


@scatter((0.31, 0.056, 0.23))
def torn_shipping_envelope(p, rng):
    scrap(p, BOARD, (0, 0, 0), 0.34, 0.24, 0.044, 0.12)
    with p.at((-0.02, 0.016, -0.018), (5, -7, -7)):
        p.box(PAPER, (0, 0.006, 0), (0.142, 0.004, 0.084), 0.002)
    scrap(p, BOARD, (0.04, 0.025, -0.081), 0.25, 0.11, 0.031, 0.23)


@scatter((0.77, 0.29, 0.49), "medium")
def broken_polystyrene_cooler(p, rng):
    p.shell(WHITE, WHITE, (-0.10, 0.137, 0), (0.49, 0.274, 0.40), "+y", 0.036, ch=0.016)
    cut = [
        (0.04, 0.011, -0.185),
        (0.35, 0, -0.161),
        (0.411, 0.021, -0.032),
        (0.31, 0.041, 0.163),
        (0.095, 0.01, 0.145),
        (0.13, 0, 0.02),
    ]
    prism(p, WHITE, cut, 0.038, bevel=0.007)
    for x, z, w in [(-0.28, 0.22, 0.10), (0.32, 0.22, 0.17), (0.38, -0.21, 0.16)]:
        chip(p, rng, WHITE, (x, 0, z), (w, 0.054, 0.12), bevel=0.008)
