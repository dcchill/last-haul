extends SceneTree
## Convert sampled joints to the existing survivor arm and body solvers.
const Pose := preload("res://scripts/player/hand_pose.gd")
const Chains := preload("res://scripts/player/grip_chains.gd")
const FOLDER := "res://.animation-local/fps-ar15/"
const SOURCE := FOLDER + "import/"
const PARTS := ["Motion", "Mag", "Action", "Bolt", "Trigger", "Cover", "Round"]

func _initialize() -> void:
	var info := ConfigFile.new()
	if info.load(SOURCE + "assembly.glb.import") != OK:
		quit(1)
		return
	var path := SOURCE + str(info.get_value("remap", "path")).trim_prefix("res://")
	PortableCompressedTexture2D.set_keep_all_compressed_buffers(true)
	var scene := load(path) as PackedScene
	if not scene or not ResourceLoader.get_dependencies(path).is_empty():
		push_error("Expected a self-contained imported weapon")
		quit(1)
		return
	var scene_root := scene.instantiate()
	var gun := scene_root.get_node("FourSix") as Node3D
	scene_root.remove_child(gun)
	scene_root.free()
	# The red dot is offset from the bore. The player rolls the rifle to
	# bring the glass upright and uses the game's projected reticle.
	var points := {
		"GripL": Vector3(0,0.002,-0.168),
		"GripR": Vector3(0,-0.105,0.087),
		"Muzzle": Vector3(0,0,-0.397),
		"Sight": Vector3(.0481,.0506,-.0164),
	}
	for key in points:
		var marker := Marker3D.new()
		marker.name = key
		marker.position = points[key]
		gun.add_child(marker)
		marker.owner = gun
	gun.set_meta("sight_kind", "dot")
	# Godot embeds a second copy of the same ORM for occlusion. Reunite
	# the three channels before saving the portable scene.
	for node in gun.find_children("*","",true,false):
		node.owner = gun
		if node is MeshInstance3D:
			var mat := node.mesh.surface_get_material(0) as StandardMaterial3D
			if mat.ao_enabled:
				mat.ao_texture = mat.roughness_texture
	var model := PackedScene.new()
	var packed := model.pack(gun)
	gun.free()
	if packed != OK:
		quit(1)
		return
	var counts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE + "frames.json"))
	var raw := FileAccess.open(SOURCE + "poses.bin", FileAccess.READ)
	var rig := (load("res://assets/survivor/hands/fists.glb") as PackedScene).instantiate()
	var skeleton: Skeleton3D = rig.get_node("Hands/Skeleton3D")
	var rest: Array[Quaternion] = []
	for side in ["L", "R"]:
		for name in Pose.DIGITS:
			for j in 3:
				var bone := skeleton.find_bone("DEF-%s.0%d.%s" % [name, j+1, side])
				assert(bone >= 0)
				rest.append(skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())
	rig.free()
	var library := AnimationLibrary.new()
	for clip in counts:
		var frames := int(counts[clip])
		var anim := Animation.new()
		anim.length = maxf(1.0,frames-1.0)/60.0
		anim.step = 1.0/60.0
		for name in PARTS + ["Left", "Right"]:
			anim.track_set_path(anim.add_track(Animation.TYPE_POSITION_3D), name)
			anim.track_set_path(anim.add_track(Animation.TYPE_ROTATION_3D), name)
		for kind in ["View", "Body"]:
			for i in 30:
				anim.track_set_path(anim.add_track(Animation.TYPE_ROTATION_3D), kind + str(i))
		for index in frames:
			var t := index/60.0
			for j in PARTS.size():
				var p := _point(raw)
				var q := Quaternion(raw.get_float(),raw.get_float(),raw.get_float(),raw.get_float()).normalized()
				anim.position_track_insert_key(j*2,t,p)
				anim.rotation_track_insert_key(j*2+1,t,q)
			for side in 2:
				var pose := _hand(raw, side, rest)
				anim.position_track_insert_key(14+2*side,t,pose.wrist.origin)
				anim.rotation_track_insert_key(15+2*side,t,pose.wrist.basis.get_rotation_quaternion())
				for j in 15:
					anim.rotation_track_insert_key(18+side*15+j,t,pose.fingers[j])
					anim.rotation_track_insert_key(48+side*15+j,t,pose.body_fingers[j])
		library.add_animation(clip, anim)
		print(clip, " ", frames)
	assert(raw.get_position() == raw.get_length())
	var err := ResourceSaver.save(library,FOLDER + "motion.res",ResourceSaver.FLAG_COMPRESS)
	if err == OK:
		err = ResourceSaver.save(model,FOLDER + "rifle.scn")
	quit(err)

func _point(raw: FileAccess) -> Vector3:
	return Vector3(raw.get_float(),raw.get_float(),raw.get_float())

func _hand(raw: FileAccess, side: int, rest: Array[Quaternion]) -> Pose:
	var hand := Pose.new()
	var wrist := _point(raw)
	var joints := PackedVector3Array()
	for i in 20:
		joints.append(_point(raw))
	var y := (joints[8] - wrist).normalized()
	var x := (joints[4] - joints[16]).slide(y).normalized()
	var palm := Basis(x,y,x.cross(y))
	# Register the knuckles on the actual contact. The survivor has longer
	# palms than the supplied gloves. Keep the source wrist twist.
	var error := Vector3.ZERO
	for i in range(1,5):
		error += joints[i*4] - (wrist + palm * Chains.SIDES[side][i][0])
	hand.wrist = Transform3D(palm, wrist + error * .25)
	for digit in 5:
		var chain: Array = Chains.SIDES[side][digit]
		var parent: Quaternion = palm.get_rotation_quaternion() * chain[1]
		var point: Vector3 = hand.wrist * chain[0]
		for j in 3:
			var i := digit*4+j
			var q := rest[side*15+digit*3+j]
			var link: Vector3 = chain[3+j*3]
			var target := (joints[i+1]-joints[i]).normalized() * link.length()
			var aim := target.lerp(joints[i+1]-point,.36)
			var swing := Quaternion(link.normalized(), ((parent*q).inverse()*aim).normalized())
			q = (q*swing).normalized()
			hand.fingers.append(q)
			parent = (parent*q).normalized()
			point += parent * link
	hand.body_correction.origin.y = .009 if side == 0 else .012
	hand.retarget(side)
	return hand
