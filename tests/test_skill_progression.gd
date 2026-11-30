extends RefCounted
## Skill levels, curve, milestones, persistence and the effect vocabulary.

var t

func _fresh() -> Dictionary:
	SkillDB.override({})
	return SkillProgression.new_state()

func test_data_is_valid() -> void:
	SkillDB.override({})
	SkillDB.data()
	t.eq(SkillDB.validate(), [], "skills.json validates")
	t.eq(SkillDB.ids().size(), 10, "ten skills")
	t.eq(SkillDB.max_level(), 10, "ten levels")
	t.eq(SkillDB.data().curve.map(func(c): return int(c)), [100, 175, 275, 400, 575, 800, 1100, 1500, 2000, 2700], "the specified XP curve")
	for g in SkillDB.groups():
		t.check(not SkillDB.in_group(g).is_empty(), "%s has skills" % g)
	for id in SkillDB.ids():
		t.check(SkillDB.data().events.values().any(func(e): return e.skill == id), "%s can be learned from play" % id)

func test_validate_catches_bad_data() -> void:
	var d: Dictionary = SkillDB.data().duplicate(true)
	d.curve = [100, 90]
	d.skills.firearms.per_level["made_up"] = 1
	d.events.search.cap = 0
	SkillDB.override(d)
	var errs := SkillDB.validate()
	t.check(errs.size() >= 3, "falling curve, unknown effect and missing cap are all reported: %s" % str(errs))
	SkillDB.override({})

func test_level_transitions() -> void:
	var s := _fresh()
	t.eq(SkillProgression.add(s, "firearms", 99.0), [], "99 XP is still level 0")
	t.eq(SkillProgression.add(s, "firearms", 1.0), [1], "100 XP reaches level 1")
	t.eq(SkillProgression.add(s, "firearms", 175.0), [2], "175 more reaches level 2")
	t.eq(float(s.firearms.xp), 0.0, "progress restarts at each level")
	SkillProgression.add(s, "firearms", 50.0)
	t.check(is_equal_approx(SkillProgression.fraction(s, "firearms"), 50.0 / 275.0), "progress within the level")
	t.eq(SkillProgression.level(s, "medicine"), 0, "other skills are untouched")
	t.eq(SkillProgression.add(_fresh(), "survival", 100.0 + 175.0 + 275.0), [1, 2, 3], "one large award reports every level")

func test_every_threshold_is_exact() -> void:
	for lv in range(1, SkillDB.max_level() + 1):
		t.eq(SkillDB.level_for_xp(SkillDB.xp_for_level(lv)), lv, "threshold of level %d" % lv)
		t.eq(SkillDB.level_for_xp(SkillDB.xp_for_level(lv) - 1.0), lv - 1, "one short of level %d" % lv)

func test_max_level_is_enforced() -> void:
	var s := _fresh()
	SkillProgression.add(s, "biology", 1000000.0)
	t.eq(SkillProgression.level(s, "biology"), 10, "level stops at 10")
	t.eq(SkillProgression.total(s, "biology"), SkillDB.max_xp(), "XP stops at the curve's end")
	t.eq(SkillProgression.to_next(s, "biology"), 0.0, "nothing left to earn")
	t.eq(SkillProgression.fraction(s, "biology"), 1.0, "bar is full")
	t.eq(SkillProgression.add(s, "biology", 100.0), [], "more XP does nothing")

func test_milestones() -> void:
	var s := _fresh()
	t.eq(SkillProgression.milestones_reached(s, "mobility"), [], "none at level 0")
	SkillProgression.add(s, "mobility", SkillDB.xp_for_level(5))
	t.eq(SkillProgression.milestones_reached(s, "mobility"), [2, 4], "two at level 5")
	SkillProgression.add(s, "mobility", SkillDB.max_xp())
	t.eq(SkillProgression.milestones_reached(s, "mobility"), [2, 4, 6, 8, 10], "all five at level 10")

