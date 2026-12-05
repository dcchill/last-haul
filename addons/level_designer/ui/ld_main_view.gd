@tool
class_name LDMainView
extends Control
## Main editor workspace combining 2D Floor Plan, 3D Preview, Generator, and Inspector.

var layout: LDLayout
var history: LDHistory
var asset_library: LDAssetLibrary

# Sub-views
var canvas_2d: LDFloorPlanCanvas
var viewport_3d: LD3DViewport
var generator_panel: LDGeneratorPanel
var inspector_panel: LDRoomInspector

# UI elements
var floor_option: OptionButton
var tool_button_group: ButtonGroup
var status_label: Label
var split_container: HSplitContainer
var save_dialog: FileDialog
var load_dialog: FileDialog
var export_dialog: FileDialog

func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	layout = LDLayout.new()
	history = LDHistory.new(layout)
	asset_library = LDAssetLibrary.create_default_library()

	_build_ui()
	_update_floor_options()
	_update_view_models()

func _build_ui() -> void:
	var main_vbox := VBoxContainer.new()
	main_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(main_vbox)

	# 1. Top Toolbar
	var toolbar := _create_toolbar()
	main_vbox.add_child(toolbar)

	# 2. Main Work Area (Split View: Left Canvas 2D + Right 3D Viewport & Side Panels)
	split_container = HSplitContainer.new()
	split_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split_container.split_offset = 650
	main_vbox.add_child(split_container)

	# Left: 2D Floor Plan Canvas
	var left_box := VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split_container.add_child(left_box)

	canvas_2d = LDFloorPlanCanvas.new()
	canvas_2d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_2d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_2d.set_layout(layout, history)
	canvas_2d.selection_changed.connect(_on_canvas_selection_changed)
	canvas_2d.status_message.connect(_set_status)
	left_box.add_child(canvas_2d)

	# Right: 3D Viewport & Collapsible Side Panels
	var right_box := HSplitContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_box.split_offset = 400
	split_container.add_child(right_box)

	viewport_3d = LD3DViewport.new()
	right_box.add_child(viewport_3d)

	# Right-side Tabs (Generator & Inspector)
	var tab_container := TabContainer.new()
	tab_container.custom_minimum_size = Vector2(260, 0)
	right_box.add_child(tab_container)

	generator_panel = LDGeneratorPanel.new()
	generator_panel.name = "Generate"
	generator_panel.generate_requested.connect(_on_generate_requested)
	generator_panel.validate_requested.connect(_on_validate_requested)
	tab_container.add_child(generator_panel)

	inspector_panel = LDRoomInspector.new()
	inspector_panel.name = "Inspector"
	inspector_panel.layout = layout
	tab_container.add_child(inspector_panel)

	# 3. Bottom Status Bar
	var status_bar := HBoxContainer.new()
	status_bar.custom_minimum_size = Vector2(0, 24)
	main_vbox.add_child(status_bar)

	status_label = Label.new()
	status_label.text = "Ready. Select a tool or generate a layout."
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_bar.add_child(status_label)

	# Setup File Dialogs
	_setup_dialogs()

