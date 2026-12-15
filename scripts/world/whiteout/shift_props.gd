extends RefCounted
## Each key identifies a single interrupted task. Resolve the first matching
## support in the named room, in the same order as Fitout._place.
const STATIONS := {
	"weather":["B03","Calibration","workbench"],
	"relay":["B01","Cable shop","workbench"],
	"compute":["C01","Test bench","workbench"],
	"materials":["C03","Mechanical tests","workbench"],
	"return":["D03","Spare seals","workbench"],
	"ice":["E02","Tool store","workbench"],
	"garage":["G02","Service bay","workbench"],
	"haul":["G04","Brake service","workbench"],
	"intake":["H01","Maintenance","workbench"],
	"archive":["B3-05","Media","workbench"],
	"departure":["G04","Waiting","bench"],
	"refuge":["F07","Heated refuge","bench"],
	"transfer":["C02","Dirty change","bench"],
	"triage":["F04","Triage","bench"],
	"shift":["B1-01","Shift lockers","bench"],
}

static func supports(block: Node3D, items: Dictionary) -> Dictionary:
	var found := {}
	for key in STATIONS:
		var spec: Array = STATIONS[key]
		if block.code != spec[0]:
			continue
		for deck in block.decks:
			for room in deck.rooms:
				if room[0] != spec[1]:
					continue
				var rect := Rect2(room[1],room[2],room[3]-room[1],room[4]-room[2])
				for xf: Transform3D in items.get(spec[2],[]):
					if absf(xf.origin.y-deck.y)<.01 and rect.has_point(Vector2(xf.origin.x,xf.origin.z)):
						found[key] = xf
						break
	return found

# Shop drawings below use millimetres. Each entry gives an independently
# buildable article, X/Z on its support, yaw in degrees, and contact patch width/depth.
# Keep the rear rail, vice at (-700,190) and steel toolbox at (550,20) accessible.
const LAYOUT := {
	"weather":[["anemometer",-702,-57,-9,160,160],["barometer",-332,-63,4,315,177],["snow_core",90,-96,0,148,148],
		["field_book",-337,193,-11,178,188],["sling_thermometer",15,187,12,258,58]],
	"relay":[["feed_horn",126,-53,-19,176,143],["line_meter",-312,-53,-6,312,182],["coax_drum",-758,-74,0,226,226],
		["patch_panel",-389,207,13,313,93],["ceramic_insulator",-92,183,0,118,118]],
	"compute":[["fan_module",-708,-42,19,211,72],["test_cradle",-333,-63,2,320,194],["heat_sink",95,-62,-13,194,162],
		["memory_tray",-177,177,-13,328,123],["socket_loupe",-483,241,0,130,130]],
	"materials":[["coupon_tree",130,-48,-6,178,178],["test_frame",-291,-56,4,308,184],["kiln_pot",-660,-53,0,119,119],
		["caliper",-107,193,18,308,40],["fracture_tile",-438,156,-18,155,143]],
	"return":[["glycol_can",-723,-64,6,189,145],["pressure_standard",-212,-66,11,281,167],["packing_reel",93,-38,0,184,184],
		["seal_board",-396,192,-16,264,137],["valve_wheel",79,190,0,218,218]],
	"ice":[["deicer",-699,-62,9,116,116],["boot_scraper",-314,-60,3,349,176],["grit_pail",137,-48,0,192,192],
		["ice_blade",-263,210,-14,316,57],["track_cleat",128,180,14,214,109]],
	"garage":[["oil_pump",146,-104,9,128,128],["battery_booster",-313,-53,-4,315,183],["filter",-793,-41,0,170,170],
		["socket_bar",-374,186,-5,316,64],["work_lamp",53,165,-17,166,128]],
	"haul":[["rope_clamp",-720,-65,5,174,119],["sheave",-307,-40,-7,294,141],["grease_pot",116,-53,0,158,158],
		["brake_shoe",-388,202,7,298,97],["feeler_fan",-28,198,13,185,65]],
	"intake":[["silt_column",158,-95,0,168,168],["flow_rotor",-309,-49,9,284,148],["screen_basket",-796,-62,0,192,192],
		["depth_reel",-398,182,0,190,190],["water_log",63,182,11,178,188]],
	"archive":[["reel_stack",-712,-66,0,206,206],["tape_drive",-299,-54,4,350,214],["index_bin",156,-42,-12,197,174],
		["data_cartridge",-391,222,-9,183,123],["label_press",-25,208,28,179,99]],
	"departure":[["cabin_bag",-440,-5,-4,410,235],["ticket_wallet",-52,112,11,171,107],["film_camera",142,-71,8,164,67],
		["map_tube",405,-16,-8,126,126],["platform_stub",220,148,-14,154,73]],
	"refuge":[["blanket_roll",-445,-5,-7,380,176],["mess_tin",-39,71,-8,263,165],["camp_flask",228,-37,8,128,128],
		["enamel_cup",422,110,0,108,108],["ration_sleeve",523,-95,-5,204,119]],
	"transfer":[["cold_shipper",-401,-4,4,439,312],["visor",5,-67,0,200,200],["return_pouch",124,161,4,227,111],
		["rinse_bottle",360,-45,0,110,110],["seal_dispenser",524,50,-7,146,194]],
	"triage":[["oxygen_satchel",-438,-14,-5,398,287],["sling_roll",-95,58,-12,156,96],["triage_pad",164,61,8,185,211],
		["mask_tin",424,-63,7,214,137],["tape_stack",530,119,0,114,114]],
	"shift":[["snow_boots",-456,-2,5,310,300],["hard_hat",-60,-14,-6,257,300],["goggles",224,87,-14,215,122],
		["ear_defenders",515,-30,10,195,113],["locker_token",205,-112,0,86,86]]
}

