extends RefCounted
## River Bend. The glazing and chair plan are datums for these assemblies.
## Keep clear of the rigged fridge, cupboard fronts and till search.
const Domestic := preload("res://scripts/world/badlands/domestic.gd")
const Wear := preload("res://scripts/world/badlands/finishes.gd")
const STEEL := Domestic.STEEL
const DARK := Domestic.IRON
const GALV := "pbr_steel_galvanised@weathered"
const ENAMEL := "pbr_metal_painted_beige@weathered"
const RUBBER := Domestic.CORD
const RED := "pbr_metal_painted_red@weathered"
const SIDES := [-1.,1.]

# Full depth sloped roof on paired wall anchors. The ledger attaches above
# the lintel, the tie rods take uplift and the folded drip edge clears the sill.
static func sunshade(block, span: float, projection: float, front: bool) -> void:
	var m: MeshKit = block.m
	var tilt := Vector3(6,0,0)
	var depth := projection / cos(deg_to_rad(tilt.x))
	var fall := projection * tan(deg_to_rad(tilt.x))
	var edge := Vector3(0,-fall,projection)
	m.box(DARK,Vector3(0,-.041,.029),Vector3(span,.203,.084),.004)
	m.box(ENAMEL,edge*.5,Vector3(span,.062,depth),.004,tilt)
	block.solid(edge*.5,Vector3(span,.088,depth),tilt)
	m.box(block.trim,edge,Vector3(span+.032,.196,.083),.008)
	m.box(GALV,edge+Vector3(0,.093,.011),Vector3(span+.042,.031,.099),.003)
	m.box(ENAMEL,edge+Vector3(0,-.051,.045),Vector3(span-.061,.025,.012))
	var seams := ceili(span/.57)
	for i in seams+1:
		var at := edge*.5+Vector3(span*(float(i)/seams-.5),.04,0)
		m.box(GALV,at,Vector3(.019,.034,depth-.073),.002,tilt)
		if i%2==0 or i==seams:
			m.box(DARK,at-Vector3.UP*.113,Vector3(.051,.081,depth),.003,tilt)
	for side: float in SIDES:
		# The main sign sits above the inner end of each front canopy.
		var anchor := Vector3(side*(span*.5-.178),.655,.021)
		var lug := edge+Vector3(anchor.x,.065,-.088)
		m.box(DARK,anchor,Vector3(.133,.224,.066),.003)
		m.box(GALV,lug,Vector3(.077,.094,.115),.004)
		m.tube(GALV,anchor,lug,.018,.018,12)
		m.tube(DARK,anchor.lerp(lug,.21),anchor.lerp(lug,.30),.029,.029,10)
		for y in [-.072,.072]:
			m.cyl(GALV,anchor+Vector3(0,y,.039),.013,.017,6,Vector3.BACK)
		m.box(block.trim,edge*.5+Vector3(side*span*.5,-.017,0),Vector3(.04,.143,depth),.004,tilt)
	if front:
		# Narrow recessed lamps, unlit during abandonment.
		m.box(DARK,edge*.54-Vector3.UP*.137,Vector3(1.23,.059,.133),.006,tilt)
		m.box(ENAMEL,edge*.54-Vector3.UP*.165,Vector3(1.14,.021,.105),.004,tilt)
	else:
		# Open blades intercept low sun below the main overhang.
		for i in 3:
			var rail := edge+Vector3(0,-.176-i*.145,-.053)
			m.box(ENAMEL,rail,Vector3(span-.09,.027,.17),.004,Vector3(31,0,0))
		for side: float in SIDES:
			m.box(block.trim,edge+Vector3(side*(span*.5-.066),-.282,-.048),Vector3(.054,.465,.079),.003)

