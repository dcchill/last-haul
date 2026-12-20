extends "res://scripts/world/badlands/bend_building.gd"
## North light workshop. The ground plane is continuous through the
## tanker bay. A shorter desk wing looks across the release lane.
const ENAMEL := "pbr_metal_painted_blue@aged"
const TILE := "pbr_tile_grey@dirty"
const RIB := "pbr_metal_painted_olive@weathered"
const WALL := "pbr_brick_repair@weathered"
const PLASTER := "pbr_drywall_cream@aged"
const DUTY := preload("res://scripts/world/badlands/duty.gd")

func _bay() -> void:
	panel(CONCRETE,Vector3(-3.448,-.228,0),Vector3(29.562,.456,18.567),.012)
	panel(TILE,Vector3(14.682,-.235,2.089),Vector3(7.142,.47,14.331))
	var low: float = layout.points.annex_ceiling
	for part: Array in layout.parts:
		var q := part.duplicate()
		var small: bool = (q[0]=="x" and q[2]>=11.16) or (q[0]=="z" and q[1]>11)
		if small:
			q[6] = minf(q[6],low)
		masonry(q,WALL if small else WHITE,PLASTER,BLOCK,GREEN,1.04)
	for wall: Array in layout.walls:
		for gap: Array in wall[6]:
			at_opening(wall,gap)
			var w: float = gap[1]
			var h: float = gap[3]-gap[2]
			if gap[2]>0:
				glazing(w,h,wall[4],ceili(w/1.369),2,GREEN)
			elif w>3.:
				jamb(w,h,.324,GREY)
				# Steel shutter in the head pocket and scuffed rub rails.
				m.cyl(GREY,Vector3(0,h+.33,-.339),.314,w+.369,26,Vector3.RIGHT)
				for i in 3:
					m.box(GALV,Vector3(0,h-.037-i*.078,-.043),Vector3(w,.079,.096),.009)
				m.box(SEAL,Vector3(0,h-.241,-.038),Vector3(w,.068,.125))
				solid(Vector3(0,h-.136,-.038),Vector3(w,.272,.103))
				for s: float in SIDES:
					var x := (w*.5+.108)*s
					m.box(IRON,Vector3(x,h*.5,-.209),Vector3(.181,h+.354,.142),.009)
					m.box(IRON,Vector3(x,h*.5,.189),Vector3(.156,h+.014,.074),.006)
					m.cyl(OCHRE,Vector3(x,.484,.383),.087,.995,16)
					m.cyl(SEAL,Vector3(x,.809,.383),.09,.16,16)
					solid(Vector3(x,.482,.383),Vector3(.162,.986,.162))
					for j in 13:
						m.box(OCHRE,Vector3(s*(w*.5-.285),.009,-.753-1.263*j),Vector3(.081,.009,.945))
				m.box(GREEN,Vector3(0,4.833,.196),Vector3(3.262,.647,.126),.008)
				stencil(Vector3(0,4.819,.263),{"lift":"02   /   LIFT","through":"03   /   HEAVY",
					"receive":"01   /   SUPPLY","stock":"STORES","return":"03   /   EXIT"}[gap[4]],.29)
			else:
				jamb(w,h,wall[4],GREEN)
				if gap[4] in ["desk","utility","exit","manuals","release"]:
					pinned(w,h,wall[4],-1. if gap[4] in ["desk","exit","utility"] else 1.,1.,GREEN)
			m.pop()
	panel(BLOCK,Vector3(14.883,low+.124,2.038),Vector3(7.701,.248,14.702))
	cooler(Vector3(14.191,low+.259,-2.165))
	conduit(Vector3(15.109,0,-5.161),180.,low)
	for z in [-5.324,9.337]:
		m.box(GREEN,Vector3(14.832,3.47,z),Vector3(7.615,.514,.151))
	m.box(GREEN,Vector3(18.617,3.47,2.01),Vector3(.153,.538,14.803))
	m.box(ENAMEL,Vector3(16.149,2.773,10.233),Vector3(4.428,.117,2.338),.01)
	m.box(GREEN,Vector3(16.149,2.981,11.369),Vector3(4.454,.491,.114),.012)
	stencil(Vector3(16.149,2.987,11.438),"MOTOR TRANSPORT",.252)
	for x in [14.276,18.031]:
		m.tube(GALV,Vector3(x,2.423,9.183),Vector3(x,2.768,11.146),.041)
	m.box("light_office",Vector3(16.282,2.688,10.526),Vector3(1.484,.071,.281))
	light(Vector3(16.474,2.386,10.384),1.1,4.86)
	# Three offset sawteeth admit daylight from the north.
	for j in 3:
		var x := -18.16+9.771*j
		var rise := 2.229
		m.push_at(Vector3(x+4.886,6.562,0),Vector3(0,0,-12.849))
		panel(RIB,Vector3.ZERO,Vector3(10.023,.201,19.718))
		for i in 39:
			m.box(GREY,Vector3(0,.109,-9.477+i*.497),Vector3(10.027,.044,.041))
		m.pop()
		m.push_at(Vector3(x,5.354,0),Vector3(0,-90,0))
		glazing(18.422,2.241,.128,12,2)
		m.pop()
		for s: float in SIDES:
			m.push_at(Vector3(x,5.339,s*9.051))
			var b := Vector3(9.781,0,0)
			var a := Vector3(0,rise,0)
			for k: float in SIDES:
				m.poly(WHITE,[Vector3.ZERO,b,a],Vector3.BACK*k)
			m.tube(GREY,Vector3.ZERO,b,.069,.069,12)
			m.tube(IRON,a,b,.057,.057,12)
			for i in 19:
				var f := i/19.
				m.box(GREY,Vector3(9.78*f,rise*(1.-f)*.5,.101*s),Vector3(.061,rise*(1.-f),.098))
			for i in 8:
				var f := (i+.1)/8.
				m.tube(GALV,b*f,a.lerp(b,(i+1.)/8.),.041)
			m.pop()
		for z in [-8.713,-4.47,.0,4.47,8.713]:
			m.tube(GREY,Vector3(x,5.316,z),Vector3(x,7.59,z),.08,.08,12)
			m.tube(IRON,Vector3(x,7.554,z),Vector3(x+9.778,5.289,z),.081,.081,14)
			m.tube(IRON,Vector3(x,5.292,z),Vector3(x+9.778,5.292,z),.077,.077,14)
		m.box(GALV,Vector3(x+9.814,5.418,0),Vector3(.222,.224,19.768))
	for x in [-17.793,-6.637,2.614,10.525]:
		for s: float in SIDES:
			m.box(IRON,Vector3(x,2.683,s*8.729),Vector3(.248,5.382,.23))
			m.box(BLOCK,Vector3(x,.423,s*9.177),Vector3(.465,.846,.296))
			m.cyl(GALV,Vector3(x,2.718,s*9.401),.068,5.433,16)
	panel(BLOCK,Vector3(-15.808,-.181,-9.976),Vector3(2.321,.339,1.77),.007)
	panel(BLOCK,Vector3(16.471,-.181,-6.109),Vector3(2.296,.339,2.227),.007)
	panel(BLOCK,Vector3(18.354,-.181,26.994),Vector3(4.764,.166,1.462),.007)
	# The drive falls from the shop slab towards Flight Service.
	panel(CONCRETE,Vector3(0,-.239,17.741),Vector3(41.533,.458,17.057))
	panel(CONCRETE,Vector3(6.978,-.199,-14.691),Vector3(10.283,.37,10.916))
	panel(CONCRETE,Vector3(-21.044,-.238,-.363),Vector3(5.704,.443,6.613))
	m.push_at(Vector3(0,-.014,26.186),Vector3(.293,0,0))
	panel("pbr_asphalt_worn@dirty",Vector3(0,-.143,13.785),Vector3(31.838,.286,27.651))
	for j in 5:
		m.box(WHITE,Vector3(0,.006,2.717+5.302*j),Vector3(.079,.008,2.879))
	m.pop()

