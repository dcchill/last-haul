extends "res://tools/art_direction/benchmark.gd"
## Standalone lab and playable Eden review. Neither entry point is used by raids.

const Effect := preload("res://rendering/dkrp/dkrp_compositor.gd")
const Defaults := preload("res://rendering/dkrp/profiles/dithered_impressionism.tres")
const BlueNoise := preload("res://rendering/dkrp/textures/blue_noise.png")
const DebugPanel := preload("res://rendering/dkrp/debug/debug_panel.gd")
const LAB_VIEWS := {
	"surfaces": [Vector3(0, 2, 7), Vector3(0, 1, -2)],
	"ranges": [Vector3(42, 1.68, 7), Vector3(42, 1.55, -25)],
	"corridor": [Vector3(12, 1.65, 6), Vector3(12, 1.5, -5)],
	"waterline": [Vector3(-11, 2.3, 6), Vector3(-11, 0.1, -3)],
}
const LIGHTING := ["Daylight", "Sunset", "Night", "Flashlight only"]
const OPTICS := ["Iron sights", "Red dot", "Holographic", "6× scope", "Thermal"]
const ATTACHMENTS := ["", "part_red_dot", "part_holo_sight", "part_scope_6x", ""]
const RANGES := [5.0, 12.0, 25.0, 50.0, 100.0, 150.0]

var profile := Defaults.duplicate()
var effect := Effect.new()
var preview_camera: Camera3D
var debug_panel: CanvasLayer
var debug_mode := 0
var split := 0.0
var _optic := false
var _light: SpotLight3D
var _sun: DirectionalLight3D
var _environment: Environment
var _day: Environment
var _sun_rotation: Vector3
var _sun_color: Color
var _sun_energy: float
var _movers: Array[Node3D] = []
var _clear_range := false
var _out := ""
var _perf_only := false
var _optics_test := false
var _verify := false
var _motion := false
var _capture_errors := 0
var _msaa := -1
var _graphics_panel: GraphicsPanel
var _kuwahara_strength := 1.0
var _dither_strength := 1.0

func _ready() -> void:
	super._ready()
	if not is_instance_valid(player) or smoke or not output.is_empty():
		return
	# The benchmark already stacks this material below its review UI.
	var material := post.material as ShaderMaterial
	material.set_shader_parameter("dkrp_blue_noise", BlueNoise)
	material.set_shader_parameter("dkrp_mask", effect.mask)
	material.set_shader_parameter("grain", 0.0)
	effect.mask.changed.connect(_update_display_mask, CONNECT_DEFERRED)
	get_window().size_changed.connect(_update_display_mask)
	_sun = zone.find_children("*", "DirectionalLight3D", true, false)[0]
	var world: WorldEnvironment = zone.find_children("*", "WorldEnvironment", true, false)[0]
	_environment = world.environment
	_day = _environment.duplicate()
	_sun_rotation = _sun.rotation
	_sun_color = _sun.light_color
	_sun_energy = _sun.light_energy
	preview_camera = player.camera
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dkrp-capture="):
			_out = arg.trim_prefix("--dkrp-capture=")
		elif arg == "--dkrp-perf":
			_perf_only = true
		elif arg == "--dkrp-optics":
			_optics_test = true
		elif arg == "--dkrp-verify":
			_verify = true
		elif arg == "--dkrp-motion":
			_motion = true
	if not _out.is_empty():
		player.process_mode = Node.PROCESS_MODE_DISABLED
		player.hide()
		preview_camera = Camera3D.new()
		preview_camera.near = 0.02
		preview_camera.fov = 70.0
		add_child(preview_camera)
		preview_camera.make_current()
		for layer in get_children():
			if layer is CanvasLayer and layer != post.get_parent():
				layer.hide()
	_light = SpotLight3D.new()
	_light.spot_range = 24.0
	_light.spot_angle = 32.0
	_light.light_energy = 4.0
	_light.shadow_enabled = true
	_light.hide()
	preview_camera.add_child(_light)

	var compositor := Compositor.new()
	compositor.compositor_effects = [effect]
	preview_camera.compositor = compositor
	update_effect()
	if not _out.is_empty():
		await _capture_review()
		return
	debug_panel = DebugPanel.new()
	debug_panel.preview = self
	add_child(debug_panel)
	_add_graphics_panel()
	Game.settings_changed.connect(_apply_graphics_settings)
	_apply_graphics_settings()

