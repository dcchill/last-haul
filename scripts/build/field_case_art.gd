extends RefCounted
## Salvaged equipment case, open tilt-stop lid, felt lining and a retaining strap.
## Table top y=.765, lower tray y=.806. +Z faces the player.
static func assemble(m: MeshKit, cols: Array) -> void:
	m.box("metal_olive",Vector3(0,.777,0),Vector3(1.456,.024,.76),.005)
	# A heavy lip with bright rubbed upper edge and recessed lining.
	for side in [-1.,1.]:
		var x: float = .716*side
		var z: float = .368*side
		m.box("metal_olive",Vector3(x,.823,0),Vector3(.024,.074,.756),.004)
		m.box("metal_olive",Vector3(0,.823,z),Vector3(1.412,.074,.024),.004)
		m.box("steel",Vector3(x,.859,0),Vector3(.019,.005,.756),.0015)
		m.box("steel",Vector3(0,.859,z),Vector3(1.414,.005,.019),.0015)
		m.box("fabric_green",Vector3(.232*side,.813,.229),Vector3(.013,.049,.25),.004)
		for edge in [-1.,1.]:
			var corner: float = edge * .377
			m.box("steel_dark", Vector3(.692*side,.812,corner),Vector3(.072,.078,.009),.003)
			m.box("steel_dark", Vector3(.728*side,.812,.349*edge),Vector3(.009,.078,.063),.003)
			for h in [.789,.837]:
				m.cyl("steel",Vector3(.677*side,h,corner+.005*edge),.005,.003,16,Vector3.BACK)
	m.box("fabric_olive",Vector3(0,.7975,-.127),Vector3(1.405,.017,.45),.005)
	for pocket in [-1.,0.,1.]:
		m.box("fabric_tan",Vector3(.464*pocket,.7975,.229),Vector3(.45,.017,.25),.005)
	m.box("fabric_green",Vector3(0,.813,.102),Vector3(1.404,.049,.013),.004)
	# Riveted clasps, handle saddles and a bowed leather carry handle.
	for side in [-1.,1.]:
		var x: float = .48*side
		m.box("steel_dark",Vector3(x,.815,.385),Vector3(.085,.079,.012),.003)
		m.box("brass",Vector3(x,.817,.394),Vector3(.049,.036,.012),.003)
		m.cyl("steel",Vector3(x,.838,.395),.006,.061,18,Vector3.RIGHT)
		m.cyl("steel_dark",Vector3(x,.815,.401),.006,.002,16,Vector3.BACK)
		m.box("steel_dark",Vector3(.113*side,.816,.386),Vector3(.046,.054,.012),.003)
		m.cyl("brass",Vector3(.113*side,.816,.4),.009,.043,20,Vector3.RIGHT)
		for u in [-.017,.017]:
			m.cyl("steel",Vector3(.113*side,.816+u,.393),.004,.004,16,Vector3.BACK)
	for k in 20:
		var a := k*PI/20.0
		var b := (k+1)*PI/20.0
		m.tube("leather",Vector3(.113*cos(a),.816,.4+.035*sin(a)),Vector3(.113*cos(b),.816,.4+.035*sin(b)),.011,.011,16)
	# Equipment lid opens to its stops. Outer rim, lining, stitched pockets and hardware.
	m.push_at(Vector3(0,.858,-.368),Vector3(-4,0,0))
	m.box("metal_olive",Vector3(0,.37,0),Vector3(1.453,.737,.03),.009)
	m.box("fabric_green",Vector3(0,.37,.021),Vector3(1.398,.687,.016),.006)
	for side in [-1.,1.]:
		var x: float = .713*side
		m.box("steel_dark",Vector3(x,.37,.022),Vector3(.016,.728,.02),.003)
		m.box("steel_dark",Vector3(0,.37+.354*side,.022),Vector3(1.42,.016,.02),.003)
		for y in [.055,.369,.681]:
			m.cyl("steel",Vector3(x,y,.033),.0045,.003,16,Vector3.BACK)
		for k in 3:
			m.cyl("steel",Vector3(.481*side+(k-1)*.037,.012,.037),.01,.036,16,Vector3.RIGHT)
		m.box("leather",Vector3(.484*side,.663,.035),Vector3(.079,.07,.008),.003)
		m.box("brass",Vector3(.484*side,.677,.041),Vector3(.054,.017,.009),.002)
	for j in 3:
		var x := (j-1)*.445
		m.box("fabric_olive",Vector3(x,.233,.035),Vector3(.398,.297,.018),.008)
		m.box("canvas",Vector3(x,.386,.044),Vector3(.408,.039,.016),.004)
		m.box("leather",Vector3(x,.387,.057),Vector3(.045,.109,.009),.004)
		m.cyl("brass",Vector3(x,.352,.064),.008,.006,20,Vector3.BACK)
		for i in 24:
			m.box("fabric_tan",Vector3(x-.184+i*.016,.103,.044),Vector3(.009,.0014,.001),.0003)
	# Riveted index strip. Portable inspection light with a battery tube, hood and end switches.
	m.box("steel_dark",Vector3(0,.546,.033),Vector3(.389,.112,.008),.003)
	m.box("paper",Vector3(0,.546,.038),Vector3(.35,.09,.003),.001)
	m.cyl("metal_olive",Vector3(0,.661,.06),.025,.73,28,Vector3.RIGHT)
	m.box("metal_olive",Vector3(0,.672,.102),Vector3(.714,.015,.09),.004,Vector3(12,0,0))
	m.box("light_warm",Vector3(0,.65,.108),Vector3(.675,.019,.052),.006,Vector3(12,0,0))
	for side in [-1.,1.]:
		m.cyl("steel",Vector3(.184*side,.546,.038),.004,.003,14,Vector3.BACK)
		m.box("steel_dark",Vector3(.345*side,.656,.083),Vector3(.021,.059,.112),.006)
		m.cyl("steel",Vector3(.365*side,.661,.06),.021,.012,20,Vector3.RIGHT)
		m.cyl("leather",Vector3(.372*side,.661,.06),.013,.007,20,Vector3.RIGHT)
	m.pop()
	for side in [-1.,1.]:
		var x: float = .692*side
		m.tube("leather",Vector3(x,1.21,-.362),Vector3(x,.842,-.047),.008,.008,16)
		m.cyl("brass",Vector3(x,.837,-.047),.009,.025,16,Vector3.RIGHT)
	cols.append([Vector3(0,.813,0), Vector3(1.456,.096,.76)])
	cols.append([Vector3(0,1.235,-.37), Vector3(1.456,.745,.084)])

static func index_card(root: Node3D) -> void:
	var plate := Label3D.new()
	plate.text = "PERSONAL EFFECTS\nKEEP DRY"
	plate.font_size = 52
	plate.outline_size = 0
	plate.pixel_size = .00046
	plate.modulate = Color("352d20")
	plate.rotation_degrees.x = -4
	plate.position = Vector3(0,1.405,-.365)
	plate.shaded = true
	root.add_child(plate)
	var light := SpotLight3D.new()
	light.name = "CaseLight"
	light.position = Vector3(0,1.48,-.279)
	light.basis = Basis.looking_at(Vector3(0,-.65,.32))
	light.spot_angle = 60
	light.spot_attenuation = .4
	light.spot_range = 1.18
	light.light_color = Color("ffdfb0")
	light.light_energy = 1.3
	light.distance_fade_enabled = true
	light.distance_fade_begin = 6
	light.distance_fade_length = 2
	root.add_child(light)
