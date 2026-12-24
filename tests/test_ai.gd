extends RefCounted
## Behavioural playtests: real agents on the real navmesh, scripted player.

var t

## A point on the open ballfield, offset from the AI test origin.
func _f(r: Raid, x: float, y: float, z: float) -> Vector3:
	return (r.zone.landmarks.ai_field as Vector3) + Vector3(x, y, z)

func _raid(n: int) -> Raid:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(n, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	r.clear_infected()
	r.clear_scavengers()
	await t.get_tree().physics_frame
	return r

func test_scavengers_share_targets_and_leave_a_searchable_body() -> void:
	var r: Raid = await _raid(21)
	var spawn := {"pos": _f(r, 4, 0.1, 4), "squad_id": "test_squad"}
	r.rng.seed = 83
	var lead := r.spawn_scavenger(spawn)
	var lead_weapon := lead.weapon_stack.id
	r.rng.seed = 83
	var wing := r.spawn_scavenger(spawn)
	t.eq(wing.weapon_stack.id, lead_weapon, "weapon roll follows the raid RNG seed")
	t.eq(wing.weapon_stack.ammo_type, lead.weapon_stack.ammo_type, "matching ammo follows the weapon definition")
	t.check(r.are_hostile(lead, r.player), "scavengers are hostile to the player")
	if OS.get_environment("LH_LEGACY_SCAVS") == "1":
		lead._set_target(r.player)
		await _sim(r, 1.0)
		t.eq(wing.target, r.player, "legacy wing follows the delayed call")
	else:
		t.check(wing is ScavAgent, "native wing created")
		if not wing is ScavAgent:
			await _done(r)
			return
		var director := r.scav_director
		var id := (wing as ScavAgent).record_id
		director.communicate(wing.squad_id, r.player, r.player.global_position)
		var early: Dictionary = director.sim.inspect(id)
		t.check(early.memory.is_empty(), "no immediate radio contact")
		await _sim(r, 1.8)
		var later: Dictionary = director.sim.inspect(id)
		t.check(later.memory.any(func(m): return m.source == "ally" and m.target == director.player_actor and not m.identified), "native report supplies evidence without personal sight")
	t.eq(r.squad_rank(lead), 0, "first squad member holds the firing position")
	t.eq(r.squad_rank(wing), 1, "second squad member takes the flanking role")
	var infected := r.spawn_infected("runner", _f(r, -4, 0.1, 4))
	t.check(r.are_hostile(lead, infected), "scavengers are hostile to infected")
	var weapon_id := lead.weapon_stack.id
	var ammo_id := lead.weapon_stack.ammo_type
	var hitbox := lead._hitboxes[0]
	var info := DamageInfo.ballistic(1000.0, 100.0, lead.global_position, Vector3.FORWARD, r.player, "test")
	var result: Dictionary = lead.apply_hit(info, hitbox)
	t.check(result.killed, "player damage kills a scavenger")
	t.eq(r.stats.kills.get("scavenger", 0), 1, "scavenger kill is recorded")
	t.check(lead.corpse != null, "a dead scavenger is a container")
	t.check(not lead.corpse.searched, "its body still has to be searched")
	var held := {}
	for item: ItemStack in lead.corpse.grid.stacks():
		held[item.id] = item
	t.check(held.has(weapon_id), "the body holds its weapon")
	t.check(held.has(ammo_id), "the body holds reserve ammunition")
	t.check(r.find_children("*", "LooseItem", true, false).all(func(i: LooseItem): return i.stack.id != weapon_id), "the weapon is not also lying loose")
	t.check(lead.corpse.get_prompt(r.player).begins_with("Search"), "the player is prompted to search it")
	t.check(lead.corpse.get_interact_time(r.player) > 0.0, "searching takes time")
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	var at := lead.corpse.global_position
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at, 1 << 4)
	var hit := r.get_world_3d().direct_space_state.intersect_ray(ray)
	t.check(not hit.is_empty() and r.player._resolve_interactable(hit.collider) == lead.corpse, "the interaction ray finds the body")
	lead.corpse.interact(r.player)
	t.check(lead.corpse.searched, "searching opens it")
	await _done(r)

func _place_player(r: Raid, pos: Vector3, yaw_deg: float) -> void:
	r.player.global_position = pos
	r.player.velocity = Vector3.ZERO
	r.player._yaw = deg_to_rad(yaw_deg)
	r.player._pitch = 0.0

func _sim(r: Raid, seconds: float, each: Callable = Callable()) -> void:
	var frames := int(seconds * 60.0)
	for i in frames:
		if each.is_valid():
			if each.call(i):
				return
		await t.get_tree().physics_frame

