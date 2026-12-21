extends "res://scripts/world/whiteout/fabrication.gd"
## Sections through the remaining surface stations. Roof volumes are service
## enclosures. The structural openings still come from the room schedule.
const SHEDS := ["C03","D03","E02","G01","G02","G03","G05","H01","H02"]
const LODGES := ["A02","F01","F02","F03","F05","F07"]
const CLINIC := ["C02","C04","F04"]
const WATCH := ["E01","E03","E04","E05","H05"]
const Service := preload("res://scripts/world/whiteout/service_buildings.gd")
const Workshop := preload("res://scripts/world/whiteout/workshops.gd")
# Bearing centres between the paired openings in both governor floors.
const BUTTRESSES := [-23.17,-14.57,-4.31,5.08,14.47,24.59]

func build() -> void:
	if code in Service.SITES:
		if k.visual:
			_shell()
		var service := Service.new()
		service.setup(k,code,Vector2(w,d),h)
		service.build()
		return
	_bearings()
	if not k.visual:
		return
	_shell()
	_entry()
	var ends := preload("res://scripts/world/whiteout/service_ends.gd").new()
	ends.setup(k,code,Vector2(w,d),h)
	ends.build()
	if code in ["D04","G02","E02"]:
		var works := Workshop.new()
		works.setup(k,code,Vector2(w,d),h)
		works.build()
	match code:
		"B01": _communications()
		"B03":
			plant(-3,h,0,5,2.28,7)
			_observatory()
		"C01": _computing()
		"C02": _helix()
		"C03","G01","G03","E02","G02","G05": _freight()
		"D03","H02": _engine()
		"E01","E03","E04","E05","H05": _watch()
		"A02","F01","F02","F03","F05": _housing()
		"H01": _hydro()
		"G04": _terminal()
		"F04": _clinic()

func _bearings() -> void:
	if code in ["G01","G03","E02","G02"]:
		for side in [-1,1]:
			footing(BASE,w+2.82,side*(d-.76),.46,.46,4.53)
	if code=="B01":
		footing(BASE,-w-1.1,4.8,2.41,8.6,15.1)
	if code=="E01":
		footing(CAST,w+1.11,6,2.46,9.15,17.3)
	if code=="C02":
		footing(SKIN,-w-1.1,-4.71,2.36,11.13,17.2)
	if code in ["G01","G03","C03","G02","E02","H02"]:
		for x in [-w+.61,-3.92,3.92,w-.61]:
			footing(DARK,x,d+2.15,.34,.44,h-.79)
	if code=="H01":
		for x in BUTTRESSES:
			footing(CAST,x,d+1.06,1.02 if x< -22 else 1.36,2.13,15.2)
	if code=="F01":
		for x in [-w+.51,-4,4,w-.51]:
			footing(BASE,x,d+1.45,.37,.37,h)
	if code=="F02":
		for x in [-w+.68,-6,6,w-.68]:
			footing("wood_dark",x,d+1.68,.29,.29,7.2)
	if code=="F01":
		footing(CAST,w+.98,.3,2.14,6.3,14.62)

func _shell() -> void:
	var frame := BASE if code in WATCH else (FLUTE if code in SHEDS else SKIN)
	var lip := "metal_white" if code in CLINIC else ("wood_dark" if code in LODGES else frame)
	for side: int in [-1,1]:
		turn(Vector3(0,0,side*d),0 if side>0 else 180)
		for deck in k.host.decks:
			var top: float = deck.y+deck.h
			var drop := maxf(.39,float(deck.h)-3.08)
			box(frame,0,top-.5*drop,.061,w*2,drop,.16)
			box(lip,0,top-.09,.21,w*2+.24,.34,.47)
			if top<h:
				box(ICE,0,top+.118,.239,w*2+.25,.082,.47)
			for s in [-1,1]:
				box(BASE if deck.y==0 else lip,s*(w+1.58)*.5,deck.y+.43,.051,w-1.58,.9,.12)
			if deck.h>4.9:
				for j in floori(w/3.0):
					grille((j+.5)*6-w,top-1.29,.19,4.46,1.39,6)
			for line_spec in deck.walls:
				if line_spec[4]<.27 or line_spec[0]!=0 or signf(line_spec[1])!=side:
					continue
				for hole in line_spec[5]:
					if hole[2]!="glass":
						continue
					var x: float = hole[0]*side
					if code in WATCH:
						# Deep armoured brows over existing vision lights.
						box(BASE,x,deck.y+2.88,.41,hole[1]+.61,.32,1.08,.054)
					elif code in CLINIC:
						box("metal_white",x,deck.y+2.9,.28,hole[1]+.31,.31,.73)
					elif code in LODGES:
						for s in [-1,1]:
							box("wood_dark",x+s*(hole[1]*.5+.16),deck.y+2,.12,.21,1.91,.29)
		for end in [-1,1]:
			box(lip,end*(w-.109),h*.5,.12,.28,h,.31)
			var u := Vector3(end*(w-.157),.36,.328)
			t.tube(ZINC,u,u+Vector3.UP*(h-.31),.079,-1,9)
			for j in ceili(h/2.1):
				n.cyl(DARK,u+Vector3.UP*(.26+2.1*j),.093,.104,10)
		restore()
		turn(Vector3(w*side,0,0),side*90)
		var bay_count := maxi(2,roundi(2*d/4.52))
		var pitch := d*2/bay_count
		for i in bay_count:
			var x := -d+pitch*(.5+i)
			if code in ["C01","C02"] and absf(x)<4.5:
				continue
			if code not in LODGES:
				box(frame,x,h*.53,.058,pitch-.14,h*.91,.144)
				if i%2==0 and h>5:
					grille(x,h*.68,.17,pitch-.57,1.91,8)
			else:
				box("wood_dark",x,h*.73,.11,pitch-.14,h*.47,.25)
				for j in 6:
					t.box("wood",Vector3(x+(j-2.5)*pitch/6,h*.73,.244),Vector3(.051,h*.46,.051))
			box(CAST if code in SHEDS else DARK,x-pitch*.5+.07,h*.5,.19,.3,h,.39)
		var clear_end := code not in ["G01","G03","G02","E01","F02","G04","C02","F03","H01","C01","H05","F04","C03","C04"]
		if d>6 and clear_end and not (code=="E02" and side>0) and not (code in ["A02","F01","C03"] and side<0):
			box(BASE,d*.6,h*.52,.32,3.79,2.46,.31)
			box(FIRE,d*.6,h*.52-1.04,.49,3.81,.21,.064)
			label(code,d*.6,h*.52,.49,1.41)
		restore()
	if code not in LODGES and code not in Service.SITES:
		cap(0,h+.38,0,w*2+.74,d*2+.74,frame,.36)

