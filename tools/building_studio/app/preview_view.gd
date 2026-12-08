extends SubViewportContainer
const Geometry := preload("res://core/geometry.gd")
var model: RefCounted
var viewport: SubViewport
var camera: Camera3D
var pivot := Vector3(3, 1, 2)
var yaw := -0.65
var pitch := 0.65
var distance := 16.0
var drawing: MeshInstance3D
var architecture: Node3D
var materials: Dictionary = {}
var show_roof := false
var show_ceiling := false
var geometry_errors: Array = []
signal picked(id: String, additive: bool)

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Left: select wall • Shift: multiselect • Right: orbit • Middle: pan • Wheel: zoom"
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("121b24")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.65,0.71,0.8)
	environment.environment.ambient_light_energy = 0.65
	viewport.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-30,0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	viewport.add_child(sun)
	camera = Camera3D.new()
	camera.current = true
	viewport.add_child(camera)
	drawing = MeshInstance3D.new()
	viewport.add_child(drawing)
	_update_camera()

func _update_camera() -> void:
	camera.position = pivot + Vector3(sin(yaw)*cos(pitch), sin(pitch), cos(yaw)*cos(pitch)) * distance
	camera.look_at(pivot)
	camera.size = distance

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: distance = maxf(2, distance / 1.15)
			MOUSE_BUTTON_WHEEL_DOWN: distance = minf(250, distance * 1.15)
			MOUSE_BUTTON_LEFT:
				var best := 12.0
				var id := ""
				for wall: Dictionary in model.document.walls:
					if wall.level_id != model.level_id:
						continue
					var y: float = model.item(wall.level_id).elevation
					var a: Vector2 = model.point(wall.a)
					var b: Vector2 = model.point(wall.b)
					for height in [y, y + wall.height]:
						var pa := camera.unproject_position(Vector3(a.x, height, a.y))
						var pb := camera.unproject_position(Vector3(b.x, height, b.y))
						var gap := Geometry2D.get_closest_point_to_segment(event.position, pa, pb).distance_to(event.position)
						if gap < best:
							best = gap
							id = wall.id
				picked.emit(id, event.shift_pressed)
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw -= event.relative.x * 0.01
			pitch = clampf(pitch + event.relative.y * 0.01, 0.05, 1.55)
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			pivot += (-camera.basis.x * event.relative.x + camera.basis.y * event.relative.y) * distance * 0.002
	_update_camera()
	accept_event()

func rebuild() -> void:
	if drawing == null:
		return
	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for i in range(-20, 21):
		_line(mesh, Vector3(i,0,-20), Vector3(i,0,20), Color("263540"))
		_line(mesh, Vector3(-20,0,i), Vector3(20,0,i), Color("263540"))
	for wall: Dictionary in model.document.walls:
		if wall.level_id != model.level_id:
			continue
		var a: Vector2 = model.point(wall.a)
		var b: Vector2 = model.point(wall.b)
		var y: float = model.item(wall.level_id).elevation
		var base := Vector3(a.x,y,a.y)
		var end := Vector3(b.x,y,b.y)
		var up: Vector3 = Vector3.UP * wall.height
		var selected: Array = model.selected_vertices()
		var color := Color("f5bc63") if wall.id in model.selection or (wall.a in selected and wall.b in selected) else Color("96bbc9")
		for pair in [[base,end],[base+up,end+up],[base,base+up],[end,end+up]]:
			_line(mesh, pair[0], pair[1], color)
	mesh.surface_end()
	drawing.mesh = mesh
	if architecture!=null:
		architecture.free()
		architecture = null
	var geometry := Geometry.new()
	var result := geometry.build(model.document,Callable(self,"_material") if not materials.is_empty() else Callable())
	geometry_errors = result.errors
	if result.ok:
		architecture = result.node
		viewport.add_child(architecture)
		for child in architecture.get_children():
			if child is CollisionObject3D: child.process_mode = Node.PROCESS_MODE_DISABLED
			if child is MeshInstance3D:
				var id: String = child.get_meta("element_id","")
				var element: Dictionary = model.item(id)
				child.visible = element.get("level_id",element.get("from_level_id",""))==model.level_id
				if id in model.document.roofs.map(func(e): return e.id): child.visible = child.visible and show_roof
				if id in model.document.ceilings.map(func(e): return e.id): child.visible = child.visible and show_ceiling
	drawing.visible = not result.ok or model.document.walls.is_empty()

func _material(key: String) -> Material:
	return materials.get(key)

func mount_materials(path: String) -> bool:
	if not ProjectSettings.load_resource_pack(path,true): return false
	var resource := ResourceLoader.load("res://studio_bridge/materials.res","",ResourceLoader.CACHE_MODE_REPLACE)
	if resource==null: return false
	materials = resource.get_meta("materials",{})
	rebuild()
	return not materials.is_empty()

func _line(mesh: ImmediateMesh, a: Vector3, b: Vector3, color: Color) -> void:
	mesh.surface_set_color(color)
	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(b)

