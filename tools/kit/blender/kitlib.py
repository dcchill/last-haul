"""
Shared code for the Enhanced Stylized Realism kit and props, on top of the hard-prop library
(tools/props/blender/propkit.py): same authoring frame (x right, y up, z front, metres),
primitives and floating checks.

What it adds: PBR library keys as material names, metre UVs and tangents, smooth shading with
hard edges, mitred wall ribbons, a coplanar-face check, collision boxes and lights written to
data/kit.json instead of into the GLB, and per-asset budgets from GEOMETRY_STANDARDS.md.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "props", "blender"))
sys.dont_write_bytecode = True

import propkit  # noqa: E402

# GEOMETRY_STANDARDS.md section 1: (triangles min, max, material slots). Ceilings only.
CLASSES = {
    "architecture": (4, 1000, 3),
    "small": (4, 600, 2),
    "medium": (4, 2000, 3),
    "large": (4, 5000, 5),
}
# Phase 2 assets over a version 3 ceiling, held at what they were built with until the
# Phase 3 rework. tests/test_kit.gd holds the same list; remove an entry once it fits.
OVER_BUDGET = {
    "office_desk": 6898, "electrical_panel": 4800, "storage_container": 4500, "medical_cart": 2500,
    "industrial_wall_lamp": 1500, "microscope": 1499, "kit_inst_ceiling_grid_240": 1004,
}


def ceiling(name, cls):
    return max(CLASSES[cls][1], OVER_BUDGET.get(name, 0))
SHARP = math.radians(35.0)


def _linear(hex_colour):
    out = []
    for i in (0, 2, 4):
        v = int(hex_colour[i:i + 2], 16) / 255
        out.append(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4)
    return tuple(out)


def _register_pbr():
    data = json.load(open(os.path.join(ROOT, "data", "pbr_materials.json"), encoding="utf8"))
    for family, d in data["families"].items():
        for colour, value in d["colours"].items():
            for variant in data["variants"]:
                tail = "" if variant == "clean" else "@" + variant
                propkit.MATS["pbr_%s_%s%s" % (family, colour, tail)] = _linear(value)


_register_pbr()


def normal2(d):
    """Front (+offset) side of a run heading d = (x, z): +z for a run along +x."""
    return Vector((-d[1], d[0]))


class Asset(propkit.Model):
    def __init__(self, name, cls, group, anchors="floor"):
        super().__init__(name)
        self.cls, self.group, self.anchors = cls, group, anchors
        self.boxes = []            # collision: (centre, size)
        self.surface, self.pen = "metal", 25.0
        self.lights = []
        self.info = {}             # extra fields for data/kit.json (opening, length...)
        self.shade = 0.0           # share of the painted wear/occlusion vertex shade to keep

    # ------------------------------------------------------------ authoring

    def col(self, c, size):
        self.boxes.append((tuple(c), tuple(size)))

    def solid(self, mat, c, size, ch=0.0, rot=(0, 0, 0), col=False, skip=""):
        self.body.box(mat, c, size, ch, rot, skip)
        if col:
            self.col(c, size)

    def lamp(self, pos, colour, energy, reach, kind="omni"):
        self.lights.append(dict(pos=list(pos), colour=colour, energy=energy, range=reach, type=kind))

    def ribbon(self, path, near, far, y0, y1, front, back=None, ends=None, top=None,
               bottom=True, part=None):
        """A band following a plan polyline [(x, z), ...], from offset `near` to `far` towards the
        front side (offsets may be negative), between heights y0 and y1. Joints are mitred, so
        corners are one clean piece. `front` is the face at `far`; `back` the face at `near`,
        left out when it lies against a wall (None)."""
        part = part or self.body
        pts = [Vector(p) for p in path]
        dirs = [(pts[i + 1] - pts[i]).normalized() for i in range(len(pts) - 1)]
        mitre = []
        for i in range(len(pts)):
            a = normal2(dirs[max(i - 1, 0)])
            b = normal2(dirs[min(i, len(dirs) - 1)])
            mitre.append((a + b) / (1.0 + a.dot(b)))

        def v(i, off, y):
            p = pts[i] + mitre[i] * off
            return Vector((p.x, y, p.y))
        ends = ends or front or back
        top = top or ends
        faces = []

        def quad(mat, q, hint):
            faces.append((part._toward(q, hint), mat, 0.0))
        for i, d in enumerate(dirs):
            n = normal2(d)
            n3 = Vector((n.x, 0, n.y))
            j = i + 1
            if front:
                quad(front, [v(i, far, y0), v(j, far, y0), v(j, far, y1), v(i, far, y1)], n3)
            if back:
                quad(back, [v(i, near, y0), v(j, near, y0), v(j, near, y1), v(i, near, y1)], -n3)
            quad(top, [v(i, near, y1), v(j, near, y1), v(j, far, y1), v(i, far, y1)], Vector((0, 1, 0)))
            if bottom:
                quad(ends, [v(i, near, y0), v(j, near, y0), v(j, far, y0), v(i, far, y0)], Vector((0, -1, 0)))
        for i, d, s in ((0, dirs[0], -1), (len(pts) - 1, dirs[-1], 1)):
            quad(ends, [v(i, near, y0), v(i, far, y0), v(i, far, y1), v(i, near, y1)], Vector((d.x, 0, d.y)) * s)
        part._emit(faces)

    def ribbon_cols(self, path, near, far, y0, y1):
        """Axis-aligned collision boxes for each straight leg of a ribbon."""
        for i in range(len(path) - 1):
            a, b = Vector(path[i]), Vector(path[i + 1])
            n = normal2((b - a).normalized())
            xs, zs = [], []
            for p in (a, b):
                for off in (near, far):
                    q = p + n * off
                    xs.append(q.x)
                    zs.append(q.y)
            self.col(((min(xs) + max(xs)) / 2, (y0 + y1) / 2, (min(zs) + max(zs)) / 2),
                     (max(xs) - min(xs), y1 - y0, max(zs) - min(zs)))

    # ------------------------------------------------------------ checks

    def materials(self):
        return sorted({f[1] for p in self.parts for f in p.faces})

    def coplanar(self):
        """Faces of different materials looking the same way in the same plane and overlapping:
        they would z-fight."""
        planes = {}
        for p in self.parts:
            for pts, mat, _ in p.faces:
                n = Vector((0, 0, 0))
                for i in range(len(pts)):
                    n += pts[i].cross(pts[(i + 1) % len(pts)])
                if n.length < 1e-9:
                    continue
                n.normalize()
                key = tuple(round(c, 2) for c in n)
                planes.setdefault(key, []).append((n.dot(pts[0]), pts, mat, n))
        found = []
        for group in planes.values():
            group.sort(key=lambda f: f[0])
            for i, (d, pts, mat, n) in enumerate(group):
                for e, other, mat2, _ in group[i + 1:]:
                    if e - d > 0.0019:
                        break
                    if mat != mat2 and _overlap(pts, other, n):
                        found.append("coplanar %s %s and %s %s, normal %s" % (mat, tuple(tuple(round(c, 3) for c in p) for p in pts[:3]), mat2, tuple(tuple(round(c, 3) for c in p) for p in other[:3]), tuple(round(c, 2) for c in n)))
        return found[:4]

    def check(self, bounds):
        lo_t, _, slots = CLASSES[self.cls]
        hi_t = ceiling(self.name, self.cls)
        out = self.problems(dict(min=list(bounds[0]), max=list(bounds[1]), mats=[]), (lo_t, hi_t), False)
        if len(self.materials()) > slots:
            out.append("%d materials, %s allows %d: %s" % (len(self.materials()), self.cls, slots, self.materials()))
        return out + self.coplanar()

    # ------------------------------------------------------------ output

    def paint(self):
        if self.shade <= 0.0:
            return [[1.0] * len(f[0]) for p in self.parts for f in p.faces]
        return [[1.0 - (1.0 - s) * self.shade for s in row] for row in super().paint()]

    def write(self, path):
        self.build([])
        for ob in self.objects.values():
            me = ob.data
            if me is None:
                continue
            for poly in me.polygons:
                poly.use_smooth = True
            me.set_sharp_from_angle(angle=SHARP)
            _weld(me)
        bpy.ops.object.select_all(action="DESELECT")
        for o in [self.root, *self.objects.values()]:
            o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                                  export_texcoords=True, export_normals=True, export_tangents=True,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                                  export_active_vertex_color_when_no_material=True, export_animations=False)

    def record(self, path):
        lo, hi = self.bounds()
        r = lambda v: [round(float(c), 4) for c in v]
        out = dict(group=self.group, cls=self.cls, anchor=self.anchors,
                   path="res://" + os.path.relpath(path, ROOT).replace("\\", "/"),
                   min=r(lo), max=r(hi), tris=self.tris(), materials=self.materials(),
                   boxes=[[r(c), r(s)] for c, s in self.boxes], surface=self.surface, pen=self.pen)
        if self.lights:
            out["lights"] = self.lights
        out.update(self.info)
        return out


def _weld(me):
    """Merges coincident vertices so smooth shading and mesh LODs work across faces."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    # tangents need triangles or quads
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bm.to_mesh(me)
    bm.free()
    me.set_sharp_from_angle(angle=SHARP)


