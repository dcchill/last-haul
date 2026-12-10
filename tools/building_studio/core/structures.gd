extends RefCounted
## Architectural members are explicit source elements; generated detail parts retain their source ID.
var parts: Array = []
var errors: Array = []
var source: Dictionary
var transform := Transform3D.IDENTITY

func build(elements: Array) -> Dictionary:
	parts=[]
	errors=[]
	for element: Dictionary in elements:
		source=element
		var params: Dictionary = element.parameters
		if not element.get("overrides",{}).is_empty():
			fail("Manual structural overrides are not implemented; edit the member dimensions/transform."); continue
		var valid := true
		for key in ["width","height","length","member","spacing"]:
			var value: Variant = params.get(key,{"width":0.3,"height":2.8,"length":3.0,"member":0.08,"spacing":0.18}[key])
			if not (value is int or value is float) or not is_finite(float(value)) or value<=0 or value>1000:
				fail(key+" must be a finite positive dimension <= 1000 m."); valid=false
		if not valid: continue
		var p: Array = element.transform.position
		var r: Array = element.transform.rotation_degrees
		transform=Transform3D(Basis.from_euler(Vector3(deg_to_rad(r[0]),deg_to_rad(r[1]),deg_to_rad(r[2]))),Vector3(p[0],p[1],p[2]))
		var width: float = params.get("width",0.3)
		var height: float = params.get("height",2.8)
		var length: float = params.get("length",3)
		var member: float = params.get("member",0.08)
		match element.kind:
			"column","support","downspout","pipe","conduit":
				part(Vector3(0,height/2,0),Vector3(width,height,width),"cylinder" if element.kind in ["downspout","pipe","conduit"] else "box")
			"beam","trim","baseboard","sill","fascia","soffit","gutter","parapet":
				part(Vector3(length/2,height/2,0),Vector3(length,height,width))
			"deck","porch","balcony","awning","landing":
				part(Vector3(length/2,-height/2,0),Vector3(length,height,width),"box","floor")
			"railing":
				var spacing: float = params.get("spacing",0.18)
				var count := ceili(length/spacing)
				if count>2048 or height<=2*member: fail("Railing needs height > twice its member size and at most 2048 bays."); continue
				part(Vector3(length/2,height-member/2,0),Vector3(length,member,member))
				part(Vector3(length/2,member/2,0),Vector3(length,member,member))
				for i in count+1: part(Vector3(length*i/count,height/2,0),Vector3(member,height,member))
			"truss":
				if height<=member or length<=member: fail("Truss span/rise must exceed its member size."); continue
				line(Vector3.ZERO,Vector3(length,0,0),member)
				line(Vector3.ZERO,Vector3(length/2,height,0),member)
				line(Vector3(length,0,0),Vector3(length/2,height,0),member)
				line(Vector3(length/2,0,0),Vector3(length/2,height,0),member)
			"vent":
				if length<=2*member or height<=2*member: fail("Vent dimensions must exceed twice the frame member."); continue
				part(Vector3(length/2,member/2,0),Vector3(length,member,width))
				part(Vector3(length/2,height-member/2,0),Vector3(length,member,width))
				for x in [member/2,length-member/2]: part(Vector3(x,height/2,0),Vector3(member,height,width))
				var count := mini(64,maxi(1,ceili(height/0.15)))
				for i in range(1,count): part(Vector3(length/2,height*i/count,0),Vector3(length-2*member,member,width))
			_: fail("Unsupported structural kind: "+element.kind)
	return {"ok":errors.is_empty(),"errors":errors,"parts":parts}

func fail(message: String) -> void:
	errors.append({"path":source.id,"code":"structure","message":message})

func part(center: Vector3, size: Vector3, shape := "box", role := "structure", basis := Basis.IDENTITY) -> void:
	parts.append({"element":source,"transform":transform*Transform3D(basis,center),"size":size,"shape":shape,"role":role})

func line(a: Vector3, b: Vector3, width: float) -> void:
	var x := (b-a).normalized()
	var z := x.cross(Vector3.UP).normalized()
	var y := z.cross(x).normalized()
	part((a+b)/2,Vector3(a.distance_to(b),width,width),"box","structure",Basis(x,y,z))
