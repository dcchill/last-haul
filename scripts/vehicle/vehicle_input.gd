class_name VehicleInput
extends RefCounted
## One tick of driver intent. The drive reads this and nothing else, so tests and the
## player feed it the same way.

## +1 forward, -1 back. Against the direction of travel it brakes.
var throttle := 0.0
## +1 right.
var steer := 0.0
var handbrake := false

func read_local() -> void:
	throttle = Input.get_axis("vehicle_brake", "vehicle_throttle")
	steer = Input.get_axis("vehicle_left", "vehicle_right")
	handbrake = Input.is_action_pressed("vehicle_handbrake")
