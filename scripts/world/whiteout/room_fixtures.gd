extends RefCounted
## Map-local fittings. Built once in metres, batched like the existing props.
## +Z faces the user. Keep walk-in bays hollow in the collision pass too.
const STEEL := "steel"
const Furniture := preload("res://scripts/world/whiteout/furniture.gd")
const DARK := "steel_dark"
const WHITE := "metal_white"
const BLUE := "metal_blue"
const GRIP := "rubber"
const KINDS := ["rinse_station","shower_bay","wc_screen","wash_sink","meal_counter","tray_counter","linen_cart","weight_rack","gym_bench",
	"laundry_pair","folding_station","reel_cradle","convector","duplex_filter","heat_station"]
static var cache := {}
var m := MeshKit.new()
var boxes := []

static func entry(kind: String) -> Dictionary:
	if kind in Furniture.JOBS or kind=="transfer_bench":
		return Furniture.entry(kind)
	if kind not in KINDS:
		return Props.entry(kind)
	if not cache.has(kind):
		var item := new()
		item.call(kind)
		var mesh := item.m.build()
		preload("res://scripts/world/whiteout/shift_props.gd").finish_mesh(mesh)
		cache[kind] = {"mesh":mesh,"cols":item.boxes,"info":{"surface":"metal"}}
	return cache[kind]

func _solid(p: Vector3, size: Vector3) -> void:
	boxes.append([p,size])

# Floor-mounted service skids. Housing, pipework and renewable seals have
# separate material responses. +Z is the service face. Only the channels
# reach grade, with the top connections supported back to the wall in Finishes.
const Fabrication := preload("res://scripts/world/whiteout/fabrication.gd")
const RAIL := "pbr_steel_dark@aged"
const WET := "pbr_stainless_brushed@aged"
const SEAL := "pbr_rubber_black"
const WHEEL := "pbr_metal_painted_red@damaged"
const ENAMEL := "pbr_metal_painted_white@aged"
const COAT := "pbr_metal_painted_blue@aged"

func _skid() -> void:
	_solid(Vector3(0,.108,0),Vector3(1.48,.216,.88))
	for sign_x: int in [-1,1]:
		var x := .594*sign_x
		m.box(RAIL,Vector3(x,.075,0),Vector3(.142,.108,.88),.007)
		m.box(WET,Vector3(x,.124,0),Vector3(.154,.015,.88),.003)
		for sign_z: int in [-1,1]:
			var z := .372*sign_z
			m.box(SEAL,Vector3(x,.013,z),Vector3(.168,.026,.133),.005)
			m.cyl(WET,Vector3(x,.148,z),.022,.034,6)
	for z: float in [-.265,.171]:
		m.box(COAT,Vector3(0,.175,z),Vector3(1.48,.09,.098),.007)
		m.box(RAIL,Vector3(0,.17,z+.05),Vector3(1.452,.041,.009),.002)

func _handwheel(at: Vector3, paint: String) -> void:
	# Radius follows a cast wheel. A dished spider gives the hand clearance.
	m.cyl(WET,at-Vector3.BACK*.092,.018,.197,12,Vector3.BACK)
	m.cyl(RAIL,at-Vector3.BACK*.047,.045,.042,8,Vector3.BACK)
	m.cyl(WET,at,.023,.026,6,Vector3.BACK)
	for i in 32:
		var rim := Vector3.UP.rotated(Vector3.BACK,i*TAU/32)*.121
		var end := rim.rotated(Vector3.BACK,TAU/32)
		m.tube(paint,at+rim,at+end,.011,-1,8,false)
		if i%8==0:
			m.tube(paint,at-Vector3.BACK*.011,at+rim,.013,.008,8)
	# Rubbed portions of the outer enamel.
	for i: int in [3,4,21]:
		var rim := Vector3.UP.rotated(Vector3.BACK,i*TAU/32)*.121
		m.tube(WET,at+rim,at+rim.rotated(Vector3.BACK,TAU/32),.0119,-1,8,false)

func _gauge(p: Vector3, angle: float) -> void:
	m.cyl(RAIL,p-Vector3.BACK*.056,.025,.14,10,Vector3.BACK)
	m.cyl(WET,p,.112,.058,28,Vector3.BACK)
	m.cyl(SEAL,p+Vector3.BACK*.028,.101,.012,28,Vector3.BACK)
	var face := p+Vector3.BACK*.036
	m.cyl(ENAMEL,face,.094,.009,28,Vector3.BACK)
	for i in 21:
		var a := (i-10)*13.
		var mark := Vector3.UP.rotated(Vector3.BACK,deg_to_rad(a))
		m.box(WHEEL if i<3 else SEAL,face+mark*.078+Vector3.BACK*.006,
			Vector3(.004,.017 if i%5==0 else .008,.002),0,Vector3(0,0,a))
	var pin := face+Vector3.BACK*.011
	var arm := Vector3.UP.rotated(Vector3.BACK,deg_to_rad(angle))
	m.tube(SEAL,pin-arm*.022,pin+arm*.071,.007,.002,8)
	m.cyl(WHEEL,pin,.014,.018,12,Vector3.BACK)

