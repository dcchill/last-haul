extends "res://scripts/world/terrain/school/building.gd"

const FLAT := Basis(Vector3.RIGHT,-PI/2)
var _profiles := {}

# Rolled or machined edge on exposed stock. The middle of each face remains
# planar. Corner normals run radially from the inset inner block.
func stock(key: String,p: Vector3,size: Vector3,r: float,rot := Basis.IDENTITY) -> void:
	var id := Vector4(size.x,size.y,size.z,r)
	if not _profiles.has(id):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var inner := size*0.5-Vector3.ONE*r
		for n in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
			var u: Vector3 = Vector3.RIGHT if n.x==0 else Vector3.BACK
			var v: Vector3 = n.cross(u)
			var start := Vector2(absf(u.dot(inner)),absf(v.dot(inner)))
			var base: Vector3 = inner*n
			for ix in 3:
				for iy in 3:
					for offset in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
						var j: int = ix+offset.x
						var k: int = iy+offset.y
						var normal: Vector3 = (n+u*[-1,0,0,1][j]+v*[-1,0,0,1][k]).normalized()
						var uv := Vector2(start.x*signf(j-1.5),start.y*signf(k-1.5))
						st.set_normal(normal)
						st.set_uv(uv+Vector2(j,k)*r)
						st.add_vertex(base+u*uv.x+v*uv.y+normal*r)
		st.index()
		st.generate_tangents()
		_profiles[id] = st.commit()
	emit(key,_profiles[id],p,Vector3.ONE,rot)

# UV plates share one print sheet. Mesh strips can bow between tension points.
func print_face(slot: int,p: Vector3,width: float,height: float,rot := Basis.IDENTITY,fold := 0.0) -> void:
	var key := "school_ink" if slot!=3 else "school_screen"
	if slot in [8,9,13]:
		key = "school_stain"
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load("res://assets/terrain/cove/school/print.png")
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if key=="school_stain" else BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.42
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.84
		if slot==3:
			mat.roughness = 0.61
			mat.emission_enabled = true
			mat.emission_texture = mat.albedo_texture
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			mat.emission = Color.WHITE
			mat.emission_energy_multiplier = 0.28
		materials[key] = mat
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 32 if fold>0 else 1
	for i in steps:
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var u: float = (i+corner.x)/steps
			var t: float = corner.y
			var phase := 11*u+1.4*sin(u*5)+t*0.39
			var ripple := fold*u*sin(phase)
			st.set_uv((Vector2(slot%4,floori(slot/4.0))+Vector2(u,t)*0.993+Vector2.ONE*0.0035)*0.25)
			st.set_normal(Vector3(-fold*u*11*cos(phase)/width,0,1).normalized())
			st.add_vertex(Vector3((u-0.5)*width,(0.5-t)*height-fold*u*1.25,ripple))
	st.index()
	st.generate_tangents()
	emit(key,st.commit(),p,Vector3.ONE,rot)

func notice(x: float,z: float,yaw: float,slot: int,width := 1.8,height := 1.06) -> void:
	var rot := Basis(Vector3.UP,yaw)
	var p := Vector3(x,1.79,z)
	stock("aged",p,Vector3(width+0.09,height+0.09,0.064),0.008,rot)
	print_face(slot,p+rot.z*0.035,width,height,rot)
	if slot==6:
		emit("oak",cube,p+rot.z*0.076-Vector3.UP*height*0.51,Vector3(width,0.043,0.137),rot)
		emit("tar",cube,p+rot.z*0.078+rot.x*0.52-Vector3.UP*(height*0.51-0.048),Vector3(0.18,0.047,0.084),rot)
	if slot==11:
		for i in 3:
			var sheet := p+rot.x*(width*0.28-0.29*i)+Vector3.UP*(-0.21+rng.randf_range(-0.09,0.07))
			print_face(4,sheet+rot.z*0.041,0.237,0.296,rot*Basis(Vector3.BACK,rng.randf_range(-0.12,0.12)))
			var pin := sheet+Vector3.UP*0.12+rot.z*0.043
			tube("oxide",pin,pin+rot.z*0.013,0.012)

func rug(x: float,z: float,width: float,depth: float) -> void:
	box("duck",x,0.005,z,width,0.009,depth)
	print_face(7,Vector3(x,0.012,z),width,depth,FLAT)

