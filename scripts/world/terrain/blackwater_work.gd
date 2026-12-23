extends RefCounted
## Furnishings stay in their measured room coordinates. In particular, keep
## the left part of the dining table top clear for the real loot reservation.
const HOME := "homestead"
const STREET := "main_street"
const MOTOR := "motor_service"
const DINER := "lunch_room"
const SHOP := "merchants"

class BodyOnly extends MapFurniture:
	func emit(zone: Zone) -> void:
		building().furnish_body(kind,host_xform(zone),solid)

var site
var key: String
var host: MapBuilding
var m: MeshKit
var zone: ZoneOutdoor

func dress(building: RefCounted, district: ZoneOutdoor) -> void:
	site = building
	zone = district
	key = site.key
	host = site.host
	m = site.inside
	for item in host.find_children("*","Node3D",true,false):
		if item is MapFurniture:
			var pose: Transform3D = item.host_xform(zone)
			var address := str(item.get_parent().name)
			var story := absi(hash(key+"/"+address+"/"+str(item.name)))
			match item.kind:
				"dining_table":
					_meal(item,pose,story)
				"dining_chair":
					if key in ["cook_shack","gulf_lodge"]:
						_replace(item,DINER,"cafe_chair",pose)
				"diner_booth":
					_replace(item,DINER,"diner_booth",pose)
					site.part(DINER,"clean_setting" if story%2 else "last_check",pose.translated_local(Vector3(0,.765,0)))
				"kitchen_counter":
					_drain(pose,story)
				"hospital_bed":
					if key=="ranger_station":
						_bedhead(pose)
				"stove":
					site.part(DINER if story%2 else HOME,"cook_pot" if story%2 else "stockpot",pose.translated_local(Vector3(-.16,.94,-.12)))
				"bed_double","bed_single":
					if key not in ["bunkhouse","gulf_lodge"] and not host.ruin:
						site.part(HOME,"double" if item.kind=="bed_double" else "single",pose)
				"light_ceiling":
					if key=="family_cabin" or address in ["Mess","Dining","Diner","Lobby"]:
						_pendant(item,pose)
				"workbench":
					if key in ["boat_shed","bait_marina"]:
						_replace(item,MOTOR,"parts_bench",pose*Transform3D(Basis.from_scale(Vector3(1.087,1.,.90)),Vector3.ZERO))
		elif item is MapContainer and item.kind=="kitchen_counter":
			_drain(item.host_xform(zone),absi(hash(str(item.name))))
		elif item is MapFitting:
			_campus_fitting(item)
	if host.has_node("Lights"):
		for light in host.get_node("Lights").get_children():
			if light is OmniLight3D and light.position.y>2.4 and "Light" in str(light.name):
				light.light_energy *= 2.13 if key in ["family_cabin","gulf_lodge","cook_shack","bunkhouse"] else 1.83
	match key:
		"family_cabin": _cabin()
		"cook_shack": _kitchen()
		"boat_shed": _repair()
		"headquarters": _labs()
		"conservatory": _glass()
		"wreck_smokehouse": _rack()
		"ranger_station": _ranger()
		"gulf_lodge": _lodge()
		"bunkhouse": _quarters()
		"cold_store": _cold()
		"visitor_center": _visitor()
		"bait_marina": _marina()
		"wreck_tip_shack":
			_hang(HOME,"pegboard",Vector3(-6.113,2.049,-4.327))
			_hang(HOME,"rail",Vector3(-5.318,1.916,4.335),180.)
		"wreck_net_shed":
			_float_line(Vector3(-3.113,2.469,-4.829),0.)
			_tackle(Vector3(7.824,.061,4.037),-90.,4,2)
		"wreck_roadside_shack":
			_hang(HOME,"plate_shelf",Vector3(2.058,1.714,3.826),180.)
			_hang(SHOP,"gas_service",Vector3(-6.176,.735,.235),-90.)

func _replace(item: MapFurniture, library: String, id: String, pose: Transform3D) -> void:
	var saved := [item.kind,item.solid,item.remat]
	site.part(library,id,pose,MapBuilding.INTERIOR_RANGE)
	item.set_script(BodyOnly)
	item.kind = saved[0]
	item.solid = saved[1]
	item.remat = saved[2]