# Both leaves are secured open against the returns. Hinges and pulls stay
# outside the 1.62 m clear path between the stops.
static func entry(block, width: float, height: float, thickness: float) -> void:
	var m: MeshKit = block.m
	var span := width*.5-.073
	var rise := height-.109
	for s: float in SIDES:
		var jamb := Vector3(s*(width*.5-.039),.022,thickness*.5+.061)
		m.push_at(jamb,Vector3(0,90,0))
		m.push_at(Vector3(-span*.5,0,0))
		block.solid(Vector3(0,rise*.5,0),Vector3(span,rise,.056))
		for edge: float in SIDES:
			m.box(block.trim,Vector3(edge*(span*.5-.036),rise*.5,0),Vector3(.072,rise,.062),.004)
		m.box(block.trim,Vector3(0,.144,0),Vector3(span-.144,.288,.063),.003)
		m.box(block.trim,Vector3(0,rise-.055,0),Vector3(span-.144,.11,.063),.003)
		m.box(DARK,Vector3(0,1.041,0),Vector3(span-.144,.107,.068),.004)
		m.box(block.GLASS,Vector3(0,(rise+.178)*.5,0),Vector3(span-.144,rise-.398,.013))
		m.box(STEEL,Vector3(0,.13,-s*.033),Vector3(span-.071,.213,.009),.002)
		for y in [.18,1.09,rise-.16]:
			m.cyl(STEEL,Vector3(span*.5,y,.026*s),.017,.13,14)
		for t: float in SIDES:
			for x in [-.235,.235]:
				m.cyl(DARK,Vector3(x,1.04,t*.061),.022,.071,12,Vector3.BACK)
			m.cyl(STEEL,Vector3(0,1.04,t*.094),.019,.526,16,Vector3.RIGHT)
		m.pop()
		m.pop()
	m.box(RUBBER,Vector3(0,-.017,1.556),Vector3(1.641,.028,.967),.006)
	for i in 10:
		m.box(DARK,Vector3(0,-.002,1.203+i*.078),Vector3(1.582,.008,.031),.003)

# Supply drops on the service side, below the kitchen clerestory. Read in
# rear elevation, so positive local Z faces the alley.
static func meter(block) -> void:
	var m: MeshKit = block.m
	var base := Vector3(3.47-block.a,0,-block.b-.165)
	m.push_at(base,Vector3(0,180,0))
	var body := Vector3(0,1.094,.174)
	m.box(DARK,body-Vector3.BACK*.134,Vector3(.368,.361,.095),.014)
	m.box(GALV,body,Vector3(.349,.334,.206),.034)
	m.box(ENAMEL,body+Vector3(0,.057,.107),Vector3(.272,.135,.053),.009)
	m.box(DARK,body+Vector3(0,.058,.135),Vector3(.228,.085,.014),.004)
	for i in 4:
		var dial := body+Vector3(-.079+i*.052,.055,.145)
		m.cyl(ENAMEL,dial,.021,.011,14,Vector3.BACK)
		m.tube(DARK,dial+Vector3.BACK*.006,dial+Vector3(.015*cos(i*3.7),.015*sin(i*3.7),.006),.002)
	for s: float in SIDES:
		var x := s*.512
		var turn := Vector3(x,1.517,.153)
		m.tube(GALV,turn,Vector3(x,.517 if s>0 else -block.layout.rear_drop-.94,.153),.026,.026,14)
		m.tube(GALV,turn,Vector3(s*.108,1.517,.153),.023,.023,12)
		m.tube(GALV,Vector3(s*.108,1.517,.153),Vector3(s*.108,1.23,.153),.021,.021,12)
		for k in [s*.108,x]:
			m.sphere(GALV,Vector3(k,1.517,.153),Vector3.ONE*.038)
			m.cyl(DARK,Vector3(k,1.367,.153),.033,.085,8)
		for y in [.68,1.239]:
			m.box(DARK,Vector3(x,y,.071),Vector3(.063,.044,.153),.004)
			m.cyl(GALV,Vector3(x,y,.153),.033,.043,10)
	m.tube(GALV,Vector3(.512,.516,.153),Vector3(.512,.516,-.055),.027,.027,12)
	m.cyl(GALV,Vector3(.512,.516,.019),.071,.041,18,Vector3.BACK)
	m.cyl(ENAMEL,Vector3(-.512,1.016,.17),.096,.111,24,Vector3.BACK)
	m.box(RED,Vector3(-.453,.872,.203),Vector3(.16,.027,.022),.005)
	m.cyl(DARK,Vector3(-.512,.872,.179),.033,.064,8,Vector3.BACK)
	block.solid(Vector3(0,1.084,.15),Vector3(.344,.333,.247))
	m.pop()
	Wear.mark(block,base+Vector3(0,.514,0),Vector3(.655,.271,.964),PI,.52,true)

