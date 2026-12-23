"""Bake one packed AR source, its markers and the three inventory renders.

    blender -b tools/weapons/attachments/source/ar_sentinel.blend -P tools/weapons/attachments/export_ar.py

Use a fresh process for each sight. Original editable objects and the source
file are left untouched on disk. See assets/weapons/attachments/optics/CREDITS.md.
"""
import json
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
SCENE = bpy.context.scene
SLUG = Path(bpy.data.filepath).stem
OUT = ROOT / "assets/weapons/attachments/optics"


def bake():
    """Flatten evaluated objects in the common rail frame, keeping split normals."""
    bpy.ops.object.select_all(action="DESELECT")
    graph = bpy.context.evaluated_depsgraph_get()
    pieces = []
    for obj in list(SCENE.objects):
        if obj.type not in {"MESH", "FONT"}:
            continue
        mesh = bpy.data.meshes.new_from_object(
            obj.evaluated_get(graph), preserve_all_data_layers=True, depsgraph=graph
        )
        mesh.transform(obj.matrix_world)
        if not mesh.uv_layers:
            mesh.uv_layers.new()
        copy = bpy.data.objects.new("Unit", mesh)
        SCENE.collection.objects.link(copy)
        pieces.append(copy)
    for piece in pieces:
        piece.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.join()
    unit = bpy.context.view_layer.objects.active
    unit.name = unit.data.name = SLUG
    triangles = unit.modifiers.new("Export triangles", "TRIANGULATE")
    bpy.ops.object.modifier_apply(modifier=triangles.name)
    mesh = unit.data
    mesh.calc_loop_triangles()
    vertices = [v.co for v in mesh.vertices]
    # Sidecar convention is forward, up, right, in metres.
    metadata = dict(
        nodes="*", origin=[0, 0, 0],
        markers=dict(Sight=[-.032, .0454, 0], ScopeLens=[-.00842, .0454, 0]),
        mounts={}, optic=True, see_through="Optical window",
        bounds=[[round(fn(v[i] for v in vertices), 6) for i in (1, 2, 0)] for fn in (min, max)],
        real="Modified 3DGunsmith model. See CREDITS.md.", triangles=len(mesh.loop_triangles)
    )
    (OUT / (SLUG + ".json")).write_text(json.dumps(metadata, indent=1) + "\n")
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / (SLUG + ".glb")), use_selection=True, export_format="GLB",
        export_animations=False, export_tangents=True, export_yup=True, export_image_format="AUTO"
    )
    bpy.data.objects.remove(unit, do_unlink=True)


def render_icons():
    def aim(obj, offset):
        obj.location = Vector((0, .009, .030)) + Vector(offset)
        obj.rotation_euler = (-Vector(offset)).to_track_quat("-Z", "Y").to_euler()

    for obj in list(SCENE.objects):
        if obj.type in {"LIGHT", "CAMERA"}:
            bpy.data.objects.remove(obj, do_unlink=True)
    for offset, power, size, tint in [
        ((-.18, -.17, .24), 2.9, .22, (1, .95, .86)),
        ((.15, -.015, .16), 2, .11, (.77, .87, 1)),
        ((-.07, .18, .11), 2, .09, (.75, .9, 1)),
        ((0, -.18, -.11), .5, .22, (.7, .84, .95)),
    ]:
        bpy.ops.object.light_add(type="AREA")
        lamp = bpy.context.object
        aim(lamp, offset)
        lamp.data.energy = power
        lamp.data.size = size
        lamp.data.color = tint
    bpy.ops.object.camera_add()
    camera = bpy.context.object
    aim(camera, (-.28, -.08, .04))
    camera.data.type = "ORTHO"
    camera.data.clip_start = .001
    SCENE.camera = camera
    SCENE.world.use_nodes = False
    SCENE.world.color = (.21, .23, .27)
    SCENE.render.engine = "CYCLES"
    SCENE.cycles.samples = 48
    SCENE.cycles.use_denoising = True
    SCENE.render.film_transparent = True
    SCENE.render.resolution_percentage = 100
    for width, height, folder in [(76, 36, ""), (96, 96, "large"), (320, 320, "inspect")]:
        camera.data.ortho_scale = .19 if width == 76 else .105
        camera.data.shift_y = .015 if SLUG == "ar_spectre" and width == 76 else 0.
        SCENE.render.resolution_x = width
        SCENE.render.resolution_y = height
        SCENE.render.filepath = str(ROOT / "assets/ui/items" / folder / ("part_" + SLUG + ".png"))
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    if SLUG not in {"ar_sentinel", "ar_spectre"} or not SCENE.get("Credit"):
        raise ValueError("Open one of the credited AR sources before exporting.")
    bake()
    render_icons()