func duplex_filter() -> void:
	_skid()
	for side: int in [-1,1]:
		var x := .339*side
		var vessel := Vector3(x,0,-.079)
		_solid(vessel+Vector3.UP*.903,Vector3(.527,1.365,.556))
		for leg: float in [-.166,.166]:
			for z: float in [-.265,.171]:
				m.box(COAT,Vector3(x+leg,.366,z),Vector3(.055,.304,.054),.004)
			m.box(COAT,Vector3(x+leg,.518,-.047),Vector3(.061,.057,.498),.005)
			m.cyl(WET,Vector3(x+leg,.518,.206),.017,.023,6,Vector3.BACK)
		m.tube(WET,vessel+Vector3.UP*.304,vessel+Vector3.UP*.468,.067,.245,28)
		m.cyl(WET,vessel+Vector3.UP*.907,.245,.88,32)
		m.cyl(COAT,vessel+Vector3.UP*.696,.249,.217,32)
		m.box(RAIL,Vector3(x,.686,.174),Vector3(.206,.121,.052),.008)
		m.box(ENAMEL,Vector3(x,.686,.201),Vector3(.194,.109,.007),.003)
		for stud: int in [-1,1]:
			m.cyl(WET,Vector3(x+.082*stud,.685,.206),.006,.006,8,Vector3.BACK)
		m.cyl(SEAL,vessel+Vector3.UP*1.348,.269,.017,28)
		for y: float in [1.321,1.377]:
			m.cyl(RAIL,vessel+Vector3.UP*y,.295,.04,32)
		for j in 8:
			var stud := vessel+Vector3(.272,0,0).rotated(Vector3.UP,j*PI/4)
			m.cyl(WET,stud+Vector3.UP*1.354,.018,.141,8)
			m.cyl(WET,stud+Vector3.UP*1.411,.028,.028,6)
		m.tube(WET,vessel+Vector3.UP*1.397,vessel+Vector3.UP*1.441,.239,.196,28)
		m.cyl(COAT,vessel+Vector3.UP*1.685,.055,.50,16)
		for y: float in [1.5,1.871]:
			m.cyl(WET,vessel+Vector3.UP*y,.078,.043,16)
		_gauge(Vector3(x,1.628,.076),-24. if side<0 else 42.)
		m.cyl(RAIL,Vector3(x,.976,.191),.069,.128,16,Vector3.BACK)
		_handwheel(Vector3(x,.976,.387),WHEEL)
		Fabrication.line(m,WET,[vessel+Vector3.UP*.359,Vector3(x,.254,-.079),Vector3(x,.254,-.346)],.044)
	m.cyl(RAIL,Vector3(0,.254,-.346),.059,.768,16,Vector3.RIGHT)

func heat_station() -> void:
	_skid()
	# Clamped plate pack, visible webs, four tie rods and bright nut faces.
	_solid(Vector3(0,.795,-.054),Vector3(1.196,1.152,.578))
	m.box(RAIL,Vector3(0,.808,-.047),Vector3(.899,1.051,.466),.026)
	for i in 22:
		var x := (i-10.5)*.041
		m.box(WET,Vector3(x,.819,-.047),Vector3(.032,1.073,.50),.008)
	for y: float in [.305,1.293]:
		for z: float in [-.308,.214]:
			m.cyl(RAIL,Vector3(0,y,z),.023,1.294,12,Vector3.RIGHT)
			for side: int in [-1,1]:
				m.cyl(WET,Vector3(.601*side,y,z),.044,.049,6,Vector3.RIGHT)
	for side: int in [-1,1]:
		m.box(COAT,Vector3(.515*side,.801,-.047),Vector3(.125,1.162,.612),.016)
		var x := .339*side
		Fabrication.line(m,COAT,[Vector3(x,1.937,-.079),Vector3(x,1.707,-.079),
			Vector3(.678*side,1.707,-.079),Vector3(.678*side,.917,-.079),
			Vector3(.56*side,.917,-.079)],.058)
		m.cyl(WET,Vector3(x,1.865,-.079),.085,.04,16)
		_gauge(Vector3(.678*side,1.537,.072),-51. if side<0 else 17.)
		Fabrication.line(m,RAIL,[Vector3(.554*side,.542,.053),Vector3(.681*side,.542,.053),
			Vector3(.681*side,.542,.301),Vector3(x,.542,.301),Vector3(x,.02,.301)],.051)
		m.cyl(WET,Vector3(x,.431,.301),.079,.125,16)
		m.cyl(RAIL,Vector3(x,.025,.301),.115,.05,16)
		_handwheel(Vector3(x,.431,.461),WHEEL)

