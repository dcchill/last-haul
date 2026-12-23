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

# Pressed letters have a return and cast their own shadows. Flatten the
# indices once per inscription so MeshKit can batch them with the fascia.
const TYPE := preload("res://assets/ui/type/chakrapetch/ChakraPetch-Bold.ttf")
static var dies := {}

func _letters(words: String,at: Vector3,width: float,height: float) -> void:
	var title := words.replace("   "," ")
	if not dies.has(title):
		var text := TextMesh.new()
		text.font = TYPE
		text.font_size = 96
		text.text = title
		text.depth = .05
		text.curve_step = 8.
		var press := SurfaceTool.new()
		press.create_from(text,0)
		press.deindex()
		var mesh := press.commit()
		mesh.surface_set_name(0,WHITE)
		dies[title] = mesh
	var die: ArrayMesh = dies[title]
	var bounds := die.get_aabb()
	var scale_y := height/bounds.size.y
	var frame := Basis.from_scale(Vector3(minf(scale_y*1.08,width/bounds.size.x),scale_y,.68))
	var offset := at-frame*bounds.get_center()+Vector3.BACK*.016
	m.add_mesh(die,Transform3D(frame,offset))

# Long sign cabinets are folded around a steel ladder frame. Return its
# lip around the cut profile to leave the paint inside the plated rim.
func _cabinet(paint: String,at: Vector3,shape: PackedVector2Array,depth: float) -> void:
	m.push_at(at)
	m.extrude(paint,shape,depth)
	for k in shape.size():
		var u := shape[k]
		var v := shape[(k+1)%shape.size()]
		var c := (u+v)*.5
		m.box(GALV,Vector3(c.x,c.y,0),Vector3(u.distance_to(v)+.021,.042,depth+.026),0.,Vector3(0,0,rad_to_deg((v-u).angle())))
	m.pop()

# Bolted shoes above the canopy, a diagonal backstay and anchor shoes.
func _rack(x: float,base: Vector3,rise: float,depth: float) -> void:
	for s: float in SIDES:
		var foot := base+Vector3(x*s,0,0)
		m.box(IRON,foot,Vector3(.197,.064,.321),.005)
		m.box(IRON,foot+Vector3.UP*rise*.5,Vector3(.073,rise,.071),.004)
		m.tube(GALV,foot+Vector3.UP*(rise-.069),foot+Vector3(0,.093,-depth),.023)
		m.box(IRON,foot+Vector3(0,.067,-depth),Vector3(.142,.141,.231),.004)
		for sign_x: float in SIDES:
			m.cyl(GALV,foot+Vector3(.069*sign_x,.032,.109),.014,.026,6)

func _cafe_sign() -> void:
	# Canted enamel crest above a long low strip. Keep the exhaust,
	# clerestory and the two masonry returns clear of the backstay.
	var base := Vector3(0,3.018,b+1.999)
	_rack(1.37,base,1.736,1.411)
	for s: float in SIDES:
		m.tube(IRON,base+Vector3(s*1.37,.194,0),base+Vector3(s*2.947,.783,0),.043)
	m.push_at(base+Vector3(0,.811,.163))
	m.box(IRON,Vector3(0,0,-.146),Vector3(7.627,.216,.116),.005)
	_cabinet(trim,Vector3.ZERO,PackedVector2Array([
		Vector2(-3.52,-.413),Vector2(3.52,-.413),Vector2(3.986,.419),Vector2(-3.986,.419)]),.231)
	var words := (layout.sign as String).split("   ",false,1)
	_letters(words[1],Vector3(0,.005,.116),5.31,.498)
	var crest := Vector3(0,.871,-.026)
	_cabinet(RED,crest,PackedVector2Array([
		Vector2(-1.752,-.442),Vector2(1.751,-.442),Vector2(2.11,.368),
		Vector2(.029,.746),Vector2(-2.11,.368)]),.224)
	_letters(words[0],crest+Vector3(0,.036,.113),3.261,.535)
	for s: float in SIDES:
		for j in 3:
			m.box(OCHRE,Vector3(s*(2.953+j*.087),-.175+j*.171,.139),Vector3(.572+j*.13,.076,.051),.009)
	m.pop()