func _meal(item: MapFurniture,pose: Transform3D,story: int) -> void:
	_replace(item,HOME,"breakfast" if story%3 else "dining",pose)
	if host.ruin:
		return
	site.part(HOME,"place",pose*Transform3D(Basis(Vector3.UP,.11),Vector3(.42,.765,.197)))
	if key in ["cook_shack","gulf_lodge"]:
		site.part(STREET,"table_set",pose.translated_local(Vector3(.594,.765,-.144)))
		if story%2:
			site.part(DINER,"closed_menu",pose.translated_local(Vector3(.152,.765,.025)))
	elif key=="family_cabin":
		site.part(HOME,"stockpot",pose.translated_local(Vector3(.129,.765,-.176)))
	else:
		site.part(STREET,"coffee",pose.translated_local(Vector3(.132,.765,-.221)))

func _pendant(item: MapFurniture,pose: Transform3D) -> void:
	# The original fixture pivot is 31 mm under the soffit.
	_replace(item,STREET,"pendant",pose.translated_local(Vector3.DOWN*.426))
	m.push(pose)
	m.cyl("iron",Vector3(0,.01,0),.088,.051,20)
	m.cyl("iron",Vector3(0,-.171,0),.013,.333,12)
	m.pop()

func _hang(library: String, id: String, at: Vector3, yaw := 0.) -> void:
	site.part(library,id,Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),at))

func _drain(pose: Transform3D,story: int) -> void:
	m.push(pose)
	m.box("wood",Vector3(0,2.121,-.172),Vector3(2.443,.046,.39),.006)
	m.box("pool",Vector3(0,1.26,-.291),Vector3(2.391,.28,.02))
	m.box("cream",Vector3(.973,1.26,-.275),Vector3(.093,.129,.015),.006)
	for y in [1.232,1.286]:
		m.cyl("iron",Vector3(.973,y,-.264),.019,.008,10,Vector3.BACK)
	for n in 3:
		site.part(STREET,"jar"+str((n+story)%3),pose.translated_local(Vector3(-.897+.115*n,2.144,-.15)))
	site.part(DINER,"dish_drain",pose.translated_local(Vector3(-.771,.916,.089)))
	site.part(SHOP,"paper_bag",pose.translated_local(Vector3(.953,.916,.033)))
	m.pop()

func _porch(posts: Array,front: float,bearer: float,paint: String) -> void:
	m = site.outside
	var sign_z := signf(front)
	for x in posts:
		var at := Vector3(x,0,front)
		for y in [.353,bearer-.41]:
			m.box(paint,at+Vector3.UP*y,Vector3(.201,.052,.201),.004)
		m.cyl("iron",at+Vector3(0,bearer,.096*sign_z),.029,.041,12,Vector3.BACK)
		for side in [-1.,1.]:
			if side<0 and x==posts.front() or side>0 and x==posts.back():
				continue
			var start := at+Vector3(side*.076,bearer-.708,sign_z*.051)
			# Swan-neck millwork follows the curve of the triangular brace.
			for i in 10:
				var angle := (i+1)*PI/20.
				var end := at+Vector3(side*(.076+.607*(1.-cos(angle))),bearer-.708+.607*sin(angle),sign_z*.051)
				m.tube(paint,start,end,.025)
				start = end
			m.cyl(paint,at+Vector3(side*.184,bearer-.179,0),.088,.115,16,Vector3.BACK)
			m.cyl("wood",at+Vector3(side*.184,bearer-.179,0),.048,.127,16,Vector3.BACK)
	m = site.inside

func _cabin() -> void:
	_porch([-9.26,-7.18,-4.04,-2.14],-7.96,2.59,"white")
	# The ceiling and the landing wallpaper originally shared one plaster
	# slot. Line just the soffit, with thin cover strips on the joints.
	m.box("lime",Vector3(0,3.001,0),Vector3(19.79,.018,11.28))
	for j in range(-8,9):
		m.box("white",Vector3(j*1.142,2.986,0),Vector3(.047,.012,11.28))

	_hang(HOME,"landscape",Vector3(-2.065,1.85,3.28),-90.)
	_hang(HOME,"sorrel",Vector3(-4.505,1.85,-5.581))
	_hang(HOME,"fern",Vector3(4.066,1.813,-2.253),90.)
	_hang(HOME,"landscape",Vector3(4.066,1.788,-1.304),90.)
	_hang(HOME,"rail",Vector3(-1.929,1.906,3.078),90.)
	_hang(HOME,"plate_shelf",Vector3(-9.824,1.78,2.06),90.)
	_hang(HOME,"rail",Vector3(-1.919,2.09,-1.09),90.)
	_hang(HOME,"fern",Vector3(5.088,1.731,1.93),180.)
	_hang(HOME,"landscape",Vector3(5.996,1.837,1.93),180.)
	_hang(HOME,"pegboard",Vector3(7.956,2.01,5.579),180.)
	_hang(SHOP,"gas_service",Vector3(-.035,.782,-5.943),180.)
	_hang(SHOP,"vent",Vector3(4.97,2.486,5.943))
	_hang(STREET,"entry_mat",Vector3(-5.61,.061,-5.12))

