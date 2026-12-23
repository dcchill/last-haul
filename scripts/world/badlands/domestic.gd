extends RefCounted
## Mercy Springs. Coordinates below are in each fitted object's local frame.
## rooms.py owns every floor obstacle, including the laundry partition.
const BRASS := "pbr_steel_brass@aged"
const STEEL := "pbr_stainless_brushed@aged"
const IRON := "pbr_steel_dark@weathered"
const OAK := "pbr_wood_oak@aged"
const BROWN := "pbr_wood_dark@weathered"
const CREAM := "pbr_fabric_white@dirty"
const CLAY := "pbr_fabric_red@weathered"
const SAGE := "pbr_fabric_green@weathered"
const CANVAS := "pbr_fabric_tan@dirty"
const PAPER := "pbr_paper_offwhite@aged"
const ENAMEL := "pbr_metal_painted_white@weathered"
const BLACK := "pbr_plastic_black@aged"
const CORD := "pbr_rubber_black@dirty"
const TEAL := "pbr_tile_teal@dirty"
const BISQUE := "pbr_tile_cream@aged"
const LOOSE := {"wear":"aged","lights":false,"solid":false}

var m: MeshKit
var kit: Array
var host: MapBuilding
var accent: String
var story: int
var ceiling: float
var rear: float

func place(building: MapBuilding, finish: MeshKit, items: Array, unit: Array, plan: Dictionary, zone: Node = null) -> void:
	m = finish
	kit = items
	host = building
	story = int(String(plan.id).substr(1)) % 4
	accent = [SAGE, CLAY, "pbr_fabric_blue@weathered", CANVAS][story]
	ceiling = plan.ceiling-.04
	rear = .44-unit[6]*.5
	var side := float(unit[5])*.5-.44
	var trailer := String(unit[1]) == "Trailer"
	var split := -2.2 if trailer else -1.1
	_frosted_window(zone,minf(3.86,unit[5]/(3.0 if trailer else 5.0)))
	if not trailer:
		_laundry_door()
		# Keep the linoleum-to-board seam out of the chair footprints.
		m.box("pbr_tile_cream@weathered",Vector3(2.96-side,.003,-.211),Vector3(5.89,.005,1.621))
		m.box(BRASS,Vector3(2.96-side,.006,.603),Vector3(5.9,.005,.032),.001)
		m.box(BRASS,Vector3(5.91-side,.006,-.205),Vector3(.035,.005,1.63),.001)
		_landscape(Vector3(3.99,1.59,split+.072),1.5)
		# The curtain hangs against the blind in the private room's west wall.
		var bays := floori(unit[6]/4.58)
		var window := float(unit[6])*(.5/bays-.5)
		if bays>=3:
			m.push(_at(-side+.015,0,window,90))
			_drapes()
			m.pop()
		else:
			_landscape(Vector3(-5.3,1.97,rear+.016),1.18)
		_drop_lamp(Vector3(3.0,ceiling,-4.12),.23)
		_drop_lamp(Vector3(side-1.85,ceiling,-3.71),.27)
		# The searchable duffel sits beside the rail, in front of the window.
		m.push(_at(-side+.015,0,2.78 if bays>=3 else 1.46,90))
		_peg_rail()
		_footwear()
		m.pop()
		# Room-side switches, kept clear of the lantern at the front door.
		_item("kit_inst_switch_009",_at(-1.44,1.12,split+.072))
		_clock(-2.10,split+.072)
	else:
		_drop_lamp(Vector3(2.69,ceiling,-6.56),.21)
		_landscape(Vector3(-2.86,1.72,split+.072),1.12)
		_clock(2.46,split+.072)
	_runner(Vector3(0,.006,(split+rear)*.5),1.16,3.43,SAGE)
	for prop: Array in plan.fittings:
		var t := _at(prop[1],0,prop[2],prop[3])
		m.push(t)
		match prop[0]:
			"bed_single","bed_double":
				_bed(prop[0]=="bed_double")
			"nightstand":
				_reading_light(prop[1]<0)
			"dresser":
				_item("photo_frame",_at(-.18,.891,-.018,-8))
				_book(Vector3(.08,.892,.102),12,SAGE)
			"stove":
				_range()
			"kitchen_counter":
				_counter(trailer)
			"dining_table":
				_drop_lamp(Vector3(0,ceiling,0),.79)
				_item("chipped_ceramic_mug",_at(.632,.765,-.19,61))
			"sofa","sofa_red":
				_fan(Vector3(0,ceiling,1.13))
			"tv_stand":
				_media()
			"coffee_table":
				_item("chipped_ceramic_mug",_at(.415,.426,-.139,55))
				if story!=3:
					_item("portable_radio",_at(-.034,.426,-.186,-6))
				else:
					_item("broken_glass_bottle",_at(-.46,.012,.479,36))
			"bathtub":
				_tub(trailer)
			"bathroom_cabinet":
				_vanity(trailer)
			"toilet":
				_towel_bar(Vector3(.58,1.42,rear-t.origin.z+.025))
			"washer":
				_wash(trailer)
			"desk":
				_study()
		m.pop()

