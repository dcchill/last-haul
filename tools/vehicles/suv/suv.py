"""Lifted four-door box SUV (late-90s 4x4), house-style low poly. No brand lettering.

    blender -b --factory-startup -P tools/vehicles/suv/suv.py

Writes assets/vehicles/suv/suv.glb and review renders to renders/. Doors, hood, tailgate,
fuel flap, wheels, steering wheel, gauge needles and warning lamps are separate nodes with
their origins on the hinge or axle; data/vehicles.json names them.
"""
import math, os, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True

import bmesh
from mathutils import Matrix, Vector
import prop_lib as P

P.reset()
paint = P.mat("Paint", (.72, .72, .69))
glass = P.mat("Glass", (.11, .15, .19))
trim = P.mat("Trim", (.095, .095, .10))
metal = P.mat("Metal", (.34, .33, .31))
amber = P.mat("LampAmber", (.82, .42, .05))
red = P.mat("LampRed", (.52, .07, .04))
lens = P.mat("LampLens", (.80, .83, .80))
lining = P.mat("Lining", (.27, .26, .23))
seat = P.mat("Seat", (.22, .23, .20))
needle = P.mat("Needle", (.95, .38, .08), emissive=1.2)
warn = P.mat("WarnRed", (.95, .10, .05), emissive=2.0)
# Glass is see-through, so the cabin shows and the driver can see out.
g = next(n for n in glass.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
g.inputs["Alpha"].default_value = .22
g.inputs["Roughness"].default_value = .06
if hasattr(glass, "surface_render_method"):
    glass.surface_render_method = "BLENDED"
MATS = [paint, glass, trim, metal, amber, red, lens, lining, seat, needle, warn]
PAINT, GLASS, TRIM, METAL, AMBER, RED, LENS, LINING, SEAT, NEEDLE, WARN = range(11)

HW = .85                      # body half width
AXLE_F, AXLE_R = -1.31, 1.31  # wheel centres along Y
TRACK = .765                  # wheel centre |x|
WHEEL_R = .395                # tyre vertex radius
SIDES = 10
FLAT = WHEEL_R * math.cos(math.pi / SIDES)
AXLE_Z = FLAT + .018          # tread blocks sit on the ground

root = P.empty("Suv_Root")


# ------------------------------------------------------------------ geometry helpers
def solid(bm, verts, faces, mat):
    vs = [bm.verts.new(v) for v in verts]
    out = []
    for f in faces:
        face = bm.faces.new([vs[i] for i in f])
        face.material_index = mat
        out.append(face)
    return out


def cube(bm, size, center, mat, rot=None):
    sx, sy, sz = (s / 2 for s in size)
    pts = [Vector((x, y, z)) for x in (-sx, sx) for y in (-sy, sy) for z in (-sz, sz)]
    if rot:
        pts = [rot @ p for p in pts]
    faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return solid(bm, [p + Vector(center) for p in pts], faces, mat)


def prism(bm, yz, x0, x1, mat):
    """Polygon in the YZ plane extruded from x0 to x1; either may be a function of z."""
    fx = lambda x, z: x(z) if callable(x) else x
    n = len(yz)
    verts = [(fx(x0, z), y, z) for y, z in yz] + [(fx(x1, z), y, z) for y, z in yz]
    faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    faces += [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    return solid(bm, verts, faces, mat)


def tube(bm, p0, p1, r, mat, sides=6):
    p0, p1 = Vector(p0), Vector(p1)
    q = (p1 - p0).to_track_quat("Z", "Y")
    ring = [q @ Vector((math.cos(a) * r, math.sin(a) * r, 0))
            for a in (2 * math.pi * i / sides for i in range(sides))]
    verts = [p0 + v for v in ring] + [p1 + v for v in ring]
    faces = [tuple(range(sides - 1, -1, -1)), tuple(range(sides, 2 * sides))]
    faces += [(i, (i + 1) % sides, (i + 1) % sides + sides, i + sides) for i in range(sides)]
    return solid(bm, verts, faces, mat)


def part(name, bm, origin=(0, 0, 0)):
    """bm is in world space."""
    origin = Vector(origin)
    bmesh.ops.translate(bm, verts=bm.verts, vec=-origin)
    obj = P.mesh(name, bm, origin, None, root)
    for m in MATS:
        obj.data.materials.append(m)
    return obj


# ------------------------------------------------------------------ shared shapes
def side_x(z):
    """Outer face of the greenhouse, which leans in above the belt."""
    return .82 - (z - 1.24) * (.085 / .455)


def front_y(z):
    return -.64 + (z - 1.24) * (.41 / .455)


def rear_y(z):
    return 2.185 - (z - 1.24) * (.255 / .475)


def hood_z(y):
    return 1.105 + (y + 1.80) * (1.262 - 1.105) / 1.16


def panel(bm, yz, s, outer, thick, mat):
    """A side panel on side s: polygon in (y, z), from |x| = outer - thick to outer."""
    return prism(bm, yz, s * (outer - thick), s * outer, mat)


def leaning(bm, yz, s, mat, thick=.045, proud=0.0):
    """A greenhouse piece on side s that follows the tumblehome."""
    return prism(bm, yz, lambda z: s * (side_x(z) - thick), lambda z: s * (side_x(z) + proud), mat)


def pane(bm, low, high, w_low, w_high, out, mat):
    """Thin slab laid on a sloped end face. low/high are (y, z); out is the Y direction it faces."""
    (y0, z0), (y1, z1) = low, high
    n = Vector((0, (z1 - z0), -(y1 - y0))).normalized()
    if n.y * out < 0:
        n = -n
    quad = [Vector((-w_low, y0, z0)), Vector((w_low, y0, z0)),
            Vector((w_high, y1, z1)), Vector((-w_high, y1, z1))]
    verts = [p - n * .003 for p in quad] + [p + n * .004 for p in quad]
    solid(bm, verts, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2),
                      (2, 6, 7, 3), (3, 7, 4, 0)], mat)


