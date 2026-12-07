extends Node3D
## Review views of the architectural block system, rendered through tests/screenshot.gd:
##   LH_ARCH_VIEW=demo_top godot --path . res://tests/screenshot.tscn -- scene:res://scripts/arch/arch_view.gd out.png
## Views: demo_top, demo_corridor, demo_ramp, demo_hall, demo_r1, demo_r2, demo_r3,
## gallery, variants, assembly.

func screenshot_setup() -> void:
	var view := OS.get_environment("LH_ARCH_VIEW")
	if view == "":
		view = "demo_top"
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.075, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.64, 0.68)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e
	add_child(env)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 200.0
	add_child(cam)
	var open_view := view in ["demo_top", "demo_ramp", "gallery", "variants", "assembly", "fac_top", "fac_ground", "fac_south"]
	var building: Node3D
	var look := [Vector3.ZERO, Vector3.ZERO]
	if view.begins_with("demo"):
		var demo := ArchDemo.new()
		var asm := demo.build(7)
		building = ArchBuilder.build(asm, {"ceilings": not open_view})
	elif view.begins_with("fac_"):
		var fac := ArchFacility.new()
		building = ArchBuilder.build(fac.build(11), {"ceilings": not open_view, "chunk": 16.0, "detail_range": 60.0})
	elif view == "gallery":
		building = _gallery()
	elif view == "variants":
		building = _variants()
	else:
		building = _assembly()
	add_child(building)
	if open_view:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-55, -30, 0)
		sun.light_energy = 1.1
		sun.shadow_enabled = true
		add_child(sun)
	match view:
		"demo_top":
			look = [Vector3(17, 50, 17), Vector3(17, 0, -3)]
			cam.fov = 33
		"demo_corridor":
			look = [Vector3(0.9, 1.7, -1.2), Vector3(24, 1.9, -1.2)]
			cam.fov = 75
		"demo_ramp":
			look = [Vector3(21, 5.5, 9), Vector3(22, 2.2, -1)]
			cam.fov = 42
		"demo_hall":
			look = [Vector3(25.5, 1.7, 3.0), Vector3(32, 2.4, -5)]
			cam.fov = 85
		"demo_r1":
			look = [Vector3(1.0, 1.7, 0.7), Vector3(6, 1.5, 7)]
			cam.fov = 85
		"demo_r2":
			look = [Vector3(2.5, 1.7, -11.5), Vector3(5, 1.6, -2.4)]
			cam.fov = 75
		"demo_r3":
			look = [Vector3(13.0, 1.7, 0.6), Vector3(17, 1.6, 6.5)]
			cam.fov = 85
		"fac_top":
			look = [Vector3(20, 75, 40), Vector3(20, 0, 8.5)]
			cam.fov = 38
		"fac_ground":
			look = [Vector3(-12, 28, 30), Vector3(20, 0, 8)]
			cam.fov = 45
		"fac_south":
			look = [Vector3(48, 12, 30), Vector3(24, 1.5, 6)]
			cam.fov = 50
		"fac_corridor":
			look = [Vector3(1.0, 1.6, 8.0), Vector3(39, 1.7, 8.0)]
			cam.fov = 80
		"fac_stairs":
			look = [Vector3(29.2, 1.7, 10.3), Vector3(36, 2.6, 14.5)]
			cam.fov = 80
		"fac_lab":
			look = [Vector3(0.8, 5.4, 6.3), Vector3(11, 5.2, 1.5)]
			cam.fov = 80
		"fac_airlock":
			look = [Vector3(19.5, 1.7, 5.8), Vector3(14.7, 1.2, 3.4)]
			cam.fov = 80
		"fac_upper_hall":
			look = [Vector3(1.0, 5.2, 8.2), Vector3(39, 5.3, 8.2)]
			cam.fov = 80
		"fac_conference":
			look = [Vector3(1.0, 5.2, 10.0), Vector3(10, 5.0, 16)]
			cam.fov = 85
		"gallery":
			look = [Vector3(12, 22, 22), Vector3(12, 0.5, 5)]
			cam.fov = 50
		"variants":
			look = [Vector3(9, 2.6, 11), Vector3(9, 1.4, 0)]
			cam.fov = 45
		"assembly":
			look = [Vector3(9, 11, 11), Vector3(2.5, 0.8, 0.5)]
			cam.fov = 45
	cam.look_at_from_position(look[0], look[1])

func _variants() -> Node3D:
	# One component, one mesh buffer, eight seeds: material variety without new meshes.
	var asm := ArchAssembly.new()
	for i in 8:
		var part := ArchCatalog.make_part("wall_concrete_variable", {"length": 2.0, "colour": "auto", "variant": "auto"}, 100 + i * 17)
		asm.place_at(part, Vector3(i * 2.4, 0, 0))
	asm.place_at(ArchCatalog.make_part("floor_concrete", {"size": [20.0, 6.0]}), Vector3(9, 0, 1.5))
	return ArchBuilder.build(asm)

func _gallery() -> Node3D:
	var asm := ArchAssembly.new()
	var rows := [
		["wall_concrete_straight", {}], ["wall_concrete_variable", {"length": 5.0, "joint_spacing": 1.1}], ["wall_concrete_variable", {"length": 3.0, "height": 4.6}],
		["wall_door_opening", {"length": 3.0}], ["wall_window_opening", {"length": 3.0}], ["wall_concrete_taper", {"length": 4.0}],
		["wall_door_leaf_hybrid", {"length": 3.0}], ["wall_concrete_kit", {}], ["partition_interior", {}],
		["wall_corner_concrete", {"angle": 90.0}], ["wall_corner_concrete", {"angle": 135.0}], ["wall_corner_kit", {}],
		["junction_post", {}], ["column_concrete_kit", {}], ["door_single_kit", {}], ["door_double_kit", {}], ["window_kit", {}],
	]
	var x := 0.0
	var z := 0.0
	var floor_w := 0.0
	for r in rows:
		var part := ArchCatalog.make_part(r[0], r[1])
		var w := maxf(part.size.x, 1.2)
		if x + w > 24.0:
			floor_w = maxf(floor_w, x)
			x = 0.0
			z += 6.0
		var start: ArchSocket = part.socket("start")
		var at_start := start != null and absf(start.position.x) < 1e-3
		asm.place_at(part, Vector3(x + (0.0 if at_start else w * 0.5), 0, z))
		x += w + 1.0
	floor_w = maxf(floor_w, x)
	asm.place_at(ArchCatalog.make_part("floor_concrete", {"outline": [[-1, -3], [floor_w, -3], [floor_w, z + 3], [-1, z + 3]]}), Vector3.ZERO)
	return ArchBuilder.build(asm)

func _assembly() -> Node3D:
	# A small room: handcrafted door, window and corner joined to procedural walls.
	var lay := ArchLayout.new()
	lay.add_node("A", 0, 0, {"piece": "kit_corner"})
	lay.add_node("B", 7, 0)
	lay.add_node("C", 7, 5)
	lay.add_node("D", 0, 5)
	lay.add_edge("A", "B", ["wall", {"part": "door_single_kit"}, "wall"])
	lay.add_edge("B", "C", ["wall", {"part": "window_kit"}, "wall"])
	lay.add_edge("C", "D", [{"wall": "auto", "comp": "wall_door_opening"}])
	lay.add_edge("D", "A", ["wall"])
	lay.build(3)
	var asm := lay.asm
	asm.place_at(ArchCatalog.make_part("floor_concrete", {"outline": [[0, 0], [7, 0], [7, 5], [0, 5]]}), Vector3.ZERO)
	return ArchBuilder.build(asm)
