"""Rebuild the fictional Eidolon M-77 game exterior in an empty Blender 5.3 scene.
blender -b --factory-startup --python-exit-code 1 -P tools/weapons/parallax/whiteout.py -- STAGE
STAGE is outside the import tree. See assets/weapons/README.md for the review step.
"""

import sys
from collections import defaultdict
from math import cos, pi, radians, sin
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector, geometry

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import coatings

# The profile is drawn in the owner's sketch coordinates. Positive depth faces
# the right-hand inspection camera. Use the existing asset ends as landmarks.
UNIT = 0.99956 / (1492 - 4)
BACK = -0.393
CENTER = 164
EYE = CENTER - 0.10246 / UNIT
PAD = 4 + (-0.12405 - BACK) / UNIT
RAIL = CENTER - 0.05328 / UNIT
PARTS = defaultdict(list)
SHELL = "Receiver"


def point(x, y, d):
    return d * UNIT, BACK + (x - 4) * UNIT, (CENTER - y) * UNIT


def solid(label, finish, verts, faces, bevel, art=None, steps=2):
    mesh = bpy.data.meshes.new(label)
    mesh.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    if any(not edge.is_manifold for edge in bm.edges):
        raise ValueError(label + " has an open boundary")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if art and art[0] in ("vents", "shield"):
        # Bevel against the outer and inner loops. Thin CDT support triangles
        # would otherwise fold back on themselves along the oblong recesses.
        bmesh.ops.dissolve_limit(bm, angle_limit=0.001, verts=bm.verts[:], edges=bm.edges[:])
    for face in bm.faces:
        face.smooth = True
    for edge in bm.edges:
        edge.smooth = edge.calc_face_angle() < radians(45)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(label, mesh)
    bpy.context.collection.objects.link(obj)
    if bevel:
        mod = obj.modifiers.new("Break exposed edges", "BEVEL")
        mod.width = UNIT * bevel
        mod.segments = 1 if bevel < 1.75 else steps
        mod.limit_method = "ANGLE"
        mod.angle_limit = radians(33)
        mod.harden_normals = True
        # Collapse bevel ends where the two offsets meet at acute corners.
        mod = obj.modifiers.new("Join bevel endpoints", "WELD")
        mod.merge_threshold = UNIT * 0.018
    mod = obj.modifiers.new("Preserve planes", "WEIGHTED_NORMAL")
    mod.keep_sharp = True
    if finish == "glass":
        obj.modifiers.remove(mod)
    PARTS[SHELL].append((obj, finish, art))
    return obj


def plate(label, finish, path, a, b, bevel=1, holes=(), art=None, steps=2):
    """Cut panel openings before beveling. Keep their full thickness on returns."""
    xy = []
    loops = []
    for line in [path, *holes]:
        start = len(xy)
        loops.append(list(range(start, start + len(line))))
        xy.extend(Vector(v) for v in line)
    edges = [(i - 1 if i else len(xy) - 1, i) for i in range(len(xy))]
    if holes:
        xy, _, triangles, _, _, owners = geometry.delaunay_2d_cdt(xy, [], loops, 1, 0.0001)
        caps = [f for f, inside in zip(triangles, owners) if inside == [0]]
        # CDT can reorder points. Reconstruct boundary edges from its output.
        counts = defaultdict(int)
        for cap in caps:
            for i, v in enumerate(cap):
                counts[tuple(sorted((cap[i - 1], v)))] += 1
        edges = [e for e, n in counts.items() if n == 1]
    else:
        caps = [list(range(len(xy)))]
    n = len(xy)
    faces = caps + [[i + n for i in cap] for cap in caps]
    faces += [(i, j, j + n, i + n) for i, j in edges]
    verts = [point(x, y, d) for d in (a, b) for x, y in xy]
    return solid(label, finish, verts, faces, bevel, (art, path, holes) if art else None, steps)


