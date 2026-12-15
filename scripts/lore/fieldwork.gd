extends RefCounted

const Evidence := preload("res://scripts/lore/evidence.gd")
const Sites := preload("res://scripts/lore/sites.gd")
const Station := preload("res://scripts/lore/field_station.gd")
const Receiver := preload("res://scripts/lore/receiver.gd")

static func dress(world: Node3D, map: String) -> void:
	if not Sites.PLACEMENTS.has(map):
		return
	var collection := Node3D.new()
	collection.name = "FieldRecords"
	world.add_child(collection)
	for key: String in Sites.PLACEMENTS[map]:
		var entries := []
		for row in Evidence.catalogue().values():
			if row.zone == map and row.site == key:
				entries.append(row)
		if entries.is_empty():
			push_error("Missing field records for " + key)
			continue
		var station := Station.new()
		station.transform = Sites.placement(world, map, key)
		collection.add_child(station)
		station.build(key, entries)

static func connect_player(stage: Node, world: Node3D) -> void:
	var collection := world.get_node_or_null("FieldRecords")
	if not collection:
		return
	var receiver := Receiver.new()
	receiver.name = "FieldReceiver"
	receiver.listener = stage.player
	receiver.stations = collection.get_children()
	for station in receiver.stations:
		station.screen = stage.inventory_ui
	stage.add_child(receiver)
