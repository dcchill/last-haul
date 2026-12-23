extends RefCounted
## The plough pushes contaminated snow out past the tyre tracks. On the
## lee side of a wall there is a shorter, softer drift. Neither is solid.
const STATIONS := [0.,.15,.29,.42,.59,.76,1.]
const ROAD := [-.32,.49,.94,1.,.73,.36,-.24]
const WALL := [-.31,.96,.91,.66,.38,.13,-.23]
var _vertices := 0
var _host: Node3D
var _terrain
var _snow: ShaderMaterial
var _noise := FastNoiseLite.new()

func build(host: Node3D, zone: Zone) -> void:
	_host = host
	_terrain = zone.terrain
	_noise.seed = 682
	_noise.frequency = .26
	_noise.fractal_octaves = 4
	_snow = material(_terrain)
	_lay(zone)

static func material(terrain: Node) -> ShaderMaterial:
	if terrain.windrow:
		return terrain.windrow
	var snow := ShaderMaterial.new()
	snow.shader = preload("res://shaders/whiteout_windrow.gdshader")
	var base: ShaderMaterial = terrain._material
	for key: String in ["crust_diffuse","crust_nor_gl","salt_diffuse","salt_nor_gl"]:
		snow.set_shader_parameter(key,base.get_shader_parameter(key))
	terrain.windrow = snow
	terrain.frost_surface(snow)
	return snow

func _lay(zone: Zone) -> void:
	for name: String in _terrain.plan.roads:
		var route: Array = _terrain.plan.roads[name]
		for i in range(1,route.size()):
			var a := Vector2(route[i-1][0],route[i-1][1])
			var b := Vector2(route[i][0],route[i][1])
			var normal := a.direction_to(b).orthogonal()
			var strip := _begin()
			for side: int in [-1,1]:
				var offset := normal*3.42*side
				_run(strip,a+offset,b+offset,normal*side,[])
			_finish(strip,"Plough")
	for building in zone.get_children():
		if not building is MapBuilding:
			continue
		if building.level!="" or building.decks.is_empty():
			continue
		var strip := _begin()
		for wall in building.decks[0].walls:
			if wall[4]<.27:
				continue
			var a := _project(building,wall,wall[2])
			var b := _project(building,wall,wall[3])
			var normal := a.direction_to(b).orthogonal()
			var mid: Vector3 = building.position
			if normal.dot((a+b)*.5-Vector2(mid.x,mid.z))<0:
				normal = -normal
			var gaps := []
			for gap in wall[5]:
				if gap[2]!="glass":
					gaps.append(Vector2(gap[0]-wall[2],gap[1]*.5+1.5))
			_run(strip,a,b,normal,gaps,true)
		_finish(strip,"Footing_"+building.code)

func _project(building: Node3D, wall: Array, at: float) -> Vector2:
	var p := Vector3(at,0,wall[1]) if wall[0]==0 else Vector3(wall[1],0,at)
	p = building.transform*p
	return Vector2(p.x,p.z)

func _begin() -> SurfaceTool:
	_vertices = 0
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	strip.set_material(_snow)
	return strip

func _finish(strip: SurfaceTool, label: String) -> void:
	if _vertices==0:
		return
	strip.generate_normals()
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = strip.commit()
	item.visibility_range_end = 155.
	item.visibility_range_end_margin = 11.
	item.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_host.add_child(item)

func _run(strip: SurfaceTool, a: Vector2, b: Vector2, normal: Vector2, gaps: Array, wall := false) -> void:
	var length := a.distance_to(b)
	var steps := ceili(length/.46)
	var reverse := (b-a).cross(normal)<0.
	for i in steps+1:
		var t := float(i)/steps
		var at := a.lerp(b,t)
		var edge := minf(t,1.-t)*length
		var jitter := _noise.get_noise_2dv(at)
		var thick := _noise.get_noise_2dv(at*.25)
		var span := 1.84+.53*jitter+.81*thick
		var rise := .22+.13*jitter+.29*thick
		if wall:
			rise += .11+.093*normal.x
			for opening: Vector2 in gaps:
				edge = minf(edge,absf(t*length-opening.x)-opening.y)
		else:
			at += normal*jitter*.4
			if _terrain.features_at(at+normal*.84).z>.14 or _terrain.features_at(at+normal*2.4).x>.57:
				rise = 0.
		rise *= smoothstep(.15,1.96,edge)
		for j in STATIONS.size():
			var across: float = STATIONS[j]
			var p: Vector2 = at+normal*(span*across)
			var y: float = (WALL[j] if wall else ROAD[j])*rise+.08*_noise.get_noise_2dv(p*3.5)
			var v: Vector3 = _terrain.ground(p)
			v.y += y-.017 if rise>.041 else -.11
			var k := _vertices
			strip.set_uv(Vector2(across,0. if wall else 1.))
			strip.add_vertex(v)
			_vertices += 1
			if j>0 and i>0:
				var prev := k-STATIONS.size()
				var l := k-1 if reverse else prev
				var r := prev if reverse else k-1
				for index in [prev-1,r,l,l,r,k]:
					strip.add_index(index)


# A sloping collar around a mature stem. Leave a dark trough against
# the bark, then feather the outside ring through the grade.
static func well(terrain: Node) -> ArrayMesh:
	const SEGS := 23
	const PROFILE := [[.108,-.054],[.228,.13],[.413,.257],[.63,.16],[.86,.06],[1.04,.007],[1.17,-.089]]
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	strip.set_material(material(terrain))
	for j in PROFILE.size():
		for i in SEGS:
			var angle := i*TAU/SEGS
			var radius: float = PROFILE[j][0]*(1.+.17*sin(3.*angle)+.08*cos(angle*7.))
			var height: float = PROFILE[j][1]*(1.+.19*sin(2.*angle)+.14*sin(angle*5.))
			strip.set_uv(Vector2(PROFILE[j][0],-1.))
			strip.add_vertex(Vector3(radius*cos(angle)*1.21,height,radius*sin(angle)))
			if j>0:
				var k := j*SEGS+i
				var next := j*SEGS+(i+1)%SEGS
				for index in [k-SEGS,k,next-SEGS,k,next,next-SEGS]:
					strip.add_index(index)
	strip.generate_normals()
	var arrays := strip.commit_to_arrays()
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for j in range(4,PROFILE.size()):
		for i in SEGS:
			var index := j*SEGS+i
			normals[index] = normals[index].lerp(Vector3.UP,.65 if j==4 else 1.).normalized()
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,material(terrain))
	return mesh
