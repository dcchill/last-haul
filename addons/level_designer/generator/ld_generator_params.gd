class_name LDGeneratorParams
extends Resource
## Configuration parameters for procedural building and layout generation.

@export var seed_value: int = 12345
@export var building_name: String = "Research_Outpost"
@export var num_floors: int = 1
@export var building_width: float = 48.0 # meters
@export var building_depth: float = 36.0 # meters
@export var corridor_width: float = 2.0 # meters
@export var floor_height: float = 3.5 # meters

enum ArchitecturalStyle {
	OFFICE_COMPLEX,
	RESEARCH_FACILITY,
	MEDICAL_CLINIC,
	INDUSTRIAL_WAREHOUSE,
	MILITARY_BUNKER,
	MIXED_USE,
}

@export var style: int = ArchitecturalStyle.RESEARCH_FACILITY

enum WingLayout {
	CENTRAL_SPINE, # Long central corridor with rooms branching left/right
	CENTRAL_HUB,   # Large central lobby with wings extending outward
	COURTYARD,     # Ring corridor around an open central area
	L_SHAPE,       # Two perpendicular wings
	H_SHAPE,       # Two parallel wings joined by cross-corridor
	ORGANIC,       # Flexible cluster-based layout
}

@export var wing_layout: int = WingLayout.CENTRAL_SPINE

@export var target_room_count: int = 16
@export var min_room_size: Vector2 = Vector2(4.0, 4.0)
@export var max_room_size: Vector2 = Vector2(8.0, 10.0)
@export var density: float = 0.8 # 0.2 to 1.0
@export var connect_loops_ratio: float = 0.25 # Ratio of extra loops added to corridor graph
@export var multi_floor_stairwells: int = 2

# Room weight probabilities for the chosen style
func get_room_type_weights() -> Dictionary:
	match style:
		ArchitecturalStyle.RESEARCH_FACILITY:
			return {
				"entrance": 1,
				"lab": 5,
				"biolab": 3,
				"office": 3,
				"storage": 3,
				"server": 2,
				"security": 1,
				"break": 2,
				"restroom": 2,
				"utility": 2,
			}
		ArchitecturalStyle.OFFICE_COMPLEX:
			return {
				"entrance": 1,
				"office": 7,
				"meeting": 3,
				"break": 2,
				"restroom": 2,
				"storage": 2,
				"security": 1,
				"utility": 1,
			}
		ArchitecturalStyle.MEDICAL_CLINIC:
			return {
				"entrance": 1,
				"medical": 6,
				"office": 3,
				"lab": 2,
				"storage": 3,
				"restroom": 2,
				"break": 1,
				"utility": 1,
			}
		ArchitecturalStyle.MILITARY_BUNKER:
			return {
				"entrance": 1,
				"security": 4,
				"armory": 3,
				"storage": 4,
				"server": 2,
				"office": 2,
				"utility": 3,
				"restroom": 1,
			}
		_:
			return {
				"entrance": 1,
				"office": 4,
				"lab": 3,
				"storage": 3,
				"security": 1,
				"break": 1,
				"restroom": 2,
				"utility": 2,
			}
