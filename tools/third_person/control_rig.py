"""Build a private, editable FK/IK copy of the survivor and the baked candidate actions.
Run on Buzzcut_Rigged.blend after motions.py. No source, mesh or production library writes.
"""
from pathlib import Path
import json
import math

import bpy
from mathutils import Quaternion, Vector

out = Path(__file__).resolve().parents[2] / ".animation-local/third-person-bake"
clips = json.loads((out / "tracks.json").read_text())
scene = bpy.context.scene
arm = scene.objects["Armature"]
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
arm.animation_data_clear()
arm.animation_data_create()
bones = arm.data.bones
assert len(bones) == 52
original = {b.name: b.matrix_local.copy() for b in bones}
basis = Quaternion((1, 0, 0), math.pi / 2)
assert (basis @ Vector((0, .949, 0)) - bones["Hips"].head_local).length < .00001
bpy.ops.object.mode_set(mode="EDIT")
edit = arm.data.edit_bones
controls = arm.data.collections.new("IK targets and poles")
mounts = arm.data.collections.new("Attachment references")
limbs = []


def control(name, start, end, collection, parent=None):
    b = edit.new(name)
    b.use_deform = False
    b.head, b.tail = start, end
    b.parent = parent
    collection.assign(b)
    return b


for side in ["Left", "Right"]:
    for upper, lower, tip in [("UpLeg", "Leg", "Foot"), ("Arm", "ForeArm", "Hand")]:
        a, b, c = [edit[side + part] for part in (upper, lower, tip)]
        target = control("CTRL-" + c.name, c.head, c.tail, controls)
        target.roll = c.roll
        axis = (c.head - a.head).normalized()
        elbow = b.head - a.head
        normal = elbow - axis * elbow.dot(axis)
        if normal.length < .004:
            normal = Vector((0, -1 if tip == "Foot" else 1, 0))
        point = b.head + normal.normalized() * .36
        pole = control("POLE-" + b.name, point, point + Vector((0, 0, .093)), controls)
        plane = axis.cross(point - a.head).cross(a.y_axis).normalized()
        angle = math.atan2(a.x_axis.cross(plane).dot(a.y_axis), a.x_axis.dot(plane))
        limbs.append((b.name, c.name, target.name, pole.name, angle))
for key, name in [("Rifle", "RightHand"), ("Support", "LeftHand"), ("Pack", "Spine2"), ("Helmet", "Head")]:
    ref = edit[name]
    marker = control("Mount-" + key, ref.head, ref.head + ref.y_axis * .08, mounts, ref)
    marker.roll = ref.roll
bpy.ops.object.mode_set(mode="POSE")
pose = arm.pose.bones
digits = arm.data.collections.new("Finger FK")
for bone in bones:
    if "Hand" in bone.name and bone.name[-1].isdigit():
        digits.assign(bone)
        bone.color.palette = "THEME04"
    if bone.name.startswith(("CTRL-", "POLE-")):
        bone.color.palette = "THEME03"
assert len(digits.bones) == 30


def follow(constraint, prop, target):
    constraint.target = arm
    constraint.subtarget = target
    driver = constraint.driver_add("influence").driver
    driver.type = "AVERAGE"
    var = driver.variables.new()
    var.type = "SINGLE_PROP"
    var.targets[0].id = arm
    var.targets[0].data_path = '["' + prop + '"]'


for lower, end, target, pole, angle in limbs:
    prop = "IK_" + end
    arm[prop] = 0.0
    arm.id_properties_ui(prop).update(min=0., max=1., description="FK at zero, IK at one")
    ik = pose[lower].constraints.new("IK")
    ik.chain_count = 2
    ik.use_stretch = False
    ik.pole_target, ik.pole_subtarget = arm, pole
    ik.pole_angle = angle
    follow(ik, prop, target)
    follow(pose[end].constraints.new("COPY_ROTATION"), prop, target)
    arm[prop] = 1.0
    arm.update_tag()
    bpy.context.view_layer.update()
    error = (pose[end].head - pose[target].head).length
    print(end, "IK endpoint error (m)", error)
    assert error < .008 and ik.influence > .999
    arm[prop] = 0.0
    arm.update_tag()
bpy.context.view_layer.update()
assert all((original[name].translation - bones[name].head_local).length < 1e-6 for name in original)
assert all(not b.use_deform for b in bones if b.name not in original)

# The glTF export rotates the root to Y-up. Descendant rotations are relative to the
# same parents. Convert these into Blender's rest-relative pose channels, in FK.
scene.render.fps = 60
scene.frame_start = 1
actions = {}
for name, clip in clips.items():
    if name.startswith(("stand_", "limp_", "crouch_")) and name not in ["stand_walk", "stand_run"]:
        continue
    action = bpy.data.actions.new("Candidate-" + name)
    action.use_fake_user = True
    arm.animation_data.action = action
    actions[name] = action
    for b, rows in clip["rotation"].items():
        p = pose[b]
        p.rotation_mode = "QUATERNION"
        rest = original[b].to_quaternion()
        if p.parent:
            rest = original[p.parent.name].to_quaternion().inverted() @ rest
        for i, (x, y, z, w) in enumerate(rows):
            frame = 1 + round(clip["time"][i] * 60)
            q = Quaternion((w, x, y, z))
            if not p.parent:
                q = basis @ q
                p.location = rest.inverted() @ (basis @ Vector(clip["hips"][i]) - original[b].translation)
                p.keyframe_insert("location", frame=frame, group=b)
            p.rotation_quaternion = rest.inverted() @ q
            p.keyframe_insert("rotation_quaternion", frame=frame, group=b)
    arm.animation_data.action = None
arm.animation_data.action = actions["search_low"]
scene.frame_end = int(actions["search_low"].frame_range[1])
scene.frame_set(66)
assert (pose["Hips"].head - basis @ Vector(clips["search_low"]["hips"][65])).length < .0001
bpy.ops.object.mode_set(mode="OBJECT")
arm.show_in_front = True
print("Validated", len(original), "source bones,", len(limbs), "IK chains,", len(actions), "FK actions")
bpy.ops.wm.save_as_mainfile(filepath=str(out / "Survivor_Controls.blend"), compress=True, copy=True)
