class_name LDFloor
extends Resource
## Represents one floor of a building.

@export var floor_index: int = 0
@export var name: String = "Floor 1"
@export var elevation: float = 0.0 # Height of floor slab above origin in meters
@export var ceiling_height: float = 3.2 # Height from floor to ceiling in meters
@export var rooms: Dictionary = {} # id -> LDRoom
@export var openings: Array[LDOpening] = []
@export var corridors: Array[LDCorridor] = []

func _init(p_index: int = 0, p_elevation: float = 0.0, p_ceiling: float = 3.2) -> void:
	floor_index = p_index
	elevation = p_elevation
	ceiling_height = p_ceiling
	name = "Floor %d" % (floor_index + 1)

func add_room(room: LDRoom) -> void:
	room.floor_index = floor_index
	rooms[room.id] = room

func remove_room(room_id: String) -> void:
	if rooms.has(room_id):
		rooms.erase(room_id)
		# Also remove openings attached to this room
		var to_remove: Array[LDOpening] = []
		for op in openings:
			if op.room_a_id == room_id or op.room_b_id == room_id:
				to_remove.append(op)
		for op in to_remove:
			openings.erase(op)

func get_room(room_id: String) -> LDRoom:
	return rooms.get(room_id, null)

func add_opening(opening: LDOpening) -> void:
	openings.append(opening)

func remove_opening(opening_id: String) -> void:
	for i in range(openings.size() - 1, -1, -1):
		if openings[i].id == opening_id:
			openings.remove_at(i)
			break

func add_corridor(corridor: LDCorridor) -> void:
	corridor.floor_index = floor_index
	corridors.append(corridor)

func remove_corridor(corridor_id: String) -> void:
	for i in range(corridors.size() - 1, -1, -1):
		if corridors[i].id == corridor_id:
			corridors.remove_at(i)
			break

func get_bounding_rect() -> Rect2:
	if rooms.is_empty() and corridors.is_empty():
		return Rect2(0, 0, 10, 10)
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for r: LDRoom in rooms.values():
		min_p.x = minf(min_p.x, r.rect.position.x)
		min_p.y = minf(min_p.y, r.rect.position.y)
		max_p.x = maxf(max_p.x, r.rect.position.x + r.rect.size.x)
		max_p.y = maxf(max_p.y, r.rect.position.y + r.rect.size.y)
	for c: LDCorridor in corridors:
		for p in c.points:
			min_p.x = minf(min_p.x, p.x - c.width * 0.5)
			min_p.y = minf(min_p.y, p.y - c.width * 0.5)
			max_p.x = maxf(max_p.x, p.x + c.width * 0.5)
			max_p.y = maxf(max_p.y, p.y + c.width * 0.5)
	return Rect2(min_p, max_p - min_p)

func duplicate_floor() -> LDFloor:
	var copy := LDFloor.new(floor_index, elevation, ceiling_height)
	copy.name = name
	for r_id in rooms:
		var r: LDRoom = rooms[r_id]
		copy.rooms[r_id] = r.duplicate_room()
	for op in openings:
		copy.openings.append(op.duplicate_opening())
	for c in corridors:
		copy.corridors.append(c.duplicate_corridor())
	return copy

func to_dict() -> Dictionary:
	var r_dict: Dictionary = {}
	for r_id in rooms:
		var r: LDRoom = rooms[r_id]
		r_dict[r_id] = r.to_dict()
	var op_arr: Array = []
	for op in openings:
		op_arr.append(op.to_dict())
	var cor_arr: Array = []
	for c in corridors:
		cor_arr.append(c.to_dict())
	return {
		"floor_index": floor_index,
		"name": name,
		"elevation": elevation,
		"ceiling_height": ceiling_height,
		"rooms": r_dict,
		"openings": op_arr,
		"corridors": cor_arr,
	}

static func from_dict(data: Dictionary) -> LDFloor:
	var fl := LDFloor.new(
		int(data.get("floor_index", 0)),
		float(data.get("elevation", 0.0)),
		float(data.get("ceiling_height", 3.2))
	)
	fl.name = data.get("name", "Floor 1")
	var r_dict: Dictionary = data.get("rooms", {})
	for r_id in r_dict:
		var r_data: Dictionary = r_dict[r_id]
		fl.rooms[r_id] = LDRoom.from_dict(r_data)
	var op_arr: Array = data.get("openings", [])
	for op_data: Dictionary in op_arr:
		fl.openings.append(LDOpening.from_dict(op_data))
	var cor_arr: Array = data.get("corridors", [])
	for cor_data: Dictionary in cor_arr:
		fl.corridors.append(LDCorridor.from_dict(cor_data))
	return fl