func _add_graphics_panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 13
	add_child(layer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.theme = UITheme.theme()
	layer.add_child(center)
	_graphics_panel = GraphicsPanel.new()
	_graphics_panel.hide()
	_graphics_panel.closed.connect(_show_graphics.bind(false))
	center.add_child(_graphics_panel)

func _show_graphics(open: bool) -> void:
	_graphics_panel.visible = open
	if open:
		debug_panel.hide()
	player.ui_open = open
	Game.set_mouse_captured(not open)

func _apply_graphics_settings() -> void:
	_kuwahara_strength = _graphics_strength("dkrp_kuwahara")
	_dither_strength = _graphics_strength("dkrp_dither")
	update_effect()

func _graphics_strength(effect_key: String) -> float:
	return clampf(float(Graphics.setting(effect_key + "_strength")), 0.0, 1.0) if Graphics.setting(effect_key) else 0.0

func _gallery() -> void:
	super._gallery()
	_box(Vector3(0, -0.15, -81), Vector3(36, 0.2, 179), "pbr_concrete@aged")
	_box(Vector3(45.5, -0.15, -81), Vector3(54, 0.2, 179), "pbr_concrete@aged")
	_box(Vector3(-5, 1.55, -0.8), Vector3(5, 3, 0.2), "pbr_brick_red@aged")
	_box(Vector3(4.0, 1.55, -2.0), Vector3(5, 3, 0.2), "pbr_concrete@aged")
	_box(Vector3(7.4, 1.55, -2.0), Vector3(1.5, 3, 0.2), "pbr_metal_painted_olive@rusted")
	_box(Vector3(10.5, 1.6, -0.5), Vector3(0.2, 3.2, 15), "pbr_concrete@aged")
	_box(Vector3(13.5, 1.6, -0.5), Vector3(0.2, 3.2, 15), "pbr_brick_red@aged")
	_box(Vector3(12, 3.3, -0.5), Vector3(3.2, 0.2, 15), "pbr_concrete@aged")
	var fixture := load("res://assets/third_party/meshy/outboard_motor/outboard_motor.glb") as PackedScene
	_place(fixture.instantiate(), Vector3(2.8, 0, -0.3))
	_place(KitLib.instance("microscope", {"solid": false, "wear": "abandoned"}), Vector3(-2.3, 0.93, 0.2))
	_place(KitLib.instance("industrial_workbench", {"solid": false}), Vector3(-2.3, 0, 0.2))
	_place(ItemModels.build("med_bandage"), Vector3(-2.0, 0.95, 0.4))
	_place(InfectedModels.build("runner"), Vector3(4.5, 0, -0.9))
	Props.place(zone, "workbench", Vector3(4.6, 0, -1.6), 0.0, false)
	var water := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(7, 13)
	water.mesh = surface
	water.material_override = Mats.get_mat("water")
	_place(water, Vector3(-11, 0.04, -2.5))
	var reeds := preload("res://assets/realism_props/waterside_reeds.glb")
	var palm := preload("res://assets/trees/palm_a.glb")
	for i in 8:
		_place(reeds.instantiate(), Vector3(-8.0 - (i % 2) * 6.0, 0, 4 - i * 1.5))
	for i in 4:
		_place(palm.instantiate(), Vector3(-14.5 + i * 2.1, 0, -7.0 - i * 0.4))
	for i in RANGES.size():
		var actor := ScavModel.create("scavenger")
		_place(actor, _target_origin(i))
		_movers.append(actor)

func _place(node: Node3D, at: Vector3) -> void:
	zone.add_child(node)
	node.position = at

func _box(at: Vector3, dimensions: Vector3, surface: String) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	box.size = dimensions
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	mesh.mesh = box
	mesh.material_override = PbrLib.get_mat(surface)
	body.add_child(mesh)
	_place(body, at)

func _process(_dt: float) -> void:
	if not is_instance_valid(preview_camera):
		return
	var optic := preview_camera == player.camera and player.weapons.ads_t > 0.05
	var msaa := get_viewport().msaa_3d
	if optic != _optic or msaa != _msaa:
		_optic = optic
		_msaa = msaa
		update_effect()
	if _out.is_empty():
		_move_targets(Time.get_ticks_msec() * 0.002)

func _move_targets(phase: float) -> void:
	for i in _movers.size():
		var swing := sin(phase + i)
		_movers[i].position = _target_origin(i) + Vector3(0.55 * swing, 0, 0)
		_movers[i].rotation.y = 0.55 * swing

func _target_origin(index: int) -> Vector3:
	var distance: float = RANGES[index]
	if _clear_range:
		return Vector3(42.0 + (index - 2.5) * distance * 0.075, -0.05, 7.0 - distance)
	return Vector3((index - 1.8) * distance * 0.08, 0, 7.0 - distance)

func update_effect() -> void:
	effect.configure(profile, debug_mode, split, _optic, true, _kuwahara_strength, _dither_strength)
	if get_viewport().msaa_3d != Viewport.MSAA_DISABLED:
		effect.enabled = false
	var material := post.material as ShaderMaterial
	_update_display_mask()
	material.set_shader_parameter("dkrp_pattern", profile.dithering_mode)
	material.set_shader_parameter("dkrp_pattern_scale", profile.pattern_scale)
	material.set_shader_parameter("dkrp_intensity", profile.dithering_intensity)
	material.set_shader_parameter("dkrp_strength", _dither_strength)
	material.set_shader_parameter("dkrp_quantization", profile.tonal_quantization)
	material.set_shader_parameter("dkrp_shadow", profile.shadow_falloff)
	material.set_shader_parameter("dkrp_highlight", profile.highlight_falloff)

func _update_display_mask() -> void:
	var expected := Vector2i(Vector2(get_window().size) * get_viewport().scaling_3d_scale)
	var ready := effect.mask.get_size() == Vector2(expected)
	var material := post.material as ShaderMaterial
	material.set_shader_parameter("dkrp_enabled",
		ready and effect.enabled and _dither_strength > 0.0 and (debug_mode == 0 or debug_mode == 3))

func equip_optic(index: int) -> void:
	var stack := ItemStack.create("rifle_parallax" if index == 4 else "rifle_m4_carbine")
	if not ATTACHMENTS[index].is_empty():
		stack.parts["optic"] = ItemStack.create(ATTACHMENTS[index])
	player.loadout.unequip("primary")
	player.loadout.equip("primary", stack)
	player.weapons.equip_initial()

func set_lighting(index: int) -> void:
	_sun.visible = index < 2
	_sun.rotation = _sun_rotation if index == 0 else Vector3(deg_to_rad(-12), _sun_rotation.y, 0)
	_sun.light_energy = _sun_energy if index == 0 else _sun_energy * 0.65
	_sun.light_color = _sun_color if index == 0 else Color("ffc893")
	_environment.ambient_light_source = _day.ambient_light_source if index == 0 else Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = [_day.ambient_light_color, Color("9a9ab3"), Color("647c9c"), Color.BLACK][index]
	_environment.ambient_light_energy = [_day.ambient_light_energy, 0.42, 0.17, 0.0][index]
	_environment.background_mode = _day.background_mode if index < 2 else Environment.BG_COLOR
	_environment.background_color = _day.background_color if index < 2 else Color("101825")
	_environment.fog_light_color = [_day.fog_light_color, Color("8f7470"), Color("243343"), Color("101723")][index]
	_environment.fog_light_energy = _day.fog_light_energy if index < 2 else _day.fog_light_energy * 0.55
	_environment.sky = _day.sky if index < 2 else null
	_light.visible = index == 3

func go_to_view(index: int) -> void:
	var points: Array = (LAB_VIEWS if gallery else VIEWS).values()[index]
	# The range chart needs an unobstructed baseline beyond Eden's authored 90 m fog.
	_clear_range = gallery and index == 1
	_environment.fog_enabled = _day.fog_enabled and not _clear_range
	_environment.volumetric_fog_enabled = _day.volumetric_fog_enabled and not _clear_range
	for i in _movers.size():
		_movers[i].position = _target_origin(i)
	if preview_camera == player.camera:
		player.position = points[0] - Vector3(0, 1.62, 0)
		player.velocity = Vector3.ZERO
		var direction: Vector3 = (points[1] - points[0]).normalized()
		player._yaw = atan2(-direction.x, -direction.z)
		player._pitch = asin(direction.y)
	else:
		preview_camera.look_at_from_position(points[0], points[1])

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_graphics_panel) and _graphics_panel.visible and event.is_action_pressed("pause"):
		_show_graphics(false)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F5 and is_instance_valid(_graphics_panel):
			_show_graphics(not _graphics_panel.visible)
			return
		if event.keycode == KEY_F7:
			profile.enabled = not profile.enabled
			update_effect()
			debug_panel.refresh()
			return
		if event.keycode == KEY_F6 and is_instance_valid(_graphics_panel) and not _graphics_panel.visible:
			debug_panel.visible = not debug_panel.visible
			Game.set_mouse_captured(not debug_panel.visible)
			return
	super._unhandled_input(event)

