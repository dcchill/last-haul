extends Node
## Rendering check for the M-77's thermal imaging (needs a GPU, so not part of the headless suites):
##   godot --path . --position -4000,-4000 res://tests/thermal_occlusion.tscn
## Two identical warm bodies stand 8 m away, one behind a wall. A scope-style camera that renders the
## signature layer must read heat on the open one and nothing on the hidden one, and a camera without
## the layer (the player's own view) must read heat nowhere. Exits 0 on success.

var _fails := 0

func _ready() -> void:
	await _run()
	print("THERMAL OCCLUSION: %s" % ("PASSED" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)

func _check(ok: bool, msg: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + msg)
	if not ok:
		_fails += 1

func _view(mask: int) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.use_hdr_2d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = false
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.cull_mask = mask
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.5)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = env
	vp.add_child(cam)
	cam.position = Vector3(0, 1.0, 0)
	return vp

func _body(x: float) -> ThermalSignature:
	var root := Node3D.new()
	root.position = Vector3(x, 0, -8.0)
	add_child(root)
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.35
	cap.height = 1.8
	mi.mesh = cap
	mi.position.y = 0.9
	mi.layers = Zone.CHARACTER_LAYER
	root.add_child(mi)
	var sig := ThermalSignature.attach(root, "human", root)
	return sig

func _run() -> void:
	var world := Node3D.new()
	add_child(world)
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 3.0, 0.2)
	wall.mesh = bm
	wall.position = Vector3(-1.2, 1.5, -5.0)
	add_child(wall)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 30, 0)
	add_child(light)
	var hidden := _body(-1.2)
	var open := _body(1.2)
	ThermalSignature.set_imaging(true)
	for s in [hidden, open]:
		_check(s.proxy_count() > 0, "imaging builds proxies")
		s.display(34.0, 15.0)
	var all_layers := 0xFFFFF
	var scope := _view((all_layers | ThermalSignature.PROXY_LAYER) & ~Zone.CHARACTER_LAYER)
	var eye := _view(all_layers & ~ThermalSignature.PROXY_LAYER)
	for i in 12:
		await get_tree().process_frame
	var img := scope.get_texture().get_image()
	var main_img := eye.get_texture().get_image()
	var cam := scope.get_child(0) as Camera3D
	var at_open := Vector2i(cam.unproject_position(Vector3(1.2, 1.0, -8.0)))
	var at_hidden := Vector2i(cam.unproject_position(Vector3(-1.2, 1.0, -8.0)))
	var heat_open := img.get_pixelv(at_open).r
	var heat_hidden := img.get_pixelv(at_hidden).r
	print("  open body %.1f, hidden body %.1f (heat reads above 120)" % [heat_open, heat_hidden])
	_check(heat_open > 120.0, "the open body reads as heat (%.1f)" % heat_open)
	_check(absf(heat_open - 200.0 - 34.0) < 6.0, "it decodes near its temperature (%.1f C)" % (heat_open - 200.0))
	_check(heat_hidden < 120.0, "the body behind the wall shows no heat (%.1f)" % heat_hidden)
	var hottest := 0.0
	for y in range(0, 256, 4):
		for x in range(0, 256, 4):
			hottest = maxf(hottest, main_img.get_pixel(x, y).r)
	_check(hottest < 120.0, "the player's own view never draws signatures (max %.1f)" % hottest)
	ThermalSignature.set_imaging(false)
	_check(open.proxy_count() == 0 and hidden.proxy_count() == 0, "proxies are freed when imaging stops")
