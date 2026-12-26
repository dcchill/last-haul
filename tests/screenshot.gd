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
	if view == "redline":
		await _redline_views()
		get_tree().quit()
		return
	await _build_view()
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("saved ", out)
	get_tree().quit()

func _redline_views() -> void:
	var root := _studio(Vector3(0, 1.42, 3.1), Vector3(0, .95, 0), 38)
	var cam := root.get_child(2) as Camera3D
	var models: Array[ScavModel] = []
	for look: String in Redline.LOOKS:
		var holder := Node3D.new()
		root.add_child(holder)
		holder.position.x = (models.size() - 1) * 1.02
		holder.rotation.y = PI + .23
		var model := ScavModel.create(look)
		holder.add_child(model)
		models.append(model)
		var held := WeaponModels.build_stack(ItemStack.create("rifle_ak47"))
		holder.add_child(held)
		model.hold(held)
		for id: String in Redline.OUTFITS[look]:
			model.outfit_piece(id)
	for pose in ["stand", "approach", "near", "moving", "aim", "crouch", "looted", "patrol", "scavs"]:
		if pose == "patrol":
			models[1].get_parent().hide()
			for model in models:
				model._weapon.show()
				model.hold(model._weapon)
				for id: String in Redline.OUTFITS[model.kind]:
					(model.find_child(id, true, false) as Node3D).show()
		if pose == "scavs":
			for model in models:
				var scav := ScavModel.create("militia")
				model.get_parent().add_child(scav)
				model.hide()
				scav.hold(model._weapon)
				for id in ScavGear.LOOKS.militia:
					scav.wear_gear(ItemModels.worn_gear(id))
		var dist := 15.0 if pose == "approach" else (1.65 if pose == "near" else 3.1)
		cam.look_at_from_position(Vector3(0, 1.48, dist), Vector3(0, 1.36 if pose == "near" else .95, 0))
		cam.fov = 55 if pose == "near" else 38
		for model in models:
			match pose:
				"moving": model.animate(.12, 2.5, Vector3.ZERO)
				"aim": model.animate(.25, 0, Vector3.FORWARD)
				"crouch": model.set_crouch(1.0)
				"looted":
					model.relax()
					model._weapon.hide()
					for id: String in Redline.OUTFITS[model.kind]:
						(model.find_child(id, true, false) as Node3D).hide()
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out + "_" + pose + ".jpg", .94)
		print(pose, " calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" primitives ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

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

func _tree_aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[n, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var e: Array = stack.pop_back()
		var node: Node = e[0]
		var xf: Transform3D = e[1]
		if node is Node3D and node != n:
			xf = xf * (node as Node3D).transform
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			var b: AABB = xf * (node as MeshInstance3D).mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
		for ch in node.get_children():
			stack.append([ch, xf])
	return out

func _build_view() -> void:
	if view == "weapons":
		var r := _studio(Vector3(0.0, 0.1, 2.5), Vector3(0, 0.0, 0), 38)
		# long guns on the left, short ones on the right
		var models := ["rifle", "rem700", "shotgun", "ak47", "m4", "coachgun", "smg", "m1911", "pistol"]
		for i in models.size():
			var w := WeaponModels.build(models[i])
			w.rotation_degrees = Vector3(0, 90, 0)
			var col := 0 if i < 5 else 1
			var row := i if i < 5 else i - 5
			w.position = Vector3(-0.45 + col * 1.15, 0.62 - row * 0.3, 0)
			r.add_child(w)
	elif view == "wetland":
		var r := _studio(Vector3(2.0, 7.0, 38.0), Vector3(2.0, 6.0, 0), 46)
		var kinds := ["tree_cypress_a", "tree_cypress_b", "tree_cypress_c", "tree_cypress_dead", "cypress_knees", "tree_mangrove_a", "tree_mangrove_b", "tree_mangrove_c", "tree_palm_a"]
		var xs := [-19.0, -12.0, -4.5, 3.0, 7.5, 11.5, 16.0, 20.5, 25.5]
		for i in kinds.size():
			var tree := MeshInstance3D.new()
			tree.mesh = Props.entry(kinds[i]).mesh
			tree.position = Vector3(xs[i], 0, 0)
			r.add_child(tree)
	elif view.begins_with("collector"):
		# The Collector in his fit-out. "collector" is front three-quarter, "collector_back" shows the pack,
		# "collector_gun" is his Galil beside the pack item, "collector_crouch" is him crouched,
		# "collector_mask" and "collector_pack" are close-ups.
		var gun := ItemStack.create(CollectorBoss.GALIL)
		for slot in CollectorBoss.FIT_OUT:
			gun.parts[slot] = ItemStack.create(CollectorBoss.FIT_OUT[slot])
		var look := view
		var rig := _studio(Vector3(1.6, 1.5, 3.4), Vector3(0, 0.95, 0), 38)
		if look == "collector_back":
			(rig.get_child(2) as Camera3D).look_at_from_position(Vector3(-1.7, 1.5, -3.2), Vector3(0, 1.0, 0))
		if look == "collector_mask":
			(rig.get_child(2) as Camera3D).look_at_from_position(Vector3(0.40, 1.84, 0.85), Vector3(0, 1.78, 0))
		if look == "collector_pack":
			(rig.get_child(2) as Camera3D).look_at_from_position(Vector3(0.75, 1.62, 1.45), Vector3(0, 1.36, 0))
		if look == "collector_gun":
			(rig.get_child(2) as Camera3D).look_at_from_position(Vector3(0.0, 0.2, 1.9), Vector3(0, 0.1, 0))
			var g := WeaponModels.build_stack(gun)
			g.rotation_degrees = Vector3(0, 90, 0)
			g.position = Vector3(0.25, 0.1, 0)
			rig.add_child(g)
			var classic := WeaponModels.build_stack(ItemStack.create(CollectorBoss.GALIL))
			classic.rotation_degrees = Vector3(0, 90, 0)
			classic.position = Vector3(0.25, -0.15, 0)
			rig.add_child(classic)
			var pack := ItemModels.build("bag_collector")
			pack.position = Vector3(-0.55, -0.3, 0)
			rig.add_child(pack)
		else:
			# Bodies face -Z; turn him round to face the camera, except to light his back for the pack.
			var holder := Node3D.new()
			holder.rotation.y = 0.0 if look == "collector_pack" else PI
			rig.add_child(holder)
			var boss := ScavModel.create("collector")
			holder.add_child(boss)
			var weapon := WeaponModels.build_stack(gun)
			holder.add_child(weapon)
			boss.hold(weapon)
			if look == "collector_crouch":
				boss.set_crouch(1.0)
	elif view.begins_with("scav:"):
		_view_scav(view.substr(5).split(":"))
	elif view.begins_with("weaponref:"):
		# Reference render for the cmodel weapon pipeline: one weapon, three-quarter view
		# from the left, muzzle to the right, white background, flat light.
		# "weaponref:asset:<model>" renders the current asset instead (the HD pipeline's reference).
		var m := view.substr(10)
		var from_asset := m.begins_with("asset:")
		if from_asset:
			m = m.substr(6)
		var w := WeaponModels.build(m, not from_asset)
		var aabb := _tree_aabb(w)
		var length := maxf(aabb.size.z, 0.34)
		var c := aabb.get_center()
		var r := _studio(c + Vector3(length * 1.1, length * 0.3, -length * 0.38), c, 40)
		var env: Environment = (r.get_child(0) as WorldEnvironment).environment
		env.background_color = Color(1, 1, 1)
		env.ambient_light_color = Color(1, 1, 1)
		env.ambient_light_energy = 1.0
		env.ssao_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		r.add_child(w)
	elif view.begins_with("weapon3q:"):
		# Same framing with the current (possibly cmodel) model, on the normal studio grey.
		# "weapon3q:hd:<model>" shows the HD (Hunyuan3D) model.
		var m2 := view.substr(9)
		if m2.begins_with("hd:"):
			m2 = m2.substr(3)
			WeaponModels.hd = true
		var w2 := WeaponModels.build(m2)
		var aabb2 := _tree_aabb(w2)
		var length2 := maxf(aabb2.size.z, 0.34)
		var c2 := aabb2.get_center()
		var r2 := _studio(c2 + Vector3(length2 * 1.1, length2 * 0.3, -length2 * 0.38), c2, 40)
		r2.add_child(w2)
	elif view.begins_with("propline:"):
		# "|" separates props when variant kinds contain commas.
		var line := view.substr(9)
		_view_propline(line.split("|") if line.contains("|") else line.split(","))
	elif view.begins_with("propsheet:"):
		_view_propsheet(view.substr(10).split(","))
	elif view.begins_with("scene:"):
		var path := view.substr(6)
		var s = load(path).new()
		add_child(s)
		if s.has_method("screenshot_setup"):
			await s.screenshot_setup()
	elif view.begins_with("raid:"):
		await _view_raid(view.substr(5))
	elif view.begins_with("plans:"):
		await _view_plans(view.substr(6))
	elif view.begins_with("ui:"):
		await _view_ui(view.substr(3))
	elif view.begins_with("infected_poses:"):
		_view_infected_poses(view.substr(15))
	elif view.begins_with("infected_anim:"):
		await _view_infected_anim(view.substr(14))
	elif has_method("_view_" + view):
		await call("_view_" + view)
	else:
		push_error("unknown view " + view)

## One scav look: "scav:<kind>[:front|back|side|head|far][:bare][:nohat][:crouch][:<gear id>...]". Wears all of its
## look's gear (or only the pieces named) and holds a rifle unless "bare", which shows the body on its own
## with its arms down. "nohat" hides the headgear, as a helmet does. "crouch" lowers the body.
func _view_scav(spec: PackedStringArray) -> void:
	var angle := spec[1] if spec.size() > 1 else "front"
	var shots := {
		"front": [Vector3(1.2, 1.4, 2.6), Vector3(0, 0.95, 0), 38.0],
		"back": [Vector3(-1.2, 1.45, 2.6), Vector3(0, 0.95, 0), 38.0],
		"side": [Vector3(2.9, 1.25, 0.15), Vector3(0, 0.95, 0), 38.0],
		"head": [Vector3(0.50, 1.68, 1.15), Vector3(0, 1.48, 0), 36.0],
		"far": [Vector3(4.0, 1.7, 14.4), Vector3(0, 0.95, 0), 36.0],
	}
	var shot: Array = shots.get(angle, shots.front)
	var rig := _studio(shot[0], shot[1], shot[2])
	# Bodies face -Z; turn round to face the camera.
	var holder := Node3D.new()
	# "back" keeps the camera on the lit side and turns the scav away instead.
	holder.rotation.y = 0.0 if angle == "back" else PI
	rig.add_child(holder)
	var scav := ScavModel.create(spec[0])
	holder.add_child(scav)
	if spec.has("nohat") and scav.find_child("Headgear", true, false) != null:
		(scav.find_child("Headgear", true, false) as MeshInstance3D).visible = false
	if spec.has("bare"):
		scav.relax()
		if spec.has("crouch"):
			scav.set_crouch(1.0)
		return
	var gear: Array = ScavGear.LOOKS.get(spec[0], [])
	var named := gear.filter(func(id: String) -> bool: return spec.has(id))
	for id: String in (gear if named.is_empty() else named):
		scav.wear_gear(ItemModels.worn_gear(id))
	var weapon := WeaponModels.build_stack(ItemStack.create("rifle_ak47"))
	holder.add_child(weapon)
	scav.hold(weapon)
	if spec.has("crouch"):
		scav.set_crouch(1.0)

## Contact sheet: each prop scaled to the same size, three-quarter view, left to right, top to bottom.
func _view_propsheet(kinds: PackedStringArray) -> void:
	var cols := ceili(sqrt(kinds.size() * 1.6))
	var rows := ceili(float(kinds.size()) / cols)
	var step := 1.55
	var mid := Vector3((cols - 1) * step * 0.5, 0.2, (rows - 1) * step * 0.5)
	var dist := maxf(cols * 0.95, rows * 1.7) * step
	var r := _studio(mid + Vector3(0, dist * 0.62, dist * 0.86), mid, 40)
	var ground := MeshKit.new()
	ground.box("concrete", Vector3(mid.x, -0.05, mid.z), Vector3(cols * step + 30, 0.1, rows * step + 30))
	r.add_child(ground.build_instance())
	for i in kinds.size():
		var box: AABB = Props.entry(kinds[i]).mesh.get_aabb()
		var s := 1.2 / box.get_longest_axis_size()
		var pos := Vector3((i % cols) * step, -box.position.y * s, (i / cols) * step)
		var p := Props.place(r, kinds[i], pos, -32.0, false)
		p.scale = Vector3.ONE * s
		print("%s size %s" % [kinds[i], box.size])

## True-scale lineup: orthographic camera, unscaled props, a 1.8 m figure at the start of each row.
func _view_propline(kinds: PackedStringArray) -> void:
	var r := _studio(Vector3(0, 17, 30), Vector3.ZERO, 40)
	var max_w := 14.0
	var row_step := 7.0
	var x := 1.0
	var row := 0
	_scale_figure(r, Vector3(0.3, 0, 0))
	for k in kinds:
		var box: AABB = Props.entry(k).mesh.get_aabb()
		if x + box.size.x > max_w:
			row += 1
			x = 1.0
			_scale_figure(r, Vector3(0.3, 0, -row * row_step))
		Props.place(r, k, Vector3(x - box.position.x, -box.position.y, -row * row_step), 0.0, false)
		print("%s size %s" % [k, box.size])
		x += box.size.x + 0.55
	var mid := Vector3(max_w * 0.5, 1.0, -row * row_step * 0.5)
	var ground := MeshKit.new()
	ground.box("concrete", Vector3(mid.x, -0.05, mid.z), Vector3(max_w + 30, 0.1, row * row_step + 40))
	r.add_child(ground.build_instance())
	for ch in r.get_children():
		if ch is Camera3D:
			var cam := ch as Camera3D
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = maxf((row + 1) * 3.6 + 1.5, max_w / 1.6)
			cam.far = 200.0
			cam.look_at_from_position(mid + Vector3(0, 17, 30), mid)

func _scale_figure(parent: Node3D, feet: Vector3) -> void:
	var m := MeshKit.new()
	m.tube("fabric_olive", feet + Vector3(-0.09, 0, 0), feet + Vector3(-0.1, 0.9, 0), 0.07, 0.09, 6)
	m.tube("fabric_olive", feet + Vector3(0.09, 0, 0), feet + Vector3(0.1, 0.9, 0), 0.07, 0.09, 6)
	m.box("fabric_tan", feet + Vector3(0, 1.17, 0), Vector3(0.42, 0.56, 0.24), 0.04)
	for s in [-1.0, 1.0]:
		m.tube("fabric_tan", feet + Vector3(s * 0.26, 1.42, 0), feet + Vector3(s * 0.29, 0.82, 0), 0.05, 0.04, 6)
	m.sphere("skin_pale", feet + Vector3(0, 1.66, 0), Vector3(0.11, 0.14, 0.12))
	parent.add_child(m.build_instance())

func _view_infected() -> void:
	var r := _studio(Vector3(0.6, 1.4, 5.2), Vector3(0, 1.0, 0), 45)
	var ground := MeshKit.new()
	ground.box("concrete", Vector3(0, -0.05, 0), Vector3(12, 0.1, 12))
	r.add_child(ground.build_instance())
	var kinds := ["stalker", "drifter", "brute"]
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
		elif kinds[i] == "drifter":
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

## Filmstrip of a real actor's procedural animation, side view, left to right through time:
##   infected_anim:<kind>:<walk|run|idle|attack|charge|stalk|limp|hit|death|death_back>
func _view_infected_anim(spec: String) -> void:
	var parts := spec.split(":")
	var kind := parts[0]
	var mode := parts[1] if parts.size() > 1 else "walk"
	var tall := 2.4 if kind == "brute" else 1.85
	var frames := 8
	var gap := tall * 0.5
	var r := _studio(Vector3(0, tall * 0.5, gap * frames * 0.72 + tall * 0.6), Vector3(0, tall * 0.42, 0), 40)
	var ground := MeshKit.new()
	ground.box("concrete", Vector3(0, -0.05, 0), Vector3(40, 0.1, 12))
	r.add_child(ground.build_instance())
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = BoxShape3D.new()
	(floor_shape.shape as BoxShape3D).size = Vector3(40, 0.1, 12)
	floor_shape.position.y = -0.05
	floor_body.add_child(floor_shape)
	r.add_child(floor_body)
	var cls: GDScript = {"runner": Runner, "brute": Brute, "stalker": Stalker}[kind]
	var dt := 1.0 / 60.0
	var dying: Array[Infected] = []
	for i in frames:
		var a: Infected = cls.new()
		a.position = Vector3((i - (frames - 1) * 0.5) * gap, 0, 0)
		r.add_child(a)
		a.set_physics_process(false)
		a._anim_setup()
		a._phase = 0.0
		a._facing = PI * 0.5
		a._prev_facing = a._facing
		a.rig.rotation.y = a._facing
		var u := float(i) / float(frames)
		var sim := func(state_: int, speed: float, secs: float) -> void:
			a.state = state_
			a._move_speed = speed
			for f in int(secs / dt):
				a.state_t += dt
				if a is Stalker:
					a._lunge_t += dt
				a._animate(dt)
		match mode:
			"walk", "run", "stalk", "limp":
				if mode == "limp":
					# Bad leg and dead arm on the camera side.
					a._bad_leg = "l"
					a._bad_off = 0.0
					a._bad_sx = -1.0
					a._limp_arm = "l"
				var st: int = {"walk": Infected.S.PATROL, "limp": Infected.S.PATROL, "run": Infected.S.CHASE, "stalk": Infected.S.STALK}[mode]
				var spd: float = a.walk_speed * (1.2 if mode == "stalk" else 1.0) if mode != "run" else a.run_speed
				sim.call(st, spd, 2.0)
				# One full gait cycle (two steps) across the strip.
				var g := Infected.GAIT_DEFAULTS.merged(a._gait_params(), true)
				var run := clampf((spd - a.walk_speed) / maxf(a.run_speed - a.walk_speed, 0.1), 0.0, 1.0)
				var step := a._leg_len * lerpf(float(g.step), float(g.run_step), smoothstep(0.0, 1.0, run))
				sim.call(st, spd, u * 2.0 * step / spd)
			"idle":
				sim.call(Infected.S.IDLE, 0.0, 1.0 + u * 3.0)
			"attack":
				sim.call(Infected.S.IDLE, 0.0, 1.0)
				a.state_t = 0.0
				if a is Stalker:
					a._lunge_t = 0.0
				var dur := 1.5 if a is Brute else 0.75
				sim.call(Infected.S.ATTACK, 8.5 if a is Stalker else 0.0, u * dur * float(frames) / float(frames - 1))
			"charge":
				sim.call(Infected.S.IDLE, 0.0, 1.0)
				a.state_t = 0.0
				a.set("_windup", 0.95)
				var tt := u * 1.5 * float(frames) / float(frames - 1)
				sim.call(Infected.S.CHARGE, 0.0, minf(tt, 0.95))
				if tt > 0.95:
					sim.call(Infected.S.CHARGE, 8.0, tt - 0.95)
			"hit":
				sim.call(Infected.S.IDLE, 0.0, 1.0)
				var info := DamageInfo.new()
				info.amount = 30.0
				info.direction = Vector3(-1, 0, 0)
				a._flinch_from(info, "torso", 30.0)
				sim.call(Infected.S.IDLE, 0.0, u * 0.6)
			"death", "death_back":
				# Real ragdolls: killed right to left, 0.15 s apart, so the strip reads left to right.
				sim.call(Infected.S.IDLE, 0.0, 1.0)
				dying.append(a)
	for k in range(dying.size() - 1, -1, -1):
		var shot := Vector3(1, 0, 0) if mode == "death_back" else Vector3(-1, 0, 0)
		var info := DamageInfo.ballistic(60.0, 30.0, dying[k].global_position + Vector3(0, 1.3, 0), shot, null)
		dying[k]._last_hit_joint = "chest"
		dying[k].die(info)
		for f in 9:
			await get_tree().physics_frame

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

## raid:x,y,z,yaw,pitch[,flags]  flags: f=flashlight, i=inventory, m=map, e=spawn infected nearby, d=debug,
##   F=freeze the player (aerial shots), p=print PERF, D=dusk, O=fog weather, X=screen treatment off, K=blocky upscale
##   n=clean review shot: no infected or scavengers, no HUD
## LH_ZONE picks the map for raid and plan views; the perimeter by default.
static func _zone_id() -> String:
	var id := OS.get_environment("LH_ZONE")
	return id if id != "" else "perimeter"

## Top-down floor plans of the real map, cut just below the ceiling.
## Spec: name:center_x:center_z:width_m:floor_y entries separated by ";". Each is saved
## beside the output file as <out>_<name>.png. A floor_y of "sky" gives an uncut aerial
## view; the image height then covers width x height / width of the window.
func _view_plans(spec: String) -> void:
	Profile.save_path = "user://shot_profile.json"
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(1, [], _zone_id()))
	add_child(r)
	while not r.started:
		await get_tree().process_frame
	r.clear_infected()
	r.player.set_physics_process(false)
	r.player.visible = false
	for n in r.zone.find_children("*", "WorldEnvironment", true, false):
		var env: Environment = (n as WorldEnvironment).environment
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.08, 0.08, 0.09)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(1, 1, 1)
		env.ambient_light_energy = 0.95
		env.fog_enabled = false
		env.glow_enabled = false
	for n in r.zone.find_children("*", "DirectionalLight3D", true, false):
		(n as DirectionalLight3D).shadow_enabled = false
		(n as DirectionalLight3D).rotation_degrees = Vector3(-80, 20, 0)
		(n as DirectionalLight3D).light_energy = 0.45
	for n in r.zone.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).visibility_range_end = 0.0
	# Boxes are hollow once cut, so draw every wall's section in solid black.
	var section := StandardMaterial3D.new()
	section.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	section.albedo_color = Color(0.03, 0.03, 0.04)
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3.ONE
	wall_mesh.material = section
	var xforms: Array[Transform3D] = []
	for n in r.zone.find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		var box := cs.shape as BoxShape3D
		var parent_body := cs.get_parent()
		if box == null or parent_body == null or String(parent_body.name).begins_with("Furn_"):
			continue
		if box.size.y < 1.6 or minf(box.size.x, box.size.z) > 0.32 or not parent_body.get_parent().has_meta("building"):
			continue
		var g := cs.global_transform
		xforms.append(Transform3D(g.basis.orthonormalized().scaled(Vector3(box.size.x, 0.02, box.size.z)), g.origin))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = wall_mesh
	mm.instance_count = xforms.size()
	var wall_heights: Array[float] = []
	for i in xforms.size():
		wall_heights.append(xforms[i].origin.y)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.01
	cam.far = 4.0
	add_child(cam)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.current = true
	for entry in spec.split(";"):
		var f := entry.split(":")
		cam.size = float(f[3]) * float(get_viewport().get_visible_rect().size.y) / float(get_viewport().get_visible_rect().size.x)
		cam.global_position = Vector3(float(f[1]), float(f[4]) + 2.05, float(f[2]))
		# Lay this floor's wall sections just under the cut plane.
		var sky := f[4] == "sky"
		var floor_y := 0.0 if sky else float(f[4])
		cam.far = 400.0 if sky else 4.0
		mmi.visible = not sky
		if sky:
			cam.global_position.y = 150.0
		for i in xforms.size():
			var x := xforms[i]
			var on_floor := wall_heights[i] > floor_y + 0.2 and wall_heights[i] < floor_y + 3.4
			x.origin.y = floor_y + 2.0 if on_floor else -50.0
			mm.set_instance_transform(i, x)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.get_basename() + "_" + f[0] + ".png")

