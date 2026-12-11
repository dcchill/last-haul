@tool
class_name MapVehicleSpawn
extends MapPiece
## A place a found vehicle may stand, facing the way the piece's -Z points. The raid only
## uses it if a vehicle fits there; zones with no "spawns" entry in data/vehicles.json have
## no vehicles at all.

@export var id := ""

func _preview() -> Node3D:
	return marker(Color(0.95, 0.75, 0.2), Vector3(1.8, 0.6, 4.4))

func emit(zone: Zone) -> void:
	var xf := zone._rel_xform(self).orthonormalized()
	zone.vehicle_sites.append({"id": id, "at": [xf.origin.x, xf.origin.z], "yaw": rad_to_deg(xf.basis.get_euler().y)})