func _entry() -> void:
	turn(Vector3(0,0,d),0)
	var width := minf(w*1.34,8.23)
	var reach := 3.41
	var finish := DARK
	if code in CLINIC:
		width = minf(w*1.52,12.1)
		reach = 4.7
		finish = "metal_white"
	elif code in WATCH:
		finish = BASE
		reach = 2.33
	elif code in LODGES:
		finish = "wood_dark"
		reach = 3.18
	elif code in SHEDS:
		width = minf(w,6.74)
		reach = 2.17
	if code not in ["F01","F02"]:
		cap(0,3.41,reach*.5,width,reach,finish,.41)
	for s: int in [-1,1]:
		box(finish,s*1.45,1.49,.124,.24,3,.35)
		t.box(ZINC,Vector3(s*1.45,1.42,.33),Vector3(.122,2.79,.084))
		t.box(WARM if powered else "light_amber",Vector3(s*1.16,2.95,reach*.48),Vector3(.11,.074,reach*.73))
		if code in LODGES or code in CLINIC:
			t.tube(finish,Vector3(s*2,2.04,.07),Vector3(s*2,3.01,reach*.72),.089)
		if code in WATCH:
			for j in 4:
				n.box(FIRE,Vector3(s*1.45,.25+.237*j,.381),Vector3(.157,.099,.027),0,Vector3(0,0,23))
	var title := str(k.host.get_parent().terrain.plan.sites[code].name).to_upper()
	var size := minf(.324,(width-1.47)*1.53/title.length())
	box(DARK,0,2.71,reach-.25,width-.48,.57,.14,.035)
	box(FIRE,-width*.5+.93,2.71,reach-.17,.064,.55,.053)
	label(code,-width*.5+.578,2.71,reach-.15,.291)
	label(title,.46,2.71,reach-.15,size,78)
	for side in [-1,1]:
		bulkhead(Vector3(side*(width*.5-.51),3.23,reach+.04),code in CLINIC)
	lamp(Vector3(0,2.53,reach*.53),6.26,4.7,code in CLINIC)
	restore()

func _communications() -> void:
	# A tapered antenna frame straddles the original equipment shaft.
	plant(-12,h+.41,-3.74,9,6.96,14)
	plant(7,h+.42,-4,15.8,2.91,9.4,SKIN)
	turn(Vector3(-11,15.03,-3),0)
	for i in 9:
		var radius := 2.61-i*.213
		var y := 3.16*i
		for j in 4:
			turn(Vector3.ZERO,j*90)
			var a := Vector3(-radius,y,radius)
			var b := Vector3(-radius+.213,y+3.16,radius-.213)
			m.tube(FIRE if i in [3,7] else ZINC,a,b,.179,.152)
			m.tube(DARK,a,Vector3(-b.x,b.y,b.z),.093)
			m.tube(DARK,Vector3(-a.x,a.y,a.z),b,.081)
			m.tube(ZINC,a,Vector3(-a.x,y,radius),.094)
			if i==6 or i==8:
				box("metal_white",0,y+.92,radius+.41,.58,2.64,.39,.12)
				box(DARK,0,y+.9,radius+.11,.26,.61,.52)
			restore()
		if i in [2,5,7]:
			box(DARK,0,y,0,2*radius+2,.25,2*radius+2)
			bulkhead(Vector3(0,y+.39,radius+.91))
			for j in 4:
				turn(Vector3.ZERO,j*90)
				rail(0,y+.13,radius+.94,2*radius+1.9,FIRE)
				restore()
	beacon(0,28.2,0,4.82)
	restore()
	for j in 4:
		var x := -17.7+j*.47
		line(m,DARK,[Vector3(x,4.6,12.38),Vector3(x,4.6,13.42),Vector3(x,12.17,13.42),Vector3(x,12.17,3)],.163)
	cap(-w-1.1,15.31,4.8,2.81,8.98)
	turn(Vector3(8,11.36,-3.93),-33)
	m.cyl(BASE,Vector3(0,1.12,0),1.38,2.36,16)
	for s in [-1,1]:
		m.tube(ZINC,Vector3(s*.94,2,0),Vector3(s*1.79,4,0),.31)
	m.cyl(DARK,Vector3(0,4,0),.66,4.3,16,Vector3.RIGHT)
	reflector(m,t,Vector3(0,5.12,0),5.8,55)
	restore()
	cap(5,8.85,d+1,23.32,2.79,SKIN,.69)
	rail(4,8.96,d+2.33,20,FIRE)
	turn(Vector3(-w-2.31,0,4.8),-90)
	for h0 in [3.4,7.58,11.72]:
		grille(0,h0,.09,7.43,2.47,11)
	box(FIRE,-3.67,7.6,.29,.29,14.72,.23)
	cap(0,8.93,.88,8.61,2.13)
	rail(0,9.03,1.86,8.48,FIRE)
	restore()
	for x in [-14,-8]:
		line(m,SKIN,[Vector3(x,6.1,-d),Vector3(x,6.1,-d-1.14),Vector3(x,13.18,-d-1.14),Vector3(x,13.18,-10)],.368)
		for j in 5:
			t.cyl(ZINC,Vector3(x,7+j*1.23,-d-1.14),.409,.136,12)
	beacon(15.1,h+.49,7.3,9.42)

