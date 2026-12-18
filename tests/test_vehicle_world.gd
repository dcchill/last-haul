extends RefCounted
## Phases 6 to 10: weather, noise and infected; found vehicles and ownership; the garage;
## modifications and paint; and fighting from and with a vehicle.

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

## Hears what Stimuli emits.
class Ear:
	extends Node3D
	var heard: Array = []

	func hearing_mult() -> float:
		return 1.0

	func on_stimulus(_pos: Vector3, radius: float, kind: String, _source: Node, _d: float) -> void:
		heard.append({"kind": kind, "radius": radius})

func _yard(person := false, surface := "asphalt") -> Yard:
	Profile.new_profile()
	var y := Yard.new()
	t.add_child(y)
	Course.slab(y, Vector3(400, 1, 400), Vector3(0, -0.5, 0), surface)
	y.car = Vehicle.create(ID)
	y.add_child(y.car)
	y.car.position = Vector3(0, 0.05, 0)
	if person:
		y.player = Player.new()
		y.player.setup(Profile.loadout, Profile.character)
		y.add_child(y.player)
		y.player.global_position = Vector3(-6, 0.05, 6)
	await y.tick(70)
	return y

func _done(y: Yard) -> void:
	Stimuli.reset()
	t.remove_child(y)
	y.free()

func _runner(y: Yard, at: Vector3) -> Runner:
	var e := Runner.new()
	y.add_child(e)
	e.global_position = at
	e.set_physics_process(false)
	e.set_process(false)
	return e

func _desk(n := 1) -> void:
	for i in n:
		Profile.bunker.instances["desk%d" % i] = {"id": "desk%d" % i, "def": "garage_bay", "phase": "completed", "container": ""}

# ------------------------------------------------------------------ phase 6

func test_rain_slicks_the_road_and_the_kit_bites_on_soft_ground() -> void:
	var car := Vehicle.create(ID)
	var asphalt := VehicleDB.surface("asphalt")
	var grass := VehicleDB.surface("grass")
	t.eq(car.drive._weather_grip(asphalt), 1.0, "dry road, full grip")
	car.set_weather(0.1, 10.0)
	t.eq(car.rain_level(), 0.0, "a drizzle changes nothing")
	car.set_weather(0.9, -4.0)
	t.check(is_equal_approx(car.rain_level(), 0.9) and car.state.ambient_c == -4.0, "the weather reaches the car")
	t.check(car.drive._weather_grip(asphalt) < 0.85, "wet road grips less (%.2f)" % car.drive._weather_grip(asphalt))
	t.eq(car.drive._weather_grip(grass), 1.0, "soft ground is not slicker for rain")
	car.state.fit_mod("offroad_kit")
	t.check(car.drive._weather_grip(grass) > 1.1, "the off-road kit bites on soft ground")
	car.free()

func test_a_wet_road_lengthens_the_stop() -> void:
	var stops: Array[float] = []
	for rain in [0.0, 1.0]:
		var y: Yard = await _yard()
		y.car.set_weather(rain, 16.0)
		var inp := VehicleInput.new()
		y.car.input = inp
		y.car.drive.engine_running = true
		inp.throttle = 1.0
		await y.tick(360)
		var start := y.car.global_position
		inp.throttle = -1.0
		var guard := 0
		while y.car.speed_kmh() > 3.0 and guard < 600:
			y.car.set_weather(rain, 16.0)
			await y.tick(1)
			guard += 1
		stops.append(y.car.global_position.distance_to(start))
		_done(y)
	t.check(stops[1] > stops[0] * 1.05, "wet stop %.1f m against dry %.1f m" % [stops[1], stops[0]])

func test_the_cabin_shelters_and_warms() -> void:
	var car := Vehicle.create(ID)
	var full := car.cabin_seal()
	t.check(full > 0.8, "a shut car is well sealed (%.2f)" % full)
	car.set_open("door_fl", true)
	var one_open := car.cabin_seal()
	t.check(one_open < full - 0.2, "an open door lets the weather in (%.2f)" % one_open)
	car.state.damage("window_fl", 1.0)
	var also_broken := car.cabin_seal()
	t.check(also_broken < one_open, "so does a missing pane (%.2f)" % also_broken)
	car.state.fit_mod("window_mesh")
	t.check(car.cabin_seal() > also_broken, "mesh over the frame keeps some of it out")
	car.set_open("door_fl", false)
	car.state.parts.window_fl.condition = 1.0
	car.state.mods.clear()
	var env := ThermalSample.new()
	env.rain = 1.0
	env.wind = 10.0
	env.air_c = -10.0
	env.ground_c = -10.0
	car.apply_cabin(env)
	t.check(is_equal_approx(env.rain, 1.0 - full) and env.wind < 2.0, "rain and wind are mostly kept off")
	car.state.ambient_c = -10.0
	car.cabin_c = -10.0
	car.drive.engine_running = true
	for i in 1200:
		car._cabin_tick(1.0)
	t.check(car.cabin_c > -8.0, "a running engine warms the cabin (%.1f)" % car.cabin_c)
	var cold := ThermalSample.new()
	cold.air_c = -10.0
	car.apply_cabin(cold)
	t.check(cold.air_c > -9.0, "and the person inside feels it (%.1f)" % cold.air_c)
	car.free()

