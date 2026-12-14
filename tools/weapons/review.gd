extends Node3D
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
	WeaponModels.hd = args.has("--hd")
	var catalog := "attachments" if loose else "items"
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % catalog)).items
	var selected := args.slice(1)
	for flag in ["--parts","--measure","--hd"]:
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
		if finish != "":
			var part: Dictionary = items[id].part
			model = WeaponModels.build_part(String(part.get("set", part.platform)), String(part.model), part.get("hides", []), finish)
		else:
			model = ItemModels.build(id) if loose else WeaponModels.build_stack(ItemStack.create(id))
		add_child(model)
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
		var fingerprint := HashingContext.new()
		fingerprint.start(HashingContext.HASH_SHA256)
		for node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh: ArrayMesh = node.mesh
			for surface in mesh.get("_surfaces"):
				if not surface.get("lods", []).is_empty():
					lod_surfaces += 1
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
			model.free()
			continue
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if not triangles or doc.append_from_scene(model, state) != OK or doc.write_to_filesystem(state, output.path_join(id + ".glb")) != OK:
			push_error("Export failed for " + id)
			get_tree().quit(1)
			return
		model.free()
	var report := FileAccess.open(output.path_join("parts.json" if loose else "assemblies.json"), FileAccess.WRITE)
	if report == null:
		get_tree().quit(1)
		return
	report.store_string(JSON.stringify(results, "\t") + "\n")
	print(JSON.stringify(results))
	get_tree().quit(1 if results.is_empty() or (not selected.is_empty() and results.size() != selected.size()) else 0)
