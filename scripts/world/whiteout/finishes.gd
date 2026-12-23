extends RefCounted
## Department finishes are keyed to the use of each room. Keep the material
## count low and attach one near mesh to the same visibility group as the props.
const WinterFinish := preload("res://scripts/world/whiteout/winter_finish.gd")
const Program := preload("res://scripts/world/whiteout/program.gd")
const Fixtures := preload("res://scripts/world/whiteout/room_fixtures.gd")
const Furniture := preload("res://scripts/world/whiteout/furniture.gd")
const Shift := preload("res://scripts/world/whiteout/shift_props.gd")
const WET := ["wash","laundry","kitchen","clinic","ward","theatre","dispensary","triage","lab","cold","isolation","decon"]
const PLANT := ["thermal","power","cooling","water","waste","fabrication","freight","truck","tool","store"]
const SOFT := ["bedroom","twin","suite","executive","conference","lounge","refuge","office","reception"]
const NOTICES := {
	"A":"TRANSFER REVIEW   /   FINANCE", "B":"RADIO LOG   /   NORTH ARRAY",
	"C":"CUSTODY   /   SIGN SAMPLES OUT", "D":"NIGHT SHIFT   /   RETURN LINE",
	"E":"MUSTER   /   CLEAR THE WEST STAIR", "F":"LAST TRANSFER   /   G04",
	"G":"DEPARTURES   /   06.40    07.05", "H":"INTAKE   /   ICE WARNING",
	"B1":"ISOLATED SECTIONS   /   NIGHT SHIFT", "B2":"TRANSFER HOLD   /   NO ADMISSION",
	"B3":"COOLING   /   STANDBY ROTATION"}
const BayStock := preload("res://scripts/world/whiteout/bay_stock.gd")
var stock: BayStock
var m := MeshKit.new()
const Outfit := preload("res://scripts/world/whiteout/outfit.gd")
const Aftermath := preload("res://scripts/world/whiteout/aftermath.gd")
const RoomServices := preload("res://scripts/world/whiteout/room_services.gd")
var aftermath: Aftermath
var outfit: Outfit
var details := MeshKit.new()
var host: Node3D
var sector: String
var random := RandomNumberGenerator.new()
var shadows := []
var density := []
static var plane: PlaneMesh

