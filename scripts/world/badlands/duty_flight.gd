extends RefCounted
## A grounded West JCC light freighter and its shop equipment.
## Local +Z is the nose, the tug axis is clear at X = 0 in the parent.

const SKIN := "pbr_metal_painted_beige@aged"
const BELLY := "pbr_metal_painted_grey@weathered"
const GREEN := "pbr_metal_painted_olive@aged"
const GLASS := "pbr_steel_blued"
const DARK := "pbr_metal_painted_black@aged"
const GROUND := "pbr_rubber_black@dirty"
const NICKEL := "pbr_steel_galvanised@aged"
const EDGE := "pbr_steel_chrome"
const YELLOW := "pbr_metal_painted_yellow@damaged"
const RED := "pbr_metal_painted_red@aged"
const SIDES := [-1.0,1.0]

var room: MapBuilding
var m := MeshKit.new()

func equip(host: MapBuilding, unit: Array, plan: Dictionary) -> void:
	room = host
	var number := int(String(plan.id).substr(1))
	if unit[1] in ["Hangar","Maintenance"]:
		_crane(float(unit[5])-.88,float(unit[6])-.88,plan.ceiling-2.64)
	for bit: Array in plan.get("duty",[]):
		m.push_at(Vector3(bit[1],0,bit[2]),Vector3(0,bit[3],0))
		match bit[0]:
			"courier":
				_plane(number)
				_markings()
				_power_line()
			"engine":
				_engine(true)
			"stairs":
				_steps()
			"power":
				_cart()
			"engine_stand":
				_engine(false)
			"lift":
				_lift(signf(-.53*(unit[5]*.5-.49)-bit[1]))
		m.pop()
	if m.is_empty():
		return
	var view := m.build_instance()
	view.name = "Flight service"
	view.visibility_range_end = 360
	view.visibility_range_end_margin = 38
	view.set_instance_shader_parameter("floor_y",host.position.y)
	room.add_child(view)

func _solid(boxes: Array) -> void:
	var body := StaticBody3D.new()
	body.set_meta("surface","metal")
	body.set_meta("pen_resist",18.0)
	body.set_meta("thickness",.07)
	Zone.add_boxes(body,boxes,m.xform)
	room.add_child(body)

func _stencil(at: Vector3, message: String, size: float, tint: String) -> void:
	var serial := Label3D.new()
	serial.font_size = 68
	serial.pixel_size = size/51
	serial.shaded = true
	serial.text = message
	serial.outline_size = 0
	serial.double_sided = false
	serial.modulate = Color(tint)
	serial.transform = m.xform.translated_local(at)
	serial.visibility_range_end = 87 if size>.18 else 27
	room.add_child(serial)

func _lamp(at: Vector3, color: String, intensity: float, radius: float) -> void:
	var node := OmniLight3D.new()
	node.position = m.xform*at
	node.light_color = Color(color)
	node.light_energy = intensity
	node.omni_range = radius
	node.omni_attenuation = 1.23
	node.distance_fade_enabled = true
	node.distance_fade_begin = 46
	node.distance_fade_length = 14
	room.add_child(node)

