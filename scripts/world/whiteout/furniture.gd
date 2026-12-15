extends RefCounted
## Whiteout furniture uses the footprints from the existing prop register.
## Only the additional worktop equipment needs new collision boxes.
const Paper := preload("res://scripts/world/whiteout/paper.gd")
const PAINT := "pbr_metal_painted_green@aged"
const SLATE := "pbr_metal_painted_blue@aged"
const BONE := "pbr_metal_painted_beige"
const DARK := "pbr_steel_dark"
const TRIM := "pbr_stainless_brushed"
const BLACK := "pbr_plastic_black"
const OAK := "pbr_wood_oak"
const KRAFT := "pbr_paper_kraft"
const PAGE := "pbr_paper_offwhite"
const CLOTH := ["pbr_fabric_green","pbr_fabric_grey","pbr_fabric_blue","pbr_fabric_tan"]
const JOBS := ["writing","index","handover","meter"]
const REPLACEMENTS := ["desk","locker","shelf_metal","bed_single","bookshelf"]
static var cache := {}
var m := MeshKit.new()
var paper := Paper.new()
var boxes := []

# The first desk in a room is the computer desk. A department can only
# fill each subsequent station once. The display sequence never rolls loot.
static func tasks(role: String) -> Array:
	match role:
		"office": return ["writing","index","handover"]
		"records","custody","executive","reception": return ["index","writing"]
		"hardware","control","links","watch","lab": return ["meter","handover"]
	return ["handover","writing"]

static func stock(role: String, title: String) -> String:
	if title=="Ice making" or role in ["cold","cooling"]:
		return "cold"
	if role in ["pantry","kitchen","canteen"]:
		return "food"
	if role in ["laundry","refuge","staff"]:
		return "linen"
	if role in ["dispensary","lab","clinic","triage","decon","ward","theatre","isolation"]:
		return "clinic"
	if role in ["records","office","executive","custody"]:
		return "archive"
	return "service"

# Neighbouring dorms have identical plans. Sequence their personal
# effects by room number so a chance hash collision can't clone them.
static func room_style(role: String, title: String, fallback: int) -> int:
	if role in ["twin","bedroom"]:
		var number := title.get_slice(" ",1)
		if number.is_valid_int():
			return number.to_int()
	return fallback

# Variants with identical collisions are resolved at display time. Keep
# each pair of neighbouring beds distinct even in a two-person dorm.
static func model(kind: String, role: String, title: String, seed: int, index: int) -> String:
	seed = room_style(role,title,seed)
	match kind:
		"desk":
			return "desk_steel" if role in ["lab","hardware","control","links","watch","tool","triage","clinic"] else "desk_oak"
		"locker":
			return "locker_"+str((seed+index)%3)
		"bed_single":
			return "cot_"+str((seed+index*(2+seed%3))%6)
		"bookshelf":
			var offset := 2 if role in ["lounge","executive","conference"] else 0
			return "bookcase_"+str(offset+(seed+index)%2)
		"shelf_metal":
			return "shelf_"+stock(role,title)+"_"+str((seed+index)%3)
	return kind

# Select by the original fitting position. The empty bay, missing number
# plate and displaced contents must agree even after a streaming reload.
static func stripped(kind: String, xf: Transform3D) -> int:
	var roll := posmod(hash(xf.origin),100)
	match kind:
		"locker": return roll%3 if roll<69 else -1
		"desk": return roll%2 if roll<58 else -1
		"shelf_metal": return 0 if roll<94 else -1
		"bookshelf": return 0 if roll<78 else -1
		"bed_single": return 0 if roll<52 else -1
	return -1

static func entry(key: String) -> Dictionary:
	if not cache.has(key):
		var f := new()
		var parts := key.split("_")
		var missing := int(parts[2]) if parts.size()==3 and parts[0] in ["desk","locker"] else -1
		match parts[0]:
			"desk": f._desk(parts[1]=="steel",missing)
			"locker": f._locker(int(parts[1]),missing)
			"shelf": f._shelf(parts[1],int(parts[2]),parts.size()>3)
			"cot": f._cot(int(parts[1]),parts.size()>2)
			"bookcase": f._bookcase(int(parts[1]),parts.size()>2)
			"transfer": f._transfer_bench(parts[1]=="open")
			"writing": f._writing()
			"index": f._index()
			"handover": f._handover()
			"meter": f._meter()
			_: assert(false,"Unknown Borealis furnishing "+key)
		var mesh := f.m.build()
		Mats.make_still(mesh)
		f.paper.apply(mesh)
		cache[key] = {"mesh":mesh,"cols":f.boxes,"info":{"surface":"metal"}}
	return cache[key]

