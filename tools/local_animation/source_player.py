"""Open an isolated Blender glTF import and select the same take on all slots.

blender --factory-startup --disable-autoexec -P tools/local_animation/source_player.py -- source.gltf "Reload Empty"
Optionally pass a new CSV filename after the take for a pivot trace.
"""
import csv
import math
from pathlib import Path
import sys

import bpy

args = sys.argv[sys.argv.index('--') + 1:]
source = Path(args[0]).resolve(strict=True)
if source.suffix != '.gltf' or bpy.data.filepath or bpy.data.is_dirty:
    raise ValueError('Start a clean Blender session with --factory-startup and the original glTF')
# Guessing the original bind makes the sleeve spike through the camera
# even when the evaluated pivots match. Use the supplied rest transforms.
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 60
bpy.ops.import_scene.gltf(filepath=str(source), guess_original_bind_pose=False)
action = bpy.data.actions[args[1]]
for slot in action.slots:
    owner = bpy.data.objects[slot.name_display]
    animation = owner.animation_data_create()
    for track in animation.nla_tracks:
        track.mute = True
    animation.action = action
    animation.action_slot = slot

scene.camera = bpy.data.objects['InitialViewCamera']
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.render.resolution_percentage = 100
start, end = action.frame_range
scene.frame_start = math.floor(start)
scene.frame_end = scene.frame_start + round(end-start)
rig = bpy.data.objects['Skeleton_13644']
if len(args) > 2:
    with Path(args[2]).open('x', newline='') as stream:
        writer = csv.writer(stream)
        for i in range(round(end-start)+1):
            scene.frame_set(scene.frame_start+i, subframe=start-scene.frame_start)
            row = [i]
            for name in ['body_0193', 'mag_0198', 'Bip001 L Hand_010', 'Bip001 R Hand_093']:
                row.extend(rig.matrix_world @ rig.pose.bones[name].head)
            writer.writerow(row)
scene.frame_set(scene.frame_start, subframe=start-scene.frame_start)
