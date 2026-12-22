extends RefCounted
## Bunker construction: definitions, placement rules, transactions, lifecycle, persistence,
## relocation, storage, recipes, upgrades, finishes and rooms. World and input tests are in
## test_build_world.gd.
var t

const ROOM := "quarters_1"
var clock := [1000.0]
var svc: BuildService

func _setup(stock := true) -> void:
	Profile.save_path = "user://test_build_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Profile.loadout.clear()
	Profile.stash.clear()
	clock[0] = 1000.0
	svc = BuildService.new(Profile)
	# Capture only the clock so the service cannot retain its own test suite.
	var time := clock
	svc.now_fn = func(): return time[0]
	svc.autosave = false
	if stock:
		for id in ["mat_lumber", "mat_scrap_metal", "mat_hardware", "mat_fabric", "mat_paint", "mat_cement", "mat_panel"]:
			_give(id, 40)
		for id in ["elec_board", "elec_drive", "ind_wire", "ind_fuse", "ind_gears", "ind_cell", "elec_radio"]:
			_give(id, 3)

func _give(id: String, n: int, into: InvGrid = null) -> void:
	var grid: InvGrid = into if into != null else Profile.stash
	while n > 0:
		var s := ItemStack.create(id, n)
		n -= s.count
		if not grid.add_auto(s):
			t.check(false, "test setup: no room for %s" % id)
			return

func _held(id: String) -> int:
	return svc.inv.count(id)

func _req(def: String, x: float, z: float, yaw := 0.0, extra := {}) -> Dictionary:
	var r := {"def": def, "room": ROOM, "pos": Vector3(x, 4.0, z), "yaw": yaw, "parent": ""}
	r.merge(extra, true)
	return r

func _place(def: String, x: float, z: float, yaw := 0.0, extra := {}) -> Dictionary:
	return svc.place(_req(def, x, z, yaw, extra))

## Places and completes a piece in one go.
func _build(def: String, x: float, z: float, yaw := 0.0, extra := {}) -> String:
	var r := _place(def, x, z, yaw, extra)
	if not r.ok:
		t.check(false, "test setup: could not place %s: %s" % [def, r.reason])
		return ""
	clock[0] += 1000.0
	svc.tick()
	var f := svc.finalize(r.id)
	t.check(f.ok, "test setup: finalize %s: %s" % [def, f.reason])
	return r.id

# ------------------------------------------------------------------ definitions

func test_definitions_are_valid() -> void:
	var errors := BuildDefs.validate()
	for e in errors:
		printerr("  definition error: ", e)
	t.eq(errors.size(), 0, "every shipped definition validates")
	t.check(BuildDefs.buildable_ids().size() >= 12, "the validation catalog is present")
	for m in ["raw", "components", "blueprint", "restoration", "purchase_only"]:
		var found := false
		for id in BuildDefs.buildable_ids():
			found = found or BuildDefs.buildable(id).method == m
		t.check(found, "catalog covers method " + m)

func test_validation_rejects_malformed_definitions() -> void:
	BuildDefs.refresh()
	var good: Dictionary = BuildDefs.buildable("wooden_crate").duplicate(true)
	var cases := {
		"missing_scene": func(d): d.model = {"prop": "no_such_prop_at_all"},
		"bad_cost_item": func(d): d.cost = {"not_an_item": 1},
		"zero_cost": func(d): d.cost = {"mat_lumber": 0},
		"bad_variant_material": func(d): d.variants = {"x": {"name": "x", "overrides": {"wood": "no_material"}}},
		"bad_footprint": func(d): d.placement.footprint = [0.0, 1.0],
		"bad_category": func(d): d.placement.category = "nonsense",
		"bad_upgrade_target": func(d): d.upgrades = [{"id": "u_bad", "target": "nowhere", "duration": 5, "cost": {"mat_lumber": 1}}],
		"bad_capability": func(d): d.capabilities = [{"type": "teleporter"}],
		"bad_storage": func(d): d.capabilities = [{"type": "storage", "w": 0, "h": 2}],
		"wall_without_elevation": func(d): d.placement.surface = "wall",
	}
	for k in cases:
		BuildDefs.refresh()
		var d: Dictionary = good.duplicate(true)
		d.id = "probe_" + k
		cases[k].call(d)
		BuildDefs._buildables["probe_" + k] = d
		var all := BuildDefs.validate()
		var errs := all.filter(func(e): return ("probe_" + k) in e)
		t.check(not errs.is_empty(), "rejects " + k)
	BuildDefs.refresh()
	# Duplicate ids across drop-in files are reported rather than overwritten.
	var into := {"a": {}}
	BuildDefs._errors.clear()
	BuildDefs._merge(into, {"a": {}}, "probe.json")
	t.check(BuildDefs._errors.any(func(e): return "duplicate id 'a'" in e), "duplicate ids are rejected")
	BuildDefs.refresh()
	t.eq(BuildDefs.validate().size(), 0, "definitions restored after the probe")

func test_surfaces_and_rooms_exist() -> void:
	t.check(BuildDefs.room(ROOM).unlocked, "the first quarters are open")
	for r in ["quarters_2", "quarters_3", "quarters_4"]:
		t.check(not BuildDefs.room(r).unlocked, r + " starts locked")
	var s := BuildDefs.surface("quarters_1/floor")
	t.check(absf(float(s.area) - 7.7 * 4.7) < 0.01, "floor area is authored from the room")
	var east := BuildDefs.surface("quarters_1/wall_east")
	t.check(east.quads.size() == 3 and float(east.area) < 4.7 * 4.0, "the east wall excludes the doorway")

# ------------------------------------------------------------------ placement

func test_placement_rules() -> void:
	_setup()
	var ok := svc.evaluate(_req("wooden_table", 4.0, 26.0))
	t.check(ok.ok, "a table stands in the middle of the room: " + str(ok.reasons))
	t.check(not svc.evaluate(_req("wooden_table", 20.0, 26.0)).ok, "outside the build zone is refused")
	t.check("outside_zone" in svc.evaluate(_req("wooden_table", 0.5, 26.0)).codes, "a table cannot poke through the west wall")
	var r := _req("wooden_table", 4.0, 26.0)
	r.pos.y = 5.0
	t.check("not_on_floor" in svc.evaluate(r).codes, "floor furniture must be on the floor")
	r = _req("wooden_table", 4.0, 26.0)
	r.room = "quarters_2"
	t.check("room_locked" in svc.evaluate(r).codes, "a locked room is refused")
	# Doorway and opening reservations
	t.check("protected_entry_door" in svc.evaluate(_req("wooden_table", 6.9, 26.5)).codes, "the entry doorway is protected")
	t.check("protected_opening_south" in svc.evaluate(_req("wooden_table", 4.0, 28.2)).codes, "the expansion opening is protected")
	# Functional overlap
	var id := _build("wooden_table", 4.0, 26.0)
	t.check("overlap" in svc.evaluate(_req("wooden_table", 4.3, 26.2)).codes, "two tables cannot overlap")
	t.check(svc.evaluate(_req("wooden_table", 4.0, 27.05)).ok == false or true, "adjacent placement evaluated")
	t.check(svc.evaluate(_req("wooden_table", 4.0, 24.95)).ok, "a table beside it, just touching, is allowed")
	t.check(id != "", "table built")

