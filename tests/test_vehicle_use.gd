extends RefCounted
## People and vehicles: the model's moving parts, aiming at doors and panels, getting in
## and out, seats, cameras, locks, keys and the ignition.

const Course = preload("res://tools/vehicles/course.gd")
const ID := "suv_utility"

var t

class Yard:
	extends Node3D
	var car: Vehicle
	var player: Player

	func tick(n := 1) -> void:
		for i in n:
			await get_tree().physics_frame
			await get_tree().process_frame

	## Stands the player at `from` (car space) looking at `at` (car space).
	func aim(from: Vector3, at: Vector3) -> void:
		player.global_position = car.global_transform * from
		var d: Vector3 = car.global_transform * at - (player.global_position + Vector3.UP * Player.EYE_STAND)
		player._yaw = atan2(-d.x, -d.z)
		player._pitch = atan2(d.y, Vector2(d.x, d.z).length())
		player.velocity = Vector3.ZERO
		await tick(8)

	func press(action: String, ticks := 3) -> void:
		Input.action_press(action)
		await tick(ticks)
		Input.action_release(action)
		await tick(2)

func _yard(first_person := true) -> Yard:
	Profile.new_profile()
	var y := Yard.new()
	t.add_child(y)
	Course.slab(y, Vector3(60, 1, 60), Vector3(0, -0.5, 0), "asphalt")
	y.car = Vehicle.create(ID)
	y.add_child(y.car)
	y.car.position = Vector3(0, 0.05, 0)
	y.player = Player.new()
	# aim() uses the eye ray and the original exit checks expect that camera.
	y.player.start_in_first_person = first_person
	y.player.setup(Profile.loadout, Profile.character)
	y.add_child(y.player)
	y.player.global_position = Vector3(-3, 0.05, 0)
	await y.tick(70)
	return y

func _done(y: Yard) -> void:
	t.remove_child(y)
	y.free()

func _point(y: Yard, id: String) -> VehicleInteractPoint:
	return y.car.get_node("Point_" + id)

func test_model_parts() -> void:
	var y := await _yard()
	var spec: Dictionary = y.car.def.model
	for id: String in spec.openings:
		t.check(y.car.model.opening_node(id) != null, "model has the %s" % id)
	for id: String in spec.windows:
		t.check(y.car.model.window_node(id) != null, "model has the %s window" % id)
	for id: String in spec.needles:
		t.check(y.car.model.needle_node(id) != null, "model has the %s needle" % id)
	for w in y.car.drive.wheels:
		t.check(w.visual != null and w.visual.get_child_count() == 1, "every wheel is mounted")
	t.check(y.car.model._steering != null, "model has the steering wheel")
	var wheels := y.car.drive.wheels
	t.check(wheels[0].visual.position.x < 0.0 and wheels[0].visual.position.z < 0.0, "front left is front left")
	for id: String in spec.windows:
		t.check(y.car.model.opening_node(id).is_ancestor_of(y.car.model.window_node(id)), "glass travels with %s" % id)
	var drive := y.car.drive
	drive.steer_angle = 0.2
	drive._present(0.05, 4.0)
	y.car.model._process(0.05)
	t.check(absf(wheels[0].visual.basis.x.z) > 0.1 and absf(wheels[2].visual.basis.x.z) < 0.01, "only front wheels steer")
	t.check(absf(wheels[2].visual.basis.y.z) > 0.1, "rear wheel rolls")
	t.check(not y.car.model._steering.basis.is_equal_approx(Basis.IDENTITY), "steering wheel turns")
	drive.steer_angle = 0.0
	# Opening each part moves it away from the car, never into it.
	for id: String in ["door_fl", "door_fr", "door_rl", "door_rr", "hood", "tailgate"]:
		var node := y.car.model.opening_node(id)
		var mesh := node as MeshInstance3D
		var centre := mesh.get_aabb().get_center()
		var before := y.car.to_local(node.to_global(centre))
		y.car.set_open(id, true)
		await y.tick(40)
		var after := y.car.to_local(node.to_global(centre))
		if id.begins_with("door"):
			t.check(absf(after.x) > absf(before.x) + 0.2, "%s swings outward (%.2f to %.2f)" % [id, before.x, after.x])
		elif id == "hood":
			t.check(after.y > before.y + 0.2, "hood lifts")
		else:
			t.check(after.y > before.y + 0.1 and after.z > before.z, "tailgate lifts up and back")
		y.car.set_open(id, false)
	await y.tick(40)
	_done(y)

