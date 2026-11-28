class_name UITheme
extends RefCounted
## Shared UI styling: restrained industrial palette, functional accents only.

const BG := Color(0.07, 0.08, 0.08, 0.94)
const PANEL := Color(0.11, 0.12, 0.115, 0.96)
const PANEL_LIGHT := Color(0.16, 0.17, 0.16, 1.0)
const LINE := Color(0.3, 0.32, 0.29)
const TEXT := Color(0.86, 0.85, 0.8)
const DIM := Color(0.56, 0.56, 0.52)
const ACCENT := Color(0.78, 0.62, 0.16)     # industrial warning yellow
const GOOD := Color(0.5, 0.72, 0.42)
const WARN := Color(0.86, 0.62, 0.2)
const DANGER := Color(0.78, 0.2, 0.16)
const BIO := Color(0.6, 0.78, 0.32)
const MED := Color(0.42, 0.7, 0.72)

static var _theme: Theme

static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 15
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", ACCENT)
	t.set_color("font_disabled_color", "Button", Color(0.4, 0.4, 0.38))
	t.set_stylebox("normal", "Button", box(PANEL_LIGHT, LINE, 1))
	t.set_stylebox("hover", "Button", box(Color(0.22, 0.23, 0.2), ACCENT, 1))
	t.set_stylebox("pressed", "Button", box(Color(0.14, 0.14, 0.12), ACCENT, 2))
	t.set_stylebox("disabled", "Button", box(Color(0.1, 0.1, 0.1), Color(0.2, 0.2, 0.2), 1))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", box(PANEL, LINE, 1))
	t.set_stylebox("panel", "Panel", box(PANEL, LINE, 1))
	t.set_color("font_color", "RichTextLabel", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_stylebox("tab_selected", "TabBar", box(PANEL, ACCENT, 2, true))
	t.set_stylebox("tab_unselected", "TabBar", box(Color(0.08, 0.08, 0.08), LINE, 1, true))
	t.set_stylebox("tab_hovered", "TabBar", box(Color(0.14, 0.14, 0.13), ACCENT, 1, true))
	t.set_stylebox("panel", "TabContainer", box(PANEL, LINE, 1))
	t.set_color("font_selected_color", "TabContainer", ACCENT)
	t.set_color("font_unselected_color", "TabContainer", DIM)
	t.set_color("font_hovered_color", "TabContainer", TEXT)
	t.set_stylebox("tab_selected", "TabContainer", box(PANEL, ACCENT, 2, true))
	t.set_stylebox("tab_unselected", "TabContainer", box(Color(0.08, 0.08, 0.08), LINE, 1, true))
	t.set_stylebox("tab_hovered", "TabContainer", box(Color(0.14, 0.14, 0.13), ACCENT, 1, true))
	t.set_stylebox("background", "ProgressBar", box(Color(0.05, 0.05, 0.05), LINE, 1))
	t.set_stylebox("fill", "ProgressBar", box(ACCENT, ACCENT, 0))
	t.set_stylebox("slider", "HSlider", box(Color(0.05, 0.05, 0.05), LINE, 1))
	t.set_stylebox("panel", "PopupMenu", box(PANEL, ACCENT, 1))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_stylebox("hover", "PopupMenu", box(Color(0.24, 0.22, 0.14), ACCENT, 0))
	t.set_stylebox("panel", "TooltipPanel", box(Color(0.06, 0.06, 0.06, 0.96), ACCENT, 1))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_stylebox("normal", "LineEdit", box(Color(0.05, 0.05, 0.05), LINE, 1))
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	_theme = t
	return t

static func box(bg: Color, border: Color, bw: int, tab := false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	if tab:
		s.border_width_left = 0
		s.border_width_right = 0
		s.border_width_top = 0
		s.border_width_bottom = bw
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

static func label(text: String, size := 15, color := TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l

static func button(text: String, cb: Callable, min_w := 0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.x = min_w
	b.pressed.connect(func():
		Sfx.ui("ui_click")
		cb.call())
	b.mouse_entered.connect(func(): Sfx.ui("ui_hover", -14.0))
	return b

static func kind_color(kind: String) -> Color:
	match kind:
		"good": return GOOD
		"warn": return WARN
		"danger": return DANGER
		"bio": return BIO
	return TEXT

static func money(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out + " scrip"
