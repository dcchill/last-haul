extends RefCounted
## Inspection in a live, disposable deployment. No changes to shared settings on disk.
const VIEWS := {
	"approach":[-7.62,.989,12.36, .6,4.86,-1.4,64],
	"front":[.25,1.242,12.58, 0,5.04,0,61],
	"street":[7.67,1.483,13.22, -.87,4.38,-1.34,56],
	"threshold":[-1.92,1.62,2.94, .16,1.7,-1.04,68],
	"sales":[.19,1.63,-1.95, -.62,1.42,-5.79,70],
	"counter":[-.31,1.62,-2.95, -2.12,1.16,-4.73,65],
	"stock":[2.39,1.55,-5.21, 3.79,1.21,-4.58,61],
	"receiving":[-1.49,1.63,-8.99, -2.19,1.26,-11.96,70],
	"sink":[-2.15,1.61,-11.55, -3.92,1.19,-12.18,60],
	"office":[1.74,1.65,-9.16, 2.36,1.26,-12.71,68],
	"desk":[3.06,1.54,-11.84, 2.32,1.04,-13.23,61],
	"west":[-11.98,1.1,-8.56, -4.1,4.87,-6.11,74],
	"east":[12.22,1.54,-9.64, 4,4.8,-6.84,69],
	"gate":[5.99,1.66,.41, 5.22,1.63,-3.25,67],
	"rear":[-1.63,1.36,-25.68, 0,4.67,-13.22,62],
	"lane":[-4.46,1.023,-33.41, -.44,4.84,-12.95,44],
	"delivery":[-3.76,1.61,-17.65, -.31,1.54,-14.04,63],
	"service_latch":[-1.45,1.58,-15.04, -1.10,1.15,-13.84,63],
	"side_service":[-6.34,1.61,-9.86,-4.51,1.62,-11.09,69],
	"roof":[8.92,17.41,-17.71, 0,9.34,-6.89,64],
	"clock":[1.38,1.63,2.15, 3.91,2.85,.54,61],
	"return":[.17,1.64,-5.64, .29,1.36,-.45,66],
}


func measure(rid: RID, count: int) -> Dictionary:
	var samples: Array[float] = []
	var cpu := 0.
	var gpu := 0.
	var last := Time.get_ticks_usec()
	for i in count:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append(.001*(now-last))
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	samples.sort()
	return {"frames":count, "mean_ms":samples.reduce(func(a,b): return a+b,0.)/count,
		"elapsed_ms":samples.reduce(func(a,b): return a+b,0.),
		"p95_ms":samples[ceili(.95*count)-1], "p99_ms":samples[ceili(.99*count)-1],
		"max_ms":samples.back(), "over_budget":samples.filter(func(t): return t>16.67).size(),
		"cpu_render_ms":cpu/count, "gpu_ms":gpu/count,
		"calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects":Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"physics_monitor_ms":1000.*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS),
		"engine_heap_mib":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,
		"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"video_mib":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,
		"texture_mib":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.}


func run(raid: Raid) -> void:
	var args := OS.get_cmdline_user_args()
	var path := ProjectSettings.globalize_path(args[args.find("puas-capture")+1])
	DirAccess.make_dir_recursive_absolute(path)
	var viewport := raid.get_viewport()
	var rid := viewport.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var cam := Camera3D.new()
	cam.near = .045
	raid.add_child(cam)
	cam.make_current()
	var hour := 23.0 if "night" in args else (17.76 if "dusk" in args else 15.45)
	raid.zone.light_for_hour(hour)
	var record := {"hour":hour,"seed":raid.conditions.seed,"weather":raid.conditions.weather,
		"platform":OS.get_name(), "cpu":OS.get_processor_name(), "engine":Engine.get_version_info().string,
		"preset":"Low" if "low" in args else "High",
		"settings":Graphics.PRESETS.Low if "low" in args else Graphics.PRESETS.High,
		"plan":FileAccess.get_sha256("res://assets/puas/wharf.json"),
		"geometry":FileAccess.get_sha256("res://assets/puas/wharf.glb"),
		"renderer":RenderingServer.get_current_rendering_method(), "device":RenderingServer.get_video_adapter_name(),
		"size":str(viewport.size), "scale":viewport.scaling_3d_scale,
		"args":Array(args).slice(args.find("puas-capture")+2), "launch_ms":Time.get_ticks_msec(),"views":{}}
	var selected := Array(args).filter(func(a): return a in VIEWS)
	for key in VIEWS:
		if selected and key not in selected:
			continue
		var v: Array = VIEWS[key]
		cam.position = Vector3(v[0],v[1],v[2])
		cam.look_at(Vector3(v[3],v[4],v[5]))
		cam.fov = v[6]
		cam.reset_physics_interpolation()
		for frame in (190 if "bench" in args else 52):
			await RenderingServer.frame_post_draw
		var stats := await measure(rid,600 if "bench" in args else 12)
		stats.pose = v
		record.views[key] = stats
		if viewport.get_texture().get_image().save_jpg(path.path_join(key+".jpg"),.945) != OK:
			push_error("Cannot save " + key)
			raid.get_tree().quit(1)
			return
		print("Wharf ",key," ",stats.mean_ms," ms")
	var report := FileAccess.open(path.path_join("frames.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify(record,"\t"))