func _hydraulic(inward: float) -> void:
	panel(IRON,Vector3(0,.061,0),Vector3(.571,.122,.852),.013)
	panel(RED,Vector3(0,1.947,0),Vector3(.394,3.784,.531),.018)
	m.box(SEAL,Vector3(.198*inward,1.986,0),Vector3(.053,3.373,.312))
	m.cyl(GALV,Vector3(.223*inward,1.961,0),.06,3.694,17)
	m.box(OCHRE,Vector3(.233*inward,.254,0),Vector3(.217,.276,.467),.006)
	m.box(IRON,Vector3(0,1.237,.327),Vector3(.298,.498,.167),.012)
	m.cyl(RED,Vector3(0,1.278,.428),.053,.075,21,Vector3.BACK)
	m.box("light_green",Vector3(0,1.138,.411),Vector3(.106,.034,.009))
	for s: float in SIDES:
		m.push_at(Vector3(.226*inward,.152,.204*s),Vector3(0,-32.*s*inward,0))
		m.cyl(IRON,Vector3.ZERO,.084,.233,18)
		m.box(OCHRE,Vector3(.702*inward,0,0),Vector3(1.416,.167,.175),.013)
		m.cyl(GALV,Vector3(1.403*inward,.098,0),.053,.167,12)
		m.cyl(SEAL,Vector3(1.403*inward,.176,0),.11,.067,17)
		m.pop()
		for j in 2:
			m.cyl(GALV,Vector3((j-.5)*.412,.134,s*.322),.037,.047,6)
	m.box(GREY,Vector3(0,3.839,0),Vector3(.46,.126,.589),.007)

