extends RefCounted
## Equipment mounted on surveyed faces and existing work surfaces. These
## are fixed task components, never a second search or an extra loot roll.
const Fabrication := preload("res://scripts/world/whiteout/fabrication.gd")
const PAPER := "pbr_paper_offwhite"
const DARK := "pbr_steel_dark@aged"
const RUBBER := "pbr_rubber"
const INOX := "pbr_stainless_brushed@aged"
const COLD := "pbr_metal_painted_blue@aged"
const RED := "pbr_metal_painted_red@damaged"
const BONE := "pbr_metal_painted_white@aged"
const OAK := "pbr_wood_oak"
const GREEN := "pbr_metal_painted_green@aged"
var m: MeshKit
var ink
var powered: bool

func _init(outfit) -> void:
	m = outfit.m
	ink = outfit.ink
	powered = outfit.powered

# Rolled bezel, sealed diaphragm, stamped graduation marks and a raised hand.
func _dial(p: Vector3,r: float, angle: float, clock := false) -> void:
	m.cyl(DARK,p,r,.063,24,Vector3.BACK)
	m.cyl(INOX,p+Vector3.BACK*.032,r*.947,.019,24,Vector3.BACK)
	m.cyl(PAPER,p+Vector3.BACK*.044,r*.854,.009,24,Vector3.BACK)
	var count := 12 if clock else 9
	for j in count:
		var a := 360.*j/count if clock else 138.-34.*j
		m.push_at(p,Vector3(0,0,a))
		m.box(RED if not clock and j>6 else DARK,Vector3(0,r*.708,.052),Vector3(r*.056,r*.146,.006))
		m.pop()
	m.push_at(p,Vector3(0,0,angle))
	m.box(DARK,Vector3(0,r*.236,.059),Vector3(r*.043,r*.734,.011))
	m.pop()
	if clock:
		m.push_at(p,Vector3(0,0,-203.))
		m.box(DARK,Vector3(0,r*.188,.063),Vector3(r*.068,r*.566,.011))
		m.pop()
	m.cyl(RED,p+Vector3.BACK*.063,.074*r,.014,12,Vector3.BACK)

func _tag(p: Vector3, cell: int) -> void:
	m.box(DARK,p,Vector3(.268,.364,.024),.005)
	m.box(PAPER,p+Vector3.BACK*.016,Vector3(.235,.324,.011))
	ink.sheet(m.xform,p+Vector3.BACK*.024,Vector2(.229,.318),cell)
	m.box(INOX,p+Vector3(0,.157,.029),Vector3(.118,.041,.016),.004)

func _pipe_pair(half: float,y: float,z: float) -> void:
	for j in 2:
		var at := Vector3(0,y+.169*j,z)
		m.cyl(INOX if j==0 else COLD,at,.059,2*half,16,Vector3.RIGHT)
		for side: int in [-1,1]:
			var collar := at+Vector3.RIGHT*side*(half-.17)
			m.cyl(DARK,collar,.082,.066,12,Vector3.RIGHT)
			m.box(DARK,collar-Vector3.BACK*(z*.5),Vector3(.059,.086,z+.123))
			m.cyl(BONE,collar-Vector3.RIGHT*side*.23,.062,.179,12,Vector3.RIGHT)

