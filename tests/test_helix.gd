extends RefCounted
## HELIX infection and adaptation system: data, thresholds, progression, loadout,
## activation rules, every family at every tier, drawbacks and critical infection.

var t

const ALL := ["overdrive", "hyperawareness", "reinforcement", "recovery"]

# ------------------------------------------------------------------ data and model

func test_data_is_valid() -> void:
	HelixDB.override({})
	var errs := HelixDB.validate()
	t.check(errs.is_empty(), "helix.json validates: %s" % str(errs))
	for fid in ALL:
		t.check(HelixDB.has_family(fid), "family %s defined" % fid)
		t.eq(HelixDB.tier_count(fid), 3, "%s has three tiers" % fid)
		for tier in [1, 2, 3]:
			var d := HelixDB.tier_def(fid, tier)
			t.check(not HelixEffects.describe(d.effects, float(d.duration)).is_empty(), "%s tier %d has describable effects" % [fid, tier])
	t.eq(HelixDB.tier_cost(1), 3.0, "tier I costs 3%")
	t.eq(HelixDB.tier_cost(2), 7.0, "tier II costs 7%")
	t.eq(HelixDB.tier_cost(3), 12.0, "tier III costs 12%")

func test_every_family_has_a_drawback_per_tier() -> void:
	for fid in ALL:
		for tier in [1, 2, 3]:
			var d := HelixDB.tier_def(fid, tier)
			var bad := 0
			for l in HelixEffects.describe(d.effects):
				if not l.good:
					bad += 1
			bad += d.get("after", {}).get("effects", {}).size()
			t.check(bad > 0 or float(d.activity) > 0.0, "%s tier %d carries a drawback beyond its infection cost" % [fid, tier])
		# Higher tiers cost more and leave a longer or equal after-effect.
		var a2 := float(HelixDB.tier_def(fid, 2).get("after", {}).get("duration", 0))
		var a3 := float(HelixDB.tier_def(fid, 3).get("after", {}).get("duration", 0))
		t.check(a3 >= a2, "%s tier III after-effect at least as long as tier II" % fid)

func test_tier_thresholds() -> void:
	var cases := [[0.0, 0], [24.9, 0], [25.0, 1], [49.9, 1], [50.0, 2], [74.9, 2], [75.0, 3], [89.9, 3], [90.0, 3], [100.0, 3]]
	for c in cases:
		t.eq(HelixDB.tier_for_level(c[0]), c[1], "tier at %.1f%%" % c[0])
	var s := Infection.new_state()
	s.severity = 89.9
	t.check(not Infection.is_critical(s), "89.9% is not critical")
	s.severity = 90.0
	t.check(Infection.is_critical(s), "90% is critical")
	t.eq(Infection.stage_name(s), "Critical", "critical stage name")

func test_thresholds_are_configurable() -> void:
	var d: Dictionary = HelixDB.data().duplicate(true)
	d.tiers[0].min = 10
	d.tiers[1].min = 20
	d.tiers[2].min = 30
	d.critical_min = 40
	HelixDB.override(d)
	t.eq(HelixDB.tier_for_level(15.0), 1, "custom tier I threshold")
	t.eq(HelixDB.tier_for_level(35.0), 3, "custom tier III threshold")
	var s := Infection.new_state()
	s.severity = 41.0
	t.check(Infection.is_critical(s), "custom critical threshold")
	HelixDB.override({})
	t.eq(HelixDB.tier_for_level(15.0), 0, "defaults restored")

func test_cooldowns_halve_per_tier() -> void:
	HelixDB.override({})
	for fid in ALL:
		var raw: Array = HelixDB.family(fid).tiers
		for i in raw.size():
			t.eq(float(HelixDB.tier_def(fid, i + 1).cooldown), float(raw[i].cooldown) / pow(2.0, i),
				"%s tier %d cooldown" % [fid, i + 1])

func test_effects_combine() -> void:
	var fx := [{"speed_mult": 1.2, "carry_bonus": 10, "hear_range": 16}, {"speed_mult": 0.9, "carry_bonus": 5, "hear_range": 26}]
	t.check(is_equal_approx(HelixEffects.combine(fx, "speed_mult"), 1.08), "multipliers multiply")
	t.eq(HelixEffects.combine(fx, "carry_bonus"), 15.0, "additive bonuses add")
	t.eq(HelixEffects.combine(fx, "hear_range"), 26.0, "ranges take the largest")
	t.eq(HelixEffects.combine([], "damage_taken_mult"), 1.0, "neutral when nothing runs")
	var lines := HelixEffects.describe({"speed_mult": 1.12, "sprint_drain_mult": 1.35})
	t.check(lines[0].good and lines[0].text.contains("+12%"), "benefit described first with its number")
	t.check(not lines[1].good and lines[1].text.contains("+35%"), "drawback described with its number")

