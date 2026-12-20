extends MapBuilding
## The driver's house at Mercy Springs. Origin is the northwest wall centre.
## The measured plan supplies openings, all solid elements and furniture poses.
const HOME := preload("res://scripts/world/badlands/domestic.gd")
const STUCCO := "pbr_concrete_light@weathered"
const PLASTER := "pbr_drywall_cream@aged"
const WHITE := "pbr_drywall_white@dirty"
const SAGE := "pbr_drywall_green@aged"
const TRIM := "pbr_metal_painted_beige@weathered"
const METAL := "pbr_steel_galvanised@weathered"
const IRON := "pbr_steel_dark@aged"
const BRASS := "pbr_steel_brass@aged"
const RED := "pbr_metal_painted_red@weathered"
const BLUE := "pbr_planks_blue@weathered"
const WOOD := "pbr_wood_dark@aged"
const BEAM := "pbr_planks_bare@weathered"
const FLOOR := "pbr_planks_bare@aged"
const TILE := "pbr_tile_cream@dirty"
const BASE := "pbr_concrete@dirty"
const SLATE := "pbr_metal_painted_grey@weathered"
const GLASS := "pbr_glass_clear@aged"
const SIDE := [-1.,1.]
var shell := MeshKit.new()
var body := StaticBody3D.new()
var house := HOME.new()
var items := []
var layout: Dictionary

func _solid(at: Vector3, size: Vector3, rotation_deg := Vector3.ZERO) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box
	collider.position = at
	collider.rotation_degrees = rotation_deg
	body.add_child(collider)

func _wall(part: Array) -> void:
	var along: bool = part[0]=="x"
	var u: float = (part[2]+part[3])*.5
	var y: float = (part[5]+part[6])*.5
	var at := Vector3(u,y,part[1]) if along else Vector3(part[1],y,u)
	var w: float = part[3]-part[2]
	var h: float = part[6]-part[5]
	var t: float = part[4]
	var turn := Vector3(0,0 if along else 90,0)
	_solid(at,Vector3(w,h,t),turn)
	shell.push_at(at,turn)
	var outer := t>.2
	shell.box(STUCCO if outer else PLASTER,Vector3.ZERO,Vector3(w,h,t))
	# Warm interior plaster separated from the exterior render. Rough
	# openings retain the full masonry return and a shadow line.
	for sign_z: float in SIDE:
		if outer:
			if (part[1]==0 and sign_z<0.) or (part[1]>0 and sign_z>0.):
				continue
			shell.box(PLASTER,Vector3(0,0,sign_z*(t*.5+.006)),Vector3(w,h,.012))
		if part[5]==0:
			shell.box(WOOD,Vector3(0,.055-h*.5,sign_z*(t*.5+.017)),Vector3(w,.11,.034),.003)
		if part[6]>2.6:
			shell.box(TRIM,Vector3(0,h*.5-.023,sign_z*(t*.5+.018)),Vector3(w,.046,.038),.003)
	shell.pop()

