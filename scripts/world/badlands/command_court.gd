extends "res://scripts/world/badlands/bend_building.gd"
## Ellis command court. Brick wings and cast lintels surround the former
## post entrance. Movement orders still change hands here.
const DUTY := preload("res://scripts/world/badlands/duty.gd")
const REDBRICK := "pbr_brick_red@aged"
const LIME := "pbr_drywall_cream@aged"
const PANEL := "pbr_drywall_green@aged"
const ENAMEL := "pbr_metal_painted_blue@aged"
const OAK := "pbr_wood_dark@aged"
const LINO := "pbr_tile_cream@dirty"
const OXIDE := "pbr_brick_dark@weathered"
const SHEET := "pbr_paper_offwhite@aged"
const ASPHALT := "pbr_metal_painted_black@weathered"

func _foundation() -> void:
	for row in [[0.,34.48,18.42],[10.75,10.44,3.08]]:
		var z: float = row[0]
		var w: float = row[1]
		var d: float = row[2]
		panel(BLOCK,Vector3(0,-.438,z),Vector3(w,.804,d),.016)
		panel(LINO,Vector3(0,-.018,z),Vector3(w-.112,.036,d-.01))
		panel(LIME,Vector3(0,3.76,z),Vector3(w,.22,d))
		m.box(ASPHALT,Vector3(0,3.89,z),Vector3(w,.059,d))
	for s: float in SIDES:
		steps(Vector3(17.15*s,0,0),90*s,2.39,3,.151)
	steps(Vector3(0,0,-9.15),180,2.58,3,.151)
	steps(Vector3(0,0,12.162),0,3.61,3,.151,3.82,2.788)
	for x in [-10.95,11.]:
		m.box("pbr_planks_bare@aged",Vector3(x,.002,5.06),Vector3(11.78,.008,7.51))
	for z in [-1.,1.]:
		m.box(OAK,Vector3(0,.006,z),Vector3(33.65,.006,.082))
	# Cast walk across the court and the two returns at the portico.
	for s: float in SIDES:
		panel(BLOCK,Vector3(s*3.643,-.391,14.072),Vector3(3.676,.782,3.82),.008)
	panel(CONCRETE,Vector3(0,-.594,19.714),Vector3(13.52,.238,5.21),.009)
	for x in range(-6,7,2):
		m.box(IRON,Vector3(x,-.473,19.714),Vector3(.013,.002,5.21))
	# South walk descends to the shoulder of Flight Service.
	for j in 11:
		m.box(BLOCK,Vector3(0,-.594-.001*j,23.274+j*1.916),Vector3(3.664,.236,1.916),.009)
	solid(Vector3(0,-.6,32.854),Vector3(3.664,.236,21.076))
	# The wheelchair incline serves both the lobby and staff access.
	var angle := rad_to_deg(atan2(-.465,8.01))
	var ramp := Vector3(9.483,-.33,13.757)
	var dims := Vector3(8.024,.195,1.79)
	m.box(BLOCK,ramp,dims,.008,Vector3(0,0,angle))
	solid(ramp,dims,Vector3(0,0,angle))
	for s: float in SIDES:
		var z := ramp.z+s*.836
		for j in 6:
			var x := 5.48+1.6*j
			m.cyl(GREY,Vector3(x,.47-.093*j,z),.027,.951,14)
		for h in [.947,.521]:
			m.tube(GREY,Vector3(5.48,h,z),Vector3(13.48,h-.465,z),.031,.031,14)
		solid(Vector3(9.48,.24,z),Vector3(8.,.95,.056),Vector3(0,0,angle))

