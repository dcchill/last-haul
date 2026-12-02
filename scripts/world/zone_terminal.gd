class_name ZoneTerminal
extends ZoneOutdoor
## Map 03: Shipping Terminal. A highway through forest, the Customs Gate and a container
## port on the water. The geography is the scene at SCENE, generated from
## tools/maps/terminal/layout.gd.
## Coordinates: x = east, -z = north, meters. Land at y = 0. 462.5 x 400 m.
## Plan and progress: docs/development/Terminal Map/.

## Sky light over the shared overcast, by day and at dusk.
const AMBIENT_GAIN := [1.4, 1.9]
## Depth-fog multiplier over the shared outdoor fog, by day and at dusk, because this is a long-range map.
const FOG_GAIN := [0.45, 0.65]
## Sun multiplier over the shared sky look, by day and at dusk.
const SUN_GAIN := [2.0, 1.45]
const SCENE := "res://scenes/maps/shipping_terminal/shipping_terminal.tscn"
const BOUNDS := Rect2(-231.25, -200.0, 462.5, 400.0)
const TITLE := "Shipping Terminal"
const INSERTION_IDS := ["highway", "south_boat", "forest"]
## Insertion names. Positions are MapInsertion nodes in the scene.
const INSERTIONS := [
	{"id": "highway", "name": "Highway, East of the Pile-up"},
	{"id": "south_boat", "name": "South Freighter"},
	{"id": "forest", "name": "West Forest"},
]
const BRIEF := "Zone: Shipping Terminal. A container port behind a customs gate, cut off from the coast highway by forest and a derailed train. Two freighters are still moored; one has a helipad. The scavengers hold the old port-authority block."

## Rect is (x, z) on the ground plane. The port sits in cold sea mist, so its sodium
## lamps read warm against it; the forest north of the fence is damper and greener.
const DISTRICTS := [
	{"rect": Rect2(-231, -200, 462, 140), "mood": "pines"},
	{"rect": Rect2(-231, -25, 462, 225), "mood": "harbor"},
	{"rect": Rect2(-170, 150, 150, 50), "mood": "coast"},
	{"rect": Rect2(60, 85, 175, 30), "mood": "coast"},
]

## The sea on the raid map, as world (x, z) points. Set by the generator.
@export var sea_outline := PackedVector2Array()
@export var sea_color := Color(0.17, 0.25, 0.27)
## Barriers on the raid map, as Zone.map_data shapes. Set by the generator.
@export var map_shapes: Array[Dictionary] = []
## Where the player starts while the map has no MapInsertion nodes.
@export var dev_spawn := Transform3D.IDENTITY

static func insertion_title(id: String) -> String:
	for ins in INSERTIONS:
		if ins.id == id:
			return ins.name
	return id.capitalize()

## Briefing lines about the ways out, for the hub.
static func exit_lines(_c: Dictionary) -> Array:
	return [
		"Known exits: the Highway Roadblock at the west end of the coast road, the West Gate in the port's west fence, and the helipad on the east freighter. Signal at the beacon and hold the zone. The helipad call is very loud.",
		"The Customs Gate is the only way between the forest and the port. The north fence, east fence and derailed train are too tall to climb.",
		"The quay is too high to climb from the water except at ladders. Swimming is a last resort.",
	]

func districts() -> Array:
	return DISTRICTS

## The shared overcast sky, with a lower sun off the water so the container stacks and
## warehouses throw long shadows and stand apart, and more sky light in the shade: the
## open concrete and steel otherwise flatten into one dark mass. Lighter fog for long sight lines and stronger day sun.
func _environment() -> void:
	super._environment()
	var late: bool = conditions.get("time", "day") == "dusk"
	var sun := get_node("Sun") as DirectionalLight3D
	sun.rotation_degrees = Vector3(-26, -154, 0) if not late else Vector3(-9, -112, 0)
	sun.light_energy *= SUN_GAIN[int(late)]
	sun.light_color = sun.light_color.lerp(Color(1.0, 0.86, 0.66), 0.35)
	for child in get_children():
		if child is WorldEnvironment:
			var env: Environment = (child as WorldEnvironment).environment
			env.tonemap_exposure = 1.18
			env.adjustment_contrast = 1.1
			# Apply fog gain to environment fog density
			env.fog_density *= FOG_GAIN[int(late)]
			# Also scale the base density that ZoneGrade will use
			grade.base_density *= FOG_GAIN[int(late)]
			env.ambient_light_energy *= AMBIENT_GAIN[int(late)]
	grade.base_ambient *= AMBIENT_GAIN[int(late)]

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	name = "ZoneTerminal"
	display_name = TITLE
	bounds = BOUNDS
	nav_height = 18.0
	player_spawn = dev_spawn
	discovery_notes = {}
	map_data.shapes.append({"points": sea_outline, "width": 1.0, "color": sea_color, "filled": true})
	map_data.shapes.append_array(map_shapes)
	build_outdoor(rng_, conditions_, INSERTION_IDS[0])
