@tool
class_name MapProp
extends MapPiece
## A decorative prop. Props are batched into MultiMeshes at raid start.

## Prop kind, optionally with variant operations: "crate", "car_rust", "hatchback#rust".
@export var kind := "":
	set(v):
		kind = v
		refresh()
## Blocks movement and bullets.
@export var solid := true

func _preview() -> Node3D:
	return prop_preview(kind)

func emit(zone: Zone) -> void:
	zone.prop_at(kind, zone._rel_xform(self), solid)

func _get_configuration_warnings() -> PackedStringArray:
	return kind_problem(kind)
