extends "res://scripts/world/badlands/bend_building.gd"
## A lime-washed bale house. The owner repairs heavy canvas by the south
## window. A customer can visit the shop without passing through the house.
const OAK := "pbr_wood_dark@aged"
const PINE := "pbr_planks_bare@weathered"
const CLAY := "pbr_tile_red@dirty"
const BLUE := "pbr_planks_blue@weathered"
const PAINT := "pbr_drywall_cream@aged"
const PAPER := "pbr_paper_offwhite@aged"
const BRASS := "pbr_steel_brass@aged"

func _rooms() -> void:
	for pad in [[0.,-.5,12.59,7.59],[-3.5,5.294,5.59,3.999]]:
		var at := Vector3(pad[0],-.334,pad[1])
		panel(CONCRETE,at,Vector3(pad[2],.631,pad[3]),.014)
		panel(CLAY,Vector3(pad[0],-.017,pad[1]),Vector3(pad[2]-.032,.034,pad[3]-.002))
		panel(PINE,Vector3(pad[0],3.,pad[1]),Vector3(pad[2]+.048,.22,pad[3]))
	for part: Array in layout.parts:
		masonry(part,VENEER,PAINT,CONCRETE,OAK)
	for wall: Array in layout.walls:
		for gap: Array in wall[6]:
			at_opening(wall,gap)
			var w: float = gap[1]
			var h: float = gap[3]-gap[2]
			var t: float = wall[4]
			if gap[2]:
				glazing(w,h,t,ceili(w/1.144),0,BLUE)
				m.box(OAK,Vector3(0,-.028,0),Vector3(w+.084,.054,t+.202),.006)
				m.box(PINE,Vector3(0,h+.106,.267),Vector3(w+.366,.202,.099),.007)
			else:
				jamb(w,h,t,BLUE)
				var outside: bool = gap[4] in ["court","shop","yard"]
				pinned(w,h,t,-1. if gap[4] in ["court","shop","bath","bed"] else 1.,1. if outside else -1.,BLUE if outside else PINE,outside)
			m.pop()
	for i in 14:
		var x := -5.76+i*.886
		m.box(OAK,Vector3(x,2.791,-.5),Vector3(.127,.206,7.46),.006)
	for i in 5:
		m.box(OAK,Vector3(-3.5,2.793,3.55+i*.847),Vector3(5.267,.203,.118),.005)
	furniture()

