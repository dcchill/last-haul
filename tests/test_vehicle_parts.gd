extends RefCounted
## Components, fuel, battery, heat, wear and damage, then cargo, repairs and recovery.

const Course = preload("res://tools/vehicles/course.gd")
const ID := "suv_utility"

var t

class Yard:
	extends Node3D
	var car: Vehicle
	var player: Player
	var input := VehicleInput.new()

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

	## Holds F long enough for a job of `seconds`.
	func work(seconds: float) -> void:
		Input.action_press("interact")
		await tick(int(seconds * 60.0) + 20)
		Input.action_release("interact")
		await tick(3)

## A parked car on a pad, with a player beside it when `person` is set.
func _yard(person := true) -> Yard:
	Profile.new_profile()
	var y := Yard.new()
	t.add_child(y)
	Course.slab(y, Vector3(300, 1, 300), Vector3(0, -0.5, 0), "asphalt")
	y.car = Vehicle.create(ID)
	y.add_child(y.car)
	y.car.position = Vector3(0, 0.05, 0)
	if person:
		y.player = Player.new()
		# Yard.aim casts from the standing eye, even when the profile defaults to chase view.
		y.player.start_in_first_person = true
		y.player.setup(Profile.loadout, Profile.character)
		y.add_child(y.player)
		y.player.global_position = Vector3(-6, 0.05, 6)
		y.player.loadout.clear()
		var bag := ItemStack.create("bag_frame")
		y.player.loadout.equip("backpack", bag)
	await y.tick(70)
	return y

func _done(y: Yard) -> void:
	t.remove_child(y)
	y.free()

func _give(y: Yard, id: String, n := 1) -> ItemStack:
	var s := ItemStack.create(id, n)
	t.check(y.player.loadout.add_auto(s), "room for %s" % id)
	return s

func _drive(y: Yard) -> void:
	y.car.input = y.input
	y.car.drive.engine_running = true

## Full throttle from rest for `seconds`; returns the speed reached.
func _sprint(y: Yard, seconds: float) -> float:
	_drive(y)
	y.input.throttle = 1.0
	await y.tick(int(seconds * 60.0))
	return y.car.speed_kmh()