# A spun door surround with a recessed dark gasket, indexed hinge and
# polished catch. The two drums share an isolation plinth and service panel.
func laundry_pair() -> void:
	_solid(Vector3(0,1.032,0),Vector3(.824,2.064,.89))
	m.box(GRIP,Vector3(0,.057,-.046),Vector3(.779,.114,.734),.017)
	for level in 2:
		m.push_at(Vector3(0,.544+level*.946,0))
		m.box(WHITE,Vector3(0,0,-.042),Vector3(.824,.927,.809),.015)
		m.box(STEEL,Vector3(0,-.422,.362),Vector3(.79,.044,.026),.004)
		m.box(BLUE,Vector3(0,.369,.366),Vector3(.79,.154,.023),.006)
		m.box(DARK,Vector3(-.095,.365,.381),Vector3(.302,.084,.031),.007)
		m.box("metal_galv",Vector3(-.301,.368,.388),Vector3(.088,.066,.031),.005)
		for i in 4:
			m.cyl("paint_orange" if i==3 else STEEL,Vector3(.105+i*.048,.368,.383),.014,.022,12,Vector3.BACK)
		m.cyl(GRIP,Vector3(.324,.369,.39),.056,.055,20,Vector3.BACK)
		m.cyl(WET,Vector3(.324,.369,.418),.043,.011,28,Vector3.BACK)
		m.box(RAIL,Vector3(-.097,.369,.398),Vector3(.238,.059,.004),.001)
		for i in 13:
			var a := (i-6)*21.
			var p := Vector3(.324,.369,.379)+Vector3.UP.rotated(Vector3.BACK,deg_to_rad(a))*.065
			m.box(ENAMEL,p,Vector3(.003,.009 if i%3 else .016,.003),0,Vector3(0,0,a))
		var needle := Vector3.UP.rotated(Vector3.BACK,deg_to_rad(42.*level-21))
		m.tube(RAIL,Vector3(.324,.369,.425)+needle*.022,Vector3(.324,.369,.425)+needle*.041,.003)
		for side in [-1,1]:
			m.cyl(WET,Vector3(.371*side,.315,.38),.005,.004,8,Vector3.BACK)
		m.box(SEAL,Vector3(-.301,.373,.405),Vector3(.067,.007,.006),.001)
		m.box(WET,Vector3(-.301,.354,.408),Vector3(.078,.009,.018),.002)
		m.push_at(Vector3(0,-.048,.367))
		m.cyl(GRIP,Vector3.ZERO,.322,.022,40,Vector3.BACK)
		m.tube(WET,Vector3.BACK*.009,Vector3.BACK*.044,.312,.301,48)
		m.tube(WET,Vector3.BACK*.044,Vector3.BACK*.053,.301,.26,48)
		m.cyl(DARK,Vector3.BACK*.059,.26,.016,40,Vector3.BACK)
		m.cyl(SEAL,Vector3.BACK*.066,.246,.014,48,Vector3.BACK)
		m.tube("glass_dirty",Vector3.BACK*.074,Vector3.BACK*.089,.227,.184,48)
		m.cyl("glass_dirty",Vector3.BACK*.089,.184,.009,48,Vector3.BACK)
		for j in 12:
			if j%6:
				var p := Vector3(.238,0,.074).rotated(Vector3.BACK,j*TAU/12)
				m.cyl(WET,p,.005,.007,8,Vector3.BACK)
		for j in 40:
			var a := Vector3(.282,0,.061).rotated(Vector3.BACK,j*TAU/40)
			m.tube("metal_galv",a,a.rotated(Vector3.BACK,TAU/40),.019,-1,8,false)
		m.box(DARK,Vector3(-.309,0,.036),Vector3(.069,.166,.077),.013)
		m.cyl(STEEL,Vector3(-.293,0,.074),.012,.159,12)
		m.box(WHITE,Vector3(.293,0,.073),Vector3(.079,.214,.062),.014)
		Fabrication.line(m,WET,[Vector3(.308,-.082,.087),Vector3(.308,-.082,.136),
			Vector3(.308,.082,.136),Vector3(.308,.082,.087)],.012,12)
		m.pop()
		m.pop()
	m.box(DARK,Vector3(0,2.023,-.041),Vector3(.821,.138,.784),.013)
	for i in 16:
		m.box(STEEL,Vector3((i-7.5)*.047,2.026,.354),Vector3(.019,.09,.021),.005)

# Stainless return frame, raised back stop and a rolled work edge. The
# bound folds and transfer docket are set dressing, separate from the shelves.
func folding_station() -> void:
	_solid(Vector3(0,.462,0),Vector3(1.84,.924,.78))
	for side in [-1,1]:
		var x: float = .824*side
		for z in [-.312,.312]:
			m.cyl(GRIP,Vector3(x,.026,z),.044,.052,12)
			m.box(STEEL,Vector3(x,.466,z),Vector3(.053,.856,.053),.005)
		m.box(STEEL,Vector3(x,.245,0),Vector3(.042,.042,.64))
	m.box(BLUE,Vector3(0,.242,0),Vector3(1.634,.048,.562),.009)
	m.box(WHITE,Vector3(0,.903,0),Vector3(1.84,.066,.78),.013)
	m.cyl(STEEL,Vector3(0,.908,.385),.022,1.834,18,Vector3.RIGHT)
	m.box(BLUE,Vector3(0,1.002,-.376),Vector3(1.84,.152,.028),.004)
	for pile in 2:
		for i in 5-pile*2:
			m.push_at(Vector3(-.591+pile*.63+.018*cos(i),.936+i*.067,-.061),Vector3(0,4*sin(i+pile),0))
			var mat := "pbr_fabric_white" if pile else "pbr_fabric_tan"
			m.box(mat,Vector3(0,.035,0),Vector3(.517,.07,.489),.025)
			m.cyl(mat,Vector3(0,.038,.232),.033,.489,14,Vector3.RIGHT)
			m.box("pbr_fabric_blue",Vector3(.183,.035,.265),Vector3(.064,.032,.004))
			m.pop()
	m.push_at(Vector3(.616,.942,.063),Vector3(0,-14,0))
	m.box("cardboard",Vector3.ZERO,Vector3(.256,.012,.356),.005)
	m.box("paper",Vector3.UP*.01,Vector3(.222,.009,.311))
	m.box(STEEL,Vector3(0,.021,-.136),Vector3(.097,.016,.045),.004)
	for i in 11:
		var y := -.087+i*.02
		m.box(DARK,Vector3(-.013,.015,y),Vector3(.163,.002,.002))
		if i<7:
			m.box(COAT,Vector3(-.082,.016,y-.005),Vector3(.023,.002,.005))
	m.push_at(Vector3(.091,.022,.043),Vector3(0,-7,0))
	m.cyl(COAT,Vector3.ZERO,.006,.139,12,Vector3.BACK)
	m.cyl(RAIL,Vector3.BACK*.059,.008,.049,12,Vector3.BACK)
	m.tube(WET,Vector3.FORWARD*.069,Vector3.FORWARD*.079,.006,.001,10)
	m.pop()
	m.pop()

