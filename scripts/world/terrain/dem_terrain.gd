@tool
class_name DemTerrain
extends Node3D
## Terrain from a survey height grid, too large to hold as meshes. The ground is a
## quadtree of 32x32-cell tiles, finest around the camera and rebuilt off the main
## thread; collision, trees and grass exist only close by. Built by
## tools/maps/woodlands/build_dem.py. In the editor only the coarse tiles are shown.

const DATA := "res://data/terrain/woodlands.json"
const HEIGHTS := "res://data/terrain/woodlands_height.gz"
const FEATURES := "res://data/terrain/woodlands_features.json"
const FEATURE_MASK := "res://assets/terrain/woodlands_features.png"
const SHADER := preload("res://shaders/dem_terrain.gdshader")

## Cells along a tile's edge, for ground meshes and collision alike.
const CELLS := 32
## Largest ground tile, in samples; halved down to CELLS.
const ROOT := 512
## A tile splits while the camera is within this many of its own widths.
const SPLIT := 1.2
## Collision tiles kept each side of the camera's.
const SOLID_RING := 2
## The road's collision sits this far above the ground collision, to win overlaps.
const ROAD_LIFT := 0.03
## The drawn road rides this far above its collision, clear of the ground mesh.
const ROAD_DRAW := 0.02

const TREE_CELL := 8.0
const TREE_TILE := 64.0
const TREE_FULL := 130.0
const TREE_RANGE := 450.0
const GRASS_CELL := 0.54
const GRASS_TILE := 16.0
const GRASS_RANGE := 48.0
## Nothing grows this close to a pinned position.
const CLEARING := 7.0
## Stream water: metres over the carved bed, chunk size, and how far it is drawn.
const WATER_DEPTH := 0.22
const WATER_CHUNK := 1000.0
const WATER_RANGE := 3500.0

var _raw := PackedByteArray()
var _nx := 0
var _nz := 0
var _cell := 4.0
var _step := 0.02
var _base := 300.0
var _origin := Vector2.ZERO
var _feat := PackedByteArray()  # RGB per grid vertex: road, stream
var _feat_tex: Texture2D
var _water_built := false
var _roads: RoadNetwork
var _road_mats := {}

var _material: ShaderMaterial
var _ground := {}  # Vector3i(i, j, size) -> MeshInstance3D
var _ground_at := Vector2.INF
var _task := -1
var _wanted: Array[Vector3i] = []
var _built := {}  # filled by the workers: key -> mesh arrays
var _built_lock := Mutex.new()

var _solid := {}  # Vector2i -> Node3D
var _pins: Array[Vector3] = []
var _trees := {}  # Vector2i -> Node3D
var _grass := {}  # Vector2i -> Node3D
var _tree_kinds: Array = []  # [full mesh, distant mesh]
var _plants
var rain := 0.0
var _detail := 2
var _streamed_at := Vector2.INF
var _reach := GRASS_RANGE
var _noise := FastNoiseLite.new()
const OFFICE := Vector3(-202.46,374.24,-2238.4)
const YARD := Rect2(-206.5,-2242.0,8.0,7.0)

func _ready() -> void:
	load_data()
	var mid := _origin + Vector2(_nx - 1, _nz - 1) * _cell * 0.5
	if Engine.is_editor_hint():
		_show_ground(Vector2(mid.x, mid.y), 0.0)
		_build_water()
		set_process(false)
		set_physics_process(false)

func _exit_tree() -> void:
	_finish_task()

## Reads the height grid. Safe to call again.
func load_data() -> void:
	if not _raw.is_empty():
		return
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_nx = int(meta.nx)
	_nz = int(meta.nz)
	_cell = float(meta.spacing)
	_step = float(meta.step)
	_base = float(meta.base_elevation)
	_origin = Vector2(meta.x0, meta.z0)
	_raw = FileAccess.get_file_as_bytes(HEIGHTS).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	assert(_raw.size() == _nx * _nz * 2, "Woodlands height grid does not match its description")
	_feat_tex = load(FEATURE_MASK)
	var mask := _feat_tex.get_image()
	if mask.is_compressed():
		mask.decompress()
	mask.convert(Image.FORMAT_RGB8)
	_feat = mask.get_data().slice(0, _nx * _nz * 3)
	assert(_feat.size() == _nx * _nz * 3, "Woodlands road mask does not match the height grid")

