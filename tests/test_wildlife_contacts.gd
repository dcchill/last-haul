extends RefCounted
## A controlled encounter on Perimeter's existing test field. Only the first
## encounter runs the animal's decision loop. Later tests isolate each receiver.
const Wildlife := preload("res://scripts/wildlife/director.gd")
const Contacts := preload("res://scripts/wildlife/contacts.gd")
const Watch := preload("res://scripts/world/badlands/watch.gd")
const Unit := preload("res://scripts/world/whiteout/watch.gd")
const Events := preload("res://scripts/events/director.gd")
const Combat := preload("res://scripts/helix/combat.gd")
const Pop := preload("res://scripts/ai/drifters/population.gd")
const Encounters := preload("res://scripts/ai/drifters/encounters.gd")
var t

func _subject(raid: Raid, at: Vector3, id: String, stage := 2) -> CharacterBody3D:
	return raid.wildlife._spawn({"id":id, "group":id, "species":"dog", "stage":stage, "apex":false}, at)

func _remove(raid: Raid, animal: CharacterBody3D) -> void:
	raid.wildlife.animals.erase(animal)
	raid.wildlife.active.erase(animal.record.id)
	raid.wildlife.leaders.erase(animal.record.group)
	animal.queue_free()

func test_contacts_and_damage() -> void:
	Profile.new_profile()
	var raid := Raid.new()
	raid.headless_test = true
	var conditions := Raid.roll_conditions(1, [], "perimeter")
	conditions.merge({"seed":7451, "drifter_count":4, "time":"day", "weather":"clear"}, true)
	raid.setup(conditions)
	t.add_child(raid)
	var start := Time.get_ticks_msec()
	while not raid.started and Time.get_ticks_msec()-start < 90000:
		await t.get_tree().process_frame
	t.check(raid.started, "contact test field loaded")
	if not raid.started:
		raid.free()
		return
	raid.clear_scavengers()
	if not raid.wildlife:
		raid.wildlife = Wildlife.new()
		raid.add_child(raid.wildlife)
		raid.wildlife.begin(raid)
	raid.wildlife.set_physics_process(false)
	var at: Vector3 = raid.zone.landmarks.ai_field + Vector3.UP * .1
	raid.player.global_position = at + Vector3.BACK * 13
	raid.player.condition.god_mode = true
	raid.player.set_physics_process(false)
	await _drifters(raid, at)
	raid.clear_infected()
	await t.get_tree().physics_frame
	await _watch(raid, at)
	await _machines(raid, at)
	raid.player.global_position = at + Vector3.BACK * 70
	for faction in [Redline.FACTION, "scavenger"]:
		await _patrol(raid, at, faction)
	await _damage(raid, at)
	raid.queue_free()
	await t.get_tree().process_frame

func _drifters(raid: Raid, at: Vector3) -> void:
	var manager := raid.drifters
	manager.frozen = true
	var pop: Pop = manager.pop
	pop.pos[0] = at
	var body: Infected = manager.at_marker(at)
	body.global_position = at
	var animal := _subject(raid, at + Vector3.FORWARD * .5, "drifter")
	animal.rotation.y = PI
	animal.temperament = .05
	await t.get_tree().physics_frame
	var senses: Encounters = manager.encounters
	senses.begin_frame()
	t.check(animal not in senses.prey, "neutral animal does not draw a horde")
	var events := senses.events.size()
	Stimuli.emit(animal.global_position, 10, "wildlife", animal)
	t.check(senses.events.size() > events, "Drifter director hears animal alarm")
	# The dog sees and attacks a Drifter, with the player well out of reach.
	var initial := pop.hp[0]
	animal.think([body], 1., 1., null)
	t.eq(animal.action, "watch", "dog notices a nearby Drifter")
	animal.step(animal.remaining + .01, 0.)
	animal.think([body], 1., 1., null)
	t.check(animal.action == "warn" and animal.threat == body, "dog selects the Drifter unaided")
	t.eq(pop.hp[0], initial, "no damage during the warning")
	animal.step(animal.remaining + .01, 0.)
	animal.step(.02, 0.)
	t.check(pop.hp[0] < initial and animal.threat == null, "dog strikes and breaks contact")
	t.eq(pop.groups[pop.group[0]].target, 0, "a bite does not mark a persistent horde target")
	animal.threat = body
	senses.begin_frame()
	t.check(animal in senses.prey, "attack on a Drifter becomes local contact")
	var old_hp: float = animal.hp
	pop.attack_ready[0] = 0
	var player_pos := raid.player.global_position
	raid.player.global_position = at + Vector3.BACK
	senses.fight(0, body)
	t.check(senses.active.has(0) and senses.active[0].target == raid.player.get_instance_id(), "nearby human retains priority")
	senses.cancel(0)
	pop.attack_ready[0] = 0
	raid.player.global_position = player_pos
	senses.fight(0, body)
	t.check(senses.active.has(0) and senses.active[0].target == animal.get_instance_id(), "Drifter chose animal at contact")
	t.eq(animal.hp, old_hp, "no damage before strike")
	pop.now += .7
	senses.fight(0, body)
	t.check(animal.hp < old_hp, "Drifter strike damaged animal")
	animal.threat = body
	var before := pop.hp[0]
	Contacts.strike(body, DamageInfo.melee(8, body.eye_pos(), Vector3.BACK, animal))
	t.check(pop.hp[0] < before and body.hp == pop.hp[0], "animal hit reached the Drifter slot")
	animal.threat = null
	senses.begin_frame()
	senses.fight(0, body)
	t.check(animal not in senses.prey and not senses.active.has(0), "disengaging ends Drifter attack")
	animal.focus = body
	animal.threat = body
	manager.park(body)
	t.check(animal.focus == null and animal.threat == null, "pooled Drifter releases animal attention")
	_remove(raid, animal)

