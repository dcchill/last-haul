class_name LDRoom
extends Resource
## Represents a single room on a floor.
## Coordinates are in meters in world/top-down space (X = East, Z = North / Y in 2D).

@export var id: String = ""
@export var name: String = "Room"
@export var room_type: String = "office"
@export var rect: Rect2 = Rect2(0, 0, 6, 6) # position (x, y) and size (w, h) in meters
@export var floor_index: int = 0
@export var rotation_deg: float = 0.0
@export var tags: PackedStringArray = PackedStringArray()
@export var properties: Dictionary = {}
@export var custom_color: Color = Color(0, 0, 0, 0) # if alpha > 0, overrides room_type color

func _init(p_id: String = "", p_rect: Rect2 = Rect2(0, 0, 6, 6), p_type: String = "office") -> void:
	if p_id.is_empty():
		id = _generate_uuid()
	else:
		id = p_id
	rect = p_rect
	room_type = p_type
	name = p_type.capitalize()

static func _generate_uuid() -> String:
	return "rm_%x_%x" % [Time.get_ticks_usec(), randi() % 0xffff]

func get_color() -> Color:
	if custom_color.a > 0.01:
		return custom_color
	return LDTypes.get_room_color(room_type)

func get_center() -> Vector2:
	return rect.position + rect.size * 0.5

func get_world_rect() -> Rect2:
	return rect

func contains_point(p: Vector2) -> bool:
	return rect.has_point(p)

## Returns the 4 edges of the room as [[start_vec2, end_vec2], ...]
## 0: North (top, y = min_y, x from min_x to max_x)
## 1: East (right, x = max_x, y from min_y to max_y)
## 2: South (bottom, y = max_y, x from max_x to min_x)
## 3: West (left, x = min_x, y from max_y to min_y)
func get_edges() -> Array:
	var tl := rect.position
	var tr := Vector2(rect.position.x + rect.size.x, rect.position.y)
	var br := rect.position + rect.size
	var bl := Vector2(rect.position.x, rect.position.y + rect.size.y)
	return [
		[tl, tr], # North (top)
		[tr, br], # East (right)
		[br, bl], # South (bottom)
		[bl, tl], # West (left)
	]

## Projects point p to the closest point on the room boundary.
## Returns Dictionary with {point: Vector2, edge_index: int, normal: Vector2, distance: float}
func get_closest_boundary_point(p: Vector2) -> Dictionary:
	var edges := get_edges()
	var best_dist := INF
	var best_pt := Vector2.ZERO
	var best_edge := 0
	var best_norm := Vector2.ZERO

	var normals := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]

	for i in range(edges.size()):
		var a: Vector2 = edges[i][0]
		var b: Vector2 = edges[i][1]
		var ab := b - a
		var ab_len := ab.length()
		if ab_len < 0.0001:
			continue
		var dir := ab / ab_len
		var t := clampf((p - a).dot(dir), 0.0, ab_len)
		var proj := a + dir * t
		var dist := p.distance_to(proj)
		if dist < best_dist:
			best_dist = dist
			best_pt = proj
			best_edge = i
			best_norm = normals[i]

	return {
		"point": best_pt,
		"edge_index": best_edge,
		"normal": best_norm,
		"distance": best_dist,
	}

func duplicate_room() -> LDRoom:
	var copy := LDRoom.new(id, rect, room_type)
	copy.name = name
	copy.floor_index = floor_index
	copy.rotation_deg = rotation_deg
	copy.tags = tags.duplicate()
	copy.properties = properties.duplicate(true)
	copy.custom_color = custom_color
	return copy

func to_dict() -> Dictionary:
	return {
		"id": id,
		"name": name,
		"room_type": room_type,
		"rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
		"floor_index": floor_index,
		"rotation_deg": rotation_deg,
		"tags": Array(tags),
		"properties": properties,
		"custom_color": [custom_color.r, custom_color.g, custom_color.b, custom_color.a],
	}

static func from_dict(data: Dictionary) -> LDRoom:
	var r_arr: Array = data.get("rect", [0, 0, 6, 6])
	var r := Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
	var room := LDRoom.new(data.get("id", ""), r, data.get("room_type", "office"))
	room.name = data.get("name", "Room")
	room.floor_index = int(data.get("floor_index", 0))
	room.rotation_deg = float(data.get("rotation_deg", 0.0))
	var t_arr: Array = data.get("tags", [])
	var ptags := PackedStringArray()
	for tag in t_arr:
		ptags.append(str(tag))
	room.tags = ptags
	room.properties = data.get("properties", {})
	var c_arr: Array = data.get("custom_color", [0, 0, 0, 0])
	room.custom_color = Color(float(c_arr[0]), float(c_arr[1]), float(c_arr[2]), float(c_arr[3]))
	return room
