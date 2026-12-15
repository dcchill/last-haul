class_name GraphicsPanel
extends PanelContainer
## Graphics settings window. Every change applies at once, so the paused world behind
## it is the preview. Values live in Game.settings (see Graphics and ScreenFx).

signal closed

const OFF_LOW_HIGH := [["Off", 0], ["Low", 1], ["High", 2]]
const OFF_TO_HIGH := [["Off", 0], ["Low", 1], ["Medium", 2], ["High", 3]]
const SHADOW_LEVELS := [["Low", 0], ["Medium", 1], ["High", 2], ["Ultra", 3]]
const AA_MODES := [["Off", 0], ["FXAA", 1], ["SMAA", 2], ["MSAA 2x", 3], ["MSAA 4x", 4]]
const FPS_LIMITS := [["None", 0], ["30", 30], ["60", 60], ["90", 90], ["120", 120], ["144", 144], ["240", 240]]
const ROW_H := 26

var _preset: OptionButton
## Callables that pull each control back in line with Game.settings.
var _syncs: Array[Callable] = []

func _ready() -> void:
	theme_type_variation = "WindowPanel"
	custom_minimum_size.x = 792
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var title := Label.new()
	title.text = "DISPLAY   /   GRAPHICS"
	title.theme_type_variation = "Title"
	title.add_theme_font_size_override("font_size",34)
	v.add_child(title)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size.y = 504
	v.add_child(tabs)
	var left := _column(tabs)
	left.get_parent().name = "Rendering"
	var right := _column(tabs)
	right.get_parent().name = "Screen"
	var ui := _column(tabs)
	ui.get_parent().name = "Interface"
	_header(ui,"FIELD OS   /   DISPLAY")
	UITheme.Design.calibration(ui)
	_check(ui,"Reduced motion","ui_reduce_motion")
	_check(ui,"Device scanlines","ui_scanlines")
	_check(ui,"Device distortion","ui_distortion")
	_options(ui,"Display effects","ui_quality",OFF_LOW_HIGH)

	_header(left, "QUALITY")
	_preset = OptionButton.new()
	for p in Graphics.PRESETS:
		_preset.add_item(p)
	_preset.add_item("Custom")
	_preset.set_item_disabled(_preset.item_count - 1, true)
	_preset.item_selected.connect(_use_preset)
	_row(left, "Preset", _preset)
	_options(left, "Global illumination (SDFGI)", "sdfgi", OFF_LOW_HIGH)
	_options(left, "Ambient occlusion (SSAO)", "ssao", OFF_TO_HIGH)
	_options(left, "Indirect light (SSIL)", "ssil", OFF_LOW_HIGH)
	_options(left, "Reflections (SSR)", "ssr", OFF_LOW_HIGH)
	_options(left, "Shadows", "shadows", SHADOW_LEVELS)
	_options(left, "Anti-aliasing", "aa", AA_MODES)
	_check(left, "Bloom", "bloom")
	_check(left, "Haze in light beams", "haze")
	_header(left, "DISPLAY")
	_check(left, "Fullscreen", "fullscreen")
	_check(left, "V-Sync", "vsync")
	_options(left, "Frame rate limit", "fps_limit", FPS_LIMITS)

	_header(right, "VIEW")
	_slider(right, "Field of view", "fov", 65.0, 100.0)
	_slider(right, "Light flicker", "flicker", 0.0, 1.0)
	_header(right, "SCREEN TREATMENT")
	_check(right, "Screen treatment (F8)", "post_fx")
	_slider(right, "Render scale", "render_scale", 0.25, 1.0)
	_options(right, "Upscaler", "upscaler", ScreenFx.UPSCALERS)
	_check(right, "Blocky upscale", "blocky_upscale")
	_slider(right, "Sharpen", "sharpen", 0.0, 1.5)
	_slider(right, "Film grain", "grain", 0.0, 1.0)
	_slider(right, "Retro colour dither", "dither", 0.0, 1.0)
	_slider(right, "Scanlines", "scanlines", 0.0, 1.0)
	_check(right, "PSX effects", "psx")
	_slider(right, "Vertex wobble", "psx_wobble", 0.0, 1.0)
	_slider(right, "Texture warp", "psx_affine", 0.0, 1.0)
	_check(right, "Chunky textures", "psx_texels")
	_header(right, "DITHERED IMPRESSIONISM (PREVIEW)")
	_slider(right, "Kuwahara strength", "dkrp_kuwahara_strength", 0.0, 1.0, "dkrp_kuwahara")
	_slider(right, "Dither strength", "dkrp_dither_strength", 0.0, 1.0, "dkrp_dither")

	v.add_child(UITheme.menu_item("Back", func(): closed.emit()))
	Game.settings_changed.connect(sync)
	sync()

## Matches every control to the settings, which F8 and presets change from outside.
func sync() -> void:
	for s in _syncs:
		s.call()
	var i := Graphics.PRESETS.keys().find(Graphics.preset())
	_preset.select(i if i >= 0 else _preset.item_count - 1)

func _use_preset(i: int) -> void:
	if i < Graphics.PRESETS.size():
		Game.set_settings(Graphics.PRESETS.values()[i])

# ------------------------------------------------------------------ rows

func _column(parent: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	parent.add_child(sc)
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 2)
	sc.add_child(c)
	return c

func _header(parent: Control, text: String) -> void:
	parent.add_child(UITheme.label(text, UITheme.BODY, UITheme.ACCENT))

func _row(parent: Control, text: String, control: Control) -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = ROW_H
	var l := UITheme.label(text)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	control.focus_mode = Control.FOCUS_NONE
	if control is OptionButton:
		control.custom_minimum_size.x = 202
	h.add_child(control)
	parent.add_child(h)

func _options(parent: Control, text: String, key: String, choices: Array) -> void:
	var b := OptionButton.new()
	for c in choices:
		b.add_item(c[0])
	b.item_selected.connect(func(i): Game.set_setting(key, choices[i][1]))
	_row(parent, text, b)
	_syncs.append(func():
		for i in choices.size():
			if choices[i][1] == int(Graphics.setting(key)):
				b.select(i))

func _check(parent: Control, text: String, key: String) -> void:
	var c := CheckBox.new()
	c.toggled.connect(func(on): Game.set_setting(key, on))
	_row(parent, text, c)
	_syncs.append(func(): c.set_pressed_no_signal(bool(Graphics.setting(key))))

func _slider(parent: Control, text: String, key: String, lo: float, hi: float, toggle_key := "") -> void:
	var h := HBoxContainer.new()
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 1.0 if hi > 10.0 else 0.05
	s.custom_minimum_size.x = 150
	s.focus_mode = Control.FOCUS_NONE
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var val := UITheme.label("", UITheme.BODY, UITheme.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	val.custom_minimum_size.x = 56
	if not toggle_key.is_empty():
		var toggle := CheckBox.new()
		toggle.tooltip_text = "Enable " + text.trim_suffix(" strength")
		toggle.toggled.connect(func(on): Game.set_setting(toggle_key, on))
		h.add_child(toggle)
		_syncs.append(func(): toggle.set_pressed_no_signal(bool(Graphics.setting(toggle_key))))
	h.add_child(s)
	h.add_child(val)
	s.value_changed.connect(func(x): Game.set_setting(key, x))
	_row(parent, text, h)
	_syncs.append(func():
		var x := float(Graphics.setting(key))
		s.set_value_no_signal(x)
		val.text = str(roundi(x)) if hi > 10.0 else "%d%%" % roundi(x * 100.0))
