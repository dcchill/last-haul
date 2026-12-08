extends RefCounted
## Everything outdoors: terrain and rivers, roads and beach, bridges, docks, wrecks,
## vegetation, yard dressing and the markers the raid needs.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const L := preload("res://tools/maps/everglades/layout.gd")
const D := preload("res://tools/maps/everglades/dressing.gd")
## Project Eden is built by its own generator; this one only keeps its ground clear.
const Eden := preload("res://tools/maps/eden/plan.gd")

const TERRAIN_SIZE := Vector2(520, 470)
const CELL := 1.25

var terrain: MapRiverTerrain
var warnings: Array = []
var rng := RandomNumberGenerator.new()
## Areas vegetation and loose dressing keep out of: [centre, radius].
var clear_circles: Array = []
## Oriented building footprints grown by a margin: [inverse transform, rect].
var footprints: Array = []
## Road and bridge centrelines: [points, half width to keep clear].
var routes: Array = []
## Beach coastlines in world space.
var coasts: Array = []
var sea := PackedVector2Array()

func build() -> void:
	rng.seed = 2026
	for p: Array in L.SEA:
		sea.append(L.w(p[0], p[1]))
	for line: Array in L.BEACHES:
		coasts.append(_world_line(line))
	var districts := {}
	districts["terrain"] = _terrain()
	_collect_footprints()
	_collect_routes()
	districts["ground"] = _ground()
	districts["structures"] = _structures()
	var buildings := _buildings()
	var dressing: Node3D = (D.new() as RefCounted).build(self)
	districts["dressing"] = dressing
	districts["vegetation"] = _vegetation()
	districts["markers"] = _markers()
	print("BUILD saving")
	var zone: Node3D = (load("res://scripts/world/zone_everglades.gd") as GDScript).new()
	zone.name = "Everglades"
	for key: String in districts:
		var n: Node3D = districts[key]
		var path := Gen.ROOT + "districts/%s.tscn" % key
		n.name = key.to_pascal_case()
		print("BUILD district ", key)
		Gen.save_scene(n, path)
		n.free()
		var inst: Node = (load(path) as PackedScene).instantiate()
		zone.add_child(inst)
	zone.add_child(buildings)
	if ResourceLoader.exists(Gen.ROOT + "eden/campus.tscn"):
		zone.add_child((load(Gen.ROOT + "eden/campus.tscn") as PackedScene).instantiate())
	Gen.save_scene(zone, Gen.ROOT + "everglades.tscn")
	# The terrain went with its district.
	zone.free()

