class_name Raid
extends Node3D
## One deployment. Builds the zone, bakes navigation, spawns the player and the
## infected for this raid's conditions, tracks statistics and resolves the outcome.
## Owns no persistent state: the profile applies the returned result.

signal ready_to_play
## How far loading has got, 0..1, and what it is doing now.
signal load_progress(fraction: float, stage: String)

## Where on the loading bar each stage starts, weighted by measured load times.
const LOAD_ZONE := 0.0
const LOAD_PLACE := 0.03
const LOAD_BUILD := 0.05
const LOAD_CLIMATE := 0.61
const LOAD_NAV := 0.62
const LOAD_SYNC := 0.66
const LOAD_SPAWN := 0.94

const POPULATION := {"low": 0.65, "medium": 1.0, "high": 1.35}

var conditions: Dictionary = {}
var rng := RandomNumberGenerator.new()
var zone: Zone
var player: Player
var ballistics: Ballistics
var thermal: ThermalWorld
var machines: ThermalMachines
var hud: Node
var radio: Node

## Lazily owned by the deployment. Senders may be actors or mission nodes.
func receiver() -> Node:
	if not radio:
		radio = load("res://scripts/field_os/radio.gd").new()
		radio.listener = player
		add_child(radio)
	return radio

var inventory_ui: Node
var nav_regions: Array = []
var routes := preload("res://scripts/raid/raid_routes.gd").new()
var nav_ms := 0
var debug_ai := false
var finished := false
var started := false
## Vehicles placed at the start, and the one leaving with the player once extraction completes.
var spawned_vehicles: Array[Vehicle] = []
var extracted_vehicle: Vehicle = null
var elapsed := 0.0
var infected: Array = []
var world_events: Node
var wildlife: Node
var admission := 0
var redline_alert := false
var redline_involved := {}
var drifters: Node
var scavengers: Array[Scavenger] = []
## The native scav simulation (scripts/ai/scav/), made when the first ordinary scav spawns.
## Ordinary scavs are its records; scavengers holds only the ones with a body right now.
var scav_director: ScavDirector = null
var _scav_native_checked := false
var _squad_targets: Dictionary = {}
## Times a squadmate died, per squad id, so the others can be pushed toward caution.
var _squad_deaths: Dictionary = {}
var pending_discoveries: Array = []
var stats := {"kills": {}, "damage_dealt": 0.0, "shots": 0, "hits": 0, "items_found": 0, "value_found": 0, "power_restored": false, "containers_searched": 0}
var infection_start: Dictionary = {}
var health_start := 0.0
var headless_test := false
## Set before entering the tree to spread loading over frames, so a loading screen
## can redraw. Otherwise everything up to the navigation bake happens in add_child.
var staged := false
var _nav_total := 0
var _lod_t := 0.0
var _nav_pending := 0
var _nav_meshes: Array = []
var _nav_t0 := 0
var _ambience_enabled := false
var _ambience_poll_t := 0.0
var _current_ambience_track := ""
var _zone_scene: Resource

## Baked navigation tiles per zone geometry key. Geography never changes, so a
## session bakes each zone once.
static var _nav_cache: Dictionary = {}
const NAV_TILE := 120.0
const NAV_BORDER := 1.0
## Start the raid anyway if navigation has not synced by then.
const NAV_SYNC_TIMEOUT_MS := 60000
## Infected farther than this from the player sleep while calm.
const AI_SLEEP_DIST := 120.0
const AI_WAKE_DIST := 100.0
## How long a shared squad target lasts, and how long before squadmates may read it.
const SQUAD_MEMORY_S := 12.0
const SQUAD_SHARE_DELAY_S := 0.6

## All preserved maps. Only Active maps are offered for player deployment.
enum MapState { ACTIVE, FROZEN, EXPERIMENTAL }
const PRIMARY_ZONE := "everglades"
const WHITEOUT := preload("res://scripts/world/whiteout/manifest.gd")
const BADLANDS := preload("res://scripts/world/badlands/manifest.gd")
const Fieldwork := preload("res://scripts/lore/fieldwork.gd")
const ZONE_STATES := {
	"perimeter": MapState.FROZEN,
	"everglades": MapState.ACTIVE,
	"terminal": MapState.FROZEN,
	"eidolon": MapState.FROZEN,
	"woodlands": MapState.ACTIVE,
	"whiteout": MapState.ACTIVE,
	"badlands": MapState.ACTIVE,
}
static var ZONE_IDS: Array = ZONE_STATES.keys()

static func is_zone_active(zone_id: String) -> bool:
	return ZONE_STATES.get(zone_id, -1) == MapState.ACTIVE

static func active_zone_ids() -> Array:
	return ZONE_IDS.filter(is_zone_active)

static func ambience_track_for(conditions: Dictionary) -> String:
	var zone_id := String(conditions.get("zone", PRIMARY_ZONE))
	if zone_id in ["everglades", "woodlands"] and conditions.get("climate", {}).get("precip", "") == "rain":
		return "rain"
	match zone_id:
		"everglades":
			return "birds"
		"woodlands":
			return "forest_wind"
		"whiteout", "badlands":
			return "wind"
	return ""

## Rolls raid conditions for a given raid number. Geography never changes.
static func roll_conditions(raid_no: int, discoveries: Array, zone_id := "perimeter") -> Dictionary:
	var glades := zone_id == "everglades"
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s-%d" % [zone_id, raid_no])
	var pop: String = ["low", "medium", "medium", "high"][r.randi() % 4]
	var drain := r.randf() < 0.5 or "survivor_diary" in discoveries
	var ids: Array = zone_insertion_ids(zone_id)
	var insertion: String = ids[r.randi() % ids.size()]
	var cond := {
		"zone": zone_id,
		"seed": r.randi(),
		"population": pop,
		"insertion": insertion,
		"drain": drain and zone_id == "perimeter",
		"drain_known": "survivor_diary" in discoveries,
		"airboat": glades and r.randf() < 0.5,
		"time": "dusk" if r.randf() < 0.3 else "day",
		"weather": "fog" if r.randf() < 0.25 else "clear",
		"raid_no": raid_no,
	}
	if zone_id == "whiteout":
		WHITEOUT.prepare(cond)
	elif zone_id == "badlands":
		BADLANDS.prepare(cond)
	else:
		cond["climate"] = Climate.roll(raid_no, cond.time, ZoneEverglades.BANNED_CLIMATES if glades else [])
	return cond

func setup(cond: Dictionary) -> void:
	conditions = cond
	rng.seed = int(cond.get("seed", 1))

