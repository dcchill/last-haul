@tool
class_name MapKit
extends MapPiece
## Architecture kit modules and kit props for one room (data/kit.json, KitLib), merged
## into one mesh per material at raid start. `items` are [module, Transform3D, options]
## relative to this piece; options as in KitLib (wear, solid, lights, swap). Written by
## generators (tools/maps/eidolon/realism.gd); a hand-edited list works the same way.

@export var items: Array = []:
	set(v):
		items = v
		refresh()
## World height of the floor these modules stand on, for the dirt line of worn materials.
@export var floor_y := 0.0
## Draw distance of a piece that is not inside a MapBuilding; 0 draws at any distance.
## Its shadows stay on.
@export var draw_range := 0.0

func _preview() -> Node3D:
	if items.is_empty():
		return null
	return KitLib.merge(items)

## Draw range and shadows of a merged kit node; a range of 0 is outdoors.
static func settle(node: Node3D, range_end: float) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = range_end
		mi.visibility_range_end_margin = 10.0 if range_end > 0.0 else 0.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		# Inside a building the shell already shadows the room from the sun, as for the
		# merged furniture (MapBuilding.finish).
		if range_end > 0.0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func emit(zone: Zone) -> void:
	if items.is_empty():
		return
	var node := KitLib.merge(items, floor_y)
	node.name = String(name)
	settle(node, MapBuilding.INTERIOR_RANGE if building() != null else 0.0)
	if building() == null and draw_range > 0.0:
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			mi.visibility_range_end = draw_range
			mi.visibility_range_end_margin = 10.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	var h := host(zone)
	h.add_child(node)
	node.transform = host_xform(zone)
