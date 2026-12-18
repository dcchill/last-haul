class_name ScavModel
extends Node3D
## A skinned scav from assets/scavs. Poses are procedural and all pose math is in body space
## (forward is -Z).

const PATH := "res://assets/scavs/%s.glb"
## Temporary test: every look in KINDS draws this one model (tools/scavs/rig_new_scav.py). The look
## names stay, because helmet and gear rolls are keyed by them.
const TEST_MODEL := "new_scav_1"
const KINDS: Array[String] = ["outlaw", "trader", "hunter", "militia", "bandit", "survivalist", "scavenger", "drunk"]
## Wrist to the middle of the palm, as a fraction of the forearm.
const PALM := 0.2
## Grips closer together than this are held two-handed like a pistol.
const SHORT_GUN := 0.16
## Where the trigger hand holds a long gun and a pistol, for a 1.8 m body.
const LONG_HOLD := Vector3(0.13, 1.40, -0.15)
const SHORT_HOLD := Vector3(0.05, 1.40, -0.36)
## How far the hips drop at full crouch, and the head height that drop is scaled against.
const CROUCH_DROP := 0.45
const CROUCH_HEAD := 1.55

var kind: String
var skeleton: Skeleton3D

var _to_body := Transform3D()
var _to_skel := Transform3D()
## Side ("L" or "R") to [wrist target, hand direction, elbow pole].
var _arms := {}
var _crouch := 0.0
## The held weapon (a sibling in body space) and its carry pose.
var _weapon: Node3D
var _weapon_stand := Transform3D()
var _armed_pose := false
var _grip_r := Vector3.ZERO
var _grip_l := Vector3.ZERO
var _hold_at := Vector3.ZERO
var _short_weapon := false
var _lean := Transform3D()
var _speed := 0.0
var _phase := 0.0
var _aim_direction := Vector3.ZERO
var _aim_blend := 0.0
var _reload_progress := -1.0
var _recoil := 0.0
## Optional action layer in body space, evaluated before shared IK.
var action_lean := 0.0
var action_hand := Vector3.ZERO
var action_support := Vector3.ZERO
var action_lift := 0.0
## [node, standing position] for the helmet and worn gear, which ride the body down.
var _worn: Array = []

static func kind_for(seed_value: int) -> String:
	return KINDS[posmod(seed_value, KINDS.size())]

## Builds a model, or returns null when the asset is missing or has no skeleton.
static func create(wanted: String) -> ScavModel:
	var tested := KINDS.has(wanted)
	var path := PATH % (TEST_MODEL if tested else wanted)
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var model := scene.instantiate() as Node3D
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		model.free()
		return null
	var m := ScavModel.new()
	m.name = "Scav"
	m.kind = wanted
	m.skeleton = skeletons[0]
	# glTF models face +Z and the body faces -Z.
	model.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	m.add_child(model)
	m._to_body = model.transform * InfectedSkin._relative(m.skeleton, model)
	m._to_skel = m._to_body.affine_inverse()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 1.0
		# The test model brings its own PBR maps, which the matte pass would strip.
		if Redline.OUTFITS.has(wanted):
			if mi.name.begins_with("Item_"):
				mi.free()
				continue
			if mi.name.begins_with("Under_"):
				mi.hide()
		elif not tested and wanted != "overseer":
			InfectedModels._matte(mi, "survivor")
	m._relax_targets()
	return m

## Retain the skinned clothing and the closed layers used when looting.
## Equipment shares the same removable strap and panel variants as the player.
func outfit_piece(id: String) -> Node3D:
	if not Redline.OUTFITS.has(kind):
		return null
	var piece := find_child(id, true, false) as Node3D
	var under := find_child("Under_" + id, true, false) as Node3D
	if piece is MeshInstance3D and (id == "helmet_redline" or ItemModels.has_worn_gear(id)):
		piece.free()
		if id == "helmet_redline":
			piece = ItemModels.worn_helmet(id)
			wear(piece)
		else:
			piece = ItemModels.worn_gear(id, kind != "redline_recon")
			# The utility belt rides below the last abdominal scale.
			if id == "rig_redline_heavy":
				piece.get_child(0).position.y -= .089
			wear_gear(piece)
		piece.name = id
	if piece and under:
		if ItemModels.has_worn_gear(id):
			# The GLB cuts away the torso beneath its skinned equipment. The
			# fitted pieces need that same closed shirt even before looting.
			under.show()
		else:
			piece.visibility_changed.connect(func(): under.visible = not piece.visible)
	return piece

