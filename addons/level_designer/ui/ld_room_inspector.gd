@tool
class_name LDRoomInspector
extends VBoxContainer
## Inspector panel for inspecting and modifying properties of selected rooms and openings.

signal room_property_changed(room_id: String)
signal opening_property_changed(opening_id: String)

var layout: LDLayout = null
var current_target_type: String = "none"
var current_target_id: String = ""

# Room UI
var name_edit: LineEdit
var type_option: OptionButton
var pos_x_spin: SpinBox
var pos_y_spin: SpinBox
var size_w_spin: SpinBox
var size_h_spin: SpinBox
var floor_lbl: Label

# Opening UI
var op_type_option: OptionButton
var op_width_spin: SpinBox
var op_height_spin: SpinBox
var op_sill_spin: SpinBox
var op_exterior_check: CheckBox

var room_container: VBoxContainer
var opening_container: VBoxContainer
var empty_lbl: Label

func _ready() -> void:
	custom_minimum_size = Vector2(240, 0)
	_build_ui()

func _build_ui() -> void:
	var title := Label.new()
	title.text = "Item Inspector"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var sep := HSeparator.new()
	add_child(sep)

	empty_lbl = Label.new()
	empty_lbl.text = "No item selected.\nClick on a room or opening."
	empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(empty_lbl)

	# --- ROOM CONTAINER ---
	room_container = VBoxContainer.new()
	room_container.visible = false
	add_child(room_container)

	var r_name_lbl := Label.new()
	r_name_lbl.text = "Room Name:"
	room_container.add_child(r_name_lbl)
	name_edit = LineEdit.new()
	name_edit.text_changed.connect(_on_room_name_changed)
	room_container.add_child(name_edit)

	var r_type_lbl := Label.new()
	r_type_lbl.text = "Room Type:"
	room_container.add_child(r_type_lbl)
	type_option = OptionButton.new()
	for t in ["office", "lab", "biolab", "meeting", "storage", "armory", "server", "security", "entrance", "break", "restroom", "utility"]:
		type_option.add_item(t.capitalize())
	type_option.item_selected.connect(_on_room_type_selected)
	room_container.add_child(type_option)

	var r_pos_lbl := Label.new()
	r_pos_lbl.text = "Position (X, Y):"
	room_container.add_child(r_pos_lbl)
	var pos_row := HBoxContainer.new()
	room_container.add_child(pos_row)
	pos_x_spin = SpinBox.new()
	pos_x_spin.min_value = -500; pos_x_spin.max_value = 500; pos_x_spin.step = 0.5
	pos_x_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pos_x_spin.value_changed.connect(_on_room_geom_changed)
	pos_row.add_child(pos_x_spin)
	pos_y_spin = SpinBox.new()
	pos_y_spin.min_value = -500; pos_y_spin.max_value = 500; pos_y_spin.step = 0.5
	pos_y_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pos_y_spin.value_changed.connect(_on_room_geom_changed)
	pos_row.add_child(pos_y_spin)

	var r_size_lbl := Label.new()
	r_size_lbl.text = "Dimensions (W, H):"
	room_container.add_child(r_size_lbl)
	var size_row := HBoxContainer.new()
	room_container.add_child(size_row)
	size_w_spin = SpinBox.new()
	size_w_spin.min_value = 1; size_w_spin.max_value = 200; size_w_spin.step = 0.5
	size_w_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_w_spin.value_changed.connect(_on_room_geom_changed)
	size_row.add_child(size_w_spin)
	size_h_spin = SpinBox.new()
	size_h_spin.min_value = 1; size_h_spin.max_value = 200; size_h_spin.step = 0.5
	size_h_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_h_spin.value_changed.connect(_on_room_geom_changed)
	size_row.add_child(size_h_spin)

	floor_lbl = Label.new()
	floor_lbl.text = "Floor: 1"
	room_container.add_child(floor_lbl)

	# --- OPENING CONTAINER ---
	opening_container = VBoxContainer.new()
	opening_container.visible = false
	add_child(opening_container)

	var op_t_lbl := Label.new()
	op_t_lbl.text = "Opening Type:"
	opening_container.add_child(op_t_lbl)
	op_type_option = OptionButton.new()
	op_type_option.add_item("Door", LDTypes.OpeningType.DOOR)
	op_type_option.add_item("Double Door", LDTypes.OpeningType.DOUBLE_DOOR)
	op_type_option.add_item("Window", LDTypes.OpeningType.WINDOW)
	op_type_option.add_item("Archway", LDTypes.OpeningType.ARCHWAY)
	op_type_option.item_selected.connect(_on_opening_type_selected)
	opening_container.add_child(op_type_option)

	var op_w_lbl := Label.new()
	op_w_lbl.text = "Width (m):"
	opening_container.add_child(op_w_lbl)
	op_width_spin = SpinBox.new()
	op_width_spin.min_value = 0.5; op_width_spin.max_value = 10.0; op_width_spin.step = 0.1
	op_width_spin.value_changed.connect(_on_opening_dim_changed)
	opening_container.add_child(op_width_spin)

	var op_h_lbl := Label.new()
	op_h_lbl.text = "Height (m):"
	opening_container.add_child(op_h_lbl)
	op_height_spin = SpinBox.new()
	op_height_spin.min_value = 0.5; op_height_spin.max_value = 10.0; op_height_spin.step = 0.1
	op_height_spin.value_changed.connect(_on_opening_dim_changed)
	opening_container.add_child(op_height_spin)

	var op_s_lbl := Label.new()
	op_s_lbl.text = "Sill Height (m):"
	opening_container.add_child(op_s_lbl)
	op_sill_spin = SpinBox.new()
	op_sill_spin.min_value = 0.0; op_sill_spin.max_value = 5.0; op_sill_spin.step = 0.1
	op_sill_spin.value_changed.connect(_on_opening_dim_changed)
	opening_container.add_child(op_sill_spin)

	op_exterior_check = CheckBox.new()
	op_exterior_check.text = "Exterior Opening"
	op_exterior_check.toggled.connect(func(v):
		var op := _get_current_opening()
		if op != null:
			op.is_exterior = v
			opening_property_changed.emit(op.id)
			if layout != null: layout.notify_changed()
	)
	opening_container.add_child(op_exterior_check)

