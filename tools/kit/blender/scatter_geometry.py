"""Geometry shared by the loose dressing generators. Coordinates and dimensions are metres."""

import itertools
from math import cos, sin, tau
from random import Random

from mathutils import Vector
from props import MODULES, prop

STEEL = "pbr_steel_dark"
RUST = STEEL + "@rusted"
ZINC = "pbr_steel_galvanised"
BRASS = "pbr_steel_brass"
CONCRETE = "pbr_concrete_grey"
PLASTER = "pbr_drywall_cream"
GYPSUM = "pbr_concrete_light"
RUBBER = "pbr_rubber_black"
WOOD = "pbr_wood_pine"
BARK = "pbr_wood_dark"
PAPER = "pbr_paper_offwhite"
BOARD = "pbr_paper_kraft"
INK = "pbr_paper_ink"
LEAF = "pbr_foliage_green"
OLIVE = "pbr_foliage_olive"
STRAW = "pbr_foliage_straw"
DRY = "pbr_foliage_dry"
SOIL = "pbr_soil_brown"
PLASTIC = "pbr_plastic_grey"
WHITE = "pbr_plastic_white"
BLACK = "pbr_plastic_black"
GLASS = "pbr_glass_clear"
GREEN_GLASS = "pbr_glass_green"
CERAMIC = "pbr_tile_white"
ENAMEL = "pbr_metal_painted_white"


def scatter(size, cls="small", anchor="floor", surface="wood", boxes=()):
    """Register a piece and check its measured size against the design dimensions."""

    def register(make):
        name = make.__name__
        assert name not in MODULES, name

        @prop(name, cls, None, anchor)
        def build(asset):
            make(asset.body, Random(name))
            lo, hi = asset.bounds()
            for axis, target in enumerate(size):
                measured = hi[axis] - lo[axis]
                assert abs(measured - target) <= max(0.012, target * 0.27), (
                    name,
                    tuple(round(v, 3) for v in hi - lo),
                    size,
                )
            if anchor == "floor":
                assert abs(lo.y) <= 0.012, (name, lo.y)
            elif anchor == "wall":
                assert abs(lo.z) <= 0.012, (name, lo.z)
            asset.shade = 0.0
            asset.surface = surface
            asset.pen = {"wood": 8.0, "metal": 12.0, "concrete": 24.0}[surface]
            for centre, extent in boxes:
                asset.col(centre, extent)

        return make

    return register


def faces(part, mat, polygons):
    part._emit([(polygon, mat, 0.0) for polygon in polygons])


def ring(x, y, z, radius, count=12, start=0.0):
    return [
        Vector((x + radius * cos(start + tau * i / count), y, z + radius * sin(start + tau * i / count)))
        for i in range(count)
    ]


def connect(a, b):
    return [(a[i], b[i], b[(i + 1) % len(a)], a[(i + 1) % len(a)]) for i in range(len(a))]


def bowl(part, mat, profile, sides=12):
    """Revolved profile, bottom to rim and back down the inside. Caps face outward."""
    rings = [ring(0, y, 0, r, sides) for r, y in profile]
    polygons = [rings[0]]
    for outer, inner in itertools.pairwise(rings):
        polygons.extend(connect(outer, inner))
    polygons.append(rings[-1][::-1])
    faces(part, mat, polygons)


def sweep(part, mat, points, radius, sides=6, closed=False, end_radius=None):
    """Continuous rings through a bent piece of wire, hose, or tubing."""
    pts = [Vector(p) for p in points]
    rings = []
    for i, pos in enumerate(pts):
        prev = pts[(i - 1) % len(pts)] if closed or i else pts[0]
        nxt = pts[(i + 1) % len(pts)] if closed or i < len(pts) - 1 else pts[-1]
        along = (nxt - prev).normalized()
        ref = Vector((0, 1, 0)) if abs(along.y) < 0.92 else Vector((0, 0, 1))
        u = along.cross(ref).normalized()
        v = along.cross(u)
        r = radius if end_radius is None else radius + (end_radius - radius) * i / (len(pts) - 1)
        rings.append([pos + r * (u * cos(tau * j / sides) + v * sin(tau * j / sides)) for j in range(sides)])
    polygons = []
    for i in range(len(rings) if closed else len(rings) - 1):
        polygons.extend(q[::-1] for q in connect(rings[i], rings[(i + 1) % len(rings)]))
    if not closed:
        polygons.extend([rings[0][::-1], rings[-1]])
    faces(part, mat, polygons)


