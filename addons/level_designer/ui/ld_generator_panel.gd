@tool
class_name LDGeneratorPanel
extends VBoxContainer
## Parameter configuration panel for generating procedural layouts.

signal generate_requested(params: LDGeneratorParams)
signal validate_requested()

var seed_spin: SpinBox
var building_name_edit: LineEdit
var num_floors_spin: SpinBox
var width_spin: SpinBox
var depth_spin: SpinBox
var style_option: OptionButton
var wing_option: OptionButton
var corridor_width_spin: SpinBox
var connect_loops_spin: SpinBox

func _ready() -> void:
	custom_minimum_size = Vector2(240, 0)
	_build_ui()

func _build_ui() -> void:
	# Header
	var title := Label.new()
	title.text = "Generation Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var sep := HSeparator.new()
	add_child(sep)

	# Building Name
	var name_lbl := Label.new()
	name_lbl.text = "Building Name:"
	add_child(name_lbl)
	building_name_edit = LineEdit.new()
	building_name_edit.text = "Facility_Alpha"
	add_child(building_name_edit)

	# Seed
	var seed_lbl := Label.new()
	seed_lbl.text = "Seed:"
	add_child(seed_lbl)
	var seed_row := HBoxContainer.new()
	add_child(seed_row)
	seed_spin = SpinBox.new()
	seed_spin.min_value = 0
	seed_spin.max_value = 99999999
	seed_spin.value = 12345
	seed_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_row.add_child(seed_spin)

	var random_btn := Button.new()
	random_btn.text = "Dice"
	random_btn.pressed.connect(func(): seed_spin.value = randi() % 9999999)
	seed_row.add_child(random_btn)

	# Architectural Style
	var style_lbl := Label.new()
	style_lbl.text = "Architectural Style:"
	add_child(style_lbl)
	style_option = OptionButton.new()
	style_option.add_item("Office Complex", LDGeneratorParams.ArchitecturalStyle.OFFICE_COMPLEX)
	style_option.add_item("Research Facility", LDGeneratorParams.ArchitecturalStyle.RESEARCH_FACILITY)
	style_option.add_item("Medical Clinic", LDGeneratorParams.ArchitecturalStyle.MEDICAL_CLINIC)
	style_option.add_item("Military Bunker", LDGeneratorParams.ArchitecturalStyle.MILITARY_BUNKER)
	style_option.select(1) # Default: Research
	add_child(style_option)

	# Wing Layout
	var wing_lbl := Label.new()
	wing_lbl.text = "Wing Layout:"
	add_child(wing_lbl)
	wing_option = OptionButton.new()
	wing_option.add_item("Central Spine", LDGeneratorParams.WingLayout.CENTRAL_SPINE)
	wing_option.add_item("Central Hub / Atrium", LDGeneratorParams.WingLayout.CENTRAL_HUB)
	wing_option.add_item("L-Shape Wings", LDGeneratorParams.WingLayout.L_SHAPE)
	wing_option.select(0)
	add_child(wing_option)

	# Dimensions
	var dim_lbl := Label.new()
	dim_lbl.text = "Dimensions (WxD meters):"
	add_child(dim_lbl)
	var dim_row := HBoxContainer.new()
	add_child(dim_row)
	width_spin = SpinBox.new()
	width_spin.min_value = 16
	width_spin.max_value = 200
	width_spin.value = 48
	width_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dim_row.add_child(width_spin)
	depth_spin = SpinBox.new()
	depth_spin.min_value = 16
	depth_spin.max_value = 200
	depth_spin.value = 36
	depth_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dim_row.add_child(depth_spin)

	# Floors
	var fl_lbl := Label.new()
	fl_lbl.text = "Number of Floors:"
	add_child(fl_lbl)
	num_floors_spin = SpinBox.new()
	num_floors_spin.min_value = 1
	num_floors_spin.max_value = 10
	num_floors_spin.value = 1
	add_child(num_floors_spin)

	# Corridor Width
	var cor_lbl := Label.new()
	cor_lbl.text = "Corridor Width (m):"
	add_child(cor_lbl)
	corridor_width_spin = SpinBox.new()
	corridor_width_spin.min_value = 1.0
	corridor_width_spin.max_value = 6.0
	corridor_width_spin.step = 0.5
	corridor_width_spin.value = 2.0
	add_child(corridor_width_spin)

	# Loops ratio
	var loop_lbl := Label.new()
	loop_lbl.text = "Tactical Loop Ratio:"
	add_child(loop_lbl)
	connect_loops_spin = SpinBox.new()
	connect_loops_spin.min_value = 0.0
	connect_loops_spin.max_value = 1.0
	connect_loops_spin.step = 0.05
	connect_loops_spin.value = 0.3
	add_child(connect_loops_spin)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(spacer)

	# Action Buttons
	var gen_btn := Button.new()
	gen_btn.text = "Generate Layout"
	gen_btn.modulate = Color(0.4, 0.9, 0.5)
	gen_btn.pressed.connect(_on_generate_pressed)
	add_child(gen_btn)

	var val_btn := Button.new()
	val_btn.text = "Validate Connectivity"
	val_btn.pressed.connect(func(): validate_requested.emit())
	add_child(val_btn)

func get_params() -> LDGeneratorParams:
	var p := LDGeneratorParams.new()
	p.seed_value = int(seed_spin.value)
	p.building_name = building_name_edit.text
	p.num_floors = int(num_floors_spin.value)
	p.building_width = width_spin.value
	p.building_depth = depth_spin.value
	p.style = style_option.get_selected_id()
	p.wing_layout = wing_option.get_selected_id()
	p.corridor_width = corridor_width_spin.value
	p.connect_loops_ratio = connect_loops_spin.value
	return p

func _on_generate_pressed() -> void:
	generate_requested.emit(get_params())