func _court_sign() -> void:
	# The motor court has its own high double cabinet on the gable
	# and underslung pinstripe over the shade across the bedroom windows.
	var words := (layout.sign as String).split("   ",false,1)
	for s: float in SIDES:
		var at := Vector3(s*2.91,4.636,b+.323)
		m.box(IRON,at,Vector3(.145,1.743,.49),.008)
		m.tube(IRON,at+Vector3(0,-.863,.153),at+Vector3(0,-1.821,1.309),.035)
		for j in 4:
			m.box(trim,Vector3(s*(4.21-j*.141),4.073+j*.163,b+.192),Vector3(1.742-j*.168,.071,.189),.005)
	m.push_at(Vector3(0,4.336,b+.734))
	_cabinet(trim,Vector3.ZERO,PackedVector2Array([
		Vector2(-3.598,-.679),Vector2(3.598,-.679),Vector2(4.389,.663),Vector2(-4.389,.663)]),.36)
	_letters(words[1],Vector3(0,.011,.181),6.85,.823)
	m.box(IRON,Vector3(0,.91,-.382),Vector3(4.94,.119,.546),.004)
	_cabinet(RED,Vector3(0,1.219,-.072),PackedVector2Array([
		Vector2(-2.518,-.541),Vector2(2.518,-.541),Vector2(2.078,.592),Vector2(-2.078,.592)]),.342)
	_letters(words[0],Vector3(0,1.241,.1),3.893,.681)
	m.pop()
	for s: float in SIDES:
		m.box(WHITE,Vector3(0,2.758+s*.079,b+2.901),Vector3(a*2.+.518,.025,.023))
	m.box(trim,Vector3(0,2.7,b+2.93),Vector3(4.26,.475,.151),.014)
	for i in 25:
		var pos := Vector3((i-12)*.168,2.689,b+3.005)
		m.cyl(GALV,pos,.036,.041,12,Vector3.BACK)
		m.sphere(WHITE,pos+Vector3.BACK*.035,Vector3.ONE*.027,1)

func _shop_sign() -> void:
	var span := clampf(layout.sign.length()*.318+.78,4.06,7.65)
	var center := Vector3(0,h-.111,b+2.723)
	_rack(minf(1.278,span*.24),Vector3(0,2.819,b+2.593),1.087,.811)
	m.push_at(center)
	var half := span*.5
	var end := .216 if tenant in ["barber","pharmacy","laundry"] else .072
	_cabinet(trim,Vector3.ZERO,PackedVector2Array([
		Vector2(-half+end,-.41),Vector2(half-end,-.41),Vector2(half,-.41+end),Vector2(half,.41-end),
		Vector2(half-end,.41),Vector2(-half+end,.41),Vector2(-half,.41-end),Vector2(-half,-.41+end)]),.214)
	_letters(layout.sign,Vector3(0,0,.108),span-.581,.401)
	for s: float in SIDES:
		m.box(WHITE,Vector3(0,s*.335,.116),Vector3(span-2.*end-.119,.022,.024))
		# Unpowered gooseneck shades face the painted letters.
		var root := Vector3(half*.63*s,.315,-.154)
		m.box(IRON,root,Vector3(.143,.157,.106),.005)
		m.tube(IRON,root,root+Vector3.UP*.342,.023)
		var last := root+Vector3.UP*.342
		for k in 8:
			var turn := PI*(k+1)/8.
			var point := root+Vector3(0,.342+.244*sin(turn),.29*(1.-cos(turn)))
			m.tube(IRON,last,point,.023)
			last = point
		m.tube(GALV,last,last+Vector3.DOWN*.125,.043,.163,16)
		m.cyl(WHITE,last+Vector3.DOWN*.133,.136,.029,16)
	m.pop()