func _opening(axis: String, fixed: float, depth: float, row: Array) -> void:
	var along := axis=="x"
	var u: float = row[0]
	var w: float = row[1]
	var low: float = row[2]
	var h: float = row[3]-low
	var kind: String = row[4]
	var turn := Vector3(0,0 if along else 90,0)
	var pos := Vector3(u,low,fixed) if along else Vector3(fixed,low,u)
	shell.push_at(pos,turn)
	if low>0.:
		var side := -1. if fixed==0 else 1.
		var pane := "pbr_glass_frosted@aged" if kind=="frost" else GLASS
		_solid(pos+Vector3.UP*h*.5,Vector3(w,h,.05),turn)
		# Deep masonry reveal, dressed sill and a pair of offset sliding lights.
		shell.box(STUCCO,Vector3(0,-.026,side*.044),Vector3(w+.14,.066,.385),.006)
		shell.box(IRON,Vector3(0,-.051,side*.223),Vector3(w+.135,.017,.013),.002)
		for s: float in SIDE:
			shell.box(WOOD,Vector3(s*(w*.5-.029),h*.5,0),Vector3(.058,h,.168),.003)
			shell.box(WOOD,Vector3(0,h*.5+s*(h*.5-.027),0),Vector3(w,.054,.168),.003)
			shell.box(TRIM,Vector3(s*(w*.5+.021),h*.5,-side*.153),Vector3(.088,h+.116,.028),.004)
		var count := 3 if kind=="picture" else 2
		var bay := (w-.084)/count
		for i in count:
			var x := bay*(i-.5*(count-1))
			var z := .024 if i%2 else -.024
			for s: float in SIDE:
				shell.box(TRIM,Vector3(x+s*(bay*.5-.018),h*.5,z),Vector3(.036,h-.08,.052),.003)
				shell.box(TRIM,Vector3(x,h*.5+s*(h*.5-.071),z),Vector3(bay,.043,.052),.003)
			shell.box(pane,Vector3(x,h*.5,z),Vector3(bay-.062,h-.17,.009))
		shell.box(BRASS,Vector3(.064,.18,-side*.073),Vector3(.022,.14,.04),.004)
	else:
		var paint := WOOD if depth>.2 else TRIM
		for s: float in SIDE:
			shell.box(paint,Vector3(s*(w*.5-.027),h*.5,0),Vector3(.054,h,depth+.036),.004)
			for f: float in SIDE:
				shell.box(paint,Vector3(s*(w*.5+.015),h*.5,f*(depth*.5+.029)),Vector3(.082,h+.034,.028),.003)
				shell.box(paint,Vector3(0,h-.005,f*(depth*.5+.029)),Vector3(w+.107,.084,.028),.003)
		shell.box(paint,Vector3(0,h-.033,0),Vector3(w,.066,depth+.032),.003)
		shell.box(BRASS,Vector3(0,.007,0),Vector3(w-.106,.014,depth+.049),.002)
		if kind!="hall":
			_leaf(w,h,kind)
	shell.pop()

func _leaf(w: float,h: float,kind: String) -> void:
	# Fully opened against the return. Preserve the swept threshold.
	var sign_x := -1. if kind in ["entry","driver","child"] else 1.
	var sign_z := -1. if kind in ["entry","driver","yard","laundry"] else 1.
	var origin := Vector3(sign_x*(w*.5-.052),.018,sign_z*.11)
	var leaf := w-.12
	var turn := Vector3(0,sign_x*sign_z*90.,0)
	var mat := BLUE if kind=="entry" else BEAM if kind=="yard" else "pbr_planks_white@aged"
	var mid := Vector3(-sign_x*leaf*.5,(h-.1)*.5,0)
	var world := shell.xform*Transform3D(Basis.from_euler(turn*PI/180.),origin)
	_solid(world*mid,Vector3(leaf,h-.1,.043),world.basis.get_euler()*180./PI)
	shell.push_at(origin,turn)
	shell.box(mat,mid,Vector3(leaf,h-.1,.043),.003)
	for face: float in SIDE:
		for y: float in [.5,1.48]:
			var half := leaf*.5-.118
			for side: float in SIDE:
				shell.box(mat,Vector3(mid.x+side*half,y,face*.024),Vector3(.031,.726,.014),.003)
				shell.box(mat,Vector3(mid.x,y+side*.357,face*.024),Vector3(half*2,.032,.014),.003)
		var handle := Vector3(-sign_x*(leaf-.071),.945,.042*face)
		shell.cyl(BRASS,handle,.041,.057,24,Vector3.BACK)
		shell.sphere(BRASS,handle+Vector3.BACK*.052*face,Vector3(.033,.033,.028),2)
	for y: float in [.18,1.01,1.85]:
		shell.cyl(BRASS,Vector3(0,y,0),.012,.119,12)
		shell.box(BRASS,Vector3(-sign_x*.029,y,.021),Vector3(.058,.096,.006),.001)
	shell.pop()

