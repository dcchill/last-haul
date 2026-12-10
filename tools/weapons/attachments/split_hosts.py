"""Splits the furniture of the single-piece hosts into named objects so a fitted attachment can
hide it. Writes <model>_split.glb beside the production model, which is never modified: faces are
only moved between objects, so UVs, materials and baked atlases are unchanged.

    blender -b --python-exit-code 1 -P tools/weapons/attachments/split_hosts.py

Each production face goes to the editable-host object (tools/weapons/attachments/hosts) it lies on.
"""
import fnmatch
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[3]
HOSTS = ROOT / "tools/weapons/attachments/hosts"

GROUPS = {
    "ak47": {
        "stock": ["Stock", "Buttplate"],
        "handguard": ["LowerHandguard", "UpperHandguard", "Upper handguard rear trim", "Front furniture band"],
        "grip": ["PistolGrip", "Grip collar"],
        "muzzle": ["Muzzle", "Muzzle end face"],
        "dustcover": ["DustCover"],
    },
    "vektor_m45": {
        "stock": ["Stock hinge", "One-piece skeletal stock", "Stock molding pin*", "Rubber shoulder pad",
                  "Shoulder pad tread*"],
        "handguard": ["Handguard rail*", "Rail rivet*"],
        "muzzle": ["Short gunmetal muzzle", "Muzzle collar", "Closed black muzzle face"],
    },
    "rem700": {"stock": ["Original hunting furniture*"]},
}
# The Model 700 host copy is posed in the showroom frame (see hosts.py model_700).
HOST_POSE = {"rem700": Matrix.Translation(Vector((0, .0573, .0725))) @ Matrix.Rotation(math.pi / 2, 4, "Z")}


def load(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    bpy.context.view_layer.update()
    return [o for o in bpy.data.objects if o not in before]


def group_of(name, groups):
    for group, patterns in groups.items():
        if any(fnmatch.fnmatchcase(name, p) or fnmatch.fnmatchcase(name, p + ".[0-9]*") for p in patterns):
            return group
    return ""


def split(model):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    groups = GROUPS[model]
    donors = []
    for obj in load(HOSTS / (model + ".glb")):
        if obj.type != "MESH":
            continue
        world = obj.matrix_world
        verts = [world @ v.co for v in obj.data.vertices]
        polys = [list(p.vertices) for p in obj.data.polygons]
        donors.append((group_of(obj.name, groups), BVHTree.FromPolygons(verts, polys)))
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)
    production = load(ROOT / ("assets/weapons/%s/%s.glb" % (model, model)))
    body = next(o for o in production if o.type == "MESH" and o.name.split(".")[0] in ("Body", "Body_Geometry"))
    pose = HOST_POSE.get(model, Matrix.Identity(4)) @ body.matrix_world

    def classify(face):
        centre = pose @ face.calc_center_median()
        best, dist = "", 1e9
        for group, tree in donors:
            hit = tree.find_nearest(centre)
            # Ties (coplanar contact between receiver and furniture) stay with the receiver.
            if hit[0] is not None and hit[3] < dist - (0.0004 if group else -0.0004):
                best, dist = group, hit[3]
        return best

    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    mesh.faces.ensure_lookup_table()
    labels = [classify(f) for f in mesh.faces]
    mesh.free()
    for group in groups:
        if group not in labels:
            raise SystemExit("%s: no faces found for %s" % (model, group))
    for group in [""] + list(groups):
        piece = body if group == "" else body.copy()
        if group != "":
            piece.data = body.data.copy()
            piece.name = "F_" + group
            bpy.context.collection.objects.link(piece)
            # Beside the body, not under it: the loader takes a node's children with it.
            piece.parent = body.parent.parent if body.parent else None
            piece.matrix_world = body.matrix_world.copy()
    for group in list(groups) + [""]:
        piece = body if group == "" else bpy.data.objects["F_" + group]
        mesh = bmesh.new()
        mesh.from_mesh(piece.data)
        mesh.faces.ensure_lookup_table()
        bmesh.ops.delete(mesh, geom=[f for i, f in enumerate(mesh.faces) if labels[i] != group], context="FACES")
        mesh.to_mesh(piece.data)
        mesh.free()
    if model == "ak47":
        ak_hidden_barrel(body)
    out = ROOT / ("assets/weapons/%s/%s_split.glb" % (model, model))
    bpy.ops.export_scene.gltf(filepath=str(out), export_format="GLB", export_animations=False)
    print("SPLIT", model, {g or "body": labels.count(g) for g in [""] + list(groups)})


def ak_hidden_barrel(body):
    """The barrel and gas tube under the handguard were never modelled; without it a stripped
    rifle would have its front end floating."""
    # (height, radius), along the forward axis, in the model's own frame.
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    steel = next((i for i, m in enumerate(body.data.materials) if "steel" in m.name.lower()), 0)
    uv = mesh.loops.layers.uv.active
    inverse = body.matrix_world.inverted()
    for height, radius in ((0.087, 0.0068), (0.1155, 0.0075)):
        tube = bmesh.ops.create_cone(mesh, cap_ends=False, segments=5, radius1=radius, radius2=radius, depth=0.172,
                                     matrix=inverse @ Matrix.Translation((0, 0.308, height)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
        for face in {f for v in tube["verts"] for f in v.link_faces}:
            face.material_index = steel
            for loop in face.loops:
                loop[uv].uv = (0.3 + loop.vert.co.x * 4.0, 0.3 + loop.vert.co.y * 0.5)
    mesh.to_mesh(body.data)
    mesh.free()


for name in GROUPS:
    split(name)
