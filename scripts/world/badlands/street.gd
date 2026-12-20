extends RefCounted
## Civic works. The same approved footprints feed the route bake and Godot.
const Finish := preload("res://scripts/world/badlands/finishes.gd")
const LIGHT := "pbr_concrete_light@weathered"
const SLAB := "pbr_concrete_grey@dirty"
const TOE := "pbr_concrete_dark@aged"
const EDGE := "pbr_steel_galvanised@weathered"
const BLACK := "pbr_metal_painted_black@weathered"
const RED := "pbr_metal_painted_red@damaged"
const OCHRE := "pbr_metal_painted_yellow@damaged"
const IVORY := "pbr_metal_painted_beige@weathered"
const CABLE := "pbr_rubber_black@dirty"
const BRASS := "pbr_steel_brass@aged"
const BLUE := "pbr_metal_painted_blue@weathered"
const WHITE := "pbr_metal_painted_white@weathered"
const WOOD := "pbr_wood_pine@silvered"
const BOARD := "pbr_planks_white@weathered"
const HOMES := ["Home","Cottage","Duplex","Trailer"]
var plants := {}
var zone: Node3D

func dress(host: Node3D, m: MeshKit, unit: Array, room: Dictionary, idx: int) -> void:
	zone = host.get_parent().get_parent()
	var data: Dictionary = room.approach
	var role := str(unit[1])
	var home := role in HOMES
	var active := int(unit[0])==0
	var hangar := role in ["Hangar","Maintenance"]
	var w := float(unit[5])
	var z := float(unit[6])*.5
	var h := float(unit[7])
	var gap := minf(w*.64,1.55 if home else (29.0 if hangar else (8.0 if h>=8 else 3.6)))
	var retail: bool = room.style in ["store","diner","archive"] and not active
	var camp := int(unit[0]) in [11,13]
	var load_bay: bool = hangar or room.style in ["motor","work","depot","plant","power","cold"]
	var district_sign := idx==0 or int(zone.plan.units[idx-1][0])!=int(unit[0]) or role=="Community hall"
	var rng := RandomNumberGenerator.new()
	rng.seed = idx*517+978
	m.push_at(Vector3(0,0,z))
	# A brushed-concrete border and compressible seam between the slab
	# and the building. Drain to the ends, clear at the door threshold.
	var reach := 1.74 if home else (2.45 if retail else 2.02)
	var exit_w := gap+.44
	for s: float in [-1,1]:
		var length := (w-exit_w)*.5
		var joints := maxi(1,ceili(length/2.55))
		for j in joints:
			var x := s*(exit_w*.5+(j+.5)*length/joints)
			m.box(LIGHT if j%4 else SLAB,Vector3(x,-.047,reach*.5),Vector3(length/joints-.014,.17,reach),.008)
		m.box(TOE,Vector3(s*(w+exit_w)*.25,-.021,reach+.065),Vector3(length,.18,.136),.024)
		m.box(BLACK,Vector3(s*(w+exit_w)*.25,.043,.135),Vector3(length,.014,.068))
		var x := s*(w*.5-.87)
		m.box(TOE,Vector3(x,.04,reach-.28),Vector3(.751,.014,.31))
		for j in 10:
			m.box(EDGE,Vector3(x+(j-4.5)*.072,.052,reach-.28),Vector3(.037,.022,.32),.004)
		Finish.mark(host,Vector3(x,.064,z+reach-.27),Vector3(1.28,.19,1.5),.2*s,.43)
	var n := ceili(data.length/1.67)
	for i in n:
		var run := float(data.length)/n
		m.box(SLAB if load_bay or i%3==0 else LIGHT,Vector3(0,-.048,run*(i+.5)),Vector3(exit_w-.018,.168,run-.012),.009)
	if load_bay:
		for s: float in [-1,1]:
			m.box(OCHRE,Vector3(s*(gap*.5-.25),.041,data.length*.5),Vector3(.118,.008,data.length-.15))
		_tire_marks(host,Vector3(0,.06,z+4.85),0,8.3)
	if (retail or camp) and h<8:
		_marquee(host,m,w,z,idx,role,camp)
	elif home:
		_house(host,m,w,h,z,idx)
	elif role=="Intake":
		_screen(m,w,h)
	elif not hangar:
		for s: float in [-1,1]:
			var b := s*(w*.5-.83)
			m.box(EDGE,Vector3(b,h*.5,.237),Vector3(.24,h,.197),.012)
			for i in ceili(h/1.4):
				m.box(BLACK,Vector3(b,.66+1.37*i,.341),Vector3(.222,.077,.043),.004)
	if load_bay and not hangar:
		var accent := [RED,BLUE,IVORY,OCHRE][idx%4] as String
		var ht := 5.08 if h>=8 else 3.47
		for side: float in [-1,1]:
			var x := side*(gap*.5+.42)
			m.box(BLACK,Vector3(x,ht*.5,.146),Vector3(.32,ht,.27),.018)
			m.box(accent,Vector3(x,ht*.5,.283),Vector3(.22,ht-.16,.034))
			for j in 4:
				m.box(WHITE,Vector3(x,.4+j*.24,.304),Vector3(.216,.103,.011),0,Vector3(0,0,side*16))
			m.box(EDGE,Vector3(x,ht-.36,.449),Vector3(.548,.117,.717),.013,Vector3(14,0,0))
			m.box("light_warm" if active else WHITE,Vector3(x,ht-.463,.625),Vector3(.479,.061,.32),.008,Vector3(14,0,0))
			if side==1:
				m.box(accent,Vector3(x+1.23,2.17,.17),Vector3(1.63,1.02,.14),.027)
				label(host,Vector3(x+1.23,2.17,z+.255),"%02d" % (idx%100),.73)
		if h>=8:
			# A folded, cantilevered dock shelter. Support it above the
			# shutter and outside the swept volume of the loading doors.
			m.box(EDGE,Vector3(0,4.986,1.74),Vector3(gap+1.52,.164,3.56),.023,Vector3(4,0,0))
			m.box(accent,Vector3(0,4.858,3.501),Vector3(gap+1.66,.24,.12),.011)
			for j in 8:
				var x := (gap+.78)*(float(j)/7-.5)
				m.box(BLACK,Vector3(x,4.863,1.72),Vector3(.069,.105,3.439),.006,Vector3(4,0,0))
				if j in [0,7]:
					m.tube(BLACK,Vector3(x,3.26,.277),Vector3(x,4.784,2.91),.071,.071,12)
	if not home and not active and (h>=8 or (not retail and not camp)) and not district_sign:
		var length := minf(w-.3,clampf(role.length()*.48,4.3,10.2))
		var ht := 3.45 if h<8 else 5.66
		m.box(BLACK,Vector3(0,ht,.35),Vector3(length,.71,.18),.018)
		label(host,Vector3(0,ht,z+.45),role.to_upper(),.43)
	if retail and data.length>=8:
		m.box("pbr_asphalt_worn@dirty",Vector3(0,-.06,6.56),Vector3(w+.5,.142,8.54),.01)
		for s: float in [-1,1]:
			var spots := floori((w*.5-gap*.5-1)/3.06)
			for j in spots+1:
				m.box(WHITE,Vector3(s*(gap*.5+1+j*3.06),.017,6.93),Vector3(.106,.022,4.75))
	for row: Array in data.plots:
		var p := Vector3(row[1],0,row[2])
		var at := p+Vector3.BACK*z
		var wide := float(row[3])
		var deep := float(row[4])
		m.push_at(p)
		match row[0]:
			"garden":
				_bed(m,host.transform*at,host.transform.basis,wide,deep,rng,home,active)
				body(host,at,wide,deep,.22)
			"bench":
				_bench(m,home)
				body(host,at,wide,.51,.56,"wood")
			"fence":
				_pickets(m,wide,rng,idx)
				body(host,at,wide,deep,.94,"wood")
			"lamp":
				_light(m,host,at,active or camp)
				body(host,at,wide,deep,4.39,"metal")
			"guard":
				m.cyl(TOE,Vector3(0,.064,0),.15,.22,16)
				m.cyl(OCHRE if not camp else RED,Vector3(0,.565,0),.113,.946,20)
				m.tube(EDGE,Vector3(0,1.038,0),Vector3(0,1.072,0),.114,.087,20)
				for y in [.78,.93]:
					m.cyl(WHITE,Vector3(0,y,0),.115,.062,20)
				body(host,at,.24,.24,1.07,"metal")
			"meter":
				feeder(host,m,at,idx,home)
				body(host,at,1.22,.68,1.48,"metal")
			"pallet":
				freight(m,idx+int(p.x))
				body(host,at,1.82,1.35,1.29,"wood")
		m.pop()
	m.pop()
	for species in plants:
		zone.get_node("BasinScrub").populate(species,plants[species])
	plants.clear()