func _at(x: float,y: float,z: float,yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),Vector3(x,y,z))

func _item(key: String, at: Transform3D) -> void:
	kit.append([key,m.xform*at,LOOSE])

func _frosted_window(zone: Node,x: float) -> void:
	# The washroom needs daylight above the wet wall. Its exterior bay
	# would otherwise be skipped to avoid fitting a blind through the towel rail.
	var p := Vector3(x,2.048,rear+.028)
	m.push_at(p)
	# The north-facing fabric slot receives this elevation's day/night material.
	m.box("pbr_fabric_tan@silvered",Vector3.ZERO,Vector3(1.51,.526,.014))
	m.box("pbr_glass_frosted@aged",Vector3(0,0,.013),Vector3(1.51,.526,.006))
	for s: float in [-1,1]:
		m.box(ENAMEL,Vector3(0,s*.294,.039),Vector3(1.632,.071,.133),.006)
		m.box(ENAMEL,Vector3(s*.776,0,.034),Vector3(.062,.522,.115),.005)
	m.box(ENAMEL,Vector3(0,0,.039),Vector3(.028,.521,.051),.003)
	m.box(STEEL,Vector3(.114,-.231,.077),Vector3(.128,.035,.034),.003)
	m.box(BISQUE,Vector3(0,-.337,.076),Vector3(1.694,.04,.172),.004)
	m.pop()
	if zone:
		var lamp := OmniLight3D.new()
		lamp.position = p+Vector3.BACK*.92
		lamp.set_meta("facing",host.basis*Vector3.FORWARD)
		lamp.light_size = .14
		lamp.shadow_enabled = true
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 22
		lamp.distance_fade_length = 8
		lamp.distance_fade_shadow = 14
		lamp.omni_range = 4.6
		lamp.omni_attenuation = 1.28
		host.add_child(lamp)
		zone.window_lights.append(lamp)

func _clock(x: float,z: float) -> void:
	# Kitchen clock with worn brass bezel and a legible painted face.
	m.push_at(Vector3(x,1.972,z))
	m.cyl(BROWN,Vector3(0,0,.028),.187,.056,38,Vector3.BACK)
	m.cyl(BRASS,Vector3(0,0,.058),.179,.021,38,Vector3.BACK)
	m.cyl(PAPER,Vector3(0,0,.069),.161,.004,38,Vector3.BACK)
	for i in 12:
		m.push_at(Vector3.ZERO,Vector3(0,0,30*i))
		m.box(BLACK,Vector3(0,.134,.073),Vector3(.01,.024,.003))
		m.pop()
	m.tube(BLACK,Vector3(0,0,.078),Vector3(.069,-.046,.078),.007,.004)
	m.tube(BLACK,Vector3(0,0,.083),Vector3(.117,-.023,.083),.004,.003)
	m.cyl(BRASS,Vector3(0,0,.081),.012,.02,10,Vector3.BACK)
	m.pop()

func _path(material: String, points: Array, radius: float) -> void:
	for i in range(1,points.size()):
		m.tube(material,points[i-1],points[i],radius,radius,10)

# One continuous radial section, with open and turned-under edges.
func _turned(material: String, center: Vector3, section: Array) -> void:
	m.push_at(center)
	for j in range(1,section.size()):
		var a: Vector2 = section[j-1]
		var b: Vector2 = section[j]
		for i in 28:
			var r := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/28)
			var s := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/28)
			m.quad(material,r*a.x+Vector3.UP*a.y,s*a.x+Vector3.UP*a.y,
				s*b.x+Vector3.UP*b.y,r*b.x+Vector3.UP*b.y,
				(r+s)*.5*(b.y-a.y)+Vector3.UP*(a.x-b.x))
	m.pop()

func _laundry_door() -> void:
	var at := Vector3(5.87,(ceiling+2.11)*.5,-1.10)
	var size := Vector3(1.50,ceiling-2.11,.14)
	m.box("pbr_drywall_cream@abandoned",at,size)
	var head := StaticBody3D.new()
	head.name = "LaundryLintel"
	head.set_meta("surface","wood")
	head.set_meta("pen_resist",12.0)
	head.set_meta("thickness",.14)
	Zone.add_boxes(head,[[at,size]],Transform3D.IDENTITY)
	host.add_child(head)
	m.box(OAK,Vector3(5.87,2.11,-1.10),Vector3(1.61,.081,.212),.004)
	m.box(BRASS,Vector3(5.87,.008,-1.10),Vector3(1.50,.009,.108),.002)
	for s: float in [-1,1]:
		var x := 5.87+s*.748
		m.box(OAK,Vector3(x,1.05,-1.10),Vector3(.081,2.1,.199),.004)
		m.box(BROWN,Vector3(x-s*.018,1.05,-.995),Vector3(.014,2.10,.018),.002)
		for y: float in [.28,1.02,1.88]:
			m.box(BRASS,Vector3(x-s*.042,y,-1.099),Vector3(.005,.111,.066),.002)
	_item("kit_inst_switch_009",_at(6.89,1.12,-1.025))
	_item("electrical_panel",_at(6.97,1.28,-1.178,180))

