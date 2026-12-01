class_name Raid
extends Node3D
## One deployment. Builds the zone, bakes navigation, spawns the player and the
## infected for this raid's conditions, tracks statistics and resolves the outcome.
## Owns no persistent state: the profile applies the returned result.

signal ready_to_play

const POPULATION := {"low": 0.65, "medium": 1.0, "high": 1.35}

var conditions: Dictionary = {}
var rng := RandomNumberGenerator.new()
var zone: Zone
var player: Player
var ballistics: Ballistics
var thermal: ThermalWorld
var machines: ThermalMachines
var hud: Node
var inventory_ui: Node
var nav_regions: Array = []
var nav_ms := 0
var debug_ai := false
var finished := false
var started := false
var elapsed := 0.0
var infected: Array = []
var pending_discoveries: Array = []
var stats := {"kills": {}, "damage_dealt": 0.0, "shots": 0, "hits": 0, "items_found": 0, "value_found": 0, "power_restored": false, "containers_searched": 0}
var infection_start: Dictionary = {}
var health_start := 0.0
var headless_test := false
var _lod_t := 0.0
var _nav_pending := 0
var _nav_meshes: Array = []
var _nav_t0 := 0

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

## The maps a raid can deploy to.
const ZONE_IDS := ["perimeter", "everglades"]

## Rolls raid conditions for a given raid number. Geography never changes.
static func roll_conditions(raid_no: int, discoveries: Array, zone_id := "perimeter") -> Dictionary:
	var glades := zone_id == "everglades"
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s-%d" % [zone_id, raid_no])
	var pop: String = ["low", "medium", "medium", "high"][r.randi() % 4]
	var drain := r.randf() < 0.5 or "survivor_diary" in discoveries
	var ids: Array = ZoneEverglades.INSERTION_IDS if glades else ZonePerimeter.INSERTION_IDS
	var insertion: String = ids[r.randi() % ids.size()]
	var cond := {
		"zone": zone_id,
		"seed": r.randi(),
		"population": pop,
		"insertion": insertion,
		"drain": drain and not glades,
		"drain_known": "survivor_diary" in discoveries,
		"airboat": glades and r.randf() < 0.5,
		"time": "dusk" if r.randf() < 0.3 else "day",
		"weather": "fog" if r.randf() < 0.25 else "clear",
		"raid_no": raid_no,
	}
	cond["climate"] = Climate.roll(raid_no, cond.time, ZoneEverglades.BANNED_CLIMATES if glades else [])
	return cond

func setup(cond: Dictionary) -> void:
	conditions = cond
	rng.seed = int(cond.get("seed", 1))

func _ready() -> void:
	name = "Raid"
	Game.raid = self
	Stimuli.reset()
	Sfx.world_root = self
	Sfx.set_muffled(false)
	ballistics = Ballistics.new()
	ballistics.name = "Ballistics"
	add_child(ballistics)
	zone = make_zone(String(conditions.get("zone", "perimeter")))
	add_child(zone)
	zone.build(rng, conditions)
	thermal = ThermalWorld.new()
	add_child(thermal)
	thermal.setup(conditions, zone.thermal_rooms, headless_test)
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
	_bake_navigation()

static func make_zone(zone_id := "perimeter") -> Zone:
	var path: String = ZoneEverglades.SCENE if zone_id == "everglades" else ZonePerimeter.SCENE
	return (load(path) as PackedScene).instantiate()

func _exit_tree() -> void:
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
	for ix in nx:
		for iz in nz:
			var nm := _nav_template()
			# The border is carved inward from the filter box, so grow the box by it:
			# the baked polygons then end exactly on the tile edge.
			nm.border_size = NAV_BORDER
			nm.filter_baking_aabb = AABB(Vector3(ox + ix * tw - NAV_BORDER, full.position.y, oz + iz * td - NAV_BORDER), Vector3(tw + NAV_BORDER * 2.0, full.size.y, td + NAV_BORDER * 2.0))
			NavigationServer3D.bake_from_source_geometry_data_async(nm, src, func():
				_on_tile_baked.call_deferred(nm, key))

func _on_tile_baked(nm: NavigationMesh, key: String) -> void:
	if not is_inside_tree():
		return
	_nav_meshes.append(nm)
	_nav_pending -= 1
	if _nav_pending > 0:
		return
	_nav_cache[key] = _nav_meshes.duplicate()
	for m in _nav_meshes:
		_add_nav_region(m)
	_on_nav_ready()

