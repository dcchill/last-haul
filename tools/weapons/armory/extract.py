"""Read supplied assemblies in Blender 4.3. Keep the world transforms and UV seams."""

import json
import sys
from pathlib import Path

import bpy
import bmesh
import numpy as np


def krinkov_rear_sight(mesh):
    # The supplied rear blade is solid across the sight picture. Retain its
    # shoulders and atlas, with a shallow central channel for the player view.
    bm = bmesh.new()
    bm.from_mesh(mesh)
    for offset in (-0.0036, -0.0028, 0.0028, 0.0036):
        bmesh.ops.bisect_plane(
            bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces),
            plane_co=(0.00092 + offset, 0, 0), plane_no=(1, 0, 0), dist=1e-7,
        )
    for v in bm.verts:
        if abs(v.co.x - 0.00092) < 0.003 and v.co.z > 0.1416:
            v.co.z = 0.1416 + (v.co.z - 0.1416) * 0.08
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()


src, out = map(Path, sys.argv[-2:])
out.mkdir(exist_ok=True, parents=True)
for p in sorted(
    list(src.rglob("*.fbx")) + list(src.rglob("*.glb")) + list(out.rglob("*.fbx")) + list(out.rglob("*.obj"))
):
    name = p.parent.name if out in p.parents else p.parent.parent.name
    # The folded display variant uses a different atlas and would overwrite
    # the modular assembly in this folder's extraction.
    if name == "krinkov-aks-74u" and p.name != "AKSU-74_final.fbx":
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)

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
        if name == "krinkov-aks-74u" and o.name == "upper_reciver_2_low":
            krinkov_rear_sight(m)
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
