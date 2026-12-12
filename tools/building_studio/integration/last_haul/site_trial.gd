extends "res://.claude/skills/last-haul-buildings/scripts/check.gd"
## Load the game's authored zone into memory for a reversible placement trial.

var pose := Transform3D.IDENTITY
var site := ""
var artifacts := ""
var zone: Zone
var placement: Dictionary
var approaches := {}
var approaches_checked: Array[String] = []
var navigation_approaches_checked: Array[String] = []
var prepare_site := false
var cleared := 0
var excavated: Array[String] = []
var connect_door := ""
var path_start := Vector2.ZERO
var path_end := Vector2.ZERO
var path_name := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--prepare-site": prepare_site = true
		if arg.begins_with("--connect="):
			connect_door = arg.trim_prefix("--connect=")
			prepare_site = true
		if arg.begins_with("--site="): site = arg.trim_prefix("--site=")
		if arg.begins_with("--artifacts="): artifacts = arg.trim_prefix("--artifacts=")
	var values := site.split(",")
	if values.size() != 4 or not Array(values).all(func(v): return v.is_valid_float() and is_finite(float(v))):
		failures.append("Pass --site=x,y,z,yaw-degrees for the Everglades trial.")
		_finish()
		return
	pose = Transform3D(Basis(Vector3.UP, deg_to_rad(float(values[3]))),
		Vector3(float(values[0]), float(values[1]), float(values[2])))
	if not artifacts.is_empty():
		if not artifacts.is_absolute_path() or DirAccess.make_dir_recursive_absolute(artifacts) != OK:
			failures.append("Pass a writable absolute directory for --artifacts.")
			_finish()
			return
	super._ready()


func _ground() -> void:
	if not has_placement_manifest:
		failures.append("Re-export the building before a site trial so it has placement markers.")
		return
	if not failures.is_empty(): return
	var metadata: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(package.path_join("metadata.json")))
	placement = metadata.placement
	zone = Raid.make_zone("everglades")
	add_child(zone)
	if prepare_site:
		_prepare_site()
		if not failures.is_empty():
			zone.queue_free()
			zone = null
			return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	zone.build(rng, {"time": "day", "weather": "clear", "insertion": ZoneEverglades.INSERTION_IDS[0]})
	# Keep the package in its authored coordinates so the shared checker keeps the same targets.
	zone.transform = pose.affine_inverse()
	zone.force_update_transform()


func _prepare_site() -> void:
	if not connect_door.is_empty():
		_find_path()
		if not failures.is_empty(): return
	var lower: Array = placement.bounds_min
	var upper: Array = placement.bounds_max
	var envelope := Rect2(Vector2(lower[0], lower[2]), Vector2(upper[0]-lower[0], upper[2]-lower[2])).grow(1.0)
	for node in zone.get_node("Vegetation").find_children("*", "Node3D", true, false):
		if not node is MapScatter: continue
		var patch := node as MapScatter
		var local := pose.affine_inverse() * zone._rel_xform(patch)
		for i in range(patch.points.size()-1, -1, -1):
			var point := local * patch.points[i]
			var p := Vector2(point.x, point.z)
			if not envelope.has_point(p):
				if path_name.is_empty() or Geometry2D.get_closest_point_to_segment(p, path_start, path_end).distance_to(p) > 1.4:
					continue
			patch.points.remove_at(i)
			if i < patch.yaws.size(): patch.yaws.remove_at(i)
			if i < patch.scales.size(): patch.scales.remove_at(i)
			cleared += 1
	for foundation: Dictionary in placement.foundations:
		if not foundation.excavation_required: continue
		var terrain := zone.get_node("Terrain/Rivers") as MapRiverTerrain
		var local := zone._rel_xform(terrain).affine_inverse() * pose
		var polygon := PackedVector2Array()
		for p: Array in foundation.polygon_xz:
			var point := local * Vector3(p[0], 0, p[1])
			polygon.append(Vector2(point.x, point.z))
		var pieces := Geometry2D.decompose_polygon_in_convex(polygon)
		if pieces.is_empty():
			failures.append("Invalid excavation polygon for " + foundation.id)
			continue
		terrain.openings.append_array(pieces)
		excavated.append(foundation.id)


## Keep the walk straight and perpendicular to the threshold. Stop at the
## first authored road or trail, so the controller starts on its centreline.
func _find_path() -> void:
	var best := 30.0
	for entry: Dictionary in placement.entrances:
		if entry.id != connect_door or not entry.at_grade: continue
		path_start = Vector2(entry.position[0], entry.position[2])
		var direction := Vector2(entry.outward[0], entry.outward[2])
		for node in zone.find_children("*", "Node3D", true, false):
			if not node is MapPath: continue
			var path := node as MapPath
			if path.width <= 0: continue
			var local := pose.affine_inverse() * zone._rel_xform(path)
			for i in range(1, path.points.size()):
				var a := local * Vector3(path.points[i-1].x, 0, path.points[i-1].y)
				var b := local * Vector3(path.points[i].x, 0, path.points[i].y)
				var hit: Variant = Geometry2D.segment_intersects_segment(path_start, path_start + direction * best,
					Vector2(a.x, a.z), Vector2(b.x, b.z))
				if hit == null: continue
				best = path_start.distance_to(hit)
				path_end = hit
				path_name = String(zone.get_path_to(path))
	if path_name.is_empty() or best < 1.5:
		failures.append("Choose a grade entrance facing a path 1.5 to 30 metres away: " + connect_door)