func _lift(inward: float) -> void:
	m.box(DARK,Vector3(0,.047,0),Vector3(.56,.089,.836),.016)
	m.box(RED,Vector3(0,2.041,0),Vector3(.409,3.982,.501),.016)
	m.box(GLASS,Vector3(inward*.21,1.991,0),Vector3(.036,3.722,.355))
	m.cyl(EDGE,Vector3(inward*.217,1.997,0),.047,3.689,16)
	m.box(YELLOW,Vector3(inward*.223,.349,0),Vector3(.123,.458,.448),.012)
	for s: float in SIDES:
		for j in 2:
			m.cyl(NICKEL,Vector3((j-.5)*.413,.097,s*.318),.038,.019,6)
		m.box(YELLOW,Vector3(.643*inward,.138,s*.217),Vector3(.891,.135,.16),.009,Vector3(0,-13*inward*s,0))
		m.cyl(DARK,Vector3(1.04*inward,.246,s*.31),.087,.145,16)
		m.box(NICKEL,Vector3(0,1.853,.256*s),Vector3(.109,3.28,.042))
		m.cyl(DARK,Vector3(.157*inward,1.424,s*.233),.022,2.34,12)
	m.box(DARK,Vector3(0,1.201,.324),Vector3(.272,.428,.171),.012)
	m.cyl(RED,Vector3(0,1.287,.438),.052,.073,18,Vector3.BACK)
	m.cyl("light_green",Vector3(0,1.107,.41),.023,.012,16,Vector3.BACK)
	m.box(YELLOW,Vector3(0,3.93,0),Vector3(.445,.233,.536),.008)
	for j in 6:
		m.box(YELLOW,Vector3(.896*inward,.007,1.2+j*.64),Vector3(1.33,.013,.172),0,Vector3(0,30*inward,0))
	m.box("pbr_metal_painted_white@damaged",Vector3(-.42*inward,.007,0),Vector3(.116,.012,9.93))
	m.box("pbr_metal_painted_white@damaged",Vector3(1.333*inward,.007,4.91),Vector3(3.53,.012,.11))
	if inward>0:
		m.box(DARK,Vector3(3.12,3.98,0),Vector3(6.21,.225,.251),.018)
		m.box(RED,Vector3(3.12,3.911,.153),Vector3(4.66,.37,.099),.009)
		_stencil(Vector3(3.12,3.911,.207),"WEST JCC    /    HEAVY SERVICE",.158,"e7d7b4")
		m.box("light_office",Vector3(3.12,3.826,-.036),Vector3(4.78,.124,.148),.013)
		_lamp(Vector3(3.12,3.47,.57),"ffefda",3.64,7.47)
	_solid([[Vector3(0,2.012,0),Vector3(.48,4.024,.589)]])

func _crane(w: float, d: float, y: float) -> void:
	# A bridge hoist crossing the side workshop. The bridge stays above
	# door headroom in both sheds. The idle hook stops inside its own bay.
	for s: float in SIDES:
		var x := s*(w*.5-.64)
		m.box(DARK,Vector3(x,y-.15,0),Vector3(.1,.68,d))
		for t: float in SIDES:
			m.box(NICKEL,Vector3(x,y-.15+.325*t,0),Vector3(.59,.056,d))
		for i in int(d/4):
			var z := 2.2+i*4.0-d*.5
			m.tube(DARK,Vector3(s*w*.5,y-1.57,z),Vector3(x,y-.47,z),.08)
			m.box(DARK,Vector3(x,y-.575,z),Vector3(1.24,.13,.25))
		m.box(YELLOW,Vector3(x,y+.29,-2.6),Vector3(.62,.26,3.18),.013)
		m.box(YELLOW,Vector3(0,y+.12,-2.6+.83*s),Vector3(w-1.55,.58,.147),.017)
		m.box(DARK,Vector3(0,y-.17,-2.6+.83*s),Vector3(w-1.5,.065,.364),.007)
	for j in int(w/3):
		m.box(YELLOW,Vector3(1.6-w*.5+j*3,y+.224,-2.6),Vector3(.085,.22,1.63))
	m.box(DARK,Vector3(0,y-.002,-2.6),Vector3(w-1.54,.177,.221))
	var cart := -w*.37
	m.box(DARK,Vector3(cart,y-.39,-2.6),Vector3(1.67,.46,2.22),.051)
	for s: float in SIDES:
		m.cyl(DARK,Vector3(cart+s*.244,y-2.11,-2.6),.019,3.51,12)
	m.box(YELLOW,Vector3(cart,y-3.856,-2.6),Vector3(.65,.529,.24),.055)
	for j in 12:
		var a := PI*j/9
		var b := PI*(j+1)/9
		var pit := Vector3(cart+.165,y-4.36,-2.6)
		m.tube(DARK,pit+Vector3(-cos(a),-sin(a),0)*.165,pit+Vector3(-cos(b),-sin(b),0)*.165,.055,.055)
	m.cyl(DARK,Vector3(cart,y-4.219,-2.6),.061,.322)
	for s: float in SIDES:
		var strip := Vector3(s*12.52,y-.34,-2.59)
		m.box("light_office",strip,Vector3(3.71,.069,.313),.019)
		m.box(NICKEL,strip+Vector3.UP*.113,Vector3(3.92,.174,.45))
		_lamp(strip+Vector3.DOWN*.52,"ffe5cb",4.14,y+3.7)
	for s: float in SIDES:
		for k in range(-2,3):
			var at := Vector3(s*w*.363,y-1.27,k*d*.194)
			m.cyl(DARK,at+Vector3.UP*1.55,.026,3.14,10)
			m.tube(NICKEL,at,at-Vector3.UP*.19,.193,.415,24)
			m.cyl("light_office",at-Vector3.UP*.193,.376,.034,24)

