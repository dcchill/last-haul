extends Control
## Title screen: continue, new game, settings, quit. A slow 3D vignette of a
## Stalker in fog sits behind the menu.

var _vp: SubViewport
var _rig: Node3D
var _settings: PanelContainer
var _credits: PanelContainer
var _confirm_new := false
var _new_btn: Button

func _ready() -> void:
	theme = UITheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_backdrop()
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.02, 0.02, 0.45)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var v := VBoxContainer.new()
	v.position = Vector2(72, 140)
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	v.add_child(_title())
	v.add_child(UITheme.label("The world is dying. Everything still has a price.", 17, UITheme.DIM))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 30
	v.add_child(spacer)
	if Profile.has_save():
		v.add_child(UITheme.menu_item("Continue to Bunker", _continue, 280))
	_new_btn = UITheme.menu_item("New Game", _new_game, 280)
	v.add_child(_new_btn)
	v.add_child(UITheme.menu_item("Settings", func(): _toggle(_settings), 280))
	v.add_child(UITheme.menu_item("Credits", func(): _toggle(_credits), 280))
	v.add_child(UITheme.menu_item("Quit", func(): get_tree().quit(), 280))
	var foot := UITheme.label("First playable prototype", 12, UITheme.DIM)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	foot.offset_left = 72
	foot.offset_top = -44
	add_child(foot)
	_build_settings()
	_build_credits()
	Sfx.ui("ui_hover", -20.0)

func _continue() -> void:
	Profile.load_save()
	if Profile.recovered_mia:
		Game.main.show_screen("results", {"result": Profile.last_result})
	else:
		Game.goto_hub()

func _new_game() -> void:
	if Profile.has_save() and not _confirm_new:
		_confirm_new = true
		_new_btn.text = "Confirm: erase the existing save"
		return
	# The creator replaces the save only when the player presses Begin.
	Game.main.show_screen("creator")

func _build_backdrop() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	svc.add_child(_vp)
	var root := Node3D.new()
	_vp.add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.1, 0.11, 0.1)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.3, 0.33, 0.3)
	e.fog_enabled = true
	e.fog_light_color = Color(0.2, 0.22, 0.2)
	e.fog_density = 0.08
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true
	env.environment = e
	root.add_child(env)
	var key := SpotLight3D.new()
	key.position = Vector3(2.5, 4.0, 2.0)
	key.light_energy = 6.0
	key.spot_range = 12.0
	key.spot_angle = 30.0
	key.shadow_enabled = true
	root.add_child(key)
	key.look_at(Vector3(0, 1.0, 0))
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.5, 1.8, -1.5)
	rim.light_color = Color(0.9, 0.2, 0.12)
	rim.light_energy = 1.6
	rim.omni_range = 5.0
	root.add_child(rim)
	var ground := MeshKit.new()
	ground.box("concrete_dark", Vector3(0, -0.05, 0), Vector3(20, 0.1, 20))
	ground.box("plaster", Vector3(0, 2.0, -2.5), Vector3(8, 4, 0.2))
	root.add_child(ground.build_instance())
	Props.place(root, "hospital_bed", Vector3(-1.8, 0, -1.2), 80)
	_rig = InfectedModels.build("stalker")
	_rig.position = Vector3(0.6, 0, 0)
	root.add_child(_rig)
	var j: Dictionary = _rig.get_meta("j")
	j.spine.rotation_degrees.x = 34
	j.neck.rotation_degrees.x = -30
	j.knee_l.rotation_degrees.x = 30
	j.knee_r.rotation_degrees.x = 20
	j.hip_l.rotation_degrees.x = -22
	j.hip_r.rotation_degrees.x = -10
	j.hips.position.y -= 0.18
	j.shoulder_r.rotation_degrees.x = -50
	j.shoulder_l.rotation_degrees.x = -15
	var cam := Camera3D.new()
	cam.fov = 45
	root.add_child(cam)
	cam.look_at_from_position(Vector3(-1.2, 1.5, 4.2), Vector3(0.9, 1.1, 0))

func _process(dt: float) -> void:
	if _rig:
		var t := Time.get_ticks_msec() / 1000.0
		_rig.rotation.y = -0.5 + sin(t * 0.25) * 0.25
		var j: Dictionary = _rig.get_meta("j")
		j.neck.rotation_degrees.y = sin(t * 0.8) * 30.0

## The title: the headline font doubled again, on the same pixel grid.
func _title() -> Label:
	var l := UITheme.label("LAST HAUL", UITheme.HEADLINE, UITheme.ACCENT)
	l.add_theme_font_size_override("font_size", UITheme.HEADLINE * 2)
	l.add_theme_constant_override("shadow_offset_x", 8)
	l.add_theme_constant_override("shadow_offset_y", 8)
	return l