func reel_cradle() -> void:
	_solid(Vector3(0,.54,0),Vector3(1.48,1.08,.849))
	for side in [-1,1]:
		var x: float = .639*side
		m.box(DARK,Vector3(x,.064,0),Vector3(.179,.128,.846),.012)
		for z in [-.34,.34]:
			m.tube(BLUE,Vector3(x,.09,z),Vector3(x,.671,0),.051,-1,8)
		m.cyl(DARK,Vector3(x,.662,0),.117,.197,16,Vector3.RIGHT)
		m.cyl("wood",Vector3(side*.467,.662,0),.417,.067,32,Vector3.RIGHT)
		m.cyl(STEEL,Vector3(side*.509,.662,0),.15,.034,16,Vector3.RIGHT)
	m.cyl(STEEL,Vector3(0,.662,0),.057,1.5,16,Vector3.RIGHT)
	m.cyl(GRIP,Vector3(0,.662,0),.32,.89,32,Vector3.RIGHT)
	for i in 20:
		m.cyl(DARK if i!=4 else "paint_orange",Vector3(-.408+i*.043,.662,0),.334,.029,32,Vector3.RIGHT)

func convector() -> void:
	_solid(Vector3(0,.563,0),Vector3(1.04,1.126,.568))
	for x in [-.389,.389]:
		m.box(DARK,Vector3(x,.047,0),Vector3(.136,.094,.555),.015)
	m.box(BLUE,Vector3(0,.598,0),Vector3(1.039,1.039,.556),.022)
	m.box(DARK,Vector3(0,.61,.28),Vector3(.977,.931,.038),.011)
	for i in 12:
		m.box("metal_grey",Vector3(0,.203+i*.065,.324),Vector3(.86,.022,.089),.004,Vector3(24,0,0))
	for s in [-1,1]:
		m.box(STEEL,Vector3(.46*s,.593,.303),Vector3(.026,.902,.042),.004)
		m.cyl(STEEL,Vector3(.46*s,.994,.334),.017,.031,6,Vector3.BACK)
	m.box(WHITE,Vector3(0,1.019,.304),Vector3(.34,.071,.009))
	m.box("paint_orange",Vector3(-.093,1.019,.311),Vector3(.12,.046,.006))

# Enamel side sheets, crimped corners and adjustable shoes. The partition
# extends beyond the bowl, screening the occupant from the entrance.
func _sides(half: float, depth: float, height: float) -> void:
	for s in [-1,1]:
		var x: float = s*half
		m.box(BLUE,Vector3(x,height*.5+.06,0),Vector3(.028,height-.12,depth),.006)
		_solid(Vector3(x,height*.5,0),Vector3(.045,height,depth))
		for end in [-1,1]:
			var z: float = (depth*.5-.023)*end
			m.box(STEEL,Vector3(x,height*.5+.04,z),Vector3(.041,height-.08,.043),.006)
			m.cyl(DARK,Vector3(x,.05,z),.025,.10)
			m.cyl(STEEL,Vector3(x,.015,z),.047,.03,12)
			for y in [.19,height-.09]:
				m.cyl(DARK,Vector3(x,y,z+end*.023),.009,.008,8,Vector3.BACK)
		m.box(STEEL,Vector3(x,height,.0),Vector3(.04,.023,depth),.005)
		# Outside the stall, a pressed nameplate and a sacrificial kick strip.
		var face := Vector3(x+s*.018,1.542,.18)
		m.box(WHITE,face,Vector3(.011,.157,.38),.005)
		m.box(DARK,face+Vector3(.007*s,.047,0),Vector3(.005,.034,.366))
		for j in 7:
			m.box(DARK,face+Vector3(.007*s,-.023,(j-3)*.034),Vector3(.005,.039,.011+.003*(j%3)))
		m.box("metal_galv",Vector3(x+s*.018,.23,0),Vector3(.011,.173,.853),.004)

func wc_screen() -> void:
	_sides(.506,.94,1.87)
	m.box(WHITE,Vector3(0,.55,-.465),Vector3(.996,1.05,.05),.009)
	_solid(Vector3(0,.55,-.465),Vector3(.996,1.05,.05))
	m.box(STEEL,Vector3(0,1.08,-.45),Vector3(1.01,.023,.087),.005)
	m.box(DARK,Vector3(.465,.74,.16),Vector3(.065,.16,.173),.01)
	m.cyl("paper",Vector3(.385,.74,.17),.066,.101,18,Vector3.RIGHT)
	m.cyl("cardboard",Vector3(.332,.74,.17),.023,.007,12,Vector3.RIGHT)
	m.box("paper",Vector3(.384,.684,.235),Vector3(.096,.128,.004))

