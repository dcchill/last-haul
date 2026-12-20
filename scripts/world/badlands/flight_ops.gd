extends "res://scripts/world/badlands/bend_building.gd"
## Airside dispatch and the Ellis observation cab, facing the runway.
const TEAL := "pbr_metal_painted_blue@weathered"
const OAK := "pbr_wood_dark@aged"
const PLASTER := "pbr_drywall_white@dirty"
const SHEET := "pbr_paper_offwhite@aged"
const TILE := "pbr_tile_cream@dirty"
const STEEL := "pbr_steel_dark@weathered"
const DUTY := preload("res://scripts/world/badlands/duty.gd")
var duty := DUTY.new()

func _apron() -> void:
	for part: Array in layout.parts:
		masonry(part,VENEER,PLASTER,GREY,IRON)
	for wall: Array in layout.walls:
		for gap: Array in wall[6]:
			at_opening(wall,gap)
			var w: float = gap[1]
			var h: float = gap[3]-gap[2]
			var t: float = wall[4]
			var outside: bool = wall[5]!=0
			if gap[2]>0:
				glazing(w,h,t,ceili(w/1.272),1 if gap[4]=="light" and w>3.4 else 2,TEAL if outside else IRON)
				if outside:
					m.box(GALV,Vector3(0,-.042,.098),Vector3(w+.119,.082,.398),.007)
					m.box(TEAL,Vector3(0,h+.081,.132),Vector3(w+.21,.131,.178),.009)
				if w>7.:
					for i in 8:
						var x := w*((i+.5)/8.-.5)
						var depth := .29+.425*absf(sin(i*.751))
						m.box("pbr_fabric_olive@weathered",Vector3(x,h-depth*.5,-.184),Vector3(w/8.-.045,depth,.011))
						m.cyl(GREY,Vector3(x,h-depth,-.19),.016,w/8.-.034,10,Vector3.RIGHT)
			else:
				jamb(w,h,t,STEEL)
				if gap[4] not in ["apron","tower","crew","exit","shop"]:
					var left: bool = gap[4] in ["dispatch","brief","wc","line"]
					pinned(w,h,t,-1. if left else 1.,1. if wall[1]<0 else -1.,TEAL,gap[4]!="wc")
				if outside and gap[4]!="tower":
					panel(CONCRETE,Vector3(0,-.097,.601),Vector3(w+.228,.182,.876),.005)
					m.box(IRON,Vector3(0,h+.38,.851),Vector3(w+.94,.091,1.452),.008)
					for s: float in SIDES:
						m.tube(GALV,Vector3(w*.524*s,h+.767,.174),Vector3(w*.524*s,h+.427,1.481),.023)
					m.box(OCHRE,Vector3(0,h+.38,1.582),Vector3(w+.946,.089,.047))
				var heading := -1. if wall[1]>0 and not outside else 1.
				if gap[4]=="tower":
					heading = -1.
				m.box(TEAL,Vector3(0,h+.166,heading*(t*.5+.038)),Vector3(1.14,.229,.069),.008)
				stencil(Vector3(0,h+.163,heading*(t*.5+.074)),String(gap[4]).to_upper(),.131,"fae3ad",180. if heading<0 else 0.)
			m.pop()
	for at: Vector3 in [Vector3(-.5,0,-1.808),Vector3(5.012,0,6.427)]:
		var front := at.z>0
		var w := 18.32 if front else 29.36
		var depth := 6.083 if front else 10.744
		panel(TILE,at-Vector3.UP*.144,Vector3(w,.288,depth),.006)
		panel(PLASTER,at+Vector3.UP*3.489,Vector3(w,.168,depth))
		m.box(GREY,at+Vector3.UP*3.59,Vector3(w+.72,.147,depth+.876),.018)
		for i in ceili(w):
			m.box(IRON,at+Vector3((i-.5*floorf(w))*.973,3.688,0),Vector3(.029,.057,depth+.734))
	# Copper-coloured blade screen on the low release wing. Posts carry
	# an independent canopy with fascia, channel and unfaced soffit.
	for x in [-4.37,.019,5.92,8.88,13.965]:
		var p: Vector3 = Vector3(x,0,11.08)
		panel(TEAL,p+Vector3.UP*1.734,Vector3(.153,3.468,.161),.007)
		m.box(GALV,p+Vector3.UP*.108,Vector3(.277,.216,.284),.012)
		m.tube(TEAL,p+Vector3.UP*2.55,p+Vector3(0,3.448,-.89),.061)
	for i in 14:
		var x := -4.39+i*.674
		m.box(GALV,Vector3(x,3.412,10.36),Vector3(.057,.169,2.189))
	panel(WHITE,Vector3(4.84,3.55,10.38),Vector3(19.5,.146,2.47),.006)
	m.box(TEAL,Vector3(4.84,3.642,11.631),Vector3(19.63,.649,.153),.009)
	m.box(OCHRE,Vector3(4.84,3.405,11.713),Vector3(19.59,.048,.021))
	stencil(Vector3(4.86,3.703,11.719),"ELLIS       /       FLIGHT   OPERATIONS",.286)
	for i in range(5):
		m.box(OCHRE,Vector3(11.36,.003,9.816+i*.49),Vector3(2.12,.006,.192))
	for s: float in SIDES:
		for z in [-6.39,2.89]:
			m.cyl(GALV,Vector3(14.83*s-.5,1.887,z),.086,3.581,16)
	for i in 10:
		m.box(IRON,Vector3(-13.61+i*2.88,3.391,-1.81),Vector3(.074,.054,10.14))
	for i in 6:
		var p := Vector3(1.412,3.276,5.49+i*.54)
		m.box(TEAL,p,Vector3(10.096,.122,.082),.004)
	for p: Vector3 in [Vector3(-10.,3.34,-3.59),Vector3(-2.12,3.34,-3.1),Vector3(4.18,3.34,-3.1),
			Vector3(7.37,3.34,-3.61),Vector3(11.5,3.34,-3.74),Vector3(-6.45,3.34,1.62),
			Vector3(7.52,3.34,1.62),Vector3(10.43,3.34,6.33),Vector3(1.31,3.34,5.15)]:
		m.box(GREY,p,Vector3(1.92,.127,.28),.009)
		m.box("light_office",p-Vector3.UP*.071,Vector3(1.824,.025,.214))
		light(p-Vector3.UP*.324,1.827,6.76,"ffe7bf")

