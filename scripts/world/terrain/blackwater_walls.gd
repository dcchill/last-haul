extends RefCounted
## Faces derive from the building's own room cuts. Work in metres from the
## wall lining. X follows the wall, +Z faces the room (or the street).
const WET := ["bath","restroom","kitchen","laundromat","lockers","restrooms"]
const MILL := ["workshop","storage","warehouse","dock","supply","electrical","mechanical","equipment"]
const BLUE := "lap_47666a"
const CELADON := "lap_798675"
const SALMON := "lap_9d5647"
const OCHRE := "lap_96704a"

var site
var m: MeshKit
var floor_y: float
var room: String
var role: String
var h: float
var weather_face: bool
var ruin: bool
var tin: bool
var rails: String
var facing := Basis.IDENTITY

func dress(building: RefCounted, level: Dictionary) -> void:
	site = building
	floor_y = level.floor
	ruin = site.host.ruin
	tin = site.key in ["boat_shed","cold_store"]
	for wall: Array in level.walls:
		var along: bool = wall[0]=="x"
		weather_face = wall[4]=="" or wall[5]==""
		for end in [4,5]:
			room = wall[end]
			if not level.rooms.has(room):
				continue
			role = level.rooms[room][0]
			h = level.rooms[room][1]-floor_y
			var inward := (Vector3.BACK if along else Vector3.RIGHT)*(-1. if end==4 else 1.)
			var at := (Vector3.BACK if along else Vector3.RIGHT)*float(wall[1])+Vector3.UP*floor_y
			var offset := .1621 if weather_face else .06
			if site.campus:
				offset = .215 if weather_face else .095
			facing = Basis(Vector3.UP.cross(inward),Vector3.UP,inward)
			var tangent := Vector3.RIGHT if along else Vector3.BACK
			rails = _base()
			var from: float = wall[2]+_return_depth(level,wall,wall[2])
			for gap: Array in wall[6]:
				var mid: float = (gap[0]+gap[1])*.5
				var width: float = gap[1]-gap[0]
				var border := .09 if gap[2]!="window" else .0
				if site.campus and gap[2]!="window":
					border = .15
				_span(at,tangent,offset,from,gap[0]-border)
				from = gap[1]+border
				var opening := Transform3D(facing,at+tangent*mid+inward*offset)
				m = site.inside
				m.push(opening)
				if gap[2]=="window":
					_sill(width)
				elif gap[2]!="gap":
					_lintel(width,gap[2],border)
				m.pop()
				if weather_face:
					m = site.outside
					m.push(Transform3D(Basis(-facing.x,Vector3.UP,-inward),at+tangent*mid-inward*(.2 if site.campus else .15)))
					if gap[2]=="window":
						_shade(width,wall[0],wall[1],mid)
					elif gap[2]=="dock" and not ruin:
						_roller(width)
					elif gap[2] in ["door","open","entry"] and not site.campus and not ruin:
						_head(width)
					m.pop()
			_span(at,tangent,offset,from,wall[3]-_return_depth(level,wall,wall[3]))

# Stop at the finished face of a perpendicular return. At a continuous
# wall split by an adjacent room there is no return on this side.
func _return_depth(level: Dictionary, wall: Array, end: float) -> float:
	for cross: Array in level.walls:
		if cross[0]==wall[0] or not is_equal_approx(cross[1],end):
			continue
		if room!=cross[4] and room!=cross[5]:
			continue
		if not is_equal_approx(wall[1],cross[2]) and not is_equal_approx(wall[1],cross[3]):
			continue
		var outer: bool = cross[4]=="" or cross[5]==""
		if site.campus:
			return .211 if outer else .091
		return .16 if outer else .058
	return 0.

func _base() -> String:
	if role in WET:
		return "pool"
	if role in MILL:
		return "iron"
	if site.key=="cook_shack":
		return SALMON
	if site.key=="gulf_lodge":
		return BLUE if room in ["lobby","room2","room3","room5","corridor","corridor_w"] else OCHRE
	if site.key=="bunkhouse":
		return BLUE
	if site.key=="bait_marina":
		return OCHRE
	if site.key=="ranger_station":
		return "mint"
	return CELADON

