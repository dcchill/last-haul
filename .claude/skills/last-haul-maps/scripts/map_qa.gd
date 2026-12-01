extends Node
## Map QA: launches a real raid, checks the built map and optionally photographs it.
##   godot --headless --path . res://.claude/skills/last-haul-maps/scripts/map_qa.tscn -- --out <dir> [options]
##
##   --out <dir>          report.json, report.md and renders. Required, outside the repo.
##   --zone <id>          perimeter (default) or everglades
##   --area x0,z0,x1,z1   only report and photograph this world rectangle
##   --building <text>    only buildings whose scene path contains this text
##   --checks a,b         any of: nav, approaches, geometry, repetition (default: all)
##   --baseline <json>    an earlier report.json; its findings are listed as already known
##   --waivers <json>     {"finding key": "why it is intentional"}
##   --shots              photograph the scope (needs a window: drop --headless and add
##                        --position -4000,-4000)
##   --max-shots <n>      default 40
##   --view x,y,z,yaw,pitch   an extra camera position; may be repeated
##
## Exit code: 0 no new errors, 1 new errors, 2 the map could not be launched.

const Audit := preload("res://tools/maps/mesh_audit.gd")
const Layouts := preload("res://tests/test_layouts.gd")
const ALL_CHECKS := ["nav", "approaches", "geometry", "repetition"]
const LAUNCH_TIMEOUT_MS := 300000

var opt := {"out": "", "area": null, "building": "", "checks": ALL_CHECKS, "baseline": "", "waivers": "", "shots": false, "max_shots": 40, "views": [], "zone": "perimeter"}
var findings: Array = []
var stats := {}
var shots: Array = []
var raid: Raid
var nav: RID
## The built map's terrain nodes, found on first use.
var _terrains: Variant = null
## Snapshot of the map pieces, taken before a raid consumes them.
var buildings: Array = []   # {path, scene, pos, rooms: []}
var rooms: Array = []       # {path, building, recipe, xf, rect, pos}
var pieces: Array = []      # {path, kind, xf, solid, building, boxes: [[Transform3D, size]]}
var doors: Array = []       # {path, xf, width}

func _ready() -> void:
	if not _parse_args():
		get_tree().quit(2)
		return
	Profile.save_path = "user://qa_profile.json"
	Profile.new_profile()
	_snapshot()
	if not await _launch():
		_add("error", "launch", "raid", Vector3.ZERO, "the raid did not start")
		_write()
		get_tree().quit(2)
		return
	if "nav" in opt.checks:
		_check_nav()
	if "approaches" in opt.checks:
		_check_approaches()
	if "geometry" in opt.checks:
		await get_tree().physics_frame
		_check_floating()
		_check_clipping()
		_check_overlaps()
		_check_mesh_planes()
	if "repetition" in opt.checks:
		_check_repetition()
	if opt.shots:
		await _take_shots()
	var fresh := _write()
	Profile.delete_save()
	get_tree().quit(1 if fresh > 0 else 0)

func _parse_args() -> bool:
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		var k := a[i].trim_prefix("--")
		if k == "shots":
			opt.shots = true
			i += 1
			continue
		if i + 1 >= a.size():
			printerr("QA missing value for ", a[i])
			return false
		var v := a[i + 1]
		match k:
			"out", "building", "baseline", "waivers", "zone": opt[k] = v
			"max-shots": opt.max_shots = int(v)
			"checks":
				opt.checks = Array(v.split(","))
				for c in opt.checks:
					if not c in ALL_CHECKS:
						printerr("QA unknown check ", c)
						return false
			"area":
				var f := v.split_floats(",")
				if f.size() != 4:
					printerr("QA --area wants x0,z0,x1,z1")
					return false
				opt.area = Rect2(f[0], f[1], f[2] - f[0], f[3] - f[1]).abs()
			"view": opt.views.append(v.split_floats(","))
			_:
				printerr("QA unknown option ", a[i])
				return false
		i += 2
	if opt.out == "":
		printerr("QA --out <dir> is required")
		return false
	for f in [opt.baseline, opt.waivers]:
		if f != "" and not FileAccess.file_exists(f):
			printerr("QA no such file ", f)
			return false
	DirAccess.make_dir_recursive_absolute(opt.out)
	return true

