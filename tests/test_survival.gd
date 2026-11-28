extends RefCounted
## Player survival: body heat balance, clothing, moisture, hunger and thirst.

var t

func _env(air: float, wind := 0.0, humidity := 0.5) -> ThermalSample:
	var e := ThermalSample.new()
	e.air_c = air
	e.wind = wind
	e.humidity = humidity
	return e

func _worn(ids: Array) -> Array:
	var out := []
	for id in ids:
		out.append(ItemStack.create(id))
	return out

func _clo(worn: Array) -> ThermalBody.Clothing:
	var c := ThermalBody.Clothing.new()
	ThermalBody.combine(worn, c)
	return c

## Core temperature after `minutes` at constant activity.
func _run(air: float, worn: Array, watts: float, minutes: float, wind := 0.0, humidity := 0.5) -> float:
	var b := ThermalBody.new()
	var e := _env(air, wind, humidity)
	var c := _clo(worn)
	for i in int(minutes * 60.0 * 4.0):
		b.step(0.25, e, watts, c)
	return b.core_c

const BASIC := ["cloth_issue_shirt", "cloth_issue_jacket"]
const WINTER := ["cloth_thermal", "cloth_parka", "cloth_beanie", "cloth_gloves"]

func test_temperate_day_is_stable() -> void:
	for w in [90.0, 250.0]:
		var c := _run(20.0, _worn(BASIC), w, 20.0)
		t.check(c > 36.0 and c < 38.0, "basic clothes hold normal temp at %d W (%.2f)" % [int(w), c])
	# Stamina limits sprinting to about 8 s at a time, so model sprint-walk intervals.
	var b := ThermalBody.new()
	var e := _env(20.0)
	var cl := _clo(_worn(BASIC))
	var peak := 0.0
	for i in 20 * 60 * 4:
		b.step(0.25, e, 650.0 if i % 128 < 32 else 250.0, cl)
		peak = maxf(peak, b.core_c)
	t.check(peak < 38.0, "sprint-walk intervals stay out of overheating on a mild day (peak %.2f)" % peak)

func test_cold_underdressed_declines_progressively() -> void:
	var w := _worn(BASIC)
	var at5 := _run(-12.0, w, 250.0, 5.0, 5.0)
	var at15 := _run(-12.0, w, 250.0, 15.0, 5.0)
	t.check(at5 < 37.0, "cooling after 5 min (%.2f)" % at5)
	t.check(at15 < at5 - 0.5, "keeps falling (%.2f)" % at15)
	t.check(at15 < 35.0, "hypothermic within a raid (%.2f)" % at15)

func test_winter_kit_protects() -> void:
	var bare := _run(-12.0, _worn(BASIC), 250.0, 20.0, 5.0)
	var kit := _run(-12.0, _worn(WINTER), 250.0, 20.0, 5.0)
	t.check(kit > bare + 2.0, "insulation matters (%.2f vs %.2f)" % [kit, bare])
	t.check(kit > 36.0, "proper kit stays normal walking in frost (%.2f)" % kit)

func test_insulation_overheats_under_exertion() -> void:
	var light := _run(30.0, _worn(["cloth_vent_shirt"]), 650.0, 8.0)
	var parka := _run(30.0, _worn(WINTER), 650.0, 8.0)
	t.check(parka > light + 0.5, "a parka overheats a sprinter (%.2f vs %.2f)" % [parka, light])

func test_sealed_suit_is_dangerous() -> void:
	var open := _run(28.0, _worn(["cloth_vent_shirt"]), 400.0, 15.0, 0.0, 0.6)
	var suit := _run(28.0, _worn(["cloth_issue_shirt", "cloth_hazmat"]), 400.0, 15.0, 0.0, 0.6)
	t.check(suit > 38.5 and suit > open + 1.0, "no ventilation means heat buildup (%.2f vs %.2f)" % [suit, open])

func test_wet_clothing_loses_heat_faster() -> void:
	var dry := _worn(["cloth_thermal", "cloth_fleece"])
	var wet := _worn(["cloth_thermal", "cloth_fleece"])
	for s in wet:
		s.moisture = 1.0
	t.check(_clo(wet).clo < _clo(dry).clo * 0.5, "soaked clothes lose most insulation")
	var d := _run(0.0, dry, 150.0, 15.0, 3.0)
	var w := _run(0.0, wet, 150.0, 15.0, 3.0)
	t.check(w < d - 0.5, "wet body cools faster (%.2f vs %.2f)" % [w, d])

func test_rain_shell_keeps_layers_dry() -> void:
	var shelled := _worn(["cloth_rainshell", "cloth_thermal"])
	var open := _worn(["cloth_fleece", "cloth_thermal"])
	for i in 60:
		ThermalBody.wet_layers(shelled, 0.02)
		ThermalBody.wet_layers(open, 0.02)
	t.check(shelled[1].moisture < open[1].moisture * 0.3, "a shell protects the base layer (%.2f vs %.2f)" % [shelled[1].moisture, open[1].moisture])

