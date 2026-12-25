extends RefCounted
## Weapon-local wrist frames and digit weights. These own no gameplay state.
const Grips := preload("res://scripts/player/weapon_grips.gd")
const Fingers := preload("res://scripts/player/view_fingers.gd")
const Resolver := preload("res://scripts/player/grip_resolver.gd")
const Channel := preload("res://scripts/player/animation_ik_bridge.gd")
const ClipIK := preload("res://scripts/player/clip_hand_ik.gd")
var clip: ClipIK
## Optional full digit tracks, in the same rest frames as the grip library.
var authored: Array[Resolver.Pose] = []
var body_on_support := false
const M4Motion := preload("res://scripts/player/m4_motion.gd")
var profile: Resolver
var channels: Array[Channel] = [Channel.new(), Channel.new()]
var _m4: M4Motion
var _m4_active := false
var pouch_exchange := false
var pouch_magazine := false
var support: Transform3D
var firing: Transform3D
var load_grip: Resolver.Pose
var seat_grip: Resolver.Pose
var seating := 0.0
var _retarget_load := false
var carry: Transform3D:
	get:
		if seating > 0.0:
			var frame := load_grip.wrist.interpolate_with(seat_grip.wrist, seating)
			# Follow the front edge around the corner of the base plate.
			frame.origin.z -= 0.004 * 4.0 * seating * (1.0 - seating)
			return frame
		return load_grip.wrist if load_grip else Transform3D.IDENTITY
var handle: Transform3D
var reload_handle: Transform3D
var top_grip: Resolver.Pose
var handle_phase := 0.0
var left: Transform3D
var right: Transform3D
var _action_left: Transform3D
var _action_right: Transform3D
var _composed := false
var hold := 1.0
var grasp := 0.0
var pinch := 0.0
var lift := 0.0
var hook := 0.0
var slide_ready := 0.0
var slide_press := 0.0
var trigger := 0.0
var _poses: Dictionary

static func _frame(row: Array, anchor: Vector3) -> Transform3D:
	return Transform3D(Basis(row[1].normalized()), anchor + row[0])

func _init(item: ItemStack, model: Node3D, motion_rig: Skeleton3D = null) -> void:
	profile = Resolver.new(item, model, motion_rig != null)
	if motion_rig:
		clip = ClipIK.new(motion_rig, profile)
	_poses = Grips.POSES.get(Resolver.pose_id(item.id), {})
	refresh()
	for side in 2:
		var ch := channels[side]
		ch.wrist = profile.wrist(side)
		for i in 15:
			ch.digit(i, profile.poses[side].fingers[i])
			ch.digit(i, profile.poses[side].body_fingers[i], true)
	if _poses.has("mag"):
		load_grip = Resolver.load_pose(item, "mag")
		# All three AKs keep the original survivor curl and shared rock-in grip.
		_retarget_load = item.def().weapon.reload_style == "mag" and Resolver.pose_id(item.id) != "rifle_ak47"
		if _retarget_load:
			seat_grip = Resolver.load_pose(item, "seat")
	if _poses.has("action"):
		handle = _frame(_poses.action, Vector3.ZERO)
		reload_handle = _frame(_poses.reload_action, Vector3.ZERO) if _poses.has("reload_action") else handle
	reset()

func refresh() -> void:
	support = profile.wrist(0)
	firing = profile.wrist(1)

## A redraw can interrupt a release, including another redraw. Start from
## the last rendered solution, never from an obsolete receiver marker.
func inherit_pose(previous) -> void:
	# A fresh folded draw enters from below the frame already in the hand.
	if top_grip:
		return
	if previous and previous.profile.weapon_id == profile.weapon_id:
		for i in 2:
			channels[i].recover(previous.channels[i])
		left = previous.channels[0].wrist
		right = previous.channels[1].wrist

