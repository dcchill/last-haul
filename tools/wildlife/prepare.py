"""Blender 5.3, run in background with -- <source directory> [boar dog deer wolf].
Adapt the licensed rigged GLBs and in-place takes for the field controller.
"""

import hashlib
import json
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gait import bake, soften

SOURCES = {
    "boar": "wild-boar",
    "dog": "labrador-retriever",
    "deer": "red-deer-stag",
    "wolf": "arctic-wolf",
}
OUT = Path(__file__).resolve().parents[2] / "assets/wildlife"


def settle(arm, mesh, profile):
    # Measure the *reduced* surface, not the toe joint. Leave flight in the
    # gallop and jump. Rig translations are already in place in the ground plane.
    ad = arm.animation_data
    ad.action = None
    ad.use_nla = False
    for track in ad.nla_tracks:
        strip = track.strips[0]
        take = strip.action
        ad.action = take
        curves = take.layers[0].strips[0].channelbag(take.slots[0]).fcurves
        end = round(take.frame_range[1])
        offsets = []
        for frame in range(end + 1):
            bpy.context.scene.frame_set(frame)
            evaluated = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
            xyz = np.empty(len(evaluated.data.vertices) * 3, dtype=np.float32)
            evaluated.data.vertices.foreach_get("co", xyz)
            offsets.append(-float(xyz[2::3].min()))
        print("SOLVE", take.name, len(offsets), min(offsets), max(offsets))
        if take.name in ("jump", "run"):
            offsets = [max(offsets)] * len(offsets)
        if take.name not in ("jump", "death"):
            offsets = bake(arm, mesh, take, offsets, profile)
        # Rest bone Z need not be world up. Project onto the local basis.
        axis = arm.data.bones["root"].matrix_local.to_3x3().inverted().col[2]
        for i in range(3):
            c = curves.find('pose.bones["root"].location', index=i)
            values = [c.evaluate(f) + offsets[f] * axis[i] for f in range(end + 1)]
            c.keyframe_points.clear()
            for f, value in enumerate(values):
                c.keyframe_points.insert(f, value, options={"FAST"}).interpolation = "LINEAR"
            c.update()
        if take.name == "run":
            for c in curves:
                c.keyframe_points.insert(end + 1, c.evaluate(0)).interpolation = "LINEAR"
            strip.action_frame_end = end + 1
            # The strip starts on frame 1 but the action starts on frame 0.
            strip.frame_end = strip.frame_start + end + 1
        ad.action = None
    ad.use_nla = True
    bpy.context.scene.frame_set(0)


def prepare(key, path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    (mesh,) = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.find_armature()]
    arm = mesh.parent
    bpy.ops.object.select_all(action="DESELECT")
    mesh.select_set(True)
    arm.select_set(True)
    # GLB splits the skin at UV and normal seams. Weld in rest coordinates
    # before reducing, retaining UVs on the individual face loops.
    arm.data.pose_position = "REST"
    bpy.context.view_layer.objects.active = mesh
    surface = bmesh.new()
    surface.from_mesh(mesh.data)
    bmesh.ops.remove_doubles(surface, verts=list(surface.verts), dist=0.00001)
    if key == "deer":
        # Reduce the high branched European crown to a young buck's rack.
        for vert in surface.verts:
            p = vert.co
            if p.z > 1.79:
                t = min(1.0, (p.z - 1.79) / 0.23)
                p.x = 0.09 + (p.x - 0.09) * (1 - 0.46 * t)
                p.z = 1.79 + (p.z - 1.79) * 0.55
    surface.to_mesh(mesh.data)
    surface.free()
    decimate = mesh.modifiers.new("Field silhouette", "DECIMATE")
    decimate.ratio = 0.102 if key in ["deer", "wolf"] else 0.085
    decimate.use_collapse_triangulate = True
    bpy.ops.object.modifier_move_to_index(modifier=decimate.name, index=0)
    bpy.ops.object.modifier_apply(modifier=decimate.name)
    mesh.data.shade_smooth()
    soften(mesh, key)
    mesh.name = key
    mesh.data.materials[0].name = key + "_coat"
    for im in list(bpy.data.images):
        im.name = key + "_" + im.name
    arm.data.pose_position = "POSE"
    profiles = json.loads((OUT.parents[1] / "data/wildlife.json").read_text(encoding="utf8"))
    settle(arm, mesh, profiles["species"][key])
    # Skin-space coordinates keep patches attached under deformation.
    coat = mesh.data.color_attributes.new(name="Coat", type="FLOAT_COLOR", domain="POINT")
    for v in mesh.data.vertices:
        x, y, z = v.co
        coat.data[v.index].color = (0.5 + x * 0.65, z * 0.5, 0.5 - y * 0.42, 1.0)
    print("BUILD", key, hashlib.sha256(path.read_bytes()).hexdigest(), len(mesh.data.polygons))
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / (key + ".glb")),
        export_format="GLB",
        export_animation_mode="NLA_TRACKS",
        use_selection=True,
        export_anim_slide_to_zero=True,
        export_vertex_color="ACTIVE",
        export_image_format="AUTO",
        export_yup=True,
        export_rest_position_armature=True,
    )


if __name__ == "__main__":
    root, *keys = sys.argv[sys.argv.index("--") + 1 :]
    OUT.mkdir(parents=True, exist_ok=True)
    for species in keys or SOURCES:
        slug = SOURCES[species]
        prepare(species, Path(root) / slug / (slug + "-rigged.glb"))
