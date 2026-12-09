"""Loose construction debris and damage dressing."""

from math import cos, sin

from scatter_geometry import (
    BOARD,
    CONCRETE,
    GLASS,
    GYPSUM,
    PAPER,
    PLASTER,
    PLASTIC,
    RUBBER,
    RUST,
    SOIL,
    STEEL,
    WOOD,
    ZINC,
    chip,
    prism,
    scatter,
    scrap,
    sheet,
    sweep,
)

ASPHALT = "pbr_asphalt_dark"
BRICK = "pbr_brick_red"
TILE = "pbr_tile_teal"


@scatter((0.73, 0.047, 0.50), "medium")
def broken_drywall_chunks(p, rng):
    for x, z, w, d in [
        (-0.18, -0.10, 0.34, 0.25),
        (0.19, 0.05, 0.29, 0.30),
        (-0.13, 0.18, 0.21, 0.15),
        (0.30, -0.13, 0.11, 0.12),
        (0.04, 0.22, 0.09, 0.07),
        (-0.31, 0.08, 0.10, 0.10),
    ]:
        chip(p, rng, GYPSUM, (x, 0, z), (w, 0.015, d), PLASTER, bevel=0.003)
    with p.at((-0.15, 0.013, -0.095), (0, 23, 10)):
        chip(p, rng, GYPSUM, (0, 0.015, 0), (0.19, 0.014, 0.14), PLASTER)


@scatter((0.84, 0.25, 0.54), "medium", surface="concrete")
def concrete_rebar_rubble(p, rng):
    for x, z, w, h, d in [
        (-0.18, -0.09, 0.38, 0.19, 0.32),
        (0.18, 0.06, 0.32, 0.14, 0.39),
        (-0.24, 0.18, 0.24, 0.085, 0.20),
        (0.32, -0.17, 0.16, 0.06, 0.15),
    ]:
        chip(p, rng, CONCRETE, (x, 0, z), (w, h, d), bevel=0.025, rough=min(h * 0.46, 0.086))
    sweep(p, RUST, [(-0.19, 0.113, -0.09), (-0.33, 0.16, -0.095), (-0.42, 0.225, -0.055)], 0.007)
    sweep(p, RUST, [(0.18, 0.074, 0.10), (0.22, 0.139, 0.185), (0.19, 0.19, 0.273)], 0.006)


@scatter((0.62, 0.13, 0.46), "medium", surface="concrete")
def scattered_bricks(p, rng):
    for x, y, z, degrees in [
        (-0.19, 0.03, -0.12, -31),
        (0.05, 0.03, -0.10, 12),
        (0.19, 0.03, 0.09, -22),
        (-0.13, 0.03, 0.135, 51),
        (-0.17, 0.093, -0.115, 12),
    ]:
        p.box(BRICK, (x, y, z), (0.215, 0.06, 0.102), 0.006, (0, degrees, 0))
    chip(p, rng, BRICK, (0.04, 0, 0.23), (0.115, 0.043, 0.095), bevel=0.006)


@scatter((0.72, 0.030, 0.59), "medium", surface="concrete")
def broken_ceramic_tiles(p, rng):
    for x, z, w, d, yaw in [
        (-0.18, -0.12, 0.30, 0.27, 9),
        (0.16, -0.14, 0.29, 0.22, -14),
        (0.17, 0.16, 0.29, 0.25, -9),
        (-0.17, 0.17, 0.24, 0.22, 37),
        (-0.06, 0.015, 0.10, 0.13, 24),
        (0.34, -0.06, 0.09, 0.06, 0),
    ]:
        with p.at((x, 0, z), (0, yaw, 0)):
            prism(
                p,
                GYPSUM,
                [
                    (-w / 2, 0, -d / 2),
                    (w / 2, 0, -d / 2),
                    (w / 2, 0, d * 0.15),
                    (w * 0.04, 0, d / 2),
                    (-w * 0.4, 0, d * 0.1),
                ],
                0.009,
                TILE,
            )
    with p.at((0.14, 0.016, 0.14), (0, -5, 4)):
        chip(p, rng, GYPSUM, (0, 0.004, 0), (0.13, 0.009, 0.1), TILE, count=3)


