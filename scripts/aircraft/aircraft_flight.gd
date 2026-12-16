class_name AircraftFlight
extends RefCounted
## The flight model: rotor speed, thrust, attitude control, drag and the assists, solved as
## forces and torques on the aircraft's rigid body once a physics tick. A simcade force model,
## not an aerodynamic simulation: rates and limits come from data/aircraft.json and the same
## numbers serve a player and an AI pilot. Holds no presentation.

const GRAVITY := 9.8
const AIR_DENSITY := 1.15

var body: RigidBody3D
var def: Dictionary
var f: Dictionary
var state: AircraftState
## Rotor speed, 0 stopped .. 1 flight rpm.
var rpm := 0.0
var engine_on := false
## Manual collective setting, a fraction of the thrust available.
var collective := 0.0
## Thrust asked of the rotor this tick, as a fraction of its maximum, for fuel and sound.
var load_frac := 0.0
var thrust_n := 0.0
## Height of the skids over whatever is below, metres. INF when nothing is in range.
var agl := INF
var ground_point := Vector3.ZERO
var ground_normal := Vector3.UP
var grounded := false
## World-space wind, m/s, and a 0..1 gust strength.
var wind := Vector3.ZERO
var turbulence := 0.0
## Highest the rotor can lift to on this map (world y) and the map's operating rectangle.
var ceiling_y := INF
var ceiling_agl := INF
var area := Rect2()
## A height sampler for the ground below (terrain.height_at), used beyond the ray's reach.
var height_sampler: Callable
## Set while the aircraft is near or past the operating area's edge, for the HUD.
var edge_warning := ""
var ceiling_warning := false
## Metres left below the ceiling (negative above it), INF when there is none.
var ceiling_room := INF

var _target_pitch := 0.0
var _target_bank := 0.0
var _hold_y := NAN
var _gust := FastNoiseLite.new()
var _t := 0.0
var _skip: Array[RID] = []

func _init(b: RigidBody3D, d: Dictionary, s: AircraftState) -> void:
	body = b
	def = d
	f = d.get("flight", {})
	state = s
	_gust.seed = 9011
	_gust.frequency = 0.35
	_gust.fractal_octaves = 2
	_skip = [b.get_rid()]

# ------------------------------------------------------------------ engine

func flight_ready() -> bool:
	return engine_on and rpm >= float(f.ready_rpm)

func start_engine() -> String:
	var why := state.transition_blocker(AircraftState.STARTUP)
	if why != "":
		return why
	engine_on = true
	state.set_lifecycle(AircraftState.STARTUP)
	return ""

func stop_engine() -> void:
	if not engine_on:
		return
	engine_on = false
	if state.lifecycle in [AircraftState.STARTUP, AircraftState.READY]:
		state.set_lifecycle(AircraftState.SHUTDOWN)

## Rotor speed follows the engine up and down; a failed engine leaves the rotor to the
## airflow of a descent (autorotation), which holds it partway.
func _spool(dt: float) -> void:
	var target := 0.0
	var starved := state.fuel_l <= 0.0
	if engine_on and not state.engine_failed and not starved:
		target = 1.0
	else:
		engine_on = engine_on and not starved and not state.engine_failed
		var descent := -body.linear_velocity.y
		if not grounded:
			target = clampf(descent / 11.0, 0.0, 0.82)
	var rate := 1.0 / float(f.spool_up_s) if target > rpm else 1.0 / float(f.spool_down_s)
	rpm = move_toward(rpm, target, rate * dt)
	if state.lifecycle == AircraftState.STARTUP and rpm >= float(f.ready_rpm):
		state.set_lifecycle(AircraftState.READY)
	elif state.lifecycle == AircraftState.SHUTDOWN and rpm <= 0.02:
		rpm = 0.0
		state.set_lifecycle(AircraftState.INACTIVE)

# ------------------------------------------------------------------ attitude

## Nose-up pitch and right-wing-down bank, radians.
func pitch() -> float:
	return asin(clampf(-body.global_basis.z.y, -1.0, 1.0))

func bank() -> float:
	return -asin(clampf(body.global_basis.x.y, -1.0, 1.0))

func heading() -> float:
	var fwd := -body.global_basis.z
	return atan2(fwd.x, -fwd.z)

func airspeed() -> Vector3:
	return body.linear_velocity - wind

## Horizontal speed in m/s.
func ground_speed() -> float:
	var v := body.linear_velocity
	return Vector2(v.x, v.z).length()

func vertical_speed() -> float:
	return body.linear_velocity.y

# ------------------------------------------------------------------ thrust