## The ground's extent on the x/z plane.
func extent() -> Rect2:
	load_data()
	return Rect2(_origin, Vector2(_nx - 1, _nz - 1) * _cell)

func _sample(i: int, j: int) -> float:
	return _raw.decode_u16((clampi(j, 0, _nz - 1) * _nx + clampi(i, 0, _nx - 1)) * 2) * _step

## Ground height, following the same triangles as the nearest meshes and collision.
func height_at(x: float, z: float) -> float:
	load_data()
	var fx := clampf((x - _origin.x) / _cell, 0.0, _nx - 1.001)
	var fz := clampf((z - _origin.y) / _cell, 0.0, _nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	if u + v <= 1.0:
		var a := _sample(i, j)
		return a + (_sample(i + 1, j) - a) * u + (_sample(i, j + 1) - a) * v
	var d := _sample(i + 1, j + 1)
	return d + (_sample(i, j + 1) - d) * (1.0 - u) + (_sample(i + 1, j) - d) * (1.0 - v)

## Road (x) and stream (y) cover at a point, 0 to 1; 0.5 is the edge.
func feature_at(x: float, z: float) -> Vector2:
	load_data()
	var i := roundi((x - _origin.x) / _cell)
	var j := roundi((z - _origin.y) / _cell)
	if i < 0 or j < 0 or i >= _nx or j >= _nz:
		return Vector2.ZERO
	var at := (j * _nx + i) * 3
	return Vector2(_feat[at], _feat[at + 1]) / 255.0

## Rise over run, measured across a few cells.
func slope_at(x: float, z: float) -> float:
	var r := _cell * 2.0
	return Vector2(height_at(x + r, z) - height_at(x - r, z), height_at(x, z + r) - height_at(x, z - r)).length() / (r * 2.0)

## 0 on open meadow (the flat low ground), 1 under forest.
func forest_at(x: float, z: float) -> float:
	return _forest(slope_at(x, z), height_at(x, z))

func _forest(slope: float, y: float) -> float:
	return maxf(smoothstep(0.07, 0.13, slope), smoothstep(600.0, 650.0, y + _base))

## Builds everything around the first position before returning, and keeps solid
## ground under all of them for the life of the node.
func prime(positions: Array[Vector3]) -> void:
	load_data()
	_pins = positions
	_detail = Graphics.level("shadows",3)
	_reach = [27.0,37.0,48.0,58.0][_detail]
	_noise.seed = 407
	_noise.frequency = 0.115
	_noise.fractal_octaves = 3
	_add_walls()
	_build_water()
	var at := positions[0]
	_show_ground(Vector2(at.x, at.z), SPLIT)
	for p in positions:
		_ensure_solid(p, 1, 100)
	_ensure_solid(at, SOLID_RING, 100)
	_stream(_trees, at, TREE_TILE, TREE_RANGE, _make_trees, 1000)
	_stream(_grass, at, GRASS_TILE, _reach, _make_grass, 1000)
	_update_tree_detail(at)

func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# Ridges stand many kilometres off.
	cam.far = maxf(cam.far, 14000.0)
	var at := cam.global_position
	var here := Vector2(at.x,at.z)
	_refresh_ground(here)
	# Avoid scanning hundreds of tile keys when stationary. Drain any pending work first.
	if here.distance_squared_to(_streamed_at) < 1.0:
		return
	_streamed_at = Vector2.INF
	_ensure_solid(at, 1, 100)
	_ensure_solid(at, SOLID_RING, 1)
	var trees_ready := _stream(_trees, at, TREE_TILE, TREE_RANGE, _make_trees, 1)
	var grass_ready := _stream(_grass, at, GRASS_TILE, _reach, _make_grass, 1)
	_update_tree_detail(at)
	if trees_ready and grass_ready and _solid_ready(at):
		_streamed_at = here

func _solid_ready(at: Vector3) -> bool:
	var c := _solid_key(at)
	for z in range(c.y-SOLID_RING,c.y+SOLID_RING+1):
		for x in range(c.x-SOLID_RING,c.x+SOLID_RING+1):
			if x>=0 and z>=0 and x*CELLS<_nx-1 and z*CELLS<_nz-1 and not _solid.has(Vector2i(x,z)):
				return false
	return true

# ------------------------------------------------------------------ ground

func _leaves(at: Vector2, split: float) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var todo: Array[Vector3i] = []
	for j in range(0, _nz - 1, ROOT):
		for i in range(0, _nx - 1, ROOT):
			todo.append(Vector3i(i, j, ROOT))
	while not todo.is_empty():
		var k: Vector3i = todo.pop_back()
		var size := k.z * _cell
		var r := Rect2(_origin + Vector2(k.x, k.y) * _cell, Vector2(size, size))
		var near := at.clamp(r.position, r.end)
		if k.z > CELLS and at.distance_to(near) < size * split:
			var half := k.z / 2
			for dj in 2:
				for di in 2:
					var c := Vector3i(k.x + di * half, k.y + dj * half, half)
					if c.x < _nx - 1 and c.y < _nz - 1:
						todo.append(c)
		else:
			out.append(k)
	return out

func _show_ground(at: Vector2, split: float) -> void:
	_finish_task()
	_ground_at = at
	_wanted = _leaves(at, split)
	_built = {}
	var missing := _wanted.filter(func(k): return not _ground.has(k))
	if not missing.is_empty():
		WorkerThreadPool.wait_for_group_task_completion(
			WorkerThreadPool.add_group_task(func(n: int): _build_tile(missing[n]), missing.size()))
	_swap_ground()

## Rebuilds off the main thread once the camera has moved, and swaps the whole set
## at once, so there is never a hole while tiles change size.
func _refresh_ground(at: Vector2) -> void:
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			_finish_task()
			_swap_ground()
		return
	if at.distance_to(_ground_at) < 24.0:
		return
	_ground_at = at
	_wanted = _leaves(at, SPLIT)
	_built = {}
	var missing := _wanted.filter(func(k): return not _ground.has(k))
	if not missing.is_empty():
		_task = WorkerThreadPool.add_task(_build_missing.bind(missing))

func _finish_task() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

func _build_missing(keys: Array) -> void:
	for k: Vector3i in keys:
		_build_tile(k)

func _build_tile(k: Vector3i) -> void:
	var arrays := _tile_arrays(k)
	_built_lock.lock()
	_built[k] = arrays
	_built_lock.unlock()

func _prepare_material() -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		_material.set_shader_parameter("rain",rain)
		_material.set_shader_parameter("frost",load("res://assets/terrain/cove/frost.png"))
		for family in ["sward","duff","earth","asphalt","gravel"]:
			for suffix in ["","_n","_orm"]:
				var key: String = family + suffix
				var path := "res://assets/terrain/cove/" + key + ".jpg"
				if family in ["asphalt","gravel"]:
					var tail: String = {"":"albedo","_n":"normal","_orm":"orm"}[suffix]
					path = "res://assets/materials/%s/%s_%s.jpg" % [family,family,tail]
				_material.set_shader_parameter(key,load(path))
		_material.set_shader_parameter("features", _feat_tex)
		_material.set_shader_parameter("feature_origin", _origin - Vector2(_cell, _cell) * 0.5)
		_material.set_shader_parameter("feature_size", Vector2(_nx, _nz) * _cell)

func _swap_ground() -> void:
	_prepare_material()
	var next := {}
	for k in _wanted:
		if _ground.has(k):
			next[k] = _ground[k]
			_ground.erase(k)
			continue
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _built[k])
		mesh.surface_set_material(0, _material)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = Vector3(_origin.x + k.x * _cell, 0, _origin.y + k.y * _cell)
		if k.z > CELLS * 2:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		next[k] = mi
	for old: Node in _ground.values():
		old.queue_free()
	_ground = next
	_built = {}

