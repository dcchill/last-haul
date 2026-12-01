class_name WaterLadder
extends Node3D
## A way out of water that is otherwise too deep below its bank to climb. The node sits
## on the lip, its local +Z pointing out over the water. It has no collision: it only
## lets a swimmer who is at it, and facing it, reach the top.

const GROUP := "water_ladders"
## How far to either side of the ladder, and out from the wall, a swimmer can grab it.
const HALF_WIDTH := 0.8
const OUT_REACH := 1.2

func _ready() -> void:
	add_to_group(GROUP)

## The climb height from `feet` to the top of a ladder ahead along `dir`, or zero where
## there is no ladder to grab.
static func reach(tree: SceneTree, feet: Vector3, dir: Vector3) -> float:
	for ladder: WaterLadder in tree.get_nodes_in_group(GROUP):
		var local := ladder.global_transform.affine_inverse() * feet
		if absf(local.x) > HALF_WIDTH or local.z < -0.1 or local.z > OUT_REACH or local.y >= 0.0:
			continue
		if dir.dot(-ladder.global_basis.z) < 0.45:
			continue
		# A little over the lip, so rounding never leaves the top just out of reach.
		return -local.y + 0.05
	return 0.0
