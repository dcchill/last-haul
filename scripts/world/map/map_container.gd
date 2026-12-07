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

## A wear level ("abandoned") rematerials the prop onto the PBR library; empty keeps its look.
@export var remat := ""

func emit(zone: Zone) -> void:
	var lc := zone.container_at(host(zone), kind, host_xform(zone), label, table)
	if remat != "" and lc != null:
		lc.remat = remat
		PbrRemat.apply(lc.get_parent(), remat)

func _get_configuration_warnings() -> PackedStringArray:
	var out := kind_problem(kind)
	if not table in loot_table_names():
		out.append("Unknown loot table: %s" % table)
	return out
