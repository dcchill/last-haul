extends RefCounted

var t

func _make_raid(raid_no := 1) -> Raid:
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(raid_no, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	return r

func _reachable(r: Raid, from: Vector3, to: Vector3) -> bool:
	var map := r.get_world_3d().navigation_map
	var a := NavigationServer3D.map_get_closest_point(map, from)
	var b := NavigationServer3D.map_get_closest_point(map, to)
	var path := NavigationServer3D.map_get_path(map, a, b, true)
	var ok := b.distance_to(to) <= 1.2 and path.size() > 0 and path[path.size() - 1].distance_to(b) < 0.6
	if not ok:
		print("    nav debug from=", from, " a=", a, " to=", to, " b=", b, " pathlen=", path.size(), " end=", path[path.size() - 1] if path.size() > 0 else Vector3.INF)
	return ok

func test_raid_builds_and_navigates() -> void:
	Profile.new_profile()
	var t0 := Time.get_ticks_msec()
	var r: Raid = await _make_raid(1)
	t.check(r.started, "raid started (nav bake finished)")
	print("  raid build+bake ms: ", Time.get_ticks_msec() - t0)
	t.check(r.nav_region.navigation_mesh.get_polygon_count() > 500, "navmesh has polygons (%d)" % r.nav_region.navigation_mesh.get_polygon_count())
	var spawn := r.zone.player_spawn.origin
	var cases := {
		"clinic lobby": Vector3(-48 + 25, 0, -62 + 9),
		"clinic pharmacy": Vector3(-48 + 3.5, 0, -62 + 5.5),
		"clinic 2F lab": Vector3(-48 + 21, 3.6, -62 + 4.5),
		"clinic 2F via fire escape landing": Vector3(-48 - 1.1, 3.6, -62 + 9.3),
		"clinic roof": Vector3(-48 + 14, 7.2, -62 + 10),
		"depot floor": Vector3(24 + 18, 0, -58 + 14.5),
		"depot mezzanine": Vector3(24 + 24, 3.5, -58 + 1.3),
		"depot stair top": Vector3(24 + 6.2, 3.5, -58 + 9.0),
		"depot landing": Vector3(24 + 9, 3.5, -58 + 9.0),
		"depot spur": Vector3(24 + 11, 3.5, -58 + 5.0),
		"depot upper office": Vector3(24 + 5, 3.5, -58 + 4),
		"clinic half landing": Vector3(-48 + 8, 1.8, -62 + 16.5),
		"clinic upper landing": Vector3(-48 + 8, 3.6, -62 + 11.4),
		"substation switchgear": Vector3(62 + 14.5, 0, -4 + 15.5),
		"freight lift": Vector3(74, 0, -64),
		"north checkpoint": Vector3(0, 0, -81),
		"survivor camp": Vector3(-64, 0, 47),
		"shed storage": Vector3(-76 + 10, 0, -22 + 4),
	}
	for k in cases:
		t.check(_reachable(r, spawn, cases[k]), "path from insertion to %s" % k)
	t.check(r.zone.extractions.size() >= 2, "primary + conditional extraction exist")
	t.check(r.zone.containers.size() > 30, "many searchable containers (%d)" % r.zone.containers.size())
	t.check(r.infected.size() >= 5, "infected spawned (%d)" % r.infected.size())
	var kinds := {}
	for e in r.infected:
		kinds[e.kind] = true
	print("  infected: ", r.infected.size(), " kinds: ", kinds.keys())
	# Simulate a few seconds of AI
	for i in 120:
		await t.get_tree().physics_frame
	t.check(is_instance_valid(r.player) and not r.player.dead, "player alive after simulation")
	r.queue_free()
	await t.get_tree().process_frame

func test_conditions_vary_geography_stable() -> void:
	var a := Raid.roll_conditions(3, [])
	var b := Raid.roll_conditions(4, [])
	var c := Raid.roll_conditions(3, [])
	t.eq(a, c, "conditions deterministic per raid number")
	var differs := false
	for n in range(1, 10):
		var x := Raid.roll_conditions(n, [])
		if x.population != a.population or x.breach != a.breach:
			differs = true
	t.check(differs, "conditions vary across raids")
	t.check(Raid.roll_conditions(5, ["survivor_diary"]).breach, "diary discovery guarantees the breach")

func test_extraction_and_death_flow() -> void:
	Profile.new_profile()
	Profile.begin_raid()
	var r: Raid = await _make_raid(2)
	for e in r.infected:
		e.queue_free()
	r.infected.clear()
	var shard := ItemStack.create("val_shard")
	shard.found_in_raid = true
	Profile.loadout.add_auto(shard)
	r.pending_discoveries.append("stalker_research")
	var north: ExtractionPoint = r.zone.extractions.filter(func(e): return e.extract_id == "north")[0]
	r.player.global_position = north.zone_pos() + Vector3(0, 0.2, 0)
	north.interact(r.player)
	t.eq(north.state, "calling", "extraction signalled")
	var start := Time.get_ticks_msec()
	while not r.finished and Time.get_ticks_msec() - start < 20000:
		r.player.global_position = north.zone_pos() + Vector3(0, 0.2, 0)
		await t.get_tree().process_frame
	t.check(r.finished, "extraction countdown completes")
	var res: Dictionary = r.get_meta("result")
	if res.outcome != "extracted":
		print("    death cause: ", res.death_cause, " health ", Profile.health)
	t.eq(res.outcome, "extracted", "outcome extracted")
	t.check(res.value_found >= 1700, "found value counted")
	Profile.apply_raid_result(res)
	t.check(Profile.has_discovery("stalker_research"), "discovery committed on extraction")
	t.eq(Profile.loadout.count_item("val_shard"), 1, "extracted loot persists")
	r.queue_free()
	await t.get_tree().process_frame
	# Death
	Profile.begin_raid()
	var r2: Raid = await _make_raid(3)
	r2.pending_discoveries.append("ex7_notes")
	r2.player.condition.kill("test")
	var s2 := Time.get_ticks_msec()
	while not r2.finished and Time.get_ticks_msec() - s2 < 8000:
		await t.get_tree().process_frame
	var res2: Dictionary = r2.get_meta("result")
	t.eq(res2.outcome, "died", "death outcome")
	Profile.apply_raid_result(res2)
	t.check(Profile.loadout.is_empty(), "death loses carried gear")
	t.check(not Profile.has_discovery("ex7_notes"), "unextracted discovery lost")
	r2.queue_free()
	await t.get_tree().process_frame

func test_conditional_extraction_requires_power() -> void:
	Profile.new_profile()
	var r: Raid = await _make_raid(5)
	var freight: ExtractionPoint = r.zone.extractions.filter(func(e): return e.extract_id == "freight")[0]
	t.eq(freight.state, "locked", "freight lift starts without power")
	t.check(r.zone.switchgear.get_interact_time(r.player) == 0.0, "switchgear needs a fuse")
	Profile.loadout.add_auto(ItemStack.create("ind_fuse"))
	t.check(r.zone.switchgear.get_interact_time(r.player) > 0.0, "fuse enables restart")
	r.zone.switchgear.interact(r.player)
	t.eq(freight.state, "available", "power unlocks the freight lift")
	t.eq(Profile.loadout.count_item("ind_fuse"), 0, "fuse consumed")
	r.queue_free()
	await t.get_tree().process_frame

func test_combat_damage_model() -> void:
	Profile.new_profile()
	var r: Raid = await _make_raid(6)
	var brute := r.spawn_infected("brute", Vector3(40, 0, 0))
	var runner := r.spawn_infected("runner", Vector3(44, 0, 0))
	await t.get_tree().physics_frame
	var chest: Hitbox = null
	var weak: Hitbox = null
	for h in brute.hitboxes:
		if h.zone == "torso" and h.armor > 0:
			chest = h
		if h.zone == "weakpoint":
			weak = h
	# Front shot with SMG ammo: plating blocks most damage
	var front := DamageInfo.ballistic(26, 12, Vector3.ZERO, -brute.facing_dir(), r.player)
	var hp0: float = brute.hp
	brute.apply_hit(front, chest)
	t.check(front.blocked_by_armor and hp0 - brute.hp < 8.0, "low-pen front shot deflected (%.1f dmg)" % (hp0 - brute.hp))
	var rifle := DamageInfo.ballistic(68, 38, Vector3.ZERO, -brute.facing_dir(), r.player)
	hp0 = brute.hp
	brute.apply_hit(rifle, chest)
	t.check(not rifle.blocked_by_armor and hp0 - brute.hp > 60.0, "rifle penetrates plating")
	var back := DamageInfo.ballistic(26, 12, Vector3.ZERO, brute.facing_dir(), r.player)
	hp0 = brute.hp
	brute.apply_hit(back, weak)
	t.check(hp0 - brute.hp > 60.0, "back weak point takes multiplied damage (%.1f)" % (hp0 - brute.hp))
	var head: Hitbox = runner.hitboxes.filter(func(h): return h.zone == "head")[0]
	var res: Dictionary = runner.apply_hit(DamageInfo.ballistic(68, 38, Vector3.ZERO, Vector3.FORWARD, r.player), head)
	t.check(res.killed, "rifle headshot kills a runner")
	t.eq(int(r.stats.kills.get("runner", 0)), 1, "kill recorded")
	# Melee vs player armor
	Profile.loadout.equip("armor", ItemStack.create("armor_plate")) if Profile.loadout.slots.armor == null else null
	var h0 := Profile.health
	r.player.apply_damage(DamageInfo.melee(40, Vector3.ZERO, Vector3.FORWARD, brute))
	t.check(absf((h0 - Profile.health) - 20.0) < 0.5, "plate carrier halves melee damage")
	r.queue_free()
	await t.get_tree().process_frame

func test_weapon_reload_and_ammo() -> void:
	Profile.new_profile()
	var r: Raid = await _make_raid(7)
	var w := r.player.weapons
	for i in 40:
		await t.get_tree().process_frame
	t.check(w.stack != null and w.stack.id == "smg_hornet", "starter SMG drawn")
	var reserve0 := w.reserve_count()
	w.stack.rounds = 3
	w.state = "idle"
	w.start_reload()
	t.eq(w.state, "reloading", "reload starts")
	var s := Time.get_ticks_msec()
	while w.state == "reloading" and Time.get_ticks_msec() - s < 5000:
		await t.get_tree().process_frame
	t.eq(w.stack.rounds, 26, "tactical reload: 25 + 1 chambered")
	t.eq(w.reserve_count(), reserve0 - 23, "reserve reduced by rounds loaded")
	r.queue_free()
	await t.get_tree().process_frame
