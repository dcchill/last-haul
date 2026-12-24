extends RefCounted
## Per-owner debt. One policy for remote players and ambient, AI and replicated humans.
static var hz := PackedFloat32Array([60,30,15,7.5,0])
static var distances := PackedFloat32Array([10,24,48])
static var _serial := 0
var level := -1
var elapsed := 0.0
var _credit := 0.0
var _offset := 0.0
var _check := 0.0
var _urgent := false
var updates := 0

func _init() -> void:
	_serial += 1
	_offset = fposmod(_serial*.61803398875,1.0)

func take(node: Node3D, dt: float, urgent := false) -> float:
	elapsed += dt
	_credit += dt
	_check -= dt
	var previous := level
	if _check<=0 or urgent != _urgent or level<0:
		level = _select(node,urgent)
		_check = .07 + .05*_offset
		_urgent = urgent
	if level == 4:
		_credit = 0
		elapsed = 0.0
		return -1
	if previous != level:
		_credit = _offset/hz[level]
	elif level != 0 and _credit+.00001 < 1.0/hz[level]:
		return -1
	else:
		_credit = maxf(0,_credit-1.0/hz[level])
	var step := dt if previous==4 else minf(.2,elapsed)
	elapsed = 0
	updates += 1
	return step

func _select(node: Node3D, urgent: bool) -> int:
	if not node.is_inside_tree():
		return 0
	var cam := node.get_viewport().get_camera_3d()
	if not cam:
		return 0
	var center := node.global_position+Vector3.UP*.9
	var distance := cam.global_position.distance_to(center)
	if not node.is_visible_in_tree():
		return 4
	if distance < 6.0 or urgent and distance < distances[1]:
		return 0
	if not cam.is_position_in_frustum(center) and distance>distances[1]:
		return 4
	# A narrower FOV increases projected height. Keep a dead band around each boundary.
	var size_distance := distance*tan(deg_to_rad(cam.fov)*.5)/.7
	for i in distances.size():
		if size_distance < distances[i]*(1.12 if level==i else 1.0):
			return i
	return 3