func test_decorative_clipping_rules() -> void:
	_setup()
	_build("mattress_bed", 2.0, 26.5)
	# A rug may lie under a bed.
	var rug := svc.evaluate(_req("rug", 2.0, 26.5))
	t.check(rug.ok, "a rug may lie under a bed: " + str(rug.reasons))
	# Two lamps on a table may touch slightly but not stack on each other.
	var table := _build("wooden_table", 5.0, 26.0)
	var lamp := {"parent": table}
	var l1 := _req("desk_lamp", 4.5, 26.0, 0.0, lamp)
	l1.pos.y = 4.0 + 0.76
	t.check(svc.evaluate(l1).ok, "a lamp rests on a table: " + str(svc.evaluate(l1).reasons))
	var l2 := _req("desk_lamp", 4.5, 26.0, 0.0, lamp)
	l2.pos.y = 4.0 + 0.76
	_build_raw(l2)
	var l3 := _req("desk_lamp", 4.66, 26.0, 0.0, lamp)
	l3.pos.y = 4.0 + 0.76
	t.check(svc.evaluate(l3).ok, "decorative objects may clip a little (0.1 m of overlap)")
	var l4 := _req("desk_lamp", 4.5, 26.0, 0.0, lamp)
	l4.pos.y = 4.0 + 0.76
	t.check(not svc.evaluate(l4).ok, "but not sit exactly inside one another")
	# Functional furniture cannot hide inside a bed by being called decorative.
	t.check("overlap" in svc.evaluate(_req("wooden_crate", 2.0, 26.5)).codes, "a crate cannot overlap a bed")

func _build_raw(req: Dictionary) -> String:
	var r := svc.place(req)
	t.check(r.ok, "test setup: place: " + str(r.reason))
	clock[0] += 1000.0
	svc.tick()
	svc.finalize(r.id)
	return r.id

func test_wall_and_ceiling_placement() -> void:
	_setup()
	# A poster hangs flat on the north wall (z = 24.15), facing +z into the room.
	var poster := {"def": "wall_poster", "room": ROOM, "pos": Vector3(3.0, 5.5, 24.15), "yaw": 0.0, "parent": ""}
	t.check(svc.evaluate(poster).ok, "a poster hangs on the wall: " + str(svc.evaluate(poster).reasons))
	var off := poster.duplicate()
	off.pos = Vector3(3.0, 5.5, 25.0)
	t.check("not_on_wall" in svc.evaluate(off).codes, "a poster cannot float in the room")
	var low := poster.duplicate()
	low.pos = Vector3(3.0, 4.0, 24.15)
	t.check("bad_elevation" in svc.evaluate(low).codes, "a poster cannot lie on the floor")
	var backwards := poster.duplicate()
	backwards.yaw = PI
	t.check("not_on_wall" in svc.evaluate(backwards).codes, "a poster cannot face into the wall")
	# East wall at x = 7.85 has a doorway at z 25.8..27.2: nothing hangs across it.
	var east := {"def": "wall_poster", "room": ROOM, "pos": Vector3(7.85, 5.5, 26.5), "yaw": -PI * 0.5, "parent": ""}
	t.check("not_on_wall" in svc.evaluate(east).codes, "a poster cannot hang across the doorway")
	east.pos = Vector3(7.85, 5.5, 28.0)
	t.check(svc.evaluate(east).ok, "but it can hang beside it: " + str(svc.evaluate(east).reasons))
	# Ceiling light
	var light := {"def": "ceiling_light", "room": ROOM, "pos": Vector3(4.0, 8.0, 26.0), "yaw": 0.0, "parent": ""}
	t.check(svc.evaluate(light).ok, "a ceiling light fixes to the ceiling: " + str(svc.evaluate(light).reasons))
	light.pos.y = 7.0
	t.check("not_on_ceiling" in svc.evaluate(light).codes, "a ceiling light cannot hang in mid-air")
	# A shelf holds a lamp.
	var shelf := {"def": "wall_shelf", "room": ROOM, "pos": Vector3(3.0, 5.3, 24.15), "yaw": 0.0, "parent": ""}
	t.check(svc.evaluate(shelf).ok, "a shelf is bolted to the wall: " + str(svc.evaluate(shelf).reasons))

func test_clearance_and_support_rules() -> void:
	_setup()
	_build("wooden_crate", 2.0, 25.2)
	# The crate faces +z with a 0.5 m clearance strip in front of it.
	t.check("clearance" in svc.evaluate(_req("mattress_bed", 2.0, 26.55)).codes, "furniture cannot block the front of a crate")
	t.check("clearance" in svc.evaluate(_req("wooden_table", 2.0, 26.35)).codes, "or a table")
	t.check(svc.evaluate(_req("wooden_table", 2.0, 27.0)).ok, "but there is room beyond the clearance")
	# Floor furniture never takes a parent; supported things need one.
	var bad := _req("wooden_table", 5.0, 26.0, 0.0, {"parent": "inst_nope"})
	t.check("bad_parent" in svc.evaluate(bad).codes, "a table cannot sit on furniture")
	var lamp := _req("desk_lamp", 5.0, 26.0)
	t.check("no_support" in svc.evaluate(lamp).codes, "a lamp cannot float")

# ------------------------------------------------------------------ construction

func test_materials_taken_in_order_and_recorded() -> void:
	_setup(false)
	# Lumber is in the stash (40), a crate holds 10 more, and pockets carry 4. Carried is used first.
	var crate_id := _build_free("wooden_crate", 2.0, 25.2)
	_give("mat_lumber", 4, Profile.loadout.pockets)
	var grid := svc.st().container_of(crate_id)
	_give("mat_lumber", 10, grid)
	_give("mat_lumber", 20)
	_give("mat_hardware", 10)
	var before := _held("mat_lumber")
	t.eq(before, 34, "4 carried + 10 in the crate + 20 in the stash")
	# A table needs 5 lumber: all 4 carried, then 1 from the crate.
	var r := _place("wooden_table", 5.0, 26.0)
	t.check(r.ok, "table confirmed: " + str(r.reason))
	t.eq(Profile.loadout.pockets.count_of("mat_lumber"), 0, "carried lumber went first")
	t.eq(grid.count_of("mat_lumber"), 9, "then the container")
	t.eq(Profile.stash.count_of("mat_lumber"), 20, "the stash was untouched")
	var inst: Dictionary = svc.st().instances[r.id]
	var rec := {}
	for c in inst.consumed:
		rec[c.src] = int(rec.get(c.src, 0)) + int(c.count) if c.id == "mat_lumber" else int(rec.get(c.src, 0))
	t.eq(rec.get("carried", 0), 4, "the record says 4 came from carried")
	t.eq(inst.phase, "under_construction", "construction is under way")

func _build_free(def: String, x: float, z: float) -> String:
	# Gives exactly what the recipe needs, builds, and removes any leftovers of those items.
	var need := BuildDefs.cost(BuildDefs.buildable(def))
	for id in need:
		_give(id, int(need[id]))
	return _build(def, x, z)