func test_infection_raise_and_critical_vulnerability() -> void:
	var s := Infection.new_state()
	s.severity = 50.0
	t.eq(Infection.raise(s, 7.0), 7.0, "normal spike adds the listed cost")
	s.severity = 92.0
	var added := Infection.raise(s, 5.0)
	t.check(is_equal_approx(added, 6.5), "critical spikes hit 30%% harder (%.2f)" % added)
	s.severity = 98.0
	t.eq(Infection.raise(s, 12.0), 2.0, "level is capped at 100 and the true amount is reported")
	var e0 := Infection.new_state()
	e0.severity = 60.0
	var e1 := e0.duplicate()
	e1.severity = 95.0
	Infection.expose(e0, 8.0)
	Infection.expose(e1, 8.0)
	t.check(e1.severity - 95.0 > e0.severity - 60.0, "critical infection is more vulnerable to exposure")

func test_treatment_suppresses_and_critical_resists() -> void:
	var a := Infection.new_state()
	a.severity = 60.0
	var b := a.duplicate()
	b.severity = 95.0
	var virex: Dictionary = ItemDB.get_def("treat_suppressant").treatment
	Infection.apply_treatment(a, virex)
	Infection.apply_treatment(b, virex)
	t.check(a.severity < 60.0, "suppressant lowers the infection level")
	t.check(60.0 - a.severity > 95.0 - b.severity, "suppression is harder while critical")
	t.check(a.suppression > b.suppression, "critical infection resists suppression gain")
	var c := Infection.new_state()
	c.severity = 20.0
	Infection.apply_treatment(c, ItemDB.get_def("treat_catalyst").treatment)
	t.check(Infection.tier(c) >= 1, "HX-2 catalyst can deliberately push HELIX into Tier I")

# ------------------------------------------------------------------ progression

func _meet_requirements(fid: String) -> void:
	var u: Dictionary = HelixDB.family(fid).unlock
	if u.has("discovery"):
		Profile.add_discovery(u.discovery)
	for k in u.get("kills", {}):
		Profile.stats.kills[k] = int(u.kills[k])
	for item_id in u.get("items", {}):
		var need := int(u.items[item_id])
		while Profile.stash.count_of(item_id) < need:
			Profile.stash.add_auto(ItemStack.create(item_id, need - Profile.stash.count_of(item_id)))
	Profile.infection.potential = 100.0
	Profile.currency = 10000

func test_unlock_every_family() -> void:
	Profile.new_profile()
	for fid in ALL:
		t.check(Profile.establish_adaptation(fid) != "", "%s blocked on a fresh profile" % fid)
		t.check(not HelixProgression.requirements(fid, Profile).is_empty(), "%s lists its requirements" % fid)
	var sev0: float = Profile.infection.severity
	for fid in ALL:
		_meet_requirements(fid)
		var why := Profile.establish_adaptation(fid)
		t.eq(why, "", "%s established once requirements are met" % fid)
		for item_id in HelixDB.family(fid).unlock.get("items", {}):
			t.eq(Profile.stash.count_of(item_id), 0, "%s consumed %s" % [fid, item_id])
	t.check(Profile.infection.severity > sev0, "biolab procedures raise HELIX")
	t.eq(Profile.establish_adaptation("overdrive"), "Already established.", "no double establish")
	t.eq(Profile.equipped_adaptations().size(), HelixDB.slots(), "new adaptations fill free slots")

func test_kill_objective_gates_overdrive() -> void:
	Profile.new_profile()
	Profile.stash.add_auto(ItemStack.create("bio_adrenal"))
	Profile.infection.potential = 100.0
	Profile.stats.kills = {"runner": 2}
	t.check(Profile.establish_adaptation("overdrive").begins_with("Needs field study"), "runner field study required")
	Profile.apply_raid_result({"outcome": "extracted", "kills": {"runner": 1}, "value_found": 0})
	t.eq(Profile.establish_adaptation("overdrive"), "", "career kills from raids complete the objective")

