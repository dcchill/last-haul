extends "sky.gd"
## The map and game world both use projected metres, east along X and south
## along Z. Keep the parcel transform all the way through room discovery.
const Layout := preload("runtime.gd")
const Survey := preload("res://data/puas/richmond/boundary.json")
const Streets := preload("res://data/puas/richmond/sites.json")
var ring := PackedVector2Array()
var lots := {}


func light_site() -> void:
	super.light_site()
	if not grade:
		return
	# A near-eye particle can cover much of a drawer pull. Soften only
	# this district's dust and drift billboards, retaining their simulation.
	var mask := GradientTexture2D.new()
	mask.width = 48
	mask.height = 48
	mask.fill = GradientTexture2D.FILL_RADIAL
	mask.fill_from = Vector2(.5,.5)
	mask.fill_to = Vector2(1.,.5)
	mask.gradient = Gradient.new()
	mask.gradient.colors = PackedColorArray([Color.WHITE,Color(1.,1.,1.,0.)])
	for mote in grade.get_children():
		if mote is GPUParticles3D and mote.draw_pass_1 is QuadMesh:
			var mat := mote.draw_pass_1.material as StandardMaterial3D
			if mat:
				mat.albedo_texture = mask
				mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
				mat.distance_fade_min_distance = .5
				mat.distance_fade_max_distance = 1.25


