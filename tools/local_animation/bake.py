"""Blender background bake for front-facing, planar arm motion."""
import json
import math
import sys
from pathlib import Path
import bpy
from mathutils import Quaternion, Vector

out, mode, side = sys.argv[sys.argv.index("--") + 1:]
out = Path(out)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(Path("assets/survivor/buzzcut.glb").resolve()))
rig = bpy.data.objects["Armature"]
scene = bpy.context.scene
scene.render.fps = 24
arm = rig.pose.bones[side + "Arm"]
fore = rig.pose.bones[side + "ForeArm"]
hand = rig.pose.bones[side + "Hand"]
assert fore.parent == arm and hand.parent == fore and len(rig.pose.bones) == 52
sign = 1 if side == "Left" else -1

def heading(v):
    return math.atan2(sign * v.x, -v.z)

rest = heading(fore.head - arm.head), heading(hand.head - fore.head)
if mode == "reference":
    # Smooth original lateral reach, asymmetric lift and return.
    samples = []
    for i in range(37):
        t = min(i / 16, (36 - i) / 20)
        reach = t*t*(3 - 2*t)
        samples.append([i/24, math.radians(58)*reach, math.radians(9)*reach])
else:
    samples = json.loads((out / "solved.json").read_text())
scene.frame_start = 0
scene.frame_end = len(samples)-1
for i, (time, upper, lower) in enumerate(samples):
    for bone, angle in ((arm, upper), (fore, lower)):
        axis = bone.bone.matrix_local.to_3x3().inverted() @ Vector((0, -sign, 0))
        bone.rotation_mode = "QUATERNION"
        bone.rotation_quaternion = Quaternion(axis, angle)
        bone.keyframe_insert("rotation_quaternion", frame=i)
rig.animation_data.action.name = mode
scene.frame_set(0)
(out / "rest.json").write_text(json.dumps(rest))
bpy.ops.wm.save_as_mainfile(filepath=str(out / (mode + ".blend")))
bpy.ops.export_scene.gltf(filepath=str(out / (mode + ".glb")), export_format="GLB",
                          export_animation_mode="ACTIONS", export_anim_single_armature=True,
                          export_frame_range=True, export_force_sampling=True)
