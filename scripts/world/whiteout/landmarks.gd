extends "res://scripts/world/whiteout/fabrication.gd"
## Ridge administration and the old heat station. These sections are set
## against their actual deck, window, stair and district-main coordinates.

func build() -> void:
	if code=="A01":
		# Wide shear walls take the off-centre moment of the viewing gallery.
		footing(CAST,30.3,21.68,5.28,3.48,23.7)
		footing(CAST,-33.54,-4.4,2.4,10.6,20.46)
		for x in [-28,-11,8]:
			footing(BASE,x,d+1.79,1.05,3.59,7.64)
		for x in [-4.92,4.92]:
			footing(CAST,x,d+2.27,.7,4.54,4.82)
		if k.visual:
			_executive()
	else:
		footing(FLUTE,-34.15,9.1,2.72,11.4,25.8)
		footing(CAST,32.48,10,.49,5.4,18.8)
		for x in [-19.3,-5.9,5.9,20.7]:
			footing(DARK,x,d+.62,.46,1.24,12.64)
		_stairs()
		if k.visual:
			_exchange()

func _executive() -> void:
	# The original sills and breakable panes sit inside these returns.
	for side in [-1,1]:
		turn(Vector3(0,0,d*side),0 if side>0 else 180)
		for level in [0,4,8,12]:
			for s in [-1,1]:
				box(BASE if level==0 else SKIN,s*(w+1.34)*.5,level+.54,.069,w-1.34,1.02,.156)
			box(DARK,0,level+3.33,.14,w*2,.88,.33)
			for line_spec in k.host.decks[int(level/4)].walls:
				if line_spec[0]!=0 or line_spec[4]<.27 or signf(line_spec[1])!=side:
					continue
				for hole in line_spec[5]:
					if hole[2]!="glass":
						continue
					var x: float = hole[0]*side
					for s in [-1,1]:
						box(DARK,x+s*(hole[1]*.5+.18),level+1.97,.21,.29,2.1,.49)
					if level>=8 and powered and posmod(hash(Vector3(x,level,side)),5)<2:
						t.box(WARM,Vector3(x,level+2.681,-.21),Vector3(hole[1]-.13,.055,.082))
			if side<0 or level<8:
				cap(0,level+4.08,.43,65.49,1.27,CAST,.52)
		restore()
		turn(Vector3(w*side,0,0),side*90)
		for j in 7:
			var x := -16.1+j*5.4
			box(CAST,x,8.18,.22,.71,16.41,.69)
			if j<6 and (side>0 or j<2 or j>4):
				grille(x+2.7,5.92,.07,3.9,1.65)
				box(FLUTE,x+2.7,11.64,.037,4.67,6.76,.18)
		cap(0,16.69,.19,40.69,1.1,BASE,.87)
		if side>0:
			cap(4,9.36,1.69,26.41,3.83,CAST,.72)
			box(FLUTE,4,11.98,.89,25.48,5.32,2.06)
			ribbon(4,12.24,1.96,24.9,3.3)
			cap(4,15.33,1.63,26.41,3.8,CAST,.91)
			for j in 9:
				box(DARK,-8+j*3,11.9,2.57,.21,5.24,1.14)
		else:
			box(BASE,-4.4,11,2.86,9.12,13.83,.42)
			insignia(Vector3(-4.4,14.4,3.09),2.91)
			label("EIDOLON",-4.4,10.3,3.1,1.72)
			box(FIRE,-4.4,6.25,3.1,9.13,.48,.08)
			for x in [-13,9]:
				cap(x,12.62,1.22,7.44,3.54,CAST,.67)
				box(FLUTE,x,9.8,.71,6.59,4.54,1.46)
				ribbon(x,9.91,1.49,6.37,2.33)
		restore()
	# A projecting winter gallery returns around the south end.
	for floor_y in [8,12,16]:
		var reach := 6.56 if floor_y==8 else (4.79 if floor_y==12 else 6.98)
		cap(-13.6,floor_y+.26,d+reach*.5,43.16,reach,CAST if floor_y!=12 else DARK,1.06 if floor_y!=12 else .61)
		box(DARK,-13.6,floor_y-.67,d+reach+.03,43.25,.14,.127)
		cap(18.3,floor_y+.28,d+.91,22.52,2.21,SKIN,.68)
		if floor_y==16:
			continue
		for x in [-34.52,-28.1,-11.12,7.4]:
			box(CAST,x,floor_y+2,d+2.37,.86,3.83,4.89,.066)
		# Recessed outer aluminium screen. The original punched windows
		# open into the sheltered space, the outer skin looks over the valley.
		for x in [-33,-30.5,-26.5,-24,-21.5,-19,-16.5,-14,-9,-6.5,-4,-1.5,1,3.5,6]:
			box(DARK,x,floor_y+2,d+4.49,.114,3.53,.182)
		box("glass_blue",-13.6,floor_y+1.96,d+4.48,41.48,3.19,.041)
		box(DARK,-13.6,floor_y+2.96,d+4.56,41.48,.11,.14)
		if powered:
			for x in [-30,-23,-16,-6,1,5]:
				if (floor_y==8 and x in [-23,-6,1]) or (floor_y==12 and x in [-30,-16,5]):
					continue
				t.box(WARM,Vector3(x,floor_y+3.091,d+4.03),Vector3(2.93,.12,.132))
				lamp(Vector3(x,floor_y+2.73,d+2.28),4.96,2.51)
		rail(-13.61,floor_y+.32,d+reach-.18,42.78,DARK)
		if floor_y==8:
			windbreak(Vector3(-4.65,9.38,d+reach-.18),3.48,3.75,"pbr_fabric_green")
		turn(Vector3(-34.98,floor_y,d+2.39),-90)
		ribbon(0,2.02,0,4.64,3.3,1.23)
		restore()
		for j in 11:
			var x := -33+j*3.87
			t.box(ZINC,Vector3(x,floor_y+3.18,d+2.21),Vector3(.091,.18,4.53))
			if powered and (j+floor_y)%4==1:
				t.box(WARM,Vector3(x,floor_y+3.08,d+2.31),Vector3(.082,.044,2.36))
	# High mechanical core behind the lift, narrow datum of copper fins.
	box(CAST,30.3,19.83,17.4,5.28,7.74,5.15)
	cap(30.3,23.92,19.1,5.72,8.96)
	for j in 6:
		box(DARK,28.11+j*.89,12.5,23.44,.092,21.65,.21)
	box(FIRE,32.35,11.95,23.61,.67,22.79,.22)
	box(SKIN,30.22,14.31,23.69,4.41,7.81,.21)
	label("A01",30.22,13.78,23.82,2.07)
	insignia(Vector3(30.22,16.53,23.82),1.13)
	plant(22.47,16.12,8,11.6,5.2,14.6,CAST)
	plant(15,16.12,-7.41,21.42,2.91,8.23)
	# Roof service spine links the two mechanical cores across the flat roof.
	for z in [-7.9,-6.6]:
		line(m,ZINC,[Vector3(-18,17.97,z),Vector3(-15,17.97,z),Vector3(-15,17.02,z),Vector3(5,17.02,z)],.33)
		for x in [-13,-7,-1,3]:
			box(DARK,x,16.46,z,.27,.73,1.08)
			flange(t,n,Vector3(x,17.02,z),Vector3.RIGHT,.332)
	for x in [-12,-3,6]:
		box(SKIN,x,16.58,5.94,7.49,.94,8.51)
		cap(x,17.21,5.94,7.7,8.67,DARK,.23)
		ribbon(x,16.67,10.22,7.13,.51)
	for x in [-32.22,-22.13,-11.12,1.42,7.41]:
		bulkhead(Vector3(x,15.71,d+7.04))
		bulkhead(Vector3(x,7.81,d+6.67))
	for y in [4.98,19.93]:
		bulkhead(Vector3(30.25,y,23.71))
	plant(-24.45,16.12,-6.6,14.68,7.38,8.5)
	box(FLUTE,-27.92,16.11,-20.49,8.6,13.24,1.11)
	box(FLUTE,-27.92,19.24,-17.66,8.6,6.31,4.71)
	cap(-27.92,22.74,-18.16,8.97,6.13)
	for x in [-31,-28.3,-25.6]:
		box(FIRE,x,16.13,-21.13,.245,12.97,.13)
	turn(Vector3(3,0,-d),180)
	cap(0,9.62,1.89,34.28,4.31,BASE,.84)
	for end in [-1,1]:
		box(FLUTE,16.59*end,11.91,1.35,.28,4.6,2.65)
	ribbon(0,11.89,2.75,33.15,4.33,2.1,false,true)
	cap(0,14.88,1.94,34.26,4.35,BASE,.91)
	for x in [-15,-4.5,4.5,15]:
		box(CAST,x,9.46,1.18,.85,10,2.42)
	restore()
	cap(-33.54,20.7,-4.4,2.77,11.04)
	for x in [-31,-20,19,26]:
		beacon(x,21.2 if x>0 else 20.4,8 if x>0 else -5,3.12 if x==26 else 1.36)
	# Main arrival is in compression below the transfer slab.
	turn(Vector3(0,0,d),0)
	cap(0,4.94,3.77,12.5,7.65,BASE,.91)
	box(FLUTE,0,3.95,3.71,11.45,.19,7.47)
	for s in [-1,1]:
		for j in 6:
			t.box("wood_dark",Vector3(s*(2.6+j*.33),3.82,3.74),Vector3(.14,.19,7.52))
		box(DARK,s*1.37,1.51,.109,.39,3.18,.32)
		t.box(WARM,Vector3(s*1.47,3.83,4.18),Vector3(.114,.088,5.97))
		lamp(Vector3(s*2.7,3.24,3.6),7.3,4.8)
	box(DARK,0,3.33,.21,4.71,.84,.36)
	label("EXECUTIVE     /     A01",0,3.36,.411,.35)
	box(DARK,0,4.49,7.61,11.86,.79,.067)
	label("E I D O L O N",0,4.47,7.663,.68)
	restore()
	_boardroom()

