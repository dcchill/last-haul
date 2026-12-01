extends Node
## Checks the built Shipping Terminal ground against layout.gd, in a real raid:
##   godot --headless --path . res://tools/maps/terminal/check.tscn [-- --quick]
## --quick skips the checks that run the real player in real time (about 5 minutes).
## QA has nothing to look at until the map has spawns, rooms and props, so this covers
## the ground itself and the barriers. Exit code 0 when everything passes.

const L := preload("res://tools/maps/terminal/layout.gd")
const SPACING := 3.0

var raid: Raid
var failures := 0
var checks := 0

func _ready() -> void:
	Profile.save_path = "user://terminal_check_profile.json"
	Profile.new_profile()
	var cond := Raid.roll_conditions(1, [], "terminal")
	cond.time = "day"
	cond.weather = "clear"
	raid = Raid.new()
	raid.headless_test = true
	raid.setup(cond)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	var map := raid.get_world_3d().navigation_map
	var spawn := raid.zone.player_spawn.origin
	while NavigationServer3D.map_get_closest_point(map, spawn).distance_to(spawn) > 2.0:
		await get_tree().physics_frame
	_check(raid.zone is ZoneTerminal, "the terminal loaded")
	_check(ZoneTerminal.BOUNDS.is_equal_approx(L.rect(L.BOUNDS)), "ZoneTerminal.BOUNDS matches layout.gd")
	_check_ground()
	_check_roads()
	_check_navigation(map)
	_check_quay_unclimbable()
	var quick := "--quick" in OS.get_cmdline_user_args()
	if not quick:
		await _check_swimming_out()
	_check_barrier_height()
	_check_climbing_barriers()
	_check_outer_wall()
	await _check_walls_hold(quick)
	_check_boats()
	if not quick:
		await _check_round_the_ends()
		await _check_deck_leaks()
	print("TERMINAL CHECK: %d checks, %d failures" % [checks, failures])
	Profile.delete_save()
	get_tree().quit(1 if failures > 0 else 0)

func _check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", text)

# ------------------------------------------------------------------ helpers

## The coastline in world (x, z).
func _coast() -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in L.coast():
		out.append(L.w(p))
	return out

func _coast_distance(p: Vector2) -> float:
	var coast := _coast()
	var best := INF
	for i in coast.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, coast[i], coast[i + 1])))
	return best

## True south of the coastline.
func _at_sea(p: Vector2) -> bool:
	var coast := _coast()
	for i in coast.size() - 1:
		if p.x >= coast[i].x and p.x <= coast[i + 1].x:
			return p.y > lerpf(coast[i].y, coast[i + 1].y, inverse_lerp(coast[i].x, coast[i + 1].x, p.x))
	return false

func _samples() -> Array:
	var out := []
	var b := ZoneTerminal.BOUNDS
	var x := b.position.x + 0.37
	while x < b.end.x:
		var z := b.position.y + 0.41
		while z < b.end.y:
			out.append(Vector2(x, z))
			z += SPACING
		x += SPACING
	return out

# ------------------------------------------------------------------ ground and water

## True where a building, container stack, boat or ramp stands, so the ground there is not
## expected to be bare.
func _built_over(p: Vector2) -> bool:
	var px := p / L.METERS_PER_PIXEL + L.ORIGIN
	for r: Array in L.BUILDINGS.values():
		if Rect2(r[0] - 2, r[1] - 2, r[2] - r[0] + 4, r[3] - r[1] + 4).has_point(px):
			return true
	for def: Array in L.CONTAINER_BLOCKS.values():
		var r: Array = def[0]
		if Rect2(r[0] - 2, r[1] - 2, r[2] - r[0] + 4, r[3] - r[1] + 4).has_point(px):
			return true
	if Rect2(L.BASE[0] - 2, L.BASE[1] - 2, L.BASE[2] - L.BASE[0] + 4, L.BASE[3] - L.BASE[1] + 4).has_point(px):
		return true
	for r: Array in L.BOATS.values():
		if Rect2(r[0] - 2, r[1] - 2, r[2] - r[0] + 4, r[3] - r[1] + 4).has_point(px):
			return true
	for def: Array in L.RAMPS.values():
		var boat: Array = L.BOATS[def[0]]
		if Rect2(def[1] - 9, boat[1] - 40, 18, 46).has_point(px):
			return true
	return false

