extends Node
## Grows the Everglades west and south into wilderness. Run once; after that the scenes
## in scenes/maps/everglades/wilds are edited by hand.
##   godot --headless --path . res://tools/maps/everglades_wilds/build.tscn -- [--no-plants] [--force]
## It owns the wilds scenes, the Wild* and Pond* terrain channels and the boundary
## walls, and moves the two highway roadblocks. It never reruns the first generator.
## Without --force it leaves existing vegetation scenes alone.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const World := preload("res://tools/maps/everglades/world.gd")
const P := preload("res://tools/maps/everglades_wilds/plan.gd")

const MAP_DIR := "res://scenes/maps/everglades/"
const WILDS := MAP_DIR + "wilds/"
const BACKDROP := ["res://scenes/maps/everglades/districts/terrain.tscn", "res://scenes/maps/everglades/districts/ground.tscn",
	"res://scenes/maps/everglades/wilds/roads.tscn", "res://scenes/maps/everglades/wilds/crossings.tscn"]
## Water-distance grid.
const STEP := 2.5
const SOLID := ["tree_", "fallen_trunk", "stump", "driftwood"]

var terrain: MapRiverTerrain
var rng := RandomNumberGenerator.new()
var warnings: Array = []
var _grid := Rect2(P.TERRAIN_AT.x - P.TERRAIN_SIZE.x * 0.5, P.TERRAIN_AT.z - P.TERRAIN_SIZE.y * 0.5, P.TERRAIN_SIZE.x, P.TERRAIN_SIZE.y)
var _gw := 0
var _water := PackedInt32Array()
## area name -> {kind -> [[position, yaw, scale], ...]}
var _plants: Dictionary = {}
## Tree trunks already placed, hashed by 4 m cell.
var _trunks: Dictionary = {}
var _forest := FastNoiseLite.new()
var _patch := FastNoiseLite.new()

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	rng.seed = 90210
	_forest.seed = 5
	_forest.frequency = 0.016
	_patch.seed = 23
	_patch.frequency = 0.045
	DirAccess.make_dir_recursive_absolute(WILDS)
	DirAccess.make_dir_recursive_absolute(MAP_DIR + "meshes")
	_terrain()
	_distances()
	_roads()
	_crossings()
	_life()
	_roadblocks()
	var files := ["roads", "crossings", "life"]
	if not "--no-plants" in args:
		_tidy_old_plants()
		if ResourceLoader.exists(WILDS + "south_lakes.tscn") and not "--force" in args:
			print("WILDS vegetation scenes exist; kept as they are (use --force to replace)")
		else:
			_vegetate()
		for area: Array in P.AREAS:
			files.append(area[0])
		files.append("backdrop")
	_link(files)
	for w: String in warnings:
		push_warning(w)
		print("WILDS WARNING ", w)
	print("WILDS done")
	terrain.free()
	get_tree().quit()

# ------------------------------------------------------------------ geometry helpers

static func v2(a: Array) -> Vector2:
	return Vector2(a[0], a[1])