func _door(wall: Array,gap: Array) -> void:
	at_opening(wall,gap)
	var w: float = gap[1]
	var h: float = gap[3]-gap[2]
	var thick: float = wall[4]
	var outer: bool = wall[5]!=0.
	var kind: String = gap[4]
	if gap[2]>0:
		glazing(w,h,thick,2 if w<2.25 else 4,3 if outer else 1,GREEN if outer else OAK)
		if outer:
			m.box(BLOCK,Vector3(0,-.053,.076),Vector3(w+.31,.121,.472),.009)
			m.box(BLOCK,Vector3(0,h+.113,.102),Vector3(w+.39,.239,.236),.009)
			for s: float in SIDES:
				m.box(OXIDE,Vector3(s*(w*.5+.076),h*.5,.161),Vector3(.149,h,.024))
			m.box(OAK,Vector3(0,.005,-.187),Vector3(w+.077,.038,.203),.004)
	else:
		jamb(w,h,thick,GREEN if outer else OAK)
		if w<2.:
			var hinge := -1. if kind in ["comms","movement","wash","files","brief","command","receipt"] else 1.
			var face := 1. if outer or kind in ["comms","private","aide"] else -1.
			pinned(w,h,thick,hinge,face,GREEN if outer else OAK,kind not in ["wash","private"])
		elif outer:
			# Pair of glazed leaves held open onto the covered landing.
			for s: float in SIDES:
				m.push_at(Vector3(s*(w*.5-.065),0,.155),Vector3(0,s*90,0))
				var leaf := w*.5-.069
				m.push_at(Vector3(-s*leaf*.5,0,0))
				solid(Vector3(0,1.309,0),Vector3(leaf,2.54,.064))
				m.box(GREEN,Vector3(0,.39,0),Vector3(leaf,.74,.066))
				m.push_at(Vector3(0,.76,0))
				glazing(leaf,1.81,.076,2,3,GREEN)
				m.pop()
				m.cyl(GALV,Vector3(-s*.39,1.144,-s*.074),.024,.571,18)
				m.pop()
				m.pop()
		if not outer and kind!="staff":
			var side := 1. if wall[0]=="x" and wall[1]==-1.25 else -1.
			m.box(GREEN,Vector3(0,2.472,.118*side),Vector3(1.09,.195,.056),.006)
			stencil(Vector3(0,2.472,.148*side),kind.to_upper(),.096,"f6ecc9",0. if side>0 else 180.)
		if outer and kind!="duty":
			m.box(GREEN,Vector3(0,2.66,.698),Vector3(2.37,.106,1.223),.01)
			for s: float in SIDES:
				m.tube(GALV,Vector3(s*.95,3.11,.158),Vector3(s*.95,2.71,1.189),.023)
	m.pop()

func _cornice(p: Vector3,yaw: float,width: float,h: float) -> void:
	m.push_at(p,Vector3(0,yaw,0))
	m.box(BLOCK,Vector3(0,3.37,.141),Vector3(width,.164,.15))
	m.box(IRON,Vector3(0,3.483,.156),Vector3(width,.056,.166))
	m.box(BLOCK,Vector3(0,3.631,.188),Vector3(width+.273,.24,.368),.012)
	panel(REDBRICK,Vector3(0,(h+3.75)*.5,0),Vector3(width,h-3.75,.338))
	m.box(BLOCK,Vector3(0,h+.056,0),Vector3(width+.187,.137,.53),.008)
	m.box(GALV,Vector3(0,h+.132,0),Vector3(width+.21,.032,.561))
	m.pop()

