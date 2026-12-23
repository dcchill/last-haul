extends RefCounted
## Tabletop details are separate from the searchable mesh so a drawer swap
## cannot displace a lamp or change the size of the interaction volume.
var cache := {}
# A work surface belongs to its room. Never key equipment off the random
# contents of a cabinet or the order in which the map emits furniture.
const STATIONS := {
	"cold_store/Office/Desk0":"Freight dispatch",
	"cold_store/Office/Desk1":"Receiving",
	"cold_store/Cage/Desk4":"Cage register",
	"cold_store/Manager/Desk5":"Shift accounts",
	"boat_shed/Office/Desk0":"Boat repairs",
	"gulf_lodge/Office/Desk4":"Room service",
	"gulf_lodge/Room1/Desk3":"Guest",
}
const INK := "pbr_paper_ink"
const STOCK := "pbr_paper_offwhite@aged"
const PRESS := "pbr_metal_painted_blue@aged"
const CLIP := "pbr_stainless_brushed@aged"
const EDGE := "pbr_steel_dark@aged"
const OAK := "pbr_wood_dark@aged"
const CARD := "pbr_paper_kraft"

var buildings := preload("res://scripts/world/terrain/blackwater_buildings.gd").new()

func doors(zone: ZoneOutdoor) -> void:
	buildings.doors(zone)

func dress(zone: ZoneOutdoor) -> void:
	buildings.fit(zone)
	for item in zone.find_children("*","Node3D",true,false):
		if not (item is MapFurniture or item is MapContainer or item is MapProp):
			continue
		var kind: String = item.kind
		if kind not in ["desk","nightstand","coffee_table"] or item.building() == null:
			continue
		var host: MapBuilding = item.building()
		var anchor: Transform3D = item.host_xform(zone)
		var node := Node3D.new()
		host.add_child(node)
		node.transform = anchor
		var office := kind == "desk"
		var marina := String(host.name).contains("Marina")
		var ranger := String(host.name).contains("Ranger")
		var variant := "dispatch" if office and (marina or ranger) else kind
		if kind=="coffee_table" and item.get_parent().name=="Manager":
			variant = "ledger"
		if variant=="desk":
			var location := "%s/%s/%s" % [host.scene_file_path.get_file().get_basename(),item.get_parent().name,item.name]
			var station: String = STATIONS.get(location,"")
			if station!="":
				node.name = "Worktop_"+station.to_snake_case()
				var kit := MeshKit.new()
				_worktop(kit,node,station)
				_show(node,_finish(kit),21.)
				continue
		if not cache.has(variant):
			var mk := MeshKit.new()
			if office:
				_desk(mk,variant == "dispatch")
			else:
				mk.push_at(Vector3(0.095,0.565,-0.04) if kind == "nightstand" else Vector3(0.36,0.426,0.08))
				_mug(mk)
				mk.pop()
				if kind == "nightstand":
					_book(mk,Vector3(-0.085,0.565,0),-12)
				elif variant=="ledger":
					_book(mk,Vector3(-.22,.426,.03),14)
			cache[variant] = _finish(mk)
		_show(node,cache[variant],32)
		if variant == "dispatch":
			_label(node,Vector3(-0.408,0.912,-0.035),"VHF    16    /    156.80",0.013,Color("ffc781"))
			_label(node,Vector3(0.085,0.788,0.088),"BLACKWATER   /   BERTH LOG" if marina else "HELIX   /   PATIENT TRANSFER",0.011,Color("342a22"),-90)
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(0.31,1.177,0.015)
			lamp.light_color = Color("ffd19a")
			lamp.light_energy = 1.04
			lamp.omni_range = 1.72
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 16
			lamp.distance_fade_length = 8
			node.add_child(lamp)
	for pier in zone.get_node("Structures").get_children():
		if String(pier.name).begins_with("Footbridge") or "Dock" in String(pier.name) or pier.name in [&"AirboatLanding",&"MarinaPier"]:
			_moorings(pier)
	_front(zone.get_node("Buildings/Northwest/Bait & Tackle Marina Store"),false)
	_front(zone.get_node("Buildings/South/Wildlife Ranger Station"),true)

