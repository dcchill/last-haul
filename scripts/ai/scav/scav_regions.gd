class_name ScavRegions
extends RefCounted
## Builds the native region graph for a zone: the places abstract scavs travel between, rest
## in, loot and fight over while no body exists. The graph is authored where a map override
## names regions, and generated everywhere else:
##   1. authored regions from data/scav_ai/maps/<zone>.tres,
##   2. the zone's own map data: buildings, points of interest and named areas,
##   3. a grid of navmesh points so open ground between them is covered,
##   4. every scav spawn and insertion point, so nobody starts outside the graph.
## Each region is placed on the navmesh, marked indoor when it is roofed, and linked to its
## nearest neighbours by real navmesh paths, so abstract travel follows walkable routes and
## a body activated mid-route stands somewhere it could have walked to.

const BUILDING_MIN_M := 3.0
const BUILDING_PAD_M := 4.0
const POI_RADIUS_M := 18.0
const AREA_MAX_RADIUS_M := 55.0
## A navmesh point this far from the cell centre does not represent the cell.
const CELL_SNAP_FRACTION := 0.45
## A generated region this close to an existing one (in radii) adds nothing.
const COVER_FRACTION := 0.8
## A path longer than this many times the straight distance is a detour, not a link.
const DETOUR_LIMIT := 2.6

var raid: Raid
var cfg: ScavAIConfig
var regions: Array[Dictionary] = []
var links: Array = []
var issues: PackedStringArray = PackedStringArray()
var build_ms := 0
var _map: RID
var _space: PhysicsDirectSpaceState3D

## Builds the graph into `sim` and returns this builder with what it made.
static func build(sim: RefCounted, raid_: Raid, cfg_: ScavAIConfig, spawn_points: Array) -> ScavRegions:
	var b := ScavRegions.new()
	b.raid = raid_
	b.cfg = cfg_
	var t0 := Time.get_ticks_msec()
	b._map = raid_.get_world_3d().navigation_map
	b._space = raid_.get_world_3d().direct_space_state
	if raid_.zone is ZoneWoodlands:
		b._road_graph(sim)
		b.issues = sim.finish_regions()
		b.build_ms = Time.get_ticks_msec() - t0
		return b
	b._authored()
	b._from_map_data()
	b._grid()
	b._cover_points(spawn_points, "spawn", "outdoor", false)
	b._insertions()
	b._mark_indoor()
	for r in b.regions:
		r["id"] = int(sim.add_region(r))
	b._link(sim)
	b.issues = sim.finish_regions()
	b.build_ms = Time.get_ticks_msec() - t0
	return b

# ------------------------------------------------------------------ sources

# The valley streams collision, so derive connected links from the same
# graded splines used to render it. Keep junction identities shared.
func _road_graph(sim: RefCounted) -> void:
	var nodes := {}
	for road in RoadNetwork.load_default().roads:
		var previous := -1
		var segment := PackedVector3Array()
		var length := 0.0
		for j in road.pts.size():
			var p: Vector3 = road.pts[j]
			if not raid.zone.bounds.grow(-10).has_point(Vector2(p.x,p.z)):
				previous = -1
				segment.clear()
				length = 0
				continue
			if not segment.is_empty():
				length += segment[-1].distance_to(p)
			segment.append(p)
			if previous >= 0 and length < 85 and j < road.pts.size()-1:
				continue
			var key := Vector3i(p.round())
			if not nodes.has(key):
				var r := {"name":"road_%d" % regions.size(),"center":p,"radius":20.0,"kind":"trail","indoor":false,"shelter":false,"insertion":false,"authored":true,"danger":0.0}
				r.id = int(sim.add_region(r))
				regions.append(r)
				nodes[key] = r.id
			var id: int = nodes[key]
			if previous >= 0 and previous != id and sim.add_link(previous,id,segment) >= 0:
				links.append([previous,id,length])
			previous = id
			segment = PackedVector3Array([p])
			length = 0