static func outline(xf: Transform3D, rect: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for p in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var corner := xf * Vector3(p.x, 0, p.y)
		points.append(Vector2(corner.x, corner.z))
	return points


func survey(area: Dictionary = {}) -> bool:
	if Survey.data.fixture or Survey.data.polygon_xz.size() < 4 or Streets.data.boundary_id != Survey.data.id:
		return false
	for pair: Array in area.get("polygon_xz",Survey.data.polygon_xz):
		var p := Vector2(pair[0],pair[1])
		bounds = Rect2(p, Vector2.ZERO) if ring.is_empty() else bounds.expand(p)
		ring.append(p)
	if ring[0] != ring[-1]:
		return false
	for road: Dictionary in area.get("roads",Streets.data.context_roads):
		for line: Array in road.xz:
			var vertices := PackedVector2Array()
			for p: Array in line:
				vertices.append(Vector2(p[0],p[1]))
			var tint := Color("737770") if road.kind == "service" else Color("9b9780")
			map_data.shapes.append({"points":vertices,"filled":false,"road":true,"width":road.width_m,"color":tint})
	map_data.shapes.append({"points":ring, "filled":false, "width":1., "color":Color("e7c38b")})
	return true


func _in_bounds(poly: PackedVector2Array) -> bool:
	for i in poly.size():
		if not Geometry2D.is_point_in_polygon(poly[i], ring):
			return false
		for j in range(1, ring.size()):
			if Geometry2D.segment_intersects_segment(poly[i-1], poly[i], ring[j-1], ring[j]) != null:
				return false
	return true


static func perimeter(plan: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	for p: Array in plan.site.footprint:
		points.append(Vector2(p[0],p[1]))
	return points


func parcel(host: Node3D, plan: Dictionary) -> bool:
	var xf := host.global_transform
	var expected := Transform3D(Basis(Vector3.UP, deg_to_rad(plan.yaw)), Layout.point(plan.origin))
	if not xf.is_equal_approx(expected) or plan.id in lots or plan.fixture or plan.volumes.is_empty() \
			or plan.site.fixture or plan.site.boundary_id != Survey.data.id:
		return false
	var levels := {}
	var rooms := {}
	for level: Dictionary in plan.floors:
		if level.id in levels or level.id == "" or level.id.validate_filename() != level.id or level.clear <= 0. \
				or plan.volumes.filter(func(v): return v.id == level.id).size() != 1:
			return false
		levels[level.id] = level
	var poly := perimeter(plan)
	if poly.size() < 3 or not _in_bounds(poly):
		return false
	map_data.shapes.append({"points":poly,"filled":true,"color":Color("c3c0a5"),"width":1.})
	for room: Dictionary in plan.rooms:
		if not room.reachable:
			continue
		var r := Layout.rect(room.rect)
		if room.floor not in levels or room.id in rooms or not _in_bounds(outline(xf, r)):
			return false
		var level: Dictionary = levels[room.floor]
		var at := xf.translated_local(Vector3.UP * level.y)
		var local := AABB(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, level.clear, r.size.y))
		interior_rooms.append({"id": room.id, "building":plan.id, "xform":at, "rect":r, "recipe":room.use, "mood":""})
		thermal_rooms.append({"id":room.id, "building":plan.id, "kind":room.use, "ruin":false,
			"aabb":at * local, "box":local, "frame":at, "footprint":poly})
		rooms[room.id] = AABB(local.position + Vector3.UP * level.y, local.size)
	# Carry shelter through the open stairwell, but never over the entire
	# lower room. The upper landing remains a separate room.
	var wells := []
	for stair: Dictionary in plan.get("stairs", []):
		if stair.state != "open":
			continue
		if stair.id in rooms or stair.a not in rooms or stair.b not in rooms or stair.floors.size() != 2:
			return false
		var lower: AABB = rooms[stair.a]
		var upper: AABB = rooms[stair.b]
		var r := Layout.rect(stair.rect)
		if upper.position.y <= lower.end.y or not r.has_area() or not _in_bounds(outline(xf, r)):
			return false
		var below := Rect2(lower.position.x,lower.position.z,lower.size.x,lower.size.z)
		var base := lower.end.y if below.encloses(r) else lower.position.y
		var local := AABB(Vector3(r.position.x, base, r.position.y),
			Vector3(r.size.x, upper.end.y - base, r.size.y))
		wells.append(local)
		thermal_rooms.append({"id":stair.id, "building":plan.id, "kind":"stair_hall", "ruin":false,
			"aabb":xf * local, "box":local, "frame":xf, "footprint":poly})
	var envelope := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		envelope = envelope.expand(p)
	var index := -1
	if not rooms.is_empty():
		# MapScreen draws an axis-aligned rectangle for each label. Keep that
		# target inside the actual rotated polygon drawn in the shape layer.
		index = map_data.buildings.size()
		var center: Vector3 = xf * rooms.values()[0].get_center()
		bld(plan.title, Rect2(Vector2(center.x,center.z)-Vector2.ONE,Vector2.ONE*2))
		map_data.buildings[index].footprint = envelope
		map_data.buildings[index].id = plan.id
		if plan.has("spawn"):
			var p := xf * Layout.point(plan.spawn)
			if not Geometry2D.is_point_in_polygon(Vector2(p.x,p.z), ring):
				return false
			insertions.append({"id":plan.id, "name":plan.title, "pos":p, "yaw":plan.yaw})
	for socket: Dictionary in plan.searches:
		if socket.room not in rooms or not rooms[socket.room].has_point(Layout.point(socket.at)):
			return false
	for portal: Dictionary in plan.openings:
		if portal.state in ["operable","conditional"] and (portal.b not in rooms or (portal.a != "exterior" and portal.a not in rooms)):
			return false
	lots[plan.id] = {"envelope":envelope, "polygon":poly, "index":index, "inverse":xf.affine_inverse(),
		"rooms":rooms, "shelter":rooms.values() + wells}
	return true


func update_visited(pos: Vector3) -> void:
	current_building = -1
	var ground := Vector2(pos.x, pos.z)
	for lot: Dictionary in lots.values():
		if lot.index < 0 or not lot.envelope.has_point(ground):
			continue
		if not Geometry2D.is_point_in_polygon(ground,lot.polygon):
			continue
		var local: Vector3 = lot.inverse * pos
		local.y += .3
		for box: AABB in lot.shelter:
			if box.grow(.10).has_point(local):
				current_building = lot.index
				visited_buildings[current_building] = true
				return