func _runner(at: Vector3,w: float,d: float,color: String) -> void:
	m.push_at(at)
	m.box(color,Vector3.ZERO,Vector3(w,.009,d),.003)
	for s: float in [-1,1]:
		m.box(CANVAS,Vector3((w*.5-.04)*s,.005,0),Vector3(.018,.002,d-.04))
		for j in 3:
			var z := (d*.5-.06-.062*j)*s
			m.box(CREAM if j==1 else CLAY if color==SAGE else SAGE,Vector3(0,.005,z),Vector3(w-.10,.002,.036))
		for j in 18:
			var x := (j-8.5)*w/18
			m.tube(CANVAS,Vector3(x,-.001,d*.5*s),Vector3(x+.012*sin(j),-.003,(d*.5+.04+.012*cos(j))*s),.006,.004,5)
	m.pop()

func _book(at: Vector3,yaw: float,cover: String) -> void:
	m.push(_at(at.x,at.y,at.z,yaw))
	for y: float in [.002,.031]:
		m.box(cover,Vector3(0,y,0),Vector3(.15,.004,.215),.0016)
	m.box(PAPER,Vector3(.003,.017,0),Vector3(.139,.026,.208),.002)
	m.box(cover,Vector3(-.072,.016,0),Vector3(.009,.032,.215),.004)
	m.box(PAPER,Vector3(-.004,.034,-.04),Vector3(.108,.002,.028))
	m.pop()

func _bed(wide: bool) -> void:
	var half := .80 if wide else .50
	_runner(Vector3(0,.006,1.60),1.47+half,1.02,accent)
	# A woven blanket slumps over the footboard. The edge starts on the quilt.
	var rows := [[.514,.585],[.506,.621],[.56,.628],[.72,.622],[.89,.624],
		[.98,.619],[1.023,.606],[1.048,.511],[1.054,.34],[1.062,.275],[1.061,.228]]
	var last := []
	for j in rows.size():
		var row := []
		for i in 33:
			var u := i/32.0
			var ripple := sin(u*25+.34*j)+.55*sin(u*42-.11*j)
			var p := Vector3((u*2-1)*(half-.137)+.006*j,
				rows[j][1]+ripple*.008+.012*u,rows[j][0]+ripple*.007)
			row.append(p)
			if i and j:
				m.quad(CREAM if j in [3,9] else accent,last[i-1],last[i],p,row[i-1],
					Vector3.FORWARD if j==1 else Vector3.UP if j<6 else Vector3.BACK)
		if j and j<6:
			for i in [0,32]:
				var a: Vector3 = last[i]
				var b: Vector3 = row[i]
				m.quad(accent,a,b,b-Vector3.UP*.044,a-Vector3.UP*.044,
					Vector3.LEFT if i==0 else Vector3.RIGHT)
		last = row

func _reading_light(bedside: bool, parlor := false) -> void:
	m.push_at(Vector3(-.081,.565,-.063))
	m.cyl(BROWN,Vector3(0,.011,0),.091,.022,28)
	_turned(BRASS,Vector3.ZERO,[Vector2(.092,.015),Vector2(.089,.027),Vector2(.04,.037),Vector2(.03,.055)])
	_turned(TEAL,Vector3.ZERO,[Vector2(.051,.038),Vector2(.076,.062),Vector2(.084,.103),
		Vector2(.079,.142),Vector2(.049,.188),Vector2(.027,.222),Vector2(.025,.247)])
	m.cyl(BRASS,Vector3(0,.288,0),.021,.085,20)
	var powered := parlor or (bedside and story==1)
	m.sphere("light_warm" if powered else "pbr_plastic_white@aged",Vector3(0,.352,0),Vector3(.038,.052,.038),2)
	_turned(CANVAS,Vector3.ZERO,[Vector2(.155,.279),Vector2(.105,.468),Vector2(.101,.468),Vector2(.151,.279)])
	for p in [Vector2(.155,.279),Vector2(.105,.46)]:
		_turned(accent,Vector3.ZERO,[Vector2(p.x+.002,p.y),Vector2(p.x,p.y+.009)])
	for s: float in [-1,1]:
		m.tube(BRASS,Vector3(0,.257,0),Vector3(s*.098,.465,0),.003)
	m.cyl(BRASS,Vector3(.052,.251,.005),.002,.166,7)
	m.sphere(BRASS,Vector3(.052,.168,.005),Vector3(.006,.009,.006))
	if powered:
		var light := OmniLight3D.new()
		light.name = "ReadingLight"
		light.position = m.xform*Vector3(0,.334,0)
		light.light_color = Color("ffce8e")
		light.light_energy = .83
		light.omni_range = 3.9
		light.distance_fade_enabled = true
		light.distance_fade_begin = 24
		light.distance_fade_length = 9
		host.add_child(light)
	if bedside:
		_path(CORD,[Vector3(0,.015,-.068),Vector3(.071,.01,-.169),Vector3(.08,-.026,-.192),
			Vector3(.098,-.236,-.232),Vector3(.15,-.237,-.313)],.004)
		_item("kit_inst_socket_009",_at(.15,-.30,rear-m.xform.origin.z+.018))
	m.pop()
	if bedside:
		_item("chipped_ceramic_mug",_at(.133,.565,.123,46))
	else:
		_book(Vector3(.128,.565,.09),-7,SAGE)

