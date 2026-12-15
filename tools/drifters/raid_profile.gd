extends Node
## Run before and after changes with identical args. No player save is opened for writing.
func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	Profile.save_path = "user://horde_bench_%d.json" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	var live := DisplayServer.get_name() != "headless"
	if live:
		get_window().mode = Window.MODE_WINDOWED
		get_window().position = Vector2i(-5000,-5000)
		get_window().size = Vector2i(1920,1080)
		Game.settings.merge(Graphics.PRESETS.High,true)
		Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0},true)
		Graphics.apply(get_tree())
		ScreenFx.apply()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	Engine.max_fps = 0
	print("HOST ", Engine.get_version_info().string," ",OS.get_processor_name()," ",RenderingServer.get_video_adapter_name()," ",get_window().size," ",get_viewport().scaling_3d_scale)
	for z in args:
		for repeat in 2:
			seed(7451)
			Profile.new_profile()
			var r := Raid.new()
			var c := Raid.roll_conditions(1,[],z)
			c.merge({"time":"day","weather":"clear","vehicles":true,"climate_forced":true},true)
			c.climate = Climate.roll(1,"day")
			c.climate.start_hour = 9.5
			c.climate.precip = ""
			r.setup(c)
			var start := Time.get_ticks_msec()
			add_child(r)
			while not r.started:
				await get_tree().process_frame
			var startup := Time.get_ticks_msec()-start
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			for i in 120:
				await get_tree().physics_frame
			var stats := {"map":z,"repeat":repeat,"seed":c.seed,"insertion":c.insertion,"startup":startup,"scavs":r.scavengers.size(),"native":r.scav_director!=null,"vehicles":r.spawned_vehicles.size(),"infected":r.infected.size()}
			var rid := get_viewport().get_viewport_rid()
			var samples := PackedFloat64Array()
			var cpu := 0.0
			var gpu := 0.0
			var physics := 0.0
			var last := Time.get_ticks_usec()
			for i in 300:
				if i == 30:
					Stimuli.emit(r.player.global_position,85.0,"gunshot",r.player)
				if live:
					await RenderingServer.frame_post_draw
					cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
					gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
				else:
					await get_tree().process_frame
				physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0
				var now := Time.get_ticks_usec()
				samples.append((now-last)*.001)
				last = now
			samples.sort()
			var total := 0.0
			for x in samples:
				total += x
			stats.merge({"ms":total/300,"median":samples[149],"p95":samples[284],"p99":samples[296],"worst":samples[-1],"low1":3000.0/(samples[-1]+samples[-2]+samples[-3]),"cpu":cpu/300,"gpu":gpu/300,"physics":physics/300,"calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"prims":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"ram":OS.get_static_memory_usage(),"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),"textures":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)})
			var manager := r.get_node_or_null("Drifters")
			if manager:
				stats["horde"] = manager.metrics()
			print("RAID ",JSON.stringify(stats))
			r.queue_free()
			await get_tree().process_frame
			await get_tree().physics_frame
	Profile.delete_save()
	get_tree().quit()
