extends RefCounted
## West JCC. Render the measured fittings from tools/maps/badlands/duty.py.
## Desk tools, labels, linens and wall fittings are dressing only.

const Aviation := preload("res://scripts/world/badlands/duty_flight.gd")
const ENAMEL := "pbr_metal_painted_olive@aged"
const TRIM := "pbr_metal_painted_beige@aged"
const STEEL := "pbr_steel_galvanised@aged"
const DARK := "pbr_steel_blued@aged"
const CABLE := "pbr_rubber_black@aged"
const PAPER := "pbr_paper_offwhite@aged"
const BLUE := "pbr_metal_painted_blue@aged"
const INK := "pbr_paper_ink@aged"
const ALERT := "pbr_metal_painted_red@aged"
const SIDE := [-1.0,1.0]
const LOOSE := {"solid":false,"lights":false,"wear":"aged"}

var host: MapBuilding
var m: MeshKit
var kit: Array
var h: float

func place(building: MapBuilding, finish: MeshKit, items: Array, _cols: Array, unit: Array, plan: Dictionary) -> void:
	host = building
	m = finish
	kit = items
	h = float(plan.ceiling)-.04
	var role := String(unit[1])
	var block := int(String(plan.id).substr(1))
	var i := block
	for prop: Array in plan.fittings:
		m.push_at(Vector3(prop[1],0,prop[2]),Vector3(0,prop[3],0))
		match String(prop[0]):
			"office_desk":
				_desk(i,role=="Headquarters" and prop[1]<0 and prop[2]<4)
			"reception_desk":
				_counter(role)
			"conference_table":
				_brief()
			"bed_single":
				_blanket(i)
			"military_locker":
				# The stock stencil repeats on every locker. Use individual
				# riveted quartermaster plates below the first row of vents.
				m.box(DARK,Vector3(-.066,1.379,.298),Vector3(.322,.104,.012),.003)
				for edge: float in SIDE:
					m.cyl(STEEL,Vector3(-.066+edge*.141,1.379,.306),.006,.007,8,Vector3.BACK)
				_print(Vector3(-.066,1.379,.307),"%02d-%02d"%[block,i+1],.045)
			"nightstand":
				_lamp(Vector3(0,.565,-.033),true)
				_loose("photo_frame",Vector3(.143,.565,.121),-14)
			"dresser":
				_loose("portable_radio",Vector3(-.27,.901,-.018),12)
				_loose("chipped_ceramic_mug",Vector3(.21,.901,.03),107)
			"metal_shelving":
				_files(i,role=="Records" or role=="Headquarters")
			"washer":
				if role=="Laundry":
					_supply_drop(i)
				elif i%3!=1:
					_loose("empty_detergent_bottle",Vector3(-.14,.862,-.105),12)
			"control_console":
				if role=="Laundry":
					m.push_at(Vector3(0,.86,-.416),Vector3(0,180,0))
					m.box(BLUE,Vector3.ZERO,Vector3(.75,.23,.025),.006)
					_print(Vector3(0,0,.016),"LINEN   /   CYCLE",.069)
					for j in 8:
						m.box(DARK,Vector3(0,-.218-.036*j,0),Vector3(.493,.018,.028),.004,Vector3(-20,0,0))
					m.pop()
			"industrial_workbench":
				_tools(i)
		m.pop()
		i += 1
	match role:
		"Headquarters":
			_watch()
		"Records":
			_registry()
		"Barracks":
			_quarters(plan.get("duty",[]),block)
		"Hangar","Maintenance","Motor pool","Transport","Supply":
			Aviation.new().equip(host,unit,plan)
			if role in ["Motor pool","Transport"]:
				_service_bays(unit)
		"Laundry":
			for side: float in SIDE:
				_pendant(Vector3(side*5.7,2.61,-3.14),"01   /   WASH" if side<0 else "02   /   LINEN",BLUE)
		"Briefing":
			_map(Vector3(-7.46,1.88,-5.67),3.6)
		"Control tower","Dispatch","Gatehouse":
			# Suspend the status board clear of the folding door, windows and racks.
			var at := Vector3(-4.91 if role=="Dispatch" else 3.74,2.68,-unit[6]*.274)
			for side: float in SIDE:
				var p := at+Vector3(side*1.12,0,0)
				m.tube(STEEL,p+Vector3.UP*.784,Vector3(p.x,h,p.z),.019)
			_chart(at,"WEST    /    "+role.to_upper())

