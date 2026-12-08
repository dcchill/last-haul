extends Node3D
## Isolated real-game preview and acceptance harness; never enters a raid or production map.
var building: Node3D
var player: Player
var package := ""
var evidence := ""
var failures: Array = []
var checks := 0
var testing := false
var shots := false
var environment: WorldEnvironment

func _ready() -> void:
	Profile.save_path = "user://building_studio_review_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Game.settings.post_fx = false
	ScreenFx.apply()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--package="): package = arg.trim_prefix("--package=")
		if arg.begins_with("--evidence="): evidence = arg.trim_prefix("--evidence=")
		if arg=="--test": testing = true
		if arg=="--shots": shots = true
	if package.is_empty():
		var report: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://Documentation/development/Building Studio/evidence/phase03_gui.json"))
		if report is Dictionary: package = report.get("export",{}).get("output","")
	if package.is_empty() or not FileAccess.file_exists(package.path_join("building.tscn")):
		printerr("Specify --package=<exported directory> or run the Studio GUI house fixture first.")
		get_tree().quit(1)
		return
	building = load(package.path_join("building.tscn")).instantiate()
	add_child(building)
	_setup_environment()
	for rect in [Rect2(-4,-4,18,4),Rect2(-4,7,18,4),Rect2(-4,0,4,7),Rect2(10,0,4,7)]:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(rect.size.x,0.2,rect.size.y)
		mesh.material = Mats.still("pbr_concrete_grey")
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.position = Vector3(rect.get_center().x,-0.1,rect.get_center().y)
		add_child(instance)
		var body := StaticBody3D.new()
		body.position = instance.position
		body.set_meta("surface","concrete")
		var shape := BoxShape3D.new()
		shape.size = mesh.size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		add_child(body)
	player = Player.new()
	player.setup(Profile.loadout,Profile.character)
	player.position = Vector3(3,0.05,-2)
	player.rotation.y = PI
	add_child(player)
	if testing or shots:
		player.input_enabled = false
		player.intent_override = DPMIntent.new()
		if shots: _capture_only.call_deferred()
		else: _test.call_deferred()
	else:
		Game.set_mouse_captured(true)
		var layer := CanvasLayer.new()
		var hint := Label.new()
		hint.text = "BUILDING STUDIO REVIEW | WASD walk | E interact | Esc release mouse | F8 effects"
		hint.position = Vector2(18,18)
		layer.add_child(hint)
		add_child(layer)

func _setup_environment() -> void:
	environment = WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.35,0.42,0.48)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.68,0.75,0.82)
	environment.environment.ambient_light_energy = 0.6
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-30,0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	add_child(sun)

func _capture_only() -> void:
	await ticks(3)
	await _captures()
	print("BUILDING_CAPTURE_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"): Game.set_mouse_captured(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED)

func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok: failures.append(text); printerr("FAIL ",text)

func ticks(count: int) -> void:
	for i in count: await get_tree().physics_frame

func put(p: Vector3) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	player._yaw = 0
	player.intent_override.move = Vector2.ZERO
	player.intent_override.yaw = 0
	await ticks(15)

func walk_to(target: Vector2, limit := 220) -> bool:
	for i in limit:
		var offset := target-Vector2(player.position.x,player.position.z)
		if offset.length()<0.13:
			player.intent_override.move = Vector2.ZERO
			return true
		player.intent_override.move = offset.normalized()*minf(1,offset.length()*2)
		player.intent_override.yaw = 0
		await ticks(1)
	player.intent_override.move = Vector2.ZERO
	return false