func finish(block: Node3D, group: Node3D, items: Dictionary) -> void:
	host = group
	sector = str(block.level) if block.level!="" else str(block.code).left(1)
	random.seed = hash(block.code)
	outfit = Outfit.new(m,group,block)
	stock = BayStock.new(outfit)
	if block.level=="":
		aftermath = Aftermath.new(m,outfit.ink,group)
		aftermath.items = items
	outfit.workstations(items)
	Shift.new().install(block,group,items,self)
	for deck in block.decks:
		for r in deck.rooms:
			var role := Program.purpose(block.code,r[0])
			if role=="riser" or r[0].contains("descent"):
				continue
			if block.level=="B3" and (r[0].begins_with("Compute") or r[0].begins_with("Core")):
				continue
			_room(deck,r,role)
	for kind in items:
		var bounds: AABB = Fixtures.entry(kind).mesh.get_aabb()
		for i in items[kind].size():
			var xf: Transform3D = items[kind][i]
			if kind in Furniture.JOBS:
				stock.task(kind,xf,i)
			if kind not in ["computer_workstation","sample_rack","research_case","wc_screen","shower_bay"] and kind not in Fixtures.Furniture.JOBS:
				_shadow(kind,bounds,xf)
			if kind=="locker":
				var missing := Furniture.stripped(kind,xf) if block.level=="" else -1
				for door in 3:
					if door==missing:
						continue
					var number: int = i*3+door
					var plate := Vector3((door-1)*.416,1.314,.249)
					outfit.ink.sheet(xf,plate,Vector2(.118,.105),14+floori(number/64.0)%2,number%64)
			if kind=="writing" and outfit.powered:
				_pool(xf*Vector3(-.139,.282,-.079),true,.93)
			if kind=="rinse_station" or (kind=="wash_sink" and block.code=="F06"):
				# The cabinet backs stop short of the wall. Return both mixer
				# ports to cast sleeves through the face of the wet chase.
				m.push(xf)
				for x: float in [-.512,-.102]:
					m.cyl(Fixtures.WET,Vector3(x,1.485,-.47),.031,.421,16,Vector3.BACK)
					m.cyl(Fixtures.RAIL,Vector3(x,1.485,-.368),.052,.061,8,Vector3.BACK)
				m.pop()
			if kind=="rinse_station":
				_task_strip(xf,Vector3(0,2.281,-.204),1.298)
			if kind=="wash_sink":
				if block.code!="F06":
					var rack := KitLib.instance("dish_rack",{"solid":false})
					rack.transform = xf.translated_local(Vector3(.686,.928,0))
					group.add_child(rack)
					_task_strip(xf,Vector3(0,1.47,-.265),1.91)
				else:
					var face := xf.translated_local(Vector3(0,1.804,-.31))
					m.push(face)
					Fixtures.intake_head(m)
					m.pop()
					_task_strip(xf,Vector3(0,2.208,-.273),2.2)
			if kind in ["laundry_pair","convector"]:
				var dryer: bool = kind=="laundry_pair"
				var p := Vector3(0,2.054 if dryer else 1.105,-.158 if dryer else -.074)
				var top := Vector3(p.x,3.89,p.z)
				m.push(xf)
				m.tube("metal_galv",p,top,.127,-1,16)
				for y in [p.y+.08,p.y+.35,3.02,3.62]:
					m.cyl("steel_dark",Vector3(p.x,y,p.z),.142,.061,18)
				if dryer:
					for x in [-.31,.31]:
						m.box("steel_dark",Vector3(x,2.16,.259),Vector3(.044,.23,.048))
				m.pop()
				if dryer:
					_task_strip(xf,Vector3(0,2.25,.284),.771)
			if kind=="folding_station":
				m.push(xf)
				for x in [-.71,.71]:
					m.box("steel_dark",Vector3(x,1.423,-.358),Vector3(.047,.927,.047))
					m.box("steel_dark",Vector3(x,1.867,-.109),Vector3(.047,.044,.531))
				m.pop()
				_task_strip(xf,Vector3(0,1.851,.16),1.68)
			if kind in ["meal_counter","tray_counter"]:
				_task_strip(xf,Vector3(0,1.382,-.061),1.64)
			if kind=="shower_bay":
				_task_strip(xf,Vector3(0,2.163,-.379),.79)
			if kind=="nightstand":
				_bedside(xf,i)
			if kind=="computer_workstation":
				_notes(xf,i)
			if kind=="dining_table":
				outfit.meal(xf,(i+hash(block.code))%4)
			if kind=="pressure_vessel":
				_pipe(xf,bounds,block)
			if kind in ["duplex_filter","heat_station"]:
				_connections(xf,kind=="duplex_filter",i)
			if kind=="server_rack":
				_rack(xf,bounds)
	if aftermath:
		aftermath.finish()
	if not m.is_empty():
		var item := m.build_instance(false)
		item.name = "Floor finish"
		item.visibility_range_end = 46.0
		# Use the same unbiased paper as the close props, so the backing
		# card never draws through the pictures and duty rosters.
		Shift.finish_mesh(item.mesh)
		outfit.ink.apply(item.mesh)
		WinterFinish.bind(item,item.mesh,block.code,false,true)
		group.add_child(item)
	if shadows.size():
		_occlusion()
	if not details.is_empty():
		var trim := details.build_instance(false)
		trim.name = "PersonalEffects"
		trim.visibility_range_end = 18
		Shift.finish_mesh(trim.mesh)
		group.add_child(trim)

