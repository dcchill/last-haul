extends SceneTree
## Rebuild only the isolated bunker: godot --headless --path . --script res://tools/bunker/build.gd

func _initialize() -> void:
	await process_frame
	var builder = load("res://tools/bunker/greybox.gd").new()
	var bunker: Node3D = builder.build()
	if not "--greybox" in OS.get_cmdline_user_args():
		load("res://tools/bunker/art.gd").new().apply(bunker, "--benchmark" in OS.get_cmdline_user_args())
		if not "--benchmark" in OS.get_cmdline_user_args():
			load("res://tools/bunker/masonry.gd").new().dress(bunker)
	if not builder.errors.is_empty():
		for error in builder.errors:
			printerr(error)
		bunker.free()
		quit(1)
		return
	_own(bunker, bunker)
	var scene := PackedScene.new()
	var result := scene.pack(bunker)
	if result == OK:
		DirAccess.make_dir_recursive_absolute("res://scenes/maps/bunker")
		result = ResourceSaver.save(scene, "res://scenes/maps/bunker/bunker_greybox.tscn")
	print("Bunker build: ", error_string(result), "; rooms=", builder.room_count)
	bunker.free()
	quit(0 if result == OK else 1)

func _own(node: Node, root_node: Node) -> void:
	for child in node.get_children():
		child.owner = root_node
		_own(child, root_node)