func _ready() -> void:
	name = "Raid"
	admission = Profile.raid_counter if Profile.raid_in_progress else 0
	Game.raid = self
	Stimuli.reset()
	Sfx.world_root = self
	Sfx.set_muffled(false)
	ballistics = Ballistics.new()
	ballistics.name = "Ballistics"
	add_child(ballistics)
	var zone_id := String(conditions.get("zone", "perimeter"))
	if staged:
		await _load_zone_scene(zone_id)
		if not is_inside_tree():
			return
	await _stage(LOAD_PLACE, "Placing the zone")
	if not is_inside_tree():
		return
	zone = make_zone(zone_id)
	zone.area_ambience_enabled = is_zone_active(zone_id) and not ambience_track_for(conditions).is_empty()
	# The zone must be built in the frame it enters the tree.
	if staged:
		load_progress.emit(LOAD_BUILD, "Building the zone")
	add_child(zone)
	zone.rare_loot_mult = float(conditions.get("world_loot_mult",Profile.character.mod("rare_loot_mult")))
	zone.build(rng, conditions)
	Fieldwork.dress(zone, zone_id)
	await _stage(LOAD_CLIMATE, "Reading the weather")
	if not is_inside_tree():
		return
	if zone is ZoneWoodlands and zone.district:
		thermal = load("res://scripts/world/puas/city_climate.gd").new()
	else:
		thermal = ThermalWorld.new()
	add_child(thermal)
	thermal.setup(conditions, zone.thermal_rooms, headless_test)
	if zone_id == "whiteout":
		zone.condition_rooms(thermal)
	thermal.link_doors(get_tree().get_nodes_in_group("doors"))
	for w: WaterBody in get_tree().get_nodes_in_group(WaterBody.GROUP):
		thermal.bodies.append(w)
	# Test raids stay machine-free unless they ask for a real climate.
	if not headless_test or conditions.get("climate_forced", false):
		machines = ThermalMachines.new()
		add_child(machines)
		machines.setup(thermal, zone, int(conditions.get("raid_no", 1)))
	if OS.is_debug_build() and not headless_test:
		var dbg := ThermalDebug.new()
		dbg.world = thermal
		dbg.raid = self
		add_child(dbg)
	# The road and courtyard mesh is cut against the same walls as the survey.
	if zone_id == "badlands":
		_nav_t0 = Time.get_ticks_msec()
		_add_nav_region(zone.road_navigation())
		routes.search_polygons = nav_polygon_count()+1
		await _on_nav_ready()
		return
	if zone is ZoneWoodlands:
		routes.terrain = zone.terrain
		await _insert()
		return
	await _stage(LOAD_NAV, "Mapping routes")
	if not is_inside_tree():
		return
	_bake_navigation()

## Reports a stage and, when staged, lets it be drawn before the work that follows
## blocks the main thread. Returns at once otherwise.
func _stage(fraction: float, text: String) -> void:
	if not staged:
		return
	load_progress.emit(fraction, text)
	# process_frame fires before drawing, so the first frame is only drawn by the second.
	for i in 2:
		await get_tree().process_frame

## Reads the zone scene from disk on a worker thread. make_zone then finds it cached.
func _load_zone_scene(zone_id: String) -> void:
	var path := zone_scene_path(zone_id)
	await _stage(LOAD_ZONE, "Loading the zone")
	if ResourceLoader.load_threaded_request(path) != OK:
		return
	var progress := []
	while ResourceLoader.load_threaded_get_status(path, progress) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		load_progress.emit(lerpf(LOAD_ZONE, LOAD_PLACE, progress[0]), "Loading the zone")
		await get_tree().process_frame
	# Holding the scene keeps it cached until make_zone asks for it.
	_zone_scene = ResourceLoader.load_threaded_get(path)

static func zone_scene_path(zone_id: String) -> String:
	match zone_id:
		"badlands":
			return BADLANDS.SCENE
		"whiteout":
			return WHITEOUT.SCENE
		"terminal":
			return ZoneTerminal.SCENE
		"everglades":
			return ZoneEverglades.SCENE
		"eidolon":
			return ZoneEidolon.SCENE
		"woodlands":
			return ZoneWoodlands.SCENE
	return ZonePerimeter.SCENE

## Per-map text and ids for the hub and the loading screen.
static func zone_title(zone_id: String) -> String:
	match zone_id:
		"badlands":
			return BADLANDS.TITLE
		"whiteout":
			return WHITEOUT.TITLE
		"terminal":
			return ZoneTerminal.TITLE
		"everglades":
			return ZoneEverglades.TITLE
		"eidolon":
			return ZoneEidolon.TITLE
		"woodlands":
			return ZoneWoodlands.TITLE
	return ZonePerimeter.TITLE

static func zone_short_name(zone_id: String) -> String:
	if zone_id == "badlands":
		return BADLANDS.TITLE
	return {"terminal": "Terminal", "everglades": "Everglades", "eidolon": "Eidolon", "woodlands": ZoneWoodlands.TITLE, "whiteout": WHITEOUT.TITLE}.get(zone_id, "Perimeter")

static func zone_brief(zone_id: String) -> String:
	match zone_id:
		"badlands":
			return BADLANDS.BRIEF
		"whiteout":
			return WHITEOUT.BRIEF
		"terminal":
			return ZoneTerminal.BRIEF
		"everglades":
			return ZoneEverglades.BRIEF
		"eidolon":
			return ZoneEidolon.BRIEF
		"woodlands":
			return ZoneWoodlands.BRIEF
	return ZonePerimeter.BRIEF

static func zone_exit_lines(zone_id: String, c: Dictionary) -> Array:
	match zone_id:
		"badlands":
			return ["Eight radios accept foot extraction. Vehicles can leave at all four returns and South Haul. Fly out above the perimeter."]
		"whiteout":
			return WHITEOUT.exit_lines(c)
		"terminal":
			return ZoneTerminal.exit_lines(c)
		"everglades":
			return ZoneEverglades.exit_lines(c)
		"eidolon":
			return ZoneEidolon.exit_lines(c)
		"woodlands":
			return []
	return ZonePerimeter.exit_lines(c)

static func zone_insertion_ids(zone_id: String) -> Array:
	match zone_id:
		"badlands":
			return BADLANDS.INSERTIONS.keys()
		"whiteout":
			return WHITEOUT.insertion_ids()
		"terminal":
			return ZoneTerminal.INSERTION_IDS
		"everglades":
			return ZoneEverglades.INSERTION_IDS
		"eidolon":
			return ZoneEidolon.INSERTION_IDS
		"woodlands":
			return ZoneWoodlands.INSERTION_IDS
	return ZonePerimeter.INSERTION_IDS