static func reflector(body: MeshKit,detail: MeshKit,p: Vector3,r: float,angle: float) -> void:
	for kit in [body,detail]:
		kit.push_at(p,Vector3(angle,0,0))
	var spokes := 36
	for j in spokes:
		var a := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/spokes)
		var b := a.rotated(Vector3.UP,TAU/spokes)
		for ring in 5:
			var u := ring*.2
			var v := u+.2
			var low := Vector3.UP*r*u*u*.243
			var high := Vector3.UP*r*v*v*.243
			var edge := a*r*v+high
			var next := b*r*v+high
			var vertices := [a*r*u+low,edge,next]
			if ring>0:
				vertices.append(b*r*u+low)
			body.poly("metal_white" if j%6 else ZINC,vertices,Vector3.UP)
			body.poly(SKIN,vertices,Vector3.DOWN)
			if ring in [2,4]:
				body.tube(DARK,edge,next,.074)
			if ring==4:
				body.tube(ZINC,Vector3.DOWN*r*.166,edge,.081)
				if j%9==0:
					body.tube(DARK,a*r*.68+Vector3.UP*r*.112,Vector3.UP*r*.91,.079)
			var back := a*r*u+Vector3.UP*r*(u*.409-.166)
			if ring>0:
				detail.tube(ZINC,back,edge,.033,-1,6,false)
				detail.tube(DARK,back,b*r*u+Vector3.UP*r*(u*.409-.166),.039,-1,6,false)
	body.cyl(DARK,Vector3.DOWN*r*.1,r*.195,r*.2,20)
	body.cyl(ZINC,Vector3.UP*r*.89,r*.079,r*.212,16)
	body.cyl(FIRE,Vector3.UP*r*.951,r*.086,r*.045,16)
	for kit in [body,detail]:
		kit.pop()

func _observatory() -> void:
	var p := Vector3(3.32,h+.39,1.55)
	m.cyl(DARK,p+Vector3.UP*.71,2.89,1.52,24)
	m.sphere("metal_white",p+Vector3.UP*1.32,Vector3(2.71,2.72,2.71),2)
	m.cyl(FIRE,p+Vector3.UP*1.47,2.79,.24,24)
	beacon(-4,6.34,1,8.72)
	for y in [9.2,11.3]:
		m.cyl(ZINC,Vector3(-4,y,1),.11,3.14,10,Vector3.RIGHT)
		m.cyl("metal_white",Vector3(-2.6,y+.12,1),.241,.53,10)

