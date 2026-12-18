extends RefCounted
## One channel per hand. Authored targets are weapon-local wrist frames.
## Existing handling tracks already include their approach arcs. Their grip
## weights describe ownership, so never apply them to those arcs a second time.
const Pose := preload("res://scripts/player/hand_pose.gd")

var weight := 1.0
var wrist := Transform3D.IDENTITY
var owner := &""
var _layers := {}
var _mix := 0.0
var _pose: Pose
var _fade := 1.0
var _from: Transform3D
var _from_weight := 1.0
var _digits: Array[Quaternion] = []
var _from_digits: Array[Quaternion] = []

func _init() -> void:
	_digits.resize(30)
	_digits.fill(Quaternion.IDENTITY)

## Begin an event or update a live target. Curve values are procedural IK
## weights (0 = action, 1 = fully on the grip). Highest priority wins.
func track(token: StringName, target: Transform3D, pose: Pose, priority := 0,
		curve: Curve = null, phase := 0.0) -> void:
	if token == &"" or not target.is_finite() or target.basis.determinant() < 0.001 or not is_finite(phase):
		return
	if pose and (not _layers.has(token) or _layers[token][1] != pose) and not pose.valid():
		return
	var amount := 1.0 - clampf(curve.sample(clampf(phase,0,1)),0,1) if curve else 1.0
	if is_finite(amount):
		_layers[token] = [target.orthonormalized(), pose, priority, amount]

func release(token: StringName) -> void:
	_layers.erase(token)

func recover(previous = self) -> void:
	_from = previous.wrist
	_from_weight = previous.weight
	_from_digits = previous._digits.duplicate()
	if previous != self:
		# A second replacement may arrive before the next pose tick.
		wrist = _from
		weight = _from_weight
		_digits = _from_digits.duplicate()
	_fade = 0.0

func advance(base: Transform3D, grip_weight: float, dt: float, duration: float) -> Transform3D:
	var next := &""
	for token: StringName in _layers:
		if next == &"" or _layers[token][2] > _layers[next][2] or (
				_layers[token][2] == _layers[next][2] and String(token) < String(next)):
			next = token
	if next != owner:
		recover()
		owner = next
	_pose = null
	_mix = 0.0
	if owner != &"":
		var layer: Array = _layers[owner]
		_pose = layer[1]
		_mix = layer[3]
		base = base.interpolate_with(layer[0], _mix)
		grip_weight *= 1.0 - _mix
		if _pose:
			duration = _pose.transition_seconds
	if _fade < 1.0:
		_fade = minf(1.0, _fade + dt / maxf(0.03, duration))
		var k := smoothstep(0.0, 1.0, _fade)
		base = _from.interpolate_with(base, k)
		grip_weight = lerpf(_from_weight, grip_weight, k)
	wrist = base
	weight = grip_weight
	return wrist

func digit(index: int, q: Quaternion, body := false) -> Quaternion:
	if _pose:
		q = q.slerp(_pose.body_fingers[index] if body else _pose.fingers[index], _mix)
	if body:
		index += 15
	if _fade < 1.0:
		q = _from_digits[index].slerp(q, smoothstep(0, 1, _fade))
	_digits[index] = q
	return q
