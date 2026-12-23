extends TextureRect
## Dedicated first-person render layer. Prevents near walls clipping through the display.
const RES := Vector2i(1360, 800)
const GLASS := Vector2(0.175, 0.10294)
var view := SubViewport.new()
var screen := SubViewport.new()
var cam := Camera3D.new()
var rig := Node3D.new()
var panel := MeshInstance3D.new()
var glass := ShaderMaterial.new()
var _refresh_tween: Tween
var _sway := Vector2.ZERO
var _brightness := -1.0
var housing := preload("res://scripts/field_os/housing.gd").new()
var fill := OmniLight3D.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.transparent_bg = true
	view.own_world_3d = true
	view.gui_disable_input = true
	add_child(view)
	texture = view.get_texture()
	cam.near = 0.01
	cam.fov = 22.0
	view.add_child(cam)
	view.add_child(rig)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-36, -28, 0)
	light.light_energy = 1.5
	view.add_child(light)
	fill.position = Vector3(0, 0.04, -0.17)
	fill.omni_range = 0.32
	fill.light_energy = 0.025
	fill.light_color = Color("d7f0de")
	view.add_child(fill)
	screen.size = RES
	screen.disable_3d = true
	screen.msaa_2d = Viewport.MSAA_DISABLED
	screen.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	screen.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	screen.gui_embed_subwindows = true
	screen.handle_input_locally = true
	view.add_child(screen)
	var mesh := QuadMesh.new()
	mesh.size = GLASS
	panel.mesh = mesh
	glass.shader = preload("res://shaders/field_glass.gdshader")
	glass.set_shader_parameter("screen",screen.get_texture())
	panel.material_override = glass
	Game.settings_changed.connect(_configure)
	_configure()
	panel.position.z = 0.001
	rig.add_child(panel)
	housing.build(rig)
	sleep()

func _configure() -> void:
	var quality := int(Game.settings.ui_quality)
	glass.set_shader_parameter("raster",0.046 if quality>0 and Game.settings.ui_scanlines else 0.0)
	glass.set_shader_parameter("detailed",quality>1)
	if Game.settings.ui_reduce_motion or quality==0 or not Game.settings.ui_distortion:
		_stop_refresh()

func _stop_refresh() -> void:
	if _refresh_tween:
		_refresh_tween.kill()
	glass.set_shader_parameter("sweep",-1.0)
	glass.set_shader_parameter("fault",0.0)

func refresh(fault := 0.0) -> void:
	_stop_refresh()
	if Game.settings.ui_reduce_motion or Game.settings.ui_quality==0:
		return
	_refresh_tween = create_tween()
	if Game.settings.ui_distortion:
		_refresh_tween.tween_property(glass,"shader_parameter/fault",0.0,0.22).from(fault)
	if Game.settings.ui_scanlines:
		_refresh_tween.parallel().tween_property(glass,"shader_parameter/sweep",1.35,0.24).from(-0.3)
	if not Game.settings.ui_distortion and not Game.settings.ui_scanlines:
		_stop_refresh()

func _visible_height(aspect: float) -> float:
	return maxf(0.161, 0.259 / aspect) / clampf(Game.settings.tablet_zoom, 1.0, 1.3)

func _sync_resolution() -> void:
	# Canvas stretch measures the HUD in logical units. Render the case in output pixels.
	var pixels := Vector2i(get_viewport().get_texture().get_size())
	if pixels.x < 2 or pixels.y < 2:
		return
	if view.size != pixels:
		view.size = pixels
	# Keep layout and projected pointer coordinates in RES units at every reading distance.
	var glass_height := pixels.y * GLASS.y / _visible_height(float(pixels.x) / pixels.y)
	var scale_factor := clampf(glass_height / RES.y, 1.0, 2.0)
	var target := Vector2i((Vector2(RES) * scale_factor).round())
	if screen.size != target:
		screen.size = target

func wake() -> void:
	screen.size_2d_override = RES
	screen.size_2d_override_stretch = true
	_sync_resolution()
	screen.transparent_bg = false
	refresh()
	show()
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screen.process_mode = Node.PROCESS_MODE_INHERIT

func sleep() -> void:
	_stop_refresh()
	hide()
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# Release the full-resolution 3D buffers while the tablet is stowed.
	view.size = Vector2i(2, 2)
	screen.process_mode = Node.PROCESS_MODE_DISABLED

func follow(player: Player, dt: float) -> void:
	var motion := Vector2.ZERO
	if player.body and player.body.anim and not player.seated() and player.dpm.state.grounded:
		var step := TAU*player.body.phase()
		motion = Vector2(sin(step)*.0012,-cos(step*2)*.0008)*player.body.anim.moving
	_sway = _sway.lerp(motion,1-exp(-11*dt))

func pose(fraction: float, prefs: Dictionary) -> void:
	_sync_resolution()
	var t := smoothstep(0.0, 1.0, fraction)
	if Game.settings.ui_reduce_motion:
		t = 1.0
		modulate.a = fraction
	else:
		modulate.a = 1.0
	var aspect := size.x / maxf(1, size.y)
	var depth := _visible_height(aspect) / (2.0 * tan(deg_to_rad(cam.fov * 0.5)))
	rig.position = Vector3(-0.04, -0.175, -0.09) * (1.0 - t) + Vector3(-0.005, -0.001, -depth)
	rig.rotation = Vector3(-0.9, -0.35, 0.35) * (1.0 - t) + Vector3(-0.033, 0.043, -0.012)
	if not Game.settings.ui_reduce_motion:
		# Position and pointer ray use the same real glass panel throughout.
		var arc := sin(PI*t)
		rig.position += Vector3(-.012*arc+_sway.x*t,.013*arc+_sway.y*t,.033*arc)
		rig.rotation.z -= .07*arc
	if _brightness != prefs.brightness:
		_brightness = prefs.brightness
		glass.set_shader_parameter("gain",pow(_brightness,2.2))
	fill.light_energy = 0.025 * prefs.brightness
	housing.set_case(prefs.case)

func point(pos: Vector2) -> Vector2:
	var uv := pos / size * Vector2(view.size)
	var inv := panel.global_transform.affine_inverse()
	var origin := inv * cam.project_ray_origin(uv)
	var ray := inv.basis * cam.project_ray_normal(uv)
	if absf(ray.z) < 0.00001:
		return Vector2(-1, -1)
	var hit := origin - ray * (origin.z / ray.z)
	return (Vector2(hit.x, -hit.y) / GLASS + Vector2.ONE * 0.5) * Vector2(RES)

func route(event: InputEvent) -> void:
	var e := event.duplicate() as InputEvent
	if e is InputEventMouse:
		var at := point(e.position)
		if e is InputEventMouseMotion:
			e.relative = at - point(e.position - e.relative)
		if e is InputEventMouseButton and e.pressed and not Rect2(Vector2.ZERO, Vector2(RES)).has_point(at):
			return
		e.position = at
		e.global_position = at
	screen.push_input(e, true)
