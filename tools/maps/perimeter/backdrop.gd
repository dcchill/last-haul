extends Node
## Builds the Outbreak Perimeter's background world: the land beyond the play bounds,
## the roads running on into it, and the quarantine line along the invisible walls.
##   godot --headless --path . res://tools/maps/perimeter/backdrop.tscn
## It owns districts/backdrop.tscn and meshes/backdrop_*.res and overwrites them; edit
## this script, not those. The same seed gives the same result. Everything it makes is
## visual only: no collision, navigation, lights or gameplay pieces.
## Mesh names must not contain "ground", "street" or "paving" (see tools/maps/relief.gd).

const SCENE := "res://scenes/maps/outbreak_perimeter/districts/backdrop.tscn"
const MESH := "res://scenes/maps/outbreak_perimeter/meshes/backdrop_%s.res"
const SEED := 7141

## The wilderness terrain covers this; the apron starts at its edge, at the same height.
const INNER := Rect2(-400, -260, 800, 520)
const OUTER := Rect2(-820, -680, 1640, 1360)
const CELL := 16.0
## The invisible walls' inner faces.
const WALL := Vector2(350.0, 210.0)
## Vertex shade TreeModels gives foliage that has none of its own.
const SHADE := Color(0.62, 0.62, 0.62)

## Roads running on from the playable ones: {pts, half: asphalt half width, walk: pavement
## width at the start, poles: side of the pole line (0 for none)}. Each starts where a
## road mesh ends and leaves by bending out of sight.
const ROADS := {
	"north_rd_w": {"pts": [Vector2(-352, -172), Vector2(-430, -172), Vector2(-505, -186), Vector2(-575, -228), Vector2(-650, -300)], "half": 7.0, "walk": 3.0, "poles": 1},
	"cross_ave_w": {"pts": [Vector2(-352, 31), Vector2(-420, 31), Vector2(-500, 44), Vector2(-570, 80), Vector2(-660, 96), Vector2(-780, 90)], "half": 8.0, "walk": 3.0, "poles": -1},
	"central_n": {"pts": [Vector2(148, -212), Vector2(148, -285), Vector2(153, -345), Vector2(174, -398), Vector2(232, -445), Vector2(330, -465)], "half": 9.0, "walk": 3.0, "poles": 1},
	"central_s": {"pts": [Vector2(148, 212), Vector2(148, 300), Vector2(139, 372), Vector2(112, 440), Vector2(104, 540), Vector2(118, 660)], "half": 9.0, "walk": 3.0, "poles": -1},
	"north_rd_e": {"pts": [Vector2(336, -172), Vector2(450, -172), Vector2(540, -168), Vector2(680, -150)], "half": 7.0, "walk": 3.0, "poles": 0},
	"cross_ave_e": {"pts": [Vector2(336, 31), Vector2(470, 31), Vector2(580, 38), Vector2(700, 30)], "half": 8.0, "walk": 3.0, "poles": 0},
	# The farm track off Cross Avenue.
	"farm_track": {"pts": [Vector2(-452, 34), Vector2(-455, -12), Vector2(-447, -48), Vector2(-458, -84)], "half": 2.0, "walk": 0.0, "poles": 0},
}
## South-west outfall: where the zone's drainage leaves under the wire.
const OUTFALL := [Vector2(-372, 222), Vector2(-398, 262), Vector2(-420, 296), Vector2(-466, 322), Vector2(-492, 372), Vector2(-556, 408), Vector2(-640, 468)]

## Openings in the quarantine line where road barriers already stand, per side.
const WEST_OPEN := [Vector2(-183.5, -159.0), Vector2(18.5, 44.0)]
const NS_OPEN := [Vector2(119.0, 181.0)]
## Concrete wall runs on the east side (z from, z to); wire fills the stretches between.
const EAST_WALLS := [Vector2(-196, -150), Vector2(-124, -66), Vector2(-52, -34), Vector2(2, 62), Vector2(86, 118), Vector2(142, 204)]

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _paths: Dictionary = {}
var _xs := PackedFloat32Array()
var _zs := PackedFloat32Array()
var _heights := PackedFloat32Array()
var _root: Node3D
var _tris := 0

func _ready() -> void:
	_rng.seed = SEED
	_noise.seed = SEED
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.011
	for id: String in ROADS:
		_paths[id] = _smooth(ROADS[id].pts, 6.0)
	_paths["outfall"] = _smooth(OUTFALL, 6.0)
	_grid()
	_root = Node3D.new()
	_root.name = "Backdrop"
	_land()
	_roads()
	_poles()
	_fields()
	_drainage()
	_forests()
	_farms()
	_city()
	_landmarks()
	_quarantine_line()
	_near_trees()
	var packed := PackedScene.new()
	packed.pack(_root)
	var err := ResourceSaver.save(packed, SCENE)
	print("saved %s (%d), %d baked triangles" % [SCENE, err, _tris])
	_root.free()
	get_tree().quit(1 if err != OK else 0)

# ================================================================== helpers

