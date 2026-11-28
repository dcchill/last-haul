extends RefCounted
## Machines, power, standing water and the pre-raid forecast.

var t

func _world(rooms: Array, climate := {}) -> ThermalWorld:
	var w := ThermalWorld.new()
	var cond := {}
	if not climate.is_empty():
		cond = {"climate": climate, "climate_forced": true}
	w.setup(cond, rooms, true)
	return w

func _climate(base: float) -> Dictionary:
	var c: Dictionary = ThermalDB.neutral_climate().duplicate()
	c.base_c = base
	return c

func _room(kind := "cold", building := "B") -> Dictionary:
	return {"aabb": AABB(Vector3(0, 0, 0), Vector3(8, 3.4, 8)), "kind": kind, "building": building, "ruin": false}

func _machine(type_id: String, w: ThermalWorld, c: PowerCircuit, building := "B") -> ThermalMachine:
	var m := ThermalMachine.new()
	var vols: Array = []
	for v in w.volumes:
		if v.label == building or v.label.begins_with(building + "/"):
			vols.append(v)
	m.configure(type_id, c, w.innermost(Vector3(4, 1, 4)), building, vols)
	m.position = Vector3(4, 2, 4)
	w.add_source(m)
	return m

func _advance(w: ThermalWorld, seconds: int, m: ThermalMachine = null) -> void:
	for i in seconds * 4:
		w.advance(0.25)
		if m != null:
			m.tick(0.25)

func _air(w: ThermalWorld) -> float:
	var s := ThermalSample.new()
	w.sample(Vector3(4, 1, 4), s)
	return s.air_c

func test_refrigeration_needs_power() -> void:
	var w := _world([_room("cold")], _climate(30.0))
	var c := PowerCircuit.new()
	var m := _machine("cold_unit", w, c)
	t.check(not m.running, "no power, no cooling")
	_advance(w, 600)
	var warm := _air(w)
	t.check(warm > 15.0, "the cold room is warm without power (%.1f)" % warm)
	c.set_grid(true)
	t.check(m.running, "restoring the grid starts it")
	_advance(w, 1800, m)
	t.check(_air(w) < 7.0, "the room cools toward its setpoint (%.1f)" % _air(w))
	c.set_grid(false)
	_advance(w, 1800, m)
	t.check(_air(w) > 15.0, "and warms again when power is lost (%.1f)" % _air(w))
	m.free()
	w.free()

func test_server_room_overheats_without_cooling() -> void:
	var w := _world([_room("server")], _climate(20.0))
	var c := PowerCircuit.new()
	c.set_grid(true)
	var m := _machine("server_cooling", w, c)
	_advance(w, 1800, m)
	var cooled := _air(w)
	m.interact(null)
	t.check(not m.running, "shut down")
	_advance(w, 1800, m)
	t.check(_air(w) > cooled + 8.0, "powered racks heat the room (%.1f vs %.1f)" % [_air(w), cooled])
	m.free()
	w.free()

func test_ventilation_changes_how_a_building_holds_heat() -> void:
	var climate := _climate(-10.0)
	climate.interior_offset = 8.0  # the building's mass is warmer than the outside air
	var w := _world([_room("isolation")], climate)
	var c := PowerCircuit.new()
	c.set_grid(true)
	var m := _machine("ventilation", w, c)
	_advance(w, 1800, m)
	var drafty := _air(w)
	m.interact(null)
	_advance(w, 1800, m)
	t.check(_air(w) > drafty + 1.0, "powering down stops pulling in cold air (%.1f vs %.1f)" % [_air(w), drafty])
	m.interact(null)
	m.interact(null)
	t.check(absf(w.volumes[0].leak - float(ThermalDB.volume_profile("room").leak)) < 0.001, "toggling leaves no residual leak")
	m.free()
	w.free()

