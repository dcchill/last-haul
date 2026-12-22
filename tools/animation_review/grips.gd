extends "res://tools/animation_review/review.gd"
## Isolated preview. The real loadout, save, game input and event queue stay untouched.
const Renderer := preload("res://tools/animation_review/grip_debug_renderer.gd")
const Hands := preload("res://scripts/player/weapon_hands.gd")
const Resolver := Hands.Resolver
var w := PlayerWeapons.new()
var arms := PlayerWeapons.ViewHands.new()
var overlay := Renderer.new()
var cam: Camera3D
var controls := VBoxContainer.new()
var status: Label
var message: Label
var weight_bars: Array[ProgressBar] = []
var fields: Array[SpinBox] = []
var original: Array[Transform3D]
var side := 0
var view := 0
var updating := false

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	setup_stage(args)
	cam = get_viewport().get_camera_3d()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("3b444a")
	add_child(arms)
	add_child(overlay)
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	layer.add_child(panel)
	panel.position = Vector2(14,14)
	panel.add_child(controls)
	controls.custom_minimum_size.x = 340
	_build("rifle_m4_carbine")
	if not args.is_empty() and args[0].is_absolute_path():
		await _capture(args[0])

func _exit_tree() -> void:
	w.free()

func _build(id: String) -> void:
	w.stack = ItemStack.create(id)
	_rebuild()

func _fit(slot: String, id: String) -> void:
	var bag := InvGrid.new(12,12)
	var reason: String
	if id == "":
		reason = WeaponParts.remove(w.stack,slot,[bag])
	else:
		var part := ItemStack.create(id)
		bag.add_auto(part)
		reason = WeaponParts.fit(w.stack,part,[bag])
	if reason != "":
		message.text = reason
		return
	_rebuild()

func _rebuild() -> void:
	var previous := w.grip_hands
	if w.model:
		w.model.free()
	w.state = "idle"
	w.state_t = 0
	w.wdef = w.stack.def().weapon
	w.model = WeaponModels.build_stack(w.stack,false)
	add_child(w.model)
	w._m4 = PlayerWeapons.M4Motion.new(w.model) if w.model.has_meta("cransh") else null
	w._handling = PlayerWeapons.Handling.new(w.stack,w.model) if w.stack.id in PlayerWeapons.Handling.Carry.PROFILE else null
	w.grip_hands = w._handling.hands if w._handling else Hands.new(w.stack,w.model)
	w.grip_hands.inherit_pose(previous)
	original = w.grip_hands.profile.anchors.duplicate()
	overlay.bind(w.model)
	_ui()

func _choice(label: String, options: Array, current: String, callback: Callable) -> void:
	var picker := OptionButton.new()
	picker.fit_to_longest_item = false
	controls.add_child(picker)
	for id in options:
		picker.add_item(label + "   " + (id if id != "" else "Empty"))
	picker.select(options.find(current))
	picker.item_selected.connect(func(i): callback.call(options[i]))