func _kitchen() -> void:
	_porch([-8.86,-4.42,-1.25,1.86],-8.11,2.766,"cream")
	_hang(DINER,"home",Vector3(-4.37,1.92,-5.332))
	_hang(DINER,"away",Vector3(-2.24,1.86,-5.332))
	_hang(DINER,"hills",Vector3(-8.83,1.941,3.522),90.)
	_hang(HOME,"plate_shelf",Vector3(1.934,1.936,-2.460),-90.)
	_hang(SHOP,"gas_service",Vector3(9.193,.8,0.),90.)

func _repair() -> void:
	_hang(MOTOR,"meter_box",Vector3(2.78,1.637,9.247))
	_panel(Vector3(-14.3,1.63,9.173),0.,"REPAIRS",1.475,.472)
	_hang(SHOP,"pipe_switch",Vector3(-7.51,1.697,9.173))
	_hang("market","noticeboard",Vector3(8.218,1.685,3.073))
	_hang(HOME,"rail",Vector3(9.972,1.855,3.073))
	_hang(MOTOR,"air_manifold",Vector3(-5.322,2.806,-8.776))
	_hang(MOTOR,"wall_vent",Vector3(-15.758,3.56,5.139),90.)
	_hang(MOTOR,"wall_vent",Vector3(-15.758,3.56,-5.139),90.)

func _campus_fitting(item: MapFitting) -> void:
	if key=="visitor_center" and str(item.name)=="Reception":
		var reception := item.host_xform(zone)
		site.part(SHOP,"drop_tray",reception.translated_local(Vector3(.76,1.1,.22)))

func _labs() -> void:
	_planter()
	_hang(STREET,"entry_mat",Vector3(14.023,.062,14.198))
	_hang(HOME,"loose_pages",Vector3(10.813,1.162,10.104))
	for at: Array in [[-29.,-10.,90.,4.8],[-25.,-10.,90.,4.8],[-12.,-10.,90.,4.48],[-8.4,-10.,90.,4.48],[-2.,-10.5,0.,3.8],[2.4,-7.,0.,3.4]]:
		m.push_at(Vector3(at[0],0,at[1]),Vector3(0,at[2],0))
		_overbench(at[3],at[0]<-20.)
		m.pop()
	# A projecting rib over each concrete jamb. The drip is just below
	# the canopy edge, clear of the original lettering.
	m = site.outside
	for x in [6.8,10.6,17.4,21.2]:
		m.box("teal",Vector3(x,1.903,17.613),Vector3(.364,3.69,.031))
		for rib in [-.127,0.,.127]:
			m.box("tin",Vector3(x+rib,1.903,17.653),Vector3(.043,3.69,.069),.005)
		m.box("oxide",Vector3(x,.238,17.3),Vector3(.723,.476,.817),.014)
		m.box("tin",Vector3(x,3.616,17.3),Vector3(.732,.226,.79),.012)
	m.box("teal",Vector3(14,3.716,17.747),Vector3(15.67,.059,.08))
	m.box("tin",Vector3(14,3.673,17.748),Vector3(15.71,.035,.119))

func _overbench(length: float, botany: bool) -> void:
	# A hanging power track and twin diffusers. A twisted flex leads
	# down to a hood with pinned elbows on the technical benches.
	var end := length*.5-.13
	for side in [-1.,1.]:
		m.cyl("tin",Vector3(end*side,3.235,0),.022,1.445)
		m.cyl("iron",Vector3(end*side,3.927,0),.117,.039,16)
		m.cyl("cream",Vector3(end*side,2.796,0),.054,.186,16)
		m.box("tin",Vector3(side*end,2.576,0),Vector3(.1,.108,.662),.009)
		m.box("cream",Vector3(0,2.516,side*.262),Vector3(length,.096,.223),.016)
		m.box("tile",Vector3(0,2.462,side*.262),Vector3(length-.18,.026,.184),.008)
	m.box("teal",Vector3(0,2.559,0),Vector3(length,.174,.196),.012)
	for pos in [-end*.7,0.,end*.7]:
		m.box("iron",Vector3(pos,2.564,.105),Vector3(.235,.112,.027),.008)
		for i in 3:
			m.cyl("orange" if i==0 else "cream",Vector3(pos-.07+.069*i,2.564,.127),.023,.024,10,Vector3.BACK)
	if botany:
		for x in [-.5,.5]:
			m.cyl("tin",Vector3(x,2.335,0),.015,.332)
			m.cyl("teal",Vector3(x,2.148,0),.046,.098)
			m.tube("cream",Vector3(x,2.106,0),Vector3(x,2.04,0),.039,.099,16)
		return
	var pivot := Vector3(-end*.51,2.491,0)
	var hinge := pivot+Vector3(.46,-.307,.082)
	var tip := hinge+Vector3(-.27,-.398,.077)
	m.tube("tin",pivot,hinge,.068,.068,16)
	m.tube("tin",hinge,tip,.062,.062,16)
	for point: Vector3 in [pivot,hinge,tip]:
		m.cyl("iron",point,.087,.156,16,Vector3.BACK)
		m.cyl("cream",point,.031,.173,12,Vector3.BACK)
	m.tube("teal",tip,tip+Vector3.DOWN*.168,.071,.2,24)
	m.cyl("tin",tip+Vector3.DOWN*.169,.207,.024,24)
	m.cyl("iron",tip+Vector3.DOWN*.187,.184,.016,24)