static func make_zone(zone_id := "perimeter") -> Zone:
	return (load(zone_scene_path(zone_id)) as PackedScene).instantiate()

func _exit_tree() -> void:
	_ambience_enabled = false
	_current_ambience_track = ""
	AmbienceManager.stop_ambience()
	if Game.raid == self:
		Game.raid = null
	Stimuli.reset()
	Sfx.set_muffled(false)
	Sfx.world_root = null

static func _nav_template() -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.2
	nm.cell_height = 0.1
	nm.agent_radius = 0.3
	nm.agent_height = 1.6
	nm.agent_max_climb = 0.35
	nm.agent_max_slope = 42.0
	nm.region_min_size = 4.0
	nm.edge_max_error = 1.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	# Watershed partitioning drops the narrow stair flights and landings inside
	# U-stair cores once the agent radius is eroded; monotone keeps them.
	nm.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_MONOTONE
	return nm

## Bakes the zone in tiles on worker threads. Tiles share edges exactly (border
## size plus aligned bounds), so the regions connect into one walkable map.
func _bake_navigation() -> void:
	_nav_t0 = Time.get_ticks_msec()
	var water := get_tree().get_nodes_in_group(WaterBody.GROUP)
	var key := "%s#%d" % [zone.nav_key(), WaterBody.signature(water)]
	if _nav_cache.has(key):
		for nm in _nav_cache[key]:
			_add_nav_region(nm)
		_on_nav_ready()
		return
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(_nav_template(), src, zone)
	WaterBody.carve(src, water)
	var full := zone.nav_aabb()
	var nx := maxi(1, ceili(full.size.x / NAV_TILE))
	var nz := maxi(1, ceili(full.size.z / NAV_TILE))
	# Align tile edges to the cell grid.
	var tw := ceilf(full.size.x / nx / 0.2) * 0.2
	var td := ceilf(full.size.z / nz / 0.2) * 0.2
	var ox := floorf(full.position.x / 0.2) * 0.2
	var oz := floorf(full.position.z / 0.2) * 0.2
	_nav_pending = nx * nz
	_nav_meshes.clear()
	_nav_total = _nav_pending
	for ix in nx:
		for iz in nz:
			var nm := _nav_template()
			# The border is carved inward from the filter box, so grow the box by it:
			# the baked polygons then end exactly on the tile edge.
			var border := NAV_BORDER
			if conditions.get("zone") == "whiteout":
				# Monotone subdivision of the forest creates long slivers between
				# trunks. Bound the regions before fitting edges on the slopes.
				nm.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_WATERSHED
				nm.agent_max_climb = 0.3
				nm.agent_radius = 0.4
				nm.edge_max_error = 1.3
				# Preserve short stacked landings above the buried levels.
				if zone.has_shaft(Rect2(ox+ix*tw,oz+iz*td,tw,td)):
					nm.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_MONOTONE
					nm.region_min_size = 0.0
					nm.edge_max_error = 1.0
				border = 1.2
			nm.border_size = border
			nm.filter_baking_aabb = AABB(Vector3(ox + ix * tw - border, full.position.y, oz + iz * td - border), Vector3(tw + border * 2.0, full.size.y, td + border * 2.0))
			NavigationServer3D.bake_from_source_geometry_data_async(nm, src, func():
				_on_tile_baked.call_deferred(nm, key))

func _on_tile_baked(nm: NavigationMesh, key: String) -> void:
	if not is_inside_tree():
		return
	_nav_meshes.append(nm)
	_nav_pending -= 1
	load_progress.emit(lerpf(LOAD_NAV, LOAD_SYNC, 1.0 - float(_nav_pending) / _nav_total), "Mapping routes")
	if _nav_pending > 0:
		return
	_nav_cache[key] = _nav_meshes.duplicate()
	for m in _nav_meshes:
		_add_nav_region(m)
	_on_nav_ready()

func _add_nav_region(nm: NavigationMesh) -> void:
	var reg := NavigationRegion3D.new()
	# Borealis tiles share exact borders. A proximity search across every
	# unpaired cliff and tree edge stalls synchronization on the survey.
	if conditions.get("zone") in ["whiteout","badlands"]:
		reg.use_edge_connections = false
	reg.navigation_mesh = nm
	add_child(reg)
	nav_regions.append(reg)

func nav_polygon_count() -> int:
	var n := 0
	for reg in nav_regions:
		n += reg.navigation_mesh.get_polygon_count()
	return n

func _on_nav_ready() -> void:
	if not is_inside_tree():
		return
	# Wait until the navigation map has synced the new regions before agents query
	# paths. Maps sync asynchronously, and a map reused from an earlier raid already
	# has an iteration id, so require two fresh iterations and a mesh at the spawn.
	var map := get_world_3d().navigation_map
	var it0 := NavigationServer3D.map_get_iteration_id(map)
	var probe := zone.player_spawn.origin
	var checked_coast := -1
	# A sync of the full map takes several seconds, so limit by time, not by frames.
	var sync_t0 := Time.get_ticks_msec()
	while true:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		# The sync reports no progress, so approach the next stage without reaching it.
		var waited := (Time.get_ticks_msec() - sync_t0) / 1000.0
		load_progress.emit(lerpf(LOAD_SYNC, LOAD_SPAWN, 1.0 - exp(-waited / 4.0)), "Linking routes")
		var iteration := NavigationServer3D.map_get_iteration_id(map)
		if iteration > it0 + 1 and NavigationServer3D.map_get_closest_point(map, probe).distance_to(probe) < 2.0:
			# A valid spawn can precede the last batch of distant tiles.
			# Only probe the coast once per published navigation snapshot.
			if zone is ZoneEverglades:
				if checked_coast != iteration:
					checked_coast = iteration
					if zone.routes_ready(map, nav_regions):
						break
			elif conditions.get("zone") != "whiteout" or zone.routes_ready(map, nav_regions):
				break
		if Time.get_ticks_msec() - sync_t0 > NAV_SYNC_TIMEOUT_MS:
			push_warning("Navigation did not sync at the spawn in time; paths may fail.")
			break
	if zone is ZoneEverglades or conditions.get("zone") == "whiteout":
		routes.index_tiles(map, nav_regions)
	nav_ms = Time.get_ticks_msec() - _nav_t0
	await _insert()