## A tile's grid, plus a skirt hanging from its edges to hide the cracks between
## neighbouring detail levels.
func _tile_arrays(k: Vector3i) -> Array:
	var stride := k.z / CELLS
	var side := CELLS + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	var span := stride * _cell * 2.0
	for z in side:
		for x in side:
			var i := mini(k.x + x * stride, _nx - 1)
			var j := mini(k.y + z * stride, _nz - 1)
			verts.append(Vector3((i - k.x) * _cell, _sample(i, j), (j - k.y) * _cell))
			norms.append(Vector3(_sample(i - stride, j) - _sample(i + stride, j), span,
				_sample(i, j - stride) - _sample(i, j + stride)).normalized())
			var slope := Vector2(_sample(i + 2, j) - _sample(i - 2, j), _sample(i, j + 2) - _sample(i, j - 2)).length() / (_cell * 4.0)
			cols.append(Color(_forest(slope, _sample(i, j)), 0, 0))
	for z in CELLS:
		for x in CELLS:
			var a := z * side + x
			index.append_array([a, a + 1, a + side, a + 1, a + side + 1, a + side])
	var drop := stride * _cell * 1.5
	for edge in [[0, 1], [side - 1, side], [side * side - 1, -1], [side * (side - 1), -side]]:
		var first := verts.size()
		for n in side:
			var from: int = edge[0] + edge[1] * n
			verts.append(verts[from] - Vector3(0, drop, 0))
			norms.append(norms[from])
			cols.append(cols[from])
		for n in CELLS:
			var a: int = edge[0] + edge[1] * n
			var b: int = a + edge[1]
			index.append_array([a, first + n, b, b, first + n, first + n + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = index
	return arrays

# ------------------------------------------------------------------ collision

func _solid_key(p: Vector3) -> Vector2i:
	var size := CELLS * _cell
	return Vector2i(floori((p.x - _origin.x) / size), floori((p.z - _origin.y) / size))

func _ensure_solid(at: Vector3, ring: int, budget: int) -> void:
	var size := CELLS * _cell
	var mid := _solid_key(at)
	for dz in range(-ring, ring + 1):
		for dx in range(-ring, ring + 1):
			var k := mid + Vector2i(dx, dz)
			if budget <= 0 or k.x < 0 or k.y < 0 or k.x * CELLS >= _nx - 1 or k.y * CELLS >= _nz - 1 or _solid.has(k):
				continue
			_solid[k] = _make_solid(k)
			budget -= 1
	if _solid.size() <= 49:
		return
	var keep := {}
	for p in _pins + [at]:
		var c := _solid_key(p)
		for dz in range(-SOLID_RING, SOLID_RING + 1):
			for dx in range(-SOLID_RING, SOLID_RING + 1):
				keep[c + Vector2i(dx, dz)] = true
	for k in _solid.keys():
		if not keep.has(k):
			_solid[k].queue_free()
			_solid.erase(k)

func _make_solid(k: Vector2i) -> Node3D:
	var size := CELLS * _cell
	var root := Node3D.new()
	root.position = Vector3(_origin.x + k.x * size, 0, _origin.y + k.y * size)
	var body := StaticBody3D.new()
	body.set_meta("surface", "grass")
	root.add_child(body)
	# Height samples are one unit apart, so the shape is scaled evenly by the cell size.
	var data := PackedFloat32Array()
	data.resize((CELLS + 1) * (CELLS + 1))
	for z in CELLS + 1:
		for x in CELLS + 1:
			data[z * (CELLS + 1) + x] = _sample(k.x * CELLS + x, k.y * CELLS + z) / _cell
	var shape := HeightMapShape3D.new()
	shape.map_width = CELLS + 1
	shape.map_depth = CELLS + 1
	shape.map_data = data
	var col := CollisionShape3D.new()
	col.shape = shape
	col.scale = Vector3.ONE * _cell
	col.position = Vector3(size * 0.5, 0, size * 0.5)
	body.add_child(col)
	_add_road_solid(root, k)
	var trunks := StaticBody3D.new()
	trunks.set_meta("surface", "wood")
	root.add_child(trunks)
	for tree in _trees_in(Rect2(root.position.x, root.position.z, size, size)):
		var xf: Transform3D = tree[0]
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.22 * xf.basis.get_scale().x
		cyl.height = 5.0
		var trunk := CollisionShape3D.new()
		trunk.shape = cyl
		trunk.position = xf.origin - root.position + Vector3(0, 2.4, 0)
		trunks.add_child(trunk)
	add_child(root)
	return root

## The heightmap carries one surface tag for the whole tile, so the roads get their own
## thin meshes over the graded ground, built from the spline network: collision tagged
## asphalt or gravel, plus the drawn surface.
func _add_road_solid(root: Node3D, k: Vector2i) -> void:
	if _roads == null:
		_roads = RoadNetwork.load_default()
	var size := CELLS * _cell
	var at := Vector2(_origin.x + k.x * size, _origin.y + k.y * size)
	var by_class := _roads.faces_in(Rect2(at, Vector2(size, size)), Vector3(at.x, 0, at.y), ROAD_LIFT)
	for cls: String in by_class:
		var faces: PackedVector3Array = by_class[cls]
		var body := StaticBody3D.new()
		body.name = "Road_" + cls
		body.set_meta("surface", "asphalt" if cls == "main" else "gravel")
		body.add_to_group("terrain_ground")
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		var col := CollisionShape3D.new()
		col.shape = shape
		body.add_child(col)
		root.add_child(body)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = faces
		var uv := PackedVector2Array()
		var normals := PackedVector3Array()
		for i in range(0,faces.size(),6):
			var n := (faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).normalized()
			if n.y < 0:
				n = -n
			for u in [0,0,1,1,0,1]:
				uv.append(Vector2(u,0))
				normals.append(n)
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_NORMAL] = normals
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = Vector3(0, ROAD_DRAW, 0)
		mi.material_override = _road_material(cls)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)

