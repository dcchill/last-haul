extends "res://scripts/world/badlands/bend_building.gd"
## Local equipment pads, apron service and roadside utilities. The planner
## reserves the footprints and paths before the surface is graded.
const STAIN := "pbr_steel_dark@rusted"
const TANK := "pbr_metal_painted_white@weathered"
const CLOTH := "pbr_fabric_tan@aged"

static func populate(host: Node3D, groups := [], inspection := true) -> void:
	if groups.is_empty():
		groups = JSON.parse_string(FileAccess.get_file_as_string("res://Documentation/Badlands/redrock/yards.json"))
	for row: Dictionary in groups:
		var group: MapBuilding = load("res://scripts/world/badlands/work_yard.gd").new()
		host.add_child(group)
		group.name = row.name
		group.position = Vector3(row.anchor[0],row.anchor[1],row.anchor[2])
		group.rotation_degrees.y = row.yaw
		group.preview = inspection
		group.build(row)

func _tower() -> void:
	m.cyl(BLOCK,Vector3(0,.273,0),.541,.746,20)
	solid(Vector3(0,.355,0),Vector3(.97,.71,.97))
	m.cyl(IRON,Vector3(0,.683,0),.349,.083,16)
	m.tube(GALV,Vector3(0,.701,0),Vector3(0,15.173,0),.224,.107,18)
	solid(Vector3(0,7.8,0),Vector3(.38,14.8,.38))
	for i in 8:
		var t := i*PI*.25
		m.cyl(GALV,Vector3(.296*sin(t),.771,.296*cos(t)),.043,.137,6)
	for y in [1.49,3.71,7.01,10.883,14.846]:
		m.cyl(IRON,Vector3(0,y,0),.243-y*.007,.078,18)
	m.box(GREY,Vector3(0,1.383,.261),Vector3(.375,.591,.239),.011)
	m.box(IRON,Vector3(.109,1.361,.398),Vector3(.042,.184,.05),.003)
	for y in [14.012,14.996]:
		m.box(IRON,Vector3(0,y,.167),Vector3(3.292,.158,.139),.006)
		for x in [-1.278,-.426,.426,1.278]:
			m.push_at(Vector3(x,y,.396),Vector3(23.,x*13.,0))
			m.tube(GREY,Vector3(0,0,-.171),Vector3(0,0,.162),.197,.387,16)
			m.cyl(IRON,Vector3(0,0,.163),.401,.082,24,Vector3.BACK)
			m.cyl("light_office",Vector3(0,0,.21),.366,.021,24,Vector3.BACK)
			m.pop()
	for s: float in SIDES:
		m.tube(GALV,Vector3(0,13.14,0),Vector3(s*1.452,14.011,.149),.033)
		m.tube(GALV,Vector3(s*1.419,14.011,.14),Vector3(s*1.419,15.,.14),.033)
	var lamp := SpotLight3D.new()
	lamp.transform = m.xform*Transform3D(Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,-.628),Vector3(0,14.73,.659))
	lamp.spot_range = 59.
	lamp.spot_angle = 49.
	lamp.spot_attenuation = .72
	lamp.light_color = Color("ffebc4")
	lamp.light_energy = 5.3
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 720. if layout.name.begins_with("Flight line") else 215.
	lamp.distance_fade_length = 138. if layout.name.begins_with("Flight line") else 62.
	if layout.name.begins_with("Flight line"):
		lamp.spot_range = 73.
		lamp.light_energy = 7.8
	add_child(lamp)

