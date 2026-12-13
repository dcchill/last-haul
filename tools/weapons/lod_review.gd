extends Node3D
## Compare imported LODs against the same projected model at full detail.
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not args[0].is_absolute_path():
		get_tree().quit(1)
		return
	get_window().position = Vector2i(-5000,-5000)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.size = Vector2i(1920,1080)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 60
	cam.environment = Environment.new()
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_energy = 0.8
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50,-35,0)
	vp.add_child(sun)
	for i in range(1,args.size()):
		var id := args[i]
		if not id.is_valid_filename() or not ItemDB.has(id):
			get_tree().quit(1)
			return
		var definition := ItemDB.get_def(id)
		if not definition.has("weapon") and not definition.has("part"):
			get_tree().quit(1)
			return
		var out := args[0].path_join(id)
		if DirAccess.make_dir_recursive_absolute(out) != OK:
			get_tree().quit(1)
			return
		var model := ItemModels.build(id) if definition.has("part") else WeaponModels.build_stack(ItemStack.create(id))
		vp.add_child(model)
		var bounds := AABB()
		for m in model.find_children("*","MeshInstance3D",true,false):
			if m.is_visible_in_tree():
				bounds = bounds.merge(m.global_transform * m.get_aabb())
		var center := bounds.get_center()
		var data := FileAccess.open(out.path_join("samples.csv"),FileAccess.WRITE)
		data.store_line("frame,metres,threshold,primitives")
		var threshold := vp.mesh_lod_threshold
		for frame in 61:
			var distance := maxf(0.12,bounds.size.length()*0.65) * pow(32.0, frame/60.0)
			cam.position = center + Vector3(-1,0.22,0.3).normalized()*distance
			cam.look_at(center)
			var sample := frame % 10 == 0
			for limit in ([threshold,0.0] if sample else [threshold]):
				vp.mesh_lod_threshold = limit
				await RenderingServer.frame_post_draw
				if sample:
					await RenderingServer.frame_post_draw
					var path := out.path_join("%02d_%s.png" % [frame, "full" if limit == 0.0 else "auto"])
					if vp.get_texture().get_image().save_png(path) != OK:
						get_tree().quit(1)
						return
				var count := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
				data.store_line("%d,%.4f,%.3f,%d" % [frame,distance,limit,count])
		data.close()
		vp.mesh_lod_threshold = threshold
		model.free()
	get_tree().quit()
