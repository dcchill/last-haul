"""Read supplied assemblies in Blender 4.3. Keep the world transforms and UV seams."""

import json
import sys
from pathlib import Path

import bpy
import numpy as np

src, out = map(Path, sys.argv[-2:])
out.mkdir(exist_ok=True, parents=True)
for p in sorted(
    list(src.rglob("*.fbx")) + list(src.rglob("*.glb")) + list(out.rglob("*.fbx")) + list(out.rglob("*.obj"))
):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    name = p.parent.name if out in p.parents else p.parent.parent.name

    if p.suffix == ".fbx":
        bpy.ops.import_scene.fbx(filepath=str(p), use_image_search=False)
    elif p.suffix == ".glb":
        bpy.ops.import_scene.gltf(filepath=str(p))
    else:
        bpy.ops.wm.obj_import(filepath=str(p))
    bpy.context.view_layer.update()
    table = []
    arrays = []
    for o in bpy.context.scene.objects:
        if o.type != "MESH" or not len(o.data.polygons):
            continue
        m = o.data.copy()
        m.transform(o.matrix_world)
        m.calc_loop_triangles()

        def read(collection, prop, n=1, dt=np.float32):
            a = np.empty(len(collection) * n, dt)
            collection.foreach_get(prop, a)
            return a.reshape(-1, n)

        v = read(m.vertices, "co", 3)[read(m.loops, "vertex_index", 1, np.int32).ravel()]
        n = read(m.corner_normals, "vector", 3)
        uv = read(m.uv_layers.active.data, "uv", 2) if m.uv_layers.active else v[:, :2] * 0
        t = read(m.loop_triangles, "loops", 3, np.int32)
        mt = read(m.loop_triangles, "material_index", 1, np.int32).ravel()
        corners = np.column_stack((v, n, uv))
        for j in np.unique(mt):
            a = corners[t[mt == j]]
            mat = m.materials[j] if j < len(m.materials) else None
            table.append([o.name, mat.name if mat else "", len(a)])
            arrays.append(a)
    if p.suffix == ".glb":
        for im in bpy.data.images:
            if im.packed_file:
                (out / (Path(im.name).name + ".png")).write_bytes(im.packed_file.data)
    np.save(out / (name + ".npy"), np.concatenate(arrays))
    (out / (name + ".json")).write_text(json.dumps(table))
    print("EXTRACT", p, name, len(table), flush=True)
