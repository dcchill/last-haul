extends "res://scripts/world/badlands/bend_building.gd"
## Eidolon reception and the separated 09-41 transfer corridor. A folded
## copper screen wraps two shaded wings. Only the failed bay has growth.
const COPPER := "pbr_steel_brass@weathered"
const INK := "pbr_metal_painted_blue@aged"
const STEEL := "pbr_stainless_brushed@aged"
const VINYL := "pbr_tile_white@aged"
const ACOUSTIC := "pbr_drywall_white@dirty"
const GLACIER := "pbr_tile_teal@aged"
const PANEL := "pbr_metal_painted_white@aged"
var lab := preload("res://scripts/world/badlands/facility.gd").new()
var preview := true

func _thresholds() -> void:
	panel(BLOCK,Vector3(0,-.28,0),Vector3(28.499,.521,16.446),.018)
	panel(VINYL,Vector3(0,-.017,0),Vector3(28.318,.034,16.356))
	for part: Array in layout.parts:
		masonry(part,VENEER,ACOUSTIC,GLACIER,STEEL,.869)
	for wall: Array in layout.walls:
		for gap: Array in wall[6]:
			at_opening(wall,gap)
			var w: float = gap[1]
			var h: float = gap[3]-gap[2]
			if gap[2]>0:
				glazing(w,h,wall[4],ceili(w/1.529),1,INK)
				for s: float in SIDES:
					m.box(STEEL,Vector3(0,h-.382,.053*s),Vector3(w,.036,.035),.002)
				if gap[2]<1.:
					m.box(VINYL,Vector3(0,1.205-gap[2],.034),Vector3(w,.067,.017))
			else:
				jamb(w,h,wall[4],INK)
				if gap[4] in ["identity","verify","carts","inspect","freight","return","east","escape"]:
					# Dark sliding doors are parked short of the egress width.
					for s: float in SIDES:
						var leaf := w*.5-.048
						var x := s*(leaf+.076)
						var z: float = wall[4]*.5+.065
						if gap[4]=="identity":
							z = .314
						m.push_at(Vector3(x,0,z))
						glazing(leaf,h-.079,.049,1,1,INK)
						for y in [.121,.997,h-.201]:
							m.box(INK,Vector3(0,y,0),Vector3(leaf,.145,.086),.004)
						m.cyl(STEEL,Vector3(-s*(leaf*.5-.09),1.234,.083),.012,.647,12)
						m.pop()
					m.box(INK,Vector3(0,h+.092,wall[4]*.5+.091),Vector3(w*2.049,.211,.246),.012)
				else:
					var hinge := -1. if gap[4] in ["wc","wash","archive","backup"] else 1.
					pinned(w,h,wall[4],hinge,1.,PANEL,gap[4]!="wc")
					if gap[4]!="wash exit":
						m.box(INK,Vector3(0,2.463,.124),Vector3(1.197,.237,.097),.006)
						stencil(Vector3(0,2.463,.181),gap[4].to_upper(),.122)
						m.box(IRON,Vector3(w*.5+.142,1.28,.138),Vector3(.094,.171,.079),.009)
						m.box("light_amber",Vector3(w*.5+.142,1.306,.18),Vector3(.046,.023,.007))
			m.pop()
	for s: float in SIDES:
		steps(Vector3(14.19*s,0,-.21),90*s,2.391,1,.157)
	steps(Vector3(-2.569,0,-8.169),180,2.113,1,.157)
	m.push_at(Vector3(10.572,0,-8.175),Vector3(-3.806,0,0))
	panel(CONCRETE,Vector3(0,-.149,-2.236),Vector3(4.763,.298,4.547))
	for s: float in SIDES:
		m.box(OCHRE,Vector3(s*2.242,.006,-2.236),Vector3(.1,.009,4.348))
	m.pop()
	panel(BLOCK,Vector3(0,-.199,10.401),Vector3(11.175,.374,4.449))
	panel(BLOCK,Vector3(0,-.306,12.921),Vector3(11.156,.302,.639))
	for i in 2:
		m.box(INK,Vector3(0,-.007-i*.141,12.581+.62*i),Vector3(11.144,.015,.062))
	for x in [-5.215,-1.927,1.927,5.215]:
		m.cyl(STEEL,Vector3(x,.366,13.941),.063,1.318,20)
		m.cyl(IRON,Vector3(x,.919,13.941),.066,.064,20)

