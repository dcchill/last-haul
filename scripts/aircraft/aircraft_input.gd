class_name AircraftInput
extends RefCounted
## One physics tick of pilot intent, the same for a player and an AI pilot. The flight model
## reads only this.
##
## Two schemes share it. `directional` (the player's default, and what AI pilots fly) asks for motion:
## `move` is a ground velocity relative to the nose (x right, y forward, each -1..1 of the
## airframe's limit), `climb` a vertical speed (-1..1) and `yaw` a turn rate (+ nose right).
## The flight model tilts the airframe to get there, so it still pitches and banks like a
## helicopter. The classic scheme drives the controls themselves: `cyclic` is pitch (x, + nose
## up) and roll (y, + right wing down) rate commands, `pedal` a yaw rate command (+ nose right)
## and `collective` a climb command (+ up). A new input is classic; the seat sets the scheme.

var directional := false
var move := Vector2.ZERO
var climb := 0.0
var yaw := 0.0
var collective := 0.0
var cyclic := Vector2.ZERO
var pedal := 0.0
## Classic assists: stability holds attitude and limits it; hover holds height and brakes drift.
var stability := true
var hover := false
var fire_gun := false
var fire_rocket := false
var weapon_mode := 0 # 0 guns, 1 rockets
## World heading (right positive) and elevation, in radians.
var aiming := false
var aim := Vector2.ZERO

func aim_direction() -> Vector3:
	return -Basis.from_euler(Vector3(aim.y, -aim.x, 0.0)).z

## Mouse movement since the last tick, in pixels (x right, y down). Turned into cyclic.
var _mouse := Vector2.ZERO

const MOUSE_FULL_PX := 26.0

func clear() -> void:
	aiming = false
	_mouse = Vector2.ZERO
	move = Vector2.ZERO
	climb = 0.0
	yaw = 0.0
	collective = 0.0
	cyclic = Vector2.ZERO
	pedal = 0.0
	fire_gun = false
	fire_rocket = false

func add_mouse(relative: Vector2) -> void:
	_mouse += relative

## Whether the pilot is asking for anything at all this tick.
func active() -> bool:
	if aiming:
		return true
	if directional:
		return move.length() > 0.02 or absf(climb) > 0.02 or absf(yaw) > 0.02
	return cyclic.length() > 0.02 or absf(collective) > 0.05 or absf(pedal) > 0.02

## Reads the keyboard, mouse and joypad for the local pilot. W, S, A and D are the same actions
## in both schemes: motion in the directional one, the cyclic in the classic one. In the classic
## scheme the mouse adds to the cyclic unless `free_look`; sensitivity scales it.
func read_local(free_look: bool, sensitivity := 1.0, invert_pitch := false) -> void:
	var fwd := Input.get_axis("aircraft_pitch_up", "aircraft_pitch_down")
	var side := Input.get_axis("aircraft_roll_left", "aircraft_roll_right")
	var up := Input.get_axis("aircraft_descend", "aircraft_climb")
	var turn := Input.get_axis("aircraft_yaw_left", "aircraft_yaw_right")
	if Input.is_action_just_pressed("aircraft_select_gun"):
		weapon_mode = 0
	if Input.is_action_just_pressed("aircraft_select_rocket"):
		weapon_mode = 1
	var trigger := Input.is_action_pressed("aircraft_fire_gun")
	fire_gun = trigger and weapon_mode == 0
	fire_rocket = (trigger and weapon_mode == 1) or Input.is_action_pressed("aircraft_fire_rocket")
	if directional:
		move = Vector2(side, fwd).limit_length(1.0)
		climb = up
		yaw = turn
		_mouse = Vector2.ZERO
		return
	collective = up
	pedal = turn
	var mouse := Vector2.ZERO
	if not free_look:
		var px := _mouse * sensitivity / MOUSE_FULL_PX
		mouse = Vector2(-px.y if not invert_pitch else px.y, px.x)
	_mouse = Vector2.ZERO
	# The pitch axis is "nose up" positive, so pushing forward is negative.
	var c := Vector2(-fwd, side) + mouse
	cyclic = Vector2(clampf(c.x, -1.0, 1.0), clampf(c.y, -1.0, 1.0))

func copy_from(o: AircraftInput) -> void:
	aiming = o.aiming
	aim = o.aim
	directional = o.directional
	move = o.move
	climb = o.climb
	yaw = o.yaw
	collective = o.collective
	cyclic = o.cyclic
	pedal = o.pedal
	stability = o.stability
	hover = o.hover
	fire_gun = o.fire_gun
	fire_rocket = o.fire_rocket
	weapon_mode = o.weapon_mode