func _portico() -> void:
	_cornice(Vector3(0,0,-9),180,34.36,4.35)
	for s: float in SIDES:
		_cornice(Vector3(s*17,0,0),90*s,18.36,4.35)
		_cornice(Vector3(s*11,0,9),0,12.325,4.35)
		_cornice(Vector3(s*5,0,11.936),90*s,6.02,5.36)
		for x in [5.17,16.8]:
			m.box(OXIDE,Vector3(s*x,1.891,9.192),Vector3(.484,3.51,.243))
			m.box(BLOCK,Vector3(s*x,.315,9.221),Vector3(.583,.63,.251))
		# A raised central attic conceals the intake runs over the lobby.
		m.box(REDBRICK,Vector3(s*4.73,4.69,11.9),Vector3(.382,1.54,5.95))
		for x in [2.04,5.02]:
			m.push_at(Vector3(s*x,0,15.073))
			solid(Vector3(0,1.824,0),Vector3(.563,3.648,.59))
			m.box(BLOCK,Vector3(0,.292,0),Vector3(.763,.584,.751),.018)
			m.box(BLOCK,Vector3(0,.639,0),Vector3(.68,.117,.68),.012)
			m.box(BLOCK,Vector3(0,1.886,0),Vector3(.522,2.46,.531),.014)
			m.box(BLOCK,Vector3(0,3.104,0),Vector3(.601,.177,.609),.009)
			m.box(BLOCK,Vector3(0,3.28,0),Vector3(.778,.181,.753),.012)
			m.pop()
		# Mast shoes are cast into the court clear of the steps.
		var pole := Vector3(s*4.96,-.475,19.38)
		m.cyl(BLOCK,pole+Vector3.UP*.164,.361,.328,24)
		m.tube(GALV,pole,pole+Vector3.UP*7.14,.105,.039,20)
		m.sphere(GALV,pole+Vector3.UP*7.168,Vector3.ONE*.084,3)
		solid(pole+Vector3.UP*3.48,Vector3(.18,7.,.18))
		solid(pole+Vector3.UP*.16,Vector3(.71,.32,.71))
	_cornice(Vector3(0,0,15.389),0,10.847,5.36)
	m.box(BLOCK,Vector3(0,3.507,13.79),Vector3(10.87,.302,3.59))
	panel(ASPHALT,Vector3(0,5.32,12.168),Vector3(10.,.16,6.16))
	m.box(REDBRICK,Vector3(0,4.621,9.097),Vector3(9.994,1.414,.28))
	m.box(ENAMEL,Vector3(0,4.429,15.585),Vector3(9.98,1.067,.074),.018)
	stencil(Vector3(0,4.447,15.627),"W E S T   J C C      /      C O M M A N D",.415)
	stencil(Vector3(0,3.051,12.214),"E L L I S     A F B",.191,"20333b")
	for i in 4:
		m.box(IRON,Vector3((i-1.5)*1.04,3.28,13.759),Vector3(1.,.157,.353),.009)
		m.box("light_office",Vector3((i-1.5)*1.04,3.196,13.759),Vector3(.827,.031,.248),.005)

func _roof() -> void:
	# Mechanical curbs bridge the membrane, with a raised seam under the
	# duct crossing and a folded apron at the parapet scuppers.
	for i in range(-11,12):
		m.box(IRON,Vector3(i*1.41,3.926,0),Vector3(.044,.031,17.718))
	for x in [-9.35,6.82]:
		var base := Vector3(x,3.944,-4.961)
		m.push_at(base)
		panel(IRON,Vector3(0,.157,0),Vector3(3.455,.314,2.038),.018)
		panel(WHITE,Vector3(0,.836,0),Vector3(3.356,1.061,1.92),.022)
		for j in 12:
			m.box(GREY,Vector3(0,.408+j*.076,-.973),Vector3(2.932,.037,.097),.003)
		for s: float in SIDES:
			m.cyl(IRON,Vector3(.786*s,1.376,0),.647,.041,32)
			for j in range(-7,8):
				m.box(GALV,Vector3(.786*s+j*.081,1.415,0),Vector3(.016,.018,2*sqrt(.43-pow(.081*j,2))))
		m.box(GALV,Vector3(0,.711,2.64),Vector3(1.164,.62,3.397),.024)
		for j in 4:
			m.box(GREY,Vector3(0,.711,1.23+.86*j),Vector3(1.2,.671,.058),.01)
		m.pop()
	for s: float in SIDES:
		for z in [-8.14,8.14]:
			var p := Vector3(s*17.302,0,z)
			m.box(GREY,p+Vector3.UP*4.03,Vector3(.351,.296,.365),.018)
			m.box(GALV,p+Vector3.UP*2.087,Vector3(.147,3.71,.146),.014)
			m.tube(GALV,p+Vector3.UP*.28,p+Vector3(s*.248,.07,0),.079)
			for h in [.712,2.812]:
				m.box(IRON,p+Vector3.UP*h,Vector3(.3,.052,.173),.006)
	# Junction boxes and aerial serve the communications closet.
	for i in 3:
		m.cyl(GALV,Vector3(-3.41+i*.161,2.59,-9.223),.028,3.48,14)
		m.box(GREY,Vector3(-3.233,1.21+i*.405,-9.301),Vector3(.736,.371,.234),.013)
	m.tube(GALV,Vector3(-3.09,3.96,-8.329),Vector3(-3.09,8.76,-8.329),.079,.025,16)
	for x in [-5.96,-.24]:
		m.tube(IRON,Vector3(-3.09,7.28,-8.329),Vector3(x,3.948,-6.92),.011)
	for y in [6.71,7.74]:
		m.cyl(GREY,Vector3(-3.09,y,-8.329),.026,1.451,12,Vector3.RIGHT)

