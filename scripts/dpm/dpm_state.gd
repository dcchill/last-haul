class_name DPMState
extends RefCounted
## The shared physical state. The solver writes it once per physics tick, after
## collision has resolved. Presentation, debug tools and future replication read it.

enum Stance { STAND, CROUCH, PRONE }
enum Action { NONE, SLIDE, DIVE, VAULT, MANTLE, RECOVER, STAGGER }

var tick := 0
var velocity := Vector3.ZERO
var acceleration := Vector3.ZERO
## Rate of change of the body's facing (rad/s).
var angular_velocity := 0.0
var move_dir := Vector3.ZERO
var body_yaw := 0.0
var travel_facing := false
var pivot := 0.0
var camera_yaw := 0.0
var camera_pitch := 0.0
var stance := Stance.STAND
var action := Action.NONE
var action_t := 0.0
var sprinting := false
## Out of its depth: swimming replaces ground and air movement.
var swimming := false
var swim_fast := false
## How far the feet are under water, 0 when dry.
var water_depth := 0.0
var grounded := true
var ground_normal := Vector3.UP
var slope_deg := 0.0
var surface: DPMSurface
var height := 1.75
var eye := 1.62
var fall_speed := 0.0
var last_impact := 0.0
## 1 is fully steady, 0 is at the limit of what the stance can support.
var balance := 1.0
## Center of mass in body space (x right, y up, z back).
var com := Vector3(0.0, 0.98, 0.0)
## Lean into acceleration in radians (x toward the right, y forward).
var lean := Vector2.ZERO

func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()

## The readable movement mode, derived so it can never disagree with the simulation.
func mode_name() -> String:
	match action:
		Action.SLIDE: return "Sliding"
		Action.DIVE: return "Diving"
		Action.VAULT: return "Vaulting"
		Action.MANTLE: return "Climbing"
		Action.RECOVER: return "Recovering"
		Action.STAGGER: return "Staggered"
	if swimming:
		return "Swimming"
	if not grounded:
		return "Jumping" if velocity.y > 0.0 else "Falling"
	if stance == Stance.PRONE:
		return "Prone"
	if stance == Stance.CROUCH:
		return "Crouched"
	return "Sprinting" if sprinting else "Grounded"
