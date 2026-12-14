"""
Shared library for the hard prop models.

Props are authored in the game's frame, in metres: x right, y up, z towards the viewer (the front).
to_blender() turns that into Blender's Z-up space with the front on -Y, and the glTF exporter turns
it back. Material names are Mats keys (scripts/art/mats.gd), so the game supplies the textures.

A Model holds named parts. Moving parts have a pivot and say how they open; the game bakes them
into one mesh, closed or open (scripts/art/prop_models.gd). Wear is painted automatically into
vertex colours, 0..1: worn chamfers and tops are light, undersides and crevices dark.
"""
import math
import os
import re

import bpy
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import tessellate_polygon

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))


def to_blender(p):
    return Vector((p[0], -p[2], p[1]))


def load_mats():
    """Mats key -> linear review colour, read from mats.gd so the two never drift."""
    src = open(os.path.join(ROOT, "scripts", "art", "mats.gd"), encoding="utf8").read()
    out = {}
    for key, rgb in re.findall(r'"(\w+)": \[Color\(([\d., ]+)\)', src):
        c = [float(v) for v in rgb.split(",")][:3]
        out[key] = tuple((v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4) for v in c)
    return out


MATS = load_mats()


class Part:
    def __init__(self, model, name, pivot):
        self.model, self.name, self.pivot = model, name, Vector(pivot)
        self.faces = []        # (points, material, wear) in prop space
        self.round_faces = []  # ranges of connected side walls, excluding caps
        self.prims = []        # (min, max) of every primitive, for the floating check
        self.open = None
        self._stack = [Matrix.Identity(4)]

    # ------------------------------------------------------------ frames

    def at(self, pos=(0, 0, 0), rot=(0, 0, 0)):
        """with part.at(pos, rot_degrees): draw in a moved frame."""
        part = self

        class Frame:
            def __enter__(self):
                e = Euler([math.radians(a) for a in rot], "XYZ").to_matrix().to_4x4()
                part._stack.append(part._stack[-1] @ Matrix.Translation(pos) @ e)

            def __exit__(self, *_):
                part._stack.pop()
        return Frame()

    def swing(self, axis, deg):
        self.open = dict(axis=list(axis), deg=deg, slide=[0, 0, 0])
        return self

    def slide(self, vec):
        self.open = dict(axis=[0, 1, 0], deg=0.0, slide=list(vec))
        return self

    # ------------------------------------------------------------ faces

    def _emit(self, faces):
        m = self._stack[-1]
        lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
        for pts, mat, wear in faces:
            assert mat in MATS, "unknown Mats key " + mat
            w = [m @ Vector(p) for p in pts]
            self.faces.append((w, mat, wear))
            for p in w:
                lo = Vector(map(min, lo, p))
                hi = Vector(map(max, hi, p))
        self.prims.append((lo, hi))

    @staticmethod
    def _toward(pts, hint):
        n = Vector((0, 0, 0))
        for i in range(len(pts)):
            n += Vector(pts[i]).cross(Vector(pts[(i + 1) % len(pts)]))
        return list(pts) if n.dot(hint) >= 0 else list(pts)[::-1]

    def quad(self, mat, pts, hint, wear=0.0):
        """Single face (3 or more points) looking towards `hint`."""
        self._emit([(self._toward(pts, Vector(hint)), mat, wear)])

    # ------------------------------------------------------------ boxes

    def box(self, mat, c, size, ch=0.0, rot=(0, 0, 0), skip=""):
        """Box with 1-segment chamfers. skip: faces to leave out, e.g. "-y" or "-y -z"."""
        # Break exposed edges on stock, panels and cases. Preserve thin decals,
        # glazing and open-backed joins where a bevel would expose a seam.
        if self.model.detail and not ch and not skip and min(size) >= 0.012 and max(size) >= 0.085 and not mat.startswith(("glass", "light", "screen")):
            soft = mat.startswith(("fabric", "leather", "rubber"))
            ch = min(min(size) * (0.22 if soft else 0.09), 0.018 if soft else 0.0025)
        with self.at(c, rot):
            self._emit(self._box(mat, Vector(size) / 2, ch, skip.split()))

    def _box(self, mat, h, ch, skip):
        ch = min(ch, min(h) * 0.95)
        faces, axes = [], "xyz"
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            for s in (-1, 1):
                if ("+" if s > 0 else "-") + axes[a] in skip:
                    continue
                pts = []
                for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = [0, 0, 0]
                    p[a], p[b], p[c] = s * h[a], u * (h[b] - ch), v * (h[c] - ch)
                    pts.append(p)
                n = [0, 0, 0]
                n[a] = s
                faces.append((self._toward(pts, Vector(n)), mat, 0.0))
        if ch <= 0:
            return faces
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            for u in (-1, 1):
                for v in (-1, 1):
                    pts = []
                    for s, which in ((-1, 0), (1, 0), (1, 1), (-1, 1)):
                        p = [0, 0, 0]
                        p[a] = s * (h[a] - ch)
                        p[b] = u * (h[b] - (0 if which == 0 else ch))
                        p[c] = v * (h[c] - (ch if which == 0 else 0))
                        pts.append(p)
                    n = [0, 0, 0]
                    n[b], n[c] = u, v
                    faces.append((self._toward(pts, Vector(n)), mat, 1.0))
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    s = (sx, sy, sz)
                    pts = [[s[i] * (h[i] - (0 if i == k else ch)) for i in range(3)] for k in range(3)]
                    faces.append((self._toward(pts, Vector(s)), mat, 1.0))
        return faces

    def shell(self, mat, inner, c, size, face, wall, ch=0.0, depth=None):
        """Box open on one face ("+z", "+y"...): outer skin, rim and a cavity lined with `inner`.
        wall: thickness, or (across first axis, across second axis) of the open face."""
        a = "xyz".index(face[1])
        s = 1 if face[0] == "+" else -1
        b, d = (a + 1) % 3, (a + 2) % 3
        h = Vector(size) / 2
        wb, wd = wall if isinstance(wall, tuple) else (wall, wall)
        back = h[a] * 2 - min(wb, wd) if depth is None else depth
        with self.at(c):
            faces = self._box(mat, h, ch, [face])
            ch = min(ch, min(h) * 0.95)

            def loop(eb, ed, x):
                out = []
                for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = [0, 0, 0]
                    p[a], p[b], p[d] = x, u * eb, v * ed
                    out.append(Vector(p))
                return out
            n = Vector((0, 0, 0))
            n[a] = s
            outer = loop(h[b] - ch, h[d] - ch, s * h[a])
            rim = loop(h[b] - wb, h[d] - wd, s * h[a])
            deep = loop(h[b] - wb, h[d] - wd, s * (h[a] - back))
            for i in range(4):
                j = (i + 1) % 4
                faces.append((self._toward([outer[i], outer[j], rim[j], rim[i]], n), mat, 0.5))
                mid = (rim[i] + rim[j]) / 2
                inward = Vector([0 if k == a else -mid[k] for k in range(3)])
                # _toward measures the polygon normal, which does not depend on where the face is
                faces.append((self._toward([rim[i], rim[j], deep[j], deep[i]], inward), inner, 0.0))
            faces.append((self._toward(deep, n), inner, 0.0))
            self._emit(faces)

    # ------------------------------------------------------------ round

    def tube(self, mat, a, b, r0, r1=None, sides=8, ch=0.0, caps="ab", cap_mat=None, twist=0.5):
        """Tapered prism from a to b. ch: chamfer at both ends. caps: which ends to close."""
        a, b = Vector(a), Vector(b)
        r1 = r0 if r1 is None else r1
        # Keep deliberate hex fittings. Increase segments by visible radius.
        radius = max(r0, r1)
        if self.model.detail and sides >= 8 and min(r0, r1) >= 0.006:
            sides = max(sides, 12 if radius < 0.045 else 20 if radius < 0.16 else 32)
        ax = (b - a).normalized()
        u = ax.cross(Vector((0, 1, 0)) if abs(ax.y) < 0.9 else Vector((1, 0, 0))).normalized()
        v = ax.cross(u)

        def ring(p, r):
            return [p + (u * math.cos(t) + v * math.sin(t)) * r
                    for t in ((i + twist) * math.tau / sides for i in range(sides))]
        rings = [(ring(a, r0), 0.0), (ring(b, r1), 0.0)]
        if ch > 0:
            rings = [(ring(a, r0 - ch), 0.0), (ring(a + ax * ch, r0), 1.0),
                     (ring(b - ax * ch, r1), 0.0), (ring(b, r1 - ch), 1.0)]
        faces = []
        for k in range(len(rings) - 1):
            p, q = rings[k][0], rings[k + 1][0]
            wear = 1.0 if ch > 0 and k != 1 else 0.0
            for i in range(sides):
                j = (i + 1) % sides
                out = p[i] + p[j] + q[i] + q[j] - (a + b) * 2
                out = out - ax * out.dot(ax)
                if ch > 0 and k != 1:
                    out += ax * (out.length * (-1 if k == 0 else 1))
                faces.append((self._toward([p[i], p[j], q[j], q[i]], out), mat, wear))
        if sides >= 8:
            start = len(self.faces) + (sides if ch > 0 else 0)
            self.round_faces.append((start, sides))
        if "a" in caps and r0 > 0:
            faces.append((self._toward(rings[0][0], -ax), cap_mat or mat, 0.0))
        if "b" in caps and r1 > 0:
            faces.append((self._toward(rings[-1][0], ax), cap_mat or mat, 0.0))
        self._emit(faces)

    def path(self, mat, pts, r, sides=6):
        for i in range(len(pts) - 1):
            self.tube(mat, pts[i], pts[i + 1], r, sides=sides, caps=("a" if i == 0 else "") + ("b" if i == len(pts) - 2 else ""))

    def pull(self, mat, x, y, z, width):
        """Two flanged posts and a radiused grip on the drawer front."""
        for sign in (-1, 1):
            px = x + sign * width * 0.40
            self.tube(mat, (px, y, z), (px, y, z + 0.004), 0.013, 0.011, 10, caps="b")
            self.tube(mat, (px, y, z + 0.004), (px, y, z + 0.026), 0.006, caps="")
        self.box(mat, (x, y, z + 0.026), (width, 0.014, 0.013), 0.004)

    def wheel(self, c, r, w, side, sides=10, rim="steel", spokes=5, nut="steel_dark"):
        """Tyre with a dished rim, axle along x. side: +1 or -1, where the rim faces."""
        c = Vector(c)
        if self.model.detail:
            sides = max(sides, 28 if r >= 0.2 else 16)
        o = Vector((side, 0, 0))

        def ring(x, rad, off=0.5):
            return [c + o * x + Vector((0, math.sin(t), math.cos(t))) * rad
                    for t in ((i + off) * math.tau / sides for i in range(sides))]
        prof = [(-w / 2, r * 0.62, "rubber", 0), (-w / 2, r * 0.86, "rubber", 0), (-w * 0.32, r, "rubber", 0.4),
                (w * 0.32, r, "rubber", 0), (w / 2, r * 0.86, "rubber", 0.4), (w / 2, r * 0.64, "rubber", 0),
                (w * 0.28, r * 0.56, rim, 1.0)]
        if self.model.detail and r >= 0.2:
            # Two circumferential grooves between the shoulders.
            tread = []
            for offset in (-0.14, 0.14):
                for dx, depth in ((-0.038, 0), (-0.024, 0.022), (0.024, 0.022), (0.038, 0)):
                    tread.append((w * (offset + dx), r * (1 - depth), "rubber", 0))
            prof[3:3] = tread
        faces = []
        rings = [ring(x, rad) for x, rad, _, _ in prof]
        for k in range(len(prof) - 1):
            p, q = rings[k], rings[k + 1]
            self.round_faces.append((len(self.faces) + len(faces), sides))
            dx, dr = prof[k + 1][0] - prof[k][0], prof[k + 1][1] - prof[k][1]
            for i in range(sides):
                j = (i + 1) % sides
                rad = (p[i] + p[j]) / 2 - c
                rad.x = 0
                hint = rad.normalized() * dx - o * dr
                faces.append((self._toward([p[i], p[j], q[j], q[i]], hint), prof[k + 1][2], prof[k + 1][3]))
        faces.append((self._toward(rings[0], -o), "steel_dark", 0.0))
        faces.append((self._toward(rings[-1], o), "steel_dark", 0.0))
        self._emit(faces)
        for i in range(spokes):
            with self.at(c + o * (w * 0.31), (math.degrees(i * math.tau / spokes), 0, 0)):
                self._emit(self._box(rim, Vector((w * 0.06, r * 0.27, r * 0.085)), 0, ["-x" if side > 0 else "+x"])
                           if False else [(self._shift(f, (0, r * 0.29, 0)), m, e) for f, m, e in
                                          self._box(rim, Vector((w * 0.06, r * 0.27, r * 0.085)), 0, [])])
        self.tube(nut, c + o * (w * 0.2), c + o * (w * 0.42), r * 0.14, r * 0.11, 6, caps="b")

    @staticmethod
    def _shift(pts, d):
        return [Vector(p) + Vector(d) for p in pts]

    # ------------------------------------------------------------ profiles

    def extrude(self, mat, profile, depth, axis="z", ch=0.0, side_mat=None):
        """Solid from a 2D outline, centred on the axis. Outline is (x, y) for axis z and (z, y) for
        axis x, any winding, concave allowed. ch: chamfer around both ends. side_mat: callable
        (edge index) -> material for the long faces."""
        area = sum(profile[i][0] * profile[(i + 1) % len(profile)][1] - profile[(i + 1) % len(profile)][0] * profile[i][1]
                   for i in range(len(profile)))
        idx = list(range(len(profile)))
        if area < 0:
            idx.reverse()
        pr = [Vector(profile[i]) for i in idx]
        n = len(pr)
        inner = []
        for i in range(n):
            e0 = (pr[i] - pr[i - 1]).normalized()
            e1 = (pr[(i + 1) % n] - pr[i]).normalized()
            n0, n1 = Vector((-e0.y, e0.x)), Vector((-e1.y, e1.x))
            k = n0 + n1
            k = k / max(k.dot(n0), 0.35)
            inner.append(pr[i] + k * ch)

        def p3(p, d):
            return Vector((p.x, p.y, d)) if axis == "z" else Vector((d, p.y, p.x))
        ax = Vector((0, 0, 1)) if axis == "z" else Vector((1, 0, 0))
        hd = depth / 2
        faces = []
        for i in range(n):
            j = (i + 1) % n
            e = (pr[j] - pr[i]).normalized()
            out = p3(Vector((e.y, -e.x)), 0)
            m = side_mat(idx[i] if area >= 0 else idx[j]) if side_mat else mat
            faces.append((self._toward([p3(pr[i], -hd + ch), p3(pr[j], -hd + ch), p3(pr[j], hd - ch), p3(pr[i], hd - ch)], out), m, 0.0))
            if ch > 0:
                for s in (-1, 1):
                    faces.append((self._toward([p3(pr[i], s * (hd - ch)), p3(pr[j], s * (hd - ch)),
                                                p3(inner[j], s * hd), p3(inner[i], s * hd)], out + ax * s), m, 1.0))
        # Points in line with each other can come back as triangles without area
        tris = [t for t in tessellate_polygon([[Vector((p.x, p.y, 0)) for p in inner]])
                if abs((inner[t[1]] - inner[t[0]]).cross(inner[t[2]] - inner[t[0]])) > 2e-6]
        for s in (-1, 1):
            for t in tris:
                faces.append((self._toward([p3(inner[k], s * hd) for k in t], ax * s), mat, 0.0))
        self._emit(faces)

    def pane(self, frame, glass, pts, hint, edge, recess, back="polymer"):
        """Window in a flat quad: painted surround, recessed glass, dark backing just behind it."""
        hint = Vector(hint)
        p = [Vector(q) for q in self._toward([Vector(q) for q in pts], hint)]
        c = sum(p, Vector((0, 0, 0))) / 4
        n = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
        e0, e1, e2, e3 = edge if isinstance(edge, tuple) else (edge,) * 4
        # inset each edge by its own width
        w = [e0, e1, e2, e3]
        ins = []
        for i in range(4):
            d0 = (p[i] - p[i - 1]).normalized()
            d1 = (p[(i + 1) % 4] - p[i]).normalized()
            s = max(d0.cross(d1).length, 0.2)
            ins.append(p[i] - d0 * (w[i] / s) + d1 * (w[i - 1] / s))
        deep = [q - n * recess for q in ins]
        faces = []
        for i in range(4):
            j = (i + 1) % 4
            faces.append(([p[i], p[j], ins[j], ins[i]], frame, 0.3))
            faces.append((self._toward([ins[i], ins[j], deep[j], deep[i]], c - (ins[i] + ins[j]) / 2), frame, 0.0))
        faces.append((deep, glass, 0.0))
        faces.append(([q - n * 0.015 for q in deep], back, 0.0))
        self._emit(faces)


