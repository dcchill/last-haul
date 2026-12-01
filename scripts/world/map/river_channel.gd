@tool
class_name RiverChannel
extends Path3D
## One feature of a MapRiverTerrain: a channel or basin cut into it (river, ditch,
## hollow), or with `raised`, a ridge or mound. Draw it with the Path3D tools; only the
## curve's x and z matter. It must be a direct child of the terrain.

## Width from bank top to bank top (open channels).
@export var width := 18.0:
	set(v):
		width = maxf(1.0, v)
		_changed()
## How far the bed lies below the ground, or the crest above it when `raised`.
@export var depth := 2.6:
	set(v):
		depth = maxf(0.1, v)
		_changed()
## Horizontal run of each bank. Keep it above depth * 1.2 so the slope stays walkable.
@export var bank := 4.0:
	set(v):
		bank = maxf(0.1, v)
		_changed()
## Treat the curve as the outline of a basin (sea, lake, pool) or plateau and sink or
## raise everything inside.
@export var filled := false:
	set(v):
		filled = v
		_changed()
## Builds up instead of cutting down: a berm or ridge, or a mound when `filled`.
@export var raised := false:
	set(v):
		raised = v
		_changed()
## A cut that never holds water, however deep.
@export var dry := false:
	set(v):
		dry = v
		_changed()
## Rounds off the foot and lip of the slope. It is steeper in the middle, so it needs a
## wider `bank`.
@export var smooth := false:
	set(v):
		smooth = v
		_changed()

## Height factor for `k`, the fraction of the way up the bank from the outline.
func profile(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k) if smooth else k

## Horizontal run of the slope as built. An open feature's banks can't pass its centre.
func run() -> float:
	return bank if filled else minf(bank, width * 0.5)

## Steepest slope of the sides, in degrees.
func max_slope() -> float:
	return rad_to_deg(atan(depth / run() * (1.5 if smooth else 1.0)))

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