func shower_bay() -> void:
	_sides(.57,.94,2.22)
	m.box(WHITE,Vector3(0,1.11,-.441),Vector3(1.13,2.22,.058),.013)
	_solid(Vector3(0,1.11,-.441),Vector3(1.13,2.22,.058))
	m.box("tile",Vector3(0,.025,0),Vector3(1.105,.05,.916),.012)
	m.box(STEEL,Vector3(0,.054,.443),Vector3(1.106,.034,.044),.007)
	m.box(DARK,Vector3(0,.053,-.267),Vector3(.84,.007,.104))
	for i in 26:
		m.box(STEEL,Vector3((i-12.5)*.032,.058,-.267),Vector3(.018,.009,.103))
	for s in [-1,1]:
		var x: float = .129*s
		m.cyl(STEEL,Vector3(x,.556,-.362),.017,1.02,12)
		m.cyl(DARK,Vector3(x,.067,-.362),.045,.032,12)
		for y in [.34,.87]:
			m.box(STEEL,Vector3(x,y,-.388),Vector3(.059,.028,.062),.006)
		m.cyl(DARK,Vector3(x,1.067,-.333),.041,.086,12,Vector3.BACK)
		m.cyl(STEEL,Vector3(x,1.067,-.282),.034,.026,16,Vector3.BACK)
		m.cyl("medical_red" if s<0 else BLUE,Vector3(x,1.067,-.266),.021,.009,12,Vector3.BACK)
	m.cyl(STEEL,Vector3(0,1.067,-.362),.038,.38,16,Vector3.RIGHT)
	m.cyl(STEEL,Vector3(0,1.557,-.363),.018,.988,12)
	m.cyl(STEEL,Vector3(0,2.04,-.245),.018,.27,12,Vector3.BACK)
	var head := Vector3(0,1.988,-.089)
	m.tube(STEEL,Vector3(0,2.04,-.119),head,.024,.091,18)
	m.cyl(DARK,head,.087,.022,20,Vector3(0,-1,.4).normalized())
	# Pull the curtain to one end. Return the hem over the rail with clips.
	m.cyl(STEEL,Vector3(0,2.129,.378),.016,1.14,12,Vector3.RIGHT)
	for i in 7:
		var x := -.526+.047*i
		m.cyl(STEEL,Vector3(x,2.083,.378),.008,.111)
	# The folded sheet hangs from the clips with a flared lower hem.
	# Keep both faces and the existing clear standing area in the bay.
	var previous := []
	var heights := [2.049,1.871,1.781,1.755,1.172,.523,.225,.184,.147]
	for j in heights.size():
		var row := []
		var v := float(j)/(heights.size()-1)
		for i in 37:
			var u := i/36.
			var x := -.526+u*(.282+.037*v)+.007*v*sin(9*u+v)
			var y: float = heights[j]+.009*v*sin(22*u)-.007*(1.-cos(u*12*PI))
			var p := Vector3(x,y,.378+(.023+.012*v)*sin(u*12*PI+v*.54)-.019*v*v)
			if j and i:
				var mat := "pbr_fabric_blue"
				if j==2: mat = "pbr_fabric_tan"
				if j in [3,7] or i==36: mat = "pbr_fabric_grey"
				for side in [-1,1]:
					m.quad(mat,previous[i-1],previous[i],p,row[i-1],Vector3.BACK*side)
			row.append(p)
		previous = row
	m.box(STEEL,Vector3(.363,1.23,-.33),Vector3(.279,.021,.169),.005)
	m.box("plastic_white",Vector3(.405,1.325,-.331),Vector3(.078,.173,.067),.014)
	m.cyl(BLUE,Vector3(.405,1.425,-.331),.026,.033)
	m.box("fabric_tan",Vector3(.304,1.259,-.309),Vector3(.094,.038,.064),.012)