def rect(x, y, w, h, c=0):
    if not c:
        return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]
    return [
        (x + c, y),
        (x + w - c, y),
        (x + w, y + c),
        (x + w, y + h - c),
        (x + w - c, y + h),
        (x + c, y + h),
        (x, y + h - c),
        (x, y + c),
    ]


def slot(x, y, w, h):
    return [
        (cx + h * 0.5 * cos(a * pi / 8), y + h * 0.5 * sin(a * pi / 8))
        for cx, end in [(x + w - h * 0.5, 4), (x + h * 0.5, 12)]
        for a in range(end - 8, end + 1)
    ]


def loft(label, finish, rings, bevel=0, closed=False, art=None):
    """Join successive profiles along an axis, or loop the last ring to the first."""
    n = len(rings[0])
    faces = [] if closed else [list(range(n)), list(range((len(rings) - 1) * n, len(rings) * n))]
    for i in range(0 if closed else 1, len(rings)):
        a, b = ((i - 1) % len(rings)) * n, i * n
        faces += [(a + j, b + j, b + (j + 1) % n, a + (j + 1) % n) for j in range(n)]
    return solid(label, finish, [p for ring in rings for p in ring], faces, bevel, art)


def axial(label, finish, profile, y=CENTER, n=32, d=0, closed=False, bevel=0, slope=0):
    rings = [
        [
            point(x - slope * r * sin(2 * pi * i / n), y + r * sin(2 * pi * i / n), d + r * cos(2 * pi * i / n))
            for i in range(n)
        ]
        for x, r in profile
    ]
    return loft(label, finish, rings, bevel, closed)


def screw(x, y, z, r=5):
    # One dark socket and a satin surround. Slightly varying key orientations.
    angle = (x * 0.23 + y * 0.17) % pi
    s = 1 if z > 0 else -1

    def circle(radius, count):
        return [
            (x + radius * cos(i * 2 * pi / count + angle), y + radius * sin(i * 2 * pi / count + angle))
            for i in range(count)
        ]

    plate("Captive washer", "ink", circle(r, 12), z - s, z + 0.65 * s, 0)
    plate("Fastener", "nickel", circle(0.78 * r, 10), z + 0.55 * s, z + 1.4 * s, 0.34, steps=1)
    plate("Socket", "void", circle(0.41 * r, 6), z + 1.38 * s, z + 1.56 * s, 0)


def indicators(x, y, z, n=3):
    s = 1 if z > 0 else -1
    plate("Status recess", "ink", rect(x - 4, y - 4, n * 5 + 4, 8, 2), z - s, z + s, 0.65)
    for i in range(n):
        plate(
            "Amber telltale",
            "amber",
            rect(x + 5 * i - 1.6, y - 1.6, 3.2, 3.2, 0.45),
            z + 0.9 * s,
            z + 1.8 * s,
            0.32,
            steps=1,
        )


