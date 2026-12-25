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
# The full DEM continues beyond the play boundary, including the distant ridges.
const PLAY := Rect2(-4436, -3172, 9884, 5980)
var _tilled := Vector2(100000.,100000.)
var _parked := Vector2(100000.,100000.)
var _wear := {} # sample index -> signed distance to crushed stone, encoded for vertices

## Cells along a tile's edge, for ground meshes and collision alike.
const CELLS := 32
## Largest ground tile, in samples; halved down to CELLS.
const ROOT := 512
## A tile splits while the camera is within this many of its own widths.
const SPLIT := 1.2
## Collision tiles kept each side of the camera's.
const SOLID_RING := 2
## Shared render and collision clearance. Pavement wins over gravel at junctions.
const ROAD_LIFT := 0.004
const PAVED_LIFT := 0.007

const TREE_CELL := 6.85
const TREE_TILE := 64.0
## Tile of full-detail trees, smaller so that few are drawn for nothing.
const FULL_TILE := 48.0
const TREE_FULL := 93.0
const TREE_RANGE := 470.0
const AERIAL_TILE := 256.0
const AERIAL_RANGE := 1380.0
const AERIAL_CANOPY := preload("res://scripts/world/terrain/cove_aerial_canopy.gd")
const GRASS_CELL := 0.54
const GRASS_TILE := 16.0
const GRASS_RANGE := 48.0
const FAR_GRASS_TILE := GRASS_TILE * 2.0
const FAR_GRASS_SCALE := 2.25
## Tiles are built this much before anything in them can show, by at most MAX_JOBS
## workers per layer.
const PREFETCH := 6.0
const MAX_JOBS := 4
## No plant or tree is scaled up by more than this.
const MAX_SCALE := 2.1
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
# Vegetation by layer: "tiles" holds Vector2i -> Node3D, "jobs" the tiles being scattered
# on worker threads, Vector2i -> [task, result].
var _trees := {"tiles": {}, "jobs": {}}
var _full_trees := {"tiles": {}, "jobs": {}}
var _aerial_trees := {"tiles": {}, "jobs": {}}
var _aerial_meshes: Array[Mesh] = []
var _aerial_active := false
var _grass := {"tiles": {}, "jobs": {}}
var _far_grass := {"tiles": {}, "jobs": {}}
var _far_tuft: Mesh
var _tree_kinds: Array = []  # [full mesh, distant mesh]
var _plants
const CANOPY := preload("res://scripts/world/terrain/cove_canopy.gd")
const RECOVERY := preload("res://scripts/world/terrain/cove_recovery.gd")
const WOODLOT := preload("res://scripts/world/terrain/cove_woodlot.gd")
signal rain_changed(rate: float)
var rain := 0.0
var wet_materials: Array[ShaderMaterial] = []
var _detail := 2
var _streamed_at := Vector2.INF
var _reach := GRASS_RANGE
var _noise := FastNoiseLite.new()
const OFFICE := Vector3(-202.46,374.24,-2238.4)
const YARD := Rect2(-206.5,-2242.0,8.0,7.0)

# Index reservations by tile so distant vegetation never scans the whole map.
var _plots := {}
var _regrowth := {}
var _planted_trees: Array = []
var _planting_bounds := Rect2()

## Trees retained in a graded plot must use the same stream and collision
## source as the wild stand. Register before prime and after grading.
func plant_tree(point: Vector2, species: int, scale_factor: float, angle: float) -> void:
	var axes := Basis(Vector3.UP,angle).scaled(Vector3.ONE*scale_factor)
	var at := Vector3(point.x,height_at(point.x,point.y)-0.1,point.y)
	if _planted_trees.is_empty():
		_planting_bounds.position = point
	_planting_bounds = _planting_bounds.expand(point)
	_planted_trees.append([Transform3D(axes,at),species])

func add_regrowth(point: Vector2, kind: int, scale_factor: float, angle: float) -> void:
	var axes := Basis(Vector3.UP,angle).scaled(Vector3.ONE*scale_factor)
	if kind == 5:
		axes = axes.scaled(Vector3.ONE*.24)
	var base := Vector3(point.x,height_at(point.x,point.y)-0.04,point.y)
	var tile := Vector2i((point/GRASS_TILE).floor())
	if not _regrowth.has(tile):
		_regrowth[tile] = []
	_regrowth[tile].append([point,kind,Transform3D(axes,base)])

