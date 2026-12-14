"""Shape builders. Blender frame: x right, y back (front is -y), z up, metres.

Each builder makes one real part centred on its own local origin. Asset.add stores that local
position as the `pco` attribute (local x is the grain), then moves the part into place. Swept,
lathed and skinned parts come with unrolled UVs; the rest are unwrapped later."""
import math
import bpy, bmesh
from mathutils import Vector, Matrix, Euler, Quaternion, noise as mnoise

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


# ---------------------------------------------------------------- 2D outlines and paths

def circle(r, n=24, at=(0, 0), start=0.0):
    return [(at[0] + r * math.cos(start + 2 * math.pi * i / n), at[1] + r * math.sin(start + 2 * math.pi * i / n)) for i in range(n)]


def rrect(w, h, r, n=5, at=(0, 0)):
    r = min(r, w / 2 - 1e-5, h / 2 - 1e-5)
    out = []
    for cx, cy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            out.append((at[0] + cx * (w / 2 - r) + r * math.cos(a), at[1] + cy * (h / 2 - r) + r * math.sin(a)))
    return out


def superellipse(w, h, p=2.5, n=32):
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        c, s = math.cos(a), math.sin(a)
        out.append((math.copysign(abs(c) ** (2 / p), c) * w / 2, math.copysign(abs(s) ** (2 / p), s) * h / 2))
    return out


def fillet(points, r, n=5, closed=False):
    """Round the corners of a 2D or 3D polyline. r may be a list with one radius per point."""
    flat = len(points[0]) == 2
    pts = [Vector((*p, 0)) if flat else Vector(p) for p in points]
    rs = list(r) if isinstance(r, (list, tuple)) else [r] * len(pts)
    out = []
    count = len(pts)
    for i, p in enumerate(pts):
        if (not closed and i in (0, count - 1)) or rs[i] <= 0:
            out.append(p.copy())
            continue
        a, b = pts[i - 1] - p, pts[(i + 1) % count] - p
        la, lb = a.length, b.length
        a.normalize(); b.normalize()
        ang = a.angle(b)
        if ang > math.pi - 0.01:
            out.append(p.copy())
            continue
        t = min(rs[i] / math.tan(ang / 2), la * 0.49, lb * 0.49)
        rad = t * math.tan(ang / 2)
        c = p + (a + b).normalized() * (rad / math.sin(ang / 2))
        s, e = p + a * t - c, p + b * t - c
        turn = s.angle(e)
        for k in range(n + 1):
            f = k / n
            out.append(c + (s * math.sin((1 - f) * turn) + e * math.sin(f * turn)) / math.sin(turn))
    return [(p.x, p.y) for p in out] if flat else out


def spline(points, n=8, closed=False):
    """Catmull-Rom through the points."""
    flat = len(points[0]) == 2
    p = [Vector((*q, 0)) if flat else Vector(q) for q in points]
    out = []
    m = len(p)
    for i in range(m if closed else m - 1):
        a = p[(i - 1) % m] if closed or i else p[0] * 2 - p[1]
        b, c = p[i], p[(i + 1) % m]
        d = p[(i + 2) % m] if closed or i + 2 < m else c * 2 - b
        for k in range(n):
            t = k / n
            out.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(p[-1].copy())
    return [(q.x, q.y) for q in out] if flat else out


# ---------------------------------------------------------------- mesh assembly

def link(ob):
    bpy.context.scene.collection.objects.link(ob)
    return ob


