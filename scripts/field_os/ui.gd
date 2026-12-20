extends RefCounted
const Design := preload("res://scripts/ui/instruments.gd")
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
	var t := UITheme.theme().duplicate() as Theme
	t.default_font_size = 19
	var color:Color = COLORS[index]
	for state in ["normal","hover","pressed","disabled"]:
		var bg:Color = {"normal":color,"hover":color.lightened(0.12),"pressed":GOLD,"disabled":color.darkened(0.3)}[state]
		t.set_stylebox(state,"Button",UITheme.surface(Color(bg,0.52) if state=="normal" else bg,GOLD,10,8,3 if state=="hover" else 0))
	t.set_stylebox("panel","PanelContainer",UITheme.surface(Color.TRANSPARENT,GOLD,18,14))
	t.set_stylebox("panel","WindowPanel",UITheme.surface(color.darkened(0.48),GOLD,10,10))
	t.set_stylebox("normal","LineEdit",box(color.darkened(0.55),8,1))
	t.set_color("font_color","Label",TEXT)
	t.set_font_size("font_size","Title",21)
	for type in ["VBoxContainer","HBoxContainer"]:
		t.set_constant("separation",type,8)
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
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	return v

static func label(parent: Node, value: String, size := 20, col := TEXT, wrap := false) -> Label:
	var l := Label.new()
	l.text = value
	if size>=24:
		l.add_theme_font_override("font",Design.FACE)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

static func button(parent: Node, title: String, callback: Callable, selected := false) -> Button:
	var b := Button.new()
	b.text = title
	b.focus_mode = Control.FOCUS_ALL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if selected:
		b.add_theme_color_override("font_color", GOLD)
		b.add_theme_stylebox_override("normal",UITheme.surface(Color("463c25"),GOLD,10,8,5))
	b.pressed.connect(func():
		if Profile.tablet.prefs.audio:
			Design.SOUND.play("key")
		callback.call())
	parent.add_child(b)
	return b