func test_a_running_engine_is_heard_and_the_horn_carries_further() -> void:
	var y: Yard = await _yard()
	var ear := Ear.new()
	y.add_child(ear)
	ear.global_position = Vector3(0, 0, 10)
	Stimuli.register(ear)
	y.car.drive.engine_running = false
	y.car._world_tick(2.0)
	t.eq(ear.heard.size(), 0, "a stopped engine is silent")
	y.car.drive.engine_running = true
	var idle := y.car.engine_noise()
	y.car._noise_t = 0.0
	y.car._world_tick(0.016)
	t.check(ear.heard.size() == 1 and ear.heard[0].kind == "engine", "an idling engine is heard")
	y.car.linear_velocity = Vector3(0, 0, -30)
	var fast := y.car.engine_noise()
	t.check(fast > idle * 1.8, "and louder flat out (%.0f against %.0f)" % [fast, idle])
	y.car.linear_velocity = Vector3.ZERO
	y.car.state.damage("engine", 0.7)
	t.check(y.car.engine_noise() > idle, "a tired engine is louder")
	y.car.honk()
	t.check(ear.heard.back().kind == "horn" and ear.heard.back().radius > 60.0, "the horn carries furthest")
	y.car.state.parts.battery.charge = 0.0
	var before := ear.heard.size()
	y.car.honk()
	t.eq(ear.heard.size(), before, "a dead battery has no horn")
	t.check("engine" in RaidTracker.LOUD and "horn" in RaidTracker.LOUD, "both count as loud to the player")
	_done(y)

func test_a_car_at_speed_runs_infected_down() -> void:
	var y: Yard = await _yard()
	var e := _runner(y, y.car.global_position + Vector3(0, 0, -3.2))
	var full := e.hp
	y.car.linear_velocity = Vector3(0, 0, -16.0)
	var radiator := y.car.state.condition("radiator")
	y.car._ram()
	t.check(e.hp < full, "the car hurts it (%.0f of %.0f)" % [e.hp, full])
	t.check(y.car.speed_kmh() < 16.0 * 3.6, "and loses some speed")
	t.check(y.car.state.condition("radiator") < radiator, "and takes some damage")
	var hp := e.hp
	y.car.linear_velocity = Vector3(0, 0, -16.0)
	y.car._ram()
	t.eq(e.hp, hp, "one pass hits it once")
	var slow := _runner(y, y.car.global_position + Vector3(0, 0, -3.2))
	var slow_hp := slow.hp
	y.car.linear_velocity = Vector3(0, 0, -2.0)
	y.car._ram()
	t.eq(slow.hp, slow_hp, "a crawl does nothing")
	var beside := _runner(y, y.car.global_position + Vector3(6, 0, -3.2))
	var beside_hp := beside.hp
	y.car.linear_velocity = Vector3(0, 0, -20.0)
	y.car._ram()
	t.eq(beside.hp, beside_hp, "nor does a car passing by")
	var fast := _runner(y, y.car.global_position + Vector3(0, 0, -3.0))
	fast.hp = 1.0
	y.car.linear_velocity = Vector3(0, 0, -20.0)
	y.car._ram()
	t.check(fast.state == Infected.S.DEAD and y.car.ram_kills >= 1, "a hard hit kills it")
	_done(y)

func test_runovers_kill_and_ragdoll_in_both_directions() -> void:
	for heading in [Vector3.FORWARD, Vector3.BACK]:
		var y: Yard = await _yard()
		var e := _runner(y, y.car.global_position + heading * 3.0)
		y.car.sleeping = false
		y.car.linear_velocity = heading * 5.0
		await y.tick(3)
		t.eq(e.state, Infected.S.DEAD, "a full-health runner dies at 18 km/h")
		t.eq(y.car.ram_kills, 1, "the same body counts only once")
		t.check(e.ragdoll != null and e.ragdoll.is_simulating_physics(), "runover starts ragdoll physics")
		if e.ragdoll:
			var hips := InfectedRagdoll.body(e.ragdoll, "Hips")
			t.check(hips.linear_velocity.dot(heading) > 0.0, "body moves with the car")
		_done(y)

