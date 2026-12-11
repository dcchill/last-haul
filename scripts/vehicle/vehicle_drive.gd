class_name VehicleDrive
extends RefCounted
## Ray-sprung suspension, tyre forces, engine and automatic gearbox for one Vehicle,
## applied as forces on its rigid body each physics tick. No presentation.

const GRAVITY := 9.8
## Fraction of the contact patch's slip a tyre removes in one tick, below its grip limit.
const GRIP_RESPONSE := 0.55
## Ray stations along the wheel, in radii, so a tyre rolls over a lip instead of snapping.
const PROBES: Array[float] = [-0.75, 0.0, 0.75]
## No wheel pushes harder than this many times its static load.
const LOAD_CLAMP := 5.0
const AIR_DENSITY := 1.2
const STOPPED := 0.5

class Wheel:
	## Top of the suspension travel, in body space.
	var mount := Vector3.ZERO
	var front := false
	var left := false
	var driven := true
	var grounded := false
	## Suspension compression in metres, 0 at full droop.
	var compression := 0.0
	var load := 0.0
	var contact := Vector3.ZERO
	var normal := Vector3.UP
	var surface := "concrete"
	var sliding := false
	var spin := 0.0
	var visual: Node3D = null
	var radius := 0.39

var body: RigidBody3D
var def: Dictionary
var wheels: Array[Wheel] = []
var engine_running := false
## Counts down while the starter turns.
var cranking := 0.0
var rpm := 0.0
## -1 reverse, 0 first gear and up.
var gear := 0
var steer_angle := 0.0
var throttle := 0.0
var brake := 0.0
var flooded := false
var _shift_t := 0.0
var _static_compression := 0.0
var _static_load := 0.0
var _ray := PhysicsRayQueryParameters3D.new()

func _init(b: Vehicle) -> void:
	body = b
	def = b.def
	var w: Dictionary = def.wheels
	var s: Dictionary = def.suspension
	_static_load = float(def.mass) * GRAVITY / 4.0
	_static_compression = minf(_static_load / float(s.stiffness), float(s.travel) * 0.7)
	var top: float = float(w.radius) + float(s.travel) - _static_compression
	for front in [true, false]:
		for left in [true, false]:
			var wh := Wheel.new()
			wh.front = front
			wh.left = left
			wh.driven = def.drivetrain == "awd" or (def.drivetrain == "fwd") == front
			wh.mount = Vector3(float(w.track) * (-0.5 if left else 0.5), top, float(w.wheelbase) * (-0.5 if front else 0.5))
			wh.radius = float(w.radius)
			wheels.append(wh)
	_ray.collision_mask = Vehicle.WORLD_MASK

## Turns the starter. It catches only if nothing in the state stands in the way.
func start_engine() -> void:
	var v := body as Vehicle
	if engine_running or cranking > 0.0 or flooded or not v.state.can_crank():
		return
	cranking = float(def.engine.start_seconds) * v.state.start_time_mult()
	v.wake()

func stop_engine() -> void:
	engine_running = false
	cranking = 0.0

func grounded_count() -> int:
	var n := 0
	for w in wheels:
		if w.grounded:
			n += 1
	return n

## Fuel, battery, heat and wear for one tick, and the starter. Runs even while asleep.
func step_state(dt: float) -> void:
	var v := body as Vehicle
	var state := v.state
	if cranking > 0.0:
		cranking -= dt
		if cranking <= 0.0:
			engine_running = state.start_blocker() == ""
	if engine_running and state.stall_reason() != "":
		stop_engine()
	state.tick(dt, {"running": engine_running, "cranking": cranking > 0.0, "lights": v.lights_on,
		"effort": throttle, "load": v.cargo_mass / float(def.cargo.max_kg), "speed": v.forward_speed(),
		"offroad": _soft_wheels() >= 2, "braking": brake > 0.0 and not v.sleeping})

func _soft_wheels() -> int:
	var n := 0
	for w in wheels:
		if w.grounded and VehicleDB.surface(w.surface).get("offroad", false):
			n += 1
	return n