const STEEL := "steel"
const DARK := "steel_dark"
const PAINT := "metal_blue"
const IVORY := "metal_white"
const RED := "medical_red"
const ORANGE := "paint_orange"
const GRIP := "rubber"
const CLOTH := "fabric_tan"
const NAVY := "fabric_blue"
const PAPER := "paper"
const BRASS := "brass"
const MM := .001
const BENCH_PLATES := {
	"weather":"B03   /   SUMMIT OBSERVATIONS", "relay":"B01   /   ARRAY FEEDS",
	"compute":"C01   /   MODULE TEST", "materials":"C03   /   COLD FRACTURE",
	"return":"D03   /   RETURN HEADER", "ice":"E02   /   SNOW CLEARANCE",
	"garage":"G02   /   FLEET SERVICE", "haul":"G04   /   HAUL ROPE",
	"intake":"H01   /   INTAKE SCREEN", "archive":"B3   /   OFFLINE MEDIA"
}

var m := MeshKit.new()
var host: Node3D
static var finishes := {}

# The shared flat shader pulls road markings towards the camera. On a dial
# that bias hides the pointer. Use the same tints on unbiased surfaces here.
static func finish_mesh(mesh: ArrayMesh) -> void:
	Mats.make_still(mesh)
	for key in [PAPER,ORANGE]:
		var index := mesh.surface_find_by_name(key)
		if index<0:
			continue
		if not finishes.has(key):
			var base := "cardboard" if key==PAPER else "metal_yellow"
			var mat := Mats.still(base).duplicate() as ShaderMaterial
			mat.set_shader_parameter("tint",Mats.tint(key))
			mat.set_shader_parameter("detail_mix",.18 if key==PAPER else .46)
			mat.set_shader_parameter("roughness_v",.9 if key==PAPER else .64)
			finishes[key] = mat
		mesh.surface_set_material(index,finishes[key])

static func placement(article: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,deg_to_rad(article[3])).scaled(Vector3.ONE*MM),
		Vector3(article[1],0,article[2])*MM)

func install(block: Node3D, group: Node3D, items: Dictionary, finish) -> void:
	host = group
	var anchors := supports(block,items)
	for key in anchors:
		m = MeshKit.new()
		var xf: Transform3D = anchors[key]
		xf = xf.translated_local(Vector3.UP*(.93 if STATIONS[key][2]=="workbench" else .4725))
		m.push(xf)
		if key in BENCH_PLATES:
			m.push_at(Vector3.ZERO,Vector3.ZERO,Vector3.ONE*MM)
			_bench_trim(key,finish.outfit.powered)
			m.pop()
		for article in LAYOUT[key]:
			m.push(placement(article))
			call(article[0])
			# Join the existing soft contact batch just above the support.
			var patch := Vector3(article[4]*1.26,1,article[5]*1.26)
			finish.shadows.append(m.xform*Transform3D(Basis.from_scale(patch),Vector3.UP*2))
			finish.density.append(.42)
			m.pop()
		m.pop()
		var station := m.build_instance()
		finish_mesh(station.mesh)
		station.name = "Shift_"+key
		station.visibility_range_end = 22
		station.visibility_range_end_margin = 2
		group.add_child(station)

func _bench_trim(key: String,powered: bool) -> void:
	# Clamp the luminaire to the tool board. The flex drops behind the
	# left edge to the back of the bench, clear of the tool hooks.
	for x in [-632,252]:
		box(DARK,x,1137,-308,59,126,28,5)
		box(STEEL,x,1174,-49,33,26,542,4)
		disc(STEEL,x,1107,-292,9,8)
	box(PAINT,-190,1148,199,1074,61,132,11)
	box("light_warm" if powered else IVORY,-190,1113,201,992,19,87,6)
	for x in [-710,330]:
		box(DARK,x,1147,199,41,66,139,7)
		disc(STEEL,x,1147,269,6,4)
	rod(GRIP,Vector3(-698,1158,148),Vector3(-698,1158,-283),7)
	rod(GRIP,Vector3(-698,1158,-283),Vector3(-894,1158,-283),7)
	rod(GRIP,Vector3(-894,1158,-283),Vector3(-894,0,-283),7)
	for y in [114,612,1103]:
		box(STEEL,-894,y,-295,27,13,45,3)
	box(IVORY,0,-29,349,614,49,5,2)
	for x in [-290,290]:
		disc(DARK,x,-29,353,5,4)
	ink(BENCH_PLATES[key],Vector3(0,-29,354),29)
	if powered:
		var light := OmniLight3D.new()
		light.position = m.xform*Vector3(-190,1030,220)
		light.light_color = Color(1,.84,.65)
		light.light_energy = 1.15
		light.omni_range = 1.56
		light.distance_fade_enabled = true
		light.distance_fade_begin = 12
		light.distance_fade_length = 5
		host.add_child(light)

func box(mat: String,x: float,y: float,z: float,w: float,h: float,d: float,edge := 0.0,rot := Vector3.ZERO) -> void:
	m.box(mat,Vector3(x,y,z),Vector3(w,h,d),edge,rot)

func drum(mat: String,x: float,z: float,bottom: float,top: float,r: float,sides := 24) -> void:
	m.cyl(mat,Vector3(x,(bottom+top)*.5,z),r,top-bottom,sides)

func disc(mat: String,x: float,y: float,z: float,r: float,depth: float,axis := Vector3.BACK) -> void:
	m.cyl(mat,Vector3(x,y,z),r,depth,24,axis)

func rod(mat: String,a: Vector3,b: Vector3,r: float) -> void:
	m.tube(mat,a,b,r,-1,10)

# A rolled rim, cable or wire bail in the XY plane.
func arc(mat: String,p: Vector3,r: float,wire: float,sweep := 360.0,start := 0.0) -> void:
	var steps := ceili(sweep/15)
	# Share each cross section with the next segment so the outside of
	# the bend stays closed even on thick hand wheels and padded bands.
	var previous := PackedVector3Array()
	for i in steps+1:
		var outward := Vector3.RIGHT.rotated(Vector3.BACK,deg_to_rad(start+sweep*i/steps))
		var ring := PackedVector3Array()
		for j in 8:
			var a := j*PI/4
			ring.append(p+outward*(r+wire*cos(a))+Vector3.BACK*wire*sin(a))
		if i>0:
			for j in 8:
				var a := (j-.5)*PI/4
				m.quad(mat,previous[j-1],previous[j],ring[j],ring[j-1],outward*cos(a)+Vector3.BACK*sin(a))
		previous = ring

