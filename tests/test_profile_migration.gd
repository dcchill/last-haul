extends RefCounted
## Profile persistence of progression, and upgrading saves from every earlier version.

var t

## A save as an older version wrote it: no character block.
func _old(version: int, in_raid := false) -> Dictionary:
	Profile.new_profile()
	Profile.currency = 2345
	Profile.health = 71.0
	Profile.infection.severity = 33.0
	Profile.adaptations = ["overdrive"]
	Profile.helix_loadout[0].family = "overdrive"
	Profile.discoveries = ["ex7_notes"]
	Profile.look = {"outfit": "winter", "head": "cap"}
	Profile.injuries.leg_l = 0.4
	Profile.stats.raids = 3
	Profile.raid_counter = 3
	Profile.stash.add_auto(ItemStack.create("val_antibiotics"))
	var d: Dictionary = JSON.parse_string(JSON.stringify(Profile.to_dict()))
	d.erase("character")
	d["version"] = version
	d["raid_in_progress"] = in_raid
	if version < 3:
		for k in ["head", "base", "outer", "gloves"]:
			d.loadout.erase(k)
	if version < 2:
		d.erase("helix_loadout")
	return d

func _write(d: Dictionary) -> void:
	var f := FileAccess.open(Profile.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()

func _clear_backups() -> void:
	for v in range(1, Profile.SAVE_VERSION):
		var bak := "%s.v%d.bak" % [Profile.save_path, v]
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(bak))

func test_new_profile_is_blank() -> void:
	Profile.character.add_xp("firearms", 5000.0)
	Profile.new_profile()
	t.eq(Profile.character.skills, SkillProgression.new_state(), "a new profile starts with no experience")
	t.check(not Profile.character.recorded() and Profile.character.traits.is_empty(), "and no identity")

func test_progression_saves_and_loads() -> void:
	Profile.new_profile()
	Profile.character.apply_identity("paramedic", ["field_medic"])
	Profile.character.add_xp("medicine", 500.0)
	Profile.character.choose_perk("medicine", 2, "combat_medic")
	var want := JSON.stringify(Profile.character.to_dict())
	t.check(Profile.save(), "saved")
	Profile.new_profile()
	t.check(Profile.load_save(), "loaded")
	t.eq(JSON.stringify(Profile.character.to_dict()), want, "progression survives a restart")
	Profile.new_profile()

func test_every_old_version_migrates_without_loss() -> void:
	for v in [1, 2, 3, 4]:
		_clear_backups()
		var d := _old(v)
		_write(d)
		Profile.new_profile()
		t.check(Profile.load_save(), "v%d loads" % v)
		t.eq(Profile.currency, 2345, "v%d keeps currency" % v)
		t.eq(Profile.health, 71.0, "v%d keeps health" % v)
		t.eq(Profile.infection.severity, 33.0, "v%d keeps infection" % v)
		t.eq(Profile.adaptations, ["overdrive"], "v%d keeps adaptations" % v)
		t.eq(Profile.equipped_adaptations(), ["overdrive"], "v%d keeps the HELIX loadout" % v)
		t.eq(Profile.discoveries, ["ex7_notes"], "v%d keeps discoveries" % v)
		t.eq(Profile.look, {"outfit": "winter", "head": "cap"}, "v%d keeps appearance" % v)
		t.check(is_equal_approx(Profile.injuries.leg_l, 0.4), "v%d keeps injuries" % v)
		t.eq(Profile.stash.count_of("val_antibiotics"), 1, "v%d keeps the stash" % v)
		t.eq(int(Profile.stats.raids), 3, "v%d keeps statistics" % v)
		t.check(Profile.loadout.slots.primary != null, "v%d keeps equipment" % v)
		t.check(Profile.character.recorded(), "v%d is given a background" % v)
		t.eq(TraitManager.validate(Profile.character.traits, Profile.character.background_id), [], "v%d is given valid traits" % v)
		t.check(Profile.character.biography != "", "v%d is given a biography" % v)
		t.check(FileAccess.file_exists("%s.v%d.bak" % [Profile.save_path, v]), "v%d is backed up first" % v)
	_clear_backups()
	Profile.new_profile()

func test_assignment_is_stable() -> void:
	var d := _old(4)
	Profile.from_dict(d.duplicate(true))
	var first := JSON.stringify(Profile.character.to_dict())
	Profile.from_dict(d.duplicate(true))
	t.eq(JSON.stringify(Profile.character.to_dict()), first, "loading twice before saving gives the same survivor")
	var other := _old(4)
	other.look = {"outfit": "civilian", "head": "hood"}
	other.currency = 10
	other.raid_counter = 40
	Profile.from_dict(other)
	t.check(JSON.stringify(Profile.character.to_dict()) != first, "different saves get different survivors")
	Profile.new_profile()

func test_assignment_never_alters_what_was_earned() -> void:
	var wired: Dictionary = TraitDB.data().duplicate(true)
	wired.wired_phase = 9
	TraitDB.override(wired)
	for i in 60:
		var d := _old(4)
		d.raid_counter = i
		Profile.from_dict(d)
		t.check(not Profile.character.traits.any(func(id): return TraitDB.entry(id).get("start_state", false)), "no starting-state trait") if Profile.character.traits.any(func(id): return TraitDB.entry(id).get("start_state", false)) else null
		t.eq(Profile.infection.severity, 33.0, "infection untouched") if Profile.infection.severity != 33.0 else null
	TraitDB.override({})
	Profile.new_profile()