func _check_ground() -> void:
	var space := raid.get_world_3d().direct_space_state
	var wrong := {"land": [], "sea": [], "surface": [], "wet": [], "dry": []}
	var counted := {"land": 0, "sea": 0}
	for p: Vector2 in _samples():
		if _coast_distance(p) < 0.1 or _built_over(p):
			continue
		var sea := _at_sea(p)
		counted["sea" if sea else "land"] += 1
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 3, p.y), Vector3(p.x, -9, p.y), 1))
		var y: float = hit.position.y if not hit.is_empty() else -INF
		# A prop standing on the ground (a sandbag, a jersey barrier) is not the ground.
		if not hit.is_empty() and y > 0.05 and not (hit.collider as Node).is_in_group(MapRiverTerrain.GROUND_GROUP):
			continue
		if sea:
			if absf(y - L.SEABED_M) > 0.02:
				wrong.sea.append(p)
			if WaterBody.submersion(get_tree(), Vector3(p.x, L.WATER_LEVEL_M - 2.0, p.y)) < 1.35:
				wrong.dry.append(p)
		else:
			if y < -0.01 or y > L.ROAD_M + 0.005:
				wrong.land.append(p)
			else:
				var north: bool = p.y < L.w(Vector2(0, L.GRASS_SOUTH)).y
				var surface := String((hit.collider as Node).get_meta("surface", ""))
				var on_road: bool = y > L.ROAD_M * 0.5
				if surface != ("concrete" if on_road or not north else "grass"):
					wrong.surface.append(p)
			if WaterBody.submersion(get_tree(), Vector3(p.x, 0.05, p.y)) > 0.0:
				wrong.wet.append(p)
	print("  ground samples: %d land, %d sea" % [counted.land, counted.sea])
	var text := {"land": "land samples are not at ground height", "sea": "sea samples do not reach the seabed",
		"surface": "samples have the wrong footstep surface", "wet": "land samples are under water", "dry": "sea samples are too shallow to swim"}
	for k: String in wrong:
		_check(wrong[k].is_empty(), "%d %s, first at %s" % [wrong[k].size(), text[k], wrong[k].slice(0, 3)])

## No two road triangles may cover the same ground, or they flicker.
func _check_roads() -> void:
	var mesh: ArrayMesh = load("res://scenes/maps/shipping_terminal/meshes/terminal_roads.res")
	var faces := mesh.get_faces()
	var tris := []
	for i in range(0, faces.size(), 3):
		var t := PackedVector2Array()
		for k in 3:
			t.append(Vector2(faces[i + k].x, faces[i + k].z))
		var box := Rect2(t[0], Vector2.ZERO).expand(t[1]).expand(t[2])
		tris.append([t, box])
	var overlap := 0.0
	var worst := Vector2.ZERO
	for i in tris.size():
		for j in range(i + 1, tris.size()):
			if not (tris[i][1] as Rect2).intersects(tris[j][1]):
				continue
			for shared: PackedVector2Array in Geometry2D.intersect_polygons(tris[i][0], tris[j][0]):
				var a := 0.0
				for n in shared.size():
					a += shared[n].cross(shared[(n + 1) % shared.size()])
				if absf(a) * 0.5 > overlap:
					overlap = absf(a) * 0.5
					worst = shared[0]
	print("  road triangles: %d, largest overlap %.4f m2" % [tris.size(), overlap])
	_check(overlap < 0.01, "road triangles overlap by %.3f m2 near %s" % [overlap, worst])
	# The middle of every straight road and every bend of the south loop is paved.
	var spots := []
	for key: String in L.ROADS:
		spots.append([key, L.rect(L.ROADS[key]).get_center()])
	for p: Vector2 in L.SOUTH_LOOP:
		var q := L.w(p)
		# Pull the ends in from the road's square caps.
		spots.append(["south loop", q + Vector2(0.3, 0) if p == L.SOUTH_LOOP[0] else q])
	for s: Array in spots:
		var covered := tris.any(func(t): return Geometry2D.is_point_in_polygon(s[1], t[0]) or _coast_distance(s[1]) < 0.0)
		var hit := raid.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(s[1].x, 3, s[1].y), Vector3(s[1].x, -3, s[1].y), 1))
		_check(covered or (not hit.is_empty() and hit.position.y > L.ROAD_M * 0.5), "%s is paved at %s" % [s[0], s[1]])

# ------------------------------------------------------------------ navigation

func _check_navigation(map: RID) -> void:
	var offshore := 0
	var tops := 0
	for region: NavigationRegion3D in raid.nav_regions:
		var nm := region.navigation_mesh
		var verts := nm.get_vertices()
		for i in nm.get_polygon_count():
			for v in nm.get_polygon(i):
				var p := Vector2(verts[v].x, verts[v].z)
				# Barriers that stand over the water are walkable on top as far as the
				# bake goes. Count those apart: nobody can get up there.
				if verts[v].y > 1.0:
					tops += 1
					continue
				# The bake may round a vertex out by a cell or two.
				if _at_sea(p) and _coast_distance(p) > 0.4:
					offshore += 1
	print("  navmesh vertices on top of barriers: %d" % tops)
	_check(offshore == 0, "%d navmesh vertices lie out over the water" % offshore)
	# Plan places that must be walkable from the start, in sketch pixels.
	var places := {
		"highway west extract": Vector2(900, 64), "highway east end": Vector2(1690, 66), "north-west forest": Vector2(260, 360),
		"customs gate": Vector2(1087, 672), "west gate extract": Vector2(115, 953), "north street east end": Vector2(1470, 710),
		"south street west end": Vector2(115, 1365), "middle of the diagonal": Vector2(940, 1215),
		"quay, south": Vector2(500, 1440), "quay, diagonal": Vector2(990, 1285), "quay, east": Vector2(1400, 1128),
	}
	var start := raid.zone.player_spawn.origin
	for title: String in places:
		var goal := L.w3(places[title])
		var query := NavigationPathQueryParameters3D.new()
		query.map = map
		query.start_position = NavigationServer3D.map_get_closest_point(map, start)
		query.target_position = NavigationServer3D.map_get_closest_point(map, goal)
		query.path_search_max_polygons = 0
		var result := NavigationPathQueryResult3D.new()
		NavigationServer3D.query_path(query, result)
		var path := result.path
		var off := Vector2(query.target_position.x - goal.x, query.target_position.z - goal.z).length()
		_check(off < 0.6 and not path.is_empty() and path[path.size() - 1].distance_to(query.target_position) < 1.0, "the %s can be walked to" % title)

