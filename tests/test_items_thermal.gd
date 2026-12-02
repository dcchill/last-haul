extends RefCounted
## Item temperature sensitivity, thermal containers and their persistence.

var t

func _env(air: float) -> ThermalSample:
	var e := ThermalSample.new()
	e.air_c = air
	return e

func _soak(c: ItemStack, target: float, seconds: int) -> void:
	for i in seconds:
		ItemThermal.step_case(c, target, 0.0, 0.0, 1.0)

func test_every_class_reference_exists() -> void:
	var classes: Dictionary = ItemThermal.cfg().classes
	for id in ItemThermal.cfg().by_id:
		var k := String(ItemThermal.cfg().by_id[id])
		t.check(k == "" or classes.has(k), "%s maps to a real class" % id)
		t.check(ItemDB.has(id), "%s is a real item" % id)

func test_insulated_case_protects_medicine() -> void:
	var bare := ItemStack.create("bio_samples")
	bare.temp_c = 6.0
	var boxed := ItemStack.create("bio_samples")
	boxed.temp_c = 6.0
	var c := ItemStack.create("case_med")
	c.temp_c = 6.0
	t.check(c.contents.add_auto(boxed), "medicine fits the case")
	for i in 900:
		ItemThermal.step_stack(bare, 35.0, 0.0, 0.0, 1.0)
		ItemThermal.step_case(c, 35.0, 0.0, 0.0, 1.0)
	t.check(boxed.temp_c < bare.temp_c - 5.0, "case slows heating (%.1f vs %.1f)" % [boxed.temp_c, bare.temp_c])
	t.check(boxed.potency > bare.potency, "and preserves potency (%.3f vs %.3f)" % [boxed.potency, bare.potency])

func test_case_is_not_magic() -> void:
	var c := ItemStack.create("case_med")
	c.temp_c = 5.0
	_soak(c, 35.0, 40000)
	t.check(c.temp_c > 30.0, "a passive case eventually reaches ambient (%.1f)" % c.temp_c)

func test_better_cases_insulate_more() -> void:
	var cheap := ItemStack.create("case_improvised")
	var good := ItemStack.create("case_med")
	cheap.temp_c = 5.0
	good.temp_c = 5.0
	_soak(cheap, 35.0, 1200)
	_soak(good, 35.0, 1200)
	t.check(good.temp_c < cheap.temp_c, "medical case beats the improvised box")

func test_cooler_needs_charge() -> void:
	var c := ItemStack.create("case_cooler")
	c.temp_c = 25.0
	_soak(c, 35.0, 600)
	t.check(c.temp_c < 8.0, "powered cooler reaches its setpoint (%.1f)" % c.temp_c)
	c.battery = 0.0
	var cold := c.temp_c
	_soak(c, 35.0, 6000)
	t.check(c.temp_c > cold + 3.0, "without charge it warms up")
	Reliability.settle_between_raids(c)
	t.eq(c.battery, 1.0, "it recharges at the settlement")

func test_everything_returns_to_normal_after_a_raid() -> void:
	var bag := ItemStack.create("bag_hiker")
	var gun := ItemStack.create("pistol_p9")
	gun.temp_c = -20.0
	gun.moisture = 0.9
	gun.jam = "fire"
	bag.contents.add_auto(gun)
	Reliability.settle_between_raids(bag)
	t.eq(gun.temp_c, float(Reliability.cfg().hub_c), "packed items come back to room temperature")
	t.eq(gun.moisture, 0.0, "and dry")
	t.eq(gun.jam, "", "and unjammed")

func test_filled_case_nests_and_survives_save() -> void:
	var c := ItemStack.create("case_med")
	var med := ItemStack.create("bio_samples")
	med.potency = 0.8
	c.contents.add_auto(med)
	var bag := ItemStack.create("bag_hiker")
	t.check(bag.contents.add_auto(c), "a filled thermal case fits in a carried bag")
	var filled := ItemStack.create("bag_sling")
	filled.contents.add_auto(ItemStack.create("med_bandage"))
	t.check(bag.contents.accepts(filled), "a filled ordinary bag can nest inside a carried bag now")
	t.check(not c.contents.accepts(ItemStack.create("case_improvised")), "cases don't nest in cases")
	var back := ItemStack.from_dict(JSON.parse_string(JSON.stringify(bag.to_dict())))
	t.eq(back.contents.entries.size(), 1, "case survives a save inside the bag")
	var c2: ItemStack = back.contents.entries[0].stack
	t.eq(c2.contents.entries.size(), 1, "with its contents")
	t.check(absf(c2.contents.entries[0].stack.potency - 0.8) < 0.01, "and their condition")
	t.check(not c2.contents.accepts(ItemStack.create("case_improvised")), "the nesting rule survives loading")