func step(dt: float, input: VehicleInput) -> void:
	var xf := body.global_transform
	var speed := (body as Vehicle).forward_speed()
	_update_water(xf)
	_probe(xf)
	_suspend(dt, xf)
	var drive_force := _powertrain(dt, input, speed)
	_steer(dt, input, speed)
	_tyres(dt, xf, input, drive_force)
	_resist(xf)
	_present(dt, speed)

# ------------------------------------------------------------------ ground contact

func _probe(xf: Transform3D) -> void:
	var space := body.get_world_3d().direct_space_state
	var down := -xf.basis.y
	var forward := -xf.basis.z
	var travel: float = def.suspension.travel
	var state := (body as Vehicle).state
	_ray.exclude = [body.get_rid()]
	for i in wheels.size():
		var w := wheels[i]
		var radius: float = float(def.wheels.radius) * state.wheel_radius(i)
		w.radius = radius
		var top := xf * w.mount
		var best := INF
		w.grounded = false
		for station in PROBES:
			var offset := station * radius
			var drop := sqrt(radius * radius - offset * offset)
			var from := top + forward * offset - down * radius
			_ray.from = from
			_ray.to = top + forward * offset + down * (travel + drop)
			var hit := space.intersect_ray(_ray)
			if hit.is_empty() or (hit.normal as Vector3).dot(-down) < 0.4:
				continue
			# How far the wheel centre can hang below the mount before touching here.
			var hang: float = from.distance_to(hit.position) - radius - drop
			if hang < best:
				best = hang
				w.grounded = true
				w.contact = hit.position
				w.normal = hit.normal
				var col: Object = hit.collider
				w.surface = String(col.get_meta("surface", "concrete")) if col != null else "concrete"
		w.compression = clampf(travel - best, 0.0, travel) if w.grounded else 0.0

func _velocity_at(p: Vector3, com: Vector3) -> Vector3:
	return body.linear_velocity + body.angular_velocity.cross(p - com)

func _suspend(_dt: float, xf: Transform3D) -> void:
	var s: Dictionary = def.suspension
	var com := xf * body.center_of_mass
	var up := xf.basis.y
	var stiffness: float = s.stiffness
	var travel: float = s.travel
	for i in wheels.size():
		var w := wheels[i]
		w.load = 0.0
		if not w.grounded:
			continue
		var closing := -_velocity_at(w.contact, com).dot(w.normal)
		var damping: float = s.damping_bump if closing > 0.0 else s.damping_rebound
		# A tired strut holds less and damps far less.
		var health := (body as Vehicle).state.wheel_spring(i)
		var force := stiffness * lerpf(0.7, 1.0, health) * w.compression + damping * health * closing
		# Bump stop over the last of the travel.
		force += stiffness * 4.0 * maxf(0.0, w.compression - travel * 0.85)
		var other := wheels[i ^ 1]
		force += float(s.anti_roll) * health * (w.compression - (other.compression if other.grounded else 0.0))
		w.load = clampf(force, 0.0, _static_load * LOAD_CLAMP)
		body.apply_force(up * w.load, w.contact - xf.origin)

# ------------------------------------------------------------------ engine and gearbox

func torque_at(r: float) -> float:
	var curve: Array = def.engine.torque_curve
	if r <= float(curve[0][0]):
		return float(curve[0][1])
	for i in range(1, curve.size()):
		if r <= float(curve[i][0]):
			return remap(r, curve[i - 1][0], curve[i][0], curve[i - 1][1], curve[i][1])
	return 0.0

func _ratio(g: int) -> float:
	var t: Dictionary = def.transmission
	return float(t.reverse if g < 0 else t.gears[g]) * float(t.final_drive)

func _rpm_in(g: int, speed: float) -> float:
	return absf(speed) / float(def.wheels.radius) * _ratio(g) * 60.0 / TAU