func _plane(number: int) -> void:
	# Curved pressure shell. Each station records aft offset, centre
	# height and radius. Smooth normals follow the swept tail and brow.
	var loft: Array[Vector3] = [
		Vector3(-7.06,3.39,.148),Vector3(-6.51,3.34,.297),Vector3(-5.4,3.16,.49),
		Vector3(-4.31,2.85,.684),Vector3(-3.18,2.47,.977),Vector3(-2.41,2.31,1.138),
		Vector3(-1.67,2.27,1.196),Vector3(3.71,2.27,1.196),Vector3(4.24,2.218,1.148),
		Vector3(4.88,2.142,1.019),Vector3(5.56,2.034,.831),Vector3(6.18,1.94,.605),
		Vector3(6.72,1.91,.379),Vector3(6.98,1.91,.212),Vector3(7.064,1.91,.082)]
	for i in loft.size()-1:
		var a := loft[i]
		var b := loft[i+1]
		for j in 56:
			var key := GREEN if j in [16,39] else (BELLY if j in range(17,39) else SKIN)
			if i>=11:
				key = DARK
			var vertices := PackedVector3Array()
			var normals := PackedVector3Array()
			for pair: Vector2i in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),
					Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
				var angle := (j+pair.y)*TAU/56
				var ring := loft[i+pair.x]
				var r := Vector3(sin(angle),cos(angle),0)
				vertices.append(m.xform*(Vector3(0,ring.y,ring.x)+r*ring.z))
				r.z = (a.z-b.z+(a.y-b.y)*r.y)/(b.x-a.x)
				normals.append(m.xform.basis*r.normalized())
			MeshKit.append(m._surf(key),vertices,normals)
	m.cyl(DARK,Vector3(0,3.39,-7.06),.15,.024,24,Vector3.BACK)
	m.cyl(GLASS,Vector3(0,1.91,7.064),.083,.017,24,Vector3.BACK)
	for z: float in [-1.54,-.04,1.61,3.62]:
		m.cyl(NICKEL,Vector3(0,2.27,z),1.201,.027,56,Vector3.BACK)
	m.push_at(Vector3.ZERO,Vector3(0,-90,0))
	m.extrude(GREEN,PackedVector2Array([Vector2(-6.79,3.25),Vector2(-4.12,3.31),
		Vector2(-5.86,5.67),Vector2(-6.98,5.67)]),.173)
	m.extrude(YELLOW,PackedVector2Array([Vector2(-6.96,5.48),Vector2(-5.73,5.48),
		Vector2(-5.82,5.61),Vector2(-6.973,5.61)]),.184)
	m.pop()
	for s: float in SIDES:
		_wing(s,8.41,3.44,.29,2.63)
		_wing(s,3.16,5.315,-6.11,1.31)
		_cockpit(s)
		m.push_at(Vector3(1.19*s,2.27,0),Vector3(0,s*90,0))
		for i in 4:
			var x := (i*.746-1.53)*s
			m.cyl(NICKEL,Vector3(x,.155,-.022),.217,.072,24,Vector3.BACK)
			m.cyl(GLASS,Vector3(x,.155,.019),.177,.024,24,Vector3.BACK)
		m.push_at(Vector3(-2.818*s,-.039,0))
		m.box(DARK,Vector3(0,0,-.204),Vector3(1.06,1.427,.412),.054)
		m.box(SKIN,Vector3(0,0,-.064),Vector3(1.018,1.381,.157),.041)
		m.cyl(DARK,Vector3(0,.28,.013),.238,.026,24,Vector3.BACK)
		m.cyl(GLASS,Vector3(0,.28,.024),.189,.016,24,Vector3.BACK)
		m.box(RED,Vector3(.286,-.18,.024),Vector3(.235,.066,.022),.006)
		m.cyl(NICKEL,Vector3(.286,-.18,.042),.012,.17,14,Vector3.RIGHT)
		_stencil(Vector3(-.087,-.386,.022),"W J    %03d"%(number*7),.139,"383933")
		m.pop()
		_stencil(Vector3(0,-.195,.011),"W E S T     J C C",.17,"303225")
		m.pop()
		m.push_at(Vector3(s*.093,4.64,-6.114),Vector3(0,s*90,0))
		_stencil(Vector3.ZERO,"WJ",.447,"dedbbf")
		m.pop()
		m.cyl(NICKEL,Vector3(s*.232,1.497,4.625),.053,.839,16)
		m.tube(DARK,Vector3(s*.236,.51,4.72),Vector3(s*.232,1.255,4.625),.044)
		_wheel(Vector3(s*.152,.347,4.732),.351,.191)
	m.tube(NICKEL,Vector3(0,.342,4.73),Vector3(0,1.465,3.98),.046)
	m.cyl(NICKEL,Vector3(0,.371,4.731),.089,.574,16,Vector3.RIGHT)
	for s: float in SIDES:
		m.push_at(Vector3(0,.084,4.735+s*.357),Vector3(0,90-90*s,0))
		m.wedge(YELLOW,Vector3.ZERO,Vector3(.633,.16,.222))
		m.pop()
	_solid([[Vector3(0,2.264,.842),Vector3(2.29,2.14,7.44)],
		[Vector3(0,2.1,5.419),Vector3(1.49,1.434,2.07)],
		[Vector3(0,1.948,6.581),Vector3(.78,.713,.767)],
		[Vector3(0,.724,4.687),Vector3(.613,1.448,.899)],
		[Vector3(0,2.94,-4.42),Vector3(1.37,1.164,3.48),Vector3(14,0,0)],
		[Vector3(0,4.51,-5.99),Vector3(.188,2.26,1.44)],
		[Vector3(0,3.57,.107),Vector3(16.84,.225,1.64)],
		[Vector3(0,5.379,-6.273),Vector3(6.27,.129,1.04)]])
	_lamp(Vector3(2.82,3.65,5.51),"ffe0b7",2.85,9.1)