static func _smooth(pts: Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[i + 1]
		var d: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		var n := maxi(1, ceili(b.distance_to(c) / step))
		for k in n:
			out.append(b.cubic_interpolate(c, a, d, float(k) / n))
	out.append(pts[pts.size() - 1])
	return out

## Distance from `p` to a polyline.
static func _dist(p: Vector2, line: PackedVector2Array) -> float:
	var best := INF
	for i in line.size() - 1:
		best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return sqrt(best)

func _road_dist(p: Vector2) -> float:
	var best := INF
	for id: String in ROADS:
		best = minf(best, _dist(p, _paths[id]) - ROADS[id].half - ROADS[id].walk)
	return best

## How far `p` lies outside the terrain rectangle.
static func _beyond(p: Vector2) -> float:
	return Vector2(maxf(maxf(INNER.position.x - p.x, p.x - INNER.end.x), 0.0), maxf(maxf(INNER.position.y - p.y, p.y - INNER.end.y), 0.0)).length()

## The shape of the land: a wooded ridge to the north, easy swells to the west, low wet
## ground to the south and a level city plain to the east.
func _shape(p: Vector2) -> float:
	var out := _beyond(p)
	if out <= 0.0:
		return 0.0
	var ease_in := smoothstep(0.0, 60.0, out)
	var n := _noise.get_noise_2d(p.x, p.y)
	var n2 := _noise.get_noise_2d(p.x * 2.7 + 311.0, p.y * 2.7)
	var h := 0.0
	var north := smoothstep(272.0, 392.0, -p.y)
	if north > 0.0:
		var crest := 21.0 + 13.0 * _noise.get_noise_2d(p.x * 0.75, 40.0) + 4.0 * n2
		# The ridge sinks toward the city in the east.
		crest *= lerpf(1.0, 0.35, smoothstep(300.0, 520.0, p.x))
		h += crest * north * lerpf(1.0, 0.45, smoothstep(430.0, 580.0, -p.y))
		# Central Avenue goes through a cutting.
		var cut := smoothstep(14.0, 80.0, _dist(p, _paths["central_n"]))
		h *= lerpf(0.22, 1.0, cut)
	var west := smoothstep(455.0, 600.0, -p.x) * (1.0 - north)
	h += west * (5.0 + 7.0 * n + 2.0 * n2)
	var south := smoothstep(268.0, 340.0, p.y)
	h -= south * maxf(0.0, 1.1 + n * 1.3) * smoothstep(8.0, 40.0, _dist(p, _paths["central_s"]))
	h -= 1.2 * (1.0 - smoothstep(3.0, 16.0, _dist(p, _paths["outfall"])))
	# Level beside the other roads, so their surfaces sit on the land.
	for id in ["north_rd_w", "cross_ave_w", "farm_track"]:
		h *= smoothstep(12.0, 44.0, _dist(p, _paths[id]))
	return h * ease_in

static func _lines(lo: float, a: float, b: float, hi: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for span: Vector2 in [Vector2(lo, a), Vector2(a, b), Vector2(b, hi)]:
		var n := maxi(1, ceili((span.y - span.x) / CELL))
		for k in n:
			out.append(lerpf(span.x, span.y, float(k) / n))
	out.append(hi)
	return out

func _grid() -> void:
	_xs = _lines(OUTER.position.x, INNER.position.x, INNER.end.x, OUTER.end.x)
	_zs = _lines(OUTER.position.y, INNER.position.y, INNER.end.y, OUTER.end.y)
	_heights.resize(_xs.size() * _zs.size())
	for j in _zs.size():
		for i in _xs.size():
			_heights[j * _xs.size() + i] = _shape(Vector2(_xs[i], _zs[j]))

## Height of the built land (the mesh's own triangles), zero over the terrain.
func _h(p: Vector2) -> float:
	var i := clampi(_xs.bsearch(p.x) - 1, 0, _xs.size() - 2)
	var j := clampi(_zs.bsearch(p.y) - 1, 0, _zs.size() - 2)
	var f := Vector2(clampf((p.x - _xs[i]) / (_xs[i + 1] - _xs[i]), 0.0, 1.0), clampf((p.y - _zs[j]) / (_zs[j + 1] - _zs[j]), 0.0, 1.0))
	var w := _xs.size()
	var h00 := _heights[j * w + i]
	var h11 := _heights[(j + 1) * w + i + 1]
	if f.x >= f.y:
		var h10 := _heights[j * w + i + 1]
		return h00 + (h10 - h00) * f.x + (h11 - h10) * f.y
	var h01 := _heights[(j + 1) * w + i]
	return h00 + (h11 - h01) * f.x + (h01 - h00) * f.y

func _on_land(p: Vector2, lift := 0.0) -> Vector3:
	return Vector3(p.x, _h(p) + lift, p.y)

## Which of the four sides a point belongs to, so meshes cull by direction.
static func _side(p: Vector2) -> String:
	if p.y < -235.0:
		return "nw" if p.x < -120.0 else "ne"
	if p.y > 235.0:
		return "sw" if p.x < -120.0 else "se"
	return "w" if p.x < 0.0 else "e"

func _kit(kits: Dictionary, key: String) -> MeshKit:
	if not kits.has(key):
		kits[key] = MeshKit.new()
	return kits[key]

func _save_kits(kits: Dictionary, group: String, fade := 0.0) -> void:
	var keys := kits.keys()
	keys.sort()
	for key: String in keys:
		_save(kits[key], "%s_%s" % [group, key], fade)

func _save(kit: MeshKit, id: String, fade := 0.0) -> void:
	if kit.is_empty():
		return
	var built := kit.build()
	var mesh := ArrayMesh.new()
	for i in built.get_surface_count():
		var arrays := built.surface_get_arrays(i)
		var key := built.surface_get_name(i)
		var count: int = arrays[Mesh.ARRAY_VERTEX].size()
		_tris += count / 3
		if key.begins_with("needles"):
			var colors := PackedColorArray()
			colors.resize(count)
			colors.fill(SHADE)
			arrays[Mesh.ARRAY_COLOR] = colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_name(i, key)
	var path := MESH % id
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(path)
	var mi := MeshInstance3D.new()
	mi.set_script(load("res://scripts/world/map/map_mesh.gd"))
	mi.name = id.to_pascal_case()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if fade > 0.0:
		mi.visibility_range_end = fade
	_root.add_child(mi)
	mi.owner = _root

## A flat-topped strip along a polyline, draped on the land.
func _ribbon(kit: MeshKit, key: String, line: PackedVector2Array, from: float, to: float, lift: float, taper_after := -1.0) -> void:
	var run := 0.0
	var prev: Array = []
	for i in line.size():
		var dir := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side := dir.orthogonal()
		if i > 0:
			run += line[i].distance_to(line[i - 1])
		var k := 1.0 if taper_after < 0.0 else 1.0 - smoothstep(taper_after, taper_after + 30.0, run)
		var a := line[i] + side * from
		var b := line[i] + side * lerpf(from, to, k)
		# Sloping land can poke through a strip, so lift it further where it climbs.
		var extra := minf(0.25, absf(_h(line[i])) * 0.12)
		var cur := [_on_land(a, lift + extra), _on_land(b, lift + extra), k]
		if not prev.is_empty() and (k > 0.02 or prev[2] > 0.02):
			kit.quad(key, prev[0], prev[1], cur[1], cur[0], Vector3.UP)
		prev = cur

# ================================================================== land and routes

func _land() -> void:
	var kits := {}
	for j in _zs.size() - 1:
		for i in _xs.size() - 1:
			var mid := Vector2((_xs[i] + _xs[i + 1]) * 0.5, (_zs[j] + _zs[j + 1]) * 0.5)
			if INNER.has_point(mid):
				continue
			var kit := _kit(kits, _side(mid))
			var a := _on_land(Vector2(_xs[i], _zs[j]))
			var b := _on_land(Vector2(_xs[i + 1], _zs[j]))
			var c := _on_land(Vector2(_xs[i + 1], _zs[j + 1]))
			var d := _on_land(Vector2(_xs[i], _zs[j + 1]))
			# Same diagonal as _h().
			kit.poly("grass", [a, b, c], Vector3.UP)
			kit.poly("grass", [a, c, d], Vector3.UP)
	_save_kits(kits, "apron")

func _roads() -> void:
	var kits := {}
	for id: String in ROADS:
		var r: Dictionary = ROADS[id]
		var line: PackedVector2Array = _paths[id]
		var kit := _kit(kits, _side(line[line.size() / 2]))
		if r.walk <= 0.0:
			_ribbon(kit, "dirt", line, -r.half, r.half, 0.03)
			continue
		_ribbon(kit, "asphalt", line, -r.half, r.half, 0.014)
		for s: float in [-1.0, 1.0]:
			# Pavement gives way to a gravel shoulder once the road leaves town.
			if id.ends_with("_e"):
				_ribbon(kit, "sidewalk", line, s * r.half, s * (r.half + r.walk), 0.06)
			else:
				_ribbon(kit, "sidewalk", line, s * r.half, s * (r.half + r.walk), 0.06, 20.0)
				_ribbon(kit, "gravel", line, s * r.half, s * (r.half + 1.8), 0.0115)
		var run := 0.0
		for i in line.size() - 1:
			run += line[i].distance_to(line[i + 1])
			if i % 2 == 0 and run < 150.0:
				var half := PackedVector2Array([line[i], line[i].lerp(line[i + 1], 0.55)])
				_ribbon(kit, "road_line", half, -0.1, 0.1, 0.03)
	_save_kits(kits, "road")

func _poles() -> void:
	var kits := {}
	for id: String in ROADS:
		var r: Dictionary = ROADS[id]
		if r.poles == 0:
			continue
		var line: PackedVector2Array = _paths[id]
		var kit := _kit(kits, _side(line[line.size() / 2]))
		var run := 0.0
		var next := 14.0
		var tops: Array = []
		var travelled := 0.0
		for i in line.size() - 1:
			var step := line[i].distance_to(line[i + 1])
			run += step
			travelled += step
			if run < next:
				continue
			run = 0.0
			next = 34.0
			var side := (line[i + 1] - line[i]).normalized().orthogonal() * float(r.poles)
			var p: Vector2 = line[i] + side * (r.half + r.walk + 1.5)
			var base := _on_land(p)
			var lean := Vector3(_rng.randf_range(-0.2, 0.2), 0.0, _rng.randf_range(-0.2, 0.2))
			var top := base + Vector3(0, 9.0, 0) + lean
			kit.tube("wood_dark", base, top, 0.16, 0.12, 4, false)
			var arm := Vector3(side.x, 0, side.y).normalized() * 1.1
			kit.tube("wood_dark", top - arm + Vector3(0, -0.5, 0), top + arm + Vector3(0, -0.5, 0), 0.07, 0.07, 3, false)
			# Wires are only worth drawing close in; farther out they shimmer.
			if not tops.is_empty() and travelled < 130.0:
				for s: float in [-0.9, 0.9]:
					var from: Vector3 = tops[0] + tops[1] * s
					var to := top + Vector3(0, -0.45, 0) + arm * s
					var sag := from.lerp(to, 0.5) + Vector3(0, -0.5, 0)
					kit.tube("rubber", from, sag, 0.025, 0.025, 3, false)
					kit.tube("rubber", sag, to, 0.025, 0.025, 3, false)
			tops = [top + Vector3(0, -0.45, 0), arm]
	_meadow_line(_kit(kits, "meadow"))
	_save_kits(kits, "poles")

## A second power line striding across the south meadow, with one leaning pole and its
## wire down.
func _meadow_line(kit: MeshKit) -> void:
	var line := _smooth([Vector2(-392, 332), Vector2(-250, 296), Vector2(-96, 288), Vector2(40, 300), Vector2(136, 292)], 38.0)
	var last := Vector3.INF
	for i in line.size():
		var base := _on_land(line[i], -0.2)
		var down := i == line.size() / 2
		var top := base + (Vector3(3.8, 7.4, 1.0) if down else Vector3(_rng.randf_range(-0.3, 0.3), 10.0, _rng.randf_range(-0.3, 0.3)))
		kit.tube("wood_dark", base, top, 0.22, 0.17, 4, false)
		kit.tube("wood_dark", top + Vector3(0, -0.5, -1.3), top + Vector3(0, -0.5, 1.3), 0.1, 0.1, 3, false)
		if last.is_finite() and not down:
			var sag := last.lerp(top, 0.5) + Vector3(0, -0.9, 0)
			kit.tube("rubber", last, sag, 0.05, 0.05, 3, false)
			kit.tube("rubber", sag, top, 0.05, 0.05, 3, false)
		last = Vector3.INF if down else top

## An irregular polygon draped on the land, as fine triangles.
func _patch(kit: MeshKit, key: String, poly: PackedVector2Array, lift: float) -> void:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var step := 8.0
	var x := box.position.x
	while x < box.end.x:
		var z := box.position.y
		while z < box.end.y:
			var square := PackedVector2Array([Vector2(x, z), Vector2(x + step, z), Vector2(x + step, z + step), Vector2(x, z + step)])
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(square, poly):
				var idx := Geometry2D.triangulate_polygon(piece)
				for k in range(0, idx.size(), 3):
					var tri: Array = []
					for m in 3:
						var q := piece[idx[k + m]]
						tri.append(_on_land(q, lift + minf(0.2, absf(_h(q)) * 0.1)))
					kit.poly(key, tri, Vector3.UP)
			z += step
		x += step

## A lopsided outline around `centre`, `half` across, turned by `turn` degrees.
func _blob(centre: Vector2, half: Vector2, turn: float, jitter := 0.18, corners := 9) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in corners:
		var a := TAU * (i + _rng.randf_range(-0.25, 0.25)) / corners
		var v := Vector2(cos(a), sin(a))
		# Squarish, like a field, but with no straight or equal sides.
		v = v.sign() * Vector2(pow(absf(v.x), 0.55), pow(absf(v.y), 0.55))
		out.append(centre + (v * half * (1.0 + _rng.randf_range(-jitter, jitter))).rotated(deg_to_rad(turn)))
	return out

## Old fields west of the farms, with ragged hedgerows between some of them.
const FIELDS := [
	[Vector2(-458, -128), Vector2(34, 24), 8.0, "grass_dry"], [Vector2(-545, -105), Vector2(40, 38), -6.0, "dirt"],
	[Vector2(-470, -22), Vector2(30, 22), 4.0, "dirt"], [Vector2(-548, -20), Vector2(36, 30), 12.0, "grass_dry"],
	[Vector2(-462, 88), Vector2(38, 30), -9.0, "grass_dry"], [Vector2(-552, 150), Vector2(46, 34), 5.0, "dirt"],
	[Vector2(-470, 170), Vector2(28, 36), 14.0, "grass_dry"], [Vector2(-640, -50), Vector2(48, 52), -4.0, "grass_dry"],
]
const HEDGES := [
	[Vector2(-418, -96), Vector2(-512, -86)], [Vector2(-502, -152), Vector2(-510, -48)],
	[Vector2(-420, 6), Vector2(-428, -66)], [Vector2(-412, 62), Vector2(-520, 74)],
	[Vector2(-515, 82), Vector2(-502, 200)], [Vector2(-590, -150), Vector2(-598, 20)],
	# South meadow field lines.
	[Vector2(184, 286), Vector2(318, 270)], [Vector2(-232, 306), Vector2(-108, 330)], [Vector2(24, 296), Vector2(96, 322)],
]

func _fields() -> void:
	var kits := {}
	for i in FIELDS.size():
		var f: Array = FIELDS[i]
		_patch(_kit(kits, _side(f[0])), f[3], _blob(f[0], f[1], f[2], 0.14, 11), 0.035 + 0.004 * (i % 3))
	_save_kits(kits, "fields")
	var hedges := {}
	for h: Array in HEDGES:
		var a: Vector2 = h[0]
		var b: Vector2 = h[1]
		var n := int(a.distance_to(b) / 2.6)
		for k in n:
			var p := a.lerp(b, float(k) / n) + Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
			# Gaps where the hedge has died or been driven through.
			if _noise.get_noise_2d(p.x * 6.0, p.y * 6.0) < -0.22 or _road_dist(p) < 3.0:
				continue
			var kit := _kit(hedges, _side(p))
			var size := _rng.randf_range(0.8, 1.7)
			_clump(kit, "vegetation_dark", _on_land(p), size, size * _rng.randf_range(0.9, 1.6))
			if _rng.randf() < 0.07:
				_conifer(kit, _on_land(p), _rng.randf_range(5.0, 8.5), "needles_fir")
	_save_kits(hedges, "hedges")

## A lumpy bush: a squat, uneven pyramid.
func _clump(kit: MeshKit, key: String, base: Vector3, radius: float, height: float) -> void:
	var top := base + Vector3(_rng.randf_range(-0.3, 0.3), height, _rng.randf_range(-0.3, 0.3))
	var ring: Array[Vector3] = []
	for i in 5:
		var a := TAU * i / 5.0 + _rng.randf_range(-0.3, 0.3)
		ring.append(base + Vector3(cos(a), 0.0, sin(a)) * radius * _rng.randf_range(0.7, 1.3) + Vector3(0, height * 0.35, 0))
	for i in 5:
		var a := ring[i]
		var b := ring[(i + 1) % 5]
		kit.poly(key, [a, b, top], (a + b) * 0.5 - base)
		var low_a := base + (a - base) * Vector3(0.8, 0.0, 0.8)
		var low_b := base + (b - base) * Vector3(0.8, 0.0, 0.8)
		kit.quad(key, low_a, low_b, b, a, (a + b) * 0.5 - base)

## A distant conifer: three ragged open cones, about twenty triangles.
func _conifer(kit: MeshKit, base: Vector3, height: float, key: String) -> void:
	var radius := height * _rng.randf_range(0.19, 0.26)
	var turn := _rng.randf() * TAU
	for tier in 3:
		var y0 := height * (0.1 + 0.25 * tier)
		var y1 := minf(height, y0 + height * (0.46 - 0.04 * tier))
		if tier == 2:
			y1 = height
		var r := radius * (1.0 - 0.24 * tier)
		var apex := base + Vector3(0, y1, 0)
		var ring: Array[Vector3] = []
		for i in 6:
			var a := TAU * i / 6.0 + turn + tier * 0.5
			var reach := r * _rng.randf_range(0.65, 1.2) * (1.0 if i % 2 == 0 else 0.72)
			ring.append(base + Vector3(cos(a) * reach, y0 + _rng.randf_range(-0.04, 0.04) * height, sin(a) * reach))
		for i in 6:
			var mid := (ring[i] + ring[(i + 1) % 6]) * 0.5 - base
			kit.poly(key, [ring[i], ring[(i + 1) % 6], apex], Vector3(mid.x, r, mid.z))
	kit.quad("bark_conifer", base + Vector3(-0.15, 0, 0), base + Vector3(0.15, 0, 0), base + Vector3(0.1, height * 0.2, 0), base + Vector3(-0.1, height * 0.2, 0), Vector3.BACK)

func _drainage() -> void:
	var kit := MeshKit.new()
	var line: PackedVector2Array = _paths["outfall"]
	_ribbon(kit, "dirt", line, -5.5, 5.5, 0.04)
	_ribbon(kit, "puddle", line, -1.8, 1.6, 0.09)
	# Standing water and dead grass in the wet meadow.
	for i in 22:
		var p := Vector2(_rng.randf_range(-390.0, 70.0), _rng.randf_range(268.0, 400.0))
		if _road_dist(p) < 18.0:
			continue
		var wet := i % 3 == 0
		_patch(kit, "puddle" if wet else "grass_dry", _blob(p, Vector2(_rng.randf_range(5, 20), _rng.randf_range(3, 9)), _rng.randf_range(-35, 35), 0.3), 0.07 if wet else 0.045 + 0.004 * (i % 3))
	for i in line.size():
		for k in 3:
			var p := line[i] + Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-9, 9))
			if _dist(p, line) > 3.0 and _beyond(p) > 4.0:
				_clump(kit, "sawgrass_dry", _on_land(p), _rng.randf_range(0.4, 0.9), _rng.randf_range(0.7, 1.4))
	_save(kit, "drainage")

