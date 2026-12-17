extends SceneTree
# Isolated capture worker. Only the reference producer opens the motion library.
var folder
var rig
var camera
var profile
var player
var source
var names = []
var tree
var model
var skin_mesh
var rest_vertices
var triangles

func _initialize():
	call_deferred("start")

func load_glb(path):
	var doc = GLTFDocument.new()
	var state = GLTFState.new()
	assert(doc.append_from_file(path, state) == OK)
	return doc.generate_scene(state)

func vec(v):
	return [v.x, v.y, v.z]

func quat(q):
	return [q.x, q.y, q.z, q.w]

func send(value):
	var f = FileAccess.open(folder+"/tmp.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(value, "", true, true))
	f.close()
	DirAccess.rename_absolute(folder+"/tmp.json", folder+"/reply.json")

func start():
	folder = OS.get_cmdline_user_args()[0]
	profile = JSON.parse_string(FileAccess.get_file_as_string(folder+"/config.json"))
	model = load_glb(profile.model)
	root.add_child(model)
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	rig.reset_bone_poses()
	skin_mesh = model.find_children("*","MeshInstance3D",true,false)[0]
	var surface = skin_mesh.mesh.surface_get_arrays(0)
	rest_vertices = surface[Mesh.ARRAY_VERTEX]
	triangles = surface[Mesh.ARRAY_INDEX]
	var info = {}
	for side in profile.sides:
		for suffix in profile.chain:
			var n = side+suffix
			names.append(n)
			var i = rig.find_bone(n)
			assert(i >= 0)
			var p = rig.get_bone_parent(i)
			var base = rig.global_transform * rig.get_bone_global_rest(p)
			var rest = rig.get_bone_rest(i)
			info[n] = [rig.get_bone_name(p),vec(base.origin),quat(base.basis.get_rotation_quaternion()),vec(rest.origin),quat(rest.basis.get_rotation_quaternion())]
	camera = Camera3D.new()
	root.add_child(camera)
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("b3bcc3")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("e9f2ff")
	camera.environment.ambient_light_energy = 0.85
	var sun = DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-35,-32,0)
	sun.light_energy = 2.0
	send({"rig":info,"count":rig.get_bone_count(),"gpu":RenderingServer.get_video_adapter_name()})
	while true:
		if not FileAccess.file_exists(folder+"/request.json"):
			await process_frame
			continue
		var body = FileAccess.get_file_as_string(folder+"/request.json")
		var message = JSON.new()
		if body.is_empty() or message.parse(body) != OK:
			await process_frame
			continue
		var req = message.data
		if DirAccess.remove_absolute(folder+"/request.json") != OK:
			await process_frame
			continue
		if req.mode == "exit":
			quit()
			return
		if req.mode == "export":
			export_clip(req)
			continue
		if req.mode == "reference":
			if source == null:
				var lib = load_glb(profile.library)
				root.add_child(lib)
				lib.visible = false
				var src = lib.find_children("*","AnimationPlayer",true,false)[0]
				source = src.get_animation(profile.clip)
			assert(req.t <= source.length + 0.0001)
			for n in names:
				var found = false
				for j in source.get_track_count():
					if source.track_get_type(j) == Animation.TYPE_ROTATION_3D and source.track_get_path(j).get_subname(0) == n:
						rig.set_bone_pose_rotation(rig.find_bone(n), source.rotation_track_interpolate(j,req.t))
						found = true
				assert(found or "Hand" in n)
		elif req.mode == "play":
			player.seek(req.t,true)
		else:
			for n in names:
				var q = req.pose[n]
				rig.set_bone_pose_rotation(rig.find_bone(n),Quaternion(q[0],q[1],q[2],q[3]).normalized())
		var cam = profile.camera
		camera.fov = cam.fov
		camera.position = Vector3(0,cam.y,cam.z)
		camera.rotation = Vector3.ZERO
		if req.has("distance"):
			camera.fov = 80
			camera.position = Vector3(0,1.6,req.distance)
			camera.look_at(Vector3(0,1,0))
		var size = int(req.size)
		if root.size.x != size:
			root.size = Vector2i(size,size)
			await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var im = root.get_texture().get_image()
		assert(im.get_width() == size and im.get_height() == size)
		assert(im.save_png(folder+"/"+req.file+".png") == OK)
		var points = []
		for n in names:
			var tr = rig.global_transform * rig.get_bone_global_pose(rig.find_bone(n))
			for offset in profile.markers[n.trim_prefix(profile.sides[0]).trim_prefix(profile.sides[-1])]:
				var v = tr * Vector3(offset[0],offset[1],offset[2])
				var uv = camera.unproject_position(v)/size
				# Second synchronized view, looking along -X.
				var d = 2*(cam.z-v.x)*tan(deg_to_rad(cam.fov)*0.5)
				points.append([uv.x,uv.y,0.5-v.z/d,0.5-(v.y-cam.y)/d])
		var rotations = {}
		for n in names:
			rotations[n] = quat(rig.get_bone_pose_rotation(rig.find_bone(n)))
		if req.mode == "reference":
			rotations.clear()
		var geometry = {}
		if req.mode != "reference":
			geometry = check_surface()
		send({"points":points,"rotations":rotations,"geometry":geometry})