func trunk(x: float,y: float,z: float,paint := "farm_sage") -> void:
	var p := Vector3(x,y,z)
	solid("metal",p+Vector3.UP*0.22,Vector3(0.93,0.44,0.535))
	stock(paint,p+Vector3.UP*0.176,Vector3(0.92,0.34,0.53),0.024)
	stock("rubber",p+Vector3.UP*0.347,Vector3(0.913,0.012,0.519),0.004)
	stock(paint,p+Vector3.UP*0.396,Vector3(0.928,0.087,0.532),0.013)
	for s in [-1,1]:
		var a := p+Vector3(s*0.317,0.22,0)
		stock("iron",a,Vector3(0.049,0.439,0.549),0.008)
		box("zinc",a.x,y+0.313,z+0.282,0.065,0.129,0.022)
		box("iron",a.x,y+0.295,z+0.301,0.035,0.078,0.021)
		var grab := a+Vector3(s*0.152,0,0)
		conduit("iron",[grab-Vector3.BACK*0.091,grab-Vector3.BACK*0.091+Vector3.DOWN*0.083,
			grab+Vector3.BACK*0.091+Vector3.DOWN*0.083,grab+Vector3.BACK*0.091],0.012)
		for dy in [0.051,0.402]:
			box("zinc",x+s*0.435,y+dy,z+0.265,0.051,0.061,0.009)
		tube("rust",a+Vector3(0.007,0.121,0.293),a+Vector3(0.007,0.121,0.298),0.009)
	print_face(14,p+Vector3(0,0.185,0.268),0.212,0.11)

func terminal(p: Vector3,yaw := 0.0) -> void:
	var rot := Basis(Vector3.UP,yaw)
	var shell := rot*Basis(Vector3.RIGHT,-0.21)
	var screen := p+Vector3.UP*0.202
	stock("rubber",screen,Vector3(0.454,0.324,0.058),0.017,shell)
	stock("iron",screen+shell.z*0.032,Vector3(0.412,0.265,0.015),0.005,shell)
	print_face(3,screen+shell.z*0.042,0.371,0.229,shell)
	stock("slate",p+rot*Vector3(0,0.023,0.106),Vector3(0.456,0.046,0.356),0.009,rot)
	for i in 5:
		emit("rubber",cube,p+rot*Vector3(0,0.052,0.082+i*0.032),Vector3(0.392,0.016,0.023),rot)
	for s in [-1,1]:
		for h in [-1,1]:
			var bolt := screen+shell*Vector3(0.205*s,0.134*h,0.029)
			tube("zinc",bolt,bolt+shell.z*0.005,0.006)
	conduit("rubber",[p-rot.x*0.202+Vector3.UP*0.02,p-rot.x*0.31+Vector3.UP*0.014,
		p-rot.x*0.33-rot.z*0.14+Vector3.UP*0.012,p-rot.x*0.61-rot.z*0.109+Vector3.UP*0.012],0.006)

func table(x: float,z: float,width: float,depth: float,height: float,key := "oak") -> void:
	var p := Vector3(x,height,z)
	stock(key,p-Vector3.UP*0.029,Vector3(width,0.058,depth),0.008)
	solid("wood",p*Vector3(1,0.5,1),Vector3(width,height,depth))
	for s in [-1,1]:
		var a: float = x+s*(width/2-0.16)
		var off := depth/2-0.086
		conduit("iron",[Vector3(a,0.012,z-off),Vector3(a,height-0.082,z-off),
			Vector3(a,height-0.082,z+off),Vector3(a,0.012,z+off)],0.033)
		for t in [-1,1]:
			tube("rubber",Vector3(a,0,z+t*off),Vector3(a,0.056,z+t*off),0.038)
			box("iron",a,height-0.063,z+t*off,0.187,0.014,0.096)
		box("aged" if key=="oak" else "iron",x,height-0.104,z+s*off,width-0.34,0.098,0.034)

