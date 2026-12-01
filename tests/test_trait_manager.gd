extends RefCounted
## Trait catalog and the point economy.

var t

func test_catalog() -> void:
	TraitDB.override({})
	TraitDB.data()
	t.eq(TraitDB.validate(), [], "traits.json validates")
	t.eq(TraitDB.ids().size(), 63, "the whole catalog is defined")
	t.eq(TraitDB.categories().size(), 6, "six categories")
	var counts := {}
	for id in TraitDB.ids():
		var cat: String = TraitDB.entry(id).category
		counts[cat] = int(counts.get(cat, 0)) + 1
	t.eq(counts, {"physical": 12, "sensory": 9, "psychological": 12, "lifestyle": 10, "professional": 12, "medical": 8}, "traits per category")
	t.eq(TraitDB.pending_ids().size(), 14, "pending traits")

func test_specified_costs() -> void:
	var want := {"athletic": -6, "strong": -5, "nimble": -4, "enduring": -5, "steady_hands": -4, "pain_tolerant": -5, "frail": 5, "out_of_shape": 5,
		"clumsy": 3, "tremors": 5, "slow_recovery": 4, "bad_knees": 4, "keen_hearing": -4, "eagle_eyed": -4, "situational_awareness": -5, "night_vision": -5,
		"tunnel_vision": 4, "hard_of_hearing": 4, "poor_eyesight": 4, "light_sensitive": 3, "easily_distracted": 3, "composed": -5, "fearless": -5,
		"disciplined": -4, "observant": -4, "resourceful": -5, "anxious": 4, "claustrophobic": 4, "hemophobic": 3, "paranoid": 3, "nightmares": 4,
		"night_owl": -3, "early_riser": -3, "pack_rat": -4, "minimalist": -3, "fast_reader": -3, "slow_reader": 3, "smoker": 3, "coffee_dependent": 3,
		"heavy_sleeper": 0, "light_sleeper": 0, "gunsmith": -5, "combat_trained": -5, "field_medic": -5, "mechanically_inclined": -5, "electrician": -4,
		"locksmith": -4, "hunter": -4, "survivalist": -5, "scavenger": -4, "researcher": -5, "construction_experience": -4, "former_security": -4,
		"medtac_insider": -5, "previous_patient": 0, "experimental_subject": 0, "chronic_illness": 5, "old_injury": 4, "high_pain_threshold": -4,
		"medication_dependent": 4, "medical_knowledge": -5, "four_leaf_clover": -20, "no_leaf_clover": 15}
	t.eq(want.size(), 63, "every trait is checked")
	for id in want:
		t.eq(TraitDB.cost(id), int(want[id]), "cost of %s" % id)

func test_benefits_spend_points() -> void:
	t.eq(TraitManager.points_left([]), 12, "twelve points to start")
	t.eq(TraitManager.points_left(["athletic"]), 6, "Athletic costs six")
	t.eq(TraitManager.points_left(["athletic", "strong"]), 1, "costs add up")
	t.eq(TraitManager.validate(["athletic"]), [], "points may be left unspent")

func test_drawbacks_refund_points() -> void:
	t.eq(TraitManager.points_left(["tremors"]), 17, "Tremors refunds five")
	t.eq(TraitManager.points_left(["tremors", "athletic"]), 11, "which can be spent")
	t.eq(TraitManager.points_left(["four_leaf_clover"]), -8, "Four Leaf Clover costs twenty")
	t.eq(TraitManager.refunded(["no_leaf_clover"]), 15, "No Leaf Clover refunds fifteen")
	t.eq(TraitManager.points_left(["no_leaf_clover"]), 27, "No Leaf Clover adds fifteen points")
	t.eq(TraitManager.refunded(["tremors", "frail", "bad_knees", "hard_of_hearing"]), 15, "refunds stop at the new cap")

func test_budget_is_enforced() -> void:
	var full := ["athletic", "strong"]
	t.check(TraitManager.blocker(full, "nimble").begins_with("Needs 3 more points"), "can't overspend")
	t.check(not TraitManager.validate(full + ["nimble"]).is_empty(), "nor confirm an overspent survivor")
	t.eq(TraitManager.blocker(full + ["clumsy"], "pack_rat"), "", "a drawback pays for another benefit")
	t.check(not TraitManager.blocker(["four_leaf_clover"], "no_leaf_clover").is_empty(), "opposing luck traits can't be combined")

func test_drawback_limit() -> void:
	var four := ["tremors", "frail", "bad_knees", "hard_of_hearing"]
	t.eq(TraitManager.validate(four), [], "four drawbacks are allowed")
	t.check(TraitManager.blocker(four, "poor_eyesight").begins_with("No more than 4"), "a fifth is not")
	t.check(not TraitManager.validate(four + ["poor_eyesight"]).is_empty(), "nor confirmed")

func test_every_live_trait_says_what_it_does() -> void:
	for id in TraitDB.ids():
		var lines := TraitDB.describe(id)
		if TraitDB.is_pending(id):
			t.eq(lines, [], "%s claims no effect while pending" % id)
			continue
		t.check(not lines.is_empty(), "%s lists its effects" % id)
		if TraitDB.cost(id) < 0:
			t.check(lines.all(func(l): return l.good), "%s is all benefit: %s" % [id, str(lines)])
		elif TraitDB.cost(id) > 0:
			t.check(lines.all(func(l): return not l.good), "%s is all drawback: %s" % [id, str(lines)])

func test_validate_catches_bad_data() -> void:
	var d: Dictionary = TraitDB.data().duplicate(true)
	d.traits.athletic.effects["made_up"] = 2
	d.traits.strong.erase("effects")
	d.traits.nimble.excludes = []
	d.traits.composed["effects"] = {"sway_mult": 0.9}
	TraitDB.override(d)
	var errs := "\n".join(TraitDB.validate())
	for want in ["made_up", "strong: selectable but does nothing", "not the other way round", "composed: pending but defines an effect"]:
		t.check(errs.contains(want), "reports: %s" % want)
	TraitDB.override({})