func _view_raid(spec: String) -> void:
	var a := spec.split(",")
	Profile.save_path = "user://shot_profile.json"
	Profile.new_profile()
	for slot in ["base", "outer", "gloves"]:
		var garment := OS.get_environment("LH_" + slot.to_upper())
		if garment.is_empty():
			continue
		Profile.loadout.unequip(slot)
		if garment != "none":
			Profile.loadout.equip(slot, ItemStack.create(garment))
	var apparel := OS.get_environment("LH_APPAREL") == "1"
	if apparel:
		Game.settings.start_third_person = false
	# Weapon flags: R rifle, Q AK-47, G shotgun in the primary slot; P draws the pistol; A aims down sights.
	var wflags: String = a[5] if a.size() > 5 else ""
	for pair in [["R", "rifle_rem700", "ammo_762"], ["Q", "rifle_ak47", "ammo_762x39"], ["G", "shotgun_farmhand", "ammo_12buck"], ["M", "rifle_m4_carbine", "ammo_556_nato"], ["B", "rifle_m16_service", "ammo_556_nato"], ["L", "rifle_parallax", "ammo_762"]]:
		if pair[0] in wflags:
			var w := ItemStack.create(pair[1])
			w.ammo_type = pair[2]
			w.rounds = int(w.def().weapon.mag)
			Profile.loadout.unequip("primary")
			Profile.loadout.equip("primary", w)
	# LH_PARTS fits a comma-separated list of part ids to the primary weapon.
	# "-slot" takes a factory part off (-rear removes the M4's carry handle).
	for id in OS.get_environment("LH_PARTS").split(",", false):
		var primary: ItemStack = Profile.loadout.slots.primary
		if id.begins_with("-"):
			primary.parts.erase(id.substr(1))
			continue
		primary.parts[ItemDB.get_def(id).part.slot] = ItemStack.create(id)
	var main: Node = load("res://scripts/core/main.gd").new()
	add_child(main)
	var cond := Raid.roll_conditions(1, [], _zone_id())
	cond.weather = "fog" if "O" in wflags else "clear"
	cond.time = "dusk" if "D" in wflags else "day"
	# LH_HOUR picks the time of day (0-24), for the sun and moon.
	var hour := float(OS.get_environment("LH_HOUR")) if OS.get_environment("LH_HOUR") != "" else (17.75 if "D" in wflags else 11.0)
	cond.climate.start_hour = hour
	# X: review with the screen treatment off (not saved to the user's settings).
	Game.settings.post_fx = not "X" in wflags
	Game.settings.blocky_upscale = "K" in wflags
	# g: pause menu's graphics page. I: SDFGI on. U: every quality setting at its highest.
	if "U" in wflags:
		Game.settings.merge(Graphics.PRESETS.Ultra, true)
	elif "I" in wflags:
		Game.settings.sdfgi = 2
	Graphics.apply(get_tree())
	ScreenFx.apply()
	for wx in [["1", "cold_rain"], ["2", "snowstorm"], ["3", "heatwave"], ["4", "hard_frost"]]:
		if wx[0] in wflags:
			var def: Dictionary = ThermalDB.climates()[wx[1]]
			cond.climate = {"id": wx[1], "name": def.name, "base_c": (float(def.base_c[0]) + float(def.base_c[1])) * 0.5,
				"swing_c": 0.0, "trend_c_h": 0.0, "wind": float(def.wind[1]), "humidity": float(def.humidity[1]), "precip": String(def.get("precip", "")),
				"precip_rate": float(def.get("precip_rate", 0.0)), "front_start": -400.0, "front_len": 100000.0 if String(def.get("precip", "")) != "" else 0.0,
				"start_hour": hour, "interior_offset": float(def.get("interior_offset", 0.0)), "ground_offset": 0.0}
	main.show_screen("raid", {"conditions": cond})
	var r: Raid = main.current
	while not r.started:
		await get_tree().process_frame
	var flags: String = a[5] if a.size() > 5 else ""
	r.player.global_position = Vector3(float(a[0]), float(a[1]), float(a[2]))
	r.player._yaw = deg_to_rad(float(a[3]))
	r.player._pitch = deg_to_rad(float(a[4]))
	if "F" in flags:
		# Freeze the player in place (aerial review shots) and hide the viewmodel.
		r.player.set_physics_process(false)
		r.player.rotation.y = r.player._yaw
		r.player.head.rotation.x = r.player._pitch
		r.player.camera.far = 900.0
		for c in r.player.camera.get_children():
			if c is Node3D and not c is Light3D:
				c.visible = false
	if "f" in flags:
		r.player.flashlight.visible = true
	if "n" in flags:
		r.clear_infected()
		r.clear_scavengers()
		r.hud.visible = false
	if r.zone.get("grade") != null:
		r.zone.grade.snap()
	if "e" in flags:
		var fwd := Vector3(-sin(r.player._yaw), 0, -cos(r.player._yaw))
		var kinds := ["stalker", "drifter", "brute"]
		for i in 3:
			var at := r.player.global_position + fwd * (5.0 + i * 0.5) + fwd.cross(Vector3.UP) * (i - 1) * 2.2
			if kinds[i]=="drifter":
				var model := InfectedModels.build("drifter")
				r.add_child(model)
				model.global_position = at
				model.rotation.y = r.player._yaw
				continue
			var e := r.spawn_infected(kinds[i], at)
			e.set_physics_process(false)
			e._facing = r.player._yaw
	# z: a trained survivor's senses, weapon readout and experience feed. t: impaired sight.
	if "z" in flags:
		var ch := r.player.character
		ch.apply_identity("hunter", ["gunsmith", "keen_hearing", "night_vision"])
		ch.add_xp("fieldcraft", 2500.0)
		r.player.tracker.set_physics_process(false)
		var pos := r.player.global_position
		r.player.tracker.cues = [{"pos": pos + Vector3(6, 0, -3), "strength": 0.9, "heavy": false, "t": 1.2}, {"pos": pos + Vector3(-5, 0, 6), "strength": 0.6, "heavy": true, "t": 1.2}]
		r.player.tracker.watchers = [Vector3(-1, 0, 0.6).normalized()]
		r.player.tracker.feed = [{"text": "+18 Firearms", "t": 3.0}, {"text": "+9 Scavenging", "t": 2.4}]
	if "t" in flags:
		r.player.character.apply_identity("office_worker", ["poor_eyesight", "tunnel_vision", "light_sensitive"])
	if "d" in flags:
		r.debug_ai = true
	if "N" in flags:
		_nav_overlay(r)
	if "P" in flags:
		r.player.weapons.request_slot("secondary")
	if "A" in flags:
		Input.action_press("aim")
	# LH_OPTIC picks the M-77's optic mode (digital, white_hot, black_hot, gradient, off) and
	# LH_OPTIC_ZOOM its magnification; LH_OPTIC_COND sets the optic's condition.
	if OS.get_environment("LH_OPTIC") != "":
		var ts: ThermalScope = r.player.weapons.thermal
		if OS.get_environment("LH_OPTIC") == "off":
			ts.switched_on = false
		else:
			ts.selected = OS.get_environment("LH_OPTIC")
	if OS.get_environment("LH_OPTIC_ZOOM") != "":
		r.player.weapons._scope_zoom_target = float(OS.get_environment("LH_OPTIC_ZOOM"))
	if OS.get_environment("LH_OPTIC_COND") != "" and r.player.weapons.stack != null:
		r.player.weapons.stack.optic = float(OS.get_environment("LH_OPTIC_COND"))
	if "s" in flags or "h" in flags:
		Profile.adaptations = ["hyperawareness", "overdrive"]
		r.player.helix.setup([{"family": "overdrive", "cap": 3}, {"family": "hyperawareness", "cap": 3}])
		Profile.infection.severity = 78.0
		Profile.infection.suppression = 0.0
		Profile.infection.potential = 30.0
		for e in r.infected:
			e._move_speed = 1.0
		r.player.helix.request(1)
		if "h" in flags:
			r.player.helix.request(0)
			r.player.helix.slots[0].active_t = 0.01
	if "x" in flags:
		Profile.infection.severity = 93.0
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
		r.player.global_position = best.global_position + Vector3(0, 0.2, 1.2)
		r.open_container(best)
		var shown := r.inventory_ui.panel as InventoryPanel
		shown.set_hover(Profile.loadout.slots.primary)
	if "m" in flags:
		r.hud.map_open = true
	if "u" in flags or "g" in flags:
		r.hud._toggle_pause()
		if "g" in flags:
			r.hud._show_graphics(true)
	if "r" in flags:
		r.show_record("stalker_research")
	if "p" in flags:
		for i in 240:
			await get_tree().process_frame
		print("PERF fps=", Engine.get_frames_per_second(), " infected=", r.infected.size(), " draw_calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " nodes=", get_tree().get_node_count(), " containers=", r.zone.containers.size(), " spawns=", r.zone.enemy_spawns.size(), " extracts=", r.zone.extractions.map(func(e): return e.extract_id))
	if "p" in flags:
		var near: Array = r.zone.find_children("*", "Decal", true, false)
		near.sort_custom(func(x, y): return x.global_position.distance_to(r.player.global_position) < y.global_position.distance_to(r.player.global_position))
		for dcl in near.slice(0, 4):
			print("DECAL ", dcl.global_position, " size=", dcl.size, " tex=", dcl.texture_albedo.resource_path.get_file())
	if "B" in flags:
		await _draw_call_breakdown(r)
	for i in 20:
		await get_tree().process_frame

	if apparel:
		var weapon := r.player.weapons
		await _apparel_frame("ready")
		weapon._start_inspect()
		await _apparel_motion(weapon, "inspecting", weapon.inspect_time())
		weapon.stack.rounds = 1
		weapon.start_reload()
		await _apparel_motion(weapon, "reloading", weapon.reload_total())
		await _apparel_frame("return")
		var pair := r.player.loadout.unequip("gloves")
		await _apparel_frame("unequipped")
		if pair:
			r.player.loadout.equip("gloves",pair)
			await _apparel_frame("restored")
		r.player.view.set_third_person(true)
		await get_tree().create_timer(.6).timeout
		await _apparel_frame("third_person")
		r.player.view.set_third_person(false)

func _apparel_frame(label: String) -> void:
	await RenderingServer.frame_post_draw
	var path := out.get_basename() + "_" + label + ".png"
	print("Apparel ", label, " ", get_viewport().get_texture().get_image().save_png(path))

func _apparel_motion(weapon: Node, phase: String, duration: float) -> void:
	if weapon.state != phase:
		push_error("Missing " + phase)
		return
	for fraction in [.22, .5, .8]:
		while weapon.state == phase and weapon.state_t < duration * fraction:
			await get_tree().process_frame
		print(weapon.state, " ", weapon.state_t)
		await _apparel_frame(phase + str(roundi(fraction * 100)))
	while weapon.state == phase:
		await get_tree().process_frame

## Draws the baked navmesh polygons as a translucent overlay (flag N).
func _nav_overlay(r: Raid) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for reg in r.find_children("*", "NavigationRegion3D", true, false):
		var nm: NavigationMesh = (reg as NavigationRegion3D).navigation_mesh
		if nm == null:
			continue
		var verts := nm.get_vertices()
		for pi in nm.get_polygon_count():
			var poly := nm.get_polygon(pi)
			var col := Color.from_hsv(fmod(pi * 0.137, 1.0), 0.7, 0.9, 0.55)
			for k in range(1, poly.size() - 1):
				for idx in [poly[0], poly[k], poly[k + 1]]:
					st.set_color(col)
					st.add_vertex(verts[idx] + Vector3(0, 0.06, 0))
			n += 1
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	mi.material_override = mat
	r.add_child(mi)
	print("NAV overlay polygons: ", n)

## Hides one category of geometry at a time and prints how many draw calls it costs.
func _draw_call_breakdown(r: Raid) -> void:
	var cats := {}
	var add := func(cat: String, n: Node3D) -> void:
		if not cats.has(cat):
			cats[cat] = []
		cats[cat].append(n)
	for c in r.zone.containers:
		add.call("containers", c.get_parent())
	var stack: Array = [r.zone]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is Door:
			add.call("doors", n)
		elif n is Label3D:
			add.call("labels", n)
		elif n is MultiMeshInstance3D:
			add.call("batch", n)
		elif n is LooseItem:
			add.call("loose", n)
		elif n is RecordNote:
			add.call("records", n)
		elif n is MeshInstance3D and n.name == "Interior":
			add.call("bk_interior", n)
		elif n is MeshInstance3D and n.name == "Mesh" and n.get_parent().get_parent() != null:
			add.call("bk_exterior", n)
	add.call("infected", r.get_node_or_null("Infected") if r.get_node_or_null("Infected") else Node3D.new())
	var base := await _dc()
	print("BREAKDOWN base=", base)
	for cat in cats:
		for n in cats[cat]:
			n.visible = false
		var d := await _dc()
		print("  %-12s n=%5d  saves=%d" % [cat, cats[cat].size(), base - d])
		for n in cats[cat]:
			n.visible = true
	await _dc()

func _dc() -> int:
	for i in 30:
		await get_tree().process_frame
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)

