"""LH-6 Kestrel light scout helicopter (grounded realism). No brand lettering.

    blender -b --factory-startup -P tools/vehicles/kestrel/kestrel.py

Writes assets/vehicles/kestrel/kestrel.glb and review renders to renders/. Everything is
authored in aircraft space, the space data/aircraft.json uses: metres, x right, y up, nose to
-z, origin on the ground between the skids. `A()` turns that into Blender space so the glTF
export lands back on it unchanged.

Moving and swappable parts are separate nodes, named in data/aircraft.json:
MainRotor (hub; MainBlades, MainDisc), TailRotor (TailBlades, TailDisc), DoorL/DoorR (origin on
the front hinge line), Cyclic, Collective, PylonL/R, GunPodL/R, RocketPodL/R, Searchlight.
Lod1 is the distant airframe. Material names are the keys AircraftModel swaps for PBR surfaces.

Built shape: the cabin is one lofted superellipse shell with a 25 mm skin, so the door openings
show the skin's edge and the inside is lined. Doors are cut from the same surface. The tail boom
tapers, the fin is swept and cambered, the blades are airfoil sections with twist and static
droop, and the skids are bent tube.
"""
import math, os, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "suv"))
sys.dont_write_bytecode = True

import bpy, bmesh
from mathutils import Vector, Matrix, Quaternion
import prop_lib as P

P.reset()


# ------------------------------------------------------------------ materials
def mk(name, srgb, alpha=1.0, emit=0.0, rough=.6, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    col = (*P._lin(srgb), 1.0)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if alpha < 1.0:
        b.inputs["Alpha"].default_value = alpha
        if hasattr(m, "surface_render_method"):
            m.surface_render_method = "BLENDED"
    if emit:
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = col
    return m


MATS = [
    mk("Paint", (.25, .28, .20)),
    mk("Trim", (.12, .13, .11)),
    mk("Metal", (.55, .55, .53), rough=.4, metal=1.0),
    mk("Dark", (.07, .075, .08), rough=.55),
    mk("Rubber", (.04, .04, .04), rough=.9),
    mk("Seat", (.20, .21, .17), rough=.95),
    mk("Interior", (.11, .115, .12), rough=.8),
    mk("Glass", (.55, .62, .65), alpha=.18, rough=.05),
    mk("Gauge", (.62, .74, .52), emit=.6),
    mk("Lamp.Red", (.85, .08, .05), emit=1.0),
    mk("Lamp.Green", (.08, .80, .22), emit=1.0),
    mk("Lamp.White", (.92, .90, .82), emit=.4),
    mk("Disc", (.06, .065, .07)),
]
PAINT, TRIM, METAL, DARK, RUBBER, SEAT, INTERIOR, GLASS, GAUGE, RED, GREEN, WHITE, DISC = range(len(MATS))


# ------------------------------------------------------------------ space and objects
def A(x, y, z):
    """Aircraft space to Blender space (the glTF export maps it back)."""
    return Vector((x, -z, y))


def obj(name, bm, origin=(0, 0, 0), parent=None, at=(0, 0, 0)):
    """bm is in aircraft space. The object's origin sits at `origin` (aircraft space). With `at`,
    bm and origin are relative to that point (a rotor hub) instead."""
    at = Vector(at)
    if at.length:
        bmesh.ops.translate(bm, verts=bm.verts, vec=at)
        origin = Vector(origin) + at
    to_b = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    for v in bm.verts:
        v.co = to_b @ v.co
    o = A(*origin)
    bmesh.ops.translate(bm, verts=bm.verts, vec=-o)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in MATS:
        me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    return P._link(ob, parent, o)


def node(name, origin=(0, 0, 0), parent=None):
    return P.empty(name, A(*origin), parent)


def face(bm, vs, mat):
    f = bm.faces.new(vs)
    f.material_index = mat
    return f


def cube(bm, size, center, mat, rot=None):
    sx, sy, sz = (s / 2 for s in size)
    pts = [Vector((x, y, z)) for x in (-sx, sx) for y in (-sy, sy) for z in (-sz, sz)]
    if rot is not None:
        pts = [rot @ p for p in pts]
    vs = [bm.verts.new(p + Vector(center)) for p in pts]
    for f in [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]:
        face(bm, [vs[i] for i in f], mat)


def frame(d):
    """Two unit vectors square to direction d."""
    d = d.normalized()
    ref = Vector((0, 1, 0)) if abs(d.y) < .9 else Vector((1, 0, 0))
    a = d.cross(ref).normalized()
    return a, d.cross(a).normalized()


def tube(bm, pts, r, mat, sides=8, caps=True):
    """A bent tube along a polyline, radius r (a number or one per point)."""
    pts = [Vector(p) for p in pts]
    rs = r if isinstance(r, (list, tuple)) else [r] * len(pts)
    rings = []
    prev_a = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if prev_a is None:
            a, b = frame(d)
        else:
            a = (prev_a - d * prev_a.dot(d)).normalized()   # carry the frame round bends
            b = d.cross(a).normalized()
        prev_a = a
        rings.append([bm.verts.new(p + (a * math.cos(t) + b * math.sin(t)) * rs[i])
                      for t in (2 * math.pi * k / sides for k in range(sides))])
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(sides):
            face(bm, [r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k]], mat)
    if caps:
        face(bm, rings[0][::-1], mat)
        face(bm, rings[-1], mat)