def stock():
    global SHELL
    SHELL = "ButtPad"
    # Curved shoulder, with a flexible joint and rolled tread edges.
    pad = [
        (4, 130),
        (11, 117),
        (45, 107),
        (55, 114),
        (51, 153),
        (54, 207),
        (54, 261),
        (50, 309),
        (57, 351),
        (47, 359),
        (13, 359),
        (4, 352),
        (5, 327),
        (10, 295),
        (13, 252),
        (13, 210),
        (9, 167),
    ]
    plate("Shoulder pad", "rubber", pad, -40, 40, 6, art="tread", steps=4)
    plate(
        "Bellows",
        "ink",
        [(44, 108), (63, 102), (74, 116), (76, 340), (64, 355), (50, 358), (44, 318), (49, 251), (48, 184)],
        -42,
        42,
        3,
    )
    for j in range(15):
        y = 132 + 14 * j
        x = 5 + 8 * sin(pi * j / 14)
        plate("Traction rib", "rubber", rect(x - 1, y, 11, 8, 1.5), -41, 41, 1.4, steps=1)
    SHELL = "StockLower"
    plate(
        "Stock casting",
        "slate",
        [
            (61, 117),
            (74, 105),
            (230, 105),
            (265, 120),
            (399, 120),
            (409, 217),
            (373, 240),
            (366, 283),
            (168, 306),
            (143, 320),
            (130, 345),
            (72, 345),
            (59, 324),
        ],
        -36,
        36,
        5,
        art="stock",
    )
    for s in [-1, 1]:
        plate(
            "Shoulder gusset",
            "grey",
            [
                (67, 120),
                (78, 107),
                (127, 107),
                (126, 122),
                (112, 122),
                (92, 144),
                (92, 283),
                (131, 283),
                (122, 323),
                (72, 323),
                (66, 310),
            ],
            s * 34,
            s * 40,
            2,
        )
        plate(
            "Lateral bedding",
            "ink",
            [
                (91, 179),
                (101, 171),
                (198, 171),
                (229, 192),
                (308, 192),
                (317, 201),
                (317, 210),
                (268, 260),
                (141, 260),
                (120, 278),
                (91, 278),
            ],
            35 * s,
            40 * s,
            2,
        )
        plate(
            "Field insert",
            "olive",
            [
                (95, 181),
                (100, 176),
                (195, 176),
                (227, 196),
                (305, 196),
                (313, 203),
                (313, 208),
                (266, 255),
                (142, 255),
                (122, 273),
                (95, 273),
            ],
            39 * s,
            44 * s,
            2.5,
            art="badge",
        )
        plate(
            "Inspection seam",
            "ink",
            [(182, 143), (208, 121), (236, 121), (231, 125), (210, 125), (186, 145), (186, 172), (182, 172)],
            s * 35,
            s * 36.9,
            0.6,
        )
        for x, y, d in [(105, 186, 44), (107, 261, 44), (301, 205, 44), (78, 151, 40), (78, 306, 40), (182, 278, 36)]:
            screw(x, y, d * s, 5 if x != 301 else 3.6)
    SHELL = "CheekPad"
    plate("Comb gasket", "ink", [(234, 114), (250, 99), (331, 99), (365, 105), (365, 120), (244, 120)], -39, 39, 3)
    plate(
        "Cheek rest",
        "rubber",
        [(238, 109), (252, 98), (330, 98), (333, 108), (327, 114), (238, 114)],
        -42,
        42,
        4,
        steps=3,
    )