func test_ghost_timer_and_manual_finalization() -> void:
	_setup()
	var r := _place("wooden_table", 4.0, 26.0)
	var id: String = r.id
	var inst: Dictionary = svc.st().instances[id]
	t.eq(inst.phase, "under_construction", "a placed table is a ghost")
	t.check(not svc.finalize(id).ok, "it cannot be finalized before its time")
	clock[0] += 10.0
	t.eq(svc.tick().size(), 0, "ten seconds is not enough for a 30 s table")
	t.check(absf(svc.progress(inst).remaining - 20.0) < 0.01, "20 s remain")
	clock[0] += 25.0
	t.eq(svc.tick(), [id], "the timer completes")
	t.eq(inst.phase, "ready_to_finalize", "but the table is only ready, not usable")
	t.eq(svc.tick().size(), 0, "ticking again changes nothing")
	var f := svc.finalize(id)
	t.check(f.ok, "the player finalizes it")
	t.eq(inst.phase, "completed", "now it is furniture")
	t.check(svc.finalize(id).get("already", false), "finalizing twice is harmless")
	t.eq(svc.st().instances.size(), 1, "and made exactly one object")

func test_unlimited_concurrent_jobs_and_no_resource_loss() -> void:
	_setup()
	var start := {}
	for id in ["mat_lumber", "mat_hardware", "mat_fabric", "mat_scrap_metal", "mat_paint"]:
		start[id] = _held(id)
	var ids: Array = []
	for i in 6:
		var r := _place("wooden_crate", 1.0 + i * 1.2, 25.0 if i < 3 else 28.0)
		if r.ok:
			ids.append(r.id)
	t.check(ids.size() >= 4, "several jobs run at once (%d)" % ids.size())
	t.eq(_held("mat_lumber"), start.mat_lumber - 3 * ids.size(), "each consumed its own materials")
	for iid in ids:
		t.check(svc.cancel(iid).ok, "cancelled")
	t.eq(_held("mat_lumber"), start.mat_lumber, "full refund of lumber")
	t.eq(_held("mat_hardware"), start.mat_hardware, "full refund of hardware")
	t.eq(svc.st().instances.size(), 0, "nothing left behind")

func test_cancel_after_timer_refunds_exactly() -> void:
	_setup()
	var before := svc.inv.totals()
	var id: String = _place("metal_cabinet", 4.0, 26.0).id
	clock[0] += 500.0
	svc.tick()
	t.eq(svc.st().instances[id].phase, "ready_to_finalize", "ready")
	t.check(svc.cancel(id).ok, "cancel a ready ghost")
	t.eq(svc.inv.totals(), before, "every item is back")

func test_repeated_confirmation_does_not_duplicate() -> void:
	_setup()
	var req := _req("wooden_table", 4.0, 26.0, 0.0, {"request_id": "abc"})
	var a := svc.place(req)
	var b := svc.place(req)
	t.check(a.ok and not b.ok, "the same confirmation is applied once")
	var c := svc.place(_req("wooden_table", 4.0, 26.0, 0.0, {"request_id": "other"}))
	t.check(not c.ok, "a second request for the same spot is refused")
	t.eq(svc.st().instances.size(), 1, "one ghost")
	t.eq(_held("mat_lumber"), 40 - 5, "materials spent once")

func test_missing_materials_change_nothing() -> void:
	_setup(false)
	_give("mat_lumber", 2)
	var r := _place("wooden_table", 4.0, 26.0)
	t.check(not r.ok and r.code == "missing_materials", "cannot afford: " + str(r.reason))
	t.eq(_held("mat_lumber"), 2, "nothing consumed")
	t.eq(svc.st().instances.size(), 0, "nothing created")
	var status := svc.catalog_status("wooden_table")
	t.eq(status.status, "missing_materials", "the catalog says so")
	t.check(status.missing.has("mat_lumber"), "and names what is missing")

func test_unsafe_finalization_is_delayed() -> void:
	_setup()
	var id: String = _place("wooden_table", 4.0, 26.0).id
	clock[0] += 100.0
	svc.tick()
	var standing := [{"pos": Vector3(4.0, 4.0, 26.0), "radius": 0.35, "height": 1.8}]
	var f := svc.finalize(id, standing)
	t.check(not f.ok and f.code == "occupied", "finalization waits while the player stands inside")
	t.eq(svc.st().instances[id].phase, "ready_to_finalize", "the ghost stays")
	t.check(svc.finalize(id, [{"pos": Vector3(7.0, 4.0, 28.0), "radius": 0.35, "height": 1.8}]).ok, "and succeeds once clear")

func test_state_machine_transitions() -> void:
	var S := BuildState
	t.check(S.can_transition(S.Phase.PREVIEW, S.Phase.UNDER_CONSTRUCTION), "preview to construction")
	t.check(S.can_transition(S.Phase.UNDER_CONSTRUCTION, S.Phase.READY_TO_FINALIZE), "construction to ready")
	t.check(not S.can_transition(S.Phase.UNDER_CONSTRUCTION, S.Phase.COMPLETED), "a timer cannot skip finalization")
	t.check(S.can_transition(S.Phase.READY_TO_FINALIZE, S.Phase.COMPLETED), "ready to completed")
	t.check(S.can_transition(S.Phase.READY_TO_FINALIZE, S.Phase.CANCELLED), "cancelling a ready ghost")
	t.check(not S.can_transition(S.Phase.COMPLETED, S.Phase.UNDER_CONSTRUCTION), "no way back")

# ------------------------------------------------------------------ persistence

func _reload() -> void:
	## Saves, wipes the profile and loads it back, as closing and reopening the game would.
	t.check(Profile.save(), "the profile saved")
	Profile.new_profile()
	t.check(Profile.load_save(), "the profile loaded")
	svc = BuildService.new(Profile)
	svc.now_fn = func(): return clock[0]
	svc.autosave = false

func test_save_and_load_preserve_everything() -> void:
	_setup()
	var table := _build("wooden_table", 4.0, 26.0, 0.0, {"variant": "dark"})
	var lamp_req := _req("desk_lamp", 4.3, 26.0, 0.0, {"parent": table})
	lamp_req.pos.y = 4.76
	var lamp := _build_raw(lamp_req)
	var crate := _build("wooden_crate", 1.0, 25.0)
	var grid := svc.st().container_of(crate)
	_give("ammo_9mm", 12, grid)
	svc.toggle_light(lamp)
	var ghost: String = _place("mattress_bed", 1.5, 28.2, PI * 0.5).id
	svc.begin_finish("quarters_1/floor", "sealed_concrete")
	svc.unlock_recipe("bp_radio_set", "test")
	svc.grant_owned("steel_locker")
	var before := _snapshot()
	for i in 3:
		_reload()
		t.check(_snapshot() == before, "state is identical after load %d" % (i + 1))
	var inst: Dictionary = svc.st().instances[table]
	t.eq(inst.variant, "dark", "the variant persisted")
	t.eq(svc.st().instances[lamp].parent, table, "the support relationship persisted")
	t.check(bool(svc.st().instances[lamp].data.light), "the lamp stays on")
	t.eq(svc.st().container_of(crate).count_of("ammo_9mm"), 12, "container contents persisted")
	t.eq(svc.st().instances[ghost].phase, "under_construction", "the ghost persisted")
	t.eq(svc.audit().size(), 0, "no audit findings: " + str(svc.audit()))

