"""Splits the cmodel survivor models into swappable parts.

Run with cmodel's Blender:
  blender -b --factory-startup -P tools/survivor/split_survivor.py -- <cmodel output dir> <assets/survivor dir>

bodies/<id>.glb  skinned body with everything above the base of the skull removed
heads/<id>.glb   static head with its origin at the Head bone, so it mounts on any body
"""
import os
import sys

import bpy
import bmesh

BODIES = ["scavenger", "ranger", "operator", "shadow", "winter", "civilian"]
HEADS = ["beanie", "hood", "cap", "helmet", "balaclava"]
# Share of the Neck bone, from its base, where each part is cut. The head starts lower so the two overlap.
BODY_CUT = 0.85
HEAD_CUT = 0.25


def open_model(root, kind):
    name = "sv_" + kind
    bpy.ops.wm.open_mainfile(filepath=os.path.join(root, name, name + ".blend"))
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH" and any(
        m.type == "ARMATURE" and m.object == arm for m in o.modifiers))
    return mesh, arm


def neck_span(arm):
    neck = arm.data.bones["Neck"]
    a = (arm.matrix_world @ neck.head_local).z
    b = (arm.matrix_world @ neck.tail_local).z
    return a, b


def trim(mesh, keep):
    """Deletes every face whose world-space centre fails `keep`."""
    bm = bmesh.new()
    bm.from_mesh(mesh.data)
    mw = mesh.matrix_world
    doomed = [f for f in bm.faces if not keep(mw @ f.calc_center_median())]
    bmesh.ops.delete(bm, geom=doomed, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(mesh.data)
    tris = sum(len(f.verts) - 2 for f in bm.faces)
    bm.free()
    mesh.data.update()
    return tris


def export(path, objects, skins):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_skins=skins, export_animations=False, export_morph=False)


def split_body(root, out, kind):
    mesh, arm = open_model(root, "body_" + kind)
    a, b = neck_span(arm)
    cut = a + (b - a) * BODY_CUT
    tris = trim(mesh, lambda p: p.z < cut)
    mesh.name = "Body"
    export(os.path.join(out, "bodies", kind + ".glb"), [mesh, arm], True)
    print(f"SPLIT body {kind}: {tris} tris, cut at {cut:.3f} m")


def split_head(root, out, kind):
    mesh, arm = open_model(root, "head_" + kind)
    a, b = neck_span(arm)
    cut = a + (b - a) * HEAD_CUT
    tris = trim(mesh, lambda p: p.z > cut)
    pivot = arm.matrix_world @ arm.data.bones["Head"].head_local
    bpy.context.view_layer.objects.active = mesh
    for m in list(mesh.modifiers):
        mesh.modifiers.remove(m)
    mesh.vertex_groups.clear()
    mesh.parent = None
    world = mesh.matrix_world.copy()
    mesh.data.transform(world)
    mesh.matrix_world.identity()
    for v in mesh.data.vertices:
        v.co -= pivot
    mesh.data.update()
    mesh.name = "Head"
    export(os.path.join(out, "heads", kind + ".glb"), [mesh], False)
    print(f"SPLIT head {kind}: {tris} tris")


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    root, out = args[0], args[1]
    for k in BODIES:
        split_body(root, out, k)
    for k in HEADS:
        split_head(root, out, k)
    print("SPLIT done")


main()