static func line(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for a: Array in points:
		out.append(v2(a))
	return out

func height(p: Vector2) -> float:
	return terrain.height_at(p - Vector2(P.TERRAIN_AT.x, P.TERRAIN_AT.z))

static func line_distance(pts: PackedVector2Array, p: Vector2) -> float:
	return World.line_distance(pts, p)

func road_distance(p: Vector2) -> float:
	return minf(line_distance(line(P.HIGHWAY_NORTH), p), line_distance(line(P.HIGHWAY_SOUTH), p))

func near_camp(p: Vector2, margin: float) -> bool:
	return P.CAMPS.any(func(c): return p.distance_to(Vector2(c[1], c[2])) < c[3] + margin)

func near_ford(p: Vector2, margin: float) -> bool:
	return P.FORDS.any(func(f): return p.distance_to(Vector2(f[1], f[2])) < margin)

## The nearest dry spot to `p`, so markers never start in the water.
func dry(p: Vector2, label: String) -> Vector2:
	for k in 200:
		var q := p + Vector2.from_angle(k * 2.4) * sqrt(float(k)) * 1.2
		if height(q) > -0.02 and height(q + Vector2(1.5, 0)) > -0.02 and height(q - Vector2(1.5, 0)) > -0.02 and road_distance(q) > 7.0:
			if k > 12:
				warnings.append("%s moved %.0f m to find dry ground" % [label, q.distance_to(p)])
			return q
	warnings.append("%s: no dry ground near %s" % [label, p])
	return p

func at(p: Vector2, yaw := 0.0, lift := 0.0) -> Transform3D:
	return Gen.at(Vector3(p.x, maxf(height(p), 0.0) + lift, p.y), yaw)

# ------------------------------------------------------------------ terrain

func _terrain() -> void:
	var path := MAP_DIR + "districts/terrain.tscn"
	var root: Node3D = (load(path) as PackedScene).instantiate()
	var rivers: MapRiverTerrain = root.get_node("Rivers")
	var old := rivers.channels()
	if rivers.size != P.TERRAIN_SIZE:
		# Growing the grid moves its centre; the old channels stay where they were.
		for c: RiverChannel in old:
			c.position += Vector3(-P.TERRAIN_AT.x, 0, -P.TERRAIN_AT.z)
		rivers.size = P.TERRAIN_SIZE
		rivers.position = P.TERRAIN_AT
	for c: Node in old:
		if String(c.name).begins_with("Wild") or String(c.name).begins_with("Pond"):
			rivers.remove_child(c)
			c.free()
	for def: Array in P.CHANNELS:
		_split_channel(rivers, def[0], line(def[2]), def[1])
	_channel(rivers, "WildCreek", line(P.CREEK), 7.0, P.FORD, 2.0)
	for def: Array in P.BASINS:
		_channel(rivers, def[0], _ragged(line(def[3])), 10.0, def[1], def[2], true)
	terrain = rivers
	terrain.compute_heights()
	_relief(rivers)
	terrain.compute_heights()
	_check_fords()
	var b := P.BOUNDS
	var walls := root.get_node("Bounds").get_children()
	var edges := [[Vector3(b.get_center().x, 1.5, b.position.y - 0.5), Vector3(b.size.x + 2, 10, 1)], [Vector3(b.get_center().x, 1.5, b.end.y + 0.5), Vector3(b.size.x + 2, 10, 1)],
		[Vector3(b.position.x - 0.5, 1.5, b.get_center().y), Vector3(1, 10, b.size.y + 2)], [Vector3(b.end.x + 0.5, 1.5, b.get_center().y), Vector3(1, 10, b.size.y + 2)]]
	for i in 4:
		var shape := BoxShape3D.new()
		shape.size = edges[i][1]
		(walls[i] as CollisionShape3D).shape = shape
		(walls[i] as CollisionShape3D).position = edges[i][0]
	Gen.save_scene(root, path)
	# Keep a private copy for height queries.
	root.get_node("Rivers").owner = null
	root.remove_child(rivers)
	root.free()

func _channel(rivers: Node, label: String, pts: PackedVector2Array, width: float, depth: float, bank: float, filled := false, raised := false, dry_cut := false) -> void:
	var c := RiverChannel.new()
	var curve := Curve3D.new()
	for p in pts:
		curve.add_point(Vector3(p.x - P.TERRAIN_AT.x, 0, p.y - P.TERRAIN_AT.z))
	c.curve = curve
	c.width = width
	c.depth = depth
	c.bank = bank
	c.filled = filled
	c.raised = raised
	c.dry = dry_cut
	c.smooth = raised
	Gen.node(rivers, c, label)

## A deep channel broken at its fords, as the first map's rivers are.
func _split_channel(rivers: Node, label: String, pts: PackedVector2Array, width: float) -> void:
	var samples: Array = []   # [position, distance along]
	var run := 0.0
	for i in pts.size() - 1:
		var n := maxi(1, ceili(pts[i].distance_to(pts[i + 1])))
		for k in n:
			samples.append([pts[i].lerp(pts[i + 1], float(k) / n), run + pts[i].distance_to(pts[i + 1]) * k / n])
		run += pts[i].distance_to(pts[i + 1])
	samples.append([pts[pts.size() - 1], run])
	var gaps: Array = []
	for f: Array in P.FORDS:
		if f[0] != label:
			continue
		var target := Vector2(f[1], f[2])
		var best: Array = samples[0]
		for s in samples:
			if (s[0] as Vector2).distance_to(target) < (best[0] as Vector2).distance_to(target):
				best = s
		var reach := width * 0.5 + 2.4
		gaps.append([best[1] - reach, best[1] + reach])
		var across := PackedVector2Array(samples.filter(func(s): return absf(s[1] - best[1]) <= reach).map(func(s): return s[0]))
		_channel(rivers, "%sFord%d" % [label, gaps.size()], across, width, P.FORD, 1.2)
	var part := PackedVector2Array()
	var parts := 0
	for i in samples.size():
		var s: Array = samples[i]
		if gaps.any(func(g): return s[1] > g[0] and s[1] < g[1]):
			if part.size() > 1:
				_channel(rivers, "%s%d" % [label, parts], _thin(part), width, P.DEEP, P.BANK)
				parts += 1
			part = PackedVector2Array()
		else:
			part.append(s[0])
	if part.size() > 1:
		_channel(rivers, "%s%d" % [label, parts], _thin(part), width, P.DEEP, P.BANK)

static func _thin(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size():
		if i % 3 == 0 or i == pts.size() - 1:
			out.append(pts[i])
	return out

## A traced outline broken into inlets and points, so no shore runs straight.
func _ragged(outline: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var n := maxi(1, int(a.distance_to(b) / 6.0))
		for k in n:
			var push := rng.randf_range(-3.2, 3.2) if k > 0 else rng.randf_range(-1.5, 1.5)
			out.append(a.lerp(b, float(k) / n) + (b - a).normalized().orthogonal() * push)
	return out

func _check_fords() -> void:
	for f: Array in P.FORDS:
		var centre := Vector2(f[1], f[2])
		var across := _flow_at(f).orthogonal()
		var deepest := 0.0
		for i in range(-14, 15):
			deepest = minf(deepest, height(centre + across * i))
		print("WILDS %s: lowest ground %.2f" % [f[3], deepest])
		if deepest < -0.62:
			warnings.append("%s is too deep (%.2f)" % [f[3], deepest])

## The channel's direction where a ford crosses it.
func _flow_at(f: Array) -> Vector2:
	var centre := Vector2(f[1], f[2])
	var best := INF
	var along := Vector2.RIGHT
	for def: Array in P.CHANNELS:
		if def[0] != f[0]:
			continue
		var pts := line(def[2])
		for i in pts.size() - 1:
			var d := centre.distance_to(Geometry2D.get_closest_point_to_segment(centre, pts[i], pts[i + 1]))
			if d < best:
				best = d
				along = (pts[i + 1] - pts[i]).normalized()
	return along

## Low hummocks and flooded sloughs, so the swamp isn't a sheet. Rises are dry
## ground to walk and plant; sloughs are ankle deep and cut nothing off.
func _relief(rivers: Node) -> void:
	var made := {true: 0, false: 0}
	var taken: Array = []
	var tries := 0
	while tries < 6000 and (made[true] < 30 or made[false] < 26):
		tries += 1
		var p := Vector2(rng.randf_range(P.BOUNDS.position.x + 14, P.BOUNDS.end.x - 14), rng.randf_range(P.BOUNDS.position.y + 14, P.BOUNDS.end.y - 14))
		var raised: bool = made[true] < 30 and (made[false] >= 26 or rng.randf() < 0.5)
		var r := rng.randf_range(8.0, 19.0)
		if P.OLD.grow(r + 6.0).has_point(p) or road_distance(p) < r + 14.0 or near_camp(p, r + 8.0) or near_ford(p, r + 12.0):
			continue
		if P.SPAWNS.any(func(s): return p.distance_to(Vector2(s[1], s[2])) < r + 4.0) or p.distance_to(v2(P.INSERTION.at)) < r + 12.0:
			continue
		if taken.any(func(q): return p.distance_to(q[0]) < r + q[1]):
			continue
		var wet := false
		for k in 8:
			if height(p + Vector2.from_angle(k * TAU / 8.0) * (r + 5.0)) < -0.02:
				wet = true
		if wet or height(p) < -0.02:
			continue
		var outline := PackedVector2Array()
		var turn := rng.randf_range(0, TAU)
		var squash := rng.randf_range(0.55, 1.0)
		for k in 10:
			var q := Vector2.from_angle(k * TAU / 10.0) * r * rng.randf_range(0.65, 1.15)
			outline.append(p + Vector2(q.x, q.y * squash).rotated(turn))
		if raised:
			_channel(rivers, "WildRise%d" % made[true], outline, 10.0, rng.randf_range(0.4, 0.95), minf(r * 0.8, 9.0), true, true)
		else:
			_channel(rivers, "WildSlough%d" % made[false], outline, 10.0, rng.randf_range(0.42, 0.58), 4.0, true)
		taken.append([p, r])
		made[raised] += 1
	print("WILDS relief: %d rises, %d sloughs" % [made[true], made[false]])

## Distance from every grid cell to the nearest water, by flood fill.
func _distances() -> void:
	_gw = int(_grid.size.x / STEP)
	_water.resize(_gw * _gw)
	_water.fill(1000)
	var queue: Array[int] = []
	for j in _gw:
		for i in _gw:
			var p := _grid.position + (Vector2(i, j) + Vector2(0.5, 0.5)) * STEP
			# Sloughs are shallow flood, not shore.
			if height(p) < -0.6:
				_water[j * _gw + i] = 0
				queue.append(j * _gw + i)
	var head := 0
	while head < queue.size():
		var k := queue[head]
		head += 1
		for n: int in [k - 1, k + 1, k - _gw, k + _gw]:
			if n >= 0 and n < _water.size() and _water[n] > _water[k] + 1:
				_water[n] = _water[k] + 1
				queue.append(n)

func water_distance(p: Vector2) -> float:
	var c := Vector2i((p - _grid.position) / STEP).clamp(Vector2i.ZERO, Vector2i(_gw - 1, _gw - 1))
	return _water[c.y * _gw + c.x] * STEP

# ------------------------------------------------------------------ road and fords

func _roads() -> void:
	var holder := Node3D.new()
	holder.name = "WildRoads"
	var shell := Gen.Shell.new()
	var faces := PackedVector3Array()
	var half := P.HIGHWAY_WIDTH * 0.5
	for points: Array in [P.HIGHWAY_NORTH, P.HIGHWAY_SOUTH]:
		var samples := World._line_samples(line(points), 1.2)
		var offsets := []
		for i in 9:
			offsets.append(-half + P.HIGHWAY_WIDTH * i / 8.0)
		_ribbon(shell, faces, "asphalt", samples, offsets, 0.03)
		var none := PackedVector3Array()
		_ribbon(shell, none, "gravel", samples, [-half - 1.0, -half - 0.02], 0.022)
		_ribbon(shell, none, "gravel", samples, [half + 0.02, half + 1.0], 0.022)
		_ribbon(shell, none, "paint_white", samples, [-half + 0.35, -half + 0.5], 0.036)
		_ribbon(shell, none, "paint_white", samples, [half - 0.5, half - 0.35], 0.036)
		for i in range(0, samples.size() - 1, 6):
			_ribbon(shell, none, "road_line", samples.slice(i, mini(i + 4, samples.size())), [-0.11, 0.11], 0.036)
	(World.new() as RefCounted)._body(holder, "Highway", "concrete", faces)
	shell.finish(holder, MAP_DIR + "meshes/wilds_roads.res", "Roads", false)
	Gen.save_scene(holder, WILDS + "roads.tscn")
	holder.free()

func _ribbon(shell: Gen.Shell, faces: PackedVector3Array, mat: String, samples: Array, offsets: Array, lift: float) -> void:
	for i in samples.size() - 1:
		for k in offsets.size() - 1:
			var corners: Array = []
			for pair in [[samples[i], offsets[k]], [samples[i + 1], offsets[k]], [samples[i + 1], offsets[k + 1]], [samples[i], offsets[k + 1]]]:
				var p: Vector2 = pair[0][0] + (pair[0][1] as Vector2).orthogonal() * float(pair[1])
				corners.append(Vector3(p.x, height(p) + lift, p.y))
			if corners.any(func(c): return c.y < -0.08 + lift):
				warnings.append("highway crosses water near %s" % corners[0])
				continue
			shell.mk.quad(mat, corners[0], corners[1], corners[2], corners[3], Vector3.UP)
			faces.append_array(PackedVector3Array([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]]))

## Painted stakes and stones at each ford, and the landmarks tests walk between.
func _crossings() -> void:
	var holder := Node3D.new()
	holder.name = "WildCrossings"
	var shell := Gen.Shell.new()
	var marks := Gen.group(holder, "Landmarks")
	for f: Array in P.FORDS:
		var centre := Vector2(f[1], f[2])
		var along := _flow_at(f)
		var across := along.orthogonal()
		var half := 10.0
		for def: Array in P.CHANNELS:
			if def[0] == f[0]:
				half = float(def[1]) * 0.5
		for side: float in [-1.0, 1.0]:
			for wide: float in [-2.6, 2.6]:
				var p := centre + across * side * (half + 0.2) + along * wide
				var foot := Vector3(p.x, height(p), p.y)
				var lean := Vector3(rng.randf_range(-0.09, 0.09), 0, rng.randf_range(-0.09, 0.09))
				shell.mk.tube("wood_dark", foot + Vector3.DOWN * 0.3, foot + Vector3.UP * 1.45 + lean, 0.07, 0.055, 6)
				shell.mk.tube("paint_white", foot + Vector3.UP * 1.14 + lean * 0.8, foot + Vector3.UP * 1.32 + lean * 0.92, 0.072, 0.068, 6)
			var bank := centre + across * side * (half + 3.0)
			var suffix := "_a" if side < 0.0 else "_b"
			Gen.piece(marks, "map_landmark", (String(f[3]) + suffix).to_pascal_case(), at(bank, 0.0, 0.05), {"id": String(f[3]) + suffix})
		var count := int(half * 2.0 / 1.5)
		for i in count:
			var t := -half + 1.0 + i * (half * 2.0 - 2.0) / maxf(1.0, count - 1.0)
			var p := centre + across * t + along * rng.randf_range(-1.9, 1.9)
			var size := rng.randf_range(0.18, 0.42)
			shell.mk.sphere("concrete_dark", Vector3(p.x, P.WATER_LEVEL - 0.05, p.y), Vector3(size, size * 0.4, size * rng.randf_range(0.6, 1.0)), 0)
	shell.finish(Gen.group(holder, "FordMarkers"), MAP_DIR + "meshes/wilds_fords.res")
	Gen.save_scene(holder, WILDS + "crossings.tscn")
	holder.free()

# ------------------------------------------------------------------ camps, infected, labels

func _life() -> void:
	var holder := _backdrop_root("WildLife")
	var camps := Gen.group(holder, "Camps")
	var centres := {}
	for c: Array in P.CAMPS:
		centres[c[0]] = Vector2(c[1], c[2]) if c[0] == "PondCache" else dry(Vector2(c[1], c[2]), c[0])
	var n := 0
	for item: Array in P.CAMP_PROPS:
		var p: Vector2 = centres[item[0]] + Vector2(item[2], item[3])
		if height(p) < -0.05:
			warnings.append("%s %s stands in water" % [item[0], item[1]])
		var group := Gen.group(camps, item[0])
		var label := "%s%d" % [String(item[1]).to_pascal_case(), n]
		n += 1
		if item.size() > 5:
			Gen.piece(group, "map_container", label, at(p, item[4]), {"kind": item[1], "label": item[5], "table": item[6]})
		else:
			Gen.piece(group, "map_prop", label, at(p, item[4]), {"kind": item[1], "solid": true})
	var spawns := Gen.group(holder, "Spawns")
	for i in P.SPAWNS.size():
		var def: Array = P.SPAWNS[i]
		var p := dry(Vector2(def[1], def[2]), "spawn %d" % i)
		var patrol := PackedVector3Array()
		for o: Array in def[5]:
			var q := p + v2(o)
			if height(q) < -0.05:
				q = dry(q, "patrol of spawn %d" % i)
			patrol.append(Vector3(q.x - p.x, maxf(height(q), 0.0) - maxf(height(p), 0.0), q.y - p.y))
		Gen.piece(spawns, "map_spawn", "Spawn%d" % i, at(p), {"kinds": PackedStringArray(def[0]), "chance": def[3], "area": def[4], "patrol": patrol})
	var ways := Gen.group(holder, "Insertions")
	var from := dry(v2(P.INSERTION.at), "insertion")
	var look := v2(P.INSERTION.look) - from
	Gen.piece(ways, "map_insertion", "LakeCamp", at(from, rad_to_deg(atan2(-look.x, -look.y))), {"id": P.INSERTION.id})
	var map := Gen.group(holder, "RaidMap")
	for def: Array in P.PLACES:
		var xf := Gen.at(Vector3(def[1], 0, def[2]))
		var title := String(def[0]).to_pascal_case()
		Gen.piece(map, "map_poi", title, xf, {"title": def[0]})
		Gen.piece(map, "map_region", title + "Area", xf, {"type": "area", "title": def[0], "size": Vector2(def[3], def[4]), "color": Color(0.5, 0.62, 0.45)})
	Gen.piece(map, "map_path", "HighwayNorthWest", Transform3D.IDENTITY, {"points": line(P.HIGHWAY_NORTH), "width": P.HIGHWAY_WIDTH, "color": Color(0.32, 0.31, 0.29, 0.95)})
	Gen.piece(map, "map_path", "HighwaySouthEast", Transform3D.IDENTITY, {"points": line(P.HIGHWAY_SOUTH), "width": P.HIGHWAY_WIDTH, "color": Color(0.32, 0.31, 0.29, 0.95)})
	Gen.save_scene(holder, WILDS + "life.tscn")
	holder.free()

func _backdrop_root(label: String) -> Node3D:
	var n := MapBackdrop.new()
	n.name = label
	n.scenes = PackedStringArray(BACKDROP)
	return n

## Moves each roadblock, its beacon, insertion and barriers to the new end of the road.
func _roadblocks() -> void:
	var moves: Array = []
	for r: Array in P.ROADBLOCKS:
		var was := v2(r[0])
		var now := v2(r[2])
		var turn := atan2(-float(r[3][1]), float(r[3][0])) - atan2(-float(r[1][1]), float(r[1][0]))
		var rot := Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
		var xf := Transform3D(Basis.IDENTITY, Vector3(now.x, 0, now.y)) * rot * Transform3D(Basis.IDENTITY, Vector3(-was.x, 0, -was.y))
		moves.append([was, xf, rot.basis])
	var markers_path := MAP_DIR + "districts/markers.tscn"
	var markers: Node = (load(markers_path) as PackedScene).instantiate()
	for entry: Array in [["Insertions/HighwayNorth", 0], ["Extractions/HighwayNorthExit", 0], ["Insertions/HighwaySouth", 1], ["Extractions/HighwaySouthExit", 1]]:
		var node: Node3D = markers.get_node(entry[0])
		var move: Array = moves[entry[1]]
		if Vector2(node.position.x, node.position.z).distance_to(move[0]) > 40.0:
			continue   # already moved
		node.transform = (move[1] as Transform3D) * node.transform
		if node is MapExtraction:
			node.zone_offset = (move[2] as Basis) * node.zone_offset
	Gen.save_scene(markers, markers_path)
	markers.free()
	var dressing_path := MAP_DIR + "districts/dressing.tscn"
	var dressing: Node = (load(dressing_path) as PackedScene).instantiate()
	var moved := 0
	for node: Node3D in dressing.get_node("Props").get_children():
		for kind: String in ["Jersey", "Sandbags", "TentMil", "Searchlight", "Floodlight"]:
			if not String(node.name).begins_with(kind):
				continue
			for move: Array in moves:
				if Vector2(node.position.x, node.position.z).distance_to(move[0]) < 18.0:
					node.transform = (move[1] as Transform3D) * node.transform
					moved += 1
	if moved > 0:
		Gen.save_scene(dressing, dressing_path)
	dressing.free()
	print("WILDS roadblock props moved: ", moved)

# ------------------------------------------------------------------ vegetation

## Takes out first-map plants that the new rivers and road run through, and the evenly
## spaced palms that stood beyond its old west and south walls.
func _tidy_old_plants() -> void:
	var path := MAP_DIR + "districts/vegetation.tscn"
	var root: Node = (load(path) as PackedScene).instantiate()
	var removed := 0
	for s: MapScatter in root.find_children("*", "Node3D", true, false).filter(func(n): return n is MapScatter):
		var points := PackedVector3Array()
		var yaws := PackedFloat32Array()
		var scales := PackedFloat32Array()
		var floating: bool = s.kind.begins_with("lilypad") or s.kind in ["duckweed_mat", "grass_raft"]
		var wet_ok: bool = floating or s.kind in ["sawgrass_clump", "cattail_reeds"]
		for i in s.points.size():
			var p := Vector2(s.points[i].x, s.points[i].z)
			var beyond := p.x < P.OLD.position.x or p.y > P.OLD.end.y
			var drowned: bool = not wet_ok and s.points[i].y > -0.02 and height(p) < -0.1
			if (beyond and s.kind == "tree_palm") or road_distance(p) < 8.0 or drowned:
				removed += 1
				continue
			points.append(s.points[i])
			yaws.append(s.yaws[i])
			scales.append(s.scales[i])
		s.points = points
		s.yaws = yaws
		s.scales = scales
	if removed > 0:
		Gen.save_scene(root, path)
	root.free()
	print("WILDS removed %d first-map plants" % removed)

func _area_of(p: Vector2) -> String:
	if not P.BOUNDS.has_point(p):
		return "backdrop"
	for a: Array in P.AREAS:
		if (a[1] as Rect2).has_point(p):
			return a[0]
	return "backdrop"

func _add(kind: String, p: Vector2, y: float, lo := 0.85, hi := 1.15) -> void:
	var area := _area_of(p)
	var kinds: Dictionary = _plants.get_or_add(area, {})
	var list: Array = kinds.get_or_add(kind, [])
	list.append([Vector3(snappedf(p.x, 0.01), snappedf(y, 0.01), snappedf(p.y, 0.01)),
		snappedf(rng.randf_range(0.0, 360.0), 0.1), snappedf(rng.randf_range(lo, hi), 0.01)])

## Records a trunk if none stands within `space`.
func _room_for_trunk(p: Vector2, space: float) -> bool:
	var cell := Vector2i((p / 4.0).floor())
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			for q: Vector2 in _trunks.get(cell + Vector2i(dx, dy), []):
				if q.distance_to(p) < space:
					return false
	_trunks.get_or_add(cell, []).append(p)
	return true

## Jittered candidates over the terrain; the jitter is wider than half the spacing, so
## no rows show through.
func _each_point(spacing: float, area: Rect2, call_: Callable) -> void:
	var row := 0
	var z := area.position.y
	while z < area.end.y:
		var x := area.position.x + (spacing * 0.5 if row % 2 else 0.0)
		while x < area.end.x:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-0.62, 0.62), rng.randf_range(-0.62, 0.62)) * spacing
			if _grid.grow(-4.0).has_point(p) and not P.OLD.grow(1.0).has_point(p):
				call_.call(p)
			x += spacing
		z += spacing * 0.87
		row += 1

