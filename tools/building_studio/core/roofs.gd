extends RefCounted
## Roof top facets; thickness is applied to each facet without filling the attic.
var errors: Array = []
var facets: Array = []
var origin := Vector2.ZERO
var u := Vector2.RIGHT
var v := Vector2.DOWN
var base := 0.0

func fail(id: String, message: String) -> void:
	errors.append({"path":id,"code":"roof","message":message})

func _face(points: Array) -> void:
	var result := PackedVector3Array()
	for p: Vector3 in points:
		var xz := origin+u*p.x+v*p.z
		var point := Vector3(xz.x,base+p.y,xz.y)
		if result.is_empty() or result[-1].distance_to(point)>0.00001: result.append(point)
	if result.size()>2 and result[0].distance_to(result[-1])<0.00001: result.remove_at(result.size()-1)
	if result.size()>=3: facets.append(result)

func build(roof: Dictionary, elevation: float) -> Dictionary:
	errors=[]
	facets=[]
	var params: Dictionary = roof.parameters
	for key in ["pitch","overhang","ridge_fraction","lower_pitch"]:
		var value: Variant = params.get(key,{"pitch":18.0,"overhang":0.35,"ridge_fraction":0.5,"lower_pitch":60.0}[key])
		if not (value is int or value is float) or not is_finite(float(value)):
			fail(roof.id,key+" must be a finite number.")
	if not errors.is_empty(): return {"ok":false,"errors":errors}
	var pitch: float = params.get("pitch",18)
	var overhang: float = params.get("overhang",0.35)
	var ridge: float = params.get("ridge_fraction",0.5)
	var lower_pitch: float = params.get("lower_pitch",60)
	if pitch<=0 or pitch>=60 or overhang<0 or overhang>2 or ridge<=0.1 or ridge>=0.9 or lower_pitch<=0 or lower_pitch>=80:
		fail(roof.id,"Pitch must be 0-60 degrees, lower pitch 0-80, overhang 0-2 m and ridge fraction 0.1-0.9 (exclusive angle/ridge limits).")
		return {"ok":false,"errors":errors}
	if not roof.get("overrides",{}).is_empty():
		_manual(roof)
		return {"ok":errors.is_empty(),"errors":errors,"facets":facets}
	var p := PackedVector2Array()
	for q: Array in roof.polygon: p.append(Vector2(q[0],q[1]))
	if p.size()!=4:
		fail(roof.id,"Automatic roofs need a rectangular footprint; use manual vertex/face overrides for other plans.")
		return {"ok":false,"errors":errors}
	u=(p[1]-p[0]).normalized()
	v=(p[3]-p[0]).normalized()
	var x := p[0].distance_to(p[1])+2*overhang
	var z := p[0].distance_to(p[3])+2*overhang
	if absf(u.dot(v))>0.00001 or p[2].distance_to(p[1]+p[3]-p[0])>0.00001 or x<=0 or z<=0:
		fail(roof.id,"Footprint must be a rectangle with distinct ordered corners.")
		return {"ok":false,"errors":errors}
	origin=p[0]-(u+v)*overhang
	base=elevation+0.22
	var r := z*ridge
	var h := minf(r,z-r)*tan(deg_to_rad(pitch))
	var a := Vector3(0,0,0)
	var b := Vector3(x,0,0)
	var c := Vector3(x,0,z)
	var d := Vector3(0,0,z)
	match roof.kind:
		"flat": _face([a,b,c,d])
		"shed":
			c.y=z*tan(deg_to_rad(pitch)); d.y=c.y
			_face([a,b,c,d])
		"gable":
			_face([a,b,Vector3(x,h,r),Vector3(0,h,r)])
			_face([Vector3(0,h,r),Vector3(x,h,r),c,d])
		"butterfly":
			a.y=h; b.y=h; c.y=h; d.y=h
			_face([a,b,Vector3(x,0,r),Vector3(0,0,r)])
			_face([Vector3(0,0,r),Vector3(x,0,r),c,d])
		"gambrel":
			var lower_run := minf(r,z-r)*0.5
			var knee := lower_run*tan(deg_to_rad(lower_pitch))
			h=knee+lower_run*tan(deg_to_rad(pitch))
			_face([a,b,Vector3(x,knee,lower_run),Vector3(0,knee,lower_run)])
			_face([Vector3(0,knee,lower_run),Vector3(x,knee,lower_run),Vector3(x,h,r),Vector3(0,h,r)])
			_face([Vector3(0,h,r),Vector3(x,h,r),Vector3(x,knee,z-lower_run),Vector3(0,knee,z-lower_run)])
			_face([Vector3(0,knee,z-lower_run),Vector3(x,knee,z-lower_run),c,d])
		"hip":
			var inset := minf(x,z)*0.5
			h=inset*tan(deg_to_rad(pitch))
			var left := Vector3(inset,h,z/2) if x>=z else Vector3(x/2,h,inset)
			var right := Vector3(x-inset,h,z/2) if x>=z else Vector3(x/2,h,z-inset)
			if x>=z:
				_face([a,b,right,left]); _face([b,c,right]); _face([c,d,left,right]); _face([d,a,left])
			else:
				_face([a,b,left]); _face([b,c,right,left]); _face([c,d,right]); _face([d,a,left,right])
		_:
			fail(roof.id,"Unknown roof family: "+roof.kind)
	return {"ok":errors.is_empty(),"errors":errors,"facets":facets}

func _manual(roof: Dictionary) -> void:
	var data: Dictionary = roof.overrides
	if data.keys().any(func(key): return key not in ["vertices","faces"]) or not data.get("vertices") is Array or not data.get("faces") is Array:
		fail(roof.id,"Manual roofs need only vertices [[world x,y,z],...] and faces [[vertex indices],...].")
		return
	var points := PackedVector3Array()
	for point: Variant in data.vertices:
		if not point is Array or point.size()!=3 or point.any(func(n): return not (n is int or n is float) or not is_finite(float(n))):
			fail(roof.id,"Manual roof vertex must contain three finite numbers."); return
		points.append(Vector3(point[0],point[1],point[2]))
	if data.faces.is_empty(): fail(roof.id,"Manual roof needs at least one face.")
	for face: Variant in data.faces:
		if not face is Array or face.size()<3 or face.any(func(i): return not (i is int or i is float) or float(i)!=floorf(float(i)) or i<0 or i>=points.size()):
			fail(roof.id,"Manual face needs at least three valid integer vertex indices."); return
		var polygon := PackedVector3Array()
		var projected := PackedVector2Array()
		for i in face: polygon.append(points[int(i)]); projected.append(Vector2(points[int(i)].x,points[int(i)].z))
		var normal := (polygon[1]-polygon[0]).cross(polygon[2]-polygon[0]).normalized()
		if absf(normal.y)<0.17 or Geometry2D.triangulate_polygon(projected).is_empty():
			fail(roof.id,"Roof face is degenerate, vertical, self-crossing or steeper than 80 degrees."); continue
		if Array(polygon).any(func(p): return absf(normal.dot(p-polygon[0]))>0.001):
			fail(roof.id,"Manual roof faces must be planar; split this face at a ridge/valley."); continue
		facets.append(polygon)