func _pendant(at: Vector3, title: String, paint: String) -> void:
	m.box(paint,at,Vector3(2.75,.44,.081),.009)
	_print(at+Vector3.BACK*.046,title,.157)
	for side: float in SIDE:
		var p := at+Vector3(side*1.08,.217,0)
		m.tube(STEEL,p,Vector3(p.x,h,p.z),.014)
		m.box(DARK,p,Vector3(.107,.043,.138),.003)
	m.box("light_office",at+Vector3.DOWN*.226,Vector3(2.421,.019,.047))

func _supply_drop(index: int) -> void:
	# Hot and cold drops run above the machine footprint to the ceiling manifold.
	for side: float in SIDE:
		var x := .118*side
		m.cyl(STEEL,Vector3(x,(h+1.13)*.5,-.246),.021,h-1.13)
		m.cyl(DARK,Vector3(x,1.132,-.246),.038,.096)
		m.cyl(ALERT if side>0 else BLUE,Vector3(x,1.14,-.184),.043,.065,14,Vector3.BACK)
		m.tube(CABLE,Vector3(x,1.096,-.246),Vector3(x,.853,-.246),.018)
	m.box(TRIM,Vector3(0,1.29,-.246),Vector3(.385,.045,.069),.006)
	m.box(DARK,Vector3(0,h-.033,-.246),Vector3(.39,.065,.14),.006)
	if index%3==0:
		_loose("empty_detergent_bottle",Vector3(-.14,.862,.04),12)

func _service_bays(unit: Array) -> void:
	var x := -.53*(float(unit[5])*.5-.49)
	_pendant(Vector3(x,4.76,4.53),"01   /   INSPECTION",ALERT)
	_pendant(Vector3(-5.71,3.82,9.71),"02   /   PARTS",BLUE)
	const STRIP := "pbr_metal_painted_yellow@damaged"
	for side: float in SIDE:
		m.box(STRIP,Vector3(x+side*3.56,.006,0),Vector3(.087,.009,10.11))
		m.box(STRIP,Vector3(x+side*2.812,.006,5.053),Vector3(1.56,.009,.088))
		m.box(STRIP,Vector3(-5.72+side*3.05,.006,6.4),Vector3(.087,.009,6.72))
	for j in 10:
		m.box(STRIP,Vector3(-8.408+j*.597,.006,9.854),Vector3(.129,.009,.526),0,Vector3(0,-37,0))
	m.box(DARK,Vector3(x,.006,4.36),Vector3(3.67,.011,.179))
	for j in 51:
		m.box(STEEL,Vector3(x-1.796+j*.072,.014,4.36),Vector3(.032,.006,.166))

func _loose(key: String, pos: Vector3, yaw := 0.0) -> void:
	kit.append([key,m.xform*Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),pos),LOOSE])

func _print(at: Vector3, words: String, height: float, color := "e6dfb9", lit := false) -> void:
	var sign := Label3D.new()
	sign.text = words
	sign.font_size = 48
	sign.pixel_size = height/36
	sign.double_sided = false
	sign.shaded = not lit
	sign.modulate = Color(color)
	sign.outline_size = 0
	sign.transform = m.xform.translated_local(at)
	sign.visibility_range_end = clampf(300*height,6,45)
	sign.visibility_range_end_margin = 2
	host.add_child(sign)

func _light(at: Vector3, radius: float, energy: float, color := "ffcf8f") -> void:
	var bulb := OmniLight3D.new()
	bulb.position = m.xform*at
	bulb.omni_range = radius
	bulb.light_energy = energy
	bulb.light_color = Color(color)
	bulb.omni_attenuation = 1.45
	bulb.distance_fade_enabled = true
	bulb.distance_fade_begin = 19
	bulb.distance_fade_length = 9
	host.add_child(bulb)