func _computing() -> void:
	plant(-18.6,h+.45,-5.6,13.7,6.8,16.41,BASE)
	plant(-4.65,h+.45,-6.73,11.7,3.36,9.08)
	for x in [-23,-20,-17,-14]:
		line(m,"metal_grey",[Vector3(x,12,-16),Vector3(x,15.6,-16),Vector3(x,15.6,-11)],.61)
		flange(t,n,Vector3(x,14,-16),Vector3.UP,.62)
	for side: int in [-1,1]:
		turn(Vector3(0,0,d*side),0 if side>0 else 180)
		var center := 13.83*side
		cap(center,4.13,1.41,28.68,3.29,BASE,.71)
		cap(center,12.75,1.82,28.92,4.13,SKIN,.89)
		box("glass_blue",center,8.03,2.71,27.5,7.61,.061)
		for j in 13:
			box(DARK,center+(j-6)*2.28,8.04,2.77,.112,7.74,.216)
		for y in [6.93,8,10.92]:
			box(DARK,center,y,2.77,27.5,.15,.21)
		for j in 4:
			var x := (4+j*6.36)*side
			m.tube(DARK,Vector3(x,2.98,0),Vector3(x,3.81,2.72),.183)
			lamp(Vector3(x,6.76,1.36),4.73,3.46,true)
		truss(Vector3(-26*side,10.41,.8),Vector3(-1*side,10.41,.8),1.57,12)
		restore()
	for j in 2:
		turn(Vector3(w,0,0),90)
		ribbon(0,6.63+j*3.71,.87,31.7,2.77,1.8,true)
		cap(0,8.48+j*3.74,.69,32.6,1.92)
		restore()
	beacon(-21,19.2,-2,5.1)
	# A later enclosed machine floor over the wing facing the valley.
	box(BASE,12.41,14.33,4.48,23.83,4.29,12.67)
	ribbon(12.31,14.23,10.84,22.66,2.94,1.51,true)
	cap(12.41,16.7,4.47,25.16,14.53,SKIN,.66)
	turn(Vector3(24.32,0,4.48),90)
	ribbon(0,14.25,.05,12.21,2.98,1.51,true)
	restore()
	for j in 3:
		var x := 5.5+j*6.64
		plant(x,16.78,3.47,4.33,1.53,6.47)
		m.cyl(ZINC,Vector3(x,18.29,2.46),1.64,.67,18)
		m.cyl(DARK,Vector3(x,18.66,2.46),1.38,.082,18)
		for i in 7:
			t.box("metal_grey",Vector3(x,18.72,2.46),Vector3(2.73,.039,.045),0,Vector3(0,i*180./7,0))
		line(m,SKIN,[Vector3(x,17.41,.51),Vector3(x,17.41,-2.74),Vector3(x,12.31,-2.74)],.43)
	cap(-14,8.29,d+1.61,24.8,3.31,BASE,.73)
	for x in [-25,-19,-13,-7,-3]:
		m.tube(DARK,Vector3(x,4.12,d),Vector3(x,7.66,d+3.09),.21)
	rail(-14,8.37,d+3.12,24.74)
	box(FLUTE,-4,12.63,d+.74,4.57,7.83,1.83)
	box(FIRE,-5.83,12.6,d+1.69,.34,7.41,.14)
	label("C01",-3.74,13.73,d+1.72,1.24)
	line(m,DARK,[Vector3(-4,16,d),Vector3(-4,16,d-4),Vector3(-4,12,d-4)],.58)

func _helix() -> void:
	plant(-20,h+.41,-1,16,8.97,21,SKIN)
	turn(Vector3(-w-2.3,0,-4.71),-90)
	for j in 3:
		var x := -3.22+j*3.22
		box("metal_white",x,8.73,.11,2.93,16.97,.39)
		for y in [4.1,10.1]:
			grille(x,y,.38,2.37,4.78,16)
	box(SKIN,0,14.63,.34,10.76,2.84,.32)
	label("HELIX     /     02",0,14.67,.54,.86)
	restore()
	for x in [-26,-24,-22]:
		line(m,ZINC,[Vector3(x,14,-11),Vector3(x,14,-16),Vector3(x,8.34,-16)],.621)
		flange(t,n,Vector3(x,11.19,-16),Vector3.UP,.62)
	cap(-31,17.54,-4.71,3.1,11.57)
	for j in 4:
		var x := -25+j*3.18
		beacon(x,17,-8,1.3+j*.81)
		m.cyl("metal_white",Vector3(x,18,4),.796,3.18,16)
		m.cyl(DARK,Vector3(x,19.62,4),.94,.278,16)
	plant(13.2,h+.42,2,27,2.62,28.31,"metal_white")
	var p := Vector3(13.2,h+3.01,2)
	m.cyl(DARK,p,12.98,.88,48)
	# Offset alternate latitude rings to triangulate the glazed shell.
	for row in 7:
		for col in 28:
			var a := _node(p,row,col)
			var b := _node(p,row,col+1)
			var c := _node(p,row+1,col)
			var e := _node(p,row+1,col+1)
			m.tube(ZINC,a,b,.113,-1,8,false)
			m.tube(DARK,a,c,.11,-1,8,false)
			var start := b if row%2==0 else a
			var end := c if row%2==0 else e
			m.tube(ZINC,start,end,.086,-1,8,false)
			m.poly("glass_blue",[a,b,end],a-p)
			m.poly("glass_blue",[start,c,e],a-p)
			if row==0:
				t.cyl(COLD if powered else DARK,a+Vector3.UP*.22,.088,.51)
				if col%2==0 and powered:
					k.marker(a+(a-p).normalized()*.16+Vector3.UP*.49,Color(.46,.81,1,.74))
	m.cyl(SKIN,p+Vector3.UP*8.47,2.56,.52,28)
	m.cyl(ICE,p+Vector3.UP*8.8,2.6,.17,28)
	for x in [8,18]:
		lamp(Vector3(x,h+4.87,1),11.3,8.11,true)
	# Split research blocks leave the high transfer from C01 clear.
	for s: int in [-1,1]:
		turn(Vector3(0,0,d*s),0 if s>0 else 180)
		for u in [-19,19]:
			cap(u,4.46,1.31,21,2.92,"metal_white",.8)
			cap(u,8.97,1,21.4,2.69,"metal_white",.83)
			for x in range(-9,10,3):
				box("metal_white",u+x,6.33,.63,.18,4.17,1.47)
		box(FLUTE,0,6.34,.34,3.79,6.17,.87)
		box(FIRE,0,8.44,.79,3.88,.34,.079)
		label("HELIX",0,6.51,.8,1)
		label("C02    /    RESTRICTED",0,5.56,.8,.28)
		restore()