static func body(host: Node3D, at: Vector3, w: float, d: float, height: float, material := "concrete") -> void:
	var collider := StaticBody3D.new()
	collider.set_meta("surface",material)
	collider.set_meta("thickness",minf(.22,d))
	collider.set_meta("pen_resist",16.0 if material=="wood" else 42.0)
	Zone.add_boxes(collider,[[at+Vector3.UP*(height*.5),Vector3(w,height,d)]],Transform3D.IDENTITY)
	host.add_child(collider)

static func label(host: Node3D, p: Vector3, title: String, cap: float, color := Color("f1e6cc")) -> void:
	var text := Label3D.new()
	text.text = title
	text.font_size = 64
	text.pixel_size = cap/64.0
	text.position = p
	text.shaded = true
	text.modulate = color
	text.double_sided = false
	text.outline_size = 0
	text.visibility_range_end = clampf(cap*260,15,130)
	host.add_child(text)

func _bed(m: MeshKit, at: Vector3, frame: Basis, w: float, d: float, rng: RandomNumberGenerator, home: bool, active: bool) -> void:
	var rim := "pbr_brick_dark@weathered" if home else SLAB
	m.box("pbr_gravel_brown@dirty",Vector3(0,.014,0),Vector3(w-.11,.267,d-.11),.039)
	for s: float in [-1,1]:
		m.box(rim,Vector3(0,.067,s*(d-.126)*.5),Vector3(w,.312,.126),.019)
		m.box(rim,Vector3(s*(w-.126)*.5,.067,0),Vector3(.126,.312,d-.25),.018)
	# Mulch, clumps of silver bursage and a few survivors on the drip line.
	for j in ceili(w*1.25):
		var x := rng.randf_range(-.39,.39)*w
		var z := rng.randf_range(-.27,.27)*d
		var kind := 4 if j%3==0 else (2 if j%2 else 5)
		_plant(kind,at+frame*Vector3(x,.138,z),rng.randf_range(.63,1.23),x)
	for j in ceili(w/2.3):
		var p := Vector3(w*((j+.5)/ceili(w/2.3)-.5),.132,rng.randf_range(-.13,.13)*d)
		_plant(3 if (j+int(at.x))%3==0 else 1,at+frame*p,rng.randf_range(.86,1.27),p.x)
	if home and w>5 and int(absf(at.x))%2==0:
		_plant(0,at+frame*Vector3(0,.123,.11),1.31,at.x)
	if active or home:
		m.cyl(CABLE,Vector3(0,.164,-d*.28),.015,w-.44,8,Vector3.RIGHT)

