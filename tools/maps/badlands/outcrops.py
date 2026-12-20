"""Adapt verified Poly Haven scans in Blender 4.5. Source glTF files remain outside res://.

Run in background with --factory-startup --disable-autoexec -P outcrops.py -- <stage>.
The runtime projects the same regional sandstone onto the survey, cliffs and rubble.
"""
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
STAGE = Path(sys.argv[sys.argv.index("--")+1]).resolve()
OUT = ROOT / "assets/third_party/polyhaven"
assert ROOT not in (STAGE, *STAGE.parents)
for key, fraction in [("namaqualand_cliff_01", .46), ("namaqualand_cliff_02", .42),
                      ("namaqualand_boulder_02", .09), ("namaqualand_boulder_05", .07),
                      ("rock_face_02", 1.0)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(STAGE/key/(key+".gltf")), import_pack_images=False)
    ob, = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    original = len(ob.data.polygons)
    if fraction < 1:
        mod = ob.modifiers.new("Retain fractures", "DECIMATE")
        mod.ratio = fraction
        mod.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=mod.name)
    # UVs stay for alternate looks. Omit embedded lichen maps and duplicate materials.
    ob.data.materials.clear()
    corners = [Vector(c) for c in ob.bound_box]
    midpoint = sum(corners, Vector()) / 8
    midpoint.z = min(c.z for c in corners)
    ob.data.transform(Matrix.Translation(-midpoint))
    ob.name = ob.data.name = key
    dest = OUT/key
    dest.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(dest/"ledge.glb"), export_format="GLB",
                              use_selection=True, export_yup=True, export_tangents=True,
                              export_normals=True, export_texcoords=True, export_animations=False,
                              export_materials="NONE")
    print(key, original, len(ob.data.polygons), list(ob.dimensions))
