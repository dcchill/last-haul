extends Node3D
## Permanent stands and talus. Generate collision and render instances from one
## deterministic placement, independent of the raid seed and quality settings.
const Pack := preload("res://scripts/world/whiteout/snowpack.gd")
const TILE := 80
const FULL := 116.0
const FAR := 630.0

var _rock_meshes: Array[Mesh]
var _scree: Mesh
var _well: Mesh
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
	var bank := Pack.library(_ground,FULL,FAR)
	for id: String in Pack.TREES:
		_trees.append([bank[id],bank[id+"_far"]])
	for id: String in Pack.LEDGES:
		_rock_meshes.append(bank[id])
	_krummholz = bank.krummholz
	_scree = bank.scree
	_well = preload("res://scripts/world/whiteout/windrows.gd").well(_ground)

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
	var wells := []
	var firs := []
	var local := RandomNumberGenerator.new()
	local.seed = hash(Vector2i(41007,tile_id))
	var quality := Graphics.level("vegetation",3)
	for kind: int in groups:
		for xf: Transform3D in groups[kind]:
			var origin := Vector2(xf.origin.x,xf.origin.z)
			var altitude: float = _ground.height_at(origin.x,origin.y)
			var fir := kind<4
			if fir:
				var slope := Vector3(altitude-_ground.height_at(origin.x+1.,origin.y),1.,
					altitude-_ground.height_at(origin.x,origin.y+1.)).normalized()
				var tilt := Basis(Quaternion(Vector3.UP,slope))
				wells.append(Transform3D(tilt*xf.basis,xf.origin+Vector3.UP*.13))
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
	if not wells.is_empty():
		_batch(wells,_well,0,95.,false)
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
	var fit := Transform3D.IDENTITY
	if mesh.resource_name in Pack.LEDGES or mesh.resource_name in ["krummholz","scree"]:
		fit = Pack.trim(mesh)
	for i in group.size():
		batch.set_instance_transform(i,group[i]*fit)
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.visibility_range_begin = start
	node.visibility_range_end = finish
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
