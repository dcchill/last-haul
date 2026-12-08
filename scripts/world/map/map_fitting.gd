@tool
class_name MapFitting
extends MapPiece
## One movable thing inside a building. Select and drag this node: its mesh ("Mesh"),
## collision ("Body_*"), library furniture and whatever rides on it (search box, record,
## lettering) are its children. At raid start the meshes and kit models of all fittings are
## merged into the building's, so each one costs no extra draw call.

## Kit models, as MapKit's items but relative to this node.
@export var kit: Array = []:
	set(v):
		kit = v
		refresh()

func _preview() -> Node3D:
	return null if kit.is_empty() else KitLib.merge(kit)

func emit(zone: Zone) -> void:
	var b := building()
	if b == null:
		return
	var xf := host_xform(zone)
	var mi := get_node_or_null("Mesh") as MeshInstance3D
	if mi != null and mi.mesh is ArrayMesh:
		b.add_fitting(mi.mesh, xf * mi.transform)
		mi.free()
	# The dirt line of worn kit materials follows the floor the fitting stands on.
	b.add_kit(kit, xf, snappedf(zone._rel_xform(self).origin.y, 0.01))
