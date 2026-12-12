extends Node3D
## Loads an exported package in the real game: bakes the game's navmesh and requires a path from
## outside to every room, then renders review views (skipped when headless). No raid, no map.

const Circulation := preload("res://tools/building_studio/core/circulation.gd")

var package := ""
var review := false
var walkthrough := false
var visitor: Player
var prompt: Label
var document: Dictionary
var building: Node3D
var vertices := {}
var walls := {}
var levels := {}
var failures: Array = []
var notes: Array = []
var shots: Array = []
var room_routes := {}
var stairs_checked: Array[String] = []
var doors_checked: Array[String] = []
var ladders_checked: Array[String] = []
var exterior_markers: Array[Marker3D] = []
var has_placement_manifest := false
var footings_checked := 0
var bounds := Rect2()
var ground_y := 0.0


func _ready() -> void:
	Profile.save_path = "user://building_check_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Game.settings.post_fx = false
	ScreenFx.apply()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--package="): package = arg.trim_prefix("--package=")
		if arg == "--review": review = true
		if arg == "--walkthrough":
			review = true
			walkthrough = true
	if package.is_empty() or not FileAccess.file_exists(package.path_join("building.tscn")):
		failures.append("Pass --package=<exported directory containing building.tscn>.")
		_finish()
		return
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(package.path_join("blueprint.json")))
	if not source is Dictionary or not source.get("levels") is Array or source.levels.is_empty():
		failures.append("Package is missing a readable blueprint.json with levels.")
		_finish()
		return
	document = source
	if review:
		var metadata = JSON.parse_string(FileAccess.get_file_as_string(package.path_join("metadata.json")))
		if not metadata is Dictionary or metadata.get("schema_version") != 2 or metadata.get("building_id") != document.get("id"):
			failures.append("Missing or incompatible review manifest.")
		elif metadata.get("source_sha256") != JSON.stringify(document,"",true,true).sha256_text():
			failures.append("Blueprint differs from the exported source.")
		elif metadata.get("scene_sha256") != FileAccess.get_sha256(package.path_join("building.tscn")):
			failures.append("Native scene differs from the exported scene.")
		if not FileAccess.file_exists(package.path_join("preview_materials.pck")):
			failures.append("Missing material preview pack.")
		if not failures.is_empty():
			_finish()
			return
	var scene := load(package.path_join("building.tscn")) as PackedScene
	if scene == null:
		failures.append("Package building.tscn could not be loaded.")
		_finish()
		return
	for v: Dictionary in document.vertices: vertices[v.id] = Vector2(v.point[0], v.point[1])
	for w: Dictionary in document.walls: walls[w.id] = w
	for l: Dictionary in document.levels: levels[l.id] = l
	var first := true
	for p: Vector2 in vertices.values():
		bounds = Rect2(p, Vector2.ZERO) if first else bounds.expand(p)
		first = false
	building = scene.instantiate()
	add_child(building)
	_check_placement()
	_ground()
	_run.call_deferred()


func _run() -> void:
	await get_tree().physics_frame
	if walkthrough:
		await _walkthrough()
		return
	await _navigation()
	await _stairs()
	await _doors()
	if DisplayServer.get_name() != "headless":
		await _renders()
	_finish()


func _finish() -> void:
	print("BUILDING_CHECK ", JSON.stringify(_result()))
	get_tree().quit(0 if failures.is_empty() else 1)


func _result() -> Dictionary:
	return {"ok": failures.is_empty(), "failures": failures,
		"notes": notes, "shots": shots, "room_routes": room_routes,
		"stairs_checked": stairs_checked, "doors_checked": doors_checked, "ladders_checked": ladders_checked,
		"placement_markers_checked": exterior_markers.size(), "foundation_footings_checked": footings_checked}


