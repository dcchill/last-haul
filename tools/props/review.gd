extends Node3D
## Run with res://tools/props/review.tscn -- <output folder> [kind ...]
## Prefix kit entries with kit/. Pass all for contact sheets and a CSV index.
## Optional flags: --dusk, --torch, --fog, --five-metres.
func catalog() -> PackedStringArray:
	var kinds := {}
	for d in PropRegistry.all():
		for i in d.variants.size():
			kinds[PropRegistry.variant_kind(d, i)] = true
	for key: String in PropModels.index():
		kinds[key] = true
		if PropModels.opens(key):
			kinds[key + "#open"] = true
	for key: String in ModularProps.keys():
		for state in ModularProps.CONDITIONS:
			kinds[key + "#" + state] = true
			if ModularProps.opens(key):
				kinds[key + "#" + state + ",open"] = true
	for key: String in KitLib.index():
		if KitLib.entry(key).group == "prop":
			kinds["kit/" + key] = true
	return PackedStringArray(kinds.keys())

func _ready() -> void:
	review.call_deferred()

func review() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Expected an output folder")
		get_tree().quit(1)
		return
	var folder := args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	args.remove_at(0)
	var sheets := args.has("all")
	var dusk := args.has("--dusk")
	var torch := args.has("--torch")
	var fog := args.has("--fog")
	var approach := args.has("--five-metres")
	for flag in ["--dusk", "--torch", "--fog", "--five-metres"]:
		if args.has(flag):
			args.remove_at(args.find(flag))
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(384, 288) if sheets else Vector2i(1440, 1080)
	get_window().position = Vector2i(-5000, -5000)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var index := FileAccess.open(folder.path_join("views.csv"), FileAccess.WRITE)
	index.store_csv_line(["sheet", "cell", "kind", "draws", "primitives"])
	if sheets:
		args = catalog()
	elif args.is_empty():
		args = PackedStringArray(["desk", "locker", "crate", "chair", "hospital_bed", "car", "mod_cab_supply", "mod_cab_supply#worn,open", "barrel", "kit/bench_grinder"])
	var camera := Camera3D.new()
	get_tree().root.add_child(camera)
	camera.fov = 44
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("737980")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e0eaff")
	env.ambient_light_energy = 0.65
	camera.environment = env
	var light := DirectionalLight3D.new()
	get_tree().root.add_child(light)
	light.rotation_degrees = Vector3(-43, -35, 0)
	light.light_energy = 1.9
	light.shadow_enabled = true
	if dusk:
		light.rotation_degrees.x = -11.0
		light.light_color = Color("ffc68b")
		light.light_energy = 0.72
		env.background_color = Color("454e62")
		env.ambient_light_color = Color("9cb2e4")
		env.ambient_light_energy = 0.36
	if torch:
		light.visible = false
		env.background_color = Color.BLACK
		env.ambient_light_energy = 0.0
		var spot := SpotLight3D.new()
		camera.add_child(spot)
		spot.position = Vector3(0.12, -0.12, 0)
		spot.spot_range = 14
		spot.spot_angle = 31
		spot.light_energy = 7
		spot.shadow_enabled = true
	if fog:
		env.fog_enabled = true
		env.fog_density = 0.08
	var stage := Node3D.new()
	get_tree().root.add_child(stage)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.scale = Vector3.ONE * 50
	ground.material_override = PbrLib.get_mat("pbr_concrete")
	get_tree().root.add_child(ground)
	var sheet := Image.create_empty(1536, 1152, false, Image.FORMAT_RGB8)
	var number := 0
	var failed := false
	for kind in args:
		var model: Node3D
		var bounds: AABB
		if kind.begins_with("kit/"):
			var key := kind.trim_prefix("kit/")
			model = KitLib.instance(key)
			var entry := KitLib.entry(key)
			bounds = AABB(KitLib._v3(entry.min), KitLib.size_of(key))
			get_tree().root.add_child(model)
		else:
			model = Props.place(stage, kind, Vector3.ZERO, 0, false)
			bounds = Props.entry(kind).mesh.get_aabb()
		var center := bounds.get_center()
		ground.position.y = bounds.position.y - 0.003
		camera.position = center + Vector3(0.48, 0.46, 1).normalized() * maxf(bounds.size.length() * 1.42, 0.15)
		if approach:
			camera.position = center + Vector3(0, 1.6 - center.y, 5.0 + bounds.size.z * 0.5)
		camera.look_at(center)
		for frame in (2 if sheets else 12):
			await RenderingServer.frame_post_draw
		var path := folder.path_join(kind.validate_filename() + ".jpg")
		var shot := get_viewport().get_texture().get_image()
		var cell := number % 16
		if sheets:
			path = folder.path_join("sheet_%03d.jpg" % (number / 16))
			shot.resize(384, 288, Image.INTERPOLATE_LANCZOS)
			shot.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(shot, Rect2i(0, 0, 384, 288), Vector2i(cell % 4 * 384, cell / 4 * 288))
			shot = sheet
		index.store_csv_line([path.get_file(), str(cell if sheets else 0), kind,
			str(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			str(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
		number += 1
		if not sheets or cell == 15 or number == args.size():
			if shot.save_jpg(path, 0.95) != OK:
				push_error("Failed to save " + path)
				failed = true
			sheet.fill(Color.BLACK)
		model.free()
		if sheets:
			Props._cache.erase(kind)
	index.close()
	if sheets:
		var names := FileAccess.open(folder.path_join("views.js"), FileAccess.WRITE)
		names.store_line("const views = " + JSON.stringify(Array(args)) + ";")
	print("Captured ", number, " views")
	get_tree().quit(1 if failed else 0)
