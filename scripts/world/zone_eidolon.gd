class_name ZoneEidolon
extends ZoneOutdoor
## Map 04: Eidolon Systems Regional Headquarters. A corporate campus in wetland
## forest, and — one level below it — the Eidolon Substructure: the live AI core,
## the flooded depot and the flickering east ring. The geography is the scene at
## SCENE, generated from tools/maps/eidolon.
## Coordinates: x = east, -z = north, metres. Surface at y = 0, substructure floor
## at -7. Plan: docs/development/eidolon/.

const SCENE := "res://scenes/maps/eidolon/eidolon.tscn"
const BOUNDS := Rect2(0.0, 0.0, 520.0, 470.0)
const TITLE := "Eidolon HQ"
const INSERTION_IDS := ["treeline", "north_gate", "south_road"]
const INSERTIONS := [
	{"id": "treeline", "name": "West Treeline"},
	{"id": "north_gate", "name": "North Vehicle Gate"},
	{"id": "south_road", "name": "South Road"},
]
const BRIEF := "Zone: Eidolon HQ. A dead AI corporation's campus: offices, a prototype hall and a security block above, and one level below, the substructure — a flooded depot, a flickering east ring and the still-live AI core. The surface is for keys. The payoff is underground."

## Districts: the campus reads as cool concrete and glass over wetland green; the
## underground overrides by room mood (sub_dark/sub_flicker via recipes), and the
## rooms themselves carry "interior"/"contaminated"/"clinical" moods from recipes.
const DISTRICTS := [
	{"rect": Rect2(0, 0, 520, 470), "mood": "campus"},
]

## Where the player starts while the map has no MapInsertion nodes. Set by the generator.
@export var dev_spawn := Transform3D.IDENTITY

func districts() -> Array:
	return DISTRICTS

## Briefing lines about the ways out, for the hub.
static func exit_lines(_c: Dictionary) -> Array:
	return [
		"Known exits: the Quiet Pocket on the west rim, the East Fence beside R&D, and the Road End past the security ramp bay. The substructure lift only runs once power is restored at the cooling-room switchgear, underground.",
		"The campus is ringed by dense swamp forest. Two ways down exist: the stair from the parking garage, and the vehicle ramp through Security Operations. The ramp is guarded.",
		"The boardroom key opens the security cache underground. The security-room key is in the ramp bay. The prototype room needs its key from R&D and power from the cooling room.",
	]

## The bake volume must reach the substructure floor: the base starts at -2.0
## (zone.gd:95), the substructure floor is -7 with its slab below that.
func nav_aabb() -> AABB:
	return AABB(Vector3(bounds.position.x - 4.0, -9.0, bounds.position.y - 4.0), Vector3(bounds.size.x + 8.0, nav_height + 11.0, bounds.size.y + 8.0))

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	name = "ZoneEidolon"
	display_name = TITLE
	bounds = BOUNDS
	nav_height = 20.0
	player_spawn = dev_spawn
	discovery_notes = {}
	build_outdoor(rng_, conditions_, INSERTION_IDS[0])
