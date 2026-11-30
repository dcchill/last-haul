extends RefCounted
## Weapon temperature, reliability, lubricant, maintenance and the stoppage flow.

var t

func _gun(id: String, temp: float, fouling: float, lube: String, level: float, moisture := 0.0) -> ItemStack:
	var s := ItemStack.create(id)
	s.temp_c = temp
	s.fouling = fouling
	s.lube = lube
	s.lube_level = level
	s.moisture = moisture
	return s

func _failures(s: ItemStack, shots: int, seed_: int) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var n := 0
	for i in shots:
		if Reliability.roll(s, r) != "":
			n += 1
	return n

func test_every_weapon_has_a_profile() -> void:
	for id in ItemDB.items:
		if ItemDB.items[id].has("weapon"):
			t.check(not ThermalDB.weapon_profile(id).is_empty(), "%s has a reliability profile" % id)

func test_room_temperature_is_reliable() -> void:
	for id in ThermalDB.reliability().weapons:
		var s := ItemStack.create(id)
		s.temp_c = 20.0
		t.check(Reliability.chance(s) < 0.005, "%s is reliable in ordinary conditions (%.4f)" % [id, Reliability.chance(s)])

func test_cold_hurts_neglected_rifle() -> void:
	var neglected := _gun("smg_hornet", -20.0, 0.8, "general", 0.1)
	var prepared := _gun("smg_hornet", -20.0, 0.0, "cold", 1.0)
	var warm := _gun("smg_hornet", 15.0, 0.8, "general", 0.1)
	t.check(Reliability.chance(neglected) > Reliability.chance(warm) * 3.0, "cold makes a neglected rifle worse")
	t.check(Reliability.chance(neglected) > Reliability.chance(prepared) * 8.0, "preparation matters (%.4f vs %.4f)" % [Reliability.chance(neglected), Reliability.chance(prepared)])
	var bad := _failures(neglected, 2000, 11)
	var good := _failures(prepared, 2000, 11)
	t.check(bad > good * 5, "and shows up in actual stoppages (%d vs %d)" % [bad, good])

func test_cold_lube_beats_general_lube() -> void:
	var general := _gun("smg_hornet", -20.0, 0.1, "general", 1.0)
	var cold := _gun("smg_hornet", -20.0, 0.1, "cold", 1.0)
	t.check(Reliability.chance(cold) < Reliability.chance(general) * 0.4, "arctic lube works in deep cold")

func test_weapons_differ() -> void:
	var ak := _gun("rifle_ak47", -25.0, 0.3, "general", 0.6)
	var smg := _gun("smg_hornet", -25.0, 0.3, "general", 0.6)
	var bolt := _gun("rifle_rem700", -25.0, 0.3, "general", 0.6)
	t.check(Reliability.chance(ak) < Reliability.chance(smg), "a long-stroke AK shrugs off cold better than a blowback SMG")
	t.check(Reliability.chance(bolt) < Reliability.chance(ak), "a bolt action is simplest of all")

func test_wet_and_frozen() -> void:
	var dry := _gun("smg_hornet", -15.0, 0.1, "general", 0.8)
	var wet := _gun("smg_hornet", -15.0, 0.1, "general", 0.8, 0.9)
	t.check(Reliability.chance(wet) > Reliability.chance(dry) * 1.5, "water in a freezing action is dangerous")

func test_sustained_fire_heats() -> void:
	var a := ItemStack.create("rifle_ak47")
	var smg := ItemStack.create("smg_hornet")
	var t0 := a.temp_c
	for i in 90:
		Reliability.on_shot(a)
		Reliability.on_shot(smg)
	t.check(a.temp_c > t0 + 30.0, "firing heats the barrel (%.0f)" % a.temp_c)
	t.check(smg.temp_c < a.temp_c, "pistol-calibre fire heats a gun more slowly")
	var e := ThermalSample.new()
	e.air_c = 10.0
	var hot := a.temp_c
	Reliability.step_weapon(a, e, 60.0, true)
	t.check(a.temp_c < hot and a.temp_c > 10.0, "and it cools gradually")

func test_overheating_hurts_only_at_extremes() -> void:
	var normal := _gun("smg_hornet", 90.0, 0.1, "general", 0.8)
	var cooked := _gun("smg_hornet", 330.0, 0.1, "general", 0.8)
	t.check(Reliability.chance(normal) < 0.005, "an ordinary firefight's heat has no penalty")
	t.check(Reliability.chance(cooked) > 0.02, "a cooked barrel does")
	t.check(Reliability.heat_spread(cooked) > 0.0 and Reliability.heat_spread(normal) == 0.0, "extreme heat opens the group")