func _span(at: Vector3, tangent: Vector3, offset: float, u: float, v: float) -> void:
	if v-u<.035:
		return
	m = site.inside
	m.push(Transform3D(facing, at+tangent*((u+v)*.5)+facing.z*offset))
	var length := v-u
	if ruin:
		if length>1.1:
			m.box("wood",Vector3(0,h-.135,.029),Vector3(length,.13,.086))
			for k in ceili(length/1.26):
				m.box("wood",Vector3(-length*.5+.06+k*1.26,(h-.195)*.5,.018),Vector3(.069,h-.195,.058))
	elif site.campus:
		_campus(length)
	else:
		_lower(length)
		_cornice(length)
	m.pop()

func _lower(length: float) -> void:
	if role in MILL:
		m.box("oxide",Vector3(0,.112,.006),Vector3(length,.224,.017))
		m.box("iron",Vector3(0,.229,.011),Vector3(length,.026,.024))
		return
	var cap := "wood" if rails==OCHRE else "white"
	m.box(rails,Vector3(0,.391,.003),Vector3(length,.782,.008))
	m.box(cap,Vector3(0,.058,.011),Vector3(length,.116,.023))
	m.box(cap,Vector3(0,.782,.012),Vector3(length,.054,.026))
	m.box(cap,Vector3(0,.814,.017),Vector3(length,.017,.032))
	if role in WET:
		m.box("tile",Vector3(0,.748,.008),Vector3(length,.024,.006))

func _cornice(length: float) -> void:
	if role in MILL:
		m.box("tin",Vector3(0,h-.248,.026),Vector3(length,.079,.057))
		return
	m.box("wood",Vector3(0,h-.043,.018),Vector3(length,.087,.041))
	m.box("wood",Vector3(0,h-.097,.008),Vector3(length,.026,.019))

func _campus(length: float) -> void:
	if "stair" in role:
		return
	var service := role in MILL or role in ["water","prep","botany","envlab","cold","observation"]
	var rail := "tin" if service else "teal"
	m.box("iron" if service else "wood",Vector3(0,.073,.008),Vector3(length,.146,.018))
	var y := 1.6 if role in ["water","prep","botany","envlab"] else 1.12
	m.box(rail,Vector3(0,y,.007),Vector3(length,.082,.016))
	m.box("cream",Vector3(0,y+.049,.013),Vector3(length,.018,.012))
	if role in ["atrium","exhibit","director","exhibits","reception","eastlobby"]:
		m.box("lap_96704a",Vector3(0,.612,.002),Vector3(length,.932,.007))
		for i in floori(length/.82):
			m.box("wood",Vector3((i+.5)*.82-length*.5,.613,.01),Vector3(.035,.928,.011))
	if service and length>1.4:
		m.box("tin",Vector3(0,h-.683,.042),Vector3(length,.116,.088))
		m.box("iron",Vector3(0,h-.714,.089),Vector3(length-.042,.014,.01))
		for side in [-1.,1.]:
			m.box("cream",Vector3((length*.5-.072)*side,h-.681,.068),Vector3(.029,.133,.06))

func _sill(width: float) -> void:
	if site.campus:
		m.box("iron",Vector3(0,.892,.003),Vector3(width+.02,.044,.089))
		for side in [-1.,1.]:
			m.box("teal",Vector3(side*(width*.5-.026),2.,-.001),Vector3(.046,2.16,.041))
		m.box("teal",Vector3(0,3.066,.001),Vector3(width,.064,.033))
		if room!="atrium":
			m.box("wood",Vector3(0,.07,.009),Vector3(width,.14,.02))
		return
	if not ruin:
		_lower(width)
		_cornice(width)
		m.box("wood",Vector3(0,.851,.013),Vector3(width+.104,.059,.03))
		for x in [-1.,1.]:
			m.box("white",Vector3((width*.5+.038)*x,1.589,.015),Vector3(.068,1.398,.034))
		m.box("white",Vector3(0,2.342,.017),Vector3(width+.196,.113,.038))

func _lintel(width: float, kind: String, border: float) -> void:
	if ruin or site.campus:
		return
	var top := minf(2.44,h-.2) if kind=="arch" else 2.06
	if kind=="dock":
		top = 3.24
	_cornice(width+border*2.)
	if kind in ["arch","open"]:
		for s in [-1.,1.]:
			m.box("white",Vector3((width*.5+.039)*s,top*.5,.016),Vector3(.086,top,.038))
		m.box("white",Vector3(0,top+.065,.014),Vector3(width+.215,.13,.032))

