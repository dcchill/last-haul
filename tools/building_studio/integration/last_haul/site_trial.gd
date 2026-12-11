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


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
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
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	zone.build(rng, {"time": "day", "weather": "clear", "insertion": ZoneEverglades.INSERTION_IDS[0]})
	# Keep the package in its authored coordinates so the shared checker keeps the same targets.
	zone.transform = pose.affine_inverse()
	zone.force_update_transform()


func _run() -> void:
	if zone == null:
		_finish()
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _check_approaches()
	await super._run()


func _finish() -> void:
	var report := _result()
	report["site"] = site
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