func sample_m4(motion: M4Motion) -> void:
	reset()
	_m4 = motion
	if _m4_active and not motion._reloading:
		channels[0].recover()
	_m4_active = motion._reloading
	if not _m4_active:
		return
	var f := motion.fingers
	hold = f.support
	grasp = f.grasp
	pinch = f.press
	var strength := motion.contact_weight
	# The original track contains the arc from its own support socket.
	# Apply only the residual change of grip while the arm is in transit.
	var rest := Resolver.library_pose("rifle_m4_carbine", 0)
	var origin := motion.support + motion.wrist * motion.WRIST_OFFSET
	origin += (support.origin - motion.support - motion.WRIST_OFFSET) * (1.0 - strength)
	var data := f.poses
	var q: Quaternion = data.insert.wrist.slerp(data.strip.wrist, f.strip)
	q = Quaternion.IDENTITY.slerp(q, grasp).slerp(data.support.wrist, hold)
	var axis: Quaternion = Resolver.Pose.PALM_TO_HAND[0].normalized()
	var adjustment := Basis(axis * (data.support.wrist as Quaternion).inverse() * q * axis.inverse())
	var basis := motion.wrist.basis * support.basis.slerp(rest.wrist.basis, strength) * adjustment
	left = Transform3D(basis, origin)

func advance(dt: float) -> void:
	_action_left = left
	_action_right = right
	_composed = true
	var planted := 1.0 - _m4.contact_weight if _m4 else hold
	left = channels[0].advance(left, planted, dt, profile.poses[0].transition_seconds)
	right = channels[1].advance(right, 1.0 - lift, dt, profile.poses[1].transition_seconds)

## The original track owns its own cancellation velocity. An overlapping
## IK event must not become the next input to that track.
func resume_action() -> void:
	if _composed:
		left = _action_left
		right = _action_right
		_composed = false

func body_target(side: int) -> Transform3D:
	var frame := left if side == 0 else right
	if side == 0 and body_on_support and channels[0].owner == &"":
		frame = support
	elif side == 0 and (_m4 or pouch_exchange):
		frame.origin.y += _pouch_lift(left.origin.y)
	elif side == 0 and top_grip and lift > 0.0:
		# The free palm waits beside the swinging stock. The view rig
		# parks it below the lens, which moves relative to the body.
		var free := Transform3D(support.basis, Vector3(-0.21, -0.19, 0.03))
		frame = free.interpolate_with(frame, smoothstep(0.33, 0.55, handle_phase))
	return frame * profile.poses[side].body_correction

## The view track takes the spent magazine below the lens. On the
## survivor the same exchange ends at the waist. Ease the bottom of the
## arc into the pouch and move the held magazine by exactly that amount.
static func _pouch_lift(y: float) -> float:
	# The M4 and MCX release the foregrip and descend beyond the
	# third-person arm span. Ease into the waist before full extension.
	var extra := -0.41-y
	return extra - 0.10*(1.0-exp(-extra/0.10)) if extra > 0.0 else 0.0

func body_mag_lift() -> float:
	return _pouch_lift(_action_left.origin.y) if _m4_active or pouch_magazine else 0.0

# The little finger clears the underside first. Keep the thumb outside
# the near wall until the palm has risen above the bar.
func _top_curl(digit: int) -> float:
	if digit == 0:
		return 1.0 - smoothstep(0.64, 0.73, handle_phase)
	if digit == 4:
		return 1.0 - smoothstep(0.55, 0.63, handle_phase)
	return 1.0 - smoothstep(0.56, 0.67, handle_phase)

func _load_digit(index: int, body: bool, opened: Quaternion) -> Quaternion:
	var q := load_grip.body_fingers[index] if body else load_grip.fingers[index]
	if seating > 0.0:
		# Thumb and index guide the box. Ease the other fingers off the
		# wall, then fold the ring and little fingers under the passing lip.
		var roll := seating * seating if index >= 9 else seating
		q = q.slerp(seat_grip.body_fingers[index] if body else seat_grip.fingers[index], roll)
		if index >= 6:
			var loosen := 0.42 if index < 9 else 0.54
			q = q.slerp(opened, loosen * 4.0 * seating * (1.0 - seating))
	return q

func body_digit(side: int, index: int, angle: float) -> Quaternion:
	if not authored.is_empty():
		return channels[side].digit(index,authored[side].body_fingers[index],true)
	var rotation := profile.poses[side].body_fingers[index]
	if side == 0 and hold < 1.0:
		var bend := maxf(pinch, hook) if _retarget_load else maxf(grasp, maxf(pinch, hook))
		var reach := Quaternion(Vector3.RIGHT, angle * lerpf(Fingers.OPEN[index / 3], 0.85, bend))
		if _retarget_load and grasp > 0.0:
			var delay: float = Fingers.DELAY[index / 3] + 0.025 * (index % 3)
			reach = reach.slerp(_load_digit(index, true, reach), smoothstep(delay, 0.75 + delay, grasp))
		rotation = reach.slerp(rotation,hold)
	elif side == 1:
		if index >= 3 and index < 6 and trigger > 0.0:
			rotation = rotation.slerp(Quaternion(Vector3.RIGHT, angle * 0.53),trigger)
		if lift > 0.0:
			if top_grip:
				var opened := Quaternion(Vector3.RIGHT, angle * Fingers.OPEN[index / 3])
				rotation = rotation.slerp(opened, lift).slerp(top_grip.body_fingers[index], _top_curl(index / 3))
			else:
				rotation = rotation.slerp(Quaternion(Vector3.RIGHT, angle * 0.72),lift)
	return channels[side].digit(index,rotation,true)