func _pool(p: Vector3, warm: bool, energy: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = p
	lamp.light_color = Color("ffcd93") if warm else Color("d4e5ff")
	lamp.light_energy = energy
	lamp.omni_range = 1.47
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 7
	lamp.distance_fade_length = 4
	host.add_child(lamp)

func _task_strip(xf: Transform3D, p: Vector3, width: float) -> void:
	m.push(xf)
	m.box("steel_dark",p,Vector3(width,.066,.147),.009)
	m.box("light_cool" if outfit.powered else "metal_grey",p-Vector3.UP*.033,Vector3(width-.075,.022,.113),.006)
	if outfit.powered:
		_pool(xf*(p+Vector3(0,-.145,.207)),false,.78)
	m.pop()

# A paperback under a departure slip, a wind-up alarm and a
# rechargeable lamp. Keep other beds at different stages of packing.
func _bedside(xf: Transform3D, index: int) -> void:
	var top := xf.translated_local(Vector3.UP*.565)
	var has_lamp := index%5==2
	var packed := index%3==1 and not has_lamp
	var lit := has_lamp and outfit.powered
	var m := details
	m.push(top)
	if index%5==3:
		# Insulated flask with its screw cup off and a loose print.
		var flask := Vector3(-.116,0,-.078)
		m.cyl("pbr_metal_painted_green@aged",flask+Vector3.UP*.121,.047,.242,20)
		for y in [.012,.236]:
			m.cyl("pbr_stainless_brushed",flask+Vector3.UP*y,.049,.019,20)
		m.tube("pbr_stainless_brushed",flask+Vector3.UP*.245,flask+Vector3.UP*.263,.047,.032,20)
		m.cyl("pbr_plastic_black",flask+Vector3.UP*.274,.034,.023,16)
		var cup := Vector3(.05,.036,-.097)
		m.cyl("pbr_stainless_brushed",cup,.052,.072,20)
		m.cyl("pbr_steel_dark",cup+Vector3.UP*.037,.047,.003,20)
		m.push_at(Vector3(.087,.002,.083),Vector3(0,16,0))
		m.box("pbr_paper_offwhite",Vector3.ZERO,Vector3(.18,.004,.114))
		var face := m.xform*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3.ZERO)
		outfit.ink.photo(face,Vector3.BACK*.005,.166,index)
		m.pop()
		m.pop()
		return
	m.push_at(Vector3(.104,0,.046),Vector3(0,-11,0))
	m.box("leather",Vector3(0,.015,0),Vector3(.162,.03,.226),.005)
	m.box("paper",Vector3(.003,.016,0),Vector3(.16,.021,.218),.003)
	m.box("brass",Vector3(0,.031,-.055),Vector3(.114,.003,.024))
	for i in 3:
		m.box("fabric_tan",Vector3(0,.031,-.017+.012*i),Vector3(.114-.02*i,.003,.004))
	if not packed:
		m.push_at(Vector3(-.009,.031,.064),Vector3(0,16,0))
		m.box("paper",Vector3.ZERO,Vector3(.172,.004,.078))
		m.box("metal_blue",Vector3(0,.004,-.027),Vector3(.17,.003,.015))
		for j in 6:
			m.box("steel_dark",Vector3(.064,.004,-.013+j*.009),Vector3(.017,.004,.004))
		if has_lamp:
			var ticket := Label3D.new()
			ticket.text = "G04    /    06.40"
			ticket.font_size = 56
			ticket.pixel_size = .00029
			ticket.outline_size = 0
			ticket.modulate = Color("192c37")
			ticket.shaded = true
			ticket.transform = m.xform*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(-.013,.007,.01))
			ticket.visibility_range_end = 3.8
			host.add_child(ticket)
		m.pop()
	m.pop()
	if not packed:
		m.push_at(Vector3(-.123,0,.112),Vector3(0,12,0))
		for s in [-1,1]:
			m.box("rubber",Vector3(s*.053,.008,0),Vector3(.022,.016,.061),.004)
		m.box("metal_blue",Vector3(0,.08,0),Vector3(.163,.136,.075),.014)
		m.box("chrome",Vector3(0,.151,0),Vector3(.061,.013,.036),.004)
		var dial := Vector3(0,.081,.041)
		m.cyl("brass",dial,.065,.015,24,Vector3.BACK)
		m.cyl("paper",dial+Vector3.BACK*.009,.059,.007,24,Vector3.BACK)
		for i in 12:
			var tick := Vector3.UP.rotated(Vector3.BACK,i*PI/6)
			m.box("steel_dark",dial+tick*.05+Vector3.BACK*.014,Vector3(.004,.009,.003),0,Vector3(0,0,-30*i))
		var pin := dial+Vector3.BACK*.017
		m.tube("steel_dark",pin,pin+Vector3(.021,-.023,0),.003)
		m.tube("steel_dark",pin,pin+Vector3(-.042,.015,0),.002)
		m.cyl("medical_red",pin,.006,.009,10,Vector3.BACK)
		m.pop()
	if has_lamp:
		var base := Vector3(-.103,0,-.098)
		m.cyl("rubber",base+Vector3.UP*.008,.089,.016,20)
		m.tube("metal_blue",base+Vector3.UP*.016,base+Vector3.UP*.052,.092,.072,20)
		m.cyl("brass",base+Vector3.UP*.213,.011,.332,12)
		m.cyl("chrome",base+Vector3(.041,.055,.032),.012,.015,12)
		m.tube("fabric_tan",base+Vector3.UP*.308,base+Vector3.UP*.461,.132,.073,20)
		m.cyl("brass",base+Vector3.UP*.46,.077,.01,20)
		m.cyl("brass",base+Vector3.UP*.31,.134,.012,20)
		m.cyl("light_warm" if lit else "plastic_white",base+Vector3.UP*.302,.123,.009,20)
		if lit:
			_pool(top*(base+Vector3(0,.237,.07)),true,.47)
	m.pop()

