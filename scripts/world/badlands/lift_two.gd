extends "res://scripts/world/badlands/bend_building.gd"
## The lift station at the north crossing. Heavy work stays in the tall
## crane bay. The low yard addition steps out around a meter desk.
const ENAMEL := "pbr_metal_painted_blue@weathered"
const TILE := "pbr_tile_grey@dirty"
const PLASTER := "pbr_drywall_cream@aged"
const DARK := "pbr_brick_dark@weathered"
const PAPER := "pbr_paper_offwhite@aged"
var crew := preload("res://scripts/world/badlands/facility.gd").new()

func _motor(tag: String) -> void:
	# Grouted base, foot flange, volute and a vertical ribbed motor.
	panel(CONCRETE,Vector3(0,.132,-.27),Vector3(1.976,.264,3.633),.017)
	solid(Vector3(0,1.794,0),Vector3(1.366,3.064,1.38))
	solid(Vector3(0,.747,-1.467),Vector3(.756,.924,1.669))
	m.cyl(IRON,Vector3(0,.31,0),.752,.104,38)
	m.tube(ENAMEL,Vector3(0,.36,0),Vector3(0,.638,0),.649,.548,36)
	m.sphere(ENAMEL,Vector3(0,.839,0),Vector3(.574,.481,.574),4)
	m.cyl(ENAMEL,Vector3(0,1.207,0),.384,.423,28)
	m.cyl(IRON,Vector3(0,1.549,0),.118,.641,24)
	for i in 4:
		m.push_at(Vector3.ZERO,Vector3(0,45.+i*90.,0))
		m.tube(ENAMEL,Vector3(.427,1.179,0),Vector3(.339,1.851,0),.085,.064,14)
		m.pop()
	m.cyl(SEAL,Vector3(0,1.873,0),.55,.157,36)
	m.cyl(ENAMEL,Vector3(0,2.404,0),.428,1.049,40)
	for i in 32:
		m.push_at(Vector3.ZERO,Vector3(0,11.25*i,0))
		m.box(ENAMEL,Vector3(.456,2.418,0),Vector3(.125,.911,.031),.005)
		m.pop()
	# Fan shroud and a rolled cap. Raised studs retain the bottom plate.
	m.tube(ENAMEL,Vector3(0,2.913,0),Vector3(0,3.151,0),.529,.44,36)
	m.cyl(IRON,Vector3(0,3.152,0),.392,.035,36)
	for i in range(-7,8):
		var r := .05*i
		m.cyl(GALV,Vector3(r,3.183,0),.009,2.*sqrt(.1444-r*r),10,Vector3.BACK)
	for row: Array in [[.357,.679],[1.939,.495]]:
		for i in 12:
			m.push_at(Vector3.ZERO,Vector3(0,i*30.,0))
			m.cyl(GALV,Vector3(row[1],row[0],0),.037,.08,6)
			m.cyl(IRON,Vector3(row[1],row[0]+.044,0),.019,.046,12)
			m.pop()
	m.box(IRON,Vector3(0,2.368,.518),Vector3(.539,.417,.214),.019)
	m.box(WHITE,Vector3(0,2.368,.634),Vector3(.49,.319,.018),.005)
	stencil(Vector3(0,2.37,.648),tag,.171,"284439")
	m.cyl(ENAMEL,Vector3(0,.841,-1.135),.222,1.698,28,Vector3.BACK)
	for z in [-.704,-.801,-1.47]:
		m.cyl(IRON,Vector3(0,.841,z),.293,.074,30,Vector3.BACK)
		for n in 10:
			var t := n*TAU/10.
			m.cyl(GALV,Vector3(.267*sin(t),.841+.267*cos(t),z),.022,.158,6,Vector3.BACK)
	# Discharge turns down through a sleeve in the plinth.
	var last := Vector3(0,.841,-1.668)
	for j in 9:
		var t := (j+1)*PI/18.
		var p := Vector3(0,.506+.335*cos(t),-1.668-.335*sin(t))
		m.tube(ENAMEL,last,p,.226,.226,28)
		last = p
	m.cyl(ENAMEL,Vector3(0,.278,-2.003),.225,.56,28)
	m.cyl(IRON,Vector3(0,.305,-2.003),.32,.084,28)
	m.tube(GALV,Vector3(.241,.976,.197),Vector3(.671,1.532,.211),.028,.027,14)
	m.cyl(IRON,Vector3(.68,1.617,.211),.117,.086,28,Vector3.BACK)
	m.cyl(PAPER,Vector3(.68,1.617,.26),.102,.012,28,Vector3.BACK)
	m.tube(RED,Vector3(.68,1.617,.27),Vector3(.61,1.581,.27),.009,.004,9)

