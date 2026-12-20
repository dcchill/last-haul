extends "res://scripts/world/badlands/bend_building.gd"
## Requisitioned county health pavilion. Wide opposed loading doors let
## a litter team cross the ward without queuing at the public counter.
const CLAP := "pbr_planks_white@weathered"
const PLASTER := "pbr_drywall_cream@aged"
const FOAM := "pbr_drywall_green@aged"
const TILE := "pbr_tile_cream@dirty"
const WOOD := "pbr_wood_dark@aged"
const BRICK := "pbr_brick_repair@weathered"
var preview := true

func _entry() -> void:
	for part: Array in layout.parts:
		masonry(part,CLAP,PLASTER,FOAM,WHITE,1.218)
		if not part[7]:
			continue
		var along: bool = part[0]=="x"
		var at: float = part[1]
		var mid: float = (part[2]+part[3])*.5
		var w: float = part[3]-part[2]
		m.push_at(Vector3(mid,0,at) if along else Vector3(at,0,mid),Vector3(0,0 if along else 90,0))
		for j in range(3,22):
			var y := j*.155
			if y<part[5]+.02 or y>part[6]-.02:
				continue
			m.box(CLAP,Vector3(0,y,part[7]*.17),Vector3(w,.028,.032),.004)
		m.pop()
	for wall: Array in layout.walls:
		for cut: Array in wall[6]:
			at_opening(wall,cut)
			var w: float = cut[1]
			var h: float = cut[3]-cut[2]
			var t: float = wall[4]
			if cut[2]>0.:
				glazing(w,h,t,3 if w>1.7 else 2,2,GREEN)
				for s: float in SIDES:
					m.box(WHITE,Vector3(s*(w*.5+.046),h*.5,.186),Vector3(.086,h+.153,.081),.005)
				m.box(WHITE,Vector3(0,h+.064,.203),Vector3(w+.262,.115,.117),.007)
				m.box(GALV,Vector3(0,-.043,.224),Vector3(w+.234,.067,.237),.006,Vector3(7.,0,0))
			else:
				jamb(w,h,t,GREEN)
				var tag: String = cut[4].to_upper()
				if w>1.7 and tag!="TRANSFER":
					for s: float in SIDES:
						m.push_at(Vector3(s*w*.25,0,0))
						pinned(w*.5+.043,h,t,s,1.,GREEN)
						m.pop()
				elif w<1.7:
					pinned(w,h,t,1.,1.,GREEN,tag!="WASH")
				m.box(GREEN,Vector3(0,h+.187,t*.5+.038),Vector3(1.669,.304,.092),.006)
				stencil(Vector3(0,h+.187,t*.5+.09),tag,.146)
				if tag in ["TRANSFER","BUS","AMBULANCE","CHECK IN"]:
					m.box(RED,Vector3(0,h+.199,-t*.5-.043),Vector3(1.909,.298,.089),.007)
					stencil(Vector3(0,h+.199,-t*.5-.091),"EXIT" if tag!="TRANSFER" else "BUS   >   02",.139,"f0e4c0",180.)
			m.pop()

func _slabs() -> void:
	panel(BLOCK,Vector3(0,-.273,.173),Vector3(34.648,.514,14.523),.009)
	panel(BLOCK,Vector3(0,-.271,10.011),Vector3(12.883,.512,5.22),.009)
	panel(TILE,Vector3(0,-.019,0),Vector3(30.25,.038,12.252))
	panel(TILE,Vector3(0,-.019,8.093),Vector3(10.323,.038,3.941))
	for s: float in SIDES:
		m.box(GREEN,Vector3(0,.0014,.973*s),Vector3(30.31,.003,.099))
		m.box(RED,Vector3(.907*s,.002,5.747),Vector3(.091,.003,8.803))
		for j in 5:
			m.box(BRICK,Vector3(17.188*s,-.283,-5.913+j*3.097),Vector3(.314,.457,.718),.007)
		m.push_at(Vector3(17.312*s,-.01,0),Vector3(0,90*s,0))
		panel(CONCRETE,Vector3(0,-.137,1.309),Vector3(3.891,.165,2.724),.009)
		m.box(BLOCK,Vector3(0,-.064,1.356),Vector3(3.91,.063,2.76),.008,Vector3(2.75,0,0))
		solid(Vector3(0,-.064,1.356),Vector3(3.91,.063,2.76),Vector3(2.75,0,0))
		m.pop()
	var slope := Vector3(2.62,0,0)
	m.box(BLOCK,Vector3(0,-.157,13.974),Vector3(3.75,.169,2.781),.009,slope)
	solid(Vector3(0,-.157,13.974),Vector3(3.75,.169,2.781),slope)
	panel(BLOCK,Vector3(5.456,-.237,-7.75),Vector3(2.291,.263,1.334))
	for s: float in SIDES:
		for j in 4:
			var x := s*(2.071+j*1.284)
			m.box(OCHRE,Vector3(x,-.012,12.552),Vector3(1.042,.006,.069))

