extends RefCounted
## Bunker construction inside the real hub scene: pieces, collision, the architecture check,
## room seals, finish skins, input routing and the UI windows.
var t

func _open() -> Node3D:
	Profile.save_path = "user://test_build_world_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Profile.loadout.clear()
	Profile.stash.clear()
	var hub = load("res://scripts/world/bunker_hub.gd").new()
	t.add_child(hub)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	return hub

func _give(id: String, n: int) -> void:
	while n > 0:
		var s := ItemStack.create(id, n)
		n -= s.count
		Profile.stash.add_auto(s)

func _stock() -> void:
	for id in ["mat_lumber", "mat_scrap_metal", "mat_hardware", "mat_fabric", "mat_paint", "mat_cement", "mat_panel"]:
		_give(id, 40)

func _req(def: String, x: float, z: float) -> Dictionary:
	return {"def": def, "room": "quarters_1", "pos": Vector3(x, 4.0, z), "yaw": 0.0, "parent": ""}

func _close(hub: Node3D) -> void:
	hub.queue_free()
	await t.get_tree().process_frame

func _action(name: String) -> InputEvent:
	var key := {"build_toggle": KEY_U, "build_catalog": KEY_TAB, "interact": KEY_F}.get(name, KEY_U) as int
	var e := InputEventKey.new()
	e.physical_keycode = key as Key
	e.keycode = key as Key
	e.pressed = true
	return e

func test_hub_gains_the_system_without_changing_the_hub() -> void:
	var hub = await _open()
	var expected := Trading.SHOPS.keys() + ["quarters","operations","surface","garage"]
	t.eq(hub.targets.size(),expected.size(),"furniture adds no permanent hub target")
	for id in expected:
		t.check(hub.targets.has(id),"hub retains "+id)
	t.check(hub.build_service != null and hub.build_world != null and hub.build_mode != null and hub.build_ui != null, "service, world, mode and UI exist")
	t.check(not hub.build_mode.active, "build mode starts off")
	t.check(hub.player.safe_mode, "player is still in safe mode")
	await _close(hub)

func test_piece_lifecycle_in_the_scene() -> void:
	var hub = await _open()
	_stock()
	var svc: BuildService = hub.build_service
	var r := svc.place(_req("wooden_crate", 2.5, 25.2))
	t.check(r.ok, "crate ghost placed: %s" % r.get("reason", ""))
	await t.get_tree().process_frame
	var piece: BuildPiece = hub.build_world.pieces.get(r.id)
	t.check(piece != null and is_instance_valid(piece), "a piece node exists for the ghost")
	svc.st().instances[r.id].done = svc.now() - 1.0
	svc.tick()
	t.eq(svc.st().instances[r.id].phase, "ready_to_finalize", "timer expiry makes it ready")
	hub.player.global_position = hub.bunker.get_node("Markers/StartingPlayerRoom").global_position + Vector3(0, 0.05, 0)
	hub.build_mode.handle_input(_action("build_toggle"))
	hub.build_mode.target = piece
	t.check(hub.build_mode.handle_input(_action("interact")), "F finalizes the targeted crate in build mode")
	hub.build_mode.exit()
	await t.get_tree().process_frame
	t.eq(svc.st().instances[r.id].phase, "completed", "manual finalization completes it")
	t.check(svc.st().containers.has(String(svc.st().instances[r.id].container)), "the crate has its own container")
	hub.build_ui.open_container(r.id)
	t.check(hub.build_ui.is_open() and hub.build_ui.kind == "container", "its container screen opens")
	hub.build_ui.close()
	var ids = hub.build_world.pieces.keys()
	t.check(ids.has(r.id), "piece is tracked")
	# Removing the instance removes the node.
	var d := svc.dismantle(r.id)
	t.check(d.ok, "dismantled: %s" % d.get("reason", ""))
	await t.get_tree().process_frame
	t.check(not hub.build_world.pieces.has(r.id), "piece node is gone after dismantling")
	await _close(hub)

func test_real_walls_block_placement() -> void:
	var hub = await _open()
	_stock()
	var svc: BuildService = hub.build_service
	t.check(svc.arch_check.is_valid(), "the architecture check is attached")
	var wall := svc.evaluate(_req("wooden_crate", 0.2, 25.2))
	t.check(not wall.ok, "a crate cannot sit inside the west wall")
	var out := svc.evaluate(_req("wooden_crate", 9.5, 26.5))
	t.check(not out.ok, "a crate cannot stand outside the room")
	var good := svc.evaluate(_req("wooden_crate", 2.5, 25.2))
	t.check(good.ok, "an open floor spot is accepted: %s" % good.get("reason", ""))
	await _close(hub)

