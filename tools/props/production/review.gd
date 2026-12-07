extends Node
## Run with -- <report_directory> [family_id...] or -- <report_directory> references.
## A headless run measures imported assets and exercises real physics shapes.
## Append 'variants' before optional family IDs to check the existing scene options.

const CONFIG := "res://tools/props/production/"
const PREFABS := "res://scenes/props/production/"
const SIZE := Vector2i(1400, 840)

var _out: String
var _renders: bool
var _errors: Array[String] = []
var _budgets: Dictionary

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Prop production review requires an output directory.")
		get_tree().quit(2)
		return
	_out = args[0]
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		push_error("Cannot create report directory " + _out)
		get_tree().quit(2)
		return
	var references := args.size() > 1 and args[1] == "references"
	var check_variants := args.size() > 1 and args[1] == "variants"
	_renders = not check_variants and DisplayServer.get_name() != "headless"
	Profile.save_path = "user://prop_production_review_profile.json"
	if _renders:
		get_window().size = SIZE
		RealismStudio.clean_screen()
	_budgets = _read("art_profile.json").budget
	var records := {}
	var requested := args.slice(2 if check_variants else 1)
	var entries := _read("references.json" if references else "pilot.json")
	for id: String in entries:
		if not references and not requested.is_empty() and not id in requested:
			continue
		var spec: Dictionary = entries[id]
		if check_variants:
			await _review_variants(id, spec, records)
			continue
		var result := await _review(id, spec, references)
		records[id] = result
		for issue: String in result.critical:
			_errors.append(id + " " + issue)
	var filename := "metrics.json"
	if references:
		filename = "references.json"
	elif check_variants:
		filename = "variants.json"
	var report := FileAccess.open(_out.path_join(filename), FileAccess.WRITE)
	if report == null or records.is_empty():
		push_error("Could not write review report or no families matched.")
		get_tree().quit(2)
		return
	report.store_string(JSON.stringify(records, "\t", true, true) + "\n")
	for issue in _errors:
		push_error(issue)
	print("Prop review checked %d entries, %d critical issues" % [records.size(), _errors.size()])
	get_tree().quit(0 if _errors.is_empty() else 1)

func _read(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(CONFIG + file))

func _review_variants(id: String, spec: Dictionary, records: Dictionary) -> void:
	var matches := {}
	for key: String in spec.variants:
		var result := await _review(id, spec, false, key)
		if result.has("appearance_signature"):
			var signature: String = result.appearance_signature
			if matches.has(signature):
				result.critical.append("Same geometry and materials as " + matches[signature] + ".")
			else:
				matches[signature] = key
		records[key] = result
		for issue: String in result.critical:
			_errors.append("%s %s: %s" % [id, key, issue])

