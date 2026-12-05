class_name LDWebImporter
extends RefCounted
## Converts and imports JSON scenes exported from the Web Scene Editor into Godot 4.x scenes.

static func import_web_scene_json(json_text: String) -> Node3D:
	var json := JSON.new()
	var err := json.parse(json_text)
	if err != OK:
		printerr("JSON parse error: ", json.get_error_message())
		return null

	if typeof(json.data) != TYPE_DICTIONARY:
		printerr("Invalid JSON root: expected dictionary")
		return null

	var data: Dictionary = json.data
	var root := Node3D.new()
	root.name = "ImportedWebScene"

	var objects: Array = data.get("objects", [])
	for obj_data: Dictionary in objects:
		var node := _create_node_from_object(obj_data)
		if node != null:
			root.add_child(node)

	return root

static func _create_node_from_object(data: Dictionary) -> Node3D:
	var obj_type: String = data.get("type", "prop")
	var kind: String = data.get("kind", "crate")
	var name: String = data.get("name", "Object").replace(" ", "_")
	var pos_data: Dictionary = data.get("position", {})
	var rot_data: Dictionary = data.get("rotation", {})
	var scale_data: Dictionary = data.get("scale", {})
	var extra: Dictionary = data.get("extra", {})

	var node: Node3D = null

	match obj_type:
		"character":
			var spawn := MapSpawn.new()
			spawn.kinds = PackedStringArray([kind])
			if extra.has("squad_id"):
				spawn.squad_id = str(extra["squad_id"])
			if extra.has("chance"):
				spawn.chance = float(extra["chance"])
			if extra.has("territory"):
				spawn.territory = float(extra["territory"])
			node = spawn

		"door":
			var door := MapDoor.new()
			var size: Array = data.get("base_size", [1.15, 2.04, 0.15])
			door.width = float(size[0])
			door.height = float(size[1])
			if extra.has("material"):
				door.material = str(extra["material"])
			if extra.has("key_id"):
				door.key_id = str(extra["key_id"])
			if extra.has("open"):
				door.open = bool(extra["open"])
			node = door

		"container":
			var cont := MapContainer.new()
			cont.kind = kind
			if extra.has("label"):
				cont.label = str(extra["label"])
			if extra.has("table"):
				cont.table = str(extra["table"])
			node = cont

		"extraction":
			var ext := MapExtraction.new()
			ext.id = str(data.get("id", "extract"))
			if extra.has("title"):
				ext.title = str(extra["title"])
			if extra.has("countdown"):
				ext.countdown = float(extra["countdown"])
			if extra.has("noise_radius"):
				ext.noise_radius = float(extra["noise_radius"])
			node = ext

		"insertion":
			var ins := MapInsertion.new()
			ins.id = str(extra.get("spawn_id", "spawn"))
			node = ins

		"switchgear":
			node = MapSwitchgear.new()

		"wall", "floor":
			var mat_key: String = str(extra.get("material", "concrete"))
			var wall_prop := MapProp.new()
			wall_prop.kind = "wall_%s" % mat_key
			wall_prop.solid = true
			node = wall_prop

		_:
			# Default MapProp (props, nature, vehicles, buildings, rocks)
			var prop := MapProp.new()
			prop.kind = kind
			prop.solid = true
			node = prop

	if node != null:
		node.name = name
		node.position = Vector3(
			float(pos_data.get("x", 0.0)),
			float(pos_data.get("y", 0.0)),
			float(pos_data.get("z", 0.0))
		)
		node.rotation.y = float(rot_data.get("y", 0.0))
		node.scale = Vector3(
			float(scale_data.get("x", 1.0)),
			float(scale_data.get("y", 1.0)),
			float(scale_data.get("z", 1.0))
		)

	return node

static func save_imported_scene(root: Node3D, out_path: String) -> Error:
	var packed := PackedScene.new()
	_set_owner_recursive(root, root)
	var err := packed.pack(root)
	if err != OK:
		return err
	return ResourceSaver.save(packed, out_path)

static func _set_owner_recursive(node: Node, owner: Node) -> void:
	for child in node.get_children():
		child.owner = owner
		_set_owner_recursive(child, owner)