func _plant(k: int, p: Vector3, scale: float, angle: float) -> void:
	var c := cos(angle)*scale
	var s := sin(angle)*scale
	var a: PackedFloat32Array = plants.get(k,PackedFloat32Array())
	a.append_array(PackedFloat32Array([c,0,s,p.x,0,scale,0,p.y,-s,0,c,p.z]))
	plants[k] = a

func _pickets(m: MeshKit, width: float, rng: RandomNumberGenerator, idx: int) -> void:
	for y in [.28,.76]:
		m.box(WOOD,Vector3(0,y,-.04),Vector3(width,.083,.068),.004)
	for x in [-width*.49,0.0,width*.49]:
		m.box(WOOD,Vector3(x,.41,-.048),Vector3(.136,1.26,.12),.008)
	var n := floori(width/.237)
	for i in n:
		if i==(idx*19)%n or rng.randf()<.05:
			continue
		var x := ((i+.5)/n-.5)*width
		var a := rng.randf_range(-.015,.015)
		m.push_at(Vector3(x,0,.036),Vector3(0,0,rad_to_deg(a)))
		m.extrude(BOARD if rng.randf()>.15 else WOOD,PackedVector2Array([Vector2(-.086,.068),Vector2(.086,.068),Vector2(.086,.889),Vector2(.052,.941),Vector2(-.052,.941),Vector2(-.086,.889)]),.034)
		for y in [.28,.76]:
			m.cyl(BLACK,Vector3(0,y,.019),.009,.008,8,Vector3.BACK)
		m.pop()