func _room(deck: Dictionary, r: Array, role: String) -> void:
	var axis := int(r[5])
	var width := float(r[axis+3]-r[axis+1])
	var depth := float(r[4-axis]-r[2-axis])
	var center := Vector3((r[1]+r[3])*.5,deck.y,(r[2]+r[4])*.5)
	var yaw: float = PI*.5*r[6] if axis==1 else (PI if r[6]<0 else 0.0)
	var xf := Transform3D(Basis(Vector3.UP,yaw),center)
	var half := width*.5
	var z := depth*.5
	# Never cover the stair aperture with a surface finish.
	var rect := Rect2(r[1],r[2],r[3]-r[1],r[4]-r[2])
	for cut in deck.cuts:
		if Rect2(cut[0],cut[1],cut[2]-cut[0],cut[3]-cut[1]).intersects(rect):
			if outfit.code=="E02" and r[0]=="Inspection":
				m.push(xf)
				outfit.inspection(depth)
				m.pop()
			return
	m.push(xf)
	var wall_center := Vector3(0,1.74,-z+.15)
	var backed := _backed(deck,xf*wall_center,axis,1.32)
	outfit.treatment(role,r[0],width,depth,deck.h,backed)
	stock.station(role,width,depth,deck.h,outfit.serial,r[0])
	if backed:
		m.push_at(Vector3(0,0,-z+.073))
		stock.duty(outfit.code,r[0])
		m.pop()
	if width>5.6 and deck.h>=3.6 and role in ["cold","lab","power","thermal","cooling"] and outfit.boards==0:
		if _backed(deck,xf*wall_center,axis,minf(width*.48,3.47)):
			m.push_at(Vector3(0,0,-z+.12))
			stock.header(width,deck.h,role,outfit.serial)
			m.pop()
	if outfit.code in WinterFinish.RESIDENTIAL and (role in SOFT or role in ["canteen","staff"]):
		m.box("wood_floor",Vector3(0,-.005,0),Vector3(width-.204,.014,depth-.204))
	if width>=7.68 and depth>=6.8 and (sector in ["B1","B2","B3"] or outfit.code in ["A00","A03","C00","C01","C02","D03","H01","H02"]):
		RoomServices.new().fit(m,role,width,depth,deck.h,r[0])
	if outfit.code in ["F06","C04"]:
		_wet_room(half,z,outfit.code=="C04",r[0])
	if outfit.code=="E02" and r[0]=="Response bays":
		_hoses(z)
	if outfit.code=="G02" and r[0]=="Service bay":
		_bridge(half,z)
	if outfit.code in ["F01","F02"] and role in ["twin","bedroom","suite","lounge"]:
		for line in deck.walls:
			if line[0]!=axis or line[4]<.27:
				continue
			var check: Vector3 = xf*Vector3(0,1.43,-z)
			if absf(line[1]-(check.z if axis==0 else check.x))<.22:
				outfit.drapes(width,depth,deck.h,role in ["suite","lounge"])
				break
	if r[0] in ["Interview","Operations","Turbine governor","Dispatch","Radio watch","Hardware lab","Research lab","Ticketing","Loading","Backup hall","Dining west","Dining east","Ward 1","Ward 2"]:
		outfit.department(r[0],width,depth,deck.h)
	if depth>3.5:
		for side: int in [-1,1]:
			var point := Vector3((half-.148)*side,1.64,0)
			if role=="twin" and side==1:
				# Leave the pinboard visible from the beds past the lockers.
				point.z = -1.68
			if _backed(deck,xf*point,1-axis,1.38):
				m.push_at(point,Vector3(0,-90*side,0))
				outfit.return_wall(role,r[0],side)
				stock.return_wall(role,side)
				m.pop()
	if role in WET:
		m.box("tile" if role in ["wash","kitchen"] else "lino",Vector3.ZERO,Vector3(width-.24,.01,depth-.24))
		for s in [-1,1]:
			m.box("metal_blue",Vector3(s*(half-.34),.008,0),Vector3(.085,.01,depth-.29))
		if width>5.6:
			var rail := Vector3(0,minf(deck.h-.52,3.36),0)
			m.box("metal_white",rail,Vector3(.26,.117,depth-.4))
			for sign_z in [-1,1]:
				var drop := rail+Vector3(0,0,z*.68*sign_z)
				m.tube("metal_galv",drop,drop+Vector3.UP*(deck.h-.27-drop.y),.023)
				m.box("metal_blue",drop-Vector3.UP*.085,Vector3(.25,.051,.34))
	elif role in PLANT:
		# Work aisle stripe and transverse threshold markings.
		for s in [-1,1]:
			var x: float = minf(1.01,half*.51)*s
			m.box("road_line",Vector3(x,.005,0),Vector3(.061,.009,depth-.72))
			for j in 4:
				m.box("road_line",Vector3(x+s*.22,.005,z-.44-j*.26),Vector3(.44,.008,.105),0,Vector3(0,28*s,0))
		if deck.h>=4.0:
			var y := float(deck.h)-.78
			for j in 2:
				var origin := Vector3(-half+.68+j*.37,y,-z+.13)
				m.tube("paint_orange" if j==0 else "metal_galv",origin,origin+Vector3.BACK*(depth-.26),.124,-1,8)
				for h in range(1,int(depth),3):
					m.cyl("steel_dark",origin+Vector3.BACK*h,.154,.082,8,Vector3.BACK)
	elif role in SOFT and width>4.0:
		var material := "fabric_blue" if role in ["executive","conference","suite","office"] else "fabric_tan"
		m.box(material,Vector3(0,.003,-.03),Vector3(width*.54,.012,depth*.55))
		for s in [-1,1]:
			m.box("fabric_grey",Vector3(0,.011,-.03+depth*.254*s),Vector3(width*.54,.005,.089))
	if aftermath and width>=3.75 and depth>=4.6:
		if backed and (outfit.serial%7==2 or r[0] in ["Lockers","Research lab"]):
			aftermath.seepage(wall_center,deck.h)
		var y := .005 if role in WET else (.009 if role in SOFT and width>4 else 0.0)
		aftermath.room(role,r[0],outfit.serial,Vector2(width,depth),y)
	# Clipboards at the door return, on solid wall to the side of the
	# opening. Check every wall gap, including an intervening service hatch.
	if width>=4.6 and (role in ["reception","transit"] or outfit.serial%5==1):
		for side in [-1,1]:
			var at := Vector3((half-.98)*side,1.71,z-.115)
			if _backed(deck,xf*at,axis):
				_bulletin(at)
				break
	m.pop()