def loop(bm, poly, s, r, mat):
    """A rubber seal round a side window."""
    pts = [(s * (side_x(z) + .002), y, z) for y, z in poly]
    for i in range(len(pts)):
        tube(bm, pts[i], pts[(i + 1) % len(pts)], r, mat, 4)


SIDE_WINDOWS = [
    [(-.49, 1.295), (.27, 1.295), (.31, 1.635), (-.17, 1.635)],
    [(.43, 1.295), (1.09, 1.295), (1.085, 1.635), (.44, 1.635)],
    [(1.23, 1.295), (1.97, 1.295), (1.81, 1.645), (1.20, 1.645)],
]
FRONT_DOOR = [(-.726, .575), (.336, .575), (.336, 1.255), (-.726, 1.252)]
REAR_DOOR = [(.344, .575), (.80, .575), (.80, .90), (.91, 1.02), (1.19, 1.08),
             (1.206, 1.255), (.344, 1.255)]
FENDER = [(-1.86, .58), (-1.86, 1.07), (-1.80, 1.105), (-.735, 1.249), (-.735, .56), (-.85, .56),
          (-.85, .72), (-1.03, .92), (-1.59, .92), (-1.77, .72), (-1.77, .58)]
QUARTER = [(1.214, 1.262), (2.18, 1.262), (2.222, 1.08), (2.222, .56), (1.77, .56), (1.77, .72),
           (1.59, .92), (1.03, .92), (.85, .72), (.85, .56), (.808, .56), (.808, .896),
           (.916, 1.012), (1.198, 1.072)]