## Bone poses set before entering the tree are not drawn, so they are applied here too.
func _ready() -> void:
	_pose()

## Places `weapon` (a sibling in body space, muzzle along -Z) and puts both hands on it.
func hold(weapon: Node3D) -> void:
	var right := weapon.get_node_or_null("GripR") as Node3D
	var left := weapon.get_node_or_null("GripL") as Node3D
	var grip_r := right.position if right != null else Vector3.ZERO
	var grip_l := left.position if left != null else grip_r
	_short_weapon = grip_r.distance_to(grip_l) < SHORT_GUN
	var carry := Basis.IDENTITY if _short_weapon else Basis(Vector3.UP, deg_to_rad(24.0))
	carry = carry * Basis(Vector3.RIGHT, deg_to_rad(-8.0 if _short_weapon else -20.0))
	_hold_at = (SHORT_HOLD if _short_weapon else LONG_HOLD) * (_rest_pos("Head").y / 1.55)
	_grip_r = grip_r
	_grip_l = grip_l
	weapon.transform = Transform3D(carry, _hold_at - carry * grip_r)
	_weapon = weapon
	_weapon_stand = weapon.transform
	_armed_pose = true
	_pose()
	_place_worn(_crouch_drop())

## Updates locomotion and action poses from the scav's current AI state.
func animate(dt: float, speed: float, aim_direction: Vector3, reload_progress := -1.0) -> void:
	_speed = speed
	_phase += dt * (9.0 if speed > 2.55 else 6.5) if speed > 0.15 else dt
	_aim_direction = aim_direction.normalized() if aim_direction.length_squared() > 0.01 else Vector3.ZERO
	_aim_blend = move_toward(_aim_blend, 1.0 if not _aim_direction.is_zero_approx() and reload_progress < 0.0 else 0.0, dt * 5.0)
	_reload_progress = reload_progress
	_recoil = maxf(0.0, _recoil - dt * 4.5)
	_pose()
	_place_worn(_crouch_drop() - _body_bob())

## Briefly kicks the weapon back after a shot.
func recoil() -> void:
	_recoil = 1.0

## Lowers the body into a crouch (0 standing, 1 fully crouched), keeping the feet planted.
func set_crouch(amount: float) -> void:
	_crouch = clampf(amount, 0.0, 1.0)
	_pose()
	_place_worn(_crouch_drop())

## Lets the arms fall to the sides, for a body on the ground.
func relax() -> void:
	action_lean = 0.0
	action_lift = 0.0
	_crouch = 0.0
	_speed = 0.0
	_phase = 0.0
	_armed_pose = false
	_aim_direction = Vector3.ZERO
	_aim_blend = 0.0
	_reload_progress = -1.0
	_recoil = 0.0
	if _weapon != null:
		_weapon.transform = _weapon_stand
	_relax_targets()
	_pose()
	_place_worn(0.0)

## Puts a helmet on the head in place of whatever hat or hood the look wears.
func wear(helmet: Node3D) -> void:
	var headgear := find_child("Headgear", true, false)
	if headgear is MeshInstance3D:
		(headgear as MeshInstance3D).visible = false
	add_child(helmet)
	helmet.position = _rest_pos("Head")
	# The helmets were authored on a head bone 1.549 m high.
	helmet.scale = Vector3.ONE * (_rest_pos("Head").y / 1.549)
	_worn.append([helmet, helmet.position])
	_place_worn(_crouch_drop())

## Puts a piece of scav gear on the chest in body space (forward is -Z).
func wear_gear(gear: Node3D) -> void:
	add_child(gear)
	gear.position = _rest_pos("Chest")
	gear.scale = Vector3.ONE * (gear.position.y / ScavGear.AUTHORED_CHEST)
	# Span the longer torso between the Redline shoulder and belt datums.
	if kind == "redline_heavy" or kind == "redline_field":
		var heavy := kind == "redline_heavy"
		gear.position.y -= .084 if heavy else .039
		gear.scale.y *= 1.24 if heavy else 1.12
	_worn.append([gear, gear.position])
	_place_worn(_crouch_drop())