# Reuse the three planned chair footprints. Seat top 716 mm, counter top
# 1025 mm, foot ring 274 mm. No search, additional seat or nav obstacle.
static func stool(block, house: Domestic) -> void:
	var m := house.m
	var cover := house.CLAY if house.story%2 else house.SAGE
	var pivot := Vector3.UP*.274
	house._turned(STEEL,Vector3.ZERO,[
		Vector2(.191,.003),Vector2(.191,.024),Vector2(.174,.047),
		Vector2(.086,.066),Vector2(.069,.084),Vector2(.053,.119),
		Vector2(.053,.566),Vector2(.069,.589),Vector2(.173,.616),Vector2(.194,.626),
		Vector2(.194,.648),Vector2(.184,.655)])
	m.cyl(RUBBER,Vector3.UP*.003,.195,.006,28)
	m.cyl(DARK,Vector3.UP*.648,.183,.014,28)
	house._turned(cover,Vector3.ZERO,[
		Vector2(.179,.647),Vector2(.198,.653),Vector2(.207,.673),
		Vector2(.205,.692),Vector2(.193,.705),Vector2(.168,.712),
		Vector2(.087,.718),Vector2(.002,.716)])
	house._turned(house.CANVAS,Vector3.ZERO,[Vector2(.2,.656),Vector2(.204,.661),Vector2(.204,.665),Vector2(.202,.669)])
	house._turned(STEEL,pivot,[Vector2(.186,-.012),Vector2(.196,-.008),Vector2(.199,0),
		Vector2(.196,.008),Vector2(.186,.012),Vector2(.176,.008),Vector2(.173,0),
		Vector2(.176,-.008),Vector2(.186,-.012)])
	for i in 4:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,PI*(.25+i*.5))
		m.tube(STEEL,pivot+axis*.048,pivot+axis*.185,.011,.011,10)
		m.cyl(DARK,axis*.158+Vector3.UP*.049,.011,.017,6)
	var body := block.get_node_or_null("CounterStools") as StaticBody3D
	if not body:
		body = StaticBody3D.new()
		body.name = "CounterStools"
		body.collision_mask = 0
		body.set_meta("surface","metal")
		body.set_meta("pen_resist",3.0)
		body.set_meta("thickness",.05)
		block.add_child(body)
	var seat := CylinderShape3D.new()
	seat.radius = .207
	seat.height = .718
	var collider := CollisionShape3D.new()
	collider.shape = seat
	collider.transform = m.xform.translated_local(Vector3.UP*.359)
	body.add_child(collider)
	Wear.mark(block,m.xform.origin+Vector3.UP*.013,Vector3(.649,.118,.718),.867,.58)

# A 1960s four-place table. The two cast feet carry a pair of pressed
# mounting plates. The rolled metal band follows the laminate's corner
# radius, with the flutes proud of the vulnerable edges.
static func four_top() -> Mesh:
	var house := Domestic.new()
	var m := MeshKit.new()
	house.m = m
	for side: float in SIDES:
		var foot := Vector3(side*.41,0,0)
		house._turned(STEEL,foot,[Vector2(.251,0),Vector2(.256,.011),Vector2(.255,.026),
			Vector2(.243,.036),Vector2(.116,.057),Vector2(.084,.073),Vector2(.063,.091),
			Vector2(.058,.117),Vector2(.053,.12),Vector2(.053,.621),Vector2(.062,.624),
			Vector2(.064,.655),Vector2(.121,.682),Vector2(.136,.687),Vector2(.136,.699)])
		house._turned(RUBBER,foot,[Vector2(.253,.002),Vector2(.258,.005),Vector2(.257,.013)])
		for y in [.112,.627]:
			m.cyl(DARK,foot+Vector3.UP*y,.06,.006,28)
		m.box(DARK,foot+Vector3.UP*.705,Vector3(.46,.014,.445),.006)
	m.box(house.BROWN,Vector3(0,.717,0),Vector3(1.475,.02,.716),.008)
	var ring := []
	# Profile entries are radius from the corner center and height.
	for section: Vector2 in [Vector2(.069,.712),Vector2(.078,.719),
			Vector2(.082,.725),Vector2(.079,.729),Vector2(.082,.733),
			Vector2(.079,.737),Vector2(.082,.741),Vector2(.079,.745),
			Vector2(.082,.749),Vector2(.079,.755),Vector2(.076,.757),Vector2(.073,.765)]:
		var arc := []
		for corner in 4:
			var x := .717 if corner in [0,3] else -.717
			var z := .348 if corner in [0,1] else -.348
			for i in 8:
				var angle := PI*.5*(corner+i/7.)
				arc.append(Vector3(x+section.x*cos(angle),section.y,z+section.x*sin(angle)))
		if ring.is_empty():
			m.poly(DARK,arc,Vector3.DOWN)
		else:
			for j in arc.size():
				var outward: Vector3 = (arc[j]-arc[j-1]).cross(Vector3.DOWN)
				m.quad(STEEL,ring[j-1],ring[j],arc[j],arc[j-1],outward)
		ring = arc
	m.poly("pbr_plastic_white@aged",ring,Vector3.UP)
	return m.build()

