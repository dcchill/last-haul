@tool
class_name MapWater
extends MapPiece
## Swimmable water. The node is on the surface, centred; the water reaches `depth` below.
## Rotate it only around Y, and overlap pieces to follow a bending channel.

@export var size := Vector2(10, 10):
	set(v):
		size = v
		refresh()
@export var depth := 3.0:
	set(v):
		depth = maxf(0.1, v)
		refresh()

func _preview() -> Node3D:
	return WaterBody.surface_mesh(size)

func emit(zone: Zone) -> void:
	var w := WaterBody.new(size, depth)
	w.transform = zone._rel_xform(self)
	zone.add_child(w)