static func _bench(m: MeshKit, home: bool) -> void:
	for s: float in [-1,1]:
		var x := s*.712
		m.box(BLACK,Vector3(x,.073,0),Vector3(.108,.063,.56),.008)
		m.tube(EDGE,Vector3(x,.08,.164),Vector3(x,.47,.21),.032,.032,12)
		m.tube(EDGE,Vector3(x,.08,-.124),Vector3(x,.94,-.281),.032,.032,12)
		m.box(BLACK,Vector3(x,.431,0),Vector3(.082,.049,.537),.004)
	for j in 5:
		m.box(WOOD,Vector3(0,.481,(j-2)*.102),Vector3(1.8,.042,.091),.006)
	for j in 3:
		m.box(WOOD if home else "pbr_wood_oak@weathered",Vector3(0,.645+.109*j,-.18-j*.02),Vector3(1.79,.095,.039),.004,Vector3(-10,0,0))
		for s: float in [-1,1]:
			m.cyl(EDGE,Vector3(.71*s,.645+.109*j,-.158-j*.02),.011,.014,10,Vector3.BACK)

static func _house(host: Node3D,m: MeshKit,w: float,h: float,z: float,idx: int) -> void:
	var beam := ["pbr_wood_dark@weathered",WOOD,"pbr_planks_green@weathered"][idx%3] as String
	# Timber rafter tails follow the rake of the roof instead of a flat band.
	var pitch := rad_to_deg(atan2(1.55,w*.5))
	for s: float in [-1,1]:
		m.box(beam,Vector3(w*.25*s,h+1.109,.574),Vector3(Vector2(w*.5,1.55).length()+.76,.26,.124),.01,Vector3(0,0,-s*pitch))
		for i in 7:
			var x := s*(i+.65)*w/14
			m.box(beam,Vector3(x,h+1.726-absf(x)*3.1/w,.354),Vector3(.134,.18,.732),.007)
		# Flashing and clamps under a return gutter. A broken shutter on
		# a boarded house leaves one strap behind on the rendered wall.
		m.cyl(EDGE,Vector3(s*(w*.5-.34),h*.5,.229),.065,h-.37,12)
		for y in [.37,1.81,h-.46]:
			m.box(beam,Vector3(s*(w*.5-.34),y,.118),Vector3(.153,.054,.237))
			m.cyl(BLACK,Vector3(s*(w*.5-.34),y,.229),.071,.04,12)
		Finish.mark(host,Vector3(s*(w*.5-.34),.86,z+.09),Vector3(.59,.33,1.68),0,.59,true)
	# The entry bulb is broken in the vacant block. Stranded cord and
	# ribbed porcelain holder sit behind the light cage.
	m.cyl(BLACK,Vector3(0,2.48,.64),.129,.098,16)
	m.tube(IVORY,Vector3(0,2.43,.64),Vector3(0,2.39,.64),.052,.037,16)
	m.sphere("pbr_glass_frosted@dirty",Vector3(0,2.345,.64),Vector3(.055,.069,.055),2)
	m.box("pbr_fabric_olive@weathered",Vector3(0,.048,.58),Vector3(1.1,.021,.651),.004,Vector3(0,-7,0))
	for i in 6:
		m.box("pbr_fabric_grey@dirty",Vector3(0,.061,.426+i*.068),Vector3(.85,.004,.018),0,Vector3(0,-7,0))

static func _screen(m: MeshKit,w: float,h: float) -> void:
	for s: float in [-1,1]:
		# The upper laboratory floor is shaded by pale ceramic fins. The
		# angle leaves the observation ribbon visible from an oblique view.
		m.box(BLACK,Vector3(s*19.4,8.31,.14),Vector3(14.8,3.18,.254))
		m.box("pbr_glass_green@aged",Vector3(s*19.4,8.28,.3),Vector3(14.66,2.88,.04))
		for y in [6.62,9.98]:
			m.box(EDGE,Vector3(s*19.46,y,.64),Vector3(14.82,.142,1.28),.015)
		for i in 21:
			m.box(WHITE if i>2 else BLUE,Vector3(s*(12.58+i*.69),8.31,.74),Vector3(.111,3.27,.79),.011,Vector3(0,s*38,0))
		m.box(WHITE,Vector3(s*(w*.5-.18),h*.5,.21),Vector3(.39,h,.41))

