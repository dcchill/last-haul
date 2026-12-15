extends Node
## Production screens, isolated profile. Arguments after -- are output directory and route.
var folder: String
var route: String
var main
var start: int
var fast := false
var studies := false

func study(id: String, parent: Node) -> void:
	var sheet := preload("res://tools/ui/exploration.gd").new()
	sheet.setup(parent,id)
	await shot("study_"+id,false,6)
	sheet.free()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	studies = "concept" in args
	fast = "fast" in args
	route = args[1] if args.size() > 1 else "hub"
	DirAccess.make_dir_recursive_absolute(folder)
	Profile.save_path = "user://ui_review_%d.json" % OS.get_process_id()
	Profile.new_profile()
	if "reduced" in args:
		Game.settings.ui_reduce_motion=true
		Game.settings.ui_quality=0
		Game.settings.ui_scanlines=false
		Game.settings.ui_distortion=false
	Profile.save()
	seed(714)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	start = Time.get_ticks_msec()
	main = preload("res://scripts/core/main.gd").new()
	add_child(main)
	if route=="garage":
		main.show_screen("hub")
		var car := Vehicle.create("suv_utility")
		VehicleGarage.store(Profile,"suv_utility",car.to_dict())
		car.free()
		main.current.open_garage()
		await shot("garage")
		main.current.build_ui.close()
		main.current.player.position=Vector3(4,4.05,26.5)
		main.current.player._pitch=-0.78
		if main.current.build_mode.enter():
			main.current.build_mode.start_placing("wooden_table","")
			await shot("placement")
	elif route in ["hub","menu","quick"]:
		await shot("title", true)
		if studies:
			for child in main.current.get_children():
				if child is Control and not child is SubViewportContainer:
					child.hide()
			await study("title",main.current)
			await study("board",main.current)
			for child in main.current.get_children():
				if child is VBoxContainer or child is Label or child is TextureRect:
					child.show()
		main.current._rig.focus("Settings")
		await get_tree().create_timer(0.72).timeout
		await shot("desk")
		main.current._toggle(main.current._settings)
		await shot("settings")
		var settings_tabs:TabContainer=main.current._settings.find_children("*","TabContainer",true,false)[0]
		settings_tabs.current_tab=2
		await shot("interface")
		main.show_screen("creator")
		await shot("creator")
		if studies:
			main.current._turn(PI / 2)
			await shot("profile")
			main.current._turn(PI)
		main.current.go_step(1)
		await shot("occupation")
		main.current.go_step(7)
		await shot("personnel")
		if route in ["hub","quick"]:
			await bunker()
		var item: ItemStack = Profile.loadout.all_stacks_flat()[0]
		var receipt := {"id":item.id, "count":item.count, "value":item.total_value()}
		main.show_screen("results", {"result":{"conditions":{"zone":"everglades"},"outcome":"extracted", "duration":412, "extract_name":"Roadblock", "health_before":100, "health_after":81, "found":[receipt]}})
		await shot("results")
		main.current._inspect(receipt)
		await shot("inspect")
		for outcome in ["mia","died"]:
			main.show_screen("results", {"result":{"conditions":{"zone":"whiteout"},"outcome":outcome, "duration":520, "death_cause":"hypothermia", "lost":[receipt]}})
			await shot(outcome)
	else:
		var cond := Raid.roll_conditions(Profile.begin_raid(), [], route)
		print("ZONE ", cond)
		main.show_screen("raid", {"conditions":cond})
		await shot("loading", false, 2)
		while not main.current.started:
			await get_tree().process_frame
		main.current.player.condition.god_mode = true
		await field(main.current)
		main.current.hud._toggle_pause()
		await shot("pause")
		main.current.hud._show_graphics(true)
		await shot("graphics")
		main.current.hud._show_graphics(false)
		main.current.hud._toggle_pause()
		if "stress" in args:
			# End-of-run fixture on this process's disposable profile.
			var player: Player = main.current.player
			Profile.health = 24
			Profile.hydration = 18
			Profile.infection.severity = 93
			player.stamina = 5
			player.exhausted = true
			player.condition.bleeding = true
			player.condition.drowsy = 5
			player.condition.spasm_warning = 4
			main.current.hud.dmg_dir = Vector3.LEFT
			main.current.hud.dmg_t = 0.75
			await shot("triage", false, 3)
	Profile.delete_save()
	print("END ", route)
	get_tree().quit()

