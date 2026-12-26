@tool
extends EditorPlugin

const Studio := preload("res://addons/quest_studio/studio.gd")
var studio: Control

func _get_plugin_name() -> String:
	return "Quest Studio"

func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_base_control().get_theme_icon("GraphEdit", "EditorIcons")

func _has_main_screen() -> bool:
	return true

func _enter_tree() -> void:
	studio = Studio.new()
	studio.inspect_source = func(path): EditorInterface.get_file_system_dock().navigate_to_path(path)
	studio.after_publish = func(): EditorInterface.get_resource_filesystem().scan()
	EditorInterface.get_editor_main_screen().add_child(studio)
	studio.hide()
	if not OS.get_environment("LH_QUEST_STUDIO_EDITOR_CAPTURE").is_empty():
		_capture_editor.call_deferred()

func _make_visible(visible: bool) -> void:
	if is_instance_valid(studio):
		studio.visible = visible
		if visible:
			studio.open_studio()

func _exit_tree() -> void:
	if is_instance_valid(studio):
		studio.save_draft()
		studio.queue_free()


func _capture_editor() -> void:
	# Explicit editor review command, never called during ordinary authoring.
	EditorInterface.set_main_screen_editor("Quest Studio")
	studio.open_studio()
	for frame in 15:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := studio.get_viewport().get_texture().get_image()
	if picture.get_width()>1600:
		picture.resize(1600,roundi(float(picture.get_height())*1600.0/picture.get_width()),Image.INTERPOLATE_LANCZOS)
	picture.save_jpg(OS.get_environment("LH_QUEST_STUDIO_EDITOR_CAPTURE"),0.92)