func _test() -> void:
	await ticks(3)
	var completed := false
	completed = await _checks()
	check(completed,"Game acceptance harness reached completion")
	var report := {"ok":failures.is_empty(),"checks":checks,"failures":failures,"package":package,
		"player_radius":player.dpm.cfg.capsule_radius,"player_height":player.dpm.cfg.stand_height,
		"scope":"Real Player/DPM, door interaction, opening collision and navigation in isolated exported house; no raid AI or production placement acceptance"}
	if not evidence.is_empty():
		var file := FileAccess.open(evidence.path_join("phase03_game.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(report,"\t"))
		file.close()
	print("BUILDING_GAME_RESULT ",JSON.stringify(report))
	get_tree().quit(0 if failures.is_empty() else 1)

func _checks() -> bool:
	check(building.get_script()==null,"Export root has no Studio runtime script")
	var doors: Array = building.get_node("Doors").get_children()
	check(doors.size()==5,"Five real game door instances")
	for door in doors:
		check(door is Door and door.panel!=null,"Exported door initializes existing interaction/collision")
		check(door.panel.collision_layer==64,"Door retains game collision layer")
	var front: Door = doors[0]
	await put(Vector3(3,0.05,-1))
	var entered := await walk_to(Vector2(3,1),90)
	check(not entered and player.position.z<0,"Closed native door blocks real controller")
	check(front.get_prompt(player)=="Open door","Existing interaction prompt works")
	front.interact(player)
	await ticks(40)
	check(front.is_open,"Player interaction opens real Door")
	var crossed := await walk_to(Vector2(3,2))
	check(crossed,"Real controller enters through exported door and clear frame: "+str(player.position))
	if not crossed:
		print("CONTROLLER_DIAGNOSTIC ",JSON.stringify({"position":str(player.position),"velocity":str(player.velocity),"yaw":player._yaw,"door":str(front.transform),"panel":str(front.panel.transform),"dead":player.dead,"action":player.dpm.state.action}))
		for i in player.get_slide_collision_count(): print("BLOCKING_COLLIDER ",player.get_slide_collision(i).get_collider())
		return false
	for door: Door in doors:
		if not door.is_open: door.interact(player)
	await ticks(40)
	for route in [[Vector2(5,2),Vector2(7,2),Vector2(8,2)],[Vector2(8,3),Vector2(8,5.5)],
		[Vector2(8,2),Vector2(3,2),Vector2(2,3),Vector2(2,5.5)]]:
		for target: Vector2 in route:
			check(await walk_to(target),"Player reaches route waypoint "+str(target))
	check(player.position.y>-0.05 and player.position.y<0.12,"Generated floor supports controller without an interior test-ground substitute")
	await put(Vector3(1,0.05,1))
	check(not await walk_to(Vector2(1,-2),90),"Solid exterior wall blocks passage away from door")
	var space := get_world_3d().direct_space_state
	for ray in [[Vector3(3,1.3,-1),Vector3(3,1.3,1),false],[Vector3(8,1.5,-1),Vector3(8,1.5,1),true],
		[Vector3(3,2.6,-1),Vector3(3,2.6,1),true]]:
		var query := PhysicsRayQueryParameters3D.create(ray[0],ray[1],1)
		var hit := space.intersect_ray(query)
		check((not hit.is_empty())==ray[2],"Opening/header/glazing collision ray "+str(ray[0]))
	await _navigation_checks()
	if DisplayServer.get_name()!="headless" and not evidence.is_empty():
		await _captures()
	return true

func _navigation_checks() -> void:
	var region := NavigationRegion3D.new()
	var navigation := Raid._nav_template()
	navigation.filter_baking_aabb = AABB(Vector3(-3,-1,-3),Vector3(16,7,13))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(navigation,source,self)
	NavigationServer3D.bake_from_source_geometry_data(navigation,source)
	print("NAVIGATION_DIAGNOSTIC ",JSON.stringify({"source_faces":source.get_vertices().size(),"polygons":navigation.get_polygon_count()}))
	region.navigation_mesh = navigation
	add_child(region)
	await ticks(4)
	for target in [Vector3(3,0,2),Vector3(8,0,2),Vector3(3,0,5.5),Vector3(8,0,5.5)]:
		var path := NavigationServer3D.map_get_path(region.get_navigation_map(),Vector3(3,0,-2),target,true)
		print("NAV_PATH_DIAGNOSTIC ",str(target)," points=",path.size()," last=",str(path[-1]) if not path.is_empty() else "empty", " source=",str(NavigationServer3D.map_get_closest_point(region.get_navigation_map(),Vector3(3,0,-2)))," target=",str(NavigationServer3D.map_get_closest_point(region.get_navigation_map(),target)))
		check(path.size()>1 and path[-1].distance_to(target)<0.5,"Baked game navigation reaches "+str(target))

func _captures() -> void:
	player.visible = false
	player.set_physics_process(false)
	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 65
	add_child(camera)
	for view in ["exterior","interior","cutaway"]:
		if view=="exterior": camera.position = Vector3(-8,6,-10); camera.look_at(Vector3(5,1.6,3.5))
		if view=="interior": camera.position = Vector3(0.7,1.62,3.3); camera.look_at(Vector3(6,1.4,1.3))
		if view=="cutaway":
			for child in building.get_children():
				if child is MeshInstance3D and ("roof" in child.name or "ceiling" in child.name): child.visible = false
			camera.position = Vector3(-5,12,-7); camera.look_at(Vector3(5,0,3.5))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		check(get_viewport().get_texture().get_image().save_png(evidence.path_join("phase03_"+view+".png"))==OK,"Capture "+view)