# Stack the returned dishes on the kitchen side, leaving room for hot plates
# on the sill. Both top levels tie to the same pair of steel wall brackets.
static func pass_shelf(block, house: Domestic, fittings) -> void:
	var m := house.m
	m.push_at(Vector3(2.43-block.a,0,-1.51))
	m.box(STEEL,Vector3(0,.99,-.119),Vector3(2.42,.068,1.152),.012)
	block.solid(Vector3(0,.99,-.119),Vector3(2.42,.068,1.152))
	m.box(block.trim,Vector3(0,.978,.456),Vector3(2.422,.077,.028),.006)
	m.cyl(STEEL,Vector3(0,1.007,.472),.012,2.41,16,Vector3.RIGHT)
	for side: float in SIDES:
		for end: float in SIDES:
			var shoe := Vector3(side*.916,.723,end*.103)
			m.box(DARK,shoe,Vector3(.091,.467,.043),.004)
			m.tube(STEEL,shoe-Vector3.UP*.139,Vector3(shoe.x,.957,.403 if end>0 else -.63),.019,.019,12)
			for y in [.537,.826]:
				m.cyl(STEEL,Vector3(shoe.x,y,shoe.z*1.24),.016,.022,8,Vector3.BACK)
		var count: int = 2 if side>0 else (3+block.serial%4)
		for k in count:
			var plate := Vector3(side*.836+sin(k)*.005,1.024+k*.018,-.473)
			house._turned(house.BISQUE,plate,[Vector2(.074,0),Vector2(.08,.009),
				Vector2(.132,.025),Vector2(.133,.031),Vector2(.112,.03),Vector2(.089,.018),Vector2(.002,.015)])
	# The opening has a raised sill. Keep the return rack entirely on
	# the kitchen shelf and the takeaway order clear of the heat strip.
	fittings.cafe("cruet",Vector3(-.95,1.024,.266),1.51)
	fittings.cafe("napkins",Vector3(.875,1.024,.264),1.77)
	fittings.cafe("counter_stock",Vector3(.467,1.024,.269),-.04)
	fittings.cafe("closed_menu",Vector3(-.233,1.024,.28),.135)
	fittings.cafe("dish_drain",Vector3(-.211,1.024,-.447),-.075)
	m.pop()

