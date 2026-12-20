extends RefCounted
## Aircraft: the Kestrel's definition and model, resting on the skids, engine start, take-off,
## hover hold, forward flight, landing verdicts, crashes, fuel, the ceiling, rotor strikes,
## the fixed weapons and reloading, seating, the spawn roll, extraction and persistence.

const Course = preload("res://tools/vehicles/course.gd")
const ID := "kestrel"

var t

class Rig:
	extends Node3D
	var a: Aircraft
	var input := AircraftInput.new()

	func tick(seconds: float) -> void:
		for i in int(seconds * Engine.physics_ticks_per_second):
			await get_tree().physics_frame

## A Kestrel on a wide pad. `running` spins the rotor to flight rpm with the controls held by
## a scripted pilot (no Player), stability assist on.
func _rig(running := false, fuel := 60.0) -> Rig:
	var r := Rig.new()
	t.add_child(r)
	Course.slab(r, Vector3(800, 1, 800), Vector3(0, -0.5, 0), "concrete")
	r.a = Aircraft.create(ID)
	r.add_child(r.a)
	r.a.position = Vector3(0, 0.08, 0)
	r.a.state.fuel_l = fuel
	r.a.refresh()
	await r.tick(1.6)
	if running:
		_spin_up(r)
		await r.tick(0.4)
	return r

func _spin_up(r: Rig) -> void:
	r.a.pilot_input = r.input
	r.input.stability = true
	r.a.flight.engine_on = true
	r.a.flight.rpm = 1.0
	r.a.state.force_lifecycle(AircraftState.READY)
	r.a.flight.sync_targets()
	r.a.wake()

func _done(r: Rig) -> void:
	t.remove_child(r)
	r.free()

## Climbs with full collective to roughly `agl` metres, then centres the collective.
func _climb(r: Rig, agl: float) -> void:
	r.input.collective = 1.0
	r.input.climb = 1.0
	var ticks := 0
	while r.a.flight.agl < agl and ticks < 900:
		await t.get_tree().physics_frame
		ticks += 1
	r.input.collective = 0.0
	r.input.climb = 0.0

func test_woodlands_spawn() -> void:
	Profile.new_profile()
	var raid := Raid.new()
	raid.headless_test = true
	var conditions := Raid.roll_conditions(1, [], "woodlands")
	conditions.aircraft = true
	conditions.insertion = "woodlands_southeast"
	# Pick a raid number that passes the configured chance roll.
	var rng := RandomNumberGenerator.new()
	for n in range(1, 100):
		rng.seed = hash("aircraft-woodlands-%d" % n)
		if rng.randf() < float(AircraftDB.section("spawns").woodlands.chance):
			conditions.raid_no = n
			break
	raid.setup(conditions)
	t.add_child(raid)
	while not raid.started:
		await t.get_tree().process_frame
	var found := raid.get_tree().get_nodes_in_group("aircraft")
	t.eq(found.size(), 1, "one found Kestrel in a Woodlands clearing")
	if not found.is_empty():
		var a := found[0] as Aircraft
		t.check(a.state.fuel_frac() > 0 and a.state.fuel_frac() < 1, "partial tank")
		t.eq(a.state.rounds_of("gun"), 800, "found Kestrel has a full gun pod")
		t.eq(a.state.rounds_of("rocket"), 7, "found Kestrel has a full rocket pod")
		t.check(a.occupants.is_empty(), "found aircraft starts empty")
	for i in 3:
		await t.get_tree().physics_frame
	var console := DevConsole.new()
	raid.add_child(console)
	console.set_open(true)
	var result := console.run("helo redline 2")
	console.set_open(false)
	t.check(raid.player.piloting(), "Woodlands pilot spawn: " + result)
	t.check(result.contains("Spawned 2 of 2"), "operators on ground below hover spawn: " + result)
	raid.clear_scavengers()
	for i in 90:
		await t.get_tree().physics_frame
	if raid.player.piloting():
		var heli := raid.player.aircraft
		t.eq(heli.state.rounds_of("gun"), 800, "hover spawn has gun ammo")
		t.eq(heli.state.rounds_of("rocket"), 7, "hover spawn has rockets")
		t.check(heli.flight.flight_ready() and heli.pilot_input.hover, "steep terrain starts in hover")
		t.check(absf(heli.flight.agl - 45.0) < 2.0, "holds height above the slope")
		t.check(not console.run("heli exit").begins_with("Got out"), "cannot exit in flight")
	if not found.is_empty():
		t.check(found[0].grounded(), "parked aircraft settles on its skids")
	for ins in raid.zone.insertions:
		if ins.id == conditions.insertion:
			continue
		if raid.player.aircraft != null:
			var previous := raid.player.aircraft
			raid.player.leave_aircraft(true)
			previous.free()
		raid.player.global_position = ins.pos
		console.set_open(true)
		result = console.run("aircraft kestrel")
		console.set_open(false)
		t.check(raid.player.piloting(), "pilot spawn at %s: %s" % [ins.id, result])
	raid.free()

