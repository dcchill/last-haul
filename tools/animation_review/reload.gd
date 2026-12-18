extends "res://tools/animation_review/review.gd"

const Fingers = preload("res://tools/animation_review/fingers.gd")

func below_view(cam: Camera3D, part: Node3D) -> bool:
	var mesh := part.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var bounds := mesh.get_aabb()
	for i in 8:
		var p := mesh.to_global(bounds.get_endpoint(i))
		if not cam.is_position_behind(p) and cam.unproject_position(p).y <= get_viewport().get_visible_rect().size.y:
			return false
	return true

func check_exchange(cam, gun, hip, m, hands, right, empty):
	var last_old: Transform3D
	var last_new: Transform3D
	for i in 1001:
		var f := i/1000.0
		gun.transform = hip*m.reload_pose(f,empty)
		hands.hold(gun.transform,m.support,right,true,null,m.wrist,m.fingers)
		var fresh = m.spare if i < 620 else m.mag
		assert(m.spare.visible == (i >= 390 and i < 620))
		assert(m.mag.visible == (i < (365 if empty else 425) or i >= 620))
		# The two meshes can coexist only below the viewport. The hand
		# must already own the replacement when it enters the picture.
		if i == 390 or (m.mag.visible and m.spare.visible):
			assert(below_view(cam, m.spare))
		if i == (364 if empty else 424) or (m.mag.visible and m.spare.visible):
			assert(below_view(cam, m.mag))
		if i > 0 and i < 620:
			assert(last_old.origin.distance_to(m.mag.position) < 0.012)
		if i > 390:
			var step := last_new.origin.distance_to(fresh.position)
			assert(step < 0.012)
			if i >= 480 and i <= 611:
				assert(step > 0.0001, "Magazine stopped before seating")
		if i >= 620:
			assert(fresh.transform.is_equal_approx(m.rest))
		var wrist = hands.rig.global_transform*hands.rig.get_bone_global_pose(hands._chains[0][4]).origin
		if i >= 167 and i <= 324:
			assert(m.mag.visible and wrist.distance_to(m.mag.to_global(m.STRIP_GRIP)) < 0.001)
			assert(m.fingers.grasp > 0.99 and m.fingers.strip == 1.0)
		if i >= 435 and i <= 655:
			assert(fresh.visible and wrist.distance_to(fresh.to_global(m.INSERT_GRIP)) < 0.001)
			assert(m.fingers.grasp > 0.99 and m.fingers.strip == 0.0)
		last_old = m.mag.transform
		last_new = fresh.transform
	print("Exchange checks passed, empty = ",empty)