func _road_material(cls: String) -> ShaderMaterial:
	if not _road_mats.has(cls):
		_prepare_material()
		var m: ShaderMaterial = _material.duplicate()
		m.set_shader_parameter("ribbon",1 if cls == "main" else 2)
		_road_mats[cls] = m
	return _road_mats[cls]

func _add_walls() -> void:
	var r := extent()
	var walls := StaticBody3D.new()
	walls.name = "Boundary"
	for side in [[r.position.x, r.get_center().y, 2.0, r.size.y], [r.end.x, r.get_center().y, 2.0, r.size.y],
			[r.get_center().x, r.position.y, r.size.x, 2.0], [r.get_center().x, r.end.y, r.size.x, 2.0]]:
		var box := BoxShape3D.new()
		box.size = Vector3(side[2], 2000.0, side[3])
		var col := CollisionShape3D.new()
		col.shape = box
		col.position = Vector3(side[0], 1000.0, side[1])
		walls.add_child(col)
	add_child(walls)

# ------------------------------------------------------------------ streams

## Water over the carved stream beds: a flat ribbon along each stream, in chunks that
## fade out with distance. No collision; the streams are wading depth.
func _build_water() -> void:
	if _water_built:
		return
	_water_built = true
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FEATURES))
	var chunks := {}  # Vector2i -> [verts, normals, index]
	for line: Dictionary in data.rivers:
		var pts: Array = line.p
		var half: float = line.w + 0.4
		var run: Array[Vector3] = []
		var widths: Array[Vector3] = []  # left offset x, z per point, with the point's y in the run
		for n in pts.size():
			var at := Vector2(pts[n][0], pts[n][1])
			# A road crosses here: the stream passes under it.
			if feature_at(at.x, at.y).x > 0.525:
				_water_strip(chunks, run, half)
				run = []
				continue
			run.append(Vector3(at.x, height_at(at.x, at.y) + WATER_DEPTH, at.y))
		_water_strip(chunks, run, half)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/cove_water.gdshader")
	material.set_shader_parameter("ripples",load("res://assets/terrain/cove/earth_n.jpg"))
	for key: Vector2i in chunks:
		var c: Array = chunks[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = c[0]
		arrays[Mesh.ARRAY_NORMAL] = c[1]
		arrays[Mesh.ARRAY_INDEX] = c[2]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, material)
		var mi := MeshInstance3D.new()
		mi.name = "Stream_%d_%d" % [key.x, key.y]
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = WATER_RANGE
		add_child(mi)