func test_fuel_runs_out() -> void:
	var w := _world([_room("supply")])
	var c := PowerCircuit.new()
	var gen := _machine("backup_power", w, c)
	var heater := _machine("wall_heater", w, c)
	heater.interact(null)
	t.check(not heater.running, "heater has no power yet")
	gen.interact(null)
	t.check(gen.running and c.is_powered("B"), "backup unit powers its building")
	t.check(not c.is_powered("Other"), "but not other buildings")
	t.check(heater.running, "the heater comes on")
	gen.fuel_s = 1.0
	gen.tick(2.0)
	t.check(not gen.running, "the unit runs dry")
	t.check(not heater.running, "and the heater loses power")
	gen.interact(null)
	t.check(not gen.running, "an empty unit can't restart")
	heater.free()
	gen.free()
	w.free()

func test_yard_generator_feeds_everything() -> void:
	var w := _world([_room("supply")])
	var c := PowerCircuit.new()
	var gen := _machine("yard_generator", w, c, "")
	gen.interact(null)
	t.check(c.is_powered("AnyBuilding"), "yard generator powers the whole campus")
	gen.interact(null)
	t.check(not c.is_powered("AnyBuilding"), "and stops when shut off")
	gen.free()
	w.free()

func test_fire_warms_and_can_be_put_out() -> void:
	var w := _world([], _climate(-10.0))
	var c := PowerCircuit.new()
	var fire := _machine("campfire", w, c, "")
	t.check(fire.running, "a campfire burns without power")
	var s := ThermalSample.new()
	w.sample(Vector3(5, 2, 4), s)
	t.check(s.source_c > 8.0, "it warms the air nearby (%.1f)" % s.source_c)
	fire.interact(null)
	w.sample(Vector3(5, 2, 4), s)
	t.eq(s.source_c, 0.0, "and stops when put out")
	fire.free()
	w.free()

func test_water_soaks_and_chills() -> void:
	var w := _world([], _climate(4.0))
	w.add_water(AABB(Vector3(0, 0, 0), Vector3(4, 0.6, 4)))
	var s := ThermalSample.new()
	w.sample(Vector3(2, 1.0, 2), s)
	t.check(s.immersion > 0.3, "standing in water registers (%.2f)" % s.immersion)
	t.check(not is_nan(s.water_c), "with a water temperature")
	w.sample(Vector3(8, 1.0, 8), s)
	t.eq(s.immersion, 0.0, "dry ground doesn't")
	w.sample(Vector3(2, 5.0, 2), s)
	t.eq(s.immersion, 0.0, "nor a floor above the water")
	var dry := ThermalBody.new()
	var wet := ThermalBody.new()
	var cl := ThermalBody.Clothing.new()
	cl.clo = 1.0
	cl.ventilation = 0.5
	var air := ThermalSample.new()
	air.air_c = 4.0
	var wade := ThermalSample.new()
	wade.air_c = 4.0
	wade.immersion = 0.5
	wade.water_c = 4.0
	for i in 2400:
		dry.step(0.25, air, 150.0, cl)
		wet.step(0.25, wade, 150.0, cl)
	t.check(wet.core_c < dry.core_c - 0.3, "water pulls heat out faster (%.2f vs %.2f)" % [wet.core_c, dry.core_c])
	w.free()

func test_machine_data_is_complete() -> void:
	var cfg: Dictionary = ThermalDB.data().machines
	for k in cfg.rooms:
		t.check(cfg.types.has(cfg.rooms[k].type), "%s room maps to a real machine" % k)

func test_forecast_is_imprecise_but_honest() -> void:
	for id in ThermalDB.climates():
		for n in 8:
			var c := Climate.roll(n * 17 + 1, "day")
			var f := Forecast.build(c)
			t.check(int(f.low_c) <= int(f.high_c), "ordered range")
			t.check(float(f.low_c) <= float(c.base_c) + 2.0 and float(f.high_c) >= float(c.base_c) - 2.0, "%s range covers the climate" % c.id)
			t.check(not f.lines.is_empty(), "has a briefing")
			var joined := " ".join(f.lines)
			t.check(not joined.contains("%.1f" % float(c.base_c)), "doesn't leak the exact value")
		break