func _porch() -> void:
	# Turned porch uprights on stone footings with a metal saddle.
	for s: float in SIDES:
		for z in [-6.,-2.01,2.01,7.09]:
			_post(Vector3(17.042*s,0,z))
		for x in [7.067,10.411,13.727]:
			_post(Vector3(s*x,0,7.09))
		for x in [5.939,2.351]:
			_post(Vector3(s*x,0,12.205))
		m.box(GREEN,Vector3(17.042*s,3.172,.607),Vector3(.229,.22,13.41),.008)
		m.box(GREEN,Vector3(11.014*s,3.17,7.09),Vector3(12.115,.226,.21))
		m.box(CLAP,Vector3(16.114*s,3.43,.48),Vector3(2.242,.301,13.957))
		m.box(CLAP,Vector3(11.117*s,3.43,6.732),Vector3(11.861,.291,1.614))
		m.box(GREEN,Vector3(6.*s,3.222,9.691),Vector3(.213,.218,5.144))
		for z in [-5.667,1.673,6.721]:
			m.cyl(GALV,Vector3(s*15.263,1.763,z),.052,3.61,14)
	m.box(GREEN,Vector3(0,3.12,12.228),Vector3(12.645,.378,.261),.008)
	m.box(WHITE,Vector3(0,3.19,12.481),Vector3(4.433,.563,.248),.009)
	stencil(Vector3(0,3.19,12.612),"CAMP   HAVEN",.354,"763c32")
	for s: float in SIDES:
		m.box(RED,Vector3(1.897*s,3.17,12.612),Vector3(.243,.302,.009))
		m.box(WHITE,Vector3(1.897*s,3.17,12.62),Vector3(.17,.042,.009))

func _post(at: Vector3) -> void:
	m.push_at(at)
	m.box(BLOCK,Vector3(0,.176,0),Vector3(.443,.4,.443),.022)
	m.cyl(IRON,Vector3(0,.399,0),.191,.084,16)
	m.tube(CLAP,Vector3(0,.429,0),Vector3(0,3.164,0),.144,.107,16)
	for y in [.531,2.773,2.905]:
		m.cyl(GREEN,Vector3(0,y,0),.159,.051,16)
	m.box(WHITE,Vector3(0,2.996,0),Vector3(.344,.138,.361),.011)
	solid(Vector3(0,1.548,0),Vector3(.326,3.135,.326))
	m.pop()

