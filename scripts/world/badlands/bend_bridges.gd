extends Node3D
## Concrete box girder crossings. Local Z follows the road grade.
const FACE := "pbr_concrete_light@weathered"
const EDGE := "pbr_concrete@dirty"
const JOINT := "pbr_rubber_black@aged"
const RAIL := "pbr_steel_galvanised@aged"
const RUST := "pbr_metal_painted_red@weathered"
const MARK := "pbr_metal_painted_yellow@weathered"
var mesh := MeshKit.new()
var body := StaticBody3D.new()

func _box(p: Vector3,size: Vector3) -> void:
	var hull := BoxShape3D.new()
	hull.size = size
	var view := CollisionShape3D.new()
	view.shape = hull
	view.position = p
	body.add_child(view)

func build(key: String, road: Dictionary) -> void:
	name = key
	add_child(body)
	body.set_meta("surface","concrete")
	var pts: Array = road.centreline_xyz
	var start := Vector3(pts[0][0],pts[0][1]+.152,pts[0][2])
	var end := Vector3(pts[-1][0],pts[-1][1]+.152,pts[-1][2])
	var direction := (end-start).normalized()
	var length := start.distance_to(end)
	var side := Vector3.UP.cross(direction).normalized()
	transform = Transform3D(Basis(side,direction.cross(side),direction),start)
	var width: float = road.width_m+2.8
	var count := 7 if key=="Freight bridge" else 4
	var span := length/count
	# Thin flange, inclined webs and thick soffit at each bearing.
	for i in count:
		var z := span*(i+.5)
		var shift := 3.15 if i==0 else -3.15 if i==count-1 else 0.
		mesh.box(FACE,Vector3(0,-.321,z+shift),Vector3(width,.404,span-.036-absf(shift)*2),.022)
		mesh.box(EDGE,Vector3(0,-1.09,z),Vector3(width*.52,1.36,span-.051),.045)
		for sign_x: float in [-1,1]:
			mesh.box(EDGE,Vector3(sign_x*width*.277,-1.057,z),Vector3(.358,1.592,span-.063),
				.032,Vector3(0,0,-sign_x*17.))
			mesh.box(EDGE,Vector3(sign_x*width*.472,-.193,z),Vector3(.148,.279,span-.03),.008)
			for j in 6:
				var seam_z := z+(j-2.5)*span/6.
				mesh.box(EDGE,Vector3(sign_x*width*.5,-.321,seam_z),Vector3(.009,.371,.023))
		if i:
			mesh.box(JOINT,Vector3(0,-.128,span*i),Vector3(width,.026,.044))
	_box(Vector3(0,-.47,length*.5),Vector3(width,.57,length-13.))
	for i in range(count+1):
		var z := i*span
		var cap := 4.55 if i in [0,count] else width*.375
		mesh.box(EDGE,Vector3(0,-2.3,z),Vector3(cap*2,.84,2.61),.044)
		for f: float in [-1,1]:
			mesh.box(JOINT,Vector3(f*1.61,-1.824,z),Vector3(.925,.158,1.18),.014)
			mesh.box(RAIL,Vector3(f*1.61,-1.745,z),Vector3(1.069,.037,1.34),.005)
		# Paired piers, round noses and flared shoulders under the cap.
		for x: float in [-1.73,1.73]:
			mesh.cyl(FACE,Vector3(x,-9.21,z),1.137,13.73,32)
			mesh.tube(FACE,Vector3(x,-4.12,z),Vector3(x,-2.66,z),1.138,1.63,32)
			for j in 6:
				mesh.cyl(EDGE,Vector3(x,-4.31-1.46*j,z),1.144,.039,32)
			_box(Vector3(x,-9.21,z),Vector3(1.92,13.73,1.95))
	for s: float in [-1,1]:
		var inset := 7.6
		var run := length-inset*2.
		var x: float = s*(width*.5-.254)
		mesh.box(FACE,Vector3(x,.026,length*.5),Vector3(.51,.317,run),.021)
		mesh.box(EDGE,Vector3(x,.193,length*.5),Vector3(.453,.057,run),.009)
		_box(Vector3(x,.421,length*.5),Vector3(.444,1.033,run))
		var posts := ceili(run/2.8)
		for i in range(posts+1):
			var z := inset+run*i/posts
			mesh.box(RAIL,Vector3(x,.238,z),Vector3(.21,.053,.296),.005)
			mesh.box(RAIL,Vector3(x,.577,z),Vector3(.092,.725,.096),.006)
			mesh.cyl(EDGE,Vector3(x-s*.058,.67,z),.022,.067,8,Vector3.RIGHT)
			if i%4==0:
				mesh.box(MARK,Vector3(x,.931,z),Vector3(.179,.113,.021),.004)
		for h: float in [.452,.698,.855]:
			mesh.box(RAIL,Vector3(x-s*.068,h,length*.5),Vector3(.073,.093,run),.009)
		for i in [0,1]:
			var end_z: float = inset if i==0 else length-inset
			mesh.box(RUST,Vector3(x,.42,end_z),Vector3(.455,1.095,.724),.06)
			for j in 4:
				mesh.box(MARK,Vector3(x,.113+j*.196,end_z+(.373 if i==1 else -.373)),Vector3(.436,.073,.014),.006,Vector3(0,0,s*21))
	var model := mesh.build_instance()
	add_child(model)
