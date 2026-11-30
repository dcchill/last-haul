extends RefCounted

var t

func test_footprint_and_rotation() -> void:
	var g := InvGrid.new(5, 3)
	var rifle := ItemStack.create("rifle_rem700") # 5x2
	t.check(g.can_place(rifle, Vector2i(0, 0), false), "5x2 fits unrotated in 5x3")
	t.check(not g.can_place(rifle, Vector2i(1, 0), false), "5x2 overflows when offset")
	t.check(not g.can_place(rifle, Vector2i(0, 0), true), "rotated 2x5 does not fit 3 rows")
	t.check(g.place(rifle, Vector2i(0, 0), false), "place rifle")
	var board := ItemStack.create("elec_board")
	t.check(not g.can_place(board, Vector2i(2, 1), false), "overlap rejected")
	t.check(g.can_place(board, Vector2i(2, 2), false), "free row accepted")
	t.eq(g.entry_at(Vector2i(4, 1)).stack, rifle, "entry_at finds multi-cell item")

func test_auto_rotation_finds_space() -> void:
	var g := InvGrid.new(2, 5)
	var rifle := ItemStack.create("rifle_rem700")
	t.check(g.add_auto(rifle), "5x2 rifle auto-rotates into a 2x5 grid")
	t.check(g.find_entry(rifle).rot, "stored rotated")

func test_stacking_merge_split() -> void:
	var g := InvGrid.new(3, 1)
	t.check(g.add_auto(ItemStack.create("ammo_45", 50)), "add 50")
	t.check(g.add_auto(ItemStack.create("ammo_45", 30)), "add 30 merges and overflows to new cell")
	t.eq(g.count_of("ammo_45"), 80, "total ammo")
	t.eq(g.entries.size(), 2, "60 + 20 = two stacks")
	var first: ItemStack = g.entries[0].stack
	var half := first.split(25)
	t.check(half != null and half.count == 25 and first.count == 35, "split 25 off 60")
	t.check(g.add_auto(half), "split stack merges back")
	t.eq(g.count_of("ammo_45"), 80, "count preserved through split/merge")
	t.eq(g.take("ammo_45", 70), 70, "take 70")
	t.eq(g.count_of("ammo_45"), 10, "10 remain")

func test_non_stackables_do_not_merge() -> void:
	var a := ItemStack.create("elec_scanner")
	var b := ItemStack.create("elec_scanner")
	t.check(not a.can_merge_with(b), "scanner max_stack 1")

func test_bulky_rules() -> void:
	var bag := InvGrid.new(6, 7)
	var crate := ItemStack.create("val_antibiotics")
	t.check(not bag.add_auto(crate), "bulky items never go in carried bags")
	var stash := InvGrid.new(10, 10)
	stash.allow_bulky = true
	t.check(stash.add_auto(crate), "stash accepts bulky")
	var l := Loadout.new()
	t.check(l.add_auto(ItemStack.create("val_centrifuge")), "loadout takes bulky into hands")
	t.check(l.hands != null, "hands occupied")
	t.check(not l.can_store(ItemStack.create("val_antibiotics")), "only one bulky item at a time")

func test_nested_bags() -> void:
	var backpack := ItemStack.create("bag_hiker")
	backpack.contents.add_auto(ItemStack.create("ind_wire"))
	var other := InvGrid.new(6, 6)
	t.check(not other.add_auto(backpack), "filled bag cannot go into another carried grid")
	var stash := InvGrid.new(10, 10)
	stash.allow_bulky = true
	t.check(stash.add_auto(backpack), "filled bag can be stored in the stash")
	t.check(not backpack.contents.add_auto(backpack), "bag cannot contain itself")

