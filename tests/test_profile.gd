extends RefCounted

var t

func test_new_profile_has_kit() -> void:
	Profile.new_profile()
	t.check(Profile.loadout.slots["primary"] != null, "starter primary")
	t.check(Profile.loadout.slots["primary"].rounds > 0, "starter weapon loaded")
	t.check(Profile.stash.entries.size() > 0, "starter stash")

func test_save_load_roundtrip() -> void:
	Profile.new_profile()
	Profile.currency = 4321
	Profile.health = 77.0
	Profile.infection.severity = 41.0
	Profile.adaptations = ["hyperawareness", "overdrive"]
	Profile.helix_loadout = [{"family": "overdrive", "cap": 2}, {"family": "hyperawareness", "cap": 3}]
	Profile.discoveries = ["stalker_research"]
	Profile.stash.add_auto(ItemStack.create("val_antibiotics"))
	t.check(Profile.save(), "save succeeds")
	Profile.new_profile()
	t.check(Profile.load_save(), "load succeeds")
	t.eq(Profile.currency, 4321, "currency persists")
	t.eq(Profile.health, 77.0, "health persists")
	t.eq(Profile.infection.severity, 41.0, "infection persists")
	t.eq(Profile.adaptations, ["hyperawareness", "overdrive"], "adaptations persist")
	t.eq(Profile.helix_loadout[0].family, "overdrive", "adaptation loadout persists")
	t.eq(int(Profile.helix_loadout[0].cap), 2, "tier cap persists")
	t.eq(Profile.discoveries, ["stalker_research"], "discoveries persist")
	t.eq(Profile.stash.count_of("val_antibiotics"), 1, "bulky stash item persists")

func test_extract_keeps_loot() -> void:
	Profile.new_profile()
	Profile.begin_raid()
	var found := ItemStack.create("val_shard")
	found.found_in_raid = true
	Profile.loadout.add_auto(found)
	Profile.apply_raid_result({"outcome": "extracted", "kills": {"runner": 2}, "value_found": 1700})
	t.check(Profile.loadout.count_item("val_shard") == 1, "extracted loot kept in loadout")
	t.check(not Profile.raid_in_progress, "raid closed")
	t.eq(int(Profile.stats.kills.runner), 2, "kills recorded")
	t.eq(int(Profile.stats.extracts), 1, "extract counted")

func test_death_loses_carried_not_stash() -> void:
	Profile.new_profile()
	var stash_before := Profile.stash.entries.size()
	var cur := Profile.currency
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome": "died", "kills": {}})
	t.check(Profile.loadout.is_empty(), "loadout lost on death")
	t.eq(Profile.stash.entries.size(), stash_before, "stash untouched")
	t.eq(Profile.currency, cur, "currency untouched")
	t.eq(Profile.health, Profile.DEATH_HEALTH, "recovered at reduced health")
	t.check(Profile.last_result.lost.size() > 0, "lost items reported")

func test_quit_mid_raid_is_mia() -> void:
	Profile.new_profile()
	Profile.begin_raid() # saves with raid_in_progress
	Profile.new_profile()
	Profile.load_save()
	t.check(Profile.recovered_mia, "flagged as MIA on reload")
	t.check(Profile.loadout.is_empty(), "MIA forfeits carried gear")
	t.check(not Profile.raid_in_progress, "MIA resolved")

func test_infection_progression() -> void:
	var s := Infection.new_state()
	var sev0: float = s.severity
	for i in 900:
		Infection.tick(s, 1.0)
	t.check(s.severity > sev0 + 4.0 and s.severity < sev0 + 15.0, "15-min unsuppressed raid adds moderate severity (%.1f)" % (s.severity - sev0))
	t.check(s.potential > 5.0, "unsuppressed infection builds adaptation potential")
	var sup := Infection.new_state()
	Infection.apply_treatment(sup, ItemDB.get_def("treat_suppressant").treatment)
	var sev1: float = sup.severity
	for i in 900:
		Infection.tick(sup, 1.0)
	t.check(sup.severity - sev1 < s.severity - sev0, "suppression slows severity growth")

func test_treatments_are_distinct() -> void:
	var a := Infection.new_state()
	a.severity = 50.0
	var b := a.duplicate()
	var c := a.duplicate()
	Infection.apply_treatment(a, ItemDB.get_def("treat_suppressant").treatment)
	Infection.apply_treatment(b, ItemDB.get_def("treat_stabilizer").treatment)
	Infection.apply_treatment(c, ItemDB.get_def("treat_serum").treatment)
	t.check(a.severity < 50.0 and a.severity > b.severity and a.suppression > 0, "suppressant: modest infection drop plus suppression")
	t.check(b.severity < 50.0 and b.suppression > a.suppression, "stabilizer: reverses severity, stronger suppression")
	t.check(c.potential > 0 and c.activity > Infection.new_state().activity, "serum: builds potential at the cost of activity")

func test_stage_effects() -> void:
	var s := Infection.new_state()
	s.severity = 80.0
	t.eq(Infection.stage_name(s), "Severe", "stage at 80")
	t.check(Infection.max_health(s) < 100.0, "severe reduces max health")
	s.severity = 92.0
	t.eq(Infection.stage_name(s), "Critical", "stage at 92")
	t.check(Infection.max_health(s) < 85.0, "critical reduces max health further")
	s.severity = 10.0
	t.eq(Infection.cough_interval(s), 0.0, "latent has no cough")

func test_adaptation_requirements() -> void:
	Profile.new_profile()
	t.check(Profile.establish_adaptation("hyperawareness") != "", "blocked without research")
	Profile.discoveries.append("stalker_research")
	t.check(Profile.establish_adaptation("hyperawareness").begins_with("Needs specimen"), "blocked without gland")
	Profile.stash.add_auto(ItemStack.create("bio_gland"))
	t.check(Profile.establish_adaptation("hyperawareness").begins_with("Needs adaptation potential"), "blocked without potential")
	Profile.infection.potential = 50.0
	Profile.currency = 5000
	t.eq(Profile.establish_adaptation("sensory"), "", "established when requirements met (legacy id accepted)")
	t.check("hyperawareness" in Profile.adaptations, "adaptation owned")
	t.eq(Profile.stash.count_of("bio_gland"), 0, "gland consumed")
	t.eq(Profile.currency, 4400, "fee charged")
	Profile.infection.suppression = 60.0
	t.check(Infection.adaptation_dampened(Profile.infection), "suppression above 50 dampens adaptation")
