extends Node3D
## Empty hands follow the body. Strikes and held items use camera space.

const SCENE := preload("res://assets/survivor/hands/fists.glb")
const CAMERA_POSE := Transform3D(Basis(Vector3.UP, PI), Vector3(0, -1.5313, 0.0212))
const CONTACT := 12.0 / 30.0
var rig: Skeleton3D
var clips: AnimationPlayer
var _held := false
var _lowered := false
var _body: PlayerBody
var _next_left := false
var _chains := []
var _rest: Array[Transform3D] = []

func _ready() -> void:
	name = "FirstPersonHands"
	var scene := SCENE.instantiate()
	add_child(scene)
	# Original Blender camera position and facing, converted to Godot Y-up.
	transform = CAMERA_POSE
	# Read the wrists after PlayerBody has solved both arms for this frame.
	process_priority = 1
	set_process(false)
	rig = scene.get_node("Hands/Skeleton3D")
	var mesh := rig.get_node("Arms") as MeshInstance3D
	mesh.layers = 2
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.extra_cull_margin = 2.0
	clips = scene.get_node("AnimationPlayer")
	for b in rig.get_bone_count():
		_rest.append(rig.get_bone_global_rest(b))
	for side in [".L", ".R"]:
		var up := rig.find_bone("DEF-upper_arm" + side)
		var fore := rig.find_bone("DEF-forearm" + side)
		var hand := rig.find_bone("DEF-hand" + side)
		var palm := _joint("DEF-f_middle.01" + side) - _rest[hand].origin
		var across := _joint("DEF-f_index.01" + side) - _joint("DEF-f_pinky.01" + side)
		_chains.append([up, rig.find_bone("DEF-upper_arm" + side + ".001"),
			fore, rig.find_bone("DEF-forearm" + side + ".001"), hand, _frame(palm, across).inverse()])

func _joint(bone: String) -> Vector3:
	return _rest[rig.find_bone(bone)].origin

static func _frame(palm: Vector3, across: Vector3) -> Basis:
	var y := palm.normalized()
	var x := across.slide(y).normalized()
	return Basis(x, y, x.cross(y))

func punch() -> void:
	if not is_visible_in_tree() or _held:
		return
	_lowered = false
	transform = CAMERA_POSE
	clips.play("Punch_L" if _next_left else "Punch_R", 0.04, (CONTACT - 0.1) / PlayerMelee.WINDUP)
	clips.seek(0.1)
	_next_left = not _next_left

func empty(body: PlayerBody) -> void:
	_body = body
	_held = false
	set_process(true)

func _process(_dt: float) -> void:
	if not is_visible_in_tree() or _body == null or not _body.joints.has("wrist_l") or clips.is_playing():
		return
	if not _lowered:
		_pose_fingers(0.24, 0.24)
		_lowered = true
	var points: PackedVector3Array = _body.joints.points
	var mid := (points[PlayerAnimator.ARM_L] + points[PlayerAnimator.ARM_R]) * 0.5
	# The view model stops at the shoulder. Keep its open edges behind the
	# bottom of the camera frustum, even when the player looks at their boots.
	var eye := _body.to_local(_body.player.camera.global_position)
	mid.z = maxf(mid.z, eye.z + 0.44)
	var rest_mid := (_rest[_chains[0][0]].origin + _rest[_chains[1][0]].origin) * 0.5
	var frame := Transform3D(CAMERA_POSE.basis, mid - CAMERA_POSE.basis * rest_mid)
	global_transform = _body.global_transform * frame
	var palm := _frame(Vector3(0, -1, 0.12), Vector3.BACK)
	_arm(0, frame.affine_inverse() * _body.joints.wrist_l, palm, true)
	_arm(1, frame.affine_inverse() * _body.joints.wrist_r, palm, true)

## Sample the closed hand once per pose change. Keep only the finger curl
## so the punch's shoulder movement cannot pull the arm away from its target.
func _pose_fingers(left: float, right: float) -> void:
	clips.play("Punch_R")
	clips.seek(CONTACT, true)
	clips.pause()
	for b in rig.get_bone_count():
		var bone := rig.get_bone_name(b)
		if bone.begins_with("DEF-f_") or bone.begins_with("DEF-thumb"):
			var rest := rig.get_bone_rest(b).basis.get_rotation_quaternion()
			var amount := left if bone.ends_with(".L") else right
			rig.set_bone_pose_rotation(b, rest.slerp(rig.get_bone_pose_rotation(b), amount))
		else:
			rig.reset_bone_pose(b)

func hold(pose: Transform3D, left: Vector3, right: Vector3, long: bool) -> void:
	if not _held:
		set_process(false)
		_lowered = false
		transform = CAMERA_POSE
		_pose_fingers(0.57, 0.81)
		_held = true
	var local := transform.affine_inverse() * pose
	_arm(1, local * (right + Vector3(0.043, 0.01, 0.068)),
		local.basis * _frame(Vector3(-0.2, -0.12, -1), Vector3(0, 1, -0.22)))
	var palm := Vector3(0.6, 0.18, -0.8) if long else Vector3(0.32, -0.2, -1)
	var thumb := Vector3(-0.8, 0.1, -0.6) if long else Vector3(0, 1, -0.3)
	var offset := Vector3(-0.045, -0.045, 0.06) if long else Vector3(-0.045, -0.005, 0.07)
	_arm(0, local * (left + offset), local.basis * _frame(palm, thumb))

func _place(b: int, turn: Basis, point: Vector3) -> void:
	rig.set_bone_global_pose(b, Transform3D(turn * _rest[b].basis, point))

func _arm(i: int, wrist: Vector3, palm: Basis, lowered := false) -> void:
	var chain: Array = _chains[i]
	var shoulder := _rest[chain[0]].origin
	var upper := _rest[chain[2]].origin - shoulder
	var lower := _rest[chain[4]].origin - _rest[chain[2]].origin
	var pole := Vector3(0.55 if i == 0 else -0.55, -1, -0.12)
	if lowered:
		pole = Vector3(0.35 if i == 0 else -0.35, 0, -1)
	shoulder = DPMIK.reach_point(wrist, shoulder, lower.length(), upper.length())
	var elbow := DPMIK.solve(shoulder, wrist, upper.length(), lower.length(), pole)
	var up := Basis(Quaternion(upper.normalized(), (elbow - shoulder).normalized()))
	var dir := (wrist - elbow).normalized()
	var fore := Basis(Quaternion(lower.normalized(), dir))
	var hand: Basis = palm * chain[5]
	# Spread wrist twist over the two deform bones.
	var delta := (hand * fore.inverse()).get_rotation_quaternion()
	var twist := wrapf(2.0 * atan2(Vector3(delta.x, delta.y, delta.z).dot(dir), delta.w), -PI, PI)
	_place(chain[0], up, shoulder)
	_place(chain[1], up, shoulder.lerp(elbow, 0.5))
	_place(chain[2], Basis(dir, twist * 0.3) * fore, elbow)
	_place(chain[3], Basis(dir, twist * 0.75) * fore, elbow.lerp(wrist, 0.5))
	_place(chain[4], hand, wrist)
