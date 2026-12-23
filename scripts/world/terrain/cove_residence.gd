extends RefCounted
## Millwork and furnishings follow the actual cased openings in the house frame.
## Keep interior finishes on the near batches and separate from PEDS shell slots.
const KIT := "homestead"

static func lining(front,lo: float,hi: float,bottom: float,top: float) -> void:
	var lot = front.lot
	if not lot.materials.has("lining"):
		var paper: StandardMaterial3D = lot.fittings(KIT).finish("homestead_dogwood").duplicate()
		paper.uv1_triplanar = true
		paper.uv1_scale = Vector3.ONE*.92
		lot.materials["lining"] = paper
	var floor_y := 3. if bottom>=3. else 0.
	var ceiling := 5.89 if bottom>=3. else 2.82
	var cap := minf(ceiling,top)
	var x := (lo+hi)*.5
	lot.near = true
	if cap > maxf(bottom,floor_y+.77):
		var begin := maxf(bottom,floor_y+.77)
		front._part("lining",x,(begin+cap)*.5,-.184,hi-lo,cap-begin,.009)
	if bottom==floor_y:
		front._part("sage",x,floor_y+.408,-.19,hi-lo,.726,.025)
		var count := ceili((hi-lo)/.139)
		for i in range(1,count):
			front._part("aged",lo+(hi-lo)*i/count,floor_y+.444,-.202,.005,.602,.006)
		front._part("sage",x,floor_y+.744,-.201,hi-lo,.07,.049)
		front._part("oak",x,floor_y+.79,-.212,hi-lo,.027,.076)
		front._part("tar",x,floor_y+.073,-.206,hi-lo,.146,.041)
	if cap==ceiling and bottom<cap-.1:
		front._part("sage",x,cap-.053,-.202,hi-lo,.097,.047)
		front._part("cream",x,cap-.024,-.227,hi-lo,.036,.049)
	lot.near = false

static func window(front,x: float,sill: float,width: float,height: float) -> void:
	var lot = front.lot
	var frame: Transform3D = front.face
	var rear := frame.origin.z<0.
	# Keep the rear laundry and kitchen sash above the plumbing unobstructed.
	var pair := "parlor" if sill>3. or frame.origin.x<0. and x>0. else "cafe"
	if not lot.home:
		pair = "cafe" if frame.origin.x<0. else "parlor"
	var edge: float = lot.w if frame.origin.z!=0. else lot.d
	var clear := edge-absf(x)-width*.5
	var dress: bool = lot.opened and (lot.home or frame.origin.x<0. or frame.origin.z>0. and x<0.)
	if lot.title in ["Hollow Cabin","Ridge Cabin"]:
		pair = "parlor" if frame.origin.x<0. else "cafe"
		dress = frame.origin.x<0. or frame.origin.z>0. and x>0.
	if lot.home and sill>3. and frame.origin.x<0. and x>0.:
		dress = false # Bookcase in the study
	if dress and clear>.403 and not (rear and sill<3.) and height>=.98:
		var rod_height := minf(sill+height+.172,5.8 if sill>3. else 2.681)
		var drop := (rod_height-sill+.072)/1.608
		var across := (width+.226)/1.576
		var at := frame*Vector3(x,rod_height,-.343)
		var scale_by := Vector3(across,drop,1.)
		lot.fitting(KIT,pair,at,frame.basis.scaled_local(scale_by))
	if clear>.62 and height>=.93 and not (rear and not lot.home):
		var style := "storm" if lot.title in ["Ridge Cabin","Creek Cabin","Tenant House","Potter House","Hill Cottage"] else "shutter"
		for s: int in [-1,1]:
			if frame.origin.z>0. and absf(x+s*(width*.5+.296))<1.26:
				continue
			var at := frame*Vector3(x+s*(width*.5+.296),sill+height*.5,.078)
			lot.fitting(KIT,style,at,frame.basis.scaled_local(Vector3(1.,height/1.34,1.)))

static func entry(lot) -> void:
	for s: int in [-1,1]:
		var p := Vector3(.693*s,.03,lot.d+.166)
		var swing := -.748 if s>0 else -PI+.748
		lot.fitting(KIT,"door",p,Basis(Vector3.UP,swing))
	var light_at := Vector3(1.326,2.07,lot.d+.032)
	if not lot.home:
		light_at = Vector3(1.21,2.062,lot.d+1.514)
		lot.near = true
		cabin_porch(lot)
		lot.near = false
	lot.fitting(KIT,"porch_lamp",light_at)
	var light := SpotLight3D.new()
	light.position = light_at+Vector3(0,-.224,.275)
	light.rotation.x = -PI/2
	light.spot_angle = 74.
	light.spot_range = 3.23
	light.spot_attenuation = .724
	light.light_color = Color("ffcf87")
	light.light_energy = 1.57
	light.distance_fade_enabled = true
	light.distance_fade_begin = 32.
	light.distance_fade_length = 9.
	lot.add_child(light)