# ------------------------------------------------------------------ the quay

## World (x, z) of each ladder.
func _ladders() -> Array:
	return L.LADDERS.map(func(p): return L.w(p))

## The unit direction from the coast segment a-b out over the water.
static func _seaward(a: Vector2, b: Vector2) -> Vector2:
	var along := (b - a).normalized()
	return Vector2(-along.y, along.x)

## No ledge can be climbed from the water anywhere along the quay: the same query the
## player's climb makes, every half metre, at every depth a swimmer can jump from and
## at an angle either side. Ladders add their reach outside this query.
func _check_quay_unclimbable() -> void:
	var env: DPMEnv = raid.player.dpm.env
	var cfg: DPMConfig = raid.player.dpm.cfg
	var coast := _coast()
	var bounds := ZoneTerminal.BOUNDS.grow(1.0)
	var found := []
	var tried := 0
	for i in coast.size() - 1:
		var seaward := _seaward(coast[i], coast[i + 1])
		var length := coast[i].distance_to(coast[i + 1])
		var along := 0.0
		while along <= length:
			var at := coast[i].move_toward(coast[i + 1], along)
			along += 0.5
			if not bounds.has_point(at):
				continue
			for depth: float in [cfg.swim_exit_depth, cfg.swim_float_depth, cfg.swim_float_depth + 0.25]:
				for out: float in [0.35, 0.7]:
					var from := at + seaward * out
					var feet := Vector3(from.x, L.WATER_LEVEL_M - depth, from.y)
					for turn: float in [-40.0, 0.0, 40.0]:
						var dir := Vector3(-seaward.x, 0, -seaward.y).rotated(Vector3.UP, deg_to_rad(turn))
						tried += 1
						if env.find_ledge(feet, dir, maxf(cfg.mantle_max, depth + cfg.swim_climb_reach)):
							found.append(at.round())
	print("  climb queries along the quay: %d" % tried)
	_check(tried > 10000, "the whole quay was probed (%d)" % tried)
	_check(found.is_empty(), "%d climbable spots on the quay, first at %s" % [found.size(), found.slice(0, 3)])
	var fence := L.w(Vector2(1480, 0)).x
	for at: Vector2 in _ladders():
		_check(at.x < fence, "the ladder at %s is west of the east fence" % at.round())
	for i in coast.size() - 1:
		# Every stretch that is inside the play bounds has a way out.
		if coast[i].x >= ZoneTerminal.BOUNDS.end.x or coast[i + 1].x <= ZoneTerminal.BOUNDS.position.x:
			continue
		if minf(coast[i + 1].x, ZoneTerminal.BOUNDS.end.x) - maxf(coast[i].x, ZoneTerminal.BOUNDS.position.x) < 1.0:
			continue
		_check(_ladders().any(func(p): return Geometry2D.get_closest_point_to_segment(p, coast[i], coast[i + 1]).distance_to(p) < 0.5), "quay stretch %d has a ladder" % i)

## The real player swims at a point on the quay, pressing jump. Returns true if they end
## up standing on land.
func _try_to_get_out(at: Vector2, seaward: Vector2) -> bool:
	var player := raid.player
	var from := at + seaward * 1.5
	var yaw := atan2(seaward.x, seaward.y)
	player.global_position = Vector3(from.x, L.WATER_LEVEL_M - 1.48, from.y)
	player.velocity = Vector3.ZERO
	player._yaw = yaw
	player.rotation.y = yaw
	player.intent_override.yaw = yaw
	player.intent_override.move = Vector2.ZERO
	player.intent_override.jump_pressed = false
	for f in 60:
		await get_tree().physics_frame
	_check(player.swimming(), "the water off %s is deep enough to swim" % at.round())
	player.intent_override.move = Vector2(0, -1)
	for f in 420:
		player.intent_override.jump_pressed = f % 30 == 29
		await get_tree().physics_frame
		var p := Vector2(player.global_position.x, player.global_position.z)
		if not _at_sea(p) and player.global_position.y > -0.2:
			break
	# Let any climb finish, then see where they stand.
	player.intent_override.move = Vector2.ZERO
	player.intent_override.jump_pressed = false
	for f in 120:
		await get_tree().physics_frame
	var end := Vector2(player.global_position.x, player.global_position.z)
	return not _at_sea(end) and absf(player.global_position.y) < 0.15 and not player.swimming()

