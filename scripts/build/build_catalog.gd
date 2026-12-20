class_name BuildCatalog
extends HBoxContainer
## The visual build catalog: categories on the left, a grid of furniture cards in the middle
## and the selected piece on the right with an interactive 3D preview. State (category, filter,
## search, selection) lives in the owning BuildUI so a rebuild after a service change keeps it.

const CARD := Vector2(172, 176)
const LEFT_W := 204.0
const RIGHT_W := 360.0
const OLIVE := BuildVis.OLIVE
const AMBER := BuildVis.AMBER
const RED := BuildVis.RED
const DIM := UITheme.DIM
const TEXT := UITheme.TEXT

const FILTERS := [["all", "All"], ["owned", "Owned"], ["ready", "Ready"], ["missing", "Short"], ["locked", "Locked"], ["trader", "Trader"]]

var ui: BuildUI
var service: BuildService
var thumbs: BuildThumbs
var avail_width := 900.0
var avail_height := 500.0

var _thumb_rects: Dictionary = {}
var _preview: BuildPreview
var _search: LineEdit
var _action_slot: VBoxContainer

func setup(owner_ui: BuildUI, width: float, height: float) -> void:
	ui = owner_ui
	service = ui.service
	thumbs = ui.thumbs
	avail_width = width
	avail_height = height
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	thumbs.rendered.connect(_on_thumb)
	_build()

func _exit_tree() -> void:
	if thumbs != null and thumbs.rendered.is_connected(_on_thumb):
		thumbs.rendered.disconnect(_on_thumb)
	if _preview != null and is_instance_valid(_preview):
		_preview.release()

func _track(key: String, tr: TextureRect) -> void:
	if not _thumb_rects.has(key):
		_thumb_rects[key] = []
	(_thumb_rects[key] as Array).append(tr)

func _on_thumb(key: String) -> void:
	for tr: TextureRect in _thumb_rects.get(key, []):
		if is_instance_valid(tr):
			tr.texture = BuildThumbs.cache.get(key)
			for c in tr.get_children():
				c.queue_free()

# ------------------------------------------------------------------ layout

func _build() -> void:
	_left()
	var centre := VBoxContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centre.add_theme_constant_override("separation", 8)
	add_child(centre)
	_centre(centre)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(RIGHT_W, 0)
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	add_child(right)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var detail := VBoxContainer.new()
	detail.custom_minimum_size = Vector2(RIGHT_W - 20.0, 0)
	detail.add_theme_constant_override("separation", 8)
	scroll.add_child(detail)
	_action_slot = VBoxContainer.new()
	right.add_child(_action_slot)
	if ui.tab == BuildUI.FINISH_TAB:
		_finish_detail(detail)
	else:
		_furniture_detail(detail)

