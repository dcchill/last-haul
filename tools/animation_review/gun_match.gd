extends "res://tools/animation_review/review.gd"

var folder: String
var player := AnimationPlayer.new()
var gun: Node3D
var hands := PlayerWeapons.ViewHands.new()
var anchors := ["GripL","GripR","Sight","Muzzle"]
const Fingers = preload("res://tools/animation_review/fingers.gd")
const Contacts = preload("res://scripts/player/weapon_hands.gd")
const Carry = preload("res://scripts/player/weapon_carry.gd")
var contacts: Contacts

func hold_pose(l, r, long, fingers):
	if contacts:
		contacts.pose(hands, gun.transform)
	else:
		hands.hold(gun.transform,l,r,long,null,Transform3D.IDENTITY,fingers)

func send(data: Dictionary):
	var file := FileAccess.open(folder+"/tmp.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data,"",true,true))
	file.close()
	assert(DirAccess.rename_absolute(folder+"/tmp.json",folder+"/reply.json")==OK)

func vector(a):
	return Vector3(a[0],a[1],a[2])

func export_motion(req):
	var clip := Animation.new()
	clip.length = req.keys[-1].t
	clip.add_track(Animation.TYPE_POSITION_3D)
	clip.add_track(Animation.TYPE_ROTATION_3D)
	for j in 2:
		clip.track_set_path(j,get_path_to(gun))
	for k in req.keys:
		clip.position_track_insert_key(0,k.t,vector(k.p))
		clip.rotation_track_insert_key(1,k.t,Quaternion(k.q[0],k.q[1],k.q[2],k.q[3]).normalized())
	var path := folder+"/gun.tres"
	assert(ResourceSaver.save(clip,path)==OK)
	var library := AnimationLibrary.new()
	library.add_animation("review",ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE))
	if player.has_animation_library(""):
		player.remove_animation_library("")
	player.add_animation_library("",library)
	player.play("review")
	send({"duration":player.current_animation_length,"path":str(get_path_to(gun))})

func _ready():
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var args = OS.get_cmdline_user_args()
	folder = args[0]
	setup_stage(args)
	var cam := get_viewport().get_camera_3d()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("b3bcc3")
	var stack := ItemStack.create(args[1])
	gun = WeaponModels.build_stack(stack,stack.id != "rifle_ak47")
	gun.name = "ReviewGun"
	add_child(gun)
	add_child(hands)
	add_child(player)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var points = []
	for label in anchors:
		var v: Vector3 = gun.get_node(label).position
		points.append([v.x,v.y,v.z])
	var l: Vector3 = gun.get_node("GripL").position
	var r: Vector3 = gun.get_node("GripR").position
	var long := l.distance_to(r)>0.12
	var motion = Candidate.new()
	motion.stack = stack
	motion.wdef = stack.def().weapon
	motion._pose_pos = motion.HIP_POS
	motion._start_inspect()
	var rest: Vector3 = motion.HIP_POS
	var home := Transform3D(Basis.IDENTITY,rest)
	gun.transform = home
	var fingers = null
	if stack.id == "rifle_m4_carbine":
		fingers = PlayerWeapons.M4Motion.FingerPose.new(PlayerWeapons.M4Motion.FingerProfile.POSES)
	var carry: Carry
	if Carry.PROFILE.has(stack.id):
		contacts = Contacts.new(stack, gun)
		carry = Carry.new(stack.id)
	hold_pose(l,r,long,fingers)
	var neutral := []
	for b in hands.rig.get_bone_count():
		neutral.append(hands.rig.get_bone_pose(b))
	await get_tree().process_frame
	send({"local":points,"hip":[rest.x,rest.y,rest.z],"fov":cam.fov,"bones":hands.rig.get_bone_count()})
	var last = Time.get_ticks_msec()
	while Time.get_ticks_msec()-last < 90000:
		var path := folder+"/request.json"
		if not FileAccess.file_exists(path):
			await get_tree().process_frame
			continue
		var msg := JSON.new()
		if msg.parse(FileAccess.get_file_as_string(path))!=OK or DirAccess.remove_absolute(path)!=OK:
			await get_tree().process_frame
			continue
		last = Time.get_ticks_msec()
		var req = msg.data
		if req.mode == "exit":
			break
		if req.mode == "export":
			export_motion(req)
			continue
		if req.mode == "cancel":
			player.seek(req.t,true)
			hold_pose(l,r,long,fingers)
			player.stop()
			gun.transform = home
			hold_pose(l,r,long,fingers)
			var errors := []
			for b in hands.rig.get_bone_count():
				if not hands.rig.get_bone_pose(b).is_equal_approx(neutral[b]):
					errors.append(hands.rig.get_bone_name(b))
			send({"time":req.t,"unrestored":errors})
			player.play("review")
			continue
		if req.mode == "stride":
			gun.transform = carry.run(req.phase)
		elif req.mode == "source":
			motion.state_t = req.t
			var offset = motion._state_pose()
			motion._step_springs(rest+offset[0],offset[1],1.0/30)
			gun.transform = Transform3D(Basis.from_euler(motion._pose_rot+motion._spr_rot),motion._pose_pos+motion._spr_pos)
		elif req.mode == "play":
			player.seek(req.t,true)
		else:
			gun.transform = Transform3D(Basis(Quaternion(req.q[0],req.q[1],req.q[2],req.q[3]).normalized()),vector(req.p))
		hold_pose(l,r,long,fingers)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image = get_viewport().get_texture().get_image()
		assert(image.save_png(folder+"/"+req.file+".png")==OK)
		var uv = []
		var drift = []
		var joints = []
		for label in anchors:
			var world: Vector3 = gun.get_node(label).global_position
			assert(not cam.is_position_behind(world))
			var p = cam.unproject_position(world)/get_viewport().get_visible_rect().size
			uv.append([p.x,p.y])
		var targets = [l+(Vector3(-0.045,-0.045,0.06) if long else Vector3(-0.045,-0.005,0.07)),r+Vector3(0.043,0.01,0.068)]
		if contacts:
			targets = [contacts.left.origin, contacts.right.origin]
		for side in 2:
			for k in [2,4]:
				var bone = hands._chains[side][k]
				var joint: Vector3 = hands.rig.global_transform * hands.rig.get_bone_global_pose(bone).origin
				joints.append([joint.x,joint.y,joint.z])
				if k==4:
					drift.append((gun.global_transform.affine_inverse()*joint).distance_to(targets[side]))
		send({"uv":uv,"drift":drift,"joints":joints,"fingers":Fingers.record(hands,gun)})
	motion.free()
	get_tree().quit()