func _drop_lamp(top: Vector3,drop: float) -> void:
	m.push_at(top)
	m.cyl(IRON,Vector3(0,-.022,0),.079,.044,20)
	m.cyl(CORD,Vector3(0,-drop*.5,0),.006,drop,10)
	m.cyl(BRASS,Vector3(0,-drop,0),.041,.081,16)
	_turned(ENAMEL,Vector3.DOWN*drop,[Vector2(.22,-.167),Vector2(.218,-.126),
		Vector2(.154,-.059),Vector2(.062,-.012),Vector2(.042,0),Vector2(.038,0),
		Vector2(.056,-.016),Vector2(.149,-.065),Vector2(.208,-.13),Vector2(.21,-.167)])
	m.sphere("pbr_plastic_white@dirty",Vector3(0,-drop-.11,0),Vector3(.055,.08,.055),2)
	m.pop()

func _fan(at: Vector3) -> void:
	m.push_at(at)
	m.tube(BRASS,Vector3.ZERO,Vector3.DOWN*.075,.112,.038,22)
	m.cyl(IRON,Vector3.DOWN*.16,.02,.19,14)
	_turned(BRASS,Vector3.ZERO,[Vector2(.033,-.339),Vector2(.138,-.32),Vector2(.152,-.305),
		Vector2(.152,-.234),Vector2(.11,-.219),Vector2(.03,-.21)])
	m.sphere(BISQUE,Vector3.DOWN*.36,Vector3(.118,.075,.118),2)
	for i in 5:
		m.push_at(Vector3.DOWN*.291,Vector3(0,72*i+12,0))
		m.box(BRASS,Vector3(.181,0,0),Vector3(.12,.011,.058),.004)
		m.push_at(Vector3(.19,.012,0),Vector3(82,0,0))
		m.extrude(OAK,PackedVector2Array([Vector2(0,-.041),Vector2(.391,-.073),Vector2(.437,-.064),
			Vector2(.458,-.03),Vector2(.458,.03),Vector2(.431,.065),Vector2(.391,.073),Vector2(0,.042)]),.011)
		m.pop()
		m.pop()
	m.cyl(BRASS,Vector3(.134,-.429,0),.002,.233,6)
	m.sphere(BROWN,Vector3(.134,-.546,0),Vector3(.01,.021,.01))
	m.pop()

# Gathered at the rings and released towards the hem. Keep both faces
# because the player can see the reverse from the end of the curtain rail.
func _cloth(width: float,height: float,pleats: int,color: String) -> void:
	var last := []
	for j in 17:
		var t := float(j)/16
		var row := []
		for i in range(pleats*8+1):
			var u := float(i)/(pleats*8)
			var wave := sin(TAU*pleats*u+.31*sin(6*u+3*t))
			var p := Vector3((u-.5)*width*(1+t*.175),-height*t-.009*wave,
				wave*(.035+.01*sin(3*t))+.009*cos(u*8))
			row.append(p)
			if j and i:
				var mat := CREAM if j==15 else color
				m.quad(mat,last[i-1],last[i],p,row[i-1],Vector3.BACK)
				m.quad(mat,last[i-1],last[i],p,row[i-1],Vector3.FORWARD)
		last = row

func _drapes() -> void:
	m.cyl(BROWN,Vector3(0,2.49,.171),.022,2.47,16,Vector3.RIGHT)
	for side: float in [-1,1]:
		m.sphere(BRASS,Vector3(1.24*side,2.49,.171),Vector3(.046,.038,.038))
		m.tube(BRASS,Vector3(1.13*side,2.44,0),Vector3(1.13*side,2.49,.171),.016)
		m.push_at(Vector3(.864*side,2.46,.174))
		for k in 5:
			m.cyl(BRASS,Vector3((k-2)*.084,.03,0),.036,.009,14,Vector3.RIGHT)
		_cloth(.42 if side>0 else .39,2.33,5,accent)
		m.pop()

