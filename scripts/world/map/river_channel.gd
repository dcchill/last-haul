@tool
class_name RiverChannel
extends Path3D
## One channel or basin cut into a MapRiverTerrain. Draw it with the Path3D tools; only
## the curve's x and z matter. It must be a direct child of the terrain.

## Width from bank top to bank top (open channels).
@export var width := 18.0:
	set(v):
		width = maxf(1.0, v)
		_changed()
## How far the bed lies below the ground.
@export var depth := 2.6:
	set(v):
		depth = maxf(0.1, v)
		_changed()
## Horizontal run of each bank. Keep it above depth * 1.2 so the slope stays walkable.
@export var bank := 4.0:
	set(v):
		bank = maxf(0.1, v)
		_changed()
## Treat the curve as the outline of a basin (sea, lake, pool) and sink everything inside.
@export var filled := false:
	set(v):
		filled = v
		_changed()

func _ready() -> void:
	if Engine.is_editor_hint():
		curve_changed.connect(_changed)

func _changed() -> void:
	if Engine.is_editor_hint() and get_parent() is MapRiverTerrain:
		(get_parent() as MapRiverTerrain).queue_refresh()

## The curve in the terrain's local x and z.
func outline_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	if curve == null:
		return out
	for p in curve.tessellate(5, 3.0):
		var q := transform * p
		out.append(Vector2(q.x, q.z))
	return out