func test_aiming_at_the_car() -> void:
	var y := await _yard()
	var cases := {
		"door_fl": Vector3(-2.2, 0.05, -0.2), "door_fr": Vector3(2.2, 0.05, -0.2),
		"door_rl": Vector3(-2.2, 0.05, 0.78), "door_rr": Vector3(2.2, 0.05, 0.78),
		"hood": Vector3(0, 0.05, -3.0), "tailgate": Vector3(0, 0.05, 3.5),
		"fuel_flap": Vector3(-2.2, 0.05, 1.93),
	}
	for id: String in cases:
		await y.aim(cases[id], _point(y, id).position)
		t.check(y.player.focus == _point(y, id), "can aim at the %s (got %s)" % [id, y.player.focus])
		t.check(y.player.focus_prompt != "", "%s has a prompt" % id)
	await y.aim(Vector3(0, 0.05, -3.0), _point(y, "hood").position)
	await y.press("interact")
	t.check(y.car.is_open("hood"), "F opens the hood")
	# Its handle has gone up with it.
	await y.aim(Vector3(0, 0.05, -3.0), _point(y, "hood").position)
	await y.press("interact")
	t.check(not y.car.is_open("hood"), "and shuts it")
	_done(y)

func test_in_and_out_repeatedly() -> void:
	var y := await _yard()
	var p := y.player
	for i in 5:
		await y.aim(Vector3(-2.2, 0.05, -0.2), _point(y, "door_fl").position)
		await y.press("interact")
		if i == 0:
			t.check(y.car.is_open("door_fl") and p.vehicle == null, "first press opens the door")
			await y.press("interact")
		elif p.vehicle == null:
			await y.press("interact")
		t.check(p.vehicle == y.car and p.seat_id == "driver", "pass %d: in the driver's seat" % i)
		t.check(p.collider.disabled and not p.body.visible and y.car.input != null, "pass %d: seated state" % i)
		await y.tick(5)
		t.check(p.vehicle_view.camera.current, "pass %d: seat camera is live" % i)
		if i == 0:
			t.check(p.vehicle_view.third_person, "first drive starts in chase view")
			t.check(p.vehicle_view.camera.global_position.distance_to(y.car.global_position) > 4.0, "camera starts behind the car")
			await y.press("view_toggle")
		t.check(not p.vehicle_view.third_person, "pass %d: remembers the driver's view" % i)
		t.check(p.vehicle_view.camera.global_position.distance_to(y.car.global_transform * y.car.seat_eye("driver")) < 0.1, "pass %d: eye at the seat" % i)
		await y.press("interact")
		t.check(p.vehicle == null and p.vehicle_view == null, "pass %d: out again" % i)
		t.check(p.camera.current and not p.collider.disabled and p.body.visible and y.car.input == null and y.car.occupant == null, "pass %d: back to normal" % i)
		await y.tick(30)
		t.check(absf(p.global_position.y) < 0.1 and p.global_position.distance_to(y.car.global_position) > 1.0, "pass %d: standing clear (%s)" % [i, p.global_position])
	# Walking works afterwards, and the car did not move through any of it.
	var from := p.global_position
	await y.press("move_back", 30)
	t.check(p.global_position.distance_to(from) > 0.5, "the player can walk again")
	t.check(Vector2(y.car.position.x, y.car.position.z).length() < 0.05, "the car stayed put")
	_done(y)

