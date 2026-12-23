extends RefCounted
## Each crown grows from its own branch tips in both distance bands.
const SWAP := Vector2(TreeModels.LOD_RANGE-TreeModels.LOD_BLEND,TreeModels.LOD_RANGE)
const INCOMING := SWAP - Vector2.ONE*TreeModels.LOD_BLEND
const SOURCE := "res://assets/terrain/cove/canopy/"
var rng := RandomNumberGenerator.new()
var library := {}
var rain := 0.

func dress(zone: Node3D, plants: RefCounted, amount: float) -> void:
	rain = amount
	var reeds: Mesh = TexturedModels.scaled(plants.meshes.pasture1,Vector3(1.16,1.85,1.16))
	var sedge: ShaderMaterial = reeds.surface_get_material(0).duplicate()
	sedge.set_shader_parameter("fade_near",Vector2.ZERO)
	sedge.set_shader_parameter("fade_far",DistanceFade.band(120))
	reeds.surface_set_material(0,sedge)
	var replacements := {"grass_tuft":plants.meshes.pasture0,"sawgrass_clump":reeds,"bush":plants.meshes.edge_brush,
		"stump":plants.meshes.stump0,"fallen_trunk":plants.meshes.windfall0}
	for key in ["stump","fallen_trunk"]:
		var src: ArrayMesh = replacements[key]
		var original: AABB = Props.entry(key).mesh.get_aabb()
		var scaled := TexturedModels.scaled(src,original.size/src.get_aabb().size)
		for i in scaled.get_surface_count():
			var mat: ShaderMaterial = scaled.surface_get_material(i).duplicate()
			mat.set_shader_parameter("fade_far",DistanceFade.band(PropBatch.vis_range(original)))
			scaled.surface_set_material(i,mat)
		replacements[key] = scaled
	for node in zone.get_children():
		if not node is MultiMeshInstance3D:
			continue
		var label := String(node.name)
		var far := label.begins_with("Lod_tree_")
		if not far and not label.begins_with("Batch_"):
			continue
		var kind: String = label.substr(label.find("_")+1).rsplit("_",true,2)[0]
		if replacements.has(kind):
			node.multimesh.mesh = replacements[kind]
		elif kind.begins_with("tree_"):
			var id := kind+("_distant" if far else "")
			if not library.has(id):
				rng.seed = hash(kind)
				var model: ArrayMesh = Props.entry(kind).mesh
				library[id] = rebuild(model,far)
				library[id].resource_name = "Delta_"+id
			node.multimesh.mesh = library[id]
			if far:
				node.visibility_range_end = 428.

func _band(shader: ShaderMaterial, far: bool) -> void:
	shader.set_shader_parameter("fade_near",INCOMING if far else Vector2.ZERO)
	shader.set_shader_parameter("fade_far",Vector2(260,330) if far else SWAP)
	shader.set_shader_parameter("rain",rain)

func _bark(palm: bool, far: bool) -> ShaderMaterial:
	var bark := ShaderMaterial.new()
	bark.shader = preload("res://shaders/blackwater_bark.gdshader")
	var base := SOURCE+("trident_maple_bark" if palm else "jolcham_oak_bark_01")
	bark.set_shader_parameter("bark",load(base+"_Diffuse.jpg"))
	bark.set_shader_parameter("bark_n",load(base+"_nor_gl.jpg"))
	bark.set_shader_parameter("arm",load(base+"_arm.jpg"))
	bark.set_shader_parameter("palm",palm)
	_band(bark,far)
	return bark