# Only attach to a surveyed continuous wall. The relay panel and trace
# pipework mount above the worktops, away from the clean transfer route.
func header(width: float,height: float,role: String, serial: int) -> void:
	var heat := minf(height-.62,3.074)
	var low := heat-.612
	var span := minf(width*.48,3.47)
	_pipe_pair(span,heat,.217)
	for side: int in [-1,1]:
		var p := Vector3((span-.564)*side,heat,.217)
		Fabrication.line(m,INOX,[p,p-Vector3.UP*.467,p-Vector3.UP*.467-Vector3.BACK*.335],.039,12)
		m.cyl(COLD,p-Vector3.UP*.251,.064,.124,12)
		m.cyl(DARK,p-Vector3.UP*.251+Vector3.BACK*.072,.029,.158,10,Vector3.BACK)
		m.box(RED if side>0 else COLD,p-Vector3.UP*.251+Vector3.BACK*.152,Vector3(.087,.027,.055),.009)
		m.box(RED if side>0 else COLD,p+Vector3(-side*.115,-.251,.146),Vector3(.223,.026,.019),.007)
	if role=="cold":
		# Paired evaporator trays. The fan grille and distributor heads
		# face the aisle. The trays share a sloping condensate return.
		var mid := Vector3(0,low,.201)
		m.box(BONE,mid,Vector3(3.16,.884,.553),.035)
		m.box(DARK,mid+Vector3(0,-.432,.048),Vector3(3.26,.106,.594),.018)
		m.box(INOX,mid+Vector3(0,-.459,.077),Vector3(3.289,.101,.581),.013,Vector3(0,0,.7))
		for j in 3:
			var p := mid+Vector3((j-1)*.926,.014,.306)
			m.cyl(COLD,p,.384,.069,32,Vector3.BACK)
			m.cyl(RUBBER,p+Vector3.BACK*.039,.349,.026,32,Vector3.BACK)
			m.cyl(INOX,p+Vector3.BACK*.091,.077,.106,16,Vector3.BACK)
			for blade in 6:
				m.push_at(p+Vector3.BACK*.058,Vector3(0,0,60*blade))
				m.quad(DARK,Vector3(-.025,.054,0),Vector3(.013,.044,0),Vector3(.173,.245,.026),Vector3(.028,.31,.041),Vector3.BACK)
				m.pop()
			for slat in range(-6,7):
				var dx := .051*slat
				var span_y := sqrt(.34*.34-dx*dx)
				m.cyl(INOX,p+Vector3(dx,0,.107),.007,span_y*2,6)
		var drain := mid+Vector3(-1.474,-.479,.085)
		Fabrication.line(m,INOX,[drain,drain-Vector3.UP*.308,drain+Vector3(0,-.308,-.419)],.047,14)
	else:
		var frame := Vector3(0,low,.083)
		m.box(DARK,frame,Vector3(2.438,.73,.353),.024)
		m.box(BONE if role=="lab" else COLD,frame+Vector3.BACK*.182,Vector3(2.404,.692,.036),.013)
		for j in 3:
			var p := frame+Vector3(.021+.405*j,.073,.227)
			_dial(p,.153,23.+71.*sin(serial*1.19+j*1.85))
			m.box(DARK,p-Vector3.UP*.242,Vector3(.204,.068,.042),.007)
			for i in 3:
				m.cyl(GREEN if i==0 else DARK,p+Vector3(.049*(i-1),-.243,.027),.018,.026,10,Vector3.BACK)
		_tag(frame+Vector3(-.931,.076,.211),6)
		_tag(frame+Vector3(-.603,.049,.211),8)
		m.box(RED,frame+Vector3(-.758,-.213,.211),Vector3(.609,.071,.038))
		for x: float in [-.84,.84]:
			m.cyl(INOX,frame+Vector3(x,.421,.13),.047,.237,12)
		m.box(DARK,frame+Vector3(0,-.372,.127),Vector3(2.591,.054,.417),.008)
		m.box("light_cool" if powered else BONE,frame+Vector3(0,-.404,.24),Vector3(2.383,.034,.096))

func _clock(offset: float) -> void:
	var top := Vector3(0,offset,.049)
	m.box(DARK,top-Vector3.BACK*.074,Vector3(.073,.169,.134),.011)
	_dial(top,.196,121.,true)