func _ceiling() -> void:
	for i in range(-14,15):
		m.box(WHITE,Vector3(i*1.184,3.644,0),Vector3(.025,.024,17.832))
	for i in range(-14,15):
		m.box(WHITE,Vector3(0,3.645,i*.611),Vector3(33.665,.023,.024))
	for unit: Array in [[-13.,-4.9],[-8.,-4.9],[-3.22,-7.2],[-3.22,-3.26],[0.,-5.42],
			[4.12,-5.21],[9.5,-4.87],[14.21,-4.87],[-12.,0.],[0.,0.],[12.,0.],
			[-14.,4.98],[-8.21,4.98],[.6,4.68],[0.,9.84],[7.48,5.16],[13.45,5.1]]:
		var at := Vector3(unit[0],3.595,unit[1])
		m.box(GALV,at,Vector3(1.401,.089,.436),.009)
		if unit[0]==-14. or unit[0]==-3.22 or unit[0]==-12.:
			m.box(WHITE,at-Vector3.UP*.049,Vector3(1.346,.019,.402))
			continue
		m.box("light_office",at-Vector3.UP*.049,Vector3(1.346,.019,.402),.004)
		light(at-Vector3.UP*.32,1.56,5.85,"ffeac8")
	for i in range(-3,4):
		var p := Vector3(i*4.609,3.577,-.834)
		m.box(IRON,p,Vector3(1.021,.09,.41))
		for j in 8:
			m.box(WHITE,p+Vector3(0,-.057,.046*(j-3.5)),Vector3(1.04,.037,.021))

func _paper(at: Vector3,title: String) -> void:
	m.box(SHEET,at,Vector3(.226,.302,.004))
	stencil(at+Vector3(0,.109,.004),title,.022,"49332c")
	for j in 9:
		m.box("pbr_paper_ink@aged",at+Vector3(.009 if j%3==1 else 0.,.074-.021*j,.003),Vector3(.177-.024*(j%3),.004,.002))
	m.cyl(RED,at+Vector3(0,.133,.007),.009,.009,12,Vector3.BACK)

func _board(at: Vector3,yaw: float,title: String) -> void:
	m.push_at(at,Vector3(0,yaw,0))
	m.box(OAK,Vector3.ZERO,Vector3(2.778,1.408,.087),.009)
	m.box("pbr_paper_kraft@aged",Vector3(0,0,.046),Vector3(2.699,1.329,.015))
	m.box(GREEN,Vector3(-.47,.522,.06),Vector3(1.67,.196,.016))
	stencil(Vector3(-.47,.519,.071),title,.108)
	for j in 5:
		m.box(IRON,Vector3(-.465,.308-.194*j,.064),Vector3(1.642,.009,.006))
		stencil(Vector3(-.931,.219-.194*j,.065),["WATER","FILTERS","LITTERS","DIESEL","RANGE"][j],.069,"292821")
		stencil(Vector3(-.147,.219-.194*j,.065),["TANK  1","HOLD","SOUTH","GROUND","CLOSED"][j],.071,"292821")
		var p := Vector3(.269,.219-.194*j,.071)
		m.cyl(RED if j in [1,4] else GREEN,p,.042,.018,16,Vector3.BACK)
	for j in 6:
		_paper(Vector3(.669+.343*(j%2),.413-.41*floorf(j*.5),.071),
			["DUTY","RETURN","RECALL","SOUTH","COPY","HOLD"][j])
	m.pop()

