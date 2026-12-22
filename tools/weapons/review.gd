extends Node3D

## Capture the game interface before art replacement. Never export geometry in this mode.
func _interfaces(model: Node3D, weapon: Dictionary) -> Dictionary:
	var bounds := AABB()
	var transforms := {}
	var to_local_space := model.global_transform.affine_inverse()
	for child: Node3D in model.find_children("*", "Node3D", true, false):
		if child is MeshInstance3D:
			if child.mesh != null and child.is_visible_in_tree():
				var box: AABB = (to_local_space * child.global_transform) * child.get_aabb()
				bounds = bounds.merge(box) if bounds.has_surface() else box
		else:
			# Retain hidden animation parents and markers even in the default pose.
			transforms[str(model.get_path_to(child))] = var_to_str(child.transform)
	if not bounds.has_surface() or transforms.is_empty():
		return {}
	return {
		"bounds_min": [bounds.position.x, bounds.position.y, bounds.position.z],
		"bounds_max": [bounds.end.x, bounds.end.y, bounds.end.z],
		"nodes": JSON.stringify(transforms).sha256_text(),
		"mounts": JSON.stringify(model.get_meta("mounts", {})).sha256_text(),
		"gameplay": JSON.stringify(weapon, "", true, true).sha256_text(),
	}

## Export the actual default assemblies for Blender, preserving authored materials.
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path():
		push_error("Pass an absolute output directory after --")
		get_tree().quit(1)
		return
	var output := args[0]
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		get_tree().quit(1)
		return
	var loose := args.has("--parts")
	var interfaces := args.has("--interfaces")
	if interfaces and (loose or args.has("--measure") or args.has("--hd")):
		push_error("--interfaces needs the default assembly")
		get_tree().quit(1)
		return
	WeaponModels.hd = args.has("--hd")
	var catalog := "attachments" if loose else "items"
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % catalog)).items
	items.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/armory.json")).items)
	var selected := args.slice(1)
	for flag in ["--parts","--measure","--hd","--interfaces"]:
		var offset := selected.find(flag)
		if offset >= 0:
			selected.remove_at(offset)
	var finish := ""
	for arg in selected.duplicate():
		if arg.begins_with("--finish="):
			finish = arg.trim_prefix("--finish=")
			if not loose or finish not in ["black", "olive", "tan", "worn"]:
				push_error("Select a catalog finish with --parts")
				get_tree().quit(1)
				return
			selected.remove_at(selected.find(arg))
	var results := {}
	for id in items:
		if not items[id].has("part" if loose else "weapon") or (not selected.is_empty() and not selected.has(id)):
			continue
		var model: Node3D
		if finish != "" and args.has("--measure"):
			var stack := ItemStack.create(id)
			stack.finish = finish
			model = ItemModels.build_stack(stack)
		elif finish != "":
			var part: Dictionary = items[id].part
			model = WeaponModels.build_part(String(part.get("set", part.platform)), String(part.model), part.get("hides", []), finish)
		else:
			model = ItemModels.build(id) if loose else WeaponModels.build_stack(ItemStack.create(id))
		add_child(model)
		if interfaces:
			results[id] = _interfaces(model, items[id].weapon)
			model.free()
			if results[id].is_empty():
				push_error("Missing game interface for " + id)
				get_tree().quit(1)
				return
			continue
		# Blender 4.3 cannot import KHR_node_visibility. Omit hidden poses.
		for child in model.find_children("*", "Node3D", true, false):
			if is_instance_valid(child) and not child.visible:
				child.free()
		var triangles := 0
		var surfaces := 0
		var lod_surfaces := 0
		var mapped := 0
		var tangents := 0
		var missing := 0
		var levels := []
		var invalid := []
		var fingerprint := HashingContext.new()
		fingerprint.start(HashingContext.HASH_SHA256)
		for node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh: ArrayMesh = node.mesh
			for surface: Dictionary in mesh.get("_surfaces"):
				var lods: Array = surface.get("lods", [])
				if not lods.is_empty():
					lod_surfaces += 1
				if loose and args.has("--measure"):
					var base := int(surface.get("index_count",0))
					var vertices := int(surface.vertex_count)
					var counts := [int((base if base else vertices) / 3)]
					var stride := 2 if vertices <= 65536 else 4
					for k in range(1,lods.size(),2):
						var indices: PackedByteArray = lods[k]
						counts.append(int(indices.size() / (3 * stride)))
						if indices.is_empty() or indices.size() % (3 * stride):
							invalid.append("LOD buffer")
					levels.append(counts)
					if not node.global_transform.is_finite() or not node.get_aabb().has_surface() or counts[0] < 1:
						invalid.append("empty mesh or invalid transform")
			for i in mesh.get_surface_count():
				if args.has("--measure"):
					fingerprint.update(var_to_bytes(mesh.surface_get_arrays(i)))
				var material: Material = node.get_active_material(i)
				if material == null:
					missing += 1
				elif material is ShaderMaterial:
					var shader := material as ShaderMaterial
					if shader.get_shader_parameter("relief") is Texture2D:
						mapped += 1
				elif material is StandardMaterial3D and material.normal_enabled and material.normal_texture:
					mapped += 1
				if mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TANGENT:
					tangents += 1
				var count := mesh.surface_get_array_index_len(i)
				triangles += (count if count else mesh.surface_get_array_len(i)) / 3
				surfaces += 1
				node.set_surface_override_material(i, null)
		results[id] = {"triangles": triangles, "surfaces": surfaces, "with_lod": lod_surfaces,
			"with_tangents": tangents, "normal_mapped": mapped, "missing_material": missing}
		if args.has("--measure") and triangles:
			results[id]["geometry"] = fingerprint.finish().hex_encode()
			if loose:
				var bounds := ItemModels.visual_bounds(model)
				results[id]["bounds"] = [bounds.position.x,bounds.position.y,bounds.position.z,bounds.size.x,bounds.size.y,bounds.size.z]
				results[id]["lod_triangles"] = levels
				results[id]["warnings"] = invalid
			model.free()
			continue
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if not triangles or doc.append_from_scene(model, state) != OK or doc.write_to_filesystem(state, output.path_join(id + ".glb")) != OK:
			push_error("Export failed for " + id)
			get_tree().quit(1)
			return
		model.free()
	var filename := "parts.json" if loose else "assemblies.json"
	var report := FileAccess.open(output.path_join("interfaces.json" if interfaces else filename), FileAccess.WRITE)
	if report == null:
		get_tree().quit(1)
		return
	report.store_string(JSON.stringify(results, "\t") + "\n")
	print(JSON.stringify(results))
	get_tree().quit(1 if results.is_empty() or (not selected.is_empty() and results.size() != selected.size()) else 0)
