class_name ProgressionUI
extends RefCounted
## The settlement's survivor tab: the personnel record on the left, and every skill with its
## effects, learning material and specialization choices on the right.

const COL := 590.0
const INNER := 545.0

## `done` is called after any change so the hub can save and rebuild.
static func build(box: VBoxContainer, c: CharacterProgression, say: Callable, done: Callable) -> void:
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	box.add_child(cols)
	var left := _column(cols)
	var right := _column(cols)
	var record:=UITheme.section(left,"Survivor record",Vector2(COL,0))
	record.get_node("Title").add_theme_font_size_override("font_size",38)
	CharacterProfileUI.fill(record,c,INNER)
	_overview(left, c)
	_books(left, c, say, done)
	var open := c.open_perk_choices()
	if open > 0:
		var v := UITheme.section(right, "Specializations", Vector2(COL, 0))
		v.add_child(UITheme.wrapped("%d to choose. A choice is permanent." % open, UITheme.WARN, INNER))
	for id in SkillDB.ids():
		if not PerkManager.open_milestones(c.perk_slots, c.skills, id).is_empty():
			_skill(right, c, id, say, done)
	for id in SkillDB.ids():
		if PerkManager.open_milestones(c.perk_slots, c.skills, id).is_empty():
			_skill(right, c, id, say, done)

static func _column(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = COL
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	parent.add_child(v)
	return v

static func _overview(parent: Control, c: CharacterProgression) -> void:
	var v := UITheme.section(parent, "Skills", Vector2(COL, 0))
	CharacterProfileUI.skills(v, c.skills, INNER)

static func _skill(parent: Control, c: CharacterProgression, id: String, say: Callable, done: Callable) -> void:
	var lv := c.skill_level(id)
	var v := UITheme.section(parent, "%s %d" % [SkillDB.skill_name(id), lv], Vector2(COL, 0))
	v.add_child(UITheme.wrapped(String(SkillDB.skill(id).blurb), UITheme.DIM, INNER))
	if c.xp_mult(id) > 1.0:
		v.add_child(UITheme.wrapped("Reading: experience x%.1f at this level" % c.xp_mult(id), UITheme.MED, INNER))
	if lv > 0:
		var parts := SkillEffects.describe(SkillDB.effects_at(id, lv)).map(func(l): return l.text)
		v.add_child(UITheme.wrapped(" · ".join(parts), UITheme.GOOD, INNER))
	var owned := []
	for p in PerkDB.of_skill(id):
		if c.has_perk(p):
			var tag := PerkDB.perk_name(p)
			if PerkDB.max_rank(p) > 1:
				tag += " " + HelixController._roman(c.perk_rank(p))
			if c.perk_params.has(p):
				tag += " (%s)" % PerkDB.FAMILIES[c.perk_params[p]].name
			owned.append(tag)
	if not owned.is_empty():
		v.add_child(UITheme.wrapped("Specializations: " + ", ".join(owned), UITheme.TEXT, INNER))
	var open := PerkManager.open_milestones(c.perk_slots, c.skills, id)
	if not open.is_empty():
		_choice(v, c, id, open[0], say, done)
		return
	var next := SkillDB.milestones().filter(func(m): return m > lv)
	if not next.is_empty():
		v.add_child(UITheme.label("Next specialization at level %d" % next[0], 12, UITheme.DIM))

static func _choice(v: VBoxContainer, c: CharacterProgression, skill: String, milestone: int, say: Callable, done: Callable) -> void:
	v.add_child(UITheme.label("Level %d: choose one" % milestone, 15, UITheme.ACCENT))
	for p in PerkManager.options(c.perk_slots, skill, milestone):
		var rank := c.perk_rank(p) + 1
		var d := PerkDB.entry(p)
		var title: String = d.name + (" " + HelixController._roman(rank) if PerkDB.max_rank(p) > 1 else "")
		v.add_child(UITheme.label(title, 14))
		v.add_child(UITheme.wrapped(d.desc, UITheme.DIM, INNER))
		CharacterProfileUI.effect_lines(v, SkillEffects.describe(PerkDB.effects(p, rank), d.get("when", "")), INNER)
		if d.get("choice", "") == "family":
			for f in PerkDB.FAMILIES:
				v.add_child(UITheme.button("Take %s: %s" % [title, PerkDB.FAMILIES[f].name], _take.bind(c, skill, milestone, p, f, say, done), 300))
		else:
			v.add_child(UITheme.button("Take %s" % title, _take.bind(c, skill, milestone, p, "", say, done), 300))

static func _take(c: CharacterProgression, skill: String, milestone: int, id: String, param: String, say: Callable, done: Callable) -> void:
	var why := c.choose_perk(skill, milestone, id, param)
	if why != "":
		Sfx.ui("ui_error")
		say.call(why, "warn")
		return
	Sfx.ui("ui_buy")
	say.call("Specialized: %s" % PerkDB.perk_name(id), "good")
	done.call()

# ------------------------------------------------------------------ reading

## Volumes owned in the stash or carried, with what each would do now.
static func _books(parent: Control, c: CharacterProgression, say: Callable, done: Callable) -> void:
	var owned := []
	for s in Profile.stash.stacks() + Profile.loadout.all_stacks_flat():
		if s.def().has("book") and s.id not in owned:
			owned.append(s.id)
	var v := UITheme.section(parent, "Reading", Vector2(COL, 0))
	v.add_child(UITheme.wrapped("A volume doubles what you learn in its range. It teaches nothing by itself. Volumes you can get through before deploying: %d." % int(float(c.study.get("credit", 0.0))), UITheme.DIM, INNER))
	if owned.is_empty():
		v.add_child(UITheme.label("No volumes in the stash.", 12, UITheme.DIM))
	owned.sort()
	for id in owned:
		var why := c.read_blocker(id)
		var h := HBoxContainer.new()
		v.add_child(h)
		var l := UITheme.label(ItemDB.display_name(id), 14, UITheme.TEXT if why == "" else UITheme.DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		l.tooltip_text = why
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		h.add_child(l)
		var b := UITheme.button("Read", _read.bind(c, id, say, done), 80)
		b.disabled = why != ""
		b.tooltip_text = why
		h.add_child(b)

static func _read(c: CharacterProgression, id: String, say: Callable, done: Callable) -> void:
	var why := c.read_book(id)
	say.call(why if why != "" else "Read %s" % ItemDB.display_name(id), "warn" if why != "" else "good")
	if why == "":
		Sfx.ui("ui_buy")
		done.call()