# The building's original evidence anchors, lockers and weather leads
# preclude large freestanding props. Use the wall outside those reserves.
func station(role: String,width: float,depth: float,height: float,serial: int,title: String) -> void:
	var half := width*.5
	var z := depth*.5
	var cloth := role in ["twin","bedroom"]
	if cloth and title!="Guest suite":
		var length := minf(width*.29,2.01)
		# Reading heads on a folded steel valance above each bunk. Keep
		# clear of the breakable panes and the curtain runners.
		for side: int in [-1,1]:
			var p := Vector3(side*length*.57,height-.655,-z+.586)
			var lead := p+Vector3.UP*.387
			m.box(DARK,lead,Vector3(.141,.041,.108),.01)
			m.cyl(DARK,p+Vector3.UP*.193,.013,.401,8)
			m.tube(GREEN if serial%2 else INOX,p+Vector3.UP*.094,p-Vector3.UP*.113,.059,.183,24)
			m.cyl(INOX,p-Vector3.UP*.116,.187,.023,24)
			m.cyl("light_warm" if powered else BONE,p-Vector3.UP*.129,.168,.018,24)
			m.cyl(GREEN,p+Vector3.UP*.109,.036,.061,18)
	elif role=="conference" and width>=6.:
		# Put the acoustic rafts directly over the two meeting zones.
		var count := 2 if width>14 else 1
		for idx in count:
			var x := (idx-.5*(count-1))*width*.35
			var center := Vector3(x,height-.72,-.18)
			var length := minf(4.72,depth*.69)
			for s: int in [-1,1]:
				var p := center+Vector3.RIGHT*s*.916
				m.box(DARK,p,Vector3(.087,.154,length))
				m.box("light_warm" if powered else INOX,p-Vector3.UP*.079,Vector3(.058,.027,length-.076))
				for t: int in [-1,1]:
					m.cyl(INOX,p+Vector3(.0,.241,length*.43*t),.016,.47,8)
			for j in 15:
				m.box(OAK,center+Vector3(0,.021,(j-7)*length/15),Vector3(1.818,.079,.104))
	elif role in ["ward","triage","clinic"] and width>5.:
		for side: int in [-1,1]:
			var x := side*(half-1.04)
			# Parked injector lines retract above the bed foot.
			var p := Vector3(x,2.53,-z*.28)
			m.cyl(INOX,p+Vector3.UP*(height-2.78)*.5,.046,height-2.78,14)
			m.box(BONE,p,Vector3(.441,.351,.196),.021)
			m.box(COLD,p+Vector3(0,.04,.102),Vector3(.304,.112,.051),.011)
			for j in 3:
				var plug := p+Vector3((j-1)*.098,-.077,.122)
				m.cyl(INOX,plug,.037,.044,12,Vector3.BACK)
				m.cyl(GREEN if j==0 else RED,plug+Vector3.BACK*.026,.022,.021,12,Vector3.BACK)

func return_wall(role: String,side: int) -> void:
	if role in ["twin","bedroom"] and side<0:
		_clock(.729)
	elif role in ["canteen","wash","lounge","conference","office","watch"] and side>0:
		_clock(.916)
	elif role in ["lab","clinic","decon","cold","triage","theatre"] and side<0:
		_clock(.91)
	elif role in ["store","truck","freight","tool","maintenance","thermal","power","fabrication","cooling"] and side<0:
		var origin := Vector3(0,.909,.088)
		m.box("paint_orange",origin,Vector3(1.936,.392,.256),.016)
		m.box(DARK,origin+Vector3.BACK*.132,Vector3(1.811,.284,.052))
		for j in 5:
			m.box(INOX,origin+Vector3(0,.054*(j-2),.173),Vector3(1.718,.023,.069),0,Vector3(-17,0,0))
		for s: int in [-1,1]:
			m.box(DARK,origin+Vector3(.841*s,0,-.103),Vector3(.059,.459,.305))

func task(kind: String,xf: Transform3D,index: int) -> void:
	m.push(xf)
	if kind=="index":
		# Exposed tray labels and the records clerk's date stamp.
		for j in 3:
			var p := Vector3(-.305,.026+j*.106,.13)
			m.box(PAPER,p,Vector3(.084,.026,.004))
			for i in 5:
				m.box(DARK,p+Vector3((i-2)*.013,0,.003),Vector3(.007,.013,.001))
			var top := Vector3(-.288,.084+j*.106,-.041)
			var face := m.xform*Transform3D(Basis(Vector3.RIGHT,-PI*.5),top)
			ink.sheet(face,Vector3.ZERO,Vector2(.329,.24),4+(index+j)%8)
		var p := Vector3(.096,0,-.16)
		m.box(RUBBER,p+Vector3.UP*.009,Vector3(.134,.019,.079),.004)
		m.box(GREEN,p+Vector3.UP*.03,Vector3(.152,.028,.087),.005)
		m.tube(OAK,p+Vector3.UP*.039,p+Vector3.UP*.086,.034,.022,16)
		m.sphere(OAK,p+Vector3.UP*.102,Vector3(.041,.034,.041),2)
		_mug(Vector3(.498,0,-.148))
	elif kind=="writing":
		_mug(Vector3(.55,0,-.116))
	elif kind=="handover":
		_portable(Vector3(-.276,0,-.213))
	elif kind=="meter":
		var p := Vector3(.383,0,-.135)
		for i in 2:
			var a := p+Vector3.RIGHT*.056*i
			m.tube(RED if i else DARK,a+Vector3(-.027,.012,-.079),a+Vector3(.017,.012,.062),.011,-1.,8)
			m.tube(INOX,a+Vector3(.017,.012,.062),a+Vector3(.028,.012,.097),.004,.001,8)
	m.pop()