func _lamp(base: Vector3, nightstand: bool) -> void:
	m.push_at(base)
	m.cyl(DARK,Vector3(0,.012,0),.091,.024,24)
	m.tube(STEEL,Vector3(0,.023,0),Vector3(0,.046,0),.089,.048,24)
	m.tube(DARK,Vector3(0,.028,0),Vector3(0,.292,-.062),.012,.012,12)
	var joint := Vector3(0,.292,-.062)
	var head := Vector3(-.13,.467,.094)
	m.cyl(STEEL,joint,.024,.044,12,Vector3.RIGHT)
	for s: float in SIDE:
		m.tube(DARK,joint+Vector3.RIGHT*.016*s,head+Vector3.RIGHT*.016*s,.008)
	m.cyl(STEEL,head,.021,.061,12,Vector3.RIGHT)
	m.push_at(head,Vector3(-18,0,-23))
	m.tube(TRIM if nightstand else ENAMEL,Vector3(0,-.117,0),Vector3.ZERO,.102,.043,24)
	m.cyl(STEEL,Vector3(0,-.119,0),.105,.008,24)
	m.cyl("light_warm",Vector3(0,-.125,0),.097,.008,24)
	_light(Vector3(0,-.208,0),2.55 if nightstand else 1.91,1.05 if nightstand else .81)
	m.pop()
	m.pop()

func _form(pos: Vector3, theta: float, flag: String) -> void:
	m.push_at(pos,Vector3(0,theta,0))
	m.box("pbr_paper_kraft@aged",Vector3(0,.008,0),Vector3(.246,.016,.327),.0025)
	m.box(PAPER,Vector3(0,.018,0),Vector3(.216,.004,.293))
	m.box(flag,Vector3(-.029,.021,-.118),Vector3(.142,.001,.023))
	for row in 9:
		m.box(INK,Vector3(-.004,.021,-.08+.023*row),Vector3(.186,.001,.002))
		if row%3!=2:
			m.box(INK,Vector3(-.068,.021,-.089+.023*row),Vector3(.035+.008*row,.001,.005))
	m.box(STEEL,Vector3(0,.024,-.148),Vector3(.069,.008,.021),.002)
	m.tube(BLUE,Vector3(.113,.026,-.015),Vector3(.056,.026,.117),.005)
	m.pop()

func _monitor(pos: Vector3, angle: float, data: int) -> void:
	m.push_at(pos,Vector3(0,angle,0))
	m.box(DARK,Vector3(0,.009,-.061),Vector3(.236,.018,.195),.005)
	m.box(DARK,Vector3(0,.173,-.09),Vector3(.058,.33,.044),.007)
	m.tube(STEEL,Vector3(0,.322,-.085),Vector3(0,.322,-.02),.039,.039,16)
	m.push_at(Vector3(0,.327,0),Vector3(-5,0,0))
	m.box(CABLE,Vector3.ZERO,Vector3(.56,.335,.046),.008)
	m.box("screen_off",Vector3(0,.005,.024),Vector3(.533,.294,.005))
	m.box(BLUE,Vector3(0,.129,.028),Vector3(.524,.038,.002))
	m.box("light_green",Vector3(.24,-.154,.024),Vector3(.014,.004,.003))
	for j in 9:
		var y := .078-.022*j
		var length := .035+.017*((data+j*3)%8)
		m.box("screen",Vector3(-.201,y,.028),Vector3(.045,.005,.002))
		m.box("light_amber" if (data+j)%6==0 else "screen",Vector3(-.131+length*.5,y,.028),Vector3(length,.004,.002))
		m.box(BLUE,Vector3(.148,y,.028),Vector3(.143,.012,.002))
	_print(Vector3(0,.129,.031),["FLIGHT   /   STATUS","TRANSFER   /   ROLL","WEST JCC   /   SUPPLY"][data%3],.019,"d1e6d5",true)
	m.pop()
	m.pop()

