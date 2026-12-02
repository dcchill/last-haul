extends Node
## Generates the Shipping Terminal scenes from layout.gd:
##   godot --headless --path . res://tools/maps/terminal/build.tscn
## It OVERWRITES scenes/maps/shipping_terminal, so change layout.gd and rebuild rather
## than hand-editing those scenes. Covers stages 1 and 2 of the map plan: ground, water,
## coastline and roads, then barriers, the Customs Gate and the tree border. Barriers and
## trees are placeholder blocks.

const L := preload("res://tools/maps/terminal/layout.gd")
const Gen := preload("res://tools/maps/everglades/gen.gd")
const Shells := preload("res://tools/maps/everglades/shells.gd")
const Specs := preload("res://tools/maps/terminal/specs.gd")
const Stock := preload("res://tools/maps/terminal/rolling_stock.gd")
const Box := preload("res://tools/maps/terminal/open_container.gd")
const ROOT := "res://scenes/maps/shipping_terminal/"
## The share of container run ends that stand open.
const OPEN_SHARE := 0.22
## Thickness of the quay and seabed collision.
const QUAY_THICK := 1.0

var failed := false
## Hide the long list of furniture that found no room.
var quiet := false

func _ready() -> void:
	for dir in ["districts", "meshes", "buildings"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT + dir))
	var ground := Node3D.new()
	ground.name = "Ground"
	_land(ground)
	_roads(ground)
	_paint(ground)
	_sea(ground)
	_ladders(ground)
	_raid_map(ground)
	Gen.save_scene(ground, ROOT + "districts/ground.tscn")
	ground.free()

	var barriers := Node3D.new()
	barriers.name = "Barriers"
	_fences(barriers)
	_gate(barriers)
	_train(barriers)
	_car_rows(barriers)
	_trees(barriers)
	_bounds_wall(barriers)
	Gen.save_scene(barriers, ROOT + "districts/barriers.tscn")
	barriers.free()

	var buildings := Node3D.new()
	buildings.name = "Buildings"
	_buildings(buildings)
	Gen.save_scene(buildings, ROOT + "districts/buildings.tscn")
	buildings.free()

	var yard := Node3D.new()
	yard.name = "Yard"
	_containers(yard)
	_compound(yard)
	Gen.save_scene(yard, ROOT + "districts/yard.tscn")
	yard.free()

	var boats := Node3D.new()
	boats.name = "Boats"
	_boats(boats)
	Gen.save_scene(boats, ROOT + "districts/boats.tscn")
	boats.free()

	var dressing := Node3D.new()
	dressing.name = "Dressing"
	(load("res://tools/maps/terminal/dressing.gd") as GDScript).new().build(dressing)
	Gen.save_scene(dressing, ROOT + "districts/dressing.tscn")
	dressing.free()

	var encounters := Node3D.new()
	encounters.name = "Encounters"
	_encounters(encounters)
	Gen.save_scene(encounters, ROOT + "districts/encounters.tscn")
	encounters.free()

	var zone: Node3D = (load("res://scripts/world/zone_terminal.gd") as GDScript).new()
	zone.name = "ShippingTerminal"
	var sea := PackedVector2Array()
	for p: Vector2 in _sea_outline():
		sea.append(L.w(p))
	zone.sea_outline = sea
	zone.sea_color = L.MAP_SEA
	zone.map_shapes = _map_shapes()
	zone.dev_spawn = Gen.at(L.w3(L.DEV_SPAWN, 0.1), L.DEV_SPAWN_YAW)
	for district in ["ground", "barriers", "buildings", "yard", "boats", "dressing", "encounters"]:
		zone.add_child((load(ROOT + "districts/%s.tscn" % district) as PackedScene).instantiate())
	Gen.save_scene(zone, ROOT + "shipping_terminal.tscn")
	zone.free()
	print("BUILD terminal ", "FAILED" if failed else "done")
	get_tree().quit(1 if failed else 0)

func _problem(text: String) -> void:
	failed = true
	push_error("BUILD " + text)

# ------------------------------------------------------------------ polygons

static func _poly(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(p)
	return out

static func _box_poly(r: Array) -> PackedVector2Array:
	return _poly([Vector2(r[0], r[1]), Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[3])])

## Adds a flat polygon given in sketch pixels at height `y`, facing up.
func _flat(mk: MeshKit, mat: String, px: PackedVector2Array, y: float) -> void:
	var tris := Geometry2D.triangulate_polygon(px)
	if tris.is_empty():
		_problem("cannot triangulate a %s polygon %s" % [mat, px])
	for i in range(0, tris.size(), 3):
		mk.poly(mat, [L.w3(px[tris[i]], y), L.w3(px[tris[i + 1]], y), L.w3(px[tris[i + 2]], y)], Vector3.UP)

## Saves `mk` as a baked mesh without materials and adds it as a MapMesh.
func _mesh(parent: Node3D, mk: MeshKit, node_name: String, casts := false) -> ArrayMesh:
	var mesh := mk.build()
	# The faces are read before the materials are cleared, for collision.
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, null)
	var path := ROOT + "meshes/terminal_%s.res" % node_name.to_snake_case()
	if ResourceSaver.save(mesh, path) != OK:
		_problem("cannot save " + path)
	mesh.take_over_path(path)
	var mi := MeshInstance3D.new()
	mi.set_script(load(Gen.MAP + "map_mesh.gd"))
	mi.mesh = mesh
	if not casts:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Gen.node(parent, mi, node_name)
	return mesh

