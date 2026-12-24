extends Control
## A floating session menu beside a staged view of the bunker.
const Design := preload("res://scripts/ui/instruments.gd")
var _vp: SubViewport
var _rig
var _settings: PanelContainer
var _credits: PanelContainer
var _confirm_new := false
var _new_btn: Button
var _binding := ""
var _bind_buttons := {}
var _binding_status: Label
var _graphics: GraphicsPanel
const Flow = preload("res://scripts/ui/workflow.gd")

func _ready() -> void:
	theme = UITheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_backdrop()
	var shade := TextureRect.new()
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0,0.28,0.68,1])
	fade.gradient.colors = PackedColorArray([Color("060c0bfb"),Color("080f0ed0"),Color("0a131022"),Color("0a131044")])
	shade.texture=fade
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shade.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(shade)
	var v := VBoxContainer.new()
	v.set_anchors_preset(PRESET_CENTER_LEFT)
	v.position = Vector2(84,-293)
	v.add_theme_constant_override("separation",3)
	add_child(v)
	v.add_child(_title())
	var space := Control.new()
	space.custom_minimum_size=Vector2(332,28)
	v.add_child(space)
	if Profile.has_save():
		v.add_child(UITheme.menu_item("Continue to Bunker", _continue, 280))
	_new_btn = UITheme.menu_item("New Game", _new_game, 280)
	v.add_child(_new_btn)
	v.add_child(UITheme.menu_item("Settings", func(): _toggle(_settings), 280))
	v.add_child(UITheme.menu_item("Credits", func(): _toggle(_credits), 280))
	v.add_child(UITheme.menu_item("Quit", func(): get_tree().quit(), 280))
	var first := true
	for child in v.get_children():
		if child is Button:
			var action: Button = child
			action.custom_minimum_size.y = 42
			action.add_theme_stylebox_override("normal",UITheme.surface(Color.TRANSPARENT,Design.GOLD,36,5))
			action.add_theme_stylebox_override("hover",UITheme.surface(Color.TRANSPARENT,Design.GOLD,36,5))
			action.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
			action.add_theme_font_size_override("font_size",25 if first else 21)
			action.add_theme_color_override("font_color",Design.GOLD if first else Design.PAPER)
			action.draw.connect(_mark.bind(action,first))
			action.mouse_entered.connect(_rig.focus.bind(action.text))
			action.focus_entered.connect(_rig.focus.bind(action.text))
			action.mouse_exited.connect(_rig.focus.bind(""))
			first=false
	var foot := UITheme.label(_record(),15,UITheme.DIM)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	foot.offset_left = 84
	foot.offset_top = -44
	add_child(foot)
	_build_settings()
	_build_credits()
	Design.reveal(v,"Menu")

func _continue() -> void:
	if Coop.active() or Coop.resume_guest():
		return
	if not Profile.load_save():
		OS.alert("Save unavailable. Close other sessions and check your profile backups.", "Last Haul")
		return
	if Profile.recovered_mia:
		Game.goto_hub("medical")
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
	_rig = preload("res://scripts/ui/quarters.gd").new()
	_vp.add_child(_rig)

func _record() -> String:
	# Never call load_save from the menu preview. It can resolve an unfinished raid.
	if not Profile.has_save():
		return "BUNKER    /    PERSONAL QUARTERS"
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(Profile.save_path))
	if parsed is Dictionary and parsed.get("stats") is Dictionary:
		return "BUNKER    /    %02d RAIDS    %02d EXTRACTS" % [parsed.stats.get("raids",0),parsed.stats.get("extracts",0)]
	return "BUNKER    /    SAVED RECORD"

func _mark(b:Button, primary:bool) -> void:
	var mid := b.size.y*0.5
	if b.is_hovered() or b.has_focus():
		b.draw_colored_polygon(PackedVector2Array([Vector2(0,mid-9),Vector2(16,mid),Vector2(0,mid+9)]),Design.GOLD)
	elif primary:
		b.draw_line(Vector2(0,mid),Vector2(19,mid),Design.GOLD,3)

func _title() -> Control:
	var logo := Control.new()
	var type := preload("res://assets/ui/haul.svg")
	logo.mouse_filter=MOUSE_FILTER_IGNORE
	logo.custom_minimum_size = Vector2(344,278)
	var print_mat := ShaderMaterial.new()
	print_mat.shader = preload("res://shaders/letterpress.gdshader")
	print_mat.set_shader_parameter("weave",preload("res://assets/ui/press/cloth.png"))
	logo.material=print_mat
	logo.draw.connect(func():
		logo.draw_texture_rect_region(type,Rect2(0,0,336,133),Rect2(0,0,413,164))
		logo.draw_texture_rect_region(type,Rect2(0,140,369,133),Rect2(468,0,462,164),Color("ffd694")))
	return logo