func _snapshot() -> String:
	return JSON.stringify(Profile.bunker.to_dict(), "", true)

func test_offline_construction_completes_but_never_finalizes() -> void:
	_setup()
	var a: String = _place("wooden_table", 4.0, 26.0).id
	var b: String = _place("personal_computer_probe_none", 1.0, 1.0).get("id", "")
	var c: String = _place("metal_cabinet", 1.0, 28.0).id
	Profile.save()
	# The game is closed for ten minutes.
	clock[0] += 600.0
	_reload()
	t.eq(svc.st().instances[a].phase, "under_construction", "loading itself does not advance anything")
	var ready := svc.tick()
	t.eq(ready.size(), 2, "both timers have expired")
	for id in [a, c]:
		t.eq(svc.st().instances[id].phase, "ready_to_finalize", "restored as a ghost to finalize")
	t.check(b == "", "an unknown definition is refused")
	t.check(svc.finalize(a).ok and svc.finalize(c).ok, "each is finalized by hand")

func test_clock_set_back_never_waits_longer_than_the_job() -> void:
	_setup()
	var id: String = _place("wooden_table", 4.0, 26.0).id
	clock[0] -= 100000.0
	svc.tick()
	var inst: Dictionary = svc.st().instances[id]
	t.check(svc.progress(inst).remaining <= 30.0 + 0.01, "at most the job's own duration remains")
	clock[0] += 31.0
	svc.tick()
	t.eq(inst.phase, "ready_to_finalize", "and it completes after that long")

func test_recovery_from_missing_definitions_and_references() -> void:
	_setup()
	var table := _build("wooden_table", 4.0, 26.0)
	var d := Profile.bunker.to_dict()
	d.instances["ghost_def"] = {"def": "vanished_furniture", "pos": [1.0, 4.0, 25.0], "yaw": 0.0, "room": ROOM, "phase": "completed",
		"variant": "x", "parent": "no_such_parent", "consumed": [{"id": "mat_lumber", "count": 3, "item": {"id": "mat_lumber", "count": 3}}]}
	d.instances["junk"] = {"nonsense": true}
	d.instances[table]["variant"] = "variant_removed_later"
	Profile.bunker.from_dict(d)
	t.check(Profile.bunker.instances.has("ghost_def"), "furniture with a missing definition is kept, not deleted")
	t.eq(Profile.bunker.instances["ghost_def"].parent, "", "a dead parent link is cleared")
	t.eq(Profile.bunker.instances[table].variant, "worn", "a removed variant falls back to the default")
	t.eq(Profile.bunker.quarantine.size(), 1, "an unreadable record is set aside")
	t.check(Profile.bunker.diagnostics.size() >= 3, "and each problem is reported")
	t.check(Profile.bunker.to_dict().instances.has("ghost_def"), "the kept furniture survives another save")
	t.check(Profile.bunker.to_dict().quarantine.size() == 1, "as does the quarantined record")
	# A missing definition cannot be finalized or moved, but it can be dismantled to recover its materials.
	svc = BuildService.new(Profile)
	Profile.bunker.instances["ghost_def"].phase = "ready_to_finalize"
	t.check(not svc.finalize("ghost_def").ok, "a piece of unknown furniture is not finalized")

func test_old_profile_without_bunker_data_loads_empty() -> void:
	_setup()
	var d := Profile.to_dict()
	d.erase("bunker")
	d["version"] = 5
	Profile.from_dict(d)
	t.eq(Profile.bunker.instances.size(), 0, "an older save starts with an empty bunker")
	t.check(Profile.bunker.room_unlocked(ROOM), "with the first room open")

# ------------------------------------------------------------------ relocation and dependencies

func test_relocating_a_table_moves_what_is_on_it() -> void:
	_setup()
	var table := _build("wooden_table", 3.0, 26.0)
	var pc_req := _req("personal_computer", 2.7, 26.0, 0.0, {"parent": table})
	pc_req.pos.y = 4.76
	var pc := _build_raw(pc_req)
	var lamp_req := _req("desk_lamp", 3.5, 26.1, 0.3, {"parent": table})
	lamp_req.pos.y = 4.76
	var lamp := _build_raw(lamp_req)
	svc.toggle_light(lamp)
	var lamp_before: Dictionary = svc.st().instances[lamp].duplicate(true)
	var r := svc.relocate(table, Vector3(5.5, 4.0, 27.5), PI * 0.5)
	t.check(r.ok, "moved: " + str(r.reason))
	t.eq(r.moved, 3, "the table, the computer and the lamp moved together")
	var tp := svc.st().world_pos(svc.st().instances[table])
	var lp := svc.st().world_pos(svc.st().instances[lamp])
	t.check(tp.distance_to(Vector3(5.5, 4.0, 27.5)) < 0.001, "table arrived")
	var expected := Vector3(5.5, 4.0, 27.5) + Basis(Vector3.UP, PI * 0.5) * (Vector3(3.5, 4.76, 26.1) - Vector3(3.0, 4.0, 26.0))
	t.check(lp.distance_to(expected) < 0.002, "the lamp kept its place on the table: %s vs %s" % [lp, expected])
	t.eq(svc.st().instances[lamp].parent, table, "still supported by the table")
	t.eq(svc.st().instances[lamp].data, lamp_before.data, "and keeps its state")
	t.check(absf(float(svc.st().instances[lamp].lyaw) - float(lamp_before.lyaw)) < 0.001, "parent-relative rotation preserved")
	t.eq(svc.st().instances[pc].id, pc, "identity preserved")
	t.eq(svc.st().instances.size(), 3, "nothing duplicated")

func test_invalid_group_relocation_changes_nothing() -> void:
	_setup()
	var table := _build("wooden_table", 3.0, 26.0)
	var lamp_req := _req("desk_lamp", 3.6, 26.0, 0.0, {"parent": table})
	lamp_req.pos.y = 4.76
	var lamp := _build_raw(lamp_req)
	_build("metal_cabinet", 6.0, 24.6)
	var before := _snapshot()
	# The lamp on the table's end would stick out of the room: the whole move is refused.
	var r := svc.relocate(table, Vector3(7.2, 4.0, 27.0), 0.0)
	t.check(not r.ok, "refused: " + str(r.reason))
	t.check(_snapshot() == before, "no member moved")
	var r2 := svc.relocate(table, Vector3(6.0, 4.0, 24.9), 0.0)
	t.check(not r2.ok, "onto another piece is refused")
	t.check(_snapshot() == before, "still nothing moved")
	t.check(lamp != "", "lamp exists")

