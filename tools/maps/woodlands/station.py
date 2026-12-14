"""Blender 4.5, factory startup. Coordinates below use Godot axes in metres."""
from pathlib import Path
from math import pi, cos, sin
from functools import lru_cache
from collections import defaultdict
import bpy
import bmesh
from mathutils import Vector, Matrix

out = Path(__file__).resolve().parents[3] / "assets/terrain/cove"
bpy.ops.wm.read_factory_settings(use_empty=True)
parts = defaultdict(list)
group = "workstation"
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


@lru_cache(None)
def shape(size, bevel, sides, taper):
    bm = bmesh.new()
    if sides:
        bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=size[0],
                              radius2=size[0]*taper, depth=size[2])
    else:
        bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=size, verts=list(bm.verts))
    if bevel:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(size)*.44),
                        segments=3 if bevel > .015 else 2, profile=.5, affect="EDGES")
    bm.normal_update()
    bm.verts.index_update()
    verts = [v.co.copy() for v in bm.verts]
    faces = [([v.index for v in f.verts], f.normal.copy()) for f in bm.faces]
    bm.free()
    return verts, faces


def piece(mat, pos, size, bevel, rot, sides=0, taper=1):
    verts, faces = shape(size, bevel, sides, taper)
    pts = [Vector(pos)+rot@v for v in verts]
    polys = []
    for face, n in faces:
        axis = max(range(3), key=lambda i: abs(n[i]))
        a, b = [(2, 1), (2, 0), (0, 1)][axis]
        # Keep the grain aligned with the long edge of the work surface.
        uv = [(verts[i][a]+pos[a], verts[i][b]+pos[b]) for i in face]
        polys.append((face, uv))
    parts[group].append((mat, pts, polys))


def box(mat, pos, size, bevel=.002, yaw=0, tilt=0):
    piece(mat, pos, size, bevel, Matrix.Rotation(yaw, 3, Y)@Matrix.Rotation(tilt, 3, Z))


def rod(mat, a, b, radius, taper=1, sides=16):
    a, b = Vector(a), Vector(b)
    piece(mat, (a+b)/2, (radius, radius, (b-a).length), 0,
          Z.rotation_difference(b-a).to_matrix(), sides, taper)


def cable(mat, points, radius=.004):
    for a, b in zip(points, points[1:]):
        rod(mat, a, b, radius, sides=8)


