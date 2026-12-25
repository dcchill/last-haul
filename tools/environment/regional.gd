extends "res://tools/maps/atmosphere.gd"
## Reuse the atmosphere survey's instrumentation on all three deployed zones.
## The archive supplies positions only. No historical imagery enters a render.
const ALPINE := preload("res://tools/maps/whiteout/review.gd")
const LAYOUTS := preload("res://tools/maps/whiteout/layouts.gd")
const FIXED := {
	"badlands": ["rim","highway","airstrip","juniper","terrace","bank","channel","channel_margin","window_trail","feeder","103_clapboard","porch","lounge","laundry","150_inside"],
	"woodlands": ["valley","road","forest","understory","water","ford","creek","mill","door","office","farmhouse_clapboard","farmhouse_front","farmhouse_inside","ridge_cabin_inside","reverse"],
	"whiteout": ["valley","ridge","approach","cable","east","ice","north","staff","freight","array","near","thermal","mess","washup","recovery"]
}
# Two independent draws without replacement from each of four site strata.
const POOLS := {
	"badlands":[["curve","narrows","orchardst","cottonwood"],["quarry","plateau","fuel","canyon"],["records_lot","mercy_drive","billetstep","towerstep"],["108_inside","151_inside","162_inside","173_inside"]],
	"woodlands":[["verge","relay","vault"],["glade","stand","gap","slope"],["general_store_approach","chapel_approach","creek_cabin_approach"],["general_store_inside","meadow_cabin_inside","general_store_service","hardware_service"]],
	"whiteout":[["bridge","highstation","cooling","heat"],["west","south","hydro","icebank"],["ridge_office","plant","nave","array_path"],["ward","intake","briefing","twins"]]
}
const EXTRA := {
	"glade":[-2308,394,1.65,-2268,402], "stand":[-2881,-2054,1.65,-2900,-2060],
	"gap":[-2697,818,1.65,-2683,841], "slope":[1684,-2690,1.65,1610,-2620],
	"icebank":[424,-90,1.65,420,7,-98],"array_path":[-358,31,1.65,-347,224,2],
	"thermal":[1,89.8,184,9,91,174]
}
const STATES := {"badlands":["channel","highway","lounge"], "woodlands":["forest","road","office"], "whiteout":["valley","staff","mess"]}
const SAMPLE_SEED := 714023
var archive := {}
var selected := {}