# Keep wet work behind a grated trench. Return water and extract air on
# the wall side of the separate hanging rail, above the changing benches.
func _wet_room(half: float,z: float,decon: bool,title: String) -> void:
	var span := minf(half*.71,1.9)
	var edge := z-.927
	m.box("steel_dark",Vector3(0,.014,edge),Vector3(span*2,.012,.157))
	for side in [-1,1]:
		m.box("metal_galv",Vector3(0,.019,edge+side*.08),Vector3(span*2,.012,.021))
	for i in int(span*25):
		m.box("metal_galv",Vector3(-span+i*.08,.019,edge),Vector3(.039,.011,.15))
	var duct := half-.65
	var sealed := title in ["Soiled intake","Showers","Disposal"]
	m.box("metal_galv",Vector3(duct,3.191,0),Vector3(.522,.419,2*z-.29),.023)
	for j in 3:
		var at := Vector3(duct,3.191,z*.67*(j-1))
		m.box("steel_dark",at,Vector3(.551,.451,.074),.007)
		m.box("steel_dark",at-Vector3.UP*.233,Vector3(.481,.036,.78))
		for i in 9:
			m.box("metal_grey",at+Vector3(0,-.256,(i-4)*.081),Vector3(.441,.026,.048))
		for s in [-1,1]:
			m.cyl("metal_galv",at+Vector3(.24*s,.35,0),.018,.581,8)
	if sealed or decon:
		for i in 2:
			var at := Vector3(-duct,2.79+i*.194,0)
			m.cyl("metal_galv",at,.068,z*2-.234,12,Vector3.BACK)
			for s in [-1,1]:
				var collar: Vector3 = at+Vector3.BACK*s*z*.63
				m.cyl("metal_blue" if i else "paint_orange",collar,.082,.158,12,Vector3.BACK)
				m.tube("steel_dark",collar,collar-Vector3.RIGHT*.565,.036)

