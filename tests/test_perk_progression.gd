extends RefCounted
## Perk catalog, milestone unlocks, ranks, choices and persistence.

var t

func _at(skill: String, level: int) -> CharacterProgression:
	var c := CharacterProgression.new()
	c.add_xp(skill, SkillDB.xp_for_level(level))
	return c

func test_catalog() -> void:
	PerkDB.override({})
	PerkDB.data()
	t.eq(PerkDB.validate(), [], "perks.json validates")
	t.eq(PerkDB.ids().size(), 55, "fifty-five perks")
	for s in SkillDB.ids():
		t.eq(PerkDB.of_skill(s).size(), 10 if s == "firearms" else 5, "perks of %s" % s)
		if s != "firearms":
			t.eq(PerkDB.of_skill(s).filter(func(p): return PerkDB.entry(p).get("capstone", false)).size(), 1, "%s has one capstone" % s)
	for m in SkillDB.milestones():
		t.eq(PerkManager.options({}, "firearms", m).size(), 2, "firearms offers two perks at %d" % m)

func test_descriptions() -> void:
	for id in PerkDB.ids():
		var d := PerkDB.entry(id)
		for r in range(1, PerkDB.max_rank(id) + 1):
			var lines := SkillEffects.describe(PerkDB.effects(id, r), d.get("when", ""))
			t.check(not lines.is_empty() and lines.all(func(l): return l.good), "%s rank %d describes only benefits: %s" % [id, r, str(lines)])

func test_locked_before_the_milestone() -> void:
	var c := _at("firearms", 1)
	t.eq(c.open_perk_choices(), 0, "no choice at level 1")
	t.eq(c.choose_perk("firearms", 2, "quick_hands"), "Needs Firearms 2.", "perk refused")
	c.add_xp("firearms", 175.0)
	t.eq(c.open_perk_choices(), 1, "one choice at level 2")
	t.eq(c.perk_rank("quick_hands"), 0, "nothing is unlocked automatically")
	t.eq(c.choose_perk("firearms", 2, "quick_hands"), "", "perk taken")
	t.eq(c.open_perk_choices(), 0, "choice spent")

func test_paired_choice_is_exclusive() -> void:
	var c := _at("firearms", 10)
	t.eq(c.choose_perk("firearms", 2, "quick_hands"), "", "first of the pair")
	t.eq(c.choose_perk("firearms", 2, "steady_aim"), "Already chosen.", "the other is lost at that milestone")
	t.eq(c.choose_perk("firearms", 4, "steady_aim"), "Not offered at this level.", "and at every other")

func test_ranked_skill_choices() -> void:
	var c := _at("mobility", 8)
	t.check("advanced_traversal" not in PerkManager.options(c.perk_slots, "mobility", 2), "the capstone is not offered early")
	t.eq(c.choose_perk("mobility", 2, "endurance_runner"), "", "new perk")
	t.eq(c.choose_perk("mobility", 4, "endurance_runner"), "", "raised to rank II")
	t.eq(c.perk_rank("endurance_runner"), 2, "rank II")
	t.eq(c.choose_perk("mobility", 6, "endurance_runner"), "Not offered at this level.", "no rank III")
	t.eq(c.choose_perk("mobility", 6, "controlled_landing"), "", "another perk")

func test_mastery_choice() -> void:
	var a := _at("mobility", 10)
	for pair in [[2, "endurance_runner"], [4, "endurance_runner"], [6, "controlled_landing"], [8, "efficient_vaulting"]]:
		a.choose_perk("mobility", pair[0], pair[1])
	var opts := PerkManager.options(a.perk_slots, "mobility", 10)
	opts.sort()
	t.eq(opts, ["advanced_traversal", "controlled_landing", "efficient_vaulting"], "the capstone, or rank II of something owned")
	t.eq(a.choose_perk("mobility", 10, "recovery_technique"), "Not offered at this level.", "not something new")
	t.eq(a.choose_perk("mobility", 10, "advanced_traversal"), "", "mastery taken")
	var b := _at("mobility", 10)
	for pair in [[2, "endurance_runner"], [4, "endurance_runner"], [6, "controlled_landing"], [8, "controlled_landing"]]:
		b.choose_perk("mobility", pair[0], pair[1])
	var left := PerkManager.options(b.perk_slots, "mobility", 10)
	left.sort()
	t.eq(left, ["advanced_traversal", "efficient_vaulting", "recovery_technique"], "with nothing to deepen, something new is the alternative")