func _polygon(room: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for ref: Dictionary in room.boundary:
		var wall: Dictionary = walls[ref.wall_id]
		out.append(vertices[wall.b if ref.reversed else wall.a])
	return out


func _check_placement() -> void:
	var metadata: Variant = JSON.parse_string(FileAccess.get_file_as_string(package.path_join("metadata.json")))
	if not metadata is Dictionary or metadata.get("schema_version", 1) < 2:
		return
	has_placement_manifest = true
	if metadata.get("scene_sha256", "") != FileAccess.get_sha256(package.path_join("building.tscn")):
		failures.append("Native scene hash differs from metadata. Re-export this package.")
	var markers := building.get_node_or_null("PlacementAnchors")
	var placement: Variant = metadata.get("placement")
	if not placement is Dictionary or not ["entrances", "anchors", "foundations"].all(func(k): return placement.get(k) is Array):
		failures.append("Placement manifest is incomplete. Re-export this package.")
		return
	if markers == null or markers.get_child_count() != placement.entrances.size() + placement.anchors.size():
		failures.append("Native placement markers differ from the package manifest.")
		return
	for entry: Dictionary in placement.entrances:
		var marker := markers.get_node_or_null(NodePath("Entrance_" + entry.id)) as Marker3D
		var position := Vector3(entry.position[0], entry.position[1], entry.position[2])
		var outward := Vector3(entry.outward[0], entry.outward[1], entry.outward[2])
		if marker == null or not marker.position.is_equal_approx(position) or not (-marker.basis.z).is_equal_approx(outward):
			failures.append("Entrance marker does not match the manifest: " + entry.id)
			continue
		exterior_markers.append(marker)
	for entry: Dictionary in placement.anchors:
		var marker := markers.get_node_or_null(NodePath("Anchor_" + entry.id)) as Marker3D
		var p: Array = entry.transform.position
		var r: Array = entry.transform.rotation_degrees
		var basis := Basis.from_euler(Vector3(r[0], r[1], r[2]) * (PI / 180.0))
		if marker == null or not marker.position.is_equal_approx(Vector3(p[0], p[1], p[2])) \
				or not marker.basis.is_equal_approx(basis) or marker.get_meta("kind", "") != entry.kind:
			failures.append("Authored anchor does not match the manifest: " + entry.id)
	var footing_nodes := building.find_children("TerrainSupport_*", "Marker3D", false, false)
	for foundation: Dictionary in placement.foundations:
		var matching := footing_nodes.filter(func(n): return n.get_meta("element_id", "") == foundation.id)
		if matching.size() != foundation.footings.size():
			failures.append("Native footing count differs from the manifest: " + foundation.id)
			continue
		for i in matching.size():
			var p: Array = foundation.footings[i]
			if not matching[i].position.is_equal_approx(Vector3(p[0], p[1], p[2])) \
					or matching[i].get_meta("excavation_required", false) != foundation.excavation_required:
				failures.append("Native footing does not match the manifest: %s #%d" % [foundation.id, i + 1])
			else:
				footings_checked += 1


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
	if has_placement_manifest:
		for marker in exterior_markers:
			if absf(marker.position.y - ground_y) >= 0.5: continue
			var p := marker.position - marker.basis.z
			out.append(Vector3(p.x, ground_y, p.z))
		return out
	for o: Dictionary in document.openings:
		if o.kind == "window": continue
		var wall: Dictionary = walls[o.wall_id]
		var owners := 0
		for room: Dictionary in document.rooms:
			if room.boundary.any(func(edge): return edge.wall_id == wall.id):
				owners += 1
		if owners != 1 or absf(levels[wall.level_id].elevation - ground_y) >= 0.5:
			continue
		var a: Vector2 = vertices[wall.a]
		var d: Vector2 = (vertices[wall.b] - a).normalized()
		var centre: Vector2 = a + d * (o.offset + o.width / 2.0)
		for side: float in [-1.0, 1.0]:
			var p: Vector2 = centre + d.orthogonal() * side * 1.0
			var indoors := false
			for r: Dictionary in document.rooms:
				if r.level_id == wall.level_id and Geometry2D.is_point_in_polygon(p, _polygon(r)):
					indoors = true
			if not indoors:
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
	var triangles := Geometry2D.triangulate_polygon(polygon)
	for i in range(0, triangles.size(), 3):
		var centre := (polygon[triangles[i]] + polygon[triangles[i + 1]] + polygon[triangles[i + 2]]) / 3.0
		out.append(Vector3(centre.x, y, centre.y))
	return out


func _navigation() -> void:
	var nav := Raid._nav_template()
	var low := ground_y - 1.0
	var high := ground_y + 4.0
	for l: Dictionary in document.levels:
		low = minf(low, l.elevation - 1.0)
		high = maxf(high, l.elevation + l.height + 1.0)
	var area := bounds.grow(4.0)
	var outdoor_starts := _entrances()
	for start: Vector3 in outdoor_starts:
		area = area.merge(Rect2(Vector2(start.x, start.z), Vector2.ZERO).grow(1.0))
		low = minf(low, start.y - 1.0)
		high = maxf(high, start.y + 2.0)
	nav.filter_baking_aabb = AABB(Vector3(area.position.x, low, area.position.y), Vector3(area.size.x, high - low, area.size.y))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, source, self)
	WaterBody.carve(source, get_tree().get_nodes_in_group(WaterBody.GROUP))
	NavigationServer3D.bake_from_source_geometry_data(nav, source)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nav
	var map := get_world_3d().navigation_map
	var before := NavigationServer3D.map_get_iteration_id(map)
	add_child(region)
	# The map syncs in its own time; querying early reports every room unreachable.
	for i in 120:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(map) >= before + 2: break
	if NavigationServer3D.map_get_iteration_id(map) == before or nav.get_polygon_count() == 0:
		failures.append("The game navigation bake produced no usable mesh.")
		return
	var starts := outdoor_starts.filter(func(p): return _near(NavigationServer3D.map_get_closest_point(map, p), p))
	if starts.is_empty():
		failures.append("No exterior ground-floor passage connects to the game navmesh.")
		return
	var player_starts := starts.duplicate()
	var ladders: Array = document.circulation.filter(func(c): return c.kind == "ladder")
	var advanced := true
	while advanced and not ladders.is_empty():
		advanced = false
		for c: Dictionary in ladders.duplicate():
			var ladder := building.get_node_or_null(NodePath(c.id))
			if ladder == null or not ladder.has_method("landing"):
				failures.append("Missing exported ladder: " + c.id)
				ladders.erase(c)
				continue
			var low_end: Vector3 = ladder.landing(false)
			var high_end: Vector3 = ladder.landing(true)
			if not _reachable(map, player_starts, low_end) and not _reachable(map, player_starts, high_end):
				continue
			ladders.erase(c)
			var problem := await _test_ladder(ladder, low_end, high_end)
			if not problem.is_empty():
				failures.append("Ladder %s: %s" % [c.id, problem])
				continue
			player_starts.append_array([low_end, high_end])
			ladders_checked.append(c.id)
			advanced = true
	for c: Dictionary in ladders:
		failures.append("Neither landing is reachable from outside: " + c.id)
	for room: Dictionary in document.rooms:
		if room.get("intentionally_inaccessible", false):
			room_routes[room.id] = "intentionally_inaccessible"
			continue
		var targets := _room_nav_targets(map, room)
		var where := "%s '%s' on %s" % [room.id, room.purpose, levels[room.level_id].name]
		if targets.any(func(target): return _reachable(map, starts, target)):
			room_routes[room.id] = "navigation"
		elif targets.any(func(target): return _reachable(map, player_starts, target)):
			room_routes[room.id] = "ladder"
			notes.append("Ladder only (infected cannot follow): " + where)
		else:
			room_routes[room.id] = "unreachable"
			failures.append("Unreachable on the game navmesh: " + where)