func _wall(raid: Raid, at: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3, 2.4, .08)
	shape.shape = box
	wall.add_child(shape)
	wall.position = at + Vector3(0, 1, -1.5)
	raid.add_child(wall)
	return wall

func _watch(raid: Raid, at: Vector3) -> void:
	var guard := Watch.new()
	guard.setup(raid, {"pos":at, "squad_id":"west_watch"}, "rifle_m16_service", 711)
	guard.rotation.y = 0
	raid.add_child(guard)
	raid.scavengers.append(guard)
	guard.set_physics_process(false)
	var animal := _subject(raid, at + Vector3.FORWARD * 3, "west", 3)
	await t.get_tree().physics_frame
	t.check(not raid.are_hostile(guard, animal), "western watch ignores a quiet animal")
	animal.threat = guard
	animal.global_position = at + Vector3.FORWARD * 25
	t.check(not raid.are_hostile(guard, animal), "distant attacker never draws a sentry")
	animal.global_position = at + Vector3.FORWARD * 3
	var wall := _wall(raid, at)
	await t.get_tree().physics_frame
	guard._perceive(.5)
	t.eq(guard.target, null, "committed attack still requires sight")
	wall.queue_free()
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	guard._perceive(.5)
	t.eq(guard.target, animal, "sentry sees a direct threat")
	t.check(raid.squad_target_entry(guard.squad_id).is_empty(), "no wildlife radio hunt")
	var rounds := guard.weapon_stack.rounds
	guard._combat(1.2)
	t.check(guard.weapon_stack.rounds < rounds, "sentry fires a defensive burst")
	animal.threat = null
	guard._combat(.1)
	t.eq(guard.target, null, "breaks off when the attack stops")
	var kills: Dictionary = raid.stats.kills.duplicate()
	animal.threat = guard
	Contacts.strike(guard, DamageInfo.melee(150, guard.eye_pos(), Vector3.BACK, animal))
	t.eq(guard.state, Scavenger.S.DEAD, "ordinary death receiver")
	t.eq(raid.stats.kills, kills, "animal kills give no player credit")
	t.check(not raid.are_hostile(guard,raid.player), "animal did not implicate the player")
	await _retire(raid)
	_remove(raid, animal)
	await t.get_tree().physics_frame

func _retire(raid: Raid) -> void:
	# A bullet can still reference the shooter until its last step.
	for frame in 165:
		if raid.ballistics._projectiles.is_empty():
			break
		await t.get_tree().physics_frame
	raid.clear_scavengers()

func _patrol(raid: Raid, at: Vector3, faction: String) -> void:
	var rolls := RandomNumberGenerator.new()
	rolls.seed = 917
	var guard := raid.spawn_scavenger({"pos":at, "faction":faction, "loadout_rng":rolls})
	guard._facing = 0
	guard.rotation.y = 0
	var animal := _subject(raid, at + Vector3.FORWARD * 3, faction, 3)
	animal.threat = guard
	var before := guard.hp
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	if guard is ScavAgent:
		t.check(not raid.scav_director.node_actor.has(animal.get_instance_id()), "no global wildlife faction")
	Contacts.strike(guard, DamageInfo.melee(4, guard.eye_pos(), Vector3.BACK, animal))
	t.check(guard.hp < before and not raid.redline_alert, faction + " hurt without changing diplomacy")
	var rounds := guard.weapon_stack.rounds
	var local := false
	for frame in 150:
		await t.get_tree().physics_frame
		if guard is ScavAgent and guard._attack_node == animal:
			local = true
		if guard.weapon_stack.rounds < rounds:
			break
	t.check(guard.weapon_stack.rounds < rounds, faction + " returned fire through normal weapons")
	animal.threat = null
	for frame in 3:
		await t.get_tree().physics_frame
	if guard is ScavAgent:
		t.check(local, "native motor defended against direct threat")
		t.check(guard._attack_node != animal, "native contact retired")
	t.eq(raid.are_hostile(guard, raid.player), faction != Redline.FACTION, faction + " player relation unchanged")
	await _retire(raid)
	_remove(raid, animal)
	await t.get_tree().physics_frame