## A window filling the right side of the screen.
func _side_window(title: String) -> VBoxContainer:
	var v := UITheme.window(self, title)
	var p := v.get_parent() as Control
	p.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	p.offset_left = -600
	p.offset_right = -24
	p.offset_top = 24
	p.offset_bottom = -24
	p.visible = false
	return v

func _toggle(w: Control) -> void:
	var on := not w.visible
	_settings.visible = false
	_credits.visible = false
	w.visible = on

func _build_credits() -> void:
	var v := _side_window("Credits")
	_credits = v.get_parent()
	v.add_child(UITheme.label("Interface", 15, UITheme.ACCENT))
	v.add_child(UITheme.wrapped("PSX Horror UI Free by heyheythere - https://heyheythere.itch.io/psx-horror-ui-free - CC BY 4.0 (enlarged, with added symbols)", UITheme.TEXT, 540))
	v.add_child(UITheme.label("Sound (CC-BY 3.0)", 15, UITheme.ACCENT))
	v.add_child(UITheme.wrapped("ZombiePackSFX by colodical. Horror Sound Effects Library by Little Robot Sound Factory.", UITheme.TEXT, 540))
	v.add_child(UITheme.wrapped("Full lists of sounds and textures are in the CREDITS files of assets/audio, assets/textures and assets/ui.", UITheme.DIM, 540))
	v.add_child(UITheme.button("Close", func(): _credits.visible = false))

func _build_settings() -> void:
	var win := _side_window("Settings")
	_settings = win.get_parent()
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	win.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)
	_slider(v, "Mouse sensitivity", "mouse_sensitivity", 0.03, 0.4)
	_slider(v, "Field of view", "fov", 65.0, 100.0)
	_slider(v, "Master volume", "master_volume", 0.0, 1.0)
	_slider(v, "Effects volume", "sfx_volume", 0.0, 1.0)
	_slider(v, "Ambience volume", "ambience_volume", 0.0, 1.0)
	var bob := CheckBox.new()
	bob.text = "Subtle head motion"
	bob.button_pressed = Game.settings.head_bob
	bob.toggled.connect(func(on): Game.set_setting("head_bob", on))
	v.add_child(bob)
	var fs := CheckBox.new()
	fs.text = "Fullscreen"
	fs.button_pressed = Game.settings.fullscreen
	fs.toggled.connect(func(on): Game.set_setting("fullscreen", on))
	v.add_child(fs)
	v.add_child(UITheme.label("Screen", 13, UITheme.ACCENT))
	var fx := CheckBox.new()
	fx.text = "Screen treatment (F8)"
	fx.button_pressed = Game.settings.post_fx
	fx.toggled.connect(func(on): Game.set_setting("post_fx", on))
	v.add_child(fx)
	_slider(v, "Render scale", "render_scale", 0.25, 1.0)
	_choice(v, "Upscaler", "upscaler", ScreenFx.UPSCALERS)
	_check(v, "Blocky upscale", "blocky_upscale")
	_slider(v, "Sharpen", "sharpen", 0.0, 1.5)
	_slider(v, "Film grain", "grain", 0.0, 1.0)
	_slider(v, "Colour dither", "dither", 0.0, 1.0)
	_slider(v, "Scanlines", "scanlines", 0.0, 1.0)
	_check(v, "PSX effects", "psx")
	_slider(v, "PSX vertex wobble", "psx_wobble", 0.0, 1.0)
	_slider(v, "PSX texture warp", "psx_affine", 0.0, 1.0)
	_check(v, "PSX chunky textures", "psx_texels")
	_slider(v, "Light flicker", "flicker", 0.0, 1.0)
	_check(v, "Haze in light beams", "haze")
	_check(v, "HD weapon models (experimental)", "hd_weapons")
	win.add_child(UITheme.button("Close", func(): _settings.visible = false))
	_settings.visible = false

func _check(parent: Control, text: String, key: String) -> void:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = bool(Game.settings[key])
	c.toggled.connect(func(on): Game.set_setting(key, on))
	parent.add_child(c)

## A dropdown of [label, value] choices stored under key in Game.settings.
func _choice(parent: Control, text: String, key: String, choices: Array) -> void:
	var h := HBoxContainer.new()
	var l := UITheme.label(text, 13)
	l.custom_minimum_size.x = 230
	h.add_child(l)
	var b := OptionButton.new()
	for c in choices:
		b.add_item(c[0])
	for i in choices.size():
		if choices[i][1] == int(Game.settings[key]):
			b.select(i)
	b.item_selected.connect(func(i): Game.set_setting(key, choices[i][1]))
	h.add_child(b)
	parent.add_child(h)

func _slider(parent: Control, text: String, key: String, lo: float, hi: float) -> void:
	var h := HBoxContainer.new()
	var l := UITheme.label(text, 13)
	l.custom_minimum_size.x = 230
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = (hi - lo) / 100.0
	s.value = float(Game.settings[key])
	s.custom_minimum_size.x = 200
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(val): Game.set_setting(key, val))
	h.add_child(s)
	parent.add_child(h)