func _clear_for(p: Vector2, road: float, camp: float, ford: float) -> bool:
	if road_distance(p) < road or near_camp(p, camp) or near_ford(p, ford):
		return false
	if p.distance_to(v2(P.INSERTION.at)) < camp + 6.0:
		return false
	return not P.SPAWNS.any(func(s): return p.distance_to(Vector2(s[1], s[2])) < 3.5)

## Cypress country: the flooded back swamp to the west and south-west, and the pond.
func _swamp(p: Vector2) -> bool:
	var edge := _patch.get_noise_2d(p.x * 0.6, p.y * 0.6) * 35.0
	return p.x + edge < -268.0 or (p.y + edge > 235.0 and p.x < -105.0) or p.distance_to(Vector2(-333, -105)) < 75.0

## Brackish lower reaches: the branch and the lakes.
func _brackish(p: Vector2) -> bool:
	return p.y > 205.0 and p.x > -300.0

func _vegetate() -> void:
	_plants.clear()
	_trunks.clear()
	_each_point(5.2, _grid, _tree)
	_each_point(3.1, _grid, _undergrowth)
	_each_point(2.5, P.BOUNDS, _water_plant)
	var total := 0
	var areas := ["backdrop"]
	for a: Array in P.AREAS:
		areas.append(a[0])
	for area: String in areas:
		var root := _backdrop_root(area.to_pascal_case())
		var kinds: Dictionary = _plants.get(area, {})
		var names := kinds.keys()
		names.sort()
		var count := 0
		for kind: String in names:
			var title := kind.to_pascal_case()
			var group := Gen.group(root, title)
			var solid: bool = area != "backdrop" and SOLID.any(func(prefix): return kind.begins_with(prefix))
			var n := 0
			for e: Array in kinds[kind]:
				var xf := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(e[1]), 0)).scaled(Vector3.ONE * e[2]), e[0])
				Gen.piece(group, "map_prop", "%s%d" % [title, n], xf, {"kind": kind, "solid": solid})
				n += 1
			count += n
		Gen.save_scene(root, WILDS + area + ".tscn")
		root.free()
		total += count
		print("WILDS %s: %d props" % [area, count])
	print("WILDS props in all: ", total)