func _flight(plan: Dictionary,n: int) -> void:
	var count: int = plan.treads
	var run: float = plan.going*count
	var rise: float = plan.rise*count
	var width := 2.328
	var turn := -1. if n%2 else 1.
	var x := -1.239*turn
	var y := rise*n
	var mid := Vector3(x,y+rise*.5,0)
	# A continuous walking plane joins the landings. Individual treads
	# keep their exposed noses, sheet-steel returns and grip strips.
	var angle := -turn*atan2(rise,run)
	var normal := Vector3.UP.rotated(Vector3.RIGHT,angle)
	solid(mid-normal*.084,Vector3(width,.168,Vector2(run,rise).length()),Vector3(rad_to_deg(angle),0,0))
	for j in count:
		var top := Vector3(x,y+plan.rise*(j+1),turn*(-run*.5+plan.going*(j+.5)))
		m.box(GREY,top-Vector3.UP*.085,Vector3(width,.17,plan.going),.004)
		m.box(OCHRE if j in [0,9] else IRON,top+Vector3(0,.001,-turn*.126),Vector3(width-.081,.005,.047))
	for s: float in SIDES:
		var foot := Vector3(x+s*1.091,y,-turn*1.6)
		var head := foot+Vector3(0,rise,run*turn)
		m.box(TEAL,(head+foot)*.5,Vector3(.106,.266,Vector2(run,rise).length()),.006,Vector3(rad_to_deg(angle),0,0))
		for j in 4:
			var p := foot.lerp(head,j/3.)
			m.cyl(IRON,p+Vector3.UP*.488,.024,.978,12)
		for offset in [.481,.974]:
			m.tube(GALV,foot+Vector3.UP*offset,head+Vector3.UP*offset,.036,.036,16)
		solid((foot+head)*.5+Vector3.UP*.477,Vector3(.071,.829,Vector2(run,rise).length()),Vector3(rad_to_deg(angle),0,0))
	if n<int(plan.flights)-1:
		panel(BLOCK,Vector3(0,y+rise-.087,turn*2.523),Vector3(5.08,.174,1.846))
		var inside := turn>0
		m.push_at(Vector3(0,y+rise+1.49,turn*3.371),Vector3(0,180 if inside else 0,0))
		m.box(TEAL,Vector3.ZERO,Vector3(1.186,.576,.062),.012)
		stencil(Vector3(0,0,.036),"EL   +%02d" % int(roundf(y+rise)),.281)
		m.pop()
	# Closed side liner behind the handrail and a replaceable task lamp.
	var wall := Vector3(-turn*2.481,y+1.997,-.214)
	m.box(IRON,wall,Vector3(.112,.246,.733),.016)
	m.box("light_office",wall+Vector3(turn*.064,0,0),Vector3(.031,.184,.648),.013)
	if n%2:
		light(wall+Vector3(turn*.36,0,0),1.124,4.63,"ffdfae")

