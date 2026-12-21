extends RefCounted
## Measured in room-local metres. Fixed equipment follows the supporting
## fixtures in the authored room, never an independent random placement.
const OAK := "pbr_wood_oak@weathered"
const DARK := "pbr_steel_dark@aged"
const ZINC := "pbr_steel_galvanised@weathered"
const WHITE := "pbr_metal_painted_beige@weathered"
const GREEN := "pbr_metal_painted_olive@aged"
const RED := "pbr_metal_painted_red@aged"
const TAN := "pbr_fabric_tan@abandoned"
const NAVY := "pbr_fabric_blue@abandoned"
const INK := "pbr_rubber_black@aged"
var m: MeshKit

func install(b: RefCounted, saved: MapBuilding) -> void:
	m = b.shell.mk
	match b.name_:
		"family_cabin":
			_bench(b,-8.21,-7.60,1.,1.59)
			_mat(-5.81,-1.97,3.05,2.53,NAVY)
			_mat(.79,.89,3.47,.88,TAN)
			_board(Vector3(-3.40,1.72,-5.58),0,1)
			_shelf(Vector3(-.64,1.41,-.27),180,TAN)
			_shelf(Vector3(1.07,1.57,4.52),90,NAVY)
			_clock(Vector3(2.81,1.8,1.93),180)
			_meter(Vector3(9.17,0,5.955),0)
		"cook_shack":
			_bench(b,.26,-7.75,1.,2.07)
			_clock(Vector3(-3.33,2.07,-5.32),0)
			_mat(-6.24,-4.81,1.59,.83,"pbr_fabric_olive@abandoned")
			_meter(Vector3(-1.21,0,5.702),0)
		"bunkhouse":
			_bench(b,-2.97,7.11,-1.,1.93)
			_board(Vector3(-5.07,1.66,1.46),-90,0)
			_board(Vector3(-4.925,1.79,-.44),90,2)
			_shelf(Vector3(.925,1.63,-1.7),-90,TAN)
			_clock(Vector3(1.073,2.08,-1.01),90)
			_shelf(Vector3(1.073,1.56,-1.03),90,NAVY)
			_mat(5.95,-.09,1.37,1.45,TAN)
			_clock(Vector3(-5.07,2.12,-.42),-90)
			_mat(-8.21,.61,3.94,4.36,TAN)
			_meter(Vector3(7.05,0,-5.71),180)
		"gulf_lodge":
			_bench(b,-19.74,11.04,-1.,1.89)
			_bench(b,6.87,11.04,-1.,1.94)
			_mat(-16.26,7.23,3.98,2.16,NAVY)
			_meter(Vector3(-33.,0,-10.72),180)
		"ranger_station":
			_bench(b,-6.74,11.81,-1.,1.64)
			_mat(-.55,8.06,3.63,2.37,NAVY)
			_board(Vector3(1.929,1.71,6.15),-90,2)
			_clock(Vector3(1.929,2.08,7.62),-90)
		"boat_shed":
			_meter(Vector3(4.51,0,9.21),0)
			_hoist(-10.75,4.4,-7.,8.8)
			_duct(-3.71,4.4,-8.82,8.82)
		"cold_store":
			_duct(-13.91,6.6,-29.,7.21)
			_duct(12.63,6.6,-29.,7.21)
			_duct(23.11,6.6,-29.,7.21)
			_meter(Vector3(35.25,0,-29.53),180)
	for id: String in b.rooms:
		var room := saved.get_node("Rooms/"+id.to_pascal_case()) as MapRoom
		if not room:
			continue
		if b.name_=="gulf_lodge":
			m.push(room.transform)
			var number := id.to_int()
			if id.begins_with("bath"):
				_lodge_washroom(number,room.size)
			elif id in ["room1","room3"]:
				# Guests left the hotel welcome shelf in place for a longer
				# stay. One now holds folded linens under the notice board.
				_shelf(Vector3(-1.73,1.287,-2.728),0,TAN if id=="room1" else NAVY)
				if id=="room3":
					_board(Vector3(-1.70,2.101,-2.728),0,0)
			elif id=="room4":
				# A storm breach joins 4 and 5. Keep both sides of the
				# opening clear and hang the guest items on the returns.
				_board(Vector3(-3.177,1.62,1.14),90,1)
			elif id=="room5":
				_coast_print(Vector3(-1.58,1.723,-2.728),0,number)
			elif id=="room7":
				_board(Vector3(-3.022,1.646,1.046),90,0)
			m.pop()
		for p in room.get_children():
			if not p is MapFurniture:
				continue
			m.push(room.transform*p.transform)
			match p.kind:
				"stove":
					_extractor(b.rooms[id].h-.06)
				"bathtub":
					_shower()
				"nightstand":
					_reading_lamp()
				"bed_double":
					if b.name_=="gulf_lodge":
						_lodge_bed(hash(id))
						if id in ["room1","room2","room3","room6","room7"]:
							_coast_print(Vector3(0,1.757,-1.047),0,id.to_int())
				"bed_single":
					if b.name_=="bunkhouse":
						_upper_berth(b,p.position.x>0,id=="dorm_b")
				"washer":
					_hoses()
			m.pop()

