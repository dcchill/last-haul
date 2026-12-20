extends "res://scripts/world/badlands/bend_building.gd"
## The last truck left without collecting the empties. The ice counter
## became the distribution point for the Orchard evacuation.
const TILE := "pbr_tile_cream@dirty"
const RUST := "pbr_tile_red@dirty"
const PAINT := "pbr_drywall_cream@aged"
const TEAL := "pbr_metal_painted_blue@aged"
const PINE := "pbr_planks_bare@weathered"
const KRAFT := "pbr_paper_kraft@dirty"
const PAPER := "pbr_paper_offwhite@aged"
const FAS := preload("res://scripts/world/badlands/facility.gd")
var shop := FAS.new()

func _storefront() -> void:
	panel(CONCRETE,Vector3(0,-.301,0),Vector3(18.42,.561,12.45),.012)
	panel(TILE,Vector3(0,-.018,2.311),Vector3(18.32,.036,7.02))
	panel(BLOCK,Vector3(0,-.019,-3.691),Vector3(18.32,.038,4.98))
	panel("pbr_concrete_light@aged",Vector3(0,3.551,0),Vector3(18.43,.262,12.49))
	for part: Array in layout.parts:
		masonry(part,VENEER,PAINT,CONCRETE,TEAL)
	for wall: Array in layout.walls:
		for gap: Array in wall[6]:
			at_opening(wall,gap)
			var t: float = wall[4]
			var w: float = gap[1]
			var h: float = gap[3]-gap[2]
			if gap[2]>0:
				glazing(w,h,t,ceili(w/1.5),1,TEAL)
				if gap[2]<.9:
					m.box(GALV,Vector3(0,h-.464,0),Vector3(w,.04,.179),.003)
					m.box(RED,Vector3(0,.579,.037),Vector3(w,.082,.042),.002)
					m.box(RUST,Vector3(0,-.249,.173),Vector3(w,.479,.065))
			elif gap[4]=="shutter":
				jamb(w,h,t)
				m.cyl(GREY,Vector3(0,3.048,-.349),.226,w+.29,24,Vector3.RIGHT)
				for s: float in SIDES:
					m.box(IRON,Vector3(s*w*.5,1.616,-.223),Vector3(.137,3.21,.164),.005)
				for i in 5:
					m.box(GALV,Vector3(0,h-.043-i*.086,-.147),Vector3(w,.084,.063),.006)
				m.box(SEAL,Vector3(0,h-.443,-.147),Vector3(w,.036,.067))
				solid(Vector3(0,h-.228,-.147),Vector3(w,.456,.067))
			elif gap[4]=="market":
				jamb(w,h,t,TEAL)
				for s: float in SIDES:
					# Two push leaves locked open under the transom.
					m.push_at(Vector3(.931*s,0,.501),Vector3(0,s*90.,0))
					glazing(.903,h-.094,.064,1,1,TEAL)
					m.box(TEAL,Vector3(0,.141,0),Vector3(.889,.24,.061),.004)
					m.box(RED,Vector3(0,.975,.058),Vector3(.873,.117,.07),.007)
					m.cyl(GALV,Vector3(-.294*s,1.121,-.09),.023,.586,14)
					for y in [.844,1.398]:
						m.cyl(GALV,Vector3(-.294*s,y,-.053),.022,.094,14,Vector3.BACK)
					m.pop()
			else:
				jamb(w,h,t,TEAL)
				if w<1.6:
					pinned(w,h,t,-1. if gap[4] in ["wc","office","return"] else 1.,1.,TEAL,gap[4]!="wc")
			m.pop()
	panel(CONCRETE,Vector3(0,-.134,7.383),Vector3(19.49,.245,2.349),.012)
	panel(CONCRETE,Vector3(9.974,-.152,.201),Vector3(1.592,.261,2.046),.008)
	panel(CONCRETE,Vector3(-5.11,-.182,-7.76),Vector3(4.826,.334,3.151),.011)
	for x in [-7.11,-3.11]:
		m.cyl(OCHRE,Vector3(x,.437,-8.825),.074,.921,18)
		m.cyl(SEAL,Vector3(x,.723,-8.825),.077,.11,18)
		solid(Vector3(x,.429,-8.825),Vector3(.15,.919,.15))