# ================================================================== forest and buildings

## Woods beyond the near band: {centre, half, count, height range}. Gaps between them are
## deliberate: the west field corridor, the south meadow and the east city stay open.
const WOODS := [
	# North: the ridge, thick but broken.
	[Vector2(-520, -360), Vector2(150, 90), 420, Vector2(7, 13)], [Vector2(-300, -330), Vector2(100, 55), 300, Vector2(7, 13)],
	[Vector2(-150, -390), Vector2(140, 70), 380, Vector2(8, 14)], [Vector2(20, -335), Vector2(90, 55), 260, Vector2(7, 13)],
	[Vector2(70, -430), Vector2(70, 60), 130, Vector2(8, 13)], [Vector2(250, -330), Vector2(80, 50), 200, Vector2(7, 12)],
	[Vector2(360, -400), Vector2(100, 70), 150, Vector2(7, 12)], [Vector2(-60, -500), Vector2(300, 60), 260, Vector2(9, 15)],
	# West: woodlots between fields.
	[Vector2(-470, -235), Vector2(70, 40), 150, Vector2(7, 12)], [Vector2(-625, -150), Vector2(55, 60), 150, Vector2(7, 12)],
	[Vector2(-440, -66), Vector2(18, 16), 24, Vector2(6, 11)], [Vector2(-620, 175), Vector2(50, 55), 120, Vector2(7, 12)],
	[Vector2(-446, 238), Vector2(42, 28), 60, Vector2(6, 11)], [Vector2(-730, -10), Vector2(50, 200), 200, Vector2(8, 14)],
	# South: a low far treeline past the meadow, with openings.
	[Vector2(-430, 520), Vector2(120, 34), 200, Vector2(6, 10)], [Vector2(-170, 485), Vector2(90, 26), 140, Vector2(5, 9)],
	[Vector2(25, 515), Vector2(55, 30), 80, Vector2(6, 10)], [Vector2(250, 470), Vector2(75, 40), 110, Vector2(6, 10)],
	[Vector2(-290, 330), Vector2(22, 16), 22, Vector2(4, 8)], [Vector2(-40, 310), Vector2(16, 12), 12, Vector2(4, 7)],
	# South-east: a nearer broken layer in front of the far treeline.
	[Vector2(226, 316), Vector2(34, 18), 60, Vector2(6, 11)], [Vector2(322, 296), Vector2(30, 22), 55, Vector2(6, 11)],
	[Vector2(372, 372), Vector2(60, 30), 90, Vector2(7, 12)], [Vector2(70, 350), Vector2(24, 14), 28, Vector2(5, 9)],
	[Vector2(-126, 362), Vector2(30, 14), 30, Vector2(5, 9)], [Vector2(-352, 318), Vector2(26, 20), 34, Vector2(5, 10)],
	[Vector2(-96, 322), Vector2(14, 9), 14, Vector2(6, 10)], [Vector2(-6, 338), Vector2(20, 8), 14, Vector2(4, 8)],
	# East: scraps of trees at the city's edge.
	[Vector2(470, -255), Vector2(60, 28), 70, Vector2(6, 11)], [Vector2(450, 262), Vector2(55, 30), 70, Vector2(6, 11)],
]

