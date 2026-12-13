extends Node
## Development only: renders in-game weapon builds side-on, one per row, through WeaponModels.
##   godot --path . --position -4000,-4000 res://tools/weapons/attachments/review_builds.tscn -- out.png "gun:part,part;gun:part" [yaw] [fit] [clay]
## Part ids are given without the "part_" prefix. Fitting follows the normal rules, in order.

const CELL := Vector2i(640, 300)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var builds := Array(args[1].split(";"))
	var yaw := float(args[2]) if args.size() > 2 else 90.0
	var cols := 2 if builds.size() > 3 else 1
	var rows := int(ceil(float(builds.size()) / cols))
	var sheet := Image.create(CELL.x * cols, CELL.y * rows, false, Image.FORMAT_RGBA8)
	for i in builds.size():
		var image: Image = await _render(String(builds[i]), yaw)
		image.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, CELL), Vector2i(i % cols, i / cols) * CELL)
	sheet.save_png(args[0])
	get_tree().quit()

func _render(spec: String, yaw: float) -> Image:
	var gun := spec.get_slice(":", 0)
	var s := ItemStack.create(gun)
	var g := InvGrid.new(30, 30)
	var wanted := spec.get_slice(":", 1) if ":" in spec else ""
	for id in wanted.split(",", false):
		if id.begins_with("-"):
			WeaponParts.remove(s, id.substr(1), [g])
			continue
		var part := ItemStack.create("part_" + id)
		g.add_auto(part)
		var why := WeaponParts.fit(s, part, [g])
		if why != "":
			printerr("%s: %s: %s" % [gun, id, why])
	var vp := SubViewport.new()
	vp.size = CELL
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.32, 0.34, 0.36)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.82)
	var we := WorldEnvironment.new()
	we.environment = e
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 1.2
	cam.position = Vector3(0, 0, 3)
	vp.add_child(cam)
	for l in [[Vector3(-45, -35, 0), 1.8], [Vector3(-10, 60, 0), 0.7]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = l[0]
		light.light_energy = l[1]
		vp.add_child(light)
	var model := WeaponModels.build_stack(s)
	var holder := Node3D.new()
	holder.rotation_degrees = Vector3(0, yaw, 0)
	vp.add_child(holder)
	holder.add_child(model)
	model.position.z = 0.14
	if OS.get_cmdline_user_args().has("clay"):
		var clay := StandardMaterial3D.new()
		clay.albedo_color = Color(0.59, 0.56, 0.52)
		clay.roughness = 0.55
		for instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			instance.material_override = clay
	if OS.get_cmdline_user_args().has("fit"):
		var bounds := AABB()
		for instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if instance.is_visible_in_tree():
				var box := instance.global_transform * instance.get_aabb()
				bounds = bounds.merge(box) if bounds.has_volume() else box
		if bounds.has_volume():
			cam.position = bounds.get_center() + Vector3.BACK * 3.0
			cam.size = maxf(bounds.size.x, bounds.size.y * CELL.x / CELL.y) * 1.22
	var label := Label.new()
	label.text = spec.replace(",", "  ")
	label.add_theme_font_size_override("font_size", 12)
	vp.add_child(label)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := vp.get_texture().get_image()
	vp.queue_free()
	return out