func bunker() -> void:
	main.show_screen("hub")
	var hub = main.current
	if route!="quick":
		await field(hub)
	for service in ["operations","survivor"] + Trading.SHOPS.keys():
		hub.open_service(service)
		await shot(service)
		if service=="operations":
			for zone_id in ["woodlands","whiteout","everglades"]:
				hub.services._pick_zone(zone_id)
				if zone_id!="everglades":
					await shot("ops_"+zone_id)
	hub.open_service("Medical")
	hub.services.tabs.current_tab = 2
	await shot("clinic")
	hub.services.open_helix()
	await shot("adaptations")
	if studies:
		await study("helix",hub.services.helix_screen)
	Profile.infection.severity=93
	hub.services.helix_screen.refresh()
	await shot("critical")
	hub.services.helix_screen.select("overdrive",3)
	await shot("tier")
	hub.services.helix_screen.close()
	hub.close_service()
	hub.build_ui.open_catalog()
	# Inventory previews resolve over several frames on a cold cache.
	for frame in 125:
		if hub.build_thumbs.pending() == 0:
			break
		await RenderingServer.frame_post_draw
	await shot("catalog")
	hub.build_ui.close()
	hub.open_garage()
	await shot("empty")
	hub.build_ui.close()
	var suv := Vehicle.create("suv_utility")
	VehicleGarage.store(Profile,"suv_utility",suv.to_dict())
	suv.free()
	hub.open_garage()
	await shot("garage")
	hub.build_ui.close()
	hub.player.position=Vector3(4,4.05,26.5)
	hub.player._pitch=-0.78
	if hub.build_mode.enter():
		hub.build_mode.start_placing("wooden_table","")
		await shot("placement")
		hub.build_mode.exit()

func field(world) -> void:
	var device = world.inventory_ui
	await shot("world", true)
	if studies and world is Raid:
		world.hud.draw.hide()
		await study("hud",world.hud)
		world.hud.draw.show()
	device.radial.begin(world.player)
	device.radial.choose(device.radial.size * 0.5 - Vector2(0,120))
	await shot("radial")
	device.radial.hide()
	world.player.view.set_third_person(true)
	var opened := Time.get_ticks_msec()
	assert(device.open("Inventory"))
	await get_tree().create_timer(0.38).timeout
	await shot("approach", false, 0)
	await get_tree().create_timer(0.48).timeout
	print("OPEN ", Time.get_ticks_msec()-opened, " ms including approach capture")
	assert(world.player.tablet_active and not world.player.view.third_person)
	device.panel.set_hover(Profile.loadout.all_stacks_flat()[0])
	await shot("inventory", true)
	var glass = device.device
	var max_error := 0.0
	for fx in [0.01,0.5,0.99]:
		for fy in [0.01,0.5,0.99]:
			var local: Vector2 = (Vector2(fx,fy)-Vector2.ONE*0.5)*glass.GLASS
			var uv: Vector2 = glass.cam.unproject_position(glass.panel.to_global(Vector3(local.x,-local.y,0)))
			var pixel: Vector2 = uv/Vector2(glass.view.size)*glass.size
			var err:float = glass.point(pixel).distance_to(Vector2(fx,fy)*Vector2(glass.RES))
			max_error = maxf(max_error,err)
	print("PROJECTION max error ",max_error)
	assert(max_error<0.5)
	if studies:
		await study("inventory",glass.screen)
	if world is Raid:
		var bin:=LootContainer.new()
		bin.grid=InvGrid.new(7,6)
		bin.searched=true
		for i in 38:
			bin.grid.add_auto(ItemStack.create("med_bandage"))
		world.add_child(bin)
		bin.global_position=world.player.global_position+Vector3(0,0,-0.5)
		device.open_with_container(bin)
		await shot("transfer")
		device.release_target()
		device._show_default()
		bin.queue_free()
	if Profile.loadout.slots.primary:
		device.panel.open_modify(Profile.loadout.slots.primary)
		await shot("modification")
		device.panel.mod_panel.close()
		await get_tree().process_frame
	for id in ["Home", "Medical", "Navigation", "HELIX", "Hardware", "Intelligence", "Network", "Field Guide", "Settings", "Operations", "Messages", "deCay", "Alerts"]:
		device.shell.activate(id)
		await shot("app_"+id, id=="Navigation")
	device._set_open(false)
	await get_tree().create_timer(0.6).timeout
	assert(world.player.view.third_person and not world.player.ui_open)
	assert(device.device.screen.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	world.player.view.set_third_person(false)
	await shot("stowed",true)

func shot(id: String, measure := false, frames := 14) -> void:
	if fast and frames>=14:
		frames = 5
		await get_tree().create_timer(0.27).timeout
	for i in frames:
		await RenderingServer.frame_post_draw
	if frames >= 14:
		await get_tree().create_timer(0.32).timeout
	if measure and not fast:
		var samples := []
		var last := Time.get_ticks_usec()
		var rid := get_viewport().get_viewport_rid()
		var cpu := 0.0
		var gpu := 0.0
		for i in 100:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			samples.append((now-last)/1000.0)
			last = now
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		samples.sort()
		print("PERF ",id," mean/p95/p99/max/cpu/gpu ",[samples.reduce(func(a,b):return a+b)/100,samples[94],samples[98],samples[99],cpu/100,gpu/100]," draws/prims/MiB ",[Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0])
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	var err := frame.save_jpg(folder.path_join(id+".jpg"),0.95)
	print("SHOT ", id," ",frame.get_size()," ",err," ",Time.get_ticks_msec()-start)