func check_surface():
	var baked = skin_mesh.bake_mesh_from_current_skeleton_pose()
	var vertices = baked.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(vertices.size() == rest_vertices.size())
	var bad = 0
	var tested = 0
	for i in range(0, triangles.size(), 3):
		var a = triangles[i]
		var b = triangles[i+1]
		var c = triangles[i+2]
		var area = (rest_vertices[b]-rest_vertices[a]).cross(rest_vertices[c]-rest_vertices[a]).length()
		if area < 0.000001:
			continue
		var ratio = (vertices[b]-vertices[a]).cross(vertices[c]-vertices[a]).length()/area
		tested += 1
		if not is_finite(ratio) or ratio < 0.1 or ratio > 4.0:
			bad += 1
	# Conservative deep penetration check for this profile's upright torso.
	var penetrations = []
	for n in names:
		var v = rig.global_transform * rig.get_bone_global_pose(rig.find_bone(n)).origin
		if v.y > 0.88 and v.y < 1.39 and Vector2(v.x/0.12,v.z/0.07).length() < 1:
			penetrations.append(n)
	return {"extreme_area":bad,"tested":tested,"inside_torso":penetrations}

func export_clip(req):
	var anim = Animation.new()
	anim.length = req.duration
	for n in names:
		var idx = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(idx,NodePath(str(model.get_path_to(rig))+":"+n))
		for key in req.keys:
			var q = key.pose[n]
			anim.rotation_track_insert_key(idx,key.t,Quaternion(q[0],q[1],q[2],q[3]).normalized())
	var path = folder+"/candidate.tres"
	assert(ResourceSaver.save(anim,path) == OK)
	var loaded = ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	assert(loaded.get_track_count() == names.size())
	if tree != null:
		tree.free()
		player.free()
	player = AnimationPlayer.new()
	model.add_child(player)
	var library = AnimationLibrary.new()
	library.add_animation("candidate",loaded)
	var neutral = loaded.duplicate(true)
	for j in names.size():
		for k in neutral.track_get_key_count(j):
			neutral.track_set_key_value(j,k,rig.get_bone_rest(rig.find_bone(names[j])).basis.get_rotation_quaternion())
	library.add_animation("neutral",neutral)
	player.add_animation_library("",library)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("candidate")
	tree = AnimationTree.new()
	model.add_child(tree)
	tree.anim_player = tree.get_path_to(player)
	var blend = AnimationNodeBlendTree.new()
	for node in ["a","b"]:
		var clip = AnimationNodeAnimation.new()
		clip.animation = "candidate" if node == "a" else "neutral"
		blend.add_node(node,clip)
	blend.add_node("mix",AnimationNodeBlend2.new())
	blend.connect_node("mix",0,"a")
	blend.connect_node("mix",1,"b")
	blend.connect_node("output",0,"mix")
	tree.tree_root = blend
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.active = true
	tree.set("parameters/mix/blend_amount",0.5)
	tree.advance(0)
	tree.advance(req.duration*0.5)
	for j in names.size():
		var idx = rig.find_bone(names[j])
		var a = loaded.rotation_track_interpolate(j,req.duration*0.5)
		var b = neutral.rotation_track_interpolate(j,req.duration*0.5)
		var actual = rig.get_bone_pose_rotation(idx).normalized()
		var expected = a.slerp(b,0.5).normalized()
		assert(min((actual-expected).length(),(actual+expected).length()) < 0.001)
	tree.active = false
	player.play("candidate")
	send({"length":loaded.length,"tracks":loaded.get_track_count(),"tree":true})



