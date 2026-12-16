extends "res://tools/animation_review/review.gd"

const Poses = preload("res://tools/animation_review/m4_variants.gd")
const FPS := 60
const SOURCE_SHOTS := [1,2,6,3,4,5,7]
var w := Poses.new()
var model: Node3D
var hands: Node3D
var reports: Array = []
var folder: String
var args: PackedStringArray
var step: int
var frame_no := 0
var records := []
var takes := []

func _ready() -> void:
	get_tree().create_timer(720).timeout.connect(func(): get_tree().quit(2))
	args = OS.get_cmdline_user_args()
	folder = args[0]
	setup_stage(args)
	step = 12 if args.has("draft") else 1
	w.stack = ItemStack.create("rifle_m4_carbine")
	w.wdef = w.stack.def().weapon
	model = WeaponModels.build_stack(w.stack,true)
	add_child(model)
	hands = PlayerWeapons.ViewHands.new()
	add_child(hands)
	if args.has("test") and not test_interruptions():
		push_error("Variant cancellation failed")
		get_tree().quit(4)
		return
	w.notice.connect(func(_message, _type): reports.append(w.state_t))
	for k in range(7):
		if not await take(k):
			push_error("Failed candidate " + str(k))
			get_tree().quit(3)
			return
	var rest := {}
	for b in hands.rig.get_bone_count():
		rest[hands.rig.get_bone_name(b)] = pack_transform(hands.rig.get_bone_global_rest(b))
	save("takes.json",takes)
	if not records.is_empty():
		save("poses.json",{"fps":FPS,"rest":rest,"frames":records,"takes":takes})
	w.free()
	get_tree().quit()

func test_interruptions() -> bool:
	var l: Vector3 = model.get_node("GripL").position
	var r: Vector3 = model.get_node("GripR").position
	hands.hold(Transform3D(Basis.IDENTITY,w.HIP_POS),l,r,true)
	var rest := []
	for b in hands.rig.get_bone_count():
		rest.append(hands.rig.get_bone_pose_rotation(b))
	var tests := 0
	for k in 7:
		for rate in [30,60,120]:
			for phase in [0.18,0.49,0.81]:
				w.check_index = k if k < 3 else 0
				w.reload_index = k-3 if k >= 3 else 0
				w._reload_empty = k >= 5
				w.state = "inspecting" if k < 3 else "reloading"
				w.state_t = phase * (w.INSPECT_TIME if k < 3 else w.reload_total())
				var current := w._state_pose()
				w._pose_pos = w.HIP_POS + current[0]
				w._pose_rot = current[1]
				w._pose_pos_v = Vector3.ZERO
				w._pose_rot_v = Vector3.ZERO
				w.refine(hands)
				w.state = "idle"
				w.refine(hands)
				for b in rest.size():
					if not hands.rig.get_bone_pose_rotation(b).is_equal_approx(rest[b]):
						return false
				for i in range(rate):
					var target := w._state_pose()
					w._step_springs(w.HIP_POS+target[0],target[1],1.0/rate)
				if w._pose_pos.distance_to(w.HIP_POS)>0.001 or w._pose_rot.length()>0.001:
					return false
				tests += 1
	print("Passed simulated return to idle: ",tests)
	return true

func save(filename: String, value: Variant) -> void:
	var f := FileAccess.open(folder+"/"+filename,FileAccess.WRITE)
	f.store_string(JSON.stringify(value))
	f.close()

func take(k: int) -> bool:
	var checking := k < 3
	var label: String = Poses.CHECKS[k] if checking else Poses.RELOADS[k-3]
	var start := frame_no
	reports.clear()
	w._pose_pos = w.HIP_POS
	w._pose_rot = Vector3.ZERO
	w._pose_pos_v = Vector3.ZERO
	w._pose_rot_v = Vector3.ZERO
	w._spr_rot = Vector3.ZERO
	w._spr_pos = Vector3.ZERO
	w._spr_pos_v = Vector3.ZERO
	w._spr_rot_v = Vector3.ZERO
	if checking:
		w.check_index = k
		w._start_inspect()
	else:
		w.reload_index = k-3
		w._reload_empty = k >= 5
		w.state = "reloading"
	var duration := w.INSPECT_TIME if checking else w.reload_total()
	var count := roundi(duration*FPS)+24
	var l: Vector3 = model.get_node("GripL").position
	var r: Vector3 = model.get_node("GripR").position
	var anchors := []
	var error := 0.0
	var usec := 0
	for i in range(count):
		w.state_t = minf(float(i)/FPS,duration)
		if w.state == "inspecting":
			w._process_inspect()
		elif not checking and w.state_t >= duration:
			# Visual review has no inventory or gameplay simulation.
			w.state = "idle"
		var clock := Time.get_ticks_usec()
		var target := w._state_pose()
		usec += Time.get_ticks_usec()-clock
		w._step_springs(w.HIP_POS+target[0],target[1],1.0/FPS)
		model.transform = Transform3D(Basis.from_euler(w._pose_rot+w._spr_rot),w._pose_pos+w._spr_pos)
		hands.hold(model.transform,l,r,l.distance_to(r)>0.12)
		w.refine(hands)
		for j in 2:
			var wrist: Transform3D = model.transform.affine_inverse()*hands.transform*hands.rig.get_bone_global_pose(hands._chains[j][4])
			if i == 0:
				anchors.append(wrist.origin)
			if not wrist.is_finite():
				return false
			error = maxf(error,wrist.origin.distance_to(anchors[j]))
		if args.has("bake"):
			var bones := {}
			for b in hands.rig.get_bone_count():
				bones[hands.rig.get_bone_name(b)] = pack_transform(hands.rig.global_transform*hands.rig.get_bone_global_pose(b))
			records.append([pack_transform(model.transform),bones])
		if i % step == 0:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if get_viewport().get_texture().get_image().save_png(folder+"/%05d.png" % frame_no) != OK:
				return false
		frame_no += 1
	var recovery := model.position.distance_to(w.HIP_POS)
	var result := {"name":label,"start":start,"count":count,"duration":duration,"reference":SOURCE_SHOTS[k],
		"max_drift_m":error,"return_m":recovery,"notice_s":reports.duplicate(),"target_us":float(usec)/count}
	print(result)
	takes.append(result)
	return error < 0.0001 and recovery < 0.002 and w.state == "idle" and (not checking or (reports.size()==1 and absf(reports[0]-1.9)<0.001))
