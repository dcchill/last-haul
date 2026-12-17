"""Bake fists_anim.blend with the FPS ARMS RIG 1 mesh. See hands/CREDITS.md."""
import sys
from collections import defaultdict
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

OUT = Path(__file__).resolve().parents[2] / "assets/survivor/hands/fists.glb"
OUT.parent.mkdir(exist_ok=True)
package = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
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


def palm_frame(bones, prefix, side):
    def joint(name):
        return bones[prefix + name + side].head_local

    y = (joint("f_middle.01") - joint("hand")).normalized()
    z = (joint("f_index.01") - joint("f_pinky.01")).cross(y).normalized()
    return Matrix((y.cross(z), y, z)).transposed()


def fit_segments(bones, target, side):
    """Match joint positions while carrying the palm's roll along both chains."""
    palm = palm_frame(target, "DEF-", side) @ palm_frame(bones, "", side).transposed()
    segments = {}

    def segment(name, dest, roll, end=None):
        src, dst = bones[name + side], target["DEF-" + dest + side]
        delta = (target["DEF-" + end + side].head_local if end else dst.tail_local) - dst.head_local
        axis = src.tail_local - src.head_local
        turn = (roll @ axis).rotation_difference(delta).to_matrix() @ roll
        segments[src.name] = (dst.name, src.head_local, dst.head_local, axis, delta, turn)
        return turn

    lower = segment("forearm", "forearm", palm, "hand")
    segment("upper_arm", "upper_arm", lower, "forearm")
    for name in ("clavicle", "deltoid"):
        segments[name + side] = segments["upper_arm" + side]
    # The source hand bone extends beyond the knuckles. Use the palm length instead.
    wrist = bones["hand" + side].head_local
    dest = target["DEF-hand" + side].head_local
    segments["hand" + side] = ("DEF-hand" + side, wrist, dest,
        bones["f_middle.01" + side].head_local - wrist,
        target["DEF-f_middle.01" + side].head_local - dest, palm)
    for i, digit in enumerate(("index", "middle", "ring", "pinky"), 1):
        segment("palm_" + digit, f"palm.0{i}", palm)
    for digit in ("f_index", "f_middle", "f_ring", "f_pinky", "thumb"):
        roll = palm
        for i in range(1, 4):
            name = f"{digit}.0{i}"
            roll = segment(name, name, roll)
    return segments


def bind_arms(obj, target):
    bones = obj.modifiers["Armature"].object.data.bones
    segments = {}
    for side in (".L", ".R"):
        segments.update(fit_segments(bones, target, side))
    verts = obj.data.vertices
    weights = [[(obj.vertex_groups[g.group].name, g.weight) for g in v.groups if g.weight]
               for v in verts]
    # Four unbound vertices in the supplied mesh would otherwise stay behind.
    for v in verts:
        if not weights[v.index]:
            nearest = min((u for u in verts if weights[u.index]), key=lambda u: (u.co - v.co).length_squared)
            weights[v.index] = weights[nearest.index]

    obj.vertex_groups.clear()
    groups = {b.name: obj.vertex_groups.new(name=b.name) for b in target}
    for v, influences in zip(verts, weights):
        position = Vector()
        mapped = defaultdict(float)
        total = sum(weight for _, weight in influences)
        for group, weight in influences:
            name, start, dest, axis, delta, turn = segments[group]
            offset = v.co - start
            t = offset.dot(axis) / axis.length_squared
            # Fit length independently of girth, including the short distal joints.
            radius = turn @ (offset - t * axis) * 0.09
            if name.startswith("DEF-upper_arm"):
                # The cut edge sits below the shoulder. Extend that end behind
                # the camera frustum without moving the elbow or hand.
                t -= 0.40 * min(1.0, max(0.0, (0.55 - t) / 0.35))
            position += (dest + t * delta + radius) * (weight / total)
            if name.startswith(("DEF-upper_arm", "DEF-forearm")):
                twist = min(1.0, max(0.0, 2 * t - 0.5))
                mapped[name + ".001"] += weight * twist
                weight *= 1 - twist
            mapped[name] += weight
        v.co = position
        keep = sorted(mapped.items(), key=lambda pair: -pair[1])[:4]
        total = sum(w for _, w in keep)
        for name, weight in keep:
            if weight:
                groups[name].add([v.index], weight / total, "REPLACE")
    obj.data.update()


# Keep the original hierarchy, bind pose and actions used by ViewHands.
mesh.name = "SourceArms"
with bpy.data.libraries.load(str(package / "FPS ARMS RIG 1.blend")) as (_, loaded):
    loaded.objects = ["caucasian_male_1:Body"]
mesh = loaded.objects[0]
scene.collection.objects.link(mesh)
mesh.name = "Arms"
bind_arms(mesh, data.bones)
mesh.parent = rig
mesh.matrix_parent_inverse = Matrix.Identity(4)
mesh.matrix_basis = Matrix.Identity(4)
mesh.modifiers["Armature"].object = rig

mat = bpy.data.materials.new("HandsSkin")
mat.use_nodes = True
mesh.data.materials[0] = mat
nodes, links = mat.node_tree.nodes, mat.node_tree.links
shader = nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = 0.62
node = nodes.new("ShaderNodeTexImage")
node.image = bpy.data.images.load(str(package / "new_diff.png"))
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