func _slab() -> void:
	for v in [Vector3(4.085,8.43,9.46),Vector3(11.53,6.4,10.26)]:
		var mid := Vector3(v.x,-.48,v.z*.5-.13)
		var size := Vector3(v.y,.93,v.z)
		_solid(mid,size)
		shell.box(BASE,mid,size,.007)
	for room: Array in layout.rooms:
		var x: float = (room[1]+room[3])*.5
		var z: float = (room[2]+room[4])*.5
		var tile: bool = room[5]=="work"
		shell.box(TILE if tile else FLOOR,Vector3(x,-.007,z),Vector3(room[3]-room[1],.019,room[4]-room[2]))
	# Continuous sealed ceiling, with timber head plates at the ends.
	for wing in [Vector3(4.08,8.46,9.49),Vector3(11.53,6.4,10.26)]:
		var mid := Vector3(wing.x,2.745,wing.z*.5-.13)
		shell.box(WHITE,mid,Vector3(wing.y,.13,wing.z))
		_solid(mid,Vector3(wing.y,.13,wing.z))
	for at: Vector3 in [Vector3(6.38,-.111,10.19),Vector3(6.12,-.111,-.92)]:
		var size := Vector3(3.57 if at.z>0 else 2.14,.2,1.93)
		shell.box(BASE,at,size,.007)
		_solid(at,size)
		for i in 3:
			var step := at+Vector3(0,-.14*(i+1),signf(at.z)*(1.13+.334*i))
			var s := Vector3(size.x,.2,.34)
			shell.box(STUCCO,step,s,.006)
			_solid(step,s)

func _roof() -> void:
	# A shallow standing-seam gable spans both wings. A vented wood fascia
	# protects the chalky render, with overhangs above the western windows.
	var ridge := 4.9
	var height := 4.07
	for side: float in SIDE:
		var run := 5.96
		var rise := 1.26
		var length := Vector2(run,rise).length()
		var center := Vector3(7.30,height-rise*.5,ridge+side*run*.5)
		var tilt := Vector3(side*rad_to_deg(atan(rise/run)),0,0)
		shell.push_at(center,tilt)
		shell.box(BEAM,Vector3.ZERO,Vector3(16.26,.125,length),.004)
		shell.box(SLATE,Vector3.UP*.077,Vector3(16.32,.032,length+.06),.002)
		for i in 35:
			shell.box(METAL,Vector3((i-17)*.476,.111,0),Vector3(.019,.044,length+.044),.002)
		for i in 25:
			shell.box(WOOD,Vector3((i-12)*.657,-.141,0),Vector3(.078,.164,length-.03),.003)
		for s: float in SIDE:
			shell.box(RED,Vector3(8.132*s,-.047,0),Vector3(.063,.273,length+.048),.003)
		shell.box(RED,Vector3(0,-.062,side*length*.5),Vector3(16.34,.249,.057),.003)
		shell.pop()
		_solid(center,Vector3(16.26,.16,length),tilt)
	shell.cyl(METAL,Vector3(7.3,height+.072,ridge),.104,16.39,16,Vector3.RIGHT)
	for s: float in SIDE:
		var x := 7.3+s*7.39
		for f: float in SIDE:
			shell.poly(STUCCO,[Vector3(x,2.77,-.125),Vector3(x,3.006,-.125),
				Vector3(x,4.06,4.9),Vector3(x,2.945,10.13),Vector3(x,2.77,10.13)],Vector3.RIGHT*f)
		for j in 9:
			shell.box(IRON,Vector3(x+s*.018,3.22+j*.038,4.9),Vector3(.05,.023,.76),.003)
	for face: float in SIDE:
		if face<0:
			shell.box(WOOD,Vector3(7.30,2.855,-.12),Vector3(14.86,.261,.148))
		var z := ridge+face*6.05
		shell.box(METAL,Vector3(7.3,2.763,z),Vector3(16.37,.118,.13),.011)
		for x: float in [.13,14.44]:
			var drain := -.204 if face<0 else 9.407 if x<1 else 10.235
			var pts := [Vector3(x,2.755,z),Vector3(x,2.46,z),Vector3(x,2.17,drain),
				Vector3(x,.05,drain),Vector3(x,-.124,drain+face*.34)]
			for j in pts.size()-1:
				shell.tube(METAL,pts[j],pts[j+1],.048,.048,14)
			for y: float in [.48,1.99]:
				shell.cyl(IRON,Vector3(x,y,drain),.054,.028,16)
	for x: float in [4.72,8.14]:
		shell.box(WOOD,Vector3(x,1.36,10.69),Vector3(.132,2.74,.132),.003)
		_solid(Vector3(x,1.36,10.69),Vector3(.132,2.74,.132))
		shell.box(IRON,Vector3(x,.11,10.69),Vector3(.153,.246,.153),.004)
	shell.box(WOOD,Vector3(6.42,2.587,10.69),Vector3(3.85,.174,.153),.005)