def print_face(index, pos, width, height, normal=-X, angle=0):
    up = -Z if normal == Y else Y
    rot = Matrix.Rotation(angle, 3, normal)
    u, v = rot@up.cross(normal)*width/2, rot@up*height/2
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    pts = [Vector(pos)+u*x+v*y for x, y in corners]
    uv = [((index%4+.5+x*.493)/4, 1-(index//4+.5-y*.493)/4) for x, y in corners]
    parts[group].append(("stain" if 12 <= index <= 14 else "print", pts, [([0, 1, 2, 3], uv)]))


# Laminated worktop with worn bullnose, inset modesty panel and two file pedestals.
box("walnut", (1.8, .822, 0), (.98, .066, 2.97), .014)
box("edge", (1.309, .823, 0), (.009, .033, 2.94))
box("enamel", (2.16, .51, 0), (.045, .47, 2.38))
box("steel", (1.57, .76, 0), (.07, .058, 2.9))
for z in (-1.23, 1.23):
    box("black", (1.84, .05, z), (.68, .1, .446))
    box("enamel", (1.832, .433, z), (.716, .712, .49), .012)
    for y, h in ((.259, .33), (.52, .174), (.697, .164)):
        box("sage", (1.45, y, z), (.053, h, .47), .007)
        box("black", (1.421, y+.02, z), (.009, .042, .171))
        box("alloy", (1.398, y+.032, z), (.036, .017, .19), .004)
        for dz in (-.085, .085):
            box("alloy", (1.415, y+.021, z+dz), (.035, .035, .015))
        box("steel", (1.421, y-.04, z), (.008, .034, .097))
        box("paper", (1.415, y-.04, z), (.003, .023, .08))
    rod("alloy", (1.424, .726, z+.16), (1.411, .726, z+.16), .017)
    box("black", (1.41, .726, z+.16), (.004, .018, .004))

# Powder-coated radio, protective rails, backlit scale, handset and coiled lead.
box("black", (1.807, 1.052, -1.01), (.376, .33, .564), .018)
for z in (-1.25, -.77):
    box("rubber", (1.796, .87, z), (.318, .03, .073))
    cable("steel", [(1.64, .923, z), (1.53, .923, z), (1.53, 1.18, z), (1.64, 1.18, z)], .011)
box("steel", (1.62, 1.05, -1.01), (.03, .307, .536), .008)
print_face(5, (1.602, 1.05, -1.088), .293, .293)
for j in range(15):
    box("black", (1.599, .94+.016*j, -.847), (.014, .011, .118))
for j in range(4):
    z = -1.196+.071*j
    rod("black", (1.605, .972, z), (1.566, .972, z), .024)
    rod("alloy", (1.566, .972, z), (1.56, .972, z), .019)
    box("black", (1.558, .983, z), (.004, .014, .004))
for j in range(3):
    rod("led", (1.605, .917, -1.14+.023*j), (1.596, .917, -1.14+.023*j), .006)
for j in range(9):
    box("rubber", (1.74+j*.021, 1.218, -1.02), (.011, .003, .27), 0)
rod("steel", (1.925, 1.21, -1.25), (1.96, 1.89, -1.33), .008, .42)
box("rubber", (1.477, .884, -.944), (.09, .058, .17), .026, .24)
for i in range(4):
    box("steel", (1.463+.009*i, .914, -.909), (.004, .003, .048), .001, .24)
cable("black", [(1.48, .883, -1.01)]+[(1.46+.012*cos(i*.94), .875+.012*sin(i*.94), -1.04-i*.003) for i in range(54)]+[(1.59, .925, -1.21)])

# Spring-arm task lamp with vented bell and a weighted foot.
rod("enamel", (2, .855, .35), (2, .89, .35), .139, .84, 32)
joints = [(2, .893, .35), (2.095, 1.41, .35), (1.639, 1.64, .35)]
for off in (-.016, .016):
    cable("enamel", [(x+off, y+off, z) for x, y, z in joints], .01)
for x, y, z in joints:
    rod("steel", (x, y, z-.035), (x, y, z+.035), .032)
    rod("alloy", (x, y, z-.037), (x, y, z+.037), .015)
rod("enamel", joints[-1], (1.6, 1.53, .35), .043, 1.3)
rod("sage", (1.6, 1.53, .35), (1.6, 1.4, .35), .061, 2.37, 36)
rod("enamel", (1.6, 1.402, .35), (1.6, 1.388, .35), .148, 1, 36)
rod("led", (1.6, 1.388, .35), (1.6, 1.385, .35), .137, 1, 36)
cable("black", [(1.62, 1.6, .36), (1.93, 1.36, .36), (2.09, 1.39, .36), (2.055, .9, .36), (2.22, .866, .34), (2.3, .998, .1)])

# Pinned survey board and shift records.
box("cork", (2.302, 1.76, 0), (.04, 1.09, 2.41))
for y in (1.215, 2.305):
    box("edge", (2.28, y, 0), (.054, .046, 2.46))
for z in (-1.2, 1.2):
    box("edge", (2.28, 1.76, z), (.054, 1.09, .046))
for i, z, y, w, h, angle in [(4,-.46,1.81,1.01,.766,.018),(0,-.97,1.57,.258,.356,.07),
                              (2,.236,2.031,.248,.332,-.06),(3,.638,1.89,.296,.415,.08),
                              (1,.97,1.818,.253,.38,-.035),(15,.88,1.52,.16,.15,-.1),
                              (1,.18,1.57,.26,.34,.09),(10,.9,2.195,.477,.089,0)]:
    print_face(i, (2.273 if i else 2.268, y, z), w, h, -X, angle)
    for dz in ((-.45, .45) if i == 4 else (0,)):
        rod("red", (2.28, y+h*.432, z+dz*w), (2.251, y+h*.432, z+dz*w), .009)
box("edge", (1.61, .862, -.17), (.372, .013, .261), .004)
print_face(0, (1.61, .871, -.17), .229, .322, Y, -pi/2)
box("alloy", (1.768, .881, -.17), (.033, .02, .114))
for i, z in enumerate((-.55, .16, .61)):
    print_face(i+1, (1.648+i*.022, .858+i*.002, z), .215, .286, Y, -1.31-i*.21)
for z in (-.376, .025):
    rod("red" if z > 0 else "black", (1.47, .863, z), (1.62, .863, z+.03), .006)
    rod("alloy", (1.62, .863, z+.03), (1.64, .863, z+.034), .006, .1)
# Open folder, outgoing paperwork and a battered pencil cup.
box("edge", (1.98, .863, -.483), (.32, .015, .239), .004, -.09)
box("paper", (1.98, .883, -.483), (.299, .026, .213), .002, -.09)
print_face(1, (1.981, .899, -.486), .211, .295, Y, -1.66)
rod("enamel", (2.04, .855, -.19), (2.04, .969, -.19), .042)
rod("black", (2.04, .969, -.19), (2.04, .971, -.19), .036)
for j in range(6):
    rod(["red","edge","paper"][j%3], (2.04, .914, -.19),
        (2.04+.045*cos(j), 1.024+.026*sin(j), -.19+.05*sin(j)), .005)
print_face(12, (1.566, .858, .823), .108, .108, Y)
rod("steel", (2.05, .855, .72), (2.05, 1.131, .72), .05)
for y in (.867, 1.098, 1.143):
    rod("black", (2.05, y, .72), (2.05, y+.026, .72), .052)
for i in range(2):
    z = .388+i*.031
    box("alloy", (1.494, .861, z), (.076, .006, .012))
    box("black", (1.533, .862, z), (.027, .01, .023))
    box("alloy", (1.467, .86, z+.008), (.016, .007, .01))


# A dropped stack caught beneath the open service window.
for i, (x, z, a) in enumerate([(.31,-1.61,.82),(.48,-1.52,.31),(.63,-1.56,-.35),
                                (.74,-1.38,-.06),(.49,-1.39,1.37)]):
    print_face(i%4, (x, .0025*(i+1), z), .222, .294, Y, a)

# Chair tucked partway under the counter, away from the entry.
group = "chair"
cx = 1.076
rod("black", (cx, .083, 0), (cx, .313, 0), .059)
rod("alloy", (cx, .31, 0), (cx, .41, 0), .031)
for i in range(5):
    a = 2*pi*i/5
    x, z = cx+.295*cos(a), .295*sin(a)
    rod("black", (cx, .138, 0), (x, .081, z), .035, .57)
    rod("steel", (x, .078, z), (x, .035, z), .012)
    rod("rubber", (x, .035, z-.023), (x, .035, z+.023), .035)
box("black", (cx, .411, 0), (.44, .057, .44), .025)
box("cloth", (cx, .471, 0), (.49, .092, .492), .044)
box("black", (.799, .762, 0), (.061, .437, .46), .026, 0, .12)
box("cloth", (.845, .762, 0), (.073, .426, .448), .031, 0, .12)
box("steel", (.783, .531, 0), (.045, .246, .089), .01, 0, .12)
box("black", (.893, .404, 0), (.248, .049, .089), .01)
for z in (-.24, .24):
    box("steel", (1.02, .549, z), (.051, .258, .023), .008)
    box("black", (1.047, .688, z), (.319, .044, .059), .014)
    for y in (.632, .89):
        rod("steel", (.74-.12*(y-.76), y, z*.68), (.779-.12*(y-.76), y, z*.68), .009)

group = "lockers"
for i, x in enumerate((-.25, .35, .95)):
    box("enamel", (x, 1.027, 1.617), (.59, 1.944, .498), .009)
    box("black", (x, .04, 1.62), (.535, .08, .443))
    box("black", (x, 1.033, 1.365), (.553, 1.867, .02))
    box("sage", (x, 1.034, 1.348), (.538, 1.848, .031), .007)
    for y in (.216, 1.642):
        for j in range(5):
            h = y+j*.044
            box("black", (x, h, 1.329), (.31, .017, .008))
            box("sage", (x, h+.009, 1.318), (.328, .021, .032), .008)
    for y in (.26, .99, 1.79):
        rod("steel", (x+.258, y, 1.33), (x+.258, y+.1, 1.33), .013)
    box("steel", (x-.171, 1, 1.328), (.079, .24, .019))
    cable("alloy", [(x-.17, y, z) for y, z in [(1.065, 1.33), (1.065, 1.268), (.956, 1.268), (.956, 1.33)]], .011)
    rod("black", (x-.17, .91, 1.32), (x-.17, .91, 1.302), .018)
    # Exposed steel at the lock and lower folded edge.
    for j in range(7):
        box("alloy", (x-.187+.009*j, .868+.004*sin(j*i+j), 1.329), (.008, .004, .007), 0)
        box("steel", (x+.103+.019*j, .121+.003*sin(j+i), 1.329), (.015, .005, .008), 0)
    print_face(6+i, (x, 1.472, 1.328), .15, .109, -Z)
    print_face(13, (x, 1.538, 1.33), .355, .186, -Z)

# Wall mounted fuse cabinet with a service card, conduit and spare key rail.
box("enamel", (-1.705, 1.593, 1.846), (.566, .717, .155), .014)
box("black", (-1.705, 1.593, 1.767), (.521, .672, .013))
box("trim", (-1.705, 1.593, 1.751), (.511, .661, .023), .006)
print_face(11, (-1.705, 1.755, 1.734), .363, .099, -Z)
print_face(2, (-1.741, 1.483, 1.733), .169, .211, -Z, .04)
box("steel", (-1.514, 1.541, 1.731), (.042, .137, .031))
for x in (-1.89, -1.826, -1.762):
    rod("steel", (x, 1.949, 1.857), (x, 2.711, 1.857), .018)
    for y in (2.053, 2.571):
        box("trim", (x, y, 1.855), (.066, .037, .061))
print_face(13, (-1.705, 1.073, 1.919), .557, .378, -Z)
box("edge", (-.984, 1.735, 1.896), (.639, .136, .053))
for x in (-1.21, -1.06, -.91, -.76):
    cable("alloy", [(x, 1.704, 1.873), (x, 1.692, 1.795), (x, 1.733, 1.775)], .009)
# Loop of spare cable.
for j in range(3):
    cable("rubber", [(-1.06+(.158+j*.01)*cos(i*pi/18), 1.412+.285*sin(i*pi/18),
                      1.822+j*.012) for i in range(37)], .008)
box("red", (-1.06, 1.134, 1.833), (.054, .034, .063))
group = "shell"
# Ceiling joints, skirting, cable runs, steel corner beads.
for x in (-1.58, -.79, 0, .79, 1.58):
    box("trim", (x, 2.711, 0), (.032, .018, 3.86))
for z in (-1.899, 1.899):
    box("trim", (0, 2.659, z), (4.63, .122, .048))
    for x in (-2.284, 2.284):
        box("trim", (x, 1.345, z), (.061, 2.69, .06))
for x in (-2.293, 2.293):
    for y in (.065, 2.663):
        box("trim", (x, y, 0), (.06, .124, 3.87))
box("trim", (0, .061, 1.904), (4.6, .122, .036))
for z in (-1.643, 1.63):
    rod("alloy", (2.292, .12, z), (2.292, 2.68, z), .015)
    box("steel", (2.29, 1.026, z), (.069, .16, .104))
    for y in (.99, 1.06):
        rod("paper", (2.257, y, z), (2.245, y, z), .027)
box("trim", (2.298, 1.026, .1), (.047, .124, .227))
box("black", (2.257, 1.026, .1), (.051, .059, .054))
cable("black", [(1.985, 1.09, -1), (2.19, .875, -1.165), (2.227, .876, -1.596), (2.241, .995, -1.64)])
# Moisture beneath the sills, around roof joints and at the cable entry.
for z, w, h in [(-1.237,.481,.287), (-.336,.308,.474), (.85,.779,.368)]:
    print_face(13, (2.32, 2.594-h/2, z), w, h, -X)
for x, w, h in [(-1.918,.751,.575), (-.99,.493,.21), (.671,.825,.421), (1.921,.746,.573)]:
    print_face(13, (x, 2.598-h/2, 1.917), w, h, -Z)
for x in (-2.054, -.132, 1.522):
    print_face(13, (x, 2.508, -2.081), .535, .394, -Z)
for z in (-1.66, -.86, -.06, .74, 1.54):
    box("trim", (-2.315, .527, z), (.022, .964, .029))
    print_face(13, (-2.299, .762, z), .329, .473, X)
for i in range(4):
    print_face(14, (-1.52+.25*(i%2), .003, -1.66+.443*i), .123, .302, Y, -.24+.28*(i%2))

# North doorway, latch, switch and threshold.
for x in (-2.071, -.79):
    box("trim", (x, 1.138, -2), (.058, 2.276, .229))
box("trim", (-1.432, 2.28, -2), (1.35, .074, .232))
box("alloy", (-1.432, .005, -2), (1.25, .019, .223))
for y in (.23, 1.15, 1.963):
    rod("alloy", (-.795, y, -1.94), (-.795, y+.16, -1.94), .022)
    box("steel", (-.79, y+.08, -1.862), (.013, .141, .156))
for x in (-.793, -.687):
    box("steel", (x, .979, -1.034), (.021, .248, .11))
    box("alloy", (x+(.082 if x > -.74 else -.082), 1, -1.118), (.032, .03, .187), .009)
box("trim", (-2.214, 1.329, -1.895), (.086, .141, .061))
box("paper", (-2.214, 1.329, -1.859), (.044, .07, .018))
rod("steel", (-2.214, 1.398, -1.903), (-2.214, 2.61, -1.903), .01)
for x in (-.71, .32, 1.35, 2.32):
    for z in (-2.096, -1.904):
        box("trim", (x, 1.66, z), (.045, 1.194, .023))
for z in (-1.42, -.48, .48, 1.42):
    for x in (-2.496, -2.304):
        box("trim", (x, 1.66, z), (.023, 1.194, .045))
box("edge", (.819, 1.067, -2.013), (3.136, .056, .484), .009)
box("trim", (-2.4, 1.085, 0), (.33, .035, 3.07))
for x in (-.45, .82, 2.08):
    box("steel", (x, .887, -2.163), (.045, .275, .047))
    rod("steel", (x, .77, -2.165), (x, 1.044, -2.231), .015)
    print_face(13, (x, .8, -2.116), .615, .421, -Z)
box("enamel", (-1.43, 2.501, -2.105), (1.117, .258, .064))
print_face(9, (-1.43, 2.501, -2.142), 1.06, .211, -Z)
print_face(10, (.814, .617, -2.125), 1.447, .286, -Z)
for i in range(8):
    x = -2.09+i*.594
    box("trim", (x, 1.38, 2.086), (.04, 2.72, .027))
    box("trim", (x, 2.504, -2.09), (.04, .389, .027))
    for y in (.169, 1.41, 2.555):
        rod("alloy", (x, y, 2.095), (x, y, 2.11), .013, sides=6)
for i in range(7):
    z = -1.797+.6*i
    box("trim", (2.488, 1.38, z), (.032, 2.72, .04))
    for y in (.169, 1.41, 2.555):
        rod("alloy", (2.498, y, z), (2.52, y, z), .013, sides=6)
for x in (-2.909, 2.909):
    box("trim", (x, 3.029, -.22), (.049, .139, 5.244))
    for z in (-1.93, 1.949):
        rod("steel", (x*.851, 2.48, z), (x*.969, 2.867, z), .039)
rod("trim", (-2.922, 2.9, 2.421), (2.922, 2.9, 2.421), .083)
cable("trim", [(2.198, 2.91, 2.419), (2.198, 2.68, 2.419), (2.198, 2.411, 2.171),
               (2.198, -.143, 2.171), (2.198, -.228, 2.344)], .059)
for y in (.311, 1.372, 2.254):
    rod("steel", (2.198, y, 2.171), (2.198, y+.043, 2.171), .069)
print_face(11, (-2.781, 1.493, 1.66), .302, .124, -X)

# Keep just the substantial forms for shadows. Merge all finishes in one draw.
parts["shade"] = []
for name in ("chair", "lockers", "workstation", "shell"):
    for mat, pts, polys in parts[name]:
        if mat in ("print", "stain", "led"):
            continue
        dims = sorted(max(c)-min(c) for c in zip(*pts))
        if dims[2] >= .12 and dims[1] >= .045 and dims[0] >= .016:
            parts["shade"].append(("black", pts, polys))

# One mesh per spatial group, with one surface per finish. Godot supplies the PBR maps.
materials = {}
for name, pieces in parts.items():
    vertices, faces, coords, slots = [], [], [], []
    for mat, points, polys in pieces:
        for indices, uv in polys:
            faces.append([len(vertices)+i for i in indices])
            coords.extend(uv)
            slots.append(mat)
        vertices.extend((p.x, -p.z, p.y) for p in points)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    names = list(dict.fromkeys(slots))
    for key in names:
        if key not in materials:
            materials[key] = bpy.data.materials.new(key)
        mesh.materials.append(materials[key])
    layer = mesh.uv_layers.new()
    for poly, key in zip(mesh.polygons, slots):
        poly.material_index = names.index(key)
    for loop, uv in zip(layer.data, coords):
        loop.uv = uv
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
bpy.ops.export_scene.gltf(filepath=str(out/"station.glb"), export_format="GLB",
                          export_tangents=True, export_cameras=False, export_lights=False)