func _insert() -> void:
	await _stage(LOAD_SPAWN, "Inserting")
	if not is_inside_tree():
		return
	_spawn_player()
	if Coop.authority():
		_spawn_infected()
		if conditions.get("zone") == "whiteout" and not (headless_test and conditions.get("whiteout_clear", false)):
			zone.observatory.deploy(self)
		preload("res://scripts/raid/ar_supply.gd").allocate(self)
		_spawn_vehicles()
		if not headless_test or conditions.get("aircraft", false):
			if conditions.get("zone") == "badlands":
				BADLANDS.migrate_recovery(Profile)
			preload("res://scripts/aircraft/aircraft_spawner.gd").populate(self)
	if Coop.active():
		add_child(preload("res://scripts/coop/world.gd").new())
	infection_start = Profile.infection.duplicate()
	health_start = Profile.health
	var detail_path := "res://addons/peds/published/%s.res" % conditions.get("zone", "perimeter")
	var detail_tier := Graphics.level("environment_detail", 2)
	if not headless_test and detail_tier>0 and ResourceLoader.exists(detail_path):
		var detailing = load("res://addons/peds/runtime.gd").new()
		zone.add_child(detailing)
		if not detailing.install(zone, load(detail_path), detail_tier, thermal):
			detailing.queue_free()
		else:
			ballistics.surface_impact.connect(detailing.impact)
	started = true
	if Coop.authority() and conditions.get("world_events", not headless_test) and conditions.get("zone") in ["woodlands","everglades","whiteout","badlands"] and conditions.get("population") != "none" and not conditions.get("whiteout_clear",false):
		world_events = preload("res://scripts/events/director.gd").new()
		add_child(world_events)
		world_events.begin(self)
	# Client worlds do not yet replicate wildlife bodies or harvest claims.
	# Keep those sessions unchanged until both can be replicated together.
	if not Coop.active() and conditions.get("wildlife", not headless_test) and preload("res://scripts/wildlife/habitat.gd").eligible(conditions):
		wildlife = preload("res://scripts/wildlife/director.gd").new()
		add_child(wildlife)
		wildlife.begin(self)
	ready_to_play.emit()
	if not headless_test:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		_ambience_enabled = true
		_update_map_ambience()

## Found vehicles stand on the maps that have sites for them, and the player's own waits by
## the insertion. Test raids stay vehicle-free unless they ask.
func _spawn_vehicles() -> void:
	if conditions.get("zone") == "whiteout":
		return
	if headless_test and not conditions.get("vehicles", false):
		return
	var zone_id := String(conditions.get("zone", "perimeter"))
	if not VehicleSpawner.supported(zone_id) and Profile.deployed_vehicle == "":
		return
	var no := int(conditions.get("raid_no", 1))
	spawned_vehicles = VehicleSpawner.populate(self, zone_id, no)

func _spawn_player() -> void:
	player = Player.new()
	player.setup(Profile.loadout, Profile.character)
	if conditions.get("zone") == "badlands":
		# Player caches its facing on entry to the tree.
		player.transform = zone.player_spawn
	add_child(player)
	player.global_transform = zone.player_spawn
	if conditions.get("zone") == "badlands":
		player.camera.far = 16000.0
		player.view.chase.far = player.camera.far
	if conditions.get("zone")=="whiteout":
		player.dpm.ground_query = zone.snow.contact
		player.survey_glasses = true
	player.died.connect(_on_player_died)
	player.weapons.fired.connect(func(_w): stats.shots += 1)
	player.weapons.hit_confirmed.connect(func(_k): stats.hits += 1)
	Stimuli.register(player)
	if not headless_test:
		hud = load("res://scripts/ui/hud.gd").new()
		hud.raid = self
		add_child(hud)
		inventory_ui = load("res://scripts/ui/inventory_screen.gd").new()
		inventory_ui.mode = "raid"
		add_child(inventory_ui)
		Fieldwork.connect_player(self, zone)
		Game.set_mouse_captured(true)

func _spawn_infected() -> void:
	var mult: float = POPULATION.get(conditions.get("population", "medium"), 1.0)
	for sp in zone.enemy_spawns:
		var kinds: Array = sp.kinds
		var chance: float = clampf(float(sp.chance) * (1.0 if kinds == ["scavenger"] or kinds == ["collector"] or kinds == [Redline.FACTION] else mult), 0.0, 1.0)
		if rng.randf() > chance:
			continue
		var k: String = kinds[rng.randi() % kinds.size()]
		if k in ["drifter", "runner"]:
			# The marker is a habitat. Preserve the facing draw so siblings
			# retain their old chance/identity with this seed.
			rng.randf()
			continue
		if k == Redline.FACTION:
			_spawn_redline(sp)
		elif k == "scavenger":
			if _scav_director():
				scav_director.add_spawn(sp)
			else:
				var human := spawn_scavenger(sp)
				if human and sp.has("coat"):
					zone.population.uniform(human,sp.coat)
		elif k == "collector":
			spawn_collector(sp)
		else:
			var actor := spawn_infected(k, sp.pos, sp.patrol, sp.rest, sp.territory)
			if actor and sp.get("hibernant",false):
				zone.population.adapt(actor)
	for sp in Redline.patrol(self):
		_spawn_redline(sp)
	if scav_director:
		scav_director.prime()
	if conditions.get("population","medium") != "none":
		drifters = preload("res://scripts/ai/drifters/director.gd").new()
		drifters.name = "Drifters"
		add_child(drifters)
		drifters.begin(self)

## Test harness teardown also retires abstract identities. There is no
## production call to this during a live raid.
func clear_infected() -> void:
	if drifters:
		drifters.free()
		drifters = null
	for actor in infected:
		if is_instance_valid(actor):
			actor.queue_free()
	infected.clear()

func spawn_infected(k: String, pos: Vector3, patrol: Array = [], rest := false, territory := 0.0) -> Infected:
	var e: Infected
	match k:
		"drifter", "runner":
			if drifters:
				return drifters.at_marker(pos)
			# Pre-director test yards exercise the standalone Infected API.
			if not headless_test:
				return null
			e = Runner.new()
		"stalker": e = Stalker.new()
		"brute": e = Brute.new()
		_: return null
	e.raid_ref = self
	e.name = "%s_%d" % [k.capitalize(), infected.size()]
	e.patrol = patrol
	e.resting = rest
	e.territory = territory
	e.position = pos + Vector3(0, 0.1, 0)
	e.rotation.y = rng.randf_range(0, TAU)
	add_child(e)
	infected.append(e)
	return e

