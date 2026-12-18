extends SceneTree
## Compile the Blender fragments and tapered growths once. No vertex work in a raid.
const PALETTE := {"rubble":"8d8170","plaster":"bfb7a1","glass":"7b9995","spall":"776d5e",
	"splinter":"aa8055","root":"574332","vine":"3e4e24","icicle":"b5ced3","rebar":"743b27","leaves":"956b39"}
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://addons/peds/library/fragments.json"))
	var lib := Resource.new()
	var all := {}
	for kind in PALETTE:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(PALETTE[kind])
		mat.vertex_color_use_as_albedo = true
		mat.roughness = .86
		if kind in ["leaves","vine"]:
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if kind in ["icicle","glass"]:
			mat.roughness = .15
			mat.metallic_specular = .8
		if kind=="rebar":
			mat.metallic = .48
		for variant in 3:
			rng.seed = hash([kind,variant])
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_material(mat)
			st.set_smooth_group(-1)
			if kind in source:
				var raw: Dictionary = source[kind][variant]
				for tri in raw.triangles:
					var brightness := rng.randf_range(.62,1.13)
					for i in tri:
						var v: Array = raw.positions[int(i)]
						st.set_color(Color.WHITE*brightness)
						st.add_vertex(Vector3(v[0],v[1],v[2]))
			elif kind=="leaves":
				for i in 7:
					leaf(st,Vector3(rng.randf_range(-.055,.055),rng.randf_range(-.05,.05),.001),rng.randf()*TAU)
			elif kind=="icicle":
				for i in 3:
					tube(st,Vector3((i-1)*.018,0,0),Vector3(.002,.003,rng.randf_range(.09,.23)),.009,.0007)
			elif kind=="rebar":
				tube(st,Vector3(0,-.096,.006),Vector3(0,.096,.006),.005,.005)
				for j in range(-7,8):
					tube(st,Vector3(0,j*.012,.006),Vector3(0,j*.012+.002,.006),.006,.006)
			else:
				var last := Vector3(0,-.18,.004)
				for i in 12:
					var p := Vector3(sin(i*.88)*.026,-.15+i*.03,.005)
					tube(st,last,p,.004-i*.00024,.0038-i*.00024)
					var tip := p+Vector3((1 if i%2 else -1)*rng.randf_range(.03,.09),.028,0)
					tube(st,p,tip,.0018,.0007)
					if kind=="vine":
						leaf(st,tip)
					last = p
			st.generate_normals()
			st.index()
			all[kind+str(variant)] = st.commit()
	lib.set_meta("meshes",all)
	quit(ResourceSaver.save(lib,"res://addons/peds/library/details.res",ResourceSaver.FLAG_COMPRESS))

func tube(st: SurfaceTool, a: Vector3,b: Vector3,r: float,s: float) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Vector3.RIGHT if absf(axis.x)<.95 else Vector3.UP).normalized()
	for i in 10:
		var v := side.rotated(axis,i*TAU/10)
		var w := side.rotated(axis,(i+1)*TAU/10)
		st.set_color(Color.WHITE*rng.randf_range(.64,1))
		for point in [a+v*r,b+v*s,a+w*r,a+w*r,b+v*s,b+w*s,a,a+v*r,a+w*r,b,b+w*s,b+v*s]:
			st.add_vertex(point)

func leaf(st: SurfaceTool, p: Vector3, angle: float=0.) -> void:
	var t := Vector3(.003,.032,.009)
	var l := Vector3(-.012,.014,.002)
	var r := Vector3(.011,.013,.002)
	var m := Vector3(0,.015,.009)
	for v in [Vector3.ZERO,l,m,l,t,m,t,r,m,r,Vector3.ZERO,m]:
		st.set_color(Color(.82,1,.73)*rng.randf_range(.65,1))
		st.add_vertex(p+v.rotated(Vector3.BACK,angle))
