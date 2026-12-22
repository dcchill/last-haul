extends "res://scripts/world/badlands/bend_building.gd"
## River Bend infill. Street-facing +Z, ground-floor datum at the top of
## the slab. Large silhouettes stay resident from the opposite canyon rim.
const Diner := preload("res://scripts/world/badlands/diner.gd")
const PINE := "pbr_planks_bare@weathered"
const OAK := "pbr_wood_dark@aged"
const BLUE := "pbr_metal_painted_blue@weathered"
const LIME := "pbr_drywall_cream@aged"
const FLOOR := "pbr_tile_red@dirty"
const GABLE := "pbr_planks_white@weathered"
var a: float
var b: float
var h: float
var family: String
var tenant: String
var serial: int
var large: bool
var home: bool
var trim: String
var facing: int
var coat: Dictionary
var roof_height: float

# The upper lights replace a strip of ceiling and roof. Centre the raised
# volume over the through hall, the diner, or the taller family room.
func _lantern() -> void:
	var public_hall := family=="hall"
	var diner := tenant=="cafe"
	var half := 1.52 if public_hall else a if home else a-1.18 if diner else a*.42
	var back := -b if public_hall else float(layout.walls[4][1])
	var z := (b+back)*.5
	var depth := b-back
	var lift := 1.64 if public_hall else 1.28 if home else 1.48 if diner else 1.07
	var bearing := OAK if home else trim
	var top := h+lift
	roof_height = top
	# Fit each lower roof to the outside of the upstand, without overlapping
	# the clear opening. The service room is always below its own low roof.
	if back > -b:
		_deck(0.,(back-b)*.5,2.*a+.27,b+back+.14,h)
		_parapet(0.,-b,2.*a+.29,h,.46)
	for s: float in SIDES:
		if half<a:
			_deck(s*(a+half+.14)*.5,z,a-half+.14,depth+.27 if public_hall else depth+.14,h)
			_parapet(s*(a+half)*.5,b,a-half,h,.56)
			if public_hall:
				_parapet(s*(a+half)*.5,-b,a-half,h,.47)
		var front := b if half<a else back
		if front > -b:
			m.push_at(Vector3(s*a,0,(front-b)*.5),Vector3(0,90,0))
			_parapet(0,0,front+b-.29,h,.46)
			m.pop()
		m.push_at(Vector3(s*half,h,z),Vector3(0,s*90.,0))
		_high_light(depth,lift,bearing,home or public_hall)
		m.pop()
		m.push_at(Vector3(0,h,b if s>0 else back),Vector3(0,90.-s*90.,0))
		_high_light(2*half,lift,bearing,home)
		m.pop()
	# Project the pitched canales past the adobe coping so the discharge
	# falls clear of the sheltered plaster face.
	_deck(0.,z,2.*half+.27,depth+.28,top)
	for s: float in SIDES:
		_parapet(0.,z+s*depth*.5,2*half+.31,top,.39 if home else .28)
		m.push_at(Vector3(s*half,0,z),Vector3(0,90,0))
		_parapet(0.,0,depth-.29,top,.39 if home else .28)
		m.pop()
		var shoe := Vector3(s*half*.71,top+.21,back-.374)
		var lining := OAK if home else GALV
		m.box(lining,shoe,Vector3(.245,.053,.97),.004,Vector3(-5,0,0))
		for edge: float in SIDES:
			m.box(lining,shoe+Vector3(edge*.107,.053,0),Vector3(.031,.123,.98),.004,Vector3(-5,0,0))
	if not home:
		var plant_x := a*.62 if public_hall else a*.45
		cooler(Vector3(plant_x,h+.202,-b*.61))
	# Span the upper volume with timber or tied steel. Leave daylight paths
	# between rafters, including the area over the straight gurney route.
	var count := maxi(3,ceili(depth/(1.18 if home else 2.18)))
	for j in count:
		var line := back+depth*(j+.5)/count
		m.box(bearing,Vector3(0,top-.16,line),Vector3(2*half-.18,.246,.157),.005)
		if home:
			for s: float in SIDES:
				m.cyl(OAK,Vector3(s*(half+.224),top-.158,line),.103,.677,12,Vector3.RIGHT)
		elif half>3.:
			m.tube(IRON,Vector3(-half+.15,top-.24,line),Vector3(0,top-.56,line),.019)
			m.tube(IRON,Vector3(half-.15,top-.24,line),Vector3(0,top-.56,line),.019)
			m.cyl(GALV,Vector3(0,top-.406,line),.026,.36,10)
	_bounce(Vector3(0,h-.34,z),minf(7.6,half+3.69))

