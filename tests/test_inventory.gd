extends RefCounted

var t

func test_quick_transfer_limits() -> void:
	var src := InvGrid.new(4, 2)
	var dst := InvGrid.new(1, 1)
	var ammo := ItemStack.create("ammo_45", 19)
	src.place(ammo, Vector2i(3, 1), true)
	dst.add_auto(ItemStack.create("ammo_45", 57))
	t.check(src.transfer_to(ammo, dst), "a partial merge counts as a transfer")
	t.eq([dst.count_of(ammo.id), ammo.count], [60, 16], "only what fits moves")
	t.check(not src.transfer_to(ammo, dst), "full destination rejects another move")
	t.eq(src.find_entry(ammo), {"stack":ammo, "pos":Vector2i(3, 1), "rot":true}, "remainder keeps its original cells")
	t.check(not dst.split_half(dst.stacks()[0]) and dst.count_of(ammo.id) == 60, "split in a full grid loses nothing")
	t.check(src.split_half(ammo) and src.entries.size() == 2 and ammo.count == 8, "split leaves two separate stacks")
	dst.clear()
	dst.max_weight = 0.01
	t.check(not src.transfer_to(ammo, dst) and src.count_of(ammo.id) == 16, "cargo weight limit leaves source intact")

func test_quick_equipment_and_range() -> void:
	var panel := InventoryPanel.new()
	t.add_child(panel)
	var kit := Loadout.new()
	var vest := ItemStack.create("armor_soft")
	kit.equip("backpack", ItemStack.create("bag_frame"))
	var bag: InvGrid = kit.slots.backpack.contents
	bag.add_auto(vest)
	panel.setup(kit, "raid")
	var view: GridView = panel._views.filter(func(v): return v is GridView and v.grid == bag)[0]
	var slot: SlotView = panel._views.filter(func(v): return v is SlotView and v.slot == "armor")[0]
	panel.quick_move(vest, view)
	t.check(kit.slots.armor == vest and not bag.contains(vest), "quick click equips without external storage")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.shift_pressed = true
	click.pressed = true
	slot._gui_input(click)
	t.check(kit.slots.armor == null and bag.contains(vest), "Shift-click on equipment stows it")
	var storage := InvGrid.new(8, 8)
	panel.set_other(storage, "Locker")
	view = panel._views.filter(func(v): return v is GridView and v.grid == bag)[0]
	panel.valid_target = func(): return false
	panel.quick_move(vest, view)
	t.check(bag.contains(vest) and storage.is_empty(), "lost reach prevents quick transfers")
	panel.queue_free()