# ------------------------------------------------------------------ setup

func _snapshot() -> void:
	var z := Raid.make_zone(opt.zone)
	add_child(z)
	for n in z.find_children("*", "Node3D", true, false):
		var path := String(z.get_path_to(n))
		if n is MapBuilding:
			buildings.append({"path": path, "scene": n.scene_file_path, "pos": n.global_position})
			continue
		if not n is MapPiece:
			continue
		var b: MapBuilding = (n as MapPiece).building()
		var bpath := String(z.get_path_to(b)) if b != null else ""
		if n is MapRoom:
			rooms.append({"path": path, "building": bpath, "recipe": n.recipe, "xf": n.global_transform, "rect": n.rect(), "pos": n.global_position})
		elif n is MapDoor:
			doors.append({"path": path, "building": bpath, "xf": n.global_transform, "width": n.width})
		elif n is MapFurniture or n is MapContainer or n is MapProp:
			var kind: String = n.kind
			if kind == "" or TreeModels.FAMILIES.has(kind):
				continue
			var solid: bool = n.solid if "solid" in n else true
			var e := Props.entry(kind)
			var boxes := []
			if solid:
				for c: Array in e.cols:
					var rot: Vector3 = c[2] if c.size() > 2 else Vector3.ZERO
					boxes.append([(n as Node3D).global_transform * Transform3D(Basis.from_euler(rot * (PI / 180.0)), c[0]), c[1]])
			pieces.append({"path": path, "kind": kind, "xf": n.global_transform, "solid": solid, "building": bpath, "aabb": e.mesh.get_aabb(), "boxes": boxes})
	z.free()

func _launch() -> bool:
	var cond := Raid.roll_conditions(1, [], opt.zone)
	cond.drain = opt.zone == "perimeter"
	cond.airboat = opt.zone == "everglades"
	cond.time = "day"
	cond.weather = "clear"
	raid = Raid.new()
	raid.headless_test = true
	raid.setup(cond)
	add_child(raid)
	var t0 := Time.get_ticks_msec()
	while not raid.started:
		if Time.get_ticks_msec() - t0 > LAUNCH_TIMEOUT_MS:
			return false
		await get_tree().process_frame
	nav = raid.get_world_3d().navigation_map
	var spawn := raid.zone.player_spawn.origin
	while NavigationServer3D.map_get_closest_point(nav, spawn).distance_to(spawn) > 2.0:
		if Time.get_ticks_msec() - t0 > LAUNCH_TIMEOUT_MS:
			return false
		await get_tree().physics_frame
	# Actors would block rays and wander into renders.
	for e in raid.infected:
		e.queue_free()
	raid.infected.clear()
	raid.player.set_physics_process(false)
	stats = {"nav_polygons": raid.nav_polygon_count(), "launch_s": (Time.get_ticks_msec() - t0) / 1000.0,
		"buildings": buildings.size(), "rooms": rooms.size(), "pieces": pieces.size(), "doors": doors.size()}
	if int(stats.nav_polygons) == 0:
		return false
	return true

func _in_scope(pos: Vector3, building := "") -> bool:
	if opt.area != null and not (opt.area as Rect2).has_point(Vector2(pos.x, pos.z)):
		return false
	if opt.building != "":
		for b in buildings:
			if b.path == building:
				return String(opt.building).to_lower() in (String(b.scene) + " " + b.path).to_lower()
		return false
	return true

func _add(sev: String, check: String, where: String, pos: Vector3, msg: String, subject := "") -> void:
	# The key leaves out measurements, so it stays the same while a value changes.
	var key := "%s|%s|%s" % [check, where, subject if subject != "" else msg]
	findings.append({"severity": sev, "check": check, "where": where, "pos": [snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(pos.z, 0.01)], "message": msg, "key": key})

# ------------------------------------------------------------------ navigation

func _snap(p: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(nav, p)

## True when `p` has walkable floor under it, within `flat` metres sideways.
func _walkable(p: Vector3, flat := 0.6, rise := 0.7) -> bool:
	var q := _snap(p)
	return Vector2(q.x - p.x, q.z - p.z).length() <= flat and absf(q.y - p.y) <= rise

## The default search gives up after a few thousand polygons, which on a large map
## makes far rooms look sealed off. Search the whole mesh.
func _path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var q := NavigationPathQueryParameters3D.new()
	q.map = nav
	q.start_position = _snap(a)
	q.target_position = _snap(b)
	q.path_search_max_polygons = 0
	var result := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, result)
	return result.path