func _node(p: Vector3,row: int,col: int) -> Vector3:
	var angle := row*.198
	return p+Vector3(cos(angle)*12.67,8.47*sin(angle),0).rotated(Vector3.UP,TAU*(col+.5*(row%2))/28.0)

func _freight() -> void:
	var loading := code in ["G01","G03","G02","E02"]
	var saw := code in ["G01","C03","G05"]
	if saw:
		var count := 3 if code=="G01" else 2
		var length := (w*2-1)/count
		for i in count:
			var rise := 3.9 if code=="G01" else 2.61
			if code=="C03":
				rise = 5.67 if i==0 else 3.61
			var x := -w+.5+i*length
			var z := d-.74
			var high := h+.38+rise
			var mid := Vector3(x+length*.5,h+.38+rise*.5,0)
			var rot := Vector3(0,0,rad_to_deg(atan2(rise,length)))
			m.box(ICE,mid+Vector3.UP*.22,Vector3(Vector2(length,rise).length()+.58,.28,z*2+.81),0,rot)
			m.box(DARK,mid,Vector3(Vector2(length,rise).length()+.48,.26,z*2+.72),0,rot)
			for side in [-1,1]:
				var end := Vector3(x,h+.38,side*z)
				m.poly(FLUTE,[end,end+Vector3.RIGHT*length,Vector3(x+length,high,side*z)],Vector3.BACK*side)
			turn(Vector3(x+length,0,0),90)
			ribbon(0,mid.y,0,z*2,rise)
			restore()
	elif code=="G03":
		plant(-w*.5,h+.37,-2,w*.83,4.71,d)
		ribbon(-w*.5,h+2.29,d*.5-1.91,w*.81,2.46)
		rail(-w*.5,h+.51,d*.5-.83,w*.86,FIRE)
	for s in [-1,1]:
		turn(Vector3(0,0,s*d),0 if s>0 else 180)
		var distance := 4.88 if s>0 else 2.21
		var level := h-.45 if code not in ["C03","G03"] else 5.57
		cap(0,level,distance*.5,w*2+.78,distance,DARK,.38)
		truss(Vector3(-w,level-1.54,distance-.14),Vector3(w,level-1.54,distance-.14),1.11,ceili(w*.83))
		box(FIRE,0,level-.28,distance+.05,w*2,.217,.117)
		for j in floori(w/3.8):
			var x := -w+3.8+j*7.6
			m.tube(DARK,Vector3(x,level-.57,0),Vector3(x,level-.57,distance),.16)
			t.box(WARM if powered else DARK,Vector3(x,level-.71,distance*.54),Vector3(1.65,.066,.28))
		restore()
	if loading:
		# No windows on this end. Closed vehicle doors remain non-interactive.
		turn(Vector3(w,0,0),90)
		cap(0,4.92,1.83,d*2,4.1,FLUTE,.43)
		truss(Vector3(-d,4.38,3.66),Vector3(d,4.38,3.66),.57,12)
		var count := 5 if code=="G01" else 3
		for j in count:
			_dock((j-(count-1)*.5)*5.82,3.76,j+1)
		box(FIRE,0,5.41,.36,d*2,.52,.24)
		label("EIDOLON     /     "+code,0,5.47,.516,.49)
		restore()
	if code=="C03":
		_test_exhaust()
		truss(Vector3(-w+3,h+2,-d),Vector3(w-3,h+2,-d),2.61,12)
		for x in [-w+3,w-3]:
			box(FIRE,x,h+1.29,-d,.59,2.62,.72)
		beacon(w-3,h+4.74,-d)

func _test_exhaust() -> void:
	# The thermal test and ceramics bays share a collector above the west
	# perimeter beam. Branches pass through separate curbs on the long pitch.
	turn(Vector3(-16.21,h,-.21),0)
	box(BASE,0,3.69,0,5.69,7.25,9.16)
	plant(0,7.24,0,5.71,3.29,9.18)
	cap(0,7.23,0,8.1,11.68,DARK,.32)
	rail(0,7.37,5.67,7.91,FIRE)
	turn(Vector3(-3.94,0,0),-90)
	rail(0,7.37,0,11.38,FIRE)
	grille(0,8.86,-1.11,7.46,2.27)
	for x in [-4.08,0,4.08]:
		m.tube(DARK,Vector3(x,4.88,-1.24),Vector3(x,7.04,-.12),.14)
	restore()
	for side in [-1,1]:
		var pos := Vector3(-.58,10.54,side*2.31)
		m.cyl(DARK,pos,.99,.68,16)
		m.tube(ZINC,pos,pos+Vector3.UP*2.16,.81,1.16,22)
		m.cyl(FLUTE,pos+Vector3.UP*2.18,1.11,.061,22)
		t.cyl(DARK,pos+Vector3.UP*1.94,1.19,.19,22)
		var root := Vector3(7.81,4.16,side*2.76)
		box(DARK,root.x,3.56,root.z,2.17,1.56,2.17)
		var top := Vector3(root.x,8.91,root.z)
		line(m,SKIN,[root,top,Vector3(2.65,top.y,root.z)],.72)
		for offset in [4.71,5.28,7.77]:
			m.cyl(ZINC,Vector3(root.x,offset,root.z),.779,.112,16)
		flange(t,n,Vector3(4.31,top.y,root.z),Vector3.RIGHT,.72)
		t.box(FIRE,Vector3(7.82,6.53,root.z),Vector3(1.67,.24,1.61))
		m.tube(DARK,Vector3(2.71,5.47,root.z),Vector3(7.81,6.53,root.z),.169)
		bulkhead(Vector3(2*side,6.97,4.76))
	box(DARK,0,5.43,4.66,5.66,1.71,.23)
	label("C03",0,5.43,4.81,1.16)
	beacon(-2.06,10.59,-3.62,4.31)
	restore()