func test_seats_cameras_and_switches() -> void:
	var y := await _yard()
	var p := y.player
	p.board(y.car, "driver")
	await y.tick(5)
	await y.press("view_toggle")
	t.check(not p.vehicle_view.third_person, "H switches to the seat camera")
	for seat: String in ["front", "rear_left", "rear_right", "driver"]:
		await y.press("vehicle_seat_next")
		t.eq(p.seat_id, seat, "seat cycle")
		t.check((y.car.input != null) == (seat == "driver"), "only the driver steers (%s)" % seat)
		t.check(p.vehicle_view.camera.global_position.distance_to(y.car.global_transform * y.car.seat_eye(seat)) < 0.1, "camera moves to %s" % seat)
	await y.press("view_toggle")
	t.check(p.vehicle_view.third_person, "H switches to the chase camera")
	t.check(p.vehicle_view.camera.global_position.distance_to(y.car.global_position) > 4.0, "which sits behind the car")
	await y.press("view_toggle")
	t.check(not p.vehicle_view.third_person, "and back")
	await y.press("vehicle_lights")
	t.check(y.car.lights_on, "L turns on the headlights")
	await y.press("vehicle_ignition")
	t.check(y.car.drive.cranking > 0.0, "K turns the engine over")
	await y.tick(140)
	t.check(y.car.drive.engine_running, "and it runs")
	var needle := y.car.model.needle_node("rpm")
	t.check(needle.rotation.z > -1.9, "the rev needle has lifted off its stop (%.2f)" % needle.rotation.z)
	await y.press("vehicle_throttle", 90)
	t.check(y.car.speed_kmh() > 5.0, "the throttle drives it")
	Input.action_press("vehicle_throttle")
	await y.tick(60)
	await y.press("vehicle_seat_next")
	await y.press("interact")
	Input.action_release("vehicle_throttle")
	t.check(p.vehicle == y.car and p.seat_id == "driver", "no seat change or exit while moving")
	t.check(p.focus_prompt.contains("unavailable"), "the prompt says so")
	t.check(p.global_position.distance_to(y.car.global_position) < 2.0, "the body rode along")
	_done(y)

func test_blocked_doors() -> void:
	var y := await _yard()
	var p := y.player
	p.board(y.car, "driver")
	await y.tick(40)
	var open_side = y.car.find_exit("driver", p)
	t.check(open_side != null and y.car.to_local(open_side).x < -1.0, "leaves by its own door when clear")
	var wall := Course.slab(y, Vector3(0.4, 2.5, 5), Vector3(-1.35, 1.25, 0), "concrete")
	await y.tick(3)
	var other = y.car.find_exit("driver", p)
	t.check(other != null and y.car.to_local(other).x > 1.0, "takes the far side when the door is against a wall (%s)" % str(other))
	for at in [Vector3(1.35, 1.25, 0), Vector3(0, 1.25, -2.7), Vector3(0, 1.25, 3.0)]:
		var size := Vector3(0.4, 2.5, 5) if at.x != 0.0 else Vector3(5, 2.5, 0.4)
		Course.slab(y, size, at, "concrete")
	await y.tick(3)
	t.check(y.car.find_exit("driver", p) == null, "boxed in, there is no way out")
	t.check(not p.leave_vehicle() and p.vehicle == y.car, "so the player stays aboard")
	wall.queue_free()
	await y.tick(3)
	t.check(p.leave_vehicle(), "and gets out once a side is clear")
	_done(y)