func _peg_rail() -> void:
	m.box(OAK,Vector3(0,1.48,.019),Vector3(1.36,.13,.037),.005)
	for i in 5:
		var x := (i-2)*.26
		_path(BRASS,[Vector3(x,1.48,.028),Vector3(x,1.44,.091),Vector3(x,1.46,.113)],.01)
		m.sphere(BRASS,Vector3(x,1.462,.115),Vector3.ONE*.014)
	for x: float in [-.49,.49]:
		m.box(BROWN,Vector3(x,1.643,.114),Vector3(.026,.031,.228),.002)
		m.tube(BRASS,Vector3(x,1.538,0),Vector3(x,1.64,.185),.011)
	m.box(OAK,Vector3(0,1.674,.125),Vector3(1.39,.034,.25),.004)
	_item("photo_frame",_at(-.39,1.691,.15,9))
	_book(Vector3(.39,1.691,.124),-3,CLAY)
	m.push_at(Vector3(-.27,1.447,.09))
	_cloth(.17,.74,2,SAGE)
	m.pop()
	m.push_at(Vector3(.25,1.447,.09))
	_cloth(.16,.51,2,accent)
	m.pop()

func _footwear() -> void:
	# The raised lip catches sand under the peg rail. One sandal sits off
	# centre where its owner stepped out of it, just short of the duffel.
	m.push_at(Vector3(0,.005,.308))
	m.box("pbr_rubber_grey@weathered",Vector3.ZERO,Vector3(.879,.009,.477),.004)
	for side: float in [-1,1]:
		m.box(CORD,Vector3(0,.016,side*.226),Vector3(.874,.032,.019),.006)
		m.box(CORD,Vector3(side*.427,.016,0),Vector3(.018,.032,.445),.006)
	for i in 16:
		m.box(CORD,Vector3((i-7.5)*.051,.006,0),Vector3(.006,.005,.417),.002)
	for s: float in [-1,1]:
		m.push(_at(-.147+s*.082,.011,.016*s,s*7))
		_sandal(s,1.0,BROWN)
		m.pop()
		if story==1:
			m.push(_at(.183+s*.071,.011,.051*s,12+s*5))
			_sandal(s,.688,CLAY)
			m.pop()
	m.pop()

func _sandal(side: float,scale: float,strap: String) -> void:
	m.push_at(Vector3.ZERO,Vector3.ZERO,Vector3.ONE*scale)
	var outline := PackedVector2Array()
	for i in 32:
		var a := TAU*i/32.0
		var x := .059*sin(a)*(1.0-.23*cos(a)-.126*absf(sin(a)))
		outline.append(Vector2(x+.008*side*sin(a*.5),.141*cos(a)))
	for i in 2:
		m.push_at(Vector3(0,.009+.015*i,0),Vector3(90,0,0),Vector3.ONE*(1.0-.03*i))
		m.extrude(CORD if i==0 else CANVAS,outline,.018 if i==0 else .013)
		m.pop()
	for k in 2:
		var z := -.063+k*.06
		for i in 12:
			var a := i*PI/12.0
			var b := (i+1)*PI/12.0
			var p := Vector3(.055*cos(a),.024+.057*sin(a),z)
			var q := Vector3(.055*cos(b),.024+.057*sin(b),z)
			var edge := Vector3.BACK*.04
			var normal := Vector3(cos(a+.132),sin(a+.132),0)
			m.quad(strap,p,q,q+edge,p+edge,normal)
			m.quad(strap,p,q,q+edge,p+edge,-normal)
			m.tube(CANVAS,p,q,.0016,.0016,5,false)
		m.box(BRASS,Vector3(side*.046,.062,z+.02),Vector3(.009,.026,.042),.003,Vector3(0,0,side*37))
	m.pop()

# An original layered-paper print of the mesa, in a rebated oak frame.
func _landscape(at: Vector3,width: float) -> void:
	m.push_at(at,Vector3.ZERO,Vector3.ONE*width)
	m.box(BROWN,Vector3(0,0,.013),Vector3(1,.566,.025),.004)
	m.box(PAPER,Vector3(0,0,.027),Vector3(.957,.523,.005))
	m.box("pbr_paper_kraft@aged",Vector3(0,0,.031),Vector3(.90,.466,.003))
	m.cyl(CREAM,Vector3(.227,.097,.034),.079,.002,32,Vector3.BACK)
	for band in 3:
		var contour := PackedVector2Array([Vector2(-.45,-.233),Vector2(.45,-.233)])
		for i in 21:
			var x := .45-i*.045
			var y := .059*sin(i*.58+band)+.016*cos(i*2+story)-.069*band
			if i>=10 and i<=14 and band==0:
				y = .104+.005*cos(i)
			contour.append(Vector2(x,y))
		m.push_at(Vector3(0,0,.037+.003*band))
		m.extrude([CLAY,SAGE,BROWN][band],contour,.002)
		m.pop()
	m.pop()