static func _world_line(px: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in px:
		out.append(L.w(p[0], p[1]))
	return out

# ------------------------------------------------------------------ terrain

func _channel(parent: Node3D, label: String, pts: Array, width: float, depth: float, bank: float, filled := false) -> void:
	var c: Path3D = (load(Gen.MAP + "river_channel.gd") as GDScript).new()
	var curve := Curve3D.new()
	for p: Vector2 in pts:
		curve.add_point(Vector3(p.x, 0, p.y))
	c.curve = curve
	c.width = width
	c.depth = depth
	c.bank = bank
	c.filled = filled
	Gen.node(parent, c, label)

## Splits each river into runs of one width, with the deep cut broken at the fords.
func _terrain() -> Node3D:
	var holder := Node3D.new()
	terrain = (load(Gen.MAP + "map_river_terrain.gd") as GDScript).new()
	terrain.size = TERRAIN_SIZE
	terrain.cell = CELL
	terrain.water_level = L.WATER_LEVEL
	terrain.ground_material = "grass"
	terrain.shore_material = "dirt"
	terrain.bed_material = "mud"
	Gen.node(holder, terrain, "Rivers")
	_channel(terrain, "Sea", Array(sea), 10.0, L.SEA_DEPTH, L.SEA_BANK, true)
	for def: Array in L.CHANNELS:
		var label: String = def[0]
		# Resample at one metre with the width interpolated.
		var samples: Array = []   # [position, width, distance along]
		var run := 0.0
		for i in def[1].size() - 1:
			var a: Array = def[1][i]
			var b: Array = def[1][i + 1]
			var pa := L.w(a[0], a[1])
			var pb := L.w(b[0], b[1])
			var n := maxi(1, ceili(pa.distance_to(pb)))
			for k in n:
				samples.append([pa.lerp(pb, float(k) / n), L.m(lerpf(a[2], b[2], float(k) / n)), run + pa.distance_to(pb) * k / n])
			run += pa.distance_to(pb)
		var last: Array = def[1].back()
		samples.append([L.w(last[0], last[1]), L.m(last[2]), run])
		var gaps: Array = []   # [from, to, centre distance, width]
		for f: Array in L.FORDS:
			if f[0] != label:
				continue
			var target := L.w(f[1], f[2])
			var best: Array = samples[0]
			for s in samples:
				if (s[0] as Vector2).distance_to(target) < (best[0] as Vector2).distance_to(target):
					best = s
			var reach: float = best[1] * 0.5 + 2.4
			gaps.append([best[2] - reach, best[2] + reach, best[2], best[1]])
			var across: Array = samples.filter(func(s): return absf(s[2] - best[2]) <= reach).map(func(s): return s[0])
			_channel(terrain, "%sFord%d" % [label, gaps.size()], across, best[1], L.FORD, 0.8)
		var part: Array = []
		var part_w := 0.0
		var parts := 0
		for i in samples.size():
			var s: Array = samples[i]
			var gap := gaps.any(func(g): return s[2] > g[0] and s[2] < g[1])
			var w := snappedf(s[1], 1.5)
			if gap or (not part.is_empty() and w != part_w):
				if part.size() > 0:
					if not gap:
						part.append(s[0])
					if part.size() > 1:
						_channel(terrain, "%s%d" % [label, parts], _thin(part), part_w, L.DEEP, L.BANK)
						parts += 1
					part = []
			if not gap:
				part.append(s[0])
				part_w = w
		if part.size() > 1:
			_channel(terrain, "%s%d" % [label, parts], _thin(part), part_w, L.DEEP, L.BANK)
	terrain.compute_heights()
	_check_fords()
	# Invisible walls at the edge of the map.
	var walls := StaticBody3D.new()
	walls.collision_mask = 0
	walls.set_meta("surface", "concrete")
	walls.set_meta("pen_resist", 9999.0)
	walls.set_meta("thickness", 1.0)
	Gen.node(holder, walls, "Bounds")
	var b: Rect2 = ZoneEverglades.BOUNDS
	for def in [[Vector3(b.get_center().x, 1.5, b.position.y - 0.5), Vector3(b.size.x + 2, 10, 1)], [Vector3(b.get_center().x, 1.5, b.end.y + 0.5), Vector3(b.size.x + 2, 10, 1)],
			[Vector3(b.position.x - 0.5, 1.5, b.get_center().y), Vector3(1, 10, b.size.y + 2)], [Vector3(b.end.x + 0.5, 1.5, b.get_center().y), Vector3(1, 10, b.size.y + 2)]]:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = def[1]
		cs.shape = shape
		cs.position = def[0]
		Gen.node(walls, cs, "Edge")
	return holder

## Every third sample is plenty for a straight run; the ends are always kept.
static func _thin(pts: Array) -> Array:
	var out := []
	for i in pts.size():
		if i % 3 == 0 or i == pts.size() - 1:
			out.append(pts[i])
	return out

## Walks the line across each ford and reports any hole too deep for the infected.
func _check_fords() -> void:
	for f: Array in L.FORDS:
		var centre := L.w(f[1], f[2])
		var best := INF
		var along := Vector2.RIGHT
		for def: Array in L.CHANNELS:
			if def[0] != f[0]:
				continue
			for i in def[1].size() - 1:
				var a := L.w(def[1][i][0], def[1][i][1])
				var c := L.w(def[1][i + 1][0], def[1][i + 1][1])
				var d := centre.distance_to(Geometry2D.get_closest_point_to_segment(centre, a, c))
				if d < best:
					best = d
					along = (c - a).normalized()
		var across := along.orthogonal()
		var deepest := 0.0
		for i in range(-12, 13):
			deepest = minf(deepest, terrain.height_at(centre + across * i))
		print("BUILD ford %s at %s: lowest ground %.2f" % [f[0], centre.round(), deepest])
		if deepest < -0.62:
			warnings.append("ford %s at %s is too deep (%.2f)" % [f[0], centre.round(), deepest])

func height(p: Vector2) -> float:
	return terrain.height_at(p)

# ------------------------------------------------------------------ keep-outs

func building_transform(def: Array) -> Transform3D:
	var dir := Vector2(def[3], def[4]).normalized()
	var p := L.w(def[1], def[2])
	return Gen.at(Vector3(p.x, 0, p.y), -rad_to_deg(dir.angle()))

func _collect_footprints() -> void:
	var specs: Dictionary = preload("res://tools/maps/everglades/specs.gd").BUILDINGS
	for district: String in L.BUILDINGS:
		for def: Array in L.BUILDINGS[district]:
			var xf := building_transform(def)
			for room: Array in specs[def[0]].rooms.values():
				footprints.append([xf.affine_inverse(), Rect2(room[0], room[1], room[2] - room[0], room[3] - room[1])])
			for porch: Array in specs[def[0]].get("porches", []):
				var wall: float = porch[1]
				var reach: float = porch[4] + 0.3
				var near := wall - reach if porch[0] in ["N", "W"] else wall
				var rect := Rect2(porch[2], near, porch[3] - porch[2], reach) if porch[0] in ["N", "S"] else Rect2(near, porch[2], reach, porch[3] - porch[2])
				footprints.append([xf.affine_inverse(), rect])

## Whether (x, z) is within `margin` of a building.
func near_building(p: Vector2, margin: float) -> bool:
	for f in footprints:
		var local: Vector3 = (f[0] as Transform3D) * Vector3(p.x, 0, p.y)
		if (f[1] as Rect2).grow(margin).has_point(Vector2(local.x, local.z)):
			return true
	return false

func _collect_routes() -> void:
	routes.append([_world_line(L.HIGHWAY), L.HIGHWAY_WIDTH * 0.5 + 2.0])
	for line: Array in L.DIRT_ROADS:
		routes.append([_world_line(line), L.DIRT_WIDTH * 0.5 + 0.8])
	for f: Array in L.FOOTBRIDGES:
		routes.append([PackedVector2Array([L.w(f[1], f[2]), L.w(f[3], f[4])]), L.FOOTBRIDGE_WIDTH * 0.5 + 2.5])
	for f: Array in L.FORDS:
		clear_circles.append([L.w(f[1], f[2]), 5.0])

static func line_distance(line: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in line.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return best

func near_route(p: Vector2, extra := 0.0) -> bool:
	return routes.any(func(r): return line_distance(r[0], p) < r[1] + extra)

func in_clear_circle(p: Vector2) -> bool:
	return clear_circles.any(func(c): return p.distance_to(c[0]) < c[1])

## Distance from the nearest beach coastline.
func coast_distance(p: Vector2) -> float:
	var best := INF
	for line: PackedVector2Array in coasts:
		best = minf(best, line_distance(line, p))
	return best

func on_beach(p: Vector2) -> bool:
	return not Geometry2D.is_point_in_polygon(p, sea) and coast_distance(p) < L.BEACH_WIDTH

# ------------------------------------------------------------------ highway helpers

## The highway as [position, unit direction, distance along] at about 1.2 m steps.
func highway_samples(step := 1.2) -> Array:
	var line := _world_line(L.HIGHWAY)
	var out := []
	var run := 0.0
	for i in line.size() - 1:
		var seg := line[i + 1] - line[i]
		var n := maxi(1, ceili(seg.length() / step))
		var prev := (line[i] - line[i - 1]).normalized() if i > 0 else seg.normalized()
		var next := (line[i + 2] - line[i + 1]).normalized() if i + 2 < line.size() else seg.normalized()
		var d0 := (prev + seg.normalized()).normalized()
		var d1 := (seg.normalized() + next).normalized()
		for k in n:
			var t := float(k) / n
			out.append([line[i] + seg * t, d0.slerp(d1, t), run + seg.length() * t])
		run += seg.length()
	return out

## The bridge's centre sample and the half length it covers, deck and ramps.
func bridge_site() -> Array:
	var at := L.w(L.HIGHWAY_BRIDGE.at[0], L.HIGHWAY_BRIDGE.at[1])
	var samples := highway_samples(0.5)
	var best: Array = samples[0]
	for s in samples:
		if (s[0] as Vector2).distance_to(at) < (best[0] as Vector2).distance_to(at):
			best = s
	return [best[0], best[1], L.HIGHWAY_BRIDGE.flat + L.HIGHWAY_BRIDGE.ramp]

func _under_bridge(p: Vector2, margin := 0.0) -> bool:
	var site := bridge_site()
	var local: Vector2 = p - site[0]
	var dir: Vector2 = site[1]
	return absf(local.dot(dir)) < float(site[2]) - margin and absf(local.dot(dir.orthogonal())) < L.HIGHWAY_WIDTH

# ------------------------------------------------------------------ ground overlays

## A strip draped over the terrain. Stretches over water are left out (bridges cover them).
func _ribbon(shell: Gen.Shell, faces: PackedVector3Array, mat: String, samples: Array, offsets: Array, lift: float, skip := Callable()) -> PackedVector3Array:
	for i in samples.size() - 1:
		var a: Array = samples[i]
		var b: Array = samples[i + 1]
		for k in offsets.size() - 1:
			var corners: Array = []
			for pair in [[a, offsets[k]], [b, offsets[k]], [b, offsets[k + 1]], [a, offsets[k + 1]]]:
				var p: Vector2 = pair[0][0] + (pair[0][1] as Vector2).orthogonal() * float(pair[1])
				corners.append(Vector3(p.x, height(p) + lift, p.y))
			if corners.any(func(c): return c.y < -0.08 + lift):
				continue
			if skip.is_valid() and skip.call(Vector2(corners[0].x, corners[0].z)):
				continue
			shell.mk.quad(mat, corners[0], corners[1], corners[2], corners[3], Vector3.UP)
			faces.append_array(PackedVector3Array([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]]))
	return faces

static func _line_samples(line: PackedVector2Array, step: float) -> Array:
	var out := []
	for i in line.size() - 1:
		var seg := line[i + 1] - line[i]
		var n := maxi(1, ceili(seg.length() / step))
		for k in n + (1 if i == line.size() - 2 else 0):
			var prev := (line[i] - line[i - 1]).normalized() if i > 0 else seg.normalized()
			var next := (line[i + 2] - line[i + 1]).normalized() if i + 2 < line.size() else seg.normalized()
			var t := float(k) / n
			out.append([line[i] + seg * t, (prev + seg.normalized()).normalized().slerp((seg.normalized() + next).normalized(), t), 0.0])
	return out

func _body(parent: Node3D, label: String, surface: String, faces: PackedVector3Array) -> void:
	if faces.is_empty():
		return
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("surface", surface)
	body.set_meta("pen_resist", 9999.0)
	body.set_meta("thickness", 0.2)
	Gen.node(parent, body, label)
	var shape := ConcavePolygonShape3D.new()
	# Clockwise from above is the front face.
	for i in range(0, faces.size(), 3):
		if (faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i]).y > 0.0:
			var t := faces[i + 1]
			faces[i + 1] = faces[i + 2]
			faces[i + 2] = t
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	Gen.node(body, cs, "Faces")

