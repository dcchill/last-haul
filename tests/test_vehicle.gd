extends RefCounted
## Vehicle driving physics: definitions, suspension, powertrain, braking, steering,
## slopes, surfaces, bumps, collisions, rollover, cargo and water.

const Course = preload("res://tools/vehicles/course.gd")
const ID := "suv_utility"

var t

class Rig:
	extends Node3D
	var car: Vehicle
	var input := VehicleInput.new()

	func tick(seconds: float) -> void:
		for i in int(seconds * Engine.physics_ticks_per_second):
			await get_tree().physics_frame

## A car on a flat pad of `surface`, engine running and settled unless told otherwise.
func _rig(surface := "asphalt", cargo := 0.0, run := true, size := 600.0) -> Rig:
	var r := Rig.new()
	t.add_child(r)
	Course.slab(r, Vector3(size, 1, size), Vector3(0, -0.5, 0), surface)
	r.car = Vehicle.create(ID)
	r.car.set_cargo_mass(cargo)
	r.add_child(r.car)
	r.car.position = Vector3(0, 0.05, 0)
	if run:
		r.car.input = r.input
		r.car.drive.engine_running = true
	await r.tick(1.5)
	return r

func _done(r: Rig) -> void:
	t.remove_child(r)
	r.free()

## Drives forward until `kmh` or `limit` seconds. Returns the time taken.
func _reach(r: Rig, kmh: float, limit := 30.0) -> float:
	var ticks := 0
	r.input.throttle = 1.0
	while r.car.speed_kmh() < kmh and ticks < limit * 60.0:
		await t.get_tree().physics_frame
		ticks += 1
	return ticks / 60.0

## Full brake to rest. Returns metres travelled.
func _stop(r: Rig) -> float:
	var from := r.car.position
	r.input.throttle = -1.0
	var ticks := 0
	while r.car.forward_speed() > 0.3 and ticks < 900:
		await t.get_tree().physics_frame
		ticks += 1
	r.input.throttle = 0.0
	return Vector2(r.car.position.x - from.x, r.car.position.z - from.z).length()

func test_definitions() -> void:
	t.check(not VehicleDB.ids().is_empty(), "no vehicle definitions")
	for id in VehicleDB.ids():
		t.eq(Array(VehicleDB.problems(VehicleDB.get_def(id))), [], "definition %s" % id)
	t.check(VehicleDB.problems({"mass": 1}).size() > 5, "an incomplete definition is rejected")
	var lib := DPMSurfaceLibrary.shared()
	for s in lib.surfaces:
		t.check(VehicleDB.data().surfaces.has(s.id), "no vehicle traction for surface %s" % s.id)

func test_rest_and_park() -> void:
	var r := await _rig("asphalt", 0.0, false)
	await r.tick(3.0)
	t.eq(r.car.drive.grounded_count(), 4, "all wheels down at rest")
	t.check(absf(r.car.position.y) < 0.04, "rides at its design height, y=%.3f" % r.car.position.y)
	t.check(r.car.global_basis.y.y > 0.999, "level at rest")
	t.check(r.car.sleeping, "an empty parked vehicle sleeps")
	var at := r.car.position
	await r.tick(3.0)
	t.check(r.car.position.distance_to(at) < 0.01, "stays put when parked")
	_done(r)

func test_parked_on_slope_does_not_creep() -> void:
	var r := Rig.new()
	t.add_child(r)
	Course.slab(r, Vector3(30, 1, 60), Vector3(0, 0, 0), "asphalt", "concrete", Vector3(deg_to_rad(14.0), 0, 0))
	r.car = Vehicle.create(ID)
	r.add_child(r.car)
	r.car.rotation.x = deg_to_rad(14.0)
	r.car.position = Vector3(0, 0.55, 0)
	await r.tick(2.5)
	var at := r.car.position
	await r.tick(4.0)
	t.check(r.car.position.distance_to(at) < 0.03, "crept %.3f m on a 14 degree slope" % r.car.position.distance_to(at))
	_done(r)