## Adds one stream's run of points, as a strip `half` either side, to its chunk.
func _water_strip(chunks: Dictionary, run: Array[Vector3], half: float) -> void:
	if run.size() < 2:
		return
	var key := Vector2i(floori(run[run.size() / 2].x / WATER_CHUNK), floori(run[run.size() / 2].z / WATER_CHUNK))
	if not chunks.has(key):
		chunks[key] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
	var verts: PackedVector3Array = chunks[key][0]
	var norms: PackedVector3Array = chunks[key][1]
	var index: PackedInt32Array = chunks[key][2]
	var first := verts.size()
	for n in run.size():
		var before := run[maxi(n - 1, 0)]
		var after := run[mini(n + 1, run.size() - 1)]
		var dir := Vector3(after.x - before.x, 0, after.z - before.z).normalized()
		var side := Vector3(-dir.z, 0, dir.x) * half
		# Edges drape over the banks rather than hanging in the air above them.
		for sign in [1.0, -1.0]:
			var e: Vector3 = run[n] + side * sign
			e.y = minf(run[n].y, height_at(e.x, e.z) + 0.1)
			verts.append(e)
		norms.append(Vector3.UP)
		norms.append(Vector3.UP)
	for n in run.size() - 1:
		var a := first + n * 2
		index.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	chunks[key] = [verts, norms, index]

