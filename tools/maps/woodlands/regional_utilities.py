"""Build the district's two licensed utility models from staged 1K glTFs.

Stage the Poly Haven utility_box_02 and fire_hydrant downloads, including
their buffer and texture files, under the directory supplied after --.
"""
from pathlib import Path
import sys

import bpy
from mathutils import Vector

source = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
root = Path(__file__).resolve().parents[3]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
models = []
for asset, name in (("utility_box_02", "utility_box"), ("fire_hydrant", "hydrant")):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(source / asset / (asset + ".gltf")))
    parts = [o for o in set(bpy.data.objects) - before if o.type == "MESH"]
    if asset == "fire_hydrant":
        # The download contains clean and aged assemblies side by side.
        for obj in parts.copy():
            if not any("aged" in mat.name for mat in obj.data.materials):
                parts.remove(obj)
                bpy.data.objects.remove(obj, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.name = name
    corners = [Vector(v) for v in obj.bound_box]
    low = Vector((min(v.x for v in corners), min(v.y for v in corners), min(v.z for v in corners)))
    high = Vector((max(v.x for v in corners), max(v.y for v in corners), max(v.z for v in corners)))
    base = Vector(((low.x+high.x)/2, (low.y+high.y)/2, low.z))
    for v in obj.data.vertices:
        v.co -= base
    obj.data.update()
    obj.data.calc_loop_triangles()
    count = len(obj.data.loop_triangles)
    if count > 10000:
        modifier = obj.modifiers.new("Game mesh", "DECIMATE")
        modifier.ratio = 10000/count
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.data.calc_loop_triangles()
    print(name, "dimensions", tuple(round(x,3) for x in high-low),
          "triangles", len(obj.data.loop_triangles), "source", count)
    models.append(obj)
bpy.ops.object.select_all(action="DESELECT")
for obj in models:
    obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(root / "assets/terrain/cove/regional_utilities.glb"),
                          export_format="GLB", use_selection=True,
                          export_tangents=True, export_apply=True)