static func post(lot,x: float,y: float,z: float,left: bool,right: bool) -> void:
	for side: int in [-1,1]:
		if left and side<0 or right and side>0:
			var pivot := Vector3(x+side*.08,y,z)
			lot.fitting(KIT,"bracket",pivot,Basis(Vector3.UP,PI if side<0 else 0.))
	lot.box("cream",x,y-.107,z,.195,.19,.196)
	lot.box("sage",x,y-.202,z,.226,.038,.222)
	lot.box("oak",x,y-.232,z,.215,.022,.217)

static func porch(lot) -> void:
	var z: float = lot.d+1.817
	for x: float in [-4.67,-2.341]:
		basket(lot,x,2.441,z)
	basket(lot,4.674,5.049,z)
	for x: float in [-5.82,-3.52,-1.21]:
		post(lot,x,2.441,z,x>-5.82,true)
	for x: float in [1.4,3.63,5.82]:
		post(lot,x,2.754,z,x>1.4,x<5.82)
		post(lot,x,5.049,z,x>1.4,x<5.82)
	for x: float in [-2.91,-.79,.77,2.91]:
		post(lot,2.6-x,2.315,-lot.d-2.73,x<2.91,x>-.79)
	# Cover the structural deck with individual tongue-and-groove courses.
	for i in 13:
		lot.box("aged" if i%4 else "oak",0.,-.012,lot.d+.073+i*.146,11.94,.035,.142)
	lot.box("sage",0.,-.109,lot.d+1.924,11.99,.195,.062)
	lot.box("cream",3.64,2.846,lot.d+1.907,4.69,.189,.053)
	lot.box("sage",3.64,2.957,lot.d+1.928,4.73,.037,.066)

static func parlor(lot) -> void:
	# Turned lamp in the sheltered corner beside the sofa. Keep the leg
	# off the rug and run the cord back to the switched wall receptacle.
	var p := Vector3(-5.361,0.,.647)
	lot.fitting(KIT,"standard",p)
	lot.spill(p+Vector3(0,1.14,0),1.46,2.85)
	lot.fitting(KIT,"loose_pages",Vector3(-2.505,.44,2.315),Basis(Vector3.UP,.315))
	lot.fitting(KIT,"pegboard",Vector3(1.684,1.856,lot.d-.191),Basis(Vector3.UP,PI))
	lot.fitting(KIT,"sorrel",Vector3(-5.806,1.6,4.363),Basis(Vector3.UP,PI/2))
	lot.fitting(KIT,"fern",Vector3(-5.806,1.591,4.774),Basis(Vector3.UP,PI/2))
	lot.fitting(KIT,"place",Vector3(-2.131,.764,-1.755))
	lot.fitting(KIT,"stockpot",Vector3(-4.256,.938,-4.624))
	lot.fitting(KIT,"rail",Vector3(4.252,1.675,-2.974),Basis(Vector3.UP,PI))
	lot.box("sage",4.115,.067,-2.989,3.367,.134,.043)
	lot.box("sage",4.115,2.746,-2.997,3.367,.127,.055)
	lot.fitting(KIT,"sorrel",Vector3(5.807,1.874,-4.176),Basis(Vector3.UP,-PI/2))
	lot.fitting(KIT,"pots",Vector3(-.529,1.796,-4.668))
	lot.fitting(KIT,"plate_shelf",Vector3(-3.242,1.751,-.076),Basis(Vector3.UP,PI))
	lot.fitting(KIT,"loose_pages",Vector3(-2.659,3.809,4.719),Basis(Vector3.UP,PI-.1))
	lot.fitting(KIT,"sorrel",Vector3(-4.989,4.581,lot.d-.19),Basis(Vector3.UP,PI))
	lot.fitting(KIT,"fern",Vector3(-1.492,4.581,lot.d-.19),Basis(Vector3.UP,PI))
	lot.box("enamel",-5.762,.284,.557,.037,.121,.079)
	lot.conduit("rubber",[p+Vector3(-.16,.012,0),Vector3(-5.694,.012,.616),
			Vector3(-5.727,.057,.557),Vector3(-5.727,.258,.557),Vector3(-5.761,.258,.557)],.006)
	for floor_y: float in [0.,3.]:
		var length := 4. if floor_y==0. else 6.4
		var x := -3.83 if floor_y==0. else -2.56
		lot.box("sage",x,floor_y+.062,0.,length,.124,.196)
		lot.box("sage",x,floor_y+2.758,0.,length,.124,.188)
		lot.box("oak",x+length*.5,floor_y+1.417,0.,.049,2.834,.194)
	# A handrail return and the tread skirts cover the exposed end grain.
	var rake := Basis(Vector3.RIGHT,atan2(3.,5.4))
	lot.box("sage",3.791,1.406,0.,.054,.298,6.182,false,rake)
	for i in 17:
		var top := (i+.546)/6.
		lot.box("cream",3.85,top+.439,2.55-i*.3-.144,.043,.935,.045)
	lot.box("sage",3.82,.588,2.644,.113,1.166,.122)
	lot.box("oak",3.82,1.188,2.644,.169,.063,.171)
	lot.spill(Vector3(2.291,1.714,3.028),.63,4.51)