func _room_nav_targets(map: RID, room: Dictionary) -> Array:
	var polygon := _polygon(room)
	return _samples(room).filter(func(p):
		var closest := NavigationServer3D.map_get_closest_point(map, p)
		return _near(closest, p) and Geometry2D.is_point_in_polygon(Vector2(closest.x, closest.z), polygon))


func _near(point: Vector3, target: Vector3) -> bool:
	return Vector2(point.x - target.x, point.z - target.z).length() < 0.35 and absf(point.y - target.y) < 0.45


func _reachable(map: RID, starts: Array, target: Vector3) -> bool:
	for start: Vector3 in starts:
		var path := NavigationServer3D.map_get_path(map, start, target, true)
		if not path.is_empty() and _near(path[0], start) and _near(path[-1], target):
			return true
	return false


func _spawn_player(floor_position: Vector3) -> Player:
	var player := Player.new()
	player.setup(Profile.loadout, Profile.character)
	player.input_enabled = false
	player.intent_override = DPMIntent.new()
	player.position = floor_position + Vector3.UP * 0.05
	add_child(player)
	for i in 15: await get_tree().physics_frame
	return player


func _test_ladder(ladder: Node3D, lower: Vector3, upper: Vector3) -> String:
	var player := await _spawn_player(lower)
	var problem := ""
	if player.position.distance_to(lower) >= 0.15:
		problem = "Lower landing did not support the player at %s (player at %s)." % [lower, player.position]
	for destination: Vector3 in [upper, lower]:
		if not problem.is_empty(): break
		var direction := "ascent" if destination == upper else "descent"
		ladder.interact(player)
		if player.dpm.state.action != DPMState.Action.MANTLE:
			problem = "Player could not start %s at %s. Check clearance along the climb and exit." % [direction, player.position]
			break
		for i in 400:
			if player.dpm.state.action != DPMState.Action.MANTLE: break
			await get_tree().physics_frame
		for i in 12: await get_tree().physics_frame
		if player.dpm.state.action != DPMState.Action.NONE or player.position.distance_to(destination) >= 0.15:
			problem = "Player did not finish %s at %s (player at %s)." % [direction, destination, player.position]
	player.queue_free()
	await get_tree().physics_frame
	return problem