func _desk(steel: bool, missing: int) -> void:
	var paint := SLATE if steel else PAINT
	# Rolled front lip, plywood edge and two bolted rails underneath.
	m.box(paint,Vector3(0,.716,0),Vector3(1.38,.041,.673),.006)
	m.box(TRIM if steel else OAK,Vector3(0,.75,0),Vector3(1.398,.032,.698),.009)
	m.box(DARK,Vector3(-.204,.507,-.266),Vector3(.884,.383,.029))
	for s in [-1,1]:
		m.box(paint,Vector3(-.641,.37,s*.274),Vector3(.055,.693,.055),.005)
		m.box(DARK,Vector3(-.641,.018,s*.274),Vector3(.065,.036,.065),.007)
		m.box(DARK,Vector3(-.213,.681,s*.27),Vector3(.847,.047,.041))
	m.box(paint,Vector3(-.641,.17,0),Vector3(.047,.041,.523))
	m.box(DARK,Vector3(.447,.053,0),Vector3(.398,.106,.535))
	if missing<0:
		m.box(paint,Vector3(.447,.388,-.011),Vector3(.441,.61,.605),.009)
		m.box(DARK,Vector3(.447,.39,.294),Vector3(.417,.598,.013))
	else:
		m.box(DARK,Vector3(.447,.388,-.299),Vector3(.426,.606,.027))
		for side in [-1,1]:
			m.box(paint,Vector3(.447+side*.212,.388,-.011),Vector3(.017,.61,.605),.004)
	for i in 3:
		var at := Vector3(.447,.582-i*.195,.308)
		if missing>=0:
			m.box(DARK,at+Vector3(0,-.095,-.311),Vector3(.411,.012,.592))
			if i==missing:
				for side in [-1,1]:
					m.box(TRIM,at+Vector3(.194*side,-.049,-.249),Vector3(.021,.018,.501))
				continue
		m.box(paint,at,Vector3(.409,.187,.024),.005)
		m.box(DARK,at+Vector3(0,-.026,.014),Vector3(.121,.049,.006))
		m.box(PAGE,at+Vector3(0,-.026,.018),Vector3(.111,.037,.004))
		for s in [-1,1]:
			m.box(TRIM,at+Vector3(s*.082,.038,.024),Vector3(.013,.019,.024))
		m.box(TRIM,at+Vector3(0,.038,.036),Vector3(.175,.017,.012),.004)
		m.cyl(DARK,at+Vector3(.162,.048,.015),.012,.011,10,Vector3.BACK)
	# Cable grommet at the back corner and a worn veneer edge.
	m.cyl(DARK,Vector3(-.58,.767,-.264),.029,.005,14)
	m.box(TRIM if steel else "pbr_wood_pine",Vector3(-.214,.743,.349),Vector3(.32,.003,.002))

