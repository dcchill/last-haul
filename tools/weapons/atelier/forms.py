"""Closed, nonfunctional art volumes in an image plane. No scene imports or mirror stack."""

import math
from collections import Counter

import bpy
import numpy as np
from mathutils import Vector

KINDS = ("symmetric", "asymmetric", "partially symmetric", "unverified")
# A centered visual section can be approved without authorizing a mirror of any sibling.
SYMMETRIC, ASYMMETRIC, PARTIAL, UNKNOWN = KINDS


def check_sides(points, kind, side, approved=False):
    """Inspect the authored vertices, including multiplicity, without applying a correction."""
    if kind not in KINDS or side not in ("both", "left", "right"):
        raise ValueError("Invalid component classification")
    if approved and kind != SYMMETRIC:
        raise ValueError("Only explicit symmetric artwork may have symmetry approval")
    x = np.asarray(points)[:, 0]
    if (side == "left" and x.max() >= 0) or (side == "right" and x.min() <= 0):
        raise ValueError(f"Artwork crossed its {side} boundary")
    a = np.rint(np.array(points) * 1e6).astype(int)
    mirrored = Counter(map(tuple, a * [-1, 1, 1]))
    unmatched = sum((Counter(map(tuple, a)) - mirrored).values())
    if kind == SYMMETRIC and unmatched:
        raise ValueError(f"Symmetric outline has {unmatched} unmatched vertices")
    if kind == ASYMMETRIC and not unmatched:
        raise ValueError("Unique relief has become symmetric")
    return unmatched


class Forms:
    """Artwork is grouped for inspection first. Batching happens only during GLB export."""

    def __init__(self, project, detailed=False):
        self.project = project
        self.detailed = detailed
        self.objects = []
        self.report = {}
        self.group = None

    def route(self, node, companion=None):
        self.group = node, companion

    def solid(self, name, vertices, faces, finish, kind=UNKNOWN, side="both", edge=0, soft=42, approve=False):
        import bmesh  # Registered by bpy on first import.

        if name in self.report or self.group is None:
            raise ValueError(f"Invalid or duplicate art region {name}")
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([self.project(*p) for p in vertices], [], faces)
        mesh.update()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        if edge and self.detailed:
            bm.normal_update()
            corners = [e for e in bm.edges if e.calc_face_angle(0) > math.radians(38)]
            bmesh.ops.bevel(
                bm,
                geom=corners,
                offset=edge * self.project.unit,
                segments=2,
                affect="EDGES",
                clamp_overlap=True,
            )
        bm.normal_update()
        if any(not e.is_manifold or not e.is_contiguous for e in bm.edges):
            raise ValueError(f"{name} is open or inconsistently wound")
        if bm.calc_volume(signed=True) <= 0 or min(f.calc_area() for f in bm.faces) < 1e-13:
            raise ValueError(f"{name} is inverted or degenerate")
        for face in bm.faces:
            face.smooth = True
        for e in bm.edges:
            e.smooth = e.calc_face_angle() < math.radians(soft)
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        mesh.calc_loop_triangles()
        coords = [tuple(v.co) for v in mesh.vertices]
        try:
            unmatched = check_sides(coords, kind, side, approve)
        except ValueError as error:
            raise ValueError(f"{name}: {error}") from error
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        node, companion = self.group
        row = {
            "node": node,
            "companion": companion or "",
            "finish": finish,
            "symmetry": kind,
            "side": side,
            "approved_for_symmetry": approve,
            "unmatched": unmatched,
            "vertices": len(coords),
            "triangles": len(mesh.loop_triangles),
        }
        for k, v in row.items():
            obj[k] = v
        self.report[name] = row
        self.objects.append(obj)
        return obj

    def rings(self, name, rings, finish, **options):
        n = len(rings[0])
        if len(rings) < 2 or n < 3 or any(len(r) != n for r in rings):
            raise ValueError(f"Invalid section count for {name}")
        faces = [list(reversed(range(n))), list(range((len(rings) - 1) * n, len(rings) * n))]
        for j in range(0, (len(rings) - 1) * n, n):
            for i in range(n):
                a, b = j + i, j + (i + 1) % n
                faces.append((a, b, b + n, a + n))
        return self.solid(name, [p for ring in rings for p in ring], faces, finish, **options)

    def panel(self, name, shape, left, right, finish, **options):
        return self.rings(
            name, [[(u, v, depth) for u, v in shape] for depth in (left, right)], finish, **options
        )

    def sweep(self, name, stations, finish, n=16, power=1.0, **options):
        """Loft oblique sections. Each station gives two profile points, radius, optional offset."""

        def unit(x):
            return math.copysign(abs(x) ** power, x) if abs(x) > 1e-8 else 0

        sections = []
        for u, v, end_u, end_v, radius, *offset in stations:
            ring = []
            for i in range(n):
                angle = math.tau * i / n
                t = 0.5 + 0.5 * unit(math.cos(angle))
                ring.append(
                    (
                        u + (end_u - u) * t,
                        v + (end_v - v) * t,
                        (offset[0] if offset else 0) + radius * unit(math.sin(angle)),
                    )
                )
            sections.append(ring)
        return self.rings(name, sections, finish, **options)

    def band(self, name, profile, finish, **opts):
        return self.sweep(name, [(u, a, u, b, *r) for u, a, b, *r in profile], finish, **opts)

    def stroke(self, name, points, radius, depth, finish, width=None, **options):
        sections = []
        for i, point in enumerate(points):
            vec = Vector(points[min(i + 1, len(points) - 1)]) - Vector(points[max(i - 1, 0)])
            du, dv = vec.normalized()
            x, y = point
            sections.append(
                (x - dv * radius, y + du * radius, x + dv * radius, y - du * radius, width or radius, depth)
            )
        return self.sweep(name, sections, finish, **options)


def empty():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
