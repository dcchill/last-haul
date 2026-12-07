@tool
class_name MapFurniture
extends MapPiece
## Unsearchable furniture inside a building. Merged into the building's interior mesh.

@export var kind := "":
	set(v):
		kind = v
		refresh()
@export var solid := true
## A wear level ("abandoned") rematerials the prop onto the PBR library; empty keeps its look.
@export var remat := ""

func _preview() -> Node3D:
	return prop_preview(kind)

func emit(zone: Zone) -> void:
	var b := building()
	if b != null:
		b.furnish(kind, host_xform(zone), solid, remat)
	else:
		zone.prop_at(kind, zone._rel_xform(self), solid)

func _get_configuration_warnings() -> PackedStringArray:
	var out := kind_problem(kind)
	if is_inside_tree() and building() == null:
		out.append("Not inside a MapBuilding: it will be placed as an ordinary prop.")
	return out
