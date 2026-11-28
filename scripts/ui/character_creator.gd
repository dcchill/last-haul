extends Control
## New Game character creator. Nothing is saved or erased until the player presses Begin,
## so backing out leaves an existing save untouched.

var look: Dictionary = SurvivorLook.default_look()

var _stage: Node3D
var _model: SurvivorModel
var _yaw := 0.0
var _dragging := false
var _spin := true
var _buttons := {"outfit": {}, "head": {}}
var _blurb: Label

func _ready() -> void:
	theme = UITheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_preview()
	_build_panel()
	_refresh()

func _process(dt: float) -> void:
	if _spin and not _dragging:
		_yaw += dt * 0.45
	if _stage != null:
		_stage.rotation.y = _yaw

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_spin = false
	elif event is InputEventMouseMotion and _dragging:
		_yaw += event.relative.x * 0.01

func _build_preview() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.075, 0.08, 0.078)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.64, 0.62)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 28, 0)
	key.light_energy = 1.5
	key.shadow_enabled = true
	root.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-18, 165, 0)
	rim.light_color = Color(0.85, 0.42, 0.3)
	rim.light_energy = 0.55
	root.add_child(rim)
	var floor_mesh := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.1
	disc.bottom_radius = 1.15
	disc.height = 0.04
	disc.radial_segments = 10
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.17, 0.175, 0.165)
	mat.roughness = 0.95
	disc.material = mat
	floor_mesh.mesh = disc
	floor_mesh.position.y = -0.02
	root.add_child(floor_mesh)
	_stage = Node3D.new()
	# Starts facing the camera (the body's forward is -Z, the camera sits on +Z).
	_yaw = PI
	root.add_child(_stage)
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	# Aimed right of the model, so it stands in the open space left of the panel.
	cam.look_at_from_position(Vector3(0.85, 1.1, 5.0), Vector3(0.85, 0.92, 0), Vector3.UP)
	cam.current = true

func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -520
	panel.offset_right = -32
	panel.offset_top = 32
	panel.offset_bottom = -32
	add_child(panel)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	v.add_child(UITheme.label("CREATE YOUR SURVIVOR", 26, UITheme.TEXT))
	v.add_child(UITheme.label("Appearance only. It does not change your stats.", 14, UITheme.DIM))
	_add_group(v, "OUTFIT", "outfit", SurvivorLook.OUTFITS)
	_add_group(v, "HEAD", "head", SurvivorLook.HEADS)
	_blurb = UITheme.label("", 14, UITheme.DIM)
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blurb.custom_minimum_size.y = 44
	v.add_child(_blurb)
	var grow := Control.new()
	grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(grow)
	v.add_child(UITheme.button("Randomize", randomize_look, 0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var back := UITheme.button("Back", func(): Game.main.show_screen("menu"), 0)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(back)
	var begin := UITheme.button("Begin", begin_game, 0)
	begin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(begin)

func _add_group(parent: Control, title: String, key: String, options: Array) -> void:
	parent.add_child(UITheme.label(title, 15, UITheme.ACCENT))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	for o in options:
		var id: String = o.id
		var b := UITheme.button(o.name, func(): choose(key, id), 0)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
		_buttons[key][id] = b

func choose(key: String, id: String) -> void:
	look[key] = id
	look = SurvivorLook.sanitize(look)
	_refresh()

func randomize_look() -> void:
	look = {"outfit": SurvivorLook.OUTFITS.pick_random().id, "head": SurvivorLook.HEADS.pick_random().id}
	_refresh()

func _refresh() -> void:
	for key in _buttons:
		for id in _buttons[key]:
			(_buttons[key][id] as Button).set_pressed_no_signal(id == look[key])
	var o := SurvivorLook.entry(SurvivorLook.OUTFITS, look.outfit)
	var h := SurvivorLook.entry(SurvivorLook.HEADS, look.head)
	_blurb.text = "%s %s" % [o.blurb, h.blurb]
	if _model != null:
		_model.queue_free()
		_model = null
	_model = SurvivorModel.create(look)
	if _model != null:
		_stage.add_child(_model)

## Starts the new game with this look, replacing any previous save.
func begin_game() -> void:
	Profile.delete_save()
	Profile.new_profile()
	Profile.look = SurvivorLook.sanitize(look)
	Profile.save()
	Game.goto_hub("operations")
