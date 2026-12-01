class_name WaterBody
extends Node3D
## A body of water that can be waded, swum and drowned in. The node sits on the water
## surface at the centre of the rectangle, and the water reaches `depth` below it.
## Rotate it only around Y. It has no collision: the bed and banks come from the map.

const GROUP := "water"
## Water deeper than this over the ground is somewhere the infected won't go.
const WADE_LIMIT := 0.35
## How far under the bed a point still counts, so feet resting on it never slip out.
const BED_SLACK := 0.4

var size := Vector2(10, 10)
var depth := 3.0
## Optional mask: one byte per cell of a grid over `size`, row by row, 1 where there is
## water. Empty means the whole rectangle.
var cells := PackedByteArray()
var grid := Vector2i.ZERO

func _init(size_ := Vector2(10, 10), depth_ := 3.0) -> void:
	size = size_
	depth = depth_

## Limits the water to the marked cells. Call before adding it to the tree.
func set_cells(cells_: PackedByteArray, grid_: Vector2i) -> void:
	cells = cells_
	grid = grid_

func _ready() -> void:
	add_to_group(GROUP)
	var mi := surface_mesh(size)
	if not cells.is_empty():
		mi.mesh = _masked_mesh()
	add_child(mi)

## The water as local rectangles: all of it, or the masked cells merged into runs, and
## equal runs on neighbouring rows merged into one.
func rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if cells.is_empty():
		out.append(Rect2(-size * 0.5, size))
		return out
	var cell := size / Vector2(grid)
	var open := {}   # Vector2i(first, end) -> first row
	for j in grid.y + 1:
		var runs := {}
		if j < grid.y:
			var i := 0
			while i < grid.x:
				if cells[j * grid.x + i] == 0:
					i += 1
					continue
				var first := i
				while i < grid.x and cells[j * grid.x + i] == 1:
					i += 1
				runs[Vector2i(first, i)] = true
		for run: Vector2i in open.keys():
			if not runs.has(run):
				out.append(Rect2(Vector2(run.x, open[run]) * cell - size * 0.5, Vector2(run.y - run.x, j - int(open[run])) * cell))
				open.erase(run)
		for run: Vector2i in runs:
			if not open.has(run):
				open[run] = j
	return out

func _masked_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	for r in rects():
		var a := Vector3(r.position.x, 0, r.position.y)
		var b := Vector3(r.end.x, 0, r.position.y)
		var c := Vector3(r.end.x, 0, r.end.y)
		var d := Vector3(r.position.x, 0, r.end.y)
		verts.append_array(PackedVector3Array([a, b, c, a, c, d]))
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, Mats.get_mat("water"))
	return m

static func surface_mesh(s: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.size = s
	m.material = Mats.get_mat("water")
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Surface height over `p`, or NAN when `p` is beside or below this water. Points above
## the surface count, so callers compare heights themselves.
func level_at(p: Vector3) -> float:
	var local := global_transform.affine_inverse() * p
	if absf(local.x) > size.x * 0.5 or absf(local.z) > size.y * 0.5 or local.y < -depth - BED_SLACK:
		return NAN
	if not cells.is_empty():
		var at := Vector2i(((Vector2(local.x, local.z) + size * 0.5) / size * Vector2(grid)).floor()).clamp(Vector2i.ZERO, grid - Vector2i.ONE)
		if cells[at.y * grid.x + at.x] == 0:
			return NAN
	return global_position.y

## How far `p` is under water. Zero means dry.
static func submersion(tree: SceneTree, p: Vector3) -> float:
	var best := 0.0
	for w: WaterBody in tree.get_nodes_in_group(GROUP):
		var level := w.level_at(p)
		if not is_nan(level):
			best = maxf(best, level - p.y)
	return best

## Whether the ground at or below `p` is too deep under water to walk on. Casts down
## from just above `p`, so a bridge deck over water is dry ground.
static func too_deep(world: World3D, tree: SceneTree, p: Vector3) -> bool:
	for body: WaterBody in tree.get_nodes_in_group(GROUP):
		var level := body.level_at(p)
		if is_nan(level):
			continue
		var from := p + Vector3.UP * 0.6
		var bottom := Vector3(p.x, minf(level - body.depth - BED_SLACK, p.y - 0.5), p.z)
		var hit := world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, bottom, 1))
		var ground: float = hit.position.y if not hit.is_empty() else bottom.y
		if level - ground > WADE_LIMIT:
			return true
	return false

## Cuts deep water out of a navmesh bake, so no path leads through it.
static func carve(src: NavigationMeshSourceGeometryData3D, bodies: Array) -> void:
	for body: WaterBody in bodies:
		var low := body.global_position.y - body.depth - BED_SLACK
		var tall := body.global_position.y - WADE_LIMIT - low
		if tall <= 0.0:
			continue
		for r in body.rects():
			var corners := PackedVector3Array()
			for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
				var at := body.global_transform * Vector3(c.x, 0.0, c.y)
				corners.append(Vector3(at.x, 0.0, at.z))
			src.add_projected_obstruction(corners, low, tall, true)

## Distinguishes navmesh caches for different water.
static func signature(bodies: Array) -> int:
	var parts := []
	for body: WaterBody in bodies:
		parts.append([body.global_transform, body.size, body.depth, hash(body.cells)])
	return hash(parts)
