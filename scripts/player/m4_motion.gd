extends RefCounted
## Cransh's single FBX take, sampled at 25 Hz. Frame numbers are one-based.
const TAKE := preload("res://assets/weapons/m4/cransh.res")
var shot_time := 1.0
var shot_weight := 0.0
var wrist := Transform3D.IDENTITY
var mag: Node3D
var spare: Node3D
var rest: Transform3D
var support: Vector3

func _init(model: Node3D) -> void:
	mag = model.get_node("Mag")
	rest = mag.transform
	support = model.get_node("GripL").position
	spare = mag.duplicate(0)
	spare.name = "ReloadSpare"
	spare.hide()
	model.add_child(spare)

func _sample(track: int, frame: float) -> Transform3D:
	var t := (frame - 1.0) / 25.0
	return Transform3D(Basis(TAKE.rotation_track_interpolate(track + 1, t)),
		TAKE.position_track_interpolate(track, t))

func movement(time: float, hip: float) -> Transform3D:
	wrist = Transform3D.IDENTITY
	spare.hide()
	mag.show()
	mag.transform = rest
	var frame := 146.0 + fposmod(time * 25.0, 33.0)
	return Transform3D.IDENTITY.interpolate_with(_sample(0, frame), hip)

func shot(dt: float) -> Transform3D:
	shot_time += dt
	if shot_time >= 0.48:
		return Transform3D.IDENTITY
	return Transform3D.IDENTITY.interpolate_with(_sample(0, 1.0 + shot_time * 25.0), shot_weight)

func reload_pose(progress: float, empty: bool) -> Transform3D:
	# Synchronize both takes with the existing game events.
	var f := clampf(progress, 0.0, 1.0)
	var start := 66.0 if empty else 13.0
	var release := 74.0 if empty else 22.0
	var seat := 101.0 if empty else 49.0
	var end := 145.0 if empty else 65.0
	var frame := remap(f, 0.0, 0.18, start, release)
	if f >= 0.62:
		frame = remap(f, 0.62, 1.0, seat, end)
	elif f > 0.18:
		frame = remap(f, 0.18, 0.62, release, seat)
	wrist = _sample(2, frame)
	mag.visible = frame < release + 8.0 or frame >= seat
	spare.visible = frame >= release + 3.0 and frame < seat
	mag.transform = rest * _sample(4, frame) if frame < seat else rest
	if spare.visible:
		spare.transform = rest * _sample(6, frame)
	# Retarget contact to the game's longer forearm and hand offsets.
	var reach := smoothstep(0.34, 0.47, f) * (1.0 - smoothstep(0.64, 0.74 if empty else 0.88, f))
	var held := spare if spare.visible else mag
	var target := held.transform * Vector3(-0.018, -0.11, 0.01)
	wrist.origin = wrist.origin.lerp(target - support, reach)
	return _sample(0, frame)
