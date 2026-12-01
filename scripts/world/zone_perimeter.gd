class_name ZonePerimeter
extends ZoneOutdoor
## Map 01: MedTac Outbreak Perimeter. A walled hospital campus, a quarantined
## neighborhood, an office park and a strip of city blocks around Central Avenue.
## The geography is the scene at SCENE, edited in Godot (see docs/map_editing.md).
## Raids vary the insertion, loot, infected and the storm drain.
## Coordinates: x = east, -z = north, meters. Ground at y = 0. 700 x 420 m.

const SCENE := "res://scenes/maps/outbreak_perimeter/outbreak_perimeter.tscn"
const BOUNDS := Rect2(-350, -210, 700, 420)
const INSERTION_IDS := ["west_woods", "nw_treeline", "county_road", "south_fence", "east_ring"]
## Insertion names. Positions are MapInsertion nodes in the scene.
const INSERTIONS := [
	{"id": "west_woods", "name": "West Woods"},
	{"id": "nw_treeline", "name": "Northwest Treeline"},
	{"id": "county_road", "name": "Old County Road"},
	{"id": "south_fence", "name": "South Fence Line"},
	{"id": "east_ring", "name": "East Ring Road"},
]

const TITLE := "MedTac Outbreak Perimeter"
const BRIEF := "Zone: MedTac Outbreak Perimeter (Quarantine Zone 3). A walled hospital campus, a fenced-off neighborhood, an office park and city blocks, abandoned mid-evacuation."

static func insertion_title(id: String) -> String:
	for ins in INSERTIONS:
		if ins.id == id:
			return ins.name
	return id.capitalize()

## Briefing lines about the ways out, for the hub.
static func exit_lines(c: Dictionary) -> Array:
	var lines := [
		"Known exits: North Avenue Checkpoint and South Avenue Barricade. Signal at the beacon and hold the zone for 12 s. The beacon is loud.",
		"Conditional exit: MedTac Helipad on the hospital roof. It needs campus power from the utility-yard switchgear, and the switchgear needs a Relay Fuse. The 20 s call is very loud.",
	]
	if c.drain and c.drain_known:
		lines.append("Survivor intel: the west storm drain past the neighborhood fence is open. Quick and quiet, but it's in the far southwest.")
	elif Profile.has_discovery("survivor_diary"):
		lines.append("The west storm drain is flooded this time.")
	else:
		lines.append("No intel on alternative routes.")
	return lines

func districts() -> Array:
	return ZoneGrade.PERIMETER_DISTRICTS

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	name = "ZonePerimeter"
	display_name = TITLE
	bounds = BOUNDS
	nav_height = 26.0
	discovery_notes = {
		"substation_manual": "Campus power: a Relay Fuse in the utility-yard switchgear (SE corner of the campus) restores the helipad beacon.",
		"survivor_diary": "Survivor diary: the west storm drain past the neighborhood fence leads out under the wire.",
	}
	build_outdoor(rng_, conditions_, INSERTION_IDS[0])