func _dock(x: float,rise: float,id: int) -> void:
	box("metal_grey",x,rise*.5,.421,3.77,rise,.17)
	for j in 13:
		t.box(ZINC,Vector3(x,(j+.5)*rise/13,.52),Vector3(3.73,.043,.06))
	for i in 3:
		box(DARK,x+(i-1)*1.11,2.35,.54,.97,.44,.058,.027)
		box(GLASS,x+(i-1)*1.11,2.35,.58,.87,.35,.03)
	t.box(WARM if powered else DARK,Vector3(x,4.28,1.47),Vector3(1.24,.084,.33))
	lamp(Vector3(x,3.73,1.47),5.21,3.2)
	bulkhead(Vector3(x,4.89,3.89))
	for j in 4:
		t.box("road_line",Vector3(x+2.46,-.103,1.19+j*1.31),Vector3(.121,.013,.87))
	for s in [-1,1]:
		var u: float = x+s*1.98
		box("rubber",u,rise*.5,.48,.33,rise,.73,.03)
		t.box(FIRE,Vector3(u,rise*.51,.86),Vector3(.076,rise*.74,.044))
		n.box("rubber",Vector3(u,.47,.87),Vector3(.33,.81,.18),.03)
		for j in 7:
			t.box("metal_grey",Vector3(u,1.01+j*.29,.87),Vector3(.32,.026,.042))
		for j in 5:
			n.box("road_line",Vector3(u,1.11+j*.34,.89),Vector3(.27,.047,.022),0,Vector3(0,0,30*s))
	box(DARK,x,rise,.41,4.35,.59,.9)
	box(FIRE,x,rise,.88,.93,.57,.09)
	label("0%d"%id,x,rise,.945,.47,72)

func _watch() -> void:
	var tower := code=="E01"
	var top := 18.12 if tower else h+.44
	var x := w-3.7 if tower else 0.0
	var width := 11.81 if tower else minf(w*1.84,16)
	var z := 6.0 if tower else d*.24
	if tower:
		box(CAST,x,12.45,z,7.54,8.87,9.17)
		for i in 4:
			box(DARK,x-2.98+i*1.77,12.51,z+4.64,.31,8.72,.47)
		plant(-w*.51,h+.41,-4.08,w*.71,4.8,11,BASE)
		beacon(-w*.54,h+5,-3.8,9.73)
		cap(-2,8.93,d+1.35,34.41,3.51,CAST,.85)
		box(FIRE,-2,8.44,d+3.12,34.52,.39,.12)
		turn(Vector3(w+2.38,0,z),90)
		for j in 4:
			var y := 2.71+j*3.83
			box(BASE,0,y,.083,8.96,1.73,.25)
			ribbon(0,y+.12,.279,7.42,.77,1.74,true)
			box(CAST,0,y+.7,.46,8.88,.31,1.09)
		box(FIRE,3.72,8.76,.41,.32,16.93,.33)
		restore()
		cap(-5,6.98,-d-1.06,29.44,2.34,CAST,.74)
		turn(Vector3(-5,0,-d-1.81),180)
		ribbon(0,5.91,0,28.1,1.82,2.39,true,true)
		for side in [-1,1]:
			box(BASE,side*14.13,5.57,-.88,.27,1.61,1.63)
		cap(0,4.91,-.54,29.3,2.34,BASE,.48)
		restore()
		rail(-4,h+.54,-d+.78,28.61)
		for gx in [-9,1,10]:
			m.tube(ZINC,Vector3(gx,h+.56,-7),Vector3(gx,h+1.92,-7),.119)
			box(DARK,gx,h+1.98,-7,1.93,.41,.83)
			box(WARM if powered else DARK,gx,h+2,-7.43,1.74,.31,.061)
	if code=="H05":
		plant(-w*.39,h+.44,-d*.46,w,2.23,d*.76)
		cap(0,h+.53,d+.91,w*2+1.81,2.87,BASE,.72)
		box("glass_blue",0,h-1.96,d+1.73,w*1.89,3.31,.053)
		for j in 9:
			box(DARK,(j-4)*w*.235,h-2.01,d+1.83,.12,3.31,.21)
		cap(0,h-3.39,d+1.09,w*2+.64,2.74)
		beacon(w*.83,h+.56,0,6.1)
		return
	if not tower and code!="E05":
		plant(-w*.51,h+.37,-1.4,w*.84,1.52,d*.92)
		beacon(w*.6,h+.32,d*.4,4.38)
		cap(0,h+.56,d+.94,2*w+.58,2.57,CAST,.44)
		return
	box(FLUTE,x,top+1,z,width-.37,3.37,9.51)
	cap(x,top,z,width+1.33,11.63,CAST,.87)
	cap(x,top+3.19,z,width+1.49,11.66,DARK,.69)
	for side: int in [-1,1]:
		turn(Vector3(x,0,z+side*4.81),0 if side>0 else 180)
		ribbon(0,top+1.66,0,width-.39,1.64,1.92,true)
		box(FIRE,0,top+.54,0,width,.317,.39)
		rail(0,top+.06,.84,width+.54,DARK)
		restore()
		turn(Vector3(x+side*(width*.5-.1),0,z),side*90)
		ribbon(0,top+1.66,0,9.58,1.64,1.8,true)
		restore()
	beacon(x-2.7,top+3.2,z,5.08)
	beacon(x+2.4,top+3.2,z-3.09,2.74)
	for end in [-1,1]:
		bulkhead(Vector3(x+end*(width*.5-.51),top+.68,z+5.43))