func _radio() -> void:
	panel(BLOCK,Vector3(0,.183,0),Vector3(4.593,.384,4.593),.025)
	for i in 8:
		var paint := WHITE if i%2==0 else RED
		var r := 1.548-i*.116
		var y := .361+i*3.79
		for j in 4:
			m.push_at(Vector3(0,y,0),Vector3(0,j*90.,0))
			var p := Vector3(r,0,r)
			var u := Vector3(r-.116,3.79,r-.116)
			m.tube(paint,p,u,.098-i*.004,.094-i*.004,12)
			m.tube(paint,p,Vector3(-r,0,r),.061)
			m.tube(paint,p,Vector3(-u.x,u.y,u.z),.047)
			m.tube(paint,Vector3(-r,0,r),u,.043)
			solid(Vector3(0,1.895,r-.055),Vector3(2*r,3.79,.157))
			m.pop()
	m.cyl(IRON,Vector3(0,30.71,0),.934,.14,18)
	m.cyl(GALV,Vector3(0,33.659,0),.112,5.89,16)
	m.cyl("light_amber",Vector3(0,36.644,0),.139,.401,16)
	for i in 3:
		m.push_at(Vector3(0,25.618-i*4.439,0),Vector3(0,37+i*111,0))
		m.cyl(IRON,Vector3(0,0,1.275),.077,1.817,16,Vector3.BACK)
		m.tube(GREY,Vector3(0,0,1.371),Vector3(0,0,2.446),.194,1.253,32)
		m.cyl(WHITE,Vector3(0,0,2.467),1.253,.122,40,Vector3.BACK)
		m.cyl(GREY,Vector3(0,0,2.755),.058,.481,16,Vector3.BACK)
		m.cyl(RED,Vector3(0,0,3.02),.109,.126,14,Vector3.BACK)
		m.pop()

func _tank(tag: String) -> void:
	m.cyl(CONCRETE,Vector3(0,.128,0),4.101,.301,48)
	m.cyl(STAIN,Vector3(0,.453,0),3.761,.411,48)
	m.cyl(TANK,Vector3(0,4.279,0),3.644,7.476,64)
	m.tube(TANK,Vector3(0,8.009,0),Vector3(0,8.878,0),3.729,.577,64)
	for y in [.611,2.543,4.445,6.346,7.999]:
		m.cyl(GREY,Vector3(0,y,0),3.685,.061,48)
	m.cyl(RED,Vector3(0,6.58,0),3.656,.411,64)
	m.cyl(GREY,Vector3(0,8.918,0),.625,.124,24)
	m.cyl(IRON,Vector3(0,9.196,0),.181,.648,20)
	m.tube(GALV,Vector3(0,9.534,0),Vector3(0,9.662,0),.36,.13,20)
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 3.677
	cylinder.height = 8.092
	var collision := CollisionShape3D.new()
	collision.shape = cylinder
	collision.transform = m.xform.translated_local(Vector3.UP*4.046)
	fixed.add_child(collision)
	for i in 24:
		m.push_at(Vector3.ZERO,Vector3(0,15*i,0))
		var a := Vector3(0,8.061,3.542)
		var b := Vector3(3.542*sin(PI/12.),a.y,3.542*cos(PI/12.))
		m.cyl(GALV,a+Vector3.UP*.525,.033,1.106,12)
		m.box(GREY,Vector3(0,4.39,3.636),Vector3(.033,7.521,.063))
		for y in [.599,1.067]:
			m.tube(GALV,a+Vector3.UP*y,b+Vector3.UP*y,.033)
		m.pop()
	m.box(GREEN,Vector3(0,3.536,3.689),Vector3(2.266,.978,.085),.008)
	stencil(Vector3(0,3.55,3.741),tag,.38)
	m.push_at(Vector3.ZERO,Vector3(0,46,0))
	for s: float in SIDES:
		m.cyl(GALV,Vector3(s*.291,4.846,3.901),.036,8.488,12)
		for y in [1.,3.,5.,7.961]:
			m.box(IRON,Vector3(s*.294,y,3.755),Vector3(.066,.085,.316))
	for i in 29:
		m.cyl(GREY,Vector3(0,.674+i*.291,3.908),.023,.602,10,Vector3.RIGHT)
	m.pop()
	m.cyl(RED,Vector3(-.939,.886,3.652),.226,.841,16,Vector3.BACK)
	m.cyl(IRON,Vector3(-.939,.886,4.084),.319,.133,18,Vector3.BACK)