func _locker(variant: int, missing: int) -> void:
	var paint: String = [PAINT,SLATE,"pbr_metal_painted_grey@aged"][variant]
	m.box(DARK,Vector3(0,.048,0),Vector3(1.21,.096,.447))
	if missing<0:
		m.box(paint,Vector3(0,.959,-.026),Vector3(1.26,1.741,.446),.008)
		m.box(DARK,Vector3(0,.955,.203),Vector3(1.247,1.714,.023))
	else:
		m.box(DARK,Vector3(0,.959,-.237),Vector3(1.26,1.741,.024))
		m.box(paint,Vector3(0,.101,-.014),Vector3(1.26,.016,.46))
		for j in 4:
			m.box(paint,Vector3((j-1.5)*.416,.959,-.006),Vector3(.014,1.73,.444))
	m.box(paint,Vector3(0,1.827,0),Vector3(1.278,.026,.504),.005)
	for j in 3:
		var x := (j-1)*.416
		if j==missing:
			# Bare coat rail, torn hinge tabs and a forgotten envelope.
			m.box(paint,Vector3(x,1.53,-.013),Vector3(.406,.021,.426))
			m.cyl(TRIM,Vector3(x,1.446,-.048),.013,.402,10,Vector3.RIGHT)
			for y in [.244,.951,1.621]:
				m.box(TRIM,Vector3(x-.188,y,.215),Vector3(.04,.083,.012),0,Vector3(0,16,0))
				m.cyl(DARK,Vector3(x-.181,y,.222),.006,.01,6,Vector3.BACK)
			m.box(KRAFT,Vector3(x,.118,.027),Vector3(.246,.018,.169),0,Vector3(0,22,0))
			m.box(TRIM,Vector3(x+.196,.931,.199),Vector3(.027,.109,.035))
			continue
		var skin := BONE if variant==1 and j==0 else paint
		m.box(skin,Vector3(x,.957,.227),Vector3(.409,1.699,.024),.005)
		for y in [.281,1.591]:
			for k in 4:
				var p := Vector3(x,y-.033*k,.241)
				m.box(DARK,p,Vector3(.262,.015,.004))
				m.box(skin,p+Vector3(0,.006,.005),Vector3(.27,.012,.014),.002,Vector3(23,0,0))
		for y in [.244,.951,1.621]:
			m.cyl(DARK,Vector3(x-.197,y,.24),.009,.085,8)
		m.box(TRIM,Vector3(x,1.314,.242),Vector3(.131,.122,.008),.005)
		var latch := Vector3(x+.121,1.005,.242)
		m.box(DARK,latch,Vector3(.081,.249,.012),.006)
		for y in [-.05,.08]:
			m.cyl(TRIM,latch+Vector3(0,y,.014),.011,.026,10,Vector3.BACK)
		m.cyl(TRIM,latch+Vector3(0,.015,.025),.01,.15,12)
		m.cyl(TRIM,latch+Vector3(0,-.093,.011),.018,.012,12,Vector3.BACK)
		m.box(BLACK,latch+Vector3(0,-.093,.019),Vector3(.004,.019,.005))
		if j==variant:
			# A replaced name strip, torn at one corner.
			m.box(KRAFT,Vector3(x-.082,1.19,.242),Vector3(.131,.03,.004),0,Vector3(0,0,7))
		for k in 3:
			m.box(TRIM,Vector3(x-.113+.067*k,.131+.017*((k+j)%3),.241),Vector3(.04-.011*k,.004,.002),0,Vector3(0,0,6*k-9))

func _shelf(stock_kind: String, variant: int, raided: bool) -> void:
	# Perforated angle posts, crossed straps and folded shelf edges.
	for s in [-1,1]:
		for t in [-1,1]:
			var x: float = s*.943
			var z: float = t*.274
			m.box(DARK,Vector3(x,.022,z),Vector3(.062,.044,.052))
			m.box(TRIM,Vector3(x,1,z),Vector3(.046,2,.019))
			m.box(TRIM,Vector3(x+s*.017,1,z-t*.019),Vector3(.012,2,.048))
			if t>0:
				for j in 20:
					m.box(DARK,Vector3(x,.063+j*.097,.285),Vector3(.011,.029,.004))
		m.tube(DARK,Vector3(.929*s,.128,-.288),Vector3(-.929*s,1.905,-.288),.009,-1,5)
	for row in 5:
		var y := .144+row*.453
		m.box("pbr_steel_galvanised",Vector3(0,y-.018,0),Vector3(1.864,.036,.55),.004)
		m.box(SLATE,Vector3(0,y-.027,.28),Vector3(1.861,.054,.018))
		if row==4:
			continue
		for col in 4:
			var slot := (row*7+col*3+variant*5)%11
			if raided and row in [1,2]:
				# The easy-to-reach rows were picked first. One split
				# shipping carton still carries the inventory label.
				if row==1+variant%2 and col==1+variant%2:
					m.push_at(Vector3((col-1.5)*.45,y,.015),Vector3(0,9-variant*9,0))
					carton(m,paper,.69,6 if stock_kind=="clinic" else 5)
					m.pop()
				continue
			if slot in [1,4,7,9] or (row==3 and slot<6):
				continue
			var x := (col-1.5)*.45
			m.push_at(Vector3(x,y,-.026+.018*(slot%4)),Vector3(0,(slot%3-1)*5,0))
			_load(stock_kind,slot)
			m.pop()

