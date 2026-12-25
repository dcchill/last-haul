extends "res://scripts/world/terrain/cove_yard.gd"
## Single-span county bridge on the surveyed Road 17 alignment. The road
## mesh provides the running surface; the continuous concrete slab,
## bearings and steel parapets are built on the same profile.

const PROFILE := [
	Vector2(-4.25,.08),Vector2(-3.3,.08),Vector2(-3.3,-.04),
	Vector2(3.3,-.04),Vector2(3.3,.08),Vector2(4.25,.08),
	Vector2(4.25,-.34),Vector2(-4.25,-.34)
]

func install(ground: DemTerrain) -> void:
	var road := RoadNetwork.load_default().roads[17]
	if road.span.is_empty():
		return
	var points: PackedVector3Array = road.pts
	var first := int(road.span[0])
	var last := int(road.span[1])
	var center := (points[first]+points[last])*.5
	place(ground,"County highway bridge",Vector2(center.x,center.z),Vector2(4.25,10),0,{})
	position = center
	town = true
	var stations := PackedVector3Array()
	var sides := PackedVector3Array()
	for i in range(first,last+1):
		var tangent := points[i+1]-points[i-1]
		var side := Vector3(-tangent.z,0,tangent.x).normalized()
		stations.append(points[i]-center-Vector3.UP*.143)
		sides.append(side)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(finish("stone"))
	var chainage := 0.
	for i in stations.size()-1:
		var length := stations[i].distance_to(stations[i+1])
		for k in PROFILE.size():
			var a: Vector2 = PROFILE[k]
			var b: Vector2 = PROFILE[(k+1)%PROFILE.size()]
			var p := _section(stations[i],sides[i],a)
			var q := _section(stations[i+1],sides[i+1],a)
			var r := _section(stations[i+1],sides[i+1],b)
			var s := _section(stations[i],sides[i],b)
			_quad(st,[p,q,r,s],chainage,length,a.distance_to(b))
		chainage += length
		for sign_: float in [-1.,1.]:
			var a := stations[i]+sides[i]*2.55*sign_
			var b := stations[i+1]+sides[i+1]*2.55*sign_
			# Rolled I-section: narrow web between broad bearing flanges.
			beam("slate",a-Vector3.UP*.49,b-Vector3.UP*.49,.22,.21)
			beam("iron",a-Vector3.UP*.36,b-Vector3.UP*.36,.36,.12)
			beam("iron",a-Vector3.UP*.62,b-Vector3.UP*.62,.36,.12)
			var rail_a := stations[i]+sides[i]*4.12*sign_
			var rail_b := stations[i+1]+sides[i+1]*4.12*sign_
			for h: float in [.46,.78,1.10]:
				tube("zinc",rail_a+Vector3.UP*h,rail_b+Vector3.UP*h,.035,-1.,12)
			var axes := Basis(Quaternion(Vector3.BACK,(rail_b-rail_a).normalized()))
			solid("metal",(rail_a+rail_b)*.5+Vector3.UP*.61,Vector3(.14,1.07,rail_a.distance_to(rail_b)),axes)
			for j in ceili(length/2.2):
				var post := rail_a.lerp(rail_b,float(j)/ceili(length/2.2))
				_post(post)
	# The end bearings and walls meet both surveyed banks. Deck ends
	# remain open to the public roadway and the shallow pedestrian strips.
	for i: int in [0,stations.size()-1]:
		var p := stations[i]
		var side := sides[i]
		var axes := Basis(side,Vector3.UP,side.cross(Vector3.UP))
		var top := p.y-.35
		var bottom := minf(terrain.height_at(p.x+center.x,p.z+center.z)-center.y-.85,top-.8)
		box("basalt",p.x,(top+bottom)*.5,p.z,8.5,top-bottom,.95,true,axes)
		for sign_: float in [-1.,1.]:
			var at := p+side*sign_*2.55-Vector3.UP*.63
			box("rubber",at.x,at.y,at.z,.62,.12,.55,false,axes)
			if i==stations.size()-1:
				_post(p+side*sign_*4.12)
		# Narrow steel expansion strip, flush with the asphalt.
		var joint := p-Vector3.UP*.005
		box("iron",joint.x,joint.y,joint.z,6.6,.012,.08,false,axes)
	st.generate_normals()
	st.generate_tangents()
	var mesh := st.commit()
	var slab := MeshInstance3D.new()
	slab.mesh = mesh
	add_child(slab)
	DistanceFade.settle(slab,640,40)
	var body := StaticBody3D.new()
	body.set_meta("surface","concrete")
	add_child(body)
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)
	flush()
	ground.reserve_plot(Rect2(-2310,430,24,32),true)


func _section(at: Vector3,side: Vector3,p: Vector2) -> Vector3:
	return at+side*p.x+Vector3.UP*p.y


func _quad(st: SurfaceTool,p: Array,along: float,length: float,width: float) -> void:
	var uv := [Vector2(along,0),Vector2(along+length,0),
		Vector2(along+length,width),Vector2(along,width)]
	for i: int in [0,1,2,0,2,3]:
		st.set_uv(uv[i]*.45)
		st.add_vertex(p[i])


func _post(at: Vector3) -> void:
	tube("zinc",at+Vector3.UP*.06,at+Vector3.UP*1.15,.052,-1.,12)
	box("iron",at.x,at.y+.10,at.z,.18,.035,.18)
	for u: float in [-.058,.058]:
		for v: float in [-.058,.058]:
			tube("iron",at+Vector3(u,.11,v),at+Vector3(u,.14,v),.014,-1.,8)