func _sign(tag: String) -> void:
	for s: float in SIDES:
		m.cyl(IRON,Vector3(s*1.682,.789,0),.078,2.732,16)
		m.cyl(BLOCK,Vector3(s*1.682,-.159,0),.209,.722,16)
		solid(Vector3(s*1.682,.784,0),Vector3(.183,2.603,.183))
	panel(GREEN,Vector3(0,1.736,.091),Vector3(4.111,1.09,.123),.009)
	stencil(Vector3(0,1.729,.16),tag,.39)
	for s: float in SIDES:
		m.box(WHITE,Vector3(0,1.734+s*.476,.153),Vector3(3.977,.03,.014))
		m.box(WHITE,Vector3(s*1.982,1.734,.153),Vector3(.036,.973,.014))

# Salvaged PV strings. A twisted southern rail left a missing module
# and a loose jumper. Aluminium boxes, rails and sockets remain on the back.
const PV := "pbr_metal_painted_blue@weathered"
const DUST := "pbr_gravel_brown@dirty"
var preview := true
var airframes := preload("res://scripts/world/badlands/airframes.gd").new()
var salvage := {}

func _string(damaged: bool) -> void:
	for i in 5:
		var x := -7.32+i*3.66
		m.cyl(BLOCK,Vector3(x,.148,0),.243,.377,12)
		m.box(GALV,Vector3(x,1.,0),Vector3(.144,1.986,.112),.006)
		solid(Vector3(x,.99,0),Vector3(.211,1.98,.21))
		for s: float in SIDES:
			m.tube(GALV,Vector3(x,.507,0),Vector3(x,1.804-.779*s,1.355*s),.038)
		m.box(IRON,Vector3(x,1.804,0),Vector3(.115,.143,3.774),.004,Vector3(30.,0,0))
	m.push_at(Vector3(0,1.914,0),Vector3(30.,0,0))
	for s: float in SIDES:
		m.box(GALV,Vector3(0,-.062,1.56*s),Vector3(16.81,.096,.069))
	m.box(GALV,Vector3(0,-.062,0),Vector3(16.81,.096,.114))
	for j in 15:
		var x := 1.112*(j-7)
		for s: float in SIDES:
			if damaged and (j==4 or (j==6 and s>0.)):
				m.tube(SEAL,Vector3(x,0,.41*s),Vector3(x-.256,-.879,.117*s),.015)
				continue
			var at := Vector3(x,.013,s*1.031)
			m.box(GALV,at,Vector3(1.102,.048,2.038),.007)
			m.box(PV,at+Vector3.UP*.026,Vector3(1.052,.007,1.977))
			m.box(IRON,at+Vector3(0,-.049,-s*.793),Vector3(.221,.076,.136))
			m.tube(SEAL,at+Vector3(0,-.076,-s*.79),Vector3(x+.476,-.141,s*.097),.011)
			for k in [-1,0,1]:
				m.box(GREY,at+Vector3(.266*k,.031,0),Vector3(.005,.004,1.966))
			for k in range(-4,5):
				m.box(GREY,at+Vector3(0,.031,.198*k),Vector3(1.057,.004,.004))
			if damaged:
				solid(at,Vector3(1.105,.079,2.05))
	if not damaged:
		solid(Vector3.ZERO,Vector3(16.692,.082,4.118))
	m.pop()