func _screen(width: float,count: int) -> void:
	# Angled, folded returns leave the windows legible between the fins.
	for y in [.542,3.692]:
		m.box(IRON,Vector3(0,y,.167),Vector3(width,.089,.485),.006)
	for j in count:
		var x := width*((j+.5)/count-.5)
		m.push_at(Vector3(x,2.181,.416),Vector3(0,34,0))
		m.box(COPPER,Vector3.ZERO,Vector3(.061,3.46,.514),.006)
		m.box(INK,Vector3(.017,0,.241),Vector3(.111,3.459,.039),.004)
		for y in [-1.53,1.511]:
			m.cyl(IRON,Vector3(.031,y,.153),.029,.084,8,Vector3.RIGHT)
		solid(Vector3.ZERO,Vector3(.061,3.46,.514))
		m.pop()

func _facade() -> void:
	panel(PANEL,Vector3(0,3.949,0),Vector3(28.743,.318,16.739))
	panel(INK,Vector3(0,4.168,0),Vector3(28.855,.227,16.848))
	for s: float in SIDES:
		var x := 9.315*s
		m.push_at(Vector3(x,0,8.241))
		_screen(9.652,16)
		m.pop()
		for z in [-4.715,4.765]:
			m.push_at(Vector3(14.164*s,0,z),Vector3(0,90*s,0))
			_screen(6.529,10)
			m.pop()
		panel(PANEL,Vector3(x,4.114,8.464),Vector3(10.157,.537,1.69),.008)
		panel(INK,Vector3(14.198*s,4.065,0),Vector3(1.334,.419,17.581))
		m.box(COPPER,Vector3(14.774*s,4.271,0),Vector3(.254,.169,17.698),.006)
		m.box(IRON,Vector3(x,4.328,-8.235),Vector3(9.038,.269,.202))
		m.box(PANEL,Vector3(x,4.501,-8.235),Vector3(9.114,.118,.249))
		m.push_at(Vector3(s*3.949,1.916,11.621),Vector3(0,0,-s*14.))
		panel(BLOCK,Vector3.ZERO,Vector3(.444,4.277,.691),.022)
		m.box(STEEL,Vector3(0,.65,.343),Vector3(.159,2.531,.034),.002)
		m.pop()
		m.box(INK,Vector3(s*3.486,.13,11.621),Vector3(.622,.262,.814),.006)
		cooler(Vector3(s*7.143,4.288,-4.365),90.)
		conduit(Vector3(s*6.647,0,-8.163),180,3.664)
	panel(INK,Vector3(0,4.084,10.429),Vector3(11.895,.594,4.859),.008)
	for x in range(-17,18):
		m.box(STEEL,Vector3(.319*x,3.746,10.471),Vector3(.051,.093,4.591))
	m.box(PANEL,Vector3(0,4.733,12.603),Vector3(11.906,1.517,.571),.021)
	m.box(STEEL,Vector3(0,5.517,12.602),Vector3(12.017,.104,.638),.008)
	m.box(INK,Vector3(4.357,4.739,12.908),Vector3(3.153,1.5,.045))
	stencil(Vector3(-.639,4.771,12.906),"E I D O L O N",.591,"263840")
	stencil(Vector3(4.357,4.749,12.942),"09",.979)
	for j in 3:
		m.box(COPPER,Vector3(-4.907+j*.229,4.746,12.916),Vector3(.136,.781,.062),.004,Vector3(0,0,-23.))
	for x in [-2.447,2.447]:
		m.box("light_cool",Vector3(x,3.681,10.431),Vector3(.166,.045,4.412))
	# Short folded equipment screen around the rear roof stacks.
	for i in 3:
		m.box(IRON,Vector3(-2.931,4.556+i*.231,-2.271),Vector3(12.694,.178,.172),.003,Vector3(19,0,0))
	for x in [-8.975,-4.92,-.873,3.174]:
		m.box(STEEL,Vector3(x,4.764,-2.248),Vector3(.126,1.021,.121))
	for x in [-12.401,-11.713,-11.024]:
		m.cyl(GALV,Vector3(x,5.196,-7.028),.248,1.91,22)
		m.cyl(INK,Vector3(x,4.413,-7.028),.309,.26,24)
		m.tube(GALV,Vector3(x,6.112,-7.028),Vector3(x,6.782,-7.028),.261,.166,24)
		m.cyl(IRON,Vector3(x,6.788,-7.028),.154,.027,24)