func _desk(n: int, watch: bool) -> void:
	m.push_at(Vector3(0,.788,0))
	for s: float in SIDE:
		if watch or s<0:
			_monitor(Vector3(s*.296,0,-.19),-14*s,n+int(s)+1)
			m.tube(CABLE,Vector3(s*.318,.295,-.258),Vector3(s*.23,.015,-.457),.008)
			m.tube(CABLE,Vector3(s*.23,.015,-.457),Vector3(s*.23,-.15,-.508),.008)
	m.box(DARK,Vector3(0,.013,.156),Vector3(.451,.026,.156),.006)
	for row in 4:
		for col in 14:
			m.box("pbr_plastic_grey@aged",Vector3(-.198+.0303*col,.027,.106+row*.032),Vector3(.026,.009,.026),.002)
	m.sphere(CABLE,Vector3(.322,.014,.138),Vector3(.037,.023,.057),2)
	m.cyl(DARK,Vector3(.322,.034,.116),.009,.007,12,Vector3.RIGHT)
	m.tube(CABLE,Vector3(.322,.019,.084),Vector3(.356,.006,.032),.0025)
	m.tube(CABLE,Vector3(.356,.006,.032),Vector3(.342,.004,-.147),.0025)
	m.box(ENAMEL,Vector3(-.796,.075,.083),Vector3(.3,.15,.19),.009)
	m.box(CABLE,Vector3(-.796,.086,.183),Vector3(.27,.102,.018),.004)
	for j in 2:
		m.cyl(STEEL,Vector3(-.89+j*.043,.068,.206),.015,.029,14,Vector3.BACK)
	for j in 5:
		m.box(DARK,Vector3(-.74,.054+j*.014,.194),Vector3(.095,.008,.005))
	m.box("light_amber",Vector3(-.87,.11,.195),Vector3(.091,.012,.003))
	m.cyl(CABLE,Vector3(-.687,.261,.014),.005,.262,10)
	if n%3!=0:
		_form(Vector3(.601,0,.193),-9 if n%2 else 7,ALERT if n%4==0 else ENAMEL)
	else:
		for j in 3:
			m.box([BLUE,ENAMEL,TRIM][j],Vector3(.585,.016+j*.032,.177),Vector3(.216,.032,.306),.004,Vector3(0,2+j*3,0))
	if (watch and n%3!=1) or n%2:
		_lamp(Vector3(.818,0,-.257),false)
	else:
		_loose("photo_frame",Vector3(.799,0,-.219),-17)
	if n%4:
		_loose("chipped_ceramic_mug",Vector3(.838,0,.131),n*17%360)
	else:
		m.cyl("pbr_plastic_grey@dirty",Vector3(.824,.057,.167),.048,.114,18)
		for j in 4:
			m.tube([ALERT,DARK,BLUE,INK][j],Vector3(.824,.111,.167),Vector3(.78+.027*j,.203+j*.009,.175),.006)
	m.pop()
	m.box(DARK,Vector3(0,.707,-.485),Vector3(1.77,.098,.051),.005)
	m.tube(CABLE,Vector3(0,.689,-.493),Vector3(.041,.031,-.493),.014)

func _counter(role: String) -> void:
	m.push_at(Vector3(0,1.145,0))
	m.box(ENAMEL,Vector3(.43,.081,.235),Vector3(1.24,.166,.049),.007)
	_print(Vector3(.43,.081,.263),("FLIGHT RECORDS" if role=="Records" else "WEST JCC   /   DUTY"),.061)
	_form(Vector3(-.67,0,.143),4,ALERT)
	_lamp(Vector3(1.49,0,-.095),false)
	_loose("portable_radio",Vector3(-1.33,0,.049),23)
	m.pop()
	m.box("pbr_wood_dark@aged",Vector3(0,.411,.286),Vector3(3.39,.077,.043),.006)

func _brief() -> void:
	for s: float in SIDE:
		_form(Vector3(s*1.46,.771,s*.33),-6*s,BLUE)
		_loose("chipped_ceramic_mug",Vector3(s*1.74,.771,.36*s),-68*s)
	m.cyl(CABLE,Vector3(0,.8,0),.135,.061,18)
	m.cyl(STEEL,Vector3(0,.832,0),.102,.011,18)
	m.cyl("light_green",Vector3(0,.84,0),.021,.006,16)

func _map(center: Vector3, width: float) -> void:
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width,width*.574)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://data/field_maps/badlands_relief.res")
	mat.albedo_color = Color("978d76")
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission = Color("a5bba4")
	mat.emission_energy_multiplier = .32
	mat.roughness = .61
	quad.material = mat
	face.mesh = quad
	face.transform = m.xform.translated_local(center)
	face.visibility_range_end = 56
	host.add_child(face)
	m.box(DARK,center+Vector3.FORWARD*.061,Vector3(width+.132,width*.574+.13,.113),.012)
	for s: float in SIDE:
		m.box(STEEL,center+Vector3.UP*s*(width*.287+.022),Vector3(width+.1,.027,.037))
		m.box(STEEL,center+Vector3.RIGHT*s*(width*.5+.022),Vector3(.027,width*.574,.037))
	# Invented flight annotations only. FIELD OS remains authoritative.
	for j in 3:
		var pt := center+Vector3([-.26,.075,.326][j],[-.08,.08,-.026][j],0)*width+Vector3.BACK*.008
		m.cyl(ALERT,pt,.044,.009,18,Vector3.BACK)
		m.cyl(PAPER,pt+Vector3.BACK*.006,.021,.004,14,Vector3.BACK)

