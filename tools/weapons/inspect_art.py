"""Blender 4.3 bpy or blender -b --factory-startup -P inspect_art.py -- INPUT OUTPUT."""
from pathlib import Path
import sys

import bpy
from mathutils import Vector


def render(path, dest):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    scene = bpy.context.scene
    meshes = [o for o in scene.objects if o.type == 'MESH']
    corners = [o.matrix_world @ Vector(p) for o in meshes for p in o.bound_box]
    lo, hi = [Vector(f(v) for v in zip(*corners)) for f in (min, max)]
    center = (lo + hi) / 2
    span = max(hi - lo)
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 5
    scene.cycles.use_denoising = True
    scene.render.resolution_percentage = 100
    scene.render.resolution_x, scene.render.resolution_y = 1000, 600
    scene.world = bpy.data.worlds.new("Studio")
    scene.world.color = (0.29, 0.32, 0.36)
    for pos, power, size in [((-1, 0, 1.4), 55, 1.2), ((1, 1, .7), 75, .7),
                             ((.7, -1, .3), 26, .9)]:
        bpy.ops.object.light_add(type='AREA', location=center + Vector(pos)*span)
        light = bpy.context.object
        light.rotation_euler = (-Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
        light.data.energy = power * span**2
        light.data.size = size * span
    bpy.ops.object.camera_add()
    cam = scene.camera = bpy.context.object
    cam.data.clip_start = .001
    dest.mkdir(parents=True, exist_ok=True)

    def shot(name, direction, perspective=False):
        axis = Vector(direction)
        cam.location = center + (axis if perspective else axis.normalized()*3)*span
        cam.rotation_euler = (-axis).to_track_quat('-Z', 'Y').to_euler()
        cam.data.type = 'PERSP' if perspective else 'ORTHO'
        cam.data.lens = 29
        bpy.context.view_layer.update()
        pts = [cam.matrix_world.inverted() @ v for v in corners]
        cam.data.ortho_scale = 2.2*max(max(abs(p.x), abs(p.y)*5/3) for p in pts)
        if perspective:
            # Keep the fixed lens and angle. Tall props can reach beyond the
            # near edge of the frame at the standard long-prop distance.
            frame = cam.data.view_frame(scene=scene)
            sx = abs(frame[0].x / frame[0].z)
            sy = abs(frame[0].y / frame[0].z)
            shift = max(p.z + 1.06 * max(abs(p.x)/sx, abs(p.y)/sy) for p in pts)
            if shift > 0:
                cam.location += axis.normalized() * shift
        scene.render.filepath = str(dest / (name + '.png'))
        bpy.ops.render.render(write_still=True)

    for name, axis in [('left', (-1,0,0)), ('right', (1,0,0)), ('top', (0,0,1)),
                       ('front', (0,1,0)), ('rear', (0,-1,0)), ('quarter', (-1,-.65,.38))]:
        shot(name, axis)
    shot('first_person', (-.23,-.82,.21), True)
    shot('textured', (.64,-.87,.32), True)
    clay = bpy.data.materials.new('Clay')
    clay.diffuse_color = (.42,.42,.42,1)
    for obj in meshes:
        obj.data.materials.clear()
        obj.data.materials.append(clay)
        for polygon in obj.data.polygons:
            polygon.material_index = 0
    shot('clay', (-1,-.65,.38))
    clay.use_nodes = True
    nodes = clay.node_tree.nodes
    wire = nodes.new('ShaderNodeWireframe')
    wire.use_pixel_size = True
    wire.inputs[0].default_value = .55
    invert = nodes.new('ShaderNodeInvert')
    link = clay.node_tree.links.new
    link(wire.outputs[0], invert.inputs['Color'])
    link(invert.outputs[0], nodes.get('Principled BSDF').inputs['Base Color'])
    shot('wireframe', (-1,-.65,.38))


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]
    source, output = map(Path, args)
    files = sorted(source.glob('*.glb')) if source.is_dir() else [source]
    if not files:
        raise SystemExit('No GLBs found')
    for f in files:
        render(f.resolve(), output.resolve() / f.stem)
