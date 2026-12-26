extends "res://tools/animation_review/motion_lab.gd"
## Same camera and skinned rig as motion_lab. Exercise each assembly in one session.
var base: String
var catalog := {}


func _ready() -> void:
	options = OS.get_cmdline_user_args()
	if options.is_empty() or not options[0].is_absolute_path() or DirAccess.dir_exists_absolute(options[0]):
		push_error("Use a fresh absolute job directory")
		get_tree().quit(1)
		return
	base = options[0]
	DirAccess.make_dir_recursive_absolute(base)
	Profile.save_path = "user://arsenal_%s.json" % OS.get_process_id()
	Profile.new_profile()
	seed(14567)
	Game.settings.merge(
		{"psx": false, "post_fx": false, "render_scale": 1.0, "upscaler": 0, "show_fps": false, "fov": 80.0}, true
	)
	ScreenFx.apply()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var arena := DPMArena.new()
	add_child(arena)
	add_child(camera)
	p = arena.player
	p.intent_override = DPMIntent.new()
	p.global_position = Vector3(-13, .02, 46)
	w = p.weapons
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1280, 720)
	for n in 8:
		await get_tree().physics_frame
	p.view.set_third_person(false)
	arena.process_mode = Node.PROCESS_MODE_DISABLED
	Game.set_mouse_captured(false)
	p.camera.make_current()
	p.loadout.equip("gloves", ItemStack.create("cloth_gloves"))
	for id in ItemDB.items:
		if not ItemDB.weapon(id).is_empty():
			catalog[id] = ItemDB.weapon(id)
	FileAccess.open(base + "/catalog.json", FileAccess.WRITE).store_string(JSON.stringify(catalog))
	var ids := catalog.keys()
	ids.sort()
	for id in ids:
		if id == "rifle_ar15" or (options.has("select") and not options.has(id)):
			continue
		var gun: Dictionary = catalog[id]
		for take in ["empty"] if gun.reload_style == "rocket" else ["empty", "tactical"]:
			if not _equip(id, take):
				get_tree().quit(1)
				return
			dest = base + "/" + id
			DirAccess.make_dir_recursive_absolute(dest)
			if take == "empty" and options.has("calibrate"):
				_fits()
				if options.has("geometry"):
					_export_assembly()
			if options.has("events"):
				if not _test_events():
					push_error("Reload failed " + id + " " + take)
					get_tree().quit(1)
					return
			elif not options.has("fits-only"):
				await _capture(take)
			print("RELOAD ", id, " ", take, " ", w.state_t)
	get_tree().quit()


func _equip(id: String, take: String) -> bool:
	p.loadout.unequip("primary")
	p.loadout.unequip("secondary")
	var item := ItemStack.create(id)
	for option in options:
		var prefix := "part=" + id + ":"
		if option.begins_with(prefix):
			var part := ItemStack.create(option.trim_prefix(prefix))
			var bag := InvGrid.new(10, 10)
			if not part or not WeaponParts.refusal(item, part).is_empty():
				push_error("Invalid fit " + option)
				return false
			bag.add_auto(part)
			if not WeaponParts.fit(item, part, [bag]).is_empty():
				push_error("Part failed to install " + option)
				return false
	item.rounds = 0 if take == "empty" else 1
	item.ammo_type = ItemDB.ammo_ids_for_caliber(item.def().weapon.caliber)[0]
	p.loadout.equip(item.def().weapon.slot, item)
	w.equip_initial()
	if options.has("before"):
		w._reload_motion = null
		if w._handling.mag.has_node("Upper"):
			w._handling.mag.get_node("Upper").free()
	for arg in options:
		if arg.begins_with("bank=") and not w._p9:
			var motion := preload("res://scripts/player/reload_motion.gd").new()
			if not motion.bind(w, arg.trim_prefix("bank=").path_join(id + ".res")):
				push_error("Failed to bind " + id)
				return false
			w._reload_motion = motion
	if options.has("installed") and not w._p9 and not w._reload_motion:
		push_error("Missing installed reload for " + id)
		return false
	w.viewmodel.show()
	w.state = "idle"
	p.camera.fov = 80
	w._reload_scale = 1
	w._reload_empty = take == "empty"
	w._shells_in = 0
	for i in 54:
		w._animate(DT)
		w._pose_view_arms()
	return true


