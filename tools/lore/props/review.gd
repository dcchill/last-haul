extends SceneTree
## Resource checks run headless. A renderer also produces an approach and
## a close visual review for every assembly in a dedicated studio viewport.
const Props := preload("res://scripts/lore/evidence_props.gd")
const OUTPUT := "res://.tmp/lore_props/"
const CELL := Vector2i(800, 640)
var view: SubViewport
var camera: Camera3D
var errors := 0


func _initialize() -> void:
	_review.call_deferred()


func _review() -> void:
	var graphical := DisplayServer.get_name() != "headless"
	if graphical:
		_studio()
	var groups := {}
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/lore/evidence.json"))
	for row in rows:
		if not groups.has(row.zone):
			groups[row.zone] = {}
		if not groups[row.zone].has(row.site):
			groups[row.zone][row.site] = []
		groups[row.zone][row.site].append(row)
	var checked := 0
	for zone in groups:
		var sheet := Image.create(CELL.x * 2, CELL.y * groups[zone].size(), false, Image.FORMAT_RGB8)
		var y := 0
		for site in groups[zone]:
			var art := Props.build(site, groups[zone][site])
			if not _valid(art, groups[zone][site]):
				printerr("Invalid art: ", site)
				errors += 1
			elif graphical:
				view.add_child(art)
				var extent: Vector3 = art.get_meta("size")
				var target: Vector3 = art.get_meta("focus")
				await _shot(sheet, Vector2i(0, y), Vector3(.84, 1.59, 1.85),
					Vector3.UP * extent.y * .54, 51)
				await _shot(sheet, Vector2i(CELL.x, y), Vector3(-.2, 1.55, .95), target, 53)
				y += CELL.y
			checked += 1
			art.free()
		if graphical and sheet.save_jpg(OUTPUT + zone + ".jpg", .94) != OK:
			errors += 1
	print("Evidence assemblies checked ", checked, ", errors ", errors)
	quit(int(errors > 0))


func _valid(art: Node3D, rows: Array) -> bool:
	if art.get_child_count() != 1:
		return false
	var display := art.get_child(0) as MeshInstance3D
	var bounds := display.get_aabb()
	var mesh := display.mesh as ArrayMesh
	var mat := display.material_override as ShaderMaterial
	if mesh.get_surface_count() != 1 or mat.shader != Props.FINISH:
		return false
	if not bounds.has_point(art.get_meta("speaker")) or not bounds.has_point(art.get_meta("focus")):
		return false
	if bounds.size.x > 1.201 or bounds.size.z > .651 or absf(bounds.position.y) > .001:
		return false
	for key in ["grain", "patina", "artwork"]:
		if not mat.get_shader_parameter(key) is Texture2D:
			return false
	for row in rows:
		if row.kind == "document" and not row.id in mesh.get_meta("documents"):
			return false
	var arrays := mesh.surface_get_arrays(0)
	for point in arrays[Mesh.ARRAY_TEX_UV]:
		if not Rect2(Vector2.ZERO, Vector2.ONE).has_point(point):
			return false
	print(mesh.resource_name, " triangles ", int(arrays[Mesh.ARRAY_INDEX].size() / 3),
		" bounds ", bounds.size, " speaker ", art.get_meta("speaker"))
	return true


func _studio() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	view = SubViewport.new()
	view.own_world_3d = true
	view.size = CELL
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	root.add_child(view)
	camera = Camera3D.new()
	view.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#384041")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d8e0df")
	env.ambient_light_energy = .86
	camera.environment = env
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -39, 0)
	light.light_color = Color("#ffebd2")
	light.light_energy = 1.32
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 8
	view.add_child(light)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	floor_mesh.scale = Vector3(100, 1, 100)
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color("#50575a")
	floor_mesh.material_override = floor_material
	view.add_child(floor_mesh)


func _shot(sheet: Image, offset: Vector2i, eye: Vector3, target: Vector3, fov: float) -> void:
	camera.fov = fov
	camera.look_at_from_position(eye, target)
	for i in 4:
		await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(image, Rect2i(Vector2i.ZERO, CELL), offset)
