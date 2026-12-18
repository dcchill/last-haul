extends RefCounted
## Working areas for Site 09, Haven, the wards and neighbourhood businesses.
## Positions are relative to the assembled prop, in metres from the room slab.
## The planner reserves all furniture footprints before the navigation bake.
const STEEL := "pbr_stainless_brushed@aged"
const BLACK := "pbr_metal_painted_black@aged"
const WHITE := "pbr_metal_painted_white@aged"
const BLUE := "pbr_metal_painted_blue@aged"
const RED := "pbr_metal_painted_red@weathered"
const EDGE := "pbr_steel_galvanised@aged"
const PAPER := "pbr_paper_offwhite@aged"
const INK := "pbr_paper_ink@aged"
const PLASTIC := "pbr_plastic_white@aged"
const COPPER := "pbr_steel_brass@weathered"
const DARK := "pbr_rubber_black@aged"
const STRIPE := "pbr_metal_painted_yellow@damaged"

var host: MapBuilding
var m: MeshKit
var items: Array
var role: String
var site: int
var h: float
var live: bool
var kit_options: Dictionary
var index: int

func place(building: MapBuilding, finish: MeshKit, fittings: Array, unit: Array, plan: Dictionary) -> void:
	role = unit[1]
	site = int(unit[0])
	index = int(plan.id.substr(1))
	if site not in [9,13] and plan.style not in ["lab","ward","screen","store","diner","cold","refuge"]:
		return
	host = building
	m = finish
	items = fittings
	h = float(plan.ceiling) - .04
	live = site == 0
	kit_options = {"wear":"aged" if live else "abandoned","solid":false,"lights":false}
	if role == "Intake":
		_portico(unit[6]*.5)
	if role == "Screening tent":
		_ridge(unit[5]-.88,unit[6]-.88)
	if role in ["Screening tent","Screening"]:
		var z := (float(unit[6])*.5-.49)*.55
		var water := z - (3.57 if role=="Screening tent" else 7.34)
		var task := "ARRIVALS   /   01"
		match index:
			121: task = "REGISTRATION   /   01"
			122: task = "MEDICAL   /   02"
			123: task = "DEPARTURES   /   03"
		if role == "Screening":
			task = "ARRIVALS   /   %02d" % (1+floori((index-105)*.5))
		_board(Vector3(3.96,2.54,z),task,BLUE,3.02,site==11)
		_board(Vector3(-3.83,2.43,water),"WATER    +    SUPPLIES",BLACK,3.02,site==11)
		_route(3.96,z+.79,3.57)
		_route(-3.83,water+.82,2.61)
		_kit("papers_caught_against_obstacles",2.49,.002,z+.58,41)
		_kit("flattened_drink_carrier",-3.78,.002,water+.44,-21)
		_lamp(Vector3(3.96,2.17,z+.28),"ffe4b9",1.8,5.55)
		_lamp(Vector3(-3.83,2.08,water+.29),"ffd8a8",1.45,4.8)
		_kit("folded_camp_chair",3.87,0,z-.58,16)
	if plan.style == "lab":
		_board(Vector3(4.28,2.62,-2.26),"ANALYSIS    /    B",BLUE)
		_route(4.28,-2.25,4.61)
	if plan.style == "store":
		_stores(unit[5]-.88,unit[6]-.88)
	var counts := {}
	for f: Array in plan.fittings:
		var key := String(f[0])
		var n := int(counts.get(key,0))
		counts[key] = n+1
		m.push_at(Vector3(f[1],0,f[2]),Vector3(0,f[3],0))
		match key:
			"kit_inst_partition_glazed_240_h334":
				# Closure above the stock transom sized to this room.
				m.box(WHITE,Vector3(0,(3.34+h)*.5,0),Vector3(2.396,h-3.34,.128))
				m.box(EDGE,Vector3(0,3.34,0),Vector3(2.399,.07,.174),.005)
				m.box(BLUE,Vector3(0,1.21,.077),Vector3(2.397,.055,.007))
			"lab_bench":
				_analysis(n)
			"lab_fume_hood","lab_fume_hood_damaged":
				_hood(n,key.ends_with("damaged"))
			"nurse_station","reception_desk":
				_reception(key=="nurse_station")
			"medical_cart":
				_kit("medication_tray" if live or n%2==0 else "specimen_bag_tray",.06,.949,.015,-2)
				if not live and n==0:
					_kit("discarded_disposable_glove",.21,.001,.47,-38)
					_kit("used_bandage_wrapper",-.14,.002,.44,19)
			"hospital_bed":
				_bed(n)
			"surgical_table","gurney_tipped","xray_unit":
				if plan.style == "ward":
					_exam(key)
			"scrub_sink":
				_scrub()
			"camp_table":
				if plan.style == "diner":
					_pass(n)
				else:
					_register(n,plan.style=="screen" and f[1]>0)
			"cot":
				_bedding(n)
			"bench":
				if role=="Day care" or (plan.style in ["screen","refuge"] and n%3==1):
					_kit("child_backpack",.377,.472,.028,11-n%4*4)
					if n%2==1:
						_form(Vector3(-.393,.472,.01),8,BLUE)
			"luggage_cart":
				_luggage(n)
			"metal_shelving":
				_stock(n)
			"pallet":
				if plan.style=="cold":
					_chilled(n)
			"store_shelf":
				if absf(f[2]) < 5 or n%4==0:
					_gondola(n)
			"checkout":
				_till(n,plan.style=="diner")
			"diner_booth","dining_table":
				if plan.style == "diner":
					_table(n,key=="diner_booth")
				elif role=="Day care":
					_drawing(n)
				elif plan.style=="refuge":
					_kit("camp_lantern",-.598,.765,.02,16)
					_lamp(Vector3(-.598,1.05,.024),"ffdb9f",1.37,5.95)
			"kitchen_counter":
				if plan.style=="diner":
					m.box("pbr_tile_cream@dirty",Vector3(0,1.08,-.346),Vector3(2.41,2.16,.085))
					_kit("coffee_maker",-.88,.925,-.09,7)
					_kit("chipped_ceramic_mug",-.53,.925,.17,-21)
					_kit("dish_rack",-.13,.925,-.04)
			"stove":
				_extractor()
			"office_desk":
				if role=="Cold store":
					_board(Vector3(0,2.42,0),"COLD    /    DISPATCH",BLUE,2.55,true)
					_route(0,.94,2.29)
					_lamp(Vector3(.09,2.04,.16),"f1fffe",1.93,6.11)
				if role=="Dispensary":
					_board(Vector3(0,2.41,0),"PRESCRIPTIONS",BLUE,2.81)
					_route(0,.94,2.29)
					_kit("analytical_balance",.176,.788,-.17)
					_kit("medication_tray",-.142,.788,.193)
					_form(Vector3(-.611,.788,.156),-8,RED)
					_lamp(Vector3(0,2.017,.21),"e9ffff",1.94,5.97)
				elif plan.style == "lab" and absf(f[2]+.44)<.01 and absf(f[1])<6:
					_inspection(f[1]<0)
				else:
					host.furnish("terminal",m.xform.translated_local(Vector3(0,.788,-.21)),false,kit_options.wear)
					_form(Vector3(-.49,.788,.16),-6,BLUE)
			"work_light_tripod":
				if site in [11,13] or plan.style in ["refuge","cold"]:
					_lamp(Vector3(0,1.62,.22),"ffd194",2.25,6.5)
			"decon_shower":
				m.cyl(EDGE,Vector3(.42,(2.28+h)*.5,-.53),.053,h-2.28,12)
				m.cyl(STEEL,Vector3(.42,2.49,-.53),.079,.081,16)
		m.pop()

