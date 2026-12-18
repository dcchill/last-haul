@tool
extends RefCounted
## Run inside the real editor so the global history and scene serialization
## rules are exercised. Never load, save or close an artist's scene.
static func run(plugin: EditorPlugin) -> void:
	var host := Node3D.new()
	host.name = "Fixture"
	host.scene_file_path = "res://temp/peds/fixture.tscn"
	plugin.add_child(host)
	var mi := MeshInstance3D.new()
	mi.name = "Wall"
	var original := BoxMesh.new()
	original.material = StandardMaterial3D.new()
	mi.mesh = original
	host.add_child(mi)
	mi.owner = host
	plugin.editor_root = host
	var undo := plugin.get_undo_redo().get_history_undo_redo(EditorUndoRedoManager.GLOBAL_HISTORY)
	var original_json: String = plugin.config.text
	plugin.lock_layer()
	var locked: String = plugin.config.text
	assert(locked!=original_json)
	undo.undo()
	assert(plugin.config.text==original_json)
	undo.redo()
	assert(plugin.config.text==locked)
	plugin.bake(false)
	assert(plugin.last and plugin.binder and plugin.binder.changes.size()==1)
	assert(mi.mesh==original and mi.visible and mi.get_child_count()==1)
	var packed := PackedScene.new()
	assert(packed.pack(host)==OK and packed.get_state().get_node_count()==2)
	undo.undo()
	assert(mi.get_child_count()==0 and mi.mesh==original and not plugin.binder)
	undo.redo()
	assert(plugin.binder and mi.get_child_count()==1)
	plugin.clear_preview()
	plugin.editor_root = null
	host.free()
	print("PEDS editor preview, serialization and undo/redo passed")
