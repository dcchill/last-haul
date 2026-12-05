class_name LDHistory
extends RefCounted
## Lightweight undo/redo manager for LDLayout state snapshots.

var undo_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
var max_history: int = 40
var _target_layout: LDLayout = null

func _init(layout: LDLayout = null) -> void:
	_target_layout = layout

func set_layout(layout: LDLayout) -> void:
	_target_layout = layout
	clear()

func record_state() -> void:
	if _target_layout == null:
		return
	undo_stack.append(_target_layout.to_dict())
	if undo_stack.size() > max_history:
		undo_stack.pop_front()
	redo_stack.clear()

func can_undo() -> bool:
	return undo_stack.size() > 0

func can_redo() -> bool:
	return redo_stack.size() > 0

func undo() -> bool:
	if not can_undo() or _target_layout == null:
		return false
	redo_stack.append(_target_layout.to_dict())
	var prev_dict: Dictionary = undo_stack.pop_back()
	var restored := LDLayout.from_dict(prev_dict)
	_copy_into(_target_layout, restored)
	_target_layout.notify_changed()
	return true

func redo() -> bool:
	if not can_redo() or _target_layout == null:
		return false
	undo_stack.append(_target_layout.to_dict())
	var next_dict: Dictionary = redo_stack.pop_back()
	var restored := LDLayout.from_dict(next_dict)
	_copy_into(_target_layout, restored)
	_target_layout.notify_changed()
	return true

func clear() -> void:
	undo_stack.clear()
	redo_stack.clear()

static func _copy_into(target: LDLayout, source: LDLayout) -> void:
	target.building_name = source.building_name
	target.grid_size = source.grid_size
	target.generation_seed = source.generation_seed
	target.floors = source.floors
	target.stairwells = source.stairwells
	target.metadata = source.metadata
	target.active_floor_index = source.active_floor_index
