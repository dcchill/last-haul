extends Node3D
## Site-local folded bedrock and rounded stream cobbles. Broad bedding planes
## share a dip, but their ends break at different angles. Radii are in metres.
var ground: DemTerrain
var rng := RandomNumberGenerator.new()
var bodies := SurfaceTool.new()
var cobbles := SurfaceTool.new()
var stone := ShaderMaterial.new()

func start(terrain: DemTerrain,title: String,center: Vector2) -> void:
	name = title
	ground = terrain
	position = Vector3(center.x,terrain.height_at(center.x,center.y),center.y)
	rng.seed = title.hash()
	stone.shader = preload("res://shaders/cove_outcrop.gdshader")
	stone.set_shader_parameter("coarse",preload("res://assets/materials/gravel/gravel_albedo.jpg"))
	stone.set_shader_parameter("rock",preload("res://assets/materials/concrete/concrete_albedo.jpg"))
	stone.set_shader_parameter("pits",preload("res://assets/materials/gravel/gravel_normal.jpg"))
	stone.set_shader_parameter("orm",preload("res://assets/materials/gravel/gravel_orm.jpg"))
	stone.set_shader_parameter("rain",terrain.rain)
	terrain.wet_materials.append(stone)
	for batch: SurfaceTool in [bodies,cobbles]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_material(stone)

func boulder(p: Vector2,radius: Vector3) -> void:
	var x := position.x+p.x
	var z := position.z+p.y
	var center := Vector3(p.x,ground.height_at(x,z)-position.y,p.y)
	var wet := smoothstep(0.22,0.51,ground.feature_at(x,z).y)
	var base := Color("aea99c").lerp(Color("8b9090"),rng.randf()) * rng.randf_range(0.76,1.19)
	var substantial := radius.y>0.21
	var batch := bodies if substantial else cobbles
	var n := 11 if substantial else 7
	var axes := Basis(Vector3.UP,rng.randf_range(-0.82,0.82))
	var rim := PackedVector3Array()
	for i in n:
		var a := (TAU*i+rng.randf_range(-0.65,0.65))/n
		var q := Vector3(sin(a),0,cos(a))*rng.randf_range(0.83,1.15)
		q.x = clampf(q.x,-0.75,0.93)
		q.z = minf(q.z,0.85+q.x*0.17)
		rim.append(q)
	var crown := Vector3(rng.randf_range(-0.23,0.23),0,rng.randf_range(-0.22,0.22))
	var rings := [Vector2(-1.25,0.74),Vector2(-0.08,1),Vector2(0.39,0.94),Vector2(0.69,0.91),Vector2(0.89,0.71)]
	var prev := PackedVector3Array()
	for level in rings.size():
		var cross_section: Vector2 = rings[level]
		var points := PackedVector3Array()
		for q: Vector3 in rim:
			var r := q*cross_section.y+crown*cross_section.x
			r.y = cross_section.x+r.x*0.23-r.z*0.16+rng.randf_range(-0.066,0.066)
			points.append(center+axes*(r*radius))
		var moss := smoothstep(0.1,0.6,wet)*rng.randf_range(0.17,0.41)
		var shade := base.lerp(Color("586042"),moss if level>2 else 0.0)
		shade = (shade*(0.87+level*0.04)).srgb_to_linear()
		shade.a = wet*(1.0-level*0.09)
		for i in n:
			batch.set_smooth_group(i/3+4*int(level>3))
			var j := (i+1)%n
			if level>0:
				for pt: Vector3 in [prev[i],points[i],points[j],prev[i],points[j],prev[j]]:
					batch.set_color(shade)
					batch.add_vertex(pt)
			if level==rings.size()-1:
				batch.set_smooth_group(9)
				for pt: Vector3 in [points[i],center+axes*((crown+Vector3.UP)*radius),points[j]]:
					batch.set_color(shade)
					batch.add_vertex(pt)
		prev = points

func flush() -> void:
	for batch: SurfaceTool in [bodies,cobbles]:
		batch.generate_normals()
		batch.index()
		var mesh := batch.commit()
		if not mesh or mesh.get_surface_count()==0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		DistanceFade.settle(mi,245 if batch==bodies else 86,14)
		add_child(mi)
		if batch==bodies:
			var body := StaticBody3D.new()
			body.set_meta("surface","concrete")
			var col := CollisionShape3D.new()
			col.shape = mesh.create_trimesh_shape()
			body.add_child(col)
			add_child(body)
		else:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