func _arcade() -> void:
	# Split-face piers with staggered joints and projecting caps.
	for i in 5:
		var x: float = [-8.738,-3.902,.961,4.97,8.746][i]
		var h := 5.529 if i==0 else 3.113
		panel(CONCRETE,Vector3(x,h*.5,7.93),Vector3(.584,h,.548))
		var y := 0.
		for j in (31 if i==0 else 17):
			var height := (h-y)/(31-j if i==0 else 17-j)
			for side: float in SIDES:
				var a := .283 if (i+j)%2 else .412
				var b := .699-a
				var w := a if side<0 else b
				var at := side*(.699-w)*.5
				var key: String = [BLOCK,"pbr_concrete@weathered",CONCRETE][(i+j*5+int(side))%3]
				m.box(key,Vector3(x+at,y+height*.5,7.929),Vector3(w-.008,height-.007,.659+.012*sin(j*7.+i*2.+side)),.006)
			y += height
		m.box(BLOCK,Vector3(x,h+.052,7.93),Vector3(.819,.108,.775),.009)
		if i>0:
			m.tube(TEAL,Vector3(x,2.29,7.727),Vector3(x,3.062,6.458),.049,.051,14)
	# Asymmetric canopy with a turned fascia, sign box and cable drops.
	panel(TEAL,Vector3(.294,3.161,7.17),Vector3(18.173,.208,2.892),.01)
	m.box(WHITE,Vector3(.324,3.509,8.556),Vector3(18.256,.701,.143),.009)
	for h in [3.163,3.876]:
		m.box(RED,Vector3(.324,h,8.568),Vector3(18.362,.056,.241),.007)
	stencil(Vector3(-2.34,3.523,8.637),"O R C H A R D     E X C H A N G E",.458,"753120")
	stencil(Vector3(6.258,3.529,8.641),"PRODUCE    /    ICE",.241,"1b4f4e")
	m.box(RED,Vector3(-8.736,4.406,8.671),Vector3(.829,2.901,.205),.026)
	for i in 4:
		stencil(Vector3(-8.737,5.391-.668*i,8.782),"OPEN"[i],.465)
	for x in [-6.61,-1.49,2.98,6.884]:
		m.box(GREY,Vector3(x,3.021,7.224),Vector3(1.296,.113,.266),.008)
		m.box(WHITE,Vector3(x,2.941,7.224),Vector3(1.204,.063,.176),.014)
	for s: float in SIDES:
		panel(BLOCK,Vector3(9.114*s,3.826,0),Vector3(.209,.443,12.482))
		m.box(GREY,Vector3(9.114*s,4.068,0),Vector3(.278,.066,12.58),.005)
		panel(BLOCK,Vector3(0,3.81,6.123*s),Vector3(18.067,.298,.229))
		m.box(TEAL,Vector3(0,3.982,6.125*s),Vector3(18.242,.06,.318),.005)
		var x := s*8.52
		m.cyl(GALV,Vector3(x,1.958,-6.32),.067,3.795,16)
		m.box(GALV,Vector3(x,3.641,-6.309),Vector3(.29,.409,.289),.012)
		for y in [.61,2.916]:
			m.cyl(IRON,Vector3(x,y,-6.32),.075,.039,16)
			m.box(GREY,Vector3(x,y,-6.252),Vector3(.174,.048,.195),.004)
	cooler(Vector3(.315,3.689,-4.026))
	conduit(Vector3(-2.117,0,-6.16),180.,3.648)

func _bins() -> void:
	solid(Vector3(0,.463,0),Vector3(2.47,.935,1.26))
	for x in [-1.121,0.,1.121]:
		for s: float in SIDES:
			var z := s*.465
			var height := .793+s*.118
			m.box(PINE,Vector3(x,height*.5,z),Vector3(.093,height,.085),.006)
			m.box(IRON,Vector3(x,.053,z),Vector3(.117,.106,.103),.005)
		m.tube(IRON,Vector3(x,.123,-.421),Vector3(x,.701,.421),.019)
	m.push_at(Vector3(0,.82,0),Vector3(-14,0,0))
	for i in 8:
		m.box(PINE,Vector3(0,0,(i-3.5)*.148),Vector3(2.4,.063,.138),.004)
	for s: float in SIDES:
		m.box(PINE,Vector3(0,.124,.592*s),Vector3(2.443,.247,.047),.003)
	for i in 5:
		m.box(PINE,Vector3((i-2)*.593,.138,0),Vector3(.046,.245,1.171),.004)
		if i==4:
			break
		var x := (i-1.5)*.593
		m.box(GALV,Vector3(x,.161,-.629),Vector3(.238,.112,.026),.003)
		m.box(PAPER,Vector3(x,.161,-.645),Vector3(.21,.093,.009))
		stencil(Vector3(x,.161,-.652),["GALA","PEARS","EMPIRE","PEACH"][i],.034,"403128",180.)
		if i!=2:
			m.box(KRAFT,Vector3(x,.042,-.077),Vector3(.482,.009,.83),.002,Vector3(0,4-i*3,0))
	m.pop()

