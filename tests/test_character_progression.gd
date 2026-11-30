extends RefCounted
## The survivor as a whole: identity, stacking limits, and independence from HELIX.

var t

func _wire(phase: int) -> void:
	var d: Dictionary = TraitDB.data().duplicate(true)
	d.wired_phase = phase
	TraitDB.override(d)

func test_blank_survivor_changes_nothing() -> void:
	var c := CharacterProgression.new()
	for key in SkillEffects.KEYS:
		t.eq(c.mod(key), SkillEffects.default_value(key), "%s is neutral" % key)
	t.check(not c.recorded(), "no background")
	t.eq(c.open_perk_choices(), 0, "no perk choices")
	t.eq(c.injury_floors(), {}, "no permanent injuries")

func test_round_trip() -> void:
	_wire(9)
	var c := CharacterProgression.new()
	c.apply_identity("hunter", ["night_owl", "old_injury", "combat_trained"], {"old_injury": "arm_l"})
	c.add_xp("fieldcraft", 1234.5)
	c.choose_perk("fieldcraft", 2, "lightfoot")
	c.award("search", {"source": "x"})
	var d := CharacterProgression.new()
	d.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	t.eq(JSON.stringify(d.to_dict()), JSON.stringify(c.to_dict()), "everything survives save and load")
	t.eq(d.injury_floors(), {"arm_l": 0.25}, "including the injured region")
	TraitDB.override({})

func test_malformed_data_gives_a_blank_survivor() -> void:
	for raw in [null, 3, "x", [], {"background": 4, "traits": {}, "skills": [], "perks": 1, "study": "x", "ledger": [], "once": {}}]:
		var c := CharacterProgression.new()
		c.from_dict(raw)
		t.eq(c.skills, SkillProgression.new_state(), "blank skills from %s" % str(raw))
		t.eq(c.traits, [], "no traits from %s" % str(raw))

func test_conditional_traits() -> void:
	_wire(9)
	var c := CharacterProgression.new()
	c.apply_identity("", ["night_owl"])
	t.eq(c.mod("noise_mult"), 1.0, "Night Owl does nothing by day")
	c.set_condition("dusk", true)
	t.check(c.mod("noise_mult") < 1.0 and c.mod("sound_cues") > 0.0, "and works at dusk")
	c.clear_conditions()
	t.eq(c.mod("noise_mult"), 1.0, "conditions clear between raids")
	TraitDB.override({})

func test_start_state() -> void:
	_wire(9)
	var inf := Infection.new_state()
	var inj := LimbInjuries.new_state()
	var c := CharacterProgression.new()
	c.apply_identity("scientist", ["experimental_subject", "old_injury"], {"old_injury": "shoulder_r"})
	c.apply_start_state(inf, inj)
	t.eq(inf.severity, 26.0, "Experimental Subject starts further along")
	t.eq(inf.potential, 15.0, "with potential built")
	t.eq(inj.shoulder_r, 0.25, "Old Injury is present from the start")
	t.eq(inj.leg_l, 0.0, "only in its own region")
	TraitDB.override({})

## Takes everything that pushes a key one way, ignoring the trait budget, and checks the bound.
func test_extreme_builds_stay_bounded() -> void:
	_wire(9)
	for key in SkillEffects.KEYS:
		var c := CharacterProgression.new()
		for s in SkillDB.ids():
			c.add_xp(s, SkillDB.max_xp())
			for m in SkillDB.milestones():
				var opts := PerkManager.options(c.perk_slots, s, m)
				opts.sort_custom(func(a, b): return PerkDB.effects(a, 2).has(key) and not PerkDB.effects(b, 2).has(key))
				c.choose_perk(s, m, opts[0], "rifle")
		c.traits = TraitDB.selectable().filter(func(id): return TraitDB.entry(id).get("effects", {}).has(key) and not TraitDB.is_drawback(id))
		for cond in SkillEffects.CONDITIONS:
			c.set_condition(cond, true)
		c._refresh()
		var v := c.mod(key)
		t.eq(v, SkillEffects.clamp_value(key, v), "%s stays within its bounds (%.3f)" % [key, v])
		if SkillEffects.KEYS[key].kind == "mult":
			t.check(v >= 0.1 and v <= 2.0, "%s stays plausible (%.3f)" % [key, v])
	TraitDB.override({})

func test_helix_is_independent() -> void:
	_wire(9)
	Profile.new_profile()
	var before := JSON.stringify([Profile.infection, Profile.adaptations, Profile.helix_loadout])
	for s in SkillDB.ids():
		Profile.character.add_xp(s, SkillDB.max_xp())
	Profile.character.apply_identity("medtac_employee", ["researcher", "medtac_insider"])
	t.eq(JSON.stringify([Profile.infection, Profile.adaptations, Profile.helix_loadout]), before, "skills and traits do not touch HELIX")
	t.check(Profile.establish_adaptation("overdrive") != "", "maximum Biology unlocks no adaptation")
	for key in SkillEffects.KEYS:
		t.check(not key.contains("adaptation") and not key.contains("potential") and not key.contains("severity"), "no modifier reaches HELIX: %s" % key)
	Profile.new_profile()
	TraitDB.override({})

func test_every_trait_effect_is_reachable_in_play() -> void:
	_wire(9)
	for id in TraitDB.selectable():
		var d := TraitDB.entry(id)
		var c := CharacterProgression.new()
		c.traits = [id]
		c.set_condition(String(d.get("when", "dusk")), true)
		for k in d.get("effects", {}):
			t.check(c.mod(k) != SkillEffects.default_value(k), "%s changes %s" % [id, k])
	TraitDB.override({})

## A modifier nothing reads would be a placeholder effect. Looks for a consumer in the source.
func test_every_key_has_a_consumer() -> void:
	var source := ""
	var files := []
	_collect("res://scripts", files)
	for f: String in files:
		if not f.ends_with("skill_effects.gd"):
			source += FileAccess.get_file_as_string(f)
	for key in SkillEffects.KEYS:
		t.check(source.contains("mod(\"%s\")" % key) or source.contains("flag(\"%s\")" % key) or source.contains("ch(\"%s\")" % key), "%s is read by gameplay" % key)

func test_gameplay_never_checks_traits_by_name() -> void:
	var files := []
	_collect("res://scripts", files)
	for f: String in files:
		if f.contains("/progression/") or f.contains("/ui/"):
			continue
		var text := FileAccess.get_file_as_string(f)
		for call_text in ["has_trait(", "has_perk(", "background_id", "character.traits"]:
			t.check(not text.contains(call_text), "%s asks for an effect, not %s" % [f, call_text])

func _collect(dir: String, out: Array) -> void:
	var d := DirAccess.open(dir)
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		_collect(dir + "/" + sub, out)