func test_definition_and_model() -> void:
	t.check(ID in AircraftDB.ids(), "the Kestrel is defined")
	for id in AircraftDB.ids():
		t.eq(Array(AircraftDB.problems(AircraftDB.get_def(id))), [], "definition %s" % id)
	t.check(AircraftDB.problems({"mass": 1}).size() > 5, "an incomplete definition is rejected")
	for lid in AircraftDB.loadout_ids():
		for pylon in AircraftDB.loadout(lid).pylons:
			t.check(pylon in AircraftDB.get_def(ID).weapon_pylons, "loadout %s uses a real pylon" % lid)
	var r := await _rig()
	t.eq(r.a.state.loadout_id, "mixed", "new Kestrel uses both pod types")
	t.eq(r.a.state.rounds_of("gun"), 800, "new Kestrel gun loaded")
	t.eq(r.a.state.rounds_of("rocket"), 7, "new Kestrel rockets loaded")
	var m := r.a.model
	t.check(m.root != null, "the GLB loads")
	for n in [m.main_rotor, m.main_blades, m.main_disc, m.tail_rotor, m.tail_blades, m.tail_disc, m.cyclic, m.collective_lever]:
		t.check(n != null, "model node present")
	t.eq(m.doors.keys().size(), 2, "both doors found")
	t.eq(m.stores.keys().size(), 4, "gun and rocket pods on both sides")
	# The rotor hub in the model is where the data says it is.
	var hub := AircraftDB.vec(r.a.def.model.anchors.rotor_hub)
	t.check(r.a.to_local(m.main_rotor.global_position).distance_to(hub) < 0.02, "main rotor on its hub")
	var tail := AircraftDB.vec(r.a.def.model.anchors.tail_hub)
	t.check(r.a.to_local(m.tail_rotor.global_position).distance_to(tail) < 0.02, "tail rotor on its hub")
	# The drawn airframe fits the collision hull it flies with.
	var box := AABB()
	var first := true
	for mi in AircraftModel._meshes(m.root):
		var path := String(m.root.get_path_to(mi))
		if path.begins_with("Lod") or path.begins_with("MainRotor") or path.begins_with("TailRotor"):
			continue
		var b: AABB = r.a.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var body: Dictionary = r.a.def.body
	t.check(box.size.z < float(body.length) and box.size.z > 7.5, "airframe length %.2f (rotors excluded)" % box.size.z)
	t.check(box.position.y > -0.05 and box.position.y < 0.05, "skids on the ground, bottom y=%.3f" % box.position.y)
	t.check(box.end.y < float(body.height) + 0.1, "height %.2f" % box.end.y)
	_done(r)

func test_rests_on_skids() -> void:
	var r := await _rig()
	await r.tick(2.0)
	t.check(r.a.grounded(), "grounded at rest")
	t.check(not r.a.is_tipped(), "upright")
	t.check(absf(r.a.global_position.y) < 0.06, "sits on its skids, y=%.3f" % r.a.global_position.y)
	t.eq(r.a.state.health, r.a.state.max_health(), "settling does no damage")
	t.check(r.a.sleeping, "a parked aircraft sleeps")
	t.eq(r.a.exit_blocker(), "", "people can get in and out")
	# Doors swing for someone passing and close again.
	var door: Node3D = r.a.model.doors["door_r"]
	var rest := door.transform
	r.a.swing("door_r")
	await r.tick(0.3)
	t.check(door.transform.origin.distance_to(rest.origin) > 0.0 or not door.transform.basis.is_equal_approx(rest.basis), "the door swings open")
	await r.tick(1.6)
	t.check(door.transform.basis.is_equal_approx(rest.basis) or door.transform.basis.z.dot(rest.basis.z) > 0.999, "the door closes again")
	_done(r)

func test_moving_model_parts() -> void:
	var r := await _rig()
	var m := r.a.model
	var stick := m.cyclic.transform
	var lever := m.collective_lever.transform
	r.a.pilot_input = r.input
	r.input.directional = true
	r.input.move = Vector2(0.4, -0.7)
	r.a.flight.collective = 0.6
	r.a.flight.rpm = 0.12
	m._process(0.05)
	t.check(not m.cyclic.transform.is_equal_approx(stick), "cyclic follows directional controls")
	t.check(not m.collective_lever.transform.is_equal_approx(lever), "collective lifts")
	for rotor in [m.main_rotor, m.tail_rotor]:
		t.check(not rotor.basis.is_equal_approx(Basis.IDENTITY), "rotor turns while spooling")
	t.check(m.main_rotor.is_ancestor_of(m.main_blades) and m.tail_rotor.is_ancestor_of(m.tail_blades), "blades turn with their hubs")
	t.check(m.main_blades.visible and m.tail_blades.visible, "individual blades at low speed")
	r.a.flight.rpm = 1.0
	m._process(0.05)
	t.check(m.main_disc.visible and m.tail_disc.visible, "both blur discs at flight speed")
	t.check(not m.main_blades.visible and not m.tail_blades.visible, "no stationary blades over the discs")
	_done(r)

