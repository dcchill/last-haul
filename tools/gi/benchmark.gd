extends "res://tools/environment/regional.gd"
## Standalone, isolated user directory. Scene arguments: output, zone, profiles, repeats, cases.
const Audit := preload("res://tools/gi/audit.gd")
const PROFILES := {"off":0,"reference":2,"performance":1,"balanced":3,"high":4,"ultra":2}
const Glades := preload("res://tools/maps/everglades/review.gd")
const STORE := "res://Documentation/Environment/Photoreal/Woodlands/Phase2/survey.json"
var meta := {}
var rid: RID
var spawn: Transform3D
var session: Graphics.Session
var effective := {}
const SWEEP := {
	"half":{"half":true}, "r16":{"rays":16}, "r8":{"rays":8}, "c3":{"cascades":3}, "cell":{"cell":.4},
	"u8":{"update":8}, "u16":{"update":16}, "t20":{"converge":20}, "t30":{"converge":30},
	"open":{"occlusion":false}, "vertical":{"y":Environment.SDFGI_Y_SCALE_100_PERCENT}, "bias":{"bias":1.4}
}

func _survey() -> void:
	if args.size()<5 or not args[0].is_absolute_path() or args[1] not in Raid.ZONE_IDS or int(args[3])<=0 or not Graphics.GI.supported():
		push_error("Expected Forward+, absolute output directory, zone, variants, repetitions and cases")
		get_tree().quit(2)
		return
	for variant in args[2].split(","):
		if variant not in PROFILES and variant not in SWEEP:
			push_error("Unknown GI variant "+variant)
			get_tree().quit(2)
			return
	folder = args[0]
	region = args[1]
	DirAccess.make_dir_recursive_absolute(folder)
	Profile.save_path = "user://gi_test.json"
	Profile.new_profile()
	seed(714023)
	Game.settings.merge(Graphics.PRESETS.Ultra,true)
	Game.settings.merge({"show_fps":false,"psx":false,"post_fx":true,"upscaler":0,"fov":80.,
		"vsync":args.has("capped"),"fps_limit":60 if args.has("capped") else 0,"fps_background":0,"environment_detail":2,
		"gi_adaptive":args.has("adaptive"),"gi_target":120,"gi_floor":8,
		"render_scale":.77 if args.has("scaled") else 1.,"sdfgi":PROFILES.get(args[2].get_slice(",",0),2)},true)
	get_window().mode = Window.MODE_WINDOWED
	get_window().borderless = true
	get_window().position = Vector2i(-5000,-5000)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	await get_tree().process_frame
	rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var cond := Raid.roll_conditions(13,[],region)
	cond.merge({"population":"none","weather":"clear","time":"day","world_events":false},true)
	if region=="whiteout":
		cond.whiteout_clear = true
		cond.erase("climate")
	elif region=="woodlands":
		cond.climate = ThermalDB.neutral_climate()
		cond.climate.merge({"id":"survey","humidity":.52},true)
	if cond.has("climate"):
		cond.climate.merge({"start_hour":hour,"wind":2.8,"precip":"","precip_rate":0.},true)
	var start := Time.get_ticks_msec()
	raid.headless_test = true
	raid.setup(cond)
	add_child(raid)
	while not raid.started and Time.get_ticks_msec()-start<180000:
		await get_tree().process_frame
	if not raid.started:
		get_tree().quit(2)
		return
	var peds := "res://addons/peds/published/%s.res" % region
	var installed := false
	if ResourceLoader.exists(peds):
		var detail = preload("res://addons/peds/runtime.gd").new()
		raid.zone.add_child(detail)
		installed = detail.install(raid.zone,load(peds),2,raid.thermal)
	session = get_tree().get_first_node_in_group(Graphics.ENV_GROUP).get_node("RaidGI")
	if args.has("live"):
		await _live()
		return
	raid.zone.get_node("DayCycle").set_process(false)
	raid.player.set_physics_process(false)
	raid.player.visible = false
	raid.zone.set_physics_process(false)
	cam = Camera3D.new()
	add_child(cam)
	spawn = raid.player.camera.global_transform
	cam.global_transform = spawn
	cam.fov = 80
	cam.near = raid.player.camera.near
	cam.far = raid.player.camera.far
	cam.current = true
	grade = raid.zone.grade
	grade.set_process(false)
	air = raid.zone.atmosphere
	if region=="woodlands": archive = JSON.parse_string(FileAccess.get_file_as_string(STORE))
	if region=="whiteout": archive = LAYOUTS.views(raid.zone)
	if region=="everglades":
		var store := raid.zone.get_node("Buildings/Northwest/Bait & Tackle Marina Store") as Node3D
		for key in Glades.VIEWS:
			var xf := store.global_transform if key in ["marina","notices","store","office","desk"] else Transform3D.IDENTITY
			var v: Array = Glades.VIEWS[key]
			var a := xf*Vector3(v[0],1.65,v[1])
			var b := xf*Vector3(v[2],v[4],v[3])
			archive[key] = [a.x,a.y,a.z,b.x,b.y,b.z]
	meta = {"zone":region,"load_ms":Time.get_ticks_msec()-start,"conditions":cond,"settings":Graphics.PRESETS.Ultra.merged({"environment_detail":2,"render_scale":Game.settings.render_scale},true),
		"peds":installed,"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name(),
		"api":RenderingServer.get_video_adapter_api_version(),"engine":Engine.get_version_info().string,"debug":OS.is_debug_build(),
		"cpu":OS.get_processor_name(),"os":OS.get_name(),"revision":OS.get_environment("LH_GI_REVISION"),
		"resolution":str(get_viewport().size),"scale":get_viewport().scaling_3d_scale,"upscaler":get_viewport().scaling_3d_mode,
		"vsync":DisplayServer.window_get_vsync_mode(),"cap":Engine.max_fps,"far":cam.far,"args":args.slice(1),"frames":rows}
	print("GI LOAD ",meta.load_ms," ",meta.resolution," ",meta.gpu," ",cond.seed)
	_save("inventory",Audit.inspect(raid,cam.position))
	for rep in int(args[3]):
		var variants := args[2].split(",")
		for i in variants.size():
			var variant := variants[(i+rep)%variants.size()]
			Game.settings.sdfgi = PROFILES.get(variant,2)
			Graphics.apply(get_tree())
			_experiment(variant)
			for id in args[4].split(","):
				await _sample(id,variant,rep)
			if variant not in PROFILES:
				Graphics.GI.apply_environment(grade.env,session.profile)
				Graphics.GI.apply_global(session.profile)
				grade.env.sdfgi_normal_bias = 1.1
	_save("end_inventory",Audit.inspect(raid,cam.position))
	raid.abandon()
	get_tree().quit()