func _shaft(tower: Dictionary) -> void:
	panel(CONCRETE,Vector3(0,-.156,0),Vector3(5.792,.312,7.284))
	var top: float = tower.level
	for s: float in SIDES:
		panel(BLOCK,Vector3(s*2.7,(3.41+top)*.5,0),Vector3(.32,top-3.41,7.51))
		panel(BLOCK,Vector3(0,(3.41+top)*.5,3.6*s),Vector3(5.4,top-3.41,.32))
		# Protect services with a continuous ribbed casing and pin bands.
		m.box(TEAL,Vector3(s*2.945,9.738,-1.69),Vector3(.302,12.381,1.92))
		for i in 9:
			m.box(IRON,Vector3(s*3.106,9.732,-2.536+i*.202),Vector3(.077,12.384,.049))
		for i in 5:
			var h := 3.44+2.99*i
			m.box(GALV,Vector3(2.867*s,h,0),Vector3(.062,.076,7.476))
			m.box(GALV,Vector3(0,h,3.776*s),Vector3(5.716,.076,.062))
		m.box(TEAL,Vector3(0,11.33,s*3.773),Vector3(4.069,2.441,.066))
		m.box(OCHRE,Vector3(0,10.424,s*3.814),Vector3(3.661,.063,.012))
		for z in [-2.69,.26]:
			m.box(IRON,Vector3(s*3.077,6.763,z),Vector3(.193,.739,1.48))
			for j in 6:
				m.box(GALV,Vector3(s*3.214,6.456+.119*j,z),Vector3(.165,.051,1.386),0.,Vector3(0,0,-21*s))
		stencil(Vector3(0,11.33,s*3.811),"TWR",1.192,"ecdfb3",0. if s>0 else 180.)
		for z in [-3.442,3.442]:
			m.box(BLOCK,Vector3(s*2.685,9.532,z),Vector3(.638,12.204,.675),.018)
		for z in [-1.86,1.86]:
			m.tube(IRON,Vector3(s*2.71,13.211,z),Vector3(s*5.97,16.51,z),.162,.162,8)
			m.tube(IRON,Vector3(s*1.99,13.211,signf(z)*3.56),Vector3(s*1.99,16.51,signf(z)*6.04),.162,.162,8)
	for n in int(tower.flights):
		_flight(tower,n)

func _slab(points: Array,y: float,thick: float,material: String) -> void:
	var verts := PackedVector3Array()
	var top := []
	var bottom := []
	for point: Vector2 in points:
		var p := Vector3(point.x,y,point.y)
		top.append(p)
		bottom.append(p-Vector3.UP*thick)
		verts.append(p)
		verts.append(p-Vector3.UP*thick)
	var shape := ConvexPolygonShape3D.new()
	shape.points = verts
	var object := CollisionShape3D.new()
	object.shape = shape
	object.transform = m.xform
	fixed.add_child(object)
	m.poly(material,top,Vector3.UP)
	m.poly(GREY,bottom,Vector3.DOWN)
	for i in top.size():
		var outward: Vector3 = (top[i]-top[i-1]).cross(Vector3.UP)
		m.quad(IRON,top[i],top[i-1],bottom[i-1],bottom[i],outward)

