extends Control
## HELIX, Adaptive Evolution: the whole mutation tree on one screen. Presentation only.
## Rules stay in HelixProgression and Profile; establishing goes back to the hub.

signal closed
## Emitted after the loadout was changed here, so the hub can redraw.
signal changed

const MutationNode = preload("res://scripts/ui/helix/helix_node.gd")
const Body = preload("res://scripts/ui/helix/helix_body.gd")
const Icons = preload("res://scripts/ui/helix_icons.gd")

const HEADER := 48.0
const PANEL_H := 360.0
const STEP := 100.0       ## node to node along a branch
const EDGE := 34.0
const MONITOR_W := 260.0
const READOUT_H := 88.0   ## saturation readout at the foot of the monitor
## Costs and unmet thresholds: the kit's danger red, softened enough to read as text.
const COST := Color(0.93, 0.53, 0.45)

## func(fid) -> String: the hub's establish action. "" on success.
var establish: Callable
var nodes: Array = []
var sel_fid := ""
var sel_tier := 1

var _tree: Control
var _body: Control
var _panel: PanelContainer
var _content: VBoxContainer
var _title: Label
var _scan: VBoxContainer
var _scan_pct: Label
var _scan_stage: Label
var _scan_note: Label
var _scan_bar: ProgressBar
var _notice := ""

func _ready() -> void:
	theme = UITheme.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UITheme.backdrop())
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 14
	bar.offset_right = -14
	bar.offset_top = 8
	bar.add_theme_constant_override("separation", 16)
	add_child(bar)
	bar.add_child(UITheme.label("HELIX — Adaptive Evolution", UITheme.BODY, UITheme.ACCENT))
	var sub := UITheme.label("Eidolon / Project Helix", UITheme.BODY, UITheme.DIM)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sub)
	bar.add_child(_button("Back [Esc]", close))
	_tree = Control.new()
	_tree.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tree.offset_top = HEADER
	_tree.offset_bottom = -PANEL_H - 8.0
	_tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree.draw.connect(_draw_tree)
	_tree.resized.connect(_layout)
	add_child(_tree)
	_body = Body.new()
	_tree.add_child(_body)
	_build_scan()
	for fid in HelixDB.family_ids():
		for t in HelixDB.tier_count(fid):
			var n: Control = MutationNode.new()
			n.setup(fid, t + 1)
			n.picked.connect(select)
			_tree.add_child(n)
			nodes.append(n)
	var window := UITheme.window(self, "")
	_title = window.get_node("Title")
	_panel = window.get_parent()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 8
	_panel.offset_right = -8
	_panel.offset_top = -PANEL_H
	_panel.offset_bottom = -8
	_content = VBoxContainer.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 2)
	window.add_child(_content)
	var ids := _branches(false) + _branches(true)
	if sel_fid == "" and not ids.is_empty():
		sel_fid = ids[0]
	refresh()
	_layout()

## The blocks of the tree itself: induced families on the left, passive on the right.
func _branches(passive: bool) -> Array:
	return HelixDB.family_ids().filter(func(f): return HelixDB.is_passive(f) == passive)

