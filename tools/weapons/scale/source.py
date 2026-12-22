"""Blender background inspection of production digital art. No source writes."""
import hashlib
import json
from pathlib import Path
import sys

import bpy
import numpy as np
from mathutils import Vector


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path.resolve()))
    bpy.context.view_layer.update()


def inspect(path):
    load(path)
    graph = bpy.context.evaluated_depsgraph_get()
    frames = {}
    clouds = []
    for obj in bpy.context.scene.objects:
        if obj.type != 'MESH':
            continue
        evaluated = obj.evaluated_get(graph)
        matrix = np.array(evaluated.matrix_world)
        coords = np.empty(len(evaluated.data.vertices)*3, dtype=np.float32)
        evaluated.data.vertices.foreach_get("co", coords)
        if not len(coords):
            continue
        clouds.append(coords.reshape(-1,3) @ matrix[:3,:3].T + matrix[:3,3])
        frames[obj.name] = matrix[:3].round(7).tolist()
    points = np.concatenate(clouds)
    return dict(sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
                basis_and_translation=frames, size=np.ptp(points,axis=0).round(7).tolist(),
                minimum=points.min(axis=0).round(7).tolist(), vertices=len(points))


def render(directory, output):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 6
    scene.render.resolution_x, scene.render.resolution_y = 1600, 1000
    scene.render.resolution_percentage = 100
    scene.world = bpy.data.worlds.new("Studio")
    scene.world.color = (.32,.34,.37)
    for i, key in enumerate(('rifle_mcx','rifle_slr','smg_hornet','pistol_p9')):
        bpy.ops.object.select_all(action='DESELECT')
        bpy.ops.import_scene.gltf(filepath=str(directory / (key+'.glb')))
        for obj in bpy.context.selected_objects:
            if obj.parent is None:
                obj.location.z += .43 - i*.28
    bpy.ops.object.light_add(type='AREA',location=(1,-.6,1.5))
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size = 65, 1.5
    lamp.rotation_euler = (-lamp.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(3,0,0))
    scene.camera = bpy.context.object
    scene.camera.rotation_euler = Vector((-1,0,0)).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = 1.85
    scene.render.filepath = str(output/'comparison.png')
    bpy.ops.wm.save_as_mainfile(filepath=str(output/'comparison.blend'),compress=True)
    bpy.ops.render.render(write_still=True)


args = sys.argv[sys.argv.index('--')+1:]
out = Path(args[0]).resolve()
out.mkdir(exist_ok=True,parents=True)
if len(args)>1:
    render(Path(args[1]).resolve(),out)
else:
    results = {}
    for root in ['assets/weapons','assets/weapons_hd']:
        for source in sorted(Path(root).rglob('*.glb')):
            try:
                results[source.as_posix()] = inspect(source)
            except Exception as exc:
                results[source.as_posix()] = {'blocked': str(exc)}
    (out/'sources.json').write_text(json.dumps(results,sort_keys=True,indent=1),encoding='utf8')
    if any('blocked' in row for row in results.values()):
        raise RuntimeError("Inspect blocked source rows")