func _check_swimming_out() -> void:
	var player := raid.player
	player.set_physics_process(true)
	player.intent_override = DPMIntent.new()
	var coast := _coast()
	for at: Vector2 in _ladders():
		for i in coast.size() - 1:
			if Geometry2D.get_closest_point_to_segment(at, coast[i], coast[i + 1]).distance_to(at) > 0.5:
				continue
			var seaward := _seaward(coast[i], coast[i + 1])
			var along := (coast[i + 1] - coast[i]).normalized()
			# Head on, and a little off to each side.
			for off: float in [0.0, -0.5, 0.5]:
				var out := await _try_to_get_out(at + along * off, seaward)
				_check(out, "the ladder at %s works %.1f m off centre (ended at %s)" % [at.round(), off, player.global_position])
			# Well clear of it, the quay is just a wall.
			for off: float in [-3.0, 3.0]:
				var out := await _try_to_get_out(at + along * off, seaward)
				_check(not out, "no way out %.0f m from the ladder at %s" % [off, at.round()])
			break

# ------------------------------------------------------------------ barriers (stage 2)

## Sketch pixels to world (x, z).
static func _world(px: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in px:
		out.append(L.w(p))
	return out

## Every barrier as [name, centre line in world (x, z), half its thickness in metres].
func _barrier_lines() -> Array:
	var out := []
	for key: String in L.TREE_EDGES:
		out.append(["trees " + key, _world(L.TREE_EDGES[key]), 0.0])
	for f: Array in L.fences():
		out.append(["fence " + f[0], _world([f[1], f[2]]), 0.1])
	out.append(["train", _world(Array(L.train_curve())), L.TRAIN_WIDTH_M * 0.5])
	for key: String in L.CAR_ROWS:
		out.append(["cars " + key, _world(L.CAR_ROWS[key]), L.CAR_ROW_WIDTH_M * 0.5])
	for i in L.GATE_POSTS.size():
		var r := L.rect(L.GATE_POSTS[i])
		out.append(["gate post %d" % (i + 1), PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]), 0.0])
	return out

## Points every `step` metres along a line: [[position, unit direction]].
func _along(points: PackedVector2Array, step: float) -> Array:
	var out := []
	for i in points.size() - 1:
		var length := points[i].distance_to(points[i + 1])
		if length < 0.001:
			continue
		var dir := (points[i + 1] - points[i]) / length
		var t := 0.0
		while t < length:
			out.append([points[i] + dir * t, dir])
			t += step
	return out

## Every barrier is solid from the ground to the minimum height, along its whole length:
## a ray across it at three heights, every quarter metre.
func _check_barrier_height() -> void:
	var space := raid.get_world_3d().direct_space_state
	var holes := {}
	var tried := 0
	for line: Array in _barrier_lines():
		if (line[0] as String).begins_with("gate"):
			continue
		var ends: PackedVector2Array = line[1]
		for s: Array in _along(line[1], 0.25):
			# A ray across the very tip of a corner can pass beside it.
			if s[0].distance_to(ends[0]) < 0.3 or s[0].distance_to(ends[ends.size() - 1]) < 0.3:
				continue
			var side := Vector2(s[1].y, -s[1].x)
			for h: float in [0.1, 1.0, L.BARRIER_MIN_M - 0.05]:
				tried += 1
				var a: Vector2 = s[0] + side * 3.0
				var b: Vector2 = s[0] - side * 3.0
				var q := PhysicsRayQueryParameters3D.create(Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), 1)
				q.hit_from_inside = true
				if space.intersect_ray(q).is_empty():
					holes[line[0]] = holes.get(line[0], []) + [(s[0] / L.METERS_PER_PIXEL + L.ORIGIN).round()]
	print("  barrier height rays: %d" % tried)
	_check(holes.is_empty(), "barriers with holes below %.1f m: %s" % [L.BARRIER_MIN_M, holes])
	for i in L.GATE_POSTS.size():
		var c := L.rect(L.GATE_POSTS[i]).get_center()
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(c.x, 12, c.y), Vector3(c.x, -1, c.y), 1))
		_check(not hit.is_empty() and hit.position.y >= L.BARRIER_MIN_M, "gate post %d is at least %.1f m tall" % [i + 1, L.BARRIER_MIN_M])
	# The gate is open: nothing blocks the road under the beam, but the beam is out of reach.
	var road := L.w(Vector2(1085, 673))
	var space_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(road.x, 0.1, road.y - 12), Vector3(road.x, 0.1, road.y + 12), 1))
	_check(space_hit.is_empty(), "the Customs Gate is open (blocked at %s)" % space_hit.get("position", ""))
	var beam := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(road.x, 12, road.y), Vector3(road.x, 0, road.y), 1))
	_check(not beam.is_empty() and beam.position.y >= L.GATE_HEIGHT_M - 0.2, "the beam over the gate is at %.1f m or higher" % [L.GATE_HEIGHT_M - 0.2])

