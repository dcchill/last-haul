extends Node
## Looks for pop-in: moves a camera along a fixed path in a real raid in small steps and
## measures how much each patch of the picture changes from one frame to the next. Time is
## stopped and the steps are too small to change much, so what does jump has popped.
##   godot --path . --position -4000,-4000 res://tools/realism/fade_review.tscn -- <folder> <path> [every=N] [fx] [dusk] [low]
## Frames are saved every N steps (500), with the worst step and the one before it.

## zone, start x/z, end x/z, height of the eye over the ground, pitch in degrees.
const PATHS := {
	"forest": ["woodlands", Vector2(-2908, -2068), Vector2(-2868, -2050), 1.65, -4.0],
	"meadow": ["woodlands", Vector2(-2300, 400), Vector2(-2262, 422), 1.65, -5.0],
	"settlement": ["woodlands", Vector2(-2142, 170), Vector2(-2143, 215), 1.65, -3.0],
	"coast": ["everglades", Vector2(75, -100), Vector2(75, -55), 1.65, -4.0],
	"glades": ["everglades", Vector2(62, -62), Vector2(62, -20), 1.65, -3.0],
}
const STEP := 0.02

func _ready() -> void:
	call_deferred("review")

func review() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var label := args[1]
	var path: Array = PATHS[label]
	var every := 500
	for a in args:
		if a.begins_with("every="):
			every = int(a.trim_prefix("every="))
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1280, 720)
	get_window().position = Vector2i(-5000, -5000)
	DirAccess.make_dir_recursive_absolute(folder)
	Profile.save_path = "user://fade_review.json"
	Profile.new_profile()
	Game.settings.merge(Graphics.PRESETS.Low if args.has("low") else Graphics.PRESETS.High, true)
	Game.settings.merge({"post_fx": args.has("fx"), "psx": false, "grain": 0.0, "haze": false, "ssao": 0}, true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var began := Time.get_ticks_msec()
	var raid := Raid.new()
	raid.headless_test = true
	var conditions := Raid.roll_conditions(1, [], path[0])
	conditions.merge({"time": "day", "weather": "clear", "climate": {}}, true)
	raid.setup(conditions)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	print("LOAD ms ", Time.get_ticks_msec() - began)
	for e in raid.infected:
		e.queue_free()
	raid.infected.clear()
	if raid.zone.has_node("DayCycle"):
		raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(18.0 if args.has("dusk") else 9.5)
	raid.player.set_physics_process(false)
	raid.player.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 70.0
	cam.current = true
	var from: Vector2 = path[1]
	var to: Vector2 = path[2]
	var ahead := (to - from).normalized()
	cam.position = _eye(raid, from, path[3])
	cam.rotation = Vector3(deg_to_rad(path[4]), atan2(-ahead.x, -ahead.y), 0)
	for i in 150:
		await RenderingServer.frame_post_draw
	Engine.time_scale = 0.0
	await get_tree().process_frame
	var steps := int(from.distance_to(to) / STEP)
	var last := PackedByteArray()
	var before: Image
	var worst := 0.0
	var worst_at := -1
	var peaks: Array[float] = []
	var jumps := 0
	var calls := 0.0
	var prims := 0.0
	var height := cam.position.y
	for n in steps + 1:
		var at := from + ahead * STEP * n
		height = lerpf(height, _eye(raid, at, path[3]).y, 0.03)
		cam.position = Vector3(at.x, height, at.y)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		if n % every == 0:
			img.save_jpg(folder.path_join("%s_%03d.jpg" % [label, n]), 0.93)
		var small: Image = img.duplicate()
		small.convert(Image.FORMAT_L8)
		for k in 3:
			small.shrink_x2()
		var now := small.get_data()
		if n > 4:
			var peak := 0
			# The near ground, where even a step this small moves things, is left out.
			for i in 160 * 54:
				var d := absi(now[i] - last[i])
				if d > 12:
					jumps += 1
					peak = maxi(peak, d)
			peaks.append(peak)
			if peak > worst:
				worst = peak
				worst_at = n
				before.save_jpg(folder.path_join(label + "_worst_a.jpg"), 0.95)
				img.save_jpg(folder.path_join(label + "_worst_b.jpg"), 0.95)
		last = now
		before = img
	var mean := 0.0
	for p in peaks:
		mean += p / peaks.size()
	peaks.sort()
	print("FADE %s worst %.0f at step %d, mean peak %.1f, p95 %.0f, jumps %d | calls %d, prims %d" % [label, worst, worst_at,
		mean, peaks[int(peaks.size() * 0.95)], jumps, calls / (steps + 1), prims / (steps + 1)])
	# The same walk again at a run, without reading the pictures back, for frame times.
	var times: Array[float] = []
	var tick := Time.get_ticks_usec()
	for n in 400:
		var at := from.lerp(to, n / 399.0)
		cam.position = Vector3(at.x, height, at.y)
		await RenderingServer.frame_post_draw
		times.append((Time.get_ticks_usec() - tick) * 0.001)
		tick = Time.get_ticks_usec()
	var total := 0.0
	for ms in times:
		total += ms
	times.sort()
	print("TIME %s mean %.2f ms, p95 %.2f, max %.2f" % [label, total / times.size(), times[380], times.back()])
	Engine.time_scale = 1.0
	get_tree().quit()

func _eye(raid: Raid, at: Vector2, height: float) -> Vector3:
	if raid.zone is ZoneWoodlands:
		return Vector3(at.x, raid.zone.terrain.height_at(at.x, at.y) + height, at.y)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 4.0, at.y), Vector3(at.x, -3.0, at.y), 1)
	var hit := raid.zone.get_world_3d().direct_space_state.intersect_ray(ray)
	return Vector3(at.x, (hit.position.y if hit else 0.0) + height, at.y)