func _transfer() -> void:
	lab.host = self
	lab.site = 9
	lab.m = m
	lab.items = kit
	lab.h = 3.779
	lab.role = "Intake"
	lab.kit_options = {"wear":"abandoned","solid":false,"lights":false}
	for i in layout.furniture.size():
		var row: Array = layout.furniture[i]
		m.push_at(Vector3(row[1],0,row[2]),Vector3(0,row[3],0))
		if row[0]=="reader":
			if preview:
				var print_art := preload("res://scripts/lore/evidence_props.gd").build("bl_site09",[])
				print_art.transform = m.xform
				add_child(print_art)
				var sz: Vector3 = print_art.get_meta("size")
				solid(Vector3(0,.397,0),Vector3(sz.x*.9,.794,sz.z*.86))
		elif preview or row[0] not in ["crate","crate_mil"]:
			fitting(row[0],m.xform)
		match row[0]:
			"luggage_cart": lab._luggage(i)
			"reception_desk": lab._reception(false)
			"lab_fume_hood_damaged": lab._hood(1,true)
			"lab_bench": lab._analysis(i%2)
			"metal_shelving": lab._stock(i)
			"desk":
				lab._form(Vector3(-.351,.771,.044),11,INK)
				lab._kit("photo_frame",.432,.774,-.195,-15)
				lab._kit("chipped_ceramic_mug",.092,.768,.143)
			"guard_desk":
				lab._kit("portable_radio",-.605,1.175,.333)
			"medical_cart": lab._kit("medication_tray",.045,.952,.01)
		m.pop()
	for x in [-11.098,-8.231,-5.75,-2.592,1.071,5.064,7.384,10.471,12.739]:
		for z in [-4.862,-.21,3.817]:
			m.box(INK,Vector3(x,3.726,z),Vector3(.43,.128,1.676),.007)
			var backup: bool = z==-.21 and (x==-8.231 or x==5.064)
			m.box("light_cool" if backup else PANEL,Vector3(x,3.638,z),Vector3(.367,.067,1.594),.008)
			if backup:
				light(Vector3(x,3.167,z),1.52,5.87,"bbdefc")
	for s: float in SIDES:
		m.box(INK,Vector3(0,.006,-.191+s*.95),Vector3(27.844,.008,.117))
	m.box(INK,Vector3(12.283,1.851,1.229),Vector3(2.202,.544,.083),.006)
	stencil(Vector3(12.282,1.842,1.276),"09-41    /    CUSTODY",.146)
	m.box(INK,Vector3(-8.162,3.296,-1.269),Vector3(3.624,.388,.095),.004)
	stencil(Vector3(-8.161,3.296,-1.217),"RESTRICTED    /    ISOLATION",.173)
	lab._kit("discarded_disposable_glove",-10.947,.004,-2.184,37)
	lab._kit("papers_caught_against_obstacles",11.478,.007,4.209,-11)
	lab._kit("torn_shipping_envelope",9.592,.004,-2.417,7)
	lab._kit("warning_tape_in_debris",-12.383,.006,-.219,61)