func _interior() -> void:
	house.m = shell
	house.host = self
	house.kit = items
	house.story = 1
	house.accent = house.CLAY
	house.ceiling = 2.68
	house.rear = .13
	for row: Array in layout.furniture:
		var key := String(row[0])
		if key in layout.get("containers",{}).values():
			continue
		var t := Transform3D(Basis(Vector3.UP,deg_to_rad(row[3])),Vector3(row[1],layout.get("floor_offsets",{}).get(key,0.),row[2]))
		if KitLib.has(key):
			items.append([key,t,{"wear":"weathered","lights":false}])
		else:
			furnish(key,t,true,"weathered")
		shell.push(t)
		match key:
			"bed_double","bed_single":
				house._bed(key=="bed_double")
			"nightstand": house._reading_light(row[1]<12)
			"desk": house._study()
			"stove": house._range()
			"kitchen_counter": house._counter(false)
			"tv_stand": house._media()
			"washer": house._wash(false)
			"bathtub": house._tub(false)
			"bathroom_cabinet": _bath_finish()
			"toilet": house._towel_bar(Vector3(.51,1.42,-.427))
			"dining_table":
				house._drop_lamp(Vector3.UP*2.68,.84)
				house._item("chipped_ceramic_mug",house._at(.632,.765,-.19,61))
			"dresser":
				house._item("photo_frame",house._at(-.18,.891,-.018,-8))
				house._book(Vector3(.08,.892,.102),12,house.SAGE)
			"coffee_table":
				house._item("portable_radio",house._at(-.034,.426,-.186,-6))
				house._item("chipped_ceramic_mug",house._at(.415,.426,-.139,55))
		shell.pop()
	house._fan(Vector3(2.76,2.68,6.78))
	house._runner(Vector3(6.57,.009,7.25),1.26,3.11,house.SAGE)
	house._runner(Vector3(10.93,.009,4.80),4.85,.92,house.CLAY)
	house._landscape(Vector3(6.64,1.66,3.183),1.85)
	# Repaired pine headboard with an interrupted knot line.
	for i in 15:
		shell.box(BEAM if i%5 else WOOD,Vector3(11.35+.135*i,1.039,.162),Vector3(.131,1.82,.033),.003)
	shell.box(WOOD,Vector3(12.29,1.966,.177),Vector3(2.069,.058,.1),.004)
	shell.push_at(Vector3(8.217,0,7.57),Vector3(0,-90,0))
	house._peg_rail()
	shell.pop()
	shell.push_at(Vector3(2.58,0,9.05),Vector3(0,180,0),Vector3(1.47,1,1))
	house._drapes()
	shell.pop()
	shell.push_at(Vector3(7.74,0,3.185))
	house._clock(0.,0.)
	shell.pop()
	for p: Vector3 in [Vector3(6.51,2.68,5.38),Vector3(10.49,2.68,1.72),Vector3(12.62,2.68,7.52)]:
		house._drop_lamp(p,.4)
	for x: float in [5.84,7.43]:
		house._item("kit_inst_switch_009",house._at(x,1.16,9.049,180))
	house._item("kit_ind_light_caged_025",house._at(7.56,1.99,9.337))
	house._item("electrical_panel",house._at(7.43,1.44,-.139,180))

