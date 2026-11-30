@tool
class_name MapSign
extends Label3D
## Sign text with an optional backing plate.

@export var plate := "metal_white":
	set(v):
		plate = v
		_rebuild()
## Plate width and height in meters. Zero for painted text.
@export var plate_size := Vector2.ZERO:
	set(v):
		plate_size = v
		_rebuild()

var _plate: MeshInstance3D

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(_plate):
		_plate.free()
	if plate_size == Vector2.ZERO:
		return
	var mk := MeshKit.new()
	mk.box(plate, Vector3(0, 0, -0.02), Vector3(plate_size.x, plate_size.y, 0.03))
	_plate = mk.build_instance()
	_plate.visibility_range_end = visibility_range_end
	add_child(_plate, false, Node.INTERNAL_MODE_FRONT)
	if Engine.is_editor_hint():
		_plate.owner = self
