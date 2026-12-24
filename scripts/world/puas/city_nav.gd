extends RefCounted
## Prebake the clipped street network and ground-floor solids in one world
## frame. Only feed nearby colliders to each tile. Adjacent tiles share the
## engine's exact 20 cm grid, with no proximity join across narrow walls.
const Binding := preload("city_bindings.gd")
const District := preload("city_zone.gd")
const Layout := preload("runtime.gd")
const PATH := Binding.BAKED + "/routes.res"
const TILE := 96.
const RADIO_BASE := Vector3(-4.25,0,.73)
const BORDER := 1.2
var cells := {}
var solid_count := 0
var terrain_count := 0
var _routes := PATH
var base_height := 0.
var _area := {}


func _init(area: Dictionary = {}) -> void:
	_area = area
	if not area.is_empty():
		_routes = Binding.BAKED + "/east_routes.res"


# Cover the excluded side of each segment with a convex obstruction.
# Extend adjacent strips slightly to avoid narrow walkable seams.
func _cordon(input: NavigationMeshSourceGeometryData3D) -> void:
	var cut: Array = _area.cut
	for i in range(1,cut.size()):
		var a := Vector3(cut[i-1][0]+2.,0,cut[i-1][1]-.1)
		var b := Vector3(cut[i][0]+2.,0,cut[i][1]+.1)
		input.add_projected_obstruction(PackedVector3Array([
			Vector3(-1200,0,a.z),a,b,Vector3(-1200,0,b.z)]),-20.,160.,true)



## Thresholds publish a new map iteration without rebuilding the tiles.
## Refresh the existing query object's index so all active actors keep
## their route reference. Fall back to the full map during a tile swap.
class DistrictRoutes extends "res://scripts/raid/raid_routes.gd":
	# Optional interval counters for the player's real-time timing run.
	var recording := false
	var snaps := 0
	var snap_us := 0
	var trips := 0
	var trip_us := 0
	var worst_trip := 0
	var worst_pair := ""
	var tiles: Array
	var links: Array[NavigationLink3D] = []

	func install(map: RID, regions: Array, doors: Array[Door]) -> void:
		tiles = regions
		# The default search limit can truncate a route across districts.
		# Match the baked city surface and include the live thresholds.
		search_polygons = 1 + doors.size()
		for region: NavigationRegion3D in tiles:
			search_polygons += region.navigation_mesh.get_polygon_count()
		for door in doors:
			if door.get_meta("alternate_route",true):
				links.append(door.get_node("Threshold"))
		index_tiles(map,regions)

	func path_on_mesh(map: RID, start: Vector3, goal: Vector3) -> PackedVector3Array:
		if not recording:
			return _trip(map,start,goal)
		var first := Time.get_ticks_usec()
		var result := _trip(map,start,goal)
		var duration := Time.get_ticks_usec()-first
		trips += 1
		trip_us += duration
		if duration > worst_trip:
			worst_trip = duration
			worst_pair = str(start)+" to "+str(goal)
		return result

	func closest(map: RID, point: Vector3) -> Vector3:
		if not recording:
			return super(map,point)
		var first := Time.get_ticks_usec()
		var result := super(map,point)
		snaps += 1
		snap_us += Time.get_ticks_usec()-first
		return result

	# Use the same city budget for a filtered corridor, an unrestricted
	# search and a door shortcut. A disconnected goal can cause a second
	# search for the nearest reachable polygon within the same request.
	func _query(map: RID, start: Vector3, goal: Vector3, regions: Array[RID] = []) -> PackedVector3Array:
		var query := NavigationPathQueryParameters3D.new()
		query.map = map
		query.start_position = start
		query.target_position = goal
		query.metadata_flags = 0
		query.included_regions = regions
		query.path_search_max_polygons = 2 * search_polygons
		var result := NavigationPathQueryResult3D.new()
		NavigationServer3D.query_path(query,result)
		return result.path

	func _corridor(map: RID, start: Vector3, goal: Vector3) -> PackedVector3Array:
		if not _current(map):
			return _query(map,start,goal)
		var margin := maxf(PATH_MARGIN, .35 * start.distance_to(goal))
		var corridor := AABB(start,Vector3.ZERO).expand(goal).grow(margin)
		var included: Array[RID] = []
		for i in _bounds.size():
			if corridor.intersects(_bounds[i]):
				included.append(_regions[i])
		var points := _query(map,start,goal,included)
		if included.is_empty() or included.size() == _regions.size():
			return points
		if not points.is_empty() and points[-1].distance_to(goal) < .05:
			# Keep RaidRoutes' lower bound on a detour outside this box.
			var length := 0.
			for i in range(1,points.size()):
				length += points[i-1].distance_to(points[i])
			if length*length < start.distance_squared_to(goal) + 4.*margin*margin:
				return points
		return _query(map,start,goal)

	func _trip(map: RID, start: Vector3, goal: Vector3) -> PackedVector3Array:
		# A region filter can still return a complete detour while omitting
		# the shorter route through a live link. Compare the best possible
		# trip via each open leaf with the length of that detour. Only ask
		# for a second path if the opening could save distance.
		var path := _corridor(map,start,goal)
		if path.is_empty() or path[-1].distance_to(goal) > .05:
			return path
		var length := -1.
		for link in links:
			if not is_instance_valid(link) or not link.enabled:
				continue
			if length < 0.:
				length = 0.
				for i in range(1,path.size()):
					length += path[i].distance_to(path[i-1])
			var a := link.to_global(link.start_position)
			var b := link.to_global(link.end_position)
			var via := minf(start.distance_to(a)+goal.distance_to(b),start.distance_to(b)+goal.distance_to(a))
			# Allow for the endpoints snapping to the two adjacent floors.
			if via + a.distance_to(b) < length + .8:
				var direct := _query(map,start,goal)
				if not direct.is_empty() and direct[-1].distance_to(goal)<.05:
					return direct
				return path
		return path

	func _current(map: RID) -> bool:
		if super(map):
			return true
		if map != _map or _iteration <= 0 or NavigationServer3D.map_get_regions(map).size() != tiles.size():
			return false
		for tile: NavigationRegion3D in tiles:
			if not is_instance_valid(tile) or not tile.enabled or tile.get_navigation_map() != map:
				return false
		_regions.clear()
		_bounds.clear()
		_near.clear()
		index_tiles(map,tiles)
		return super(map)