func _deck(x: float,z: float,width: float,depth: float,y: float) -> void:
	panel(GREY,Vector3(x,y+.097,z),Vector3(width,.195,depth))
	m.box(LIME,Vector3(x,y-.025,z),Vector3(width-.21,.05,depth-.19))

func _parapet(x: float,z: float,width: float,y: float,rise: float) -> void:
	m.box(BLOCK,Vector3(x,y+rise*.5,z),Vector3(width,rise,.302),.027 if home else .006)
	m.box(BLOCK if home else GALV,Vector3(x,y+rise+.018,z),Vector3(width+.023,.085,.359),.031 if home else .006)

func _high_light(width: float,lift: float,paint: String,piers: bool) -> void:
	var sill := .489 if home else .393
	var lintel := .354 if home else .223
	var count := maxi(1,roundi(width/(2.67 if piers else 4.1)))
	var pier := minf(.83,width*.295/count) if piers else .318
	var pitch := (width-pier)/count
	var clear := lift-sill-lintel
	m.box(BLOCK,Vector3(0,sill*.5,0),Vector3(width,sill,.302))
	m.box(BLOCK if home else paint,Vector3(0,lift-lintel*.5,0),Vector3(width,lintel,.313),.009)
	for j in count+1:
		var x := (j-.5*count)*pitch
		m.box(BLOCK if piers else paint,Vector3(x,sill+.5*clear,0),Vector3(pier,clear,.308),.008)
		if j<count:
			m.push_at(Vector3(x+pitch*.5,sill,0))
			glazing(pitch-pier,clear,.302,ceili((pitch-pier)/1.08),1,paint)
			m.pop()
	solid(Vector3(0,lift*.5,0),Vector3(width,lift,.288))

