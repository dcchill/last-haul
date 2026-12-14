extends SubViewportContainer
## Static between drag events. Models use the same builder as loose items.
var vp := SubViewport.new()
var pivot := Node3D.new()
var camera := Camera3D.new()
var item: ItemStack

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stretch = true
	hide()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.gui_disable_input = true
	add_child(vp)
	vp.add_child(pivot)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 3
	vp.add_child(camera)
	for rot in [Vector3(-35,-25,0), Vector3(15,120,0)]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = rot
		vp.add_child(lamp)
	visibility_changed.connect(_refresh)
	resized.connect(_refresh)
	_refresh()

func inspect(stack: ItemStack) -> void:
	if stack == item:
		return
	item = stack
	visible = item != null
	for child in pivot.get_children():
		child.queue_free()
	if stack:
		var model := ItemModels.build_stack(stack)
		pivot.rotation = Vector3.ZERO
		pivot.add_child(model)
		var bounds := AABB()
		for piece in model.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = piece.global_transform * piece.get_aabb()
			bounds = bounds.merge(box) if bounds.has_volume() else box
		model.position -= bounds.get_center()
		camera.size = maxf(0.05, bounds.size.length() * 1.06)
		pivot.rotation = Vector3(0.32, -0.41, 0)
	_refresh()

func _refresh() -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE if is_visible_in_tree() and item else SubViewport.UPDATE_DISABLED

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pivot.rotation.y += e.relative.x * 0.016
		pivot.rotation.x = clampf(pivot.rotation.x + e.relative.y * 0.016, -1.5, 1.5)
		_refresh()
