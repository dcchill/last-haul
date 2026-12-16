extends SceneTree

func _initialize():
	call_deferred("review")

func review():
	create_timer(90).timeout.connect(func(): quit(2))
	var args = OS.get_cmdline_user_args()
	var doc = GLTFDocument.new()
	var state = GLTFState.new()
	if doc.append_from_file(args[0] + ".glb", state) != OK:
		quit(3)
		return
	var model = doc.generate_scene(state)
	root.add_child(model)
	var player = model.find_children("*", "AnimationPlayer", true, false)[0]
	var rig = model.find_children("*", "Skeleton3D", true, false)[0]
	var clips = player.get_animation_list()
	print("Clips ", clips, " bones ", rig.get_bone_count())
	if clips.size() != 1 or clips[0] != args[0].get_file() or rig.get_bone_count() != 52:
		quit(4)
		return
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play(clips[0])
	var frames = int(args[2])
	if abs(player.current_animation_length - (frames-1)/24.0) > 0.002:
		quit(5)
		return
	var camera = Camera3D.new()
	root.add_child(camera)
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("b3bcc3")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("e9f2ff")
	camera.environment.ambient_light_energy = 0.85
	var sun = DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-35, -32, 0)
	sun.light_energy = 2.0
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.05
	camera.position = Vector3(0,0.94,3)
	if args[1] == "side":
		camera.position = Vector3(3 if args[3] == "Left" else -3,0.94,0)
		camera.look_at(Vector3(0,0.94,0))
	elif args[1] == "approach":
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 80
		camera.position = Vector3(0,1.6,2.4)
		camera.look_at(Vector3(0,1,0))
	elif args[1] == "near":
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 80
		camera.position = Vector3(0,1.6,1.25)
		camera.look_at(Vector3(0,1,0))
	var wrist = rig.find_bone(args[3]+"Hand")
	var track = []
	for i in frames:
		player.seek(i/24.0, true)
		await process_frame
		await RenderingServer.frame_post_draw
		var p = rig.get_bone_global_pose(wrist).origin
		track.append([p.x,p.y,p.z])
		var image = root.get_texture().get_image()
		if image.save_png(args[0]+"-"+args[1]+"/%04d.png" % i) != OK:
			quit(6)
			return
	var file = FileAccess.open(args[0]+"-"+args[1]+"/track.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(track))
	file.close()
	quit(0)
