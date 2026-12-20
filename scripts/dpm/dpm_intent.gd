class_name DPMIntent
extends RefCounted
## One tick of what the player wants. The solver reads only this, never Input, so
## scripted tests and a future host can drive the same simulation.

var move := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var sprint := false
var crouch := false
## Held, for swimming upward. Jumping uses the jump_pressed edge.
var jump_held := false
var aiming := false
var busy := false
## One-tick edges, cleared by consume_edges() after the solver has read them.
var crouch_pressed := false
var jump_pressed := false
var dive_pressed := false
var prone_pressed := false

func read_local(can_act: bool) -> void:
	if not can_act:
		move = Vector2.ZERO
		sprint = false
		crouch = false
		jump_held = false
		return
	move = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if Game.settings.toggle_sprint:
		if move.is_zero_approx() or Input.is_action_pressed("aim") or Input.is_action_pressed("crouch"):
			sprint = false
		elif Input.is_action_just_pressed("sprint"):
			sprint = not sprint
	else:
		sprint = Input.is_action_pressed("sprint")
	crouch = Input.is_action_pressed("crouch")
	jump_held = Input.is_action_pressed("jump")
	crouch_pressed = Input.is_action_just_pressed("crouch")
	jump_pressed = Input.is_action_just_pressed("jump")
	dive_pressed = Input.is_action_just_pressed("dive")
	prone_pressed = Input.is_action_just_pressed("prone")

func consume_edges() -> void:
	crouch_pressed = false
	jump_pressed = false
	dive_pressed = false
	prone_pressed = false