func test_a_bull_bar_trades_damage_for_force() -> void:
	var results: Array = []
	for bar in [false, true]:
		var y: Yard = await _yard()
		if bar:
			y.car.state.fit_mod("bull_bar")
		var e := _runner(y, y.car.global_position + Vector3(0, 0, -3.2))
		y.car.linear_velocity = Vector3(0, 0, -8.0)
		y.car._ram()
		var spine := InfectedRagdoll.body(e.ragdoll, "Spine2")
		results.append({"dealt": -spine.linear_velocity.z, "taken": 1.0 - y.car.state.condition("radiator")})
		_done(y)
	t.check(results[1].dealt > results[0].dealt, "it hits harder")
	t.check(results[1].taken < results[0].taken, "and hurts the car less (%.3f against %.3f)" % [results[1].taken, results[0].taken])

func test_infected_claw_at_a_car_not_the_person_inside() -> void:
	var y: Yard = await _yard(true)
	y.player.board(y.car)
	await y.tick(4)
	var e := _runner(y, y.car.global_position + Vector3(-1.5, 0, -0.1))
	var hit := func(amount: float) -> void:
		y.car.take_melee(DamageInfo.melee(amount, y.player.global_position, Vector3.RIGHT, e), e)
	var hurt_before: float = y.player.condition.damage_taken
	var door := y.car.state.condition("door_fl")
	hit.call(40.0)
	t.check(y.car.state.condition("door_fl") < door, "the door takes the blow")
	t.eq(y.player.condition.damage_taken, hurt_before, "the driver behind glass is unhurt")
	y.car.state.damage("window_fl", 1.0)
	hit.call(40.0)
	var through: float = y.player.condition.damage_taken - hurt_before
	t.check(through > 0.0, "with the window gone some of it reaches them (%.1f)" % through)
	y.car.state.fit_mod("window_mesh")
	var mark: float = y.player.condition.damage_taken
	hit.call(40.0)
	t.eq(y.player.condition.damage_taken, mark, "mesh over the frame stops it")
	y.car.state.mods.clear()
	y.car.set_open("door_fl", true)
	mark = y.player.condition.damage_taken
	hit.call(40.0)
	t.check(y.player.condition.damage_taken - mark > through, "an open door lets all of it in")
	y.car.set_open("door_fl", false)
	var right := _runner(y, y.car.global_position + Vector3(1.5, 0, -0.1))
	mark = y.player.condition.damage_taken
	y.car.take_melee(DamageInfo.melee(40.0, y.player.global_position, Vector3.LEFT, right), right)
	t.eq(y.player.condition.damage_taken, mark, "nothing reaches the driver from the far side")
	_done(y)

# ------------------------------------------------------------------ phase 7

func test_the_roll_is_the_same_every_time_and_scarce() -> void:
	t.check(VehicleSpawner.supported("everglades") and VehicleSpawner.supported("badlands") and not VehicleSpawner.supported("perimeter"), "found vehicles in Everglades and Badlands")
	t.eq(VehicleSpawner.roll("perimeter", 3).size(), 0, "other maps get none")
	var worst_fuel := 0.0
	var locked := 0
	var total := 0
	for raid in range(1, 41):
		var a := VehicleSpawner.roll("everglades", raid)
		var b := VehicleSpawner.roll("everglades", raid)
		t.eq(JSON.stringify(a), JSON.stringify(b), "raid %d rolls the same twice" % raid)
		t.check(a.size() >= 2 and a.size() <= 4, "raid %d: two to four vehicles (%d)" % [raid, a.size()])
		var seen := {}
		for e: Dictionary in a:
			t.check(not seen.has(e.site.id), "no site used twice")
			seen[e.site.id] = true
			worst_fuel = maxf(worst_fuel, e.fuel)
			total += 1
			if e.locked:
				locked += 1
				t.check(e.key_tag != "", "a locked one has a key tag")
	t.check(worst_fuel <= 0.35 * 60.0 + 0.01, "found vehicles hold little fuel (%.1f L at most)" % worst_fuel)
	t.check(locked > total / 4 and locked < total * 3 / 4, "about half are locked (%d of %d)" % [locked, total])
	t.check(JSON.stringify(VehicleSpawner.roll("everglades", 1)) != JSON.stringify(VehicleSpawner.roll("everglades", 2)), "raids differ")

func test_a_rolled_vehicle_is_built_as_rolled() -> void:
	var seen_wreck := false
	var seen_missing := false
	for raid in range(1, 60):
		for e: Dictionary in VehicleSpawner.roll("everglades", raid):
			var v := VehicleSpawner.build(e)
			t.check(v != null and v.state.fuel_l <= v.state.fuel_capacity(), "built within its tank")
			t.eq(v.access.locked, bool(e.locked), "lock as rolled")
			for id: String in e.parts:
				if float(e.parts[id]) < 0.0:
					seen_missing = true
					t.check(not v.state.installed(id) and String(v.state.slot(id).item) != "", "%s is missing as rolled" % id)
				else:
					t.check(is_equal_approx(v.state.condition(id), float(e.parts[id])), "%s condition as rolled" % id)
			if v.state.condition("chassis") < 0.3:
				seen_wreck = true
			if float(e.can) > 0.0:
				t.eq(v.cargo.count_of("fuel_gasoline"), 1, "a can in the back")
			v.free()
	t.check(seen_wreck and seen_missing, "some are wrecks and some lack parts")