func _chart(at: Vector3, heading: String) -> void:
	m.push_at(at)
	m.box(DARK,Vector3.ZERO,Vector3(2.85,1.61,.118),.014)
	m.box(ENAMEL,Vector3(0,.607,.061),Vector3(2.71,.275,.011))
	_print(Vector3(0,.603,.077),heading,.109)
	for i in 5:
		var y := .322-i*.22
		m.box(TRIM,Vector3(0,y-.103,.062),Vector3(2.68,.012,.006))
		_print(Vector3(-.645,y,.069),["CARGO","ESCORT","TRANSFER","FUEL","RETURN"][i],.085)
		_print(Vector3(.598,y,.069),["04   /   HOLD","01   /   READY","03   /   CLOSED","02   /   READY","07   /   HOLD"][i],.077)
		m.cyl("light_amber" if i%2==0 else "light_green",Vector3(-1.19,y,.066),.037,.019,16,Vector3.BACK)
	m.pop()

func _watch() -> void:
	_map(Vector3(-12.46,2.36,-3.955),3.93)
	_chart(Vector3(-16.55,2.02,-4.001),"WEST JCC   /   AIRLIFT")
	m.box(ENAMEL,Vector3(-16.6,3.612,-4.016),Vector3(12.53,.086,.166),.008)
	for x: float in [-12.5,-16.6]:
		m.box(DARK,Vector3(x,3.767,-3.87),Vector3(2.37,.125,.42),.012)
		m.box("light_office",Vector3(x,3.692,-3.731),Vector3(2.22,.034,.12),.004)
		_light(Vector3(x,3.44,-3.33),4.75,1.36,"ffe3bf")
	for z: float in [-2.49,.44]:
		m.box(BLUE,Vector3(-8.32,1.005,z),Vector3(6.65,.522,.064),.008)
		m.box(STEEL,Vector3(-8.32,1.27,z),Vector3(6.71,.038,.074),.004)
		for x: float in [-11.6,-9.48,-7.16,-5.04]:
			m.box(STEEL,Vector3(x,.643,z),Vector3(.044,1.286,.083),.004)
		for x: float in [-9.48,-7.16]:
			m.box(BLUE,Vector3(x,1.002,z+.535),Vector3(.043,.49,1.012),.008)
			m.box(STEEL,Vector3(x,1.254,z+.535),Vector3(.059,.03,1.019),.004)
	# Suspended service tray and luminous shift identifier, hung over the desks.
	for x: float in [-11.48,-8.32,-5.16]:
		m.cyl(STEEL,Vector3(x,(h+2.92)*.5,.08),.015,h-2.92,12)
	m.box(STEEL,Vector3(-8.32,2.913,.08),Vector3(6.49,.086,.358),.007)
	m.box(ENAMEL,Vector3(-8.32,2.692,.116),Vector3(5.16,.405,.117),.009)
	_print(Vector3(-8.32,2.692,.182),"WEST  JCC     /     FLIGHT  DESK",.18,"e4d4ac",true)
	m.box("light_office",Vector3(-8.32,2.852,.231),Vector3(5.11,.038,.042),.005)

func _registry() -> void:
	_map(Vector3(-8.07,1.934,5.145),2.64)
	_chart(Vector3(5.96,1.83,5.107),"AIRLIFT    /    RECORDS")
	m.box(STEEL,Vector3(-4.5,2.52,10.24),Vector3(3.88,.083,.49),.008)
	for s: float in SIDE:
		m.cyl(STEEL,Vector3(-4.5+s*1.66,(2.54+h)*.5,10.24),.022,h-2.54)
		m.push_at(Vector3(-4.5,2.278,10.24),Vector3(0,90-90*s,0))
		m.box(ENAMEL,Vector3(0,0,.039),Vector3(3.62,.41,.056),.006)
		_print(Vector3(0,0,.072),"WEST  JCC     /     REGISTRY",.15)
		m.box("light_warm",Vector3(0,.184,.192),Vector3(3.12,.047,.081),.004)
		m.pop()
	_light(Vector3(-4.5,2.04,10.02),4.13,1.28)
	for j in 2:
		m.push_at(Vector3(-5.28+1.58*j,0,10.24),Vector3(0,180,0))
		_form(Vector3(0,1.145,.039),11-j*15,BLUE)
		m.pop()
	m.push_at(Vector3(-7.309,1.66,8.752),Vector3(0,90,0))
	_board()
	m.pop()
	for j in 5:
		m.push_at(Vector3(-6.1+.54*j,1.32,5.46),Vector3(0,j*2-4,0))
		m.box("pbr_paper_kraft@aged",Vector3(0,.128,0),Vector3(.42,.256,.416),.006)
		m.box(PAPER,Vector3(0,.274,0),Vector3(.432,.044,.433),.005)
		m.box(INK,Vector3(0,.136,.208),Vector3(.194,.074,.014),.003)
		_print(Vector3(0,.136,.218),"R    %02d"%(j+6),.042)
		m.pop()