func test_assignment_is_announced_once() -> void:
	Profile.from_dict(_old(4))
	t.check(Profile.flags.has("assigned_identity"), "the hub has something to announce")
	var hub: Control = load("res://scripts/ui/hub.gd").new()
	t.add_child(hub)
	await t.get_tree().process_frame
	t.check(not Profile.flags.has("assigned_identity"), "the announcement is spent")
	hub.queue_free()
	await t.get_tree().process_frame
	Profile.from_dict(JSON.parse_string(JSON.stringify(Profile.to_dict())))
	t.check(not Profile.flags.has("assigned_identity"), "loading a current save announces nothing")
	Profile.new_profile()

func test_current_save_is_not_reassigned() -> void:
	Profile.new_profile()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Profile.to_dict()))
	Profile.from_dict(d)
	t.check(not Profile.character.recorded(), "a current save without a background stays that way")

func test_old_save_in_a_raid_still_resolves_as_mia() -> void:
	_write(_old(4, true))
	Profile.new_profile()
	t.check(Profile.load_save(), "loads")
	t.check(Profile.recovered_mia and Profile.loadout.is_empty(), "missing in action, gear lost")
	var who := JSON.stringify(Profile.character.to_dict())
	var disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Profile.save_path))
	t.check(int(disk.version) == Profile.SAVE_VERSION and not disk.raid_in_progress and disk.has("character"), "the resolved raid and the new survivor are on disk")
	t.check(not FileAccess.file_exists(Profile.save_path + ".tmp"), "with no half-written file left behind")
	t.check(Profile.character.recorded(), "survivor assigned before the MIA save")
	Profile.new_profile()
	Profile.load_save()
	t.eq(JSON.stringify(Profile.character.to_dict()), who, "and it is what was saved")
	_clear_backups()
	Profile.new_profile()

func test_retired_gear_is_still_refunded_on_the_way_to_v5() -> void:
	var d := _old(3)
	d.stash.entries.append({"item": {"id": "rifle_m4", "count": 1, "rounds": 0, "ammo": "ammo_556"}, "x": 0, "y": 12, "r": false})
	Profile.from_dict(d)
	t.eq(Profile.currency, 2345 + int(SaveMigration.retired()["rifle_m4"].value), "v3 refund still happens")
	t.check(Profile.character.recorded(), "along with the v5 assignment")
	Profile.new_profile()

func test_the_callers_data_is_not_altered() -> void:
	var d := _old(4)
	var before := JSON.stringify(d)
	Profile.from_dict(d)
	t.eq(JSON.stringify(d), before, "migration works on a copy")
	Profile.new_profile()

func test_outcomes_never_touch_progression() -> void:
	for outcome in ["extracted", "died", "mia"]:
		Profile.new_profile()
		Profile.character.apply_identity("hunter", ["survivalist"])
		Profile.character.add_xp("fieldcraft", 700.0)
		Profile.character.choose_perk("fieldcraft", 2, "lightfoot")
		Profile.begin_raid()
		Profile.character.add_xp("firearms", 222.0)
		var keep := [JSON.stringify(Profile.character.skills), Profile.character.traits, Profile.character.perk_slots, Profile.character.background_id]
		Profile.apply_raid_result({"outcome": outcome, "kills": {}})
		t.eq([JSON.stringify(Profile.character.skills), Profile.character.traits, Profile.character.perk_slots, Profile.character.background_id], keep, "%s keeps skills, traits and perks" % outcome)
	Profile.new_profile()

func test_several_raids() -> void:
	Profile.new_profile()
	for i in 4:
		Profile.begin_raid()
		Profile.character.add_xp("scavenging", 50.0)
		Profile.apply_raid_result({"outcome": ["extracted", "died", "mia", "extracted"][i], "kills": {}})
		Profile.load_save()
	t.eq(SkillProgression.total(Profile.character.skills, "scavenging"), 200.0, "experience accumulates across raids and reloads")
	Profile.new_profile()

## A quit or crash in a raid: gear is forfeit as before, what was learned is not.
func test_hard_quit_keeps_experience_and_nothing_else() -> void:
	Profile.new_profile()
	Profile.save()
	var stash := Profile.stash.entries.size()
	Profile.begin_raid()
	var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Profile.save_path))
	Profile.character.add_xp("fieldcraft", 333.0)
	Profile.infection.severity = 90.0
	Profile.health = 5.0
	Profile.currency = 999999
	Profile.loadout.add_auto(ItemStack.create("val_shard"))
	t.check(Profile.checkpoint_character(), "checkpoint written")
	var after: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Profile.save_path))
	for k in before:
		if k != "character":
			t.eq(JSON.stringify(after[k]), JSON.stringify(before[k]), "the checkpoint leaves %s alone" % k)
	Profile.new_profile()
	Profile.load_save()
	t.eq(SkillProgression.total(Profile.character.skills, "fieldcraft"), 333.0, "experience survived")
	t.check(Profile.recovered_mia and Profile.loadout.is_empty(), "the raid still resolves as MIA")
	t.eq(Profile.stash.entries.size(), stash, "stash unchanged")
	t.check(Profile.currency < 10000 and Profile.infection.severity < 50.0, "nothing else came with it")
	Profile.new_profile()

func test_no_checkpoint_outside_a_raid() -> void:
	Profile.new_profile()
	Profile.save()
	t.check(not Profile.checkpoint_character(), "nothing to checkpoint in the settlement")
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome": "extracted", "kills": {}})
	t.check(not Profile.checkpoint_character(), "nor after a raid ends")
	Profile.delete_save()
	Profile.new_profile()
	t.check(not Profile.checkpoint_character() and not Profile.has_save(), "nor on an unsaved new profile")