# Keep the glass solid and interior reveal in the measured opening frame.
# Divided lights, sills and shade fittings sit outside its pressure stop.
func _sash(w: float,height: float,t: float,sill: float,front: bool,wet: bool) -> void:
	var craftsman := tenant=="bungalow"
	var cafe := tenant=="cafe"
	var shop := family=="trade" and (front or (cafe and sill<1.10))
	var panes := ceili(w/(1.048 if large else 1.438 if shop else 1.36))
	var divisions := 3 if tenant=="chapel" else 2 if large else 1
	glazing(w,height,t,panes,divisions,trim,"pbr_glass_frosted@aged" if wet or tenant=="chapel" else GLASS)
	var lip := t*.5
	var light := height*.64 if craftsman else height-.363 if shop else height*.72
	if not large and not wet and tenant!="chapel":
		m.box(trim,Vector3(0,light,0),Vector3(w,.063,.131),.005)
		m.box(WHITE if craftsman else GALV,Vector3(0,light-.026,.071),Vector3(w,.022,.024))
		if craftsman or shop or tenant=="adobe":
			for k in panes:
				var x := ((k+.5)/panes-.5)*w
				m.box(trim,Vector3(x,(height+light)*.5,0),Vector3(.032,height-light,.068))
	var head := OAK if home else trim
	var stool := OAK if craftsman else CONCRETE if tenant=="adobe" or family=="hall" else GALV
	m.box(stool,Vector3(0,-.035,lip+.052),Vector3(w+.196,.083,.183),.007,Vector3(6,0,0))
	m.box(IRON,Vector3(0,-.076,lip+.119),Vector3(w+.156,.017,.022))
	m.box(head,Vector3(0,height+.033,lip+.023),Vector3(w+.197,.103,.119),.006)
	if tenant!="adobe":
		m.box(GALV,Vector3(0,height+.092,lip+.067),Vector3(w+.218,.029,.187),.003,Vector3(11,0,0))
	for s: float in SIDES:
		var x := s*(w*.5+.019)
		m.box(trim,Vector3(x,height*.5,lip+.022),Vector3(.086,height+.016,.072),.004)
		m.box(WHITE if craftsman else GALV,Vector3(x-s*.028,height*.5,lip+.061),Vector3(.017,height,.018))
	if shop:
		_shop_sill(w,sill,lip)
	elif home and tenant=="ranch" and front and w>1.4 and t>.3:
		_blinds(w,height,lip)
	elif home and tenant=="adobe":
		# Two square-cut corbels under the cedar lintel and iron pegs through
		# the fascia. Keep the projecting ramada ledger clear.
		for s: float in SIDES:
			var pos := Vector3(s*(w*.5+.051),height-.071,lip+.045)
			m.box(OAK,pos,Vector3(.106,.145,.107),.007)
			m.cyl(IRON,pos+Vector3(0,.093,.047),.014,.042,8,Vector3.BACK)
	elif family=="hall" and not front:
		_louvres(w,height,lip)

func _shop_sill(w: float,sill: float,lip: float) -> void:
	# Ribbed stainless apron on the diner, enamel kick panels at the shops.
	var diner := tenant=="cafe"
	var drop := sill-.361
	var span := w+.141
	var p := Vector3(0,-drop*.5,lip+.057)
	m.box(trim,p,Vector3(span,drop,.094),.005)
	if diner:
		for j in 5:
			m.box(GALV,p+Vector3(0,(j-2)*.081,.052),Vector3(span-.161,.045,.029),.007)
	elif drop>.164:
		for j in 3:
			m.box(WHITE,p+Vector3((j-1)*span/3.,0,.044),Vector3(span/3.-.094,drop-.089,.023),.004)
	for s: float in SIDES:
		m.box(GALV,p+Vector3(span*.485*s,0,.054),Vector3(.061,drop,.026),.003)
	m.box(IRON,p+Vector3(0,-drop*.5,.041),Vector3(span,.041,.041),.003)

func _blinds(w: float,height: float,lip: float) -> void:
	# The two stiles carry real inclined slats and a pair of strap hinges.
	for s: float in SIDES:
		m.push_at(Vector3(s*(w*.5+.279),0,lip+.054))
		for side: float in SIDES:
			m.box(trim,Vector3(side*.167,height*.5,0),Vector3(.059,height,.072),.004)
			m.box(trim,Vector3(0,height*.5+side*(height*.5-.045),0),Vector3(.351,.09,.068),.003)
			m.box(IRON,Vector3(-s*.167,height*.5+side*(height*.5-.104),.039),Vector3(.158,.038,.022))
		var count := ceili((height-.17)/.098)
		for k in count:
			m.box(trim,Vector3(0,.085+(k+.5)*(height-.17)/count,0),Vector3(.298,.033,.113),0.,Vector3(35,0,0))
		m.pop()

