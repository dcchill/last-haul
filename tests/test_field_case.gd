extends RefCounted
## Real walkable hub. LH_CASE_CAPTURE optionally saves matched views to a directory.
var t
const Station := preload("res://scripts/build/bunker_station.gd")
const Case := preload("res://scripts/build/field_case.gd")
var camera: Camera3D
var folder := OS.get_environment("LH_CASE_CAPTURE")
const SITE := Vector3(2.5, 4, 25.2)

func _capture(hub, name: String, at: Vector3, aim: Vector3) -> void:
	if folder.is_empty():
		return
	if camera == null:
		camera = Camera3D.new()
		hub.add_child(camera)
		camera.fov = 65.0
	camera.make_current()
	camera.global_position = SITE + at
	camera.look_at(SITE + aim)
	for n in 65:
		await RenderingServer.frame_post_draw
	var times := []
	var prior := Time.get_ticks_usec()
	for n in 90:
		await RenderingServer.frame_post_draw
		var current := Time.get_ticks_usec()
		times.append((current - prior) * .001)
		prior = current
	times.sort()
	print("CASE ", name, " median / p95 / worst ", times[45], " / ", times[85], " / ", times.back(),
			" calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" primitives ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			" VRAM MiB ", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0)
	var path := folder.path_join(name + ".jpg")
	t.eq(camera.get_viewport().get_texture().get_image().save_jpg(path, .95), OK, path)

func _views(hub, stage: String) -> void:
	await _capture(hub, stage+"_approach", Vector3(1.96,1.61,2.22), Vector3(0,.9,0))
	await _capture(hub, stage+"_near", Vector3(.12,1.61,.84), Vector3(0,.93,0))

func _check_masonry(hub) -> void:
	var count: Vector2i = hub.bunker.get_meta("finish_batches")
	t.eq(hub.bunker.find_children("MasonryBatch*","MeshInstance3D",true,false).size(),count.y,"all masonry batches surviving hub reload")

