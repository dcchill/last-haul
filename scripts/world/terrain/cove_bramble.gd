extends RefCounted
## Close vegetation in the cove. Only the Woodlands streamer builds these.

## Break up the straight, exposed edges of the dry sedge clumps. Dark
## crowded basal leaves fan into lighter sprays at different elevations.
static func sedge(material: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(material)
	for i in 6:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,2.4*i)
		var side := dir.cross(Vector3.UP)
		var tint := Color(.76+.17*sin(i*1.8),.92,.68+.16*cos(i*2.3))
		var centre := dir*(.13+.08*cos(3.1*i))
		var width := .26+.12*sin(i*1.5)
		var lean := .16+.11*cos(i*2.6)
		var height := .51+.23*sin(4.1*i)
		for j in 4:
			var t := float(j/2)
			var lateral := (j%2)*2.-1.
			var root := centre+side*lateral*width*(.77+t*.23)
			var v := root+dir*lean*t+Vector3.UP*(t*(height+.084*lateral)-.056)
			st.set_normal((Vector3.UP+dir*.48+side*lateral*.21).normalized())
			st.set_uv(Vector2(j%2,1.-t))
			st.set_color(tint*(.44+.66*t))
			st.add_vertex(v)
		for k: int in [0,1,2,2,1,3]:
			st.add_index(i*4+k)
	return st.commit()

## Trailing canes among the ground ferns. Each node carries three folded
## leaflets. The twigs and the pale veins are part of one instanced surface.
static func mesh(reach: float) -> ArrayMesh:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/cove_bramble.gdshader")
	mat.set_shader_parameter("fade_grow",1.)
	mat.set_shader_parameter("fade_far",Vector2(reach*.5,reach))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5182
	for i in 5:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,2.4*i)
		var side := dir.cross(Vector3.UP)
		var span := rng.randf_range(.26,.64)
		var height := rng.randf_range(.28,.62)
		var stem := Vector3.DOWN*.075
		for j in range(1,6):
			var t := j*.2
			var joint := dir*span*t*t + Vector3.UP*(height*t*(2.21-1.3*t))
			var twig := Color("6c5732").srgb_to_linear()
			var half := side*(.0048-t*.002)
			_triangle(st,stem-half,stem+half,joint-half,twig)
			_triangle(st,stem+half,joint+half,joint-half,twig)
			stem = joint
			var outward := (dir*.55 + side*(1 if (j+i)%2 else -1)).normalized()
			var leaf := Color("697c3f" if j<5 else "96a052").srgb_to_linear()
			leaf *= rng.randf_range(.76,1.12)*(.55+.45*t)
			for k: int in [-1,0,1]:
				var vein := outward.rotated(Vector3.UP,k*.98)
				var size := rng.randf_range(.106,.169)*(1. if k==0 else .73)
				var tip := joint+size*(vein+Vector3.UP*(t*.62-.31))
				var rib := joint.lerp(tip,.55)+Vector3.UP*.024
				for sign_x: int in [-1,1]:
					var edge := vein.cross(Vector3.UP)*sign_x*size
					var a := joint.lerp(tip,.31)+edge*.23
					var b := joint.lerp(tip,.63)+edge*.21
					_triangle(st,joint,a,rib,leaf)
					_triangle(st,a,b,rib,leaf)
					_triangle(st,b,tip,rib,leaf)
	# The outer leaflets at a node give way to a single broad
	# leaf in the distance. Preserve the stem and the terminal leaflet
	# using the same vertices and shading as the close surface.
	var arrays := st.commit_to_arrays()
	var full := PackedInt32Array()
	var far := PackedInt32Array()
	for i in range(0,arrays[Mesh.ARRAY_VERTEX].size(),3):
		full.append_array(PackedInt32Array([i,i+1,i+2]))
		# Each node has 2 cane triangles followed by three 6-face leaflets.
		var face := (i/3)%20
		if face<2 or (face>=8 and face<14):
			far.append_array(PackedInt32Array([i,i+1,i+2]))
	arrays[Mesh.ARRAY_INDEX] = full
	var plant := ArrayMesh.new()
	plant.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.088:far})
	plant.surface_set_material(0,mat)
	return plant

static func _triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,pigment: Color) -> void:
	var n := (b-a).cross(c-a).normalized()
	if n.y < 0.:
		n = -n
	st.set_normal((n+Vector3.UP*.48).normalized())
	st.set_color(pigment)
	st.set_uv(Vector2.ZERO)
	st.add_vertex(a)
	st.add_vertex(b)
	st.set_uv(Vector2(1.,0.))
	st.add_vertex(c)