# Open corrugated stock box. The cut seal follows the folded front flap.
static func carton(kit: MeshKit, ink: Paper, scale: float, label: int) -> void:
	kit.push_at(Vector3.ZERO,Vector3.ZERO,Vector3.ONE*scale)
	kit.box("pbr_paper_kraft@aged",Vector3(0,.007,0),Vector3(.48,.014,.36))
	for s in [-1,1]:
		kit.box(KRAFT,Vector3(s*.235,.154,0),Vector3(.01,.308,.36))
		kit.box(KRAFT,Vector3(0,.154,s*.175),Vector3(.46,.308,.01))
		kit.push_at(Vector3(s*.235,.306,0),Vector3(0,0,-s*(34+label*3)))
		kit.box("pbr_paper_kraft@aged",Vector3(0,.089,0),Vector3(.008,.18,.344))
		kit.pop()
		kit.push_at(Vector3(0,.306,s*.175),Vector3(s*(103 if s>0 else 46),0,0))
		kit.box(KRAFT,Vector3(0,.089,0),Vector3(.453,.18,.008))
		kit.box("pbr_paper_kraft@aged",Vector3(.063,.089,.005*s),Vector3(.057,.18,.003))
		kit.pop()
	kit.box("pbr_paper_kraft@aged",Vector3(.063,.154,.182),Vector3(.057,.308,.003))
	ink.sheet(kit.xform,Vector3(-.09,.14,.185),Vector2(.196,.092),12,label)
	kit.pop()

func _load(category: String, slot: int) -> void:
	if category=="linen":
		for n in (slot%4+1):
			var p := Vector3(.012*sin(n*2),.04+.078*n,0)
			m.box(CLOTH[slot%4],p,Vector3(.365,.08,.412),.024)
			m.box(PAGE,p+Vector3(.111,0,.207),Vector3(.044,.029,.004))
		return
	if category=="food" and slot%2==0:
		for k in (2+slot%4):
			var p := Vector3(-.106+(k%2)*.194,.082,-.106+floorf(k*.5)*.177)
			var tin := BONE if slot==0 else PAINT
			m.cyl(tin,p,.079,.157,16)
			m.cyl(KRAFT if slot%3 else SLATE,p,.08,.095,16)
			# Paper bands turn with the cans. Only the forward labels read.
			var face := m.xform*Transform3D(Basis(Vector3.UP,(k+slot)%3*PI/8-PI/8),p)
			paper.sheet(face,Vector3.BACK*.081,Vector2(.067,.035),12,1 if slot==6 else 0)
			for s in [-1,1]:
				m.cyl(TRIM,p+Vector3.UP*.077*s,.081,.01,16)
			m.cyl(TRIM,p+Vector3.UP*.079,.073,.003,16)
			m.cyl(DARK,p+Vector3(.025,.082,0),.012,.003,8)
		return
	if category=="cold" or (category=="clinic" and slot%2==0):
		var h := .176+.037*(slot%4)
		m.box("pbr_plastic_white",Vector3(0,h*.5,0),Vector3(.37,h,.413),.018)
		m.box(SLATE if category=="cold" else PAINT,Vector3(0,h,0),Vector3(.383,.032,.429),.009)
		m.box(DARK,Vector3(0,h-.049,.21),Vector3(.16,.033,.016),.006)
		paper.sheet(m.xform,Vector3(0,.064,.209),Vector2(.145,.067),12,4 if category=="cold" else 6)
		return
	if category=="service" and slot in [0,3,6]:
		for j in 2:
			var at := Vector3(.095*(j*2-1),.117,0)
			m.box(SLATE,at,Vector3(.164,.234,.215),.014)
			m.cyl(BLACK,at+Vector3(0,.132,0),.045,.047,10)
			paper.sheet(m.xform,at+Vector3.BACK*.11,Vector2(.128,.071),13,3)
		return
	var h := .173+.039*(slot%5)
	m.box(KRAFT,Vector3(0,h*.5,0),Vector3(.367,h,.383),.006)
	m.box("pbr_paper_kraft@aged",Vector3(0,h,0),Vector3(.38,.049,.39),.004)
	m.box(DARK,Vector3(.001,h-.049,.194),Vector3(.09,.019,.006),.003)
	var tag: int = {"food":slot%3,"clinic":6,"archive":7}.get(category,5)
	paper.sheet(m.xform,Vector3(-.058,h*.35,.195),Vector2(.177,.08),12,tag)