func test_nested_storage_tabs() -> void:
	var panel := InventoryPanel.new()
	t.add_child(panel)
	var stash := InvGrid.new(8, 60)
	var pack := ItemStack.create("bag_frame")
	var box := ItemStack.create("case_weapon")
	var bandage := ItemStack.create("med_bandage")
	pack.contents.add_auto(box)
	stash.add_auto(pack)
	panel.setup(Loadout.new(), "raid")
	panel.set_other(stash, "Storage")
	t.check(not panel._pages.has(pack.contents), "filled pack starts closed")
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	var scroll := panel._right.get_parent() as ScrollContainer
	scroll.scroll_vertical = 150
	t.eq(scroll.scroll_vertical, 150, "storage scrolls before opening")
	for item in [pack, box]:
		for view in panel._views:
			if view is GridView and view.grid.contains(item):
				panel._menu_stack = item
				panel._menu_view = view
				panel._on_menu(InventoryPanel.M_OPEN)
				break
		t.check(panel._storage_target() == item.contents, "Open selects the new tab")
		await t.get_tree().process_frame
		await t.get_tree().process_frame
	t.check(panel._storage_target() == box.contents, "selection survives refresh")
	var tabs := panel._right.get_parent().get_parent() as TabContainer
	t.eq(tabs.get_tab_count(), 3, "storage, pack and case have separate tabs")
	t.check(not panel._right.is_visible_in_tree(), "parent grid hidden while browsing case")
	t.check(panel.loadout.pockets.add_auto(bandage), "bandage starts in pockets")
	for view in panel._views:
		if view is GridView and view.grid == panel.loadout.pockets:
			panel.quick_move(bandage, view)
	t.check(box.contents.contains(bandage), "quick move targets selected case")
	panel._take_all()
	t.check(panel.loadout.holds(bandage) and stash.contains(pack), "take all only empties selected case")
	tabs.current_tab = 0
	t.check(panel._storage_target() == stash, "select original storage")
	await t.get_tree().process_frame
	t.eq(panel._right.get_parent().scroll_vertical, 150, "storage keeps scroll position")
	tabs.current_tab = 2
	panel._close_tab(box, "other")
	t.check(panel._storage_target() == pack.contents, "closing case returns to pack")
	stash.remove(pack)
	await t.get_tree().process_frame
	t.check(panel._storage_target() == stash, "removed pack no longer accessible")
	panel.queue_free()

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
	t.check(other.add_auto(backpack), "a filled bag can go into another carried grid")
	t.check(not backpack.contents.add_auto(backpack), "bag cannot contain itself")
	var outer := ItemStack.create("bag_hiker")
	var inner := ItemStack.create("bag_sling")
	outer.contents.add_auto(inner)
	t.check(not inner.contents.accepts(outer), "a bag cannot go inside a bag it is already in")
	other.remove(backpack)
	var stash := InvGrid.new(10, 10)
	stash.allow_bulky = true
	t.check(stash.add_auto(backpack), "filled bag can be stored in the stash")
	var l := Loadout.new()
	l.equip("backpack", ItemStack.create("bag_hiker"))
	var mid := ItemStack.create("bag_sling")
	l.slots.backpack.contents.add_auto(mid)
	var item := ItemStack.create("med_bandage")
	mid.contents.add_auto(item)
	t.check(l.holds(item), "an item inside a nested bag is held")
	t.check(l.remove_stack(item), "and can be removed from the nested bag")
	t.check(not l.holds(item), "and is then gone")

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
	var plain_rng := RandomNumberGenerator.new()
	var lucky_rng := RandomNumberGenerator.new()
	var unlucky_rng := RandomNumberGenerator.new()
	plain_rng.seed = 171
	lucky_rng.seed = 171
	unlucky_rng.seed = 171
	var rare_counts := [0, 0, 0]
	for i in 3000:
		for s: ItemStack in ItemDB.roll_table("safe_valuables", plain_rng):
			if s.id == "val_shard": rare_counts[0] += 1
		for s: ItemStack in ItemDB.roll_table("safe_valuables", lucky_rng, 5.0):
			if s.id == "val_shard": rare_counts[1] += 1
		for s: ItemStack in ItemDB.roll_table("safe_valuables", unlucky_rng, 1.0 / 3.0):
			if s.id == "val_shard": rare_counts[2] += 1
	t.check(rare_counts[1] > rare_counts[0] * 2, "fivefold rare weight increases rare loot frequency: %s" % str(rare_counts))
	t.check(rare_counts[2] < rare_counts[0] * 0.6, "one-third rare weight decreases rare loot frequency: %s" % str(rare_counts))

func test_salvage_catalog() -> void:
	var placed := {}
	var counts := {}
	for table in ItemDB.loot_tables.values():
		for entry in table.entries:
			var id := String(entry[0])
			if not id.begins_with("salvage_"):
				continue
			var d := ItemDB.get_def(id)
			t.check(entry[1] > 0 and entry[2] == 1 and entry[3] == 1, id + " rolls singly")
			if table.has("grid"):
				t.check(d.w <= table.grid[0] and d.h <= table.grid[1], id + " fits container")
			placed[id] = true
	for id in ItemDB.items:
		if not id.begins_with("salvage_"):
			continue
		var d := ItemDB.get_def(id)
		t.check(placed.has(id), id + " is in the loot pool")
		t.check(ItemDB.sell_price(id) > 0 and d.weight > 0, id + " has price and weight")
		t.check(ResourceLoader.exists(ItemModels.LOOT + id + ".res"), id + " has world mesh")
		t.check(ItemIcons.small(id) != null and ItemIcons.large(id) != null, id + " has icons")
		counts[d.rarity] = counts.get(d.rarity, 0) + 1
	t.check(counts == {"common":100, "uncommon":85, "rare":60, "exceptional":40, "legendary":15},
		"salvage rarity distribution")