func _porch() -> void:
	# Boards under the extended trusses. Splash stains end at the stone skirt.
	shell.box(WOOD,Vector3(4.1,2.884,9.28),Vector3(8.45,.24,.18))
	shell.box(WOOD,Vector3(11.51,2.816,10.02),Vector3(6.47,.17,.18))
	for j in 12:
		shell.box(BEAM,Vector3(6.41,2.701,9.4+j*.122),Vector3(3.72,.031,.119),.002)
	for side: float in SIDE:
		var x := 6.43+side*1.71
		shell.tube(WOOD,Vector3(x,2.04,10.69),Vector3(x-side*.51,2.55,10.69),.076,.076,4,true,.785)
		for y: float in [2.54,2.14,.154]:
			shell.cyl(METAL,Vector3(x,y,10.769),.023,.031,6,Vector3.BACK)
	# Deep foreground reveal plus an old screen track, strike and kick plate.
	shell.box(BRASS,Vector3(6.057,1.01,9.22),Vector3(.009,.126,.052),.002)
	shell.box(IRON,Vector3(6.647,2.257,9.415),Vector3(1.61,.033,.09),.003)
	shell.box(RED,Vector3(5.37,1.75,9.373),Vector3(.74,.271,.045),.013)
	for s: float in SIDE:
		shell.cyl(METAL,Vector3(5.37+s*.32,1.75,9.399),.011,.009,12,Vector3.BACK)
	var unit_number := Label3D.new()
	unit_number.position = Vector3(5.37,1.75,9.398)
	unit_number.text = "4 1 7"
	unit_number.font_size = 62
	unit_number.pixel_size = .0033
	unit_number.shaded = true
	unit_number.modulate = Color("f2e4ba")
	unit_number.double_sided = false
	add_child(unit_number)
	shell.push_at(Vector3(5.28,0,9.36))
	house._footwear()
	shell.pop()
	# Wall-mounted hose bib, reel and dusty rubber loops at the downspout.
	shell.cyl(METAL,Vector3(9.22,.72,10.20),.043,.18,14,Vector3.BACK)
	shell.cyl(BRASS,Vector3(9.22,.81,10.27),.016,.117,12)
	shell.cyl(RED,Vector3(9.22,.87,10.27),.065,.018,12)
	for j in 4:
		var prev := Vector3.ZERO
		for i in 37:
			var a := float(i)*TAU/36.
			var at := Vector3(9.83+(.202+j*.011)*cos(a),.534+(.292+j*.013)*sin(a),10.20+.027*j)
			if i:
				shell.tube("pbr_rubber_black@weathered",prev,at,.015,.015,8)
			prev = at
	shell.box(IRON,Vector3(9.83,.828,10.205),Vector3(.208,.041,.184),.004)
	for x: float in [5.92,6.01]:
		shell.cyl(IRON,Vector3(x,1.13,9.341),.016,.018,16,Vector3.BACK)
	# Deep-set timber sun screens on the west windows.
	for row in [[2.52,2.14],[5.08,1.59]]:
		for i in 7:
			shell.box(BEAM,Vector3(-.45-i*.107,2.39-i*.036,row[0]),Vector3(.124,.029,row[1]),.004,Vector3(0,0,24))
		for s: float in SIDE:
			var z: float = row[0]+s*(row[1]*.5-.103)
			shell.tube(IRON,Vector3(-.135,1.69,z),Vector3(-.986,2.166,z),.019,.019,12)
			shell.tube(IRON,Vector3(-.135,2.46,z),Vector3(-1.061,2.14,z),.023,.023,12)