func _goods() -> void:
	var tech := DUTY.new()
	tech.host = self
	tech.m = m
	tech.kit = kit
	for row: Array in layout.furniture:
		m.push_at(Vector3(row[1],0,row[2]),Vector3(0,row[3],0))
		match row[0]:
			"vehicle_lift": _hydraulic(1. if row[1]<-1.4 else -1.)
			"desk":
				fitting("desk",m.xform)
				tech._monitor(Vector3(.287,.771,-.031),-13.,1)
				tech._form(Vector3(-.29,.774,.064),-14,RED)
				tech._loose("chipped_ceramic_mug",Vector3(-.548,.772,-.169),13.)
			"vehicle_chassis": fitting(row[0],m.xform)
			_: fitting(row[0],m.xform)
		m.pop()
	m.box(IRON,Vector3(-1.456,3.954,1.281),Vector3(4.127,.233,.274),.014)
	m.box(RED,Vector3(-1.456,3.917,1.451),Vector3(3.017,.381,.146),.009)
	stencil(Vector3(-1.456,3.924,1.533),"WEST    /    SERVICE",.187)
	m.box("light_office",Vector3(-1.456,3.806,1.281),Vector3(3.18,.067,.164))
	light(Vector3(-1.452,3.47,1.347),2.316,6.239)
	for x in [-15.7,-10.14,-3.718,1.739,6.981]:
		for z in [-6.616,-2.811,2.869,6.539]:
			var drop := 2.417-fposmod(x+18.16,9.771)*.228
			m.cyl(GALV,Vector3(x,5.133+drop*.5,z),.021,drop,10)
			m.box(GREY,Vector3(x,5.055,z),Vector3(.364,.193,1.896),.006)
			m.box("light_office",Vector3(x,4.919,z),Vector3(.296,.089,1.723),.007)
		light(Vector3(x,4.576,-1.785),2.184,8.189)
	for p in [Vector3(14.354,3.24,5.44),Vector3(14.377,3.24,-2.132)]:
		m.box(GREY,p,Vector3(1.467,.171,.361),.005)
		m.box("light_office",p-Vector3.UP*.105,Vector3(1.322,.072,.305))
		light(p-Vector3.UP*.369,1.842,5.667)
	m.box(GREEN,Vector3(14.421,1.828,1.596),Vector3(1.963,.75,.088))
	stencil(Vector3(14.421,2.046,1.646),"TRUCK  /  SIGN OUT",.127)
	for i in 8:
		var x := 13.623+i*.214
		m.cyl(GALV,Vector3(x,1.826,1.667),.021,.108,14,Vector3.BACK)
		if i in [2,5,6]:
			continue
		m.cyl(IRON,Vector3(x,1.738,1.709),.037,.013,14,Vector3.BACK)
		m.box(GALV,Vector3(x,1.683,1.703),Vector3(.023,.202,.018))
		m.box(RED if i==3 else WHITE,Vector3(x+.043,1.681,1.727),Vector3(.069,.183,.017),.003,Vector3(0,0,17))
	tech._loose("air_hose_reel",Vector3(10.707,1.36,.499),-90.)
	tech._loose("coiled_extension_cord",Vector3(-5.159,.005,-4.914),83.)
	tech._loose("wheel_chocks",Vector3(.376,.006,3.749),19.)

