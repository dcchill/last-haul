extends RefCounted
## The quality-bar scenarios, each run through the real simulation rather than scripted.

var t

func _env(air: float, wind := 0.0, humidity := 0.5) -> ThermalSample:
	var e := ThermalSample.new()
	e.air_c = air
	e.wind = wind
	e.humidity = humidity
	return e

func _worn(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		out.append(ItemStack.create(id))
	return out

func _run(b: ThermalBody, e: ThermalSample, worn: Array, watts: float, seconds: int) -> void:
	var cl := ThermalBody.Clothing.new()
	for i in seconds * 4:
		ThermalBody.combine(worn, cl)
		b.step(0.25, e, watts, cl)

func test_underdressed_in_freezing_raid_declines() -> void:
	var b := ThermalBody.new()
	_run(b, _env(-15.0, 7.0), _worn(["cloth_issue_shirt"]), 180.0, 1500)
	t.check(b.core_c < 35.0, "reaches hypothermia (%.1f)" % b.core_c)
	t.check(b.effect("speed") < 1.0 and b.effect("sway") > 1.0, "with real penalties")
	var dressed := ThermalBody.new()
	_run(dressed, _env(-15.0, 7.0), _worn(["cloth_thermal", "cloth_parka", "cloth_beanie", "cloth_gloves"]), 180.0, 1500)
	t.check(dressed.core_c > b.core_c + 1.0, "proper clothing changes the outcome (%.1f vs %.1f)" % [dressed.core_c, b.core_c])

func test_neglected_rifle_fails_more_than_prepared() -> void:
	var neglected := ItemStack.create("smg_hornet")
	neglected.temp_c = -25.0
	neglected.fouling = 0.8
	neglected.moisture = 0.7
	var prepared := ItemStack.create("smg_hornet")
	prepared.temp_c = -25.0
	Reliability.apply_maintenance("clean", prepared)
	Reliability.apply_maintenance("lube_cold", prepared)
	var pa := Reliability.chance(prepared)
	var na := Reliability.chance(neglected)
	t.check(na > pa * 2.0, "neglect makes stoppages far likelier (%.4f vs %.4f)" % [na, pa])

func test_warm_building_recovers_a_cold_player() -> void:
	var b := ThermalBody.new()
	b.core_c = 34.5
	_run(b, _env(21.0), _worn(["cloth_issue_shirt", "cloth_issue_jacket"]), 110.0, 1200)
	t.check(b.core_c > 36.3, "warms back up indoors (%.1f)" % b.core_c)

func test_wet_clothing_loses_more_heat() -> void:
	var dry_set := _worn(["cloth_fleece"])
	var wet_set := _worn(["cloth_fleece"])
	wet_set[0].moisture = 1.0
	var dry := ThermalBody.new()
	var wet := ThermalBody.new()
	_run(dry, _env(-3.0, 3.0), dry_set, 150.0, 1200)
	_run(wet, _env(-3.0, 3.0), wet_set, 150.0, 1200)
	t.check(wet.core_c < dry.core_c - 0.3, "soaked clothing is colder (%.2f vs %.2f)" % [wet.core_c, dry.core_c])

func test_insulated_case_protects_medicine_through_a_heatwave() -> void:
	var bare := ItemStack.create("bio_samples")
	var boxed := ItemStack.create("bio_samples")
	var c := ItemStack.create("case_cooler")
	bare.temp_c = 6.0
	boxed.temp_c = 6.0
	c.temp_c = 6.0
	c.contents.add_auto(boxed)
	for i in 1200:
		ItemThermal.step_stack(bare, 38.0, 0.0, 0.0, 1.0)
		ItemThermal.step_case(c, 38.0, 0.0, 0.0, 1.0)
	t.check(boxed.potency > bare.potency + 0.05, "case keeps it potent (%.2f vs %.2f)" % [boxed.potency, bare.potency])

func test_machinery_alters_an_encounter() -> void:
	# A generator warms a freezing yard, which brings a freezing Runner back up to speed.
	var c: Dictionary = ThermalDB.neutral_climate().duplicate()
	c.base_c = -18.0
	var w := ThermalWorld.new()
	w.setup({"climate": c, "climate_forced": true}, [], true)
	var power := PowerCircuit.new()
	var gen := ThermalMachine.new()
	gen.configure("yard_generator", power, null, "", [])
	gen.position = Vector3(0, 1, 0)
	w.add_source(gen)
	var s := ThermalSample.new()
	var cold := InfectedThermal.new()
	cold.setup("runner")
	for i in 600:
		w.sample(Vector3(1, 1, 0), s)
		cold.step(1.0, s.effective_c(), 0.0)
	var frozen := cold.speed_mult
	t.check(frozen < 0.95, "the cold slows it (%.2f)" % frozen)
	t.eq(cold.wanted_direction(), 1, "and it wants warmth")
	t.eq(w.find_refuge(Vector3(10, 0, 0), 30.0, true, 4.0), Vector3.INF, "with the generator off there's nowhere to go")
	gen.interact(null)
	t.check(w.find_refuge(Vector3(10, 0, 0), 30.0, true, 4.0) != Vector3.INF, "starting it creates a place infected will walk to")
	for i in 600:
		w.sample(Vector3(1, 1, 0), s)
		cold.step(1.0, s.effective_c(), 0.0)
	t.check(cold.speed_mult > frozen, "and it recovers beside it (%.2f vs %.2f)" % [cold.speed_mult, frozen])
	gen.free()
	w.free()

func test_adaptations_change_the_same_exposure() -> void:
	var cold := _env(-14.0, 4.0)
	var worn := _worn(["cloth_issue_shirt", "cloth_issue_jacket"])
	var plain := ThermalBody.new()
	var adapted := ThermalBody.new()
	var fx: Dictionary = HelixDB.tier_def("cold_adaptation", 3).effects
	adapted.dissipation_mult = float(fx.body_dissipation_mult)
	adapted.cold_tolerance_c = float(fx.cold_tolerance_c)
	_run(plain, cold, worn, 170.0, 900)
	_run(adapted, cold, worn, 170.0, 900)
	t.check(adapted.effect("speed") > plain.effect("speed"), "same raid, different consequences (%.2f vs %.2f)" % [adapted.effect("speed"), plain.effect("speed")])

func test_simulation_ignores_frame_rate() -> void:
	var c := Climate.roll(7, "day")
	var results: Array = []
	for frame in [1.0 / 30.0, 1.0 / 144.0]:
		var w := ThermalWorld.new()
		w.setup({"climate": c, "climate_forced": true}, [], true)
		var b := ThermalBody.new()
		var cl := ThermalBody.Clothing.new()
		cl.clo = 0.8
		cl.ventilation = 0.6
		var s := ThermalSample.new()
		w.ticked.connect(func(dt):
			w.sample(Vector3.ZERO, s)
			b.step(dt, s, 200.0, cl))
		var time := 0.0
		while time < 300.0:
			w._physics_process(frame)
			time += frame
		results.append([b.core_c, w.sim_time])
		w.free()
	t.check(absf(float(results[0][1]) - float(results[1][1])) <= 0.25, "same simulated time")
	t.check(absf(float(results[0][0]) - float(results[1][0])) < 0.01, "same body temperature (%.4f vs %.4f)" % [results[0][0], results[1][0]])

func test_climate_is_deterministic() -> void:
	t.eq(JSON.stringify(Climate.roll(12, "dusk")), JSON.stringify(Climate.roll(12, "dusk")), "a raid number always rolls the same weather")

func test_population_scale_performance() -> void:
	# Roughly the whole map: many volumes, a few dozen sources and 69 infected.
	var rooms: Array = []
	for i in 400:
		rooms.append({"aabb": AABB(Vector3((i % 20) * 14.0, 0, int(i / 20.0) * 14.0), Vector3(12, 3.4, 12)), "kind": "office", "building": "B%d" % (i % 30), "ruin": false})
	var w := ThermalWorld.new()
	w.setup({"climate": Climate.roll(5, "day"), "climate_forced": true}, rooms, true)
	var sources: Array = []
	for i in 40:
		var so := ThermalSource.new()
		so.position = Vector3(i * 7.0, 1, i * 5.0)
		w.add_source(so)
		sources.append(so)
	var agents: Array = []
	for i in 69:
		var h := InfectedThermal.new()
		h.setup(["runner", "stalker", "brute"][i % 3])
		agents.append(h)
	var s := ThermalSample.new()
	var body := ThermalBody.new()
	var cl := ThermalBody.Clothing.new()
	var ticks := 400
	var start := Time.get_ticks_usec()
	for k in ticks:
		w.advance(0.25)
		w.sample(Vector3(50, 1, 50), s)
		body.step(0.25, s, 200.0, cl)
		# A quarter of the infected update on each tick.
		for i in range(k % 4, agents.size(), 4):
			w.sample(Vector3(i * 3.0, 1, i * 2.0), s)
			agents[i].step(1.0, s.effective_c(), 0.2)
	var avg := float(Time.get_ticks_usec() - start) / ticks
	print("thermal tick at population scale: %.0f us" % avg)
	# Target is 500 us. The guard is looser so a busy machine does not fail the suite.
	t.check(avg < 1000.0, "average thermal tick stays near the 0.5 ms target (%.0f us)" % avg)
	for so in sources:
		so.free()
	w.free()