## Chooses direction, brake and gear from the input. Returns the total drive force.
func _powertrain(dt: float, input: VehicleInput, speed: float) -> float:
	var t := input.throttle if input != null else 0.0
	var want := absf(t)
	var reverse := gear < 0
	brake = 0.0
	if t > 0.0 and speed < -STOPPED or t < 0.0 and speed > STOPPED:
		brake = want
		want = 0.0
	elif t != 0.0:
		reverse = t < 0.0
	elif absf(speed) < STOPPED:
		brake = 1.0
	if input == null:
		brake = 1.0
	if not engine_running:
		# A dead engine drives nothing; the pedal that would pull away holds instead.
		if absf(speed) < STOPPED:
			brake = 1.0
		want = 0.0
	throttle = move_toward(throttle, want, dt * (3.0 if want > throttle else 8.0))
	if want == 0.0:
		throttle = 0.0
	if reverse:
		gear = -1
	elif gear < 0:
		gear = 0
	_shift(dt, speed)
	if not engine_running:
		rpm = 0.0
		return 0.0
	var e: Dictionary = def.engine
	var converter := lerpf(float(e.idle_rpm), float(e.stall_converter_rpm), throttle)
	rpm = clampf(_rpm_in(gear, speed), converter, float(e.redline_rpm))
	var radius: float = def.wheels.radius
	var gain := _ratio(gear) * float(def.transmission.efficiency) / radius
	if throttle <= 0.0:
		if absf(speed) < STOPPED:
			return 0.0
		return -signf(speed) * float(e.braking_nm) * gain
	if _shift_t > 0.0:
		return 0.0
	var force := torque_at(rpm) * throttle * gain * _governor(speed) * (body as Vehicle).state.power()
	return -force if gear < 0 else force

func _shift(dt: float, speed: float) -> void:
	_shift_t = maxf(0.0, _shift_t - dt)
	if gear < 0 or _shift_t > 0.0:
		return
	var t: Dictionary = def.transmission
	var down: float = lerpf(t.downshift_rpm[0], t.downshift_rpm[1], throttle)
	var up: float = lerpf(t.upshift_rpm[0], t.upshift_rpm[1], throttle)
	var next := gear
	if gear + 1 < (t.gears as Array).size() and _rpm_in(gear, speed) > up and _rpm_in(gear + 1, speed) > down:
		next = gear + 1
	elif gear > 0 and _rpm_in(gear, speed) < down:
		next = gear - 1
	if next != gear:
		gear = next
		_shift_t = float(t.shift_seconds) / maxf(0.35, (body as Vehicle).state.factor("transmission"))

## Rain slicks hard surfaces; the off-road kit bites on soft ones.
func _weather_grip(surf: Dictionary) -> float:
	var v := body as Vehicle
	if surf.get("offroad", false):
		return v.state.mod_mult("offroad_grip_mult")
	return lerpf(1.0, float(VehicleDB.data().world.rain_grip), v.rain_level())

## Fades drive out at the top speed, and lower on soft or broken ground.
func _governor(speed: float) -> float:
	var limit := float(def.reverse_speed_kmh if gear < 0 else def.max_speed_kmh) / 3.6
	if _soft_wheels() >= 2 and gear >= 0:
		limit = minf(limit, float(def.offroad_speed_kmh) * (body as Vehicle).state.mod_mult("offroad_speed_mult") / 3.6)
	return clampf((limit + 0.7 - absf(speed)) / 1.4, 0.0, 1.0)

# ------------------------------------------------------------------ steering and tyres

## Lock narrows with speed to what the tyres could hold, so a held key stays driveable.
func _steer(dt: float, input: VehicleInput, speed: float) -> void:
	var s: Dictionary = def.steering
	var lock := deg_to_rad(float(s.lock_deg))
	var v2 := speed * speed
	if v2 > 1.0:
		lock = minf(lock, atan(float(def.wheels.wheelbase) * float(s.lateral_limit) / v2))
	var target := (input.steer if input != null else 0.0) * lock
	var rate: float = s.rate if absf(target) > absf(steer_angle) else s.return_rate
	steer_angle = move_toward(steer_angle, target, rate * float(deg_to_rad(float(s.lock_deg))) * dt)

