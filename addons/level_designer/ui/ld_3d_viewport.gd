@tool
class_name LD3DViewport
extends SubViewportContainer
## 3D preview viewport with orbital camera controls for visualizing generated architecture.

var sub_viewport: SubViewport
var camera: Camera3D
var camera_pivot: Node3D
var current_model: Node3D = null

var _is_orbiting: bool = false
var _is_panning: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _cam_distance: float = 35.0
var _cam_yaw: float = -45.0
var _cam_pitch: float = -30.0

func _ready() -> void:
	stretch = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	sub_viewport = SubViewport.new()
	sub_viewport.own_world_3d = true
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sub_viewport)

	# Setup WorldEnvironment
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.12, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.65, 0.7)
	env_node.environment = env
	sub_viewport.add_child(env_node)

	# Directional Sun Light
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 45, 0)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sub_viewport.add_child(sun)

	# Camera Rig
	camera_pivot = Node3D.new()
	sub_viewport.add_child(camera_pivot)

	camera = Camera3D.new()
	camera.current = true
	camera.fov = 60.0
	camera.near = 0.1
	camera.far = 500.0
	camera_pivot.add_child(camera)

	_update_camera_transform()

func set_model(model: Node3D) -> void:
	if current_model != null and is_instance_valid(current_model):
		current_model.queue_free()
	current_model = model
	if current_model != null:
		sub_viewport.add_child(current_model)

func clear_model() -> void:
	if current_model != null and is_instance_valid(current_model):
		current_model.queue_free()
		current_model = null

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_is_orbiting = mb.pressed
			_last_mouse_pos = mb.position
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_is_panning = mb.pressed
			_last_mouse_pos = mb.position
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_distance = maxf(_cam_distance * 0.85, 2.0)
			_update_camera_transform()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_distance = minf(_cam_distance * 1.15, 200.0)
			_update_camera_transform()

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var delta := mm.position - _last_mouse_pos
		_last_mouse_pos = mm.position

		if _is_orbiting:
			_cam_yaw -= delta.x * 0.4
			_cam_pitch = clampf(_cam_pitch - delta.y * 0.4, -85.0, 85.0)
			_update_camera_transform()
		elif _is_panning:
			var right := camera.global_transform.basis.x
			var up := camera.global_transform.basis.y
			var pan_speed := _cam_distance * 0.0015
			camera_pivot.position -= (right * delta.x - up * delta.y) * pan_speed

func _update_camera_transform() -> void:
	if camera_pivot == null or camera == null:
		return
	camera_pivot.rotation_degrees = Vector3(_cam_pitch, _cam_yaw, 0)
	camera.position = Vector3(0, 0, _cam_distance)
