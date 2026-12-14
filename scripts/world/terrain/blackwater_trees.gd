extends RefCounted
## Rebuild near foliage and palm stems while retaining authored crown positions,
## roots, Spanish moss and distant silhouettes.
const SWAP := Vector2(TreeModels.LOD_RANGE-TreeModels.LOD_BLEND,TreeModels.LOD_RANGE)
var rng := RandomNumberGenerator.new()
var library := {}

func dress(zone: Node3D, plants: RefCounted) -> void:
	var reeds: Mesh = TexturedModels.scaled(plants.ground[0],Vector3(1.4,2.43,1.4))
	var sedge: ShaderMaterial = reeds.surface_get_material(0).duplicate()
	sedge.set_shader_parameter("fade_far",DistanceFade.band(120))
	reeds.surface_set_material(0,sedge)
	for node in zone.get_children():
		if not node is MultiMeshInstance3D:
			continue
		if String(node.name).begins_with("Batch_grass_tuft_"):
			node.multimesh.mesh = plants.ground[0]
			continue
		if String(node.name).begins_with("Batch_sawgrass_clump_"):
			node.multimesh.mesh = reeds
		if not String(node.name).begins_with("Batch_tree_"):
			continue
		var src: ArrayMesh = node.multimesh.mesh
		if not library.has(src):
			rng.seed = hash(String(node.name).get_slice("_",2)+String(node.name).get_slice("_",3))
			library[src] = rebuild(src,plants)
		node.multimesh.mesh = library[src]

func rebuild(src: ArrayMesh, plants: RefCounted) -> ArrayMesh:
	var out := ArrayMesh.new()
	var tip := Vector3.DOWN
	var palm := src.surface_find_by_name("bark_palm") >= 0
	for i in src.get_surface_count():
		var key := src.surface_get_name(i)
		if key in ["needles_palm","needles_palm_dry","needles_cypress","needles_mangrove"]:
			continue
		var arrays := src.surface_get_arrays(i)
		var mat := src.surface_get_material(i)
		if key.begins_with("bark_"):
			var bark := ShaderMaterial.new()
			bark.shader = preload("res://shaders/blackwater_bark.gdshader")
			bark.set_shader_parameter("bark",plants.bark.albedo_texture)
			bark.set_shader_parameter("bark_n",plants.bark.normal_texture)
			bark.set_shader_parameter("palm",palm)
			bark.set_shader_parameter("fade_far",SWAP)
			mat = bark
			for p: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				if p.y > tip.y:
					tip = p
			if key == "bark_palm":
				_stem(out,tip,arrays[Mesh.ARRAY_VERTEX],bark)
				continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		out.surface_set_material(out.get_surface_count()-1,mat)
	for key in ["needles_cypress","needles_mangrove"]:
		var idx := src.surface_find_by_name(key)
		if idx >= 0:
			var points: PackedVector3Array = src.surface_get_arrays(idx)[Mesh.ARRAY_VERTEX]
			var st: SurfaceTool = plants._surface(plants._leaf("bough",[Vector2.ZERO,SWAP]))
			var cypress: bool = key == "needles_cypress"
			# Sample branch sprays, including the flat leader of bald cypress.
			for j in range(0,points.size()-2,9):
				var center := (points[j]+points[j+1]+points[j+2])/3.0
				var dir := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
				var span := rng.randf_range(0.64,1.25) * (1.38 if cypress else 0.89)
				var shade := rng.randf_range(0.62,1.15)
				var tone := Color(0.97,1.12,0.66) if cypress else Color(0.65,0.87,0.72)
				var end := center + (dir+Vector3.UP*rng.randf_range(-0.58,0.58))*span
				var side := dir.cross(Vector3.UP)
				plants._card(st,center-dir*0.24,end,side*span*1.17,Vector3.UP+dir*0.5,tone*shade)
				plants._card(st,center-dir*0.17,end+Vector3.DOWN*0.19,(Vector3.UP+side*0.38)*span,dir+Vector3.UP,tone*shade)
			st.commit(out)
	if palm:
		fronds(out,tip,src.surface_find_by_name("needles_palm") < 0)
	return out

