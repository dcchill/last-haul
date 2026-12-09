@tool
class_name MapBackdrop
extends Node3D
## Root of a scene that holds only part of a map, such as one patch of the Everglades
## wilds. When that scene is the one open in the editor, this shows the ground, rivers
## and roads under it so props can be placed in context. The preview is never saved,
## and nothing happens in the game or when the scene is instanced in a map.

## Scenes shown as the backdrop.
@export var scenes: PackedStringArray

func _ready() -> void:
	if not Engine.is_editor_hint() or get_tree().edited_scene_root != self:
		return
	for path in scenes:
		if ResourceLoader.exists(path):
			# Internal and unowned: not listed, not selectable, not packed into the file.
			add_child((load(path) as PackedScene).instantiate(), false, Node.INTERNAL_MODE_FRONT)