func _add_nav_region(nm: NavigationMesh) -> void:
	var reg := NavigationRegion3D.new()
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
	# A sync of the full map takes several seconds, so limit by time, not by frames.
	var sync_t0 := Time.get_ticks_msec()
	while true:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if NavigationServer3D.map_get_iteration_id(map) > it0 + 1 and NavigationServer3D.map_get_closest_point(map, probe).distance_to(probe) < 2.0:
			break
		if Time.get_ticks_msec() - sync_t0 > NAV_SYNC_TIMEOUT_MS:
			push_warning("Navigation did not sync at the spawn in time; paths may fail.")
			break
	nav_ms = Time.get_ticks_msec() - _nav_t0
	_spawn_player()
	_spawn_infected()
	infection_start = Profile.infection.duplicate()
	health_start = Profile.health
	started = true
	ready_to_play.emit()

func _spawn_player() -> void:
	player = Player.new()
	player.setup(Profile.loadout, Profile.character)
	add_child(player)
	player.global_transform = zone.player_spawn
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
		Game.set_mouse_captured(true)

func _spawn_infected() -> void:
	var mult: float = POPULATION.get(conditions.get("population", "medium"), 1.0)
	for sp in zone.enemy_spawns:
		var chance: float = clampf(float(sp.chance) * mult, 0.0, 1.0)
		if rng.randf() > chance:
			continue
		var k: String = sp.kinds[rng.randi() % sp.kinds.size()]
		spawn_infected(k, sp.pos, sp.patrol, sp.rest, sp.territory)

func spawn_infected(k: String, pos: Vector3, patrol: Array = [], rest := false, territory := 0.0) -> Infected:
	var e: Infected
	match k:
		"runner": e = Runner.new()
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

func _process(dt: float) -> void:
	if not started or finished:
		return
	elapsed += dt
	if Input.is_action_just_pressed("debug_ai"):
		debug_ai = not debug_ai
	_update_ai_lod(dt)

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
	_ai_heat_phase = (_ai_heat_phase + 1) % 4
	var index := -1
	for e in infected:
		index += 1
		if not is_instance_valid(e) or e.state == Infected.S.DEAD:
			continue
		# Each actor's temperature updates once a second, spread across four ticks.
		if thermal != null and index % 4 == _ai_heat_phase:
			e.thermal_update(thermal, _ai_sample, 1.0)
		var d2: float = e.global_position.distance_squared_to(pp)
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
func _learn_from_extraction() -> void:
	var c := player.character
	if player.loadout.hands != null and player.loadout.hands.found_in_raid:
		c.award("bulky_haul", {"source": str(player.loadout.hands.get_instance_id())})
	var air := thermal.state.ambient_c if thermal != null else 20.0
	var th := player.thermal
	if th != null and (air <= 0.0 or air >= 32.0) and th.core_min >= 35.5 and th.core_max <= 38.8 and elapsed >= 120.0:
		c.award("weather_extract", {"source": "raid"})

func on_infected_killed(e: Infected, _info: DamageInfo) -> void:
	stats.kills[e.kind] = int(stats.kills.get(e.kind, 0)) + 1

func show_record(id: String) -> void:
	var r: Dictionary = RecordNote.RECORDS.get(id, {})
	var is_new := not Profile.has_discovery(id) and id not in pending_discoveries
	if is_new:
		pending_discoveries.append(id)
		Sfx.ui("ui_buy", -8.0)
	if hud:
		hud.show_record(r.get("title", ""), r.get("body", ""), r.get("unlock", "") if is_new else "")

# ------------------------------------------------------------------ outcome

func extract(e: ExtractionPoint) -> void:
	if finished:
		return
	_learn_from_extraction()
	_finish("extracted", e.display_name)

func _on_player_died() -> void:
	if finished:
		return
	notify("You are down.", "danger")
	await get_tree().create_timer(3.5).timeout
	_finish("died", "")

func abandon() -> void:
	_finish("mia", "")

func build_result(outcome: String, where: String) -> Dictionary:
	var found_items := []
	var value := 0
	for s in Profile.loadout.all_stacks_flat():
		if s.found_in_raid:
			found_items.append({"id": s.id, "count": s.count, "value": s.total_value()})
			value += s.total_value()
	return {
		"outcome": outcome,
		"extract_name": where,
		"duration": elapsed,
		"kills": stats.kills.duplicate(),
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
		"learned": player.character.ledger.get("gained", {}).duplicate() if player else {},
	}

func _finish(outcome: String, where: String) -> void:
	finished = true
	var result := build_result(outcome, where)
	for d in result.discoveries:
		Profile.add_discovery(d)
	Game.set_mouse_captured(false)
	if headless_test:
		set_meta("result", result)
		return
	Game.finish_raid(result)
