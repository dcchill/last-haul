extends RefCounted
## Reuse the salvaged desks and their stock. Local +Z faces the customer,
## +X points to their right. Both existing desk banks offset 40 cm south.
const IRON := "pbr_steel_dark@aged"
const OAK := "pbr_wood_dark@aged"
const WHITE := "pbr_metal_painted_white@aged"
const BRUSHED := "pbr_stainless_brushed@aged"
const INK := "pbr_paper_ink"
const SLIP := "pbr_paper_offwhite"
const RED := "pbr_metal_painted_red@damaged"
const TRIM := {
	"Materials":"grey","ArmsDealer":"olive","RandomGoods":"red","FoodWest":"green",
	"Gunsmith":"blue","FoodEast":"beige","ApparelArmor":"grey","Medical":"white",
}
var bench: StaticBody3D
var parts: MeshKit
var paint: String
var hand: float

func install(root: Node3D) -> void:
	for shop in root.get_node("Shops").get_children():
		if not TRIM.has(String(shop.name)) or not shop.has_node("Furnishings/CounterStock"):
			continue
		var rect: Rect2 = shop.get_meta("footprint")
		hand = 1. if rect.position.x<8. else -1.
		parts = MeshKit.new()
		bench = StaticBody3D.new()
		bench.name = "ServiceJoinery"
		bench.position = Vector3(5.4 if hand>0 else 26.6,0,rect.get_center().y)
		bench.rotation.y = hand*PI/2.
		shop.add_child(bench)
		paint = "pbr_metal_painted_%s@aged" % TRIM[String(shop.name)]
		_apron()
		match String(shop.name):
			"Materials":
				_cutting_rack()
				_weigh(Vector3(.258,.7875,-.052),false)
				_register(Vector3(-.257,.7875,.121),"CUT  /  WEIGHT",["COPPER    2.5 kg","PLATE    11 kg","CABLE    7 m"],4.)
			"ArmsDealer":
				_issue_window()
				_register(Vector3(-.158,.841,.469),"ISSUE  /  RETURN",["CASE   07","SLING   13","CASE   12"],-3.)
			"RandomGoods":
				_salvage()
				_register(Vector3(-.119,.7875,.136),"REPAIRS",["LAMP    02","RADIO    04","KETTLE    01"],-8.)
			"FoodWest":
				_tray_slide()
			"Gunsmith":
				_repair(shop)
			"FoodEast":
				_provisions()
			"ApparelArmor":
				_hanging_rail()
				_tailor_rule()
			"Medical":
				_triage()
				_register(Vector3(.257,.7875,.137),"DISPENSARY",["GAUZE    12","TAPE    03","SALINE    02"],5.)
		var joinery := parts.build_instance(false)
		joinery.name = "Millwork"
		bench.add_child(joinery)
		for piece in bench.find_children("*","MeshInstance3D",true,false):
			piece.set_instance_shader_parameter("floor_y",0.)
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.visibility_range_end = 30.
			piece.visibility_range_end_margin = 4.

