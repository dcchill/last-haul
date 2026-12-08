extends RefCounted
## Pure document boundary: no UI, game autoloads or derived geometry.

const VERSION := 2
const SCHEMA_PATH := "res://core/blueprint.schema.json"
const COLLECTIONS := ["levels", "vertices", "walls", "rooms", "openings", "slabs", "ceilings",
	"foundations", "circulation", "roofs", "structures", "material_profiles", "conditions",
	"furniture", "locks", "anchors"]

var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(get_script().resource_path.get_base_dir().path_join("blueprint.schema.json")))

func validate(value: Variant) -> Array:
	var errors: Array = []
	_json_values(value, "$", errors)
	if not errors.is_empty():
		return errors
	_check(value, schema, "$", errors)
	if not errors.is_empty():
		return errors
	var index := {}
	var all_ids := {value.id: true}
	for group in COLLECTIONS:
		index[group] = {}
		for element: Dictionary in value[group]:
			if all_ids.has(element.id):
				_issue(errors, "$." + group, "duplicate_id", element.id)
			all_ids[element.id] = true
			index[group][element.id] = element
	_references(value, schema, "$", index, all_ids, errors)
	if not errors.is_empty():
		return errors
	var spans := {}
	for wall: Dictionary in value.walls:
		var a: Dictionary = index.vertices[wall.a]
		var b: Dictionary = index.vertices[wall.b]
		if a.level_id != wall.level_id or b.level_id != wall.level_id:
			_issue(errors, wall.id, "level_mismatch", "wall endpoints must belong to its level")
		if a.point == b.point:
			_issue(errors, wall.id, "zero_length", "wall endpoints coincide")
		var ends: Array = [wall.a, wall.b]
		ends.sort()
		var span := JSON.stringify([wall.level_id, ends])
		if spans.has(span):
			_issue(errors, wall.id, "duplicate_wall", "same graph edge as " + spans[span])
		spans[span] = wall.id
	for room: Dictionary in value.rooms:
		var first := ""
		var previous := ""
		for edge: Dictionary in room.boundary:
			var wall: Dictionary = index.walls[edge.wall_id]
			var start: String = wall.b if edge.reversed else wall.a
			var end: String = wall.a if edge.reversed else wall.b
			if wall.level_id != room.level_id:
				_issue(errors, room.id, "level_mismatch", "boundary wall belongs to another level")
			if first == "":
				first = start
			elif start != previous:
				_issue(errors, room.id, "broken_boundary", "boundary edges must form an ordered loop")
			previous = end
		if previous != first:
			_issue(errors, room.id, "open_boundary", "room boundary does not close")
	return errors