func test_weight_and_value() -> void:
	var l := Loadout.new()
	l.equip("backpack", ItemStack.create("bag_hiker"))
	l.add_auto(ItemStack.create("ind_wire"))
	var smg := ItemStack.create("smg_hornet")
	smg.rounds = 25
	smg.ammo_type = "ammo_45"
	l.equip("primary", smg)
	var expected := 1.4 + 3.5 + 2.7 + 25 * 0.015
	t.check(absf(l.total_weight() - expected) < 0.001, "weight includes bag contents and loaded rounds (%.3f vs %.3f)" % [l.total_weight(), expected])
	t.check(l.total_value() > 950 + 280 + 1400, "value includes contents and rounds")

func test_loadout_routing() -> void:
	var l := Loadout.new()
	l.equip("rig", ItemStack.create("rig_chest"))
	l.equip("backpack", ItemStack.create("bag_sling"))
	l.add_auto(ItemStack.create("ammo_45", 20))
	t.eq(l.slots["rig"].contents.count_of("ammo_45"), 20, "ammo routes to the rig first")
	l.add_auto(ItemStack.create("elec_drive"))
	t.eq(l.slots["backpack"].contents.count_of("elec_drive"), 1, "loot routes to the backpack first")
	t.check(l.add_auto(ItemStack.create("pistol_p9")), "pistol auto-equips")
	t.check(l.slots["secondary"] != null and l.slots["primary"] == null, "pistol goes to the sidearm slot")
	t.eq(l.take_item("ammo_45", 15), 15, "take ammo across grids")
	t.eq(l.count_item("ammo_45"), 5, "remaining ammo")

func test_serialization_roundtrip() -> void:
	var l := Loadout.new()
	var bag := ItemStack.create("bag_frame")
	l.equip("backpack", bag)
	l.add_auto(ItemStack.create("elec_scanner"))
	l.add_auto(ItemStack.create("med_kit"))
	var kit: ItemStack = l.find_stack(func(s): return s.id == "med_kit")
	kit.uses = 2
	var rifle := ItemStack.create("rifle_rem700")
	rifle.rounds = 3
	rifle.ammo_type = "ammo_762"
	l.equip("primary", rifle)
	l.equip("hands", ItemStack.create("val_centrifuge"))
	var d: Dictionary = JSON.parse_string(JSON.stringify(l.to_dict()))
	var l2 := Loadout.from_dict(d)
	t.eq(l2.slots["primary"].rounds, 3, "rounds survive save")
	t.eq(l2.slots["primary"].ammo_type, "ammo_762", "ammo type survives save")
	t.eq(l2.slots["backpack"].contents.count_of("elec_scanner"), 1, "bag contents survive save")
	t.eq(l2.find_stack(func(s): return s.id == "med_kit").uses, 2, "medkit uses survive save")
	t.check(l2.hands != null and l2.hands.id == "val_centrifuge", "hands survive save")
	t.check(absf(l2.total_weight() - l.total_weight()) < 0.001, "weight identical after round-trip")

func test_unknown_ids_dropped() -> void:
	var g := InvGrid.from_dict({"w": 3, "h": 3, "entries": [{"item": {"id": "does_not_exist"}, "x": 0, "y": 0}, {"item": {"id": "elec_board"}, "x": 1, "y": 1}]})
	t.eq(g.entries.size(), 1, "unknown items are dropped, known ones kept")

func test_loot_tables_valid() -> void:
	for tid in ItemDB.loot_tables:
		for e in ItemDB.loot_tables[tid].entries:
			t.check(ItemDB.has(e[0]), "loot table %s references known item %s" % [tid, e[0]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var total := 0
	for i in 50:
		total += ItemDB.roll_table("tool_cabinet", rng).size()
	t.check(total >= 50, "tool cabinet rolls at least one item each time")

func test_item_defs_complete() -> void:
	for id in ItemDB.items:
		var d: Dictionary = ItemDB.items[id]
		for k in ["name", "desc", "category", "weight", "value", "rarity"]:
			t.check(d.has(k), "%s has %s" % [id, k])
		if d.has("weapon"):
			t.check(ItemDB.ammo_ids_for_caliber(d.weapon.caliber).size() > 0, "%s has ammo for its caliber" % id)
