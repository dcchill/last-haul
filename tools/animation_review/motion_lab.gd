extends Node3D
## Fixed 60 Hz pose review on the player's actual camera, assembly and skinned hands.
const DT := 1.0/60
var w: PlayerWeapons
var p: Player
var options: PackedStringArray
var dest: String
var times := PackedInt32Array()
var camera := Camera3D.new()
var overlay: Node2D
const ViewTake := preload("res://tools/animation_review/view_take.gd")
var clip: ViewTake

func _ready() -> void:
	options = OS.get_cmdline_user_args()
	if options.size() < 3 or not options[0].is_absolute_path():
		push_error("Expected absolute output directory, registered weapon and take")
		get_tree().quit(1)
		return
	dest = options[0]
	DirAccess.make_dir_recursive_absolute(dest)
	Profile.save_path = "user://motion_lab_%s.json" % OS.get_process_id()
	Profile.new_profile()
	seed(14567)
	Game.settings.merge({"psx":false,"post_fx":false,"render_scale":1.0,"upscaler":0,"show_fps":false,"fov":80.0},true)
	ScreenFx.apply()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var arena := DPMArena.new()
	add_child(arena)
	add_child(camera)
	p = arena.player
	p.intent_override = DPMIntent.new()
	p.global_position = Vector3(-13,.02,46)
	w = p.weapons
	if options.has("hd"):
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(1280,720)
	for n in 8:
		await get_tree().physics_frame
	p.view.set_third_person(false)
	arena.process_mode = Node.PROCESS_MODE_DISABLED
	Game.set_mouse_captured(false)
	var catalog := {}
	for id in ItemDB.items:
		if not ItemDB.weapon(id).is_empty():
			catalog[id] = ItemDB.weapon(id)
	FileAccess.open(dest+"/catalog.json",FileAccess.WRITE).store_string(JSON.stringify(catalog))
	if not catalog.has(options[1]):
		push_error("Unknown weapon")
		get_tree().quit(1)
		return
	var item := ItemStack.create(options[1])
	for option in options.slice(3):
		if option.begins_with("part="):
			var id := option.trim_prefix("part=")
			if not ItemDB.items.has(id):
				push_error("Unknown part "+id)
				get_tree().quit(1)
				return
			var part := ItemStack.create(id)
			var bag := InvGrid.new(10,10)
			if not part or not WeaponParts.refusal(item,part).is_empty():
				push_error("Incompatible part "+option)
				get_tree().quit(1)
				return
			bag.add_auto(part)
			if not WeaponParts.fit(item,part,[bag]).is_empty():
				get_tree().quit(1)
				return
	item.rounds = 0 if options[2]=="empty" else mini(5,item.def().weapon.mag)
	item.ammo_type = ItemDB.ammo_ids_for_caliber(item.def().weapon.caliber)[0]
	if options.has("gloves"):
		p.loadout.equip("gloves",ItemStack.create("cloth_gloves"))
	p.loadout.unequip("primary")
	p.loadout.unequip("secondary")
	p.loadout.equip(item.def().weapon.slot,item)
	w.equip_initial()
	p.camera.make_current()
	w.viewmodel.show()
	w.state = "idle"
	p.camera.fov = 80
	for n in 60:
		_tick()
	if options.has("skeleton"):
		overlay = Node2D.new()
		add_child(overlay)
		overlay.draw.connect(_draw_rig)
	if options.has("calibrate"):
		_calibrate()
	for option in options:
		if option.begins_with("clip="):
			clip = ViewTake.new()
			if not clip.bind(w,option.trim_prefix("clip=")):
				push_error("Incompatible camera take")
				get_tree().quit(1)
				return
			clip.adaptation = not options.has("no-fit")
			clip.calibrate(w,options[2])
			clip.receiver = not options.has("no-gun")
			clip.arm_motion = not options.has("no-arms")
			clip.digits = not options.has("no-digits")
			clip.contacts = not options.has("no-parts")
	await _run(options[2])
	get_tree().quit()