func reserve_plot(rect: Rect2, trees_only := false) -> void:
	var start := Vector2i((rect.position / 64).floor())
	var end := Vector2i((rect.end / 64).floor())
	for i in range(start.x,end.x+1):
		for j in range(start.y,end.y+1):
			var cell := Vector2i(i,j)
			if not _plots.has(cell):
				_plots[cell] = [[],[]]
			_plots[cell][0].append(rect)
			if not trees_only:
				_plots[cell][1].append(rect)

func plot_at(point: Vector2, grass := false) -> bool:
	var cell := Vector2i((point / 64).floor())
	if _plots.has(cell):
		for rect: Rect2 in _plots[cell][int(grass)]:
			if rect.has_point(point):
				return true
	return false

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
	for layer in [_trees, _full_trees, _grass, _far_grass, _aerial_trees]:
		_finish_jobs(layer)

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

## Stone and plants at fixed sites use the same private meshes as the stream.
func local_plant(key: String) -> Mesh:
	_load_meshes()
	return _plants.meshes[key]

## The walkable part of the survey.
func extent() -> Rect2:
	return PLAY

func survey_extent() -> Rect2:
	load_data()
	return Rect2(_origin, Vector2(_nx - 1, _nz - 1) * _cell)

## Before prime(), reshape only dry ground. One height source for near and far
## ground, plants, water queries and Jolt. Never change the survey file on disk.
func grade_plot(rect: Rect2, level: float, blend: float) -> void:
	var lo := Vector2i(((rect.position - _origin - Vector2.ONE * blend) / _cell).floor())
	var hi := Vector2i(((rect.end - _origin + Vector2.ONE * blend) / _cell).ceil())
	for j in range(lo.y, hi.y+1):
		for i in range(lo.x, hi.x+1):
			var p := _origin + Vector2(i,j)*_cell
			var dist := p.distance_to(p.clamp(rect.position,rect.end))
			var f := feature_at(p.x,p.y)
			if dist >= blend or maxf(f.x,f.y) > 0.28:
				continue
			var h := lerpf(level,_sample(i,j),smoothstep(0,blend,dist))
			_raw.encode_u16((j*_nx+i)*2,roundi(h/_step))

## Pre-sampled street subgrade, aligned to the four-metre survey grid.
func grade_streets(cuts: PackedVector3Array) -> void:
	for p in cuts:
		var cell := Vector2i((Vector2(p.x,p.z)-_origin)/_cell)
		_raw.encode_u16((cell.y*_nx+cell.x)*2,roundi(p.y/_step))

# The tractor is parked parallel to the farm drive (world X).
func mark_tractor(at: Vector3) -> void:
	_parked = Vector2(at.x,at.z)
	_sync_farm()

func mark_garden(at: Vector3) -> void:
	_tilled = Vector2(at.x,at.z)
	_sync_farm()

func _sync_farm() -> void:
	if _material:
		_material.set_shader_parameter("parked",_parked)
		_material.set_shader_parameter("tilled",_tilled)
	for lane: ShaderMaterial in _road_mats.values():
		lane.set_shader_parameter("parked",_parked)
		lane.set_shader_parameter("tilled",_tilled)

func wear_lane(a: Vector2, b: Vector2, half: float) -> void:
	var edge := Rect2(a,Vector2.ZERO).expand(b).grow(half+7)
	var lo := Vector2i(((edge.position-_origin)/_cell).floor())
	var hi := Vector2i(((edge.end-_origin)/_cell).ceil())
	for j in range(lo.y,hi.y+1):
		for i in range(lo.x,hi.x+1):
			var p := _origin+Vector2(i,j)*_cell
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))-half
			var k := j*_nx+i
			if d < 6 and feature_at(p.x,p.y).y < 0.34:
				_wear[k] = maxf(_wear.get(k,0.0),clampf(0.5-d/12.0,0,1))
	var count := ceili(a.distance_to(b)/2)
	for step in count+1:
		var p := a.lerp(b,float(step)/count)
		reserve_plot(Rect2(p,Vector2.ZERO).grow(half+2.1),true)
		reserve_plot(Rect2(p,Vector2.ZERO).grow(half+0.12))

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
	if _roads == null:
		_roads = RoadNetwork.load_default()
		_cut_drains(positions)
	_pins = positions
	_detail = Graphics.level("vegetation",3)
	_reach = _foliage_reach()
	Game.settings_changed.connect(_update_foliage_distance)
	_noise.seed = 407
	_noise.frequency = 0.115
	_noise.fractal_octaves = 3
	_add_walls()
	_build_water()
	var at := positions[0]
	_show_ground(Vector2(at.x, at.z), SPLIT)
	_outer_slopes()
	for p in positions:
		_ensure_solid(p, 1, 100)
	_ensure_solid(at, SOLID_RING, 100)
	_stream_plants(at, true)

