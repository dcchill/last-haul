extends "res://scripts/world/badlands/bend_building.gd"
## West JCC light transport line. Bowstring steel trusses are independent
## of the crane rails. An older block shop adjoins the east end wall.
const DUTY := preload("res://scripts/world/badlands/duty.gd")
const BLUE := "pbr_metal_painted_blue@weathered"
const ROOF := "pbr_steel_galvanised@aged"
const STRIPE := "pbr_metal_painted_white@damaged"

func _floor() -> void:
	panel(CONCRETE,Vector3(0,-.184,0),Vector3(36.66,.368,30.64),.016)
	panel(BLOCK,Vector3(0,-.18,-18.34),Vector3(24.55,.36,6.04),.014)
	for x in range(-15,17,5):
		m.box(IRON,Vector3(x,.001,0),Vector3(.014,.002,30.58))
	for z in [-10,-5,0,5,10]:
		m.box(IRON,Vector3(0,.001,z),Vector3(36.58,.002,.014))
	for s: float in SIDES:
		# Walkway leading from the egress door past the instrument shop.
		for q in [10.72,13.53]:
			m.box(STRIPE,Vector3(12.61*s,.004,-q),Vector3(10.85,.003,.105))
			m.box(STRIPE,Vector3(13.91*s,.004,q),Vector3(8.,.003,.105))
		for i in 4:
			m.box(OCHRE,Vector3(s*(9.04+i*2.1),.005,12.1),Vector3(.27,.004,2.78),0.,Vector3(0,22,0))
	for i in 3:
		var z := 15.31+.197*i
		m.box(IRON,Vector3(0,-.027,z),Vector3(36.52,.087,.06),.005)
		m.box(GALV,Vector3(0,.019,z),Vector3(36.52,.009,.027),.003)

func _wall(row: Array) -> void:
	var x_axis: bool = row[0]=="x"
	var at: float = row[1]
	var lo: float = row[2]
	var hi: float = row[3]
	var t: float = row[4]
	var y0: float = row[5]
	var y1: float = row[6]
	var w := hi-lo
	var mid := (hi+lo)*.5
	var side := signf(at)
	m.push_at(Vector3(mid,0,at) if x_axis else Vector3(at,0,mid),Vector3(0,0 if x_axis else side*90.,0))
	var h := y1-y0
	var annex := is_equal_approx(y1,3.54) or (not x_axis and absf(at)<15.) or at < -16.
	var outward := side if x_axis else 1.
	var outside := (at==-15 and absf(mid)>12.) or at!=-15.
	var key := BLOCK if annex else WHITE
	panel(key,Vector3(0,(y1+y0)*.5,0),Vector3(w,h,t))
	if y0<1.22:
		var base := minf(y1,1.22)-y0
		for s: float in SIDES:
			m.box(CONCRETE if annex else GREEN,Vector3(0,y0+base*.5,s*(t*.5+.009)),Vector3(w,base,.02))
			m.box(GALV,Vector3(0,y0+base-.016,s*(t*.5+.029)),Vector3(w,.036,.057),.004)
	if not annex and y1>1.22:
		var bottom := maxf(y0,1.22)
		var height := y1-bottom
		var pitch := w/ceilf(w/.38)
		for j in ceili(w/.38):
			var x := (j+.5)*pitch-w*.5
			m.box(key,Vector3(x,bottom+height*.5,outward*(t*.5+.022)),Vector3(.052,height,.048),.005)
		if y1>9.:
			m.box(BLUE,Vector3(0,9.64,outward*(t*.5+.067)),Vector3(w,1.61,.05))
			m.box(STRIPE,Vector3(0,8.76,outward*(t*.5+.069)),Vector3(w,.094,.042))
			m.box(IRON,Vector3(0,10.33,-outward*(t*.5+.063)),Vector3(w,.22,.12))
	elif annex and outside:
		for i in range(1,ceili(w/3.)):
			var x := w*i/ceili(w/3.)-w*.5
			m.box(IRON,Vector3(x,y0+h*.5,outward*t*.5),Vector3(.018,h,.012))
	m.pop()