func build(plan: Dictionary) -> void:
	begin(plan)
	footprint = Rect2(-18.38,-9.448,37.25,20.947)
	_bay()
	_goods()
	# Tie-in for the truck lane, wheel guides and trench drain.
	for x in [-14.408,-9.52,-4.07,1.222,4.77,9.184]:
		m.box(OCHRE,Vector3(x,-.003,16.556),Vector3(.097,.009,14.625))
	for i in 97:
		var x := -15.827+i*.309
		m.box(IRON,Vector3(x,-.0042,22.511),Vector3(.302,.009,.377))
		for j in 6:
			m.box(GREY,Vector3(x-.128+.051*j,.002,22.511),Vector3(.027,.007,.34))
	m.box(GREEN,Vector3(10.773,2.641,.328),Vector3(.132,.61,3.04),.009)
	stencil(Vector3(10.697,2.636,.331),"RETURN   KEYS",.267,"e6e6c9",-90.)
	m.box(GREEN,Vector3(-12.163,2.214,-8.709),Vector3(3.528,.536,.104),.008)
	stencil(Vector3(-12.17,2.201,-8.653),"PALLETS    /    INTAKE",.231)
	for x in [6.13,7.8]:
		m.box(IRON,Vector3(x,.011,0.),Vector3(.287,.019,16.842))
		for j in 32:
			m.box(GALV,Vector3(x,.026,-8.+j*.513),Vector3(.231,.011,.045))
	for x in [-4.625,-2.988,1.647]:
		m.box(GREY,Vector3(x,2.391,-8.671),Vector3(.617,.448,.252),.008)
		m.cyl(GALV,Vector3(x,2.648,-8.59),.035,.173,12)
		m.cyl(IRON,Vector3(x,2.418,-8.522),.097,.076,20,Vector3.BACK)
		m.cyl(WHITE,Vector3(x,2.488,-8.479),.078,.014,20,Vector3.BACK)
	m.cyl(GALV,Vector3(-1.789,2.65,-8.589),.042,7.457,16,Vector3.RIGHT)
	for x in [-14.18,-9.821,-3.827,.922,4.779,9.277]:
		m.cyl(OCHRE,Vector3(x,.381,10.408),.076,.783,18)
		m.cyl(SEAL,Vector3(x,.623,10.408),.078,.136,18)
		m.cyl(IRON,Vector3(x,.037,10.408),.143,.091,18)
		solid(Vector3(x,.389,10.408),Vector3(.156,.779,.156))
	for x in [-8.139,2.741]:
		m.box(GREEN,Vector3(x,2.397,9.203),Vector3(.861,.867,.091),.008)
		stencil(Vector3(x,2.404,9.257),"14",.38)
		m.box(GALV,Vector3(x,3.016,9.316),Vector3(1.114,.17,.382),.009)
		m.box("light_office",Vector3(x,2.934,9.381),Vector3(.912,.046,.205))
		light(Vector3(x,2.694,9.706),.876,3.815)
	close_shell({WHITE:"ded6ba",RIB:"616553",GREEN:"40574e",WALL:"956e58",ENAMEL:"364f52"})
	for visual: VisualInstance3D in find_children("*","VisualInstance3D",true,false):
		visual.layers |= 1024
	for lamp: Light3D in find_children("*","Light3D",true,false):
		lamp.light_cull_mask = 1024
		lamp.shadow_caster_mask = 1024
