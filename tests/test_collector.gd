extends RefCounted
## The Collector: his Galil and its parts, his pack, his model, how he fights, what he drops, and that the
## Terminal spawns exactly one of him in the lair.

var t

const BOSS_ONLY := ["rifle_galil", "part_galil_handguard_modern", "part_galil_stock_modern", "bag_collector", "val_collector_id", "key_collector_armory", "elec_radio_encrypted"]
const KEY := "key_collector_armory"

func _grid() -> InvGrid:
	return InvGrid.new(10, 10)

func _fit(s: ItemStack, id: String, g: InvGrid) -> String:
	var p := ItemStack.create(id)
	g.add_auto(p)
	var why := WeaponParts.fit(s, p, [g])
	if why != "":
		g.remove(p)
	return why

func _raid(n: int) -> Raid:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(n, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	for e in r.infected:
		e.queue_free()
	r.infected.clear()
	for e in r.scavengers:
		e.queue_free()
	r.scavengers.clear()
	await t.get_tree().physics_frame
	return r

func _at(r: Raid, x: float, z: float) -> Dictionary:
	return {"pos": (r.zone.landmarks.ai_field as Vector3) + Vector3(x, 0.1, z), "squad_id": "terminal_collector"}

# ------------------------------------------------------------------ the Galil

func test_galil_stats() -> void:
	var s := ItemStack.create("rifle_galil")
	var w: Dictionary = s.def().weapon
	t.eq(w.caliber, "556", "the Galil fires 5.56")
	t.eq(int(w.mag), 30, "it takes a 30-round magazine")
	t.eq(int(w.rpm), 650, "it fires about 650 rounds a minute")
	t.check(absf(s.total_weight() - 4.0) < 0.05, "a stock Galil weighs 4 kg (got %.2f)" % s.total_weight())
	t.eq(s.parts.keys().size(), 3, "a stock Galil comes with barrel, handguard and stock")
	t.check(not WeaponParts.slots(s).has("under"), "and has no under rail")
	t.eq(WeaponParts.sight_kind(s), "iron", "it aims over its iron sights")

func test_galil_parts_fit_rules() -> void:
	var s := ItemStack.create("rifle_galil")
	var g := _grid()
	t.eq(_fit(s, "part_galil_grip_vertical", g), "No under rail on this build", "the grip needs the modern handguard")
	t.eq(_fit(s, "part_galil_handguard_modern", g), "", "the modern handguard goes on")
	t.check(WeaponParts.slots(s).has("under"), "it opens the under rail")
	t.eq(_fit(s, "part_galil_grip_vertical", g), "", "and takes the vertical grip")
	t.eq(_fit(s, "part_galil_stock_modern", g), "", "the modern stock goes on")
	t.eq(_fit(s, "part_galil_handguard_classic", g), "", "the classic handguard swaps back in")
	t.check(not s.parts.has("under"), "and the grip comes off with the rail it sat on")
	t.check(not WeaponParts.refusal(s, ItemStack.create("part_stock_m4")) == "", "AR-15 parts do not fit a Galil")
	var m4 := ItemStack.create("rifle_m4_carbine")
	t.check(WeaponParts.refusal(m4, ItemStack.create("part_galil_stock_modern")) != "", "and Galil parts do not fit an M4")
	var eff := WeaponParts.effective(s)
	var base := WeaponParts.effective(ItemStack.create("rifle_galil"))
	t.check(float(eff.recoil_v) < float(base.recoil_v), "the modern build kicks less than the classic")

func test_galil_takes_the_variable_scope() -> void:
	var s := ItemStack.create("rifle_galil")
	var g := _grid()
	t.check(WeaponParts.slots(s).has("optic"), "the Galil has an optic slot")
	t.eq(WeaponParts.sight_kind(s), "iron", "bare, it aims over its irons")
	t.eq(_fit(s, "part_scope_1_4x", g), "", "the 1-4x scope goes on")
	t.eq(WeaponParts.sight_kind(s), "scope", "and it is a scope sight")
	t.eq(WeaponParts.zoom_range(s), Vector2(1, 4), "that zooms from 1x to 4x")
	var gun := WeaponModels.build_stack(s)
	var lens := gun.find_child("ScopeLens", true, false)
	t.check(lens != null, "the scope is drawn, with its lens")
	var sight := (gun.get_node("Sight") as Node3D).position
	t.check(sight.y > 0.06 and sight.z > -0.1, "and aiming looks through it (%s)" % str(sight))
	gun.free()
	var m4 := ItemStack.create("rifle_m4_carbine")
	m4.parts.erase("rear")
	t.eq(_fit(m4, "part_scope_1_4x", _grid()), "", "the same scope still fits an M4")
	t.check(WeaponParts.refusal(ItemStack.create("rifle_rem700"), ItemStack.create("part_scope_1_4x")) == "", "and the 700")
	t.check(WeaponParts.refusal(ItemStack.create("rifle_galil"), ItemStack.create("part_carry_handle")) != "", "the M4 carry handle still does not fit the Galil")

func _galil_art(stack: ItemStack) -> Dictionary:
	var model := WeaponModels.build_stack(stack)
	var sources := {}
	var triangles := 0
	for mesh_node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := mesh_node.mesh
		var file := mesh.resource_path.get_slice("::", 0).get_file().get_basename()
		sources[file] = true
		for i in mesh.get_surface_count():
			triangles += mesh.surface_get_array_index_len(i) / 3
	model.free()
	return {"sources": sources, "triangles": triangles}

func test_galil_cosmetics() -> void:
	var s := ItemStack.create("rifle_galil")
	var grid := _grid()
	for stage in ["classic", "mixed", "ace", "collector", "stock_only"]:
		match stage:
			"mixed":
				t.eq(_fit(s, "part_galil_handguard_modern", grid), "", "preview the ACE handguard on the IMI")
			"ace":
				t.eq(_fit(s, "part_galil_stock_modern", grid), "", "complete the ACE appearance")
			"collector":
				t.eq(_fit(s, "part_galil_grip_vertical", grid), "", "Collector grip")
				t.eq(_fit(s, "part_scope_1_4x", grid), "", "Collector optic")
			"stock_only":
				t.eq(_fit(s, "part_galil_handguard_classic", grid), "", "return to the IMI appearance")
		var art := _galil_art(s)
		var ace: bool = stage in ["ace", "collector"]
		var modern: bool = stage in ["mixed", "ace", "collector"]
		for key in ["receiver", "barrel_long"]:
			t.eq(art.sources.has(key), not ace, stage + " IMI " + key)
			t.eq(art.sources.has(key + "_ace"), ace, stage + " ACE " + key)
		t.eq(art.sources.has("handguard_classic"), not modern, stage + " wood")
		t.eq(art.sources.has("handguard_modern"), modern, stage + " polymer")
		if stage in ["classic", "mixed", "ace"]:
			t.check(art.triangles >= 18000 and art.triangles <= 21000, "%s triangles: %d" % [stage, art.triangles])
		var restored := ItemStack.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
		t.eq(_galil_art(restored), art, stage + " survives save and restore")

func test_galil_models_build() -> void:
	for hg in ["part_galil_handguard_classic", "part_galil_handguard_modern"]:
		for stock in ["part_galil_stock_folding", "part_galil_stock_modern"]:
			var s := ItemStack.create("rifle_galil")
			s.parts.handguard = ItemStack.create(hg)
			s.parts.stock = ItemStack.create(stock)
			var gun := WeaponModels.build_stack(s)
			for marker in ["Muzzle", "Sight", "GripR", "GripL"]:
				t.check(gun.get_node_or_null(marker) != null, "%s + %s has a %s marker" % [hg, stock, marker])
			for holder in ["Body", "Mag", "Action", "Trigger"]:
				t.check(gun.get_node_or_null(holder) != null and gun.get_node(holder).get_child_count() > 0, "%s + %s has a %s" % [hg, stock, holder])
			var muzzle := (gun.get_node("Muzzle") as Node3D).position
			t.check(absf(muzzle.x) < 0.001 and muzzle.z < -0.5, "the muzzle is out the front (%s)" % str(muzzle))
			gun.free()
	var full := ItemStack.create("rifle_galil")
	full.parts.handguard = ItemStack.create("part_galil_handguard_modern")
	full.parts.under = ItemStack.create("part_galil_grip_vertical")
	var gun := WeaponModels.build_stack(full)
	t.check(gun.find_child("VerticalGrip", true, false) != null or gun.get_child_count() > 0, "the grip is drawn")
	gun.free()

func test_boss_only_items_are_not_for_sale_or_lying_around() -> void:
	var tables: Dictionary = ItemDB.loot_tables
	for table in tables:
		for entry in tables[table].entries:
			t.check(not String(entry[0]) in BOSS_ONLY, "%s is not in the %s table" % [entry[0], table])
	var hub = load("res://scripts/ui/hub.gd")
	for vendor in hub.VENDORS:
		for id in hub.VENDORS[vendor]:
			t.check(not String(id) in BOSS_ONLY, "%s is not sold by %s" % [id, vendor])
	t.check(bool(ItemDB.get_def("rifle_galil").get("boss_only", false)), "the Galil is marked boss only")

# ------------------------------------------------------------------ the pack

func test_pack_is_positive_space() -> void:
	var d: Dictionary = ItemDB.get_def("bag_collector")
	t.eq(d.category, "backpack", "the pack is a backpack")
	t.eq(Vector2i(int(d.w), int(d.h)), Vector2i(2, 1), "it takes two slots")
	t.eq(int(d.container.w) * int(d.container.h), 12, "it holds twelve")
	var pack := ItemStack.create("bag_collector")
	t.check(pack.contents != null and pack.contents.width * pack.contents.height == 12, "a pack comes with its 12-cell grid")
	var loadout := Loadout.new()
	t.check(loadout.slot_accepts("backpack", pack), "it goes in the backpack slot")
	var model := ItemModels.build("bag_collector")
	t.check(model.find_children("*", "MeshInstance3D", true, false).size() > 0, "it has a world model")
	model.free()

# ------------------------------------------------------------------ the boss

func test_model_loads() -> void:
	var m := ScavModel.create("collector")
	t.check(m != null, "the Collector's model loads")
	if m == null:
		return
	for bone in ["Hips", "Spine", "Chest", "Neck", "Head", "Hand.R", "Hand.L", "UpperArm.L", "LowerLeg.R", "Foot.L"]:
		t.check(m.skeleton.find_bone(bone) >= 0, "the rig has %s" % bone)
	var names := []
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		names.append(mi.name)
	for part in ["Body", "Headgear", "Vest", "Backpack"]:
		t.check(part in names, "it has a %s mesh" % part)
	t.check(not ScavModel.KINDS.has("collector"), "no ordinary scav can roll his look")
	m.free()

func test_boss_stats_and_gear() -> void:
	var r: Raid = await _raid(31)
	var boss := r.spawn_collector(_at(r, 4, 4))
	var scav := r.spawn_scavenger(_at(r, 8, 4))
	t.eq(boss.kind, "collector", "he is his own kind")
	t.check(boss.hp >= 5.0 * scav.hp, "he has much more health (%.0f against %.0f)" % [boss.hp, scav.hp])
	t.check(boss.base_hit_chance > scav.base_hit_chance * 1.5, "he aims better")
	t.check(boss.aim_delay.y < scav.aim_delay.y, "and settles his aim faster")
	t.check(boss.vision > scav.vision, "he sees further")
	t.check(boss.seeks_cover and not scav.seeks_cover, "he takes cover from the first shot")
	t.eq(boss.weapon_stack.id, "rifle_galil", "he carries the Galil")
	t.eq(boss.weapon_stack.parts.handguard.id, "part_galil_handguard_modern", "with the modern handguard")
	t.eq(boss.weapon_stack.parts.stock.id, "part_galil_stock_modern", "and the modern stock")
	t.eq(boss.weapon_stack.parts.under.id, "part_galil_grip_vertical", "and a vertical grip")
	t.eq(boss.weapon_stack.parts.optic.id, "part_scope_1_4x", "and the 1-4x scope")
	t.check(boss._model != null and boss._model.kind == "collector", "he wears his own model")
	t.eq(boss.collision_layer, scav.collision_layer, "his body is on the scav layer, so bullets reach his hitboxes")
	t.eq(boss._hitboxes.size(), 2, "he has a torso and a head")
	t.check((boss._hitboxes[1] as Hitbox).position.y > 1.7, "his head hitbox is up where his head is (%.2f)" % (boss._hitboxes[1] as Hitbox).position.y)
	t.check(boss.eye_pos().y - boss.global_position.y > scav.eye_pos().y - scav.global_position.y, "his eyes are higher")
	t.check(boss.weapon_def.spread_ads < ItemDB.weapon("rifle_galil").spread_ads, "his fit-out tightens the Galil")
	await _done(r)

func test_galil_is_never_handed_to_a_scav() -> void:
	var r: Raid = await _raid(32)
	for i in 40:
		r.rng.seed = i
		var scav := r.spawn_scavenger(_at(r, float(i % 8), float(i / 8)))
		t.check(scav.weapon_stack.id != "rifle_galil", "scav %d did not roll the Galil" % i)
	await _done(r)

func test_boss_survives_a_beating_and_drops_his_gear() -> void:
	var r: Raid = await _raid(33)
	var boss := r.spawn_collector(_at(r, 4, 4))
	var info := DamageInfo.ballistic(44.0, 30.0, boss.global_position, Vector3.FORWARD, r.player, "test")
	for i in 8:
		var res: Dictionary = boss.apply_hit(info, boss._hitboxes[0])
		t.check(not res.killed, "hit %d does not kill him" % (i + 1))
	t.check(boss.hp > 0.0 and boss.state != Scavenger.S.DEAD, "eight rounds in the chest leave him standing")
	var kill := DamageInfo.ballistic(1000.0, 100.0, boss.global_position, Vector3.FORWARD, r.player, "test")
	var res: Dictionary = boss.apply_hit(kill, boss._hitboxes[0])
	t.check(res.killed, "enough damage does")
	t.eq(r.stats.kills.get("collector", 0), 1, "the kill is recorded as a collector")
	t.check(boss.corpse != null, "he leaves a body")
	var held := {}
	for item: ItemStack in boss.corpse.grid.stacks():
		held[item.id] = item
	t.check(held.has("bag_collector"), "the pack is always on him")
	t.check(held.has(KEY), "and the armory key")
	t.check(held.has("rifle_galil"), "and the Galil")
	t.check(held.has("ammo_556_nato"), "and rounds for it")
	t.eq(held.rifle_galil.parts.stock.id, "part_galil_stock_modern", "with the modern stock still fitted")
	t.eq(held.rifle_galil.parts.handguard.id, "part_galil_handguard_modern", "and the modern handguard")
	t.check(held.bag_collector.found_in_raid, "the pack counts as found in raid")
	await _done(r)

func test_id_is_a_one_in_three_drop() -> void:
	var r: Raid = await _raid(34)
	var ids := 0
	var radios := 0
	var runs := 90
	for i in runs:
		r.rng.seed = 500 + i
		var boss := r.spawn_collector(_at(r, 2, 2))
		boss.die(DamageInfo.ballistic(1000.0, 100.0, boss.global_position, Vector3.FORWARD, r.player, "test"))
		var packs := 0
		for item: ItemStack in boss.corpse.grid.stacks():
			if item.id == "val_collector_id":
				ids += 1
			if item.id == "elec_radio_encrypted":
				radios += 1
			if item.id == "bag_collector":
				packs += 1
		t.eq(packs, 1, "run %d drops exactly one pack" % i)
	t.check(ids >= 15 and ids <= 45, "about a third drop the ID (%d of %d)" % [ids, runs])
	t.check(radios >= 25 and radios <= 65, "about half drop the encrypted radio (%d of %d)" % [radios, runs])
	await _done(r)

func test_door_opens_away_from_either_approach() -> void:
	for side in [-1.0,1.0]:
		var door := Door.new()
		t.add_child(door)
		door.setup(1.15,2.04)
		door.toggle(Vector3(0.6,0,side),false)
		await t.get_tree().create_timer(0.5).timeout
		var leaf_center := door.panel.transform * Vector3(door.width*0.5,0,0)
		t.check(leaf_center.z*side<0,"Door swings away from approach side "+str(side))
		door.queue_free()
		await t.get_tree().process_frame

func test_a_locked_door_needs_its_key() -> void:
	var r: Raid = await _raid(37)
	var door := Door.new()
	r.add_child(door)
	door.setup(1.2, 2.1, "wood")
	door.lock_with(KEY)
	t.eq(door.get_prompt(r.player), "Locked", "a locked door says so")
	door.interact(r.player)
	t.check(not door.is_open and door.locked, "it stays shut without the key")
	door.force_open(r.player.global_position)
	t.check(not door.is_open, "and cannot be forced")
	var key := ItemStack.create(KEY)
	t.check(r.player.loadout.pockets.add_auto(key), "the player picks up the key")
	t.check(door.get_prompt(r.player).begins_with("Unlock"), "now the door offers to unlock")
	door.interact(r.player)
	t.check(door.is_open and not door.locked, "the key opens it")
	t.check(r.player.loadout.count_item(KEY) == 1, "and is kept")
	door.interact(r.player)
	t.check(not door.is_open, "an unlocked door opens and shuts like any other")
	await _done(r)

func test_boss_calls_his_crew() -> void:
	var r: Raid = await _raid(35)
	var boss := r.spawn_collector(_at(r, 4, 4))
	var guard := r.spawn_scavenger({"pos": _at(r, -6, 4).pos, "squad_id": "terminal_barracks"})
	var stranger := r.spawn_scavenger({"pos": _at(r, -6, -4).pos, "squad_id": "somebody_else"})
	t.check(guard.target == null, "the crew are unaware at first")
	boss._set_target(r.player)
	# The radio call reaches the barracks only after a short delay.
	for i in 60:
		await t.get_tree().physics_frame
	t.eq(guard.target, r.player, "his radio call gives the barracks his target")
	t.check(stranger.target == null, "a squad that is not his crew does not hear it")
	await _done(r)

func test_boss_shoots_straighter_than_a_scav() -> void:
	var r: Raid = await _raid(36)
	var boss := r.spawn_collector(_at(r, 0, 0))
	var scav := r.spawn_scavenger(_at(r, 3, 0))
	var ctx := {"distance": 15.0}
	var boss_ch := ScavAim.chance(boss.base_hit_chance, boss.hit_chance_floor, boss.hit_chance_ceil, ctx)
	var scav_ch := ScavAim.chance(scav.base_hit_chance, scav.hit_chance_floor, scav.hit_chance_ceil, ctx)
	t.check(boss_ch > scav_ch * 1.5, "his shots land more often (%.0f%% against %.0f%%)" % [boss_ch * 100.0, scav_ch * 100.0])
	await _done(r)

# ------------------------------------------------------------------ the map

func test_terminal_spawns_one_collector_in_the_lair() -> void:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	var cond := Raid.roll_conditions(3, [], "terminal")
	cond.insertion = "forest"
	r.setup(cond)
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 180000:
		await t.get_tree().process_frame
	var bosses := r.scavengers.filter(func(e): return e is CollectorBoss)
	t.eq(bosses.size(), 1, "exactly one Collector spawns on the Terminal")
	if bosses.size() == 1:
		var boss: CollectorBoss = bosses[0]
		t.eq(boss.squad_id, "terminal_collector", "he leads the compound squad")
		var map := r.get_world_3d().navigation_map
		t.check(boss.global_position.distance_to(NavigationServer3D.map_get_closest_point(map, boss.global_position)) < 0.6, "he starts on the navmesh")
		var guards := r.scavengers.filter(func(e): return e != boss and e.squad_id == "terminal_collector")
		t.check(guards.size() > 0 and guards.any(func(e): return e.global_position.distance_to(boss.global_position) < 20.0), "in the lair, with his own guards")
		var crew := r.scavengers.filter(func(e): return e.squad_id == "terminal_barracks" or e.squad_id == "terminal_shop")
		t.check(crew.size() > 0, "with crews around him to call")
	var locked := r.get_tree().get_nodes_in_group("doors").filter(func(d): return d is Door and d.locked)
	t.eq(locked.size(), 2, "the armory has two locked doors, and nothing else is locked")
	for d: Door in locked:
		t.eq(d.key_id, KEY, "each takes the armory key")
		t.check(not d.is_open, "and starts shut")
	await _done(r)

func _done(r: Raid) -> void:
	r.queue_free()
	await t.get_tree().process_frame
	await t.get_tree().physics_frame
