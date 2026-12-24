extends RefCounted
## West End masonry palette. A lot retains the same brick scan on all its
## elevations and details through unloading, PEDS and repeat visits.
const PALETTE := preload("res://assets/puas/woodlands/brick/palette.json")
const FINISHES := {
	"Red Brick 03": preload("res://assets/puas/woodlands/brick/red_brick_03.tres"),
	"Factory Brick": preload("res://assets/puas/woodlands/brick/factory_brick.tres"),
	"Brick Wall 10": preload("res://assets/puas/woodlands/brick/brick_wall_10.tres"),
}


static func finish(id: String) -> Material:
	return FINISHES.get(PALETTE.data.get(id, ""))