func _opening(wall: Array,gap: Array) -> void:
	var along: bool = wall[0]=="x"
	var at: float = wall[1]
	var face := signf(at)
	var p := Vector3(gap[0],gap[2],at) if along else Vector3(at,gap[2],gap[0])
	var w: float = gap[1]
	var h: float = gap[3]-gap[2]
	var kind: String = gap[4]
	var t: float = wall[4]
	m.push_at(p,Vector3(0,(180. if face<0 else 0.) if along else face*90.,0))
	if kind=="slider":
		_slider()
	elif gap[2]>0:
		if kind!="counter":
			glazing(w,h,t,ceili(w/.99),2,IRON)
		else:
			# Two fixed lights flank a lifted centre sash.
			for s: float in SIDES:
				m.push_at(Vector3(s*1.16,0,0))
				glazing(1.08,h,t,1,2,IRON)
				m.pop()
			m.push_at(Vector3(0,.67,.052))
			glazing(1.24,h-.67,t,1,1,IRON)
			m.pop()
			m.box(GALV,Vector3(0,-.029,-.006),Vector3(w+.12,.058,.391),.008)
			stencil(Vector3(0,h+.26,-.218),"PARTS   /   RETURN",.2,"26342e",180)
	else:
		jamb(w,h,t,GREY)
		if w>2.:
			m.box(GALV,Vector3(0,h+.188,.285),Vector3(w+.39,.418,.462),.03)
			for i in 3:
				m.box(GREY,Vector3(0,h+.006+i*.061,.069),Vector3(w-.1,.052,.035),.007)
			for side: float in SIDES:
				m.box(OCHRE,Vector3(side*(w*.5+.113),.52,.199),Vector3(.174,1.04,.146),.015)
		elif kind!="stores":
			# Door leaf pinned open against the inner or outer wall.
			var outside := kind in ["escape","entry","dispatch"]
			var offset := .22 if outside else -.22
			var door := w-.12
			var hinge := 1. if kind=="escape" else -1.
			if kind=="crew":
				hinge = -1.
			var x := hinge*(door+.051)
			panel(BLUE,Vector3(x,h*.5,offset),Vector3(door,h-.1,.078),.008)
			m.box(GALV,Vector3(x,.162,offset+signf(offset)*.041),Vector3(door-.066,.23,.006),.002)
			m.box(IRON,Vector3(x,1.56,offset+signf(offset)*.045),Vector3(.36,.51,.019),.004)
			for s: float in SIDES:
				m.box(GALV,Vector3(x,.991,offset+s*.071),Vector3(door*.74,.053,.062),.01)
			for y in [.26,1.03,1.94]:
				m.cyl(GALV,Vector3(hinge*(w*.5-.042),y,offset*.86),.022,.124,10)
			if outside:
				m.box(GREY,Vector3(0,h+.38,.534),Vector3(2.14,.108,1.14),.013)
				m.box(WHITE,Vector3(0,h+.141,.173),Vector3(1.54,.235,.057))
				stencil(Vector3(0,h+.132,.206),"STAFF   /   18" if kind!="dispatch" else "RELEASE",.131,"1d323b")
				for side: float in SIDES:
					m.tube(GALV,Vector3(side*.86,h+.83,.134),Vector3(side*.86,h+.42,.985),.022)
	m.pop()

func _slider() -> void:
	# Three telescoping leaves per side. Each runs on its own rail.
	m.box(IRON,Vector3(0,8.54,.46),Vector3(36.48,.32,1.16),.017)
	m.box(GALV,Vector3(0,8.74,.52),Vector3(36.61,.119,1.32),.01)
	for s: float in SIDES:
		for i in 3:
			var x := s*(15.19+.31*i)
			var z := .305+.197*i
			solid(Vector3(x,4.231,z),Vector3(4.37,8.32,.161))
			m.push_at(Vector3(x,0,z))
			m.box(GREY,Vector3(0,2.15,0),Vector3(4.34,4.22,.094))
			m.box(WHITE,Vector3(0,7.33,0),Vector3(4.34,2.06,.094))
			m.push_at(Vector3(0,4.26,0))
			glazing(4.28,2.04,.075,4,3,IRON)
			m.pop()
			for j in 13:
				m.box(GREY,Vector3((j-6)*.33,2.21,.059),Vector3(.056,4.05,.033),.003)
			for e: float in SIDES:
				m.box(IRON,Vector3(2.15*e,4.21,0),Vector3(.095,8.34,.169))
				m.box(IRON,Vector3(0,5.28+e*1.047,0),Vector3(4.33,.088,.173))
			m.box(OCHRE,Vector3(-2.04*s,1.68,.074),Vector3(.13,3.25,.035))
			m.box(IRON,Vector3(0,.142,0),Vector3(4.31,.206,.17))
			m.pop()
		stencil(Vector3(s*15.78,7.295,.78),"18",1.32,"1c2832")
		m.cyl(OCHRE,Vector3(s*13.31,.586,1.151),.119,1.16,20)
		solid(Vector3(s*13.31,.586,1.151),Vector3(.24,1.16,.24))
		for y in [.86,1.04]:
			m.cyl(SEAL,Vector3(s*13.31,y,1.151),.122,.073,20)
	stencil(Vector3(0,9.55,.231),"WEST   JCC       /       AIRCRAFT   REPAIR",.79)

