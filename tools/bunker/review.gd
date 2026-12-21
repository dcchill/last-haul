extends Node3D
## Render a live-controller walkthrough and evidence: -- <output_directory> [capture_only]

var player: Player
var bunker: Node3D
var out := "res://Documentation/development/Bunker Base/greybox_screens"
var capture_failures: Array[String] = []
var performance: Dictionary = {}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if "--no-fx" in args:
		Game.settings["post_fx"] = false
		ScreenFx.apply()
	DirAccess.make_dir_recursive_absolute(out)
	Profile.save_path = "user://bunker_review_profile.json"
	Profile.new_profile()
	var scene_path := "res://scenes/maps/bunker/bunker_greybox.tscn"
	if "--scene" in args:
		scene_path = args[args.find("--scene") + 1]
	bunker = preload("res://scripts/world/bunker_finishes.gd").instantiate(load(scene_path))
	print("MASONRY ",bunker.get_meta("finish_batches",Vector2i.ZERO))
	add_child(bunker)
	if "--staffed" in args:
		for shop: String in Trading.SHOPS:
			var model := ScavModel.create("trader")
			if model == null:
				capture_failures.append("Missing trader for "+shop)
				continue
			bunker.add_child(model)
			model.position = bunker.get_node("Markers/"+shop+"_Shopkeeper").position
			model.look_at(bunker.get_node("Markers/"+shop+"_Interaction").global_position)
			model.relax()
	player = Player.new()
	player.start_in_first_person = true
	player.safe_mode = true
	player.setup(Profile.loadout, Profile.character)
	player.position = Vector3(37, 0.05, 20)
	add_child(player)
	player.intent_override = DPMIntent.new()
	for i in 20:
		await get_tree().physics_frame
	var route = load("res://tools/bunker/walk_route.gd").new()
	var result := {"renderer": DisplayServer.get_name(), "reached": [], "failures": []}
	if "--fronts" in args:
		for shop in bunker.get_node("Shops").get_children():
			if shop.get_meta("kind", "") != "shop":
				continue
			var rect: Rect2 = shop.get_meta("footprint")
			var c := rect.get_center()
			var west := c.x < 16
			player.position = Vector3(12.5 if west else 19.5, 0.02, c.y + 0.8)
			if "--aisle" in args:
				player.position = Vector3(10.4 if west else 21.6,0.02,c.y+.31)
			player.reset_physics_interpolation()
			await _first_person("Front_" + String(shop.name), Vector3(8 if west else 24, 1.8, c.y))
			if "--aisle" in args:
				var customer: Marker3D = bunker.get_node("Markers/"+String(shop.name)+"_Interaction")
				var trader: Marker3D = bunker.get_node("Markers/"+String(shop.name)+"_Shopkeeper")
				player.position = customer.position + Vector3.UP*.05
				player.reset_physics_interpolation()
				await _first_person("Counter_"+String(shop.name),trader.position+Vector3.UP*1.32)
		result["stationary_views"] = true
	elif "--at" in args:
		# --at name,x,y,z,tx,ty,tz[;...]: stationary views from any position.
		for spec in args[args.find("--at") + 1].split(";", false):
			var v := spec.split(",")
			player.position = Vector3(float(v[1]), float(v[2]), float(v[3]))
			player.reset_physics_interpolation()
			await _first_person(v[0], Vector3(float(v[4]), float(v[5]), float(v[6])))
		result["stationary_views"] = true
	elif "--views" in args:
		for view in [["Materials_Hall", Vector3(16, 0, 2), Vector3(16, 2.2, 40)], ["HallEntrance", Vector3(16, 0, 20), Vector3(16, 2.2, 4)], ["UpperBalcony", Vector3(9.3, 4, 21.7), Vector3(16, 1.5, 27)], ["StartingRoom", Vector3(4, 4, 26.5), Vector3(1.1, 4.5, 26.5)], ["SurfaceReturn", Vector3(37, 0, 20), Vector3(40, 1.8, 20)]]:
			player.position = view[1]
			if "--aisle" in args and view[0]=="UpperBalcony":
				player.position = Vector3(10.19,4.,18.77)
				view[2] = Vector3(17.85,4.32,31.5)
			player.reset_physics_interpolation()
			await _first_person(view[0], view[2])
		result["stationary_views"] = true
	elif not "capture_only" in args:
		for point in route.route(not bunker.has_meta("art_pass")):
			if not await route.walk(player, point[1], point[0]):
				break
			print("WALK ", point[0], " ", player.global_position)
			if DisplayServer.get_name() != "headless":
				var look := Vector3(16, 2.2, 4)
				if point[0] == "Materials_Hall":
					look = Vector3(16, 2.2, 40)
				if point[0] == "ReturnLanding":
					look = Vector3(7.2, 4.2, 21.7)
				if point[0] == "UpperBalcony":
					look = Vector3(16, 1.5, 27)
				if point[0] == "StartingRoom":
					look = Vector3(1.1, 4.5, 26.5)
				if point[0] == "Expansion4":
					look = Vector3(4, 5.5, 25)
				if point[0] == "SurfaceReturn":
					look = Vector3(40, 1.8, 20)
				if String(point[0]).ends_with("_Interaction"):
					look = player.position + Vector3(-3 if player.position.x < 16 else 3, 1.4, 0)
				if point[0] in ["HallEntrance", "Materials_Hall", "ReturnLanding", "UpperBalcony", "StartingRoom", "Expansion4", "SurfaceReturn"] or String(point[0]).ends_with("_Interaction"):
					await _first_person(String(point[0]), look)
		result.reached = route.reached
		result.failures = route.failures
		result.positions = []
		for pos: Vector3 in route.positions:
			result.positions.append([pos.x, pos.y, pos.z])
		result.physics_ticks = route.physics_ticks
		result.travelled_metres = route.travelled
		result.simulated_seconds = float(route.physics_ticks) / Engine.physics_ticks_per_second
		result.controller = player.get_script().resource_path
		result.physics_engine = ProjectSettings.get_setting("physics/3d/physics_engine")
	if DisplayServer.get_name() != "headless" and not "--at" in args:
		await _top_views()
	result.capture_failures = capture_failures
	result.performance = performance
	result["viewport"] = [get_viewport().size.x, get_viewport().size.y]
	result["render_scale"] = get_viewport().scaling_3d_scale
	result["post_fx"] = ScreenFx.enabled()
	result["gpu"] = RenderingServer.get_video_adapter_name()
	var evidence_name := "/captures.json" if "capture_only" in args else "/walkthrough.json"
	if "--aisle" in args and "--fronts" in args:
		evidence_name = "/fronts.json"
	var file := FileAccess.open(out + evidence_name, FileAccess.WRITE)
	if file == null:
		capture_failures.append("Cannot write walkthrough.json: " + error_string(FileAccess.get_open_error()))
	else:
		file.store_string(JSON.stringify(result, "\t"))
		file.close()
	for failure in route.failures:
		printerr(failure)
	player.queue_free()
	bunker.queue_free()
	for i in 3:
		await get_tree().process_frame
	get_tree().quit(0 if route.failures.is_empty() and capture_failures.is_empty() else 1)

