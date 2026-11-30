@tool
class_name MapMesh
extends MeshInstance3D
## A baked mesh whose surfaces are named by material key. The materials themselves
## come from Mats, so they are not stored in the mesh file.

func _ready() -> void:
	var m := mesh as ArrayMesh
	if m == null:
		return
	for i in m.get_surface_count():
		var key := m.surface_get_name(i)
		if key != "" and m.surface_get_material(i) == null:
			m.surface_set_material(i, Mats.still(key))

func _notification(what: int) -> void:
	# Keep generated materials out of the mesh file if the editor saves it.
	if what == NOTIFICATION_EDITOR_PRE_SAVE and mesh is ArrayMesh:
		for i in (mesh as ArrayMesh).get_surface_count():
			(mesh as ArrayMesh).surface_set_material(i, null)
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_ready()
