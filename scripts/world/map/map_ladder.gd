@tool
class_name MapLadder
extends MapPiece
## A ladder up a quay or bank out of deep water. The node is on the lip, with local +Z
## out over the water. See WaterLadder.

const WIDTH := 0.6
const RUNG_GAP := 0.3
## The rails stand this far above the lip, so the ladder shows from on top.
const RAIL_TOP := 0.9
## How far the ladder stands off the wall face.
const STAND_OFF := 0.12
const COLOR := "warning_yellow"

## How far below the lip the ladder reaches. Take it past the water surface.
@export var drop := 2.4:
	set(v):
		drop = maxf(0.5, v)
		refresh()

func _mesh() -> MeshInstance3D:
	var mk := MeshKit.new()
	for side: float in [-0.5, 0.5]:
		var x := side * WIDTH
		mk.box(COLOR, Vector3(x, (RAIL_TOP - drop) * 0.5, STAND_OFF), Vector3(0.06, RAIL_TOP + drop, 0.05))
		# The hoop that carries each rail back over the lip.
		mk.box(COLOR, Vector3(x, RAIL_TOP, (STAND_OFF - 0.3) * 0.5), Vector3(0.06, 0.05, STAND_OFF + 0.3))
		mk.box(COLOR, Vector3(x, RAIL_TOP * 0.5, -0.3), Vector3(0.06, RAIL_TOP, 0.05))
	var y := -RUNG_GAP * 0.5
	while y > -drop:
		mk.box("metal_galv", Vector3(0, y, STAND_OFF), Vector3(WIDTH, 0.04, 0.04))
		y -= RUNG_GAP
	return mk.build_instance()

func _preview() -> Node3D:
	return _mesh()

func emit(zone: Zone) -> void:
	var ladder := WaterLadder.new()
	ladder.transform = zone._rel_xform(self)
	ladder.add_child(_mesh())
	zone.add_child(ladder)
