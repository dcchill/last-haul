extends RefCounted
## Training volumes: their items, where they are found, and what reading one does.

var t

func _reader(skill := "", level := 0) -> CharacterProgression:
	var c := CharacterProgression.new()
	if skill != "":
		c.add_xp(skill, SkillDB.xp_for_level(level))
	return c

func test_every_volume_exists() -> void:
	var n := 0
	for s in SkillDB.ids():
		for v in range(1, 6):
			var id := SkillDB.book_id(s, v)
			t.check(ItemDB.has(id), "%s exists" % id)
			t.check(ItemIcons.small(id) != null and ItemIcons.large(id) != null, "%s has art" % id)
			t.check(ItemStack.create(id) != null, "%s can be carried" % id)
			n += 1
	t.eq(n, 50, "fifty volumes")
	t.eq(SkillDB.volumes().map(func(v): return [int(v.min), int(v.max)]), [[0, 2], [3, 4], [5, 6], [7, 8], [9, 9]], "volume ranges cover every level once")

func test_volumes_are_found_where_they_belong() -> void:
	var found := {}
	for table in SkillDB.books().loot:
		t.check(ItemDB.loot_tables.has(table), "%s is a real loot table" % table)
		var total := 0.0
		var books := 0.0
		for e in ItemDB.loot_tables[table].entries:
			total += float(e[1])
			if String(e[0]).begins_with("book_"):
				books += float(e[1])
				found[e[0]] = true
		t.check(books / total <= 0.13, "%s: volumes are an occasional find (%.0f%%)" % [table, books / total * 100.0])
	t.eq(found.size(), 50, "every volume can be found")

func test_reading_doubles_learning_in_range() -> void:
	var c := _reader()
	t.eq(c.read_book("book_firearms_1"), "", "read")
	t.eq(c.skill_level("firearms"), 0, "reading grants no level")
	t.eq(SkillProgression.total(c.skills, "firearms"), 0.0, "or experience")
	var plain := _reader()
	t.eq(c.award("gun_kill", {"source": "a"}), plain.award("gun_kill", {"source": "a"}) * 2.0, "but doubles what practice teaches")
	c.add_xp("firearms", SkillDB.xp_for_level(3))
	t.eq(c.xp_mult("firearms"), 1.0, "until its range is passed")
	t.eq(c.xp_mult("medicine"), 1.0, "and only in its own skill")

func test_range_is_enforced() -> void:
	t.check(_reader().read_blocker("book_medicine_2").begins_with("Too advanced"), "too advanced")
	t.check(_reader("medicine", 3).read_blocker("book_medicine_1").begins_with("You already know"), "too basic")
	t.eq(_reader("medicine", 3).read_blocker("book_medicine_2"), "", "just right")
	t.eq(_reader("medicine", 9).read_blocker("book_medicine_5"), "", "the last volume serves level 9")
	t.check(_reader().read_blocker("med_kit") != "", "not everything can be read")
	t.check(_reader().read_blocker("book_telepathy_1") != "", "unknown volume")

func test_one_volume_per_deployment() -> void:
	var c := _reader()
	t.eq(c.read_book("book_firearms_1"), "", "first")
	t.check(c.read_book("book_medicine_1").begins_with("No time"), "no time for a second")
	c.begin_raid()
	t.eq(c.read_book("book_medicine_1"), "", "until after the next deployment")
	t.eq(c.read_book("book_medicine_1"), "You have already read this.", "a volume is read once")
	for i in 10:
		c.begin_raid()
	t.eq(c.read_book("book_survival_1"), "", "time")
	t.check(c.read_book("book_mobility_1") != "", "does not pile up")

func test_reading_speed_traits() -> void:
	var fast := _reader()
	fast.apply_identity("", ["fast_reader"])
	t.eq(fast.read_book("book_firearms_1"), "", "a fast reader reads one")
	t.eq(fast.read_book("book_medicine_1"), "", "and another")
	t.check(fast.read_book("book_survival_1") != "", "but not a third")
	var slow := _reader()
	slow.apply_identity("", ["slow_reader"])
	t.eq(slow.read_book("book_firearms_1"), "", "a slow reader starts with time for one")
	slow.begin_raid()
	t.check(slow.read_book("book_medicine_1") != "", "one deployment is not enough for the next")
	slow.begin_raid()
	t.eq(slow.read_book("book_medicine_1"), "", "two are")

func test_reading_persists() -> void:
	var c := _reader()
	c.read_book("book_biology_1")
	var d := CharacterProgression.new()
	d.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	t.eq(d.xp_mult("biology"), 2.0, "what was read is remembered")
	t.check(d.read_book("book_firearms_1") != "", "and reloading doesn't give the time back")
	d.from_dict({"study": {"read": ["book_biology_1", "book_biology_1", "nonsense", 7], "credit": 99}})
	t.eq(d.study.read, ["book_biology_1"], "bad entries are dropped")
	t.check(float(d.study.credit) <= 2.0, "credit is bounded")

func test_volumes_are_not_swept_up_as_salvage() -> void:
	Profile.new_profile()
	Profile.stash.add_auto(ItemStack.create("book_biology_1"))
	Profile.stash.add_auto(ItemStack.create("val_watch"))
	var hub: Control = load("res://scripts/ui/hub.gd").new()
	t.add_child(hub)
	await t.get_tree().process_frame
	hub._sell_salvage()
	t.eq(Profile.stash.count_of("book_biology_1"), 1, "selling all salvage keeps volumes")
	t.eq(Profile.stash.count_of("val_watch"), 0, "and sells salvage")
	hub.queue_free()
	await t.get_tree().process_frame
	Profile.delete_save()
	Profile.new_profile()

func test_the_settlement_offers_reading_and_perks() -> void:
	Profile.new_profile()
	Profile.character.add_xp("mobility", SkillDB.xp_for_level(2))
	Profile.stash.add_auto(ItemStack.create("book_survival_1"))
	var hub: Control = load("res://scripts/ui/hub.gd").new()
	t.add_child(hub)
	await t.get_tree().process_frame
	t.eq(hub.tabs.get_tab_title(4), "Survivor (1)", "the tab shows a waiting choice")
	var labels := []
	for b in hub.survivor_box.find_children("*", "Button", true, false):
		labels.append(b.text)
	t.check("Read" in labels, "a volume in the stash can be read")
	t.check(labels.any(func(l): return l.begins_with("Take Endurance Runner")), "a specialization can be taken")
	t.check(not labels.any(func(l): return l.begins_with("Take Advanced Traversal")), "mastery is not offered yet")
	ProgressionUI._take(Profile.character, "mobility", 2, "endurance_runner", "", hub._say, func(): hub._rebuild_tabs())
	t.check(Profile.character.has_perk("endurance_runner"), "taking it works")
	t.eq(hub.tabs.get_tab_title(4), "Survivor", "and the tab is settled")
	hub.queue_free()
	await t.get_tree().process_frame
	Profile.delete_save()
	Profile.new_profile()
