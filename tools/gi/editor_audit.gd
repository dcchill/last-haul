@tool
extends EditorScript

## Run from the script editor with the scene open. No changes to the edited tree.
func _run() -> void:
	var scene := get_scene()
	if scene==null:
		push_warning("Open a scene to inspect its GI contributors.")
		return
	var camera := get_editor_interface().get_editor_viewport_3d(0).get_camera_3d()
	var eye := camera.global_position if camera else Vector3.ZERO
	var report := preload("res://tools/gi/audit.gd").inspect(scene,eye)
	report.scene = scene.scene_file_path
	var path := "res://.godot/gi-audit.json"
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		push_error("Cannot open "+path)
		return
	file.store_string(JSON.stringify(report,"  "))
	print("GI audit saved to ",path,". Review ",report.static_movers.size()," flagged nodes.")