func _board() -> void:
	m.box("pbr_wood_dark@aged",Vector3.ZERO,Vector3(1.88,1.074,.081),.011)
	m.box("pbr_wood_oak@aged",Vector3(0,0,.037),Vector3(1.795,.991,.022))
	for i in 9:
		var x := (i%5-2)*.329
		var y := .206-.437*floori(i/5.0)+.033*cos(i*3.81)
		m.push_at(Vector3(x,y,.055),Vector3(0,0,sin(i*1.4)*7))
		m.box(PAPER,Vector3.ZERO,Vector3(.24,.335,.007))
		m.box(BLUE if i%3 else ALERT,Vector3(0,.102,.005),Vector3(.196,.048,.005))
		for row in 6:
			m.box(INK,Vector3(-.012,.04-row*.028,.005),Vector3(.15-.033*sin(row*i),.005,.004))
		m.cyl(ALERT if i%2 else DARK,Vector3(0,.133,.013),.013,.026,12,Vector3.BACK)
		m.pop()

func _files(seed_value: int, papers: bool) -> void:
	for k in 4:
		var y: float = [.13,.64,1.15,1.65][k]
		for j in 2:
			if (k*3+j+seed_value)%7==0:
				continue
			var x := -.234+j*.47
			m.box("pbr_paper_kraft@aged" if papers else ENAMEL,Vector3(x,y+.16,0),Vector3(.416,.32,.394),.009)
			m.box(TRIM if papers else DARK,Vector3(x,y+.316,0),Vector3(.425,.056,.409),.005)
			m.box(PAPER,Vector3(x,y+.151,.2),Vector3(.169,.085,.009))
			m.box(INK,Vector3(x,y+.174,.206),Vector3(.144,.02,.006))
			m.box(ALERT if (k+j)%3==0 else BLUE,Vector3(x-.026,y+.139,.205),Vector3(.081,.009,.006))

func _tools(n: int) -> void:
	# Clip the inspection ticket between the hammer and bins on the pegboard.
	m.box(DARK,Vector3(0,1.443,-.322),Vector3(.238,.42,.031),.005)
	m.box(PAPER,Vector3(0,1.438,-.302),Vector3(.22,.374,.008))
	m.box(STEEL,Vector3(0,1.624,-.297),Vector3(.104,.043,.022),.004)
	for row in 6:
		m.box(INK,Vector3(0,1.51-row*.038,-.295),Vector3(.186,.006,.003))
	_print(Vector3(0,1.565,-.294),"WORK   %02d"%n,.025,"423d32")
	m.box("light_office",Vector3(0,1.846,-.27),Vector3(1.34,.017,.057),.003)
	m.cyl(DARK,Vector3(-.376,.971,.106),.063,.122,18)
	m.cyl(STEEL,Vector3(-.376,1.039,.106),.058,.014,18)
	m.cyl("pbr_steel_chrome",Vector3(-.376,1.05,.106),.042,.008,18)
	m.cyl(DARK,Vector3(-.376,1.054,.106),.029,.005,18)
	m.cyl(DARK,Vector3(-.06,.929,.13),.018,.286,16,Vector3.RIGHT)
	m.cyl(ALERT,Vector3(-.171,.941,.13),.03,.154,16,Vector3.RIGHT)