func _ground() -> Node3D:
	var holder := Node3D.new()
	var shell := Gen.Shell.new()
	# Dirt tracks.
	var dirt := PackedVector3Array()
	var lane := 0
	for line: Array in L.DIRT_ROADS:
		lane += 1
		var half := L.DIRT_WIDTH * 0.5
		# Each track sits a hair apart from the next so junctions never flicker.
		dirt = _ribbon(shell, dirt, "dirt", _line_samples(_world_line(line), 1.25), [-half, -half * 0.35, half * 0.35, half], 0.014 + 0.0002 * lane)
	_body(holder, "DirtTracks", "dirt", dirt)
	# The coast highway, except where the bridge carries it.
	var road := PackedVector3Array()
	var samples := highway_samples(1.2)
	var half := L.HIGHWAY_WIDTH * 0.5
	var offsets := []
	for i in 9:
		offsets.append(-half + L.HIGHWAY_WIDTH * i / 8.0)
	var on_bridge := func(p: Vector2) -> bool: return _under_bridge(p, 0.6)
	road = _ribbon(shell, road, "asphalt", samples, offsets, 0.03, on_bridge)
	_body(holder, "Highway", "concrete", road)
	var none := PackedVector3Array()
	_ribbon(shell, none, "gravel", samples, [-half - 1.0, -half - 0.02], 0.022, on_bridge)
	_ribbon(shell, none, "gravel", samples, [half + 0.02, half + 1.0], 0.022, on_bridge)
	_ribbon(shell, none, "paint_white", samples, [-half + 0.35, -half + 0.5], 0.036, on_bridge)
	_ribbon(shell, none, "paint_white", samples, [half - 0.5, half - 0.35], 0.036, on_bridge)
	for i in samples.size() - 1:
		if fmod(samples[i][2], 7.0) < 3.4:
			_ribbon(shell, none, "road_line", [samples[i], samples[i + 1]], [-0.11, 0.11], 0.036, on_bridge)
	shell.finish(holder, Gen.ROOT + "meshes/everglades_ground_roads.res", "Roads", false)
	_yard(holder)
	_beach(holder)
	return holder

## Gravel hardstanding round the warehouse.
func _yard(holder: Node3D) -> void:
	var shell := Gen.Shell.new()
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.12
	var faces := PackedVector3Array()
	for j in terrain._nz:
		for i in terrain._nx:
			var v := [terrain._vertex(i, j), terrain._vertex(i + 1, j), terrain._vertex(i + 1, j + 1), terrain._vertex(i, j + 1)]
			var mid: Vector3 = (v[0] + v[2]) * 0.5
			var p := Vector2(mid.x, mid.z)
			# The edge frays into the grass.
			var jitter := Vector2(noise.get_noise_2d(p.x, p.y), noise.get_noise_2d(p.y, p.x)) * 4.0
			if not D.in_yard(p + jitter) or minf(v[0].y, v[2].y) < -0.02:
				continue
			var up := Vector3.UP * 0.006
			shell.mk.quad("gravel", v[0] + up, v[1] + up, v[2] + up, v[3] + up, Vector3.UP)
			faces.append_array(PackedVector3Array([v[0] + up, v[1] + up, v[2] + up, v[0] + up, v[2] + up, v[3] + up]))
	_body(holder, "YardGravel", "gravel", faces)
	shell.finish(holder, Gen.ROOT + "meshes/everglades_ground_yard.res", "Yard", false)

## Sand over the terrain grid: dry sand inland of the coast with a ragged edge, and
## the shallows of the sea floor.
func _beach(holder: Node3D) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 31
	noise.frequency = 0.07
	var chunks: Dictionary = {}
	var nx: int = terrain._nx
	var nz: int = terrain._nz
	for j in nz:
		for i in nx:
			var v := [terrain._vertex(i, j), terrain._vertex(i + 1, j), terrain._vertex(i + 1, j + 1), terrain._vertex(i, j + 1)]
			var centre: Vector3 = (v[0] + v[2]) * 0.5
			if coast_distance(Vector2(centre.x, centre.z)) > 60.0:
				continue
			# The same diagonal as the terrain, so the sand lies flush on it. Taking
			# each half separately keeps the edge from stepping in squares.
			for tri: Array in [[v[0], v[1], v[2]], [v[0], v[2], v[3]]]:
				var mid: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0
				var p := Vector2(mid.x, mid.z)
				var d := coast_distance(p)
				var low: float = minf(tri[0].y, minf(tri[1].y, tri[2].y))
				var take := false
				if Geometry2D.is_point_in_polygon(p, sea):
					take = low > -1.5
				else:
					var edge := L.BEACH_WIDTH - 5.0 + noise.get_noise_2d(p.x, p.y) * 6.0 + noise.get_noise_2d(p.x * 4.0, p.y * 4.0) * 1.8
					# Only the flat sand: river banks cut inland stay muddy.
					take = d < edge and (low > -0.05 or d < 4.0)
				if not take:
					continue
				var key := Vector2i(floori(p.x / 60.0), floori(p.y / 60.0))
				if not chunks.has(key):
					chunks[key] = Gen.Shell.new()
				var up := Vector3.UP * 0.009
				var mk: MeshKit = chunks[key].mk
				mk.poly("sand", [tri[0] + up, tri[1] + up, tri[2] + up], Vector3.UP)
	var n := 0
	for key in chunks:
		(chunks[key] as Gen.Shell).finish(holder, Gen.ROOT + "meshes/everglades_ground_sand_%d.res" % n, "Sand%d" % n, false)
		n += 1

# ------------------------------------------------------------------ structures

## A frame at `p` with local +X along `dir`.
static func frame(p: Vector2, dir: Vector2, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -dir.angle()), Vector3(p.x, y, p.y))

func _structures() -> Node3D:
	var holder := Node3D.new()
	_highway_bridge(holder)
	for f: Array in L.FOOTBRIDGES:
		_footbridge(holder, f[0], L.w(f[1], f[2]), L.w(f[3], f[4]))
	for def: Array in L.BOATS:
		_wreck(holder, def)
	for def: Array in D.DOCKS:
		_dock(holder, def)
	_ford_markers(holder)
	_watchtower(holder, L.w(D.TOWER[0], D.TOWER[1]))
	_offshore_wreck(holder, L.w(1270, 150))
	return holder