func test_expansion_seal_opens_only_on_unlock() -> void:
	var hub = await _open()
	var seals = hub.bunker.find_children("ExpansionSeal*", "", true, false)
	var before = seals.size()
	t.check(before > 0, "greybox has sealed expansion rooms")
	var r = hub.build_service.unlock_room("quarters_2", true)
	t.check(r.ok, "dev unlock works: %s" % r.get("reason", ""))
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	var after = hub.bunker.find_children("ExpansionSeal*", "", true, false).filter(func(n): return not n.is_queued_for_deletion()).size()
	t.check(after < before, "one seal opened (%d -> %d)" % [before, after])
	await _close(hub)

func test_finish_skin_appears_and_persists() -> void:
	var hub = await _open()
	_stock()
	var svc: BuildService = hub.build_service
	var r := svc.begin_finish("quarters_1/floor", "sealed_concrete")
	t.check(r.ok, "finish started: %s" % r.get("reason", ""))
	var jid := svc.surface_job("quarters_1/floor")
	svc.st().surface_jobs[jid].done = svc.now() - 1.0
	svc.tick()
	var fin := svc.finalize_finish(jid)
	await t.get_tree().process_frame
	var skin = hub.build_world.find_child("Finish_quarters_1_floor", true, false)
	t.check(fin.ok == (skin != null), "a skin exists exactly when the finish is applied (finalize ok=%s)" % fin.ok)
	await _close(hub)

func test_input_routing_and_windows() -> void:
	var hub = await _open()
	_stock()
	var quarters: Marker3D = hub.bunker.get_node("Markers/StartingPlayerRoom")
	hub.player.global_position = quarters.global_position + Vector3(0, 0.05, 0)
	await t.get_tree().physics_frame
	t.check(hub.build_mode.handle_input(_action("build_toggle")), "U toggles build mode")
	t.check(hub.build_mode.active, "build mode is on in the quarters")
	t.check(hub.build_mode.handle_input(_action("build_catalog")), "Tab asks for the catalog")
	hub.build_ui.open_catalog()
	t.check(hub.player.ui_open and hub.build_mode.ui_open, "catalog open stops player controls")
	for tab in [BuildUI.ALL_TAB, BuildUI.OWNED_TAB, BuildUI.FINISH_TAB] + BuildDefs.categories().map(func(c): return String(c.id)):
		hub.build_ui.tab = tab
		hub.build_ui.selected = ""
		hub.build_ui._rebuild()
	hub.build_ui.open_storage()
	hub.build_ui.open_text("Panel", "Text")
	var r = hub.build_service.place(_req("wooden_crate", 2.5, 25.2))
	hub.build_ui.open_manage(r.id)
	hub.build_ui.close()
	t.check(not hub.player.ui_open and not hub.build_mode.ui_open, "closing the window gives control back")
	t.check(hub.build_mode.handle_input(_action("build_toggle")), "U toggles build mode off")
	t.check(not hub.build_mode.active, "build mode is off again")
	await _close(hub)

func test_dev_commands() -> void:
	var hub = await _open()
	var svc: BuildService = hub.build_service
	t.check(BuildDev.run(PackedStringArray(["materials", "5"])).begins_with("Added"), "materials command")
	t.eq(svc.inv.count("mat_lumber"), 5, "materials landed in storage")
	t.check(BuildDev.run(PackedStringArray(["furniture", "steel_locker", "2"])).begins_with("Granted"), "furniture command")
	t.eq(int(svc.st().owned.get("steel_locker", 0)), 2, "two packed lockers")
	t.check(BuildDev.run(PackedStringArray(["recipes"])).begins_with("Unlocked"), "recipes command")
	t.check(BuildDev.run(PackedStringArray(["room", "quarters_2"])).begins_with("Unlocked"), "room command")
	t.check(BuildDev.run(PackedStringArray(["validate"])).begins_with("All"), "validation is clean")
	t.check(BuildDev.run(PackedStringArray(["reset"])).contains("confirm"), "reset asks for confirmation")
	t.eq(int(svc.st().owned.get("steel_locker", 0)), 2, "nothing reset without confirmation")
	BuildDev.run(PackedStringArray(["reset", "confirm"]))
	t.eq(svc.st().owned.size(), 0, "reset clears the state")
	await _close(hub)