func test_locks_keys_and_ignition() -> void:
	var y := await _yard()
	var p := y.player
	var car := y.car
	var door := _point(y, "door_fl")
	car.access.lock_up("test-car")
	await y.aim(Vector3(-2.2, 0.05, -0.2), door.position)
	t.eq(car.access.door_method(p.loadout, false), "force", "with nothing, only the window")
	t.check(door.get_prompt(p).begins_with("Break"), door.get_prompt(p))
	t.check(_point(y, "hood").get_prompt(p).contains("unavailable"), "the hood is locked too")
	p.loadout.add_auto(ItemStack.create("tool_lockpick"))
	t.eq(car.access.door_method(p.loadout, false), "pick", "picks open it quietly")
	t.eq(car.access.door_method(p.loadout, true), "force", "sprint still breaks the window")
	var key := VehicleAccess.make_key("another-car")
	p.loadout.add_auto(key)
	t.check(not car.access.has_key(p.loadout), "another car's key does not fit")
	t.eq(ItemStack.from_dict(key.to_dict()).tag, "another-car", "a key remembers its car")
	# Force it: loud, and the glass is gone.
	p.loadout.take_item("tool_lockpick", 1)
	Stimuli.recent.clear()
	await y.press("interact", int(VehicleAccess.FORCE_SECONDS * 60) + 20)
	t.check(not car.access.locked, "the broken window lets you unlock it")
	t.check(car.window_gone("door_fl") and not car.model.window_node("door_fl").visible, "and the glass is gone")
	t.check(Stimuli.recent.any(func(s): return s.kind == "slam" and s.radius >= 25.0), "which is loud")
	t.check(not car.access.ignition_ready(p.loadout), "a seat is not a running engine")
	p.board(car, "driver")
	await y.tick(5)
	await y.press("vehicle_ignition")
	t.check(car.drive.cranking == 0.0 and p.hold_target == null, "no key, no kit, no start")
	p.loadout.add_auto(ItemStack.create("tool_bypass"))
	var knows := VehicleAccess.knows_enough(p.character)
	Input.action_press("vehicle_ignition")
	await y.tick(5)
	if knows:
		t.check(p.hold_target == car, "the bypass is a timed job")
		p.finish_bypass()
	else:
		t.check(p.hold_target == null, "and needs the know-how")
		car.access.authorized = true
	Input.action_release("vehicle_ignition")
	await y.tick(3)
	# The bypass itself, whoever this survivor happens to be.
	car.drive.stop_engine()
	car.access.authorized = false
	p.hold_target = car
	p.finish_bypass()
	t.check(car.access.authorized and car.drive.cranking > 0.0, "a finished bypass starts the engine")
	t.eq(p.loadout.count_item("tool_bypass"), 0, "and uses the kit")
	p.leave_vehicle(true)
	# The right key does it all.
	car.access.lock_up("test-car")
	p.loadout.add_auto(VehicleAccess.make_key("test-car"))
	await y.aim(Vector3(-2.2, 0.05, -0.2), door.position)
	t.check(door.get_prompt(p).begins_with("Unlock"), door.get_prompt(p))
	await y.press("interact", int(VehicleAccess.KEY_SECONDS * 60) + 20)
	t.check(not car.access.locked and car.access.ignition_ready(p.loadout), "the key unlocks and starts")
	car.access.owned = true
	car.access.locked = true
	car.access.authorized = false
	p.loadout.take_item("veh_key", 5)
	t.check(car.access.ignition_ready(p.loadout) and car.access.door_method(p.loadout, false) == "key", "an owned car never asks for its key")
	var copy := VehicleAccess.new()
	copy.from_dict(car.access.to_dict())
	t.eq(copy.to_dict(), car.access.to_dict(), "access survives a save")
	_done(y)

func test_death_in_the_seat() -> void:
	var y := await _yard()
	var p := y.player
	p.board(y.car, "driver")
	await y.tick(5)
	p.condition.kill("test")
	await y.tick(10)
	t.check(p.dead and p.vehicle == null and y.car.input == null, "a dead driver leaves the controls")
	_done(y)

func test_helix_boarding_in_chase_view() -> void:
	var y := await _yard(false)
	var p := y.player
	t.check(p.view.third_person,"starts in chase")
	Profile.adaptations = ["bulwark"]
	Profile.infection.severity = 45
	p.helix.setup([{"family":"bulwark"}])
	t.eq(p.helix.request(0),"","deploy before boarding")
	await y.tick(17)
	t.check(p.helix.hands_busy(),"shield raised")
	p.board(y.car,"driver")
	await y.tick(3)
	t.check(p.seated() and not p.helix.hands_busy(),"boarding releases shield")
	t.check(p.helix.request(0)!="","seated cannot transform")
	t.check(p.leave_vehicle(),"exit")
	await y.tick(6)
	t.check(p.view.third_person and p.view.chase.current and p.body.visible,"chase restored")
	t.check(p.helix.slots[0].cooldown_t>0,"no cooldown bypass")
	_done(y)
