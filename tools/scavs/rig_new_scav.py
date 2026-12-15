"""
Adapts a Mixamo-skinned human GLB to the scav rig contract, so ScavModel's procedural poses drive it.

  blender -b --factory-startup -P tools/scavs/rig_new_scav.py -- [--src <glb>] [--out <glb>]
          [--height 1.78] [--texture 1024]

Keeps the mesh, weights and PBR maps. Renames the bones, scales the body, closes the open hands into
fists, adds Head_Point and Hand_R_Point, and drops the clips that came with the file.
"""
import argparse
import importlib.util
import math
import os
import sys

import bpy
from mathutils import Quaternion, Vector

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
_spec = importlib.util.spec_from_file_location("build_scavs", os.path.join(HERE, "build_scavs.py"))
bs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bs)

# Mixamo name (without its prefix) -> contract name. "*" expands to Left/.L and Right/.R.
# The three-bone spine keeps its top bone, which rides on Chest.
NAMES = {"Hips": "Hips", "Spine": "Spine", "Spine1": "Chest", "Spine2": "UpperChest", "Neck": "Neck",
         "Head": "Head", "*Shoulder": "Shoulder", "*Arm": "UpperArm", "*ForeArm": "LowerArm", "*Hand": "Hand",
         "*UpLeg": "UpperLeg", "*Leg": "LowerLeg", "*Foot": "Foot", "*ToeBase": "Toe"}


# The hands of new_scav_1, in fractions of the hand's length (wrist 0, longest fingertip 1).
# (across the hand towards the thumb, knuckle along, fingertip along), little finger to index.
FINGERS = [(-0.28, 0.61, 0.80), (-0.17, 0.67, 0.94), (-0.05, 0.70, 1.00), (0.10, 0.70, 0.97)]
# (how far along the finger the joint is, degrees it turns).
JOINTS = [(0.0, 80.0), (0.40, 85.0), (0.72, 55.0)]
# The thumb: everything this far towards the palm and the index side, short of the knuckles.
THUMB_BASE, THUMB_TIP, THUMB_TURN = 0.34, 0.66, 40.0


def smooth(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3.0 - 2.0 * x)


def make_fists(rig, body):
    """The file has open hands and no finger bones, and a scav always holds something, so the fist is
    bent into the mesh itself."""
    for side, inward in ((".L", -1.0), (".R", 1.0)):
        wrist = rig.data.bones["Hand" + side].head_local.copy()
        along = (wrist - rig.data.bones["LowerArm" + side].head_local).normalized()
        palm = Vector((inward, 0, 0))     # palms face the thighs at rest
        palm = (palm - along * palm.dot(along)).normalized()
        wide = Vector((0, -1, 0))         # the thumb is on the front
        wide = (wide - along * wide.dot(along) - palm * wide.dot(palm)).normalized()
        curl_axis = along.cross(palm).normalized()
        group = body.vertex_groups["Hand" + side].index
        hand = [v for v in body.data.vertices if any(g.group == group and g.weight > 0.5 for g in v.groups)]
        length = max((v.co - wrist).dot(along) for v in hand)
        local = {v.index: tuple((v.co - wrist).dot(axis) / length for axis in (along, wide, palm)) for v in hand}

        def finger_at(w):
            """(knuckle, fingertip) at this far across the hand."""
            for (w0, k0, t0), (w1, k1, t1) in zip(FINGERS, FINGERS[1:]):
                if w <= w1:
                    f = min(1.0, max(0.0, (w - w0) / (w1 - w0)))
                    return k0 + (k1 - k0) * f, t0 + (t1 - t0) * f
            return FINGERS[-1][1:]

        def thumb(i):
            a, w, h = local[i]
            return w > 0.08 and h > 0.12 and a < 0.70

        # How thick the hand lies at each joint: the finger hinges on its middle.
        def hinge(a, w):
            near = [h for i, (x, y, h) in local.items() if abs(x - a) < 0.05 and abs(y - w) < 0.07 and not thumb(i)]
            return sum(near) / len(near) if near else 0.0

        hinges = {}
        for column, (w, knuckle, tip) in enumerate(FINGERS):
            for j, (at, _) in enumerate(JOINTS):
                a = knuckle + (tip - knuckle) * at
                hinges[column, j] = wrist + (along * a + wide * w + palm * hinge(a, w)) * length
        for v in hand:
            a, w, h = local[v.index]
            if thumb(v.index):
                # Swung about its base, across the front of the curled fingers.
                f = smooth((a - THUMB_BASE) / (THUMB_TIP - THUMB_BASE))
                base = wrist + (along * THUMB_BASE + wide * 0.16 + palm * 0.12) * length
                turn = Quaternion(palm, math.radians(THUMB_TURN * f * (-1.0 if palm.cross(along).dot(wide) > 0 else 1.0)))
                v.co = base + turn @ (v.co - base)
                continue
            knuckle, tip = finger_at(w)
            t = (a - knuckle) / (tip - knuckle)
            column = min(range(len(FINGERS)), key=lambda i: abs(FINGERS[i][0] - w))
            for j in reversed(range(len(JOINTS))):      # tip joint first, so the knuckle carries the rest
                at, degrees = JOINTS[j]
                f = smooth((t - at + 0.12) / 0.24)
                if f > 0.0:
                    pivot = hinges[column, j]
                    v.co = pivot + Quaternion(curl_axis, math.radians(degrees) * f) @ (v.co - pivot)


