@tool
class_name MapInsertion
extends MapPiece
## A player insertion point. The player faces this node's -Z. Ids and names are in
## each zone class's INSERTIONS, because raids are planned before the map is loaded.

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
	zone.insertions.append({"id": id, "name": title_of(id), "pos": xf.origin, "yaw": yaw})

func _get_configuration_warnings() -> PackedStringArray:
	if id in preload("res://scripts/world/badlands/manifest.gd").INSERTIONS:
		return PackedStringArray()
	return PackedStringArray() if id in ZonePerimeter.INSERTION_IDS or id in ZoneEverglades.INSERTION_IDS or id in ZoneTerminal.INSERTION_IDS or id in ZoneEidolon.INSERTION_IDS or id in ZoneWoodlands.INSERTION_IDS else PackedStringArray(["Unknown insertion id: %s" % id])

static func title_of(of_id: String) -> String:
	if of_id in preload("res://scripts/world/badlands/manifest.gd").INSERTIONS:
		return preload("res://scripts/world/badlands/manifest.gd").INSERTIONS[of_id]
	if of_id in ZoneEverglades.INSERTION_IDS:
		return ZoneEverglades.insertion_title(of_id)
	if of_id in ZoneTerminal.INSERTION_IDS:
		return ZoneTerminal.insertion_title(of_id)
	if of_id in ZoneEidolon.INSERTION_IDS:
		return ZoneEidolon.INSERTIONS.filter(func(i): return i.id == of_id)[0].name
	if of_id in ZoneWoodlands.INSERTION_TITLES:
		return ZoneWoodlands.INSERTION_TITLES[of_id]
	if of_id in preload("res://scripts/world/whiteout/manifest.gd").insertion_ids():
		return of_id.capitalize()
	return ZonePerimeter.insertion_title(of_id)