func _highway_bridge(holder: Node3D) -> void:
	var site := bridge_site()
	var shell := Gen.Shell.new()
	var flat: float = L.HIGHWAY_BRIDGE.flat
	var ramp: float = L.HIGHWAY_BRIDGE.ramp
	var h: float = L.HIGHWAY_BRIDGE.height
	var width := L.HIGHWAY_WIDTH + 1.2
	shell.push(frame(site[0], site[1]))
	var angle := atan(h / ramp)
	var slope := Vector2(ramp, h).length()
	# Deck: concrete with an asphalt wearing course on top.
	shell.solid("concrete", Vector3(0, h - 0.19, 0), Vector3(flat * 2.0, 0.3, width), "masonry")
	shell.solid("asphalt", Vector3(0, h - 0.015, 0), Vector3(flat * 2.0, 0.05, L.HIGHWAY_WIDTH), "masonry")
	for i in int(flat * 2.0 / 7.0):
		shell.box("road_line", Vector3(-flat + 2.0 + i * 7.0, h + 0.016, 0), Vector3(3.4, 0.008, 0.22))
	for s: float in [-1.0, 1.0]:
		var rot := Vector3(0, 0, -s * rad_to_deg(angle))
		var normal := Vector3(sin(angle) * s, cos(angle), 0)
		var mid := Vector3(s * (flat + ramp * 0.5), h * 0.5 + 0.01, 0)
		shell.solid("concrete", mid - normal * 0.19, Vector3(slope, 0.3, width), "masonry", rot)
		shell.solid("asphalt", mid - normal * 0.015, Vector3(slope, 0.05, L.HIGHWAY_WIDTH), "masonry", rot)
	for side: float in [-1.0, 1.0]:
		var z := side * (width * 0.5 - 0.16)
		shell.solid("concrete_dark", Vector3(0, h + 0.42, z), Vector3(flat * 2.0, 0.16, 0.24), "masonry")
		for i in 10:
			shell.solid("concrete", Vector3(-flat + 0.5 + i * (flat * 2.0 - 1.0) / 9.0, h + 0.17, z), Vector3(0.28, 0.36, 0.2), "masonry")
		for s: float in [-1.0, 1.0]:
			var rot := Vector3(0, 0, -s * rad_to_deg(angle))
			var mid := Vector3(s * (flat + ramp * 0.5), h * 0.5, z)
			shell.solid("concrete_dark", mid + Vector3(0, 0.38, 0), Vector3(slope - 0.3, 0.16, 0.22), "masonry", rot)
			for k in 3:
				var t := (k + 0.5) / 3.0
				shell.solid("concrete", Vector3(s * (flat + ramp * t), h * (1.0 - t) + 0.16, z), Vector3(0.26, 0.34, 0.18), "masonry")
	for x: float in [-6.5, 0.0, 6.5]:
		for z: float in [-3.9, 3.9]:
			shell.solid("concrete_dark", Vector3(x, -1.0 + (h - 0.34) * 0.5 - 0.5, z), Vector3(0.9, h - 0.34 + 3.0, 0.9), "masonry")
		shell.box("concrete", Vector3(x, h - 0.46, 0), Vector3(1.1, 0.26, width - 1.4))
	shell.pop()
	shell.finish(Gen.group(holder, "HighwayBridge"), Gen.ROOT + "meshes/highway_bridge_mesh.res")

func _footbridge(holder: Node3D, label: String, a: Vector2, b: Vector2) -> void:
	var shell := Gen.Shell.new()
	var length := a.distance_to(b)
	var half := L.FOOTBRIDGE_WIDTH * 0.5
	shell.push(frame((a + b) * 0.5, (b - a).normalized()))
	shell.collide("plank", Vector3(0, -0.05, 0), Vector3(length, 0.16, L.FOOTBRIDGE_WIDTH))
	var n := int(length / 0.31)
	for i in n:
		var x := -length * 0.5 + (i + 0.5) * length / n
		var skew := rng.randf_range(-1.4, 1.4)
		var mat := "wood" if rng.randf() < 0.8 else "plywood"
		shell.box(mat, Vector3(x, 0.002 + rng.randf() * 0.006, rng.randf_range(-0.05, 0.05)), Vector3(length / n - 0.025, 0.05, L.FOOTBRIDGE_WIDTH), Vector3(0, skew, 0))
	for z: float in [-half + 0.3, half - 0.3]:
		shell.box("wood_dark", Vector3(0, -0.14, z), Vector3(length - 0.1, 0.2, 0.18))
	var posts := int(length / 3.2) + 1
	for side: float in [-1.0, 1.0]:
		var z := side * (half - 0.06)
		for i in posts:
			var x := -length * 0.5 + 0.2 + i * (length - 0.4) / (posts - 1)
			# Piles run down to the bed.
			shell.box("wood_dark", Vector3(x, -1.0, z), Vector3(0.2, 2.9, 0.2), Vector3.ZERO, 0.03)
			shell.solid("wood_dark", Vector3(x, 0.75, z), Vector3(0.12, 1.0, 0.12), "plank")
		# One stretch of rail has gone.
		var broken := 1 + rng.randi() % maxi(1, posts - 3)
		for i in posts - 1:
			if i == broken and side > 0.0:
				continue
			var x := -length * 0.5 + 0.2 + (i + 0.5) * (length - 0.4) / (posts - 1)
			shell.solid("wood", Vector3(x, 1.18, z), Vector3((length - 0.4) / (posts - 1), 0.09, 0.1), "plank")
	shell.pop()
	shell.finish(Gen.group(holder, label), Gen.ROOT + "meshes/%s_mesh.res" % label.to_snake_case())

## Where a pier begins: a step back from the water's edge along its direction, found
## on the finished terrain. The plan point only has to be near the bank.
func dock_start(def: Array) -> Vector2:
	var p := L.w(def[1], def[2])
	var dir := Vector2(def[3], def[4]).normalized()
	for i in 40:
		if height(p) > -0.05:
			break
		p -= dir * 0.5
	for i in 80:
		if height(p + dir * 0.25) < -0.05:
			return p - dir * 1.4
		p += dir * 0.25
	warnings.append("%s: no water within 20 m" % def[0])
	return p

## A plank pier: [name, x, y, direction x, y, length m, width m].
func _dock(holder: Node3D, def: Array) -> void:
	var shell := Gen.Shell.new()
	var start := dock_start(def)
	var dir := Vector2(def[3], def[4]).normalized()
	routes.append([PackedVector2Array([start, start + dir * 2.0]), float(def[6]) * 0.5 + 0.8])
	var length: float = def[5]
	var width: float = def[6]
	shell.push(frame(start + dir * length * 0.5, dir))
	shell.collide("plank", Vector3(0, -0.04, 0), Vector3(length, 0.16, width))
	var n := int(length / 0.31)
	for i in n:
		var x := -length * 0.5 + (i + 0.5) * length / n
		if i > n - 4 and rng.randf() < 0.3:
			continue
		shell.box("wood" if rng.randf() < 0.75 else "plywood", Vector3(x, 0.014 + rng.randf() * 0.006, 0), Vector3(length / n - 0.03, 0.05, width - rng.randf() * 0.15), Vector3(0, rng.randf_range(-1.5, 1.5), 0))
	for i in int(length / 2.6) + 1:
		var x := -length * 0.5 + 0.2 + i * 2.6
		for z: float in [-width * 0.5 + 0.12, width * 0.5 - 0.12]:
			shell.solid("wood_dark", Vector3(minf(x, length * 0.5 - 0.15), -1.0, z), Vector3(0.22, 2.4 + (0.7 if i % 2 == 0 else 0.0), 0.22), "plank", Vector3.ZERO, 0.04)
	shell.pop()
	shell.finish(Gen.group(holder, def[0]), Gen.ROOT + "meshes/%s_mesh.res" % String(def[0]).to_snake_case())

## The channel's direction where a ford crosses it.
static func ford_direction(f: Array) -> Vector2:
	var centre := L.w(f[1], f[2])
	var best := INF
	var along := Vector2.RIGHT
	var half := 5.0
	for def: Array in L.CHANNELS:
		if def[0] != f[0]:
			continue
		for i in def[1].size() - 1:
			var a := L.w(def[1][i][0], def[1][i][1])
			var c := L.w(def[1][i + 1][0], def[1][i + 1][1])
			var d := centre.distance_to(Geometry2D.get_closest_point_to_segment(centre, a, c))
			if d < best:
				best = d
				along = (c - a).normalized()
				half = L.m(def[1][i][2]) * 0.5
	return along * half