func reset() -> void:
	pouch_exchange = false
	pouch_magazine = false
	_composed = false
	left = support
	right = firing
	hold = 1.0
	grasp = 0.0
	seating = 0.0
	pinch = 0.0
	lift = 0.0
	handle_phase = 0.0
	hook = 0.0
	slide_ready = 0.0
	slide_press = 0.0
	trigger = 0.0

func pose(arms, weapon: Transform3D, sprint = null) -> void:
	# Only the camera raises the muzzle overhead. The chase rig keeps the
	# stock across the chest, so it still needs the normal support grip.
	var palm := left
	var contact := hold
	if sprint and sprint.high_carry() > 0.0 and channels[0].owner == &"":
		palm = sprint.free_hand(left, weapon)
		contact *= sprint.grip_weight()
	var support_weight := contact * smoothstep(0.12, 0.24, support.origin.distance_to(firing.origin))
	arms.hold_at(weapon, palm, right, support_weight)
	var rig: Skeleton3D = arms.rig
	for key in arms._finger_keys:
		var digit: int = key[3]
		var segment: int = key[6]
		var index := 2 + 3 * digit + segment
		var rest: Quaternion = key[1]
		var q: Quaternion
		if not authored.is_empty():
			q = authored[0 if key[4] else 1].fingers[index-2]
		elif key[4]:
			q = profile.poses[0].fingers[index-2]
			if contact < 1.0:
				var delay: float = Fingers.DELAY[digit] + 0.025 * segment
				var bend := lerpf(Fingers.OPEN[digit], Fingers.PRESS[digit], pinch)
				if sprint:
					bend = lerpf(bend, .36 + .055*digit, sprint.high_carry())
				var reach := rest.slerp(key[2], bend)
				if _m4:
					var data := _m4.fingers.poses
					var label: StringName = key[5]
					var mq: Quaternion = data.insert[label].slerp(data.strip[label], _m4.fingers.strip)
					delay = Fingers.DELAY[digit] + 0.035 * segment
					reach = reach.slerp(mq, smoothstep(delay, 0.74 + delay, grasp))
				elif grasp > 0.0 and load_grip:
					reach = reach.slerp(_load_digit(index-2, false, reach), smoothstep(delay, 0.75 + delay, grasp))
				if hook > 0.0:
					reach = reach.slerp(_poses.action[index], smoothstep(delay, 0.75 + delay, hook))
				q = reach.slerp(q, smoothstep(delay, (0.74 if _m4 else 0.75) + delay, contact))
			if digit == 0 and segment == 0 and slide_ready > 0.0:
				var thumb: Quaternion = _poses.slide_ready
				q = q.slerp(thumb.slerp(_poses.slide_press, slide_press), slide_ready)
		else:
			q = profile.poses[1].fingers[index-2]
			if lift > 0.0 and top_grip:
				var opened := rest.slerp(key[2], Fingers.OPEN[digit])
				q = q.slerp(opened, lift).slerp(top_grip.fingers[index-2], _top_curl(digit))
			elif lift > 0.0 and _poses.has("reload_action"):
				# Open the right hand as it leaves the grip, then curl the
				# leading fingers around the exposed end of the handle.
				var opening := rest.slerp(key[2], Fingers.OPEN[digit])
				var delay: float = 0.04 * (digit + segment)
				q = q.slerp(opening, smoothstep(0.0, 0.45 + delay, lift))
				q = q.slerp(_poses.reload_action[index], smoothstep(0.42 + delay, 1.0, lift))
			elif lift > 0.0 and not clip:
				q = q.slerp(_poses.action[index], lift)
			elif digit == 1 and trigger > 0.0 and _poses.has("trigger"):
				q = q.slerp(_poses.trigger[segment], trigger)
		rig.set_bone_pose_rotation(key[0], channels[0 if key[4] else 1].digit(index-2, q))
