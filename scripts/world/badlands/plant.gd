extends RefCounted
## Fixed equipment in the industrial block. Everything below head height
## stays inside the equipment's baked footprint or lies flush on the floor.
const Finish := preload("res://scripts/world/badlands/finishes.gd")
const Street := preload("res://scripts/world/badlands/street.gd")
const EDGE := "pbr_steel_galvanised@weathered"
const BLACK := "pbr_steel_blued@aged"
const WIRE := "pbr_rubber_black@dirty"
const BLUE := "pbr_metal_painted_blue@damaged"
const YELLOW := "pbr_metal_painted_yellow@damaged"
const RED := "pbr_metal_painted_red@damaged"
const CREAM := "pbr_metal_painted_beige@aged"
const PAPER := "pbr_paper_offwhite@dirty"
const INK := "pbr_paper_ink@aged"
const SIDES := [-1.0,1.0]
const FLUID := {"water_pump":.73,"pressure_vessel":1.72,"compressor_unit":1.05,"water_filtration":1.72}
const POWER := {"battery_bank":1.64,"switchgear_cab":1.97,"generator":1.61,"transformer":2.42}

static func place(host: Node3D, m: MeshKit, items: Array, unit: Array, plan: Dictionary) -> void:
	var w := float(unit[5])-.88
	var d := float(unit[6])-.88
	var h := float(plan.ceiling)-.04
	var site := int(unit[0])
	var role := str(unit[1])
	var seed_id := int(str(plan.id).substr(1))
	var depot: bool = plan.style=="depot"
	var flow: bool = plan.style in ["plant","power"]
	var workshop: bool = plan.style in ["motor","work","armory"]
	var lodgings: bool = role in ["Lodge","Motel"]
	var clerk: bool = plan.style in ["archive","watch"]
	if site==0 and not depot:
		return
	if not (flow or depot or workshop or clerk or lodgings):
		return
	if depot or flow or workshop:
		var lane := 2.58 if depot else 1.61
		var ceiling := minf(h-.67,5.12)
		var run := ceili(d/3.6)
		for s: float in SIDES:
			for j in run:
				var z := ((j+.5)/run-.5)*d
				m.box(YELLOW,Vector3(lane*s,.004,z),Vector3(.105,.007,d/run-.17))
				if j%3==1:
					for k in 5:
						m.box(CREAM,Vector3((lane-.28)*s,.004,z+.18*k),Vector3(.42,.007,.084),0,Vector3(0,s*36,0))
			if not flow:
				for j in range(1,roundi(w/6.0)):
					m.box(YELLOW,Vector3(s*3*j,.004,d*.24),Vector3(.097,.007,d*.16))
				m.box(CREAM,Vector3(s*w*.26,.004,d*.32),Vector3(w*.31,.007,.073))
			var x := s*w*.26
			# Suspended utility header. Return lines track the low ceiling
			# in a relay shack and stay below the high bay trusses elsewhere.
			if flow:
				for k in 2:
					m.cyl(EDGE if k==0 else BLACK,Vector3(x+.22*k,ceiling,0),.083,d,16,Vector3.BACK)
				for j in ceili(d/3.73):
					var z := ((j+.5)/ceili(d/3.73)-.5)*d
					m.box(EDGE,Vector3(x+.11,ceiling-.092,z),Vector3(.698,.036,.075),.003)
					for a: float in SIDES:
						m.cyl(BLACK,Vector3(x+.11+a*.29,(ceiling+h)*.5,z),.012,h-ceiling+.12,8)
			var title := "SERVICE" if workshop else ("RETURN" if s<0 else "FEED")
			if depot:
				title = "RECEIVING" if s<0 else "DISPATCH"
			elif role=="Firing line":
				title = "ISSUE" if s<0 else "RETURNS"
			_board(host,m,Vector3(x,minf(3.59,h-.73),d*.32),h,title+"   /   %02d" % (seed_id%10+1))
			if not flow:
				Street._tire_marks(host,Vector3(s*(lane+.68),.02,0),.04*s,d*.87)
		var z := d*.5-3.96
		if site!=0 and site!=5 and site!=9 and site!=10:
			# A surviving circuit at the check-in point. It leaves the
			# unattended back rows dependent on the far door and work lights.
			Finish.lamp(host,Vector3(-w*.29,minf(4.14,h-.29),z),false,true,true)
			_batten(m,Vector3(-w*.29,minf(4.14,h-.29),z),h)
	var ordinal := 0
	for f: Array in plan.fittings:
		var key := str(f[0])
		var p := Vector3(f[1],0,f[2])
		var t := Transform3D(Basis(Vector3.UP,deg_to_rad(f[3])),p)
		var loose := {"solid":false,"wear":"dirty"}
		ordinal += 1
		m.push(t)
		if flow and (key in FLUID or key in POWER):
			var wet := key in FLUID
			var top := float(FLUID[key] if wet else POWER[key])
			var start := Vector3(.082,top,0)
			var feed := Vector3(.082,minf(h-.67,5.12),0)
			var to := t.affine_inverse()*Vector3(signf(p.x)*w*.26,feed.y,p.z)
			if wet:
				_pipe(m,start,feed,to,ordinal)
			else:
				_bundle(m,start,feed,to)
			Finish.mark(host,p+Vector3(.1,.01,.27),Vector3(1.98,.19,1.57),ordinal*.97,.58 if wet else .29)
		elif key=="rack_pallet":
			for s: float in SIDES:
				m.box(YELLOW,Vector3(1.38*s,.249,.524),Vector3(.137,.499,.096),.019)
				for j in 2:
					m.cyl(BLACK,Vector3(1.38*s,.08+.28*j,.579),.018,.024,6,Vector3.BACK)
			m.box(CREAM,Vector3(-.89,1.57,.559),Vector3(.769,.174,.019),.004)
			var tag := "L %02d   /   %02d" % [seed_id%100,ordinal]
			var at := t*Vector3(-.89,1.57,.577)
			Street.label(host,at,tag,.087,Color("342e28"))
			host.get_child(-1).rotation.y = deg_to_rad(f[3])
		elif key=="office_desk":
			_ticket(m,Vector3(.19,.79,.063),ordinal)
			m.box(BLACK,Vector3(.716,.849,-.24),Vector3(.326,.115,.341),.009)
			for j in 5:
				m.box(PAPER if j%2 else "pbr_paper_kraft@aged",Vector3(.716,.914+.016*j,-.24),Vector3(.282,.014,.319),.003,Vector3(0,j*2-4,0))
			if ordinal%2:
				items.append(["torn_cardboard_packaging",t.translated_local(Vector3(-.15,.003,.04)),loose])
		elif key=="industrial_workbench":
			Finish.mark(host,t*Vector3(0,.01,.28),Vector3(1.585,.16,1.263),ordinal,.6)
			if ordinal%3==0:
				items.append(["tangled_wire_scraps",t.translated_local(Vector3(.15,.004,.52)),loose])
		elif key in ["tool_chest","tool_trolley"]:
			if key=="tool_chest":
				_ticket(m,Vector3(0,1.252,0),ordinal)
			else:
				items.append(["discarded_disposable_glove",t.translated_local(Vector3(.2,.003,.32)),loose])
		elif key in ["bed_single","bed_double"] and lodgings:
			var width := 1.45 if key=="bed_double" else .887
			m.box("pbr_fabric_olive@dirty" if ordinal%2 else "pbr_fabric_tan@weathered",Vector3(0,.61,.518),Vector3(width,.111,.52),.052)
			for j in 2:
				m.box("pbr_fabric_white@dirty",Vector3(0,.666,.613+j*.055),Vector3(width-.11,.006,.025),.002)
		elif key=="nightstand" and lodgings:
			m.cyl(BLACK,Vector3(0,.59,0),.098,.047,18)
			m.cyl(EDGE,Vector3(0,.717,0),.018,.252,12)
			m.tube("pbr_fabric_tan@weathered",Vector3(0,.819,0),Vector3(0,1.05,0),.169,.098,18)
			_ticket(m,Vector3(.118,.569,.117),ordinal,.47)
		m.pop()

