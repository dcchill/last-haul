class_name AircraftView
extends Node
## The seated player's cockpit and chase cameras. The cockpit view rides the seat and tilts
## with the airframe; the chase view follows the aircraft's heading and stays level. Free-look
## turns either without touching the controls, and eases back to straight ahead when released,
## so the fixed weapons' crosshair is where the view returns. Boarding blends the camera from
## where the player stood into the seat instead of cutting to it.

const LOOK_LIMIT := deg_to_rad(155.0)
const CHASE_MIN := 9.0
const CHASE_MAX := 26.0
const BOARD_S := 0.6
## Free-look returns to the nose at this rate (fraction of the way per second).
const RETURN_RATE := 5.0
## When the mouse is the camera (directional flying), the view drifts back behind the nose
## this long after the last look, and this much more gently.
const RECENTRE_AFTER_S := 2.2
const RECENTRE_RATE := 1.4

var player: Player
var camera := Camera3D.new()
var third_person := false
var distance := 14.0
var _sweep := PhysicsShapeQueryParameters3D.new()
var _sphere := SphereShape3D.new()
var _board_from := Transform3D.IDENTITY
var _board_t := 1.0
var _chase_yaw := 0.0
var _aim_lift := 0.0
var _shake_t := 0.0
var _last_velocity := Vector3.ZERO
var _accel := Vector3.ZERO
var _sway := Vector3.ZERO
var _idle := 99.0

func _ready() -> void:
	name = "AircraftView"
	camera.top_level = true
	camera.near = 0.03
	camera.far = maxf(player.camera.far, 14000.0)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.cull_mask &= ~(PlayerBody.UPPER_LAYER | PlayerBody.FP_ONLY_LAYER | ThermalSignature.PROXY_LAYER)
	add_child(camera)
	camera.make_current()
	_sphere.radius = 0.35
	_sweep.shape = _sphere
	_sweep.collision_mask = Aircraft.WORLD_MASK
	var a := player.aircraft
	if a != null:
		var xf := a.global_transform
		_chase_yaw = atan2(xf.basis.z.x, xf.basis.z.z)
	_place(1.0)

## Starts the blend from the standing camera into the seat.
func begin_from(xf: Transform3D) -> void:
	_board_from = xf
	_board_t = 0.0

func toggle() -> void:
	third_person = not third_person

## The player just turned the view; recentring waits.
func looked() -> void:
	_idle = 0.0

func zoom(step: float) -> void:
	distance = clampf(distance + step * 1.6, CHASE_MIN, CHASE_MAX)

func _physics_process(dt: float) -> void:
	var a := player.aircraft
	if a == null or dt <= 0.0:
		return
	_accel = a.global_basis.inverse() * ((a.linear_velocity - _last_velocity) / dt)
	_last_velocity = a.linear_velocity

func _process(dt: float) -> void:
	if player.aircraft == null:
		return
	_idle += dt
	var rate := 0.0
	if not player.free_look:
		# Back to the nose, smoothly: no snap from wherever the look was left.
		rate = RETURN_RATE
	elif player.piloting() and not player.aircraft.pilot_input.aiming and player.aircraft.pilot_input.directional and _idle > RECENTRE_AFTER_S:
		# Left alone, the camera settles behind the way the aircraft is flying.
		var a := player.aircraft
		if third_person and a.flight.ground_speed() < 4.0:
			rate = 0.0
		else:
			rate = RECENTRE_RATE * clampf((_idle - RECENTRE_AFTER_S) / 1.5, 0.0, 1.0)
	if rate > 0.0:
		var k := 1.0 - exp(-rate * dt)
		player._yaw = lerp_angle(player._yaw, 0.0, k)
		player._pitch = lerpf(player._pitch, Player.AIR_SEAT_PITCH if not third_person else -0.18, k)
	_place(dt)

func _place(dt: float) -> void:
	camera.set_cull_mask_value(11,third_person)
	var a := player.aircraft
	var xf := a.get_global_transform_interpolated()
	camera.fov = Game.settings.fov
	var want: Transform3D
	if third_person:
		var heading := atan2(xf.basis.z.x, xf.basis.z.z)
		_chase_yaw = lerp_angle(_chase_yaw, heading, 1.0 - exp(-3.5 * dt))
		var turn := Basis(Vector3.UP, _chase_yaw + player._yaw) * Basis(Vector3.RIGHT, clampf(player._pitch, -1.2, 0.6))
		var aiming := player.piloting() and a.pilot_input.aiming
		if aiming:
			_chase_yaw = heading
			turn = Basis.looking_at(a.pilot_input.aim_direction())
		var target := xf.origin + Vector3.UP * 2.4
		# Clear the rotor while keeping the raised camera inside the collision sweep.
		_aim_lift = lerpf(_aim_lift, 3.6 if aiming else 0.0, 1.0 - exp(-10.0 * dt))
		var offset := turn * Vector3(0.0, _aim_lift, distance)
		var space := player.get_world_3d().direct_space_state
		_sweep.exclude = [a.get_rid(), player.get_rid()]
		_sweep.transform = Transform3D(Basis.IDENTITY, target)
		_sweep.motion = offset
		var free: PackedFloat32Array = space.cast_motion(_sweep)
		want = Transform3D(turn, target + offset * (free[0] if free.size() > 0 else 1.0))
	else:
		var body := xf.basis.orthonormalized()
		var sway := Vector3.ZERO
		if Game.settings.head_bob:
			sway = (-_accel * 0.0018).limit_length(0.03)
		_sway = _sway.lerp(sway, 1.0 - exp(-7.0 * dt))
		var eye := xf * a.seat_eye(player.seat_id) + body * (_sway + _vibration(dt))
		want = Transform3D(body * Basis(Vector3.UP, a.seat_yaw(player.seat_id) + player._yaw) * Basis(Vector3.RIGHT, player._pitch), eye)
	if _board_t < 1.0:
		_board_t = minf(1.0, _board_t + dt / BOARD_S)
		var s := smoothstep(0.0, 1.0, _board_t)
		want = _board_from.interpolate_with(want, s)
	camera.global_transform = want

## A light buzz through the seat from the rotor, stronger when the airframe is hurt. Off with
## head bob, and halved with reduced motion.
func _vibration(dt: float) -> Vector3:
	var a := player.aircraft
	if not Game.settings.head_bob:
		return Vector3.ZERO
	_shake_t += dt
	var amp := a.flight.rpm * 0.0012 + (1.0 - a.state.handling_factor()) * 0.01
	amp += a.state.instability() * 0.03
	if Game.settings.ui_reduce_motion:
		amp *= 0.5
	return Vector3(sin(_shake_t * 61.0), sin(_shake_t * 47.0 + 1.3), sin(_shake_t * 53.0 + 2.1)) * amp