func _forests() -> void:
	var kits := {}
	for w: Array in WOODS:
		var centre: Vector2 = w[0]
		var half: Vector2 = w[1]
		var placed := 0
		for attempt in int(w[2]) * 3:
			if placed >= int(w[2]):
				break
			var a := _rng.randf() * TAU
			var r := sqrt(_rng.randf())
			var p := centre + Vector2(cos(a), sin(a)) * r * half * (1.0 + 0.3 * _noise.get_noise_2d(a * 60.0, centre.x))
			# Clearings inside the woods.
			if _noise.get_noise_2d(p.x * 3.1, p.y * 3.1) < -0.3 or _beyond(p) < 6.0 or _road_dist(p) < 7.0 or _dist(p, _paths["outfall"]) < 9.0:
				continue
			var tall := lerpf(w[3].x, w[3].y, _rng.randf()) * (1.0 - 0.35 * r * r)
			if _rng.randf() < 0.025:
				tall *= 1.35
			var key := "needles_spruce" if _noise.get_noise_2d(p.x * 1.4, p.y * 1.4) > 0.0 else "needles_fir"
			_conifer(_kit(kits, _side(p)), _on_land(p, -0.3), tall, key)
			placed += 1
	_save_kits(kits, "woods")

## A plain building shell with a flat or gabled roof and dark window bands.
func _shell(kit: MeshKit, at: Vector2, size: Vector3, turn: float, wall: String, roof: String, gable: bool, storeys := 0) -> void:
	kit.push_at(_on_land(at), Vector3(0, turn, 0))
	var h := size * 0.5
	kit.box(wall, Vector3(0, h.y - 0.3, 0), Vector3(size.x, size.y + 0.6, size.z))
	if gable:
		var rise := size.z * 0.28
		for s: float in [-1.0, 1.0]:
			kit.quad(roof, Vector3(-h.x - 0.3, size.y, s * (h.z + 0.4)), Vector3(h.x + 0.3, size.y, s * (h.z + 0.4)),
				Vector3(h.x + 0.3, size.y + rise, 0), Vector3(-h.x - 0.3, size.y + rise, 0), Vector3(0, 1, s))
			kit.poly(wall, [Vector3(s * h.x, size.y, -h.z), Vector3(s * h.x, size.y, h.z), Vector3(s * h.x, size.y + rise, 0)], Vector3(s, 0, 0))
	else:
		kit.box(roof, Vector3(0, size.y + 0.25, 0), Vector3(size.x + 0.3, 0.5, size.z + 0.3))
		# Plant rooms and vents break the roofline.
		for i in _rng.randi_range(1, 3):
			var s := Vector3(_rng.randf_range(2.0, 5.0), _rng.randf_range(1.0, 2.6), _rng.randf_range(2.0, 4.0))
			kit.box(wall if i == 1 else "metal_galv", Vector3(_rng.randf_range(-0.6, 0.6) * h.x, size.y + 0.5 + s.y * 0.5, _rng.randf_range(-0.5, 0.5) * h.z), s)
	for floor_i in storeys:
		var y := 2.0 + floor_i * 3.4
		if y + 0.8 > size.y:
			break
		for s: float in [-1.0, 1.0]:
			# Bays, with boarded or missing ones.
			var bays := maxi(1, int(size.x / 3.2))
			for b in bays:
				if _rng.randf() < 0.18:
					continue
				kit.box("screen_off", Vector3(-h.x + (b + 0.5) * size.x / bays, y, s * (h.z + 0.04)), Vector3(size.x / bays * 0.55, 1.4, 0.06))
			var side_bays := maxi(1, int(size.z / 3.2))
			for b in side_bays:
				if _rng.randf() < 0.18:
					continue
				kit.box("screen_off", Vector3(s * (h.x + 0.04), y, -h.z + (b + 0.5) * size.z / side_bays), Vector3(0.06, 1.4, size.z / side_bays * 0.55))
	kit.pop()

