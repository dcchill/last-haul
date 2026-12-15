extends RefCounted

var t

func _make_raid(raid_no := 1, discoveries: Array = []) -> Raid:
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(raid_no, discoveries))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	return r

func _reachable(r: Raid, from: Vector3, to: Vector3, quiet := false) -> bool:
	var map := r.get_world_3d().navigation_map
	var a := NavigationServer3D.map_get_closest_point(map, from)
	var b := NavigationServer3D.map_get_closest_point(map, to)
	# map_get_path gives up after 4096 polygons; cross-map paths need a full search.
	var q := NavigationPathQueryParameters3D.new()
	q.map = map
	q.start_position = a
	q.target_position = b
	q.path_search_max_polygons = 0
	var res := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, res)
	var path := res.path
	var ok := b.distance_to(to) <= 1.2 and path.size() > 0 and path[path.size() - 1].distance_to(b) < 0.6
	if not ok and not quiet:
		print("    nav debug from=", from, " a=", a, " to=", to, " b=", b, " pathlen=", path.size(), " end=", path[path.size() - 1] if path.size() > 0 else Vector3.INF)
	return ok

## Landmarks every raid must be able to reach on foot: every building's floors and
## roofs, the helipad, the switchgear, extracts, insertions and the house plans.
const REQUIRED := [
	"hosp_lobby", "hosp_er", "hosp_pharmacy", "hosp_vault", "hosp_cafeteria", "hosp_f0_corridor_w", "hosp_f0_corridor_e",
	"hosp_f1_corridor_w", "hosp_f1_ward", "hosp_f1_hall", "hosp_f2_corridor_e", "hosp_biolab", "hosp_server",
	"hosp_wing_roof", "fire_escape_top", "helipad", "dock", "switchgear", "triage_camp", "west_lot", "main_gate",
	"west_gate", "east_breach", "office_a_lobby", "office_a_f1", "office_a_f3", "office_a_roof", "office_b_podium",
	"office_b_f1", "office_b_f2", "office_b_roof", "city_a_lobby", "city_pharmacy", "city_pharmacy_stock",
	"city_diner", "city_a_f2", "city_a_roof", "city_pawn", "city_b_f2", "city_b_roof", "police_front", "police_cells",
	"police_armory", "police_f1", "police_roof", "pileup", "green", "east_gap", "checkpoint_maple", "checkpoint_oak",
	"ai_field", "ai_door_inside", "ai_door_outside", "ex_north", "ex_south", "ex_drain",
	"ins_west_woods", "ins_nw_treeline", "ins_county_road", "ins_south_fence", "ins_east_ring",
]