func _block(center: Vector3, size: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var hull := BoxShape3D.new()
	hull.size = size
	collider.shape = hull
	collider.position = center
	bench.add_child(collider)

func _task_light(at: Vector3, cool := false) -> void:
	var light := OmniLight3D.new()
	light.name = "ServiceLight"
	light.position = at
	light.light_color = Color(.86,.94,1.) if cool else Color(1.,.792,.516)
	light.light_energy = .92
	light.omni_range = 2.34
	light.distance_fade_enabled = true
	light.distance_fade_begin = 9.
	light.distance_fade_length = 4.
	bench.add_child(light)

func _swing_lamp(x: float,top: float,cool := false) -> void:
	# Cast base, pinned arm and belled reflector on the working end of the bench.
	var foot := Vector3(x,top,-.284)
	var elbow := foot+Vector3(.19,.454,0)
	var bulb := foot+Vector3(-.27,.781,.146)
	parts.cyl(IRON,foot+Vector3.UP*.023,.105,.046,20)
	for side in [-.022,.022]:
		var offset: Vector3 = Vector3.BACK*side
		parts.tube(IRON,foot+offset,elbow+offset,.0095)
		parts.tube(IRON,elbow+offset,bulb+offset,.0095)
	parts.cyl(paint,elbow,.034,.07,14,Vector3.BACK)
	parts.tube(paint,bulb,bulb-Vector3.UP*.125,.051,.147,24)
	parts.cyl("light_warm",bulb-Vector3.UP*.127,.135,.005,24)
	_task_light(bulb-Vector3.UP*.236,cool)

func _stock(key: String,x: float,y: float,z: float,yaw := 0.) -> void:
	var stock := Props.place(bench,key,Vector3(x,y,z),yaw,false)
	PbrRemat.apply(stock,"aged")

func _apron() -> void:
	var x := -.4*hand
	# Protect the open knee well from trolleys on the public side.
	parts.box(paint,Vector3(x,.424,.478),Vector3(1.948,.633,.032),.006)
	parts.box(IRON,Vector3(x,.134,.502),Vector3(1.964,.073,.035),.005)
	parts.box(OAK,Vector3(x,.747,.488),Vector3(2.015,.064,.084),.01)
	for col in [-.91,0.,.91]:
		parts.box(IRON,Vector3(x+col,.432,.501),Vector3(.029,.532,.017),.003)
		for y in [.21,.67]:
			parts.cyl(IRON,Vector3(x+col,y,.512),.012,.012,6,Vector3.BACK)

func _print(at: Vector3, text: String, size: float, pitch := 0.) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 48
	label.pixel_size = size / 48.
	label.outline_size = 0
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.modulate = Color("352a24")
	label.shaded = true
	label.visibility_range_end = 5.
	label.transform = parts.xform * Transform3D(Basis(Vector3.RIGHT,pitch),at)
	bench.add_child(label)

func _register(at: Vector3, title: String, entries: Array, angle: float) -> void:
	# Carbon copy pad and the last counterfoil are fastened to a salvaged
	# backing plate. The pencil slot stays on the customer's right.
	parts.push_at(at,Vector3(0,angle,0))
	parts.box(OAK,Vector3.UP*.007,Vector3(.275,.014,.194),.005)
	parts.box("pbr_paper_kraft",Vector3.UP*.019,Vector3(.256,.013,.173),.002)
	parts.box(SLIP,Vector3.UP*.027,Vector3(.252,.004,.172),.001)
	parts.cyl(IRON,Vector3(-.116,.035,0),.006,.146,12,Vector3.BACK)
	for s: int in [-1,1]:
		parts.box(BRUSHED,Vector3(-.116,.031,.057*s),Vector3(.023,.008,.019),.002)
	_print(Vector3(-.014,.031,-.062),title,.016,-PI*.5)
	for i in 5:
		var z := .064-i*.024
		parts.box(INK,Vector3(.01,.03,z),Vector3(.208,.001,.0012))
		if i>1:
			_print(Vector3(-.028,.031,z-.011),entries[4-i],.013,-PI*.5)
			parts.tube(RED,Vector3(.072,.030,z-.012),Vector3(.078,.030,z-.008),.0014,-1,6)
			parts.tube(RED,Vector3(.078,.030,z-.008),Vector3(.089,.030,z-.018),.0014,-1,6)
	for z: float in [-.051,.051]:
		parts.box(IRON,Vector3(.154,.005,z),Vector3(.044,.01,.015),.002)
	parts.tube("pbr_metal_painted_yellow@aged",Vector3(.154,.015,.075),Vector3(.154,.015,-.061),.005,-1,6)
	parts.tube(OAK,Vector3(.154,.015,-.061),Vector3(.154,.015,-.075),.005,.001,6)
	parts.pop()

func _weigh(at: Vector3, food: bool) -> void:
	# Top-loading scale with an unpowered, customer-facing dial. Rubber
	# isolators, cast tapered foot, sprung plunger, stamped tray and bezel.
	parts.push_at(at)
	var shell := WHITE if food else paint
	for x: float in [-.117,.117]:
		for z: float in [-.116,.116]:
			parts.cyl("pbr_rubber_black",Vector3(x,.008,z),.022,.016,12)
	parts.box(shell,Vector3(0,.033,0),Vector3(.319,.034,.318),.009)
	parts.tube(shell,Vector3(0,.05,0),Vector3(0,.197,0),.144,.082,32)
	parts.cyl(IRON,Vector3(0,.198,0),.123,.221,40,Vector3.BACK)
	parts.cyl(shell,Vector3(0,.198,.025),.139,.198,40,Vector3.BACK)
	parts.cyl(BRUSHED,Vector3(0,.198,.126),.14,.021,40,Vector3.BACK)
	parts.cyl(SLIP,Vector3(0,.198,.137),.128,.009,40,Vector3.BACK)
	var pivot := Vector3(0,.198,.145)
	for i in 51:
		var a := (i-25)*5.6
		var r := Vector3.UP.rotated(Vector3.BACK,deg_to_rad(a))
		parts.box(INK,pivot+r*.113,Vector3(.0025,.016 if i%5==0 else .008,.002),0,Vector3(0,0,a))
		if i%10==0:
			_print(pivot+r*.09,str((5-i/10)*(1 if food else 5)),.017)
	_print(pivot-Vector3.UP*.05,"kg",.018)
	parts.tube(RED,pivot+Vector3(.018,.018,.005),pivot+Vector3(-.07,-.084,.005),.006,.0015,8)
	parts.cyl(IRON,pivot+Vector3.BACK*.006,.011,.012,14,Vector3.BACK)
	parts.cyl(BRUSHED,Vector3(0,.355,0),.029,.105,18)
	parts.cyl(IRON,Vector3(0,.355,0),.053,.019,24)
	parts.box(IRON,Vector3(0,.406,0),Vector3(.238,.024,.185),.006)
	if food:
		parts.tube(BRUSHED,Vector3(0,.418,0),Vector3(0,.477,0),.135,.211,40,false)
		parts.cyl(BRUSHED,Vector3(0,.419,0),.136,.009,40)
		for i in 40:
			var a := Vector3.RIGHT.rotated(Vector3.UP,(i+.5)*TAU/40)
			var b := a.rotated(Vector3.UP,TAU/40)
			var high := Vector3.UP*.477
			var low := Vector3.UP*.422
			# Form the inside of the pan with inward-facing steel.
			parts.quad(BRUSHED,high+a*.206,high+b*.206,low+b*.132,low+a*.132,Vector3.UP-a)
			parts.tube(WHITE,high+a*.209,high+b*.209,.005,-1,8,false)
	else:
		parts.box(BRUSHED,Vector3(0,.427,0),Vector3(.391,.018,.345),.004)
		for s: int in [-1,1]:
			parts.box(IRON,Vector3(.19*s,.448,0),Vector3(.011,.041,.341),.004)
	parts.pop()

func _tailor_rule() -> void:
	# The tailoring rule follows the edge of the desk, clear of both bags.
	parts.box("pbr_steel_brass@aged",Vector3(.4,.79,.433),Vector3(1.945,.005,.051),.002)
	for i in 191:
		var x := -.55+i*.01
		var a := Vector3(x,.793,.411)
		var depth := Vector3.BACK*(.023 if i%10==0 else .009)
		var b := a+Vector3.RIGHT*.0015
		parts.quad(INK,a,b,b+depth,a+depth,Vector3.UP)
	for i in 10:
		_print(Vector3(-.55+i*.2,.795,.448),str(i*20),.013,-PI*.5)

# A bolted angle frame with two shelves and a rolled front lip.
func _rack(x: float,z: float,width: float,depth: float,top: float,finish: String) -> void:
	var size := Vector3(width,.056,depth)
	for u in [-1.,1.]:
		for v in [-1.,1.]:
			var foot := Vector3(x+u*(width*.5-.06),0,z+v*(depth*.5-.06))
			parts.box(IRON,foot+Vector3.UP*top*.5,Vector3(.046,top-.025,.046),.004)
			parts.box(IRON,foot+Vector3.UP*.014,Vector3(.093,.028,.093),.004)
	for y in [.177,top]:
		parts.box(finish,Vector3(x,y-.028,z),size,.006)
		parts.box(paint,Vector3(x,y-.042,z+depth*.5),Vector3(width,.083,.019),.004)
	_block(Vector3(x,top*.5,z),Vector3(width,top,depth))

func _cutting_rack() -> void:
	# Short stock bins leave the right-hand end clear for the narrow bay.
	_rack(-1.076,-.948,.57,.92,.918,OAK)
	for i in 3:
		for j in 3:
			var foot := Vector3(-1.239+i*.158,.918,-1.148+j*.193)
			var tip := foot+Vector3.UP*(.48+.107*((2*i+j)%4))
			parts.tube(IRON,foot,tip,.047,-1.,14)
			parts.tube(paint,tip-Vector3.UP*.083,tip,.053,-1.,14)
	for v in [-.31,.31]:
		parts.box(OAK,Vector3(-1.078,1.041,-.95+v),Vector3(.56,.244,.02),.004)
	for u in [-.266,.266]:
		parts.box(OAK,Vector3(-1.078+u,1.041,-.95),Vector3(.026,.244,.615),.004)
	_block(Vector3(-1.078,1.19,-.95),Vector3(.55,.54,.62))

func _issue_window() -> void:
	_rack(1.041,0,.88,.86,.793,IRON)
	_stock("ammo_box",1.03,.793,.07,12.)
	_stock("ammo_box",1.05,.177,0,-8.)
	for s in [-1.,1.]:
		for x in [.51,1.346]:
			parts.box(IRON,Vector3(s*x,1.611,.361),Vector3(.061,1.642,.064),.005)
			parts.box(paint,Vector3(s*x,.811,.361),Vector3(.11,.043,.146),.005)
		for i in 6:
			var x: float = s*(.634+.118*i)
			parts.tube(IRON,Vector3(x,.822,.359),Vector3(x,2.325,.359),.011)
		for y in [.861,1.482,2.247]:
			parts.box(paint,Vector3(.928*s,y,.375),Vector3(.848,.036,.034),.004)
		_block(Vector3(.928*s,1.579,.36),Vector3(.893,1.575,.064))
	parts.box(paint,Vector3(0,2.294,.358),Vector3(2.807,.219,.157),.012)
	parts.box(IRON,Vector3(0,2.183,.359),Vector3(2.818,.033,.17),.003)
	parts.box("light_warm",Vector3(0,2.154,.36),Vector3(.739,.031,.064),.008)
	_task_light(Vector3(0,2.013,.138))
	parts.box(OAK,Vector3(0,.813,.476),Vector3(.986,.056,.31),.009)
	# The middle metre stays open between the interaction and staff markers.

func _salvage() -> void:
	_rack(.9,.001,.584,.79,1.005,OAK)
	var radio := KitLib.instance("portable_radio",{"solid":false,"wear":"aged","lights":false})
	radio.position = Vector3(.908,1.005,.096)
	radio.rotation_degrees.y = -23.
	bench.add_child(radio)
	_stock("tool_box",.897,.177,-.023,8.)
	for z in [-.305,.307]:
		parts.box(IRON,Vector3(1.147,1.363,z),Vector3(.038,.784,.041),.006)
		parts.tube(IRON,Vector3(1.147,1.342,z),Vector3(.859,1.705,z),.013)
	parts.box(OAK,Vector3(.897,1.727,.013),Vector3(.573,.047,.71),.007)
	_stock("tool_box",.907,1.751,.007,8.)
	_block(Vector3(.896,1.369,.002),Vector3(.574,.733,.71))

func _tray_slide() -> void:
	# Twin supports carry the hot pass and the tray runners, leaving a clear
	# line from the customer's eye to the trader above the dishes.
	for x in [-1.274,.518]:
		parts.tube(IRON,Vector3(x,.773,.398),Vector3(x,2.024,.398),.024,-1.,12)
		parts.tube(IRON,Vector3(x,.577,.502),Vector3(x,.775,.762),.024)
		parts.box(IRON,Vector3(x,.781,.637),Vector3(.05,.043,.343),.005)
	for z in [.557,.664,.77]:
		parts.tube(WHITE,Vector3(-1.336,.819,z),Vector3(.58,.819,z),.021,-1.,12)
	parts.box(paint,Vector3(-.383,2.045,.184),Vector3(2.024,.134,.637),.022)
	parts.box(WHITE,Vector3(-.383,1.975,.19),Vector3(1.99,.023,.582),.005)
	parts.box("light_warm",Vector3(-.383,1.953,.15),Vector3(1.42,.032,.081),.009)
	_task_light(Vector3(-.383,1.83,.15))
	_block(Vector3(-.38,.77,.645),Vector3(1.92,.132,.31))
	_block(Vector3(-.38,2.043,.19),Vector3(2.024,.136,.639))

func _repair(shop: Node) -> void:
	# Keep the long case on the original desktop and clear of the higher
	# vise bench. The old case and toolbox overlapped at their corners.
	var case_node := shop.get_node_or_null("Clutter/weapon_case") as Node3D
	if case_node:
		case_node.position.z += .10
		shop.get_node("Furnishings/CounterStock").position.z += .17
	_rack(1.486,-.017,1.73,.878,.922,OAK)
	_swing_lamp(1.333,.922)
	_stock("tool_box",1.971,.922,-.04,-18.)
	_stock("tool_box",1.131,.177,-.074,8.)
	# Fixed jaw, moving jaw, iron spindle and sliding crossbar.
	parts.cyl(IRON,Vector3(1.043,.967,.164),.144,.09,16)
	parts.box(paint,Vector3(1.043,1.056,.238),Vector3(.196,.116,.443),.017)
	for z in [.148,.376]:
		parts.box(paint,Vector3(1.043,1.147,z),Vector3(.203,.142,.073),.009)
		parts.box(IRON,Vector3(1.043,1.216,z),Vector3(.232,.044,.075),.004)
	parts.cyl(IRON,Vector3(1.043,1.067,.469),.032,.209,16,Vector3.BACK)
	parts.tube(IRON,Vector3(.979,.927,.549),Vector3(1.114,1.221,.549),.012)
	_block(Vector3(1.046,1.077,.249),Vector3(.254,.312,.434))

func _provisions() -> void:
	_rack(-1.236,-.107,1.222,.741,.958,OAK)
	for x in [-1.526,-.956]:
		_stock("food_box",x,.177,-.105)
	_stock("food_box",-1.526,.958,-.153,-5.)
	_weigh(Vector3(-.964,.958,-.113),true)
	# Repacking shelf, boxed against the back edge to retain loose tins.
	parts.box(OAK,Vector3(-1.237,1.072,-.461),Vector3(1.23,.234,.042),.006)
	for x in [-1.79,-.686]:
		parts.box(OAK,Vector3(x,1.072,-.106),Vector3(.046,.234,.71),.006)

func _hanging_rail() -> void:
	_rack(-1.472,-.321,1.691,.66,.56,OAK)
	for x in [-2.226,-.719]:
		parts.tube(IRON,Vector3(x,.56,-.339),Vector3(x,2.125,-.339),.026,-1.,14)
		parts.cyl(paint,Vector3(x,.589,-.339),.068,.049,14)
	parts.tube(IRON,Vector3(-2.28,2.106,-.339),Vector3(-.664,2.106,-.339),.026,-1.,14)
	var height := (Props.entry("backpack").mesh as Mesh).get_aabb().end.y
	for x in [-1.97,-1.493,-1.033]:
		parts.tube(IRON,Vector3(x,2.12,-.342),Vector3(x,1.833,-.337),.011)
		parts.tube(OAK,Vector3(x-.159,1.797,-.337),Vector3(x+.159,1.797,-.337),.024)
		parts.tube(IRON,Vector3(x,1.85,-.337),Vector3(x,1.798,-.337),.022)
		_stock("backpack",x,1.806-height,-.315,8. if x< -1.7 else -6.)
	_block(Vector3(-1.47,1.33,-.335),Vector3(1.558,1.58,.492))

func _triage() -> void:
	_rack(-1.616,-.066,1.998,.727,.916,WHITE)
	_swing_lamp(-.963,.916,true)
	_stock("medical_case",-1.953,.916,-.094,-16.)
	_stock("medical_case",-1.433,.177,-.146)
	# Glazed upper light and washable lower partition between the desk and beds.
	for z in [.307,-1.004,-2.317]:
		parts.box(WHITE,Vector3(1.718,1.08,z),Vector3(.063,2.16,.061),.006)
		parts.box(IRON,Vector3(1.718,.021,z),Vector3(.154,.042,.154),.005)
	for z in [-.348,-1.66]:
		parts.box("pbr_metal_painted_green@aged",Vector3(1.718,.87,z),Vector3(.044,1.524,1.26),.006)
		parts.box("pbr_glass_smoked@dirty",Vector3(1.718,1.873,z),Vector3(.011,.46,1.265))
	for y in [.104,1.638,2.11]:
		parts.box(WHITE,Vector3(1.718,y,-1.006),Vector3(.059,.049,2.637),.005)
	_block(Vector3(1.718,1.072,-1.006),Vector3(.066,2.144,2.667))