@scatter((0.91, 0.06, 0.59), "medium")
def splintered_boards(p, rng):
    for x, y, z, length, w, h, yaw, roll in [
        (-0.05, 0, -0.16, 0.82, 0.115, 0.025, -11, 0),
        (0.055, 0, 0.16, 0.67, 0.105, 0.022, 19, 0),
        (-0.065, 0.027, -0.03, 0.53, 0.095, 0.018, 48, 4),
        (0.345, 0, 0.19, 0.17, 0.025, 0.010, -8, 0),
    ]:
        with p.at((x, y, z), (0, yaw, roll)):
            # Stepped tips extend the straight grain into separate splinters.
            prism(
                p,
                WOOD,
                [
                    (-length / 2, 0, -w / 2),
                    (0.31 * length, 0, -w / 2),
                    (0.5 * length, 0, -w * 0.31),
                    (0.32 * length, 0, -w * 0.19),
                    (0.44 * length, 0, w * 0.25),
                    (0.23 * length, 0, w / 2),
                    (-length / 2, 0, w / 2),
                ],
                h,
            )


@scatter((0.74, 0.055, 0.55), "medium")
def torn_roofing_felt(p, rng):
    for x, z, w, d, angle in [
        (-0.15, -0.12, 0.45, 0.18, 0.22),
        (0.13, 0.13, 0.48, 0.23, -0.45),
        (-0.24, 0.16, 0.31, 0.16, -0.7),
        (0.23, -0.15, 0.27, 0.17, 0.5),
    ]:
        scrap(p, ASPHALT, (x, 0, z), w, d, rng.uniform(0.025, 0.055), angle)


