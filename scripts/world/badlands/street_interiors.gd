extends RefCounted
## Dress the measured supports in their own coordinate system. Rigid floor
## obstacles belong in fitout.py, never in this render pass.
const Diner := preload("res://scripts/world/badlands/diner.gd")
const Domestic := preload("res://scripts/world/badlands/domestic.gd")
const Duty := preload("res://scripts/world/badlands/duty.gd")
const Facility := preload("res://scripts/world/badlands/facility.gd")
const STEEL := "pbr_stainless_brushed@aged"
const WHITE := "pbr_tile_cream@aged"
const TILE := "pbr_tile_teal@dirty"

const Fittings := preload("res://scripts/world/badlands/river_fittings.gd")
var fittings: Fittings
var m: MeshKit
var house := Domestic.new()
var shift := Duty.new()
var clinic := Facility.new()

func dress(block) -> void:
	var plan: Dictionary = block.layout
	var serial := int(plan.serial)
	m = block.m
	fittings = Fittings.new(block)
	house.m = m
	house.host = block
	house.kit = block.kit
	house.story = serial % 4
	house.ceiling = block.roof_height-.05 if plan.use=="adobe" else block.h-.054
	house.accent = [Domestic.SAGE,Domestic.CLAY,Domestic.CANVAS,"pbr_fabric_blue@weathered"][house.story]
	shift.m = m
	shift.host = block
	shift.kit = block.kit
	clinic.m = m
	clinic.host = block
	clinic.items = block.kit
	clinic.h = block.h-.027
	clinic.site = int(plan.site)
	clinic.index = serial
	clinic.live = clinic.site==0
	clinic.kit_options = Domestic.LOOSE
	if block.home:
		_bath(block,plan.rooms[2])
		_living(block)
	elif plan.use=="cafe":
		_lunch_service(block)
	elif block.family=="hall":
		for s: float in [-1.,1.]:
			for t: float in [-1.,1.]:
				var lamp := Vector3(s*5.72,block.h-.195,t*block.b*.51)
				m.box("light_office" if clinic.live else WHITE,lamp,Vector3(1.21,.041,.286),.009)
				if clinic.live:
					_practical(block,lamp,.96,5.1,"ebf3ff")
	for mount: Array in plan.mounts:
		_mount(block,mount)
	for item: Array in plan.surfaces:
		var base: Array = plan.furniture[int(item[0])]
		m.push_at(Vector3(base[1],0,base[2]),Vector3(0,base[3],0))
		shift._loose(item[1],Vector3(item[2],item[3],item[4]),item[5])
		m.pop()
	var counts := {}
	var movable := {}
	for socket: Dictionary in plan.get("searches",[]):
		var k: int = int(socket.index)
		var kind: String = plan.furniture[k][0]
		if socket.role!="surface" and not KitLib.has(kind) and PropModels.opens(kind):
			movable[k] = true
	for i in plan.furniture.size():
		var row: Array = plan.furniture[i]
		var key := String(row[0])
		var n := int(counts.get(key,0))
		counts[key] = n+1
		var variant := serial+n
		m.push_at(Vector3(row[1],0,row[2]),Vector3(0,row[3],0))
		if movable.has(i):
			# Only the moving front needs its own instance. Reuse the prop's
			# normal collision and the same opened mesh as authored containers.
			var at := m.xform.origin+Vector3.UP*float(plan.floor_offsets.get(key,0))
			var piece := Props.place(block,key,at,row[3])
			piece.name = "Movable_%d"%i
			PbrRemat.apply(piece,"weathered")
			DistanceFade.settle(piece.get_child(0),95.,5.)
		elif plan.use=="cafe" and key=="dining_chair" and row[1]<0:
			# Only the three counter seats. Preserve the cashier's chair.
			Diner.stool(block,house)
		elif plan.use=="cafe" and key=="bench":
			Diner.banquette(block,house,variant)
		elif key!="trunk" and not fittings.install(key,n):
			block.fitting(key,m.xform)
		match key:
			"trunk":
				shift._trunk(variant)
				block.solid(Vector3(0,.198,0),Vector3(.949,.396,.556))
			"bed_single","bed_double":
				if plan.use in ["dorm","cells"]:
					shift._blanket(variant)
				else:
					house._bed(key=="bed_double")
			"nightstand":
				if plan.use=="dorm" or (block.home and row[2]<0. and serial%3==1):
					shift._lamp(Vector3(-.034,.565,-.054),true)
					shift._loose("photo_frame",Vector3(.127,.565,.117),-7.)
				elif plan.use!="cells":
					house._reading_light(false,block.home and row[2]>0. and serial%4!=0)
			"coffee_table":
				# Only the settings without a loose radio or photo have room.
				if block.home and serial%6==3:
					fittings.open_book()
				elif serial%3==0:
					house._book(Vector3(-.18,.426,0),14,house.accent)
			"dining_table":
				if block.home:
					house._drop_lamp(Vector3(0,house.ceiling,0),.648+house.ceiling-block.h)
					if serial%2:
						_practical(block,Vector3(0,block.h-.77,0),.91,4.3,"ffdbab")
					shift._loose("chipped_ceramic_mug",Vector3(.633,.765,-.133),37)
				else:
					if plan.use=="cafe":
						house._drop_lamp(Vector3(0,block.roof_height-.05,0),block.roof_height-2.48)
						_practical(block,Vector3(0,2.38,0),.86,4.6,"ffe0ba")
					elif variant%4!=1:
						clinic._table(n,false)
			"store_shelf":
				_aisle_light(block)
			"stove":
				if block.home:
					house._range(serial%5==1)
			"washer":
				if block.home:
					# Reserve a lit camp lantern for the few occupied houses.
					# Other appliances still get the trap, valves and shelf.
					house._wash(true,serial%5==2)
			"kitchen_counter":
				if block.home:
					house._counter(true)
					_upper_joinery()
					if serial%4!=2:
						m.box("light_warm",Vector3(-.27,1.354,-.077),Vector3(1.38,.013,.061))
						_practical(block,Vector3(-.27,1.36,.012),.64,2.39,"ffdfaf")
			"bathroom_sink":
				if block.home:
					# Recessed kick and two stile-and-rail doors below the basin.
					m.box(shift.DARK,Vector3(0,.072,-.046),Vector3(.48,.145,.36),.002)
					m.box(house.ENAMEL,Vector3(0,.42,-.026),Vector3(.554,.62,.465),.006)
					for side: float in [-1.,1.]:
						m.box(house.ENAMEL,Vector3(side*.136,.424,.22),Vector3(.265,.596,.029),.003)
						m.box(WHITE,Vector3(side*.136,.424,.237),Vector3(.198,.513,.009),.002)
						m.cyl(STEEL,Vector3(side*.038,.61,.254),.017,.042,12,Vector3.BACK)
			"bathtub":
				house._tub(true)
			"office_desk":
				shift._desk(variant,plan.use in ["comms","signals","police"])
			"desk":
				house._study()
			"conference_table":
				shift._brief()
			"industrial_workbench":
				shift._tools(variant)
				if n==0:
					_practical(block,Vector3(0,1.813,.04),1.24,3.14,"ffedc8")
			"hospital_bed":
				clinic._bed(n)
			"lab_bench":
				m.push_at(Vector3.DOWN*.02)
				clinic._analysis(variant)
				m.pop()
			"reception_desk":
				m.box(shift.DARK,Vector3(-.83,1.068,.447),Vector3(.36,.037,.184),.004)
				m.box(STEEL,Vector3(-.83,1.178,.49),Vector3(.346,.236,.032),.006)
				house._drop_lamp(Vector3(0,block.h-.024,0),.79)
				_practical(block,Vector3(0,block.h-1.,0),.91,4.33,"f5dfbe")
			"checkout":
				shift._form(Vector3(-.44,.851,.069),-7,shift.ALERT)
			"camp_table":
				if not plan.searches.any(func(s):return s.index==i and s.role=="surface"):
					shift._form(Vector3(-.22,.702,0),9,shift.ENAMEL)
		m.pop()

	fittings.finish()