# Gas extraction pickup drums above the empty response bays. The hanging
# nozzles stop above head height. No moving object is placed in the lane.
func _hoses(z: float) -> void:
	for x in [-3.505,-.365,2.775]:
		var p := Vector3(x,4.51,-1.19)
		m.box("steel_dark",Vector3(x,5.13,0),Vector3(.209,.32,2*z-.14))
		for k in [-1,1]:
			m.cyl("paint_orange",p+Vector3.RIGHT*.348*k,.51,.069,24,Vector3.RIGHT)
			m.box("steel_dark",p+Vector3(.39*k,.41,0),Vector3(.08,.81,.089))
			m.cyl("metal_galv",p+Vector3.RIGHT*.427*k,.089,.09,14,Vector3.RIGHT)
			for j in 5:
				m.box("road_line",Vector3(x,.013,1.4*j-3.35)+Vector3.RIGHT*k*1.32,Vector3(.107,.015,.823))
		for j in 5:
			m.cyl("rubber",p+Vector3.RIGHT*(j-2)*.125,.432,.119,24,Vector3.RIGHT)
		var top := p+Vector3.BACK*.346
		m.tube("rubber",top,top-Vector3.UP*1.438,.129)
		for i in 13:
			m.cyl("steel_dark",top-Vector3.UP*i*.114,.137,.056,14)
		m.tube("paint_orange",top-Vector3.UP*1.42,top-Vector3.UP*1.69,.135,.231,16)

