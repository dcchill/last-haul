extends RefCounted
## Placement data uses building-local metres and the authored grade datum of y = 0.


static func entrances(model: RefCounted) -> Array:
	var owners := {}
	var rooms_by_level := {}
	for room: Dictionary in model.document.rooms:
		var polygon: PackedVector2Array = model.polygon(room)
		if not rooms_by_level.has(room.level_id): rooms_by_level[room.level_id] = []
		rooms_by_level[room.level_id].append(polygon)
		for edge: Dictionary in room.boundary:
			if not owners.has(edge.wall_id): owners[edge.wall_id] = []
			owners[edge.wall_id].append({"room_id": room.id, "polygon": polygon})
	var result: Array = []
	for opening: Dictionary in model.document.openings:
		if opening.kind not in ["door", "custom"]: continue
		var adjacent: Array = owners.get(opening.wall_id, [])
		if adjacent.size() != 1: continue
		var wall: Dictionary = model.item(opening.wall_id)
		var a: Vector2 = model.point(wall.a)
		var along: Vector2 = (model.point(wall.b) - a).normalized()
		var centre := a + along * (float(opening.offset) + float(opening.width) / 2.0)
		var outward := along.orthogonal()
		if Geometry2D.is_point_in_polygon(centre + outward * 0.001, adjacent[0].polygon):
			outward = -outward
		var outside := centre + outward * (float(wall.thickness) / 2.0 + 0.01)
		if rooms_by_level[wall.level_id].any(func(p): return Geometry2D.is_point_in_polygon(outside, p)):
			continue
		var y: float = model.item(wall.level_id).elevation + opening.sill
		result.append({"id": opening.id, "kind": opening.kind, "level_id": wall.level_id, "room_id": adjacent[0].room_id,
			"position": [centre.x, y, centre.y], "outward": [outward.x, 0.0, outward.y], "at_grade": is_zero_approx(y),
			"width": opening.width, "height": opening.height})
	return result


static func describe(model: RefCounted, building: Node3D, exterior: Array) -> Dictionary:
	var bounds := AABB()
	var first := true
	for node: MeshInstance3D in building.find_children("*", "MeshInstance3D", false, false):
		var mesh_bounds := node.transform * node.get_aabb()
		bounds = mesh_bounds if first else bounds.merge(mesh_bounds)
		first = false
	var rooms: Array = []
	for room: Dictionary in model.document.rooms:
		var polygon: PackedVector2Array = model.polygon(room)
		var elevation: float = model.item(room.level_id).elevation
		rooms.append({"id": room.id, "level_id": room.level_id, "elevation": elevation,
			"purpose": room.purpose, "polygon_xz": Array(polygon).map(func(p): return [p.x, p.y])})
	var foundations: Array = []
	for foundation: Dictionary in model.document.foundations:
		var points: Array = []
		for node: Marker3D in building.find_children("*", "Marker3D", false, false):
			if node.has_meta("terrain_support") and node.get_meta("element_id") == foundation.id:
				points.append([node.position.x, node.position.y, node.position.z])
		foundations.append({"id": foundation.id, "level_id": foundation.level_id, "kind": foundation.kind,
			"floor_elevation": model.item(foundation.level_id).elevation, "polygon_xz": foundation.polygon,
			"excavation_required": foundation.kind == "basement", "footings": points})
	return {"coordinates": model.document.coordinates, "units": model.document.units, "grade_y": 0.0,
		"bounds_min": [bounds.position.x, bounds.position.y, bounds.position.z],
		"bounds_max": [bounds.end.x, bounds.end.y, bounds.end.z],
		"rooms": rooms, "foundations": foundations, "entrances": exterior, "anchors": model.document.anchors}


static func add_markers(building: Node3D, placement: Dictionary) -> void:
	var markers := Node3D.new()
	markers.name = "PlacementAnchors"
	building.add_child(markers)
	for entry: Dictionary in placement.entrances:
		var marker := Marker3D.new()
		marker.name = "Entrance_" + entry.id
		marker.position = Vector3(entry.position[0], entry.position[1], entry.position[2])
		marker.rotation.y = atan2(-entry.outward[0], -entry.outward[2])
		marker.set_meta("element_id", entry.id)
		marker.set_meta("at_grade", entry.at_grade)
		markers.add_child(marker)
	for entry: Dictionary in placement.anchors:
		var marker := Marker3D.new()
		marker.name = "Anchor_" + entry.id
		var p: Array = entry.transform.position
		var r: Array = entry.transform.rotation_degrees
		marker.position = Vector3(p[0], p[1], p[2])
		marker.rotation_degrees = Vector3(r[0], r[1], r[2])
		marker.set_meta("kind", entry.kind)
		marker.set_meta("anchor_id", entry.id)
		markers.add_child(marker)
