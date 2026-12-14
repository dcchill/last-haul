"""Observed surface breaks. Each side has a separate art pass. No mechanical interiors."""

from math import cos, sin, tau

from pilot import CENTER, DARK, LEFT, RIGHT, RUB, STEEL, WOOD, lower


def oval(m, name, x, y, radius, start, end, finish, n=16):
    """A dark foot and softly turned outer lip on a shallow surface mark."""
    side = RIGHT if start > 0 else LEFT
    rings = []
    for depth, ratio in [(start, 0.96), (0.25 * start + 0.75 * end, 1), (end, 0.78)]:
        rings.append(
            [
                (x + radius * ratio * cos(i * tau / n), y + radius * ratio * sin(i * tau / n), depth)
                for i in range(n)
            ]
        )
    m.rings(name, rings, finish, **side)


def inset(m, name, x, y, w, h, r, depth, finish, **options):
    ring = []
    for i, (a, b) in enumerate(
        [(x + w - r, y + h - r), (x + r, y + h - r), (x + r, y + r), (x + w - r, y + r)]
    ):
        for k in range(5):
            angle = (i + k / 4) * tau / 4
            ring.append((a + r * cos(angle), b + r * sin(angle)))
    m.panel(name, ring, *depth, finish, **options)


def profile_relief(m):
    m.route("Body_Geometry")
    inset(m, "left_reveal", 684, 105, 150, 37, 9, (-31.4, -29), RUB, **LEFT)
    inset(m, "left_shadow", 686, 107, 146, 33, 7, (-32, -30), DARK, **LEFT)
    inset(m, "left_field", 690, 112, 139, 25, 5, (-32.55, -31), STEEL, **LEFT)
    for i, (u, v, r) in enumerate(
        [(896, 140, 8.4), (923, 134, 8), (995, 146, 8), (1038, 110, 5.2), (1143, 112, 4.6)]
    ):
        oval(m, f"left_halo_{i}", u, v, r + 1, -29, -31.3, DARK)
        oval(m, f"left_dot_{i}", u, v, r, -30, -33.8, RUB, 20)
    oval(m, "left_lower_detail", 901, 188, 5.2, -16, -19, DARK)
    oval(m, "left_lower_center", 901, 188, 2, -18, -19.4, RUB, 12)
    # Refer to the museum view for the sweep and fields on the opposite side.
    inset(m, "right_rim", 683, 106, 150, 34, 8, (29, 31.2), DARK, **RIGHT)
    inset(m, "right_field", 688, 110, 141, 27, 6, (30.5, 32), STEEL, **RIGHT)
    m.panel(
        "right_fan",
        [
            (1043, 111),
            (1038, 96),
            (1001, 94),
            (870, 85),
            (850, 90),
            (848, 105),
            (889, 108),
            (1003, 126),
            (1030, 126),
        ],
        29,
        33.2,
        STEEL,
        edge=1.9,
        **RIGHT,
    )
    m.stroke("right_glint", [(869, 102), (941, 112), (1018, 124)], 1.65, 33.4, RUB, n=10, **RIGHT)
    oval(m, "right_round_shadow", 1027, 110, 11, 32, 34, DARK, 22)
    oval(m, "right_round_edge", 1027, 110, 8.4, 33, 36, RUB, 24)
    for i, (u, v) in enumerate([(879, 132), (899, 141), (994, 146), (1134, 112)]):
        oval(m, f"right_mark_{i}", u, v, 4, 29, 31.9, STEEL)
    m.route("F_dustcover")
    m.band(
        "low_roll",
        [(682, 92, 96, 31), (701, 90, 98, 33), (1145, 90, 98, 33), (1154, 93, 97, 30)],
        DARK,
        n=20,
        power=0.42,
    )
    m.band(
        "left_rolled_edge",
        [
            (711, 55, 57, 1, -26),
            (720, 53, 59, 2.1, -29),
            (1091, 53, 59, 2.1, -29),
            (1102, 54, 59, 2, -28),
            (1112, 55, 59, 1, -23),
        ],
        STEEL,
        n=16,
        **LEFT,
    )
    inset(m, "right_long_shadow", 713, 55, 238, 31, 6, (24, 30.8), DARK, **RIGHT)
    m.panel(
        "right_break",
        [(713, 56), (719, 52), (848, 52), (853, 61), (851, 74), (723, 74)],
        27,
        31.5,
        RUB,
        edge=1.7,
        **RIGHT,
    )
    m.band(
        "right_upper_line",
        [(799, 48, 50, 1, 26), (805, 47, 52, 2, 28), (1091, 47, 52, 2, 28), (1108, 48, 51, 1, 23)],
        STEEL,
        n=16,
        **RIGHT,
    )
    m.route("ChargingHandle_Geometry")
    m.band(
        "right_tab_root",
        [(691, 52, 61, 3, 27), (694, 43, 67, 5, 29), (704, 43, 69, 5, 29), (711, 58, 66, 4, 28)],
        STEEL,
        power=0.53,
        n=20,
        **RIGHT,
    )