func _bridge(half: float,z: float) -> void:
	for sign_x in [-1,1]:
		var x: float = (half-.48)*sign_x
		m.box("steel_dark",Vector3(x,4.66,0),Vector3(.256,.471,2*z-.16))
		for i in 4:
			var at := Vector3(x,4.37,(i-1.5)*(z-.69)*.64)
			m.box("steel_dark",at,Vector3(.56,.216,.241))
			m.tube("steel_dark",at,at+Vector3(.371*sign_x,-.621,0),.079)
	for y in [3.936,4.35]:
		m.box("paint_orange",Vector3(0,y,-1.53),Vector3(2*half-.24,.087,.463))
	m.box("paint_orange",Vector3(0,4.139,-1.53),Vector3(2*half-.29,.407,.16))
	m.box("steel_dark",Vector3(2.67,3.839,-1.53),Vector3(1.14,.443,.735),.048)
	m.cyl("metal_galv",Vector3(2.67,3.531,-1.53),.226,.96,16,Vector3.RIGHT)
	for i in [-1,1]:
		var p := Vector3(2.67+.21*i,3.56,-1.53)
		m.tube("rubber",p,p-Vector3.UP*.944,.032)
	m.box("paint_orange",Vector3(2.67,2.672,-1.53),Vector3(.53,.29,.24),.06)

func _backed(deck: Dictionary,p: Vector3,axis: int,clearance := .72) -> bool:
	var center := p.x if axis==0 else p.z
	var offset := p.z if axis==0 else p.x
	for wall in deck.walls:
		if wall[0]!=axis or absf(wall[1]-offset)>.28 or center<wall[2]+clearance or center>wall[3]-clearance:
			continue
		for gap in wall[5]:
			if absf(gap[0]-center)<gap[1]*.5+clearance:
				return false
		return true
	return false

func _bulletin(p: Vector3) -> void:
	m.box("metal_grey",p,Vector3(1.22,.81,.063))
	m.box("wood_dark" if sector in ["F","A"] else "metal_blue",p-Vector3.BACK*.041,Vector3(1.16,.75,.026))
	m.box("paint_orange",p+Vector3(0,.298,-.063),Vector3(1.16,.136,.018))
	var label := Label3D.new()
	label.text = NOTICES.get(sector,"EIDOLON   /   DUTY ROSTER")
	label.font_size = 64
	label.pixel_size = .00078
	label.outline_size = 0
	label.double_sided = false
	label.modulate = Color("282728")
	label.transform = m.xform*Transform3D(Basis(Vector3.UP,PI),p+Vector3(0,.298,-.081))
	label.visibility_range_end = 8.5
	host.add_child(label)
	for j in random.randi_range(2,4):
		var c := p+Vector3(-.412+j*.264,random.randf_range(-.05,.008),-.063)
		m.push_at(c,Vector3(0,0,random.randf_range(-6,8)))
		m.box("paper",Vector3.ZERO,Vector3(.222,.313,.008))
		var face := m.xform*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
		outfit.ink.sheet(face,Vector3.BACK*.007,Vector2(.221,.311),4+(outfit.serial+j)%8)
		m.cyl("medical_red",Vector3(.012,.137,-.013),.012,.02,6,Vector3.BACK)
		m.pop()

func _notes(xf: Transform3D, index: int) -> void:
	# The right return of the desktop is clear beyond the tower. Leave
	# some operators packed up and keep service terminals completely clear.
	if index%5==2:
		return
	m.push(xf)
	m.push_at(Vector3(.627,-.004,.102),Vector3(0,index%11-5,0))
	m.box("pbr_paper_kraft",Vector3.UP*.013,Vector3(.232,.026,.313),.005)
	var facing := m.xform*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3.ZERO)
	outfit.ink.sheet(facing,Vector3.BACK*.029,Vector2(.214,.286),4+index%8)
	m.tube("pbr_plastic_black",Vector3(.05,.035,.122),Vector3(.096,.035,-.024),.005)
	m.pop()
	if index%3==1:
		m.cyl("pbr_metal_painted_beige",Vector3(.654,.049,-.182),.049,.106,18)
		m.cyl("pbr_wood_dark",Vector3(.654,.103,-.182),.044,.005,18)
	m.pop()