func _reaches(a: Vector3, b: Vector3, tol := 1.0) -> bool:
	var p := _path(a, b)
	if p.is_empty():
		return false
	return p[p.size() - 1].distance_to(_snap(b)) <= tol

func _length(p: PackedVector3Array) -> float:
	var out := 0.0
	for i in range(1, p.size()):
		out += p[i - 1].distance_to(p[i])
	return out

func _room_points(r: Dictionary) -> Array:
	var out := []
	var rect: Rect2 = r.rect
	for u: float in [0.5, 0.25, 0.75]:
		for w: float in [0.5, 0.25, 0.75]:
			out.append((r.xf as Transform3D) * Vector3(rect.position.x + rect.size.x * u, 0.1, rect.position.y + rect.size.y * w))
	return out

func _check_nav() -> void:
	var z := raid.zone
	var start := z.player_spawn.origin
	for i in z.enemy_spawns.size():
		var s: Dictionary = z.enemy_spawns[i]
		var where := "spawn %s #%d" % [s.area, i]
		if not _in_scope(s.pos, _building_at(s.pos)):
			continue
		var at := "spawn %s at %.0v" % [s.area, s.pos]
		if not _walkable(s.pos):
			_add("error", "nav", at, s.pos, "infected spawn is not on the navmesh")
		elif not _reaches(start, s.pos):
			_add("error", "nav", at, s.pos, "infected spawn cannot be reached from the player spawn, so AI there is stranded")
		var from: Vector3 = s.pos
		for k in s.patrol.size():
			var p: Vector3 = s.patrol[k]
			if not _walkable(p) or not _reaches(from, p):
				_add("error", "nav", at, p, "patrol point %d of %s cannot be walked to" % [k, where], "patrol %d" % k)
			else:
				from = p
	for ins in z.insertions:
		for e in z.extractions:
			var goal: Vector3 = e.global_transform * e.zone_offset if "zone_offset" in e else e.global_position
			if _in_scope(ins.pos) or _in_scope(goal):
				if not _reaches(ins.pos, goal, 3.0):
					_add("error", "nav", "insertion " + String(ins.id), ins.pos, "cannot walk to extraction " + String(e.extract_id))
	for r in rooms:
		if not _in_scope(r.pos, r.building):
			continue
		var ok := false
		var floor_found := false
		for p: Vector3 in _room_points(r):
			if _walkable(p, 0.5, 0.5):
				floor_found = true
				if _reaches(start, p):
					ok = true
					break
		if not floor_found:
			_add("error", "nav", r.path, r.pos, "no walkable floor in the %s room" % r.recipe)
		elif not ok:
			_add("error", "nav", r.path, r.pos, "the %s room cannot be reached from the player spawn" % r.recipe)
	for c: LootContainer in z.containers:
		var mi := c.get_parent().get_child(0) as MeshInstance3D
		if mi == null:
			continue
		var box: AABB = mi.global_transform * mi.mesh.get_aabb()
		var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
		if not _in_scope(foot, _building_at(foot)):
			continue
		var p := _snap(foot)
		if p.distance_to(p.clamp(box.position, box.end)) > Layouts.REACH:
			_add("error", "nav", "container %s at %.0v" % [c.label, foot], foot, "loot is out of reach of walkable floor")

func _room_of(p: Vector3) -> Dictionary:
	for r in rooms:
		var local: Vector3 = (r.xf as Transform3D).affine_inverse() * p
		if local.y > -0.3 and local.y < 2.6 and (r.rect as Rect2).has_point(Vector2(local.x, local.z)):
			return r
	return {}

func _building_at(p: Vector3) -> String:
	var r := _room_of(p)
	return r.get("building", "")

# ------------------------------------------------------------------ approaches

