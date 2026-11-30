class_name UITheme
extends RefCounted
## Shared UI styling, built on the PSX Horror UI kit (addons/psx_horror_ui, CC BY 4.0).
## The kit's art is 1x. It is enlarged here to PX logical pixels per art pixel, so the
## whole UI sits on one grid that stays square at 720p, 1080p, 1440p and 4K without
## changing the coordinates the screens are laid out in.

const PX := 2
const KIT := "res://addons/psx_horror_ui/"
## The bitmap font has one clean size, and a doubled one for headlines.
const BODY := 18
const HEADLINE := 36

const BG := Color(0.031, 0.035, 0.035)
const PANEL := Color(0.094, 0.094, 0.067)
const LINE := Color(0.42, 0.36, 0.29)
const TEXT := Color(0.89, 0.875, 0.839)
const DIM := Color(0.6, 0.58, 0.54)
const ACCENT := Color(0.839, 0.243, 0.173)
const GOOD := Color(0.282, 0.91, 0.376)
const WARN := Color(0.949, 0.792, 0.188)
const DANGER := Color(0.957, 0.22, 0.173)
const BIO := Color(0.6, 0.78, 0.32)
const MED := Color(0.42, 0.7, 0.72)
const POISON := Color(0.722, 0.337, 0.925)
const INK := Color(0.173, 0.133, 0.118)
const SHADOW := Color(0.039, 0.039, 0.035, 0.85)

## Symbols the game uses that the Ribbon font lacks, as pixel rows.
const GLYPHS := {
	"→": [".......", "...#...", "....#..", "######.", "....#..", "...#...", "......."],
	"↑": ["..#..", ".###.", "#.#.#", "..#..", "..#..", "..#..", "..#.."],
	"↓": ["..#..", "..#..", "..#..", "..#..", "#.#.#", ".###.", "..#.."],
	"▲": [".......", ".......", "...#...", "..###..", ".#####.", "#######", "......."],
	"▼": [".......", ".......", "#######", ".#####.", "..###..", "...#...", "......."],
	"►": ["#....", "##...", "###..", "####.", "###..", "##...", "#...."],
	"✓": [".......", "......#", ".....#.", "#...#..", ".#.#...", "..#....", "......."],
	"✗": [".....", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "....."],
	"≥": ["#....", ".##..", "...#.", ".##..", "#....", ".....", "#####"],
	"—": ["........", "........", "........", "#######.", "........", "........", "........"],
	"–": [".....", ".....", ".....", "####.", ".....", ".....", "....."],
	"−": [".....", ".....", ".....", "####.", ".....", ".....", "....."],
	"•": ["....", "....", ".##.", ".##.", "....", "....", "...."],
}

static var _theme: Theme
static var _font: FontFile
static var _tex: Dictionary = {}
static var _boxes: Dictionary = {}
static var _slots: Dictionary = {}

static func theme() -> Theme:
	if _theme:
		return _theme
	var t: Theme = (load(KIT + "themes/fog.tres") as Theme).duplicate()
	for type in t.get_type_list():
		for n in t.get_stylebox_list(type):
			t.set_stylebox(n, type, _scale_box(t.get_stylebox(n, type)))
		for n in t.get_icon_list(type):
			t.set_icon(n, type, scaled(t.get_icon(n, type)))
		for n in t.get_constant_list(type):
			t.set_constant(n, type, t.get_constant(n, type) * PX)
		for n in t.get_font_list(type):
			t.set_font(n, type, font())
		for n in t.get_font_size_list(type):
			t.set_font_size(n, type, HEADLINE)
	t.default_font = font()
	t.default_font_size = BODY
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_constant("separation", "VBoxContainer", 4)
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	# The kit leaves scroll bars without a thickness of their own.
	for sc in ["VScrollBar", "HScrollBar"]:
		for n in ["scroll", "grabber", "grabber_highlight", "grabber_pressed"]:
			var sb := t.get_stylebox(n, sc).duplicate() as StyleBox
			sb.set_content_margin_all(5)
			t.set_stylebox(n, sc, sb)
	_theme = t
	return t

## Gives a window the kit theme and crisp pixels. Nearest filtering is for UI only:
## 3D textures pick their own filter, so the world stays smooth.
static func apply_root(w: Window) -> void:
	w.theme = theme()
	w.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var tree := w.get_tree()
	if tree and not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
	if not w.size_changed.is_connected(update_cursor):
		w.size_changed.connect(update_cursor)
	update_cursor()

static func _on_node_added(n: Node) -> void:
	if n is Popup:
		(n as Popup).canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST

## The OS draws cursors unscaled, so pick the copy that matches the UI scale.
static func update_cursor() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var w := (Engine.get_main_loop() as SceneTree).root
	var k := clampi(roundi(PX * minf(w.size.x / 1280.0, w.size.y / 720.0)), 1, 4)
	Input.set_custom_mouse_cursor(load(KIT + ("cursor.png" if k == 1 else "cursor_%dx.png" % k)))

# ------------------------------------------------------------------ kit art