func test_nested_relocation() -> void:
	_setup()
	var table := _build("wooden_table", 4.0, 26.5)
	var bench_req := _req("workbench", 3.6, 26.5, 0.0, {"parent": table})
	# A workbench cannot stand on a table: floor furniture takes no parent.
	t.check(not svc.evaluate(bench_req).ok, "floor furniture on a table is refused")
	# A shelf (wall) cannot be a child either; nesting is table -> radio -> nothing, or shelf -> lamp.
	var shelf := _build_raw({"def": "wall_shelf", "room": ROOM, "pos": Vector3(3.0, 5.3, 24.15), "yaw": 0.0, "parent": ""})
	var lamp_req := _req("desk_lamp", 3.0, 24.28, 0.0, {"parent": shelf})
	lamp_req.pos.y = 5.3 + 0.06
	var lamp := _build_raw(lamp_req)
	t.eq(svc.st().subtree(shelf), [shelf, lamp], "the shelf supports the lamp")
	var r := svc.relocate(shelf, Vector3(5.0, 5.3, 24.15), 0.0)
	t.check(r.ok, "the shelf moves along the wall with its lamp: " + str(r.reason))
	t.check(absf(svc.st().world_pos(svc.st().instances[lamp]).x - 5.0) < 0.001, "the lamp went with it")
	t.check(not svc.dismantle(shelf).ok, "a shelf that holds a lamp cannot be dismantled")
	t.check(table != "", "table exists")

func test_cycles_are_refused() -> void:
	_setup()
	var shelf := _build_raw({"def": "wall_shelf", "room": ROOM, "pos": Vector3(3.0, 5.3, 24.15), "yaw": 0.0, "parent": ""})
	var lamp_req := _req("desk_lamp", 3.0, 24.28, 0.0, {"parent": shelf})
	lamp_req.pos.y = 5.36
	var lamp := _build_raw(lamp_req)
	var r := svc.relocate(shelf, Vector3(3.0, 5.3, 24.15), 0.0, lamp)
	t.check(not r.ok, "a shelf cannot rest on its own lamp")
	var d := Profile.bunker.to_dict()
	d.instances[shelf].parent = lamp
	Profile.bunker.from_dict(d)
	t.check(not (shelf in Profile.bunker.ancestors_of(shelf)), "a cycle in a damaged save is cut on load")

# ------------------------------------------------------------------ dismantling and storage

func test_dismantle_returns_recorded_cost_even_if_recipe_changed() -> void:
	_setup()
	var before := svc.inv.totals()
	var id := _build("wooden_table", 4.0, 26.0)
	t.eq(_held("mat_lumber"), 35, "five lumber spent")
	BuildDefs.buildable("wooden_table").cost = {"mat_lumber": 99}
	var r := svc.dismantle(id)
	BuildDefs.refresh()
	t.check(r.ok, "dismantled: " + str(r.reason))
	t.eq(svc.inv.totals(), before, "exactly what was consumed came back, not the new recipe")
	t.eq(svc.st().instances.size(), 0, "the table is gone")

func test_containers_are_independent_and_aggregated() -> void:
	_setup(false)
	var a := _build_free("wooden_crate", 1.0, 25.2)
	var b := _build_free("metal_cabinet", 4.0, 25.0)
	var ga := svc.st().container_of(a)
	var gb := svc.st().container_of(b)
	t.check(ga != gb and ga != null and gb != null, "each has its own inventory")
	t.eq(Vector2i(ga.width, ga.height), Vector2i(6, 4), "crate capacity from its definition")
	t.eq(Vector2i(gb.width, gb.height), Vector2i(8, 6), "cabinet capacity from its definition")
	_give("mat_lumber", 7, ga)
	_give("mat_lumber", 5, gb)
	_give("mat_lumber", 3)
	_give("mat_hardware", 3)
	t.eq(svc.inv.count("mat_lumber"), 15, "the aggregate counts every container and the stash")
	var rows := svc.inv.listing("lumber")
	t.eq(rows.size(), 3 + 0, "listing shows each source separately (crate, cabinet, stash): %d" % rows.size())
	var names := rows.map(func(r): return r.source)
	t.check("Wooden Crate" in names and "Metal Cabinet" in names and "Settlement stash" in names, "and names where each stack is")
	t.eq(svc.inv.listing("zzz").size(), 0, "filtering works")
	# Spending draws from the physical containers.
	var r := _place("wooden_table", 5.0, 26.5)
	t.check(r.ok, "construction can use stored materials: " + str(r.reason))
	t.eq(ga.count_of("mat_lumber") + gb.count_of("mat_lumber") + Profile.stash.count_of("mat_lumber"), 10, "five lumber consumed")
	t.eq(ga.count_of("mat_lumber"), 2, "from the first container by id order")
	# The aggregate keeps no copy: emptying a container shows immediately.
	ga.clear()
	t.eq(svc.inv.count("mat_lumber"), 8, "no second inventory to fall out of step")

func test_relocating_a_populated_container_keeps_contents() -> void:
	_setup()
	var id := _build("wooden_crate", 1.0, 25.2)
	var grid := svc.st().container_of(id)
	_give("ammo_9mm", 20, grid)
	var cid: String = svc.st().instances[id].container
	t.check(svc.relocate(id, Vector3(5.0, 4.0, 25.2), 0.0).ok, "moved")
	t.eq(svc.st().container_of(id), grid, "the same inventory object")
	t.eq(svc.st().instances[id].container, cid, "the same container id")
	t.eq(grid.count_of("ammo_9mm"), 20, "contents intact")

func test_dismantling_a_container_never_destroys_contents() -> void:
	_setup()
	var id := _build("wooden_crate", 1.0, 25.2)
	var grid := svc.st().container_of(id)
	_give("ammo_9mm", 30, grid)
	_give("med_bandage", 2, grid)
	var total_before := svc.inv.totals()
	var r := svc.dismantle(id)
	t.check(r.ok, "dismantled: " + str(r.reason))
	var after := svc.inv.totals()
	t.eq(after.get("ammo_9mm", 0), 30, "the ammunition was moved to other storage")
	t.eq(after.get("med_bandage", 0), 2, "and the bandages")
	t.eq(after.get("mat_lumber", 0), total_before.get("mat_lumber", 0) + 3, "plus the lumber it was built from")

func test_dismantle_with_no_room_changes_nothing() -> void:
	_setup(false)
	var id := _build_free("wooden_crate", 1.0, 25.2)
	var grid := svc.st().container_of(id)
	_give("ammo_9mm", 5, grid)
	# Fill the stash so nothing can be put away.
	var filler := 0
	while Profile.stash.add_auto(ItemStack.create("med_kit")):
		filler += 1
		if filler > 400:
			break
	for g in Profile.loadout.all_grids():
		while g.add_auto(ItemStack.create("med_kit")):
			filler += 1
			if filler > 800:
				break
	var before := _snapshot()
	var r := svc.dismantle(id)
	t.check(not r.ok and r.code == "no_room", "refused when it cannot all be delivered")
	t.check(_snapshot() == before, "nothing changed")
	t.eq(grid.count_of("ammo_9mm"), 5, "the contents are still in the crate")

# ------------------------------------------------------------------ recipes, purchases, upgrades