func _ready():
	get_tree().create_timer(90).timeout.connect(func(): get_tree().quit(2))
	var args = OS.get_cmdline_user_args()
	setup_stage(args)
	var cam = get_viewport().get_camera_3d()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("b3bcc3")
	var item = ItemStack.create("rifle_m4_carbine")
	var gun = WeaponModels.build_stack(item,true)
	add_child(gun)
	var hands = PlayerWeapons.ViewHands.new()
	add_child(hands)
	var m = PlayerWeapons.M4Motion.new(gun)
	var right = gun.get_node("GripR").position
	var hip = Transform3D(Basis.IDENTITY,PlayerWeapons.HIP_POS)
	if args.has("calibrate"):
		gun.transform = hip
		hands.hold(hip,m.support,right,true)
		var data := {"rig":Fingers.calibration(hands)}
		for mesh in gun.get_node("Body").find_children("*","MeshInstance3D",true,false):
			var box: AABB = mesh.transform*mesh.get_aabb()
			if box.has_point(right):
				data.right = Fingers.snapshot(hands,gun,mesh,1)
			if box.size.z > 0.3 and box.size.x > 0.05:
				data.support = Fingers.snapshot(hands,gun,mesh,0)
		for phase in [0.2,0.55]:
			gun.transform = hip*m.reload_pose(phase,true)
			hands.hold(gun.transform,m.support,right,true,null,m.wrist)
			var target = m.mag if phase<0.3 else m.spare
			data["strip" if phase<0.3 else "insert"] = Fingers.snapshot(hands,target,target.get_child(0),0)
		var output = FileAccess.open(args[0]+"/calibrate.json",FileAccess.WRITE)
		output.store_string(JSON.stringify(data))
		output.close()
		get_tree().quit()
		return
	hands.hold(hip,m.support,right,true)
	var fallback := []
	for b in hands.rig.get_bone_count():
		fallback.append(hands.rig.get_bone_pose(b))
	hands.hold(hip,m.support,right,true,null,m.wrist,m.fingers)
	hands.hold(hip,m.support,right,true)
	for b in fallback.size():
		assert(hands.rig.get_bone_pose(b).is_equal_approx(fallback[b]))
	hands.hold(hip,m.support,right,true,null,m.wrist,m.fingers)
	var calibration = FileAccess.open(args[0]+"/rig.json",FileAccess.WRITE)
	calibration.store_string(JSON.stringify(Fingers.calibration(hands)))
	calibration.close()
	var home = []
	for b in hands.rig.get_bone_count():
		home.append(hands.rig.get_bone_pose(b))
	var start = Time.get_ticks_usec()
	for i in 3000:
		m.reload_pose(float(i%150)/150,i%300>=150)
	print("Mean reload pose us ",(Time.get_ticks_usec()-start)/3000.0)
	for fitted in [false,true]:
		start = Time.get_ticks_usec()
		for i in 1000:
			hands.hold(hip,m.support,right,true,null,m.wrist,m.fingers if fitted else null)
		print("Hand IK us, fitted=",fitted," ",(Time.get_ticks_usec()-start)/1000.0)
	var records = []
	for empty in [false,true]:
		check_exchange(cam,gun,hip,m,hands,right,empty)
		for phase in [0.16,0.36,0.53,0.65,0.82,0.93]:
			gun.transform = hip*m.reload_pose(phase,empty)
			hands.hold(gun.transform,m.support,right,true,null,m.wrist,m.fingers)
			m.reset_reload()
			hands.hold(hip,m.support,right,true,null,m.wrist,m.fingers)
			for b in home.size():
				assert(hands.rig.get_bone_pose(b).is_equal_approx(home[b]))
		var fps := 60 if args.has("60fps") else 30
		var n = roundi(fps*(item.def().weapon.reload_empty if empty else item.def().weapon.reload)) if args.has("full") else 20
		for i in n+1:
			var f = float(i)/n
			gun.transform = hip*m.reload_pose(f,empty)
			hands.hold(gun.transform,m.support,right,true,null,m.wrist,m.fingers)
			var row = {"empty":empty,"i":i,"f":f,"anchors":[],"mag":m.mag.visible,"spare":m.spare.visible}
			var held = m.spare if f>=0.39 and f<0.62 else m.mag
			row.fingers = Fingers.record(hands,gun)
			row.held = pack_transform(held.transform)
			for p in [gun.get_node("Muzzle").position,Vector3.ZERO,gun.get_node("Sight").position,m.support,right,m.mag.position,m.spare.position,Vector3(0,0.085,-0.43)]:
				var uv = cam.unproject_position(gun.transform*p)/get_viewport().get_visible_rect().size
				row.anchors.append([uv.x,uv.y])
			for chain in hands._chains:
				var point = hands.rig.global_transform*hands.rig.get_bone_global_pose(chain[4]).origin
				var local = gun.transform.affine_inverse()*point
				row.anchors.append([local.x,local.y,local.z])
			var right_wrist = row.anchors[-1]
			assert(Vector3(right_wrist[0],right_wrist[1],right_wrist[2]).distance_to(right+Vector3(0.043,0.01,0.068))<0.001)
			records.append(row)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var path = args[0]+"/"+("empty" if empty else "tac")+"%04d.png"%i
			assert(get_viewport().get_texture().get_image().save_png(path)==OK)
	var file = FileAccess.open(args[0]+"/trace.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(records))
	file.close()
	get_tree().quit()