func _sun_control(wall: Array,gap: Array) -> void:
	at_opening(wall,gap)
	var w: float = gap[1]
	var h: float = gap[3]-gap[2]
	var outside: float = wall[5]
	var south: bool = wall[0]=="x" and outside>0.
	var count := (10 if south else 6)+absi(int(gap[0]*7))%8
	m.box(OAK,Vector3(0,h+.067,-.216),Vector3(w+.201,.104,.145),.01)
	for i in count:
		m.box("pbr_metal_painted_beige@aged",Vector3(0,h-.04-.037*i,-.227),Vector3(w-.03,.011,.058),.002,Vector3(-24,0,0))
	for s: float in SIDES:
		m.cyl(GREY,Vector3(s*(w*.5-.094),h-.019*count,-.243),.005,.039*count,8)
	m.cyl(OAK,Vector3(w*.5-.05,h-.488,-.255),.009,.914,10)
	m.box(IRON,Vector3(0,h-.04-.037*count,-.231),Vector3(w,.023,.067),.003)
	if south and wall[1]==9:
		m.box(GREEN,Vector3(0,h+.058,.474),Vector3(w+.29,.056,.667),.008,Vector3(8,0,0))
		for s: float in SIDES:
			m.tube(GALV,Vector3(s*w*.399,h-.31,.192),Vector3(s*w*.399,h-.016,.696),.022)
	m.pop()

func _west_colors() -> void:
	var cloth := "pbr_fabric_blue@weathered"
	var white := "pbr_fabric_white@dirty"
	for s: float in SIDES:
		var start := Vector3(s*4.96,6.36,19.38)
		m.cyl(GREY,start+Vector3(.079,-2.61,0),.008,5.845,8)
		for y in [0.,-1.052]:
			m.cyl(GALV,start+Vector3(.102,y,0),.023,.139,14,Vector3.RIGHT)
		# Seamed field pennants under steady crosswind. The water detail
		# has hung its smaller marker beneath the western masthead.
		var last: Array[Vector3] = []
		for i in 39:
			var t := i/38.
			var flow := t*.33+s*.21*t*sin(t*11.)+.076*sin(t*19.)
			var row: Array[Vector3] = []
			for a: float in [0.,.046,.13,.192,.68,.746,.95,1.]:
				row.append(start+Vector3(.103+1.707*t,-a*1.09-.41*t*t+.078*t*cos(t*9.+a),flow+.105*t*sin(a*5.+t*8.)))
			if i:
				for j in 7:
					var fabric := cloth if s>0 else "pbr_fabric_olive@weathered"
					if i<2 or j in [1,5] or (j==3 and i in [8,9,12,13,16,17]):
						fabric = white
					if s<0 and j==3 and i in range(21,29):
						fabric = "pbr_fabric_red@weathered"
					for normal: Vector3 in [Vector3.BACK,Vector3.FORWARD]:
						m.quad(fabric,last[j],last[j+1],row[j+1],row[j],normal)
				m.tube(cloth,last[7],row[7],.008)
			last=row
	# Edging around the forecourt protects the apron of the wheelchair ramp.
	for s: float in SIDES:
		for k in 4:
			var p := Vector3(s*(7.8+k*2.26),-.441,21.572)
			panel(CONCRETE,p,Vector3(2.257,.278,.244),.019)
			if k%2==0:
				m.box(OCHRE,p+Vector3.UP*.139,Vector3(.54,.006,.216))

