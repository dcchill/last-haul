@tool
class_name MapRiverTerrain
extends MapPiece
## Ground that is flat at y = 0 except where its RiverChannel children shape it:
## riverbeds and ditches cut down, berms and mounds raised. Overlapping cuts take the
## deeper one, so junctions, islands and estuaries need no extra work; overlapping rises
## take the higher one; a cut beats a rise. Cuts that aren't `dry` fill with water below
## `water_level`. This replaces the map's ground inside `size`: don't leave another
## ground mesh or collider there. Don't rotate it.

## Cells per chunk side. Chunks nothing shapes are a single quad.
const CHUNK := 24
## Longest side of one mesh and collider, in metres, so big maps still cull.
const TILE := 120.0
## The ground's bodies. They are surfaces, not solids.
const GROUND_GROUP := "terrain_ground"
## Steepest slope that can still be walked.
const MAX_SLOPE := 40.0

@export var size := Vector2(96, 96):
	set(v):
		size = v
		queue_refresh()
## Grid spacing of the cut ground, in metres.
@export var cell := 1.0:
	set(v):
		cell = clampf(v, 0.5, 4.0)
		queue_refresh()
## Water surface relative to the ground. Below zero leaves a dry lip along each bank.
@export var water_level := -0.3:
	set(v):
		water_level = minf(v, -0.05)
		queue_refresh()
## Material keys, which are also the footstep surface ids.
@export var ground_material := "grass":
	set(v):
		ground_material = v
		queue_refresh()
@export var shore_material := "sand":
	set(v):
		shore_material = v
		queue_refresh()
@export var bed_material := "mud":
	set(v):
		bed_material = v
		queue_refresh()
## Material drawn for the "mud" surface, which has no material of its own.
const DRAWN := {"mud": "dirt"}
## Below this depth the shore gives way to the bed.
@export var bed_below := 1.3:
	set(v):
		bed_below = v
		queue_refresh()

var _heights := PackedFloat32Array()
## Cuts that can hold water, dry cuts and rises. `_heights` is composed from them.
var _wet := PackedFloat32Array()
var _dry := PackedFloat32Array()
var _rise := PackedFloat32Array()
var _nx := 0
var _nz := 0
var _step := Vector2.ONE
var _queued := false
## Runtime-only convex XZ openings in terrain coordinates. The building supplies
## the retaining walls and floor. Never fill the dry land above them with water.
var openings: Array[PackedVector2Array] = []

func queue_refresh() -> void:
	if _queued or not Engine.is_editor_hint() or not is_inside_tree():
		return
	_queued = true
	(func():
		_queued = false
		refresh()).call_deferred()

func channels() -> Array:
	return get_children().filter(func(c): return c is RiverChannel)

## Samples every grid corner.
func compute_heights() -> void:
	_nx = maxi(1, ceili(size.x / cell))
	_nz = maxi(1, ceili(size.y / cell))
	_step = Vector2(size.x / _nx, size.y / _nz)
	var count := (_nx + 1) * (_nz + 1)
	_wet = _zeroes(count)
	_dry = _zeroes(count)
	_rise = _zeroes(count)
	for c: RiverChannel in channels():
		var pts := c.outline_points()
		if c.filled:
			_shape_basin(c, pts)
		else:
			for k in pts.size() - 1:
				_shape_segment(c, pts[k], pts[k + 1])
	_heights = _zeroes(count)
	for k in count:
		var cut := minf(_wet[k], _dry[k])
		_heights[k] = cut if cut < 0.0 else _rise[k]

