"""Blender 5.3. Sample evaluated poses onto the calibrated Godot hand skeleton.

Run with the isolated scene open and pass rig.json and destination after --.
Uses the armature rest matrices so Blender's glTF bone reorientation cancels.
"""
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector


def unpack(row):
    return Matrix.LocRotScale(Vector(row[:3]), Quaternion(row[3:]), None)


def pack(matrix):
    position, q, scale = matrix.decompose()
    if (scale - Vector((1, 1, 1))).length > 0.0001:
        raise ValueError("Unexpected scale on animated track")
    return [*position, *q]


def export(calibration, output):
    spec = json.loads(calibration.read_text())
    scene = bpy.context.scene
    if scene.render.fps / scene.render.fps_base != 60:
        raise ValueError("Expected a 60 Hz bake")
    arm = bpy.data.objects['Hands']
    axes = Matrix.Rotation(math.pi / 2, 4, 'X')
    bones = spec['bones']
    bind = {}

    def global_rest(k):
        if k not in bind:
            parent, local = bones[k]
            bind[k] = (global_rest(parent) if parent else Matrix.Identity(4)) @ unpack(local)
        return bind[k]

    correction = {}
    for k, (parent, _) in bones.items():
        bone = arm.data.bones[k]
        if (bone.parent.name if bone.parent else '') != parent:
            raise ValueError('Changed parent of ' + k)
        offset = bone.matrix_local.inverted() @ axes @ global_rest(k)
        if offset.translation.length > .0001:
            raise ValueError('Changed bind point of ' + k)
        correction[k] = offset

    root = next(o for o in scene.objects if o.name.startswith('Weapon_'))
    objects = [root, bpy.data.objects['Mag'], bpy.data.objects['Action'], bpy.data.objects['Trigger']]
    if any(o.parent != root for o in objects[1:]):
        raise ValueError("Part hierarchy changed")
    tracks = ['.', 'Mag', 'Action', 'Trigger', *bones]
    frames = []
    for i in range(scene.frame_start, scene.frame_end + 1):
        scene.frame_set(i)
        graph = bpy.context.evaluated_depsgraph_get()
        pose = arm.evaluated_get(graph).pose
        world = {k: axes.inverted() @ pose.bones[k].matrix @ correction[k] for k in bones}
        row = [pack(axes.inverted() @ o.evaluated_get(graph).matrix_local @ axes) for o in objects]
        for k, (parent, _) in bones.items():
            row.append(pack(world[parent].inverted() @ world[k] if parent else world[k]))
        frames.append(row)
    output.write_text(json.dumps(dict(id=spec['id'], tracks=tracks, frames=frames, fps=60),
                                 allow_nan=False, separators=(',', ':')))


if __name__ == '__main__':
    export(*map(Path, sys.argv[sys.argv.index('--')+1:]))