func _spray(cypress: bool, far: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/blackwater_spray.gdshader")
	var base := SOURCE+("needles" if cypress else "serrate")
	mat.set_shader_parameter("pigment",load(base+"_Diffuse.png"))
	mat.set_shader_parameter("relief",load(base+"_nor_gl.jpg"))
	mat.set_shader_parameter("arm",load(base+"_arm.jpg"))
	_band(mat,far)
	return mat

func _leaf(st: SurfaceTool, start: Vector3, tip: Vector3, span: Vector3, side: Vector3, hue: Color, uv: Vector2) -> void:
	for j in [0,1,2,0,2,3]:
		var end: bool = j==1 or j==2
		var right: bool = j>=2
		var d := 1. if right else -1.
		st.set_color(Color(hue,1. if end else 0.))
		st.set_normal((Vector3.UP+side*.63+d*span*.32).normalized())
		st.set_uv(uv+Vector2(.498 if right else .002,.002 if end else .498))
		st.add_vertex((tip if end else start)+span*d)

func _leaves(out: ArrayMesh, points: PackedVector3Array, cypress: bool, far: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_spray(cypress,far))
	for j in range(0,points.size()-2,6):
		var center := (points[j]+points[j+1]+points[j+2])/3.
		var dir := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
		var wide := rng.randf_range(.61,1.24)*(1.2 if cypress else .8)
		var tone := (Color(.94,.96,.61) if cypress else Color(.53,.71,.64))*rng.randf_range(.62,1.15)
		var aim := center+(dir+Vector3.UP*rng.randf_range(-.55,.49))*wide
		var across := dir.cross(Vector3.UP)
		var uv := Vector2((j/6)%2,(j/12)%2)*.5
		if far and j%18: continue
		_leaf(st,center-dir*.32,aim,across*wide*(1.23 if far else .73),dir,tone,uv)
		_leaf(st,center-dir*.23,aim+Vector3.DOWN*.21,(Vector3.UP+across*.33)*wide*(1.04 if far else .61),across,tone,uv)
	st.commit(out)

func rebuild(src: ArrayMesh, far: bool) -> ArrayMesh:
	var out := ArrayMesh.new()
	var palm := src.surface_find_by_name("bark_palm")>=0
	var cypress := src.surface_find_by_name("bark_cypress")>=0
	var tip := Vector3.DOWN
	for i in src.get_surface_count():
		var key := src.surface_get_name(i)
		var arrays := src.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if key in ["needles_cypress","needles_mangrove"]:
			_leaves(out,points,cypress,far)
		elif key=="needles_moss" and not far:
			_moss(out,points)
		elif key.begins_with("bark_"):
			var mat := _bark(palm,far)
			if palm:
				for p: Vector3 in points:
					if p.y>tip.y: tip=p
				_stem(out,tip,points,mat)
			else:
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				out.surface_set_material(out.get_surface_count()-1,mat)
				if cypress and not far:
					_epiphytes(out,points)
	if palm:
		fronds(out,tip,src.surface_find_by_name("needles_palm")<0,far)
	return out

# Narrow curved blades anchored to the lower, flared stem. The dry basal
# skirt hangs below the green centre. A few stems carry red flower bracts.
func _epiphytes(out: ArrayMesh, points: PackedVector3Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heights := [.93,1.58,2.82,4.32]
	for k in heights.size():
		var at := Vector3.ZERO
		var dist := INF
		var aim := Vector3.RIGHT.rotated(Vector3.UP,k*2.4)
		for p in points:
			var d := absf(p.y-heights[k])+.38*p.length_squared()/(1.+p.y*p.y)-.26*p.dot(aim)
			if d<dist:
				dist=d
				at=p
		var root := at+aim*.013
		for i in 28:
			var dir := aim.rotated(Vector3.UP,1.81*sin(i*2.4))
			var side := dir.cross(Vector3.UP)
			var h := i/28.
			var tone := Color(.134,.074,.025) if i<8 else Color(.17,.275,.052)
			if i>24 and k%2: tone=Color(.41,.026,.013)
			var last := root
			for j in range(1,6):
				var t := j*.2
				var q := root+dir*t*(.29-.14*h)+Vector3.UP*(t*(.22+.14*h)-t*t*(1.-h)*.59)
				blade(st,last,q+(q-last)*.48,side*(.022-.014*t),tone)
				last=q
	var mat := _frond_material(Vector3.ZERO,false)
	st.set_material(mat)
	st.commit(out)

# Start at the surveyed attachment on each cypress limb. Tangled,
# sun-bleached strands end independently below the branch.
func _moss(out: ArrayMesh, points: PackedVector3Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := _frond_material(Vector3.ZERO,false)
	material.set_shader_parameter("fade_far",DistanceFade.band(58.))
	st.set_material(material)
	for j in range(0,points.size()-8,9):
		var root := (points[j]+points[j+2])*.5
		var drop := maxf(root.y-points[j+7].y,.35)
		var axis := Vector3.RIGHT.rotated(Vector3.UP,j)
		for k in 4:
			var offset := sin(k*2.4+j)
			var tone := Color(.24,.253,.147)*(.86+.34*offset)
			var base := root
			var side := axis.rotated(Vector3.UP,k*2.4)
			for i in range(1,5):
				var t := i*.25
				var end := root+Vector3.DOWN*drop*t*(1.36+.49*offset)
				end += side*.047*sin(t*8.+k)+axis*t*offset*.126
				blade(st,base,end+(end-base)*.49,side.cross(Vector3.UP)*(.033-.017*t),tone)
				base = end
	st.commit(out)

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

func fronds(out: ArrayMesh, tip: Vector3, dead: bool, far: bool) -> void:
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
		var steps := (6 if far else 10) if fan else (9 if far else 24)
		for j in range(1,steps+1):
			var t := float(j)/steps
			var at := root + length*(d*t+Vector3.UP*(rise*t-t*t*(1.02-0.4*f)))
			blade(st,prev,at+(at-prev),side*(0.038-0.023*t),tone)
			if not fan and t>.14:
				for s: int in [-1,1]:
					var wing := (0.14+0.44*sin(t*PI))*rng.randf_range(0.77,1.15)
					var end := at+(side*s+d*0.53-Vector3.UP*(0.48+t*0.55))*wing
					var shade := tone*(.82+.27*sin(i*42.3+j*1.317))
					var middle := at.lerp(end,.58)+Vector3.UP*wing*.133
					if far:
						blade(st,at,end,(at-prev)*.61,shade)
					else:
						blade(st,at,middle+(middle-at)*.64,(at-prev)*.73,shade)
						blade(st,middle,end,(at-prev)*.48,shade*.83)
			prev = at
		if fan:
			for j in range(-12,13):
				var vec := d.rotated(Vector3.UP,j*0.1)
				var end := prev+(vec+Vector3.UP*(f-0.65))*rng.randf_range(0.72,1.15)
				var fold := prev.lerp(end,0.53)+Vector3.UP*(0.12+0.022*(j%2))
				var w := vec.cross(Vector3.UP)*0.044
				blade(st,fold,prev,w,tone)
				blade(st,fold,end,w,tone*0.89)
	st.set_material(_frond_material(tip,far))
	st.commit(out)

func _frond_material(tip: Vector3, far: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/blackwater_frond.gdshader")
	mat.set_shader_parameter("crown",tip)
	mat.set_shader_parameter("film",load(SOURCE+"trident_maple_bark_arm.jpg"))
	_band(mat,far)
	return mat