func _finish(mk: MeshKit) -> ArrayMesh:
	var mesh := mk.build()
	PbrRemat.dress_prop(mesh,"")
	return mesh

func _show(parent: Node3D, mesh: ArrayMesh, distance: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	DistanceFade.settle(mi,distance,5.0)
	parent.add_child(mi)

func _label(parent: Node3D, at: Vector3, title: String, height: float, ink: Color, pitch := 0.0) -> Label3D:
	var label := Label3D.new()
	label.text = title
	label.font_size = 64
	label.pixel_size = height/64.0
	label.outline_size = 0
	label.modulate = ink
	label.shaded = true
	label.position = at
	label.rotation_degrees.x = pitch
	label.visibility_range_end = 12.0 if height < 0.05 else 40.0
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)
	return label

func _mug(m: MeshKit) -> void:
	m.tube("metal_white",Vector3.ZERO,Vector3.UP*0.094,0.036,0.044,24,false)
	m.cyl("metal_blue",Vector3.UP*0.094,0.045,0.004,24)
	m.cyl("wood_dark",Vector3.UP*0.096,0.041,0.002,24)
	var last := Vector3(0.036,0.08,0)
	for i in 12:
		var a := PI*(i+1)/12
		var p := Vector3(0.037+0.031*sin(a),0.05+0.03*cos(a),0)
		m.tube("metal_blue",last,p,0.005)
		last = p

func _book(m: MeshKit, pos: Vector3, angle: float) -> void:
	m.push_at(pos,Vector3(0,angle,0))
	m.box("paper",Vector3.UP*0.016,Vector3(0.157,0.027,0.226),0.002)
	for y in [0.002,0.031]:
		m.box("metal_olive",Vector3.UP*y,Vector3(0.166,0.004,0.23),0.001)
	m.box("paper",Vector3(0,0.034,-0.042),Vector3(0.105,0.001,0.053))
	m.box("rubber",Vector3(-0.081,0.016,0),Vector3(0.009,0.032,0.23),0.004)
	m.pop()

func _worktop(m: MeshKit, node: Node3D, station: String) -> void:
	# Preserve the 1.4 x .70 m top and the paper already on the left.
	# Drawer gaps and card frames surround the existing pulls.
	for i in 3:
		var y := .6-.22*i
		m.box(EDGE,Vector3(.5,y-.018,.332),Vector3(.376,.206,.005),.002)
		m.box(PRESS,Vector3(.5,y-.018,.336),Vector3(.366,.197,.006),.002)
		for s: int in [-1,1]:
			m.box(CLIP,Vector3(.5+.055*s,y,.346),Vector3(.014,.019,.021),.003)
		m.box(CLIP,Vector3(.5,y,.361),Vector3(.126,.015,.012),.004)
		m.box(EDGE,Vector3(.5,y-.066,.341),Vector3(.101,.042,.006),.003)
		m.box(CARD,Vector3(.5,y-.066,.345),Vector3(.092,.034,.003))
	var guest := station=="Guest"
	var cargo := station in ["Freight dispatch","Receiving"]
	var keys := station in ["Room service","Cage register"]
	m.push_at(Vector3.UP*.76)
	if guest:
		_book(m,Vector3(.267,0,.08),-7)
		m.push_at(Vector3(-.462,0,-.148))
		_mug(m)
		m.pop()
	else:
		_manifest(m,station=="Receiving")
		_label(node,Vector3(.188,.793,.075),station.to_upper(),.014,Color("2d342e"),-90.)
		if cargo or keys:
			_backboard(m,node,station,keys)
		else:
			_in_tray(m)
	if station in ["Freight dispatch","Boat repairs","Room service","Guest"]:
		_reading_light(m,node,guest)
	else:
		_book(m,Vector3(.522,0,-.013),9.)
		m.push_at(Vector3(.47,0,.204))
		_mug(m)
		m.pop()
	m.pop()