func _body(parent: Node3D, node_name: String, surface: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("surface", surface)
	body.set_meta("pen_resist", 9999.0)
	body.set_meta("thickness", 0.2)
	Gen.node(parent, body, node_name)
	return body

## Walkable collision that follows a mesh exactly.
func _surface_body(parent: Node3D, node_name: String, surface: String, mesh: ArrayMesh) -> void:
	var body := _body(parent, node_name, surface)
	body.add_to_group(MapRiverTerrain.GROUND_GROUP, true)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(mesh.get_faces())
	var cs := CollisionShape3D.new()
	cs.shape = shape
	Gen.node(body, cs, "Faces")

func _collision_box(body: StaticBody3D, node_name: String, xf: Transform3D, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.transform = xf
	Gen.node(body, cs, node_name)

# ------------------------------------------------------------------ ground

func _land(parent: Node3D) -> void:
	var west: float = L.BOUNDS[0] - L.APRON
	var east: float = L.BOUNDS[2] + L.APRON
	var north: float = L.BOUNDS[1] - L.APRON
	var grass := MeshKit.new()
	_flat(grass, L.GRASS_MATERIAL, _box_poly([west, north, east, L.GRASS_SOUTH]), 0.0)
	_surface_body(parent, "GrassBody", "grass", _mesh(parent, grass, "Grass"))
	var points: Array = [Vector2(west, L.GRASS_SOUTH), Vector2(east, L.GRASS_SOUTH)]
	var coast := L.coast()
	coast.reverse()
	points.append_array(coast)
	var paving := MeshKit.new()
	_flat(paving, L.PAVEMENT_MATERIAL, _poly(points), 0.0)
	_surface_body(parent, "PavementBody", "concrete", _mesh(parent, paving, "Pavement"))

## The road polygons in sketch pixels, clipped against each other so none overlap.
func _road_pieces() -> Array:
	var shapes: Array = []
	for key: String in L.ROADS:
		shapes.append(_box_poly(L.ROADS[key]))
	var loop := Geometry2D.offset_polyline(_poly(L.SOUTH_LOOP), L.SOUTH_LOOP_WIDTH * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT)
	if loop.size() != 1:
		_problem("the south loop did not make a single outline (%d)" % loop.size())
	shapes.append_array(loop)
	var done: Array = []
	var out: Array = []
	for shape: PackedVector2Array in shapes:
		var parts: Array = [shape]
		for earlier: PackedVector2Array in done:
			var next: Array = []
			for part: PackedVector2Array in parts:
				for cut: PackedVector2Array in Geometry2D.clip_polygons(part, earlier):
					if Geometry2D.is_polygon_clockwise(cut):
						_problem("clipping roads left a hole; reorder ROADS")
					elif _area(cut) > 1.0:
						next.append(cut)
			parts = next
		out.append_array(parts)
		done.append(shape)
	return out

static func _area(p: PackedVector2Array) -> float:
	var sum := 0.0
	for i in p.size():
		sum += p[i].cross(p[(i + 1) % p.size()])
	return absf(sum) * 0.5

func _roads(parent: Node3D) -> void:
	var mk := MeshKit.new()
	for piece: PackedVector2Array in _road_pieces():
		_flat(mk, L.ROAD_MATERIAL, piece, L.ROAD_M)
	_surface_body(parent, "RoadBody", "concrete", _mesh(parent, mk, "Roads"))

func _paint(parent: Node3D) -> void:
	var mk := MeshKit.new()
	for line: Array in L.LINES:
		var a := L.w(line[1])
		var b := L.w(line[2])
		var dir := (b - a).normalized()
		var side := dir.orthogonal() * L.LINE_WIDTH_M * 0.5
		var at := 0.0
		while at < a.distance_to(b):
			var p := a + dir * at
			var q := a + dir * minf(at + L.DASH_M, a.distance_to(b))
			var corners := []
			for c: Vector2 in [p + side, q + side, q - side, p - side]:
				corners.append(Vector3(c.x, L.PAINT_M, c.y))
			mk.poly(line[0], corners, Vector3.UP)
			at += L.DASH_M + L.GAP_M
	_mesh(parent, mk, "RoadPaint")

# ------------------------------------------------------------------ sea

## Everything south of the coastline, in sketch pixels.
func _sea_outline() -> Array:
	var out: Array = L.coast()
	var south: float = L.BOUNDS[3] + L.APRON
	out.append(Vector2(L.BOUNDS[2] + L.APRON, south))
	out.append(Vector2(L.BOUNDS[0] - L.APRON, south))
	return out

func _sea(parent: Node3D) -> void:
	var coast := L.coast()
	# The quay face, from the pavement down to the seabed.
	var quay := MeshKit.new()
	var wall := _body(parent, "QuayBody", "concrete")
	for i in coast.size() - 1:
		var a := L.w3(coast[i])
		var b := L.w3(coast[i + 1])
		var along := (b - a).normalized()
		# The coast runs west to east, so this points out over the water (south).
		var out := along.cross(Vector3.UP)
		var down := Vector3(0, L.SEABED_M, 0)
		quay.quad(L.QUAY_MATERIAL, a, b, b + down, a + down, out)
		# The box sits on the land side, its face on the coastline and its top just under
		# the pavement.
		var top := -0.005
		var tall: float = top - L.SEABED_M
		var mid := (a + b) * 0.5 - out * QUAY_THICK * 0.5 + Vector3(0, top - tall * 0.5, 0)
		var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		_collision_box(wall, "Wall%d" % i, Transform3D(basis, mid), Vector3(a.distance_to(b), tall, QUAY_THICK))
	_mesh(parent, quay, "Quay", true)

	var south: float = L.BOUNDS[3] + L.APRON
	var seabed := MeshKit.new()
	_flat(seabed, L.SEABED_MATERIAL, _poly(_sea_outline()), L.SEABED_M)
	_mesh(parent, seabed, "Seabed")
	var north: float = coast.map(func(p): return p.y).min()
	var span := L.rect([L.BOUNDS[0] - L.APRON, north, L.BOUNDS[2] + L.APRON, south])
	var centre := Vector3(span.get_center().x, 0, span.get_center().y)
	var bed := _body(parent, "SeabedBody", "dirt")
	_collision_box(bed, "Floor", Transform3D(Basis.IDENTITY, centre + Vector3(0, L.SEABED_M - QUAY_THICK * 0.5, 0)), Vector3(span.size.x, QUAY_THICK, span.size.y))

	# One sheet of water. Where it runs on under the pavement it is out of sight and,
	# being below the ground, out of reach.
	Gen.piece(parent, "map_water", "Water", Transform3D(Basis.IDENTITY, centre + Vector3(0, L.WATER_LEVEL_M, 0)),
		{"size": span.size, "depth": L.WATER_LEVEL_M - L.SEABED_M})

func _ladders(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Ladders")
	var coast := L.coast()
	for n in L.LADDERS.size():
		var at: Vector2 = L.LADDERS[n]
		var found := false
		for i in coast.size() - 1:
			if Geometry2D.get_closest_point_to_segment(at, coast[i], coast[i + 1]).distance_to(at) > 1.0:
				continue
			var along := (L.w3(coast[i + 1]) - L.w3(coast[i])).normalized()
			var out := along.cross(Vector3.UP)
			var basis := Basis(Vector3.UP.cross(out), Vector3.UP, out)
			Gen.piece(holder, "map_ladder", "Ladder%d" % (n + 1), Transform3D(basis, L.w3(at)), {"drop": L.LADDER_DROP_M})
			found = true
			break
		if not found:
			_problem("ladder at %s is not on the coastline" % at)

# ------------------------------------------------------------------ raid map

func _region(parent: Node3D, node_name: String, type: String, r: Rect2, title := "", color := Color.WHITE) -> void:
	var c := r.get_center()
	Gen.piece(parent, "map_region", node_name, Transform3D(Basis.IDENTITY, Vector3(c.x, 0, c.y)),
		{"type": type, "size": r.size, "title": title, "color": color})

func _raid_map(parent: Node3D) -> void:
	var holder := Gen.group(parent, "RaidMap")
	_region(holder, "Forest", "area", L.rect([L.BOUNDS[0], L.BOUNDS[1], L.BOUNDS[2], L.GRASS_SOUTH]), "North Forest", L.MAP_FOREST)
	_region(holder, "Port", "area", L.rect([L.BOUNDS[0], L.GRASS_SOUTH, L.BOUNDS[2], L.COAST[-1].y]), "Port", L.MAP_PORT)
	_region(holder, "PortSouthWest", "area", L.rect([L.BOUNDS[0], L.COAST[-1].y, L.COAST[1].x, L.COAST[0].y]), "Port", L.MAP_PORT)
	for key: String in L.ROADS:
		var parts := _map_road_parts(key)
		for i in parts.size():
			_region(holder, key if parts.size() == 1 else "%s%d" % [key, i + 1], "road", L.rect(parts[i]))
	var points := PackedVector2Array()
	for p: Vector2 in L.SOUTH_LOOP:
		points.append(L.w(p))
	Gen.piece(holder, "map_path", "SouthLoop", Transform3D.IDENTITY,
		{"points": points, "width": L.SOUTH_LOOP_WIDTH * L.METERS_PER_PIXEL})

## The rectangles a road is drawn as on the raid map. The map draws roads over barriers,
## so the highway is drawn only between the pile-ups, and streets have a gap where the
## east fence crosses them.
func _map_road_parts(key: String) -> Array:
	var r: Array = L.ROADS[key]
	if key == "Highway":
		return [[L.MAP_HIGHWAY_X[0], r[1], L.MAP_HIGHWAY_X[1], r[3]]]
	if r[0] < L.EAST_FENCE_X and r[2] > L.EAST_FENCE_X and r[1] > L.NORTH_FENCE_Y and r[3] < L.EAST_FENCE_SOUTH:
		return [[r[0], r[1], L.EAST_FENCE_X - L.MAP_FENCE_GAP, r[3]], [L.EAST_FENCE_X + L.MAP_FENCE_GAP, r[1], r[2], r[3]]]
	return [r]

## Barriers on the raid map: the tree border filled, the rest as lines.
func _map_shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in L.TREE_BANDS:
		out.append({"points": _world(_band(key)), "width": 1.0, "color": L.MAP_TREES, "filled": true})
	for f: Array in L.fences():
		out.append({"points": _world([f[1], f[2]]), "width": 1.5, "color": L.MAP_FENCE, "filled": false})
	out.append({"points": _world(Array(L.train_curve(6))), "width": L.TRAIN_WIDTH_M + 1.0, "color": L.MAP_TRAIN, "filled": false})
	for key: String in L.CAR_ROWS:
		out.append({"points": _world(L.CAR_ROWS[key]), "width": L.CAR_ROW_WIDTH_M + 1.0, "color": L.MAP_CARS, "filled": false})
	var centre := _centre(L.BASE)
	var half := L.BASE_SIZE_M * 0.5
	out.append({"points": PackedVector2Array([Vector2(centre.x - half.x, centre.z - half.y), Vector2(centre.x + half.x, centre.z - half.y), Vector2(centre.x + half.x, centre.z + half.y), Vector2(centre.x - half.x, centre.z + half.y)]),
		"width": 1.0, "color": L.MAP_BASE, "filled": true})
	return out

static func _world(px: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in px:
		out.append(L.w(p))
	return out

# ------------------------------------------------------------------ barrier pieces

## An upright prism over the plan quad `plan` (world x, z) from y0 to y1: collision on
## `body`, and drawn in `mat` unless `mk` is null.
func _prism(mk: MeshKit, body: StaticBody3D, node_name: String, mat: String, plan: PackedVector2Array, y0: float, y1: float) -> void:
	var points := PackedVector3Array()
	for p in plan:
		points.append(Vector3(p.x, y0, p.y))
		points.append(Vector3(p.x, y1, p.y))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var cs := CollisionShape3D.new()
	cs.shape = shape
	Gen.node(body, cs, node_name)
	if mk != null:
		_extrude(mk, mat, plan, y0, y1)

## Draws the sides and top of any simple plan polygon (world x, z).
func _extrude(mk: MeshKit, mat: String, plan: PackedVector2Array, y0: float, y1: float) -> void:
	var tris := Geometry2D.triangulate_polygon(plan)
	if tris.is_empty():
		_problem("cannot triangulate a %s slab at %s" % [mat, plan[0]])
		return
	for i in range(0, tris.size(), 3):
		var top := []
		for k in 3:
			top.append(Vector3(plan[tris[i + k]].x, y1, plan[tris[i + k]].y))
		mk.poly(mat, top, Vector3.UP)
	var turn := 0.0
	for i in plan.size():
		turn += plan[i].cross(plan[(i + 1) % plan.size()])
	for i in plan.size():
		var a := plan[i]
		var b := plan[(i + 1) % plan.size()]
		var d := (b - a).normalized()
		var n := Vector2(d.y, -d.x) * signf(turn)
		mk.quad(mat, Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), Vector3(n.x, 0, n.y))

## The plan quad of a straight block from a to b (world x, z), `width` across.
static func _bar(a: Vector2, b: Vector2, width: float) -> PackedVector2Array:
	var side := (b - a).normalized().orthogonal() * width * 0.5
	return PackedVector2Array([a + side, b + side, b - side, a - side])

static func _rect_plan(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

func _barrier_body(parent: Node3D, node_name: String, surface: String, pen := 9999.0) -> StaticBody3D:
	var body := _body(parent, node_name, surface)
	body.set_meta("pen_resist", pen)
	return body

## True south of the coastline, in sketch pixels.
static func _at_sea(px: Vector2) -> bool:
	var coast := L.coast()
	for i in coast.size() - 1:
		if px.x >= coast[i].x and px.x <= coast[i + 1].x:
			return px.y > lerpf(coast[i].y, coast[i + 1].y, inverse_lerp(coast[i].x, coast[i + 1].x, px.x))
	return false

# ------------------------------------------------------------------ fences and gate

func _fences(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Fences")
	var skirt := MeshKit.new()
	var below := _barrier_body(parent, "FenceSkirtBody", "metal", 0.0)
	for f: Array in L.fences():
		var a := L.w3(f[1])
		var b := L.w3(f[2])
		var yaw := -rad_to_deg(Vector2(b.x - a.x, b.z - a.z).angle())
		var runs := ceili(a.distance_to(b) / L.FENCE_RUN_M)
		for i in runs:
			Gen.piece(holder, "map_fence", "%s%d" % [f[0], i + 1], Gen.at(a.lerp(b, float(i) / runs), yaw),
				{"length": a.distance_to(b) / runs, "height": L.FENCE_HEIGHT_M})
		# Where a fence runs out over the water it also reaches down to the seabed, so
		# nobody passes beneath it.
		for k in 401:
			var px: Vector2 = (f[1] as Vector2).lerp(f[2], k / 400.0)
			if _at_sea(px):
				var p := L.w(px)
				var q := L.w(f[2])
				_prism(null, below, f[0] + "Under", "", _bar(p, q, 0.2), L.SEABED_M, 0.0)
				_extrude(skirt, "chainlink", _bar(p, q, 0.02), L.WATER_LEVEL_M - 0.8, -0.01)
				break
	_mesh(parent, skirt, "FenceSkirt")

func _gate(parent: Node3D) -> void:
	var mk := MeshKit.new()
	var body := _barrier_body(parent, "GateBody", "concrete")
	for i in L.GATE_POSTS.size():
		_prism(mk, body, "Post%d" % (i + 1), L.GATE_POST_MATERIAL, _rect_plan(L.rect(L.GATE_POSTS[i])), -0.05, L.GATE_HEIGHT_M)
	# The beam sinks a little into the posts, so no two faces share a plane.
	var bottom: float = L.GATE_HEIGHT_M - 0.1
	var beam := L.rect(L.GATE_BEAM).grow_individual(-0.05, 0.0, -0.05, 0.0)
	_prism(mk, body, "Beam", L.GATE_BEAM_MATERIAL, _rect_plan(beam), bottom, bottom + L.GATE_BEAM_M)
	_mesh(parent, mk, "CustomsGate", true)

# ------------------------------------------------------------------ train and wrecks

func _train(parent: Node3D) -> void:
	var curve := Curve2D.new()
	curve.bake_interval = 0.25
	for p in _world(Array(L.train_curve())):
		curve.add_point(p)
	var total := curve.get_baked_length()
	var mk := MeshKit.new()
	var body := _barrier_body(parent, "TrainBody", "metal")
	var s := 0.0
	var n := 0
	# The track under the train, as far as the quay.
	var shore := 0.0
	while shore < total and not _at_sea(curve.sample_baked(shore) / L.METERS_PER_PIXEL + L.ORIGIN):
		shore += 0.5
	Stock.track(mk, curve, 0.0, shore - 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3302
	while s < total - 0.01:
		var end := minf(s + L.TRAIN_CAR_M, total)
		# No stub of a car at the end: the last one runs on instead.
		if total - end < L.TRAIN_CAR_M * 0.4:
			end = total
		n += 1
		var a := curve.sample_baked(s)
		var b := curve.sample_baked(end)
		_wagon(body, "Car%d" % n, a, b, L.TRAIN_WIDTH_M, L.TRAIN_HEIGHT_M)
		# The locomotive led the way south and hangs off the quay. (The north end is hidden
		# in the tree border.)
		var kind: String = "locomotive" if end >= total else Stock.KINDS[(n - 1) % Stock.KINDS.size()]
		# Derailed: every car sits a little off true, a few of them badly.
		var lean := deg_to_rad(rng.randf_range(-1.2, 1.2) if n % 3 != 0 else rng.randf_range(3.5, 5.0) * (1.0 if n % 2 == 0 else -1.0))
		var yaw := deg_to_rad(rng.randf_range(-1.0, 1.0))
		var length := a.distance_to(b)
		# A locomotive's cab is at its -x end, and this one faced down the line.
		var turn := PI if kind == "locomotive" else 0.0
		mk.push(Stock.frame(a, b, 0.0) * Transform3D(Basis.from_euler(Vector3(lean, yaw + turn, 0))))
		Stock.car(mk, kind, length, n)
		mk.pop()
		# The car that ran off the quay rests on one that went in before it.
		if _at_sea(b / L.METERS_PER_PIXEL + L.ORIGIN):
			mk.push(Stock.frame(a.lerp(b, 0.45), b + (b - a) * 0.05, -4.4) * Transform3D(Basis.from_euler(Vector3(deg_to_rad(9.0), deg_to_rad(5.0), 0))))
			Stock.car(mk, "boxcar", length * 0.55, n + 1, false)
			mk.pop()
		if end < total:
			var c0 := curve.sample_baked(end - 0.5)
			var c1 := curve.sample_baked(end + L.COUPLER_M + 0.5)
			_wagon(body, "Coupler%d" % n, c0, c1, L.COUPLER_WIDTH_M, L.BARRIER_MIN_M)
			mk.push(Stock.frame(curve.sample_baked(end), curve.sample_baked(end + L.COUPLER_M), 0.0))
			Stock.wreckage(mk, L.COUPLER_M, n)
			mk.pop()
		s = end + L.COUPLER_M
	_mesh(parent, mk, "Train", true)

## The solid block behind one car or coupler of the train. Over the water it reaches the
## seabed, so nobody swims under.
func _wagon(body: StaticBody3D, node_name: String, a: Vector2, b: Vector2, width: float, height: float) -> void:
	var wet := _at_sea(a / L.METERS_PER_PIXEL + L.ORIGIN) or _at_sea(b / L.METERS_PER_PIXEL + L.ORIGIN)
	_prism(null, body, node_name, "", _bar(a, b, width), L.SEABED_M if wet else -0.05, height)

func _car_rows(parent: Node3D) -> void:
	var mk := MeshKit.new()
	var body := _barrier_body(parent, "CarsBody", "metal", 30.0)
	var painted := 0
	for key: String in L.CAR_ROWS:
		var a := L.w(L.CAR_ROWS[key][0])
		var b := L.w(L.CAR_ROWS[key][1])
		var dir := (b - a).normalized()
		a -= dir * L.CAR_OVERSHOOT_M
		b += dir * L.CAR_OVERSHOOT_M
		var count := ceili(a.distance_to(b) / L.CAR_LENGTH_M)
		for i in count:
			# Every other block is a little narrower and taller, so each reads as a wreck.
			var odd := i % 2
			_prism(null, body, "%s%d" % [key, i + 1], L.CAR_MATERIALS[painted % L.CAR_MATERIALS.size()],
				_bar(a.lerp(b, float(i) / count), a.lerp(b, float(i + 1) / count), L.CAR_ROW_WIDTH_M - 0.25 * odd),
				-0.05, L.CAR_ROW_HEIGHT_M + 0.15 * odd)
			painted += 1
	# Collision only: dressing.gd heaps real wrecks over the blocks.

# ------------------------------------------------------------------ tree border and map edge

## The edges of a band joined into one line, in sketch pixels.
static func _band_line(key: String) -> Array:
	var out: Array = []
	for edge: String in L.TREE_BANDS[key].edges:
		for p: Vector2 in L.TREE_EDGES[edge]:
			if out.is_empty() or not (out[-1] as Vector2).is_equal_approx(p):
				out.append(p)
	return out

## A band's whole outline in sketch pixels.
static func _band(key: String) -> Array:
	var out := _band_line(key)
	out.append_array(L.TREE_BANDS[key].outer)
	return out

## The unit normal to the left of a to b, seen from above (x east, z south).
static func _left(a: Vector2, b: Vector2) -> Vector2:
	var d := (b - a).normalized()
	return Vector2(d.y, -d.x)

func _trees(parent: Node3D) -> void:
	var mk := MeshKit.new()
	var body := _barrier_body(parent, "TreeBody", "wood")
	for key: String in L.TREE_BANDS:
		_extrude(mk, L.TREE_MATERIAL, _world(_band(key)), 0.0, L.TREE_HEIGHT_M)
		# Collision is a mitred strip behind the edge the player meets, with no gaps at
		# the bends.
		var line := _world(_band_line(key))
		var back := PackedVector2Array()
		for i in line.size():
			var before := _left(line[i - 1], line[i]) if i > 0 else Vector2.ZERO
			var after := _left(line[i], line[i + 1]) if i < line.size() - 1 else Vector2.ZERO
			var mitre := (before + after).normalized()
			var one := after if before == Vector2.ZERO else before
			back.append(line[i] + mitre * L.TREE_THICK_M / maxf(mitre.dot(one), 0.35))
		for i in line.size() - 1:
			_prism(null, body, "%s%d" % [key, i], "", PackedVector2Array([line[i], line[i + 1], back[i + 1], back[i]]), -0.05, L.TREE_HEIGHT_M)
	_mesh(parent, mk, "TreeBorder", true)

## The invisible wall round the play bounds, on land and water.
func _bounds_wall(parent: Node3D) -> void:
	var body := _barrier_body(parent, "Bounds", "concrete")
	var b := L.rect(L.BOUNDS)
	var t: float = L.WALL_THICK_M
	var bottom: float = L.SEABED_M - 1.0
	var tall: float = L.WALL_TOP_M - bottom
	var sides := {
		"North": Rect2(b.position.x - t, b.position.y - t, b.size.x + t * 2.0, t),
		"South": Rect2(b.position.x - t, b.end.y, b.size.x + t * 2.0, t),
		"West": Rect2(b.position.x - t, b.position.y, t, b.size.y),
		"East": Rect2(b.end.x, b.position.y, t, b.size.y),
	}
	for key: String in sides:
		var r: Rect2 = sides[key]
		var c := r.get_center()
		_collision_box(body, key, Transform3D(Basis.IDENTITY, Vector3(c.x, bottom + tall * 0.5, c.y)), Vector3(r.size.x, tall, r.size.y))


# ================================================================== stage 3

## Where a plan rectangle's centre is in the world.
static func _centre(r: Array) -> Vector3:
	return L.w3(Vector2((r[0] + r[2]) * 0.5, (r[1] + r[3]) * 0.5))

func _buildings(parent: Node3D) -> void:
	var warned := 0
	for key: String in L.BUILDINGS:
		var spec: Dictionary = Specs.finish(key, (Specs.BUILDINGS[key] as Dictionary).duplicate(true))
		var b: RefCounted = Shells.new()
		b.out_root = ROOT
		b.build(key, spec)
		for w: String in b.warnings:
			warned += 1
			if not quiet:
				print("  building: ", w)
		var inst: Node3D = (load(ROOT + "buildings/%s.tscn" % key) as PackedScene).instantiate()
		inst.name = key.to_pascal_case()
		inst.transform = Gen.at(_centre(L.BUILDINGS[key]))
		parent.add_child(inst)
	for key: String in L.BASE_BUILDINGS:
		var spec: Dictionary = Specs.finish(key, (Specs.BUILDINGS[key] as Dictionary).duplicate(true))
		var b: RefCounted = Shells.new()
		b.out_root = ROOT
		b.build(key, spec)
		for w: String in b.warnings:
			warned += 1
			if not quiet:
				print("  building: ", w)
		var inst: Node3D = (load(ROOT + "buildings/%s.tscn" % key) as PackedScene).instantiate()
		inst.name = key.to_pascal_case()
		var off: Vector2 = L.BASE_BUILDINGS[key]
		inst.transform = Gen.at(_centre(L.BASE) + Vector3(off.x, 0, off.y))
		parent.add_child(inst)
	print("BUILD buildings: %d placement warnings" % warned)

# ------------------------------------------------------------------ containers

## Distance in metres from a world point to the nearest barrier (fences, train).
func _barrier_gap(p: Vector2) -> float:
	var best := INF
	for f: Array in L.fences():
		var a := L.w(f[1])
		var b := L.w(f[2])
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) - 0.2)
	var train := _world(Array(L.train_curve(6)))
	for i in train.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, train[i], train[i + 1]).distance_to(p) - L.TRAIN_WIDTH_M * 0.5)
	return best

## Containers stacked in a block: touching pairs of rows with an aisle between pairs.
## Returns [world position (x, z), yaw, stack height, the yaws that would turn its doors to
## an end of its run] for each stack.
func _container_stacks(r: Rect2, along_x: bool, rng: RandomNumberGenerator, max_h := 3) -> Array:
	var length := r.size.x if along_x else r.size.y
	var width := r.size.y if along_x else r.size.x
	var cl: float = L.CONTAINER_LENGTH_M
	var cw: float = L.CONTAINER_WIDTH_M
	var us: Array = []
	var u := 0.0
	var n := 0
	while u + cl <= length:
		us.append(u + cl * 0.5)
		u += cl + 0.12
		n += 1
		if n % L.CONTAINER_RUN == 0:
			u += L.CONTAINER_CROSS_M
	var used: float = us[-1] + cl * 0.5
	var shift := (length - used) * 0.5
	var pair := cw * 2.0 + L.CONTAINER_PAIR_GAP_M
	var pitch: float = pair + L.CONTAINER_AISLE_M
	var pairs := int((width + L.CONTAINER_AISLE_M) / pitch)
	var vshift := (width - (pairs * pitch - L.CONTAINER_AISLE_M)) * 0.5
	var out: Array = []
	for k in pairs:
		for row in 2:
			var v := vshift + k * pitch + cw * 0.5 + row * (cw + L.CONTAINER_PAIR_GAP_M)
			for j in us.size():
				var uc: float = us[j]
				var at := r.position + (Vector2(uc + shift, v) if along_x else Vector2(v, uc + shift))
				var roll := rng.randf()
				# The container's doors are at local +Z.
				var ends: Array = []
				if j % L.CONTAINER_RUN == 0:
					ends.append(-90.0 if along_x else 180.0)
				if j % L.CONTAINER_RUN == L.CONTAINER_RUN - 1 or j == us.size() - 1:
					ends.append(90.0 if along_x else 0.0)
				out.append([at, 90.0 if along_x else 0.0, mini(max_h, 1 if roll < 0.4 else (2 if roll < 0.85 else 3)), ends])
	return out

## `open` maps a stack's index to the yaw of the walk-in container that takes its ground
## tier; _open_containers places that one.
func _stack_props(holder: Node3D, prefix: String, stacks: Array, rng: RandomNumberGenerator, base_y: float, open := {}) -> int:
	var count := 0
	for i in stacks.size():
		var s: Array = stacks[i]
		var at: Vector2 = s[0]
		var yaw: float = s[1] + rng.randf_range(-0.5, 0.5)
		for h in int(s[2]):
			var kind: String = L.CONTAINER_VARIANTS[rng.randi() % L.CONTAINER_VARIANTS.size()]
			var turn := 180.0 if rng.randf() < 0.5 else 0.0
			if h == 0 and open.has(i):
				continue
			Gen.piece(holder, "map_prop", "%s%d_%d" % [prefix, i, h], Gen.at(Vector3(at.x, base_y + h * L.CONTAINER_HEIGHT_M, at.y), yaw + turn), {"kind": kind})
			count += 1
	return count

func _containers(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var open_rng := RandomNumberGenerator.new()
	open_rng.seed = 515
	var meshes := {}
	var total := 0
	var opened := 0
	var dropped := 0
	for key: String in L.CONTAINER_BLOCKS:
		var def: Array = L.CONTAINER_BLOCKS[key]
		var stacks := _container_stacks(L.rect(def[0]), def[1], rng)
		# A stack that a player on its roof could step from onto a barrier is left out.
		var keep: Array = []
		for s: Array in stacks:
			if _barrier_gap(s[0]) - L.CONTAINER_LENGTH_M * 0.5 < L.CONTAINER_NEAR_BARRIER_M * 0.6:
				dropped += 1
			else:
				keep.append(s)
		var open := _pick_open(keep, open_rng)
		var holder := Gen.group(parent, key)
		total += _stack_props(holder, key, keep, rng, 0.0, open)
		opened += _open_containers(holder, key, keep, open, open_rng, meshes)
	print("BUILD containers: %d closed, %d open, %d stacks left out near barriers" % [total, opened, dropped])

## About one run end in five stands open.
func _pick_open(stacks: Array, rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	for i in stacks.size():
		var ends: Array = stacks[i][3]
		if ends.is_empty() or rng.randf() > OPEN_SHARE:
			continue
		var yaw: float = ends[rng.randi() % ends.size()]
		# Two open side by side, or face to face across a cross aisle, would swing their
		# doors into each other and pinch the way through.
		var clear := true
		var door := _door_front(stacks[i][0], yaw)
		for k: int in out:
			clear = clear and (stacks[k][0] as Vector2).distance_to(stacks[i][0]) > 4.0 and _door_front(stacks[k][0], out[k]).distance_to(door) > 3.5
		if clear:
			out[i] = yaw
	return out

## Just outside the doors of a container at `at` turned to `yaw`.
static func _door_front(at: Vector2, yaw: float) -> Vector2:
	return at + Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw))) * (L.CONTAINER_LENGTH_M * 0.5 + 0.6)

## The walk-in containers of one block, each with something worth walking in for.
func _open_containers(holder: Node3D, prefix: String, stacks: Array, open: Dictionary, rng: RandomNumberGenerator, meshes: Dictionary) -> int:
	var n := 0
	for i: int in open:
		n += 1
		var at: Vector2 = stacks[i][0]
		var xf := Gen.at(Vector3(at.x, 0.0, at.y), open[i])
		var paint: String = Box.PAINTS[rng.randi() % Box.PAINTS.size()]
		var id := "%sOpen%d" % [prefix, n]
		# One baked shell per paint, shared by every container that wears it.
		if not meshes.has(paint):
			var mk := MeshKit.new()
			Box.draw(mk, paint)
			meshes[paint] = _mesh(holder, mk, "OpenBox" + paint.to_pascal_case(), true)
			var first := holder.get_child(holder.get_child_count() - 1) as Node3D
			first.name = id + "Shell"
			first.transform = xf
		else:
			var mi := MeshInstance3D.new()
			mi.set_script(load(Gen.MAP + "map_mesh.gd"))
			mi.mesh = meshes[paint]
			mi.transform = xf
			Gen.node(holder, mi, id + "Shell")
		var body := _barrier_body(holder, id + "Body", "metal", 30.0)
		body.transform = xf
		var k := 0
		for b: Array in Box.boxes():
			k += 1
			var shape := BoxShape3D.new()
			shape.size = b[1]
			var cs := CollisionShape3D.new()
			cs.shape = shape
			cs.transform = b[0]
			Gen.node(body, cs, "Box%d" % k)
		# The find at the back, now and then a second beside it, and something dropped.
		_cargo(holder, id + "Cargo", xf * Gen.at(Vector3(rng.randf_range(-0.2, 0.2), 0.04, -2.15), rng.randf_range(-12.0, 12.0)), Box.pick(rng))
		if rng.randf() < 0.35:
			_cargo(holder, id + "Second", xf * Gen.at(Vector3(-0.55, 0.04, -0.6), 90.0 + rng.randf_range(-8.0, 8.0)), Box.pick(rng))
		elif rng.randf() < 0.6:
			Gen.piece(holder, "map_prop", id + "Pallet", xf * Gen.at(Vector3(-0.45, 0.04, -0.7), 90.0), {"kind": "pallet", "solid": false})
		for j in 1 + int(rng.randf() < 0.5):
			Gen.piece(holder, "map_loose", "%sLoose%d" % [id, j], xf * Gen.at(Vector3(rng.randf_range(0.15, 0.75), 0.08, rng.randf_range(-1.0, 2.2) - j * 0.5)),
				{"item": Box.LOOSE[rng.randi() % Box.LOOSE.size()], "chance": 0.75})
	return n

func _cargo(holder: Node3D, node_name: String, xf: Transform3D, cargo: Array) -> void:
	Gen.piece(holder, "map_container", node_name, xf, {"kind": cargo[0], "label": cargo[1], "table": cargo[2]})

# ------------------------------------------------------------------ boats

## A boat's outline in world metres: a stadium, north edge going east first.
func _stadium(rect: Array, per_end := 14) -> PackedVector2Array:
	var r := L.rect(rect)
	var radius := r.size.y * 0.5
	var out := PackedVector2Array()
	var cy := r.position.y + radius
	var ex := r.end.x - radius
	var wx := r.position.x + radius
	out.append(Vector2(wx, r.position.y))
	out.append(Vector2(ex, r.position.y))
	for i in range(1, per_end):
		var a := -PI * 0.5 + PI * i / per_end
		out.append(Vector2(ex + cos(a) * radius, cy + sin(a) * radius))
	out.append(Vector2(ex, r.end.y))
	out.append(Vector2(wx, r.end.y))
	for i in range(1, per_end):
		var a := PI * 0.5 + PI * i / per_end
		out.append(Vector2(wx + cos(a) * radius, cy + sin(a) * radius))
	return out

func _boat_rect(key: String) -> Rect2:
	return L.rect(L.BOATS[key])

func _boats(parent: Node3D) -> void:
	for key: String in L.BOATS:
		_hull(Gen.group(parent, key), key)
	for key: String in L.RAMPS:
		_ramp(Gen.group(parent, "Ramps"), key)
	_boat_fittings(parent)

func _hull(holder: Node3D, key: String) -> void:
	var plan := _stadium(L.BOATS[key])
	var mk := MeshKit.new()
	var body := _barrier_body(holder, key + "Body", "metal")
	# The hull reaches the seabed for collision so nothing can swim under, but is drawn
	# only a little below the waterline.
	_prism(null, body, "Hull", "", plan, L.SEABED_M, L.DECK_M)
	_extrude(mk, L.HULL_MATERIAL, plan, L.HULL_BOTTOM_M, L.DECK_M - 0.02)
	var inset := Geometry2D.offset_polygon(plan, -0.25, Geometry2D.JOIN_ROUND)
	if inset.size() == 1:
		_extrude(mk, L.DECK_MATERIAL, inset[0], L.DECK_M - 0.02, L.DECK_M)
	# Bulwark along the edge, open where a ramp lands and, on the east boat, replaced by
	# stacked cargo along the north edge.
	var rail_body := _barrier_body(holder, key + "RailBody", "metal", 30.0)
	var boat := _boat_rect(key)
	var gaps: Array = []
	for rk: String in L.RAMPS:
		if L.RAMPS[rk][0] == key:
			gaps.append(L.w(Vector2(L.RAMPS[rk][1], 0)).x)
	var wall_x0: float = L.w(Vector2(L.EAST_WALL_X, 0)).x
	var count := 0
	var pts := _resample(plan, 2.0)
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var mid := (a + b) * 0.5
		var north := absf(mid.y - boat.position.y) < 0.5
		if north and gaps.any(func(g: float) -> bool: return absf(mid.x - g) < L.RAMP_WIDTH_M * 0.5 + 0.6):
			continue
		var tall := key == "EastBoat" and mid.y < boat.position.y + 6.0 and mid.x > wall_x0 - 1.0
		_prism(mk, rail_body, "Rail%d" % count, "rust" if tall else "metal_galv", _bar(a, b, 0.3 if tall else 0.1), L.DECK_M, L.DECK_M + (L.EAST_WALL_H if tall else L.RAIL_HEIGHT_M))
		count += 1
	_mesh(holder, mk, key + "Hull", true)

## A closed polygon walked at even steps.
static func _resample(poly: PackedVector2Array, step: float) -> Array:
	var out: Array = []
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var n := maxi(1, ceili(a.distance_to(b) / step))
		for k in n:
			out.append(a.lerp(b, float(k) / n))
	return out

func _ramp(parent: Node3D, key: String) -> void:
	var def: Array = L.RAMPS[key]
	var boat := _boat_rect(def[0])
	var x: float = L.w(Vector2(def[1], 0)).x
	var coast_y := 0.0
	for i in L.COAST.size() - 1:
		if def[1] >= L.COAST[i].x and def[1] <= L.COAST[i + 1].x:
			coast_y = L.w(Vector2(0, lerpf(L.COAST[i].y, L.COAST[i + 1].y, inverse_lerp(L.COAST[i].x, L.COAST[i + 1].x, def[1])))).y
	var z0 := coast_y - L.RAMP_LAND_M
	var z1 := boat.position.y + L.RAMP_DECK_M
	var w: float = L.RAMP_WIDTH_M * 0.5
	var top0 := 0.02
	var top1: float = L.DECK_M
	var thick := 0.35
	var mk := MeshKit.new()
	var body := _barrier_body(parent, key + "Body", "metal")
	var pts := PackedVector3Array()
	for side in [-1.0, 1.0]:
		pts.append(Vector3(x + side * w, top0, z0))
		pts.append(Vector3(x + side * w, top0 - thick, z0))
		pts.append(Vector3(x + side * w, top1, z1))
		pts.append(Vector3(x + side * w, top1 - thick, z1))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = shape
	Gen.node(body, cs, "Wedge")
	var a0 := Vector3(x - w, top0, z0)
	var a1 := Vector3(x + w, top0, z0)
	var b1 := Vector3(x + w, top1, z1)
	var b0 := Vector3(x - w, top1, z1)
	mk.quad(L.DECK_MATERIAL, a0, a1, b1, b0, Vector3(0, z1 - z0, -(top1 - top0)).normalized())
	var d := Vector3(0, -thick, 0)
	mk.quad("steel_dark", a0 + d, b0 + d, b1 + d, a1 + d, Vector3.DOWN)
	mk.quad("steel_dark", a0, a0 + d, b0 + d, b0, Vector3.LEFT)
	mk.quad("steel_dark", a1, b1, b1 + d, a1 + d, Vector3.RIGHT)
	mk.quad("steel_dark", b0, b1, b1 + d, b0 + d, Vector3.BACK)
	_mesh(parent, mk, key, true)

## Deckhouses, funnels, cargo and the helipad.
func _boat_fittings(parent: Node3D) -> void:
	var mk := MeshKit.new()
	var body := _barrier_body(parent, "DeckhouseBody", "metal")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var cargo := Gen.group(parent, "Cargo")
	for key: String in L.BOATS:
		var r := _boat_rect(key)
		var cz := r.get_center().y
		var x0 := r.position.x + 3.0
		var d: float = L.DECK_M
		_house(mk, body, key, x0, cz, d)
		var regions: Array = [[-92.0, -72.0], [-52.0, -28.0]] if key == "SouthBoat" else [[138.0, 190.0]]
		var z0: float = r.position.y + 0.9
		var z1: float = r.end.y - 0.9
		if key == "EastBoat":
			z0 = r.position.y + 12.5
		var n := 0
		for reg: Array in regions:
			var stacks := _container_stacks(Rect2(reg[0], z0, reg[1] - reg[0], z1 - z0), true, rng, 2 if key == "EastBoat" else 3)
			n += _stack_props(Gen.group(cargo, key + "Cargo"), "%sBay%d_" % [key, regions.find(reg)], stacks, rng, d)
		print("BUILD ", key, " cargo: ", n, " containers")
	_helipad(mk)
	_mesh(parent, mk, "BoatFittings", true)

## A three-tier deckhouse with a bridge, funnel and mast at the stern.
func _house(mk: MeshKit, body: StaticBody3D, key: String, x0: float, cz: float, d: float) -> void:
	var tiers := [
		["Deck1", x0, x0 + 14.0, cz - 7.0, cz + 7.0, d, d + 3.4, "metal_white"],
		["Deck2", x0 + 1.0, x0 + 11.0, cz - 6.0, cz + 6.0, d + 3.4, d + 6.4, "metal_white"],
		["Bridge", x0 + 2.0, x0 + 9.0, cz - 7.4, cz + 7.4, d + 6.4, d + 8.6, "metal_grey"],
		["Funnel", x0 + 11.2, x0 + 13.6, cz - 1.6, cz + 1.6, d + 3.4, d + 8.0, "rust"],
	]
	for t: Array in tiers:
		var plan := PackedVector2Array([Vector2(t[1], t[3]), Vector2(t[2], t[3]), Vector2(t[2], t[4]), Vector2(t[1], t[4])])
		_prism(mk, body, key + t[0], t[7], plan, t[5], t[6])
	# Funnel band, mast and the dark windows.
	mk.box("metal_black", Vector3(x0 + 12.4, d + 7.7, cz), Vector3(2.5, 0.6, 3.3))
	mk.box("metal_grey", Vector3(x0 + 5.5, d + 10.8, cz), Vector3(0.22, 4.4, 0.22))
	mk.box("metal_grey", Vector3(x0 + 5.5, d + 12.0, cz), Vector3(0.2, 0.2, 3.2))
	for face in [[x0 + 14.03, d + 1.7, cz, 12.6, 1.0, 1.0], [x0 + 10.53, d + 4.9, cz, 10.4, 1.0, 1.0], [x0 + 9.03, d + 7.5, cz, 13.6, 1.1, 1.0]]:
		for i in int(face[3] / 2.2):
			var z: float = face[2] - face[3] * 0.5 + 1.1 + i * 2.2
			mk.box("glass_dirty", Vector3(face[0], face[1], z), Vector3(0.06, face[4], 1.5))
	mk.box("metal_olive", Vector3(x0 + 14.03, d + 1.05, cz + 4.0), Vector3(0.08, 2.1, 1.2))
	mk.box("metal_olive", Vector3(x0 + 14.03, d + 1.05, cz - 4.0), Vector3(0.08, 2.1, 1.2))
	mk.box("rust", Vector3(x0 + 7.0, d + 9.2, cz + 7.5), Vector3(5.0, 0.2, 0.2))
	mk.box("rust", Vector3(x0 + 7.0, d + 9.2, cz - 7.5), Vector3(5.0, 0.2, 0.2))

## The helipad's painted disc on the east boat.
func _helipad(mk: MeshKit) -> void:
	var c := L.w(L.HELIPAD)
	var rad: float = L.HELIPAD_RADIUS_M
	var y: float = L.DECK_M + 0.03
	for ring in [[rad, "concrete_dark", 0.0], [rad - 0.35, "paint_white", 0.012], [rad - 0.7, "concrete_dark", 0.024]]:
		var pts: Array = []
		for i in 32:
			pts.append(c + Vector2.from_angle(TAU * i / 32.0) * ring[0])
		var plan := PackedVector2Array(pts)
		var tris := Geometry2D.triangulate_polygon(plan)
		for t in range(0, tris.size(), 3):
			mk.poly(ring[1], [Vector3(plan[tris[t]].x, y + ring[2], plan[tris[t]].y), Vector3(plan[tris[t + 1]].x, y + ring[2], plan[tris[t + 1]].y), Vector3(plan[tris[t + 2]].x, y + ring[2], plan[tris[t + 2]].y)], Vector3.UP)
	var hy := y + 0.045
	for part in [[-1.6, 0.0, 0.7, 5.6], [1.6, 0.0, 0.7, 5.6], [0.0, 0.0, 3.0, 0.7]]:
		mk.box("road_line", Vector3(c.x + part[0], hy, c.y + part[1]), Vector3(part[2], 0.012, part[3]))

# ================================================================== stage 4

## Player insertions and extracts. Positions are in layout.gd.
func _encounters(parent: Node3D) -> void:
	var ins := Gen.group(parent, "Insertions")
	for def: Array in L.INSERTIONS:
		Gen.piece(ins, "map_insertion", String(def[0]).to_pascal_case(), Gen.at(L.w3(def[1], L.DECK_M if def[3] else 0.0), def[2]), {"id": def[0]})
	var ex := Gen.group(parent, "Extracts")
	for def: Array in L.EXTRACTS:
		Gen.piece(ex, "map_extraction", String(def[0]).to_pascal_case(), Gen.at(L.w3(def[2], L.DECK_M if def[6] else 0.0)),
			{"id": def[0], "title": def[1], "radius": def[3], "countdown": def[4], "noise_radius": def[5]})


# ------------------------------------------------------------------ the Collector's compound

## The container fortress: a wall of stacked shipping containers round a courtyard, with
## four gates and a watchtower on each corner. The sheds inside are buildings (specs.gd).
func _compound(parent: Node3D) -> void:
	var holder := Gen.group(parent, "CollectorsBase")
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var c := _centre(L.BASE)
	var half := L.BASE_SIZE_M * 0.5
	var cl: float = L.CONTAINER_LENGTH_M + 0.05
	var cw: float = L.CONTAINER_WIDTH_M
	var count := 0
	# [wall, along x?, fixed coordinate, from, to, skipped container]
	var walls := [
		["N", true, c.z - half.y + cw * 0.5, c.x - half.x, c.x + half.x],
		["S", true, c.z + half.y - cw * 0.5, c.x - half.x, c.x + half.x],
		["W", false, c.x - half.x + cw * 0.5, c.z - half.y + cw, c.z + half.y - cw],
		["E", false, c.x + half.x - cw * 0.5, c.z - half.y + cw, c.z + half.y - cw],
	]
	var corners: Array = []
	for w: Array in walls:
		var n := int((w[4] - w[3]) / cl)
		var gate: int = L.BASE_GATES[w[0]]
		var stack := Gen.group(holder, "Wall" + w[0])
		for k in n:
			if k == gate:
				continue
			var along: float = w[3] + (w[4] - w[3] - n * cl) * 0.5 + cl * (k + 0.5)
			var at := Vector2(along, w[2]) if w[1] else Vector2(w[2], along)
			# Three high at the corners and beside the gates, two elsewhere.
			var tiers := 2
			if absi(k - gate) == 1 or ((w[0] == "N" or w[0] == "S") and (k == 0 or k == n - 1)):
				tiers = 3
			if (w[0] == "N" or w[0] == "S") and (k == 0 or k == n - 1):
				corners.append(at)
			for h in tiers:
				var kind: String = L.CONTAINER_VARIANTS[rng.randi() % L.CONTAINER_VARIANTS.size()]
				var yaw: float = (90.0 if w[1] else 0.0) + (180.0 if rng.randf() < 0.5 else 0.0)
				Gen.piece(stack, "map_prop", "%s%d_%d" % [w[0], k, h], Gen.at(Vector3(at.x, h * L.CONTAINER_HEIGHT_M, at.y), yaw), {"kind": kind})
				count += 1
	# Watchtowers on the four corner stacks.
	var sh := Gen.Shell.new()
	var top := 3.0 * L.CONTAINER_HEIGHT_M
	for at: Vector2 in corners:
		sh.push(Transform3D(Basis.IDENTITY, Vector3(at.x, top, at.y)))
		sh.solid("wood_dark", Vector3(0, 0.1, 0), Vector3(3.6, 0.2, 3.6), "plank")
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				sh.solid("wood_dark", Vector3(sx * 1.7, 1.4, sz * 1.7), Vector3(0.16, 2.5, 0.16), "plank")
		sh.solid("rust", Vector3(0, 2.75, 0), Vector3(4.2, 0.14, 4.2), "sheet")
		for side in [[0.0, 1.78, 3.6, 0.08], [0.0, -1.78, 3.6, 0.08]]:
			sh.box("wood_dark", Vector3(side[0], 0.7, side[1]), Vector3(side[2], 0.9, side[3]))
		for side in [1.78, -1.78]:
			sh.box("wood_dark", Vector3(side, 0.7, 0.0), Vector3(0.08, 0.9, 3.6))
		sh.pop()
	sh.finish(holder, ROOT + "meshes/collector_towers.res", "Towers", true)
	print("BUILD compound: %d containers, %d towers" % [count, corners.size()])
