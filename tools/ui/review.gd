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
	if "large" in args:
		Game.settings.ui_scale = 1.05
		Game.settings.tablet_zoom = 1.3
		Game.apply_settings()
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
	if route=="advanced":
		await workshop()
	elif route=="fronts":
		main.show_screen("hub")
		var hub = main.current
		for shop in Trading.SHOPS:
			var station: Marker3D = hub.bunker.get_node("Markers/"+shop+"_Interaction")
			var side := 1.0 if station.position.x < 16.0 else -1.0
			hub.player._yaw = PI * 0.5 * side
			hub.player._pitch = 0.0
			for d in [4.0,0.0]:
				hub.player.position = station.position + Vector3(d*side,0.05,0)
				hub.player._pitch = 0.16 if d else 0.0
				hub.player.velocity = Vector3.ZERO
				await shot(shop+("_approach" if d else "_counter"))
	elif route=="cargo":
		main.show_screen("hub")
		var hub = main.current
		var station: Marker3D = hub.bunker.get_node("Markers/Medical_Interaction")
		var center := station.position - Vector3(1.2,0,0)
		for id in ["kit_airframe","rocket_hr70"]:
			var drop := LooseItem.new()
			drop.setup(ItemStack.create(id))
			hub.add_child(drop)
			drop.position = center + Vector3(0.27 if id=="kit_airframe" else -0.20,0.01,0)
			drop.rotation.y = -PI/2
		hub.player._yaw = -PI/2
		for d in [2.5,0.62]:
			hub.player.position = center - Vector3(d,-0.05,0)
			hub.player.velocity = Vector3.ZERO
			hub.player._pitch = -atan2(1.42,d)
			await shot("cargo_approach" if d>1 else "cargo_near")
		var tablet = hub.inventory_ui
		for id in ["kit_airframe","rocket_hr70"]:
			var stack := ItemStack.create(id)
			Profile.stash.add_auto(stack)
			if not tablet.is_open:
				tablet.open("Inventory")
				await get_tree().create_timer(1.1).timeout
			tablet.panel.rebuild()
			tablet.panel.set_hover(stack)
			await shot(id)
		tablet._set_open(false)
	elif route=="garage":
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
		if settings_tabs.has_node("Bindings"):
			settings_tabs.current_tab=settings_tabs.get_node("Bindings").get_index()
			await shot("bindings")
		settings_tabs.current_tab=settings_tabs.get_node("Interface").get_index()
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
		if "survey" in args:
			await shot("world")
			main.current.inventory_ui.open("Navigation")
			await get_tree().create_timer(1.2).timeout
			await shot("chart")
			main.current.inventory_ui.shell.activate("Operations")
			await shot("operations")
			main.current.inventory_ui._set_open(false)
			Profile.delete_save()
			print("END ",route)
			get_tree().quit()
			return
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
			player.condition.god_mode = false
			var hit := DamageInfo.melee(14,player.global_position,Vector3.RIGHT,null,1.0)
			hit.limb = "arm_l"
			hit.zone = "arm"
			player.apply_damage(hit)
			player.condition.god_mode = true
			main.current.inventory_ui.open("Medical")
			await get_tree().create_timer(1.1).timeout
			await shot("injury")
	Profile.delete_save()
	print("END ", route)
	get_tree().quit()

func workshop() -> void:
	# Exercise the real construction and order services on the review profile.
	var svc := BuildService.new(Profile)
	var clock := [1000.0]
	svc.now_fn = func(): return clock[0]
	Profile.currency = 10000
	for id in ["mat_lumber","mat_scrap_metal","mat_hardware","mat_fabric","mat_paint","mat_cement","mat_panel","elec_board","elec_drive","ind_wire","ind_fuse","ind_gears","ind_cell","elec_radio","tool_vehicle"]:
		for i in 4:
			Profile.stash.add_auto(ItemStack.create(id,10 if id.begins_with("mat_") else 1))
	var result := svc.place({"def":"gunsmith_1","room":"quarters_1","pos":Vector3(4,4,26),"yaw":0.0,"parent":""})
	assert(result.ok,str(result))
	clock[0] += 1000.0
	svc.tick()
	var finished := svc.finalize(result.id)
	assert(finished.ok,str(finished))
	var gun := ItemStack.create("rifle_m4_carbine")
	Profile.stash.add_auto(gun)
	Profile.stash.add_auto(ItemStack.create("part_red_dot_micro"))
	var smith := preload("res://scripts/gunsmith/order.gd").new(result.id)
	var spec := smith.design(gun)
	spec.parts.optic = "part_red_dot_micro"
	spec.parts.erase("rear")
	var quote := smith.review([gun],spec,0)
	assert(quote.error=="",quote.error)
	var why := smith.confirm([gun],spec,0)
	assert(why=="",why)
	for tier in [2,3]:
		var started := svc.begin_upgrade(result.id,"gunsmith_%d" % tier)
		assert(started.ok,str(started))
		clock[0] += 1000.0
		svc.tick()
		var done := svc.finalize_upgrade(result.id)
		assert(done.ok,str(done))
	assert(smith.rules().tier == 3 and gun.parts.has("optic"))
	Profile.save()
	Profile.load_save()
	main.show_screen("hub")
	var hub = main.current
	hub.build_ui.open_manage(result.id)
	await shot("management")
	hub.build_ui.close()
	hub.build_ui.open_text("Gunsmith",result.id)
	var bench = hub.build_ui._body.get_child(0)
	for i in bench.guns.size():
		if bench.guns[i].id=="rifle_m4_carbine":
			bench.picker.select(i)
			bench._select(i)
			break
	await shot("bench")
	hub.build_ui.close()
	hub.open_service("Medical")
	var counter = hub.services
	var term: LineEdit = counter.trader_box.find_children("*","LineEdit",true,false)[0]
	term.text = "bandage"
	term.text_changed.emit(term.text)
	var balance := Profile.currency
	counter._buy("med_bandage")
	assert(Profile.currency<balance and counter._queries.Medical=="bandage" and not counter._bulk.visible)
	await shot("trading")

func bunker() -> void:
	main.show_screen("hub")
	var hub = main.current
	if route!="quick":
		await field(hub)
	if "counter" in OS.get_cmdline_user_args():
		var station: Marker3D = hub.bunker.get_node("Markers/Medical_Interaction")
		var side := 1.0 if station.position.x < 16.0 else -1.0
		hub.player._yaw = PI * 0.5 * side
		hub.player._pitch = 0
		for distance in [5.0,0.0]:
			hub.player.position = station.position + Vector3(distance * side,0.05,0)
			hub.player.velocity = Vector3.ZERO
			await shot("clinic_approach" if distance else "clinic_counter")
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
	hub.services.helix_screen.assay.rebuild()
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
		if id == "Field Guide" and device.shell.page.mem.get("entry","") == "Manual / Controls":
			device.shell.page.choose("entry","Manual / Cargo and packing")
			await shot("manual")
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
