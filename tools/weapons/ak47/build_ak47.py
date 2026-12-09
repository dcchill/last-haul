"""Export the editable AK-47 exterior from ak47.blend for Godot.

blender -b -P tools/weapons/ak47/build_ak47.py -- --game assets/weapons/ak47
"""
import argparse
import json
import math
from pathlib import Path
import shutil
import sys

import bpy
from mathutils import Matrix, Vector


SOURCE_DIR = Path(__file__).resolve().parent
LENGTH = 0.88
SCALE = LENGTH / 10.045
TIP = 0.534
FORWARD_OFFSET = TIP - 5.025 * SCALE
ORIGIN = (-0.064, -0.087, 0)
GROUPS = {
    "Magazine": (("Magazine",), (-.17, 0, -.30)),
    "ChargingHandle": (("ChargingHandle",), (.445, -.154, .306)),
    "Trigger": (("Trigger",), (-1.23, 0, -.304)),
}


def side_point(x, y, z):
    return (x * SCALE + FORWARD_OFFSET, z * SCALE, -y * SCALE)


MARKERS = {
    "Muzzle": (TIP, 0, 0),
    "Sight": side_point(.484, 0, .620),
    "GripR": (-.06, -.072, 0),
    "GripL": (.24, -.022, 0),
}
MOUNTS = {
    "optic": (.01, .044, 0),
    "muzzle": MARKERS["Muzzle"],
    "under": (.25, -.024, 0),
    "side": (.27, 0, -.019),
}


def godot_to_blender(side):
    forward, up, right = (value - pivot for value, pivot in zip(side, ORIGIN))
    return Vector((right, forward, up))


def make_group(collection, name, position):
    group = bpy.data.objects.new(name, None)
    collection.objects.link(group)
    group.location = position
    group.empty_display_size = .015
    group.select_set(True)
    return group


def mesh_group(collection, group, sources, depsgraph, matrix):
    # Bake the approved render modifiers before merging static surfaces by material.
    meshes = []
    bpy.ops.object.select_all(action="DESELECT")
    for source in sources:
        mesh = bpy.data.meshes.new_from_object(source.evaluated_get(depsgraph))
        obj = bpy.data.objects.new(source.name + "_Geometry", mesh)
        collection.objects.link(obj)
        obj.matrix_world = matrix @ source.matrix_world
        obj.select_set(True)
        meshes.append(obj)
    assert meshes, group.name
    merged = meshes[0]
    bpy.context.view_layer.objects.active = merged
    if len(meshes) > 1:
        bpy.ops.object.join()
    merged.name = group.name + "_Geometry"
    bpy.context.view_layer.update()
    world = merged.matrix_world.copy()
    merged.parent = group
    merged.matrix_world = world
    merged.data.calc_loop_triangles()
    return len(merged.data.loop_triangles)


def export(source, output):
    bpy.ops.wm.open_mainfile(filepath=str(source))
    art = bpy.data.collections["AK-47 | exterior artwork"]
    export_collection = bpy.data.collections.new("Godot export")
    bpy.context.scene.collection.children.link(export_collection)
    transform = (
        Matrix.Translation(godot_to_blender(side_point(0, 0, 0)))
        @ Matrix.Rotation(math.pi / 2, 4, "Z") @ Matrix.Scale(SCALE, 4)
    )
    depsgraph = bpy.context.evaluated_depsgraph_get()
    animation = {
        name: [obj for obj in art.objects if obj.name in exact
               or (name == "Magazine" and obj.name.startswith(("Magazine floor trim", "Magazine press rib")))]
        for name, (exact, _) in GROUPS.items()
    }
    moving = {obj for objects in animation.values() for obj in objects}
    for obj in art.objects:
        obj.name = "Source_" + obj.name
    body = make_group(export_collection, "Body", Vector((0, 0, 0)))
    triangles = mesh_group(export_collection, body, [obj for obj in art.objects if obj not in moving],
                           depsgraph, transform)
    for name, (_, point) in GROUPS.items():
        group = make_group(export_collection, name, godot_to_blender(side_point(*point)))
        triangles += mesh_group(export_collection, group, animation[name], depsgraph, transform)
    make_group(export_collection, "Muzzle_Point", godot_to_blender(MARKERS["Muzzle"]))
    make_group(export_collection, "ADS_Point", godot_to_blender(MARKERS["Sight"]))
    assert 2000 <= triangles <= 3000, triangles
    bpy.ops.object.select_all(action="DESELECT")
    for obj in export_collection.objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", use_selection=True,
                              export_animations=False, export_extras=False)
    print(f"Exported {triangles} triangles to {output}")


def install(output, destination):
    destination.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(output, destination / "ak47.glb")
    metadata = {
        "real": "AK-47, built by tools/weapons/ak47/build_ak47.py",
        "length": LENGTH, "sight_kind": "iron", "round": "", "forward": "-z",
        "origin": ORIGIN, "matte": False,
        "parts": {"Body": ["Body"], "Mag": ["Magazine"], "Action": ["ChargingHandle"],
                  "Trigger": ["Trigger"]},
        "markers": MARKERS, "mounts": MOUNTS,
    }
    (destination / "ak47.json").write_text(json.dumps(metadata, indent=2) + "\n",
                                           encoding="utf-8", newline="\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=SOURCE_DIR / "ak47.blend")
    parser.add_argument("--out", type=Path, default=SOURCE_DIR)
    parser.add_argument("--game", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    source = args.source.resolve()
    destination = args.game.resolve() if args.game else None
    args.out.mkdir(parents=True, exist_ok=True)
    output = args.out.resolve() / "AK47.glb"
    export(source, output)
    if destination:
        install(output, destination)


if __name__ == "__main__":
    main()
