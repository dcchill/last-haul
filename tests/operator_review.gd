extends Node
## Opt-in graphical integration review. Use a dedicated XDG_DATA_HOME.
var output := OS.get_environment("LH_OPERATOR_REVIEW")
var main
var expanded := OS.get_environment("LH_MODULES") == "1"

func capture(label: String) -> void:
	for i in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(output.path_join(label+".jpg"),.96)

func sample(label: String) -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var cpu := 0.
	var gpu := 0.
	for i in 80:
		await RenderingServer.frame_post_draw
	var times := []
	var last := Time.get_ticks_usec()
	for i in 180:
		await RenderingServer.frame_post_draw
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var now := Time.get_ticks_usec()
		times.append((now-last)/1000.)
		last = now
	times.sort()
	print("OP ",label," median/p95 ",times[90]," ",times[170]," mean CPU/GPU ",cpu/180.," ",gpu/180.," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" ram/vram MiB ",OS.get_static_memory_usage()/1048576.," ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,
		" nodes ",get_tree().get_node_count()," resources ",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	await capture(label)

func _ready() -> void:
	if output.is_empty():
		get_tree().quit(1)
		return
	print("OP settings ",OS.get_processor_name()," ",get_viewport().size," FOV ",Game.settings.fov," ",Game.settings.get("quality","default"))
	Profile.save_path = "user://operator_review.json"
	Profile.new_profile()
	seed(31041)
	Profile.stats.extracts = 6
	Profile.stash = InvGrid.new(22,26)
	var items := {"helmet":"helmet_jcc_h7","armor":"armor_jcc_pc4","backpack":"bag_jcc_bp4","outer":"cloth_parka","gloves":"cloth_gloves"}
	if expanded:
		items.merge({"belt":"jcc_belt","legs":"cloth_field_trousers","boots":"cloth_insulated_boots","armor":"armor_jcc_pc4r"},true)
		var why := Trading.buy("ApparelArmor","jcc_zip")
		assert(why == "")
		var pouch := Profile.loadout.find_stack(func(s): return s.id == "jcc_zip")
		if pouch:
			Profile.loadout.remove_stack(pouch)
			Profile.stash.add_auto(pouch)
		else:
			pouch = Profile.stash.stacks().filter(func(s): return s.id=="jcc_zip").front()
		pouch.contents.add_auto(ItemStack.create("med_bandage"))
		for id in ["jcc_comms","jcc_visor","jcc_roll","jcc_r7"]:
			Profile.stash.add_auto(ItemStack.create(id))
	for id in items.values():
		Profile.stash.add_auto(ItemStack.create(id))
	main = load("res://scripts/core/main.gd").new()
	add_child(main)
	main.show_screen("hub")
	var hub = main.current
	await sample("bunker")
	var opened := Time.get_ticks_usec()
	hub.open_wardrobe()
	print("OP first open ms ",(Time.get_ticks_usec()-opened)/1000.)
	var panel = hub.wardrobe
	for slot in items:
		for pair in panel.draft.options(slot):
			if pair[0].id == items[slot]:
				panel._choose(slot,pair[0])
	panel._tint("Jacket","Riverbed")
	panel._tint("Trousers","Moss")
	if expanded:
		for choice in [["helmet","face","jcc_visor"],["helmet","ears","jcc_comms"],["belt","utility","jcc_zip"],
				["backpack","utility","jcc_roll"],["belt","radio","jcc_r7"]]:
			panel._select(choice[0])
			for pair in panel.draft.modules(choice[0],choice[1]):
				if pair[0].id == choice[2]:
					panel._fit(choice[1],pair[0])
		for pair in [["Pack","Night pine"],["Carrier","Slate"],["Pack patch","Night Watch"],
				["Carrier patch","Rook 07"],["Cover","Riverbed"],["Yoke","Clay"],["Trousers","Ash block"]]:
			panel._tint(pair[0],pair[1])
		panel._select("helmet")
		panel.preview._move(Vector3(-.43,1.54,3.1))
		await capture("head")
		panel._select("backpack")
		panel.preview.face(PI)
		panel.preview._move(Vector3(PI+.43,1.16,1.85))
		await capture("pack")
		panel._select("belt")
		panel.preview.face(0)
		panel.preview._move(Vector3(.32,.96,1.8))
		await capture("belt")
		panel._select("armor")
		panel._select("dyes")
		panel.preview.face(0)
		panel.preview._move(Vector3(-.18,1.25,2.15))
		await capture("cloth")
		var view = panel.preview
		view.face(0)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = view.size * Vector2(.5,.108)
		click.pressed = true
		view._gui_input(click)
		var drag := InputEventMouseMotion.new()
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		drag.relative = Vector2(TAU/.011,0)
		drag.position = click.position+drag.relative
		view._gui_input(drag)
		click.pressed = false
		view._gui_input(click)
		assert(panel.slot=="dyes" and is_equal_approx(view.yaw,-TAU))
		click.pressed = true
		view._gui_input(click)
		click.pressed = false
		view._gui_input(click)
		print("OP click ",panel.slot)
		assert(panel.slot == "helmet")
	panel._select("armor")
	panel.preview.face(-.28)
	await sample("front")
	for pair in [["rear",PI],["side",PI*.5]]:
		panel.preview.face(pair[1])
		await capture(pair[0])
	var times := []
	for i in 32:
		var start := Time.get_ticks_usec()
		panel._tint("Trousers","Clay" if i%2==0 else "Moss")
		await RenderingServer.frame_post_draw
		times.append((Time.get_ticks_usec()-start)/1000.)
	times.sort()
	print("OP latency median/p95 ",times[16]," ",times[30])
	if expanded:
		panel._select("belt")
		var pouch: ItemStack = panel.draft.shown().belt.parts.utility
		times.clear()
		for i in 32:
			var start := Time.get_ticks_usec()
			panel._fit("utility",null if i%2==0 else pouch)
			await RenderingServer.frame_post_draw
			times.append((Time.get_ticks_usec()-start)/1000.)
		times.sort()
		print("OP pouch median/p95 ",times[16]," ",times[30])
		assert(panel.draft.shown().belt.parts.utility == pouch)
	panel._select("recipes")
	panel.title.text = "Crossing"
	panel._edit("new")
	panel._apply()
	print("OP committed ",panel.status.text," ",panel.draft.stats(panel.draft.slots))
	if expanded:
		await _swap(hub,panel)
		await _try_course(hub,panel)
		panel = hub.wardrobe
		await _range(hub,panel)
	panel.request_leave()
	await sample("equipped")
	if expanded:
		await _stress(hub)
	Profile.begin_raid("perimeter")
	seed(1945)
	var cond := Raid.roll_conditions(1,[],"perimeter")
	cond.weather = "clear"
	cond.time = "day"
	cond.climate.start_hour = 11.
	main.show_screen("raid",{"conditions":cond})
	var raid: Raid = main.current
	while not raid.started:
		await get_tree().process_frame
	raid.player.global_position = Vector3(0,1,0)
	raid.player._yaw = 0.
	raid.player._pitch = -.1
	raid.player.view.set_third_person(true)
	await sample("raid")
	raid.player.view.set_third_person(false)
	await sample("hands")
	if expanded and OS.get_environment("LH_OPERATOR_PAIRS")=="1":
		await _paired_cost(raid.player)
	await _visitors(raid)
	var haul := ""
	var original_count := 0
	if expanded:
		assert(raid.player.loadout.slots.belt.parts.utility.contents.count_of("med_bandage") == 1)
		for loose: LooseItem in get_tree().get_nodes_in_group("loose_items"):
			var item := loose.stack
			if item.found_in_raid and item.id == "ind_fuse" and raid.player.loadout.can_store(item):
				haul = item.id
				original_count = raid.player.loadout.count_item(haul)
				raid.player.global_position = loose.global_position+Vector3.UP*.1
				loose.interact(raid.player)
				break
		assert(haul!="" and raid.player.loadout.count_item(haul)>original_count)
	raid._finish("extracted","Review")
	await get_tree().process_frame
	print("OP result ",Profile.raid_in_progress," ",Profile.stats.extracts)
	if expanded:
		assert(Profile.loadout.count_item(haul)>original_count)
		print("OP recovered ",haul)
		assert(Profile.loadout.slots.belt.parts.utility.contents.count_of("med_bandage") == 1)
		main.show_screen("hub",{"tab":"wardrobe"})
		var returned = main.current.wardrobe
		returned._select("recipes")
		returned._recall(0)
		await capture("returned")
		print("OP returned ",returned.draft.missing)
		assert(returned.draft.missing.is_empty() and not returned.draft.dirty())
		returned.request_leave()
		Profile.begin_raid("perimeter")
		Profile.apply_raid_result({"outcome":"died","kills":{}})
		assert(Profile.loadout.is_empty() and Profile.wardrobe.recipes.size()==2 and Profile.wardrobe.dyes["Pack patch"]=="Night Watch")
		print("OP loss retained recipe and patch")
	get_tree().quit()

func _paired_cost(player: Player) -> void:
	# Alternate the two review fixtures within one loaded Perimeter instance.
	# Only the disposable review profile reaches this path. Restore all original
	# slot references before continuing the normal pickup and extraction checks.
	var l := player.loadout
	var heavy := l.slots
	var standard := heavy.duplicate()
	for k in ["boots","legs","belt"]:
		standard[k] = null
	for k in ["helmet","backpack"]:
		standard[k] = ItemStack.create(heavy[k].id)
	standard.armor = ItemStack.create("armor_jcc_pc4")
	for perspective in ["third","first"]:
		player.view.set_third_person(perspective=="third")
		for i in 8:
			var loaded := i % 4 in [1,2]
			l.slots = heavy if loaded else standard
			l.changed.emit()
			await sample(perspective+("_heavy" if loaded else "_standard"))
	l.slots = heavy
	l.changed.emit()

func _visitors(raid: Raid) -> void:
	# Hold two seeded, ordinary scavengers at their marks during this sample.
	var visitors := []
	for offset in [Vector3(-1,0,-4),Vector3(-11,0,-24)]:
		var npc := Scavenger.new()
		npc.setup(raid,{"pos":offset},"rifle_slr",937+visitors.size())
		npc.rotation.y = PI
		raid.add_child(npc)
		npc.set_physics_process(false)
		visitors.append(npc)
	await sample("scavengers")
	for npc in visitors:
		npc.queue_free()

func _swap(hub,panel) -> void:
	var before := Profile.loadout.to_dict()
	for k in ["armor","helmet","belt","outer"]:
		panel._choose(k,null)
	panel.title.text = "Light"
	panel._edit("new")
	panel._apply()
	assert(not hub.player.loadout.slots.armor and not hub.player.loadout.slots.belt)
	for i in [0,1,0]:
		panel._recall(i)
		assert(not panel.draft.missing)
		panel._apply()
	assert(Profile.loadout.to_dict()==before)
	print("OP switched named kits with contents")

func _try_course(hub, panel) -> void:
	var before := Profile.loadout.to_dict()
	var economy := [Profile.currency,Profile.character.to_dict(),Profile.stats.duplicate(true)]
	panel.course.pressed.emit()
	for action in ["move_forward","sprint","crouch"]:
		Input.action_press(action)
		for i in 100:
			await get_tree().physics_frame
			if hub._course > ["move_forward","sprint","crouch"].find(action):
				break
		print("OP course ",hub.hint.text)
		assert(hub._course == ["move_forward","sprint","crouch"].find(action)+1)
		await capture(action)
		if action != "move_forward":
			Input.action_release(action)
	Input.action_release("move_forward")
	hub.inventory_ui.open_inventory()
	for i in 48:
		await get_tree().physics_frame
	await capture("inventory")
	hub.inventory_ui.abort()
	for i in 10:
		await get_tree().physics_frame
	var event := InputEventAction.new()
	event.action = "pause"
	event.pressed = true
	hub._input(event)
	print("OP course state ",hub._course," unchanged ",Profile.loadout.to_dict()==before," economy ",economy==[Profile.currency,Profile.character.to_dict(),Profile.stats])
	assert(hub.wardrobe and hub._course==-1 and Profile.loadout.to_dict()==before)
	assert(economy==[Profile.currency,Profile.character.to_dict(),Profile.stats])

func _range(hub,panel) -> void:
	# The review profile has a completed tier-two workstation.
	var station := BuildPiece.new()
	station.iid = "review"
	hub.add_child(station)
	Profile.bunker.instances.review = {"def":"gunsmith_2","phase":"completed","container":"","upgrade":{}}
	panel.station = station
	var before := Profile.loadout.to_dict()
	var gun: ItemStack = Profile.loadout.slots.primary
	var unfinished := preload("res://scripts/gunsmith/order.gd").design(gun)
	unfinished.name = "Unfinished work"
	Profile.gunsmith.drafts = {gun.id:unfinished.duplicate(true)}
	panel._select("primary")
	panel._range(Profile.loadout.slots.primary)
	assert(panel.bench)
	if panel.bench:
		assert(panel.bench.d.name != unfinished.name)
		panel.bench.preview._fire()
		await capture("range")
		print("OP range ",panel.bench.preview.readout()," unchanged ",Profile.loadout.to_dict()==before)
		assert(Profile.loadout.to_dict()==before)
		panel.bench.request_leave()
		assert(Profile.gunsmith.drafts.get(gun.id)==unfinished)
	Profile.bunker.instances.erase("review")
	station.queue_free()

func _stress(hub) -> void:
	var start := OS.get_static_memory_usage()
	var peak := start
	var count := get_tree().get_node_count()
	var resources := Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	for i in 30:
		hub.open_wardrobe()
		var panel = hub.wardrobe
		panel._select("belt")
		panel._choose("belt",null)
		panel._apply()
		panel._select("recipes")
		panel._recall(0)
		panel._apply()
		if not Profile.loadout.slots.belt or panel.draft.missing:
			push_error("Failed to restore kit")
		await RenderingServer.frame_post_draw
		peak = maxi(peak,OS.get_static_memory_usage())
		panel.request_leave()
		await get_tree().process_frame
	for i in 30:
		await RenderingServer.frame_post_draw
	print("OP stress initial/peak/final MiB ",start/1048576.," ",peak/1048576.," ",OS.get_static_memory_usage()/1048576.,
		" nodes delta ",get_tree().get_node_count()-count," resources delta ",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)-resources)