def mesh_obj(name, verts, faces, uvs=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    if uvs is not None:
        layer = me.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", [c for f in uvs for uv in f for c in uv])
    return link(bpy.data.objects.new(name, me))


def bm_obj(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    return link(bpy.data.objects.new(name, me))


def modify(ob, *mods):
    """Apply modifiers given as (type, {props})."""
    for kind, props in mods:
        m = ob.modifiers.new(kind, kind)
        for k, v in props.items():
            setattr(m, k, v)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    old = ob.data
    ob.modifiers.clear()
    ob.data = me
    if old.users == 0:
        bpy.data.meshes.remove(old)
    return ob


def smooth(ob, angle=38.0):
    me = ob.data
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.set_sharp_from_angle(angle=math.radians(angle))
    return ob


def rounded_box(size, r=0.004, seg=2, taper=None):
    """A box with real bevels. taper=(sx, sy) scales the top face."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        s = taper if taper and v.co.z > 0 else (1, 1)
        v.co = Vector((v.co.x * size[0] * s[0], v.co.y * size[1] * s[1], v.co.z * size[2]))
    ob = bm_obj("box", bm)
    r = min(r, min(size) * 0.49)
    if r > 0:
        modify(ob, ("BEVEL", {"width": r, "segments": seg, "limit_method": "ANGLE", "angle_limit": 0.6}))
    return smooth(ob, 32 if seg > 1 else 50)


class Soft:
    """Upholstery volume: a rounded box whose faces swell by `crown` over uneven filling. `sag`
    hollows the top where people sit, `pinch` draws the corners in and `gather` puckers the
    cloth along the seams. `at(u, v, w)` maps the unit cube surface, so piping can follow it."""

    def __init__(self, size, r, crown=(0, 0, 0), sag=0.0, lump=0.0, seed=0, pinch=0.0, gather=0.0):
        self.h = [s / 2 for s in size]
        self.r, self.crown, self.sag, self.lump, self.seed, self.pinch, self.gather = r, crown, sag, lump, seed, pinch, gather

    def at(self, u, v, w, lift=0.0):
        (sx, sy, sz), r, crown = self.h, self.r, self.crown
        p = Vector((sx * u, sy * v, sz * w))
        q = Vector((max(-(sx - r), min(sx - r, p.x)), max(-(sy - r), min(sy - r, p.y)), max(-(sz - r), min(sz - r, p.z))))
        d = p - q
        n = d.normalized() if d.length > 1e-9 else Vector((0, 0, math.copysign(1, w)))
        if d.length > 1e-9:
            p = q + n * r
        cu, cv, cw = 1 - u * u, 1 - v * v, 1 - w * w
        p.x += math.copysign(crown[0], u) * abs(u) ** 3 * cv * cw
        p.y += math.copysign(crown[1], v) * abs(v) ** 3 * cu * cw
        p.z += math.copysign(crown[2], w) * abs(w) ** 3 * (cu * cv) ** 0.7
        if self.sag and w > 0:
            p.z -= self.sag * w * max(0.0, 1 - (u * 1.15) ** 2) * max(0.0, 1 - (v * 1.15) ** 2)
        if self.pinch:
            p.z *= 1 - self.pinch * (abs(u) * abs(v)) ** 6
        if self.lump:
            k = self.seed
            f = mnoise.noise(Vector((p.x * 5 + k * 7.1, p.y * 5, p.z * 5 + k)))
            f2 = mnoise.noise(Vector((p.x * 14 + k * 3.3, p.y * 14, p.z * 9)))
            p += n * self.lump * (f + 0.35 * f2)
        if self.gather:
            edge = sorted((abs(u), abs(v), abs(w)))[1]
            fall = max(0.0, 1 - (1 - edge) * 5.0) * (1 - max(0.0, edge - 0.97) / 0.03 * 0.6)
            along = p.x * 1.0 + p.y * 1.3 + p.z * 0.7
            p += n * self.gather * fall * mnoise.noise(Vector((along * 46, self.seed * 9.0, 0)))
        return p + n * lift

    def seam(self, side=1, n=20, lift=0.0, axis=2):
        """Closed loop around the edge of the top (1) or bottom (-1) face."""
        loop = []
        for a, b in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            for i in range(n):
                t = i / n
                c = [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]
                c.insert(axis, side)
                loop.append(self.at(*c, lift=lift))
        return loop

    def mesh(self, n=(14, 12, 6)):
        bm = bmesh.new()
        verts = {}
        # Crowd the grid towards the edges, where cloth turns.
        ease = lambda i, m: math.sin((2 * i / m - 1) * math.pi / 2 * 0.86) / math.sin(math.pi / 2 * 0.86)

        def vert(*key):
            if key not in verts:
                verts[key] = bm.verts.new(self.at(*(ease(k, m) for k, m in zip(key, n))))
            return verts[key]

        nx, ny, nz = n
        for i in range(nx):
            for j in range(ny):
                bm.faces.new((vert(i, j, 0), vert(i, j + 1, 0), vert(i + 1, j + 1, 0), vert(i + 1, j, 0)))
                bm.faces.new((vert(i, j, nz), vert(i + 1, j, nz), vert(i + 1, j + 1, nz), vert(i, j + 1, nz)))
            for k in range(nz):
                bm.faces.new((vert(i, 0, k), vert(i + 1, 0, k), vert(i + 1, 0, k + 1), vert(i, 0, k + 1)))
                bm.faces.new((vert(i, ny, k), vert(i, ny, k + 1), vert(i + 1, ny, k + 1), vert(i + 1, ny, k)))
        for j in range(ny):
            for k in range(nz):
                bm.faces.new((vert(0, j, k), vert(0, j, k + 1), vert(0, j + 1, k + 1), vert(0, j + 1, k)))
                bm.faces.new((vert(nx, j, k), vert(nx, j + 1, k), vert(nx, j + 1, k + 1), vert(nx, j, k + 1)))
        ob = bm_obj("soft", bm)
        ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
        return ob


def soft_box(size, r, crown=(0, 0, 0), n=(14, 12, 6), **kw):
    return Soft(size, r, crown, **kw).mesh(n)


def grid_skin(rings, closed=True, caps=(True, True), name="skin", orient=True):
    """Skin equal-length rings (lists of 3D points) into quads with unrolled UVs.
    Rings wind counter-clockwise seen from the far end, so faces point out."""
    m, n = len(rings), len(rings[0])
    R = [[Vector(p) for p in ring] for ring in rings]
    cols = n if closed else n - 1
    us, vs = [0.0], [0.0]
    for j in range(cols):
        us.append(us[-1] + sum((R[i][(j + 1) % n] - R[i][j]).length for i in range(m)) / m)
    for i in range(m - 1):
        vs.append(vs[-1] + sum((R[i + 1][j] - R[i][j]).length for j in range(n)) / n)
    if closed and orient:
        # Faces must point out whichever way the rings were wound.
        mid = sum((p for ring in R for p in ring), Vector()) / (m * n)
        vol = 0.0
        for i in range(m - 1):
            for j in range(n):
                k = (j + 1) % n
                p, q, r, s = R[i][j] - mid, R[i][k] - mid, R[i + 1][k] - mid, R[i + 1][j] - mid
                vol += p.dot(q.cross(r)) + p.dot(r.cross(s))
        for i, sign in ((0, -1), (m - 1, 1)):
            c = sum(R[i], Vector()) / n - mid
            for j in range(n):
                vol += sign * c.dot((R[i][j] - mid).cross(R[i][(j + 1) % n] - mid))
        if vol < 0:
            R = [ring[::-1] for ring in R]
    faces, uvs = [], []
    # Long hoses and ropes are cut into strips that an atlas can hold.
    strip = 0.9 if vs[-1] > 1.6 and us[-1] < 0.35 else 1e9
    for i in range(m - 1):
        c = int(vs[i] / strip)
        du, dv = c * (us[-1] + 0.01), c * strip
        for j in range(cols):
            k = (j + 1) % n
            faces.append((i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j))
            uvs.append(tuple((x + du, y - dv) for x, y in ((us[j], vs[i]), (us[j + 1], vs[i]), (us[j + 1], vs[i + 1]), (us[j], vs[i + 1]))))
    shift = (int(vs[-1] / strip) + 1) * (us[-1] + 0.01)
    for end, i in ((0, 0), (1, m - 1)):
        if not (closed and caps[end]):
            continue
        ring = R[i]
        c = sum(ring, Vector()) / n
        nrm = sum(((ring[j] - c).cross(ring[(j + 1) % n] - c) for j in range(n)), Vector())
        if nrm.length < 1e-12:
            continue
        q = nrm.normalized().to_track_quat("Z", "Y").inverted()
        flat = [(q @ (p - c)).xy for p in ring]
        rad = max(f.length for f in flat)
        idx = [i * n + j for j in range(n)]
        uv = [(f.x + shift + rad, f.y + rad) for f in flat]
        if end == 0:
            idx.reverse()
            uv.reverse()
        faces.append(tuple(idx))
        uvs.append(uv)
        shift += rad * 2 + 0.01
    return mesh_obj(name, [p for ring in R for p in ring], faces, uvs)


def weld(ob, d=2e-5):
    return modify(ob, ("WELD", {"merge_threshold": d}))


def lathe(profile, n=32, caps=(True, True), angle=32.0):
    """Revolve (radius, z) about z. Radii of 0 close the ends. The profile may run either way."""
    if sum((a[0] + b[0]) ** 2 * (b[1] - a[1]) for a, b in zip(profile, profile[1:])) < 0:
        profile = profile[::-1]
    rings = [[Vector((max(r, 1e-5) * math.cos(2 * math.pi * j / n), max(r, 1e-5) * math.sin(2 * math.pi * j / n), z)) for j in range(n)] for r, z in profile]
    return smooth(weld(grid_skin(rings, True, caps, "lathe")), angle)


def frames(path, closed=False, up=None):
    """Position, tangent, normal and binormal along a path, without twist."""
    p = [Vector(q) for q in path]
    n = len(p)
    tans = []
    for i in range(n):
        a = p[(i - 1) % n] if closed or i else p[0]
        b = p[(i + 1) % n] if closed or i < n - 1 else p[-1]
        tans.append((b - a).normalized())
    ref = Vector(up) if up else (Z if abs(tans[0].z) < 0.9 else X)
    nrm = (ref - tans[0] * ref.dot(tans[0])).normalized()
    out = []
    for i in range(n):
        if up:
            nrm = (ref - tans[i] * ref.dot(tans[i])).normalized()
        elif i:
            nrm = tans[i - 1].rotation_difference(tans[i]) @ nrm
            nrm = (nrm - tans[i] * nrm.dot(tans[i])).normalized()
        out.append((p[i], tans[i], nrm, nrm.cross(tans[i])))
    return out


def sweep(path, section, closed=False, up=None, scale=None, caps=(True, True), angle=32.0):
    """Carry a closed counter-clockwise 2D section along a path. Section x follows the binormal
    (normal x tangent: to the right when the path comes towards you), section y the normal (`up`)."""
    fr = frames(path, closed, up)
    rings = []
    for i, (p, t, n, b) in enumerate(fr):
        s = scale[i] if scale else 1.0
        rings.append([p + b * (x * s) + n * (y * s) for x, y in section])
    if closed:
        rings.append([q.copy() for q in rings[0]])
    ob = grid_skin(rings, True, (False, False) if closed else caps, "sweep")
    if closed:
        weld(ob, 1e-5)
    return smooth(ob, angle)


def tube(path, r, n=12, closed=False, caps=(True, True), scale=None):
    """Round bar, hose or pipe."""
    return sweep(path, circle(r, n), closed, None, scale, caps, max(40, 360 / n + 8))


def plate(outline, depth, holes=(), r=0.0, seg=1, angle=30.0):
    """Extrude a closed 2D outline along z, centred, with through holes and an edge radius."""
    cu = bpy.data.curves.new("plate", "CURVE")
    cu.dimensions = "2D"
    cu.fill_mode = "BOTH"
    for loop in (outline, *holes):
        sp = cu.splines.new("POLY")
        sp.points.add(len(loop) - 1)
        for pt, c in zip(sp.points, loop):
            pt.co = (c[0], c[1], 0, 1)
        sp.use_cyclic_u = True
    cu.extrude = max(depth / 2 - r, 1e-6)
    cu.bevel_depth = r
    cu.bevel_resolution = seg - 1
    cu.offset = -r
    tmp = link(bpy.data.objects.new("plate", cu))
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    while me.uv_layers:
        me.uv_layers.remove(me.uv_layers[0])
    ob = link(bpy.data.objects.new("plate", me))
    return smooth(weld(ob, 1e-5), angle)


def cut(ob, cutter, op="DIFFERENCE", angle=30):
    modify(ob, ("BOOLEAN", {"object": cutter, "operation": op, "solver": "EXACT"}))
    bpy.data.objects.remove(cutter)
    return smooth(ob, angle)


def place(ob, at=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    """Bake a transform into the vertices. rot is XYZ degrees, a Quaternion or a Matrix."""
    if isinstance(rot, Quaternion):
        m = rot.to_matrix().to_4x4()
    elif isinstance(rot, Matrix):
        m = rot.to_4x4()
    else:
        m = Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
    sc = Matrix.Diagonal((*(scale if isinstance(scale, (tuple, list)) else (scale,) * 3), 1))
    ob.data.transform(Matrix.Translation(Vector(at)) @ m @ sc)
    if sc.determinant() < 0:
        ob.data.flip_normals()
    return ob


def aim(direction, up=(0, 0, 1)):
    """Rotation taking local +z to `direction` and local +y near `up`. Seen from in front of the
    face, local +x then runs to the viewer's right."""
    z = Vector(direction).normalized()
    u = Vector(up)
    if abs(z.dot(u)) > 0.98:
        u = Vector((0, 1, 0)) if abs(z.y) < 0.9 else Vector((1, 0, 0))
    y = (u - z * u.dot(z)).normalized()
    return Matrix((y.cross(z), y, z)).transposed()


def dent(ob, centres):
    """Push the surface around points: [(centre, radius, depth vector)]."""
    for v in ob.data.vertices:
        for c, r, d in centres:
            k = 1 - (v.co - Vector(c)).length / r
            if k > 0:
                v.co += Vector(d) * (k * k * (3 - 2 * k))
    return ob


def ripple(ob, amp, scale=4.0, seed=0.0):
    """Uneven sheet metal or timber: low-frequency displacement along the normal."""
    co = [v.co + v.normal * amp * mnoise.noise(v.co * scale + Vector((seed, seed * 2, 0))) for v in ob.data.vertices]
    for v, c in zip(ob.data.vertices, co):
        v.co = c
    return ob