func _manifest(m: MeshKit, duplicate: bool) -> void:
	m.push_at(Vector3(.188,0,.166))
	m.box(OAK,Vector3.UP*.009,Vector3(.228,.018,.316),.005)
	m.box(STOCK,Vector3.UP*.023,Vector3(.212,.010,.297),.001)
	m.box(CLIP,Vector3(0,.031,-.137),Vector3(.091,.016,.034),.004)
	for j in 8:
		var z := -.05+j*.024
		m.box(INK,Vector3(0,.029,z),Vector3(.19,.001,.001))
		if j<5:
			m.box(PRESS,Vector3(-.056,.029,z-.01),Vector3(.056+.006*(j%4),.001,.003),0,Vector3(0,j*1.3-3,0))
	if duplicate:
		m.box(CARD,Vector3(.053,.031,.074),Vector3(.094,.004,.047),.001,Vector3(0,-9.,0))
	m.pop()
	m.tube("metal_yellow",Vector3(.359,.006,.11),Vector3(.337,.006,.263),.005)
	m.tube(OAK,Vector3(.337,.006,.263),Vector3(.335,.006,.275),.005,.001)

func _backboard(m: MeshKit, node: Node3D, station: String, keys: bool) -> void:
	# Independent feet support the relief office rack even in the middle
	# of the occupied lodge office. No bracket depends on a nearby wall.
	var wood := station=="Room service"
	var frame := OAK if wood else PRESS
	m.push_at(Vector3(-.159,0,-.304))
	for x: float in [-.411,.411]:
		m.box(EDGE,Vector3(x,.008,.08),Vector3(.071,.016,.221),.003)
		m.box(frame,Vector3(x,.399,0),Vector3(.042,.793,.041),.005)
		m.tube(CLIP,Vector3(x,.015,.158),Vector3(x,.196,.014),.009)
	m.box(frame,Vector3(0,.458,0),Vector3(.856,.672,.029),.006)
	m.box(CARD if not keys else EDGE,Vector3(0,.45,.017),Vector3(.784,.591,.011),.004)
	m.box(frame,Vector3(0,.762,.036),Vector3(.847,.076,.047),.006)
	_label(node,Vector3(-.159,1.522,-.241),station.to_upper(),.031,Color("e1d9bd"))
	if keys:
		for row in 2:
			var y := .607-.276*row
			m.box(frame,Vector3(0,y,.034),Vector3(.78,.052,.026),.005)
			for i in 5:
				var p := Vector3((i-2)*.15,y,.049)
				m.cyl(CLIP,p+Vector3.BACK*.024,.006,.055,10,Vector3.BACK)
				m.cyl(CLIP,p+Vector3(0,.006,.048),.006,.018,10)
				if i==row+int(wood) or i==3:
					continue
				m.push_at(p+Vector3(0,-.017,.029),Vector3(0,0,i*2-6))
				for j in 14:
					var a := Vector3.UP.rotated(Vector3.BACK,j*TAU/14)*.023
					m.tube(CLIP,a,a.rotated(Vector3.BACK,TAU/14),.002,-1,6,false)
				m.box("pbr_metal_painted_green@damaged" if wood else PRESS,Vector3(0,-.065,0),Vector3(.052,.089,.012),.005)
				m.cyl(CLIP,Vector3(0,-.03,.005),.006,.006,10,Vector3.BACK)
				m.box(STOCK,Vector3(0,-.067,.007),Vector3(.038,.02,.002))
				var number := "%02d"%(i+row*5+1)
				var tag := _label(node,m.xform*Vector3(0,-.067,.01),number,.014,Color("231e18"))
				tag.basis = m.xform.basis
				tag.visibility_range_end = 3.
				m.pop()
	else:
		var headers := ["DOCK  02","RECEIVED","DAMAGE"] if station=="Receiving" else ["LOAD  01","LOAD  03","ON HOLD"]
		for i in 3:
			var p := Vector3(-.247+.247*i,.504-i*.051,.026)
			m.push_at(p,Vector3(0,0,i*3.-4.))
			m.box(STOCK,Vector3.ZERO,Vector3(.214,.307,.004))
			m.box(PRESS,Vector3(0,.094,.004),Vector3(.179,.022,.003))
			var form := _label(node,m.xform*Vector3(0,.094,.008),headers[i],.014,Color("ede7d4"))
			form.basis = m.xform.basis
			form.visibility_range_end = 4.
			for j in 8:
				var y := .052-j*.021
				m.box(INK,Vector3(0,y,.004),Vector3(.177,.0018,.003))
				if j<7-i*2:
					m.box(PRESS,Vector3(-.049,y+.009,.004),Vector3(.057+.016*((i+j)%2),.0038,.003),0,Vector3(0,0,j-4))
					m.box(INK,Vector3(.064,y+.01,.004),Vector3(.021,.004,.003))
			m.cyl("metal_red",Vector3(0,.129,.008),.009,.018,10,Vector3.BACK)
			m.pop()
		m.box(frame,Vector3(0,.145,.068),Vector3(.804,.021,.134),.003)
		m.box(frame,Vector3(0,.15,.133),Vector3(.804,.049,.012),.003)
		_label(node,Vector3(-.159,.91,-.162),
			"PIER  02        /        06.10      07.45      09.20" if station=="Receiving" else "LOADING        /        01      03      HOLD",.019,Color("f1ead8"))
	m.pop()