func ink(words: String,at: Vector3,size: float,flat := false,light := false) -> void:
	if not host:
		return
	var label := Label3D.new()
	label.text = words
	label.font_size = 48
	label.outline_size = 0
	label.pixel_size = size*MM/48
	label.modulate = Color("eee1c2") if light else Color("172331")
	label.shaded = true
	label.double_sided = false
	label.visibility_range_end = 4.5
	label.transform = Transform3D(m.xform.basis.orthonormalized(),m.xform*at)
	if flat:
		label.rotate_object_local(Vector3.RIGHT,-PI/2)
	host.add_child(label)

# Wear through the painted edge beside a catch or frequently used dial.
func scuff(x: float,y: float,z: float) -> void:
	for i in 3:
		box(STEEL,x+i*6,y+sin(i*4)*3,z,10-i*2,2,2,0,Vector3(0,0,-12+i*8))

func gauge(x: float,y: float,z: float,r: float,angle: float) -> void:
	disc(DARK,x,y,z,r,18)
	disc(STEEL,x,y,z+9,r*.93,6)
	disc(PAPER,x,y,z+12,r*.82,4)
	for i in 21:
		var a := deg_to_rad(-125+i*12.5)
		var p := Vector3(x,y,z+15)+Vector3.UP.rotated(Vector3.BACK,a)*r*.68
		m.box(DARK,p,Vector3(1.9,r*(.19 if i%5==0 else .1),1.6),0,Vector3(0,0,rad_to_deg(a)))
	var center := Vector3(x,y,z+17)
	rod(RED,center,center+Vector3.UP.rotated(Vector3.BACK,angle)*r*.59,1.8)
	disc(DARK,x,y,z+18,r*.095,5)

func handle(x: float,y: float,z: float,span: float,rise: float) -> void:
	for s in [-1,1]:
		box(STEEL,x+s*span*.5,y+rise*.5,z,8,rise,15,2)
	box(GRIP,x,y+rise,z,span+10,17,22,6)
	box(STEEL,x-span*.5+6,y+rise+8,z,13,3,10,1)

func ledger(title: String,color: String) -> void:
	box(color,0,6,0,178,12,188,4)
	box(PAPER,0,13,0,164,6,176,2)
	box(color,0,17,-59,149,2,30)
	ink(title,Vector3(0,19,-59),13,true,true)
	for i in 7:
		box(PAINT,0,17,-33+17*i,145,1.5,1.5)
		if i<4:
			box(DARK,-41+i*4,17,-26+17*i,48-i*6,1.5,3,0,Vector3(0,3,0))
	box(STEEL,0,18,-87,69,9,16,3)
	rod(ORANGE,Vector3(32,20,-21),Vector3(72,20,77),4)

# Summit weather observatory
func anemometer() -> void:
	drum(DARK,0,0,0,12,79)
	drum(STEEL,0,0,12,49,32)
	drum(IVORY,0,0,49,305,13)
	drum(ORANGE,0,0,283,328,26)
	for i in 3:
		m.push_at(Vector3.ZERO,Vector3(0,120*i,0))
		rod(STEEL,Vector3(0,306,0),Vector3(104,306,0),5)
		m.tube(IVORY,Vector3(108,306,-26),Vector3(108,306,18),10,39,20)
		disc(DARK,108,306,19,33,3)
		m.pop()

func barometer() -> void:
	box(GRIP,0,8,0,312,16,172,6)
	box(PAINT,0,99,0,322,174,183,12)
	handle(0,186,0,144,43)
	gauge(-57,102,94,72,.72)
	scuff(68,39,92)
	for x in [-139,139]:
		for y in [34,162]:
			disc(STEEL,x,y,93,5,5)
	# Louvered pressure vents across the top.
	for i in 6:
		box(DARK,-57+i*23,187,53,14,2,32,1)
	for y in [63,108]:
		disc(STEEL,93,y,96,16,21)
		disc(GRIP,93,y,111,14,17)
		box(IVORY,93,y+7,120,3,10,3)
	ink("B03   /   hPa",Vector3(87,151,94),17,false,true)

func snow_core() -> void:
	drum(STEEL,0,0,0,28,74)
	drum(IVORY,0,0,28,343,56)
	for i in 24:
		box(PAINT,0,46+i*12,56,42 if i%5==0 else 19,3,3)
	drum(ORANGE,0,0,338,360,61)
	drum(DARK,0,0,360,362,51)

func field_book() -> void:
	ledger("RIDGE    /    WIND",PAINT)

func sling_thermometer() -> void:
	box(STEEL,0,9,0,258,18,58,6)
	for z in [-14,14]:
		box(PAPER,0,19,z,224,4,22)
		rod(RED if z>0 else PAINT,Vector3(-99,23,z),Vector3(z*3,23,z),3)
		for j in 15:
			box(DARK,-92+j*13,22,z-7,2,2,5)
	drum(BRASS,-117,0,18,28,10)

# Relay bench
func feed_horn() -> void:
	box(PAINT,0,10,0,176,20,143,6)
	box(STEEL,0,87,-48,44,138,38,4)
	disc(BRASS,0,148,-47,39,101)
	m.tube(STEEL,Vector3(0,148,-22),Vector3(0,148,71),35,94,32)
	disc(DARK,0,148,72,86,3)
	disc(BRASS,0,148,75,19,9)

func line_meter() -> void:
	box(GRIP,0,9,0,307,18,172,6)
	box(IVORY,0,112,0,312,197,182,12)
	box(PAINT,0,111,94,294,168,12,5)
	gauge(-66,123,101,64,-.43)
	for i in 6:
		box(STEEL,76,121+i*9,103,88,4,8)
	for i in 3:
		disc(GRIP,29+i*41,70,112,15,29)
	scuff(91,50,101)
	ink("B01  /  LINK",Vector3(76,99,103),15,false,true)

func coax_drum() -> void:
	drum(DARK,0,0,0,11,113)
	for j in 10:
		drum(ORANGE,0,0,11+12*j,22+12*j,94)
	drum(GRIP,0,0,11,132,90)
	drum(PAINT,0,0,131,144,113)
	drum(STEEL,0,0,144,155,39)
	drum(DARK,0,0,155,157,29)
	for j in 6:
		drum(DARK,70*cos(j*PI/3),70*sin(j*PI/3),144,147,15)