func _cab_slab() -> void:
	var a := 6.31
	var q := a*(sqrt(2.)-1.)
	for s: float in SIDES:
		_slab([Vector2(2.54*s,-a),Vector2(q*s,-a),Vector2(a*s,-q),
			Vector2(a*s,q),Vector2(q*s,a),Vector2(2.54*s,a)],0.,.292,TEAL)
	panel(TEAL,Vector3(0,-.146,-3.955),Vector3(5.08,.292,4.71))
	panel(TEAL,Vector3(0,-.146,4.875),Vector3(5.08,.292,2.87))
	# Guard the stair opening. The returning flight has a clear end.
	for side: float in SIDES:
		var x := side*2.53
		for j in 5:
			m.cyl(IRON,Vector3(x,.483,-1.575+j*1.25),.028,.966,14)
		for h in [.444,.964]:
			m.cyl(GALV,Vector3(x,h,.932),.035,5.06,16,Vector3.BACK)
		solid(Vector3(x,.482,.928),Vector3(.068,.964,5.061))
	for j in 4:
		m.cyl(IRON,Vector3((j-1.5)*1.26,.482,3.398),.028,.964,14)
	for h in [.444,.964]:
		m.cyl(GALV,Vector3(0,h,3.397),.035,5.08,16,Vector3.RIGHT)
		m.cyl(GALV,Vector3(-1.271,h,-1.58),.035,2.54,16,Vector3.RIGHT)
	solid(Vector3(0,.482,3.397),Vector3(5.08,.964,.066))
	solid(Vector3(-1.271,.482,-1.58),Vector3(2.54,.964,.066))
	m.cyl(IRON,Vector3(-.055,.485,-1.58),.029,.97,14)

