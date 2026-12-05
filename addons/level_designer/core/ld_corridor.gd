class_name LDCorridor
extends Resource
## A corridor segment or path connecting rooms and halls.

@export var id: String = ""
@export var points: PackedVector2Array = PackedVector2Array() # Centerline waypoints in 2D world coords (meters)
@export var width: float = 2.0 # Corridor width in meters
@export var floor_index: int = 0
@export var connected_room_ids: PackedStringArray = PackedStringArray()

func _init(p_id: String = "", p_points: PackedVector2Array = PackedVector2Array(), p_width: float = 2.0) -> void:
	if p_id.is_empty():
		id = _generate_uuid()
	else:
		id = p_id
	points = p_points
	width = p_width

static func _generate_uuid() -> String:
	return "cor_%x_%x" % [Time.get_ticks_usec(), randi() % 0xffff]

func get_length() -> float:
	var total: float = 0.0
	for i in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	return total

func duplicate_corridor() -> LDCorridor:
	var copy := LDCorridor.new(id, points.duplicate(), width)
	copy.floor_index = floor_index
	copy.connected_room_ids = connected_room_ids.duplicate()
	return copy

func to_dict() -> Dictionary:
	var pts: Array = []
	for p in points:
		pts.append([p.x, p.y])
	return {
		"id": id,
		"points": pts,
		"width": width,
		"floor_index": floor_index,
		"connected_room_ids": Array(connected_room_ids),
	}

static func from_dict(data: Dictionary) -> LDCorridor:
	var pts := PackedVector2Array()
	var raw_pts: Array = data.get("points", [])
	for p in raw_pts:
		pts.append(Vector2(float(p[0]), float(p[1])))
	var cor := LDCorridor.new(data.get("id", ""), pts, float(data.get("width", 2.0)))
	cor.floor_index = int(data.get("floor_index", 0))
	var r_arr: Array = data.get("connected_room_ids", [])
	var cr := PackedStringArray()
	for r in r_arr:
		cr.append(str(r))
	cor.connected_room_ids = cr
	return cor