func _kit(key: String,x: float,y: float,z: float,yaw := 0.0) -> void:
	items.append([key,m.xform*Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),Vector3(x,y,z)),kit_options])

func _lamp(point: Vector3,tint: String,power: float,reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = m.xform*point
	lamp.light_color = Color(tint)
	lamp.light_energy = power
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.18
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 21
	lamp.distance_fade_length = 9
	host.add_child(lamp)

func _type(point: Vector3,words: String,size: float) -> void:
	var label := Label3D.new()
	label.shaded = true
	label.double_sided = false
	label.modulate = Color("faedcd")
	label.outline_size = 0
	label.text = words
	label.font_size = 68
	label.pixel_size = size / label.font_size
	label.visibility_range_end = 38
	label.transform = m.xform.translated_local(point)
	host.add_child(label)

func _board(point: Vector3,words: String,color: String,width := 3.02,battery := false) -> void:
	# Hanger eyes seat in the upper channel. The lens runs under the lettering.
	for s: float in [-1,1]:
		var x := s*width*.385
		m.tube(EDGE,point+Vector3(x,.236,0),point+Vector3(x,h-point.y,0),.012)
		m.box(EDGE,point+Vector3(x,.254,0),Vector3(.13,.07,.086),.008)
		m.box(EDGE,point+Vector3(0,s*.217,0),Vector3(width+.045,.036,.124),.005)
	m.box(color,point,Vector3(width,.421,.098),.016)
	for s: float in [-1,1]:
		m.cyl(STEEL,point+Vector3(s*(width*.5-.064),0,.05),.015,.009,10,Vector3.BACK)
	_type(point+Vector3(0,.005,.053),words,minf(.214,width*1.38/words.length()))
	if battery:
		m.box(BLACK,point+Vector3(.24,-.128,-.119),Vector3(.37,.157,.144),.012)
		m.box("light_amber",point+Vector3(.246,-.129,-.195),Vector3(.076,.034,.015),.004)
		m.tube(DARK,point+Vector3(.21,-.125,-.163),point+Vector3(.192,-.23,-.028),.009)
	m.box("light_office" if live or site==13 or site==9 or battery else PLASTIC,point-Vector3.UP*.239,Vector3(width*.71,.017,.078),.004)

func _route(x: float,z: float,width: float) -> void:
	m.box(STRIPE,Vector3(x,.004,z),Vector3(width,.007,.064))
	for side: float in [-1,1]:
		m.box(STRIPE,Vector3(x+side*(width-.064)*.5,.004,z+.249),Vector3(.064,.007,.433))

func _form(at: Vector3,yaw: float,color: String) -> void:
	# Hardboard, folded spring clip, ruled transfer sheet and worn pen.
	m.push_at(at,Vector3(0,yaw,0))
	m.box("pbr_wood_dark@weathered",Vector3(0,.006,0),Vector3(.246,.012,.328),.004)
	m.box(PAPER,Vector3(0,.014,0),Vector3(.222,.004,.29))
	m.box(color,Vector3(0,.017,-.103),Vector3(.198,.002,.034))
	m.box(STEEL,Vector3(0,.021,-.14),Vector3(.117,.01,.04),.004)
	for i in 7:
		m.box(INK,Vector3(0,.017,-.065+.03*i),Vector3(.191,.002,.0022))
		if i < 5:
			m.box(INK,Vector3(-.044,.017,-.053+.03*i),Vector3(.053+.014*(i%3),.002,.005),0,Vector3(0,-6+i,0))
	var p := Vector3(.085,.024,.084)
	m.tube(BLACK,p,p+Vector3(-.091,0,-.093),.006)
	m.tube(STEEL,p,p+Vector3(.011,0,.011),.006,.001)
	m.pop()

func _inspection(scope: bool) -> void:
	# Paired links on the inspection lamp pivot about a clamped foot.
	var a := Vector3(-.787,.882,-.31)
	var b := Vector3(-.91,1.222,-.318)
	var c := Vector3(-.414,1.532,-.162)
	var d := Vector3(-.333,1.439,-.131)
	m.cyl(BLACK,Vector3(-.787,.801,-.31),.126,.026,22)
	m.cyl(EDGE,Vector3(-.787,.849,-.31),.034,.082,16)
	for p: Vector3 in [a,b,c]:
		m.cyl(EDGE,p,.037,.082,14,Vector3.BACK)
		m.cyl(BLACK,p,.021,.089,12,Vector3.BACK)
	for s: float in [-1,1]:
		var off := Vector3.BACK*.029*s
		m.tube(WHITE,a+off,b+off,.014)
		m.tube(WHITE,b+off,c+off,.014)
	m.tube(BLACK,a+Vector3.LEFT*.029,b+Vector3.LEFT*.042,.005)
	m.tube(BLACK,b+Vector3.LEFT*.042,c,.005)
	m.tube(BLACK,c,d,.045)
	var axis := (d-c).normalized()
	m.tube(BLUE,d,d+axis*.125,.052,.141,22)
	m.cyl(STEEL,d+axis*.126,.143,.017,22,axis)
	m.cyl("light_office",d+axis*.138,.135,.01,22,axis)
	_lamp(d+axis*.25,"e1fff5",.59,2.77)
	_kit("microscope" if scope else "analytical_balance",.118,.788,-.083,12)
	_kit("specimen_bag_tray",.614,.788,.132,-6)
	_kit("test_tube_rack",.597,.788,-.194)
	_form(Vector3(-.428,.788,.174),-12,BLUE)

func _analysis(n: int) -> void:
	# The original .945 m top has an integral scope, tray and specimen rack.
	# Frame the upper shelf and take both services up into the ceiling void.
	for side: float in [-1,1]:
		var x := 1.126*side
		m.box(STEEL,Vector3(x,(h+1.62)*.5,-.368),Vector3(.035,h-1.62,.052),.002)
		m.box(EDGE,Vector3(x,h-.04,-.368),Vector3(.14,.08,.15),.007)
		m.box(WHITE,Vector3(x,2.13,-.262),Vector3(.055,.077,.3),.003)
		m.box(EDGE,Vector3(x,1.774,-.32),Vector3(.031,.029,.275))
	m.box(BLUE,Vector3(0,2.179,-.258),Vector3(2.387,.088,.311),.009)
	m.box("light_cool" if site==9 and n%3!=1 else PLASTIC,Vector3(0,2.122,-.18),Vector3(2.07,.027,.11),.005)
	m.box(STEEL,Vector3(0,1.774,-.187),Vector3(2.26,.024,.018))
	_type(Vector3(-.75,2.177,-.098),"STATION    %02d" % (n+1),.063)
	m.box(WHITE,Vector3(0,1.408,-.343),Vector3(2.24,.141,.069),.005)
	for x: float in [-.87,-.57,.49,.82]:
		_kit("kit_inst_socket_009",x,1.36,-.308)
	if site==9 and n%3 == 0:
		_lamp(Vector3(0,1.94,.26),"e3ffef",.72,3.76)
	_kit("pipette_stand" if n%2==0 else "tip_box",-1.014,.945,.01,n*6)
	_kit("petri_stack" if n%3!=1 else "lab_timer",-.414,.945,-.06)
	_kit("wash_bottle",.59,.945,-.183)
	_form(Vector3(-.112,.945,.19),-8,BLUE)
	_kit("test_tube_rack" if n%2 else "vortex_mixer",-.37,1.62,-.35)
	_kit("tip_box" if n%2 else "petri_stack",.09,1.62,-.35)
	for k in 4:
		var x := .36+.159*k
		var y := .151+.034*((n+k)%3)
		m.push_at(Vector3(x,1.62,-.351))
		m.cyl(PLASTIC,Vector3(0,y*.5,0),.054,y,16)
		m.tube(PLASTIC,Vector3(0,y,0),Vector3(0,y+.026,0),.054,.031,16)
		m.cyl(BLUE if k!=2 else RED,Vector3(0,y+.039,0),.036,.027,16)
		m.cyl(PAPER,Vector3(0,.091,0),.055,.074,16)
		m.cyl(INK,Vector3(0,.114,0),.056,.008,16)
		m.pop()

func _hood(n: int,failed: bool) -> void:
	var duct := Vector3(0,(2.65+h)*.5,-.1)
	m.cyl(EDGE,duct,.146,h-2.65,24)
	for y in [2.654,h-.19]:
		m.cyl(STEEL,Vector3(0,y,-.1),.164,.062,24)
	m.box(RED if failed else BLUE,Vector3(0,2.407,.431),Vector3(1.33,.185,.026),.005)
	_type(Vector3(0,2.407,.45),"ISOLATED     /     09" if failed else "E  –  %02d" % (n+1),.111)
	_kit("petri_stack_disturbed" if failed else "petri_stack",-.46,.89,.025)
	_kit("tip_box" if n%3==1 else "test_tube_rack",.28,.89,-.16)
	if not failed:
		return
	# One failed transfer leaves a dry skin around the cabinet foot.
	# Restrict growth to this breach, not the clean aisles.
	_kit("discarded_disposable_glove",.45,.002,.99,26)
	_kit("warning_tape_in_debris",-.57,.002,.71,-51)
	m.box("light_amber",Vector3(.58,2.408,.451),Vector3(.088,.057,.02),.004)
	_lamp(Vector3(.52,2.31,.77),"ffb570",.75,3.5)
	# The broken sash still holds the two ends of its seal.
	for side: float in [-1,1]:
		var tab := Vector3(side*.505,1.282-side*.125,.441)
		m.push_at(tab,Vector3(0,0,-14))
		m.box(STRIPE,Vector3.ZERO,Vector3(.43,.077,.009),.003)
		for k in 4:
			m.box(BLACK,Vector3((k-1.5)*.1,0,.006),Vector3(.033,.077,.004),0,Vector3(0,0,-17))
		m.pop()
		m.quad(STRIPE,tab+Vector3(-side*.198,.052*side+.04,0),tab+Vector3(-side*.198,.052*side-.04,0),
			tab+Vector3(-side*.298,-.072,.084),tab+Vector3(-side*.287,.017,.074),Vector3.BACK)
	m.box(RED,Vector3(-.289,1.643,.418),Vector3(.765,.165,.033),.004)
	_type(Vector3(-.289,1.643,.435),"HOLD     /     09",.087)
	m.cyl("light_amber",Vector3(.714,1.65,.477),.013,.007,14,Vector3.BACK)
	var growth := "pbr_biological_dark@contaminated"
	var tissue := "pbr_biological_infected@contaminated"
	for j in 5:
		var edge := Vector3(-.37,1.01,.386)
		for k in 9:
			var point := Vector3(-.37+(j-1)*.034*k,1.01-.024*k+.009*sin(k+j),.386+.014*k)
			if k>3:
				point.y = .899+.003*sin(j+k)
				point.z = .416-.083*(k-3)
			m.tube(growth,edge,point,.023-k*.002,.021-k*.002,8)
			if k==1 or k==5:
				m.sphere(tissue,point,Vector3(.039,.033,.036))
			edge = point
	for j in 7:
		var prev := Vector3(-.18,.016,.31)
		for i in 8:
			var p := prev+Vector3((j-3)*.044+sin(j*1.7+i)*.042,0,.09+.05*sin(j+i))
			m.tube(growth,prev,p,.034-i*.004,.03-i*.004,8,false)
			if i==3:
				m.sphere(tissue,p,Vector3(.067,.045,.091))
			prev = p

func _drawing(n: int) -> void:
	# A half-coloured house and spilled wax crayons at the end of the table.
	m.push_at(Vector3(-.57,.765,.057),Vector3(0,-7+n*12,0))
	m.box(PAPER,Vector3(0,.002,0),Vector3(.241,.004,.293))
	var line := [Vector3(-.076,.005,.079),Vector3(-.076,.005,-.023),Vector3(-.012,.005,-.08),
		Vector3(.065,.005,-.019),Vector3(.063,.005,.083),Vector3(-.074,.005,.082)]
	for k in line.size()-1:
		m.tube(RED if k in [1,2] else BLUE,line[k],line[k+1],.0026)
	m.cyl(STRIPE,Vector3(.066,.005,-.094),.021,.002,18)
	m.box(BLUE,Vector3(.012,.005,.035),Vector3(.039,.002,.045))
	m.pop()
	for i in 3:
		var p := Vector3(.533+i*.06,.771,-.093+i*.058)
		var color: String = [RED,BLUE,STRIPE][i]
		var delta := Vector3(.04-i*.019,0,.068)
		m.tube(color,p,p+delta,.006)
		m.tube(color,p+delta,p+delta*1.133,.006,.002)
		m.tube(PAPER,p+delta*.14,p+delta*.63,.007)

func _chilled(n: int) -> void:
	# Short insulated boxes with a compression seal, draw latches and a
	# thermal label, strapped to their pallet for pickup.
	for i in 2:
		var x := .269 if i else -.269
		if i==0 and (n+index)%3==1:
			continue
		m.push_at(Vector3(x,.131,.04-.088*i))
		m.box(WHITE,Vector3(0,.153,0),Vector3(.486,.306,.731),.016)
		m.box(DARK,Vector3(0,.313,0),Vector3(.472,.014,.726),.005)
		m.box(PLASTIC,Vector3(0,.349,0),Vector3(.492,.058,.744),.015)
		for sign_x: float in [-.179,.179]:
			m.box(STEEL,Vector3(sign_x,.29,.373),Vector3(.031,.11,.024),.003)
			m.box(BLACK,Vector3(sign_x,.287,.39),Vector3(.038,.055,.012),.003)
		m.box(BLUE,Vector3(0,.166,.367),Vector3(.307,.107,.008),.003)
		_type(Vector3(0,.166,.373),"CHILLED",.057)
		m.box(BLUE,Vector3(-.128,.19,0),Vector3(.032,.385,.751),.002)
		m.box(PAPER,Vector3(.062,.38,.138),Vector3(.162,.004,.206))
		m.box(INK,Vector3(.062,.383,.084),Vector3(.119,.002,.026))
		m.pop()

func _reception(nurse: bool) -> void:
	# Work from the laminate, not the bound of the raised label on its lip.
	var y := 1.12 if nurse else 1.10
	var words := "CHECK   IN"
	match site:
		0: words = "WEST   /   CLINICAL"
		9: words = "ARRIVALS   /   09" if not nurse else "ISOLATION"
		13: words = "HAVEN   /   TRIAGE"
		11: words = "HOLDING   /   %02d" % (1+floori((index-106)*.5)) if role=="Holding" else "PROCESSING"
	if role=="Day care":
		words = "FAMILY    /    PICKUP"
	elif role=="Community hall":
		words = "CHECK    IN" if m.xform.origin.x<0 else "BED    ASSIGNMENTS"
	var accent := BLUE if site==9 else RED
	var backup := role in ["Day care","Community hall","Holding","Screening"]
	_board(Vector3(0,2.44,-.014),words,accent,3.02,backup)
	_route(0,.98,3.16)
	m.box(accent,Vector3(0,.792,.317),Vector3(1.95,.469,.117),.008)
	if (site==9 and not nurse) or site==13:
		# Only the weathered department name strip from the project print.
		# The written records remain exclusive to their lore furniture.
		var sign := Sprite3D.new()
		sign.texture = preload("res://assets/lore/props/bl_haven.png") if site==13 else preload("res://assets/lore/props/bl_site09.png")
		sign.region_enabled = true
		sign.region_rect = Rect2(9,681,1005,212)
		sign.pixel_size = .00186
		sign.shaded = true
		sign.double_sided = false
		sign.transform = m.xform.translated_local(Vector3(0,.792,.379))
		sign.visibility_range_end = 35
		host.add_child(sign)
	else:
		_type(Vector3(0,.792,.379),"MEDICAL   DESK" if nurse else "RECEPTION",.163)
	_kit("wristband_tray",-.82,y,.195,-4)
	_kit("portable_radio",-1.31,y,.167,-10)
	_form(Vector3(.49,y,.191),3,accent)
	_kit("chipped_ceramic_mug",1.34,y,.167,31)
	_kit("medication_tray" if nurse else "specimen_bag_tray",-.053,y,.199,3)
	if site==9 or live or site==13 or backup:
		_lamp(Vector3(.1,2.09,.16),"ffebce" if site==13 else "ecfff9",1.58,5.7)

func _bed(n: int) -> void:
	# A suspended head unit follows the bed footprint. No post in the walking lane.
	for s: float in [-1,1]:
		m.tube(EDGE,Vector3(.381*s,1.53,-.896),Vector3(.381*s,h,-.896),.02)
		m.box(STEEL,Vector3(.381*s,h-.04,-.896),Vector3(.155,.08,.155),.006)
	m.box(WHITE,Vector3(0,1.59,-.896),Vector3(.957,.21,.168),.019)
	m.box(BLUE if live or site==9 else RED,Vector3(-.293,1.59,-.809),Vector3(.314,.172,.018),.005)
	_type(Vector3(-.293,1.59,-.795),"%02d" % (n+1),.13)
	_kit("kit_inst_socket_009",-.03,1.546,-.81)
	for j in 3:
		m.cyl(STEEL,Vector3(.134+.108*j,1.59,-.793),.044,.046,14,Vector3.BACK)
		m.cyl(DARK,Vector3(.134+.108*j,1.59,-.77),.026,.012,12,Vector3.BACK)
	m.box("light_office" if live and n%2==0 else PLASTIC,Vector3(0,1.476,-.87),Vector3(.712,.034,.1),.008)
	if live and n%2==0:
		_lamp(Vector3(.12,1.357,-.531),"fff0d3",.62,2.8)
	if site==13 and n%4==0:
		_kit("child_backpack",-.11,.638,.515,13)
	elif site==9:
		_form(Vector3(.02,.64,.57),-5,RED)
	elif n%3==1:
		_kit("photo_frame",.04,.638,.45,-18)

func _exam(key: String) -> void:
	# Twin jointed arms. The Haven lamp was never brought back into service.
	var on := key=="surgical_table"
	var y := 2.32
	m.cyl(WHITE,Vector3(0,h-.085,0),.269,.17,24)
	m.cyl(STEEL,Vector3(0,(h+2.71)*.5,0),.062,h-2.71,16)
	for side: float in [-1,1]:
		var base := Vector3(0,2.83+.084*side,0)
		var elbow := Vector3(.19,base.y,.79*side)
		var head := Vector3(-.1,y+.086*side,.52*side)
		m.cyl(BLUE,base,.115,.106,16)
		m.tube(WHITE,base,elbow,.059,.062,12)
		m.cyl(EDGE,elbow,.099,.121,16)
		m.tube(WHITE,elbow,head,.044,.05,12)
		m.push_at(head,Vector3(14*side,0,-9))
		m.tube(WHITE,Vector3(0,-.088,0),Vector3(0,.02,0),.29,.12,28)
		m.cyl(EDGE,Vector3(0,-.107,0),.291,.045,28)
		m.cyl(BLACK,Vector3(0,-.135,0),.269,.019,28)
		for lens in 7:
			var a := TAU*lens/7.0
			m.cyl("light_panel" if on else PLASTIC,Vector3(.18*cos(a),-.147,.18*sin(a)),.064,.021,14)
		m.cyl(BLUE,Vector3(0,-.19,0),.03,.124,14)
		m.pop()
		if on:
			_lamp(head-Vector3.UP*.26,"f8fffa",1.28,3.72)
	if not on:
		_kit("used_bandage_wrapper",.24,.002,-.48,7)
		_kit("empty_blister_pack",.35,.001,-.74,31)
		if site==13:
			_kit("papers_caught_against_obstacles",.2,.001,.54,-15)
			_kit("child_backpack",-.52,0,.73,-11)

func _scrub() -> void:
	m.cyl(STEEL,Vector3(0,.33,.018),.039,.64,14)
	m.cyl(EDGE,Vector3(0,.03,.018),.085,.06,16)
	for s: float in [-1,1]:
		m.cyl(STEEL,Vector3(.29*s,.33,-.188),.019,.632,10)
		m.cyl(EDGE,Vector3(.29*s,.23,-.188),.042,.061,12)
	m.box(WHITE,Vector3(0,1.692,-.273),Vector3(1.12,.53,.034),.007)
	_kit("glove_dispenser",-.3,1.51,-.254)
	_kit("paper_towel_dispenser",.26,1.508,-.254)

func _register(n: int,checkin: bool) -> void:
	if checkin:
		m.box(BLUE,Vector3(0,.476,.34),Vector3(1.152,.394,.014),.004)
		var duties := ["01   FORMS","02   BANDS","03   PASS"]
		if index == 122:
			duties = ["01   FILES","02   TRIAGE","03   WARD"]
		elif index == 123:
			duties = ["01   BAGS","02   CLAIM","03   BUS"]
		_type(Vector3(0,.49,.353),duties[n%3],.125)
		match n%3:
			0:
				_form(Vector3(-.279,.7,.08),-4,BLUE)
				_form(Vector3(.175,.7,.11),13,RED)
				_kit("chipped_ceramic_mug",.394,.7,-.173,54)
			1:
				_form(Vector3(-.296,.7,.081),9,RED)
				_kit("medication_tray" if index==122 else "wristband_tray",.202,.7,.049,6)
				_kit("camp_lantern",.43,.7,-.201)
			2:
				_form(Vector3(.233,.7,.027),-12,BLUE)
				_kit("portable_radio",-.241,.7,-.177,-13)
				_kit("wristband_tray",-.244,.7,.143,-8)
	else:
		_kit("camp_lantern" if n%2 else "dry_bag",-.314,.7,-.064)
		m.box("pbr_paper_kraft@weathered",Vector3(.193,.831,-.007),Vector3(.489,.262,.419),.004)
		for j in 6:
			var x := .052+(j%3)*.14
			var z := -.102+floorf(j/3.0)*.184
			m.cyl("pbr_plastic_blue@dirty",Vector3(x,.977,z),.057,.118,14)
			m.tube("pbr_plastic_blue@dirty",Vector3(x,1.036,z),Vector3(x,1.081,z),.057,.027,14)
			m.cyl(PLASTIC,Vector3(x,1.091,z),.029,.022,14)
		m.box(BLUE,Vector3(.193,.84,.205),Vector3(.379,.12,.008))
		_type(Vector3(.193,.84,.213),"WATER",.083)

func _bedding(n: int) -> void:
	# Folded textile follows the return over the edge. A binding strip and two
	# stitching runs follow the same profile across the face.
	var cloth: String = ["pbr_fabric_blue@weathered","pbr_fabric_white@dirty","pbr_fabric_olive@aged"][n%3]
	var last := Vector3.ZERO
	for k in 23:
		var f := k/22.0
		var p := Vector3(-.302+.651*f,.531+.008*sin(f*9.5+n),.612)
		if f>.85:
			var a := (f-.85)/.15*PI*.5
			p.x = .251+.079*sin(a)
			p.y = .452+.079*cos(a)
		if k>0:
			for side: float in [-1,1]:
				var off := Vector3(.0,.033*side,.0)
				m.quad(cloth,last+off+Vector3.FORWARD*.179,last+off+Vector3.BACK*.179,
					p+off+Vector3.BACK*.179,p+off+Vector3.FORWARD*.179,Vector3.UP*side)
				off = Vector3(0,0,side*.179)
				m.quad(cloth,last+off+Vector3.UP*.033,last+off-Vector3.UP*.033,
					p+off-Vector3.UP*.033,p+off+Vector3.UP*.033,Vector3.BACK*side)
				var seam := off*.89+Vector3.UP*.034
				m.tube("pbr_fabric_tan@weathered",last+seam,p+seam,.004,.004,5,false)
		if k==0 or k==22:
			m.box(cloth,p,Vector3(.003,.066,.357))
		last = p
	if site in [11,13,1] and n%4==2:
		_kit("child_backpack",.03,.386,.04,29)
	if site==13 and n%3==1:
		_kit("discarded_disposable_glove",.3,.001,-.84)

func _luggage(n: int) -> void:
	_kit("dry_bag",-.248,.255,.003,9)
	_kit("child_backpack",.154,.255,.004,-12)
	m.box(PAPER,Vector3(.47,1.179,.281),Vector3(.159,.104,.009),.001,Vector3(0,0,7))
	m.box(RED,Vector3(.47,1.192,.287),Vector3(.129,.046,.005))
	_type(Vector3(.47,1.192,.292),"BUS   %02d" % (n+1),.026)

func _pass(n: int) -> void:
	# Folding tables support a removable stainless serving line with a
	# braced splash screen, tray return and two sizes of inset pan.
	m.box("pbr_metal_painted_beige@weathered",Vector3(0,.378,.344),Vector3(1.19,.647,.036),.006)
	m.box(RED,Vector3(0,.622,.365),Vector3(1.185,.061,.009))
	m.box(STEEL,Vector3(0,.745,0),Vector3(1.211,.09,.735),.009)
	for s: float in [-1,1]:
		m.tube(STEEL,Vector3(s*.556,.79,.21),Vector3(s*.556,1.41,.21),.02,.02,12)
		m.tube(STEEL,Vector3(s*.556,1.38,.21),Vector3(s*.556,1.52,-.155),.021,.021,12)
		m.cyl(EDGE,Vector3(s*.556,.802,.21),.042,.032,16)
		m.box(EDGE,Vector3(s*.274,.838,-.029),Vector3(.493,.095,.48),.017)
		m.box(BLACK,Vector3(s*.274,.89,-.029),Vector3(.442,.018,.429),.005)
		m.box(STEEL,Vector3(s*.274,.901,-.029),Vector3(.402,.015,.391),.005)
		if (n==1 and s<0) or n==3:
			for j in 6:
				m.tube(PLASTIC,Vector3(s*.274,.907+j*.027,-.024),Vector3(s*.274,.94+j*.027,-.024),.091,.139,20)
		else:
			m.box(STEEL,Vector3(s*.274,.942,-.029),Vector3(.117,.021,.029),.005)
			for j: float in [-1,1]:
				m.box(STEEL,Vector3(s*.274+j*.05,.92,-.029),Vector3(.017,.04,.029),.003)
	m.box("pbr_glass_clear@dirty",Vector3(0,1.455,.036),Vector3(1.153,.011,.407),0,Vector3(21,0,0))
	m.box(BLACK,Vector3(0,1.506,-.163),Vector3(1.18,.074,.116),.009)
	m.box("light_warm" if live or n==1 else PLASTIC,Vector3(0,1.465,-.163),Vector3(.964,.019,.09),.005)
	if n==1:
		_lamp(Vector3(0,1.32,.045),"ffc488",1.24,3.85)

func _extractor() -> void:
	m.box(EDGE,Vector3(0,(h+2.25)*.5,0),Vector3(.53,h-2.25,.53),.013)
	m.box(STEEL,Vector3(0,2.19,0),Vector3(1.26,.213,1.02),.024)
	m.box(DARK,Vector3(0,2.071,0),Vector3(1.19,.034,.89))
	for j in 13:
		m.box(EDGE,Vector3(-.526+.087*j,2.047,0),Vector3(.052,.027,.867),.003,Vector3(0,0,27))
	m.cyl(STEEL,Vector3(.169,1.013,.137),.135,.15,20)
	m.cyl(BLACK,Vector3(.169,1.097,.137),.141,.023,20)
	m.cyl(STEEL,Vector3(.169,1.112,.137),.129,.009,20)
	m.cyl(BLACK,Vector3(.169,1.135,.137),.028,.044,14)

func _table(n: int,booth: bool) -> void:
	# Spun enamel shades, rolled rims and an open center for the bulb.
	var y := 2.105 if booth else 2.234
	m.tube(BLACK,Vector3(0,y,0),Vector3(0,h,0),.009)
	m.cyl(EDGE,Vector3(0,h-.025,0),.083,.051,14)
	m.cyl(BLACK,Vector3(0,y,0),.055,.135,18)
	m.tube(RED,Vector3(0,y-.204,0),Vector3(0,y-.055,0),.224,.068,24,false)
	m.cyl(EDGE,Vector3(0,y-.21,0),.227,.022,24)
	m.cyl("light_warm" if live else PLASTIC,Vector3(0,y-.223,0),.19,.014,24)
	if live:
		_lamp(Vector3(0,y-.284,0),"ffdbab",.75,3.6)
	if not booth:
		_kit("chipped_ceramic_mug",-.626,.765,.042,33)
		_kit("scattered_plastic_cutlery",-.49,.765,-.23,-7)
	elif n%3==0:
		_kit("chipped_ceramic_mug",-.35,.765,.231,45)
		_kit("scattered_plastic_cutlery",.064,.766,-.19,-5)
	elif n%3==1:
		_kit("empty_blister_pack",.16,.765,-.172,23)
		_kit("torn_shipping_envelope",-.21,.766,.197,12)
	else:
		_kit("chipped_ceramic_mug",-.361,.765,.18,24)
		m.box("pbr_paper_kraft@dirty",Vector3(.09,.767,-.212),Vector3(.231,.004,.162),0,Vector3(0,17,0))

func _till(n: int,diner: bool) -> void:
	var title := "CHECKOUT     %02d" % (n+1)
	if diner:
		title = "WEST    /    MESS" if live else "HOT   PLATES   +   COFFEE"
	elif role=="Exchange":
		title = "WEST     /     RATIONS"
	elif role=="Fuel":
		title = "PUMPS    /    PAY HERE"
	elif role=="Shops":
		title = ["DRY GOODS","BOTTLE SHOP","SHOE REPAIR","TOOL DESK"][index%4]
	_board(Vector3(0,2.31,.0),title,RED,3.84 if diner else 2.5,not live and n==0)
	_route(0,1.01,2.18)
	if diner:
		_kit("chipped_ceramic_mug",-.31,.85,.092,39)
		_kit("scattered_plastic_cutlery",-.597,.851,-.052)
	elif role=="Shops":
		_form(Vector3(-.636,.851,.033),-7,RED)
		_special_order(index%4)
	else:
		_form(Vector3(-.636,.851,.033),-7,RED)
		for j in 3:
			var x := -.342+.155*j
			var z := -.107+.059*j
			m.cyl(RED if j!=1 else BLUE,Vector3(x,.925,z),.058,.15,22)
			for end in [.858,.991]:
				m.cyl(STEEL,Vector3(x,end,z),.061,.015,22)
			m.cyl(STEEL,Vector3(x,1,z),.054,.005,22)
			m.cyl(PAPER,Vector3(x,.927,z),.059,.047,22)
	if not live and n==0:
		_kit("papers_caught_against_obstacles",.66,.001,.57,17)
		_kit("torn_cardboard_packaging",-.71,.002,-.71,-29)
	if live or n==0:
		_lamp(Vector3(0,1.965,.28),"ffdfa4",1.45 if live else 2.08,5.72)

func _special_order(kind: int) -> void:
	for i in 3:
		var x := -.348+.143*i
		var z := -.105+.068*i
		match kind:
			0:
				# Fabric offcuts rolled round kraft cores.
				var cloth: String = ["pbr_fabric_olive@aged","pbr_fabric_white@dirty","pbr_fabric_blue@weathered"][i]
				m.cyl(cloth,Vector3(x,.987,z),.06,.269,18)
				m.cyl("pbr_paper_kraft@dirty",Vector3(x,1.122,z),.019,.012,16)
				m.cyl(PAPER,Vector3(x,1.055,z),.061,.056,18)
			1:
				m.cyl(BLACK,Vector3(x,.952,z),.049,.2,20)
				m.tube(BLACK,Vector3(x,1.052,z),Vector3(x,1.103,z),.049,.017,20)
				m.cyl(BLACK,Vector3(x,1.142,z),.017,.08,18)
				m.cyl(RED,Vector3(x,1.184,z),.02,.035,18)
				m.cyl(PAPER,Vector3(x,.964,z),.05,.099,20)
				m.cyl(COPPER,Vector3(x,.997,z),.051,.012,20)
			2:
				m.cyl(BLACK,Vector3(x,.866,z),.06,.031,22)
				m.cyl(STEEL,Vector3(x,.885,z),.061,.014,22)
				m.cyl("pbr_paper_kraft@dirty",Vector3(x,.894,z),.046,.006,22)
			3:
				m.cyl(EDGE,Vector3(x,.9,z),.035,.101,16)
				for j in 5:
					m.cyl(BLACK,Vector3(x,.861+j*.019,z),.041,.009,16)
				m.cyl(EDGE,Vector3(x,.962,z),.053,.023,8)

func _gondola(n: int) -> void:
	# Narrow channel ends carry price cards. Protect the bottom corner where
	# carts repeatedly scrape the enamel away. Keep the aisle side open.
	for side: float in [-1,1]:
		var x := 1.182*side
		for end: float in [-1,1]:
			m.box(EDGE,Vector3(x,.73,end*.418),Vector3(.043,1.45,.064),.004)
		m.box(DARK,Vector3(x,.089,0),Vector3(.067,.115,.879),.012)
		m.box(RED if n%3==0 else BLUE,Vector3(x,1.35,0),Vector3(.041,.209,.783),.006)
		m.box(EDGE,Vector3(x,1.461,0),Vector3(.055,.023,.855),.002)
		for row in [.17,.525,.895,1.259]:
			m.box(WHITE,Vector3(0,row,side*.446),Vector3(2.38,.054,.027),.003)
			for col in 4:
				if (col+n)%5!=0:
					m.box(PAPER,Vector3((col-1.5)*.54,row,side*.462),Vector3(.141,.043,.006))
					m.box(INK,Vector3((col-1.5)*.54,row,side*.466),Vector3(.095,.013,.003))

func _stock(n: int) -> void:
	# Measured tops of the five-tier steel rack. Low cartons protect dusty
	# linens. Vertical bands follow the packaging from front to lid.
	for j in 4:
		if not live and (j+n)%4==0:
			continue
		var y: float = [.13,.64,1.15,1.65][j]
		for side: float in [-1,1]:
			if side>0 and (j+n)%3==0:
				continue
			var x := side*.228
			var height := .227+.039*((j+n)%3)
			m.box("pbr_paper_kraft@dirty",Vector3(x,y+height*.5,0),Vector3(.417,height,.403),.006)
			m.box(PAPER,Vector3(x,y+height-.054,.204),Vector3(.283,.065,.006))
			m.box(INK,Vector3(x-.055,y+height-.053,.208),Vector3(.126,.022,.003))
			m.box(BLUE,Vector3(x+.168,y+height*.5,.004),Vector3(.028,height+.005,.411))

func _stores(w: float,d: float) -> void:
	var titles := ["DRY GOODS","HOUSEHOLD","PANTRY","DRINKS","GIFTS","BAKERY"]
	var rear := "CHILLED"
	if role=="Shops":
		match index%4:
			0:
				titles = ["LINENS","BLANKETS","APPAREL","FABRICS","YARN","THREAD"]
				rear = "ORDERS"
			1:
				titles = ["WINE","BEER","SPIRITS","MIXERS","ICE","SNACKS"]
			2:
				titles = ["LACES","SOLES","LEATHER","BOOTS","BELTS","POLISH"]
				rear = "REPAIRS"
			3:
				titles = ["TOOLS","PLUMBING","FITTINGS","PAINT","LIGHTING","CABLE"]
				rear = "PICKUP"
	elif role=="Fuel":
		titles = ["SERVICE","WATER","SNACKS","TRAVEL","CAR CARE","TOOLS"]
	for side: float in [-1,1]:
		var x := side*3.29
		var j := 0
		while absf(x)<w*.5-2:
			var idx := 2*j+(1 if side>0 else 0)
			var lit := j==0 and side<0
			_board(Vector3(x,2.46,3.32),"%02d      %s" % [j*2+(1 if side<0 else 2),titles[idx%titles.size()]],BLUE if j%2==0 else BLACK,2.13,lit and not live)
			if lit:
				_lamp(Vector3(x,2.07,3.32),"ffe7c4",1.76,5.26)
			j += 1
			x += side*4.2
		m.box(RED,Vector3(side*(w*.5-.045),2.678,-side*d*.29),Vector3(.092,.278,4.33),.009)
		for n in 3:
			m.push_at(Vector3(side*(w*.5-.103),2.68,-side*d*.29+(n-1)*1.37),Vector3(0,-side*90,0))
			_type(Vector3.ZERO,rear,.136)
			m.pop()
	if not live:
		_kit("crushed_food_tin",-2.482,.002,2.47,4)
		_kit("torn_cardboard_packaging",-2.621,.001,3.929,-55)
		_kit("empty_egg_carton",3.908,.001,.511,17)

func _ridge(w: float,d: float) -> void:
	# Bolted transverse hoops tension the canvas in the converted tent.
	for j in 7:
		var z := d*((j+.5)/7.0-.5)
		for side: float in [-1,1]:
			var x := (w*.5-.086)*side
			m.tube(EDGE,Vector3(x,0,z),Vector3(x,h-.739,z),.044,.044,12)
			m.tube(EDGE,Vector3(x,h-.739,z),Vector3(0,h-.34,z),.047,.047,12)
			m.tube(STEEL,Vector3(x,h-1.29,z),Vector3(x*.871,h-.696,z),.034,.034,10)
			m.cyl(BLUE,Vector3(x,h-.737,z),.086,.214,14)
			m.box(EDGE,Vector3(x,.025,z),Vector3(.157,.05,.219),.005)
		m.cyl(EDGE,Vector3(0,h-.343,z),.062,.239,12,Vector3.BACK)
	for side: float in [-1,1]:
		var x := (w*.5-.146)*side
		m.tube(EDGE,Vector3(x,h-.731,-d*.5),Vector3(x,h-.731,d*.5),.036)
		for j in 28:
			var z := d*(j/28.0-.5)
			var next := z+d/28.0
			var a := Vector3(x,h-.728,z)
			var b := Vector3(x,h-.728,next)
			var c := Vector3(side*(w*.5-.065),h-.045,next)
			var e := Vector3(side*(w*.5-.065),h-.045,z)
			m.quad("pbr_fabric_tan@weathered",a,b,c,e,Vector3.LEFT*side)
			m.tube("pbr_fabric_olive@aged",a,e,.01)
	m.tube(EDGE,Vector3(0,h-.34,-d*.5),Vector3(0,h-.34,d*.5),.048)

func _portico(front: float) -> void:
	# Shade skin and braced soffit bolt onto the surveyed concrete portal.
	# Keep the eight metre vehicle entrance open and the signage legible.
	var skin := MeshKit.new()
	skin.push_at(Vector3(0,-.04,front))
	skin.box(WHITE,Vector3(0,6.94,3.93),Vector3(21.26,.35,7.6),.023)
	skin.box(BLACK,Vector3(0,6.726,3.9),Vector3(20.14,.114,7.26),.01)
	skin.box(COPPER,Vector3(0,6.93,7.75),Vector3(21.44,.371,.124),.013)
	for j in 27:
		skin.box(EDGE,Vector3((j-13)*.74,6.634,4.02),Vector3(.083,.073,6.97))
	for side: float in [-1,1]:
		var x := side*11.0
		for y in [.28,2.01,6.21,8.26,9.89]:
			skin.box(EDGE,Vector3(x,y,3.873),Vector3(2.81,.147,.154),.01)
		for j in 10:
			skin.box(COPPER,Vector3(x+(j-4.5)*.282,5.06,3.999),Vector3(.107,9.914,.373),.007,Vector3(0,side*21,0))
		for j in 2:
			var anchor := Vector3(x-side*1.458,1.38+3.136*j,3.327)
			skin.box(EDGE,anchor,Vector3(.342,.62,.452),.011)
			skin.tube(WHITE,anchor,Vector3(side*(6.5+1.86*j),6.789,7.076),.193,.135,16)
			skin.tube(STEEL,Vector3(side*9.53,9.76,3.23),Vector3(side*(6.5+1.86*j),7.042,7.076),.041,.041,12)
		skin.box("light_office",Vector3(side*3.6,6.632,3.87),Vector3(.156,.089,6.7))
		for y in [6.68,9.99]:
			skin.box(WHITE,Vector3(side*19.71,y,.595),Vector3(14.64,.16,1.24),.012)
		for j in 27:
			skin.box(COPPER,Vector3(side*(12.91+j*.528),8.317,.801),Vector3(.092,3.246,.736),.009,Vector3(0,-side*36,0))
	skin.pop()
	var node := skin.build_instance()
	node.name = "Arrival shade"
	node.set_instance_shader_parameter("floor_y",host.position.y)
	node.visibility_range_end = 405
	node.visibility_range_end_margin = 25
	host.add_child(node)
	var body := StaticBody3D.new()
	body.set_meta("surface","metal")
	Zone.add_boxes(body,[[Vector3(0,6.852,front+3.93),Vector3(21.26,.452,7.6)]],Transform3D.IDENTITY)
	host.add_child(body)