func _glass() -> void:
	m = site.outside
	# Retain the bent gates. A cast collar, radial flutes and iron
	# lamp arm are bolted to the two existing entry posts.
	for s in [-1.,1.]:
		m.push_at(Vector3(1.55*s,0,-15.45))
		for height in [.495,.658,2.453,2.696]:
			m.cyl("teal",Vector3(0,height,0),.153,.096,20)
			m.cyl("iron",Vector3(0,height+.055,0),.162,.017,20)
		for n in 10:
			m.cyl("teal",Vector3(0,1.55,.097).rotated(Vector3.UP,n*TAU/10.),.018,1.724,8)
		m.box("teal",Vector3(0,2.588,-.087),Vector3(.234,.352,.124),.017)
		m.pop()
		_hang(SHOP,"lantern",Vector3(1.55*s,2.59,-15.596),180.)
	for j in 7:
		var x := -.9+.3*j
		m.cyl("teal",Vector3(x,3.087,-15.455),.021,.335)
		m.cyl("oxide",Vector3(x,3.016,-15.455),.058,.083,12,Vector3.BACK)
	m.box("teal",Vector3(0,2.919,-15.455),Vector3(3.1,.068,.085),.008)
	# Limestone coping follows the eight masonry faces. The recessed
	# bands turn the mitres and the bent rail is socketed in each joint.
	for i in 8:
		m.push_at(Vector3.ZERO,Vector3(0,i*45,0))
		m.box("shell",Vector3(0,.636,2.9564),Vector3(2.623,.092,.434),.017)
		m.box("oxide",Vector3(0,.55,3.144),Vector3(2.583,.04,.042))
		var left := Vector3(-1.255,.947,3.03)
		m.cyl("teal",left-Vector3.UP*.157,.028,.313)
		m.cyl("tin",left-Vector3.UP*.242,.063,.072,16)
		m.cyl("iron",left,.047,.084,16)
		m.cyl("teal",Vector3(0,.945,3.03),.032,2.511,14,Vector3.RIGHT)
		m.pop()
	for row in [Vector2(3.2,4.),Vector2(-3.6,4.4)]:
		m.push_at(Vector3(11.4,0,row.x))
		for s in [-1.,1.]:
			var z: float = s*(row.y*.5-.245)
			m.cyl("oxide",Vector3(0,1.409,z),.06,2.345,12)
			m.cyl("teal",Vector3(0,.74,z),.086,.335)
			m.cyl("teal",Vector3(0,2.501,z),.102,.17)
			m.cyl("tin",Vector3(0,1.188,z-.085),.028,.169,12,Vector3.BACK)
			_valve(Vector3(0,1.188,z-.166))
		m.cyl("oxide",Vector3(0,2.518,0),.058,row.y-.34,14,Vector3.BACK)
		for n in 5:
			var z: float = (.5*n-1.)*(row.y*.5-.547)
			m.cyl("teal",Vector3(0,2.518,z),.076,.105,12,Vector3.BACK)
			for s in [-1.,1.]:
				var at := Vector3(s*.317,2.465,z)
				m.tube("tin",Vector3(0,2.502,z),at,.022)
				m.cyl("iron",at,.034,.079)
				m.tube("orange",at+Vector3.DOWN*.035,at+Vector3.DOWN*.084,.018,.047,12)
		m.pop()

func _valve(at: Vector3) -> void:
	m.cyl("orange",at,.027,.056,12,Vector3.BACK)
	for n in 16:
		var spoke := Vector3.RIGHT.rotated(Vector3.BACK,n*TAU/16.)*.127
		m.tube("orange",at+spoke,at+spoke.rotated(Vector3.BACK,TAU/16.),.014)
		if n%4==0:
			m.tube("orange",at,at+spoke,.011)