func _cockpit(s: float) -> void:
	var crown := [Vector3(0,3.35,4.38),Vector3(.711*s,3.261,4.14),
		Vector3(1.03*s,3.014,3.923),Vector3(1.08*s,3.01,3.55)]
	var sill := [Vector3(0,2.53,5.931),Vector3(.834*s,2.503,5.33),
		Vector3(1.179*s,2.517,4.55),Vector3(1.211*s,2.517,3.55)]
	var mid := Vector3(0,2.33,4.21)
	for i in 3:
		m.quad(GLASS,crown[i],sill[i],sill[i+1],crown[i+1],Vector3(s,1,1))
		m.quad(SKIN,crown[i],crown[i+1],crown[i+1].lerp(mid,.45),crown[i].lerp(mid,.45),Vector3(s,1,0))
		m.quad(SKIN,sill[i],sill[i+1],sill[i+1].lerp(mid,.51),sill[i].lerp(mid,.51),Vector3(s,-1,1))
		for row: Array in [crown,sill]:
			m.tube(DARK,row[i],row[i+1],.032)
		m.tube(NICKEL,crown[i+1],sill[i+1],.032)
	m.tube(NICKEL,crown[0],sill[0],.035)
	m.quad(SKIN,crown[3],sill[3],sill[3].lerp(mid,.57),crown[3].lerp(mid,.57),Vector3(0,0,-1))