# A two-tube shop light hung forward of the shelf. The steel hangers
# terminate at the ceiling, clear of both the stock and the window frame.
func _aisle_light(block) -> void:
	var at := Vector3(0,2.579,.913)
	var height: float = block.roof_height-.05
	for side: float in [-1.,1.]:
		var end := at+Vector3.RIGHT*.768*side
		m.tube(STEEL,end,Vector3(end.x,height,end.z),.006)
		m.box(house.IRON,end+Vector3.UP*.039,Vector3(.053,.037,.124),.004)
	m.box(house.IRON,at,Vector3(1.912,.053,.192),.012)
	m.box(house.ENAMEL,at-Vector3.UP*.034,Vector3(1.943,.017,.257),.006)
	for side: float in [-1.,1.]:
		var tube := at+Vector3(0,-.077,side*.065)
		m.cyl("light_office",tube,.022,1.783,20,Vector3.RIGHT)
		for end: float in [-1.,1.]:
			m.cyl(STEEL,tube+Vector3.RIGHT*.891*end,.025,.033,16,Vector3.RIGHT)
			m.box(house.BISQUE,tube+Vector3(.923*end,.01,0),Vector3(.035,.078,.059),.005)
	_practical(block,at,.8,3.6,"fff2d1")

func _upper_joinery() -> void:
	# The native moving doors and the search volume are below the sink.
	# Rabbeted stiles, returns and pulls dress only the four fixed uppers.
	var frame := house.OAK if house.story in [0,3] else house.ENAMEL
	for i in 4:
		var x := -.9+.6*i
		var side := 1. if i%2==0 else -1.
		for s: float in [-1.,1.]:
			m.box(frame,Vector3(x+s*.258,1.772,.016),Vector3(.055,.632,.029),.003)
			m.box(frame,Vector3(x,1.772+s*.289,.016),Vector3(.461,.054,.029),.003)
		var pivot := x+side*.197
		var metal := house.BRASS if house.story==1 else STEEL
		house._path(metal,[Vector3(pivot,1.506,.009),Vector3(pivot,1.506,.047),
			Vector3(pivot,1.518,.059),Vector3(pivot,1.631,.059),
			Vector3(pivot,1.643,.047),Vector3(pivot,1.643,.008)],.009)
		for y in [1.506,1.643]:
			m.cyl(metal,Vector3(pivot,y,.012),.019,.021,14,Vector3.BACK)
	m.box(shift.DARK,Vector3(-.27,1.382,-.077),Vector3(1.51,.044,.083),.005)