func _panel_style(bg: Color, edge: Color, width := 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.border_width_bottom = 2 if width>1 else 0
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _left() -> void:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(LEFT_W, 0)
	col.add_theme_constant_override("separation", 3)
	add_child(col)
	col.add_child(UITheme.label("CATEGORIES", 18, DIM))
	_category(col, BuildUI.ALL_TAB, "All", "all")
	_category(col, BuildUI.OWNED_TAB, "Packed", "owned")
	for c in BuildDefs.categories():
		_category(col, String(c.id), String(c.name).split(" ")[0], String(c.id))
	_category(col, BuildUI.FINISH_TAB, "Finishes", "finishes")
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	var sb := Button.new()
	sb.text = " Storage"
	sb.icon = BuildIcons.tex("storage_browser")
	sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
	sb.pressed.connect(func():
		Sfx.ui("ui_click")
		ui.open_storage())
	col.add_child(sb)

func _category(parent: Control, id: String, text: String, icon: String) -> void:
	var active := ui.tab == id
	var b := Button.new()
	b.text = " " + text
	b.icon = BuildIcons.tex(icon, OLIVE if active else TEXT)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(LEFT_W, 30)
	if active:
		b.add_theme_stylebox_override("normal", _panel_style(Color(OLIVE, 0.14), Color(OLIVE, 0.7)))
		b.add_theme_color_override("font_color", OLIVE)
	b.pressed.connect(func():
		Sfx.ui("ui_click", -12.0)
		ui.tab = id
		ui.selected = ""
		ui.variant = ""
		ui.refresh())
	b.mouse_entered.connect(func(): Sfx.ui("ui_hover", -18.0))
	parent.add_child(b)

func _centre(centre: VBoxContainer) -> void:
	_search = LineEdit.new()
	_search.placeholder_text = "Search by name"
	_search.text = ui.search
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_submitted.connect(func(t: String):
		ui.search = t
		ui.selected = ""
		ui.refresh())
	_search.text_changed.connect(func(t: String):
		ui.search = t
		ui.selected = ""
		ui.refresh_soon())
	centre.add_child(_search)
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 6)
	bar.add_theme_constant_override("v_separation", 4)
	centre.add_child(bar)
	if ui.tab != BuildUI.FINISH_TAB:
		for f in FILTERS:
			var id: String = f[0]
			var on: bool = ui.filter == id
			var b := Button.new()
			b.text = String(f[1])
			b.toggle_mode = true
			b.button_pressed = on
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_stylebox_override("normal", _panel_style(Color(OLIVE, 0.16) if on else Color(0.1, 0.1, 0.095), Color(OLIVE, 0.8) if on else Color(0.3, 0.29, 0.26)))
			b.add_theme_stylebox_override("pressed", _panel_style(Color(OLIVE, 0.16), Color(OLIVE, 0.8)))
			b.add_theme_stylebox_override("hover", _panel_style(Color(0.15, 0.15, 0.14), Color(0.5, 0.48, 0.42)))
			b.pressed.connect(func():
				Sfx.ui("ui_click", -14.0)
				ui.filter = id
				ui.selected = ""
				ui.refresh())
			bar.add_child(b)
	var ids := ui.visible_ids()
	if ui.selected == "" or not ids.has(ui.selected):
		ui.selected = ids[0] if not ids.is_empty() else ""
		ui.variant = ""
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	centre.add_child(scroll)
	var avail := avail_width - LEFT_W - RIGHT_W - 28.0
	var cols := maxi(1, int(avail / (CARD.x + 8.0)))
	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for id: String in ids:
		grid.add_child(_card(id))
	if ids.is_empty():
		var none := UITheme.wrapped("Nothing matches. Try another category or clear the filter.", DIM, 360)
		grid.add_child(none)

# ------------------------------------------------------------------ cards

func _status_color(status: String) -> Color:
	match status:
		"ready", "owned": return OLIVE
		"missing_materials": return AMBER
	return DIM

func _status_word(status: String) -> String:
	return {"ready": "Buildable", "owned": "Packed", "missing_materials": "Short", "locked_blueprint": "Blueprint",
		"locked_progress": "Locked", "purchase_only": "Trader", "upgrade_only": "Upgrade"}.get(status, status)