func _rack() -> void:
	# The hooks left on the smoke rail curl back away from the aisle.
	m.push_at(Vector3(-9.829,2.524,0),Vector3(0,90,0))
	for side in [-1.,1.]:
		var end := Vector3(1.45*side,0,.486)
		m.box("iron",Vector3(1.45*side,-.19,.024),Vector3(.11,.538,.056),.006)
		m.tube("oxide",end,Vector3(1.45*side,0,.012),.042)
		m.tube("oxide",end,Vector3(1.45*side,-.419,.042),.032)
	m.cyl("iron",Vector3(0,0,.486),.048,3.154,16,Vector3.RIGHT)
	for slot in [-1.16,-.918,-.472,-.297,.371,.823,1.14]:
		var base := Vector3(slot,0,.486)
		m.cyl("oxide",base,.064,.042,14,Vector3.RIGHT)
		var start := base+Vector3.DOWN*(.211+.09*sin(19.*slot))
		m.tube("iron",base,start,.015)
		for n in 8:
			var next := start+Vector3.DOWN.rotated(Vector3.RIGHT,-PI*n/7.)*.037
			m.tube("iron",start,next,.014,.015 if n<7 else .004)
			start = next
	m.pop()

func _quarters() -> void:
	_porch([-4.36,-1.65,1.2,4.36,7.95,11.36],7.51,2.59,"white")
	_hang(HOME,"plate_shelf",Vector3(-11.33,1.842,.592),90.)
	_hang(HOME,"rail",Vector3(3.895,1.923,5.332),180.)
	_hang(SHOP,"vent",Vector3(10.76,2.419,-5.691),180.)
	_hang(SHOP,"gas_service",Vector3(-6.359,.698,-5.685),180.)
	_hang(STREET,"entry_mat",Vector3(-7.66,.061,4.867))
	_hang("market","noticeboard",Vector3(6.358,1.793,2.874))

func _lodge() -> void:
	_keys()
	_hang(SHOP,"drop_tray",Vector3(-16.069,1.204,.732))
	_hang(HOME,"loose_pages",Vector3(-17.21,1.204,.668))
	_hang(HOME,"rail",Vector3(8.815,1.772,-2.069),180.)
	_hang("market","noticeboard",Vector3(16.925,1.717,-8.827))
	_hang(HOME,"sorrel",Vector3(-.272,1.737,3.473))
	_hang(HOME,"fern",Vector3(-.793,1.721,3.473))
	_hang(HOME,"pegboard",Vector3(-9.275,2.131,.693))
	_hang(SHOP,"pipe_switch",Vector3(-25.238,1.623,1.165))
	_porch([-21.35,-18.45,-14.06,-11.15,-8.25,-5.27,-.7,2.45,5.3,8.55,12.39,15.07,19.4,21.35],11.41,2.59,"white")
	_hang(HOME,"landscape",Vector3(-11.067,1.854,3.56),-90.)
	_hang(HOME,"fern",Vector3(-11.067,1.901,2.512),-90.)
	_hang(HOME,"sorrel",Vector3(-11.067,1.861,4.644),-90.)
	for i in 5:
		var pos := Vector3(-5.36+6.5*i,1.68,.525)
		m.box("wood",pos,Vector3(.334,.244,.034),.01)
		m.box("teal",pos+Vector3.FORWARD*.023,Vector3(.292,.207,.016),.006)
		var label := Label3D.new()
		label.name = "Room"+str(i+1)
		label.text = "%02d"%(i+1)
		label.pixel_size = .00246
		label.font_size = 64
		label.outline_size = 0
		label.modulate = Color("ecdfb9")
		label.position = pos+Vector3.FORWARD*.036
		label.rotation.y = PI
		label.visibility_range_end = 25.
		label.shaded = true
		host.add_child(label)
	_hang(STREET,"entry_mat",Vector3(-2.441,.061,8.295))
	_hang(HOME,"rail",Vector3(.599,1.881,8.826),180.)
	_hang(SHOP,"gas_service",Vector3(-37.337,.832,-10.699),180.)
	_hang(DINER,"hills",Vector3(-13.791,1.977,-8.834))
	_hang(HOME,"plate_shelf",Vector3(-40.874,1.732,.832),180.)