func _create_toolbar() -> HBoxContainer:
	var tb := HBoxContainer.new()
	tb.custom_minimum_size = Vector2(0, 36)

	# Floor selection
	var fl_lbl := Label.new()
	fl_lbl.text = "Floor:"
	tb.add_child(fl_lbl)

	floor_option = OptionButton.new()
	floor_option.item_selected.connect(_on_floor_selected)
	tb.add_child(floor_option)

	var add_fl_btn := Button.new()
	add_fl_btn.text = "+ Floor"
	add_fl_btn.pressed.connect(_on_add_floor_pressed)
	tb.add_child(add_fl_btn)

	var del_fl_btn := Button.new()
	del_fl_btn.text = "- Floor"
	del_fl_btn.pressed.connect(_on_delete_floor_pressed)
	tb.add_child(del_fl_btn)

	tb.add_child(VSeparator.new())

	# Tool modes
	tool_button_group = ButtonGroup.new()

	var tools := [
		["Select", LDTypes.ToolMode.SELECT],
		["Room", LDTypes.ToolMode.ROOM],
		["Corridor", LDTypes.ToolMode.CORRIDOR],
		["Door", LDTypes.ToolMode.DOOR],
		["Window", LDTypes.ToolMode.WINDOW],
		["Erase", LDTypes.ToolMode.ERASE],
	]

	for t_info in tools:
		var btn := Button.new()
		btn.text = t_info[0]
		btn.toggle_mode = true
		btn.button_group = tool_button_group
		var mode: int = t_info[1]
		btn.pressed.connect(func(): _set_tool_mode(mode))
		if mode == LDTypes.ToolMode.SELECT:
			btn.button_pressed = true
		tb.add_child(btn)

	tb.add_child(VSeparator.new())

	# Snap Grid Toggle
	var snap_btn := CheckButton.new()
	snap_btn.text = "Snap"
	snap_btn.button_pressed = true
	snap_btn.toggled.connect(func(v): canvas_2d.snap_enabled = v)
	tb.add_child(snap_btn)

	# Undo / Redo
	var undo_btn := Button.new()
	undo_btn.text = "Undo"
	undo_btn.pressed.connect(_on_undo_pressed)
	tb.add_child(undo_btn)

	var redo_btn := Button.new()
	redo_btn.text = "Redo"
	redo_btn.pressed.connect(_on_redo_pressed)
	tb.add_child(redo_btn)

	tb.add_child(VSeparator.new())

	# Save / Load / 3D Update / Export
	var save_btn := Button.new()
	save_btn.text = "Save Layout"
	save_btn.pressed.connect(func(): save_dialog.popup_centered(Vector2i(600, 450)))
	tb.add_child(save_btn)

	var load_btn := Button.new()
	load_btn.text = "Load Layout"
	load_btn.pressed.connect(func(): load_dialog.popup_centered(Vector2i(600, 450)))
	tb.add_child(load_btn)

	var update_3d_btn := Button.new()
	update_3d_btn.text = "Rebuild 3D"
	update_3d_btn.modulate = Color(0.4, 0.8, 1.0)
	update_3d_btn.pressed.connect(_rebuild_3d_preview)
	tb.add_child(update_3d_btn)

	var export_btn := Button.new()
	export_btn.text = "Export Scene"
	export_btn.modulate = Color(0.4, 1.0, 0.4)
	export_btn.pressed.connect(func(): export_dialog.popup_centered(Vector2i(600, 450)))
	tb.add_child(export_btn)

	return tb

func _setup_dialogs() -> void:
	save_dialog = FileDialog.new()
	save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	save_dialog.add_filter("*.json", "Level Designer Layout (*.json)")
	save_dialog.file_selected.connect(_on_save_file_selected)
	add_child(save_dialog)

	load_dialog = FileDialog.new()
	load_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	load_dialog.add_filter("*.json", "Level Designer Layout (*.json)")
	load_dialog.file_selected.connect(_on_load_file_selected)
	add_child(load_dialog)

	export_dialog = FileDialog.new()
	export_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	export_dialog.add_filter("*.tscn", "Godot Scene (*.tscn)")
	export_dialog.file_selected.connect(_on_export_file_selected)
	add_child(export_dialog)

func _set_tool_mode(mode: int) -> void:
	if canvas_2d != null:
		canvas_2d.tool_mode = mode
		_set_status("Tool: %s" % ["Select", "Room", "Corridor", "Door", "Window", "Erase"][mode])

func _update_floor_options() -> void:
	if floor_option == null or layout == null:
		return
	floor_option.clear()
	for i in range(layout.floors.size()):
		floor_option.add_item(layout.floors[i].name, i)
	floor_option.select(layout.active_floor_index)

