extends "res://tools/animation_review/review.gd"
## Deterministic visual clocks only. No ammo, events, aiming or network traffic.
const Handling := preload("res://scripts/player/weapon_handling.gd")
const Fingers := preload("res://tools/animation_review/fingers.gd")
var cam: Camera3D
var angles: Array[Camera3D] = []
var dest: String
var options: PackedStringArray
var hands := PlayerWeapons.ViewHands.new()
var w: PlayerWeapons
var m: Handling
var trace: FileAccess
var hz := 120
var times: Array[int] = []

func _ready():
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	options = OS.get_cmdline_user_args()
	if options.is_empty() or not options[0].is_absolute_path():
		push_error("Supply an absolute capture folder after --")
		get_tree().quit(1)
		return
	if options.has("240fps"):
		hz = 240
	dest = options[0]
	setup_stage(options)
	cam = get_viewport().get_camera_3d()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("b3bcc3")
	if options.has("multi"):
		setup_angles()
	add_child(hands)
	var start := Time.get_ticks_msec()
	var items := Handling.Carry.PROFILE.keys()
	# Include explicitly requested modular assemblies with their own parts.
	for id in options:
		if id not in items and (id == "rifle_m4_carbine" or ItemDB.items.get(id, {}).get("weapon", {}).has("pose")):
			items.append(id)
	for id in items:
		if options.has("only") and not options.has(id):
			continue
		w = PlayerWeapons.new()
		w.stack = ItemStack.create(id)
		w.wdef = w.stack.def().weapon
		w.model = WeaponModels.build_stack(w.stack, id == "rifle_m4_carbine")
		add_child(w.model)
		w._arm_l_base = w.model.get_node("GripL").position
		w._arm_r = w.model.get_node("GripR").position
		w._arm_l = w._arm_l_base
		w._mag_rest = w.model.get_node("Mag").position
		w._act_rest = w.model.get_node("Action").position
		if w.wdef.get("pose", id) == "rifle_ak47":
			w._ak = PlayerWeapons.AKMotion.new(w.model)
			w._ak.alternate = options.has("alternate")
		if id == "rifle_m4_carbine":
			w._m4 = PlayerWeapons.M4Motion.new(w.model)
			m = null
		else:
			m = Handling.new(w.stack, w.model)
		w._handling = m
		w.grip_hands = m.hands if m else Handling.Hands.new(w.stack,w.model)
		for clip in ["walk", "run", "inspect", "empty", "tactical", "cycle", "clear", "trigger", "interrupt"]:
			if w._m4 and clip not in ["empty", "tactical"]:
				continue
			if options.has("clips") and not options.has(clip):
				continue
			if clip == "tactical" and w.wdef.reload_style != "mag" and not m.bolt:
				continue
			if clip == "cycle" and w.wdef.mode != "pump":
				continue
			if clip == "interrupt" and not m.pistol:
				continue
			await record_clip(clip)
		w.model.free()
		w.free()
	if times.is_empty():
		push_error("No matching item and action")
		get_tree().quit(1)
		return
	times.sort()
	print("Handling samples ",times.size()," mean us ",float(times.reduce(func(a,b):return a+b,0))/maxi(times.size(),1),
		" p95 ",times[int(times.size()*0.95)]," p99 ",times[int(times.size()*0.99)]," worst ",times[-1],
		" elapsed ms ",Time.get_ticks_msec()-start)
	get_tree().quit()

## The four viewports share one world, one pose evaluation and one readback.
## Keep gameplay projection and marker measurements on the first camera.
func setup_angles() -> void:
	var tile := Vector2i(get_viewport().get_visible_rect().size) / 2
	get_viewport().disable_3d = true
	for i in 4:
		var panel := SubViewportContainer.new()
		panel.position = Vector2i(i % 2, i / 2) * tile
		add_child(panel)
		var view := SubViewport.new()
		view.size = tile
		view.world_3d = get_viewport().world_3d
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		panel.add_child(view)
		var angle := Camera3D.new()
		angle.environment = cam.environment
		angle.near = cam.near
		angle.fov = cam.fov if i == 0 else 47.0
		view.add_child(angle)
		angles.append(angle)
	cam = angles[0]

