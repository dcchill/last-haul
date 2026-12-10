extends Node3D
## Loads an exported package in the real game: bakes the game's navmesh and requires a path from
## outside to every room, then renders review views (skipped when headless). No raid, no map.

var package := ""
var document: Dictionary
var building: Node3D
var vertices := {}
var walls := {}
var levels := {}
var failures: Array = []
var notes: Array = []
var shots: Array = []
var bounds := Rect2()
var ground_y := 0.0


func _ready() -> void:
	Profile.save_path = "user://building_check_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Game.settings.post_fx = false
	ScreenFx.apply()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--package="): package = arg.trim_prefix("--package=")
	if not FileAccess.file_exists(package.path_join("building.tscn")):
		printerr("Pass --package=<exported directory>.")
		get_tree().quit(1)
		return
	document = JSON.parse_string(FileAccess.get_file_as_string(package.path_join("blueprint.json")))
	for v: Dictionary in document.vertices: vertices[v.id] = Vector2(v.point[0], v.point[1])
	for w: Dictionary in document.walls: walls[w.id] = w
	for l: Dictionary in document.levels: levels[l.id] = l
	var first := true
	for p: Vector2 in vertices.values():
		bounds = Rect2(p, Vector2.ZERO) if first else bounds.expand(p)
		first = false
	building = load(package.path_join("building.tscn")).instantiate()
	add_child(building)
	_ground()
	_run.call_deferred()


func _run() -> void:
	await get_tree().physics_frame
	await _navigation()
	if DisplayServer.get_name() != "headless":
		await _renders()
	print("BUILDING_CHECK ", JSON.stringify({"ok": failures.is_empty(), "failures": failures,
		"notes": notes, "shots": shots}))
	get_tree().quit(0 if failures.is_empty() else 1)


func _polygon(room: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for ref: Dictionary in room.boundary:
		var wall: Dictionary = walls[ref.wall_id]
		out.append(vertices[wall.b if ref.reversed else wall.a])
	return out


func _ground_rooms() -> Array:
	var best: Dictionary = document.levels[0]
	for l: Dictionary in document.levels:
		if absf(l.elevation) < absf(best.elevation): best = l
	return document.rooms.filter(func(r): return r.level_id == best.id).map(_polygon)


## Ground at y = 0 everywhere outside the ground floor, so basements stay open below it.
func _ground() -> void:
	var inside := _ground_rooms()
	var area := bounds.grow(5.0)
	var step := 0.25
	var faces := PackedVector3Array()
	for ix in ceili(area.size.x / step):
		for iz in ceili(area.size.y / step):
			var p := area.position + Vector2(ix, iz) * step
			var centre := p + Vector2.ONE * step / 2
			if inside.any(func(poly): return Geometry2D.is_point_in_polygon(centre, poly)):
				continue
			var a := Vector3(p.x, ground_y, p.y)
			var b := a + Vector3(step, 0, 0)
			var c := a + Vector3(step, 0, step)
			var d := a + Vector3(0, 0, step)
			faces.append_array(PackedVector3Array([a, b, c, a, c, d]))
	var mesh_data: Array = []
	mesh_data.resize(Mesh.ARRAY_MAX)
	mesh_data[Mesh.ARRAY_VERTEX] = faces
	var normals := PackedVector3Array()
	normals.resize(faces.size())
	normals.fill(Vector3.UP)
	mesh_data[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh_data)
	mesh.surface_set_material(0, Mats.still("pbr_concrete_dark"))
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	add_child(instance)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collision)
	add_child(body)