func _mug(p: Vector3) -> void:
	m.tube(BONE,p,p+Vector3.UP*.111,.042,.048,22)
	m.cyl(DARK,p+Vector3.UP*.112,.043,.003,22)
	m.cyl(OAK,p+Vector3.UP*.114,.037,.002,22)
	var last := p+Vector3(.039,.018,0)
	for j in 8:
		var theta := PI*(j+1)/8
		var next := p+Vector3(.039+.038*sin(theta),.018+.073*(1.-cos(theta))*.5,0)
		m.tube(BONE,last,next,.008,-1.,8)
		last = next

func _portable(p: Vector3) -> void:
	# A shortwave set playing on a wire antenna, controls facing the aisle.
	p.y += .097
	m.box(GREEN,p,Vector3(.326,.194,.129),.013)
	m.box(DARK,p+Vector3.BACK*.067,Vector3(.302,.143,.017),.005)
	for i in 10:
		m.box(INOX,p+Vector3(-.129+.016*i,.0,.081),Vector3(.007,.122,.011))
	for j in 2:
		m.cyl(INOX,p+Vector3(.072+j*.046,-.028,.089),.017,.032,16,Vector3.BACK)
	m.box(PAPER,p+Vector3(.091,.034,.077),Vector3(.091,.032,.008))
	for i in 8:
		m.box(RED if i==4 else DARK,p+Vector3(.054+i*.011,.039,.083),Vector3(.003,.018,.004))
	m.tube(INOX,p+Vector3(-.124,.088,-.031),p+Vector3(-.21,.307,-.031),.004,.002,8)

# Specific rooms have different work at hand, even on the same shell.
func duty(code: String, title: String) -> void:
	match code+"/"+title:
		"E04/Identity","E05/Dispatch":
			_issue(code=="E04")
		"F07/Drying":
			# The convector sits at right, so the wet rack hangs to its left.
			var bar := Vector3(-.033,2.06,.244)
			m.box(OAK,bar-Vector3.BACK*.153,Vector3(1.837,.218,.156),.012)
			m.cyl(INOX,bar,.032,1.811,14,Vector3.RIGHT)
			for j in 7:
				var hook := bar+Vector3.RIGHT*(j-3)*.254
				m.tube(DARK,hook-Vector3.BACK*.15,hook+Vector3(0,-.08,.047),.023,-1.,10)
				m.cyl(INOX,hook+Vector3(0,-.083,.047),.024,.082,12)
				if j in [2,4]:
					_scarf(hook+Vector3(0,-.044,.053),j)
		"B03/Weather watch","B03/Calibration":
			m.push_at(Vector3(-1.381,1.932,.114))
			m.box(GREEN,Vector3.ZERO,Vector3(1.421,.814,.267),.029)
			for j in 3:
				_dial(Vector3(.429*(j-1),.068,.158),.183,21.+sin(j*3.714)*71.)
				m.cyl(DARK,Vector3(.429*(j-1),-.217,.166),.047,.087,16,Vector3.BACK)
			m.pop()
		"B1-02/Bunks":
			# Night watches get their own reading lights, a linen shelf
			# and a dated handover at the shared head of the two beds.
			var shelf := Vector3(0,2.578,.219)
			m.box(GREEN,shelf,Vector3(3.875,.076,.467),.009)
			for s: int in [-1,1]:
				var arm := shelf+Vector3(1.496*s,0,0)
				m.tube(DARK,arm+Vector3(0,0,.147),arm+Vector3(0,-.41,-.197),.042,-1.,9)
				var lum := arm+Vector3(-.576*s,-.111,.014)
				m.box(DARK,lum,Vector3(.896,.15,.303),.026)
				m.box("light_warm" if powered else BONE,lum-Vector3.UP*.066,Vector3(.813,.066,.227),.023)
				_tag(Vector3(.191*s,1.651,.047),7+s)
				for j in (3 if s<0 else 1):
					m.box("pbr_fabric_tan",arm+Vector3(-.811*s,.124+.171*j,.033),Vector3(1.016,.182,.393),.058,Vector3(0,j*3.2,0))
		"B2-02/Emergency ward":
			for s: int in [-1,1]:
				var strip := Vector3(1.831*s,1.6,.12)
				m.box(BONE,strip,Vector3(2.112,.39,.243),.017)
				m.box(COLD,strip+Vector3(0,-.144,.119),Vector3(2.012,.047,.047))
				for j in 6:
					var tap := strip+Vector3(.426-.155*j,.033,.13)
					m.cyl(DARK,tap,.061,.072,18,Vector3.BACK)
					m.cyl(RED if j>3 else GREEN,tap+Vector3.BACK*.031,.049,.084,16,Vector3.BACK)
					m.cyl(INOX,tap+Vector3.BACK*.072,.026,.044,10,Vector3.BACK)
				_tag(strip+Vector3(.831*s,.0,.136),4 if s<0 else 9)
				for i in 2:
					var lead := strip+Vector3((i-.5)*.182,0,-.041)
					m.cyl(INOX,lead+Vector3.UP*1.666,.046,3.281,12)
					m.cyl(COLD,lead+Vector3.UP*.58,.053,.146,12)
		"B2-08/Abandoned laboratory":
			# A sleeve was pulled off the header and zipped shut. The
			# abandoned bay remains clear through the middle.
			var line := Vector3(2.4,3.812,.26)
			m.cyl(COLD,line,.169,4.711,20,Vector3.RIGHT)
			for x: float in [-2.28,0.,2.29]:
				m.cyl(INOX,line+Vector3.RIGHT*x,.215,.113,16,Vector3.RIGHT)
				m.box(DARK,line+Vector3(x,0,-.132),Vector3(.157,.398,.355))
			for j in 4:
				var p := line+Vector3((-1.732+.041*j),-.071,.014*j)
				for k in range(1,17):
					var u := k/16.
					var q := line+Vector3(-1.732+.041*j+2.833*u,-.19-sin(PI*u)*(1.45+.139*j),.014*j+.118*sin(PI*u))
					m.tube(RED if j==0 else RUBBER,p,q,.025,-1.,8)
					p = q
		"B2-09/Restricted vault":
			var bank := Vector3(-2.466,1.823,.167)
			m.box(DARK,bank,Vector3(2.126,1.465,.363),.037)
			for j in 4:
				var card := bank+Vector3((j-1.5)*.512,0,.189)
				m.box(GREEN,card,Vector3(.489,1.403,.058),.007)
				_tag(card+Vector3(0,.364,.031),j+5)
				for i in 4:
					var lock := card+Vector3(0,.025-i*.162,.067)
					m.cyl(INOX,lock,.056,.067,16,Vector3.BACK)
					m.box(DARK,lock+Vector3.BACK*.034,Vector3(.013,.074,.017),.003)
					m.cyl(RED if j!=1 else GREEN,lock+Vector3(-.137,0,-.019),.03,.044,12,Vector3.BACK)