## Joins consecutive open samples of a closed loop into runs and counts the ways in.
## A very wide opening counts once per `wide` metres.
func _count_ways(open: Array, step: float, join: float, wide: float) -> int:
	var n := open.size()
	var first := open.find(false)
	if first < 0:
		return maxi(1, int(n * step / wide))
	var runs := []
	var length := 0.0
	var gap := INF
	for i in range(1, n + 1):
		if open[(first + i) % n]:
			if gap > join and length > 0.0:
				runs.append(length)
				length = 0.0
			length += step
			gap = 0.0
		else:
			gap += step
	if length > 0.0:
		runs.append(length)
	var out := 0
	for l: float in runs:
		out += maxi(1, int(l / wide))
	return out

func _room_ways(r: Dictionary) -> int:
	var rect: Rect2 = r.rect
	var xf: Transform3D = r.xf
	var c := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var normals := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
	var open := []
	var step := 0.2
	for side in 4:
		var a: Vector2 = c[side]
		var b: Vector2 = c[(side + 1) % 4]
		for i in maxi(1, int(a.distance_to(b) / step)):
			var at := a.move_toward(b, (i + 0.5) * step)
			var inner: Vector2 = at - normals[side] * 0.5
			var outer: Vector2 = at + normals[side] * 0.5
			var pi_ := xf * Vector3(inner.x, 0.1, inner.y)
			var po := xf * Vector3(outer.x, 0.1, outer.y)
			var through := _walkable(pi_, 0.2, 0.4) and _walkable(po, 0.2, 0.4)
			if through:
				var p := _path(pi_, po)
				through = not p.is_empty() and p[p.size() - 1].distance_to(_snap(po)) < 0.1 and _length(p) < 1.8
			open.append(through)
	return _count_ways(open, step, 0.4, 4.0)

func _ring_ways(centre: Vector3, radius: float) -> int:
	var open := []
	var n := int(TAU * radius / 0.75)
	var step := TAU * radius / n
	for i in n:
		var a := TAU * i / n
		var p := centre + Vector3(cos(a), 0.0, sin(a)) * radius
		# A fight on open ground follows the lie of the land.
		if absf(centre.y - _ground_height(centre)) < 0.4:
			p.y = _ground_height(p)
		var ok := _walkable(p, 0.4, 1.0)
		if ok:
			var path := _path(p, centre)
			ok = not path.is_empty() and path[path.size() - 1].distance_to(_snap(centre)) < 1.0 and _length(path) <= radius * 1.35
		open.append(ok)
	return _count_ways(open, step, 1.5, 9.0)

## Height of the map's terrain under `p`, or zero where it has none.
func _ground_height(p: Vector3) -> float:
	if _terrains == null:
		_terrains = raid.zone.find_children("*", "Node3D", true, false).filter(func(n): return n is MapRiverTerrain)
	for terrain: MapRiverTerrain in _terrains:
		var local := terrain.global_transform.affine_inverse() * p
		return terrain.height_at(Vector2(local.x, local.z))
	return 0.0

## A combat space is a room, or open ground, with an infected spawn in it.
func _check_approaches() -> void:
	var done := {}
	var checked := 0
	for s in raid.zone.enemy_spawns:
		var r := _room_of(s.pos)
		if not _in_scope(s.pos, r.get("building", "")):
			continue
		var id: String = r.path if not r.is_empty() else "open ground at %d,%d" % [roundi(s.pos.x / 10.0) * 10, roundi(s.pos.z / 10.0) * 10]
		if done.has(id):
			continue
		done[id] = true
		checked += 1
		var ways := _room_ways(r) if not r.is_empty() else _ring_ways(s.pos, 12.0)
		if ways < 2:
			var what: String = "%s room" % r.recipe if not r.is_empty() else "open-ground fight"
			_add("error", "approaches", id, s.pos, "%s has %d approach(es), needs at least 2" % [what, ways], "one approach")
	stats.combat_spaces = checked

# ------------------------------------------------------------------ geometry

func _mounted(p: Dictionary) -> bool:
	var box: AABB = p.aabb
	if box.position.y > 0.2 or String(p.kind).begins_with("light_"):
		return true
	var d := PropRegistry.def(String(p.kind).get_slice("#", 0))
	return not d.is_empty() and d.placement.surface != "floor"