func _authored() -> void:
	for d in cfg.regions:
		var r := {
			"name": String(d.get("name", "authored_%d" % regions.size())),
			"center": d.get("center", Vector3.ZERO),
			"radius": float(d.get("radius", 25.0)),
			"kind": String(d.get("kind", "outdoor")),
			"indoor": bool(d.get("indoor", false)),
			"shelter": bool(d.get("shelter", false)),
			"insertion": bool(d.get("insertion", false)),
			"danger": float(d.get("danger", 0.0)),
			"authored": true,
		}
		var on := _on_nav(r.center)
		if on == Vector3.INF:
			issues.append("authored region %s is off the navmesh" % r.name)
			continue
		r.center = on
		r["fixed_indoor"] = d.has("indoor")
		regions.append(r)

func _from_map_data() -> void:
	var md: Dictionary = raid.zone.map_data
	for b in md.get("buildings", []):
		var rect: Rect2 = b.get("rect", Rect2())
		if minf(rect.size.x, rect.size.y) < BUILDING_MIN_M:
			continue # wall strips drawn on the map
		var c := rect.get_center()
		var radius := clampf(maxf(rect.size.x, rect.size.y) * 0.5 + BUILDING_PAD_M, 8.0, 45.0)
		_add_generated("bld:" + String(b.get("name", "")), Vector3(c.x, 0, c.y), radius, "building", rect.size.x * rect.size.y >= 30.0)
	for p in md.get("pois", []):
		var pos: Vector2 = p.get("pos", Vector2.ZERO)
		_add_generated("poi:" + String(p.get("name", "")), Vector3(pos.x, 0, pos.y), POI_RADIUS_M, "poi", false)
	for a in md.get("areas", []):
		var rect: Rect2 = a.get("rect", Rect2())
		var c := rect.get_center()
		_add_generated("area:" + String(a.get("name", "")), Vector3(c.x, 0, c.y), clampf(maxf(rect.size.x, rect.size.y) * 0.5, 15.0, AREA_MAX_RADIUS_M), "outdoor", false)

func _grid() -> void:
	var cell := cfg.region_cell_m
	if cell <= 0.0:
		return
	var b: Rect2 = raid.zone.bounds
	var nx := int(ceil(b.size.x / cell))
	var nz := int(ceil(b.size.y / cell))
	for ix in nx:
		for iz in nz:
			var c := Vector3(b.position.x + (ix + 0.5) * cell, 0, b.position.y + (iz + 0.5) * cell)
			var on := _on_nav(_ground(c))
			if on == Vector3.INF or Vector2(on.x - c.x, on.z - c.z).length() > cell * CELL_SNAP_FRACTION:
				continue
			if _covered(on):
				continue
			regions.append({"name": "cell:%d,%d" % [ix, iz], "center": on, "radius": cell * 0.55, "kind": "outdoor", "indoor": false, "shelter": false, "insertion": false, "danger": 0.0, "authored": false})

## Spawns or other points that no region covers get a small region of their own.
func _cover_points(points: Array, prefix: String, kind: String, insertion: bool) -> void:
	var i := 0
	for p in points:
		var pos: Vector3 = p
		var on := _on_nav(pos)
		if on == Vector3.INF:
			continue
		var near := _nearest(on)
		if near >= 0 and regions[near].center.distance_to(on) <= float(regions[near].radius):
			if insertion:
				regions[near].insertion = true
			continue
		regions.append({"name": "%s:%d" % [prefix, i], "center": on, "radius": 14.0, "kind": kind, "indoor": false, "shelter": false, "insertion": insertion, "danger": 0.0, "authored": false})
		i += 1

func _insertions() -> void:
	var pts: Array = []
	for ins in raid.zone.insertions:
		pts.append(ins.get("pos", Vector3.ZERO))
	_cover_points(pts, "insertion", "trail", true)