func _services() -> void:
	# Raised plenum, corner stiles and intake blades on the roof cooler.
	shell.push_at(Vector3(5.68,3.912,3.32))
	for side: float in SIDE:
		shell.box(IRON,Vector3(.523*side,-.111,0),Vector3(.061,.364,1.11),.004)
	shell.box(METAL,Vector3(0,.046,0),Vector3(1.35,.176,1.23),.024)
	shell.box(SLATE,Vector3(0,.55,0),Vector3(1.21,.91,1.13),.021)
	for s: float in SIDE:
		for f: float in SIDE:
			shell.box(TRIM,Vector3(.593*s,.59,.551*f),Vector3(.12,.887,.122),.014)
		for j in 19:
			shell.box(TRIM,Vector3(.619*s,.198+j*.042,0),Vector3(.077,.018,.995),.002,Vector3(0,0,-28*s))
			shell.box(TRIM,Vector3(0,.198+j*.042,.577*s),Vector3(1.074,.021,.075),.002,Vector3(28*s,0,0))
	shell.box(TRIM,Vector3(0,1.023,0),Vector3(1.357,.073,1.264),.016)
	shell.pop()
	for p: Vector3 in [Vector3(4.21,3.67,1.22),Vector3(9.28,3.75,8.74)]:
		shell.cyl(METAL,p-Vector3.UP*.28,.09,1.29,20)
		shell.cyl(IRON,p+Vector3.UP*.265,.105,.072,24)
		shell.tube(METAL,p+Vector3.UP*.362,p+Vector3.UP*.46,.163,.035,24)
	for x: float in [7.27,7.42,7.51]:
		shell.cyl(METAL,Vector3(x,.575,-.188),.022,1.23,12)
	shell.box(SLATE,Vector3(7.80,1.52,-.216),Vector3(.31,.438,.163),.012)
	shell.cyl(IRON,Vector3(7.80,1.56,-.345),.122,.135,28,Vector3.BACK)
	shell.cyl(TILE,Vector3(7.80,1.56,-.415),.099,.013,28,Vector3.BACK)
	shell.cyl(GLASS,Vector3(7.80,1.56,-.453),.11,.082,28,Vector3.BACK)
	for j in 5:
		shell.box(IRON,Vector3(7.74+j*.029,1.56,-.426),Vector3(.019,.036,.006))
	shell.cyl(METAL,Vector3(7.8,2.96,-.21),.04,2.74,16)
	shell.tube(SLATE,Vector3(7.8,4.32,-.21),Vector3(7.85,4.425,-.30),.082,.062,20)

func _skirt(start: Vector3,width: float,angle: float) -> void:
	shell.push_at(start,Vector3(0,angle,0))
	shell.box(BASE,Vector3(width*.5,.164,.034),Vector3(width,.857,.069))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(100*width)
	var row := -.241
	for height: float in [.15,.184,.097,.131,.155,.111]:
		var x := 0.
		while x<width-.001:
			var next := x+rng.randf_range(.28,.79)
			if next>width-.25:
				next = width
			var mat: String = [BASE,"pbr_brick_repair@weathered",STUCCO,"pbr_brick_red@weathered"][rng.randi_range(0,3)]
			shell.box(mat,Vector3((x+next)*.5,row+height*.5,.076),Vector3(next-x-.012,height-.011,rng.randf_range(.045,.089)),.008)
			x = next
		row += height
	shell.box(BEAM,Vector3(width*.5,row+.011,.071),Vector3(width+.032,.041,.158),.004)
	shell.pop()

func _bath_finish() -> void:
	# Short return along the new wet wall. Keep this tile course inside
	# the bath and away from the hall's open doorway.
	shell.box(house.TEAL,Vector3(-.71,.66,-.348),Vector3(3.26,1.302,.075),.006)
	shell.box(house.BISQUE,Vector3(-.71,1.32,-.339),Vector3(3.27,.036,.103),.004)
	shell.box(BRASS,Vector3(0,1.994,-.225),Vector3(.74,.106,.042),.006)
	for i in 3:
		shell.cyl(IRON,Vector3((i-1)*.246,1.99,-.17),.043,.103,16,Vector3.BACK)
		shell.sphere(house.BISQUE,Vector3((i-1)*.246,1.99,-.104),Vector3.ONE*.061,2)
	house._item("soap_dispenser",house._at(.363,.91,-.207))
	house._item("kit_inst_socket_009",house._at(-.59,1.16,-.301))
	house._runner(Vector3(.08,.012,.836),1.16,.604,house.CLAY)

