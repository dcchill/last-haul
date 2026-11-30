@tool
class_name MapPoi
extends MapPiece
## A place name printed on the raid map.

@export var title := ""

func _preview() -> Node3D:
	return marker(Color(1.0, 0.9, 0.2), Vector3(0.3, 4.0, 0.3))

func emit(zone: Zone) -> void:
	var p := zone._rel_xform(self).origin
	zone.poi(title, Vector2(p.x, p.z))