# Shallow swales on the uphill side of rural cuts. Use the graded DEM before
# building either the collision or render tiles. Never disturb a lane or plot.
func _cut_drains(pins: Array[Vector3]) -> void:
	var depths := {}
	for road: Dictionary in _roads.roads:
		var line: PackedVector3Array = road.pts
		for n in range(1,line.size()-1):
			var center := Vector2(line[n].x,line[n].z)
			var axis := line[n+1]-line[n-1]
			var side := Vector2(-axis.z,axis.x).normalized()
			for sign_side in [-1.,1.]:
				var q: Vector2 = center + side*sign_side*(road.w*.5+5.6)
				var grid := Vector2i(((q-_origin)/_cell).round())
				var key := grid.y*_nx+grid.x
				var p := _origin+Vector2(grid)*_cell
				if not PLAY.has_point(p) or _wear.has(key) or plot_at(p) or YARD.grow(12).has_point(p):
					continue
				var mask := feature_at(p.x,p.y)
				var offset := (.5-mask.x)*32.
				if offset<3.8 or offset>8.2 or mask.y>.13 or _sample(grid.x,grid.y)<line[n].y+.12:
					continue
				var keep := false
				for pin: Vector3 in pins:
					if p.distance_squared_to(Vector2(pin.x,pin.z))<400.:
						keep = true
						break
				if not keep:
					depths[key] = roundi((.21-.061*absf(offset-5.7))/_step)
	for key: int in depths:
		_raw.encode_u16(key*2,maxi(0,_raw.decode_u16(key*2)-depths[key]))

func _foliage_reach() -> float:
	# Density and tree detail stay fixed for this deployment.
	var percent := clampf(float(Graphics.setting("foliage_distance")), 50.0, 150.0)
	return [27.0, 37.0, GRASS_RANGE, 58.0][_detail] * percent / 100.0

func _update_foliage_distance() -> void:
	var reach := _foliage_reach()
	if reach == _reach:
		return
	_plants.set_ground_reach(reach)
	_set_far_grass_fade(reach)
	_shift_ranges(_grass, reach - _reach)
	_shift_ranges(_far_grass, (reach - _reach) * FAR_GRASS_SCALE)
	_reach = reach
	_streamed_at = Vector2.INF

func _set_far_grass_fade(reach: float) -> void:
	var brush := _plants.meshes.edge_brush.surface_get_material(0) as ShaderMaterial
	brush.set_shader_parameter("fade_far",Vector2(2.8,4.3)*reach)
	var mat := _far_tuft.surface_get_material(0) as ShaderMaterial
	mat.set_shader_parameter("fade_near", Vector2(0.5, 0.85) * reach)
	mat.set_shader_parameter("fade_far", Vector2(1.45, FAR_GRASS_SCALE) * reach)

func _shift_ranges(layer: Dictionary, delta: float) -> void:
	# Preserve each batch's bounds padding. Pending jobs use _reach when raised.
	for tile: Node3D in layer.tiles.values():
		for batch: MultiMeshInstance3D in tile.get_children():
			batch.visibility_range_end += delta

func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# Ridges stand many kilometres off.
	cam.far = maxf(cam.far, 14000.0)
	var at := cam.global_position
	var here := Vector2(at.x,at.z)
	var altitude := at.y-height_at(here.x,here.y)
	var aerial := altitude>(100. if _aerial_active else 125.)
	if aerial!=_aerial_active:
		_aerial_active=aerial
		_streamed_at=Vector2.INF
	_refresh_ground(here)
	# Avoid scanning hundreds of tile keys when stationary. Drain any pending work first.
	if here.distance_squared_to(_streamed_at) < 1.0:
		return
	_streamed_at = Vector2.INF
	_ensure_solid(at, 1, 100)
	_ensure_solid(at, SOLID_RING, 1)
	if _stream_plants(at) and _solid_ready(at):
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