static func cabin(lot) -> void:
	# A low picture rail ties the plaster to the existing skirting. Follow
	# the rough openings around the room without covering the PEDS shell.
	for side: int in [-1,1]:
		lot.box("aged",side*(lot.w-.198),.765,0.,.035,.081,lot.d*2.-.399)
		lot.box("oak",side*(lot.w-.216),.815,0.,.047,.022,lot.d*2.-.399)
		lot.box("aged",side*(lot.w-.209),2.745,0.,.067,.104,lot.d*2.-.373)
		lot.box("aged",side*(lot.w*.5+.306),.765,lot.d-.203,lot.w-1.017,.081,.035)
		lot.box("aged",0.,2.745,side*(lot.d-.209),lot.w*2.-.373,.104,.067)
	lot.box("aged",0.,.765,-lot.d+.208,lot.w*2.-.4,.081,.035)
	var left := Basis(Vector3.UP,PI/2)
	var right := Basis(Vector3.UP,-PI/2)
	var front := Basis(Vector3.UP,PI)
	match lot.title:
		"Meadow Cabin":
			lot.fitting(KIT,"standard",Vector3(-lot.w+.603,0.,lot.d-.683))
			lot.spill(Vector3(-lot.w+.603,1.137,lot.d-.683),1.83,2.54)
			lot.fitting(KIT,"braid",Vector3(-lot.w+1.38,0.,.57),Basis.from_scale(Vector3(2.32,1.,2.28)))
			lot.fitting(KIT,"landscape",Vector3(-lot.w+.181,1.676,-1.042),left)
			lot.fitting(KIT,"fern",Vector3(-lot.w+.181,1.533,2.137),left)
			lot.fitting(KIT,"sorrel",Vector3(-lot.w+.181,1.626,2.541),left)
			lot.fitting(KIT,"place",Vector3(-2.394,.764,.278),left)
			lot.fitting(KIT,"loose_pages",Vector3(2.998,.809,2.121),front)
			lot.fitting(KIT,"plate_shelf",Vector3(lot.w-.181,1.734,.196),right)
		"Ridge Cabin":
			lot.fitting(KIT,"landscape",Vector3(-lot.w+.181,1.674,-1.016),left)
			lot.fitting(KIT,"plate_shelf",Vector3(-lot.w+.181,1.762,2.081),left)
			lot.fitting(KIT,"place",Vector3(-1.707,.764,1.071))
		"Orchard Cottage":
			lot.fitting(KIT,"sorrel",Vector3(lot.w-.181,1.583,.465),right)
			lot.fitting(KIT,"fern",Vector3(lot.w-.181,1.539,-.139),right)
			lot.fitting(KIT,"pegboard",Vector3(-lot.w+.181,1.774,2.382),left)
			lot.fitting(KIT,"pots",Vector3(-2.209,.809,2.669),front)
		"Hollow Cabin":
			lot.fitting(KIT,"pegboard",Vector3(lot.w-.181,1.819,.084),right)
			lot.fitting(KIT,"plate_shelf",Vector3(-lot.w+.181,1.621,-1.11),left)
			lot.fitting(KIT,"loose_pages",Vector3(-2.516,.764,.317),left)
		"Potter House":
			lot.fitting(KIT,"pots",Vector3(-3.254,.764,1.805))
			lot.fitting(KIT,"plate_shelf",Vector3(3.241,1.708,-.624))
			lot.fitting(KIT,"fern",Vector3(-lot.w+.181,1.57,2.212),left)
			lot.fitting(KIT,"sorrel",Vector3(-lot.w+.181,1.67,2.623),left)