func _tenants(duty) -> void:
	var home := preload("res://scripts/world/badlands/domestic.gd").new()
	home.m = m
	home.story = 9
	home._clock(3.878,1.364)
	home._clock(-14.94,1.363)
	m.push_at(Vector3(9.891,0,3.866),Vector3(0,-90,0))
	home._landscape(Vector3(0,1.879,0),1.874)
	m.pop()
	m.push_at(Vector3(16.711,0,-4.876),Vector3(0,-90,0))
	home._landscape(Vector3(0,1.901,0),1.18)
	m.pop()
	m.push_at(Vector3(-4.878,0,5.208),Vector3(0,90,0))
	home._landscape(Vector3(0,1.861,0),1.39)
	m.pop()
	# Conduit and battery-backed floor boxes route leads below seat height.
	for unit: Array in layout.furniture:
		if unit[0]!="office_desk":
			continue
		m.push_at(Vector3(unit[1],0,unit[2]),Vector3(0,unit[3],0))
		m.box(IRON,Vector3(.317,.014,-.432),Vector3(.3,.019,.234),.004)
		m.tube(SEAL,Vector3(.306,.027,-.434),Vector3(.434,.138,-.517),.011)
		m.tube(SEAL,Vector3(.434,.138,-.517),Vector3(.45,.677,-.491),.011)
		m.box(GALV,Vector3(0,.561,-.445),Vector3(1.51,.081,.109),.01)
		m.pop()
	# Returned water requests stacked with the delivery docket.
	for k in 3:
		var p := Vector3(-6.36,1.446+.249*k,8.378)
		m.box("pbr_paper_kraft@aged",p,Vector3(.381,.248,.341),.005)
	for i in 6:
		var p := Vector3(5.07-.404*i,1.484,-8.38)
		m.box("pbr_paper_kraft@aged",p,Vector3(.373,.3,.396),.009)
		m.box(SHEET,p+Vector3(0,.017,.201),Vector3(.218,.091,.006))
		stencil(p+Vector3(0,.022,.208),"R  /  %02d" % (31+i),.032,"35352c")
	# A continuous rail below the windows serves both the radio sets and
	# the long runs of lateral files, with surface-mounted duplex sockets.
	for x in [-11.,11.]:
		for s: float in SIDES:
			m.box(GREY,Vector3(x,.326,s*8.765),Vector3(11.73,.051,.048),.004)
			for j in range(-2,3):
				var p := Vector3(x+2.21*j,.353,s*8.724)
				m.box(WHITE,p,Vector3(.168,.112,.045),.004)
				for e: float in SIDES:
					m.box(IRON,p+Vector3(.031*e,.012,-s*.024),Vector3(.013,.03,.006))
	for i in 4:
		m.push_at(Vector3(-4.834,0.,-7.58+i*.183),Vector3(0,90,0))
		m.cyl(GALV,Vector3(.19,2.94,0),.028,1.325,12)
		m.tube(IRON,Vector3(.19,3.6,0),Vector3(.19,3.6,.51),.028)
		m.pop()
	m.box(IRON,Vector3(-3.57,3.514,-7.821),Vector3(2.49,.072,1.048))
	# Folded towels and a metal paper dispenser occupy the washroom.
	m.box(GALV,Vector3(-1.77,1.37,-4.296),Vector3(.205,.492,.368),.017)
	m.box(SEAL,Vector3(-1.88,1.243,-4.296),Vector3(.028,.041,.295))
	m.box(SHEET,Vector3(-1.911,1.144,-4.296),Vector3(.011,.216,.218),0.,Vector3(0,0,-12))
	for at in [Vector3(-8.387,.012,-5.413),Vector3(-12.036,.012,-5.413),Vector3(-14.59,.012,6.021)]:
		m.box("pbr_fabric_olive@weathered",at,Vector3(2.298,.011,2.46))
	var mat := Vector3(12.11,.012,3.46)
	m.box("pbr_fabric_blue@weathered",mat,Vector3(3.21,.013,2.54))
	for s: float in SIDES:
		m.box("pbr_fabric_tan@dirty",mat+Vector3(1.444*s,.008,0),Vector3(.048,.004,2.231))
		m.box("pbr_fabric_tan@dirty",mat+Vector3(0,.008,1.096*s),Vector3(2.92,.004,.046))
	m.box("pbr_fabric_olive@aged",Vector3(0,.012,10.97),Vector3(2.67,.016,1.734))
	duty._form(Vector3(11.958,.447,3.377),23.,GREEN)
	duty._loose("portable_radio",Vector3(13.535,.782,-5.03),170.)

