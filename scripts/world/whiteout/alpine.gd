extends Node3D
## Permanent stands and talus. Generate collision and render instances from one
## deterministic placement, independent of the raid seed and quality settings.
const Plants := preload("res://scripts/world/terrain/cove_plants.gd")
const Fir := preload("res://shaders/whiteout_fir.gdshader")
const Rock := preload("res://shaders/whiteout_outcrop.gdshader")
const TILE := 80
const FULL := 116.0
const FAR := 630.0

var _rock_meshes: Array[Mesh]
var _scree: Mesh
var _krummholz: Mesh
var _trees: Array
var _ground
var _clear: Array[Vector2] = []
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var instances := 0

func build(terrain, insertions: Array) -> void:
	_ground = terrain
	_noise.seed = 302
	_noise.frequency = 0.018
	_noise.fractal_octaves = 3
	for ins in insertions:
		_clear.append(Vector2(ins.pos.x,ins.pos.z))
	for e in terrain.plan.exits.values():
		_clear.append(Vector2(e[0],e[1]))
	if DisplayServer.get_name() != "headless":
		_meshes()
	for v in 15:
		for u in 15:
			_tile(Vector2(u*TILE-600,v*TILE-600),v*15+u)
	_rock_meshes.clear()
	_trees.clear()

func _meshes() -> void:
	var lib := Plants.new(38.0,FULL,FAR)
	_trees = lib.trees
	var rime := {}
	for pair in _trees:
		for lod in 2:
			var mesh: Mesh = pair[lod]
			for i in mesh.get_surface_count():
				var material := mesh.surface_get_material(i) as ShaderMaterial
				if material == null or material.shader != Plants.LEAF:
					continue
				if not rime.has(material):
					var winter := ShaderMaterial.new()
					winter.shader = Fir
					for key in ["leaves","fade_near","fade_far"]:
						winter.set_shader_parameter(key,material.get_shader_parameter(key))
					winter.set_shader_parameter("far_tree",float(lod))
					_ground.frost_surface(winter)
					rime[material] = winter
				mesh.surface_set_material(i,rime[material])
	# The lower skirt of a wind-pruned fir, half buried in a drift.
	# Borrow only the local shrub mesh. The shared cove kit remains intact.
	_krummholz = lib.ground[2]
	var tips := ShaderMaterial.new()
	tips.shader = Fir
	tips.set_shader_parameter("leaves",preload("res://assets/terrain/cove/bough.png"))
	tips.set_shader_parameter("fade_grow",1.)
	tips.set_shader_parameter("fade_far",Vector2(44.,82.))
	_ground.frost_surface(tips)
	_krummholz.surface_set_material(0,tips)
	var stone := ShaderMaterial.new()
	stone.shader = Rock
	_ground.frost_surface(stone)
	stone.set_shader_parameter("stone",load("res://assets/materials/gravel/gravel_albedo.jpg"))
	stone.set_shader_parameter("grain",load("res://assets/materials/gravel/gravel_normal.jpg"))
	for i in 4:
		_rock_meshes.append(_outcrop(stone,i))

	_scree = _outcrop(stone,5,true)

