class_name SurvivorModel
extends Node3D
## Single textured survivor. DPM joints are in body space with -Z forward.
const BODY_PATH := "res://assets/survivor/buzzcut.glb"
# Local X flexion at each finger joint in radians. The thumb opposes the fingers.
const FLEX := {
	"Thumb": [0.43, 0.52, 0.6],
	"Index": [1.28, 1.35, 0.75],
	"Middle": [1.32, 1.4, 0.85],
	"Ring": [1.35, 1.45, 0.9],
	"Pinky": [1.38, 1.45, 0.95],
}
## The view rig supplies arms and hands. Exclude the head and neck around the eye.
const VIEW_BONES := ["Hips", "Spine", "Spine1", "Spine2", "Shoulder", "UpLeg", "Leg", "Foot", "ToeBase", "Toe_End"]

var rig := preload("res://scripts/human/rig.gd").new()
var skeleton: Skeleton3D
var body_mesh: MeshInstance3D
var lower_mesh: MeshInstance3D
var _view_rig: Skeleton3D
var _view_offsets := PackedVector3Array()
var _view_weight := PackedFloat32Array()
var look: Dictionary

var _fingers := {}
var _to_body := Transform3D()
var _to_skel := Transform3D()
var _r := Basis()
var _r_inv := Basis()
var _order: PackedInt32Array = []
var _rest_local: Array[Transform3D] = []
var _rest_basis: Array[Basis] = []
var _global: Array[Transform3D] = []
var _bone := {}
## Skeleton bone -> index in PlayerAnimator.BONES.
var _solved := {}
var _rest_frame := {}
var _spine_t := {}
var _hips_offset := Vector3.ZERO
var _neck_offset := Vector3.ZERO
var _head_offset := Vector3.ZERO
var _shoulder_offset := {}
var _upper_len := 0.3
var _fore_len := 0.27
var _thigh_len := 0.36
var _shin_len := 0.28
var _sides := {}

## All saved appearances use the same mesh without rewriting older profiles.
static func create(_wanted: Variant) -> SurvivorModel:
	if not ResourceLoader.exists(BODY_PATH):
		return null
	var body_scene := load(BODY_PATH) as PackedScene
	if body_scene == null:
		return null
	var m := SurvivorModel.new()
	m.name = "Survivor"
	m.look = SurvivorLook.default_look()
	if not m._assemble(body_scene.instantiate()):
		m.free()
		return null
	return m

## Bone poses set before entering the tree are not drawn, so the rest pose is applied again here.
func _ready() -> void:
	apply(stand_joints())

func _assemble(model: Node3D) -> bool:
	add_child(model)
	var skels := model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return false
	skeleton = skels[0]
	for req in InfectedSkin.REQUIRED:
		if skeleton.find_bone(req) < 0:
			push_warning("SurvivorModel: %s has no bone %s" % [look.outfit, req])
			return false
	# glTF models face +Z and the body faces -Z. The models are authored at 1.8 m.
	var skel_in_model := InfectedSkin._relative(skeleton, model)
	model.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_to_body = model.transform * skel_in_model
	if not rig.bind(skeleton,_to_body):
		return false
	_to_skel = _to_body.affine_inverse()
	_r = _to_body.basis.orthonormalized()
	_r_inv = _r.inverse()
	_read_rest()
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 2.0
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if mi.skin != null or mi.get_parent() is Skeleton3D:
			body_mesh = mi
	if body_mesh == null:
		return false
	# Keep the authored roughness variation, with softer skin highlights in daylight.
	var material := body_mesh.mesh.surface_get_material(0) as StandardMaterial3D
	if material:
		material.metallic_specular = 0.26
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	apply(stand_joints())
	return true

