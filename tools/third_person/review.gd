extends Node
## Disposable Everglades capture. Run with --fixed-fps 30 for motion, uncapped for bench.
var folder: String
var player: Player
var ui
var world
var frame := 0
var metrics := {}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if args.size() else "play"
	folder = "res://.animation-local/third-person-" + mode.validate_filename() + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	Profile.save_path = folder + "profile.json"
	Profile.new_profile()
	seed(1707)
	var gear := Profile.loadout
	gear.slots.backpack = ItemStack.create("bag_hiker")
	for id in ["med_kit", "food_canned", "elec_radio", "ammo_9mm"]:
		gear.slots.backpack.contents.add_auto(ItemStack.create(id))
	var rifle := ItemStack.create("rifle_ak47")
	var parts := InvGrid.new(12,12)
	for id in ["ak_railed_cover", "scope_1_8x"]:
		var part := ItemStack.create("part_" + id)
		parts.add_auto(part)
		var why := WeaponParts.fit(rifle, part, [parts])
		assert(why.is_empty(), why)
	gear.slots.primary = rifle
	if "bunker" in mode:
		world = load("res://scripts/world/bunker_hub.gd").new()
		add_child(world)
	else:
		world = Raid.new()
		var conditions := Raid.roll_conditions(Profile.begin_raid(), [], "everglades")
		conditions.time = "day"
		conditions.weather = "clear"
		world.setup(conditions)
		Game.raid = world
		add_child(world)
		while not world.started:
			await get_tree().process_frame
		metrics.population = [world.infected.size(), world.scavengers.size()]
		metrics.seed = conditions.seed
	player = world.player
	ui = world.inventory_ui
	player.view.set_third_person(true)
	player._pitch = -0.19
	if mode == "play":
		return
	await get_tree().create_timer(1.0).timeout
	var at := player.global_transform
	var box := _container(at, "Field supplies", 7, 5, 0.0)
	var kit := _container(at, "Medical pouch", 3, 2, 0.55)
	if "bench" in mode:
		Engine.max_fps = 0
		var rid := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(rid, true)
		metrics.gpu = RenderingServer.get_video_adapter_name()
		metrics.size = str(get_viewport().get_visible_rect().size)
		print("Warmup ",mode," ",metrics)
		await _measure("explore", rid)
		ui.open_with_container(box)
		await get_tree().create_timer(1.1).timeout
		if not ui.is_open or ui.panel.other_grid != box.grid:
			push_error("Benchmark lost its storage target")
			get_tree().quit(1)
			return
		await _measure("loot", rid)
		if ui.get("spatial") and player.get("spatial_inventory"):
			# Cost probes come after the timed frames. No repeated rendering or capture I/O.
			var pointer := Vector2(get_viewport().get_visible_rect().size)*.7
			metrics.microseconds = {"panel_point":_time(func(): ui.spatial.point(pointer)),
				"frame_validation":_time(func(): ui.spatial.check_frame(.21))}
			ui.abort()
			await get_tree().create_timer(.75).timeout
			var body = player.get("body")
			var points = body._points.duplicate()
			var turns = body._turns.duplicate()
			metrics.microseconds.terrain_ik = _time(func():
				body._points = points.duplicate()
				body._turns = turns.duplicate()
				body._feet.fit(body,0.0))
			metrics.microseconds.camera = _time(func(): player.view.physics_update(0.0))
			body.anim.moving = 1.0
			body.anim.velocity = Vector2(0,2)
			metrics.microseconds.gait_sample = _time(func(): body.anim.sample(.016))
		FileAccess.open(folder+"metrics.json", FileAccess.WRITE).store_string(JSON.stringify(metrics, "\t"))
		print("REVIEW ",metrics)
	elif "bunker" in mode:
		await _record("approach", 15)
		if ui.has_method("open_inventory"):
			ui.open_inventory()
		else:
			ui.open("Inventory")
		await _record("stash", 40)
	else:
		var intent := DPMIntent.new()
		player.intent_override = intent
		await _record("explore", 10)
		intent.move = Vector2.UP * 0.55
		await _record("walk", 22)
		intent.move = Vector2.DOWN
		await _record("reverse", 28)
		intent.move = Vector2.RIGHT
		intent.sprint = true
		await _record("sprint", 18)
		intent.sprint = false
		intent.crouch = true
		intent.move = Vector2.LEFT
		await _record("crouch", 22)
		intent.crouch = false
		Profile.injuries.leg_l = 0.65
		await _record("limp", 16)
		Profile.injuries.leg_l = 0.0
		intent.move = Vector2.ZERO
		intent.jump_pressed = true
		await _record("jump", 31)
		player.intent_override = null
		Input.action_press("aim")
		await _record("shoulder", 18)
		await _tap("shoulder_swap")
		await _record("swap", 12)
		await _tap("scope_zoom_in")
		await _record("ads", 18)
		await _tap("magnify_in")
		await _record("optic", 10)
		await _tap("scope_zoom_out")
		await _record("return", 12)
		Input.action_release("aim")
		await _record("release", 12)
		player.global_transform = at
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		await _record("settle", 6)
		ui.open_with_container(box)
		await _record("large", 38)
		ui.panel.set_hover(box.grid.stacks()[0])
		if ui.has_method("inspect_spatial"):
			ui.inspect_spatial(ui.panel.hover_stack)
		await _record("inspection", 16)
		if ui.has_method("inspect_spatial"):
			ui.inspect_spatial(null)
		ui.open_with_container(kit)
		await _record("small", 24)
		ui._set_open(false)
		await _record("exit", 16)
		var scav: Scavenger = world.spawn_legacy_scavenger({"pos":at * Vector3(0,0,-2.0),"kind":"militia"})
		scav.global_transform = at.translated_local(Vector3(0,0,-2.0))
		scav.die(DamageInfo.new())
		scav.corpse.mark_searched()
		ui.open_with_container(scav.corpse)
		await _record("body", 36)
		ui._set_open(false)
		await _record("resume", 16)
		ui.open("Home")
		await _record("tablet", 40)
		ui._set_open(false)
		await _record("stow", 16)
		var car := Vehicle.create("suv_utility")
		world.add_child(car)
		car.global_transform = at.translated_local(Vector3(-4,0.4,0))
		player.board(car)
		await _record("vehicle", 18)
	print("FINISHED ", mode, " ", frame)
	get_tree().quit()

