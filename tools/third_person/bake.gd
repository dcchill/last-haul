extends SceneTree
## Convert baked local quaternions into a separate native library on the exact imported track root.
func _initialize() -> void:
	var model := (load("res://assets/survivor/anim/survivor_clips.glb") as PackedScene).instantiate()
	var source: AnimationPlayer = model.find_children("*","AnimationPlayer",true,false)[0]
	var path := String(source.get_animation("stand_walk").track_get_path(0).get_concatenated_names())
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://.animation-local/third-person-bake/tracks.json"))
	var lib := AnimationLibrary.new()
	for key in data:
		var clip: Dictionary = data[key]
		var anim := Animation.new()
		anim.length = clip.time.back()
		anim.loop_mode = Animation.LOOP_LINEAR if clip.loop else Animation.LOOP_NONE
		var hip := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(hip, NodePath(path + ":Hips"))
		for i in clip.time.size():
			var v: Array = clip.hips[i]
			anim.position_track_insert_key(hip,clip.time[i],Vector3(v[0],v[1],v[2]))
		for bone in clip.rotation:
			var track := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(track, NodePath(path + ":" + bone))
			for i in clip.time.size():
				var q: Array = clip.rotation[bone][i]
				anim.rotation_track_insert_key(track,clip.time[i],Quaternion(q[0],q[1],q[2],q[3]).normalized())
		lib.add_animation(key,anim)
	model.free()
	var output := "res://assets/survivor/anim/travel.res"
	var err := ResourceSaver.save(lib,output,ResourceSaver.FLAG_COMPRESS)
	if err == OK:
		# PlayerAnimator may already have preloaded the previous generation.
		var check := ResourceLoader.load(output, "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
		for name in data:
			if not check or not check.has_animation(name) or check.get_animation(name).get_track_count() != 23:
				push_error("Failed to read back " + name)
				quit(1)
				return
		print("BAKED ",check.get_animation_list()," on ",path)
	quit(err)