## Painted stakes on both banks and stones breaking the surface, so a ford can be
## found in water too murky to see through.
func _ford_markers(holder: Node3D) -> void:
	var shell := Gen.Shell.new()
	for f: Array in L.FORDS:
		var centre := L.w(f[1], f[2])
		var channel := ford_direction(f)
		var along := channel.normalized()
		var across := along.orthogonal()
		var half := channel.length()
		for side: float in [-1.0, 1.0]:
			for wide: float in [-2.6, 2.6]:
				var p := centre + across * side * (half + 0.2) + along * wide
				var foot := Vector3(p.x, height(p), p.y)
				var lean := Vector3(rng.randf_range(-0.09, 0.09), 0, rng.randf_range(-0.09, 0.09))
				shell.mk.tube("wood_dark", foot + Vector3.DOWN * 0.3, foot + Vector3.UP * 1.45 + lean, 0.07, 0.055, 6)
				shell.mk.tube("paint_white", foot + Vector3.UP * 1.14 + lean * 0.8, foot + Vector3.UP * 1.32 + lean * 0.92, 0.072, 0.068, 6)
		var count := int(half * 2.0 / 1.5)
		for i in count:
			var t := -half + 1.0 + i * (half * 2.0 - 2.0) / maxf(1.0, count - 1.0)
			var p := centre + across * t + along * rng.randf_range(-1.9, 1.9)
			var size := rng.randf_range(0.18, 0.42)
			shell.mk.sphere("concrete_dark", Vector3(p.x, L.WATER_LEVEL - 0.05, p.y), Vector3(size, size * 0.4, size * rng.randf_range(0.6, 1.0)), 0)
	shell.finish(Gen.group(holder, "FordMarkers"), Gen.ROOT + "meshes/ford_markers_mesh.res")

## A beached hull with a walkable deck, a wheelhouse and a gangway back to dry ground.
## Local +X is the bow.
func _wreck(holder: Node3D, def: Array) -> void:
	var label: String = def[0]
	var centre := L.w(def[1], def[2])
	var dir := Vector2(def[3], def[4]).normalized()
	var length: float = def[5]
	var beam: float = def[6]
	var hull: String = def[7]
	var list: float = def[8]
	var shell := Gen.Shell.new()
	var xf := frame(centre, dir)
	shell.push(xf)
	var hl := length * 0.5
	var hb := beam * 0.5
	var deck := 0.3
	# Plan outline, stern to bow: [x, half beam].
	var outline := [[-hl, hb * 0.78], [-hl * 0.72, hb * 0.97], [-hl * 0.1, hb], [hl * 0.35, hb * 0.92], [hl * 0.68, hb * 0.62], [hl * 0.9, hb * 0.3], [hl, 0.06]]
	for i in outline.size() - 1:
		var x: float = (outline[i][0] + outline[i + 1][0]) * 0.5
		var w: float = minf(outline[i][1], outline[i + 1][1])
		var seg: float = outline[i + 1][0] - outline[i][0]
		shell.solid("wood_dark", Vector3(x, deck - 0.09, 0), Vector3(seg, 0.18, maxf(w * 2.0 - 0.1, 0.4)), "floor_wood")
		# Planking out to the hull, a few millimetres under the deck boxes.
		var x0: float = outline[i][0]
		var x1: float = outline[i + 1][0]
		var w0: float = outline[i][1]
		var w1: float = outline[i + 1][1]
		shell.mk.quad("wood", Vector3(x0, deck - 0.006, -w0), Vector3(x1, deck - 0.006, -w1), Vector3(x1, deck - 0.006, w1), Vector3(x0, deck - 0.006, w0), Vector3.UP)
	# Which side faces dry land, and where along it the planking is stove in.
	var inland := 1.0
	var best_dry := INF
	var gap_at := 2
	for side: float in [-1.0, 1.0]:
		for gi in [1, 2, 3]:
			var mx: float = (outline[gi][0] + outline[gi + 1][0]) * 0.5
			var edge := xf * Vector3(mx, 0, side * outline[gi][1])
			var out_dir := (xf.basis * Vector3(0, 0, side))
			for k in 60:
				var q := Vector2(edge.x, edge.z) + Vector2(out_dir.x, out_dir.z) * k * 0.5
				if height(q) > -0.03:
					if k * 0.5 < best_dry:
						best_dry = k * 0.5
						inland = side
						gap_at = gi
					break
	for side: float in [-1.0, 1.0]:
		for i in outline.size() - 1:
			var a := Vector3(outline[i][0], 0, side * outline[i][1])
			var b := Vector3(outline[i + 1][0], 0, side * outline[i + 1][1])
			var mid := (a + b) * 0.5
			var seg := a.distance_to(b)
			var yaw := rad_to_deg(atan2(-(b.z - a.z), b.x - a.x))
			var out := Vector3(0, 0, side)
			# Raked lower planking, under the deck line.
			shell.mk.quad(hull, a + Vector3(0, deck - 0.05, 0), b + Vector3(0, deck - 0.05, 0), Vector3(b.x * 0.94, -1.5, b.z * 0.62), Vector3(a.x * 0.94, -1.5, a.z * 0.62), out)
			shell.mk.quad("wood_dark", a + Vector3(0, deck - 0.05, 0), b + Vector3(0, deck - 0.05, 0), Vector3(b.x * 0.94, -1.5, b.z * 0.62), Vector3(a.x * 0.94, -1.5, a.z * 0.62), -out)
			shell.collide("plank", mid + Vector3(0, -0.5, -side * 0.35), Vector3(seg, 1.5, 0.3), Vector3(0, yaw, 0))
			if side == inland and i == gap_at:
				continue
			var high := 1.25 if i >= 4 else 0.9
			shell.solid(hull, mid + Vector3(0, deck + high * 0.5 - 0.06, 0), Vector3(seg + 0.06, high, 0.12 + 0.002 * i), "plank", Vector3(0, yaw, 0))
			shell.box("rust" if hull != "rust" else "wood_dark", mid + Vector3(0, deck + high - 0.04 + 0.004 * i, 0), Vector3(seg + 0.1, 0.09, 0.22), Vector3(0, yaw, 0))
	shell.solid(hull, Vector3(-hl, deck + 0.38, 0), Vector3(0.16, 0.88, outline[0][1] * 2.0), "plank")
	shell.mk.quad(hull, Vector3(-hl, deck, -outline[0][1]), Vector3(-hl, deck, outline[0][1]), Vector3(-hl * 0.94, -1.5, outline[0][1] * 0.62), Vector3(-hl * 0.94, -1.5, -outline[0][1] * 0.62), Vector3.LEFT)
	# Wheelhouse aft, open towards the bow.
	var wx := -hl * 0.5
	var ww := minf(beam * 0.55, 3.6)
	var wl := minf(length * 0.22, 4.2)
	for side: float in [-1.0, 1.0]:
		shell.solid("siding_white", Vector3(wx, deck + 0.55, side * ww * 0.5), Vector3(wl, 1.1, 0.1), "plank")
		shell.solid("siding_white", Vector3(wx, deck + 2.12, side * ww * 0.5), Vector3(wl, 0.36, 0.1), "plank")
		for x: float in [-wl * 0.5 + 0.08, 0.0, wl * 0.5 - 0.08]:
			shell.solid("wood_dark", Vector3(wx + x, deck + 1.52, side * ww * 0.5), Vector3(0.12, 0.86, 0.09), "plank")
		shell.solid("siding_white", Vector3(wx + wl * 0.5 - 0.06, deck + 1.15, side * (ww * 0.5 - 0.4)), Vector3(0.1, 2.29, 0.7), "plank")
	shell.solid("siding_white", Vector3(wx - wl * 0.5 + 0.06, deck + 1.15, 0), Vector3(0.1, 2.29, ww - 0.12), "plank")
	shell.solid("rust", Vector3(wx, deck + 2.36, 0), Vector3(wl + 0.5, 0.1, ww + 0.4), "sheet")
	shell.box("metal_black", Vector3(wx + wl * 0.28, deck + 0.9, 0), Vector3(0.5, 0.3, 1.2), Vector3(0, 0, -12))
	# Mast and booms lean with the way she settled.
	var lean := Basis(Vector3.RIGHT, deg_to_rad(list * inland))
	var foot := Vector3(hl * 0.18, deck - 0.02, -inland * 0.4)
	var top := foot + lean * Vector3(0, length * 0.38, 0)
	shell.mk.tube("rust", foot, top, 0.14, 0.07, 7)
	shell.collide("sheet", foot + Vector3(0, 1.2, 0), Vector3(0.3, 2.4, 0.3))
	shell.mk.tube("rust", foot.lerp(top, 0.55), foot.lerp(top, 0.55) + lean * Vector3(length * 0.26, -0.4, 0), 0.06, 0.04, 6)
	shell.mk.tube("steel_dark", top, Vector3(hl * 0.92, deck + 1.1, 0), 0.012, 0.012, 4)
	shell.mk.tube("steel_dark", top, Vector3(wx, deck + 2.4, 0), 0.012, 0.012, 4)
	shell.pop()
	# Gangway from the breach to the nearest dry ground.
	var gx: float = (outline[gap_at][0] + outline[gap_at + 1][0]) * 0.5
	var from := xf * Vector3(gx, 0, inland * (outline[gap_at][1] - 0.1))
	var away := xf.basis * Vector3(0, 0, inland)
	var out2 := Vector2(away.x, away.z).normalized()
	var reach := minf(best_dry, 28.0) + 2.4
	if best_dry > 27.0:
		warnings.append("%s: dry ground is %.1f m from the hull" % [label, best_dry])
	var run := 2.6
	var p0 := Vector2(from.x, from.z)
	shell.push(frame(p0, out2))
	var tilt := rad_to_deg(atan((deck - 0.03) / run))
	shell.collide("plank", Vector3(run * 0.5, (deck + 0.03) * 0.5 - 0.06, 0), Vector3(Vector2(run, deck - 0.03).length(), 0.12, 1.8), Vector3(0, 0, -tilt))
	shell.box("wood", Vector3(run * 0.5, (deck + 0.03) * 0.5 - 0.03, 0), Vector3(Vector2(run, deck - 0.03).length(), 0.06, 1.8), Vector3(0, 0, -tilt))
	if reach > run:
		shell.collide("plank", Vector3((run + reach) * 0.5, -0.04, 0), Vector3(reach - run, 0.14, 1.8))
		var n := int((reach - run) / 0.31)
		for i in n:
			var x := run + (i + 0.5) * (reach - run) / n
			shell.box("wood", Vector3(x, 0.006 + rng.randf() * 0.006, 0), Vector3((reach - run) / n - 0.025, 0.045, 1.8), Vector3(0, rng.randf_range(-2.0, 2.0), 0))
		for i in int((reach - run) / 2.4) + 1:
			for z: float in [-0.75, 0.75]:
				shell.box("wood_dark", Vector3(run + 0.3 + i * 2.4, -1.0, z), Vector3(0.18, 2.0, 0.18), Vector3.ZERO, 0.03)
	shell.pop()
	var node := Gen.group(holder, label)
	shell.finish(node, Gen.ROOT + "meshes/%s_mesh.res" % label.to_snake_case())
	clear_circles.append([centre, length * 0.5 + 2.0])
	routes.append([PackedVector2Array([p0, p0 + out2 * reach]), 2.0])
	# Deck cargo and the way aboard, for the dressing pass.
	var marks := Gen.group(node, "Cargo")
	for item: Array in D.CARGO.get(label, []):
		var local := Vector3(float(item[1]) * hl, deck + 0.002, float(item[2]) * hb * inland)
		var at := xf * Transform3D(Basis(Vector3.UP, deg_to_rad(item[3])), local)
		if item.size() > 4:
			Gen.piece(marks, "map_container", String(item[0]).to_pascal_case(), at, {"kind": item[0], "label": item[4], "table": item[5]})
		else:
			Gen.piece(marks, "map_prop", String(item[0]).to_pascal_case(), at, {"kind": item[0], "solid": true})
	var aboard := xf * Vector3(gx, deck + 0.05, 0)
	Gen.piece(marks, "map_landmark", "Aboard", Gen.at(aboard), {"id": "lm_" + label.to_snake_case()})