func _island() -> void:
	panel(BLOCK,Vector3(0,.081,0),Vector3(12.3,.165,1.728),.045)
	for s: float in SIDES:
		m.box(OCHRE,Vector3(0,.086,s*.862),Vector3(12.213,.106,.012))
		var x := s*4.931
		m.cyl(IRON,Vector3(x,.258,0),.27,.221,16)
		m.cyl(WHITE,Vector3(x,2.49,0),.188,4.38,20)
		solid(Vector3(x,2.383,0),Vector3(.39,4.766,.39))
		for t: float in SIDES:
			m.tube(RED,Vector3(x,3.417,0),Vector3(x,4.551,t*1.351),.084)
			m.cyl(OCHRE,Vector3(5.651*s,.582,t*.553),.079,.952,14)
			solid(Vector3(5.651*s,.528,t*.553),Vector3(.161,1.056,.161))
		m.cyl(OCHRE,Vector3(s*5.651,1.01,0),.078,1.196,14,Vector3.BACK)
		# Enamel pump, recessed price and volume wheels, cradle and slack hose.
		m.push_at(Vector3(s*2.831,.161,0),Vector3(0,90.*(1.-s),0))
		panel(RED,Vector3(0,.414,0),Vector3(.927,.837,.567),.038)
		panel(WHITE,Vector3(0,1.167,0),Vector3(1.027,.755,.627),.044)
		m.box(RED,Vector3(0,1.55,0),Vector3(1.051,.071,.65),.017)
		for t: float in SIDES:
			m.push_at(Vector3(0,0,0),Vector3(0,90.*(1.-t),0))
			m.box(IRON,Vector3(0,1.212,.317),Vector3(.813,.444,.018),.005)
			stencil(Vector3(0,1.307,.333),"  1 9 . 3 7  ",.097)
			stencil(Vector3(0,1.091,.333),"  0 7 . 6 1  ",.091)
			stencil(Vector3(0,.614,.294),"REGULAR",.092)
			for k in 9:
				m.box(STAIN,Vector3(0,.172+.027*k,.284),Vector3(.568,.009,.012))
			m.pop()
		var last := Vector3(.461,1.422,0)
		for i in 21:
			var t := float(i)/20.
			var a := Vector3(.536+.162*sin(PI*t),1.364-1.116*sin(PI*t)-.392*t,-.217*sin(TAU*t))
			m.tube(SEAL,last,a,.032)
			last = a
		m.tube(IRON,last,Vector3(.611,1.232,0),.062)
		m.pop()
	m.box(RED,Vector3(0,4.553,0),Vector3(13.831,.303,6.905),.012)
	m.box(WHITE,Vector3(0,4.387,0),Vector3(13.63,.061,6.786),.011)
	for s: float in SIDES:
		stencil(Vector3(0,4.555,s*3.461),"L A S T      C H A N C E",.208,"efdfbf",90.*(1.-s))
		var a := Vector3(-7,4.722,s*3.5)
		var b := Vector3(7,4.722,s*3.5)
		var c := Vector3(3.5,6.03,0)
		var d := Vector3(-3.5,6.03,0)
		m.quad(RED,a,b,c,d,Vector3.UP)
		m.poly(RED,[Vector3(s*7,4.722,-3.5),Vector3(s*7,4.722,3.5),Vector3(s*3.5,6.03,0)],Vector3.UP)
		m.tube(STAIN,a,d,.052)
		m.tube(STAIN,b,c,.052)
		for j in 35:
			var x := j*.397-6.75
			var end := minf(3.5,7.-absf(x))
			m.tube(STAIN,Vector3(x,4.722,s*3.5),Vector3(x,4.722+end*.374,s*(3.5-end)),.014)
		for x in [-4.,0.,4.]:
			m.box(GREY,Vector3(x,4.321,s*1.87),Vector3(1.482,.095,.433),.011)
	m.tube(STAIN,Vector3(-3.5,6.03,0),Vector3(3.5,6.03,0),.073)
	solid(Vector3(0,4.56,0),Vector3(13.816,.41,6.899))