## Points just outside each door that opens from one room only, and not into another room.
func _entrances() -> Array:
	var out: Array = []
	for o: Dictionary in document.openings:
		if o.kind == "window": continue
		var wall: Dictionary = walls[o.wall_id]
		var a: Vector2 = vertices[wall.a]
		var d: Vector2 = (vertices[wall.b] - a).normalized()
		var centre: Vector2 = a + d * (o.offset + o.width / 2.0)
		for side: float in [-1.0, 1.0]:
			var p: Vector2 = centre + d.orthogonal() * side * 1.0
			var indoors := false
			for r: Dictionary in document.rooms:
				if r.level_id == wall.level_id and Geometry2D.is_point_in_polygon(p, _polygon(r)):
					indoors = true
			if not indoors and absf(levels[wall.level_id].elevation - ground_y) < 0.5:
				out.append(Vector3(p.x, ground_y, p.y))
	return out


func _samples(room: Dictionary) -> Array:
	var polygon := _polygon(room)
	var box := Rect2(polygon[0], Vector2.ZERO)
	for p in polygon: box = box.expand(p)
	var y: float = levels[room.level_id].elevation
	var out: Array = []
	for fx in [0.5, 0.25, 0.75, 0.1, 0.9]:
		for fz in [0.5, 0.25, 0.75, 0.1, 0.9]:
			var p := box.position + box.size * Vector2(fx, fz)
			if Geometry2D.is_point_in_polygon(p, polygon): out.append(Vector3(p.x, y, p.y))
	return out


func _navigation() -> void:
	var nav := Raid._nav_template()
	var low := ground_y - 1.0
	var high := ground_y + 4.0
	for l: Dictionary in document.levels:
		low = minf(low, l.elevation - 1.0)
		high = maxf(high, l.elevation + l.height + 1.0)
	var area := bounds.grow(4.0)
	nav.filter_baking_aabb = AABB(Vector3(area.position.x, low, area.position.y), Vector3(area.size.x, high - low, area.size.y))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, source, self)
	NavigationServer3D.bake_from_source_geometry_data(nav, source)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nav
	var map := get_world_3d().navigation_map
	var before := NavigationServer3D.map_get_iteration_id(map)
	add_child(region)
	# The map syncs in its own time; querying early reports every room unreachable.
	for i in 300:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(map) >= before + 2: break
	for i in 10: await get_tree().physics_frame
	var starts := _entrances()
	if starts.is_empty():
		failures.append("No ground-floor door leads outside.")
		return
	var ladder_levels: Array = []
	for c: Dictionary in document.circulation:
		if c.kind != "ladder": continue
		for id: String in [c.from_level_id, c.to_level_id]:
			if absf(levels[id].elevation - ground_y) > 0.5: ladder_levels.append(id)
	for room: Dictionary in document.rooms:
		if room.get("intentionally_inaccessible", false): continue
		var reached := false
		for target: Vector3 in _samples(room):
			for start: Vector3 in starts:
				var path := NavigationServer3D.map_get_path(map, start, target, true)
				if path.is_empty(): continue
				var end := path[-1]
				if Vector2(end.x - target.x, end.z - target.z).length() < 0.35 and absf(end.y - target.y) < 0.45:
					reached = true
					break
			if reached: break
		if reached: continue
		var where := "%s '%s' on %s" % [room.id, room.purpose, levels[room.level_id].name]
		if room.level_id in ladder_levels:
			notes.append("Ladder only (infected cannot follow): " + where)
		else:
			failures.append("Unreachable on the game navmesh: " + where)