static func _zeroes(count: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(count)
	return out

func _corner(i: int, j: int) -> Vector2:
	return Vector2(i * _step.x, j * _step.y) - size * 0.5

## Grid corners inside `r`, as [i0, i1, j0, j1] inclusive.
func _corners_in(r: Rect2) -> Array:
	var lo := (r.position + size * 0.5) / _step
	var hi := (r.end + size * 0.5) / _step
	return [clampi(floori(lo.x), 0, _nx), clampi(ceili(hi.x), 0, _nx), clampi(floori(lo.y), 0, _nz), clampi(ceili(hi.y), 0, _nz)]

## Applies `amount` (0 or more) of feature `c` at a grid corner.
func _apply(c: RiverChannel, i: int, j: int, amount: float) -> void:
	var k := j * (_nx + 1) + i
	if c.raised:
		_rise[k] = maxf(_rise[k], amount)
	elif c.dry:
		_dry[k] = minf(_dry[k], -amount)
	else:
		_wet[k] = minf(_wet[k], -amount)

func _shape_segment(c: RiverChannel, a: Vector2, b: Vector2) -> void:
	var half := c.width * 0.5
	var run := c.run()
	var n := _corners_in(Rect2(a, Vector2.ZERO).expand(b).grow(half))
	for j in range(n[2], n[3] + 1):
		for i in range(n[0], n[1] + 1):
			var p := _corner(i, j)
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
			if d < half:
				_apply(c, i, j, c.depth * c.profile((half - d) / run))

func _shape_basin(c: RiverChannel, pts: PackedVector2Array) -> void:
	if pts.size() < 3:
		return
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	var n := _corners_in(box)
	for j in range(n[2], n[3] + 1):
		for i in range(n[0], n[1] + 1):
			var p := _corner(i, j)
			if not Geometry2D.is_point_in_polygon(p, pts):
				continue
			var edge := INF
			for k in pts.size():
				edge = minf(edge, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[k], pts[(k + 1) % pts.size()])))
			_apply(c, i, j, c.depth * c.profile(edge / c.bank))

## Ground height at a local point, for placing things on banks. Call compute_heights first.
func height_at(p: Vector2) -> float:
	var g := ((p + size * 0.5) / _step).clamp(Vector2.ZERO, Vector2(_nx, _nz))
	var i := mini(int(g.x), _nx - 1)
	var j := mini(int(g.y), _nz - 1)
	var f := g - Vector2(i, j)
	var w := _nx + 1
	var h00 := _heights[j * w + i]
	var h11 := _heights[(j + 1) * w + i + 1]
	# The same diagonal as the mesh.
	if f.x >= f.y:
		var h10 := _heights[j * w + i + 1]
		return h00 + (h10 - h00) * f.x + (h11 - h10) * f.y
	var h01 := _heights[(j + 1) * w + i]
	return h00 + (h11 - h01) * f.x + (h01 - h00) * f.y

## Depth of the lowest ground.
func max_depth() -> float:
	var low := 0.0
	for h in _heights:
		low = minf(low, h)
	return -low

## Depth of the lowest ground that holds water.
func water_depth() -> float:
	var low := 0.0
	for h in _wet:
		low = minf(low, h)
	return -low

