extends SceneTree
## Run with -- <original body.glb> <original arms.glb>. See assets/survivor.
func _initialize() -> void:
	var inputs := OS.get_cmdline_user_args()
	if inputs.size() != 2:
		quit(1)
		return
	for i in 2:
		var source := GLTFDocument.new()
		var state := GLTFState.new()
		if source.append_from_file(inputs[i], state, 16) != OK:
			quit(1)
			return
		var original := source.generate_scene(state)
		var current := (load("res://assets/survivor/" + ["buzzcut.glb","hands/fists.glb"][i]) as PackedScene).instantiate()
		var bare := original.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var live := current.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var bind := bare.skin
		if bind.get_bind_count() != live.skin.get_bind_count() or bare.mesh.get_surface_count() != 1:
			quit(1)
			return
		for n in bind.get_bind_count():
			if bind.get_bind_name(n) != live.skin.get_bind_name(n) or not bind.get_bind_pose(n).is_equal_approx(live.skin.get_bind_pose(n)):
				printerr("Invalid bind ", n, " ", bind.get_bind_name(n), " ", live.skin.get_bind_name(n))
				quit(1)
				return
		var mesh := bare.mesh as ArrayMesh
		mesh.surface_set_material(0, null)
		var path := "res://assets/survivor/bare_%s.res" % ["body","arms"][i]
		print(path, " ", bind.get_bind_count(), " binds, ", mesh.surface_get_array_len(0), " vertices")
		if ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS) != OK:
			quit(1)
			return
		current.free()
		original.free()
	quit()
