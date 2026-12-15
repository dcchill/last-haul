extends RefCounted
## Mesh library shared across all vegetation tiles. Dimensions precede the DEM's tree scale.
## Every material fades by each plant's own distance (DistanceFade).
const ROOT := "res://assets/terrain/cove/"
const LEAF := preload("res://shaders/cove_foliage.gdshader")
## The distant tree appears over this many metres, then the full one goes over as many.
const BLEND := 10.0
var rng := RandomNumberGenerator.new()
var bark := StandardMaterial3D.new()
var trees := []
var ground := []
var _materials := {}
# Where each group of plants comes and goes: [near, far] for DistanceFade.
var _full_tree: Array
var _far_tree: Array
var _ground: Array
var _solid_ground: Array

## Ground plants are gone at `reach`, full trees at `swap` and distant ones at `limit`.
func _init(reach: float, swap: float, limit: float) -> void:
	_full_tree = [Vector2.ZERO,Vector2(swap-BLEND,swap)]
	_far_tree = [Vector2(swap-BLEND*2,swap-BLEND),Vector2(limit-50,limit)]
	_ground = [Vector2.ZERO,Vector2(reach*0.5,reach)]
	_solid_ground = [Vector2.ZERO,Vector2(reach*0.72,reach)]
	rng.seed = 1167
	bark.albedo_texture = load(ROOT+"pine.jpg")
	bark.normal_enabled = true
	bark.normal_texture = load(ROOT+"pine_n.jpg")
	bark.roughness = 0.92
	bark.cull_mode = BaseMaterial3D.CULL_DISABLED
	bark.vertex_color_use_as_albedo = true
	bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for kind in 4:
		trees.append([_tree(kind), _distant(kind)])
	ground = [_tuft(), _fern(), _shrub(), _snag(false), _snag(true), _stone(), _sapling()]
	trees.append([_valley_tree(false),_valley_tree(true)])

# Forked valley trees take over from firs on wet margins. Six feet of clear
# trunk below several spreading leaders, lower on the outer edge of the stand.
func _valley_tree(far: bool) -> Mesh:
	var fade := _far_tree if far else _full_tree
	var stems := _surface(_bark(fade))
	var leaves := _surface(_leaf("bough",fade))
	_tube(stems,Vector3.DOWN*0.25,Vector3.UP*3.31,0.24,0.16,5 if far else 10)
	if not far:
		for i in 7:
			_tube(stems,Vector3.UP*0.37,_radial(i*2.4)*rng.randf_range(0.43,0.86)-Vector3.UP*0.08,0.125,0.022,6,0.58)
	for i in 7:
		var dir := _radial(i*2.4)
		var elbow := dir*(1.31-i*0.09)+Vector3.UP*(3.94+i*0.35)
		var end := dir*(2.78-i*0.33)+Vector3.UP*(4.63+i*0.78)
		if far:
			if i%2==0:
				_tube(stems,Vector3.UP*3,end,0.11,0.025,3)
		else:
			_tube(stems,Vector3.UP*(2.28+i*0.15),elbow,0.124,0.078,6)
			_tube(stems,elbow,end,0.081,0.032,5)
		for j in (3 if far else 12):
			var branch := _radial(j*2.4+i*1.31)
			var up := Vector3.UP*rng.randf_range(-0.6,1.44)
			var start := end-Vector3.UP*0.72
			var tip := end+branch*(2.48 if far else 1.83)+up
			var axis := branch.cross(Vector3.UP)
			var tint := Color(0.82,0.94,0.54)*rng.randf_range(0.57,0.96)
			if not far and j%4==1:
				_tube(stems,elbow,tip.lerp(start,0.48),0.039,0.011,4)
			_card(leaves,start,tip,axis*(3.74 if far else 2.4),branch+Vector3.UP,tint)
			if not far:
				_card(leaves,start,tip,Vector3.UP*2.41+axis*0.43,branch+Vector3.UP*0.45,tint*0.83)
	stems.generate_tangents()
	var mesh := stems.commit()
	leaves.commit(mesh)
	return mesh

func _bark(fade: Array) -> Material:
	if not _materials.has(fade):
		_materials[fade] = DistanceFade.build(bark,fade[0],fade[1])
	return _materials[fade]