# ------------------------------------------------------------------ body that never moves
body = bmesh.new()
for s in (-1, 1):
    panel(body, FENDER, s, HW, .03, PAINT)
    panel(body, QUARTER, s, HW, .03, PAINT)
    panel(body, [(-.85, .52), (.85, .52), (.85, .567), (-.85, .567)], s, HW, .03, TRIM)   # rocker
    # character line, broken at the doors
    cube(body, (.012, 1.06, .014), (s * (HW + .001), -1.27, 1.035), PAINT)
    cube(body, (.012, .98, .014), (s * (HW + .001), 1.72, 1.035), PAINT)
    # belt ledge behind the doors
    cube(body, (.07, .96, .012), (s * (HW - .037), 1.70, 1.256), PAINT)
    # pillars: A, B, C, D and the cant rail over the doors
    for poly in ([(-.655, 1.256), (-.50, 1.256), (-.17, 1.665), (-.24, 1.70)],
                 [(.275, 1.256), (.425, 1.256), (.44, 1.665), (.31, 1.665)],
                 [(1.095, 1.256), (1.225, 1.256), (1.195, 1.665), (1.09, 1.665)],
                 [(1.975, 1.256), (2.18, 1.256), (1.93, 1.71), (1.815, 1.665)],
                 [(-.245, 1.655), (1.94, 1.665), (1.93, 1.712), (-.225, 1.697)]):
        leaning(body, poly, s, PAINT)
    loop(body, SIDE_WINDOWS[2], s, .012, TRIM)
    # rear corners
    cube(body, (HW - .695, .034, .70), (s * (HW + .695) / 2, 2.204, .91), PAINT)
# nose panel and header, cowl, rear sill
cube(body, (2 * HW - .06, .03, .49), (0, -1.845, .825), PAINT)
prism(body, [(-1.862, 1.068), (-1.80, 1.083), (-1.80, 1.105), (-1.862, 1.09)], -HW + .03, HW - .03, PAINT)
prism(body, [(-.70, 1.236), (-.602, 1.246), (-.602, 1.262), (-.70, 1.256)], -HW + .03, HW - .03, PAINT)
cube(body, (1.388, .028, .235), (0, 2.206, .678), PAINT)
# roof and windshield header
prism(body, [(-.255, 1.688), (1.945, 1.707), (1.945, 1.728), (-.255, 1.712)], -.74, .74, PAINT)
tube(body, (-.72, -.24, 1.69), (.72, -.24, 1.69), .022, PAINT)
part("Body", body)

# ------------------------------------------------------------------ fixed glass
win = bmesh.new()
for s in (-1, 1):
    leaning(win, SIDE_WINDOWS[2], s, GLASS, .012, -.004)
pane(win, (front_y(1.265), 1.265), (front_y(1.682), 1.682), .775, .715, -1, GLASS)
part("Windows", win)

# ------------------------------------------------------------------ doors
def hang(child, parent):
    """Parents without moving, so the child swings with it."""
    world = child.matrix_world.translation.copy()
    child.parent = parent
    child.matrix_parent_inverse = Matrix()
    child.location = world - parent.matrix_world.translation
    __import__("bpy").context.view_layer.update()


def door(name, s, shell, window, hinge_y, handle_y, mouldings):
    bm = bmesh.new()
    panel(bm, shell, s, HW, .022, PAINT)
    ys = [p[0] for p in shell]
    # inner trim, a sill ledge and an armrest
    panel(bm, [(min(ys) + .02, .60), (max(ys) - .06, .60), (max(ys) - .06, 1.00),
               (max(ys) - .02, 1.235), (min(ys) + .02, 1.235)], s, HW - .025, .02, LINING)
    mid = (min(ys) + max(ys)) / 2
    cube(bm, (.075, max(ys) - min(ys) - .02, .012), (s * (HW - .04), mid, 1.255), PAINT)
    cube(bm, (.06, .34, .045), (s * (HW - .07), mid, .91), TRIM)
    cube(bm, (.04, .21, .036), (s * (HW + .016), handle_y, 1.12), TRIM)
    for y0, y1 in mouldings:
        cube(bm, (.032, y1 - y0, .062), (s * (HW + .012), (y0 + y1) / 2, .735), TRIM)
    loop(bm, window, s, .014, TRIM)
    made = part(name, bm, (s * HW, hinge_y, .9))
    # The glass is its own node, so a broken window can be taken out.
    pane_bm = bmesh.new()
    leaning(pane_bm, window, s, GLASS, .012, -.004)
    hang(part(name.replace("Door", "Glass"), pane_bm, (s * HW, hinge_y, .9)), made)
    return made


