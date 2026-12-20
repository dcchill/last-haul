class_name UITheme
extends RefCounted
## Shared desktop controls. The embedded tablet specializes these tokens.
const Design := preload("res://scripts/ui/instruments.gd")
const PX := 2
const BODY := 16
const HEADLINE := 32
const BG := Color("101714")
const PANEL := Color("1b2521")
const LINE := Color("48564b")
const TEXT := Color("e7ebdf")
const DIM := Color("adbbb0")
const ACCENT := Color("f4b963")
const GOOD := Color("9bd69c")
const WARN := Color("f6cb74")
const DANGER := Color("ff8c7a")
const BIO := Color("e796bc")
const MED := Color("82d8df")
const POISON := Color("d49eff")
const INK := Color("212a26")
const SHADOW := Color(0.025,0.04,0.036,0.88)
const KIT := "res://addons/psx_horror_ui/"
static var _theme:Theme
static var _font:Font
static var _slots := {}

static func font() -> Font:
	if not _font:
		var mono := FontVariation.new()
		mono.base_font = Design.MONO
		mono.fallbacks = [ThemeDB.fallback_font]
		_font = mono
	return _font

static func surface(bg:Color, edge:Color, x:=10, y:=6, rail:=0) -> StyleBoxFlat:
	var s := box(bg,edge,0)
	s.border_width_left = rail
	s.content_margin_left = x
	s.content_margin_right = x
	s.content_margin_top = y
	s.content_margin_bottom = y
	return s

static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = BODY
	for type in ["Label","Button","CheckBox","OptionButton","LineEdit","TabContainer","PopupMenu","RichTextLabel"]:
		t.set_color("font_color",type,TEXT)
		t.set_color("font_hover_color",type,ACCENT)
		t.set_color("font_focus_color",type,ACCENT)
		t.set_color("font_pressed_color",type,BG)
		t.set_color("font_disabled_color",type,Color("a3b3a6"))
	t.set_color("default_color","RichTextLabel",TEXT)
	t.set_constant("separation","VBoxContainer",5)
	t.set_constant("separation","HBoxContainer",8)
	t.set_stylebox("panel","ScrollContainer",StyleBoxEmpty.new())
	t.set_stylebox("panel","PanelContainer",surface(PANEL,LINE))
	for variation in ["WindowPanel","MonitorPanel","DocumentPanel","ExaminePanel","MapRoom","MapRoomCurrent","MapRoomUnknown"]:
		t.set_type_variation(variation,"PanelContainer")
		var monitor:bool = variation in ["MonitorPanel","ExaminePanel"]
		var frame := surface(Color("111517") if monitor else Color("191d1c"), LINE,14,12)
		if variation=="DocumentPanel":
			frame.bg_color=Color("dcd7c5")
		t.set_stylebox("panel",variation,frame)
	for type in ["Title","Headline"]:
		t.set_type_variation(type,"Label")
		t.set_font("font",type,Design.FACE)
		t.set_font_size("font_size",type,22 if type=="Title" else HEADLINE)
		t.set_color("font_color",type,ACCENT)
	t.set_type_variation("MenuItem","Button")
	var focus := surface(Color.TRANSPARENT,ACCENT)
	focus.border_width_bottom = 2
	focus.draw_center = false
	for type in ["Button","OptionButton","MenuItem"]:
		var menu:bool = type=="MenuItem"
		var y := 9 if menu else (3 if type=="OptionButton" else 6)
		t.set_stylebox("normal",type,surface(Color.TRANSPARENT if menu else Color("bbccb015"),LINE,14,y))
		t.set_stylebox("hover",type,surface(Color("d5a25824"),ACCENT,14,y,3))
		t.set_stylebox("pressed",type,surface(ACCENT,ACCENT,14,y))
		t.set_stylebox("hover_pressed",type,surface(WARN,WARN,14,y))
		t.set_color("font_hover_pressed_color",type,BG)
		t.set_stylebox("disabled",type,surface(Color("bdbdbd09"),LINE,14,y))
		t.set_stylebox("focus",type,focus)
	t.set_font("font","MenuItem",Design.FACE)
	t.set_font_size("font_size","MenuItem",21)
	t.set_stylebox("normal","LineEdit",surface(BG,LINE))
	t.set_stylebox("focus","LineEdit",surface(BG,ACCENT,10,6,3))
	t.set_color("font_placeholder_color","LineEdit",DIM)
	t.set_color("font_color","TooltipLabel",TEXT)
	t.set_stylebox("focus","CheckBox",focus)
	t.set_stylebox("focus","HSlider",focus)
	t.set_stylebox("panel","PopupMenu",surface(BG,LINE))
	t.set_stylebox("hover","PopupMenu",surface(PANEL,ACCENT,6,4,3))
	t.set_stylebox("panel","TooltipPanel",surface(BG,ACCENT))
	t.set_stylebox("panel","TabContainer",surface(Color.TRANSPARENT,LINE,8,8))
	for type in ["TabContainer","TabBar"]:
		for state in ["unselected","hovered","selected","disabled"]:
			var on:bool = state=="selected"
			var sb := surface(Color.TRANSPARENT,ACCENT,16,7)
			sb.border_width_bottom = 3 if on else 0
			t.set_stylebox("tab_"+state,type,sb)
			t.set_color("font_"+state+"_color",type,ACCENT if on or state=="hovered" else DIM)
	var separator := box(LINE,LINE,0)
	separator.set_content_margin_all(0)
	t.set_stylebox("separator","HSeparator",separator)
	t.set_constant("separation","HSeparator",1)
	t.set_stylebox("background","ProgressBar",surface(BG,LINE,1,1))
	t.set_stylebox("fill","ProgressBar",fill_box(ACCENT))
	for type in ["VScrollBar","HScrollBar"]:
		for n in ["scroll","grabber","grabber_highlight","grabber_pressed"]:
			var sb := box({"scroll":BG,"grabber":LINE}.get(n,ACCENT),LINE,0)
			sb.set_content_margin_all(5)
			t.set_stylebox(n,type,sb)
	_theme=t
	return t