func insignia(p: Vector3,r: float) -> void:
	# Folded enamel mark. Three open faces around a hollow centre.
	for j in 3:
		t.push_at(p,Vector3(0,0,j*120))
		for s in [-1,1]:
			var a := Vector3(0,.91,0)*r
			var b := Vector3(s*.63,.56,0)*r
			t.quad("metal_white",a,b,b+Vector3(-s*.15,-.085,0)*r,a-Vector3.UP*r*.18,Vector3.BACK)
			t.quad("metal_white",a-Vector3.UP*r*.46,Vector3(s*.39,.24,0)*r,Vector3(s*.19,.184,0)*r,a-Vector3.UP*r*.65,Vector3.BACK)
		t.pop()

func _boardroom() -> void:
	var room: MeshKit = k.interior
	for x in [-28.55,-14.45]:
		var p := Vector3(x,10.94,15.63)
		room.box("wood_dark",p,Vector3(5.54,.19,2.51),.065)
		for z in [-.99,.99]:
			room.box(WARM,p+Vector3(0,-.108,z),Vector3(5.1,.037,.085))
			for s in [-1,1]:
				room.tube(DARK,p+Vector3(s*2.35,0,z),p+Vector3(s*2.35,.81,z),.032)
		lamp(p-Vector3.UP*.3,6.94,3.12)
	for end: int in [-1,1]:
		var x := -21.32+end*10.75
		room.push_at(Vector3(x,9.84,15.53),Vector3(0,-90*end,0))
		for j in 31:
			room.box("wood_dark",Vector3((j-15)*.25,0,0),Vector3(.204,3.64,.111))
		room.box(DARK,Vector3.ZERO,Vector3(4.49,2.29,.18),.053)
		room.box(SKIN,Vector3(0,0,.098),Vector3(4.32,2.14,.03))
		for j in 11:
			room.box(ZINC,Vector3(0,-.85+.136*j,.12),Vector3(3.86,.011,.009))
		for j in 23:
			var bar := .7+.31*sin(j*.39)+j*.026
			room.box(FIRE if j>=18 else "metal_white",Vector3(-1.84+j*.167,-.85+bar*.5,.131),Vector3(.103,bar,.016))
		k.label_at("TRANSFER   /   STAFF    06.40",room.xform*Vector3(0,.787,.136),-end*PI*.5,.23,28)
		room.pop()
	for x in [-1.26,1.26]:
		for j in 10:
			room.box("wood_dark",Vector3(x,1.54,11.91+j*.78),Vector3(.129,3.08,.738))
		room.box("brass",Vector3(x,1.06,15.6),Vector3(.21,.054,8.28))
		room.box("brass",Vector3(x,2.95,15.61),Vector3(.17,.051,8.13))
	for x in [-29.8,-25.25,-20.64,-16.05,-11.58]:
		room.box("wood_dark",Vector3(x,11.39,19.49),Vector3(4.59,.75,.48),.026)
		for s in [-1,1]:
			room.box("fabric_grey",Vector3(x+s*1.98,9.63,19.46),Vector3(.39,3.02,.28),.034)
			for j in 5:
				room.box("fabric_blue",Vector3(x+s*1.98+.077*(j-2),9.63,19.31),Vector3(.056,3.02,.097),.015)
			room.box("brass",Vector3(x+s*1.98,9.21,19.31),Vector3(.404,.084,.148),.016)
	k.label_at("RECEPTION     ‹     /     SCREENING     ›",Vector3(0,2.81,12.06),0,.105,21)
	for side: int in [-1,1]:
		room.push_at(Vector3(side*1.17,1.91,15.41),Vector3(0,-90*side,0))
		room.box("brass",Vector3.ZERO,Vector3(3.31,1.62,.082),.021)
		room.box(DARK,Vector3.BACK*.054,Vector3(3.25,1.56,.047),.012)
		room.box(WARM if powered else DARK,Vector3(0,.72,.089),Vector3(3.11,.027,.034))
		var lines := ["A01     /     EIDOLON","03     EXECUTIVE","02     BOARDROOM","01     ADMINISTRATION","00     RECEPTION"] if side>0 else ["STAFF     /     TRANSFER","06.40     G04","07.05     G04","LAST TRANSFER","CHECK IN     /     RECEPTION"]
		for j in lines.size():
			var at := Vector3(0,.48-j*.255,.088)
			room.box("brass",at-Vector3.UP*.13,Vector3(2.77,.012,.016))
			k.label_at(lines[j],room.xform*at,-side*PI*.5,.158 if j==0 else .12,12)
		room.pop()
		for z in [13.01,17.71]:
			room.box(DARK,Vector3(1.173*side,1.96,z),Vector3(.102,1.79,.14))
			room.box(WARM if powered else SKIN,Vector3(1.105*side,1.94,z),Vector3(.073,1.68,.084))
	for x in [-1.01,1.01]:
		room.tube(DARK,Vector3(x,3,12.014),Vector3(x,3.76,12.014),.019)
	room.box(DARK,Vector3(0,2.81,12.014),Vector3(2.56,.44,.069))