static func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.z / TILE))


func _index(entry: Dictionary, box: AABB) -> void:
	var a := _cell(box.position - Vector3.ONE * BORDER)
	var b := _cell(box.end + Vector3.ONE * BORDER)
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			cells.get_or_add(Vector2i(x,z),[]).append(entry)


func _floor(points: PackedVector3Array, xf: Transform3D) -> void:
	var bounds := AABB(points[0],Vector3.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	_index({"faces":points,"xf":xf}, xf * bounds)


func _obstacle(xf: Transform3D, size: Vector3, cap := INF) -> void:
	var points := PackedVector3Array()
	var projected := PackedVector2Array()
	# A diagonal 160 mm partition can fall between 200 mm cell centres.
	# Give the projected wall at least one occupied sample across its
	# normal at any yaw. Preserve length, aperture width and real collision.
	# Small posts and street trees can vanish between cell centres.
	# Give a moving patrol room to round the projected shaft on a bend.
	if size.y > 3.8 and maxf(size.x,size.z) < .45:
		size.x = .89
		size.z = .89
	elif size.y >= 1. and maxf(size.x,size.z) > .55:
		size.x = maxf(size.x,.36)
		size.z = maxf(size.z,.36)
	var half := size*.5
	for x in [-half.x,half.x]:
		for z in [-half.z,half.z]:
			for y in [-half.y,half.y]:
				var corner := xf * Vector3(x,y,z)
				projected.append(Vector2(corner.x,corner.z))
	var hull := Geometry2D.convex_hull(projected)
	for i in hull.size()-1:
		points.append(Vector3(hull[i].x,0,hull[i].y))
	var bounds := xf * AABB(-half,size)
	_index({"polygon":points,"bottom":bounds.position.y-.35,"height":minf(bounds.size.y+.70,cap - bounds.position.y+.35)}, bounds)
	solid_count += 1


func _box(xf: Transform3D, size: Vector3, lot: Dictionary) -> void:
	var slab: float = lot.base
	var half := size*.5
	var bounds := xf * AABB(-half,size)
	# No floor geometry on counter tops, inaccessible stairs or roofing.
	if bounds.position.y > lot.high + 1.75:
		return
	if bounds.end.y > slab+.16:
		# Only a scheduled upper slab or the solid incline inside its open
		# stairwell may add a second surface. Fit the same slope as the player.
		var support := false
		var cap := INF
		var center: Vector3 = lot.inverse * xf.origin
		if lot.high > slab and size.y < .65 and xf.basis.y.y > .77:
			for flight: Rect2 in lot.stairs:
				if flight.has_point(Vector2(center.x,center.z)) and minf(size.x,size.z) > .7:
					support = bounds.end.y <= lot.high + .16
		for level: float in lot.upper:
			if absf(bounds.end.y - level) <= .14 and size.y <= .65 and xf.basis.y.y > .99:
				support = true
			if bounds.position.y < level - 1. and bounds.end.y <= level+.15:
				cap = minf(cap,level-.20)
		if not support:
			_obstacle(xf,size,cap)
			return
	if bounds.end.y < slab-1.5:
		return
	# Preserve the incline of the support face on threshold ramps.
	var a := Vector3(-half.x,half.y,-half.z)
	var b := Vector3(half.x,half.y,-half.z)
	var c := Vector3(half.x,half.y,half.z)
	var d := Vector3(-half.x,half.y,half.z)
	_floor(PackedVector3Array([a,b,c,a,c,d]), xf)


## Signatures include the actual local collider arrays. Replacing the DEM,
## changing a fitting, moving a gate or retargeting a doorway invalidates routes.
func scan(city: Node3D, buildings: Dictionary, compiling: bool) -> String:
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(var_to_bytes([District.Survey.data.id,TILE,BORDER]))
	if not _area.is_empty():
		var scars: Array = city.get_node("Streets/DowntownSurvey/BlastSites").get_meta("sites")
		digest.update(var_to_bytes([_area.cut,_area.polygon_xz,scars]))
		# Keep the isolated bowl floors out of patrol and spawn sampling.
		if compiling:
			for scar: Vector3 in scars:
				var center := Vector3(scar.x,-15.,scar.z)
				var ring := PackedVector3Array()
				var reach := 1.32*scar.y+1.2
				for j in 32:
					ring.append(center + Vector3.BACK.rotated(Vector3.UP,TAU*j/32.)*reach)
				var ext := Vector3(reach,0,reach)
				_index({"polygon":ring,"bottom":-15.,"height":120.},AABB(center-ext,ext*2.+Vector3.UP*120.))
	var bases := {}
	for id: String in buildings:
		var lot: Dictionary = buildings[id]
		var host: Node3D = lot.host
		var plan: Dictionary = lot.plan
		var base := host.global_position.y
		var top := base
		var upper: Array[float] = []
		var stairs: Array[Rect2] = []
		for level: Dictionary in plan.floors:
			if level.y > 0 and plan.rooms.any(func(room): return room.floor == level.id and room.reachable):
				upper.append(base + level.y)
				top = maxf(top,base + level.y)
		for stair: Dictionary in plan.get("stairs",[]):
			if stair.state == "open":
				stairs.append(Layout.rect(stair.rect))
		if not upper.is_empty() and stairs.is_empty():
			push_error("Accessible upper storey lacks open stairs in " + id)
			return ""
		bases[host] = {"base":base, "high":top, "upper":upper, "stairs":stairs,
			"inverse":host.global_transform.affine_inverse()}
		digest.update(Binding.signature(plan).to_utf8_buffer())
		if not compiling:
			continue
		if id == "main_1801" and buildings.has("main_1787"):
			# Reserve the field radio body before the runtime creates its
			# ground-fitted mesh, trigger and departure ring.
			_obstacle(host.global_transform.translated_local(RADIO_BASE),Vector3(.72,3.,.68))
		for stair: Dictionary in plan.get("stairs",[]):
			if stair.state != "open" or stair.travel != "return":
				continue
			var well := Layout.rect(stair.rect)
			var turn := Layout.point(stair.ascent[3])
			var toe := Layout.point(stair.ascent[1])
			# Reserve turning room past the shared newels. Patrol steering
			# rounds a corner before reaching its exact navigation vertex.
			var end := turn.z - .31
			var axis := Vector3(well.get_center().x,toe.y+2.,(end+toe.z)*.5)
			_obstacle(host.global_transform.translated_local(axis),Vector3(1.52,4.6,toe.z-end))
		# A steel shutter can be only 52 mm thick. Its physical collider
		# alone can disappear between samples on the 200 mm Recast grid.
		# Cut the full threshold and never attach links to a sealed gate.
		for portal: Dictionary in plan.openings:
			if portal.kind == "door" and portal.state in ["operable","conditional","sealed"]:
				var axis := Basis(Vector3.UP,PI*.5 if portal.wall in ["east","west"] else 0.)
				var at: Vector3 = Layout.point(portal.at) + Vector3.UP * portal.height*.5
				_obstacle(host.global_transform * Transform3D(axis,at), Vector3(portal.width+.4,portal.height,.48))
		if plan.rooms.all(func(room): return not room.reachable):
			for volume: Dictionary in plan.volumes:
				var rect := Layout.rect(volume.rect)
				var p := rect.get_center()
				_obstacle(host.global_transform.translated_local(Vector3(p.x,0,p.y)), Vector3(rect.size.x,5,rect.size.y))
		else:
			# A continuous slab can extend through a blocked pantry or
			# vacant flat. Remove the floor there without cutting through
			# a reachable room directly above or below it.
			for room: Dictionary in plan.rooms:
				if room.reachable:
					continue
				var level: Dictionary = plan.floors.filter(func(f): return f.id == room.floor).front()
				if level.y > 0. and not upper.has(float(base + level.y)):
					continue
				var rect := Layout.rect(room.rect)
				var p := rect.get_center()
				var axis := Vector3(p.x,level.y+.4,p.y)
				_obstacle(host.global_transform.translated_local(axis),Vector3(rect.size.x,1.6,rect.size.y))
	for node: CollisionShape3D in city.find_children("*","CollisionShape3D",true,false):
		var body := node.get_parent() as StaticBody3D
		if not body or node.disabled or (body.collision_layer & 1) == 0:
			continue
		var xf := node.global_transform
		digest.update(var_to_bytes(xf))
		if node.shape is ConcavePolygonShape3D:
			var triangles: PackedVector3Array = node.shape.get_faces()
			digest.update(triangles.to_byte_array())
			if compiling and body.is_in_group("city_surface") and not triangles.is_empty():
				_floor(triangles,xf)
				terrain_count += 1
			continue
		var size := Vector3.ZERO
		if node.shape is BoxShape3D:
			size = node.shape.size
		elif node.shape is CylinderShape3D:
			size = Vector3(node.shape.radius*2,node.shape.height,node.shape.radius*2)
		else:
			push_error("Unsupported city collider " + str(node.get_path()))
			return ""
		digest.update(var_to_bytes(size))
		if not compiling:
			continue
		var owner: Node = body
		while owner != city and owner not in bases:
			owner = owner.get_parent()
		if owner in bases:
			_box(xf,size,bases[owner])
		else:
			_obstacle(xf,size)
	return digest.finish().hex_encode()


## Recast's detail pass can occasionally put a third triangle on an existing
## edge over a grade break. Re-sample that tile, preserving its grid and seam.
static func _clean(mesh: NavigationMesh) -> bool:
	var vertices := mesh.get_vertices()
	var edges := {}
	for i in mesh.get_polygon_count():
		var face := mesh.get_polygon(i)
		for j in face.size():
			var a := Vector3i((vertices[face[j-1]] * 1000.).round())
			var b := Vector3i((vertices[face[j]] * 1000.).round())
			var pair := [a,b] if a < b else [b,a]
			edges[pair] = edges.get(pair,0) + 1
			if a == b or edges[pair] > 2:
				return false
	return true


func _tile(cell: Vector2i) -> NavigationMesh:
	var input := NavigationMeshSourceGeometryData3D.new()
	for source: Dictionary in cells[cell]:
		if source.has("faces"):
			input.add_faces(source.faces, source.xf)
		else:
			input.add_projected_obstruction(source.polygon,source.bottom,source.height,true)
	if not _area.is_empty():
		_cordon(input)
	var mesh := Raid._nav_template()
	mesh.agent_radius = .4
	mesh.agent_max_climb = .2
	mesh.border_size = BORDER
	mesh.filter_baking_aabb = AABB(Vector3(cell.x*TILE-BORDER,base_height-10.,cell.y*TILE-BORDER),
		Vector3(TILE+BORDER*2,128.,TILE+BORDER*2))
	for interval in [6.,5.,7.,4.,8.]:
		mesh.detail_sample_distance = interval
		NavigationServer3D.bake_from_source_geometry_data(mesh,input)
		if _clean(mesh):
			return mesh
	push_error("Non-manifold downtown route tile " + str(cell))
	return null


func bake(city: Node3D, buildings: Dictionary, ring: PackedVector2Array) -> bool:
	var key := scan(city,buildings,true)
	if key == "" or terrain_count == 0:
		push_error("Missing city navigation surfaces")
		return false
	# Optional interval counters for the player's real-time timing run.
	var recording := false
	var snaps := 0
	var snap_us := 0
	var trips := 0
	var trip_us := 0
	var worst_trip := 0
	var worst_pair := ""
	var tiles: Array[NavigationMesh] = []
	var faces := 0
	var vertices := 0
	for cell: Vector2i in cells:
		var mesh := _tile(cell)
		if not mesh:
			return false
		if mesh.get_polygon_count() <= 0:
			continue
		for p in mesh.get_vertices():
			if not Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),ring):
				push_error("Navigation extends outside downtown at " + str(p))
				return false
		faces += mesh.get_polygon_count()
		vertices += mesh.get_vertices().size()
		tiles.append(mesh)
	print("CITY routes tiles=",tiles.size()," faces=",faces," points=",vertices,
		" surfaces=",terrain_count," obstacles=",solid_count)
	var network := Resource.new()
	network.set_meta("puas_collision",key)
	network.set_meta("tiles",tiles)
	return faces > 0 and ResourceSaver.save(network,_routes,ResourceSaver.FLAG_COMPRESS) == OK