func _housing() -> void:
	var staff := code=="F01"
	var suites := code=="F02"
	var ridge := -d*.86 if suites else (d*.26 if code in ["F03","A02"] else 0.0)
	var rise := 3.09 if staff else (1.89 if suites else 2.24)
	var eaves := 3.26 if suites or staff else 1.72
	for s: int in [-1,1]:
		var edge := s*(d+eaves)
		var run := edge-ridge
		var span := Vector2(run,rise).length()+.09
		var rot := Vector3(rad_to_deg(atan(rise/run)),0,0)
		var mid := Vector3(0,h+rise*.5+.34,(ridge+edge)*.5)
		m.box("wood_dark",mid,Vector3(2*w+2.63,.42,span),0,rot)
		m.box(ICE,mid+Vector3.UP*.31,Vector3(2*w+2.74,.24,span+.13),0,rot)
		for j in ceili(w)+1:
			var x := w*(float(j)/ceili(w)*2-1)
			m.box("wood",mid+Vector3(x,-.27,0),Vector3(.137,.21,span-.17),0,rot)
		turn(Vector3(0,0,s*d),0 if s>0 else 180)
		if staff or suites:
			for level in [3.6,7.2]:
				var depth := 2.82 if suites else 1.93
				cap(0,level,.47*depth,2*w+.65,depth+.17,"wood_dark" if suites else BASE,.37)
				rail(0,level+.04,depth,2*w+.32,DARK)
				if staff and s>0 and level==3.6:
					windbreak(Vector3(6.7,level+1.1,depth),2.46,2.59,"pbr_fabric_blue")
				elif suites and s<0 and level==7.2:
					windbreak(Vector3(-11.4,level+1.1,depth),2.86,2.12,"pbr_fabric_grey")
				for j in ceili(w*.51):
					var x := w*(2*(j+.5)/ceili(w*.51)-1)
					box("wood_dark" if suites else SKIN,x,level+.47,depth,(w*2)/ceili(w*.51)-.31,.71,.109)
					for l in 5:
						t.box("wood" if suites else ZINC,Vector3(x,level+.22+l*.125,depth+.071),Vector3((w*2)/ceili(w*.51)-.34,.032,.081))
					if j%2==0:
						box("wood_dark" if suites else DARK,x,level+1.81,depth*.6,.16,3.49,depth*.81)
						if powered:
							t.box(WARM,Vector3(x+.44,level+3.22,.62),Vector3(.51,.078,.35))
		restore()
		var a := Vector3(w*s,h,d+eaves)
		var b := Vector3(w*s,h,ridge)
		var c := Vector3(w*s,h,-d-eaves)
		m.poly("wood_dark",[a,b+Vector3.UP*(rise+.36),c],Vector3.RIGHT*s)
		m.tube(ZINC,Vector3(w*s,h+.09,-d-eaves),a,.088)
	for x in ([-16,2,19] if staff else [w*.62]):
		plant(x,h,ridge,1.27,rise+1.94,2.47,BASE)
	if staff:
		turn(Vector3(w+2.09,0,.3),90)
		for y in [2,5.6,9.2,12.8]:
			ribbon(0,y,0,4.42,2.93,1.3)
		box(FIRE,-2.73,7.31,0,.58,14.62,.21)
		cap(0,14.79,-1.31,6.77,3.11)
		restore()
		for x in [-16,15]:
			turn(Vector3(x,0,d),0)
			for side in [-1,1]:
				box(BASE,side*1.82,7.47,1.15,.18,8,2.61)
			for y in [5.49,9.09]:
				ribbon(0,y,2.51,3.52,2.51,1.2,false,true)
				box(SKIN,0,y-1.73,2.43,3.59,1,.23)
			cap(0,11.52,1.33,3.98,2.92)
			restore()
	if suites:
		# The later apartments have a deep winter lounge on the valley end.
		turn(Vector3(w,0,0),90)
		box("wood_dark",0,7.21,1.42,16.91,7.61,3.41)
		for y in [3.6,7.2]:
			ribbon(0,y+1.93,3.19,16.32,2.92,2.67)
			cap(0,y+.41,2.12,17.96,4.81,"wood_dark",.57)
			rail(0,y+.54,4.36,17.63,"brass")
		cap(0,11.45,2.41,18.94,5.37,BASE,.86)
		for x in [-7,0,7]:
			m.tube("wood_dark",Vector3(x,.63,0),Vector3(x,3.78,3.21),.216)
		restore()
		cap(-3,11.54,d+2.41,24.57,5.22,BASE,.69)
		ribbon(-3,9.14,d+2.63,22.91,2.96,2.1,false,true)
		for x in [-12,-5,4]:
			lamp(Vector3(x,9.98,d+2.94),5.58,3.19)
		cap(0,3.38,d+2.31,9.68,4.62,"wood_dark",.47)
	if code=="F03":
		cap(0,4.31,d+2.49,28,5.2,"wood_dark",.36)
		truss(Vector3(-13.87,3.69,d+4.91),Vector3(13.87,3.69,d+4.91),.54,18)

