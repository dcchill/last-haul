extends RefCounted
## Infection physiology, passive thermal adaptations and infected temperature behavior.

var t

const PASSIVE := ["cold_adaptation", "thermal_regulation", "metabolic_surge"]

func _env(air: float, wind := 0.0) -> ThermalSample:
	var e := ThermalSample.new()
	e.air_c = air
	e.wind = wind
	e.humidity = 0.5
	return e

func _clothes(clo: float) -> ThermalBody.Clothing:
	var c := ThermalBody.Clothing.new()
	c.clo = clo
	c.ventilation = 0.7
	return c

## Applies one family's tier to a body the way the player does.
func _body_with(fid: String, tier: int) -> ThermalBody:
	var b := ThermalBody.new()
	if fid == "":
		return b
	var fx: Array = [HelixDB.expressed("thermal_regulation",1,"Heat Resistance").effects if fid=="heat_dissipation" else HelixDB.tier_def(fid,1).effects]
	b.metabolic_mult = HelixEffects.combine(fx, "body_metabolic_mult")
	b.dissipation_mult = HelixEffects.combine(fx, "body_dissipation_mult")
	b.sweat_mult = HelixEffects.combine(fx, "body_sweat_mult")
	b.regulation_mult = HelixEffects.combine(fx, "body_regulation_mult")
	b.cold_tolerance_c = HelixEffects.combine(fx, "cold_tolerance_c")
	b.heat_tolerance_c = HelixEffects.combine(fx, "heat_tolerance_c")
	return b

func _run(b: ThermalBody, e: ThermalSample, cl: ThermalBody.Clothing, watts: float, seconds: int) -> void:
	for i in seconds * 4:
		b.step(0.25, e, watts, cl)

func _controller(fid: String, severity: float, suppression := 0.0) -> HelixController:
	Profile.new_profile()
	Profile.infection.severity = severity
	Profile.infection.suppression = suppression
	var hx := HelixController.new()
	Profile.adaptations = [fid]
	Profile.genome.passives = [fid]
	hx.setup(HelixProgression.empty_loadout())
	return hx

func test_data_and_descriptions() -> void:
	HelixDB.override({})
	t.check(HelixDB.validate().is_empty(), "helix.json validates: %s" % str(HelixDB.validate()))
	for fid in PASSIVE:
		t.check(HelixDB.is_passive(fid), "%s is passive" % fid)
		var d := HelixDB.tier_def(fid,1)
		t.eq(d.cost,0.0,"no active cost")
		t.check(not HelixEffects.describe(d.effects).is_empty(),fid+" describes passive modifiers")
	var text := HelixEffects.summary({"cold_tolerance_c": 1.5})
	t.check(text.contains("+1.5"), "temperature shifts keep their decimal (%s)" % text)

func test_stages_raise_body_load() -> void:
	var s := Infection.new_state()
	s.severity = 5.0
	t.eq(Infection.mod(s, "baseline_c_add"), 0.0, "latent infection doesn't change body temperature")
	var last := 0.0
	for sev in [30.0, 60.0, 80.0, 95.0]:
		s.severity = sev
		var v := Infection.mod(s, "baseline_c_add")
		t.check(v > last, "fever rises with stage (%.2f at %d)" % [v, int(sev)])
		last = v
	t.check(Infection.mod(s, "metabolic_mult") > 1.0, "critical infection runs hot")
	t.check(Infection.mod(s, "dissipation_mult") < 1.0, "and sheds heat poorly")

func test_passive_needs_tier_and_no_suppression() -> void:
	var hx := _controller("cold_adaptation", 10.0)
	t.eq(hx.mod("cold_tolerance_c"), 0.0, "dormant below tier I")
	Profile.infection.severity = 30.0
	hx.refresh_passive()
	t.check(hx.mod("cold_tolerance_c") > 0.0, "works at tier I without activation")
	var t1 := hx.mod("cold_tolerance_c")
	Profile.infection.severity = 80.0
	hx.refresh_passive()
	t.check(hx.mod("cold_tolerance_c") == t1, "single research tier remains stable")
	Profile.infection.suppression = 60.0
	hx.refresh_passive()
	t.eq(hx.mod("cold_tolerance_c"), 0.0, "suppression turns it off")
	Profile.infection.suppression = 0.0
	hx.refresh_passive()
	t.check(hx.mod("cold_tolerance_c") == t1, "and it returns when suppression fades")
	hx.free()

func test_passive_cannot_be_activated() -> void:
	var hx := _controller("metabolic_surge", 60.0)
	var before: float = Profile.infection.severity
	t.check(hx.request(0) != "", "the key doesn't activate a passive")
	t.eq(float(Profile.infection.severity), before, "and charges no infection")
	t.check(not hx.any_active(), "nothing is running")
	t.eq(hx.cost_for(0), 0.0, "cost reads zero")
	t.check(hx.status(0).empty,"passive does not occupy an active slot")
	hx.free()