func test_saved_levels_are_recomputed() -> void:
	var s := SkillProgression.sanitize({
		"firearms": {"level": 9, "xp": 5000.0, "total_xp": 120.0},
		"medicine": {"total_xp": -40.0}, "survival": {"total_xp": NAN}, "mobility": "broken",
		"biology": {"total_xp": 9.9e12}, "telepathy": {"total_xp": 500.0}})
	t.eq(SkillProgression.level(s, "firearms"), 1, "level comes from total XP, not the saved level")
	t.eq(SkillProgression.level(s, "medicine"), 0, "negative XP is zero")
	t.eq(SkillProgression.total(s, "survival"), 0.0, "NaN is zero")
	t.eq(SkillProgression.level(s, "mobility"), 0, "a malformed entry is level 0")
	t.eq(SkillProgression.level(s, "biology"), 10, "too much XP is level 10")
	t.check(not s.has("telepathy"), "unknown skills are dropped")
	t.eq(SkillProgression.sanitize(null).size(), 10, "no data gives a clean state")

func test_start_experience_is_capped() -> void:
	var s := _fresh()
	SkillProgression.grant_start(s, "medicine", 100.0)
	t.eq(SkillProgression.level(s, "medicine"), 1, "a background gives level 1 in its main skill")
	SkillProgression.grant_start(s, "medicine", 100000.0)
	t.eq(SkillProgression.level(s, "medicine"), 2, "no amount starts above level 2")

func test_effects_combine_and_are_capped() -> void:
	var src := {"skill": [{"reload_time_mult": 0.95}], "trait": [{"reload_time_mult": 0.9}, {"reload_time_mult": 0.95}], "perk": []}
	t.check(is_equal_approx(SkillEffects.combine(src, "reload_time_mult"), 0.95 * 0.85), "same source adds, sources multiply")
	t.eq(SkillEffects.combine({"trait": [{"carry_comfort_add": 5}, {"carry_comfort_add": -2}]}, "carry_comfort_add"), 3.0, "add keys sum")
	t.eq(SkillEffects.combine({"trait": [{"sound_cues": 6}], "perk": [{"sound_cues": 9}]}, "sound_cues"), 9.0, "max keys take the largest")
	t.eq(SkillEffects.combine({}, "sway_mult"), 1.0, "neutral mult")
	t.eq(SkillEffects.combine({}, "carry_comfort_add"), 0.0, "neutral add")
	for key in SkillEffects.KEYS:
		var meta: Dictionary = SkillEffects.KEYS[key]
		t.check(meta.kind in ["mult", "add", "max"] and meta.good in ["up", "down"], "%s is well defined" % key)
		if meta.kind != "max":
			t.check(meta.has("min") and meta.has("max"), "%s has bounds" % key)
			var base := SkillEffects.default_value(key)
			t.check(float(meta.min) <= base and float(meta.max) >= base, "%s bounds include neutral" % key)
		var huge := {"trait": [{key: 99.0}], "perk": [{key: 99.0}]}
		if meta.has("max"):
			t.check(SkillEffects.combine(huge, key) <= float(meta.max), "%s can't stack past its maximum" % key)
		if meta.has("min"):
			t.check(SkillEffects.combine({"trait": [{key: -99.0}]}, key) >= float(meta.min), "%s can't stack past its minimum" % key)

func test_no_forbidden_effects_exist() -> void:
	for key in SkillEffects.KEYS:
		t.check("damage" not in key or key == "fall_damage_mult", "no damage scaling: %s" % key)
		t.check("speed" not in key and "loot" not in key, "no speed or loot scaling: %s" % key)

func test_skill_effects_grow_with_level() -> void:
	for id in SkillDB.ids():
		t.eq(SkillDB.effects_at(id, 0), {}, "%s does nothing at level 0" % id)
		var one := SkillDB.effects_at(id, 1)
		var ten := SkillDB.effects_at(id, 10)
		t.check(not one.is_empty(), "%s does something at level 1" % id)
		for k in one:
			var d := SkillEffects.default_value(k)
			t.check(absf(float(ten[k]) - d) > absf(float(one[k]) - d), "%s: %s grows with level" % [id, k])
		for k in ten:
			t.check(SkillEffects.is_benefit(k, float(ten[k])), "%s: %s is a benefit" % [id, k])
