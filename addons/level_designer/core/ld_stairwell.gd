class_name LDStairwell
extends Resource
## Connects floor N to floor N+1 at a designated rectangular footprint.

@export var id: String = ""
@export var rect: Rect2 = Rect2(0, 0, 3, 6) # Footprint in 2D space
@export var from_floor: int = 0
@export var to_floor: int = 1
@export var direction: Vector2 = Vector2(0, 1) # Climbing direction
@export var stair_type: String = "straight" # straight, l_shape, u_shape

func _init(p_id: String = "", p_rect: Rect2 = Rect2(0, 0, 3, 6), p_from: int = 0, p_to: int = 1) -> void:
	if p_id.is_empty():
		id = "stair_%x_%x" % [Time.get_ticks_usec(), randi() % 0xffff]
	else:
		id = p_id
	rect = p_rect
	from_floor = p_from
	to_floor = p_to

func duplicate_stairwell() -> LDStairwell:
	var copy := LDStairwell.new(id, rect, from_floor, to_floor)
	copy.direction = direction
	copy.stair_type = stair_type
	return copy

func to_dict() -> Dictionary:
	return {
		"id": id,
		"rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
		"from_floor": from_floor,
		"to_floor": to_floor,
		"direction": [direction.x, direction.y],
		"stair_type": stair_type,
	}

static func from_dict(data: Dictionary) -> LDStairwell:
	var r_arr: Array = data.get("rect", [0, 0, 3, 6])
	var r := Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
	var st := LDStairwell.new(
		data.get("id", ""),
		r,
		int(data.get("from_floor", 0)),
		int(data.get("to_floor", 1))
	)
	var d_arr: Array = data.get("direction", [0, 1])
	st.direction = Vector2(float(d_arr[0]), float(d_arr[1]))
	st.stair_type = data.get("stair_type", "straight")
	return st
