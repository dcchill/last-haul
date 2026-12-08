@tool
class_name MapSearch
extends MapPiece
## Makes something already drawn on the map searchable. It adds no model and no collision,
## only the interaction box, which stands on this piece and should be a little larger than
## the thing so the interaction ray meets it first.

@export var label := "Drawer"
## Loot table from data/loot_tables.json.
@export var table := "office_desk":
	set(v):
		table = v
		update_configuration_warnings()
@export var size := Vector3(1.0, 1.0, 1.0):
	set(v):
		size = v
		refresh()
@export var locked := false

func _preview() -> Node3D:
	return marker(Color(0.3, 0.9, 1.0, 0.25), size)

func emit(zone: Zone) -> void:
	zone.search_at(host(zone), host_xform(zone), size, label, table, locked)

func _get_configuration_warnings() -> PackedStringArray:
	return [] if table in loot_table_names() else PackedStringArray(["Unknown loot table: %s" % table])