func _renders() -> void:
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.35, 0.42, 0.48)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.68, 0.75, 0.82)
	environment.environment.ambient_light_energy = 0.7
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var camera := Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 55
	var folder := package.path_join("renders")
	DirAccess.make_dir_recursive_absolute(folder)
	var top := 3.0
	for l: Dictionary in document.levels: top = maxf(top, l.elevation + l.height)
	var middle := Vector3(bounds.get_center().x, top * 0.35, bounds.get_center().y)
	var reach := maxf(bounds.size.length(), top * 2.0) * 1.25 + 3.0
	for view: Array in [["exterior_southwest", Vector3(-1, 0.55, 1)], ["exterior_northeast", Vector3(1, 0.55, -1)]]:
		camera.position = middle + view[1].normalized() * reach
		camera.look_at(middle)
		await _shot(folder, view[0])
	# Plan cutaways, north up.
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	sun.shadow_enabled = false
	var size := get_viewport().get_visible_rect().size
	camera.size = maxf(bounds.size.y, bounds.size.x * size.y / size.x) + 3.0
	for l: Dictionary in document.levels:
		_cutaway(l)
		var lines := _wall_lines(l)
		camera.position = Vector3(middle.x, l.elevation + 60.0, middle.z)
		camera.rotation_degrees = Vector3(-90, 0, 0)
		await _shot(folder, "plan_" + l.id)
		lines.free()
	# Eye-height views from one corner of each room toward the other.
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 80
	sun.shadow_enabled = true
	for child in building.find_children("*", "Node3D", true, false): child.visible = true
	var lamp := OmniLight3D.new()
	lamp.omni_range = 8.0
	lamp.light_energy = 0.6
	add_child(lamp)
	for room: Dictionary in document.rooms.slice(0, 8):
		var polygon := _polygon(room)
		var centre := Vector2.ZERO
		for p in polygon: centre += p / polygon.size()
		var eye: Vector2 = polygon[0].lerp(centre, 0.2)
		var aim: Vector2 = polygon[polygon.size() / 2].lerp(centre, 0.2)
		var y: float = levels[room.level_id].elevation
		camera.position = Vector3(eye.x, y + 1.62, eye.y)
		camera.look_at(Vector3(aim.x, y + 1.2, aim.y))
		lamp.position = Vector3(centre.x, y + 2.3, centre.y)
		await _shot(folder, "room_" + room.id)


## Wall tops are culled under ceilings, so the plan draws its own: black walls, blue windows,
## gaps for doors.
func _wall_lines(level: Dictionary) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	for wall: Dictionary in document.walls:
		if wall.level_id != level.id: continue
		var a: Vector2 = vertices[wall.a]
		var b: Vector2 = vertices[wall.b]
		var length := a.distance_to(b)
		var holes: Array = document.openings.filter(func(o): return o.wall_id == wall.id)
		holes.sort_custom(func(x, y): return x.offset < y.offset)
		var from := 0.0
		for o: Dictionary in holes:
			_line(root, a, b, from, o.offset, level.elevation + 3.0, Color.BLACK)
			if o.kind == "window":
				_line(root, a, b, o.offset, o.offset + o.width, level.elevation + 3.0, Color(0.1, 0.45, 1.0))
			from = o.offset + o.width
		_line(root, a, b, from, length, level.elevation + 3.0, Color.BLACK)
	return root


func _line(root: Node3D, a: Vector2, b: Vector2, from: float, to: float, y: float, colour: Color) -> void:
	if to - from < 0.01: return
	var d := (b - a).normalized()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(to - from, 0.02, 0.2)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var middle := a + d * (from + to) / 2.0
	instance.position = Vector3(middle.x, y, middle.y)
	instance.rotation.y = atan2(-d.y, d.x)
	root.add_child(instance)


## Hides everything above the level, plus its roof and ceilings.
func _cutaway(level: Dictionary) -> void:
	for child: Node in building.get_children():
		if not child is MeshInstance3D: continue
		var parts := child.name.split("__")
		if parts.size() != 2: continue
		child.visible = levels.has(parts[0]) and levels[parts[0]].elevation <= level.elevation \
			and not parts[1].begins_with("roof") and not parts[1].begins_with("ceiling")
	for door: Node3D in building.get_node("Doors").get_children():
		door.visible = door.position.y <= level.elevation + 0.5


func _shot(folder: String, label: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path := folder.path_join(label + ".png")
	if get_viewport().get_texture().get_image().save_png(path) == OK:
		shots.append(path)
	else:
		failures.append("Capture failed: " + label)
