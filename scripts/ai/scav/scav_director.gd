class_name ScavDirector
extends Node3D
## The world layer of the native scav simulation. One per raid, created by Raid when the zone
## has scavs. It owns what the native core (ScavSim) cannot hold: bodies, inventories, loot
## containers, corpses and the link to every other Godot system.
##
## Every frame it reports the actors (player, infected, bosses) and the bodies' state to the
## simulation, ticks it, hands motor commands to the bodies and carries out world requests:
## create or remove a body, move items, spend ammunition, lay a body down, make a sound.
## Bodies report back through agent_* callbacks. Nothing here decides what a scav does.
##
## A scav is a record in the simulation. Its ScavAgent body exists only while it is near the
## player or otherwise relevant; the record, its inventory and its consequences persist.

## Native request codes (core/sim.h Req) and actor kinds (core/types.h ActorKind).
enum Req { ACTIVATE, DEACTIVATE, LOOT_TRANSFER, CONSUME, CORPSE, SOUND, AMMO_SPENT, ARRIVAL, APPLY_HEALTH, RELOAD, EQUIP_BEST }
enum Kind { PLAYER, SCAV, INFECTED, BOSS, OTHER }
## Native evidence codes worth relaying to outside listeners (SEEN).
const EVIDENCE_SEEN := 2
## Record ids are below this; other actors (player, infected, bosses) at or above it.
const ACTOR_BASE := 1000000
## Stimulus kinds as the native perception codes them (0 gunshot, 1 footstep, rest by kind).
const SOUND_KINDS := {"gunshot": 0, "footstep": 1, "impact": 2, "door": 3, "door_bash": 3, "slam": 3, "voice": 4, "machinery": 5, "interaction": 6, "cough": 7, "scream": 8, "roar": 8}
## Sounds that are themselves hostile acts.
const HOSTILE_SOUNDS := ["gunshot", "impact"]
## A distant abstract firefight is heard by stimulus listeners this far away.
const FIGHT_STIMULUS_M := 90.0
const FIGHT_AUDIBLE_M := 350.0
## Interaction reach for a body searching a container.
const INTERACT_REACH_M := 3.0
## How long a sleeping infected may go between position reports.
const QUIET_ACTOR_S := 1.0

var raid: Raid
## The native simulation (ScavSim); RefCounted so this script loads without the extension.
var sim: RefCounted
var config: ScavAIConfig
var graph: ScavRegions
var config_issues := PackedStringArray()
## Record id -> ScavInventory, for every record alive or dead.
var inventories: Dictionary = {}
## Record id -> ScavAgent, for every body (alive bodies and corpses).
var agents: Dictionary = {}
## Actor id -> node, and node instance id -> actor id, for non-scav actors.
var actor_nodes: Dictionary = {}
var node_actor: Dictionary = {}
## Loot target id -> LootContainer, and container instance id -> loot target id.
var loot_nodes: Dictionary = {}
var loot_ids: Dictionary = {}
var player_actor := 0
var stats := {"shots": 0, "commands": 0, "stale_commands": 0, "requests": 0, "activations": 0, "deactivations": 0, "corpses": 0, "retired": 0, "loot_moved": 0, "consumed": 0}
## Wall time of the director's own frame work (GDScript side plus native tick), in ms.
var last_ms := 0.0
var last_tick_ms := 0.0

var _now := 0.0
var _weapons: Array[String] = []
var _squad_anchors: Dictionary = {}
var _quiet_t: Dictionary = {}
var _env_t := 0.0
var _relay_t := 0.0
var _defence_t := 0.0
var _relayed: Dictionary = {}
var _relaying := false
var _emitting := false
var _open: LootContainer = null
var _debug_t := 0.0
var _overlay: Node = null
var _hostility: Dictionary = {}

## Whether the native extension is loaded.
static func available() -> bool:
	return ClassDB.class_exists("ScavSim")

## Whether ordinary scavs in this raid run on the native simulation. LH_LEGACY_SCAVS=1 or the
## raid condition legacy_scavs keeps the retired legacy brain, for comparison runs only.
static func wanted(conditions: Dictionary) -> bool:
	if OS.get_environment("LH_LEGACY_SCAVS") == "1" or bool(conditions.get("legacy_scavs", false)):
		return false
	if not available():
		push_warning("Scav AI: the native extension (lasthaul_scav) is not loaded; ordinary scavs use the legacy brain")
		return false
	return true

# ------------------------------------------------------------------ raid start

