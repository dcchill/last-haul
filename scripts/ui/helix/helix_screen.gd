extends PanelContainer
## The bunker uses the same clinical view as the physical tablet.
signal closed
var assay := preload("res://scripts/ui/helix/assay.gd").new()
var nodes: Array:
	get: return assay.nodes

func _ready() -> void:
	theme = preload("res://scripts/field_os/ui.gd").skin(1)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_theme_stylebox_override("panel",preload("res://scripts/field_os/ui.gd").box(Color("10151b"),24))
	var column := VBoxContainer.new()
	add_child(column)
	var bar := HBoxContainer.new()
	column.add_child(bar)
	var label := UITheme.label("EIDOLON    /    HELIX     •     CLINICAL",24,Color("bed8dc"))
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(label)
	bar.add_child(UITheme.button("Return",close,160))
	column.add_child(assay)

func select(fid: String, _tier: int) -> void:
	assay.pick(fid)

func close() -> void:
	closed.emit()
	queue_free()

## Runs before the bunker's own handler, so Esc and Tab leave this screen first.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		close()
