"""Bake the recorded Godot poses onto a fresh copy of the project's hand rig."""
from pathlib import Path
import sys
import json
import math
import bpy
from mathutils import Matrix

folder = Path(sys.argv[sys.argv.index("--")+1]).resolve()
capture = json.loads((folder/"poses.json").read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = capture.get("fps",30)
for clip in capture.get("takes",[]):
    scene.timeline_markers.new(clip["name"],frame=clip["start"])
scene.frame_start = 0
scene.frame_end = len(capture["frames"]) - 1
scene.render.resolution_x = 960
scene.render.resolution_y = 540
scene.render.resolution_percentage = 100
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 4
C = Matrix.Rotation(math.pi/2,4,'X')

def convert(data):
    return Matrix([data[i:i+3]+[int(i==9)] for i in range(0,12,3)]).transposed()

bpy.ops.import_scene.gltf(filepath=str(Path("assets/survivor/hands/fists.glb").resolve()))
rig = next(o for o in scene.objects if o.type=="ARMATURE")
rig.animation_data_clear()
for action in list(bpy.data.actions):
    bpy.data.actions.remove(action)
for obj in scene.objects:
    obj.animation_data_clear()
rig.matrix_world = Matrix.Identity(4)
bones = list(rig.pose.bones)
offsets = {b.name:convert(capture["rest"][b.name]).inverted() @ C.inverted() @ b.bone.matrix_local for b in bones}
before = set(scene.objects)
prop_file = Path(sys.argv[sys.argv.index("--")+2]) if len(sys.argv)>sys.argv.index("--")+2 else folder/"prop.glb"
bpy.ops.import_scene.gltf(filepath=str(prop_file.resolve(strict=True)))
root = bpy.data.objects.new("Inspection",None)
scene.collection.objects.link(root)
for obj in set(scene.objects)-before-{root}:
    if obj.parent is None:
        obj.parent = root
previous = {}

def key(obj,mat,frame):
    pos,q,scale = mat.decompose()
    if obj.name in previous and previous[obj.name].dot(q) < 0:
        q.negate()
    previous[obj.name] = q.copy()
    obj.rotation_mode = "QUATERNION"
    obj.location,obj.rotation_quaternion,obj.scale = pos,q,scale
    for field in ("location","rotation_quaternion","scale"):
        obj.keyframe_insert(field,frame=frame)

for i,(prop,pose) in enumerate(capture["frames"]):
    key(root,C@convert(prop)@C.inverted(),i)
    matrices = {name:C@convert(pose[name])@offsets[name] for name in offsets}
    for b in bones:
        parent = b.parent
        local = b.bone.matrix_local.inverted()
        if parent:
            local = local @ parent.bone.matrix_local @ matrices[parent.name].inverted()
        key(b,local@matrices[b.name],i)
title = "M4 variants" if capture.get("takes") else "Inspection"
rig.animation_data.action.name = title+" IK"
root.animation_data.action.name = title+" motion"
bpy.ops.object.camera_add(location=(0,0,0),rotation=(math.pi/2,0,0))
scene.camera = bpy.context.object
scene.camera.data.sensor_fit = 'VERTICAL'
scene.camera.data.lens = scene.camera.data.sensor_height/(2*math.tan(math.radians(40)))
scene.camera.data.clip_start = .015
scene.world = bpy.data.worlds.new("Sky")
scene.world.color = (.54,.65,.77)
bpy.ops.object.light_add(type="SUN",rotation=(.65,0,.6))
bpy.context.object.data.energy = 1.6
max_error = 0
for i in range(len(capture["frames"])):
    scene.frame_set(i)
    for b in bones:
        expected = C @ convert(capture["frames"][i][1][b.name]) @ offsets[b.name]
        max_error = max(max_error,(b.matrix.translation-expected.translation).length)
print("Baked bones",len(bones),"max position residual",max_error)
if max_error > .001:
    raise ValueError("Rig bake differs from the solved poses")
scene.frame_set(19)
filename = "variants.blend" if capture.get("takes") else "inspection.blend"
bpy.ops.wm.save_as_mainfile(filepath=str(folder/filename))