## Builds the simulation for this raid: configuration, region graph, loot targets, player.
func begin(raid_: Raid) -> void:
	raid = raid_
	name = "ScavDirector"
	sim = ClassDB.instantiate("ScavSim")
	var zone_id := String(raid.conditions.get("zone", ""))
	config = ScavAIConfig.for_zone(zone_id)
	config_issues = sim.configure(config.settings)
	for issue in config_issues:
		push_warning("Scav AI config (%s): %s" % [zone_id, issue])
	sim.begin(hash("scav-%d" % int(raid.conditions.get("seed", 1))))
	sim.set_sight_mask(1 | (1 << 6))
	var points: Array = []
	for sp in raid.zone.enemy_spawns:
		if (sp.kinds as Array).has("scavenger") or sp.kinds.has(Redline.FACTION):
			points.append(sp.pos)
	graph = ScavRegions.build(sim, raid, config, points)
	if not graph.issues.is_empty():
		print_verbose("Scav AI regions (%s): %s" % [zone_id, "; ".join(graph.issues)])
	_register_containers()
	player_actor = int(sim.add_actor(Kind.PLAYER, "player", raid.player.get_instance_id()))
	actor_nodes[player_actor] = raid.player
	node_actor[raid.player.get_instance_id()] = player_actor
	_weapons = _weapon_options()
	_update_environment()
	Stimuli.register(self)

## Adds a record for an authored scav spawn. Returns its id. No body is made here: the
## simulation activates one when the player is near (see prime()).
func add_spawn(sp: Dictionary) -> int:
	if _weapons.is_empty():
		push_error("No magazine-fed weapon with ammunition is available for scavengers")
		return -1
	# The same raid RNG draws as the legacy spawn, so a seed gives the same weapons.
	var rolls: RandomNumberGenerator = sp.get("loadout_rng", raid.rng)
	var weapon_id := _weapons[rolls.randi_range(0, _weapons.size() - 1)]
	var seed_value := rolls.randi()
	var pos: Vector3 = raid._on_navmesh(sp).get("pos", Vector3.ZERO)
	# A reused Whiteout marker must not turn a Redline operator into a contractor.
	var coat := "" if sp.get("faction") == Redline.FACTION else String(sp.get("coat", ""))
	var faction := "mercenary" if coat == "contract" else String(sp.get("faction", "scavenger"))
	var patrol := PackedVector3Array()
	for p in sp.get("patrol", []):
		patrol.append(p)
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var id := int(sim.spawn({
		"pos": pos,
		"yaw": r.randf_range(-PI, PI),
		"squad": _squad_key(String(sp.get("squad_id", "")), pos),
		"faction": faction,
		"coat": coat,
		"label": String(sp.get("area", "")),
		"max_hp": Scavenger.REDLINE_HEALTH if faction == Redline.FACTION else Scavenger.NORMAL_HEALTH,
		"patrol": patrol,
	}))
	if faction == Redline.FACTION:
		weapon_id = Rocket.ITEM if sp.get("rook", false) else Redline.primary(seed_value, weapon_id)
	var inv := ScavInventory.roll(seed_value, weapon_id, faction == Redline.FACTION)
	inventories[id] = inv
	sim.set_supplies(id, inv.supplies())
	return id

## Adds a record and gives it a body at once. For tests, tools and scripted encounters.
func spawn_physical(sp: Dictionary) -> ScavAgent:
	var id := add_spawn(sp)
	if id < 0:
		return null
	sim.force_representation(id, true)
	_handle_requests()
	return agents.get(id)

## Makes the groups already near the player physical before the first frame, so a raid never
## starts with scavs popping in around the insertion.
func prime() -> void:
	var reach := float((sim.current_config().get("lod", {}) as Dictionary).get("activate_m", 115.0))
	var pp := raid.player.global_position
	var squads := {}
	for id in inventories:
		if sim.is_alive(id) and sim.record_position(id).distance_to(pp) <= reach:
			squads[sim.squad_of(id)] = true
	for id in inventories:
		if squads.has(sim.squad_of(id)) and sim.rep_name(id) == "abstract":
			sim.force_representation(id, true)
	_handle_requests()

## Takes every record out of play and removes every body: a harness clearing the map.
func retire_all() -> void:
	if sim == null:
		return
	sim.retire_all()
	for id in agents.keys():
		var a: ScavAgent = agents[id]
		if is_instance_valid(a):
			raid.scavengers.erase(a)
			a.queue_free()
	agents.clear()
	sim.drain_commands()
	sim.drain_requests()

func _exit_tree() -> void:
	Stimuli.unregister(self)

# ------------------------------------------------------------------ frame