func _louvres(w: float,height: float,lip: float) -> void:
	# Aluminium sun screens on the exposed office windows. The entrance
	# gallery already shades the public face.
	var count := ceili(w/1.217)
	for j in count+1:
		var at := Vector3((w-.076)*(float(j)/count-.5),height+.03,lip+.036)
		m.box(IRON,at+Vector3(0,-.05,.292),Vector3(.032,.048,.642),0.,Vector3(9,0,0))
		m.tube(GALV,at+Vector3.DOWN*.375,at+Vector3(0,-.093,.558),.018)
	for k in 5:
		m.box(trim,Vector3(0,height+.041-k*.02,lip+.164+k*.119),Vector3(w+.17,.022,.161),0.,Vector3(24,0,0))

# A hangar has three parallel pockets each side. A warehouse needs just
# one track per side. The reveal of each parked leaf shows its own stile,
# wheel carriage and track. No modelled part enters the clear opening.
func _slide_set(width: float,head: float) -> void:
	var count := 3 if family=="hangar" else 1
	var span := width/(2.*count)+.112
	var depth := .212*count
	for j in count:
		var z := b+.318+j*.212
		m.box(IRON,Vector3(0,head+.13,z),Vector3(2.*a+.18,.142,.156),.005)
		m.box(GALV,Vector3(0,head+.057,z),Vector3(2.*a+.184,.034,.206))
		for s: float in SIDES:
			var x := s*(width*.5+.085+span*.5+(count-j-1)*.294)
			m.push_at(Vector3(x,0,z))
			m.box(trim,Vector3(0,head*.5,0),Vector3(span,head-.077,.113),.008)
			for side: float in SIDES:
				var at := Vector3((span-.092)*.5*side,head*.5,.047)
				m.box(GALV,at,Vector3(.109,head,.119),.005)
				m.box(SEAL,at+Vector3(side*.062,0,-.019),Vector3(.031,head,.123))
				var pin := Vector3((span-.409)*.5*side,head+.011,.102)
				m.cyl(IRON,pin,.104,.071,16,Vector3.BACK)
				m.box(GALV,pin+Vector3(0,-.147,.043),Vector3(.124,.397,.029),.005)
				m.cyl(IRON,pin+Vector3.BACK*.061,.038,.027,8,Vector3.BACK)
			if j==count-1:
				_slide_face(span,head,s)
			m.pop()
	m.box(GALV,Vector3(0,head+.223,b+.21+depth*.5),Vector3(a*2.+.259,.043,depth+.235),.004,Vector3(5,0,0))
	m.box(trim,Vector3(0,head+.174,b+.314+depth),Vector3(2.*a+.251,.131,.053),.004)
	if family=="depot" or tenant in ["shed","stores","salvage"]:
		return
	var height := h-head
	var at := Vector3(0,head+.611*height,b+.244)
	m.box(trim,at,Vector3(2.*a+.314,height*.594,.179),.009)
	_letters(layout.sign,at+Vector3.BACK*.09,width*.786,height*.283)
	for s: float in SIDES:
		var lamp := at+Vector3(s*width*.401,height*.172,.251)
		m.box(IRON,lamp,Vector3(.719,.11,.579),.007,Vector3(18,0,0))
		m.box(WHITE,lamp-Vector3.UP*.066,Vector3(.591,.034,.396),.002,Vector3(18,0,0))