def action():
    global SHELL
    SHELL = "Receiver"
    plate(
        "Magazine well",
        "graphite",
        [(190, 208), (274, 168), (377, 183), (383, 248), (364, 284), (197, 300), (186, 292)],
        -33,
        33,
        3,
    )
    plate("Well seam", "steel", [(189, 280), (357, 268), (357, 282), (194, 298)], -34, 34, 2)
    plate(
        "Upper spine",
        "grey",
        [
            (240, 117),
            (254, 112),
            (356, 112),
            (376, 99),
            (852, 99),
            (881, 123),
            (892, 145),
            (862, 187),
            (777, 200),
            (726, 249),
            (698, 253),
            (675, 225),
            (425, 230),
            (395, 220),
            (268, 207),
        ],
        -33,
        33,
        5,
        art="spine",
    )
    plate(
        "Rail bed",
        "ink",
        [(338, 110), (354, 100), (384, 91), (842, 91), (860, 113), (858, 127), (362, 127)],
        -27,
        27,
        2,
    )
    plate("Sight bridge", "steel", rect(365, RAIL + 5, 488, 17, 4), -18, 18, 1.8)
    for i in range(31):
        plate("Index shoulder", "steel", rect(367 + 15.55 * i, RAIL, 10, 7, 1), -22, 22, 1, steps=1)
    # A narrow inboard face keeps the port dark behind the independent handle.
    for s in (-1, 1):
        plate(
            "Action saddle",
            "slate",
            [(213, 148), (241, 124), (385, 124), (414, 142), (414, 195), (402, 207), (245, 207), (213, 179)],
            32 * s,
            49 * s,
            2.7,
            holes=[rect(248, 147, 146, 47, 6)],
            art="saddle",
        )
        plate("Slide bed", "void", rect(243, 145, 156, 53, 6), 32 * s, 46 * s, 1)
        if s < 0:
            plate("Dust cover", "steel", rect(254, 153, 132, 35, 4), 46 * s, 48 * s, 0.8, art="serial")
            for k in range(6):
                x = 268 + k * 8
                plate(
                    "Cover flute",
                    "ink",
                    [(x, 159), (x + 3, 159), (x - 4, 181), (x - 7, 181)],
                    48 * s,
                    49 * s,
                    0.42,
                    steps=1,
                )
        else:
            indicators(236, 151, 49, 2)
        for x, y in [(225, 149), (393, 135), (403, 191), (234, 180)]:
            screw(x, y, 49 * s, 3.9)
        plate(
            "Rear collar",
            "steel",
            [
                (408, 122),
                (433, 122),
                (446, 139),
                (446, 185),
                (430, 206),
                (411, 206),
                (420, 195),
                (420, 142),
                (408, 135),
            ],
            32 * s,
            39 * s,
            1.7,
        )
        plate("Bedding strip", "nickel", [(444, 131), (549, 131), (520, 147), (445, 147)], 32 * s, 38 * s, 1.2)
        plate(
            "Control ledge",
            "slate",
            [
                (426, 206),
                (443, 166),
                (505, 166),
                (544, 206),
                (680, 206),
                (710, 227),
                (701, 241),
                (679, 222),
                (520, 222),
                (500, 194),
                (451, 194),
                (441, 212),
            ],
            32 * s,
            38 * s,
            2,
        )
        plate("Lower seal", "steel", rect(509, 207, 184, 17, 4), 37 * s, 41 * s, 1.6)
        for x, y in [(522, 215), (609, 215), (681, 215), (438, 195)]:
            screw(x, y, s * (41 if x > 500 else 38), 3.5)
        plate("Selector hub", "ink", slot(468, 204, 26, 20), 32 * s, 42 * s, 1.5)
        plate(
            "Selector tab",
            "steel",
            [(471, 196), (483, 196), (506, 204), (510, 210), (506, 216), (495, 215), (470, 207)],
            41 * s,
            48 * s,
            2,
        )
        indicators(455, 201, 38 * s, 2)
        plate(
            "ID housing",
            "graphite",
            [
                (445, 151),
                (511, 151),
                (542, 130),
                (806, 130),
                (835, 150),
                (888, 150),
                (898, 161),
                (893, 177),
                (813, 177),
                (784, 205),
                (712, 205),
                (699, 218),
                (682, 203),
                (546, 203),
                (510, 163),
                (445, 163),
            ],
            32 * s,
            40 * s,
            2.2,
            art="identity",
        )
        plate(
            "Rail terminal",
            "slate",
            [(844, 102), (864, 102), (897, 127), (897, 144), (854, 144), (844, 133)],
            27 * s,
            37 * s,
            2,
        )
        indicators(868, 131, 37 * s)
        screw(859, 115, 37 * s)
    SHELL = "ChargingHandle"
    plate("Shuttle", "steel", rect(255, 155, 133, 31, 4), 46, 50, 1.7)
    plate("Sliding shoe", "grey", rect(257, 158, 100, 24, 3), 50, 53, 1.3)
    plate("Handle pad", "ink", rect(350, 155, 35, 30, 4), 49, 57, 2.2)
    for i in range(4):
        plate("Handle knurl", "steel", rect(355 + i * 7, 159, 3.5, 22, 1), 56, 58, 0.75, steps=1)
    SHELL = "Magazine"
    plate("Magazine shell", "graphite", [(199, 266), (355, 266), (355, 416), (199, 430)], -30, 30, 4, art="mag")
    for s in [-1, 1]:
        for x, w in [(207, 27), (239, 56), (300, 46)]:
            y = 361 - 0.085 * (x - 207)
            plate("Pressed rib", "steel", rect(x, 285, w, y - 285, 3), 29 * s, 32 * s, 1.5)
        plate("Folded return", "slate", [(205, 363), (348, 351), (348, 356), (205, 369)], 29 * s, 32 * s, 0.9)
        screw(339, 399, 30 * s, 3.8)
    plate(
        "Base bumper",
        "rubber",
        [(194, 419), (357, 405), (361, 409), (361, 421), (194, 436), (190, 431), (190, 423)],
        -34,
        34,
        2.8,
        art="floor",
    )
    SHELL = "Trigger"
    plate(
        "Curved tab",
        "steel",
        [
            (576, 219),
            (599, 221),
            (586, 238),
            (580, 250),
            (581, 260),
            (586, 267),
            (594, 270),
            (593, 273),
            (583, 272),
            (574, 266),
            (568, 256),
            (569, 241),
        ],
        -7,
        7,
        2,
        steps=3,
    )