func _review(id: String, spec: Dictionary, reference_only: bool, variant := "") -> Dictionary:
	var stage := Node3D.new()
	add_child(stage)
	var target: Node3D
	var key: String = spec.key if variant.is_empty() else variant
	if reference_only:
		target = _instance(stage, spec.source, key)
	else:
		var prefab := load(PREFABS + spec.key + ".tscn") as PackedScene
		if prefab == null:
			stage.queue_free()
			return {"critical": ["missing prefab " + spec.key]}
		target = prefab.instantiate()
		if not variant.is_empty():
			if not variant in target.variations:
				target.free()
				stage.queue_free()
				return {"catalog_id": id, "critical": ["Variant is missing from the prefab."]}
			target.asset_key = variant
		stage.add_child(target)
	var measured := _mesh_metrics(target)
	if not variant.is_empty():
		measured["catalog_id"] = id
		measured["appearance_signature"] = _appearance_signature(target)
	var bounds: AABB = measured.bounds
	measured.erase("bounds")
	var critical: Array[String] = []
	var observations: Array[String] = []
	if measured.triangles == 0 or not bounds.has_volume():
		critical.append("Missing renderable geometry.")
	if not bounds.position.is_finite() or not bounds.size.is_finite():
		critical.append("Non-finite mesh bounds.")
	var wanted_boxes := 0
	if spec.source == "kit":
		var entry := KitLib.entry(key)
		wanted_boxes = entry.boxes.size()
		if measured.triangles != int(entry.tris):
			var issues := observations if reference_only else critical
			issues.append("Imported triangle count differs from kit record.")
		if measured.surfaces_without_uv > 0 or measured.surfaces_without_tangents > 0:
			critical.append("Kit surface missing UVs or tangents.")
		if absf(bounds.position.y - float(entry.min[1])) > 0.005:
			critical.append("Imported pivot height differs from Blender record.")
	else:
		var original := Props.entry(key)
		wanted_boxes = original.cols.size()
		if Props.unknown.has(key):
			critical.append("Unknown prop key.")
		elif not original.mesh.get_aabb().is_equal_approx(bounds):
			critical.append("Reused prop footprint differs from the existing asset.")
		if measured.surfaces_without_uv > 0:
			observations.append("Uses existing world-mapped surfaces.")
	if not reference_only:
		var budget: Dictionary = _budgets[spec["class"]]
		if measured.triangles > budget.triangles:
			critical.append("%d triangles exceeds the %d limit." % [measured.triangles, budget.triangles])
		if measured.materials.size() > budget.slots:
			critical.append("%d materials exceeds the %d limit." % [measured.materials.size(), budget.slots])
	var collision := target.find_children("*", "CollisionShape3D", true, false)
	if collision.size() != wanted_boxes:
		critical.append("Scene collision differs from registry.")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := stage.get_world_3d().direct_space_state
	var hit_boxes := 0
	for shape: CollisionShape3D in collision:
		var box := shape.shape as BoxShape3D
		if box != null and not shape.disabled and box.size[box.size.min_axis_index()] > 0.0:
			var query := PhysicsPointQueryParameters3D.new()
			query.position = shape.global_position
			for hit: Dictionary in space.intersect_point(query):
				var body := hit.collider as CollisionObject3D
				if body == shape.get_parent() and body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) == shape:
					hit_boxes += 1
					break
	if hit_boxes != wanted_boxes:
		critical.append("Physics query could not find the declared collision.")
	measured["collision_boxes"] = collision.size()
	measured["collision_boxes_hit"] = hit_boxes
	measured["bounds_m"] = {"min": _array(bounds.position), "max": _array(bounds.end)}
	measured["critical"] = critical
	measured["observations"] = observations
	measured["visual_approval"] = "pending"
	measured["captures"] = {}
	if _renders and critical.is_empty():
		await _captures(stage, target, bounds, id, spec, reference_only, measured)
	stage.queue_free()
	await get_tree().process_frame
	return measured

func _instance(parent: Node3D, source: String, key: String) -> Node3D:
	if source == "kit":
		var kit := KitLib.instance(key, {"wear": "aged"})
		parent.add_child(kit)
		return kit
	var prop := Props.place(parent, key, Vector3.ZERO)
	PbrRemat.apply(prop, "aged")
	return prop