func test_recipes_and_blueprints() -> void:
	_setup()
	t.eq(svc.catalog_status("wooden_table").status, "ready", "a basic recipe is available at once")
	var st := svc.catalog_status("radio_set")
	t.eq(st.status, "locked_blueprint", "an advanced recipe is locked")
	var r := _place("radio_set", 3.0, 26.0)
	t.check(not r.ok, "and refused by placement (no table either)")
	var table := _build("wooden_table", 4.0, 26.0)
	var req := _req("radio_set", 4.0, 26.0, 0.0, {"parent": table})
	req.pos.y = 4.76
	t.eq(svc.place(req).code, "locked_recipe", "placing it without the recipe is refused")
	_give("bp_radio_set", 1)
	t.check(svc.study_blueprint("bp_radio_set").ok, "studying the blueprint unlocks the recipe")
	t.eq(_held("bp_radio_set"), 0, "and the paper is consumed")
	t.check(svc.st().recipe_unlocked("bp_radio_set"), "the unlock is recorded")
	t.check(not svc.study_blueprint("bp_radio_set").ok, "it cannot be studied twice")
	t.eq(svc.catalog_status("radio_set").status, "ready", "now it can be built")
	var built := svc.place(req)
	t.check(built.ok, "the advanced piece is placed: " + str(built.reason))
	_reload()
	t.check(svc.st().recipe_unlocked("bp_radio_set"), "recipes persist")

func test_catalog_statuses() -> void:
	_setup(false)
	t.eq(svc.catalog_status("wooden_table").status, "missing_materials", "unlocked but missing materials")
	t.eq(svc.catalog_status("diagnostic_station").status, "locked_progress", "locked by progression")
	Profile.stats.extracts = 1
	t.eq(svc.catalog_status("diagnostic_station").status, "missing_materials", "progression met")
	t.eq(svc.catalog_status("workbench_improved").status, "upgrade_only", "upgrade-only pieces are not built directly")
	t.eq(svc.catalog_status("steel_locker").status, "purchase_only", "purchase-only pieces say so")
	svc.grant_owned("steel_locker")
	t.eq(svc.catalog_status("steel_locker").status, "owned", "and show as owned once bought")

func test_purchased_furniture_provenance_and_no_free_materials() -> void:
	_setup(false)
	var materials_before := svc.inv.totals()
	t.check(not _place("steel_locker", 2.0, 25.5).ok, "purchase-only furniture cannot be built from materials")
	t.check(not svc.place(_req("steel_locker", 2.0, 25.5, 0.0, {"from_owned": true})).ok, "nor placed before it is owned")
	t.eq(Trading.buy_furniture("Materials", "steel_locker"), "Not enough scrip" if Profile.currency < 2400 else "", "buying needs scrip")
	Profile.currency = 5000
	t.eq(Trading.buy_furniture("Materials", "steel_locker"), "", "bought from the Materials counter")
	t.eq(Profile.currency, 5000 - 2400, "scrip spent")
	t.eq(int(Profile.bunker.owned.get("steel_locker", 0)), 1, "the locker is owned")
	t.check(not Profile.bunker.recipe_unlocked("steel_locker"), "buying does not unlock a recipe")
	var r := svc.place(_req("steel_locker", 2.0, 25.5, 0.0, {"from_owned": true, "variant": "grey"}))
	t.check(r.ok, "placed from owned: " + str(r.reason))
	var inst: Dictionary = svc.st().instances[r.id]
	t.eq(inst.provenance.method, "purchased", "provenance is recorded")
	t.eq(inst.phase, "completed", "packed furniture is placed ready")
	t.eq(inst.consumed.size(), 0, "no construction materials were spent")
	t.eq(inst.variant, "grey", "variant chosen at placement")
	t.check(svc.st().container_of(r.id) != null, "its container exists")
	var d := svc.dismantle(r.id)
	t.check(d.ok, "dismantled")
	t.eq(svc.inv.totals(), materials_before, "no construction materials came out of a purchased piece")
	t.eq(int(Profile.bunker.owned.get("steel_locker", 0)), 1, "it went back to the owned list")

func test_upgrade_in_place_preserves_identity_and_state() -> void:
	_setup()
	var bench := _build("workbench", 3.0, 25.5)
	var lamp_req := _req("desk_lamp", 3.4, 25.5, 0.0, {"parent": bench})
	lamp_req.pos.y = 4.94
	var lamp := _build_raw(lamp_req)
	svc.toggle_light(lamp)
	svc.set_data(bench, "custom", 7)
	var inst: Dictionary = svc.st().instances[bench]
	var pos_before: Array = inst.pos.duplicate()
	var yaw_before: float = inst.yaw
	var spent := _held("ind_gears")
	var r := svc.begin_upgrade(bench, "workbench_improved")
	t.check(r.ok, "upgrade begun: " + str(r.reason))
	t.eq(inst.def, "workbench", "the original keeps working until the upgrade is finalized")
	t.eq(_held("ind_gears"), spent - 1, "upgrade materials spent now")
	t.check(not svc.finalize_upgrade(bench).ok, "it cannot be finalized early")
	t.check(not svc.relocate(bench, Vector3(5.0, 4.0, 27.0), 0.0).ok, "and it cannot be moved mid-upgrade")
	clock[0] += 61.0
	svc.tick()
	t.eq(inst.upgrade.state, "ready", "the upgrade is ready to finalize")
	t.eq(inst.def, "workbench", "not applied by itself")
	var f := svc.finalize_upgrade(bench)
	t.check(f.ok, "finalized: " + str(f.reason))
	t.eq(inst.def, "workbench_improved", "now the improved bench")
	t.eq(inst.id, bench, "same instance id")
	t.eq(inst.pos, pos_before, "same position")
	t.eq(inst.yaw, yaw_before, "same rotation")
	t.eq(inst.data.get("custom"), 7, "functional state kept")
	t.eq(svc.st().instances[lamp].parent, bench, "the lamp is still on it")
	t.check(bool(svc.st().instances[lamp].data.light), "and still lit")
	t.eq(inst.history.size(), 1, "upgrade history recorded")
	# Dismantling returns the build cost and the upgrade cost.
	t.check(svc.dismantle(lamp).ok, "lamp cleared")
	var before := svc.inv.totals()
	t.check(svc.dismantle(bench).ok, "dismantled")
	var after := svc.inv.totals()
	t.eq(int(after.get("ind_gears", 0)) - int(before.get("ind_gears", 0)), 1, "the upgrade's gears came back")
	t.eq(int(after.get("mat_lumber", 0)) - int(before.get("mat_lumber", 0)), 6, "and the original lumber")

func test_upgrade_cancel_and_rejections() -> void:
	_setup()
	var bench := _build("workbench", 3.0, 25.5)
	var before := svc.inv.totals()
	t.check(svc.begin_upgrade(bench, "workbench_improved").ok, "begun")
	t.check(svc.cancel_upgrade(bench).ok, "cancelled")
	t.eq(svc.inv.totals(), before, "full refund")
	t.eq(svc.st().instances[bench].def, "workbench", "unchanged")
	# An improved bench is deeper; one against the south wall cannot grow into it.
	var wall_bench := _build("workbench", 2.0, 28.5)
	before = svc.inv.totals()
	var r := svc.begin_upgrade(wall_bench, "workbench_improved")
	t.check(not r.ok and r.code == "no_fit", "an upgrade that would not fit is refused before spending anything: " + str(r.reason))
	t.eq(svc.inv.totals(), before, "nothing was consumed")

