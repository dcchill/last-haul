class_name RoadNetwork
extends RefCounted
## The Woodlands road splines, baked by tools/maps/woodlands/road_network.py into
## data/terrain/woodlands_roads.json. Each road is a chain of control points (x, y, z)
## with a long profile already solved, so the ground is graded to the same heights.
## Queries here are pure data; ribbon() builds the drawable strip.

const DATA := "res://data/terrain/woodlands_roads.json"
const CELL := 64.0

var nodes: Array[Vector3] = []
var roads: Array[Dictionary] = []  # {id, cls, w, a, b, pts: PackedVector3Array}
var _grid := {}  # Vector2i -> Array of [road index, segment index]

static func load_default() -> RoadNetwork:
	var net := RoadNetwork.new()
	net.load_file(DATA)
	return net

func load_file(path: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	nodes.clear()
	roads.clear()
	_grid.clear()
	for n: Array in d.nodes:
		nodes.append(Vector3(n[0], n[1], n[2]))
	for r: Dictionary in d.roads:
		var pts := PackedVector3Array()
		for p: Array in r.p:
			pts.append(Vector3(p[0], p[1], p[2]))
		roads.append({"id": r.id, "cls": r.cls, "w": float(r.w), "a": int(r.a), "b": int(r.b), "pts": pts, "visual_only": r.get("visual_only", false), "span": r.get("span", [])})
	_index()

func _index() -> void:
	for ri in roads.size():
		var pts: PackedVector3Array = roads[ri].pts
		# Some junction traces run out and back along the same road. Keep
		# their IDs stable, but don't draw or collide with a duplicate lane.
		if roads[ri].a == roads[ri].b:
			var reverse := pts.duplicate()
			reverse.reverse()
			if reverse == pts:
				continue
		for si in pts.size() - 1:
			var lo := Vector2(minf(pts[si].x, pts[si + 1].x), minf(pts[si].z, pts[si + 1].z))
			var hi := Vector2(maxf(pts[si].x, pts[si + 1].x), maxf(pts[si].z, pts[si + 1].z))
			var pad: float = roads[ri].w
			for cx in range(floori((lo.x - pad) / CELL), floori((hi.x + pad) / CELL) + 1):
				for cz in range(floori((lo.y - pad) / CELL), floori((hi.y + pad) / CELL) + 1):
					var k := Vector2i(cx, cz)
					if not _grid.has(k):
						_grid[k] = []
					_grid[k].append([ri, si])

## Closest road to (x, z) within `reach` metres of its centreline, or {} if none.
## Returns {road, cls, dist, y, half, on} where `on` means inside the road's width.
func nearest(x: float, z: float, reach: float = 8.0) -> Dictionary:
	var best := {}
	var best_d := reach
	var p := Vector2(x, z)
	var c0 := Vector2i(floori((x - reach) / CELL), floori((z - reach) / CELL))
	var c1 := Vector2i(floori((x + reach) / CELL), floori((z + reach) / CELL))
	for cx in range(c0.x, c1.x + 1):
		for cz in range(c0.y, c1.y + 1):
			for e: Array in _grid.get(Vector2i(cx, cz), []):
				if roads[e[0]].visual_only:
					continue
				var pts: PackedVector3Array = roads[e[0]].pts
				var a := pts[e[1]]
				var b := pts[e[1] + 1]
				var ab := Vector2(b.x - a.x, b.z - a.z)
				var len2 := ab.length_squared()
				var t := 0.0 if len2 < 1e-9 else clampf((p - Vector2(a.x, a.z)).dot(ab) / len2, 0.0, 1.0)
				var q := Vector2(a.x, a.z) + ab * t
				var dist := p.distance_to(q)
				if dist < best_d:
					best_d = dist
					best = {"road": e[0], "cls": roads[e[0]].cls, "dist": dist, "y": lerpf(a.y, b.y, t),
						"half": roads[e[0]].w, "on": dist <= roads[e[0]].w}
	return best

func surface_at(x: float, z: float) -> String:
	var n := nearest(x, z, 4.0)
	if n.is_empty() or not n.on:
		return ""
	return "asphalt" if n.cls == "main" else "gravel"

func length(ri: int) -> float:
	var pts: PackedVector3Array = roads[ri].pts
	var s := 0.0
	for i in pts.size() - 1:
		s += Vector2(pts[i + 1].x - pts[i].x, pts[i + 1].z - pts[i].z).length()
	return s

## Triangle-strip ribbon for one road, `lift` metres above its profile. UV.y runs along
## the road in metres / `v_scale`. Returns an ArrayMesh with one surface, or null.
func ribbon(ri: int, lift: float = 0.04, v_scale: float = 4.0) -> ArrayMesh:
	var pts: PackedVector3Array = roads[ri].pts
	if pts.size() < 2:
		return null
	var half: float = roads[ri].w
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var s := 0.0
	for i in pts.size():
		var a := pts[maxi(i - 1, 0)]
		var b := pts[mini(i + 1, pts.size() - 1)]
		var dir := Vector2(b.x - a.x, b.z - a.z).normalized()
		var side := Vector3(-dir.y, 0, dir.x) * half
		if i > 0:
			s += Vector2(pts[i].x - pts[i - 1].x, pts[i].z - pts[i - 1].z).length()
		var c := pts[i] + Vector3(0, lift, 0)
		verts.append_array([c - side, c + side])
		uvs.append_array([Vector2(0, s / v_scale), Vector2(1, s / v_scale)])
		norms.append_array([Vector3.UP, Vector3.UP])
		if i > 0:
			var k := (i - 1) * 2
			idx.append_array([k, k + 2, k + 1, k + 1, k + 2, k + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## Road surface triangles overlapping `area` (x/z), as {cls: PackedVector3Array} with
## vertices relative to `origin`. Whole segments are kept, so edges may overhang the area.
func faces_in(area: Rect2, origin: Vector3, lift: float) -> Dictionary:
	var out := {}
	var seen := {}
	var c0 := Vector2i(floori(area.position.x / CELL), floori(area.position.y / CELL))
	var c1 := Vector2i(floori(area.end.x / CELL), floori(area.end.y / CELL))
	for cx in range(c0.x, c1.x + 1):
		for cz in range(c0.y, c1.y + 1):
			for e: Array in _grid.get(Vector2i(cx, cz), []):
				var key: int = e[0] * 100000 + e[1]
				if seen.has(key):
					continue
				seen[key] = true
				var r: Dictionary = roads[e[0]]
				var pts: PackedVector3Array = r.pts
				var i: int = e[1]
				var l := _edge(pts, i, r.w)
				var rr := _edge(pts, i + 1, r.w)
				var lo := Vector2(minf(minf(l[0].x, l[1].x), minf(rr[0].x, rr[1].x)), minf(minf(l[0].z, l[1].z), minf(rr[0].z, rr[1].z)))
				var hi := Vector2(maxf(maxf(l[0].x, l[1].x), maxf(rr[0].x, rr[1].x)), maxf(maxf(l[0].z, l[1].z), maxf(rr[0].z, rr[1].z)))
				if not area.intersects(Rect2(lo, hi - lo)):
					continue
				var cls: String = r.cls + ("_visual" if r.visual_only else "")
				if not r.span.is_empty() and i >= r.span[0] and i < r.span[1]:
					cls += "_span"
				if not out.has(cls):
					out[cls] = PackedVector3Array()
				var up := Vector3(0, lift, 0) - origin
				out[cls].append_array([l[0] + up, rr[0] + up, l[1] + up, l[1] + up, rr[0] + up, rr[1] + up])
	return out

## The bridge deck follows an engineered profile above the water. Return
## its actual surface level only inside the span's carriageway.
func span_height(at: Vector2) -> float:
	for r: Dictionary in roads:
		if r.span.is_empty():
			continue
		var points: PackedVector3Array = r.pts
		for i in range(int(r.span[0]),int(r.span[1])):
			var a := points[i]
			var b := points[i+1]
			var start := Vector2(a.x,a.z)
			var delta := Vector2(b.x-a.x,b.z-a.z)
			var t := (at-start).dot(delta)/delta.length_squared()
			if t >= 0. and t <= 1. and at.distance_to(start+delta*t) <= r.w+.5:
				return lerpf(a.y,b.y,t)-.15+.007
	return NAN


## Left and right edge points of the road at control point i.
func _edge(pts: PackedVector3Array, i: int, half: float) -> Array:
	var a := pts[maxi(i - 1, 0)]
	var b := pts[mini(i + 1, pts.size() - 1)]
	var dir := Vector2(b.x - a.x, b.z - a.z).normalized()
	var side := Vector3(-dir.y, 0, dir.x) * half
	return [pts[i] - side, pts[i] + side]