func test_engine_start() -> void:
	var r := await _rig(false, 0.0)
	t.eq(r.a.start_engine(), "The tank is empty", "no start without fuel")
	r.a.state.fuel_l = 30.0
	t.eq(r.a.start_engine(), "", "starts with fuel")
	t.eq(r.a.state.lifecycle, AircraftState.STARTUP, "starting up")
	await r.tick(2.0)
	t.check(r.a.flight.rpm > 0.05 and r.a.flight.rpm < 0.5, "rotor spooling, rpm %.2f" % r.a.flight.rpm)
	t.check(r.a.grounded(), "no lift before flight rpm")
	r.a.flight.rpm = float(r.a.def.flight.ready_rpm) + 0.01
	await r.tick(0.2)
	t.eq(r.a.state.lifecycle, AircraftState.READY, "ready at flight rpm")
	t.check(r.a.state.fuel_l < 30.0, "idling burns fuel")
	r.a.stop_engine()
	t.eq(r.a.state.lifecycle, AircraftState.SHUTDOWN, "shutting down")
	r.a.state.engine_failed = true
	r.a.flight.rpm = 0.01
	await r.tick(0.4)
	t.eq(r.a.state.lifecycle, AircraftState.INACTIVE, "spun down")
	t.eq(r.a.start_engine(), "The engine has failed; it needs repair", "a failed engine will not start")
	_done(r)

func test_takeoff_hover_and_landing() -> void:
	var r := await _rig(true)
	await _climb(r, 8.0)
	t.check(not r.a.grounded() and r.a.flight.agl > 6.0, "lifts off, agl %.1f" % r.a.flight.agl)
	t.eq(r.a.state.lifecycle, AircraftState.AIRBORNE, "airborne")
	await r.tick(1.5)
	var y := r.a.global_position.y
	await r.tick(4.0)
	t.check(absf(r.a.global_position.y - y) < 1.5, "stability holds height with the collective centred (%.2f m)" % (r.a.global_position.y - y))
	t.check(absf(r.a.flight.vertical_speed()) < 0.8, "steady vertical speed")
	t.check(Vector2(r.a.linear_velocity.x, r.a.linear_velocity.z).length() < 2.0, "hovers without drifting off")
	r.input.collective = -0.3
	var ticks := 0
	while not r.a.grounded() and ticks < 1200:
		await t.get_tree().physics_frame
		ticks += 1
	r.input.collective = 0.0
	await r.tick(0.5)
	t.check(r.a.grounded(), "lands")
	t.eq(r.a.last_landing, "smooth", "a gentle descent is a smooth landing")
	t.eq(r.a.state.health, r.a.state.max_health(), "no damage from a smooth landing")
	_done(r)

func test_forward_flight() -> void:
	var r := await _rig(true)
	await _climb(r, 25.0)
	await r.tick(1.0)
	var y := r.a.global_position.y
	r.input.cyclic = Vector2(-1.0, 0.0)
	await r.tick(0.6)
	r.input.cyclic = Vector2.ZERO
	await r.tick(6.0)
	t.check(r.a.flight.ground_speed() > 12.0, "nose down flies forward, %.1f m/s" % r.a.flight.ground_speed())
	var fwd := -r.a.global_basis.z
	t.check(Vector2(fwd.x, fwd.z).normalized().dot(Vector2(r.a.linear_velocity.x, r.a.linear_velocity.z).normalized()) > 0.8, "travels the way the nose points")
	t.check(r.a.global_position.y > y - 12.0, "holds height in cruise (%.1f m)" % (r.a.global_position.y - y))
	# Hover hold brakes it back to a stop at a bounded rate.
	var cruise := r.a.flight.ground_speed()
	r.input.hover = true
	await r.tick(14.0)
	t.check(r.a.flight.ground_speed() < minf(4.0, cruise * 0.3), "hover hold slows it, %.1f m/s" % r.a.flight.ground_speed())
	t.check(r.a.flight.pitch() < deg_to_rad(float(r.a.def.flight.assist_tilt_deg[0])) + 0.05, "within the assist's tilt limit")
	_done(r)

func test_hard_landing_and_crash() -> void:
	var r := await _rig()
	r.a.global_position = Vector3(0, 3.2, 0)
	r.a.wake()
	await r.tick(2.0)
	t.check(r.a.last_landing in ["heavy", "hard"], "a 3 m drop is a hard landing (%s)" % r.a.last_landing)
	t.check(r.a.state.health < r.a.state.max_health(), "and costs condition")
	t.check(not r.a.wrecked, "but not the airframe")
	r.a.global_position = Vector3(0, 30.0, 0)
	r.a.linear_velocity = Vector3.ZERO
	r.a.wake()
	var lost := []
	r.a.destroyed.connect(func(cause): lost.append(cause))
	await r.tick(4.0)
	t.check(r.a.wrecked, "a 30 m fall wrecks it")
	t.eq(r.a.state.lifecycle, AircraftState.DESTROYED, "destroyed")
	t.eq(lost.size(), 1, "destroyed signals once")
	t.check(r.a.model.main_blades != null and not r.a.model.main_blades.visible, "blades broken off")
	t.eq(r.a.start_engine(), "Wrecked", "a wreck will not start")
	_done(r)