func _media() -> void:
	# Thin, weathered pine slats on the wall behind the television.
	m.box("pbr_planks_dark@weathered",Vector3(0,1.36,-.304),Vector3(2.24,2.45,.022))
	for i in 22:
		m.box(OAK if i%5 else BROWN,Vector3((i-10.5)*.101,1.36,-.277),Vector3(.083,2.46,.033),.002)
	m.box(BROWN,Vector3(0,1.65,-.121),Vector3(2.35,.035,.305),.005)
	for s: float in [-1,1]:
		m.tube(BRASS,Vector3(.81*s,1.445,-.278),Vector3(.81*s,1.633,-.03),.009)
		m.box(IRON,Vector3(.81*s,1.62,-.129),Vector3(.035,.025,.259),.003)
	_item("photo_frame",_at(-.7,1.668,-.079,7))
	_item("photo_frame",_at(-.44,1.668,-.113,-8))
	for i in 3:
		_book(Vector3(.666,1.668+.033*i,-.116),-4+7*i,CLAY if i==1 else SAGE)
	_path(CORD,[Vector3(0,.705,-.062),Vector3(.32,.602,-.233),Vector3(.54,.37,-.238),
		Vector3(.748,.192,-.196),Vector3(.924,.27,-.215)],.006)
	_item("kit_inst_socket_009",_at(.924,.217,-.255))

func _study() -> void:
	_item("photo_frame",_at(-.545,.764,-.177,13))
	_book(Vector3(.144,.764,.051),-11,accent)
	_book(Vector3(.146,.797,.053),6,SAGE)
	if story==0:
		_item("open_glass_jar",_at(-.576,.764,.145))
		_item("torn_cardboard_packaging",_at(.697,.001,.749,-8))
	elif story==2:
		_item("portable_radio",_at(.467,.764,.147,-13))
		_item("coiled_extension_cord",_at(.612,.001,.717,27))
	elif story==3:
		_item("empty_blister_pack",_at(.449,.764,.093,-12))
		_item("torn_shipping_envelope",_at(.703,.001,.632,8))
	m.push_at(Vector3(.389,.764,-.15))
	m.cyl(IRON,Vector3(0,.05,0),.041,.1,20)
	m.cyl(BRASS,Vector3(0,.098,0),.043,.006,20)
	for i in 6:
		var end := Vector3(.052*sin(i*3),.137+i*.012,.054*cos(i*4))
		m.tube([CLAY,BRASS,SAGE][i%3],Vector3.ZERO,end,.005,.005,6)
		m.tube(OAK,end,end+Vector3.UP*.009,.005,.001,6)
	m.pop()
	_item("papers_caught_against_obstacles",_at(-.653,.001,.592,14))

func _counter(trailer: bool) -> void:
	# Plaster pack-out behind the old cupboard and shallow tile upstand.
	m.box("pbr_drywall_green@dirty",Vector3(0,1.105,-.368 if trailer else -.393),
		Vector3(2.42,2.02,.114 if trailer else .164),.003)
	m.box(TEAL,Vector3(0,1.269,-.301),Vector3(2.393,.269,.016))
	m.box(OAK,Vector3(0,2.128,-.225),Vector3(2.461,.048,.50),.005)
	_item("coffee_maker",_at(.973,.909,-.101,-4))
	_item("kit_inst_socket_009",_at(.944,1.203,-.292))
	_path(CORD,[Vector3(.963,.962,-.219),Vector3(1.10,.948,-.255),
		Vector3(1.134,1.053,-.256),Vector3(1.027,1.138,-.244),Vector3(.938,1.239,-.252)],.004)
	for j in 3:
		m.push_at(Vector3(-.836+j*.174,2.152,-.171))
		m.cyl(BISQUE,Vector3(0,.079,0),.068,.158,24)
		m.cyl(BROWN,Vector3(0,.165,0),.072,.019,24)
		m.cyl(accent,Vector3(0,.054,0),.07,.023+j*.011,24)
		m.cyl(BRASS,Vector3(0,.183,0),.018,.021,16)
		m.pop()
	if story==3:
		_item("cracked_dinner_plate",_at(-.41,.003,.81,-22))
		_item("scattered_plastic_cutlery",_at(-.78,.003,.678,33))
	else:
		_item("dish_rack",_at(.813,2.152,-.19,-5))