func _farms() -> void:
	var kits := {}
	var near := _kit(kits, "w")
	# The farmstead up the track: house, barn, silo and sheds around a yard.
	_shell(near, Vector2(-474, -94), Vector3(11, 5.2, 7.5), 12.0, "siding_white", "shingle", true, 2)
	_shell(near, Vector2(-446, -104), Vector3(16, 6.0, 10), -78.0, "siding_grey", "shingle_red", true)
	_shell(near, Vector2(-462, -116), Vector3(6, 2.8, 4.5), 22.0, "wood_dark", "rust", true)
	_shell(near, Vector2(-436, -86), Vector3(5, 2.4, 4), 3.0, "siding_grey", "rust", false)
	var silo := _on_land(Vector2(-436, -118))
	near.tube("metal_galv", silo, silo + Vector3(0, 12.5, 0), 2.4, 2.4, 10, false)
	near.tube("rust", silo + Vector3(0, 12.5, 0), silo + Vector3(0, 14.2, 0), 2.5, 0.3, 10, false)
	_patch(near, "dirt", _blob(Vector2(-458, -100), Vector2(26, 18), 6.0), 0.05)
	# Farther houses, one to a yard, facing their road.
	_shell(near, Vector2(-538, 76), Vector3(10, 4.6, 7), -14.0, "siding_yellow", "shingle_brown", true, 1)
	_shell(near, Vector2(-558, 62), Vector3(14, 4.2, 8), 74.0, "wood_dark", "rust", true)
	_shell(near, Vector2(-415, 58), Vector3(8, 3.4, 6.5), 4.0, "siding_blue", "shingle", true, 1)
	_shell(_kit(kits, "nw"), Vector2(-548, -246), Vector3(9, 4.4, 6.5), 36.0, "siding_white", "shingle_red", true, 1)
	_shell(near, Vector2(-640, 28), Vector3(18, 5.0, 11), 9.0, "siding_grey", "rust", true)
	# The city thins out southward: a few outlying sheds and houses past the south wire.
	_shell(_kit(kits, "se"), Vector2(262, 292), Vector3(18, 5.0, 10), 8.0, "concrete_panel", "rust", true)
	_shell(_kit(kits, "se"), Vector2(300, 258), Vector3(9, 4.6, 7), -11.0, "brick_pale", "shingle_brown", true, 1)
	_shell(_kit(kits, "se"), Vector2(345, 330), Vector3(22, 7.5, 13), -4.0, "concrete", "roof_felt", false, 2)
	_shell(_kit(kits, "se"), Vector2(196, 262), Vector3(7, 3.2, 5.5), 19.0, "siding_grey", "shingle", true, 1)
	_shell(_kit(kits, "sw"), Vector2(-76, 316), Vector3(15, 4.6, 9), -17.0, "wood_dark", "rust", true)
	_shell(_kit(kits, "sw"), Vector2(-61, 327), Vector3(6, 2.6, 5), 21.0, "siding_grey", "rust", false)
	_save_kits(kits, "farms")