func test_field_case_hub() -> void:
	Profile.save_path = "user://case_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Profile.stash.clear()
	var hub = load("res://scripts/world/bunker_hub.gd").new()
	t.add_child(hub)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	var svc: BuildService = hub.build_service
	_check_masonry(hub)
	for id in ["mat_lumber", "mat_fabric", "mat_scrap_metal", "mat_hardware","ind_cell"]:
		t.check(Profile.stash.add_auto(ItemStack.create(id, 10)), "stock "+id)
	var event := svc.place({"def":"wooden_table", "room":"quarters_1", "pos":SITE})
	t.check(event.ok, event.reason)
	if not event.ok:
		hub.queue_free()
		return
	var iid: String = event.id
	svc.st().instances[iid].done = svc.now()-1
	svc.tick()
	t.check(svc.finalize(iid).ok, "finish table")
	await t.get_tree().process_frame
	await _views(hub, "before")
	var piece: BuildPiece = hub.build_world.pieces[iid]
	var player: Player = hub.player
	var entry := player.global_position
	player.global_position = SITE + Vector3(0,.02,1.1)
	player._yaw = 0
	player._pitch = deg_to_rad(-32)
	var funds := Profile.currency
	var before := svc.inv.totals()
	var next := svc.upgrade_check(iid,"field_case")
	t.check(next.ok,next.get("reason","fits"))
	if not next.ok:
		hub.queue_free()
		return
	var path := Profile.save_path
	Profile.save_path = path+"/unwritable"
	t.check(not svc.begin_upgrade(iid,"field_case").ok, "cannot commit a job while storage is inaccessible")
	t.eq(svc.inv.totals(), before, "failed save returns materials")
	Profile.save_path = path
	t.check(svc.begin_upgrade(iid,"field_case").ok,"fitments")
	var charged := svc.inv.totals()
	Profile.save_path = path+"/unwritable"
	t.check(not svc.cancel_upgrade(iid).ok,"failed refund cannot cancel")
	t.eq(svc.inv.totals(),charged,"failed refund is not delivered")
	Profile.save_path = path
	t.check(svc.cancel_upgrade(iid).ok,"cancel with full refund")
	t.eq(svc.inv.totals(),before,"cancel returns materials")
	hub.build_ui.open_manage(iid)
	await t.get_tree().process_frame
	_press(hub,"Fit a field case")
	hub.build_ui.close()
	t.check(not svc.begin_upgrade(iid,"field_case").ok,"no duplicate upgrade")
	var cost := BuildDefs.upgrade_def("field_case")
	for id in cost.cost:
		t.eq(before[id]-svc.inv.count(id),cost.cost[id],"cost charged once "+id)
	t.check(not svc.finalize_upgrade(iid,[{"pos":SITE,"radius":.35,"height":1.8}]).ok,"can't trap player")
	Profile.save_path = path+"/unwritable"
	t.check(not svc.finalize_upgrade(iid).ok,"failed finalization remains ready")
	t.eq(piece.inst().def,"wooden_table","previous piece kept")
	Profile.save_path = path
	piece.interact(player)
	await t.get_tree().process_frame
	t.eq(piece.inst().def,"field_case","fitted case in hub")
	t.check(svc.finalize_upgrade(iid).get("already",false),"replayed finalization")
	t.eq(piece.inst().history.size(),1,"one material record")
	t.eq(Profile.currency,funds,"no commission")
	if piece.inst().def != "field_case":
		hub.queue_free()
		return
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	player._update_interaction(0.0,false)
	t.eq(player.focus,piece,"player can target the installed case from the aisle")
	var station := Station.new(piece)
	var gun := ItemStack.create("rifle_m16_service")
	var optic := ItemStack.create(AROptic.SENTINEL)
	optic.battery = 0.37
	optic.optic = 0.82
	optic.ar.color = 2
	t.check(Profile.stash.add_auto(optic), "add Sentinel")
	t.eq(WeaponParts.fit(gun, optic, [Profile.stash]), "", "install display optic")
	gun.custom_name = "Westbound"
	gun.found_in_raid = true
	t.check(Profile.stash.add_auto(gun),"add gun")
	t.check(station.move("tray", ItemStack.create(gun.id), true) != "","refuse foreign stack")
	t.check(station.move("left",gun,true) != "","physical fit")
	Profile.coop_pending = true
	t.check(station.move("tray",gun,true) != "","escrow lock")
	Profile.coop_pending = false
	Profile.save_path = path+"/unwritable"
	t.check(station.move("tray",gun,true) != "","write failed")
	t.check(Profile.stash.contains(gun) and not svc.st().catalogued.has(gun.id),"rollback exact weapon")
	Profile.save_path = path
	piece.interact(player)
	await t.get_tree().process_frame
	t.eq(hub.build_ui.kind,"display","physical panel")
	_press(hub,"Display   /   Westbound")
	await t.get_tree().process_frame
	t.eq(station.slots().get("tray"),gun,"moved original")
	var damaged := svc.st().to_dict()
	damaged.displays[iid].center = damaged.displays[iid].tray.duplicate(true)
	damaged.displays[iid].right = {"id":123}
	damaged.catalogued.stray = true
	var repaired := BuildState.new()
	repaired.from_dict(damaged)
	t.eq(repaired.displays[iid].size(),1,"only one copy of a serialized weapon")
	t.eq(repaired.catalogued.size(),1,"only recognized keepsakes in the notes")
	repaired.from_dict(repaired.to_dict())
	t.eq(repaired.quarantine.size(),2,"damaged records kept for recovery")
	t.check(not Profile.stash.contains(gun) and svc.inv.count(gun.id) == 0,"no competing ownership")
	t.check(not gun.market_id.is_empty(),"permanent identity")
	t.check(station.move("tray",gun,true) != "","stale click rejected")
	t.check(not svc.dismantle(iid).ok,"can't dismantle occupied case")
	t.eq(Trading.sell(gun),0,"sale rejected while displayed")
	var items := {}
	for slot in ["left","center","right"]:
		var stack := ItemStack.create(Case.SETS[0].items[items.size()])
		t.check(Profile.stash.add_auto(stack),"add "+stack.id)
		t.eq(station.move(slot,stack,true),"","display "+stack.id)
		items[slot] = stack
	await t.get_tree().process_frame
	_press(hub,"Collection notes")
	await t.get_tree().process_frame
	await _capture(hub,"collection",Vector3(.12,1.61,.84),Vector3(0,.93,0))
	hub.build_ui.close()
	player.global_position = entry
	await _views(hub,"after")
	if not folder.is_empty():
		piece._mesh.get_node("CaseLight").visible = false
		await _capture(hub,"unlit_near",Vector3(.12,1.61,.84),Vector3(0,.93,0))
		piece._mesh.get_node("CaseLight").visible = true
		await _capture(hub,"side",Vector3(-1.38,1.55,.42),Vector3(0,1.07,0))
		camera = null
	player.global_position = SITE + Vector3(0,.02,1.1)
	for slot in Case.SLOTS:
		t.check(piece._mesh.has_node(slot),"visible "+slot)
	var mask: Dictionary = hub.party_layout()
	t.check(mask.case_models.has(iid),"visible to guests")
	var face: Dictionary = Case.preview(gun).parts.optic
	t.eq(face.id, optic.id, "visitor sees the installed optic")
	t.check(not face.has("ar") and not face.has("optic") and not face.has("bat"), "firmware and pack stay private")
	t.check(not JSON.stringify(mask).contains(gun.market_id) and not JSON.stringify(mask).contains("Westbound"),"private metadata excluded")
	var guest := BuildState.new()
	guest.from_dict(mask)
	t.check(guest.displays.is_empty() and guest.catalogued.is_empty(),"no guest ownership")
	hub.visit(mask)
	t.check(hub._visiting.bunker.displays.is_empty(),"guest has no transferable property")
	t.check(not station.ready("display"),"guest cannot change host display")
	for slot in Case.SLOTS:
		t.check(piece._mesh.has_node(slot),"guest can see "+slot)
	hub._process(0)
	var before_reload := gun.to_dict()
	t.check(Profile.save(),"persist")
	hub.queue_free()
	await t.get_tree().process_frame
	t.check(Profile.load_save(),"reopen")
	hub = load("res://scripts/world/bunker_hub.gd").new()
	t.add_child(hub)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	svc = hub.build_service
	_check_masonry(hub)
	piece = hub.build_world.pieces[iid]
	station = Station.new(piece)
	t.check(station.slots().has("tray"),"reload field case")
	if not station.slots().has("tray"):
		hub.queue_free()
		return
	gun = station.slots().tray
	t.eq(gun.to_dict(),before_reload,"same weapon with parts and state")
	t.eq(AROptic.fitted(gun).to_dict(), optic.to_dict(), "display preserves actual optic and firmware")
	t.check(station.move("tray",gun,false) != "","out of reach")
	hub.player.global_position = SITE + Vector3(0,.02,1.1)
	var stash := Profile.stash
	Profile.stash = InvGrid.new(1,1)
	t.check(station.move("tray",gun,false) != "","full stash")
	Profile.stash = stash
	t.eq(station.slots().get("tray"),gun,"still on display")
	t.eq(station.move("tray",gun,false),"","retrieve")
	t.check(station.move("tray",gun,false) != "","stale withdrawal rejected")
	t.check(stash.contains(gun),"actual gun back in stash")
	t.check(Trading.sell(gun)>0,"sale permitted after retrieval")
	t.eq(Trading.sell(gun),0,"no repeat sale")
	t.check(svc.st().catalogued.has(gun.id) and not stash.contains(gun),"entry survives sale")
	t.check(svc.relocate(iid,SITE + Vector3(.1,0,0),0).ok,"relocate with keepsakes")
	for slot in ["left","center","right"]:
		t.eq(station.move(slot,station.slots().get(slot),false),"","retrieve "+slot)
	t.check(svc.st().displays.is_empty(),"no orphaned displays")
	t.check(svc.dismantle(iid).ok,"clear case dismantles")
	t.check(svc.audit().is_empty(),"no orphaned storage")
	hub.queue_free()
	await t.get_tree().process_frame