func _shade(width: float, axis: String, wall: float, u: float) -> void:
	if site.campus:
		# The precast eyebrows carry an independent aluminum sun screen.
		for s in [-1.,1.]:
			m.box("teal",Vector3((width*.5-.045)*s,2.771,.334),Vector3(.038,.642,.071))
		for n in 4:
			m.box("cream",Vector3(0,2.519+n*.153,.324),Vector3(width-.032,.031,.215),0,Vector3(26,0,0))
		m.box("teal",Vector3(0,2.435,.348),Vector3(width+.045,.047,.085))
		return
	if site.key=="bait_marina":
		return # Existing full-depth marina storefront.
	if ruin:
		m.box("wood",Vector3(0,2.325,.016),Vector3(width+.21,.1,.076))
		return
	if not tin:
		# Operable Bahama shades only over exposed bedrooms and public
		# rooms, clear of the porch and its existing lanterns and signs.
		if (axis=="x" and ((wall<0 and site.key in ["family_cabin","cook_shack"]) or (wall>0 and site.key in ["gulf_lodge","bunkhouse","ranger_station"]))):
			return
		if role in WET or role=="storage" or (role=="hall" and absf(u)>8.):
			return
		_bahama(width)
	else:
		m.box("tin",Vector3(0,2.43,.235),Vector3(width+.44,.058,.492),0,Vector3(11,0,0))
		m.box("teal",Vector3(0,2.363,.472),Vector3(width+.44,.105,.039))
		for s in [-1.,1.]:
			m.tube("iron",Vector3((width*.5+.118)*s,2.13,.012),Vector3((width*.5+.118)*s,2.35,.449),.018)

func _bahama(width: float) -> void:
	var finish := "cream" if site.key in ["family_cabin","bunkhouse"] else "teal"
	var half := width*.5+.095
	m.box("iron",Vector3(0,2.434,.061),Vector3(2.*half+.043,.089,.123))
	m.push_at(Vector3(0,2.43,.129),Vector3(-48,0,0))
	for side in [-1.,1.]:
		m.box(finish,Vector3(half*side,-.685,0),Vector3(.079,1.37,.045),.005)
	for y in [-.052,-1.32]:
		m.box(finish,Vector3(0,y,0),Vector3(2.*half-.079,.1,.045),.003)
	for i in 15:
		m.box(finish,Vector3(0,-.147-.077*i,0),Vector3(half*2.-.078,.097,.015),0,Vector3(-32,0,0))
	m.pop()
	for s in [-1.,1.]:
		var stem := Vector3(s*half,1.34,.082)
		m.box("iron",stem,Vector3(.049,.131,.172),.004)
		m.tube("iron",stem,Vector3(s*half,1.551,1.11),.014)
		m.tube("tin",stem,stem+Vector3.UP*.092+Vector3.BACK*.453,.022)
		m.cyl("tin",Vector3(s*half,1.551,1.11),.024,.105,10,Vector3.RIGHT)

func _head(width: float) -> void:
	m.box("white",Vector3(0,2.231,.058),Vector3(width+.31,.086,.105),.004)
	m.box("iron",Vector3(0,2.282,.067),Vector3(width+.375,.022,.18),.002,Vector3(7,0,0))

func _roller(width: float) -> void:
	var top := 3.24
	m.box("tin",Vector3(0,top+.27,.119),Vector3(width+.38,.046,.313),.005,Vector3(6,0,0))
	m.box("iron",Vector3(0,top+.195,.251),Vector3(width+.38,.126,.038),.004)
	m.box("teal",Vector3(0,top+.122,.268),Vector3(width+.398,.031,.046),.005)
	for side in [-1.,1.]:
		var x: float = side*(width*.5+.126)
		m.box("teal",Vector3(x,top*.5,.044),Vector3(.228,top,.127))
		m.box("iron",Vector3(x-.094*side,top*.5,.11),Vector3(.036,top,.044))
		for row in 7:
			m.cyl("tin",Vector3(x,.16+row*.48,.11),.019,.014,8,Vector3.BACK)
		m.box("iron",Vector3(x,.555,.148),Vector3(.179,1.11,.113),.018)
		for n in 3:
			m.box("orange",Vector3(x,.611+n*.16,.204),Vector3(.134,.07,.005))
	m.cyl("tin",Vector3(0,top+.118,.094),.123,width+.165,20,Vector3.RIGHT)
