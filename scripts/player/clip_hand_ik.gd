extends RefCounted
## Sample an authored weapon rig as a motion source. The idle sample
## calibrates each wrist to the weapon's default palm frame. The common
## view and body solvers own the rendered arms, including finger motion.
var _rig: Skeleton3D
var _wrists: Array[int] = []
var _offsets: Array[Transform3D] = []

func _init(skeleton: Skeleton3D, profile) -> void:
	_rig = skeleton
	for i in 2:
		var id := skeleton.find_bone("DEF-hand_L" if i == 0 else "DEF-hand_R")
		_wrists.append(id)
		var idle := skeleton.get_bone_global_pose(id).orthonormalized()
		_offsets.append(idle.affine_inverse() * profile.default_wrists[i])

func read(hands) -> void:
	for side in 2:
		var bone := _rig.get_bone_global_pose(_wrists[side]).orthonormalized()
		var raw := bone * _offsets[side]
		# Once released, contacts stay in weapon space regardless of the
		# distance to a replacement grip.
		var rest: Transform3D = hands.profile.default_wrists[side]
		var free := smoothstep(0.004,0.045,raw.origin.distance_to(rest.origin))
		if side == 0:
			hands.left = hands.support.interpolate_with(raw,free)
			hands.hold = 1.0-free
			hands.grasp = free
		else:
			hands.right = hands.firing.interpolate_with(raw,free)
			hands.lift = free