func _button(row: HBoxContainer, label: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(button)
	button.pressed.connect(callback)

func _ui() -> void:
	updating = true
	for child in controls.get_children():
		controls.remove_child(child)
		child.queue_free()
	fields.clear()
	weight_bars.clear()
	var weapons := []
	var poses := []
	var ids := ItemDB.items.keys()
	ids.sort()
	for id in ids:
		var def: Dictionary = ItemDB.items[id]
		if def.has("weapon"):
			weapons.append(id)
			if Resolver.has_weapon(id):
				poses.append(id)
		if (id in Resolver.Parts.POSES or Resolver.Armory.POSES.has(id + "/" + str(Resolver.SIDES[side]))) \
				and def.has("part") and (def.part.slot == "grip") == (side == 1):
			poses.append(id)
	_choice("Weapon",weapons,w.stack.id,_build)
	for slot in WeaponParts.slots(w.stack):
		if slot not in ["barrel","handguard","stock","grip","under"]:
			continue
		var options := [""]
		var current: String = w.stack.parts[slot].id if w.stack.parts.has(slot) else ""
		var compatible := WeaponParts.compatible_ids(w.stack,slot)
		compatible.sort()
		options.append_array(compatible)
		if options.size() > 1:
			_choice(WeaponParts.LABEL[slot],options,current,func(id): _fit(slot,id))
	var row := HBoxContainer.new()
	controls.add_child(row)
	_button(row,"Left",func(): _select(0))
	_button(row,"Right",func(): _select(1))
	_button(row,"Camera",func(): view = (view+1)%4)
	_button(row,"Axes",func(): overlay.visible = not overlay.visible)
	var profile := w.grip_hands.profile
	_choice("Pose L" if side == 0 else "Pose R",poses,profile.poses[side].resource_name,_preview)
	var description := Label.new()
	description.text = "Local X / Y / Z     ·     mm and degrees"
	controls.add_child(description)
	var grid := GridContainer.new()
	grid.columns = 3
	controls.add_child(grid)
	var diff := original[side].affine_inverse() * profile.anchors[side]
	for i in 6:
		var spin := SpinBox.new()
		spin.min_value = -300
		spin.max_value = 300
		spin.step = 0.5
		spin.custom_minimum_size.x = 108
		spin.value = diff.origin[i]*1000 if i < 3 else rad_to_deg(diff.basis.get_euler()[i-3])
		spin.value_changed.connect(_edit)
		fields.append(spin)
		grid.add_child(spin)
	row = HBoxContainer.new()
	controls.add_child(row)
	_button(row,"Reload / stop",_toggle)
	_button(row,"Reset",_rebuild)
	_button(row,"Save pose",_save)
	status = Label.new()
	controls.add_child(status)
	for i in 2:
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.step = 0.001
		bar.tooltip_text = "Left grip IK" if i == 0 else "Right grip IK"
		controls.add_child(bar)
		weight_bars.append(bar)
	message = Label.new()
	controls.add_child(message)
	updating = false

func _select(i: int) -> void:
	side = i
	_ui()

func _preview(id: String) -> void:
	w.grip_hands.channels[side].recover()
	w.grip_hands.profile.poses[side] = Resolver.library_pose(id, side)
	w.grip_hands.refresh()

func _edit(_value: float) -> void:
	if updating:
		return
	var position_mm := Vector3(fields[0].value,fields[1].value,fields[2].value)
	var degrees := Vector3(fields[3].value,fields[4].value,fields[5].value)
	var diff := Transform3D(Basis.from_euler(degrees * PI/180.0),position_mm/1000)
	w.grip_hands.profile.anchors[side] = original[side] * diff
	w.grip_hands.refresh()

func _save() -> void:
	var profile := w.grip_hands.profile
	var pose := profile.poses[side].duplicate(true) as Resolver.Pose
	pose.wrist = original[side].affine_inverse() * profile.wrist(side)
	var path := "user://%s_%s_%d.tres" % [profile.sources[side], Resolver.SIDES[side], Time.get_ticks_usec()]
	var error := ResourceSaver.save(pose,path)
	message.text = path if error == OK else error_string(error)
	print(ProjectSettings.globalize_path(path))

func _toggle() -> void:
	if w.state == "reloading":
		w._cancel_reload()
	else:
		w._reload_empty = true
		w.state = "reloading"
		w.state_t = 0.0
		w.stack.rounds = 0
		w._shells_in = 0
		if w._handling and w._handling.shell:
			w._reload_events = [{"t":float(w.wdef.reload_start),"ev":"shell"}]

func _sample(dt: float) -> void:
	var h := w.grip_hands
	var frame := Transform3D(Basis.IDENTITY,w.HIP_POS)
	if w.state == "reloading":
		w.state_t += dt
		if w._handling and w._handling.shell:
			if w.state_t >= w._reload_events[0].t:
				if w._shells_in == 1:
					_toggle()
				else:
					w._shells_in += 1
					w._reload_events = [{"t":w.state_t + 0.3,"ev":"shells_done"}]
		elif w.state_t >= w.reload_total():
			_toggle()
		elif w.state_t >= 0.62*w.reload_total():
			w.stack.rounds = 1
		if w.state == "reloading":
			if w._m4:
				var delta := w._m4.reload_pose(w.state_t/w.reload_total(), true)
				frame.basis = delta.basis
				frame.origin += delta.origin
			elif w._handling:
				var pose := w._handling.state_pose(w)
				frame.basis = Basis.from_euler(pose[1])
				frame.origin += pose[0]
	w.model.transform = frame
	if w._handling:
		w._handling.parts(w,dt,false)
	elif w._m4:
		h.sample_m4(w._m4)
	else:
		h.reset()
	h.advance(dt)
	h.pose(arms,frame)
	if view == 3:
		cam.transform = Transform3D.IDENTITY
		cam.fov = 80
	else:
		var center := frame * h.profile.anchors[side].origin
		var eye: Vector3 = [Vector3(-0.46,0.07,0.14),Vector3(0.42,0.09,-0.15),Vector3(-0.03,-0.45,-0.09)][view]
		cam.position = center + eye
		cam.look_at(center)
		cam.fov = 44
	var info := ""
	for i in 2:
		weight_bars[i].value = h.channels[i].weight
		info += "%s  %s   [%d]  %d%%\n" % [["L","R"][i],h.profile.sources[i],h.profile.priorities[i],roundi(h.channels[i].weight*100)]
	status.text = info + "\n".join(h.profile.diagnostics) + overlay.draw_contacts(h, arms)

func _process(dt: float) -> void:
	_sample(dt)

func _capture(folder: String) -> void:
	set_process(false)
	DirAccess.make_dir_recursive_absolute(folder)
	for setup in [["rifle_m4_carbine"], ["rifle_m4_carbine","part_handguard_ris","part_grip_vertical"],
			["rifle_m16_service","part_handguard_slim","part_afg_keymod"],
			["rifle_mcx","part_grip_angled"], ["rifle_galil","part_galil_handguard_modern","part_galil_grip_vertical"],
			["rifle_ak47","part_ak_handguard_long","part_grip_stubby","part_ak_grip_ergo"]]:
		_build(setup[0])
		for id in setup.slice(1):
			_fit(ItemDB.items[id].part.slot,id)
		_select(0)
		view = 0
		overlay.show()
		_sample(0.3)
		print("PREVIEW ", setup," ",status.text)
		await _shot(folder,setup.back()+"_axes")
		overlay.hide()
		await _shot(folder,setup.back()+"_left")
		view = 3
		_sample(0)
		await _shot(folder,setup.back()+"_player")
		view = 1
		_sample(0)
		await _shot(folder,setup.back()+"_right")
		_toggle()
		for i in 40:
			_sample(1.0/60)
		await _shot(folder,setup.back()+"_release")
		_toggle()
		for i in 18:
			_sample(1.0/60)
		assert(w.grip_hands.left.is_equal_approx(w.grip_hands.support))
		await _shot(folder,setup.back()+"_recover")
	get_tree().quit()

func _shot(folder: String, id: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_jpg(folder.path_join(id+".jpg"),0.94)