func _position(north: bool) -> void:
	# Same measured envelope as the seat plan. Folded steel carcass with
	# a recessed knee space, replaceable rubber nose and inclined face.
	solid(Vector3(0,.397,0),Vector3(2.,.794,.946))
	for s: float in SIDES:
		var p := Vector3(s*.785,.398,0)
		m.box(IRON,p-Vector3.UP*.338,Vector3(.331,.112,.699),.008)
		m.box(TEAL,p,Vector3(.384,.688,.86),.012)
		for j in 4:
			var y := .192+.153*j
			m.box(GREY,Vector3(.784*s,y,.43),Vector3(.346,.143,.012),.003)
			m.box(IRON,Vector3(.784*s,y+.012,.442),Vector3(.193,.042,.017),.004)
			m.box(GALV,Vector3(.784*s,y+.027,.456),Vector3(.198,.019,.028),.002)
	m.box(GREY,Vector3(0,.513,-.35),Vector3(1.21,.413,.099))
	m.box(TEAL,Vector3(0,.771,0),Vector3(1.99,.073,.927),.012)
	m.box(SEAL,Vector3(0,.768,.464),Vector3(1.965,.059,.026),.011)
	m.box(IRON,Vector3(0,.983,-.296),Vector3(1.951,.361,.331),.022)
	m.push_at(Vector3(0,1.039,-.139),Vector3(-21.,0,0))
	m.box(GREY,Vector3.ZERO,Vector3(1.979,.409,.095),.012)
	for i in 3:
		var x := -.544+i*.579
		m.box(IRON,Vector3(x,0,.057),Vector3(.557,.376,.042),.008)
		m.box("screen_off",Vector3(x,.008,.08),Vector3(.502,.299,.009))
		var label: String = (["APPROACH","WIND","TANKER"] if north else ["DEPART","TAXI","GROUND"])[i]
		stencil(Vector3(x,.124,.087),label,.037,"c5f3be")
		if (north and i==0) or (not north and i==2):
			for r in [.049,.092]:
				for k in 24:
					var v := Vector3(x,-.018,.087)
					var a := TAU*k/24.
					var b := TAU*(k+1)/24.
					m.tube("light_green",v+Vector3(sin(a),cos(a),0)*r,v+Vector3(sin(b),cos(b),0)*r,.0015,.0015,5)
			m.box("light_green",Vector3(x+.034,-.001,.086),Vector3(.009,.012,.002))
		else:
			for j in 6:
				var y := .066-j*.03
				m.box("light_green",Vector3(x-.144,y,.087),Vector3(.102,.004,.002))
				m.box("light_amber" if (j+i)%3==0 else "screen",Vector3(x+.092,y,.087),Vector3(.145+.068*sin(j+i),.006,.002))
		m.cyl("light_green" if i!=1 else "light_amber",Vector3(x+.189,-.166,.081),.009,.006,12,Vector3.BACK)
		for s: float in SIDES:
			m.cyl(GALV,Vector3(x+.261*s,.162,.081),.006,.008,8,Vector3.BACK)
	m.pop()
	# Handwritten strips sit in removable channels. The left position
	# keeps an open row for the incoming tanker.
	for i in (3 if north else 4):
		var at := Vector3(-.495,.818,.132+.083*i)
		m.box(IRON if i%2 else TEAL,at,Vector3(.678,.021,.081),.004)
		m.box(SHEET,at+Vector3.UP*.012,Vector3(.604,.006,.062))
		for j in 6:
			var point := at+Vector3(-.261+j*.103,.016,0)
			m.box(RED if j==1 else IRON,point,Vector3(.052,.002,.009))
			m.box(IRON,point+Vector3.RIGHT*.04,Vector3(.002,.002,.059))
	for j in 3:
		for i in 8:
			var at := Vector3(-.019+.045*i,.824,.162+.046*j)
			m.box(WHITE if i<6 else GREEN if i==6 else OCHRE,at,Vector3(.041,.025,.041),.004)
	m.box(IRON,Vector3(.669,.832,.217),Vector3(.481,.057,.262),.006)
	for j in 4:
		var p := Vector3(.523+j*.091,.878,.193)
		m.cyl(GALV,p,.031,.06,18)
		m.cyl(SEAL,p+Vector3.UP*.032,.026,.009,18)
		m.box(WHITE,p+Vector3(0,.039,.014),Vector3(.006,.002,.019))
		m.cyl("light_green",p+Vector3(0,-.013,.084),.009,.009,10)
	# Jointed boom and perforated microphone head.
	var base := Vector3(.835,.909,.112)
	m.cyl(GALV,base,.031,.139,20)
	var elbow := base+Vector3(-.013,.304,.058)
	var cap := elbow+Vector3(-.168,.021,.153)
	m.tube(SEAL,base,elbow,.011)
	m.tube(IRON,elbow,cap,.013)
	m.sphere(IRON,elbow,Vector3.ONE*.022,2)
	m.sphere(SEAL,cap,Vector3(.044,.041,.063),3)
	for i in 5:
		m.cyl(GREY,cap+Vector3(-.023+i*.011,0,.047),.0015,.047,6)

