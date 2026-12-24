extends RefCounted

var t

class Pilot extends Player:
	var hits := 0

	func _ready() -> void:
		pass

	func _exit_tree() -> void:
		pass

	func apply_damage(_info: DamageInfo) -> void:
		hits += 1

func test_dodge_and_flares() -> void:
	var root := Node3D.new()
	t.add_child(root)
	var craft := Aircraft.create("kestrel")
	craft.freeze = true
	root.add_child(craft)
	craft.position = Vector3(0, 10, -35)
	await t.get_tree().physics_frame
	var eye := Rocket.aim_point(craft) + Vector3.BACK * 35
	var shot := Rocket.spawn(root, root, eye, Vector3.FORWARD, craft)
	shot.set_physics_process(false)
	for i in 45:
		craft.position.x += 0.5
		shot._physics_process(1.0 / 60)
		if shot._done:
			break
	t.check(not shot._done and shot.target == null and shot.position.z < craft.position.z, "lateral dodge leaves rocket flying past")
	shot.free()
	t.eq(craft.flares_ready(), 3, "full rack")
	var incoming := Rocket.spawn(root, root, eye, Vector3.FORWARD, craft)
	t.check(craft.deploy_flare() and incoming.target == null, "flare breaks guidance")
	incoming._physics_process(0.1)
	t.check(incoming.direction == Vector3.FORWARD and incoming.target == null, "continues straight")
	craft._tick_flares(10)
	var later := Rocket.spawn(root, root, eye, Vector3.FORWARD, craft)
	t.eq(later.target, craft, "later launch still tracks")
	t.check(craft.deploy_flare(), "second flare")
	craft._tick_flares(10)
	t.check(craft.deploy_flare() and not craft.deploy_flare(), "no fourth flare")
	craft._tick_flares(39)
	t.eq(craft.flares_ready(), 0, "empty until sixty seconds")
	craft._tick_flares(1)
	t.eq(craft.flares_ready(), 1, "first returns")
	craft._tick_flares(10)
	t.eq(craft.flares_ready(), 2, "second returns")
	craft._tick_flares(10)
	t.eq(craft.flares_ready(), 3, "third returns")
	root.free()

func test_lock_and_impact() -> void:
	var root := Node3D.new()
	t.add_child(root)
	var craft := Aircraft.create("kestrel")
	craft.freeze = true
	root.add_child(craft)
	craft.position = Vector3(0, 10, -35)
	var eye := Vector3(0, 10, 0)
	var lock := Rocket.Lock.new()
	await t.get_tree().physics_frame
	lock.scan(root, eye, Vector3.FORWARD, 0.6)
	t.check(lock.progress() > 0 and lock.locked() == null, "acquiring")
	var free := Rocket.spawn(root, root, eye, Vector3.RIGHT, lock.locked())
	free.set_physics_process(false)
	free._physics_process(0.1)
	t.check(free.target == null and free.position.is_equal_approx(eye + Vector3.RIGHT * 6.5), "straight shot during acquisition")
	free.free()
	lock.scan(root, eye, Vector3.LEFT, 1.0)
	t.eq(lock.progress(), 0.0, "looking away resets tracking")
	lock.scan(root, eye, Vector3.FORWARD, 1.5)
	t.eq(lock.locked(), craft, "visible helicopter locked")
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	wall.add_child(collision)
	root.add_child(wall)
	wall.position = eye + Vector3.FORWARD * 12
	await t.get_tree().physics_frame
	lock.scan(root, eye, Vector3.FORWARD, 1.5)
	t.eq(lock.locked(), null, "cover breaks lock")
	wall.free()
	await t.get_tree().physics_frame
	lock.scan(root, eye, Vector3.FORWARD, 1.5)
	var guided := Rocket.spawn(root, root, eye, Vector3.FORWARD, lock.locked())
	guided.set_physics_process(false)
	var pilot := Pilot.new()
	pilot.process_mode = Node.PROCESS_MODE_DISABLED
	craft.add_child(pilot)
	pilot.aircraft = craft
	craft.occupants["pilot"] = pilot
	craft.add_child(Hitbox.make(pilot, "torso", 1.0, SphereShape3D.new(), craft.center_of_mass))
	var before := craft.state.health
	craft.position.x += 2.5
	await t.get_tree().physics_frame
	for i in 60:
		guided._physics_process(1.0/60)
		if guided._done:
			break
	t.check(guided.direction.x > 0 and guided._done, "tracks moving craft and detonates")
	t.check(craft.state.health < before, "blast damages aircraft")
	t.eq(pilot.hits, 1, "seated pilot takes only the cabin damage")
	craft.occupants.clear()
	pilot.free()
	root.queue_free()
	await t.get_tree().process_frame