func test_raid_builds_and_navigates() -> void:
	Profile.new_profile()
	var t0 := Time.get_ticks_msec()
	var r: Raid = await _make_raid(1)
	t.check(r.started, "raid started (nav bake finished)")
	print("  raid build+bake ms: ", Time.get_ticks_msec() - t0)
	t.check(r.nav_polygon_count() > 5000, "navmesh has polygons (%d)" % r.nav_polygon_count())
	var lm: Dictionary = r.zone.landmarks
	var spawn := r.zone.player_spawn.origin
	for k in REQUIRED:
		t.check(lm.has(k), "landmark %s exists" % k)
		if lm.has(k):
			t.check(_reachable(r, spawn, lm[k]), "path from insertion to %s" % k)
	# Every house: ground floor, and the upper floor of the two-storey plans.
	var houses := 0
	var uppers := 0
	for k in lm:
		var key := String(k)
		if key.begins_with("house_") or key.begins_with("farm_"):
			houses += 1
			if key.ends_with("_up"):
				uppers += 1
			t.check(_reachable(r, spawn, lm[k]), "path from insertion to %s" % key)
	t.check(houses >= 27, "house landmarks (%d)" % houses)
	t.check(uppers >= 6, "upper-floor house landmarks (%d)" % uppers)
	# Content counts
	var ids: Array = r.zone.extractions.map(func(e): return e.extract_id)
	for id in ["north", "south", "helipad"]:
		t.check(id in ids, "extraction %s exists" % id)
	t.check(r.zone.containers.size() >= 250, "searchable containers (%d)" % r.zone.containers.size())
	t.check(r.zone.enemy_spawns.size() >= 70, "infected spawn points (%d)" % r.zone.enemy_spawns.size())
	t.check(r.drifters.pop.id.size() >= 20 and r.drifters.pop.conserved(), "initialized Drifter population")
	var sites := r.zone.enemy_spawns.filter(func(sp): return sp.kinds==["scavenger"] and sp.chance>=1.0)
	t.eq(sites.size(),13,"authored Perimeter scavenger positions")
	t.eq(r.scav_director.sim.record_count() if r.scav_director else r.scavengers.size(), sites.size(), "all authored scavenger records spawned")
	for scav in r.scavengers:
		var nav_pos := NavigationServer3D.map_get_closest_point(r.get_world_3d().navigation_map, scav.global_position)
		t.check(scav.global_position.distance_to(nav_pos) < 0.5, "%s starts on the rebuilt navmesh" % scav.name)
	var kinds := {}
	for e in r.infected:
		kinds[e.kind] = true
	print("  containers: ", r.zone.containers.size(), "  spawn points: ", r.zone.enemy_spawns.size(), "  infected: ", r.infected.size(), " kinds: ", kinds.keys())
	t.check(r.drifters.pop.groups.size()>0 and kinds.has("stalker"), "Drifters and stalkers present")
	# Simulate a few seconds of AI
	for i in 120:
		await t.get_tree().physics_frame
	t.check(is_instance_valid(r.player) and not r.player.dead, "player alive after simulation")
	r.queue_free()
	await t.get_tree().process_frame

func test_insertions_and_extracts() -> void:
	Profile.new_profile()
	# The diary guarantees the storm drain, so every extract exists for this check.
	var r: Raid = await _make_raid(4, ["survivor_diary"])
	var lm: Dictionary = r.zone.landmarks
	var ids: Array = r.zone.extractions.map(func(e): return e.extract_id)
	t.check("drain" in ids, "storm drain extract present when the diary is known")
	for ins in r.zone.insertions:
		var p: Vector3 = ins.pos
		var nearest := INF
		for e in r.zone.extractions:
			var ep: Vector3 = (e as ExtractionPoint).global_position
			nearest = minf(nearest, Vector2(p.x, p.z).distance_to(Vector2(ep.x, ep.z)))
		t.check(nearest >= 180.0, "insertion %s is %.0f m from the nearest extract" % [ins.id, nearest])
		var out := _reachable(r, p, lm.ex_north, true) or _reachable(r, p, lm.ex_south, true)
		t.check(out, "insertion %s has a path to the north or south extract" % ins.id)
	# Across the whole map (and every nav tile seam on the way).
	t.check(_reachable(r, lm.ins_west_woods, lm.ins_east_ring), "path from West Woods to the East Ring Road")
	t.check(_reachable(r, lm.ins_nw_treeline, lm.ins_south_fence), "path from the NW treeline to the south fence")
	# The insertion picked by the conditions is where the player starts.
	var want: String = r.conditions.insertion
	t.eq(r.zone.insertion_id, want, "zone uses the rolled insertion")
	var pp := r.player.global_position
	var ip: Vector3 = lm["ins_" + want]
	t.check(Vector2(pp.x, pp.z).distance_to(Vector2(ip.x, ip.z)) < 3.0, "player starts at the insertion")
	r.queue_free()
	await t.get_tree().process_frame

func test_conditions_vary_geography_stable() -> void:
	var a := Raid.roll_conditions(3, [])
	var c := Raid.roll_conditions(3, [])
	t.eq(a, c, "conditions deterministic per raid number")
	var differs := false
	var ins := {}
	for n in range(1, 20):
		var x := Raid.roll_conditions(n, [])
		if x.population != a.population or x.drain != a.drain:
			differs = true
		ins[x.insertion] = true
		t.check(x.insertion in ZonePerimeter.INSERTION_IDS, "insertion %s is known" % x.insertion)
	t.check(differs, "conditions vary across raids")
	t.check(ins.size() >= 3, "insertion varies across raids (%d seen)" % ins.size())
	var d := Raid.roll_conditions(5, ["survivor_diary"])
	t.check(d.drain and d.drain_known, "diary discovery guarantees and reveals the storm drain")
	t.check(not Raid.roll_conditions(5, []).drain_known, "drain unknown without the diary")