doors = {}
for s, side in ((1, "L"), (-1, "R")):
    doors["F" + side] = door("Door_F" + side, s, FRONT_DOOR, SIDE_WINDOWS[0], -.726, .17,
                             ((-.70, .31),))
    doors["R" + side] = door("Door_R" + side, s, REAR_DOOR, SIDE_WINDOWS[1], .344, .99,
                             ((.37, .755),))

# ------------------------------------------------------------------ hood
hood = bmesh.new()
prism(hood, [(-1.795, 1.087), (-.708, 1.234), (-.708, 1.254), (-1.795, 1.107)], -HW + .033, HW - .033, PAINT)
tilt = Matrix.Rotation(math.atan2(1.262 - 1.105, 1.16), 3, "X")
for s in (-1, 1):
    cube(hood, (.035, .90, .018), (s * .27, -1.22, hood_z(-1.22) + .004), PAINT, tilt)
part("Hood", hood, (0, -.71, 1.245))

# ------------------------------------------------------------------ tailgate
gate = bmesh.new()
cube(gate, (1.376, .028, .46), (0, 2.206, 1.030), PAINT)
cube(gate, (1.32, .012, .40), (0, 2.18, 1.030), LINING)
pane(gate, (rear_y(1.28), 1.28), (rear_y(1.66), 1.66), .715, .665, 1, GLASS)
for s in (-1, 1):
    tube(gate, (s * .715, 2.188, 1.262), (s * .668, rear_y(1.665), 1.668), .028, PAINT, 6)
tube(gate, (-.668, rear_y(1.668), 1.672), (.668, rear_y(1.668), 1.672), .03, PAINT, 6)
cube(gate, (.66, .028, .06), (0, 2.232, 1.095), TRIM)
cube(gate, (.58, .012, .155), (0, 2.226, .99), METAL)
cube(gate, (.11, .022, .045), (0, 2.23, .875), TRIM)
tube(gate, (.02, rear_y(1.28) + .02, 1.28), (-.20, rear_y(1.36) + .022, 1.36), .011, TRIM, 4)
tube(gate, (-.39, rear_y(1.37) + .022, 1.37), (-.09, rear_y(1.37) + .022, 1.37), .011, TRIM, 4)
part("Tailgate", gate, (0, 1.93, 1.70))

# ------------------------------------------------------------------ fuel flap
flap = bmesh.new()
cube(flap, (.012, .19, .17), (HW + .007, 1.93, 1.0), PAINT)
cube(flap, (.006, .012, .13), (HW + .016, 1.99, 1.0), TRIM)
part("Fuel_Flap", flap, (HW, 1.835, 1.0))
# ------------------------------------------------------------------ fender flares, mouldings
flares = bmesh.new()
INNER = [(-.465, .50), (-.465, .715), (-.285, .915), (.285, .915), (.465, .715), (.465, .50)]
OUTER = [(-.555, .50), (-.555, .745), (-.33, 1.0), (.33, 1.0), (.555, .745), (.555, .50)]
for cy in (AXLE_F, AXLE_R):
    for s in (-1, 1):
        verts = []
        for x in (s * (HW - .02), s * (HW + .075)):
            drop = .012 if abs(x) > HW else 0.0      # outer lip turns down slightly
            verts += [(x, cy + y, z) for y, z in INNER]
            verts += [(x, cy + y, z - drop) for y, z in OUTER]
        faces = []
        for i in range(5):
            a, b, c, d = i, i + 1, i + 7, i + 6                  # inner0 inner1 outer1 outer0
            faces += [(a, b, c, d), (a + 12, d + 12, c + 12, b + 12),
                      (d, c, c + 12, d + 12), (a, a + 12, b + 12, b)]
        faces += [(0, 6, 18, 12), (5, 17, 23, 11)]
        solid(flares, verts, faces, PAINT)
part("Fender_Flares", flares)