## Rows of city blocks east of the ring road: {x range, block depth, heights}. Nearer rows
## are low, farther ones taller, so rooflines overlap.
const CITY_ROWS := [
	{"x": Vector2(384, 400), "h": Vector2(6, 12), "gap": Vector2(8, 26)},
	{"x": Vector2(436, 466), "h": Vector2(8, 19), "gap": Vector2(6, 22)},
	{"x": Vector2(510, 560), "h": Vector2(10, 24), "gap": Vector2(10, 30)},
	{"x": Vector2(610, 690), "h": Vector2(8, 26), "gap": Vector2(18, 50)},
]
const WALLS := ["concrete_panel", "brick", "brick_pale", "concrete", "concrete_dark", "siding_grey", "concrete_white"]
## Left clear for the long industrial shed and the water tower of the city side.
const CITY_KEEP_OUT := [Rect2(384, -142, 62, 96)]

func _city() -> void:
	var kits := {}
	for r in CITY_ROWS.size():
		var row: Dictionary = CITY_ROWS[r]
		var z := -232.0 + _rng.randf_range(-10, 10)
		while z < 238.0:
			var wide := _rng.randf_range(14.0, 34.0)
			var deep := _rng.randf_range(10.0, 20.0)
			var at := Vector2(_rng.randf_range(row.x.x, row.x.y), z + wide * 0.5)
			z += wide + _rng.randf_range(row.gap.x, row.gap.y)
			var footprint := Rect2(at - Vector2(deep, wide) * 0.5, Vector2(deep, wide))
			if CITY_KEEP_OUT.any(func(k: Rect2): return k.intersects(footprint)):
				continue
			if _road_dist(Vector2(at.x, at.y - wide * 0.5)) < 4.0 or _road_dist(at) < wide * 0.5 + 3.0 or _road_dist(Vector2(at.x, at.y + wide * 0.5)) < 4.0:
				continue
			var tall := _rng.randf_range(row.h.x, row.h.y)
			var pitched := r < 2 and tall < 9.0 and _rng.randf() < 0.5
			_shell(_kit(kits, "n" if at.y < -70.0 else ("m" if at.y < 90.0 else "s")), at, Vector3(deep, tall, wide), _rng.randf_range(-4.0, 4.0),
				WALLS[_rng.randi() % WALLS.size()], "shingle" if pitched else "roof_felt", pitched, int(tall / 3.4) if r < 2 else 0)
	# The long works shed with a sawtooth roof and its stack: the east side's one hero.
	var works := _kit(kits, "m")
	works.box("brick", Vector3(414, 4.0, -94), Vector3(34, 8.6, 84))
	for i in 7:
		var z := -136.0 + i * 12.0
		works.quad("rust", Vector3(397, 8.3, z), Vector3(431, 8.3, z), Vector3(431, 11.6, z + 12.0), Vector3(397, 11.6, z + 12.0), Vector3(0, 1, -0.3))
		works.quad("screen_off", Vector3(397, 8.3, z + 12.0), Vector3(431, 8.3, z + 12.0), Vector3(431, 11.6, z + 12.0), Vector3(397, 11.6, z + 12.0), Vector3.BACK)
		for x: float in [397.0, 431.0]:
			works.poly("brick", [Vector3(x, 8.3, z), Vector3(x, 8.3, z + 12.0), Vector3(x, 11.6, z + 12.0)], Vector3(signf(x - 414.0), 0, 0))
	works.tube("brick", Vector3(441, 0, -52), Vector3(441, 34, -52), 2.3, 1.5, 9, false)
	works.tube("char", Vector3(441, 33, -52), Vector3(441, 35.5, -52), 1.65, 1.6, 9, false)
	_save_kits(kits, "city")