func _fits() -> void:
	var h := w.grip_hands
	var spec := {
		"id": w.stack.id,
		"camera": _pack(w.arms.transform),
		"poses": {},
		"bones": {},
		"hip": _pack(Transform3D(Basis.IDENTITY, w.HIP_POS + Vector3.UP * w.VIEWMODEL_HIP_LIFT)),
		"mass": w._inertia_kg(),
		"gun": w.wdef,
		"support": _pack(h.support),
		"firing": _pack(h.firing),
		"carry": _pack(h.carry),
		"handle": _pack(h.handle),
		"reload_handle": _pack(h.reload_handle)
	}
	var r := w.arms.rig
	for i in r.get_bone_count():
		var parent := r.get_bone_parent(i)
		spec.bones[r.get_bone_name(i)] = [
			r.get_bone_name(parent) if parent >= 0 else &"", _pack(r.get_bone_rest(i))
		]
	for node in ["Mag", "Action", "Sight", "Trigger", "GripL", "GripR", "Muzzle"]:
		if w.model.has_node(node):
			spec[node] = _pack(w.model.get_node(node).transform)
	spec.Mag = _pack(w._handling.rest)
	spec.Action = _pack(w._handling.closed)
	spec.seat = _pack(h.seat_grip.wrist if h.seat_grip else h.carry)
	for key in ["ready", "open", "carry", "seat", "pinch", "handle", "right_handle", "trigger"]:
		h.reset()
		h.hold = 1 if key in ["ready", "trigger", "right_handle"] else 0
		h.grasp = 1 if key in ["seat", "carry"] else 0
		h.seating = 1 if key == "seat" and h.seat_grip else 0
		h.pinch = 1 if key == "pinch" else 0
		h.hook = 1 if key == "handle" and h._poses.has("action") else 0
		h.lift = 1 if key == "right_handle" and h._poses.has("action") else 0
		h.trigger = 1 if key == "trigger" else 0
		h.pose(w.arms, Transform3D(Basis.IDENTITY, w.HIP_POS + Vector3.UP * w.VIEWMODEL_HIP_LIFT))
		var pose := {}
		for i in r.get_bone_count():
			pose[r.get_bone_name(i)] = _pack(r.get_bone_pose(i))
		spec.poses[key] = pose
	h.reset()
	FileAccess.open(dest + "/rig.json", FileAccess.WRITE).store_string(JSON.stringify(spec))


func _capture(take: String) -> void:
	var folder := dest + "/" + take
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder + "/trace.jsonl", FileAccess.WRITE)
	w.state = "reloading"
	var shell: bool = w.wdef.reload_style == "shell"
	var first := float(w.wdef.get("reload_start", 0.3))
	var last := first + float(w.wdef.reload)
	var length := last + .3 if shell else w.reload_total()
	var elapsed := PackedInt32Array()
	for i in ceili(length * 60.0 - .00001) + 1:
		w.state_t = minf(i * DT, length)
		if shell:
			w._shells_in = int(w.state_t >= first) + int(w.state_t >= last)
			var next := first if w._shells_in == 0 else (last if w._shells_in == 1 else length)
			w._reload_events = [{"ev": "shells_done" if w._shells_in == 2 else "shell", "t": next}]
		elif w.state_t >= .62 * length:
			w.stack.rounds = int(w.wdef.mag)
		var start := Time.get_ticks_usec()
		w._animate(DT)
		w._pose_view_arms()
		elapsed.append(Time.get_ticks_usec() - start)
		var r := w.arms.rig
		var row := {
			"t": w.state_t,
			"gun": _pack(w.model.transform),
			"mag": _pack(w._handling.mag.transform),
			"action": _pack(w._handling.action.transform),
			"visible": w._handling.mag.visible
		}
		for side in ["L", "R"]:
			for joint in ["upper_arm", "forearm", "hand"]:
				var bone: String = "DEF-" + joint + "." + side
				row[bone] = _pack(w.arms.transform * r.get_bone_global_pose(r.find_bone(bone)))
		if options.has("full-rig"):
			var poses := {}
			for b in r.get_bone_count():
				poses[r.get_bone_name(b)] = _pack(r.get_bone_pose(b))
			row.local = poses
		file.store_line(JSON.stringify(row))
		if options.has("sample") and i % 8 != 0:
			continue
		if not options.has("measure"):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(folder + "/%04d.jpg" % i, .94)
	FileAccess.open(folder + "/us.json", FileAccess.WRITE).store_string(JSON.stringify(elapsed))


## Use the real event queue and inventory with no pose substitution.
## Limit the synthetic inventory to a single reload at a time.
func _test_events() -> bool:
	var ammo: String = w.stack.ammo_type
	var reserve := int(w.wdef.mag)
	var initial := int(w.stack.rounds)
	var target := reserve + (initial if w.wdef.reload_style == "mag" else 0)
	var old: int = p.loadout.count_item(ammo)
	if old:
		p.loadout.take_item(ammo, old)
	for i in target - initial:
		p.loadout.add_auto(ItemStack.create(ammo, 1))
	w.start_reload()
	if w.state != "reloading":
		return false
	var last := initial
	for i in 900:
		w.state_t += DT
		w._process_reload()
		w._animate(DT)
		w._pose_view_arms()
		if w.stack.rounds != last:
			if w.wdef.reload_style == "mag":
				if w._handling.mag.position.distance_to(w._handling.rest.origin) > .001:
					push_error("Unseated magazine at transfer")
					return false
			elif w.stack.rounds != last + 1:
				return false
			last = w.stack.rounds
		if w.state != "reloading":
			return last == target and w._reload_events.is_empty() and p.loadout.count_item(ammo) == 0
	return false
