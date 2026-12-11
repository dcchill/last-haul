extends Node
## Read-only siting check against an authored Last Haul map scene.

const Relief := preload("res://tools/maps/relief.gd")
var terrain_regions: Array = []
var authored_paths: Array = []
var issues: Array = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		_finish({"issues": [{"code": "arguments", "message": "Pass <package directory> <map scene> <x,y,z,yaw degrees> after --."}]})
		return
	var values := args[2].split(",")
	if values.size() != 4 or not Array(values).all(func(v): return v.is_valid_float() and is_finite(float(v))):
		_finish({"issues": [{"code": "arguments", "message": "Placement must be four finite numbers: x,y,z,yaw."}]})
		return
	var package := args[0]
	var metadata: Variant = JSON.parse_string(FileAccess.get_file_as_string(package.path_join("metadata.json")))
	if not metadata is Dictionary or metadata.get("schema_version") != 2 or not metadata.get("placement") is Dictionary:
		_finish({"issues": [{"code": "manifest", "message": "Re-export the building to obtain placement metadata."}]})
		return
	var scene_path := package.path_join("building.tscn")
	if not FileAccess.file_exists(scene_path) or metadata.get("scene_sha256", "") != FileAccess.get_sha256(scene_path):
		_finish({"issues": [{"code": "scene_hash", "message": "Native scene differs from the exported manifest."}]})
		return
	var scene := load(args[1]) as PackedScene
	if scene == null:
		_finish({"issues": [{"code": "map", "message": "Map scene could not be loaded."}]})
		return
	var map := scene.instantiate()
	for terrain: MapRiverTerrain in Relief.terrains(map):
		terrain.compute_heights()
		terrain_regions.append([terrain, Relief.xform_in(map, terrain)])
	var origin := Vector3(float(values[0]), float(values[1]), float(values[2]))
	var pose := Transform3D(Basis(Vector3.UP, deg_to_rad(float(values[3]))), origin)
	var placement: Dictionary = metadata.placement
	var envelope := _rectangle(Vector2(placement.bounds_min[0], placement.bounds_min[2]),
		Vector2(placement.bounds_max[0], placement.bounds_max[2]))
	var world_envelope := _polygon_at(envelope, pose)
	_check_existing_buildings(map, world_envelope)
	_check_paths(map, placement, pose)
	var terrain := _check_grade(placement, pose)
	var entries := _check_entrances(placement, pose)
	map.free()
	_finish({"building_id": metadata.building_id, "map": args[1], "position": [origin.x, origin.y, origin.z],
		"yaw_degrees": float(values[3]), "approval": metadata.approval, "terrain": terrain, "entrances": entries,
		"envelope_xz": Array(world_envelope).map(func(p): return [p.x, p.y]),
		"scope": "sampled terrain, authored building footprints and path corridors", "issues": issues})


func _finish(report: Dictionary) -> void:
	report["ok"] = report.issues.is_empty()
	print("BUILDING_SITE ", JSON.stringify(report))
	get_tree().quit(0 if report.ok else 1)


func _rectangle(a: Vector2, b: Vector2) -> PackedVector2Array:
	return PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])


func _polygon_at(polygon: PackedVector2Array, pose: Transform3D) -> PackedVector2Array:
	var points := PackedVector2Array()
	for p in polygon:
		var world := pose * Vector3(p.x, 0, p.y)
		points.append(Vector2(world.x, world.z))
	return points


func _check_existing_buildings(map: Node, envelope: PackedVector2Array) -> void:
	for building: MapBuilding in map.find_children("*", "", true, false).filter(func(n): return n is MapBuilding):
		if not building.footprint.has_area(): continue
		var outline := _rectangle(building.footprint.position, building.footprint.end)
		var world_outline := _polygon_at(outline, Relief.xform_in(map, building))
		if not Geometry2D.intersect_polygons(envelope, world_outline).is_empty():
			issues.append({"code": "building_overlap", "map_node": String(map.get_path_to(building))})


