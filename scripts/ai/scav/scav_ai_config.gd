class_name ScavAIConfig
extends Resource
## Data for the native scav simulation (ScavSim). data/scav_ai/default.tres holds every
## tunable, exported from the native defaults by tools/scav_ai/export_config.gd. A map
## override, data/scav_ai/maps/<zone>.tres, lists only what it changes: its settings are
## merged key by key over the defaults, its regions are added to the generated graph, and
## its own region and arrival fields replace the default ones when set.
##
## The settings layout is the one ScavSim.current_config() returns (sections personality,
## psych, perception, scheduler, lod, utility, groups, world, factions, actions). Unknown
## keys and wrong types are reported when the raid starts and fall back to the defaults.

const DEFAULT_PATH := "res://data/scav_ai/default.tres"
const MAP_PATH := "res://data/scav_ai/maps/%s.tres"

## Native settings, or for a map only the keys it changes.
@export var settings: Dictionary = {}
## Authored regions: {name, center: Vector3, radius, kind (outdoor, building, camp, poi,
## trail, shelter), indoor, shelter, insertion, danger}. Generated regions fill the rest.
@export var regions: Array[Dictionary] = []
## Generated region grid spacing in metres; 0 keeps the default (or, in the default, turns
## generation off).
@export var region_cell_m := 0.0
## Regions closer than this are linked by a navmesh path; 0 keeps the default.
@export var link_range_m := 0.0
## How many neighbours each region tries to link to; 0 keeps the default.
@export var link_neighbours := 0
## Split one squad's spawns farther apart than this into separate groups; 0 keeps the default.
@export var squad_split_m := 0.0
## Shown in the inspector: what the file is for.
@export_multiline var notes := ""

## The default data merged with the zone's override. Never null.
static func for_zone(zone_id: String) -> ScavAIConfig:
	var base: ScavAIConfig = null
	if ResourceLoader.exists(DEFAULT_PATH):
		base = load(DEFAULT_PATH) as ScavAIConfig
	var out := ScavAIConfig.new()
	if base != null:
		out.settings = base.settings.duplicate(true)
		out.regions = base.regions.duplicate(true)
		out.region_cell_m = base.region_cell_m
		out.link_range_m = base.link_range_m
		out.link_neighbours = base.link_neighbours
		out.squad_split_m = base.squad_split_m
	if out.region_cell_m <= 0.0:
		out.region_cell_m = 70.0
	if out.link_range_m <= 0.0:
		out.link_range_m = 120.0
	if out.link_neighbours <= 0:
		out.link_neighbours = 6
	if out.squad_split_m <= 0.0:
		out.squad_split_m = 60.0
	var path := MAP_PATH % zone_id
	if zone_id != "" and ResourceLoader.exists(path):
		var map := load(path) as ScavAIConfig
		if map != null:
			out.settings = merge(out.settings, map.settings)
			out.regions.append_array(map.regions.duplicate(true))
			if map.region_cell_m > 0.0:
				out.region_cell_m = map.region_cell_m
			if map.link_range_m > 0.0:
				out.link_range_m = map.link_range_m
			if map.link_neighbours > 0:
				out.link_neighbours = map.link_neighbours
			if map.squad_split_m > 0.0:
				out.squad_split_m = map.squad_split_m
	return out

## `over` merged into a copy of `base`: dictionaries key by key, anything else replaced.
static func merge(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for k in over:
		var v = over[k]
		if v is Dictionary and out.get(k) is Dictionary:
			out[k] = merge(out[k], v)
		else:
			out[k] = v.duplicate(true) if (v is Dictionary or v is Array) else v
	return out