func test_sites_need_ground_room_and_dry_land() -> void:
	var y: Yard = await _yard()
	var site := {"id": "t", "at": [40.0, 40.0], "yaw": 30.0}
	var v := Vehicle.create(ID)
	y.add_child(v)
	t.check(VehicleSpawner.place(y.get_world_3d(), v, site) != null, "open road takes it")
	var wall := Course.slab(y, Vector3(1, 4, 8), Vector3(42.0, 2.0, 40), "concrete")
	await y.tick(2)
	t.check(VehicleSpawner.place(y.get_world_3d(), v, site) == null, "a wall in the way refuses it")
	wall.queue_free()
	await y.tick(2)
	t.check(VehicleSpawner.place(y.get_world_3d(), v, {"id": "t", "at": [900.0, 900.0], "yaw": 0.0}) == null, "no ground, no vehicle")
	_done(y)

func test_everglades_has_room_for_its_vehicles() -> void:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	var cond := Raid.roll_conditions(4, [], "everglades")
	cond["vehicles"] = true
	r.setup(cond)
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 180000:
		await t.get_tree().process_frame
	t.check(r.started, "the raid started")
	var rolled := VehicleSpawner.roll("everglades", 4)
	var fits := 0
	for site: Dictionary in VehicleSpawner.config("everglades").sites:
		var probe := Vehicle.create(ID)
		r.add_child(probe)
		if VehicleSpawner.place(r.get_world_3d(), probe, site) != null:
			fits += 1
		r.remove_child(probe)
		probe.free()
	t.check(fits >= 3, "most of the highway sites take a vehicle (%d of 7)" % fits)
	t.check(r.spawned_vehicles.size() >= 1, "at least one vehicle stands on the road (%d of %d rolled)" % [r.spawned_vehicles.size(), rolled.size()])
	for v in r.spawned_vehicles:
		t.check(v.is_inside_tree() and v.global_position.y > -5.0, "it stands on the ground")
	var exits := 0
	for e: ExtractionPoint in t.get_tree().get_nodes_in_group("extractions"):
		if e.vehicle_ok:
			exits += 1
	t.check(exits >= 1, "a highway roadblock takes vehicles (%d)" % exits)
	t.remove_child(r)
	r.queue_free()

func test_a_vehicle_leaves_only_by_an_exit_that_takes_one() -> void:
	var y: Yard = await _yard(true)
	var ex := ExtractionPoint.new()
	y.add_child(ex)
	ex.setup("test", "Test", Vector3.ZERO)
	t.eq(ex.vehicle_blocker(y.car), "Vehicles cannot leave here", "a foot exit refuses it")
	ex.vehicle_ok = true
	t.eq(ex.vehicle_blocker(y.car), "", "a roadblock accepts a sound car")
	y.car.state.fuel_l = 0.0
	t.eq(ex.vehicle_blocker(y.car), "The vehicle is out of fuel", "not an empty one")
	y.car.state.fuel_l = 10.0
	y.car.state.damage("chassis", 1.0)
	t.eq(ex.vehicle_blocker(y.car), "The vehicle is wrecked", "nor a wreck")
	y.car.state.parts.chassis.condition = 1.0
	y.player.board(y.car)
	t.eq(ex.departing_vehicle(y.player), y.car, "the driver takes it with them")
	y.player.leave_vehicle(true)
	t.eq(ex.departing_vehicle(y.player), null, "on foot they do not")
	_done(y)

