"""Blender background script. Pass -- path/to/Archive/m4.obj from project root."""
from copy import deepcopy
import json
from pathlib import Path
import struct
import sys
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
src = Path(sys.argv[-1])
dest = Path("assets/weapons/ar15/checkpoint.glb").resolve()
vertices, coords, faces = [], [], []
neighbors = []
for line in src.read_text().splitlines():
    fields = line.split()
    if not fields:
        continue
    kind, *values = fields
    if kind == "v":
        vertices.append(tuple(map(float, values)))
        neighbors.append(set())
    elif kind == "vt":
        coords.append(tuple(map(float, values[:2])))
    elif kind == "f":
        face = [tuple(int(i)-1 for i in token.split("/")[:2]) for token in values]
        faces.append(face)
        for i, _ in face:
            neighbors[i].add(face[0][0])
            neighbors[face[0][0]].add(i)

# Stable island indices in the supplied OBJ. Omit the detached display
# duplicate and baked-in optic. Those appearances belong to separate items.
islands = {}
count = 0
for start in range(len(vertices)):
    if start in islands:
        continue
    todo = [start]
    while todo:
        i = todo.pop()
        if i not in islands:
            islands[i] = count
            todo.extend(neighbors[i])
    count += 1
assert count == 42 and len(faces) > 6000
groups = {
    "UpperReceiver": [12, 13, 23, 34], "LowerReceiver": [22],
    "ControlsLeft": [14, 15, 16, 17, 19, 21, 24, 25, 26, 27],
    "SelectorLever": [20], "TriggerGuard": [30, 31, 32],
    "PistolGrip": [9], "Trigger": [29], "Magazine": [10],
    "ChargingHandle": [6, 18], "Handguard": [28],
    "BufferTube": [4], "Stock": [8], "StockLever": [1, 2], "SlingLoopRear": [3]
}
pivots = {"ChargingHandle": (0, -.01, .119), "Trigger": (0, .056, .05), "Magazine": (0, .149, .02)}


# Fit the vertically stretched OBJ to the game rig. Work around the shared
# top seam on the body and the centre line on the two detachable groups.
def profile(name):
    if name == "Handguard":
        return .74, 0.
    if name in {"BufferTube", "Stock", "StockLever", "SlingLoopRear"}:
        return .82, 0.
    return .80, .0075


def local_point(index, name):
    x, y, z = vertices[index]
    # Fit to the existing modular art envelope, retaining the animation origins.
    if z < -.133:
        depth = -.214 + (z + .133) * .095
    elif z > 1.904:
        depth = .023 + (z - 1.904) * .081
    else:
        depth = -.214 + (z + .133) * .11635
    scale, offset = profile(name)
    return Vector((x * .098, -depth, .092 + offset + (y - .27) * .133 * scale))


for name, ids in groups.items():
    selected = [f for f in faces if islands[f[0][0]] in ids]
    indices = dict.fromkeys(i for f in selected for i, _ in f)
    remap = {v: j for j, v in enumerate(indices)}
    pivot = Vector(pivots.get(name, (0, 0, 0)))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([local_point(i, name) - pivot for i in indices], [], [[remap[i] for i, _ in f] for f in selected])
    mesh.update()
    uv = mesh.uv_layers.new()
    for loop, coord in zip(uv.data, (coords[j] for f in selected for _, j in f)):
        loop.uv = coord
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = pivot
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=.68)
    # Spend the extra edge loops on broad surfaces visible to the player.
    if name in {"UpperReceiver", "LowerReceiver", "ChargingHandle", "Handguard", "Stock", "Magazine"}:
        bevel = obj.modifiers.new("Edge glints", "BEVEL")
        bevel.width = .00038
        bevel.segments = 1
        bevel.angle_limit = .68
        bevel.harden_normals = True
    obj.modifiers.new("Tangent triangles", "TRIANGULATE")
    obj.select_set(False)

bpy.ops.export_scene.gltf(filepath=str(dest), export_apply=True, export_tangents=True)
# Reference a single external atlas, including glTF occlusion in the packed red channel.
raw = bytearray(dest.read_bytes())
end = 20 + struct.unpack_from("<I", raw, 12)[0]
doc = json.loads(raw[20:end])
doc["images"] = [{"uri": f"checkpoint_{k}.png"} for k in ("albedo", "normal", "orm")]
doc["textures"] = [{"source": i} for i in range(3)]
doc["materials"] = [{
    "name": "AttachmentCheckpointAnodized",
    "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicRoughnessTexture": {"index": 2}},
    "normalTexture": {"index": 1, "scale": .65}, "occlusionTexture": {"index": 2}
}]
# Retain the atlas and polished edges, separating the warmer matte panels
# from the graphite body and the dark, slightly glossier trim.
for label, color, metal, rough in [
    ("AttachmentCheckpointPolymer", [.88, .84, .73, 1.], .06, 1.),
    ("Checkpoint trim", [.64, .68, .72, 1.], 1., .82),
]:
    mat = deepcopy(doc["materials"][0])
    mat["name"] = label
    mat["pbrMetallicRoughness"].update(baseColorFactor=color, metallicFactor=metal, roughnessFactor=rough)
    doc["materials"].append(mat)
def attribute(index, width):
    accessor = doc["accessors"][index]
    view = doc["bufferViews"][accessor["bufferView"]]
    assert accessor["componentType"] == 5126 and "byteStride" not in view
    start = end + 8 + view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    return memoryview(raw)[start:start + accessor["count"] * width * 4].cast("f")


for mesh in doc["meshes"]:
    name = mesh["name"]
    polymer = name in {"Stock", "Handguard", "PistolGrip", "Magazine"}
    trim = name in {"StockLever", "SlingLoopRear", "ControlsLeft", "SelectorLever", "Trigger", "BufferTube"}
    for prim in mesh["primitives"]:
        prim["material"] = 1 if polymer else 2 if trim else 0
        # Blender can export a zero tangent on a subpixel bevel with
        # collinear UVs. Supply a valid basis before Godot compresses it.
        attrs = prim["attributes"]
        normals = attribute(attrs["NORMAL"], 3)
        tangents = attribute(attrs["TANGENT"], 4)
        for i in range(0, len(tangents), 4):
            if not any(tangents[i:i+3]):
                j = i // 4 * 3
                axis = Vector(normals[j:j+3]).orthogonal().normalized()
                tangents[i], tangents[i+1], tangents[i+2] = axis
header = json.dumps(doc, separators=(",", ":")).encode()
header += b" " * (-len(header) % 4)
dest.write_bytes(raw[:8] + struct.pack("<II", 20 + len(header) + len(raw) - end, len(header)) + b"JSON" + header + raw[end:])
