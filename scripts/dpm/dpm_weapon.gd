class_name DPMWeapon
extends RefCounted
## Physical weapon response, added on top of the viewmodel's existing pose and recoil.
## Heavier weapons lag further and settle more slowly. Aiming steadies them.

var pos := Vector3.ZERO
var rot := Vector3.ZERO
var _pos_v := Vector3.ZERO
var _rot_v := Vector3.ZERO
var _posture := Vector3.ZERO
var _posture_rot := Vector3.ZERO

## Transition matrix for x'' + damping*x' + stiffness*x = 0. The target
## is constant within a presentation sample. Components are position->position,
## velocity->position, position->velocity, velocity->velocity respectively.
## No subdivision or discarded elapsed time, including after a render stall.
static func spring_coefficients(stiffness: float, damping: float, dt: float) -> Vector4:
	if dt <= 0.0 or not is_finite(dt):
		return Vector4(1, 0, 0, 1)
	if not is_finite(stiffness) or stiffness <= 0.0:
		stiffness = 130.0
	if not is_finite(damping) or damping <= 0.0:
		damping = 15.0
	var decay := damping * 0.5
	var discriminant := stiffness - decay * decay
	var a: float
	var b: float
	if absf(discriminant) <= 0.0001:
		var envelope := exp(-decay * dt)
		a = envelope
		b = envelope * dt
	elif discriminant > 0.0:
		var frequency := sqrt(discriminant)
		var envelope := exp(-decay * dt)
		a = envelope * cos(frequency * dt)
		b = envelope * sin(frequency * dt) / frequency
	else:
		var root := sqrt(-discriminant)
		var slow := exp((-decay + root) * dt)
		var fast := exp((-decay - root) * dt)
		a = (slow + fast) * 0.5
		b = (slow - fast) / (2.0 * root)
	return Vector4(a + decay * b, b, -stiffness * b, a - decay * b)

func reset() -> void:
	pos = Vector3.ZERO
	rot = Vector3.ZERO
	_pos_v = Vector3.ZERO
	_rot_v = Vector3.ZERO
	_posture = Vector3.ZERO
	_posture_rot = Vector3.ZERO

func update(dt: float, s: DPMState, c: DPMConfig, kg: float, aim: float, droop: float) -> void:
	if dt <= 0.0 or not is_finite(dt):
		return
	var heft := clampf(kg / c.weapon_reference_kg, 0.5, 3.0)
	var steady := 1.0 - c.weapon_aim_steady * aim
	# Express acceleration in view space. The weapon trails it.
	var a := s.acceleration.limit_length(c.balance_max_accel).rotated(Vector3.UP, -s.camera_yaw)
	var want_pos := -a * c.weapon_accel_gain * heft * steady
	want_pos = want_pos.clamp(-Vector3.ONE * c.weapon_max_offset, Vector3.ONE * c.weapon_max_offset)
	var turn := clampf(s.angular_velocity * c.weapon_turn_gain * heft, -c.weapon_max_tilt, c.weapon_max_tilt)
	var want_rot := Vector3(a.z * c.weapon_pitch_gain * heft, turn, -a.x * c.weapon_roll_gain * heft) * steady
	var k := c.weapon_stiffness / heft
	var d := c.weapon_damping / sqrt(heft)
	var coefficients := spring_coefficients(k, d, dt)
	var displacement := pos - want_pos
	pos = want_pos + displacement * coefficients.x + _pos_v * coefficients.y
	_pos_v = displacement * coefficients.z + _pos_v * coefficients.w
	displacement = rot - want_rot
	rot = want_rot + displacement * coefficients.x + _rot_v * coefficients.y
	_rot_v = displacement * coefficients.z + _rot_v * coefficients.w
	# Posture changes where the weapon is carried, eased so it never snaps.
	var pose_p := Vector3.ZERO
	var pose_r := Vector3.ZERO
	match s.action:
		DPMState.Action.SLIDE:
			pose_p = Vector3(-0.02, -0.02, 0.02)
			pose_r = Vector3(0.05, 0.0, 0.2)
		DPMState.Action.DIVE:
			pose_p = Vector3(0.0, -0.05, 0.05)
			pose_r = Vector3(0.18, 0.0, 0.3)
		DPMState.Action.VAULT, DPMState.Action.MANTLE:
			pose_p = Vector3(0.05, -0.2, 0.08)
			pose_r = Vector3(-0.55, 0.3, 0.4)
		DPMState.Action.RECOVER, DPMState.Action.STAGGER:
			pose_p = Vector3(0.01, -0.05, 0.03)
			pose_r = Vector3(-0.16, 0.05, 0.1)
	if s.stance == DPMState.Stance.PRONE and s.action == DPMState.Action.NONE:
		pose_p += Vector3(0.0, 0.015, 0.02)
		pose_r += Vector3(0.0, 0.0, 0.06)
	pose_p += Vector3(0.012, -0.05, 0.015) * droop * (1.0 - aim * 0.6)
	pose_r += Vector3(-0.1, 0.0, 0.07) * droop * (1.0 - aim * 0.6)
	var follow := 1.0 - exp(-c.weapon_pose_rate * dt)
	_posture = _posture.lerp(pose_p * (1.0 - aim * 0.7), follow)
	_posture_rot = _posture_rot.lerp(pose_r * (1.0 - aim * 0.7), follow)

func offset_pos() -> Vector3:
	return pos + _posture

func offset_rot() -> Vector3:
	return rot + _posture_rot