func _capture_review() -> void:
	if not Effect.supported() or DirAccess.make_dir_recursive_absolute(_out) != OK:
		push_error("DKRP capture needs Forward+ and a writable output directory")
		get_tree().quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	go_to_view(0)
	var records: Array = []
	if _optics_test:
		await _capture_optics()
	elif _verify:
		await _verify_presets()
	elif _motion:
		await _capture_motion()
	elif _perf_only:
		for preset in [0, 3]:
			profile.quality = preset
			update_effect()
			records.append(await _measure())
	else:
		var views := LAB_VIEWS.keys() if gallery else VIEWS.keys()
		for index in views.size():
			go_to_view(index)
			set_lighting(0)
			await _pair(views[index] + "_day")
		go_to_view(0)
		for index in [1, 2, 3]:
			set_lighting(index)
			await _pair("lighting_" + str(index))
		set_lighting(0)
		debug_mode = 3
		update_effect()
		await _shot("dither_only")
		debug_mode = 0
		profile.kuwahara_blend = 0.50
		update_effect()
		await _shot("restrained")
		profile.kuwahara_blend = Defaults.kuwahara_blend
		profile.radius_scale = 1.0
		profile.anisotropy_strength = 0.75
		update_effect()
		await _shot("previous_default")
		profile.radius_scale = Defaults.radius_scale
		profile.anisotropy_strength = Defaults.anisotropy_strength
		split = 0.5
		update_effect()
		await _shot("split")
		split = 0.0
		update_effect()
		records.append(await _measure())
	var file := FileAccess.open(_out.path_join("performance.json"), FileAccess.WRITE)
	if file == null:
		push_error("Cannot save DKRP performance report")
		get_tree().quit(1)
		return
	file.store_string(JSON.stringify({"engine": Engine.get_version_info().string,
		"adapter": RenderingServer.get_video_adapter_name(), "window_size": str(get_window().size),
		"scene": scene_file_path, "samples": records}, "\t"))
	get_tree().quit(0 if _capture_errors == 0 else 1)

