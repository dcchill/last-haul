extends Node3D
## No arguments: playable campus with the existing controller and disposable profile.
## -- --capture=<absolute directory> [--baseline] [--quality=low|high|ultra]

const Materials := preload("res://tools/art_direction/eden_materials.gd")
const Look := preload("res://tools/art_direction/eden_profile.gd")
const Audit := preload("res://tools/art_direction/scene_audit.gd")
const VIEWS := {
	"hq_facade": [Vector3(-109, 2.1, 151), Vector3(-137, 4, 118)],
	"hq_interior": [Vector3(-131, 1.68, 120), Vector3(-122, 2.0, 113)],
	"botanical_paths": [Vector3(-189, 1.68, 156), Vector3(-189, 2.2, 166)],
	"visitor": [Vector3(-77, 1.68, 139), Vector3(-83, 2, 128)],
	"contamination": [Vector3(-189, 1.68, 177), Vector3(-192.2, 1.0, 180)],
	"surface_close": [Vector3(-129, 1.68, 127.5), Vector3(-129, 1.65, 125.8)],
	"equipment_scale": [Vector3(-132, 1.68, 119), Vector3(-134, 1.2, 115.4)],
	"hq_lab": [Vector3(-166, 1.68, 103), Vector3(-171.75, 1.1, 101)],
}
@export var gallery := false
var library := Materials.new()
var zone: ZoneOutdoor
var player: Player
var camera: Camera3D
var quality := "high"
var baseline := false
var output := ""
var post: ColorRect
var smoke := false
var art_root: Node3D

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			output = arg.trim_prefix("--capture=")
		elif arg.begins_with("--quality="):
			quality = arg.trim_prefix("--quality=")
		elif arg == "--baseline":
			baseline = true
		elif arg == "--smoke-test":
			smoke = true
	if not quality in Look.TIERS:
		push_error("quality must be low, high or ultra")
		get_tree().quit(1)
		return
	Profile.save_path = "user://eden_art_benchmark_profile.json"
	Profile.new_profile()
	# Reproducible dev process only; no settings are persisted.
	ScreenFx._layer.visible = false
	ScreenFx._apply_psx(false)
	get_viewport().scaling_3d_scale = 1.0
	_post_processing()
	zone = ZoneOutdoor.new()
	add_child(zone)
	art_root = Node3D.new()
	art_root.name = "BenchmarkContent"
	zone.add_child(art_root)
	if not gallery:
		zone.add_child(load("res://scenes/maps/everglades/districts/terrain.tscn").instantiate())
		art_root.add_child(load("res://scenes/maps/everglades/eden/campus.tscn").instantiate())
	var random := RandomNumberGenerator.new()
	random.seed = 713
	zone.build_outdoor(random, {"time": "day", "weather": "clear"}, "")
	if zone.grade != null:
		zone.grade.set_process(false)
	if gallery:
		_gallery()
	else:
		_specimens()
	if not baseline and DisplayServer.get_name() != "headless":
		var geometry := Audit.geometry(zone)
		library.apply(zone if gallery else art_root)
		Look.apply(zone, quality)
		if Audit.geometry(zone) != geometry:
			push_error("Art profile changed existing geometry or collision")
			get_tree().quit(1)
			return
	player = Player.new()
	player.setup(Profile.loadout, Profile.character)
	player.position = Vector3(0, 1, 7) if gallery else Vector3(-129, 0.1, 120)
	add_child(player)
	if smoke:
		await _smoke_test()
	elif output != "":
		player.set_process(false)
		player.set_physics_process(false)
		camera = Camera3D.new()
		camera.fov = 70
		add_child(camera)
		camera.make_current()
		await _capture()
	else:
		Game.set_mouse_captured(true)
		var layer := CanvasLayer.new()
		var hint := Label.new()
		hint.text = "EDEN ART PREVIEW | WASD / mouse | Esc: release | 1-8: views | G: effects"
		hint.position = Vector2(20, 16)
		layer.add_child(hint)
		add_child(layer)

