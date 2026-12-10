class_name ZoneWoodlands
extends ZoneOutdoor
## Cades Cove and the ridges around it, at true scale from USGS survey data
## (see DemTerrain).

const SCENE := "res://scenes/maps/woodlands/woodlands.tscn"
const TITLE := "Woodlands"
const BRIEF := "A mountain cove and the Smoky Mountain ridges around it, ten kilometres by sixteen. No extraction points are available."
## The surveyed ground; matches DemTerrain.extent().
const BOUNDS := Rect2(-4500, -7000, 10000, 16200)
const MAP_IMAGE := "res://assets/terrain/woodlands_map.png"
## The shared outdoor fog is tuned for streets; thinned so the ridges can be seen.
const FOG_SCALE := 0.03
const INSERTION_IDS := ["woodlands_northwest", "woodlands_northeast", "woodlands_southeast", "woodlands_southwest"]
const INSERTION_TITLES := {
	"woodlands_northwest": "Northwest Ridge",
	"woodlands_northeast": "Northeast Slope",
	"woodlands_southeast": "Southeast Valley",
	"woodlands_southwest": "Southwest Uplands",
}

var terrain: DemTerrain

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	display_name = TITLE
	bounds = BOUNDS
	terrain = get_node("Terrain")
	build_outdoor(rng_, conditions_, INSERTION_IDS[0])
	grade.base_density *= FOG_SCALE
	map_data.backdrop = load(MAP_IMAGE)
	# The chosen insertion first: its surroundings are built before the player arrives.
	var spots: Array[Vector3] = [player_spawn.origin]
	for ins in insertions:
		if ins.id != insertion_id:
			spots.append(ins.pos)
	terrain.prime(spots)
