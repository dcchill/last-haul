extends RefCounted
## The inverter and flood cabinet both receive a buried last drop. Only
## the exposed rural span uses the treated timber line. No new reward.
const Street := preload("res://scripts/world/badlands/street.gd")
const TIMBER := "pbr_wood_pine@silvered"
const ZINC := "pbr_steel_galvanised@weathered"
const BAND := "pbr_steel_dark@aged"
const GLASS := "pbr_metal_painted_beige@aged"
const RUBBER := "pbr_rubber_black@dirty"
const MARK := "pbr_metal_painted_yellow@weathered"

static func install(host: Node3D, poles: Array) -> void:
	var last := PackedVector3Array()
	var m := MeshKit.new()
	var stock := _stock()
	for i in poles.size():
		var spec: Array = poles[i]
		var p := Vector3(spec[0],spec[1],spec[2])
		var is_end := i==0 or i==poles.size()-1
		m.push_at(p,Vector3(0,spec[3],0))
		var post := MeshInstance3D.new()
		post.mesh = stock
		post.transform = m.xform
		post.visibility_range_end = 1100.
		host.add_child(post)
		m.cyl(BAND,Vector3.UP*10.674,.13,.042,16)
		m.box(TIMBER,Vector3(0,9.93,0),Vector3(.18,.21,3.52),.012)
		for side in [-1,1]:
			m.tube(ZINC,Vector3(0,9.07,0),Vector3(0,9.89,1.21*side),.025)
			m.cyl(BAND,Vector3(.096,9.93,1.21*side),.04,.03,8,Vector3.RIGHT)
		for y in [9.12,9.35,9.81,10.06]:
			m.cyl(BAND,Vector3.UP*y,.144,.046,16)
		var ends := PackedVector3Array()
		for z in [-1.49,0.,1.49]:
			var h := 10.71 if z==0. else 10.04
			m.cyl(BAND,Vector3(0,h+.06,z),.037,.18,10)
			for j in 4:
				m.cyl(GLASS,Vector3(0,h+.08+j*.068,z),.102-.008*j,.048,12)
			ends.append(m.xform*Vector3(0,h+.318,z))
			if is_end:
				var b := Vector3(.36,8.43,z*.127)
				m.tube(RUBBER,Vector3(0,h+.318,z),Vector3(.44,h-.15,z),.025)
				m.tube(RUBBER,Vector3(.44,h-.15,z),b,.025)
				m.tube(RUBBER,b,Vector3(.25,8.,0),.025)
		if is_end:
			m.cyl(ZINC,Vector3(.25,3.88,0),.069,8.39,14)
			for y in [.66,2.44,4.69,6.91,7.98]:
				m.cyl(BAND,Vector3(.25,y,0),.087,.054,14)
				m.box(ZINC,Vector3(.161,y,0),Vector3(.182,.054,.067),.005)
		# Identification band faces the service road.
		m.cyl(BAND,Vector3.UP*1.57,.203,.21,16)
		m.cyl(MARK,Vector3.UP*1.57,.206,.126,16)
		m.pop()
		Street.body(host,p,.35,.35,10.66,"wood")
		for cable in last.size():
			var a := last[cable]
			var b := ends[cable]
			var start := a
			for j in 12:
				var t := (j+1)/12.
				var end := a.lerp(b,t)-Vector3.UP*(a.distance_to(b)*.112*t*(1.-t))
				m.tube(RUBBER,start,end,.021,.021,6,false)
				start = end
		last = ends
		if i%8==7 or i==poles.size()-1:
			var span := m.build_instance()
			span.visibility_range_end = 815.
			span.visibility_range_end_margin = 64.
			host.add_child(span)
			m = MeshKit.new()

static func _stock() -> ArrayMesh:
	# Turn the pole with continuous normals and the long grain running up.
	# The bottom disappears below grade. A separate metal cap covers the top.
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		for corner: int in [0,2,1,2,3,1]:
			var u := (i+corner%2)/32.
			var upper := corner>=2
			var h := 10.66 if upper else -.45
			var normal := Vector3.RIGHT.rotated(Vector3.UP,TAU*u)
			s.set_uv(Vector2(u,h))
			s.set_normal(normal)
			s.add_vertex(normal*(.122 if upper else .197)+Vector3.UP*h)
	s.index()
	var mesh := s.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/world/badlands/line_timber.gdshader")
	mat.set_shader_parameter("grain",preload("res://assets/terrain/cove/pine.jpg"))
	mat.set_shader_parameter("fiber",preload("res://assets/terrain/cove/pine_n.jpg"))
	mesh.surface_set_material(0,mat)
	return mesh