func _tyres(dt: float, xf: Transform3D, input: VehicleInput, drive_force: float) -> void:
	var n := grounded_count()
	if n == 0:
		return
	var driven := 0
	for w in wheels:
		if w.driven and w.grounded:
			driven += 1
	var com := xf * body.center_of_mass
	var share := body.mass / n
	var gravity := Vector3.DOWN * GRAVITY * body.gravity_scale
	var brakes: Dictionary = def.brakes
	var held := input == null
	var handbrake := held or input.handbrake
	var state := (body as Vehicle).state
	for i in wheels.size():
		var w := wheels[i]
		if not w.grounded:
			w.sliding = false
			continue
		var heading := -xf.basis.z
		if w.front:
			heading = heading.rotated(xf.basis.y, -steer_angle)
		var forward := heading.slide(w.normal).normalized()
		var side := forward.cross(w.normal)
		var v := _velocity_at(w.contact, com)
		var v_long := v.dot(forward)
		var surf := VehicleDB.surface(w.surface)
		var tyre := state.wheel_grip(i)
		var grip: float = float(surf.grip) * float(def.wheels.grip) * tyre * _weather_grip(surf)
		var limit := grip * w.load

		var lateral := -(v.dot(side) * GRIP_RESPONSE / dt + gravity.dot(side)) * share
		# A pulled handbrake lets the moving tail step out; at rest it only holds.
		if handbrake and not w.front and not held and absf(v_long) > 2.0:
			var tail := limit * float(brakes.handbrake_grip)
			lateral = clampf(lateral, -tail, tail)

		var long := drive_force / driven if w.driven and driven > 0 else 0.0
		var stopping: float = brake * state.brake_factor() * float(brakes.force) * (float(brakes.front_bias) if w.front else 1.0 - float(brakes.front_bias)) * 0.5
		if handbrake and (not w.front or held):
			stopping += float(brakes.handbrake_force) * 0.5
		# A flat drags; its side pulls the car toward it.
		stopping += (float(surf.rolling) + (0.08 if tyre < 0.5 else 0.0)) * w.load
		# Brakes and rolling drag only ever oppose motion, never push past rest.
		var to_rest := -(v_long * GRIP_RESPONSE / dt + gravity.dot(forward)) * share
		if brake > 0.0 or handbrake:
			long += clampf(to_rest, -stopping, stopping)
		else:
			long += -signf(v_long) * minf(stopping, absf(v_long) * share / dt)

		var total := Vector2(lateral, long).length()
		w.sliding = total > limit * 1.001
		if w.sliding:
			var scale := limit * float(def.wheels.slide_grip) / total
			lateral *= scale
			long *= scale
		# Tyre force acts part way up to the centre of mass, which sets how much it rolls.
		var arm := w.contact - xf.origin
		var lift := (com - w.contact).dot(xf.basis.y) * (1.0 - float(def.suspension.roll_influence))
		body.apply_force(side * lateral, arm + xf.basis.y * lift)
		body.apply_force(forward * long, arm)

# ------------------------------------------------------------------ drag and water

func _update_water(xf: Transform3D) -> void:
	var intake := xf * Vector3(0.0, float(def.wading_depth), -float(def.wheels.wheelbase) * 0.5)
	flooded = WaterBody.submersion(body.get_tree(), intake) > 0.0
	if flooded and (engine_running or cranking > 0.0):
		# Drawing in water is not good for an engine.
		if engine_running:
			(body as Vehicle).state.damage("engine", 0.15)
		stop_engine()

func _resist(xf: Transform3D) -> void:
	var v := body.linear_velocity
	body.apply_central_force(-v * v.length() * 0.5 * AIR_DENSITY * float(def.drag_area))
	var depth := WaterBody.submersion(body.get_tree(), xf.origin + xf.basis.y * float(def.body.clearance))
	if depth > 0.0:
		body.apply_central_force(-v * body.mass * 1.6 * minf(depth, 1.0))

# ------------------------------------------------------------------ wheels as drawn

func _present(dt: float, speed: float) -> void:
	var travel: float = def.suspension.travel
	for w in wheels:
		if w.visual == null:
			continue
		w.spin = wrapf(w.spin - speed / w.radius * dt, -PI, PI)
		var hang := travel - w.compression
		w.visual.position = Vector3(w.mount.x, w.mount.y - hang, w.mount.z)
		w.visual.basis = Basis(Vector3.UP, -steer_angle if w.front else 0.0) * Basis(Vector3.RIGHT, w.spin)