# ------------------------------------------------------------------ bumpers
fb = bmesh.new()
cube(fb, (1.72, .15, .20), (0, -1.915, .655), TRIM)
cube(fb, (1.50, .11, .07), (0, -1.885, .535), TRIM)
for s in (-1, 1):
    cube(fb, (.13, .05, .245), (s * .50, -1.99, .65), TRIM)
    cube(fb, (.06, .16, .20), (s * .845, -1.84, .655), TRIM)
part("Bumper_Front", fb)

rb = bmesh.new()
cube(rb, (1.80, .16, .27), (0, 2.265, .665), TRIM)
for s in (-1, 1):
    prism(rb, [(1.855, .56), (2.23, .53), (2.23, .80), (1.855, .80)],
          s * (HW - .03), s * (HW + .045), TRIM)
part("Bumper_Rear", rb)

# ------------------------------------------------------------------ front face
face = bmesh.new()
cube(face, (1.62, .03, .315), (0, -1.865, .915), TRIM)
cube(face, (.90, .018, .252), (0, -1.884, .905), PAINT)
for i in range(7):
    x = (i - 3) * .124
    cube(face, (.092, .012, .212), (x, -1.896, .905), TRIM)
    cube(face, (.012, .008, .20), (x, -1.904, .905), METAL)
part("Grille", face)

front = bmesh.new()
for s in (-1, 1):
    cube(front, (.25, .016, .252), (s * .605, -1.884, .905), PAINT)
    cube(front, (.215, .012, .155), (s * .605, -1.896, .948), TRIM)
    cube(front, (.17, .016, .13), (s * .605, -1.904, .948), LENS)
    cube(front, (.215, .018, .062), (s * .605, -1.896, .818), AMBER)
    cube(front, (.022, .06, .26), (s * (HW + .004), -1.79, .925), AMBER)
part("Lights_Front", front)

rear = bmesh.new()
for s in (-1, 1):
    for z0, z1, m in ((1.00, 1.19, RED), (.89, 1.00, AMBER), (.815, .89, LENS)):
        cube(rear, (.15, .06, z1 - z0), (s * .765, 2.205, (z0 + z1) / 2), m)
part("Lights_Rear", rear)

# ------------------------------------------------------------------ roof rack
rack = bmesh.new()
for s in (-1, 1):
    cube(rack, (.07, 1.72, .035), (s * .60, .93, 1.722), TRIM)
    for y in (.50, 1.50):
        prism(rack, [(y - .08, 1.72), (y + .07, 1.72), (y + .035, 1.81), (y - .025, 1.81)],
              s * .575, s * .625, TRIM)
for y in (.505, 1.505):
    tube(rack, (-.64, y, 1.797), (.64, y, 1.797), .018, TRIM)
part("Roof_Rack", rack)

# ------------------------------------------------------------------ mirrors, wipers
for s, name in ((1, "Mirror_L"), (-1, "Mirror_R")):
    m = bmesh.new()
    prism(m, [(-.55, 1.255), (-.42, 1.255), (-.44, 1.33), (-.52, 1.33)],
          s * .80, s * .90, TRIM)
    made = cube(m, (.19, .10, .17), (s * .975, -.485, 1.355), TRIM)
    bmesh.ops.bevel(m, geom=list({e for f in made for e in f.edges}), offset=.022, segments=1,
                    affect="EDGES", profile=.5)
    for f in m.faces:             # bevel faces otherwise take the paint slot
        f.material_index = TRIM
    cube(m, (.15, .008, .13), (s * .975, -.432, 1.355), GLASS)
    mirror = part(name, m, (s * .84, -.485, 1.29))
    hang(mirror, doors["FL" if s > 0 else "FR"])      # swings with its front door

wip = bmesh.new()
for x in (.34, -.18):
    tube(wip, (x + .12, front_y(1.285) - .018, 1.285), (x - .06, front_y(1.35) - .020, 1.35), .009, TRIM, 4)
    tube(wip, (x - .24, front_y(1.335) - .022, 1.335), (x + .08, front_y(1.35) - .022, 1.35), .011, TRIM, 4)
