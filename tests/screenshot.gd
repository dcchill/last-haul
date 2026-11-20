extends Node
## Visual review harness. Renders a named view to PNG and quits.
##   godot --path . res://tests/screenshot.tscn -- <view> <out.png>
## Views: weapons, infected, props, zone_<poi>, ui_<screen>

var view := "weapons"
var out := "user://shot.png"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		view = args[0]
	if args.size() > 1:
		out = args[1]
	await _build_view()
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("saved ", out)
	get_tree().quit()

func _studio(cam_pos: Vector3, look: Vector3, fov := 50.0) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.32, 0.34, 0.35)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.57, 0.6)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -35, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = fov
	root.add_child(cam)
	cam.look_at_from_position(cam_pos, look)
	cam.near = 0.01
	return root

func _build_view() -> void:
	if view == "weapons":
		var r := _studio(Vector3(0.0, 0.25, 1.9), Vector3(0, 0.0, 0), 38)
		var models := ["rifle", "smg", "shotgun", "pistol"]
		for i in models.size():
			var w := WeaponModels.build(models[i])
			w.rotation_degrees = Vector3(0, 90, 0)
			w.position = Vector3(-0.15, 0.42 - i * 0.28, 0)
			r.add_child(w)
	elif view.begins_with("scene:"):
		var path := view.substr(6)
		var s = load(path).new()
		add_child(s)
		if s.has_method("screenshot_setup"):
			await s.screenshot_setup()
	elif view.begins_with("raid:"):
		await _view_raid(view.substr(5))
	elif view.begins_with("ui:"):
		await _view_ui(view.substr(3))
	elif view.begins_with("infected_poses:"):
		_view_infected_poses(view.substr(15))
	elif has_method("_view_" + view):
		await call("_view_" + view)
	else:
		push_error("unknown view " + view)

func _view_infected() -> void:
	var r := _studio(Vector3(0.6, 1.4, 5.2), Vector3(0, 1.0, 0), 45)
	var ground := MeshKit.new()
	ground.box("concrete", Vector3(0, -0.05, 0), Vector3(12, 0.1, 12))
	r.add_child(ground.build_instance())
	var kinds := ["stalker", "runner", "brute"]
	for i in kinds.size():
		var m := InfectedModels.build(kinds[i])
		m.position = Vector3(-1.8 + i * 1.8, 0, 0)
		m.rotation_degrees.y = 25
		r.add_child(m)
		var j: Dictionary = m.get_meta("j")
		if kinds[i] == "stalker":
			j.spine.rotation_degrees.x = 32
			j.neck.rotation_degrees.x = -25
			j.knee_l.rotation_degrees.x = 25
			j.hip_l.rotation_degrees.x = -20
			j.shoulder_r.rotation_degrees.x = -40
		elif kinds[i] == "runner":
			j.spine.rotation_degrees.x = 18
			j.hip_l.rotation_degrees.x = -35
			j.knee_l.rotation_degrees.x = 40
			j.hip_r.rotation_degrees.x = 20
			j.shoulder_l.rotation_degrees.x = 30
			j.shoulder_r.rotation_degrees.x = -40
		else:
			j.spine.rotation_degrees.x = 20
			j.neck.rotation_degrees.x = -15
			j.shoulder_l.rotation_degrees.z = -12
			j.shoulder_r.rotation_degrees.z = 12
			j.elbow_l.rotation_degrees.x = -20