func test_forecast_warns_about_kit() -> void:
	var cold: Dictionary = ThermalDB.climates().snowstorm
	var c := {"id": "snowstorm", "name": "Snowstorm", "base_c": -15.0, "swing_c": 2.0, "trend_c_h": -1.0, "wind": 12.0, "humidity": 0.9, "precip": "snow", "precip_rate": float(cold.precip_rate), "interior_offset": 6.0}
	var bare := Loadout.new()
	var warned := Forecast.kit_warnings(Forecast.build(c), bare)
	t.check(warned.size() >= 2, "an undressed player gets warnings (%d)" % warned.size())
	var dressed := Loadout.new()
	dressed.equip("base", ItemStack.create("cloth_thermal"))
	dressed.equip("outer", ItemStack.create("cloth_parka"))
	dressed.equip("head", ItemStack.create("cloth_beanie"))
	dressed.equip("gloves", ItemStack.create("cloth_gloves"))
	var left := Forecast.kit_warnings(Forecast.build(c), dressed)
	t.check(left.size() < warned.size(), "proper clothing clears them (%d left)" % left.size())
	var hot := {"id": "heatwave", "name": "Heatwave", "base_c": 36.0, "swing_c": 4.0, "trend_c_h": 0.2, "wind": 1.0, "humidity": 0.3, "precip": "", "precip_rate": 0.0, "interior_offset": -3.0}
	var overdressed := Forecast.kit_warnings(Forecast.build(hot), dressed)
	var said_heavy := false
	for w in overdressed:
		said_heavy = said_heavy or String(w.text).contains("heavily")
	t.check(said_heavy, "a parka in a heatwave is called out")

func test_real_raid_places_machines() -> void:
	Profile.new_profile()
	var cond := Raid.roll_conditions(3, [])
	cond["climate_forced"] = true
	var r := Raid.new()
	r.headless_test = true
	r.setup(cond)
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	t.check(r.machines != null, "a real-climate raid has machines")
	var kinds := {}
	for m in r.machines.machines:
		kinds[m.type_id] = true
		t.check(m.get_prompt(r.player) != "", "%s has a prompt" % m.type_id)
	for k in ["cold_unit", "server_cooling", "yard_generator", "campfire"]:
		t.check(kinds.has(k), "the map has a %s" % k)
	r.player.loadout.add_auto(ItemStack.create("ind_fuse"))
	r.zone.switchgear.interact(r.player)
	t.check(r.machines.circuit.grid_on, "restoring the switchgear powers the grid")
	var cold_running := false
	for m in r.machines.machines:
		if m.type_id == "cold_unit":
			cold_running = cold_running or m.running
	t.check(cold_running, "so hospital refrigeration starts")
	# Passive adaptations reach the real player's body.
	Profile.infection.severity = 60.0
	r.player.helix.setup([{"family": "cold_adaptation", "cap": 3}])
	r.player.thermal.simulate(0.25)
	t.check(r.player.thermal.body.cold_tolerance_c > 1.0, "a slotted passive changes the player's body")
	t.check(r.player.thermal.body.baseline_c > 37.0, "and the infection stage raises baseline temperature")
	# Every debug control runs against a live raid.
	var dbg := ThermalDebug.new()
	dbg.world = r.thermal
	dbg.raid = r
	r.add_child(dbg)
	dbg._body(-1.0)
	dbg._body(0.0)
	t.eq(r.player.thermal.body.core_c, 37.0, "debug sets body temperature")
	dbg._moisture(1.0)
	dbg._moisture(0.0)
	dbg._infection(10.0)
	dbg._insulate(0.5)
	t.eq(r.player.thermal.clo_bonus, 0.5, "debug changes insulation")
	dbg._insulate(-0.5)
	if r.player.weapons.stack != null:
		var before: float = r.player.weapons.stack.temp_c
		dbg._weapon(20.0)
		t.eq(r.player.weapons.stack.temp_c, before + 20.0, "debug changes weapon temperature")
		dbg._weapon(-20.0)
		dbg._jam()
		t.check(r.player.weapons.stack.jam != "", "debug forces a malfunction")
		dbg._clean()
		t.eq(r.player.weapons.stack.jam, "", "debug clears it")
	dbg._grid()
	dbg._grid()
	dbg._machines(true)
	dbg._machines(false)
	dbg._panel.visible = true
	dbg._t = 0.0
	dbg._process(0.1)
	t.check(dbg._info.text.contains("Net"), "the panel shows exchange rates")
	r.queue_free()
	await t.get_tree().process_frame