func test_weapon_tracks_environment_slowly() -> void:
	var s := ItemStack.create("rifle_ak47")
	s.temp_c = 20.0
	var e := ThermalSample.new()
	e.air_c = -15.0
	Reliability.step_weapon(s, e, 1.0, true)
	t.check(s.temp_c > 19.0, "a doorway doesn't flash-freeze a rifle")
	for i in 1800:
		Reliability.step_weapon(s, e, 1.0, true)
	t.check(s.temp_c < -5.0, "but half an hour outside chills it")

func test_manual_actions_only_misfire() -> void:
	var s := _gun("shotgun_farmhand", -40.0, 0.5, "general", 0.1)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in 200:
		t.check(Reliability.pick_stoppage(s, r) in ["fire", "frozen"], "manual action stoppage")

func test_maintenance() -> void:
	var s := _gun("smg_hornet", -20.0, 0.9, "general", 0.1, 0.7)
	s.jam = "feed"
	Reliability.apply_maintenance("clean", s)
	t.eq(s.fouling, 0.0, "cleaning removes fouling")
	t.eq(s.jam, "", "and clears a stoppage")
	t.check(s.moisture < 0.7, "and dries the action")
	Reliability.apply_maintenance("lube_cold", s)
	t.eq(s.lube, "cold", "arctic lube applied")
	t.eq(s.lube_level, 1.0, "full lubrication")
	Reliability.apply_maintenance("desiccant", s)
	t.eq(s.moisture, 0.0, "desiccant dries")
	Reliability.apply_maintenance("warm", s)
	t.check(s.temp_c > 5.0, "warming pouch thaws")

func test_optic_and_battery() -> void:
	var s := ItemStack.create("rifle_ak47")
	s.temp_c = 10.0
	t.check(Reliability.optic_on(s, true), "works when warm")
	s.temp_c = -30.0
	t.check(not Reliability.optic_on(s, true), "dies in deep cold")
	s.temp_c = -21.0
	t.check(not Reliability.optic_on(s, false), "needs real warmth to recover")
	s.temp_c = -10.0
	s.battery = 0.2
	t.check(not Reliability.optic_on(s, true), "a weak battery quits sooner")
	Reliability.apply_maintenance("battery", s)
	t.check(Reliability.optic_on(s, true), "a fresh one fixes it")

func test_state_persists() -> void:
	var s := _gun("rifle_ak47", -7.5, 0.42, "cold", 0.63, 0.3)
	s.jam = "extract"
	s.battery = 0.5
	var r := ItemStack.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.check(absf(r.temp_c + 7.5) < 0.11, "temperature")
	t.check(absf(r.fouling - 0.42) < 0.002, "fouling")
	t.eq(r.lube, "cold", "lube type")
	t.check(absf(r.lube_level - 0.63) < 0.002, "lube level")
	t.eq(r.jam, "extract", "stoppage")
	t.check(absf(r.battery - 0.5) < 0.002, "battery")

func test_stoppage_flow_in_raid() -> void:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(1, []))
	Engine.get_main_loop().root.add_child(r)
	if not r.started:
		await r.ready_to_play
	var w: PlayerWeapons = r.player.weapons
	w.state = "idle"
	w._fire_cd = 0.0
	w._semi_ready = true
	w.stack.lube_level = 1.0
	w.stack.fouling = 0.0
	var loaded := w.stack.rounds
	w.force_malfunction("extract")
	t.eq(w.stack.jam, "extract", "weapon is jammed")
	w._fire_cd = 0.0
	w._semi_ready = true
	w._try_fire()
	t.eq(w.stack.rounds, loaded, "a jammed weapon doesn't fire")
	w.start_reload()
	t.eq(w.state, "clearing", "reload key clears the stoppage first")
	w.state_t = 99.0
	w._handle_states(0.0)
	t.eq(w.state, "idle", "back to ready")
	t.eq(w.stack.jam, "", "stoppage cleared")
	t.eq(w.stack.rounds, loaded - 1, "extraction failure costs the stuck round")
	w.force_malfunction("feed")
	w._set_weapon(w.slot)
	t.eq(w.stack.jam, "feed", "a stoppage survives a weapon swap")
	w.stack.jam = ""
	r.queue_free()
	await Engine.get_main_loop().process_frame
	Profile.new_profile()
