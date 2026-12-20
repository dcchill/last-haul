class_name BuildHud
extends Control
## The construction HUD: a top bar (where you are and what you are doing), a bottom toolbar of
## the actions that matter right now, one compact panel for the selected object, and short
## toasts. It only reads BuildMode and the service. Contents are rebuilt when what they show
## changes (a signature check each frame), never every frame.

const PANEL_BG := Color("121d20ee")
const EDGE := Color("70644f")
const CAP_BG := Color(0.17, 0.17, 0.155)
const CAP_EDGE := Color(0.55, 0.53, 0.47)
const OLIVE := BuildVis.OLIVE
const AMBER := BuildVis.AMBER
const RED := BuildVis.RED
const TEXT := UITheme.TEXT
const DIM := UITheme.DIM
const SIDE_W := 330.0
const MAX_TOASTS := 3

var mode: BuildMode
var service: BuildService
var thumbs: BuildThumbs

var _top: PanelContainer
var _top_row: HBoxContainer
var _bottom: PanelContainer
var _side: PanelContainer
var _toasts: VBoxContainer
var _sig_top := ""
var _sig_bottom := ""
var _sig_side := ""
var _toast_times: Dictionary = {}
var _last_sfx: Dictionary = {}
var _have_at := 0
var _have_for := ""
var _have_text := ""

func setup(build_mode: BuildMode, svc: BuildService, t: BuildThumbs) -> void:
	mode = build_mode
	service = svc
	thumbs = t
	theme = UITheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top = _panel()
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top.offset_left = 12.0
	_top.offset_right = -12.0
	_top.offset_top = 10.0
	add_child(_top)
	_bottom = _panel()
	add_child(_bottom)
	_side = _panel()
	add_child(_side)
	_toasts = VBoxContainer.new()
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.add_theme_constant_override("separation", 4)
	add_child(_toasts)
	mode.toggled.connect(_on_toggled)
	mode.message.connect(toast)
	mode.cue.connect(_on_cue)
	thumbs.rendered.connect(func(_k): _sig_side = "")
	visible = false

func _on_toggled(on: bool) -> void:
	visible = on
	_sig_top = ""
	_sig_bottom = ""
	_sig_side = ""
	if not on:
		for c in _toasts.get_children():
			c.queue_free()

# ------------------------------------------------------------------ frame

func _process(_dt: float) -> void:
	if not visible or not mode.active:
		return
	_layout()
	_update_top()
	_update_bottom()
	_update_side()

## Panels sit against the edges so the bunker stays in view; the side panel hugs the right.
func _layout() -> void:
	var vp := get_viewport_rect().size
	_bottom.reset_size()
	_bottom.position = Vector2((vp.x - _bottom.size.x) * 0.5, vp.y - _bottom.size.y - 14.0)
	_side.reset_size()
	_side.position = Vector2(vp.x - _side.size.x - 14.0, maxf(64.0, (vp.y - _side.size.y) * 0.45))
	_toasts.size = Vector2(520, 160)
	_toasts.position = Vector2((vp.x - 520.0) * 0.5, _bottom.position.y - 170.0)

func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = EDGE
	sb.set_border_width_all(1)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	p.add_theme_stylebox_override("panel", sb)
	return p

func _clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

# ------------------------------------------------------------------ pieces

func _label(text: String, col := TEXT, size := 18) -> Label:
	var l := UITheme.label(text, size, col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _wrap(text: String, col := TEXT, width := SIDE_W - 28.0) -> Label:
	var l := UITheme.wrapped(text, col, width)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func keycap(text: String) -> Control:
	var c := PanelContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = CAP_BG
	sb.border_color = CAP_EDGE
	sb.set_border_width_all(1)
	sb.border_width_bottom = 3
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	c.add_theme_stylebox_override("panel", sb)
	c.add_child(_label(text, TEXT))
	return c

func _action(parent: Control, key: String, text: String, col := TEXT) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	var action: String = {"U":"build_toggle","Tab":"build_catalog","E":"build_manage","R":"build_relocate",
		"G":"build_grid_show","Y":"build_grid","]":"build_grid_size","Del":"build_dismantle","K":"build_surface_snap"}.get(key,"")
	row.add_child(keycap(Game.key_hint(action) if action != "" else key))
	row.add_child(_label(text, col))
	parent.add_child(row)

func _chip(text: String, col: Color) -> Control:
	var c := PanelContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, 0.16)
	sb.border_color = Color(col, 0.8)
	sb.set_border_width_all(1)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	c.add_theme_stylebox_override("panel", sb)
	c.add_child(_label(text, col))
	return c