func test_fuel_starvation() -> void:
	var r := await _rig(true, 0.4)
	await _climb(r, 12.0)
	r.a.state.fuel_l = 0.0
	await r.tick(0.5)
	t.check(not r.a.flight.engine_on, "the engine stops when the tank runs dry")
	t.eq(r.a.state.lifecycle, AircraftState.EMERGENCY, "an emergency in the air")
	t.check(r.a.state.burn_rate(1.0, 0.5, 0.0) > r.a.state.burn_rate(1.0, 0.5, 30.0), "hover burns more than cruise")
	t.check(r.a.state.burn_rate(0.62, 0.0, 0.0) < r.a.state.burn_rate(1.0, 0.5, 0.0), "idle burns least")
	_done(r)

func test_ceiling() -> void:
	var r := await _rig(true)
	r.a.flight.ceiling_y = 40.0
	r.input.collective = 1.0
	var top := 0.0
	for i in 12 * 60:
		await t.get_tree().physics_frame
		top = maxf(top, r.a.global_position.y)
	t.check(top < 42.0, "the assist levels off at the ceiling (highest %.1f)" % top)
	r.input.stability = false
	r.a.flight.collective = 1.0
	r.a.flight.ceiling_y = r.a.global_position.y - 20.0
	r.input.collective = 1.0
	top = 0.0
	for i in 10 * 60:
		await t.get_tree().physics_frame
		top = maxf(top, r.a.global_position.y - r.a.flight.ceiling_y)
	t.check(top < 30.0 and r.a.global_position.y - r.a.flight.ceiling_y < top, "above it, full collective sinks back (overshoot %.1f m)" % top)
	t.check(r.a.flight.ceiling_warning, "the ceiling is called")
	_done(r)

func test_rotor_strike() -> void:
	var r := await _rig(true)
	Course.slab(r, Vector3(0.4, 6, 0.4), Vector3(3.4, 3.0, 0), "metal")
	var before := r.a.state.health
	await r.tick(0.5)
	t.check(r.a.state.health < before, "blades striking a post damage the airframe")
	t.check(r.a.flight.rpm < 1.0, "and cost rotor speed")
	_done(r)

func test_gun_cadence() -> void:
	var r := await _rig(true)
	r.input.fire_gun = true
	for hz in [30, 60, 120]:
		var w := AircraftWeapons.new(r.a)
		r.a.state.apply_loadout("guns")
		for pylon in ["left", "right"]:
			r.a.state.load_rounds(pylon, 100)
		for i in hz:
			w.tick(1.0 / hz, r.input)
		t.eq(w.rounds_fired, 50, "3,000 RPM combined at %d Hz" % hz)
		t.eq(r.a.state.rounds("left"), 75, "left pod fires alternate rounds")
		t.eq(r.a.state.rounds("right"), 75, "right pod fires alternate rounds")
		w.tick(1.0, null)
		w.tick(1.0 / 60, r.input)
		t.eq(w.rounds_fired, 51, "idle time cannot bank shots")
	_done(r)

func test_gun_sustained_fire() -> void:
	var r := await _rig(true)
	r.input.fire_gun = true
	await r.tick(8.0)
	t.eq(r.a.weapons.rounds_fired, 400, "two belts give eight seconds of fire")
	await r.tick(1.0)
	t.check(r.a.state.gun_locked(), "continuous fire overheats a single pod")
	var remaining := r.a.state.rounds("left")
	t.eq(remaining + r.a.weapons.rounds_fired, 800, "only fired rounds leave the pod")
	await r.tick(1.0)
	t.eq(r.a.state.rounds("left"), remaining, "holding the trigger during lockout costs no ammo")
	await r.tick(3.0)
	t.check(r.a.state.rounds("left") < remaining, "fire resumes after cooling")
	_done(r)

func test_guns_and_rockets() -> void:
	Profile.new_profile()
	var r := await _rig(true)
	r.a.state.apply_loadout("mixed")
	r.a.refresh()
	t.eq(r.a.weapons.load_from("left", Profile.loadout), 0, "nothing loads without ammunition")
	Profile.loadout.add_auto(ItemStack.create("ammo_762", 30))
	Profile.loadout.add_auto(ItemStack.create("ammo_762", 30))
	for i in 2:
		Profile.loadout.add_auto(ItemStack.create("rocket_hr70", 1))
	var plan := r.a.weapons.load_plan("left", Profile.loadout)
	t.eq(String(plan.why), "", "loadable: grounded %s speed %.2f agl %.3f contacts %d" % [r.a.grounded(), r.a.speed_mps(), r.a.flight.agl, r.a.contact_count()])
	t.eq(r.a.weapons.load_from("left", Profile.loadout), 60, "rounds move from the pack to the pod")
	t.eq(Profile.loadout.count_item("ammo_762"), 0, "and leave the pack")
	t.eq(r.a.weapons.load_from("right", Profile.loadout), 2, "rockets load")
	r.input.fire_gun = true
	await r.tick(0.5)
	r.input.fire_gun = false
	var fired := 60 - r.a.state.rounds("left")
	t.eq(fired, 25, "one pod fires at 3,000 RPM for 0.5 s")
	t.check(r.a.state.gun_heat() > 0.0, "the gun heats")
	for i in 400:
		r.a.state.heat_round("left")
	t.check(r.a.state.gun_locked(), "an overheated gun locks out")
	r.a.state.cool(10.0)
	t.check(not r.a.state.gun_locked(), "and recovers as it cools")
	r.input.fire_rocket = true
	await r.tick(0.1)
	r.input.fire_rocket = false
	t.eq(r.a.weapons.rockets_fired, 1, "one rocket per interval")
	t.eq(r.a.state.rounds("right"), 1, "taken from the pod")
	var flying := r.get_children().filter(func(n): return n is AircraftRocket)
	t.eq(flying.size(), 1, "the rocket is in the world")
	await _climb(r, 5.0)
	Profile.loadout.add_auto(ItemStack.create("ammo_762", 10))
	t.eq(r.a.weapons.load_from("left", Profile.loadout), 0, "no reloading in the air")
	_done(r)