# ------------------------------------------------------------------ vegetation

## Keeps the tiles within `reach` of `at`, making at most `budget` new ones.
func _stream(tiles: Dictionary, at: Vector3, size: float, reach: float, make: Callable, budget: int) -> bool:
	var here := Vector2(at.x, at.z)
	var mid := Vector2i((here / size).floor())
	var n := ceili(reach / size)
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var k := mid + Vector2i(dx, dz)
			if budget <= 0 or tiles.has(k) or here.distance_to((Vector2(k) + Vector2(0.5, 0.5)) * size) > reach:
				continue
			var node: Node3D = make.call(Rect2(Vector2(k) * size, Vector2(size, size)))
			add_child(node)
			tiles[k] = node
			budget -= 1
	for k in tiles.keys():
		if here.distance_to((Vector2(k) + Vector2(0.5, 0.5)) * size) > reach + size:
			tiles[k].queue_free()
			tiles.erase(k)
	return budget > 0

## On a road, or a stream and its banks, where nothing grows: within `margin` metres
## of their edge. The mask holds signed distance over 32 m, 0.5 on the edge.
func _on_feature(x: float, z: float, margin: float) -> bool:
	var level := 0.5 - margin / 32.0
	# The mask is sampled every 4 m, so look around the point too.
	for d in [Vector2.ZERO, Vector2(2.5, 0), Vector2(-2.5, 0), Vector2(0, 2.5), Vector2(0, -2.5)]:
		var f := feature_at(x + d.x, z + d.y)
		if f.x > level or f.y > level:
			return true
	return false

func _cleared(x: float, z: float) -> bool:
	for p in _pins:
		if Vector2(x - p.x, z - p.z).length_squared() < CLEARING * CLEARING:
			return true
	return false

## Random placement that is the same on every visit: one chance per cell of a world grid.
func _scatter(area: Rect2, cell: float, salt: int, each: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	var inside := extent()
	for j in range(floori(area.position.y / cell), floori(area.end.y / cell)):
		for i in range(floori(area.position.x / cell), floori(area.end.x / cell)):
			rng.seed = hash(Vector3i(i, j, salt))
			var x := (i + rng.randf()) * cell
			var z := (j + rng.randf()) * cell
			if inside.has_point(Vector2(x, z)):
				each.call(x, z, rng)

## [transform, species] for each tree standing in `area`.
func _trees_in(area: Rect2) -> Array:
	var out: Array = []
	_scatter(area, TREE_CELL, 7, func(x: float, z: float, rng: RandomNumberGenerator):
		# A few lone trees in the meadows.
		var stand := _noise.get_noise_2d(x*0.26,z*0.26)
		var cover := maxf(forest_at(x,z)*(0.91+stand*0.33),smoothstep(0.19,0.52,stand)*0.42)
		if YARD.has_point(Vector2(x,z)) or rng.randf() > maxf(cover,0.006) or slope_at(x, z) > 1.1 or _cleared(x, z) or _on_feature(x, z, 3.0):
			return
		var pick := rng.randf()
		var species := 0 if pick < 0.45+stand*0.17 else (1 if pick < 0.78 else (2 if pick < 0.95 else 3))
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.1, 2.1))
		out.append([Transform3D(basis, Vector3(x, height_at(x, z) - 0.1, z)), species]))
	return out