def curved_relief(m):
    m.route("Magazine_Geometry")
    # The primary has narrow shadow lines. The opposite photo supports a much quieter field.
    for i, t in enumerate((0.09, 0.266, 0.405, 0.544, 0.683, 0.862)):
        points = [lower(0.055 + j * 0.844 / 20, t) for j in range(21)]
        m.stroke(
            f"left_flute_{i}",
            points,
            5.0 if i in (0, 5) else 4.1,
            -21 if i in (0, 5) else -22.5,
            STEEL if i in (0, 5) else DARK,
            n=14,
            width=3.7,
            **LEFT,
        )
    for i, t in enumerate((0.09, 0.86)):
        m.stroke(
            f"right_flute_{i}",
            [lower(0.03 + j * 0.90 / 20, t) for j in range(21)],
            5.3,
            20.5,
            STEEL,
            n=14,
            width=4,
            **RIGHT,
        )
    for name, times, widths, mat in [
        ("dark_border", [0.947, 0.958, 0.98, 0.994], [22.5, 25.6, 25.6, 23], DARK),
        ("turned_edge", [0.985, 0.990, 0.997, 1], [24.5, 26, 26, 23], STEEL),
    ]:
        m.sweep(
            name,
            [(*lower(t, 0), *lower(t, 1), r) for t, r in zip(times, widths)],
            mat,
            n=24,
            power=0.27,
            **CENTER,
        )
    m.stroke(
        "left_arc_trim",
        [lower(0.917, t) for t in (0.04, 0.25, 0.75, 0.96)],
        4.4,
        -22,
        STEEL,
        n=16,
        width=4,
        **LEFT,
    )
    m.stroke(
        "right_arc_trim",
        [lower(0.93, t) for t in (0.04, 0.22, 0.8, 0.96)],
        3.3,
        22,
        DARK,
        n=16,
        width=3.6,
        **RIGHT,
    )
    for i, k in enumerate((0.37, 0.515, 0.655)):
        oval(m, f"top_mark_{i}", *lower(0.042, k), 3.4, -22, -24.6, STEEL, 12)


def upper_relief(m):
    m.route("Body_Geometry")
    m.band(
        "high_ribbon",
        [(611, 11, 22, 13), (636, 11, 22, 17), (694, 12, 22, 17), (722, 11, 16, 17)],
        STEEL,
        n=24,
        power=0.3,
    )
    for label, depth, side in [("near", -17, LEFT), ("far", 17, RIGHT)]:
        m.sweep(
            "ridge_" + label,
            [
                (614, 11, 611, 21, 4, depth),
                (632, 5, 632, 21, 5, depth),
                (669, 8, 669, 20, 5, depth),
                (700, 9, 700, 22, 5, depth),
                (714, 9, 714, 18, 5, depth),
                (719, 3, 719, 17, 5, depth),
                (724, 3, 724, 12, 4, depth),
            ],
            STEEL,
            power=0.43,
            n=20,
            **side,
        )
    oval(m, "near_top_inner", 608, 20, 7, -25, -28.6, DARK)
    oval(m, "near_top_dot", 608, 20, 4.6, -28, -29.5, RUB)
    oval(m, "near_upper_lip", 695, 14, 9.5, -21, -27, STEEL, 24)
    oval(m, "near_upper_catch", 695, 14, 6, -26, -29, RUB, 20)
    oval(m, "far_upper_lip", 690, 14, 9, 20, 26, DARK, 24)
    oval(m, "far_upper_catch", 690, 14, 5, 25, 28, STEEL, 20)
    m.band(
        "forward_cuff",
        [(181, 84, 107, 13), (191, 78, 114, 17), (244, 77, 115, 19), (255, 80, 111, 16)],
        RUB,
        n=24,
        power=0.7,
    )
    m.band(
        "front_break",
        [(244, 34, 64, 15), (255, 31, 65, 18), (283, 32, 65, 18), (290, 34, 63, 16)],
        DARK,
        n=24,
    )
    m.band(
        "small_wrap",
        [(354, 80, 111, 14), (364, 73, 117, 18), (383, 72, 117, 19), (390, 78, 110, 16)],
        STEEL,
        power=0.53,
        n=20,
    )
    oval(m, "small_wrap_dot", 371, 82, 6, -15, -21, DARK, 18)
    m.stroke(
        "small_strip", [(291, 42), (302, 42), (370, 42), (380, 45)], 4.4, -14, RUB, n=12, width=3, **LEFT
    )
    for i in range(5):
        oval(m, f"small_break_{i}", 306 + i * 14, 40, 3.9, -15, -17.6, DARK, 12)
    m.route("F_muzzle")
    m.panel(
        "high_foot",
        [(22, 74), (28, 64), (64, 64), (83, 76), (78, 105), (58, 119), (48, 124), (36, 124), (26, 113)],
        -15,
        15,
        STEEL,
        edge=2,
        **CENTER,
    )
    m.panel(
        "crest_edge",
        [(27, 68), (28, 19), (54, 18), (67, 50), (41, 50), (37, 55), (37, 65), (41, 69)],
        -16,
        16,
        STEEL,
        edge=1.5,
        **CENTER,
    )
    m.panel("crest_slope", [(53, 22), (81, 75), (70, 73), (63, 53)], -13, 13, STEEL, edge=1.3, **CENTER)
    oval(m, "crest_shadow", 43, 32, 10.4, -15, -17.2, DARK, 24)
    oval(m, "crest_lip", 43, 32, 8.4, -16, -18, RUB, 24)
    oval(m, "crest_field", 43, 32, 6, -17, -18.3, STEEL, 20)
    m.band(
        "end_lip",
        [(1, 82, 105, 11), (4, 78, 108, 15), (9, 78, 108, 15), (12, 79, 107, 14)],
        RUB,
        n=24,
        **CENTER,
    )
    m.band("end_shadow", [(0, 85, 101, 8), (2, 85, 101, 8)], DARK, n=24, **CENTER)


