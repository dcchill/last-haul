extends Node
## Campus performance at fixed ground-level views: with occlusion culling off and on, and
## with the campus hidden to show what it costs:
##   godot --path . --position -4000,-4000 res://tools/maps/eden/perf.tscn -- <out.csv> [--shots <dir>]
## --breakdown instead switches off one thing at a time in four indoor views.
## Needs a window (it renders). Numbers are for this machine and its saved graphics
## settings; draw calls and primitives carry over to other hardware, times do not.

const SAMPLES := 90
const SETTLE := 45
## [name, x, y of the eye, z, yaw (0 north, 90 west), pitch].
const VIEWS := [
	["highway_approach", -20.0, 1.65, 128.0, 80.0, 0.0],
	["parking_to_hq", -132.0, 1.65, 150.0, 0.0, 2.0],
	["campus_walk", -98.0, 1.65, 128.0, 5.0, 0.0],
	["sw_insertion", -203.0, 1.65, 141.0, -65.0, 2.0],
	["atrium", -128.75, 1.7, 124.0, 20.0, 8.0],
	["lab_corridor", -139.0, 1.7, 111.0, 90.0, 0.0],
	["water_lab", -148.0, 1.7, 108.5, 30.0, -6.0],
	["operations", -145.0, 5.9, 108.0, 25.0, -6.0],
	["open_office", -146.0, 5.9, 113.0, 90.0, -8.0],
	["ward", -119.4, 1.7, 106.6, -52.0, -8.0],
	["visitor_hall", -80.0, 1.7, 131.0, 10.0, 0.0],
	["palm_house", -189.0, 1.7, 160.0, 180.0, 4.0],
]
const COLUMNS := ["view", "occlusion", "draw_calls", "primitives", "objects", "gpu_ms", "cpu_render_ms", "frame_ms", "video_mb"]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://eden_perf.csv"
	var shots := args[args.find("--shots") + 1] if "--shots" in args else ""
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Profile.save_path = "user://perf_profile.json"
	Profile.new_profile()
	var started := Time.get_ticks_msec()
	var cond := Raid.roll_conditions(3, [], "everglades")
	cond.insertion = "sw_grove"
	cond.time = "day"
	cond.weather = "clear"
	var r := Raid.new()
	r.headless_test = true
	r.setup(cond)
	add_child(r)
	while not r.started:
		await get_tree().process_frame
	print("PERF load_ms=", Time.get_ticks_msec() - started, " nav_ms=", r.nav_ms, " nodes=", get_tree().get_node_count())
	# A still scene: nothing walks into the picture.
	for e in r.infected + r.scavengers:
		e.queue_free()
	r.infected.clear()
	r.scavengers.clear()
	r.player.set_physics_process(false)
	r.player.set_process(false)
	r.player.visible = false
	var cam := Camera3D.new()
	cam.fov = r.player.camera.fov
	cam.far = r.player.camera.far
	cam.cull_mask = r.player.camera.cull_mask
	add_child(cam)
	cam.make_current()
	var vp := get_viewport()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var rows := [",".join(COLUMNS)]
	var campus: Array = r.zone.find_children("Eden*", "Node3D", true, false).filter(func(n): return n is MapBuilding or n.name in ["Eden", "Grounds"])
	print("PERF campus nodes: ", campus.map(func(n): return String(n.name)))
	if "--breakdown" in args:
		await _breakdown(r, cam, campus)
		get_tree().quit()
		return
	for v: Array in VIEWS:
		cam.position = Vector3(v[1], v[2], v[3])
		cam.rotation = Vector3(deg_to_rad(v[5]), deg_to_rad(v[4]), 0)
		r.player.global_position = Vector3(v[1], v[2] - 1.65, v[3])
		if r.zone.grade != null:
			r.zone.grade.snap()
		for mode: String in ["off", "on", "no_campus"]:
			vp.use_occlusion_culling = mode != "off"
			for node: Node3D in campus:
				node.visible = mode != "no_campus"
			for i in SETTLE:
				await get_tree().process_frame
			var gpu := []
			var cpu := []
			var frame := []
			var last := Time.get_ticks_usec()
			for i in SAMPLES:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				frame.append((now - last) / 1000.0)
				last = now
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid()))
			var rs := RenderingServer
			var row := [v[0], mode,
					rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
					rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
					"%.2f" % _median(gpu), "%.2f" % _median(cpu), "%.2f" % _median(frame),
					roundi(rs.get_rendering_info(rs.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0)]
			rows.append(",".join(row.map(func(x): return str(x))))
			print("PERF ", rows[-1])
			if shots != "":
				await RenderingServer.frame_post_draw
				vp.get_texture().get_image().save_png("%s/%s_%s.png" % [shots, v[0], row[1]])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(rows) + "\n")
	f.close()
	get_tree().quit()

## GPU time of each view with one cost removed at a time.
func _breakdown(r: Raid, cam: Camera3D, campus: Array) -> void:
	var vp := get_viewport()
	var root: Node = campus[0]
	var of := func(type: String) -> Array: return root.find_children("*", type, true, false)
	var lamps: Array = of.call("OmniLight3D") + of.call("SpotLight3D")
	var env: Environment = (get_tree().get_first_node_in_group(Graphics.ENV_GROUP) as WorldEnvironment).environment
	var show := func(nodes: Array, on: bool) -> void:
		for n: Node3D in nodes:
			n.visible = on
	var cases := {
		"base": func(_on: bool): pass,
		"no_lamps": func(on: bool): show.call(lamps, on),
		"no_probes": func(on: bool): show.call(of.call("ReflectionProbe"), on),
		"no_decals": func(on: bool): show.call(of.call("Decal"), on),
		"no_labels": func(on: bool): show.call(of.call("Label3D"), on),
		"no_motes": func(on: bool): show.call(of.call("CPUParticles3D"), on),
		"no_haze": func(on: bool): env.volumetric_fog_enabled = on,
		"scale_067": func(on: bool): vp.scaling_3d_scale = 1.0 if on else 0.67,
	}
	print("PERF campus lamps=%d probes=%d decals=%d labels=%d" % [lamps.size(), of.call("ReflectionProbe").size(), of.call("Decal").size(), of.call("Label3D").size()])
	for v: Array in VIEWS.filter(func(x): return x[0] in ["atrium", "water_lab", "open_office", "ward"]):
		cam.position = Vector3(v[1], v[2], v[3])
		cam.rotation = Vector3(deg_to_rad(v[5]), deg_to_rad(v[4]), 0)
		r.player.global_position = Vector3(v[1], v[2] - 1.65, v[3])
		if r.zone.grade != null:
			r.zone.grade.snap()
		for case: String in cases:
			(cases[case] as Callable).call(false)
			for i in SETTLE:
				await get_tree().process_frame
			var gpu := []
			for i in SAMPLES:
				await get_tree().process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
			print("PERF %s %s gpu_ms=%.2f" % [v[0], case, _median(gpu)])
			(cases[case] as Callable).call(true)

static func _median(values: Array) -> float:
	values.sort()
	return values[values.size() / 2]