func patch_panel() -> void:
	box(DARK,0,28,0,313,56,93,5)
	box(STEEL,0,29,48,342,53,6,2)
	for i in 8:
		disc(BRASS,i*38-133,29,57,13,17)
		disc(GRIP,i*38-133,29,66,8,3)
	ink("ARRAY   /   01 - 08",Vector3(0,58,0),21,true,true)

func ceramic_insulator() -> void:
	drum(STEEL,0,0,0,17,59)
	drum(IVORY,0,0,17,159,27)
	for j in 4:
		m.tube(IVORY,Vector3(0,32+j*32,0),Vector3(0,51+j*32,0),68,32,24)
	drum(BRASS,0,0,158,185,16)

# Computational research
func fan_module() -> void:
	box(PAINT,0,103,0,211,206,72,10)
	disc(GRIP,0,103,37,94,5)
	for j in 7:
		m.push_at(Vector3(0,103,43),Vector3(0,0,j*360.0/7))
		box(STEEL,0,48,0,32,75,7,3,Vector3(0,0,15))
		m.pop()
	disc(DARK,0,103,54,29,19)
	for x in [-88,88]:
		for y in [15,191]:
			disc(STEEL,x,y,37,5,6)

func test_cradle() -> void:
	box(GRIP,0,8,0,306,16,184,6)
	box(PAINT,0,39,0,320,56,194,7)
	for i in 4:
		var z := -66+i*37
		box(DARK,0,72,z,260,20,24,4)
		box("metal_olive",0,135,z,227,117,8,3)
		for j in 6:
			box(GRIP,-90+j*36,143,z+6,28,54,8,2)
		box(BRASS,0,185,z+5,208,7,3)
		for s in [-1,1]:
			box(IVORY,s*122,89,z,14,44,25,4)
	ink("C01   /   BURN IN",Vector3(0,40,100),18,false,true)

func heat_sink() -> void:
	box(BRASS,0,11,0,194,22,162,5)
	for j in 13:
		box(STEEL,j*15-90,67,0,6,94,154,2)
	for s in [-1,1]:
		rod(BRASS,Vector3(-94,53,44*s),Vector3(94,53,44*s),8)

func memory_tray() -> void:
	box(DARK,0,12,0,328,24,123,8)
	for i in 3:
		box(PAINT,-104+i*104,25,0,89,8,108,3)
		for j in 4:
			box(GRIP,-104+i*104,30,-32+j*21,56,6,14,2)
		box(BRASS,-104+i*104,30,49,79,4,7)

func socket_loupe() -> void:
	drum(GRIP,0,0,0,14,65)
	m.tube(IVORY,Vector3(0,14,0),Vector3(0,99,0),56,34,24)
	drum(DARK,0,0,99,124,45)
	drum("glass_blue",0,0,123,127,36)
	drum(STEEL,0,0,92,99,41)

# Materials engineering
func coupon_tree() -> void:
	drum(DARK,0,0,0,13,89)
	drum(STEEL,0,0,13,214,9)
	for i in 5:
		m.push_at(Vector3(0,34+i*35,0),Vector3(0,17*i,0))
		box([IVORY,PAINT,BRASS,STEEL,ORANGE][i],19,0,0,164,11,66,4)
		drum(DARK,79,0,5,8,7)
		m.pop()

func test_frame() -> void:
	box(PAINT,0,22,0,308,44,184,8)
	for x in [-115,115]:
		drum(STEEL,x,0,43,339,12)
		drum(DARK,x,0,330,360,20,6)
	box(PAINT,0,315,0,283,38,103,6)
	drum(STEEL,0,0,224,378,19)
	rod(DARK,Vector3(-81,363,0),Vector3(81,363,0),8)
	for y in [70,203]:
		box(STEEL,0,y,0,107,52,82,4)
		for x in [-34,34]:
			disc(DARK,x,y,45,10,11)
	box(ORANGE,0,136,0,23,92,8,3)
	ink("C03   /   TENSION",Vector3(0,315,54),18,false,true)

func kiln_pot() -> void:
	m.tube(IVORY,Vector3.ZERO,Vector3(0,131,0),56,85,24)
	drum(DARK,0,0,130,133,75)
	drum("rust",0,0,119,125,85)
	for i in 3:
		box(CLOTH,36*i-36,135,0,29,9,52,2)

func caliper() -> void:
	box(STEEL,0,5,0,308,10,17,2)
	for x in [-137,-47]:
		box(STEEL,x,9,8,17,14,89,3)
		box(DARK,x,13,0,33,9,39,3)
	for j in 23:
		box(DARK,j*7-18,11,4,1.6,2,6)
	drum(BRASS,-47,0,17,26,11)

func fracture_tile() -> void:
	box("concrete_white",0,19,0,155,38,143,6)
	for i in 4:
		box(DARK,i*35-52,39,8*(i%2),39,2,3,0,Vector3(0,12*(2*(i%2)-1),0))
	box(ORANGE,0,17,72,98,14,3)

# Thermal return
func glycol_can() -> void:
	box(PAINT,0,135,0,189,270,145,17)
	handle(-32,269,0,79,39)
	drum(STEEL,54,0,268,286,29)
	drum(ORANGE,54,0,283,308,34)
	box(PAPER,0,141,74,136,106,4)
	box(ORANGE,0,180,77,136,18,3)
	ink("GLYCOL\nD03",Vector3(0,134,78),24)

func pressure_standard() -> void:
	box(DARK,0,12,0,281,24,167,6)
	drum(BRASS,0,0,24,113,22)
	rod(BRASS,Vector3(-115,62,0),Vector3(117,62,0),17)
	for x in [-107,107]:
		drum(STEEL,x,0,23,91,27,6)
		drum(RED,x,0,91,119,21)
	gauge(0,209,0,105,-.93)
	ink("RETURN",Vector3(0,167,17),17)

