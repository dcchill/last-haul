extends RefCounted
## The land of the Eidolon campus: ground with its openings, the river and wetland,
## roads and paving, the forest that closes the map, and the country beyond the play
## bounds. Positions come from layout.gd.

const L := preload("res://tools/maps/eidolon/layout.gd")
const Gen := preload("res://tools/maps/everglades/gen.gd")
const Shells := preload("res://tools/maps/eidolon/shells.gd")
const Mk := preload("res://tools/maps/eidolon/meshes.gd")

const PAVE_Y := 0.012
const ROAD_Y := 0.026
const PAINT_Y := 0.034
## The forest's blocking line stands this far behind its visible edge.
const WALL_IN := 4.0
## West forest south of this line is open wetland: the river is its barrier.
const WETLAND_Z := 184.0
const CELL := 90.0

var rng := RandomNumberGenerator.new()
var water: PackedVector2Array
var forests: Array = []
var road_lines: Array = []   # [name, width, PackedVector2Array]
var scatter: Dictionary = {}

func _init() -> void:
	rng.seed = 7301
	water = PackedVector2Array(L.water())
	for f: Array in L.forests():
		forests.append(PackedVector2Array(f))
	for r: Array in L.roads():
		road_lines.append([r[0], r[1], PackedVector2Array(r[2])])

# ------------------------------------------------------------------ queries

func road_gap(p: Vector2) -> float:
	var best := INF
	for r: Array in road_lines:
		var line: PackedVector2Array = r[2]
		for i in line.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])) - float(r[1]) * 0.5)
	return best

static func edge_gap(p: Vector2, poly: PackedVector2Array) -> float:
	var best := INF
	for i in poly.size():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return best

## Metres inside the water outline (negative outside it).
func wet_depth(p: Vector2) -> float:
	var d := edge_gap(p, water)
	return d if Geometry2D.is_point_in_polygon(p, water) else -d

## Ground that vegetation must leave alone: buildings, paving, openings.
func built(p: Vector2, margin: float) -> bool:
	for r: Rect2 in [Rect2(79, 51, 120, 120), Rect2(234, 125, 93, 93), L.GARAGE, L.BRIDGE, Rect2(205, 300, 41, 40), L.STAIR_HOUSE, L.TRENCH, L.COMPOUND]:
		if r.grow(margin).has_point(p):
			return true
	for pv: Array in L.paving():
		if (pv[0] as Rect2).grow(margin * 0.5).has_point(p):
			return true
	return false

# ------------------------------------------------------------------ ground