func test_state_defaults_and_save() -> void:
	var car := Vehicle.create(ID)
	var st := car.state
	t.eq(st.parts.size(), 25, "every slot is filled")
	for id: String in st.parts:
		t.check(st.installed(id) and st.condition(id) == 1.0, "%s starts healthy" % id)
	t.eq(st.start_blocker(), "", "a fresh car starts")
	t.eq([VehicleState.band_name(1.0), VehicleState.band_name(0.79), VehicleState.band_name(0.49), VehicleState.band_name(0.1), VehicleState.band_name(0.0)], ["healthy", "worn", "damaged", "critical", "broken"], "condition bands")
	st.damage("engine", 0.6)
	st.parts.tire_fl = {"item": "", "condition": 0.0, "charge": 0.0}
	st.fuel_l = 12.5
	car.access.lock_up("abc")
	car.cargo.add_auto(ItemStack.create("veh_tire"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(car.to_dict()))
	var other := Vehicle.create(ID)
	other.from_dict(saved)
	t.check(is_equal_approx(other.state.condition("engine"), 0.4) and not other.state.installed("tire_fl"), "parts survive a save")
	t.eq(other.state.fuel_l, 12.5, "fuel survives")
	t.eq(other.cargo.count_of("veh_tire"), 1, "cargo survives")
	t.eq(other.cargo_mass, 22.0, "and weighs on the car")
	t.check(other.access.locked, "access survives")
	car.free()
	other.free()

func test_fuel() -> void:
	var car := Vehicle.create(ID)
	var st := car.state
	var burned := func(ctx: Dictionary) -> float:
		st.fuel_l = 60.0
		st.tick(60.0, ctx)
		return 60.0 - st.fuel_l
	var idle: float = burned.call({"running": true})
	var road: float = burned.call({"running": true, "effort": 1.0})
	var rough: float = burned.call({"running": true, "effort": 1.0, "offroad": true})
	var laden: float = burned.call({"running": true, "effort": 1.0, "offroad": true, "load": 1.0})
	t.check(absf(idle - 0.08) < 0.005 and absf(road - 0.35) < 0.01, "idle and road rates (%.3f, %.3f)" % [idle, road])
	t.check(rough > road and laden > rough, "rough ground and weight cost more")
	t.eq(burned.call({}), 0.0, "a stopped engine burns nothing")
	st.damage("fuel_tank", 0.85)
	t.check(burned.call({}) > 0.9, "a holed tank leaks while parked")
	st.fuel_l = 0.0
	t.eq(st.start_blocker(), "It is out of fuel.", "no fuel, no start")
	car.free()

func test_battery_and_heat() -> void:
	var car := Vehicle.create(ID)
	var st := car.state
	for i in 1500:
		st.tick(1.0, {"lights": true})
	t.check(not st.can_crank() and st.start_blocker() == "The battery is flat.", "lamps left on drain it (%.0f)" % st.battery_units())
	st.parts.battery.charge = 0.5
	st.tick(60.0, {"running": true})
	t.check(st.parts.battery.charge > 0.6, "the running engine charges it")
	var settle := func(radiator: float) -> float:
		st.parts.radiator.condition = radiator
		st.parts.engine.condition = 1.0
		st.temp_c = 16.0
		for i in 400:
			st.tick(1.0, {"running": true, "effort": 1.0, "speed": 8.0})
			st.fuel_l = 60.0
			if st.stall_reason() != "":
				break
		return st.temp_c
	var healthy: float = settle.call(1.0)
	t.check(healthy > 60.0 and not st.overheating(), "a sound radiator holds hard driving (%.0f C)" % healthy)
	t.check(st.condition("engine") > 0.99, "with only ordinary wear to the engine")
	var holed: float = settle.call(0.4)
	t.check(holed > float(car.def.cooling.cutout), "a damaged one boils (%.0f C)" % holed)
	t.check(st.condition("engine") < 0.8 and st.stall_reason() == "heat", "which hurts the engine and stops it")
	car.free()

func test_impacts_and_bullets_find_their_part() -> void:
	var car := Vehicle.create(ID)
	var st := car.state
	t.eq(Vehicle.impact_zone(Vector3(0, 0, 9)), "front", "stopped from ahead")
	t.eq(Vehicle.impact_zone(Vector3(8, 1, 0)), "left", "struck on the left")
	st.impact("front", 2.5)
	t.eq(st.condition("radiator"), 1.0, "a nudge does nothing")
	st.impact("front", 14.0)
	t.check(st.condition("radiator") < 0.6 and st.condition("headlight_l") == 0.0, "a front crash takes the radiator and lamps")
	t.check(st.condition("fuel_tank") == 1.0 and st.condition("door_rl") == 1.0, "and not the back or sides")
	st = VehicleState.new(car.def)
	st.hit(Vector3(-0.8, 0.4, -1.31), 40.0)
	t.check(st.condition("tire_fl") < 1.0 and st.condition("tire_fr") == 1.0, "a round in one tyre")
	st.hit(Vector3(-0.8, 0.4, -1.31), 220.0)
	t.eq(st.condition("tire_fl"), 0.0, "more flattens it")
	st.hit(Vector3(0.78, 1.5, 0.78), 20.0)
	t.check(st.condition("window_rr") > 0.5, "a weak blow only marks the rear glass")
	st.hit(Vector3(0.78, 1.5, 0.78), 40.0)
	t.eq(st.condition("window_rr"), 0.0, "a heavy one shatters it")
	car.free()

func test_driving_into_a_wall() -> void:
	var y := await _yard(false)
	Course.slab(y, Vector3(12, 4, 1), Vector3(0, 2, -45), "concrete")
	await _sprint(y, 5.0)
	var st := y.car.state
	t.check(st.condition("radiator") < 0.8, "the wall reached the radiator (%.2f)" % st.condition("radiator"))
	t.check(st.condition("fuel_tank") == 1.0 and st.condition("door_rr") == 1.0, "but not the far end")
	_done(y)

func test_part_condition_changes_the_drive() -> void:
	var y := await _yard(false)
	var sound := await _sprint(y, 5.0)
	_done(y)
	y = await _yard(false)
	y.car.state.parts.engine.condition = 0.3
	var weak := await _sprint(y, 5.0)
	t.check(weak < sound * 0.85, "a damaged engine is slower (%.0f against %.0f km/h)" % [weak, sound])
	_done(y)
	var stops: Array[float] = []
	for brakes in [1.0, 0.1]:
		y = await _yard(false)
		y.car.state.parts.brakes.condition = brakes
		await _sprint(y, 4.0)
		var from := y.car.position
		y.input.throttle = -1.0
		var ticks := 0
		while y.car.forward_speed() > 0.3 and ticks < 900:
			await y.tick()
			ticks += 1
		stops.append(y.car.position.distance_to(from))
		_done(y)
	t.check(stops[1] > stops[0] * 1.5, "worn brakes stop longer (%.1f against %.1f m)" % [stops[1], stops[0]])
	y = await _yard(false)
	y.car.state.parts.tire_fl.condition = 0.0
	y.car.refresh()
	await _sprint(y, 4.0)
	t.check(y.car.position.x < -0.3, "a flat front left pulls left (x=%.2f)" % y.car.position.x)
	t.check(y.car.model._wheel_meshes[0].scale.x < 0.9, "and shows")
	_done(y)

func test_resources_stop_the_engine() -> void:
	var y := await _yard(false)
	_drive(y)
	y.car.state.fuel_l = 0.002
	y.input.throttle = 1.0
	await y.tick(120)
	t.check(not y.car.drive.engine_running, "it dies when the fuel runs out")
	y.car.drive.start_engine()
	await y.tick(150)
	t.check(not y.car.drive.engine_running, "and will not catch again")
	y.car.state.fuel_l = 5.0
	y.car.state.parts.battery.charge = 0.0
	y.car.drive.start_engine()
	t.check(y.car.drive.cranking <= 0.0, "a flat battery does not turn it")
	_done(y)

func test_compatibility() -> void:
	var car := Vehicle.create(ID)
	t.check(VehicleService.compatible(car, "tire_fl", ItemStack.create("veh_tire")), "its own wheel fits")
	t.check(not VehicleService.compatible(car, "tire_fl", ItemStack.create("veh_battery")), "a battery is not a wheel")
	ItemDB.items["test_heavy_tire"] = {"name": "Heavy Wheel", "category": "vehicle", "w": 2, "h": 2, "weight": 40.0, "vehicle_part": {"part": "tire", "sizes": ["heavy"]}}
	ItemDB.items["test_diesel"] = {"name": "Diesel Engine", "category": "vehicle", "w": 4, "h": 3, "weight": 120.0, "vehicle_part": {"part": "engine", "sizes": ["medium"], "fuel": "diesel"}}
	t.check(not VehicleService.compatible(car, "tire_fl", ItemStack.create("test_heavy_tire")), "wrong size")
	t.check(not VehicleService.compatible(car, "engine", ItemStack.create("test_diesel")), "wrong fuel")
	ItemDB.items.erase("test_heavy_tire")
	ItemDB.items.erase("test_diesel")
	car.free()

func test_cargo_weight_and_transfers() -> void:
	var y := await _yard()
	var car := y.car
	var loadout := y.player.loadout
	for i in 11:
		t.check(car.cargo.add_auto(ItemStack.create("veh_tire")), "wheel %d fits" % i)
	t.eq(car.cargo_mass, 242.0, "the load is on the car")
	t.eq(car.mass, float(car.def.mass) + 242.0, "and in its mass")
	var heavy := ItemStack.create("veh_tire")
	t.check(not car.cargo.can_fit(heavy) and not car.cargo.add_auto(heavy), "250 kg is the limit")
	t.check(car.cargo.find_space(heavy).is_empty(), "even with cells free")
	t.check(car.cargo.add_auto(ItemStack.create("mat_hardware", 20)), "light things still go in")
	# A bag stowed in the back cannot be used to carry more than the car may.
	car.cargo.remove(car.cargo.stacks()[0])
	var bag := ItemStack.create("bag_frame")
	t.check(car.cargo.add_auto(bag), "an empty bag")
	t.check(not bag.contents.add_auto(ItemStack.create("mat_scrap_metal", 10)), "filling it respects the limit")
	car.cargo.remove(bag)
	t.check(bag.contents.add_auto(ItemStack.create("mat_scrap_metal", 10)), "taken out, it is free again")
	# Moving something already aboard is not new weight.
	var e: Dictionary = car.cargo.entries[0]
	t.check(car.cargo.can_place(e.stack, e.pos, e.rot), "rearranging is allowed")
	# The inventory screen's own quick move, both ways.
	car.cargo.clear()
	t.eq(car.cargo_mass, 0.0, "unloading lightens it")
	var part := _give(y, "veh_battery")
	var panel := InventoryPanel.new()
	y.add_child(panel)
	panel.setup(loadout, "raid")
	panel.set_other(car.cargo, "Cargo")
	await y.tick(3)
	t.eq(panel._limit.text, "0.0 / 250 kg", "the screen shows the weight limit")
	loadout.remove_stack(part)
	car.cargo.add_auto(part)
	panel._take_all()
	t.eq([car.cargo.count_of("veh_battery"), loadout.count_item("veh_battery")], [0, 1], "moved once, not copied")
	_done(y)

func test_field_work() -> void:
	var y := await _yard()
	var car := y.car
	var st := car.state
	var loadout := y.player.loadout
	st.parts.tire_fl.condition = 0.0
	var point: VehiclePartPoint = car.get_node("Part_tire_fl")
	await y.aim(Vector3(-2.2, 0.05, -1.31), point.position)
	t.check(y.player.focus == point, "can aim at a wheel (got %s)" % y.player.focus)
	t.check(y.player.focus_prompt.contains("broken"), y.player.focus_prompt)
	t.eq(VehicleService.plan(car, "tire_fl", loadout).verb, "", "nothing to do it with")
	_give(y, "tool_vehicle")
	_give(y, "mat_fabric", 2)
	await y.work(float(VehicleService.plan(car, "tire_fl", loadout).seconds))
	t.check(is_equal_approx(st.condition("tire_fl"), 0.4), "patched (%.2f)" % st.condition("tire_fl"))
	t.eq(loadout.count_item("mat_fabric"), 1, "for one patch")
	VehicleService.perform(car, "tire_fl", loadout)
	t.check(is_equal_approx(st.condition("tire_fl"), 0.7), "a field patch stops at 70%")
	t.eq(VehicleService.plan(car, "tire_fl", loadout).verb, "", "and goes no further")
	# A good spare is a better job than more patching.
	_give(y, "veh_tire")
	t.eq(VehicleService.plan(car, "tire_fl", loadout).verb, "replace", "swap the wheel")
	t.check(VehicleService.perform(car, "tire_fl", loadout), "swapped")
	t.eq(st.condition("tire_fl"), 1.0, "new wheel on")
	var old := loadout.find_stack(func(s): return s.id == "veh_tire")
	t.check(old != null and is_equal_approx(old.durability, 70.0), "the old one comes off with its wear")
	t.eq(loadout.count_item("veh_tire"), 1, "one wheel in hand, one on the car")
	# Off and on again.
	t.check(VehicleService.perform(car, "tire_rr", loadout, "field", true), "wheel off")
	t.check(not st.installed("tire_rr"), "slot empty")
	t.eq(loadout.count_item("veh_tire"), 2, "and carried")
	t.check(not VehicleService.perform(car, "tire_rr", loadout, "field", true), "nothing left to take")
	t.check(VehicleService.perform(car, "tire_rr", loadout), "and back on")
	t.eq(loadout.count_item("veh_tire"), 1, "using one up")
	# Garage work is refused in the field.
	st.parts.transmission.condition = 0.3
	t.check(String(VehicleService.plan(car, "transmission", loadout).why).contains("garage"), "gearbox needs a garage")
	t.check(not VehicleService.perform(car, "transmission", loadout, "field", true), "and cannot be pulled here")
	st.parts.engine.condition = 0.1
	_give(y, "mat_hardware", 4)
	_give(y, "mat_scrap_metal", 3)
	t.check(not VehicleService.perform(car, "engine", loadout), "a critical engine is past roadside work")
	st.parts.engine.condition = 0.3
	t.check(VehicleService.perform(car, "engine", loadout) and is_equal_approx(st.condition("engine"), 0.6), "a damaged one is not")
	t.check(VehicleService.perform(car, "engine", loadout, "garage") and is_equal_approx(st.condition("engine"), 0.9), "a garage goes further")
	st.parts.chassis.condition = 0.0
	t.eq(VehicleService.plan(car, "engine", loadout, "garage").why, "Wrecked beyond repair", "a wreck is a wreck")
	_done(y)

func test_a_lock_covers_doors_and_glass() -> void:
	var y := await _yard()
	_give(y, "tool_vehicle")
	y.car.access.lock_up("x")
	t.eq(VehicleService.plan(y.car, "window_fl", y.player.loadout, "field", true).why, "Locked", "no unscrewing a locked car's glass")
	t.eq(VehicleService.plan(y.car, "tire_fl", y.player.loadout, "field", true).verb, "remove", "wheels are outside it")
	_done(y)

func test_a_hold_keeps_its_job() -> void:
	var y := await _yard()
	_give(y, "tool_vehicle")
	y.car.state.parts.tire_fl.condition = 0.5
	_give(y, "mat_fabric")
	var point: VehiclePartPoint = y.car.get_node("Part_tire_fl")
	await y.aim(Vector3(-2.2, 0.05, -1.31), point.position)
	Input.action_press("sprint")
	Input.action_press("interact")
	await y.tick(30)
	Input.action_release("sprint")
	await y.work(float(VehicleService.plan(y.car, "tire_fl", y.player.loadout, "field", true).seconds))
	t.check(not y.car.state.installed("tire_fl"), "the wheel still comes off after sprint is let go")
	_done(y)

func test_removal_without_room_keeps_the_part() -> void:
	var y := await _yard()
	var loadout := y.player.loadout
	_give(y, "tool_vehicle")
	while loadout.add_auto(ItemStack.create("mat_hardware", 20)):
		pass
	t.check(not VehicleService.perform(y.car, "tire_fl", loadout, "field", true), "nowhere to put it")
	t.check(y.car.state.installed("tire_fl"), "so it stays on")
	_done(y)

func test_hood_gives_the_engine_bay() -> void:
	var y := await _yard()
	var car := y.car
	var point: VehiclePartPoint = car.get_node("Part_battery")
	await y.aim(Vector3(-2.0, 0.05, -1.4), point.position)
	t.check(y.player.focus != point, "shut away under the hood")
	car.set_open("hood", true)
	await y.aim(Vector3(-2.0, 0.05, -1.4), point.position)
	t.check(y.player.focus == point, "reachable once it is up (got %s)" % y.player.focus)
	car.drive.engine_running = true
	t.eq(VehicleService.plan(car, "battery", y.player.loadout, "field", true).why, "Stop the engine first", "not with it running")
	_done(y)

func test_refuelling() -> void:
	var y := await _yard()
	var car := y.car
	var loadout := y.player.loadout
	car.state.fuel_l = 50.0
	var diesel := _give(y, "fuel_diesel")
	car.set_open("fuel_flap", true)
	var cap: VehicleInteractPoint = car.get_node("Point_fuel_flap")
	await y.aim(Vector3(-2.2, 0.05, 1.93), cap.position)
	t.check(y.player.focus == cap and y.player.focus_prompt.contains("not diesel"), y.player.focus_prompt)
	t.eq(VehicleService.refuel(car, loadout), 0.0, "the wrong fuel is refused")
	var can := _give(y, "fuel_gasoline")
	await y.tick(3)
	await y.work(VehicleService.POUR_SECONDS * y.player.character.mod("service_time_mult"))
	t.eq(car.state.fuel_l, 60.0, "filled")
	t.eq(can.durability, 10.0, "the can keeps the rest")
	t.eq(diesel.durability, 20.0, "the diesel untouched")
	t.eq(ItemStack.from_dict(can.to_dict()).durability, 10.0, "and remembers it")
	_done(y)

func test_cargo_point() -> void:
	var y := await _yard()
	var point: VehicleInteractPoint = y.car.get_node("Point_cargo")
	await y.aim(Vector3(0, 0.05, 3.7), point.position)
	t.check(y.player.focus != point, "shut behind the tailgate")
	y.car.set_open("tailgate", true)
	await y.aim(Vector3(0, 0.05, 3.7), point.position)
	t.check(y.player.focus == point, "reachable with it up (got %s)" % y.player.focus)
	t.check(y.player.focus_prompt.begins_with("Open cargo"), y.player.focus_prompt)
	_done(y)

func test_righting_a_rolled_car() -> void:
	var y := await _yard()
	var car := y.car
	var p := y.player
	car.global_transform = Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 1.2, 0))
	car.refresh()
	await y.tick(150)
	t.check(car.is_tipped(), "on its side")
	p.global_position = Vector3(0, 0.05, 5.0)
	t.check(car.recovery_blocker(p).begins_with("Needs"), "needs the winch: " + car.recovery_blocker(p))
	_give(y, "tool_recovery")
	t.eq(car.recovery_blocker(p), "", "and then it can be done")
	var before := car.global_position
	var health := car.state.condition("chassis")
	var tail := car.global_transform * Vector3(0, 0.9, 2.1)
	await y.aim(car.to_local(Vector3(tail.x, 0.05, tail.z + 1.5)), car.to_local(tail))
	t.check(p.focus != null and p.focus_prompt == "Right the vehicle", "aimed anywhere on it, it offers to right it (got %s: %s)" % [p.focus, p.focus_prompt])
	await y.work(float(VehicleDB.data().recovery.seconds) * p.character.mod("service_time_mult"))
	await y.tick(60)
	t.check(not car.is_tipped() and car.global_basis.y.y > 0.98, "back on its wheels")
	t.check(car.global_position.distance_to(before) < 2.5, "where it lay")
	t.eq(car.state.condition("chassis"), health, "setting it down is not a crash")
	_done(y)

func test_no_righting_through_walls() -> void:
	var y := await _yard()
	var car := y.car
	_give(y, "tool_recovery")
	car.global_transform = Transform3D(Basis(Vector3.FORWARD, PI), Vector3(0, 2.0, 0))
	car.refresh()
	await y.tick(150)
	var at := car.global_position
	for x in [-1.4, 1.4]:
		Course.slab(y, Vector3(0.3, 4, 12), at + Vector3(x, 1.5, 0), "concrete")
	Course.slab(y, Vector3(6, 0.3, 12), Vector3(at.x, at.y + 1.7, at.z), "concrete")
	await y.tick(3)
	t.check(car.find_recovery_pose() == null, "no room under a low ceiling")
	t.eq(car.recovery_blocker(y.player), "No room to right it here", "and it says so")
	t.check(car.global_position.distance_to(at) < 0.05, "nothing moved")
	_done(y)
