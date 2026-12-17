extends SceneTree
# Run from the game project. Attach only to this process's hidden animator.
const Animator = preload("res://scripts/player/player_animator.gd")

func _initialize():
	call_deferred("test")

func test():
	create_timer(15).timeout.connect(func(): quit(2))
	var folder = OS.get_cmdline_user_args()[0]
	var clip = ResourceLoader.load(folder+"/candidate.tres").duplicate(true)
	var node = Animator.new()

	for j in range(clip.get_track_count()-1,-1,-1):
		var bone = clip.track_get_path(j).get_subname(0)
		if node._skel.find_bone(bone) == -1:
			clip.remove_track(j)
		else:
			clip.track_set_path(j,NodePath(node._track_root()+":"+bone))
	assert(clip.get_track_count() == 6)
	var library = AnimationLibrary.new()
	assert(library.add_animation("arms",clip) == OK)
	assert(node._player.add_animation_library("review",library) == OK)
	root.add_child(node)
	await process_frame
	var ticks = ceili(clip.length*60)
	var peak = 0.0
	var worst = 0.0
	var prior = []
	for i in range(-24,ticks+26):
		node.velocity = Vector2(0,0.95)
		node.moving = 1
		node.action = "review/arms" if i>=0 and i<=ticks else ""
		node.action_time = clampf(i/60.0,0,clip.length)
		if i==0 or i==ticks+1:
			node.ease_from_here(0.2)
		node.sample(1.0/60)
		assert(node.hip.is_finite())
		for j in clip.get_track_count():
			var bone = clip.track_get_path(j).get_subname(0)
			var idx = Animator.BONES.find(String(bone))
			assert(idx >= 0 and node.turn[idx].is_finite())
			if prior.size():
				peak = max(peak,prior[idx].angle_to(node.turn[idx]))
			if node.action != "":
				var measured = node._skel.get_bone_pose_rotation(node._skel.find_bone(bone)).normalized()
				var expected = clip.rotation_track_interpolate(j,node.action_time).normalized()
				worst = max(worst,min((measured-expected).length(),(measured+expected).length()))
		prior = node.turn.duplicate()
	assert(worst<0.001 and peak<0.4)
	var f = FileAccess.open(folder+"/runtime.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"tracks":6,"max_quaternion_chord":worst,"max_step_rad":peak,"ticks":ticks+50}))
	f.close()
	quit()