func _stairs() -> void:
	var plan := Circulation.new().build(document)
	if not plan.ok:
		failures.append_array(plan.errors)
		return
	for link: Dictionary in plan.links:
		if not link.has("walk_points"): continue
		var player := await _spawn_player(link.start)
		var points: Array[Vector3] = link.walk_points.duplicate()
		var passed := await _walk_route(player, points)
		if passed:
			points.reverse()
			passed = await _walk_route(player, points)
		if passed:
			stairs_checked.append(link.id)
		else:
			failures.append("Stairs %s: player could not walk the full route in both directions (stopped at %s)." % [link.id, player.position])
		player.queue_free()
		await get_tree().physics_frame


func _walk_route(player: Player, points: Array[Vector3]) -> bool:
	for target: Vector3 in points:
		var start := player.position
		for i in maxi(120, ceili(start.distance_to(target) * 60.0)):
			var offset := Vector2(target.x - player.position.x, target.z - player.position.z)
			if offset.length() < 0.13:
				break
			player.intent_override.move = offset.normalized() * minf(1, offset.length() * 2)
			await get_tree().physics_frame
		player.intent_override.move = Vector2.ZERO
		if player.position.distance_to(target) >= 0.28:
			return false
	return true


func _doors() -> void:
	for opening: Dictionary in document.openings:
		if opening.kind != "door": continue
		var door := building.get_node_or_null(NodePath("Doors/" + opening.id)) as Door
		if door == null or door.panel == null:
			failures.append("Missing native door: " + opening.id)
			continue
		var approach := float(walls[opening.wall_id].thickness) / 2.0 + DPMConfig.shared().capsule_radius + 0.25
		var near_side := door.to_global(Vector3(door.width / 2.0, 0, approach))
		var far_side := door.to_global(Vector3(door.width / 2.0, 0, -approach))
		var problems: Array[String] = []
		for ends in [[near_side, far_side], [far_side, near_side]]:
			var player := await _spawn_player(ends[0] + Vector3.UP * 0.15)
			var problem := await _cross_door(door, player, ends[0], ends[1])
			if not problem.is_empty(): problems.append(problem)
			player.queue_free()
			await get_tree().physics_frame
			if door.is_open:
				door.interact(null)
				await door._tween.finished
		if problems.is_empty():
			doors_checked.append(opening.id)
		else:
			for problem in problems:
				failures.append("Door %s: %s" % [opening.id, problem])


func _cross_door(door: Door, player: Player, from: Vector3, to: Vector3) -> String:
	if player.position.distance_to(from) >= 0.28:
		return "Approach at %s did not support the player (player at %s)." % [from, player.position]
	if not player.test_move(player.global_transform, Vector3(to.x - player.position.x, 0, to.z - player.position.z)):
		return "The closed door did not block passage from %s." % from
	door.interact(player)
	if not door.is_open:
		return "Interaction did not open the door from %s." % from
	await door._tween.finished
	var crossed := await _walk_route(player, [to])
	return "" if crossed else "Player could not cross from %s to %s with the door open." % [from, to]


func _walkthrough() -> void:
	var starts := _entrances()
	if starts.is_empty(): failures.append("No accessible grade entrance.")
	if not failures.is_empty():
		_finish()
		return
	_lighting()
	visitor = await _spawn_player(starts[0])
	for marker in exterior_markers:
		if marker.position.distance_to(starts[0]) < 1.1:
			visitor.rotation.y = marker.rotation.y+PI
			break
	visitor.intent_override = null
	visitor.input_enabled = true
	prompt = Label.new()
	add_child(prompt)
	prompt.position = Vector2(22,22)
	prompt.add_theme_constant_override("outline_size",5)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if DisplayServer.get_name()=="headless":
		for i in 10: await get_tree().physics_frame
		if not visitor.is_on_floor(): failures.append("Walkthrough spawn unsupported.")
		_finish()

func _process(_delta: float) -> void:
	if prompt:
		prompt.text = "BUILDING REVIEW    /    Esc to exit\n"+visitor.focus_prompt

func _unhandled_input(event: InputEvent) -> void:
	if walkthrough and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		get_tree().quit()

func _lighting() -> DirectionalLight3D:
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
	return sun

func _renders() -> void:
	var sun := _lighting()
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
	for room: Dictionary in document.rooms:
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
	if building.has_node("Furnishings"):
		for prop in building.get_node("Furnishings").get_children():
			prop.visible = prop.get_meta("level_id") == level.id and not prop.has_meta("ceiling_mounted")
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
		shots.append("renders/" + label + ".png")
	else:
		failures.append("Capture failed: " + label)