func _bedhead(pose: Transform3D) -> void:
	# All ward beds retain their wall plugs and date plates. The movable
	# triage bed has a separate pair of ceiling service outlets.
	if pose.origin.z>2.7:
		return
	var x := pose.origin.x
	m.push_at(Vector3(x,1.493,1.169))
	m.box("cream",Vector3.ZERO,Vector3(1.172,.21,.122),.014)
	m.box("iron",Vector3(0,.08,.065),Vector3(1.121,.018,.027))
	m.box("teal",Vector3(0,-.038,.074),Vector3(.889,.06,.038))
	for sign_ in [-1.,1.]:
		m.box("tile",Vector3(.47*sign_,-.016,.071),Vector3(.119,.121,.024),.006)
		m.cyl("iron",Vector3(.47*sign_,-.016,.092),.036,.018,12,Vector3.BACK)
		m.cyl("tin",Vector3(.229*sign_,-.026,.102),.043,.058,12,Vector3.BACK)
		m.cyl("orange" if sign_>0 else "cream",Vector3(.229*sign_,-.026,.148),.034,.047,12,Vector3.BACK)
	m.box("cream",Vector3(.13,.773,.004),Vector3(.059,1.456,.051))
	m.pop()

func _ranger() -> void:
	_porch([-7.86,-5.52,-2.82,1.82,4.7,6.86],12.21,2.78,"white")
	_hang("market","noticeboard",Vector3(-2.935,1.766,8.073),90.)
	_hang(SHOP,"vent",Vector3(16.842,2.589,10.184))
	_hang(SHOP,"pipe_switch",Vector3(26.482,1.339,10.167))
	_hang(HOME,"landscape",Vector3(10.27,1.79,-2.072),180.)
	_hang("market","noticeboard",Vector3(-7.929,1.724,-6.236),90.)
	_hang(HOME,"rail",Vector3(1.931,2.031,3.137),-90.)
	_panel(Vector3(11.071,2.347,10.171),0.,"TRIAGE",1.76,.436)
	# Curtain runners hung over the emergency trolleys.
	for x in [5.4,7.8]:
		m.push_at(Vector3(x,2.497,3.))
		for end in [-1.,1.]:
			m.cyl("tin",Vector3(0,.339,end*1.29),.015,.7)
			m.cyl("iron",Vector3(0,.68,end*1.29),.059,.053)
		m.box("cream",Vector3.ZERO,Vector3(.062,.074,2.71),.009)
		for j in 12:
			m.cyl("tin",Vector3(0,-.066,-1.194+.169*j),.014,.107)
		m.pop()

func _cold() -> void:
	_hang(SHOP,"pipe_switch",Vector3(-10.746,1.476,-29.432),180.)
	_hang(MOTOR,"meter_box",Vector3(36.222,1.673,-14.821),90.)
	_panel(Vector3(36.184,1.667,-16.372),90.,"RECEIVING",1.584,.424)
	_hang(MOTOR,"air_manifold",Vector3(-31.093,2.56,-2.903))
	_panel(Vector3(-3.525,1.691,-29.441),180.,"BAY   01",1.492,.634)
	_panel(Vector3(36.184,1.667,-7.252),90.,"BAY   03",1.492,.634)
	_hang(HOME,"landscape",Vector3(5.93,1.69,21.501),-90.)
	_hang(DINER,"hills",Vector3(11.209,1.822,18.073))
	for pos in [Vector3(-27.,2.815,-29.098),Vector3(-32.96,2.815,-15.936),Vector3(-21.21,2.815,-15.936)]:
		m.push_at(pos)
		_air_handler()
		m.pop()
	m = site.outside
	for x in [-31.5,-22.5]:
		m.push_at(Vector3(x,4.188,-29.39),Vector3(0,180,0))
		_air_handler()
		m.pop()
	m = site.inside

func _air_handler() -> void:
	# Downturned drip tray with three cylindrical fan shrouds.
	m.box("cream",Vector3(0,0,.292),Vector3(3.003,.869,.643),.025)
	m.box("teal",Vector3(0,-.409,.416),Vector3(3.124,.085,.922),.012)
	m.box("tin",Vector3(0,.455,.421),Vector3(3.093,.058,.886),.012)
	for x in [-.948,0.,.948]:
		m.push_at(Vector3(x,0,.625))
		m.cyl("tin",Vector3.ZERO,.36,.079,28,Vector3.BACK)
		m.cyl("iron",Vector3(0,0,.044),.324,.032,28,Vector3.BACK)
		for j in 5:
			m.box("tin",Vector3(0,.174,.068).rotated(Vector3.BACK,j*TAU/5.),Vector3(.09,.234,.015),.006,Vector3(0,0,72*j-21))
		m.cyl("teal",Vector3(0,0,.084),.092,.043,16,Vector3.BACK)
		for j in range(-4,5):
			m.cyl("tin",Vector3(j*.071,0,.105),.007,2.*sqrt(.323*.323-j*j*.071*.071),6)
		m.box("tin",Vector3(0,0,.115),Vector3(.689,.021,.016))
		m.pop()
	for x in [-1.343,1.343]:
		m.box("iron",Vector3(x,-.476,.323),Vector3(.067,.051,.709))
		m.tube("iron",Vector3(x,-.622,.024),Vector3(x,-.479,.61),.027)

