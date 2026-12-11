extends RefCounted

var t

func _make_raid() -> Raid:
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(1, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	return r

func _ticks(n: int) -> void:
	for i in n:
		await t.get_tree().physics_frame

func test_dev_console() -> void:
	Profile.new_profile()
	var c := DevConsole.new()
	t.add_child(c)

	t.check(c.run("godmode").begins_with("Needs"), "cheats need a raid")
	t.check(c.run("nonsense").begins_with("Unknown"), "unknown commands are reported")
	t.check(c.run("vehicle").begins_with("Needs"), "vehicles need a raid")
	t.check(c.run("give").begins_with("give"), "give without an id shows usage")
	t.check(c.run("give no_such_item").begins_with("No item"), "give rejects unknown ids")
	t.check(c.run("helix_unlock").begins_with("Unlocked"), "HELIX unlock command succeeds")
	t.eq(Profile.adaptations.size(), HelixDB.family_ids().size(), "HELIX unlock establishes every adaptation")
	t.eq(Profile.equipped_adaptations().size(), HelixDB.slots(), "HELIX unlock equips available slots")
	var before := Profile.owned_count("med_bandage")
	c.run("give med_bandage 3")
	t.eq(Profile.owned_count("med_bandage"), before + 3, "give fills inventory outside a raid")

	c.set_open(true)
	t.check(t.get_tree().paused, "opening pauses the game")
	c.set_open(false)
	t.check(not t.get_tree().paused, "closing resumes the game")

	var r: Raid = await _make_raid()
	for e in r.infected:
		e.queue_free()
	r.infected.clear()
	var p := r.player
	await _ticks(10)

	before = p.loadout.count_item("ammo_45")
	c.run("give ammo_45 10")
	t.eq(p.loadout.count_item("ammo_45"), before + 10, "give fills the raid inventory")

	c.run("godmode on")
	var health := Profile.health
	var hit := DamageInfo.new()
	hit.amount = 500.0
	hit.bleed_chance = 1.0
	p.apply_damage(hit)
	p.condition.take_fall_damage(500.0)
	p.condition.kill("test")
	t.check(not p.dead and not p.condition.bleeding, "god mode survives everything")
	t.eq(Profile.health, health, "god mode keeps health")
	c.run("godmode off")
	t.check(not p.condition.god_mode, "god mode turns off")

	c.run("walkspeed 7")
	t.check(is_equal_approx(p.dev_speed_scale * p.dpm.cfg.walk_speed, 7.0), "walkspeed sets the base speed")
	c.run("walkspeed banana")
	t.check(is_equal_approx(p.dev_speed_scale * p.dpm.cfg.walk_speed, 7.0), "a bad speed changes nothing")
	c.run("walkspeed reset")
	t.eq(p.dev_speed_scale, 1.0, "walkspeed resets")

	c.run("noclip on")
	p.global_position += Vector3.UP * 20.0
	var high := p.global_position.y
	await _ticks(30)
	t.check(p.collider.disabled, "noclip drops collision")
	t.check(absf(p.global_position.y - high) < 0.01, "noclip ignores gravity")
	c.run("noclip off")
	await _ticks(5)
	t.check(not p.collider.disabled and p.global_position.y < high, "gravity returns after noclip")

	t.check(c.run("vehicle nothing").begins_with("No vehicle"), "unknown vehicle ids are refused")
	t.check(c.run("vehicle exit").begins_with("Not in"), "exit without a vehicle says so")
	# The noclip check left the player in the air.
	p.global_position.y = high - 20.0
	await _ticks(60)
	c.run("vehicle")
	var car := p.vehicle
	t.check(car != null and car.is_inside_tree(), "vehicle command spawns a vehicle")
	t.check(p.collider.disabled and car.input != null, "the player is seated and the car takes input")
	t.check(c.run("vehicle").begins_with("Already"), "a second spawn is refused while seated")
	await _ticks(5)
	t.check(p.global_position.distance_to(car.global_transform * car.seat_eye("driver") - Vector3.UP * Player.SEAT_EYE) < 0.05, "the body rides the driver's seat")
	t.check(p.leave_vehicle(), "the driver gets out of a stopped car")
	t.check(p.vehicle == null and car.input == null and not p.collider.disabled, "leaving frees the car and the body")
	c.run("vehicle")
	t.check(p.vehicle != null and p.vehicle != car, "a spawn after getting out seats the player in a new car")
	c.run("vehicle exit")
	t.check(p.vehicle == null, "vehicle exit gets out")

	c.queue_free()
	r.queue_free()
	await t.get_tree().process_frame