func _tree(p: Vector2) -> void:
	var h := height(p)
	var outside := not P.BOUNDS.has_point(p)
	if h < -0.62 or not _clear_for(p, 9.5, 2.0, 9.0):
		return
	var wet := water_distance(p)
	var mass := _forest.get_noise_2d(p.x, p.y)
	var roll := rng.randf()
	var kind := ""
	var space := 3.2
	var swamp := _swamp(p)
	if _brackish(p) and wet <= 7.5 + _patch.get_noise_2d(p.x, p.y) * 5.0:
		# Mangroves crowd the shore, with gaps to reach the water by.
		if _patch.get_noise_2d(p.x * 1.6 + 90.0, p.y * 1.6) > -0.18 and roll < 0.85:
			kind = "tree_mangrove"
			space = 2.6
	elif h < -0.05:
		# Standing in a slough.
		if roll < 0.55:
			kind = "tree_cypress"
	elif mass < -0.16:
		# A wet prairie or a storm gap: the odd survivor only.
		if roll < 0.025:
			kind = "tree_cypress" if swamp else "tree_palm"
	elif swamp:
		if roll < 0.42 + mass * 0.8:
			kind = "tree_palm" if rng.randf() < 0.07 else "tree_cypress"
	elif roll < 0.26 + mass * 0.7:
		kind = "tree_cypress" if wet < 6.0 and rng.randf() < 0.5 else "tree_palm"
	if outside and kind == "" and roll < 0.6:
		kind = "tree_cypress" if swamp else "tree_palm"
	if kind == "" or not _room_for_trunk(p, space):
		return
	var model := TreeModels.pick(kind, Vector3(p.x, 0, p.y))
	# Younger at the fringes of a stand.
	var grown := clampf(0.92 + mass * 0.5, 0.72, 1.12)
	_add(model, p, h, grown - 0.12, grown + 0.14)
	if kind == "tree_cypress" and not outside and rng.randf() < 0.3:
		var q := p + Vector2.from_angle(rng.randf_range(0, TAU)) * rng.randf_range(1.0, 2.2)
		if road_distance(q) > 8.0 and not near_ford(q, 6.0):
			_add("cypress_knees", q, height(q), 0.7, 1.25)