part("Wipers", wip)

# ------------------------------------------------------------------ running gear
ch = bmesh.new()
for s in (-1, 1):
    cube(ch, (.09, 3.55, .11), (s * .42, .14, .47), TRIM)
    for cy in (AXLE_F, AXLE_R):
        tube(ch, (s * .50, cy + .02, AXLE_Z), (s * .50, cy + .02, .94), .055, METAL)   # coil / shock
for cy in (AXLE_F, AXLE_R):
    tube(ch, (-.68, cy, AXLE_Z), (.68, cy, AXLE_Z), .042, TRIM)
    tube(ch, (0, cy - .11, AXLE_Z), (0, cy + .11, AXLE_Z), .14, METAL, 8)
    tube(ch, (0, cy + (.11 if cy > 0 else -.11), AXLE_Z), (0, cy + (.145 if cy > 0 else -.145), AXLE_Z),
         .085, TRIM, 8)
cube(ch, (.60, .55, .14), (0, -.20, .46), TRIM)     # transfer case
cube(ch, (.72, .60, .17), (-.10, .62, .45), TRIM)   # tank
tube(ch, (0, -1.31, AXLE_Z + .02), (0, 1.31, AXLE_Z + .02), .035, METAL)
tube(ch, (-.28, .2, .43), (-.28, 2.27, .47), .038, METAL)
part("Chassis", ch)


# ------------------------------------------------------------------ wheels
def ring(x, r):
    # a flat, not a vertex, at the bottom
    return [(x, math.sin(a) * r, -math.cos(a) * r)
            for a in (2 * math.pi * (i + .5) / SIDES for i in range(SIDES))]


def wheel(name, s, cy):
    """s is +1 for the left side. Local profile runs from the inner to the outer face."""
    bm = bmesh.new()
    profile = [(-.095, .245), (-.135, .345), (-.108, WHEEL_R), (.108, WHEEL_R),
               (.135, .345), (.100, .245)]
    rings = [[bm.verts.new((s * x, y, z)) for x, y, z in ring(px, r)] for px, r in profile]
    for k in range(len(rings) - 1):
        for i in range(SIDES):
            j = (i + 1) % SIDES
            bm.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i])).material_index = TRIM
    # steel wheel: lip, dished face, hub
    lip, dish = ring(s * .100, .245), ring(s * .055, .20)
    lv, dv = rings[-1], [bm.verts.new(v) for v in dish]
    for i in range(SIDES):
        j = (i + 1) % SIDES
        bm.faces.new((lv[i], lv[j], dv[j], dv[i])).material_index = METAL
    bm.faces.new(dv).material_index = METAL
    bm.faces.new(rings[0]).material_index = TRIM
    tube(bm, (s * .04, 0, 0), (s * .105, 0, 0), .092, METAL, 8)
    tube(bm, (s * .09, 0, 0), (s * .14, 0, 0), .048, TRIM, 8)
    for i in range(6):
        a = 2 * math.pi * i / 6
        cube(bm, (.022, .032, .032), (s * .062, math.sin(a) * .148, math.cos(a) * .148), TRIM,
             Matrix.Rotation(-a, 3, "X"))
    # tread blocks: two staggered rows over each flat, shoulders alternating
    for i in range(SIDES * 2):
        a = 2 * math.pi * i / (SIDES * 2) + math.pi / (SIDES * 2)
        local = (a % (2 * math.pi / SIDES)) - math.pi / SIDES
        r = FLAT / math.cos(local) + .006
        rot = Matrix.Rotation(a, 3, "X")
        side = 1 if i % 2 else -1
        block = cube(bm, (.125, .082, .024), rot @ Vector((side * .058, 0, -r)), TRIM, rot)
        bmesh.ops.delete(bm, geom=[block[3]], context="FACES_ONLY")   # face against the tyre
    centre = Vector((s * TRACK, cy, AXLE_Z))
    bmesh.ops.translate(bm, verts=bm.verts, vec=centre)
    return part(name, bm, centre)