func _roof() -> void:
	# Continuous ridge over the cross flow hall. The receiving porch
	# has its own gable, vent and rainwater pipes.
	panel(PLASTER,Vector3(0,3.457,0),Vector3(30.34,.223,12.43))
	panel(PLASTER,Vector3(0,3.479,9.373),Vector3(12.68,.274,6.451))
	for s: float in SIDES:
		var rotation := Vector3(18.4*s,0,0)
		var at := Vector3(0,4.819,.36+3.737*s)
		m.box(GREY,at,Vector3(35.368,.17,7.97),.007,rotation)
		solid(at,Vector3(35.368,.17,7.97),rotation)
		for j in 61:
			m.box(GALV,at+Vector3((j-30)*.584,.109,0),Vector3(.029,.061,7.969),.006,rotation)
		m.box(WHITE,Vector3(0,3.48,.36+s*7.486),Vector3(35.412,.233,.127))
		m.cyl(GALV,Vector3(0,3.491,.36+s*7.591),.077,35.496,14,Vector3.RIGHT)
		m.poly(CLAP,[Vector3(s*17.23,3.499,-7.09),Vector3(s*17.23,3.499,7.812),Vector3(s*17.23,5.985,.36)],Vector3(s,0,0))
		m.push_at(Vector3(s*17.253,4.666,.361),Vector3(0,90*s,0))
		m.box(IRON,Vector3.ZERO,Vector3(1.33,.786,.087))
		for j in 7:
			m.box(WHITE,Vector3(0,.337-.113*j,.099),Vector3(1.348,.043,.158),.006,Vector3(28.,0,0))
		m.pop()
		var pitch := Vector3(0,0,-15.*s)
		var front := Vector3(3.225*s,4.437,8.188)
		m.box(GREEN,front,Vector3(6.753,.136,9.415),.006,pitch)
		solid(front,Vector3(6.753,.136,9.415),pitch)
		for j in 11:
			m.box(GALV,Vector3(s*(.176+.615*j),5.356-.165*j,8.188),Vector3(.026,.056,9.414),.006,pitch)
		m.cyl(GALV,Vector3(s*6.531,3.537,9.932),.077,5.992,14,Vector3.BACK)
		m.cyl(GALV,Vector3(s*6.221,1.735,11.63),.058,3.541,14)
		m.tube(GALV,Vector3(s*6.221,3.396,11.63),Vector3(s*6.543,3.538,11.63),.056)
		m.box(WHITE,Vector3(s*5.822,3.444,9.354),Vector3(1.369,.287,6.606))
	m.poly(CLAP,[Vector3(-6.473,3.438,12.599),Vector3(6.473,3.438,12.599),Vector3(0,5.299,12.599)],Vector3.BACK)
	m.cyl(GALV,Vector3(0,6.107,.36),.114,35.461,18,Vector3.RIGHT)
	m.cyl(GALV,Vector3(0,5.351,8.188),.093,9.465,16,Vector3.BACK)
	m.cyl(GREEN,Vector3(0,4.344,12.641),.592,.124,32,Vector3.BACK)
	m.cyl(WHITE,Vector3(0,4.344,12.708),.476,.024,32,Vector3.BACK)
	stencil(Vector3(0,4.344,12.736),"18",.47,"2a4743")
	for x in [-13.589,-7.758,10.331,12.394]:
		var p := Vector3(x,4.59,-3.957)
		m.cyl(IRON,p,.116,2.041,16)
		m.tube(GALV,p+Vector3.UP*1.018,p+Vector3.UP*1.211,.328,.072,20)
	conduit(Vector3(-1.49,0,-6.317),180.,3.329)
	cooler(Vector3(8.899,0,-6.832),180.)

func _ward() -> void:
	var care := preload("res://scripts/world/badlands/facility.gd").new()
	care.place(self,m,kit,[13,"Evacuation ward"],{"style":"ward","ceiling":layout.ceiling,"id":"B118","fittings":layout.furniture})
	for row: Array in layout.furniture:
		m.push_at(Vector3(row[1],0,row[2]),Vector3(0,row[3],0))
		if row[0]=="reader":
			if preview:
				var logbook := preload("res://scripts/lore/evidence_props.gd").build("bl_haven",[])
				logbook.transform = m.xform
				add_child(logbook)
				solid(Vector3(0,.408,0),Vector3(1.293,.816,.588))
		elif preview or row[0] not in ["metal_crate","crate"]:
			fitting(row[0],m.xform)
		if row[0]=="nightstand":
			care._kit("chipped_ceramic_mug",.034,.646,.023,17)
		m.pop()
	for p in [Vector3(-11.14,3.24,3.32),Vector3(-9.54,3.24,-3.81),Vector3(0,3.24,-3.11),
			Vector3(-5.45,3.24,.24),Vector3(4.94,3.24,0),Vector3(11.,3.24,-3.242),
			Vector3(10.1,3.24,3.636),Vector3(-1.04,3.24,7.61),Vector3(.31,3.24,3.451)]:
		m.box(GREY,p,Vector3(1.528,.153,.54),.011)
		for z in [-.113,.113]:
			m.cyl(WHITE,p+Vector3(0,-.086,z),.043,1.412,16,Vector3.RIGHT)
	for i in 3:
		var x := -13.493+2.868*i
		m.box(IRON,Vector3(x,2.857,5.747),Vector3(.744,.35,.091))
		stencil(Vector3(x,2.852,5.693),"0"+str(1+i),.224,"f2dbb4",180.)
	care._board(Vector3(3.458,2.126,1.581),"EAST BUS    /    02",GREEN,2.515)
	care._kit("child_backpack",4.547,.477,3.703,-78)
	fitting("ambulance",Transform3D(Basis(Vector3.UP,.182),Vector3(-21.449,-.143,5.125)))
	fitting("gurney_tipped",Transform3D(Basis(Vector3.UP,.278),Vector3(-16.325,-.015,-3.43)))
	for s: float in SIDES:
		fitting("bench",Transform3D(Basis.IDENTITY,Vector3(10.*s,-.015,6.749)))