def _overlap(a, b, n):
    """Do two coplanar polygons share area? Separating-axis test in the plane (convex faces)."""
    u = n.orthogonal().normalized()
    v = n.cross(u)
    pa = [(p.dot(u), p.dot(v)) for p in a]
    pb = [(p.dot(u), p.dot(v)) for p in b]
    for poly in (pa, pb):
        for i in range(len(poly)):
            ex, ey = poly[i][0] - poly[i - 1][0], poly[i][1] - poly[i - 1][1]
            length = math.hypot(ex, ey)
            if length < 1e-6:
                continue
            ax, ay = -ey / length, ex / length
            sa = [x * ax + y * ay for x, y in pa]
            sb = [x * ax + y * ay for x, y in pb]
            if min(max(sa), max(sb)) - max(min(sa), min(sb)) < 0.002:
                return False
    return True


def load_index():
    path = os.path.join(ROOT, "data", "kit.json")
    return json.load(open(path, encoding="utf8")) if os.path.exists(path) else {}


def save_index(index):
    with open(os.path.join(ROOT, "data", "kit.json"), "w", encoding="utf8", newline="\n") as f:
        f.write("{\n")
        keys = sorted(index)
        for i, k in enumerate(keys):
            f.write("\t%s: %s%s\n" % (json.dumps(k), json.dumps(index[k]), "," if i < len(keys) - 1 else ""))
        f.write("}\n")
