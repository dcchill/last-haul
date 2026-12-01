@tool
class_name MapRiverTerrain
extends MapPiece
## Flat ground at y = 0 with riverbeds sunk into it, and the water that fills them. Each
## RiverChannel child cuts a channel or basin. Where they overlap the deeper cut wins, so
## junctions, islands and estuaries need no extra work. This replaces the map's ground
## inside `size`: don't leave another ground mesh or collider there. Don't rotate it.

## Cells per chunk side. Chunks nothing cuts into are a single quad.
const CHUNK := 24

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
var _nx := 0
var _nz := 0
var _step := Vector2.ONE
var _queued := false

func queue_refresh() -> void:
	if _queued or not Engine.is_editor_hint() or not is_inside_tree():
		return
	_queued = true
	(func():
		_queued = false
		refresh()).call_deferred()

func channels() -> Array:
	return get_children().filter(func(c): return c is RiverChannel)

## Samples every grid corner. Heights are zero or below.
func compute_heights() -> void:
	_nx = maxi(1, ceili(size.x / cell))
	_nz = maxi(1, ceili(size.y / cell))
	_step = Vector2(size.x / _nx, size.y / _nz)
	_heights = PackedFloat32Array()
	_heights.resize((_nx + 1) * (_nz + 1))
	for c: RiverChannel in channels():
		var pts := c.outline_points()
		if c.filled:
			_cut_basin(c, pts)
		else:
			for k in pts.size() - 1:
				_cut_segment(c, pts[k], pts[k + 1])

func _corner(i: int, j: int) -> Vector2:
	return Vector2(i * _step.x, j * _step.y) - size * 0.5

## Grid corners inside `r`, as [i0, i1, j0, j1] inclusive.
func _corners_in(r: Rect2) -> Array:
	var lo := (r.position + size * 0.5) / _step
	var hi := (r.end + size * 0.5) / _step
	return [clampi(floori(lo.x), 0, _nx), clampi(ceili(hi.x), 0, _nx), clampi(floori(lo.y), 0, _nz), clampi(ceili(hi.y), 0, _nz)]

func _lower(i: int, j: int, h: float) -> void:
	var k := j * (_nx + 1) + i
	_heights[k] = minf(_heights[k], h)

func _cut_segment(c: RiverChannel, a: Vector2, b: Vector2) -> void:
	var half := c.width * 0.5
	var run := minf(c.bank, half)
	var n := _corners_in(Rect2(a, Vector2.ZERO).expand(b).grow(half))
	for j in range(n[2], n[3] + 1):
		for i in range(n[0], n[1] + 1):
			var p := _corner(i, j)
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
			if d < half:
				_lower(i, j, -c.depth * clampf((half - d) / run, 0.0, 1.0))

func _cut_basin(c: RiverChannel, pts: PackedVector2Array) -> void:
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
			_lower(i, j, -c.depth * clampf(edge / c.bank, 0.0, 1.0))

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

func max_depth() -> float:
	var low := 0.0
	for h in _heights:
		low = minf(low, h)
	return -low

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
					if _heights[j * w + i] < 0.0:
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
	return out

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

## The ground, its collision and its water as ordinary nodes.
func build() -> Node3D:
	var tris := triangles()
	var root := Node3D.new()
	root.name = "RiverGround"
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _mesh(tris)
	root.add_child(mi)
	for key: String in tris:
		var body := StaticBody3D.new()
		body.name = "Ground_" + key
		body.collision_layer = 1
		body.collision_mask = 0
		body.set_meta("surface", key)
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(tris[key])
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		root.add_child(body)
	var deepest := max_depth()
	if deepest > -water_level:
		var water := WaterBody.new(size, deepest + water_level)
		water.name = "Water"
		water.position.y = water_level
		root.add_child(water)
	return root

func _preview() -> Node3D:
	return build()

func _get_configuration_warnings() -> PackedStringArray:
	var out := PackedStringArray()
	if channels().is_empty():
		out.append("Add RiverChannel children to cut riverbeds.")
	for c: RiverChannel in channels():
		var run := c.bank if c.filled else minf(c.bank, c.width * 0.5)
		if rad_to_deg(atan(c.depth / run)) > 40.0:
			out.append("%s: banks too steep to walk out of. Widen `bank` or reduce `depth`." % c.name)
	return out

func emit(zone: Zone) -> void:
	var g := build()
	g.position = zone._rel_xform(self).origin
	zone.add_child(g)