func _capture_optics() -> void:
	preview_camera.compositor = null
	preview_camera = player.camera
	var compositor := Compositor.new()
	compositor.compositor_effects = [effect]
	preview_camera.compositor = compositor
	preview_camera.make_current()
	player.show()
	player.process_mode = Node.PROCESS_MODE_INHERIT
	Game.set_mouse_captured(true)
	player.position = Vector3(0, 0.1, 7)
	player.set_physics_process(false)
	for index in OPTICS.size():
		equip_optic(index)
		player.weapons.state = "idle"
		if index == 4:
			player.weapons.thermal.cycle_mode()
		Input.action_press("aim")
		for i in 45:
			await RenderingServer.frame_post_draw
		if index == 4:
			await get_tree().create_timer(0.9).timeout
		Input.action_release("aim")
		player.process_mode = Node.PROCESS_MODE_DISABLED
		var mode: String = OPTICS[index]
		print("DKRP optics ", mode, " ads=", player.weapons.ads_t, " scope=", player.weapons.scope_overlay(),
			" thermal=", player.weapons.thermal.shown if index == 4 else "", " effect active=", effect.enabled)
		var optical_zoom := index < 3 or player.weapons.scope_overlay() >= 0.9
		var thermal_mode := index != 4 or ThermalOptic.is_thermal(player.weapons.thermal.shown)
		if not _optic or effect.enabled or not optical_zoom or not thermal_mode:
			push_error("DKRP optic bypass validation failed for " + mode)
			_capture_errors += 1
		await _pair("optic_" + str(index))
		player.process_mode = Node.PROCESS_MODE_INHERIT
	await _capture_weapon_effects()
	Game.set_mouse_captured(false)

func _capture_weapon_effects() -> void:
	equip_optic(0)
	player.weapons.stack.parts["side"] = ItemStack.create("part_weapon_light")
	player.weapons.equip_initial()
	await get_tree().create_timer(0.4).timeout
	player.process_mode = Node.PROCESS_MODE_DISABLED
	if not effect.enabled or _optic:
		push_error("DKRP remained bypassed after lowering the optic")
		_capture_errors += 1
	set_lighting(2)
	player.flashlight.show()
	await _pair("weapon_light")
	player.flashlight.hide()
	# Hold the existing flash mesh and its light for both captures.
	player.weapons.flash.show()
	player.weapons.flash_light.light_energy = 3.0
	await _pair("muzzle_flash")
	player.weapons.flash.hide()
	player.weapons.flash_light.light_energy = 0.0