func _bookcase(variant: int, raided: bool) -> void:
	# Adjustable shelves sit on pegs inside a rebated back. Keep the
	# binders in order, with gaps where someone pulled a file.
	var veneer := OAK if variant>=2 else "pbr_wood_dark"
	m.box(veneer,Vector3(0,.944,-.156),Vector3(.98,1.873,.028))
	m.box(DARK,Vector3(0,.037,0),Vector3(.962,.074,.291))
	for s in [-1,1]:
		m.box(veneer,Vector3(.487*s,.95,0),Vector3(.026,1.9,.34),.003)
		for j in 14:
			m.cyl(DARK,Vector3(.473*s,.151+j*.126,.087),.005,.005,6,Vector3.RIGHT)
	for row in 6:
		var y := .092+.361*row
		m.box(veneer,Vector3(0,y-.011,0),Vector3(.95,.022,.336),.003)
		if row==5:
			break
		var seed := row*7+variant*3
		var side := 1 if seed%2 else -1
		if raided and row in [1,2,3]:
			if row!=2:
				for j in range(1+seed%3):
					m.box(KRAFT,Vector3(side*.27,y+.026+j*.052,.046),Vector3(.29,.052,.216),.003,Vector3(0,side*(9+j*4),0))
			continue
		if variant<2 and seed%3!=1:
			for j in (6+seed%7):
				if j==seed%8+2:
					continue
				var at := Vector3(side*(.432-.073*j),y+.161,-.009+.009*sin(seed+j))
				m.box(SLATE if (seed+j)%5 else PAINT,at,Vector3(.068,.322,.256),.004)
				m.box(PAGE,at+Vector3(0,.035,.129),Vector3(.046,.128,.005))
				_spine(at+Vector3(0,.035,.134),seed+j)
				m.cyl(DARK,at+Vector3(0,-.098,.13),.013,.006,10,Vector3.BACK)
			continue
		if seed%4==0:
			for j in (2+seed%3):
				var p := Vector3(.26*side,y+.029+.058*j,.015)
				m.box(KRAFT,p,Vector3(.294,.058,.215),.004,Vector3(0,6*sin(j),0))
			continue
		var used := .011
		for j in (8+seed%8):
			var w := .031+.008*((seed+j*3)%5)
			var h := .215+.016*((seed+j*7)%6)
			var at := Vector3(side*(.471-used-.5*w),y+.5*h,.012+.018*sin(seed+j))
			var cover: String = [PAINT,SLATE,KRAFT,DARK,BONE][(seed+j*j+j*2)%5]
			m.box(cover,at,Vector3(w,h,.217),.003)
			m.box(PAGE,at+Vector3(0,0,-.006),Vector3(w-.006,h+.001,.193))
			for k in 2:
				m.box(KRAFT,at+Vector3(0,.053+k*.012,.109),Vector3(w-.009,.004,.002))
			used += w+.002

func _spine(at: Vector3, label: int) -> void:
	var xf := m.xform*Transform3D(Basis(Vector3.BACK,PI*.5),at)
	paper.sheet(xf,Vector3.ZERO,Vector2(.102,.045),13,label%8)