func _watchtower(holder: Node3D, at: Vector2) -> void:
	var shell := Gen.Shell.new()
	shell.push(Gen.at(Vector3(at.x, 0, at.y), 14.0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var foot := Vector3(sx * 2.0, 0, sz * 2.0)
			var head := Vector3(sx * 1.35, 8.2, sz * 1.35)
			shell.mk.tube("wood_dark", foot, head, 0.16, 0.13, 6)
			shell.collide("plank", (foot + head) * 0.5 * Vector3(1, 0, 1) + Vector3(0, 1.5, 0), Vector3(0.34, 3.0, 0.34))
	for level in 3:
		var y0 := 0.25 + level * 2.65
		var y1 := y0 + 2.5
		var r0 := 2.0 - y0 / 8.2 * 0.65
		var r1 := 2.0 - y1 / 8.2 * 0.65
		for s: float in [-1.0, 1.0]:
			shell.mk.tube("wood", Vector3(-r0, y0, s * r0), Vector3(r1, y1, s * r1), 0.06, 0.06, 4)
			shell.mk.tube("wood", Vector3(r0, y0, s * r0), Vector3(-r1, y1, s * r1), 0.055, 0.055, 4)
			shell.mk.tube("wood", Vector3(s * r0, y0, -r0), Vector3(s * r1, y1, r1), 0.058, 0.058, 4)
			shell.mk.tube("wood", Vector3(s * r1, y1, -r1), Vector3(s * r1, y1, r1), 0.07, 0.07, 4)
			shell.mk.tube("wood", Vector3(-r1, y1, s * r1), Vector3(r1, y1, s * r1), 0.072, 0.072, 4)
	shell.box("wood", Vector3(0, 8.28, 0), Vector3(3.6, 0.16, 3.6))
	for s: float in [-1.0, 1.0]:
		shell.box("plywood", Vector3(0, 8.85, s * 1.72), Vector3(3.44, 0.98, 0.07))
		shell.box("plywood", Vector3(s * 1.72, 8.84, 0), Vector3(0.07, 0.96, 3.36))
		for z: float in [-1.0, 1.0]:
			shell.box("wood_dark", Vector3(s * 1.6, 9.4, z * 1.6), Vector3(0.12, 2.1, 0.12))
	for s: float in [-1.0, 1.0]:
		shell.box("rust", Vector3(0, 10.62, s * 1.0), Vector3(4.2, 0.06, 2.15), Vector3(s * 14.0, 0, 0))
	for i in 24:
		shell.box("wood_dark", Vector3(0, 0.35 + i * 0.34, 2.12 - i * 0.028), Vector3(0.5, 0.05, 0.06))
	for x: float in [-0.28, 0.28]:
		shell.mk.tube("wood_dark", Vector3(x, 0, 2.2), Vector3(x, 8.3, 1.52), 0.04, 0.04, 4)
	shell.pop()
	shell.finish(Gen.group(holder, "Watchtower"), Gen.ROOT + "meshes/watchtower_mesh.res")
	clear_circles.append([at, 5.0])

## A rusted freighter lying out to sea: silhouette only.
func _offshore_wreck(holder: Node3D, at: Vector2) -> void:
	var shell := Gen.Shell.new()
	shell.push(Transform3D(Basis.from_euler(Vector3(deg_to_rad(9), deg_to_rad(-24), deg_to_rad(3))), Vector3(at.x, -1.0, at.y)))
	shell.mk.extrude("rust", PackedVector2Array([Vector2(-14, -2.0), Vector2(12, -2.0), Vector2(17, 2.4), Vector2(-15, 2.0)]), 6.0)
	shell.collide("sheet", Vector3(0.5, 0.2, 0), Vector3(29, 4.2, 6.0))
	shell.box("siding_grey", Vector3(-9.0, 3.4, 0), Vector3(6.5, 2.9, 4.8))
	shell.box("metal_grey", Vector3(-9.6, 5.5, 0), Vector3(3.2, 1.5, 3.4))
	shell.mk.tube("rust", Vector3(-12.2, 4.6, 0), Vector3(-12.6, 8.4, 0), 0.7, 0.55, 8)
	for x: float in [-1.0, 7.0]:
		shell.mk.tube("steel_dark", Vector3(x, 2.0, 0), Vector3(x + 0.6, 8.0, 0), 0.16, 0.09, 6)
		shell.mk.tube("steel_dark", Vector3(x + 0.5, 6.8, 0), Vector3(x + 5.0, 3.0, 0), 0.07, 0.07, 5)
	shell.pop()
	shell.finish(Gen.group(holder, "OffshoreWreck"), Gen.ROOT + "meshes/offshore_wreck_mesh.res")

# ------------------------------------------------------------------ buildings

func _buildings() -> Node3D:
	var holder := Node3D.new()
	holder.name = "Buildings"
	for district: String in L.BUILDINGS:
		var group := Gen.group(holder, district.to_pascal_case())
		for def: Array in L.BUILDINGS[district]:
			var inst: Node3D = (load(Gen.ROOT + "buildings/%s.tscn" % def[0]) as PackedScene).instantiate()
			inst.transform = building_transform(def)
			group.add_child(inst, true)
	return holder

# ------------------------------------------------------------------ vegetation

var _scatter: Dictionary = {}   # kind -> [points, yaws, scales]

func _add(kind: String, p: Vector3, scale_lo := 0.85, scale_hi := 1.15) -> void:
	if Eden.keeps_clear(Vector2(p.x, p.z), kind):
		return
	if not _scatter.has(kind):
		_scatter[kind] = [PackedVector3Array(), PackedFloat32Array(), PackedFloat32Array()]
	var s: Array = _scatter[kind]
	var pts: PackedVector3Array = s[0]
	pts.append(p)
	s[0] = pts
	var yaws: PackedFloat32Array = s[1]
	yaws.append(snappedf(rng.randf_range(0.0, 360.0), 0.1))
	s[1] = yaws
	var scales: PackedFloat32Array = s[2]
	scales.append(snappedf(rng.randf_range(scale_lo, scale_hi), 0.01))
	s[2] = scales

## Dry, open ground where something can grow.
func _plantable(p: Vector2, building_margin: float, route_margin: float) -> bool:
	if height(p) < -0.02 or near_building(p, building_margin) or near_route(p, route_margin) or in_clear_circle(p):
		return false
	return not D.in_yard(p) and not _under_bridge(p, -3.0)

## Jittered points over a pixel polygon.
func _fill(poly_px: Array, spacing: float) -> Array:
	var poly := _world_line(poly_px)
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var out := []
	var z := box.position.y
	var row := 0
	while z < box.end.y:
		var x := box.position.x + (spacing * 0.5 if row % 2 else 0.0)
		while x < box.end.x:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-0.36, 0.36), rng.randf_range(-0.36, 0.36)) * spacing
			if Geometry2D.is_point_in_polygon(p, poly):
				out.append(p)
			x += spacing
		z += spacing * 0.87
		row += 1
	return out