def lower():
    global SHELL
    SHELL = "Receiver"
    plate(
        "Web and guard",
        "slate",
        [
            (344, 215),
            (415, 204),
            (446, 212),
            (665, 213),
            (683, 225),
            (684, 247),
            (606, 375),
            (597, 398),
            (587, 404),
            (428, 404),
            (411, 395),
            (370, 394),
            (357, 385),
            (357, 285),
            (341, 281),
        ],
        -22,
        22,
        3.8,
        holes=[
            [
                (422, 235),
                (452, 235),
                (474, 244),
                (470, 268),
                (443, 307),
                (421, 351),
                (392, 343),
                (385, 334),
                (385, 270),
                (396, 248),
            ],
            [
                (552, 236),
                (632, 236),
                (641, 244),
                (643, 256),
                (637, 271),
                (628, 280),
                (556, 280),
                (548, 271),
                (545, 245),
            ],
            [(539, 291), (619, 291), (626, 296), (579, 373), (571, 378), (497, 378), (492, 369)],
        ],
        art="web",
    )
    for s in [-1, 1]:
        plate(
            "Guard inlay",
            "olive",
            [
                (498, 403),
                (510, 384),
                (579, 384),
                (643, 278),
                (650, 261),
                (676, 245),
                (684, 224),
                (695, 224),
                (711, 239),
                (724, 239),
                (731, 250),
                (719, 266),
                (694, 270),
                (677, 277),
                (619, 367),
                (607, 395),
                (597, 403),
            ],
            21 * s,
            28 * s,
            1.8,
            art="brace",
        )
        plate("Catch", "ink", rect(688, 245, 29, 8, 3), 27 * s, 29 * s, 0.85)
        for x, y, d in [(378, 371, 22), (515, 394, 28), (600, 375, 28), (720, 250, 28), (662, 269, 28)]:
            screw(x, y, d * s, 4.2)
        plate(
            "Well lip",
            "grey",
            [(312, 259), (359, 254), (380, 226), (396, 222), (390, 245), (368, 282), (302, 290)],
            22 * s,
            34 * s,
            2,
        )
    # Continuous palm swell with shallow finger scallops on its front edge.
    rings = []
    for y, x, w, r in [
        (220, 510, 61, 24),
        (234, 511, 49, 26),
        (250, 514, 38, 26),
        (267, 510, 40, 27),
        (279, 502, 44, 29),
        (295, 492, 41, 29),
        (306, 486, 44, 30),
        (324, 477, 42, 30),
        (337, 470, 45, 29),
        (352, 464, 43, 28),
        (368, 457, 43, 27),
        (381, 458, 46, 25),
        (386, 459, 39, 22),
    ]:

        def shape(t):
            return (1 if t >= 0 else -1) * abs(t) ** 0.71

        rings.append([point(x + w * shape(cos(i * pi / 10)), y, r * shape(sin(i * pi / 10))) for i in range(20)])
    loft("Palm swell", "rubber", rings)
    for s in [-1, 1]:
        plate(
            "Checkered palm",
            "grip",
            [
                (484, 240),
                (526, 240),
                (533, 250),
                (521, 281),
                (478, 363),
                (464, 373),
                (433, 367),
                (430, 354),
                (450, 308),
                (477, 267),
            ],
            21 * s,
            30 * s,
            2.9,
            art="checkering",
            steps=3,
        )


