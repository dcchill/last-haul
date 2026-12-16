extends SceneTree

func _initialize() -> void:
	var scene := load("res://model.glb") as PackedScene
	var model := scene.instantiate()
	var report := {"meshes":model.find_children("*","MeshInstance3D",true,false).size()}
	model.free()
	for key in OS.get_cmdline_user_args():
		var texture := load("res://%s.png" % key) as Texture2D
		if texture == null or not texture.get_image().has_mipmaps():
			push_error("Missing imported texture or mip chain "+key)
			quit(1)
			return
		report[key] = {"width":texture.get_width(),"height":texture.get_height(),
			"format":texture.get_image().get_format(),"compressed":texture.get_image().is_compressed()}
	FileAccess.open("res://checked.json",FileAccess.WRITE).store_string(JSON.stringify(report))
	quit(0 if report.meshes else 1)