func _view_ui(which: String) -> void:
	Profile.save_path = "user://shot_profile.json"
	Profile.new_profile()
	Profile.stash.add_auto(ItemStack.create("val_centrifuge"))
	Profile.stash.add_auto(ItemStack.create("elec_scanner"))
	Profile.stash.add_auto(ItemStack.create("bio_gland"))
	Profile.discoveries = ["stalker_research", "ex7_notes"]
	Profile.infection.potential = 22.0
	Profile.infection.severity = 31.0
	Profile.adaptations = ["overdrive"]
	Profile.helix_loadout = [{"family": "overdrive", "cap": 3}, {"family": "", "cap": 3}]
	var main: Node = load("res://scripts/core/main.gd").new()
	add_child(main)
	match which:
		"menu": main.show_screen("menu")
		"settings":
			main.show_screen("menu")
			main.current._toggle(main.current._settings)
		"credits":
			main.show_screen("menu")
			main.current._toggle(main.current._credits)
		"creator": main.show_screen("creator")
		"creator_1", "creator_2", "creator_3", "creator_4", "creator_5", "creator_6", "creator_7", "creator_8":
			main.show_screen("creator")
			var rng := RandomNumberGenerator.new()
			rng.seed = 21
			main.current.randomize_survivor(rng)
			main.current.go_step(int(which.right(1)) - 1)
			main.current._focus_id = "eagle_eyed" if which == "creator_3" else ("composed" if which == "creator_4" else "locksmith")
			main.current._refresh_detail()
		"hub_survivor":
			var c := Profile.character
			c.apply_identity("hunter", ["survivalist", "night_owl", "old_injury"], {"old_injury": "leg_l"})
			c.add_xp("firearms", 700.0)
			c.add_xp("fieldcraft", 1400.0)
			c.choose_perk("fieldcraft", 2, "lightfoot")
			main.show_screen("hub", {"tab": "survivor"})
		"hub_stash":
			main.show_screen("hub")
			main.current.open_service("quarters")
		"hub_trader":
			main.show_screen("hub")
			main.current.open_service("ArmsDealer")
		"bunker": main.show_screen("hub")
		"wardrobe": main.show_screen("hub", {"tab":"wardrobe"})
		"bunker_shop":
			main.show_screen("hub")
			var hub = main.current
			hub.player.position = hub.bunker.get_node("Markers/ArmsDealer_Interaction").position + Vector3(0, 0.05, 0)
			hub.player._yaw = PI * 0.5
			hub.player._pitch = 0.0
		"bunker_inventory":
			main.show_screen("hub")
			var key := InputEventKey.new()
			key.physical_keycode = KEY_TAB
			key.pressed = true
			Input.parse_input_event(key)
			Input.flush_buffered_events()
		"hub_medical": main.show_screen("hub", {"tab": "medical"})
		"hub_helix", "hub_helix_critical":
			if which == "hub_helix_critical":
				Profile.infection.severity = 93.0
				Profile.adaptations = ["overdrive", "cold_adaptation"]
				Profile.helix_loadout = [{"family": "overdrive", "cap": 3}, {"family": "cold_adaptation", "cap": 2}]
			main.show_screen("hub", {"tab": "medical"})
			var screen: Control = main.current.services.open_helix()
			if which == "hub_helix_critical":
				screen.select("cold_adaptation", 3)
			else:
				screen.select("recovery", 3)
		"hub_ops": main.show_screen("hub", {"tab": "operations"})
		"results":
			main.show_screen("results", {"result": {"outcome": "extracted", "extract_name": "North Checkpoint", "duration": 742.0,
				"found": [{"id": "val_centrifuge", "count": 1, "value": 4400}, {"id": "bio_gland", "count": 1, "value": 800}, {"id": "ammo_45", "count": 24, "value": 144}],
				"discoveries": ["stalker_research"], "kills": {"drifter": 3, "stalker": 1}, "shots": 61, "hits": 27, "damage_dealt": 640, "damage_taken": 48,
				"distance": 812.0, "health_before": 100, "health_after": 52, "infection_before": {"severity": 22, "activity": 25, "suppression": 0, "potential": 10}}})
	for i in 30:
		await get_tree().process_frame
	var cur: Node = main.current
	if cur is Control:
		print("DEBUG screen size=", cur.size, " pos=", cur.position, " anchors=", cur.anchor_right, ",", cur.anchor_bottom, " parent=", cur.get_parent().get_class())
		if cur.get("tabs") != null:
			print("DEBUG tabs size=", cur.tabs.size, " anchors=", cur.tabs.anchor_right, " offsets=", cur.tabs.offset_right, " min=", cur.tabs.get_combined_minimum_size())