static func apply_root(w:Window) -> void:
	w.theme = theme()
	w.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR

static func mark(id:String) -> Texture2D:
	return (load(KIT+"themes/fog.tres") as Theme).get_icon(id,"Marks")

static func stylebox(variation:String, part:="panel") -> StyleBox:
	return theme().get_stylebox(part,variation)

static func slot_box(state:="") -> StyleBoxFlat:
	if not _slots.has(state):
		var edge:Color = {"equipped":Color("88ad8d"),"selected":ACCENT}.get(state,Color("435044"))
		_slots[state]=surface(Color("423823") if state=="selected" else Color("18211d"),edge,0,0,3 if state!="" else 1)
	return _slots[state]

static func snap_size(size: int) -> int:
	return HEADLINE if size >= 24 else BODY

static func text_width(s: String, size := BODY) -> float:
	return font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, snap_size(size)).x

## Shortens text to a pixel width, ending in "..".
static func fit(s: String, width: float, size := BODY) -> String:
	if text_width(s, size) <= width:
		return s
	while s.length() > 1 and text_width(s + "..", size) > width:
		s = s.left(-1)
	return s.strip_edges() + ".."

## Shadowed text at a baseline, snapped to the art grid.
static func draw_text(ci: CanvasItem, pos: Vector2, s: String, col := TEXT, size := BODY, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var sz := snap_size(size)
	if width >= 0.0 and align != HORIZONTAL_ALIGNMENT_LEFT:
		pos.x += (width - text_width(s, size)) * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
	pos = snap(pos)
	var off := Vector2(1, 1)
	ci.draw_string(font(), pos + off, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(SHADOW, SHADOW.a * col.a))
	ci.draw_string(font(), pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

static func snap(v: Vector2) -> Vector2:
	return v.round()

## A framed bar. Thin bars (under 12 px) drop the frame.
static func draw_bar(ci: CanvasItem, r: Rect2, frac: float, col: Color) -> void:
	r = Rect2(snap(r.position), snap(r.size))
	if r.size.y >= 12.0:
		ci.draw_style_box(stylebox("ProgressBar", "background"), r)
		r = r.grow(-PX * 2 if r.size.y >= 14.0 else -PX)
	else:
		ci.draw_rect(r, Color(0.04, 0.04, 0.035, 0.9))
	var w := roundf(r.size.x * clampf(frac, 0.0, 1.0) / PX) * PX
	if w <= 0.0:
		return
	ci.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), col.darkened(0.15))
	if r.size.y >= 6.0:
		ci.draw_rect(Rect2(r.position, Vector2(w, PX)), col.lightened(0.25))
		ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - PX), Vector2(w, PX)), col.darkened(0.45))

# ------------------------------------------------------------------ builders

## A plain flat box, for tinted surfaces the kit has no art for.
static func box(bg: Color, border: Color, bw: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw * PX)
	s.anti_aliasing = false
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

## Progress bar fill in any color, inset into the kit's bar frame.
static func fill_box(col: Color) -> StyleBoxFlat:
	var s := box(col, Color(0, 0, 0, 0), 0)
	s.set_content_margin_all(0)
	s.draw_center = true
	s.border_blend = false
	return s

static func label(text: String, size := 15, color := TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	if size >= 24:
		l.theme_type_variation = "Headline"
	l.add_theme_font_size_override("font_size", clampi(size,14,48))
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l

static func wrapped(text: String, color := TEXT, width := 0.0) -> Label:
	var l := label(text, BODY, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l

static func button(text: String, cb: Callable, min_w := 0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.x = min_w
	b.pressed.connect(func():
		Design.SOUND.play("key")
		cb.call())
	b.mouse_entered.connect(func(): Design.SOUND.play("hover"))
	return b

## A menu line: pointer and fading band on the one hovered.
static func menu_item(text: String, cb: Callable, min_w := 0) -> Button:
	var b := button(text, cb, min_w)
	b.theme_type_variation = "MenuItem"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	return b

## Use this for content sitting directly on the page. Opaque windows remain
## available for overlays that must mask the world or other controls.
static func section(parent:Node, title:String, min_size:=Vector2.ZERO) -> VBoxContainer:
	var col := window(parent,title,min_size)
	col.get_parent().add_theme_stylebox_override("panel",surface(Color.TRANSPARENT,LINE,14,10))
	return col

static func window(parent: Node, title: String, min_size := Vector2.ZERO) -> VBoxContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = "WindowPanel"
	p.custom_minimum_size = min_size
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var l := Label.new()
	l.name = "Title"
	l.text = title.to_upper()
	l.theme_type_variation = "Title"
	l.clip_text = true
	v.add_child(l)
	return v

## Etched work surface, independent of optional display effects.
static func backdrop(alpha := 1.0) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ui_backdrop.gdshader")
	m.set_shader_parameter("alpha", alpha)
	m.set_shader_parameter("cloth",preload("res://assets/ui/press/cloth.png"))
	r.material = m
	return r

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