func _wing(s: float, span: float, y: float, z: float, chord: float) -> void:
	# Rounded leading edge and continuous thin trailing edge taper separately.
	var section: Array[Vector2] = [Vector2(.46,0),Vector2(.433,.041),Vector2(.346,.068),
		Vector2(.184,.083),Vector2(0,.077),Vector2(-.31,.038),Vector2(-.54,.006),
		Vector2(-.54,-.005),Vector2(-.24,-.025),Vector2(.258,-.039),Vector2(.42,-.023)]
	var last := []
	for factor: float in [0,.38,.713,.921,.961,1.0]:
		var center := Vector3(factor*span*s,y+.027*span*factor,z-.061*span*factor)
		var ring := []
		for point in section:
			ring.append(center+Vector3(0,point.y,point.x)*chord*(1.0-.49*factor))
		if not last.is_empty():
			for j in ring.size():
				var mid: Vector3 = (ring[j-1]+ring[j])*.5-center
				var mat := YELLOW if is_equal_approx(factor,.961) else (GREEN if factor==1 or j==6 else SKIN)
				m.quad(mat,last[j-1],last[j],ring[j],ring[j-1],Vector3(0,mid.y*8,mid.z*.33))
		last = ring
	m.poly(GREEN,last,Vector3(s,0,0))
	m.sphere("light_red" if s>0 else "light_green",last[1],Vector3(.048,.046,.092))

func _wheel(p: Vector3, radius: float, width: float) -> void:
	m.cyl(GROUND,p,radius,width*.72,32,Vector3.RIGHT)
	for s: float in SIDES:
		var axis := s*Vector3.RIGHT
		m.tube(GROUND,p+axis*width*.36,p+axis*width*.5,radius,radius*.866,32,false)
		m.cyl(GROUND,p+axis*width*.499,radius*.868,.007,32,axis)
		m.cyl(NICKEL,p+axis*width*.501,radius*.546,.021,24,axis)
		m.cyl(DARK,p+axis*(width*.5+.016),radius*.401,.019,24,axis)
		m.cyl(EDGE,p+axis*(width*.5+.026),radius*.192,.036,16,axis)
		if radius>.3:
			for k in 8:
				var t := k*TAU/8
				m.cyl(NICKEL,p+axis*(width*.5+.035)+Vector3(0,sin(t),cos(t))*.316*radius,.014,.028,6,axis)