func _spawn_redline(spawn: Dictionary) -> void:
	var sp := spawn.duplicate()
	sp.faction = Redline.FACTION
	if _scav_director():
		scav_director.add_spawn(sp)
	else:
		spawn_legacy_scavenger(sp)

## An ordinary scav with a body, now. With the native simulation it is a record like any
## other, made physical at once; without it, a legacy Scavenger.
func spawn_scavenger(spawn: Dictionary) -> Scavenger:
	if _scav_director():
		return scav_director.spawn_physical(spawn)
	return spawn_legacy_scavenger(spawn)

## The retired legacy brain, kept as the base of the bespoke bosses and for comparison runs
## (LH_LEGACY_SCAVS=1). Ordinary scavs never use it while the native simulation is loaded.
func spawn_legacy_scavenger(spawn: Dictionary) -> Scavenger:
	var options: Array[String] = []
	for id in ItemDB.items:
		var w: Dictionary = ItemDB.weapon(id)
		if not w.is_empty() and w.get("reload_style", "mag") == "mag" and not bool(ItemDB.get_def(id).get("boss_only", false)) and not ItemDB.ammo_ids_for_caliber(String(w.get("caliber", ""))).is_empty():
			options.append(String(id))
	options.sort()
	if options.is_empty():
		push_error("No magazine-fed weapon with ammunition is available for scavengers")
		return null
	var e := Scavenger.new()
	e.name = "Scavenger_%d" % scavengers.size()
	var rolls: RandomNumberGenerator = spawn.get("loadout_rng", rng)
	e.setup(self, _on_navmesh(spawn), options[rolls.randi_range(0, options.size() - 1)], rolls.randi())
	add_child(e)
	scavengers.append(e)
	return e

## The native scav simulation, made on first use once the player exists. Null when the
## extension is missing or a comparison run asks for the legacy brain.
func _scav_director() -> ScavDirector:
	if scav_director == null and not _scav_native_checked and player != null:
		_scav_native_checked = true
		if ScavDirector.wanted(conditions):
			scav_director = ScavDirector.new()
			add_child(scav_director)
			scav_director.begin(self)
			scav_director.sim.set_redline_alert(redline_alert)
	return scav_director

## Removes every scav body and, with the native simulation, every scav record: a test or
## tool clearing the map. Bosses in the list are removed too.
func clear_scavengers() -> void:
	for e in scavengers:
		if is_instance_valid(e):
			e.queue_free()
	scavengers.clear()
	if scav_director:
		scav_director.retire_all()

## The Terminal's scav boss. He carries his own Galil, so no weapon is rolled for him.
func spawn_collector(spawn: Dictionary) -> Scavenger:
	var e := CollectorBoss.new()
	e.name = "Collector"
	e.setup(self, _on_navmesh(spawn), "", rng.randi())
	add_child(e)
	scavengers.append(e)
	return e

func _on_navmesh(spawn: Dictionary) -> Dictionary:
	var resolved := spawn.duplicate()
	var spawn_pos: Vector3 = resolved.get("pos", Vector3.ZERO)
	var nav_pos := routes.closest(get_world_3d().navigation_map, spawn_pos)
	if spawn_pos.distance_to(nav_pos) < 4.0:
		resolved["pos"] = nav_pos
	return resolved

func is_valid_combatant(actor: Object) -> bool:
	if actor == null or not is_instance_valid(actor):
		return false
	if actor.has_meta("event_faction") and actor.has_method("live"):
		return actor.live()
	if actor is Player:
		return not actor.dead and not actor.down
	if actor is Infected:
		return actor.state != Infected.S.DEAD
	if actor is Scavenger:
		return actor.state != Scavenger.S.DEAD
	if actor is Aircraft:
		return not actor.wrecked and _faction(actor) != ""
	if actor is Node and actor.is_in_group("wildlife"):
		return not actor.dead
	return false

func provoke_redline(attacker: Object, victim: Object) -> void:
	# The hit prefilter runs before the target's damage handler.
	if is_instance_valid(victim) and victim.has_method("provoke_west_watch"):
		victim.provoke_west_watch(attacker)
		return
	if redline_alert or not is_instance_valid(attacker) or not is_instance_valid(victim):
		return
	if _faction(attacker) == "player" and _faction(victim) == Redline.FACTION:
		if Coop.phase=="active":
			_mark_redline(attacker.pilot() if attacker is Aircraft else attacker)
			return
		redline_alert = true
		if scav_director:
			scav_director.sim.set_redline_alert(true)

func _mark_redline(member: Player) -> void:
	if not is_instance_valid(member) or redline_involved.has(member) or member not in squad():
		return
	redline_involved[member] = true
	if scav_director and scav_director.sim.has_method("provoke_redline"):
		scav_director.sim.provoke_redline(scav_director._actor_of(member))

## Observation already established a view of the helper. Require a separate
## view of the known aggressor before associating the two survivors.
func witness_support(observer: Scavenger, helper: Player) -> void:
	if not Coop.world or redline_alert or redline_involved.is_empty() or redline_involved.has(helper):
		return
	var carried: Player = Coop.world.evacuation.claims.get(helper,{}).get("patient")
	for known: Player in redline_involved.keys():
		if not is_instance_valid(known) or known.dead:
			continue
		var assisting := known.condition.caregiver==helper or carried==known
		if known.has_meta("aid"):
			assisting = assisting or known.get_meta("aid").who==helper.get_instance_id()
		if assisting and observer.line_of_sight(observer.eye_pos(),known.eye_pos()):
			_mark_redline(helper)
			return

func are_hostile(a: Object, b: Object) -> bool:
	if a == null or b == null or a == b or not is_instance_valid(a) or not is_instance_valid(b):
		return false
	var ag := _faction(a)
	var bg := _faction(b)
	if ag == "wildlife" or bg == "wildlife":
		# Ballistics uses this gate for deliberate player shots. AI needs a
		# current, nearby threat and must still pass its own perception tests.
		var animal := a if ag == "wildlife" else b
		var other := b if ag == "wildlife" else a
		if other is Player:
			return is_valid_combatant(animal)
		if other is Scavenger or other is Infected:
			return preload("res://scripts/wildlife/contacts.gd").threatens(self, animal, other)
		return false
	if "player" in [ag,bg] and "west_jcc" in [ag,bg]:
		return (a if ag == "west_jcc" else b).hostile_to(b if ag == "west_jcc" else a)
	if "player" in [ag,bg] and Redline.FACTION in [ag,bg]:
		var participant := a if ag=="player" else b
		if participant is Aircraft:
			participant = participant.pilot()
		return redline_alert or redline_involved.has(participant)
	if ag == "" or bg == "":
		return false
	# The native faction table decides between the factions it knows.
	if scav_director:
		var h := scav_director.factions_hostile(ag, bg)
		if h >= 0:
			return h == 1
	return ag != bg