def disc(bm, center, axis, radius, mat, sides=40):
    """A flat round sheet. UV maps its plane 0..1 across the diameter (the rotor disc shader)."""
    a, b = frame(Vector(axis))
    c = Vector(center)
    uv = bm.loops.layers.uv.verify()
    mid = bm.verts.new(c)
    ring = [bm.verts.new(c + (a * math.cos(t) + b * math.sin(t)) * radius)
            for t in (2 * math.pi * k / sides for k in range(sides))]
    for k in range(sides):
        f = face(bm, [mid, ring[k], ring[(k + 1) % sides]], mat)
        for loop in f.loops:
            p = loop.vert.co - c
            loop[uv].uv = (p.dot(a) / (2 * radius) + .5, p.dot(b) / (2 * radius) + .5)


# ------------------------------------------------------------------ lofting
def smooth_table(table, z):
    """Catmull-Rom through rows (z, values...) of a table sorted by z."""
    zs = [r[0] for r in table]
    if z <= zs[0]:
        return list(table[0][1:])
    if z >= zs[-1]:
        return list(table[-1][1:])
    i = max(k for k in range(len(zs) - 1) if zs[k] <= z)
    t = (z - zs[i]) / (zs[i + 1] - zs[i])
    out = []
    for c in range(1, len(table[0])):
        p0 = table[max(i - 1, 0)][c]; p1 = table[i][c]; p2 = table[i + 1][c]; p3 = table[min(i + 2, len(zs) - 1)][c]
        out.append(.5 * (2 * p1 + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    return out


def superellipse(hw, yb, yt, th, off, n_up, n_lo):
    s, c = math.sin(th), math.cos(th)
    n = n_up if s >= 0 else n_lo
    cy, h = (yb + yt) / 2, (yt - yb) / 2
    x = max(hw - off, .004) * math.copysign(abs(c) ** (2 / n), c)
    y = cy + max(h - off, .004) * math.copysign(abs(s) ** (2 / n), s)
    return x, y


def closed_loft(bm, zs, nseg, point, mat_of, caps=True):
    """A closed surface through rings at zs; point(z, th) -> Vector; mat_of(i, j) -> material."""
    rings = [[bm.verts.new(point(z, 2 * math.pi * j / nseg)) for j in range(nseg)] for z in zs]
    for i in range(len(zs) - 1):
        for j in range(nseg):
            face(bm, [rings[i][j], rings[i][(j + 1) % nseg], rings[i + 1][(j + 1) % nseg], rings[i + 1][j]], mat_of(i, j))
    if caps:
        for ring, z, idx in ((rings[0], zs[0], 0), (rings[-1], zs[-1], len(zs) - 2)):
            mid = bm.verts.new(sum((v.co for v in ring), Vector()) / nseg)
            for j in range(nseg):
                face(bm, [mid, ring[j], ring[(j + 1) % nseg]], mat_of(idx, j))
    return rings


def solid_patch(bm, outer, inner, keep, mat_out, mat_in, rim_mat, wrap=False):
    """A skin from two matching vertex grids [i][j] (j wraps when `wrap`). keep(i, j) chooses
    the faces; open edges get a rim between the two skins."""
    ni, nj = len(outer), len(outer[0])
    for i in range(ni - 1):
        for j in range(nj - 1):
            if not keep(i, j):
                continue
            face(bm, [outer[i][j], outer[i][j + 1], outer[i + 1][j + 1], outer[i + 1][j]], mat_out(i, j))
            face(bm, [inner[i + 1][j], inner[i + 1][j + 1], inner[i][j + 1], inner[i][j]], mat_in(i, j))
            for (a, b), (di, dj) in (((( i, j), (i, j + 1)), (-1, 0)), (((i + 1, j), (i + 1, j + 1)), (1, 0)),
                                     (((i, j), (i + 1, j)), (0, -1)), (((i, j + 1), (i + 1, j + 1)), (0, 1))):
                ii, jj = i + di, j + dj
                if wrap:
                    jj %= nj - 1
                if 0 <= ii < ni - 1 and 0 <= jj < nj - 1 and keep(ii, jj):
                    continue
                face(bm, [outer[a[0]][a[1]], inner[a[0]][a[1]], inner[b[0]][b[1]], outer[b[0]][b[1]]], rim_mat)


# ------------------------------------------------------------------ cabin shell
# z, half width, bottom y, top y. The collider ellipsoid is centre (0, 1.42, -0.42), radii
# (0.72, 0.84, 1.72): the shell stays inside it.
CABIN = [
    (-2.12, .040, 1.02, 1.10),
    (-2.06, .250, .88, 1.30),
    (-1.95, .430, .76, 1.54),
    (-1.78, .555, .68, 1.78),
    (-1.55, .645, .635, 1.97),
    (-1.25, .695, .612, 2.10),
    (-0.85, .718, .603, 2.19),
    (-0.40, .720, .605, 2.23),
    (0.05, .705, .615, 2.22),
    (0.45, .665, .645, 2.17),
    (0.78, .590, .72, 2.09),
    (1.02, .470, .87, 1.99),
    (1.18, .320, 1.10, 1.90),
    (1.28, .205, 1.42, 1.84),
]
N_UP, N_LO = 2.25, 2.9
NSEG = 32
SKIN = .025
DOOR_Z = (-1.42, -0.40)
PILLAR_Z = -1.50


def cab(z, th, off=0.0):
    hw, yb, yt = smooth_table(CABIN, z)
    x, y = superellipse(hw, yb, yt, th, off, N_UP, N_LO)
    return Vector((x, y, z))


def lin(a, b, n):
    return [a + (b - a) * k / n for k in range(n + 1)]


ZS = sorted(set([round(z, 4) for z in
                 [-2.12, -2.10, -2.07, -2.03, -1.98, -1.92, -1.85, -1.77, -1.68, -1.59]
                 + [PILLAR_Z] + lin(DOOR_Z[0], DOOR_Z[1], 10) + [-0.32]
                 + lin(-0.20, 1.28, 13)]))
I_PILLAR = ZS.index(PILLAR_Z)
I_DOOR0, I_DOOR1 = ZS.index(DOOR_Z[0]), ZS.index(DOOR_Z[1])


def jr(j):
    """Row index signed about the right side: 0 is just above the right waist."""
    return j if j < NSEG // 2 else j - NSEG


DOOR_ROWS = range(-3, 4)          # faces from 34 degrees below the waist to 45 above
WINDOW_ROWS = range(1, 4)


def region(i, j):
    """'door_r', 'door_l', 'glass' or 'paint' for cabin face (ring i, row j)."""
    zc = (ZS[i] + ZS[i + 1]) / 2
    r, l = jr(j), jr((NSEG // 2 - 1 - j) % NSEG)   # l: the mirrored row, read as a right row
    if I_DOOR0 <= i < I_DOOR1:
        if r in DOOR_ROWS:
            return "door_r"
        if l in DOOR_ROWS:
            return "door_l"
    if zc < PILLAR_Z and zc > -2.05:
        if 0 <= j < NSEG // 2:
            return "glass"                       # wrap-round windscreen
        if zc < -1.62 and zc > -2.0 and (r in range(-5, -2) or l in range(-5, -2)):
            return "glass"                       # chin windows, to see the landing spot
    if DOOR_Z[0] <= zc < -0.95 and 5 <= j <= 10:
        return "glass"                           # roof light behind the windscreen header
    return "paint"


root = None   # parts sit at the scene root, so their paths begin with their own names
bm = bmesh.new()
outer = [[bm.verts.new(cab(z, 2 * math.pi * j / NSEG)) for j in range(NSEG + 1)] for z in ZS]
inner = [[bm.verts.new(cab(z, 2 * math.pi * j / NSEG, SKIN)) for j in range(NSEG + 1)] for z in ZS]
# Close the seam: the last column is the first.
for grid in (outer, inner):
    for row in grid:
        bm.verts.remove(row[-1])
        row[-1] = row[0]
solid_patch(bm, outer, inner, lambda i, j: not region(i, j).startswith("door"),
            lambda i, j: GLASS if region(i, j) == "glass" else PAINT,
            lambda i, j: GLASS if region(i, j) == "glass" else INTERIOR, PAINT, wrap=True)
for grid, mat, flip in ((outer, PAINT, False), (inner, INTERIOR, True)):
    for ring in (grid[0], grid[-1]):
        pts = ring[:NSEG]
        mid = bm.verts.new(sum((v.co for v in pts), Vector()) / NSEG)
        for j in range(NSEG):
            vs = [mid, pts[j], pts[(j + 1) % NSEG]]
            face(bm, vs[::-1] if flip else vs, mat)
# Belt line: a narrow pressed strake along the waist, a real stiffener, not a painted stripe.
for side in (1, -1):
    pts = [cab(z, 0 if side > 0 else math.pi, -.012) for z in lin(-1.95, 1.0, 26)]
    for p in pts:
        p.y -= .04
    tube(bm, [p for p in pts if p.z < DOOR_Z[0] - .01], .011, TRIM, 6)
    tube(bm, [p for p in pts if p.z > DOOR_Z[1] + .01], .011, TRIM, 6)
# Windscreen centre frame and header.
tube(bm, [cab(z, math.pi / 2, -.012) for z in lin(-2.04, PILLAR_Z, 8)], .016, DARK, 6)
cabin = obj("Cabin", bm, (0, 0, 0), root)


def build_door(side, name):
    """The door cut from the cabin surface, with its own skin, a handle and hinges. The origin is
    on the front hinge line so AircraftModel swings it about local up."""
    rows = list(DOOR_ROWS)
    if side > 0:
        ths = [2 * math.pi * r / NSEG for r in range(rows[0], rows[-1] + 2)]
    else:
        ths = [math.pi - 2 * math.pi * r / NSEG for r in range(rows[0], rows[-1] + 2)]
    gap = .006
    ths[0] += (gap / .7) * (1 if side > 0 else -1)
    ths[-1] -= (gap / .7) * (1 if side > 0 else -1)
    zs = ZS[I_DOOR0:I_DOOR1 + 1]
    zs = [zs[0] + gap] + zs[1:-1] + [zs[-1] - gap]
    bm = bmesh.new()
    o = [[bm.verts.new(cab(z, t)) for t in ths] for z in zs]
    n = [[bm.verts.new(cab(z, t, SKIN)) for t in ths] for z in zs]
    glass = lambda i, j: rows[j] in WINDOW_ROWS
    solid_patch(bm, o, n, lambda i, j: True, lambda i, j: GLASS if glass(i, j) else PAINT,
                lambda i, j: GLASS if glass(i, j) else INTERIOR, PAINT)
    # Window frame bar along the sill, and the outside handle.
    sill = [cab(z, ths[rows.index(1)], -.008) for z in lin(zs[0] + .02, zs[-1] - .02, 8)]
    tube(bm, sill, .012, TRIM, 6)
    h = cab(-0.56, ths[rows.index(0)], -.03)
    tube(bm, [h + Vector((0, 0, -.07)), h + Vector((0, 0, .07))], .011, METAL, 6)
    for z in (-0.63, -0.49):
        cube(bm, (.02, .03, .02), cab(z, ths[rows.index(0)], -.012), METAL)
    hinge = cab(zs[0], 0 if side > 0 else math.pi)
    for y in (1.0, 1.75):
        p = cab(zs[0], math.asin(max(-1, min(1, (y - hinge.y) / .8))) if side > 0 else math.pi - math.asin(max(-1, min(1, (y - hinge.y) / .8))), -.01)
        tube(bm, [p + Vector((0, -.04, 0)), p + Vector((0, .04, 0))], .012, METAL, 6)
    return obj(name, bm, (hinge.x, hinge.y, zs[0]), root)


build_door(1, "DoorR")
build_door(-1, "DoorL")


# ------------------------------------------------------------------ engine fairing, mast
FAIRING = [(-0.50, .16, 2.12, 2.20), (-0.36, .30, 2.08, 2.40), (-0.12, .365, 2.08, 2.51),
           (0.40, .37, 2.08, 2.55), (0.80, .35, 2.07, 2.50), (1.04, .28, 2.04, 2.39), (1.14, .17, 2.02, 2.25)]
FZ = lin(-0.50, 1.14, 14)
bm = bmesh.new()


def fair(z, th):
    hw, yb, yt = smooth_table(FAIRING, z)
    x, y = superellipse(hw, yb, yt, th, 0, 2.6, 3.5)
    return Vector((x, y, z))


def fair_mat(i, j):
    zc = (FZ[i] + FZ[i + 1]) / 2
    side = j in (0, 19, 9, 10)
    if -0.05 < zc < 0.42 and side:
        return DARK                                   # intake screens either side
    if zc > 0.98:
        return DARK                                   # exhaust shroud
    return PAINT


closed_loft(bm, FZ, 20, fair, fair_mat)
# Cowl seams and latches: what a mechanic opens every few hours.
for z in (-0.08, 0.62):
    tube(bm, [fair(z, t) for t in lin(.15, math.pi - .15, 10)], .008, TRIM, 5)
for side in (1, -1):
    for z in (0.10, 0.30):
        p = fair(z, 0 if side > 0 else math.pi)
        cube(bm, (.012, .05, .03), (p.x + .006 * side, p.y + .09, z), METAL)
tube(bm, [(0, 2.30, 1.02), (0, 2.27, 1.22), (0, 2.25, 1.40)], [.085, .08, .075], METAL, 10)    # exhaust stack
tube(bm, [(0, 2.25, 1.38), (0, 2.25, 1.42)], .068, DARK, 10)
tube(bm, [(0, 2.50, -0.05), (0, 2.80, -0.05)], .055, METAL, 10)                                # mast
tube(bm, [(0, 2.60, -0.05), (0, 2.64, -0.05)], .15, DARK, 14)                                  # swashplate
for k in range(4):
    a = k * math.pi / 2 + .4
    tube(bm, [(math.cos(a) * .12, 2.64, -0.05 + math.sin(a) * .12), (math.cos(a) * .12, 2.82, -0.05 + math.sin(a) * .12)], .009, METAL, 5)
# Beacon and the antenna that every working airframe grows.
tube(bm, [(0, 2.53, 1.20), (0, 2.58, 1.20)], .035, DARK, 8)
cube(bm, (.012, .34, .05), (0, 2.66, 0.86), DARK, Matrix.Rotation(-.35, 3, "X"))
obj("EngineDeck", bm, (0, 2.3, 0.3), root)
bm = bmesh.new()
tube(bm, [(0, 2.58, 1.20), (0, 2.66, 1.20)], .032, RED, 8)
obj("Beacon", bm, (0, 2.62, 1.2), root)


# ------------------------------------------------------------------ tail boom, fin, stabiliser
BOOM = [(1.00, .215, 1.62), (2.0, .19, 1.64), (3.4, .15, 1.67), (4.8, .115, 1.70), (5.70, .088, 1.72)]
BZ = lin(1.00, 5.70, 16)


def boom(z, th):
    r, cy = smooth_table(BOOM, z)
    return Vector((math.cos(th) * r, cy + math.sin(th) * r * 1.05, z))


bm = bmesh.new()
closed_loft(bm, BZ, 14, boom, lambda i, j: TRIM if 13 <= i <= 13 else PAINT)
# Tail-rotor drive shaft cover along the top of the boom, with its bearing hangers.
tube(bm, [boom(z, math.pi / 2) + Vector((0, .02, 0)) for z in lin(1.25, 5.25, 8)], .028, PAINT, 8)
for z in lin(1.6, 4.9, 4):
    cube(bm, (.07, .03, .05), boom(z, math.pi / 2) + Vector((0, .025, 0)), DARK)


def foil(chord, thick):
    """A cambered airfoil outline, nose at x=0, chord along +x."""
    pts = []
    for k in range(9):
        t = (1 - math.cos(math.pi * k / 8)) / 2
        y = 5 * thick * (.2969 * math.sqrt(t) - .126 * t - .3516 * t * t + .2843 * t ** 3 - .1015 * t ** 4)
        pts.append((t * chord, y * chord))
    upper = pts
    lower = [(x, -y * .75) for x, y in pts[::-1]][1:-1]
    return upper + lower


def wing(bm, sections, mat):
    """Lofts airfoil sections: each (origin Vector, chord dir, thickness dir, chord, thickness)."""
    rings = []
    for o, cd, td, chord, th in sections:
        rings.append([bm.verts.new(o + cd * x + td * y) for x, y in foil(chord, th)])
    n = len(rings[0])
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(n):
            face(bm, [r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k]], mat)
    face(bm, rings[0][::-1], mat)
    face(bm, rings[-1], mat)


# Vertical fin: swept, root chord 0.62 at the boom, the collider box (0, 2.08, 5.5) 1.05 x 0.62.
wing(bm, [(Vector((0, y, 5.19 + (y - 1.56) * .26)), Vector((0, 0, 1)), Vector((1, 0, 0)), .62 - (y - 1.56) * .21, .1)
          for y in lin(1.56, 2.60, 4)], PAINT)
# Lower fin and tail skid: it is what strikes first on a flared landing.
wing(bm, [(Vector((0, y, 5.36 + (1.56 - y) * .3)), Vector((0, 0, 1)), Vector((1, 0, 0)), .34, .1) for y in lin(1.62, 1.22, 2)], PAINT)
tube(bm, [(0, 1.26, 5.48), (0, 1.15, 5.70), (0, 1.17, 5.80)], .014, METAL, 6)
# Horizontal stabiliser with end plates.
wing(bm, [(Vector((x, 1.70, 4.95)), Vector((0, 0, 1)), Vector((0, 1, 0)), .42, .11) for x in lin(-.75, .75, 4)], PAINT)
for x in (-.76, .76):
    wing(bm, [(Vector((x, y, 4.97)), Vector((0, 0, 1)), Vector((1, 0, 0)), .36, .09) for y in lin(1.58, 1.90, 2)], TRIM)
# Tail-rotor gearbox on the fin's right face.
tube(bm, [(.03, 1.98, 5.62), (.20, 1.98, 5.62)], [.075, .06], DARK, 10)
tube(bm, [(.03, 2.20, 5.48), (.05, 2.02, 5.58)], .02, METAL, 6)
obj("TailBoom", bm, (0, 1.65, 3.4), root)


# ------------------------------------------------------------------ rotors
def blade(bm, axis_out, up, r0, r1, chord, thick, twist_deg, droop, mat, tip_mat, tip_len):
    """A rotor blade lofted from airfoil sections, leading edge toward `-chord dir`."""
    axis_out = axis_out.normalized()
    lead = up.cross(axis_out).normalized()       # rotation direction: the leading edge
    secs = []
    rs = lin(r0, r1 - tip_len, 6)
    for r in rs:
        tw = math.radians(twist_deg) * (r - r0) / (r1 - r0)
        cd = (-lead * math.cos(tw) + up * math.sin(tw)).normalized()
        td = up * math.cos(tw) + lead * math.sin(tw)
        o = axis_out * r + up * (-droop * (r / r1) ** 2) + lead * chord * .3
        secs.append((o, cd, td, chord, thick))
    wing(bm, secs, mat)
    tip = []
    for r in lin(r1 - tip_len, r1, 1):
        cd = (-lead).normalized()
        o = axis_out * r + up * (-droop * (r / r1) ** 2) + lead * chord * .3
        tip.append((o, cd, up, chord * (1 if r < r1 else .8), thick))
    wing(bm, tip, tip_mat)


HUB = (0, 2.86, -0.05)
main = node("MainRotor", HUB, root)
bm = bmesh.new()
tube(bm, [(0, -.10, 0), (0, .10, 0)], .075, METAL, 12)
tube(bm, [(0, .10, 0), (0, .16, 0)], .045, DARK, 10)
for k in range(4):
    a = k * math.pi / 2
    out = Vector((math.cos(a), 0, math.sin(a)))
    tube(bm, [out * .06, out * .30], [.05, .04], METAL, 8)
    cube(bm, (.07, .05, .05), out * .25 + Vector((0, .05, 0)), DARK)
obj("MainHub", bm, (0, 0, 0), main, HUB)
bm = bmesh.new()
for k in range(4):
    a = k * math.pi / 2
    blade(bm, Vector((math.cos(a), 0, math.sin(a))), Vector((0, 1, 0)), .30, 4.15, .19, .12, -7, .10, DARK, TRIM, .22)
obj("MainBlades", bm, (0, 0, 0), main, HUB)
bm = bmesh.new()
disc(bm, (0, -.02, 0), (0, 1, 0), 4.15, DISC)
obj("MainDisc", bm, (0, 0, 0), main, HUB)

TAIL_HUB = (0.27, 1.98, 5.62)
tail = node("TailRotor", TAIL_HUB, root)
bm = bmesh.new()
tube(bm, [(-.07, 0, 0), (.06, 0, 0)], .045, METAL, 10)
obj("TailHub", bm, (0, 0, 0), tail, TAIL_HUB)
bm = bmesh.new()
for s in (1, -1):
    blade(bm, Vector((0, s, 0)), Vector((1, 0, 0)), .07, .72, .10, .12, -4, 0, DARK, TRIM, .08)
obj("TailBlades", bm, (0, 0, 0), tail, TAIL_HUB)
bm = bmesh.new()
disc(bm, (.01, 0, 0), (1, 0, 0), .72, DISC, 24)
obj("TailDisc", bm, (0, 0, 0), tail, TAIL_HUB)


# ------------------------------------------------------------------ skids
bm = bmesh.new()
for x in (.98, -.98):
    path = [(x, .07, 1.12), (x, .07, -1.20), (x, .085, -1.40), (x, .14, -1.54), (x, .24, -1.62), (x, .33, -1.64)]
    tube(bm, path, .042, DARK, 10)
    cube(bm, (.05, .016, 1.6), (x, .022, -0.2), METAL)            # wear shoe, where it scrapes
    tube(bm, [(x, .07, 1.12), (x, .07, 1.16)], .036, RUBBER, 10)  # end cap
for z in (-1.00, 0.70):
    yb = smooth_table(CABIN, z)[1]
    arc = [(-.98, .09, z), (-.94, .32, z), (-.82, .52, z), (-.58, yb + .02, z), (0, yb + .035, z),
           (.58, yb + .02, z), (.82, .52, z), (.94, .32, z), (.98, .09, z)]
    tube(bm, arc, .046, DARK, 10)
    for x in (-.45, .45):
        cube(bm, (.10, .05, .12), (x, yb + .05, z), METAL)        # fuselage clamps
# Boarding step on the front cross tube.
for x in (.86, -.86):
    cube(bm, (.10, .02, .22), (x, .44, -1.00), METAL)
obj("Skids", bm, (0, .3, -0.2), root)


# ------------------------------------------------------------------ pylons and stores
for side, s in (("L", -1), ("R", 1)):
    bm = bmesh.new()
    cube(bm, (.66, .09, .30), (s * .97, 1.16, -0.35), DARK)
    cube(bm, (.08, .10, .26), (s * 1.24, 1.08, -0.35), DARK)
    tube(bm, [(s * .70, 1.08, -0.35), (s * 1.18, 1.12, -0.35)], .02, METAL, 6)   # strut
    obj("Pylon" + side, bm, (s * 1.0, 1.15, -0.35), root)
    # Gun pod: a short fairing round a single 7.62 gun, its belt fed from the drum behind.
    bm = bmesh.new()
    zs = lin(-0.92, 0.34, 8)
    prof = lambda z: .135 * min(1, (z + .96) / .2) ** .5 * min(1, (0.38 - z) / .25) ** .5
    rings = [[bm.verts.new(Vector((s * 1.24 + math.cos(t) * max(prof(z), .03), .98 + math.sin(t) * max(prof(z), .03), z)))
              for t in (2 * math.pi * k / 14 for k in range(14))] for z in zs]
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(14):
            face(bm, [r0[k], r0[(k + 1) % 14], r1[(k + 1) % 14], r1[k]], DARK)
    face(bm, rings[0][::-1], DARK)
    face(bm, rings[-1], DARK)
    tube(bm, [(s * 1.24, .98, -0.90), (s * 1.24, .98, -1.18)], .022, METAL, 8)
    tube(bm, [(s * 1.24, .98, -1.18), (s * 1.24, .98, -1.25)], .03, DARK, 8)      # flash hider
    for z in (-0.6, 0.0):
        tube(bm, [(s * 1.24, 1.11, z), (s * 1.24, 1.08, z)], .02, METAL, 6)       # hanger lugs
    obj("GunPod" + side, bm, (s * 1.24, .98, -0.3), root)
    # Rocket pod: seven tubes in a drum, open at the front.
    bm = bmesh.new()
    zs = lin(-1.00, 0.36, 6)
    rp = lambda z: .19 if z > -0.95 else .175
    rings = [[bm.verts.new(Vector((s * 1.24 + math.cos(t) * rp(z), .98 + math.sin(t) * rp(z), z)))
              for t in (2 * math.pi * k / 18 for k in range(18))] for z in zs]
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(18):
            face(bm, [r0[k], r0[(k + 1) % 18], r1[(k + 1) % 18], r1[k]], DARK)
    face(bm, rings[0][::-1], RUBBER)
    face(bm, rings[-1], DARK)
    centres = [(0, 0)] + [(math.cos(a) * .115, math.sin(a) * .115) for a in (math.pi / 3 * k for k in range(6))]
    for cx, cy in centres:
        tube(bm, [(s * 1.24 + cx, .98 + cy, -1.012), (s * 1.24 + cx, .98 + cy, -0.99)], .048, METAL, 10)
    for z in (-0.75, 0.2):
        tube(bm, [(s * 1.24, .98, z - .03), (s * 1.24, .98, z + .03)], .196, TRIM, 18)  # bands
    obj("RocketPod" + side, bm, (s * 1.24, .98, -0.3), root)


# ------------------------------------------------------------------ searchlight, nav lights
bm = bmesh.new()
d = Vector((0, -.31, -1)).normalized()
c = Vector((0, .62, -1.86))
tube(bm, [c - d * .08, c + d * .10], .095, DARK, 14)
disc(bm, c + d * .102, d, .085, WHITE, 14)
cube(bm, (.04, .10, .04), (0, .70, -1.84), DARK)
obj("Searchlight", bm, tuple(c), root)
bm = bmesh.new()
for x, mat in ((-1, RED), (1, GREEN)):
    p = cab(0.15, 0 if x > 0 else math.pi, -.005)
    p.y = 1.06
    p.x = x * (smooth_table(CABIN, 0.15)[0] - .01)
    tube(bm, [p, p + Vector((x * .03, 0, 0))], .022, mat, 8)
obj("NavLights", bm, (0, 1.06, 0.15), root)


# ------------------------------------------------------------------ cockpit
interior = node("Interior", (0, 1.2, -1.0), root)
bm = bmesh.new()
cube(bm, (.80, .04, 1.22), (0, .74, -1.01), INTERIOR)                     # floor
# Bulkhead behind the seats: the inner skin's own section, so it meets the shell all round.
pts = [cab(-0.38, 2 * math.pi * j / NSEG, SKIN + .005) for j in range(NSEG)]
mid = bm.verts.new(Vector((0, sum(p.y for p in pts) / NSEG, -0.38)))
vs = [bm.verts.new(p) for p in pts]
mid2 = bm.verts.new(Vector((0, mid.co.y, -0.36)))
vs2 = [bm.verts.new(p + Vector((0, 0, .02))) for p in pts]
for j in range(NSEG):
    face(bm, [mid, vs[j], vs[(j + 1) % NSEG]], INTERIOR)
    face(bm, [mid2, vs2[(j + 1) % NSEG], vs2[j]], INTERIOR)
    face(bm, [vs[j], vs2[j], vs2[(j + 1) % NSEG], vs[(j + 1) % NSEG]], INTERIOR)
# Instrument panel on a centre post, glare shield, and the gauges the pilot reads.
cube(bm, (.92, .30, .06), (0, 1.27, -1.50), INTERIOR, Matrix.Rotation(.25, 3, "X"))
cube(bm, (.96, .03, .22), (0, 1.43, -1.55), DARK)
cube(bm, (.16, .52, .14), (0, .98, -1.42), INTERIOR)                      # pedestal
for x in (.36, -.36):
    for z, y in ((-1.58, .80), ):
        cube(bm, (.10, .03, .16), (x - .1, y, z), METAL)                      # pedals
        cube(bm, (.10, .03, .16), (x + .1, y, z), METAL)
for k, (x, y) in enumerate([(.30, 1.33), (.42, 1.33), (.30, 1.21), (.42, 1.21), (.18, 1.27), (-.30, 1.30), (-.42, 1.30)]):
    cube(bm, (.095, .095, .02), (x, y, -1.47 + (y - 1.27) * .25), DARK, Matrix.Rotation(.25, 3, "X"))
obj("Cockpit", bm, (0, 1.0, -1.0), interior)
bm = bmesh.new()
for x, y in [(.30, 1.33), (.42, 1.33), (.30, 1.21), (.42, 1.21), (.18, 1.27), (-.30, 1.30), (-.42, 1.30)]:
    cc = Vector((x, y, -1.455 + (y - 1.27) * .25))
    disc(bm, cc, Vector((0, math.sin(.25), 1)).normalized() * -1, .038, GAUGE, 12)
obj("Gauges", bm, (0, 1.27, -1.48), interior)
bm = bmesh.new()
for x in (.36, -.36):
    cube(bm, (.42, .10, .46), (x, .92, -0.84), SEAT)                          # cushion
    cube(bm, (.42, .62, .09), (x, 1.30, -0.55), SEAT, Matrix.Rotation(.18, 3, "X"))   # back
    cube(bm, (.24, .16, .08), (x, 1.70, -0.50), SEAT, Matrix.Rotation(.18, 3, "X"))   # head rest
    for dx in (-.19, .19):
        tube(bm, [(x + dx, .72, -1.02), (x + dx, .86, -1.02)], .015, METAL, 5)    # seat frame
        tube(bm, [(x + dx, .72, -0.62), (x + dx, .86, -0.62)], .015, METAL, 5)
    for dx in (-.12, .12):                                                       # harness
        tube(bm, [(x + dx, 1.58, -0.58), (x + dx * .4, 1.12, -0.75), (x, .97, -0.82)], .012, DARK, 4, caps=False)
obj("Seats", bm, (0, 1.0, -0.8), interior)
bm = bmesh.new()
tube(bm, [(0, 0, 0), (0, .25, -.02), (0, .44, -.06)], .014, DARK, 6)
tube(bm, [(0, .40, -.06), (0, .52, -.08)], .022, RUBBER, 8)
cube(bm, (.08, .03, .06), (0, .01, 0), METAL)
obj("Cyclic", bm, (0, 0, 0), interior, (.36, .74, -1.18))
bm = bmesh.new()
tube(bm, [(0, 0, 0), (0, .10, -.30)], .016, DARK, 6)
tube(bm, [(0, .10, -.30), (0, .12, -.40)], .026, RUBBER, 8)
cube(bm, (.06, .06, .06), (0, 0, 0), METAL)
obj("Collective", bm, (0, 0, 0), interior, (.10, .88, -0.66))


# ------------------------------------------------------------------ distant airframe
lod = node("Lod1", (0, 1.2, 0), root)
bm = bmesh.new()
lz = [-2.12, -1.95, -1.55, -0.85, 0.05, 0.78, 1.18, 1.28]
closed_loft(bm, lz, 12, lambda z, th: cab(z, th),
            lambda i, j: GLASS if (lz[i] < -1.5 and 0 < j < 6) else PAINT)
closed_loft(bm, lin(1.0, 5.7, 3), 6, boom, lambda i, j: PAINT)
closed_loft(bm, lin(-0.45, 1.1, 3), 8, fair, lambda i, j: PAINT)
cube(bm, (.08, 1.0, .5), (0, 2.08, 5.5), PAINT)
cube(bm, (1.5, .05, .4), (0, 1.70, 5.15), PAINT)
for x in (.98, -.98):
    tube(bm, [(x, .07, 1.12), (x, .07, -1.3), (x, .3, -1.62)], .045, DARK, 4)
for z in (-1.0, 0.7):
    tube(bm, [(-.98, .09, z), (-.8, .55, z), (.8, .55, z), (.98, .09, z)], .045, DARK, 4)
obj("LodAirframe", bm, (0, 1.2, 0), lod)


# ------------------------------------------------------------------ shading, checks, output
for o in bpy.context.scene.objects:
    if o.type != "MESH":
        continue
    for p in o.data.polygons:
        p.use_smooth = True
    if hasattr(o.data, "set_sharp_from_angle"):
        o.data.set_sharp_from_angle(angle=math.radians(38))
    if not o.data.uv_layers:
        o.data.uv_layers.new(name="UVMap")

total = 0
for o in bpy.context.scene.objects:
    if o.type == "MESH":
        o.data.calc_loop_triangles()
        n = len(o.data.loop_triangles)
        total += n
        print(f"  {o.name}: {n}")
print("--- total tris", total)

renders = os.path.join(HERE, "renders")
os.makedirs(renders, exist_ok=True)
open(os.path.join(renders, ".gdignore"), "w").close()
asset = os.path.join(HERE, "..", "..", "..", "assets", "vehicles", "kestrel")
os.makedirs(asset, exist_ok=True)
out = P.export("kestrel", renders)
shutil.move(out, os.path.join(asset, "kestrel.glb"))

# Review renders: the detailed airframe only, rotor stopped.
for name in ("MainDisc", "TailDisc", "LodAirframe", "RocketPodL", "RocketPodR"):
    bpy.data.objects[name].hide_render = True
P.render("kestrel", renders, res=900)
bpy.data.objects["DoorR"].rotation_euler.z = math.radians(-70)
bpy.data.objects["DoorL"].rotation_euler.z = math.radians(70)
for name in ("GunPodL",):
    bpy.data.objects[name].hide_render = True
bpy.data.objects["RocketPodL"].hide_render = False
P.render("kestrel", renders, res=900, tag="_open")
print("DONE")