## A window filling the right side of the screen.
func _side_window(title: String) -> VBoxContainer:
	var v := UITheme.window(self, title, Vector2(576,0))
	v.get_node("Title").add_theme_font_size_override("font_size",38)
	v.add_theme_constant_override("separation",14)
	var p := v.get_parent() as Control
	p.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	p.offset_left = -600
	p.offset_right = -24
	p.offset_top = 24
	p.offset_bottom = -24
	p.visible = false
	return v

func _toggle(w: Control) -> void:
	_cancel_confirmation()
	_refresh_bindings()
	_graphics.hide()
	var on := not w.visible
	_settings.visible = false
	_credits.visible = false
	w.visible = on
	if on:
		Design.reveal(w,"Menu")

func _build_credits() -> void:
	var window := _side_window("Credits")
	_credits = window.get_parent()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 9)
	scroll.add_child(v)
	v.add_child(UITheme.label("Interface", 15, UITheme.ACCENT))
	v.add_child(UITheme.wrapped("IBM Plex Mono by IBM Corp. and Chakra Petch by the Chakra Petch Project Authors. SIL Open Font License 1.1. See assets/ui/type.",UITheme.TEXT,518))
	v.add_child(UITheme.wrapped("PSX Horror UI Free by heyheythere - https://heyheythere.itch.io/psx-horror-ui-free - CC BY 4.0 (enlarged, with added symbols)", UITheme.TEXT, 540))
	v.add_child(UITheme.label("Models and animation", 15, UITheme.ACCENT))
	v.add_child(UITheme.wrapped("Sentinel and Spectre adapted from EOTech XPS2-1 holographic scope by 3DGunsmith on Sketchfab (CC BY 4.0). New housings, sensors, controls, glass and finishes. See assets/weapons/attachments/optics/CREDITS.md.", UITheme.TEXT, 518))
	v.add_child(UITheme.wrapped("JLTV and MH-6 Little Bird Helicopter by ALI1388 on Sketchfab (CC BY 4.0). Optimized, textured and rigged for Last Haul. Source links in assets/vehicles/CREDITS.md.", UITheme.TEXT, 518))
	v.add_child(UITheme.wrapped("Tactical Combat Gloves 3D Model by Exactly (CC BY 4.0). Fitted to both player rigs. See assets/survivor/hands/CREDITS.md.", UITheme.TEXT, 518))
	v.add_child(UITheme.wrapped("P9 adapted from 9mm Pistol | First Person Animations by 1Matzh, with models by Urpo and Blue Spirit (CC BY 4.0). Sources and changes in assets/weapons/pistol/CREDITS.md.", UITheme.TEXT, 518))
	v.add_child(UITheme.wrapped("Probable source for the VZOR-4 model is ZENITCO VZOR-4 red dot sight by suspensy on Sketchfab (CC BY 4.0). Glass and textures adapted for Last Haul. See assets/weapons/vzor/CREDITS.md.", UITheme.TEXT, 518))
	v.add_child(UITheme.wrapped("Motion adapted from The 100STYLE Dataset by Ian Mason (CC BY 4.0) and Quaternius Universal Animation Library (CC0). See assets/survivor/anim/LICENSE.txt.",UITheme.TEXT,518))
	v.add_child(UITheme.label("Sound (CC-BY 3.0)", 15, UITheme.ACCENT))
	v.add_child(UITheme.wrapped("ZombiePackSFX by colodical. Horror Sound Effects Library by Little Robot Sound Factory.", UITheme.TEXT, 540))
	v.add_child(UITheme.label("Environmental ambience (CC-BY 4.0)", 15, UITheme.ACCENT))
	v.add_child(UITheme.wrapped("Deep Forest Wind Loop by Tera Mangala (Didier Poglio), from OpenGameArt. Audio by Tera Mangala (Didier Poglio) - https://store.teramangala.com", UITheme.TEXT, 540))
	v.add_child(UITheme.wrapped("Full lists of sounds and textures are in the CREDITS files of assets/audio, assets/textures and assets/ui.", UITheme.DIM, 540))
	window.add_child(UITheme.button("Close", func(): _credits.visible = false))