func _stem(out: ArrayMesh, tip: Vector3, points: PackedVector3Array, bark: Material) -> void:
	# The original base flare and crown peg locate the leaning palm axis.
	var radius := 0.0
	for p in points:
		if p.y < 0.0:
			radius = maxf(radius,Vector2(p.x,p.z).length())
	radius /= 1.45
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(bark)
	var steps := [-0.15,0.04,0.26,0.72,1.6,tip.y*0.55,tip.y*0.8,tip.y-0.28,tip.y]
	const SIDES := 16
	for i in steps.size():
		var y: float = steps[i]
		var t := maxf(0,y/tip.y)
		var center := Vector3(tip.x*t*t,y,tip.z*t*t)
		var r := radius*(1.0-0.2*t+0.52*exp(-maxf(y,0)*4.0))
		for j in SIDES:
			var a := TAU*j/SIDES
			var n := Vector3(cos(a),0,sin(a))
			st.set_normal((n+Vector3.UP*(0.24*exp(-maxf(y,0)*4.0)-2*t*n.dot(tip)/tip.y)).normalized())
			st.add_vertex(center+n*r*(1.0+0.05*sin(a*5+y)))
			if i:
				var k := i*SIDES+j
				var next := i*SIDES+(j+1)%SIDES
				for index in [k-SIDES,next-SIDES,k,next-SIDES,next,k]:
					st.add_index(index)
	for i in range(1,SIDES-1):
		for index in [0,i,i+1]:
			st.add_index((steps.size()-1)*SIDES+index)
	st.commit(out)

func blade(st: SurfaceTool, a: Vector3, b: Vector3, width: Vector3, color: Color) -> void:
	var n := ((b-a).cross(width)).normalized()
	if n.y < 0:
		n = -n
	st.set_normal(n)
	st.set_color(color*0.7)
	st.add_vertex(a-width)
	st.add_vertex(a+width)
	st.set_color(color)
	st.add_vertex(b)

func fronds(out: ArrayMesh, tip: Vector3, dead: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fan := tip.y < 6.0 and not dead
	for i in (4 if dead else 17):
		var f := i/17.0
		var d := Vector3.RIGHT.rotated(Vector3.UP,2.4*i)
		var side := d.cross(Vector3.UP)
		var length := rng.randf_range(0.82,1.09)*(2.4 if dead else (1.9 if fan else 3.4))
		var tone := Color(0.12,0.19,0.038)*rng.randf_range(0.65,1.15) if i>3 else Color(0.19,0.123,0.046)
		var root := tip-Vector3.UP*0.17
		var rise := f*1.2+0.16
		var prev := root
		var steps := 9 if fan else 20
		for j in range(1,steps+1):
			var t := float(j)/steps
			var at := root + length*(d*t+Vector3.UP*(rise*t-t*t*(1.02-0.4*f)))
			blade(st,prev,at+(at-prev),side*(0.038-0.023*t),tone)
			if not fan and j>2:
				for s: int in [-1,1]:
					var wing := (0.14+0.44*sin(t*PI))*rng.randf_range(0.77,1.15)
					var end := at+(side*s+d*0.53-Vector3.UP*(0.48+t*0.55))*wing
					blade(st,at,end,(at-prev)*0.73,tone*rng.randf_range(0.8,1.14))
			prev = at
		if fan:
			for j in range(-12,13):
				var vec := d.rotated(Vector3.UP,j*0.1)
				var end := prev+(vec+Vector3.UP*(f-0.65))*rng.randf_range(0.72,1.15)
				var fold := prev.lerp(end,0.53)+Vector3.UP*(0.12+0.022*(j%2))
				var w := vec.cross(Vector3.UP)*0.044
				blade(st,fold,prev,w,tone)
				blade(st,fold,end,w,tone*0.89)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/blackwater_frond.gdshader")
	mat.set_shader_parameter("crown",tip)
	mat.set_shader_parameter("fade_far",SWAP)
	st.set_material(mat)
	st.commit(out)