func _check_paths(map: Node, placement: Dictionary, pose: Transform3D) -> void:
	var grade_rooms := {}
	for room: Dictionary in placement.rooms:
		if not is_equal_approx(room.elevation, placement.grade_y): continue
		var outline := PackedVector2Array()
		for point: Array in room.polygon_xz: outline.append(Vector2(point[0], point[1]))
		grade_rooms[room.id] = _polygon_at(outline, pose)
	for path: MapPath in map.find_children("*", "", true, false).filter(func(n): return n is MapPath):
		if path.points.size() < 2 or path.width <= 0.0: continue
		var transform := Relief.xform_in(map, path)
		var label := String(map.get_path_to(path))
		authored_paths.append({"map_node": label, "points": _polygon_at(path.points, transform)})
		var covered := {}
		for outline in Geometry2D.offset_polyline(path.points, path.width / 2.0, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
			var corridor := _polygon_at(outline, transform)
			for id: String in grade_rooms:
				if not Geometry2D.intersect_polygons(corridor, grade_rooms[id]).is_empty():
					covered[id] = true
		if not covered.is_empty():
			issues.append({"code": "path_overlap", "map_node": label, "room_ids": covered.keys()})


func _ground_at(world: Vector3) -> Variant:
	for region: Array in terrain_regions:
		var terrain: MapRiverTerrain = region[0]
		var transform: Transform3D = region[1]
		var local := transform.affine_inverse() * world
		var xz := Vector2(local.x, local.z)
		if Rect2(-terrain.size / 2.0, terrain.size).has_point(xz):
			return (transform * Vector3(xz.x, terrain.height_at(xz), xz.y)).y
	return null


func _check_grade(placement: Dictionary, pose: Transform3D) -> Dictionary:
	var samples := 0
	var unknown := 0
	var grade_y: float = pose.origin.y + placement.grade_y
	var low := INF
	var high := -INF
	var excavations: Array = []
	for room: Dictionary in placement.rooms:
		if not is_equal_approx(room.elevation, placement.grade_y): continue
		for point in _room_samples(room.polygon_xz):
			var ground: Variant = _ground_at(pose * Vector3(point.x, placement.grade_y, point.y))
			if ground == null:
				unknown += 1
				continue
			samples += 1
			low = minf(low, ground)
			high = maxf(high, ground)
	for foundation: Dictionary in placement.foundations:
		var exposed: Array = []
		var bottom := INF
		for p: Array in foundation.footings:
			var point := pose * Vector3(p[0], p[1], p[2])
			bottom = minf(bottom, point.y)
			var ground: Variant = _ground_at(point)
			if ground == null:
				unknown += 1
				continue
			samples += 1
			low = minf(low, ground)
			high = maxf(high, ground)
			if ground + Relief.FLAT < point.y:
				exposed.append({"position": [point.x, point.y, point.z], "terrain_y": ground})
		if not exposed.is_empty():
			issues.append({"code": "unsupported_footing", "foundation_id": foundation.id, "points": exposed})
		if foundation.kind == "slab" and is_finite(bottom):
			var void_samples := 0
			for point in _room_samples(foundation.polygon_xz):
				var ground: Variant = _ground_at(pose * Vector3(point.x, foundation.floor_elevation, point.y))
				if ground == null:
					unknown += 1
				elif ground + Relief.FLAT < bottom:
					void_samples += 1
			if void_samples:
				issues.append({"code": "unsupported_slab", "foundation_id": foundation.id, "ground_below_slab_samples": void_samples})
		if foundation.excavation_required:
			excavations.append(_check_excavation(foundation, pose))
	if unknown or samples == 0:
		issues.append({"code": "terrain_not_sampled", "samples_without_terrain": unknown})
	if high > grade_y + Relief.FLAT:
		issues.append({"code": "terrain_above_grade", "height_above_grade": high - grade_y})
	return {"samples": samples, "min_y": low if samples else null, "max_y": high if samples else null,
		"target_grade_y": grade_y, "excavations": excavations}


func _check_excavation(foundation: Dictionary, pose: Transform3D) -> Dictionary:
	var polygon := PackedVector2Array()
	for p: Array in foundation.polygon_xz: polygon.append(Vector2(p[0], p[1]))
	var floor_y: float = pose.origin.y + foundation.floor_elevation
	var remaining := 0
	var cannot_sample := 0
	for point in _room_samples(foundation.polygon_xz):
		var ground: Variant = _ground_at(pose * Vector3(point.x, foundation.floor_elevation, point.y))
		if ground == null:
			cannot_sample += 1
		elif ground > floor_y + Relief.FLAT:
			remaining += 1
	var result := {"foundation_id": foundation.id, "world_floor_y": floor_y, "ground_above_floor_samples": remaining,
		"samples_without_terrain": cannot_sample, "polygon_xz": Array(_polygon_at(polygon, pose)).map(func(p): return [p.x, p.y])}
	if remaining or cannot_sample:
		var issue := result.duplicate()
		issue["code"] = "excavation_required"
		issues.append(issue)
	return result


func _room_samples(points: Array) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for p: Array in points: polygon.append(Vector2(p[0], p[1]))
	var bounds := Rect2(polygon[0], Vector2.ZERO)
	for p in polygon: bounds = bounds.expand(p)
	var grid := Vector2i(ceili(bounds.size.x), ceili(bounds.size.y)).clamp(Vector2i.ONE, Vector2i(64, 64))
	var samples := polygon.duplicate()
	for x in grid.x:
		for z in grid.y:
			var p := bounds.position + bounds.size * Vector2((x + 0.5) / grid.x, (z + 0.5) / grid.y)
			if Geometry2D.is_point_in_polygon(p, polygon): samples.append(p)
	return samples


func _check_entrances(placement: Dictionary, pose: Transform3D) -> Array:
	var found_grade := false
	var result: Array = []
	for entry: Dictionary in placement.entrances:
		var p: Array = entry.position
		var d: Array = entry.outward
		var position := pose * Vector3(p[0], p[1], p[2])
		var outward := pose.basis * Vector3(d[0], d[1], d[2])
		var ground: Variant = _ground_at(position + outward) if entry.at_grade else null
		if entry.at_grade:
			found_grade = true
			if ground == null or absf(ground - position.y) > DPMConfig.shared().step_height:
				issues.append({"code": "entrance_needs_approach", "entrance_id": entry.id})
		result.append({"id": entry.id, "position": [position.x, position.y, position.z],
			"outward": [outward.x, outward.y, outward.z], "approach_ground_y": ground, "at_grade": entry.at_grade,
			"nearest_path": _nearest_path(Vector2(position.x, position.z))})
	if not found_grade:
		issues.append({"code": "no_at_grade_entrance", "message": "Author and verify an exterior route from terrain to the building."})
	return result


func _nearest_path(position: Vector2) -> Dictionary:
	var nearest := {}
	var distance_squared := INF
	for path: Dictionary in authored_paths:
		var points: PackedVector2Array = path.points
		for i in points.size() - 1:
			var point := Geometry2D.get_closest_point_to_segment(position, points[i], points[i + 1])
			var candidate := position.distance_squared_to(point)
			if candidate < distance_squared:
				distance_squared = candidate
				nearest = {"map_node": path.map_node, "point_xz": [point.x, point.y],
					"distance_to_centerline": sqrt(candidate)}
	return nearest