func _build_settings() -> void:
	var win := _side_window("Settings")
	_settings = win.get_parent()
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = SIZE_EXPAND_FILL
	win.add_child(tabs)
	var v := _tab(tabs,"Controls")
	_slider(v, "Mouse sensitivity", "mouse_sensitivity", 0.03, 0.4)
	_slider(v, "Field of view", "fov", 65.0, 100.0)
	_check(v, "Start in third person", "start_third_person")
	_check(v, "Toggle sprint while moving", "toggle_sprint")
	_choice(v, "Helicopter controls", "aircraft_controls", [["Simple movement", "simple"], ["Classic cyclic", "classic"]])
	var keys := _tab(tabs,"Bindings")
	Flow.search(keys, "Find an action, group or key", "", _filter_keys)
	_binding_status = UITheme.wrapped("Select an action to rebind. FIELD OS shortcuts live in tablet Settings.",UITheme.DIM)
	keys.add_child(_binding_status)
	for group in Game.REMAPPABLE:
		var title := UITheme.label(group[0].to_upper(),16,UITheme.ACCENT)
		keys.add_child(title)
		for entry in group[1]:
			var action: String = entry[0]
			var row := HBoxContainer.new()
			keys.add_child(row)
			var button := UITheme.button("", _listen.bind(action))
			button.size_flags_horizontal = SIZE_EXPAND_FILL
			button.clip_text = true
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.add_child(button)
			row.add_child(UITheme.button("Reset",_reset_key.bind(action)))
			_bind_buttons[action] = [entry[1], button, title]
	keys.visibility_changed.connect(_refresh_bindings)
	_refresh_bindings()
	var sound := _tab(tabs,"Audio")
	_slider(sound, "Master volume", "master_volume", 0.0, 1.0)
	_slider(sound, "Effects volume", "sfx_volume", 0.0, 1.0)
	_slider(sound, "Ambience volume", "ambience_volume", 0.0, 1.0)
	_slider(sound, "Radio volume", "radio_volume", 0.0, 1.0)
	_check(sound, "Radio subtitles", "radio_subtitles")
	var bob := CheckBox.new()
	bob.text = "Subtle head motion"
	bob.button_pressed = Game.settings.head_bob
	bob.toggled.connect(func(on): Game.set_setting("head_bob", on))
	v.add_child(bob)
	var field:=Control.new()
	field.custom_minimum_size.y=145
	field.mouse_filter=MOUSE_FILTER_IGNORE
	field.draw.connect(func():
		var lens:=Vector2(field.size.x*0.5,149)
		var arc:=deg_to_rad(float(Game.settings.fov))*0.5
		for i in range(-60,61,3):
			var axis:=Vector2.UP.rotated(deg_to_rad(i))
			field.draw_line(lens+axis*115,lens+axis*(130 if i%15==0 else 123),Design.PAPER if absf(deg_to_rad(i))<=arc else UITheme.LINE,1.8)
		for side in [-1,1]:
			field.draw_line(lens,lens+Vector2.UP.rotated(arc*side)*115,Design.GOLD,1.5,true)
		field.draw_arc(lens,72,-PI*0.5-arc,-PI*0.5+arc,56,Design.GOLD,3,true)
		field.draw_string(Design.FACE,lens-Vector2(63,26),"%d°"%roundi(Game.settings.fov),HORIZONTAL_ALIGNMENT_CENTER,126,28,Design.PAPER))
	Game.settings_changed.connect(field.queue_redraw)
	v.add_child(field)
	var device := _tab(tabs,"Interface")
	_slider(device,"Interface scale","ui_scale",0.85,1.05)
	_slider(device,"Tablet magnification","tablet_zoom",1.0,1.30)
	_check(device,"Reduced motion","ui_reduce_motion")
	_check(device,"Device scanlines","ui_scanlines")
	_check(device,"Display distortion","ui_distortion")
	_choice(device,"Display effects","ui_quality",GraphicsPanel.OFF_LOW_HIGH)
	Design.calibration(device)
	device.add_child(UITheme.wrapped("Open Settings on the tablet to change FIELD OS shortcuts, sounds, case and display brightness.",UITheme.DIM,420))
	v = _tab(tabs,"Screen")
	var fs := CheckBox.new()
	fs.text = "Fullscreen"
	fs.button_pressed = Game.settings.fullscreen
	fs.toggled.connect(func(on): Game.set_setting("fullscreen", on))
	v.add_child(fs)
	_check(v, "Show FPS", "show_fps")
	v.add_child(UITheme.label("Screen", 13, UITheme.ACCENT))
	var fx := CheckBox.new()
	fx.text = "Screen treatment (F8)"
	fx.button_pressed = Game.settings.post_fx
	fx.toggled.connect(func(on): Game.set_setting("post_fx", on))
	v.add_child(fx)
	_slider(v, "Render scale", "render_scale", 0.25, 1.0)
	_choice(v, "Upscaler", "upscaler", ScreenFx.UPSCALERS)
	_choice(v, "DLSS mode", "dlss_quality", ScreenFx.DLSS_MODES)
	var dlss_note := "" if ScreenFx.dlss_supported() else " The DLSS choice uses FSR 2.2 here."
	v.add_child(UITheme.wrapped("DLSS: " + ScreenFx.dlss_status() + "." + dlss_note, UITheme.DIM, 420))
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
	# The full graphics page, shared with the pause menu, opens in place of this window.
	var gfx := GraphicsPanel.new()
	_graphics = gfx
	gfx.visible = false
	add_child(gfx)
	gfx.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	gfx.grow_horizontal = Control.GROW_DIRECTION_BOTH
	gfx.grow_vertical = Control.GROW_DIRECTION_BOTH
	gfx.closed.connect(func():
		gfx.visible = false
		_settings.visible = true)
	win.add_child(UITheme.button("Graphics quality", func():
		_settings.visible = false
		gfx.visible = true))
	win.add_child(UITheme.button("Close", func(): _settings.visible = false))
	_settings.visible = false

