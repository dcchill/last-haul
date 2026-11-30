@tool
class_name MapCatalogContainer
extends MapPiece
## A searchable prop from data/props.json. Label, loot and locks come from the catalog.

@export var key := "":
	set(v):
		key = v
		refresh()
@export var variant := 0:
	set(v):
		variant = v
		refresh()

func _preview() -> Node3D:
	var d := PropRegistry.def(key)
	return null if d.is_empty() else prop_preview(PropRegistry.variant_kind(d, variant))

func emit(zone: Zone) -> void:
	zone.catalog_at(host(zone), key, host_xform(zone), variant)

func _get_configuration_warnings() -> PackedStringArray:
	var d := PropRegistry.def(key)
	if d.is_empty():
		return ["Unknown catalog prop: %s" % key]
	if not d.has("loot"):
		return ["%s is not searchable. Use a MapProp." % key]
	return []