func _arch(x: float) -> float:
	return 15.7-5.12*pow(x/18.4,2.)

func _roof() -> void:
	# Continuous bowed skin with a rolled edge, separate underside, and
	# a solid steel end wall at each gable. Each chord bears on a post.
	for i in 48:
		var x := -18.4+36.8*i/48.
		var next := -18.4+36.8*(i+1)/48.
		var a := Vector3(x,_arch(x),-15.65)
		var b := Vector3(next,_arch(next),-15.65)
		var d := Vector3.BACK*31.3
		var t := Vector3.DOWN*.146
		m.quad(ROOF,a,b,b+d,a+d,Vector3.UP)
		m.quad(WHITE,a+t,b+t,b+d+t,a+d+t,Vector3.DOWN)
		m.tube(GALV,a,a+d,.028,.028,6)
		var chord := b-a
		solid((a+b+d+t)*.5,Vector3(chord.length(),.146,31.3),Vector3(0,0,rad_to_deg(atan2(chord.y,chord.x))))
		for s: float in SIDES:
			var p := Vector3(a.x,a.y,s*15.65)
			var q := Vector3(b.x,b.y,s*15.65)
			var axis := Vector3.BACK*s
			m.quad(IRON,p,q,q+2*t,p+2*t,axis)
			m.tube(WHITE,p,q,.058)
			if absf((x+next)*.5)<18.05:
				for facing: float in SIDES:
					var left := Vector3(x,10.433,s*(15.+.127*facing))
					var right := Vector3(next,10.433,left.z)
					m.quad(WHITE,left,right,Vector3(next,q.y,left.z),Vector3(x,p.y,left.z),axis*facing)
				var h := (a.y+b.y)*.5-10.433
				solid(Vector3((x+next)*.5,10.433+h*.5,s*15),Vector3(next-x,h,.25))
				m.box(GALV,Vector3(x,10.43+(a.y-10.43)*.5,s*15.169),Vector3(.051,a.y-10.43,.09))
	# Angle chords carry intermediate purlins at each panel point.
	for z in [-14.6,-10.,-5.,0.,5.,10.,14.6]:
		m.box(IRON,Vector3(0,10.12,z),Vector3(35.5,.22,.24))
		m.box(GREY,Vector3(0,9.991,z),Vector3(35.62,.053,.33))
		for j in 20:
			var x := -17.52+35.04*j/20.
			var u := x+35.04/20.
			var a := Vector3(x,_arch(x)-.35,z)
			var b := Vector3(u,_arch(u)-.35,z)
			var foot := Vector3(x,10.12,z)
			m.tube(IRON,a,b,.129,.129,8)
			m.tube(GREY,a,foot,.059)
			m.tube(IRON,foot if x<0 else a,b if x<0 else Vector3(u,10.12,z),.071)
			m.box(GREY,foot,Vector3(.291,.359,.279),.023)
			if z==0.:
				m.box(IRON,a+Vector3.UP*.122,Vector3(.112,.187,30.52))
	# Low insulated roof on the earlier masonry shops.
	panel(WHITE,Vector3(0,3.618,-18.32),Vector3(24.91,.194,6.64))
	m.box(GREY,Vector3(0,3.731,-18.32),Vector3(25.11,.092,6.71))
	for x in range(-12,13):
		m.box(GALV,Vector3(x,3.795,-18.32),Vector3(.045,.046,6.72))
	for s: float in SIDES:
		m.box(GREY,Vector3(18.32*s,10.43,0),Vector3(.41,.31,31.46),.045)
		for z in [-14.52,0.,14.52]:
			m.cyl(GALV,Vector3(18.28*s,5.32,z),.115,10.13,14)
			for y in [.95,4.7,8.96]:
				m.cyl(IRON,Vector3(18.28*s,y,z),.132,.064,14)
			m.tube(GALV,Vector3(18.28*s,.27,z),Vector3(18.569*s,.116,z),.117)
	for post: Array in layout.columns:
		var x: float = post[0]
		var z: float = post[1]
		solid(Vector3(x,5.08,z),Vector3(post[2],10.16,post[3]))
		m.box(GREY,Vector3(x,5.09,z),Vector3(.51,10.18,.067))
		for s: float in SIDES:
			m.box(IRON,Vector3(x+.248*s,5.12,z),Vector3(.058,10.24,.39))
		m.box(GALV,Vector3(x,.064,z),Vector3(.67,.126,.56),.009)
		for s: float in SIDES:
			for e: float in SIDES:
				m.cyl(IRON,Vector3(x+.188*s,.151,z+.211*e),.036,.078,6)
		m.box(GREY,Vector3(x,6.51,z),Vector3(1.375,.092,.37))
		m.tube(IRON,Vector3(x,5.25,z),Vector3(x-signf(x)*.884,6.475,z),.114)