func test_equip_rules() -> void:
	Profile.new_profile()
	t.eq(Profile.helix_loadout.size(), HelixDB.slots(), "loadout has one entry per slot")
	t.check(Profile.equip_adaptation(0, "overdrive") != "", "can't equip an adaptation you don't have")
	Profile.adaptations = ["overdrive", "recovery", "reinforcement"]
	t.eq(Profile.equip_adaptation(0, "overdrive"), "", "equip slot 1")
	t.eq(Profile.equip_adaptation(1, "recovery"), "", "equip slot 2")
	t.eq(Profile.equip_adaptation(1, "overdrive"), "", "moving an equipped family swaps slots")
	t.eq(Profile.helix_loadout[0].family, "recovery", "swapped into slot 1")
	t.eq(Profile.helix_loadout[1].family, "overdrive", "swapped into slot 2")
	t.check(Profile.equip_adaptation(5, "reinforcement") != "", "no slot beyond the limit")
	Profile.set_adaptation_cap(0, 9)
	t.eq(int(Profile.helix_loadout[0].cap), 3, "tier cap clamped")
	Profile.equip_adaptation(0, "")
	t.eq(Profile.equipped_adaptations(), ["overdrive"], "unequip")

func test_legacy_save_migrates() -> void:
	Profile.new_profile()
	var d := Profile.to_dict()
	d.version = 1
	d.adaptations = ["sensory"]
	d.erase("helix_loadout")
	Profile.from_dict(d)
	t.eq(Profile.adaptations, ["hyperawareness"], "v1 sensory adaptation becomes Hyperawareness")
	t.eq(Profile.helix_loadout[0].family, "hyperawareness", "migrated adaptation is equipped")
	var d2 := Profile.to_dict()
	d2.helix_loadout = [{"family": "brute_wings", "cap": 7}, {"family": "hyperawareness", "cap": 2}, {"family": "x", "cap": 1}]
	Profile.from_dict(d2)
	t.eq(Profile.helix_loadout.size(), HelixDB.slots(), "loadout trimmed to slot count")
	t.eq(Profile.helix_loadout[0].family, "", "unknown family dropped from loadout")
	t.eq(int(Profile.helix_loadout[1].cap), 2, "cap kept")

# ------------------------------------------------------------------ in raid

## A point on the open ballfield, offset from the AI test origin.
func _f(r: Raid, x: float, y: float, z: float) -> Vector3:
	return (r.zone.landmarks.ai_field as Vector3) + Vector3(x, y, z)