func _transfer_bench(open: bool) -> void:
	# Open dispatch bench. A docket, handled transit box and roll of
	# sealing tape occupy the counter between the inspection stations.
	boxes.append([Vector3(0,.48,0),Vector3(2.4,.96,.8)])
	m.box(DARK,Vector3(0,.072,-.014),Vector3(2.28,.144,.692),.008)
	if open:
		m.box(DARK,Vector3(0,.517,-.373),Vector3(2.32,.784,.03))
		for j in 5:
			m.box(BONE,Vector3((j-2)*.579,.517,-.014),Vector3(.026,.784,.749),.006)
	else:
		m.box(BONE,Vector3(0,.517,-.014),Vector3(2.345,.784,.749),.014)
	m.box(TRIM,Vector3(0,.926,0),Vector3(2.4,.068,.798),.011)
	m.box(TRIM,Vector3(0,.999,-.383),Vector3(2.4,.101,.028),.006)
	for j in 4:
		var p := Vector3((j-1.5)*.579,.517,.365)
		if not open:
			m.box(DARK,p,Vector3(.579,.739,.018))
		for i in 3:
			var drawer := p+Vector3(0,.244-i*.244,.015)
			if open and ((j==2 and i==0) or (j==3 and i==1)):
				for side in [-1,1]:
					m.box(TRIM,drawer+Vector3(.267*side,-.046,-.32),Vector3(.019,.043,.618))
					m.box(DARK,drawer+Vector3(0,.116*side,-.37),Vector3(.56,.012,.739))
				continue
			m.box(BONE,drawer,Vector3(.573,.237,.021),.005)
			m.box(TRIM,drawer+Vector3(0,.057,.017),Vector3(.306,.031,.023),.004)
			m.box(DARK,drawer+Vector3(0,.043,.016),Vector3(.271,.014,.02))
	m.push_at(Vector3(-.569,.96,-.062),Vector3(0,6,0))
	if open:
		# Empty transit case, gasket and cut foam. The lid pivots on
		# the rear pin without hanging over the back of the worktop.
		m.box(SLATE,Vector3(0,.034,.041),Vector3(.641,.068,.36),.014)
		m.box(BLACK,Vector3(0,.076,.041),Vector3(.603,.022,.32))
		for s in [-1,1]:
			m.box(SLATE,Vector3(0,.167,.041+s*.169),Vector3(.641,.248,.022),.005)
			m.box(SLATE,Vector3(s*.309,.167,.041),Vector3(.023,.248,.32),.005)
			m.box(DARK,Vector3(.185*s,.142,.041),Vector3(.041,.117,.316))
		m.cyl(TRIM,Vector3(0,.286,-.139),.016,.559,12,Vector3.RIGHT)
		m.push_at(Vector3(0,.286,-.139),Vector3(-97,0,0))
		m.box(SLATE,Vector3(0,.033,.181),Vector3(.663,.066,.364),.014)
		m.box(BLACK,Vector3(0,-.004,.181),Vector3(.616,.014,.325),.005)
		for i in 6:
			m.box(DARK,Vector3(0,-.016,.062+i*.046),Vector3(.581,.018,.033),.006)
		m.pop()
	else:
		m.box(SLATE,Vector3(0,.152,0),Vector3(.641,.304,.442),.024)
		m.box(DARK,Vector3(0,.284,0),Vector3(.657,.024,.45),.006)
		m.box(SLATE,Vector3(0,.327,0),Vector3(.663,.068,.456),.014)
	for s in [-1,1]:
		m.box(TRIM,Vector3(s*.244,.268,.227),Vector3(.049,.104,.02),.004)
		m.box(DARK,Vector3(s*.244,.244,.239),Vector3(.036,.067,.014),.002)
		m.box(TRIM,Vector3(s*.108,.215,.243),Vector3(.017,.022,.046))
	m.box(BLACK,Vector3(0,.215,.266),Vector3(.231,.019,.022),.006)
	paper.sheet(m.xform,Vector3(-.124,.113,.224),Vector2(.211,.097),13,4)
	m.pop()
	_form(.238,.148,.96,-12,5)
	m.cyl(KRAFT,Vector3(.647,.987,-.078),.077,.054,20)
	m.cyl(PAGE,Vector3(.647,1.014,-.078),.041,.003,20)
	m.cyl(DARK,Vector3(.647,1.016,-.078),.035,.002,20)