def rig_overseer_shawl(rig, body):
    """Replace limb influences on the hanging panel of the 1.86 m Overseer."""
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    for row in range(1, 4):
        for column, x in enumerate((-.12, -.30)):
            bone = bones.new(f"Shawl{row}_{column}")
            bone.parent = bones["UpperChest"]
            bone.head = (x, .18, 1.39 - .19 * row)
            bone.tail = bone.head + Vector((0, 0, -.04))
    bpy.ops.object.mode_set(mode="OBJECT")
    groups = [[body.vertex_groups["UpperChest"]] * 2]
    for row in range(1, 4):
        groups.append([body.vertex_groups.new(name=f"Shawl{row}_{c}") for c in range(2)])

    for v in body.data.vertices:
        x, back, height = body.matrix_world @ v.co
        # The source is a single welded surface. Fade across the shoulder
        # seam and the inner edge next to the pack, keeping the collar fixed.
        if height < .77:
            continue
        outer = smooth((-x - .23) / .05)
        panel = smooth((back - (.145 - outer * .07)) / .026)
        panel *= smooth((-x - .036) / .04) * smooth((1.45 - height) / .11)
        if panel <= 0:
            continue
        t = min(3., max(0., (1.39 - height) / .19))
        row = min(2, int(t))
        across = min(1., max(0., (-x - .12) / .18))
        weights = {body.vertex_groups[g.group]: g.weight * (1 - panel) for g in v.groups}
        for r, f in ((row, 1 - (t - row)), (row + 1, t - row)):
            for group, w in zip(groups[r], (1 - across, across)):
                weights[group] = weights.get(group, 0.) + panel * f * w
        for group in weights:
            group.remove([v.index])
        strongest = sorted(weights.items(), key=lambda pair: -pair[1])[:4]
        total = sum(w for _, w in strongest)
        for group, w in strongest:
            if w > 0:
                group.add([v.index], w / total, "REPLACE")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=os.path.join(ROOT, "Documentation", "development", "Scav art",
                                                  "scav_turnarounds", "bandit", "new_scav_1.glb"))
    ap.add_argument("--out", default=os.path.join(ROOT, "assets", "scavs", "new_scav_1.glb"))
    ap.add_argument("--height", type=float, default=1.78)
    ap.add_argument("--texture", type=int, default=1024)
    a = ap.parse_args(argv)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(a.src))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    body = next(o for o in bpy.data.objects if o.type == "MESH" and o.parent == rig)
    for o in [o for o in bpy.data.objects if o not in (rig, body)]:
        bpy.data.objects.remove(o)   # the importer's bone-shape sphere
    rig.animation_data_clear()
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    for pose in rig.pose.bones:
        pose.matrix_basis.identity()
        pose.custom_shape = None

    for mixamo, name in NAMES.items():
        for side, suffix in ((("Left", ".L"), ("Right", ".R")) if "*" in mixamo else (("", ""),)):
            rig.data.bones["mixamorig:" + mixamo.replace("*", side)].name = name + suffix

    def apply_transforms():
        bpy.ops.object.select_all(action="SELECT")
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    apply_transforms()
    zs = [(body.matrix_world @ v.co).z for v in body.data.vertices]
    rig.scale = Vector((a.height / (max(zs) - min(zs)),) * 3)
    apply_transforms()

    # Newer Meshy exports skin each finger separately. Keep their weights
    # and articulate them in the shared pose instead of warping the wrist.
    if not any("HandIndex" in b.name for b in rig.data.bones):
        make_fists(rig, body)
    else:
        for bone in list(rig.data.bones):
            bone.name = bone.name.removeprefix("mixamorig:")
    body.name = body.data.name = "Body"
    body.data.materials[0].name = "Overseer" if "overseer" in a.out.lower() else "NewScav"
    if body.data.materials[0].name == "Overseer":
        rig_overseer_shawl(rig, body)
    for image in bpy.data.images:
        if image.size[0] > a.texture:
            image.scale(a.texture, a.texture)
            image.pack()

    heads = {b.name: rig.matrix_world @ b.head_local for b in rig.data.bones}
    # On the face, between the eyes; and in the middle of the right palm.
    bs.marker(rig, "Head_Point", "Head", heads["Head"] + Vector((0, -0.10, 0.08)))
    forearm = heads["Hand.R"] - heads["LowerArm.R"]
    bs.marker(rig, "Hand_R_Point", "Hand.R", heads["Hand.R"] + forearm * 0.2)

    bs.export("new_scav_1", os.path.abspath(a.out))
    bs.log("height %.3f head bone %.3f chest bone %.3f" % (a.height, heads["Head"].z, heads["Chest"].z))


if __name__ == "__main__":
    main()