static func _marquee(host: Node3D,m: MeshKit,w: float,z: float,idx: int,role: String,camp: bool) -> void:
	var span := minf(w-.84,12.0 if camp else 20.0)
	var accent := (BLUE if role in ["Screening tent","Evacuation ward","Clinic","Post","Shops"] else RED)
	var y := 3.19
	m.box(BLACK,Vector3(0,y,.22),Vector3(span,.247,.406),.014)
	m.box("pbr_fabric_white@dirty" if camp else IVORY,Vector3(0,y,1.19),Vector3(span,.122,2.34),.013,Vector3(5,0,0))
	m.box(accent,Vector3(0,y-.134,2.36),Vector3(span+.1,.23,.117),.009)
	for i in ceili(span/2.16)+1:
		var x := (float(i)/ceili(span/2.16)-.5)*(span-.36)
		m.box(EDGE,Vector3(x,y-.114,1.145),Vector3(.071,.103,2.24),0,Vector3(5,0,0))
		if absf(x)>2.65:
			m.tube(EDGE,Vector3(x,2.32,.153),Vector3(x,y-.233,2.14),.047,.047,10)
			m.box(BLACK,Vector3(x,2.33,.088),Vector3(.18,.26,.207),.008)
	if role not in ["Fuel","Evacuation ward","Screening"] or (role=="Screening" and idx!=105):
		var title := role.to_upper()
		match role:
			"Screening tent": title = ["INTAKE   /   FAMILIES","INTAKE   /   MEDICAL","HAVEN   /   DEPARTURES"][idx-121]
			"Cafe": title = "CAFE   /   MESA"
			"Supermarket": title = "SUNDOWN   /   FOODS"
			"Diner": title = "LAST CHANCE   /   GRILL"
			"Holding": title = "WAITING   /   %02d" % (1+(idx-106)/2)
			"Screening": title = "SCREENING   /   %02d" % (1+(idx-105)/2)
			"Ambulance bay": title = "MEDICAL   TRANSPORT"
			"Market": title = "SUNDOWN   MARKET"
			"Shops": title = ["DRY GOODS","LIQUOR","SHOE REPAIR","HARDWARE"][idx%4]
			"Bakery": title = "MORNING   BREAD"
		m.box(BLACK,Vector3(0,3.61,1.98),Vector3(7.22,.89,.145),.013)
		m.box(accent,Vector3(0,3.625,2.056),Vector3(7.06,.736,.029))
		label(host,Vector3(0,3.62,z+2.081),title,.46)
		for x in [-2.6,2.6]:
			m.tube(EDGE,Vector3(x,3.62,1.91),Vector3(x,3.3,.41),.041,.041)

static func _light(m: MeshKit,host: Node3D,at: Vector3,lit: bool) -> void:
	m.cyl(TOE,Vector3(0,.204,0),.216,.49,16)
	m.tube(EDGE,Vector3(0,.414,0),Vector3(0,4.45,0),.097,.056,16)
	m.cyl(BLACK,Vector3(0,4.351,.484),.044,1.0,12,Vector3.BACK)
	m.tube(BLACK,Vector3(0,3.742,0),Vector3(0,4.345,.697),.024,.024,10)
	m.box(BLACK,Vector3(0,4.33,1.14),Vector3(.339,.121,.71),.024)
	m.box("light_warm" if lit else WHITE,Vector3(0,4.257,1.17),Vector3(.306,.052,.596),.016)
	if lit:
		Finish.lamp(host,at+Vector3(0,4.18,1.17),false,false,false)