func _bench(b: RefCounted,x: float,z: float,f: float,w: float) -> void:
	m.push_at(Vector3(x,.106,z),Vector3(0,0 if f>0 else 180,0))
	b.shell.collide("plank",Vector3(0,.215,0),Vector3(w,.43,.397))
	for j in 4:
		m.box(OAK,Vector3(0,.407,(j-1.5)*.105),Vector3(w,.041,.099),.005)
	for dx: float in [-1.,1.]:
		var u := dx*(w*.5-.194)
		m.box(DARK,Vector3(u,.359,0),Vector3(.082,.057,.394),.005)
		for face: float in [-1.,1.]:
			m.box(OAK,Vector3(u,.174,face*.157),Vector3(.076,.348,.068),.005,Vector3(-face*6,0,0))
			m.cyl(ZINC,Vector3(u,.431,face*.155),.007,.005,8)
	m.box(OAK,Vector3(0,.282,0),Vector3(w-.33,.113,.044),.004)
	m.pop()

func _mat(x: float,z: float,w: float,d: float,cloth: String) -> void:
	m.push_at(Vector3(x,.068,z))
	m.box(cloth,Vector3.ZERO,Vector3(w,.013,d),.003)
	for s: float in [-1.,1.]:
		for line in 3:
			m.box(TAN if cloth!=TAN else NAVY,Vector3(0,.008,s*(d*.5-.062-line*.04)),Vector3(w-.045,.003,.023))
		m.box(INK,Vector3(s*(w*.5-.017),.006,0),Vector3(.019,.005,d-.02))
	m.pop()

func _board(at: Vector3, yaw: float, topic: int) -> void:
	m.push_at(at,Vector3(0,yaw,0))
	m.box(OAK,Vector3.ZERO,Vector3(1.28,.86,.058),.011)
	m.box(GREEN if topic!=1 else TAN,Vector3(0,0,.03),Vector3(1.203,.782,.018),.004)
	for j in 5:
		var x := [-.39,-.07,.28,-.26,.44][j] as float
		var y := [.16,.18,.16,-.119,-.134][j] as float
		m.push_at(Vector3(x,y,.046+j*.006),Vector3(0,0,[-6,4,-2,-8,7][j]))
		m.box(WHITE,Vector3.ZERO,Vector3(.217,.277,.004))
		m.cyl(RED,Vector3(0,.124,.007),.012,.011,8,Vector3.BACK)
		if topic==1 and j%2==0:
			m.box(NAVY,Vector3(0,.047,.003),Vector3(.184,.108,.002))
			m.box(GREEN,Vector3(0,-.034,.003),Vector3(.184,.054,.002))
			m.cyl(TAN,Vector3(.037,.053,.006),.019,.005,12,Vector3.BACK)
		else:
			for k in 8:
				m.box(DARK if k else RED,Vector3(0,.084-k*.024,.003),Vector3(.159-.023*(k%3),.005 if k else .014,.002))
		m.pop()
	m.pop()

