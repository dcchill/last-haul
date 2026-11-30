@tool
class_name MapRegion
extends MapPiece
## A rectangle drawn on the raid map, centred on this node: a tinted area or a road.

@export_enum("area", "road") var type := "area"
@export var title := ""
@export var size := Vector2(10, 10):
	set(v):
		size = v
		refresh()
@export var color := Color(0.5, 0.7, 0.5, 0.15):
	set(v):
		color = v
		refresh()

func _preview() -> Node3D:
	return outline(size, Color(color, 1.0) if type == "area" else Color(0.6, 0.6, 0.6), 0.3)

func emit(zone: Zone) -> void:
	var r := zone.flat_rect(zone._rel_xform(self), Rect2(-size * 0.5, size))
	if type == "road":
		zone.map_data.roads.append(r)
	else:
		zone.area(title, r, color)