func test_engine_start() -> void:
	var r := await _rig("asphalt", 0.0, false)
	r.car.input = r.input
	r.input.throttle = 1.0
	await r.tick(1.0)
	t.check(r.car.speed_kmh() < 0.5, "a stopped engine does not drive")
	r.input.throttle = 0.0
	r.car.drive.start_engine()
	await r.tick(1.0)
	t.check(not r.car.drive.engine_running, "still cranking after one second")
	await r.tick(1.5)
	t.check(r.car.drive.engine_running, "running after the start time")
	r.car.drive.stop_engine()
	t.check(not r.car.drive.engine_running, "stops")
	_done(r)

func test_acceleration_and_top_speed() -> void:
	var r := await _rig("asphalt", 0.0, true, 2000.0)
	r.car.position.z = 900
	await r.tick(0.5)
	var to60 := await _reach(r, 60.0)
	t.check(to60 > 3.5 and to60 < 9.0, "0-60 km/h in %.1f s" % to60)
	await r.tick(25.0)
	var top := r.car.speed_kmh()
	t.check(top > 94.0 and top < 104.0, "top speed %.1f km/h" % top)
	t.check(r.car.drive.gear >= 2, "has shifted up, gear %d" % r.car.drive.gear)
	t.check(absf(r.car.position.x) < 1.0, "runs straight, drifted %.2f m" % r.car.position.x)
	_done(r)

func test_braking_reverse_and_handbrake() -> void:
	var r := await _rig()
	await _reach(r, 60.0)
	var d := await _stop(r)
	t.check(d > 10.0 and d < 28.0, "stops from 60 km/h in %.1f m" % d)
	await r.tick(1.0)
	t.check(r.car.speed_kmh() < 0.5, "holds at rest with no pedal")
	r.input.throttle = -1.0
	await r.tick(8.0)
	t.check(r.car.drive.gear == -1 and r.car.forward_speed() < -3.0, "reverses")
	t.check(r.car.speed_kmh() < 28.0, "reverse is slow, %.1f km/h" % r.car.speed_kmh())
	r.input.throttle = 1.0
	await r.tick(0.3)
	t.check(r.car.drive.brake > 0.9, "forward pedal brakes while rolling back")
	await _reach(r, 40.0)
	r.input.throttle = 0.0
	var coasting := r.car.speed_kmh()
	await r.tick(2.0)
	t.check(r.car.speed_kmh() < coasting - 3.0 and r.car.speed_kmh() > coasting * 0.4, "engine braking slows gently: %.1f to %.1f" % [coasting, r.car.speed_kmh()])
	r.input.handbrake = true
	await r.tick(5.0)
	t.check(r.car.speed_kmh() < 1.0, "handbrake stops it")
	_done(r)

func test_steering() -> void:
	var r := await _rig()
	await _reach(r, 20.0)
	r.input.steer = 1.0
	r.input.throttle = 0.3
	await r.tick(1.5)
	t.check(r.car.angular_velocity.y < -0.2, "turns right")
	var low := r.car.drive.steer_angle
	r.input.steer = 0.0
	await r.tick(1.0)
	t.check(absf(r.car.angular_velocity.y) < 0.08, "straightens when released")
	await _reach(r, 80.0)
	r.input.steer = -1.0
	var worst := 1.0
	for i in 120:
		await t.get_tree().physics_frame
		worst = minf(worst, r.car.global_basis.y.y)
	t.check(r.car.angular_velocity.y > 0.05, "turns left at speed")
	t.check(absf(r.car.drive.steer_angle) < low * 0.4, "lock narrows with speed")
	t.check(worst > 0.97, "full lock at 80 km/h rolls the body, not the car (%.3f)" % worst)
	_done(r)