## Maximum thrust the rotor can make right now, in newtons.
func thrust_available() -> float:
	var t := float(f.max_thrust_n) * rpm * rpm * state.power_factor()
	if state.engine_failed or not engine_on:
		# Rotor inertia and the airflow still lift, much less.
		t = float(f.max_thrust_n) * rpm * rpm * 0.55
	var speed := airspeed().length()
	var tl: Dictionary = f.get("translational_lift", {})
	if not tl.is_empty():
		var a := clampf((speed - float(tl.from_mps)) / maxf(0.1, float(tl.peak_mps) - float(tl.from_mps)), 0.0, 1.0)
		t *= 1.0 + float(tl.bonus) * a
	var hs: Dictionary = f.get("high_speed", {})
	if not hs.is_empty():
		var b := clampf((speed - float(hs.from_mps)) / maxf(0.1, float(hs.to_mps) - float(hs.from_mps)), 0.0, 1.0)
		t *= 1.0 - float(hs.loss) * b * b
	var ge: Dictionary = f.get("ground_effect", {})
	if not ge.is_empty() and agl < float(ge.height):
		t *= 1.0 + float(ge.bonus) * (1.0 - agl / float(ge.height))
	t *= _ceiling_factor()
	return maxf(0.0, t)

func _ceiling_factor() -> float:
	var fade := float(f.get("ceiling_fade_m", 150.0))
	var y := body.global_position.y
	var room := ceiling_y - y
	if is_finite(ceiling_agl) and is_finite(agl):
		room = minf(room, ceiling_agl - agl)
	ceiling_room = room
	ceiling_warning = room < fade
	if room >= fade:
		return 1.0
	# At the ceiling the rotor can just hold the aircraft, no more; above it, it sinks back.
	var hover := clampf(body.mass * GRAVITY / maxf(1.0, float(f.max_thrust_n) * rpm * rpm), 0.0, 1.0)
	if room < 0.0:
		return hover * (0.985 - clampf(-room / 25.0, 0.0, 1.0) * 0.2)
	return lerpf(hover * 0.985, 1.0, clampf(room / fade, 0.0, 1.0))

func _thrust(dt: float, input: AircraftInput) -> float:
	var avail := thrust_available()
	var up := body.global_basis.y
	var weight := body.mass * GRAVITY
	var t := 0.0
	if input == null:
		# Nobody at the controls: the collective falls to the floor.
		collective = move_toward(collective, 0.0, dt * 0.5)
		return collective * avail
	if input.stability:
		var c := input.collective
		var climb: Array = f.assist_climb_mps
		var vs_target := 0.0
		if absf(c) > 0.05:
			vs_target = c * (float(climb[1]) if c > 0.0 else -float(climb[0]))
			_hold_y = NAN
		elif input.hover:
			if is_nan(_hold_y):
				_hold_y = body.global_position.y
			vs_target = clampf((_hold_y - body.global_position.y) * 0.9, -2.5, 2.5)
		if vs_target > 0.0 and is_finite(ceiling_room):
			# The assist levels off into the ceiling instead of climbing through it.
			vs_target = minf(vs_target, maxf(ceiling_room, 0.0) * 0.3)
		if grounded and c <= 0.05:
			# Sat down with no lift asked for: flat pitch, the skids carry the weight.
			_hold_y = NAN
			collective = move_toward(collective, 0.22 * weight / maxf(avail, 1.0), dt * 0.6)
			return clampf(collective * avail, 0.0, avail)
		var want_vertical := body.mass * (GRAVITY + (vs_target - body.linear_velocity.y) * 2.2)
		t = want_vertical / maxf(up.y, 0.35)
		collective = clampf(t / maxf(avail, 1.0), 0.0, 1.0)
	else:
		_hold_y = NAN
		collective = clampf(collective + input.collective * float(f.get("manual_collective_rate", 0.5)) * dt, 0.0, 1.0)
		t = collective * avail
	# Before flight rpm the rotor cannot lift the aircraft off.
	if not flight_ready() and grounded:
		t = minf(t, weight * 0.9)
	return clampf(t, 0.0, avail)

# ------------------------------------------------------------------ the tick

