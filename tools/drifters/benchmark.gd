extends "res://tools/drifters/horde.gd"
## Real-time draw intervals. Keep test setup, captures and sorting outside the sample.
var scenario := "corridor"
var seconds := 60.0
var repeat := 3
var capture := ""
var enabled := false
var profile_phases := false
var rid: RID

func run() -> void:
	if not OS.is_debug_build() or DisplayServer.get_name()=="headless":
		get_tree().quit(2)
		return
	var counts: Array[int] = []
	var compare := false
	for arg in OS.get_cmdline_user_args():
		if arg.is_valid_int():
			counts.append(int(arg))
		elif arg.begins_with("--seconds="):
			seconds = maxf(1,float(arg.get_slice("=",1)))
		elif arg.begins_with("--repeat="):
			repeat = maxi(1,int(arg.get_slice("=",1)))
		elif arg.begins_with("--scene="):
			scenario = arg.get_slice("=",1)
		elif arg.begins_with("--capture="):
			capture = arg.get_slice("=",1)
		elif arg=="--compare":
			compare = true
		elif arg=="--trace-phases":
			profile_phases = true
		elif arg=="--ehis":
			enabled = true
	if counts.is_empty():
		counts = [0,25,50,100,150,200,300,500]
	Profile.save_path = "user://drift_bench_%d.json"%OS.get_process_id()
	Profile.new_profile()
	seed(7451)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1920,1080)
	get_window().position = Vector2i(-5000,-5000)
	Game.settings.merge(Graphics.PRESETS.High,true)
	Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0,"vsync":false,"fps_background":0,"fps_limit":0},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	Engine.max_fps = 0
	rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	raid = Raid.new()
	var c := Raid.roll_conditions(1,[],"perimeter")
	c.merge({"time":"day","weather":"clear","climate_forced":true,"ehis":enabled},true)
	c.climate = Climate.roll(1,"day")
	c.climate.start_hour = 9.5
	c.climate.precip = ""
	raid.setup(c)
	add_child(raid)
	while not raid.started:
		await get_tree().physics_frame
	raid.clear_scavengers()
	raid.clear_infected()
	raid.player.set_physics_process(false)
	raid.player.velocity = Vector3.ZERO
	raid.player.condition.god_mode = true
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	var origin := raid.player.global_position
	if scenario=="corridor":
		_platform()
		origin = ORIGIN
	elif scenario=="field":
		origin = raid.zone.landmarks.ai_field
	raid.player.global_position = origin
	camera.global_position = origin+Vector3(0,7,5)
	camera.look_at(origin+Vector3.FORWARD*(18 if scenario=="field" else 43))
	for frame in 8:
		await get_tree().physics_frame
	print("HOST ",Engine.get_version_info().string," ",OS.get_processor_name()," ",RenderingServer.get_video_adapter_name()," ",get_window().size," ",get_viewport().scaling_3d_scale)
	for trial_index in repeat:
		for mode in ([false,true] if compare else [enabled]):
			enabled = mode
			raid.conditions.ehis = enabled
			for count in counts:
				await measure(count,trial_index)
	raid.queue_free()
	await get_tree().process_frame
	Profile.delete_save()
	print("BENCH failures ",failures)
	get_tree().quit(1 if failures else 0)

func arrange(count: int) -> void:
	seed(7451)
	raid.conditions.drifter_count = count
	raid.conditions.drifter_seed = 89
	manager = Director.new()
	raid.drifters = manager
	raid.add_child(manager)
	manager.begin(raid)
	var p := manager.pop
	if p.id.size()!=count or scenario=="distributed":
		return
	manager.routes.stop()
	manager.encounters.events.clear()
	for body in manager.proxies.values():
		manager.park(body)
	p.groups.clear()
	p.rng.seed = 89
	var g := p.new_group()
	var width := ceili(sqrt(count)*1.3)
	for i in count:
		p.group[i] = g.id
		g.members.append(i)
		var x := (i%width-width*.5)*1.35
		var z := -(10 if scenario=="field" else 35)-floori(i/float(width))*1.36
		p.pos[i] = raid.player.global_position+Vector3(x,.08,z)
		p.heading[i] = 0
		p.vel[i] = Vector3.ZERO
		p.lod[i] = Pop.Detail.ABSTRACT
		p.steer_at[i] = p.rng.randf()*.25
	p.reindex()
	if scenario=="field":
		Stimuli.emit(raid.player.global_position,85,"gunshot",raid.player)
	else:
		turn(1)
	manager._refresh_lod(true)

