class_name ZoneEverglades
extends ZoneOutdoor
## Map 02: Blackwater Everglades. A Gulf-coast fishing camp that became an unofficial
## way out: a cold-store depot, two shack clusters across tidal rivers, a mangrove
## island and wrecked boats, with cypress swamp, mangrove shores and two lakes to the west and
## south. The geography is the scene at SCENE, generated once by tools/maps/everglades (the
## wilds by tools/maps/everglades_wilds) and hand-editable. Raids vary the insertion, loot, infected
## and whether the airboat is there.
## Coordinates: x = east, -z = north, meters. Land at y = 0. 625 x 625 m.
## Layout and brief: docs/development/River Map/brief.md.

const SCENE := "res://scenes/maps/everglades/everglades.tscn"
const BOUNDS := Rect2(-412.1, -187.5, 625.0, 625.0)
const INSERTION_IDS := ["sw_grove", "highway_north", "highway_south", "north_beach", "se_grove", "lake_camp"]
## Insertion names. Positions are MapInsertion nodes in the scene.
const INSERTIONS := [
	{"id": "sw_grove", "name": "Southwest Palm Grove"},
	{"id": "highway_north", "name": "Highway, North End"},
	{"id": "highway_south", "name": "Highway, South End"},
	{"id": "north_beach", "name": "North Beach"},
	{"id": "se_grove", "name": "Southeast Palm Grove"},
	{"id": "lake_camp", "name": "Southern Lakes"},
]
## Water surface, as the terrain scene sets it.
const WATER_LEVEL := -0.3
## Weather that can't happen on a subtropical coast.
const BANNED_CLIMATES := ["hard_frost", "snowstorm"]
const TITLE := "Blackwater Everglades"
const BRIEF := "Zone: Blackwater Everglades. A Gulf-coast fishing camp that people used to get out past the cordon: a cold-store depot, shack clusters across tidal rivers and boats that never made it. Deep water can be swum. The infected stay out of it."

## Water on the raid map.
## Opaque, so overlapping channels and the sea read as one body.
const MAP_WATER := Color(0.17, 0.25, 0.27)

## Rect is (x, z) on the ground plane.
const DISTRICTS := [
	{"rect": Rect2(-213, -48, 82, 96), "mood": "depot"},
	{"rect": Rect2(-120, -187, 120, 105), "mood": "coast"},
	{"rect": Rect2(10, -105, 175, 120), "mood": "coast"},
	{"rect": Rect2(-213, 70, 380, 117), "mood": "swamp"},
	{"rect": Rect2(-110, -90, 120, 100), "mood": "swamp"},
	# The wilds: cypress swamp to the west, mangrove and lakes to the south.
	{"rect": Rect2(-412, -187, 199, 625), "mood": "swamp"},
	{"rect": Rect2(-213, 187, 426, 251), "mood": "swamp"},
]

static func insertion_title(id: String) -> String:
	for ins in INSERTIONS:
		if ins.id == id:
			return ins.name
	return id.capitalize()

## Briefing lines about the ways out, for the hub.
static func exit_lines(c: Dictionary) -> Array:
	return [
		"Known exits: the north and south ends of the coast highway. Signal at the beacon and hold the zone for 12 s. The beacon is loud. If you come in by one end of the road, that end is sealed behind you.",
		"Radio chatter: a fuelled airboat is waiting at the southeast landing. The engine will be heard across the whole river." if c.get("airboat", false) else "No word of a boat this time.",
		"Footbridges, the highway bridge and a few shallow fords are the only dry or wading crossings. The infected won't follow you into deep water.",
	]

func districts() -> Array:
	return DISTRICTS

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	name = "ZoneEverglades"
	display_name = TITLE
	bounds = BOUNDS
	nav_height = 18.0
	discovery_notes = {}
	# The highway end you came in by is sealed behind you.
	var entry := String(conditions_.get("insertion", INSERTION_IDS[0]))
	conditions_["exit_north"] = entry != "highway_north"
	conditions_["exit_south"] = entry != "highway_south"
	if not conditions_.get("airboat", false):
		var boat := get_node_or_null("Dressing/Mooring/Airboat")
		if boat != null:
			boat.free()
	_map_rivers()
	build_outdoor(rng_, conditions_, INSERTION_IDS[0])

## Draws the river channels on the raid map, before the terrain piece is dropped.
func _map_rivers() -> void:
	for terrain: MapRiverTerrain in find_children("*", "Node3D", true, false).filter(func(n): return n is MapRiverTerrain):
		var origin := _rel_xform(terrain).origin
		for c: RiverChannel in terrain.channels():
			var pts := PackedVector2Array()
			for p in c.outline_points():
				pts.append(p + Vector2(origin.x, origin.z))
			map_data.shapes.append({"points": pts, "width": c.width, "color": MAP_WATER, "filled": c.filled})