static func prep(block, house: Domestic) -> void:
	var m := house.m
	var a: float = block.a
	var b: float = block.b
	# Cover only the washable work zone. The steel upstand meets the
	# high window sill and stops short of the through route.
	var at := Vector3(2.68-a,0,.16-b)
	m.push_at(at)
	m.box(house.TEAL,Vector3(0,1.085,.023),Vector3(2.42,2.166,.044))
	m.box(STEEL,Vector3(0,2.144,.123),Vector3(2.441,.051,.254),.004)
	m.box(DARK,Vector3(0,1.387,.202),Vector3(2.393,.041,.126),.004)
	m.box("light_warm",Vector3(0,1.364,.206),Vector3(2.208,.009,.09),.003)
	# The coffee maker is already on the counter in the town plan.
	house._item("kit_inst_socket_009",house._at(.936,1.234,.076))
	house._path(RUBBER,[Vector3(.946,.974,.216),Vector3(1.121,1.01,.159),
		Vector3(1.113,1.102,.14),Vector3(.941,1.218,.114),Vector3(.941,1.221,.069)],.005)
	m.pop()
	# Stainless bars, grease trap, stocked pans and supply elbows under
	# the existing extraction hood, kept away from the refrigerator leaf.
	m.push_at(Vector3(.83-a,0,-3.151))
	m.box(STEEL,Vector3(-.551,.777,0),Vector3(.113,1.55,1.377),.005)
	m.cyl(STEEL,Vector3(-.466,1.765,0),.019,1.189,14,Vector3.BACK)
	for s: float in SIDES:
		m.cyl(DARK,Vector3(-.549,1.765,s*.541),.021,.188,14,Vector3.RIGHT)
		m.cyl(DARK,Vector3(-.462,1.756,s*.351),.026,.021,12,Vector3.BACK)
		m.cyl(STEEL,Vector3(-.441,1.641,s*.351),.013,.257,12)
		m.cyl(RUBBER,Vector3(-.441,1.686,s*.351),.022,.161,12)
		m.cyl(DARK,Vector3(-.421,1.382,s*.351),.147,.056,28,Vector3.RIGHT)
		m.cyl(STEEL,Vector3(-.389,1.382,s*.351),.105,.012,24,Vector3.RIGHT)
		m.cyl(DARK,Vector3(-.374,1.382,s*.351),.068,.023,20,Vector3.RIGHT)
	# The stock range has 200 mm burners at 930 mm. Leave the rear
	# grate free and keep handles off the reach to the fridge.
	if block.serial%3!=2:
		var pot := Vector3(.154,.932,.14)
		house._turned(STEEL,pot,[Vector2(.112,0),Vector2(.133,.013),Vector2(.135,.174),
			Vector2(.139,.176),Vector2(.139,.183),Vector2(.118,.183)])
		house._turned(ENAMEL,pot,[Vector2(.14,.183),Vector2(.14,.191),
			Vector2(.127,.199),Vector2(.068,.21),Vector2(.024,.21)])
		m.cyl(RUBBER,pot+Vector3.UP*.222,.027,.027,16)
		for s: float in SIDES:
			house._path(DARK,[pot+Vector3(s*.127,.145,-.034),pot+Vector3(s*.181,.156,-.034),
				pot+Vector3(s*.181,.156,.034),pot+Vector3(s*.127,.145,.034)],.009)
	for i in 3:
		m.cyl(DARK,Vector3(0,2.535+i*.501,0),.211,.038,22)
	m.box("light_warm",Vector3(.226,2.008,0),Vector3(.105,.012,.957),.004)
	m.pop()
	Wear.mark(block,Vector3(1.54-a,.013,-3.58),Vector3(1.101,.112,2.011),.21,.48)

# A waiting seat built on the plan's 1.8 x .55 bench footprint. The
# tapered ends compress at the welt. Hollow frame below the seat holds
# a rack for parcels, leaving enough clearance to sweep under it.
static func banquette(block,house: Domestic,variant: int) -> void:
	var m := house.m
	var fabric := house.CLAY if house.story%2 else house.SAGE
	var seat := PackedVector2Array([Vector2(-.221,.363),Vector2(.226,.363),Vector2(.256,.377),
		Vector2(.274,.413),Vector2(.271,.453),Vector2(.246,.477),Vector2(.172,.49),
		Vector2(.031,.484),Vector2(-.143,.474),Vector2(-.225,.46),Vector2(-.246,.421),Vector2(-.244,.382)])
	var back := PackedVector2Array([Vector2(-.243,.422),Vector2(-.161,.425),Vector2(-.093,.481),
		Vector2(-.091,.553),Vector2(-.123,.673),Vector2(-.142,.836),Vector2(-.14,.946),
		Vector2(-.159,.986),Vector2(-.223,.999),Vector2(-.263,.976),Vector2(-.277,.914)])
	_cushion(m,seat,fabric,Vector2(0,.42),.895,0.)
	for i in 3:
		var tint := house.CANVAS if variant%7==1 and i==2 else fabric
		_cushion(m,back,tint,Vector2(-.185,.709),.297,(i-1)*.596)
		m.cyl(house.BRASS,Vector3((i-1)*.596,.713,-.128),.014,.012,12,Vector3.BACK)
	m.cyl(house.CREAM,Vector3(0,.423,.274),.005,1.731,10,Vector3.RIGHT)
	m.box(house.BROWN,Vector3(0,.338,-.011),Vector3(1.795,.058,.53),.009)
	m.box(STEEL,Vector3(0,.338,.253),Vector3(1.78,.021,.007),.003)
	for side: float in SIDES:
		var x := side*.746
		m.box(DARK,Vector3(x,.142,0),Vector3(.045,.047,.414),.005)
		for end: float in SIDES:
			var foot := Vector3(x,.018,.186*end)
			m.cyl(RUBBER,foot,.034,.036,14)
			m.tube(STEEL,foot,Vector3(x,.32,end*.163),.022,.026,12)
		m.tube(DARK,Vector3(x,.314,-.196),Vector3(x,.91,-.281),.021,.016,12)
		m.cyl(STEEL,Vector3(x,.348,-.252),.015,.041,8,Vector3.BACK)
	for j in 6:
		m.cyl(STEEL,Vector3(0,.172,(j-2.5)*.068),.009,1.524,10,Vector3.RIGHT)
	var body := block.get_node_or_null("WindowBenches") as StaticBody3D
	if not body:
		body = StaticBody3D.new()
		body.name = "WindowBenches"
		body.collision_mask = 0
		body.set_meta("surface","wood")
		body.set_meta("pen_resist",4.)
		body.set_meta("thickness",.05)
		block.add_child(body)
	for backrest: bool in [true,false]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.78,.52,.143) if backrest else Vector3(1.8,.483,.55)
		var hit := CollisionShape3D.new()
		hit.shape = shape
		hit.transform = m.xform.translated_local(Vector3(0,.739,-.198) if backrest else Vector3.UP*.242)
		body.add_child(hit)