func _sep() -> VSeparator:
	var s := VSeparator.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s

func _bar(frac: float, col: Color, width := SIDE_W - 28.0) -> Control:
	var holder := PanelContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(width, 8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.12, 0.11)
	bg.border_color = EDGE
	bg.set_border_width_all(1)
	holder.add_theme_stylebox_override("panel", bg)
	var fill := ColorRect.new()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.color = col
	fill.custom_minimum_size = Vector2(maxf(2.0, (width - 2.0) * clampf(frac, 0.0, 1.0)), 6)
	fill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	holder.add_child(fill)
	return holder

# ------------------------------------------------------------------ top bar

func _mode_name() -> String:
	match mode.mode:
		"place": return "PLACING"
		"relocate": return "MOVING"
		"finish": return "FINISHES"
	if mode.target != null and is_instance_valid(mode.target) and String(mode.target.inst().get("phase", "")) != "completed":
		return "INSPECTING"
	if mode.target != null:
		return "MANAGING"
	return "BROWSING"

func projects() -> int:
	var n := 0
	for iid in service.st().instances:
		var i: Dictionary = service.st().instances[iid]
		if i.phase != "completed" or not (i.upgrade as Dictionary).is_empty():
			n += 1
	return n + service.st().surface_jobs.size()

func _update_top() -> void:
	var room := BuildDefs.room(BuildDefs.room_at(mode.player.global_position))
	var step := mode.grid_spacing(BuildDefs.buildable(mode.def_id))
	var sig := "%s|%s|%d|%s|%s|%.2f" % [room.get("name", ""), _mode_name(), projects(), mode.grid_snap, mode.grid_visible(), step]
	if sig == _sig_top:
		return
	_sig_top = sig
	if _top_row != null:
		_top_row.queue_free()
	_top_row = HBoxContainer.new()
	_top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_theme_constant_override("separation", 14)
	_top.add_child(_top_row)
	UITheme.Design.brand(_top_row,"BUILD","BUNKER  /  CAD",UITheme.Design.RUST,26)
	_top_row.add_child(_sep())
	_top_row.add_child(_label(String(room.get("name", "Outside quarters")), DIM))
	_top_row.add_child(_chip(_mode_name(), AMBER if mode.mode == "idle" and mode.target != null and _mode_name().begins_with("INSPECT") else (OLIVE if mode.mode != "idle" else TEXT)))
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_row.add_child(spacer)
	var n := projects()
	if n > 0:
		_top_row.add_child(_chip("%d active" % n, AMBER))
	var grid_text := "Grid %s" % _num(step) if mode.grid_visible() else "Grid off"
	_top_row.add_child(_chip(grid_text, TEXT if mode.grid_visible() else DIM))
	_top_row.add_child(_chip("Snap on" if mode.grid_snap else "Free", OLIVE if mode.grid_snap else AMBER))
	_action(_top_row, "U", "Exit")

func _num(v: float) -> String:
	return ("%.2f" % v).rstrip("0").rstrip(".")

# ------------------------------------------------------------------ bottom toolbar

