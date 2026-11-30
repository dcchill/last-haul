@tool
class_name MapLoose
extends MapPiece
## A loose item that may lie here this raid.

## An item id from data/items.json or a loot table.
@export var item := "":
	set(v):
		item = v
		update_configuration_warnings()
@export_range(0.0, 1.0) var chance := 1.0

func _preview() -> Node3D:
	return marker(Color(0.3, 0.9, 1.0), Vector3(0.15, 0.15, 0.15))

func emit(zone: Zone) -> void:
	zone.loose(host(zone), host_xform(zone).origin, item, chance)

func _get_configuration_warnings() -> PackedStringArray:
	if item == "":
		return ["No item or loot table set."]
	return []