func wash_sink() -> void:
	# Two deep bowls punched into the worktop, with a ribbed draining board.
	_solid(Vector3(0,.46,0),Vector3(2.20,.92,.71))
	for x in [-1.01,1.01]:
		for z in [-.283,.283]:
			m.box(STEEL,Vector3(x,.46,z),Vector3(.052,.90,.052),.006)
			m.cyl(GRIP,Vector3(x,.029,z),.044,.058)
		m.box(DARK,Vector3(x,.209,0),Vector3(.045,.044,.59))
	m.box(STEEL,Vector3(0,.20,0),Vector3(2.02,.039,.048))
	m.box(WHITE,Vector3(0,1.165,-.338),Vector3(2.20,.55,.034),.008)
	m.box(BLUE,Vector3(0,1.42,-.316),Vector3(2.20,.039,.019))
	for z in [-.293,.293]:
		m.box(STEEL,Vector3(0,.89,z),Vector3(2.20,.06,.124),.008)
	for x in [-1.069,-.424,.221]:
		m.box(STEEL,Vector3(x,.89,0),Vector3(.062,.06,.476),.006)
	for x in [-.747,-.102]:
		m.box(DARK,Vector3(x,.664,0),Vector3(.604,.047,.491),.015)
		for s in [-1,1]:
			m.box(STEEL,Vector3(x+s*.299,.769,0),Vector3(.02,.238,.493))
			m.box(STEEL,Vector3(x,.769,s*.236),Vector3(.584,.238,.018))
		m.cyl(STEEL,Vector3(x,.69,0),.059,.009,16)
		m.cyl(DARK,Vector3(x,.696,0),.043,.008,16)
		m.cyl(STEEL,Vector3(x,.545,0),.036,.212,12)
		m.cyl(STEEL,Vector3(x,.454,-.18),.036,.39,12,Vector3.BACK)
		m.cyl(DARK,Vector3(x,.601,0),.047,.054,12)
	# Swivel tap with service unions and a polished lever.
	var last := Vector3(-.424,.91,-.274)
	for i in 11:
		var a := PI*i/10
		var p := Vector3(-.424,1.197+.124*sin(a),-.15-.124*cos(a))
		m.tube(STEEL,last,p,.018,-1,12)
		last = p
	m.cyl(DARK,last,.024,.049,12)
	m.cyl(STEEL,Vector3(-.424,.984,-.274),.044,.136,16)
	m.tube(STEEL,Vector3(-.424,1.024,-.274),Vector3(-.25,1.107,-.24),.017)
	m.box(STEEL,Vector3(.673,.89,0),Vector3(.854,.06,.47))
	for i in 17:
		m.box("metal_galv",Vector3(.294+i*.047,.924,0),Vector3(.022,.008,.421),.003)
	m.box(BLUE,Vector3(0,.843,.341),Vector3(2.20,.085,.023))
	for i in 7:
		m.box(STEEL,Vector3(-.81+.091*i,.81,.354),Vector3(.022+.004*i,.011,.004))

func _counter() -> void:
	_solid(Vector3(0,.471,0),Vector3(2.08,.942,.86))
	m.box(DARK,Vector3(0,.085,-.081),Vector3(1.87,.17,.58),.022)
	m.box(WHITE,Vector3(0,.51,-.081),Vector3(2.04,.806,.654),.018)
	m.box(BLUE,Vector3(0,.723,.25),Vector3(2.032,.157,.023))
	m.box(STEEL,Vector3(0,.919,-.08),Vector3(2.08,.062,.69),.011)
	for x in [-.968,.968]:
		m.box(STEEL,Vector3(x,1.171,-.271),Vector3(.042,.51,.049))
		m.box(STEEL,Vector3(x,1.42,-.076),Vector3(.042,.039,.43))
		m.box(DARK,Vector3(x,.833,.326),Vector3(.052,.046,.18))
	for z in [.302,.39]:
		m.cyl(STEEL,Vector3(0,.872,z),.018,2.08,12,Vector3.RIGHT)
	m.box(BLUE,Vector3(0,1.464,-.082),Vector3(2.08,.083,.508),.012)
	m.box(STEEL,Vector3(0,1.418,-.082),Vector3(1.874,.019,.384))

func tray_counter() -> void:
	_counter()
	# Nested trays at the head of the line. The last one has slipped
	# against the raised edge. The napkin dispenser opens toward the queue.
	for i in 2:
		for j in (5 if i==0 else 9):
			m.push_at(Vector3(.667-i*.58,.957+.018*j,-.085),Vector3(0,2.2*sin(j+i),0))
			m.box(BLUE,Vector3.ZERO,Vector3(.513,.014,.354),.006)
			for s in [-1,1]:
				m.box(GRIP,Vector3(.25*s,.011,0),Vector3(.012,.021,.355),.004)
				m.box(BLUE,Vector3(0,.011,.17*s),Vector3(.493,.021,.014),.004)
			m.pop()
	var p := Vector3(-.692,1.061,-.095)
	m.box(STEEL,p,Vector3(.268,.222,.214),.025)
	m.box(DARK,p+Vector3.BACK*.107,Vector3(.197,.109,.012),.006)
	m.box("paper",p+Vector3(0,.028,.118),Vector3(.165,.051,.023),.008)
	m.box("paper",p+Vector3(0,.049,.149),Vector3(.165,.006,.058),0,Vector3(-16,0,0))
	for j in 3:
		var cup := Vector3(-.273,.997,-.17+.124*j)
		m.cyl(WHITE,cup,.053,.094,16)
		m.cyl(DARK,cup+Vector3.UP*.047,.046,.003,16)
		m.cyl(STEEL,cup+Vector3.UP*.041,.054,.009,16)
		for s in [-1,1]:
			m.tube(WHITE,cup+Vector3(-.045,s*.029,0),cup+Vector3(-.081,s*.024,0),.007)
		m.cyl(WHITE,cup-Vector3.RIGHT*.081,.007,.057,8)