func test_a_vehicle_driven_out_is_kept_and_a_lost_one_is_gone() -> void:
	Profile.new_profile()
	Profile.save_path = "user://test_vehicle_%d.json" % OS.get_process_id()
	var car := Vehicle.create(ID)
	car.state.fuel_l = 22.0
	car.state.parts.engine.condition = 0.6
	var brought := {"uid": "", "type": ID, "data": car.to_dict()}
	# A found one, driven out: kept in the free bay.
	Profile.begin_raid()
	var result := {"outcome": "extracted", "vehicle": brought, "kills": {}}
	Profile.apply_raid_result(result)
	t.eq(Profile.vehicles.size(), 1, "it is in the garage")
	t.check(result.has("vehicle_kept"), "the results say so")
	var uid: String = Profile.vehicles[0].uid
	t.check(is_equal_approx(float(Profile.vehicles[0].data.state.fuel), 22.0), "with the fuel it had")
	# A second one has nowhere to go.
	Profile.begin_raid()
	var second := {"outcome": "extracted", "vehicle": brought, "kills": {}}
	Profile.apply_raid_result(second)
	t.eq(Profile.vehicles.size(), 1, "one bay holds one vehicle")
	t.check(second.has("vehicle_lost"), "the other is lost, and the results say so")
	# Taking it out and bringing it back updates the same record.
	t.check(VehicleGarage.select(Profile, uid), "chosen to deploy")
	Profile.begin_raid()
	t.eq(Profile.deployed_vehicle, uid, "it is the one out")
	car.state.fuel_l = 7.0
	var back := {"outcome": "extracted", "vehicle": {"uid": uid, "type": ID, "data": car.to_dict()}, "kills": {}}
	Profile.apply_raid_result(back)
	t.eq(Profile.vehicles.size(), 1, "still one")
	t.check(is_equal_approx(float(Profile.vehicles[0].data.state.fuel), 7.0) and Profile.vehicles[0].uid == uid, "the record is updated, not duplicated")
	t.eq(Profile.deployed_vehicle, "", "nothing is out any more")
	# Not chosen, so not out: it stays home.
	VehicleGarage.select(Profile, "")
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome": "extracted", "kills": {}})
	t.eq(Profile.vehicles.size(), 1, "it was not out, so it stays")
	# Chosen, but left behind in the raid: gone.
	VehicleGarage.select(Profile, uid)
	Profile.begin_raid()
	var left := {"outcome": "extracted", "vehicle": {}, "kills": {}}
	Profile.apply_raid_result(left)
	t.eq(Profile.vehicles.size(), 0, "left behind in the raid, it is gone")
	t.check(left.has("vehicle_lost") and Profile.selected_vehicle == "", "and not chosen any more")
	# Dying and going missing take it too.
	for outcome in ["died", "mia"]:
		VehicleGarage.store(Profile, ID, car.to_dict())
		VehicleGarage.select(Profile, Profile.vehicles[0].uid)
		Profile.begin_raid()
		Profile.apply_raid_result({"outcome": outcome, "vehicle": {}, "kills": {}})
		t.eq(Profile.vehicles.size(), 0, "%s: the vehicle is lost" % outcome)
	car.free()

func test_going_missing_mid_raid_loses_the_vehicle_on_the_next_load() -> void:
	Profile.new_profile()
	Profile.save_path = "user://test_vehicle_%d.json" % OS.get_process_id()
	var car := Vehicle.create(ID)
	VehicleGarage.store(Profile, ID, car.to_dict())
	VehicleGarage.select(Profile, Profile.vehicles[0].uid)
	Profile.begin_raid()
	var disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Profile.save_path))
	t.eq(int(disk.version), Profile.SAVE_VERSION, "saved as the current version")
	t.eq(disk.deployed_vehicle, Profile.vehicles[0].uid, "the save says which one is out")
	Profile.from_dict(disk)
	t.check(Profile.recovered_mia and Profile.vehicles.is_empty(), "resolving the unfinished raid costs the vehicle")
	car.free()

func test_vehicles_survive_a_save_and_old_saves_have_none() -> void:
	Profile.new_profile()
	Profile.save_path = "user://test_vehicle_%d.json" % OS.get_process_id()
	var car := Vehicle.create(ID)
	car.state.fit_mod("roof_rack")
	car.state.paint = "olive"
	VehicleGarage.store(Profile, ID, car.to_dict())
	VehicleGarage.select(Profile, Profile.vehicles[0].uid)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Profile.to_dict()))
	Profile.new_profile()
	Profile.from_dict(d)
	t.eq(Profile.vehicles.size(), 1, "the vehicle is back")
	t.eq(Profile.vehicles[0].data.state.mods.roof, "roof_rack", "with its fittings")
	t.eq(Profile.vehicles[0].data.state.paint, "olive", "and its paint")
	t.eq(Profile.selected_vehicle, Profile.vehicles[0].uid, "and still chosen")
	var old := d.duplicate(true)
	old.erase("vehicles")
	old.erase("selected_vehicle")
	old["version"] = 7
	Profile.new_profile()
	Profile.from_dict(old)
	t.check(Profile.vehicles.is_empty() and Profile.selected_vehicle == "", "a v7 save starts with none")
	d["vehicles"] = [{"uid": "x", "type": "no_such_car", "data": {}}, {"junk": true}]
	Profile.from_dict(d)
	t.check(Profile.vehicles.is_empty(), "unknown or broken records are dropped, not loaded")
	car.free()

# ------------------------------------------------------------------ phase 8

func test_the_garage_desk_is_defined_and_opens_a_panel() -> void:
	var def := BuildDefs.buildable("garage_bay")
	t.check(not def.is_empty(), "the desk exists")
	t.eq(BuildDefs.errors().filter(func(e): return String(e).begins_with("garage_bay")).size(), 0, "and is valid")
	var acts := BuildCaps.interactions(def, {})
	t.check(acts.size() == 1 and acts[0].action == "panel", "using it opens a panel")
	t.check(BuildCaps.panel_text(def, "garage").begins_with("Garage"), "showing the garage")

