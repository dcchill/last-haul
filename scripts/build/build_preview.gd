class_name BuildPreview
extends SubViewportContainer
## The interactive 3D preview of the selected furniture: drag to turn it, wheel to zoom, double
## click to reset. It lives in its own world (no physics, scripts, audio or interaction), renders
## only while the catalog is open, and swaps variant materials in place.

const FOV := 32.0
const DEFAULT_YAW := BuildThumbs.YAW
const DEFAULT_PITCH := BuildThumbs.PITCH

var _vp: SubViewport
var _pivot: Node3D
var _cam: Camera3D
var _model: MeshInstance3D
var _box := AABB()
var _yaw := DEFAULT_YAW
var _pitch := DEFAULT_PITCH
var _zoom := 1.0
var _dragging := false
var _touched := false
var _def_id := ""

func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(200, 180)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.audio_listener_enable_3d = false
	_vp.physics_object_picking = false
	_vp.handle_input_locally = false
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	var parts := BuildThumbs.make_stage(_vp, FOV)
	_pivot = parts.pivot
	_cam = parts.cam
	tooltip_text = "Drag to turn, wheel to zoom, double-click to reset"

func show_model(def_id: String, variant: String) -> void:
	if def_id != _def_id or _model == null:
		_def_id = def_id
		if _model != null:
			_model.queue_free()
			_model = null
		var m := BuildThumbs.make_model(def_id, variant)
		if m == null:
			return
		_model = m as MeshInstance3D
		_pivot.add_child(_model)
		_box = _model.mesh.get_aabb()
		reset_view()
	else:
		BuildThumbs.apply_variant(_model, def_id, variant)

func reset_view() -> void:
	_yaw = DEFAULT_YAW
	_pitch = DEFAULT_PITCH
	_zoom = 1.0
	_touched = false
	_apply()

func _apply() -> void:
	if _model == null:
		return
	_cam.global_transform = BuildThumbs.frame(_box, FOV, _yaw, _pitch, _zoom)

func _process(dt: float) -> void:
	if _model != null and not _touched and is_visible_in_tree():
		_yaw += dt * 0.25
		_apply()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				_dragging = mb.pressed
				if mb.pressed:
					_touched = true
				if mb.double_click:
					reset_view()
			MOUSE_BUTTON_WHEEL_UP:
				_zoom = clampf(_zoom * 0.9, 0.35, 2.0)
				_touched = true
				_apply()
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom = clampf(_zoom / 0.9, 0.35, 2.0)
				_touched = true
				_apply()
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * 0.012
		_pitch = clampf(_pitch + mm.relative.y * 0.01, deg_to_rad(-10.0), deg_to_rad(70.0))
		_apply()
		accept_event()

func release() -> void:
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _model != null:
		_model.queue_free()
		_model = null