class TestRaid extends Raid:
	var guest: Player
	func squad() -> Array:
		return [player, guest] if guest else [player]
	func _ready() -> void:
		pass

func test_redline_engagement() -> void:
	var raid := TestRaid.new()
	raid.process_mode = Node.PROCESS_MODE_DISABLED
	t.add_child(raid)
	raid.player = Player.new()
	var craft := Aircraft.create("kestrel")
	craft.freeze = true
	raid.add_child(craft)
	craft.position = Vector3(0, 32, -20)
	var roll := 0
	while roll < 100 and Redline.primary(roll, "") != Rocket.ITEM:
		roll += 1
	t.check(roll < 100, "Redline can roll a Rook")
	var legacy := Scavenger.new()
	legacy.setup(raid, {"faction": Redline.FACTION}, "smg_hornet", roll)
	var agent := ScavAgent.new()
	agent.setup_agent(null, raid, 1, 1, ScavInventory.roll(roll, Rocket.ITEM, true), Vector3.ZERO, 0, Redline.FACTION, "", "")
	for operator: Scavenger in [legacy, agent]:
		raid.add_child(operator)
		t.eq(operator.weapon_stack.id, Rocket.ITEM, "operator has launcher")
		t.check(not operator._engage_aircraft(2.0), "ignores unoccupied craft")
		raid.guest = Player.new()
		raid.guest.aircraft = craft
		craft.occupants.pilot = raid.guest
		raid.redline_alert = false
		raid.redline_involved[raid.guest] = true
		t.check(operator._engage_aircraft(0.25), "secondary aggressor draws lock")
		raid.redline_involved.clear()
		t.check(not operator._engage_aircraft(0.25), "neutral guest clears lock")
		raid.redline_alert = true
		t.check(operator._engage_aircraft(0.25), "global alert includes secondary pilot")
		craft.occupants.clear()
		t.check(not operator._engage_aircraft(0.25), "passenger cannot maintain lock")
		raid.guest.free()
		raid.guest = null
		raid.player.aircraft = craft
		craft.occupants.pilot = raid.player
		raid.redline_alert = false
		t.check(not operator._engage_aircraft(2.0), "neutral pilot is left alone")
		raid.provoke_redline(raid.player, operator)
		t.check(operator._engage_aircraft(0.25), "occupied helicopter draws attention")
		t.eq(operator.weapon_stack.rounds, 1, "waits for lock")
		operator._engage_aircraft(1.25)
		t.eq(operator.weapon_stack.rounds, 0, "spent the loaded rocket")
		var found := false
		for child in raid.get_children():
			if child is Rocket and child.target == craft and child.shooter == operator:
				found = true
		t.check(found, "operator launched at the player's aircraft")
		operator._engage_aircraft(0.1)
		t.check(operator._reload_t > 0, "starts reload while tracking helicopter")
		raid.player.aircraft = null
		craft.occupants.clear()
	raid.player.free()
	raid.free()

func test_player_fire_and_reload() -> void:
	Profile.new_profile()
	var raid := TestRaid.new()
	raid.process_mode = Node.PROCESS_MODE_DISABLED
	t.add_child(raid)
	Game.raid = raid
	var kit := Loadout.new()
	var launcher := ItemStack.create(Rocket.ITEM)
	launcher.rounds = 1
	t.check(kit.equip("primary", launcher), "equips as primary")
	kit.add_auto(ItemStack.create("ammo_rook", 2))
	raid.player = Player.new()
	raid.player.setup(kit)
	raid.add_child(raid.player)
	var w := raid.player.weapons
	w.state = "idle"
	w.start_reload()
	t.eq(w.state, "idle", "cannot chamber an extra rocket")
	w._try_fire()
	t.eq(launcher.rounds, 0, "free fire consumes the loaded rocket")
	w.start_reload()
	w.state_t = 5.0
	w._process_reload()
	t.eq(launcher.rounds, 1, "reload loads exactly one")
	t.eq(w.reserve_count(), 1, "reload consumes one spare")
	var craft := Aircraft.create("kestrel")
	raid.add_child(craft)
	craft.position = Vector3(0, 1, -35)
	w.rocket_lock.track(craft, 1.5)
	w._semi_ready = true
	w._fire_cd = 0.0
	w._try_fire()
	var shots := []
	for child in raid.get_children():
		if child is Rocket:
			shots.append(child.target)
	t.eq(shots, [null, craft], "player launches one free and one locked rocket")
	t.eq(w.rocket_lock.progress(), 0.0, "firing clears lock")
	raid.free()
	# Let transient SFX finish before the standalone suite exits.
	await t.get_tree().create_timer(3.0).timeout