func _draw_walk() -> void:
	var length := path_start.distance_to(path_end)
	var direction := (path_end - path_start).normalized()
	var side := direction.orthogonal()
	# A decal-like surface on level ground. Preserve the real terrain collision.
	for i in range(ceili(length * 2) + 1):
		for offset in [-0.8, 0.0, 0.8]:
			var p := path_start + direction * minf(length, i * 0.5) + side * float(offset)
			var world_point := pose * Vector3(p.x, 0, p.y)
			var ground := _ground_below(Vector3(p.x, 0, p.y))
			# A ray exactly on a Jolt triangle seam can miss both faces.
			# Require support on both sides of the sample in that case.
			if ground.is_empty():
				var delta := Vector3(0.002, 0, 0.003)
				var before := _ground_below(Vector3(p.x, 0, p.y) - delta)
				var after := _ground_below(Vector3(p.x, 0, p.y) + delta)
				if not before.is_empty() and not after.is_empty() and absf(before.position.y - after.position.y) < 0.01:
					ground = before
			# The baked trail sits above terrain. Let the strip end underneath it.
			if not ground.is_empty() and ground.collider == zone.get_node("Ground/DirtTracks"):
				continue
			if ground.is_empty() or absf(ground.position.y + pose.origin.y) > 0.04:
				if i < 2: continue # Threshold and foundation lip.
				var detail := "no ground" if ground.is_empty() else "%s at %s" % [ground.collider.get_path(), pose * ground.position]
				failures.append("Walk requires clear, level ground near %s (%s)." % [world_point, detail])
				return
	var surface := PlaneMesh.new()
	surface.size = Vector2(1.6, length)
	surface.material = Mats.still("dirt")
	var walk := MeshInstance3D.new()
	walk.mesh = surface
	var mid := (path_start + path_end) * 0.5
	walk.position = Vector3(mid.x, 0.012 - pose.origin.y, mid.y)
	walk.rotation.y = atan2(direction.x, direction.y)
	add_child(walk)


func _run() -> void:
	if zone == null:
		_finish()
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not path_name.is_empty(): _draw_walk()
	await _check_approaches()
	await super._run()


func _finish() -> void:
	var report := _result()
	report["site"] = site
	report["prepare_site"] = prepare_site
	report["plants_removed"] = cleared
	report["excavations"] = excavated
	if not path_name.is_empty():
		report["walk"] = {"entrance": connect_door, "path": path_name, "length": path_start.distance_to(path_end)}
	report["map"] = ZoneEverglades.SCENE
	report["approaches_checked"] = approaches_checked
	report["navigation_approaches_checked"] = navigation_approaches_checked
	print("BUILDING_SITE_TRIAL ", JSON.stringify(report))
	get_tree().quit(0 if failures.is_empty() else 1)


func _ground_below(point: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 1.0, point - Vector3.UP * 3.0, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray)


func _check_approaches() -> void:
	var lower: Array = placement.bounds_min
	var upper: Array = placement.bounds_max
	for marker in exterior_markers:
		if not marker.get_meta("at_grade", false): continue
		var id: String = marker.get_meta("element_id")
		var outward := -marker.basis.z
		var edge := Vector3(upper[0] if outward.x > 0 else lower[0], marker.position.y,
			upper[2] if outward.z > 0 else lower[2])
		var reach := maxf(3.0, (edge - marker.position).dot(outward) + 1.5)
		if id == connect_door: reach = path_start.distance_to(path_end)
		var outside := _ground_below(marker.position + outward * reach)
		var threshold := _ground_below(marker.position + outward * 0.75)
		if outside.is_empty() or threshold.is_empty():
			failures.append("Site approach has no ground support: " + id)
			continue
		var start: Vector3 = outside.position
		var end: Vector3 = threshold.position
		var player := await _spawn_player(start)
		if await _walk_route(player, [end, start]):
			approaches[id] = start
			approaches_checked.append(id)
		else:
			failures.append("Player could not walk between terrain and entrance %s (at %s)." % [id, player.position])
		player.queue_free()
		await get_tree().physics_frame


func _entrances() -> Array:
	return approaches.values()


func _navigation() -> void:
	await super._navigation()
	if room_routes.is_empty(): return
	var navigation_map := get_world_3d().navigation_map
	for entry: Dictionary in placement.entrances:
		if not approaches.has(entry.id): continue
		var room: Dictionary = document.rooms.filter(func(r): return r.id == entry.room_id).front()
		var reachable := _room_nav_targets(navigation_map, room).any(func(target):
			return _reachable(navigation_map, [approaches[entry.id]], target))
		if reachable:
			navigation_approaches_checked.append(entry.id)
		else:
			failures.append("No navmesh route from the site approach to the room behind " + entry.id)


func _renders() -> void:
	if artifacts.is_empty(): return
	var camera := Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 60
	var target := Vector3(bounds.get_center().x, 1.5, bounds.get_center().y)
	var reach := bounds.size.length() + 3.0
	for view: Array in [["site_front", Vector3(-1, 0.45, 1)], ["site_rear", Vector3(1, 0.45, -1)]]:
		camera.position = target + reach * (view[1] as Vector3).normalized()
		camera.look_at(target)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path := artifacts.path_join(view[0] + ".png")
		if FileAccess.file_exists(path):
			failures.append("Site capture already exists: " + path)
			continue
		if get_viewport().get_texture().get_image().save_png(path) == OK:
			shots.append(path)
		else:
			failures.append("Could not save site view: " + path)
