extends RefCounted
## Sample only the two boot contacts. Goals stay in body space and never feed back into DPM.
const A := preload("res://scripts/player/player_animator.gd")
const UP := Vector3.UP
var _ray := PhysicsRayQueryParameters3D.new()
var _height := Vector2.ZERO
var _normal := [UP, UP]
var _last := Vector3.INF
var _pelvis := 0.0

func _init() -> void:
	_ray.collision_mask = DPMEnv.WORLD_AND_DOORS

func reset() -> void:
	_height = Vector2.ZERO
	_normal[0] = UP
	_normal[1] = UP
	_pelvis = 0.0
	_last = Vector3.INF

static func _contact_normal(start: Vector3, target: Vector3, weight: float) -> Vector3:
	# A shallow crossfall followed by a level floor leaves almost parallel
	# normals. Avoid building a rotation axis from their tiny cross product.
	if start.dot(target) > .9999:
		return start.lerp(target, weight).normalized()
	return start.slerp(target, weight).normalized()

func fit(body: PlayerBody, dt: float) -> void:
	var s := body.player.dpm.state
	if not s.grounded or s.swimming or s.action != DPMState.Action.NONE or body.anim.prone > 0.12 or body.player.search_posture == 2:
		reset()
		return
	var p := body._points
	var r := body._turns
	var rest := body.anim.rest
	var frame := body.global_transform
	if frame.origin.distance_squared_to(_last) > 1.0:
		reset()
	var rate := 1.0 if _last == Vector3.INF else 1.0 - exp(-23.0 * dt)
	_last = frame.origin
	var space := body.get_world_3d().direct_space_state
	for i in 2:
		var ankle := A.FOOT_L + 4*i
		var probe: Vector3 = frame * p[ankle]
		probe.y = frame.origin.y
		_ray.from = probe + UP * 0.37
		_ray.to = probe - UP * 0.36
		var hit := space.intersect_ray(_ray)
		var shift := 0.0
		var normal := UP
		if not hit.is_empty() and hit.normal.y > 0.66:
			var lift := 1.0 - smoothstep(0.02, 0.20, p[ankle].y - rest[ankle].y)
			shift = clampf(hit.position.y - probe.y, -0.21, 0.24) * lift
			normal = _contact_normal(UP, frame.basis.inverse() * hit.normal, 0.8 * lift)
		_height[i] = lerpf(_height[i], shift, rate)
		_normal[i] = _contact_normal(_normal[i], normal, rate)
	var target := clampf(minf(_height.x, _height.y), -0.16, 0.10)
	_pelvis = lerpf(_pelvis, target, rate)
	if _height.length_squared() + _pelvis*_pelvis < 0.000001 and _normal[0].y > .9999 and _normal[1].y > .9999:
		return
	var delta := UP * _pelvis
	for b in A.THIGH_L:
		p[b] += delta
	for i in 2:
		var leg := A.THIGH_L + i*4
		var thigh := rest[leg].distance_to(rest[leg+1])
		var shin := rest[leg+1].distance_to(rest[leg+2])
		var hip := p[leg] + delta
		var knee := p[leg+1] + delta
		var foot := p[leg+2]
		var goal := DPMIK.reach_point(hip, foot + UP * _height[i], thigh, shin)
		var pole := knee - (hip + foot + delta) * .5 + Vector3.FORWARD * .025
		var bend := DPMIK.solve(hip, goal, thigh, shin, pole)
		r[leg] = Basis(Quaternion((knee-hip).normalized(), (bend-hip).normalized())) * r[leg]
		r[leg+1] = Basis(Quaternion((foot+delta-knee).normalized(), (goal-bend).normalized())) * r[leg+1]
		var tilt := Basis(Quaternion(UP, _normal[i]))
		r[leg+2] = tilt * r[leg+2]
		r[leg+3] = tilt * r[leg+3]
		p[leg] = hip
		p[leg+1] = bend
		p[leg+2] = goal
		p[leg+3] = goal + r[leg+2] * (rest[leg+3] - rest[leg+2])
