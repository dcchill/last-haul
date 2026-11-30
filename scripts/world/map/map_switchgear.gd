@tool
class_name MapSwitchgear
extends MapPiece
## The switchgear that restores campus power. It lights every node in the
## "power_lamps" group and unlocks extracts marked needs_power.

func _preview() -> Node3D:
	return marker(Color(1.0, 1.0, 0.2, 0.4), Vector3(2.4, 2.0, 0.6))

func emit(zone: Zone) -> void:
	var s := Switchgear.new()
	host(zone).add_child(s)
	s.transform = host_xform(zone).orthonormalized()
	Interactables.add_trigger_box(s, Vector3(2.4, 2.0, 0.6), Vector3(0, 1.0, 0.1))
	zone.switchgear = s