func _crusher() -> void:
	# Hopper and eccentric motor on a bolted frame. The rising conveyor
	# has a dark rubber return, idle rollers and a railed service catwalk.
	for s: float in SIDES:
		for t: float in SIDES:
			var x := -9.543+s*2.05
			panel(BLOCK,Vector3(x,.232,t*2.05),Vector3(.947,.488,.944),.019)
			panel(STAIN,Vector3(x,2.363,t*2.05),Vector3(.308,4.261,.314),.007)
			m.tube(IRON,Vector3(x,.452,t*2.05),Vector3(x-s*4.1,4.267,t*2.05),.075)
		m.box(STAIN,Vector3(-9.543,4.413,s*2.05),Vector3(5.443,.396,.287))
	m.push_at(Vector3(-9.543,0,0),Vector3.ZERO)
	m.cyl(IRON,Vector3(0,3.482,0),1.389,3.225,28)
	m.tube(OCHRE,Vector3(0,4.604,0),Vector3(0,7.965,0),1.623,3.811,8,false,PI/8.)
	m.tube(STAIN,Vector3(0,4.609,0),Vector3(0,7.964,0),1.553,3.729,8,false,PI/8.)
	for i in 8:
		m.push_at(Vector3.ZERO,Vector3(0,i*45.+22.5,0))
		m.tube(STAIN,Vector3(0,4.49,1.613),Vector3(0,8.,3.851),.121)
		m.tube(STAIN,Vector3(0,7.949,3.851),Vector3(2.722,7.949,2.722),.151)
		m.pop()
	m.cyl(GREY,Vector3(0,3.523,1.804),.911,1.947,24,Vector3.BACK)
	m.cyl(RED,Vector3(0,3.523,2.852),.737,.239,24,Vector3.BACK)
	solid(Vector3(0,5.221,0),Vector3(3.751,5.66,3.751))
	m.pop()
	m.push_at(Vector3(1.358,3.664,0),Vector3(0,0,13.974))
	panel(SEAL,Vector3.ZERO,Vector3(23.415,.161,1.491),.031)
	m.box(SEAL,Vector3(0,-.634,0),Vector3(23.427,.101,1.412))
	for s: float in SIDES:
		m.cyl(IRON,Vector3(11.666*s,-.322,0),.428,1.744,24,Vector3.BACK)
		m.box(OCHRE,Vector3(0,-.442,.844*s),Vector3(23.862,.389,.191),.014)
	for i in 32:
		m.cyl(GREY,Vector3(-11.377+i*.734,-.228,0),.176,1.754,12,Vector3.BACK)
	panel(STAIN,Vector3(0,-.264,1.494),Vector3(21.939,.163,1.137))
	for i in 14:
		m.cyl(OCHRE,Vector3(-10.759+i*1.647,.342,2.006),.048,1.153,10)
	for y in [.407,.869]:
		m.cyl(OCHRE,Vector3(0,y,2.006),.046,21.982,10,Vector3.RIGHT)
	solid(Vector3(0,.373,2.006),Vector3(21.982,1.126,.087))
	m.pop()
	for x in [-2.,4.,10.]:
		var y: float = 2.772+.249*(x-1.358)
		for s: float in SIDES:
			m.tube(STAIN,Vector3(x,0,1.614*s),Vector3(x,y,.764*s),.173)
			solid(Vector3(x,y*.5,1.19*s),Vector3(.318,y+.281,.32),Vector3(-s*rad_to_deg(atan(.86/y)),0,0))
			m.cyl(BLOCK,Vector3(x,.143,1.614*s),.421,.352,12)
	m.tube(DUST,Vector3(12.91,-.11,0),Vector3(12.757,3.441,.391),4.616,.153,14)
	solid(Vector3(12.81,.652,0),Vector3(4.798,1.471,4.798))

func _target(tag: String) -> void:
	for s: float in SIDES:
		panel(STAIN,Vector3(.89*s,.074,0),Vector3(.114,.181,1.815))
		panel(GALV,Vector3(.89*s,1.144,0),Vector3(.095,2.27,.093))
		m.tube(GREY,Vector3(.89*s,.143,.856),Vector3(.89*s,1.083,0),.047)
	m.cyl(IRON,Vector3(0,2.167,0),.065,2.068,12,Vector3.RIGHT)
	m.cyl(WHITE,Vector3(0,1.353,0),.644,.058,32,Vector3.BACK)
	m.cyl(RED,Vector3(0,1.353,.031),.216,.007,28,Vector3.BACK)
	for s: float in SIDES:
		m.box(SEAL,Vector3(s*.287,2.,-.049),Vector3(.082,.439,.035))
	stencil(Vector3(0,1.333,.04),tag,.221)
	solid(Vector3(0,1.35,0),Vector3(1.196,1.197,.102))

