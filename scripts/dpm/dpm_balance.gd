class_name DPMBalance
extends RefCounted
## Continuous balance from real motion. Acceleration tips the body on a damped spring.
## How far it can tip depends on posture, center of mass and condition.

var tip := Vector2.ZERO
var _tip_v := Vector2.ZERO

func update(s: DPMState, m: DPMCondition, c: DPMConfig, dt: float) -> void:
	var right := Vector3.RIGHT.rotated(Vector3.UP, s.body_yaw)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, s.body_yaw)
	var a := s.acceleration.limit_length(c.balance_max_accel)
	var demand := Vector2(a.dot(right), a.dot(forward)) / c.gravity
	if not s.grounded:
		demand *= c.balance_air_mult
	_tip_v += ((demand - tip) * c.balance_stiffness - _tip_v * c.balance_damping) * dt
	tip += _tip_v * dt
	var support := _support(s, c)
	var com_h := m.com_height(s.height, c)
	var reference := c.stand_height * c.com_height_frac
	var instability := tip.length() / c.balance_limit * (com_h / reference) * (c.support_stand / support)
	s.balance = clampf(1.0 - instability / maxf(m.balance, 0.1), 0.0, 1.0)
	s.com = Vector3(m.com_offset.x + tip.x * c.com_shift, com_h, m.com_offset.z - tip.y * c.com_shift)
	s.lean = Vector2(clampf(tip.x * c.lean_gain, -c.lean_max, c.lean_max), clampf(tip.y * c.lean_gain, -c.lean_max, c.lean_max))

func _support(s: DPMState, c: DPMConfig) -> float:
	if s.action == DPMState.Action.SLIDE:
		return c.support_slide
	match s.stance:
		DPMState.Stance.PRONE: return c.support_prone
		DPMState.Stance.CROUCH: return c.support_crouch
	return c.support_stand

## An outside shove tips the body at once.
func shove(dv: Vector3, body_yaw: float, gain: float) -> void:
	var right := Vector3.RIGHT.rotated(Vector3.UP, body_yaw)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, body_yaw)
	_tip_v += Vector2(dv.dot(right), dv.dot(forward)) * gain
