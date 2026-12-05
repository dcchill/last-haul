class_name LDBuilderParams
extends Resource
## Configuration parameters for procedural 3D architectural meshing.

@export var wall_height: float = 3.2 # meters
@export var wall_thickness: float = 0.2 # meters
@export var floor_thickness: float = 0.2 # meters
@export var generate_ceilings: bool = true
@export var generate_trim: bool = true
@export var generate_collisions: bool = true
@export var generate_door_frames: bool = true
@export var generate_window_frames: bool = true
@export var baseboard_height: float = 0.12 # meters
@export var crown_molding_height: float = 0.10 # meters

# Materials (null uses built-in default material palettes)
@export var wall_material: Material = null
@export var floor_material: Material = null
@export var ceiling_material: Material = null
@export var trim_material: Material = null
@export var door_frame_material: Material = null
@export var glass_material: Material = null