func test_drying_depends_on_conditions() -> void:
	var a := _worn(["cloth_fleece"])
	var b := _worn(["cloth_fleece"])
	a[0].moisture = 0.8
	b[0].moisture = 0.8
	var warm := _env(26.0, 1.0, 0.3)
	var damp := _env(3.0, 0.0, 0.95)
	for i in 240:
		ThermalBody.dry_layers(a, warm, 0.25)
		ThermalBody.dry_layers(b, damp, 0.25)
	t.check(a[0].moisture < b[0].moisture - 0.05, "warm dry air dries faster")
	t.check(b[0].moisture > 0.5, "a cold damp room barely dries you")
	t.check(a[0].moisture > 0.0, "drying is gradual, not instant")

func test_recovery_in_warm_room() -> void:
	var b := ThermalBody.new()
	b.core_c = 33.5
	var c := _clo(_worn(BASIC))
	var e := _env(24.0)
	for i in 10 * 60 * 4:
		b.step(0.25, e, 90.0, c)
	t.check(b.core_c > 36.0, "warm room brings you back (%.2f)" % b.core_c)
	var fast := ThermalBody.new()
	fast.core_c = 33.5
	fast.step(0.25, e, 90.0, c)
	t.check(fast.core_c < 33.6, "but not instantly")

func test_effects_scale_progressively() -> void:
	var b := ThermalBody.new()
	var prev := 1.01
	for temp in [37.0, 35.5, 34.0, 32.0, 30.0]:
		b.core_c = temp
		var m := b.effect("speed")
		t.check(m < prev, "speed falls smoothly at %.1f" % temp)
		prev = m
	b.core_c = 37.0
	t.eq(b.effect("speed"), 1.0, "no penalty at normal temperature")
	t.eq(b.lethal_dps(), 0.0, "no damage at normal temperature")
	b.core_c = 29.0
	t.check(b.lethal_dps() > 0.0, "critical cold is lethal")

func test_condition_bands() -> void:
	var b := ThermalBody.new()
	for pair in [[40.5, "Critical heatstroke"], [39.5, "Severe overheating"], [38.5, "Overheating"], [37.0, "Normal"], [35.5, "Chilled"], [34.0, "Hypothermia"], [31.0, "Severe hypothermia"], [29.0, "Critical hypothermia"]]:
		b.core_c = pair[0]
		t.eq(b.condition().name, pair[1], "band at %.1f" % pair[0])

func test_needs_never_kill_and_persist() -> void:
	Profile.new_profile()
	Profile.energy = 12.0
	Profile.hydration = 7.0
	var restored := Profile.to_dict()
	Profile.new_profile()
	Profile.from_dict(restored)
	t.check(absf(Profile.energy - 12.0) < 0.2 and absf(Profile.hydration - 7.0) < 0.2, "needs survive a save")
	Profile.energy = 0.0
	Profile.hydration = 0.0
	Profile.free_rest()
	t.check(Profile.energy >= 60.0 and Profile.hydration >= 60.0, "free settlement ration")
	Profile.new_profile()

func test_food_applies() -> void:
	Profile.new_profile()
	Profile.energy = 20.0
	Profile.hydration = 20.0
	Consumables.apply(ItemDB.get_def("food_ration"))
	t.check(Profile.energy > 55.0, "ration feeds")
	Consumables.apply(ItemDB.get_def("drink_water"))
	t.check(Profile.hydration > 50.0, "water hydrates")
	var b := ThermalBody.new()
	b.core_c = 34.0
	Consumables.apply(ItemDB.get_def("drink_thermos"), b)
	t.check(b.core_c > 34.5, "hot broth warms the core")
	Profile.new_profile()

func test_clothing_slots_and_save_migration() -> void:
	Profile.new_profile()
	t.check(Profile.loadout.get_slot("base") != null and Profile.loadout.get_slot("outer") != null, "new characters are dressed")
	var l := Loadout.new()
	t.check(l.slot_accepts("outer", ItemStack.create("cloth_parka")), "parka fits outerwear")
	t.check(not l.slot_accepts("base", ItemStack.create("cloth_parka")), "but not the base layer")
	var wet := ItemStack.create("cloth_fleece")
	wet.moisture = 0.6
	t.check(absf(ItemStack.from_dict(wet.to_dict()).moisture - 0.6) < 0.02, "garment moisture persists")
	var old := Profile.to_dict()
	old.version = 2
	old.loadout.erase("base")
	old.loadout.erase("outer")
	Profile.from_dict(old)
	t.check(Profile.loadout.get_slot("base") != null, "v2 saves receive basic clothing")
	Profile.new_profile()
