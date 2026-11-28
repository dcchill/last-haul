class_name ThermalSource
extends Node3D
## A localized heat or cold emitter. Registers with the raid's ThermalWorld and
## changes the air at nearby points; a wall between attenuates its reach.

var delta_c := 12.0
var radius := 6.0
var running := true
var volume: ThermalVolume = null

## Degrees this source adds at `p`. `at_volume` is the volume containing `p`.
func delta_at(p: Vector3, at_volume: ThermalVolume) -> float:
	if not running or radius <= 0.0:
		return 0.0
	var at := global_position if is_inside_tree() else position
	var d := at.distance_to(p)
	if d >= radius:
		return 0.0
	var v := delta_c * Thermal.ramp(radius - d, radius)
	if volume != at_volume:
		v *= ThermalDB.num("through_wall", 0.25)
	return v