func squad() -> Array:
	if Coop.phase == "active" and Coop.world and Coop.world.scene == self:
		return Coop.world.actors.values()
	return [player]

func field_squad() -> Array:
	return squad().filter(func(p):return is_instance_valid(p) and not p.dead)

func field_distance(pos: Vector3) -> float:
	var distance := INF
	for member: Player in field_squad():
		distance = minf(distance,member.global_position.distance_to(pos))
	return distance

func highest_exposure() -> Dictionary:
	var symptoms := {}
	var highest := -1.0
	for member: Player in field_squad():
		var level := Infection.level(member.survivor.infection)
		if level>highest:
			symptoms = member.survivor.infection
			highest = level
	return symptoms if not symptoms.is_empty() else Profile.infection

func hostile_targets_for(actor: Object) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for member in squad():
		if is_valid_combatant(member) and are_hostile(actor, member):
			out.append(member)
	for e in infected:
		if is_valid_combatant(e) and are_hostile(actor, e):
			out.append(e)
	for e in scavengers:
		if is_valid_combatant(e) and are_hostile(actor, e):
			out.append(e)
	if wildlife and (actor is Scavenger or actor is Infected):
		if not is_instance_valid(actor.target) or actor.target.is_in_group("wildlife"):
			for animal in wildlife.animals:
				if are_hostile(actor, animal):
					out.append(animal)
	return out

func actor_eye_pos(actor: Node3D) -> Vector3:
	if actor.has_meta("event_faction") and actor.has_method("live"):
		return actor.global_position
	if actor.has_method("eye_pos"):
		return actor.call("eye_pos")
	return actor.global_position + Vector3.UP * 1.4

func _faction(actor: Object) -> String:
	if actor.has_meta("event_faction"):
		return actor.get_meta("event_faction")
	if actor is Player:
		return "player"
	if actor is Infected:
		return "infected"
	if actor is Scavenger:
		return actor.get_meta("faction","scavenger")
	if actor is Aircraft:
		var a := actor as Aircraft
		return "player" if a.pilot() is Player else a.faction
	if actor is Node and actor.is_in_group("wildlife"):
		return "wildlife"
	return ""

## Records a squad's target as a stored position, not a live actor. The entry expires
## SQUAD_MEMORY_S after the sighting that fed it, and squadmates can read it only after
## SQUAD_SHARE_DELAY_S, so a call does not reach them the same instant.
func share_squad_target(id: String, actor: Node3D, pos = null) -> void:
	if id == "" or not is_valid_combatant(actor):
		return
	var p: Vector3
	if pos == null:
		p = (actor as Node3D).global_position
	else:
		p = pos
	var shared_at := elapsed
	var prev: Dictionary = _squad_targets.get(id, {})
	if not prev.is_empty() and prev.get("actor") == actor:
		shared_at = float(prev.get("shared_at", elapsed))
	_squad_targets[id] = {"actor": actor, "pos": p, "time": elapsed, "shared_at": shared_at}
	if scav_director:
		scav_director.communicate(id, actor, p)

## The readable squad entry, or an empty dictionary when it is missing, freed, expired
## or still within the share delay.
func squad_target_entry(id: String) -> Dictionary:
	var entry: Dictionary = _squad_targets.get(id, {})
	if entry.is_empty():
		return {}
	var actor = entry.get("actor")
	if not is_instance_valid(actor) or not is_valid_combatant(actor):
		_squad_targets.erase(id)
		return {}
	if elapsed - float(entry.get("time", 0.0)) > SQUAD_MEMORY_S:
		_squad_targets.erase(id)
		return {}
	if elapsed - float(entry.get("shared_at", 0.0)) < SQUAD_SHARE_DELAY_S:
		return {}
	return entry

func squad_target(id: String) -> Node3D:
	var entry := squad_target_entry(id)
	return entry.get("actor") if not entry.is_empty() else null

func squad_rank(actor: Scavenger) -> int:
	var rank := 0
	for member in scavengers:
		if not is_instance_valid(member) or member.state == Scavenger.S.DEAD or member.squad_id != actor.squad_id:
			continue
		if member == actor:
			return rank
		rank += 1
	return rank

## Whether any other living scav has already claimed a cover spot near `pos`, squad or not.
func squad_cover_taken(_id: String, pos: Vector3, actor: Scavenger) -> bool:
	for member in scavengers:
		if is_instance_valid(member) and member != actor and member.state != Scavenger.S.DEAD and member._cover_goal.distance_to(pos) < 2.5:
			return true
	return false

func _credit_kill(kind: String, info: DamageInfo, victim: Node = null) -> bool:
	# Quest credit requires a personally attributable death, including solo raids.
	# General raid statistics retain their existing semantics.
	if is_instance_valid(victim) and not victim.has_meta("quest_death_credited") and info and info.kind != DamageInfo.Kind.ENVIRONMENT and is_instance_valid(info.source) and info.source is Player and info.source in squad():
		victim.set_meta("quest_death_credited",true)
		var actor: Player = info.source
		var verified: Dictionary = actor.get_meta("quest_kills",{})
		verified[kind] = int(verified.get(kind,0))+1
		actor.set_meta("quest_kills",verified)
	if info and is_instance_valid(info.source) and info.source.is_in_group("wildlife"):
		return false
	var tally: Dictionary = stats.kills
	var local := true
	if Coop.phase=="active" and Coop.world and Coop.world.scene==self:
		if not info or not is_instance_valid(info.source) or not info.source is Player or info.source not in squad():
			return false
		var actor: Player = info.source
		if actor.remote:
			local = false
			tally = actor.get_meta("personal_kills",{})
			actor.set_meta("personal_kills",tally)
	tally[kind] = int(tally.get(kind,0))+1
	return local