func _machines(raid: Raid, at: Vector3) -> void:
	var events := Events.new()
	events.raid = raid
	events.ops.host = events
	events.process_mode = Node.PROCESS_MODE_DISABLED
	raid.add_child(events)
	var unit := Unit.new()
	unit.assemble(at + Vector3.UP * 1.75, "SD-4", true)
	unit.set_meta("event_faction", "eidolon")
	events.add_child(unit)
	var animal := _subject(raid, at + Vector3.FORWARD * 3, "security")
	await t.get_tree().physics_frame
	var site := {"red":[], "groups":[]}
	var before: float = animal.hp
	events.ops.engage({"unit":unit}, site)
	t.eq(animal.hp, before, "security ignores a passive animal")
	animal.threat = raid.player
	events.ops.engage({"unit":unit}, site)
	t.eq(animal.hp, before, "security ignores an animal separated from its target")
	raid.player.global_position = at + Vector3.BACK * 2
	var wall := _wall(raid, at)
	await t.get_tree().physics_frame
	events.ops.engage({"unit":unit}, site)
	t.eq(animal.hp, before, "security cannot fire through a wall")
	wall.queue_free()
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	events.ops.engage({"unit":unit}, site)
	t.check(animal.hp < before and unit.condition == 3, "Eidolon security responds to visible aggression")
	_remove(raid, animal)
	events.queue_free()
	await t.get_tree().physics_frame

func _damage(raid: Raid, at: Vector3) -> void:
	var close := _subject(raid, raid.player.global_position + Vector3.FORWARD * .8, "melee")
	await t.get_tree().physics_frame
	raid.player.camera.look_at(close.eye_pos())
	t.eq(raid.player.melee.resolve(), close, "ordinary player melee contacts wildlife")
	t.check(close.hp < close.max_hp, "stock strike damages the animal")
	_remove(raid, close)
	var animal := _subject(raid, at + Vector3.FORWARD * 3, "damage")
	var car := Vehicle.create("suv_utility")
	raid.add_child(car)
	car.global_position = at
	await t.get_tree().physics_frame
	var hb: Hitbox = animal.hitboxes[0]
	t.check(Combat.valid(raid.player, hb), "HELIX sweep accepts an animal")
	var start_hp: float = animal.hp
	var uses: Dictionary = raid.player.helix.genome().uses.duplicate()
	raid.player.helix.combat.hit(raid.player, hb, "bio_spike", .15, Vector3.FORWARD)
	t.check(animal.hp < start_hp, "bio spike reaches the damage receiver")
	t.eq(raid.player.helix.genome().uses, uses, "wildlife does not advance HELIX")
	var initial: float = animal.hp
	var point := hb.global_position
	var start := point + Vector3.LEFT * 2
	raid.ballistics.fire(start, Vector3.RIGHT, {"damage":5}, "test", raid.player, start, false)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	t.check(animal.hp < initial, "player shot hits ordinary damage zones")
	var before: float = animal.hp
	car.linear_velocity = Vector3.FORWARD * 4.3
	car._ram()
	var after: float = animal.hp
	t.check(after < before, "vehicle damages animal at speed")
	car.linear_velocity = Vector3.FORWARD * 4.3
	car._ram()
	t.eq(animal.hp, after, "one impact per pass")
	t.eq(car.ram_kills, 0, "no infected kill reward from wildlife")
	car.linear_velocity = Vector3.ZERO
	raid.player.board(car)
	animal.global_position = car.to_global(Vector3(-1.5, 0, -.1))
	var door := car.state.condition("door_fl")
	var damage := raid.player.condition.damage_taken
	raid.player.condition.god_mode = false
	Contacts.strike(raid.player, DamageInfo.melee(9, raid.player.eye_pos(), Vector3.RIGHT, animal))
	t.check(car.state.condition("door_fl") < door, "closed door receives attack")
	t.eq(raid.player.condition.damage_taken, damage, "cabin shields driver")
	raid.player.leave_vehicle(true)
	var harm := DamageInfo.new()
	harm.kind = DamageInfo.Kind.ENVIRONMENT
	harm.amount = animal.hp + 1
	animal.apply_damage(harm)
	t.check(harm.lethal and animal.record.dead and not Combat.valid(raid.player, hb), "environmental kill retires HELIX target")