func _tick() -> void:
	var start := Time.get_ticks_usec()
	w._animate(DT)
	w._pose_view_arms()
	times.append(Time.get_ticks_usec()-start)
	p.body.update_pose(DT,p.global_position)

func _run(take: String) -> void:
	var length := 1.0
	match take:
		"empty","tactical":
			w.state = "reloading"
			w._reload_empty = take=="empty"
			length = w.reload_total()
		"draw":
			w.state = "drawing"
			w._pose_pos = w.HIP_POS + w._LOWERED_POS if not (w._ar15 or w._ak or w._p9) else w.HIP_POS
			w._pose_rot = w._LOWERED_ROT if not (w._ar15 or w._ak or w._p9) else Vector3.ZERO
			w._pose_pos_v = Vector3.ZERO
			w._pose_rot_v = Vector3.ZERO
			length = w.draw_time()
		"holster":
			w.state = "holstering"
			length = w.SWAP_TIME
		"inspect":
			w.state = "inspecting"
			length = w.inspect_time()
		"aim": length = w.wdef.ads_time
		"fire":
			w._apply_shot_recoil()
			if w._ar15:
				w._ar15.fire(60.0/w.wdef.rpm)
		"walk","sprint": length = 2.0
		"idle": pass
		_:
			push_error("Unknown take "+take)
			get_tree().quit(1)
			return
	var count := ceili(length*60)
	var file := FileAccess.open(dest+"/trace.jsonl",FileAccess.WRITE)
	times.clear()
	for i in count+1:
		w.state_t = minf(i*DT,length)
		if take=="aim":
			w.ads_t = w.state_t/length
			p.camera.fov = w.target_fov()
		if take in ["walk","sprint"]:
			p.sprinting = take=="sprint" and i>=12 and i<94
			p.velocity.z = -Player.SPRINT if p.sprinting else (-3.0 if i<103 else 0.0)
			p._bob_t = i*.14
			p.body.anim.phase = fposmod(p._bob_t/TAU,1.0)
		if clip:
			var start := Time.get_ticks_usec()
			if options.has("overlay"):
				w._animate(DT)
				w._pose_view_arms()
			clip.sample(w.state_t/length)
			if take=="aim":
				var hip := 1.0-w._ease(w.ads_t)
				w.viewmodel.transform = Transform3D(Basis.from_scale(Vector3(1,1,lerpf(1,w.VIEWMODEL_DEPTH,hip))),
					Vector3(w.VIEWMODEL_RIGHT,w.VIEWMODEL_UP,0)*hip)
			times.append(Time.get_ticks_usec()-start)
		else:
			_tick()
		var r := w.arms.rig
		var data := {"gun":_pack(w.model.transform),"mag":_pack(w.model.get_node("Mag").transform),
			"action":_pack(w.model.get_node("Action").transform),"t":w.state_t}
		if w.model.has_node("Trigger"):
			data["trigger"] = _pack(w.model.get_node("Trigger").transform)
		data["sight"] = _pack(w.model.transform*w.model.get_node("Sight").transform) if w.model.has_node("Sight") else []
		for side in ["L","R"]:
			for joint in ["upper_arm","forearm","hand"]:
				var bone: String = "DEF-"+joint+"."+side
				data[bone] = _pack(w.arms.transform*r.get_bone_global_pose(r.find_bone(bone)))
		if options.has("full-rig"):
			var poses := {}
			for index in r.get_bone_count():
				poses[r.get_bone_name(index)] = _pack(r.get_bone_pose(index))
			data["local"] = poses
		file.store_line(JSON.stringify(data))
		if options.has("measure"):
			continue
		if options.has("skeleton"):
			overlay.queue_redraw()
		if options.has("side") or options.has("above") or options.has("right"):
			var top := options.has("above")
			camera.cull_mask = 2
			camera.fov = 42
			var target := p.camera.global_transform*Vector3(.06,-.145,-.26)
			var dir := Vector3.UP if top else (Vector3.RIGHT if options.has("right") else Vector3.LEFT)
			camera.look_at_from_position(target+p.camera.global_basis*dir,target,Vector3.FORWARD if top else Vector3.UP)
			camera.make_current()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dest+"/%04d.jpg"%i,.96)
	times.sort()
	var total := 0
	for cost in times:
		total += cost
	print("POSE us ",take," count ",times.size()," mean ",float(total)/times.size()," p95 ",times[floori(count*.95)]," p99 ",times[floori(count*.99)]," worst ",times[-1])