func _plant() -> void:
	# A return plenum on the addition, insulated lines, edge flashings,
	# and an overhead hose main feeding the service positions.
	for x in [-7.19,4.79]:
		var at := Vector3(x,4.39,-18.15)
		m.box(IRON,at-Vector3.UP*.51,Vector3(3.28,.23,1.95),.021)
		m.box(GREY,at,Vector3(3.13,1.12,1.84),.048)
		for i in 13:
			m.box(IRON,at+Vector3(0,(i-6)*.067,-.926),Vector3(2.82,.038,.084),.005)
		for s: float in SIDES:
			var p := at+Vector3(.758*s,.57,0)
			m.cyl(IRON,p,.66,.041,36)
			for j in range(-7,8):
				m.box(GALV,p+Vector3(j*.081,.032,0),Vector3(.025,.027,2*sqrt(.4225-pow(.081*j,2.))))
		m.box(GALV,at+Vector3(0,-.13,1.98),Vector3(1.23,.68,2.16),.028)
	for s: float in SIDES:
		for j in 2:
			var x := s*(17.08-.17*j)
			var y := 4.86+.18*j
			m.tube(RED if j==0 else GALV,Vector3(x,y,-14.85),Vector3(x,y,14.85),.071-j*.019)
			for z in [-12.,-8.,-4.,0.,4.,8.,12.]:
				m.cyl(IRON,Vector3(x,y,z),.096,.082,12,Vector3.BACK)
				m.box(GREY,Vector3(x+s*.36,y-.1,z),Vector3(.74,.045,.11))
	# Stand-off protection and a ribbed hood above the parts delivery.
	for x in [5.69,9.71]:
		m.cyl(OCHRE,Vector3(x,.565,-21.92),.114,1.146,18)
		solid(Vector3(x,.565,-21.92),Vector3(.23,1.146,.23))
		m.cyl(IRON,Vector3(x,.82,-21.92),.115,.148,18)
		m.tube(IRON,Vector3(x,2.44,-21.12),Vector3(x,3.37,-22.74),.056)
	m.box(ROOF,Vector3(7.7,3.442,-22.2),Vector3(4.76,.153,2.42),.023)
	m.box(BLUE,Vector3(7.7,3.428,-23.43),Vector3(4.79,.253,.076))
	stencil(Vector3(7.7,3.429,-23.477),"RECEIVING    +    18",.175,"f1e4c6",180)

func _release(duty) -> void:
	# The airlift board is still live. Dispatch kept the failed turbine tag
	# clipped to the inspection copy while the spare was in the shop.
	m.push_at(Vector3(3.84,1.84,-17.46),Vector3(0,-90,0))
	duty._chart(Vector3.ZERO,"WEST   /   AIRLIFT")
	m.pop()
	m.box(GREY,Vector3(.34,1.064,-20.78),Vector3(2.41,.115,.21),.009)
	m.box("pbr_wood_dark@aged",Vector3(-.732,1.76,-20.856),Vector3(1.29,1.1,.044),.007)
	for i in 4:
		var p := Vector3(-1.006+(i%2)*.46,1.99-.462*floorf(i*.5),-20.824)
		m.box(duty.PAPER,p,Vector3(.296,.394,.012),.001)
		m.cyl(RED,p+Vector3(0,.176,.008),.014,.017,12,Vector3.BACK)
		for j in 7:
			m.box(duty.INK,p+Vector3(0,.084-.03*j,.006),Vector3(.233,.007,.002))
		stencil(p+Vector3(0,.129,.008),["DEFER","RETURN","PARTS","CHECK"][i],.031,"4e3531")
	# Power and signal drops below the window sill follow the wall.
	for i in 2:
		m.tube(GALV,Vector3(1.16,.34+i*.062,-15.177),Vector3(3.892,.34+i*.062,-15.177),.014)
	m.box(WHITE,Vector3(1.44,.38,-15.193),Vector3(.26,.17,.094),.006)
	m.tube(SEAL,Vector3(1.44,.38,-15.23),Vector3(1.44,.158,-15.71),.009)
	m.tube(SEAL,Vector3(1.44,.158,-15.71),Vector3(1.44,.68,-15.92),.009)
	for i in 4:
		var p := Vector3(2.56+i*.108,1.508,-20.508)
		m.box(GREEN if i!=2 else RED,p,Vector3(.096,.36,.254),.005)
		m.box(duty.PAPER,p+Vector3(0,.071,.129),Vector3(.065,.12,.003))
		m.cyl(IRON,p+Vector3(0,-.091,.13),.018,.006,14,Vector3.BACK)

