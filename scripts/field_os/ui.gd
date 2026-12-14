extends RefCounted
const TEXT := Color("e6ebd6")
const DIM := Color("b3c2a4")
const GOLD := Color("efbd75")
const GREEN := Color("b1cc8b")
const RED := Color("f79073")
const SHADE := Color("111c1b")
const COLORS := [Color("253124"), Color("273440"), Color("433b30")]

static func box(c: Color, pad := 10, edge := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_content_margin_all(pad)
	s.border_color = c.lerp(Color("a1b888"),0.32) if Profile.tablet.prefs.theme == 0 else c.lightened(0.13)
	s.set_border_width_all(edge)
	return s

static func skin(index: int) -> Theme:
	var t := Theme.new()
	t.default_font_size = 20
	t.default_font = ThemeDB.fallback_font
	var color: Color = COLORS[index]
	t.set_stylebox("normal", "Button", box(color, 10, 1))
	t.set_stylebox("hover", "Button", box(color.lightened(0.12), 10, 1))
	t.set_stylebox("pressed", "Button", box(color.darkened(0.45), 10, 1))
	t.set_stylebox("disabled", "Button", box(color.darkened(0.38), 10, 1))
	t.set_stylebox("panel", "PanelContainer", box(color.darkened(0.37), 15, 1))
	t.set_stylebox("normal", "LineEdit", box(color.darkened(0.5), 9, 1))
	t.set_stylebox("panel", "PopupMenu", box(color.darkened(0.4), 9, 1))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_color", "Label", TEXT)
	t.set_font_size("font_size", "Title", 19)
	t.set_color("font_color", "Title", GOLD)
	t.set_type_variation("Title", "Label")
	t.set_type_variation("WindowPanel", "PanelContainer")
	for name in ["VBoxContainer", "HBoxContainer"]:
		t.set_constant("separation", name, 10)
	return t

static func grow(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c

static func row(parent: Node) -> HBoxContainer:
	var h := HBoxContainer.new()
	parent.add_child(h)
	return h

static func column(parent: Node, ratio := 1.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	grow(panel)
	panel.size_flags_stretch_ratio = ratio
	parent.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	return v

static func label(parent: Node, value: String, size := 20, col := TEXT, wrap := false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

static func button(parent: Node, title: String, callback: Callable, selected := false) -> Button:
	var b := Button.new()
	b.text = title
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if selected:
		b.add_theme_color_override("font_color", GOLD)
		b.add_theme_stylebox_override("normal", box(COLORS[Profile.tablet.prefs.theme].lightened(0.095), 10, 1))
	b.pressed.connect(func():
		if Profile.tablet.prefs.audio:
			Sfx.ui("ui_click", -17)
		callback.call())
	parent.add_child(b)
	return b
