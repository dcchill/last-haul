extends SceneTree
## Convert evaluated Blender samples into one private AnimationLibrary per assembly.
## godot --headless --script res://tools/local_animation/pack_reloads.gd -- FITS BAKES OUTPUT


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3 or DirAccess.dir_exists_absolute(args[2]):
		push_error("Expected fits, bakes and a fresh output folder")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(args[2])
	var total := 0
	for id in DirAccess.get_directories_at(args[1]):
		var file := args[0].path_join(id).path_join("rig.json")
		if not FileAccess.file_exists(file):
			continue
		var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
		var library := AnimationLibrary.new()
		var takes := ["empty"] if spec.gun.reload_style == "rocket" else ["empty", "tactical"]
		for take in takes:
			var path := args[1].path_join(id).path_join(take + ".json")
			var bake = JSON.parse_string(FileAccess.get_file_as_string(path))
			if not bake or bake.id != id or bake.fps != 60 or bake.frames.size() < 2:
				push_error("Invalid take " + path)
				quit(1)
				return
			var clip := _convert(spec, bake)
			if not clip or library.add_animation(take, clip) != OK:
				quit(1)
				return
			total += 1
		var top := args[1].path_join(id).path_join("top.glb")
		if id == "smg_vektor_m45" and FileAccess.file_exists(top):
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			if doc.append_from_file(top, state) != OK:
				quit(1)
				return
			var root := doc.generate_scene(state)
			var meshes := root.find_children("*", "MeshInstance3D", true, false)
			if meshes.size() != 1:
				root.free()
				quit(1)
				return
			library.set_meta("upper", meshes[0].mesh)
			library.set_meta("mount", meshes[0].transform)
			root.free()
		library.set_meta("id", id)
		library.set_meta("support", _transform(spec.support))
		library.set_meta("firing", _transform(spec.firing))
		library.set_meta("seat", _transform(spec.Mag))
		library.set_meta("closed", _transform(spec.Action))
		library.set_meta("hip", _transform(spec.hip))
		library.set_meta("version", 1)
		if ResourceSaver.save(library, args[2].path_join(id + ".res"), ResourceSaver.FLAG_COMPRESS) != OK:
			quit(1)
			return
	print("PACKED ", total, " reloads")
	quit()


func _transform(row: Array) -> Transform3D:
	return Transform3D(
		Basis(Quaternion(row[4], row[5], row[6], row[3]).normalized()), Vector3(row[0], row[1], row[2])
	)


func _convert(spec: Dictionary, bake: Dictionary) -> Animation:
	var result := Animation.new()
	var count: int = bake.frames.size() - 1
	result.length = count / 60.0
	var names: Array = bake.tracks
	var channels := [".", "Mag", "Action", "ContactL", "ContactR"]
	for name in names.slice(4):
		if (
			name.begins_with("DEF-upper_arm")
			or name.begins_with("DEF-forearm")
			or name.begins_with("DEF-hand.")
			or name.begins_with("DEF-f_")
			or name.begins_with("DEF-thumb")
		):
			channels.append(name)
	if channels.size() != 45 or names.slice(0, 4) != [".", "Mag", "Action", "Trigger"]:
		push_error("Unexpected rig for " + spec.id)
		return null
	for name in channels:
		for kind in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
			var track := result.add_track(kind)
			result.track_set_path(track, NodePath(name))
			result.track_set_interpolation_loop_wrap(track, false)
	var camera := _transform(spec.camera)
	var correction := {}
	for side in ["L", "R"]:
		var hand := camera
		for part in [
			"upper_arm." + side,
			"upper_arm." + side + ".001",
			"forearm." + side,
			"forearm." + side + ".001",
			"hand." + side
		]:
			hand *= _transform(spec.poses.ready["DEF-" + part])
		var palm := _transform(spec.hip) * _transform(spec.support if side == "L" else spec.firing)
		correction[side] = Transform3D(hand.basis.inverse() * palm.basis, Vector3.ZERO)
	for i in count + 1:
		var stamp := i / 60.0
		if spec.gun.reload_style != "shell" and spec.id != "smg_vektor_m45" and i == roundi(count * .62):
			stamp = result.length * .62
		var frame: Array = bake.frames[i]
		var pose := {}
		for b in names.size():
			var row: Array = frame[b]
			if row.size() != 7 or absf(Quaternion(row[4], row[5], row[6], row[3]).length_squared() - 1) > .0001:
				return null
			var value := _transform(row)
			if not value.is_finite():
				return null
			pose[names[b]] = value
		for side in ["L", "R"]:
			var wrist := camera
			for part in [
				"upper_arm." + side,
				"upper_arm." + side + ".001",
				"forearm." + side,
				"forearm." + side + ".001",
				"hand." + side
			]:
				wrist *= pose["DEF-" + part]
			pose["Contact" + side] = pose["."].affine_inverse() * wrist * correction[side]
		for j in channels.size():
			var key: Transform3D = pose[channels[j]]
			# Only roots and contact frames translate. Keep the measured
			# local bind offsets for the rest of the arm and each digit.
			if i == 0 or j < 5 or spec.bones[channels[j]][0] == "":
				result.position_track_insert_key(2 * j, stamp, key.origin)
			elif key.origin.distance_to(result.track_get_key_value(2 * j, 0)) > .00001:
				push_error("Non-rigid chain " + channels[j])
				return null
			var turn := key.basis.get_rotation_quaternion()
			if j >= 5 and i > 0:
				var last: Quaternion = result.track_get_key_value(2 * j + 1, i - 1)
				if last.angle_to(turn) > PI / 2:
					push_error("Joint discontinuity on %s %s frame %d" % [spec.id, channels[j], i])
					return null
			result.rotation_track_insert_key(2 * j + 1, stamp, turn)
	return result
