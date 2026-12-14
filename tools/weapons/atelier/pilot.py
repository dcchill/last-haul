"""Original AK-47 cosmetic study. Coordinates are marks on the local 1600 px photo board."""

from forms import ASYMMETRIC, PARTIAL, SYMMETRIC, Forms

STEEL = "Blued steel"
DARK = "Recessed charcoal steel"
RUB = "Rubbed blued steel"
WOOD = "Reddish lacquered hardwood"
RESIN = "Mottled brown Bakelite"
CENTER = {"kind": SYMMETRIC, "approve": True}
RIGHT = {"kind": ASYMMETRIC, "side": "right"}
LEFT = {"kind": ASYMMETRIC, "side": "left"}


class Board:
    """Map art to the existing game bounds. Hidden depth is a visual approximation."""

    def __init__(self, interface):
        self.lo = interface["bounds_min"]
        self.hi = interface["bounds_max"]
        self.unit = (self.hi[2] - self.lo[2]) / 1600
        self.left_limit = -self.lo[0] / self.unit
        self.right_limit = self.hi[0] / self.unit

    def __call__(self, u, v, w):
        return (self.unit * w, -self.lo[2] - u * self.unit, self.hi[1] - v * (self.hi[1] - self.lo[1]) / 464)


def lower(t, k):
    # Two independent curved outlines and intermediate strips in the photograph.
    def cubic(points):
        return sum(
            a * b for a, b in zip(points, ((1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t**3))
        )

    a = (cubic([765, 751, 690, 617]), cubic([142, 245, 327, 371]))
    b = (cubic([883, 859, 781, 674]), cubic([146, 284, 396, 464]))
    return tuple(x + (y - x) * k for x, y in zip(a, b))


def build(interface, detail=False):
    m = Forms(Board(interface), detail)
    n = 36 if detail else 12
    m.route("F_stock", "Stock")
    m.sweep(
        "amber_back",
        [
            (1183, 94, 1170, 164, 25),
            (1195, 93, 1179, 168, 29),
            (1240, 104, 1230, 190, 30),
            (1284, 110, 1274, 209, 30),
            (1298, 110, 1289, 216, 29),
            (1310, 106, 1303, 223, 30),
            (1325, 99, 1319, 230, 31),
            (1335, 98, 1330, 235, 32),
            (1395, 108, 1391, 263, 33),
            (1510, 128, 1504, 315, 34),
            (1584, 141, 1550, 338, 33),
            (1590, 144, 1557, 336, 31),
        ],
        WOOD,
        power=0.59,
        n=n,
    )
    m.panel("dark_join", [(1150, 86), (1192, 93), (1178, 169), (1130, 159)], -28, 28, STEEL, edge=3, **CENTER)
    m.route("F_stock", "Buttplate")
    m.sweep(
        "back_edge",
        [
            (1580, 140, 1548, 337, 32),
            (1590, 142, 1557, 337, 33),
            (1597, 147, 1564, 332, 29),
            (1600, 154, 1567, 325, 25),
        ],
        DARK,
        power=0.52,
        n=n,
    )
    m.route("F_grip")
    m.sweep(
        "lower_amber",
        [
            (1020, 175, 1130, 169, 24),
            (1017, 191, 1127, 185, 27),
            (1022, 205, 1123, 204, 28),
            (1036, 219, 1125, 223, 28),
            (1047, 241, 1136, 248, 27),
            (1062, 275, 1151, 285, 25),
            (1076, 309, 1161, 313, 27),
            (1083, 337, 1157, 328, 29),
            (1087, 348, 1149, 340, 27),
            (1092, 351, 1134, 349, 21),
        ],
        RESIN,
        n=n,
        power=0.55,
    )
    m.band(
        "lower_amber_lip",
        [(1018, 161, 180, 22), (1023, 158, 181, 29), (1126, 161, 178, 29), (1130, 164, 174, 23)],
        DARK,
        n=n,
        power=0.34,
    )
    m.route("Magazine_Geometry")
    # The detailed rim closes the bottom. Keep its facing plane distinct after Godot quantization.
    extent = 0.974 if detail else 1
    m.sweep(
        "lower_arc",
        [
            (*lower(extent * i / steps, 0), *lower(extent * i / steps, 1), 23 if i < steps else 21)
            for steps in [28 if detail else 10]
            for i in range(steps + 1)
        ],
        STEEL,
        n=n,
        power=0.27,
        **CENTER,
    )
    m.route("Trigger_Geometry")
    m.panel(
        "ink_hook",
        [
            (977, 151),
            (1015, 153),
            (1004, 166),
            (999, 174),
            (995, 188),
            (990, 196),
            (979, 202),
            (972, 204),
            (968, 202),
            (982, 194),
            (988, 187),
            (989, 179),
            (987, 166),
        ],
        -6,
        6,
        STEEL,
        edge=1.2,
        **CENTER,
    )
    m.route("Body_Geometry")
    m.stroke(
        "lower_return",
        [
            (921, 152),
            (921, 197),
            (924, 207),
            (930, 213),
            (939, 216),
            (992, 218),
            (1005, 216),
            (1014, 210),
            (1023, 199),
            (1026, 188),
        ],
        2.4,
        0,
        DARK,
        width=13,
        power=0.4,
        n=n,
        **CENTER,
    )
    m.panel(
        "lower_seam",
        [
            (883, 146),
            (926, 149),
            (923, 202),
            (910, 203),
            (903, 209),
            (906, 226),
            (901, 224),
            (894, 205),
            (887, 198),
        ],
        -17,
        17,
        STEEL,
        edge=2,
    )
    m.panel(
        "long_plane",
        [
            (669, 61),
            (712, 62),
            (732, 78),
            (1134, 80),
            (1154, 91),
            (1155, 123),
            (1134, 163),
            (1031, 160),
            (978, 157),
            (932, 157),
            (920, 162),
            (891, 161),
            (878, 155),
            (849, 152),
            (676, 145),
            (668, 136),
        ],
        -30,
        30,
        STEEL,
        kind=PARTIAL,
        edge=2,
    )
    m.band(
        "upper_bridge",
        [
            (595, 24, 84, 24),
            (601, 12, 85, 27),
            (613, 9, 84, 28),
            (636, 23, 79, 28),
            (714, 23, 69, 28),
            (718, 29, 62, 25),
        ],
        STEEL,
        n=n,
        power=0.28,
    )
    if not detail:
        m.sweep(
            "high_line",
            [
                (614, 11, 610, 22, 11),
                (622, 6, 619, 21, 14),
                (632, 4, 632, 21, 14),
                (696, 8, 696, 24, 14),
                (713, 9, 712, 19, 11),
                (721, 3, 721, 15, 9),
            ],
            RUB,
            power=0.4,
            n=n,
        )
    m.route("F_dustcover")
    m.band(
        "crown",
        [
            (706, 31, 89, 25),
            (714, 26, 93, 29),
            (749, 26, 94, 30),
            (1096, 27, 94, 30),
            (1104, 30, 94, 30),
            (1116, 42, 94, 29),
            (1141, 70, 94, 28),
            (1150, 86, 94, 20),
        ],
        STEEL,
        n=n,
        power=0.78,
    )
    m.panel(
        "crown_apron",
        [(676, 58), (709, 58), (710, 72), (785, 74), (792, 85), (1148, 86), (1151, 98), (676, 98)],
        -32,
        31,
        STEEL,
        edge=1.7,
        kind=PARTIAL,
    )
    m.route("ChargingHandle_Geometry")
    tab = m.project.right_limit - 7
    m.band(
        "right_tab",
        [(698, 52, 62, 4, 30), (707, 47, 66, 7, tab), (719, 47, 64, 7, tab), (730, 52, 60, 4, 30)],
        RUB,
        n=n,
        power=0.65,
        **RIGHT,
    )
    m.route("F_handguard", "LowerHandguard")
    m.band(
        "amber_front",
        [
            (389, 73, 129, 25),
            (399, 70, 131, 30),
            (416, 70, 132, 32),
            (490, 72, 139, 32),
            (559, 71, 141, 32),
            (596, 72, 144, 33),
            (610, 72, 146, 34),
            (633, 72, 154, m.project.left_limit),
            (647, 72, 156, m.project.left_limit),
            (660, 72, 153, 33),
            (667, 75, 142, 27),
        ],
        WOOD,
        power=0.67,
        n=n,
    )
    m.route("F_handguard", "UpperHandguard")
    m.band(
        "amber_ridge",
        [
            (391, 28, 66, 21),
            (401, 20, 66, 25),
            (425, 19, 66, 26),
            (560, 16, 66, 27),
            (579, 16, 66, 25),
            (589, 21, 66, 22),
        ],
        WOOD,
        power=0.68,
        n=n,
    )
    m.route("F_handguard", "Upper handguard rear trim")
    m.band(
        "upper_trim",
        [(577, 16, 69, 24), (582, 16, 70, 27), (592, 19, 70, 25), (598, 26, 68, 21)],
        DARK,
        power=0.64,
        n=n,
    )
    m.route("F_handguard", "Front furniture band")
    m.band("rear_trim", [(660, 73, 153, 30), (665, 72, 151, 33), (676, 72, 145, 29)], STEEL, power=0.38, n=n)
    m.band(
        "front_trim",
        [(382, 38, 123, 22), (388, 27, 131, 29), (396, 21, 131, 29), (399, 22, 129, 26)],
        DARK,
        power=0.63,
        n=n,
    )
    m.route("Body_Geometry")
    m.band(
        "pencil_upper",
        [(235, 36, 64, 12), (244, 31, 65, 16), (285, 32, 66, 17), (383, 31, 65, 17), (391, 31, 65, 16)],
        STEEL,
        n=n,
        **CENTER,
    )
    m.panel(
        "sloping_join",
        [(186, 86), (207, 73), (238, 34), (256, 32), (256, 115), (191, 112)],
        -16,
        16,
        STEEL,
        edge=2,
        **CENTER,
    )
    m.band(
        "pencil_main",
        [
            (50, 81, 106, 12),
            (188, 81, 106, 13),
            (191, 78, 111, 16),
            (254, 78, 111, 16),
            (259, 81, 106, 13),
            (385, 81, 106, 13),
            (394, 81, 106, 15),
        ],
        STEEL,
        n=n,
        **CENTER,
    )
    m.band(
        "pencil_lower", [(38, 115, 120, 2.5), (375, 116, 122, 3), (390, 116, 122, 3)], DARK, n=12, **CENTER
    )
    m.route("F_muzzle")
    m.band(
        "end_tones",
        [
            (1.2 if detail else 0, 84, 102, 9),
            (5, 78, 107, 14),
            (23, 78, 107, 14),
            (28, 74, 110, 18),
            (77, 74, 110, 18),
            (81, 81, 105, 12),
        ],
        STEEL,
        n=n,
        **CENTER,
    )
    if not detail:
        m.panel(
            "high_foot",
            [
                (22, 74),
                (27, 66),
                (28, 21),
                (54, 19),
                (81, 75),
                (77, 105),
                (58, 119),
                (48, 124),
                (36, 124),
                (26, 113),
            ],
            -16,
            16,
            STEEL,
            edge=2,
            **CENTER,
        )
    for sign, name in [(-1, "near"), (1, "far")]:
        m.band(
            "crest_" + name,
            [
                (24, 10, 15, 3, 18 * sign),
                (31, 1, 22, 4, 18 * sign),
                (42, 0, 25, 4, 18 * sign),
                (52, 3, 25, 4, 18 * sign),
                (60, 10, 20, 3, 18 * sign),
            ],
            DARK,
            n=12,
            side="left" if sign < 0 else "right",
            kind=PARTIAL,
        )
    m.band("crest_center", [(38, 8, 28, 2.4), (46, 7, 29, 3), (48, 8, 28, 2.4)], DARK, n=12, **CENTER)
    if detail:
        from relief import refine

        refine(m)
    return m