func test_payload_mass() -> void:
	var r := await _rig(false, 0.0)
	var empty := r.a.mass
	r.a.state.fuel_l = 100.0
	r.a.refresh()
	t.check(is_equal_approx(r.a.mass - empty, 74.0), "a full tank weighs 74 kg")
	r.a.cargo.add_auto(ItemStack.create("ammo_762", 40))
	t.check(r.a.mass > empty + 74.0, "cargo adds weight")
	_done(r)

func test_seats() -> void:
	Profile.new_profile()
	var r := await _rig()
	t.eq(r.a.seat_ids(), ["pilot", "passenger"], "armed aircraft only seats the cockpit crew")
	t.check(not r.a.sit(r, "left_front"), "cannot sit on an armed pylon")
	t.check(not r.a.model.benches.visible, "benches stowed on armed aircraft")
	for point in r.a._points:
		if point.kind == "seat" and point.seat_id.begins_with("left_"):
			t.eq(point._area.collision_layer, 0, "no invisible bench prompt near the gun")
	r.a.state.apply_loadout("transport")
	r.a.refresh()
	t.check(r.a.model.benches.visible, "external benches fitted")
	for mount in r.a.model.pylons:
		t.check(not mount.visible, "no weapon supports behind the benches")
	for pod in r.a.model.stores.values():
		t.check(not pod.visible, "no weapon pods on transport")
	t.check(r.a.state.stores.is_empty(), "transport has no weapons")
	t.eq(r.a.state.rounds_of("rocket"), 0, "transport has no rockets")
	var trigger := AircraftInput.new()
	trigger.fire_gun = true
	trigger.fire_rocket = true
	r.a.weapons.tick(0.1, trigger)
	t.eq(r.a.weapons.gun_status, "No guns fitted", "gun trigger safe")
	t.eq(r.a.weapons.rockets_fired, 0, "rocket trigger safe")
	var unoccupied_mass := r.a.mass
	var riders: Array[Node3D] = []
	for id in r.a.seat_ids():
		var rider := Node3D.new()
		r.add_child(rider)
		riders.append(rider)
		t.check(r.a.sit(rider, id), "occupies %s" % id)
	t.eq(riders.size(), 6, "a full squad fits")
	t.eq(r.a.free_seat(), "", "no seventh seat")
	t.check(is_equal_approx(r.a.mass - unoccupied_mass, 6 * Aircraft.OCCUPANT_KG), "six occupants count toward mass")
	for rider in riders:
		r.a.stand(rider)
		rider.queue_free()
	var p := Player.new()
	p.setup(Profile.loadout, Profile.character)
	r.add_child(p)
	p.global_position = Vector3(3, 0.1, -1)
	await r.tick(0.3)
	var m := r.a.mass
	t.check(p.board_aircraft(r.a, "pilot"), "boards the pilot's seat")
	t.check(p.aircraft_view.third_person, "first flight starts in chase view")
	p.aircraft_view.toggle()
	t.check(p.piloting(), "the pilot flies")
	t.check(r.a.pilot_input != null, "controls are live")
	t.check(is_equal_approx(r.a.mass - m, Aircraft.OCCUPANT_KG), "an occupant adds weight")
	t.check(p.change_aircraft_seat(), "changes seats on the ground")
	t.eq(p.seat_id, "passenger", "now the passenger")
	t.check(r.a.pilot_input == null, "nobody flies from the passenger seat")
	for id in ["left_front", "left_rear", "right_front", "right_rear"]:
		t.check(p.change_aircraft_seat(), "can move to %s" % id)
		t.eq(p.seat_id, id, "bench order")
		t.check(not p.piloting(), "bench passengers cannot fly")
		p.aircraft_view._place(1.0)
		var outward := r.a.global_basis.x * signf(r.a.seat_eye(id).x)
		t.check((-p.aircraft_view.camera.global_basis.z).dot(outward) > 0.9, "bench view faces outboard")
	t.check(p.leave_aircraft(), "gets out")
	t.check(p.aircraft == null and r.a.occupants.is_empty(), "the cabin is empty")
	for point in r.a._points:
		if point.kind == "pylon":
			t.eq(point._area.collision_layer, 0, "no reload prompts over benches")
		if point.kind == "seat" and point.seat_id in ["left_rear", "right_front"]:
			t.check(point._area.collision_layer != 0, "bench accepts interactions")
			point.interact(p)
			t.eq(p.seat_id, point.seat_id, "board directly from the bench")
			t.check(p.leave_aircraft(), "step off the bench")
			var local := r.a.to_local(p.global_position)
			t.check(absf(local.x) > 1.5 and local.x * point.position.x > 0, "exit clear of the skids on the correct side")
	var flat := Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(r.a.global_position.x, r.a.global_position.z))
	t.check(flat > 1.0 and flat < 4.0, "steps out beside the cabin (%.2f m)" % flat)
	p.board_aircraft(r.a, "pilot")
	t.check(not p.aircraft_view.third_person, "boarding again remembers cockpit view")
	r.a.global_position.y += 8.0
	r.a.linear_velocity = Vector3.ZERO
	r.a.flight.engine_on = true
	r.a.flight.rpm = 1.0
	r.a.pilot_input.stability = true
	await r.tick(0.3)
	t.check(not p.leave_aircraft(), "no getting out in the air")
	p.queue_free()
	_done(r)