## True when the terrain surface is just above `base`, looking past everything else.
func _ground_over(base: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(base + Vector3.UP * 0.5, base + Vector3.DOWN * 0.02, 1)
	for i in 8:
		var top := raid.get_world_3d().direct_space_state.intersect_ray(query)
		if top.is_empty():
			return false
		if (top.collider as Node).is_in_group(MapRiverTerrain.GROUND_GROUP):
			return true
		var skip := query.exclude
		skip.append(top.rid)
		query.exclude = skip
	return false

func _check_floating() -> void:
	var space := raid.get_world_3d().direct_space_state
	for p in pieces:
		var xf: Transform3D = p.xf
		if not _in_scope(xf.origin, p.building) or _mounted(p):
			continue
		var local: AABB = p.aabb
		var world: AABB = xf * local
		var c := local.get_center()
		var hit := false
		# A base dipping into the ground is supported, but a ray starting inside it sees nothing.
		var under := PhysicsPointQueryParameters3D.new()
		under.position = Vector3(xf.origin.x, world.position.y - 0.02, xf.origin.z)
		under.collision_mask = 1
		hit = not space.intersect_point(under, 1).is_empty()
		# Terrain is only a surface, so look for it just above a base that is sunk into it.
		if not hit:
			hit = _ground_over(Vector3(xf.origin.x, world.position.y, xf.origin.z))
		for off: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			var at := xf * Vector3(c.x + off.x * local.size.x * 0.35, local.position.y, c.z + off.y * local.size.z * 0.35)
			at.y = world.position.y
			var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.05, at + Vector3.DOWN * 0.12, 1)
			q.hit_from_inside = false
			if not space.intersect_ray(q).is_empty():
				hit = true
				break
		if not hit:
			var down := PhysicsRayQueryParameters3D.create(Vector3(xf.origin.x, world.position.y, xf.origin.z), Vector3(xf.origin.x, world.position.y - 30.0, xf.origin.z), 1)
			down.hit_from_inside = false
			var below := space.intersect_ray(down)
			var gap: String = "%.2f m above the nearest surface" % (world.position.y - below.position.y) if not below.is_empty() else "nothing under it"
			_add("error", "floating", p.path, xf.origin, "%s has no support: %s" % [p.kind, gap], "floating " + p.kind)

## Solid props that poke into a building's walls, floors or stairs.
func _check_clipping() -> void:
	var space := raid.get_world_3d().direct_space_state
	for p in pieces:
		if not _in_scope((p.xf as Transform3D).origin, p.building):
			continue
		for box: Array in p.boxes:
			# Touching is normal, so test a box pulled in by a few centimetres.
			var size: Vector3 = (box[1] as Vector3) - Vector3(0.08, 0.12, 0.08)
			if size.x <= 0.02 or size.y <= 0.02 or size.z <= 0.02:
				continue
			var shape := BoxShape3D.new()
			shape.size = size
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = shape
			q.transform = (box[0] as Transform3D).orthonormalized()
			q.collision_mask = 1
			var walls := space.intersect_shape(q, 24).filter(func(h):
				var n: Node = h.collider
				return n.get_parent() is MapBuilding and not String(n.name).begins_with("Furn_"))
			if not walls.is_empty():
				_add("error", "clipping", p.path, (p.xf as Transform3D).origin, "%s cuts into %s of %s" % [p.kind, walls[0].collider.name, walls[0].collider.get_parent().name], "clips architecture " + p.kind)
				break

## Separating-axis test between two oriented boxes, [Transform3D, size], pulled in by `slack`.
func _boxes_hit(a: Array, b: Array, slack: float) -> bool:
	var ta: Transform3D = a[0]
	var tb: Transform3D = b[0]
	var axes := [ta.basis.x, ta.basis.y, ta.basis.z, tb.basis.x, tb.basis.y, tb.basis.z]
	for i in 3:
		for j in 3:
			axes.append((axes[i] as Vector3).cross(axes[3 + j]))
	var gap := tb.origin - ta.origin
	for axis: Vector3 in axes:
		if axis.length_squared() < 1e-6:
			continue
		var n := axis.normalized()
		var reach := 0.0
		for pair in [a, b]:
			var t: Transform3D = pair[0]
			var h: Vector3 = ((pair[1] as Vector3) * 0.5 - Vector3.ONE * slack).max(Vector3.ONE * 0.005)
			reach += absf(t.basis.x.dot(n)) * h.x + absf(t.basis.y.dot(n)) * h.y + absf(t.basis.z.dot(n)) * h.z
		if absf(gap.dot(n)) >= reach:
			return false
	return true