func _orders() -> void:
	# The counter came from a shuttered office. The command number plate
	# covers the former tenant's name while leaving the veneer in use.
	var p := Vector3(.83,.979,4.384)
	m.box(ENAMEL,p,Vector3(1.653,.21,.062),.006)
	stencil(p+Vector3.BACK*.035,"E L L I S    /    P E R S O N N E L",.071)
	for s: float in SIDES:
		for t: float in SIDES:
			m.cyl(GALV,p+Vector3(s*.772,.05*t,.031),.009,.011,8,Vector3.BACK)
	# Folding movement board. Harlow's two requests use separate columns.
	m.push_at(Vector3(-5.92,2.074,1.417),Vector3.ZERO,Vector3(.896,.896,1.))
	m.box(OAK,Vector3.ZERO,Vector3(1.621,1.234,.076),.007)
	m.box(ENAMEL,Vector3(0,0,.045),Vector3(1.551,1.168,.027),.006)
	stencil(Vector3(0,.431,.062),"MOVEMENTS    /    2035",.091)
	for i in 2:
		var x := -.368+.736*i
		var at := Vector3(x,.041,.064)
		m.box(OAK,at,Vector3(.634,.508,.024),.003)
		m.box("pbr_paper_kraft@aged",at+Vector3.BACK*.014,Vector3(.615,.483,.006))
		stencil(at+Vector3(0,.161,.019),"HAVEN" if i==0 else "RANGE",.059,"26191c")
		for j in 5:
			m.box(IRON,at+Vector3(0,.077-.058*j,.019),Vector3(.527,.005,.002))
		m.box(SHEET,at+Vector3(-.047,0,.025),Vector3(.019,.452,.005),0.,Vector3(0,0,-7))
		stencil(at+Vector3(0,-.341,.002),"MEDICAL" if i==0 else "PICKUP",.055)
		m.cyl(RED,at+Vector3(-.256,.201,.034),.018,.031,14,Vector3.BACK)
	m.pop()
	# Analog wall schedule keeps the two assignments visible without power.
	m.push_at(Vector3(4.848,1.828,4.73),Vector3(0,-90,0))
	m.box(OAK,Vector3.ZERO,Vector3(2.01,1.187,.099),.008)
	m.box("pbr_paper_kraft@aged",Vector3(0,0,.052),Vector3(1.932,1.115,.018))
	for i in 5:
		var pos := Vector3(-.731+.362*i,.079+.062*sin(i),.066)
		_paper(pos,["GATE","TANK","WATER","CALLS","SHIFT"][i])
	m.box(GREEN,Vector3(0,.408,.074),Vector3(1.671,.176,.03))
	stencil(Vector3(0,.408,.094),"KEEP  THE  STRIP  OPEN",.084)
	m.box(IRON,Vector3(-.36,-.293,.083),Vector3(1.079,.027,.015))
	for i in 6:
		var at := Vector3(-.827+i*.173,-.306,.11)
		m.cyl(GALV,at,.013,.067,12,Vector3.BACK)
		if i in [0,2,3,5]:
			m.box(RED if i==2 else WHITE,at+Vector3(0,-.073,.022),Vector3(.069,.133,.019),.005)
			m.cyl(GALV,at+Vector3(0,-.149,.022),.018,.067,6)
	m.pop()
	# Low oak rail and movement-room trim, underlined with a metal tack strip.
	m.push_at(Vector3(11.86,1.891,1.353))
	m.box(ENAMEL,Vector3.ZERO,Vector3(1.889,.613,.063),.011)
	stencil(Vector3(0,.096,.039),"GEN. HARLOW",.145)
	stencil(Vector3(0,-.144,.039),"WESTERN    COMMAND",.071)
	m.pop()