func packing_reel() -> void:
	drum(STEEL,0,0,0,8,92)
	drum(CLOTH,0,0,8,94,80)
	for i in 8:
		drum("canvas",0,0,9+i*10,16+i*10,82)
	drum(STEEL,0,0,94,102,92)
	drum(DARK,0,0,102,106,35)

func seal_board() -> void:
	box("wood",0,9,0,264,18,137,4)
	for x in [-77,0,77]:
		drum(GRIP,x,0,18,32,35)
		drum(STEEL,x,0,32,35,23)
		drum("wood",x,0,35,37,18)

func valve_wheel() -> void:
	m.push_at(Vector3(0,12,0),Vector3(-90,0,0))
	arc(RED,Vector3.ZERO,97,12)
	for i in 5:
		rod(RED,Vector3.ZERO,Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/5)*97,8)
	m.pop()
	drum(STEEL,0,0,0,39,25,6)
	drum(DARK,0,0,39,42,11,6)

# Snow clearance
func deicer() -> void:
	drum(IVORY,0,0,0,17,58)
	drum(ORANGE,0,0,17,182,60)
	m.tube(IVORY,Vector3(0,182,0),Vector3(0,224,0),60,19,24)
	drum(GRIP,0,0,223,247,24)
	box(IVORY,8,258,0,99,27,33,5)
	box(DARK,54,257,0,18,32,37,4)
	box(RED,33,231,0,10,43,17,2,Vector3(0,0,15))
	box(PAPER,0,110,59,70,69,6,2)
	ink("DE-ICE",Vector3(0,111,64),15)

func boot_scraper() -> void:
	box(DARK,0,10,0,349,20,176,6)
	for x in [-145,145]:
		box("wood",x,66,0,40,109,174,6)
		for j in 8:
			box(CLOTH,x*.7,71,j*20-70,59,86,17,3)
		for z in [-66,66]:
			drum(STEEL,x,z,120,126,8,6)
	for j in 8:
		box(GRIP,-73+j*21,38,0,16,42,156,4)

func grit_pail() -> void:
	m.tube(PAINT,Vector3.ZERO,Vector3(0,226,0),84,115,24)
	drum(STEEL,0,0,218,232,120)
	drum("gravel",0,0,231,234,110)
	arc(STEEL,Vector3(0,199,0),115,4,180)
	for i in 16:
		var a := i*2.4
		m.sphere("concrete_white",Vector3(cos(a),0,sin(a))*sqrt(i)*22+Vector3.UP*234,Vector3(19,9,15),0)
	ink("E02   GRIT",Vector3(0,141,114),24,false,true)

func ice_blade() -> void:
	box(ORANGE,-93,16,0,126,32,109,8)
	box(STEEL,-157,14,0,17,28,128,4)
	rod(DARK,Vector3(-58,15,0),Vector3(161,15,0),11)
	rod(GRIP,Vector3(46,16,0),Vector3(165,16,0),16)

func track_cleat() -> void:
	box(GRIP,0,21,0,214,42,109,7)
	for i in 5:
		box(STEEL,-80+40*i,49,0,19,22,103,3,Vector3(0,7,0))
		for z in [-34,34]:
			drum(DARK,-80+40*i,z,60,68,7,6)

# Freight vehicle service
func oil_pump() -> void:
	drum(DARK,0,0,0,15,64)
	m.tube(RED,Vector3(0,15,0),Vector3(0,151,0),64,48,24)
	drum(STEEL,0,0,150,172,47)
	drum(BRASS,0,0,172,202,17)
	rod(STEEL,Vector3(0,193,0),Vector3(99,319,0),7)
	rod(DARK,Vector3(-60,191,0),Vector3(17,191,0),10)
	arc(STEEL,Vector3(-44,119,0),48,7,180,90)

func battery_booster() -> void:
	box(GRIP,0,16,0,307,32,175,9)
	box(ORANGE,0,122,0,315,198,183,17)
	handle(0,219,0,153,51)
	box(DARK,0,123,94,271,156,15,6)
	gauge(-60,134,101,54,.1)
	for x in [33,91]:
		disc(STEEL,x,97,106,23,12)
		disc(RED if x==33 else GRIP,x,97,124,18,34)
	scuff(74,78,102)
	for x in [-121,121]:
		for y in [62,184]:
			disc(STEEL,x,y,103,5,5)
	ink("24 V",Vector3(63,157,104),24,false,true)
	for i in 6:
		box(STEEL,-93+i*37,220,46,21,4,8)

func filter() -> void:
	drum(DARK,0,0,0,19,85)
	drum(CLOTH,0,0,19,193,72)
	for i in 30:
		m.push_at(Vector3.ZERO,Vector3(0,12*i,0))
		box(PAPER,0,106,76,5,174,14)
		m.pop()
	drum(STEEL,0,0,193,208,85)
	drum(GRIP,0,0,208,215,49)
	drum(DARK,0,0,215,218,42)

func socket_bar() -> void:
	box(PAINT,0,13,0,316,26,64,6)
	for i in 7:
		var h := 62+i*5
		drum(STEEL,i*43-129,0,26,h,13+i)
		drum(DARK,i*43-129,0,h,h+2,8+i,6)

func work_lamp() -> void:
	box(GRIP,0,12,0,166,24,128,5)
	for x in [-75,75]:
		box(ORANGE,x,75,0,12,116,28,5)
		rod(STEEL,Vector3(x*.8,117,0),Vector3(x*1.17,117,0),9)
	box(DARK,0,126,0,129,144,83,12)
	disc(STEEL,0,126,44,58,14)
	disc(IVORY,0,126,51,49,6)
	for x in [-26,0,26]:
		rod(DARK,Vector3(x,76,56),Vector3(x,176,56),3)

# Terminal brake service
func rope_clamp() -> void:
	box(STEEL,0,23,0,174,46,119,8)
	for z in [-34,34]:
		arc(DARK,Vector3(0,82,z),49,9,180)
		for x in [-49,49]:
			drum(DARK,x,z,0,84,9)
			drum(BRASS,x,z,46,69,18,6)