func _check_overlaps() -> void:
	var grid := {}
	var cell := func(v: Vector3) -> Vector2i: return Vector2i(floori(v.x / 4.0), floori(v.z / 4.0))
	for i in pieces.size():
		var p: Dictionary = pieces[i]
		var o: Vector3 = (p.xf as Transform3D).origin
		var k: Vector2i = cell.call(o)
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				for j: int in grid.get(k + Vector2i(dx, dz), []):
					var other: Dictionary = pieces[j]
					if not _in_scope(o, p.building):
						continue
					var xa: Transform3D = p.xf
					var xb: Transform3D = other.xf
					# Two copies in one place always flicker, solid or not.
					if p.kind == other.kind and xa.origin.distance_to(xb.origin) < 0.03 and xa.basis.x.distance_to(xb.basis.x) < 0.05:
						_add("error", "z-fighting", p.path, o, "%s is duplicated at the same spot as %s" % [p.kind, other.path], "duplicate " + other.path)
						continue
					if p.kind in Layouts.MAY_OVERLAP or other.kind in Layouts.MAY_OVERLAP:
						continue
					var hit := false
					for a: Array in p.boxes:
						for b: Array in other.boxes:
							hit = hit or _boxes_hit(a, b, 0.05)
					if hit:
						_add("warn", "clipping", p.path, o, "%s overlaps %s (%s)" % [p.kind, other.kind, other.path], "overlaps " + other.path)
		if not grid.has(k):
			grid[k] = []
		grid[k].append(i)
	for d in doors:
		var dxf: Transform3D = d.xf
		if not _in_scope(dxf.origin, d.building):
			continue
		var space := [dxf * Transform3D(Basis.IDENTITY, Vector3(float(d.width) * 0.5, 1.1, 0)), Vector3(float(d.width) - 0.1, 1.6, 1.2)]
		for p in pieces:
			if (p.xf as Transform3D).origin.distance_to(dxf.origin) > 8.0:
				continue
			for a: Array in p.boxes:
				if _boxes_hit(space, a, 0.02):
					_add("error", "layout", d.path, dxf.origin, "%s blocks this doorway (%s)" % [p.kind, p.path], "blocked by " + p.path)
					break

func _check_mesh_planes() -> void:
	for g: Array in Audit.groups():
		var m := Audit.new()
		m.load_group(g)
		var name_ := String(g[0]).get_file() if not g.is_empty() else ""
		var origin := Vector3.ZERO
		var path := ""
		for b in buildings:
			if name_.trim_suffix("_mesh.res").ends_with(String(b.scene).get_file().get_basename()):
				origin = b.pos
				path = b.path
		# Mesh files are shared between instances, so only a building filter can narrow them.
		if opt.building != "" and not _in_scope(origin, path):
			continue
		for pair: Dictionary in m.pairs(0.05):
			_add("error", "z-fighting", name_, pair.at, "%s and %s share a plane (position is local to the mesh)" % [pair.a.mat, pair.b.mat], "%s/%s %.1v" % [pair.a.mat, pair.b.mat, pair.at])

# ------------------------------------------------------------------ repetition

func _signature(r: Dictionary) -> String:
	var inv := (r.xf as Transform3D).affine_inverse()
	var out := []
	for p in pieces:
		if p.building != r.building or String(p.kind).begins_with("light_"):
			continue
		var at: Vector3 = inv * (p.xf as Transform3D).origin
		if at.y > -0.2 and at.y < 2.6 and (r.rect as Rect2).has_point(Vector2(at.x, at.z)):
			out.append("%s@%d,%d" % [p.kind, roundi(at.x * 2.0), roundi(at.z * 2.0)])
	out.sort()
	return ";".join(PackedStringArray(out))