func _slide_face(span: float,head: float,side: float) -> void:
	var bays := ceili(span/1.48)
	for j in bays:
		var x := ((j+.5)/bays-.5)*span
		if j:
			m.box(IRON,Vector3(x-span*.5/bays,head*.5,.094),Vector3(.074,head,.085))
		for i in 6:
			var rib := x+((i+.5)/6.-.5)*span/bays
			m.box(trim,Vector3(rib,head*.5,.063),Vector3(.033,head-.113,.044))
		var y := head*.652
		m.box(GALV,Vector3(x,y,.099),Vector3(span/bays-.113,.676,.081),.005)
		m.box(IRON,Vector3(x,y,.144),Vector3(span/bays-.187,.589,.027))
		# Wired inspection lights backed by the wall when parked.
		m.box("pbr_glass_frosted@aged",Vector3(x,y,.169),Vector3(span/bays-.239,.531,.016))
		m.box(GALV,Vector3(x,y,.178),Vector3(.041,.563,.04))
	for y in [.107,1.09,head-.135]:
		m.box(IRON,Vector3(0,y,.105),Vector3(span,.102,.071),.003)
	var jamb := -side*(span*.5-.116)
	for i in 5:
		m.box(OCHRE,Vector3(jamb,.342+i*.288,.149),Vector3(.182,.139,.027),0,Vector3(0,0,side*21.))
	var pull := Vector3(jamb+side*.259,.925,.232)
	m.cyl(GALV,pull,.027,.603,10)
	for s: float in SIDES:
		m.cyl(GALV,pull+Vector3(0,.287*s,-.089),.03,.193,10,Vector3.BACK)

func _bay_head(width: float,hinge: float,run: float,paint: String) -> void:
	var sign_pos := Vector3(0,hinge+.991,b+run+.399)
	for s: float in SIDES:
		var anchor := Vector3(s*(width*.5+.146),hinge+.855,b+.252)
		var nose := sign_pos+Vector3(anchor.x,-.262,-.115)
		m.box(IRON,anchor,Vector3(.159,.438,.217),.006)
		m.box(IRON,nose+Vector3.UP*.201,Vector3(.083,.974,.113),.005)
		m.tube(IRON,anchor+Vector3.DOWN*.159,nose+Vector3.DOWN*.221,.052)
		m.tube(GALV,anchor+Vector3.UP*.175,nose+Vector3.UP*.584,.041)
		m.tube(GALV,anchor+Vector3.UP*.175,nose+Vector3.DOWN*.218,.027)
	m.box(paint,sign_pos,Vector3(width+.689,.872,.164),.018)
	_letters(layout.sign,sign_pos+Vector3.BACK*.083,width-.184,.389)
	for s: float in SIDES:
		m.box(GALV,sign_pos+Vector3.UP*.42*s,Vector3(width+.721,.064,.224),.005)

const DUCK := "pbr_fabric_white@weathered"
const CANVAS := "pbr_fabric_green@weathered"

func _awning(span: float,d: float) -> void:
	# A rolled cover at the masonry return and a sloped rack, hung from
	# paired wall irons. The sewn type drapes over a round front spar.
	var sewn := tenant in ["barber","pharmacy","laundry"]
	var beam := Vector3(0,2.671,d+1.204)
	var run := 1.08
	var fall := .414
	var tilt := Vector3(rad_to_deg(atan2(fall,run)),0,0)
	var centre := beam+Vector3(0,.043+fall*.5,-run*.5)
	var length := Vector2(run,fall).length()
	m.box(IRON,Vector3(0,3.083,d+.161),Vector3(span,.126,.083),.006)
	m.cyl(GALV,beam,.044,span,12,Vector3.RIGHT)
	for s: float in SIDES:
		var anchor := Vector3(s*(span*.5-.339),3.516,d+.171)
		m.box(GALV,anchor,Vector3(.108,.169,.065),.005)
		m.cyl(IRON,anchor+Vector3.UP*.048,.014,.078,8,Vector3.BACK)
		var tip := beam+Vector3(anchor.x,0,0)
		m.tube(IRON,anchor,tip,.019)
		m.tube(GALV,anchor.lerp(tip,.179),anchor.lerp(tip,.331),.028)
		m.box(IRON,centre+Vector3(s*(span*.5-.061),-.061,0),Vector3(.062,.083,length),.003,tilt)
	if sewn:
		var panels := ceili(span/.43)
		for j in panels:
			var x := span*((j+.5)/panels-.5)
			m.box(DUCK if j%2 else CANVAS,centre+Vector3.RIGHT*x,Vector3(span/panels,.022,length+.042),0,tilt)
		_hem(beam+Vector3(0,.051,.049),span,panels)
	else:
		m.box(trim,centre,Vector3(span,.042,length),.003,tilt)
		var folds := ceili(span/.463)
		for j in folds+1:
			m.box(GALV,centre+Vector3((span-.04)*(float(j)/folds-.5),.024,0),Vector3(.034,.043,length),0.,tilt)
		m.box(trim,beam+Vector3(0,-.045,.054),Vector3(span+.027,.205,.044),.004)
		for y in [-.119,.031]:
			m.box(WHITE,beam+Vector3(0,y,.079),Vector3(span,.022,.015))

