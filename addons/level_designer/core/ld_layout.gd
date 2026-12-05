class_name LDLayout
extends Resource
## Root data structure for an entire multi-floor building layout.

signal layout_changed()
signal floor_changed(floor_index: int)
signal room_selected(room_id: String)

@export var building_name: String = "Complex_A"
@export var grid_size: float = 1.0 # Snap grid in meters
@export var floors: Array[LDFloor] = []
@export var active_floor_index: int = 0
@export var stairwells: Array[LDStairwell] = []
@export var generation_seed: int = 12345
@export var metadata: Dictionary = {}

func _init() -> void:
	if floors.is_empty():
		var f0 := LDFloor.new(0, 0.0, 3.2)
		f0.name = "Ground Floor"
		floors.append(f0)

func get_active_floor() -> LDFloor:
	if floors.is_empty():
		var f0 := LDFloor.new(0, 0.0, 3.2)
		floors.append(f0)
		active_floor_index = 0
	active_floor_index = clampi(active_floor_index, 0, floors.size() - 1)
	return floors[active_floor_index]

func set_active_floor(idx: int) -> void:
	if idx >= 0 and idx < floors.size():
		active_floor_index = idx
		floor_changed.emit(active_floor_index)
		layout_changed.emit()

func add_floor(elevation: float = -1.0, ceiling_h: float = 3.2) -> LDFloor:
	var next_idx := floors.size()
	var prev_elevation := 0.0
	var prev_ceiling := 3.2
	if next_idx > 0:
		prev_elevation = floors[next_idx - 1].elevation
		prev_ceiling = floors[next_idx - 1].ceiling_height
	var elev := elevation if elevation >= 0.0 else (prev_elevation + prev_ceiling)
	var fl := LDFloor.new(next_idx, elev, ceiling_h)
	fl.name = "Floor %d" % (next_idx + 1)
	floors.append(fl)
	layout_changed.emit()
	return fl

func remove_floor(idx: int) -> void:
	if floors.size() <= 1:
		return # Keep at least one floor
	if idx >= 0 and idx < floors.size():
		floors.remove_at(idx)
		# Reindex remaining floors
		for i in range(floors.size()):
			floors[i].floor_index = i
			if floors[i].name.begins_with("Floor "):
				floors[i].name = "Floor %d" % (i + 1)
		active_floor_index = clampi(active_floor_index, 0, floors.size() - 1)
		floor_changed.emit(active_floor_index)
		layout_changed.emit()

func find_room(room_id: String) -> LDRoom:
	for fl in floors:
		if fl.rooms.has(room_id):
			return fl.rooms[room_id]
	return null

func get_all_rooms() -> Array[LDRoom]:
	var result: Array[LDRoom] = []
	for fl in floors:
		for r: LDRoom in fl.rooms.values():
			result.append(r)
	return result

func notify_changed() -> void:
	layout_changed.emit()

func duplicate_layout() -> LDLayout:
	var copy := LDLayout.new()
	copy.building_name = building_name
	copy.grid_size = grid_size
	copy.generation_seed = generation_seed
	copy.metadata = metadata.duplicate(true)
	copy.floors.clear()
	for fl in floors:
		copy.floors.append(fl.duplicate_floor())
	copy.stairwells.clear()
	for st in stairwells:
		copy.stairwells.append(st.duplicate_stairwell())
	copy.active_floor_index = active_floor_index
	return copy

func to_dict() -> Dictionary:
	var fl_arr: Array = []
	for fl in floors:
		fl_arr.append(fl.to_dict())
	var st_arr: Array = []
	for st in stairwells:
		st_arr.append(st.to_dict())
	return {
		"building_name": building_name,
		"grid_size": grid_size,
		"generation_seed": generation_seed,
		"active_floor_index": active_floor_index,
		"floors": fl_arr,
		"stairwells": st_arr,
		"metadata": metadata,
	}

static func from_dict(data: Dictionary) -> LDLayout:
	var layout := LDLayout.new()
	layout.building_name = data.get("building_name", "Complex_A")
	layout.grid_size = float(data.get("grid_size", 1.0))
	layout.generation_seed = int(data.get("generation_seed", 12345))
	layout.metadata = data.get("metadata", {})
	layout.floors.clear()
	var fl_arr: Array = data.get("floors", [])
	for fl_data: Dictionary in fl_arr:
		layout.floors.append(LDFloor.from_dict(fl_data))
	if layout.floors.is_empty():
		layout.floors.append(LDFloor.new(0, 0.0, 3.2))
	layout.stairwells.clear()
	var st_arr: Array = data.get("stairwells", [])
	for st_data: Dictionary in st_arr:
		layout.stairwells.append(LDStairwell.from_dict(st_data))
	layout.active_floor_index = clampi(int(data.get("active_floor_index", 0)), 0, layout.floors.size() - 1)
	return layout

func save_to_json_file(file_path: String) -> Error:
	var f := FileAccess.open(file_path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	var d := to_dict()
	var json_str := JSON.stringify(d, "\t")
	f.store_string(json_str)
	f.close()
	return OK

static func load_from_json_file(file_path: String) -> LDLayout:
	if not FileAccess.file_exists(file_path):
		printerr("File does not exist: ", file_path)
		return null
	var f := FileAccess.open(file_path, FileAccess.READ)
	if f == null:
		return null
	var txt := f.get_as_text()
	f.close()
	var json := JSON.new()
	var err := json.parse(txt)
	if err != OK:
		printerr("Failed to parse JSON in ", file_path, ": ", json.get_error_message())
		return null
	if typeof(json.data) != TYPE_DICTIONARY:
		printerr("Root JSON in ", file_path, " is not a Dictionary")
		return null
	return LDLayout.from_dict(json.data)
