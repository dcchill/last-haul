"""Blender FBX reader for the supplied game skin. Run in a factory-startup background session."""
import sys
from pathlib import Path

import bpy
import numpy as np

source, output = map(Path, sys.argv[sys.argv.index("--")+1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(source), use_custom_normals=True)
arrays = {}
for obj in bpy.context.scene.objects:
    if obj.type != 'MESH':
        continue
    mesh = obj.data
    mesh.transform(obj.matrix_world)
    obj.matrix_world.identity()
    mesh.calc_loop_triangles()
    key = obj.name.removeprefix("Low_Poly").replace("_low", "")
    if key in arrays:
        raise ValueError(key)
    # Preserve split normals and texture seams, even across mirrored islands.
    corners = np.array([(*mesh.vertices[loop.vertex_index].co,
                         *mesh.corner_normals[loop.index].vector,
                         *mesh.uv_layers.active.data[loop.index].uv) for loop in mesh.loops])
    triangles = np.array([tri.loops[:] for tri in mesh.loop_triangles])
    arrays[key] = corners[triangles]
    print(key, len(triangles))
np.savez(output, **arrays)
