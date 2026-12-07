extends Node
## Resolve the reuse audit against the same loaders used by Last Haul.
## Run with --headless res://tools/props/production/audit_sources.tscn.

const MANIFEST := "res://tools/props/production/manifest.json"

func _ready() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not data is Dictionary:
		push_error("Cannot read prop production manifest.")
		get_tree().quit(1)
		return
	var references := {}
	for id: String in data.families:
		var plan: Dictionary = data.families[id].get("production_plan", {})
		for source: Dictionary in plan.get("sources", []):
			var token: String = source.source + ":" + source.key
			if not references.has(token):
				references[token] = {"source": source, "families": []}
			references[token].families.append(id)
	var failed := 0
	for token: String in references:
		var entry: Dictionary = references[token]
		if not _has_geometry(entry.source.source, entry.source.key):
			failed += 1
			push_error("%s could not resolve geometry for %s" % [token, ", ".join(entry.families)])
	print("Backlog audit resolved %d/%d unique sources." % [references.size() - failed, references.size()])
	get_tree().quit(0 if not references.is_empty() and failed == 0 else 1)

func _has_geometry(source: String, key: String) -> bool:
	match source:
		"prop":
			var mesh: ArrayMesh = Props.entry(key).mesh
			return not Props.unknown.has(key) and mesh.get_surface_count() > 0
		"kit":
			return KitLib.has(key) and not KitLib.meshes(key).is_empty()
		"arch":
			var part := ArchCatalog.make_part(key)
			if not part.is_valid():
				return false
			if part.def.generator == "kit":
				return _has_geometry("kit", part.def.kit)
			return not part.mesh().slots.is_empty() or not part.inserts.is_empty()
		"item":
			var instance := ItemModels.build(key)
			var meshes := instance.find_children("*", "MeshInstance3D", true, false)
			var found := false
			for node: MeshInstance3D in meshes:
				if node.mesh != null and node.mesh.get_surface_count() > 0:
					found = true
					break
			instance.free()
			return found
	return false