func test_item_defs_complete() -> void:
	for id in ItemDB.items:
		var d: Dictionary = ItemDB.items[id]
		for k in ["name", "desc", "category", "weight", "value", "rarity"]:
			t.check(d.has(k), "%s has %s" % [id, k])
		if d.has("weapon"):
			t.check(ItemDB.ammo_ids_for_caliber(d.weapon.caliber).size() > 0, "%s has ammo for its caliber" % id)

func test_rifle_ammo_variants() -> void:
	var cases := [
		{"weapon": "rifle_ak47", "caliber": "762x39", "standard": "ammo_762x39", "ap": "ammo_762x39_ap", "sp": "ammo_762x39_sp"},
		{"weapon": "rifle_m4_carbine", "caliber": "556", "standard": "ammo_556_nato", "ap": "ammo_556_nato_ap", "sp": "ammo_556_nato_sp"},
	]
	for c in cases:
		var ids := ItemDB.ammo_ids_for_caliber(c.caliber)
		t.eq(ids.size(), 3, "%s has standard, AP, and soft-point ammo" % c.weapon)
		t.eq(ids[0], c.standard, "%s keeps standard ammo as its default" % c.weapon)
		var base: Dictionary = ItemDB.ammo(c.standard)
		var ap: Dictionary = ItemDB.ammo(c.ap)
		var sp: Dictionary = ItemDB.ammo(c.sp)
		t.check(ap.damage < base.damage and ap.pen > base.pen, "%s AP trades damage for penetration" % c.weapon)
		t.check(sp.damage > base.damage and sp.pen < base.pen, "%s soft point trades penetration for damage" % c.weapon)
		for variant in [ap, sp]:
			t.eq(variant.velocity, base.velocity, "%s keeps baseline velocity" % c.weapon)
			t.eq(variant.falloff, base.falloff, "%s keeps baseline falloff" % c.weapon)
		for id in [c.ap, c.sp]:
			t.eq(ItemDB.get_def(id).icon, c.standard, "%s reuses the standard ammo icon" % id)
			t.check(ItemDB.loot_tables.weapon_crate.entries.any(func(e): return e[0] == id), "%s appears in weapon-crate loot" % id)
		t.eq(ItemStack.create(c.weapon).ammo_type, c.standard, "%s starts loaded with standard ammo" % c.weapon)
	for c in cases:
		var player := Player.new()
		player.loadout = Loadout.new()
		player.character = CharacterProgression.new()
		for id in ItemDB.ammo_ids_for_caliber(c.caliber):
			player.loadout.add_auto(ItemStack.create(id, 30))
		var weapon := ItemStack.create(c.weapon)
		var weapons := PlayerWeapons.new()
		weapons.player = player
		weapons.stack = weapon
		weapons.wdef = ItemDB.weapon(c.weapon)
		weapons._cycle_ammo()
		t.eq(weapons.pending_ammo, c.ap, "%s cycles to carried AP ammo" % c.weapon)
		weapons.start_reload()
		t.eq(weapon.ammo_type, c.ap, "%s reload selects AP ammo" % c.weapon)
		weapons.state = "idle"
		weapons.pending_ammo = c.sp
		weapons.start_reload()
		t.eq(weapon.ammo_type, c.sp, "%s reload selects soft-point ammo" % c.weapon)
		weapons.free()
		player.free()
