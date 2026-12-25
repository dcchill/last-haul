class_name ZoneWoodlands
extends ZoneOutdoor
## Cades Cove and the ridges around it, at true scale from USGS survey data
## (see DemTerrain).

const SCENE := "res://scenes/maps/woodlands/woodlands.tscn"
const TITLE := "Woodlands"
const BRIEF := "Follow the old JCC relief route from the relay to the timber mill and the eastern trading street. Exploration only. No extraction points are available."
const BOUNDS := DemTerrain.PLAY
const MAP_IMAGE := "res://assets/terrain/woodlands_map.png"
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
var district: Node3D
var lots: Dictionary:
	get: return district.index.lots if district else {}
var _dispatch: STATION
var _mist: FogMaterial
var _meadow_spill: Array[SpotLight3D] = []
# Channel samples in woodlands_features.json, clear of the occupied lots.
const POOLS := [Vector2(-2711.6,1095.2),Vector2(-2681.2,840.5),Vector2(2348.4,2221.7),
	Vector2(644.,419.5),Vector2(4113.9,-385.4)]

const FOREST_AMBIENCE_ENTER := 0.68
const FOREST_AMBIENCE_EXIT := 0.42

static func ambience_for_forest_cover(cover: float, previous_track: String = "") -> String:
	if previous_track == "forest_wind":
		return "forest_wind" if cover > FOREST_AMBIENCE_EXIT else "birds"
	return "forest_wind" if cover >= FOREST_AMBIENCE_ENTER else "birds"

func ambience_track_at(world_position: Vector3, previous_track: String = "") -> String:
	var local := terrain.to_local(world_position)
	var cover := terrain.forest_at(local.x, local.z)
	if atmosphere:
		if atmosphere.wet > .09 or atmosphere.wind > (4. if previous_track=="wind" else 5.):
			return "forest_wind" if cover > .42 else "wind"
		if grade.night > .55:
			return "crickets"
	return ambience_for_forest_cover(cover, previous_track)

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	display_name = TITLE
	bounds = BOUNDS
	terrain = get_node("Terrain")
	# Stream after the chase camera moves. Its initial origin is kilometres
	# from the preloaded insertion and would evict those trees immediately.
	terrain.process_priority = 1
	atmosphere = Regional.new(Regional.COVE,conditions_)
	build_outdoor(rng_, conditions_, INSERTION_IDS[0])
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
	var settlements := preload("res://scripts/world/terrain/cove_settlements.gd").new()
	add_child(settlements)
	settlements.build(self)
	var fidelity := preload("res://scripts/world/terrain/cove_fidelity.gd").new()
	fidelity.rural(settlements)
	_meadow_spill = settlements.get_node("Meadow Cabin").window_spill
	preload("res://scripts/world/terrain/cove_plan.gd").new().build(self)
	fidelity.rural(get_node("Valley"))
	preload("res://scripts/world/terrain/cove_backcountry.gd").new().build(self)
	# Include the field bench in the clearance map before any spawn tile streams.
	for insertion in insertions:
		var post := STATION.new()
		add_child(post)
		post.build(terrain,insertion)
	bld("HELIX • Station 07",Rect2(terrain.OFFICE.x-2.4,terrain.OFFICE.z-2.0,4.8,4.0))
	if "district-baseline" not in OS.get_cmdline_user_args():
		district = load("res://scripts/world/terrain/cove_district.gd").new()
		add_child(district)
		if not district.build(self,terrain):
			push_error("Woodlands district installation failed")
	terrain.prime(spots)
	_dispatch = STATION.new()
	add_child(_dispatch)
	_dispatch.build(terrain)
	landmarks["station_07"] = terrain.OFFICE

	if RenderingServer.get_current_rendering_method() == "forward_plus":
		_mist = FogMaterial.new()
		_mist.albedo = Color("b8c9ce")
		_mist.edge_fade = 2.4
		_mist.density = 0.
		for p: Vector2 in POOLS:
			var cloud := FogVolume.new()
			cloud.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
			cloud.material = _mist
			cloud.size = Vector3(42.,4.5,36.)
			cloud.position = Vector3(p.x,terrain.height_at(p.x,p.y)+.62,p.y)
			add_child(cloud)
	light_for_hour(DayCycle.start_hour(conditions))

func sun_height() -> float:
	return 0.8

func light_for_hour(hour: float) -> void:
	super.light_for_hour(hour)
	if terrain and atmosphere:
		terrain.apply_rain(atmosphere.wet)
		RenderingServer.global_shader_parameter_set(&"lh_cove_wet",atmosphere.wet)
		var daylight := (1.-grade.night)*(1.-grade.late*.48)*(1.-atmosphere.wet*.31)
		for light in _meadow_spill:
			light.light_energy = 1.74*daylight
		if _mist:
			var stillness := 1.-smoothstep(2.,6.,atmosphere.wind)
			var damp := smoothstep(.44,.92,atmosphere.humidity)
			_mist.density = (.002+.018*maxf(damp,atmosphere.wet)) * stillness * (1.+grade.late*.42)
		if _dispatch:
			_dispatch.set_rain(atmosphere.wet)

func update_visited(pos: Vector3) -> void:
	if district and district.discovery_area.has_point(Vector2(pos.x,pos.z)) \
			and not Rect2(-2172,248,57,85).has_point(Vector2(pos.x,pos.z)):
		district.index.update_visited(pos)
		current_building = district.index.current_building
		if current_building >= 0:
			visited_buildings[current_building] = true
		return
	super.update_visited(pos)
