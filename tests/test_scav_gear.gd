extends RefCounted
## Scav gear: the wearable, lootable rigs, armour and packs, which scavs roll onto
## themselves, how a backpack is filled, and how the gear behaves on a scav's body.

var t

func _raid(n: int) -> Raid:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(n, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	r.clear_infected()
	r.clear_scavengers()
	await t.get_tree().physics_frame
	return r

func _at(r: Raid, x: float, z: float) -> Dictionary:
	return {"pos": (r.zone.landmarks.ai_field as Vector3) + Vector3(x, 0.1, z), "squad_id": "gear_test"}

func _done(r: Raid) -> void:
	r.queue_free()
	await t.get_tree().process_frame
	await t.get_tree().physics_frame

# ------------------------------------------------------------------ items

func test_items_exist_and_equip_into_the_right_slot() -> void:
	var rigs := ["rig_outlaw", "rig_trader", "rig_hunter", "rig_militia", "rig_survivalist", "rig_scavenger"]
	var armor := ["armor_leather"]
	var bags := ["bag_trader", "bag_militia", "bag_survivalist", "bag_scavenger"]
	for id in rigs + armor + bags:
		t.check(ItemDB.has(id), "%s exists" % id)
	for id in rigs:
		var l := Loadout.new()
		t.check(l.slot_accepts("rig", ItemStack.create(id)), "%s goes in the rig slot" % id)
	for id in armor:
		var l := Loadout.new()
		t.check(l.slot_accepts("armor", ItemStack.create(id)), "%s goes in the armor slot" % id)
	for id in bags:
		var l := Loadout.new()
		t.check(l.slot_accepts("backpack", ItemStack.create(id)), "%s goes in the backpack slot" % id)

func test_models_have_a_mesh() -> void:
	for id in ["rig_outlaw", "rig_trader", "rig_hunter", "rig_militia", "rig_survivalist",
			"rig_scavenger", "armor_leather", "bag_trader", "bag_militia", "bag_survivalist", "bag_scavenger"]:
		var loose := ItemModels.build(id)
		t.check(not loose.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s loose model has a mesh" % id)
		loose.free()
		var worn := ItemModels.worn_gear(id)
		t.check(not worn.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s worn model has a mesh" % id)
		worn.free()
	t.check(ItemModels.has_worn_gear("rig_outlaw"), "has_worn_gear knows the gear")
	t.check(ItemModels.has_worn_gear("rig_chest"), "the plain rig has a fitted harness")

func test_jcc_layer_changes_and_head_mounts() -> void:
	var body := PlayerBody.new()
	var survivor := Player.new()
	body.player = survivor
	for part in ["torso", "head"]:
		body._parts[part] = Node3D.new()
		body.add_child(body._parts[part])
	var lo := Loadout.new()
	t.check(lo.equip("backpack", ItemStack.create("bag_jcc_bp2")), "patrol pack equips")
	body._update_gear(lo)
	t.eq(body._gear.backpack.node.get_child_count(), 2, "a pack on its own has straps")
	t.check(lo.equip("armor", ItemStack.create("armor_jcc_pc3")), "operator carrier equips")
	body._update_gear(lo)
	t.eq(body._gear.backpack.node.get_child_count(), 1, "pack clips onto the existing harness")
	var full: Node3D = body._gear.armor.node
	t.check(lo.equip("rig", ItemStack.create("rig_jcc_cr2")), "field rig equips")
	lo = Loadout.from_dict(lo.to_dict())
	body._update_gear(lo)
	t.check(full.is_queued_for_deletion(), "adding a rig replaces the front panel")
	var panels := (body._gear.armor.node as Node3D).find_children("*", "MeshInstance3D", true, false)
	t.eq(panels.size(), 1, "one carrier surface under the rig")
	if not panels.is_empty():
		t.check(panels[0].mesh.resource_path.ends_with("armor_jcc_pc3_bare.res"), "bare carrier under the rig")
	lo.unequip("rig")
	body._update_gear(lo)
	t.check(not body._gear.armor.layered, "the carrier gets its pockets back")
	lo.unequip("armor")
	body._update_gear(lo)
	t.eq(body._gear.backpack.node.get_child_count(), 2, "backpack straps return")
	for id in ["helmet_jcc_h7", "helmet_jcc_h7e", "helmet_jcc_h9", "jcc_r4", "jcc_g2"]:
		var slot := "helmet" if id.begins_with("helmet_") else "head"
		t.check(lo.equip(slot, ItemStack.create(id)), id+" equips")
		body._update_helmet(lo)
		t.eq(body._helmet_id, id, id+" is attached")
		t.check(ItemModels.visual_bounds(body._helmet).has_volume(), id+" has worn geometry")
		lo.unequip(slot)
	body._update_helmet(lo)
	t.check(body._helmet == null, "head mount clears")
	body.free()
	survivor.free()

# ------------------------------------------------------------------ roll

func test_roll_is_seeded_and_spreads_across_looks() -> void:
	var a := ScavGear.roll(123, "militia")
	var b := ScavGear.roll(123, "militia")
	t.eq(a, b, "the same seed and look give the same gear")
	t.eq(ScavGear.roll(7, "drunk"), [], "a drunk rolls no gear")
	t.eq(ScavGear.roll(7, "collector"), [], "and neither does the collector")
	var saw_none := false
	var saw_rig := false
	var saw_bag := false
	for s in 400:
		var ids := ScavGear.roll(s, "militia")
		if ids.is_empty():
			saw_none = true
		if ids.has("rig_militia"):
			saw_rig = true
		if ids.has("bag_militia"):
			saw_bag = true
	t.check(saw_none, "some militia wear no gear")
	t.check(saw_rig, "some wear the rig")
	t.check(saw_bag, "and some carry the pack")

# ------------------------------------------------------------------ make

func test_make_fills_a_backpack_deterministically() -> void:
	var saw_full := false
	for s in 20:
		var pack := ScavGear.make(s, "bag_trader")
		if not pack.contents.is_empty():
			saw_full = true
	t.check(saw_full, "some rolled backpacks are filled")
	var a := ScavGear.make(123, "bag_scavenger")
	var b := ScavGear.make(123, "bag_scavenger")
	var ids_a := []
	for e in a.contents.entries:
		ids_a.append([e.stack.id, e.stack.count])
	var ids_b := []
	for e in b.contents.entries:
		ids_b.append([e.stack.id, e.stack.count])
	t.eq(ids_a, ids_b, "the same seed gives the same contents")
	var rig := ScavGear.make(5, "rig_outlaw")
	t.check(rig.contents == null or rig.contents.is_empty(), "a rig is not filled with a pack's contents")

# ------------------------------------------------------------------ save

func test_save_round_trip_keeps_a_filled_backpack() -> void:
	var l := Loadout.new()
	var pack := ScavGear.make(9, "bag_militia")
	t.check(not pack.contents.is_empty(), "the pack starts filled")
	t.check(l.equip("backpack", pack), "the pack is worn")
	var back := Loadout.from_dict(l.to_dict())
	var got: ItemStack = back.slots.get("backpack")
	t.check(got != null and got.id == "bag_militia", "the pack survives the round trip")
	t.check(got != null and got.contents != null and not got.contents.is_empty(), "with its contents intact")

# ------------------------------------------------------------------ in a raid

func test_gear_is_lootable_off_a_scav() -> void:
	var r: Raid = await _raid(41)
	var s := 0
	while s < 100000 and ScavGear.roll(s, ScavModel.kind_for(s)).is_empty():
		s += 1
	t.check(s < 100000, "found a seed (s=%d) whose scav wears gear" % s)
	var e := Scavenger.new()
	e.setup(r, _at(r, 2, 2), "pistol_p9", s)
	r.add_child(e)
	r.scavengers.append(e)
	t.check(not e.gear_stacks.is_empty(), "the scav rolled gear")
	e.die(DamageInfo.ballistic(500.0, 14.0, e.global_position, Vector3.FORWARD, r.player))
	for stack in e.gear_stacks:
		t.check(e.corpse.grid.stacks().has(stack), "%s is on the body" % stack.id)
		t.check(stack.found_in_raid, "%s counts as found in raid" % stack.id)
	var victim: ItemStack = e.gear_stacks[0]
	e.corpse.grid.remove(victim)
	t.check(e._gear_models[victim].visible == false, "the worn model is hidden once it leaves the grid")
	await _done(r)
