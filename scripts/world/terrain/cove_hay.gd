extends RefCounted
## Six baked-in-memory variations. The plunger packs flakes along X.
## The two twine loops follow the compressed cross sections.
const PROFILE := [
	Vector2(0.00,1),Vector2(0.53,1),Vector2(0.83,0.98),Vector2(0.96,0.92),
	Vector2(1,0.77),Vector2(1,0.36),Vector2(1,0),Vector2(1,-0.36),
	Vector2(1,-0.77),Vector2(0.96,-0.92),Vector2(0.83,-0.98),Vector2(0.53,-1),
	Vector2(0,-1),Vector2(-0.53,-1),Vector2(-0.83,-0.98),Vector2(-0.96,-0.92),
	Vector2(-1,-0.77),Vector2(-1,-0.36),Vector2(-1,0),Vector2(-1,0.36),
	Vector2(-1,0.77),Vector2(-0.96,0.92),Vector2(-0.83,0.98),Vector2(-0.53,1)]
const SLICE := [-1.0,-0.955,-0.88,-0.75,-0.65,-0.59,-0.53,-0.38,-0.23,-0.13,0.0,0.17,0.34,0.53,0.59,0.65,0.74,0.9,0.965,1.0]
const FIBRE := Color("fffced")
const CORD := Color("755137")

static func _vertex(st: SurfaceTool, point: Vector3, tint: Color, uv: Vector2) -> void:
	st.set_color(tint)
	st.set_uv(uv)
	st.add_vertex(point)

static func build(loft: bool, variant: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 7193 + 127*variant + int(loft)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_size := Vector3(.548,.24,.332)
	var n := PROFILE.size()
	var rings: Array[PackedVector3Array] = []
	var cursor := 0
	for i in SLICE.size():
		var x: float = SLICE[i]
		var tie := i==5 or i==14
		var squeeze := 0.933 if tie else (0.858 if absf(x)==1 else random.randf_range(0.974,1.024))
		var row := PackedVector3Array()
		var shade := random.randf_range(0.61,1) if not tie else 0.63
		for j in n+1:
			var corner: Vector2 = PROFILE[j%n]
			var p := half_size*Vector3(x,corner.x*squeeze,corner.y*squeeze)
			p += Vector3(random.randf_range(-0.014,0.014),random.randf_range(-0.011,0.011),random.randf_range(-0.014,0.014))
			p.y = maxf(-half_size.y,p.y)
			if j==n:
				p = row[0]
			row.append(p)
			_vertex(st,p,FIBRE.darkened(1-shade),Vector2(1.1*p.x,3.0*j/n))
			if i<SLICE.size()-1 and j<n:
				for k in [0,1,n+1,1,n+2,n+1]:
					st.add_index(cursor+k)
			cursor += 1
		rings.append(row)
	# Tuck the cut faces in at the perimeter. Loose stems project from the ends.
	for s in [-1,1]:
		var row := rings[0 if s<0 else -1]
		var centre := Vector3(s*half_size.x,0,0)
		for j in n:
			for k in [j,j+1,-1] if s>0 else [j+1,j,-1]:
				var p := row[k] if k>=0 else centre
				_vertex(st,p,FIBRE.darkened(0.16),Vector2(p.z+0.21*p.y,p.y-0.21*p.z))
				st.add_index(cursor)
				cursor += 1
		for j in 140 if not loft else 55:
			var u := random.randf_range(-0.94,0.94)
			var v := random.randf_range(-0.95,0.95)
			var p := centre+Vector3(-0.028*s,half_size.y*u,half_size.z*v)
			var tip := p+Vector3(random.randf_range(0.041,0.095)*s,random.randf_range(-0.045,0.032),random.randf_range(-0.068,0.068))
			tip.y = maxf(-half_size.y,tip.y)
			var spread := Vector3(0,0.0026,random.randf_range(-0.004,0.004))
			var color := FIBRE.darkened(random.randf_range(0,0.32))
			for pos: Vector3 in [p-spread,p+spread,tip,tip,p+spread,p-spread]:
				st.set_smooth_group(-1)
				_vertex(st,pos,color,Vector2(pos.x,pos.y+pos.z))
				st.add_index(cursor)
				cursor += 1
	st.set_smooth_group(0)
	for i in [5,14]:
		for j in n+1:
			var p := rings[i][j]*Vector3(1,1.039,1.027)
			p.y = maxf(-half_size.y,p.y)
			for s in [-1,1]:
				_vertex(st,p+Vector3(0.004*s,0,0),CORD,Vector2(s*0.01,j*0.13))
			if j<n:
				for k in [0,2,1,1,2,3]:
					st.add_index(cursor+k)
			cursor += 2
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

# Loose leaves and broken stems collect along the feed rail, beneath the
# ladder and in the cracks of the cleared central passage. One near batch.
static func chaff() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 76114
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for nest in 85:
		var side := 1. if nest%2 else -1.
		var origin := Vector3(side*r.randf_range(2.37,6.6),0,r.randf_range(-8.,8.))
		if nest<25:
			origin.x = side*(2.79+.41*sin(nest))
		if nest<6:
			origin = Vector3(-2.82,0,4.72)
		for i in r.randi_range(52,158):
			var drift := Vector3(r.randfn(0,.36),0,r.randfn(0,.509))
			var p := origin+drift
			if absf(p.z)>9.16 or absf(p.x)>7.18:
				continue
			var a := r.randf()*TAU
			var tip := Vector3(sin(a),0,cos(a))*r.randf_range(.057,.276)
			var span := Vector3(tip.z,0,-tip.x).normalized()*r.randf_range(.002,.009)
			var tint := Color("fff3cd").darkened(r.randf_range(.04,.56))
			p.y = r.randf_range(.002,.009)
			var h := r.randf_range(.011,.064)*exp(-drift.length()*2.6)
			var knee := p+tip*.553+Vector3.UP*h+span*r.randf_range(-2.,2.)
			for v in [p-span,p+span,knee+span,knee+span,knee-span,p-span,knee-span,knee+span,p+tip]:
				_vertex(st,v,tint,Vector2(v.x,v.z))
	st.index()
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