## infected_poses:<kind> — one archetype in the poses its AI drives (front, side, stride,
## crouch/stalk, attack, collapsed), to check skinning and arm/leg deformation.
func _view_infected_poses(kind: String) -> void:
	var tall := 2.4 if kind == "brute" else 1.85
	var r := _studio(Vector3(0, tall * 0.6, tall * 2.9), Vector3(0, tall * 0.45, 0), 45)
	var ground := MeshKit.new()
	ground.box("concrete", Vector3(0, -0.05, 0), Vector3(30, 0.1, 12))
	r.add_child(ground.build_instance())
	# [yaw, {joint: rotation_degrees}, hips_dy]
	var poses := [
		[0.0, {}, 0.0],
		[90.0, {}, 0.0],
		[90.0, {"spine": Vector3(14, 0, 0), "hip_l": Vector3(-35, 0, 0), "knee_l": Vector3(15, 0, 0),
			"hip_r": Vector3(30, 0, 0), "knee_r": Vector3(55, 0, 0), "shoulder_l": Vector3(35, 0, -8),
			"shoulder_r": Vector3(-35, 0, 8), "elbow_l": Vector3(-25, 0, 0), "elbow_r": Vector3(-25, 0, 0)}, 0.0],
		[60.0, {"spine": Vector3(38, 0, 0), "neck": Vector3(-32, 20, 0), "hip_l": Vector3(-30, 0, 0),
			"hip_r": Vector3(-20, 0, 0), "knee_l": Vector3(50, 0, 0), "knee_r": Vector3(40, 0, 0),
			"shoulder_l": Vector3(-25, 0, -18), "shoulder_r": Vector3(-25, 0, 18),
			"elbow_l": Vector3(-15, 0, 0), "elbow_r": Vector3(-15, 0, 0)}, -0.22],
		[35.0, {"spine": Vector3(15, 0, 0), "shoulder_r": Vector3(-115, 0, 25), "shoulder_l": Vector3(-60, 0, -15),
			"elbow_r": Vector3(-20, 0, 0), "elbow_l": Vector3(-40, 0, 0), "hip_l": Vector3(-20, 0, 0),
			"knee_r": Vector3(25, 0, 0)}, 0.0],
		[-30.0, {"spine": Vector3(55, 0, 0), "neck": Vector3(-10, 0, 0), "hip_l": Vector3(-80, 0, 0),
			"hip_r": Vector3(-80, 0, 0), "knee_l": Vector3(95, 0, 0), "knee_r": Vector3(95, 0, 0),
			"shoulder_l": Vector3(20, 0, -8), "shoulder_r": Vector3(20, 0, 8)}, -0.55],
	]
	var gap := tall * 0.62
	for i in poses.size():
		var m := InfectedModels.build(kind)
		m.position = Vector3((i - (poses.size() - 1) * 0.5) * gap, 0, 0)
		m.rotation_degrees.y = poses[i][0]
		r.add_child(m)
		var j: Dictionary = m.get_meta("j")
		for jn in poses[i][1]:
			j[jn].rotation_degrees = poses[i][1][jn]
		j.hips.position.y += poses[i][2]

## Real infected actors at rest (front + side) with their damage hitboxes drawn translucent
## (weak points red), to check hit zones against the model silhouettes.
func _view_infected_hitboxes() -> void:
	var r := _studio(Vector3(0, 1.3, 6.4), Vector3(0, 1.1, 0), 45)
	var ground := MeshKit.new()
	ground.box("concrete", Vector3(0, -0.05, 0), Vector3(30, 0.1, 12))
	r.add_child(ground.build_instance())
	var kinds := [Runner, Stalker, Brute]
	var i := 0
	for k in kinds.size():
		for yaw in [0.0, 90.0]:
			var a: Infected = kinds[k].new()
			a.position = Vector3(-3.6 + i * 1.45, 0, 0)
			r.add_child(a)
			a.set_physics_process(false)
			a.rig.rotation.y = deg_to_rad(yaw)
			for h: Hitbox in a.hitboxes:
				var cs := h.get_child(0) as CollisionShape3D
				var mi := MeshInstance3D.new()
				if cs.shape is BoxShape3D:
					var bm := BoxMesh.new()
					bm.size = (cs.shape as BoxShape3D).size
					mi.mesh = bm
				else:
					var sm := SphereMesh.new()
					sm.radius = (cs.shape as SphereShape3D).radius
					sm.height = sm.radius * 2.0
					mi.mesh = sm
				var m := StandardMaterial3D.new()
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.albedo_color = Color(1, 0.1, 0.1, 0.55) if h.zone == "weakpoint" else Color(0.3, 0.7, 1.0, 0.28)
				mi.material_override = m
				mi.position = cs.position
				h.add_child(mi)
			i += 1