func _fittings() -> void:
	# Clear light to the briefing table. A vertical filing rail takes
	# revisions to the fuel request from the adjacent crew passage.
	m.push_at(Vector3(-5.163,1.913,-3.677),Vector3(0,-90.,0))
	duty._chart(Vector3.ZERO,"ELLIS   /   AIRLIFT")
	m.pop()
	var home := preload("res://scripts/world/badlands/domestic.gd").new()
	home.m = m
	home.host = self
	home.kit = kit
	home.story = 2
	home.accent = home.SAGE
	m.push_at(Vector3(-4.49,0,-4.29),Vector3(0,90,0))
	home._counter(false)
	m.pop()
	home._clock(-6.662,-6.829)
	home._clock(7.915,3.49)
	home._clock(3.29,-.111)
	m.push_at(Vector3(2.506,0,-2.226),Vector3(0,-90,0))
	home._landscape(Vector3(0,1.58,0),1.194)
	m.pop()
	# Temporary release tags, clipped across a single rail beside the
	# exterior door. A staffed return desk looks onto the issue queue.
	m.push_at(Vector3(9.106,1.87,3.506))
	m.box(OAK,Vector3.ZERO,Vector3(2.681,1.387,.061),.008)
	m.box("pbr_paper_kraft@aged",Vector3(0,0,.034),Vector3(2.572,1.279,.006))
	m.box(TEAL,Vector3(0,.434,.045),Vector3(2.368,.263,.018))
	stencil(Vector3(0,.43,.057),"LINE    /    RETURN",.142)
	for j in 6:
		var p := Vector3(-.859+.349*j,-.011,.053)
		m.box(GALV,p,Vector3(.253,.396,.029),.003)
		if j==3:
			continue
		m.box(SHEET,p+Vector3.BACK*.023,Vector3(.234,.346,.005))
		m.box(RED if j==5 else IRON,p+Vector3(0,.129,.027),Vector3(.124,.03,.003))
		m.box(IRON,p+Vector3(0,.171,.029),Vector3(.056,.061,.009),.003)
		for i in 6:
			m.box(IRON,p+Vector3(0,.061-i*.036,.027),Vector3(.183,.004,.003))
		stencil(p-Vector3.UP*.307,"0"+str(j+1),.059,"433a36")
	m.pop()
	for k in 4:
		var p := Vector3(3.347,1.714,-5.91+k*1.02)
		m.box(TEAL,p,Vector3(.014,.096,.301),.002)
		stencil(p+Vector3.RIGHT*.009,"E   "+str(24+k),.048,"f4e9ca",90)
	m.box(IRON,Vector3(5.849,1.61,-4.21),Vector3(.094,.109,2.583),.006)
	for j in 6:
		m.cyl(GALV,Vector3(5.758,1.613,-5.21+j*.39),.012,.151,12,Vector3.RIGHT)
	# Coiled leads from the bench to the inspection lamp.
	for i in 3:
		var last := Vector3.ZERO
		for j in 25:
			var angle := TAU*j/24.
			var p := Vector3(13.782-.021*i,1.521+.246*cos(angle),-6.04+.23*sin(angle))
			if j:
				m.tube(SEAL,p,last,.014)
			last = p
	m.cyl(GALV,Vector3(13.748,1.733,-6.04),.029,.198,12,Vector3.RIGHT)
	# Repairs to the wall by the rest bunk and a map copy on the table.
	duty._form(Vector3(-1.147,.441,-5.12),-9,GREEN)
	duty._loose("chipped_ceramic_mug",Vector3(-.788,.441,-4.973),7)
	duty._loose("portable_radio",Vector3(1.912,.024,-2.969),110)
	for i in 3:
		m.box(IRON,Vector3(7.94,.652,-6.765+.042*i),Vector3(.951,.012,.051),.003)
	m.box(GALV,Vector3(8.612,1.564,-3.455),Vector3(.058,.956,.781),.008)
	m.box("pbr_steel_chrome",Vector3(8.573,1.564,-3.455),Vector3(.026,.894,.708))