func test_handbrake_turn() -> void:
	var yawed := {}
	for pulled in [false, true]:
		var r := await _rig()
		await _reach(r, 50.0)
		r.input.throttle = 0.0
		r.input.steer = 1.0
		r.input.handbrake = pulled
		var from := r.car.global_basis.get_euler().y
		await r.tick(1.5)
		yawed[pulled] = absf(angle_difference(from, r.car.global_basis.get_euler().y))
		t.check(r.car.global_basis.y.y > 0.97, "stays upright")
		_done(r)
	t.check(yawed[true] > yawed[false] * 1.15, "the handbrake swings the tail out: %.2f against %.2f rad" % [yawed[true], yawed[false]])

func test_suspension_motion() -> void:
	var r := await _rig()
	await _reach(r, 60.0)
	var nose := 0.0
	r.input.throttle = -1.0
	for i in 40:
		await t.get_tree().physics_frame
		nose = minf(nose, (-r.car.global_basis.z).y)
	t.check(nose < -0.012 and nose > -0.12, "braking dive %.3f" % nose)
	r.input.throttle = 0.0
	await r.tick(3.0)
	var squat := 0.0
	r.input.throttle = 1.0
	for i in 60:
		await t.get_tree().physics_frame
		squat = maxf(squat, (-r.car.global_basis.z).y)
	t.check(squat > 0.005, "acceleration squat %.3f" % squat)
	r.input.throttle = 0.4
	await r.tick(1.0)
	r.input.steer = 1.0
	var lean := 0.0
	for i in 60:
		await t.get_tree().physics_frame
		lean = minf(lean, r.car.global_basis.x.y)
	# Turning right leans the body left, which lifts its right side.
	t.check(r.car.global_basis.x.y > 0.01, "body roll %.3f" % r.car.global_basis.x.y)
	# A drop must settle, not ring.
	r.input.steer = 0.0
	r.input.throttle = 0.0
	r.input.handbrake = true
	await r.tick(4.0)
	r.car.position.y += 0.6
	r.car.wake()
	await r.tick(2.5)
	var high := -INF
	var low := INF
	for i in 60:
		await t.get_tree().physics_frame
		high = maxf(high, r.car.position.y)
		low = minf(low, r.car.position.y)
	t.check(high - low < 0.01, "still oscillating %.3f m after a drop" % (high - low))
	_done(r)

func test_surfaces() -> void:
	var stop := {}
	var top := {}
	for s in ["asphalt", "grass", "mud", "ice"]:
		var r := await _rig(s, 0.0, true, 1200.0)
		r.car.position.z = 500
		await r.tick(0.3)
		await _reach(r, 40.0, 20.0)
		stop[s] = await _stop(r)
		r.input.throttle = 1.0
		await r.tick(18.0)
		top[s] = r.car.speed_kmh()
		_done(r)
	t.check(stop.grass > stop.asphalt * 1.25, "grass stops longer: %s" % str(stop))
	t.check(stop.mud > stop.asphalt * 1.5 and stop.ice > stop.mud * 1.8, "mud then ice stop longer: %s" % str(stop))
	t.check(top.grass < 52.0 and top.grass > 38.0, "off-road limit %.1f km/h" % top.grass)
	t.check(top.mud < top.grass, "mud is slower than grass")

func test_cargo() -> void:
	var light := await _rig()
	var empty_y := light.car.position.y
	var empty_t := await _reach(light, 60.0)
	_done(light)
	var heavy := await _rig("asphalt", 250.0)
	t.eq(heavy.car.mass, 2150.0, "cargo adds mass")
	t.check(heavy.car.center_of_mass.z > 0.0, "cargo moves the balance back")
	t.check(heavy.car.position.y < empty_y - 0.006, "loaded rides lower")
	t.check((-heavy.car.global_basis.z).y > 0.002, "and tail down")
	var heavy_t := await _reach(heavy, 60.0)
	t.check(heavy_t > empty_t * 1.07, "loaded is slower: %.2f against %.2f s" % [heavy_t, empty_t])
	_done(heavy)

