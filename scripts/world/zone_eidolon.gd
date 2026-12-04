class_name ZoneEidolon
extends ZoneOutdoor
## Map 04: Eidolon Systems Regional Headquarters. A corporate campus in wetland
## forest, and one level below it the Eidolon Substructure: the live AI core, the
## flooded depot and the flickering east ring. The geography is the scene at SCENE,
## generated from tools/maps/eidolon.
## Coordinates: x = east, -z = north, metres. Surface at y = 0, substructure floor
## at -8. Brief: docs/development/eidolon/brief.md.

const SCENE := "res://scenes/maps/eidolon/eidolon.tscn"
const BOUNDS := Rect2(0.0, 0.0, 360.0, 360.0)
const TITLE := "Eidolon HQ"
const INSERTION_IDS := ["treeline", "north_gate", "south_road"]
const INSERTIONS := [
	{"id": "treeline", "name": "West Treeline"},
	{"id": "north_gate", "name": "North Vehicle Gate"},
	{"id": "south_road", "name": "South Road"},
]
const BRIEF := "Zone: Eidolon HQ. A dead AI company's campus: headquarters, a research hall and a security block in the swamp forest, and one level below them the substructure, with a flooded depot, a flickering service ring and a core that is still running. The surface is for keys. The payoff is underground."

## Districts: cool concrete and glass over the campus, wet green over the wetland.
## Underground, the room recipes set the mood.
const DISTRICTS := [
	{"rect": Rect2(60, 20, 300, 340), "mood": "campus"},
	{"rect": Rect2(-40, 190, 150, 210), "mood": "swamp"},
]

## Where the player starts while the map has no MapInsertion nodes. Set by the generator.
@export var dev_spawn := Transform3D.IDENTITY

func districts() -> Array:
	return DISTRICTS

## Briefing lines about the ways out, for the hub.
static func exit_lines(_c: Dictionary) -> Array:
	return [
		"Known exits: the Quiet Pocket on the west rim, the track east of R&D, and the south end of the road past the security compound. The substructure lift runs only once power is restored at the cooling-room switchgear.",
		"Two ways lead down: the stair house east of the parking garage, and the vehicle ramp inside the Security Operations compound.",
		"The security cache underground opens with a key last seen on the boardroom table. The security room's key stayed with the duty officer. The prototype room's key is in the R&D hall.",
	]

## The bake volume must reach under the substructure floor.
func nav_aabb() -> AABB:
	return AABB(Vector3(bounds.position.x - 4.0, -10.0, bounds.position.y - 4.0), Vector3(bounds.size.x + 8.0, nav_height + 10.0, bounds.size.y + 8.0))

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	name = "ZoneEidolon"
	display_name = TITLE
	bounds = BOUNDS
	nav_height = 18.0
	player_spawn = dev_spawn
	discovery_notes = {}
	build_outdoor(rng_, conditions_, INSERTION_IDS[0])
