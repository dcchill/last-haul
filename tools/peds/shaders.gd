extends SceneTree
const Runtime = preload("res://addons/peds/runtime.gd")
func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	var binder := Runtime.new()
	root.add_child(binder)
	var tested := 0
	for quality in [1,2]:
		binder.quality = quality
		for filename in Runtime.ALLOWED:
			var source := ShaderMaterial.new()
			source.shader = load(("res://addons/peds/" if filename=="standard.gdshader" else "res://shaders/")+filename)
			var result := binder.variant(source,0) as ShaderMaterial
			var names := result.shader.get_shader_uniform_list().map(func(field): return field.name)
			if not "ped_family" in names:
				printerr("INVALID ",filename," tier ",quality)
			else:
				tested += 1
		binder.rollback()
	print("PEDS shader variants ",tested," of ",Runtime.ALLOWED.size()*2)
	quit(0 if tested==Runtime.ALLOWED.size()*2 else 1)
