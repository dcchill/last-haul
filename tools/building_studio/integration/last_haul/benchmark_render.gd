extends SceneTree
## Run in the graphical game project with --script and pass package directories after --.

const GRID_WIDTH := 3
const WARMUP_FRAMES := 30
const SAMPLE_FRAMES := 60


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packages := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or packages.is_empty():
		printerr("Run the graphical game and pass one or more absolute building package directories after --.")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for package in packages:
		var scene := load(package.path_join("building.tscn")) as PackedScene
		if scene == null or not await _measure_package(package, scene):
			quit(1)
			return
	quit()


func _measure_package(package: String, scene: PackedScene) -> bool:
	var gallery := Node3D.new()
	root.add_child(gallery)
	var specimen := scene.instantiate() as Node3D
	if specimen == null:
		printerr("Building root must be a Node3D: " + package)
		gallery.free()
		return false
	gallery.add_child(specimen)
	var bounds := AABB()
	for instance: MeshInstance3D in specimen.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = instance.global_transform * instance.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	if not bounds.has_volume():
		printerr("No rendered building geometry: " + package)
		gallery.free()
		return false
	specimen.hide()
	var pitch := maxf(bounds.size.x, bounds.size.z) + 5.0
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	gallery.add_child(sun)
	var camera := Camera3D.new()
	var scale := pitch * GRID_WIDTH
	var target := bounds.get_center()
	gallery.add_child(camera)
	camera.current = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = scale * 1.3
	camera.position = target + Vector3(0.5, 1.3, 1.0) * scale
	camera.look_at(target)
	var rows: Array = []
	rows.append(await _sample(0))
	specimen.show()
	rows.append(await _sample(1))
	for x in range(-1, 2):
		for z in range(-1, 2):
			if x == 0 and z == 0: continue
			var building: Node3D = scene.instantiate()
			building.position = Vector3(x * pitch, 0, z * pitch)
			gallery.add_child(building)
	rows.append(await _sample(GRID_WIDTH * GRID_WIDTH))
	print("BUILDING_RENDER_BENCHMARK ", JSON.stringify({"package": package,
		"engine": Engine.get_version_info().string, "renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(),
		"resolution": [root.size.x, root.size.y], "warmup_frames": WARMUP_FRAMES,
		"sample_frames": SAMPLE_FRAMES, "views": rows}))
	gallery.queue_free()
	await process_frame
	return true


func _sample(visible_buildings: int) -> Dictionary:
	for i in WARMUP_FRAMES: await RenderingServer.frame_post_draw
	var durations: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in SAMPLE_FRAMES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		durations.append((now - last) / 1000.0)
		last = now
	durations.sort()
	return {"visible_buildings": visible_buildings, "median_frame_ms": (durations[29] + durations[30]) / 2.0,
		"p95_frame_ms": durations[56],
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"rendered_primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"video_memory_bytes": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		"static_memory_bytes": Performance.get_monitor(Performance.MEMORY_STATIC)}