static func cabin_porch(lot) -> void:
	var z: float = lot.d+1.44
	if lot.title in ["Meadow Cabin","Orchard Cottage","Potter House"]:
		basket(lot,-lot.w*.578,2.295,z)
		lot.prop("+nursery_pot_stack",-lot.w+.987,-.005,lot.d+.601,.269,false)
	for side: int in [-1,1]:
		post(lot,side*1.21,2.295,z,side<0,side>0)
		post(lot,side*(lot.w-.59),2.295,z,side>0,side<0)

static func closed(lot) -> bool:
	return lot.title in ["Orchard House","Tenant House","Mill House","Boarding House","Parsonage",
			"Tenant Cottage","Riverside House","Hill Cottage","Creek Cabin"]

static func gable(lot,h: float,pitch: float,across: bool,paint: String) -> void:
	var cabin = preload("res://scripts/world/terrain/cove_cabin.gd").new(lot)
	cabin._gable_cladding(h,pitch,across,"cream" if paint=="umber" else paint)
	cabin._submit()

static func veranda(lot) -> void:
	var z: float = lot.d+1.44
	for side: int in [-1,1]:
		post(lot,side*1.21,2.363,z,side<0,side>0)
		post(lot,side*(lot.w-.59),2.363,z,side>0,side<0)
	if lot.title in ["Orchard House","Parsonage","Hill Cottage"]:
		basket(lot,lot.w*.538,2.363,z)
		lot.prop("bench",-lot.w*.556,-.005,lot.d+.523)
	if lot.title in ["Tenant Cottage","Mill House","Boarding House","Creek Cabin"]:
		# A drip edge and slatted wind screen protect the sitting end.
		var x: float = (lot.w-.589)*(-1 if lot.title=="Creek Cabin" else 1)
		for j in 10:
			lot.box("sage",x,.967,lot.d+.128+.127*j,.061,1.938,.118)
		for y: float in [.106,1.884]:
			lot.box("cream",x,y,lot.d+.692,.092,.112,1.381)
		var screen: CollisionShape3D = lot.solid("wood",Vector3(x,.955,lot.d+.692),Vector3(.062,1.91,1.381))
		screen.set_meta("ar_scan_material", "wood")

static func basket(lot,x: float,top: float,z: float) -> void:
	var p := Vector3(x,top-.981,z)
	lot.tube("oxide",p,p+Vector3.UP*.233,.123,.223,24)
	lot.tube("earth",p+Vector3.UP*.223,p+Vector3.UP*.244,.214,.212,24)
	lot.tube("iron",p+Vector3.UP*.182,p+Vector3.UP*.204,.218,.218,24)
	for j in 3:
		var wire := Vector3(.204*sin(TAU*j/3.),.192,.204*cos(TAU*j/3.))
		lot.tube("iron",p+wire,p+Vector3.UP*.979,.004)
	lot.planting("fern2",x,p.y+.247,z,x,.81)