func _engine(mounted: bool) -> void:
	var y := 2.76 if mounted else 1.351
	if mounted:
		m.box(GREEN,Vector3(0,3.303,-.075),Vector3(.69,.55,2.64),.113)
		m.box(GREEN,Vector3(0,2.062,-.398),Vector3(.447,.328,1.243),.074)
		m.cyl(EDGE,Vector3(0,1.38,-.577),.108,1.704,20)
		m.cyl(NICKEL,Vector3(0,1.696,-.577),.152,1.03,20)
		m.cyl(DARK,Vector3(0,.477,-.577),.129,.669,20,Vector3.RIGHT)
		m.tube(DARK,Vector3(0,.649,-.577),Vector3(0,2,.153),.069)
		for s: float in SIDES:
			_wheel(Vector3(s*.266,.473,-.581),.477,.28)
		_solid([[Vector3(0,2.831,0),Vector3(1.426,1.395,3.27)],
			[Vector3(0,.516,-.58),Vector3(.81,1.03,.92)],[Vector3(0,1.51,-.5),Vector3(.32,1.136,.41)]])
	else:
		m.box(GREEN,Vector3(0,.358,0),Vector3(1.64,.168,3.1),.028)
		for s: float in SIDES:
			for end: float in SIDES:
				_wheel(Vector3(s*.753,.144,end*1.316),.144,.088)
				m.tube(NICKEL,Vector3(s*.703,.41,end*.87),Vector3(s*.521,1.36,end*.87),.074)
		_solid([[Vector3(0,1.021,0),Vector3(1.694,2.031,3.09)]])
	m.push_at(Vector3(0,y,0))
	m.tube(BELLY,Vector3(0,0,-1.47),Vector3(0,0,-.74),.423,.633,36)
	m.tube(GREEN if mounted else DARK,Vector3(0,0,-.75),Vector3(0,0,1.159),.63,.745,40)
	for j in (4 if mounted else 12):
		var z := -.68+j*(.54 if mounted else .143)
		m.cyl(NICKEL if mounted else EDGE,Vector3(0,0,z),.643+.062*(z+.68),.031,40,Vector3.BACK)
	m.cyl(DARK,Vector3(0,0,-1.497),.386,.099,32,Vector3.BACK)
	m.cyl(NICKEL,Vector3(0,0,1.212),.745,.134,40,Vector3.BACK)
	m.cyl(DARK,Vector3(0,0,1.28),.677,.011,40,Vector3.BACK)
	for j in 22:
		m.push_at(Vector3.ZERO,Vector3(0,0,j*360.0/22))
		m.box(GLASS,Vector3(.066,.393,1.31),Vector3(.079,.462,.028),.009,Vector3(0,24,-14))
		m.pop()
	m.tube(NICKEL,Vector3(0,0,1.296),Vector3(0,0,1.608),.181,.044,24)
	m.pop()

func _steps() -> void:
	for s: float in SIDES:
		m.box(GREEN,Vector3(.613*s,.26,0),Vector3(.13,.112,3.024),.011)
		for end: float in SIDES:
			_wheel(Vector3(.612*s,.106,end*1.34),.106,.113)
			m.cyl(NICKEL,Vector3(.612*s,.169,end*1.34),.035,.121)
		for z: float in [-1.34,-.27]:
			m.cyl(YELLOW,Vector3(.613*s,1.356,z),.027,2.219)
		m.tube(NICKEL,Vector3(.613*s,1.451,-.27),Vector3(.613*s,.326,1.311),.048)
		m.tube(YELLOW,Vector3(.613*s,2.457,-.27),Vector3(.613*s,1.224,1.29),.026)
		m.cyl(YELLOW,Vector3(.613*s,.77,1.29),.026,.924)
		if s>0:
			m.tube(YELLOW,Vector3(.613,2.462,-.27),Vector3(.613,2.462,-1.34),.027)
	m.box(DARK,Vector3(0,1.465,-.821),Vector3(1.31,.11,1.15),.012)
	m.cyl(YELLOW,Vector3(0,2.459,-1.34),.027,1.245,14,Vector3.RIGHT)
	for j in 6:
		m.box(NICKEL,Vector3(0,1.274-.192*j,-.112+.263*j),Vector3(1.29,.069,.267),.006)
		m.box(YELLOW,Vector3(0,1.28-.192*j,.02+.263*j),Vector3(1.29,.049,.026),.004)
	_solid([[Vector3(0,.768,-.811),Vector3(1.301,1.51,1.151)],
		[Vector3(0,.726,.571),Vector3(1.272,.091,1.96),Vector3(36,0,0)]])

