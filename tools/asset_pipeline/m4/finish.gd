extends RefCounted
## Local review only. Keep the shared Checkpoint materials and other atlases intact.
const Bindings = preload("res://tools/asset_pipeline/runtime/bindings.gd")

static func texture(folder: String, key: String) -> Texture2D:
	# Use the actual desktop importer output, including mipmaps and BC compression.
	var project := folder+"import_check/"
	var settings := ConfigFile.new()
	if settings.load(project+key+".png.import")==OK:
		var path := String(settings.get_value("remap","path.s3tc",""))
		if path.begins_with("res://.godot/imported/") and not path.contains(".."):
			var imported := CompressedTexture2D.new()
			if imported.load(project+path.trim_prefix("res://"))==OK:
				return imported
	push_error("Missing imported desktop texture "+key)
	return null

static func apply(model: Node, maps: Dictionary) -> int:
	var overrides := {}
	var count := 0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not mi.mesh or not mi.is_visible_in_tree():
			continue
		for i in mi.mesh.get_surface_count():
			var source := mi.get_active_material(i) as StandardMaterial3D
			if not source or not source.albedo_texture:
				continue
			if source.albedo_texture.resource_path != "res://assets/weapons/ar15/checkpoint_albedo.png":
				continue
			if not overrides.has(source):
				overrides[source] = Bindings.atlas(source,maps)
			mi.set_surface_override_material(i, overrides[source])
			count += 1
	if not count:
		push_error("Expected visible Checkpoint atlas")
	return count
