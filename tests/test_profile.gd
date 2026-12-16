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

func test_helix_death_recovers_infection() -> void:
	Profile.new_profile()
	Profile.infection.severity = 100.0
	Profile.apply_raid_result({"outcome": "died", "death_cause": "HELIX infection", "kills": {}})
	t.eq(Profile.infection.severity, Infection.new_state().severity, "HELIX death resets infection for the next raid")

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
	t.check(is_equal_approx(s.severity - sev0, 50.0), "15 minutes at baseline adds 50%% severity (%.1f)" % (s.severity - sev0))
	t.check(s.potential > 5.0, "unsuppressed infection builds adaptation potential")
	var sup := Infection.new_state()
	Infection.apply_treatment(sup, ItemDB.get_def("treat_suppressant").treatment)
	var sev1: float = sup.severity
	for i in 900:
		Infection.tick(sup, 1.0)
	t.check(sup.severity - sev1 < s.severity - sev0, "suppression slows severity growth")
	var full := Infection.new_state()
	full.severity = 0.0
	Infection.tick(full, 1799.0)
	t.check(full.severity < 100.0, "baseline infection remains below 100%% before 30 minutes")
	Infection.tick(full, 1.0)
	t.check(is_equal_approx(full.severity, 100.0), "baseline infection reaches 100%% in 30 minutes")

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

## A v3 save with retired guns in every place one can be.
func _v3_save(in_raid := false) -> Dictionary:
	Profile.new_profile()
	Profile.currency = 1000
	var d: Dictionary = JSON.parse_string(JSON.stringify(Profile.to_dict()))
	d["version"] = 3
	d["raid_in_progress"] = in_raid
	d["stash"]["entries"].append({"item": {"id": "rifle_m4", "count": 1, "rounds": 10, "ammo": "ammo_556"}, "x": 0, "y": 10, "r": false})
	d["stash"]["entries"].append({"item": {"id": "smg_mp5", "count": 1, "rounds": 4, "ammo": "ammo_9mm"}, "x": 0, "y": 12, "r": false})
	d["loadout"]["primary"] = {"id": "rifle_warden", "count": 1}
	d["loadout"]["backpack"]["contents"]["entries"].append({"item": {"id": "ammo_556", "count": 30}, "x": 0, "y": 0, "r": false})
	return d

func _count_retired(d: Dictionary) -> int:
	var text := JSON.stringify(d)
	var n := 0
	for id in SaveMigration.retired():
		n += text.count('"id":"%s"' % id)
	return n

func test_retired_items_are_refunded() -> void:
	var v := func(id: String) -> int: return int(SaveMigration.retired()[id].value)
	var round9 := int(ItemDB.get_def("ammo_9mm").value)
	var stash_part: int = v.call("rifle_m4") + v.call("ammo_556") * 10 + v.call("smg_mp5") + round9 * 4
	var carried_part: int = v.call("rifle_warden") + v.call("ammo_556") * 30
	t.check(SaveMigration.retired().keys().all(func(id): return not ItemDB.has(id)), "retired items are out of the game")
	t.check(v.call("rifle_m4") > 0, "and have a refund value")
	var d := _v3_save()
	t.check(_count_retired(d) == 4, "the test save holds four retired stacks")
	var ammo_before := Profile.loadout.count_item("ammo_9mm")
	var before := d.duplicate(true)
	Profile.from_dict(d)
	t.check(d == before, "the caller's save data is not altered")
	t.eq(Profile.currency, 1000 + stash_part + carried_part, "stash, carried, nested and loaded rounds refunded in full")
	t.eq(_count_retired(Profile.to_dict()), 0, "none left in the save")
	t.check(Profile.loadout.slots.primary == null and Profile.loadout.slots.secondary != null, "only the retired gun is gone")
	t.eq(Profile.loadout.count_item("ammo_9mm"), ammo_before, "kept items are untouched")
	t.check(Profile.flags.has("retired_refund"), "the hub has something to announce")
	Profile.from_dict(JSON.parse_string(JSON.stringify(Profile.to_dict())))
	t.eq(Profile.currency, 1000 + stash_part + carried_part, "loading again pays nothing more")
	Profile.from_dict(_v3_save(true))
	t.eq(Profile.currency, 1000 + stash_part, "gear forfeited in an unfinished raid is not refunded")
	t.check(Profile.loadout.is_empty(), "and that raid still resolves as MIA")
	Profile.new_profile()

func test_old_save_is_backed_up() -> void:
	var text := JSON.stringify(_v3_save())
	var f := FileAccess.open(Profile.save_path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var bak := Profile.save_path + ".v3.bak"
	if FileAccess.file_exists(bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(bak))
	t.check(Profile.load_save(), "old save loads")
	t.eq(FileAccess.get_file_as_string(bak), text, "backup is byte for byte the old save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(bak))
	Profile.save()
	t.check(Profile.load_save() and not FileAccess.file_exists(bak), "a current save makes no backup")
	Profile.new_profile()