static func _board(host: Node3D,m: MeshKit,p: Vector3,h: float,title: String) -> void:
	for s: float in SIDES:
		m.cyl(EDGE,Vector3(p.x+s*1.43,(p.y+h)*.5,p.z),.018,h-p.y,10)
	m.box(EDGE,p,Vector3(3.83,.571,.124),.022)
	m.box(BLUE,p+Vector3.BACK*.059,Vector3(3.735,.484,.032),.01)
	Street.label(host,p+Vector3.BACK*.083,title,.237)

static func _batten(m: MeshKit,p: Vector3,h: float) -> void:
	for s: float in SIDES:
		m.cyl(BLACK,Vector3(p.x+s*.531,(p.y+h)*.5,p.z),.013,h-p.y,8)
	m.box(EDGE,p,Vector3(1.36,.117,.349),.016)
	m.box("light_warm",p+Vector3.DOWN*.074,Vector3(1.28,.06,.286),.014)

static func _ticket(m: MeshKit,p: Vector3,id: int,k := 1.0) -> void:
	m.push(Transform3D(Basis(Vector3.UP,id*.219).scaled(Vector3.ONE*k),p))
	m.box("pbr_paper_kraft@dirty",Vector3(0,.008,0),Vector3(.242,.014,.312),.003)
	m.box(PAPER,Vector3(0,.018,0),Vector3(.213,.006,.286))
	m.box(BLACK,Vector3(0,.025,-.126),Vector3(.082,.017,.034),.004)
	for j in 9:
		m.box(INK if j else RED,Vector3(-.013,.022,-.091+.018*j),Vector3(.144 if j%4 else .079,.002,.005))
	m.pop()