func _tab(tabs:TabContainer, title:String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name=title
	sc.follow_focus=true
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal=SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",12)
	sc.add_child(v)
	return v

func _filter_keys(query: String) -> void:
	for row in _bind_buttons.values():
		row[2].hide()
	for id in _bind_buttons:
		var row: Array = _bind_buttons[id]
		var matches := Flow.matches(query, row[2].text+" "+row[0]+" "+Game.binding_label(id,true))
		row[1].get_parent().visible = matches
		if matches:
			row[2].show()
	_binding_status.text = "No matching controls." if not _bind_buttons.values().any(func(row): return row[1].get_parent().visible) else "Select an action to rebind. Escape cancels."

func _listen(action: String) -> void:
	_refresh_bindings()
	_binding = action
	_bind_buttons[action][1].text = "Press a key or button  /  Esc cancels"

func _cancel_confirmation() -> void:
	_confirm_new = false
	_new_btn.text = "New Game"

func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if _binding == "":
		if event.is_action_pressed("pause"):
			var focus := get_viewport().gui_get_focus_owner()
			if focus is LineEdit:
				focus.release_focus()
			elif _graphics.visible:
				_graphics.closed.emit()
			else:
				_cancel_confirmation()
				_settings.hide()
				_credits.hide()
			get_viewport().set_input_as_handled()
		return
	var binding := Game.binding_of(event)
	if binding == "":
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("pause"):
		_refresh_bindings()
		return
	var conflict := Game.binding_conflict(_binding,event)
	if conflict != "":
		_bind_buttons[_binding][1].text = conflict + "  /  Retry"
		return
	Game.rebind(_binding,binding)
	_refresh_bindings()

func _reset_key(action: String) -> void:
	for event in Game._default_events(action):
		var why := Game.binding_conflict(action,event)
		if why != "":
			_bind_buttons[action][1].text = why
			return
	Game.reset_bindings(action)
	_refresh_bindings()

func _refresh_bindings() -> void:
	_binding = ""
	for action in _bind_buttons:
		var button: Button = _bind_buttons[action][1]
		button.text = "%s    /    %s" % [_bind_buttons[action][0], Game.binding_label(action,true)]
		button.tooltip_text = button.text

func _check(parent: Control, text: String, key: String) -> void:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = bool(Game.settings[key])
	c.visibility_changed.connect(func(): c.set_pressed_no_signal(bool(Game.settings[key])))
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
		var want = choices[i][1]
		var have = Game.settings.get(key)
		if (want is String and String(have) == want) or (not want is String and want == int(have)):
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
	s.step = 0.05 if key in ["ui_scale","tablet_zoom"] else (hi - lo) / 100.0
	s.value = float(Game.settings[key])
	s.custom_minimum_size.x = 130
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(val): Game.set_setting(key, val))
	h.add_child(s)
	var reading := UITheme.label("",15,UITheme.ACCENT,HORIZONTAL_ALIGNMENT_RIGHT)
	reading.custom_minimum_size.x = 60
	h.add_child(reading)
	var sync := func():
		s.set_value_no_signal(Game.settings[key])
		reading.text = "%.2f" % s.value if key == "mouse_sensitivity" else ("%d°" % s.value if key == "fov" else "%d%%" % roundi(s.value * 100))
	# Settings may change again after leaving the menu for a raid.
	s.tree_entered.connect(func():
		Game.settings_changed.connect(sync)
		sync.call())
	s.tree_exiting.connect(func(): Game.settings_changed.disconnect(sync))
	parent.add_child(h)
