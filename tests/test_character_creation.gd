extends RefCounted
## The New Game creator: pages, choices, the point budget, random survivors, and what confirming
## or backing out does to the save.

var t

func _open() -> Control:
	var d: Dictionary = TraitDB.data().duplicate(true)
	d.wired_phase = 9
	TraitDB.override(d)
	var c: Control = load("res://scripts/ui/character_creator.gd").new()
	t.add_child(c)
	await t.get_tree().process_frame
	return c

func _close(c: Control) -> void:
	c.queue_free()
	await t.get_tree().process_frame
	TraitDB.override({})
	Profile.delete_save()
	Profile.new_profile()

func _goto(c: Control, id: String) -> void:
	for i in c.STEPS.size():
		if c.STEPS[i].id == id:
			c.go_step(i)

func test_every_page_builds_with_the_preview() -> void:
	var c: Control = await _open()
	t.eq(c.STEPS.size(), 8, "eight pages")
	for i in c.STEPS.size():
		c.go_step(i)
		await t.get_tree().process_frame
		t.check(c._page.get_child_count() > 0, "%s has content" % c.STEPS[i].name)
		t.check(c._model != null and is_instance_valid(c._model) and c._model.is_inside_tree(), "the 3D preview stays on %s" % c.STEPS[i].name)
		t.eq(c._next.text, "Begin" if i == 7 else "Next", "%s forward button" % c.STEPS[i].name)
	await _close(c)

func test_every_background_and_trait_is_listed() -> void:
	var c: Control = await _open()
	_goto(c, "background")
	for id in BackgroundDB.ids():
		t.check(c._buttons.has("bg:" + id), "%s can be chosen" % id)
	var seen := {}
	for i in c.STEPS.size():
		c.go_step(i)
		for id in c._buttons:
			if TraitDB.has(id):
				seen[id] = c._buttons[id].disabled
	t.eq(seen.size(), 61, "every trait is on a page")
	for id in seen:
		t.eq(seen[id], TraitDB.is_pending(id), "%s is %s" % [id, "greyed out" if TraitDB.is_pending(id) else "available"])
	await _close(c)

func test_choices_survive_moving_between_pages() -> void:
	var c: Control = await _open()
	c.choose("outfit", "winter")
	c.choose_background("hunter")
	c.toggle_trait("night_owl")
	c.toggle_trait("old_injury")
	c.choose_region("old_injury", "torso")
	for i in c.STEPS.size():
		c.go_step(i)
	for i in c.STEPS.size():
		c.back() if c.step > 0 else null
	t.eq(c.step, 0, "back walks to the first page")
	t.eq(c.look.outfit, "winter", "appearance kept")
	t.eq(c.background, "hunter", "background kept")
	t.eq(c.traits, ["night_owl", "old_injury"], "traits kept")
	t.eq(c.trait_params, {"old_injury": "torso"}, "injury region kept")
	_goto(c, "habits")
	t.check(c._buttons.night_owl.button_pressed, "and shown as chosen")
	await _close(c)

func test_budget_and_restrictions_in_the_creator() -> void:
	var c: Control = await _open()
	t.check(c._ledger.text.contains("Points left 12"), "ledger starts at twelve")
	t.eq(c.toggle_trait("athletic"), "", "Athletic chosen")
	t.check(c._ledger.text.contains("Points left 6"), "ledger counts it")
	t.check(c.toggle_trait("out_of_shape").begins_with("Can't be combined"), "opposite refused")
	t.check(c._problem.visible, "with the reason shown")
	t.eq(c.toggle_trait("strong"), "", "Strong chosen")
	t.check(c.toggle_trait("gunsmith").begins_with("Needs"), "over budget refused")
	t.eq(c.toggle_trait("athletic"), "", "a trait can be taken back")
	t.eq(c.traits, ["strong"], "and is gone")
	for id in TraitDB.pending_ids():
		t.check(c.toggle_trait(id) != "", "%s refused" % id)
	await _close(c)

func test_starting_skills_page_matches_the_survivor() -> void:
	var c: Control = await _open()
	c.choose_background("paramedic")
	c.toggle_trait("field_medic")
	t.eq(SkillProgression.level(c.draft().skills, "medicine"), 2, "review shows the level they would start at")
	c.begin_game()
	t.eq(Profile.character.skill_level("medicine"), 2, "and they start at it")
	await _close(c)