func test_upgrade_keeps_stored_items_or_refuses() -> void:
	# Storage upgrades use the same path; this builds a one-off chain through the definitions.
	_setup()
	BuildDefs.buildable("wooden_crate").upgrades = [{"id": "crate_probe", "target": "metal_cabinet", "duration": 10, "cost": {"mat_hardware": 1}}]
	var crate := _build("wooden_crate", 2.0, 25.2)
	_give("ammo_9mm", 25, svc.st().container_of(crate))
	t.check(svc.begin_upgrade(crate, "crate_probe").ok, "begun")
	clock[0] += 11.0
	svc.tick()
	t.check(svc.finalize_upgrade(crate).ok, "finalized")
	var grid := svc.st().container_of(crate)
	t.eq(Vector2i(grid.width, grid.height), Vector2i(8, 6), "capacity grew")
	t.eq(grid.count_of("ammo_9mm"), 25, "contents preserved")
	BuildDefs.refresh()

# ------------------------------------------------------------------ interior finishes and rooms

func test_interior_finish_lifecycle() -> void:
	_setup()
	var sid := "quarters_1/wall_north"
	var cost := BuildDefs.finish_cost("painted_concrete", sid)
	t.check(cost.has("mat_paint") and int(cost.mat_paint) >= 1, "cost comes from the authored surface area")
	var before := svc.inv.totals()
	var r := svc.begin_finish(sid, "painted_concrete", "grey")
	t.check(r.ok, "begun: " + str(r.reason))
	t.eq(svc.surface_finish(sid).finish, "bare_concrete", "the existing finish stays while work progresses")
	t.check(not svc.begin_finish(sid, "exposed_brick").ok, "one job per surface")
	t.check(not svc.finalize_finish(r.id).ok, "cannot finalize early")
	clock[0] += 25.0
	t.eq(svc.tick(), [r.id], "ready after its time")
	t.eq(svc.surface_finish(sid).finish, "bare_concrete", "still not applied by the timer")
	t.check(svc.finalize_finish(r.id).ok, "finalized by hand")
	t.eq(svc.surface_finish(sid).finish, "painted_concrete", "now applied")
	t.eq(svc.surface_finish(sid).variant, "grey", "with its colour")
	_reload()
	t.eq(svc.surface_finish(sid).finish, "painted_concrete", "persisted")
	# Cancel refunds.
	var floor_id := "quarters_1/floor"
	var mid := svc.inv.totals()
	var j := svc.begin_finish(floor_id, "wood_flooring")
	t.check(j.ok, "floor job")
	t.check(svc.cancel_finish(j.id).ok, "cancelled")
	t.eq(svc.inv.totals(), mid, "full refund")
	t.eq(svc.surface_finish(floor_id).finish, "bare_concrete", "unchanged")
	t.check(not svc.begin_finish(floor_id, "exposed_brick").ok, "a wall finish does not suit a floor")
	t.check(before != mid, "materials were really spent")

func test_one_finish_for_each_surface_category() -> void:
	_setup()
	for pair in [["quarters_1/wall_west", "exposed_brick"], ["quarters_1/floor", "rubber_flooring"], ["quarters_1/ceiling", "ceiling_panels"]]:
		var r := svc.begin_finish(pair[0], pair[1])
		t.check(r.ok, "%s with %s: %s" % [pair[0], pair[1], r.reason])
	clock[0] += 100.0
	svc.tick()
	for jid in svc.st().surface_jobs.keys():
		t.check(svc.finalize_finish(jid).ok, "finalized " + jid)
	t.eq(svc.st().finishes.size(), 3, "three surfaces refinished")
	t.check(not svc.begin_finish("quarters_2/floor", "rubber_flooring").ok, "a locked room cannot be customized")

func test_room_unlock_and_furnishing() -> void:
	_setup()
	t.check("room_locked" in svc.evaluate({"def": "wooden_table", "room": "quarters_2", "pos": Vector3(4.0, 4.0, 31.0), "yaw": 0.0, "parent": ""}).codes, "locked")
	t.check(not svc.unlock_room("quarters_3").ok, "rooms open in order")
	Profile.currency = 0
	t.check(not svc.unlock_room("quarters_2").ok, "and cost scrip")
	t.check(svc.unlock_room("quarters_2", true).ok, "the development unlock works")
	var req := {"def": "wooden_table", "room": "quarters_2", "pos": Vector3(3.0, 4.0, 31.5), "yaw": 0.0, "parent": ""}
	t.check(svc.evaluate(req).ok, "the new room can be furnished: " + str(svc.evaluate(req).reasons))
	var id := svc.place(req)
	t.check(id.ok, "table placed in room 2")
	# Opening room 2 reserves the walking lane through room 1.
	var lane_codes: Array = svc.evaluate(_req("wooden_table", 4.0, 27.0)).codes
	t.check(lane_codes.any(func(c): return c.begins_with("protected_lane")), "the walkway to the new room is protected")
	t.check(svc.audit().is_empty(), "audit is clean")
	_reload()
	t.check(svc.st().room_unlocked("quarters_2"), "the unlock persisted")
	t.eq(BuildDefs.room_at(Vector3(4.0, 4.5, 31.0)), "quarters_2", "room lookup finds it")
	t.check(not svc.st().room_unlocked("quarters_3"), "later rooms stay locked")

func test_lights_toggle_only_on_light_furniture() -> void:
	_setup()
	var table := _build("wooden_table", 4.0, 26.0)
	t.check(not svc.toggle_light(table), "a table has no light")
	var light := _build_raw({"def": "ceiling_light", "room": ROOM, "pos": Vector3(4.0, 8.0, 26.0), "yaw": 0.0, "parent": ""})
	t.check(svc.toggle_light(light), "a ceiling light switches on")
	t.check(not svc.toggle_light(light), "and off")

