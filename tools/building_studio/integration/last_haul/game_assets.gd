extends RefCounted
## Reads the game's source catalogs without importing, copying or executing game assets.

const CONTRACT := "res://integration/last_haul/contract.json"

func resolve(root: String, resource: String) -> String:
	if not resource.begins_with("res://") or "\\" in resource:
		return ""
	var base := root.replace("\\", "/").simplify_path().trim_suffix("/")
	var path := base.path_join(resource.trim_prefix("res://")).simplify_path()
	return path if path.begins_with(base + "/") else ""

func inspect(root: String) -> Dictionary:
	var errors: Array = []
	var contract: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONTRACT))
	var project := ConfigFile.new()
	if not root.is_absolute_path() or project.load(root.path_join("project.godot")) != OK:
		return {"ok": false, "errors": ["Select an absolute Last Haul project directory"], "counts": {}}
	if project.get_value("application", "config/name", "") != "Last Haul":
		errors.append("Selected project is not Last Haul")
	var engine := Engine.get_version_info()
	var version := "%d.%d.%d" % [engine.major, engine.minor, engine.patch]
	if version != contract.godot_version:
		errors.append("Run the verified Godot " + contract.godot_version + "; found " + version)
	if "4.7" not in project.get_value("application", "config/features", PackedStringArray()):
		errors.append("Target project does not declare the audited Godot 4.7 version")
	for resource: String in contract.required_resources:
		_required(root, resource, errors)
	var catalogs := {}
	for kind: String in contract.catalogs:
		var path := resolve(root, contract.catalogs[kind])
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			errors.append("Missing catalog: " + contract.catalogs[kind])
			continue
		var data: Variant = JSON.parse_string(file.get_as_text())
		if not data is Dictionary:
			errors.append("Malformed catalog: " + contract.catalogs[kind])
		else:
			catalogs[kind] = data
	if catalogs.size() != contract.catalogs.size():
		return {"ok": false, "errors": errors, "counts": {}}
	var families: Variant = catalogs.materials.get("families")
	if not families is Dictionary or families.is_empty():
		errors.append("Material families must be a nonempty dictionary")
	else:
		for name: String in families:
			var family: Variant = families[name]
			if not family is Dictionary:
				errors.append("Malformed material family: " + name)
				continue
			if family.get("shader", "") == "glass":
				continue
			var repeats: Variant = family.get("repeats")
			if not (repeats is float or repeats is int) or not is_finite(float(repeats)) or float(repeats) <= 0:
				errors.append("Invalid repeat size: " + name)
			var maps: Variant = family.get("maps")
			if not maps is String or maps.is_empty():
				errors.append("Missing PBR map set: " + name)
				continue
			for channel: String in contract.channels:
				_required(root, "res://assets/materials/%s/%s_%s.jpg" % [maps, maps, channel], errors)
	for channel: String in contract.channels:
		_required(root, "res://assets/materials/rust/rust_%s.jpg" % channel, errors)
	for id: String in catalogs.kit:
		var entry: Variant = catalogs.kit[id]
		if not entry is Dictionary or not entry.get("path") is String:
			errors.append("Malformed kit entry: " + id)
		else:
			_required(root, entry.path, errors)
	var components: Variant = catalogs.architecture.get("components")
	if not components is Array:
		errors.append("Architecture catalog requires components array")
	return {"ok": errors.is_empty(), "errors": errors, "counts": {
		"architecture_base": components.size() if components is Array else 0,
		"kit": catalogs.kit.size(), "material_families": families.size() if families is Dictionary else 0}}

func _required(root: String, resource: String, errors: Array) -> void:
	var path := resolve(root, resource)
	if path.is_empty() or not FileAccess.file_exists(path):
		errors.append("Missing or unsafe resource: " + resource)