func _first_person(title: String, look: Vector3) -> void:
	# Capture the actual player's camera at a reached point; no spectator camera substitute.
	player.set_process_unhandled_input(false)
	# Turn the character and the first-person rig together. Turning just
	# the lens can leave the view looking through the avatar's shoulder.
	var toward := player.camera.global_position.direction_to(look)
	player._yaw = atan2(-toward.x,-toward.z)
	player._pitch = asin(clampf(toward.y,-1.,1.))
	player.dpm.state.body_yaw = player._yaw
	for i in 5:
		await get_tree().physics_frame
	player.set_physics_process(false)
	player.reset_physics_interpolation()
	await _shot(title)
	player.camera.rotation = Vector3.ZERO
	player.set_physics_process(true)

func _shot(title: String) -> void:
	for i in 30:
		await get_tree().process_frame
	var timings: Array[float] = []
	var previous := Time.get_ticks_usec()
	for i in 45:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		timings.append(float(now - previous) / 1000.0)
		previous = now
	timings.sort()
	performance[title] = {"median_frame_ms": timings[22], "p95_frame_ms": timings[42], "draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	var result := frame.save_jpg(out+"/"+title+".jpg",.92) if "--jpg" in OS.get_cmdline_user_args() else frame.save_png(out+"/"+title+".png")
	if result != OK:
		capture_failures.append(title + ": " + error_string(result))
		push_error("Screenshot failed: " + title)
	print("CAPTURE ", title)

func _top_views() -> void:
	player.visible = false
	player.set_physics_process(false)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 50
	cam.position = Vector3(20, 65, 22)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.current = true
	add_child(cam)
	var env: Environment = bunker.get_node("Lighting/GreyboxEnvironment").environment
	env.ambient_light_energy = 1.1
	for level in [1, 0]:
		_visibility(bunker, level)
		var annotations := CanvasLayer.new()
		add_child(annotations)
		for marker in bunker.get_node("Markers").get_children():
			var special: bool = marker.name == "StairLanding" or (marker.name == "ArrivalAfterExtraction" and level == 0) or (marker.name == "TradingHall" and level == 1)
			if not special and (not marker.has_meta("kind") or int(marker.get_meta("floor", -1)) != level):
				continue
			var title: String = marker.name
			if title == "StairLanding":
				title = "STAIRS"
			if title == "ArrivalAfterExtraction":
				title = "SURFACE ACCESS"
			if title == "TradingHall" and level == 1:
				title = "ATRIUM / HALL BELOW"
			if title.begins_with("Upper_"):
				title = "LOCKED" if marker.get_meta("kind") == "locked" else "RESERVED"
			title = title.replace("PlayerRoomLevel", "QUARTERS L").replace("ApparelArmor", "APPAREL / ARMOR").replace("TradingHall", "TRADING HALL").replace("ArmsDealer", "ARMS DEALER").replace("RandomGoods", "RANDOM GOODS")
			var text := Label.new()
			text.text = title
			text.add_theme_font_size_override("font_size", 12)
			text.add_theme_color_override("font_color", Color.WHITE)
			text.add_theme_constant_override("outline_size", 4)
			text.add_theme_color_override("font_outline_color", Color.BLACK)
			text.position = cam.unproject_position(marker.position) - Vector2(title.length() * 3, 7)
			annotations.add_child(text)
		var heading := Label.new()
		heading.text = "BUNKER / FLOOR %d\nNORTH ↑\n32 × 44 m wall centrelines\n\nRoof removed.\nGround view also removes\nthe upper floor." % (level + 1)
		heading.position = Vector2(24, 16)
		annotations.add_child(heading)
		await _shot("Floor%d_Top" % (level + 1))
		annotations.queue_free()
		await get_tree().process_frame

func _visibility(node: Node, level: int) -> void:
	if node is Node3D and node.has_meta("floor"):
		node.visible = int(node.get_meta("floor")) <= level
	for child in node.get_children():
		_visibility(child, level)