func desk(x: float,z: float,yaw := 0.0) -> void:
	var rot := Basis(Vector3.UP,yaw)
	var p := Vector3(x,0,z)
	table(x,z,2.31,0.932,0.81,"board")
	for s in [-1,1]:
		var a: Vector3 = p+rot.x*0.771*s
		stock("slate",a+Vector3.UP*0.39,Vector3(0.414,0.722,0.652),0.009)
		for i in 3:
			var b := a+rot.z*0.337+Vector3.UP*(0.192+i*0.221)
			stock("tin",b,Vector3(0.397,0.21,0.036),0.006)
			conduit("zinc",[b-rot.x*0.075,b-rot.x*0.075+rot.z*0.071,b+rot.x*0.075+rot.z*0.071,b+rot.x*0.075],0.01)
	terminal(p+Vector3.UP*0.81-rot.z*0.093,yaw)
	print_face(4,p+rot*Vector3(0.586,0.813,0.194),0.228,0.284,rot*FLAT*Basis(Vector3.BACK,0.17))
	var mug := p+rot*Vector3(-0.758,0.81,0.076)
	prop("+chipped_ceramic_mug",mug.x,mug.y,mug.z,0,false)
	var pen := p+rot*Vector3(0.764,0.822,0.228)
	tube("gold",pen,pen+rot*Vector3(0.024,0,-0.156),0.007)
	var chair := p+rot.z*0.939
	prop("chair",chair.x,0,chair.z,yaw+PI+0.12)
	var radio := p+rot*Vector3(0.874,0.81,-0.188)
	prop("+portable_radio",radio.x,radio.y,radio.z,yaw-0.19,false)

func shelves(x: float,z: float,books: bool,yaw := 0.0) -> void:
	var rot := Basis(Vector3.UP,yaw)
	var p := Vector3(x,0,z)
	var wood := "aged" if books else "slate"
	solid("wood" if books else "metal",p+Vector3.UP,Vector3(1.82,2,0.47),rot)
	for i in 6:
		var floor_y := 0.082+i*0.371
		stock(wood,p+Vector3.UP*(floor_y-0.019),Vector3(1.82,0.038,0.463),0.005,rot)
		if i==5:
			continue
		var left := -0.842
		for j in (24 if books else 4):
			var width := rng.randf_range(0.038,0.093) if books else rng.randf_range(0.32,0.43)
			var height := rng.randf_range(0.228,0.32)
			if left+width>0.853:
				break
			var q := p+rot*Vector3(left+width/2,floor_y+height/2,rng.randf_range(-0.045,0.002))
			var tint: String = ["oak","tar","red","sage","slate","straw","green"][rng.randi()%7] if books else "straw"
			if (j+i)%9!=2:
				emit(tint,cube,q,Vector3(width-0.003,height,0.269 if books else 0.35),rot)
				if books:
					emit("duck",cube,q+rot*Vector3(0,height*0.24,0.135),Vector3(width-0.009,0.027,0.004),rot)
				else:
					print_face(14,q+rot.z*0.178,0.144,0.08,rot)
					emit("aged",cube,q+rot.z*0.176,Vector3(width-0.003,0.019,0.004),rot)
			left += width
	for s in [-1,1]:
		emit(wood,cube,p+rot*Vector3(s*0.892,0.982,0),Vector3(0.052,1.964,0.482),rot)
	emit(wood,cube,p+rot*Vector3(0,0.961,-0.229),Vector3(1.77,1.91,0.016),rot)

func pot(x: float,z: float) -> void:
	var p := Vector3(x,0,z)
	tube("oxide",p,p+Vector3.UP*0.33,0.117,0.208)
	tube("aged",p+Vector3.UP*0.33,p+Vector3.UP*0.391,0.227)
	tube("earth",p+Vector3.UP*0.39,p+Vector3.UP*0.393,0.207)
	if not materials.has("school_fern"):
		var leaf := StandardMaterial3D.new()
		leaf.albedo_texture = load("res://assets/terrain/cove/fern.png")
		leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
		leaf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		leaf.alpha_scissor_threshold = 0.45
		materials.school_fern = leaf
	var fern := SurfaceTool.new()
	fern.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var axis := Basis(Vector3.UP,2.4*i)
		var reach := rng.randf_range(0.227,0.519)
		for j in 6:
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var t: float = (j+corner.y)/6.0
				var across: float = (0.5-corner.x)*0.189
				fern.set_normal(axis*Vector3(0.74-t,1,0).normalized())
				fern.set_uv(Vector2(corner.x,1-t))
				fern.add_vertex(axis*Vector3(t*reach,t*(1.24-reach-0.596*t),across))
	fern.index()
	fern.generate_tangents()
	emit("school_fern",fern.commit(),p+Vector3.UP*0.362,Vector3.ONE,Basis.IDENTITY)