func _tackle(at: Vector3, yaw: float, rods: int, vacant: int) -> void:
	m.push_at(at,Vector3(0,yaw,0))
	var length := rods*.203+.172
	for h in [.23,1.342]:
		m.box("wood",Vector3(0,h,.071),Vector3(length,.081,.176),.011)
		for s in [-1.,1.]:
			m.box("iron",Vector3(s*(length*.5-.053),h-.074,.022),Vector3(.06,.19,.048),.005)
			m.cyl("tin",Vector3(s*(length*.5-.053),h-.109,.056),.015,.023,10,Vector3.BACK)
	for i in rods:
		if i==vacant:
			continue
		var x := (i-(rods-1)*.5)*.203
		var height := 2.106+.052*((i*7)%6)
		m.push_at(Vector3(x,0,.18))
		m.cyl("iron",Vector3(0,.404,0),.024,.394)
		m.tube("wood",Vector3(0,.301,0),Vector3(0,.508,0),.026,.032,12)
		m.tube("iron",Vector3(0,.54,0),Vector3(0,height,0),.018,.004)
		for step in [.561,.817,1.36,1.711,2.032]:
			m.cyl("orange" if i%2 else "teal",Vector3(0,step,0),.021,.034,10)
			m.cyl("tin",Vector3(0,step,.021),.008,.026,8,Vector3.BACK)
		m.cyl("teal",Vector3(0,.61,.062),.066,.092,14,Vector3.RIGHT)
		m.cyl("tin",Vector3(0,.61,.062),.054,.109,14,Vector3.RIGHT)
		m.cyl("iron",Vector3(.067,.612,.068),.013,.074,10,Vector3.RIGHT)
		m.tube("iron",Vector3(.088,.611,.062),Vector3(.088,.653,.095),.009)
		m.tube("tin",Vector3(0,.675,.062),Vector3(0,2.032,.032),.002)
		m.pop()
	m.pop()

func _float_line(at: Vector3, yaw: float) -> void:
	m.push_at(at,Vector3(0,yaw,0))
	for s in [-1.,1.]:
		m.box("iron",Vector3(1.284*s,0,.076),Vector3(.083,.216,.176),.005)
		m.cyl("tin",Vector3(1.284*s,0,.196),.039,.145,12,Vector3.BACK)
	var prior := Vector3(-1.284,0,.212)
	for i in 10:
		var end := Vector3((i-4)*.2568,-.232*sin((i+1)*PI/10.),.214)
		m.tube("check",prior,end,.013)
		prior = end
		if i==9 or i==2 or i==7:
			continue
		var drop := .158+.033*(i*5%6)
		var tip := end+Vector3.DOWN*drop
		m.tube("check",end,tip,.008)
		m.tube("teal" if i==3 else "orange",tip,tip-Vector3.UP*.187,.032,.091,16)
		m.cyl("cream",tip-Vector3.UP*.221,.091,.069,16)
		m.tube("orange",tip-Vector3.UP*.255,tip-Vector3.UP*.329,.091,.034,16)
	m.pop()

func _marina() -> void:
	_tackle(Vector3(1.925,.061,2.668),-90.,8,3)
	_tackle(Vector3(-16.568,.061,2.527),-90.,5,1)
	_hang(MOTOR,"air_manifold",Vector3(10.224,2.574,.127))
	_panel(Vector3(6.236,1.673,7.689),0.,"OUTBOARDS",1.544,.412)
	_hang(SHOP,"pipe_switch",Vector3(16.666,1.52,1.267),90.)
	_hang(HOME,"sorrel",Vector3(14.36,1.87,-.071),180.)
	m = site.outside
	_float_line(Vector3(-6.744,2.692,7.657),0.)
	_float_line(Vector3(-20.526,2.662,-6.657),180.)