func _read_rest() -> void:
	var count := skeleton.get_bone_count()
	_global.resize(count)
	var depth := func(b: int) -> int:
		var d := 0
		while skeleton.get_bone_parent(b) >= 0:
			b = skeleton.get_bone_parent(b)
			d += 1
		return d
	var all: Array = range(count)
	all.sort_custom(func(a, b): return depth.call(a) < depth.call(b))
	_order = PackedInt32Array(all)
	for b in count:
		_rest_local.append(skeleton.get_bone_rest(b))
		_rest_basis.append(skeleton.get_bone_global_rest(b).basis.orthonormalized())
	var left_is_neg := _rest_pos("LeftArm").x < 0.0
	_sides = {"l": "Left" if left_is_neg else "Right", "r": "Right" if left_is_neg else "Left"}
	for n in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"]:
		_bone[n] = skeleton.find_bone(n)
	for s in _sides:
		for n in ["Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot"]:
			_bone[n + "_" + s] = skeleton.find_bone(String(_sides[s]) + n)
		var finger_index := 0
		for digit in FLEX:
			for segment in 3:
				var b := skeleton.find_bone(_sides[s] + "Hand" + digit + str(segment + 1))
				_fingers[b] = ["curl_" + s, FLEX[digit][segment], 0 if s == "l" else 1, finger_index]
				finger_index += 1
		# The source has sloping arms in an A pose.
		var arm := _limb_dir("Arm", "ForeArm", s)
		var fore := _limb_dir("ForeArm", "Hand", s)
		_rest_frame["Arm_" + s] = _frame(arm, arm.cross(Vector3.FORWARD))
		_rest_frame["ForeArm_" + s] = _frame(fore, fore.cross(Vector3.FORWARD))
		_rest_frame["UpLeg_" + s] = _frame(_limb_dir("UpLeg", "Leg", s), Vector3.LEFT)
		_rest_frame["Leg_" + s] = _frame(_limb_dir("Leg", "Foot", s), Vector3.LEFT)
	var hips := _rest_pos("Hips")
	var neck := _rest_pos("Neck")
	for n in ["Spine", "Spine1", "Spine2"]:
		_spine_t[n] = clampf((_rest_pos(n).y - hips.y) / maxf(neck.y - hips.y, 0.01), 0.0, 1.0)
	_hips_offset = hips - (_rest_pos("LeftUpLeg") + _rest_pos("RightUpLeg")) * 0.5
	# The torso and arms keep the model's own lengths, so clothing is not squashed.
	_neck_offset = neck - hips
	_head_offset = _rest_pos("Head") - neck
	for s in _sides:
		var pre: String = _sides[s]
		_shoulder_offset[s] = _rest_pos(pre + "Arm") - _rest_pos("Spine2")
		_upper_len = _rest_pos(pre + "Arm").distance_to(_rest_pos(pre + "ForeArm"))
		_fore_len = _rest_pos(pre + "ForeArm").distance_to(_rest_pos(pre + "Hand"))
		_thigh_len = _rest_pos(pre + "UpLeg").distance_to(_rest_pos(pre + "Leg"))
		_shin_len = _rest_pos(pre + "Leg").distance_to(_rest_pos(pre + "Foot"))

func _rest_pos(bone: String) -> Vector3:
	return _to_body * skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin

func _limb_dir(a: String, b: String, s: String) -> Vector3:
	var pre: String = _sides[s]
	return (_rest_pos(pre + b) - _rest_pos(pre + a)).normalized()

static func _frame(dir: Vector3, hinge: Vector3) -> Basis:
	var y := dir.normalized()
	var x := hinge - y * hinge.dot(y)
	if x.length_squared() < 0.000001:
		x = y.cross(Vector3.BACK)
	x = x.normalized()
	return Basis(x, y, x.cross(y))

