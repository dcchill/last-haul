@tool
class_name MapContamination
extends MapPiece
## Air that infects: a box standing on this piece (see Contamination).

@export var size := Vector3(4.0, 3.0, 4.0):
	set(v):
		size = v
		refresh()
## HELIX exposure per second spent inside. An infected runner's hit is 3.
@export var rate := 0.3

func _preview() -> Node3D:
	return marker(Color(0.6, 0.75, 0.2, 0.18), size)

func emit(zone: Zone) -> void:
	var c := Contamination.new()
	c.size = size
	c.rate = rate
	host(zone).add_child(c)
	c.transform = host_xform(zone)