func _build_scan() -> void:
	_scan = VBoxContainer.new()
	_scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scan.add_theme_constant_override("separation", 2)
	_tree.add_child(_scan)
	var top := HBoxContainer.new()
	_scan.add_child(top)
	_scan_stage = UITheme.label("", UITheme.BODY, UITheme.DIM)
	_scan_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_scan_stage)
	_scan_pct = UITheme.label("")
	top.add_child(_scan_pct)
	_scan_bar = ProgressBar.new()
	_scan_bar.show_percentage = false
	_scan_bar.custom_minimum_size.y = 18
	_scan.add_child(_scan_bar)
	_scan_note = UITheme.label("", UITheme.BODY, UITheme.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_scan_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_scan_note.clip_text = true
	_scan_note.mouse_filter = Control.MOUSE_FILTER_PASS
	_scan.add_child(_scan_note)

# ------------------------------------------------------------------ layout & drawing

func _row_y(row: int) -> float:
	var h := (_tree.size.y - 28.0) / 4.0
	return 28.0 + h * row + h * 0.5 + 8.0

## Centre of a stage. Both sides grow from stage I at the outer edge toward the body.
func _node_pos(fid: String, tier: int) -> Vector2:
	var passive := HelixDB.is_passive(fid)
	var x := EDGE + 26.0 + (tier - 1) * STEP
	return UITheme.snap(Vector2(_tree.size.x - x if passive else x, _row_y(_branches(passive).find(fid))))

## The monitor the host scan is shown on.
func _monitor_rect() -> Rect2:
	return Rect2(UITheme.snap(Vector2((_tree.size.x - MONITOR_W) * 0.5, 0)), Vector2(MONITOR_W, UITheme.snap(_tree.size).y))

func _layout() -> void:
	if _body == null:
		return
	for n in nodes:
		n.position = _node_pos(n.fid, n.tier) - MutationNode.SIZE * 0.5
	var m := _monitor_rect()
	_body.position = m.position + Vector2(8, 36)
	_body.size = m.size - Vector2(16, 40 + READOUT_H)
	_scan.position = m.position + Vector2(16, m.size.y - READOUT_H)
	_scan.size = Vector2(m.size.x - 32, 0)
	_tree.queue_redraw()

## A 2 px horizontal run on the art grid, between two x positions in either order.
func _wire(from_x: float, to_x: float, y: float, col: Color) -> void:
	_tree.draw_rect(Rect2(minf(from_x, to_x), y - UITheme.PX * 0.5, absf(to_x - from_x), UITheme.PX), col)

func _draw_tree() -> void:
	var w := _tree.size.x
	var monitor := _monitor_rect()
	_tree.draw_style_box(UITheme.stylebox("MonitorPanel"), monitor)
	UITheme.draw_text(_tree, Vector2(EDGE, 20), "Induced mutations", UITheme.BIO)
	UITheme.draw_text(_tree, Vector2(monitor.position.x, 30), "Host analysis", UITheme.DIM, UITheme.BODY, HORIZONTAL_ALIGNMENT_CENTER, monitor.size.x)
	UITheme.draw_text(_tree, Vector2(0, 20), "Biological adaptations", UITheme.BIO, UITheme.BODY, HORIZONTAL_ALIGNMENT_RIGHT, w - EDGE)
	var reach := Infection.tier(Profile.infection)
	for passive in [false, true]:
		var dir := -1.0 if passive else 1.0
		for fid: String in _branches(passive):
			var owned: bool = fid in Profile.adaptations
			var first := _node_pos(fid, 1)
			var slot := HelixProgression.slot_of(fid, Profile.helix_loadout)
			var count := HelixDB.tier_count(fid)
			for t in range(1, count):
				_wire(_node_pos(fid, t).x + 26.0 * dir, _node_pos(fid, t + 1).x - 26.0 * dir, first.y,
					UITheme.BIO if owned and reach > t else UITheme.LINE.darkened(0.3))
			var end_x := monitor.position.x if not passive else monitor.end.x
			var lit := owned and slot >= 0 and reach > 0 and not Infection.adaptation_dampened(Profile.infection)
			var col := UITheme.GOOD if lit else UITheme.LINE.darkened(0.3)
			_wire(_node_pos(fid, count).x + 26.0 * dir, end_x, first.y, col)
			_tree.draw_rect(Rect2(end_x - 4.0, first.y - 4.0, 8.0, 8.0), col)
			# The name rides on the wire out of the branch, its hotkey hangs below it.
			var name_x := _node_pos(fid, count).x + 36.0 * dir
			var align := HORIZONTAL_ALIGNMENT_RIGHT if passive else HORIZONTAL_ALIGNMENT_LEFT
			var ink := UITheme.TEXT if owned else UITheme.DIM
			var anchor := 0.0 if passive else name_x
			var span := name_x if passive else -1.0
			UITheme.draw_text(_tree, Vector2(anchor, first.y - 8), String(HelixDB.family_name(fid)), ink, UITheme.BODY, align, span)
			if slot >= 0:
				UITheme.draw_text(_tree, Vector2(anchor, first.y + 20), "[%s]" % HelixController.key_label(slot), ink, UITheme.BODY, align, span)

# ------------------------------------------------------------------ state

func select(fid: String, tier: int) -> void:
	sel_fid = fid
	sel_tier = tier
	_notice = ""
	refresh()

## Re-reads the profile into the whole screen.
func refresh() -> void:
	var inf: Dictionary = Profile.infection
	var crit := Infection.is_critical(inf)
	for n in nodes:
		n.refresh(Profile)
		n.selected = n.fid == sel_fid and n.tier == sel_tier
	_body.show_infection(Infection.stage_index(inf), crit)
	_scan_stage.text = Infection.stage_name(inf)
	_scan_pct.text = "%d%%" % int(Infection.level(inf))
	_scan_pct.add_theme_color_override("font_color", UITheme.DANGER if crit else UITheme.TEXT)
	_scan_bar.value = Infection.level(inf)
	_scan_bar.add_theme_stylebox_override("fill", UITheme.fill_box(UITheme.DANGER if crit else UITheme.BIO))
	var note: Array = []
	if crit:
		note.append("Unstable healing")
	elif Infection.adaptation_dampened(inf):
		note.append("Suppressed %d%%" % int(inf.suppression))
	else:
		note.append(["No symptoms yet", "Tremor, coughing", "Stamina loss", "Health loss", "Unstable"][mini(Infection.stage_index(inf), 4)])
	_scan_note.text = note[0]
	_scan_note.tooltip_text = String(Infection.stage(inf).get("desc", ""))
	_scan_note.add_theme_color_override("font_color", UITheme.DANGER if crit else (UITheme.WARN if Infection.stage_index(inf) >= 3 else UITheme.DIM))
	_build_panel()
	_tree.queue_redraw()

# ------------------------------------------------------------------ information panel

## What the status badge says about the selected stage, and in which colour.
func status_of(fid: String, tier: int) -> Array:
	var inf: Dictionary = Profile.infection
	var node_state: int = MutationNode.state_of(fid, tier, Profile)
	if fid not in Profile.adaptations:
		return ["Ready to establish", UITheme.WARN] if HelixProgression.unlock_blocker(fid, Profile) == "" else ["Not established", UITheme.DIM]
	if node_state == MutationNode.State.ACTIVE:
		return ["Unstable expression", UITheme.DANGER] if Infection.is_critical(inf) else ["Active", UITheme.GOOD]
	if node_state == MutationNode.State.DORMANT:
		return ["Threshold unmet", COST]
	if HelixProgression.slot_of(fid, Profile.helix_loadout) >= 0 and Infection.adaptation_dampened(inf):
		return ["Suppressed", UITheme.DANGER]
	return ["Expressed", UITheme.BIO]

## {benefits, costs}: lines of text built from the same numbers the controller uses.
static func effects_of(fid: String, tier: int) -> Dictionary:
	var d := HelixDB.tier_def(fid, tier)
	var good: Array = []
	var bad: Array = []
	for l in HelixEffects.describe(d.get("effects", {}), float(d.get("duration", 0))):
		(good if l.good else bad).append(l.text)
	var af: Dictionary = d.get("after", {})
	if not af.is_empty():
		bad.append("%s for %d s: %s" % [af.label, int(af.duration), HelixEffects.summary(af.get("effects", {}))])
	if float(d.get("activity", 0)) >= 3.0:
		bad.append("Infection activity +%d" % int(round(float(d.activity))))
	if float(d.get("cost", 0)) > 0.0:
		bad.append("HELIX +%d%% per activation" % int(d.cost))
	return {"benefits": good, "costs": bad}

func _build_panel() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	if sel_fid == "":
		return
	var f: Dictionary = HelixDB.family(sel_fid)
	var d := HelixDB.tier_def(sel_fid, sel_tier)
	var passive := HelixDB.is_passive(sel_fid)
	var status := status_of(sel_fid, sel_tier)
	_title.text = "%s %s · %s" % [f.name, HelixController._roman(sel_tier), d.name]
	var head := HBoxContainer.new()
	_content.add_child(head)
	var icon := TextureRect.new()
	icon.texture = Icons.icon(sel_fid)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, 24)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate = UITheme.BIO
	head.add_child(icon)
	var meta := UITheme.label("%s · %s · Stage %s · Needs HELIX %d%%" % [String(f.branch),
		"Biological adaptation" if passive else "Induced mutation", HelixController._roman(sel_tier), int(HelixDB.tier_min(sel_tier))], UITheme.BODY, UITheme.DIM)
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.clip_text = true
	head.add_child(meta)
	var owned: bool = sel_fid in Profile.adaptations
	if not owned:
		head.add_child(_establish_button())
	var badge := UITheme.label(status[0], UITheme.BODY, status[1])
	badge.add_theme_stylebox_override("normal", UITheme.box(Color(status[1], 0.12), Color(status[1], 0.5), 1))
	head.add_child(badge)
	var desc := _text(String(d.get("desc", "")), UITheme.TEXT)
	desc.tooltip_text = String(f.get("blurb", ""))
	desc.mouse_filter = Control.MOUSE_FILTER_STOP
	_content.add_child(desc)
	# Scrolls only if a long record ever outgrows the panel.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 24)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cols)
	var fx := effects_of(sel_fid, sel_tier)
	var good := _column(cols, "Benefits", UITheme.BIO, 1.0)
	for line in fx.benefits:
		good.add_child(_text("+ " + line, UITheme.TEXT))
	if not passive:
		good.add_child(_text("Lasts %d s · cooldown %d s" % [int(d.duration), ceili(float(d.cooldown))], UITheme.DIM))
	var bad := _column(cols, "Costs", UITheme.DANGER, 1.15)
	for line in fx.costs:
		bad.add_child(_text("− " + line, COST))
	if owned:
		_expression_controls(_column(cols, "Expression control", UITheme.BIO, 1.2))
		return
	var raises := int(HelixDB.family(sel_fid).get("unlock", {}).get("severity", 0))
	var heading := "Requirements" if raises <= 0 else "Requirements · permanent, raises HELIX %d%%" % raises
	_requirements(_column(cols, heading, UITheme.WARN, 1.65))

