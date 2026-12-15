extends RefCounted
## Two pinned shoulder points and three free rows on the existing back panel.
## World-space inertia lets the hem lag behind turns, strides and sudden stops.
const ROW := .19
const WIDTH := .18
var _chest: int
var _bones: Array[int] = []
var _rest := PackedVector3Array()
var _points := PackedVector3Array()
var _velocity := PackedVector3Array()
var _last := Transform3D.IDENTITY
var _active := false
var _axes: Basis

func attach(model: ScavModel) -> void:
	var sk := model.skeleton
	_chest = sk.find_bone("UpperChest")
	_rest.resize(2)
	for row in range(1,4):
		for col in 2:
			var bone := sk.find_bone("Shawl%d_%d" % [row,col])
			if bone < 0:
				_bones.clear()
				return
			_bones.append(bone)
			_rest.append(sk.get_bone_rest(bone).origin)
	for col in 2:
		_rest[col] = 2.0 * _rest[col+2] - _rest[col+4]
	_points.resize(8)
	_velocity.resize(8)
	# Use body axes at rest so +Z is behind the vest, independent of bone roll.
	_axes = (model._to_body * sk.get_bone_global_rest(_chest)).basis.inverse()

func simulate(model: ScavModel, dt: float) -> void:
	if _bones.is_empty() or dt <= 0:
		return
	var sk := model.skeleton
	var chest := sk.global_transform * sk.get_bone_global_pose(_chest)
	# On distant animation ticks and teleports, restart at the pack clearance.
	if dt > .15 or not _active or chest.origin.distance_squared_to(_last.origin) > 1.0:
		_last = chest
		_velocity.fill(Vector3.ZERO)
		for i in 8:
			_points[i] = chest * (_rest[i] + _axes.z * (.015 * floori(i * .5)))
		_active = true
		dt = minf(dt,1.0/60.0)
	var steps := ceili(dt * 60.0)
	var h := dt / steps
	for step in steps:
		var frame := _last.interpolate_with(chest,float(step+1)/steps)
		_step(frame,frame.basis * _axes,h)
	_last = chest
	var inverse := chest.affine_inverse()
	for i in _bones.size():
		sk.set_bone_pose_position(_bones[i],inverse * _points[i+2])

func _step(frame: Transform3D, axes: Basis, h: float) -> void:
	var previous := _points.duplicate()
	for i in 2:
		_points[i] = frame * _rest[i]
	for i in range(2,8):
		var pull := frame * _rest[i] - _points[i]
		_velocity[i] += (Vector3.DOWN * 9.81 + pull * 35.0) * h
		_velocity[i] *= exp(-5.0 * h)
		_points[i] += _velocity[i] * h
	# Limit stretch along the weave and keep the fabric outside the back plate.
	var local := axes.inverse()
	for iteration in 3:
		for i in range(2,8):
			var above := _points[i-2]
			_points[i] = above + above.direction_to(_points[i]) * ROW
			if i % 2 == 1:
				var edge := _points[i] - _points[i-1]
				var correction := .5 * (edge - edge.normalized() * WIDTH)
				_points[i] -= correction
				_points[i-1] += correction
		for i in range(2,8):
			var rest := frame * _rest[i]
			var offset := local * (_points[i] - rest)
			var depth := floorf(i * .5)
			offset.x = clampf(offset.x,-.035*depth,.035*depth)
			offset.z = clampf(offset.z,.015*depth,.085*depth)
			_points[i] = rest + axes * offset
	for i in range(2,8):
		_velocity[i] = ((_points[i] - previous[i]) / h).limit_length(5.0)