func _roof() -> void:
	# The broad north pitch feeds the tank. A separately flashed shed
	# over the later workshop drains across the customer side.
	for row in [[0.,-.53,13.351,8.216,-5.,0.],[-3.73,5.344,4.819,6.203,4.,90.]]:
		m.push_at(Vector3(row[0],3.581 if row[5]==0. else 3.347,row[1]),Vector3(0,row[5],0))
		var w: float = row[2]
		var d: float = row[3]
		var a: float = row[4]
		var slope := Vector3(a,0,0)
		m.box(GREY,Vector3.ZERO,Vector3(w,.117,d),.007,slope)
		solid(Vector3.ZERO,Vector3(w,.117,d),slope)
		m.push_at(Vector3.ZERO,slope)
		var n := ceili(w/.446)
		for i in n+1:
			var x := w*(float(i)/n-.5)
			m.box(GALV,Vector3(x,.074,0),Vector3(.019,.044,d),.003)
		for s: float in SIDES:
			m.box(OAK,Vector3(0,-.044,s*d*.5),Vector3(w+.044,.212,.064),.005)
			m.box(WHITE,Vector3(0,.05,s*(d*.5+.032)),Vector3(w+.063,.081,.047),.003)
			m.box(PINE,Vector3(s*w*.5,-.051,0),Vector3(.047,.221,d),.005)
		m.pop()
		m.pop()
	panel(BLOCK,Vector3(0,3.47,3.02),Vector3(12.47,.72,.422))
	for s: float in SIDES:
		m.push_at(Vector3(s*6.,3.09,-.5),Vector3(0,-90.,0))
		m.extrude(BLOCK,PackedVector2Array([Vector2(-3.72,0),Vector2(3.72,0),Vector2(3.72,.732),Vector2(-3.72,.084)]),.47)
		m.pop()
		m.push_at(Vector3(-3.5,3.09,5.157+s*1.98))
		m.extrude(PINE,PackedVector2Array([Vector2(-2.74,0),Vector2(2.74,0),Vector2(2.74,.422),Vector2(-2.74,.045)]),.135)
		m.pop()
	# Scupper, straps, buried overflow and a ribbed rainwater cistern.
	m.cyl(GALV,Vector3(0,3.073,-4.71),.079,13.36,20,Vector3.RIGHT)
	for i in 12:
		m.box(IRON,Vector3(-6.21+i*1.14,3.059,-4.597),Vector3(.043,.122,.311))
	m.cyl(GALV,Vector3(4.808,2.651,-4.71),.054,.873,18)
	m.cyl(GALV,Vector3(4.808,2.262,-5.023),.054,.726,18,Vector3.BACK)
	m.cyl(GALV,Vector3(4.808,2.119,-5.358),.054,.38,18)
	panel(CONCRETE,Vector3(4.808,-.171,-5.358),Vector3(2.072,.234,2.038),.018)
	m.cyl(GREEN,Vector3(4.808,.927,-5.358),.894,1.966,44)
	solid(Vector3(4.808,.927,-5.358),Vector3(1.59,1.966,1.59))
	for i in 15:
		m.cyl(GREEN,Vector3(4.808,.034+.126*i,-5.358),.913,.092,44)
	m.cyl(IRON,Vector3(4.808,1.919,-5.358),.531,.091,32)
	m.cyl(BRASS,Vector3(4.808,.312,-6.298),.028,.213,14,Vector3.BACK)
	m.cyl(RED,Vector3(4.808,.335,-6.423),.072,.032,18,Vector3.BACK)
	conduit(Vector3(6.246,0,-2.753),90.,3.11)

func _porch() -> void:
	panel(CLAY,Vector3(2.861,-.146,5.471),Vector3(7.132,.236,4.412),.011)
	for x in [1.799,3.987,6.071]:
		panel(PINE,Vector3(x,1.296,7.029),Vector3(.174,2.624,.174),.005)
		m.box(CONCRETE,Vector3(x,.104,7.029),Vector3(.283,.264,.283),.008)
		m.box(IRON,Vector3(x,.296,7.029),Vector3(.186,.147,.187),.004)
		for y in [.293,2.42,2.543]:
			m.cyl(GALV,Vector3(x,y,7.029),.019,.218,8,Vector3.BACK)
		m.box(OAK,Vector3(x,2.331,6.782),Vector3(.103,.107,.762),.004,Vector3(-45.,0,0))
	for z in [3.356,7.029]:
		m.box(OAK,Vector3(2.935,2.695,z),Vector3(7.24,.219,.195),.006)
	for i in 11:
		m.box(PINE,Vector3(-.411+i*.677,2.856,5.411),Vector3(.085,.14,4.347),.004)
	for i in 29:
		m.box(PINE,Vector3(2.935,2.949,3.488+.136*i),Vector3(7.281,.044,.083),.004)
	for x in [3.987,6.071]:
		m.box(IRON,Vector3(x,2.195,7.011),Vector3(.066,.109,.223))
	for i in 13:
		m.box(BLUE,Vector3(4.201+i*.139,1.59,7.041),Vector3(.094,2.043,.037),.003,Vector3(0,23.,0))
	for y in [.692,2.415]:
		m.box(OAK,Vector3(5.033,y,6.994),Vector3(2.046,.067,.081),.004)
	solid(Vector3(5.033,1.59,7.041),Vector3(2.025,2.043,.068))
	m.box(BLUE,Vector3(-.643,2.022,6.016),Vector3(.093,.562,.798),.012)
	stencil(Vector3(-.59,2.022,6.016),"CANVAS\nREPAIRS",.109,"f3dfa3",90.)
	stencil(Vector3(1.787,1.641,3.244),"322",.126,"472e20")