func _service() -> void:
	# Curb cuts face the two-way transfer drive. Edge paint stops short
	# of the pedestrian landing and the steel bollards.
	panel("pbr_asphalt_worn@dirty",Vector3(0,-.414,17.927),Vector3(23.611,.451,9.242))
	for s: float in SIDES:
		m.box(PANEL,Vector3(s*7.161,-.183,14.892),Vector3(8.773,.006,.083))
		m.box(INK,Vector3(s*5.341,2.631,8.961),Vector3(.239,.821,.223),.012)
		m.box("light_cool",Vector3(s*5.341,2.646,9.086),Vector3(.147,.649,.051))
		fitting("security_camera",Transform3D(Basis(Vector3.UP,-s*.451),Vector3(s*3.673,3.249,5.667)),false)
		m.push_at(Vector3(s*2.178,2.447,5.912))
		m.box(INK,Vector3(0,0,0),Vector3(1.201,.371,.072))
		stencil(Vector3(0,0,.039),"CHECK  IN" if s<0 else "SECURITY",.112)
		m.pop()
	for j in 7:
		m.box(PANEL,Vector3(0,-.181,15.13+j*.948),Vector3(2.895,.006,.458))
	# Local screens. The cut appliance is isolated, the receipt showing
	# dispatch 09-41 is on a separate table in the secure archive.
	var duty := preload("res://scripts/world/badlands/duty.gd").new()
	duty.host = self
	duty.m = m
	duty.kit = kit
	duty._monitor(Vector3(11.516,.77,7.491),171,1)
	for z in [3.933,6.731]:
		for i in 2:
			var y := 1.55+i*.59
			m.box(INK,Vector3(8.381,y,z),Vector3(.125,.512,.828),.013)
			m.box("screen_off",Vector3(8.312,y,z),Vector3(.029,.459,.771),.005)
			m.box("light_amber",Vector3(8.292,y-.19,z+.291),Vector3(.019,.014,.059))
	m.push_at(Vector3(8.704,0,4.841),Vector3(0,90,0))
	for y in [1.64,2.191]:
		m.box(INK,Vector3(-.179,y,0),Vector3(1.177,.063,.221),.009)
		for j in 8:
			var x := -.583+.119*j
			m.box(PANEL if (j+int(y*3))%5 else RED,Vector3(x,y+.219,0),Vector3(.107,.369,.214),.005)
			m.box(INK,Vector3(x,y+.277,.113),Vector3(.073,.068,.014))
			m.cyl(SEAL,Vector3(x,y+.107,.109),.02,.015,14,Vector3.BACK)
	m.pop()
	for x in [3.293,4.159,6.879]:
		m.box(STEEL,Vector3(x,3.237,-4.661),Vector3(.219,.067,6.224))
		for z in [-6.876,-4.694,-2.354]:
			m.cyl(IRON,Vector3(x,3.521,z),.022,.572,14)
			m.cyl(SEAL,Vector3(x,2.698,z),.04,1.079,16)
			if x<5.:
				m.tube(SEAL,Vector3(x,2.166,z),Vector3(3.458,1.926,minf(z,-4.794)),.038,.038,12)
			else:
				m.tube(SEAL,Vector3(x,2.166,z),Vector3(7.486,2.166,z),.036,.036,12)
				m.box(STEEL,Vector3(7.524,2.176,z),Vector3(.106,.299,.196),.007)
	for j in 4:
		for i in 4:
			m.box("light_green" if j!=1 else "light_amber",Vector3(3.982,1.614-.147*i,-6.972+.716*j),Vector3(.026,.016,.054))
	m.box(INK,Vector3(4.174,2.539,-7.789),Vector3(2.396,.411,.053),.008)
	stencil(Vector3(4.174,2.529,-7.751),"MIRROR   /   09",.18)
	for x in [-9.831,-7.92]:
		m.box(INK,Vector3(x,3.017,1.039),Vector3(1.633,.204,.051))
		stencil(Vector3(x,3.012,1.008),"TRANSFER" if x<-8 else "CART BAY",.103,"f6eedd",180)
	# Crash rails, conduits, and junctions meet the ends of each doorway.
	for span: Array in [[-10.623,-1.042],[1.037,5.567],[7.164,9.537],[11.387,13.801]]:
		var w: float = span[1]-span[0]
		var x: float = (span[0]+span[1])*.5
		m.box(INK,Vector3(x,.948,.951),Vector3(w,.189,.063),.007)
		m.cyl(STEEL,Vector3(x,.943,.876),.032,w-.113,16,Vector3.RIGHT)
		for s: float in SIDES:
			m.box(GALV,Vector3(x+s*(w*.5-.053),.938,.912),Vector3(.063,.098,.154),.008)
	m.box(INK,Vector3(2.557,1.548,-3.688),Vector3(.08,.918,.865),.009)
	m.box("pbr_steel_chrome",Vector3(2.503,1.548,-3.688),Vector3(.031,.875,.814))
	m.box(VINYL,Vector3(2.601,.836,-5.953),Vector3(.19,.367,.348),.019)
	m.box(INK,Vector3(2.104,.826,-7.721),Vector3(.107,.261,.143),.016)
	m.box(GALV,Vector3(-.386,1.424,-5.383),Vector3(.128,.422,.301),.024)
	lab._kit("discarded_disposable_glove",-1.351,.004,-3.963,-61)
	lab._kit("discarded_disposable_glove",-1.69,.005,-3.92,16)

func build(plan: Dictionary) -> void:
	begin(plan)
	footprint = Rect2(-14.965,-8.276,29.98,21.445)
	_thresholds()
	_facade()
	_transfer()
	_service()
	close_shell({VENEER:Palette.material(Palette.ENAMEL,"ccc9ba","43666d"),
		PANEL:"ebeee9",INK:"1e3747",COPPER:"bf7245",ACOUSTIC:"d1dadb",GLACIER:"598188",BLOCK:"e4e1d3"})
	borrowed_light([Vector3(-11.497,2.962,6.652),Vector3(-12.823,2.358,-4.58),Vector3(12.474,2.677,5.298),
		Vector3(10.642,2.779,-6.819),Vector3(6.492,2.92,6.728)],256)
	for lamp: Light3D in find_children("*","Light3D",true,false):
		lamp.light_cull_mask = 256
		lamp.shadow_caster_mask = 256