func _office() -> void:
	furniture()
	var duty := DUTY.new()
	var setup := layout.duplicate()
	setup.fittings = layout.furniture
	duty.place(self,m,kit,[],["B000","Records office",0,0,0,34.,18.],setup)
	_tenants(duty)
	_orders()
	_board(Vector3(-5.165,1.92,-6.589),-90,"WEST    /    GROUND")
	_board(Vector3(-5.17,1.862,3.647),-90,"ORDERS     /     2036")
	_board(Vector3(10.165,1.794,3.731),90,"ELLIS    /    H A R L O W")
	_board(Vector3(7.171,1.984,-5.132),90,"WEST    /    DUTY")
	m.push_at(Vector3(-10.332,2.218,-1.535),Vector3(0,180,0))
	for s: float in SIDES:
		m.cyl(GREY,Vector3(s*1.281,1.113,0),.018,.658,12)
	duty._chart(Vector3.ZERO,"WEST   /   AIRLIFT")
	m.pop()
	m.push_at(Vector3(.189,1.914,1.425))
	m.box(ENAMEL,Vector3(0,1.036,0),Vector3(5.681,.522,.072))
	stencil(Vector3(0,1.041,.043),"WEST    /    DUTY   OFFICE",.245)
	m.pop()
	# Signed copies at the movement desk and a sealed records box in
	# sight of the clerk. Keep the evidence/loot approach lanes open.
	duty._form(Vector3(-14.083,.789,5.167),-11,RED)
	for row in [[-12.16,-6.11],[-8.84,-6.11]]:
		m.push_at(Vector3(row[0],.79,row[1]),Vector3(0,180,0))
		duty._monitor(Vector3(.283,0.,-.21),-12.,2)
		m.pop()
	for i in 5:
		var p := Vector3(-7.377+.104*i,1.509,8.427)
		m.box(RED if i==1 else GREEN,p,Vector3(.093,.37,.263),.007)
		m.box(SHEET,p+Vector3(0,.047,-.136),Vector3(.061,.16,.007))
		m.cyl(IRON,p+Vector3(0,-.102,-.137),.019,.014,14,Vector3.BACK)
	duty._loose("chipped_ceramic_mug",Vector3(11.924,.443,3.81),15)
	m.box(GALV,Vector3(-1.723,1.592,-3.332),Vector3(.057,.987,.827),.006)
	m.box("pbr_steel_chrome",Vector3(-1.756,1.593,-3.332),Vector3(.019,.936,.769))
	m.box(SHEET,Vector3(-4.805,.86,-4.632),Vector3(.139,.148,.207),.029)
	m.cyl(IRON,Vector3(-4.749,.858,-4.63),.029,.036,16,Vector3.RIGHT)

func build(plan: Dictionary) -> void:
	begin(plan)
	footprint = Rect2(-17.26,-9.26,34.52,25.19)
	_foundation()
	for part: Array in plan.parts:
		masonry(part,REDBRICK,LIME,PANEL,OAK,1.01)
	for wall: Array in plan.walls:
		for gap: Array in wall[6]:
			_door(wall,gap)
			if gap[2]>0 and wall[5]!=0:
				_sun_control(wall,gap)
	_portico()
	_west_colors()
	_roof()
	_ceiling()
	_office()
	close_shell({REDBRICK:Palette.material(Palette.BRICK,"804733","c1b298"),
		BLOCK:"dfc9aa",PANEL:"9eaa96",LIME:"eadcca",ENAMEL:"243b46"})
	# No terrain or distant mesas in the short-range ceiling shadow maps.
	for visual: VisualInstance3D in find_children("*","VisualInstance3D",true,false):
		visual.layers |= 8
	for lamp: Light3D in find_children("*","Light3D",true,false):
		lamp.light_cull_mask = 8
		lamp.shadow_caster_mask = 8