func _clock(at: Vector3,yaw: float) -> void:
	m.push_at(at,Vector3(0,yaw,0))
	m.cyl(DARK,Vector3.ZERO,.203,.064,32,Vector3.BACK)
	m.cyl(WHITE,Vector3.BACK*.035,.181,.009,32,Vector3.BACK)
	for i in 12:
		var a := i*TAU/12
		m.box(INK,Vector3(sin(a)*.152,cos(a)*.152,.041),Vector3(.012,.031,.004),0,Vector3(0,0,-30*i))
	m.tube(INK,Vector3.BACK*.046,Vector3(.109,-.039,.046),.007)
	m.tube(INK,Vector3.BACK*.046,Vector3(-.055,.064,.046),.009)
	m.pop()

func _shelf(at: Vector3,yaw: float,color: String) -> void:
	m.push_at(at,Vector3(0,yaw,0))
	m.box(OAK,Vector3(0,0,.108),Vector3(1.17,.04,.226),.004)
	for s: float in [-1.,1.]:
		m.box(DARK,Vector3(.42*s,-.108,0),Vector3(.042,.216,.022),.002)
		m.tube(DARK,Vector3(.42*s,-.188,.012),Vector3(.42*s,-.02,.18),.009)
	for j in 9:
		var h := .224+(j*7%11)*.009
		var x := -.502+j*.056
		m.box([NAVY,RED,TAN,color,GREEN][j%5],Vector3(x,.02+h*.5,.104),Vector3(.053,h,.178),.003)
		m.box(WHITE,Vector3(x,.064,.196),Vector3(.044,.012,.005))
	m.box(color,Vector3(.186,.063,.107),Vector3(.314,.086,.192),.011)
	m.box(WHITE,Vector3(.214,.132,.109),Vector3(.194,.051,.166),.005)
	m.pop()

func _meter(at: Vector3,yaw: float) -> void:
	m.push_at(at,Vector3(0,yaw,0))
	m.box(ZINC,Vector3(0,1.48,.038),Vector3(.392,.625,.165),.012)
	m.box(GREEN,Vector3(0,1.49,.128),Vector3(.354,.59,.036),.009)
	m.cyl(DARK,Vector3(0,1.603,.156),.116,.061,24,Vector3.BACK)
	m.cyl(WHITE,Vector3(0,1.603,.19),.093,.018,24,Vector3.BACK)
	m.box(INK,Vector3(0,1.61,.202),Vector3(.097,.029,.013))
	m.box(RED,Vector3(0,1.308,.154),Vector3(.22,.055,.018),.004)
	for s: float in [-1.,1.]:
		m.tube(ZINC,Vector3(s*.091,.02,.037),Vector3(s*.091,1.184,.037),.023)
		for y in [.34,1.06]:
			m.box(DARK,Vector3(s*.091,y,-.003),Vector3(.098,.026,.134),.004)
	m.pop()

func _extractor(h: float) -> void:
	# Rolled front, tapered hood, two filter inserts and a folded duct.
	m.box(DARK,Vector3(0,1.768,-.015),Vector3(.806,.089,.651),.014)
	for i in 16:
		m.box(ZINC,Vector3((i-7.5)*.043,1.72,-.024),Vector3(.026,.016,.553))
	m.box(ZINC,Vector3(0,1.936,-.161),Vector3(.756,.327,.36),.012)
	m.box(WHITE,Vector3(0,1.93,.126),Vector3(.774,.357,.051),.007,Vector3(-49,0,0))
	m.box(ZINC,Vector3(0,(h+2.09)*.5,-.15),Vector3(.3,h-2.09,.26),.012)
	for i in 3:
		m.cyl(RED if i==2 else WHITE,Vector3(.192+i*.047,1.772,.313),.012,.016,10,Vector3.BACK)