## raid:x,y,z,yaw,pitch[,flags]  flags: f=flashlight, i=inventory, m=map, e=spawn infected nearby, d=debug
func _view_raid(spec: String) -> void:
	var a := spec.split(",")
	Profile.save_path = "user://shot_profile.json"
	Profile.new_profile()
	var main: Node = load("res://scripts/core/main.gd").new()
	add_child(main)
	var cond := Raid.roll_conditions(1, [])
	cond.weather = "clear"
	cond.time = "day"
	main.show_screen("raid", {"conditions": cond})
	var r: Raid = main.current
	while not r.started:
		await get_tree().process_frame
	var flags: String = a[5] if a.size() > 5 else ""
	r.player.global_position = Vector3(float(a[0]), float(a[1]), float(a[2]))
	r.player._yaw = deg_to_rad(float(a[3]))
	r.player._pitch = deg_to_rad(float(a[4]))
	if "f" in flags:
		r.player.flashlight.visible = true
	if "e" in flags:
		var fwd := Vector3(-sin(r.player._yaw), 0, -cos(r.player._yaw))
		var kinds := ["stalker", "runner", "brute"]
		for i in 3:
			var e := r.spawn_infected(kinds[i], r.player.global_position + fwd * (5.0 + i * 0.5) + fwd.cross(Vector3.UP) * (i - 1) * 2.2)
			e.set_physics_process(false)
			e._facing = r.player._yaw
	if "d" in flags:
		r.debug_ai = true
	if "s" in flags:
		Profile.adaptations = ["sensory"]
		for e in r.infected:
			e._move_speed = 1.0
	for i in 30:
		await get_tree().process_frame
	var cur: Node = main.current
	if cur is Control:
		print("DEBUG screen size=", cur.size, " pos=", cur.position, " anchors=", cur.anchor_right, ",", cur.anchor_bottom, " parent=", cur.get_parent().get_class())
		if cur.get("tabs") != null:
			print("DEBUG tabs size=", cur.tabs.size, " anchors=", cur.tabs.anchor_right, " offsets=", cur.tabs.offset_right, " min=", cur.tabs.get_combined_minimum_size())
	if "i" in flags:
		r.inventory_ui._set_open(true)
		r.inventory_ui.panel.rebuild()
	if "c" in flags:
		var best: LootContainer = null
		for c in r.zone.containers:
			if best == null or c.global_position.distance_to(r.player.global_position) < best.global_position.distance_to(r.player.global_position):
				best = c
		best.searched = true
		r.open_container(best)
	if "m" in flags:
		r.hud.map_open = true
	if "r" in flags:
		r.show_record("stalker_research")
	if "p" in flags:
		for i in 240:
			await get_tree().process_frame
		print("PERF fps=", Engine.get_frames_per_second(), " infected=", r.infected.size(), " draw_calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " nodes=", get_tree().get_node_count())
	for i in 20:
		await get_tree().process_frame

func _view_ui(which: String) -> void:
	Profile.save_path = "user://shot_profile.json"
	Profile.new_profile()
	Profile.stash.add_auto(ItemStack.create("val_centrifuge"))
	Profile.stash.add_auto(ItemStack.create("elec_scanner"))
	Profile.stash.add_auto(ItemStack.create("bio_gland"))
	Profile.discoveries = ["stalker_research"]
	Profile.infection.potential = 22.0
	Profile.infection.severity = 31.0
	var main: Node = load("res://scripts/core/main.gd").new()
	add_child(main)
	match which:
		"menu": main.show_screen("menu")
		"hub_stash": main.show_screen("hub")
		"hub_trader":
			main.show_screen("hub")
			main.current.tabs.current_tab = 1
		"hub_medical": main.show_screen("hub", {"tab": "medical"})
		"hub_ops": main.show_screen("hub", {"tab": "operations"})
		"results":
			main.show_screen("results", {"result": {"outcome": "extracted", "extract_name": "North Checkpoint", "duration": 742.0,
				"found": [{"id": "val_centrifuge", "count": 1, "value": 4400}, {"id": "bio_gland", "count": 1, "value": 800}, {"id": "ammo_45", "count": 24, "value": 144}],
				"discoveries": ["stalker_research"], "kills": {"runner": 3, "stalker": 1}, "shots": 61, "hits": 27, "damage_dealt": 640, "damage_taken": 48,
				"distance": 812.0, "health_before": 100, "health_after": 52, "infection_before": {"severity": 22, "activity": 25, "suppression": 0, "potential": 10}}})
	for i in 30:
		await get_tree().process_frame
	var cur: Node = main.current
	if cur is Control:
		print("DEBUG screen size=", cur.size, " pos=", cur.position, " anchors=", cur.anchor_right, ",", cur.anchor_bottom, " parent=", cur.get_parent().get_class())
		if cur.get("tabs") != null:
			print("DEBUG tabs size=", cur.tabs.size, " anchors=", cur.tabs.anchor_right, " offsets=", cur.tabs.offset_right, " min=", cur.tabs.get_combined_minimum_size())
