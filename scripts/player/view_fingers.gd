extends RefCounted
## Local rotations on the ViewHands skeleton. No changes to arm IK or grip positions.
const OPEN := [0.28, 0.12, 0.18, 0.24, 0.31]
const PRESS := [0.52, 0.28, 0.39, 0.44, 0.5]
const DELAY := [0.19, 0.09, 0.0, 0.04, 0.14]
var poses: Dictionary
var support := 1.0
var grasp := 0.0
var strip := 0.0
var press := 0.0

func _init(profile: Dictionary) -> void:
	poses = profile

func reset() -> void:
	support = 1.0
	grasp = 0.0
	strip = 0.0
	press = 0.0

func apply(hands) -> void:
	var rig: Skeleton3D = hands.rig
	var right: Dictionary = poses.right
	var hold: Dictionary = poses.support
	var insert: Dictionary = poses.insert
	var pull: Dictionary = poses.strip
	for key in hands._finger_keys:
		var b: int = key[0]
		var label: StringName = key[5]
		if not key[4]:
			rig.set_bone_pose_rotation(b, right[label])
			continue
		var digit: int = key[3]
		var rest: Quaternion = key[1]
		var amount := lerpf(OPEN[digit], PRESS[digit], press)
		var relaxed := rest.slerp(key[2], amount)
		# Middle finger leads the closure. The thumb opposes last and releases first.
		var segment: int = key[6]
		var delay: float = DELAY[digit] + 0.035 * segment
		var carry: Quaternion = insert[label].slerp(pull[label], strip)
		var q := relaxed.slerp(carry, smoothstep(delay, 0.74 + delay, grasp))
		q = q.slerp(hold[label], smoothstep(delay, 0.74 + delay, support))
		rig.set_bone_pose_rotation(b, q)
	# hold() reconstructs both wrists before each call, so these cannot accumulate.
	var correction: Quaternion = insert.wrist.slerp(pull.wrist, strip)
	correction = Quaternion.IDENTITY.slerp(correction, grasp).slerp(hold.wrist, support)
	for side in 2:
		var b: int = hands._chains[side][4]
		var adjust: Quaternion = correction if side == 0 else right.wrist
		rig.set_bone_pose_rotation(b, rig.get_bone_pose_rotation(b) * adjust)