func _press(hub, text: String) -> void:
	for button: Button in hub.build_ui._body.find_children("*","Button",true,false):
		if button.text.begins_with(text):
			button.pressed.emit()
			return
	t.check(false, "missing button "+text)

func test_collection_models() -> void:
	var known := {}
	for group in Case.SETS:
		for id in group.items:
			t.check(not known.has(id) and ItemDB.has(id),"unique item "+id)
			known[id] = true
			var model := Case.model(ItemStack.create(id),"center")
			t.check(model != null,"fits in the small pocket "+id)
			if model:
				model.free()
	for id in Case.EXTRA:
		var model := Case.model(ItemStack.create(id),"tray")
		t.check(model != null,"fits in case "+id)
		if model:
			model.free()

func test_workbench_maintenance() -> void:
	Profile.save_path = "user://workshop_%d.json" % OS.get_process_id()
	Profile.new_profile()
	var hub = load("res://scripts/world/bunker_hub.gd").new()
	t.add_child(hub)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	var player: Player = hub.player
	_check_masonry(hub)
	player.set_physics_process(false)
	player.global_position = SITE + Vector3(0,.02,1.1)
	player.rotation.y = 0
	var svc: BuildService = hub.build_service
	for id in ["mat_lumber","mat_scrap_metal","mat_hardware","ind_gears"]:
		t.check(Profile.stash.add_auto(ItemStack.create(id,20)), "stock "+id)
	t.check(Profile.stash.add_auto(ItemStack.create("maint_clean",2)), "stock one cleaning kit")
	var event := svc.place({"def":"workbench","room":"quarters_1","pos":SITE})
	t.check(event.ok,event.reason)
	if not event.ok:
		hub.queue_free()
		return
	var iid: String = event.id
	svc.st().instances[iid].done = svc.now()-1
	svc.tick()
	t.check(svc.finalize(iid).ok,"install")
	await t.get_tree().process_frame
	var piece: BuildPiece = hub.build_world.pieces[iid]
	var station := Station.new(piece)
	var target: ItemStack = player.loadout.slots.primary
	var backup: ItemStack = Profile.stash.stacks().filter(func(s):return s.id=="shotgun_farmhand").front()
	var cleaner: ItemStack = Profile.stash.stacks().filter(func(s):return s.id=="maint_clean").front()
	target.fouling = .9
	backup.fouling = .9
	t.check(backup not in station.weapons(),"tier one handles equipped weapons")
	var path := Profile.save_path
	Profile.save_path = path+"/unwritable"
	t.eq(station.service_weapon(target,cleaner),Station.WRITE_ERROR,"failed service commit")
	t.eq(target.fouling,.9,"gun restored")
	t.eq(cleaner.count,2,"supplies restored")
	Profile.save_path = path
	t.check(Profile.claim_save(),"restore access to save")
	piece.interact(player)
	await t.get_tree().process_frame
	t.eq(hub.build_ui.kind,"crafting","maintenance panel")
	await _capture(hub,"maintenance",Vector3(.12,1.61,.84),Vector3(0,.93,0))
	_press(hub,"Use   /   "+ItemDB.display_name("maint_clean"))
	t.eq(target.fouling,0.0,"cleaned equipped gun, station said "+hub.build_ui._msg_text)
	t.eq(cleaner.count,1,"spent one")
	hub.build_ui.close()
	t.check(svc.begin_upgrade(iid,"workbench_improved").ok,"improve bench")
	svc.st().instances[iid].upgrade.done = svc.now()-1
	svc.tick()
	t.check(svc.finalize_upgrade(iid).ok,"tier two")
	t.check(backup in station.weapons(),"tier two handles stash weapons")
	station.service_weapon(backup,cleaner)
	t.eq(backup.fouling,0.0,"cleaned from stash")
	t.check(not Profile.stash.contains(cleaner),"no supply duplication")
	await t.get_tree().process_frame
	await t.get_tree().physics_frame
	hub.queue_free()
	await t.get_tree().process_frame