@scatter((0.78, 0.060, 0.56), "medium", surface="metal")
def bent_corrugated_offcuts(p, rng):
    for x, z, w, d, yaw in [(-0.13, -0.055, 0.48, 0.37, 17), (0.18, 0.11, 0.35, 0.27, -19)]:
        with p.at((x, 0, z), (0, yaw, 0)):
            points = []
            for i in range(13):
                x1 = w * (i / 12 - 0.5)
                y = (0.016 if i % 4 in (1, 2) else 0) + 0.057 * abs(2 * i / 12 - 1) ** 3
                points.extend([(x1, y, -d / 2), (x1, y * 0.58, d / 2 - rng.uniform(0, 0.061))])
            triangles = [(2 * i, 2 * i + 1, 2 * i + 2) for i in range(12)]
            triangles += [(2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(12)]
            sheet(p, ZINC, points, triangles)


@scatter((1.02, 0.064, 0.80), "medium")
def shattered_window_frame(p, rng):
    for x in (-0.43, 0.43):
        p.box(WOOD, (x, 0.025, 0), (0.044, 0.05, 0.66), 0.004)
    for z in (-0.31, 0.31):
        p.box(WOOD, (0, 0.026, z), (0.82, 0.042, 0.046), 0.004)
    for i in range(18):
        x = rng.uniform(-0.45, 0.45)
        z = rng.uniform(-0.37, 0.37)
        chip(
            p,
            rng,
            GLASS,
            (x, rng.choice((0.003, 0.003, 0.017)), z),
            (rng.uniform(0.044, 0.16), 0.004, rng.uniform(0.04, 0.13)),
            count=3,
        )
    prism(p, GLASS, [(-0.39, 0.028, -0.286), (-0.13, 0.028, -0.286), (-0.31, 0.057, -0.13)], 0.004)
    prism(p, GLASS, [(0.41, 0.028, 0.285), (0.24, 0.038, 0.178), (0.41, 0.04, 0.087)], 0.004)


@scatter((1.02, 0.061, 0.71), "medium")
def fallen_ceiling_panels(p, rng):
    for x, z, w, d, yaw in [
        (-0.22, -0.12, 0.49, 0.48, -13),
        (0.21, 0.06, 0.50, 0.47, 12),
        (-0.24, 0.24, 0.30, 0.23, 27),
        (0.30, -0.27, 0.23, 0.17, 17),
    ]:
        with p.at((x, 0, z), (0, yaw, 0)):
            prism(
                p,
                GYPSUM,
                [
                    (-w / 2, 0, -d / 2),
                    (w / 2, 0, -d / 2),
                    (w / 2, 0, d / 2),
                    (-0.13 * w, 0.04, d * 0.4),
                    (-w / 2, 0, d * 0.15),
                ],
                0.021,
                PLASTER,
            )


@scatter((1.28, 0.10, 0.81), "medium", surface="metal")
def fallen_ceiling_grid(p, rng):
    for z, yaw in [(-0.33, -4), (0.24, 9)]:
        p.box(ZINC, (0, 0.008, z), (1.19, 0.014, 0.027), rot=(0, yaw, 0))
        p.box(ZINC, (0, 0.022, z), (1.19, 0.015, 0.010), rot=(0, yaw, 0))
    for x in (-0.55, -0.04, 0.52):
        p.box(ZINC, (x, 0.029, -0.045), (0.026, 0.012, 0.65), rot=(3, x * 10, 0))
    sweep(p, STEEL, [(0.51, 0.02, 0.23), (0.60, 0.066, 0.29), (0.63, 0.083, 0.36)], 0.005)


@scatter((1.35, 0.053, 0.31), "medium")
def plaster_dust_wall_drift(p, rng):
    chip(p, rng, GYPSUM, (0, 0, -0.08), (1.53, 0.015, 0.29), count=12, bevel=0.005)
    for i in range(24):
        chip(
            p,
            rng,
            GYPSUM,
            (rng.uniform(-0.65, 0.65), 0, rng.uniform(-0.14, 0.13)),
            (rng.uniform(0.027, 0.12), rng.uniform(0.01, 0.053), rng.uniform(0.023, 0.075)),
        )


@scatter((1.09, 0.11, 0.79), "medium", surface="concrete")
def cracked_paving_slabs(p, rng):
    for x, z, w, d, yaw in [
        (-0.25, -0.1, 0.46, 0.55, 4),
        (0.24, -0.064, 0.48, 0.56, -5),
        (0.13, 0.28, 0.39, 0.21, -14),
    ]:
        with p.at((x, 0, z), (0, yaw, 0)):
            prism(
                p,
                CONCRETE,
                [
                    (-w / 2, 0, -d / 2),
                    (w / 2, 0, -d / 2),
                    (w * 0.46, 0, d * 0.20),
                    (w * 0.1, 0, d * 0.08),
                    (w * 0.02, 0, d / 2),
                    (-w / 2, 0, d / 2),
                ],
                0.066,
                bevel=0.008,
            )
    chip(p, rng, CONCRETE, (-0.15, 0, 0.29), (0.22, 0.105, 0.18), bevel=0.012)


@scatter((0.88, 0.12, 0.58), "medium", surface="concrete")
def broken_asphalt_edge(p, rng):
    prism(
        p,
        CONCRETE,
        [
            (-0.44, 0, -0.16),
            (0.22, 0, -0.18),
            (0.35, 0, -0.05),
            (0.22, 0, 0.07),
            (-0.09, 0, 0.055),
            (-0.29, 0, 0.17),
            (-0.43, 0, 0.09),
        ],
        0.105,
        ASPHALT,
        bevel=0.01,
    )
    for x, z in [(-0.27, 0.22), (-0.12, 0.18), (0.19, 0.19), (0.36, 0.13), (0.39, -0.17)]:
        chip(p, rng, ASPHALT, (x, 0.003, z), (0.14, 0.04, 0.11), bevel=0.008)


@scatter((0.39, 0.035, 0.31))
def tangled_wire_scraps(p, rng):
    for i in range(3):
        points = [
            (
                0.036 * i + (0.145 - 0.019 * i) * cos(j * 0.46),
                0.008 + 0.004 * i + 0.017 * sin(j * 0.34) ** 2,
                0.025 * i + 0.12 * sin(j * 0.46),
            )
            for j in range(16)
        ]
        points.extend([(0.13 + 0.05 * i, 0.013, 0.13), (0.12 + 0.05 * i, 0.005, 0.17)])
        sweep(p, RUBBER, points, 0.004, 5)
        x, y, z = points[-1]
        p.tube(ZINC, (x, y, z), (x + 0.018, y, z + 0.013), 0.0018, sides=5)


@scatter((0.69, 0.059, 0.49), "medium")
def broken_plastic_panels(p, rng):
    for x, z, w, d, yaw in [(-0.12, -0.08, 0.42, 0.32, -23), (0.18, 0.092, 0.36, 0.30, 19)]:
        with p.at((x, 0, z), (0, yaw, 0)):
            prism(
                p,
                PLASTIC,
                [
                    (-w / 2, 0, -d / 2),
                    (w / 2, 0, -d / 2),
                    (w * 0.35, 0.027, d / 2),
                    (-w * 0.24, 0, d * 0.4),
                    (-w / 2, 0, -d * 0.05),
                ],
                0.012,
                bevel=0.003,
            )
            for xx in (-0.09, 0.02, 0.11):
                p.box(PLASTIC, (xx, 0.03, -0.034), (0.013, 0.051, 0.13), 0.004)


@scatter((0.59, 0.075, 0.38), "medium", surface="metal")
def crushed_cans_in_dirt(p, rng):
    chip(p, rng, SOIL, (0, 0, 0), (0.67, 0.022, 0.44), count=12, bevel=0.009)
    for x, z, yaw in [(-0.16, -0.03, 24), (0.035, 0.082, -32), (0.20, -0.057, 8)]:
        with p.at((x, 0.023, z), (0, yaw, 0)):
            prism(
                p,
                ZINC,
                [
                    (-0.06, 0, -0.027),
                    (0.052, 0, -0.034),
                    (0.062, 0.011, 0.02),
                    (0.011, 0.003, 0.036),
                    (-0.059, 0.005, 0.019),
                ],
                0.023,
                bevel=0.006,
            )
            p.tube(ZINC, (0.047, 0.023, 0.003), (0.063, 0.023, 0.003), 0.028, sides=8)


@scatter((0.86, 0.092, 0.62), "medium")
def torn_cardboard_packaging(p, rng):
    scrap(p, BOARD, (-0.08, 0, -0.02), 0.63, 0.46, 0.071, -0.22)
    scrap(p, BOARD, (0.22, 0, 0.16), 0.45, 0.29, 0.086, 0.59)
    scrap(p, BOARD, (-0.27, 0, 0.04), 0.25, 0.22, 0.027, 0.5)
    with p.at((-0.031, 0.024, -0.054), (0, -11, 0)):
        p.box(PAPER, (0, 0.013, 0), (0.12, 0.006, 0.073), 0.002, rot=(8, 0, 0))


@scatter((0.72, 0.083, 0.43), "medium")
def papers_caught_against_obstacles(p, rng):
    for x, z, direction in [
        (-0.24, 0.02, 1.25),
        (-0.088, -0.07, -0.17),
        (0.10, -0.055, 0.22),
        (0.27, 0.09, -0.4),
        (-0.13, 0.12, 0.79),
        (0.11, 0.071, -0.58),
    ]:
        scrap(p, PAPER, (x, 0, z), 0.21, 0.285, rng.uniform(0.046, 0.087), direction)


@scatter((0.92, 0.16, 0.65), "medium")
def burned_debris_pile(p, rng):
    ash = "pbr_soil_dark"
    char = "pbr_wood_char"
    chip(p, rng, ash, (0, 0, 0), (1.00, 0.045, 0.74), count=10, bevel=0.014)
    for i in range(15):
        x, z = rng.uniform(-0.33, 0.33), rng.uniform(-0.235, 0.235)
        p.box(
            char,
            (x, 0.059, z),
            (rng.uniform(0.12, 0.27), 0.065, rng.uniform(0.028, 0.065)),
            0.010,
            (0, rng.uniform(0, 180), rng.uniform(-15, 15)),
        )
    chip(p, rng, char, (0.035, 0.061, 0.022), (0.24, 0.076, 0.21), bevel=0.018)
    with p.at((0, 0.028, 0.01), (0, 28, 7)):
        p.box(char, (0, 0.049, 0), (0.53, 0.054, 0.065), 0.012)


@scatter((1.54, 0.29, 0.81), "medium", surface="concrete")
def damaged_wall_rubble_spill(p, rng):
    for i in range(23):
        x = rng.uniform(-0.71, 0.71)
        z = rng.uniform(-0.32, 0.39)
        h = rng.uniform(0.046, 0.14) if z < 0.06 else rng.uniform(0.02, 0.064)
        chip(p, rng, CONCRETE, (x, 0, z), (rng.uniform(0.13, 0.32), h, rng.uniform(0.1, 0.24)), bevel=0.01)
    for x, z, h in [(-0.32, -0.19, 0.23), (0.07, -0.23, 0.29), (0.42, -0.20, 0.18)]:
        chip(p, rng, BRICK, (x, 0.003, z), (0.29, h, 0.28), bevel=0.02, rough=0.034)
