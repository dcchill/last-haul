@tool
class_name MapContainer
extends MapPiece
## Searchable furniture, a crate or a vehicle.

@export var kind := "crate":
	set(v):
		kind = v
		refresh()
## Name shown to the player.
@export var label := "Crate"
## Loot table from data/loot_tables.json.
@export var table := "crate":
	set(v):
		table = v
		update_configuration_warnings()

func _preview() -> Node3D:
	return prop_preview(kind)

func emit(zone: Zone) -> void:
	zone.container_at(host(zone), kind, host_xform(zone), label, table)

func _get_configuration_warnings() -> PackedStringArray:
	var out := kind_problem(kind)
	if not table in loot_table_names():
		out.append("Unknown loot table: %s" % table)
	return out