func sheave() -> void:
	box(PAINT,0,12,0,294,24,141,6)
	box(STEEL,0,98,-51,77,155,23,4)
	disc(DARK,0,161,-6,128,62)
	for z in [-34,27]:
		disc(ORANGE,0,161,z,137,12)
	disc(PAINT,0,161,35,113,10)
	for j in 6:
		disc(DARK,cos(j*PI/3)*78,161+sin(j*PI/3)*78,41,24,4)
	disc(STEEL,0,161,49,44,25)
	disc(DARK,0,161,64,24,7)

func grease_pot() -> void:
	drum(STEEL,0,0,0,11,79)
	drum(IVORY,0,0,11,125,76)
	drum(RED,0,0,124,141,81)
	drum(STEEL,0,0,141,147,64)
	ink("G04\nLT-40",Vector3(0,72,80),21)

func brake_shoe() -> void:
	box(DARK,0,12,0,298,24,97,7)
	for i in 3:
		box("rust",i*88-88,38,0,83,29,91,4)
		for z in [-28,28]:
			drum(BRASS,i*88-88,z,52,55,7)

func feeler_fan() -> void:
	for i in 8:
		m.push_at(Vector3(-83,4+i*3,28),Vector3(0,6*i-11,0))
		box(STEEL,84,0,0,184,3,21,1)
		box(DARK,158,2,0,6,1.5,12)
		m.pop()
	drum(DARK,-83,28,0,33,14)
	box(RED,0,4,28,189,8,25,3)

# Reservoir intake inspection
func silt_column() -> void:
	drum(PAINT,0,0,0,24,84)
	drum("wood",0,0,24,84,47)
	drum("glass_blue",0,0,84,320,47)
	for i in 12:
		box(IVORY,0,57+i*20,47,24 if i%3 else 44,3,3)
	drum(GRIP,0,0,318,343,52)

func flow_rotor() -> void:
	box(DARK,0,10,0,284,20,148,5)
	box(STEEL,0,93,-46,42,160,36,6)
	disc(BRASS,0,161,0,39,127)
	for j in 8:
		m.push_at(Vector3(0,161,11),Vector3(0,0,j*45))
		box(STEEL,0,79,0,51,103,14,6,Vector3(0,28,0))
		m.pop()
	disc(DARK,0,161,65,21,11)
	ink("H01  /  INTAKE",Vector3(0,11,76),14,false,true)

func screen_basket() -> void:
	drum(STEEL,0,0,0,13,96)
	for i in 26:
		drum(DARK,87*cos(i*TAU/26),87*sin(i*TAU/26),12,194,4,6)
	for y in [67,127,193]:
		m.push_at(Vector3(0,y,0),Vector3(90,0,0))
		arc(STEEL,Vector3.ZERO,89,6)
		m.pop()

func depth_reel() -> void:
	drum(ORANGE,0,0,0,14,95)
	drum(IVORY,0,0,14,62,85)
	drum(ORANGE,0,0,62,77,95)
	drum(STEEL,0,0,77,91,29)
	box(STEEL,31,91,0,78,12,17,3)
	drum(GRIP,67,0,96,138,12)

func water_log() -> void:
	ledger("TAILRACE   /   m",RED)
	# Mechanical tally counter clips over the chart, with a thumb lever.
	box(STEEL,-57,41,36,69,48,73,8)
	box(DARK,-57,66,36,54,6,29,2)
	ink("0241",Vector3(-57,71,36),16,true,true)
	rod(DARK,Vector3(-85,46,33),Vector3(-109,46,33),8)
	disc(STEEL,-109,46,33,17,12,Vector3.RIGHT)

# B3 media archive
func reel_stack() -> void:
	for j in 3:
		var y := j*42
		drum(STEEL,0,0,y,y+6,103)
		drum(DARK,0,0,y+6,y+36,92)
		drum(STEEL,0,0,y+36,y+42,103)
	drum(GRIP,0,0,126,129,33)
	for i in 5:
		drum(DARK,65*cos(i*TAU/5),65*sin(i*TAU/5),126,129,21)

func tape_drive() -> void:
	box(GRIP,0,9,0,339,18,191,6)
	box(IVORY,0,98,0,350,168,214,9)
	box(DARK,0,105,107,320,124,15,4)
	box(GRIP,-31,117,118,213,46,12,3)
	box(PAINT,-31,119,135,181,24,45,4)
	box(ORANGE,123,72,117,34,19,11,2)
	for j in 6:
		box(STEEL,122,101+j*9,116,41,3,4)
	scuff(-99,90,115)
	for x in [-134,134]:
		disc(STEEL,x,154,115,4,6)
	ink("B3   /   MEDIA    05",Vector3(-44,65,117),16,false,true)
	for j in 8:
		box(DARK,107,183,-74+j*14,84,3,6)

func index_bin() -> void:
	box(PAINT,0,49,0,197,98,174,8)
	for i in 6:
		box(PAPER,0,109,63-i*24,173,32+i*10,18,2)
		box(CLOTH,-64+i*25,130+i*5,63-i*24,33,14,11,2)
	box(STEEL,0,59,89,121,43,7)
	ink("B3   /   041",Vector3(0,60,95),16)

func data_cartridge() -> void:
	box(DARK,0,17,0,183,34,123,5)
	box(PAPER,-21,35,0,102,4,77,2)
	ink("COLD\nBACKUP",Vector3(-21,39,0),17,true)
	box(ORANGE,65,35,0,24,4,97)

func label_press() -> void:
	box(PAINT,0,14,0,179,28,99,6)
	box(STEEL,-61,49,0,39,69,78,6)
	rod(DARK,Vector3(-61,73,-45),Vector3(-61,73,45),10)
	box(IVORY,4,86,0,166,24,72,7,Vector3(0,0,11))
	box(GRIP,63,100,0,68,31,77,9,Vector3(0,0,11))
	box(DARK,38,55,0,54,40,42,5)

