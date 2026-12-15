class_name AircraftInput
extends RefCounted
## One physics tick of pilot intent, the same for a player and an AI pilot. Axes are
## normalised: `cyclic` is pitch (x, + nose up) and roll (y, + right wing down) rate
## commands, `pedal` a yaw rate command (+ nose right) and `collective` a climb command
## (+ up). The flight model reads only this.

var collective := 0.0
var cyclic := Vector2.ZERO
var pedal := 0.0
## Assists: stability holds attitude and limits it; hover holds height and brakes drift.
var stability := true
var hover := false
var fire_gun := false
var fire_rocket := false

## Mouse movement since the last tick, in pixels (x right, y down). Turned into cyclic.
var _mouse := Vector2.ZERO

const MOUSE_FULL_PX := 26.0

func clear() -> void:
	collective = 0.0
	cyclic = Vector2.ZERO
	pedal = 0.0
	fire_gun = false
	fire_rocket = false

func add_mouse(relative: Vector2) -> void:
	_mouse += relative

## Reads the keyboard, mouse and joypad for the local pilot. `free_look` keeps the mouse off
## the cyclic. Sensitivity scales mouse deflection only.
func read_local(free_look: bool, sensitivity := 1.0, invert_pitch := false) -> void:
	collective = Input.get_axis("aircraft_descend", "aircraft_climb")
	pedal = Input.get_axis("aircraft_yaw_left", "aircraft_yaw_right")
	var keys := Vector2(Input.get_axis("aircraft_pitch_up", "aircraft_pitch_down"), Input.get_axis("aircraft_roll_left", "aircraft_roll_right"))
	# The pitch axis is "nose up" positive, so pushing forward is negative.
	keys.x = -keys.x
	var mouse := Vector2.ZERO
	if not free_look:
		var px := _mouse * sensitivity / MOUSE_FULL_PX
		mouse = Vector2(-px.y if not invert_pitch else px.y, px.x)
	_mouse = Vector2.ZERO
	var c := keys + mouse
	cyclic = Vector2(clampf(c.x, -1.0, 1.0), clampf(c.y, -1.0, 1.0))
	fire_gun = Input.is_action_pressed("aircraft_fire_gun")
	fire_rocket = Input.is_action_pressed("aircraft_fire_rocket")

func copy_from(o: AircraftInput) -> void:
	collective = o.collective
	cyclic = o.cyclic
	pedal = o.pedal
	stability = o.stability
	hover = o.hover
	fire_gun = o.fire_gun
	fire_rocket = o.fire_rocket