func _connections(xf: Transform3D, filters: bool, index: int) -> void:
	m.push(xf)
	for s: int in [-1,1]:
		var p := Vector3(s*.339,1.92,-.079)
		var bend := p+Vector3.UP*.253
		var port := Vector3(bend.x,bend.y,-.88)
		Fixtures.Fabrication.line(m,Fixtures.COAT,[p,bend,port],.056)
		m.cyl(Fixtures.WET,Vector3(bend.x,bend.y,-.79),.119,.124,20,Vector3.BACK)
		m.cyl(Fixtures.ENAMEL if s<0 else Fixtures.WHEEL,bend+Vector3.FORWARD*.388,.061,.094,16,Vector3.BACK)
		for j in 6:
			var bolt := Vector3.UP.rotated(Vector3.BACK,j*PI/3)*.092
			m.cyl(Fixtures.RAIL,Vector3(bend.x,bend.y,-.721)+bolt,.012,.019,6,Vector3.BACK)
		if filters:
			var tag := Label3D.new()
			tag.text = "FILTER\n%02d  %s" % [index+1, "A" if s<0 else "B"]
			tag.font_size = 48
			tag.pixel_size = .00061
			tag.outline_size = 0
			tag.modulate = Color("202521")
			tag.double_sided = false
			tag.shaded = true
			tag.transform = xf.translated_local(Vector3(p.x,.686,.208))
			tag.visibility_range_end = 8.
			host.add_child(tag)
		# Service light cantilevers from the back rail. Its live feed follows
		# the existing power group instead of changing room exposure.
		var foot := Vector3(.547*s,2.328,-.84)
		m.box(Fixtures.RAIL,foot,Vector3(.086,.194,.092),.004)
		m.box(Fixtures.COAT,Vector3(foot.x,2.367,-.204),Vector3(.039,.047,1.258),.003)
		m.tube(Fixtures.RAIL,foot-Vector3.UP*.061,Vector3(foot.x,2.355,-.579),.015,-1,10)
	m.pop()
	_task_strip(xf,Vector3(0,2.326,.405),1.229)

func _pipe(xf: Transform3D, box: AABB, block: Node3D) -> void:
	var roof := .0
	for deck in block.decks:
		if deck.y<=xf.origin.y+.05:
			roof = deck.y+deck.h-.28-xf.origin.y
	if roof<box.end.y+.35:
		return
	m.push(xf)
	var a := Vector3(0,box.end.y-.26,0)
	m.tube("metal_galv",a,Vector3(0,roof,0),.077)
	for y in [box.end.y+.12,roof-.17]:
		m.cyl("paint_orange",Vector3(0,y,0),.114,.085,10)
	m.pop()

func _rack(xf: Transform3D, box: AABB) -> void:
	m.push(xf)
	var top := box.end.y
	m.box("paint_orange",Vector3(0,top+.022,0),Vector3(box.size.x,.042,box.size.z))
	m.pop()

func _shadow(kind: String,box: AABB,xf: Transform3D) -> void:
	var side := box.size
	var p := box.get_center()
	p.y = box.position.y+.018
	var mat := Transform3D(Basis.from_scale(Vector3(side.x*1.31+.17,1,side.z*1.32+.17)),p)
	shadows.append(xf*mat)
	density.append(.23 if kind in ["desk","chair","workbench","bench","lab_bench","hospital_bed","conference_table"] else .39)

func _occlusion() -> void:
	if not plane:
		plane = PlaneMesh.new()
		plane.size = Vector2.ONE
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/whiteout_contact.gdshader")
		plane.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = plane
	batch.instance_count = shadows.size()
	for i in shadows.size():
		batch.set_instance_transform(i,shadows[i])
		batch.set_instance_color(i,Color(density[i],0,0))
	var pool := MultiMeshInstance3D.new()
	pool.name = "Grounding"
	pool.multimesh = batch
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.visibility_range_end = 31
	host.add_child(pool)