func _hall() -> void:
	var low: float = layout.points.annex_ceiling
	for part: Array in layout.parts:
		var q := part.duplicate()
		var small: bool = (q[0]=="x" and q[2]>=2.16) or (q[0]=="z" and q[1]>2)
		if small:
			q[6] = minf(q[6],low)
		masonry(q,BLOCK if small else DARK,PLASTER,TILE,ENAMEL,.937)
	for wall: Array in layout.walls:
		for gap: Array in wall[6]:
			at_opening(wall,gap)
			var w: float = gap[1]
			var h: float = gap[3]-gap[2]
			if gap[2]>0:
				glazing(w,h,wall[4],ceili(w/.92),ceili(h/1.01),GREY)
				m.box(BLOCK,Vector3(0,-.061,.082),Vector3(w+.263,.113,.454),.011)
			elif gap[4]=="motors":
				jamb(w,h,.32,IRON)
				for s: float in SIDES:
					var x := s*2.27
					m.box(IRON,Vector3(x,2.271,.226),Vector3(.166,4.38,.159))
					m.push_at(Vector3(s*3.07,0,.312))
					panel(ENAMEL,Vector3(0,1.994,0),Vector3(2.02,3.99,.116),.006)
					for j in 11:
						m.box(ENAMEL,Vector3((j-5)*.184,1.996,.064),Vector3(.071,3.96,.047),.004)
					for y in [.211,3.768]:
						m.box(IRON,Vector3(0,y,.116),Vector3(2.033,.078,.071),.004)
					m.cyl(GALV,Vector3(-s*.855,1.22,.141),.025,.693,14)
					m.pop()
				m.box(IRON,Vector3(0,h+.141,.336),Vector3(8.363,.214,.373),.006)
			else:
				jamb(w,h,wall[4],GREY)
				if w<1.7:
					pinned(w,h,wall[4],-1. if gap[4] in ["water","control"] else 1.,1.,ENAMEL)
			m.pop()
	panel(CONCRETE,Vector3(-5,-.278,0),Vector3(14.492,.556,12.431),.009)
	panel(TILE,Vector3(7.197,-.282,1.283),Vector3(10.144,.564,9.934))
	panel(TILE,Vector3(9.15,-.282,7.192),Vector3(6.062,.564,2.052))
	panel(BLOCK,Vector3(7.197,low+.106,1.283),Vector3(10.001,.212,9.971))
	panel(BLOCK,Vector3(9.15,low+.106,7.192),Vector3(6.084,.212,2.052))
	for z in [-3.739,6.235,8.233]:
		var w := 10.4 if z<0 else (4.402 if z<7. else 6.313)
		m.box(ENAMEL,Vector3(12.206-w*.5,3.443,z),Vector3(w,.376,.153),.006)
	m.box(ENAMEL,Vector3(12.197,3.443,2.25),Vector3(.149,.376,12.146))
	m.box(ENAMEL,Vector3(6.159,3.443,7.12),Vector3(.149,.376,2.296))
	cooler(Vector3(7.416,3.45,-1.388))
	conduit(Vector3(7.093,0,-3.662),180,3.36)
	steps(Vector3(7.91,0,8.174),0,2.663,1,.137)
	steps(Vector3(4.12,0,-3.68),180,2.008,1,.137)
	steps(Vector3(-12.204,0,3.24),-90,1.976,1,.137)
	for at: Array in [[-5.,6.184,0.,4.816,4.17],[12.199,-.553,90.,2.526,2.75]]:
		m.push_at(Vector3(at[0],0,at[1]),Vector3(0,at[2],0))
		m.push_at(Vector3.ZERO,Vector3(rad_to_deg(atan(.264/at[4])),0,0))
		panel(CONCRETE,Vector3(0,-.18,at[4]*.5),Vector3(at[3],.36,at[4]))
		for s: float in SIDES:
			m.box(OCHRE,Vector3(s*(at[3]*.5-.127),.004,at[4]*.5),Vector3(.106,.007,at[4]))
		m.pop()
		m.pop()