func _raid(n: int) -> Raid:
	Profile.new_profile()
	Profile.adaptations = ALL.duplicate()
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(n, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	r.clear_infected()
	await t.get_tree().physics_frame
	return r

func _frames(n: int) -> void:
	for i in n:
		await t.get_tree().physics_frame

## Runs the adaptation clock forward without waiting in real time.
func _advance(hx: HelixController, seconds: float) -> void:
	var step := 0.25
	var left := seconds
	while left > 0.0:
		hx._process(minf(step, left))
		left -= step

func test_activation_rules() -> void:
	var r: Raid = await _raid(31)
	var p := r.player
	var hx := p.helix
	var inf: Dictionary = Profile.infection
	hx.setup([{"family": "overdrive", "cap": 3}, {"family": "reinforcement", "cap": 3}])
	inf.suppression = 0.0
	inf.severity = 10.0
	var why := hx.request(0)
	t.check(why.contains("dormant"), "below 25%% the adaptation is dormant: %s" % why)
	t.eq(Infection.level(inf), 10.0, "a refused activation costs nothing")
	t.eq(hx.status(0).tier, 0, "status reports no available tier")
	inf.severity = 30.0
	t.eq(hx.status(0).cost, 3.0, "status shows the infection cost before activating")
	t.eq(hx.request(0), "", "tier I activates at 30%")
	t.check(is_equal_approx(Infection.level(inf), 33.0), "activation adds +3%")
	t.eq(int(hx.slots[0].tier), 1, "tier I selected")
	t.check(hx.mod("speed_mult") > 1.0, "Adrenal Surge speeds you up")
	var act0: float = inf.activity
	hx.request(0)
	t.check(hx.is_active("overdrive"), "an immediate second press doesn't cancel by accident")
	t.eq(hx.request(1), "", "second slot activates too")
	t.check(is_equal_approx(Infection.level(inf), 33.0 + 3.0 + HelixDB.num("concurrent_surcharge")), "running two adaptations at once costs extra")
	t.check(inf.activity >= act0, "activation raises infection activity")
	_advance(hx, 15.0)
	t.check(not hx.is_active("overdrive"), "Adrenal Surge ends after its duration")
	t.check(hx.mod("speed_mult") < 1.0, "muscle fatigue slows you afterwards")
	t.check(hx.afters.any(func(a): return a.label == "Muscle fatigue"), "fatigue listed as an after-effect")
	why = hx.request(0)
	t.check(why.contains("recovering"), "cooldown blocks reactivation: %s" % why)
	_advance(hx, 40.0)
	t.check(hx.afters.is_empty(), "after-effects wear off")
	t.eq(hx.mod("speed_mult"), 1.0, "no lingering modifiers")
	inf.severity = 60.0
	hx.slots[0].cap = 1
	t.eq(hx.available_tier(0), 1, "tier cap limits the tier even at 60%")
	hx.slots[0].cap = 3
	t.eq(hx.available_tier(0), 2, "60% unlocks tier II")
	inf.suppression = 60.0
	why = hx.request(0)
	t.check(why.contains("suppressed"), "suppression blocks activation: %s" % why)
	inf.suppression = 0.0
	t.eq(hx.request(0), "", "activates once suppression clears")
	inf.suppression = 55.0
	_advance(hx, 0.25)
	t.check(not hx.is_active("overdrive"), "a suppressant forces running adaptations dormant")
	inf.suppression = 0.0
	hx.slots[0].cooldown_t = 0.0
	hx.request(0)
	_advance(hx, 1.0)
	hx.request(0)
	t.check(not hx.is_active("overdrive"), "pressing again after a moment ends it early")
	await _done(r)

func test_overdrive_tiers() -> void:
	var r: Raid = await _raid(32)
	var p := r.player
	var hx := p.helix
	var inf: Dictionary = Profile.infection
	hx.setup([{"family": "overdrive", "cap": 3}])
	inf.suppression = 0.0
	var base_speed := p.speed_mult()
	var base_limit := p.carry_limit()
	var base_melee := p.melee.damage()
	var speeds := []
	for lvl in [30.0, 55.0, 80.0]:
		inf.severity = lvl
		hx.slots[0].cooldown_t = 0.0
		t.eq(hx.request(0), "", "overdrive activates at %d%%" % int(lvl))
		speeds.append(p.speed_mult())
		if lvl == 55.0:
			t.check(p.melee.damage() > base_melee * 1.5, "Muscular Overdrive boosts melee damage")
		if lvl == 80.0:
			t.check(p.carry_limit() >= base_limit + 15.0, "Maximum Output raises carry strength")
			t.check(p.melee.damage() > base_melee * 2.0, "Maximum Output hits hardest")
		_advance(hx, float(hx.slots[0].duration) + 0.1)
		if lvl == 80.0:
			t.check(p.speed_mult() < base_speed * 0.85, "Maximum Output leaves you exhausted")
			t.check(p.condition.stamina_regen_mult() < 0.5, "exhaustion cripples stamina recovery")
			t.eq(p.carry_limit(), base_limit, "carry bonus ends with the adaptation")
		hx.afters.clear()
		hx._rebuild()
	t.check(speeds[0] > base_speed and speeds[1] > speeds[0] and speeds[2] > speeds[1], "each tier is faster than the last %s" % str(speeds))
	await _done(r)

func test_reinforcement_tiers() -> void:
	var r: Raid = await _raid(33)
	var p := r.player
	var hx := p.helix
	var inf: Dictionary = Profile.infection
	hx.setup([{"family": "reinforcement", "cap": 3}])
	inf.suppression = 0.0
	p.loadout.unequip("armor")
	var taken := []
	var speeds := []
	for lvl in [0.0, 30.0, 55.0, 80.0]:
		inf.severity = lvl
		Profile.health = 100.0
		if lvl > 0.0:
			hx.slots[0].cooldown_t = 0.0
			t.eq(hx.request(0), "", "reinforcement activates at %d%%" % int(lvl))
		var h0 := Profile.health
		p.condition.apply_damage(DamageInfo.melee(20.0, p.global_position, Vector3.FORWARD, null))
		taken.append(h0 - Profile.health)
		speeds.append(p.speed_mult())
		hx.end_all()
		hx.afters.clear()
		hx._rebuild()
	t.check(taken[1] < taken[0] and taken[2] < taken[1] and taken[3] < taken[2], "each tier absorbs more damage %s" % str(taken))
	t.check(taken[3] <= 10.0, "Biological Fortification is substantial (%.1f of 20)" % taken[3])
	t.check(speeds[1] < speeds[0] and speeds[3] < speeds[2], "reinforcement costs mobility %s" % str(speeds))
	inf.severity = 55.0
	hx.slots[0].cooldown_t = 0.0
	hx.request(0)
	t.check(hx.mod("flinch_mult") < 0.5, "Structural Reinforcement reduces flinching")
	await _done(r)

func test_recovery_tiers() -> void:
	var r: Raid = await _raid(34)
	var p := r.player
	var hx := p.helix
	var inf: Dictionary = Profile.infection
	hx.setup([{"family": "recovery", "cap": 3}])
	inf.suppression = 0.0
	# Tier I: clotting slows bleeding and seals it when it ends.
	inf.severity = 30.0
	p.condition.bleeding = true
	t.eq(hx.request(0), "", "Accelerated Clotting activates")
	t.check(p.condition.hx("bleed_rate_mult") < 0.5, "clotting slows bleeding")
	t.check(p.condition.bleeding, "clotting does not seal instantly; bandages are faster")
	_advance(hx, 15.5)
	t.check(not p.condition.bleeding, "clot seals the wound when it ends")
	t.check(hx.mod("stamina_regen_mult") < 1.0, "weakness follows")
	# Tier II: steady regeneration.
	hx.afters.clear()
	inf.severity = 55.0
	hx.slots[0].cooldown_t = 0.0
	Profile.health = 40.0
	var act0: float = inf.activity
	hx.request(0)
	t.check(inf.activity - act0 >= 4.9, "regeneration feeds infection activity (%.2f)" % (inf.activity - act0))
	_advance(hx, 10.0)
	t.check(Profile.health > 50.0 and Profile.health < 60.0, "Rapid Regeneration heals gradually (%.1f)" % Profile.health)
	hx.end_all()
	hx.afters.clear()
	# Tier III: emergency stabilization.
	inf.severity = 80.0
	hx.slots[0].cooldown_t = 0.0
	Profile.health = 30.0
	p.condition.bleeding = true
	hx.request(0)
	t.check(not p.condition.bleeding, "Emergency Regeneration stops bleeding immediately")
	_advance(hx, 12.5)
	t.check(Profile.health >= 65.0, "Emergency Regeneration heals a serious wound (%.1f)" % Profile.health)
	t.check(hx.mod("max_stamina_mult") < 0.8, "metabolic crash afterwards")
	await _done(r)

func test_hyperawareness_tiers() -> void:
	var r: Raid = await _raid(35)
	var p := r.player
	var hx := p.helix
	var inf: Dictionary = Profile.infection
	hx.setup([{"family": "hyperawareness", "cap": 3}])
	inf.suppression = 0.0
	p.global_position = _f(r, 0, 0.1, 10)
	var mover := r.spawn_infected("runner", _f(r, 0, 0.1, 20), [_f(r, 0, 0, 20), _f(r, 8, 0, 20)])
	var still := r.spawn_infected("stalker", _f(r, 12, 0.1, 10))
	still.set_physics_process(false)
	await _frames(30)
	inf.severity = 30.0
	t.eq(hx.request(0), "", "Heightened Hearing activates")
	await _frames(40)
	t.check(not hx.disturbances.is_empty(), "tier I hears nearby movement")
	t.eq(hx.disturbances.size(), 1, "tier I does not hear an infected holding still")
	t.eq(mover._echo, 0.0, "tier I gives direction only, no outlines")
	t.check(not hx.disturbances[0].heavy, "tier I can't identify what it hears")
	hx.end_all()
	hx.slots[0].cooldown_t = 0.0
	inf.severity = 80.0
	t.eq(hx.request(0), "", "Predatory Perception activates")
	await _frames(40)
	t.check(mover._echo > 0.0, "tier III outlines a moving threat")
	t.eq(still._echo, 0.0, "a still, silent stalker stays hidden even at tier III")
	Stimuli.emit(p.global_position + Vector3(10, 0, 0), 90.0, "gunshot", null)
	t.check(p.condition.overload > 0.0, "gunfire overwhelms heightened hearing")
	hx.end_all()
	t.check(hx.mod("sway_mult") > 1.0, "sensory crash disorients afterwards")
	hx.afters.clear()
	hx._rebuild()
	p.condition.overload = 0.0
	Stimuli.emit(p.global_position + Vector3(10, 0, 0), 90.0, "gunshot", null)
	t.eq(p.condition.overload, 0.0, "without the adaptation, gunfire is just loud")
	await _done(r)

func test_melee_strike() -> void:
	var r: Raid = await _raid(36)
	var p := r.player
	var hx := p.helix
	var inf: Dictionary = Profile.infection
	hx.setup([{"family": "overdrive", "cap": 3}])
	inf.suppression = 0.0
	p.global_position = _f(r, 0, 0.1, 10)
	p._yaw = 0.0
	p._pitch = deg_to_rad(-12.0)
	await _frames(3)
	var e := r.spawn_infected("runner", p.global_position + Vector3(0, 0, -1.1))
	e.set_physics_process(false)
	e._facing = PI
	e.hp = 2000.0
	await _frames(3)
	var hp0: float = e.hp
	t.check(p.melee.resolve() == e, "strike connects with an infected in reach")
	var plain: float = hp0 - e.hp
	t.check(plain > 5.0, "a plain strike does real but modest damage (%.1f)" % plain)
	inf.severity = 55.0
	hx.request(0)
	var hp1: float = e.hp
	p.melee.resolve()
	var boosted: float = hp1 - e.hp
	t.check(boosted > plain * 1.4, "Muscular Overdrive strikes harder (%.1f vs %.1f)" % [boosted, plain])
	await _done(r)

func test_critical_symptoms() -> void:
	var r: Raid = await _raid(37)
	var p := r.player
	var c := p.condition
	var inf: Dictionary = Profile.infection
	inf.severity = 60.0
	var regen_ok := c.stamina_regen_mult()
	inf.severity = 94.0
	t.check(c.stamina_regen_mult() < regen_ok, "critical infection slows stamina recovery")
	c._spasm_timer = 1.0
	var pitch0 := p._pitch
	var yaw0 := p._yaw
	c._update_critical(0.1)
	t.check(c.spasm_warning > 0.0, "a spasm is telegraphed before it happens")
	t.eq(p._pitch, pitch0, "the warning itself does not move your aim")
	c._update_critical(1.0)
	t.check(not is_equal_approx(p._pitch, pitch0) or not is_equal_approx(p._yaw, yaw0), "the spasm jerks your aim")
	t.check(p.input_enabled and not p.dead, "critical infection never takes control away")
	await _done(r)

func test_full_infection_kills() -> void:
	var r: Raid = await _raid(38)
	var p := r.player
	Profile.infection.severity = 99.99
	p.condition._process(1.0)
	t.check(p.dead, "full infection kills the player")
	t.eq(p.get_meta("death_cause", ""), "HELIX infection", "death records HELIX as the cause")
	await _done(r)

func _done(r: Raid) -> void:
	r.queue_free()
	await t.get_tree().process_frame

func test_evolution_screen_reflects_the_profile() -> void:
	var Node_ = load("res://scripts/ui/helix/helix_node.gd")
	Profile.new_profile()
	Profile.adaptations = ["overdrive"]
	Profile.helix_loadout = [{"family": "overdrive", "cap": 2}, {"family": "", "cap": 3}]
	Profile.infection.severity = 80.0
	Profile.infection.suppression = 0.0
	t.eq(Node_.state_of("overdrive", 1, Profile), Node_.State.EXPRESSED, "lower stage is expressed")
	t.eq(Node_.state_of("overdrive", 2, Profile), Node_.State.ACTIVE, "capped stage is the active one")
	t.eq(Node_.state_of("overdrive", 3, Profile), Node_.State.EXPRESSED, "above the cap is only expressed")
	t.eq(Node_.state_of("recovery", 1, Profile), Node_.State.DORMANT, "unestablished and blocked is dormant")
	Profile.infection.suppression = 100.0
	t.eq(Node_.state_of("overdrive", 2, Profile), Node_.State.EXPRESSED, "suppression holds it back")
	Profile.infection.suppression = 0.0
	Profile.infection.severity = 30.0
	t.eq(Node_.state_of("overdrive", 2, Profile), Node_.State.DORMANT, "threshold unmet is dormant")
	var screen: Control = load("res://scripts/ui/helix/helix_screen.gd").new()
	t.add_child(screen)
	t.eq(screen.nodes.size(), HelixDB.family_ids().size() * HelixDB.max_tier(), "one node per stage")
	var before := JSON.stringify([Profile.infection, Profile.adaptations, Profile.helix_loadout])
	for n in screen.nodes:
		screen.select(n.fid, n.tier)
	t.eq(JSON.stringify([Profile.infection, Profile.adaptations, Profile.helix_loadout]), before, "browsing changes nothing")
	screen.queue_free()