## Solves one physics tick. `input` is null when nobody holds the controls.
func step(dt: float, input: AircraftInput) -> void:
	_t += dt
	_probe_ground()
	_spool(dt)
	thrust_n = _thrust(dt, input)
	load_frac = thrust_n / maxf(1.0, float(f.max_thrust_n))
	var basis := body.global_basis
	body.apply_central_force(basis.y * thrust_n)
	_drag()
	_edge()
	_gusts()
	_attitude(dt, input)
	if not grounded and state.lifecycle in [AircraftState.READY, AircraftState.LANDING]:
		state.set_lifecycle(AircraftState.AIRBORNE)
	elif state.lifecycle == AircraftState.AIRBORNE:
		if grounded:
			state.set_lifecycle(AircraftState.READY if flight_ready() else AircraftState.LANDING)
		elif agl < 6.0 and vertical_speed() < -0.3:
			state.set_lifecycle(AircraftState.LANDING)
	elif state.lifecycle == AircraftState.LANDING:
		if grounded and flight_ready():
			state.set_lifecycle(AircraftState.READY)
		elif agl > 8.0:
			state.set_lifecycle(AircraftState.AIRBORNE)
	if (state.engine_failed or state.fuel_l <= 0.0) and not grounded and state.lifecycle in [AircraftState.AIRBORNE, AircraftState.LANDING, AircraftState.READY]:
		state.set_lifecycle(AircraftState.EMERGENCY)
	if state.lifecycle == AircraftState.EMERGENCY and grounded and body.linear_velocity.length() < 1.0:
		engine_on = false
		state.set_lifecycle(AircraftState.INACTIVE)
	var speed := airspeed().length()
	state.burn(dt, rpm if engine_on else 0.0, load_frac, speed)
	if not grounded:
		state.flight_s += dt
	state.km += ground_speed() * dt / 1000.0
	state.cool(dt)

func _probe_ground() -> void:
	var from := body.global_position + Vector3.UP * 0.6
	var space := body.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 80.0, Aircraft.WORLD_MASK, _skip)
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		ground_point = hit.position
		ground_normal = hit.normal
		agl = maxf(0.0, from.y - 0.6 - (hit.position as Vector3).y)
	elif height_sampler.is_valid():
		var h: float = height_sampler.call(body.global_position.x, body.global_position.z)
		agl = maxf(0.0, body.global_position.y - h)
		ground_point = Vector3(body.global_position.x, h, body.global_position.z)
		ground_normal = Vector3.UP
	else:
		agl = INF
	var probe := float(def.get("skids", {}).get("probe", 0.3))
	grounded = agl < probe and (body as Aircraft).contact_count() > 0 if body is Aircraft else agl < probe

func _drag() -> void:
	var a := airspeed()
	var local := body.global_basis.inverse() * a
	var area: Array = f.drag_area
	var drag := Vector3(
		-0.5 * AIR_DENSITY * float(area[0]) * absf(local.x) * local.x,
		-0.5 * AIR_DENSITY * float(area[1]) * absf(local.y) * local.y,
		-0.5 * AIR_DENSITY * float(area[2]) * absf(local.z) * local.z)
	var speed := a.length()
	var hs: Dictionary = f.get("high_speed", {})
	if not hs.is_empty() and speed > float(hs.to_mps) * 0.9:
		# Past the airframe's limit the drag climbs steeply: a soft never-exceed speed.
		var over := (speed - float(hs.to_mps) * 0.9) / 6.0
		drag *= 1.0 + over * over
	body.apply_central_force(body.global_basis * drag)

## Soft push back inside the operating area before its boundary, with a HUD warning.
func _edge() -> void:
	edge_warning = ""
	if not area.has_area():
		return
	# A debug flight on a small map still needs room between the two warning bands.
	var margin := minf(float(f.get("edge_margin_m", 200.0)), area.size[area.size.min_axis_index()] * 0.2)
	var p := Vector2(body.global_position.x, body.global_position.z)
	var inner := area.grow(-margin)
	if inner.has_point(p):
		return
	var to := p.clamp(inner.position, inner.end) - p
	var depth := to.length()
	edge_warning = "Leaving the operating area"
	if depth > margin * 0.6:
		edge_warning = "Turn back: operating area limit"
	# A crosswind that grows to more than the airframe can fly against at the hard edge.
	var push := to.normalized() * body.mass * clampf(depth / margin, 0.0, 1.2) * 6.5
	body.apply_central_force(Vector3(push.x, 0.0, push.y))

func _gusts() -> void:
	if turbulence <= 0.01 or grounded:
		return
	var g := Vector3(_gust.get_noise_2d(_t, 0.0), _gust.get_noise_2d(0.0, _t) * 0.6, _gust.get_noise_2d(_t, 50.0))
	body.apply_central_force(g * body.mass * GRAVITY * 0.06 * turbulence)
	var spin := Vector3(_gust.get_noise_2d(_t * 1.3, 20.0), _gust.get_noise_2d(_t * 1.1, 70.0) * 0.5, _gust.get_noise_2d(_t * 1.2, 90.0))
	body.apply_torque(body.global_basis * (spin * _inertia() * 0.55 * turbulence))

func _inertia() -> Vector3:
	return AircraftDB.vec(def.inertia)