func _quarters(details: Array, block: int) -> void:
	var n := block
	for bit: Array in details:
		m.push_at(Vector3(bit[1],0,bit[2]),Vector3(0,bit[3],0))
		if bit[0]=="trunk":
			_trunk(n)
		else:
			_shower(n)
		var body := StaticBody3D.new()
		body.set_meta("surface","metal")
		body.set_meta("pen_resist",13.0)
		body.set_meta("thickness",.04)
		if bit[0]=="trunk":
			Zone.add_boxes(body,[[Vector3(0,.196,0),Vector3(bit[4],.392,bit[5])]],m.xform)
		else:
			for s: float in SIDE:
				Zone.add_boxes(body,[[Vector3(.748*s,1.005,0),Vector3(.058,2.01,1.32)]],m.xform)
		host.add_child(body)
		m.pop()
		n += 1
	for s: float in SIDE:
		for j in 3:
			var x := s*(6.52+j*5.7)
			m.box(ENAMEL,Vector3(x,2.42,-3.981),Vector3(1.17,.36,.07),.006)
			_print(Vector3(x,2.42,-3.939),"%s    %02d"%["A" if s<0 else "B",j+1],.18)
			_loose("kit_inst_switch_009",Vector3(x-.3,1.25,-4.007))
			_loose("kit_inst_socket_009",Vector3(x+.22,.41,-4.007))
	for piece: Array in [[4.7,"WASHROOM"],[12.89,"SHOWERS"],[20.41,"LAUNDRY"]]:
		m.push_at(Vector3(piece[0],2.41,3.065),Vector3(0,180,0))
		m.box(ENAMEL,Vector3.ZERO,Vector3(2.06,.41,.068),.008)
		_print(Vector3(0,0,.038),piece[1],.151)
		m.pop()
	m.box("pbr_tile_grey@aged",Vector3(12.4,.004,6.12),Vector3(20.12,.007,5.64))
	m.box("pbr_tile_cream@aged",Vector3(-15.312,1.458,-.2),Vector3(.095,1.487,2.534))
	_loose("coffee_maker",Vector3(-14.926,.926,.682),90)
	_loose("chipped_ceramic_mug",Vector3(-14.821,.926,.313),58)
	m.push_at(Vector3(-15.535,1.71,.082),Vector3(0,-90,0))
	_board()
	m.pop()
	m.push_at(Vector3(-6.936,.005,1.129))
	m.box("pbr_fabric_blue@weathered",Vector3.ZERO,Vector3(2.27,.009,2.91))
	for s: float in SIDE:
		m.box("pbr_fabric_grey@aged",Vector3(s*1.009,.006,0),Vector3(.089,.003,2.74))
		m.box("pbr_fabric_grey@aged",Vector3(0,.006,s*1.326),Vector3(1.943,.003,.088))
	m.pop()
	m.push_at(Vector3(-7.07,.435,1.113),Vector3(0,90,0))
	_loose("chipped_ceramic_mug",Vector3(.346,0,.059),42)
	for j in 4:
		m.box(PAPER,Vector3(.131-.074*j,.003,-.05*sin(j*4.21)),Vector3(.064,.002,.093),0,Vector3(0,-9+j*7,0))
		m.cyl(ALERT if j%2 else DARK,Vector3(.131-.074*j,.005,-.05*sin(j*4.21)),.011,.002)
	m.pop()
	for x: float in [3.16,4.32,5.48]:
		m.box(DARK,Vector3(x,1.52,3.273),Vector3(.763,.902,.069),.006)
		m.box("pbr_steel_chrome",Vector3(x,1.52,3.31),Vector3(.716,.855,.011),.003)
		_loose("soap_dispenser",Vector3(x+.465,1.079,3.246))

func _trunk(n: int) -> void:
	var paint := ENAMEL if n%4 else BLUE
	m.box(paint,Vector3(0,.183,0),Vector3(.918,.306,.509),.018)
	m.box(CABLE,Vector3(0,.326,0),Vector3(.925,.018,.522),.004)
	m.box(paint,Vector3(0,.363,0),Vector3(.935,.063,.529),.012)
	for side: float in SIDE:
		for end: float in SIDE:
			m.box(DARK,Vector3(side*.427,.04,end*.223),Vector3(.085,.08,.086),.008)
			m.box(STEEL,Vector3(side*.427,.367,end*.223),Vector3(.088,.059,.086),.006)
		m.box(STEEL,Vector3(side*.326,.299,.26),Vector3(.064,.134,.018),.004)
		m.box(DARK,Vector3(side*.326,.301,.273),Vector3(.031,.075,.018),.003)
		m.box(DARK,Vector3(side*.107,.234,.266),Vector3(.033,.056,.026),.004)
		m.tube(STEEL,Vector3(side*.107,.235,.27),Vector3(side*.107,.173,.308),.009)
	m.cyl(CABLE,Vector3(0,.173,.308),.015,.23,12,Vector3.RIGHT)
	_print(Vector3(0,.086,.259),"WEST    /    %03d"%n,.041)
	if n%4==1:
		_loose("shower_caddy",Vector3(-.143,.396,0),12)
	if n%4==3:
		_form(Vector3(.166,.396,0),17,BLUE)