func _practical(block, p: Vector3, energy: float, radius: float, tint: String) -> void:
	block.light(p-Vector3.UP*.184,energy,radius,tint)
	var lamp := block.get_child(-1) as OmniLight3D
	lamp.shadow_enabled = false
	lamp.distance_fade_begin = 16.

func _bath(block, room: Array) -> void:
	var left := float(room[2])+.08
	var right := float(room[4])-.16
	var back := float(room[3])+.16
	var front := float(room[5])-.08
	var middle := (left+right)*.5
	var depth := front-back
	# The shower valve and the folded towel share the tiled wet wall.
	m.box(WHITE,Vector3(middle,.0025,back+depth*.5),Vector3(right-left,.005,depth))
	# Tile terminates below the side light. A brass lip protects the cut
	# edge. Keep all runs clear of the arch and the vanity waste.
	m.box(TILE,Vector3(middle,.574,back+.012),Vector3(right-left,1.148,.023))
	m.box(STEEL,Vector3(middle,1.15,back+.021),Vector3(right-left,.029,.032),.004)
	m.box(TILE,Vector3(right-.013,.49,back+depth*.5),Vector3(.024,.98,depth))
	m.box(STEEL,Vector3(right-.017,.99,back+depth*.5),Vector3(.03,.028,depth),.004)
	house._drop_lamp(Vector3(middle,block.h-.024,back+depth*.5),.142)
	house._runner(Vector3(right-1.71,.011,front-.952),1.22,.64,house.accent)
	_roll(right,back)

func _mirror(block) -> void:
	m.box(TILE,Vector3(0,.611,.009),Vector3(1.021,1.22,.018))
	m.box(STEEL,Vector3(0,1.557,.03),Vector3(.75,.895,.057),.014)
	m.box("pbr_steel_chrome",Vector3(0,1.557,.06),Vector3(.708,.853,.009),.004)
	for s: float in [-1.,1.]:
		m.cyl(STEEL,Vector3(s*.32,1.969,.067),.012,.009,12,Vector3.BACK)
	m.box(house.ENAMEL,Vector3(0,2.097,.084),Vector3(.764,.097,.165),.012)
	m.box("light_warm",Vector3(0,2.047,.092),Vector3(.698,.032,.138),.009)
	_practical(block,Vector3(0,2.035,.236),.78,3.73,"ffeac7")