static func services(lot,h: float,pitch: float,across: bool) -> void:
	if lot.title in ["Hunting Shack","Forestry Shack","Pump House","Smokehouse","Henhouse"]:
		# Steel bolt and retaining straps at the sealed leaf. A sheathed
		# transom remains above rather than glazing an inaccessible room.
		var z: float = lot.d+.042
		lot.box("aged",0.,2.625,z,1.834,.164,.127)
		for x: float in [-.807,.807]:
			for y: float in [.66,1.527,2.21]:
				lot.box("iron",x*.776,y,z+.068,.372,.069,.034)
				lot.tube("iron",Vector3(x,y-.066,z+.077),Vector3(x,y+.066,z+.077),.035)
		for i in range(1,9):
			lot.box("aged",-.742+i*.148,1.205,z+.028,.119,2.401,.016)
		if lot.title=="Henhouse":
			lot.box("aged",0.,2.674,lot.d+.492,2.46,.112,1.024,false,Basis(Vector3.RIGHT,.218))
			for x: float in [-1.063,1.063]:
				lot.beam("oak",Vector3(x,1.861,lot.d),Vector3(x,2.561,lot.d+.811),.096,.111)
		return
	# Tucked leadwork follows the slope. Each chimney has its own flue
	# pot and a held-off cap, with the projecting counterflashing above it.
	var rise := h+(.86 if across else .58)*pitch
	var x: float = -lot.w+.58
	var z: float = -lot.d+.86
	var ramp := Basis(Vector3.RIGHT,-atan(pitch)) if across else Basis(Vector3.BACK,atan(pitch))
	lot.box("zinc",x,rise+.16,z,1.247,.035,1.18,false,ramp)
	lot.box("iron",x,rise+.33,z,.892,.657,.809)
	lot.box("zinc",x,rise+.652,z,.928,.049,.864)
	lot.box("brick",x,rise+1.541,z,.534,.337,.469)
	lot.box("iron",x,rise+1.718,z,.492,.031,.444)
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			lot.box("iron",x+s*.231,rise+1.807,z+t*.206,.024,.207,.025)
		lot.box("slate",x+s*.175,rise+1.912,z,.37,.038,.655,false,Basis(Vector3.BACK,-s*.216))
	if lot.home:
		var at := Vector3(-3.291,0.,-lot.d-.561)
		at.y = lot.land(at.x,at.z)
		lot.prop("barrel",at.x,at.y,at.z)
		var y := h-.44*pitch-.072
		lot.conduit("zinc",[Vector3(at.x,y,at.z+.031),Vector3(at.x,y-.297,at.z+.431),
				Vector3(at.x,at.y+1.311,at.z+.431),Vector3(at.x,at.y+.972,at.z)],.053)
		for j in 3:
			lot.box("iron",at.x,1.147+j*1.727,at.z+.452,.18,.038,.154)
		lot.prop("+watering_can",-2.631,lot.land(-2.631,at.z),at.z,.183,false)
		lot.box("sage",4.229,1.121,-lot.d-2.831,2.168,.131,.129)
		lot.box("sage",4.229,2.316,-lot.d-2.831,2.168,.177,.139)
		lot.fitting(KIT,"porch_lamp",Vector3(-.086,2.108,-lot.d-.033),Basis(Vector3.UP,PI))
		lot.spill(Vector3(.007,1.79,-lot.d-.48),.77,2.51)

static func remains(lot,charred: bool) -> void:
	# A torn, racked section on the rear footing. Mortise-cut posts and
	# diagonal braces carry the remnants of the siding. Keep the open end
	# and ramble between the hearth and the foreground foundation clear.
	var board := "tar" if charred else "aged"
	var wall: float = -lot.d
	var x: float = lot.w-1.568
	var height := 1.435 if charred else 2.317
	lot.box(board,x,.246,wall,3.073,.144,.184)
	for j in 6:
		var at: float = x+(j-2.5)*.561
		var h := height-(j*.149 if charred else j*.013)
		lot.box(board,at,.28+h*.5,wall,.097,h,.124)
		lot.box("iron",at,.316,wall+.073,.072,.133,.023)
		lot.tube("iron",Vector3(at,.339,wall+.079),Vector3(at,.339,wall+.101),.018)
	lot.beam(board,Vector3(x-1.442,height+.27,wall),Vector3(x+1.439,height+(.19 if not charred else -.478),wall),.123,.153)
	lot.beam(board,Vector3(x-1.361,.323,wall+.117),Vector3(x+.263,height-.257,wall+.117),.089,.067)
	var count := 7 if charred else 13
	for j in count:
		var span := 2.922-j*(.252 if charred else .078)+.109*sin(j*1.72)
		if j==4 or j==5 and charred:
			continue
		lot.box(board if charred else "lap_aged",x-1.479+span*.5,.379+j*.166,wall-.081,span,.166,.034,false,Basis(Vector3.RIGHT,.088))
	var flue := Vector3(-lot.w+1,0,wall+1)
	for side: int in [-1,1]:
		for i in 8:
			var height_y := .519+i*.099
			lot.box("brick",flue.x+side*.486,height_y,flue.z+.551,.191,.096,.236)
	lot.box("basalt",flue.x,.203,flue.z+.82,1.668,.108,.576)
	# Loose brick and flaked chimney courses on the uphill side.
	var rng := RandomNumberGenerator.new()
	rng.seed = lot.title.hash()+741
	for j in 21:
		var px := flue.x+rng.randf_range(.7,1.945)
		var pz := flue.z+rng.randf_range(-.547,1.397)
		var slope := Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis(Vector3.RIGHT,rng.randf_range(-.418,.38))
		lot.box("brick" if j%3 else "umber",px,lot.land(px,pz)+.044,pz,.207,.092,.119,false,slope)
