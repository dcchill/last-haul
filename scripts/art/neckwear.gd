extends RefCounted
## Sections in the neck or head frame, metres. The last two turn the seam inward.
## Each row gives height, half-width, front and rear reach.
# Jaw cross-sections around the head joint. Front and rear include the
# 22 mm offset from PlayerBody's centred head mount.
const WRAP := [
	[-.073,.054,.057,.060],[-.069,.057,.074,.061],[-.063,.059,.089,.062],
	[-.056,.060,.100,.063],[-.047,.060,.110,.063],[-.042,.059,.116,.063],
	[-.032,.062,.120,.063],[-.026,.064,.121,.063],[-.021,.063,.120,.063],
	[-.009,.064,.123,.063],[.002,.066,.126,.063],[.009,.065,.127,.063],
	[.019,.069,.127,.063],[.026,.070,.124,.062],[.029,.069,.121,.061],
	[.028,.065,.118,.059]]
const COLLAR := [
	[-.074,.113,.127,.133],[-.051,.117,.11,.133],[-.035,.107,.098,.122],
	[-.018,.101,.095,.113],[-.012,.098,.094,.109],[.002,.101,.097,.110],
	[.023,.096,.095,.106],[.035,.095,.095,.103],[.038,.094,.093,.101],
	[.041,.09,.089,.097],[.04,.082,.08,.09],[.033,.076,.076,.083],
	[-.021,.07,.069,.076]]
static var meshes := {}

static func fitted(kind: String, tone: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if not meshes.has(kind):
		meshes[kind] = _build(kind)
	node.mesh = meshes[kind]
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://shaders/wear_finish.gdshader")
	fabric.set_shader_parameter("tint",tone)
	fabric.set_shader_parameter("face_wrap",kind == "wrap")
	fabric.set_shader_parameter("fibre",preload("res://assets/loot/wear/fibre.png"))
	node.material_override = fabric
	return node

static func _build(kind: String) -> ArrayMesh:
	var wrap := kind == "wrap"
	var padded := kind == "cloth_parka"
	var rows := WRAP if wrap else COLLAR
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 64
	for j in rows.size():
		var row: Array = rows[j]
		var t := float(j)/(rows.size()-1)
		for i in STEPS+1:
			var angle := TAU*i/STEPS
			var front := cos(angle)
			var reach := float(row[2] if front > 0. else row[3])
			var y := float(row[0])
			var ripple := sin(angle*5.+t*4.)+.6*sin(angle*9.-t*5.)
			var point := Vector3(sin(angle)*row[1], y, -front*reach)
			if wrap:
				# The centre of each section shifts forward from the nape
				# to the chin. Keep the rear edge above the shoulder roots.
				var bridge := pow(maxf(0.,front),11.)
				var rear := 1.-smoothstep(-.75,.66,front)
				var edge := smoothstep(.60,.94,t)
				var rise := lerpf(-.014,.023,t)
				point.y = lerpf(y,rise,rear)+.0014*ripple
				point.y += (.026*bridge-.002)*edge
				var nape := float(row[3])+.001*ripple
				point.z = lerpf(nape,-float(row[2]),.5+.5*front)
				var nose := lerpf(.018,.011,smoothstep(.81,.96,t))
				point.z -= nose*bridge*smoothstep(.53,.80,t)
				var width := lerpf(float(row[1]),.072,rear)
				point.x = sin(angle)*(width+.0015*ripple)
				point.x *= 1.+.043*(1.-front*front)
				point.x *= 1.-.07*edge*smoothstep(-.4,.1,front)
				point.z += .007*rear*(1.-front*front)*edge
			else:
				point.y += .003*ripple-.025*pow(maxf(0.,front),5.)
				if not padded:
					point *= Vector3(.9,.77,.91)
			var shade := .66 if j in [4,8] else (.48 if j >= rows.size()-2 else .95)
			if not wrap and front > .99:
				shade *= .56
			st.set_color(Color(shade,shade,shade))
			st.set_uv(Vector2(9.*i/STEPS,2.*t))
			st.add_vertex(point)
			if i and j:
				var n := j*(STEPS+1)+i
				for index in [n-STEPS-2,n-STEPS-1,n,n-STEPS-2,n,n-1]:
					st.add_index(index)
	st.generate_normals()
	return st.commit()
