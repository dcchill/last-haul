extends RefCounted
## City-only ironwork. Keep the pole colliders and the visible utility castings
## on the world-space transforms baked from triangles, including crossfall.
const DARK := "pbr_steel_blued@aged"
const IRON := "pbr_steel_dark"
const TRIM := "pbr_stainless_brushed"
const ENAMEL := "pbr_metal_painted_yellow@aged"
const BLACK := "pbr_plastic_black"


static func cover() -> ArrayMesh:
	var m := MeshKit.new()
	m.tube(IRON,Vector3.DOWN*.045,Vector3.UP*.012,.377,.357,40)
	m.cyl(DARK,Vector3.UP*.013,.339,.009,40)
	m.cyl(IRON,Vector3.UP*.018,.315,.005,40)
	for i in range(-5,6):
		var x := i*.052
		var length := 2*sqrt(.303*.303 - x*x)
		m.box(DARK,Vector3(x,.020,0),Vector3(.016,.006,length),.002)
	for side: int in [-1,1]:
		m.box(BLACK,Vector3(0,.024,side*.259),Vector3(.073,.003,.022))
	return m.build()


static func drain() -> ArrayMesh:
	var m := MeshKit.new()
	m.box(IRON,Vector3(0,-.022,0),Vector3(.823,.067,.44),.009)
	m.box(BLACK,Vector3(0,.012,0),Vector3(.771,.004,.381))
	for i in range(-7,8):
		m.box(DARK,Vector3(i*.05,.016,0),Vector3(.03,.012,.398),.004)
	m.box(IRON,Vector3(0,.016,.012),Vector3(.811,.012,.031),.003)
	for end: int in [-1,1]:
		for side: int in [-1,1]:
			m.cyl(DARK,Vector3(.397*side,.014,.191*end),.009,.006,8)
	return m.build()


static func signal_head() -> ArrayMesh:
	var m := MeshKit.new()
	# Powered down. A cast pedestal, service access and call button, with
	# the lamp behind a short weather visor aimed across the actual crossing.
	m.tube(IRON,Vector3.DOWN*.15,Vector3.UP*.12,.211,.187,24)
	m.tube(DARK,Vector3.UP*.12,Vector3.UP*.52,.163,.12,24)
	m.tube(IRON,Vector3.UP*.5,Vector3.UP*3.45,.081,.068,24)
	for h in [.135,.47,.535,1.034,2.566,3.192,3.43]:
		m.cyl(DARK,Vector3.UP*h,.171 if h<.53 else .093,.033,24)
	m.box(ENAMEL, Vector3(0,1.1,.092),Vector3(.147,.231,.084),.012)
	m.cyl(BLACK, Vector3(0,1.09,.135),.046,.015,18,Vector3.BACK)
	m.cyl(TRIM, Vector3(0,1.09,.151),.034,.018,18,Vector3.BACK)
	for h in [2.566,3.192]:
		m.cyl(IRON,Vector3(.18,h,0),.026,.315,14,Vector3.RIGHT)
		m.cyl(DARK,Vector3(.33,lerpf(h,2.879,.19),0),.044,.147,16)
	m.box(ENAMEL,Vector3(.329,2.879,0),Vector3(.446,.453,.216),.024)
	m.box(DARK,Vector3(.329,2.879,.119),Vector3(.423,.427,.052),.013)
	m.box(BLACK,Vector3(.329,2.879,.149),Vector3(.377,.38,.012),.009)
	m.box(ENAMEL,Vector3(.329,3.09,.201),Vector3(.438,.017,.174),.005)
	for side: int in [-1,1]:
		var x := .329 + .202*side
		m.box(IRON,Vector3(x,2.873,.19),Vector3(.014,.427,.139),.004)
		for h in [2.731,3.026]:
			m.cyl(TRIM,Vector3(x,h,.061),.014,.064,12)
	for i in 4:
		var x := .288 + .027*i
		m.box(IRON,Vector3(x,2.916,.157),Vector3(.021,.134-.018*absf(i-1),.004))
	m.box(IRON,Vector3(.329,2.818,.157),Vector3(.118,.075,.004))
	m.box(IRON,Vector3(.246,2.848,.157),Vector3(.024,.093,.004),0.,Vector3(0,0,32.))
	return m.build()


static func install(city: Node3D, fixtures: Array) -> bool:
	var meshes := {"drain":drain(),"cover":cover(),"signal":signal_head()}
	var batches := {}
	for row: Array in fixtures:
		var key: String = row[0]
		if key not in meshes:
			return false
		var p := Vector3(row[1],row[2],row[3])
		var turn := Basis(Vector3.UP,row[4])
		if key == "signal":
			var pole := StaticBody3D.new()
			pole.set_meta("surface","metal")
			pole.position = p + Vector3.UP*1.7
			var hit := CollisionShape3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = .16
			shape.height = 3.53
			hit.shape = shape
			pole.add_child(hit)
			city.add_child(pole)
		else:
			var normal := Vector3(-row[5],1.,-row[6]).normalized()
			turn = Basis(Quaternion(Vector3.UP,normal))*turn
		var batch := Vector2i(floori(p.x/192.),floori(p.z/192.))
		batches.get_or_add(batch,{}).get_or_add(key,[]).append(Transform3D(turn,p))
	for cell: Dictionary in batches.values():
		for id: String in cell:
			var transforms: Array = cell[id]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			var range_band := DistanceFade.band(210 if id=="signal" else 76)
			mm.mesh = DistanceFade.mesh(meshes[id],Vector2.ZERO,range_band)
			mm.instance_count = transforms.size()
			for i in transforms.size():
				mm.set_instance_transform(i,transforms[i])
			var fixture := MultiMeshInstance3D.new()
			fixture.multimesh = mm
			if id != "signal":
				fixture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			DistanceFade.reach(fixture,mm.mesh.get_aabb(), transforms, Vector2.ZERO, range_band)
			city.add_child(fixture)
	return true