func _stairs() -> void:
	# D01 north end. A real two-flight stair to the instrument gallery.
	var a := Vector3(33.63,0,-8.34)
	var b := Vector3(33.63,3.5,-2.17)
	var c := Vector3(35.63,7,-8.34)
	k.flight(a,b,1.86)
	k.flight(b+Vector3.RIGHT*2,c,1.86)
	for p: Vector3 in [Vector3(34.63,3.5,-1.27),Vector3(34.63,7,-9.22)]:
		k.box(m,DARK,p-Vector3.UP*.12,Vector3(4.26,.24,1.84))
		var edge := p+Vector3.BACK*(.85 if p.y<4 else -.85)
		k.guard(edge-Vector3.RIGHT*2.06,edge+Vector3.RIGHT*2.06)
		for s in [-1,1]:
			var post: Vector3 = p+Vector3.RIGHT*s*2.06
			footing(DARK,post.x,post.z,.2,.2,p.y)
			if s>0 or p.y<4:
				k.guard(post-Vector3.BACK*.85,post+Vector3.BACK*.85)
	k.box(m,DARK,Vector3(0,6.88,19.77),Vector3(68,.24,1.54))
	k.guard(Vector3(-33.96,7,20.5),Vector3(33.96,7,20.5))
	k.box(m,DARK,Vector3(33.25,6.88,5.35),Vector3(1.5,.24,27.3))
	k.guard(Vector3(33.96,7,-8.26),Vector3(33.96,7,19))
	k.guard(Vector3(-33.96,7,19),Vector3(-33.96,7,20.5))
	k.guard(Vector3(-33.96,7,19),Vector3(32.5,7,19))