func apply_rain(rate: float) -> void:
	if is_equal_approx(rate,rain):
		return
	rain = rate
	if _material:
		_material.set_shader_parameter("rain",rain)
	for mat: ShaderMaterial in _road_mats.values():
		mat.set_shader_parameter("rain",rain)
	for material in wet_materials:
		material.set_shader_parameter("rain",rate)
	rain_changed.emit(rate)
	if _plants:
		_plants.apply_rain(rate)

# Cut-and-cover structures meet the DEM in the same world-space projection.
func earthwork_material() -> ShaderMaterial:
	_prepare_material()
	return _material

func _prepare_material() -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		_material.set_shader_parameter("cloud_field", ZoneOutdoor._clouds())
		_material.set_shader_parameter("rain",rain)
		_material.set_shader_parameter("frost",load("res://assets/terrain/cove/frost.png"))
		WOODLOT.bind_soil(_material)
		RECOVERY.bind_soil(_material)
		for channel: String in ["diffuse","nor_gl","arm"]:
			_material.set_shader_parameter("road_repair_"+channel,
				load("res://assets/terrain/cove/fidelity/road_damaged_"+channel+".jpg"))
		_material.set_shader_parameter("parked",_parked)
		_material.set_shader_parameter("tilled",_tilled)
		for layer in ["shoulder","litter"]:
			var scan := "asphalt_02" if layer == "shoulder" else "leaf_scattered_gravel"
			var base := "res://assets/terrain/cove/market/" + scan
			_material.set_shader_parameter(layer+"_base",load(base+"_diffuse.jpg"))
			_material.set_shader_parameter(layer+"_normal",load(base+"_nor_gl.jpg"))
			_material.set_shader_parameter(layer+"_arm",load(base+"_arm.jpg"))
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
			cols.append(Color(_forest(slope, _sample(i, j)), _wear.get(j*_nx+i,0.0), 0))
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

## Detailed lots can start work in the outer ring and finish synchronously
## on a direct insertion. Called before querying the tile and plant caches.
signal ground_requested(at: Vector3)

func _ensure_solid(at: Vector3, ring: int, budget: int) -> void:
	if ring == 1:
		ground_requested.emit(at)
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
	_add_road_solid(root)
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
func _add_road_solid(root: Node3D) -> void:
	if _roads == null:
		_roads = RoadNetwork.load_default()
	var size := CELLS * _cell
	var at := Vector2(root.position.x, root.position.z)
	var by_class := _roads.faces_in(Rect2(at, Vector2(size, size)), root.position, 0.0)
	for surface: String in by_class:
		var visual_only := surface.ends_with("_visual")
		var span := surface.ends_with("_span")
		var cls := surface.trim_suffix("_visual").trim_suffix("_span")
		var arr := _road_arrays(by_class[surface], at, PAVED_LIFT if cls == "main" else ROAD_LIFT, span)
		var faces: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if faces.is_empty():
			continue
		if not visual_only:
			var body := StaticBody3D.new()
			body.name = "Road_" + cls + ("_span" if span else "")
			body.set_meta("surface", "asphalt" if cls == "main" else "gravel")
			body.add_to_group("terrain_ground")
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(faces)
			var col := CollisionShape3D.new()
			col.shape = shape
			body.add_child(col)
			root.add_child(body)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _road_material(cls)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if span else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)

## The baked spline gives the footprint, but the graded ground is lower and
## can change slope inside a segment. Split at every grid edge and diagonal
## so even the middle of each road triangle follows height_at().
func _road_pieces(tri: PackedVector3Array) -> Array[PackedVector3Array]:
	var pieces: Array[PackedVector3Array] = [tri]
	# The terrain grid has edges at multiples of _cell in x, z and x + z.
	for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3(1, 0, 1)]:
		var a := axis.dot(tri[0])
		var b := axis.dot(tri[1])
		var c := axis.dot(tri[2])
		var start := floori(minf(a, minf(b, c)) / _cell) + 1
		var end := ceili(maxf(a, maxf(b, c)) / _cell)
		for line in range(start, end):
			var plane := Plane(axis.normalized(), line * _cell / axis.length())
			for j in pieces.size():
				var first := Geometry3D.clip_polygon(pieces[j], plane)
				if first.size() < 3:
					continue
				var other := Geometry3D.clip_polygon(pieces[j], -plane)
				if other.size() >= 3:
					pieces[j] = first
					pieces.append(other)
	return pieces