func ground(parent: Node3D) -> void:
	var all := Rect2(L.BOUNDS).grow(L.APRON)
	var mk := MeshKit.new()
	for r: Rect2 in Shells.minus(all, [L.TRENCH, L.STAIR_HOUSE, L.TERRAIN]):
		# tiles keep each face and the collision mesh a sensible size
		var nx := ceili(r.size.x / 40.0)
		var nz := ceili(r.size.y / 40.0)
		for j in nz:
			for i in nx:
				var a := r.position + Vector2(r.size.x * i / nx, r.size.y * j / nz)
				var b := r.position + Vector2(r.size.x * (i + 1) / nx, r.size.y * (j + 1) / nz)
				mk.quad("grass", Vector3(a.x, 0, a.y), Vector3(b.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(a.x, 0, b.y), Vector3.UP)
	var mesh := Mk.save(parent, mk, "ground")
	Mk.surface_body(parent, "GroundBody", "grass", mesh)
	_patches(parent)
	_river(parent)

## Worn and dried patches that break up the open field.
func _patches(parent: Node3D) -> void:
	var mk := MeshKit.new()
	var n := 0
	var placed: Array = []
	for k in 900:
		if n >= 150:
			break
		var p := Vector2(rng.randf_range(40.0, 355.0), rng.randf_range(30.0, 355.0))
		var radius := rng.randf_range(2.0, 7.5)
		if built(p, radius + 0.5) or road_gap(p) < radius + 0.5 or L.TERRAIN.grow(radius).has_point(p):
			continue
		if placed.any(func(q): return (q[0] as Vector2).distance_to(p) < float(q[1]) + radius):
			continue
		placed.append([p, radius])
		var pts := []
		for i in 11:
			var a := TAU * i / 11
			var rr := radius * rng.randf_range(0.55, 1.0)
			pts.append(Vector3(p.x + cos(a) * rr, 0.004 + 0.0001 * (n % 20), p.y + sin(a) * rr))
		var roll := rng.randf()
		mk.poly("grass_dry" if roll < 0.62 else ("dirt" if roll < 0.9 else "gravel"), pts, Vector3.UP)
		n += 1
	Mk.save(parent, mk, "patches", false)

func _river(parent: Node3D) -> void:
	var c := L.TERRAIN.get_center()
	var t := Gen.piece(parent, "map_river_terrain", "River", Transform3D(Basis.IDENTITY, Vector3(c.x, 0, c.y)),
		{"size": L.TERRAIN.size, "cell": 2.0, "water_level": L.WATER_LEVEL, "ground_material": "grass", "shore_material": "dirt", "bed_material": "mud", "bed_below": 0.9})
	var curve := Curve3D.new()
	for i in water.size() + 1:
		var p := water[i % water.size()]
		curve.add_point(Vector3(p.x - c.x, 0, p.y - c.y))
	var channel: Path3D = (load(Gen.MAP + "river_channel.gd") as GDScript).new()
	channel.curve = curve
	channel.filled = true
	channel.depth = L.WATER_DEPTH
	channel.bank = 5.0
	channel.smooth = false
	Gen.node(t, channel, "Wetland")

# ------------------------------------------------------------------ roads

func _road_shapes() -> Array:
	var done: Array = []
	var out: Array = []
	for r: Array in road_lines:
		var shapes := Geometry2D.offset_polyline(r[2], float(r[1]) * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT)
		var parts: Array = shapes
		for earlier: PackedVector2Array in done:
			var next: Array = []
			for part: PackedVector2Array in parts:
				for cut: PackedVector2Array in Geometry2D.clip_polygons(part, earlier):
					if not Geometry2D.is_polygon_clockwise(cut):
						next.append(cut)
			parts = next
		out.append_array(parts)
		done.append_array(shapes)
	return out

func roads(parent: Node3D) -> void:
	var mk := MeshKit.new()
	for piece: PackedVector2Array in _road_shapes():
		Mk.flat(mk, "asphalt", piece, ROAD_Y)
	var n := 0
	for pv: Array in L.paving():
		var r: Rect2 = pv[0]
		Mk.flat(mk, pv[1], Mk.rect_plan(r), PAVE_Y + 0.0022 * (n % 4))
		n += 1
	var mesh := Mk.save(parent, mk, "roads", false)
	Mk.surface_body(parent, "RoadBody", "concrete", mesh)
	_markings(parent)

## Dashed centre lines, and kerb stones along the edges where no other road joins.
func _markings(parent: Node3D) -> void:
	var paint := MeshKit.new()
	var kerb := MeshKit.new()
	for r: Array in road_lines:
		var line: PackedVector2Array = r[2]
		var half: float = float(r[1]) * 0.5
		var run := 0.0
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var length := a.distance_to(b)
			var dir := (b - a) / length
			var side := dir.orthogonal()
			var at := 0.0
			while at < length:
				var step := minf(1.5, length - at)
				var p := a + dir * at
				var q := a + dir * (at + step)
				if r[0] == "Spine" and fmod(run, 7.0) < 3.0:
					var s := side * 0.09
					paint.quad("road_line", _v(p + s, PAINT_Y), _v(q + s, PAINT_Y), _v(q - s, PAINT_Y), _v(p - s, PAINT_Y), Vector3.UP)
				for k: float in [-1.0, 1.0]:
					var mid := (p + q) * 0.5 + side * k * (half + 0.18)
					# a kerb stops where it would cross another road, and some are broken out
					if _other_road(mid, r[0]) < 0.4 or rng.randf() < 0.07 or L.TRENCH.grow(0.5).has_point(mid):
						continue
					kerb.box("sidewalk", Vector3(mid.x, 0.034 + rng.randf() * 0.006, mid.y), Vector3(step - 0.04, 0.09, 0.3), 0.0, Vector3(0, -rad_to_deg(dir.angle()) + rng.randf_range(-1.2, 1.2), 0))
				at += step
				run += step
	Mk.save(parent, paint, "road_paint", false)
	Mk.save(parent, kerb, "kerbs", false)

func _other_road(p: Vector2, own: String) -> float:
	var best := INF
	for r: Array in road_lines:
		if r[0] == own:
			continue
		var line: PackedVector2Array = r[2]
		for i in line.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])) - float(r[1]) * 0.5)
	return best