class Model:
    def __init__(self, kind):
        self.kind = kind
        self.detail = True
        self.parts = []
        self.empties = []
        self.anchors = "floor"      # "floor", "wall" or "ceiling": what the prop hangs on
        self.wall_hung = False      # stands on the floor, with more hung on the wall behind it
        self.open_cols = None       # collision boxes while open, when a way through appears
        self.body = self.part("Body")

    def part(self, name, pivot=(0, 0, 0)):
        p = Part(self, name, pivot)
        self.parts.append(p)
        return p

    def empty(self, name, pos):
        self.empties.append((name, pos))

    # ------------------------------------------------------------ checks

    def tris(self):
        return sum(len(f[0]) - 2 for p in self.parts for f in p.faces)

    def bounds(self):
        pts = [q for p in self.parts for f in p.faces for q in f[0]]
        return Vector([min(q[i] for q in pts) for i in range(3)]), Vector([max(q[i] for q in pts) for i in range(3)])

    def problems(self, base, budget, material_cap=True):
        out = []
        lo, hi = self.bounds()
        for i, ax in enumerate("xyz"):
            tol = max(0.03, 0.03 * (base["max"][i] - base["min"][i])) + 1e-4
            if abs(lo[i] - base["min"][i]) > tol or abs(hi[i] - base["max"][i]) > tol:
                out.append("%s bounds %.3f..%.3f, was %.3f..%.3f" % (ax, lo[i], hi[i], base["min"][i], base["max"][i]))
        n = self.tris()
        if not budget[0] <= n <= budget[1]:
            out.append("%d tris, budget %d-%d" % (n, *budget))
        # touching primitives, joined up from the floor
        prims = [b for p in self.parts for b in p.prims]
        eps = 0.006

        def touch(a, b):
            return all(a[0][i] <= b[1][i] + eps and b[0][i] <= a[1][i] + eps for i in range(3))
        seen = {i for i, b in enumerate(prims) if self.anchors != "floor" or b[0].y <= max(lo.y, 0.0) + 0.02 or (self.wall_hung and b[0].z <= lo.z + 0.02)}
        todo = list(seen)
        while todo:
            a = todo.pop()
            for i, b in enumerate(prims):
                if i not in seen and touch(prims[a], b):
                    seen.add(i)
                    todo.append(i)
        for i, b in enumerate(prims):
            if i not in seen:
                out.append("floating primitive at (%.2f %.2f %.2f)" % tuple((b[0] + b[1]) / 2))
        for p in self.parts:
            for pts, mat, _ in p.faces:
                area = sum((Vector(pts[k]) - Vector(pts[0])).cross(Vector(pts[k + 1]) - Vector(pts[0])).length
                           for k in range(1, len(pts) - 1)) / 2
                if area < 1e-7:
                    out.append("degenerate %s face in %s" % (mat, p.name))
        # glass, lamps and other parts the variant operations pick out must stay
        have = {f[1] for p in self.parts for f in p.faces}
        # Every material is another draw call, so a model may not need more than the old one did.
        if material_cap and len(have) > max(len(base["mats"]), 2):
            out.append("%d materials, was %d: new %s" % (len(have), len(base["mats"]), sorted(have - set(base["mats"]))))
        for m in base["mats"]:
            if m not in have and m.startswith(("glass", "light_", "screen", "chrome")):
                out.append("lost material " + m)
        return out

    # ------------------------------------------------------------ wear

    def paint(self):
        """Per-corner shade: facing, chamfer wear, dirt near the floor and ray-cast occlusion."""
        verts, polys = [], []
        for p in self.parts:
            for pts, _, _ in p.faces:
                polys.append(list(range(len(verts), len(verts) + len(pts))))
                verts += pts
        tree = BVHTree.FromPolygons(verts, polys)
        lo, hi = self.bounds()
        reach = min(max(hi - lo) * 0.18, 0.35)
        foot = min((hi.y - lo.y) * 0.4, 0.35)
        dirs = []
        for k in range(20):
            z = (k + 0.5) / 20
            t = k * 2.39996
            r = math.sqrt(1 - z * z)
            dirs.append(Vector((r * math.cos(t), r * math.sin(t), z)))
        shades = []
        for p in self.parts:
            for pts, _, wear in p.faces:
                n = Vector((0, 0, 0))
                for i in range(len(pts)):
                    n += pts[i].cross(pts[(i + 1) % len(pts)])
                n.normalize()
                q = Vector((0, 0, 1)).rotation_difference(n)
                base = 0.86 + 0.09 * max(n.y, 0) - 0.16 * max(-n.y, 0)
                base = base + (1.0 - base) * wear * (0.5 if n.y < -0.1 else 1.0)
                c = sum(pts, Vector((0, 0, 0))) / len(pts)
                row = []
                def occlusion(o):
                    hit = 0.0
                    for v in dirs:
                        h = tree.ray_cast(o, q @ v, reach)
                        if h[0] is not None:
                            hit += 1.0 - h[3] / reach
                    return min(hit / len(dirs) * 1.35, 1.0)
                # Corners alone would smear a tight crevice across the whole of a big face, so
                # the further apart they are, the more the face's centre counts.
                far = max((pt - c).length for pt in pts)
                k = min(reach * 0.4 / max(far, 1e-4), 1.0)
                mid = min(occlusion(c + n * 0.004), 0.3) if k < 1.0 else 0.0
                for pt in pts:
                    d = c - pt
                    corner = occlusion(pt + d * min(0.12, 0.02 / max(d.length, 1e-4)) + n * 0.004)
                    ao = 1.0 - 0.55 * (mid + (corner - mid) * k)
                    f = min((pt.y - lo.y) / foot, 1.0) if self.anchors == "floor" and foot > 0 else 1.0
                    row.append(max(0.42, min(1.0, base * ao * (0.84 + 0.16 * f))))
                shades.append(row)
        return shades

    # ------------------------------------------------------------ Blender objects

    def build(self, cols):
        shades = iter(self.paint())
        title = "".join(w.title() for w in self.kind.split("_"))
        root = bpy.data.objects.new(title + "_Root", None)
        bpy.context.collection.objects.link(root)
        self.objects = {}
        for p in self.parts:
            verts, faces, mats, shade = [], [], [], []
            for pts, mat, _ in p.faces:
                faces.append(tuple(range(len(verts), len(verts) + len(pts))))
                verts += [to_blender(q - p.pivot) for q in pts]
                mats.append(mat)
                shade.append(next(shades))
            me = bpy.data.meshes.new(p.name)
            me.from_pydata(verts, [], faces)
            names = list(dict.fromkeys(mats))
            for n in names:
                me.materials.append(material(n))
            col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
            uv = me.uv_layers.new(name="UVMap")
            for poly, mat, sh in zip(me.polygons, mats, shade):
                poly.material_index = names.index(mat)
                poly.use_smooth = False
                ax = max(range(3), key=lambda i: abs(poly.normal[i]))
                for li, s in zip(poly.loop_indices, sh):
                    col.data[li].color = (s, s, s, 1)
                    co = me.vertices[me.loops[li].vertex_index].co
                    uv.data[li].uv = [co[i] for i in range(3) if i != ax]
            if p.round_faces and not hasattr(self, "group"):
                # The exporter keeps split vertices for UV and wear seams.
                # Smooth each turned band across those splits, never across
                # a cap, shoulder, tread groove or neighbouring primitive.
                normals = [(0, 0, 0)] * len(verts)
                for first, count in p.round_faces:
                    shared = {}
                    for j in range(first, first + count):
                        poly = me.polygons[j]
                        poly.use_smooth = True
                        for vi in faces[j]:
                            shared.setdefault(tuple(verts[vi]), []).append((vi, poly.normal.copy()))
                    for corners in shared.values():
                        normal = sum((n for _, n in corners), Vector((0, 0, 0))).normalized()
                        for vi, _ in corners:
                            normals[vi] = normal
                me.normals_split_custom_set_from_vertices(normals)
            ob = bpy.data.objects.new(p.name, me)
            bpy.context.collection.objects.link(ob)
            ob.parent = root
            ob.location = to_blender(p.pivot)
            self.objects[p.name] = ob
        for name, pos in self.empties:
            e = bpy.data.objects.new(name, None)
            bpy.context.collection.objects.link(e)
            e.parent = root
            e.location = to_blender(pos)
            self.objects[name] = e
        if cols:
            v, f = [], []
            for row in cols:
                c, s = Vector(row[0]), Vector(row[1]) / 2
                r = Euler([math.radians(a) for a in row[2]], "YXZ").to_matrix() if len(row) > 2 else Matrix.Identity(3)
                i = len(v)
                for x in (-1, 1):
                    for y in (-1, 1):
                        for z in (-1, 1):
                            v.append(to_blender(c + r @ Vector((x * s.x, y * s.y, z * s.z))))
                f += [tuple(i + k for k in q) for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
            cm = bpy.data.meshes.new("Col")
            cm.from_pydata(v, [], f)
            suffix = "-convcolonly" if any(n.startswith("Wheel") for n in self.objects) else "-colonly"
            co = bpy.data.objects.new(title + suffix, cm)
            bpy.context.collection.objects.link(co)
            co.parent = root
            co.hide_render = True
            self.objects["_col"] = co
        self.root = root

    def pose(self, is_open):
        for p in self.parts:
            if not p.open:
                continue
            ob = self.objects[p.name]
            ob.matrix_basis = Matrix.Translation(to_blender(p.pivot))
            if is_open:
                ax = to_blender(p.open["axis"])
                ob.matrix_basis = Matrix.Translation(to_blender(p.pivot)) @ Matrix.Rotation(
                    math.radians(p.open["deg"]), 4, ax) @ Matrix.Translation(to_blender(p.open["slide"]))

    def export(self, path):
        bpy.ops.object.select_all(action="DESELECT")
        for o in [self.root, *self.objects.values()]:
            o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                                  export_active_vertex_color_when_no_material=True, export_animations=False)

    def entry(self, wave):
        out = dict(wave=wave, tris=self.tris(),
                   moving={p.name: p.open for p in self.parts if p.open},
                   empties=[n for n, _ in self.empties])
        if self.open_cols:
            out["open_cols"] = self.open_cols
        return out


def material(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.9
    b.inputs["Base Color"].default_value = (*MATS[name], 1)
    return m


def shade_materials():
    """Review only: multiply the vertex colours in. Run after export, so the .glb stays plain."""
    for m in bpy.data.materials:
        if m.name not in MATS:
            continue
        nt = m.node_tree
        attr = nt.nodes.new("ShaderNodeVertexColor")
        attr.layer_name = "Col"
        mul = nt.nodes.new("ShaderNodeVectorMath")
        mul.operation = "MULTIPLY"
        mul.inputs[1].default_value = MATS[m.name]
        nt.links.new(attr.outputs["Color"], mul.inputs[0])
        nt.links.new(mul.outputs[0], nt.nodes["Principled BSDF"].inputs["Base Color"])