func _undergrowth(p: Vector2) -> void:
	var h := height(p)
	if h < -0.06 or not P.BOUNDS.grow(10.0).has_point(p) or not _clear_for(p, 7.2, 0.0, 5.0):
		return
	var mass := _forest.get_noise_2d(p.x, p.y)
	var clump := _patch.get_noise_2d(p.x, p.y)
	var wet := water_distance(p)
	var roll := rng.randf()
	if mass < -0.16:
		# Prairie: sedge and grass in drifts.
		if roll < 0.16 + clump * 0.3:
			_add("sawgrass_clump" if wet < 18.0 or clump > 0.2 else "grass_tuft", p, h, 0.55, 1.1)
		return
	if clump < -0.12:
		if roll < 0.05:
			_add("grass_tuft", p, h, 0.8, 1.5)
		return
	if wet < 6.0:
		if roll < 0.2:
			_add("sawgrass_clump", p, h, 0.5, 0.95)
		elif roll < 0.23:
			_add("cattail_reeds", p, h, 0.7, 1.1)
		return
	var swamp := _swamp(p)
	if roll < 0.004:
		_add("fallen_trunk", p, h, 0.8, 1.2)
	elif roll < 0.008:
		_add("stump", p, h, 0.7, 1.2)
	elif roll < (0.05 if swamp else 0.11):
		_add("palmetto", p, h, 0.7, 1.35)
	elif roll < (0.09 if swamp else 0.16):
		_add("bush", p, h - 0.12, 0.55, 1.05)
	elif roll < 0.25:
		_add("grass_tuft", p, h, 0.8, 1.7)