static func feeder(host: Node3D,m: MeshKit,at: Vector3,index: int,home: bool) -> void:
	var paint := "pbr_metal_painted_green@weathered" if home else IVORY
	m.box(SLAB,Vector3(0,.007,0),Vector3(1.33,.28,.76),.023)
	m.box(BLACK,Vector3(0,.203,0),Vector3(1.172,.126,.593),.009)
	m.box(paint,Vector3(0,.87,-.04),Vector3(1.133,1.253,.478),.027)
	m.box(EDGE,Vector3(0,1.523,.015),Vector3(1.24,.071,.632),.012,Vector3(3,0,0))
	for s: float in [-1,1]:
		var x := s*.282
		m.box(BLACK,Vector3(x,.866,.209),Vector3(.559,1.192,.046),.008)
		m.box(paint,Vector3(x,.873,.241),Vector3(.541,1.162,.064),.012)
		for i in 8:
			m.box(BLACK,Vector3(x,.398+.041*i,.275),Vector3(.39,.022,.008))
			m.box(EDGE,Vector3(x,.415+.041*i,.287),Vector3(.4,.016,.038),.003,Vector3(33,0,0))
		for y in [.491,1.269]:
			m.cyl(EDGE,Vector3(s*.559,y,.243),.025,.151,10)
			m.cyl(BLACK,Vector3(s*.559,y,.243),.026,.022,10)
		m.box(EDGE,Vector3(s*.093,.944,.286),Vector3(.069,.229,.049),.008)
		m.cyl(BLACK,Vector3(s*.093,.993,.327),.029,.072,14,Vector3.BACK)
		m.box(BLACK,Vector3(s*.093,.943,.36),Vector3(.028,.129,.026),.004)
		m.cyl(EDGE,Vector3(.583*s,.578,-.069),.032,.923,12)
		m.tube(EDGE,Vector3(.583*s,1.032,-.069),Vector3(.536*s,1.09,-.069),.032,.032,12)
	m.cyl(BLACK,Vector3(-.304,1.157,.294),.146,.06,24,Vector3.BACK)
	m.cyl(WHITE,Vector3(-.304,1.157,.333),.127,.023,24,Vector3.BACK)
	var pivot := Vector3(-.304,1.157,.354)
	for j in 17:
		var line := Vector3.UP.rotated(Vector3.BACK,(j-8)*.249)
		m.tube(BLACK if j>2 else RED,pivot+line*.112,pivot+line*(.088 if j%4==0 else .098),.004,.004,6)
	m.cyl(BLACK,pivot,.018,.024,16,Vector3.BACK)
	m.tube(RED,pivot,pivot+Vector3.UP.rotated(Vector3.BACK,(index%7-3)*.34)*.089,.009,.004,8)
	label(host,at+pivot+Vector3(0,-.059,.004),"AMP",.027,Color("282621"))
	m.box(OCHRE,Vector3(.308,1.241,.277),Vector3(.344,.186,.013))
	label(host,at+Vector3(.308,1.241,.29),"CAUTION\nISOLATE",.054,Color("282621"))
	label(host,at+Vector3(.321,.911,.284),"SV   %03d" % (index+110),.051,Color("292b25"))

static func freight(m: MeshKit,idx: int) -> void:
	for x in [-.78,0,.78]:
		m.box(WOOD,Vector3(x,.098,0),Vector3(.117,.178,1.524),.006)
	for i in 9:
		m.box(WOOD,Vector3(0,.208,(i-4)*.166),Vector3(1.83,.05,.147),.004)
	for j in 3:
		for k in 2:
			if j==2 and k==idx%3:
				continue
			var p := Vector3((k-.5)*.814,.412+.362*j,0)
			m.box("pbr_paper_kraft@dirty",p,Vector3(.8,.355,1.29),.013)
			m.box("pbr_paper_offwhite@weathered",p+Vector3(.151,0,.649),Vector3(.186,.117,.012))
			for s: float in [-1,1]:
				m.box(BLACK,p+Vector3(.26*s,0,0),Vector3(.022,.362,1.298))