func _outcrop(stone: Material, seed_id: int, fragment := false) -> Mesh:
	_rng.seed = 1577+seed_id*41
	var rock := SphereMesh.new()
	rock.radial_segments = 7 if fragment else 26
	rock.rings = 3 if fragment else 16
	var arrays := rock.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var planes: Array[Vector3] = []
	for j in 11:
		var dir := Vector3(_rng.randf_range(-1,1),_rng.randf_range(-.7,.7),_rng.randf_range(-1,1))
		planes.append(dir.normalized()*_rng.randf_range(1.02,1.64))
	for i in points.size():
		var p := points[i].normalized()
		var cut := .95
		for axis in planes:
			cut = maxf(cut,p.dot(axis))
		p /= cut
		var bed := p.y*1.3-.24*p.x+.12*p.z
		p.y = minf(p.y,0.63+.16*p.z+.05*p.x)
		p.x += .085*cos(bed*8)+.24*p.y
		p.z *= 1.0+.08*sin(p.x*8+bed*4)
		if not fragment:
			# Split the exposed lip along the same inclined beds.
			var lip := sin(11.*bed+2.*sin(p.z*5.))
			var split := absf(sin(7.*p.x+3.*p.z+bed))
			p *= 1.+.036*lip-.07*exp(-split*13.)
		points[i] = p
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(stone)
	for k in faces:
		st.add_vertex(points[k])
	st.index()
	st.generate_normals()
	if fragment:
		return st.commit()
	# Decimate the original latitude grid at distance. Keep the actual cut
	# positions and their normals so the snow boundary survives the switch.
	# SurfaceTool merges pole and seam vertices when indexing.
	var surface := st.commit_to_arrays()
	var indices: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
	var grid := PackedInt32Array()
	grid.resize(points.size())
	for i in faces.size():
		grid[faces[i]] = indices[i]
	var stride := rock.radial_segments+1
	var reduced := PackedInt32Array()
	for row in range(0,rock.rings+1,2):
		var next := mini(row+2,rock.rings+1)
		for col in range(0,rock.radial_segments,2):
			var end := mini(col+2,rock.radial_segments)
			var a := grid[row*stride+col]
			var b := grid[row*stride+end]
			var c := grid[next*stride+col]
			var d := grid[next*stride+end]
			if row>0:
				reduced.append_array(PackedInt32Array([a,b,c]))
			if next<=rock.rings:
				reduced.append_array(PackedInt32Array([b,d,c]))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface,[],{.20:reduced})
	mesh.surface_set_material(0,stone)
	return mesh

func _tile(corner: Vector2, tile_id: int) -> void:
	var groups := {}
	var wood := StaticBody3D.new()
	var rock := StaticBody3D.new()
	wood.set_meta("surface","wood")
	rock.set_meta("surface","concrete")
	_rng.seed = hash(Vector2i(921,tile_id))
	for i in 225:
		var point := corner + Vector2((i%15)+_rng.randf(),floori(i/15.0)+_rng.randf())*(TILE/15.0)
		if not _free(point):
			continue
		var pos: Vector3 = _ground.ground(point)
		var steep := Vector2(_ground.height_at(point.x+3,point.y)-_ground.height_at(point.x-3,point.y),
			_ground.height_at(point.x,point.y+3)-_ground.height_at(point.x,point.y-3)).length()/6.0
		var band := _noise.get_noise_2dv(point)
		var rim := maxf(absf(point.x),absf(point.y))
		var basis := Basis(Vector3.UP, _rng.randf()*TAU)
		if steep > .56 or (rim>555 and _rng.randf()<.52):
			if _rng.randf() > (.24+band*.4 if rim<555 else .84):
				continue
			var size := _rng.randf_range(1.4,3.8) if rim<555 else _rng.randf_range(3.7,9.5)
			var dims := Vector3(size,size*_rng.randf_range(.68,1.38),size*_rng.randf_range(.68,1.18))
			pos.y -= dims.y*.25
			var turn := basis.rotated(Vector3.RIGHT,_rng.randf_range(-.34,.34))
			var kind := 4+_rng.randi_range(0,3)
			if rim + dims.length()*.8 >= 600.0:
				continue
			_append(groups,kind,Transform3D(turn.scaled_local(dims),pos))
			_solid(rock,Transform3D(turn,pos),dims*Vector3(1.28,1.04,1.22))
		else:
			var canopy := smoothstep(-.28,.37,band+.15*_noise.get_noise_2dv(point*.33))
			var exposure := smoothstep(138,235,pos.y)
			if _rng.randf() > canopy*(.55-exposure*.43):
				continue
			var kind := _rng.randi_range(0,2) if _rng.randf() > .07 else 3
			var size := _rng.randf_range(.5,1.28)*(1.0-exposure*.37)
			# The surveyed yard mask stops at the powerhouse. Leave the
			# three intake cheeks clear, without reseeding the rest of the tile.
			if rim+.3*size >= 600.0 or Rect2(403,-223,30,34).has_point(point):
				continue
			pos.y -= .13
			_append(groups,kind,Transform3D(basis.scaled(Vector3.ONE*size),pos))
			_solid(wood,Transform3D(basis,pos+Vector3.UP*2.7*size),Vector3(.38,6,.38)*size)
	for body in [wood,rock]:
		if body.get_child_count() > 0:
			add_child(body)
		else:
			body.free()
	if _trees.is_empty():
		return
	_skirts(groups,tile_id)
	for kind: int in groups:
		if kind >= 4:
			_batch(groups[kind],_rock_meshes[kind-4],0,740,true)
		else:
			_batch(groups[kind],_trees[kind][0],0,FULL+66,true)
			_batch(groups[kind],_trees[kind][1],FULL-90,FAR+66,false)