static func _cushion(m: MeshKit,profile: PackedVector2Array,cloth: String,
		pivot: Vector2,half: float,center: float) -> void:
	var prev := []
	for t: Vector2 in [Vector2(-1,.828),Vector2(-.979,.944),Vector2(-.938,.995),Vector2(0,1.02),
			Vector2(.938,.995),Vector2(.979,.944),Vector2(1,.828)]:
		var ring := []
		for p in profile:
			var q := pivot.lerp(p,t.y)
			ring.append(Vector3(center+half*t.x,q.y,q.x))
		if not prev.is_empty():
			for j in ring.size():
				var delta := profile[j]-profile[j-1]
				m.quad(cloth,prev[j-1],ring[j-1],ring[j],prev[j],Vector3(0,-delta.x,delta.y))
		if absf(t.x)==1.:
			m.poly(cloth,ring,Vector3.RIGHT*t.x)
		prev = ring

# The rear window gives the receiving desk daylight. Fit the paper roll
# below the sill, an apron rail to its right and carry trays above the
# existing carton stack. Leave the work surface free for its active loot.
static func receiving(block,house: Domestic) -> void:
	var m := house.m
	m.push_at(Vector3(2.43,0,.162-block.b))
	var at := Vector3(0,1.046,.128)
	m.cyl(house.CANVAS,at,.091,.658,26,Vector3.RIGHT)
	m.cyl(DARK,at,.017,.782,12,Vector3.RIGHT)
	for side: float in SIDES:
		m.box(STEEL,at+Vector3(side*.368,0,-.057),Vector3(.027,.143,.167),.003)
	m.box(house.CANVAS,at+Vector3(0,-.088,.091),Vector3(.647,.177,.004))
	m.box(STEEL,at+Vector3(0,-.148,.103),Vector3(.699,.031,.019),.003)
	m.push_at(Vector3(1.186,1.8,.021))
	m.box(house.OAK,Vector3.ZERO,Vector3(.747,.109,.042),.005)
	for i in 3:
		var p := Vector3((i-1)*.272,.003,.028)
		house._path(STEEL,[p,p+Vector3(0,-.023,.084),p+Vector3(0,.006,.096)],.008)
		if i==1 or (block.serial%2 and i==2):
			house._path(house.CREAM,[p+Vector3(-.074,-.206,.09),p+Vector3(0,0,.087),
				p+Vector3(.075,-.206,.09)],.005)
			m.push_at(p+Vector3(0,-.199,.087))
			house._cloth(.212,.649 if i==1 else .488,2,house.CREAM if i==1 else house.accent)
			m.pop()
	m.pop()
	m.pop()
	m.push_at(Vector3(-1.755,1.772,-1.593),Vector3(0,180,0))
	m.box(STEEL,Vector3(0,0,.199),Vector3(1.104,.039,.399),.004)
	for s: float in SIDES:
		m.tube(DARK,Vector3(s*.42,-.241,0),Vector3(s*.42,-.017,.342),.018)
	for j in 2+block.serial%4:
		m.push_at(Vector3(.112,.022+j*.023,.202),Vector3(0,2.*sin(j),0))
		m.box(house.ENAMEL,Vector3.ZERO,Vector3(.578,.011,.327),.005)
		for s: float in SIDES:
			m.box(STEEL,Vector3(s*.288,.011,0),Vector3(.013,.029,.346),.004,Vector3(0,0,-s*12.))
			m.box(STEEL,Vector3(0,.011,s*.165),Vector3(.577,.029,.013),.004,Vector3(s*12.,0,0))
		m.pop()
	m.pop()