func _container(at: Transform3D, title: String, w: int, h: int, x: float) -> LootContainer:
	var c := LootContainer.new()
	c.grid = InvGrid.new(w,h)
	c.label = title
	c.searched = true
	world.add_child(c)
	c.global_transform = at.translated_local(Vector3(x,0.04,-1.18))
	var id := "med_kit" if w < 4 else "bag_hiker"
	c.grid.add_auto(ItemStack.create("food_canned"))
	c.grid.add_auto(ItemStack.create("ammo_9mm"))
	c.add_child(ItemModels.build(id))
	Interactables.add_trigger_box(c, Vector3(.45,.48,.45), Vector3.UP * .24)
	return c

func _tap(action: String) -> void:
	if InputMap.has_action(action):
		if action == "shoulder_swap":
			var event := InputEventAction.new()
			event.action = action
			event.pressed = true
			player.view._unhandled_input(event)
			return
		var input: InputEvent = InputMap.action_get_events(action)[0].duplicate()
		input.pressed = true
		Input.parse_input_event(input)
		await RenderingServer.frame_post_draw
		var released: InputEvent = input.duplicate()
		released.pressed = false
		Input.parse_input_event(released)

func _record(label: String, count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_jpg(folder+"%04d.jpg" % frame, .94)
		frame += 1
		if i == count-1:
			img.save_jpg(folder+label+".jpg", .96)
			print(label," ",frame," ",player.body._yaw," ",player.weapons.ads_t," ",ui.is_open," sights=",player.view.get("sights")," zoom=",player.weapons.scope_magnification())

func _time(callback: Callable) -> float:
	var begin := Time.get_ticks_usec()
	for i in 120:
		callback.call()
	return (Time.get_ticks_usec()-begin)/120.0

func _measure(label: String, rid: RID) -> void:
	for i in 60:
		await RenderingServer.frame_post_draw
	var timings := []
	var cpu := 0.0
	var gpu := 0.0
	var last := Time.get_ticks_usec()
	for i in 150:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		timings.append((now-last)/1000.0)
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	timings.sort()
	metrics[label] = {"mean":timings.reduce(func(a,b):return a+b)/150.0,
		"p95":timings[142],"p99":timings[148],"worst":timings[-1],
		"cpu_render":cpu/150,"gpu_render":gpu/150,
		"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"vram_mib":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0}
	print("Measured ",label," ",metrics[label])
