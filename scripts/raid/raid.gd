class_name Raid
extends Node3D
## One deployment. Builds the zone, bakes navigation, spawns the player and the
## infected for this raid's conditions, tracks statistics and resolves the outcome.
## Owns no persistent state: the profile applies the returned result.

signal ready_to_play

const POPULATION := {"low": 0.65, "medium": 1.0, "high": 1.35}

var conditions: Dictionary = {}
var rng := RandomNumberGenerator.new()
var zone: ZoneHalden
var player: Player
var ballistics: Ballistics
var hud: Node
var inventory_ui: Node
var nav_region: NavigationRegion3D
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

## Rolls raid conditions for a given raid number. Geography never changes.
static func roll_conditions(raid_no: int, discoveries: Array) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("halden-%d" % raid_no)
	var pop: String = ["low", "medium", "medium", "high"][r.randi() % 4]
	var breach := r.randf() < 0.5 or "survivor_diary" in discoveries
	return {
		"seed": r.randi(),
		"population": pop,
		"breach": breach,
		"breach_known": "survivor_diary" in discoveries,
		"time": "dusk" if r.randf() < 0.3 else "day",
		"weather": "fog" if r.randf() < 0.25 else "clear",
		"raid_no": raid_no,
	}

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
	zone = ZoneHalden.new()
	add_child(zone)
	zone.build(rng, conditions)
	_bake_navigation()

func _exit_tree() -> void:
	if Game.raid == self:
		Game.raid = null
	Stimuli.reset()
	Sfx.set_muffled(false)
	Sfx.world_root = null

func _bake_navigation() -> void:
	nav_region = NavigationRegion3D.new()
	var nm := NavigationMesh.new()
	nm.cell_size = 0.2
	nm.cell_height = 0.1
	nm.agent_radius = 0.3
	nm.agent_height = 1.6
	nm.agent_max_climb = 0.35
	nm.agent_max_slope = 42.0
	nm.region_min_size = 4.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.filter_baking_aabb = AABB(Vector3(-106, -2, -89), Vector3(208, 16, 178))
	add_child(nav_region)
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, zone)
	NavigationServer3D.bake_from_source_geometry_data_async(nm, src, func():
		_on_nav_baked.call_deferred(nm))

func _on_nav_baked(nm: NavigationMesh) -> void:
	if not is_inside_tree():
		return
	nav_region.navigation_mesh = nm
	# Wait until the navigation map has synced the new region before agents query paths.
	var map := get_world_3d().navigation_map
	for i in 240:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_closest_point(map, zone.player_spawn.origin).distance_to(zone.player_spawn.origin) < 2.0:
			break
	_spawn_player()
	_spawn_infected()
	infection_start = Profile.infection.duplicate()
	health_start = Profile.health
	started = true
	ready_to_play.emit()

func _spawn_player() -> void:
	player = Player.new()
	player.setup(Profile.loadout)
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

# ------------------------------------------------------------------ world callbacks

func notify(text: String, kind := "info") -> void:
	if hud:
		hud.notify(text, kind)

func open_container(c: LootContainer) -> void:
	stats.containers_searched += 1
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

func on_item_picked(s: ItemStack) -> void:
	if s.found_in_raid:
		stats.items_found += 1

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
		"conditions": conditions.duplicate(),
		"power_restored": stats.power_restored,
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