## The player's own climb query, from beside every barrier, from the ground and from the
## top of a jump, at an angle either side. Over water it is from a swimmer's reach.
func _check_climbing_barriers() -> void:
	var env: DPMEnv = raid.player.dpm.env
	var cfg: DPMConfig = raid.player.dpm.cfg
	var found := {}
	var tried := 0
	for line: Array in _barrier_lines():
		for s: Array in _along(line[1], 1.0):
			var side := Vector2(s[1].y, -s[1].x)
			for sign: float in [-1.0, 1.0]:
				var from: Vector2 = s[0] + side * sign * (line[2] + 0.4)
				var wet := _at_sea(from)
				var heights := [L.WATER_LEVEL_M - cfg.swim_float_depth] if wet else [0.0, 0.9]
				var reach := maxf(cfg.mantle_max, cfg.swim_float_depth + cfg.swim_climb_reach) if wet else cfg.mantle_max
				if not wet and not env.fits(Vector3(from.x, 0.0, from.y), cfg.crouch_height):
					continue
				for y: float in heights:
					for turn: float in [-30.0, 0.0, 30.0]:
						var dir := Vector3(-side.x * sign, 0, -side.y * sign).rotated(Vector3.UP, deg_to_rad(turn))
						tried += 1
						if env.find_ledge(Vector3(from.x, y, from.y), dir, reach):
							found[line[0]] = found.get(line[0], 0) + 1
	print("  climb queries beside barriers: %d" % tried)
	_check(tried > 5000, "barriers were probed (%d queries)" % tried)
	_check(found.is_empty(), "climbable spots beside barriers: %s" % found)

## The invisible wall: rays from inside the bounds to outside, on every side, from below
## the seabed to above the tallest thing, every few metres.
func _check_outer_wall() -> void:
	var space := raid.get_world_3d().direct_space_state
	var b := ZoneTerminal.BOUNDS
	var open := []
	var tried := 0
	for h: float in [L.SEABED_M + 0.2, L.WATER_LEVEL_M - 0.5, -0.5, 0.5, 5.0, 15.0]:
		var along := 0.0
		while along < maxf(b.size.x, b.size.y):
			for def: Array in [[Vector2(b.position.x + along, b.position.y), Vector2(0, -1), b.size.x], [Vector2(b.position.x + along, b.end.y), Vector2(0, 1), b.size.x],
					[Vector2(b.position.x, b.position.y + along), Vector2(-1, 0), b.size.y], [Vector2(b.end.x, b.position.y + along), Vector2(1, 0), b.size.y]]:
				if along > def[2]:
					continue
				var edge: Vector2 = def[0]
				var a: Vector2 = edge - def[1] * 2.0
				var c: Vector2 = edge + def[1] * 3.0
				var q := PhysicsRayQueryParameters3D.create(Vector3(a.x, h, a.y), Vector3(c.x, h, c.y), 1)
				q.hit_from_inside = true
				tried += 1
				if space.intersect_ray(q).is_empty():
					open.append(Vector3(edge.x, h, edge.y).round())
			along += 3.0
	print("  invisible wall rays: %d" % tried)
	_check(open.is_empty(), "%d gaps in the invisible wall, first at %s" % [open.size(), open.slice(0, 3)])

## True where a land cell (world x, z) is somewhere the player is meant to be: the forest
## inside the tree border, or the port between the train and the east fence.
func _allowed(p: Vector2, ring: PackedVector2Array, train_x: PackedFloat32Array) -> bool:
	# Nudged off the grid: a test point level with a corner of the outline can be judged
	# wrongly.
	var px := p / L.METERS_PER_PIXEL + L.ORIGIN + Vector2(0.0137, 0.0071)
	if px.y < L.NORTH_FENCE_Y:
		return Geometry2D.is_point_in_polygon(px, ring)
	if _at_sea(p):
		return false
	return px.x > train_x[clampi(int(px.y), 0, train_x.size() - 1)] and px.x < L.EAST_FENCE_X

## The ring the forest must stay inside, in sketch pixels, with the trees on its outside.
func _forest_ring() -> PackedVector2Array:
	var ring := PackedVector2Array()
	# Round the forest with the trees on the left: up the west side, along the highway's
	# south edge to the west cars, across the highway between the cars, back along its
	# south edge, and round the eastern bay.
	var cars_west: Array = L.CAR_ROWS["CarsWest"].duplicate()
	cars_west.reverse()
	for edge in [L.TREE_EDGES["West"], L.TREE_EDGES["HighwaySouthWest"], cars_west, L.TREE_EDGES["HighwayNorth"],
			L.CAR_ROWS["CarsEast"], L.TREE_EDGES["HighwaySouthEast"], L.TREE_EDGES["East"]]:
		for p: Vector2 in edge:
			# Edges meet at shared points; a repeated point breaks the inside test.
			if ring.is_empty() or not ring[ring.size() - 1].is_equal_approx(p):
				ring.append(p)
	ring.append(Vector2(L.BOUNDS_EAST_X + 10.0, L.NORTH_FENCE_Y))
	ring.append(Vector2(L.TREE_EDGES["West"][0].x, L.NORTH_FENCE_Y))
	return ring

