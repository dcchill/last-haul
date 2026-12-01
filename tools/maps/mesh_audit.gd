extends RefCounted
## Finds boxes in baked map meshes whose visible faces lie in the same plane and fight.
## Used by repair_meshes.gd and tests/test_map_scene.gd.
##
## MeshKit writes a plain box as 36 consecutive vertices. Anything else (rotated boxes,
## tubes, extrusions) is ignored.

const DIRS := ["res://scenes/maps/outbreak_perimeter/meshes/", "res://scenes/maps/everglades/meshes/", "res://scenes/maps/shipping_terminal/meshes/"]
## Faces closer than this are treated as one plane.
const TOLERANCE := 0.0015
const CELL := 4.0

class Box:
	var part: int
	var surface: int
	var start: int
	var mat: String
	var lo: Vector3
	var hi: Vector3

## Each part: {path, offset, surfaces: [{name, arrays}]}
var parts: Array = []
var boxes: Array = []
var _grid: Dictionary = {}

## Groups of mesh files that share a space: each building's shell with its interior,
## and all the ground work together.
static func groups() -> Array:
	var out := []
	for dir: String in DIRS:
		out.append_array(_groups_in(dir))
	return out

static func _groups_in(dir: String) -> Array:
	var ground := []
	var out := []
	var files := Array(DirAccess.get_files_at(dir))
	for f: String in files:
		if (f.ends_with("_mesh.res") or f.begins_with("porch_")) and f != "streets_streets_street_mesh.res":
			var g := [dir + f]
			var inside := f.replace("_mesh.res", "_interior.res")
			if inside in files:
				g.append(dir + inside)
			out.append(g)
		elif f.contains("paving") or f.contains("street") or f.contains("ground"):
			ground.append(dir + f)
	if not ground.is_empty():
		out.append(ground)
	return out

func load_group(paths: Array) -> void:
	for p: String in paths:
		var mesh: ArrayMesh = load(p)
		var part := {"path": p, "offset": Vector3(0, -0.5, 0) if p.ends_with("/ground.res") else Vector3.ZERO, "surfaces": []}
		for i in mesh.get_surface_count():
			part.surfaces.append({"name": mesh.surface_get_name(i), "arrays": mesh.surface_get_arrays(i)})
		parts.append(part)
	_find_boxes()

func _find_boxes() -> void:
	boxes.clear()
	_grid.clear()
	for p in parts.size():
		for s in parts[p].surfaces.size():
			var surf: Dictionary = parts[p].surfaces[s]
			if surf.arrays[Mesh.ARRAY_INDEX] != null:
				continue
			var v: PackedVector3Array = surf.arrays[Mesh.ARRAY_VERTEX]
			var i := 0
			while i + 36 <= v.size():
				var b := _box_at(v, i)
				if b == null:
					i += 3
					continue
				b.part = p
				b.surface = s
				b.mat = surf.name
				b.lo += parts[p].offset
				b.hi += parts[p].offset
				_register(b)
				i += 36

func _box_at(v: PackedVector3Array, start: int) -> Box:
	var lo := v[start]
	var hi := v[start]
	for k in range(start, start + 36):
		lo = lo.min(v[k])
		hi = hi.max(v[k])
	for k in range(start, start + 36):
		for a in 3:
			if minf(absf(v[k][a] - lo[a]), absf(v[k][a] - hi[a])) > 1e-4:
				return null
	# The first triangle lies on the -x face and the last on the +z face.
	if v[start].x > lo.x + 1e-4 or v[start + 35].z < hi.z - 1e-4:
		return null
	if minf(hi.x - lo.x, minf(hi.y - lo.y, hi.z - lo.z)) < 1e-4:
		return null
	var b := Box.new()
	b.start = start
	b.lo = lo
	b.hi = hi
	return b

func _register(b: Box) -> void:
	boxes.append(b)
	for x in range(floori(b.lo.x / CELL), floori(b.hi.x / CELL) + 1):
		for z in range(floori(b.lo.z / CELL), floori(b.hi.z / CELL) + 1):
			var k := Vector2i(x, z)
			if not _grid.has(k):
				_grid[k] = []
			_grid[k].append(b)

func covered(p: Vector3, a: Box, b: Box) -> bool:
	for o: Box in _grid.get(Vector2i(floori(p.x / CELL), floori(p.z / CELL)), []):
		if o != a and o != b and p.x > o.lo.x + 1e-4 and p.x < o.hi.x - 1e-4 and p.y > o.lo.y + 1e-4 and p.y < o.hi.y - 1e-4 and p.z > o.lo.z + 1e-4 and p.z < o.hi.z - 1e-4:
			return true
	return false

## Visible pairs of same-facing, coplanar, overlapping faces in different materials:
## {a, b, axis, side, area, at}
func pairs(min_area := 0.0) -> Array:
	var planes := {}
	for b: Box in boxes:
		for axis in 3:
			for side in 2:
				var off: float = (b.hi if side else b.lo)[axis]
				var k := Vector3i(axis, side, roundi(off / 0.01))
				if not planes.has(k):
					planes[k] = []
				planes[k].append(b)
	var out := []
	for k: Vector3i in planes:
		var list: Array = planes[k]
		var u := (k.x + 1) % 3
		var w := (k.x + 2) % 3
		# Neighbours in the next slot too, for planes that straddle a rounding edge.
		var next: Array = planes.get(Vector3i(k.x, k.y, k.z + 1), [])
		# Sweep along one axis so only faces that overlap there are compared.
		var all: Array = list.map(func(b): return [b.lo[u], b, true])
		all.append_array(next.map(func(b): return [b.lo[u], b, false]))
		all.sort_custom(func(p, q): return p[0] < q[0])
		for i in all.size():
			var a: Box = all[i][1]
			for j in range(i + 1, all.size()):
				var b: Box = all[j][1]
				if all[j][0] > a.hi[u] - 0.003:
					break
				if a.mat == b.mat or not (all[i][2] or all[j][2]):
					continue
				var hit := _overlap(a, b, k.x, k.y, u, w)
				if not hit.is_empty() and hit.area >= min_area:
					out.append(hit)
	return out

func _overlap(a: Box, b: Box, axis: int, side: int, u: int, w: int) -> Dictionary:
	var oa: float = (a.hi if side else a.lo)[axis]
	var ob: float = (b.hi if side else b.lo)[axis]
	if absf(oa - ob) > TOLERANCE:
		return {}
	var u0 := maxf(a.lo[u], b.lo[u])
	var u1 := minf(a.hi[u], b.hi[u])
	var w0 := maxf(a.lo[w], b.lo[w])
	var w1 := minf(a.hi[w], b.hi[w])
	if u1 - u0 < 0.003 or w1 - w0 < 0.003:
		return {}
	var seen := 0
	var at := Vector3.ZERO
	for tu: float in [0.05, 0.5, 0.95]:
		for tw: float in [0.05, 0.5, 0.95]:
			var p := Vector3.ZERO
			p[axis] = maxf(oa, ob) + 0.002 if side else minf(oa, ob) - 0.002
			p[u] = lerpf(u0, u1, tu)
			p[w] = lerpf(w0, w1, tw)
			if not covered(p, a, b):
				seen += 1
				at = p
	if seen == 0:
		return {}
	return {"a": a, "b": b, "axis": axis, "side": side, "area": (u1 - u0) * (w1 - w0) * seen / 9.0, "at": at}
