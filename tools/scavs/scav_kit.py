"""
Builder helpers shared by the detailed textured humans: the scavs (scav_detail.py) and the Collector
(collector_gear.py). Parts with UVs, smoothing or per-vertex shading, and the webbing, tubes, lofts and
buckles real gear is made of.
"""
import math

from mathutils import Vector

V = lambda *a: Vector(a)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


BLACK = rgb("1a1a18")


def add(m, group, mat, verts, faces, weights, colour, uv=None, vcol=None, smooth=False, face_mats=None):
    """Model.add plus the extras build_scavs.assemble understands."""
    m.add(group, mat, verts, faces, weights, colour)
    m.extra[id(m.parts[-1])] = {"uv": uv, "vcol": vcol, "smooth": smooth, "face_mats": face_mats}


class Pack:
    """Builds into one mesh group in its own space, carried into model space by place(v)."""

    def __init__(self, m, place, weights="Chest", group="Backpack", tile=0.150):
        self.m, self.place, self.w = m, place, weights
        self.group = group
        self.tile = tile            # length of one repeat of the webbing texture, in this space's units

    def raw(self, mat, verts, faces, colour, **kw):
        add(self.m, self.group, mat, [self.place(v) for v in verts], faces, self.w, colour, **kw)

    def box(self, mat, c, size, colour, rot=None, chamfer=0.0, taper=1.0):
        """A box authored in pack space: built by Model.box, then carried into place."""
        before = len(self.m.parts)
        self.m.box(self.group, mat, c, size, self.w, colour, rot=rot, chamfer=chamfer, taper=taper)
        self._carry(before)

    def prism(self, mat, a, b, r1, r2, colour, sides=8):
        before = len(self.m.parts)
        self.m.prism(self.group, mat, a, b, r1, r2, self.w, colour, sides=sides)
        self._carry(before)

    def _carry(self, before):
        g, mat, verts, faces, w, colour = self.m.parts[before]
        self.m.parts[before] = (g, mat, [self.place(v) for v in verts], faces, w, colour)

    def loft(self, mat, loops, colour, smooth=True, uv=None):
        k = len(loops[0])
        verts = [p for lp in loops for p in lp]
        faces = [(r * k + i, r * k + (i + 1) % k, (r + 1) * k + (i + 1) % k, (r + 1) * k + i)
                 for r in range(len(loops) - 1) for i in range(k)]
        faces += [tuple(range(k))[::-1], tuple((len(loops) - 1) * k + i for i in range(k))]
        self.raw(mat, verts, faces, colour, smooth=smooth, uv=uv)

    def strap(self, pts, width, thick, colour, side=V(1, 0, 0), mat="Tex_Webbing"):
        """Webbing along pts, its texture running down the length."""
        pts = [Vector(p) for p in pts]
        verts, uv, run = [], [], 0.0
        for i, p in enumerate(pts):
            if i:
                run += (p - pts[i - 1]).length
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            s = (side - d * side.dot(d)).normalized()
            n = d.cross(s).normalized()
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                verts.append(p + s * (a * width / 2) + n * (b * thick / 2))
                uv.append((run / self.tile, 0.5 + a * 0.5))
        faces = [(i * 4 + k, i * 4 + (k + 1) % 4, (i + 1) * 4 + (k + 1) % 4, (i + 1) * 4 + k)
                 for i in range(len(pts) - 1) for k in range(4)]
        n0 = (len(pts) - 1) * 4
        faces += [(3, 2, 1, 0), (n0, n0 + 1, n0 + 2, n0 + 3)]
        self.raw(mat, verts, faces, colour, uv=uv)

    def tube(self, pts, r, colour, sides=8, mat="Gear", steps=2):
        """A bent tube through pts, rounded with a Catmull-Rom spline."""
        p = [Vector(q) for q in pts]
        path = []
        for i in range(len(p) - 1):
            a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
            for s in range(steps):
                t = s / steps
                path.append(0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                                   + (-a + 3 * b - 3 * c + d) * t * t * t))
        path.append(p[-1])
        loops, ref = [], None
        for i, q in enumerate(path):
            d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            ref = d.orthogonal().normalized() if ref is None else (ref - d * ref.dot(d)).normalized()
            side = d.cross(ref)
            loops.append([q + ref * math.cos(6.2831853 * k / sides) * r + side * math.sin(6.2831853 * k / sides) * r
                          for k in range(sides)])
        self.loft(mat, loops, colour)

    def collar(self, at, axis, r, length, colour, mat="Gear"):
        a = Vector(axis).normalized() * length / 2
        self.prism(mat, Vector(at) - a, Vector(at) + a, r, r, colour, sides=8)

    def clip(self, at, width=0.040, height=0.060):
        """A side-release buckle lying on the front of the pack, strap loop under it."""
        c = Vector(at)
        body, lid = rgb("34332d"), rgb("42403a")
        self.box("Gear", c + V(0, 0, height * 0.24), (width, 0.016, height * 0.46), body, chamfer=0.004)
        self.box("Gear", c + V(0, -0.001, -height * 0.22), (width * 0.84, 0.014, height * 0.40), lid, chamfer=0.004)
        for s in (1, -1):
            self.box("Gear", c + V(s * width * 0.47, 0, -height * 0.02), (width * 0.15, 0.012, height * 0.34), BLACK,
                     chamfer=0.002)
        self.box("Gear", c + V(0, 0.009, 0.001), (width * 0.30, 0.005, height * 0.34), lid)
        for z, w in ((-0.50, 1.06), (-0.66, 1.0)):                         # the adjuster bars
            self.box("Gear", c + V(0, 0.001, height * z), (width * w, 0.013, height * 0.085), BLACK, chamfer=0.002)
        for s in (1, -1):
            self.box("Gear", c + V(s * width * 0.47, 0.001, -height * 0.55), (width * 0.12, 0.012, height * 0.25), BLACK)