## Contact sheet of every baked item preview: examine size and grid size, in item boxes.
func _view_icons() -> void:
	get_window().size = Vector2i(1900, 1400)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	UITheme.apply_root(get_window())
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	c.draw.connect(func():
		var i := 0
		for id in ItemDB.items:
			var o := Vector2((i % 13) * 145, (i / 13) * 230) + Vector2(4, 4)
			c.draw_texture(ItemIcons.large(id), o)
			var g := Vector2(ItemIcons.grid_size(id))
			var k := 2.0 if g.x <= 60 and g.y <= 56 else 1.0
			c.draw_style_box(UITheme.slot_box(), Rect2(o + Vector2(0, 98), (g + Vector2(4, 4)) * k))
			c.draw_texture_rect(ItemIcons.small(id), Rect2(o + Vector2(2, 100) * 1.0 + Vector2(2, 2) * (k - 1.0), g * k), false)
			c.draw_string(ThemeDB.fallback_font, o + Vector2(0, 218), id, HORIZONTAL_ALIGNMENT_LEFT, 140, 12)
			i += 1)

## The Modify screen on a fully railed M4.
func _view_modify() -> void:
	Profile.save_path = "user://shot_profile.json"
	Profile.new_profile()
	var l := Profile.loadout
	var s := ItemStack.create("rifle_m4_carbine")
	l.unequip("primary")
	l.equip("primary", s)
	var g := InvGrid.new(10, 12)
	for id in ["handguard_ris", "red_dot_micro", "flip_sights", "grip_angled", "weapon_light", "suppressor", "handguard_m16", "grip_vertical"]:
		g.add_auto(ItemStack.create("part_" + id))
	for id in ["handguard_ris", "flip_sights", "red_dot_micro", "grip_angled", "weapon_light", "suppressor"]:
		for p in g.stacks():
			if p.id == "part_" + id:
				WeaponParts.fit(s, p, [g])
	var inv := InventoryPanel.new()
	add_child(inv)
	inv.setup(l, "hub")
	inv.set_other(g, "Stash")
	inv.open_modify(s)
	inv.mod_panel._select("handguard")
	# LH_HOVER=part_id shows the comparison that pointing at that part gives.
	var hover := OS.get_environment("LH_HOVER")
	if hover != "":
		var wanted := ItemStack.create(hover)
		g.add_auto(wanted)
		inv.mod_panel._select(String(WeaponParts.part_of(wanted).slot))
		inv.mod_panel._preview(String(WeaponParts.part_of(wanted).slot), wanted)
	for i in 10:
		await get_tree().process_frame