static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)

# ------------------------------------------------------------------ vegetation

func _add(kind: String, p: Vector3, yaw: float, s: float) -> void:
	var key := "%s|%d|%d" % [kind, floori(p.x / CELL), floori(p.z / CELL)]
	if not scatter.has(key):
		scatter[key] = [kind, PackedVector3Array(), PackedFloat32Array(), PackedFloat32Array()]
	var e: Array = scatter[key]
	e[1].append(p)
	e[2].append(yaw)
	e[3].append(s)
	scatter[key] = e

## Jittered grid over `r`, calling `place` for each point.
func _sprinkle(r: Rect2, spacing: float, place: Callable) -> void:
	var nz := int(r.size.y / spacing)
	var nx := int(r.size.x / spacing)
	for j in nz:
		for i in nx:
			var p := r.position + Vector2(i + 0.5, j + 0.5) * spacing + Vector2(rng.randf_range(-0.46, 0.46), rng.randf_range(-0.46, 0.46)) * spacing
			place.call(p)

func _tree_kind(p: Vector2) -> String:
	# stands of one species with strays; dead wood near the water
	if wet_depth(p) > -14.0:
		return "tree_dead" if rng.randf() < 0.7 else "tree_spruce"
	var stand := sin(p.x * 0.047 + 1.3) + sin(p.y * 0.039 - 0.7)
	if rng.randf() < 0.1:
		return "tree_dead"
	return "tree_fir" if stand + rng.randf_range(-0.5, 0.5) > 0.0 else "tree_spruce"

func forest(parent: Node3D) -> void:
	var all := Rect2(L.BOUNDS).grow(L.APRON - 12.0)
	# the body of the forest: thick at the edge the player sees, thinner behind
	_sprinkle(all, 5.0, func(p: Vector2):
		var inside := -1.0
		var wet := false
		for i in forests.size():
			if Geometry2D.is_point_in_polygon(p, forests[i]):
				inside = edge_gap(p, forests[i])
				wet = i == 1 and p.y > WETLAND_Z
				break
		var out_of_bounds: bool = not L.BOUNDS.has_point(p)
		if inside < 0.0 and not out_of_bounds:
			return
		if road_gap(p) < 2.6 or wet_depth(p) > -0.5 or built(p, 3.0):
			return
		var keep := 0.9 if inside >= 0.0 and inside < 15.0 else 0.42
		if wet:
			keep = 0.13
		if inside < 0.0:
			keep = 0.2
		if out_of_bounds and p.distance_to(p.clamp(L.BOUNDS.position, L.BOUNDS.end)) > 55.0:
			keep *= 0.55
		if rng.randf() < keep:
			_add(_tree_kind(p), Vector3(p.x, -0.05, p.y), rng.randf_range(0, 360), rng.randf_range(0.8, 1.35)))
	# undergrowth thickening the fringe, so the line you cannot pass reads as thicket
	_sprinkle(Rect2(L.BOUNDS).grow(8.0), 2.3, func(p: Vector2):
		for i in forests.size():
			if not Geometry2D.is_point_in_polygon(p, forests[i]) or (i == 1 and p.y > WETLAND_Z):
				continue
			var d := edge_gap(p, forests[i])
			if d < 0.8 or d > 10.0 or road_gap(p) < 1.6 or wet_depth(p) > -0.5 or built(p, 2.0):
				return
			var roll := rng.randf()
			if roll < 0.55:
				_add("bush", Vector3(p.x, -0.05, p.y), rng.randf_range(0, 360), rng.randf_range(0.9, 1.7))
			elif roll < 0.575:
				_add("fallen_trunk", Vector3(p.x, 0.1, p.y), rng.randf_range(0, 360), rng.randf_range(0.8, 1.2))
			elif roll < 0.6:
				_add("root_growth", Vector3(p.x, 0.0, p.y), rng.randf_range(0, 360), rng.randf_range(0.9, 1.5))
			return)
	_wetland()
	_field()
	_flush(parent)
	_barrier(parent)

