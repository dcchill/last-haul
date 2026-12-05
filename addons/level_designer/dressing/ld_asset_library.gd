class_name LDAssetLibrary
extends Resource
## Asset registration catalog containing reusable 3D assets categorized for room dressing.

@export var library_name: String = "Default_Library"
@export var entries: Array[LDAssetEntry] = []

func add_entry(entry: LDAssetEntry) -> void:
	for i in range(entries.size()):
		if entries[i].id == entry.id:
			entries[i] = entry
			return
	entries.append(entry)

func get_entries_for_room(room_type: String, category_filter: String = "") -> Array[LDAssetEntry]:
	var result: Array[LDAssetEntry] = []
	for e in entries:
		if e.matches_room_type(room_type):
			if category_filter.is_empty() or e.category == category_filter:
				result.append(e)
	return result

## Creates a default placeholder asset library with standard furniture & lighting
static func create_default_library() -> LDAssetLibrary:
	var lib := LDAssetLibrary.new()
	lib.library_name = "Builtin_Placeholders"

	# Ceiling light
	var light := LDAssetEntry.new()
	light.id = "prop_light_ceiling"
	light.display_name = "Fluorescent Light"
	light.category = "lighting"
	light.ceiling_mounted = true
	light.dimensions = Vector3(1.2, 0.15, 0.3)
	light.placement_probability = 0.9
	lib.add_entry(light)

	# Office desk
	var desk := LDAssetEntry.new()
	desk.id = "prop_desk"
	desk.display_name = "Office Desk"
	desk.category = "furniture"
	desk.wall_alignment = true
	desk.allowed_room_types = PackedStringArray(["office", "security", "lab"])
	desk.dimensions = Vector3(1.6, 0.75, 0.8)
	desk.placement_probability = 0.8
	lib.add_entry(desk)

	# Chair
	var chair := LDAssetEntry.new()
	chair.id = "prop_chair"
	chair.display_name = "Office Chair"
	chair.category = "furniture"
	chair.allowed_room_types = PackedStringArray(["office", "meeting", "break", "security"])
	chair.dimensions = Vector3(0.6, 0.9, 0.6)
	chair.placement_probability = 0.8
	lib.add_entry(chair)

	# Filing cabinet / storage
	var cab := LDAssetEntry.new()
	cab.id = "prop_filing_cabinet"
	cab.display_name = "Filing Cabinet"
	cab.category = "storage"
	cab.wall_alignment = true
	cab.allowed_room_types = PackedStringArray(["office", "security", "storage"])
	cab.dimensions = Vector3(0.6, 1.4, 0.6)
	cab.placement_probability = 0.6
	lib.add_entry(cab)

	# Storage Rack
	var rack := LDAssetEntry.new()
	rack.id = "prop_metal_rack"
	rack.display_name = "Industrial Rack"
	rack.category = "storage"
	rack.wall_alignment = true
	rack.allowed_room_types = PackedStringArray(["storage", "warehouse", "utility", "armory", "lab"])
	rack.dimensions = Vector3(2.0, 2.2, 0.8)
	rack.placement_probability = 0.7
	lib.add_entry(rack)

	# Server Rack
	var server := LDAssetEntry.new()
	server.id = "prop_server_rack"
	server.display_name = "Server Rack"
	server.category = "equipment"
	server.wall_alignment = true
	server.allowed_room_types = PackedStringArray(["server", "security", "utility"])
	server.dimensions = Vector3(0.8, 2.1, 1.0)
	server.placement_probability = 0.8
	lib.add_entry(server)

	return lib
