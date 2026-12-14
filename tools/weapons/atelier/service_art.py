"""Two user-supplied service profiles drawn on a common picture plane."""

from collection_art import (
    BASE,
    CENTER,
    DARK,
    MATTE,
    MOLD,
    PAINT,
    PARTIAL,
    POLISH,
    RUBBER,
    fluted,
    stud,
)


def draw(a):
    a.at("UpperReceiver", "receiver")
    a.strip(
        [
            (451, 69, 96, 15),
            (460, 63, 99, 20),
            (658, 63, 99, 20),
            (676, 65, 95, 19),
            (685, 68, 90, 16),
            (688, 73, 86, 14),
        ],
        BASE,
        0.74,
        60,
        "Long rolled shoulder",
        kind=PARTIAL,
    )
    a.plate([(461, 63), (470, 52), (668, 51), (683, 65), (670, 72), (461, 72)], 15.8, BASE, 1.6)
    a.at("LowerReceiver", "receiver")
    a.plate(
        [
            (459, 85),
            (669, 84),
            (678, 78),
            (688, 66),
            (698, 67),
            (698, 129),
            (684, 130),
            (675, 135),
            (666, 149),
            (620, 150),
            (613, 146),
            (568, 146),
            (562, 149),
            (555, 162),
            (555, 185),
            (471, 169),
            (475, 130),
            (471, 120),
            (459, 112),
        ],
        17.2,
        PAINT,
        1.7,
        name="Stepped outline",
    )
    a.plate([(470, 163), (556, 178), (561, 186), (470, 170)], 18.1, BASE, 0.9)
    if a.detailed:
        a.line([(460, 103), (660, 103), (670, 100), (681, 90), (686, 80)], 1.7, DARK, -17, 1.5)
        a.plate([(480, 104), (513, 104), (513, 171), (475, 164), (478, 135), (478, 120)], 1.5, PAINT, 1, -17)
        a.plate([(520, 100), (538, 100), (537, 175), (518, 172)], 1.9, BASE, 1.1, -17)
        a.plate([(489, 66), (492, 62), (510, 62), (516, 70), (490, 70)], 3, PAINT, 1, -15)
        a.plate([(474, 68), (579, 68), (585, 74), (583, 93), (475, 93)], 2, DARK, 1, 18)
        a.plate([(478, 79), (580, 78), (582, 92), (478, 94)], 2.3, PAINT, 0.8, 19)
        a.line([(477, 92), (582, 92)], 1.8, POLISH, 20)
        a.line([(581, 73), (605, 87), (624, 87)], 6, BASE, 18, 5)
        for x, y in [(462, 109), (566, 111), (588, 130), (681, 108)]:
            stud(a, x, y, -17, 4.2)
        for x, y in [(465, 108), (583, 109), (647, 116)]:
            stud(a, x, y, 17, 3.3)
    a.at("ControlsLeft", "receiver")
    a.line([(522, 124), (530, 123), (558, 123), (563, 121)], 4.1, BASE, -20, 2.3)
    a.plate([(551, 97), (561, 97), (558, 120), (552, 119)], 2.3, BASE, 1, -19)
    stud(a, 526, 124, -20, 6.1)
    a.at("MagRelease", "receiver")
    a.plate([(541, 113), (554, 113), (558, 117), (555, 128), (542, 129), (539, 125)], 2.5, DARK, 1.1, 18)
    if a.detailed:
        for x in range(543, 556, 3):
            a.line([(x, 116), (x, 126)], 0.86, BASE, 20.3, 1)
    a.at("SelectorLever", "receiver")
    stud(a, 633, 126, -18, 6.6)
    a.line([(633, 126), (647, 126), (651, 127)], 3, BASE, -20.4, 2.1)
    a.at("ChargingHandle", "receiver")
    a.strip(
        [(647, 54, 60, 16), (671, 51, 63, 21), (676, 49, 65, 28), (683, 50, 65, 28), (687, 55, 62, 15)],
        DARK,
        0.35,
        44,
        "Offset brow",
        kind=PARTIAL,
    )
    a.at("PistolGrip", "receiver")
    a.ribbon(
        [
            (622, 144, 665, 144, 14),
            (625, 160, 666, 158, 15),
            (632, 182, 670, 170, 16),
            (637, 196, 677, 180, 16),
            (659, 239, 717, 234, 17),
            (663, 254, 727, 251, 18),
            (661, 262, 723, 256, 16),
            (666, 265, 721, 256.5, 13),
        ],
        MOLD,
        48,
        0.55,
        "Swept heel",
    )
    a.plate([(641, 194), (637, 204), (633, 208), (635, 211), (650, 214), (646, 203)], 11.5, MOLD, 0.65)
    if a.detailed:
        for z in (-15.2, 15.2):
            a.plate(
                [
                    (643, 185),
                    (663, 175),
                    (670, 177),
                    (712, 240),
                    (707, 246),
                    (673, 251),
                    (665, 244),
                    (641, 194),
                ],
                1.25,
                MATTE,
                0.42,
                z,
                "Dimpled inset",
            )
    a.at("TriggerGuard", "receiver")
    a.line(
        [(554, 172), (556, 182), (564, 185), (617, 185), (623, 181), (626, 149)],
        2.55,
        BASE,
        0,
        6,
        14,
        **CENTER,
    )
    a.at("Trigger", "receiver")
    a.line([(595, 144), (598, 149), (599, 157), (598, 164), (594, 171), (588, 176)], 2.45, POLISH, 0, 4.1)
    a.at("Magazine", "receiver")
    fluted(
        a,
        [(477, 166), (475, 221), (452, 286)],
        [(552, 178), (550, 247), (524, 308)],
        14.4,
        (0.12, 0.34, 0.72, 0.87),
        PAINT,
    )
    a.at("CarryHandle", "carry_handle")
    a.plate([(461, 55), (463, 45), (663, 45), (668, 56)], 15, MOLD, 1.2)
    a.plate(
        [
            (462, 48),
            (464, 22),
            (468, 17),
            (611, 2),
            (625, 2),
            (626, 25),
            (613, 28),
            (609, 24),
            (480, 24),
            (476, 28),
            (475, 48),
        ],
        10,
        BASE,
        1.35,
        name="Open arch",
    )
    a.plate([(603, 21), (620, 15), (657, 18), (667, 49), (602, 48), (607, 41), (607, 28)], 12, BASE, 1.3)
    a.plate([(464, 40), (620, 40), (621, 48), (462, 48)], 11.9, BASE, 0.9)
    for x in (475, 609):
        a.disc(x, 45, -16, 11, DARK, 6, 24)
        if a.detailed:
            a.disc(x, 45, -22, 6.5, POLISH, 1.25)
            a.line([(x - 3, 48), (x + 3, 42)], 1, DARK, -23.3)
    a.at("RearAperture", "carry_handle")
    a.plate([(624, 22), (625, 3), (630, 0), (649, 0), (658, 7), (658, 24)], 13.8, BASE, 1.5)
    if a.detailed:
        stud(a, 642, 12, -14, 8.8)
        stud(a, 644, 13, 14, 8)
        for j in range(4):
            a.line([(626, 28 + 3 * j), (655, 28 + 3 * j)], 1, DARK, -12.1)
    for long in (False, True):
        edition = "rifle_m16_service" if long else "rifle_m4_carbine"
        toe = 1023.81 if long else 1000
        start = -166.68 if long else 0
        corner = 96 if long else 247
        x = corner - 54
        shell = "handguard_m16" if long else "handguard_m4"
        tail = "stock_m16" if long else "stock_m4"
        tip = "barrel_20" if long else "barrel_145"
        a.at("Barrel", tip, edition)
        a.strip(
            [
                (start + 28, 70, 90, 10),
                (start + 55, 70, 90, 10),
                (start + 57, 69, 91, 11),
                (start + 118, 69, 91, 11),
                (start + 121, 72, 88, 8),
                (x - 45, 72, 88, 8),
                (x - 42, 69, 91, 11),
                (corner + 9, 69, 91, 11),
            ],
            BASE,
            1,
            32,
            "Satin taper",
            **CENTER,
        )
        a.at("FlashHider", tip, edition)
        a.strip(
            [
                (start, 70, 90, 10),
                (start + 3, 67, 93, 13),
                (start + 29, 67, 93, 13),
                (start + 32, 69, 91, 11),
                (start + 41, 69, 91, 11),
                (start + 42, 67, 93, 13),
                (start + 49, 67, 93, 13),
                (start + 52, 70, 90, 10),
            ],
            DARK,
            1,
            32,
            **CENTER,
        )
        if a.detailed:
            for s in (-1, 1):
                for dy in [-5, 4]:
                    a.line([(start + 5, 80 + dy), (start + 23, 80 + dy)], 1.65, BASE, 11.5 * s, 1)
            for u in [33, 38, 48]:
                a.strip([(start + u, 68, 92, 12), (start + u + 2, 68, 92, 12)], BASE, 1, 24)
        a.at("GasBlock", tip, edition)
        a.strip(
            [
                (x - 3, 65, 99, 14),
                (x + 5, 61, 102, 16),
                (x + 10, 64, 102, 17),
                (x + 37, 65, 98, 14),
                (x + 49, 61, 102, 17),
                (x + 52, 65, 98, 15),
            ],
            BASE,
            0.54,
            18,
        )
        a.plate(
            [(x - 4, 92), (x + 31, 93), (x + 32, 101), (x + 12, 102), (x + 9, 108), (x - 10, 105)], 9, BASE
        )
        a.at("FrontSight", tip, edition)
        a.plate(
            [
                (x - 2, 68),
                (x + 2, 12),
                (x + 6, 6),
                (x + 12, 6),
                (x + 19, 11),
                (x + 51, 59),
                (x + 50, 70),
                (x + 43, 69),
                (x + 42, 57),
                (x + 20, 27),
                (x + 9, 27),
                (x + 6, 67),
            ],
            7.9,
            BASE,
            1.5,
        )
        a.plate([(x + 1, 67), (x + 3, 58), (x + 44, 58), (x + 47, 67)], 8, DARK)
        stud(a, x + 11, 91, -15, 4)
        if a.detailed:
            a.line([(x + 24, 61), (x + 18, 94)], 3.3, DARK, -16, 3.2)
            stud(a, x + 38, 89, 15, 3.8)
        a.at("HandguardCap", shell, edition)
        h = 31 if long else 36
        a.strip(
            [
                (corner - 7, 56, 104, 23),
                (corner - 3, 80 - h, 80 + h, h - 4),
                (corner + 6, 80 - h, 80 + h, h - 4),
            ],
            DARK,
            0.85,
            24,
        )
        a.at("Handguard", shell, edition)
        a.strip(
            [
                (corner, 80 - h + 3, 77 + h, h - 5),
                (corner + 5, 80 - h, 80 + h, h - 2),
                (424, 46, 117, 31) if long else (424, 46, 121, 31),
                (432, 48, 114, 30),
                (434, 55, 106, 24),
            ],
            MOLD,
            0.78,
            32,
            "Ribbed casing",
            **CENTER,
        )
        if a.detailed:
            repeats = 23 if long else 12
            for i in range(repeats):
                t = (i + 0.46) / repeats
                u = corner + 6 + (419 - corner) * t
                height = h + ((34 if long else 37.5) - h) * t + 0.65
                v = 80 + (1.5 if long else 3.5) * t
                r = h - 2 + (33 - h) * t + 0.8
                a.strip(
                    [
                        (u - 3, v - height, v + height, r - 1),
                        (u - 2, v - height - 1, v + height + 1, r + 0.55),
                        (u + 2, v - height - 1, v + height + 1, r + 0.55),
                        (u + 3, v - height, v + height, r - 1),
                    ],
                    MOLD,
                    0.78,
                    48 if long else 76,
                    "Rolled flute",
                    **CENTER,
                )
            for s in (-1, 1):
                a.line([(corner + 2, 82), (427, 82)], 1.9, MATTE, (h - 1) * s, 1.5)
        a.at("DeltaRing", shell, edition)
        a.strip(
            [
                (430, 58, 105, 24),
                (433, 54, 111, 26),
                (451, 51, 113, 29),
                (456, 60, 104, 22),
                (462, 63, 99, 18),
            ],
            BASE,
            0.92,
            24,
        )
        if a.detailed:
            for i in range(5):
                u = 433 + i * 4
                r = 26 + i * 0.72
                a.strip([(u, 82 - r, 82 + r, r), (u + 1.6, 82 - r - 1, 82 + r + 1, r + 0.9)], DARK, 1, 20)
        a.at("Stock", tail, edition)
        if long:
            a.strip(
                [
                    (691, 69, 127, 16),
                    (702, 64, 134, 19),
                    (742, 65, 141, 20),
                    (800, 66, 157, 20),
                    (866, 67, 178, 20),
                    (961, 68, 211, 21),
                    (1010, 68, 218, 22),
                ],
                MOLD,
                0.56,
                32,
                "Sculpted comb",
                **CENTER,
            )
            a.at("ButtPlate", tail, edition)
            a.strip([(1008, 68, 216, 22), (1019, 69, 216, 22), (toe, 75, 211, 19)], RUBBER, 0.39, 26)
            a.at("SlingLoopRear", tail, edition)
            a.loop(980, 217, 13, 0, 2.3, 0.38, BASE, -0.88)
        else:
            a.plate(
                [
                    (792, 75),
                    (801, 70),
                    (984, 69),
                    (992, 65),
                    (998, 67),
                    (1000, 75),
                    (987, 215),
                    (982, 225),
                    (974, 223),
                    (964, 195),
                    (935, 165),
                    (891, 149),
                    (834, 148),
                    (834, 117),
                    (791, 115),
                ],
                16.2,
                MOLD,
                2.6,
            )
            a.strip(
                [(791, 78, 110, 15), (795, 69, 114, 17), (977, 69, 114, 17), (992, 67, 116, 16)],
                MOLD,
                0.75,
                24,
            )
            if a.detailed:
                for z in (-16, 16):
                    for i in range(5):
                        for v in [95, 103, 111]:
                            a.line(
                                [(808 + i * 36, v), (838 + i * 36, v)], 2.2, DARK, z, 1.45, 8, "Relief slot"
                            )
                a.line([(993, 70), (981, 218)], 4.5, RUBBER, 0, 17)
            a.at("BufferTube", tail, edition)
            a.strip(
                [
                    (692, 67, 98, 15),
                    (702, 64, 101, 18),
                    (712, 64, 101, 18),
                    (717, 69, 98, 15),
                    (798, 69, 98, 15),
                ],
                BASE,
                1,
                28,
                **CENTER,
            )
            a.plate([(712, 95), (800, 95), (800, 114), (762, 112), (751, 106), (717, 104)], 7, BASE)
            a.at("StockLever", tail, edition)
            a.plate(
                [(835, 137), (844, 130), (890, 130), (926, 153), (925, 174), (884, 150), (833, 149)],
                2.8,
                BASE,
                1.7,
                -16.4,
            )
            a.at("SlingLoopRear", tail, edition)
            a.loop(961, 220, 12, 0, 2.6, 0.46, BASE, -0.86)
            a.line([(964, 214), (973, 203)], 3.4, BASE)