func turn(side: int) -> void:
	for g: Pop.Horde in manager.pop.groups.values():
		g.redirect(ORIGIN+Vector3(side*34,0,-44))
		g.route = PackedVector3Array([g.center,g.goal])
		g.cursor = 1

func measure(count: int, trial_index: int) -> void:
	if count:
		arrange(count)
		if (manager.pop.swarm!=null)!=enabled:
			printerr("FAIL conflicting EHIS flags")
			failures += 1
			raid.clear_infected()
			return
		if manager.pop.id.size()!=count:
			printerr("FAIL placement ",count," got ",manager.pop.id.size())
			failures += 1
			raid.clear_infected()
			return
	for frame in (30 if scenario=="field" else 150):
		await get_tree().physics_frame
	if count and capture!="":
		await RenderingServer.frame_post_draw
		var path := capture+"_%s_%d.jpg"%[scenario,count]
		if get_viewport().get_texture().get_image().save_jpg(path,.92)!=OK:
			failures += 1
	var samples := PackedFloat64Array()
	var cpu := 0.0
	var gpu := 0.0
	var physics := 0.0
	var low_visible := count
	var low_moving := count
	var peak_queue := 0
	var peak_changes := 0
	var check_at := 0
	var next_turn := 5
	var ram := OS.get_static_memory_usage()
	if count and profile_phases:
		manager.phases.fill(0)
		manager.trace = true
	var start_tick := manager.tick if count else 0
	var start_cost := manager.mean*start_tick if count else 0.0
	var start := Time.get_ticks_usec()
	var last := start
	while last-start<seconds*1e6:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append((now-last)*.001)
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000
		if not count:
			continue
		var elapsed := (now-start)*.000001
		if scenario=="corridor" and elapsed>=next_turn:
			turn(-1 if next_turn%20==5 else 1)
			next_turn += 10
		peak_queue = maxi(peak_queue,manager.routes.active.size()+manager.routes.pending.size())
		peak_changes = maxi(peak_changes,manager.backlog)
		if elapsed>=check_at:
			check_at += 1
			var seen := 0
			var moving := 0
			for i in manager.proxies:
				if camera.is_position_in_frustum(manager.pop.pos[i]+Vector3.UP):
					seen += 1
					if manager.pop.vel[i].length_squared()>.01:
						moving += 1
			if scenario=="field":
				print("FIELD_SAMPLE ",JSON.stringify([elapsed,seen,moving]))
			low_visible = mini(low_visible,seen)
			low_moving = mini(low_moving,moving)
	var n := samples.size()
	samples.sort()
	var tail := ceili(n*.01)
	var stats := {"scenario":scenario,"ehis":enabled,"count":count,"repeat":trial_index,"seconds":(last-start)*.000001,"frames":n,"mean":_mean(samples),"median":samples[ceili(n*.5)-1],"p95":samples[ceili(n*.95)-1],"p99":samples[ceili(n*.99)-1],"worst":samples[-1],"low1":1000/_mean(samples.slice(n-tail)),"render_cpu":cpu/n,"gpu":gpu/n,"physics":physics/n,"calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"prims":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"nodes":get_tree().get_node_count(),"ram_start":ram,"ram_end":OS.get_static_memory_usage(),"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),"min_frustum":low_visible,"min_moving":low_moving,"peak_pending":peak_queue,"peak_backlog":peak_changes}
	if count:
		stats.horde = manager.metrics()
		if profile_phases:
			for index in PHASES.size():
				stats["ms_"+PHASES[index]] = manager.phases[index]*.001/maxi(1,manager.tick-start_tick)
		stats.director_ms = (manager.mean*manager.tick-start_cost)*.001/maxi(1,manager.tick-start_tick)
		if not stats.horde.conserved or (scenario=="corridor" and low_visible<count):
			failures += 1
	print("BENCH ",JSON.stringify(stats))
	raid.clear_infected()
	await get_tree().physics_frame
