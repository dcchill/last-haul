"""Run Blender in background with --disable-autoexec fists_anim.blend --python this_file.
Uses the supplied package's textures directory beside source. Does not save the blend.
"""
from pathlib import Path

import bpy
from mathutils import Matrix

OUT = Path(__file__).resolve().parents[2] / "assets/survivor/hands/fists.glb"
OUT.parent.mkdir(exist_ok=True)
textures = Path(bpy.data.filepath).parents[1] / "textures"
scene = bpy.context.scene
source = bpy.data.objects["rig"]
mesh = bpy.data.objects["Arms"]
used = {mesh.vertex_groups[w.group].name for v in mesh.data.vertices for w in v.groups if w.weight}
names = [b.name for b in source.data.bones if b.name in used]
assert set(names) == used

# Replace the control rig with just the weighted joints. Rigify parents several
# finger segments to controls instead of to their deforming parent.
def parent(name):
    bone = source.data.bones[name]
    if name.startswith("DEF-palm"):
        return "DEF-hand." + name[-1]
    if name.startswith(("DEF-thumb.01", "DEF-f_")) and ".01." in name:
        return bone.parent.name.replace("ORG-", "DEF-")
    return bone.parent.name if bone.parent and bone.parent.name in used else None


parents = {n: parent(n) for n in names}
data = bpy.data.armatures.new("Hands")
rig = bpy.data.objects.new("Hands", data)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for name in names:
    src = source.data.bones[name]
    b = data.edit_bones.new(name)
    b.head, b.tail = src.head_local, src.tail_local
    b.matrix = src.matrix_local
for name, p in parents.items():
    if p:
        data.edit_bones[name].parent = data.edit_bones[p]
bpy.ops.object.mode_set(mode="OBJECT")
mesh.parent = rig
mesh.matrix_parent_inverse = Matrix.Identity(4)
mesh.modifiers["Armature"].object = rig
for group in list(mesh.vertex_groups):
    if group.name not in used:
        mesh.vertex_groups.remove(group)

mat = bpy.data.materials.new("HandsSkin")
mat.use_nodes = True
mesh.data.materials[0] = mat
nodes, links = mat.node_tree.nodes, mat.node_tree.links
shader = nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = 0.62
for filename in ("body_C.png", "body_n_normals.png"):
    node = nodes.new("ShaderNodeTexImage")
    node.image = bpy.data.images.load(str(textures / filename))
    if "normals" in filename:
        node.image.colorspace_settings.name = "Non-Color"
        normal = nodes.new("ShaderNodeNormalMap")
        links.new(node.outputs["Color"], normal.inputs["Color"])
        links.new(normal.outputs["Normal"], shader.inputs["Normal"])
    else:
        links.new(node.outputs["Color"], shader.inputs["Base Color"])

# Sample evaluated poses, including the controls' constraints. Express the
# deform bones relative to their new parents and remove the local rest pose.
rest_inv = {b.name: b.matrix_local.inverted() @ (b.parent.matrix_local if b.parent else Matrix.Identity(4))
            for b in data.bones}
rig.animation_data_create()
source.animation_data.use_nla = False
originals = list(bpy.data.actions)
for clip in ("Idle", "Walk", "Sprint_Type_1", "Punch_L", "Punch_R"):
    action = bpy.data.actions[clip]
    source.animation_data.action = action
    action.name = "source_" + clip
    baked = bpy.data.actions.new(clip)
    baked.use_fake_user = True
    rig.animation_data.action = baked
    last = {}
    for frame in range(int(action.frame_range[1]) + 1):
        scene.frame_set(frame)
        pose = {n: source.pose.bones[n].matrix.copy() for n in names}
        for name, p in parents.items():
            local = pose[p].inverted() @ pose[name] if p else pose[name]
            b = rig.pose.bones[name]
            b.matrix_basis = rest_inv[name] @ local
            if name in last:
                b.rotation_quaternion.make_compatible(last[name])
            last[name] = b.rotation_quaternion.copy()
            for prop in ("location", "rotation_quaternion", "scale"):
                b.keyframe_insert(prop, frame=frame)

rig.animation_data.action = None
for action in originals:
    bpy.data.actions.remove(action)
for b in rig.pose.bones:
    b.matrix_basis = Matrix.Identity(4)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
mesh.select_set(True)
scene.frame_set(0)
bpy.ops.export_scene.gltf(filepath=str(OUT), use_selection=True, export_format="GLB",
    export_animation_mode="ACTIONS", export_force_sampling=True, export_rest_position_armature=True,
    export_image_format="AUTO", export_cameras=False, export_lights=False)