func _roll(right: float,back: float) -> void:
	# Replaceable paper roll on a bent spindle alongside the cistern.
	var roll := Vector3(right-.042,.73,back+.836)
	for s: float in [-1.,1.]:
		var end := roll+Vector3.BACK*s*.086
		m.cyl(STEEL,end,.029,.034,16,Vector3.RIGHT)
		m.tube(STEEL,end,end-Vector3.RIGHT*.097,.009)
	roll.x -= .097
	m.cyl(STEEL,roll,.014,.194,14,Vector3.BACK)
	m.cyl(house.PAPER,roll,.061,.131,24,Vector3.BACK)
	m.box(house.PAPER,roll+Vector3(-.06,-.053,0),Vector3(.003,.104,.127))


func _mount(block, mount: Array) -> void:
	m.push_at(Vector3(mount[1],0,mount[3]),Vector3(0,mount[4],0))
	var p := Vector3.UP*float(mount[2])
	match mount[0]:
		"mirror": _mirror(block)
		"towel": house._towel_bar(p)
		"print": house._landscape(p,1.24)
		"brief": block.fitting("whiteboard",m.xform.translated_local(Vector3.BACK*.014),false)
		"roster":
			m.push_at(p)
			m.box(shift.DARK,Vector3(0,0,.018),Vector3(1.18,.68,.036),.009)
			m.box(shift.ENAMEL,Vector3(0,0,.037),Vector3(1.122,.622,.012),.004)
			var label: String = {"dorm":"NIGHT WATCH", "ward":"PATIENT TRANSFERS",
				"comms":"FREQUENCIES","lab":"SAMPLE LOG","clinic":"INTAKE",
				"dental":"APPOINTMENTS","records":"OUTGOING","cells":"ROLL CALL"}.get(block.tenant,"DUTY ROSTER")
			shift._print(Vector3(0,.209,.046),label,.084)
			for j in 4:
				var anchor := Vector3(-.387+.259*j,-.055,.047)
				m.push_at(anchor,Vector3(0,0,(block.serial+j)%7-3))
				m.box(shift.PAPER,Vector3.ZERO,Vector3(.219,.34,.006))
				m.box(shift.ALERT if j==2 else shift.BLUE,Vector3(0,.116,.004),Vector3(.169,.029,.003))
				for k in 6:
					m.box(shift.INK,Vector3(-.01,.06-k*.033,.004),Vector3(.143-.01*((k+j)%4),.006,.002))
				m.cyl(STEEL,Vector3(0,.152,.007),.008,.009,10,Vector3.BACK)
				m.pop()
			m.pop()
	m.pop()


func _living(block) -> void:
	# Two short drops leave the bed, lamps and opening hardware clear.
	# The rail screws into the solid strip above the rear bedroom light.
	var width: float = block.a*.31
	var centre := Vector3(-block.a*.54,2.398,-block.b+.168)
	m.push_at(centre)
	m.cyl(house.BROWN,Vector3(0,0,.109),.016,width+.433,16,Vector3.RIGHT)
	for s: float in [-1.,1.]:
		var x := s*(width*.5+.135)
		m.tube(STEEL,Vector3(x,0,0),Vector3(x,0,.114),.013)
		m.sphere(house.BRASS,Vector3(x+s*.08,0,.109),Vector3.ONE*.031)
		m.push_at(Vector3(s*(width*.5-.029),-.026,.1))
		for i in 4:
			m.cyl(house.BRASS,Vector3(i*.098-.147,.019,.009),.029,.008,12,Vector3.RIGHT)
		house._cloth(.346,1.073,4,house.accent)
		m.pop()
	m.pop()
	# Occupants could pull the washroom curtain across a recessed track.
	# Gathered fabric parks to the left of the existing clear opening.
	var divider: float = block.layout.walls[4][1]
	var arch: float = block.layout.walls[4][6][1][0]
	m.push_at(Vector3(arch,2.202,divider+.171))
	m.box(STEEL,Vector3.ZERO,Vector3(1.74,.035,.046),.004)
	for s: float in [-1.,1.]:
		m.cyl(STEEL,Vector3(s*.774,0,-.052),.013,.116,12,Vector3.BACK)
	m.push_at(Vector3(-.726,-.022,0))
	house._cloth(.191,2.12,4,house.CANVAS)
	m.pop()
	m.pop()
	# Enamel porch switches with a conduit to the kitchen junction.
	shift._loose("kit_inst_switch_009",Vector3(-.631,1.08,divider+.082))
	shift._loose("kit_inst_switch_009",Vector3(.382,1.08,divider+.082))
	house._drop_lamp(Vector3(-block.a*.45,block.h-.03,-block.b*.55),.308)
	# The fittings share the finished wall face, including reversed plans.
	if block.tenant=="bungalow":
		house._clock(0.,divider+.08)
	for wall: Array in block.layout.walls.slice(2,4):
		var s := signf(wall[1])
		var opening: Array = wall[6][1]
		m.push_at(Vector3(wall[1]-.161*s,0,opening[0]),Vector3(0,-s*90.,0))
		var span := float(opening[1])+.28
		m.cyl(house.BROWN,Vector3(0,2.438,.105),.022,span,12,Vector3.RIGHT)
		for side: float in [-1.,1.]:
			var end := (span*.5-.081)*side
			m.tube(house.BRASS,Vector3(end,2.438,0),Vector3(end,2.438,.109),.016)
			m.push_at(Vector3(end-.079*side,2.45,.11))
			house._cloth(.283,1.395 if block.tenant!="adobe" else 1.136,5,house.accent)
			m.pop()
		m.pop()

