extends "res://tools/maps/woodlands/review.gd"
## Run with -- <output folder> [studio]. Uses the same timings as Woodlands.

func review() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	Profile.save_path = "user://survivor_review.json"
	Profile.new_profile()
	Game.settings.merge(Graphics.PRESETS.High, true)
	Game.settings.merge({"post_fx":true,"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0,"dither":0.0,"scanlines":0.0,"sharpen":0.0}, true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	var stage := Node3D.new()
	add_child(stage)
	var cam := Camera3D.new()
	stage.add_child(cam)
	var models: Array[SurvivorModel] = []
	var start := Time.get_ticks_msec()
	for i in 3:
		var m := SurvivorModel.create(SurvivorLook.default_look())
		stage.add_child(m)
		m.position.x = (i-1)*0.98
		m.rotation.y = PI
		models.append(m)
	print("BUILD ms ",Time.get_ticks_msec()-start)
	if args.has("studio"):
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("393a3b")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("c2c8d4")
		env.ambient_light_energy = 0.6
		cam.environment = env
		for a in [Vector3(-35,35,0),Vector3(-25,-145,0)]:
			var light := DirectionalLight3D.new()
			light.rotation_degrees = a
			light.shadow_enabled = true
			light.light_energy = 1.25
			add_child(light)
		get_viewport().msaa_3d = Viewport.MSAA_4X
	else:
		var raid := Raid.new()
		raid.headless_test = true
		var cond := Raid.roll_conditions(1, [], "woodlands")
		cond.merge({"insertion":"woodlands_northwest","time":"day","weather":"clear","climate":{}},true)
		raid.setup(cond)
		add_child(raid)
		while not raid.started:
			await get_tree().process_frame
		raid.zone.get_node("DayCycle").set_process(false)
		raid.zone.light_for_hour(9.5)
		raid.player.set_physics_process(false)
		raid.player.visible = false
		var terrain: DemTerrain = raid.zone.terrain
		var roads := RoadNetwork.load_default()
		stage.position = Vector3(-215,roads.nearest(-215,-2247).y + DemTerrain.ROAD_LIFT,-2247)
		stage.rotation.y = -PI/2
		for m in models:
			var p := m.global_position
			var road := roads.nearest(p.x,p.z)
			m.position.y = maxf(terrain.height_at(p.x,p.z),road.y + DemTerrain.ROAD_LIFT)-stage.position.y
		await settle(190)
	cam.current = true
	cam.fov = 24
	cam.position = Vector3(0,0.92,4.65)
	await settle(75)
	var label := "studio" if args.has("studio") else "day"
	save(folder,label)
	await measure(label)
	cam.position = Vector3(0.98,1.55,1.35)
	await settle(30)
	save(folder,label+"_close")
	models[1].rotation.y = PI * 0.62
	models[2].rotation.y = 0.0
	cam.position = Vector3(0,0.91,4.65)
	await settle(25)
	save(folder,label+"_views")
	for i in 3:
		var model := models[i]
		model.rotation.y = PI + (i-1)*0.65
		var j := model.stand_joints()
		j.pelvis.y -= 0.22
		j.curl_l = 0.7
		j.curl_r = 0.7
		j.torso = Basis(Vector3.RIGHT, -0.35)
		j.head_basis = Basis(Vector3.UP, 0.4)
		for side in ["l", "r"]:
			j["hip_"+side].y -= 0.22
			j["knee_"+side].z -= 0.25
			j["wrist_"+side] += Vector3(0,0.04,-0.25)
		model.apply(j)
	cam.position = Vector3(0,0.88,4.35)
	await settle(15)
	save(folder,label+"_bent")
	for model in models:
		model.apply(model.stand_joints())
		model.rotation.y = PI
	if args.has("studio"):
		cam.position = Vector3(-0.98,0.32,1.72)
		await settle(12)
		save(folder,"boots")
		for model in models:
			model.set_view_layers(PlayerBody.UPPER_LAYER)
			assert(model.lower_mesh != null)
		models[0].hide()
		models[2].hide()
		var survivor := models[1]
		var skel := survivor.skeleton
		var target := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("LeftHandMiddle1")).origin
		cam.look_at_from_position(target + Vector3(0.48, -0.065, 0.27), target, Vector3.UP)
		for amount in [0.0, 1.0]:
			var pose := survivor.stand_joints()
			pose.curl_l = amount
			survivor.apply(pose)
			await settle(15)
			save(folder, "hand_open" if amount == 0.0 else "hand_closed")
		for amount in [0.0, 1.0]:
			var pose := survivor.stand_joints()
			pose.wrist_r += Vector3(-0.09, 0.24, -0.3)
			pose.curl_r = amount
			survivor.apply(pose)
			await settle(5)
			target = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("RightHandMiddle1")).origin
			cam.look_at_from_position(target + Vector3(0.42, -0.28, 0.14), target, Vector3.UP)
			await settle(12)
			save(folder, "palm_open" if amount == 0.0 else "palm_closed")
		survivor.apply(survivor.stand_joints())
		cam.rotation = Vector3.ZERO
		cam.cull_mask = PlayerBody.FP_ONLY_LAYER
		cam.position = Vector3(0,1.64,0.22)
		cam.rotation.x = -1.37
		cam.fov = 55
		await settle(12)
		save(folder,"first_person")
		stage.hide()
		var creator := load("res://scripts/ui/character_creator.gd").new() as Control
		add_child(creator)
		creator.set("_spin",false)
		creator.set("_yaw",PI-0.26)
		await settle(15)
		save(folder,"creator")
		creator.free()
		stage.show()
		survivor.hide()
		cam.current = true
		cam.cull_mask = 2
		cam.rotation = Vector3.ZERO
		cam.fov = 80
		var hands := PlayerWeapons.ViewHands.new()
		cam.add_child(hands)
		for clip in ["Idle", "Punch_L", "Punch_R"]:
			hands.clips.play(clip)
			hands.clips.seek(hands.CONTACT, true)
			hands.clips.pause()
			await settle(8)
			save(folder,clip)
	else:
		stage.rotation.y = PI/2
		for m in models:
			m.position.x *= -1
		cam.position = Vector3(0,1.6,5)
		cam.rotation.x = -0.13
		await settle(50)
		save(folder,"sun")
		cam.position = Vector3(0,1.6,15)
		cam.rotation.x = -0.04
		cam.fov = 65
		await settle(40)
		save(folder,"distance")
		models[0].hide()
		models[1].hide()
		models[2].position = Vector3.ZERO
		stage.position = DemTerrain.OFFICE + Vector3(0.11,0,0.2)
		stage.rotation.y = -0.98
		cam.position = Vector3(0,1.53,1.65)
		cam.rotation.x = -0.15
		await settle(50)
		save(folder,"office")
	get_tree().quit()
