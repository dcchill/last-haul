extends RefCounted
## End-to-end loop through the real screen flow (Main, hub, raid with HUD, results).

var t

func _photo(id: String) -> void:
	var dir := OS.get_environment("LH_KIT_CAPTURE")
	if dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	for i in 10:
		await RenderingServer.frame_post_draw
	var img := t.get_viewport().get_texture().get_image() as Image
	if OS.get_environment("LH_STUDIO_REVIEW") == "1":
		t.eq(img.save_png(dir.path_join(id+".png")),OK,"studio capture")
		return
	img.resize(1280,roundi(img.get_height()*1280.0/img.get_width()),Image.INTERPOLATE_LANCZOS)
	t.eq(img.save_jpg(dir.path_join(id+".jpg"),.94),OK,"capture "+id)

# Compare the existing PBR atlas with the fitted cloth in the same live raid.
# Alternate the order to reduce drift from streaming and shader warmup.
func _sample_cloth(r: Raid) -> void:
	if OS.get_environment("LH_KIT_BENCH") != "1" or DisplayServer.get_name() == "headless":
		return
	var body := r.player.body.skin.body_mesh
	var mat := body.get_surface_override_material(0)
	for on in [false,true,true,false]:
		body.set_surface_override_material(0,mat if on else null)
		for i in 20:
			await RenderingServer.frame_post_draw
		var samples := []
		for i in 120:
			var start := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			samples.append(Time.get_ticks_usec()-start)
		samples.sort()
		print("CLOTH ",on," us median ",samples[60]," p95 ",samples[113]," viewport ",t.get_viewport().size," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," video ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	body.set_surface_override_material(0,mat)

func _wait_raid(main: Node) -> Raid:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < maxi(60000, OS.get_environment("LH_RAID_LOAD_TIMEOUT_MS").to_int()):
		await t.get_tree().process_frame
		if main.current is Raid and main.current.started:
			break
	var r: Raid = main.current
	r.clear_infected()
	return r

func _wait_screen(main: Node, script_name: String, ms := 20000) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < ms:
		await t.get_tree().process_frame
		if main.current and main.current.get_script() and main.current.get_script().resource_path.ends_with(script_name):
			return true
	return false

func test_three_raid_loop() -> void:
	Profile.new_profile()
	Profile.delete_save()
	var main: Node = load("res://scripts/core/main.gd").new()
	t.add_child(main)
	await t.get_tree().process_frame
	t.check(main.current.get_script().resource_path.ends_with("main_menu.gd"), "launches into the main menu")
	main.show_screen("creator")
	main.current.choose_background("paramedic")
	main.current.begin_game()
	t.check(await _wait_screen(main,"bunker_hub.gd"), "a new character enters the bunker")
	t.eq(int(Profile.stats.raids), 0, "clean record before deployment")
	main.current.open_wardrobe()
	var room = main.current.wardrobe
	room._tint("Trousers","Moss")
	room._tint("Jacket","Slate")
	room._select("recipes")
	room.title.text = "First aid"
	room._edit("new")
	room._apply()
	t.eq(Profile.wardrobe.dyes.get("Trousers"),"Moss","apply a bunker fitting")
	await _photo("deployment")
	room.request_leave()
	# --- Raid 1: loot and extract
	main.current.services._deploy()
	var r: Raid = await _wait_raid(main)
	t.check(r.hud != null and r.inventory_ui != null, "raid has HUD and inventory")
	if not OS.get_environment("LH_KIT_CAPTURE").is_empty():
		r.player.view.set_third_person(true)
		await _photo("raid")
		await _sample_cloth(r)
		r.player.view.set_third_person(false)
		await _photo("sleeves")
	# Reproduce a wound through the live damage, HUD and physical treatment paths.
	var hit := DamageInfo.melee(18.0,r.player.global_position,Vector3.RIGHT,null,1.0)
	hit.limb = "arm_l"
	hit.zone = "arm"
	r.player.apply_damage(hit)
	t.check(r.player.condition.bleeding and r.hud.dmg_t > 0, "hit drives bleeding and directional feedback")
	t.check(r.inventory_ui.open("Navigation"),"chart available in the field")
	await t.get_tree().create_timer(1.0).timeout
	r.inventory_ui.shell.activate("Medical")
	var exam = r.inventory_ui.shell.page
	var supplies := Profile.loadout.find_stack(func(s): return s.id == "med_bandage")
	t.check(supplies != null and exam.compatible("torso",supplies),"pressure bandage addresses systemic bleeding")
	if supplies:
		exam._treat("torso",supplies)
		await t.get_tree().create_timer(5.0).timeout
		t.check(not r.player.ui_open and not r.player.condition.bleeding,"manual treatment completes after stowing")
	# A generated container origin may be behind its own counter. Exercise
	# the live sightline check and don't assume the first random roll is usable.
	var storage := preload("res://scripts/coop/storage.gd")
	for c: LootContainer in r.zone.containers:
		if c.grid.is_empty() or c.locked or c.hidden:
			continue
		for side in [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT]:
			r.player.global_position = c.global_position + side * 1.15
			if storage.unobstructed(r.player,c):
				c.interact(r.player)
				if r.inventory_ui.is_open:
					break
		if r.inventory_ui.is_open:
			break
	t.check(r.inventory_ui.is_open, "searching opens the transfer UI")
	if not r.inventory_ui.is_open:
		main.queue_free()
		await t.get_tree().process_frame
		return
	r.inventory_ui.panel._take_all()
	r.inventory_ui._set_open(false)
	var shard := ItemStack.create("val_shard")
	shard.found_in_raid = true
	Profile.loadout.add_auto(shard)
	t.eq(r.conditions.zone, "everglades", "normal hub deployment uses the flagship map")
	var north: ExtractionPoint = r.zone.extractions.filter(func(e): return e.extract_id.begins_with("highway_"))[0]
	r.player.global_position = north.zone_pos() + Vector3(0, 0.2, 0)
	north.interact(r.player)
	var start := Time.get_ticks_msec()
	while is_instance_valid(r) and not r.finished and Time.get_ticks_msec() - start < 20000:
		if is_instance_valid(r) and is_instance_valid(r.player):
			r.player.global_position = north.zone_pos() + Vector3(0, 0.2, 0)
		await t.get_tree().process_frame
	t.check(await _wait_screen(main, "results.gd"), "extraction leads to the results screen")
	t.eq(int(Profile.stats.extracts), 1, "extraction recorded")
	await _photo("return")
	t.check(Profile.loadout.count_item("val_shard") == 1, "extracted loot carried home")
	# --- Hub: move loot to stash, sell, buy, treat
	var back = main.current.find_children("*","Button",true,false).filter(func(b): return b.text == "Return to wardrobe")
	t.eq(back.size(),1,"wardrobe return available")
	back.front().pressed.emit()
	await t.get_tree().process_frame
	var fitting = main.current.wardrobe
	t.check(fitting != null and fitting.draft.slots.primary == Profile.loadout.slots.primary,"surviving instance ready to fit")
	fitting._tint("Jacket","Riverbed")
	fitting._select("recipes")
	fitting.title.text = "After extraction"
	fitting._edit("new")
	fitting._apply()
	t.eq(Profile.wardrobe.dyes.Jacket,"Riverbed","use the newly earned cloth")
	await _photo("unlocked")
	fitting.request_leave()
	var hub = main.current.services
	var s := Profile.loadout.find_stack(func(x): return x.id == "val_shard")
	Profile.loadout.remove_stack(s)
	Profile.stash.add_auto(s)
	var cur := Profile.currency
	hub._sell_salvage()
	t.check(Profile.currency > cur, "salvage sold for scrip")
	cur = Profile.currency
	hub._buy("treat_suppressant")
	t.check(Profile.currency < cur and Profile.owned_count("treat_suppressant") >= 1, "bought a suppressant")
	var sup0: float = Profile.infection.suppression
	hub._use_in_hub(Profile.loadout.find_stack(func(x): return x.id == "treat_suppressant"))
	t.check(Profile.infection.suppression > sup0, "treatment applied in the settlement")
	# --- Raid 2: die
	hub._deploy()
	r = await _wait_raid(main)
	t.eq(int(r.conditions.raid_no), 2, "second raid uses the next raid number")
	r.player.condition.kill("test")
	t.check(await _wait_screen(main, "results.gd", 15000), "death leads to the results screen")
	t.check(Profile.loadout.is_empty(), "death forfeits carried gear")
	t.eq(int(Profile.stats.deaths), 1, "death recorded")
	# --- Persistence across sessions
	var stash_n := Profile.stash.entries.size()
	var money := Profile.currency
	Profile.save()
	Profile.new_profile()
	Profile.load_save()
	t.eq(Profile.stash.entries.size(), stash_n, "stash persists across sessions")
	t.eq(Profile.currency, money, "currency persists across sessions")
	t.eq(int(Profile.stats.raids), 2, "raid count persists")
	t.eq(Profile.wardrobe.recipes.front().title,"First aid","recipe survives field loss")
	t.check(preload("res://scripts/inventory/outfit.gd").unlocked("Riverbed"),"extraction pattern kept")
	# --- Raid 3: re-equip from the issue kit path, then abandon (MIA)
	main.show_screen("hub", {"tab": "operations"})
	await t.get_tree().process_frame
	hub = main.current.services
	if Profile.stash.stacks().filter(func(x): return x.def().has("weapon")).size() > 0:
		var w: ItemStack = Profile.stash.stacks().filter(func(x): return x.def().has("weapon"))[0]
		Profile.stash.remove(w)
		Profile.loadout.equip("primary", w)
	hub._deploy()
	r = await _wait_raid(main)
	t.check(r.player.weapons.stack != null or Profile.loadout.slots.primary != null, "re-equipped for raid 3")
	# Allow the newly deployed world to enter the running state before opening pause.
	await t.get_tree().create_timer(1.2).timeout
	r.hud._toggle_pause()
	r.abandon()
	t.check(await _wait_screen(main, "results.gd"), "abandoning shows results")
	t.eq(Profile.last_result.outcome, "mia", "abandon resolves as MIA")
	main.queue_free()
	await t.get_tree().process_frame