func _cab(tower: Dictionary) -> void:
	m.push_at(Vector3.UP*tower.level)
	_cab_slab()
	var ring := []
	var roof := []
	var half := .41421356
	for i in 8:
		var angle := 45.*i
		m.push_at(Vector3.ZERO,Vector3(0,angle,0))
		roof.append(Vector3(7.31*half,3.514,7.31).rotated(Vector3.UP,deg_to_rad(angle)))
		ring.append(Vector3(7.31*half,3.841,7.31).rotated(Vector3.UP,deg_to_rad(angle)))
		panel(TEAL,Vector3(0,.299,6.31),Vector3(5.27,1.041,.19))
		m.box(WHITE,Vector3(0,.748,6.32),Vector3(5.327,.147,.322))
		m.box(GALV,Vector3(0,-.163,6.31),Vector3(5.342,.158,.358))
		var low := Vector3(-half*6.31,.819,6.31)
		var high := Vector3(-half*6.82,3.343,6.82)
		var x := Vector3.RIGHT
		var pitch := -rad_to_deg(atan2(.51,2.524))
		for j in 3:
			var a := low+x*(2.*6.31*half*j/3.)
			var b := high+x*(2.*6.82*half*j/3.)
			var c := b+x*(2.*6.82*half/3.)
			var d := a+x*(2.*6.31*half/3.)
			m.quad(GLASS,a,b,c,d,Vector3.BACK)
			var r := .089 if j==0 else .041
			m.tube(IRON,a,b,r,r,8)
			m.tube(TEAL,a+Vector3.BACK*r*.73,b+Vector3.BACK*r*.73,r*.58,r*.58,8)
		solid(Vector3(0,2.08,6.565),Vector3(5.57,2.575,.069),Vector3(-pitch,0,0))
		m.box(IRON,Vector3(0,3.36,6.804),Vector3(5.76,.317,.207))
		m.box(TEAL,Vector3(0,3.677,7.31),Vector3(6.132,.434,.146))
		m.box(OCHRE,Vector3(0,3.51,7.374),Vector3(6.19,.101,.047))
		m.box(GALV,Vector3(0,3.912,7.31),Vector3(6.165,.086,.221))
		for end: float in SIDES:
			m.tube(IRON,Vector3(end*1.818,3.294,6.657),Vector3(end*1.818,3.504,7.26),.039)
		m.box(IRON,Vector3(0,3.473,4.667),Vector3(3.382,.111,.342))
		m.box("light_office" if i%3==0 else WHITE,Vector3(0,3.408,4.667),Vector3(3.291,.032,.292))
		m.pop()
	m.poly(GREY,ring,Vector3.UP)
	m.poly(PLASTER,roof,Vector3.DOWN)
	var points := PackedVector3Array(roof)
	points.append_array(PackedVector3Array(ring))
	var cover := ConvexPolygonShape3D.new()
	cover.points = points
	var lid := CollisionShape3D.new()
	lid.shape = cover
	lid.transform = m.xform
	fixed.add_child(lid)
	for i in 3:
		var p := Vector3((i-1)*1.27,3.882,-4.23)
		m.cyl(IRON,p,.16,.391,18)
		m.tube(GALV,p,p+Vector3.UP*(2.83+i*.997),.076,.02,14)
	m.cyl(GALV,Vector3(0,4.46,0),.094,1.38,18)
	m.cyl(IRON,Vector3(0,5.141,0),.26,.153,18)
	m.cyl("light_red",Vector3(0,5.308,0),.164,.25,18)
	m.sphere("light_red",Vector3(0,5.425,0),Vector3(.165,.126,.165),2)
	for row: Array in tower.furniture:
		m.push_at(Vector3(row[1],0,row[2]),Vector3(0,row[3],0))
		if row[0]=="controller":
			_position(row[1]<0)
		else:
			fitting(row[0],m.xform)
		m.pop()
	light(Vector3(-1.48,3.11,4.29),1.23,5.86,"ffe6c1")
	m.pop()