func _vegetation() -> Node3D:
	var holder := Node3D.new()
	var limit := ZoneEverglades.BOUNDS.grow(14.0)
	# Palms: dense groves, loose stands and the plan's single dots.
	var trunks: Array = []
	var plant_palm := func(p: Vector2, margin: float) -> bool:
		if not limit.has_point(p) or not _plantable(p, 3.4, margin):
			return false
		if trunks.any(func(q): return (q as Vector2).distance_to(p) < 2.4):
			return false
		trunks.append(p)
		_add("tree_palm", Vector3(p.x, height(p), p.y), 0.82, 1.22)
		return true
	for grove: Array in L.GROVES:
		for p: Vector2 in _fill(grove, 4.4):
			if plant_palm.call(p, 1.2) and rng.randf() < 0.45:
				var q := p + Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0))
				if _plantable(q, 2.0, 1.0):
					_add("palmetto", Vector3(q.x, height(q), q.y), 0.8, 1.3)
	for stand: Array in L.STANDS:
		for p: Vector2 in _fill(stand[1], float(stand[0])):
			plant_palm.call(p, 1.4)
	for dot: Array in L.PALMS:
		var base := L.w(dot[0], dot[1])
		for k in 14:
			if plant_palm.call(base + Vector2.from_angle(k * 2.4) * k * 0.35, 0.8):
				break
	# Palms past the walls, so the world doesn't end at a bare line.
	var b: Rect2 = ZoneEverglades.BOUNDS
	for p: Vector2 in _fill([[-240, -100], [1900, -100], [1900, 1680], [-240, 1680]], 8.5):
		if b.grow(2.0).has_point(p) or not b.grow(34.0).has_point(p) or height(p) < -0.02:
			continue
		if not near_route(p, 2.0) and not Geometry2D.is_point_in_polygon(p, sea):
			_add("tree_palm", Vector3(p.x, 0, p.y), 0.9, 1.35)
	var noise := FastNoiseLite.new()
	noise.seed = 8
	noise.frequency = 0.055
	# Undergrowth over the open land, thicker where the noise is high.
	for p: Vector2 in _fill([[0, 0], [1703, 0], [1703, 1500], [0, 1500]], 2.3):
		if not _plantable(p, 1.2, 0.6):
			continue
		var n := noise.get_noise_2d(p.x, p.y)
		var beach := on_beach(p)
		var roll := rng.randf()
		if beach:
			if roll < 0.012:
				_add("driftwood", Vector3(p.x, 0.0, p.y), 0.6, 1.2)
			elif roll < 0.05 and coast_distance(p) > 9.0:
				_add("grass_tuft", Vector3(p.x, 0.0, p.y), 0.8, 1.4)
			continue
		if n > 0.12:
			if roll < 0.2:
				_add("sawgrass_clump", Vector3(p.x, 0.0, p.y), 0.4, 0.75)
			elif roll < 0.28:
				_add("palmetto", Vector3(p.x, 0.0, p.y), 0.65, 1.15)
			elif roll < 0.33:
				_add("bush", Vector3(p.x, -0.12, p.y), 0.55, 1.0)
		elif roll < 0.16:
			_add("grass_tuft", Vector3(p.x, 0.0, p.y), 0.8, 1.7)
	_water_plants(noise)
	for kind: String in _scatter:
		var s: Array = _scatter[kind]
		# Split into patches so each is a manageable node.
		var cells: Dictionary = {}
		for i in (s[0] as PackedVector3Array).size():
			var p: Vector3 = s[0][i]
			var key := Vector2i(floori(p.x / 90.0), floori(p.z / 90.0))
			if not cells.has(key):
				cells[key] = [PackedVector3Array(), PackedFloat32Array(), PackedFloat32Array()]
			var c: Array = cells[key]
			for k in 3:
				var arr = c[k]
				arr.append(s[k][i])
				c[k] = arr
		print("BUILD scatter %s: %d" % [kind, (s[0] as PackedVector3Array).size()])
		var group := Gen.group(holder, kind.to_pascal_case())
		var n := 0
		for key in cells:
			Gen.piece(group, "map_scatter", "%s%d" % [kind.to_pascal_case(), n], Transform3D.IDENTITY, {"kind": kind, "solid": kind in ["tree_palm", "driftwood"], "points": cells[key][0], "yaws": cells[key][1], "scales": cells[key][2]})
			n += 1
	return holder

