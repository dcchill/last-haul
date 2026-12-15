"""Bake the supplied Blender scene into the existing Last Haul animation groups."""
import json
import math
from pathlib import Path
import struct

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np

OUT = Path("assets/weapons/mcx")
TEMP = Path(".tmp/mcx")
TEMP.mkdir(parents=True, exist_ok=True)
# The game supplies the two removable accessories. Skip the hidden spare collection
# and replace the separate lettering meshes with legible inventory paint.
GROUPS = {
    "Housing": ["MCX", "MCX-select", "mcx-spear.001", "mcx-barrel.001", "MCX.001",
                "mcx-stock4.001", "mcx srock tube.001", "MCX.003", "Circle.002",
                "sig mcx spear assaulter.001"],
    "Magazine": ["55645 m16 mag 30rnd (magpul)"],
    "ChargingHandle": ["mcx spear charging handle", "mcx-bolt"],
    "FlashHider": ["Circle.001"],
    "Trigger": [],
}
PIVOTS = {"Magazine": (0, .08, -.035), "ChargingHandle": (0, -.07, .03),
          "Trigger": (0, -.005, -.055)}
SURFACES = {"sigtan2": 1, "sigtan1": 2, "metal": 3, "noskin3": 3, "buffer": 3,
            "grip": 4, "grip bump": 4, "blt": 5, "void": 6, "cherry bomb": 3}
graph = bpy.context.evaluated_depsgraph_get()
bpy.ops.object.select_all(action="DESELECT")
groups = {name: ([], [], []) for name in GROUPS}
for group, names in GROUPS.items():
    for name in names:
        source = bpy.data.objects[name].evaluated_get(graph)
        bm = bmesh.new()
        bm.from_mesh(source.data)
        bm.transform(source.matrix_world)
        # Retain the isolated animation island from the combined source mesh.
        island = set()
        if name == "MCX":
            queue = [min(bm.verts, key=lambda v: (v.co - Vector((0, 0, -.126))).length)]
            island.add(queue[0])
            for v in queue:
                for edge in v.link_edges:
                    w = edge.other_vert(v)
                    if w not in island:
                        island.add(w)
                        queue.append(w)
            assert len(island) == 20, "Unexpected MCX mesh revision"
        lookup = {}
        for face in bm.faces:
            label = "Trigger" if face.verts[0] in island else group
            points, faces, finishes = groups[label]
            indices = []
            for v in face.verts:
                if v not in lookup:
                    lookup[v] = len(points)
                    x, y, z = v.co
                    points.append(Vector((-y, x, z - .10535)) * .38)
                indices.append(lookup[v])
            faces.append(indices)
            mat = source.data.materials[face.material_index].name
            kind = SURFACES.get(mat, 0)
            if group == "Magazine" and mat == "base":
                kind = 4
            if name == "Circle.002" and mat == "sigtan1":
                kind = 7
            finishes.append(kind)
        bm.free()

objects = []
vertices, triangles = [], []
for label, (points, faces, finishes) in groups.items():
    mesh = bpy.data.meshes.new(label)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    mesh.attributes.new("substrate", "INT", "FACE").data.foreach_set("value", np.array(finishes, dtype=np.int32))
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.dissolve_degenerate(bm, edges=list(bm.edges), dist=.000002)
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bm.normal_update()
    for face in bm.faces:
        face.smooth = True
    for e in bm.edges:
        e.smooth = e.calc_face_angle(math.pi) < .68
    bm.to_mesh(mesh)
    bm.free()
    mesh.uv_layers.new(name="Field")
    obj = bpy.data.objects.new(label, mesh)
    bpy.context.scene.collection.objects.link(obj)
    objects.append(obj)
    obj.select_set(True)
    offset = len(vertices)
    vertices.extend(v.co.copy() for v in mesh.vertices)
    triangles.extend([offset+i for i in p.vertices] for p in mesh.polygons)

bpy.context.view_layer.objects.active = objects[0]
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=1.05, island_margin=.0017, margin_method="ADD",
                         rotate_method="AXIS_ALIGNED", scale_to_bounds=False)
bpy.ops.object.mode_set(mode="OBJECT")
tree = BVHTree.FromPolygons(vertices, triangles, all_triangles=True)
rays = []
for k in range(24):
    a = k * 2.399963
    r = math.sqrt((k+.5)/24)
    rays.append(Vector((r*math.cos(a), r*math.sin(a), math.sqrt(1-r*r))))


def exposure(pos, normal):
    rot = normal.to_track_quat("Z", "Y")
    occ = 0.
    for ray in rays:
        distance = tree.ray_cast(pos + normal*.00015, rot @ ray, .02)[3]
        if distance is not None:
            occ += 1 - distance/.02
    return 1 - .85*occ/len(rays)


records = []
for obj in objects:
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.normal_update()
    uv = bm.loops.layers.uv.active
    kind = bm.faces.layers.int["substrate"]
    cache = {}
    for face in bm.faces:
        center = face.calc_center_median()
        for loop in face.loops:
            v = loop.vert
            key = v.index, tuple(round(c, 1) for c in face.normal)
            if key not in cache:
                cache[key] = exposure(v.co.lerp(center, .055), face.normal)
            # Opposite edge of this barycentric vertex, excluding flat diagonals.
            angle = loop.link_loop_next.edge.calc_face_angle_signed(0.)
            records.append([*loop[uv].uv, *v.co, cache[key], angle, face[kind], face.normal.x])
    bm.free()
    obj.location = Vector(PIVOTS.get(obj.name, (0, 0, 0)))
    for v in mesh.vertices:
        v.co -= obj.location
    mesh.update()
np.save(TEMP/"corners.npy", np.asarray(records, dtype=np.float32).reshape(-1, 3, 9))
dest = OUT/"receiver.glb"
bpy.ops.export_scene.gltf(filepath=str(dest.resolve()), use_selection=True, export_materials="NONE",
                          export_tangents=True, export_animations=False, export_attributes=False)
# Single external atlas with explicit linear occlusion and OpenGL normals.
raw = dest.read_bytes()
end = 20 + struct.unpack_from("<I", raw, 12)[0]
doc = json.loads(raw[20:end])
assert {n["name"] for n in doc["nodes"]} == set(GROUPS)
doc["images"] = [{"uri": f"dispatch_{key}.png"} for key in ("albedo", "normal", "orm")]
doc["textures"] = [{"source": i} for i in range(3)]
doc["materials"] = [{
    "name": "Dispatch",
    "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicRoughnessTexture": {"index": 2}},
    "normalTexture": {"index": 1, "scale": .72}, "occlusionTexture": {"index": 2}
}]
for mesh in doc["meshes"]:
    for prim in mesh["primitives"]:
        prim["material"] = 0
        assert "TANGENT" in prim["attributes"]
header = json.dumps(doc, separators=(",", ":")).encode()
header += b" " * (-len(header) % 4)
dest.write_bytes(raw[:8] + struct.pack("<II", 20 + len(header) + len(raw) - end, len(header)) + b"JSON" + header + raw[end:])