def forearm():
    global SHELL
    SHELL = "Receiver"
    plate(
        "Float tube",
        "ink",
        [(751, 129), (798, 116), (1191, 122), (1214, 145), (1214, 204), (1196, 226), (755, 226), (730, 218)],
        -28,
        28,
        5,
    )
    plate("Top cover", "steel", rect(863, 123, 337, 21, 4), -36, 36, 3)
    for j in range(19):
        plate("Vent ridge", "slate", rect(895 + j * 15.55, 118, 10, 7, 1), -19, 19, 1, steps=1)
    plate(
        "Fore-end keel",
        "steel",
        [(768, 210), (1194, 205), (1192, 222), (874, 237), (790, 237), (765, 227)],
        -36,
        36,
        2.2,
    )
    plate("Lower dock", "ink", rect(674, 222, 160, 21, 6), -20, 20, 2)
    for i in range(10):
        plate("Accessory land", "steel", rect(679 + 15.55 * i, 241, 10, 6.4, 1), -21, 21, 0.9, steps=1)
    vents = [slot(910, 155, 61, 13), slot(1017, 155, 61, 13), slot(1125, 155, 48, 13)]
    hand = [slot(x, 188, w, 16) for x, w in [(858, 46), (928, 55), (1000, 55), (1072, 55), (1140, 36)]]
    for s in (-1, 1):
        plate(
            "Vented upper",
            "grey",
            [(825, 142), (1191, 135), (1200, 165), (1193, 178), (900, 178), (881, 149), (839, 149)],
            27 * s,
            38 * s,
            1.6,
            holes=vents,
            art="vents",
        )
        SHELL = "ElectronicsHousing"
        plate(
            "Accessory seat",
            "ink",
            [(692, 211), (709, 196), (773, 196), (813, 170), (861, 168), (861, 219), (839, 225), (697, 225)],
            31 * s,
            45 * s,
            1.7,
        )
        plate("Bus cover", "slate", rect(708, 202, 132, 26, 5), 44 * s, 52 * s, 2, art="bus")
        for x in (718, 829):
            screw(x, 215, 52 * s, 4)
        SHELL = "Receiver"
        plate(
            "Thermal shield",
            "olive",
            [
                (788, 199),
                (811, 171),
                (1194, 171),
                (1204, 179),
                (1204, 204),
                (1198, 211),
                (885, 211),
                (875, 206),
                (829, 206),
                (820, 222),
                (799, 222),
                (788, 211),
            ],
            27 * s,
            44 * s,
            1.9,
            holes=hand,
            art="shield",
        )
        for x in (1149, 1166):
            screw(x, 188, 28 * s, 5.8)
        plate("End block", "steel", rect(927, 222, 113, 23, 4), 25 * s, 37 * s, 2.2)
        for x in (939, 983, 1027):
            screw(x, 233, 37 * s, 6.4)
        for i in range(3):
            plate("Shallow fins", "ink", rect(847 + i * 9, 202, 6, 21, 1), 36 * s, 46 * s, 1.1, steps=1)
    SHELL = "Suppressor"
    axial("Rear coupler", "steel", [(1182, 38), (1194, 44), (1200, 45)], n=32, bevel=1.2)
    # Slanted bands wrap over the crown and under the shroud.
    section = rect(-47, -52, 94, 104, 19)

    def jacket(label, finish, profile, bevel):
        rings = [[point(x - k * y, CENTER + y * r, d * r) for d, y in section] for x, k, r in profile]
        path = [(1190, 112), (1476, 112), (1485, 122), (1485, 206), (1476, 216), (1190, 216)]
        loft(label, finish, rings, bevel, art=("shroud", path, []) if label == "Shroud" else None)

    jacket("Shroud", "graphite", [(1188, 0, 0.88), (1198, 0, 1), (1469, 0, 1), (1482, 0, 0.94)], 3.5)
    jacket("Lock ring", "ink", [(1196, 0, 1.016), (1210, 0, 1.016)], 1.7)
    for i in range(5):
        x = 1249 + 15 * i
        jacket("Swept flute", "steel", [(x, 0.61, 1.014), (x + 10, 0.61, 1.014)], 1.05)
    axial(
        "End ferrule",
        "steel",
        [(1474, 47), (1483, 48), (1489, 44), (1492, 40), (1492, 29), (1488, 26), (1474, 26)],
        closed=True,
        bevel=0.8,
        n=40,
    )
    axial("Recess", "void", [(1480, 28), (1485, 28)], n=36)
    axial("Inner lip", "ink", [(1484, 22), (1487, 21), (1487, 15), (1484, 14)], closed=True, n=32, bevel=0)