func _touches() -> void:
	house._runner(Vector3(2.64,.012,6.89),2.89,2.42,house.SAGE)
	house._runner(Vector3(2.45,.012,1.44),2.10,.642,house.CLAY)
	# Corkboard beside the hall phone. The last posted bus run has
	# been crossed out. Key hooks are empty apart from the house keys.
	shell.box(WOOD,Vector3(12.27,1.54,4.137),Vector3(1.05,.676,.034),.003)
	shell.box(BEAM,Vector3(12.27,1.54,4.161),Vector3(.976,.61,.018))
	for j in 4:
		var x := 11.932+j*.228
		var y := 1.62+.037*sin(5*j)
		shell.box(house.PAPER,Vector3(x,y,4.174),Vector3(.2,.264,.005),.001,Vector3(0,0,-3+j*2))
		shell.cyl(RED,Vector3(x,y+.099,4.184),.012,.016,12,Vector3.BACK)
		for k in 6:
			shell.box(WOOD,Vector3(x-.012,y+.04-.022*k,4.179),Vector3(.109+.024*sin(k+j),.006,.002))
		if j==3:
			shell.box(RED,Vector3(x,y,4.182),Vector3(.191,.012,.002),0.,Vector3(0,0,31))
		shell.tube(BRASS,Vector3(x,1.298,4.162),Vector3(x,1.284,4.212),.007)
		shell.tube(BRASS,Vector3(x,1.284,4.212),Vector3(x,1.303,4.22),.007)
	# A low drop shelf outside the bedroom, clear of the switch.
	_solid(Vector3(7.02,.913,3.317),Vector3(1.84,.054,.27))
	shell.box(WOOD,Vector3(7.02,.913,3.317),Vector3(1.84,.054,.27),.004)
	for x: float in [6.31,7.73]:
		shell.tube(IRON,Vector3(x,.676,3.176),Vector3(x,.891,3.41),.014)
	house._item("photo_frame",house._at(6.56,.941,3.31,8))
	house._item("portable_radio",house._at(7.41,.944,3.339,-6))
	house._book(Vector3(6.98,.943,3.339),-10,house.SAGE)
	shell.push_at(Vector3(14.44,0,2.26),Vector3(0,-90,0))
	house._drapes()
	shell.pop()
	shell.push_at(Vector3(8.39,0,1.11),Vector3(0,90,0))
	house._landscape(Vector3(0,1.66,0),1.02)
	shell.pop()
	house._item("papers_caught_against_obstacles",house._at(5.56,.012,5.74,-18))
	house._item("kit_inst_socket_009",house._at(13.12,.35,4.12))
	for at: Vector3 in [Vector3(2.73,1.86,8.23),Vector3(.89,1.82,2.6),Vector3(6.71,1.93,8.22),Vector3(13.69,1.61,2.35),Vector3(12.71,1.83,9.05)]:
		var bounce := OmniLight3D.new()
		bounce.position = at
		bounce.omni_range = 5.7
		bounce.light_energy = .54
		bounce.light_color = Color("fbe2ba")
		bounce.shadow_enabled = true
		bounce.light_cull_mask = 4
		bounce.shadow_caster_mask = 4
		bounce.distance_fade_enabled = true
		bounce.distance_fade_begin = 12.
		bounce.distance_fade_length = 8.
		bounce.add_to_group("mercy_daylight")
		add_child(bounce)

func build(plan: Dictionary) -> void:
	layout = plan
	body.name = "Cottage masonry"
	body.set_meta("surface","concrete")
	add_child(body)
	_slab()
	for part: Array in plan.parts:
		_wall(part)
	for wall: Array in plan.walls:
		for gap: Array in wall[5]:
			_opening(wall[0],wall[1],wall[4],gap)
	_roof()
	_interior()
	_porch()
	_services()
	_touches()
	_skirt(Vector3(-.11,0,9.33),4.36,0)
	_skirt(Vector3(8.17,0,10.13),6.56,0)
	_skirt(Vector3(14.735,0,10.13),10.24,90)
	_skirt(Vector3(-.135,0,-.13),9.46,-90)
	var view := shell.build_instance()
	for i in view.mesh.get_surface_count():
		var key: String = view.mesh.surface_get_name(i)
		var palette := preload("res://scripts/world/badlands/building_palette.gd")
		if key==STUCCO:
			view.set_surface_override_material(i,palette.material(palette.EARTH,"d1ab73","985536"))
		elif key in [SLATE,WHITE]:
			view.set_surface_override_material(i,palette.tinted(key,"80533e" if key==SLATE else "f6ecd2"))
	view.name = "Driver house"
	view.set_instance_shader_parameter("floor_y",global_position.y)
	add_child(view)
	add_kit(items,Transform3D.IDENTITY,global_position.y)
	finish()
	for node: VisualInstance3D in find_children("*","VisualInstance3D",true,false):
		node.layers |= 4