func update_angles() -> void:
	var gun := w.model.transform
	var focus := Vector3(0, -0.072, -0.045)
	if m and m.pistol:
		focus = Vector3(0, -0.067, 0.023)
	elif w.stack.id == "launcher_rook":
		focus = Vector3(0, -0.082, 0.0)
	var scale := 0.74 if m and m.pistol else (1.35 if w.stack.id == "launcher_rook" else 1.0)
	# Angle across the receiver and down to the magazine path. The opposing
	# close views stay in gun space to expose finger slip and part movement.
	var offsets := [Vector3(-0.16, 0.48, 0.105), Vector3(-0.43, -0.082, 0.06), Vector3(0.35, 0.072, -0.064)]
	for i in 3:
		var camera := angles[i+1]
		var target := gun * focus
		if i == 0:
			camera.position = target + gun.basis.slerp(Basis.IDENTITY, 0.26) * (offsets[i] * scale)
			camera.look_at(target, gun.basis * Vector3(-0.85, 0, -1))
		else:
			if i == 1:
				target -= gun.basis.y * 0.038 * scale
			camera.position = target + gun.basis * (offsets[i] * scale)
			camera.look_at(target, gun.basis.y)

func record_clip(clip: String):
	var folder := dest.path_join(w.stack.id+"_"+clip)
	DirAccess.make_dir_recursive_absolute(folder)
	trace = FileAccess.open(folder.path_join("trace.ndjson"),FileAccess.WRITE)
	var dt := 1.0 / hz
	var duration := 0.0
	var feed_end := INF
	w.state = "idle"
	w._reload_empty = clip == "empty"
	w._reload_events.clear()
	w._shell_loading = false
	w._shells_in = 0
	w._pose_pos = w.HIP_POS
	w._pose_rot = Vector3.ZERO
	w._pose_rot_v = Vector3.ZERO
	w._pose_pos_v = Vector3.ZERO
	if w._m4:
		w._m4.reset_reload()
	else:
		if m.pistol:
			# This is a private preview stack. Mirror the seating cue without
			# running inventory transfers or firing gameplay callbacks.
			w.stack.rounds = 0 if w._reload_empty else 1
		m.reset()
	match clip:
		"interrupt":
			w.state = "inspecting"
			duration = 0.7 + w.reload_total() * 0.48
		"trigger": duration = 0.6
		"run": duration = 3.0
		"walk": duration = 2.25
		"inspect":
			w.state = "inspecting"
			duration = w.INSPECT_TIME
		"empty", "tactical":
			w.state = "reloading"
			if m and m.shell:
				w._shell_loading = true
				feed_end = w.wdef.reload_start + w.wdef.reload * 2.0 + 0.3
				duration = feed_end
				# Mirror the Model 700's empty reload -> cycle handoff without
				# running the live controller's ammo or impulse callbacks.
				if m.bolt and w._reload_empty:
					duration += w.wdef.cycle
				w._reload_events = [{"t":w.wdef.reload_start, "ev":"shell"}]
			else:
				duration = w.reload_total()
		"cycle":
			w.state = "pumping"
			duration = w.wdef.cycle
		"clear":
			w.state = "clearing"
			w._clear_time = 1.5
			duration = w._clear_time
	var count := roundi(duration*hz)
	var step := 1
	if options.has("draft"):
		step = maxi(1, roundi(count / 14.0))
	for i in count + hz/4 + 1:
		var t := i*dt
		if i >= count:
			if clip == "interrupt" and i == count:
				w._cancel_reload()
			w.state = "idle"
		w.state_t = t
		if m and m.pistol and clip == "empty" and t >= duration * Handling.SEAT:
			w.stack.rounds = 1
		if t >= feed_end and i < count:
			w.state = "pumping"
			w.state_t -= feed_end
			w._shell_loading = false
			w._reload_events.clear()
		if clip == "interrupt" and t >= 0.7 and i < count:
			w.state = "reloading"
			w.state_t = t - 0.7
		if m and m.shell and w.state == "reloading" and t >= w._reload_events[0].t:
			w._shells_in += 1
			w._reload_events = [{"t":feed_end, "ev":"shells_done"}] if w._shells_in == 3 else [{"t":t+w.wdef.reload, "ev":"shell"}]
		var start := Time.get_ticks_usec()
		var pose := [Vector3.ZERO, Vector3.ZERO] if w._m4 else w._state_pose()
		var delta := Transform3D.IDENTITY
		if w._m4:
			delta = w._m4.reload_pose(minf(t / duration, 1.0), w._reload_empty)
		elif clip in ["run", "walk"]:
			var speed := 1.65013 if m.pistol else 1.605397
			if clip == "walk":
				speed = 1.156
			var blend := Handling.Carry.SPRINT_BLEND if clip == "run" else 0.22
			var k := smoothstep(0,blend,t)*(1.0-smoothstep(duration-blend,duration,t))
			delta = m.carry.stride((t-0.25)*TAU*speed, k, k if clip == "run" else 0.0, 1.0)
		w._step_springs(w.HIP_POS+pose[0], pose[1],dt)
		w.model.transform = Transform3D(Basis.from_euler(w._pose_rot)*delta.basis, w._pose_pos+delta.origin)
		if clip == "trigger":
			m.parts(w, dt, t >= 0.1 and t < 0.34)
		else:
			w._animate_parts(dt)
		if w._m4:
			w.grip_hands.sample_m4(w._m4)
		w.grip_hands.advance(dt)
		w.grip_hands.pose(hands,w.model.transform)
		times.append(Time.get_ticks_usec()-start)
		if not angles.is_empty():
			update_angles()
		elif options.has("near") or options.has("reverse"):
			var center := w.model.to_global(Vector3(0,-0.073,-0.07))
			var direction := -1 if options.has("near") else 1
			cam.position = center+w.model.basis*Vector3(0.33*direction,0.083,0.018)
			cam.look_at(center,w.model.basis.y)
		write_frame(i, t, duration)
		if options.has("measure") or (i%step != 0 and i != count):
			continue
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		assert(image.save_jpg(folder.path_join("%04d.jpg"%i),0.96)==OK)
	trace.close()
	print(w.stack.id," ",clip," ",count+hz/4+1)

