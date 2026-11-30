@tool
class_name MapInsertion
extends MapPiece
## A player insertion point. The player faces this node's -Z. Ids and names are in
## ZonePerimeter.INSERTIONS, because raids are planned before the map is loaded.

@export var id := "":
	set(v):
		id = v
		update_configuration_warnings()

func _preview() -> Node3D:
	var root := marker(Color(0.2, 0.6, 1.0), Vector3(0.5, 1.8, 0.5))
	var nose := marker(Color(0.2, 0.6, 1.0), Vector3(0.15, 0.15, 1.0))
	nose.position = Vector3(0, 0.6, -0.6)
	root.add_child(nose)
	return root

func emit(zone: Zone) -> void:
	var xf := zone._rel_xform(self)
	var yaw := rad_to_deg(xf.basis.get_euler().y)
	zone.insertions.append({"id": id, "name": ZonePerimeter.insertion_title(id), "pos": xf.origin, "yaw": yaw})

func _get_configuration_warnings() -> PackedStringArray:
	return PackedStringArray() if id in ZonePerimeter.INSERTION_IDS else PackedStringArray(["Unknown insertion id: %s" % id])