func _cart() -> void:
	# Towable ground supply with stove-enamel cowling, louvers, hitch,
	# service labels, access catches and an inset operator panel.
	m.box(DARK,Vector3(0,.346,0),Vector3(1.3,.15,2.14),.021)
	m.box(YELLOW,Vector3(0,.839,-.013),Vector3(1.16,.878,1.946),.054)
	m.box(GREEN,Vector3(0,1.276,-.013),Vector3(1.181,.092,1.99),.033)
	for s: float in SIDES:
		for end: float in SIDES:
			_wheel(Vector3(s*.639,.241,end*.727),.242,.13)
		m.push_at(Vector3(.578*s,.794,0),Vector3(0,s*90,0))
		m.box(DARK,Vector3(-.299,0,0),Vector3(.881,.56,.026),.008)
		for j in 7:
			m.box(YELLOW,Vector3(-.3,-.216+j*.069,.021),Vector3(.831,.033,.052),.004,Vector3(24,0,0))
		m.box(GREEN,Vector3(.544,.018,.01),Vector3(.631,.639,.027),.006)
		m.cyl(NICKEL,Vector3(.729,-.025,.043),.016,.168,12)
		_stencil(Vector3(.501,.148,.033),"GPU   /   34",.065,"e8dfbd")
		m.pop()
		m.tube(DARK,Vector3(s*.477,.332,1.01),Vector3(0,.243,1.321),.04)
	m.box(DARK,Vector3(0,.831,.967),Vector3(.931,.64,.065),.012)
	for x: float in [-.31,0,.31]:
		m.cyl(EDGE,Vector3(x,.962,1.02),.093,.055,20,Vector3.BACK)
		m.cyl("pbr_plastic_beige@aged",Vector3(x,.962,1.05),.076,.009,20,Vector3.BACK)
		var dial := Vector3(x,.962,1.058)
		for step in 11:
			var ray := Vector3.UP.rotated(Vector3.BACK,2.19-.438*step)
			m.tube(RED if step>8 else DARK,dial+ray*.056,dial+ray*.068,.0025)
		m.tube(DARK,dial,dial+Vector3.UP.rotated(Vector3.BACK,1.76+x*.64)*.054,.004)
		m.cyl(DARK,dial,.009,.01,12,Vector3.BACK)
		_stencil(Vector3(x,.824,1.003),"VOLTS" if x<0 else ("LOAD" if x>0 else "FREQ"),.029,"e8dfbd")
		m.cyl(RED,Vector3(x,.691,1.042),.046,.111,16,Vector3.BACK)
	_solid([[Vector3(0,.716,0),Vector3(1.34,1.22,2.194)]])

func _power_line() -> void:
	var lead := [Vector3(4.84,.547,4.312),Vector3(4.77,.143,4.033),Vector3(4.536,.037,3.945),
		Vector3(3.846,.037,4.183),Vector3(3.539,.037,5.57),Vector3(3.212,.037,6.065),
		Vector3(2.578,.037,6.285),Vector3(1.77,.037,6.091),Vector3(1.33,.114,5.69),
		Vector3(1.12,.745,5.557),Vector3(.71,1.698,5.423)]
	for i in range(1,lead.size()):
		m.tube(GROUND,lead[i-1],lead[i],.036,.036,14)
	m.cyl(RED,lead[-1],.089,.164,18,Vector3.RIGHT)

func _markings() -> void:
	for side: float in SIDES:
		m.box(YELLOW,Vector3(side*5.98,.006,0),Vector3(.104,.008,17.17))
		for edge: float in SIDES:
			m.box(YELLOW,Vector3(side*4.163,.006,edge*8.61),Vector3(3.744,.008,.104))
	for j in 9:
		m.box("pbr_metal_painted_white@damaged",Vector3(0,.006,8.21+j*1.74),Vector3(.114,.007,1.116))