## Where the palm of "L" or "R" is in body space, as posed.
func palm_position(side: String) -> Vector3:
	var wrist := _to_body * skeleton.get_bone_global_pose(skeleton.find_bone("Hand." + side))
	return wrist.origin + wrist.basis.y.normalized() * (_forearm(side) * PALM)

func _relax_targets() -> void:
	for side in ["L", "R"]:
		var out := 1.0 if side == "R" else -1.0
		var shoulder := _rest_pos("UpperArm." + side)
		var length := _rest_pos("LowerArm." + side).distance_to(shoulder) + _forearm(side)
		var wrist := shoulder + Vector3(out * 0.16, -1.0, -0.06).normalized() * length * 0.98
		_arms[side] = [wrist, Vector3(out * 0.05, -1.0, -0.05), Vector3(out * 0.3, 0.0, 1.0)]

func _reach(side: String, palm: Vector3, hand_dir: Vector3, pole: Vector3) -> void:
	var dir := hand_dir.normalized()
	_arms[side] = [palm - dir * (_forearm(side) * PALM), dir, pole]

func _pose() -> void:
	var bob := _body_bob()
	var down := Vector3(0, -_crouch_drop() + bob, 0)
	var upper_offset := down + Vector3(0, _breath(), 0)
	var lean_basis := Basis(Vector3.RIGHT, -0.16 * _aim_blend + 0.08 * _recoil - action_lean)
	var pivot := _rest_pos("Hips")
	_lean = Transform3D(lean_basis, pivot - lean_basis * pivot)
	# Drop the hips; the spine, head and arms follow, the legs are re-solved to stay planted.
	var hips := skeleton.find_bone("Hips")
	var hips_rest := skeleton.get_bone_global_rest(hips)
	skeleton.set_bone_global_pose(hips, Transform3D(hips_rest.basis, hips_rest.origin + _to_skel.basis * down))
	var chest := skeleton.find_bone("Chest")
	var chest_rest := _to_body * skeleton.get_bone_global_rest(chest)
	var chest_pose := _lean * chest_rest
	chest_pose.origin += upper_offset
	skeleton.set_bone_global_pose(chest, _to_skel * chest_pose)
	_pose_weapon(upper_offset)
	_pose_legs(down)
	for side: String in _arms:
		var target: Array = _arms[side]
		var shoulder := _lean * _rest_pos("UpperArm." + side) + upper_offset
		var upper := _rest_pos("LowerArm." + side).distance_to(_rest_pos("UpperArm." + side))
		var fore := _forearm(side)
		var wrist := DPMIK.reach_point(shoulder, target[0] + upper_offset, upper, fore)
		var elbow := DPMIK.solve(shoulder, wrist, upper, fore, target[2])
		_aim_bone("UpperArm." + side, "LowerArm." + side, shoulder, elbow - shoulder)
		_aim_bone("LowerArm." + side, "Hand." + side, elbow, wrist - elbow)
		_aim_bone("Hand." + side, "", wrist, target[1])