# Cable car queue
func cabin_bag() -> void:
	box("leather",0,169,0,414,338,226,39)
	box(CLOTH,0,164,113,359,268,35,17)
	handle(0,333,0,129,45)
	for s in [-1,1]:
		var x: int = 124*s
		box("leather",x,164,134,34,270,10,4)
		box("leather",x,338,0,34,8,197,3)
		box(BRASS,x,213,144,46,48,11,3)
		box("leather",x,213,149,31,31,6)
		for i in 5:
			disc(DARK,x,59+21*i,140,3,4)
		box(DARK,181*s,29,97,42,53,44,9)
	box(PAPER,12,252,135,111,56,5,1,Vector3(0,0,-7))
	for s in [-1,1]:
		for i in 13:
			box("leather",s*85,54+i*19,131,2,9,2)
	ink("G04  /  17",Vector3(11,252,140),16)

func ticket_wallet() -> void:
	box("leather",0,12,0,171,24,107,9)
	box(CLOTH,0,24,0,153,3,95)
	box(PAPER,11,27,-19,134,4,91)
	box(RED,11,30,-52,133,3,11)
	ink("06.40   /   G04",Vector3(11,32,-21),14,true)
	box("leather",0,32,33,167,8,42,3)

func film_camera() -> void:
	box(DARK,0,57,0,164,114,67,9)
	box(STEEL,0,103,0,167,24,68,5)
	box(GRIP,0,119,0,54,26,63,5)
	drum(DARK,57,0,115,128,16)
	disc(STEEL,0,53,42,45,23)
	disc(GRIP,0,53,71,41,45)
	disc("glass_blue",0,53,95,31,6)

func map_tube() -> void:
	drum(DARK,0,0,0,19,63)
	drum("cardboard",0,0,19,412,57)
	drum(RED,0,0,411,447,61)
	for y in [70,301]:
		drum(NAVY,0,0,y,y+22,60)
	rod(NAVY,Vector3(55,79,0),Vector3(96,193,0),8)
	rod(NAVY,Vector3(96,193,0),Vector3(55,311,0),8)
	ink("G04",Vector3(0,261,61),27,false,true)

func platform_stub() -> void:
	box(PAPER,0,2,0,154,4,73)
	box(PAINT,0,5,-27,154,2,16)
	ink("07.05   /   18",Vector3(0,7,7),15,true)
	for j in 6:
		box(DARK,56,5,-9+j*7,9,2,3)

# Heated refuge
func blanket_roll() -> void:
	disc(CLOTH,0,157,0,151,387,Vector3.RIGHT)
	for x in [-114,114]:
		disc(NAVY,x,157,0,157,38,Vector3.RIGHT)
		box(STEEL,x,229,138,53,42,14,4,Vector3(-29,0,0))
		box(NAVY,x,229,144,37,24,9,3,Vector3(-29,0,0))
	for s in [-1,1]:
		m.push_at(Vector3(194*s,157,0),Vector3(0,90*s,0))
		for r in [44,86,128]:
			arc("fabric_grey",Vector3.ZERO,r,5,335,18)
		m.pop()

func mess_tin() -> void:
	box("metal_olive",0,58,0,263,116,165,28)
	box(STEEL,0,117,0,273,19,177,9)
	box("metal_olive",0,134,0,267,28,172,12)
	box(DARK,0,102,87,36,65,14,5)
	for x in [-64,64]:
		box(STEEL,x,152,0,11,8,86,3)
	rod(STEEL,Vector3(-64,153,44),Vector3(64,153,44),6)

func camp_flask() -> void:
	drum(STEEL,0,0,0,34,64)
	drum(PAINT,0,0,34,279,63)
	drum(STEEL,0,0,279,301,65)
	drum(GRIP,0,0,301,308,54)
	drum(IVORY,0,0,308,382,59)
	box(GRIP,80,156,0,18,157,29,6)
	for y in [85,229]:
		box(GRIP,67,y,0,37,18,29,5)
	ink("F07",Vector3(0,172,66),26,false,true)

func enamel_cup() -> void:
	drum(IVORY,0,0,0,99,54)
	drum(PAINT,0,0,98,105,57)
	drum(DARK,0,0,104,107,49)
	arc(IVORY,Vector3(48,52,0),34,7,188,-94)

func ration_sleeve() -> void:
	box(CLOTH,0,24,0,204,48,119,14)
	box(PAPER,0,25,0,97,51,123,6)
	ink("BOREALIS\nRATIONS",Vector3(0,53,0),15,true)
	for x in [-99,99]:
		box(CLOTH,x,15,0,21,9,103,4)

# HELIX transfer hold
func cold_shipper() -> void:
	box(PAINT,0,131,0,439,262,312,27)
	box(GRIP,0,260,0,438,19,307,9)
	box(IVORY,0,302,0,451,77,322,17)
	handle(0,339,0,164,48)
	for s in [-1,1]:
		box(STEEL,159*s,252,162,44,99,22,6)
		box(DARK,159*s,231,175,31,52,11,4)
		box(GRIP,166*s,14,0,54,28,308,8)
		for j in 3:
			box(STEEL,158*s,31+j*9,154,33-j*7,3,4,0,Vector3(0,0,-7))
	box(IVORY,0,153,158,217,137,8,3)
	box(RED,0,124,163,212,47,4)
	ink("HELIX   /   C02",Vector3(0,185,164),23)
	ink("TRANSFER HOLD",Vector3(0,125,167),20,false,true)

func visor() -> void:
	# Curved open-backed shield and foam brow pad.
	m.push_at(Vector3(0,208,0),Vector3(-90,0,0))
	arc(NAVY,Vector3.ZERO,103,9)
	arc(IVORY,Vector3.ZERO,129,12,180,180)
	arc(GRIP,Vector3.ZERO,115,8,132,204)
	m.pop()
	for i in 18:
		var a := Vector3.BACK.rotated(Vector3.UP,deg_to_rad(i*10-90))
		var b := Vector3.BACK.rotated(Vector3.UP,deg_to_rad(i*10-80))
		m.quad("glass_blue",a*114,b*114,b*129+Vector3.UP*202,a*129+Vector3.UP*202,a+b)
	rod(IVORY,Vector3(0,208,125),Vector3(0,208,-109),9)
	for s in [-1,1]:
		disc(PAINT,131*s,207,0,24,20,Vector3.RIGHT)