func _hem(top: Vector3,span: float,panels: int) -> void:
	var pitch := span/panels
	var outline := PackedVector2Array([Vector2(-pitch*.5,0.),Vector2(pitch*.5,0.)])
	for i in 11:
		outline.append(Vector2(.5*pitch*cos(i*PI*.1),-.154-.109*sin(i*PI*.1)))
	for j in panels:
		m.push_at(top+Vector3.RIGHT*(pitch*(j+.5)-span*.5))
		m.extrude(DUCK if j%2 else CANVAS,outline,.017)
		m.pop()

# Wall-mounted fittings stay inside the jamb returns. Nothing on the
# landing competes with the open door, parked cycle or a search target.
func _doorstep() -> void:
	var x := -1.12 if tenant=="bungalow" else -1.24
	var y := 1.7 if tenant=="bungalow" else 1.77
	var brass := "pbr_steel_brass@aged"
	var casing := OAK if tenant=="adobe" else trim
	var arch := Vector3(0,2.303,b+.196)
	m.box(casing,arch,Vector3(1.576,.126,.107),.006)
	for s: float in SIDES:
		m.box(casing,Vector3(s*.673,1.137,b+.178),Vector3(.079,2.248,.061),.004)
		m.cyl(IRON,arch+Vector3(s*.699,0,.053),.018,.015,8,Vector3.BACK)
		m.cyl(GALV,Vector3(x+.248*s,y,b+.211),.011,.011,8,Vector3.BACK)
	# A covered letter box with a folded lid, hinge knuckles, pull
	# and lock. No loot action is attached.
	m.push_at(Vector3(x,1.233,b+.238))
	m.box(casing,Vector3.ZERO,Vector3(.423,.284,.142),.009)
	m.box(IRON,Vector3(0,.142,.011),Vector3(.457,.031,.184),.005,Vector3(12,0,0))
	m.box(IRON,Vector3(0,.069,.074),Vector3(.316,.041,.018),.002)
	m.box(brass,Vector3(0,.096,.091),Vector3(.346,.019,.052),.003,Vector3(18,0,0))
	m.box(brass,Vector3(0,-.026,.077),Vector3(.142,.061,.012),.003)
	m.box(WHITE,Vector3(0,-.026,.084),Vector3(.119,.04,.006))
	m.cyl(IRON,Vector3(0,-.097,.072),.014,.013,12,Vector3.BACK)
	for s: float in SIDES:
		m.cyl(GALV,Vector3(.143*s,.164,-.077),.013,.091,10,Vector3.RIGHT)
	m.pop()
	# A wired bell beside the latch. The porch lamp is unpowered.
	m.box(brass,Vector3(-.772,1.29,b+.192),Vector3(.074,.137,.047),.008)
	m.cyl(WHITE,Vector3(-.772,1.29,b+.219),.018,.019,12,Vector3.BACK)
	_sconce(Vector3(x,2.154,b+.192),IRON if tenant!="ranch" else trim)

func _sconce(at: Vector3,paint: String) -> void:
	m.push_at(at)
	m.cyl(paint,Vector3.ZERO,.109,.082,16,Vector3.BACK)
	m.cyl(paint,Vector3(0,.074,.138),.023,.264,10,Vector3.BACK)
	m.cyl(WHITE,Vector3(0,-.039,.243),.082,.194,16)
	m.tube(paint,Vector3(0,.049,.243),Vector3(0,.139,.243),.149,.054,18)
	m.cyl(paint,Vector3(0,-.141,.243),.103,.037,16)
	for j in 6:
		var rod := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6.)*.098
		m.cyl(paint,Vector3(0,-.039,.243)+rod,.007,.192,6)
	m.pop()
