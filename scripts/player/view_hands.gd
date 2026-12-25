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
var _finger_keys := []
var _ak_held := false
const FingerPose := preload("res://scripts/player/view_fingers.gd")
var _fitted_hold := false
var _fit := {}
var _last_curl := Vector3.INF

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
	_fitted_hold = false
	_last_curl = Vector3.INF
	clips.play("Punch_R")
	clips.seek(CONTACT, true)
	clips.pause()
	var cache := _finger_keys.is_empty()
	for b in rig.get_bone_count():
		var bone := rig.get_bone_name(b)
		if bone.begins_with("DEF-f_") or bone.begins_with("DEF-thumb"):
			var rest := rig.get_bone_rest(b).basis.get_rotation_quaternion()
			if cache:
				var digit := ["DEF-thumb", "DEF-f_index", "DEF-f_middle", "DEF-f_ring", "DEF-f_pinky"].find(bone.get_slice(".", 0))
				_finger_keys.append([b, rest, rig.get_bone_pose_rotation(b), digit, bone.ends_with(".L"),
					bone, int(bone.get_slice(".", 1))-1])
			var amount := left if bone.ends_with(".L") else right
			rig.set_bone_pose_rotation(b, rest.slerp(rig.get_bone_pose_rotation(b), amount))
		else:
			rig.reset_bone_pose(b)

const AKMotion := preload("res://scripts/player/ak47_motion.gd")
const SUPPORT := [0.42, 0.51, 0.57, 0.51, 0.44]
const REACH := [0.28, 0.17, 0.21, 0.26, 0.32]
const GRASP := [0.48, 0.59, 0.64, 0.68, 0.72]
const RIGHT := [0.73, 0.24, 0.75, 0.79, 0.85]
const LEFT_PALM := Vector3(1, 0.14, -0.1)
const LEFT_ACROSS := Vector3(-0.1, 0.02, -1)
const RIGHT_PALM := Vector3(-0.2, -0.12, -1)
const RIGHT_ACROSS := Vector3(0, 1, -0.22)

# Fit each segment in model space once, preserving its authored twist.
# Cache the parent-local rotations so they follow the wrist through motion.
func _fit_digit(root: String, side: int, palm: Basis, directions: Array) -> void:
	var basis: Basis = palm * _chains[side][5]
	for i in 3:
		var b := rig.find_bone("DEF-%s.0%d.%s" % [root, i + 1, "L" if side == 0 else "R"])
		if i == 0:
			basis *= _rest[rig.get_bone_parent(b)].basis
		var rotation := rig.get_bone_pose_rotation(b)
		var axis := (basis * Basis(rotation)).y.normalized()
		var turn := Basis(Quaternion(axis, directions[i].normalized()))
		var fitted := (basis.inverse() * turn * basis * Basis(rotation)).get_rotation_quaternion()
		_fit[b] = fitted
		basis *= Basis(fitted)

func _ak_fingers(ak: AKMotion) -> void:
	var weights := Vector3(ak.release, ak.grasp, ak.contact)
	if weights == _last_curl:
		return
	_last_curl = weights
	if _fit.is_empty():
		_fit_digit("thumb", 0, _frame(LEFT_PALM, LEFT_ACROSS),
			[Vector3(0.57, 1, -0.26), Vector3(0.14, 1, -0.34), Vector3(0.06, 0.6, -1)])
		_fit_digit("f_index", 1, _frame(RIGHT_PALM, RIGHT_ACROSS),
			[Vector3(0.29, 0.62, -1), Vector3(-0.08, 0.42, -1), Vector3(-0.13, 0.12, -1)])
	for key in _finger_keys:
		var digit: int = key[3]
		var curl: float = RIGHT[digit]
		if key[4]:
			curl = lerpf(SUPPORT[digit], REACH[digit], ak.release)
			curl = lerpf(curl, GRASP[digit], ak.grasp)
			curl = lerpf(curl, SUPPORT[digit], ak.contact)
		var rest: Quaternion = key[1]
		var rotation := rest.slerp(key[2], curl)
		if _fit.has(key[0]):
			rotation = rotation.slerp(_fit[key[0]], 1.0 - ak.release if key[4] else 1.0)
		rig.set_bone_pose_rotation(key[0], rotation)

func _begin_hold() -> void:
	if not _held:
		set_process(false)
		_lowered = false
		transform = CAMERA_POSE
		_pose_fingers(0.57, 0.81)
		_held = true

## Calibrated wrist frames are relative to the assembled weapon. Arm and twist
## bones still belong to the same two-link solver as the other view poses.
func hold_at(pose: Transform3D, left: Transform3D, right: Transform3D, support_weight := 0.0) -> void:
	_begin_hold()
	_ak_held = false
	_fitted_hold = true
	var local := transform.affine_inverse() * pose
	var down := local.basis * Vector3.DOWN
	_arm(1, local * right.origin, local.basis * right.basis, false, down)
	_arm(0, local * left.origin, local.basis * left.basis, false, down, 1.0, support_weight)