func test_every_milestone_always_has_a_choice() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for skill in SkillDB.ids():
		for i in 60:
			var c := _at(skill, 10)
			for m in SkillDB.milestones():
				var opts := PerkManager.options(c.perk_slots, skill, m)
				t.check(opts.size() >= 2, "%s %d offers a real choice" % [skill, m]) if opts.size() < 2 else null
				c.choose_perk(skill, m, opts[rng.randi() % opts.size()], "rifle")
			t.eq(c.open_perk_choices(), 0, "%s can always be completed" % skill) if c.open_perk_choices() != 0 else null

func test_nobody_gets_everything() -> void:
	for skill in SkillDB.ids():
		var c := _at(skill, 10)
		for m in SkillDB.milestones():
			c.choose_perk(skill, m, PerkManager.options(c.perk_slots, skill, m)[0], "rifle")
		var ranks := 0
		var possible := 0
		for p in PerkDB.of_skill(skill):
			ranks += c.perk_rank(p)
			possible += PerkDB.max_rank(p)
		t.check(ranks <= 5 and possible >= 9, "%s: %d of %d perk ranks" % [skill, ranks, possible])

func test_specialist_needs_a_family() -> void:
	var c := _at("firearms", 10)
	t.eq(c.choose_perk("firearms", 10, "specialist"), "Choose a firearm family first.", "needs a family")
	t.eq(c.choose_perk("firearms", 10, "specialist", "crossbow"), "Choose a firearm family first.", "a real one")
	t.eq(c.choose_perk("firearms", 10, "specialist", "rifle"), "", "taken")
	t.eq(c.perk_params.specialist, "rifle", "choice remembered")
	t.eq(c.mod("ads_time_mult"), _at("firearms", 10).mod("ads_time_mult"), "no effect with other firearms")
	c.set_condition("specialty", true)
	t.check(c.mod("ads_time_mult") < _at("firearms", 10).mod("ads_time_mult"), "effect with the chosen one")

func test_every_firearm_has_a_family() -> void:
	for id in ItemDB.items:
		if ItemDB.items[id].has("weapon"):
			t.check(PerkDB.family_of(id) != "", "%s belongs to a family" % id)
	for f in PerkDB.FAMILIES:
		for w in PerkDB.FAMILIES[f].weapons:
			t.check(ItemDB.has(w), "family weapon %s exists" % w)

func test_modifiers_apply_and_stack_by_rank() -> void:
	var c := _at("mobility", 4)
	var base := c.mod("sprint_drain_mult")
	c.choose_perk("mobility", 2, "endurance_runner")
	var one := c.mod("sprint_drain_mult")
	c.choose_perk("mobility", 4, "endurance_runner")
	var two := c.mod("sprint_drain_mult")
	t.check(one < base and two < one, "rank I then rank II (%.3f, %.3f, %.3f)" % [base, one, two])
	t.check(is_equal_approx(two, base * 0.88), "rank II replaces rank I rather than adding to it")

func test_conditional_perk() -> void:
	var c := _at("firearms", 6)
	c.choose_perk("firearms", 6, "combat_reloading")
	var calm := c.mod("reload_time_mult")
	c.set_condition("under_pressure", true)
	t.check(c.mod("reload_time_mult") < calm, "faster under pressure")
	c.set_condition("under_pressure", false)
	t.eq(c.mod("reload_time_mult"), calm, "and back to normal after")

func test_persistence() -> void:
	var c := _at("firearms", 10)
	c.choose_perk("firearms", 2, "quick_hands")
	c.choose_perk("firearms", 10, "specialist", "smg")
	var d := CharacterProgression.new()
	d.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	t.eq(d.perk_slots, c.perk_slots, "choices persist")
	t.eq(d.perk_params, c.perk_params, "so does the chosen family")
	t.eq(d.mod("reload_time_mult"), c.mod("reload_time_mult"), "and their effects")

func test_illegal_saved_perks_are_dropped() -> void:
	var c := CharacterProgression.new()
	c.from_dict({"skills": {"firearms": {"total_xp": SkillDB.xp_for_level(4)}},
		"perks": {"firearms": {"2": "quick_hands", "4": "quick_hands", "6": "controlled_fire", "3": "recoil_control"}, "mobility": {"2": "lightfoot"}, "magic": {"2": "fireball"}}})
	t.eq(c.perk_slots, {"firearms": {"2": "quick_hands"}}, "only the legal choice survives")
	c.from_dict({"perks": {"firearms": {"2": "quick_hands"}}})
	t.eq(c.perk_slots, {}, "a perk above the skill's level is dropped")
	c.from_dict({"perks": "broken", "perk_params": 3})
	t.eq(c.perk_slots, {}, "malformed data is ignored")
