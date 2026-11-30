extends RefCounted
## XP awards: validity, anti-farming, caps and multipliers.

var t

func _c() -> CharacterProgression:
	return CharacterProgression.new()

func test_meaningful_actions_pay() -> void:
	for id in SkillDB.data().events:
		var c := _c()
		var got := c.award(id, {"source": "a"})
		t.check(got > 0.0, "%s pays" % id)
		t.eq(SkillProgression.total(c.skills, SkillDB.event(id).skill), got, "%s pays into its own skill" % id)

func test_invalid_awards_are_rejected() -> void:
	var c := _c()
	t.eq(c.award("no_such_event", {"source": "a"}), 0.0, "unknown event")
	t.eq(c.award("treat", {"scale": 0.0}), 0.0, "an action that achieved nothing")
	t.eq(c.award("treat", {"scale": -3.0}), 0.0, "negative scale")
	t.eq(c.award("treat", {"scale": NAN}), 0.0, "NaN scale")
	t.eq(c.award("treat", {"scale": INF}), 0.0, "infinite scale")
	t.eq(c.award("search"), 0.0, "an event about a target needs one")
	t.eq(c.add_xp("telepathy", 10.0), 0.0, "unknown skill")
	t.eq(c.add_xp("firearms", -5.0), 0.0, "negative XP")
	t.eq(c.add_xp("firearms", NAN), 0.0, "NaN XP")
	t.eq(c.to_dict().skills, SkillProgression.new_state(), "none of it changed anything")

func test_scale_is_bounded() -> void:
	var a := _c()
	var b := _c()
	t.eq(a.award("treat", {"scale": 1000.0}), b.award("treat", {"scale": SkillProgression.MAX_SCALE}), "no caller can inflate an award")

func test_one_target_pays_a_limited_number_of_times() -> void:
	var c := _c()
	t.check(c.award("search", {"source": "box1"}) > 0.0, "first search pays")
	t.eq(c.award("search", {"source": "box1"}), 0.0, "searching it again does not")
	t.check(c.award("search", {"source": "box2"}) > 0.0, "another container does")
	var hits := 0
	for i in 20:
		if c.award("gun_hit", {"source": "runner"}) > 0.0:
			hits += 1
	t.eq(hits, int(SkillDB.event("gun_hit").per_source), "shooting one target stops paying")

func test_repetition_pays_less_and_is_capped() -> void:
	for id in SkillDB.data().events:
		var e := SkillDB.event(id)
		var c := _c()
		var last := INF
		var total := 0.0
		for i in 2000:
			var got := c.award(id, {"source": str(i)})
			t.check(got <= last + 0.0001, "%s never pays more for repetition" % id) if i < 4 else null
			last = got
			total += got
		t.check(total <= float(e.cap) + 0.01, "%s stops at its per-raid cap (%.0f of %.0f)" % [id, total, e.cap])

func test_a_raid_cannot_max_a_skill() -> void:
	for skill in SkillDB.ids():
		var most := 0.0
		for e in SkillDB.data().events.values():
			if e.skill == skill:
				most += float(e.cap)
		t.check(most * SkillDB.num("xp_mult_cap") < SkillDB.max_xp() * 0.35, "%s: the most one raid can pay (%.0f) is a fraction of the curve" % [skill, most])

func test_new_raid_resets_the_record_but_not_the_skill() -> void:
	var c := _c()
	c.award("search", {"source": "box1"})
	var xp := SkillProgression.total(c.skills, "scavenging")
	c.begin_raid()
	t.eq(SkillProgression.total(c.skills, "scavenging"), xp, "XP is kept")
	t.check(c.award("search", {"source": "box1"}) > 0.0, "the container pays again next raid")

func test_one_time_events_stay_spent() -> void:
	var c := _c()
	t.check(c.award("research", {"source": "ex7_notes"}) > 0.0, "a record teaches once")
	c.begin_raid()
	t.eq(c.award("research", {"source": "ex7_notes"}), 0.0, "and not in a later raid")
	var d := CharacterProgression.new()
	d.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	d.begin_raid()
	t.eq(d.award("research", {"source": "ex7_notes"}), 0.0, "nor after reloading")

func test_reloading_does_not_reset_the_record() -> void:
	var c := _c()
	c.award("search", {"source": "box1"})
	var d := CharacterProgression.new()
	d.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	t.eq(d.award("search", {"source": "box1"}), 0.0, "save and reload can't be used to farm")

func test_pressure_pays_more() -> void:
	var calm := _c()
	var hunted := _c()
	hunted.set_condition("under_pressure", true)
	t.check(is_equal_approx(hunted.award("gun_kill", {"source": "a"}), calm.award("gun_kill", {"source": "a"}) * 1.5), "weapon use under pressure teaches more")

func test_multiplier_is_capped() -> void:
	var c := _c()
	t.eq(c.xp_mult("firearms"), 1.0, "no multiplier by default")
	var d: Dictionary = SkillDB.data().duplicate(true)
	d.books.xp_mult = 50.0
	SkillDB.override(d)
	c.study["read"] = [SkillDB.book_id("firearms", 1)]
	t.eq(c.xp_mult("firearms"), 3.0, "never above the cap")
	SkillDB.override({})
	t.eq(c.xp_mult("firearms"), 2.0, "a volume doubles XP in its range")
	t.eq(c.xp_mult("medicine"), 1.0, "only for its own skill")

func test_signals_report_what_happened() -> void:
	var c := _c()
	var seen := {"xp": 0.0, "levels": []}
	c.xp_gained.connect(func(_s, n): seen.xp += n)
	c.leveled.connect(func(_s, lv): seen.levels.append(lv))
	c.add_xp("firearms", 300.0)
	t.eq(seen.xp, 300.0, "gain reported")
	t.eq(seen.levels, [1, 2], "each level reported")
	c.add_xp("firearms", 1000000.0)
	t.eq(c.add_xp("firearms", 10.0), 0.0, "nothing to gain at the top")
	t.eq(c.award("gun_kill", {"source": "z"}), 0.0, "and events pay nothing")

func test_survivors_are_independent() -> void:
	var a := _c()
	var b := _c()
	a.award("search", {"source": "box1"})
	t.eq(SkillProgression.total(b.skills, "scavenging"), 0.0, "one survivor's XP is not shared")
	t.check(b.award("search", {"source": "box1"}) > 0.0, "and neither is the anti-farming record")

func test_neutral_survivor() -> void:
	var n := CharacterProgression.of(null)
	t.check(n.neutral, "no actor gives a neutral survivor")
	t.eq(n.award("search", {"source": "x"}), 0.0, "who learns nothing")
	t.eq(n.add_xp("firearms", 50.0), 0.0, "by any route")
	for key in SkillEffects.KEYS:
		t.eq(n.mod(key), SkillEffects.default_value(key), "%s is neutral" % key)
	t.check(CharacterProgression.of(Node.new()).neutral, "an actor without progression is neutral")