func _in_tray(m: MeshKit) -> void:
	m.push_at(Vector3(-.532,0,-.066))
	for s: int in [-1,1]:
		for end: int in [-1,1]:
			m.cyl(EDGE,Vector3(.129*s,.124,end*.152),.009,.248,12)
	for tier in 3:
		var p := Vector3.UP*(.024+tier*.102)
		m.box(PRESS,p,Vector3(.277,.014,.345),.003)
		for side: int in [-1,1]:
			m.box(PRESS,p+Vector3(.134*side,.026,0),Vector3(.009,.054,.341),.003)
		m.box(PRESS,p+Vector3(0,.026,-.169),Vector3(.268,.054,.01),.003)
		m.cyl(CLIP,p+Vector3.BACK*.171,.006,.271,12,Vector3.RIGHT)
		if tier!=1:
			m.box(CARD,p+Vector3(0,.016,.014),Vector3(.237,.018,.292),.002)
			m.box(STOCK,p+Vector3(.006,.032,.025),Vector3(.215,.014,.302),.001,Vector3(0,2.,0))
	m.pop()

func _reading_light(m: MeshKit, node: Node3D, guest: bool) -> void:
	# A rechargeable desk light. The handled switch and shade rim expose
	# brass while oxidation stays around the shaded pivot and base seam.
	var paint := "pbr_metal_painted_beige@aged" if guest else "pbr_metal_painted_green@aged"
	var base := Vector3(.533,0,-.11)
	var hinge := base+Vector3(.017,.294,-.01)
	var tip := Vector3(.35,.477,.043)
	m.cyl(EDGE,base+Vector3.UP*.009,.102,.018,32)
	m.tube(paint,base+Vector3.UP*.018,base+Vector3.UP*.057,.103,.08,32)
	m.cyl("pbr_steel_brass",base+Vector3(.041,.061,.023),.014,.018,14)
	m.cyl(CLIP,hinge,.024,.068,16,Vector3.RIGHT)
	for side: int in [-1,1]:
		var shift := Vector3.RIGHT*.021*side
		m.tube(EDGE,base+shift+Vector3.UP*.054,hinge+shift,.008,-1,12)
		m.tube(paint,hinge+shift,tip+shift,.009,-1,12)
	m.tube(paint,tip+Vector3.UP*.021,tip-Vector3.UP*.092,.038,.115,32)
	m.cyl("pbr_steel_brass",tip-Vector3.UP*.092,.117,.011,32)
	m.cyl("light_warm",tip-Vector3.UP*.099,.109,.008,32)
	var lamp := OmniLight3D.new()
	lamp.position = tip+Vector3.UP*.581
	lamp.light_color = Color("ffd095")
	lamp.light_energy = .72
	lamp.omni_range = 1.67
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 9.
	lamp.distance_fade_length = 4.
	node.add_child(lamp)