func test_persistence() -> void:
	var r := await _rig(false, 40.0)
	r.a.state.apply_loadout("guns")
	r.a.state.load_rounds("left", 120)
	r.a.state.paint_id = "survivor"
	r.a.state.damage(220.0)
	r.a.cargo.add_auto(ItemStack.create("ammo_762", 30))
	var saved := r.a.to_dict()
	var b := Aircraft.create(ID)
	r.add_child(b)
	b.from_dict(saved)
	t.eq(b.state.loadout_id, "guns", "loadout kept")
	t.eq(b.state.rounds("left"), 120, "rounds kept")
	t.eq(b.state.paint_id, "survivor", "paint kept")
	t.check(absf(b.state.health - r.a.state.health) < 0.2, "condition kept")
	t.check(absf(b.state.fuel_l - 40.0) < 0.02, "fuel kept")
	t.eq(b.cargo.stacks().size(), 1, "cargo kept")
	var bad := saved.duplicate(true)
	bad.state.fuel = 9999.0
	bad.state.stores.left.rounds = 99999
	b.from_dict(bad)
	t.eq(b.state.fuel_l, b.state.fuel_capacity(), "fuel clamped to the tank")
	t.eq(b.state.rounds("left"), b.state.capacity("left"), "rounds clamped to the pod")
	_done(r)

# ------------------------------------------------------------------ directional (simple) controls

## A rig flown by direction: the scheme a player gets by default.
func _simple_rig() -> Rig:
	var r := await _rig(true)
	r.input.directional = true
	r.a.flight.sync_targets()
	return r

func _ticks(r: Rig, seconds: float, each: Callable = Callable()) -> void:
	for i in int(seconds * Engine.physics_ticks_per_second):
		await t.get_tree().physics_frame
		if each.is_valid():
			each.call()

func test_mouse_aim() -> void:
	Profile.new_profile()
	var r := await _rig()
	var p := Player.new()
	p.setup(Profile.loadout, Profile.character)
	r.add_child(p)
	p.global_position = Vector3(3, 0.1, -1)
	await r.tick(0.3)
	t.check(p.board_aircraft(r.a, "pilot"), "board for mouse steering")
	r.input = r.a.pilot_input
	r.input.directional = true
	_spin_up(r)
	r.a.global_position.y = 40.0
	await r.tick(1.0)
	for simple in [true, false]:
		r.input.directional = simple
		p.aircraft_view.third_person = not simple
		await r.tick(0.3)
		Input.action_press("aircraft_mouse_aim")
		await r.tick(0.1)
		var start := r.input.aim
		p._aim_motion = Vector2(260, 130) if simple else Vector2(-260, -130)
		await r.tick(0.1)
		var goal := r.input.aim
		t.check(absf(goal.x - start.x) > 0.1 and absf(goal.y - start.y) > 0.05, "mouse changes both axes")
		await r.tick(2.5)
		t.check(r.input.aim == goal, "no drift while the nose catches up")
		t.check((-r.a.global_basis.z).angle_to(r.input.aim_direction()) < deg_to_rad(2), "nose reaches requested direction")
		if simple:
			t.check(r.a.flight.ground_speed() < 1.0, "looking down keeps hover")
		Input.action_release("aircraft_mouse_aim")
		await r.tick(0.1)
		t.check(not r.input.aiming, "release returns flight controls")
	_done(r)

func test_simple_takeoff_hover_and_landing() -> void:
	var r := await _simple_rig()
	r.input.climb = 1.0
	var ticks := 0
	while r.a.flight.agl < 10.0 and ticks < 900:
		await t.get_tree().physics_frame
		ticks += 1
	t.check(r.a.flight.agl >= 10.0, "Space lifts it off (agl %.1f)" % r.a.flight.agl)
	t.check(ticks < 6 * 60, "a brisk climb, %.1f s to 10 m" % (ticks / 60.0))
	r.input.climb = 0.0
	await r.tick(1.5)
	var y := r.a.global_position.y
	await r.tick(4.0)
	t.check(absf(r.a.global_position.y - y) < 1.0, "releasing Space holds the height (%.2f m)" % (r.a.global_position.y - y))
	t.check(r.a.flight.ground_speed() < 1.0, "and hovers in place (%.2f m/s)" % r.a.flight.ground_speed())
	t.check(absf(r.a.flight.pitch()) < deg_to_rad(4.0) and absf(r.a.flight.bank()) < deg_to_rad(4.0), "level in the hover")
	# Holding descend all the way down sets the skids on gently.
	r.input.climb = -1.0
	ticks = 0
	var fastest := 0.0
	while not r.a.grounded() and ticks < 1800:
		await t.get_tree().physics_frame
		ticks += 1
		if r.a.flight.agl < 1.5:
			fastest = maxf(fastest, -r.a.flight.vertical_speed())
	await r.tick(0.5)
	t.check(r.a.grounded(), "lands while descend is held")
	t.eq(r.a.last_landing, "smooth", "touches down smoothly (sink %.2f m/s near the ground)" % fastest)
	t.eq(r.a.state.health, r.a.state.max_health(), "no damage")
	r.input.climb = 0.0
	_done(r)

