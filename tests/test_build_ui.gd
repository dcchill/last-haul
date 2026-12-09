extends RefCounted
## Build mode presentation: shared ghost materials, the grid matching the snap coordinates, catalog
## filters, toast de-duplication, preview cleanup and repeated entry and exit.
var t

func _open() -> Node3D:
	Profile.save_path = "user://test_build_ui_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Profile.loadout.clear()
	Profile.stash.clear()
	var hub = load("res://scripts/world/bunker_hub.gd").new()
	t.add_child(hub)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	var quarters: Marker3D = hub.bunker.get_node("Markers/StartingPlayerRoom")
	hub.player.global_position = quarters.global_position + Vector3(0, 0.05, 0)
	await t.get_tree().physics_frame
	return hub

func _close(hub: Node3D) -> void:
	hub.queue_free()
	await t.get_tree().process_frame

func test_ghost_materials_are_shared() -> void:
	var a := BuildVis.ghost_mats("wooden_table", "worn", "valid")
	var b := BuildVis.ghost_mats("wooden_table", "worn", "valid")
	t.check(a == b, "the same look returns the cached array")
	t.check(a[0] == b[0], "and the same material objects")
	var c := BuildVis.ghost_mats("wooden_table", "worn", "invalid")
	t.check(c[0] != a[0], "validity changes the material, not the model")
	for id in BuildDefs.buildable_ids():
		var def := BuildDefs.buildable(id)
		for vid in BuildDefs.variants(def):
			var mats := BuildVis.ghost_mats(id, vid, "building")
			t.eq(mats.size(), (BuildModels.for_def(def).mesh as ArrayMesh).get_surface_count(), "%s/%s has a ghost material per surface" % [id, vid])

func test_grid_lines_sit_on_snap_positions() -> void:
	var hub = await _open()
	var bm: BuildMode = hub.build_mode
	var d := BuildDefs.buildable("wooden_crate")
	var room := BuildDefs.room("quarters_1")
	bm.enter()
	bm.start_placing("wooden_crate", "pine")
	for _i in 3:
		await t.get_tree().physics_frame
	var cand := bm.aim_candidate(d, room)
	if cand.ok:
		var info := bm._grid_info(d, room, cand, cand.pos)
		var sp: Vector2 = info.spacing
		var origin: Vector2 = info.origin
		var u := (float(info.cursor.x) - origin.x) / sp.x
		t.check(absf(u - roundf(u)) < 0.001 or not bm.surface_snap, "the cursor sits on a grid line along x (%.3f)" % u)
		t.eq(sp.x, bm.grid_spacing(d), "grid spacing is the snap spacing")
	bm.grid_snap = false
	t.eq(bm.snap_step(d), 0.0, "no snapping when it is off, but the grid keeps its spacing")
	t.check(bm.grid_spacing(d) > 0.0, "grid still has a spacing")
	await _close(hub)

func test_spacing_cycle_and_visibility_are_separate_from_snapping() -> void:
	var hub = await _open()
	var bm: BuildMode = hub.build_mode
	var before := bm.grid_snap
	Game.settings["build_grid_visible"] = false
	t.check(not bm.grid_visible(), "grid can be hidden")
	t.eq(bm.grid_snap, before, "hiding the grid leaves snapping alone")
	Game.settings["build_grid_visible"] = true
	bm.spacing_idx = 3
	t.eq(bm.grid_spacing({}), 0.5, "chosen spacing wins")
	await _close(hub)

func test_catalog_filters() -> void:
	var hub = await _open()
	hub.build_service.grant_owned("steel_locker", 1)
	var ui: BuildUI = hub.build_ui
	ui.tab = BuildUI.ALL_TAB
	ui.filter = "all"
	var all := ui.visible_ids()
	t.eq(all.size(), BuildDefs.buildable_ids().size(), "all shows everything")
	for f in ["owned", "ready", "missing", "locked", "trader"]:
		ui.filter = f
		for id in ui.visible_ids():
			var st := String(hub.build_service.catalog_status(id).status)
			match f:
				"owned": t.check(st == "owned" or int(hub.build_service.st().owned.get(id, 0)) > 0, "%s is owned" % id)
				"ready": t.eq(st, "ready", "%s is buildable now" % id)
				"missing": t.eq(st, "missing_materials", "%s is missing materials" % id)
				"locked": t.check(st in ["locked_blueprint", "locked_progress"], "%s is locked" % id)
				"trader": t.eq(String(BuildDefs.buildable(id).method), "purchase_only", "%s is trader-only" % id)
	ui.filter = "all"
	ui.search = "crate"
	t.check(ui.visible_ids().has("wooden_crate") and not ui.visible_ids().has("rug"), "search by name")
	ui.search = ""
	await _close(hub)

func test_toasts_do_not_repeat() -> void:
	var hub = await _open()
	var hud: BuildHud = hub.build_hud
	var n := hud._toasts.get_child_count()
	hud.toast("Same text", "warn")
	hud.toast("Same text", "warn")
	t.eq(hud._toasts.get_child_count(), n + 1, "an identical toast within 1.5 s is shown once")
	for i in 6:
		hud.toast("Other %d" % i)
	t.check(hud._toasts.get_child_count() <= BuildHud.MAX_TOASTS, "toasts are capped")
	await _close(hub)

func test_repeated_entry_leaves_nothing_behind() -> void:
	var hub = await _open()
	var bm: BuildMode = hub.build_mode
	var world: Node = hub.build_world
	bm.enter()
	bm.start_placing("wooden_crate", "pine")
	await t.get_tree().physics_frame
	var baseline := world.get_child_count()
	for i in 4:
		bm.exit()
		bm.enter()
		bm.start_placing("wooden_crate", "pine")
		await t.get_tree().physics_frame
	await t.get_tree().process_frame
	t.eq(world.get_child_count(), baseline, "no nodes accumulate across entries")
	bm.exit()
	t.check(not bm.vis._grid.visible and not bm.vis._foot.visible, "the grid and footprint hide on exit")
	t.eq(bm._nodes.size(), 0, "preview nodes are freed on exit")
	await _close(hub)

func test_catalog_opens_repeatedly_without_growth() -> void:
	var hub = await _open()
	hub.build_mode.enter()
	hub.build_ui.open_catalog()
	await t.get_tree().process_frame
	hub.build_ui.close()
	await t.get_tree().process_frame
	var before := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for i in 5:
		hub.build_ui.open_catalog()
		await t.get_tree().process_frame
		hub.build_ui.close()
		await t.get_tree().process_frame
	await t.get_tree().process_frame
	var after := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	t.check(after <= before + 8.0, "node count is stable across catalog opens (%d -> %d)" % [before, after])
	await _close(hub)

func test_icons_and_thumb_keys() -> void:
	for kind in BuildIcons.ROWS:
		t.check(BuildIcons.tex(kind) != null, "icon %s" % kind)
	t.eq(BuildThumbs.key_for("a", "b"), "f|a|b", "thumbnail key")
	for c in BuildDefs.categories():
		t.check(BuildIcons.ROWS.has(String(c.id)), "category %s has an icon" % c.id)