func test_loadout_reaches_items_in_cases() -> void:
	var l := Loadout.new()
	l.equip("backpack", ItemStack.create("bag_hiker"))
	var c := ItemStack.create("case_med")
	c.contents.add_auto(ItemStack.create("med_bandage", 2))
	l.slots.backpack.contents.add_auto(c)
	t.eq(l.count_item("med_bandage"), 2, "counts items in a carried case")
	t.check(l.find_stack(func(s): return s.id == "med_bandage") != null, "quick-use finds them")
	t.eq(l.take_item("med_bandage", 1), 1, "and can take them")
	t.eq(l.grid_title(c.contents), ItemDB.display_name("case_med"), "UI names the case")

func test_hand_carried_crate_is_exposed() -> void:
	var l := Loadout.new()
	var crate := ItemStack.create("val_antibiotics")
	crate.temp_c = 5.0
	t.check(l.equip("hands", crate), "crate is carried in both hands")
	var e := _env(35.0)
	for i in 900:
		ItemThermal.step_carried(l, e, 1.0)
	t.check(crate.temp_c > 25.0, "a hand-carried cold-chain crate warms up (%.1f)" % crate.temp_c)
	t.check(crate.potency < 1.0, "and degrades")
	t.check(crate.total_value() < ItemStack.create("val_antibiotics").total_value(), "which lowers its value")

func test_water_freezes_and_thaws() -> void:
	var w := ItemStack.create("drink_water")
	w.temp_c = -5.0
	t.check(ItemThermal.blocked(w) != "", "frozen water can't be drunk")
	t.check(w.potency == 1.0, "freezing doesn't destroy it")
	w.temp_c = 3.0
	t.eq(ItemThermal.blocked(w), "", "thawed water is fine")

func test_thermos_holds_heat() -> void:
	var th := ItemStack.create("drink_thermos")
	var bottle := ItemStack.create("drink_water")
	th.temp_c = 60.0
	bottle.temp_c = 60.0
	for i in 1800:
		ItemThermal.step_stack(th, -10.0, 0.0, 0.0, 1.0)
		ItemThermal.step_stack(bottle, -10.0, 0.0, 0.0, 1.0)
	t.check(th.temp_c > bottle.temp_c + 15.0, "thermos stays hot (%.1f vs %.1f)" % [th.temp_c, bottle.temp_c])

func test_potency_has_a_floor() -> void:
	var s := ItemStack.create("bio_samples")
	s.temp_c = 60.0
	for i in 200:
		ItemThermal.step_stack(s, 60.0, 0.0, 0.0, 600.0)
	t.check(s.potency >= float(ItemThermal.class_of("bio_samples").floor) - 0.001, "abuse stops at the floor")
	t.check(s.total_value() > 0, "and the item keeps some value")
	t.check(s.total_value() < ItemStack.create("bio_samples").total_value(), "but less than a pristine one")

func test_weak_treatment_does_less() -> void:
	var d: Dictionary = ItemDB.get_def("treat_suppressant").treatment
	var half := ItemThermal.scaled_treatment(d, 0.5)
	t.check(absf(float(half.suppression) - float(d.suppression) * 0.5) < 0.01, "half-potency dose")
	t.eq(float(d.suppression), 40.0, "definitions aren't mutated")

func test_cold_ammo_and_batteries() -> void:
	t.eq(ItemThermal.ammo_mult("ammo_762x39", 15.0), 1.0, "ammo is fine at room temperature")
	t.check(ItemThermal.ammo_mult("ammo_762x39", -35.0) > 1.3, "cold primers are less reliable")
	t.check(ItemThermal.battery_capacity(-25.0) < 0.7, "cold batteries lose capacity")
	t.eq(ItemThermal.battery_capacity(10.0), 1.0, "and recover when warm")
	var gun := ItemStack.create("rifle_ak47")
	var spare := ItemStack.create("maint_battery")
	spare.temp_c = -25.0
	Reliability.apply_maintenance("battery", gun, spare)
	t.check(gun.battery < 0.75, "a frozen spare delivers less")

func test_stack_merge_and_split_keep_state() -> void:
	var a := ItemStack.create("ammo_762x39", 10)
	var b := ItemStack.create("ammo_762x39", 10)
	a.temp_c = 0.0
	b.temp_c = 20.0
	a.merge_from(b)
	t.check(absf(a.temp_c - 10.0) < 0.01, "merged temperature is the weighted average")
	var part := a.split(5)
	t.check(absf(part.temp_c - 10.0) < 0.01, "a split keeps it")

func test_pockets_warmer_than_pack() -> void:
	var l := Loadout.new()
	l.equip("backpack", ItemStack.create("bag_hiker"))
	var inner := ItemStack.create("drink_water")
	var outer := ItemStack.create("drink_water")
	inner.temp_c = 10.0
	outer.temp_c = 10.0
	l.pockets.add_auto(inner)
	l.slots.backpack.contents.add_auto(outer)
	var e := _env(-20.0)
	for i in 900:
		ItemThermal.step_carried(l, e, 1.0)
	t.check(inner.temp_c > outer.temp_c + 3.0, "body heat keeps pockets warmer (%.1f vs %.1f)" % [inner.temp_c, outer.temp_c])