func _wetland() -> void:
	_sprinkle(L.TERRAIN, 3.1, func(p: Vector2):
		var d := wet_depth(p)
		var patch := sin(p.x * 0.11) * sin(p.y * 0.083 + 2.0)
		if d > -4.5 and d < 1.2 and rng.randf() < 0.5 + patch * 0.3:
			_add("sawgrass_clump" if rng.randf() < 0.6 else "cattail_reeds", Vector3(p.x, -0.1 if d < 0.0 else -0.45, p.y), rng.randf_range(0, 360), rng.randf_range(0.8, 1.3))
		elif d > 3.0 and rng.randf() < 0.05 + maxf(patch, 0.0) * 0.18:
			_add("lilypad_patch", Vector3(p.x, L.WATER_LEVEL + 0.012, p.y), rng.randf_range(0, 360), rng.randf_range(0.8, 1.5))
		elif d > 6.0 and rng.randf() < 0.012:
			_add("tree_dead", Vector3(p.x, -L.WATER_DEPTH - 0.1, p.y), rng.randf_range(0, 360), rng.randf_range(0.75, 1.1))
		elif d > -2.0 and d < 2.0 and rng.randf() < 0.015:
			_add("driftwood", Vector3(p.x, -0.4, p.y), rng.randf_range(0, 360), 1.0))

## The open field and the verges: grass in drifts, a few lone trees and rocks.
func _field() -> void:
	_sprinkle(Rect2(30, 30, 320, 325), 2.1, func(p: Vector2):
		if built(p, 1.0) or road_gap(p) < 0.9 or wet_depth(p) > -1.0:
			return
		var drift := sin(p.x * 0.13 + sin(p.y * 0.05) * 2.0) * sin(p.y * 0.11 + 0.8)
		if drift > 0.25 and rng.randf() < 0.55:
			_add("grass_tuft", Vector3(p.x, 0, p.y), rng.randf_range(0, 360), rng.randf_range(0.9, 1.8))
		elif rng.randf() < 0.035:
			_add("grass_tuft", Vector3(p.x, 0, p.y), rng.randf_range(0, 360), rng.randf_range(0.7, 1.2)))
	_sprinkle(Rect2(40, 180, 300, 175), 13.0, func(p: Vector2):
		if built(p, 5.0) or road_gap(p) < 5.0 or wet_depth(p) > -6.0:
			return
		var roll := rng.randf()
		if roll < 0.07:
			_add("tree_dead" if rng.randf() < 0.5 else "tree_spruce", Vector3(p.x, -0.05, p.y), rng.randf_range(0, 360), rng.randf_range(0.7, 1.0))
			for i in 3:
				_add("bush", Vector3(p.x + rng.randf_range(-2.5, 2.5), -0.05, p.y + rng.randf_range(-2.5, 2.5)), rng.randf_range(0, 360), rng.randf_range(0.7, 1.2))
		elif roll < 0.1:
			_add("stump", Vector3(p.x, 0, p.y), rng.randf_range(0, 360), 1.0)
		elif roll < 0.12:
			_add("rock", Vector3(p.x, -0.1, p.y), rng.randf_range(0, 360), rng.randf_range(0.6, 1.3)))

func _flush(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Vegetation")
	var keys := scatter.keys()
	keys.sort()
	var total := 0
	for key: String in keys:
		var e: Array = scatter[key]
		var kind: String = e[0]
		total += (e[1] as PackedVector3Array).size()
		Gen.piece(holder, "map_scatter", key.replace("|", "_").to_pascal_case(), Transform3D.IDENTITY,
			{"kind": kind, "points": e[1], "yaws": e[2], "scales": e[3], "solid": kind in ["tree_fir", "tree_spruce", "tree_dead", "fallen_trunk", "rock", "stump"]})
	print("BUILD vegetation: %d instances in %d patches" % [total, keys.size()])

## The unseen line behind the forest fringe. Trees, brush and deadfall stand in front.
func _barrier(parent: Node3D) -> void:
	var body := Mk.body(parent, "ForestBody", "wood")
	var inner := Rect2(L.BOUNDS).grow(0.5)
	var n := 0
	for i in forests.size():
		for shrunk: PackedVector2Array in Geometry2D.offset_polygon(forests[i], -WALL_IN, Geometry2D.JOIN_MITER):
			for k in shrunk.size():
				var a := shrunk[k]
				var b := shrunk[(k + 1) % shrunk.size()]
				var mid := (a + b) * 0.5
				if not inner.has_point(mid) and not inner.has_point(a) and not inner.has_point(b):
					continue
				if i == 1 and mid.y > WETLAND_Z:
					continue
				var length := a.distance_to(b)
				var yaw := -(b - a).angle()
				Mk.collision_box(body, "Line%d" % n, Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, 1.6, mid.y)), Vector3(length + 0.5, 3.6, 0.6))
				n += 1