func _done(r: Raid) -> void:
	r.queue_free()
	await t.get_tree().process_frame

func test_runner_answers_gunfire_and_attacks() -> void:
	var r: Raid = await _raid(11)
	_place_player(r, _f(r, 0, 0.1, 0), 0)
	var e := r.spawn_infected("runner", _f(r, 0, 0.1, 28))
	await _sim(r, 0.5)
	var h0 := Profile.health
	Stimuli.emit(r.player.global_position, 90.0, "gunshot", r.player)
	var reached := {"v": false}
	await _sim(r, 14.0, func(_i):
		_place_player(r, _f(r, 0, 0.1, 0), 0)
		if Profile.health < h0:
			reached.v = true
			return true
		return false)
	t.check(e.state in [Infected.S.CHASE, Infected.S.ATTACK, Infected.S.INVESTIGATE, Infected.S.SEARCH] or reached.v, "runner reacted to gunfire (state %s)" % Infected.STATE_NAMES[e.state])
	t.check(reached.v, "runner crossed 28 m and hit the player")
	await _done(r)

func test_stalker_ambushes_from_behind() -> void:
	var r: Raid = await _raid(12)
	_place_player(r, _f(r, 0, 0.1, 0), 0)   # facing north (-z)
	var e := r.spawn_infected("stalker", _f(r, 0, 0.1, 14))  # behind the player
	var states := {}
	var hit := {"v": false}
	var h0 := Profile.health
	await _sim(r, 25.0, func(i):
		_place_player(r, _f(r, 0, 0.1, 0), 0)
		if i % 50 == 0:
			Stimuli.emit(r.player.global_position, 9.0, "footstep", r.player)
		states[Infected.STATE_NAMES[e.state]] = true
		if Profile.health < h0:
			hit.v = true
			return true
		return false)
	t.check(states.has("STALK"), "stalker stalked the player (%s)" % str(states.keys()))
	t.check(hit.v, "stalker ambushed a player with their back turned")
	await _done(r)

func test_stalker_retreats_when_watched() -> void:
	var r: Raid = await _raid(13)
	_place_player(r, _f(r, 0, 0.1, 0), 180)  # facing south toward the stalker
	var e := r.spawn_infected("stalker", _f(r, 0, 0.1, 12))
	e.target = r.player
	e.awareness = 1.0
	e.set_state(Infected.S.STALK, "test")
	var states := {}
	var h0 := Profile.health
	await _sim(r, 10.0, func(_i):
		_place_player(r, r.player.global_position, rad_to_deg(atan2(-(e.global_position.x - r.player.global_position.x), -(e.global_position.z - r.player.global_position.z))))
		states[Infected.STATE_NAMES[e.state]] = true
		return false)
	t.check(states.has("RETREAT"), "watched stalker broke contact (%s)" % str(states.keys()))
	t.eq(Profile.health, h0, "watched stalker did not attack")
	await _done(r)

func test_brute_charges_and_holds_territory() -> void:
	var r: Raid = await _raid(14)
	_place_player(r, _f(r, 0, 0.1, 0), 180)
	var e := r.spawn_infected("brute", _f(r, 0, 0.1, 11), [], false, 12.0)
	e._facing = PI  # facing north, toward the player
	var states := {}
	await _sim(r, 6.0, func(_i):
		_place_player(r, _f(r, 0, 0.1, 0), 180)
		states[Infected.STATE_NAMES[e.state]] = true
		return states.has("CHARGE"))
	t.check(states.has("CHARGE"), "brute charged a target in the open (%s)" % str(states.keys()))
	# Territory: target far outside -> brute returns home
	var home: Vector3 = e.home
	_place_player(r, home + Vector3(0, 0, -40), 0)
	e.target = r.player
	e.set_state(Infected.S.CHASE, "test")
	var max_d := {"v": 0.0}
	await _sim(r, 8.0, func(_i):
		_place_player(r, home + Vector3(0, 0, -40), 0)
		max_d.v = maxf(max_d.v, Vector2(e.global_position.x - home.x, e.global_position.z - home.z).length())
		return false)
	t.check(max_d.v < 20.0, "brute did not pursue far beyond its territory (max %.1f m)" % max_d.v)
	await _done(r)

