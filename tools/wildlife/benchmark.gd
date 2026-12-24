extends Node
## Same file on both sides of the comparison. No dependency on the wildlife
## scripts at parse time. Run windowed with --fixed-fps 60 --disable-vsync.
const FRAMES := 360
var output: String
var tick_start := 0
var scripted_us := 0

func _ready() -> void:
	# The profiler's TIME_PHYSICS_PROCESS monitor can retain the peak from
	# loading for a second. Time the scripted physics callbacks separately.
	process_physics_priority = 10000
	get_tree().physics_frame.connect(_begin_tick)
	call_deferred("run")

func _begin_tick() -> void:
	tick_start = Time.get_ticks_usec()

func _physics_process(_dt: float) -> void:
	scripted_us = Time.get_ticks_usec()-tick_start

func run() -> void:
	Profile.save_path = "user://field_bench_%d.json" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	output = args[0]
	DirAccess.make_dir_recursive_absolute(output)
	get_window().size = Vector2i(1920,1080)
	Game.settings.merge(Graphics.PRESETS.High,true)
	Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	Engine.max_fps = 0
	print("HOST ", Engine.get_version_info().string," ",OS.get_processor_name()," ",RenderingServer.get_video_adapter_name()," ",get_window().size," ",get_viewport().scaling_3d_scale)
	for key in args.slice(1):
		seed(7451)
		Profile.new_profile()
		var r := Raid.new()
		var c := Raid.roll_conditions(1,[],key)
		c.merge({"time":"day","weather":"fog" if key=="whiteout" else "clear","vehicles":true,"climate_forced":true},true)
		if key=="whiteout":
			c.seed = 4
		c.climate = Climate.roll(1,"day")
		c.climate.start_hour = 9.5
		c.climate.precip = ""
		r.setup(c)
		var start := Time.get_ticks_msec()
		add_child(r)
		while not r.started:
			await get_tree().process_frame
		print("LOAD ",key," ",Time.get_ticks_msec()-start," ms, seed ",c.seed," ",c.insertion)
		r.player.condition.god_mode = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var d := r.get_node_or_null("Wildlife")
		var cam := Camera3D.new()
		r.add_child(cam)
		cam.current = true
		r.player.set_physics_process(false)
		# This observer replaces the chase camera at eye height. Exclude
		# the third-person mesh so it cannot occlude the measured scene.
		r.player.hide()
		var origin := r.player.global_position
		var mark := origin+Vector3.FORWARD*24.
		match key:
			"woodlands":
				mark = _height(r,Vector3(2272,0,2120))
			"whiteout":
				mark = _height(r,Vector3(-462,0,-304))
			"everglades":
				mark = Vector3(-224,0,167)
		if key!="badlands":
			origin = _height(r,mark+Vector3.BACK*49.)
		r.player.global_position = origin
		cam.global_position = origin+Vector3.UP*1.6
		cam.look_at(mark+Vector3.UP*.7)
		for i in 180:
			await get_tree().physics_frame
		if key=="everglades":
			var random := RandomNumberGenerator.new()
			random.seed = 917
			r.spawn_scavenger({"pos":mark+Vector3.RIGHT*3.,"faction":"scavenger","loadout_rng":random})
			if d:
				_add(d,mark,1)
		await _measure(r,d,cam,key,origin,mark,0)
		if key=="everglades":
			if d:
				_add(d,mark,8)
			await _measure(r,d,cam,"cap",origin,mark,1)
		elif key=="whiteout":
			await _measure(r,d,cam,"stream",origin,mark,0)
		if d:
			for a in d.animals:
				a.apply_damage(DamageInfo.melee(500.,a.eye_pos(),Vector3.FORWARD,r.player))
		for frame in 96:
			await get_tree().physics_frame
		if not r.zone.extractions.is_empty():
			r.headless_test = true
			r.extract(r.zone.extractions[0])
		r.queue_free()
		for i in 4:
			await get_tree().process_frame
		print("CLEAN ",JSON.stringify({"zone":key,"bodies":get_tree().get_nodes_in_group("wildlife").size(),"listeners":Stimuli.listeners.size(),"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"ram":OS.get_static_memory_usage()}))
	Profile.delete_save()
	get_tree().quit()

func _height(r: Raid, p: Vector3) -> Vector3:
	if r.conditions.zone in ["woodlands","whiteout"]:
		p.y = r.zone.terrain.height_at(p.x,p.z)
	return p

func _add(d: Node, mark: Vector3, cap: int) -> void:
	# Stress only. Put a territorial boar close to a patrol and then fill
	# the remaining slots using the ordinary deer and boar profiles.
	for i in cap:
		if d.animals.size()>=8:
			break
		var pos := mark+Vector3(3.*(i%4-1),.015,-3.*floori(float(i)/4))
		var id := "pressure/%d/%d"%[cap,i]
		var boar := i==0 or i>4
		d._spawn({"id":id,"group":id if boar else "pressure/herd","stage":3 if cap==1 else 0,"apex":false,"species":"boar" if boar else "deer","yaw":-PI*.5},pos)

func _measure(r: Raid,d: Node,cam: Camera3D,key: String,origin: Vector3,mark: Vector3,hold: int) -> void:
	var stats := {"map":key,"seed":r.conditions.seed,"scavs":r.scavengers.size(),"native":r.scav_director!=null,"infected":r.infected.size(),"active_peak":0}
	var rid := get_viewport().get_viewport_rid()
	var samples := PackedFloat64Array()
	var cpu := 0.
	var gpu := 0.
	var physics := 0.
	var script_time := 0.
	var previous := -1
	var changes := []
	var actions := {}
	var costs := PackedFloat64Array()
	var last := Time.get_ticks_usec()
	for i in FRAMES:
		var progress := maxf(hold,smoothstep(0.,FRAMES*.84,i))
		var at := _height(r,origin.lerp(mark+Vector3.BACK*8.,progress))
		if key=="stream":
			at = _height(r,mark+Vector3.BACK*(8.+215.*sin(PI*i/FRAMES)))
		r.player.global_position = at
		cam.global_position = at+Vector3.UP*1.6
		cam.look_at(mark+Vector3.UP*.7)
		if i==285:
			Stimuli.emit(at,85.,"gunshot",r.player)
		await RenderingServer.frame_post_draw
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.
		script_time += scripted_us*.001
		if d:
			stats.active_peak = maxi(stats.active_peak,d.animals.size())
			costs.append(d.tick_us*.001)
			if previous!=d.animals.size():
				changes.append([i,d.animals.size()])
				previous = d.animals.size()
			for a in d.animals:
				actions[a.action] = actions.get(a.action,0)+1
		var now := Time.get_ticks_usec()
		samples.append((now-last)*.001)
		last = now
	samples.sort()
	costs.sort()
	stats.merge({"p50":samples[179],"p95":samples[341],"p99":samples[356],"max":samples[-1],"cpu":cpu/FRAMES,"gpu":gpu/FRAMES,"physics":physics/FRAMES,"ram":OS.get_static_memory_usage(),"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)})
	stats.script_ms = script_time/FRAMES
	if d:
		stats.actions = actions
		stats.changes = changes
		stats.wildlife = d.metrics()
		stats.director95 = costs[341]
		stats.director_max = costs[-1]
	if r.drifters:
		stats.horde = r.drifters.metrics()
	print("TRIAL ",JSON.stringify(stats))
	get_viewport().get_texture().get_image().save_jpg(output.path_join(key+".jpg"),.9)
