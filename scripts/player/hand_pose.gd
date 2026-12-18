extends Resource
## Grip space, in metres. Palm Y points to the middle knuckle and X to the
## thumb side. Finger rotations are parent-local, thumb through little finger.
@export var wrist := Transform3D.IDENTITY
@export var fingers: Array[Quaternion] = []
@export var body_correction := Transform3D.IDENTITY
## Body rotations are deltas from the survivor's local rest axes.
@export var body_fingers: Array[Quaternion] = []
@export_range(0.03, 0.6) var transition_seconds := 0.16

const DIGITS := ["thumb", "f_index", "f_middle", "f_ring", "f_pinky"]
# Measured palm-to-hand axes of fists.glb. M4 corrections were authored in
# local wrist space, after twist distribution. Convert to the shared frame.
const PALM_TO_HAND := [
	Quaternion(-0.0771604, 0.5573549, 0.0375869, 0.8258263),
	Quaternion(-0.0375871, 0.8258266, 0.07716, 0.5573546),
]

static func m4_row(side: int, data: Dictionary) -> Array:
	var y := Vector3(0.6, 0.18, -0.8) if side == 0 else Vector3(-0.2, -0.12, -1)
	var x := Vector3(-0.8, 0.1, -0.6) if side == 0 else Vector3(0, 1, -0.22)
	y = y.normalized()
	x = x.slide(y).normalized()
	var axis: Quaternion = PALM_TO_HAND[side].normalized()
	var q: Quaternion = Basis(x, y, x.cross(y)).get_rotation_quaternion() * axis * data.wrist * axis.inverse()
	var row := [Vector3(-0.045, -0.045, 0.06) if side == 0 else Vector3(0.043, 0.01, 0.068), q]
	for digit in DIGITS:
		for segment in 3:
			row.append(data["DEF-%s.0%d.%s" % [digit, segment+1, "L" if side == 0 else "R"]])
	return row

func configure(row: Array, side: int) -> void:
	wrist = Transform3D(Basis(row[1].normalized()), row[0])
	# Buzzcut has a shorter palm but longer proximal phalanges.
	body_correction.origin.y = 0.009 if side == 0 else 0.012
	for i in 15:
		fingers.append(row[i+2].normalized())
	retarget(side)

## Retarget each segment toward the corresponding view contact. Solve
## once per library entry, preserving bone lengths and the skin's twist.
func retarget(side: int) -> void:
	body_fingers.clear()
	for chain: Array in preload("res://scripts/player/grip_chains.gd").SIDES[side]:
		var view_point: Vector3 = chain[0]
		var view_turn: Quaternion = chain[1]
		var body_point: Vector3 = body_correction * chain[2]
		var body_turn := body_correction.basis.get_rotation_quaternion()
		for i in range(3,12,3):
			view_turn = (view_turn * fingers[body_fingers.size()]).normalized()
			var step: Vector3 = view_turn * chain[i]
			view_point += step
			body_turn = (body_turn * chain[i+1]).normalized()
			var link: Vector3 = chain[i+2]
			# Blend direction with position to avoid folding a fingertip
			# backwards to compensate for a longer middle segment.
			var goal := step.lerp(view_point-body_point,0.75)
			var rotation := Quaternion.IDENTITY
			if goal.length_squared() > 0.0000001:
				rotation = Quaternion(link.normalized(), body_turn.inverse() * goal.normalized())
				var angle := rotation.get_angle()
				if angle > 1.9:
					rotation = Quaternion.IDENTITY.slerp(rotation,1.9/angle)
			body_fingers.append(rotation.normalized())
			body_turn *= rotation
			body_point += body_turn * link

func valid() -> bool:
	# Large displacements belong on the mount, never inside a palm.
	if wrist.origin.length() > 0.25 or body_correction.origin.length() > 0.1:
		return false
	if fingers.size() != 15 or body_fingers.size() != 15 or not is_finite(transition_seconds) or transition_seconds < 0.03 or transition_seconds > 0.6:
		return false
	for frame: Transform3D in [wrist, body_correction]:
		if not frame.is_finite() or frame.basis.determinant() < 0.99 or not frame.basis.is_equal_approx(frame.basis.orthonormalized()):
			return false
	for i in 15:
		if not fingers[i].is_finite() or not fingers[i].is_normalized() or not body_fingers[i].is_finite() or not body_fingers[i].is_normalized():
			return false
	return true
