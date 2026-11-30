@tool
class_name MapMachineSite
extends MapPiece
## Makes a thermal machine here, such as an existing campfire or generator prop.

@export var type := "campfire"

func _preview() -> Node3D:
	return marker(Color(1.0, 0.5, 0.1), Vector3(0.2, 1.4, 0.2))

func emit(zone: Zone) -> void:
	zone.machine_sites.append({"type": type, "pos": zone._rel_xform(self).origin, "building": ""})