func _multi(mesh: Mesh, xforms: Array, offset: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		var xf: Transform3D = xforms[i]
		xf.origin -= offset
		mm.set_instance_transform(i, xf)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	return mmi

func _load_meshes() -> void:
	if not _tree_kinds.is_empty():
		return
	_plants = preload("res://scripts/world/terrain/cove_plants.gd").new(_reach)
	_tree_kinds = _plants.trees

func _make_trees(area: Rect2) -> Node3D:
	_load_meshes()
	var root := Node3D.new()
	var centre := area.get_center()
	root.position = Vector3(centre.x, height_at(centre.x, centre.y), centre.y)
	var by_species: Array = [[], [], [], []]
	for tree in _trees_in(area):
		by_species[tree[1]].append(tree[0])
	for s in by_species.size():
		if by_species[s].is_empty():
			continue
		var mmi := _multi(_tree_kinds[s][1], by_species[s], root.position)
		mmi.set_meta("species", s)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)
	root.set_meta("full", false)
	return root

## Swaps whole tiles between the detailed and distant tree meshes.
func _update_tree_detail(at: Vector3) -> void:
	for tile: Node3D in _trees.values():
		var radius := TREE_FULL*(0.62+_detail*0.15)+(5.0 if tile.get_meta("full") else 0.0)
		var full := Vector2(at.x - tile.position.x, at.z - tile.position.z).length() < radius
		if full == tile.get_meta("full"):
			continue
		tile.set_meta("full", full)
		for mmi: MultiMeshInstance3D in tile.get_children():
			mmi.multimesh.mesh = _tree_kinds[mmi.get_meta("species")][0 if full else 1]
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if full else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _make_grass(area: Rect2) -> Node3D:
	_load_meshes()
	var centre := area.get_center()
	var root := Node3D.new()
	root.position = Vector3(centre.x, height_at(centre.x, centre.y), centre.y)
	var groups := [[],[],[],[],[],[],[]]
	_scatter(area, GRASS_CELL, 11, func(x: float, z: float, rng: RandomNumberGenerator):
		var point := Vector2(x,z)
		var f := feature_at(x,z)
		if f.x > 0.54 or f.y > 0.52 or YARD.has_point(point):
			return
		var patch := _noise.get_noise_2d(x,z)
		if f.y > 0.37:
			patch += 0.11
		var pick := rng.randf()
		if pick > (0.69+patch*0.58)*(0.52+_detail*0.24):
			return
		if f.x > 0.39:
			var road := _roads.nearest(x,z)
			if not road.is_empty() and road.dist < road.half+0.13:
				return
		var slope := slope_at(x,z)
		var y := height_at(x,z)
		var forest := _forest(slope,y)
		var kind := 0
		var size := rng.randf_range(0.57,1.36)
		if slope > 0.88 and pick > 0.085:
			return
		if pick < 0.021 or slope > 0.88:
			kind = 5
			size *= rng.randf_range(0.16,0.9) * (0.52 if forest<0.3 and f.y<0.32 else 1.0)
		elif pick < 0.032 and forest > 0.6 and slope < 0.34:
			kind = 3 if pick < 0.026 else 4
		elif pick < 0.058 and forest > 0.6 and patch > 0 and not _cleared(x,z):
			kind = 6
			size *= 0.24
		elif pick < 0.12 and patch > 0.015 and forest > 0.35:
			kind = 2
		elif pick < 0.18 and (forest > 0.4 or f.y > 0.32) and patch > -0.18:
			kind = 1
		elif slope > 0.77 or pick > 0.66+patch*0.55-forest*0.24:
			return
		if kind in [2,3,4,6] and (f.x > 0.39 or _cleared(x,z)):
			return
		var basis := Basis(Vector3.UP,rng.randf()*TAU)
		if kind == 4:
			var axis := basis.x
			axis.y = (height_at(x+axis.x,z+axis.z)-height_at(x-axis.x,z-axis.z))*0.5
			basis = Basis(axis.normalized(),basis.z.cross(axis).normalized(),basis.z)
		var height := size
		if kind == 0:
			height *= clampf(0.87+patch-forest*0.23,0.36,1.4)
		basis = basis.scaled(Vector3(size,height,size))
		groups[kind].append(Transform3D(basis,Vector3(x,y-0.025,z))))
	for kind in groups.size():
		if groups[kind].is_empty():
			continue
		var mesh: Mesh = _plants.ground[kind]
		var mmi := _multi(mesh,groups[kind],root.position)
		if kind in [0,1,5] or _detail < 2:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = _reach+GRASS_TILE
		root.add_child(mmi)
	return root
