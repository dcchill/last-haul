extends RefCounted
## Weapon-local wrist frames and digit weights. These own no gameplay state.
const Grips := preload("res://scripts/player/weapon_grips.gd")
const Fingers := preload("res://scripts/player/view_fingers.gd")
var support: Transform3D
var firing: Transform3D
var carry: Transform3D
var handle: Transform3D
var reload_handle: Transform3D
var left: Transform3D
var right: Transform3D
var hold := 1.0
var grasp := 0.0
var pinch := 0.0
var lift := 0.0
var hook := 0.0
var trigger := 0.0
var _poses: Dictionary

static func _frame(row: Array, anchor: Vector3) -> Transform3D:
	return Transform3D(Basis(row[1].normalized()), anchor + row[0])

func _init(item: ItemStack, model: Node3D) -> void:
	_poses = Grips.POSES[item.id]
	firing = _frame(_poses.right, model.get_node("GripR").position)
	support = _frame(_poses.left, model.get_node("GripL").position)
	if _poses.has("mag"):
		carry = _frame(_poses.mag, Vector3.ZERO)
	if _poses.has("action"):
		handle = _frame(_poses.action, Vector3.ZERO)
		reload_handle = _frame(_poses.reload_action, Vector3.ZERO) if _poses.has("reload_action") else handle
	reset()

func reset() -> void:
	left = support
	right = firing
	hold = 1.0
	grasp = 0.0
	pinch = 0.0
	lift = 0.0
	hook = 0.0
	trigger = 0.0

func pose(arms, weapon: Transform3D) -> void:
	arms.hold_at(weapon, left, right)
	var rig: Skeleton3D = arms.rig
	for key in arms._finger_keys:
		var digit: int = key[3]
		var segment: int = key[6]
		var index := 2 + 3 * digit + segment
		var rest: Quaternion = key[1]
		var q: Quaternion
		if key[4]:
			q = _poses.left[index]
			if hold < 1.0:
				var delay: float = Fingers.DELAY[digit] + 0.025 * segment
				var bend := lerpf(Fingers.OPEN[digit], Fingers.PRESS[digit], pinch)
				var reach := rest.slerp(key[2], bend)
				if grasp > 0.0 and _poses.has("mag"):
					reach = reach.slerp(_poses.mag[index], smoothstep(delay, 0.75 + delay, grasp))
				if hook > 0.0:
					reach = reach.slerp(_poses.action[index], smoothstep(delay, 0.75 + delay, hook))
				q = reach.slerp(q, smoothstep(delay, 0.75 + delay, hold))
		else:
			q = _poses.right[index]
			if lift > 0.0 and _poses.has("reload_action"):
				# Open the right hand as it leaves the grip, then curl the
				# leading fingers around the exposed end of the handle.
				var opening := rest.slerp(key[2], Fingers.OPEN[digit])
				var delay: float = 0.04 * (digit + segment)
				q = q.slerp(opening, smoothstep(0.0, 0.45 + delay, lift))
				q = q.slerp(_poses.reload_action[index], smoothstep(0.42 + delay, 1.0, lift))
			elif lift > 0.0:
				q = q.slerp(_poses.action[index], lift)
			elif digit == 1 and trigger > 0.0:
				q = q.slerp(_poses.trigger[segment], trigger)
		rig.set_bone_pose_rotation(key[0], q)