func _survey() -> void:
	folder = args[0]
	region = args[1]
	DirAccess.make_dir_recursive_absolute(folder)
	Profile.save_path = "user://regional_survey.json"
	Profile.new_profile()
	var tier := "Low" if args.has("low") else ("High" if args.has("high") else "Ultra")
	Game.settings.merge(Graphics.PRESETS[tier],true)
	if args.has("fidelity-peds"):
		Game.settings["environment_detail"] = 2
	Game.settings.merge({"show_fps":false,"psx":false,"post_fx":true,"upscaler":0,"fov":80.},true)
	get_window().mode = Window.MODE_WINDOWED
	get_window().borderless = true
	var uhd := region=="badlands" and args.has("uhd")
	get_window().size = Vector2i(3840,2160) if uhd else Vector2i(1920,1080)
	get_window().position = Vector2i(-5000,-5000)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await get_tree().process_frame
	var cond := Raid.roll_conditions(13,[],region)
	cond.merge({"population":"none","weather":"clear","time":"day"},true)
	if region == "whiteout":
		cond.whiteout_clear = true
		cond.erase("climate")
	else:
		if region == "woodlands":
			cond.climate = ThermalDB.neutral_climate()
			cond.climate.merge({"id":"survey","humidity":.52},true)
		cond.climate.merge({"start_hour":hour,"wind":2.8,"precip":"","precip_rate":0.},true)
	var start := Time.get_ticks_msec()
	raid.headless_test = not args.has("walk")
	raid.staged = args.has("walk")
	if raid.staged:
		# Keep live weather and HUD. Suppress random event interruptions
		# during the short repeatable player and graphics-preset check.
		cond.world_events = false
		if region == "whiteout":
			# Exercise a naturally rolled falling-snow insertion. Record
			# the actual raid number, seed and forecast in the manifest.
			for roll in range(13,113):
				cond = Raid.roll_conditions(roll,[],region)
				if cond.climate.bands[0][1] == 2 and cond.time == "day":
					break
			cond.merge({"population":"none","whiteout_clear":true,"world_events":false},true)
		elif region == "woodlands" and args.has("market"):
			cond.weather = "clear"
		elif region == "woodlands":
			cond.climate.merge({"precip":"rain","precip_rate":.57,"front_start":-90.,"front_len":600.},true)
		else:
			cond.weather = "fog"
	if args.has("loading"):
		if args.has("live"):
			cond = Raid.roll_conditions(17,[],region)
		print("DEPLOY ",JSON.stringify(cond))
		await _loading(cond)
		return
	raid.setup(cond)
	add_child(raid)
	while not raid.started and Time.get_ticks_msec()-start < 180000:
		await get_tree().process_frame
	if not raid.started:
		get_tree().quit(2)
		return
	var order: Array = FIXED[region].duplicate()
	if args.has("support"):
		if region == "woodlands":
			order.append("vault")
		elif region == "badlands":
			order.append("command")
	var rng := RandomNumberGenerator.new()
	rng.seed = SAMPLE_SEED
	for pool: Array in POOLS[region]:
		var available := pool.duplicate()
		for i in 2:
			var key: String = available.pop_at(rng.randi_range(0,available.size()-1))
			selected[key] = pool
			order.append(key)
	var meta := {"load_ms":Time.get_ticks_msec()-start,"conditions":cond,"tier":tier,
		"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),
		"engine":Engine.get_version_info().string,"resolution":str(get_window().size),
		"scale":get_viewport().scaling_3d_scale,"args":args.slice(1),"frames":rows,
		"sample_seed":SAMPLE_SEED,"holdouts":selected}
	print("LOAD ",meta.load_ms," ",meta.resolution," ",meta.gpu," ",selected.keys())
	if raid.staged and region == "woodlands" and args.has("market"):
		await _market_walk(meta)
		return
	if raid.staged:
		await _walk(meta)
		return
	raid.zone.get_node("DayCycle").set_process(false)
	raid.player.set_physics_process(false)
	raid.player.visible = false
	raid.zone.set_physics_process(false)
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = Game.settings.fov
	cam.near = raid.player.camera.near
	cam.far = raid.player.camera.far
	cam.current = true
	grade = raid.zone.grade
	grade.set_process(false)
	air = raid.zone.atmosphere
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	if region == "whiteout":
		archive = LAYOUTS.views(raid.zone)
		archive.thermal = EXTRA.thermal
	elif region=="woodlands" and args.has("range"):
		archive = JSON.parse_string(FileAccess.get_file_as_string("res://Documentation/Environment/Photoreal/Woodlands/Phase2/survey.json"))
	else:
		for part in ["original","detail_before"]:
			var path := "res://Documentation/Environment/%s/%s_cameras.json" % [part,region]
			var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			for key in data:
				var p: Vector3 = str_to_var("Vector3"+data[key][0])
				var q: Vector3 = str_to_var("Vector3"+data[key][1])
				archive[key] = [p.x,p.y,p.z,q.x,q.y,q.z]
		if region == "badlands":
			archive.merge(JSON.parse_string(FileAccess.get_file_as_string("res://Documentation/Environment/Badlands/after/cameras.json")))
			# Keep the fixed and seeded review intact. Supplemental River Bend
			# stations use the same deployed raid and survey settings.
			if args.has("survey"):
				var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("cameras.json")))
				archive.merge(plan,true)
				order.assign(plan.keys())
				selected.clear()
			elif args.has("select"):
				for name: String in args.slice(2):
					if name not in order and (archive.has(name) or ELLIS.STREET.has(name) or BEND.VIEWS.has(name)):
						order.append(name)
	if region == "woodlands" and args.has("market"):
		order = ["general_store_approach","general_store_jamb","general_store_inside","general_store_stock"]
		selected.clear()
		archive.general_store_stock = [-2155.4,223.5,264.75,-2156.2,223.08,262.9]
		if args.has("inspect"):
			order.append_array(["general_store_side","general_store_receiving","general_store_roof","general_store_reverse","general_store_threshold"])
		var lot := raid.zone.get_node("Settlements/General Store")
		print("STORE ",lot.position," ",lot.storage_locations.size()," ",lot.bodies.keys())
		for x in [-5.,0.,5.,6.]:
			var levels := []
			for z in [5.,6.,7.,7.5,8.,9.,10.]:
				levels.append(snappedf(lot.land(x,z),.001))
			print("GRADE ",x," ",levels)
		print("RENDER ",grade.env.ssao_enabled," ",grade.env.ssil_enabled," ",grade.env.sdfgi_enabled)
	if region=="woodlands" and args.has("range"):
		selected.clear()
		order = preload("res://tools/environment/woodlands.gd").survey(raid.zone,archive,args)
	if region=="whiteout" and args.has("snowline"):
		selected.clear()
		order = preload("res://tools/environment/snowline.gd").survey(raid.zone,archive)
		if args.has("footings"):
			order = preload("res://tools/environment/snowline.gd").footings(raid.zone,archive)
	if region=="woodlands" and args.has("deane-review"):
		var views := {
			"deane_signal":[-2339.6,227.49,101.6,-2340.15,228.46,103.95],
			"button":[-2341.02,227.68,104.2,-2340.28,227.22,103.95],
			"east_head":[-2326.22,228.68,96.18,-2327.85,229.48,93.45],
			"post_foot":[-2328.01,228.25,108.59,-2327.11,226.86,107.],
			"truck":[-2334.26,226.73,135.75,-2330.94,226.05,139.8],
			"van":[-2350.33,227.7,98.57,-2356.6,227.,101.12],
			"cart":[-2346.82,228.13,113.68,-2346.28,227.14,110.33],
			"call":[-2339.88,227.46,102.83,-2340.15,227.03,103.95],
			"service_pole":[-2328.8,227.11,98.8,-2327.1,233.39,91.9],
			"service_eye":[-2328.8,228.58,98.8,-2327.1,233.39,91.9],
			"span_eye":[-2329.6,228.74,96.,-2327.,231.1,108.],
			"pole_run":[-2329.6,227.21,96.,-2327.,231.1,108.],
			"sedan":[-2333.68,227.37,106.94,-2330.84,226.65,111.2],
			"windshield":[-2332.27,227.43,109.32,-2330.72,226.81,110.71],
			"gutter":[-2338.78,227.52,103.5,-2339.74,225.9,104.39],
			"along":[-2339.3,227.54,105.,-2343.,228.76,119.],
		}
		archive.merge(views)
		order.append_array(views.keys())
		meta["route_revision"] = "deane-1"
	for key: String in order:
		if args.has("select") and not args.has(key):
			continue
		await _place(key)
		if region=="woodlands" and raid.zone.terrain.get("_aerial_active"):
			# Let the production worker queue settle before the aerial sample.
			for step in 260:
				await RenderingServer.frame_post_draw
				if raid.zone.terrain._streamed_at.distance_to(Vector2(cam.position.x,cam.position.z))<1.:
					break
		if region=="woodlands" and (args.has("district-rooms") or args.has("district-fronts") or args.has("site-fronts") or args.has("fidelity-recheck") or args.has("deane-review")):
			for step in 180:
				if raid.zone.district.complete:
					break
				await RenderingServer.frame_post_draw
			assert(raid.zone.district.complete)
		for frame in (24 if args.has("preview") else 65):
			await RenderingServer.frame_post_draw
		await _frame(key,"clear",hour,0.)
		if region=="woodlands" and args.has("regional-roads") and (key in ["regional_plan","valley_context","north_plan","fork_plan"] or key.begins_with("redevelopment_")):
			var density: float = grade.base_density
			grade.base_density = 0.
			await _frame(key,"survey",hour,0.)
			grade.base_density = density
		if region=="woodlands" and args.has("district"):
			var sample: Dictionary = rows[key+"_clear"]
			sample.nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
			sample.heap = Performance.get_monitor(Performance.MEMORY_STATIC)
			sample.textures = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
			sample.objects = Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
			sample.physics_ms = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.
			sample.active_bodies = Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)
			sample.pairs = Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)
			sample.resources = Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
			if raid.zone.district and raid.zone.district.complete:
				sample.cells = raid.zone.district.city._cells.stats()
		if region=="woodlands" and args.has("range") and key.ends_with("_evening"):
			await _frame(key,"west",16.35,.13)
		var check_state: bool = key in STATES[region] or (region=="woodlands" and args.has("recovery_states"))
		if args.has("diagnostic") and check_state:
			grade.env.adjustment_enabled = false
			await _frame(key,"plain",hour,0.)
			grade.env.adjustment_enabled = true
		if selected.has(key):
			cam.rotate_y(PI*.5)
			await _frame(key,"side",hour,0.)
		if args.has("market") and args.has("inspect") and key in ["general_store_approach","general_store_inside"]:
			await _frame(key,"gold",17.95,.18)
			await _frame(key,"night",23.,.18)
			await _frame(key,"overcast",hour,.95)
		if args.has("states") and check_state:
			await _frame(key,"gold",17.95,.18)
			await _frame(key,"night",23.,.18)
			if air:
				await _frame(key,"overcast",hour,.95)
			else:
				raid.zone.grade.base_density = .015
				raid.zone.snow.precipitation = .72
				await _frame(key,"snow",hour,0.)
				raid.zone.grade.base_density = .00132
				raid.zone.snow.precipitation = 0.
		if args.has("deane-review"):
			var sample: Dictionary = rows[key+"_clear"]
			sample.merge({"ssao":grade.env.ssao_enabled,"ssil":grade.env.ssil_enabled,
				"gi":grade.env.sdfgi_enabled,"haze":grade.env.volumetric_fog_density,
				"sky":grade.env.ambient_light_sky_contribution,"aa":get_viewport().msaa_3d,
				"taa":get_viewport().use_taa,"scale":get_viewport().scaling_3d_scale})
			if args.has("deane-controls"):
				await _deane_controls(key)
			if args.has("showers") and key in ["deane_corner","deane_signal","market_in","sedan"]:
				await _frame(key,"wet",hour,.95,24.)
				air.wet = 0.
				air.storm = 0.
				air.humidity = .52
		if region=="woodlands" and args.has("fidelity-weather"):
			# Reproduce a dry overcast and a genuinely wet surface state independently.
			air.wet = 0.
			air.storm = 0.
			await _frame(key,"overcast",hour,.87)
			await _frame(key,"wet",hour,.95,24.)
			air.wet = 0.
			air.storm = 0.
			air.humidity = .52
			await _frame(key,"twilight",18.45,.31)
			await _frame(key,"night",23.,.18)
			air.wet = 0.
			air.storm = 0.
		if region=="woodlands" and args.has("fidelity-fog"):
			air.front = true
			air.wet = 0.
			air.storm = .82
			await _frame(key,"fog",hour,.88)
			air.front = false
			air.storm = 0.
		var file := FileAccess.open(folder.path_join("manifest.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(meta,"\t"))
		file.close()
	raid.abandon()
	get_tree().quit()

func _place(key: String) -> void:
	if archive.has(key):
		var v: Array = archive[key]
		cam.position = Vector3(v[0],v[1],v[2])
		cam.look_at(Vector3(v[3],v[4],v[5]))
	elif region == "badlands":
		await _bend(key)
	elif region == "woodlands" and not EXTRA.has(key):
		_cove(key)
	else:
		var v: Array = EXTRA.get(key,ALPINE.VIEWS.get(key))
		var terrain = raid.zone.terrain
		cam.position = Vector3(v[0],terrain.height_at(v[0],v[1])+v[2],v[1])
		if region == "whiteout":
			cam.look_at(Vector3(v[3],v[4],v[5]))
		else:
			cam.look_at(Vector3(v[3],terrain.height_at(v[3],v[4])+1.15,v[4]))
	match region:
		"badlands": raid.zone.land.focus(cam.position)
		"woodlands": raid.zone.terrain._show_ground(Vector2(cam.position.x,cam.position.z),DemTerrain.SPLIT)
		"whiteout": raid.zone.stream_at(cam.position,true)


# Real raid input on an out-and-back route from the rolled insertion.
# Check the actual loading overlay and the first frames the player sees.
func _loading(cond: Dictionary) -> void:
	raid.free()
	var main := preload("res://scripts/core/main.gd").new()
	add_child(main)
	await get_tree().process_frame
	main.show_screen("raid",{"conditions":cond})
	raid = main.current
	var start := Time.get_ticks_msec()
	await RenderingServer.frame_post_draw
	var ok := get_viewport().get_texture().get_image().save_jpg(folder.path_join("loading.jpg"),.94)==OK
	while main.loading and Time.get_ticks_msec()-start < 180000:
		await RenderingServer.frame_post_draw
	if main.loading or not raid.started:
		get_tree().quit(2)
		return
	for tick in 12:
		if tick>0:
			await RenderingServer.frame_post_draw
		var eye := get_viewport().get_camera_3d()
		print("REVEAL ",region," ",tick," ",eye.global_position," feet ",raid.player.global_position," grounded ",raid.player.is_on_floor())
		var path := folder.path_join("visible_%02d.jpg" % tick)
		if get_viewport().get_texture().get_image().save_jpg(path,.94)!=OK:
			ok = false
	get_tree().quit(0 if ok else 5)

# Save the HUD, bodies, world-state clock and collision readout at one-second intervals.
func _walk(meta: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player := raid.player
	player.intent_override = DPMIntent.new()
	var start := player.global_position
	var yaw := player._yaw
	var passed := true
	for tick in 841:
		await get_tree().physics_frame
		if raid.finished:
			passed = false
			break
		if tick == 60 or tick == 420:
			player.intent_override.move = Vector2.UP
		if tick == 360 or tick == 720:
			player.intent_override.move = Vector2.ZERO
		if tick>=360 and tick<420:
			player._yaw = yaw + PI*smoothstep(360.,419.,tick)
		if tick == 720 or tick == 780:
			Game.settings.merge(Graphics.PRESETS.Low if tick == 720 else Graphics.PRESETS.High,true)
			Graphics.apply(get_tree())
			Game.settings_changed.emit()
		if tick%60 != 0:
			continue
		await RenderingServer.frame_post_draw
		var eye := get_viewport().get_camera_3d()
		var state := raid.thermal.state
		var id := "step_%02d" % (tick/60)
		var path := folder.path_join(id+".jpg")
		rows[id] = {"eye":str(eye.global_position),"basis":str(eye.global_basis),"fov":eye.fov,
			"foot":str(player.global_position),"from_start":player.global_position.distance_to(start),
			"grounded":player.is_on_floor(),"hour":state.hour,"snow":state.snow,"cloud":state.cloud,
			"wind":state.wind,"rain":state.rain,"simulation_s":raid.thermal.sim_time,
			"scale":get_viewport().scaling_3d_scale,"haze":raid.zone.grade.env.volumetric_fog_enabled,
			"ambient_track":raid._current_ambience_track}
		print(id," ",rows[id])
		if get_viewport().get_texture().get_image().save_jpg(path,.94)!=OK:
			passed = false
	var file := FileAccess.open(folder.path_join("manifest.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(meta,"\t"))
	file.close()
	if not raid.finished:
		raid.abandon()
	raid.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("EXIT ",region," clear ",Game.raid==null)
	get_tree().quit(0 if passed and Game.raid==null else 5)

# Start on Main Street, then use the normal player controller for the entire
# route. Run with --fixed-fps 60. The optional clip records every second tick.
func _market_walk(meta: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var diner := args.has("diner")
	var site := "Cove Diner" if diner else "General Store"
	var lot := raid.zone.get_node("Settlements/"+site) as Node3D
	var player := raid.player
	var terrain: DemTerrain = raid.zone.terrain
	var start := lot.to_global(Vector3(0.,.17,9.18) if diner else Vector3(4.64,.17,13.81))
	terrain._ensure_solid(start,1,100)
	terrain._show_ground(Vector2(start.x,start.z),DemTerrain.SPLIT)
	player.intent_override = DPMIntent.new()
	player.global_position = start
	player.velocity = Vector3.ZERO
	player._yaw = lot.rotation.y + .51
	player.dpm.state.body_yaw = player._yaw
	player.reset_physics_interpolation()
	for i in 150:
		await get_tree().physics_frame
	var points := [
		[1.5,9.72,.28],[0.,7.72,0.],[0.,4.46,-.08],[0.,2.16,.29],
		[0.,.18,-1.19],[0.,-3.36,-.68],[3.12,-3.34,-1.59],[3.16,2.38,-3.],
		[.04,2.41,1.75],[-3.27,2.45,.96],[-3.27,-3.32,-.52],
		[.01,-3.32,-1.68],[0.,2.38,-2.86],[0.,6.,-3.14],[0.,8.85,-3.14],
		[7.4,9.24,-2.],[9.8,4.,.32],[9.8,-8.6,.82],[.3,-8.6,2.],
	]
	if diner:
		points = [
			[0.,7.68,0.],[0.,5.78,0.],[0.,4.05,-.08],[0.,2.16,.29],
			[0.,.18,-1.19],[1.03,.18,-1.19],[2.31,0.,-1.58],[2.31,-1.69,-1.58],
			[2.31,-2.78,-1.58],[.04,-2.98,-.06],[0.,-3.7,.55],
			[-3.42,-3.7,.96],[-3.42,-1.33,1.47],[-3.42,2.49,1.47],
			[0.,2.78,-2.86],[0.,6.,-3.14],[0.,8.85,-3.14],
		]
	var tick := 0
	var frame := 0
	var ok := true
	var visited := false
	for i in points.size():
		if i == 2 or i == 14:
			player.view.set_third_person(i == 14)
		var point: Array = points[i]
		var target := lot.to_global(Vector3(point[0],0,point[1]))
		var path := raid.routes.path(raid.get_world_3d().navigation_map,player.global_position,target)
		var reached := false
		for step in 480:
			await get_tree().physics_frame
			var diff := target-player.global_position
			diff.y = 0.
			var theta := wrapf(lot.rotation.y+point[2]-player._yaw,-PI,PI)
			player._yaw += clampf(theta*.073,-.042,.042)
			player._pitch = lerpf(player._pitch,-.195 if i in [4,5,7,10,11] else -.049,.054)
			var wish := diff.rotated(Vector3.UP,-player._yaw)
			var speed := .64 if i<12 else .91
			player.intent_override.move = Vector2(wish.x,wish.z).limit_length(speed)
			if diff.length()<.14:
				player.intent_override.move = Vector2.ZERO
				reached = absf(theta)<.055 and player.is_on_floor()
			if args.has("clip") and tick%2==0 and i<=14:
				await RenderingServer.frame_post_draw
				var out := folder.path_join("walk_%04d.jpg"%frame)
				if get_viewport().get_texture().get_image().save_jpg(out,.95)!=OK:
					ok = false
				frame += 1
			tick += 1
			if reached:
				break
		var position_local := lot.to_local(player.global_position)
		var label := "point_%02d"%i
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			if get_viewport().get_texture().get_image().save_jpg(folder.path_join(label+".jpg"),.94)!=OK:
				ok = false
		rows[label] = {"feet":str(position_local),"eye":str(player.camera.global_position),
			"grounded":player.is_on_floor(),"reached":reached,"route_samples":path.size(),"tick":tick}
		print("DINER WALK " if diner else "STORE WALK ",label," ",rows[label])
		if raid.zone.current_building>=0:
			visited = visited or raid.zone.map_data.buildings[raid.zone.current_building].name==site
		if raid.finished or not reached or path.is_empty() or path[-1].distance_to(target)>.5:
			ok = false
			break
	meta.visited = visited
	meta.clip_frames = frame
	var file := FileAccess.open(folder.path_join("manifest.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(meta,"\t"))
	file.close()
	print("DINER WALK completed " if diner else "STORE WALK completed ",ok," visited ",visited," ticks ",tick)
	if not raid.finished:
		raid.abandon()
	raid.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0 if ok and visited else 1)


# Only after the ordinary capture. The grade clock is already stopped by the survey.
func _deane_controls(key: String) -> void:
	var env := grade.env
	var sun: DirectionalLight3D = raid.zone._sun
	var site: Node3D = raid.zone.district.city.buildings.main_1801.host
	var lights := {}
	for light: Light3D in site.find_children("*","Light3D",true,false):
		if light.is_visible_in_tree():
			lights[str(light.position)] = [light.light_energy,light.shadow_enabled,light.light_bake_mode]
	var geometry := {}
	var glowing := 0
	for node: MeshInstance3D in site.find_children("*","MeshInstance3D",true,false):
		if not node.mesh or not node.is_visible_in_tree():
			continue
		var slots := {}
		for i in node.mesh.get_surface_count():
			var mat := node.get_active_material(i)
			if mat is BaseMaterial3D and mat.emission_enabled:
				glowing += 1
			if mat is ShaderMaterial:
				if mat.shader==Mats.FLAT_SHADER and mat.get_shader_parameter("emission_energy"):
					glowing += 1
				slots[mat.resource_name] = mat.shader.resource_path
		if node.name in [&"Deck",&"Glazing",&"Shell",&"Interiors",&"Ceiling",&"Roof",&"Sashes"]:
			geometry[str(node.name)] = [node.cast_shadow,node.gi_mode,slots]
	rows[key+"_clear"].diagnosis = {"active":lights,"glowing_slots":glowing,"surfaces":geometry,
		"reflections":env.reflected_light_source,"ambient_source":env.ambient_light_source,
		"tonemap":env.tonemap_mode,"attributes":str(cam.attributes),"sun_axis":str(sun.basis.z),
		"bias":sun.shadow_bias,"normal_bias":sun.shadow_normal_bias,"ssr":env.ssr_enabled,
		"ao":[env.ssao_radius,env.ssao_intensity,env.ssao_light_affect,env.ssao_ao_channel_affect]}
	var swatches := Node3D.new()
	cam.add_child(swatches)
	for i in 4:
		var ball := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = .105
		mesh.height = .21
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("767676") if i<2 else Color("dedede")
		mat.roughness = [.55,.95,.18,.075][i]
		mat.metallic = float(i==2)
		if i==3:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = .21
		mesh.material = mat
		ball.mesh = mesh
		ball.position = Vector3((i-1.5)*.26,-.19,-1.08)
		swatches.add_child(ball)
	await _frame(key,"swatches",hour,0.)
	swatches.free()
	# Isolate specular environment and window contribution, preserving the real shell.
	var source := env.reflected_light_source
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	await _frame(key,"no_sky_reflection",hour,0.)
	env.reflected_light_source = source
	var daylight: Array = raid.zone.district.deane.spill
	for lamp in daylight:
		lamp.visible = false
	await _frame(key,"no_windows",hour,0.)
	for lamp in daylight:
		lamp.visible = true
	var static_sun := sun.visible
	sun.visible = false
	await _frame(key,"no_sun",hour,0.)
	sun.visible = static_sun
	if key.begins_with("market_"):
		# Test a lower solar angle against the canopy. Compare the result
		# with its source removed, keeping the diffuse window response.
		await _frame(key,"early",8.,0.)
		sun.visible = false
		await _frame(key,"early_sky",8.,0.)
		sun.visible = static_sun