func _attitude(dt: float, input: AircraftInput) -> void:
	var basis := body.global_basis
	var w := basis.inverse() * body.angular_velocity
	var rates: Array = f.rate_deg
	var authority := state.handling_factor() * clampf(rpm / 0.7, 0.0, 1.0)
	var cmd := Vector3.ZERO  # body rates wanted: x pitch-up, y yaw-left, z roll-left
	var cyc := input.cyclic if input != null else Vector2.ZERO
	var ped := input.pedal if input != null else 0.0
	var speed := ground_speed()
	var tilt: Array = f.assist_tilt_deg
	var max_pitch := deg_to_rad(float(tilt[0]))
	var max_bank := deg_to_rad(float(tilt[1]))
	var stab := input != null and input.stability
	if grounded and rpm < float(f.ready_rpm):
		# Sat on the skids with the rotor slow, nothing to steer with.
		authority *= 0.1
	if stab:
		var pr := cyc.x * deg_to_rad(float(rates[0]))
		var rr := cyc.y * deg_to_rad(float(rates[2]))
		if absf(cyc.x) > 0.02 or absf(cyc.y) > 0.02:
			_target_pitch = clampf(_target_pitch + pr * dt, -max_pitch, max_pitch * 0.7)
			_target_bank = clampf(_target_bank + rr * dt, -max_bank, max_bank)
		if input.hover and absf(cyc.x) <= 0.02 and absf(cyc.y) <= 0.02:
			_brake_attitude(dt, max_pitch, max_bank)
		elif absf(cyc.y) <= 0.02 and speed < 12.0:
			# Released at low speed the bank eases back to level.
			_target_bank = move_toward(_target_bank, 0.0, dt * 0.35)
		if grounded:
			_target_pitch = move_toward(_target_pitch, pitch(), dt * 2.0)
			_target_bank = move_toward(_target_bank, bank(), dt * 2.0)
		cmd.x = clampf((_target_pitch - pitch()) * 3.2, -deg_to_rad(float(rates[0])), deg_to_rad(float(rates[0])))
		cmd.z = -clampf((_target_bank - bank()) * 3.2, -deg_to_rad(float(rates[2])), deg_to_rad(float(rates[2])))
		var yaw := -ped * deg_to_rad(float(rates[1]))
		# A coordinated turn: bank at speed brings the nose round with it.
		if speed > 10.0 and not grounded:
			var turn := GRAVITY * tan(clampf(bank(), -1.2, 1.2)) / maxf(speed, 10.0)
			yaw -= turn * float(f.get("coordination", 0.7))
		cmd.y = yaw
	else:
		cmd.x = cyc.x * deg_to_rad(float(rates[0]))
		cmd.z = -cyc.y * deg_to_rad(float(rates[2]))
		cmd.y = -ped * deg_to_rad(float(rates[1]))
		_target_pitch = pitch()
		_target_bank = bank()
		# The airframe hangs under the rotor and slowly rights itself.
		var keel := float(f.get("stability", 0.4))
		cmd.x += -pitch() * keel * 0.4
		cmd.z += bank() * keel * 0.4
	# The tail fin turns the nose into the airflow at speed.
	var a := airspeed()
	var ah := Vector3(a.x, 0.0, a.z)
	if ah.length() > 12.0 and not grounded:
		var fwd := -basis.z
		fwd.y = 0.0
		if fwd.length() > 0.1:
			var slip := fwd.normalized().signed_angle_to(ah.normalized(), Vector3.UP)
			cmd.y += slip * float(f.get("weathervane", 0.5)) * clampf((ah.length() - 12.0) / 25.0, 0.0, 1.0)
	var gain := float(f.get("rate_gain", 6.0))
	var alpha := (cmd - w) * gain * authority
	if grounded:
		# Skids on the ground: the ground holds pitch and roll, the rotor can turn it slowly.
		alpha.x *= 0.15
		alpha.z *= 0.15
	body.apply_torque(basis * (alpha * _inertia()))

## With hover assist and the stick released, tilts against the drift so the aircraft slows
## at a bounded rate instead of stopping dead.
func _brake_attitude(dt: float, max_pitch: float, max_bank: float) -> void:
	var v := body.linear_velocity - wind * 0.0
	var fwd := -body.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var brake := float(f.get("hover_brake_mps2", 2.4))
	var af := clampf(-v.dot(fwd) * 0.45, -brake, brake)
	var ar := clampf(-v.dot(right) * 0.45, -brake, brake)
	var want_pitch := clampf(-atan(af / GRAVITY), -max_pitch, max_pitch)
	var want_bank := clampf(atan(ar / GRAVITY), -max_bank, max_bank)
	_target_pitch = move_toward(_target_pitch, want_pitch, dt * 0.6)
	_target_bank = move_toward(_target_bank, want_bank, dt * 0.8)

## Captures the present attitude as the one held, so assists can be switched in flight
## without a jolt.
func sync_targets() -> void:
	_target_pitch = pitch()
	_target_bank = bank()
	_hold_y = NAN