func _visitor() -> void:
	# The deep soffit between the two pilasters is open to the lobby.
	# Set the blades above the walkways and leave the lamp row visible.
	m = site.outside
	for side in [-1.,1.]:
		var x: float = side*8.2
		m.box("teal",Vector3(x,1.95,21.361),Vector3(.694,3.744,.039))
		for k in range(-2,3):
			m.box("tin",Vector3(x+k*.118,1.95,21.403),Vector3(.037,3.744,.074),.005)
		m.box("oxide",Vector3(x,.216,21.),Vector3(1.029,.408,.899),.017)
		m.box("tin",Vector3(x,3.656,21.),Vector3(1.063,.259,.903),.009)
		for k in 4:
			m.box("wood",Vector3(x-side*(k+1)*.277,3.155,21.224),Vector3(.054,1.319,.409),.008,Vector3(0,29,0))
		m.box("teal",Vector3(x-side*.542,2.486,21.224),Vector3(1.37,.091,.426),.006)
	m.box("teal",Vector3(0,3.796,21.478),Vector3(17.974,.116,.243))
	m = site.inside
	_hang(STREET,"entry_mat",Vector3(.51,.06,17.32))
	_hang(HOME,"fern",Vector3(9.306,1.783,17.773),180.)
	_hang(HOME,"sorrel",Vector3(9.819,1.783,17.773),180.)
	_hang(HOME,"landscape",Vector3(10.186,1.758,-5.907))
	_hang(HOME,"landscape",Vector3(-5.105,1.793,11.538),-90.)
	_hang(HOME,"fern",Vector3(-5.105,1.858,10.521),-90.)
	_hang(HOME,"sorrel",Vector3(-5.105,1.791,9.884),-90.)
	_hang(HOME,"loose_pages",Vector3(3.916,1.165,11.228))

func _panel(at: Vector3, yaw: float, text: String, width: float, height: float) -> void:
	var save := m
	m = site.outside
	m.push_at(at,Vector3(0,yaw,0))
	m.box("iron",Vector3(0,0,-.028),Vector3(width+.055,height+.055,.096),.01)
	m.box("cream",Vector3(0,0,.021),Vector3(width,height,.027),.009)
	m.box("teal",Vector3(0,0,.038),Vector3(width-.052,height-.052,.015),.005)
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			m.cyl("tin",Vector3(x*(width*.5-.059),y*(height*.5-.059),.049),.013,.015,10,Vector3.BACK)
	var label := Label3D.new()
	label.name = text.to_pascal_case()
	label.text = text
	label.shaded = true
	label.font_size = 64
	label.pixel_size = minf((width-.247)/(text.length()*49.),height*.01)
	label.outline_size = 0
	label.modulate = Color("fff4d6")
	label.visibility_range_end = 70.
	label.transform = m.xform.translated_local(Vector3(0,0,.052))
	host.add_child(label,true)
	m.pop()
	m = save

func _keys() -> void:
	# Slotted return board and the removable oval tags behind check-in.
	m.push_at(Vector3(-17.337,1.699,-1.923))
	m.box("wood",Vector3.ZERO,Vector3(2.174,1.056,.072),.012)
	m.box("iron",Vector3(0,0,.047),Vector3(2.054,.919,.024),.01)
	for row in 4:
		m.box("wood",Vector3(0,-.453+.303*row,.118),Vector3(2.147,.042,.144),.005)
	for i in 8:
		m.box("wood",Vector3((i-3.5)*.285,0,.119),Vector3(.032,.917,.144),.005)
		if i==7:
			continue
		var x := (i-3)*.285
		m.cyl("tin",Vector3(x,-.193,.097),.012,.126,8,Vector3.BACK)
		if i in [0,2,3,5]:
			m.tube("tin",Vector3(x,-.18,.135),Vector3(x,-.27,.139),.008)
			m.sphere("teal" if i%2 else "orange",Vector3(x,-.299,.144),Vector3(.033,.049,.014),2)
		if i in [1,4,5]:
			m.box("cream",Vector3(x,.284,.13),Vector3(.195,.21,.014),0,Vector3(-23,0,0))
	m.pop()
	_panel(Vector3(-17.333,2.514,-1.922),0.,"GULF  LODGE",2.292,.425)

func _planter() -> void:
	# A steel reveal follows the four faces of the existing palm bed.
	# Keep its collision, soil and planting.
	m.push_at(Vector3(14,0,2))
	for n in 4:
		m.push_at(Vector3.ZERO,Vector3(0,90*n,0))
		m.box("teal",Vector3(0,.361,1.707),Vector3(3.385,.478,.038),.012)
		m.box("tin",Vector3(0,.625,1.709),Vector3(3.462,.053,.048),.007)
		m.box("shell",Vector3(.096,.76,1.563),Vector3(3.11,.081,.298),.012)
		for j in 16:
			m.box("wood",Vector3((j-7.5)*.201,.363,1.729),Vector3(.066,.406,.027),.006)
		m.pop()
	m.pop()
