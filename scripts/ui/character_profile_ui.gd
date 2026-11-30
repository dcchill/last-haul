class_name CharacterProfileUI
extends RefCounted
## The survivor's personnel record: who they were, what they are like, what they can do.
## Shared by the character creator's summary and the settlement. Read only.

static func fill(box: VBoxContainer, c: CharacterProgression, width: float) -> void:
	_heading(box, "Previous occupation")
	if c.recorded():
		var b := BackgroundDB.entry(c.background_id)
		box.add_child(UITheme.label(b.name, 15))
		box.add_child(UITheme.wrapped(b.desc, UITheme.DIM, width))
	else:
		box.add_child(UITheme.wrapped("Not on file.", UITheme.DIM, width))
	if c.biography != "":
		_heading(box, "Notes")
		box.add_child(UITheme.wrapped(c.biography, UITheme.TEXT, width))
	_heading(box, "Traits")
	if c.traits.is_empty():
		box.add_child(UITheme.label("Nothing remarkable.", 14, UITheme.DIM))
	for id in c.traits:
		var title := TraitDB.trait_name(id)
		if c.trait_params.has(id):
			title += ": %s" % String(LimbInjuries.LABEL.get(c.trait_params[id], "")).to_lower()
		box.add_child(UITheme.label(title, 14, UITheme.WARN if TraitDB.is_drawback(id) else UITheme.TEXT))
		trait_lines(box, id, width)

## One coloured line per effect of a trait.
static func trait_lines(box: VBoxContainer, id: String, width: float) -> void:
	effect_lines(box, TraitDB.describe(id), width)

static func effect_lines(box: VBoxContainer, lines: Array, width: float) -> void:
	for l in lines:
		box.add_child(UITheme.wrapped("  %s %s" % ["+" if l.good else "−", l.text], UITheme.GOOD if l.good else UITheme.WARN, width))

## Every skill with its level and progress. `only_started` leaves out untouched skills.
static func skills(box: VBoxContainer, state: Dictionary, width: float, only_started := false) -> void:
	for g in SkillDB.groups():
		var ids := SkillDB.in_group(g).filter(func(id): return not only_started or SkillProgression.total(state, id) > 0.0)
		if ids.is_empty():
			continue
		_heading(box, g)
		for id in ids:
			skill_row(box, state, id, width)

static func skill_row(box: VBoxContainer, state: Dictionary, id: String, width: float) -> void:
	var h := HBoxContainer.new()
	box.add_child(h)
	var lv := SkillProgression.level(state, id)
	var n := UITheme.label(SkillDB.skill_name(id), 14, UITheme.TEXT if SkillProgression.total(state, id) > 0.0 else UITheme.DIM)
	n.custom_minimum_size.x = width * 0.36
	h.add_child(n)
	var l := UITheme.label(str(lv), 14, UITheme.ACCENT if lv > 0 else UITheme.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	l.custom_minimum_size.x = 30
	h.add_child(l)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.001
	bar.value = SkillProgression.fraction(state, id)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(width * 0.3, 18)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("fill", UITheme.fill_box(UITheme.MED))
	h.add_child(bar)
	var need := SkillProgression.to_next(state, id)
	var text := "mastered" if need <= 0.0 else "%d/%d" % [int(state[id].xp), int(need)]
	h.add_child(UITheme.label(text, 12, UITheme.DIM))

static func _heading(box: VBoxContainer, text: String) -> void:
	if box.get_child_count() > 1:
		var gap := Control.new()
		gap.custom_minimum_size.y = 6
		box.add_child(gap)
	box.add_child(UITheme.label(text, 15, UITheme.ACCENT))
