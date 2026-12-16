extends Node3D

const Candidate = preload("res://tools/animation_review/m4_inspect.gd")

func _ready() -> void:
	get_tree().create_timer(150).timeout.connect(func(): get_tree().quit(2))
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	setup_stage(args)
	var step := 6 if args.has("draft") else 1
	await review_single(out,args,step)

func setup_stage(args: PackedStringArray) -> void:
	Profile.save_path = "user://inspect_test_%s.json" % OS.get_process_id()
	Game.settings.merge({"psx":false,"post_fx":false,"render_scale":1.0,"upscaler":0,"show_fps":false},true)
	ScreenFx.apply()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 80
	cam.near = 0.015
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_SKY
	cam.environment.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("405f83")
	sky.sky_horizon_color = Color("9aaeb6")
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("495045")
	cam.environment.sky.sky_material = sky
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color("d9e3f0")
	cam.environment.ambient_light_energy = 0.60
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-48,35,0)
	sun.light_color = Color("fff1d9")
	sun.light_energy = 0.88
	if args.has("side"):
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 1.1
		cam.position = Vector3(2,-0.2,-0.45)
		cam.look_at(Vector3(0,-0.2,-0.45))

func review_single(out: String, args: PackedStringArray, step: int) -> void:
	var stack := ItemStack.create("rifle_m4_carbine")
	var model := WeaponModels.build_stack(stack,true)
	add_child(model)
	var arms := PlayerWeapons.ViewHands.new()
	add_child(arms)
	var l: Vector3 = model.get_node("GripL").position
	var r: Vector3 = model.get_node("GripR").position
	var w: PlayerWeapons = PlayerWeapons.new() if args.has("baseline") else Candidate.new()
	w.stack = stack
	w.wdef = stack.def().weapon
	w._pose_pos = w.HIP_POS
	if args.has("test") and w is Candidate:
		arms.hold(Transform3D(Basis.IDENTITY,w.HIP_POS),l,r,true)
		var original := []
		for b in arms.rig.get_bone_count():
			original.append(arms.rig.get_bone_pose_rotation(b))
		for t in [0.22,0.67,1.33,1.89,2.1]:
			w._start_inspect()
			w.state_t = t
			w.refine(arms)
			if w._base_fingers.size() != 6:
				get_tree().quit(6)
				return
			w.state = "idle"
			w.refine(arms)
			for b in original.size():
				if not arms.rig.get_bone_pose_rotation(b).is_equal_approx(original[b]):
					get_tree().quit(7)
					return
		var start := Time.get_ticks_usec()
		w._start_inspect()
		for i in 6000:
			w.state_t = (i % 144) / 60.0
			w._state_pose()
			w.refine(arms)
		print("PASS five cancellation samples. Mean pose and finger cost (us) ",(Time.get_ticks_usec()-start)/6000.0)
		w.free()
		get_tree().quit()
		return
	w._start_inspect()
	var reports := []
	w.notice.connect(func(_message, _type): reports.append(w.state_t))
	var trace := []
	var poses := []
	if args.has("bake") and not args.has("poses-only"):
		var doc := GLTFDocument.new()
		var gltf := GLTFState.new()
		if doc.append_from_scene(model,gltf) != OK or doc.write_to_filesystem(gltf,out+"/prop.glb") != OK:
			get_tree().quit(5)
			return
	for i in range(85):
		w.state_t = minf(i / 30.0,w.INSPECT_TIME)
		if w.state == "inspecting":
			w._process_inspect()
		var target := w._state_pose()
		w._step_springs(w.HIP_POS+target[0],target[1],1.0/30.0)
		model.transform = Transform3D(Basis.from_euler(w._pose_rot+w._spr_rot),w._pose_pos+w._spr_pos)
		arms.hold(model.transform,l,r,l.distance_to(r)>0.12)
		if w is Candidate:
			w.refine(arms)
		if args.has("bake"):
			var bones := {}
			for b in arms.rig.get_bone_count():
				bones[arms.rig.get_bone_name(b)] = pack_transform(arms.rig.global_transform * arms.rig.get_bone_global_pose(b))
			poses.append([pack_transform(model.transform),bones])
		var frame := [i]
		for chain in arms._chains:
			var wrist: Transform3D = model.transform.affine_inverse()*arms.transform*arms.rig.get_bone_global_pose(chain[4])
			frame.append_array([wrist.origin.x,wrist.origin.y,wrist.origin.z])
		trace.append(frame)
		if i % step == 0:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if get_viewport().get_texture().get_image().save_png(out+"/%04d.png" % i) != OK:
				get_tree().quit(3)
				return
	var f := FileAccess.open(out+"/trace.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(trace))
	f.close()
	if args.has("bake"):
		f = FileAccess.open(out+"/poses.json",FileAccess.WRITE)
		var rest := {}
		for b in arms.rig.get_bone_count():
			rest[arms.rig.get_bone_name(b)] = pack_transform(arms.rig.get_bone_global_rest(b))
		f.store_string(JSON.stringify({"rest":rest,"frames":poses}))
		f.close()
	if w.state != "idle" or reports.size() != 1 or absf(reports[0]-1.9) > 0.001:
		get_tree().quit(4)
		return
	print("Validated idle recovery and notice at ",reports)
	w.free()
	get_tree().quit()

func pack_transform(x: Transform3D) -> Array:
	var result := []
	for v in [x.basis.x,x.basis.y,x.basis.z,x.origin]:
		result.append_array([v.x,v.y,v.z])
	return result
