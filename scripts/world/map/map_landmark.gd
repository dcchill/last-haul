@tool
class_name MapLandmark
extends MapPiece
## A named position used by tests and review captures.

@export var id := ""

func _preview() -> Node3D:
	return marker(Color(0.9, 0.4, 1.0), Vector3(0.15, 1.2, 0.15))

func emit(zone: Zone) -> void:
	zone.landmarks[id] = zone._rel_xform(self).origin

func _get_configuration_warnings() -> PackedStringArray:
	return PackedStringArray(["No id set."]) if id == "" else PackedStringArray()