func _sewing() -> void:
	# The belt drive and handwheel face the jamb. The needle drops
	# through the presser foot into the folded blue canvas.
	m.push_at(Vector3(-3.728,.779,6.191),Vector3(0,180.,0))
	m.box(OAK,Vector3(0,.029,0),Vector3(.616,.064,.303),.011)
	m.box(IRON,Vector3(.026,.069,0),Vector3(.532,.034,.261),.015)
	m.box(BLUE,Vector3(.216,.096,.047),Vector3(.316,.011,.288),.004)
	m.tube(GREEN,Vector3(-.14,.084,0),Vector3(-.145,.307,0),.089,.075,24)
	m.box(GREEN,Vector3(.028,.318,0),Vector3(.494,.126,.141),.049)
	m.tube(GREEN,Vector3(.207,.344,0),Vector3(.207,.185,0),.068,.049,26)
	m.cyl(GALV,Vector3(.207,.136,0),.006,.112,10)
	m.cyl(GALV,Vector3(.174,.149,0),.008,.12,10)
	m.box(GALV,Vector3(.175,.109,0),Vector3(.064,.009,.015),.002)
	m.cyl(BRASS,Vector3(.094,.313,.069),.024,.016,18,Vector3.BACK)
	m.cyl(GALV,Vector3(-.259,.309,0),.089,.029,24,Vector3.RIGHT)
	m.cyl(SEAL,Vector3(-.277,.309,0),.071,.009,24,Vector3.RIGHT)
	m.cyl(GALV,Vector3(-.114,.401,0),.004,.113,8)
	m.cyl(RED,Vector3(-.114,.408,0),.019,.056,14)
	m.tube(PAPER,Vector3(-.114,.451,0),Vector3(.196,.398,0),.001)
	for i in 4:
		var x := -.436-.037*i
		m.cyl(IRON,Vector3(x,.038,.064),.009,.09,10)
		m.cyl([BLUE,RED,WHITE,GREEN][i],Vector3(x,.03,.064),.019,.061,16)
	m.pop()
	for i in 3:
		m.cyl([BLUE,PINE,GREEN][i],Vector3(-4.796,.975+.145*i,3.685),.077,1.011,24,Vector3.RIGHT)
		m.cyl(OAK,Vector3(-4.796,.975+.145*i,3.685),.029,1.072,18,Vector3.RIGHT)
	for p in [Vector3(-4.,2.691,-1.462),Vector3(3.621,2.691,-1.641),Vector3(-3.768,2.691,5.382)]:
		m.cyl(IRON,p,.169,.065,24)
		m.cyl(WHITE,p-Vector3.UP*.071,.146,.089,24)
	for x in [-4.099,-2.827,-1.616]:
		m.box(PINE,Vector3(x,1.49,.876),Vector3(.4,.139,.073),.005)
		for j in [-.118,0.,.118]:
			m.cyl(BRASS,Vector3(x+j,1.49,.814),.017,.083,10,Vector3.BACK)