func _blanket(n: int) -> void:
	# Wool draped over the mattress. Compression varies along the bound hem.
	var wool: String = ["pbr_fabric_blue@aged","pbr_fabric_grey@aged",
		"pbr_fabric_olive@aged","pbr_fabric_white@aged"][n%4]
	var curve := [Vector2(-.527,.347),Vector2(-.527,.542),Vector2(-.518,.589),Vector2(-.474,.609),
		Vector2(-.335,.614),Vector2(-.17,.618),Vector2(0,.612),Vector2(.18,.615),Vector2(.41,.61),
		Vector2(.49,.606),Vector2(.524,.572),Vector2(.528,.46),Vector2(.532,.381)]
	var rows: Array = []
	for j in 16:
		var vertices: Array[Vector3] = []
		for k in curve.size():
			var p: Vector2 = curve[k]
			var dz := .008*sin(k*.92+n)
			var fold := .006*sin(j*1.9+k*.72+n)+.003*cos(j*2.4+k*.22)
			vertices.append(Vector3(p.x+signf(p.x)*fold,p.y+fold,.301+.041*j+dz))
		rows.append(vertices)
	for j in 15:
		for k in curve.size()-1:
			var hint := Vector3(-1 if k<3 else 1,1,0)
			m.quad("pbr_fabric_white@aged" if j==2 else wool,rows[j][k],rows[j][k+1],rows[j+1][k+1],rows[j+1][k],hint)
			if j in [0,14]:
				var edge: int = 0 if not j else 15
				m.tube(wool,rows[edge][k],rows[edge][k+1],.009)
				if k>=2 and k<10:
					var a: Vector3 = rows[edge][k]
					var b: Vector3 = rows[edge][k+1]
					var down := Vector3.DOWN*.036
					m.quad(wool,a,b,b+down,a+down,Vector3.FORWARD if edge==0 else Vector3.BACK)

func _shower(n: int) -> void:
	m.box("pbr_tile_white@aged",Vector3(0,.034,0),Vector3(1.51,.065,1.32),.009)
	m.cyl(DARK,Vector3(0,.068,0),.084,.009,18)
	for s: float in SIDE:
		m.box(TRIM,Vector3(s*.747,1.06,0),Vector3(.054,1.904,1.29),.008)
		m.cyl(STEEL,Vector3(s*.747,1.043,.63),.024,2.086)
	m.box("pbr_tile_teal@aged",Vector3(0,1.14,-.628),Vector3(1.49,2.22,.064))
	m.cyl(STEEL,Vector3(0,1.421,-.548),.019,1.14)
	m.tube(STEEL,Vector3(0,1.981,-.548),Vector3(0,2.05,-.21),.015)
	m.tube(STEEL,Vector3(0,2.05,-.21),Vector3(0,1.961,-.195),.024,.081,18)
	m.cyl(DARK,Vector3(0,.986,-.563),.067,.123,14,Vector3.BACK)
	m.cyl(STEEL,Vector3(0,2.062,.63),.013,1.511,12,Vector3.RIGHT)
	var width := .39 if n%2 else 1.08
	var top := Vector3.ZERO
	var hem := Vector3.ZERO
	for j in 49:
		var x := -.696+j*width/48
		var z := .624+.038*cos(j*TAU/8)
		var next_top := Vector3(x,2.016,z)
		var next_hem := Vector3(x+.032,.174+.013*sin(j*.331),z+.019*sin(j*.675))
		if j:
			for s: float in SIDE:
				var offset := Vector3.BACK*s*.002
				m.quad("pbr_fabric_grey@aged",top+offset,next_top+offset,next_hem+offset,hem+offset,offset)
			m.tube("pbr_fabric_white@aged",hem,next_hem,.006)
		if j%8==0:
			m.tube(STEEL,Vector3(x,2.064,.631),next_top,.006)
		top = next_top
		hem = next_hem