func _card(id: String) -> Control:
	var finish := ui.tab == BuildUI.FINISH_TAB
	var b := Button.new()
	b.toggle_mode = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = CARD
	var selected := id == ui.selected
	var edge := OLIVE if selected else Color(0.30, 0.29, 0.26)
	var bg := Color("7d725410") if ui.tab=="living" else Color.TRANSPARENT
	b.add_theme_stylebox_override("normal", _panel_style(Color(OLIVE, 0.12) if selected else bg, edge, 2 if selected else 1))
	b.add_theme_stylebox_override("hover", _panel_style(Color(0.14, 0.145, 0.135), OLIVE if selected else Color(0.55, 0.53, 0.47)))
	b.add_theme_stylebox_override("pressed", _panel_style(Color(OLIVE, 0.18), OLIVE))
	b.pressed.connect(func():
		UITheme.Design.SOUND.play("switch","Build")
		ui.selected = id
		ui.variant = ""
		ui.refresh())
	b.mouse_entered.connect(func(): Sfx.ui("ui_hover", -20.0))
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	b.add_child(box)
	var key: String
	var tex: Texture2D
	var name: String
	if finish:
		var f := BuildDefs.finish(id)
		var fv: Dictionary = f.get("variants", {})
		var vid := String(fv.keys()[0]) if fv.size() > 0 else ""
		var mk := BuildDefs.finish_material(id, vid)
		key = BuildThumbs.material_key(mk)
		tex = thumbs.material(mk) if mk != "" else null
		name = String(f.name)
	else:
		var def := BuildDefs.buildable(id)
		var v := BuildDefs.default_variant(def)
		key = BuildThumbs.key_for(id, v)
		tex = thumbs.furniture(id, v)
		name = String(def.name)
	var tr := TextureRect.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(0, 74)
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if tex == null:
		var dots := UITheme.label("...", 18, Color(DIM, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
		dots.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		tr.add_child(dots)
		_track(key, tr)
	box.add_child(tr)
	var nl := UITheme.wrapped(name, TEXT, CARD.x - 16.0)
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nl.custom_minimum_size.y = 44.0
	nl.max_lines_visible = 2
	box.add_child(nl)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	if finish:
		var d := float(BuildDefs.finish(id).get("duration", 0.0))
		var l := UITheme.label(BuildDefs.duration_text(d) if d > 0.0 else "Instant", 18, DIM)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(l)
	else:
		var st := service.catalog_status(id)
		var col := _status_color(String(st.status))
		var dot := ColorRect.new()
		dot.color = col
		dot.custom_minimum_size = Vector2(8, 8)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(dot)
		var sl := UITheme.label(" " + _status_word(String(st.status)), 18, col)
		sl.clip_text = true
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(sl)
		var owned := int(st.get("owned", 0))
		if owned > 0:
			var ol := UITheme.label("x%d" % owned, 18, OLIVE)
			ol.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(ol)
	return b

# ------------------------------------------------------------------ furniture detail

func _facts(detail: Control, label: String, value: String) -> void:
	var row := HBoxContainer.new()
	var l := UITheme.label(label, 18, DIM)
	l.custom_minimum_size = Vector2(84, 0)
	row.add_child(l)
	var v := UITheme.wrapped(value, TEXT, RIGHT_W - 150.0)
	row.add_child(v)
	detail.add_child(row)

func _purpose(def: Dictionary) -> String:
	var bits: Array = []
	for c in def.get("capabilities", []):
		match String(c.type):
			"storage": bits.append("Storage, %d x %d slots" % [int(c.get("w", 0)), int(c.get("h", 0))])
			"light": bits.append("Lights the room")
			"crafting": bits.append("Work surface")
			"gunsmith": bits.append("Weapon assembly, %d%% service fee" % int(c.fee))
			"computer": bits.append("Computer terminal")
			"radio": bits.append("Radio")
			"medical": bits.append("Medical station")
	if bits.is_empty():
		var cat := String(def.get("category", ""))
		for c in BuildDefs.categories():
			if c.id == cat:
				bits.append(String(c.name))
		if def.get("placement", {}).get("category", "") == "decorative":
			bits = ["Decoration"]
	return ", ".join(PackedStringArray(bits))

## The colour a variant paints its main surface, for swatches.
func variant_color(def: Dictionary, vid: String) -> Color:
	var mesh: ArrayMesh = BuildModels.for_def(def).mesh
	var surf := ""
	for v in BuildDefs.variants(def).values():
		for k in v.get("overrides", {}):
			surf = String(k)
			break
		if surf != "":
			break
	var over: Dictionary = BuildDefs.variants(def).get(vid, {}).get("overrides", {})
	if over.has(surf):
		return BuildVis.base_color(String(over[surf]))
	if surf == "" and mesh.get_surface_count() > 0:
		surf = mesh.surface_get_name(0)
	return BuildVis.base_color(surf)

func _furniture_detail(detail: VBoxContainer) -> void:
	if ui.selected == "":
		detail.add_child(UITheme.wrapped("Pick a piece to see what it needs.", DIM, RIGHT_W - 42.0))
		return
	var def := BuildDefs.buildable(ui.selected)
	var variants := BuildDefs.variants(def)
	if ui.variant == "" or not variants.has(ui.variant):
		ui.variant = BuildDefs.default_variant(def)
	var st := service.catalog_status(ui.selected, ui.variant)
	var status := String(st.status)
	_preview = BuildPreview.new()
	var ph := clampf(avail_height * 0.30, 150.0, 240.0)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(RIGHT_W - 46.0, ph)
	_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.draw.connect(func():
		var o:=holder.size*Vector2(0.5,0.65)
		for sign_y in [-1,1]:
			var axis:=Vector2(1.0,sign_y*0.38)
			for i in range(-7,8):
				var center:=o+Vector2(0,i*13)
				var l:=minf((center.y-5)/0.38,(holder.size.y-5-center.y)/0.38)
				if l>0:
					holder.draw_line(center-axis*minf(150,l),center+axis*minf(150,l),Color(UITheme.MED,0.14)))
	holder.add_child(_preview)
	var hint := UITheme.label("Drag / wheel", 14, DIM)
	hint.position = Vector2(8,ph-24)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(hint)
	var reset := UITheme.button("Reset", func(): _preview.reset_view())
	reset.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	holder.add_child(reset)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _panel_style(Color(0.075, 0.08, 0.078), Color(0.3, 0.29, 0.26)))
	frame.add_child(holder)
	detail.add_child(frame)
	_preview.show_model(ui.selected, ui.variant)
	var title := HBoxContainer.new()
	var nl := UITheme.label(String(def.name), 20, TEXT)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.clip_text = true
	title.add_child(nl)
	var sl := UITheme.label(_status_word(status), 18, _status_color(status))
	title.add_child(sl)
	detail.add_child(title)
	detail.add_child(UITheme.wrapped(String(def.get("desc", "")), DIM, RIGHT_W - 40.0))
	var msg := String(st.get("message", ""))
	if msg != "" and status in ["missing_materials", "locked_blueprint", "locked_progress", "purchase_only", "upgrade_only"]:
		detail.add_child(UITheme.wrapped(msg, AMBER if status == "missing_materials" else DIM, RIGHT_W - 42.0))
	var fp := BuildDefs.footprint(def)
	_facts(detail, "Size", "%s x %s x %s m" % [_n(fp.x), _n(fp.y), _n(BuildDefs.height(def))])
	var purpose := _purpose(def)
	if purpose != "":
		_facts(detail, "Use", purpose)
	_facts(detail, "Source", _source(def, status))
	if variants.size() > 1:
		detail.add_child(UITheme.label("FINISH / COLOUR", 18, DIM))
		var vr := HFlowContainer.new()
		vr.add_theme_constant_override("h_separation", 6)
		detail.add_child(vr)
		for vid: String in variants:
			vr.add_child(_swatch(def, vid))
		var v: Dictionary = variants[ui.variant]
		var extra: Dictionary = v.get("cost", {})
		detail.add_child(UITheme.label("%s%s" % [String(v.name), ("  +" + BuildDefs.cost_text(extra)) if not extra.is_empty() else ""], 18, TEXT))
	var cost: Dictionary = st.get("cost", {})
	if status != "owned" and status != "purchase_only" and not cost.is_empty():
		detail.add_child(UITheme.label("MATERIALS", 18, DIM))
		_cost_rows(detail, cost, st.get("have", {}))
	if float(def.get("duration", 0.0)) > 0.0 and def.method != "purchase_only":
		_facts(detail, "Build time", BuildDefs.duration_text(float(def.duration)) + ", runs while you are away")
	_action_slot.add_child(_primary_action(def, status))

func _n(v: float) -> String:
	return ("%.2f" % v).rstrip("0").rstrip(".")

func _source(def: Dictionary, status: String) -> String:
	if status == "owned":
		return "Packed in your bunker"
	match String(def.method):
		"purchase_only": return "Bought from a trader"
		"upgrade_only": return "Upgrade of another piece"
		"blueprint": return "Blueprint, built from materials"
		"components": return "Assembled from components"
		"restoration": return "Restored from salvage"
	return "Built from raw materials"

func _swatch(def: Dictionary, vid: String) -> Control:
	var on := vid == ui.variant
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(34, 34)
	b.tooltip_text = String(BuildDefs.variants(def)[vid].name)
	var col := variant_color(def, vid)
	for s in ["normal", "hover", "pressed"]:
		var sb := _panel_style(col, OLIVE if on else Color(0.35, 0.34, 0.3), 3 if on else 1)
		b.add_theme_stylebox_override(s, sb)
	b.pressed.connect(func():
		Sfx.ui("ui_click", -12.0)
		ui.variant = vid
		ui.refresh())
	return b

func _cost_rows(parent: Control, cost: Dictionary, have: Dictionary) -> void:
	for id in cost:
		var need := int(cost[id])
		var got := int(have.get(id, 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(ItemIcons.rect(String(id), Vector2(44, 22)))
		var nl := UITheme.label(ItemDB.display_name(id), 18, TEXT)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.clip_text = true
		row.add_child(nl)
		row.add_child(UITheme.label("%d / %d" % [got, need], 18, OLIVE if got >= need else RED))
		parent.add_child(row)

func _primary_action(def: Dictionary, status: String) -> Control:
	var text := ""
	var enabled := true
	var cb := Callable()
	match status:
		"ready":
			text = "Choose a spot to build"
			cb = func():
				var v := ui.variant
				var id := ui.selected
				ui.close()
				ui.mode.start_placing(id, v, false)
		"owned":
			text = "Place packed piece"
			cb = func():
				var v := ui.variant
				var id := ui.selected
				ui.close()
				ui.mode.start_placing(id, v, true)
		"missing_materials":
			text = "Missing materials"
			enabled = false
		"locked_blueprint":
			var bp := BuildDefs.recipe_lock(def)
			if service.inv.count(bp) > 0:
				text = "Study blueprint"
				cb = func():
					var r := service.study_blueprint(bp)
					ui.say("Recipe learned." if r.ok else String(r.reason))
			else:
				text = "Blueprint locked"
				enabled = false
		"purchase_only":
			text = "Buy from trader"
			enabled = false
		"upgrade_only":
			text = "Upgrade from its base piece"
			enabled = false
		_:
			text = "Locked"
			enabled = false
	var b := UITheme.button(text, cb if enabled else func(): pass, 0)
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if enabled:
		b.add_theme_stylebox_override("normal", _panel_style(Color(OLIVE, 0.22), OLIVE, 2))
		b.add_theme_stylebox_override("hover", _panel_style(Color(OLIVE, 0.34), OLIVE, 2))
	return b

# ------------------------------------------------------------------ finish detail

func _finish_detail(detail: VBoxContainer) -> void:
	if ui.selected == "":
		return
	var f := BuildDefs.finish(ui.selected)
	var fv: Dictionary = f.get("variants", {})
	if fv.size() > 0 and (ui.variant == "" or not fv.has(ui.variant)):
		ui.variant = String(fv.keys()[0])
	var mk := BuildDefs.finish_material(ui.selected, ui.variant)
	var big := TextureRect.new()
	big.texture = thumbs.material(mk) if mk != "" else null
	big.custom_minimum_size = Vector2(RIGHT_W - 46.0, clampf(avail_height * 0.3, 140.0, 230.0))
	big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	big.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _panel_style(Color(0.075, 0.08, 0.078), Color(0.3, 0.29, 0.26)))
	frame.add_child(big)
	detail.add_child(frame)
	if mk != "":
		_track(BuildThumbs.material_key(mk), big)
	detail.add_child(UITheme.label(String(f.name), 20, TEXT))
	_facts(detail, "Applies to", ", ".join(PackedStringArray(f.categories)))
	var d := float(f.get("duration", 0.0))
	_facts(detail, "Time", (BuildDefs.duration_text(d) + " per surface") if d > 0.0 else "Instant")
	if fv.size() > 0:
		detail.add_child(UITheme.label("COLOUR", 18, DIM))
		var vr := HFlowContainer.new()
		vr.add_theme_constant_override("h_separation", 6)
		detail.add_child(vr)
		for vid: String in fv:
			var on := vid == ui.variant
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(54, 54)
			b.tooltip_text = String(fv[vid].name)
			for s in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(s, _panel_style(Color(0.1, 0.1, 0.1), OLIVE if on else Color(0.35, 0.34, 0.3), 3 if on else 1))
			var vk := BuildDefs.finish_material(ui.selected, vid)
			var tr := TextureRect.new()
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.texture = thumbs.material(vk) if vk != "" else null
			if vk != "":
				_track(BuildThumbs.material_key(vk), tr)
			b.add_child(tr)
			b.pressed.connect(func():
				Sfx.ui("ui_click", -12.0)
				ui.variant = vid
				ui.refresh())
			vr.add_child(b)
		detail.add_child(UITheme.label(String(fv[ui.variant].name), 18, TEXT))
	var rates: Dictionary = f.get("cost_per_m2", {})
	detail.add_child(UITheme.label("PER SQUARE METRE", 18, DIM))
	if rates.is_empty():
		detail.add_child(UITheme.label("No materials.", 18, DIM))
	for id in rates:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(ItemIcons.rect(String(id), Vector2(44, 22)))
		var nl := UITheme.label(ItemDB.display_name(id), 18, TEXT)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.clip_text = true
		row.add_child(nl)
		row.add_child(UITheme.label("%s  have %d" % [_n(float(rates[id])), service.inv.count(id)], 18, DIM))
		detail.add_child(row)
	detail.add_child(UITheme.wrapped("Aim at a wall, floor or ceiling to preview it on the surface. Nothing changes until you confirm, and the exact cost is shown first.", DIM, RIGHT_W - 42.0))
	var go := UITheme.button("Preview on a surface", func():
		var v := ui.variant
		var id := ui.selected
		ui.close()
		ui.mode.start_finishing(id, v))
	go.custom_minimum_size = Vector2(0, 40)
	go.add_theme_stylebox_override("normal", _panel_style(Color(OLIVE, 0.22), OLIVE, 2))
	_action_slot.add_child(go)