## The two distant things worth steering by: the county water tower (west) and the radio
## mast on the north ridge.
func _landmarks() -> void:
	var tower := MeshKit.new()
	var base := _on_land(Vector2(-446, -22))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var foot := base + Vector3(cos(a) * 5.0, 0, sin(a) * 5.0)
		var head := base + Vector3(cos(a) * 3.0, 17.0, sin(a) * 3.0)
		tower.tube("rust", foot, head, 0.3, 0.26, 4, false)
		var b := TAU * (i + 1.5) / 4.0
		tower.tube("steel_dark", foot.lerp(head, 0.12), base + Vector3(cos(b) * 4.0, 8.5, sin(b) * 4.0), 0.12, 0.12, 3, false)
		tower.tube("steel_dark", base + Vector3(cos(a) * 4.0, 8.5, sin(a) * 4.0), base + Vector3(cos(b) * 3.3, 14.5, sin(b) * 3.3), 0.12, 0.12, 3, false)
	tower.tube("rust", base + Vector3(0, 0, 0), base + Vector3(0, 17, 0), 0.45, 0.45, 6, false)
	tower.tube("metal_grey", base + Vector3(0, 15.6, 0), base + Vector3(0, 17.2, 0), 1.2, 4.6, 12, false)
	tower.tube("metal_grey", base + Vector3(0, 17.2, 0), base + Vector3(0, 22.4, 0), 4.6, 4.6, 12, false)
	tower.tube("rust", base + Vector3(0, 22.4, 0), base + Vector3(0, 24.8, 0), 4.7, 0.3, 12, false)
	tower.tube("steel_dark", base + Vector3(0, 19.4, 0), base + Vector3(0, 19.8, 0), 4.75, 4.75, 12, false)
	_save(tower, "water_tower")
	var mast := MeshKit.new()
	var at := Vector2(40, -396)
	var foot := _on_land(at, -0.5)
	var height := 52.0
	var legs := 3
	for i in legs:
		var a := TAU * i / legs
		var out := Vector3(cos(a), 0, sin(a))
		mast.tube("steel_dark", foot + out * 3.4, foot + out * 0.5 + Vector3(0, height, 0), 0.36, 0.26, 4, false)
		var b := TAU * (i + 1) / legs
		var next := Vector3(cos(b), 0, sin(b))
		for k in 9:
			var t0 := k / 9.0
			var t1 := (k + 1) / 9.0
			var r0 := lerpf(3.4, 0.5, t0)
			var r1 := lerpf(3.4, 0.5, t1)
			mast.tube("steel_dark", foot + out * r0 + Vector3(0, height * t0, 0), foot + next * r1 + Vector3(0, height * t1, 0), 0.14, 0.14, 3, false)
	mast.tube("steel_dark", foot + Vector3(0, height, 0), foot + Vector3(0, height + 6.0, 0), 0.14, 0.06, 4, false)
	for y: float in [38.0, 44.0, 49.0]:
		for i in 3:
			var a := TAU * i / 3.0 + y
			mast.box("plastic_white", foot + Vector3(cos(a) * 1.4, y, sin(a) * 1.4), Vector3(0.5, 2.2, 0.5))
	_save(mast, "mast")

# ================================================================== quarantine line

static func _open(v: float, gaps: Array) -> bool:
	return gaps.any(func(g: Vector2): return v >= g.x and v <= g.y)

## Chainlink on leaning posts with strands of razor wire on top, just inside the
## invisible walls. `flat` walls are left out.
func _wire(kit: MeshKit, a: Vector2, b: Vector2, inward: Vector2) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 3.6))
	var dir := (b - a).normalized()
	var turn := rad_to_deg(atan2(-dir.y, dir.x))
	var prev: Array = []
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		# Sags, leans and a few pushed-over posts, in stretches rather than at random.
		var wear := _noise.get_noise_2d(p.x * 4.0 + 90.0, p.y * 4.0)
		var height := 2.65 + 0.3 * wear
		var lean := inward * (0.0 if wear > -0.28 else (-wear - 0.28) * 1.6) * -0.4
		var foot := Vector3(p.x, 0, p.y)
		var top := Vector3(p.x + lean.x, height, p.y + lean.y)
		kit.tube("rust" if i % 7 == 3 else "metal_galv", foot, top, 0.05, 0.045, 4, false)
		var arm := top + Vector3(inward.x * 0.35, 0.35, inward.y * 0.35)
		kit.tube("metal_galv", top, arm, 0.03, 0.03, 3, false)
		if not prev.is_empty():
			var mid: Vector3 = (prev[0] + foot) * 0.5
			var drop := minf(prev[1].y, top.y) - 0.15
			kit.box("chainlink", Vector3(mid.x, drop * 0.5, mid.z), Vector3(foot.distance_to(prev[0]), drop, 0.01), 0.0, Vector3(0, turn, 0))
			kit.tube("metal_galv", prev[1], top, 0.025, 0.025, 3, false)
			kit.tube("steel", prev[2], arm, 0.016, 0.016, 3, false)
			kit.tube("steel", prev[1].lerp(prev[2], 0.5), top.lerp(arm, 0.5), 0.016, 0.016, 3, false)
			# Coiled wire along the top.
			var turns := 6
			var last := Vector3.ZERO
			for k in turns + 1:
				var t := float(k) / turns
				var c: Vector3 = prev[1].lerp(top, t) + Vector3(0, 0.22, 0)
				var ang := t * TAU * 2.0
				var q := c + Vector3(inward.x * cos(ang) * 0.2, sin(ang) * 0.2, inward.y * cos(ang) * 0.2)
				if k > 0:
					kit.tube("steel", last, q, 0.013, 0.013, 3, false)
				last = q
		if i % 17 == 8:
			# A warning plate facing into the zone.
			var sign_at := Vector3(p.x + inward.x * 0.07, 1.5, p.y + inward.y * 0.07)
			kit.box("warning_yellow", sign_at, Vector3(0.7, 0.45, 0.03), 0.0, Vector3(0, turn, 0))
			kit.box("warning_stripe", sign_at + Vector3(inward.x * 0.02, -0.12, inward.y * 0.02), Vector3(0.62, 0.07, 0.01), 0.0, Vector3(0, turn, 0))
		prev = [foot, top, arm]