wheels = {}
for tag, s, cy in (("FL", 1, AXLE_F), ("FR", -1, AXLE_F), ("BL", 1, AXLE_R), ("BR", -1, AXLE_R)):
    wheels[tag] = wheel(f"Wheel_{tag}", s, cy)
    P.empty(f"WheelPoint_{tag}", (s * TRACK, cy, AXLE_Z), root)
P.empty("Driver_Point", (.40, .10, 1.52), root)

# ------------------------------------------------------------------ cabin
cab = bmesh.new()
cube(cab, (2 * HW - .11, 2.91, .038), (0, .735, .576), LINING)                 # floor
cube(cab, (2 * HW - .11, .03, .66), (0, -.735, .89), LINING)                   # firewall
for s in (-1, 1):
    cube(cab, (.20, .90, .35), (s * .695, 1.31, .77), LINING)                  # wheel tubs
    cube(cab, (.02, .965, .31), (s * (HW - .047), 1.70, 1.10), LINING)         # cargo liner
prism(cab, [(-.72, 1.0), (-.44, 1.0), (-.40, 1.15), (-.45, 1.212), (-.72, 1.236)], -HW + .056, HW - .056, LINING)
cube(cab, (.41, .09, .135), (.40, -.42, 1.20), TRIM)                           # instrument binnacle
cube(cab, (.24, .02, .12), (-.02, -.41, 1.08), METAL)                          # radio and heater
cube(cab, (.24, .80, .20), (0, .02, .69), TRIM)                                # centre console
tube(cab, (0, -.14, .78), (.02, -.10, .98), .016, METAL, 5)
cube(cab, (.05, .05, .05), (.02, -.10, 1.0), TRIM)                             # gear knob
tube(cab, (.40, -.43, 1.01), (.40, -.235, 1.08), .028, TRIM, 6)                # steering column
tube(cab, (0, -.36, 1.665), (0, -.34, 1.635), .006, TRIM, 4)
cube(cab, (.15, .02, .045), (0, -.338, 1.62), TRIM)                            # rear-view mirror
for x in (.40, -.40):                                                          # front seats
    cube(cab, (.46, .48, .14), (x, .17, .80), SEAT)
    cube(cab, (.36, .36, .14), (x, .18, .665), TRIM)
    prism(cab, [(.34, .84), (.47, .84), (.58, 1.40), (.47, 1.42)], x - .22, x + .22, SEAT)
    cube(cab, (.22, .09, .16), (x, .545, 1.50), SEAT)
cube(cab, (1.30, .46, .15), (0, 1.06, .79), SEAT)                              # rear bench
cube(cab, (1.22, .40, .13), (0, 1.07, .66), TRIM)
prism(cab, [(1.24, .83), (1.36, .83), (1.46, 1.36), (1.36, 1.38)], -.65, .65, SEAT)
for x in (-.42, .42):
    cube(cab, (.24, .08, .14), (x, 1.43, 1.44), SEAT)
cube(cab, (1.44, 2.12, .012), (0, .855, 1.686), LINING)                          # headliner
part("Interior", cab)

# gauges: (name, x, radius). +X is the driver's left.
GAUGES = (("Speed", .462, .056), ("Rpm", .338, .056), ("Fuel", .556, .033), ("Temp", .244, .033))
FACE_Y, GAUGE_Z = -.375, 1.208
dials = bmesh.new()
for _, x, r in GAUGES:
    tube(dials, (x, FACE_Y - .004, GAUGE_Z), (x, FACE_Y + .003, GAUGE_Z), r, TRIM, 14)
    for i in range(7):
        a = math.radians(-120 + i * 40)
        cube(dials, (.004, .003, r * .22), (x - math.sin(a) * r * .82, FACE_Y + .0055, GAUGE_Z + math.cos(a) * r * .82),
             PAINT, Matrix.Rotation(-a, 3, "Y"))