func on_scavenger_killed(e: Scavenger, _info: DamageInfo) -> void:
	if world_events:
		world_events.trace(e.global_position,"aftermath")
	if drifters:
		drifters.encounters.emit_at(e.global_position,16,"corpse",e)
	var local := _credit_kill(e.kind,_info,e)
	var entry := "Eidolon Security / Overseer" if e.kind == "overseer" else "Infected / " + e.kind.capitalize()
	if e.kind == Redline.FACTION:
		entry = "Redline / Redline Operative"
	elif e.kind == "west_jcc":
		entry = "JCC / Western Command"
	if local:
		Profile.tablet.guide[entry] = "Encounter confirmed in " + zone.display_name
	elif _info and is_instance_valid(_info.source) and _info.source is Player:
		var entries: Dictionary = _info.source.get_meta("field_entries",{})
		entries[entry] = "Encounter confirmed in " + zone.display_name
		_info.source.set_meta("field_entries",entries)
	if e.squad_id != "":
		var times: Array = _squad_deaths.get(e.squad_id, [])
		times.append(elapsed)
		_squad_deaths[e.squad_id] = times

## Whether a member of `id` died within the last `since_s` seconds.
func squadmate_died_recently(id: String, since_s: float) -> bool:
	if id == "":
		return false
	for t in _squad_deaths.get(id, []):
		if elapsed - float(t) <= since_s:
			return true
	return false

## Living members of a squad, excluding `exclude`, and what they are doing: how many are
## moving, holding, or rushing. Used to keep one rusher and to spread roles.
func squad_counts(id: String, exclude: Scavenger = null) -> Dictionary:
	var alive := 0
	var moving := 0
	var holding := 0
	var rushers := 0
	for m in scavengers:
		if not is_instance_valid(m) or m == exclude or m.state == Scavenger.S.DEAD or m.squad_id != id:
			continue
		alive += 1
		if m._tactic == ScavBrain.Tactic.RUSH:
			rushers += 1
		if Vector2(m.velocity.x, m.velocity.z).length() > 0.3:
			moving += 1
		elif m._tactic == ScavBrain.Tactic.HOLD:
			holding += 1
	return {"alive": alive, "moving": moving, "holding": holding, "rushers": rushers}

## Living scavs engaging the same actor, regardless of squad.
func _encounter_rushers(actor: Node3D, exclude: Scavenger = null) -> int:
	var rushers := 0
	for member in scavengers:
		if (
			is_instance_valid(member)
			and member != exclude
			and member.state != Scavenger.S.DEAD
			and member.target == actor
			and member._tactic == ScavBrain.Tactic.RUSH
		):
			rushers += 1
	return rushers

## Whether a living Collector in `id`'s crew is in combat, so his crew is being directed to
## flank. The Collector's own squad counts too, but he never flanks himself.
func boss_directing(id: String) -> bool:
	if id == "" or not id in CollectorBoss.CREW_SQUADS:
		return false
	for m in scavengers:
		if is_instance_valid(m) and m is CollectorBoss and m.squad_id == id and m.state != Scavenger.S.DEAD and m.target != null:
			return true
	return false

func _process(dt: float) -> void:
	if not started or finished:
		return
	elapsed += dt
	if _ambience_enabled:
		_ambience_poll_t -= dt
		if _ambience_poll_t <= 0.0:
			_ambience_poll_t = 1.0
			_update_map_ambience()
	if not Coop.authority():
		return
	if conditions.get("zone")=="whiteout" and zone.deadline_reached(self,dt):
		if Coop.phase=="active":
			for slot in Coop.roster.keys():
				if Coop.roster[slot].state in ["alive","down"]:
					Coop.world._resolve(slot,"mia","")
		else:
			abandon()
		return
	if not player.ui_open and Input.is_action_just_pressed("debug_ai"):
		debug_ai = not debug_ai
	_update_ai_lod(dt)

func _update_map_ambience() -> void:
	if headless_test or player == null or zone == null:
		return
	var track := ""
	var gain := 0.
	var outside := zone as ZoneOutdoor
	if outside and outside.atmosphere:
		# ThermalFx owns the actual rain loop and shelter attenuation.
		# Leave the area channel available for wind and quiet wildlife.
		track = zone.ambience_track_at(player.global_position,_current_ambience_track)
		if track.is_empty():
			track = "wind"
		var air := outside.atmosphere
		gain = -10.*outside.grade._indoors()-4.*air.wet
		if track in ["wind","forest_wind"]:
			gain -= 7.*(1.-smoothstep(.4,5.,air.wind*air.wind_exposure))
		elif track in ["birds","crickets"]:
			gain -= 4.+3.*(1.+sin(air.phase+air.elapsed*.056))
		if track == _current_ambience_track:
			AmbienceManager.trim_area(track,gain)
			return
	elif conditions.get("climate", {}).get("precip", "") == "rain":
		track = "rain"
	else:
		track = zone.ambience_track_at(player.global_position, _current_ambience_track)
		if track.is_empty():
			track = ambience_track_for(conditions)
	if track.is_empty() or track == _current_ambience_track:
		return
	_current_ambience_track = track
	AmbienceManager.play_ambience(track,2.,gain)

## Distant calm infected stop simulating until the player approaches or a
## stimulus reaches them (see Infected.on_stimulus).
var _ai_heat_phase := 0
var _ai_sample := ThermalSample.new()

func _update_ai_lod(dt: float) -> void:
	_lod_t -= dt
	if _lod_t > 0.0 or player == null:
		return
	_lod_t = 0.25
	var pp := player.global_position
	zone.update_visited(pp)
	var members := squad()
	_ai_heat_phase = (_ai_heat_phase + 1) % 4
	var index := -1
	for e in infected:
		index += 1
		if not is_instance_valid(e) or e.state == Infected.S.DEAD or e.kind=="drifter":
			continue
		# Each actor's temperature updates once a second, spread across four ticks.
		if thermal != null and index % 4 == _ai_heat_phase:
			e.thermal_update(thermal, _ai_sample, 1.0)
		var d2: float = e.global_position.distance_squared_to(pp)
		if Coop.active():
			d2 = INF
			for member in members:
				if is_valid_combatant(member):
					d2 = minf(d2,e.global_position.distance_squared_to(member.global_position))
		if e.sleeping:
			if d2 < AI_WAKE_DIST * AI_WAKE_DIST:
				e.wake_ai()
		elif d2 > AI_SLEEP_DIST * AI_SLEEP_DIST and e.can_sleep():
			e.sleep_ai()

# ------------------------------------------------------------------ world callbacks

func notify(text: String, kind := "info") -> void:
	if hud:
		hud.notify(text, kind)

func open_container(c: LootContainer) -> void:
	stats.containers_searched += 1
	if thermal != null and not c.has_meta("thermal_seen"):
		c.set_meta("thermal_seen", true)
		var here := ThermalSample.new()
		thermal.sample(c.global_position + Vector3.UP * 0.5, here)
		ItemThermal.expose_loot(c.grid, here.effective_c())
	if inventory_ui:
		inventory_ui.open_with_container(c)

