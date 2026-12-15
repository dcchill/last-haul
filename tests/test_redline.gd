extends RefCounted

var t

func _raid(zone_id: String) -> Raid:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	var c := Raid.roll_conditions(14, [], zone_id)
	var rng := RandomNumberGenerator.new()
	for seed_value in 100:
		rng.seed = hash([seed_value, zone_id, Redline.FACTION])
		if rng.randf() < Redline.PATROL_CHANCE:
			c.seed = seed_value
			break
	r.setup(c)
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 120000:
		await t.get_tree().process_frame
	t.check(r.started, zone_id + " ready")
	return r

func test_deployment() -> void:
	for zone_id in ["everglades", "whiteout"]:
		var r := await _raid(zone_id)
		var count := 0
		if r.scav_director:
			for id in r.scav_director.inventories:
				if r.scav_director.sim.faction_of(id) == Redline.FACTION:
					count += 1
					t.eq(r.scav_director.sim.record_health(id), 200.0, "full patrol health")
		else:
			for a in r.scavengers:
				if a.kind == Redline.FACTION:
					count += 1
		t.eq(count, 2, zone_id + " patrol")
		var state := r.rng.state
		var patrol := Redline.patrol(r)
		t.eq(patrol.size(), 2, "seeded repeat")
		t.eq(state, r.rng.state, "independent raid rolls")
		if patrol.size() == 2:
			print(zone_id, " Redline patrol ", patrol[0].pos, " to ", patrol[1].pos)
			t.check(patrol[0].pos.distance_to(patrol[1].pos) > 2., "distinct positions")
		r.conditions.population = "none"
		t.check(Redline.patrol(r).is_empty(), "no patrol in empty raid")
		r.queue_free()
		await t.get_tree().process_frame
		await t.get_tree().physics_frame

func test_redline() -> void:
	var r := await _raid("perimeter")
	r.clear_infected()
	r.clear_scavengers()
	await t.get_tree().physics_frame
	var pos: Vector3 = r.zone.landmarks.ai_field
	var scav := r.spawn_scavenger({"pos": pos})
	var ally := r.spawn_scavenger({"pos": pos + Vector3.RIGHT, "faction": "redline"})
	t.eq(scav.max_hp, 100., "ordinary scav health")
	t.check(Redline.patrol(r).is_empty(), "no automatic patrol on frozen maps")
	var weapons := {}
	var seen := {}
	for i in 60:
		var sp := {"pos": pos + Vector3(3,0,3), "faction": "redline"}
		var a := r.spawn_scavenger(sp)
		t.eq(a.kind, "redline", "identity")
		t.eq(a.max_hp, 2*scav.max_hp, "double max")
		t.eq(a.hp, a.max_hp, "full hp")
		t.check(r.are_hostile(a, scav) and r.are_hostile(a, r.player) and not r.are_hostile(a, ally), "factions")
		var gun := a.weapon_stack
		weapons[gun.id] = true
		t.check(not gun.def().get("boss_only",false) and gun.rounds > 0, "valid scav pool")
		var hit := DamageInfo.ballistic(43., 0., a.global_position, Vector3.FORWARD, r.player)
		a.apply_damage(hit)
		if a is ScavAgent:
			var director := r.scav_director
			var id: int = a.record_id
			director.sim.force_representation(id, false)
			director._handle_requests()
			t.check(not director.agents.has(id), "deactivated")
			director.sim.force_representation(id, true)
			director._handle_requests()
			a = director.agents[id]
		t.eq(a.hp, 157., "health retained")
		t.eq(a.weapon_stack, gun, "same stack")
		var worn := a.gear_stacks.duplicate()
		if a.helmet_stack:
			a.helmet_stack.durability = 37.
			worn.append(a.helmet_stack)
		t.eq(worn.size(), Redline.OUTFITS[a._look].size(), "outfit size")
		seen[a._look] = true
		a.die(hit)
		t.eq(a.corpse.label, "Redline Operative's Body", "search label")
		t.check(a.corpse.grid.contains(gun), "weapon retained")
		var kit := Loadout.new()
		for s: ItemStack in worn:
			t.check(Redline.OUTFITS[a._look].has(s.id), "matches outfit")
			t.check(a.corpse.grid.contains(s) and s.found_in_raid, "loot " + s.id)
			var piece := a._model.find_child(s.id,true,false) as Node3D
			var under := a._model.find_child("Under_" + s.id,true,false) as Node3D
			t.check(piece.visible and not under.visible, "worn " + s.id)
			a.corpse.grid.remove(s)
			t.check(not piece.visible and under.visible, "removed " + s.id)
			var slot: String = s.def().get("clothing",{}).get("slot",ItemDB.category(s.id))
			t.check(kit.equip(slot, s), "equip " + s.id)
			var item := ItemModels.build_stack(s)
			t.check(ItemModels.visual_bounds(item).has_volume(), "loose " + s.id)
			item.free()
		Profile.loadout = kit
		Profile.apply_raid_result({"outcome": "extracted"})
		t.check(Profile.save() and Profile.load_save(), "save/load")
		for s: ItemStack in worn:
			var slot: String = s.def().get("clothing",{}).get("slot",ItemDB.category(s.id))
			var saved := Profile.loadout.get_slot(slot)
			t.eq(saved.id, s.id, "extracted " + s.id)
			t.eq(saved.durability, s.durability, "condition")
			if s.contents:
				t.eq(saved.contents.total_value(), s.contents.total_value(), "contents")
		if seen.size() == 3 and weapons.size() > 1:
			break
	t.eq(seen.size(), 3, "all looks")
	t.check(weapons.size() > 1, "random weaponry")
	if r.scav_director:
		var d := r.scav_director
		var id := d.add_spawn({"pos": pos, "faction": Redline.FACTION})
		var inv: ScavInventory = d.inventories[id]
		inv.spend(1)
		var rounds := inv.weapon.rounds
		var kit := inv.all_stacks()
		t.check(d.sim.body_died(id, d.sim.generation(id), 0), "abstract death")
		d._handle_requests()
		var body: ScavAgent = d.agents[id]
		t.eq(body.corpse.label, "Redline Operative's Body", "offscreen corpse")
		t.eq(body.weapon_stack.rounds, rounds, "spent ammunition stays spent")
		for stack in kit:
			t.check(body.corpse.grid.contains(stack), "retained offscreen " + stack.id)
	print("Redline native=", r.scav_director != null, " outfits=", seen.keys())
	r.queue_free()
	await t.get_tree().process_frame