func _road_arrays(strip: PackedVector3Array, at: Vector2, lift: float, span := false) -> Array:
	var faces := PackedVector3Array()
	var uv := PackedVector2Array()
	var normals := PackedVector3Array()
	var size := CELLS * _cell
	const ACROSS := [0, 0, 1, 1, 0, 1]
	for i in range(0, strip.size(), 3):
		# Carry the stripe/shoulder coordinate in y through the vertical cuts.
		var tri := strip.slice(i, i + 3)
		var profile := Plane(tri[0],tri[1],tri[2]) if span else Plane()
		for j in 3:
			tri[j].y = ACROSS[(i + j) % 6]
		for poly in _road_pieces(tri):
			# A grid cut is also a tile cut. Emit each piece in just one tile.
			var center := Vector3.ZERO
			for p in poly:
				center += p
			center /= poly.size()
			if center.x < 0 or center.z < 0 or center.x >= size or center.z >= size:
				continue
			var points := poly.duplicate()
			for j in points.size():
				if span:
					points[j].y = (profile.d-profile.normal.x*poly[j].x-profile.normal.z*poly[j].z)/profile.normal.y-.15+lift
				else:
					points[j].y = height_at(at.x + poly[j].x, at.y + poly[j].z) + lift
			for j in range(2, points.size()):
				var n := (points[j] - points[0]).cross(points[j - 1] - points[0])
				if absf(n.y) < 0.000001:
					continue
				n = n.normalized() * signf(n.y)
				for k in [0, j - 1, j]:
					faces.append(points[k])
					uv.append(Vector2(poly[k].y, 0))
					normals.append(n)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = faces
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_NORMAL] = normals
	return arr

func _road_material(cls: String) -> ShaderMaterial:
	if not _road_mats.has(cls):
		_prepare_material()
		var m: ShaderMaterial = _material.duplicate()
		m.set_shader_parameter("ribbon",1 if cls == "main" else 2)
		_road_mats[cls] = m
	return _road_mats[cls]

## Only the short east and west margins need a continuation. Join at the
## outside sample and drop a skirt to cover transitions from coarser tiles.
## The far folds have no collision and never enter the survey or map chart.
func _outer_slopes() -> void:
	var runs := [-1,0,22,65,130,230,390,590,870,1220]
	for side: int in [-1,1]:
		var edge_x := _origin.x if side<0 else survey_extent().end.x
		for section in range(-4608,4608,768):
			var points := PackedVector3Array()
			var normals := PackedVector3Array()
			var colors := PackedColorArray()
			var indices := PackedInt32Array()
			for row in 97:
				var z := section+row*8.0
				var h := height_at(edge_x,z)
				for n in runs.size():
					var offset: float = maxf(0,runs[n])
					var noise := _noise.get_noise_2d(offset*0.021,z*0.028)
					var rise := offset*(0.28+0.22*noise)+minf(offset,75)*0.17
					var height := h+rise if n!=0 else h-90
					var k := points.size()
					points.append(Vector3(side*offset,height,row*8))
					normals.append(Vector3(-side*0.3,1,noise*0.7).normalized())
					colors.append(Color(0.91+noise*0.09,0,0))
					if row>0 and n>0:
						var prev := k-runs.size()
						indices.append_array([prev-1,prev,k-1,prev,k,k-1])
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = points
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_INDEX] = indices
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var slope := MeshInstance3D.new()
			slope.mesh = mesh
			slope.position = Vector3(edge_x,0,section)
			slope.material_override = _material
			slope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			slope.visibility_range_end = 3400
			add_child(slope)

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
	if _roads == null:
		_roads = RoadNetwork.load_default()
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
			if feature_at(at.x, at.y).x > 0.525 and not is_finite(_roads.span_height(at)):
				_water_strip(chunks, run, half)
				run = []
				continue
			run.append(Vector3(at.x, height_at(at.x, at.y) + WATER_DEPTH, at.y))
		_water_strip(chunks, run, half)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/cove_water.gdshader")
	material.set_shader_parameter("ripples",load("res://assets/terrain/cove/woodlot/current.png"))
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
	if preload("res://scripts/world/terrain/cove_riffles.gd").build_reach(self,run,half):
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

## Where a tile has to be built: far enough out that nothing in it shows yet, whatever
## corner it stands in, with time to spare for the workers.
static func _load_reach(size: float, shown: float) -> float:
	return shown + size * 0.7072 + PREFETCH