func _shower() -> void:
	m.tube(ZINC,Vector3(0,.54,-.8),Vector3(0,2.08,-.8),.022)
	m.tube(ZINC,Vector3(0,2.08,-.8),Vector3(0,2.08,-.46),.022)
	m.tube(ZINC,Vector3(0,2.08,-.46),Vector3(0,2.006,-.41),.019,.079,16)
	m.tube(ZINC,Vector3(-.09,.847,-.8),Vector3(.09,.847,-.8),.021)
	for j in 2:
		var x := -.09+j*.18
		m.tube(ZINC,Vector3(x,.847,-.8),Vector3(x,.847,-.67),.023)
		m.cyl(RED if j else NAVY,Vector3(x,.847,-.67),.045,.032,16,Vector3.BACK)

func _reading_lamp() -> void:
	# Back corner clear of the open diary, mug and drawer.
	var p := Vector3(-.186,.565,-.167)
	m.cyl(DARK,p+Vector3.UP*.012,.053,.024,18)
	m.tube(ZINC,p,p+Vector3.UP*.286,.011)
	m.tube(TAN,p+Vector3.UP*.244,p+Vector3.UP*.404,.091,.067,20)
	m.cyl(DARK,p+Vector3.UP*.408,.068,.012,20)

func _lodge_bed(seed_: int) -> void:
	# Upholstered insert on the wood headboard. Some rooms still have a
	# folded quilt from the last linen service.
	var tone := TAN if seed_%2 else "pbr_fabric_olive@aged"
	m.box(tone,Vector3(0,.911,-.973),Vector3(1.47,.454,.062),.029)
	for i in 11:
		for h in [.725,1.094]:
			m.cyl(DARK,Vector3((i-5)*.135,h,-.94),.007,.006,8,Vector3.BACK)
	if seed_%3==0:
		m.push_at(Vector3(.044,.556,.652),Vector3(0,-3.5,0))
		m.box(tone,Vector3(0,.034,0),Vector3(1.29,.074,.418),.035)
		m.box(tone,Vector3(-.11,.101,0),Vector3(1.079,.069,.384),.031)
		for z in [-.129,-.106,.129,.106]:
			m.box(NAVY,Vector3(-.11,.136,z),Vector3(1.035,.005,.016))
		m.pop()

func _upper_berth(b: RefCounted,right: bool,east: bool) -> void:
	# The original timber bed carries the new steel side rails. The short
	# ladder sits against the footboard, entirely over the bed footprint.
	var tone := "pbr_fabric_olive@aged" if east else NAVY if right else TAN
	var platform := Vector3(0,1.477,0)
	b.shell.collide("plank",platform,Vector3(.973,.228,2.011))
	for sign_: float in [-1.,1.]:
		m.box(DARK,Vector3(sign_*.474,1.422,0),Vector3(.062,.133,2.044),.005)
		m.box(DARK,Vector3(0,1.422,sign_*.992),Vector3(.98,.128,.063),.005)
		for end: float in [-1.,1.]:
			var p := Vector3(sign_*.471,0,end*.987)
			m.cyl(GREEN,p+Vector3.UP*.974,.031,1.939,10)
			for h in [.295,1.418,1.902]:
				m.cyl(ZINC,p+Vector3.UP*h,.038,.067,10)
				m.cyl(DARK,p+Vector3(0,h,end*.042),.012,.018,8,Vector3.BACK)
		for h in [1.759,1.908]:
			m.tube(GREEN,Vector3(.471*sign_,h,-.986),Vector3(.471*sign_,h,.986),.021)
			if sign_<0.:
				m.tube(GREEN,Vector3(-.471,h,-.986),Vector3(.471,h,-.986),.021)
			else:
				# Leave a step-through between uprights at the foot.
				m.tube(GREEN,Vector3(-.471,h,.986),Vector3(-.282,h,1.044),.021)
				m.tube(GREEN,Vector3(.471,h,.986),Vector3(.17,h,1.044),.021)
	for i in 10:
		m.box(OAK,Vector3(0,1.414,(i-4.5)*.191),Vector3(.923,.036,.157),.004)
	for x in [-.282,.17]:
		m.tube(ZINC,Vector3(x,.072,1.044),Vector3(x,1.922,1.044),.024)
	for i in 6:
		m.tube(DARK,Vector3(-.282,.147+i*.26,1.045),Vector3(.17,.147+i*.26,1.045),.02)
	m.box("pbr_fabric_white@abandoned",Vector3(0,1.516,0),Vector3(.879,.153,1.906),.056)
	m.box(TAN,Vector3(-.021,1.656,-.724),Vector3(.612,.152,.356),.071,Vector3(0,-6,0))
	if east:
		m.cyl(tone,Vector3(.016,1.706,.687),.116,.673,20,Vector3.RIGHT)
		for x in [-.215,.215]:
			m.cyl(DARK,Vector3(x,1.706,.687),.119,.047,20,Vector3.RIGHT)
	else:
		m.box(tone,Vector3(0,1.61,.23),Vector3(.879,.042,1.409),.02)
		m.box(NAVY if not right else TAN,Vector3(0,1.642,-.372),Vector3(.865,.037,.195),.017)
		for z in [.688,.728,.782]:
			m.box(INK,Vector3(0,1.632,z),Vector3(.856,.004,.024))