## Every land cell (0.5 m grid) a crouching player can reach from the start, avoiding
## `plug`, a plan rect (sketch pixels) treated as a wall.
func _flood(plug := Rect2()) -> Dictionary:
	var cfg: DPMConfig = raid.player.dpm.cfg
	var capsule := CapsuleShape3D.new()
	capsule.radius = cfg.capsule_radius - 0.03
	capsule.height = cfg.crouch_height
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule
	q.collision_mask = 1
	q.exclude = [raid.player.get_rid()]
	var space := raid.get_world_3d().direct_space_state
	var step := 0.5
	var b := ZoneTerminal.BOUNDS.grow(3.0)
	var start := Vector2i(((L.w(L.DEV_SPAWN) - b.position) / step).floor())
	var reached := {start: true}
	var queue := [start]
	var at := 0
	while at < queue.size():
		var cell: Vector2i = queue[at]
		at += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := cell + d
			if reached.has(n):
				continue
			var p := b.position + (Vector2(n) + Vector2(0.5, 0.5)) * step
			if not b.has_point(p) or _at_sea(p) or _coast_distance(p) < 0.4:
				continue
			if plug.size != Vector2.ZERO and plug.has_point(p / L.METERS_PER_PIXEL + L.ORIGIN):
				continue
			q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, cfg.crouch_height * 0.5 + 0.05, p.y))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			reached[n] = true
			queue.append(n)
	reached["origin"] = b.position
	reached["step"] = step
	return reached

## The barriers keep the player where the plan says: everything walkable from the start
## is inside the forest or the port, the gate is the only way between them, and the real
## player, jumping into every awkward corner, stays on the right side.
func _check_walls_hold(quick := false) -> void:
	var ring := _forest_ring()
	var train_x := PackedFloat32Array()
	for y in 1601:
		train_x.append(L.train_x_at(float(y)))
	var t0 := Time.get_ticks_msec()
	var all := _flood()
	print("  first flood fill took %d s" % ((Time.get_ticks_msec() - t0) / 1000))
	var origin: Vector2 = all["origin"]
	var step: float = all["step"]
	var stray := []
	var total := 0
	var port := 0
	for key in all:
		if not key is Vector2i:
			continue
		total += 1
		var p: Vector2 = origin + (Vector2(key) + Vector2(0.5, 0.5)) * step
		if p.y / L.METERS_PER_PIXEL + L.ORIGIN.y > L.NORTH_FENCE_Y + 12.0:
			port += 1
		if not _allowed(p, ring, train_x):
			stray.append((p / L.METERS_PER_PIXEL + L.ORIGIN).round())
	print("  walkable land cells reached: %d (%d in the port), strays: %d" % [total, port, stray.size()])
	_check(not Geometry2D.triangulate_polygon(ring).is_empty(), "the forest outline used by this check is a simple polygon")
	_check(total > 200000, "the flood fill covered the map (%d cells)" % total)
	_check(stray.is_empty(), "%d reachable cells are outside the forest and port (sketch pixels), first at %s" % [stray.size(), stray.slice(0, 5)])
	# Somewhere in every part of the plan.
	var places := {"highway": Vector2(1000, 66), "forest, west lobe": Vector2(260, 360), "forest, east": Vector2(1750, 520), "forest, bay": Vector2(1500, 300),
		"port, west": Vector2(200, 800), "port, east": Vector2(1300, 710), "port, quay": Vector2(1300, 1125), "south street": Vector2(300, 1365)}
	for title: String in places:
		var cell := Vector2i(((L.w(places[title]) - origin) / step).floor())
		_check(all.has(cell), "the %s can be walked to" % title)
	# The Customs Gate is the only way from the forest to the port.
	var sealed := _flood(Rect2(1054, 640, 61, 60))
	var leaked := 0
	print("  flood fills took %d s" % ((Time.get_ticks_msec() - t0) / 1000))
	for key in sealed:
		if key is Vector2i and (origin + (Vector2(key) + Vector2(0.5, 0.5)) * step).y / L.METERS_PER_PIXEL + L.ORIGIN.y > L.NORTH_FENCE_Y + 12.0:
			leaked += 1
	_check(leaked == 0, "%d port cells are reachable without passing through the Customs Gate" % leaked)
	print("  without the gate: %d port cells reachable" % leaked)

	if quick:
		return
	var player := raid.player
	player.set_physics_process(true)
	if player.intent_override == null:
		player.intent_override = DPMIntent.new()
	# [title, start (sketch pixel), heading (sketch pixels)]
	var trials := [
		["train meets the north fence, from the port", Vector2(100, 700), Vector2(-1, -0.6)],
		["north fence, from the forest", Vector2(500, 650), Vector2(0, 1)],
		["north fence, from the port", Vector2(500, 700), Vector2(0, -1)],
		["west gate post, from the forest", Vector2(1040, 640), Vector2(0, 1)],
		["east gate post, from the forest", Vector2(1130, 640), Vector2(0, 1)],
		["west gate post, from the road", Vector2(1070, 700), Vector2(-0.5, -1)],
		["east gate post, from the road", Vector2(1100, 700), Vector2(0.5, -1)],
		["east fence and north fence corner", Vector2(1478, 695), Vector2(0.7, -0.7)],
		["east fence, from the west", Vector2(1470, 800), Vector2(1, 0)],
		["east fence, from the east", Vector2(1503, 950), Vector2(-1, 0)],
		["west crashed cars", Vector2(870, 66), Vector2(-1, 0)],
		["east crashed cars", Vector2(1700, 66), Vector2(1, 0)],
		["west cars meet the south edge", Vector2(850, 98), Vector2(-0.6, 0.8)],
		["east cars meet the north edge", Vector2(1700, 35), Vector2(1, -0.5)],
		["trees at the highway's north edge", Vector2(1085, 45), Vector2(0, -1)],
		["trees at the highway's south edge", Vector2(950, 98), Vector2(0, 1)],
		["trees by the north fence", Vector2(215, 655), Vector2(-1, 0.3)],
		["trees, west side", Vector2(160, 520), Vector2(-1, 0)],
		["trees, bay", Vector2(1400, 380), Vector2(0, 1)],
		["trees, east", Vector2(1700, 500), Vector2(0, 1)],
		["train, from the port", Vector2(110, 1000), Vector2(-1, 0)],
		["train, near the quay", Vector2(100, 1400), Vector2(-1, 0.2)],
		["east edge of the map", Vector2(1840, 550), Vector2(1, 0)],
	]
	for t: Array in trials:
		var start := L.w(t[1])
		var end := await _run(start, [[L.w(t[1] + t[2]) - start, 260, 20]])
		var p := Vector2(end.x, end.z)
		# Trials begin where the player is meant to be, except the one from the far side of
		# the east fence, which must stay there.
		var kept := (p.x / L.METERS_PER_PIXEL + L.ORIGIN.x > L.EAST_FENCE_X) if t[1].x > L.EAST_FENCE_X else _allowed(p, ring, train_x)
		_check(kept and absf(end.y) < 0.3, "the player stays on their side: %s (ended at %s, height %.1f)" % [t[0], p.round(), end.y])

