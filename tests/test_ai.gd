extends RefCounted
## Behavioural playtests: real agents on the real navmesh, scripted player.

var t

func _raid(n: int) -> Raid:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(n, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	for e in r.infected:
		e.queue_free()
	r.infected.clear()
	await t.get_tree().physics_frame
	return r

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
	_place_player(r, Vector3(-60, 0.1, 30), 0)
	var e := r.spawn_infected("runner", Vector3(-60, 0.1, 58))
	await _sim(r, 0.5)
	var h0 := Profile.health
	Stimuli.emit(r.player.global_position, 90.0, "gunshot", r.player)
	var reached := {"v": false}
	await _sim(r, 14.0, func(_i):
		_place_player(r, Vector3(-60, 0.1, 30), 0)
		if Profile.health < h0:
			reached.v = true
			return true
		return false)
	t.check(e.state in [Infected.S.CHASE, Infected.S.ATTACK, Infected.S.INVESTIGATE, Infected.S.SEARCH] or reached.v, "runner reacted to gunfire (state %s)" % Infected.STATE_NAMES[e.state])
	t.check(reached.v, "runner crossed 28 m and hit the player")
	await _done(r)

func test_stalker_ambushes_from_behind() -> void:
	var r: Raid = await _raid(12)
	_place_player(r, Vector3(-60, 0.1, 30), 0)   # facing north (-z)
	var e := r.spawn_infected("stalker", Vector3(-60, 0.1, 44))  # behind the player
	var states := {}
	var hit := {"v": false}
	var h0 := Profile.health
	await _sim(r, 25.0, func(i):
		_place_player(r, Vector3(-60, 0.1, 30), 0)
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
	_place_player(r, Vector3(-60, 0.1, 30), 180)  # facing south toward the stalker
	var e := r.spawn_infected("stalker", Vector3(-60, 0.1, 42))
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
	_place_player(r, Vector3(-60, 0.1, 30), 180)
	var e := r.spawn_infected("brute", Vector3(-60, 0.1, 41), [], false, 12.0)
	e._facing = PI  # facing north, toward the player
	var states := {}
	await _sim(r, 6.0, func(_i):
		_place_player(r, Vector3(-60, 0.1, 30), 180)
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
	# Clinic office door (ground floor, corridor south wall at local x 2..3.25)
	var door: Door = null
	for d in r.get_tree().get_nodes_in_group("doors"):
		if d.global_position.distance_to(Vector3(-48 + 2.05, 0, -62 + 10.5)) < 0.5:
			door = d
	t.check(door != null, "found clinic office door")
	if door == null:
		await _done(r)
		return
	t.check(not door.is_open, "door starts closed")
	_place_player(r, Vector3(-48 + 3.0, 0.1, -62 + 15.0), 0)   # inside the office
	var e := r.spawn_infected("runner", Vector3(-48 + 3.0, 0.1, -62 + 9.2))  # corridor
	e.target = r.player
	e.awareness = 1.0
	e.last_known = r.player.global_position
	e.set_state(Infected.S.CHASE, "test")
	await _sim(r, 6.0, func(_i):
		_place_player(r, Vector3(-48 + 3.0, 0.1, -62 + 15.0), 0)
		e.last_known = r.player.global_position
		e.last_seen_t = 0.0
		return door.is_open)
	t.check(door.is_open, "runner forced the closed door")
	await _done(r)

func test_sensory_adaptation() -> void:
	var r: Raid = await _raid(16)
	Profile.adaptations = ["sensory"]
	Profile.infection.suppression = 0.0
	_place_player(r, Vector3(-60, 0.1, 30), 0)
	var e := r.spawn_infected("runner", Vector3(-60, 0.1, 50), [Vector3(-60, 0, 50), Vector3(-50, 0, 50)])
	await _sim(r, 2.0)
	t.check(e._echo > 0.0, "moving infected within range produce an echo")
	Profile.infection.suppression = 60.0
	await _sim(r, 0.5)
	t.eq(e._echo, 0.0, "suppression above 50% dampens the sense")
	t.check(not r.player.condition.sensory_active(), "adaptation reported dampened")
	Profile.infection.suppression = 0.0
	Stimuli.emit(r.player.global_position + Vector3(8, 0, 0), 90.0, "gunshot", null)
	t.check(r.player.condition.overload > 0.0, "nearby gunshot causes sensory overload")
	t.check(not r.player.condition.sensory_active(), "overload blinds the echo sense")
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