func _check_repetition() -> void:
	var copies := {}
	for b in buildings:
		if not _in_scope(b.pos, b.path):
			continue
		if b.scene != "":
			if not copies.has(b.scene):
				copies[b.scene] = []
			copies[b.scene].append(b)
		var own := rooms.filter(func(r): return r.building == b.path and not r.recipe in ["", "hall"])
		if own.size() >= 6:
			var sizes := {}
			for r in own:
				var s: Vector2 = (r.rect as Rect2).size
				var k := "%.1f x %.1f" % [snappedf(minf(s.x, s.y), 0.5), snappedf(maxf(s.x, s.y), 0.5)]
				sizes[k] = int(sizes.get(k, 0)) + 1
			var top := ""
			for k in sizes:
				if top == "" or sizes[k] > sizes[top]:
					top = k
			var share := float(sizes[top]) / own.size()
			if share >= 0.6 or float(sizes.size()) / own.size() <= 0.25:
				_add("warn", "repetition", b.path, b.pos, "reads as a room grid: %d rooms in %d sizes, %d%% are %s m" % [own.size(), sizes.size(), roundi(share * 100.0), top], "room grid")
		var dressed := {}
		for r in own:
			var sig := _signature(r)
			if sig.count(";") >= 2:
				if not dressed.has(sig):
					dressed[sig] = []
				dressed[sig].append(r)
		for sig in dressed:
			if dressed[sig].size() >= 3:
				var r: Dictionary = dressed[sig][0]
				_add("warn", "repetition", b.path, r.pos, "%d %s rooms are dressed identically" % [dressed[sig].size(), r.recipe], "identical " + String(r.path))
	for scene in copies:
		var list: Array = copies[scene]
		for i in list.size():
			var near := list.slice(i + 1).filter(func(o): return o.pos.distance_to(list[i].pos) < 40.0)
			if not near.is_empty():
				_add("warn", "repetition", list[i].path, list[i].pos, "the same building (%s) stands again within 40 m at %s" % [String(scene).get_file(), near[0].path], "twin " + String(near[0].path))

# ------------------------------------------------------------------ renders

## [name, position, yaw degrees, pitch degrees, flashlight]
func _plan_shots() -> Array:
	var out := []
	for i in opt.views.size():
		var v: PackedFloat64Array = opt.views[i]
		if v.size() == 5:
			out.append(["view%d" % i, Vector3(v[0], v[1], v[2]), v[3], v[4], false])
	var look := func(from: Vector3, to: Vector3) -> float: return rad_to_deg(atan2(-(to.x - from.x), -(to.z - from.z)))
	# Places that failed a check come first, so a short run still shows them.
	var seen := {}
	for f in findings:
		if f.check in ["floating", "clipping", "layout", "approaches"] and not f.get("known", false):
			var at := Vector3(f.pos[0], f.pos[1], f.pos[2])
			var cell := Vector3i((at / 3.0).round())
			if seen.has(cell) or seen.size() >= int(opt.max_shots) / 3:
				continue
			seen[cell] = true
			var from := _snap(at + Vector3(2.2, 0.0, 2.2))
			out.append(["issue%02d_%s" % [seen.size(), f.check], from + Vector3.UP * 0.2, look.call(from, at), -18.0, true])
	if opt.area == null and opt.building == "":
		return out
	var kinds := {}
	for r in rooms:
		if not _in_scope(r.pos, r.building) or kinds.has(r.building + r.recipe):
			continue
		kinds[r.building + r.recipe] = true
		var rect: Rect2 = r.rect
		var xf: Transform3D = r.xf
		var corner := _snap(xf * Vector3(rect.position.x + 0.5, 0.1, rect.position.y + 0.5))
		var target := xf * Vector3(rect.end.x - rect.size.x * 0.25, 0.1, rect.end.y - rect.size.y * 0.25)
		var id := "room%02d_%s" % [kinds.size(), r.recipe]
		out.append([id, corner + Vector3.UP * 0.2, look.call(corner, target), -12.0, false])
		out.append([id + "_flashlight", corner + Vector3.UP * 0.2, look.call(corner, target), -12.0, true])
	var n := 0
	for b in buildings:
		if not _in_scope(b.pos, b.path):
			continue
		var found: Array = raid.zone.map_data.buildings.filter(func(m): return (m.rect as Rect2).grow(2.0).has_point(Vector2(b.pos.x, b.pos.z)))
		var rect: Rect2 = found[0].rect if not found.is_empty() else Rect2(b.pos.x - 8.0, b.pos.z - 8.0, 16, 16)
		var mid := Vector3(rect.get_center().x, b.pos.y, rect.get_center().y)
		n += 1
		for side in [["south", Vector3(0, 0, 1)], ["east", Vector3(1, 0, 0)], ["north", Vector3(0, 0, -1)], ["west", Vector3(-1, 0, 0)]]:
			var dir: Vector3 = side[1]
			var from := _snap(mid + dir * (absf(Vector2(rect.size.x, rect.size.y).dot(Vector2(dir.x, dir.z))) * 0.5 + 9.0))
			out.append(["ext%02d_%s" % [n, side[0]], from + Vector3.UP * 0.2, look.call(from, mid), 4.0, false])
	return out