func _lunch_service(block) -> void:
	var a: float = block.a
	var b: float = block.b
	var h: float = block.h
	Diner.pass_shelf(block,house,fittings)
	_practical(block,Vector3(2.43-a,2.093,-1.14),.68,2.87,"ffe5c1")
	Diner.prep(block,house)
	Diner.receiving(block,house)
	_practical(block,Vector3(2.68-a,1.302,.47-b),.21,2.41,"ffdfa7")
	_practical(block,Vector3(1.064-a,1.961,-3.151),.54,2.86,"ffe2bb")
	# The short-order menu and rails belong to the partition above the pass.
	# Both sides stay clear of the kitchen route and the actual till search.
	var pos := Vector3(2.43-a,2.805,-1.428)
	m.box(house.OAK,pos+Vector3.BACK*.028,Vector3(3.137,.837,.054),.006)
	m.box(shift.DARK,pos+Vector3.BACK*.057,Vector3(3.059,.75,.019),.003)
	for i in 3:
		var p := pos+Vector3(i-1,0,.073)
		shift._print(p+Vector3.UP*.202,["BREAKFAST","HOT PLATES","BAKERY"][i],.088)
		shift._print(p-Vector3.UP*.008,["EGGS   3.50","CHILI   4.95","APPLE   2.25"][i],.059)
		shift._print(p-Vector3.UP*.151,["GRITS   2.00","MELT   5.50","PECAN   2.50"][i],.059)
		m.cyl(house.BRASS,p+Vector3(0,.326,0),.013,.016,10,Vector3.BACK)
	house._clock(1.542,-1.429)
	# An enamel mug rail above the cashier's return. Mount cups on the
	# back edge and leave the shelf face and the inventory trigger free.
	for j in 2:
		var at := Vector3(3.48,1.703+j*.457,-1.282)
		m.box(house.OAK,at,Vector3(2.26,.047,.304),.006)
		for s: float in [-1.,1.]:
			m.tube(STEEL,at+Vector3(.884*s,-.233,-.151),at+Vector3(.884*s,-.011,.123),.013)
		for k in 5+j*2:
			var cup := at+Vector3(-.875+k*.273,.024,.023)
			house._turned(house.BISQUE,cup,[Vector2(.047,0),Vector2(.064,.106),Vector2(.056,.106),Vector2(.042,.01)])
			m.cyl(house.TEAL,cup+Vector3.UP*.062,.059,.016,12)
	# Splashback, mirror and paper dispenser in the staff WC.
	m.push_at(Vector3(a-1.17,0,-1.591),Vector3(0,180,0))
	m.box(TILE,Vector3(0,.854,.016),Vector3(1.96,1.703,.03))
	m.box(STEEL,Vector3(0,1.983,.055),Vector3(.864,.758,.065),.009)
	m.box("pbr_glass_frosted@aged",Vector3(0,1.983,.091),Vector3(.817,.698,.013))
	shift._loose("paper_towel_dispenser",Vector3(.717,1.342,.032))
	m.pop()
	house._drop_lamp(Vector3(a-1.16,h-.05,-b+1.7),.571)
	_practical(block,Vector3(a-1.16,h-.773,-b+1.7),.84,3.25,"e2edff")