def refine(m):
    profile_relief(m)
    curved_relief(m)
    upper_relief(m)
    # Broken dark seam and distinct rolled boundaries in the nearest warm-to-cool transition.
    m.route("F_handguard", "LowerHandguard")
    for i, (a, b) in enumerate(((396, 424), (469, 517), (561, 591))):
        m.band(
            f"amber_step_{i}",
            [(a, 69, 78, 21), (a + 5, 64, 79, 24), (b - 5, 64, 79, 24), (b, 70, 78, 21)],
            WOOD,
            n=28,
            power=0.53,
        )
    m.route("F_handguard", "Upper handguard rear trim")
    m.band(
        "joint_shadow",
        [(580, 18, 70, 25), (585, 16, 70, 27.5), (591, 17, 70, 26), (594, 23, 66, 22)],
        STEEL,
        n=28,
        power=0.65,
    )
    m.route("F_handguard", "Front furniture band")
    m.band(
        "pale_seam",
        [(662, 74, 148, 31), (664, 74, 150, 33.7), (667, 74, 148, 33.5), (669, 76, 146, 32)],
        STEEL,
        n=24,
        power=0.46,
    )
    m.route("F_dustcover")
    m.band(
        "top_shadow_seam",
        [(708, 30, 71, 24), (711, 25, 73, 28), (715, 25, 73, 28), (718, 26, 71, 27)],
        DARK,
        n=32,
        power=0.66,
    )
    m.band(
        "back_fold",
        [(1116, 57, 96, 23), (1123, 55, 96, 26), (1147, 79, 96, 24), (1154, 88, 95, 18)],
        STEEL,
        n=28,
        power=0.56,
    )
    m.route("Body_Geometry")
    m.band(
        "upper_lower_line",
        [(593, 27, 70, 23), (597, 23, 71, 27), (601, 23, 71, 27), (603, 25, 69, 25)],
        DARK,
        n=28,
        power=0.48,
    )
    m.route("F_stock", "Buttplate")
    m.sweep(
        "back_lip",
        [(1576, 139, 1544, 335, 32.5), (1581, 140, 1549, 338, 33.6), (1586, 142, 1554, 337, 32.8)],
        STEEL,
        n=24,
        power=0.5,
    )
    m.route("F_stock", "Stock")
    m.panel(
        "loop_field",
        [(1219, 149), (1233, 132), (1273, 142), (1286, 152), (1281, 163), (1271, 167), (1230, 158)],
        -31.4,
        -24,
        DARK,
        edge=2,
        **LEFT,
    )
    oval(m, "loop_dot", 1270, 153, 7, -30, -34, RUB, 18)
    m.stroke(
        "loop",
        [
            (1246, 159),
            (1232, 177),
            (1226, 181),
            (1219, 181),
            (1213, 176),
            (1211, 170),
            (1213, 161),
            (1236, 122),
            (1242, 117),
            (1249, 116),
            (1255, 119),
            (1257, 125),
            (1254, 134),
            (1249, 144),
        ],
        3,
        -32.1,
        STEEL,
        n=16,
        **LEFT,
    )
    m.panel("loop_clasp", [(1240, 135), (1259, 140), (1253, 164), (1231, 158)], -35, -30, RUB, edge=2, **LEFT)
    oval(m, "loop_center", 1233, 145, 5.4, -31, -35.2, STEEL, 16)
