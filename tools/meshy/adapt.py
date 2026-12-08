"""
Adapts a generated Meshy GLB to the game: checks the triangle limit, downsizes the colour
texture, and either fits a prop to the bounds of the model it replaces or prepares a rigged
infected for InfectedSkin.

  blender -b --factory-startup --disable-autoexec -P tools/meshy/adapt.py -- <kind> <src.glb>
          [--yaw <degrees>] [--force-stretch] [--renders <dir>]

Props and growths go to assets/third_party/meshy/<kind>/ and are listed in
data/textured_models.json; infected overwrite assets/infected/<kind>/<kind>.glb. Run
`godot --headless --path . --import`, then `python tools/kit/texture_imports.py`, then
import again.

Frames: the game is x east, y up, -z north; Blender is z up, so game (x, y, z) is
Blender (x, -z, y).
"""
import argparse
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INDEX = os.path.join(ROOT, "data", "textured_models.json")
BASELINE = os.path.join(ROOT, "tools", "props", "baseline.json")

## kind -> (triangle limit, texture size, roughness, fit). fit None takes the bounds of the
## model being replaced; a number scales evenly until the longest side has that length.
PROPS = {
    "barrel": (600, 256, 0.62, None),
    "store_shelf": (2000, 512, 0.70, None),
    "outboard_motor": (1200, 256, 0.58, None),
    "checkout": (1800, 512, 0.66, None),
    "vending": (1000, 256, 0.55, None),
    "root_growth": (2000, 256, 0.55, None),
    "tendril_mat": (1200, 256, 0.55, 2.0),
    "membrane_cluster": (1000, 256, 0.40, 1.2),
    "mutant_bloom": (1500, 256, 0.55, 1.2),
}
## kind -> (triangle limit, texture size, height in metres)
INFECTED = {"runner": (6000, 512, 1.8), "stalker": (6000, 512, 1.8), "brute": (8000, 512, 2.4)}
## kind -> (height fraction the hair starts at, hair colour). meshy-n1 paints what the
## reference cannot see, the top of the head, with its grey background.
HAIR = {"runner": (0.905, (0.115, 0.09, 0.072))}
## A prop that needs more than this much uneven scaling is the wrong shape: regenerate it.
MAX_STRETCH = 0.15


def log(*a):
    print("[meshy]", *a, flush=True)


def fail(message):
    log("FAILED:", message)
    sys.exit(1)


def meshes():
    return [o for o in bpy.data.objects if o.type == "MESH"]


def triangles(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def points(obj):
    return [obj.matrix_world @ v.co for v in obj.data.vertices]


def bounds(obj):
    p = points(obj)
    return (Vector([min(v[i] for v in p) for i in range(3)]),
            Vector([max(v[i] for v in p) for i in range(3)]))


def select(objects, active):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = active


def shrink_textures(size):
    """One colour texture per material, named so tools/kit/texture_imports.py treats it as colour."""
    for material in bpy.data.materials:
        if not material.use_nodes:
            continue
        for node in material.node_tree.nodes:
            if node.type != "TEX_IMAGE" or node.image is None:
                continue
            image = node.image
            if max(image.size) > size:
                image.scale(size, size)
            image.name = "albedo"
            image.pack()


def repaint_hair(obj, from_z, colour):
    """Turns grey texels on the top and back of the head into hair, keeping their shading."""
    image = next(n.image for n in obj.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
    w, h = image.size
    pixels = np.empty(w * h * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(h, w, 4)
    mask = np.zeros((h, w), dtype=bool)
    mesh = obj.data
    mesh.calc_loop_triangles()
    uvs = mesh.uv_layers.active.data
    for tri in mesh.loop_triangles:
        middle = sum((mesh.vertices[i].co for i in tri.vertices), Vector()) / 3
        # The face looks down -y; the forehead is left alone.
        if middle.z < from_z or (tri.normal.y < -0.5 and middle.z < from_z + 0.07):
            continue
        a, b, c = (np.array(uvs[i].uv) * (w, h) for i in tri.loops)
        area = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(area) < 1e-6:
            continue
        lo = np.clip(np.floor(np.minimum(np.minimum(a, b), c)) - 1, 0, (w - 1, h - 1)).astype(int)
        hi = np.clip(np.ceil(np.maximum(np.maximum(a, b), c)) + 1, 0, (w - 1, h - 1)).astype(int)
        x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1) + 0.5, np.arange(lo[1], hi[1] + 1) + 0.5)
        u = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / area
        v = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / area
        # A little outside the triangle too, so filtering does not pull the grey back in.
        mask[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1] |= (u > -0.15) & (v > -0.15) & (u + v < 1.15)
    rgb = pixels[..., :3]
    value = rgb.max(axis=2)
    grey = mask & (value - rgb.min(axis=2) < 0.12) & (value > 0.22)
    rgb[grey] = np.array(colour, dtype=np.float32) * (0.6 + 0.6 * value[grey])[:, None]
    image.pixels.foreach_set(pixels.ravel())
    image.pack()
    log("repainted %d grey hair texels" % int(grey.sum()))


def export(path, skinned):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB",
                              export_animations=False, export_skins=skinned, export_yup=True,
                              export_cameras=False, export_lights=False)
    log("wrote", os.path.relpath(path, ROOT))