## The grid cells touching a local rect, each as a local rect. Call compute_heights first.
func cells_in(r: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var n := _corners_in(r)
	for j in range(n[2], n[3]):
		for i in range(n[0], n[1]):
			out.append(Rect2(_corner(i, j), _step))
	return out

## Grid corners further than `flat` from level, in local space. Call compute_heights first.
func shaped_corners(flat := 0.02) -> PackedVector3Array:
	var out := PackedVector3Array()
	for j in _nz + 1:
		for i in _nx + 1:
			if absf(_heights[j * (_nx + 1) + i]) > flat:
				out.append(_vertex(i, j))
	return out

## One byte per grid cell, row by row: 1 where a wet cut reaches below the water.
func water_cells() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(_nx * _nz)
	var w := _nx + 1
	for j in _nz:
		for i in _nx:
			var k := j * w + i
			if minf(minf(_wet[k], _wet[k + 1]), minf(_wet[k + w], _wet[k + w + 1])) < water_level:
				out[j * _nx + i] = 1
	return out

## Local points where a dry cut runs into water, which would end in a wall of it.
func flooded_dry_cuts() -> PackedVector2Array:
	var out := PackedVector2Array()
	var cells := water_cells()
	var w := _nx + 1
	for j in _nz + 1:
		for i in _nx + 1:
			var k := j * w + i
			if _dry[k] >= water_level or _wet[k] < water_level:
				continue
			var touches := false
			for cj in range(maxi(j - 1, 0), mini(j + 1, _nz)):
				for ci in range(maxi(i - 1, 0), mini(i + 1, _nx)):
					touches = touches or cells[cj * _nx + ci] == 1
			if touches:
				out.append(_corner(i, j))
	return out

## {surface id: PackedVector3Array of triangle corners}, in local space.
func triangles() -> Dictionary:
	compute_heights()
	var out: Dictionary = {}
	var w := _nx + 1
	for cj in range(0, _nz, CHUNK):
		for ci in range(0, _nx, CHUNK):
			var i1 := mini(ci + CHUNK, _nx)
			var j1 := mini(cj + CHUNK, _nz)
			var cut := false
			for j in range(cj, j1 + 1):
				for i in range(ci, i1 + 1):
					if _heights[j * w + i] != 0.0:
						cut = true
						break
				if cut:
					break
			if not cut:
				_quad(out, ci, cj, i1, j1)
				continue
			for j in range(cj, j1):
				for i in range(ci, i1):
					_quad(out, i, j, i + 1, j + 1)
	for opening in openings:
		for key: String in out:
			out[key] = cut_opening(out[key], opening)
	return out

## Split each triangle against successive edges, keeping the outside pieces.
## This also handles an entire basement inside one large flat terrain triangle.
static func cut_opening(vertices: PackedVector3Array, polygon: PackedVector2Array) -> PackedVector3Array:
	var bounds := Rect2(polygon[0], Vector2.ZERO)
	var planes: Array[Plane] = []
	var sign_factor := -1.0 if Geometry2D.is_polygon_clockwise(polygon) else 1.0
	for i in polygon.size():
		var p := polygon[i]
		bounds = bounds.expand(p)
		var edge := (polygon[(i + 1) % polygon.size()] - p).normalized()
		var normal := Vector3(edge.y, 0, -edge.x) * sign_factor
		planes.append(Plane(normal, Vector3(p.x, 0, p.y)))
	var result := PackedVector3Array()
	var start := 0
	for i in range(0, vertices.size(), 3):
		var a := vertices[i]
		var b := vertices[i + 1]
		var c := vertices[i + 2]
		var rect := Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z)).expand(Vector2(c.x, c.z))
		if not rect.intersects(bounds): continue
		result.append_array(vertices.slice(start, i))
		start = i + 3
		var inside := PackedVector3Array([a, b, c])
		for plane in planes:
			var outside := Geometry3D.clip_polygon(inside, -plane)
			for j in range(2, outside.size()):
				if (outside[j-1] - outside[0]).cross(outside[j] - outside[0]).length_squared() < 1e-12: continue
				result.append(outside[0])
				result.append(outside[j-1])
				result.append(outside[j])
			inside = Geometry3D.clip_polygon(inside, plane)
			if inside.size() < 3: break
	result.append_array(vertices.slice(start))
	return result

func _vertex(i: int, j: int) -> Vector3:
	var p := _corner(i, j)
	return Vector3(p.x, _heights[j * (_nx + 1) + i], p.y)

func _quad(out: Dictionary, i0: int, j0: int, i1: int, j1: int) -> void:
	var a := _vertex(i0, j0)
	var b := _vertex(i1, j0)
	var c := _vertex(i1, j1)
	var d := _vertex(i0, j1)
	# Clockwise from above, which Godot treats as the front face.
	_triangle(out, a, b, c)
	_triangle(out, a, c, d)

