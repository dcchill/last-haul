"""Lodge exterior study. Retain the bare upper outline from the game's story."""

import itertools

import numpy as np
from collection_art import (
    BASE,
    CENTER,
    DARK,
    GRAIN,
    MATTE,
    PARTIAL,
    POLISH,
    RUBBER,
    stud,
)


def soften(points, detail):
    """Shape preserving Hermite interpolation of the broad timber transitions."""
    if not detail:
        return points
    p = np.asarray(points, dtype=float)
    diff = np.diff(p[:, 1:], axis=0) / np.diff(p[:, 0, None], axis=0)
    slopes = np.zeros_like(p[:, 1:])
    for i, (s, t) in enumerate(itertools.pairwise(diff)):
        slopes[i + 1] = np.divide(2 * s * t, s + t, out=np.zeros_like(s), where=s * t > 0)
    out = []
    for i, (l, r) in enumerate(itertools.pairwise(p)):
        span = r[0] - l[0]
        for j in range(4):
            f = j / 4
            h = (1 - f) ** 2 * (1 + 2 * f)
            y = l[1:] * h + r[1:] * (1 - h) + span * (1 - f) * f * ((1 - f) * slopes[i] - f * slopes[i + 1])
            out.append((l[0] + f * span, *y))
    return out + [points[-1]]


def draw(a):
    a.at("F_stock", "Continuous hunting furniture")
    a.strip(
        soften(
            [
                (290, 16, 32, 8),
                (294, 14, 39, 13),
                (303, 13, 42, 16),
                (338, 13, 43, 17),
                (405, 13, 47, 18),
                (509, 13, 52, 18),
                (596, 14, 57, 18),
                (640, 14, 59, 18),
                (688, 15, 62, 17),
                (710, 20, 63, 16),
                (732, 27, 67, 15),
                (750, 33, 78, 15.3),
                (761, 38, 93, 16),
                (765, 41, 109, 17),
                (772, 40, 111, 17.4),
                (793, 35, 106, 17),
                (801, 31, 99, 16.3),
                (811, 28, 94, 15.8),
                (819, 27, 93, 15),
                (875, 29, 106, 16),
                (934, 31, 120, 18),
                (981, 31, 133, 19),
            ],
            a.detailed,
        ),
        GRAIN,
        0.65,
        56,
        "Continuous walnut silhouette",
        **CENTER,
    )
    a.at("F_stock", "Raised polished comb")
    a.strip(
        soften(
            [
                (762, 39, 51, 11.8),
                (769, 35, 64, 14.2),
                (778, 27, 69, 16.5),
                (781, 26, 73, 17),
                (872, 27, 82, 17.6),
                (946, 29, 86, 18.5),
                (981, 29, 89, 18.8),
            ],
            a.detailed,
        ),
        GRAIN,
        0.68,
        40,
        "Low raised cheek",
        **CENTER,
    )
    a.at("F_stock", "Recoil heel pad")
    a.strip([(979, 30, 131, 18), (981, 29, 133, 19), (985, 29, 134, 19)], DARK, 0.58, 40, "Heel binding")
    a.strip(
        [
            (984, 30, 134, 18.7),
            (989, 29, 135, 19.2),
            (995, 30, 137, 19.5),
            (999, 32, 136, 18),
            (1000, 36, 133, 15),
        ],
        RUBBER,
        0.55,
        40,
        "Soft heel",
    )
    a.at("Body")
    a.strip(
        [
            (0, 10, 16, 3),
            (1, 8, 18, 5),
            (4, 7, 19, 6),
            (90, 7, 19, 6),
            (240, 6, 20, 7),
            (300, 6, 21, 7.5),
            (453, 5, 23, 9),
            (507, 4, 24, 10),
            (542, 4, 24, 10),
        ],
        BASE,
        1,
        44,
        "Blue taper",
        **CENTER,
    )
    a.strip(
        [
            (512, 6, 23, 8),
            (515, 2, 27, 11),
            (545, 1, 28, 12),
            (551, 2, 27, 12),
            (554, 8, 27, 12),
            (622, 8, 26, 13),
            (625, 2, 26, 13),
            (659, 2, 26, 12),
            (673, 7, 23, 9),
        ],
        BASE,
        0.87,
        40,
        "Stepped satin crown",
        **CENTER,
    )
    a.line(
        [(647, 57), (649, 72), (655, 82), (662, 87), (678, 88), (685, 86), (692, 80), (695, 72), (695, 59)],
        2.45,
        BASE,
        0,
        5.8,
        24,
        **CENTER,
    )
    a.line([(679, 58), (683, 64), (685, 70), (683, 77), (679, 81)], 1.9, POLISH, 0, 3, 20)
    a.plate([(631, 54), (707, 56), (703, 62), (678, 60), (655, 61), (641, 61)], 8, DARK, 0.95)
    a.plate([(18, 9), (24, 2), (28, 2), (32, 9)], 2.3, DARK, 0.8)
    a.plate([(499, 8), (503, 2), (514, 1), (519, 7)], 4, DARK, 0.65)
    a.at("Action")
    a.strip(
        [
            (552, 9, 18, 9),
            (558, 7, 21, 10),
            (635, 5, 22, 12),
            (646, 3, 24, 13),
            (654, 4, 24, 12),
            (658, 8, 16, 8),
        ],
        POLISH,
        0.93,
        36,
        "Visible silver break",
        kind=PARTIAL,
    )
    a.line([(665, 13), (674, 13), (684, 15), (690, 13)], 4.6, DARK, 4, 5.2, 24, kind=PARTIAL)
    a.line([(664, 11), (667, 20), (668, 31), (673, 40), (676, 44)], 5.8, BASE, 14, 4.7, 24)
    a.disc(676, 44, 16, 8.8, DARK, 3.1, 32)
    if a.detailed:
        stud(a, 668, 15, 16, 5.8, BASE)
        a.line([(663, 19), (665, 32), (671, 40)], 1.35, POLISH, 17, 1.3, 14)
        a.at("Body")
        for x, y in [(345, 45), (927, 118)]:
            a.line([(x, y - 4), (x - 1, y + 5)], 3.7, DARK, 0, 4, 20, **CENTER)
            a.loop(x - 1, y + 6, 4.4, 0, 1.42, 1, BASE)
        for x in (529, 650):
            stud(a, x, 10, -10, 2.7)
        a.line([(548, 11), (620, 11)], 1.4, DARK, -11, 1.5)
        a.strip([(4, 7, 19, 6.03), (5.2, 7, 19, 6.03)], DARK, 1, 40)
        a.at("F_stock", "Recoil heel pad")
        for i in range(11):
            u = 994 if i < 2 else 998
            a.line([(u, 44 + 7.35 * i), (u + 1, 47 + 7.35 * i)], 0.87, MATTE, 0, 12.3, 12)