func _on_floor_selected(index: int) -> void:
	if layout != null:
		layout.set_active_floor(index)
		canvas_2d.queue_redraw()
		_set_status("Active floor: %s" % layout.floors[index].name)

func _on_add_floor_pressed() -> void:
	if history: history.record_state()
	var new_fl := layout.add_floor()
	_update_floor_options()
	layout.set_active_floor(new_fl.floor_index)
	_set_status("Added %s" % new_fl.name)
	_rebuild_3d_preview()

func _on_delete_floor_pressed() -> void:
	if layout.floors.size() <= 1:
		_set_status("Cannot delete the only floor.")
		return
	if history: history.record_state()
	layout.remove_floor(layout.active_floor_index)
	_update_floor_options()
	_set_status("Deleted floor.")
	_rebuild_3d_preview()

func _on_canvas_selection_changed(type: String, id: String) -> void:
	if inspector_panel != null:
		inspector_panel.inspect_target(type, id)

func _on_undo_pressed() -> void:
	if history and history.undo():
		_update_floor_options()
		canvas_2d.queue_redraw()
		_rebuild_3d_preview()
		_set_status("Undo")

func _on_redo_pressed() -> void:
	if history and history.redo():
		_update_floor_options()
		canvas_2d.queue_redraw()
		_rebuild_3d_preview()
		_set_status("Redo")

func _on_generate_requested(params: LDGeneratorParams) -> void:
	if history: history.record_state()
	var new_layout := LDLayoutGenerator.generate(params)

	layout.building_name = new_layout.building_name
	layout.generation_seed = new_layout.generation_seed
	layout.floors = new_layout.floors
	layout.stairwells = new_layout.stairwells
	layout.active_floor_index = 0

	_update_floor_options()
	canvas_2d.queue_redraw()
	_rebuild_3d_preview()

	var val := LDConnectivityValidator.validate(layout)
	_set_status("Generated '%s' (%d rooms, validation: %s)" % [
		layout.building_name,
		layout.get_all_rooms().size(),
		"PASS" if val.is_valid else "ISSUES DETECTED"
	])

func _on_validate_requested() -> void:
	var val := LDConnectivityValidator.validate(layout)
	var msg := "Validation %s: %d/%d accessible." % [
		"PASSED" if val.is_valid else "FAILED",
		val.accessible_rooms_count,
		val.total_rooms_checked
	]
	if not val.errors.is_empty():
		msg += " " + val.errors[0]
	_set_status(msg)

func _rebuild_3d_preview() -> void:
	if viewport_3d == null or layout == null:
		return
	var model := LDSceneConstructor.construct_full_level(layout, null, asset_library, false)
	viewport_3d.set_model(model)

func _on_save_file_selected(path: String) -> void:
	var err := layout.save_to_json_file(path)
	if err == OK:
		_set_status("Saved layout to %s" % path.get_file())
	else:
		_set_status("Error saving layout: %d" % err)

func _on_load_file_selected(path: String) -> void:
	var loaded := LDLayout.load_from_json_file(path)
	if loaded != null:
		if history: history.record_state()
		layout.building_name = loaded.building_name
		layout.generation_seed = loaded.generation_seed
		layout.floors = loaded.floors
		layout.stairwells = loaded.stairwells
		layout.active_floor_index = 0
		_update_floor_options()
		canvas_2d.queue_redraw()
		_rebuild_3d_preview()
		_set_status("Loaded layout from %s" % path.get_file())
	else:
		_set_status("Failed to load layout from %s" % path.get_file())

func _on_export_file_selected(path: String) -> void:
	var model := LDSceneConstructor.construct_full_level(layout, null, asset_library, true)
	var err := LDSceneConstructor.export_to_scene_file(model, path)
	if err == OK:
		_set_status("Successfully exported scene to %s" % path)
	else:
		_set_status("Error exporting scene: %d" % err)

func _update_view_models() -> void:
	_rebuild_3d_preview()

func _set_status(text: String) -> void:
	if status_label != null:
		status_label.text = text