# Use separate rolls so a change to the skirting cannot move a single
# collidable tree or outcrop. Small fragments and shoots have no solid.
func _skirts(groups: Dictionary, tile_id: int) -> void:
	var chips := []
	var firs := []
	var local := RandomNumberGenerator.new()
	local.seed = hash(Vector2i(41007,tile_id))
	var quality := Graphics.level("vegetation",3)
	for kind: int in groups:
		for xf: Transform3D in groups[kind]:
			var origin := Vector2(xf.origin.x,xf.origin.z)
			var altitude: float = _ground.height_at(origin.x,origin.y)
			var fir := kind<4
			if fir and (altitude>147. or _noise.get_noise_2dv(origin)<.06):
				continue
			var reach := xf.basis.x.length()
			var fall := Vector2(altitude-_ground.height_at(origin.x+1.,origin.y),
				altitude-_ground.height_at(origin.x,origin.y+1.)).normalized()
			var axis := Vector2.RIGHT.rotated(.92*_noise.get_noise_2dv(origin*.63)) if fir else fall
			if axis.is_zero_approx():
				axis = Vector2.RIGHT.rotated(xf.origin.x+xf.origin.z)
			var centre := origin+axis*(1.4 if fir else reach*1.1)
			for j in (6 if fir else 11):
				var radius := local.randf_range(.16,1.95 if fir else 4.3)
				var p := centre+axis.rotated(local.randf_range(-1.62,1.62))*radius
				var span := local.randf_range(.28,.68) if fir else local.randf_range(.095,.45)
				var spin := local.randf()*TAU
				if j>=3+quality*3 or maxf(absf(p.x),absf(p.y))>598. or not _free(p):
					continue
				if Rect2(403,-223,30,34).has_point(p):
					continue
				var point: Vector3 = _ground.ground(p)
				var basis := Basis(Vector3.UP,spin)
				if fir:
					var height := span*(.47+.41*absf(sin(spin)))
					var shape := Vector3(span*1.19,height,span*.84)
					firs.append(Transform3D(basis.scaled_local(shape),point-Vector3.UP*.079))
				else:
					basis = basis.rotated(Vector3.RIGHT,.21*sin(spin))
					chips.append(Transform3D(basis.scaled_local(Vector3(span,span*.59,span*.73)),point-Vector3.UP*span*.25))
	if not firs.is_empty():
		_batch(firs,_krummholz,0,151.,quality>=2)
	if not chips.is_empty():
		_batch(chips,_scree,0,181.,quality>=2)

func _free(point: Vector2) -> bool:
	for p in _clear:
		if point.distance_squared_to(p)<80:
			return false
	var f: Vector3 = _ground.features_at(point)
	if f.length_squared()>.001:
		return false
	for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		if _ground.features_at(point+dir*4.0).length_squared() > .03:
			return false
	return true

func _append(groups: Dictionary, kind: int, pose: Transform3D) -> void:
	instances += 1
	if not groups.has(kind):
		groups[kind] = []
	groups[kind].append(pose)

func _solid(body: StaticBody3D, pose: Transform3D, dimensions: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = dimensions
	var col := CollisionShape3D.new()
	col.shape = box
	col.transform = pose
	body.add_child(col)

func _batch(group: Array, mesh: Mesh, start: float, finish: float, shadows: bool) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = group.size()
	for i in group.size():
		batch.set_instance_transform(i,group[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.visibility_range_begin = start
	node.visibility_range_end = finish
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