func _add_generated(name_: String, approx: Vector3, radius: float, kind: String, shelter: bool) -> void:
	var on := _on_nav(_ground(approx))
	if on == Vector3.INF or Vector2(on.x - approx.x, on.z - approx.z).length() > radius:
		return
	for r in regions:
		if r.name == name_:
			name_ += "#%d" % regions.size()
			break
	regions.append({"name": name_, "center": on, "radius": radius, "kind": kind, "indoor": false, "shelter": shelter, "insertion": false, "danger": 0.0, "authored": false})

# ------------------------------------------------------------------ properties

## Roofed regions are indoor: four of five upward rays around the centre hit something.
func _mark_indoor() -> void:
	for r in regions:
		if r.get("fixed_indoor", false):
			continue
		var c: Vector3 = r.center + Vector3.UP * 1.2
		var hits := 0
		for o in [Vector3.ZERO, Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]:
			var q := PhysicsRayQueryParameters3D.create(c + o, c + o + Vector3.UP * 25.0, 1)
			if not _space.intersect_ray(q).is_empty():
				hits += 1
		r.indoor = hits >= 4
		if r.indoor and r.kind == "building":
			r.shelter = true
		elif not r.indoor and r.kind == "building":
			r.shelter = false

func _link(sim: RefCounted) -> void:
	var done := {}
	for i in regions.size():
		var a: Dictionary = regions[i]
		var near: Array = []
		for j in regions.size():
			if j == i:
				continue
			var d: float = a.center.distance_to(regions[j].center)
			if d <= maxf(cfg.link_range_m, float(a.radius) + float(regions[j].radius) + 15.0):
				near.append([d, j])
		near.sort_custom(func(x, y): return x[0] < y[0])
		for k in mini(near.size(), cfg.link_neighbours):
			var j: int = near[k][1]
			var key := "%d-%d" % [mini(i, j), maxi(i, j)]
			if done.has(key):
				continue
			done[key] = true
			var b: Dictionary = regions[j]
			var path := NavigationServer3D.map_get_path(_map, a.center, b.center, true)
			if path.size() < 2 or path[path.size() - 1].distance_to(b.center) > 3.0:
				continue
			var length := 0.0
			for p in range(1, path.size()):
				length += path[p - 1].distance_to(path[p])
			if length > DETOUR_LIMIT * a.center.distance_to(b.center) + 20.0:
				continue
			if int(sim.add_link(int(a.id), int(b.id), path)) >= 0:
				links.append([int(a.id), int(b.id), length])

# ------------------------------------------------------------------ helpers

func _on_nav(p: Vector3) -> Vector3:
	var q := NavigationServer3D.map_get_closest_point(_map, p)
	if q == Vector3.ZERO and p.distance_to(Vector3.ZERO) > 5.0:
		return Vector3.INF # an empty map answers the origin
	if Vector2(q.x - p.x, q.z - p.z).length() > 40.0 or absf(q.y - p.y) > 12.0:
		return Vector3.INF
	return q

## The lowest walkable surface under a map point: through roofs, down to the ground.
func _ground(p: Vector3) -> Vector3:
	var from := Vector3(p.x, 120.0, p.z)
	var best := Vector3(p.x, 0.0, p.z)
	for i in 6:
		var q := PhysicsRayQueryParameters3D.create(from, Vector3(p.x, -60.0, p.z), 1)
		var hit := _space.intersect_ray(q)
		if hit.is_empty():
			break
		best = hit.position
		from = best - Vector3.UP * 0.3
	return best

func _covered(p: Vector3) -> bool:
	for r in regions:
		if r.center.distance_to(p) < float(r.radius) * COVER_FRACTION + cfg.region_cell_m * 0.3:
			return true
	return false

func _nearest(p: Vector3) -> int:
	var best := -1
	var best_d := INF
	for i in regions.size():
		var d: float = regions[i].center.distance_to(p)
		if d < best_d:
			best_d = d
			best = i
	return best