func inspect_target(type: String, id: String) -> void:
	current_target_type = type
	current_target_id = id

	empty_lbl.visible = (type == "none" or id.is_empty())
	room_container.visible = (type == "room" and not id.is_empty())
	opening_container.visible = (type == "opening" and not id.is_empty())

	if type == "room":
		var room := _get_current_room()
		if room != null:
			name_edit.text = room.name
			for i in range(type_option.item_count):
				if type_option.get_item_text(i).to_lower() == room.room_type.to_lower():
					type_option.select(i)
					break
			pos_x_spin.set_value_no_signal(room.rect.position.x)
			pos_y_spin.set_value_no_signal(room.rect.position.y)
			size_w_spin.set_value_no_signal(room.rect.size.x)
			size_h_spin.set_value_no_signal(room.rect.size.y)
			floor_lbl.text = "Floor: %d" % (room.floor_index + 1)

	elif type == "opening":
		var op := _get_current_opening()
		if op != null:
			for i in range(op_type_option.item_count):
				if op_type_option.get_item_id(i) == op.type:
					op_type_option.select(i)
					break
			op_width_spin.set_value_no_signal(op.width)
			op_height_spin.set_value_no_signal(op.height)
			op_sill_spin.set_value_no_signal(op.sill_height)
			op_exterior_check.set_pressed_no_signal(op.is_exterior)

func _get_current_room() -> LDRoom:
	if layout == null or current_target_type != "room":
		return null
	return layout.get_active_floor().get_room(current_target_id)

func _get_current_opening() -> LDOpening:
	if layout == null or current_target_type != "opening":
		return null
	for op in layout.get_active_floor().openings:
		if op.id == current_target_id:
			return op
	return null

func _on_room_name_changed(new_name: String) -> void:
	var r := _get_current_room()
	if r != null:
		r.name = new_name
		room_property_changed.emit(r.id)
		layout.notify_changed()

func _on_room_type_selected(index: int) -> void:
	var r := _get_current_room()
	if r != null:
		r.room_type = type_option.get_item_text(index).to_lower()
		room_property_changed.emit(r.id)
		layout.notify_changed()

func _on_room_geom_changed(_val: float) -> void:
	var r := _get_current_room()
	if r != null:
		r.rect = Rect2(pos_x_spin.value, pos_y_spin.value, size_w_spin.value, size_h_spin.value)
		room_property_changed.emit(r.id)
		layout.notify_changed()

func _on_opening_type_selected(index: int) -> void:
	var op := _get_current_opening()
	if op != null:
		op.type = op_type_option.get_item_id(index)
		opening_property_changed.emit(op.id)
		layout.notify_changed()

func _on_opening_dim_changed(_val: float) -> void:
	var op := _get_current_opening()
	if op != null:
		op.width = op_width_spin.value
		op.height = op_height_spin.value
		op.sill_height = op_sill_spin.value
		opening_property_changed.emit(op.id)
		layout.notify_changed()