def adapt_prop(kind, args):
    limit, texture, roughness, fit = PROPS[kind]
    found = meshes()
    if not found:
        fail("no mesh in the file")
    select(found, found[0])
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    if len(found) > 1:
        bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    for o in [o for o in bpy.data.objects if o != body]:
        bpy.data.objects.remove(o)
    body.data.transform(Matrix.Rotation(math.radians(args.yaw), 4, "Z") @ body.matrix_world)
    body.matrix_world = Matrix.Identity(4)
    count = triangles(body)
    if count > limit:
        fail("%d triangles, limit %d: remesh or regenerate" % (count, limit))

    lo, hi = bounds(body)
    size = hi - lo
    if fit is None:
        with open(BASELINE, encoding="utf-8") as f:
            base = json.load(f)[kind]
        a, b = base["min"], base["max"]
        want_lo = Vector((a[0], -b[2], a[1]))
        want_hi = Vector((b[0], -a[2], b[1]))
        scale = Vector([(want_hi[i] - want_lo[i]) / size[i] for i in range(3)])
        middle = sorted(scale)[1]
        stretch = max(abs(s / middle - 1.0) for s in scale)
        log("scale %.3f %.3f %.3f, stretch %.0f%%" % (*scale, stretch * 100))
        if stretch > MAX_STRETCH and not args.force_stretch:
            fail("needs %.0f%% uneven scaling: try --yaw, or regenerate" % (stretch * 100))
    else:
        factor = fit / max(size)
        scale = Vector((factor,) * 3)
        half = Vector((size.x, size.y, 0)) * factor * 0.5
        want_lo = Vector((-half.x, -half.y, 0))
    body.data.transform(Matrix.Translation(want_lo) @ Matrix.Diagonal((*scale, 1)) @ Matrix.Translation(-lo))
    body.name = body.data.name = kind
    shrink_textures(texture)
    if len(body.data.materials) != 1:
        fail("%d materials, expected one" % len(body.data.materials))
    body.data.materials[0].name = kind

    rel = "assets/third_party/meshy/%s/%s.glb" % (kind, kind)
    export(os.path.join(ROOT, rel), False)
    index = {}
    if os.path.exists(INDEX):
        with open(INDEX, encoding="utf-8") as f:
            index = json.load(f)
    index[kind] = {"path": "res://" + rel, "max_tris": limit, "texture": texture, "roughness": roughness}
    with open(INDEX, "w", encoding="utf-8", newline="\n") as f:
        json.dump(dict(sorted(index.items())), f, indent="\t")
        f.write("\n")
    lo, hi = bounds(body)
    log("%s: %d triangles, size %.2f x %.2f x %.2f (x, height, z)" % (kind, count, hi.x - lo.x, hi.z - lo.z, hi.y - lo.y))
    return body


def adapt_infected(kind, args):
    limit, texture, height = INFECTED[kind]
    rig = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    if rig is None:
        fail("no skeleton: rig the model first")
    skinned = [o for o in meshes() if any(m.type == "ARMATURE" for m in o.modifiers)]
    if not skinned:
        fail("no skinned mesh")
    for o in [o for o in bpy.data.objects if o != rig and o not in skinned]:
        bpy.data.objects.remove(o)   # bone-shape helpers, cameras, lights
    rig.animation_data_clear()
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    for pose in rig.pose.bones:
        pose.matrix_basis.identity()
        pose.custom_shape = None
    for bone in rig.data.bones:
        bone.name = bone.name.split(":")[-1]
    count = sum(triangles(o) for o in skinned)
    if count > limit:
        fail("%d triangles, limit %d: remesh or regenerate before rigging" % (count, limit))

    def apply_transforms():
        select([rig] + skinned, rig)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    def extent():
        p = [v for o in skinned for v in points(o)]
        return min(v.z for v in p), max(v.z for v in p)

    apply_transforms()
    low, high = extent()
    rig.scale = Vector((height / (high - low),) * 3)
    apply_transforms()
    rig.location.z -= extent()[0]
    apply_transforms()
    shrink_textures(texture)
    if kind in HAIR:
        repaint_hair(skinned[0], HAIR[kind][0] * height, HAIR[kind][1])
    for o in skinned:
        o.name = o.data.name = "Body"
        for material in o.data.materials:
            material.name = kind
    export(os.path.join(ROOT, "assets", "infected", kind, kind + ".glb"), True)
    log("%s: %d triangles, height %.2f m, bones: %s" % (kind, count, height, " ".join(b.name for b in rig.data.bones)))
    return skinned[0]


def render(kind, folder):
    """Front, side and back views, to check facing, fit and holes."""
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.render.resolution_x = scene.render.resolution_y = 600
    scene.view_settings.view_transform = "Standard"
    p = [v for o in meshes() for v in points(o)]
    lo = Vector([min(v[i] for v in p) for i in range(3)])
    hi = Vector([max(v[i] for v in p) for i in range(3)])
    middle, span = (lo + hi) * 0.5, max(hi - lo)
    camera = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = span * 1.15
    scene.collection.objects.link(camera)
    scene.camera = camera
    os.makedirs(folder, exist_ok=True)
    # The game's +z (a character's face, a prop's front) is Blender -y.
    for name, direction in (("front", Vector((0, -1, 0))), ("side", Vector((1, 0, 0))), ("top", Vector((0, -0.001, 1)))):
        camera.location = middle + direction.normalized() * span * 3
        camera.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(folder, "%s_%s.png" % (kind, name))
        bpy.ops.render.render(write_still=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("kind", choices=sorted(PROPS) + sorted(INFECTED))
    ap.add_argument("src")
    ap.add_argument("--yaw", type=float, default=0.0)
    ap.add_argument("--force-stretch", action="store_true")
    ap.add_argument("--renders")
    args = ap.parse_args(argv)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(args.src))
    (adapt_infected if args.kind in INFECTED else adapt_prop)(args.kind, args)
    if args.renders:
        render(args.kind, os.path.abspath(args.renders))


if __name__ == "__main__":
    main()