func _engine() -> void:
	var exhaust := code=="H02"
	var count := 4 if exhaust else 3
	plant(-w*.32,h+.39,-d*.31,w*1.24,3.62,d,FLUTE)
	for j in count:
		var x := w*(float(j)/count*1.64-.65)
		var y := h+4.97+(j%2)*2.11
		if exhaust:
			y+=6
		var a := Vector3(x,h+.32,d*.55)
		m.tube("metal_grey",a,Vector3(x,y,a.z),.931,.658,18)
		for i in 5:
			m.cyl(FIRE if i%2 else DARK,Vector3(x,y-.34-i*.59,a.z),.799,.41,18)
		m.cyl(DARK,Vector3(x,y,a.z),.869,.14,18)
		line(m,FIRE,[a+Vector3.UP*1.81,Vector3(x,h+2.13,0),Vector3(x,h*.5,0)],.46)
		if exhaust:
			beacon(x,y,a.z,1.14)
	truss(Vector3(-w+1,h+1.52,d*.57),Vector3(w-2,h+1.52,d*.57),1.34,13)
	for s in [-1,1]:
		turn(Vector3(w*s,0,0),90*s)
		for j in 3:
			grille((j-1)*d*.57,h*.55,.53,d*.49,h*.63,14)
		restore()

func _hydro() -> void:
	# Transverse generator rooftop, three enclosed gates at the lake end.
	plant(0,h+.43,-4.51,49.3,6.18,14.62,BASE)
	for s in [-1,1]:
		turn(Vector3(0,0,s*d),0 if s>0 else 180)
		for x in BUTTRESSES:
			box(CAST,x,11.31,.87,1.12 if x< -22 else 1.58,8.36,2.16)
			box(DARK,x,12.07,2.05,.76,6.5,.16)
			box(FIRE,x,14.24,2.15,.76,.47,.15)
			bulkhead(Vector3(x,14.21,2.31))
		cap(0,15.71,1.02,53.72,3.09,BASE,.89)
		rail(0,15.86,2.45,52.83,FIRE)
		ribbon(0,16.29,2.57-d,48.22,2.62)
		truss(Vector3(-25,10.13,2.34),Vector3(25,10.13,2.34),1.59,23)
		restore()
	turn(Vector3(w,0,0),90)
	for x in [-9,0,9]:
		box(CAST,x,9.81,.42,7.58,10.21,1.12)
		box(FLUTE,x,9.26,1,5.71,8.41,.41)
		grille(x,10.74,1.24,4.91,4.17,13)
		box(FIRE,x,7.27,1.26,5.64,.67,.28)
		cap(x,15,1.09,7.55,3.13)
		label("H  /  0%d"%(2+int(x/9)),x,8.16,1.27,.62)
	restore()
	plant(-17,18.43,-5,11.35,4.42,8.7,CAST)
	beacon(-13,22.84,-6,6.23)

func _terminal() -> void:
	plant(6,h+.38,-3,12,4.86,11,CAST)
	# +Z of this frame follows the existing cable at x = -12.
	turn(Vector3(0,0,-5),-90)
	truss(Vector3(-8,13.64,15),Vector3(8,13.64,15),1.82,8)
	cap(0,18.49,8.38,17,17,SKIN,.63)
	for x in [-7.66,7.66]:
		box(DARK,x,14.18,8.43,.52,8.14,12.94)
		truss(Vector3(x,16,1),Vector3(x,16,16),1.78,9)
	for x in [-3,3]:
		m.cyl(DARK,Vector3(x,14.81,12.06),2.37,.49,28,Vector3.RIGHT)
		m.cyl(FIRE,Vector3(x,14.81,12.06),2.11,.54,28,Vector3.RIGHT)
		m.cyl("metal_grey",Vector3(x,14.81,12.06),.59,.89,16,Vector3.RIGHT)
		for j in 9:
			var delta := Vector3(0,0,1.92).rotated(Vector3.RIGHT,j*TAU/9)
			t.cyl(DARK,Vector3(x,14.81,12.06)+delta*.69,.461,.61,12,Vector3.RIGHT)
	m.cyl(ZINC,Vector3(0,14.81,12.06),.29,15.61,18,Vector3.RIGHT)
	restore()

func _clinic() -> void:
	plant(-w*.31,h+.36,-d*.22,w*.96,2.16,d*.92,"metal_white")
	for x in [w*.39,w*.64]:
		var p := Vector3(x,h+.41,-d*.42)
		m.cyl(ZINC,p+Vector3.UP*1.36,.68,2.8,14)
		m.cyl(DARK,p+Vector3.UP*2.8,.81,.37,14)
		line(m,"metal_grey",[p+Vector3.UP,Vector3(x,h+1.41,d*.41),Vector3(x,h,d*.41)],.32)
	cap(-w*.34,4.29,d+2.32,w*1.41,4.86,"metal_white",.63)
	for i in 2:
		box("medical_red",-w*.68,6.09,d+.34,1.83 if i else .56,.56 if i else 1.83,.12)