func _column(parent: Node, title: String, col: Color, ratio: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = ratio
	parent.add_child(v)
	v.add_child(UITheme.label(title, UITheme.BODY, col))
	return v

func _text(s: String, col: Color) -> Label:
	var l := UITheme.wrapped(s, col)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

## A kit button that never takes keyboard focus, so Space and Enter can't press it.
func _button(s: String, cb: Callable) -> Button:
	var b := UITheme.button(s, cb)
	b.focus_mode = Control.FOCUS_NONE
	return b

## Sits beside the status badge, so it is never scrolled out of sight.
func _establish_button() -> Button:
	var fid := sel_fid
	var blocker := HelixProgression.unlock_blocker(fid, Profile)
	var b := _button("Establish %s" % HelixDB.family_name(fid), func():
		if establish.is_valid():
			_notice = establish.call(fid)
		refresh())
	b.disabled = blocker != ""
	b.tooltip_text = blocker
	return b

func _requirements(v: VBoxContainer) -> void:
	_add_notice(v)
	for r in HelixProgression.requirements(sel_fid, Profile):
		v.add_child(_text(("✓ " if r.met else "✗ ") + r.text, UITheme.GOOD if r.met else COST))

func _expression_controls(v: VBoxContainer) -> void:
	var fid := sel_fid
	var slot := HelixProgression.slot_of(fid, Profile.helix_loadout)
	v.add_child(_text("Established · " + ("equipped [%s]" % HelixController.key_label(slot) if slot >= 0 else "not equipped"), UITheme.TEXT))
	var row := HBoxContainer.new()
	v.add_child(row)
	for i in Profile.helix_loadout.size():
		var slot_i := i
		var other := String(Profile.helix_loadout[i].family)
		var b := _button("In slot [%s]" % HelixController.key_label(i) if slot == i else "Equip to [%s]" % HelixController.key_label(i), func():
			_notice = Profile.equip_adaptation(slot_i, fid)
			_commit())
		b.disabled = slot == i
		if other != "" and other != fid:
			b.tooltip_text = "Holds %s" % HelixDB.family_name(other)
		row.add_child(b)
	if slot >= 0:
		var row2 := HBoxContainer.new()
		v.add_child(row2)
		var cap := int(Profile.helix_loadout[slot].cap)
		row2.add_child(UITheme.label("Max stage", UITheme.BODY, UITheme.DIM))
		for t in HelixDB.max_tier():
			var stage := t + 1
			var cb := _button(HelixController._roman(stage), func():
				Profile.set_adaptation_cap(slot, stage)
				_commit())
			cb.custom_minimum_size.x = 40
			cb.toggle_mode = true
			cb.set_pressed_no_signal(stage == cap)
			row2.add_child(cb)
		row2.add_child(_button("Unequip", func():
			Profile.equip_adaptation(slot, "")
			_commit()))
	_add_notice(v)

func _add_notice(v: VBoxContainer) -> void:
	if _notice != "":
		v.add_child(_text(_notice, UITheme.WARN))

func _commit() -> void:
	Profile.save()
	changed.emit()
	refresh()

# ------------------------------------------------------------------ closing

func close() -> void:
	closed.emit()
	queue_free()

## Runs before the bunker's own handler, so Esc and Tab leave this screen first.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		close()