func _triangle(out: Dictionary, a: Vector3, b: Vector3, c: Vector3) -> void:
	var mid := (a.y + b.y + c.y) / 3.0
	var key := ground_material
	if mid < -bed_below:
		key = bed_material
	elif mid < -0.01:
		key = shore_material
	if not out.has(key):
		out[key] = PackedVector3Array()
	var list: PackedVector3Array = out[key]
	list.append_array(PackedVector3Array([a, b, c]))
	out[key] = list

func _mesh(tris: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for key: String in tris:
		var verts: PackedVector3Array = tris[key]
		var normals := PackedVector3Array()
		normals.resize(verts.size())
		for k in range(0, verts.size(), 3):
			var n := (verts[k + 2] - verts[k]).cross(verts[k + 1] - verts[k]).normalized()
			for m in 3:
				normals[k + m] = n
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var i := mesh.get_surface_count() - 1
		var drawn: String = DRAWN.get(key, key)
		mesh.surface_set_name(i, drawn)
		mesh.surface_set_material(i, Mats.still(drawn))
	return mesh

## `tris` split into tiles of about TILE metres: {Vector2i: {surface id: corners}}.
func _tiles(tris: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var across := Vector2i(maxi(1, ceili(size.x / TILE)), maxi(1, ceili(size.y / TILE)))
	var tile := size / Vector2(across)
	for key: String in tris:
		var verts: PackedVector3Array = tris[key]
		for k in range(0, verts.size(), 3):
			var mid := (verts[k] + verts[k + 1] + verts[k + 2]) / 3.0
			var at := Vector2i(((Vector2(mid.x, mid.z) + size * 0.5) / tile).floor()).clamp(Vector2i.ZERO, across - Vector2i.ONE)
			if not out.has(at):
				out[at] = {}
			var list: PackedVector3Array = out[at].get(key, PackedVector3Array())
			list.append_array(PackedVector3Array([verts[k], verts[k + 1], verts[k + 2]]))
			out[at][key] = list
	return out

## The ground, its collision and its water as ordinary nodes.
func build() -> Node3D:
	var tiles := _tiles(triangles())
	var root := Node3D.new()
	root.name = "RiverGround"
	for at: Vector2i in tiles:
		var suffix := "" if tiles.size() == 1 else "_%d_%d" % [at.x, at.y]
		var mi := MeshInstance3D.new()
		mi.name = "Mesh" + suffix
		mi.mesh = _mesh(tiles[at])
		root.add_child(mi)
		for key: String in tiles[at]:
			var body := StaticBody3D.new()
			body.name = "Ground_" + key + suffix
			body.add_to_group(GROUND_GROUP)
			body.collision_layer = 1
			body.collision_mask = 0
			body.set_meta("surface", key)
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(tiles[at][key])
			var cs := CollisionShape3D.new()
			cs.shape = shape
			body.add_child(cs)
			root.add_child(body)
	var deepest := water_depth()
	if deepest > -water_level:
		var water := WaterBody.new(size, deepest + water_level)
		water.name = "Water"
		water.position.y = water_level
		# Without dry cuts the whole rectangle is water, hidden wherever ground covers it.
		if not openings.is_empty() or channels().any(func(c): return c.dry and not c.raised):
			water.set_cells(water_cells(), Vector2i(_nx, _nz))
		root.add_child(water)
	return root

func _preview() -> Node3D:
	return build()

func _get_configuration_warnings() -> PackedStringArray:
	var out := PackedStringArray()
	if channels().is_empty():
		out.append("Add RiverChannel children to cut riverbeds.")
	for c: RiverChannel in channels():
		if c.max_slope() > MAX_SLOPE:
			out.append("%s: sides too steep to walk (%.0f degrees). Widen `bank` or reduce `depth`." % [c.name, c.max_slope()])
	if is_inside_tree():
		compute_heights()
		var flooded := flooded_dry_cuts()
		if not flooded.is_empty():
			out.append("A dry cut runs into water near local %s. Keep it clear, or make it wet." % flooded[0].round())
	return out

func emit(zone: Zone) -> void:
	var g := build()
	g.position = zone._rel_xform(self).origin
	zone.add_child(g)