func _exchange() -> void:
	for side in [-1,1]:
		turn(Vector3(0,0,d*side),0 if side>0 else 180)
		for y in [0,7]:
			for s in [-1,1]:
				box(BASE,s*17,y+.49,.077,31,.97,.17)
			box(FLUTE,0,y+4.88,.135,65,3.84,.31)
			for u in [-30,-21,-12,-3,6,15,24]:
				grille(u+2.4,y+5.12,.34,4.15,1.82)
		for x in [-32,-19.3,-5.9,5.9,20.7,32]:
			box(DARK,x,7.24,.339,.56,14.5,.78)
			box(ZINC,x,7.24,.748,.37,14.58,.071)
		cap(0,14.6,.29,65.84,1.38)
		if side<0:
			truss(Vector3(-32,4.16,.65),Vector3(32,4.16,.65),1.88,30)
		restore()
		turn(Vector3(w*side,0,0),side*90)
		for j in 6:
			var u := -14.3+j*5.72
			box(FLUTE,u,8,.08,5.41,11.56,.204)
			grille(u,10.38,.17,4.66,3.4,13)
			box(DARK,u-2.84,7.13,.15,.34,14.29,.47)
		cap(0,14.45,.3,35.61,1.19)
		restore()
	# High bay of forced-draft cells on a braced transfer frame.
	plant(-25.1,14.14,4.96,14.4,8.1,15.22,SKIN)
	cap(-33.8,26.07,9.1,3.93,11.92)
	turn(Vector3(-35.54,0,9.1),-90)
	ribbon(0,21.4,0,9.75,2.44)
	label("D01",0,15.2,.13,4.8)
	restore()
	plant(26.9,14.12,-5.15,10.8,4.65,19.96)
	box(DARK,0,15.1,3,42,2.04,15)
	for z in [-4.16,10.17]:
		truss(Vector3(-21,16.41,z),Vector3(21,16.41,z),2.1,16)
	for j in 4:
		var x := -14.8+j*9.84
		var y := 26.9-j*1.31
		box(FLUTE,x,(y+15)*.5,3,9.43,y-15,13.5,.16)
		grille(x,y-3.5,9.86,8.29,4.19,15)
		_fan(Vector3(x,y,3))
		if powered:
			_vent(Vector3(x,y+1.82,3),j)
		for s in [-1,1]:
			box(ZINC,x+s*4.56,(y+14)*.5,9.93,.24,y-14,.3)
	for x in [-30,-22,24,29]:
		beacon(x,22.1 if x<0 else 18.67,1,5.44 if x==-30 else 2.51)
	for i in 4:
		var x := -14.8+i*9.84
		var y := 26.9-i*1.31
		bulkhead(Vector3(x,y-.31,9.86))
		bulkhead(Vector3(x-3.86,18.2,10.39))
	turn(Vector3(0,0,d),0)
	# Insulated mains below the high walk. Two matching nozzles go through
	# the envelope on the same centres as the D02 supply and return.
	for j in 2:
		var y := 12.03+j*2.17
		var offset := 4.49+j*2.14
		var x := 16.2+j*2.38
		line(m,FIRE,[Vector3(-26-j*2.4,4.27,0),Vector3(-26-j*2.4,4.27,offset),Vector3(-26-j*2.4,y,offset),Vector3(x,y,offset),Vector3(x,4.48,offset),Vector3(x,4.48,0)],.88,20)
		for i in 10:
			var p := Vector3(-23.7+i*4.09,y,offset)
			flange(m,n,p,Vector3.RIGHT,.89,16)
			t.box(DARK,Vector3(p.x,y-1.14,offset*.5),Vector3(.31,.29,offset+.85))
			if j==1:
				t.tube(ZINC,Vector3(p.x,10.55,2.02),p+Vector3(0,-1.19,-.24),.114)
		for end_x in [-26-j*2.4,x]:
			flange(m,n,Vector3(end_x,7.77,offset),Vector3.UP,.88)
	truss(Vector3(-29,9.34,1.94),Vector3(28,9.34,1.94),1.33,28)
	# Cable ripped loose between the pipe brackets. One run has been cut
	# at the low point and fallen clear of the entrance canopy.
	for i in 3:
		var a := Vector3(5.9,10.61,3.13+i*.14)
		for j in range(1,29):
			var u := j/28.0
			var x := 5.9+7.21*u
			var y := 10.61+.28*u-(5.88-i*.53)*4*u*(1-u)
			if i==2:
				x = 5.9+1.26*sin(PI*u*.64)+.23*sin(7*u)
				y = 10.61-7.88*u
			var b := Vector3(x,y,3.13+i*.14+.34*sin(PI*u))
			t.tube("rubber",a,b,.048 if i==0 else .029,-1,6)
			a = b
	for x in [-19.3,-5.9,5.9,20.7]:
		m.tube(DARK,Vector3(x,9.36,1.4),Vector3(x,10.62,4.94),.166)
		box(DARK,x,10.66,2.79,.47,.34,5.54)
		bulkhead(Vector3(x,9.42,2.16))
		lamp(Vector3(x,8.96,2.39),6.84,4.69)
	cap(0,3.76,2.16,8.13,4.4)
	box(DARK,0,4.96,.68,11.27,1.68,.42)
	label("THERMAL EXCHANGE",0,5,.913,.77)
	box(FIRE,0,3.39,4.37,8.16,.41,.127)
	box(DARK,0,2.95,3.7,2.71,.77,.19)
	label("D01",0,2.94,3.81,.57)
	for s in [-1,1]:
		box(DARK,s*1.46,1.66,.12,.26,3.35,.28)
		t.box(WARM,Vector3(s*2.06,3.378,2.24),Vector3(.24,.105,3.24))
	lamp(Vector3(0,2.91,2.45),7.2,6.4)
	restore()
	_service_decks()