def prism(part, mat, outline, height, top=None, bevel=0.0):
    """An irregular convex fragment with a raised (optionally chamfered) upper face."""
    bottom = [Vector(p) for p in outline]
    centre = sum(bottom, Vector()) / len(bottom)
    shoulder = [p + Vector((0, height - bevel, 0)) for p in bottom]
    upper = [p.lerp(centre, 0.16 if bevel else 0) + Vector((0, height, 0)) for p in bottom]
    # Outline order is counter-clockwise when viewed from below.
    polygons = [bottom]
    polygons.extend(connect(bottom, shoulder if bevel else upper))
    if bevel:
        polygons.extend(connect(shoulder, upper))
    if top:
        faces(part, mat, polygons)
        faces(part, top, [upper[::-1]])
    else:
        faces(part, mat, polygons + [upper[::-1]])


def chip(part, rng, mat, pos, size, top=None, count=5, bevel=0.0, rough=0.0):
    x, y, z = pos
    w, h, d = size
    angle = rng.uniform(0, tau)
    outline = []
    for i in range(count):
        t = angle + tau * i / count
        radial = rng.uniform(0.76, 1.0)
        outline.append((x + cos(t) * w * 0.5 * radial, y, z + sin(t) * d * 0.5 * radial))
    if rough == 0:
        prism(part, mat, outline, h, top, bevel)
        return
    bottom = [Vector(q) for q in outline]
    centre = Vector((x, y, z))
    shoulder = [q + Vector((0, h - bevel - rng.uniform(0, rough), 0)) for q in bottom]
    upper = [q.lerp(centre, rng.uniform(0.15, 0.39)) + Vector((0, bevel, 0)) for q in shoulder]
    peak = sum(upper, Vector()) / len(upper) + Vector((0, rough * 0.31, 0))
    faces(
        part,
        mat,
        [bottom]
        + connect(bottom, shoulder)
        + connect(shoulder, upper)
        + [(upper[i], peak, upper[(i + 1) % count]) for i in range(count)],
    )


def sheet(part, mat, points, triangles):
    """Thin torn stock with both sides visible. Shared ridges form the folds."""
    points = [Vector(v) for v in points]
    normals = [Vector() for _ in points]
    for i, j, k in triangles:
        normal = (points[j] - points[i]).cross(points[k] - points[i])
        for index in (i, j, k):
            normals[index] += normal
    back = [v - n.normalized() * 0.0002 for v, n in zip(points, normals)]
    polygons = [[points[i] for i in tri] for tri in triangles]
    polygons.extend([back[i] for i in reversed(tri)] for tri in triangles)
    faces(part, mat, polygons)


def scrap(part, mat, pos, w, d, lift, angle=0.0):
    pts = [
        (-0.5, 0, -0.48),
        (0.11, 0.55, -0.48),
        (0.5, 0.25, -0.39),
        (0.46, 1, 0.43),
        (0.04, 0.2, 0.32),
        (-0.44, 0.15, 0.49),
        (0.02, 0.4, -0.02),
    ]
    c, s = cos(angle), sin(angle)
    points = [
        (pos[0] + x * w * c - z * d * s, pos[1] + y * lift, pos[2] + x * w * s + z * d * c) for x, y, z in pts
    ]
    sheet(part, mat, points, [(i, (i + 1) % 6, 6) for i in range(6)])