func test_bays_grow_with_desks_and_work_needs_one() -> void:
	Profile.new_profile()
	t.eq(VehicleGarage.capacity(Profile), 1, "one bay to begin with")
	t.check(not VehicleGarage.service_ready(Profile), "no desk, no workshop")
	var car := Vehicle.create(ID)
	var uid := VehicleGarage.store(Profile, ID, car.to_dict())
	t.eq(VehicleGarage.overhaul(Profile, uid).reason, "Build a garage dispatch desk first", "work is refused")
	_desk(2)
	t.eq(VehicleGarage.capacity(Profile), 3, "each finished desk adds a bay")
	Profile.bunker.instances["desk0"].phase = "under_construction"
	t.eq(VehicleGarage.capacity(Profile), 2, "an unfinished one does not")
	_desk(9)
	t.eq(VehicleGarage.capacity(Profile), 4, "capped at four")
	t.eq(VehicleGarage.store(Profile, ID, car.to_dict(), uid), uid, "storing under the same uid replaces it")
	t.eq(Profile.vehicles.size(), 1, "without a second copy")
	car.free()

func test_overhaul_costs_scrip_and_mends_what_is_fitted() -> void:
	Profile.new_profile()
	_desk()
	var car := Vehicle.create(ID)
	car.state.damage("engine", 0.5)
	car.state.damage("tire_fl", 0.8)
	car.state.parts.battery = {"item": "", "condition": 0.0, "charge": 0.0}
	var uid := VehicleGarage.store(Profile, ID, car.to_dict())
	var cost := VehicleGarage.overhaul_cost(VehicleGarage.record(Profile, uid))
	t.eq(cost, ceili(1.3 * 150.0), "priced by the wear (%d)" % cost)
	Profile.currency = cost - 1
	t.check(not VehicleGarage.overhaul(Profile, uid).ok, "too little scrip")
	Profile.currency = cost + 10
	var r := VehicleGarage.overhaul(Profile, uid)
	t.check(r.ok and Profile.currency == 10, "paid")
	var rec := VehicleGarage.record(Profile, uid)
	t.eq(rec.data.state.parts.engine.condition, 1.0, "the engine is mended")
	t.eq(rec.data.state.parts.battery.item, "", "a missing battery stays missing")
	t.eq(VehicleGarage.overhaul(Profile, uid).reason, "Nothing needs doing", "nothing more to do")
	car.free()

func test_the_garage_refuels_from_the_stash() -> void:
	Profile.new_profile()
	_desk()
	var car := Vehicle.create(ID)
	car.state.fuel_l = 10.0
	var uid := VehicleGarage.store(Profile, ID, car.to_dict())
	t.eq(VehicleGarage.refuel(Profile, uid, 30.0).reason, "No fuel in the stash", "no fuel on hand")
	var can := ItemStack.create(VehicleGarage.FUEL_ITEM)
	can.durability = 20.0
	var can2 := ItemStack.create(VehicleGarage.FUEL_ITEM)
	can2.durability = 20.0
	Profile.stash.add_auto(can)
	Profile.stash.add_auto(can2)
	var r := VehicleGarage.refuel(Profile, uid, 30.0)
	t.check(r.ok and is_equal_approx(r.litres, 30.0), "thirty litres go in")
	t.check(is_equal_approx(float(VehicleGarage.record(Profile, uid).data.state.fuel), 40.0), "the tank reads forty")
	var left := 0.0
	for s: ItemStack in Profile.stash.stacks():
		if s.id == VehicleGarage.FUEL_ITEM:
			left += s.durability
	t.check(is_equal_approx(left, 10.0), "ten litres are left in the cans (%.1f)" % left)
	var rest := VehicleGarage.refuel(Profile, uid, 100.0)
	t.check(rest.ok and is_equal_approx(rest.litres, 10.0), "only what is there goes in")
	car.free()

func test_the_deployed_vehicle_is_built_from_its_record() -> void:
	Profile.new_profile()
	var car := Vehicle.create(ID)
	car.state.fuel_l = 33.0
	car.state.fit_mod("bull_bar")
	car.access.lock_up("whatever")
	var uid := VehicleGarage.store(Profile, ID, car.to_dict())
	t.eq(Profile.deployed_vehicle, "", "nothing deployed before a raid")
	VehicleGarage.select(Profile, uid)
	VehicleGarage.deploy(Profile)
	var v := VehicleGarage.build(VehicleGarage.record(Profile, uid))
	t.check(is_equal_approx(v.state.fuel_l, 33.0) and v.state.has_mod("bull_bar"), "as it was left")
	t.check(v.access.owned and not v.access.locked and v.access.ignition_ready(Profile.loadout), "no key needed for your own")
	t.eq(v.get_meta("garage_uid"), uid, "and it knows which one it is")
	v.free()
	car.free()