func test_airborne_has_no_control() -> void:
	var r := await _rig()
	r.car.position.y = 30.0
	r.car.linear_velocity = Vector3(0, 0, -15)
	r.input.steer = 1.0
	r.input.throttle = 1.0
	await r.tick(0.8)
	t.check(absf(r.car.angular_velocity.y) < 0.02, "no steering in the air")
	t.check(absf(r.car.linear_velocity.x) < 0.05, "no tyre force in the air")
	_done(r)

func test_bumps_slopes_and_collisions() -> void:
	var r := await _rig()
	for i in 24:
		Course.slab(r, Vector3(2.2, 0.16, 0.5), Vector3(-0.9 if i % 2 == 0 else 0.9, 0.0, -12.0 - i * 1.7), "concrete")
	await _reach(r, 30.0)
	r.input.throttle = 0.35
	var up := 1.0
	var vy := 0.0
	for i in 420:
		await t.get_tree().physics_frame
		up = minf(up, r.car.global_basis.y.y)
		vy = maxf(vy, absf(r.car.linear_velocity.y))
	t.check(r.car.position.z < -55.0, "crosses the bumps, z=%.1f" % r.car.position.z)
	t.check(up > 0.95 and vy < 2.5, "stays composed over bumps (%.3f, %.2f m/s)" % [up, vy])
	# Wall at speed: no launch, no tunnelling.
	Course.slab(r, Vector3(20, 4, 1), Vector3(0, 2, r.car.position.z - 40.0), "concrete")
	var wall_z: float = r.car.position.z - 40.0
	r.input.throttle = 1.0
	var fastest := 0.0
	var high := 0.0
	for i in 480:
		await t.get_tree().physics_frame
		fastest = maxf(fastest, r.car.linear_velocity.length())
		high = maxf(high, r.car.position.y)
	t.check(r.car.position.z > wall_z + 1.0, "stopped by the wall")
	t.check(high < 1.2 and r.car.linear_velocity.length() < 3.0, "no bounce into the air (%.2f m)" % high)
	t.check(fastest < 30.0, "no impulse spike (%.1f m/s)" % fastest)
	_done(r)
	var s := await _rig()
	Course.ramp(s, Vector3(0, 0, -10), 18.0, 30.0, 8.0)
	await _reach(s, 25.0)
	s.input.throttle = 1.0
	await s.tick(2.5)
	t.check(s.car.position.y > 2.0, "climbs an 18 degree slope, y=%.1f" % s.car.position.y)
	# Stop on the slope and hold.
	s.input.throttle = 0.0
	s.input.handbrake = true
	await s.tick(3.0)
	var at := s.car.position
	await s.tick(2.0)
	t.check(s.car.position.distance_to(at) < 0.03, "handbrake holds on the slope (%.3f m)" % s.car.position.distance_to(at))
	_done(s)

func test_rollover() -> void:
	var r := await _rig()
	Course.ramp(r, Vector3(1.0, 0, -45), 30.0, 10.0, 1.4)
	await _reach(r, 60.0)
	for i in 300:
		await t.get_tree().physics_frame
	t.check(r.car.is_overturned() or r.car.global_basis.y.y < 0.7, "a one-sided ramp at speed tips it (up %.2f)" % r.car.global_basis.y.y)
	_done(r)

func test_water_stalls_engine() -> void:
	var r := await _rig()
	var water := WaterBody.new(Vector2(20, 20), 2.0)
	water.position = Vector3(0, 1.2, 0)
	r.add_child(water)
	await r.tick(0.2)
	t.check(r.car.drive.flooded and not r.car.drive.engine_running, "deep water stops the engine")
	r.car.drive.start_engine()
	t.check(r.car.drive.cranking == 0.0, "and it will not start under water")
	water.position.y = 0.4
	await r.tick(0.2)
	t.check(not r.car.drive.flooded, "shallow water does not flood it")
	r.car.drive.start_engine()
	await r.tick(2.3)
	t.check(r.car.drive.engine_running, "restarts once out of the deep")
	_done(r)
