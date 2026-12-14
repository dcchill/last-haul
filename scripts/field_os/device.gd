extends SubViewportContainer
## Dedicated first-person render layer. Prevents near walls clipping through the display.
const RES := Vector2i(1360, 800)
const GLASS := Vector2(0.175, 0.10294)
var view := SubViewport.new()
var screen := SubViewport.new()
var cam := Camera3D.new()
var rig := Node3D.new()
var panel := MeshInstance3D.new()
var display := StandardMaterial3D.new()
var housing := preload("res://scripts/field_os/housing.gd").new()
var fill := OmniLight3D.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	stretch = true
	view.transparent_bg = true
	view.own_world_3d = true
	view.gui_disable_input = true
	add_child(view)
	cam.near = 0.01
	cam.fov = 22.0
	view.add_child(cam)
	view.add_child(rig)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-36, -28, 0)
	light.light_energy = 1.5
	view.add_child(light)
	fill.position = Vector3(0, 0.04, -0.17)
	fill.omni_range = 0.32
	fill.light_energy = 0.025
	fill.light_color = Color("d7f0de")
	view.add_child(fill)
	screen.size = RES
	screen.disable_3d = true
	screen.gui_embed_subwindows = true
	screen.handle_input_locally = true
	view.add_child(screen)
	var mesh := QuadMesh.new()
	mesh.size = GLASS
	panel.mesh = mesh
	display.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	display.albedo_texture = screen.get_texture()
	display.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	panel.material_override = display
	panel.position.z = 0.001
	rig.add_child(panel)
	housing.build(rig)
	sleep()

func wake() -> void:
	show()
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screen.process_mode = Node.PROCESS_MODE_INHERIT

func sleep() -> void:
	hide()
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	screen.process_mode = Node.PROCESS_MODE_DISABLED

func pose(fraction: float, prefs: Dictionary) -> void:
	var t := smoothstep(0.0, 1.0, fraction)
	var aspect := size.x / maxf(1, size.y)
	var depth := maxf(0.176, 0.272 / aspect) / (2.0 * tan(deg_to_rad(cam.fov * 0.5)))
	rig.position = Vector3(-0.04, -0.175, -0.09) * (1.0 - t) + Vector3(-0.005, -0.007, -depth)
	rig.rotation = Vector3(-0.9, -0.35, 0.35) * (1.0 - t) + Vector3(-0.033, 0.043, -0.012)
	display.albedo_color = Color.WHITE * float(prefs.brightness)
	fill.light_energy = 0.025 * prefs.brightness
	housing.set_case(prefs.case)

func point(pos: Vector2) -> Vector2:
	var uv := pos / size * Vector2(view.size)
	var inv := panel.global_transform.affine_inverse()
	var origin := inv * cam.project_ray_origin(uv)
	var ray := inv.basis * cam.project_ray_normal(uv)
	if absf(ray.z) < 0.00001:
		return Vector2(-1, -1)
	var hit := origin - ray * (origin.z / ray.z)
	return (Vector2(hit.x, -hit.y) / GLASS + Vector2.ONE * 0.5) * Vector2(RES)

func route(event: InputEvent) -> void:
	var e := event.duplicate() as InputEvent
	if e is InputEventMouse:
		var at := point(e.position)
		if e is InputEventMouseMotion:
			e.relative = at - point(e.position - e.relative)
		if e is InputEventMouseButton and e.pressed and not Rect2(Vector2.ZERO, Vector2(RES)).has_point(at):
			return
		e.position = at
		e.global_position = at
	screen.push_input(e, true)