func _experiment(v: String) -> void:
	effective = session.profile.duplicate()
	if v not in SWEEP: return
	effective.merge(SWEEP[v],true)
	Graphics.GI.apply_global(effective)
	Graphics.GI.apply_environment(grade.env,effective)
	grade.env.sdfgi_use_occlusion = effective.get("occlusion",true)
	grade.env.sdfgi_y_scale = effective.get("y",Environment.SDFGI_Y_SCALE_75_PERCENT)
	grade.env.sdfgi_normal_bias = effective.get("bias",1.1)

func _sample(id: String, variant: String, rep: int) -> void:
	var key := id.get_slice("-",0)
	var state := id.get_slice("-",1)
	match key:
		"spawn": cam.transform = spawn
		"walk","drive","flight":
			cam.position = Vector3(-203.89,375.85,-2242.7) if key=="walk" else Vector3(-2141,224,256)
			cam.look_at(cam.position+Vector3.BACK if key=="walk" else cam.position+Vector3.LEFT)
			raid.zone.terrain._show_ground(Vector2(cam.position.x,cam.position.z),DemTerrain.SPLIT)
		_: await _place(key)
	grade._sky_time = 24.
	if air:
		air.elapsed = 24.
		air.cover = .97 if state in ["cloud","storm"] else 0.
		air.storm = float(state=="storm")
		air.wet = air.storm*.82
	if region=="whiteout":
		raid.zone.snow.precipitation = .72 if state=="snow" else 0.
		grade.base_density = .015 if state=="snow" else .00132
	var clock := 23. if state=="night" else (17.95 if state=="dusk" else hour)
	raid.zone.light_for_hour(clock)
	grade.snap()
	var label := "%s_%s_%d" % [variant,id,rep]
	var env := grade.env
	var origin := cam.transform
	var data := []
	var images: Array[PackedFloat32Array] = []
	var warm := 45 if args.has("quick") else 80
	var frames := 240 if key in ["walk","drive","flight"] else (40 if args.has("quick") else 100)
	var start := Time.get_ticks_usec()
	for i in range(-warm,frames):
		if i>=0:
			var f := float(i)/(frames-1)
			match key:
				"walk": cam.position = origin.origin + Vector3.BACK * (4.5*sin(f*PI))
				"drive": cam.position = origin.origin + Vector3.LEFT * (f*100.)
				"flight":
					cam.position = origin.origin + Vector3(-220*f,100*sin(f*PI),0)
					cam.rotation.x = -.45*sin(f*PI)
			if key in ["walk","drive","flight"]: grade._process(1./60.)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var gpu := RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var cpu := RenderingServer.viewport_get_measured_render_time_cpu(rid)
		data.append([i,(now-start)*.001,gpu if gpu>0 else null,cpu if cpu>0 else null,
			Performance.get_monitor(Performance.TIME_PROCESS)*1000.,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		start = now
		if args.has("settle") and i<0:
			# Readbacks stall the renderer. Use a separate visual run.
			var image := get_viewport().get_texture().get_image()
			image.resize(60,34,Image.INTERPOLATE_TRILINEAR)
			var small := image
			var levels := PackedFloat32Array()
			for y in small.get_height():
				for x in small.get_width():
					levels.append(small.get_pixel(x,y).get_luminance()*255.)
			images.append(levels)
			if i+warm in [0,4,14,29,warm-1]:
				_shot(label+"_jump_%02d"%(i+warm))
		if args.has("video") and key in ["walk","flight","drive"] and i>=0 and i%3==0:
			_shot(label+"_%03d"%i)
	rows[label] = {"controller":session.report(),"effective":effective,"far":cam.far,"eye":str(origin),"end":str(cam.transform),"hour":clock,"exposure":env.tonemap_exposure,
		"gi":env.sdfgi_enabled,"cascades":env.sdfgi_cascades,"cell":env.sdfgi_min_cell_size,"distance":env.sdfgi_max_distance,
		"room":grade._room_mood,"cover":air.cover if air else null,"wet":air.wet if air else null,
		"occlusion":env.sdfgi_use_occlusion,"y":env.sdfgi_y_scale,"bias":env.sdfgi_normal_bias,
		"overlap_upper_bound":Audit.overlap(raid,cam.position),"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),"data":data}
	if not images.is_empty():
		rows[label].settle_mae = _drift(images)
	if rep==0: _shot(label)
	_save("run",meta)
	print("GI SAMPLE ",label," ",data.back()," ",env.sdfgi_enabled)

# Mean absolute drift in output luma, including any sky, grain or wind.
func _drift(images: Array[PackedFloat32Array]) -> Array:
	var target := PackedFloat32Array()
	target.resize(images[0].size())
	for frame in images.slice(-10):
		for i in target.size():
			target[i] += frame[i]*.1
	var errors := []
	for frame in images:
		var total := 0.
		for i in target.size():
			total += absf(frame[i]-target[i])
		errors.append(total/target.size())
	return errors

func _shot(label: String) -> void:
	get_viewport().get_texture().get_image().save_jpg(folder.path_join(label+".jpg"),.96)

func _save(label: String, value: Dictionary) -> void:
	var file := FileAccess.open(folder.path_join(label+".json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(value))
	file.close()

# Exercise real cameras, input, physics and weather on a separate run. Record
# actual displacement since vehicle placement and simulation may vary.
func _live() -> void:
	var console := DevConsole.new()
	var trace := []
	var player := raid.player
	var result := {"conditions":raid.conditions,"zone":region,"samples":trace,"commands":[],
		"gpu":RenderingServer.get_video_adapter_name(),"engine":Engine.get_version_info().string,
		"resolution":str(get_viewport().size),"scale":get_viewport().scaling_3d_scale,
		"args":args.slice(1),"revision":OS.get_environment("LH_GI_REVISION"),"target":Game.settings.gi_target,"floor":Game.settings.gi_floor}
	var landing := args.has("landing")
	if landing:
		# Level meadow beside the driving route, clear of the ridge canopy.
		var terrain: DemTerrain = raid.zone.terrain
		var start := Vector3(-2240,terrain.height_at(-2240,256)+.25,256)
		terrain._ensure_solid(start,1,100)
		player.global_position = start
		player.reset_physics_interpolation()
		await get_tree().physics_frame
	var started := Time.get_ticks_usec()
	var length := 2400 if landing else 1440
	for i in length:
		if landing:
			match i:
				60: Input.action_press("flashlight")
				62: Input.action_release("flashlight")
				480: result.commands.append(console.run("helicopter"))
				510: Input.action_press("aircraft_climb")
				1370: Input.action_release("aircraft_climb")
				1260:
					if player.aircraft_view: player.aircraft_view.toggle()
				1450: Input.action_press("aircraft_descend")
				2280: Input.action_release("aircraft_descend")
				2320: result.commands.append(console.run("helicopter exit"))
		else:
			_drive_and_fly(i,player,console,result)
		await RenderingServer.frame_post_draw
		var eye := get_viewport().get_camera_3d()
		if not eye: continue
		var now := Time.get_ticks_usec()
		var gpu := RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var agl := player.aircraft.flight.agl if player.aircraft else NAN
		var report := session.report()
		if player.vehicle:
			report.engine = player.vehicle.drive.engine_running
			report.kmh = player.vehicle.speed_kmh()
			report.lights = player.vehicle.lights_on
		if player.aircraft:
			report.grounded = player.aircraft.flight.grounded
			report.rpm = player.aircraft.flight.rpm
		trace.append([i,(now-started)*.001,gpu if gpu>0 else null,str(eye.get_path()),str(eye.global_position),
			report,agl if is_finite(agl) else null])
		started = now
		if i in [100,210,315,460,720,820,1040,1340,1439,1650,1900,2250,2399]:
			_shot("live_%04d"%i)
			_save("live",result)
	console.free()
	raid.abandon()
	get_tree().quit()

func _drive_and_fly(i: int, player: Player, console: DevConsole, result: Dictionary) -> void:
	match i:
		30: Input.action_press("move_forward")
		90: Input.action_release("move_forward")
		120: result.commands.append(console.run("vehicle"))
		126: Input.action_press("vehicle_ignition")
		128: Input.action_release("vehicle_ignition")
		150: Input.action_press("vehicle_lights")
		152: Input.action_release("vehicle_lights")
		160: Input.action_press("vehicle_throttle")
		230:
			if player.vehicle_view: player.vehicle_view.toggle()
		340:
			Input.action_release("vehicle_throttle")
			Input.action_press("vehicle_handbrake")
		420:
			Input.action_release("vehicle_handbrake")
			result.commands.append(console.run("vehicle exit"))
		480: result.commands.append(console.run("helicopter"))
		510: Input.action_press("aircraft_climb")
		750:
			if player.aircraft_view: player.aircraft_view.toggle()
		850:
			Input.action_release("aircraft_climb")
			Input.action_press("aircraft_pitch_down")
		975:
			if player.aircraft_view: player.aircraft_view.toggle()
		1050:
			Input.action_release("aircraft_pitch_down")
			Input.action_press("aircraft_descend")
		1370:
			Input.action_release("aircraft_descend")
			result.commands.append(console.run("helicopter exit"))