func test_infected_force_doors() -> void:
	var r: Raid = await _raid(15)
	# A closed house door, with a point on either side of it.
	var L: Dictionary = r.zone.landmarks
	var inside: Vector3 = L.ai_door_inside + Vector3(0, 0.1, 0)
	var outside: Vector3 = L.ai_door_outside + Vector3(0, 0.1, 0)
	var door: Door = null
	for d in r.get_tree().get_nodes_in_group("doors"):
		if d.global_position.distance_to(L.ai_door) < 1.0:
			door = d
	t.check(door != null, "found the test house door")
	if door == null:
		await _done(r)
		return
	t.check(not door.is_open, "door starts closed")
	_place_player(r, inside, 0)   # inside the house
	var e := r.spawn_infected("runner", outside)  # on the porch
	e.target = r.player
	e.awareness = 1.0
	e.last_known = r.player.global_position
	e.set_state(Infected.S.CHASE, "test")
	await _sim(r, 6.0, func(_i):
		_place_player(r, inside, 0)
		e.last_known = r.player.global_position
		e.last_seen_t = 0.0
		return door.is_open)
	t.check(door.is_open, "runner forced the closed door")
	await _done(r)

func test_sensory_adaptation() -> void:
	var r: Raid = await _raid(16)
	var hx := r.player.helix
	Profile.adaptations = ["hyperawareness"]
	Profile.genome.levels.hyperawareness=3
	hx.setup([{"family": "hyperawareness", "cap": 3}])
	Profile.infection.suppression = 0.0
	Profile.infection.severity = 80.0
	_place_player(r, _f(r, 0, 0.1, 10), 0)
	var e := r.spawn_infected("runner", _f(r, 0, 0.1, 25), [_f(r, 0, 0, 25), _f(r, 10, 0, 25)])
	await _sim(r, 1.0)
	t.eq(e._echo, 0.0, "no echo before Predatory Perception is activated")
	t.eq(hx.request(0), "", "Predatory Perception activates at 80%")
	await _sim(r, 2.0)
	t.check(e._echo > 0.0, "moving infected within range produce an echo")
	t.check(not hx.disturbances.is_empty(), "moving infected are heard")
	Profile.infection.suppression = 60.0
	await _sim(r, 0.5)
	t.eq(e._echo, 0.0, "suppression at 50%+ forces the adaptation dormant")
	t.check(not hx.is_active("hyperawareness"), "adaptation ended by suppression")
	Profile.infection.suppression = 0.0
	hx.slots[0].cooldown_t = 0.0
	t.eq(hx.request(0), "", "reactivates once suppression falls")
	Stimuli.emit(r.player.global_position + Vector3(8, 0, 0), 90.0, "gunshot", null)
	t.check(r.player.condition.overload > 0.0, "nearby gunshot causes sensory overload")
	await _sim(r, 0.4)
	t.eq(e._echo, 0.0, "overload blinds the echo sense")
	await _done(r)

func test_infection_symptoms_in_raid() -> void:
	var r: Raid = await _raid(17)
	Profile.infection.severity = 40.0
	r.player.condition._cough_timer = 3.5
	var heard := {"v": false}
	var listener := r.spawn_infected("runner", r.player.global_position + Vector3(8, 0, 0))
	listener.set_physics_process(false)
	var sev0: float = Profile.infection.severity
	var warned := {"v": false}
	await _sim(r, 5.0, func(_i):
		if r.player.condition.cough_warning > 0.0:
			warned.v = true
		return false)
	t.check(warned.v, "cough is preceded by a warning")
	t.check(listener.state == Infected.S.INVESTIGATE or listener.awareness > 0.3, "cough noise alerts a nearby infected")
	t.check(Profile.infection.severity > sev0, "infection advances during the raid")
	t.check(Infection.sway_mult(Profile.infection) > 1.0, "symptomatic stage adds weapon sway")
	await _done(r)

func test_carry_rules() -> void:
	var r: Raid = await _raid(18)
	var p := r.player
	t.check(not p.overloaded(), "starter kit is not overloaded")
	p.loadout.slots.backpack.contents.add_auto(ItemStack.create("ind_wire"))
	var bag := ItemStack.create("bag_frame")
	for i in 12:
		bag.contents.add_auto(ItemStack.create("ind_gears"))
	p.loadout.unequip("backpack")
	p.loadout.equip("backpack", bag)
	t.check(p.carried_weight() > Player.CARRY_COMFORT, "heavy salvage exceeds comfortable load (%.1f kg)" % p.carried_weight())
	t.check(p.speed_mult() < 1.0, "heavy load slows movement")
	bag.contents.clear()
	p.loadout.equip("hands", ItemStack.create("val_antibiotics"))
	await _sim(r, 0.5)
	t.check(p.carrying_bulky(), "bulky salvage held in hands")
	var rounds: int = p.weapons.stack.rounds if p.weapons.stack else -1
	p.weapons._try_fire()
	t.check(p.weapons.carry_model != null, "weapon holstered while carrying")
	t.check(p.speed_mult() < 0.85, "carrying slows the player")
	await _done(r)