func test_extraction_and_death_flow() -> void:
	Profile.new_profile()
	Profile.begin_raid()
	var r: Raid = await _make_raid(2)
	r.clear_infected()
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

func test_helipad_requires_power() -> void:
	Profile.new_profile()
	var r: Raid = await _make_raid(5)
	var heli: ExtractionPoint = r.zone.extractions.filter(func(e): return e.extract_id == "helipad")[0]
	t.eq(heli.state, "locked", "helipad starts without power")
	t.check(r.zone.power_lamps.size() >= 4, "helipad and yard lamps wired to the switchgear (%d)" % r.zone.power_lamps.size())
	t.check(r.zone.power_lamps.all(func(l): return not l.visible), "lamps dark before power")
	t.check(r.zone.switchgear.get_interact_time(r.player) == 0.0, "switchgear needs a fuse")
	Profile.loadout.add_auto(ItemStack.create("ind_fuse"))
	t.check(r.zone.switchgear.get_interact_time(r.player) > 0.0, "fuse enables restart")
	r.zone.switchgear.interact(r.player)
	t.eq(heli.state, "available", "power unlocks the helipad")
	t.check(r.zone.power_lamps.all(func(l): return l.visible), "lamps light up with power")
	t.eq(Profile.loadout.count_item("ind_fuse"), 0, "fuse consumed")
	t.check(heli.noise_radius >= 80.0, "helipad call is loud (%.0f m)" % heli.noise_radius)
	r.queue_free()
	await t.get_tree().process_frame

func test_combat_damage_model() -> void:
	Profile.new_profile()
	var r: Raid = await _make_raid(6)
	var field: Vector3 = r.zone.landmarks.ai_field
	r.clear_infected()
	var brute := r.spawn_infected("brute", field)
	var runner := r.spawn_infected("runner", field + Vector3(4, 0, 0))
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

func test_ragdoll_death() -> void:
	Profile.new_profile()
	var r: Raid = await _make_raid(8)
	r.clear_infected()
	var runner := r.spawn_infected("runner", r.zone.landmarks.ai_field + Vector3(4, 0, 0))
	for i in 10:
		await t.get_tree().physics_frame
	var start: Vector3 = runner.global_position
	var head: Hitbox = runner.hitboxes.filter(func(h): return h.zone == "head")[0]
	var dir := -runner.facing_dir()  # shot from the front
	var res: Dictionary = runner.apply_hit(DamageInfo.ballistic(68, 38, head.global_position, dir, r.player), head)
	t.check(res.killed, "headshot kills the runner")
	t.check(runner.ragdoll != null and runner.ragdoll.is_simulating_physics(), "dead runner becomes a ragdoll")
	for i in 150:
		await t.get_tree().physics_frame
	if runner.ragdoll != null:
		var hips := InfectedRagdoll.body(runner.ragdoll, "Hips")
		var hd := InfectedRagdoll.body(runner.ragdoll, "Head")
		t.check(hd.global_position.y - start.y < 0.6, "ragdoll fell (head %.2f m up)" % (hd.global_position.y - start.y))
		var moved := hips.global_position - start
		moved.y = 0.0
		t.check(moved.is_finite() and moved.length() < 4.0, "ragdoll stays near where it died (%.2f m)" % moved.length())
		t.check(moved.dot(dir) > 0.0, "body falls away from the shot")
		var box := runner._harvest_box
		t.check(box != null and Vector2(box.global_position.x - hips.global_position.x, box.global_position.z - hips.global_position.z).length() < 0.3,
			"harvest prompt follows the corpse")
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