func _service_decks() -> void:
	# A screened intake on the uphill end and a bridge over the dry side.
	turn(Vector3(w,0,0),90)
	truss(Vector3(-17,13.61,2.3),Vector3(17,13.61,2.3),1.95,14)
	cap(0,13.55,1.69,34.71,3.78)
	for x in [-15,-7,1,9,16]:
		m.tube(DARK,Vector3(x,11.69,.12),Vector3(x,13.39,3.24),.19)
	for x in [-13.43,-11.82]:
		line(m,FIRE,[Vector3(x,3.81,0),Vector3(x,3.81,4.78),Vector3(x,17.8,4.78),Vector3(x,17.8,-4)],.62,16)
		for y in [6.11,9.65,13.25,16.31]:
			flange(m,n,Vector3(x,y,4.78),Vector3.UP,.63)
	for y in [4.8,9.35]:
		t.box(WARM,Vector3(3.38,y+.14,.41),Vector3(1.73,.17,.22))
		lamp(Vector3(3.38,y,1.67),7.5,5.9)
	restore()
	turn(Vector3(0,0,-d),180)
	for x in [-24,21]:
		box(FLUTE,x,14.37,1.32,9.3,9.07,3.12)
		grille(x,15.22,2.93,8.2,5.22,17)
		cap(x,19,1.48,9.83,3.34)
		rail(x,10.06,3.14,9.8,FIRE)
	for y in [4.5,10.8]:
		line(m,FIRE,[Vector3(-16,y,0),Vector3(-16,y,2.52),Vector3(16,y,2.52),Vector3(16,y,0)],.54,16)
		for j in 7:
			var p := Vector3(j*4.5-13.5,y,2.52)
			flange(m,n,p,Vector3.RIGHT,.54)
			box(DARK,p.x,y-.75,1.4,.27,.22,3.1)
	restore()
	for x in [-17,-5,7,19]:
		line(m,"metal_grey",[Vector3(x,14.08,-12),Vector3(x,17,-12),Vector3(x,17,-3)],.89,16)
		for z in [-11,-7]:
			flange(m,n,Vector3(x,17,z),Vector3.BACK,.91)
	m.box(DARK,Vector3(-6,23.68,10.78),Vector3(20.5,.26,2.22))
	for x in [-15,-10,-5,0,3]:
		m.tube(DARK,Vector3(x,21.99,9.7),Vector3(x,23.64,11.73),.117)
	for x in [-16.34,-15.58]:
		box(ZINC,x,19.14,12.03,.098,10.07,.109)
		for y in [15,18,21,23]:
			box(DARK,x,y,10.87,.13,.13,2.47)
	for i in 28:
		t.box(ZINC,Vector3(-15.96,14.48+.329*i,12),Vector3(.79,.044,.082))
	rail(-6,23.84,11.87,20.5,FIRE)
	for j in 4:
		var x := -14.8+j*9.84
		var top := 26.9-j*1.31
		cap(x,top-.23,3,9.61,13.81)
		turn(Vector3(x,0,-3.84),180)
		grille(0,top-3.13,0,8.61,4.43,14)
		restore()
		rail(x,top,9.5,9.32,FIRE)
		for s in [-1,1]:
			box(DARK,x+s*4.64,top-3.72,-3.91,.23,7.46,.39)
		beacon(x+3.9,top,8.57,1.1)

