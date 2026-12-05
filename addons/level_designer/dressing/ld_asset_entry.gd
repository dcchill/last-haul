class_name LDAssetEntry
extends Resource
## Defines metadata and placement rules for a registered 3D prop/asset scene.

@export var id: String = ""
@export var display_name: String = "Asset"
@export var scene_path: String = "" # Path to PackedScene .tscn or .glb
@export var category: String = "furniture" # furniture, equipment, lighting, clutter, storage
@export var dimensions: Vector3 = Vector3(1.0, 1.0, 1.0)
@export var allowed_room_types: PackedStringArray = PackedStringArray() # empty means all
@export var wall_alignment: bool = false # must align against a wall
@export var ceiling_mounted: bool = false
@export var placement_probability: float = 0.5
@export var min_clearance: float = 0.3 # meters

func matches_room_type(type: String) -> bool:
	if allowed_room_types.is_empty():
		return true
	return type in allowed_room_types