func _desk(m: MeshKit, dispatch: bool) -> void:
	m.push_at(Vector3.UP*0.766)
	m.push_at(Vector3(0.51,0,0.162))
	_mug(m)
	m.pop()
	m.box("wood_dark",Vector3(0.085,0.007,0.202),Vector3(0.25,0.012,0.29),0.004)
	m.box("paper",Vector3(0.085,0.016,0.2),Vector3(0.235,0.006,0.277))
	m.box("steel",Vector3(0.085,0.021,0.063),Vector3(0.083,0.008,0.022),0.002)
	for j in 9:
		m.box("metal_blue",Vector3(0.085,0.02,0.12+j*0.024),Vector3(0.205,0.001,0.0014))
		if j < 6:
			m.box("rubber",Vector3(0.015+j*0.004,0.021,0.114+j*0.024),Vector3(0.042+0.017*(j%3),0.001,0.003),0,Vector3(0,j-3,0))
	m.tube("metal_yellow",Vector3(0.28,0.006,0.13),Vector3(0.24,0.006,0.298),0.005)
	m.tube("wood",Vector3(0.24,0.006,0.298),Vector3(0.237,0.006,0.31),0.005,0.001)
	if not dispatch:
		_book(m,Vector3(0.347,0,-0.16),8.0)
		m.pop()
		return
	# Rolled enamel shade, twin links, pinned elbows and power lead.
	m.cyl("metal_olive",Vector3(0.49,0.014,-0.175),0.112,0.028,24)
	var joints := [Vector3(0.49,0.028,-0.175),Vector3(0.55,0.395,-0.22),Vector3(0.31,0.58,0.015)]
	for i in 3:
		m.cyl("steel",joints[i],0.021,0.072,16,Vector3.RIGHT)
		if i:
			for s in [-0.021,0.021]:
				m.tube("metal_olive",joints[i-1]+Vector3.RIGHT*s,joints[i]+Vector3.RIGHT*s,0.008)
	m.tube("metal_olive",joints[2],joints[2]-Vector3.UP*0.117,0.037,0.12,32)
	m.cyl("steel",joints[2]-Vector3.UP*0.117,0.122,0.008,32)
	m.cyl("light_warm",joints[2]-Vector3.UP*0.122,0.114,0.004,32)
	m.tube("rubber",joints[0],Vector3(0.59,0.006,-0.335),0.005)
	# Salt-stained marine receiver and coiled push-to-talk lead.
	m.push_at(Vector3(-0.414,0,-0.17))
	m.box("metal_black",Vector3(0,0.099,0),Vector3(0.428,0.198,0.24),0.014)
	m.box("steel_dark",Vector3(0,0.102,0.12),Vector3(0.401,0.17,0.018),0.005)
	m.box("rubber",Vector3(0.006,0.146,0.13),Vector3(0.19,0.043,0.007))
	for j in 10:
		m.box("rubber",Vector3(-0.147,0.049+j*0.012,0.131),Vector3(0.074,0.006,0.005))
	for j in 5:
		var at := Vector3(-0.068+j*0.055,0.074,0.145)
		m.cyl("rubber",at,0.022,0.035,18,Vector3.BACK)
		m.cyl("steel",at+Vector3.BACK*0.018,0.017,0.003,18,Vector3.BACK)
		m.box("paint_white",at+Vector3(0,0.01,0.021),Vector3(0.002,0.01,0.003))
	for j in 4:
		m.cyl("light_amber" if j == 1 else "rubber",Vector3(0.118+j*0.02,0.145,0.134),0.005,0.009,10,Vector3.BACK)
	m.tube("steel",Vector3(-0.17,0.19,-0.082),Vector3(-0.207,0.66,-0.093),0.007,0.003)
	m.box("rubber",Vector3(-0.074,0.027,0.31),Vector3(0.094,0.054,0.139),0.018)
	for j in 5:
		m.box("steel_dark",Vector3(-0.074,0.054,0.278+j*0.01),Vector3(0.057,0.003,0.004))
	var p := Vector3(-0.176,0.066,0.132)
	for i in 65:
		var q := Vector3(-0.176+cos(i*1.17)*0.009,0.014+sin(i*1.17)*0.009,0.161+i*0.0023)
		m.tube("rubber",p,q,0.003,0.003,6,false)
		p = q
	m.tube("rubber",p,Vector3(-0.1,0.024,0.324),0.004)
	m.pop()
	m.pop()