func _smoke_test() -> void:
	for frame in 60:
		await get_tree().physics_frame
	var origin := player.position
	player.intent_override = DPMIntent.new()
	player.intent_override.move = Vector2(0, -1)
	for frame in 60:
		await get_tree().physics_frame
	player.intent_override.move = Vector2.ZERO
	var moved := Vector2(player.position.x - origin.x, player.position.z - origin.z).length()
	var passed := moved > 0.5 and absf(player.position.y - origin.y) < 0.5
	passed = passed and not zone.containers.is_empty()
	if not zone.containers.is_empty():
		var container: LootContainer = zone.containers[0]
		container.interact(player)
		passed = passed and container.searched and container.grid != null
	var doors := get_tree().get_nodes_in_group("doors")
	passed = passed and not doors.is_empty()
	if not doors.is_empty():
		var door: Door = doors[0]
		var was_open := door.is_open
		if not door.locked:
			door.interact(player)
			passed = passed and door.is_open != was_open
	print("ART smoke: moved=", moved, "m, height_delta=", player.position.y - origin.y,
		", doors=", doors.size(), ", containers=", zone.containers.size(), ", passed=", passed)
	get_tree().quit(0 if passed else 1)

func _post_processing() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var effect := ShaderMaterial.new()
	effect.shader = ScreenFx.SHADER
	effect.set_shader_parameter("grain", 0.025)
	effect.set_shader_parameter("vignette", 0.12)
	effect.set_shader_parameter("contrast", 0.08)
	effect.set_shader_parameter("crush", 0.0)
	post.material = effect
	layer.add_child(post)

func _specimens() -> void:
	# Existing models, for scale/material review only; no new enemies or gameplay.
	zone.container_at(art_root, "crate", Transform3D(Basis.IDENTITY, Vector3(-131.75, 1.16, 121)), "Eden field supplies", "crate")
	# Headless smoke exercises physics/interactions; graphical tests own material review.
	if DisplayServer.get_name() == "headless":
		return
	var display := Node3D.new()
	display.position = Vector3(-134, 0.06, 115.4)
	display.rotation.y = PI
	art_root.add_child(display)
	var survivor := ScavModel.create("scavenger")
	assert(survivor != null, "Existing scavenger model is required")
	display.add_child(survivor)
	var weapon := WeaponModels.build("ak47")
	display.add_child(weapon)
	survivor.hold(weapon)
	var growth := MeshInstance3D.new()
	growth.mesh = Props.entry("root_growth").mesh
	growth.position = Vector3(-192.2, 0.85, 180)
	var tissue := library.family("tissue", 1, true).duplicate() as ShaderMaterial
	tissue.set_shader_parameter("tint", Color("b77b72"))
	tissue.set_shader_parameter("roughness_add", -0.16)
	growth.material_override = tissue
	art_root.add_child(growth)
	PbrRemat.apply(growth, "contaminated")
	var microscope := KitLib.instance("microscope", {"solid": false, "wear": "abandoned"})
	microscope.position = Vector3(-171.75, 1.01, 101)
	art_root.add_child(microscope)
	if not baseline and DisplayServer.get_name() != "headless":
		var haze := FogVolume.new()
		haze.size = Vector3(8, 2.2, 7)
		haze.position = Vector3(-192.2, 1.0, 180)
		var fog := FogMaterial.new()
		fog.density = 0.018
		fog.albedo = Color("72934b")
		haze.material = fog
		art_root.add_child(haze)