func _crane() -> void:
	# A high removable centre lid allows rotor lifts without demolishing
	# the permanent framing on either side.
	for z in [-5.08,5.411]:
		for x in [-11.471,1.516]:
			panel(GREY,Vector3(x,2.362,z),Vector3(.282,4.721,.296))
			m.box(IRON,Vector3(x,.086,z),Vector3(.493,.172,.526),.009)
			m.tube(GREY,Vector3(x,3.537,z),Vector3(x+.223,4.366,z),.083)
		m.box(IRON,Vector3(-5.,4.629,z),Vector3(13.355,.443,.111))
		for y in [4.421,4.849]:
			m.box(GREY,Vector3(-5.,y,z),Vector3(13.392,.044,.367))
	m.box(OCHRE,Vector3(-8.77,5.157,.156),Vector3(.183,.57,10.864))
	for y in [4.956,5.401]:
		m.box(OCHRE,Vector3(-8.77,y,.156),Vector3(.464,.091,10.917),.006)
	for z in [-5.08,5.411,-1.16]:
		m.box(IRON,Vector3(-8.77,5.046,z),Vector3(.847,.357,.645),.016)
		m.cyl(OCHRE,Vector3(-8.31,5.109,z),.207,.25,24,Vector3.RIGHT)
	for x in [-8.879,-8.68]:
		m.cyl(IRON,Vector3(x,4.42,-1.157),.023,.915,12)
	m.cyl(OCHRE,Vector3(-8.775,3.943,-1.157),.152,.186,21,Vector3.BACK)
	var prev := Vector3(-8.775,3.796,-1.157)
	for i in 14:
		var t := 2.467+i*.323
		var p := Vector3(-8.77+.127*cos(t),3.619+.127*sin(t),-1.157)
		m.tube(IRON,prev,p,.036,.034,12)
		prev = p
	# Raised longitudinal roof vent with a louvred return at each end.
	for s: float in SIDES:
		panel(GREY,Vector3(-5.,5.932,s*3.895),Vector3(15.,.211,5.792))
		for i in 32:
			m.box(GALV,Vector3(-12.29+i*.471,6.045,s*3.895),Vector3(.029,.044,5.787))
		panel(IRON,Vector3(-5,6.481,s*1.114),Vector3(14.612,.138,.104))
		solid(Vector3(-5.,6.229,s*1.075),Vector3(14.511,.78,.112))
		for i in 6:
			m.box(GALV,Vector3(-5.,6.027+i*.103,s*1.075),Vector3(14.508,.042,.195),0,Vector3(s*31.,0,0))
		for x in [-12.164,-9.3,-6.433,-3.569,-.703,2.161]:
			m.box(GREY,Vector3(x,6.171,s*1.119),Vector3(.092,.832,.097))
		m.box(GALV,Vector3(-5.,5.851,s*6.797),Vector3(15.112,.277,.201),.014)
		for x in [-11.739,1.734]:
			m.cyl(GALV,Vector3(x,2.63,s*6.359),.074,5.34,14)
			m.tube(GALV,Vector3(x,5.27,s*6.359),Vector3(x,5.821,s*6.779),.078)
			for y in [.436,2.551,5.191]:
				m.box(IRON,Vector3(x,y,s*6.27),Vector3(.173,.041,.242))
		panel(DARK,Vector3(-5+7.161*s,6.212,0),Vector3(.225,.896,2.278))
	panel(GREY,Vector3(-5,6.636,0),Vector3(14.958,.209,2.724))
	for x in [-11.819,-7.445,-2.571,1.782]:
		for s: float in SIDES:
			m.box(BLOCK,Vector3(x,2.918,s*6.169),Vector3(.463,5.836,.303))
			m.box(BLOCK,Vector3(x,.42,s*6.241),Vector3(.611,.855,.389),.01)