# ------------------------------------------------------------------ edges

## The invisible wall on the play bounds, and what stands in front of it where no
## forest does: a quarantine fence, out in the water in the south-west.
func bounds(parent: Node3D) -> void:
	var body := Mk.body(parent, "Bounds", "concrete")
	var b := L.BOUNDS
	var bottom := -10.0
	var tall := 24.0 - bottom
	var sides := {
		"North": Rect2(b.position.x - 1.0, b.position.y - 1.0, b.size.x + 2.0, 1.0),
		"South": Rect2(b.position.x - 1.0, b.end.y, b.size.x + 2.0, 1.0),
		"West": Rect2(b.position.x - 1.0, b.position.y, 1.0, b.size.y),
		"East": Rect2(b.end.x, b.position.y, 1.0, b.size.y),
	}
	for key: String in sides:
		var r: Rect2 = sides[key]
		var c := r.get_center()
		Mk.collision_box(body, key, Transform3D(Basis.IDENTITY, Vector3(c.x, bottom + tall * 0.5, c.y)), Vector3(r.size.x, tall, r.size.y))
	var fences := Gen.group(parent, "EdgeFences")
	var i := 0
	# [from, to] runs just inside the bounds
	for run: Array in [[Vector2(1.2, 188), Vector2(1.2, 358.8)], [Vector2(1.2, 358.8), Vector2(262, 358.8)], [Vector2(296, 358.8), Vector2(358.8, 358.8)],
			[Vector2(358.8, 150), Vector2(358.8, 164)], [Vector2(358.8, 186), Vector2(358.8, 222)]]:
		var a: Vector2 = run[0]
		var z: Vector2 = run[1]
		var count := ceili(a.distance_to(z) / 8.0)
		var yaw := -rad_to_deg((z - a).angle())
		for k in count:
			var p := a.lerp(z, float(k) / count)
			var y := -1.0 if wet_depth(p) > 1.0 else 0.0
			Gen.piece(fences, "map_fence", "Edge%d" % i, Gen.at(Vector3(p.x, y, p.y), yaw), {"length": a.distance_to(z) / count, "height": 2.6})
			i += 1

## The wooded ridge at the far edge of the scenery ground.
func backdrop(parent: Node3D) -> void:
	var mk := MeshKit.new()
	var r := Rect2(L.BOUNDS).grow(L.APRON - 2.0)
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for s in 4:
		var a: Vector2 = corners[s]
		var b: Vector2 = corners[(s + 1) % 4]
		var out := (b - a).normalized().orthogonal()
		if out.dot((a + b) * 0.5 - r.get_center()) < 0.0:
			out = -out
		var n := int(a.distance_to(b) / 9.0)
		var prev: Array = []
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			var h := 9.0 + 6.0 * sin(p.x * 0.031 + p.y * 0.023) + rng.randf_range(-2.0, 3.5)
			# the road runs out through a gap in the trees
			h *= clampf((road_gap(p) - 4.0) / 24.0, 0.0, 1.0)
			var foot := Vector3(p.x, -0.05, p.y)
			var crest := Vector3(p.x + out.x * 5.0, maxf(0.1, h), p.y + out.y * 5.0)
			if not prev.is_empty():
				mk.quad("needles_fir" if i % 3 else "vegetation_dark", prev[0], foot, crest, prev[1], Vector3(-out.x, 0.4, -out.y))
				var tip: Vector3 = (prev[1] as Vector3).lerp(crest, 0.5) + Vector3(0, rng.randf_range(1.0, 4.0), 0)
				mk.poly("vegetation_dark", [prev[1], crest, tip], Vector3(-out.x, 0.2, -out.y))
			prev = [foot, crest]
	Mk.save(parent, mk, "ridge", false)