## Lilypads, duckweed, sawgrass and cattails in the rivers; the open sea stays bare.
func _water_plants(noise: FastNoiseLite) -> void:
	var float_y := L.WATER_LEVEL + 0.022
	var b: Rect2 = ZoneEverglades.BOUNDS
	var z := b.position.y
	while z < b.end.y:
		var x := b.position.x
		while x < b.end.x:
			var p := Vector2(x + rng.randf_range(-0.8, 0.8), z + rng.randf_range(-0.8, 0.8))
			x += 1.9
			var h := height(p)
			if h > -0.1 or _in_open_sea(p) or in_clear_circle(p) or _near_crossing(p):
				continue
			var n := noise.get_noise_2d(p.x * 0.9 + 200.0, p.y * 0.9)
			var roll := rng.randf()
			var turf := noise.get_noise_2d(p.x * 1.7 - 90.0, p.y * 1.7 + 40.0)
			if h > -0.45:
				# The waterline: grass standing in it.
				if roll < 0.46:
					_add("sawgrass_clump", Vector3(p.x, h, p.y), 0.6, 1.05)
				elif roll < 0.58:
					_add("cattail_reeds", Vector3(p.x, h, p.y), 0.7, 1.1)
				elif roll < 0.8:
					_add("lilypad_patch", Vector3(p.x, float_y + rng.randf() * 0.004, p.y), 0.55, 0.85)
			elif h > -1.7:
				# Shallow margins: thick pads and reeds rooted in the mud.
				if n > -0.3 and roll < 0.55:
					_add("lilypad_cluster" if rng.randf() < 0.55 else "lilypad_patch", Vector3(p.x, float_y + rng.randf() * 0.004, p.y), 0.75, 1.25)
				elif n > -0.02 and roll < 0.82:
					_add("duckweed_mat", Vector3(p.x, float_y - 0.008 + rng.randf() * 0.003, p.y), 0.8, 1.35)
				elif turf > 0.1 and roll < 0.94:
					_add("grass_raft", Vector3(p.x, float_y - 0.006, p.y), 0.8, 1.3)
				elif roll > 0.9:
					_add("sawgrass_clump", Vector3(p.x, h, p.y), 1.0, 1.4)
				elif roll > 0.86:
					_add("cattail_reeds", Vector3(p.x, h, p.y), 1.1, 1.45)
			else:
				# Open channel: broad rafts with water between them to swim through.
				if turf > 0.24 and roll < 0.34:
					_add("grass_raft", Vector3(p.x, float_y - 0.006, p.y), 0.75, 1.35)
				elif n > 0.02 and roll < 0.36:
					_add("lilypad_cluster" if rng.randf() < 0.3 else "lilypad_patch", Vector3(p.x, float_y + rng.randf() * 0.004, p.y), 0.8, 1.2)
				elif n > 0.2 and roll < 0.62:
					_add("duckweed_mat", Vector3(p.x, float_y - 0.008, p.y), 0.8, 1.3)
				elif roll > 0.955:
					_add("lilypad_patch", Vector3(p.x, float_y, p.y), 0.5, 0.8)
		z += 1.9

func _in_open_sea(p: Vector2) -> bool:
	# The estuary behind the beaches is river; past the coastline it is open water.
	return Geometry2D.is_point_in_polygon(p, sea) and (p.y < L.w(0, 330).y or p.x > L.w(920, 0).x)

## Keeps plants off the fords, bridge decks and piers.
func _near_crossing(p: Vector2) -> bool:
	for f: Array in L.FOOTBRIDGES:
		if line_distance(PackedVector2Array([L.w(f[1], f[2]), L.w(f[3], f[4])]), p) < L.FOOTBRIDGE_WIDTH * 0.5 + 1.4:
			return true
	for def: Array in D.DOCKS:
		var start := dock_start(def)
		if line_distance(PackedVector2Array([start, start + Vector2(def[3], def[4]).normalized() * float(def[5])]), p) < float(def[6]) * 0.5 + 1.6:
			return true
	return _under_bridge(p, 1.0)

# ------------------------------------------------------------------ markers

func _markers() -> Node3D:
	var holder := Node3D.new()
	var insertions := Gen.group(holder, "Insertions")
	for def: Array in D.INSERTIONS:
		var p := L.w(def[1], def[2])
		var look := L.w(def[3], def[4]) - p
		Gen.piece(insertions, "map_insertion", String(def[0]).to_pascal_case(), Gen.at(Vector3(p.x, 0, p.y), rad_to_deg(atan2(-look.x, -look.y))), {"id": def[0]})
	var exits := Gen.group(holder, "Extractions")
	for def: Array in D.EXTRACTIONS:
		var p := L.w(def[1], def[2])
		var off := L.w(def[3], def[4]) - p
		Gen.piece(exits, "map_extraction", String(def[0]).to_pascal_case(), Gen.at(Vector3(p.x, 0, p.y)), {"id": def[0], "title": def[5], "zone_offset": Vector3(off.x, 0, off.y), "radius": 6.0, "countdown": def[6], "noise_radius": def[7], "condition": def[8]})
	var marks := Gen.group(holder, "Landmarks")
	for def: Array in D.LANDMARKS:
		var p := L.w(def[1], def[2])
		Gen.piece(marks, "map_landmark", String(def[0]).to_pascal_case(), Gen.at(Vector3(p.x, maxf(height(p), 0.0) + 0.05, p.y)), {"id": def[0]})
	var map := Gen.group(holder, "RaidMap")
	for def: Array in D.PLACES:
		var p := L.w(def[1], def[2])
		Gen.piece(map, "map_poi", String(def[0]).to_pascal_case().validate_node_name(), Gen.at(Vector3(p.x, 0, p.y)), {"title": def[0]})
		var size := Vector2(L.m(def[3]), L.m(def[4]))
		Gen.piece(map, "map_region", String(def[0]).to_pascal_case().validate_node_name() + "Area", Gen.at(Vector3(p.x, 0, p.y)), {"type": "area", "title": def[0], "size": size, "color": Color(0.5, 0.62, 0.45)})
	var trails := Gen.group(map, "Roads")
	var i := 0
	for line: Array in L.DIRT_ROADS:
		Gen.piece(trails, "map_path", "Track%d" % i, Transform3D.IDENTITY, {"points": _world_line(line), "width": L.DIRT_WIDTH, "color": Color(0.38, 0.3, 0.18, 0.8)})
		i += 1
	Gen.piece(trails, "map_path", "CoastHighway", Transform3D.IDENTITY, {"points": _world_line(L.HIGHWAY), "width": L.HIGHWAY_WIDTH, "color": Color(0.32, 0.31, 0.29, 0.95)})
	for f: Array in L.FOOTBRIDGES:
		Gen.piece(trails, "map_path", f[0], Transform3D.IDENTITY, {"points": PackedVector2Array([L.w(f[1], f[2]), L.w(f[3], f[4])]), "width": 4.0, "color": Color(0.5, 0.38, 0.2, 1.0)})
	return holder