func meal_counter() -> void:
	_counter()
	for i in 4:
		var p := Vector3(-.717+i*.478,.962,-.077)
		m.box(STEEL,p,Vector3(.439,.033,.513),.015)
		m.box(DARK,p+Vector3.UP*.019,Vector3(.402,.015,.476),.007)
		if i==3:
			for j in 8:
				var plate := p+Vector3.UP*(.03+.016*j)
				m.tube("plastic_white",plate-Vector3.UP*.005,plate+Vector3.UP*.007,.121,.154,24)
				m.cyl(WHITE,plate+Vector3.UP*.008,.155,.005,24)
		else:
			m.box("metal_galv",p+Vector3.UP*.036,Vector3(.391,.027,.463),.012)
			for s in [-1,1]:
				m.box(DARK,p+Vector3(.067*s,.071,0),Vector3(.014,.046,.018))
			m.box(GRIP,p+Vector3.UP*.094,Vector3(.145,.018,.025),.006)
		m.box(WHITE,Vector3(p.x,.724,.265),Vector3(.248,.074,.009))
		for j in 3:
			m.box(DARK,Vector3(p.x,.743-.018*j,.271),Vector3(.17-j*.032,.006,.005))

func linen_cart() -> void:
	_solid(Vector3(0,.532,0),Vector3(1.09,1.064,.55))
	for x in [-.49,.49]:
		for z in [-.22,.22]:
			m.cyl(GRIP,Vector3(x,.064,z),.064,.044,12,Vector3.RIGHT)
			m.cyl(STEEL,Vector3(x,.064,z),.029,.061,12,Vector3.RIGHT)
			m.box(STEEL,Vector3(x,.123,z),Vector3(.028,.122,.048))
			m.cyl(STEEL,Vector3(x,.619,z),.018,.909)
		m.cyl(STEEL,Vector3(x,1.075,0),.021,.47,12,Vector3.BACK)
		m.cyl(GRIP,Vector3(x,1.075,0),.027,.316,12,Vector3.BACK)
	for y in [.19,.548,.908]:
		m.box(BLUE,Vector3(0,y,0),Vector3(1.086,.046,.55),.009)
		m.box(STEEL,Vector3(0,y+.02,.274),Vector3(1.05,.009,.008))
		for s in [-1,1]:
			for i in (2 if y>.8 else 4):
				var p := Vector3(.23*s+.014*sin(i*4+y),y+.06+i*.071,.013*cos(i*3))
				m.box("fabric_tan" if s<0 else "fabric_grey",p,Vector3(.401,.075,.444),.023)
				m.box("fabric_blue",p+Vector3(.127,0,.222),Vector3(.039,.04,.006),.002)

func weight_rack() -> void:
	_solid(Vector3(0,.5,0),Vector3(2.04,1,.76))
	for s in [-1,1]:
		var x: float = .958*s
		m.box(DARK,Vector3(x,.056,0),Vector3(.075,.103,.72),.009)
		m.tube(DARK,Vector3(x,.051,.221),Vector3(x,.914,-.192),.049,-1,6)
		for z in [-.307,.307]:
			m.box(GRIP,Vector3(x,.037,z),Vector3(.096,.074,.134),.009)
	for j in 2:
		var y := .363+j*.438
		var z := .177-j*.351
		m.box(BLUE,Vector3(0,y,z),Vector3(2.038,.07,.339),.008)
		m.box(STEEL,Vector3(0,y+.034,z+.165),Vector3(2.01,.009,.013))
		for i in 8:
			if j==1 and i==5:
				continue
			var radius := .104-j*.027-floorf(i*.5)*.006
			var pos := Vector3((i-3.5)*.239,y+.035+radius*cos(PI/8),z)
			m.cyl(STEEL,pos,.019,.281,12,Vector3.BACK)
			for s in [-1,1]:
				m.cyl(GRIP,pos+Vector3.BACK*(s*.112),radius,.091,8,Vector3.BACK)
				m.cyl("metal_galv",pos+Vector3.BACK*(s*.158),radius*.64,.009,12,Vector3.BACK)
				m.cyl(STEEL,pos+Vector3.BACK*(s*.164),.017,.006,8,Vector3.BACK)

func gym_bench() -> void:
	_solid(Vector3(0,.228,0),Vector3(1.29,.456,.37))
	m.box(DARK,Vector3(0,.31,0),Vector3(1.18,.089,.09),.01)
	for s in [-1,1]:
		var x: float = s*.486
		m.box(BLUE,Vector3(x,.207,0),Vector3(.086,.367,.089),.007)
		m.box(BLUE,Vector3(x,.044,0),Vector3(.086,.076,.54),.007)
		m.box(STEEL,Vector3(x,.377,0),Vector3(.116,.033,.304),.007)
		for end in [-1,1]:
			m.box(GRIP,Vector3(x,.045,end*.251),Vector3(.097,.09,.085),.007)
			m.cyl(STEEL,Vector3(x,.313,end*.049),.018,.017,8,Vector3.BACK)
	m.box(GRIP,Vector3(0,.422,0),Vector3(1.29,.082,.34),.023)
	m.box("leather",Vector3(0,.458,0),Vector3(1.275,.021,.324),.009)
	for s in [-1,1]:
		m.box("fabric_tan",Vector3(0,.451,s*.164),Vector3(1.237,.006,.004))

