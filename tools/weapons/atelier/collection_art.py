"""Original game artwork. Image-space brushes for the eight roster studies."""

import functools
import math
import operator

import numpy as np
from forms import ASYMMETRIC, PARTIAL, SYMMETRIC, Forms

# Visual layers. Surface routing in collection.py retains the game's original material keys.
BASE, DARK, POLISH, MOLD, GRAIN, MATTE, PAINT, INK, RUBBER = range(9)
KEYS = ("Shell", "Recess", "Polish", "Moulded", "Timber", "Stipple", "Coating", "Print", "Rubber")
CENTER = {"kind": SYMMETRIC, "approve": True}
LEFT = {"side": "left", "kind": ASYMMETRIC}
RIGHT = {"side": "right", "kind": ASYMMETRIC}


class Canvas:
    """Map a drawing to its existing visual envelope. No input vertex data."""

    def __init__(self, interface, horizon, height=1, width=1):
        lo, hi = interface["bounds_min"], interface["bounds_max"]
        self.unit = (hi[2] - lo[2]) / 1000
        self.origin, self.center = -lo[2], horizon
        self.scale, self.depth = height, width

    def __call__(self, u, v, w):
        return (
            w * self.unit * self.depth,
            self.origin - u * self.unit,
            (self.center - v) * self.unit * self.scale,
        )


class Art(Forms):
    def __init__(self, board, detail, alternate=False):
        super().__init__(board, detail)
        self.alternate = alternate
        self.layer = ""
        self.scope = "both"
        self.n = 0

    def at(self, node, stem="", kind="both"):
        self.route(node, stem)
        self.layer, self.scope = node, kind

    def solid(self, name, vertices, faces, finish, **options):
        self.n += 1
        tag = f"{self.n:03d} {name}"
        obj = super().solid(tag, vertices, faces, KEYS[finish], **options)
        obj["edition"] = self.report[tag]["edition"] = self.scope
        return obj

    def plate(self, points, depth, color=BASE, edge=1.1, offset=0, name="Contour", **flags):
        if offset and not flags:
            flags = LEFT if offset < 0 else RIGHT
        return self.panel(name, points, offset - depth, offset + depth, color, edge=edge, **flags)

    def strip(self, sections, color=BASE, power=0.48, steps=20, name="Fairing", **flags):
        return self.band(name, sections, color, n=steps if self.detailed else 12, power=power, **flags)

    def line(self, points, radius, color=BASE, z=0, width=None, steps=12, name="Beading", **flags):
        if z and not flags:
            flags = LEFT if z < 0 else RIGHT
        return self.stroke(
            name, points, radius, z, color, width=width, n=steps if self.detailed else 8, **flags
        )

    def disc(self, x, y, z, r, color=POLISH, thick=1.8, steps=20, name="Inset"):
        rings = []
        sign = 1 if z > 0 else -1
        steps = steps if self.detailed else 10
        for p, s in [(-0.8, 0.95), (0.32, 1), (0.8, 0.91), (1, 0.74)]:
            rings.append(
                [
                    (x + r * s * math.cos(t), y + r * s * math.sin(t), z + sign * p * thick)
                    for t in np.arange(steps) * (math.tau / steps)
                ]
            )
        return self.rings(name, rings, color, **(LEFT if z < 0 else RIGHT))

    def ribbon(self, sections, color, steps=20, power=0.42, name="Taper", **flags):
        return self.sweep(name, sections, color, n=steps if self.detailed else 12, power=power, **flags)

    def loop(self, x, y, r, z, thick=1.7, aspect=0.6, color=BASE, angle=0, name="Loop"):
        a, b = math.cos(angle), math.sin(angle)
        # A closed stroke with a continuous tangent through its join.
        rings = []
        n = 28 if self.detailed else 14
        m = 10 if self.detailed else 6
        for i in range(n):
            t = math.tau * i / n
            cs, sn = math.cos(t), math.sin(t)
            ring = []
            for j in range(m):
                q = math.tau * j / m
                dx, dy = cs * (r + thick * math.cos(q)), sn * (aspect * r + thick * math.cos(q))
                ring.append((x + a * dx - b * dy, y + b * dx + a * dy, z + thick * math.sin(q)))
            rings.append(ring)
        faces = [
            (i * m + j, i * m + (j + 1) % m, ((i + 1) % n) * m + (j + 1) % m, ((i + 1) % n) * m + j)
            for i in range(n)
            for j in range(m)
        ]
        flags = LEFT if z < 0 else RIGHT if z > 0 else CENTER
        return self.solid(name, functools.reduce(operator.iadd, rings, []), faces, color, **flags)


def arc(a, b, c, n):
    return [
        tuple(((1 - t) ** 2 * np.array(a) + 2 * t * (1 - t) * np.array(b) + t * t * np.array(c)).tolist())
        for t in np.linspace(0, 1, n)
    ]


def fluted(a, left, right, depth, fields, color, line_color=DARK):
    """Curved graphic field with tapering ends and photo-specific flute placement."""
    n = 12 if a.detailed else 5
    l, r = arc(*left, n), arc(*right, n)
    body = [(*p, *q, depth) for p, q in zip(l, r)]
    a.ribbon(body, color, 24, 0.26, "Drawn arc", kind=PARTIAL)
    if not a.detailed:
        return
    for side in [-1, 1]:
        for ratio in fields:
            points = [(x + (xx - x) * ratio, y + (yy - y) * ratio) for (x, y), (xx, yy) in zip(l, r)]
            a.line(points[1:-1], 2.45, line_color, depth * side - 0.45 * side, 1.6, 10, "Channel")
            a.line([(x + 2, y) for x, y in points[1:-1]], 0.92, color, depth * side, 0.82, 8, "Channel edge")
    # Extend the outer binding past the last cap. Coplanar ends caused a diagonal in Cycles.
    a.ribbon(
        [
            (l[-1][0], l[-1][1] + 0.8, r[-1][0], r[-1][1] + 0.8, depth + 0.9),
            (l[-1][0] + 0.2, l[-1][1] - 4.5, r[-1][0] + 0.2, r[-1][1] - 4.5, depth + 0.9),
        ],
        DARK,
        24,
        0.26,
        "Rolled lip",
    )


def stud(a, x, y, z, r, finish=BASE):
    a.disc(x, y, z, r, finish, 2.1)
    if a.detailed:
        a.disc(x, y, z + math.copysign(2, z), r * 0.43, DARK, 0.75, 14, "Recess")