func test_simple_directional_movement() -> void:
	var r := await _simple_rig()
	await _climb(r, 30.0)
	r.input.climb = 0.0
	await r.tick(1.0)
	var y := r.a.global_position.y
	var heading := r.a.flight.heading()
	# W: forward, nose down.
	r.input.move = Vector2(0.0, 1.0)
	var nose := [0.0]
	await _ticks(r, 3.0, func(): nose[0] = minf(nose[0], r.a.flight.pitch()))
	t.check(nose[0] < deg_to_rad(-8.0), "W pitches the nose down (%.1f°)" % rad_to_deg(nose[0]))
	await r.tick(9.0)
	var fwd := -r.a.global_basis.z
	var v := r.a.linear_velocity
	t.check(r.a.flight.ground_speed() > 30.0, "W flies forward fast, %.1f m/s" % r.a.flight.ground_speed())
	t.check(Vector2(fwd.x, fwd.z).normalized().dot(Vector2(v.x, v.z).normalized()) > 0.95, "along the nose")
	t.check(absf(r.a.global_position.y - y) < 6.0, "holds height in cruise (%.1f m)" % (r.a.global_position.y - y))
	t.check(absf(angle_difference(heading, r.a.flight.heading())) < deg_to_rad(5.0), "keeps its heading with nothing turning it")
	# Released: slows into a hover at a bounded rate, levelling as it goes.
	r.input.move = Vector2.ZERO
	var cruise := r.a.flight.ground_speed()
	await r.tick(2.0)
	t.check(r.a.flight.ground_speed() > cruise * 0.6, "keeps its momentum for a moment (%.1f of %.1f m/s)" % [r.a.flight.ground_speed(), cruise])
	await r.tick(22.0)
	t.check(r.a.flight.ground_speed() < 2.0, "settles into a hover (%.1f m/s)" % r.a.flight.ground_speed())
	t.check(absf(r.a.flight.pitch()) < deg_to_rad(4.0), "nose level again")
	# A and D move sideways at low speed and bank the way they move.
	r.input.move = Vector2(1.0, 0.0)
	var bank := [0.0]
	await _ticks(r, 4.0, func(): bank[0] = maxf(bank[0], r.a.flight.bank()))
	var right := r.a.global_basis.x
	t.check(bank[0] > deg_to_rad(6.0), "D banks right (%.1f°)" % rad_to_deg(bank[0]))
	t.check(r.a.linear_velocity.dot(right) > 6.0, "and moves right (%.1f m/s)" % r.a.linear_velocity.dot(right))
	# Diagonal, turning and climbing at once, without losing control.
	r.input.move = Vector2(-0.7, 0.7)
	r.input.yaw = 1.0
	r.input.climb = 0.5
	var y0 := r.a.global_position.y
	var worst := [0.0]
	var turn := [0.0, r.a.flight.heading()]
	await _ticks(r, 4.0, func():
		worst[0] = maxf(worst[0], maxf(absf(r.a.flight.pitch()), absf(r.a.flight.bank())))
		turn[0] += angle_difference(turn[1], r.a.flight.heading())
		turn[1] = r.a.flight.heading())
	t.check(turn[0] > deg_to_rad(60.0), "E turns the nose right (%.0f°)" % rad_to_deg(turn[0]))
	t.check(r.a.global_position.y > y0 + 4.0, "climbs while turning")
	t.check(worst[0] < deg_to_rad(float(r.a.def.flight.assist_tilt_deg[1]) + 3.0), "within the tilt limits (%.1f°)" % rad_to_deg(worst[0]))
	r.input.move = Vector2.ZERO
	r.input.yaw = 0.0
	r.input.climb = 0.0
	await r.tick(3.0)
	t.check(r.a.angular_velocity.length() < 0.15, "turning stops when E is released (%.2f rad/s)" % r.a.angular_velocity.length())
	_done(r)

func test_simple_high_speed_turn() -> void:
	var r := await _simple_rig()
	await _climb(r, 40.0)
	r.input.move = Vector2(0.0, 1.0)
	await r.tick(10.0)
	var h0 := r.a.flight.heading()
	# At speed, D banks into a turn rather than sliding sideways.
	r.input.move = Vector2(1.0, 1.0).normalized()
	await r.tick(4.0)
	var turned := angle_difference(h0, r.a.flight.heading())
	var fwd := -r.a.global_basis.z
	var v := r.a.linear_velocity
	t.check(turned > deg_to_rad(25.0), "banks into a turn at speed (%.0f°)" % rad_to_deg(turned))
	t.check(Vector2(fwd.x, fwd.z).normalized().dot(Vector2(v.x, v.z).normalized()) > 0.85, "a coordinated turn, not a skid")
	_done(r)

