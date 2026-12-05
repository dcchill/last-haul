class_name LDOpening
extends Resource
## An opening (door, window, archway) on a wall between rooms or on an exterior wall.

@export var id: String = ""
@export var type: int = LDTypes.OpeningType.DOOR
@export var room_a_id: String = ""
@export var room_b_id: String = ""
@export var wall_start: Vector2 = Vector2.ZERO
@export var wall_end: Vector2 = Vector2.ZERO
@export var offset_along_wall: float = 0.5 # 0.0 to 1.0 or distance
@export var width: float = 1.0 # meters
@export var height: float = 2.1 # meters
@export var sill_height: float = 0.0 # meters (for windows e.g. 0.9)
@export var is_exterior: bool = false

func _init(p_id: String = "", p_type: int = LDTypes.OpeningType.DOOR) -> void:
	if p_id.is_empty():
		id = _generate_uuid()
	else:
		id = p_id
	type = p_type
	if type == LDTypes.OpeningType.WINDOW:
		width = 1.4
		height = 1.4
		sill_height = 0.9
	elif type == LDTypes.OpeningType.DOUBLE_DOOR:
		width = 1.8
		height = 2.2
		sill_height = 0.0
	else:
		width = 1.0
		height = 2.1
		sill_height = 0.0

static func _generate_uuid() -> String:
	return "op_%x_%x" % [Time.get_ticks_usec(), randi() % 0xffff]

func get_world_position_2d() -> Vector2:
	return wall_start.lerp(wall_end, offset_along_wall)

func get_wall_direction_2d() -> Vector2:
	return (wall_end - wall_start).normalized()

func duplicate_opening() -> LDOpening:
	var copy := LDOpening.new(id, type)
	copy.room_a_id = room_a_id
	copy.room_b_id = room_b_id
	copy.wall_start = wall_start
	copy.wall_end = wall_end
	copy.offset_along_wall = offset_along_wall
	copy.width = width
	copy.height = height
	copy.sill_height = sill_height
	copy.is_exterior = is_exterior
	return copy

func to_dict() -> Dictionary:
	return {
		"id": id,
		"type": type,
		"room_a_id": room_a_id,
		"room_b_id": room_b_id,
		"wall_start": [wall_start.x, wall_start.y],
		"wall_end": [wall_end.x, wall_end.y],
		"offset_along_wall": offset_along_wall,
		"width": width,
		"height": height,
		"sill_height": sill_height,
		"is_exterior": is_exterior,
	}

static func from_dict(data: Dictionary) -> LDOpening:
	var op := LDOpening.new(data.get("id", ""), int(data.get("type", 0)))
	op.room_a_id = data.get("room_a_id", "")
	op.room_b_id = data.get("room_b_id", "")
	var ws: Array = data.get("wall_start", [0.0, 0.0])
	var we: Array = data.get("wall_end", [0.0, 0.0])
	op.wall_start = Vector2(float(ws[0]), float(ws[1]))
	op.wall_end = Vector2(float(we[0]), float(we[1]))
	op.offset_along_wall = float(data.get("offset_along_wall", 0.5))
	op.width = float(data.get("width", 1.0))
	op.height = float(data.get("height", 2.1))
	op.sill_height = float(data.get("sill_height", 0.0))
	op.is_exterior = bool(data.get("is_exterior", false))
	return op