func _front(host: Node3D, aid: bool) -> void:
	var base := Node3D.new()
	host.add_child(base)
	base.position = Vector3(-0.5,0,10.2) if aid else Vector3(-3.18,0,7.7)
	var mk := MeshKit.new()
	var green := "metal_olive" if aid else "metal_blue"
	# Riveted porch board, drip cap and a small notice case beside the jamb.
	var sign := host.get_node("NameSign") as Label3D
	sign.position.y = 2.54
	sign.position.z = base.position.z+0.12
	sign.pixel_size = 0.003
	sign.modulate = Color("f2e5c3")
	sign.shaded = true
	sign.set("plate_size",Vector2.ZERO)
	mk.box(green,Vector3(0,2.54,0.065),Vector3(4.21,0.39,0.065),0.016)
	for y in [2.365,2.715]:
		mk.box("metal_white",Vector3(0,y,0.101),Vector3(4.12,0.012,0.008))
	for x in [-2.035,2.035]:
		for y in [2.41,2.67]:
			mk.cyl("steel",Vector3(x,y,0.104),0.015,0.012,8,Vector3.BACK)
	var x := -2.3
	mk.box("wood_dark",Vector3(x,1.49,0.012),Vector3(1.56,1.17,0.114),0.012)
	mk.box(green,Vector3(x,1.49,0.073),Vector3(1.45,1.06,0.014))
	mk.box("steel",Vector3(x,2.12,0.068),Vector3(1.71,0.04,0.282),0.005,Vector3(12,0,0))
	mk.box("paint_red",Vector3(x,1.876,0.086),Vector3(1.4,0.197,0.013))
	_label(base,Vector3(x,1.877,0.096),"HELIX   /   TRIAGE" if aid else "HARBOR   NOTICES",0.119,Color("fff4d7"))
	for j in 3:
		var cx := x-0.456+j*0.456
		var cy := 1.422-0.031*j
		mk.box("paper",Vector3(cx,cy,0.085),Vector3(0.38,0.543,0.008),0,Vector3(0,0,3*j-2))
		mk.cyl("metal_red",Vector3(cx,cy+0.23,0.097),0.013,0.016,10,Vector3.BACK)
		_label(base,Vector3(cx,cy+0.142,0.097),(["INTAKE","ISOLATION","TRANSFER"] if aid else ["TIDES","SLIP FEES","CLOSURE"])[j],0.046,Color("322923"))
		var notes := ["Record each arrival\nby boat and berth.\n\nKeep families together.","Waiting area closed.\nCheck with the ranger\nbefore entering.","LAST LAUNCH\n\nSix seats assigned.\nTwo still unclaimed."] if aid else ["LOW     06  12\nHIGH    12  48\nLOW     18  54\n\nWatch the west bar.","Skiffs     $12 / day\nCabins    $18 / day\n\nPay at the till.\nKeep your receipt.","By order of HELIX\n\nPublic sailings\nsuspended until\nfurther notice."]
		_label(base,Vector3(cx,cy-0.035,0.094),notes[j],0.029,Color("382b20"))
		mk.box("metal_red",Vector3(cx,cy+0.098,0.091),Vector3(0.29,0.005,0.002))
	# Service conduit, sealed disconnect and retaining straps.
	var side := 1.66
	mk.box("metal_white",Vector3(side,1.42,0.06),Vector3(0.43,0.63,0.15),0.022)
	mk.box("steel",Vector3(side,1.42,0.14),Vector3(0.406,0.60,0.028),0.012)
	mk.box("metal_yellow",Vector3(side,1.51,0.16),Vector3(0.26,0.113,0.008))
	_label(base,Vector3(side,1.51,0.166),"240 V",0.055,Color("2c231a"))
	for dx in [-0.094,0.094]:
		mk.tube("steel",Vector3(side+dx,0.09,0.018),Vector3(side+dx,1.17,0.018),0.022)
		for y in [0.24,0.9]:
			mk.box("steel_dark",Vector3(side+dx,y,0.013),Vector3(0.113,0.034,0.072),0.005)
	if aid:
		for w in [0.125,0.51]:
			mk.box("paint_white",Vector3(2.38,1.72,0.008),Vector3(w,0.635-w,0.038))
	else:
		# Suspended enamel aisle markers on the original shop beams.
		for j in 3:
			var at := Vector3(-7.25+j*3.35,2.56,-9.6)
			mk.box(green,at,Vector3(2.06,0.43,0.052),0.012)
			_label(base,at+Vector3.BACK*0.033,["LINE  /  HOOKS","BAIT  /  ICE","CHECKOUT"][j],0.185,Color("ffecc9"))
			for dx in [-0.84,0.84]:
				mk.tube("steel_dark",at+Vector3(dx,0.2,0),at+Vector3(dx,0.94,0),0.01)
	_show(base,_finish(mk),56)