## A torso and complete legs sharing the body's animation and skin.
func _build_view_body() -> void:
	var mesh := body_mesh.mesh
	var skin := body_mesh.skin
	if mesh == null or skin == null:
		return
	var bindings := {}
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0:
			bone = skeleton.find_bone(skin.get_bind_name(i))
		if bone >= 0:
			var part := String(skeleton.get_bone_name(bone)).trim_prefix("Left").trim_prefix("Right")
			if part in VIEW_BONES:
				bindings[i] = true
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		if arrays.size() < Mesh.ARRAY_MAX:  # headless servers keep no mesh data
			continue
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if count == 0 or bones.is_empty():
			continue
		var per := bones.size() / count
		var included := PackedByteArray()
		included.resize(count)
		for v in count:
			var best := -1
			var top := -1.0
			for k in per:
				if weights[v * per + k] > top:
					top = weights[v * per + k]
					best = bones[v * per + k]
			included[v] = 1 if bindings.has(best) else 0
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if index.is_empty():
			index.resize(count)
			for v in count:
				index[v] = v
		var kept := PackedInt32Array()
		for t in range(0, index.size(), 3):
			# Keep complete triangles at the collar and shoulder seams.
			if included[index[t]] or included[index[t + 1]] or included[index[t + 2]]:
				kept.append_array([index[t], index[t + 1], index[t + 2]])
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		out.surface_set_material(out.get_surface_count() - 1, body_mesh.get_active_material(s))
	if out.get_surface_count() == 0:
		return
	# A camera at the centre of the capsule would look down inside the collar.
	# Give only the local view a rearward offset, fading to zero at the knees.
	_view_rig = Skeleton3D.new()
	_view_rig.name = "ViewBodyRig"
	_view_offsets.resize(skeleton.get_bone_count())
	for b in skeleton.get_bone_count():
		var bn := skeleton.get_bone_name(b)
		_view_rig.add_bone(bn)
		var height := _rest_pos(bn).y
		_view_weight.append(smoothstep(0.55, 1.52, height))
	for b in _order:
		_view_rig.set_bone_parent(b, skeleton.get_bone_parent(b))
		_view_rig.set_bone_rest(b, _rest_local[b])
	_view_rig.reset_bone_poses()
	skeleton.add_child(_view_rig)
	lower_mesh = MeshInstance3D.new()
	lower_mesh.name = "LowerBody"
	lower_mesh.visible = false
	lower_mesh.mesh = out
	lower_mesh.skin = skin
	lower_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower_mesh.extra_cull_margin = 2.0
	lower_mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view_rig.add_child(lower_mesh)
	lower_mesh.skeleton = lower_mesh.get_path_to(_view_rig)

## The full body stays on the world layer for other cameras and shadows.
func set_view_layers(upper_layer: int) -> void:
	# The creator only needs the complete mesh. Defer the vertex scan until gameplay.
	if lower_mesh == null:
		_build_view_body()
	body_mesh.layers = upper_layer
	if lower_mesh != null:
		# Only the first-person camera draws this copy, so third person never shows it twice.
		lower_mesh.layers = PlayerBody.FP_ONLY_LAYER
		lower_mesh.visible = true