func _engine_work(duty) -> void:
	# External oil lines, split casing clamps, sump, stand saddles and
	# lockout tags belong to the removed engines, clear of the fan.
	for unit: Array in layout.duty:
		if unit[0]!="engine_stand":
			continue
		m.push_at(Vector3(unit[1],1.351,unit[2]),Vector3(0,unit[3],0))
		for s: float in SIDES:
			for z in [-.87,.87]:
				m.tube(IRON,Vector3(.52*s,0,z),Vector3(.762*s,0,z),.086)
				m.cyl(OCHRE,Vector3(.726*s,0,z),.125,.096,14,Vector3.RIGHT)
				m.cyl(GALV,Vector3(.783*s,0,z),.058,.035,6,Vector3.RIGHT)
			m.box(GALV,Vector3(.693*s,.09,.14),Vector3(.125,.086,1.73),.009)
			for j in 13:
				m.cyl(IRON,Vector3(.718*s,.148,-.626+.122*j),.024,.027,6)
		for i in 5:
			var prev := Vector3.ZERO
			for j in 31:
				var z := -1.16+j*.071
				var angle := i*.14+.39+.22*sin(j*.24)+(PI if unit[3]==180 else 0.)
				var r := .723+.043*z+.052*cos(j*.27)
				if z<-.71:
					r -= .229*(-z-.71)
				var p := Vector3(r*cos(angle),r*sin(angle),z)
				if j:
					m.tube(GALV if i%2==0 else SEAL,prev,p,.018)
				if j in [4,17,28]:
					m.cyl(IRON,p,.026,.067,8,Vector3.BACK)
				prev = p
		m.box(GREY,Vector3(0,-.681,-.04),Vector3(.456,.273,.721),.045)
		m.box(RED,Vector3(.658,-.794,1.498),Vector3(.221,.16,.014),.003)
		stencil(Vector3(.658,-.794,1.51),"HOLD",.049)
		m.pop()
	fitting("tool_box",Transform3D(Basis(Vector3.UP,-.454),Vector3(-13.53,.012,-1.11)),false)
	duty._form(Vector3(-12.43,.444,-1.24),-5,RED)

func _extract() -> void:
	for s: float in SIDES:
		# Recessed exhaust screens over the former shop roof.
		for i in 2:
			var at := Vector3(s*(7.01+4.49*i),6.61,-15.22)
			m.box(GREY,at,Vector3(3.94,2.11,.17),.011)
			m.box(IRON,at-Vector3.BACK*.082,Vector3(3.77,1.94,.03))
			for j in 14:
				m.box(GALV,at+Vector3(0,.85-.13*j,-.14),Vector3(3.76,.054,.209),0.,Vector3(-29,0,0))
			for x in [-1.26,0.,1.26]:
				m.box(GREY,at+Vector3(x,0,-.242),Vector3(.044,1.94,.056))
		m.push_at(Vector3(s*18,0,12.36),Vector3(0,s*90.,0))
		# Surface-mounted isolator with folded housing and guarded switch.
		m.box(GALV,Vector3(.945,1.44,.217),Vector3(.396,.561,.141),.016)
		m.box(GREEN,Vector3(.945,1.44,.294),Vector3(.367,.525,.021),.007)
		m.box(IRON,Vector3(.945,1.454,.321),Vector3(.114,.275,.041),.008)
		m.cyl(RED,Vector3(.945,1.491,.362),.029,.122,14,Vector3.RIGHT)
		m.box(WHITE,Vector3(.945,1.275,.312),Vector3(.202,.044,.009),.002)
		stencil(Vector3(.945,1.275,.32),"18   /   CUT",.023,"342b28")
		for j in 2:
			var x := .856+.168*j
			m.cyl(GALV,Vector3(x,2.935,.208),.022,2.43,12)
			for y in [1.81,2.13,3.77]:
				m.cyl(IRON,Vector3(x,y,.208),.029,.053,12)
		m.box(GREY,Vector3(.939,4.21,.201),Vector3(.464,.213,.145),.015)
		m.tube(GALV,Vector3(.939,4.21,.213),Vector3(.939,4.21,.084),.056)
		m.pop()
	m.box(BLUE,Vector3(0,6.74,-15.218),Vector3(7.33,2.75,.155),.019)
	stencil(Vector3(0,6.748,-15.301),"WEST   /   18",.786,"fcf3da",180)