func _range(has_power := true) -> void:
	# Folded, vented canopy with a grease screen and an unpowered task light.
	m.box(TEAL,Vector3(0,1.31,-.406),Vector3(.853,.821,.14),.003)
	m.box(ENAMEL,Vector3(0,1.672,-.177),Vector3(.864,.089,.565),.013)
	m.box(IRON,Vector3(0,1.626,-.19),Vector3(.641,.01,.364),.004)
	for j in 12:
		m.box(STEEL,Vector3(.048*(j-5.5),1.616,-.193),Vector3(.027,.015,.325),.003)
	for x: float in [.214,.279,.344]:
		m.box(BLACK,Vector3(x,1.671,.108),Vector3(.042,.03,.022),.003)
	var powered := has_power and story==1
	m.box("light_warm" if powered else BISQUE,Vector3(0,1.616,.067),Vector3(.364,.019,.045),.006)
	if powered:
		var cone := SpotLight3D.new()
		cone.transform = m.xform*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(0,1.585,.05))
		cone.spot_angle = 54
		cone.spot_range = 2.01
		cone.light_color = Color("ffdc99")
		cone.light_energy = 1.15
		cone.shadow_enabled = true
		cone.distance_fade_enabled = true
		cone.distance_fade_begin = 20
		cone.distance_fade_length = 7
		host.add_child(cone)
	var last: Array[Vector3] = []
	for k in 2:
		var width := .415 if k==0 else .165
		var depth := .086 if k==0 else -.159
		var y := 1.716 if k==0 else 1.919
		var row: Array[Vector3] = [Vector3(-width,y,-.45),Vector3(-width,y,depth),
			Vector3(width,y,depth),Vector3(width,y,-.45)]
		if k:
			for i in 3:
				m.quad(ENAMEL,last[i],last[i+1],row[i+1],row[i],[Vector3.LEFT,Vector3.BACK,Vector3.RIGHT][i])
		last = row
	m.box(STEEL,Vector3(0,(ceiling+1.918)*.5,-.307),Vector3(.331,ceiling-1.918,.301),.008)
	m.box(IRON,Vector3(0,ceiling-.019,-.307),Vector3(.396,.038,.315),.006)
	# Enamel cooking pot with a rolled lip, lid, knob and two loop grips.
	m.push_at(Vector3(.18,.932,.12))
	_turned("pbr_metal_painted_red@weathered",Vector3.ZERO,[Vector2(.096,0),
		Vector2(.11,.009),Vector2(.115,.146),Vector2(.119,.149),Vector2(.119,.157),Vector2(.107,.157)])
	_turned(STEEL,Vector3.ZERO,[Vector2(.12,.153),Vector2(.12,.161),Vector2(.106,.167),Vector2(.075,.183),Vector2(.015,.187)])
	m.tube(BLACK,Vector3.UP*.184,Vector3.UP*.209,.014,.023,18)
	for s: float in [-1,1]:
		_path(STEEL,[Vector3(s*.11,.093,-.032),Vector3(s*.153,.114,-.032),
			Vector3(s*.153,.114,.032),Vector3(s*.11,.093,.032)],.007)
	m.pop()

func _wash(trailer: bool, lantern_left := true) -> void:
	# The hoses rise to a recessed shutoff box behind the washer.
	if trailer:
		m.push_at(Vector3(0,0,.025))
	m.box(IRON,Vector3(0,1.18,-.429),Vector3(.368,.214,.055),.009)
	m.box(STEEL,Vector3(0,1.18,-.394),Vector3(.341,.185,.016),.004)
	for s: float in [-1,1]:
		var x := s*.102
		m.cyl(BRASS,Vector3(x,1.18,-.341),.021,.11,14,Vector3.BACK)
		m.cyl("pbr_plastic_red@aged" if s<0 else "pbr_plastic_blue@aged",
			Vector3(x,1.215,-.313),.031,.013,16)
		_path(CORD,[Vector3(x,1.16,-.308),Vector3(x,1.045,-.308),
			Vector3(x*1.2,.922,-.344),Vector3(x*1.5,.67,-.35),Vector3(x*1.5,.60,-.27)],.015)
	m.box(OAK,Vector3(.35,1.59,-.265),Vector3(1.31,.033,.388),.004)
	for x: float in [-.18,.83]:
		m.tube(STEEL,Vector3(x,1.275,-.46),Vector3(x,1.575,-.133),.012)
	_item("empty_detergent_bottle",_at(.533,1.607,-.214,7))
	_item("shower_caddy",_at(.039,1.607,-.220,-7))
	if lantern_left and story in [1,2]:
		# The glass globe is a broad source. Its shadow must stop at the partition.
		_item("camp_lantern",_at(.12,.86,.094,8))
		var lantern := OmniLight3D.new()
		lantern.position = m.xform*Vector3(.12,1.005,.094)
		lantern.light_color = Color("ffbf73")
		lantern.light_energy = 1.3
		lantern.omni_range = 5.0
		lantern.light_size = .075
		lantern.shadow_enabled = true
		lantern.distance_fade_enabled = true
		lantern.distance_fade_begin = 32
		lantern.distance_fade_length = 10
		host.add_child(lantern)
	else:
		_item("open_glass_jar",_at(.128,.86,.117))
	if trailer:
		m.pop()

func _towel_bar(at: Vector3) -> void:
	m.push_at(at)
	for s: float in [-1,1]:
		m.cyl(STEEL,Vector3(s*.278,0,.056),.018,.114,16,Vector3.BACK)
	m.cyl(STEEL,Vector3(0,0,.102),.011,.583,12,Vector3.RIGHT)
	m.push_at(Vector3(-.036,.012,.12))
	_cloth(.31,.64,3,accent)
	m.pop()
	m.pop()