# The published counter predates the basin clearance in
# tools/revamp/assets/kitchen.py. Keep a café-local copy of each pose.
# The four fixed counters use the building's own MultiMesh. The two
# searchable ones swap their MeshInstance on first search, including
# remote searches. Neither the collision nor the catalogue is changed.
static var _counters := {}

static func fit_counter(block) -> void:
	var fixed := block.get_node_or_null("Textured_kitchen_counter") as MultiMeshInstance3D
	if fixed:
		fixed.multimesh.mesh = counter(fixed.multimesh.mesh)
		return
	for i in block.layout.furniture.size():
		if block.layout.furniture[i][0]!="kitchen_counter":
			continue
		var item: Node = block.get_node_or_null("Movable_%d"%i)
		if not item:
			continue
		var view := item.get_child(0) as MeshInstance3D
		view.mesh = counter(view.mesh)
		# This notification also fires for the local assignment. Only
		# handle the catalogue's own open pose, once.
		view.property_list_changed.connect(_on_counter_swap.bind(view))

static func _on_counter_swap(view: MeshInstance3D) -> void:
	if view.mesh==Props.entry("kitchen_counter#open").mesh:
		view.property_list_changed.disconnect(_on_counter_swap.bind(view))
		view.mesh = counter(view.mesh)

static func divider_edge(vertices: PackedVector3Array,top: float) -> PackedInt32Array:
	var ids := PackedInt32Array()
	for i in vertices.size():
		var p := vertices[i]
		# Both end faces of the 18 mm upright and their 1.5 mm bevel.
		if absf(p.x-.6)<.010 and absf(p.y-top)<.002 and absf(absf(p.z+.005)-.305)<.0021:
			ids.append(i)
	return ids

static func counter(source: ArrayMesh) -> ArrayMesh:
	if _counters.has(source):
		return _counters[source]
	var finish := source.surface_get_material(0) as ShaderMaterial
	if not finish or finish.shader!=preload("res://shaders/revamp.gdshader"):
		return source
	var texture := finish.get_shader_parameter("albedo_map") as Texture2D
	if not texture or texture.resource_path!="res://assets/revamp/props/kitchen_counter_albedo.webp":
		return source
	var surface := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var ids := divider_edge(vertices,.870)
	# An updated export already terminates below the 737 mm bowl.
	if ids.size()!=28 or not divider_edge(vertices,.715).is_empty():
		return source
	for i in ids:
		vertices[i].y -= .155
	surface[Mesh.ARRAY_VERTEX] = vertices
	_bowl_uv(surface)
	var result := ArrayMesh.new()
	for i in source.get_surface_count():
		result.add_surface_from_arrays(source.surface_get_primitive_type(i),
			surface if i==0 else source.surface_get_arrays(i))
		result.surface_set_material(i,source.surface_get_material(i))
		result.surface_set_name(i,source.surface_get_name(i))
	_counters[source] = result
	return result

# The old divider cast a shadow into the baked ORM. The pressed bowl is
# symmetric. Reflect only the five inner rings of the old UV island across
# the centreline, keeping the original material, drain and rolled rim.
static func _bowl_uv(surface: Array) -> void:
	var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV]
	var tangent: PackedFloat32Array = surface[Mesh.ARRAY_TANGENT]
	var ids := PackedInt32Array()
	for i in vertices.size():
		var p := vertices[i]
		var t := uv[i]
		if p.x>.4976 and p.x<.751 and p.y>.736 and p.y<.905 and absf(p.z)<.181 \
			and t.y>.535 and t.y<.580 and ((t.x>.220 and t.x<.268) or (t.x>.364 and t.x<.412)):
			ids.append(i)
	if ids.size()!=154 or tangent.size()!=vertices.size()*4:
		return
	for i in ids:
		var axis := .26812 if uv[i].x<.268 else .36363
		uv[i].x = 2.*axis-uv[i].x
		for j in 4:
			tangent[i*4+j] *= -1.
	surface[Mesh.ARRAY_TEX_UV] = uv
	surface[Mesh.ARRAY_TANGENT] = tangent