## Poses the skeleton from solved joints in body space.
func apply(j: Dictionary) -> void:
	if j.has("turns"):
		_apply_bones(j)
		return
	var torso: Basis = j.torso
	var head_b: Basis = j.head_basis
	var hips_b: Basis = j.get("pelvis_basis", Basis.IDENTITY.slerp(torso, 0.5))
	var hips_pos: Vector3 = (j.pelvis as Vector3) + hips_b * _hips_offset
	var neck_pos: Vector3 = hips_pos + torso * _neck_offset
	var neck_b: Basis = torso.slerp(head_b, 0.4)
	var head_pos: Vector3 = neck_pos + neck_b * _head_offset
	var chest_pos: Vector3 = hips_pos.lerp(neck_pos, _spine_t.Spine2)
	var want := {}
	want[_bone.Hips] = [hips_b, hips_pos]
	want[_bone.Spine] = [hips_b.slerp(torso, 0.35), hips_pos.lerp(neck_pos, _spine_t.Spine)]
	want[_bone.Spine1] = [hips_b.slerp(torso, 0.7), hips_pos.lerp(neck_pos, _spine_t.Spine1)]
	want[_bone.Spine2] = [torso, chest_pos]
	want[_bone.Neck] = [neck_b, neck_pos]
	want[_bone.Head] = [head_b, head_pos]
	for s in ["l", "r"]:
		# Same hand target and elbow direction as the solver, from the model's own shoulder.
		var sh: Vector3 = chest_pos + torso * (_shoulder_offset[s] as Vector3)
		var pole: Vector3 = (j["elbow_" + s] as Vector3) - (j["shoulder_" + s] as Vector3)
		var wr: Vector3 = DPMIK.reach_point(sh, j["wrist_" + s], _upper_len, _fore_len)
		var el: Vector3 = DPMIK.solve(sh, wr, _upper_len, _fore_len, pole)
		var arm_hinge := (el - sh).normalized().cross((wr - el).normalized()) + torso.x * 0.08
		var upper := _frame(el - sh, arm_hinge) * (_rest_frame["Arm_" + s] as Basis).inverse()
		var fore := _frame(wr - el, arm_hinge) * (_rest_frame["ForeArm_" + s] as Basis).inverse()
		want[_bone["Arm_" + s]] = [upper, sh]
		want[_bone["ForeArm_" + s]] = [fore, el]
		want[_bone["Hand_" + s]] = [fore, wr]
		var hp: Vector3 = j["hip_" + s]
		var knee_pole: Vector3 = (j["knee_" + s] as Vector3) - (j["hip_" + s] as Vector3)
		var an: Vector3 = DPMIK.reach_point(hp, j["ankle_" + s], _thigh_len, _shin_len)
		var kn: Vector3 = DPMIK.solve(hp, an, _thigh_len, _shin_len, knee_pole)
		var leg_hinge := (kn - hp).normalized().cross((an - kn).normalized()) - hips_b.x * 0.08
		want[_bone["UpLeg_" + s]] = [_frame(kn - hp, leg_hinge) * (_rest_frame["UpLeg_" + s] as Basis).inverse(), hp]
		want[_bone["Leg_" + s]] = [_frame(an - kn, leg_hinge) * (_rest_frame["Leg_" + s] as Basis).inverse(), kn]
		want[_bone["Foot_" + s]] = [j.get("foot_basis_" + s, Basis.IDENTITY), an]
	# Independent curls are optional, from an open hand (0) to closed (1).
	var curl := 0.66 if j.has("grip") else 0.14
	for b in _order:
		var parent := skeleton.get_bone_parent(b)
		var pg: Transform3D = _global[parent] if parent >= 0 else Transform3D()
		var g: Transform3D
		if want.has(b):
			var delta: Basis = want[b][0]
			g = Transform3D(_r_inv * delta * _r * _rest_basis[b], _to_skel * (want[b][1] as Vector3))
		else:
			g = pg * _rest_local[b]
			if _fingers.has(b):
				var finger: Array = _fingers[b]
				var angle := clampf(j.get(finger[0], curl), 0.0, 1.0) * float(finger[1])
				g.basis *= Basis(Vector3.RIGHT, angle)
		_global[b] = g
		var local := pg.affine_inverse() * g
		skeleton.set_bone_pose_position(b, local.origin)
		skeleton.set_bone_pose_rotation(b, local.basis.orthonormalized().get_rotation_quaternion())

## Writes a pose solved bone by bone, as PlayerBody supplies it. Only the fingers are added here.
func _apply_bones(j: Dictionary) -> void:
	if _solved.is_empty():
		for b: String in PlayerAnimator.BONES:
			_solved[skeleton.find_bone(b)] = _solved.size()
	var turns: Array[Basis] = j.turns
	var hands = j.get("grip_hands") if j.has("grip") else null
	var points: PackedVector3Array = j.points
	var look_down := 0.0
	if _view_rig != null and j.has("grip"):
		# Make room for the camera-relative forearms at steep downward pitches.
		look_down = smoothstep(0.55, 0.95, (j.head_basis as Basis).z.y)
	var setback := maxf(0.0, 0.38 - points[PlayerAnimator.SPINE2].z)
	var view_shift := _r_inv * Vector3(0, -0.21 * look_down, setback + 0.42 * look_down)
	for b in _order:
		var parent := skeleton.get_bone_parent(b)
		var pg: Transform3D = _global[parent] if parent >= 0 else Transform3D()
		var g: Transform3D
		if _solved.has(b):
			var i: int = _solved[b]
			var rotation := turns[i]
			# Some retargeted leg channels roll half a turn relative to the
			# boot. Swing the boot frame onto the solved segment for skinning
			# only. Contact points, leg lengths and the animation stay intact.
			if i in [PlayerAnimator.THIGH_L,PlayerAnimator.SHIN_L,PlayerAnimator.THIGH_R,PlayerAnimator.SHIN_R]:
				var foot := PlayerAnimator.FOOT_L if i < PlayerAnimator.FOOT_L else PlayerAnimator.FOOT_R
				var bind := _rest_pos(PlayerAnimator.BONES[i+1]) - _rest_pos(PlayerAnimator.BONES[i])
				var direction := (points[i+1]-points[i]).normalized()
				var frame := turns[foot]
				if direction.length_squared() > .99 and rotation.x.dot(frame.x) < -.7:
					rotation = Basis(Quaternion((frame * bind).normalized(),direction)) * frame
			g = Transform3D(_r_inv * rotation * _r * _rest_basis[b], _to_skel * points[i])
			var local := pg.affine_inverse() * g
			skeleton.set_bone_pose_position(b, local.origin)
			skeleton.set_bone_pose_rotation(b, local.basis.orthonormalized().get_rotation_quaternion())
			if _view_rig != null:
				var offset := view_shift * _view_weight[b]
				var parent_offset := _view_offsets[parent] if parent >= 0 else Vector3.ZERO
				_view_offsets[b] = offset
				local.origin += pg.basis.inverse() * (offset - parent_offset)
				_view_rig.set_bone_pose(b, local)
		else:
			g = pg * _rest_local[b]
			if _fingers.has(b):
				var finger: Array = _fingers[b]
				var curl := clampf(j.get(finger[0], 0.2), 0.0, 1.0)
				var turn := Quaternion(Vector3.RIGHT,curl * float(finger[1]))
				if hands:
					var side: int = finger[2]
					turn = turn.slerp(hands.body_digit(side, finger[3], finger[1]),j.finger_weight[side])
				g.basis *= Basis(turn)
				skeleton.set_bone_pose_rotation(b, (pg.basis.inverse() * g.basis).orthonormalized().get_rotation_quaternion())
		_global[b] = g