func _coast_print(p: Vector3,yaw: float,room: int) -> void:
	# Original souvenir prints of the bay, with a narrow wood surround.
	var n := 2 if room in [2,5,7] else 1
	var width := .606 if n==2 else 1.38
	for i in n:
		var tone := "pbr_fabric_red@abandoned" if (room+i)%3==1 else NAVY
		m.push_at(p,Vector3(0,yaw,0))
		m.push_at(Vector3((i-(n-1)*.5)*.718,0,0),Vector3(0,0,-3 if room==7 and i==0 else 0))
		m.box(OAK,Vector3.ZERO,Vector3(width,.726,.048),.006)
		m.box(TAN,Vector3(0,0,.024),Vector3(width-.052,.671,.008))
		var w := width-.151
		m.box(tone,Vector3(0,.091,.03),Vector3(w,.344,.005))
		m.box(NAVY,Vector3(0,-.164,.031),Vector3(w,.192,.005))
		m.cyl(TAN,Vector3(w*(.18 if room%2 else -.18),.111,.034),.091,.004,24,Vector3.BACK)
		m.poly(INK,[Vector3(-w*.5,-.079,.038),Vector3(w*.5,-.079,.038),Vector3(w*.5,-.041,.038),Vector3(w*.224,.026,.038),Vector3(-w*.5,-.066,.038)],Vector3.BACK)
		for stripe in 5:
			m.box(TAN,Vector3((stripe%3-1)*w*.176,-.108-stripe*.03,.038),Vector3(w*(.31-stripe*.023),.006,.002))
		m.pop()
		m.pop()

