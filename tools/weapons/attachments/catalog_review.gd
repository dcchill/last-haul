extends Node
func _ready():
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path():
		push_error("Supply an absolute capture directory")
		get_tree().quit(1)
		return
	var dir := args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	if args.has("--field"):
		await field(dir)
		return
	var mounted := args.has("--mounted")
	var suite = load("res://tests/test_attachments.gd").new()
	var hosts := {}
	var vp = SubViewport.new()
	vp.size = Vector2i(880,420) if mounted else Vector2i(560,384)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam = Camera3D.new()
	vp.add_child(cam)
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("80858a")
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color.WHITE
	cam.environment.ambient_light_energy = 0.65
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.001
	for a in [Vector3(-45,30,0),Vector3(-25,-130,0)]:
		var l = DirectionalLight3D.new()
		vp.add_child(l)
		l.rotation_degrees = a
		l.light_energy = 1.9
	var items = JSON.parse_string(FileAccess.get_file_as_string("res://data/attachments.json")).items
	var ids = items.keys()
	if not mounted:
		ids.append_array(["rifle_ak47","rifle_m4_carbine"])
	for id in ids:
		var m
		if mounted:
			for gun in suite.GUNS:
				var stack = suite._with(gun,id)
				if stack != null:
					var encoded = JSON.stringify(stack.to_dict())
					var restored = ItemStack.from_dict(JSON.parse_string(encoded))
					if restored == null or JSON.stringify(restored.to_dict()) != encoded:
						push_error("Round trip failed for " + id)
						get_tree().quit(1)
						return
					m = WeaponModels.build_stack(restored)
					hosts[id] = gun
					break
			if not m:
				push_error("Missing host for " + id)
				get_tree().quit(1)
				return
		elif items.has(id):
			m = ItemModels.build(id)
		else:
			var s = ItemStack.create(id)
			if id == "rifle_ak47":
				for k in items:
					if "zenit" in k:
						s.parts[items[k].part.slot] = ItemStack.create(k)
			m = WeaponModels.build_stack(s)
		vp.add_child(m)
		var box = AABB()
		for n in m.find_children("*","MeshInstance3D",true,false):
			if n.is_visible_in_tree():
				var b = n.global_transform * n.get_aabb()
				box = box.merge(b) if box.has_volume() else b
		cam.size = max(box.size.y*1.27,box.size.length()*0.8)
		cam.position = box.get_center()+Vector3(0.47,0.35,1.0)
		if mounted or not items.has(id):
			cam.position = box.get_center()+Vector3(1,0.29,0.35)
			cam.size = box.size.length() * (0.53 if mounted else 0.78)
		cam.look_at(box.get_center())
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(dir+"/"+id+".png")
		m.free()
	if mounted:
		var report := FileAccess.open(dir.path_join("hosts.json"),FileAccess.WRITE)
		report.store_string(JSON.stringify(hosts,"\t"))
	get_tree().quit()

func field(dir: String) -> void:
	var panel = Control.new()
	panel.size = Vector2(384,256)
	add_child(panel)
	var display = preload("res://scripts/field_os/preview.gd").new()
	panel.add_child(display)
	var items = JSON.parse_string(FileAccess.get_file_as_string("res://data/attachments.json")).items
	var total = 0
	for key in items:
		var data = items[key].part
		var colors = ["default"] + data.get("finishes",[])
		for color in colors:
			var stack = ItemStack.create(key)
			stack.finish = "" if color=="default" else color
			display.inspect(stack)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img = display.vp.get_texture().get_image()
			if img.get_used_rect().size.x < 5:
				push_error("Empty preview "+key+" "+color)
			img.save_png(dir+"/"+key+"_"+color+".png")
			total+=1
	print("FIELD ",total)
	get_tree().quit()