## Pads, weed and reeds on the new water, thick at the margins and open in the channels.
func _water_plant(p: Vector2) -> void:
	var h := height(p)
	if h > -0.1 or near_ford(p, 8.0):
		return
	var float_y := P.WATER_LEVEL + 0.022
	var n := _patch.get_noise_2d(p.x * 0.9 + 200.0, p.y * 0.9)
	var turf := _patch.get_noise_2d(p.x * 1.7 - 90.0, p.y * 1.7 + 40.0)
	var roll := rng.randf()
	if h > -0.45:
		if roll < 0.2:
			_add("sawgrass_clump", p, h, 0.6, 1.05)
		elif roll < 0.26:
			_add("cattail_reeds", p, h, 0.7, 1.1)
		elif roll < 0.34:
			_add("lilypad_patch", p, float_y + rng.randf() * 0.004, 0.55, 0.85)
	elif h > -1.7:
		if n > -0.05 and roll < 0.3:
			_add("lilypad_cluster" if rng.randf() < 0.55 else "lilypad_patch", p, float_y + rng.randf() * 0.004, 0.75, 1.25)
		elif n > 0.1 and roll < 0.45:
			_add("duckweed_mat", p, float_y - 0.008 + rng.randf() * 0.003, 0.8, 1.35)
		elif turf > 0.18 and roll < 0.55:
			_add("grass_raft", p, float_y - 0.006, 0.8, 1.3)
	elif turf > 0.3 and roll < 0.2:
		_add("grass_raft", p, float_y - 0.006, 0.75, 1.35)
	elif n > 0.25 and roll < 0.22:
		_add("duckweed_mat", p, float_y - 0.008, 0.8, 1.3)

# ------------------------------------------------------------------ the map scene

## Instances the wilds scenes in everglades.tscn by editing its text, so nothing
## else placed there by hand is rewritten.
func _link(files: Array) -> void:
	var path := MAP_DIR + "everglades.tscn"
	var text := FileAccess.get_file_as_string(path)
	var resources := ""
	var nodes := ""
	if not text.contains('[node name="Wilds" type="Node3D" parent="."'):
		nodes += '\n[node name="Wilds" type="Node3D" parent="."]\n'
	for file: String in files:
		var scene := WILDS + file + ".tscn"
		if text.contains(scene) or not FileAccess.file_exists(scene):
			continue
		resources += '[ext_resource type="PackedScene" path="%s" id="wilds_%s"]\n' % [scene, file]
		nodes += '\n[node name="%s" parent="Wilds" instance=ExtResource("wilds_%s")]\n' % [file.to_pascal_case(), file]
	if resources == "":
		return
	var cut := text.find("\n[sub_resource")
	assert(cut > 0)
	text = text.substr(0, cut) + resources + text.substr(cut)
	text = text.strip_edges(false, true) + "\n" + nodes
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(text)