func _lodge_washroom(room: int,size: Vector2) -> void:
	var west := -size.x*.5+.065
	var tone := ["pbr_fabric_white@abandoned",TAN,"pbr_fabric_olive@abandoned",NAVY][room%4] as String
	# Low glazed splashback follows both wet walls around the tap.
	var tile := "pbr_tile_cream@dirty"
	m.box(tile,Vector3(west,1.107,-.425),Vector3(.041,1.118,1.805))
	m.box(tile,Vector3(-.77,1.107,-1.332),Vector3(.887,1.118,.024))
	m.box(GREEN,Vector3(west+.004,1.639,-.425),Vector3(.044,.064,1.805))
	m.box(GREEN,Vector3(-.77,1.639,-1.327),Vector3(.887,.064,.036))
	# Bent towel bar and folded hanging fabric. Vacated rooms have an
	# empty rail, a partly drawn shower screen, or the folded turnover set.
	var x := west+.107
	for z in [-.602,.228]:
		m.cyl(ZINC,Vector3(x-.057,1.396,z),.019,.12,10,Vector3.RIGHT)
	m.tube(ZINC,Vector3(x,1.396,-.615),Vector3(x,1.396,.24),.018)
	if room not in [3,6]:
		var z := -.197 if room%2 else -.40
		m.cyl(tone,Vector3(x,1.396,z),.037,.36,12,Vector3.BACK)
		m.box(tone,Vector3(x+.027,1.123,z),Vector3(.023,.558,.36),.01)
		m.box(tone,Vector3(x-.02,1.169,z),Vector3(.026,.467,.36),.01)
		for h in [.881,.902]:
			m.box(TAN if room%4!=1 else NAVY,Vector3(x+.04,h,z),Vector3(.006,.011,.352))
	if room in [1,3,5,6]:
		m.tube(ZINC,Vector3(-.437,2.13,-1.346),Vector3(-.437,2.13,1.346),.017)
		var span := [.36,.49,.72,.58][[1,3,5,6].find(room)] as float
		var count := ceili(span/.043)
		for i in count:
			var z := .364-i*.043
			m.box(tone,Vector3(-.437,1.301,z),Vector3(.009,1.574,.084),0,Vector3(0,58 if i%2 else -58,0))
			if i%2==0:
				m.tube(ZINC,Vector3(-.437,2.082,z),Vector3(-.437,2.141,z),.008)
	if room in [2,4,7]:
		m.box(tone,Vector3(-.023,.009,.394),Vector3(.606,.017,.528),.008,Vector3(0,3*room-12,0))
	if room in [2,5,7]:
		m.box(OAK,Vector3(-.117,1.307,-1.235),Vector3(.396,.036,.222),.004)
		for i in 2:
			m.cyl(TAN,Vector3(-.207+.179*i,1.386,-1.227),.074,.117,16)
			m.cyl(DARK,Vector3(-.207+.179*i,1.447,-1.227),.022,.004,12)

func _hoses() -> void:
	for s: float in [-1.,1.]:
		var p := Vector3(.109*s,.81,-.219)
		m.tube(INK,p,p+Vector3.UP*.43,.018)
		m.tube(ZINC,p+Vector3.UP*.43,p+Vector3(0,.43,-.175),.021)
		m.cyl(NAVY if s<0 else RED,p+Vector3.UP*.432,.041,.026,14)

func _hoist(x: float,h: float,n: float,s: float) -> void:
	var z := (n+s)*.5
	for dy in [.214,.428]:
		m.box(GREEN,Vector3(x,h-dy,z),Vector3(.206,.048,s-n))
	m.box(GREEN,Vector3(x,h-.321,z),Vector3(.064,.202,s-n))
	for i in 6:
		m.box(DARK,Vector3(x,h-.106,lerpf(n,s,(i+.5)/6.)),Vector3(.148,.212,.228))
	m.box(RED,Vector3(x,h-.565,z),Vector3(.394,.284,.54),.02)
	for f: float in [-1.,1.]:
		m.tube(DARK,Vector3(x+f*.069,h-.687,z),Vector3(x+f*.069,h-1.272,z),.014)
	m.cyl(ZINC,Vector3(x,h-1.281,z),.086,.062,18,Vector3.BACK)
	for i in 8:
		var p := Vector3(x,h-1.43,z)
		m.tube(RED,p+Vector3.UP.rotated(Vector3.BACK,i*.65)*.068,p+Vector3.UP.rotated(Vector3.BACK,(i+1)*.65)*.068,.012)

func _duct(x: float,h: float,n: float,s: float) -> void:
	var z := (n+s)*.5
	m.cyl(ZINC,Vector3(x,h-.642,z),.313,s-n,24,Vector3.BACK)
	for i in ceili((s-n)/3.):
		var u := lerpf(n,s,(i+.5)/ceili((s-n)/3.))
		m.cyl(DARK,Vector3(x,h-.642,u),.326,.073,24,Vector3.BACK)
		for d: float in [-1.,1.]:
			m.tube(DARK,Vector3(x+d*.31,h-.65,u),Vector3(x+d*.31,h,u),.016)