func _goods() -> void:
	shop.m = m
	shop.items = kit
	shop.kit_options = {"wear":"abandoned","solid":false,"lights":false}
	shop.host = self
	shop.h = 3.42
	shop.role = "Orchard"
	shop.site = 2
	for i in layout.furniture.size():
		var row: Array = layout.furniture[i]
		m.push_at(Vector3(row[1],0,row[2]),Vector3(0,row[3],0))
		if row[0]!="produce":
			fitting(row[0],m.xform)
		match row[0]:
			"produce": _bins()
			"store_shelf": shop._gondola(i)
			"metal_shelving": shop._stock(i)
			"checkout": shop._till(0,false)
			"desk":
				shop._form(Vector3(.196,.769,.118),-11.,RED)
				shop._kit("portable_radio",-.423,.769,-.154,21)
				shop._kit("chipped_ceramic_mug",.494,.765,-.143)
			"pallet": shop._kit("broken_produce_crate",0,.14,-.13,-9)
			"kitchen_counter": shop._kit("dish_rack",-.74,.927,.011)
		m.pop()
	for x in [-7.23,-4.29,-1.34]:
		shop._board(Vector3(x,2.448,2.448),"GRAINS" if x<-6 else "TINS" if x<-3 else "FIRST AID",TEAL,1.748)
	for x in [-5.71,-2.82,2.97,6.9]:
		for z in [-.117,2.924]:
			m.box(GREY,Vector3(x,3.344,z),Vector3(.327,.15,1.405),.005)
			for s: float in SIDES:
				m.cyl(WHITE,Vector3(x+s*.065,3.247,z),.022,1.341,12,Vector3.BACK)
	shop._kit("flattened_drink_carrier",-.715,.004,4.856,41)
	shop._kit("broken_produce_crate",8.024,0,1.119,-19)
	shop._kit("papers_caught_against_obstacles",6.078,0,-1.801,29)

func _yard() -> void:
	# Ramp down from the curb to a slightly pitched, worn pulling apron.
	var asphalt := "pbr_asphalt_worn@dirty"
	panel(asphalt,Vector3(.07,-.212,12.879),Vector3(22.54,.267,8.72),.012)
	for i in 9:
		if i==5:
			continue
		var x := -10.83+2.695*i
		for j in 5:
			if (i*3+j)%11!=6:
				m.box(WHITE,Vector3(x,-.076,9.519+j*.961),Vector3(.082,.005,.971))
		if i==8:
			continue
		var p := Vector3(x+1.344,-.012,9.547)
		panel(BLOCK,p,Vector3(1.533,.136,.186),.026)
		for s: float in SIDES:
			m.cyl(IRON,p+Vector3(.53*s,.068,0),.024,.012,12)
	# The awning sign projects beyond the gutter return.
	for y in [4.072,5.391]:
		m.box(IRON,Vector3(-8.736,y,8.411),Vector3(.236,.088,.366))
	for x in [3.11,6.866]:
		m.box(GREY,Vector3(x,3.756,-1.742),Vector3(.604,.182,.61),.008)
		m.cyl(GALV,Vector3(x,4.02,-1.742),.177,.393,20)
		m.cyl(IRON,Vector3(x,4.214,-1.742),.193,.11,20)
		m.tube(GALV,Vector3(x,4.271,-1.742),Vector3(x,4.451,-1.742),.337,.122,22)
	shop._kit("torn_shipping_envelope",5.129,-.008,7.869,63)
	fitting("shopping_cart",Transform3D(Basis(Vector3.UP,2.623),Vector3(-7.741,-.077,11.377)))
	fitting("newspaper_dispenser",Transform3D(Basis.IDENTITY,Vector3(-7.163,-.011,6.604)))
	# Apron tapers into the gravel shoulder over its last 2.6 metres.
	m.push_at(Vector3(.07,-.079,17.222),Vector3(4.5,0,0))
	panel(asphalt,Vector3(0,-.095,1.31),Vector3(22.54,.19,2.62))
	m.pop()
	for x in [-9.505,-6.806,-4.111,-1.416,1.279,6.669,9.364]:
		m.box(IRON,Vector3(x,.103,6.209),Vector3(.052,.211,.031))
	shop._kit("weeds_through_pavement",8.334,-.074,9.565,-11)
	shop._kit("weeds_through_pavement",-4.376,-.074,9.661,31)
	shop._kit("crushed_cans_in_dirt",-4.526,-.074,10.127,-5)

