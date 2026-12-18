"""blender -b --factory-startup -P tools/peds/fracture.py [-- module.glb new.glb]
Local Z is the outward normal in the reusable fragments. Origin is the contact plane.
"""
import json
import math
from pathlib import Path
import random
import sys
import bpy
import bmesh

ROOT = Path(__file__).resolve().parents[2]
rng = random.Random(716)
bpy.ops.wm.read_factory_settings(use_empty=True)


def mesh_data(obj):
    mesh = obj.data
    mesh.calc_loop_triangles()
    return {"positions": [list(v.co) for v in mesh.vertices],
            "triangles": [list(reversed(t.vertices[:])) for t in mesh.loop_triangles]}


def dress(obj, bands, bevel):
    bm = bmesh.new()
    rings = [[bm.verts.new(p) for p in band] for band in bands]
    bm.faces.new(rings[0][::-1])
    for a, b in zip(rings, rings[1:]):
        for i in range(len(a)):
            bm.faces.new([a[i-1], a[i], b[i], b[i-1]])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, clamp_overlap=True)
    bm.to_mesh(obj.data)
    bm.free()
    return mesh_data(obj)


def fragment(name, width, depth, height, count, bevel):
    obj = bpy.data.objects.new(name, bpy.data.meshes.new(name))
    bpy.context.scene.collection.objects.link(obj)
    contour = []
    for i in range(count):
        a = math.tau*i/count
        r = rng.uniform(.65, 1)
        contour.append((math.cos(a)*r*width, math.sin(a)*r*depth))
    bands = [[(x, y, 0) for x,y in contour],
             [(x*rng.uniform(.72,1), y*.93, height*rng.uniform(.45,.79)) for x,y in contour],
             [(x*.59+width*.12, y*.68, height*rng.uniform(.82,1)) for x,y in contour]]
    return dress(obj,bands,bevel)


def chipped_corner(index):
    """1 m reference block. Bisect three irregular facets at its positive corner."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for i in range(3):
        axis = [rng.uniform(.46,1.06) for _ in range(3)]
        axis[i] = 1.34
        offset = .5 - (.009+.003*index)*rng.uniform(.7,1.2)
        cut = bmesh.ops.bisect_plane(bm, geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
            plane_co=(offset,)*3, plane_no=axis, clear_outer=True, dist=.00001)
        loop = [e for e in cut["geom_cut"] if isinstance(e,bmesh.types.BMEdge) and e.is_boundary]
        if loop:
            bmesh.ops.holes_fill(bm,edges=loop,sides=0)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if any(not e.is_manifold for e in bm.edges):
        raise ValueError("Open chipped corner")
    mesh = bpy.data.meshes.new("broken_return")
    bm.to_mesh(mesh)
    bm.free()
    data = mesh_data(bpy.data.objects.new("return",mesh))
    return data


def chip_module(source, target):
    # Only the duplicate is exported. Cut into a real outside corner and bevel the fracture.
    if target.exists() or target.with_suffix(".edges.json").exists() or target.suffix.lower() != ".glb":
        raise ValueError("Provide a new GLB path")
    bpy.ops.import_scene.gltf(filepath=str(source))
    src = max((o for o in bpy.context.selected_objects if o.type == 'MESH'),
              key=lambda o: o.dimensions.length)
    obj = src.copy()
    obj.data = src.data.copy()
    bpy.context.scene.collection.objects.link(obj)
    # glTF splits the same control point at UV and normal seams. Weld only
    # the working copy so manifold edges and signed angles survive import.
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=.00001)
    bm.normal_update()
    angles = [e.calc_face_angle_signed() for e in bm.edges if e.is_manifold]
    bm.to_mesh(obj.data)
    bm.free()
    corner = max(obj.data.vertices, key=lambda v: sum(v.co))
    at = obj.matrix_world @ corner.co
    size = min(.086, min(obj.dimensions)*.34)
    if size < .004:
        raise ValueError("Expected a solid architectural module")
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=size, location=at)
    cutter = bpy.context.object
    for v in cutter.data.vertices:
        v.co *= rng.uniform(.78,1.18)
    mod = obj.modifiers.new("Spall", "BOOLEAN")
    mod.operation = 'DIFFERENCE'
    mod.object = cutter
    mod = obj.modifiers.new("Fracture edges", "BEVEL")
    mod.width = .0018
    mod.segments = 2
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=str(target), use_selection=True, export_apply=True)
    target.with_suffix(".edges.json").write_text(json.dumps({
        "convex": sum(a>.45 for a in angles), "concave": sum(a<-.45 for a in angles),
        "corner": list(at), "radius": size}))


if "--" in sys.argv:
    chip_module(*[Path(p).resolve() for p in sys.argv[sys.argv.index("--")+1:]])
else:
    library = {}
    for key, args in {
        "rubble": (.048,.035,.026,8,.0014),
        "plaster": (.044,.024,.006,6,.00045),
        "glass": (.036,.019,.003,4,.00022),
        "spall": (.063,.078,.014,10,.0008),
        "splinter": (.006,.092,.005,5,.0004),
    }.items():
        library[key] = [fragment(key,*args) for _ in range(3)]
    out = ROOT/"addons/peds/library/fragments.json"
    out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(json.dumps(library,separators=(',',':')))
    corners = [chipped_corner(i) for i in range(4)]
    out.with_name("corners.json").write_text(json.dumps(corners,separators=(',',':')))