func _leaf(name: String, fade: Array) -> Material:
	var key := [name,fade]
	var grows := fade == _ground
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = LEAF
		m.set_shader_parameter("leaves",load(ROOT+name+".png"))
		m.set_shader_parameter("fade_near",fade[0])
		m.set_shader_parameter("fade_far",fade[1])
		m.set_shader_parameter("fade_grow",float(grows))
		m.set_shader_parameter("wind",0.024 if grows else 0.012)
		m.set_shader_parameter("threshold",0.25 if name == "sedge" else 0.36)
		if fade == _far_tree:
			m.set_shader_parameter("match_span",Vector2(fade[0].y,fade[0].y*2.2))
			m.set_shader_parameter("match_tone",0.75)
		_materials[key] = m
	return _materials[key]

func _surface(m: Material) -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m)
	return st

func _vertex(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, c: Color) -> void:
	st.set_normal(n)
	st.set_uv(uv)
	st.set_color(c)
	st.add_vertex(p)
	st.set_meta("count",int(st.get_meta("count",0))+1)

func _card(st: SurfaceTool, start: Vector3, end: Vector3, width: Vector3, normal: Vector3, tint: Color) -> void:
	var first := int(st.get_meta("count",0))
	var n := normal.normalized()
	for v in 2:
		for u in 2:
			_vertex(st, (start if v == 0 else end)+width*(u-0.5), n, Vector2(u,1-v), tint)
	for i in [0,1,2,2,1,3]:
		st.add_index(first+i)

func _tube(st: SurfaceTool, a: Vector3, b: Vector3, r: float, tip: float, sides: int, value := 1.0) -> void:
	var axis := (b-a).normalized()
	var right := axis.cross(Vector3.FORWARD if absf(axis.z)<0.9 else Vector3.RIGHT).normalized()
	var forward := right.cross(axis)
	var first := int(st.get_meta("count",0))
	for i in sides+1:
		var angle := TAU*i/sides
		var n := right*cos(angle)+forward*sin(angle)
		for j in 2:
			var p := a+n*r if j == 0 else b+n*tip
			_vertex(st,p,n,Vector2(float(i)/sides,-p.y*0.48), Color(value,value,value))
		if i < sides:
			for idx in [0,2,1,1,2,3]:
				st.add_index(first+2*i+idx)