func _array(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

func _appearance_signature(root: Node3D) -> String:
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	for instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := instance.mesh
		if mesh == null:
			continue
		digest.update(var_to_bytes(root.global_transform.affine_inverse() * instance.global_transform))
		for index in mesh.get_surface_count():
			digest.update(var_to_bytes(mesh.surface_get_arrays(index)))
			var mat := instance.get_active_material(index)
			if mat != null:
				digest.update(var_to_bytes(String(mat.resource_name)))
	return digest.finish().hex_encode()

func _mesh_metrics(root: Node3D) -> Dictionary:
	var bounds := AABB()
	var materials := {}
	var textures := {}
	var triangles := 0
	var surfaces := 0
	var missing_uv := 0
	var missing_tangent := 0
	var lod_surfaces := 0
	for instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := instance.mesh
		if mesh == null:
			continue
		var transformed := root.global_transform.affine_inverse() * instance.global_transform * mesh.get_aabb()
		bounds = transformed if surfaces == 0 else bounds.merge(transformed)
		for index in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(index)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices = arrays[Mesh.ARRAY_INDEX]
			triangles += int((vertices.size() if indices == null else indices.size()) / 3.0)
			surfaces += 1
			missing_uv += 1 if arrays[Mesh.ARRAY_TEX_UV] == null else 0
			missing_tangent += 1 if arrays[Mesh.ARRAY_TANGENT] == null else 0
			if not (RenderingServer.mesh_get_surface(mesh.get_rid(), index).get("lods", []) as Array).is_empty():
				lod_surfaces += 1
			var mat := instance.get_active_material(index)
			if mat != null:
				var label := mat.resource_name
				if label.is_empty() and mesh is ArrayMesh:
					label = mesh.surface_get_name(index)
				materials[label] = true
				if mat is ShaderMaterial:
					for uniform: String in ["albedo_tex", "normal_tex", "orm_tex", "detail_tex"]:
						var image := mat.get_shader_parameter(uniform) as Texture2D
						if image != null:
							textures[image.resource_path] = [image.get_width(), image.get_height()]
	return {"bounds": bounds, "triangles": triangles, "surfaces": surfaces, "materials": materials.keys(),
		"texture_sizes_px": textures, "surfaces_without_uv": missing_uv, "surfaces_without_tangents": missing_tangent,
		"surfaces_with_lods": lod_surfaces}

func _captures(stage: Node3D, target: Node3D, bounds: AABB, id: String, spec: Dictionary,
		reference_only: bool, measured: Dictionary) -> void:
	var baseline: Node3D
	if not reference_only:
		baseline = _instance(stage, spec.reference_source, spec.reference)
		if spec.reference_source == "prop" and Props.unknown.has(spec.reference):
			measured.critical.append("Unknown comparison key " + spec.reference)
			return
	var width := bounds.size.x
	var support: String = spec.get("support", "floor")
	var lift: float = {"table": 0.9, "wall": 1.2}.get(support, 0.0)
	var gap := maxf(0.5, width + 0.35)
	var ref_bounds := AABB()
	if baseline != null:
		ref_bounds = _mesh_metrics(baseline).bounds
		gap = (width + ref_bounds.size.x) * 0.5 + 0.4
		baseline.position = Vector3(-gap * 0.5, lift, 0)
		target.position.x = gap * 0.5
	target.position.y = lift
	var floor_mesh := MeshKit.new()
	floor_mesh.box("pbr_concrete_grey", Vector3(0, -0.055, 0), Vector3(18, 0.1, 18))
	if support == "table":
		for holder: Node3D in [target, baseline]:
			if holder != null:
				floor_mesh.box("pbr_steel_dark", Vector3(holder.position.x, lift - 0.025, 0),
					Vector3(maxf(width + 0.14, 0.66), 0.05, 0.74))
				floor_mesh.box("pbr_metal_painted_grey", Vector3(holder.position.x, (lift - 0.05) * 0.5, -0.25),
					Vector3(0.29, lift - 0.05, 0.2))
	if support == "wall":
		floor_mesh.box("pbr_drywall_grey", Vector3(0, 1.4, -0.12), Vector3(6, 2.8, 0.19))
	stage.add_child(floor_mesh.build_instance())
	var ruler_x := gap * 0.5 + width * 0.5 + 0.35
	var bar := MeshKit.new()
	bar.box("pbr_steel_galvanised", Vector3(ruler_x, 0.875, 0), Vector3(0.022, 1.75, 0.022))
	for y: float in [0.0, 0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75]:
		bar.box("pbr_plastic_white", Vector3(ruler_x, y, 0.007), Vector3(0.1, 0.012, 0.027))
	var ruler := bar.build_instance()
	stage.add_child(ruler)
	var title := "%s   |   %s" % [id, spec.key.replace("_", " ")]
	var suffix := "   ·   left %s   /   right candidate" % spec.reference.replace("_", " ") if baseline != null else ""
	var hud := CanvasLayer.new()
	stage.add_child(hud)
	var label := Label.new()
	label.position = Vector2(28, 21)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(label)
	var camera := Camera3D.new()
	camera.near = 0.04
	camera.fov = 37
	stage.add_child(camera)
	camera.make_current()
	var candidate_bounds := AABB(bounds.position + target.position, bounds.size)
	var framing := candidate_bounds
	if reference_only:
		hud.hide()
		ruler.hide()
	else:
		framing = framing.merge(AABB(ref_bounds.position + baseline.position, ref_bounds.size))
		framing = framing.merge(ruler.get_aabb())
	_frame(camera, framing)
	var conditions: Array[String] = ["neutral"]
	if not reference_only:
		conditions.append(spec.get("lighting", "interior"))
		conditions.append("flashlight")
		conditions.append("collision")
		conditions.append("detail")
	for condition in conditions:
		var lights := Node3D.new()
		stage.add_child(lights)
		var flashlight: SpotLight3D
		if condition in ["neutral", "collision", "detail"]:
			_neutral(lights)
		elif condition == "flashlight":
			lights.add_child(RealismStudio.environment(condition))
			flashlight = RealismStudio.flashlight()
			camera.add_child(flashlight)
		else:
			RealismStudio.light(lights, condition, camera)
		var overlays: Array[MeshInstance3D] = []
		if condition == "collision":
			overlays = _show_collision(target)
		if condition == "detail":
			baseline.hide()
			ruler.hide()
			_frame(camera, candidate_bounds.grow(0.02), Vector3(0.45, 0.61, 1.0))
			label.text = title + "\nThree-quarter detail"
		else:
			label.text = title + suffix + "\n" + condition.capitalize() + "   ·   1.75 m scale"
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var file := "%s_%s.png" % [id, condition]
		if image.save_png(_out.path_join(file)) != OK:
			measured.critical.append("Could not save " + file)
		else:
			measured.captures[condition] = {"file": file,
				"draw_calls": get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				"primitives": get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)}
		lights.queue_free()
		if flashlight != null:
			flashlight.queue_free()
		for overlay in overlays:
			overlay.queue_free()
		await get_tree().process_frame

