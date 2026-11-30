extends RefCounted
## Trait exclusions, prerequisites, availability, saved-data handling and random builds.

var t

func test_mutual_exclusion() -> void:
	for pair in [["athletic", "out_of_shape"], ["strong", "frail"], ["keen_hearing", "hard_of_hearing"], ["eagle_eyed", "poor_eyesight"],
			["steady_hands", "tremors"], ["enduring", "slow_recovery"], ["pain_tolerant", "high_pain_threshold"], ["pack_rat", "minimalist"],
			["field_medic", "medical_knowledge"], ["previous_patient", "experimental_subject"], ["situational_awareness", "tunnel_vision"]]:
		for order in [pair, [pair[1], pair[0]]]:
			if not TraitDB.is_selectable(order[0]) or not TraitDB.is_selectable(order[1]):
				continue
			t.check(TraitManager.blocker([order[0]], order[1]).begins_with("Can't be combined"), "%s blocks %s" % order)
		t.check(not TraitManager.validate(pair).is_empty(), "%s with %s is invalid" % pair)

func test_no_duplicates() -> void:
	t.eq(TraitManager.blocker(["combat_trained"], "combat_trained"), "Already chosen.", "a trait can't be taken twice")
	t.check("\n".join(TraitManager.validate(["combat_trained", "combat_trained"])).contains("twice"), "nor confirmed twice")

func test_unknown_traits() -> void:
	t.eq(TraitManager.blocker([], "wizard"), "Unknown trait.", "unknown trait refused")
	t.check(not TraitManager.validate(["wizard"]).is_empty(), "and invalid")
	t.eq(TraitManager.sanitize(["wizard", "combat_trained"]), ["combat_trained"], "and dropped from saves")

func test_pending_traits_cannot_be_had_by_any_route() -> void:
	for id in TraitDB.pending_ids():
		t.check(TraitManager.blocker([], id).contains("Not available yet: needs"), "%s can't be picked and says why" % id)
		t.check(not TraitManager.validate([id]).is_empty(), "%s can't be confirmed" % id)
		t.eq(TraitManager.sanitize([id]), [], "%s can't be loaded" % id)
		t.check(id not in TraitDB.selectable(), "%s is not offered" % id)

func test_unwired_traits_are_unavailable() -> void:
	var d: Dictionary = TraitDB.data().duplicate(true)
	d.wired_phase = 2
	TraitDB.override(d)
	t.check(not TraitDB.is_selectable("athletic"), "a trait whose phase isn't wired can't be picked")
	t.check(TraitDB.is_selectable("combat_trained"), "one that is, can")
	TraitDB.override({})

func test_prerequisites() -> void:
	var d: Dictionary = TraitDB.data().duplicate(true)
	d.traits.combat_trained["requires"] = ["survivalist"]
	TraitDB.override(d)
	t.eq(TraitManager.blocker([], "combat_trained"), "Requires Survivalist.", "prerequisite enforced")
	t.eq(TraitManager.blocker(["survivalist"], "combat_trained"), "", "and satisfied")
	t.check(not TraitManager.validate(["combat_trained"]).is_empty(), "a selection missing it is invalid")
	t.eq(TraitManager.sanitize(["combat_trained"]), [], "and dropped from saves")
	TraitDB.override({})

func test_background_conflicts() -> void:
	var d: Dictionary = TraitDB.data().duplicate(true)
	d.wired_phase = 9
	TraitDB.override(d)
	t.eq(TraitManager.blocker([], "frail", "construction_worker"), "Doesn't fit a Construction Worker.", "conflicting background")
	t.eq(TraitManager.blocker([], "frail", "office_worker"), "", "compatible background")
	t.check(not TraitManager.validate(["frail"], "construction_worker").is_empty(), "invalid when confirmed")
	TraitDB.override({})

func test_sanitize() -> void:
	t.eq(TraitManager.sanitize(null), [], "no data")
	t.eq(TraitManager.sanitize("athletic"), [], "wrong type")
	t.eq(TraitManager.sanitize([1, null, {}, "field_medic"]), ["field_medic"], "wrong element types")
	t.eq(TraitManager.sanitize(["field_medic", "field_medic"]), ["field_medic"], "repeats")
	t.eq(TraitManager.sanitize(["field_medic", "medical_knowledge"]), ["field_medic"], "the later of two that conflict is dropped")
	var rich := ["combat_trained", "field_medic", "survivalist", "researcher", "mechanically_inclined"]
	t.eq(TraitManager.sanitize(rich), rich, "a rebalanced budget never takes traits from an existing survivor")

func test_trait_choices_are_sanitized() -> void:
	var d: Dictionary = TraitDB.data().duplicate(true)
	d.wired_phase = 9
	TraitDB.override(d)
	t.eq(TraitManager.sanitize_params({"old_injury": "arm_r"}, ["old_injury"]), {"old_injury": "arm_r"}, "valid region kept")
	t.eq(TraitManager.sanitize_params({"old_injury": "tail"}, ["old_injury"]), {"old_injury": "leg_l"}, "invalid region replaced")
	t.eq(TraitManager.sanitize_params({"old_injury": "arm_r"}, []), {}, "dropped without the trait")
	TraitDB.override({})

func test_random_builds_are_always_valid() -> void:
	var d: Dictionary = TraitDB.data().duplicate(true)
	d.wired_phase = 9
	TraitDB.override(d)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var bad := 0
	var empty := 0
	var seen := {}
	var bgs := {}
	for i in 2000:
		var b := TraitManager.random_build(rng)
		bgs[b.background] = true
		if not TraitManager.validate(b.traits, b.background).is_empty() or not BackgroundDB.has(b.background):
			bad += 1
		if b.traits.is_empty():
			empty += 1
		for id in b.traits:
			seen[id] = true
	t.eq(bad, 0, "2,000 random survivors are all valid")
	t.eq(empty, 0, "and all have traits")
	t.eq(bgs.size(), 15, "every background comes up")
	t.eq(seen.size(), TraitDB.selectable().size(), "every selectable trait comes up")
	TraitDB.override({})

func test_random_build_is_deterministic() -> void:
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 77
	b.seed = 77
	t.eq(TraitManager.random_build(a), TraitManager.random_build(b), "the same seed gives the same survivor")

func test_random_build_can_leave_out_starting_states() -> void:
	var d: Dictionary = TraitDB.data().duplicate(true)
	d.wired_phase = 9
	TraitDB.override(d)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var found := false
	for i in 500:
		for id in TraitManager.random_build(rng, false).traits:
			found = found or TraitDB.entry(id).get("start_state", false)
	t.check(not found, "no trait that alters starting HELIX or injuries")
	TraitDB.override({})