func _vanity(trailer: bool) -> void:
	# Splash wall, porcelain edge, original mixer and chipped mirror.
	var width := 3.32 if trailer else 3.589
	m.box(TEAL,Vector3(width*.5-.814,.65,-.336),Vector3(width,1.25,.076),.004)
	m.box(BISQUE,Vector3(width*.5-.814,1.29,-.332),Vector3(width+.008,.038,.101),.005)
	m.box("pbr_drywall_cream@dirty",Vector3(0,1.52,-.306),Vector3(.823,1.173,.097))
	m.box(BRASS,Vector3(0,1.983,-.24),Vector3(.74,.099,.037),.009)
	for i in 3:
		var x := (i-1)*.233
		m.cyl(IRON,Vector3(x,1.982,-.187),.038,.091,18,Vector3.BACK)
		m.sphere(BISQUE,Vector3(x,1.979,-.103),Vector3.ONE*.059,2)
	_item("soap_dispenser",_at(.543,.993,-.294))
	_item("kit_inst_socket_009",_at(-.576,1.09,-.294))
	_runner(Vector3(.08,.012,.836),1.166,.644,accent)
	m.push_at(Vector3(.354,.87,.064))
	m.cyl(BISQUE,Vector3(0,.052,0),.043,.104,18)
	m.cyl(IRON,Vector3(0,.105,0),.035,.002,18)
	for s: float in [-1,1]:
		m.tube(SAGE if s<0 else CLAY,Vector3.ZERO,Vector3(.052*s,.168,0),.006)
		m.box(CREAM,Vector3(s*.055,.179,0),Vector3(.013,.038,.019),.005,Vector3(0,0,-14*s))
	m.pop()

func _tub(trailer: bool) -> void:
	# Local -Z points at the mixer. A tile return closes the plumbing chase.
	m.box(TEAL,Vector3(0,1.126,-.897),Vector3(1.046,2.244,.116),.003)
	m.box(TEAL,Vector3(-.456,1.126,.038),Vector3(.119,2.244,1.792),.004)
	m.box(BISQUE,Vector3(-.454,2.256,.038),Vector3(.13,.035,1.811),.006)
	m.box(BISQUE,Vector3(0,2.256,-.894),Vector3(1.045,.035,.133),.006)
	m.box(BISQUE,Vector3(-.453,1.113,.91),Vector3(.132,2.21,.062),.005)
	# Shower rose, collar and cross handles.
	m.cyl(STEEL,Vector3(0,2.087,-.834),.058,.047,24,Vector3.BACK)
	_path(STEEL,[Vector3(0,2.087,-.82),Vector3(0,2.087,-.63),Vector3(0,2.062,-.595)],.013)
	m.tube(STEEL,Vector3(0,2.067,-.603),Vector3(0,2.003,-.555),.021,.067,26)
	m.cyl(IRON,Vector3(0,2,-.552),.064,.009,24,Vector3(0,-.8,.6))
	for s: float in [-1,1]:
		var p := Vector3(.117*s,1.10,-.79)
		m.cyl(STEEL,p,.027,.126,14,Vector3.BACK)
		m.cyl(BRASS,p+Vector3.BACK*.056,.01,.118,12,Vector3.RIGHT)
		m.cyl(BRASS,p+Vector3.BACK*.056,.01,.118,12)
	m.cyl(STEEL,Vector3(.393,2.078,.038),.015,1.86,16,Vector3.BACK)
	m.tube(STEEL,Vector3(.403,2.078,.94),Vector3(-.476,2.078,.94),.014)
	m.push_at(Vector3(.411,2.035,.53),Vector3(0,90,0))
	for i in 6:
		m.cyl(BRASS,Vector3(i*.105-.25,.028,-.012),.038,.007,15,Vector3.RIGHT)
	_cloth(.65,1.758,7,SAGE)
	m.pop()
	_runner(Vector3(.847,.012,.09),.635,1.47,SAGE)
	# A trailer has a washing machine against this wall.
	if trailer:
		return
	m.push_at(Vector3(-.514,0,1.835),Vector3(0,90,0))
	m.box("pbr_planks_green@weathered",Vector3(0,.63,-.004),Vector3(1.752,1.249,.043),.005)
	m.box(OAK,Vector3(0,1.271,.043),Vector3(1.762,.038,.153),.003)
	for s: float in [-1,1]:
		m.box(ENAMEL,Vector3(s*.484,1.63,.019),Vector3(.041,.501,.04),.005)
		m.tube(STEEL,Vector3(s*.484,1.44,.033),Vector3(s*.484,1.589,.211),.011)
	m.box(OAK,Vector3(0,1.604,.132),Vector3(1.128,.03,.267),.004)
	_item("shower_caddy",_at(.314,1.619,.139,-5))
	for i in 3:
		var center := Vector3(-.354+.154*i,1.694,.123+.011*i)
		m.cyl(CREAM if i!=1 else accent,center,.075,.208,22,Vector3.BACK)
		m.cyl(CANVAS,center+Vector3.BACK*.106,.067,.009,18,Vector3.BACK)
		m.cyl(BROWN,center+Vector3.BACK*.111,.013,.009,16,Vector3.BACK)
	m.pop()