func _cot(variant: int, searched: bool) -> void:
	# Tubular institutional frame, webbing below the mattress and a
	# washable cover. Some beds have been stripped for the last transfer.
	var frame := PAINT if variant%2 else BONE
	var color: String = CLOTH[variant%4]
	for s in [-1,1]:
		var x: float = s*.48
		m.box(frame,Vector3(x,.373,0),Vector3(.049,.088,1.984),.01)
		for end in [-1,1]:
			var z: float = end*.995
			var h := .98 if end<0 else .611
			m.cyl(frame,Vector3(x,h*.5,z),.026,h,12)
			m.cyl(DARK,Vector3(x,.027,z),.031,.054,12)
			m.cyl(TRIM,Vector3(x,.366,z+end*.026),.013,.009,8,Vector3.BACK)
			m.tube(frame,Vector3(x,h,z),Vector3(x-s*.051,h+.048,z),.026,-1,12)
		m.cyl(frame,Vector3(0,1.028 if s<0 else .659,s*.995),.026,.88,12,Vector3.RIGHT)
		for j in 5:
			var h := .618 if s<0 else .255
			m.cyl(frame,Vector3((j-2)*.166,.394+h*.5,s*.995),.012,h,8)
	for j in 10:
		m.box(DARK,Vector3(0,.37,j*.189-.85),Vector3(.938,.036,.101))
	m.box("pbr_fabric_white",Vector3(0,.489,0),Vector3(.928,.203,1.92),.053)
	for y in [.435,.552]:
		m.box("pbr_fabric_tan",Vector3(0,y,0),Vector3(.934,.011,1.922),.005)
	if searched:
		# Pillow shoved aside and covers bunched at the foot. Keep both
		# within the frame so the shared aisle still reads at a glance.
		var side := 1 if variant%2 else -1
		m.push_at(Vector3(.09*side,.59,-.46),Vector3(0,side*32,0))
		_quilt("pbr_fabric_white",.623,.357,.143,variant)
		m.pop()
		if variant%3==0:
			return
		m.push_at(Vector3(-side*.024,.59,.49),Vector3(0,-side*13,0))
		_quilt(color,.756,.599,.174,variant)
		m.pop()
		m.push_at(Vector3(side*.056,.684,.41),Vector3(0,side*21,0))
		_quilt(color,.71,.294,.132,variant+2)
		m.pop()
		return
	if variant!=4:
		m.push_at(Vector3((variant-2)*.031,.59,-.698),Vector3(0,(variant-2)*4,0))
		_quilt("pbr_fabric_white",.682,.39,.133,variant)
		m.pop()
	m.push_at(Vector3(0,.591,.91),Vector3(0,0,0))
	var length := [1.35,1.02,1.28,.43,.31,1.4][variant] as float
	m.push_at(Vector3(0,0,-length*.5))
	_quilt(color,.936,length,.079 if length>1 else .117,variant)
	m.pop()
	if length>1:
		m.push_at(Vector3(0,.047,-length+.072),Vector3(0,0,0))
		_quilt("pbr_fabric_white",.942,.16,.055,variant)
		m.pop()
	m.pop()
	if variant in [1,3,4]:
		m.push_at(Vector3(-.103,.59,-.314 if variant==1 else -.204),Vector3(0,variant*4-11,0))
		for i in (2 if variant==4 else 1):
			m.box("pbr_fabric_grey" if i else "pbr_fabric_tan",Vector3(0,.046+i*.09,0),Vector3(.407,.09,.309),.025)
		m.pop()

func _quilt(fabric: String, width: float, length: float, loft: float, seed: int) -> void:
	# Lofted centre, rolled seams and a slack diagonal fold at the top.
	var previous := []
	for j in 19:
		var row := []
		for i in 17:
			var u := (i-8)/8.0
			var v := (j-9)/9.0
			var fullness := sqrt(maxf(0,(1-pow(u,6))*(1-pow(v,6))))
			var ripple := sin(10*u+5*v+seed)*.095+sin(18*v-7*u)*.044
			var p := Vector3(u*width*.5,loft*(.16+fullness*(.84+ripple)),v*length*.5)
			p.z += minf(.03,length*.06)*sin(3*u+seed)*(1-v)*.5
			row.append(p)
			if i>0 and j>0:
				m.quad(fabric,previous[i-1],previous[i],p,row[i-1],Vector3.UP)
			if i>0 and j in [0,18]:
				var a: Vector3 = row[i-1]
				m.quad(fabric,a,p,p-Vector3.UP*loft*.16,a-Vector3.UP*loft*.16,Vector3.BACK*v)
			if j>0 and i in [0,16]:
				var a: Vector3 = previous[i]
				m.quad(fabric,a,p,p-Vector3.UP*loft*.16,a-Vector3.UP*loft*.16,Vector3.RIGHT*u)
		previous = row

# Task sets are built relative to the centre of the 1.4 m desktop.
func _form(x: float, z: float, y: float, angle: float, cell: int) -> void:
	m.push_at(Vector3(x,y,z),Vector3(0,angle,0))
	m.box(KRAFT,Vector3(0,.008,0),Vector3(.241,.016,.316),.004)
	m.box(PAGE,Vector3(0,.019,0),Vector3(.21,.01,.289))
	var facing := m.xform*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3.ZERO)
	paper.sheet(facing,Vector3(0,0,.026),Vector2(.21,.289),cell)
	m.box(TRIM,Vector3(0,.03,-.139),Vector3(.076,.012,.031),.004)
	m.tube(BLACK,Vector3(.121,.008,.069),Vector3(.172,.008,-.064),.006)
	m.pop()

func _pot(x: float, z: float) -> void:
	m.cyl(PAINT,Vector3(x,.061,z),.048,.122,16)
	m.cyl(DARK,Vector3(x,.124,z),.042,.004,16)
	for j in 5:
		var top := Vector3(x+.056*cos(j*2),.164+.026*sin(j*1.4),z+.05*sin(j*2))
		m.tube(OAK if j%2 else BLACK,Vector3(x,.11,z),top,.005)
		m.tube(OAK,top,top+Vector3.UP*.013,.005,.001)