# A paired impression on the terrain, with edge scrub, intermittent tread
# blocks and the dust between them undisturbed. Projects onto sloping ground.
static var impression: Texture2D
static func _tire_marks(host: Node3D, p: Vector3, yaw: float, length: float) -> void:
	if not impression:
		var img := Image.create_empty(64,1024,false,Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 18537
		for j in 1024:
			var fade := smoothstep(0,201,j)*smoothstep(0,286,1024-j)
			for i in 64:
				var u := absf(i-31.5)/32.0
				var smudge := 1-smoothstep(.53,.99,u)
				var ridge := fmod(j+u*7,13)<7 and absf(u-.34)>.067
				var pressure := .67 if ridge else .16
				img.set_pixel(i,j,Color(.174,.124,.079,fade*smudge*rng.randf_range(.43,1.0)*pressure))
		img.generate_mipmaps()
		impression = ImageTexture.create_from_image(img)
	for side: float in [-1,1]:
		var decal := Decal.new()
		decal.texture_albedo = impression
		decal.size = Vector3(.402,.87,length)
		decal.position = p+Vector3.RIGHT.rotated(Vector3.UP,yaw)*(.913*side)
		decal.rotation.y = yaw
		decal.normal_fade = .64
		decal.cull_mask = 1044479
		decal.distance_fade_enabled = true
		decal.distance_fade_begin = 32
		host.add_child(decal)

static func roadside(root: Node3D, p: Vector3, data: Array, idx: int) -> Node3D:
	var node := Node3D.new()
	node.name = "RoadCrew%02d" % idx
	root.add_child(node)
	node.position = p+Vector3(data[1],0,data[2])
	var m := MeshKit.new()
	var height := 1.39
	var kit := []
	var base := Transform3D.IDENTITY
	match data[0]:
		"feeder":
			feeder(node,m,Vector3.ZERO,idx+211,false)
			# A length of stripped feeder cable trails back to the drum.
			var a := Vector3(.59,.31,.01)
			for i in range(1,29):
				var t := i/28.0
				var b := Vector3(.59+t*1.78,.038+.27*exp(-31*t),t*1.42+sin(t*9)*.19)
				m.tube(CABLE,a,b,.02,.02,10)
				a = b
			m.box(BLACK,Vector3(.202,1.616,.018),Vector3(.425,.116,.31),.012)
			m.box(OCHRE,Vector3(.202,1.691,.018),Vector3(.44,.035,.32),.007)
			for s: float in [-1,1]:
				m.box(EDGE,Vector3(.201+.122*s,1.666,.181),Vector3(.047,.067,.023),.004)
			base.origin = Vector3(-.314,1.582,.03)
			base.basis = Basis(Vector3.UP,-.26)
			m.push(base)
			m.box(WOOD,Vector3.ZERO,Vector3(.211,.015,.284),.004)
			m.box("pbr_paper_offwhite@aged",Vector3(0,.012,0),Vector3(.198,.009,.267))
			for j in 9:
				m.box("pbr_paper_ink@dirty",Vector3(-.015,.018,.012*j-.054),Vector3(.119,.003,.004))
			m.box(EDGE,Vector3(0,.028,-.118),Vector3(.077,.023,.034),.004)
			m.pop()
		"relief":
			height = .83
			# Cantilevered cloth shade over a folding aid table, with a
			# sagging seam and a folded waterproof valance on the sunny side.
			for s: float in [-1,1]:
				m.cyl(EDGE,Vector3(.94*s,1.178,-.46),.038,2.61,12)
				m.tube(EDGE,Vector3(.94*s,2.42,-.78),Vector3(.94*s,2.27,.91),.035,.035,10)
				m.tube(EDGE,Vector3(.94*s,1.67,-.46),Vector3(.94*s,2.28,.62),.026,.026,10)
				m.box("pbr_fabric_olive@dirty",Vector3(.968*s,.172,-.46),Vector3(.235,.374,.514),.052)
				for k in [-1,1]:
					m.tube(EDGE,Vector3(s*.68,0,k*.35),Vector3(s*.68,.797,-k*.35),.022,.022,10)
			var canvas := "pbr_fabric_white@weathered"
			m.box("pbr_fabric_tan@weathered",Vector3(0,1.55,-.526),Vector3(1.92,1.64,.039),.014)
			for k in 12:
				m.cyl(EDGE,Vector3((k-5.5)*.16,2.313,-.49),.024,.053,12,Vector3.BACK)
			m.box("pbr_plastic_grey@dirty",Vector3(.065,.158,.092),Vector3(.88,.336,.519),.028)
			for k in 6:
				var x := -.27+k*.137
				m.cyl(WHITE,Vector3(x,.376,.146),.059,.156,14)
				m.tube(WHITE,Vector3(x,.454,.146),Vector3(x,.496,.146),.059,.024,14)
				m.cyl(BLUE,Vector3(x,.509,.146),.025,.03,12)
			for k in 4:
				m.box(IVORY,Vector3(.061,.056+.064*k,.357),Vector3(.74,.024,.018),.005)
			for k in 5:
				m.box("pbr_paper_offwhite@dirty",Vector3(.32*k,.043,.74+.17*cos(k*1.7)),Vector3(.2,.006,.29),0,Vector3(0,k*53,0))
			for j in 16:
				var a := Vector3((j-8)*.13,2.48-.13*sin(PI*j/16.0),-.79)
				var b := Vector3((j-7)*.13,2.48-.13*sin(PI*(j+1)/16.0),-.79)
				var span := Vector3(0,-.143,1.74)
				m.quad(canvas,a,b,b+span,a+span,Vector3.UP)
				m.quad(canvas,a,b,b+span,a+span,Vector3.DOWN)
				m.quad(BLUE,a+span,b+span,b+span+Vector3.DOWN*.244,a+span+Vector3.DOWN*.244,Vector3.BACK)
			m.box(IVORY,Vector3(0,.793,.057),Vector3(1.83,.055,.77),.009)
			m.box(BLUE,Vector3(0,.574,.444),Vector3(1.68,.399,.027),.008)
			label(node,Vector3(0,.608,.467),"HAVEN    /    MOBILE AID",.103)
			m.box(BLUE,Vector3(0,1.817,-.435),Vector3(1.88,.47,.041))
			label(node,Vector3(0,1.82,-.405),"TRANSFER    +    WATER",.131)
			for i in 2:
				m.box("pbr_paper_kraft@weathered",Vector3(.327+i*.186,.928,.13),Vector3(.16,.213,.317),.005)
				m.box(WHITE,Vector3(.327+i*.186,.939,.291),Vector3(.12,.087,.009))
				m.box(RED,Vector3(.327+i*.186,.939,.299),Vector3(.051,.014,.007))
				m.box(RED,Vector3(.327+i*.186,.939,.299),Vector3(.014,.05,.007))
			for k in 4:
				m.push_at(Vector3(-.179+.083*k,.823+.004*k,.15),Vector3(0,17*k,0))
				m.box("pbr_paper_offwhite@dirty",Vector3.ZERO,Vector3(.201,.003,.251))
				m.pop()
			kit.append(["wash_bottle",Transform3D(Basis.IDENTITY,Vector3(-.621,.822,.094)),{"wear":"dirty","solid":false}])
			kit.append(["used_bandage_wrapper",Transform3D(Basis.IDENTITY,Vector3(-.395,.822,.19)),{"solid":false}])
		"survey":
			height = .86
			m.box(WOOD,Vector3(0,.798,0),Vector3(1.713,.093,.816),.007)
			for s: float in [-1,1]:
				for t: float in [-1,1]:
					m.tube(EDGE,Vector3(s*.612,-.067,t*.36),Vector3(s*.506,.784,-t*.32),.033,.033,12)
			m.box(IVORY,Vector3(.388,.963,0),Vector3(.624,.237,.454),.023)
			m.box(BLACK,Vector3(.389,.963,.226),Vector3(.529,.176,.026))
			for i in 3:
				m.cyl(EDGE,Vector3(.346+.105*i,.95,.266),.041,.063,14,Vector3.BACK)
			m.cyl(EDGE,Vector3(.597,1.55,-.113),.009,1.033)
			kit.append(["portable_radio",Transform3D(Basis.IDENTITY,Vector3(-.441,.846,-.015)),{"solid":false}])
		"salvage":
			freight(m,idx)
	var mesh := m.build_instance()
	mesh.visibility_range_end = 137
	mesh.set_instance_shader_parameter("floor_y",node.position.y)
	node.add_child(mesh)
	if not kit.is_empty():
		node.add_child(KitLib.merge(kit,node.position.y))
	body(node,Vector3.ZERO,data[3],data[4],height,"metal")
	Finish.mark(node,Vector3(0,.01,0),Vector3(4.61,.82,3.24),idx*.83,.7)
	_tire_marks(node,Vector3(3.38,0,1.47),1.64,13.74)
	if data.size()>5:
		_tire_marks(node,Vector3(.37,0,-3.73),1.57,12.5)
	return node