func _home() -> void:
	var house := preload("res://scripts/world/badlands/domestic.gd").new()
	house.m = m
	house.host = self
	house.kit = kit
	house.story = 2
	house.accent = house.SAGE
	house.ceiling = 2.89
	house.rear = .13
	for row: Array in layout.furniture:
		m.push_at(Vector3(row[1],0,row[2]),Vector3(0,row[3],0))
		match row[0]:
			"bed_double": house._bed(true)
			"nightstand": house._reading_light(row[1]<-4.)
			"stove": house._range()
			"kitchen_counter": house._counter(false)
			"dining_table":
				house._drop_lamp(Vector3.UP*2.89,1.04)
				house._item("chipped_ceramic_mug",house._at(-.457,.765,-.165,17))
		m.pop()
	house._runner(Vector3(-2.817,.009,1.905),4.338,.991,house.CLAY)
	house._runner(Vector3(3.94,.009,.821),2.497,1.44,house.SAGE)
	house._runner(Vector3(-.238,.009,-1.451),.713,1.44,house.SAGE)
	house._runner(Vector3(-3.891,.009,-.898),2.611,.878,house.CLAY)
	m.push_at(Vector3(1.106,0,-.769),Vector3(0,90.,0))
	house._landscape(Vector3(0,1.607,0),1.214)
	m.pop()
	m.push_at(Vector3(-1.791,0,-2.712),Vector3(0,90.,0))
	m.box(house.TEAL,Vector3(0,.769,0),Vector3(1.924,1.524,.06))
	m.box(house.BISQUE,Vector3(0,1.557,0),Vector3(1.94,.042,.091),.005)
	house._towel_bar(Vector3(.547,1.452,.071))
	m.cyl(GALV,Vector3(-.56,1.196,.098),.019,1.785,14)
	m.tube(GALV,Vector3(-.56,2.091,.098),Vector3(-.56,2.091,.39),.019)
	m.tube(GALV,Vector3(-.56,2.095,.39),Vector3(-.56,1.996,.451),.028,.088,22)
	m.pop()
	m.box(OAK,Vector3(.85,1.601,-1.69),Vector3(.079,.904,.748),.009)
	m.box(GALV,Vector3(.801,1.601,-1.69),Vector3(.021,.817,.674),.006)
	m.box(WHITE,Vector3(.736,1.129,-1.69),Vector3(.267,.042,.737),.006)
	m.box(BLUE,Vector3(-3.969,1.552,2.718),Vector3(1.267,.86,.048),.004)
	for i in 4:
		var x := -4.411+.297*i
		m.box(PAPER,Vector3(x,1.609-i*.078,2.692),Vector3(.219,.349,.008),0,Vector3(0,0,i*4.-6.))
		m.cyl(RED,Vector3(x,1.729-i*.078,2.677),.011,.024,12,Vector3.BACK)
		for j in 7:
			m.box(OAK,Vector3(x,1.677-i*.078-j*.026,2.687),Vector3(.159,.004,.003))

func _enclosure() -> void:
	panel(CONCRETE,Vector3(-7.01,-.132,1.914),Vector3(1.509,.22,1.893),.012)
	solid(Vector3(-10.009,-.166,1.92),Vector3(4.488,.148,1.21))
	for i in 8:
		m.box(BLOCK,Vector3(-8.041-i*.561,-.166,1.92),Vector3(.558,.148,1.21),.004)
	# Windbreak at the service edge and three fallow garden beds.
	for i in 10:
		var z := -9.6+i*2.1
		for x in [-12.,11.]:
			panel(PINE,Vector3(x,.451,z),Vector3(.125,1.33,.125),.006)
			if i<9 and (x>0. or i!=5):
				for y in [.343,.844]:
					m.box(PINE,Vector3(x+.078,y,z+1.05),Vector3(.061,.128,2.139),.005)
				solid(Vector3(x,.399,z+1.05),Vector3(.109,.981,2.09))
	for i in 3:
		var x := 7.438+i*1.267
		panel(CONCRETE,Vector3(x,-.024,4.779),Vector3(.881,.36,3.879),.012)
		for s: float in SIDES:
			m.box(PINE,Vector3(x+s*.444,.034,4.779),Vector3(.051,.386,3.977),.005)
			m.box(PINE,Vector3(x,.034,4.779+s*1.953),Vector3(.879,.386,.044),.005)
			m.cyl(SEAL,Vector3(x+.207*s,.164,4.779),.011,3.834,10,Vector3.BACK)

func build(plan: Dictionary) -> void:
	begin(plan)
	footprint = Rect2(-6.32,-4.31,12.64,11.652)
	_rooms()
	_roof()
	_porch()
	_sewing()
	_home()
	_enclosure()
	close_shell({VENEER:Palette.material(Palette.EARTH,"ceac80","97634b"),
		BLOCK:"dcab77",PAINT:"ecd4ad",CLAY:"b78161",CONCRETE:"99735d",BLUE:"286265",OAK:"765539",PINE:"b18c66",GREY:"85756a"})
	borrowed_light([Vector3(-4.521,2.218,5.966),Vector3(3.879,2.419,2.186),Vector3(-4.178,2.241,-2.385),Vector3(-.627,2.292,-2.447)],2048)