## Runs the real player. Each step is [heading (world x, z), frames, jump every n frames
## or 0]; the player sprints. Returns where they end up after standing still.
func _run(start: Vector2, plan: Array, y := 0.1) -> Vector3:
	var player := raid.player
	player.global_position = Vector3(start.x, y, start.y)
	player.velocity = Vector3.ZERO
	player.intent_override.move = Vector2.ZERO
	player.intent_override.jump_pressed = false
	for f in 10:
		await get_tree().physics_frame
	for step: Array in plan:
		var d: Vector2 = (step[0] as Vector2).normalized()
		var yaw := atan2(-d.x, -d.y)
		player._yaw = yaw
		player.rotation.y = yaw
		player.intent_override.yaw = yaw
		player.intent_override.move = Vector2(0, -1)
		player.intent_override.sprint = true
		for f in int(step[1]):
			player.stamina = 100.0
			player.intent_override.jump_pressed = int(step[2]) > 0 and f % int(step[2]) == 0
			await get_tree().physics_frame
	player.intent_override.move = Vector2.ZERO
	player.intent_override.sprint = false
	player.intent_override.jump_pressed = false
	for f in 90:
		await get_tree().physics_frame
	return player.global_position

## Barriers that end over the water can't be got round: the real player leaves the quay
## beside the end of the east fence and the train, jumps off, swings round the end and
## tries to climb back onto the far side.
func _check_round_the_ends() -> void:
	var player := raid.player
	var ring := _forest_ring()
	var cases := [
		# [title, starts (sketch pixels), first heading, then heading, then heading, far side is]
		["east fence", [Vector2(1487.5 - 4.0, 1118), Vector2(1487.5 - 2.0, 1124)], Vector2(0, 1), Vector2(1, 0.2), Vector2(1, -1), "east"],
		["train", [Vector2(84, 1425), Vector2(88, 1432)], Vector2(0, 1), Vector2(-1, 0.2), Vector2(-1, -1), "west"],
	]
	var tried := 0
	var escaped := []
	for c: Array in cases:
		for start: Vector2 in c[1]:
			for south: int in [20, 35, 50]:
				for swing: int in [15, 35]:
					var plan := [[L.w(start + c[2]) - L.w(start), south, 8], [L.w(start + c[3]) - L.w(start), swing, 8], [L.w(start + c[4]) - L.w(start), 150, 6]]
					var end := await _run(L.w(start), plan)
					tried += 1
					var px := Vector2(end.x, end.z) / L.METERS_PER_PIXEL + L.ORIGIN
					var standing := not _at_sea(Vector2(end.x, end.z)) and end.y > -0.3 and not player.swimming()
					var far: bool = px.x > L.EAST_FENCE_X + 1.0 if c[5] == "east" else px.x < L.train_x_at(px.y) - 1.0
					if standing and far:
						escaped.append("%s from %s south %d swing %d -> %s" % [c[0], start, south, swing, px.round()])
	print("  swings round the ends of the east fence and the train: %d" % tried)
	_check(escaped.is_empty(), "got round the end of a barrier: %s" % [escaped.slice(0, 3)])


# ------------------------------------------------------------------ boats