func _physics_process(dt: float) -> void:
	if sim == null or raid == null or not raid.started or raid.finished or raid.player == null:
		return
	var t0 := Time.get_ticks_usec()
	_now += dt
	_sync_actors(dt)
	_sync_bodies()
	sim.set_frame_ms(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		cam = raid.player.camera
	var t1 := Time.get_ticks_usec()
	if Coop.phase=="active" and sim.has_method("tick_squad"):
		var views := []
		for member: Player in raid.field_squad():
			if not member.down:
				views.append(member.camera)
		sim.tick_squad(_now,dt,views)
	else:
		sim.tick(_now, dt, cam)
	last_tick_ms = (Time.get_ticks_usec() - t1) / 1000.0
	_dispatch_commands()
	if raid.wildlife:
		_defence_t -= dt
		if _defence_t <= 0.0:
			_defence_t = ScavAgent.SIGHT_CHECK_S
			_defend()
	_handle_requests()
	_env_t -= dt
	if _env_t <= 0.0:
		_env_t = 2.0
		_update_environment()
		_update_open_container()
	_relay_t -= dt
	if _relay_t <= 0.0:
		_relay_t = 1.0
		_relay_intel()
	if raid.debug_ai:
		_debug_t -= dt
		if _debug_t <= 0.0:
			_debug_t = 0.25
			_update_debug_labels()
	_update_overlay()
	last_ms = (Time.get_ticks_usec() - t0) / 1000.0

## A pooled actor must lose its old observer ID before it can be reused.
func forget_proxy(actor: Node) -> void:
	for agent: ScavAgent in agents.values():
		if is_instance_valid(agent) and agent._attack_node==actor:
			agent._cease()
			agent._sees = false
	var key := actor.get_instance_id()
	if node_actor.has(key):
		var id: int = node_actor[key]
		sim.remove_actor(id)
		actor_nodes.erase(id)
		node_actor.erase(key)
		_quiet_t.erase(key)

func _sync_actors(dt: float) -> void:
	for member: Player in raid.squad():
		sim.set_actor(_actor_of(member), member.global_position, member.velocity, _player_visibility(member), raid.is_valid_combatant(member), _player_busy(member), member.crouching)
	for e in raid.infected:
		if not is_instance_valid(e):
			continue
		var id := _actor_of(e)
		var alive := raid.is_valid_combatant(e)
		if alive and e.get("sleeping") == true:
			var key: int = e.get_instance_id()
			var left: float = _quiet_t.get(key, 0.0) - dt
			if left > 0.0:
				_quiet_t[key] = left
				continue
			_quiet_t[key] = QUIET_ACTOR_S
		sim.set_actor(id, e.global_position, e.velocity, 1.0, alive, false, false)
	for s in raid.scavengers:
		if not is_instance_valid(s) or s is ScavAgent:
			continue
		sim.set_actor(_actor_of(s), s.global_position, s.velocity, 1.0, raid.is_valid_combatant(s), false, s.crouched)
	if raid.world_events:
		for u in raid.world_events.ops.units:
			if is_instance_valid(u):
				sim.set_actor(_actor_of(u),u.global_position,Vector3.ZERO,1.0,u.live(),false,false)
	# Forget actors that left the world.
	for id in actor_nodes.keys():
		if id != player_actor and not is_instance_valid(actor_nodes[id]):
			sim.remove_actor(id)
			actor_nodes.erase(id)
	if node_actor.size() > actor_nodes.size() + 8:
		for k in node_actor.keys():
			if not actor_nodes.has(node_actor[k]):
				node_actor.erase(k)

## A new native faction would give distant squads a persistent enemy. Only
## the threatened body gets a fire order, with no pursuit or shared memory.
func _defend() -> void:
	for animal in raid.wildlife.animals:
		if not is_instance_valid(animal) or not is_instance_valid(animal.threat):
			continue
		var guard := animal.threat as ScavAgent
		if guard and raid.are_hostile(guard, animal):
			guard.defend_against(animal)

func _sync_bodies() -> void:
	var removed := false
	for id in agents.keys():
		var a: ScavAgent = agents[id]
		if not is_instance_valid(a) or a.is_queued_for_deletion():
			# Something outside the simulation removed the body: the record leaves play.
			agents.erase(id)
			if sim.is_alive(id):
				sim.retire(id)
				stats.retired += 1
			removed = true
			continue
		if a.state == Scavenger.S.DEAD:
			continue
		if not sim.body_state(id, a.gen, a.global_position, a.velocity, a._facing, a.crouched, a.is_indoor()):
			if not sim.is_alive(id):
				_kill_body(a) # the record died of its wounds, cold or hunger
			elif sim.generation(id) != a.gen:
				raid.scavengers.erase(a) # an orphan of an older activation
				a.queue_free()
				agents.erase(id)
	# A harness that empties raid.scavengers (tests do) clears the whole population.
	if removed and not agents.is_empty():
		return
	if removed and _no_living_bodies_listed():
		retire_all()

func _no_living_bodies_listed() -> bool:
	for s in raid.scavengers:
		if is_instance_valid(s) and s is ScavAgent:
			return false
	return true

func _dispatch_commands() -> void:
	for c in sim.drain_commands():
		var a: ScavAgent = agents.get(int(c.scav))
		if a == null or not is_instance_valid(a) or a.gen != int(c.gen):
			stats.stale_commands += 1
			continue
		stats.commands += 1
		a.command(c)

# ------------------------------------------------------------------ requests

func _handle_requests() -> void:
	# Activation can queue more requests (the body's health): drain until quiet.
	for _pass in 3:
		var qs: Array = sim.drain_requests()
		if qs.is_empty():
			return
		for q in qs:
			stats.requests += 1
			match int(q.type):
				Req.ACTIVATE: _activate(q)
				Req.DEACTIVATE: _deactivate(q)
				Req.LOOT_TRANSFER: _loot_transfer(q)
				Req.CONSUME: _consume(q)
				Req.CORPSE: _corpse(q)
				Req.SOUND: _fight_sound(q)
				Req.AMMO_SPENT: _ammo_spent(q)
				Req.ARRIVAL: _arrival(q)
				Req.APPLY_HEALTH: _apply_health(q)
				Req.RELOAD: _abstract_reload(q)
				Req.EQUIP_BEST: _abstract_equip(q)

func _activate(q: Dictionary) -> void:
	var id := int(q.scav)
	var gen := int(q.gen)
	var inv: ScavInventory = inventories.get(id)
	var old: ScavAgent = agents.get(id)
	if old != null and is_instance_valid(old):
		raid.scavengers.erase(old)
		old.queue_free()
	if inv == null:
		sim.bind_body(id, gen, 0)
		return
	var pos: Vector3 = q.pos
	var nav := raid.routes.closest(raid.get_world_3d().navigation_map, pos)
	if nav != Vector3.INF and nav.distance_to(pos) < 4.0:
		pos = nav
	var a := ScavAgent.new()
	a.name = "Scav_%d" % id
	a.setup_agent(self, raid, id, gen, inv, pos, float(q.f0), String(sim.faction_of(id)), String(sim.squad_of(id)), String(sim.coat_of(id)))
	raid.add_child(a)
	a.hp = maxf(1.0, float(sim.record_health(id)))
	agents[id] = a
	raid.scavengers.append(a)
	if a.coat != "" and raid.zone.get("population") != null:
		raid.zone.population.uniform(a, a.coat)
	stats.activations += 1
	sim.bind_body(id, gen, a.get_instance_id())

func _deactivate(q: Dictionary) -> void:
	var id := int(q.scav)
	var a: ScavAgent = agents.get(id)
	if a == null or not is_instance_valid(a) or a.gen != int(q.gen) or a.state == Scavenger.S.DEAD:
		return
	raid.scavengers.erase(a)
	agents.erase(id)
	a.queue_free()
	stats.deactivations += 1

func _loot_transfer(q: Dictionary) -> void:
	var id := int(q.scav)
	var key := int(q.key)
	var inv: ScavInventory = inventories.get(id)
	var c: LootContainer = loot_nodes.get(key)
	if inv == null or c == null or not is_instance_valid(c) or c.grid == null or _in_use(c):
		sim.loot_result(id, key, 0, 0.0)
		return
	var candidates: Array = c.grid.stacks()
	var features := PackedFloat32Array()
	for s in candidates:
		features.append_array(PackedFloat32Array(inv.features(s)))
	var scores: PackedFloat32Array = sim.evaluate_items(id, features)
	var moved: Array = inv.take_from(c.grid, scores, candidates, int(q.i0))
	if not c.searched:
		c.mark_searched()
	if c is AircraftCache:
		_tamper(id, inv, c as AircraftCache)
	_update_loot(key)
	stats.loot_moved += int(moved[0])
	sim.loot_result(id, key, int(moved[0]), float(moved[1]))
	sim.set_supplies(id, inv.supplies())
	var a: ScavAgent = agents.get(id)
	if a != null and is_instance_valid(a) and a.state != Scavenger.S.DEAD:
		a.refresh_gear()

func _consume(q: Dictionary) -> void:
	var id := int(q.scav)
	var inv: ScavInventory = inventories.get(id)
	if inv == null:
		return
	var eff := inv.consume(int(q.i0))
	if eff.is_empty():
		sim.set_supplies(id, inv.supplies())
		return
	stats.consumed += 1
	sim.item_effect(id, int(q.i0), eff.heal, eff.stop_bleed, eff.energy, eff.hydration)
	sim.set_supplies(id, inv.supplies())

## A scav that died with no body in the world: its body is laid where it fell, with
## everything it carried.
func _corpse(q: Dictionary) -> void:
	var id := int(q.scav)
	var inv: ScavInventory = inventories.get(id)
	if inv == null:
		return
	var a: ScavAgent = agents.get(id)
	if a != null and is_instance_valid(a):
		if a.state == Scavenger.S.DEAD:
			return
		raid.scavengers.erase(a)
		a.queue_free()
	var pos: Vector3 = q.pos
	var nav := raid.routes.closest(raid.get_world_3d().navigation_map, pos)
	if nav != Vector3.INF and nav.distance_to(pos) < 4.0:
		pos = nav
	a = ScavAgent.new()
	a.name = "ScavBody_%d" % id
	a.setup_agent(self, raid, id, int(q.gen), inv, pos, float(q.f0), String(sim.faction_of(id)), String(sim.squad_of(id)), String(sim.coat_of(id)))
	raid.add_child(a)
	if a.coat != "" and raid.zone.get("population") != null:
		raid.zone.population.uniform(a, a.coat)
	a.lay_dead()
	agents[id] = a
	_register_corpse(a)

func _fight_sound(q: Dictionary) -> void:
	var pos: Vector3 = q.pos
	var source := int(q.key)
	sim.sound(pos, float(q.f0), 0, source, true)
	_emitting = true
	Stimuli.emit(pos, FIGHT_STIMULUS_M, "gunshot", null)
	_emitting = false
	if raid.player != null and raid.player.global_position.distance_to(pos) < FIGHT_AUDIBLE_M:
		var inv: ScavInventory = inventories.get(source)
		var cue := "shot_rifle"
		if inv != null and inv.weapon != null:
			var w: Dictionary = inv.weapon.def().get("weapon", {})
			var sound := String(w.get("sound", w.get("model", "rifle")))
			cue = "shot_" + ("carbine" if sound == "ar15" else sound)
		Sfx.play_at(cue, pos + Vector3.UP * 1.4, -3.0, FIGHT_AUDIBLE_M)

func _ammo_spent(q: Dictionary) -> void:
	var inv: ScavInventory = inventories.get(int(q.scav))
	if inv != null:
		inv.spend(int(q.i0))

func _abstract_reload(q: Dictionary) -> void:
	var id := int(q.scav)
	var inv: ScavInventory = inventories.get(id)
	if inv != null:
		inv.reload()
		sim.set_supplies(id, inv.supplies())

func _abstract_equip(q: Dictionary) -> void:
	var id := int(q.scav)
	var inv: ScavInventory = inventories.get(id)
	if inv == null:
		return
	inv.equip_best()
	sim.set_supplies(id, inv.supplies())
	var a: ScavAgent = agents.get(id)
	if a != null and is_instance_valid(a) and a.state != Scavenger.S.DEAD:
		a.refresh_gear()

## A new arrival needs its kit; it enters play abstract at an insertion region.
func _arrival(q: Dictionary) -> void:
	var id := int(q.scav)
	if _weapons.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash("arrival-%d-%d" % [int(raid.conditions.get("seed", 1)), id])
	var inv := ScavInventory.roll(r.randi(), _weapons[r.randi_range(0, _weapons.size() - 1)])
	inventories[id] = inv
	sim.set_supplies(id, inv.supplies())

func _apply_health(q: Dictionary) -> void:
	var a: ScavAgent = agents.get(int(q.scav))
	if a == null or not is_instance_valid(a) or a.state == Scavenger.S.DEAD:
		return
	a.hp = float(q.f0)
	if a.hp <= 0.0:
		_kill_body(a)

func _kill_body(a: ScavAgent) -> void:
	var info := DamageInfo.new()
	info.kind = DamageInfo.Kind.ENVIRONMENT
	info.amount = maxf(a.hp, 0.0) + 1.0
	info.point = a.global_position
	a.die(info)

# ------------------------------------------------------------------ body callbacks

func agent_event(a: ScavAgent, e: int, seq: int, pos: Vector3, aux: Vector3, i0: int, f0: float) -> void:
	sim.body_event(a.record_id, a.gen, seq, e, pos, aux, i0, f0)
	if e == ScavAgent.Ev.SHOT_FIRED:
		stats.shots += 1
		sim.set_supplies(a.record_id, {"mag": a.weapon_stack.rounds if a.weapon_stack != null else 0})

func agent_damaged(a: ScavAgent, amount: float, zone: int, info: DamageInfo) -> void:
	var attacker := 0
	var seen := false
	var src := info.source as Node3D
	if src != null and is_instance_valid(src):
		attacker = _actor_of(src)
		seen = _body_sees(a, src)
	sim.body_damaged(a.record_id, a.gen, amount, zone, attacker, info.direction, seen)

func agent_died(a: ScavAgent, info: DamageInfo) -> void:
	var killer := 0
	if info != null and info.source != null and is_instance_valid(info.source):
		killer = _actor_of(info.source)
	sim.body_died(a.record_id, a.gen, killer)
	_register_corpse(a)

## Uses one item from the body's inventory, on itself or (key) on an ally record.
func use_item(a: ScavAgent, kind: int, key: int) -> bool:
	var inv: ScavInventory = inventories.get(a.record_id)
	if inv == null:
		return false
	var eff := inv.consume(kind)
	sim.set_supplies(a.record_id, inv.supplies())
	if eff.is_empty():
		return false
	stats.consumed += 1
	var target := key if key != 0 and sim.is_alive(key) else a.record_id
	sim.item_effect(target, kind, eff.heal, eff.stop_bleed, eff.energy, eff.hydration)
	return true

func supplies_changed(id: int) -> void:
	var inv: ScavInventory = inventories.get(id)
	if inv != null:
		sim.set_supplies(id, inv.supplies())

func can_interact(a: ScavAgent, key: int) -> bool:
	var c: LootContainer = loot_nodes.get(key)
	if c == null or not is_instance_valid(c) or _in_use(c):
		return false
	# Most scavs walk up to a parked aircraft, look it over and leave it be. Only the greedy or
	# the reckless climb in.
	if c is AircraftCache and not _robs_aircraft(a.record_id):
		return false
	var d := c.global_position - a.global_position
	return Vector2(d.x, d.z).length() <= INTERACT_REACH_M and absf(d.y) < 2.5

func cover_taken(p: Vector3, asker: Node) -> bool:
	for id in agents:
		var a: ScavAgent = agents[id]
		if a != asker and is_instance_valid(a) and a.state != Scavenger.S.DEAD and a._hold_spot != Vector3.INF and a._hold_spot.distance_to(p) < 2.5:
			return true
	return raid.squad_cover_taken("", p, asker as Scavenger)

func node_for_actor(id: int) -> Node3D:
	if id <= 0:
		return null
	var n: Node3D = agents.get(id) if id < ACTOR_BASE else actor_nodes.get(id)
	return n if n != null and is_instance_valid(n) else null

# ------------------------------------------------------------------ stimuli and squads

## Hears every stimulus in the raid; the native perception decides who heard it.
func hearing_mult() -> float:
	return 1.0e9

func on_stimulus(pos: Vector3, rad: float, skind: String, source: Node, _distance: float) -> void:
	if _emitting or sim == null:
		return
	var src := 0
	if source != null and is_instance_valid(source):
		src = _actor_of(source)
	# An aircraft is machinery to a scav: worth a look, and a reason to get under cover.
	var k := 5 if AircraftNoise.is_aircraft(skind) else int(SOUND_KINDS.get(skind, 6))
	sim.sound(pos, rad, k, src, skind in HOSTILE_SOUNDS)

## A squad report from outside the simulation (a boss or legacy squad) to a native group.
func communicate(squad: String, actor: Node3D, pos: Vector3) -> void:
	if _relaying or sim == null or actor == null or not is_instance_valid(actor):
		return
	sim.communicate(squad, _actor_of(actor), pos, 0.0)

## 1 when the faction table makes two factions hostile, 0 when not, -1 when it does not know
## one of them. A player can provoke Redline during the raid.
func factions_hostile(a: String, b: String) -> int:
	if a == b:
		return 0
	if a == "player" or b == "player":
		return int(raid.redline_alert) if Redline.FACTION in [a,b] else 1
	var key := a + "|" + b
	if _hostility.has(key):
		return _hostility[key]
	var names: Array = (sim.current_config().get("factions", {}) as Dictionary).get("names", [])
	var h := -1
	if names.has(a) and names.has(b):
		h = 1 if int(sim.relation(a, b)) < 0 else 0
	_hostility[key] = h
	return h

## Keys of the native groups not hostile to a faction (a boss's security squads).
func squad_keys(friendly_to: String) -> Array[String]:
	var out: Array[String] = []
	if sim == null:
		return out
	for g in sim.list_groups():
		if not g.dissolved and int(g.living) > 0 and int(sim.relation(String(g.faction), friendly_to)) > 0:
			out.append(String(g.key))
	return out

## First-hand sightings of the player go to the raid's squad board, where bosses read them.
func _relay_intel() -> void:
	var listening := false
	for s in raid.scavengers:
		if is_instance_valid(s) and not (s is ScavAgent) and s.state != Scavenger.S.DEAD:
			listening = true
			break
	if not listening:
		return
	_relaying = true
	for g in sim.list_groups():
		if g.dissolved or int(g.living) <= 0:
			continue
		for rec in sim.group_intel(g.key):
			var member = actor_nodes.get(int(rec.actor))
			if not member is Player or not raid.is_valid_combatant(member) or int(rec.informant) == 0 or int(rec.evidence) != EVIDENCE_SEEN or float(rec.confidence) < 0.5:
				continue
			if float(rec.time) <= float(_relayed.get(g.key, -1.0)):
				continue
			_relayed[g.key] = float(rec.time)
			raid.share_squad_target(String(g.key), member, rec.pos)
	_relaying = false

## One squad's spawns far apart (a work crew spread over a site) form separate groups.
func _squad_key(squad: String, pos: Vector3) -> String:
	if squad == "":
		return ""
	var anchors: Array = _squad_anchors.get(squad, [])
	for entry in anchors:
		if (entry[0] as Vector3).distance_to(pos) <= config.squad_split_m:
			return entry[1]
	var key := squad if anchors.is_empty() else "%s@%d" % [squad, anchors.size() + 1]
	anchors.append([pos, key])
	_squad_anchors[squad] = anchors
	return key

# ------------------------------------------------------------------ actors and world

func _actor_of(n: Object) -> int:
	if n == null or not is_instance_valid(n):
		return 0
	if n is ScavAgent:
		return (n as ScavAgent).record_id
	var key := n.get_instance_id()
	if node_actor.has(key):
		return node_actor[key]
	var kind := Kind.OTHER
	var faction := ""
	if n is Player:
		kind = Kind.PLAYER
		faction = "player"
	elif n.has_meta("event_faction") and n.has_method("live"):
		faction = "eidolon"
	elif n is Infected:
		kind = Kind.INFECTED
		faction = "infected"
	elif n is Scavenger:
		kind = Kind.BOSS
		faction = String(n.get_meta("faction", "scavenger"))
	else:
		return 0
	var id := int(sim.add_actor(kind, faction, key))
	node_actor[key] = id
	actor_nodes[id] = n
	return id

func _player_visibility(p: Player) -> float:
	var v := 1.0
	if p.dpm != null and p.dpm.state.stance == DPMState.Stance.PRONE:
		v *= 0.45
	elif p.crouching:
		v *= 0.6
	var speed := Vector2(p.velocity.x, p.velocity.z).length()
	if speed < 0.3:
		v *= 0.6
	elif speed > 4.0:
		v *= 1.35
	v *= p.character.mod("visibility_mult")
	v *= p.light_detect_mult()
	return clampf(v, 0.05, 3.0)

func _player_busy(p: Player) -> bool:
	return p.weapons.state == "reloading" or p.condition.using_item() or p.ui_open or p.hold_target != null or p.carrying_bulky()

## Whether a body could see who hit it: in range, roughly in front, and in the open.
func _body_sees(a: ScavAgent, src: Node3D) -> bool:
	var delta := src.global_position - a.global_position
	if delta.length() > 120.0:
		return false
	var forward := Vector3(-sin(a._facing), 0, -cos(a._facing))
	var flat := Vector3(delta.x, 0, delta.z)
	if flat.length() > 3.0 and rad_to_deg(forward.angle_to(flat.normalized())) > 75.0:
		return false
	return a.line_of_sight(a.eye_pos(), raid.actor_eye_pos(src))

func _update_environment() -> void:
	var ambient := 15.0
	if raid.thermal != null:
		ambient = raid.thermal.state.ambient_c
	sim.set_environment(String(raid.conditions.get("time", "day")) == "dusk", String(raid.conditions.get("weather", "clear")) == "fog", ambient)

func _weapon_options() -> Array[String]:
	var options: Array[String] = []
	for id in ItemDB.items:
		var w: Dictionary = ItemDB.weapon(id)
		if not w.is_empty() and w.get("reload_style", "mag") == "mag" and not bool(ItemDB.get_def(id).get("boss_only", false)) and not ItemDB.ammo_ids_for_caliber(String(w.get("caliber", ""))).is_empty():
			options.append(String(id))
	options.sort()
	return options

# ------------------------------------------------------------------ loot targets

func _register_containers() -> void:
	for c in raid.zone.containers:
		if not is_instance_valid(c) or not (c is LootContainer) or c.grid == null or c.hidden:
			continue
		_add_loot(c, false, 0)

func _add_loot(c: LootContainer, body: bool, body_of: int) -> int:
	var key := int(sim.add_loot_target(c.global_position, float(c.grid_value()), _item_count(c), c.locked, body, body_of))
	loot_nodes[key] = c
	loot_ids[c.get_instance_id()] = key
	c.grid.changed.connect(_update_loot.bind(key))
	return key

func _register_corpse(a: ScavAgent) -> void:
	if a.corpse == null or loot_ids.has(a.corpse.get_instance_id()):
		return
	var key := _add_loot(a.corpse, true, a.record_id)
	sim.corpse_created(a.record_id, key)
	stats.corpses += 1

func _update_loot(key: int) -> void:
	var c: LootContainer = loot_nodes.get(key)
	if c == null or not is_instance_valid(c):
		sim.update_loot_target(key, 0.0, 0, false, false)
		return
	sim.update_loot_target(key, float(c.grid_value()), _item_count(c), _in_use(c), true)

## A tank with fuel in it counts as one more thing to take.
func _item_count(c: LootContainer) -> int:
	var n := c.grid.stacks().size()
	if c is AircraftCache and (c as AircraftCache).aircraft.state.fuel_l > 1.0:
		n += 1
	return n

func _in_use(c: LootContainer) -> bool:
	return _player_using(c) or (c is AircraftCache and not (c as AircraftCache).open_to_scavs())

# ------------------------------------------------------------------ parked aircraft

## Offers a parked aircraft to the simulation as a loot target, or moves the offer to where it
## now stands. Called by AircraftOps about once a second for each aircraft in the raid.
func watch_aircraft(a: Aircraft) -> void:
	if sim == null or a == null or not is_instance_valid(a) or a.cargo == null:
		return
	var c := AircraftCache.of(a)
	if c.key >= 0 and c.registered_at.distance_to(c.global_position) < 4.0:
		_update_loot(c.key)
		return
	if not c.open_to_scavs():
		if c.key >= 0:
			_update_loot(c.key)
		return
	if c.key >= 0:
		# Flown and parked somewhere else: the old spot is empty now.
		sim.update_loot_target(c.key, 0.0, 0, false, false)
		loot_nodes.erase(c.key)
		loot_ids.erase(c.get_instance_id())
		for conn in c.grid.changed.get_connections():
			if conn.callable.get_object() == self:
				c.grid.changed.disconnect(conn.callable)
	c.key = _add_loot(c, false, 0)
	c.registered_at = c.global_position
	stats["aircraft_targets"] = int(stats.get("aircraft_targets", 0)) + 1

func _aircraft_cfg() -> Dictionary:
	return AircraftDB.section("scavs")

func _robs_aircraft(id: int) -> bool:
	var p: Dictionary = sim.personality(id)
	var cfg := _aircraft_cfg()
	var greed := float(p.get("greed", 50.0)) * 0.01
	var nerve := float(p.get("bravery", 50.0)) * 0.01 * (1.0 - float(p.get("caution", 50.0)) * 0.01)
	return greed >= float(cfg.get("greed_min", 0.62)) or nerve >= float(cfg.get("reckless_min", 0.5))

## Having taken from the bay, the scav may drain the tank into a can it carries off, and a
## volatile one may wreck something on the way out. Every litre and every hit is real.
func _tamper(id: int, inv: ScavInventory, c: AircraftCache) -> void:
	var a := c.aircraft
	if a == null or not is_instance_valid(a):
		return
	var p: Dictionary = sim.personality(id)
	var cfg := _aircraft_cfg()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tamper-%d-%d-%d" % [id, a.get_instance_id(), int(_now)])
	var greed := float(p.get("greed", 50.0)) * 0.01
	var item := String(a.def.fuel.item)
	var can_l := float(ItemDB.get_def(item).get("fuel", {}).get("litres", 20))
	if a.state.fuel_l > 1.0 and rng.randf() < greed * float(cfg.get("siphon_chance", 0.9)):
		var can := ItemStack.create(item)
		var litres := minf(a.state.fuel_l, can_l)
		can.durability = litres
		can.found_in_raid = true
		if inv.pack.can_fit(can) and inv.pack.add_auto(can):
			a.state.fuel_l -= litres
			inv.version += 1
			a.set_meta("tampered", String(a.get_meta("tampered", "")) + "s")
			Stimuli.emit(c.global_position, 9.0, "interaction", null)
			stats["siphoned_l"] = float(stats.get("siphoned_l", 0.0)) + litres
	var spite := float(p.get("aggression", 50.0)) * 0.01 * (1.0 - float(p.get("discipline", 50.0)) * 0.01)
	if spite >= float(cfg.get("sabotage_min", 0.35)) and rng.randf() < float(cfg.get("sabotage_chance", 0.5)):
		var hit := a.state.max_health() * rng.randf_range(float(cfg.sabotage_damage[0]), float(cfg.sabotage_damage[1]))
		# Never the last blow: a vandal leaves a broken aircraft, not a destroyed one.
		hit = minf(hit, maxf(a.state.health - a.state.max_health() * 0.12, 0.0))
		if hit > 0.0:
			a.state.damage(hit)
			a.refresh()
			a.set_meta("tampered", String(a.get_meta("tampered", "")) + "d")
			Stimuli.emit(c.global_position, 24.0, "impact", null)
			stats["sabotaged"] = int(stats.get("sabotaged", 0)) + 1

func _player_using(c: LootContainer) -> bool:
	var ui = raid.inventory_ui
	return ui != null and raid.player != null and raid.player.ui_open and ui.get("container") == c

## The container the player has open is in use; scavs leave it alone until it is closed.
func _update_open_container() -> void:
	var ui = raid.inventory_ui
	var now: LootContainer = null
	if ui != null and raid.player.ui_open and ui.get("container") is LootContainer:
		now = ui.get("container")
	if now == _open:
		return
	var was := _open
	_open = now
	for c in [was, now]:
		if c != null and is_instance_valid(c) and loot_ids.has(c.get_instance_id()):
			_update_loot(loot_ids[c.get_instance_id()])

# ------------------------------------------------------------------ debugging

func _update_debug_labels() -> void:
	for rec in sim.list_records():
		var a: ScavAgent = agents.get(int(rec.id))
		if a == null or not is_instance_valid(a) or a.state == Scavenger.S.DEAD:
			continue
		a.debug_text = "#%d %s\n%s · %s · %s\nhp %d%s" % [int(rec.id), String(rec.group), String(rec.action), String(rec.alert), String(rec.band), int(rec.hp), "  ★" if rec.leader else ""]

func _update_overlay() -> void:
	if raid.debug_ai and _overlay == null and DisplayServer.get_name() != "headless":
		_overlay = load("res://scripts/ai/scav/scav_debug_overlay.gd").new()
		_overlay.director = self
		add_child(_overlay)
	if _overlay != null:
		_overlay.visible = raid.debug_ai