func _update_bottom() -> void:
	var has_target := mode.target != null and is_instance_valid(mode.target)
	var sig := "%s|%s" % [mode.mode, has_target]
	if sig == _sig_bottom:
		return
	_sig_bottom = sig
	_clear(_bottom)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	_bottom.add_child(row)
	match mode.mode:
		"place":
			_action(row, "LMB", "Place", OLIVE)
			_action(row, "Wheel", "Rotate")
			_action(row, "Arrows", "Nudge")
			_action(row, "Y", "Snap")
			_action(row, "G", "Grid")
			_action(row, "]", "Spacing")
			_action(row, "RMB", "Cancel")
		"relocate":
			_action(row, "LMB", "Put down", OLIVE)
			_action(row, "Wheel", "Rotate")
			_action(row, "Arrows", "Nudge")
			_action(row, "Y", "Snap")
			_action(row, "RMB", "Keep in place")
		"finish":
			_action(row, "LMB", "Apply", OLIVE)
			_action(row, "Wheel", "Colour")
			_action(row, "Tab", "Catalog")
			_action(row, "RMB", "Cancel")
		_:
			_action(row, "Tab", "Catalog")
			if has_target:
				_action(row, "E", "Manage")
				_action(row, "R", "Move")
			_action(row, "G", "Grid")
			_action(row, "Y", "Snap")
			_action(row, "U", "Exit")

# ------------------------------------------------------------------ selected object panel

func _update_side() -> void:
	var sig := _side_signature()
	if sig == _sig_side:
		return
	_sig_side = sig
	_clear(_side)
	if sig == "":
		_side.visible = false
		return
	_side.visible = true
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size.x = SIDE_W - 24.0
	box.add_theme_constant_override("separation", 7)
	_side.add_child(box)
	match mode.mode:
		"place", "relocate": _fill_placement(box)
		"finish": _fill_finish(box)
		_: _fill_target(box)

func _side_signature() -> String:
	match mode.mode:
		"place", "relocate":
			var reasons: Array = mode.cur.get("reasons", [])
			return "p|%s|%s|%s|%s|%s|%d|%s|%s" % [mode.mode, mode.def_id, mode.variant, mode.cur.get("valid", false), reasons, roundi(rad_to_deg(mode.yaw_user)), mode.nudge, _have_sig(mode.def_id)]
		"finish":
			return "f|%s|%s|%s|%s|%s" % [mode.finish_id, mode.finish_variant, mode.cur.get("valid", false), mode.cur.get("reasons", []), mode.cur.get("surface", "")]
	if mode.target == null or not is_instance_valid(mode.target):
		return ""
	var inst: Dictionary = mode.target.inst()
	if inst.is_empty():
		return ""
	var left := 0
	var rec: Dictionary = inst if inst.phase != "completed" else inst.upgrade
	if not rec.is_empty():
		left = int(service.progress(rec).remaining)
	return "t|%s|%s|%s|%d" % [mode.target.iid, inst.phase, inst.upgrade.get("state", ""), left]

## Stock levels shown in the panel, re-read at most four times a second.
func _have_sig(def_id: String) -> String:
	var now := Time.get_ticks_msec()
	if now - _have_at < 250 and _have_for == def_id + mode.variant:
		return _have_text
	var d := BuildDefs.buildable(def_id)
	_have_at = now
	_have_for = def_id + mode.variant
	_have_text = "" if d.is_empty() else str(service.inv.counts(BuildDefs.cost(d, mode.variant).keys()))
	return _have_text

func _materials(box: VBoxContainer, cost: Dictionary) -> void:
	if cost.is_empty():
		return
	var have := service.inv.counts(cost.keys())
	box.add_child(_label("MATERIALS", DIM))
	for id in cost:
		var need := int(cost[id])
		var got := int(have.get(id, 0))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		var icon := ItemIcons.rect(String(id), Vector2(40, 20))
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var name := _label(ItemDB.display_name(id), TEXT)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(name)
		row.add_child(_label("%d / %d" % [got, need], OLIVE if got >= need else RED))
		box.add_child(row)

func _thumb_rect(tex: Texture2D, size: float) -> Control:
	var holder := PanelContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(size, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.105, 0.1)
	sb.border_color = EDGE
	sb.set_border_width_all(1)
	holder.add_theme_stylebox_override("panel", sb)
	var tr := TextureRect.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(size - 4.0, size - 4.0)
	holder.add_child(tr)
	return holder