static func _pipe(m: MeshKit,a: Vector3,b: Vector3,c: Vector3,id: int) -> void:
	m.tube(EDGE,a,b,.065,.065,16)
	if b.distance_to(c)>.07:
		m.tube(EDGE,b,c,.064,.064,16)
	m.sphere(EDGE,b,Vector3.ONE*.079,2)
	var y := a.y+(b.y-a.y)*.35
	m.cyl(BLUE,Vector3(a.x,y,0),.09,.179,16)
	for v: float in SIDES:
		m.cyl(BLACK,Vector3(a.x,y+.112*v,0),.102,.033,16)
		for j in 6:
			var pt := Vector3(a.x+.084*cos(j*TAU/6),y+.112*v,.084*sin(j*TAU/6))
			m.cyl(EDGE,pt,.011,.058,6)
	m.cyl(EDGE,Vector3(a.x,y,.124),.023,.191,10,Vector3.BACK)
	m.cyl(BLACK,Vector3(a.x,y,.185),.113,.072,20,Vector3.BACK)
	m.cyl(CREAM,Vector3(a.x,y,.224),.102,.018,20,Vector3.BACK)
	var center := Vector3(a.x,y,.237)
	for k in 11:
		var normal := Vector3.UP.rotated(Vector3.BACK,k*.379-1.89)
		m.tube(BLACK,center+normal*.078,center+normal*.093,.004,.004,6)
	m.tube(RED,center,center+Vector3.UP.rotated(Vector3.BACK,(id%7-3)*.43)*.078,.009,.004,8)

static func _bundle(m: MeshKit,a: Vector3,b: Vector3,c: Vector3) -> void:
	for i in 3:
		var off := Vector3((i-1)*.067,0,0)
		m.tube(WIRE,a+off,b+off,.022,.022,10)
		var elbow := b+off
		var end := c+off
		if elbow.distance_to(end)>.02:
			m.tube(WIRE,elbow,end,.021,.021,10)
	for j in ceili((b.y-a.y)*1.4):
		m.box(EDGE,a+Vector3.UP*(.15+.67*j),Vector3(.202,.047,.073),.006)