func test_installed_stations() -> void:
	Profile.save_path = "user://lab_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Profile.stats.extracts = 1
	var hub = load("res://scripts/world/bunker_hub.gd").new()
	t.add_child(hub)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	hub.player.global_position = SITE + Vector3(0,.02,1.1)
	var svc: BuildService = hub.build_service
	_check_masonry(hub)
	for id in ["mat_lumber","mat_hardware","eq_damaged_terminal","elec_board","ind_wire","bp_radio_set","elec_radio","ind_cell"]:
		t.check(Profile.stash.add_auto(ItemStack.create(id,10)),"stock "+id)
	t.check(svc.study_blueprint("bp_radio_set").ok,"learn radio")
	var table := ""
	for id in ["wooden_table","diagnostic_station","radio_set"]:
		var pos := SITE
		if id == "diagnostic_station":
			pos += Vector3(-.38,.76,-.12)
		if id == "radio_set":
			pos += Vector3(.38,.76,0)
		var event := svc.place({"def":id,"room":"quarters_1","pos":pos,"parent":table})
		t.check(event.ok,id+" "+event.reason)
		if not event.ok:
			hub.queue_free()
			return
		var iid: String = event.id
		svc.st().instances[iid].done = svc.now()-1
		svc.tick()
		t.check(svc.finalize(iid).ok,"install "+id)
		await t.get_tree().process_frame
		if id == "wooden_table":
			table = iid
			continue
		hub.build_world.pieces[iid].interact(hub.player)
		if id == "diagnostic_station":
			t.check(hub.services.visible and hub.services.tabs.current_tab == 2, "restored terminal opens biolab")
			t.check(hub.services.tabs.is_tab_hidden(1), "diagnostics cannot access trader")
			hub.close_service()
		else:
			t.check(hub.inventory_ui.is_open and hub.inventory_ui.shell.active == "Operations","radio opens known reports")
			hub.inventory_ui.abort()
	t.eq(svc.upgrade_check(table,"field_case").get("code"),"no_fit","occupied table cannot be converted")
	var old := svc.st().to_dict()
	old.erase("displays")
	old.erase("catalogued")
	old.version = 1
	var restored := BuildState.new()
	restored.from_dict(old)
	t.check(restored.displays.is_empty() and restored.catalogued.is_empty(),"old save gains no items or knowledge")
	t.eq(restored.children_of(table),svc.st().children_of(table),"existing tabletop preserved")
	hub.queue_free()
	await t.get_tree().process_frame
