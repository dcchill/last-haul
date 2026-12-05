@tool
extends EditorPlugin
## Plugin entry point for Procedural Level Designer.

const LDMainViewClass := preload("./ui/ld_main_view.gd")

var main_view_instance: Control = null

func _get_plugin_name() -> String:
	return "Level Designer"

func _get_plugin_icon() -> Texture2D:
	return get_editor_interface().get_base_control().get_theme_icon("WorldEnvironment", "EditorIcons")

func _has_main_screen() -> bool:
	return true

func _make_visible(visible: bool) -> void:
	if main_view_instance != null:
		main_view_instance.visible = visible

func _enter_tree() -> void:
	main_view_instance = LDMainViewClass.new()
	EditorInterface.get_editor_main_screen().add_child(main_view_instance)
	_make_visible(false)

func _exit_tree() -> void:
	if main_view_instance != null:
		main_view_instance.queue_free()
		main_view_instance = null
