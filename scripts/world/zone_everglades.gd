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
const BRIEF := "Blackwater Everglades. East is tracing the first outbreak at Project EDEN. Beyond the old Breakwater cordon lie a fishing camp, a cold store and shacks across tidal rivers. You can swim deep water. The infected stay out."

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

## The first published map may still lack the western river tiles. Probe a
## polygon inside each nonempty tile before the raid caches this iteration.
func routes_ready(map: RID, regions: Array) -> bool:
	for region: NavigationRegion3D in regions:
		var mesh := region.navigation_mesh
		var count := mesh.get_polygon_count()
		if count == 0:
			continue
		if NavigationServer3D.region_get_iteration_id(region.get_rid()) == 0:
			return false
		var vertices := mesh.get_vertices()
		var face := mesh.get_polygon(count >> 1)
		var center := Vector3.ZERO
		for index in face:
			center += vertices[index]
		var point := region.to_global(center / face.size())
		if NavigationServer3D.map_get_closest_point(map, point).distance_to(point) > 1.0:
			return false
	return true

static func insertion_title(id: String) -> String:
	for ins in INSERTIONS:
		if ins.id == id:
			return ins.name
	return id.capitalize()

static func ambience_for_district(mood: String) -> String:
	match mood:
		"depot":
			return "machinery"
		"coast":
			return "wind"
	return "birds"

func ambience_track_at(world_position: Vector3, _previous_track: String = "") -> String:
	var local := to_local(world_position)
	var point := Vector2(local.x, local.z)
	for district in DISTRICTS:
		var rect: Rect2 = district.rect
		if rect.has_point(point):
			return ambience_for_district(String(district.mood))
	return "birds"

## Briefing lines about the ways out, for the hub.
static func exit_lines(c: Dictionary) -> Array:
	return [
		"Known exits: the north and south ends of the coast highway. Signal at the beacon and hold the zone for 12 s. The beacon is loud. If you come in by one end of the road, that end is sealed behind you.",
		"Radio chatter: a fuelled airboat is waiting at the southeast landing. The engine will be heard across the whole river." if c.get("airboat", false) else "No word of a boat this time.",
		"Footbridges, the highway bridge and a few shallow fords are the only dry or wading crossings. The infected won't follow you into deep water.",
	]

func districts() -> Array:
	return DISTRICTS

var fleet := preload("res://scripts/world/terrain/blackwater_fleet.gd").new()
var shore := preload("res://scripts/world/terrain/blackwater_shore.gd").new()

func prop_at(kind: String, xf: Transform3D, solid := true) -> void:
	if kind in shore.RANGE and Props.entry(kind).cols.is_empty():
		shore.scatter(kind,xf)
	else:
		super.prop_at(kind,xf,solid)

# The four authored patches are static and have no collision. Replaying
# the original 15 m chunks avoids a late physics projection during play.
# tools/maps/everglades/tide_grass.tscn re-enables the editable sources.
func _enter_tree() -> void:
	for patch in get_children():
		if patch.name.begins_with("ProtonScatter") and "dbg_disable_thread" in patch:
			patch.dbg_disable_thread = true
			patch.force_rebuild_on_load = false

func container_at(parent: Node3D, kind: String, xf: Transform3D, label: String, table: String) -> LootContainer:
	var box := super.container_at(parent,kind,xf,label,table)
	if fleet.TYPES.has(kind):
		fleet.hosts[box.get_parent()] = kind
	# The host checks sight to the trigger centre. A closed cabinet's own
	# solid door can be the first hit. Resolve only this fixture's solid to
	# its existing trigger, leaving walls and neighbouring props opaque.
	for child in box.get_parent().get_children():
		if child is StaticBody3D and not child.has_meta("interactable"):
			child.set_meta("interactable",box)
	return box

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
	var interior := preload("res://scripts/world/terrain/blackwater_rooms.gd").new()
	interior.dress(self)
	build_outdoor(rng_, conditions_, INSERTION_IDS[0])
	interior.doors(self)
	shore.dress(self)
	fleet.install(self)
	if not $ProtonScatter.force_rebuild_on_load:
		add_child(preload("res://assets/terrain/blackwater/patches.scn").instantiate())
	_env.tonemap_exposure = 1.31
	_env.adjustment_saturation = 1.05
	_env.adjustment_contrast = 1.025
	_env.glow_intensity = 0.2
	_env.glow_bloom = 0.014
	_env.volumetric_fog_length = 78.0
	_env.volumetric_fog_ambient_inject = 0.23
	_env.volumetric_fog_anisotropy = 0.42
	_env.ssao_radius = 0.83
	_env.ssao_intensity = 1.45
	_sun.directional_shadow_blend_splits = true
	_sun.light_volumetric_fog_energy = 0.62
	if _clear():
		grade.base_density *= 0.46
	var detail := preload("res://scripts/world/terrain/blackwater.gd").new()
	detail.name = "Blackwater"
	add_child(detail)
	detail.build(self)

func _clear() -> bool:
	return conditions.get("weather","clear") == "clear" and conditions.get("climate",{}).get("precip","") == ""

var _twilight := 0.0

func light_for_hour(hour: float) -> void:
	_twilight = DayCycle.lateness(hour)*(1.0-DayCycle.darkness(hour))
	super.light_for_hour(hour)

func adjust_look(look: Dictionary, late: float) -> void:
	var day := 1.0-late
	look.sun_energy *= 1.2+day*2.9
	look.sun_color = (look.sun_color as Color).lerp(Color(1.0,0.91,0.75),0.66*day)
	look.ambient *= 1.25+day*1.42
	look.ambient_gain *= 1.19
	look.sun_disc_radius = 0.56
	look.sun_disc_strength *= 3.2
	look.sun_scatter *= 0.44
	# The west bank loses direct light well before the moon takes over.
	look.ambient_gain *= 1.0+1.5*_twilight
	look.ambient *= 1.0+0.87*_twilight
	look.cloud_color = (look.cloud_color as Color).lerp(Color(0.38,0.49,0.65),_twilight)
	look.belly_color = (look.belly_color as Color).lerp(Color(0.24,0.31,0.43),_twilight)
	look.gap_color = (look.gap_color as Color).lerp(Color(0.62,0.55,0.49),_twilight)
	if _clear():
		look.sun_energy *= 1.0+3.6*_twilight
		look.glow_strength += 1.32*_twilight
		look.band_strength += 1.1*_twilight
		look.shadow_blur *= 0.62
		look.cloud_color = (look.cloud_color as Color).lerp(Color(0.63,0.76,0.86),day)
		look.belly_color = (look.belly_color as Color).lerp(Color(0.49,0.63,0.74),day)
		look.gap_color = (look.gap_color as Color).lerp(Color(0.98,0.95,0.86),day)

## Draws the river channels on the raid map, before the terrain piece is dropped.
func _map_rivers() -> void:
	for terrain: MapRiverTerrain in find_children("*", "Node3D", true, false).filter(func(n): return n is MapRiverTerrain):
		var origin := _rel_xform(terrain).origin
		for c: RiverChannel in terrain.channels():
			var pts := PackedVector2Array()
			for p in c.outline_points():
				pts.append(p + Vector2(origin.x, origin.z))
			map_data.shapes.append({"points": pts, "width": c.width, "color": MAP_WATER, "filled": c.filled})