part("Dials", dials)
for name, x, r in GAUGES:
    bm = bmesh.new()
    cube(bm, (.005, .003, r * .86), (x, FACE_Y + .010, GAUGE_Z + r * .36), NEEDLE)
    cube(bm, (.012, .006, .012), (x, FACE_Y + .010, GAUGE_Z), METAL)
    part("Needle_" + name, bm, (x, FACE_Y + .010, GAUGE_Z))
for name, x in (("Engine", .455), ("Battery", .405), ("Fuel", .355)):
    bm = bmesh.new()
    cube(bm, (.028, .004, .012), (x, FACE_Y + .004, 1.145), WARN)
    part("Warn_" + name, bm, (x, FACE_Y + .004, 1.145))

# steering wheel, built already raked so the node needs no rotation of its own
wheel_c = Vector((.40, -.222, 1.085))
RAKE = math.radians(25)
up = Vector((0, -math.sin(RAKE), math.cos(RAKE)))
bm = bmesh.new()
rim = [wheel_c + Vector((math.cos(a) * .165, 0, 0)) + up * (math.sin(a) * .165)
       for a in (2 * math.pi * i / 16 for i in range(16))]
for i in range(16):
    tube(bm, rim[i], rim[(i + 1) % 16], .017, SEAT, 6)
for i in (0, 8, 12):
    tube(bm, wheel_c, rim[i], .011, METAL, 5)
tube(bm, wheel_c - Vector((0, .015, 0)), wheel_c + Vector((0, .02, 0)), .045, TRIM, 8)
part("Steering", bm, wheel_c)      # not "_Wheel": Godot reads that suffix as a physics wheel

# ------------------------------------------------------------------ under the hood
bay = bmesh.new()
cube(bay, (.50, .62, .38), (0, -1.22, .78), METAL)                             # block
cube(bay, (.30, .56, .08), (0, -1.22, 1.005), TRIM)                            # rocker cover
tube(bay, (-.06, -1.36, 1.03), (-.06, -1.36, 1.075), .09, TRIM, 8)             # air filter
cube(bay, (.86, .07, .42), (0, -1.74, .83), TRIM)                              # radiator
tube(bay, (.18, -1.72, .98), (.14, -1.50, .98), .03, TRIM, 6)
tube(bay, (.42, -1.72, .62), (.42, -.75, .62), .03, TRIM, 6)                   # tray rails
tube(bay, (-.42, -1.72, .62), (-.42, -.75, .62), .03, TRIM, 6)
part("Engine_Bay", bay)
bat = bmesh.new()
cube(bat, (.20, .30, .22), (.46, -1.40, .80), TRIM)
for y in (-1.49, -1.31):
    tube(bat, (.46, y, .90), (.46, y, .94), .018, METAL, 6)
part("Battery", bat)

# ------------------------------------------------------------------ output
renders = os.path.join(HERE, "renders")
os.makedirs(renders, exist_ok=True)
open(os.path.join(renders, ".gdignore"), "w").close()
problems = P.finish("suv", tris=(4000, 14000), out_dir=renders)
asset = os.path.join(HERE, "..", "..", "..", "assets", "vehicles", "suv")
os.makedirs(asset, exist_ok=True)
shutil.move(os.path.join(renders, "suv.glb"), os.path.join(asset, "suv.glb"))

# rear three-quarter, then everything that moves, opened
root.rotation_euler.z = math.pi
P.render("suv", renders, res=960, tag="_rear")
root.rotation_euler.z = 0
P.render("suv", renders, res=960, tag="_hi")
for tag, w in wheels.items():
    w.rotation_euler = (math.radians(25), 0, math.radians(30) if tag[0] == "F" else 0)
for tag, d in doors.items():
    d.rotation_euler.z = math.radians(-68 if tag[1] == "L" else 68)
bpy = __import__("bpy")
bpy.data.objects["Hood"].rotation_euler.x = math.radians(-55)
bpy.data.objects["Tailgate"].rotation_euler.x = math.radians(80)
bpy.data.objects["Fuel_Flap"].rotation_euler.z = math.radians(-100)
P.render("suv", renders, res=960, tag="_open")
print("DONE", len(problems), "problems")