func _container(code: String) -> void:
	var paint := [GREEN,WHITE,PV,GREY][code.unicode_at(code.length()-1)%4] as String
	panel(paint,Vector3(0,1.31,0),Vector3(2.315,2.475,5.851),.011)
	for s: float in SIDES:
		m.push_at(Vector3.ZERO,Vector3(0,90.*(s-1.),0))
		for t: float in SIDES:
			m.box(STAIN,Vector3(t*1.134,1.303,2.924),Vector3(.159,2.579,.139),.007)
			for y in [.076,2.519]:
				m.box(IRON,Vector3(t*1.127,y,2.934),Vector3(.176,.152,.166),.006)
				m.box(SEAL,Vector3(t*1.127,y,3.019),Vector3(.098,.058,.012),.005)
		for y in [.101,2.49]:
			m.box(paint,Vector3(0,y,2.917),Vector3(2.365,.145,.117),.005)
			m.box(STAIN,Vector3(1.145,y,0),Vector3(.105,.144,5.839),.004)
		for j in 22:
			m.box(paint,Vector3(1.171,1.311,j*.256-2.683),Vector3(.071,2.336,.152),.028)
		if s>0.:
			for t: float in SIDES:
				m.box(paint,Vector3(.521*t,1.306,2.939),Vector3(1.021,2.218,.05),.009)
				for j in 4:
					m.box(GALV,Vector3(1.016*t,.376+j*.601,2.982),Vector3(.198,.073,.061),.013)
				for x in [.162,.839]:
					m.cyl(GALV,Vector3(t*x,1.303,2.993),.022,2.383,12)
					m.box(IRON,Vector3(t*x,.951,3.014),Vector3(.067,.184,.033))
				m.box(GALV,Vector3(t*.489,.936,3.019),Vector3(.622,.035,.023),.005)
			m.box(IRON,Vector3(.494,2.117,2.979),Vector3(.589,.347,.022))
			stencil(Vector3(.494,2.117,2.993),code,.094)
		else:
			for j in 8:
				m.box(paint,Vector3(j*.25-.875,1.308,2.948),Vector3(.142,2.304,.059),.023)
		m.pop()
	for j in 19:
		m.box(paint,Vector3(0,2.56,.285*j-2.574),Vector3(2.227,.043,.094),.008)

func _register(id: String) -> void:
	if preview:
		var papers := preload("res://scripts/lore/evidence_props.gd").build(id,[])
		papers.transform = m.xform
		add_child(papers)
		var size: Vector3 = papers.get_meta("size")
		solid(Vector3(0,.402,0),Vector3(size.x*.88,.804,size.z*.89))
	# Fold-out rain hood with a rolled lip. Its two feet bolt to the
	# hardstand behind the recorder so the operator can stand up.
	if id=="bl_boneyard":
		return
	var color := GREEN if id=="bl_range" else GREY
	for s: float in SIDES:
		m.cyl(STAIN,Vector3(.946*s,1.166,-.521),.051,2.393,12)
		m.cyl(GALV,Vector3(.946*s,.062,-.521),.119,.134,12)
		solid(Vector3(.946*s,1.19,-.521),Vector3(.107,2.381,.107))
		m.tube(GREY,Vector3(.946*s,1.689,-.52),Vector3(.946*s,2.39,.597),.032)
		m.box(GALV,Vector3(.946*s,2.34,.163),Vector3(.061,.077,1.5),.004,Vector3(-5.,0,0))
	m.box(color,Vector3(0,2.399,.153),Vector3(2.326,.041,1.593),.009,Vector3(-5.,0,0))
	for i in 12:
		m.box(color,Vector3(.19*i-1.045,2.432,.153),Vector3(.026,.035,1.596),.005,Vector3(-5.,0,0))
	m.cyl(GALV,Vector3(0,2.467,.95),.041,2.364,16,Vector3.RIGHT)
	m.box(IRON,Vector3(0,2.317,-.101),Vector3(1.027,.071,.142),.007)
	m.box(WHITE,Vector3(0,2.271,-.101),Vector3(.959,.034,.084),.006)

