@tool
class_name ArchEditor
extends Control
## The block editor: browse the catalog, preview, place, rotate, snap, resize, replace, change
## materials, select, validate, save and load. All logic is ArchEditorModel; this only draws it.
## Run res://tools/arch/editor.tscn in Godot (F6). Left mouse picks or places, right mouse
## drags to orbit, wheel zooms, R rotates the selection 90 degrees, Delete removes it,
## Ctrl+Z / Ctrl+Y undo and redo.

const SAVE_DIR := "res://data/arch/buildings/"

var model := ArchEditorModel.new()
var _list: ItemList
var _kit: OptionButton
var _query: LineEdit
var _status: Label
var _params: VBoxContainer
var _viewport: SubViewport
var _cam: Camera3D
var _root3d := Node3D.new()
var _built: Node3D
var _ghost: Node3D
var _place_comp := ""
var _yaw := 0.0
var _orbit := Vector2(-35.0, 30.0)
var _dist := 30.0
var _target := Vector3(0, 1.5, 0)
var _snap_mode := true

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var split := HSplitContainer.new()
	split.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(split)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 300
	split.add_child(side)
	_kit = OptionButton.new()
	_kit.add_item("all kits")
	for k in ArchCatalog.kit_names():
		_kit.add_item(k)
	_kit.item_selected.connect(func(_i): _refill())
	side.add_child(_kit)
	_query = LineEdit.new()
	_query.placeholder_text = "search"
	_query.text_changed.connect(func(_t): _refill())
	side.add_child(_query)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_pick_component)
	side.add_child(_list)
	var row := HFlowContainer.new()
	side.add_child(row)
	for b in [["Rotate", _rotate], ["Delete", _delete], ["Undo", _undo], ["Redo", _redo], ["Validate", _validate], ["Save", _save], ["Load", _load], ["Replace", _replace], ["Snap: on", _toggle_snap]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.pressed.connect(b[1].bind(btn) if b[0] == "Snap: on" else b[1])
		row.add_child(btn)
	_params = VBoxContainer.new()
	side.add_child(_params)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_status)
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.gui_input.connect(_on_view_input)
	split.add_child(holder)
	_viewport = SubViewport.new()
	holder.add_child(_viewport)
	_viewport.add_child(_root3d)
	_cam = Camera3D.new()
	_root3d.add_child(_cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	_root3d.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.13, 0.15)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.62, 0.66)
	_root3d.add_child(env)
	model.changed.connect(_on_changed)
	_refill()
	_orbit_camera()
	_on_changed()

func _refill() -> void:
	_list.clear()
	var kit := "" if _kit.selected <= 0 else _kit.get_item_text(_kit.selected)
	for id in model.browse(kit, "", _query.text):
		_list.add_item(id)

func _on_pick_component(i: int) -> void:
	_place_comp = _list.get_item_text(i)
	if _ghost != null:
		_ghost.queue_free()
	_ghost = ArchEditorModel.preview(_place_comp)
	_root3d.add_child(_ghost)
	_status.text = "placing %s: click in the view" % _place_comp

func _on_changed() -> void:
	if _built != null:
		_built.queue_free()
	_built = model.build({"collision": false})
	_root3d.add_child(_built)
	_show_params()
	_status.text = "%d placements, %d selected" % [model.asm.placements.size(), model.selection.size()]

func _show_params() -> void:
	for c in _params.get_children():
		c.queue_free()
	if model.selection.size() != 1:
		return
	var pl: ArchAssembly.Placement = model.asm.get_placement(model.selection[0])
	var l := Label.new()
	l.text = "#%d %s" % [pl.id, pl.part.id()]
	_params.add_child(l)
	for key: String in pl.part.def.ranges:
		var rng: Array = pl.part.def.ranges[key]
		if rng.size() != 2 or not (pl.part.params.get(key) is float or pl.part.params.get(key) is int):
			continue
		var h := HBoxContainer.new()
		var kl := Label.new()
		kl.text = key
		kl.custom_minimum_size.x = 90
		h.add_child(kl)
		var sp := SpinBox.new()
		sp.min_value = rng[0]
		sp.max_value = rng[1]
		sp.step = 0.05
		sp.value = float(pl.part.params[key])
		sp.value_changed.connect(func(v): model.set_param(key, v))
		h.add_child(sp)
		_params.add_child(h)

func _ground_point(pos: Vector2) -> Variant:
	var o := _cam.project_ray_origin(pos)
	var d := _cam.project_ray_normal(pos)
	if absf(d.y) < 0.001:
		return null
	var t := -o.y / d.y
	return o + d * t if t > 0.0 else null

func _on_view_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		if ev.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_orbit += Vector2(-ev.relative.x, ev.relative.y) * 0.3
			_orbit.y = clampf(_orbit.y, 5.0, 85.0)
			_orbit_camera()
		elif _ghost != null:
			var g = _ground_point(ev.position)
			if g != null:
				_ghost.position = model.snap_to_grid(g)
				_ghost.rotation_degrees.y = _yaw
	elif ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = maxf(3.0, _dist * 0.9)
			_orbit_camera()
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist = minf(200.0, _dist * 1.1)
			_orbit_camera()
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			var g = _ground_point(ev.position)
			if _place_comp != "" and g != null:
				if model.place(_place_comp, g, _yaw, {}, 1.0 if _snap_mode else 0.0) < 0:
					_status.text = model.last_error
			else:
				var o := _cam.project_ray_origin(ev.position)
				var id := model.pick(o, _cam.project_ray_normal(ev.position))
				model.select([id] if id >= 0 else [], ev.shift_pressed)
	elif ev is InputEventKey and ev.pressed:
		match ev.keycode:
			KEY_R:
				_yaw = fmod(_yaw + 90.0, 360.0)
				_rotate()
			KEY_DELETE:
				_delete()
			KEY_ESCAPE:
				_place_comp = ""
				if _ghost != null:
					_ghost.queue_free()
					_ghost = null
			KEY_Z:
				if ev.ctrl_pressed:
					_undo()
			KEY_Y:
				if ev.ctrl_pressed:
					_redo()

func _orbit_camera() -> void:
	var yaw := deg_to_rad(_orbit.x)
	var pitch := deg_to_rad(_orbit.y)
	_cam.position = _target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * _dist
	_cam.look_at(_target)

func _rotate() -> void:
	model.rotate_selected(90.0)

func _delete() -> void:
	model.delete_selected()

func _undo() -> void:
	model.undo()

func _redo() -> void:
	model.redo()

func _replace() -> void:
	if _place_comp != "":
		var dropped := model.replace_selected(_place_comp)
		_status.text = "replaced; %d connections dropped" % dropped.size()

func _toggle_snap(btn: Button) -> void:
	_snap_mode = not _snap_mode
	btn.text = "Snap: on" if _snap_mode else "Snap: off"

func _validate() -> void:
	var r := model.validate()
	var lines := PackedStringArray(["%d errors" % r.errors.size()])
	for i in mini(8, r.errors.size()):
		lines.append(r.errors[i].msg)
	_status.text = "\n".join(lines)

func _save() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	var f := model.path if model.path != "" else SAVE_DIR + "building.json"
	_status.text = ("saved " + f) if model.save(f) else model.last_error

func _load() -> void:
	var f := model.path if model.path != "" else SAVE_DIR + "building.json"
	_status.text = ("loaded " + f) if model.load_file(f) else model.last_error