func _take_shots() -> void:
	if DisplayServer.get_name() == "headless":
		_add("error", "launch", "renders", Vector3.ZERO, "--shots needs a window: run without --headless")
		return
	var plan := _plan_shots()
	if plan.size() > int(opt.max_shots):
		print("QA %d views planned, %d left out by --max-shots" % [plan.size(), plan.size() - int(opt.max_shots)])
		plan = plan.slice(0, int(opt.max_shots))
	var player := raid.player
	for c in player.camera.get_children():
		if c is Node3D and not c is Light3D:
			c.visible = false
	for s: Array in plan:
		player.global_position = s[1]
		player.rotation.y = deg_to_rad(s[2])
		player._yaw = deg_to_rad(s[2])
		player.head.rotation.x = deg_to_rad(s[3])
		player.flashlight.visible = s[4]
		if raid.zone.get("grade") != null:
			raid.zone.grade.snap()
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var file: String = String(opt.out).path_join(s[0] + ".png")
		get_viewport().get_texture().get_image().save_png(file)
		shots.append({"file": file, "pos": [s[1].x, s[1].y, s[1].z], "yaw": s[2], "pitch": s[3], "flashlight": s[4]})

# ------------------------------------------------------------------ report

func _read_json(path: String):
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if path != "" else null

## Writes the report and returns the number of errors that are new and not waived.
func _write() -> int:
	var known := {}
	var base = _read_json(opt.baseline)
	if base is Dictionary:
		for f in base.findings:
			known[f.key] = int(known.get(f.key, 0)) + 1
	var waivers = _read_json(opt.waivers)
	var count := {"error": 0, "warn": 0, "known": 0, "waived": 0}
	var fresh := []
	for f in findings:
		if waivers is Dictionary and String(waivers.get(f.key, "")) != "":
			f.waived = waivers[f.key]
			count.waived += 1
		elif int(known.get(f.key, 0)) > 0:
			known[f.key] -= 1
			f.known = true
			count.known += 1
		else:
			count[f.severity] += 1
			fresh.append(f)
	var report := {"stats": stats, "counts": count, "checks": opt.checks, "findings": findings, "shots": shots}
	var out := FileAccess.open(String(opt.out).path_join("report.json"), FileAccess.WRITE)
	out.store_string(JSON.stringify(report, "\t"))
	out.close()
	var md := PackedStringArray(["# Map QA", "", "Checks: " + ", ".join(PackedStringArray(opt.checks)), "Stats: " + JSON.stringify(stats),
		"New errors %d, new warnings %d, already in baseline %d, waived %d." % [count.error, count.warn, count.known, count.waived], ""])
	fresh.sort_custom(func(a, b): return [a.severity, a.check, a.where] < [b.severity, b.check, b.where])
	for f in fresh:
		md.append("- **%s** %s: `%s` at %s: %s  \n  key: `%s`" % [f.severity, f.check, f.where, str(f.pos), f.message, f.key])
	var out_md := FileAccess.open(String(opt.out).path_join("report.md"), FileAccess.WRITE)
	out_md.store_string("\n".join(md) + "\n")
	out_md.close()
	var by_check := {}
	for f in fresh:
		var k := "%s %s" % [f.severity, f.check]
		by_check[k] = int(by_check.get(k, 0)) + 1
	print("QA stats ", stats)
	print("QA new by check ", by_check)
	print("QA new errors %d, new warnings %d, baseline %d, waived %d, renders %d -> %s" % [count.error, count.warn, count.known, count.waived, shots.size(), String(opt.out).path_join("report.md")])
	return count.error
