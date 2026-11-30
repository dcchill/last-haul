@tool
class_name MapFence
extends MapPiece
## A chainlink fence from this node along its +X.

@export var length := 10.0:
	set(v):
		length = v
		refresh()
@export var height := 2.5:
	set(v):
		height = v
		refresh()

func _preview() -> Node3D:
	return Zone.fence_mesh(length, height)

func emit(zone: Zone) -> void:
	zone.fence_at(zone._rel_xform(self).orthonormalized(), length, height)