## This model's bone lengths, which PlayerBody solves its pose with.
func proportions() -> Dictionary:
	var hip_l := _rest_pos(String(_sides.l) + "UpLeg")
	var hip_r := _rest_pos(String(_sides.r) + "UpLeg")
	var neck := _rest_pos("Neck")
	var shoulder := _rest_pos(String(_sides.r) + "Arm")
	return {"thigh": _thigh_len, "shin": _shin_len, "ankle": _rest_pos(String(_sides.r) + "Foot").y,
		"upper_arm": _upper_len, "forearm": _fore_len, "spine": neck.y - (hip_l.y + hip_r.y) * 0.5,
		"neck": _head_offset.y, "hip_w": absf(hip_r.x - hip_l.x) * 0.5, "shoulder_w": absf(shoulder.x),
		"shoulder_drop": neck.y - shoulder.y}

## A relaxed standing pose for previews, measured from this model's own skeleton.
func stand_joints() -> Dictionary:
	var hip_l := _rest_pos(String(_sides.l) + "UpLeg")
	var hip_r := _rest_pos(String(_sides.r) + "UpLeg")
	var mid := (hip_l + hip_r) * 0.5
	# Slightly soft knees, so the figure stands instead of locking out.
	var pelvis := Vector3(0.0, PlayerBody.ANKLE + (_thigh_len + _shin_len) * 0.985, mid.z)
	var hips := pelvis + _hips_offset
	var neck := hips + _neck_offset
	var chest := hips.lerp(neck, _spine_t.Spine2)
	var j := {"pelvis": pelvis, "neck": neck, "head": neck + _head_offset,
		"torso": Basis.IDENTITY, "head_basis": Basis.IDENTITY}
	for s in ["l", "r"]:
		var side := -1.0 if s == "l" else 1.0
		var hip := pelvis + Vector3(side * absf(hip_r.x - hip_l.x) * 0.5, 0.0, 0.0)
		var ankle := Vector3(side * (absf(hip.x) + 0.015), PlayerBody.ANKLE, pelvis.z)
		j["hip_" + s] = hip
		j["knee_" + s] = hip.lerp(ankle, 0.5) + Vector3(0, 0, -0.05)
		j["ankle_" + s] = ankle
		var sh: Vector3 = chest + (_shoulder_offset[s] as Vector3)
		var reach := (_upper_len + _fore_len) * 0.97
		j["shoulder_" + s] = sh
		j["elbow_" + s] = sh + Vector3(side * 0.03, -_upper_len, 0.02)
		j["wrist_" + s] = sh + Vector3(side * 0.07, -reach, -0.13)
	return j
