extends Node
## Fixed views in the deployed zones. Run as a standalone scene only.
const COVE := preload("res://tools/maps/woodlands/review.gd")
const BEND := preload("res://tools/maps/badlands/bend_review.gd")
const ELLIS := preload("res://tools/maps/badlands/review.gd")
const STOPS := {
	"woodlands":["forest","road","office","door","reverse","breach","distance","mill","creek","vault","relay","ridge","ford"],
	"badlands":["highway","rim","lounge","porch","entry","reverse","hall","narrows","guide","command","airstrip","return"]
}
const VALLEY := {
	"ford":[-2684,853,1.66,-2684,835,.41],
	"door":[-203.89,-2241.62,1.5,-202.91,-2237.6,375.55],
	"reverse":[-202.35,-2237.31,1.62,-203.8,-2242,375.56],
	"mill":[515,470,1.66,547,422,5.0], "creek":[597,411,1.66,575,421,1.5],
	"vault":[-2432,-247,1.67,-2435,-255,1.3], "relay":[-2142,2410,1.66,-2120,2448,9.0]
}
var raid := Raid.new()
var cam: Camera3D
var args := OS.get_cmdline_user_args()
var folder: String
var region: String
var rows := {}
var grade: ZoneGrade
var hour := 10.25
var air
var seed_id := 1
var fixed_cover := 0.

func _ready() -> void:
	call_deferred("_survey")