func _scarf(top: Vector3,id: int) -> void:
	var mat := "pbr_fabric_tan" if id==2 else "pbr_fabric_green"
	var a := top
	var b := top
	for k in range(1,13):
		var u := k/12.
		var x := (.062+.024*cos(11.381*u))*u
		var z := .054*sin(u*6.82+id)
		var c := top+Vector3(-x,-u*(.84+.119*id),z+.027)
		var d := top+Vector3(x,-u*(.789+.119*id),z+.067)
		if k>1:
			m.quad(mat,a,c,d,b,Vector3.BACK)
		else:
			m.tube(mat,top,c,.046,-1.,9)
			m.tube(mat,top,d,.046,-1.,9)
		a = c
		b = d

func _issue(tags: bool) -> void:
	# Sealed specimen tags and the unclaimed radio key are checked
	# against the forms already posted above the crossbar.
	var p := Vector3(0,1.192,.118)
	m.box(OAK if not tags else BONE,p,Vector3(1.621,.326,.193),.014)
	for j in 7:
		var at := p+Vector3((j-3)*.207,.054,.112)
		m.cyl(INOX,at,.019,.11,12,Vector3.BACK)
		m.cyl(DARK,at+Vector3.BACK*.049,.027,.037,12,Vector3.BACK)
		if j in [2,5]:
			continue
		var card := at+Vector3(0,-.109,.024)
		m.box(GREEN if not tags else RED,card,Vector3(.093,.17,.022),.008,Vector3(0,0,j*4-9))
		m.box(PAPER,card+Vector3(0,.016,.012),Vector3(.067,.086,.006))
		for k in 6:
			m.box(DARK,card+Vector3(.008*(k-2.5),.019,.017),Vector3(.003,.046,.002))
		if not tags:
			m.cyl(INOX,card-Vector3.UP*.103,.013,.076,8)
			m.box(INOX,card+Vector3(.016,-.134,0),Vector3(.041,.019,.021))
	if not tags:
		_tag(Vector3(-.283,1.763,.071),6)
		_tag(Vector3(.018,1.763,.071),4)