func _radial(angle: float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

func _tree(kind: int) -> Mesh:
	var trunk := _surface(_bark(_full_tree))
	var bough := _surface(_leaf("bough",_full_tree))
	var h: float = [11.5,15.2,8.2,9.6][kind]
	var base: float = [0.19,0.37,0.09,0.5][kind]
	var lean := _radial(rng.randf()*TAU)*rng.randf_range(0.08,0.48)
	var high := Vector3.UP*h+lean
	_tube(trunk,Vector3.DOWN*0.4,Vector3.UP*0.55,0.34,0.22,11,0.66)
	_tube(trunk,Vector3.UP*0.55,high,0.22,0.027,11)
	var count := 23 if kind == 3 else 94
	for i in count:
		var t := (i+rng.randf())/count
		var level := lerpf(base,0.99,t)
		var at := high*level
		var dir := _radial(i*2.4+rng.randf_range(-0.4,0.4))
		var side := dir.cross(Vector3.UP)
		var length := rng.randf_range(1.35,2.94)*pow(1.09-t,0.62)
		var delta := dir*length+Vector3.UP*length*(t*0.42+rng.randf_range(-0.46,0.14))
		if i%7 == 0 or kind == 3:
			_tube(trunk,at,at+delta*0.71,0.046,0.011,4)
		if kind == 3:
			continue
		var tone := rng.randf_range(0.46,0.92)*(0.69+t*0.46)
		var color := [Color(0.62,0.81,0.85),Color(0.88,0.93,0.71),Color(0.86,0.96,0.84)][kind] as Color
		color *= tone
		_card(bough,at,at+delta,(side+Vector3.UP*rng.randf_range(-0.32,0.32))*length*0.87,dir+Vector3.UP,color)
		_card(bough,at,at+delta,(Vector3.UP+side*0.37)*length*0.49,dir+Vector3.UP*0.64,color)
		if i%3 == 0:
			var lower := at+delta*0.52
			var drop := (dir*0.55+side*0.18-Vector3.UP*0.42)*length
			_card(bough,lower,lower+drop,side*length*0.58,dir+Vector3.UP*0.24,color*0.84)
	for i in 10:
		var at := high*rng.randf_range(0.1,base+0.1)
		_tube(trunk,at,at+_radial(i*2.4)*rng.randf_range(0.11,0.49)+Vector3.DOWN*0.24,0.038,0.008,4)
	trunk.generate_tangents()
	var mesh := trunk.commit()
	if kind != 3:
		_card(bough,high-Vector3.UP,high+Vector3.UP*0.57,Vector3.RIGHT,Vector3.UP,Color.WHITE)
		bough.commit(mesh)
	return mesh

func _distant(kind: int) -> Mesh:
	if kind == 3:
		var stem := _surface(_bark(_far_tree))
		_tube(stem,Vector3.DOWN*0.3,Vector3.UP*9.6,0.24,0.035,4)
		stem.generate_tangents()
		return stem.commit()
	var st := _surface(_leaf("crown1" if kind == 1 else "crown0",_far_tree))
	var h: float = [11.8,15.5,8.5][kind]
	for i in 3:
		_card(st,Vector3.DOWN*0.2,Vector3.UP*h,_radial(i*PI/3)*5.2,Vector3.UP,Color(0.5,0.58,0.51))
	return st.commit()

func _tuft() -> Mesh:
	var st := _surface(_leaf("sedge",_ground))
	for i in 4:
		var dir := _radial(i*2.4)
		var at := dir*0.15+Vector3.DOWN*0.06
		_card(st,at,at+dir*0.12+Vector3.UP*rng.randf_range(0.44,0.69),dir.cross(Vector3.UP)*0.92,Vector3.UP+dir*0.4,Color.WHITE)
	return st.commit()

func _sapling() -> Mesh:
	var st := _surface(_leaf("bough",_ground))
	for i in 36:
		var t := i/36.0
		var dir := _radial(i*2.4)
		var at := Vector3.UP*(t*6.7-0.45)
		var tip := at+dir*(2.65-1.85*t)+Vector3.UP*rng.randf_range(0.75,1.8)
		_card(st,at,tip,dir.cross(Vector3.UP)*(2.1-1.29*t),Vector3.UP+dir,Color(0.65,0.79,0.68))
	return st.commit()

func _fern() -> Mesh:
	var st := _surface(_leaf("fern",_ground))
	for i in 11:
		var dir := _radial(i*2.4)
		var tip := dir*rng.randf_range(0.31,0.78)+Vector3.UP*rng.randf_range(0.22,0.69)
		var first := int(st.get_meta("count",0))
		var width := dir.cross(Vector3.UP)*0.25
		for j in 4:
			var t := j/3.0
			var at := tip*t+Vector3.UP*(t*(1.0-t)*0.96-0.05)
			var n := (dir*(1.2-t)+Vector3.UP*t).normalized()
			for side in 2:
				_vertex(st,at+width*(side-0.5),n,Vector2(side,1.0-t),Color(1.2,1.3,0.93))
			if j<3:
				for index in [0,1,2,2,1,3]:
					st.add_index(first+2*j+index)
	return st.commit()

func _shrub() -> Mesh:
	var st := _surface(_leaf("bough",_ground))
	for i in 31:
		var dir := _radial(i*2.4)
		var tip := dir*rng.randf_range(0.22,0.83)+Vector3.UP*rng.randf_range(0.42,1.32)
		_card(st,Vector3.DOWN*0.07,tip,dir.cross(Vector3.UP)*0.67,Vector3.UP+dir,Color(1,0.88,0.58))
	return st.commit()

func _snag(logged: bool) -> Mesh:
	var st := _surface(_bark(_solid_ground))
	if logged:
		_tube(st,Vector3(-1.1,0.09,0),Vector3(1.25,0.09,0.16),0.16,0.094,8)
		_tube(st,Vector3(-1.1,0.09,0),Vector3(-1.11,0.09,0),0.16,0.001,8,1.4)
		_tube(st,Vector3(1.25,0.09,0.16),Vector3(1.26,0.09,0.16),0.094,0.001,8,1.4)
		_tube(st,Vector3(0.43,0.09,0.1),Vector3(0.88,0.32,0.29),0.068,0.012,5)
	else:
		_tube(st,Vector3.DOWN*0.2,Vector3.UP*0.47,0.37,0.21,9)
		_tube(st,Vector3.UP*0.47,Vector3.UP*0.48,0.21,0.001,9,1.6)
	st.generate_tangents()
	return st.commit()

func _stone() -> Mesh:
	var stone := SphereMesh.new()
	stone.radial_segments = 8
	stone.rings = 4
	var arrays := stone.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var p := points[i]
		points[i] = Vector3(p.x,p.y*0.62,p.z*0.8)*(0.85+0.21*sin(7*p.x+4*p.y+5*p.z))
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/materials/gravel/gravel_albedo.jpg")
	mat.albedo_color = Color(0.75,0.72,0.67)
	mat.roughness = 0.96
	mesh.surface_set_material(0,DistanceFade.build(mat,_solid_ground[0],_solid_ground[1]))
	return mesh