## Keeps the tiles of `layer` around `at`. `plan` scatters a tile's instances on a worker
## thread (see _planned); `dress` then sets up each
## node on this one. Plants fade by their own distance, and all of a tile's are still
## hidden when it is built or dropped, so tiles never show as such. With `wait` the
## tiles are all there on return; otherwise returns whether they are.
func _stream(layer: Dictionary, at: Vector3, size: float, shown: float, plan: Callable, dress: Callable, wait := false) -> bool:
	_load_meshes()
	var tiles: Dictionary = layer.tiles
	var jobs: Dictionary = layer.jobs
	var here := Vector2(at.x, at.z)
	var reach := _load_reach(size, shown)
	var mid := Vector2i((here / size).floor())
	var n := ceili(reach / size)
	var missing: Array[Vector2i] = []
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var k := mid + Vector2i(dx, dz)
			if not tiles.has(k) and not jobs.has(k) and here.distance_to((Vector2(k) + Vector2(0.5, 0.5)) * size) <= reach:
				missing.append(k)
	# Nearest first, which matters after a jump such as a respawn.
	missing.sort_custom(func(a, b): return (a - mid).length_squared() < (b - mid).length_squared())
	for k in missing:
		if jobs.size() >= MAX_JOBS and not wait:
			break
		var out := []
		var area := Rect2(Vector2(k) * size, Vector2(size, size))
		jobs[k] = [WorkerThreadPool.add_task(func(): out.append(plan.call(area))), out]
	var ready := missing.all(func(k): return jobs.has(k))
	var budget := 2
	for k: Vector2i in jobs.keys():
		if not wait and (budget <= 0 or not WorkerThreadPool.is_task_completed(jobs[k][0])):
			continue
		WorkerThreadPool.wait_for_task_completion(jobs[k][0])
		tiles[k] = _raise(Rect2(Vector2(k) * size, Vector2(size, size)), jobs[k][1][0], dress, shown)
		jobs.erase(k)
		budget -= 1
	for k in tiles.keys():
		if here.distance_to((Vector2(k) + Vector2(0.5, 0.5)) * size) > reach + size * 0.5:
			tiles[k].queue_free()
			tiles.erase(k)
	return ready and jobs.is_empty()

func _finish_jobs(layer: Dictionary) -> void:
	for job: Array in layer.jobs.values():
		WorkerThreadPool.wait_for_task_completion(job[0])
	layer.jobs.clear()

## A tile's node from its planned groups. Until something in a group can show, the engine
## skips it: its range is measured to the middle of the group, so it reaches `shown`
## past the farthest plant.
func _raise(area: Rect2, groups: Array, dress: Callable, shown: float) -> Node3D:
	var root := Node3D.new()
	root.position = _middle(area)
	for group: Array in groups:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.instance_count = group[1].size() / 12
		mm.buffer = group[1]
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		dress.call(mmi, group[0])
		var box := mm.mesh.get_aabb()
		var size := maxf(box.position.length(), box.end.length()) * MAX_SCALE
		mmi.visibility_range_end = minf(shown,float(mmi.get_meta("local_reach",shown))) + group[2] + size
		root.add_child(mmi)
	add_child(root)
	return root

func _middle(area: Rect2) -> Vector3:
	var centre := area.get_center()
	return Vector3(centre.x, height_at(centre.x, centre.y), centre.y)

## Transforms as a MultiMesh buffer holds them, relative to `offset`.
static func _pack(xforms: Array, offset: Vector3) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(xforms.size() * 12)
	var i := 0
	for xf: Transform3D in xforms:
		var b := xf.basis
		var o := xf.origin - offset
		for row in 3:
			out[i] = b.x[row]
			out[i + 1] = b.y[row]
			out[i + 2] = b.z[row]
			out[i + 3] = o[row]
			i += 4
	return out