func _detail() -> void:
	# The amber pre-flight board faces into the line of desks. The
	# briefing room's master list carries the times for the crews.
	m.push_at(Vector3(6.322,1.977,6.413),Vector3(0,-90,0))
	duty._chart(Vector3.ZERO,"FLIGHT   /   RELEASE")
	m.pop()
	# Undersill cable tray, desk leads and log strip pockets.
	m.box(TEAL,Vector3(1.215,.467,9.034),Vector3(10.264,.109,.124))
	for x: float in [-1.84,1.51,4.56]:
		m.box(WHITE,Vector3(x,.487,8.936),Vector3(.334,.147,.082),.004)
		m.tube(SEAL,Vector3(x,.481,8.869),Vector3(x+.182,.149,8.547),.013)
		m.tube(SEAL,Vector3(x+.182,.149,8.547),Vector3(x+.114,.636,8.396),.013)
		m.box(GALV,Vector3(x,.534,8.354),Vector3(1.699,.14,.101),.011)
	for i in 3:
		var p := Vector3(-1.91+i*.54,1.551,-.101)
		m.box(TEAL,p,Vector3(.511,.707,.044),.007)
		for j in 3:
			m.box(SHEET,p+Vector3(-.056,.216-.168*j,.043),Vector3(.313,.188,.021))
			m.box(GREY,p+Vector3(0,.147-.168*j,.076),Vector3(.498,.122,.082),.008)
			stencil(p+Vector3(0,.144-.168*j,.119),["CREW","RAMP","FUEL"][i]+"   "+str(j+1),.043)
	# Part-height ceramic splash and service trunk behind the fixtures.
	for k in 9:
		for j in 5:
			m.box(TILE,Vector3(6.22+k*.291,.153+j*.293,-6.796),Vector3(.286,.286,.052),.002)
	m.cyl(GALV,Vector3(7.005,1.047,-6.683),.041,.833,20)
	m.cyl(IRON,Vector3(7.005,1.43,-6.683),.069,.126,16)
	m.box(WHITE,Vector3(8.611,1.284,-4.379),Vector3(.171,.399,.366),.034)
	m.box(SHEET,Vector3(8.522,1.083,-4.379),Vector3(.008,.176,.218))
	# Flashed air intake and low, shielded approach lights.
	for x: float in [-8.22,6.61]:
		var centre := Vector3(x,4.072,-4.34)
		m.box(TEAL,centre,Vector3(2.814,.847,1.721),.029)
		for j in 8:
			m.box(IRON,centre+Vector3(0,j*.089-.31,-.881),Vector3(2.482,.04,.092),.004)
		for s: float in SIDES:
			m.cyl(GREY,centre+Vector3(.66*s,.471,0),.61,.145,29)
			for j in 9:
				m.box(IRON,centre+Vector3(.66*s,.552,.117*(j-4)),Vector3(2*sqrt(.326-pow(.117*(j-4),2)),.026,.043))
		m.box(GALV,centre+Vector3(0,-.067,2.144),Vector3(1.17,.616,2.567),.036)
	for x in [-2.45,5.72,11.37]:
		m.box(IRON,Vector3(x,3.397,10.117),Vector3(1.378,.168,.349),.015)
		m.box("light_office",Vector3(x,3.298,10.117),Vector3(1.187,.046,.252),.009)
	# Grounding strap and junction boxes for the aerials.
	m.cyl(GALV,Vector3(-12.991,8.034,5.014),.062,15.76,16)
	for h in range(1,15,2):
		m.box(IRON,Vector3(-12.957,h,5.014),Vector3(.257,.074,.149))
	for j in 4:
		var at := Vector3(-12.979,1.264,6.26+.593*j)
		m.box(GALV,at,Vector3(.234,.878,.536),.023)
		m.box(TEAL,at-Vector3.RIGHT*.113,Vector3(.031,.728,.462),.006)
		m.cyl(IRON,at+Vector3(-.03,.899,0),.031,.962,16)
		m.cyl(IRON,at+Vector3(-.03,-.632,0),.031,.467,16)
		stencil(at+Vector3(-.134,.15,0),"T   0"+str(j+1),.071,"e7e1c5",-90)
	m.cyl(GALV,Vector3(-13.001,2.633,6.567),.054,3.071,16,Vector3.BACK)

func build(plan: Dictionary) -> void:
	begin(plan)
	footprint = Rect2(-15.2,-7.2,29.4,18.36)
	_apron()
	furniture()
	var setup := layout.duplicate()
	setup.fittings = layout.furniture
	duty.place(self,m,kit,[],["B002","Flight",0,0,0,29.,16.],setup)
	_fittings()
	_detail()
	var tower: Dictionary = plan.points.tower
	m.push_at(Vector3(tower.centre[0],0,tower.centre[1]))
	_shaft(tower)
	_cab(tower)
	m.pop()
	close_shell({VENEER:Palette.material(Palette.BLOCK,"cabfa3","425453"),
		TEAL:"375457",BLOCK:"dcceb8",GREY:"8b8378",PLASTER:"efeada"})
	for visual: VisualInstance3D in find_children("*","VisualInstance3D",true,false):
		visual.layers |= 16
	for lamp: Light3D in find_children("*","Light3D",true,false):
		lamp.light_cull_mask = 16
		lamp.shadow_caster_mask = 16