func _sign_out() -> void:
	# A separate carbon remains clipped up even when the crate is gone.
	for pos in [Vector3(-.117,1.797,-5.787),Vector3(-5.027,1.678,4.732)]:
		m.push_at(pos,Vector3(0,0 if pos.x>-.5 else 90,0))
		m.box(WOOD,Vector3.ZERO,Vector3(1.222,1.046,.062),.009)
		m.box("pbr_planks_bare@aged",Vector3(0,-.009,.032),Vector3(1.16,.968,.019))
		m.box(GREEN,Vector3(0,.363,.052),Vector3(1.093,.168,.014))
		stencil(Vector3(0,.36,.064),"WARD     /    18" if pos.x>-.5 else "ARRIVALS",.084)
		for j in 3:
			m.push_at(Vector3((j-1)*.361,-.045-.029*j,.058),Vector3(0,0,j*2-1))
			m.box("pbr_paper_offwhite@aged",Vector3.ZERO,Vector3(.326,.502,.009))
			m.box(RED,Vector3(0,.174,.006),Vector3(.271,.036,.004))
			m.cyl(IRON,Vector3(0,.235,.009),.019,.022,14,Vector3.BACK)
			for k in 11:
				m.box(IRON,Vector3(-.004,.109-.028*k,.009),Vector3(.268,.003,.005))
				if (j+k)%3!=0:
					m.box(GREY,Vector3(-.063,.121-.028*k,.009),Vector3(.071+.027*(k%3),.008,.005))
			m.pop()
		m.pop()
	# Vitreous tile return, grab rails, mirror and paper in the rear WC.
	m.push_at(Vector3(-3.481,0,-4.182),Vector3(0,-90.,0))
	m.box(GALV,Vector3(0,1.67,.029),Vector3(.738,.975,.061),.012)
	m.box("pbr_stainless_brushed@aged",Vector3(0,1.676,.064),Vector3(.703,.914,.014))
	m.box(WHITE,Vector3(-.647,1.232,.116),Vector3(.281,.373,.203),.022)
	m.box(GREEN,Vector3(-.647,1.225,.221),Vector3(.156,.148,.018),.004)
	m.cyl(IRON,Vector3(0,1.089,.077),.019,.779,14,Vector3.RIGHT)
	m.pop()
	for x in [-6.164,-4.974]:
		m.cyl(WHITE,Vector3(x,.907,-5.716),.036,.246,14,Vector3.BACK)
	m.cyl(WHITE,Vector3(-5.569,.907,-5.602),.036,1.21,14,Vector3.RIGHT)
	m.cyl(GALV,Vector3(-6.217,.783,-4.802),.032,1.311,14,Vector3.BACK)
	m.cyl(WHITE,Vector3(-6.215,.571,-4.473),.089,.159,20,Vector3.BACK)
	for z in [-4.22,-5.389]:
		m.cyl(GALV,Vector3(-6.283,.783,z),.028,.203,14,Vector3.RIGHT)
	for x in [-7.871,7.871,12.091,-12.091]:
		m.cyl(GALV,Vector3(x,2.837,5.638),.023,2.401,14,Vector3.RIGHT)
		for s: float in SIDES:
			for k in 7:
				var dx: float = x+s*(1.157-.061*k)
				m.cyl("pbr_fabric_tan@aged",Vector3(dx,1.848,5.644+.03*(k%2)),.042,1.953,14)
				m.cyl(IRON,Vector3(dx,2.819,5.636),.033,.019,12,Vector3.RIGHT)
	# Slipped roller blinds partly shade the registration windows.
	for s: float in SIDES:
		var drop := .914+s*.419
		m.cyl(GREY,Vector3(3.17*s,2.803,9.704),.045,2.035,14,Vector3.RIGHT)
		m.box("pbr_fabric_tan@aged",Vector3(3.17*s,2.794-drop*.5,9.698),Vector3(1.89,drop,.016))
		m.cyl(GREEN,Vector3(3.17*s,2.794-drop,9.699),.018,1.899,12,Vector3.RIGHT)

func build(plan: Dictionary) -> void:
	begin(plan)
	footprint = Rect2(-17.324,-7.087,34.648,19.719)
	_slabs()
	_entry()
	_porch()
	_roof()
	_ward()
	_sign_out()
	close_shell({CLAP:"f2dfb6",GREEN:"43635e",GREY:"8d928d",FOAM:"86a796",PLASTER:"e2d9c5"})
	borrowed_light([Vector3(-12.18,2.601,4.692),Vector3(-10.41,2.291,-4.923),Vector3(1.177,2.352,-4.638),Vector3(11.147,2.39,-4.641),Vector3(12.213,2.497,4.995),Vector3(0,2.414,8.498)],1024)
	for piece: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		if piece.name.begins_with("Textured_ambulance"):
			piece.visibility_range_end = 390.
		if not piece is Label3D:
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