func _supply() -> void:
	crew.host = self
	crew.m = m
	crew.items = kit
	crew.site = 6
	crew.h = 3.24
	crew.kit_options = {"wear":"abandoned","solid":false,"lights":false}
	for row: Array in layout.furniture:
		m.push_at(Vector3(row[1],0,row[2]),Vector3(0,row[3],0))
		match row[0]:
			"turbine": _motor("L 02" if row[1]<-5 else "L 03")
			"desk":
				fitting("desk",m.xform)
				crew._form(Vector3(.148,.769,.152),-13,RED)
				crew._kit("portable_radio",-.406,.765,-.138)
				crew._kit("chipped_ceramic_mug",.526,.769,-.115)
			"lab_bench":
				fitting("lab_bench",m.xform)
				crew._analysis(1)
			"metal_shelving":
				fitting("metal_shelving",m.xform)
				crew._stock(3)
			_: fitting(row[0],m.xform)
		m.pop()
	for x in [-6.394,-3.644]:
		for z in [-3.289,2.396]:
			m.box(GREY,Vector3(x,5.692,z),Vector3(.344,.276,1.648),.008)
			m.box(WHITE,Vector3(x,5.554,z),Vector3(.286,.104,1.547),.007)
	for x in [4.229,8.04,10.748]:
		for z in [.369,4.735]:
			m.box(GREY,Vector3(x,3.179,z),Vector3(.358,.108,1.574),.004)
			m.box(WHITE,Vector3(x,3.108,z),Vector3(.307,.06,1.491),.007)
	m.box(ENAMEL,Vector3(-5.,5.107,6.253),Vector3(4.412,.771,.133),.012)
	stencil(Vector3(-5.,5.101,6.325),"WATER    /    LIFT   2",.412)
	m.box(ENAMEL,Vector3(7.904,2.831,8.731),Vector3(3.23,.106,1.759),.009)
	for s: float in SIDES:
		m.tube(IRON,Vector3(7.91+s*1.257,2.219,8.165),Vector3(7.91+s*1.257,2.806,9.491),.039)
	m.box(WHITE,Vector3(7.904,2.739,9.569),Vector3(3.24,.223,.072),.003)
	stencil(Vector3(7.904,2.733,9.608),"WATER    DISTRICT",.126,"284541")