func _fill_placement(box: VBoxContainer) -> void:
	var d := BuildDefs.buildable(mode.def_id)
	if d.is_empty():
		return
	var valid: bool = mode.cur.get("valid", false)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	head.add_child(_thumb_rect(thumbs.furniture(mode.def_id, mode.variant), 84.0))
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info)
	info.add_child(_wrap(String(d.name).to_upper() if mode.mode == "place" else "MOVING " + String(d.name).to_upper(), TEXT, SIDE_W - 130.0))
	var vname := String(BuildDefs.variants(d).get(mode.variant, {}).get("name", ""))
	if vname != "":
		info.add_child(_label(vname, DIM))
	var fp := BuildDefs.footprint(d)
	info.add_child(_label("%s x %s m" % [_num(fp.x), _num(fp.y)], DIM))
	var status := HBoxContainer.new()
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_constant_override("separation", 8)
	status.add_child(_chip("FITS" if valid else "BLOCKED", OLIVE if valid else RED))
	var rot := _label("Rot %d deg" % roundi(rad_to_deg(mode.yaw_user)), DIM)
	status.add_child(rot)
	box.add_child(status)
	if not valid:
		var why := String((mode.cur.get("reasons", ["Aim at a spot."]) as Array)[0])
		box.add_child(_wrap(why, RED))
	if mode.nudge != Vector3.ZERO:
		box.add_child(_label("Offset  x %+.2f  y %+.2f  z %+.2f" % [mode.nudge.x, mode.nudge.y, mode.nudge.z], AMBER))
	if mode.mode == "place":
		if mode.use_owned:
			box.add_child(_label("Uses a packed piece", OLIVE))
		else:
			_materials(box, BuildDefs.cost(d, mode.variant))
			var dur := float(d.get("duration", 0.0))
			if dur > 0.0:
				box.add_child(_label("Build time  " + BuildDefs.duration_text(dur), DIM))
	else:
		box.add_child(_label("Moving is free. Items on it move too.", DIM))
	if mode.mode == "place" and valid:
		var cost := {} if mode.use_owned else BuildDefs.cost(d, mode.variant)
		if not service.inv.plan_take(cost).ok:
			box.add_child(_wrap("Short of materials. You can still look, but placing will be refused.", AMBER))

func _fill_finish(box: VBoxContainer) -> void:
	var f := BuildDefs.finish(mode.finish_id)
	if f.is_empty():
		return
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	var mat_key := BuildDefs.finish_material(mode.finish_id, mode.finish_variant)
	head.add_child(_thumb_rect(thumbs.material(mat_key) if mat_key != "" else null, 64.0))
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(info)
	info.add_child(_wrap(String(f.name).to_upper(), TEXT, SIDE_W - 110.0))
	var fv: Dictionary = f.get("variants", {})
	if fv.has(mode.finish_variant):
		info.add_child(_label(String(fv[mode.finish_variant].name), DIM))
	if fv.size() > 1:
		box.add_child(_label("Wheel: colour %d of %d" % [fv.keys().find(mode.finish_variant) + 1, fv.size()], DIM))
	var valid: bool = mode.cur.get("valid", false)
	if mode.cur.has("surface"):
		box.add_child(_chip("READY" if valid else "CANNOT", OLIVE if valid else RED))
		if not valid:
			box.add_child(_wrap(String((mode.cur.reasons as Array)[0]), RED))
		else:
			_materials(box, mode.cur.get("cost", {}))
			box.add_child(_wrap("Preview only. Nothing changes until you confirm.", DIM))
	else:
		box.add_child(_wrap("Aim at a wall, floor or ceiling to preview it.", DIM))

