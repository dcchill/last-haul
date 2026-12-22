extends SubViewportContainer
const Studio := preload("res://scripts/art/item_studio.gd")
var _lighting: WorldEnvironment
var _backdrop: TextureRect
var _variant := ""
## Static between drag events. Models use the same builder as loose items.
var vp := SubViewport.new()
var pivot := Node3D.new()
var camera := Camera3D.new()
var item: ItemStack
var _bounds := Vector3.ZERO
var _fit := 0.05

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stretch = true
	hide()
	vp.own_world_3d = true
	# One frame is drawn per change. Interpolation would catch the item halfway to its pose.
	vp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vp.transparent_bg = true
	vp.gui_disable_input = true
	add_child(vp)
	vp.add_child(pivot)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 3
	vp.add_child(camera)
	visibility_changed.connect(_refresh)
	resized.connect(_frame)
	_refresh()

func inspect(stack: ItemStack) -> void:
	var variant := ItemIcons.preview_key(stack) if stack else ""
	if stack == item and variant == _variant:
		return
	_variant = variant
	item = stack
	visible = item != null
	for child in pivot.get_children():
		pivot.remove_child(child)
		child.queue_free()
	if stack:
		# Loose guns lie flat on the ground. Here they stand in profile, muzzle to the right.
		var gun := stack.def().has("weapon")
		_set_lighting(gun or stack.def().has("part"))
		var model := WeaponModels.build_stack(stack) if gun else ItemModels.build_stack(stack)
		if gun:
			model.rotation.y = -PI * 0.5
		pivot.rotation = Vector3.ZERO
		pivot.add_child(model)
		var bounds := ItemModels.visual_bounds(model)
		model.position -= bounds.get_center()
		_bounds = bounds.size
		pivot.rotation = Studio.pose(stack,_bounds)
	_frame()

func _set_lighting(equipment: bool) -> void:
	if _lighting and equipment == (_backdrop != null):
		return
	if _lighting:
		_lighting.free()
	_lighting = Studio.light(vp, equipment)
	if equipment:
		_backdrop = Studio.backdrop(self)
	elif _backdrop:
		_backdrop.free()
		_backdrop = null

## Camera height that holds the item as it is turned now, in this wide or narrow pane.
func _needed() -> float:
	var b := pivot.basis
	var w := absf(b.x.x) * _bounds.x + absf(b.y.x) * _bounds.y + absf(b.z.x) * _bounds.z
	var h := absf(b.x.y) * _bounds.x + absf(b.y.y) * _bounds.y + absf(b.z.y) * _bounds.z
	return Studio.fit(w, h, size)

func _frame() -> void:
	_fit = _needed()
	camera.size = _fit
	_refresh()

func _refresh() -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE if is_visible_in_tree() and item else SubViewport.UPDATE_DISABLED

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pivot.rotation.y += e.relative.x * 0.016
		pivot.rotation.x = clampf(pivot.rotation.x + e.relative.y * 0.016, -1.5, 1.5)
		# Back off only when turning would clip it, so the zoom does not pump.
		camera.size = maxf(_fit, _needed())
		_refresh()
