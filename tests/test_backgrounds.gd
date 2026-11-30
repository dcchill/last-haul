extends RefCounted
## Backgrounds, starting experience and biographies.

var t

func test_catalog() -> void:
	BackgroundDB.override({})
	BackgroundDB.data()
	t.eq(BackgroundDB.validate(), [], "backgrounds.json validates")
	t.eq(BackgroundDB.ids().size(), 15, "fifteen backgrounds")
	var want := {"military_veteran": ["firearms", "fieldcraft"], "police_officer": ["firearms", "fieldcraft"], "paramedic": ["medicine", "biology"],
		"mechanic": ["maintenance", "engineering"], "electrician": ["engineering", "maintenance"], "hunter": ["fieldcraft", "firearms"],
		"construction_worker": ["maintenance", "mobility"], "security_guard": ["fieldcraft", "firearms"], "scientist": ["biology", "medicine"],
		"warehouse_worker": ["scavenging", "survival"], "criminal": ["fieldcraft", "scavenging"], "farmer": ["survival", "maintenance"],
		"driver": ["survival", "mobility"], "medtac_employee": ["biology", "medicine"], "office_worker": ["scavenging"]}
	for id in want:
		t.eq(BackgroundDB.entry(id).get("xp", {}).keys(), want[id], "skills of %s" % id)

func test_starting_skills() -> void:
	for id in BackgroundDB.ids():
		var s := CharacterProgression.preview(id, [])
		var xp: Dictionary = BackgroundDB.entry(id).xp
		for skill in SkillDB.ids():
			t.eq(SkillProgression.total(s, skill), float(xp.get(skill, 0.0)), "%s starts with the right %s" % [id, skill])
			t.check(SkillProgression.level(s, skill) <= 1, "%s is a modest start in %s" % [id, skill])

func test_backgrounds_do_not_lock_anything() -> void:
	for bg in BackgroundDB.ids():
		for tid in ["combat_trained", "researcher", "field_medic", "survivalist", "mechanically_inclined"]:
			t.eq(TraitManager.blocker([], tid, bg), "", "%s may take %s" % [bg, tid])
		var c := CharacterProgression.new()
		c.apply_identity(bg, [])
		for skill in SkillDB.ids():
			t.check(c.add_xp(skill, 10.0) > 0.0, "%s can learn %s" % [bg, skill])

func test_unusual_combination() -> void:
	var c := CharacterProgression.new()
	c.apply_identity("scientist", ["combat_trained"])
	t.eq(c.skill_level("firearms"), 1, "a scientist can be a combat specialist")
	t.eq(c.skill_level("biology"), 1, "and is still a scientist")

func test_background_and_trait_experience_add_up_to_the_cap() -> void:
	var c := CharacterProgression.new()
	c.apply_identity("paramedic", ["field_medic"])
	t.eq(SkillProgression.total(c.skills, "medicine"), 275.0, "background and trait add")
	t.eq(c.skill_level("medicine"), 2, "level 2 is the most anyone starts with")

func test_suggested_traits_are_compatible() -> void:
	for id in BackgroundDB.ids():
		t.check(not BackgroundDB.suits(id).is_empty(), "%s suggests traits" % id)
		for tid in BackgroundDB.suits(id):
			t.check(tid not in BackgroundDB.entry(id).get("conflicts", []) and not TraitDB.is_pending(tid), "%s can take its suggested %s" % [id, tid])

func test_unknown_background() -> void:
	var c := CharacterProgression.new()
	c.apply_identity("astronaut", [])
	t.eq(c.background_id, "", "unknown background is not applied")
	t.eq(c.skills, SkillProgression.new_state(), "and gives nothing")
	c.from_dict({"background": "astronaut"})
	t.eq(c.background_id, "", "nor loaded")

func test_knowledge() -> void:
	var c := CharacterProgression.new()
	c.apply_identity("medtac_employee", [])
	t.check(c.knows("medtac"), "a MedTac employee recognizes MedTac equipment")
	t.check(not c.knows("tracking"), "but not tracks")

func test_biographies() -> void:
	t.eq(Biography.generate("", []), "", "no record, no biography")
	var seen := {}
	for id in BackgroundDB.ids():
		var b := Biography.generate(id, [])
		t.check(b.length() > 20 and not seen.has(b), "%s has its own biography" % id)
		seen[b] = true
	var a := Biography.generate("office_worker", ["disciplined", "locksmith", "night_owl", "old_injury"], {"old_injury": "leg_l"})
	for part in ["An office worker", "quieter", "patience", "after dark", "left leg"]:
		t.check(a.contains(part), "biography mentions: %s" % part)
	t.check(not a.contains("{"), "no unfilled template")
	t.eq(a, Biography.generate("office_worker", ["disciplined", "locksmith", "night_owl", "old_injury"], {"old_injury": "leg_l"}), "same survivor, same biography")

func test_biographies_invent_no_lore() -> void:
	# Fragments are about the survivor only: no proper names except MedTac, and no one else.
	var text := []
	for s: Dictionary in Biography.SECTIONS:
		text.append_array(s.values())
	for id in BackgroundDB.ids():
		text.append(BackgroundDB.entry(id).bio)
	for line: String in text:
		for word in ["Halden", "Holt", "Varga", "Marta", "Mara", "Ilves", "HELIX", "Zone 3"]:
			t.check(not line.contains(word), "no named people or places: %s" % line)

func test_random_survivors_have_biographies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 100:
		var b := TraitManager.random_build(rng)
		t.check(Biography.generate(b.background, b.traits, b.params).length() > 20, "biography generated")