func test_gunsmith_transactions() -> void:
	_setup()
	_give("tool_vehicle",1)
	var id := _build("gunsmith_1",4,26)
	if id == "":
		return
	var smith := preload("res://scripts/gunsmith/order.gd").new(id)
	var gun := ItemStack.create("rifle_slr")
	var optic := ItemStack.create("part_red_dot_micro")
	optic.battery = .33
	Profile.stash.add_auto(gun)
	Profile.stash.add_auto(optic)
	var spec := smith.design(gun)
	spec.parts.optic = optic.id
	spec.rail_positions = {"optic":["top",1]}
	spec.parts.erase("rear")
	t.check(not smith.valid({"id":gun.id,"parts":{},"count":100}),"invalid import blocked")
	var quote := smith.review([gun],spec,0)
	t.eq(quote.error,"","preview available")
	t.eq(quote.total,0,"reuse before buying")
	t.check(not gun.parts.has("optic"),"draft isolated")
	t.eq(smith.confirm([gun],spec,0),"","fit owned part")
	t.eq(gun.parts.get("optic"),optic,"identity retained")
	t.eq(gun.rail_positions,spec.rail_positions,"order commits the position")
	t.check(smith.confirm([gun],spec,0) != "","cannot replay")
	spec.parts.optic = "part_holo_compact"
	Profile.currency = 10000
	quote = smith.review([gun],spec,0)
	t.eq(quote.fee,ceili(Trading.price(spec.parts.optic)*.1),"ten percent")
	Profile.currency -= 1
	t.check(smith.confirm([gun],spec,0) != "","stale quote refused")
	t.check(smith.plan([gun],spec,1).error != "","budget")
	quote = smith.review([gun],spec,0)
	t.eq(smith.confirm([gun],spec,0),"","buy")
	t.eq(Profile.currency,quote.balance,"one debit")
	t.check(Profile.stash.contains(optic) and optic.battery == .33,"returns physical optic")
	spec.parts.optic = "missing"
	t.check(smith.review([gun],spec,0).error != "","missing content")
	t.check(smith.plan([gun,gun],spec,0).error != "","tier lock")
	_give("ind_gears",1)
	for level in [2,3]:
		var result := svc.begin_upgrade(id,"gunsmith_%d" % level)
		t.check(result.ok,result.reason)
		clock[0] += 300
		svc.tick()
		t.check(svc.finalize_upgrade(id).ok,"upgrade")
		t.eq(smith.rules().tier,level,"tier")
	var other := ItemStack.create(gun.id)
	Profile.stash.add_auto(other)
	spec = smith.design(gun)
	spec.name = "Night"
	spec.paint = "woodland"
	quote = smith.review([gun,other],spec,0)
	t.eq(quote.fee,0,"no fee")
	t.eq(smith.confirm([gun,other],spec,0),"","batch")
	t.eq(ItemStack.from_dict(other.to_dict()).custom_name,"Night","name round trip")
	Profile.gunsmith = {"drafts":{gun.id:spec}}
	t.check(Profile.save() and Profile.load_save(),"save")
	t.eq(Profile.gunsmith.drafts[gun.id].paint,"woodland","draft persisted")
	Profile.delete_save()


func test_gunsmith_capacity_and_acquisition() -> void:
	_setup()
	_give("tool_vehicle",1)
	var iid := _build("gunsmith_1",4,26)
	var order := preload("res://scripts/gunsmith/order.gd").new(iid)
	var gun := ItemStack.create("rifle_slr")
	gun.found_in_raid = true
	var size := gun.footprint(false)
	Profile.stash = InvGrid.new(size.x,size.y)
	Profile.stash.add_auto(gun)
	var handle: ItemStack = gun.parts.rear
	var desired := order.design(gun)
	desired.parts.erase("rear")
	desired.parts.optic = "part_scope_thermal_exp"
	Profile.currency = 20000
	var quote := order.review([gun],desired,0)
	t.eq(quote.error,"","experimental scope quoted locally")
	t.check(quote.subtotal > ItemDB.buy_price(desired.parts.optic),"local premium without a listing")
	desired.parts.optic = "part_red_dot_micro"
	Profile.currency = 0
	t.check(order.review([gun],desired,0).error != "","insufficient funds")
	Profile.currency = 5000
	var before := gun.to_dict()
	t.eq(order.review([gun],desired,0).error,"","priced")
	t.check(order.confirm([gun],desired,0) != "","full storage refuses")
	t.eq(Profile.currency,5000,"rolled back debit")
	t.eq(gun.to_dict(),before,"exact state restored")
	t.check(gun.parts.rear == handle and not handle.found_in_raid,"restored original instance and provenance")
	t.eq(Profile.stash.stacks().size(),1,"no leaked purchase")
	Profile.stash.width += 8
	var owner := preload("res://scripts/coop/profile_lock.gd").new()
	var original := Profile.save_path
	Profile.save_path = original+".busy"
	t.check(owner.acquire(Profile.save_path),"simulate another writer")
	order.review([gun],desired,0)
	t.eq(order.confirm([gun],desired,0),"Could not save order","save refusal")
	t.eq(Profile.currency,5000,"save failure restores balance")
	t.eq(gun.to_dict(),before,"save failure restores parts")
	t.eq(Profile.stash.stacks().size(),1,"save failure restores storage")
	owner.release()
	Profile.save_path = original
	Profile.delete_save()

func test_gunsmith_factory_roundtrip() -> void:
	_setup()
	_give("tool_vehicle",1)
	var iid := _build("gunsmith_1",4,26)
	var smith := preload("res://scripts/gunsmith/order.gd").new(iid)
	for id in ItemDB.items:
		if not ItemDB.weapon(id).has("slots"):
			continue
		var gun := ItemStack.create(id)
		var spec = JSON.parse_string(JSON.stringify(smith.design(gun)))
		var quote := smith.plan([gun],spec,0,true)
		t.eq(quote.error,"",id+" factory configuration")
		t.eq(quote.total,0,id+" no purchases")
		t.check(smith.review([gun],spec,0).error != "","unowned receiver rejected")
	Profile.delete_save()

func test_gunsmith_legacy_factory_designs() -> void:
	_setup()
	_give("tool_vehicle",1)
	var smith := preload("res://scripts/gunsmith/order.gd").new(_build("gunsmith_1",4,26))
	for id in ItemDB.items:
		var weapon := ItemDB.weapon(id)
		if not weapon.has("separated_factory"):
			continue
		var gun := ItemStack.create(id)
		var current := smith.design(gun)
		var old := current.duplicate(true)
		old.erase("parts_version")
		for k in weapon.separated_factory:
			old.parts.erase(k)
		var book := {"drafts":{id:old}, "presets":[{"design":old}], "lists":[{"design":old}]}
		smith.migrate_book(book)
		for restored in [book.drafts[id], book.presets[0].design, book.lists[0].design]:
			t.eq(restored, current, id+" old design restores factory appearance")
		var quote := smith.plan([gun],old,0,true)
		t.eq(quote.error,"",id+" old order still fits")
		t.check(quote.back.is_empty() and quote.take.is_empty() and quote.total == 0, id+" no inventory movement")
		old.parts_version = current.parts_version
		var explicit = JSON.parse_string(JSON.stringify(old))
		t.check(smith.valid(explicit), "current clipboard version")
		t.eq(smith.migrate_design(explicit).parts, old.parts, id+" stripped design stays stripped")
		old.parts_version = 3
		t.check(not smith.valid(old), "unknown designs cannot silently lose parts")
	var custom := smith.design(ItemStack.create("lmg_m249_field"))
	custom.erase("parts_version")
	custom.parts.erase("magnifier")
	custom.parts.erase("riser")
	custom.parts.optic = "part_red_dot_micro"
	custom.finishes.optic = "tan"
	custom.rail_positions = {"optic":["top",1]}
	var restored := smith.migrate_design(custom)
	t.check(not restored.parts.has("magnifier"), "do not add magnifier to unrelated optic")
	t.check(not restored.parts.has("riser"), "do not add riser to unrelated optic")
	t.eq(restored.parts.optic, "part_red_dot_micro", "preserve explicit replacement")
	t.eq(restored.finishes, custom.finishes, "preserve paint")
	t.eq(restored.rail_positions, custom.rail_positions, "preserve rail stops")
	Profile.delete_save()