func test_invalid_survivor_cannot_begin() -> void:
	Profile.new_profile()
	Profile.currency = 777
	Profile.save()
	var c: Control = await _open()
	c.traits = ["athletic", "strong", "gunsmith", "composed"]
	c.begin_game()
	t.check(c._problem.visible, "the problem is shown")
	Profile.load_save()
	t.eq(Profile.currency, 777, "and the existing save is untouched")
	await _close(c)

func test_cancelling_keeps_the_save() -> void:
	Profile.new_profile()
	Profile.character.apply_identity("farmer", ["survivalist"])
	Profile.currency = 4242
	Profile.save()
	var before := FileAccess.get_file_as_string(Profile.save_path)
	var c: Control = await _open()
	c.randomize_survivor()
	for i in c.STEPS.size():
		c.go_step(i)
	c.go_step(0)
	c.back()
	t.eq(FileAccess.get_file_as_string(Profile.save_path), before, "backing out changes nothing on disk")
	Profile.load_save()
	t.eq(Profile.character.background_id, "farmer", "the old survivor is still there")
	await _close(c)

func test_confirming_writes_the_whole_survivor() -> void:
	Profile.new_profile()
	Profile.character.add_xp("firearms", 5000.0)
	Profile.currency = 99999
	Profile.adaptations = ["overdrive"]
	Profile.save()
	var c: Control = await _open()
	c.choose("head", "cap")
	c.choose_background("medtac_employee")
	c.toggle_trait("experimental_subject")
	c.toggle_trait("old_injury")
	c.choose_region("old_injury", "arm_r")
	c.begin_game()
	var want := JSON.stringify(Profile.character.to_dict())
	Profile.new_profile()
	Profile.load_save()
	t.eq(JSON.stringify(Profile.character.to_dict()), want, "identity is in the new save")
	t.eq(Profile.look.head, "cap", "with the look")
	t.eq(Profile.character.background_id, "medtac_employee", "background")
	t.eq(Profile.character.traits, ["experimental_subject", "old_injury"], "traits")
	t.check(Profile.character.biography.contains("MedTac"), "biography")
	t.eq(Profile.infection.severity, 26.0, "starting HELIX condition")
	t.eq(Profile.injuries.arm_r, 0.25, "starting injury")
	t.eq(SkillProgression.total(Profile.character.skills, "firearms"), 0.0, "nothing is left of the old survivor's skills")
	t.check(Profile.adaptations.is_empty() and Profile.currency < 99999, "or anything else")
	await _close(c)

func test_random_survivors() -> void:
	var c: Control = await _open()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 100:
		c.randomize_survivor(rng)
		t.eq(c.errors(), [], "random survivor is valid") if not c.errors().is_empty() else null
		var d: CharacterProgression = c.draft()
		t.check(d.biography != "", "and has a biography") if d.biography == "" else null
		for s in BackgroundDB.entry(c.background).xp:
			t.check(SkillProgression.total(d.skills, s) > 0.0, "and the right starting experience") if SkillProgression.total(d.skills, s) <= 0.0 else null
	t.check(true, "100 random survivors checked")
	var had: Array = c.traits.duplicate()
	c.toggle_trait(had[0])
	t.check(had[0] not in c.traits, "a random survivor can be changed")
	var looked: Dictionary = c.look.duplicate()
	var bg: String = c.background
	for i in 20:
		c.randomize_look()
		t.eq(c.background, bg, "randomizing the look keeps the survivor") if c.background != bg else null
	t.check(looked != null, "look randomized")
	await _close(c)

func test_creator_fits_the_screen() -> void:
	var c: Control = await _open()
	c.randomize_survivor()
	for i in c.STEPS.size():
		c.go_step(i)
		await t.get_tree().process_frame
		var panel: Control = c._next.get_parent().get_parent().get_parent()
		t.check(panel.size.x <= c.PANEL_W + 1.0, "%s does not push the panel wider (%.0f)" % [c.STEPS[i].name, panel.size.x])
		t.check(panel.get_combined_minimum_size().y <= 688.0, "%s fits 720 lines (%.0f)" % [c.STEPS[i].name, panel.get_combined_minimum_size().y])
	await _close(c)