func write_frame(i: int, t: float, duration: float):
	var proj := {}
	for label in ["GripL","GripR","Sight","Muzzle"]:
		var p := cam.unproject_position(w.model.get_node(label).global_position)
		proj[label] = [p.x,p.y]
	var rig := hands.rig
	var joints := []
	var rotations := []
	var drift := []
	for side in 2:
		for index in 5:
			rotations.append(Fingers.quat(rig.get_bone_global_pose(hands._chains[side][index]).basis))
		for index in [2,4]:
			var p := rig.global_transform * rig.get_bone_global_pose(hands._chains[side][index]).origin
			joints.append([p.x,p.y,p.z])
			if index == 4:
				var goal := w.grip_hands.left.origin if side == 0 else w.grip_hands.right.origin
				drift.append(w.model.to_local(p).distance_to(goal))
	var magazine: Node3D = w._m4.mag if w._m4 else m.mag
	var action: Node3D = w._m4.action if w._m4 else m.action
	var row := {"i":i, "t":t, "duration":duration, "uv":proj, "joints":joints, "drift":drift,
		"model":pack_transform(w.model.transform), "mag":pack_transform(magazine.transform),
		"visible":magazine.visible, "action":pack_transform(action.transform),
		"fingers":Fingers.record(hands,w.model), "arms":rotations}
	if w._m4:
		var f := minf(t / duration, 1.0)
		var spare := w._m4.spare
		var carrying_spare := f >= 0.39 and f < 0.62
		row.merge({"empty":w._reload_empty, "f":f, "spare":pack_transform(spare.transform),
			"spare_visible":spare.visible, "held":pack_transform(spare.transform if carrying_spare else magazine.transform),
			"grasp":w._m4.fingers.grasp, "support":w._m4.fingers.support})
	else:
		row.trigger = m.hands.trigger
		row.seating = m.hands.seating
		if m.pistol:
			row.slide_ready = m.hands.slide_ready
			row.slide_press = m.hands.slide_press
		row.weights = [m.hands.hold,m.hands.grasp,m.hands.pinch,m.hands.lift,m.hands.hook]
	if not angles.is_empty():
		row["cameras"] = angles.map(func(c): return pack_transform(c.transform))
	trace.store_line(JSON.stringify(row))