## Keeps the feet at their rest positions while the hips move down, knees bending forward.
func _pose_legs(down: Vector3) -> void:
	var gait := clampf(_speed / 3.1, 0.0, 1.0)
	var stride_length := lerpf(0.18, 0.27, gait)
	var lift_height := lerpf(0.10, 0.17, gait)
	for side in ["L", "R"]:
		var upper_bone := skeleton.find_bone("UpperLeg." + side)
		var lower_bone := skeleton.find_bone("LowerLeg." + side)
		var foot := skeleton.find_bone("Foot." + side)
		var foot_rest := skeleton.get_bone_global_rest(foot)
		var phase := _phase + (PI if side == "R" else 0.0)
		var stride := -sin(phase) * stride_length * gait
		var lift := maxf(0.0, cos(phase)) * lift_height * gait
		var foot_offset := Vector3(0, lift + action_lift, stride)
		if is_zero_approx(gait) and down == Vector3.ZERO and is_zero_approx(action_lift):
			skeleton.set_bone_global_pose(upper_bone, skeleton.get_bone_global_rest(upper_bone))
			skeleton.set_bone_global_pose(lower_bone, skeleton.get_bone_global_rest(lower_bone))
			skeleton.set_bone_global_pose(foot, foot_rest)
			continue
		var hip := _rest_pos("UpperLeg." + side) + down
		var knee_rest := _rest_pos("LowerLeg." + side)
		var ankle := _rest_pos("Foot." + side) + foot_offset
		var upper := knee_rest.distance_to(_rest_pos("UpperLeg." + side))
		var lower := ankle.distance_to(knee_rest)
		var knee := DPMIK.solve(hip, ankle, upper, lower, Vector3(0, 0, -1))
		_aim_bone("UpperLeg." + side, "LowerLeg." + side, hip, knee - hip)
		_aim_bone("LowerLeg." + side, "Foot." + side, knee, ankle - knee)
		foot_rest.origin += _to_skel * foot_offset
		skeleton.set_bone_global_pose(foot, foot_rest)

func _pose_weapon(upper_offset: Vector3) -> void:
	if _weapon == null or not _armed_pose:
		return
	var direction := _aim_direction if not _aim_direction.is_zero_approx() else -_weapon_stand.basis.z
	var aimed := Basis.looking_at(direction, Vector3.UP)
	var basis := _weapon_stand.basis.slerp(aimed, _aim_blend)
	var reload := sin(PI * clampf(_reload_progress, 0.0, 1.0)) if _reload_progress >= 0.0 else 0.0
	basis *= Basis(Vector3.RIGHT, 0.13 * _recoil)
	var weapon_at := _lean * _hold_at + upper_offset + Vector3(0, -0.10 * reload, 0.08 * reload + 0.12 * _recoil)
	_weapon.transform = Transform3D(basis, weapon_at - basis * _grip_r)
	var support := _weapon.transform * _grip_l + Vector3(0, -0.12 * reload, 0.12 * reload)
	if _short_weapon:
		support += basis * Vector3(-0.028, -0.038, 0.025)
	_reach("R", weapon_at - upper_offset + action_hand, basis * Vector3(-0.35, -0.2, -0.9), Vector3(0.7, -0.8, 0.4))
	_reach("L", support - upper_offset + action_support, basis * (Vector3(0.35, 0.35, -0.85) if _short_weapon else Vector3(0.65, 0.2, -0.7)),
		Vector3(-0.8, -0.8, 0.1))

func _body_bob() -> float:
	return absf(sin(_phase * 2.0)) * 0.025 * clampf(_speed / 3.1, 0.0, 1.0)

func _breath() -> float:
	return sin(_phase * 0.8) * 0.006

## How far the body has dropped for the current crouch, in body-space metres.
func _crouch_drop() -> float:
	return CROUCH_DROP * _crouch * (_rest_pos("Head").y / CROUCH_HEAD)

## Lowers the held weapon, helmet and gear by `drop`, or restores them at 0.
func _place_worn(drop: float) -> void:
	var down := Vector3(0, _breath() - drop, 0)
	for entry in _worn:
		var piece: Node3D = entry[0]
		piece.position = _lean * (entry[1] as Vector3) + down
		piece.quaternion = _lean.basis.get_rotation_quaternion()

## Swings a bone from its rest direction (towards `child`, or its own Y) onto `want`.
func _aim_bone(bone: String, child: String, at: Vector3, want: Vector3) -> void:
	var index := skeleton.find_bone(bone)
	var rest := skeleton.get_bone_global_rest(index)
	var from := _rest_pos(child) - _rest_pos(bone) if child != "" else _to_body.basis * rest.basis.y
	var swing := Basis(Quaternion(from.normalized(), want.normalized()))
	var posed := _to_body.basis.inverse() * swing * _to_body.basis * rest.basis
	skeleton.set_bone_global_pose(index, Transform3D(posed, _to_skel * at))

func _rest_pos(bone: String) -> Vector3:
	return _to_body * skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin

func _forearm(side: String) -> float:
	return _rest_pos("Hand." + side).distance_to(_rest_pos("LowerArm." + side))