## A kit texture at PX times its size.
static func scaled(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	if not _tex.has(tex):
		var img := tex.get_image()
		if img == null or img.is_empty():
			return tex
		if img.is_compressed():
			img.decompress()
		img.resize(img.get_width() * PX, img.get_height() * PX, Image.INTERPOLATE_NEAREST)
		_tex[tex] = ImageTexture.create_from_image(img)
	return _tex[tex]

## A kit picture by path inside the addon, e.g. "status/ecg_fine.png".
static func art(path: String) -> Texture2D:
	return scaled(load(KIT + path))

## A map mark or pointer icon of the kit.
static func mark(name: String) -> Texture2D:
	return theme().get_icon(name, "Marks")

static func _scale_box(sb: StyleBox) -> StyleBox:
	if sb == null:
		return null
	if _boxes.has(sb):
		return _boxes[sb]
	var d: StyleBox = sb.duplicate()
	for side in 4:
		d.set_content_margin(side, sb.get_content_margin(side) * PX)
		if sb is StyleBoxTexture:
			(d as StyleBoxTexture).set_texture_margin(side, (sb as StyleBoxTexture).get_texture_margin(side) * PX)
			(d as StyleBoxTexture).set_expand_margin(side, (sb as StyleBoxTexture).get_expand_margin(side) * PX)
		elif sb is StyleBoxFlat:
			(d as StyleBoxFlat).set_border_width(side, (sb as StyleBoxFlat).get_border_width(side) * PX)
	if sb is StyleBoxTexture:
		(d as StyleBoxTexture).texture = scaled((sb as StyleBoxTexture).texture)
		var rr := (sb as StyleBoxTexture).region_rect
		(d as StyleBoxTexture).region_rect = Rect2(rr.position * PX, rr.size * PX)
	elif sb is StyleBoxLine:
		(d as StyleBoxLine).thickness = (sb as StyleBoxLine).thickness * PX
	_boxes[sb] = d
	return d

## The stylebox of a kit variation ("MonitorPanel", "MapRoom", ...), for _draw code.
static func stylebox(variation: String, part := "panel") -> StyleBox:
	return theme().get_stylebox(part, variation)

## Item box for an arbitrary footprint. The kit's slot art assumes a 38 px box, so only
## its 5 px rim is kept and the middle tiles. state: "", "selected" or "equipped".
static func slot_box(state := "") -> StyleBoxTexture:
	if not _slots.has(state):
		var sb := StyleBoxTexture.new()
		sb.texture = art("themes/fog/slot%s.png" % ("" if state == "" else "_" + state))
		sb.set_texture_margin_all(5 * PX)
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		_slots[state] = sb
	return _slots[state]

## The kit font, with the missing symbols added as pixel glyphs.
static func font() -> FontFile:
	if _font:
		return _font
	var f: FontFile = (load(KIT + "font/psx_horror_ui_font_2x.fnt") as FontFile).duplicate(true)
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	f.fallbacks = [ThemeDB.fallback_font]
	var size := Vector2i(BODY, 0)
	var page := f.get_texture_count(0, size)
	var img := Image.create_empty(256, 32, false, Image.FORMAT_LA8)
	img.fill(Color(1, 1, 1, 0))
	var x := 0
	for ch in GLYPHS:
		var rows: Array = GLYPHS[ch]
		var w: int = String(rows[0]).length()
		for yy in rows.size():
			for xx in w:
				if String(rows[yy])[xx] == "#":
					img.fill_rect(Rect2i(x + xx * PX, yy * PX, PX, PX), Color.WHITE)
		var code: int = String(ch).unicode_at(0)
		f.set_glyph_advance(0, BODY, code, Vector2((w + 1) * PX, 0))
		f.set_glyph_offset(0, size, code, Vector2(0, -14))
		f.set_glyph_size(0, size, code, Vector2(w * PX, 7 * PX))
		f.set_glyph_uv_rect(0, size, code, Rect2(x, 0, w * PX, 7 * PX))
		f.set_glyph_texture_idx(0, size, code, page)
		x += w * PX + 2
	f.set_texture_image(0, size, page, img)
	_font = f
	return f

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
	var off := Vector2(PX, PX) * (sz / float(BODY))
	ci.draw_string(font(), pos + off, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(SHADOW, SHADOW.a * col.a))
	ci.draw_string(font(), pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

static func snap(v: Vector2) -> Vector2:
	return (v / PX).round() * PX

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
	var s := box(col.darkened(0.1), Color(0, 0, 0, 0), 2)
	s.draw_center = true
	s.border_blend = false
	return s

static func label(text: String, size := 15, color := TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	if size >= 24:
		l.theme_type_variation = "Headline"
	l.add_theme_font_size_override("font_size", snap_size(size))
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
		Sfx.ui("ui_click")
		cb.call())
	b.mouse_entered.connect(func(): Sfx.ui("ui_hover", -14.0))
	return b

## A menu line: pointer and fading band on the one hovered.
static func menu_item(text: String, cb: Callable, min_w := 0) -> Button:
	var b := button(text, cb, min_w)
	b.theme_type_variation = "MenuItem"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	return b

## A titled window. Returns the VBox for its content; the panel is its parent.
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
	l.text = title
	l.theme_type_variation = "Title"
	l.clip_text = true
	v.add_child(l)
	return v

## Dark screen background: dithered glow with faint scanlines.
static func backdrop(alpha := 1.0) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ui_backdrop.gdshader")
	m.set_shader_parameter("alpha", alpha)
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