# A decontamination station for returnable equipment. The wet frame lives
# opposite the dry bench. The same hose and mixer fit the linen scrub sink.
func rinse_station() -> void:
	_solid(Vector3(0,.482,0),Vector3(1.466,.966,.721))
	_solid(Vector3(0,1.614,-.206),Vector3(1.453,1.304,.303))
	for x: float in [-.657,.657]:
		for z: float in [-.309,.309]:
			m.cyl(SEAL,Vector3(x,.021,z),.057,.042,14)
			m.box(RAIL,Vector3(x,.454,z),Vector3(.057,.846,.056),.005)
			m.cyl(WET,Vector3(x,.092,z),.043,.054,16)
		m.box(WET,Vector3(x,.24,0),Vector3(.037,.053,.658),.004)
		m.box(WET,Vector3(x,.785,0),Vector3(.033,.307,.649),.008)
		m.box(RAIL,Vector3(x,1.573,-.294),Vector3(.059,1.477,.067),.005)
	m.box(WET,Vector3(0,.655,0),Vector3(1.342,.035,.661),.008)
	m.box(COAT,Vector3(0,.789,.32),Vector3(1.34,.288,.032),.008)
	m.box(ENAMEL,Vector3(0,1.426,-.322),Vector3(1.461,1.556,.038),.009)
	m.cyl(WET,Vector3(0,.93,.329),.026,1.452,24,Vector3.RIGHT)
	for i in 16:
		m.cyl(WET,Vector3((i-7.5)*.081,.819,.006),.012,.631,12,Vector3.BACK)
	m.cyl(WET,Vector3(0,.519,.108),.044,.274,16)
	m.cyl(SEAL,Vector3(0,.638,.108),.069,.042,16)
	Fabrication.line(m,WET,[Vector3(0,.436,.108),Vector3(0,.21,.108),Vector3(0,.21,-.145),
		Vector3(0,.415,-.145),Vector3(0,.415,-.272),Vector3(0,.021,-.272)],.043,12)
	m.cyl(RAIL,Vector3(0,.026,-.272),.097,.052,16)
	m.box(RAIL,Vector3(0,2.281,-.291),Vector3(1.453,.069,.088),.006)
	m.push_at(Vector3(0,1.804,-.303))
	_rinse_head()
	m.pop()

# Spring reel with a swivel union, rolled cheeks and a trigger lance on
# a separate dock. The pressure hose hangs in a U under its own weight.
static func intake_head(target: MeshKit) -> void:
	var head := new()
	head.m = target
	head.m.box(ENAMEL,Vector3(0,0,-.022),Vector3(2.2,.763,.037),.007)
	head._rinse_head()

func _rinse_head() -> void:
	for side: int in [-1,1]:
		var x := .344+side*.152
		m.box(RAIL,Vector3(x,-.067,.031),Vector3(.055,.461,.077),.003)
		m.tube(WET,Vector3(x,-.264,.064),Vector3(x,0,.229),.024,-1,12)
		m.cyl(COAT,Vector3(x,0,.23),.211,.025,32,Vector3.RIGHT)
		m.cyl(WET,Vector3(x,0,.23),.057,.063,20,Vector3.RIGHT)
		m.cyl(RAIL,Vector3(x,0,.23),.029,.071,6,Vector3.RIGHT)
	# Keep the mounting plate separate from the hose convolutions.
	m.cyl(RAIL,Vector3(.344,0,.23),.139,.292,28,Vector3.RIGHT)
	for i in 10:
		m.cyl(SEAL,Vector3(.223+i*.027,0,.23),.173,.024,32,Vector3.RIGHT)
	var last := Vector3(.208,.024,.398)
	for i in range(1,31):
		var a := PI*i/30.
		var next := Vector3(.208+.337*(1.-cos(a))*.5,-.54*sin(a)-.222*a/PI,.398-.21*a/PI)
		m.tube(SEAL,last,next,.014,-1,10,false)
		last = next
	m.cyl(WET,last+Vector3.UP*.026,.023,.079,8)
	m.cyl(RAIL,last+Vector3.UP*.112,.027,.139,14)
	m.tube(WET,last+Vector3.UP*.173,last+Vector3(-.013,.316,.134),.022,.016,12)
	m.cyl(COAT,last+Vector3(-.013,.316,.14),.029,.053,14,Vector3.BACK)
	m.box(WHEEL,last+Vector3(0,.1,.043),Vector3(.013,.103,.016),.004,Vector3(13,0,0))
	m.box(RAIL,Vector3(.556,-.109,.086),Vector3(.079,.053,.194),.006)
	# Mixing rail, isolation wheel and the local check gauge.
	m.box(COAT,Vector3(-.304,-.043,.028),Vector3(.665,.486,.049),.009)
	m.cyl(WET,Vector3(-.277,-.166,.099),.034,.563,16,Vector3.RIGHT)
	for x: float in [-.512,-.102]:
		m.cyl(WET,Vector3(x,-.229,.098),.029,.181,14)
		m.cyl(RAIL,Vector3(x,-.274,.098),.043,.048,8)
		m.cyl(WET,Vector3(x,-.319,.043),.029,.159,12,Vector3.BACK)
	m.cyl(RAIL,Vector3(-.473,-.039,.132),.062,.158,16,Vector3.BACK)
	_handwheel(Vector3(-.473,-.039,.291),WHEEL)
	_gauge(Vector3(-.198,-.018,.16),34)
	Fabrication.line(m,WET,[Vector3(-.048,-.166,.099),Vector3(.101,-.166,.099),
		Vector3(.101,0,.099),Vector3(.101,0,.23),Vector3(.169,0,.23)],.021,12)
