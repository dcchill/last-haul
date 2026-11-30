@tool
class_name MapMark
extends MapPiece
## Permanent flat dressing on the ground: blood, oil, scorch, puddles, cracks.

@export_enum("blood", "oil", "scorch", "puddle", "stain", "drag", "crack") var kind := "blood":
	set(v):
		kind = v
		refresh()
@export var size := 1.0:
	set(v):
		size = v
		refresh()
## Direction in degrees, or -1 for one picked by the seed.
@export var direction := -1.0:
	set(v):
		direction = v
		refresh()
## Picks the mark's shape.
@export var seed_state := 1:
	set(v):
		seed_state = v
		refresh()

func _preview() -> Node3D:
	var mk := MeshKit.new()
	var r := RandomNumberGenerator.new()
	r.state = seed_state
	Zone.draw_mark(mk, r, Vector3.ZERO, kind, size, direction)
	return mk.build_instance(false)

func emit(zone: Zone) -> void:
	zone.mark_at(zone._rel_xform(self), kind, size, direction, seed_state)
