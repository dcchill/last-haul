extends RefCounted
## Main-thread queries against a raid's static tiled navmesh. A full Everglades
## scan visits over 60,000 polygons, even for two points in the same room.

const SNAP_RADIUS := 3.0
const PATH_MARGIN := 18.0

var terrain: DemTerrain
var search_polygons := 0
var _map := RID()
var _iteration := 0
var _regions: Array[RID] = []
var _bounds: Array[AABB] = []
var _near: Array[AABB] = []

func index_tiles(map: RID, tiles: Array) -> void:
	_map = map
	_iteration = NavigationServer3D.map_get_iteration_id(map)
	for tile: NavigationRegion3D in tiles:
		if tile.navigation_mesh.get_polygon_count() == 0:
			continue
		var box := tile.get_bounds()
		_regions.append(tile.get_rid())
		_bounds.append(box)
		_near.append(box.grow(SNAP_RADIUS))

func _current(map: RID) -> bool:
	return map == _map and _iteration > 0 and NavigationServer3D.map_get_iteration_id(map) == _iteration

func closest(map: RID, point: Vector3) -> Vector3:
	if terrain:
		return Vector3(point.x,terrain.height_at(point.x,point.z),point.z)
	if _current(map):
		# Include neighbours at seams. Outside these boxes no polygon can
		# beat a match within SNAP_RADIUS, even on a different floor.
		var best := Vector3.INF
		var d2 := SNAP_RADIUS * SNAP_RADIUS
		for i in _near.size():
			if not _near[i].has_point(point):
				continue
			var p := NavigationServer3D.region_get_closest_point(_regions[i], point)
			var distance := point.distance_squared_to(p)
			if distance < d2:
				best = p
				d2 = distance
		if best != Vector3.INF:
			return best
	return NavigationServer3D.map_get_closest_point(map, point)

func path(map: RID, start: Vector3, goal: Vector3) -> PackedVector3Array:
	if terrain:
		var result := PackedVector3Array()
		var count := clampi(ceili(start.distance_to(goal)/4),1,128)
		for i in range(1,count+1):
			var p := closest(map,start.lerp(goal,float(i)/count))
			if terrain.feature_at(p.x,p.z).y > .6 or terrain.slope_at(p.x,p.z) > .7:
				break
			result.append(p)
		return result
	return path_on_mesh(map, closest(map, start), closest(map, goal))

## Both endpoints have already been snapped. Include every tile intersecting
## the corridor, and retry unrestricted for partial paths and long detours.
func path_on_mesh(map: RID, start: Vector3, goal: Vector3) -> PackedVector3Array:
	if _current(map):
		# Allow proportionally more room for long trips around channels.
		var margin := maxf(PATH_MARGIN, 0.35 * start.distance_to(goal))
		var corridor := AABB(start, Vector3.ZERO).expand(goal).grow(margin)
		var included: Array[RID] = []
		for i in _bounds.size():
			if corridor.intersects(_bounds[i]):
				included.append(_regions[i])
		if not included.is_empty():
			var query := NavigationPathQueryParameters3D.new()
			query.map = map
			query.start_position = start
			query.target_position = goal
			query.included_regions = included
			query.metadata_flags = 0
			var result := NavigationPathQueryResult3D.new()
			NavigationServer3D.query_path(query, result)
			var points := result.path
			if not points.is_empty() and points[-1].distance_to(goal) < 0.05:
				# A route leaving the box must travel at least this far
				# (reflect one endpoint across the face it crosses).
				var length := 0.0
				for i in range(1, points.size()):
					length += points[i - 1].distance_to(points[i])
				if length * length < start.distance_squared_to(goal) + 4.0 * margin * margin:
					return points
	if search_polygons>0:
		var query := NavigationPathQueryParameters3D.new()
		query.map = map
		query.start_position = start
		query.target_position = goal
		query.metadata_flags = 0
		query.path_search_max_polygons = search_polygons
		var result := NavigationPathQueryResult3D.new()
		NavigationServer3D.query_path(query,result)
		return result.path
	return NavigationServer3D.map_get_path(map, start, goal, true)