## An opening with no bypass is mandatory for any trip between its two
## sides. The base pathfinder already retries incomplete paths on the full
## map. A complete path cannot gain a shortcut into and out of a dead end.
## Consider every operable portal open here to stay conservative during play.
static func _has_bypass(plan: Dictionary, portal: Dictionary) -> bool:
	var links := {}
	for edge: Dictionary in plan.openings + plan.get("stairs",[]):
		if edge.id == portal.id or edge.state not in ["open","operable","conditional"]:
			continue
		if not edge.has_all(["a","b"]):
			return true
		links.get_or_add(edge.a,[]).append(edge.b)
		links.get_or_add(edge.b,[]).append(edge.a)
	var active := [portal.a]
	var seen := {}
	while not active.is_empty():
		var room: String = active.pop_back()
		if room == portal.b:
			return true
		if room not in seen:
			seen[room] = true
			active.append_array(links.get(room,[]))
	return false


func install(raid: Raid, city: Node3D, buildings: Dictionary) -> bool:
	var network := load(_routes)
	var key := scan(city,buildings,false)
	if key.is_empty() or not network or network.get_meta("puas_collision","") != key:
		return false
	for row: Dictionary in buildings.values():
		for portal: Dictionary in row.plan.openings:
			if portal.state in ["operable","conditional"]:
				var door := row.host.get_node("Door_"+portal.id) as Door
				door.set_meta("alternate_route",_has_bypass(row.plan,portal))
	for mesh: NavigationMesh in network.get_meta("tiles", []):
		var region := NavigationRegion3D.new()
		region.use_edge_connections = false
		region.navigation_mesh = mesh
		raid.add_child(region)
		raid.nav_regions.append(region)
	return not raid.nav_regions.is_empty()