## [index, buffer, half the group's extent] for every group that has anything in it.
func _planned(groups: Array, area: Rect2) -> Array:
	var offset := _middle(area)
	var out := []
	for i in groups.size():
		if not groups[i].is_empty():
			var spots := AABB(groups[i][0].origin, Vector3.ZERO)
			for xf: Transform3D in groups[i]:
				spots = spots.expand(xf.origin)
			out.append([i, _pack(groups[i], offset), spots.size.length() * 0.5])
	return out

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
func _scatter(area: Rect2, cell: float, salt: int, each: Callable, stride := 1) -> void:
	var rng := RandomNumberGenerator.new()
	var inside := survey_extent()
	for j in range(floori(area.position.y / cell), floori(area.end.y / cell)):
		var first := floori(area.position.x / cell)
		# Anchor the sparse LOD to the same world cells across tile boundaries.
		if stride > 1:
			first += posmod(hash(j) - first, stride)
		for i in range(first, floori(area.end.x / cell), stride):
			rng.seed = hash(Vector3i(i, j, salt))
			var x := (i + rng.randf()) * cell
			var z := (j + rng.randf()) * cell
			if inside.has_point(Vector2(x, z)):
				each.call(x, z, rng)

## [transform, species] for each tree standing in `area`.
func _trees_in(area: Rect2) -> Array:
	var out: Array = []
	if area.intersects(_planting_bounds,true):
		for tree in _planted_trees:
			var at: Vector3 = tree[0].origin
			if area.has_point(Vector2(at.x,at.z)):
				out.append(tree)
	_scatter(area, TREE_CELL, 7, func(x: float, z: float, rng: RandomNumberGenerator):
		# A few lone trees in the meadows.
		var stand := _noise.get_noise_2d(x*0.26,z*0.26)
		var f := feature_at(x,z)
		var forest := forest_at(x,z)
		var wet := smoothstep(0.07,0.32,f.y)
		var edge := smoothstep(0.1,0.49,stand+_noise.get_noise_2d(x*0.076,z*0.076)*0.67)
		var cover := maxf(forest*(.87+stand*.42),maxf(edge*.68,wet*(.74+stand*.48)))
		if YARD.has_point(Vector2(x,z)) or rng.randf() > maxf(cover,0.006) or slope_at(x, z) > 1.1 or _cleared(x, z) or _on_feature(x, z, 3.0):
			return
		var pick := rng.randf()
		var species := 0 if pick < .42+stand*.25 else (1 if pick < .73 else 2)
		if pick < .59*(1.-forest)+wet*.46+stand*.18:
			species = 4
		var size := rng.randf_range(.95,2.06)
		# A local opening recruits younger trees on the edge of the stand.
		# Keep a single transform for near/far meshes and collision.
		if rng.randf()<.19 and wet+edge+forest>.58:
			size *= rng.randf_range(.44,.72)
		var spread := size*rng.randf_range(.75,1.18)
		var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(spread,size,spread*rng.randf_range(.84,1.19)))
		if not plot_at(Vector2(x,z)):
			out.append([Transform3D(basis, Vector3(x, height_at(x, z) - 0.1, z)), species]))
	return out

func _load_meshes() -> void:
	if not _tree_kinds.is_empty():
		return
	_detail = Graphics.level("vegetation",3)
	_reach = _foliage_reach()
	_plants = WOODLOT.new(_reach)
	RECOVERY.install(_plants,_reach)
	_plants.meshes["windfall"] = preload("res://scripts/world/puas/city_history.gd").prop("broken_branches_and_twigs")
	CANOPY.install(_plants,_tree_swap(),TREE_RANGE)
	_tree_kinds = _plants.trees
	_far_tuft = _plants.meshes.pasture_far
	_plants.apply_rain(rain)
	_set_far_grass_fade(_reach)

## Full trees are gone past this distance, leaving the distant ones.
func _tree_swap() -> float:
	return TREE_FULL * (0.62 + _detail * 0.15)

func _plan_trees(area: Rect2, coppice := false) -> Array:
	var by_species: Array = []
	for i in CANOPY.SPECIES.size():
		by_species.append([])
	var trees := _trees_in(area)
	for tree in trees:
		var species: int = tree[1]
		var base: Vector3 = tree[0].origin
		var point := Vector2(base.x,base.z)
		# Open-grown hardwoods share the field edge with old maples.
		if species==4 and hash(point)%100<46:
			species = 3
		by_species[species].append(tree[0])
	if coppice:
		by_species.append([])
		RECOVERY.edge_brush(self,area,by_species,CANOPY.SPECIES.size(),trees)
	return _planned(by_species, area)

