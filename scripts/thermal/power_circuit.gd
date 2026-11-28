class_name PowerCircuit
extends RefCounted
## Who has electricity right now. The campus grid feeds everything once the switchgear
## is restored. Backup units feed one building, and the yard generators feed all of them.

signal changed

const EVERYWHERE := "*"

var grid_on := false
var _backup: Dictionary = {}

func is_powered(building: String) -> bool:
	return grid_on or int(_backup.get(EVERYWHERE, 0)) > 0 or int(_backup.get(building, 0)) > 0

func set_grid(on: bool) -> void:
	if on != grid_on:
		grid_on = on
		changed.emit()

## `delta` is +1 when a backup source starts and -1 when it stops.
func add_backup(building: String, delta: int) -> void:
	_backup[building] = maxi(0, int(_backup.get(building, 0)) + delta)
	changed.emit()