func test_simple_engine_off_cannot_lift() -> void:
	var r := await _rig(false, 40.0)
	r.a.pilot_input = r.input
	r.input.directional = true
	r.input.climb = 1.0
	await r.tick(1.0)
	t.check(r.a.grounded(), "no lift with the engine off")
	t.eq(r.a.start_engine(), "", "starts")
	await r.tick(2.0)
	t.check(r.a.grounded(), "and none while the rotor spools up")
	t.eq(r.a.noise.history.filter(func(e): return e.kind == "aircraft_startup").size() >= 1, true, "the start is heard at once")
	r.input.climb = 0.0
	_done(r)

# ------------------------------------------------------------------ condition, noise, weather

func test_condition_bands() -> void:
	var st := AircraftState.new(AircraftDB.get_def(ID), ID)
	var names := []
	var powers := []
	for frac in [1.0, 0.7, 0.4, 0.2, 0.05]:
		st.health = st.max_health() * frac
		names.append(st.stage())
		powers.append(st.power_factor())
	t.eq(names, [0, 1, 2, 3, 4], "75/50/25/10 % bands")
	for i in range(1, powers.size()):
		t.check(powers[i] <= powers[i - 1], "power falls band by band")
	t.check(st.instability() > 0.0, "a critical airframe shakes")
	st.health = st.max_health()
	t.eq(st.instability(), 0.0, "a sound one does not")
	# A sound airframe never loses its engine, however long it flies or whatever hits it.
	st.health = st.max_health()
	for i in 40:
		st.damage(5.0)
	t.check(not st.engine_failed, "no failure above the critical band")
	st.health = st.max_health() * 0.09
	var failed := false
	for i in 30:
		st.damage(30.0)
		failed = failed or st.engine_failed
		if st.health <= 0.0:
			break
	t.check(failed, "blows to a critical airframe can stop the engine")
	st.health = 0.0
	t.eq(st.stage(), AircraftState.DESTROYED_STAGE, "destroyed")
	t.eq(Array(AircraftDB.problems(AircraftDB.get_def(ID))), [], "the bands validate")

func test_noise_states() -> void:
	var r := await _rig(false, 60.0)
	var n := r.a.noise
	t.eq(n.classify(), "", "silent when parked")
	r.a.start_engine()
	await r.tick(0.2)
	t.eq(n.classify(), "startup", "starting")
	r.a.flight.rpm = 1.0
	r.a.state.force_lifecycle(AircraftState.READY)
	await r.tick(0.2)
	t.eq(n.classify(), "ground_idle", "idling on the ground")
	var idle := n.radius_for("ground_idle")
	n.held_s = 90.0
	t.check(n.radius_for("ground_idle") > idle, "sitting powered gets louder the longer it goes on")
	var cfg: Dictionary = r.a.def.noise
	t.check(float(cfg.states.startup) >= 400.0 and float(cfg.states.startup) <= 600.0, "startup in the 400-600 m band")
	t.check(float(cfg.states.flight) >= 500.0 and float(cfg.states.flight) <= 800.0, "flight in the 500-800 m band")
	t.check(float(cfg.states.hover) * float(cfg.sustained.mult) <= 900.0 and float(cfg.states.hover) >= 600.0, "hover in the 600-900 m band")
	t.check(float(cfg.gun) >= 800.0 and float(cfg.rocket) <= 1200.0, "weapons in the 800-1,200 m band")
	n.set_weather(1.0, 0.0, 12.0)
	t.check(n.weather_mult < 1.0 and n.weather_mult >= float(cfg.weather.floor), "rain and wind mask it, within a floor")
	n.set_weather(0.0, 0.0, 0.0)
	_spin_up(r)
	await _climb(r, 8.0)
	await r.tick(1.0)
	t.check(n.classify() in ["takeoff", "hover"], "lifting off is heard as such (%s)" % n.classify())
	var heard := n.history.map(func(e): return String(e.kind))
	t.check("aircraft_ground_idle" in heard or "aircraft_startup" in heard, "events go out through Stimuli (%s)" % ", ".join(heard))
	r.a.stop_engine()
	await r.tick(0.2)
	t.eq(n.classify(), "shutdown", "winding down is still heard")
	t.check(n.radius_for("shutdown") < n.radius_for("hover"), "and quieter than flying")
	_done(r)

func test_weather_effects() -> void:
	var w := AircraftWeather.new()
	# Without a thermal world only the raid conditions count.
	w.update(null, true, 100.0, 1.0)
	t.eq(w.gust, 0.0, "clear weather adds no turbulence")
	t.eq(w.icing, 0.0, "and no ice")
	var cold := AircraftWeather.cfg().cold as Dictionary
	w.ambient_c = -15.0
	w.fog = true
	for i in 600:
		w._ice(cold, true, 1.0, null)
	t.check(w.icing > 0.0 and w.icing <= float(cold.icing_max) + 0.0001, "ice builds slowly to a cap (%.3f)" % w.icing)
	for i in 600:
		w._ice(cold, false, 1.0, null)
	t.eq(w.icing, 0.0, "and clears on the ground")