func return_pouch() -> void:
	box(CLOTH,0,11,0,227,22,111,9)
	box(RED,-83,22,0,26,5,111)
	box(PAPER,20,24,0,137,6,63)
	ink("B2   /   RETURN",Vector3(20,29,0),14,true)

func rinse_bottle() -> void:
	drum(IVORY,0,0,0,187,55)
	m.tube(IVORY,Vector3(0,187,0),Vector3(0,214,0),54,24,24)
	drum(PAINT,0,0,214,242,27)
	drum(IVORY,0,0,242,297,7)
	rod(IVORY,Vector3(0,296,0),Vector3(-63,326,0),7)
	drum(PAINT,0,0,84,117,56)
	ink("RINSE",Vector3(0,101,58),14,false,true)

func seal_dispenser() -> void:
	box(DARK,0,16,0,146,32,194,8)
	disc(RED,0,85,-19,69,82,Vector3.RIGHT)
	for x in [-47,47]:
		box(STEEL,x,63,-19,12,82,43,6)
		disc(GRIP,x,85,-19,17,26,Vector3.RIGHT)
	box(STEEL,0,58,77,107,67,17,4)
	box(RED,0,116,43,76,5,132,1,Vector3(25,0,0))

# Triage intake
func oxygen_satchel() -> void:
	box(NAVY,0,147,0,398,294,277,47)
	box(NAVY,0,128,141,318,185,61,27)
	for x in [-133,133]:
		box(CLOTH,x,148,166,29,201,16,7)
		box(DARK,x,184,173,41,48,17,4)
		box(CLOTH,x,264,114,29,89,27,8,Vector3(-29,0,0))
	handle(0,289,0,154,51)
	box(PAPER,0,132,173,171,92,6)
	ink("F04    /    O2",Vector3(0,132,179),23)
	drum(STEEL,110,0,288,318,43)
	drum(BRASS,110,0,318,339,18)
	drum(RED,110,0,339,354,36)

func sling_roll() -> void:
	disc(PAPER,0,75,0,73,156,Vector3.RIGHT)
	for s in [-1,1]:
		disc(CLOTH,44*s,75,0,75,21,Vector3.RIGHT)
		disc(NAVY,79*s,75,0,23,6,Vector3.RIGHT)
		disc(DARK,82*s,75,0,16,3,Vector3.RIGHT)

func triage_pad() -> void:
	# A bound stack of tear-off tags with patient priority tabs.
	box(NAVY,0,14,0,185,28,211,6)
	box(PAPER,0,30,0,173,7,197,2)
	for i in 3:
		var x := -56+i*56
		box([RED,ORANGE,PAINT][i],x,35,66,50,3,49)
		for j in 4:
			box(DARK,x,35,j*18-30,39,2,2)
		drum(STEEL,x,-88,32,40,6)
	ink("F04   /   TRIAGE",Vector3(0,36,-57),16,true)

func mask_tin() -> void:
	box(IVORY,0,68,0,214,136,137,17)
	box(PAINT,0,138,0,221,27,146,9)
	box(GRIP,0,152,0,146,5,38,2)
	box(PAPER,0,169,0,122,34,17,7,Vector3(11,0,0))
	ink("MASKS",Vector3(0,72,71),24)

func tape_stack() -> void:
	for j in 3:
		drum([RED,IVORY,ORANGE][j],0,0,49*j,49*j+48,57)
		drum(CLOTH,0,0,49*j+47,49*j+49,33)
	drum(DARK,0,0,147,149,25)

# B1 shift lockers
func snow_boots() -> void:
	for s in [-1,1]:
		m.push_at(Vector3(91*s,0,0),Vector3(0,s*6,0))
		box(GRIP,0,26,0,146,44,302,19)
		for j in 7:
			box(DARK,0,9,-124+j*41,148,18,26,6)
		box("leather",0,84,0,139,97,286,39)
		box(NAVY,0,186,-57,128,218,157,24)
		box(GRIP,0,295,-57,138,44,168,17)
		box(CLOTH,0,315,-57,104,14,131,6)
		box(GRIP,0,322,-57,82,9,107,4)
		box(GRIP,0,77,128,129,62,52,22)
		for i in 5:
			box("fabric_grey",i*18-36,45,151,11,5+i,3,1,Vector3(0,0,18))
		for j in 5:
			for side in [-1,1]:
				rod(CLOTH,Vector3(-46,145+j*25,29),Vector3(46,145+j*25+side*22,29),4)
				disc(BRASS,side*46,145+j*25,23,8,15)
		m.pop()

func hard_hat() -> void:
	m.sphere(ORANGE,Vector3(0,17,5),Vector3(137,17,166),2)
	# Upper hemisphere with a separate raised longitudinal rib.
	for i in 8:
		var a := i*PI/16
		var b := (i+1)*PI/16
		m.tube(ORANGE,Vector3(0,22+sin(a)*139,-13),Vector3(0,22+sin(b)*139,-13),126*cos(a),maxf(.1,126*cos(b)),28,false)
	box(ORANGE,0,141,-14,47,48,123,17)
	box(IVORY,0,74,102,84,29,9,4,Vector3(-19,0,0))
	ink("B1   /   01",Vector3(0,74,111),14)

func goggles() -> void:
	box(NAVY,0,28,-34,172,56,71,18)
	box(GRIP,0,43,20,215,86,59,21)
	for x in [-49,49]:
		box("glass_blue",x,46,51,88,62,13,6)
		box(ORANGE,x,81,20,65,11,48,5)

func ear_defenders() -> void:
	arc(DARK,Vector3(0,94,0),97,12,180)
	arc(RED,Vector3(0,94,0),99,19,97,41)
	for s in [-1,1]:
		disc(RED,88*s,71,0,71,51,Vector3.RIGHT)
		disc(GRIP,55*s,71,0,68,29,Vector3.RIGHT)

func locker_token() -> void:
	drum(BRASS,0,0,0,9,43)
	drum(PAINT,0,0,9,13,36)
	ink("107",Vector3(0,15,0),22,true,true)
	m.push_at(Vector3(0,8,-49),Vector3(90,0,0))
	arc(STEEL,Vector3.ZERO,18,4)
	m.pop()