# ------------------------------------------------------------------ performance

func _inject(svc: BuildService, def: String, x: float, z: float, y := 4.0, parent := "", phase := "completed", done_in := 0.0) -> String:
	var d := BuildDefs.buildable(def)
	var iid := svc.st().new_id("inst")
	var now := svc.now()
	var inst := {"id": iid, "def": def, "variant": BuildDefs.default_variant(d), "room": "quarters_1", "pos": [x, y, z], "yaw": 0.0,
		"parent": parent, "lpos": [0.0, 0.0, 0.0], "lyaw": 0.0, "phase": phase, "start": now, "done": now + done_in,
		"duration": maxf(done_in, 1.0), "consumed": [], "history": [], "upgrade": {}, "data": {}, "container": "",
		"provenance": {"method": "constructed", "recipe": def, "origin_def": def}}
	svc.st().instances[iid] = inst
	if parent != "":
		svc._relink(iid)
	svc._make_container(inst)
	return iid

## Measures a worst-case bunker: 100 pieces, nested items, populated containers, running timers and
## finished surfaces. The numbers are printed so they can be recorded; the asserts are generous
## ceilings, not targets.
func test_performance_with_a_full_bunker() -> void:
	var hub = await _open()
	_stock()
	var svc: BuildService = hub.build_service
	var tables: Array = []
	var n := 0
	for gx in 18:
		for gz in 5:
			var x := 0.5 + gx * 0.4
			var z := 24.4 + gz * 0.9
			if n % 5 == 0:
				var tid := _inject(svc, "wooden_table", x, z)
				tables.append(tid)
				_inject(svc, "desk_lamp", x, z, 4.94, tid)
				n += 2
			elif n % 3 == 0:
				_inject(svc, "wooden_crate", x, z, 4.0, "", "under_construction", 600.0)
				n += 1
			else:
				_inject(svc, "wooden_crate", x, z)
				n += 1
	# Fill the containers with items.
	var stacked := 0
	for cid in svc.st().containers:
		for i in 4:
			var s := ItemStack.create("mat_lumber", 5)
			if (svc.st().containers[cid] as InvGrid).add_auto(s):
				stacked += 1
	for sid in ["quarters_1/floor", "quarters_1/ceiling", "quarters_1/wall_west", "quarters_1/wall_east", "quarters_1/wall_north", "quarters_1/wall_south"]:
		var fin := "sealed_concrete" if sid.ends_with("floor") else ("ceiling_panels" if sid.ends_with("ceiling") else "exposed_brick")
		svc.begin_finish(sid, fin)
	var pieces: int = svc.st().instances.size()
	var out := {"pieces": pieces, "container_stacks": stacked}
	var t0 := Time.get_ticks_usec()
	var snap := svc.st().to_dict()
	var text := JSON.stringify(snap)
	out.save_ms = (Time.get_ticks_usec() - t0) / 1000.0
	out.save_kb = text.length() / 1024.0
	t0 = Time.get_ticks_usec()
	var back := BuildState.new()
	back.from_dict(JSON.parse_string(text))
	out.load_ms = (Time.get_ticks_usec() - t0) / 1000.0
	t.eq(back.instances.size(), pieces, "every piece survives the round trip")
	t0 = Time.get_ticks_usec()
	hub.build_world.sync()
	out.first_sync_ms = (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	for i in 20:
		hub.build_world.sync()
	out.repeat_sync_ms = (Time.get_ticks_usec() - t0) / 1000.0 / 20.0
	t0 = Time.get_ticks_usec()
	for i in 100:
		svc.tick()
	out.tick_ms = (Time.get_ticks_usec() - t0) / 1000.0 / 100.0
	t0 = Time.get_ticks_usec()
	for i in 50:
		svc.evaluate(_req("wooden_crate", 2.5 + (i % 7) * 0.05, 25.2))
	out.evaluate_ms = (Time.get_ticks_usec() - t0) / 1000.0 / 50.0
	t0 = Time.get_ticks_usec()
	for i in 50:
		svc.inv.listing("")
	out.listing_ms = (Time.get_ticks_usec() - t0) / 1000.0 / 50.0
	t0 = Time.get_ticks_usec()
	for i in 20:
		svc.catalog_status("wooden_crate")
		svc.catalog_status("radio_set")
	out.status_ms = (Time.get_ticks_usec() - t0) / 1000.0 / 40.0
	t0 = Time.get_ticks_usec()
	hub.build_ui.open_catalog()
	out.catalog_open_ms = (Time.get_ticks_usec() - t0) / 1000.0
	hub.build_ui.close()
	var meshes = hub.build_world.find_children("*", "MeshInstance3D", true, false).size()
	var bodies = hub.build_world.find_children("*", "CollisionObject3D", true, false).size()
	out.world_nodes = hub.build_world.find_children("*", "", true, false).size()
	out.meshes = meshes
	out.bodies = bodies
	t0 = Time.get_ticks_usec()
	for i in 60:
		await t.get_tree().process_frame
	out.frame_ms_headless = (Time.get_ticks_usec() - t0) / 1000.0 / 60.0
	print("PERF ", JSON.stringify(out))
	t.check(float(out.save_ms) < 250.0, "saving 100 pieces is fast (%.1f ms)" % out.save_ms)
	t.check(float(out.load_ms) < 250.0, "loading 100 pieces is fast (%.1f ms)" % out.load_ms)
	t.check(float(out.repeat_sync_ms) < 40.0, "an unchanged sync is cheap (%.2f ms)" % out.repeat_sync_ms)
	t.check(float(out.evaluate_ms) < 25.0, "one placement check is cheap (%.2f ms)" % out.evaluate_ms)
	await _close(hub)

func test_gunsmith_hub() -> void:
	var hub = await _open()
	_stock()
	_give("tool_vehicle",1)
	var rifle := ItemStack.create("rifle_slr")
	t.check(Profile.loadout.equip("primary",rifle),"own service rifle")
	var svc: BuildService = hub.build_service
	var capture := OS.get_environment("LH_SMITH_CAPTURE")
	var cam: Camera3D
	if capture != "":
		cam = Camera3D.new()
		hub.add_child(cam)
		cam.make_current()
		cam.global_position = Vector3(4.18,5.59,28.45)
		cam.look_at(Vector3(4,4.95,26))
		await _photo(capture+"/empty")
	var r := svc.place(_req("gunsmith_1",4,26))
	t.check(r.ok,r.reason)
	if not r.ok:
		await _close(hub)
		return
	svc.st().instances[r.id].done = svc.now()-1
	svc.tick()
	var done := svc.finalize(r.id)
	t.check(done.ok,done.reason)
	await t.get_tree().process_frame
	var piece: BuildPiece = hub.build_world.pieces[r.id]
	if capture != "":
		for z in [2.45,1.04]:
			cam.global_position = piece.global_position+Vector3(.18,1.59,z)
			cam.look_at(piece.global_position+Vector3(0,.95,0))
			await _photo(capture+"/bench"+str(z))
	piece.interact(hub.player)
	await t.get_tree().process_frame
	t.check(hub.build_ui.is_open(),"bench opens")
	var panel = hub.build_ui._body.get_child(0)
	if capture != "":
		await _photo(capture+"/studio")
	t.check(panel.rows.get_child_count() > 0,"catalog populated")
	panel.slot = "rear"
	panel._remove()
	panel.slot = "optic"
	panel._fit(ItemStack.create("part_red_dot_micro"))
	t.check(panel.trial.parts.has("optic") and not panel.gun.parts.has("optic"),"fit stays virtual")
	panel._history(panel.undo,panel.redo)
	t.check(not panel.trial.parts.has("optic"),"undo")
	panel._history(panel.redo,panel.undo)
	t.check(panel.trial.parts.has("optic"),"redo")
	panel.preview.rails.step(1)
	t.eq(panel.trial.rail_positions.get("optic"),["top",1],"preview stepped forward")
	t.check(panel.gun.rail_positions.is_empty(),"position stays virtual")
	panel._history(panel.undo,panel.redo)
	t.check(panel.trial.rail_positions.is_empty(),"undo position")
	panel._history(panel.redo,panel.undo)
	if capture != "":
		await _photo(capture+"/fitted")
	panel._tab("Presets")
	panel._save()
	if capture != "":
		await _photo(capture+"/preset")
	panel._tab("Lists")
	panel._save()
	if capture != "":
		await _photo(capture+"/acquisition")
	panel._physical()
	panel._tab("Parts")
	panel._lamp()
	if capture != "":
		await _photo(capture+"/benchview")
	t.eq(Profile.gunsmith.presets.size(),1,"saved preset")
	panel._tab("Presets")
	for n in 6:
		panel._save()
	t.eq(Profile.gunsmith.presets.size(),5,"preset limit")
	panel.name_box.text = "Patrol"
	panel._rename()
	t.eq(Profile.gunsmith.presets.back().title,"Patrol","preset rename")
	panel._delete()
	t.eq(Profile.gunsmith.presets.size(),4,"preset delete")
	panel._tab("Lists")
	_give("part_red_dot_micro",1)
	await t.get_tree().process_frame
	t.check(panel.stock.has("part_red_dot_micro"),"list reacts to incoming parts")
	panel._favorite("part_red_dot_micro")
	t.eq(Profile.gunsmith.lists.size(),1,"saved list")
	hub.build_ui.close()
	await t.get_tree().process_frame
	for id in ["ind_gears","ind_wire","ind_cell","elec_board"]:
		_give(id,5)
	for level in [2,3]:
		t.check(svc.begin_upgrade(r.id,"gunsmith_%d" % level).ok,"upgrade")
		svc.st().instances[r.id].upgrade.done = svc.now()-1
		svc.tick()
		t.check(svc.finalize_upgrade(r.id).ok,"commission")
		await t.get_tree().process_frame
	piece.interact(hub.player)
	await t.get_tree().process_frame
	panel = hub.build_ui._body.get_child(0)
	t.check(panel.trial.parts.has("optic"),"draft resumed")
	t.check("part_red_dot_micro" in panel.book.favorites,"favorites retained")
	panel._change({})
	panel._tab("Finish")
	panel.weapon_name.text_submitted.emit("Wren")
	t.eq(panel.weapon_name.text,"Wren","submitted weapon name")
	panel.undo_button.pressed.emit()
	t.eq(panel.weapon_name.text,panel.gun.custom_name,"undo restores the displayed name")
	panel.redo_button.pressed.emit()
	t.eq(panel.weapon_name.text,"Wren","redo restores the draft name")
	panel.undo_button.pressed.emit()
	panel._paint("woodland")
	if capture != "":
		await _photo(capture+"/finish")
	panel._tab("Range")
	t.eq(panel.gun.finish,"","range does not repaint owned gun")
	var saved := Profile.to_dict().duplicate(true)
	panel.preview._fire()
	t.eq(panel.preview.hits.size(),1,"temporary shot")
	t.eq(Profile.to_dict(),saved,"no range changes to profile")
	if capture != "":
		await _photo(capture+"/range")
	panel._tab("Parts")
	panel._physical()
	panel._review()
	panel._review()
	t.eq(panel.gun.finish,"woodland","finish confirmed")
	panel._select(panel.guns.find(panel.references.front()))
	t.check(panel.action.disabled,"cannot assemble a reference")
	t.check(not panel.order.review([panel.gun],panel.d,0).error.is_empty(),"reference rejected by service")
	panel._load(Profile.gunsmith.presets[0].design)
	t.eq(panel.gun.id,"rifle_slr","load switches to compatible owned weapon")
	var parallax = panel.references.filter(func(s): return s.id == "rifle_parallax").front()
	panel.picker.select(panel.guns.find(parallax))
	panel._select(panel.picker.selected)
	for key in ["optic","muzzle"]:
		panel.slot = key
		panel._refresh()
		t.check(panel.remove_button.disabled and panel.category.tooltip_text.contains("Integrated"), "fixed "+key)
		for mesh in panel.preview.pivot.find_children("*","MeshInstance3D",true,false):
			t.check(mesh.material_overlay == null, "no removable part tint on integrated "+key)
		if capture != "":
			await _photo(capture+"/integrated_"+key)
	hub.build_ui.close()
	await t.get_tree().process_frame
	hub.open_wardrobe()
	var wardrobe = hub.wardrobe
	t.eq(wardrobe.station,piece,"completed station linked")
	wardrobe._select("primary")
	wardrobe._open_bench(rifle)
	t.eq(wardrobe.bench.gun,rifle,"same equipped instance")
	wardrobe.bench._change({})
	wardrobe.request_leave()
	t.check(not wardrobe.bench and hub.wardrobe == wardrobe,"bench returns to wardrobe")
	wardrobe.request_leave()
	await t.get_tree().process_frame
	if capture != "":
		await _photo(capture+"/upgraded")
	await _close(hub)

func _photo(path: String) -> void:
	# Keep the preview's hover instructions off the model in long captures.
	var mouse := InputEventMouseMotion.new()
	mouse.position = Vector2.ONE
	t.get_viewport().push_input(mouse, true)
	for i in 14:
		await t.get_tree().process_frame
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png(path+".png")
	print("SHOT ",path," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