func test_the_console_runs_the_garage() -> void:
	Profile.new_profile()
	var c := DevConsole.new()
	t.add_child(c)
	t.check(c.run("garage").begins_with("Garage"), "list by default")
	var car := Vehicle.create(ID)
	VehicleGarage.store(Profile, ID, car.to_dict())
	t.eq(c.run("garage select 1"), "Selected.", "select")
	t.eq(Profile.selected_vehicle, Profile.vehicles[0].uid, "chosen")
	t.eq(c.run("garage mod 1"), "Mods: " + ", ".join((VehicleDB.data().mods as Dictionary).keys()), "lists mods")
	t.eq(c.run("garage overhaul 9"), "Which vehicle? See garage list.", "bad number")
	t.eq(c.run("garage scrap 1"), "Scrapped.", "scrap")
	t.check(Profile.vehicles.is_empty() and Profile.selected_vehicle == "", "gone")
	t.remove_child(c)
	c.free()
	car.free()

# ------------------------------------------------------------------ phase 9

func test_mods_change_the_numbers_and_replace_within_a_category() -> void:
	var car := Vehicle.create(ID)
	var mass := car.mass
	var cap := car.state.fuel_capacity()
	t.check(car.state.fit_mod("extra_tank") and car.state.fuel_capacity() == cap + 20.0, "an auxiliary tank adds twenty litres")
	t.check(car.state.fit_mod("roof_rack"), "a roof rack")
	car.refresh()
	t.check(car.mass > mass, "they weigh something (%.0f kg more)" % (car.mass - mass))
	t.eq(car.cargo.max_weight, 310.0, "the rack raises the load limit")
	t.eq(car.state.mod_blocker("roof_rack"), "Already fitted", "not twice")
	t.eq(car.state.mod_blocker("nonsense"), "Unknown modification", "unknown ones are refused")
	car.state.fuel_l = cap + 20.0
	car.state.strip_mod("tank")
	t.eq(car.state.fuel_l, cap, "taking the tank off leaves only what the original holds")
	t.check(car.state.fit_mod("armor_plates") and car.state.fit_mod("bull_bar"), "different categories sit together")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(car.to_dict()))
	var other := Vehicle.create(ID)
	other.from_dict(saved)
	t.check(other.state.has_mod("armor_plates") and other.state.has_mod("roof_rack"), "they survive a save")
	t.eq(other.cargo.max_weight, 310.0, "and the load limit with them")
	saved.state.mods = {"front": "removed_in_a_patch"}
	other.from_dict(saved)
	t.check(other.state.mods.is_empty(), "a mod that no longer exists is dropped")
	car.free()
	other.free()

func test_armour_and_bull_bar_do_what_they_say() -> void:
	var a := Vehicle.create(ID)
	var b := Vehicle.create(ID)
	b.state.fit_mod("armor_plates")
	a.state.hit(Vector3(0, 0.95, -1.15), 40.0)
	b.state.hit(Vector3(0, 0.95, -1.15), 40.0)
	t.check(b.state.condition("engine") > a.state.condition("engine"), "plates take the hit")
	var c := Vehicle.create(ID)
	var d := Vehicle.create(ID)
	d.state.fit_mod("bull_bar")
	c.state.impact("front", 12.0)
	d.state.impact("front", 12.0)
	t.check(d.state.condition("radiator") > c.state.condition("radiator"), "a bull bar softens a head-on")
	d.state.impact("rear", 12.0)
	c.state.impact("rear", 12.0)
	t.eq(d.state.condition("fuel_tank"), c.state.condition("fuel_tank"), "but not one from behind")
	for v in [a, b, c, d]:
		v.free()

func test_the_garage_fits_mods_and_paint_for_materials() -> void:
	Profile.new_profile()
	_desk()
	var car := Vehicle.create(ID)
	var uid := VehicleGarage.store(Profile, ID, car.to_dict())
	var r := VehicleGarage.fit_mod(Profile, uid, "bull_bar")
	t.check(not r.ok and String(r.reason).begins_with("Missing"), "no materials, no bull bar (%s)" % r.get("reason", ""))
	Profile.stash.add_auto(ItemStack.create("mat_scrap_metal", 6))
	Profile.stash.add_auto(ItemStack.create("mat_hardware", 3))
	r = VehicleGarage.fit_mod(Profile, uid, "bull_bar")
	t.check(r.ok, "fitted")
	t.eq(Profile.stash.count_of("mat_scrap_metal"), 0, "the materials are used")
	t.eq(VehicleGarage.record(Profile, uid).data.state.mods.front, "bull_bar", "and it is on the record")
	t.eq(VehicleGarage.fit_mod(Profile, uid, "bull_bar").reason, "Already fitted", "not twice")
	t.check(not VehicleGarage.set_paint(Profile, uid, "olive").ok, "paint costs paint")
	Profile.stash.add_auto(ItemStack.create("mat_paint", 1))
	t.check(VehicleGarage.set_paint(Profile, uid, "olive").ok, "painted")
	t.eq(VehicleGarage.record(Profile, uid).data.state.paint, "olive", "on the record")
	t.eq(VehicleGarage.set_paint(Profile, uid, "olive").reason, "Already that colour", "not twice")
	t.eq(VehicleGarage.set_paint(Profile, uid, "chartreuse").reason, "Unknown vehicle or paint", "unknown paints are refused")
	car.free()