func _draw_rig() -> void:
	var cam := get_viewport().get_camera_3d()
	var rig := w.arms.rig
	for i in rig.get_bone_count():
		var j := rig.get_bone_parent(i)
		if j<0:
			continue
		var a := rig.global_transform*rig.get_bone_global_pose(j).origin
		var b := rig.global_transform*rig.get_bone_global_pose(i).origin
		if not cam.is_position_behind(a) and not cam.is_position_behind(b):
			overlay.draw_line(cam.unproject_position(a),cam.unproject_position(b),Color.CYAN,2)
	for node in ["GripL","GripR","Sight","Muzzle","Mag","Action"]:
		if w.model.has_node(node):
			overlay.draw_circle(cam.unproject_position(w.model.get_node(node).global_position),4,Color.YELLOW)

func _pack(t: Transform3D) -> Array:
	var q := t.basis.get_rotation_quaternion()
	return [t.origin.x,t.origin.y,t.origin.z,q.w,q.x,q.y,q.z]

func _calibrate() -> void:
	var r := w.arms.rig
	var h := w.grip_hands
	var spec := {"id":w.stack.id,"bones":{},"poses":{},"camera":_pack(w.arms.transform),
		"lift":w.VIEWMODEL_HIP_LIFT,"hip":_pack(Transform3D(Basis.IDENTITY,w.HIP_POS+Vector3.UP*w.VIEWMODEL_HIP_LIFT)),
		"view":[w.VIEWMODEL_RIGHT,w.VIEWMODEL_UP,w.VIEWMODEL_DEPTH]}
	for i in r.get_bone_count():
		var parent := r.get_bone_parent(i)
		spec.bones[r.get_bone_name(i)] = [r.get_bone_name(parent) if parent>=0 else &"",_pack(r.get_bone_rest(i))]
	for node in ["Mag","Action","Sight","Trigger","GripL","GripR"]:
		if w.model.has_node(node):
			spec[node] = _pack(w.model.get_node(node).transform)
	# Only static fits are inputs to authoring. Never sample an exchange here.
	for contact in ["ready","open","carry","handle","trigger"]:
		h.reset()
		h.hold = 1 if contact in ["ready","trigger"] else 0
		h.grasp = 1 if contact=="carry" else 0
		h.hook = 1 if contact=="handle" else 0
		h.trigger = 1 if contact=="trigger" else 0
		h.left = h.carry if contact=="carry" else (h.handle if contact=="handle" else h.support)
		h.pose(w.arms,Transform3D(Basis.IDENTITY,w.HIP_POS+Vector3.UP*w.VIEWMODEL_HIP_LIFT))
		var poses := {}
		for i in r.get_bone_count():
			poses[r.get_bone_name(i)] = _pack(r.get_bone_pose(i))
		spec.poses[contact] = poses
	h.reset()
	FileAccess.open(dest+"/rig.json",FileAccess.WRITE).store_string(JSON.stringify(spec))
	_export_assembly()

func _export_assembly() -> void:
	var model := w.model.duplicate() as Node3D
	add_child(model)
	model.transform = Transform3D.IDENTITY
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = StandardMaterial3D.new()
	# Keep the hidden flash and its light out of Blender's contact mesh.
	for node in model.find_children("*","Node3D",true,false):
		if is_instance_valid(node) and not node.visible:
			node.free()
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	if gltf.append_from_scene(model,state)==OK:
		gltf.write_to_filesystem(state,dest+"/assembly.glb")
	model.free()