func _equipment(item: Array,flight: RefCounted) -> void:
	match item[0]:
		"mast": _radio()
		"airframe": airframes.place(self,m.xform,int(item[4]),salvage)
		"solar": _string(item[4]=="1")
		"target": _target(item[4])
		"crusher": _crusher()
		"island": _island()
		"field_desk": _register(item[4])
		"iso": _container(item[4])
		"stores","cargo":
			if preview:
				fitting("metal_crate" if item[0]=="stores" else "crate",m.xform)
		"tower_light": _tower()
		"jet_store": _tank(item[4])
		"sign": _sign(item[4])
		"tow_stairs": flight._steps()
		"tow_cart": flight._cart()
		"wind":
			m.cyl(GALV,Vector3(0,4.824,0),.074,9.73,16)
			m.cyl(IRON,Vector3(0,.277,0),.214,.554,16)
			solid(Vector3(0,4.834,0),Vector3(.18,9.668,.18))
			m.cyl(GALV,Vector3(.238,9.518,0),.397,.041,26,Vector3.RIGHT)
			for i in 7:
				var a := Vector3(.254+i*.407,9.518-.014*i*i,0)
				var b := Vector3(.254+(i+1)*.407,9.518-.014*(i+1)*(i+1),0)
				m.tube(RED if i%2==0 else CLOTH,a,b,.397-i*.037,.36-i*.037,24,false)
		"jet_valve":
			panel(IRON,Vector3(0,.177,0),Vector3(1.163,.389,2.336),.009)
			m.cyl(GREY,Vector3(0,1.117,0),.143,2.316,20)
			m.box(GREEN,Vector3(0,1.491,0),Vector3(.767,.921,.584),.031)
			m.cyl(IRON,Vector3(0,1.623,.331),.231,.119,28,Vector3.BACK)
			m.cyl(WHITE,Vector3(0,1.623,.402),.182,.02,26,Vector3.BACK)
			m.tube(RED,Vector3(0,1.623,.418),Vector3(.118,1.677,.418),.015,.003)
			solid(Vector3(0,1.119,0),Vector3(.791,2.212,.683))
		"barrier":
			panel(CONCRETE,Vector3(0,.116,0),Vector3(3.169,.246,.674),.019)
			panel(BLOCK,Vector3(0,.532,0),Vector3(3.14,.747,.22),.008)
			for s: float in SIDES:
				m.box(BLOCK,Vector3(0,.298,s*.202),Vector3(3.14,.313,.21),.013,Vector3(-s*38.,0,0))
				m.box(OCHRE,Vector3(0,.764,s*.113),Vector3(3.118,.139,.014))
		"gate_arm":
			panel(IRON,Vector3(0,.612,0),Vector3(.425,1.223,.406),.017)
			m.box(OCHRE,Vector3(0,1.149,0),Vector3(.47,.377,.466),.021)
			m.cyl(GALV,Vector3(0,1.131,.249),.12,.231,16,Vector3.BACK)
			m.push_at(Vector3(0,1.116,.362),Vector3(0,0,-5))
			m.box(WHITE,Vector3(0,1.937,0),Vector3(.141,4.486,.088),.006)
			solid(Vector3(0,1.937,0),Vector3(.141,4.486,.088))
			for i in 8:
				m.box(RED,Vector3(0,.456+.474*i,0),Vector3(.146,.24,.092))
			m.pop()
		_: fitting(item[0],m.xform)

func build(plan: Dictionary) -> void:
	begin(plan)
	var w: float = plan.pad[0]
	var d: float = plan.pad[1]
	if w>0 and not plan.gravel:
		panel(CONCRETE,Vector3(0,-.234,0),Vector3(w,.468,d),.009)
		for i in range(1,ceili(w/5.)):
			m.box(IRON,Vector3(5.*i-w*.5,.001,0),Vector3(.016,.002,d))
		for j in range(1,ceili(d/5.)):
			m.box(IRON,Vector3(0,.001,5.*j-d*.5),Vector3(w,.002,.016))
	var flight := preload("res://scripts/world/badlands/duty_flight.gd").new()
	flight.room = self
	flight.m = m
	for row: Array in plan.items:
		m.push_at(Vector3(row[1],0.,row[2]),Vector3(0,row[3],0))
		_equipment(row,flight)
		m.pop()
	close_shell({PV:"18263a",TANK:"dcdac9",GREEN:"394e44",GREY:"787c74",WHITE:"dfdbca"})
	# MapBuilding.finish assumes its furniture is indoors. These stands are open.
	for piece: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		if piece is Label3D or piece.name in ["Mesh","PrintedEvidence"] or piece.name.begins_with("airframe"):
			continue
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		piece.visibility_range_end = 550.
		piece.visibility_range_end_margin = 50.