func spawn_loose_item(s: ItemStack, pos: Vector3) -> LooseItem:
	var li := LooseItem.new()
	add_child(li)
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 4.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	li.global_position = hit.position if not hit.is_empty() else pos
	li.setup(s)
	if Coop.phase=="active" and Coop.authority() and Coop.world and Coop.world.scene==self:
		Coop.world.items.spawn(li)
	return li

## `who` picked it up (the local player unless said otherwise).
func on_item_picked(s: ItemStack, who: Node = null) -> void:
	if s.found_in_raid and not s.recovered:
		s.recovered = true
		stats.items_found += 1
		var worth := s.total_value()
		if worth >= 100:
			CharacterProgression.of(who if who != null else player).award("recover", {"source": str(s.get_instance_id()), "scale": clampf(worth / 600.0, 0.3, 2.0)})

func grid_powered() -> bool:
	return machines != null and machines.circuit != null and machines.circuit.grid_on

## Experience that only bringing it home earns.
func _learn_from_extraction(survivor: Player = player) -> void:
	var c := survivor.character
	if survivor.loadout.hands != null and survivor.loadout.hands.found_in_raid:
		c.award("bulky_haul", {"source": str(survivor.loadout.hands.get_instance_id())})
	var air := thermal.state.ambient_c if thermal != null else 20.0
	var th := survivor.thermal
	if th != null and (air <= 0.0 or air >= 32.0) and th.core_min >= 35.5 and th.core_max <= 38.8 and elapsed >= 120.0:
		c.award("weather_extract", {"source": "raid"})

func on_infected_killed(e: Infected, _info: DamageInfo) -> void:
	_credit_kill(e.kind,_info,e)

func show_record(id: String) -> void:
	var r: Dictionary = RecordNote.RECORDS.get(id, {})
	var is_new := not Profile.has_discovery(id) and id not in pending_discoveries
	if is_new:
		pending_discoveries.append(id)
		Sfx.ui("ui_buy", -8.0)
	if inventory_ui and inventory_ui.svc.observe_record(id):
		if inventory_ui.open("Intelligence"):
			inventory_ui.shell.memory.Intelligence.file = "record/" + id
			inventory_ui.shell.memory.Intelligence.filter = "All"
			inventory_ui.shell.refresh()
			return
	if hud:
		hud.show_record(r.get("title", ""), r.get("body", ""), r.get("unlock", "") if is_new else "")

# ------------------------------------------------------------------ outcome

func extract(e: ExtractionPoint) -> void:
	if Coop.active():
		if Coop.authority():
			Coop.world.extract(e)
		return
	if finished:
		return
	extracted_vehicle = e.departing_vehicle(player) if player != null else null
	_learn_from_extraction()
	_finish("extracted", e.display_name)

## Leaving by air: flying an aircraft out over the edge of the operating area. The aircraft
## goes with the player and comes home in the hangar (AircraftHangar.settle).
func extract_by_air(a: Aircraft, where: String) -> void:
	if finished:
		return
	if Coop.active():
		if Coop.authority():
			Coop.world.depart(a,where)
		return
	set_meta("aircraft_extracted", a)
	extracted_vehicle = null
	_learn_from_extraction()
	_finish("extracted", where)

func _on_player_died() -> void:
	if finished or Coop.active():
		return
	notify("You are down.", "danger")
	await get_tree().create_timer(3.5).timeout
	_finish("died", "")

func abandon() -> void:
	if Coop.active():
		Coop.request("abandon")
		return
	_finish("mia", "")

## The vehicle that left with the player, as a garage record. Empty when none did.
func vehicle_result(outcome: String) -> Dictionary:
	if outcome != "extracted" or not is_instance_valid(extracted_vehicle):
		return {}
	var v := extracted_vehicle
	v.lights_on = false
	return {"uid": String(v.get_meta("garage_uid", "")), "type": v.type_id, "data": v.to_dict()}

func build_result(outcome: String, where: String) -> Dictionary:
	var found_items := []
	var value := 0
	for s in Profile.loadout.all_stacks_flat():
		if s.found_in_raid:
			found_items.append({"id": s.id, "count": s.count, "value": s.total_value()})
			value += s.total_value()
	var result := {
		"outcome": outcome,
		"visited_desks": player.get_meta("visited_desks",[]).duplicate() if player else [],
		"west_witness": player.get_meta("west_witness",0) if player else 0,
		"operations": world_events.outcomes() if world_events and world_events.has_method("outcomes") else [],
		"vehicle": vehicle_result(outcome),
		"aircraft": AircraftHangar.raid_result(self, outcome),
		"extract_name": where,
		"duration": elapsed,
		"kills": stats.kills.duplicate(),
		"quest_kills": player.get_meta("quest_kills",{}).duplicate() if player else {},
		"shots": stats.shots,
		"hits": stats.hits,
		"damage_dealt": stats.damage_dealt,
		"damage_taken": player.condition.damage_taken if player else 0.0,
		"distance": player.distance_moved if player else 0.0,
		"found": found_items if outcome == "extracted" else [],
		"value_found": value if outcome == "extracted" else 0,
		"discoveries": pending_discoveries.duplicate() if outcome == "extracted" else [],
		"discoveries_lost": pending_discoveries.duplicate() if outcome != "extracted" else [],
		"infection_before": infection_start.duplicate(),
		"infection_after": Profile.infection.duplicate(),
		"health_before": health_start,
		"health_after": Profile.health,
		"death_cause": player.get_meta("death_cause", "") if player else "",
		"climate": String(thermal.climate.get("name", "")) if thermal else "",
		"core_min": player.thermal.core_min if player and player.thermal else 37.0,
		"core_max": player.thermal.core_max if player and player.thermal else 37.0,
		"conditions": conditions.duplicate(),
		"power_restored": stats.power_restored,
		"helix_activations": player.helix.activations if player else 0,
		"helix_successes": player.helix.successes.size() if player else 0,
		"learned": player.character.ledger.get("gained", {}).duplicate() if player else {},
	}
	if admission>0:
		result["admission"] = admission
	return result

func _finish(outcome: String, where: String) -> void:
	if has_node("FieldReceiver"):
		get_node("FieldReceiver").stop()
	if inventory_ui:
		inventory_ui.abort()
	finished = true
	player.helix.end_all()
	var result := build_result(outcome, where)
	for d in result.discoveries:
		Profile.add_discovery(d)
	Game.set_mouse_captured(false)
	if headless_test:
		set_meta("result", result)
		return
	Game.finish_raid(result)
