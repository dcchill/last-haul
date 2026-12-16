extends PlayerWeapons
## Candidate override for cosmetic motion and finger deformation.
var _base_fingers := {}

func _pose_view_arms() -> void:
	super._pose_view_arms()
	if arms != null:
		refine(arms)

func refine(hands: Node3D) -> void:
	if not hands._held:
		_base_fingers.clear()
		return
	var sk: Skeleton3D = hands.rig
	if state != "inspecting" or stack == null or stack.id != "rifle_m4_carbine":
		for b in _base_fingers:
			sk.set_bone_pose_rotation(b, _base_fingers[b])
		_base_fingers.clear()
		return
	if _base_fingers.is_empty():
		for b in sk.get_bone_count():
			var label := sk.get_bone_name(b)
			if label.ends_with(".R") and (label.begins_with("DEF-f_pinky") or label.begins_with("DEF-f_ring")):
				_base_fingers[b] = sk.get_bone_pose_rotation(b)
	var t := state_t / INSPECT_TIME
	var relax := smoothstep(0.02, 0.20, t) * (1.0 - smoothstep(0.74, 0.96, t))
	for b in _base_fingers:
		var rest := sk.get_bone_rest(b).basis.get_rotation_quaternion()
		var original: Quaternion = _base_fingers[b]
		var amount := 0.19 if sk.get_bone_name(b).begins_with("DEF-f_pinky") else 0.095
		sk.set_bone_pose_rotation(b, original.slerp(rest, amount * relax))

func _state_pose() -> Array:
	if state != "inspecting" or stack == null or stack.id != "rifle_m4_carbine":
		return super._state_pose()
	var t := state_t / INSPECT_TIME
	var lift := smoothstep(0.01, 0.17, t) * (1.0 - smoothstep(0.765, 0.927, t))
	var turn := smoothstep(0.03, 0.212, t) * (1.0 - smoothstep(0.716, 0.91, t))
	var cross := smoothstep(0.37, 0.59, t) * (1.0 - smoothstep(0.72, 0.89, t))
	var arc := sin(PI * cross)
	var settle := smoothstep(0.16, 0.405, t) * (1.0 - smoothstep(0.405, 0.57, t))
	var drift := smoothstep(0.55, 0.745, t) * (1.0 - smoothstep(0.745, 0.90, t))
	var p := Vector3(-0.071, 0.114, 0.031) * lift + Vector3(-0.045, -0.009, -0.027) * cross
	p += Vector3(0.009, -0.026, -0.015) * arc + Vector3(0.017, -0.012, 0.009) * settle
	p += Vector3(-0.012, 0.009, 0.013) * drift
	var r := Vector3(0.30, 0.68, -0.65) * turn + Vector3(0.143, -0.29, 1.16) * cross
	r += Vector3(-0.08, 0.062, -0.086) * settle + Vector3(-0.072, 0.021, -0.087) * drift
	return [p,r]