func decode(text: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return {"ok": false, "errors": [{"path": "$", "code": "json", "message": parser.get_error_message()}]}
	return migrate(parser.data)

func migrate(value: Variant) -> Dictionary:
	# V2 adds optional room-linked plates; v1 source values and IDs remain unchanged.
	var previous := 0
	if value is Dictionary and (value.get("schema_version") is int or value.get("schema_version") is float) and value.schema_version==1:
		value = value.duplicate(true)
		value.schema_version = VERSION
		previous = 1
	if value is Dictionary and (not (value.get("schema_version") is int or value.get("schema_version") is float)
		or float(value.schema_version) != VERSION):
		return {"ok": false, "errors": [{"path": "$.schema_version", "code": "unsupported_version",
			"message": "No migration registered for schema version " + str(value.get("schema_version"))}]}
	var errors := validate(value)
	if not errors.is_empty():
		return {"ok": false, "errors": errors}
	var result := {"ok": true, "document": value.duplicate(true), "errors": []}
	if previous!=0: result.migrated_from = previous
	return result

func load_file(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _io_error("Cannot read " + path, FileAccess.get_open_error())
	var text := file.get_as_text()
	var error := file.get_error()
	file.close()
	if error != OK and error != ERR_FILE_EOF:
		return _io_error("Cannot finish reading " + path, error)
	return decode(text)

func save_file(path: String, document: Dictionary) -> Dictionary:
	var errors := validate(document)
	if not errors.is_empty():
		return {"ok": false, "errors": errors}
	var absolute := ProjectSettings.globalize_path(path)
	var temporary := absolute + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return _io_error("Cannot write " + temporary, FileAccess.get_open_error())
	file.store_string(JSON.stringify(document, "\t", true, true) + "\n")
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return _io_error("Temporary write failed; original retained", error)
	# Rename replaces atomically on the same filesystem; never delete the original first.
	error = DirAccess.rename_absolute(temporary, absolute)
	if error != OK:
		return _io_error("Commit failed; original and temporary retained", error)
	return {"ok": true, "errors": []}

func _check(value: Variant, rule: Dictionary, path: String, errors: Array) -> void:
	if rule.has("$ref"):
		_check(value, schema["$defs"][String(rule["$ref"]).get_file()], path, errors)
		return
	var type: String = rule.get("type", "")
	var valid := true
	match type:
		"object": valid = value is Dictionary
		"array": valid = value is Array
		"string": valid = value is String
		"boolean": valid = value is bool
		"number": valid = value is int or value is float
		"integer": valid = (value is int or value is float) and float(value) == floor(float(value))
	if not valid:
		_issue(errors, path, "type", "Expected " + type)
		return
	if rule.has("enum"):
		var allowed: bool = value in rule.enum
		if value is int or value is float:
			allowed = rule.enum.any(func(option): return (option is int or option is float) and float(value)==float(option))
		if not allowed: _issue(errors, path, "enum", "Unsupported value " + str(value))
	if value is Dictionary:
		for key: String in rule.get("required", []):
			if not value.has(key):
				_issue(errors, path + "." + key, "required", "Missing field")
		var properties: Dictionary = rule.get("properties", {})
		for key: String in value:
			if properties.has(key):
				_check(value[key], properties[key], path + "." + key, errors)
			elif rule.get("additionalProperties", true) is Dictionary:
				_check(value[key], rule.additionalProperties, path + "." + key, errors)
			elif rule.get("additionalProperties", true) == false:
				_issue(errors, path + "." + key, "unknown_field", "Unrecognized field")
	elif value is Array:
		if value.size() < int(rule.get("minItems", 0)) or value.size() > int(rule.get("maxItems", 2147483647)):
			_issue(errors, path, "length", "Invalid array length")
		for i in value.size():
			_check(value[i], rule.get("items", {}), "%s[%d]" % [path, i], errors)
	elif value is String:
		if value.length() < int(rule.get("minLength", 0)):
			_issue(errors, path, "length", "String is too short")
		if rule.has("pattern") and RegEx.create_from_string(rule.pattern).search(value) == null:
			_issue(errors, path, "pattern", "Invalid identifier")
	elif value is int or value is float:
		if float(value) < float(rule.get("minimum", -INF)) or float(value) > float(rule.get("maximum", INF)):
			_issue(errors, path, "range", "Number outside allowed range")
		if rule.has("exclusiveMinimum") and float(value) <= float(rule.exclusiveMinimum):
			_issue(errors, path, "range", "Number must exceed " + str(rule.exclusiveMinimum))

func _references(value: Variant, rule: Dictionary, path: String, index: Dictionary, ids: Dictionary, errors: Array) -> void:
	if rule.has("$ref"):
		_references(value, schema["$defs"][String(rule["$ref"]).get_file()], path, index, ids, errors)
		return
	if rule.has("x-reference"):
		var target: String = rule["x-reference"]
		if not (ids if target == "*" else index[target]).has(value):
			_issue(errors, path, "reference", "Unknown " + target + " ID: " + value)
	if value is Dictionary:
		for key: String in value:
			_references(value[key], rule.get("properties", {}).get(key, {}), path + "." + key, index, ids, errors)
	elif value is Array:
		for i in value.size():
			_references(value[i], rule.get("items", {}), "%s[%d]" % [path, i], index, ids, errors)

func _json_values(value: Variant, path: String, errors: Array, depth := 0) -> void:
	if depth > 64:
		_issue(errors, path, "depth", "Document nesting exceeds 64")
	elif value is Dictionary:
		for key in value:
			if not key is String:
				_issue(errors, path, "json", "Object keys must be strings")
			else:
				_json_values(value[key], path + "." + key, errors, depth + 1)
	elif value is Array:
		for i in value.size():
			_json_values(value[i], "%s[%d]" % [path, i], errors, depth + 1)
	elif value is float and not is_finite(value):
		_issue(errors, path, "finite", "Nonfinite number")
	elif value is int and (value < -9007199254740991 or value > 9007199254740991):
		_issue(errors, path, "precision", "Integer exceeds exact JSON numeric range")
	elif value != null and not (value is String or value is bool or value is int or value is float):
		_issue(errors, path, "json", "Value cannot be stored as JSON")

func _issue(errors: Array, path: String, code: String, message: String) -> void:
	errors.append({"path": path, "code": code, "message": message})

func _io_error(message: String, error: Error) -> Dictionary:
	return {"ok": false, "errors": [{"path": "$", "code": "io", "message": "%s (%s)" % [message, error_string(error)]}]}
