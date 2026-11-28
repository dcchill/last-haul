extends Node3D
## Debug browser for the prop library. Run with:
##   godot --path . res://scenes/tools/prop_browser.tscn
## Drag to orbit, wheel to zoom. Filter, step variants, show collision, test the search.

var _list: ItemList
var _filter: OptionButton
var _info: Label
var _pivot: Node3D
var _cam: Camera3D
var _holder: Node3D
var _shown: Array = []
var _def: Dictionary = {}
var _variant := 0
var _collision := false
var _yaw := -35.0
var _pitch := -20.0
var _dist := 5.0
var _spin := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 11
	_build_world()
	_build_ui()
	_apply_filter(0)

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.32, 0.34, 0.36)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.75, 0.8)
	e.ambient_light_energy = 0.55
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshKit.new()
	ground.box("concrete", Vector3(0, -0.05, 0), Vector3(60, 0.1, 60))
	add_child(ground.build_instance())
	_pivot = Node3D.new()
	add_child(_pivot)
	_cam = Camera3D.new()
	_pivot.add_child(_cam)
	_holder = Node3D.new()
	add_child(_holder)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	panel.custom_minimum_size = Vector2(340, 0)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_filter = OptionButton.new()
	_filter.add_item("all categories")
	for c in PropRegistry.categories():
		_filter.add_item(c)
	_filter.item_selected.connect(_apply_filter)
	box.add_child(_filter)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(_select)
	box.add_child(_list)
	var row := HBoxContainer.new()
	box.add_child(row)
	_button(row, "< Variant", func(): _step(-1))
	_button(row, "Variant >", func(): _step(1))
	_button(row, "Rotate", func():
		_spin += 45.0
		_show())
	var row2 := HBoxContainer.new()
	box.add_child(row2)
	_button(row2, "Collision", func():
		_collision = not _collision
		_show())
	_button(row2, "Test search", _test_search)
	_button(row2, "Check all", _check_all)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(320, 220)
	box.add_child(_info)

func _button(parent: Control, text: String, f: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(f)
	parent.add_child(b)

func _apply_filter(i: int) -> void:
	var cat := "" if i == 0 else _filter.get_item_text(i)
	_shown = PropRegistry.all().filter(func(d): return cat == "" or d.category == cat)
	_list.clear()
	for d in _shown:
		_list.add_item("%03d  %s" % [int(d.id), d.name])
	if not _shown.is_empty():
		_list.select(0)
		_select(0)

func _select(i: int) -> void:
	_def = _shown[i]
	_variant = 0
	_show()

func _step(dir: int) -> void:
	if _def.is_empty():
		return
	_variant = posmod(_variant + dir, _def.variants.size())
	_show()

func _show() -> void:
	for c in _holder.get_children():
		_holder.remove_child(c)
		c.queue_free()
	var root := PropRegistry.spawn(_holder, _def.key, Vector3.ZERO, _spin, _variant)
	var e := Props.entry(PropRegistry.variant_kind(_def, _variant))
	var box: AABB = e.mesh.get_aabb()
	if _collision:
		var mk := MeshKit.new()
		for c in e.cols:
			mk.box("light_green", c[0], Vector3(c[1]) + Vector3.ONE * 0.01)
		var mi := mk.build_instance(false)
		mi.transparency = 0.6
		root.add_child(mi)
	_dist = clampf(box.get_longest_axis_size() * 1.7, 1.2, 26.0)
	_pivot.position = box.get_center()
	_update_camera()
	_describe(box, e)

func _describe(box: AABB, e: Dictionary) -> void:
	var p: Dictionary = _def.placement
	var issues := PropRegistry.check(_def, _variant)
	var t := "%03d %s\nVariant %d/%d: %s\nClass: %s\nSize: %.2f x %.2f x %.2f m\nCollision boxes: %d\nPlaces: %s, %s, %s\nFaction: %s, rarity: %s" % [
		int(_def.id), _def.name, _variant + 1, _def.variants.size(), _def.variants[_variant].name, _def.gameplay,
		box.size.x, box.size.y, box.size.z, e.cols.size(), p.environment, p.surface, ", ".join(PackedStringArray(p.rooms)), p.faction, p.rarity]
	if _def.has("loot"):
		t += "\nLoot: %s%s%s" % [_def.loot.table, ", locked" if _def.loot.locked else "", ", hidden" if _def.loot.hidden else ""]
	t += "\n" + ("OK" if issues.is_empty() else "ISSUES: " + "; ".join(PackedStringArray(issues)))
	_info.text = t

func _test_search() -> void:
	if _def.is_empty() or not _def.has("loot"):
		_info.text = "%s is not searchable." % _def.get("name", "This prop")
		return
	var names: Array = []
	for s in ItemDB.roll_table(_def.loot.table, _rng):
		names.append("%s x%d" % [s.def().name, s.count])
	_info.text = "Rolled from %s:\n%s" % [_def.loot.table, "nothing" if names.is_empty() else "\n".join(PackedStringArray(names))]

func _check_all() -> void:
	var bad: Array = []
	for d in PropRegistry.all():
		for i in d.variants.size():
			for issue in PropRegistry.check(d, i):
				bad.append("%s [%s]: %s" % [d.key, d.variants[i].name, issue])
	_info.text = "All variants OK." if bad.is_empty() else "%d issues:\n%s" % [bad.size(), "\n".join(PackedStringArray(bad.slice(0, 10)))]

func _update_camera() -> void:
	_pivot.rotation_degrees = Vector3(_pitch, _yaw, 0)
	_cam.position = Vector3(0, 0, _dist)

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_yaw -= ev.relative.x * 0.35
		_pitch = clampf(_pitch - ev.relative.y * 0.35, -85.0, 10.0)
		_update_camera()
	elif ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = maxf(_dist * 0.9, 0.5)
			_update_camera()
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist = minf(_dist * 1.1, 60.0)
			_update_camera()