func _frame(camera: Camera3D, box: AABB, view := Vector3(0.25, 0.35, 1.0)) -> void:
	var basis := Basis.looking_at(-view, Vector3.UP)
	var inverse := basis.transposed()
	var center := box.get_center()
	var vertical := tan(deg_to_rad(camera.fov * 0.5))
	var horizontal := vertical * float(SIZE.x) / SIZE.y
	var distance := 0.08
	for i in 8:
		var corner := inverse * (box.get_endpoint(i) - center)
		var inset := maxf(absf(corner.x) / horizontal, absf(corner.y) / vertical)
		distance = maxf(distance, corner.z + inset * 1.24)
	camera.look_at_from_position(center + basis.z * distance, center)

func _neutral(parent: Node3D) -> void:
	var world := RealismStudio.environment("overcast")
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.23, 0.25, 0.28)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.8, 0.82, 0.86)
	world.environment.ambient_light_energy = 0.65
	parent.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-42, 27, 0)
	light.light_energy = 1.05
	light.shadow_enabled = true
	parent.add_child(light)

func _show_collision(root: Node3D) -> Array[MeshInstance3D]:
	var instances: Array[MeshInstance3D] = []
	var overlay := StandardMaterial3D.new()
	overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.albedo_color = Color(0.15, 0.92, 0.62, 0.37)
	for shape: CollisionShape3D in root.find_children("*", "CollisionShape3D", true, false):
		var box := shape.shape as BoxShape3D
		if box == null:
			continue
		var mesh := BoxMesh.new()
		mesh.size = box.size
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.material_override = overlay
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shape.add_child(instance)
		instances.append(instance)
	return instances