## Walkable ground at 0.5 m cells, followed as a surface: a step up or down of up to 0.45 m
## between neighbours, a crouching capsule clear at each. Starts at `start` and stays inside
## `region` (world). Returns {Vector2i cell: height}, plus "origin" and "step".
func _flood25(start: Vector2, start_y: float, region: Rect2) -> Dictionary:
	var cfg: DPMConfig = raid.player.dpm.cfg
	var capsule := CapsuleShape3D.new()
	capsule.radius = cfg.capsule_radius - 0.03
	capsule.height = cfg.crouch_height
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule
	q.collision_mask = 1
	q.exclude = [raid.player.get_rid()]
	var space := raid.get_world_3d().direct_space_state
	var step := 0.5
	var step_max := 0.45
	var origin := region.position
	var first := Vector2i(((start - origin) / step).floor())
	var reached := {first: start_y}
	var queue := [first]
	var at := 0
	while at < queue.size():
		var cell: Vector2i = queue[at]
		at += 1
		var h: float = reached[cell]
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := cell + d
			if reached.has(n):
				continue
			var p := origin + (Vector2(n) + Vector2(0.5, 0.5)) * step
			if not region.has_point(p):
				continue
			var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, h + step_max, p.y), Vector3(p.x, h - step_max, p.y), 1)
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				continue
			var y: float = hit.position.y
			q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, y + cfg.crouch_height * 0.5 + 0.06, p.y))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			reached[n] = y
			queue.append(n)
	reached["origin"] = origin
	reached["step"] = step
	return reached

## Each boat can be walked onto from the quay by its ramp, nothing on the quay east of the
## east fence can be walked to from the deck, and the places a player starts or leaves from
## are reachable.
func _check_boats() -> void:
	for key: String in L.RAMPS:
		var def: Array = L.RAMPS[key]
		var boat := L.rect(L.BOATS[def[0]])
		var coast_y := 0.0
		for i in L.COAST.size() - 1:
			if def[1] >= L.COAST[i].x and def[1] <= L.COAST[i + 1].x:
				coast_y = L.w(Vector2(0, lerpf(L.COAST[i].y, L.COAST[i + 1].y, inverse_lerp(L.COAST[i].x, L.COAST[i + 1].x, def[1])))).y
		var x := L.w(Vector2(def[1], 0)).x
		var region := Rect2(boat.position.x - 3.0, coast_y - 14.0, boat.size.x + 6.0, boat.end.y + 3.0 - (coast_y - 14.0))
		var all := _flood25(Vector2(x, coast_y - 8.0), 0.0, region)
		var origin: Vector2 = all["origin"]
		var step: float = all["step"]
		var deck := 0
		var leaked := []
		var points := {"deck, clear space": Vector2(-62.0, boat.get_center().y) if def[0] == "SouthBoat" else boat.get_center(), "deck, near the stern": Vector2(boat.position.x + 20.0, boat.get_center().y)}
		for pk in L.INSERTIONS:
			if pk[3] and pk[0] == "south_boat" and def[0] == "SouthBoat":
				points["south boat insertion"] = L.w(pk[1])
		for ex in L.EXTRACTS:
			if ex[6] and def[0] == "EastBoat":
				points["helipad"] = L.w(ex[2])
		if def[0] == "EastBoat":
			points["deck, east of the east fence"] = L.w(Vector2(L.EAST_FENCE_X + 60.0, (boat.get_center().y / L.METERS_PER_PIXEL + L.ORIGIN.y)))
		for k in all:
			if not k is Vector2i:
				continue
			var p: Vector2 = origin + (Vector2(k) + Vector2(0.5, 0.5)) * step
			if absf(float(all[k]) - L.DECK_M) < 0.05:
				deck += 1
			var px := p / L.METERS_PER_PIXEL + L.ORIGIN
			if px.x > L.EAST_FENCE_X and px.y < L.COAST[-1].y and not _at_sea(p):
				leaked.append(px.round())
		print("  %s: %d deck cells reached from the quay" % [def[0], deck])
		_check(deck > int(boat.size.x * boat.size.y * 4.0 * 0.35), "%s: the deck can be walked from the ramp (%d cells)" % [def[0], deck])
		_check(leaked.is_empty(), "%s: the east quay can be walked to from the boat, first at %s" % [def[0], leaked.slice(0, 3)])
		for title: String in points:
			var cell := Vector2i(((points[title] - origin) / step).floor())
			_check(all.has(cell), "%s: %s can be walked to" % [def[0], title])

## The real player, sprinting off the east boat's north side in every direction a jump could
## cross the water to the quay east of the east fence.
func _check_deck_leaks() -> void:
	var player := raid.player
	var escaped := []
	var tried := 0
	var starts := []
	for x in range(1440, 1760, 20):
		starts.append(Vector2(x, 1159))
	for start: Vector2 in starts:
		for heading: Vector2 in [Vector2(0, -1), Vector2(0.5, -1), Vector2(-0.5, -1), Vector2(1, -1)]:
			tried += 1
			var plan := [[L.w(start + heading) - L.w(start), 40, 6]]
			var end := await _run(L.w(start), plan, L.DECK_M + 0.1)
			var px := Vector2(end.x, end.z) / L.METERS_PER_PIXEL + L.ORIGIN
			var standing := not _at_sea(Vector2(end.x, end.z)) and end.y > -0.3 and not player.swimming()
			if standing and px.x > L.EAST_FENCE_X + 1.0 and px.y < L.COAST[-1].y:
				escaped.append("from %s heading %s -> %s" % [start, heading, px.round()])
	print("  jumps off the east boat toward the east quay: %d" % tried)
	_check(escaped.is_empty(), "jumped from the east boat to the east quay: %s" % [escaped.slice(0, 3)])