func _back_rooms() -> void:
	# The suspended ceiling is interrupted over the cold appliances.
	for x in [-7.87,-5.639,-3.087,-.324,2.07,4.28,7.146]:
		m.box(GALV,Vector3(x,3.332,-3.614),Vector3(.441,.174,1.323),.006)
		m.box(WHITE,Vector3(x,3.236,-3.614),Vector3(.391,.069,1.197),.005)
	m.box("pbr_tile_teal@aged",Vector3(3.118,.618,-3.615),Vector3(.053,1.23,4.421))
	m.box("pbr_tile_teal@aged",Vector3(4.273,.618,-5.787),Vector3(2.284,1.23,.058))
	m.box(GALV,Vector3(3.134,1.693,-3.855),Vector3(.096,.809,.687),.006)
	m.box("pbr_steel_chrome",Vector3(3.193,1.693,-3.855),Vector3(.032,.763,.617))
	m.box(WHITE,Vector3(3.223,2.171,-3.855),Vector3(.257,.134,.786),.008)
	m.box(GALV,Vector3(3.245,.803,-5.431),Vector3(.197,.185,.211),.008)
	m.cyl(PAPER,Vector3(3.381,.764,-5.431),.077,.171,19,Vector3.BACK)
	m.push_at(Vector3(5.631,1.544,-3.089),Vector3(0,90,0))
	m.box(PINE,Vector3.ZERO,Vector3(1.58,.916,.057),.006)
	m.box(TEAL,Vector3(0,.336,.031),Vector3(1.56,.221,.011))
	stencil(Vector3(0,.331,.042),"GROWERS    /    OUTSTANDING",.072)
	for i in 5:
		var x := (i-2)*.273
		m.box(PAPER,Vector3(x,-.041,.042),Vector3(.232,.429,.017),0,Vector3(0,0,3.-i))
		m.cyl(RED,Vector3(x,.137,.057),.014,.02,10,Vector3.BACK)
		for j in 8:
			m.box(KRAFT,Vector3(x,.086-j*.036,.051),Vector3(.158,.011,.002))
	m.pop()
	m.box(TEAL,Vector3(6.147,1.971,-1.192),Vector3(.635,.234,.052),.006)
	stencil(Vector3(6.147,1.965,-1.161),"STAFF",.109)
	m.box(TEAL,Vector3(3.005,1.971,-1.192),Vector3(.656,.234,.052),.006)
	stencil(Vector3(3.005,1.965,-1.161),"WC",.117)
	m.box(RED,Vector3(8.787,1.872,1.741),Vector3(.061,.761,1.15),.004)
	stencil(Vector3(8.747,1.872,1.741),"SOLD OUT\n-\nNO ICE",.146,"efe6cc",-90.)

func build(plan: Dictionary) -> void:
	begin(plan)
	footprint = Rect2(-9.74,-9.35,20.58,17.99)
	_storefront()
	_arcade()
	_goods()
	_yard()
	_back_rooms()
	close_shell({VENEER:Palette.material(Palette.BRICK,"a86443","c6a273"),
		TEAL:"265854",WHITE:"ecd6ae",RED:"9a4230",PAINT:"dac6a6",BLOCK:"c17759",CONCRETE:"b09178",RUST:"af7252","pbr_concrete@weathered":"b87354"})
	borrowed_light([Vector3(-5.66,2.676,4.63),Vector3(6.431,2.556,4.66),Vector3(.59,2.176,-4.457),Vector3(7.222,2.322,-4.115)],64)