func _writing() -> void:
	_form(-.021,.086,0,-8,7)
	_pot(.319,-.154)
	var base := Vector3(-.44,.019,-.172)
	m.tube(DARK,base-Vector3.UP*.019,base+Vector3.UP*.024,.119,.086,24)
	var elbow := base+Vector3(-.037,.252,0)
	var neck := base+Vector3(.224,.437,.074)
	for s in [-1,1]:
		var d: Vector3 = Vector3.BACK*.016*s
		m.tube(PAINT,base+d,elbow+d,.008)
		m.tube(PAINT,elbow+d,neck+d,.008)
	for pt in [elbow,neck]:
		m.cyl(TRIM,pt,.017,.055,12,Vector3.BACK)
	var rim := neck+Vector3(.037,-.105,.016)
	m.tube(PAINT,neck,rim,.046,.12,24)
	m.cyl(BONE,rim,.111,.012,24,(rim-neck).normalized())
	m.tube(BLACK,base,Vector3(-.586,.006,-.26),.005)
	boxes.append([base+Vector3(0,.129,0),Vector3(.156,.296,.153)])

func _index() -> void:
	_form(.316,.077,0,4,11)
	for i in 3:
		var y := .024+i*.106
		var p := Vector3(-.305,y,-.062)
		m.box(SLATE,p,Vector3(.477,.023,.353),.005)
		for s in [-1,1]:
			m.box(SLATE,p+Vector3(.232*s,.025,0),Vector3(.014,.06,.354))
		m.box(SLATE,p+Vector3(0,.023,-.17),Vector3(.477,.059,.016))
		m.box(KRAFT,p+Vector3(.018,.029,.017),Vector3(.367,.034,.28),.005)
		m.box(PAGE,p+Vector3(.016,.052,.021),Vector3(.344,.014,.26))
		m.box(TRIM,p+Vector3(0,0,.18),Vector3(.103,.035,.008))
	for s in [-1,1]:
		m.box(DARK,Vector3(-.305+s*.243,.142,-.114),Vector3(.017,.284,.164))
	boxes.append([Vector3(-.305,.15,-.062),Vector3(.494,.30,.35)])

func _handover() -> void:
	_form(-.238,.082,0,9,5)
	_pot(-.54,-.206)
	for j in 5:
		var cover := SLATE if j in [0,3] else KRAFT
		var p := Vector3(.186+j*.072,.162,-.116)
		m.box(cover,p,Vector3(.068,.324,.261),.005)
		m.box(PAGE,p+Vector3(0,.006,-.009),Vector3(.061,.316,.235))
		m.box(PAGE,p+Vector3(0,.045,.132),Vector3(.046,.143,.004))
		_spine(p+Vector3(0,.045,.137),j+4)
		m.cyl(DARK,p+Vector3(0,-.098,.133),.014,.006,10,Vector3.BACK)
	for x in [.142,.519]:
		m.box(DARK,Vector3(x,.099,-.129),Vector3(.009,.198,.163))
	boxes.append([Vector3(.33,.162,-.116),Vector3(.377,.324,.261)])

func _meter() -> void:
	_form(.38,.118,0,-5,6)
	var p := Vector3(-.211,.171,-.095)
	m.box(SLATE,p,Vector3(.647,.309,.361),.016)
	m.box(BONE,p+Vector3.BACK*.182,Vector3(.621,.291,.016),.008)
	m.box(DARK,p+Vector3(-.103,.026,.202),Vector3(.319,.178,.04),.016)
	m.box("pbr_plastic_green",p+Vector3(-.103,.026,.223),Vector3(.287,.146,.004))
	for x in [-.26,.26]:
		m.box(BLACK,p+Vector3(x,-.1565,0),Vector3(.044,.029,.29))
	for j in 6:
		var k := p+Vector3(.127+.103*(j%2),.084-floorf(j/2.0)*.085,.213)
		m.cyl(BLACK,k,.034,.048,14,Vector3.BACK)
		m.cyl(TRIM,k+Vector3.BACK*.023,.026,.008,14,Vector3.BACK)
	for j in 12:
		m.box(DARK,p+Vector3(.006*j-.27,.155,0),Vector3(.003,.004,.171))
	boxes.append([p,Vector3(.647,.326,.38)])