func _verify_presets() -> void:
	await _shot("high")
	profile.quality = 0
	update_effect()
	await _shot("off")
	if effect.enabled:
		push_error("DKRP Off left a compositor active")
		_capture_errors += 1
	for preset in [1, 2, 4]:
		profile.quality = preset
		profile.dithering_mode = preset - 1 if preset < 4 else 2
		update_effect()
		await _shot("preset_" + str(preset))
	get_window().size = Vector2i(1281, 721)
	await _shot("odd_resize")
	for mode in range(1, 12):
		debug_mode = mode
		update_effect()
		await _shot("debug_" + str(mode))
	debug_mode = 0
	await _verify_graphics_controls()
	get_viewport().msaa_3d = Viewport.MSAA_2X
	await _shot("msaa_bypass")
	if effect.enabled:
		push_error("DKRP did not bypass MSAA")
		_capture_errors += 1

func _verify_graphics_controls() -> void:
	var original := Game.settings.duplicate()
	var window_size := get_window().size
	get_window().size = Vector2i(1024, 600)
	update_effect()
	_add_graphics_panel()
	_graphics_panel.show()
	await _shot("graphics_settings")
	_graphics_panel.hide()
	get_window().size = window_size
	Game.settings.dkrp_kuwahara = true
	Game.settings.dkrp_dither = true
	Game.settings.dkrp_kuwahara_strength = 1.0
	Game.settings.dkrp_dither_strength = 1.0
	for mode in ["kuwahara_only", "dither_only", "both_off", "half_strength", "zero_strength"]:
		Game.settings.dkrp_kuwahara = mode in ["kuwahara_only", "half_strength", "zero_strength"]
		Game.settings.dkrp_dither = mode in ["dither_only", "half_strength", "zero_strength"]
		var strength := 0.0 if mode == "zero_strength" else (0.5 if mode == "half_strength" else 1.0)
		Game.settings.dkrp_kuwahara_strength = strength
		Game.settings.dkrp_dither_strength = strength
		_apply_graphics_settings()
		await _shot("graphics_" + mode)
		var active: bool = mode in ["kuwahara_only", "dither_only", "half_strength"]
		var dither_on := bool((post.material as ShaderMaterial).get_shader_parameter("dkrp_enabled"))
		if effect.enabled != active or dither_on != (mode in ["dither_only", "half_strength"]):
			push_error("DKRP graphics control verification failed: " + mode)
			_capture_errors += 1
	Game.settings = original
	_kuwahara_strength = 1.0
	_dither_strength = 1.0
	update_effect()

func _capture_motion() -> void:
	go_to_view(1 if gallery else 2)
	for state in ["before", "after"]:
		profile.enabled = state == "after"
		update_effect()
		for index in 12:
			var offset := float(index) * 0.08
			_move_targets(float(index) * 0.32)
			var points: Array = LAB_VIEWS.ranges if gallery else VIEWS.botanical_paths
			preview_camera.look_at_from_position(points[0] + Vector3(offset, 0, 0), points[1])
			await _shot("motion_%s_%02d" % [state, index], 2)

func _pair(id: String) -> void:
	profile.enabled = false
	update_effect()
	await _shot(id + "_before")
	profile.enabled = true
	update_effect()
	await _shot(id + "_after")

func _shot(id: String, settle_frames := 8) -> void:
	for i in settle_frames:
		await RenderingServer.frame_post_draw
	var error := get_viewport().get_texture().get_image().save_png(_out.path_join(id + ".png"))
	if error != OK:
		push_error("DKRP screenshot failed: " + id)
		_capture_errors += 1
	print("DKRP screenshot ", id, " (", error, ")")

func _measure() -> Dictionary:
	for i in 12:
		await RenderingServer.frame_post_draw
	var gpu: Array[float] = []
	var frame_times: Array[float] = []
	var pass_times: Array[Dictionary] = []
	var last_sample := -1
	var last := Time.get_ticks_usec()
	for i in 45:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frame_times.append((now - last) / 1000.0)
		last = now
		var sample := effect.timings()
		if profile.active() and not sample.is_empty() and sample.frame != last_sample:
			last_sample = sample.frame
			gpu.append(sample.total_ms)
			pass_times.append(sample)
	gpu.sort()
	frame_times.sort()
	var result := {"preset": profile.quality, "gpu_ms_median": gpu[gpu.size() / 2] if not gpu.is_empty() else null,
		"frame_ms_median": frame_times[frame_times.size() / 2], "frame_ms_p95": frame_times[42],
		"gpu_pass_samples": pass_times, "frames": frame_times.size()}
	print("DKRP timing ", result.preset, " ", result.gpu_ms_median, " ms compute, ", result.frame_ms_median, " ms frame")
	return result