def scope():
    global SHELL
    SHELL = "ScopeMount"
    plate(
        "Quick mount",
        "steel",
        [(482, 48), (694, 48), (717, 62), (708, 75), (583, 75), (566, 68), (482, 68)],
        -27,
        27,
        2,
    )
    plate("Foot", "graphite", rect(558, 66, 165, RAIL - 66, 4), -24, 24, 1.5)
    for s in [-1, 1]:
        for x in [574, 691]:
            plate("Rail clamp", "ink", rect(x, 66, 26, 30, 3), 20 * s, 33 * s, 1.7)
            screw(x + 13, 80, 33 * s, 7)
    SHELL = "ScopeBody"
    plate(
        "Sensor housing",
        "graphite",
        [
            (423, 4),
            (450, -24),
            (552, -24),
            (582, -32),
            (617, -31),
            (631, -23),
            (765, -19),
            (773, -14),
            (755, 46),
            (750, 54),
            (453, 54),
            (424, 34),
        ],
        -34,
        34,
        6,
        art="optic",
        steps=3,
    )
    for s in (-1, 1):
        plate(
            "Top bonnet",
            "slate",
            [(422, 2), (444, -24), (539, -24), (571, -8), (555, 8), (441, 8), (428, 13)],
            32 * s,
            41 * s,
            2.8,
            art="stripes",
        )
        plate(
            "Control bezel",
            "steel",
            [(431, 23), (547, 23), (569, 36), (560, 44), (452, 44), (431, 34)],
            32 * s,
            40 * s,
            1.6,
            art="keys",
        )
        screw(447, 34, s * 40, 4.2)
        indicators(466, 34, s * 40)
        plate(
            "Hood surround",
            "slate",
            [(571, 15), (601, -20), (775, -20), (787, -11), (785, 4), (770, 45), (759, 54), (604, 54), (579, 40)],
            32 * s,
            42 * s,
            2.4,
            holes=[[(601, 23), (624, -10), (769, -10), (774, -5), (761, 37), (755, 43), (626, 43)]],
            art="hood",
        )
        plate(
            "Sensor bay",
            "ink",
            [(617, 19), (635, -9), (763, -9), (750, 41), (633, 41), (617, 32)],
            33 * s,
            36 * s,
            1.8,
            art="sensor",
        )
        screw(598, -4, 42 * s, 4.2)
        screw(607, 43, 42 * s, 3.7)
        plate("Brow switch", "ink", rect(569, -25, 31, 9, 2), 32 * s, 37 * s, 1.2)
    # Raised control island, sensor seam and rubber keys visible in first person.
    plate("Crown seal", "ink", [(639, -23), (752, -21), (754, -17), (635, -18)], -26, 26, 1.5)
    plate("Top plate", "steel", [(642, -24), (747, -22), (747, -20), (642, -21)], -24, 24, 1.1)
    for i in range(3):
        plate("Raised control", "rubber", rect(561 + i * 20, -35, 16, 9, 2), -11, 11, 1.8)
    plate("Meter line", "nickel", rect(585, -35.7, 8, 2), -1, 1, 0.25)
    # Camera-facing ocular rim is open at the existing thermal display.
    SHELL = "ScopeEyepiece"
    axial(
        "Eyecup",
        "rubber",
        [
            (PAD, 31),
            (PAD + 1, 34),
            (PAD + 4, 35),
            (PAD + 12, 35),
            (PAD + 14, 32),
            (PAD + 19, 32),
            (PAD + 21, 28),
            (PAD + 21, 24.6),
            (PAD + 2, 24.6),
            (PAD, 26),
        ],
        EYE,
        48,
        closed=True,
    )
    axial(
        "Dioptre",
        "steel",
        [(417, 32), (423, 33), (427, 36), (439, 36), (443, 32), (443, 25), (417, 25)],
        EYE,
        48,
        closed=True,
        bevel=0.7,
    )
    axial(
        "Display seal",
        "ink",
        [(PAD + 0.1, 26), (PAD + 0.1, 23.6), (418, 23.6), (418, 26)],
        EYE,
        48,
        closed=True,
        bevel=0.35,
    )
    axial(
        "Eyecup lip",
        "ink",
        [(PAD + 0.2, 32), (PAD - 0.3, 31), (PAD - 0.3, 30.3), (PAD + 0.2, 29.8)],
        EYE,
        48,
        closed=True,
    )
    axial("Ocular register", "nickel", [(415, 32.5), (416.8, 32.5), (416.8, 31), (415, 31)], EYE, 48, closed=True)
    axial("Display glass", "glass", [(411, 3), (411.4, 10), (412.6, 17), (414.2, 22), (416, 25), (425, 25)], EYE, 48)
    for i in range(28):
        a = 2 * pi * i / 28
        section = [(32, -1.55), (35, -1.3), (35, 1.3), (32, 1.55)]
        rings = [
            [point(x, EYE + y * cos(a) - d * sin(a), y * sin(a) + d * cos(a)) for y, d in section] for x in (417, 426)
        ]
        loft("Ocular rib", "ink", rings, 0)
    SHELL = "ScopeFrontLens"
    axial(
        "Sun hood",
        "ink",
        [(743, 33), (782, 33), (787, 31), (787, 25), (745, 25)],
        EYE,
        40,
        closed=True,
        bevel=1,
        slope=0.28,
    )
    axial(
        "Front filter",
        "glass",
        [(770, 26), (777, 26), (779, 22), (780.6, 17), (781.6, 10), (782, 3)],
        EYE,
        40,
        slope=0.28,
    )
    SHELL = "ScopeKnob"
    for y, r, h, finish in [
        (-21, 28, 7, "steel"),
        (-27, 23, 4, "ink"),
        (-31, 25, 11, "steel"),
        (-42, 22, 2, "graphite"),
    ]:
        loft(
            "Focus dial",
            finish,
            [[point(513 + r * cos(i * pi / 20), z, r * sin(i * pi / 20)) for i in range(40)] for z in (y, y - h)],
            0.75,
        )
    for i in range(24):
        a = i * pi / 12
        rings = [
            [
                point(513 + x * cos(a) - d * sin(a), y, x * sin(a) + d * cos(a))
                for x, d in [(24, -1.8), (26, -1.5), (26, 1.5), (24, 1.8)]
            ]
            for y in (-32, -41)
        ]
        loft("Dial grip", "ink", rings, 0)
    plate("Dial witness", "nickel", rect(493, -45, 18, 1.2, 0.3), -1.3, 1.3, 0.32, steps=1)


def build(out, pale=False):
    if out.is_relative_to(HERE.parents[2]):
        raise ValueError("Use a staging folder outside the project")
    if bpy.data.filepath or bpy.data.is_dirty:
        raise RuntimeError("Start an empty factory Blender session")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    out.mkdir(parents=True, exist_ok=True)
    stock()
    action()
    lower()
    forearm()
    scope()
    coatings.bake(out, PARTS, point, pale)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :]
    build(Path(args[0]).resolve(), "--pale" in args)