func _issue_counter(unit: Array) -> void:
	m.push_at(Vector3(unit[1],0,unit[2]),Vector3(0,unit[3],0))
	solid(Vector3(0,.492,0),Vector3(unit[4],.984,unit[5]))
	m.box(IRON,Vector3(0,.056,0),Vector3(2.77,.112,.604),.008)
	m.box(GREEN,Vector3(0,.509,0),Vector3(2.86,.836,.652),.014)
	m.box(GALV,Vector3(0,.951,0),Vector3(2.94,.066,.73),.009)
	for s: float in SIDES:
		for j in 4:
			var p := Vector3(s*.985,.826-j*.205,.331)
			m.box(GREY,p,Vector3(.844,.193,.035),.005)
			m.box(IRON,p+Vector3(0,.043,.021),Vector3(.713,.062,.012),.002)
			m.box(GALV,p+Vector3(0,.059,.039),Vector3(.723,.028,.054),.003)
			m.box(WHITE,p+Vector3(-.23,-.038,.021),Vector3(.185,.044,.008))
			stencil(p+Vector3(-.23,-.038,.029),"B  /  %02d" % (j+(4 if s>0 else 0)),.024,"34474a")
	for j in 3:
		var at := Vector3(-1.17+.094*j,1.054,.139)
		m.cyl(IRON,at,.038,.129,18)
		m.cyl(GALV,at+Vector3.UP*.064,.041,.014,20)
	m.pop()

func _shop() -> void:
	for unit: Array in layout.furniture:
		if unit[0]=="issue_counter":
			_issue_counter(unit)
		else:
			fitting(unit[0],Transform3D(Basis(Vector3.UP,deg_to_rad(unit[3])),Vector3(unit[1],0,unit[2])))
	var duty := DUTY.new()
	var setup := layout.duplicate()
	setup.fittings = layout.furniture
	duty.place(self,m,kit,[],["B018","Hangar",0,0,0,35.84,30.46],setup)
	duty._form(Vector3(6.56,.984,-15.645),162,RED)
	duty._loose("portable_radio",Vector3(5.999,.984,-15.422),183)
	_release(duty)
	_engine_work(duty)
	_extract()
	# The crew release ledger looks down the tow lane through wire glass.
	for x in [-8.1,.4,7.8]:
		m.box(IRON,Vector3(x,3.489,-17.83),Vector3(2.71,.092,.39))
		m.box("light_office",Vector3(x,3.419,-17.83),Vector3(2.54,.058,.313))
		light(Vector3(x,3.13,-17.83),1.68,6.2)
	stencil(Vector3(-8.6,3.22,-14.805),"ENGINE   /   SHOP",.29,"272e2b")
	stencil(Vector3(-2.39,2.63,-14.804),"RELEASE",.19,"272e2b")
	stencil(Vector3(0,8.67,-14.829),"18    /    TOW CLEAR",.7,"23323f")
	for q in [[-15.1,"REPAIR"],[15.1,"STORES"]]:
		stencil(Vector3(q[0],3.74,-14.809),q[1],.26,"23323f")

func build(plan: Dictionary) -> void:
	begin(plan)
	footprint = Rect2(-18.3,-21.3,36.6,36.6)
	_floor()
	for part: Array in layout.parts:
		_wall(part)
	for wall: Array in layout.walls:
		for gap: Array in wall[6]:
			_opening(wall,gap)
	_roof()
	_plant()
	_shop()
	close_shell({BLUE:"36485a",WHITE:"e6dcc2",GREEN:"7e7b62",GREY:"99a3a7",ROOF:"796650"})