func _survey() -> void:
	folder = args[0]
	region = args[1]
	fixed_cover = .81 if args.has("front") else 0.
	for arg in args.slice(2):
		if arg.begins_with("seed="):
			seed_id = arg.get_slice("=",1).to_int()
		if arg.begins_with("hour="):
			hour = arg.get_slice("=",1).to_float()
		if arg.begins_with("cover="):
			fixed_cover = clampf(arg.get_slice("=",1).to_float(),0.,1.)
	DirAccess.make_dir_recursive_absolute(folder)
	Profile.save_path = "user://atmosphere_review.json"
	Profile.new_profile()
	get_window().mode = Window.MODE_WINDOWED
	get_window().position = Vector2i(-5000,-5000)
	get_window().size = Vector2i(1280,720)
	var tier := "Low" if args.has("low") else "High"
	Game.settings.merge(Graphics.PRESETS[tier],true)
	Game.settings.merge({"show_fps":false,"post_fx":true,"psx":false,"blocky_upscale":false,
		"environment_detail":0,"upscaler":0,"grain":0.,"dither":0.,"scanlines":0.,"sharpen":0.},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await get_tree().process_frame
	var cond := Raid.roll_conditions(1,[],region)
	cond.merge({"seed":seed_id,"population":"none","weather":"fog" if args.has("front") else "clear","time":"day",
		"insertion":Raid.zone_insertion_ids(region)[0]},true)
	if region == "woodlands":
		cond.climate = ThermalDB.neutral_climate()
		cond.climate.merge({"id":"survey","humidity":.52},true)
	cond.climate.merge({"start_hour":hour,"wind":2.8,"precip":"","precip_rate":0.},true)
	var t := Time.get_ticks_msec()
	raid.headless_test = not args.has("live")
	raid.staged = args.has("live")
	if args.has("live"):
		if region=="woodlands":
			cond.climate.merge({"precip":"rain","precip_rate":.52,"front_start":-90.,"front_len":600.},true)
		var item := ItemStack.create("rifle_galil")
		var grid := InvGrid.new(12,12)
		var scope := ItemStack.create("part_scope_1_4x")
		grid.add_auto(scope)
		var error := WeaponParts.fit(item,scope,[grid])
		if not error.is_empty():
			push_error(error)
			get_tree().quit(4)
			return
		Profile.loadout.unequip("primary")
		Profile.loadout.equip("primary",item)
	raid.setup(cond)
	add_child(raid)
	while not raid.started and Time.get_ticks_msec()-t < 180000:
		await get_tree().process_frame
	if not raid.started:
		get_tree().quit(2)
		return
	var meta := {"load_ms":Time.get_ticks_msec()-t,"conditions":cond,"tier":tier,
		"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),
		"engine":Engine.get_version_info().string,"resolution":str(get_window().size),
		"scale":get_viewport().scaling_3d_scale,"args":args.slice(1),"frames":rows}
	print("LOAD ",meta.load_ms)
	if args.has("live"):
		await _play(meta)
		return
	raid.zone.get_node("DayCycle").set_process(false)
	raid.player.set_physics_process(false)
	raid.player.visible = false
	raid.zone.set_physics_process(false)
	cam = Camera3D.new()
	add_child(cam)
	cam.far = 16000
	cam.fov = 65
	cam.current = true
	grade = raid.zone.grade
	grade.set_process(false)
	air = raid.zone.get("atmosphere")
	if args.has("no_grade"):
		grade.env.adjustment_enabled = false
	if args.has("no_fog"):
		grade.env.fog_enabled = false
		Game.settings.haze = false
	if args.has("no_ao"):
		grade.env.ssao_enabled = false
	if args.has("no_clouds") and air:
		raid.zone._sky.set_shader_parameter("show_clouds",false)
		air.cast_shadows = false
	if args.has("no_particles"):
		grade._drift.visible = false
		grade._dust.visible = false
		if region=="badlands":
			for child in raid.zone.get_children():
				if child is MultiMeshInstance3D and child.material_override == raid.zone.dust:
					child.visible = false
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	for key: String in STOPS[region]:
		if key == "ford" and not args.has("series") and not args.has("ford"):
			continue
		if args.has("select") and not args.has(key):
			continue
		if region == "woodlands":
			_cove(key)
		else:
			await _bend(key)
		for frame in 55:
			await RenderingServer.frame_post_draw
		await _frame(key,"clear",hour,fixed_cover)
		if args.has("range") and key in ["distance","rim"]:
			await _range_check(key)
		if args.has("series") and air and key in ["road","ford","guide","highway"]:
			for second in [0.,35.,70.,105.,140.,180.]:
				var ramp := smoothstep(0.,140.,second)
				await _frame(key,"front_%03d" % int(second),hour+second/300.,.14+.82*ramp,second)
			air.storm = 0.
			air.wind = 2.8
			air.wet = 0.
			air.humidity = .52 if region=="woodlands" else .18
		if args.has("walk") and key in ["door","porch"]:
			await _passage(key)
		if args.has("matrix") and key in ["forest","road","office","distance","creek","highway","rim","lounge","guide","command"]:
			await _frame(key,"broken",hour,.48)
			await _frame(key,"overcast",hour,1.)
			await _frame(key,"gold",17.95,.18)
			await _frame(key,"night",23.,.18)
		var file := FileAccess.open(folder.path_join("manifest.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(meta,"\t"))
		file.close()
	if args.has("resume"):
		grade.set_process(true)
		raid.zone.get_node("DayCycle").set_process(true)
		for frame in 120:
			await RenderingServer.frame_post_draw
		print("RESUMED ",grade._sky_time," ",raid.thermal.sim_time)
	raid.abandon()
	assert(raid.finished and raid.has_meta("result"))
	raid.queue_free()
	await get_tree().process_frame
	get_tree().quit()

func _cove(key: String) -> void:
	var v: Array = VALLEY.get(key,COVE.VIEWS.get(key))
	var terrain: DemTerrain = raid.zone.terrain
	cam.position = Vector3(v[0],terrain.height_at(v[0],v[1])+v[2],v[1])
	var y: float = v[5]
	if key in ["mill","creek","vault","relay","ford"]:
		y += terrain.height_at(v[3],v[4])
	cam.look_at(Vector3(v[3],y,v[4]))
	terrain._show_ground(Vector2(v[0],v[1]),DemTerrain.SPLIT)

func _bend(key: String) -> void:
	var land = raid.zone.land
	if key == "return":
		cam.position = raid.zone.player_spawn.origin + Vector3.UP*1.66
		var radio: Array = raid.zone.plan.radios["return_ellis_apron"]
		cam.look_at(Vector3(radio[0],cam.position.y-.45,radio[1]))
		land.focus(cam.position)
	elif BEND.HOME_VIEWS.has(key) or key == "reverse":
		var lot: Dictionary = raid.zone.plan.buildings.cottage
		var xf := Transform3D(Basis(Vector3.UP,deg_to_rad(lot.yaw)),Vector3(lot.anchor[0],lot.floor_y,lot.anchor[1]))
		var v: Array = BEND.HOME_VIEWS.get(key,[6.64,1.65,6.51,6.8,1.5,12.])
		cam.position = xf*Vector3(v[0],v[1],v[2])
		cam.look_at(xf*Vector3(v[3],v[4],v[5]))
		land.focus(cam.position)
	else:
		var v: Array = BEND.BUILT_RIM if key=="rim" else ELLIS.STREET.get(key,BEND.VIEWS.get(key))
		land.focus(Vector3(v[0],238. if key=="rim" else 0.,v[1]))
		await get_tree().physics_frame
		await get_tree().physics_frame
		var ray := PhysicsRayQueryParameters3D.create(Vector3(v[0],900.,v[1]),Vector3(v[0],-30.,v[1]),1)
		ray.exclude = [raid.player.get_rid()]
		var hit := cam.get_world_3d().direct_space_state.intersect_ray(ray)
		assert(not hit.is_empty(),key)
		cam.position = hit.position+Vector3.UP*v[2]
		cam.look_at(cam.position+Vector3(v[3]-v[0],0,v[4]-v[1]).normalized()+Vector3.UP*v[5])

func _passage(key: String) -> void:
	var start := Vector3(-203.89,375.85,-2242.7)
	var end := Vector3(-203.89,375.85,-2238.2)
	if region=="badlands":
		var home: Node3D = raid.zone.get_node("Districts/cottage")
		start = home.to_global(Vector3(6.75,1.66,12.4))
		end = home.to_global(Vector3(6.75,1.66,5.8))
	for side in ["in","out"]:
		for step in 6:
			cam.position = start.lerp(end,step*.2)
			cam.look_at(end+start.direction_to(end)*2.4+Vector3.DOWN*.32)
			await _frame(key,side+str(step),hour,0.)
		var swap := start
		start = end
		end = swap

func _frame(key: String, state: String, clock: float, cover: float, seconds := -1.) -> void:
	grade._sky_time = 24.
	if air:
		air.cover = cover
		air.elapsed = 24.
		if seconds >= 0.:
			air.elapsed = seconds
			air.storm = smoothstep(.2,.94,cover)
			air.wind = (1.6+cover*4.2) if region=="badlands" else (2.8-cover*1.6)
			air.wet = .82*smoothstep(.5,1.,cover) if region=="woodlands" and not args.has("no_wet") else 0.
			air.humidity = .52+.41*air.storm if region=="woodlands" else .18
			grade._sky_time = seconds*air.speed
	raid.zone.light_for_hour(clock)
	if state.begins_with("in") or state.begins_with("out"):
		for i in 12:
			grade._process(1./30.)
	else:
		grade.snap()
	# Survey-only aerials expose the actual ground geometry. Keep the
	# ordinary weather capture and restore the environment after the shot.
	var survey_view := region=="woodlands" and state=="survey" and args.has("regional-roads")
	var prior_fog: bool = grade.env.fog_enabled
	var prior_haze: bool = grade.env.volumetric_fog_enabled
	if survey_view:
		grade.env.fog_enabled = false
		grade.env.volumetric_fog_enabled = false
	for i in (15 if args.has("preview") else 32):
		await RenderingServer.frame_post_draw
	var rid := get_viewport().get_viewport_rid()
	var times: Array[float] = []
	var start := Time.get_ticks_usec()
	for i in (100 if state=="clear" and not args.has("preview") else 4):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-start)*.001)
		start = now
	times.sort()
	var env := grade.env
	var label := key+"_"+state
	rows[label] = {"eye":str(cam.position),"basis":str(cam.basis),"fov":cam.fov,"hour":clock,
		"sky_time":grade._sky_time,"wind":air.wind if air else 2.8,"wet":air.wet if air else 0.,
		"storm":air.storm if air else 0.,"shadow_range":raid.zone._sun.directional_shadow_max_distance,
		"cover":cover,"room":grade._room_mood,"exposure":env.tonemap_exposure,"fog":env.fog_density,
		"ambient":env.ambient_light_energy,"sun":raid.zone._sun.light_energy,
		"median_ms":times[times.size() >> 1],"samples":times.size(),"mean_ms":times.reduce(func(a,b): return a+b,0.)/times.size(),
		"p95":times[ceili(times.size()*.95)-1],"p99":times[ceili(times.size()*.99)-1],"worst":times.back(),
		"gpu_ms":RenderingServer.viewport_get_measured_render_time_gpu(rid),
		"cpu_ms":RenderingServer.viewport_get_measured_render_time_cpu(rid),
		"calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)}
	var image := get_viewport().get_texture().get_image()
	if state.begins_with("range"):
		var contrast := {}
		for pair in targets:
			var values := []
			for point in targets[pair]:
				var pixel := Vector2i(cam.unproject_position(point))
				values.append(image.get_pixelv(pixel).get_luminance())
			contrast[pair] = values
		rows[label].swatches = contrast
	if image.save_jpg(folder.path_join(label+".jpg"),.94) != OK:
		push_error(label)
		get_tree().quit(3)
	print("CAPTURE ",label," ",cam.position," ",grade._room_mood)
	if survey_view:
		grade.env.fog_enabled = prior_fog
		grade.env.volumetric_fog_enabled = prior_haze

## Staged load with the normal player, thermal system, HUD and audio.
## Always isolated from the player's profile and never called from gameplay.
func _play(meta: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player := raid.player
	player.intent_override = DPMIntent.new()
	var outside := raid.zone as ZoneOutdoor
	var weather = outside.get("atmosphere")
	var bad := false
	if args.has("mute"):
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Ambience"),true)
	await get_tree().create_timer(1.8).timeout
	for shot in ["first","third","sights","low","restored"]:
		player.view.set_third_person(shot=="third")
		if shot=="sights":
			Input.action_press("aim")
		else:
			Input.action_release("aim")
		if shot in ["low","restored"]:
			Game.settings.merge(Graphics.PRESETS.Low if shot=="low" else Graphics.PRESETS.High,true)
			Graphics.apply(get_tree())
			Game.settings_changed.emit()
		await get_tree().create_timer(.95).timeout
		await RenderingServer.frame_post_draw
		var camera := get_viewport().get_camera_3d()
		var env := outside.grade.env
		var row := {"eye":str(camera.global_position),"camera":str(camera.name),
			"fov":camera.fov,"ads":player.weapons.ads_t,"scope":player.weapons.scope_overlay(),
			"clock":raid.thermal.sim_time,"cover":weather.cover,"wet":weather.wet,
			"wind":weather.wind,"air":raid._current_ambience_track,"haze":env.volumetric_fog_enabled,
			"shadow_m":outside._sun.directional_shadow_max_distance,"on_floor":player.is_on_floor(),
			"rain":raid.thermal.state.rain,"density":env.fog_density}
		rows[shot] = row
		print("PLAY ",shot," ",row)
		if shot=="sights" and row.scope<.9:
			bad = true
		if shot=="third" and camera!=player.view.chase:
			bad = true
		if shot=="low" and row.haze or shot=="restored" and not row.haze:
			bad = true
		if absf(weather.wet-raid.thermal.state.rain)>.025 or row.air.is_empty():
			bad = true
		if get_viewport().get_texture().get_image().save_jpg(folder.path_join(shot+".jpg"),.93)!=OK:
			bad = true
	var file := FileAccess.open(folder.path_join("manifest.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(meta,"\t"))
	file.close()
	raid.abandon()
	raid.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("EXIT ",region," raid cleared ",Game.raid==null," checks ",not bad)
	get_tree().quit(5 if bad or Game.raid!=null else 0)

# Fog transmission check in open air. Equal angular size at each distance.
# The unlit neutral pairs keep fog, tonemapping and the full camera path.
var targets := {}

func _range_check(key: String) -> void:
	var chart := Node3D.new()
	add_child(chart)
	for distance: int in [300,500,800]:
		var x := -.21 if distance == 300 else .21 if distance == 800 else 0.
		var axis := (cam.basis*Vector3(x,.048,-1.)).normalized()
		targets[distance] = []
		for side: int in [-1,1]:
			var card := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(.021,.044)*distance
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color("282828") if side < 0 else Color("dedede")
			quad.material = mat
			card.mesh = quad
			card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			card.basis = cam.basis
			card.position = cam.position + (axis+cam.basis.x*.011*side).normalized()*distance
			chart.add_child(card)
			targets[distance].append(card.position)
	await _frame(key,"range_clear",hour,0.)
	await _frame(key,"range_overcast",hour,1.)
	chart.free()