## Runs of wire from `lo` to `hi` that skip the `gaps`, in pieces short enough to cull.
func _wire_side(kits: Dictionary, name_: String, lo: float, hi: float, gaps: Array, inward: Vector2, point: Callable) -> void:
	var cuts: Array = [lo]
	for g: Vector2 in gaps:
		cuts.append_array([g.x, g.y])
	cuts.append(hi)
	for s in range(0, cuts.size(), 2):
		var a: float = cuts[s]
		var b: float = cuts[s + 1]
		var from := a
		while from < b - 0.5:
			var to := minf(b, from + 90.0)
			if b - to < 20.0:
				to = b
			var kit := _kit(kits, "%s%d" % [name_, int(floor((from + to) * 0.5 / 180.0)) + 3])
			_wire(kit, point.call(from), point.call(to), inward)
			from = to

func _quarantine_line() -> void:
	var kits := {}
	_wire_side(kits, "north", -WALL.x, WALL.x, NS_OPEN, Vector2(0, 1), func(x: float): return Vector2(x, -WALL.y - 0.12))
	_wire_side(kits, "south", -WALL.x, WALL.x, NS_OPEN, Vector2(0, -1), func(x: float): return Vector2(x, WALL.y + 0.12))
	_wire_side(kits, "west", -WALL.y, WALL.y, WEST_OPEN, Vector2(1, 0), func(z: float): return Vector2(-WALL.x - 0.12, z))
	_wire_side(kits, "east", -WALL.y, WALL.y, EAST_WALLS, Vector2(-1, 0), func(z: float): return Vector2(WALL.x + 0.12, z))
	# East: the sector closed off from the city with the same blast walls as the roads.
	var segment: ArrayMesh = Props.entry("twall").mesh
	for run: Vector2 in EAST_WALLS:
		var z := run.x + 0.75
		while z < run.y:
			var kit := _kit(kits, "eastwall%d" % (int(floor(z / 150.0)) + 2))
			var tilt := _rng.randf_range(-1.2, 1.2)
			# Its face sits just on the wall line, with the footing outside it.
			kit.add_mesh(segment, Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(_rng.randf_range(-2.5, 2.5)), deg_to_rad(tilt))), Vector3(WALL.x + 0.62 + _rng.randf_range(-0.05, 0.08), 0, z)))
			z += 1.5
	_save_kits(kits, "wire", 260.0)

# ================================================================== near band

## Real tree models just past the wire, in clumps: {centre, half, count, kinds}. They
## thicken the closed stretches and leave the road corridors and fields open.
const GREEN := ["tree_spruce_a", "tree_spruce_b", "tree_spruce_c", "tree_fir_a", "tree_fir_b"]
const AUTUMN := ["tree_spruce_orange", "tree_fir_amber", "tree_spruce_a"]
const SNAGS := ["tree_dead_a", "tree_spruce_c"]
const NEAR := [
	# North: the wooded ridge starts at the wire.
	[Vector2(-340, -238), Vector2(26, 18), 22, GREEN], [Vector2(-286, -246), Vector2(24, 20), 20, GREEN],
	[Vector2(-206, -232), Vector2(34, 16), 24, GREEN], [Vector2(-150, -250), Vector2(20, 18), 12, AUTUMN],
	[Vector2(-84, -234), Vector2(30, 18), 22, GREEN], [Vector2(-8, -248), Vector2(28, 20), 18, GREEN],
	[Vector2(60, -228), Vector2(32, 14), 20, GREEN], [Vector2(110, -256), Vector2(16, 18), 10, SNAGS],
	[Vector2(208, -240), Vector2(30, 20), 22, GREEN], [Vector2(278, -230), Vector2(24, 15), 12, GREEN],
	[Vector2(342, -250), Vector2(24, 20), 10, AUTUMN],
	# West: woods north of the county road, open fields around the road mouths.
	[Vector2(-372, -128), Vector2(14, 28), 16, GREEN], [Vector2(-384, -98), Vector2(14, 16), 8, AUTUMN],
	[Vector2(-366, -34), Vector2(10, 20), 8, GREEN], [Vector2(-376, 98), Vector2(18, 30), 18, GREEN],
	[Vector2(-368, 152), Vector2(14, 22), 10, SNAGS], [Vector2(-388, 238), Vector2(18, 18), 9, SNAGS],
	# South: a few stands in the wet meadow, mostly open.
	[Vector2(-282, 236), Vector2(18, 12), 9, SNAGS], [Vector2(-118, 244), Vector2(24, 14), 11, GREEN],
	[Vector2(46, 232), Vector2(14, 10), 6, GREEN], [Vector2(262, 240), Vector2(30, 16), 14, GREEN],
	# East: thin, between the walls and the first buildings.
	[Vector2(366, -222), Vector2(10, 20), 6, GREEN], [Vector2(364, 134), Vector2(8, 14), 4, SNAGS],
]

func _near_trees() -> void:
	var groups := {}
	var taken: Array[Vector2] = []
	for c: Array in NEAR:
		var kinds: Array = c[3]
		var placed := 0
		for attempt in int(c[2]) * 8:
			if placed >= int(c[2]):
				break
			var a := _rng.randf() * TAU
			# Dense middle, ragged fringe.
			var r := pow(_rng.randf(), 0.65)
			var p: Vector2 = c[0] + Vector2(cos(a), sin(a)) * r * c[1]
			if (absf(p.x) < WALL.x + 3.0 and absf(p.y) < WALL.y + 3.0) or _road_dist(p) < 4.0 or _dist(p, _paths["outfall"]) < 7.0:
				continue
			if taken.any(func(q: Vector2): return q.distance_squared_to(p) < 10.0):
				continue
			taken.append(p)
			placed += 1
			var kind: String = kinds[_rng.randi() % kinds.size()]
			var side := _side(p)
			var key := "%s|%s" % [kind, side]
			if not groups.has(key):
				groups[key] = []
			groups[key].append([_on_land(p, -0.05), _rng.randf() * 360.0, _rng.randf_range(0.7, 1.2) * (1.0 - 0.25 * r * r)])
	var keys := groups.keys()
	keys.sort()
	var script: Script = load("res://scripts/world/map/map_scatter.gd")
	for key: String in keys:
		var parts := key.split("|")
		var node := Node3D.new()
		node.set_script(script)
		node.name = ("%s_%s" % [parts[0].trim_prefix("tree_"), parts[1]]).to_pascal_case()
		var points := PackedVector3Array()
		var yaws := PackedFloat32Array()
		var scales := PackedFloat32Array()
		for t: Array in groups[key]:
			points.append(t[0])
			yaws.append(t[1])
			scales.append(t[2])
		node.set("kind", parts[0])
		node.set("solid", false)
		node.set("points", points)
		node.set("yaws", yaws)
		node.set("scales", scales)
		_root.add_child(node)
		node.owner = _root
	print("near trees: %d" % taken.size())