func _dress_far_tree(mmi: MultiMeshInstance3D, species: int) -> void:
	if species==CANOPY.SPECIES.size():
		mmi.multimesh.mesh = _plants.meshes.edge_brush
		mmi.set_meta("local_reach",58.*1.5*4.3)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	mmi.multimesh.mesh = _tree_kinds[species][1]
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _dress_full_tree(mmi: MultiMeshInstance3D, species: int) -> void:
	mmi.multimesh.mesh = _tree_kinds[species][0]
	mmi.lod_bias = 1.42 if _detail>=2 else 1.02

## Brings every kind of vegetation around `at` up to date; true once it all is.
func _stream_plants(at: Vector3, wait := false) -> bool:
	var ready := _stream(_grass, at, GRASS_TILE, _reach, _plan_grass, _dress_grass, wait)
	ready = _stream(_far_grass, at, FAR_GRASS_TILE, _reach * FAR_GRASS_SCALE,
		_plan_grass.bind(true), _dress_far_grass, wait) and ready
	ready = _stream(_full_trees, at, FULL_TILE, _tree_swap(), _plan_trees, _dress_full_tree, wait) and ready
	ready = _stream(_trees, at, TREE_TILE, TREE_RANGE, _plan_trees.bind(true), _dress_far_tree, wait) and ready
	if _aerial_active:
		ready = _stream(_aerial_trees,at,AERIAL_TILE,AERIAL_RANGE,_plan_trees,_dress_aerial_tree,wait) and ready
	else:
		# Do not keep the high-altitude groups resident during ground travel.
		for root: Node3D in _aerial_trees.tiles.values():
			root.queue_free()
		_aerial_trees.tiles.clear()
		for key: Vector2i in _aerial_trees.jobs.keys():
			var job: Array = _aerial_trees.jobs[key]
			if WorkerThreadPool.is_task_completed(job[0]):
				WorkerThreadPool.wait_for_task_completion(job[0])
				_aerial_trees.jobs.erase(key)
		ready = _aerial_trees.jobs.is_empty() and ready
	return ready


func _dress_aerial_tree(mmi: MultiMeshInstance3D, species: int) -> void:
	if _aerial_meshes.is_empty():
		for id: String in CANOPY.SPECIES:
			_aerial_meshes.append(AERIAL_CANOPY.mesh_for(id))
	mmi.multimesh.mesh = _aerial_meshes[species]
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _plan_grass(area: Rect2, distant := false) -> Array:
	var groups := []
	for i in RECOVERY.TWIGS+1:
		groups.append([])
	if not distant:
		# Authored regrowth codes survive changes to the mesh table.
		const SLOTS := [RECOVERY.FIRST,0,RECOVERY.BRUSH,6,7,RECOVERY.SCREE,RECOVERY.BRUSH]
		for plant in _regrowth.get(Vector2i(area.position/GRASS_TILE),[]):
			if not plot_at(plant[0],true):
				groups[SLOTS[plant[1]]].append(plant[2])
	_scatter(area, GRASS_CELL, 11, func(x: float, z: float, rng: RandomNumberGenerator):
		var point := Vector2(x,z)
		var f := feature_at(x,z)
		if f.x > 0.54 or f.y > 0.515 or YARD.has_point(point) or plot_at(point,true):
			return
		RECOVERY.plant(self,groups,point,f,rng,distant), 3 if distant else 1)
	return _planned(groups, area)

func _dress_far_grass(mmi: MultiMeshInstance3D, kind: int) -> void:
	if kind==RECOVERY.BRUSH:
		mmi.multimesh.mesh = _plants.meshes.edge_brush
		return
	assert(kind==RECOVERY.FAR)
	mmi.multimesh.mesh = _far_tuft
	mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _dress_grass(mmi: MultiMeshInstance3D, kind: int) -> void:
	if kind==RECOVERY.TWIGS:
		mmi.multimesh.mesh = _plants.meshes.windfall
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	if kind==RECOVERY.BRUSH:
		mmi.multimesh.mesh = _plants.meshes.edge_brush
		return
	# Only wind-driven meadow blades and blooms. Keep rock, brush and canopy.
	if kind>=RECOVERY.FIRST and kind<=RECOVERY.FLOWER:
		mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mmi.multimesh.mesh = _plants.ground[kind]
	if kind>=RECOVERY.FIRST and kind<RECOVERY.FLOWER:
		RECOVERY.dress_close(mmi,_plants,kind,GRASS_TILE)
	mmi.lod_bias = .96
	if (kind>=3 and kind not in [6,7]) or _detail<2:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