func test_cold_adaptation_trades_heat_safety() -> void:
	var plain := _body_with("", 0)
	var adapted := _body_with("cold_adaptation", 3)
	var e := _env(-18.0, 4.0)
	var cl := _clothes(0.6)
	_run(plain, e, cl, 150.0, 1200)
	_run(adapted, e, cl, 150.0, 1200)
	t.check(adapted.core_c > plain.core_c + 0.3, "stays warmer in the cold (%.2f vs %.2f)" % [adapted.core_c, plain.core_c])
	var plain2 := _body_with("", 0)
	var adapted2 := _body_with("cold_adaptation", 3)
	var hot := _env(36.0)
	_run(plain2, hot, cl, 500.0, 900)
	_run(adapted2, hot, cl, 500.0, 900)
	t.check(adapted2.heat_level() > plain2.heat_level(), "and suffers more under heat (%.2f vs %.2f)" % [adapted2.heat_level(), plain2.heat_level()])

func test_heat_dissipation_trades_cold_safety() -> void:
	var cl := _clothes(0.5)
	var plain := _body_with("", 0)
	var adapted := _body_with("heat_dissipation", 3)
	var hot := _env(38.0)
	_run(plain, hot, cl, 500.0, 900)
	_run(adapted, hot, cl, 500.0, 900)
	t.check(adapted.heat_level() < plain.heat_level(), "copes with heat (%.2f vs %.2f)" % [adapted.heat_level(), plain.heat_level()])
	var plain2 := _body_with("", 0)
	var adapted2 := _body_with("heat_dissipation", 3)
	var cold := _env(-6.0, 1.0)
	_run(plain2, cold, cl, 150.0, 600)
	_run(adapted2, cold, cl, 150.0, 600)
	t.check(plain2.cold_level() < 1.0, "the comparison isn't saturated (%.2f)" % plain2.cold_level())
	t.check(adapted2.cold_level() > plain2.cold_level(), "and is punished by cold (%.2f vs %.2f)" % [adapted2.cold_level(), plain2.cold_level()])

func test_metabolic_surge_warms_and_overheats() -> void:
	var cl := _clothes(0.6)
	var plain := _body_with("", 0)
	var surge := _body_with("metabolic_surge", 3)
	var cold := _env(-12.0, 2.0)
	_run(plain, cold, cl, 180.0, 1200)
	_run(surge, cold, cl, 180.0, 1200)
	t.check(surge.core_c > plain.core_c, "runs warmer in the cold (%.2f vs %.2f)" % [surge.core_c, plain.core_c])
	var plain2 := _body_with("", 0)
	var surge2 := _body_with("metabolic_surge", 3)
	var hot := _env(34.0)
	_run(plain2, hot, cl, 500.0, 900)
	_run(surge2, hot, cl, 500.0, 900)
	t.check(surge2.core_c > plain2.core_c, "and overheats sooner (%.2f vs %.2f)" % [surge2.core_c, plain2.core_c])

func test_regulation_holds_temperature() -> void:
	var cl := _clothes(0.4)
	var plain := _body_with("", 0)
	var reg := _body_with("thermal_regulation", 3)
	var cold := _env(-8.0, 2.0)
	_run(plain, cold, cl, 150.0, 900)
	_run(reg, cold, cl, 150.0, 900)
	t.check(absf(reg.core_c - 37.0) < absf(plain.core_c - 37.0), "stays nearer normal (%.2f vs %.2f)" % [reg.core_c, plain.core_c])

func test_infected_are_neutral_in_mild_air() -> void:
	for kind in ["runner", "stalker", "brute"]:
		var h := InfectedThermal.new()
		h.setup(kind)
		for i in 600:
			h.step(1.0, 15.0, 1.0)
		t.eq(h.speed_mult, 1.0, "%s runs at full speed in mild air" % kind)
		t.eq(h.sense_mult, 1.0, "%s senses are unaffected" % kind)
		t.eq(h.wanted_direction(), 0, "%s has no reason to move" % kind)

func test_infected_archetypes_differ() -> void:
	var runner := InfectedThermal.new()
	var stalker := InfectedThermal.new()
	var brute := InfectedThermal.new()
	runner.setup("runner")
	stalker.setup("stalker")
	brute.setup("brute")
	for i in 900:
		runner.step(1.0, -20.0, 0.0)
		stalker.step(1.0, -20.0, 0.0)
		brute.step(1.0, -20.0, 0.0)
	t.check(runner.speed_mult < stalker.speed_mult, "runners suffer more in the cold than stalkers")
	t.eq(runner.wanted_direction(), 1, "a freezing runner looks for warmth")
	var hot_brute := InfectedThermal.new()
	hot_brute.setup("brute")
	for i in 900:
		hot_brute.step(1.0, 38.0, 1.0)
	t.check(hot_brute.speed_mult < 0.8, "a brute chasing through a heatwave overheats (%.2f)" % hot_brute.speed_mult)
	t.eq(hot_brute.wanted_direction(), -1, "and wants to cool down")

func test_find_refuge_prefers_warm_room() -> void:
	var w := ThermalWorld.new()
	w.setup({}, [], true)
	var room := ThermalVolume.new(AABB(Vector3(10, 0, 0), Vector3(6, 3, 6)), "room", "warm")
	room.air_c = w.state.ambient_c + 12.0
	w.add_volume(room)
	var spot := w.find_refuge(Vector3.ZERO, 30.0, true, 4.0)
	t.check(spot != Vector3.INF and room.aabb.grow(0.5).has_point(spot), "finds the warm room")
	t.eq(w.find_refuge(Vector3.ZERO, 30.0, false, 4.0), Vector3.INF, "no cold spot here")
	t.eq(w.find_refuge(Vector3(200, 0, 200), 30.0, true, 4.0), Vector3.INF, "nothing in range")
	w.free()