func _bounce(at: Vector3, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.omni_range = radius
	lamp.light_color = Color("ffebcd")
	lamp.shadow_enabled = false
	lamp.light_energy = .53
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 23.
	lamp.distance_fade_length = 8.
	lamp.add_to_group("mercy_daylight")
	add_child(lamp)

# A series of single-span northlights replaces the generic roof and the
# old solid ridge vent on repair floors. Each sawtooth bears on a truss.
func _sawtooth() -> void:
	var spans := maxi(2,roundi(a*.32))
	var pitch := (a*2.)/spans
	var rise := minf(2.17,pitch*.281)
	var angle := rad_to_deg(atan2(rise,pitch))
	roof_height = h+rise
	for j in spans:
		var x := -a+j*pitch
		var mid := x+pitch*.5
		var turn := Vector3(0,0,angle)
		var size := Vector3(Vector2(pitch,rise).length()+.18,.141,b*2+.94)
		var at := Vector3(mid,h+rise*.5+.092,0)
		m.box(GREY,at,size,0,turn)
		solid(at,size,turn)
		for s: float in SIDES:
			m.push_at(Vector3(x,h,s*b))
			m.extrude(BLOCK,PackedVector2Array([Vector2(0,-.02),Vector2(pitch,-.02),Vector2(pitch,rise)]),.23)
			solid(Vector3(pitch*.72,rise*.306,0),Vector3(pitch*.55,rise*.62,.215))
			m.box(trim,Vector3(.5*pitch,.5*rise,s*.46),Vector3(size.x,.245,.09),.004,turn)
			m.pop()
		m.push_at(Vector3(x+pitch,h,0),Vector3(0,90,0))
		_high_light(2.*b,rise,trim,false)
		m.pop()
		m.box(GALV,Vector3(x+pitch,h+rise+.171,0),Vector3(.32,.064,size.z+.045),.009)
		m.box(IRON,Vector3(x,h-.07,0),Vector3(.26,.248,2.*b+.38))
		for k in ceili(b*.4)+1:
			var z := lerpf(-b+.4645,b-.4645,float(k)/ceili(b*.4))
			m.box(IRON,Vector3(mid,h+.5*rise-.121,z),Vector3(size.x,.178,.109),0,turn)
			m.tube(GALV,Vector3(x+pitch,h-.33,z),Vector3(x+pitch,h+rise-.11,z),.055)
			m.tube(IRON,Vector3(mid,h-.24,z),Vector3(x+pitch,h+rise-.19,z),.052)
	m.box(IRON,Vector3(a,h-.07,0),Vector3(.26,.248,2.*b+.38))
	_bounce(Vector3(0,h-1.,0),b*.97)

func _is_machine_shop() -> bool:
	return tenant in ["toolroom","repair","plant","avionics"]

func _motor_bay() -> bool:
	return tenant in ["garage","brakes","motors","rescue"]

# One pitch of the high steel sash between the lower chord and the
# curved end sheeting. Leave the full width below the truss for aircraft.
func _end_light(x0: float,x1: float,rise: float,side: float) -> float:
	var span := x1-x0
	var sill := rise*.102
	var head := rise*(.64 if tenant in ["airlift","rescue"] else .52)
	var mid := (x0+x1)*.5
	m.box(BLOCK,Vector3(mid,sill*.5,0),Vector3(span,sill,.211))
	solid(Vector3(mid,sill*.5,0),Vector3(span,sill,.201))
	m.push_at(Vector3(mid,sill,0))
	glazing(span,head-sill,.161,ceili(span/.858),ceili((head-sill)/.76),trim)
	m.pop()
	for y in [sill,head]:
		m.box(IRON,Vector3(mid,y,-.103*side),Vector3(span,.092,.198))
		m.box(GALV,Vector3(mid,y,.156*side),Vector3(span,.044,.195),.003,Vector3(side*8.,0,0))
	if family=="hangar":
		var up := 1. if mid>0 else -1.
		m.tube(IRON,Vector3(mid-up*span*.5,sill,-side*.18),Vector3(mid+up*span*.5,head,-side*.18),.051)
	return head

# Covered loading throat. Suspend the outer beam off the end frame to
# keep both trailer swing and the rolled door hardware clear of columns.
func _freight_cover(opening: float,head: float) -> void:
	var half := opening*.5+minf(2.06,a*.179)
	var depth := 4.25 if family=="depot" else 2.86 if tenant=="stores" else 1.87
	var rise := depth*.068
	var slope := Vector3(rad_to_deg(atan2(rise,depth)),0,0)
	var nose := Vector3(0,head+.49,b+.176+depth)
	var centre := nose+Vector3(0,rise*.5,-depth*.5)
	var size := Vector3(half*2+.089,.112,Vector2(depth,rise).length()+.069)
	m.box(GREY,centre,size,.004,slope)
	solid(centre,size,slope)
	var count := ceili(half*.85)
	for i in count+1:
		var x := (2.*i/count-1.)*half
		m.box(IRON,centre+Vector3(x,-.126,0),Vector3(.095,.171,depth+.041),.004,slope)
		m.box(GALV,centre+Vector3(x,.071,0),Vector3(.042,.054,depth),0,slope)
		if i==0 or i==count or absf(x)<.4:
			var lug := Vector3(x,h+.171,b+.19)
			m.box(IRON,lug,Vector3(.202,.373,.107),.005)
			m.tube(GALV,lug,nose+Vector3(x,.041,-.148),.037)
	m.box(IRON,nose+Vector3(0,-.086,0),Vector3(half*2+.169,.248,.133))
	m.box(trim,nose+Vector3(0,.08,.08),Vector3(half*2+.197,.637,.122),.008)
	m.box(GALV,nose+Vector3(0,.409,.074),Vector3(half*2+.254,.042,.215),.004)
	stencil(nose+Vector3(0,.077,.144),layout.sign,.247)
	for s: float in SIDES:
		var at := centre+Vector3(s*opening*.31,-.139,0)
		m.box(IRON,at,Vector3(1.361,.14,.316),.008,slope)
		m.box(WHITE,at+Vector3.DOWN*.071,Vector3(1.251,.052,.266),.006,slope)

# Two insulated leaves folded out over the apron. The sloping bottom
# leaf drains away from the threshold. A row of inspection lights sits
# between its rails. Keep the full original clear height under the fold.
func _folding_door(width: float,head: float) -> void:
	var run := head*.464
	var height := head*.171
	var hinge := head+.146
	var span := Vector2(run,height).length()
	var bays := maxi(3,ceili(width/1.83))
	var paint := RED if tenant=="rescue" else trim
	for leaf: float in SIDES:
		var angle := rad_to_deg(atan2(height,run))*leaf
		m.push_at(Vector3(0,hinge+height*.5,b+.32+run*.5),Vector3(angle,0,0))
		for i in bays+1:
			var x := (float(i)/bays-.5)*width
			m.box(IRON,Vector3(x,0,0),Vector3(.093,.158,span+.021),.003)
			if i==bays:
				continue
			var mid := x+width/bays*.5
			var panel_w := width/bays-.083
			if leaf==1.:
				m.box(paint,Vector3(mid,0,0),Vector3(panel_w,.109,span))
			else:
				m.box(GLASS,Vector3(mid,0,0),Vector3(panel_w,.018,.612))
				for s: float in SIDES:
					m.box(WHITE,Vector3(mid,0,s*(span+.586)*.25),Vector3(panel_w,.109,(span-.586)*.5))
					m.box(GALV,Vector3(mid,0,s*.303),Vector3(panel_w,.142,.044),.003)
		solid(Vector3.ZERO,Vector3(width,.129,span))
		m.pop()
	for i in 2:
		m.cyl(IRON,Vector3(0,hinge+(1-i)*height,b+.32+run*i),.107,width+.25,12,Vector3.RIGHT)
	for s: float in SIDES:
		var x := s*(width*.5+.046)
		m.box(GALV,Vector3(x,head*.5,b+.298),Vector3(.156,head,.212),.007)
		m.tube(IRON,Vector3(x,head-.757,b+.426),Vector3(x,hinge+.09,b+run*.82),.062)
		for i in 4:
			m.box(OCHRE,Vector3(x,.25+.29*i,b+.414),Vector3(.151,.142,.022))
	m.box(paint,Vector3(0,hinge+height+.08,b+.203),Vector3(width+.67,.902,.144),.013)
	stencil(Vector3(0,hinge+height+.092,b+.283),layout.sign,.262)

# Pitched Craftsman porch runs from the outer column to the occupied
# return. A deep tie and tapered posts replace the narrow applied truss.
func _craftsman() -> void:
	var left := -a+.59
	var right := a-.59
	if layout.bays:
		var bay: Dictionary = layout.bays[0]
		if bay.side<0:
			left = bay.x+bay.width*.5+.04
		else:
			right = bay.x-bay.width*.5-.04
	var half := (right-left)*.5
	var x := (right+left)*.5
	var rise := half*(.24 if layout.bays.is_empty() else .295)
	var line := b+2.34
	for col: Array in layout.columns:
		var p := Vector3(col[0],0,line)
		panel(VENEER,p+Vector3.UP*.418,Vector3(.52,.906,.52),.014)
		m.box(CONCRETE,p+Vector3.UP*.906,Vector3(.618,.123,.613),.009)
		solid(p+Vector3.UP*1.68,Vector3(.315,1.47,.315))
		for k in 4:
			m.push_at(p,Vector3(0,k*90,0))
			m.quad(OAK,Vector3(-.205,.966,.205),Vector3(.205,.966,.205),
					Vector3(.118,2.346,.118),Vector3(-.118,2.346,.118),Vector3.BACK)
			m.pop()
		m.box(OAK,p+Vector3.UP*2.318,Vector3(.435,.135,.443),.007)
		var length := absf(col[0])-1.82
		var hand := signf(col[0])
		var loc := Vector3(hand*(1.82+length*.5),.365,line-.02)
		m.box(GABLE,loc,Vector3(length,.797,.112))
		solid(loc,Vector3(length,.797,.122))
		m.box(OAK,loc+Vector3.UP*.433,Vector3(length+.06,.071,.197),.009)
	m.push_at(Vector3(x,2.51,line))
	m.box(OAK,Vector3.ZERO,Vector3(2*half+.89,.29,.254),.007)
	for s: float in SIDES:
		var angle := -s*rad_to_deg(atan2(rise,half))
		var beam := Vector3(s*half,0,-1.074)
		m.box(OAK,beam,Vector3(.17,.259,2.959),.007)
		m.tube(OAK,beam+Vector3(0,-.66,1.074),beam+Vector3(-s*.84,-.11,1.074),.076)
		var slope := Vector3(Vector2(half,rise).length()+.652,.124,3.162)
		var at := Vector3(s*(half*.5+.288),rise*.5+.106,-.84)
		m.box(GREY,at,slope,0,Vector3(0,0,angle))
		solid(at,slope,Vector3(0,0,angle))
		m.box(GABLE,Vector3(at.x,at.y-.034,.74),Vector3(slope.x,.211,.093),.006,Vector3(0,0,angle))
		for j in 6:
			m.box(OAK,Vector3(at.x,at.y-.123,.574-j*.516),Vector3(slope.x-.113,.122,.078),.003,Vector3(0,0,angle))
		m.tube(OAK,Vector3(s*half*.52,.112,.01),Vector3(0,rise-.057,.01),.081)
	m.box(OAK,Vector3(0,rise*.5,0),Vector3(.147,rise,.173),.005)
	m.box(OAK,Vector3(0,rise+.037,-.871),Vector3(.16,.226,3.32),.005)
	m.pop()
	m.box(trim,Vector3(-1.12,1.7,b+.189),Vector3(.59,.243,.044),.006)
	stencil(Vector3(-1.12,1.7,b+.214),layout.sign,.136)

func _court() -> void:
	# The privacy wall breaks at the approach. Caps are separate fired
	# coping units. Rear buttresses use the last pair of navigation cuts.
	if tenant=="adobe":
		for i in range(1,5):
			var r: Array = layout.site_cuts[i]
			var high := .69 if i%2==0 else .97
			var p := Vector3(r[0],high,r[1])
			var size := Vector3(r[2],high+1.46,r[3])
			panel(BLOCK,p-Vector3.UP*size.y*.5,size,.046)
			var count := ceili(maxf(r[2],r[3])/.439)
			var axis := Vector3.RIGHT if i%2==0 else Vector3.BACK
			var tile := size*(Vector3.ONE-axis)
			tile.y = .065
			tile += axis*maxf(r[2],r[3])/count+Vector3(.037,0,.037)*(Vector3.ONE-axis)
			for k in count:
				m.box(VENEER,p+Vector3.UP*.031+axis*tile*((k+.5)-count*.5),tile-Vector3(.006,0,.006),.009)
		for r: Array in layout.site_cuts.slice(5):
			var s := signf(r[0])
			m.push_at(Vector3(r[0]-s*.067,0,r[1]))
			var foot := .49*s
			m.extrude(BLOCK,PackedVector2Array([Vector2(-foot*.38,-.58),Vector2(foot,-.58),
					Vector2(foot,.36),Vector2(foot*.3,h+.22),Vector2(-foot*.38,h+.22)]),.69)
			solid(Vector3(s*.067,h*.5,0),Vector3(r[2],h,r[3]))
			m.pop()
	if tenant=="ranch":
		var near: Array = layout.site_cuts[-2]
		var far: Array = layout.site_cuts[-1]
		var centre: float = (near[0]+far[0])*.5
		var width := absf(near[0]-far[0])+.733
		for col: Array in [near,far]:
			var foot := Vector3(col[0],0,col[1])
			panel(CONCRETE,foot-Vector3.UP*.47,Vector3(.206,1.39,.206),.008)
			panel(IRON,foot+Vector3.UP*1.225,Vector3(.113,2.09,.113),.004)
			m.box(GALV,foot+Vector3.UP*.233,Vector3(.181,.021,.181),.003)
			m.tube(IRON,foot+Vector3.UP*1.78,foot+Vector3(0,2.24,-.678),.044)
		var line := Vector3(centre,2.269,b+4.76)
		m.box(OAK,line,Vector3(width,.182,.148),.006)
		var turn := Vector3(2.3,0,0)
		m.box(GREY,line+Vector3(0,.177,-.852),Vector3(width,.085,2.31),.002,turn)
		solid(line+Vector3(0,.177,-.852),Vector3(width,.085,2.31),turn)
		m.box(trim,line+Vector3(0,.094,.281),Vector3(width+.04,.21,.071),.004)
		for j in 7:
			m.box(OAK,line+Vector3((j-3)*(width-.29)/6,.088,-.86),Vector3(.071,.112,2.3),.003,turn)

func _cistern(pos: Vector3) -> void:
	# One spun shell with formed strengthening beads and a crowned lid.
	# The pad, service side and nav cut stay on the original yard datum.
	var shop := preload("res://scripts/world/badlands/domestic.gd").new()
	shop.m = m
	var enamel := GREEN if serial%3 else "pbr_metal_painted_beige@weathered"
	var section := [Vector2(.684,.019),Vector2(.729,.059),Vector2(.729,.084)]
	for i in 7:
		var y := .133+.221*i
		section.append_array([Vector2(.729,y),Vector2(.749,y+.016),
			Vector2(.749,y+.041),Vector2(.729,y+.057)])
	section.append_array([Vector2(.729,1.587),Vector2(.717,1.638),
		Vector2(.643,1.686),Vector2(.319,1.753),Vector2(.282,1.761)])
	m.push_at(pos)
	shop._turned(enamel,Vector3.ZERO,section)
	for y in [.063,1.607]:
		shop._turned(GALV,Vector3.ZERO,[Vector2(.724,y-.019),Vector2(.741,y-.011),
			Vector2(.741,y+.011),Vector2(.724,y+.019)])
	m.cyl(IRON,Vector3(0,1.757,0),.302,.057,28)
	m.cyl(GALV,Vector3(0,1.794,0),.317,.028,28)
	# Screened inlet, offset rain head, flanged joints and strap.
	var top := h-.08
	shop._path(GALV,[Vector3(0,top+.17,1.074),Vector3(0,top+.11,.876),
		Vector3(0,top,.789),Vector3(0,2.15,.789),Vector3(0,2.063,.711),
		Vector3(0,1.991,.12),Vector3(0,1.925,0),Vector3(0,1.796,0)],.053)
	for y in [1.848,2.201,top-.057]:
		m.cyl(IRON,Vector3(0,y,0 if y<2. else .789),.067,.044,16)
	m.box(GALV,Vector3(0,top-.057,.88),Vector3(.076,.04,.163),.004)
	# A guarded level tube faces the yard. Brass unions sit against
	# the shell and the fill marks are on the backing, behind the glass.
	m.push_at(Vector3.ZERO,Vector3(0,34,0))
	m.box(IRON,Vector3(0,.911,-.755),Vector3(.104,1.071,.023),.005)
	for y in [.389,1.435]:
		m.cyl(shop.BRASS,Vector3(0,y,-.749),.039,.122,14,Vector3.BACK)
		m.cyl(GALV,Vector3(0,y,-.799),.03,.108,14)
	m.cyl(GLASS,Vector3(0,.912,-.799),.021,1.023,16)
	m.cyl(shop.TEAL,Vector3(0,.531,-.799),.016,.214,12)
	for i in 19:
		m.box(WHITE,Vector3(.032,.47+i*.049,-.769),Vector3(.032 if i%3==0 else .013,.006,.005))
	m.pop()
	m.cyl(shop.BRASS,Vector3(-.809,.524,0),.03,.225,16,Vector3.RIGHT)
	m.cyl(IRON,Vector3(-.749,.524,0),.063,.037,16,Vector3.RIGHT)
	m.cyl(shop.BRASS,Vector3(-.821,.552,0),.021,.093,12)
	m.cyl(RED,Vector3(-.821,.608,0),.068,.021,16)
	shop._path(shop.BRASS,[Vector3(-.91,.524,0),Vector3(-.96,.498,0),Vector3(-.964,.439,0)],.023)
	m.cyl(GALV,Vector3(-.964,.442,0),.027,.019,16)
	m.pop()

func _receiving() -> void:
	# A cantilevered service hood over the delivery landing. The anchors
	# sit on solid masonry outside the rear jambs and below the eaves.
	var pos := Vector3(0,2.64,-b-1.02)
	var turn := Vector3(-7,0,0)
	m.box(GREY,pos,Vector3(2.828,.089,1.903),.004,turn)
	solid(pos,Vector3(2.828,.089,1.903),turn)
	m.box(trim,pos+Vector3(0,-.141,-.951),Vector3(2.891,.177,.074),.005)
	for s: float in SIDES:
		var corner := Vector3(s*1.076,0,-b-.191)
		m.box(IRON,corner+Vector3.UP*2.338,Vector3(.102,.73,.065),.005)
		m.box(IRON,corner+Vector3(0,2.557,-.827),Vector3(.079,.098,1.737),.003,turn)
		m.tube(IRON,corner+Vector3.UP*2.033,corner+Vector3(0,2.48,-1.375),.037)
	m.box(WHITE,pos+Vector3(0,-.041,.573),Vector3(.579,.11,.191),.013)

func _arcade() -> void:
	var medical := tenant in ["clinic","dental","lab","ward"]
	var face := WHITE if medical else CONCRETE
	for col: Array in layout.columns:
		var main: bool = col[2]>.3
		var high := 3.439 if main else 2.72
		var post := Vector3(col[0],(high-.035)*.5,col[1])
		panel(face if main else trim,post,Vector3(col[2],high+.035,col[3]),.011)
		if main:
			m.box(trim,Vector3(col[0],.303,col[1]),Vector3(.502,.685,.774),.008)
			m.box(trim,Vector3(col[0],3.122,col[1]),Vector3(.549,.178,.849),.008)
			continue
		var s := signf(col[0])
		var run := a-2.38
		var x := s*(2.38+run*.5)
		m.box(IRON,Vector3(x,2.646,b+2.34),Vector3(run,.234,.165))
		m.box(GREY,Vector3(x,2.85,b+1.41),Vector3(run,.174,2.84),.003,Vector3(4,0,0))
		solid(Vector3(x,2.85,b+1.41),Vector3(run,.174,2.84),Vector3(4,0,0))
		m.box(trim,Vector3(x,2.714,b+2.834),Vector3(run,.249,.086),.004)
		for j in ceili(run/.74):
			m.box(IRON,Vector3(s*(2.5+.74*j),2.721,b+1.4),Vector3(.071,.109,2.891),0,Vector3(4,0,0))
	var top := Vector3(0,3.397,b+1.568)
	panel(face,top,Vector3(5.357,.235,3.07),.013)
	m.box(trim,top+Vector3(0,.156,1.508),Vector3(5.464,.552,.217),.015)
	stencil(top+Vector3(0,.158,1.622),layout.sign,minf(.272,4.71/layout.sign.length()))
	if medical:
		for size in [Vector3(.456,.146,.033),Vector3(.146,.456,.033)]:
			m.box(RED,Vector3(2.16,2.034,b+2.63),size,.004)


func _diner() -> void:
	# A bowed entrance canopy sweeps continuously between two glazed
	# dining bays. The soffit ribs connect to a steel ledger, not the sign.
	var nose := Vector3(0,2.923,b+1.57)
	m.box(IRON,Vector3(0,2.869,b+.18),Vector3(3.137,.221,.223))
	m.box(WHITE,nose-Vector3.BACK*.721,Vector3(3.13,.174,1.544),.006)
	m.box(IRON,nose-Vector3.BACK*.685,Vector3(2.89,.061,1.706))
	solid(nose-Vector3.BACK*.721,Vector3(3.13,.174,1.544))
	# Semi-ellipse swept in plan. Short segments follow the folded fascia.
	var arc := PackedVector2Array([Vector2(-1.553,0)])
	for k in range(1,25):
		var v := PI*(1.-k/24.)
		arc.append(Vector2(cos(v)*1.553,sin(v)*1.717))
	m.push_at(nose,Vector3(90,0,0))
	m.extrude(WHITE,arc,.176)
	m.pop()
	for k in 24:
		var dir := arc[k+1]-arc[k]
		var mid := arc[k]+dir*.5
		var turn := Vector3(0,-rad_to_deg(dir.angle()),0)
		var p := nose+Vector3(mid.x,0,mid.y)
		m.box(trim,p,Vector3(dir.length()+.012,.257,.068),0,turn)
		m.box(GALV,p+Vector3.UP*.099,Vector3(dir.length()+.012,.028,.093),0,turn)
		if k%4==0:
			m.tube(IRON,nose-Vector3.UP*.112,p-Vector3.UP*.112,.032)
	# The sign rests on the masonry returns and the exhaust follows the
	# griddle at the rear service wall.
	for bay: Dictionary in layout.bays:
		var x: float = bay.x
		var w: float = bay.width
		m.push_at(Vector3(x,3.063,bay.z+.141))
		Diner.sunshade(self,w+.154,1.817,true)
		m.pop()
		m.box(trim,Vector3(bay.side*1.542,3.441,b+1.996),Vector3(.107,1.094,.173),.006)
	# The side glazing runs under a separate suspended screen. Leave
	# the downpipe clear on the right and the cooking window unshaded.
	for side: float in SIDES:
		m.push_at(Vector3(side*(a+.16),2.947,b*.331),Vector3(0,side*90,0))
		Diner.sunshade(self,b*.964,1.185,false)
		m.pop()
	var center := Vector3(0,3.811,b+2.157)
	m.box(trim,center,Vector3(7.31,.73,.285),.064)
	for s: float in SIDES:
		m.cyl(trim,center+Vector3(s*3.593,0,0),.365,.282,24,Vector3.BACK)
		m.box(WHITE,center+Vector3(0,.288*s,.148),Vector3(7.063,.027,.021))
	stencil(center+Vector3.BACK*.151,layout.sign,.304)
	var cook := Vector3(.83-a,0,-3.151)
	m.box(GALV,cook+Vector3(-.649,1.495,0),Vector3(.037,1.131,1.419),.006)
	m.box(IRON,cook+Vector3.UP*2.069,Vector3(1.24,.113,1.413),.009)
	for i in 9:
		m.box(GALV,cook+Vector3(.51,.0,-.57+i*.141)+Vector3.UP*2.015,Vector3(.13,.045,.087),.003)
	m.tube(GALV,cook+Vector3.UP*2.106,cook+Vector3.UP*2.42,.539,.201,12)
	m.cyl(GALV,cook+Vector3.UP*((2.42+h+1.37)*.5),.203,h+1.37-2.42,16)
	m.cyl(IRON,cook+Vector3.UP*(h+.248),.347,.134,14)
	m.tube(GALV,cook+Vector3.UP*(h+1.26),cook+Vector3.UP*(h+1.67),.273,.473,16)
	m.cyl(IRON,cook+Vector3.UP*(h+1.707),.496,.104,18)

func _order_window(width: float,high: float) -> void:
	# A stainless pass shelf covers the wall reveal. Tickets hang below
	# the radiant shelf. The stools are physical seats from the drawing.
	m.box(GALV,Vector3(0,.004,0),Vector3(width,.024,.245),.004)
	for s: float in SIDES:
		m.box(IRON,Vector3(s*(width*.5-.018),high*.5,0),Vector3(.043,high,.234),.004)
	m.box(IRON,Vector3(0,high-.059,.03),Vector3(width,.127,.31),.006)
	m.box("light_warm",Vector3(0,high-.133,.063),Vector3(width-.15,.018,.084),.002)
	for n in 5:
		var p := Vector3(-.813+n*.153,high-.183,.201)
		m.box("pbr_paper_offwhite@aged",p,Vector3(.108,.181,.004),0,Vector3(0,0,5.-n*2.6))
		m.cyl(RED,p+Vector3.UP*.067,.012,.011,8,Vector3.BACK)


# Work in the projecting bay frame. The posts land on the original capped
# court wall, well clear of both the ramp and its handrails. The ramada
# takes the west bay where both returns are available.
func _ramada(wing: Dictionary) -> void:
	var wall: Array = layout.site_cuts[2 if wing.side<0 else 4]
	var span: float = wing.width
	var line: float = wall[1]-b
	var depth: float = line-wing.depth
	var base := .755
	var head := 2.414
	var offset := span*.5-.272
	m.box(OAK,Vector3(0,head,line),Vector3(span+.167,.211,.213),.008)
	m.box(OAK,Vector3(0,head,wing.depth+.19),Vector3(span+.049,.188,.153),.006)
	for side: float in SIDES:
		var x := side*offset
		var foot := Vector3(x,base,line)
		m.box(IRON,foot+Vector3.UP*.019,Vector3(.201,.043,.213),.005)
		m.tube(OAK,foot+Vector3.UP*.038,Vector3(x,head-.09,line),.089,.075,14)
		solid(Vector3(x,(base+head)*.5,line),Vector3(.178,head-base,.178))
		m.box(IRON,foot+Vector3.UP*.104,Vector3(.172,.136,.181),.007)
		m.cyl(GALV,foot+Vector3.UP*.119,.016,.205,10,Vector3.BACK)
		m.box(OAK,Vector3(x,head-.122,line),Vector3(.341,.11,.183),.006)
		m.tube(OAK,Vector3(x,1.783,line),Vector3(x-side*.631,head-.086,line),.057,.061,10)
		m.cyl(IRON,Vector3(x,head,line),.021,.237,8,Vector3.BACK)
	# Split cedar slats on round vigas, with a few weathered replacements.
	for j in 6:
		var x := (j-2.5)*(span-.321)/5.
		var beam := Vector3(x,head+.18,wing.depth+.041)
		m.tube(OAK,beam,beam+Vector3.BACK*(depth+.209),.089,.079,14)
		solid(beam+Vector3.BACK*depth*.5,Vector3(.146,.156,depth+.38))
	var slats := ceili(depth/.143)
	for j in slats:
		var z: float = wing.depth+.219+depth*(j+.5)/slats
		var at := Vector3(.039*sin(j+serial),head+.281,z)
		var tint := OAK if (j+serial)%11==0 else PINE
		m.box(tint,at,Vector3(span+.079,.042,.083),.004,Vector3(2.,0,0))