func _gallery() -> void:
	var ground := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(32, 0.2, 18)
	ground.mesh = plane
	ground.material_override = PbrLib.get_mat("pbr_concrete@aged")
	zone.add_child(ground)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = plane.size
	shape.shape = box
	body.add_child(shape)
	zone.add_child(body)
	var keys := Materials.FAMILIES.keys()
	for i in keys.size():
		var sphere := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radial_segments = 12
		mesh.rings = 6
		sphere.mesh = mesh
		sphere.material_override = library.family(keys[i])
		sphere.position = Vector3((i % 6 - 2.5) * 2.4, 1.0, -float(i / 6) * 2.8)
		zone.add_child(sphere)
		var label := Label3D.new()
		label.text = keys[i]
		label.font_size = 32
		label.pixel_size = 0.007
		label.position = sphere.position + Vector3(0, -0.65, 0.7)
		zone.add_child(label)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4, -3)
	lamp.light_color = Color("e5b447")
	lamp.light_energy = 3.0
	lamp.omni_range = 12
	zone.add_child(lamp)

func _capture() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Visual evidence requires a graphical renderer")
		get_tree().quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Cannot create evidence directory: " + output)
		get_tree().quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var records := []
	var views := {"materials_day": [Vector3(2.5, 3.8, 9), Vector3(0, 1, -2)],
		"materials_interior": [Vector3(2.5, 3.8, 9), Vector3(0, 1, -2)]} if gallery else VIEWS
	for id: String in views:
		if id == "materials_interior":
			for sun: DirectionalLight3D in zone.find_children("*", "DirectionalLight3D", true, false):
				sun.visible = false
			for world: WorldEnvironment in zone.find_children("*", "WorldEnvironment", true, false):
				world.environment.ambient_light_energy = 0.22
				world.environment.background_mode = Environment.BG_COLOR
				world.environment.background_color = Color("242b30")
		camera.look_at_from_position(views[id][0], views[id][1])
		for frame in 90:
			await get_tree().process_frame
		var samples: Array[float] = []
		var last := Time.get_ticks_usec()
		for frame in 180:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			samples.append((now - last) / 1000.0)
			last = now
		await RenderingServer.frame_post_draw
		var error := get_viewport().get_texture().get_image().save_png(output.path_join(id + ".png"))
		if error != OK:
			push_error("Screenshot failed: " + id)
			get_tree().quit(1)
			return
		samples.sort()
		var median := (samples[89] + samples[90]) * 0.5
		var duration := 0.0
		for sample in samples:
			duration += sample
		records.append({"view": id, "camera": str(views[id]), "median_ms": median, "p95_ms": samples[170],
			"fps_from_median": 1000.0 / median, "duration_ms": duration, "frames": samples.size(), "warmup_frames": 90,
			"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			"video_memory_bytes": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
			"static_memory_bytes": Performance.get_monitor(Performance.MEMORY_STATIC), "samples_ms": samples})
		print("ART captured ", id, " median ", samples[90], " ms")
	post.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(output.path_join("effects_off.png"))
	var report := {"engine": Engine.get_version_info(), "adapter": RenderingServer.get_video_adapter_name(),
		"cpu": OS.get_processor_name(), "os": OS.get_name(), "scene": scene_file_path,
		"renderer": RenderingServer.get_current_rendering_method(), "resolution": str(get_viewport().size),
		"quality": quality, "baseline": baseline, "seed": 713, "ai_count": 0, "physics": "existing player, idle",
		"workload": "fixed cameras; no combat, AI or multiplayer; CPU/GPU timing unavailable", "views": records}
	var file := FileAccess.open(output.path_join("performance.json"), FileAccess.WRITE)
	if file == null:
		push_error("Cannot write performance report")
		get_tree().quit(1)
		return
	file.store_string(JSON.stringify(report, "\t"))
	var audit := FileAccess.open(output.path_join("scene_audit.json"), FileAccess.WRITE)
	if audit == null:
		push_error("Cannot write scene audit")
		get_tree().quit(1)
		return
	audit.store_string(JSON.stringify(Audit.inspect(zone), "\t"))
	get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		Game.set_mouse_captured(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)
	if event is InputEventKey and event.pressed and event.keycode == KEY_G:
		post.visible = not post.visible
	if event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_8 and not gallery:
		var view: Array = VIEWS.values()[event.keycode - KEY_1]
		player.position = view[0] - Vector3(0, 1.62, 0)
		player.velocity = Vector3.ZERO