func hold(pose: Transform3D, left: Vector3, right: Vector3, long: bool, ak: AKMotion = null,
		wrist := Transform3D.IDENTITY, fingers: FingerPose = null) -> void:
	if not _held:
		_begin_hold()
	elif (_ak_held and not ak) or (_fitted_hold and not fingers):
		_pose_fingers(0.57, 0.81)
	_ak_held = ak != null
	_fitted_hold = fingers != null and not ak
	if ak:
		_ak_fingers(ak)
	var local := transform.affine_inverse() * pose
	_arm(1, local * (right + Vector3(0.043, 0.01, 0.068)),
		local.basis * _frame(RIGHT_PALM, RIGHT_ACROSS))
	var palm := Vector3(0.6, 0.18, -0.8) if long else Vector3(0.32, -0.2, -1)
	var thumb := Vector3(-0.8, 0.1, -0.6) if long else Vector3(0, 1, -0.3)
	var offset := Vector3(-0.045, -0.045, 0.06) if long else Vector3(-0.045, -0.005, 0.07)
	if ak:
		wrist = ak.wrist
		var support := 1.0 - ak.release
		offset = offset.lerp(Vector3(-0.072, -0.036, 0.008), support)
		palm = palm.lerp(LEFT_PALM, support)
		thumb = thumb.lerp(LEFT_ACROSS, support)
	# Ease into the moving-grip solve without changing the resting support pose.
	var reach := 1.0 - smoothstep(0.4, 1.0, fingers.support) if _fitted_hold else 0.0
	_arm(0, local * (left + wrist * offset), local.basis * wrist.basis * _frame(palm, thumb),
		false, local.basis * Vector3.DOWN, reach)
	if _fitted_hold:
		fingers.apply(self)

func _place(b: int, turn: Basis, point: Vector3) -> void:
	rig.set_bone_global_pose(b, Transform3D(turn * _rest[b].basis, point))

## The camera rig ends at the shoulder. On long rails the reach easing
## can draw its cut edge into view. Swing the shoulder down around the
## planted wrist at constant radius before solving the elbow.
func _seat_shoulder(shoulder: Vector3, wrist: Vector3) -> Vector3:
	var half := deg_to_rad(float(Game.settings.fov) * 0.5)
	var edge := Vector3(0,cos(half),-sin(half))
	var gap := edge.dot(CAMERA_POSE * shoulder) + 0.09
	if gap <= 0.0:
		return shoulder
	var normal := CAMERA_POSE.basis.inverse() * edge
	var span := shoulder-wrist
	var radius := span.length()
	var along := span.slide(normal)
	if along.length_squared() < 0.000001:
		return shoulder
	# Ease in over the first 25 mm, leaving room for the deltoid.
	var drop := gap - 0.025 * (1.0-exp(-gap/0.025))
	var height := maxf(-radius*0.995,span.dot(normal)-drop)
	return wrist + normal*height + along.normalized()*sqrt(maxf(0,radius*radius-height*height))

func _arm(i: int, wrist: Vector3, palm: Basis, lowered := false, stock_down := Vector3.ZERO, reach := 1.0,
		support_weight := 0.0) -> void:
	var chain: Array = _chains[i]
	var shoulder := _rest[chain[0]].origin
	var upper := _rest[chain[2]].origin - shoulder
	var lower := _rest[chain[4]].origin - _rest[chain[2]].origin
	var pole := Vector3(0.55 if i == 0 else -0.55, -1, -0.12)
	# Keep the planted support elbow beneath the receiver. Blend back to the
	# original reach direction as the hand leaves the weapon for an action.
	if i == 0:
		pole = pole.lerp(Vector3(-0.2, -1.0, -0.4), support_weight)
		shoulder += Vector3.DOWN * 0.07 * support_weight
	if lowered:
		pole = Vector3(0.35 if i == 0 else -0.35, 0, -1)
	if stock_down != Vector3.ZERO and reach > 0.0:
		# Ease the shoulder forward before the elbow straightens. The wrist
		# stays locked to the contact even at full extension.
		var span := shoulder - wrist
		var soft := 0.062
		var start := upper.length() + lower.length() - 0.002 - soft
		if span.length() > start:
			var length := start + soft * (1.0 - exp((start - span.length()) / soft))
			var eased := wrist + span.normalized() * length
			if reach < 1.0:
				shoulder = DPMIK.reach_point(wrist, shoulder, lower.length(), upper.length())
			shoulder = shoulder.lerp(eased, reach)
	shoulder = DPMIK.reach_point(wrist, shoulder, lower.length(), upper.length())
	if i == 0 and stock_down != Vector3.ZERO and reach > 0.0:
		shoulder = shoulder.lerp(_seat_shoulder(shoulder,wrist),reach)
	var elbow := DPMIK.solve(shoulder, wrist, upper.length(), lower.length(), pole)
	if i == 0 and stock_down != Vector3.ZERO and reach > 0.0:
		# The magazine and handle own the hand. Bring the elbow around as
		# the angle from the forearm to the middle knuckle approaches a fold.
		var axis := (wrist - elbow).normalized()
		var bend := axis.angle_to(palm.y)
		var excess := bend - deg_to_rad(64.0)
		if excess > 0.0:
			var soft := deg_to_rad(10.0)
			var correction := excess - soft * (1.0 - exp(-excess / soft))
			elbow = wrist - axis.slerp(palm.y, reach * correction / bend) * lower.length()
			shoulder = elbow + (shoulder - elbow).normalized() * upper.length()
	if i == 1 and stock_down != Vector3.ZERO:
		# Carrying across the chest puts the butt between the shoulder and
		# wrist. Route the forearm under it, preserving both segment lengths.
		var room := (elbow - wrist).dot(stock_down)
		if room < 0.107:
			var correction := 0.077 - room if room < 0.047 else pow(0.107 - room, 2) / 0.12
			var away := elbow - wrist + stock_down * correction
			elbow = wrist + away.normalized() * lower.length()
			shoulder = elbow + (shoulder - elbow).normalized() * upper.length()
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