## Fit new hardware to the existing posts, leaving the broken rail span open.
func _moorings(pier: Node3D) -> void:
	var body := pier.get_node("Body_plank") as StaticBody3D
	var deck := body.get_node("Box0") as CollisionShape3D
	var mk := MeshKit.new()
	var bridge := String(pier.name).begins_with("Footbridge")
	var half := (deck.shape as BoxShape3D).size.x*0.5
	for post: CollisionShape3D in body.get_children():
		var size := (post.shape as BoxShape3D).size
		if size.x > 0.24 or size.y < 0.9:
			continue
		var local := deck.transform.affine_inverse()*post.position
		var side := signf(local.z)
		mk.push(post.transform.translated_local(Vector3.UP*size.y*0.5))
		mk.box("steel",Vector3.ZERO,Vector3(size.x+0.02,0.043,size.z+0.02),0.005)
		for y in [-0.17,-0.215]:
			mk.box("metal_white" if y < -0.2 else "metal_red",Vector3.UP*y,Vector3(size.x+0.007,0.044,size.z+0.007))
		if bridge:
			for y in [-0.086,-0.55]:
				mk.cyl("steel_dark",Vector3.UP*y,0.023,0.15,8,Vector3.BACK)
			if absf(local.x) > half-0.5:
				var center := Vector3(0,-0.51,side*0.164)
				_ring(mk,center)
				mk.box("steel_dark",Vector3(0,-0.22,side*0.1),Vector3(0.061,0.052,0.24),0.006)
		elif size.y > 2.6:
			for i in 45:
				var a := TAU*i/12
				var b := TAU*(i+1)/12
				var p := Vector3(cos(a)*0.149,-0.27+i*0.002,sin(a)*0.149)
				var q := Vector3(cos(b)*0.149,-0.268+i*0.002,sin(b)*0.149)
				mk.tube("canvas",p,q,0.013,0.013,7,false)
			mk.tube("canvas",Vector3(0,-0.22,0.14*side),Vector3(0,-0.61,0.195*side),0.012)
			mk.tube("metal_white",Vector3(0,-0.61,0.195*side),Vector3(0,-0.96,0.205*side),0.083,0.089,16)
			for h in [-0.61,-0.96]:
				mk.sphere("metal_blue",Vector3(0,h,0.2*side),Vector3(0.089,0.067,0.089),2)
		mk.pop()
	if not mk.is_empty():
		_show(pier,_finish(mk),62)

## A continuous moulded rim with four reflective bands and a perimeter line.
func _ring(mk: MeshKit, center: Vector3) -> void:
	var last := PackedVector3Array()
	var prev := Vector3.ZERO
	for i in 41:
		var a := TAU*i/40
		var radial := Vector3(cos(a),sin(a),0)
		var section := PackedVector3Array()
		for j in 12:
			var angle := TAU*j/12
			section.append(center+radial*(0.295+0.065*cos(angle))+Vector3.BACK*0.065*sin(angle))
		var line := center+radial*(0.357+0.047*absf(sin(a*2.0)))
		if i > 0:
			var finish := "metal_white" if (i-1)%10 < 2 else "metal_red"
			for j in 12:
				var k := (j+1)%12
				var normal := (section[j]+section[k])*0.5-center-radial*0.295
				mk.quad(finish,last[j],last[k],section[k],section[j],normal)
			mk.tube("canvas",prev,line,0.009,0.009,6,false)
		prev = line
		last = section
