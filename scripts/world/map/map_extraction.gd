@tool
class_name MapExtraction
extends MapPiece
## An extraction: the beacon stands here, and the zone to hold is at `zone_offset`.

@export var id := ""
@export var title := ""
@export var zone_offset := Vector3.ZERO:
	set(v):
		zone_offset = v
		refresh()
@export var radius := 6.0:
	set(v):
		radius = v
		refresh()
@export var countdown := 10.0
@export var noise_radius := 40.0
## Reason shown while locked. Empty when open from the start.
@export_multiline var locked := ""
## Unlocked by restoring power at the switchgear.
@export var needs_power := false
## A vehicle can leave by this one: driven into the zone and stopped, it starts the call by
## itself and goes out with its driver.
@export var vehicle_ok := false
## Raid condition that must be true for this extract to exist ("drain"). Empty for always.
@export var condition := ""

func _preview() -> Node3D:
	var root := marker(Color(0.2, 1.0, 0.4), Vector3(0.6, 0.8, 0.45))
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = maxf(radius - 0.15, 0.05)
	t.outer_radius = radius
	t.material = (root.mesh as BoxMesh).material
	ring.mesh = t
	ring.position = zone_offset - root.position
	root.add_child(ring)
	return root

func emit(zone: Zone) -> void:
	var xf := zone._rel_xform(self).orthonormalized()
	if condition != "" and not zone.conditions.get(condition, false):
		var site := xf * zone_offset
		zone.map_data.get_or_add("conditional_sites", []).append({"id":id,"name":title,"pos":Vector2(site.x,site.z)})
		return
	var e := zone.extraction(id, title, xf.origin, zone_offset, locked, radius)
	e.transform = xf
	e.countdown = countdown
	e.noise_radius = noise_radius
	e.vehicle_ok = vehicle_ok
	var at := xf * zone_offset
	zone.map_data.extracts.back()["pos"] = Vector2(at.x, at.z)
	if needs_power:
		zone.powered_extracts.append(e)

func _get_configuration_warnings() -> PackedStringArray:
	return PackedStringArray(["No id set."]) if id == "" else PackedStringArray()