func test_paint_reaches_the_model() -> void:
	var y: Yard = await _yard()
	var m := y.car.model
	m.apply_paint("olive")
	t.check(m.painted_surfaces() > 0, "the body has paint surfaces (%d)" % m.painted_surfaces())
	var other := Vehicle.create(ID)
	y.add_child(other)
	other.position = Vector3(8, 0.05, 0)
	other.model.apply_paint("factory")
	var green: Color = m._paint_surfaces[0].albedo_color
	var grey: Color = other.model._paint_surfaces[0].albedo_color
	t.check(green.g > green.r and grey.r > 0.6, "olive here, factory there")
	y.car.state.paint = "black"
	await y.tick(3)
	t.check(m._paint_surfaces[0].albedo_color.r < 0.1, "a repaint shows by itself")
	_done(y)

# ------------------------------------------------------------------ phase 10

func test_only_a_passenger_with_an_opening_may_shoot() -> void:
	var y: Yard = await _yard(true)
	t.eq(y.car.firing_blocker("front"), "Nobody aboard", "an empty car")
	y.player.board(y.car, "front")
	t.eq(y.car.firing_blocker("driver"), "Hands on the wheel", "the driver drives")
	t.eq(y.car.firing_blocker("front"), "Nothing to shoot through", "glass and doors are shut")
	y.car.state.damage("window_fr", 1.0)
	t.eq(y.car.firing_blocker("front"), "", "a missing pane is a firing port")
	y.car.state.parts.window_fr.condition = 1.0
	y.car.set_open("door_fr", true)
	t.eq(y.car.firing_blocker("front"), "", "so is an open door")
	_done(y)

func test_rounds_through_an_empty_window_frame_reach_the_occupant() -> void:
	var y: Yard = await _yard(true)
	y.player.board(y.car)
	await y.tick(4)
	var shot := func(point: Vector3) -> float:
		var before: float = y.player.condition.damage_taken
		y.car.apply_ballistic(DamageInfo.ballistic(30.0, 20.0, y.car.to_global(point), Vector3.RIGHT, null, "test"))
		return y.player.condition.damage_taken - before
	var window := Vector3(-0.85, 1.55, 0.1)
	t.eq(shot.call(window), 0.0, "glass in the frame stops it")
	y.car.state.parts.window_fl.condition = 0.0
	t.check(shot.call(window) > 5.0, "an empty frame does not")
	t.eq(shot.call(Vector3(-0.85, 0.7, 0.1)), 0.0, "the door below it does")
	t.eq(shot.call(Vector3(0.85, 1.55, 0.1)), 0.0, "and the far side")
	t.eq(shot.call(Vector3(-0.85, 1.55, 2.5)), 0.0, "and the back of the car")
	y.car.state.fit_mod("window_mesh")
	t.eq(shot.call(window), 0.0, "mesh stops it")
	_done(y)

func test_the_car_takes_bullets_where_they_land() -> void:
	var y: Yard = await _yard()
	var lamp := y.car.state.condition("headlight_l")
	y.car.apply_ballistic(DamageInfo.ballistic(10.0, 5.0, y.car.to_global(Vector3(-0.6, 0.95, -1.99)), Vector3.BACK, null, "test"))
	t.check(y.car.state.condition("headlight_l") < lamp, "a shot at a lamp breaks the lamp")
	_done(y)

func test_a_passengers_shots_do_not_stop_on_their_own_car() -> void:
	var y: Yard = await _yard(true)
	y.player.board(y.car, "front")
	var b := Ballistics.new()
	y.add_child(b)
	await y.tick(3)
	var armour := y.car.state.condition("door_fr") + y.car.state.condition("chassis")
	# From the seat out through the right-hand side, straight into the car's own door.
	var from := y.car.to_global(Vector3(0.4, 1.0, 0.1))
	b.fire(from, Vector3.RIGHT, {"velocity": 600.0, "damage": 20.0, "pen": 5.0}, "test", y.player, from, false)
	await y.tick(20)
	t.eq(y.car.state.condition("door_fr") + y.car.state.condition("chassis"), armour, "its own hull is not in the way of its own shots")
	_done(y)
