class_name ZoneWoodlands
extends ZoneOutdoor
## Cades Cove and the ridges around it, at true scale from USGS survey data
## (see DemTerrain).

const SCENE := "res://scenes/maps/woodlands/woodlands.tscn"
const TITLE := "Woodlands"
const BRIEF := "Follow the old JCC relief route from the relay to the timber mill and the eastern trading street. Exploration only. No extraction points are available."
const BOUNDS := DemTerrain.PLAY
const MAP_IMAGE := "res://assets/terrain/woodlands_map.png"
## The shared outdoor fog is tuned for streets; thinned so the ridges can be seen.
const FOG_SCALE := 0.107
const INSERTION_IDS := ["woodlands_northwest", "woodlands_northeast", "woodlands_southeast", "woodlands_southwest"]
const INSERTION_TITLES := {
	"woodlands_northwest": "Northwest Ridge",
	"woodlands_northeast": "Northeast Slope",
	"woodlands_southeast": "Southeast Valley",
	"woodlands_southwest": "Southwest Uplands",
}

const STATION := preload("res://scripts/world/terrain/cove_station.gd")
var terrain: DemTerrain
var school: Node3D
var _night := 0.0

const FOREST_AMBIENCE_ENTER := 0.68
const FOREST_AMBIENCE_EXIT := 0.42

static func ambience_for_forest_cover(cover: float, previous_track: String = "") -> String:
	if previous_track == "forest_wind":
		return "forest_wind" if cover > FOREST_AMBIENCE_EXIT else "birds"
	return "forest_wind" if cover >= FOREST_AMBIENCE_ENTER else "birds"

func ambience_track_at(world_position: Vector3, previous_track: String = "") -> String:
	var local := terrain.to_local(world_position)
	return ambience_for_forest_cover(terrain.forest_at(local.x, local.z), previous_track)

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	display_name = TITLE
	bounds = BOUNDS
	terrain = get_node("Terrain")
	build_outdoor(rng_, conditions_, INSERTION_IDS[0])
	grade.base_density *= FOG_SCALE
	var chart := AtlasTexture.new()
	chart.atlas = load(MAP_IMAGE)
	var survey := terrain.survey_extent()
	var scale_px := chart.atlas.get_size()/survey.size
	chart.region = Rect2((bounds.position-survey.position)*scale_px,bounds.size*scale_px)
	chart.filter_clip = true
	map_data.backdrop = chart
	# The chosen insertion first: its surroundings are built before the player arrives.
	var spots: Array[Vector3] = [player_spawn.origin]
	for ins in insertions:
		if ins.id != insertion_id:
			spots.append(ins.pos)
	_env.tonemap_exposure = 1.36
	_env.adjustment_saturation = 1.02
	_env.adjustment_contrast = 1.025
	_env.glow_intensity = 0.2
	_env.glow_bloom = 0.015
	_env.volumetric_fog_length = 98.0
	_env.volumetric_fog_ambient_inject = 0.28
	_env.volumetric_fog_anisotropy = 0.43
	_env.ssao_radius = 0.84
	_env.ssao_intensity = 1.45
	_sun.directional_shadow_blend_splits = true
	_sun.light_volumetric_fog_energy = 0.66
	var climate: Dictionary = conditions_.get("climate",{})
	if climate.get("precip","") == "rain":
		terrain.rain = float(climate.get("precip_rate",0.0))
	var settlements := preload("res://scripts/world/terrain/cove_settlements.gd").new()
	add_child(settlements)
	settlements.build(self)
	preload("res://scripts/world/terrain/cove_plan.gd").new().build(self)
	preload("res://scripts/world/terrain/cove_backcountry.gd").new().build(self)
	terrain.prime(spots)
	var station := STATION.new()
	add_child(station)
	station.build(terrain)
	landmarks["station_07"] = terrain.OFFICE
	bld("HELIX • Station 07",Rect2(terrain.OFFICE.x-2.4,terrain.OFFICE.z-2.0,4.8,4.0))
	for insertion in insertions:
		var post := STATION.new()
		add_child(post)
		post.build(terrain,insertion)

func sun_height() -> float:
	return 0.8

func light_for_hour(hour: float) -> void:
	_night = DayCycle.darkness(hour)
	super.light_for_hour(hour)

func adjust_look(look: Dictionary, late: float) -> void:
	# Preserve the common weather attenuation and the night palette.
	var daylight := 1.0-late
	look.sun_energy *= 1.45+daylight*2.75
	look.ambient *= 1.54+daylight*1.12
	look.ambient_gain *= 1.15
	look.sun_color = (look.sun_color as Color).lerp(Color(1.0,0.90,0.74),daylight*0.68)
	look.shadow_blur *= 0.64
	look.sun_disc_radius = 0.54
	look.sun_disc_strength *= 4.0
	look.glow_strength *= 1.5
	look.sun_scatter *= 0.53
	var clear: bool = conditions.get("weather","clear") == "clear" and conditions.get("climate",{}).get("precip","") == ""
	if clear:
		look.cloud_color = (look.cloud_color as Color).lerp(Color(0.67,0.76,0.85),daylight)
		look.belly_color = (look.belly_color as Color).lerp(Color(0.53,0.64,0.74),daylight)
		look.gap_color = (look.gap_color as Color).lerp(Color(0.97,0.94,0.87),daylight)
	# Keep a cool, diffuse sky above the trees after direct light falls below the ridges.
	var dusk := late*(1.0-_night)
	look.ambient_gain *= 1.0+1.65*dusk+0.58*_night
	look.ambient *= 1.0+0.88*dusk
	look.cloud_color = (look.cloud_color as Color).lerp(Color(0.43,0.49,0.59),dusk)
	look.belly_color = (look.belly_color as Color).lerp(Color(0.30,0.34,0.42),dusk)
	look.gap_color = (look.gap_color as Color).lerp(Color(0.58,0.52,0.48),dusk)
	if clear and dusk > 0.0:
		# A low, warm key against blue skylight. Keep the shared horizon fade.
		look.sun_energy = lerpf(look.sun_energy, minf(look.sun_energy * 6.0, 4.4), dusk)
		look.sun_color = (look.sun_color as Color).lerp(Color(1.0,0.60,0.24),dusk)
		look.sun_scatter *= 1.0 - 0.82 * dusk
		look.cloud_color = (look.cloud_color as Color).lerp(Color(0.32,0.52,0.82),dusk)
		look.belly_color = (look.belly_color as Color).lerp(Color(0.24,0.31,0.48),dusk)
		look.glow_color = (look.glow_color as Color).lerp(Color(1.0,0.55,0.21),dusk)
		look.glow_strength += 1.9 * dusk
		look.band_strength += 1.6 * dusk
		look.sun_disc_color = (look.sun_disc_color as Color).lerp(Color(1.0,0.81,0.44),dusk)
		look.sun_disc_strength *= 1.0 + 5.0 * dusk