func _fan(p: Vector3) -> void:
	m.cyl(DARK,p,4.53,.46,36)
	m.tube(SKIN,p,p+Vector3.UP*1.6,4.21,3.78,36)
	m.cyl(FIRE,p+Vector3.UP*1.56,3.88,.54,36)
	m.cyl(DARK,p+Vector3.UP*1.83,3.62,.044,36)
	for j in 12:
		t.push_at(p+Vector3.UP*1.87,Vector3(0,j*30,0))
		t.box(ZINC,Vector3(1.99,0,0),Vector3(2.93,.12,.62),0,Vector3(19,0,0))
		t.pop()
	m.cyl("metal_grey",p+Vector3.UP*1.89,.86,.56,16)

func _vent(p: Vector3,index: int) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(13,16)
	var steam := ShaderMaterial.new()
	steam.shader = preload("res://shaders/whiteout_condensate.gdshader")
	steam.set_shader_parameter("vapour",Mats.texture("concrete_stained"))
	steam.set_shader_parameter("clock_offset",index*.371)
	quad.material = steam
	var plume := MeshInstance3D.new()
	plume.mesh = quad
	plume.position = p
	plume.visibility_range_end = 395
	plume.visibility_range_end_margin = 32
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plume.custom_aabb = AABB(Vector3(-12,0,-12),Vector3(33,17,28))
	k.host.add_child(plume)