func _mains() -> void:
	# The floor-fed pumps share a wall header across the two bypass valves.
	m.cyl(ENAMEL,Vector3(-5,1.482,-5.531),.176,13.843,28,Vector3.RIGHT)
	for x in [-10.261,-7.371,-4.994,-2.661,.166]:
		for dx in [-.049,.049]:
			m.cyl(IRON,Vector3(x+dx,1.482,-5.531),.223,.077,24,Vector3.RIGHT)
		m.box(GREY,Vector3(x,1.472,-5.762),Vector3(.233,.414,.219),.009)
	for x in [-8.771,-1.217]:
		for s: float in SIDES:
			var xx: float = x+s*.783
			m.cyl(GALV,Vector3(xx,.957,-5.348),.094,1.213,18)
			m.cyl(ENAMEL,Vector3(xx,1.485,-5.472),.118,.366,18,Vector3.BACK)
			m.cyl(IRON,Vector3(xx,.641,-5.349),.126,.088,18)
		# Each motor has a rigid conduit, a swept bend into the control head
		# and a separate shut-off and tag outside the lifting path.
		for dx in [-.073,.073]:
			var leg := Vector3(x+.781+dx,2.24,-1.336)
			m.tube(IRON,Vector3(leg.x,.22,leg.z),leg,.039,.039,14)
			m.tube(IRON,leg,Vector3(x+.349,leg.y,leg.z),.039,.039,14)
		m.box(GREY,Vector3(x+.812,1.818,-1.304),Vector3(.33,.418,.251),.028)
		m.cyl(RED,Vector3(x+.827,1.873,-1.156),.066,.103,14,Vector3.BACK)
		m.box(WHITE,Vector3(x+.825,1.723,-1.172),Vector3(.184,.067,.026))
		for s: float in SIDES:
			m.box(OCHRE,Vector3(x+1.139*s,.005,-1.427),Vector3(.066,.008,4.281))
			m.box(OCHRE,Vector3(x,.005,-1.427+s*2.11),Vector3(2.279,.008,.068))
		m.box(IRON,Vector3(x,.008,1.221),Vector3(1.733,.013,.272))
		for j in 34:
			m.box(GALV,Vector3(x-.811+.049*j,.019,1.221),Vector3(.021,.011,.281))
	# Motor power crosses the high wall above the wet units.
	for i in 3:
		var y := 3.513+.111*i
		m.cyl(GALV,Vector3(-5.,y,-5.656),.039,13.838,12,Vector3.RIGHT)
		var turn := Vector3(1.629,y,-1.921+i*.141)
		m.tube(GALV,Vector3(turn.x,y,-5.656),turn,.038,.038,12)
		m.sphere(GALV,turn,Vector3.ONE*.048,2)
		m.tube(GALV,turn,Vector3(2.543,y,turn.z),.038)
		m.cyl(GALV,Vector3(2.426+i*.081,2.579,turn.z),.033,1.244,12)
		for z in [-5.139,-3.131,-2.074]:
			m.box(IRON,Vector3(1.751,y,z),Vector3(.198,.061,.057))
	for x in [-10.539,-7.517,-4.994,-2.435,.528]:
		m.box(IRON,Vector3(x,3.629,-5.786),Vector3(.091,.48,.182))
	m.box(ENAMEL,Vector3(-5.,2.136,-5.748),Vector3(3.04,.622,.176),.013)
	stencil(Vector3(-5.,2.136,-5.654),"BYPASS     /     MANUAL",.201)
	m.cyl(GALV,Vector3(9.357,2.196,-3.141),.058,5.018,20,Vector3.RIGHT)
	for x in [8.357,10.276]:
		m.cyl(GALV,Vector3(x,1.932,-2.863),.045,.563,14)
		m.cyl(GALV,Vector3(x,2.196,-3.003),.046,.351,14,Vector3.BACK)
		m.cyl(RED,Vector3(x,2.041,-2.791),.074,.08,14,Vector3.BACK)
	crew._kit("sample_bucket",10.891,0,-1.991,8)
	crew._kit("lockout_station",3.382,1.422,5.813,180)
	crew._kit("coiled_extension_cord",-8.76,.014,4.791,23)
	crew._kit("old_fuse_cartridge",3.084,.005,-1.177,3)
	crew._kit("loose_hose_with_fittings",-10.078,.014,.101,39)
	# Intake level records at the desk and an empty key rail.
	m.push_at(Vector3(11.791,1.704,3.046),Vector3(0,-90,0),Vector3(.852,1,1))
	m.box(GREY,Vector3.ZERO,Vector3(1.937,1.09,.054),.009)
	m.box(PAPER,Vector3(0,0,.036),Vector3(1.847,1.006,.021))
	stencil(Vector3(0,.378,.054),"LIFT   /   AM   READINGS",.09,"333c34")
	for i in 10:
		m.box(IRON,Vector3(0,.247-.071*i,.059),Vector3(1.646,.005,.005))
	for j in 6:
		m.box(IRON,Vector3(-.817+.326*j,-.075,.061),Vector3(.006,.647,.006))
	for j in 7:
		stencil(Vector3(-.346,.213-j*.071,.069),["4.51","4.43","4.28","3.86","3.02","1.16","0.00"][j],.047,"873021")
	m.pop()
	# Twin rising mains and a riveted standpipe behind the pump room.
	for i in 2:
		var x := -8.77+7.554*i
		var p := Vector3(x,1.476,-8.986)
		m.tube(ENAMEL,Vector3(x,1.476,-6.1),p,.269,.269,28)
		m.cyl(GREY,Vector3(x,1.476,-6.349),.392,.24,24,Vector3.BACK)
		for z in [-7.29,-7.415,-8.417]:
			m.cyl(IRON,Vector3(x,1.476,z),.363,.091,28,Vector3.BACK)
		m.sphere(ENAMEL,p,Vector3.ONE*.322,3)
		m.cyl(ENAMEL,p-Vector3.UP*.899,.267,1.914,28)
		panel(CONCRETE,Vector3(x,.037,-8.981),Vector3(1.482,.833,1.472),.022)
		solid(Vector3(x,.866,-7.689),Vector3(.638,1.797,3.157))
		m.cyl(IRON,Vector3(x,.487,-8.981),.408,.123,26)
		m.cyl(GALV,Vector3(x,1.892,-8.986),.056,.467,14)
		m.cyl(RED,Vector3(x,2.131,-8.986),.261,.047,22)
	fitting("water_tank",Transform3D(Basis.IDENTITY,Vector3(-15.311,-.287,-5.112)))
	m.cyl(ENAMEL,Vector3(-13.336,1.485,-5.531),.174,2.944,24,Vector3.RIGHT)
	solid(Vector3(-13.086,1.485,-5.531),Vector3(2.112,.389,.389))

func build(plan: Dictionary) -> void:
	begin(plan)
	footprint = Rect2(-12.6,-6.84,25.04,16.568)
	_hall()
	_crane()
	_supply()
	_mains()
	# The truck apron follows the slope of the two entry slabs.
	panel(CONCRETE,Vector3(-5.,-.414,13.81),Vector3(10.14,.327,6.909))
	for x in [-9.86,-.19]:
		panel(OCHRE,Vector3(x,.194,11.78),Vector3(.119,.899,.119),.015)
		m.box(SEAL,Vector3(x,.458,11.78),Vector3(.126,.12,.126),.012)
	close_shell({ENAMEL:"306272",DARK:"a77661",PLASTER:"d8c6a2",BLOCK:"c6b697",GREY:"65695c"})
	borrowed_light([Vector3(-8.636,3.118,4.228),Vector3(-1.54,3.153,-4.404),Vector3(10.336,2.21,6.788),Vector3(10.126,2.17,-1.387)],128)