func _fill_target(box: VBoxContainer) -> void:
	var inst: Dictionary = mode.target.inst()
	var d := BuildDefs.buildable(String(inst.def))
	var name := String(d.get("name", "Unknown")).to_upper()
	var vname := String(BuildDefs.variants(d).get(inst.variant, {}).get("name", ""))
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	head.add_child(_thumb_rect(thumbs.furniture(String(inst.def), String(inst.variant)), 64.0))
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(info)
	info.add_child(_wrap(name, TEXT, SIDE_W - 110.0))
	if vname != "":
		info.add_child(_label(vname, DIM))
	var phase := String(inst.phase)
	var up: Dictionary = inst.upgrade
	var rec: Dictionary = inst if phase != "completed" else up
	var ready: bool = phase == "ready_to_finalize" or (not up.is_empty() and up.get("state", "") == "ready")
	if not rec.is_empty() and not ready:
		var pr := service.progress(rec)
		box.add_child(_chip("UNDER CONSTRUCTION" if phase != "completed" else "UPGRADING", AMBER))
		box.add_child(_bar(float(pr.frac), AMBER))
		box.add_child(_label("%s remaining" % BuildDefs.duration_text(pr.remaining), AMBER))
	elif ready:
		box.add_child(_chip("CONSTRUCTION COMPLETE", OLIVE))
	else:
		box.add_child(_chip("IN USE", TEXT))
	var kids := service.st().children_of(mode.target.iid)
	if not kids.is_empty():
		box.add_child(_label("%d item(s) resting on it" % kids.size(), DIM))
	var rule := ColorRect.new()
	rule.color = EDGE
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)
	if ready:
		_action(box, "F", "Finalize", OLIVE)
	elif phase == "completed" and up.is_empty():
		var acts := BuildCaps.interactions(d, inst)
		if not acts.is_empty():
			_action(box, "F", String(acts[0].label))
		_action(box, "E", "Manage, upgrade")
		_action(box, "R", "Move")
		_action(box, "Del", "Dismantle (refund)")
	else:
		_action(box, "E", "Details")
		_action(box, "Del", "Cancel (full refund)")

# ------------------------------------------------------------------ toasts and tips

## A short message. The same text within 1.5 s is shown once.
func toast(text: String, kind := "info") -> void:
	if text == "":
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_toast_times.get(text, -10.0)) < 1.5:
		return
	_toast_times[text] = now
	var col := TEXT
	match kind:
		"good": col = OLIVE
		"warn": col = AMBER
		"bad": col = RED
	var p := _panel()
	(p.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Color(col, 0.9) if kind != "info" else EDGE
	p.add_child(_label(text, col))
	p.modulate.a = 0.0
	_toasts.add_child(p)
	while _toasts.get_child_count() > MAX_TOASTS:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	var tw := create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.12)
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)

## One-time guidance for a first interaction, remembered in the profile.
func tip(id: String, text: String) -> void:
	var key := "build_tip_" + id
	if Profile.flags.has(key):
		return
	Profile.flags[key] = true
	toast(text, "info")

func _on_cue(cue: String) -> void:
	var sfx := ""
	var vol := -9.0
	match cue:
		"enter", "exit": sfx = "ui_click"
		"select": sfx = "ui_click"
		"rotate": sfx = "ui_hover"; vol = -16.0
		"snap": sfx = "ui_hover"; vol = -10.0
		"place": sfx = "ui_place"; vol = -4.0
		"error": sfx = "ui_error"; vol = -8.0
		"cancel": sfx = "ui_click"; vol = -12.0
		"finish": sfx = "ui_buy"; vol = -6.0
	if sfx != "":
		var now := Time.get_ticks_msec()
		if now - int(_last_sfx.get(cue, -1000)) > 60:
			_last_sfx[cue] = now
			Sfx.ui(sfx, vol)
	match cue:
		"select":
			if mode.mode == "place":
				tip("place", "Green fits, red is blocked. Wheel rotates, left click places.")
			elif mode.mode == "finish":
				tip("finish", "Aim at a wall, floor or ceiling. The wheel cycles colours.")
		"place":
			tip("timer", "Under construction. Come back when the timer ends and press F to finalize.")
