extends RefCounted
## Camera-space deltas from FpsAnims.fbx, sampled at 60 Hz relative to AK_Idle.
## Paired position/rotation tracks for the model, wrist, two magazines and action.
const LIB := preload("res://assets/weapons/ak47/fps.res")
const FPS := 60.0
var wrist := Transform3D.IDENTITY
var release := 0.0
var grasp := 0.0
var contact := 0.0
var shot_time := 1.0
var shot_weight := 0.0
var alternate := false
var spare: Node3D
var mag_rest := Transform3D.IDENTITY
var action_rest := Vector3.ZERO
var grip := Vector3.ZERO

func _init(model: Node3D) -> void:
	grip = model.get_node("GripL").position
	var mag := model.get_node_or_null("Mag") as Node3D
	if mag:
		mag_rest = mag.transform
		spare = mag.duplicate(0) as Node3D
		spare.name = "ReloadSpare"
		spare.hide()
		model.add_child(spare)
	if model.has_node("Action"):
		action_rest = model.get_node("Action").position

func _sample(clip: Animation, track: int, time: float) -> Transform3D:
	var t := clampf(time, 0.0, clip.length)
	return Transform3D(Basis(clip.rotation_track_interpolate(track + 1, t)),
		clip.position_track_interpolate(track, t))

func _loop(key: StringName, time: float) -> Transform3D:
	var clip := LIB.get_animation(key)
	return _sample(clip, 0, fposmod(time, clip.length))

func movement(time: float, walk: float, sprint: float, hip: float) -> Transform3D:
	release = sprint * hip
	grasp = 0.0
	contact = 0.0
	var pose := _loop(&"Idle", time).interpolate_with(_loop(&"Walk", time), walk)
	var run := LIB.get_animation(&"Run")
	var phase := fposmod(time, run.length)
	pose = pose.interpolate_with(_sample(run, 0, phase), sprint)
	wrist = Transform3D.IDENTITY.interpolate_with(_sample(run, 2, phase), sprint * hip)
	return Transform3D.IDENTITY.interpolate_with(pose, hip)

func draw(progress: float) -> Transform3D:
	release = 1.0 - smoothstep(0.38, 0.78, progress)
	grasp = 0.0
	contact = 0.0
	var clip := LIB.get_animation(&"Draw")
	wrist = _sample(clip, 2, progress * clip.length)
	return _sample(clip, 0, progress * clip.length)

func shot(dt: float) -> Transform3D:
	shot_time += dt
	var clip := LIB.get_animation(&"Shot")
	if shot_time >= clip.length:
		return Transform3D.IDENTITY
	return Transform3D.IDENTITY.interpolate_with(_sample(clip, 0, shot_time), shot_weight)

func _place(node: Node3D, delta: Transform3D) -> void:
	# Source pivot is near the bottom, the game mesh pivots at its top.
	var offset := Vector3(0, 0.185, 0.035)
	var position := mag_rest.origin + delta.origin + delta.basis * offset - offset
	node.transform = Transform3D(delta.basis * mag_rest.basis, position)

func reload_pose(model: Node3D, f: float, empty: bool) -> Transform3D:
	var variant := alternate and not empty
	var clip := LIB.get_animation(&"Reload_full" if empty else (&"Reload_var2" if variant else &"Reload"))
	# Map authored contact frames to the existing gameplay event clock.
	var first := 56.0 if variant else 67.0
	var second := 100.0 if variant else 113.0
	var frame := remap(f, 0.0, 0.18, 0.0, first)
	if f > 0.62:
		if empty and f < 0.86:
			frame = remap(f, 0.62, 0.86, second, 152.0)
		else:
			frame = remap(f, 0.86 if empty else 0.62, 1.0, 152.0 if empty else second, clip.length * FPS)
	elif f > 0.18:
		frame = remap(f, 0.18, 0.62, first, second)
	var t := frame / FPS
	release = smoothstep(2.0, 13.0, frame) * (1.0 - smoothstep(clip.length * FPS - 40.0, clip.length * FPS - 20.0, frame))
	grasp = 0.0
	contact = 0.0
	wrist = _sample(clip, 2, t)
	if spare:
		var mag := model.get_node("Mag") as Node3D
		# The FBX parks the unused mesh behind the camera and swaps tracks.
		var done := frame >= (130.0 if variant else 114.0)
		mag.visible = done or frame < (130.0 if variant else 83.0)
		spare.visible = not done and frame >= (23.0 if variant else 30.0)
		_place(mag, Transform3D.IDENTITY if done else _sample(clip, 4, t))
		if spare.visible:
			var incoming := _sample(clip, 6, t)
			_place(spare, incoming.interpolate_with(Transform3D.IDENTITY, smoothstep(second - 7.0, second, frame)))
		var held := spare if spare.visible else mag
		var target := held.transform * Vector3(0, -0.105, 0.01)
		var reach := smoothstep(23.0 if variant else 30.0, 40.0, frame) * (1.0 - smoothstep(112.0, 127.0, frame))
		grasp = reach
		if variant and frame > 100.0:
			target = target.lerp(mag.transform * Vector3(0, -0.105, 0.01), smoothstep(100.0, 110.0, frame))
		wrist.origin = wrist.origin.lerp(target - grip, reach)
		if empty:
			contact = smoothstep(130.0, 146.0, frame) * (1.0 - smoothstep(157.0, 171.0, frame))
			wrist.origin = wrist.origin.lerp(action_rest + _sample(clip, 8, t).origin - grip, contact)
	if empty and model.has_node("Action"):
		model.get_node("Action").position = action_rest + _sample(clip, 8, t).origin
	return _sample(clip, 0, t)
