extends RefCounted
## The survey supplies the slabs, building collision, and the exact cutouts
## for the perimeter. Keep airfield lights and thin wall finishes decorative.
const STEEL := "pbr_steel_galvanised@aged"
const DARK := "pbr_metal_painted_black@aged"
const OLIVE := "pbr_metal_painted_olive@aged"
const CONCRETE := "pbr_concrete@dirty"
const SILL := "pbr_concrete_light@weathered"
const CORRUGATED := "pbr_metal_painted_beige@weathered"
const YELLOW := "pbr_metal_painted_yellow@damaged"
const WINDOW := "pbr_glass_smoked@aged"
const SIDES := [-1.0, 1.0]
const REPAIR_BAY := "B018"

var root: Node3D
var repeats := {}

func place(zone: Zone, plan: Dictionary) -> void:
	root = Node3D.new()
	root.name = "Architecture"
	zone.add_child(root)
	var strip: Array = zone.survey.strips[0]
	for i in plan.units.size():
		var unit: Array = plan.units[i]
		if unit[1] == "Control tower":
			_airfield(strip, unit[3])
		_facade(unit, i, plan.rooms[i])
	var hq: Array = plan.sites[0]
	for row in plan.cover:
		if row[0] == "rampart":
			_perimeter(row, Vector3(hq[1], hq[2], hq[3]))
	if plan.rooms[25].has("approach"):
		var mercy: Array = plan.sites[1]
		_mercy_street(Vector3(mercy[1],mercy[2],mercy[3]))
	_batch()

func _finish(host: Node3D, kit: MeshKit, reach: float) -> void:
	var mi := kit.build_instance()
	mi.name = "Envelope"
	mi.visibility_range_end = reach
	mi.visibility_range_end_margin = minf(25.0, reach * .08)
	mi.set_instance_shader_parameter("floor_y", host.position.y)
	host.add_child(mi)

func _host(title: String, xf: Transform3D) -> Node3D:
	var node := Node3D.new()
	node.name = title
	node.transform = xf
	root.add_child(node,true)
	return node

func _block(host: Node3D, at: Vector3, size: Vector3, surface := "concrete", roll := 0.0) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.rotation.z = roll
	body.set_meta("surface", surface)
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	host.add_child(body)

func _sign(host: Node3D, at: Vector3, words: String, size: float) -> void:
	var sign := Label3D.new()
	sign.text = words
	sign.modulate = Color("ebdfc6")
	sign.shaded = true
	sign.font_size = 80
	sign.pixel_size = size / sign.font_size
	sign.outline_size = 0
	sign.double_sided = false
	sign.position = at
	sign.visibility_range_end = 180.0
	host.add_child(sign)

# Existing field stencil from the project insignia sheet. Leave the sewn
# border outside the print area and recess the face inside a steel frame.
func _crest(host: Node3D, m: MeshKit, at: Vector3, width: float) -> void:
	var face := Sprite3D.new()
	face.texture = preload("res://assets/loot/jcc_issue.png")
	face.region_enabled = true
	face.region_rect = Rect2(370,24,440,278)
	face.pixel_size = width/440.0
	face.position = at+Vector3.BACK*.078
	face.shaded = true
	face.double_sided = false
	face.transparent = false
	face.visibility_range_end = 165.0
	host.add_child(face)
	m.box(DARK,at-Vector3.BACK*.152,Vector3(width-.18,width*.632-.21,.242))
	m.box(DARK,at,Vector3(width+.14,width*.632+.14,.14),.018)
	for s: float in SIDES:
		m.box(STEEL,at+Vector3(0,s*(width*.316+.044),.062),Vector3(width+.15,.038,.07))

# Fixed assemblies share geometry. Break long runs into local cells for
# visibility and shadow culling, including opposing sides of the airfield.
func _repeat(key: String, xf: Transform3D) -> void:
	var span := 32.0 if key == "Reader" else 140.0
	var bucket := Vector2i(floori(xf.origin.x / span), floori(xf.origin.z / span))
	if not repeats.has(key):
		repeats[key] = {}
	if not repeats[key].has(bucket):
		repeats[key][bucket] = []
	repeats[key][bucket].append(xf)

func _batch() -> void:
	for key: String in repeats:
		var kit := MeshKit.new()
		var reach := 290.0
		match key:
			"Glazing", "Boarded":
				_window(kit, key == "Boarded")
			"Reader":
				_reader(kit)
				reach = 64.0
			"Pier":
				_pier(kit)
				reach = 520.0
			"Edge", "Threshold":
				_guide(kit, key == "Threshold")
				reach = 1900.0
			"Cooler":
				_cooler(kit)
				reach = 215.0
		var mesh := kit.build()
		for group: Array in repeats[key].values():
			var mm := MultiMesh.new()
			mm.mesh = mesh
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.instance_count = group.size()
			for i in group.size():
				mm.set_instance_transform(i,group[i])
			var view := MultiMeshInstance3D.new()
			view.name = key
			view.multimesh = mm
			view.visibility_range_end = reach
			view.visibility_range_end_margin = 20.0
			if key == "Pier":
				view.set_instance_shader_parameter("floor_y",group[0].origin.y)
			if key in ["Edge", "Threshold"]:
				view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(view)

func _airfield(ends: Array, height: float) -> void:
	var a := Vector3(ends[0], height, ends[1])
	var b := Vector3(ends[2], height, ends[3])
	var axis := a.direction_to(b)
	var right := axis.cross(Vector3.UP)
	var width := float(ends[4]) * .5
	var steps := ceili(a.distance_to(b) / 60.0)
	for i in steps + 1:
		var t := float(i) / steps
		for side: float in SIDES:
			# Keep both high-speed exits free of edge-light stands.
			if side < 0.0 and absf(absf(t - .5) * a.distance_to(b) - 712.0) < 32.0:
				continue
			_repeat("Edge",Transform3D(Basis.IDENTITY,a.lerp(b,t) + right * (width + 1.2) * side))
	for i in 10:
		var offset := right * (i - 4.5) * (width - 1) / 4.5
		_repeat("Threshold",Transform3D(Basis.IDENTITY,a + offset))
		_repeat("Threshold",Transform3D(Basis.IDENTITY,b + offset))

func _guide(m: MeshKit, flush: bool) -> void:
	var h := .025 if flush else .32
	m.cyl(DARK, Vector3.ZERO, .22, .04, 16)
	if not flush:
		m.cyl(YELLOW, Vector3(0,.16,0), .07, .29)
	m.cyl(STEEL, Vector3(0,h,0), .146, .062, 16)
	m.tube("light_green" if flush else "light_warm", Vector3(0,h+.03,0),
		Vector3(0,h+(.07 if flush else .19),0), .13, .08, 16)

func _perimeter(row: Array, hq: Vector3) -> void:
	var pos := Vector3(row[1],row[2],row[3])
	var xf := Transform3D(Basis(Vector3.UP,-deg_to_rad(row[7])),pos)
	var l := float(row[4])
	var h := float(row[6])
	var wall := _host("BlastWall",xf)
	var m := MeshKit.new()
	m.box(CONCRETE, Vector3(0,(h-.9)*.5,0), Vector3(l,h+.42,.66), .048)
	m.box(SILL, Vector3(0,h-.15,0), Vector3(l,.3,.92), .042)
	m.box("pbr_concrete_dark@dirty", Vector3(0,.17,0), Vector3(l,1.14,.88), .04)
	_block(wall,Vector3(0,(h-.8)*.5,0),Vector3(l,h+.8,row[5]))
	var count := ceili(l / 5.0)
	for i in count:
		var x := ((i+.5)/count-.5)*l
		_repeat("Pier",xf.translated_local(Vector3(x,0,0)))
	for j in 3:
		m.box(STEEL,Vector3(0,h+.25*j+.19,0),Vector3(l,.04,.04))
	_finish(wall,m,1800)
	# End nearer the centre is a gate cheek. Each pair of walls shares
	# one 20 m opening. The opposite end carries a sentry cab at the corner.
	var toward := signf((xf.affine_inverse()*hq).x)
	if toward > 0:
		var outward := signf((pos-hq).dot(xf.basis.z))
		var frame := xf.translated_local(Vector3(l*.5+10,0,0))
		if outward < 0:
			frame.basis = frame.basis.rotated(Vector3.UP,PI)
		_gate(frame)
	if is_zero_approx(float(row[7])):
		_sentry(xf.translated_local(Vector3(-toward*l*.5,0,0)),h)

func _pier(m: MeshKit) -> void:
	m.box(SILL,Vector3(0,2.56,0),Vector3(.46,5.38,1.05),.042)
	m.box(CONCRETE,Vector3(0,.5,0),Vector3(.67,1.55,1.4),.045)
	m.cyl(STEEL,Vector3(0,5.65,0),.045,1.1)
	for s: float in SIDES:
		m.box(YELLOW,Vector3(0,1.02,s*.71),Vector3(.36,.106,.022))

func _gate(xf: Transform3D) -> void:
	var gate := _host("Checkpoint",xf)
	var m := MeshKit.new()
	m.box(DARK,Vector3(0,5.52,0),Vector3(24,.29,1.55),.04)
	m.box(OLIVE,Vector3(0,6.42,0),Vector3(23.7,1.62,1.17),.035)
	m.box(STEEL,Vector3(0,7.26,0),Vector3(24,.09,1.44))
	for s: float in SIDES:
		m.box(SILL,Vector3(s*10.62,2.7,0),Vector3(1.34,5.65,1.4),.055)
		m.box(YELLOW,Vector3(s*10.61,1.35,.713),Vector3(1.05,.16,.04))
		m.box("light_green",Vector3(s*10.61,3.47,.725),Vector3(.23,.42,.07))
		for j in 4:
			m.box(YELLOW,Vector3(s*(9.48+j*.64),6.4,.61),Vector3(.275,1.27,.06),0,Vector3(0,0,s*21))
		for j in 3:
			m.box("light_warm",Vector3(s*(1.75+3.4*j),5.36,0),Vector3(1.53,.05,.3))
	_sign(gate,Vector3(0,6.42,.607),"ELLIS AFB     /     WEST JCC",1.05)
	_block(gate,Vector3(0,6.34,0),Vector3(24,1.94,1.55),"metal")
	var west := xf.basis.z.dot(Vector3.LEFT) > .99
	if west:
		_inspection_roof(gate,m)
	_finish(gate,m,1100)
	if west:
		_west_gate(xf)

# Shallow standing-seam canopy. The two existing concrete piers carry the
# cantilevers. The gable leaves space above the 7.56 m raised barrier arms.
func _inspection_roof(gate: Node3D, m: MeshKit) -> void:
	const HALF := 12.6
	const RISE := 1.72
	const EAVE := 7.87
	var slope := atan2(RISE,HALF)
	var run := Vector2(HALF,RISE).length()
	var crown := EAVE+RISE
	for s: float in SIDES:
		var roll := -s*slope
		var center := Vector3(s*HALF*.5,EAVE+RISE*.5,0)
		m.push_at(center,Vector3(0,0,rad_to_deg(roll)))
		m.box(CORRUGATED,Vector3.ZERO,Vector3(run,.145,9.2))
		for j in range(-8,9):
			m.box(STEEL,Vector3(0,.096,j*.536),Vector3(run,.063,.047))
		for z: float in [-4.48,0,4.48]:
			m.box(OLIVE,Vector3(0,-.238,z),Vector3(run,.35,.216))
			m.box(STEEL,Vector3(0,-.418,z),Vector3(run,.044,.28))
		m.pop()
		_block(gate,center,Vector3(run,.16,9.2),"metal",roll)
		# A tie, paired raking struts and the ridge hanger support each
		# exposed end. The pole for the inspection lights passes a flashing.
		var z_end := 4.41*s
		m.box(DARK,Vector3(0,7.45,z_end),Vector3(24.74,.28,.19))
		m.cyl(OLIVE,Vector3(0,8.33,z_end),.09,1.82)
		for side: float in SIDES:
			m.tube(STEEL,Vector3(side*6.4,7.54,z_end),Vector3(0,9.22,z_end),.079)
		var x := s*10.63
		m.box(OLIVE,Vector3(x,7.53,0),Vector3(.33,.46,9.13),.017)
		m.cyl(DARK,Vector3(x,8.17,0),.176,.26,12)
		for face: float in SIDES:
			m.box(DARK,Vector3(x,5.85,.778*face),Vector3(.52,.86,.12),.018)
			m.tube(OLIVE,Vector3(x,5.83,.77*face),Vector3(x,7.41,3.76*face),.139)
		# Folded gutter discharges against the outside of the pier. Strap
		# brackets tie the leader back to the concrete, away from both lanes.
		var edge := s*(HALF+.06)
		var pipe := s*11.13
		m.box(DARK,Vector3(edge,7.755,0),Vector3(.225,.166,9.22))
		m.box(STEEL,Vector3(edge+s*.114,7.846,0),Vector3(.038,.052,9.24))
		m.tube(STEEL,Vector3(edge,7.71,.93),Vector3(pipe,7.12,.93),.088,.088,12)
		m.cyl(STEEL,Vector3(pipe,3.7,.93),.088,6.88,12)
		var shoe := Vector3(pipe,.126,1.23)
		var bend := Vector3(pipe,.29,.93)
		m.tube(STEEL,bend,shoe,.088,.088,12,false)
		m.tube(DARK,bend,shoe.lerp(bend,.15),.082,.082,12)
		m.tube(STEEL,shoe,shoe.lerp(bend,.04),.079,.094,12,false)
		for y: float in [.47,2.6,4.81,6.74]:
			m.box(OLIVE,Vector3(pipe,y,.752),Vector3(.21,.068,.365),.006)
			m.cyl(DARK,Vector3(pipe,y,.93),.102,.07,12)
		preload("res://scripts/world/badlands/finishes.gd").mark(gate,Vector3(pipe,.04,1.46),Vector3(1.03,.3,1.84),.24*s,.49)
	m.box(STEEL,Vector3(0,crown+.097,0),Vector3(.32,.09,9.26),.014)

# Raised arms, blast barriers and the inspection station stand on the
# unpaved shoulders, outside the navigation corridor and both traffic lanes.
func _west_gate(xf: Transform3D) -> void:
	var post := _host("WestInspection",xf)
	var m := MeshKit.new()
	var jersey := PackedVector2Array([Vector2(-.38,-.35),Vector2(.38,-.35),
		Vector2(.38,.159),Vector2(.16,.486),Vector2(.11,.961),
		Vector2(.089,.99),Vector2(-.089,.99),Vector2(-.11,.961),
		Vector2(-.16,.486),Vector2(-.38,.159)])
	for s: float in SIDES:
		_crest(post,m,Vector3(s*14.56,3.15,.449),3.16)
		for j in 5:
			var p := Vector3(s*(7.38+j*.18),0,5.12+3.23*j)
			m.push_at(p)
			m.extrude(CONCRETE,jersey,3.16)
			for dz in [-1.16,0.0,1.16]:
				m.box(YELLOW,Vector3(0,.839,dz),Vector3(.263,.19,.451))
			m.box("pbr_metal_painted_red@damaged",Vector3(0,.82,1.591),Vector3(.179,.22,.024))
			m.pop()
			_block(post,p+Vector3.UP*.32,Vector3(.72,1.35,3.16))
		var base := Vector3(7.38*s,0,2.56)
		m.push_at(base)
		m.box(SILL,Vector3(0,.01,0),Vector3(1.18,.49,1.39),.046)
		m.box(DARK,Vector3(0,.303,0),Vector3(.877,.123,.824),.012)
		m.box(OLIVE,Vector3(0,1,0),Vector3(.727,1.39,.72),.032)
		m.box(STEEL,Vector3(0,1.712,0),Vector3(.819,.057,.813),.009)
		m.box(DARK,Vector3(0,.997,.372),Vector3(.622,1.14,.042),.006)
		m.box(OLIVE,Vector3(0,.996,.396),Vector3(.597,1.11,.033),.004)
		for i in 6:
			m.box(DARK,Vector3(0,.63+.05*i,.415),Vector3(.362,.026,.042),0,Vector3(20,0,0))
		# Retain a finger gap behind the pull, two hinge barrels and a rubbed
		# lock plate where the attendant would open the service cabinet.
		m.box(DARK,Vector3(.227,1.064,.42),Vector3(.076,.238,.015),.004)
		m.cyl(STEEL,Vector3(.227,1.226,.421),.021,.024,12,Vector3.BACK)
		m.box(DARK,Vector3(.227,1.226,.434),Vector3(.005,.019,.004))
		m.cyl(STEEL,Vector3(.227,1.064,.482),.014,.174,12)
		for y: float in [.987,1.141]:
			m.cyl(STEEL,Vector3(.227,y,.454),.014,.065,12,Vector3.BACK)
		for y: float in [.62,1.37]:
			m.cyl(STEEL,Vector3(-.304,y,.412),.019,.106,10)
		m.box(DARK,Vector3(0,1.363,.423),Vector3(.342,.147,.024),.005)
		m.box(YELLOW,Vector3(0,1.391,.438),Vector3(.317,.058,.008))
		for i in 3:
			m.box(STEEL,Vector3(-.039,1.32+.014*i,.437),Vector3(.231,.006,.006))
		preload("res://scripts/world/badlands/finishes.gd").mark(post,base+Vector3(.18,1.03,.41),Vector3(.28,.14,.37),0,.62,true)
		m.cyl(YELLOW,Vector3(0,1.82,0),.112,.18,14)
		m.cyl("light_amber",Vector3(0,1.983,0),.101,.169,14)
		# Trunnion and counterweight share the pivot at the side of the cabinet.
		m.cyl(STEEL,Vector3(-s*.458,1.435,0),.19,.237,16,Vector3.RIGHT)
		m.box("pbr_metal_painted_white@weathered",Vector3(-s*.494,4.25,0),Vector3(.161,6.62,.148),.018)
		m.box(DARK,Vector3(-s*.495,1.055,0),Vector3(.207,.565,.32),.018)
		for i in 7:
			m.box("pbr_metal_painted_red@weathered",Vector3(-s*.494,1.97+.878*i,0),Vector3(.17,.405,.159))
		m.pop()
		_block(post,base+Vector3.UP*.84,Vector3(1.15,1.86,1.26),"metal")
		_block(post,base+Vector3(-s*.494,4.65,0),Vector3(.17,5.82,.159),"metal")
		# Inspection floodlights stand on the blast-wall uprights.
		var x := s*10.63
		m.cyl(STEEL,Vector3(x,8.37,0),.086,2.3,12)
		m.box(STEEL,Vector3(x,9.4,.12),Vector3(1.92,.115,.2))
		for dx in SIDES:
			_flood(m,Vector3(x+dx*.648,9.4,.26))
	m.box(OLIVE,Vector3(18.9,2.3,.428),Vector3(4.82,1.69,.243),.036)
	_sign(post,Vector3(18.9,2.616,.568),"HAVE ID READY",.46)
	_sign(post,Vector3(18.9,1.994,.568),"W E S T     G A T E",.312)
	_finish(post,m,290)

func _flood(m: MeshKit, at: Vector3) -> void:
	m.push_at(at,Vector3(36,0,0))
	m.box(DARK,Vector3.ZERO,Vector3(.824,.54,.181),.027)
	m.box("light_warm",Vector3(0,0,.101),Vector3(.717,.435,.039),.012)
	for i in 5:
		m.box(STEEL,Vector3(0,(i-2)*.086,-.118),Vector3(.739,.027,.074))
	m.pop()

func _sentry(xf: Transform3D, h: float) -> void:
	var host := _host("GuardPost",xf)
	var m := MeshKit.new()
	m.box(CONCRETE,Vector3(0,h+.42,0),Vector3(6.5,1.42,6.5),.06)
	m.box(DARK,Vector3(0,h+1.96,0),Vector3(5.94,1.7,5.94))
	m.box(OLIVE,Vector3(0,h+2.9,0),Vector3(7.28,.34,7.28),.04)
	for i in 4:
		m.push_at(Vector3.ZERO, Vector3(0,i*90,0))
		m.box(WINDOW,Vector3(0,h+1.94,3.01),Vector3(6,1.63,.06))
		for j in range(-3,3):
			m.box(OLIVE,Vector3(j,h+1.9,3.07),Vector3(.11,1.8,.14))
		m.pop()
	m.cyl(STEEL,Vector3(2,h+4.5,2),.065,3)
	m.cyl("light_red",Vector3(2,h+6.1,2),.13,.26)
	_block(host,Vector3(0,h+1.4,0),Vector3(6.5,3.4,6.5))
	_finish(host,m,1350)

# Faces are built looking out along local +Z. Keep both portals clear to
# the same width as the collidable survey wall. Side faces run unbroken.
func _facade(unit: Array, index: int, room: Dictionary) -> void:
	var site := int(unit[0])
	var role := str(unit[1])
	var xf := Transform3D(Basis(Vector3.UP,-deg_to_rad(unit[8])), Vector3(unit[2],unit[3],unit[4]))
	var w := float(unit[5])
	var d := float(unit[6])
	var h := float(unit[7])
	var open := bool(unit[9])
	var civic := site in [1,2,7]
	var home := role in ["Home","Duplex","Cottage","Trailer"]
	var hangar := role in ["Hangar", "Maintenance"]
	var tower := role == "Control tower"
	var industrial := hangar or role in ["Supply","Transport","Motor pool","Fuel","Freight","Cold store",
		"Stripping bay","Salvage","Parts","Inverter","Substation","Filter hall","Pumps","Generators",
		"Crusher","Tool crib","Kiln","Exhaust","Tow","Wash","Tires","Prototypes","Ambulance bay"]
	var gap := minf(w*.64,29 if hangar else (8 if h>=8 else 3.6))
	var door_h := h*.76 if hangar else minf(h-.35,4.5 if h>=8 else 2.95)
	if home:
		gap = 1.55
		door_h = 2.16
	var host := _host("%03d %s" % [index,role],xf)
	var m := MeshKit.new()
	var trim := OLIVE if site == 0 else "pbr_metal_painted_grey@weathered"
	if civic and not industrial:
		trim = ["pbr_planks_green@weathered","pbr_planks_red@weathered","pbr_planks_blue@weathered"][index%3]
	if role == "Screening tent":
		_tent(host,m,w,d,h,gap)
	elif tower:
		_tower(m, h)
	for face in 4:
		var end := face%2 == 0
		var l := w if end else d
		var cut := gap if end and open else 0.0
		var front := face == 0
		var rot := Basis(Vector3.UP,face*PI*.5)
		var wall := Transform3D(rot,rot.z*(d if end else w)*.5)
		m.push(wall)
		if role != "Screening tent":
			# Raised curb and local splash wear end at the jambs.
			for s: float in SIDES:
				var run := (l-cut)*.5
				var x := (l+cut)*.25*s
				m.box(CONCRETE,Vector3(x,.19,.055),Vector3(run,.68,.145))
				if industrial:
					var height := h-.91
					m.box(CORRUGATED,Vector3(x,.54+height*.5,.026),Vector3(run,height,.059))
					# Vertical standing seams carry folded sheet over the skirt.
					var divs := ceili(run/1.8)
					for j in divs:
						var rib := (cut*.5+(j+.5)*run/divs)*s
						m.box(CORRUGATED,Vector3(rib,.54+height*.5,.088),Vector3(.089,height,.092))
				elif civic:
					m.box(trim,Vector3(x,.717,.053),Vector3(run,.37,.091))
					if home:
						m.box(trim,Vector3(x,2.83,.048),Vector3(run,.15,.061))
				if not tower:
					m.box(trim,Vector3(s*(l*.5-.11),h*.5,.08),Vector3(.22,h,.195))
			# Service downpipe and stone shoe, on the return faces only.
			if not end:
				var x := l*.5-.57
				m.cyl(STEEL,Vector3(x,h*.5,.19),.086,h-.56)
				m.tube(STEEL,Vector3(x,.3,.19),Vector3(x,.12,.39),.086,.086,10)
				for y in [.43,h-.59]:
					m.box(trim,Vector3(x,y,.138),Vector3(.21,.073,.29))
			if not tower:
				var bays := floori(l/(5.85 if industrial else 4.58))
				if home and end:
					bays = 3 if l < 14 else 5
				var floors := 2 if h >= 6.65 and not industrial else 1
				for bay in bays:
					var x := (float(bay+.5)/bays-.5)*l
					if cut>0 and absf(x)<cut*.5+(2.65 if industrial else 2.18):
						continue
					if front and ((role=="Field hospital" and absf(x+10)<3.6) or (role=="Intake" and absf(x)<14.0)):
						continue
					for level in floors:
						var y := h-1.66 if industrial else 1.79+3.21*level
						var scale_x := 1.30 if industrial else (.74 if home else (.84 if civic else 1.0))
						var win := Transform3D(Basis.from_scale(Vector3(scale_x,.64 if industrial else 1,1)),Vector3(x,y,.09 if industrial else .0))
						var repair := civic and level == 0 and (index+bay*7+face*3)%5 == 0
						_repeat("Boarded" if repair else "Glazing",xf * wall * win)
						if front and home and not repair:
							for s: float in SIDES:
								m.box(trim,Vector3(x+s*1.12,y,.064),Vector3(.396,1.44,.13))
								for dy in [-.49,.49]:
									m.box(DARK,Vector3(x+s*1.12,y+dy,.134),Vector3(.34,.061,.034))
			if open and end and not hangar:
				_portal(m,gap,door_h,site == 0,trim)
				if site in [0,9,12] and (w-gap)*.5 >= 1.24:
					_repeat("Reader",xf * wall.translated_local(Vector3(-gap*.5-.66,0,.061 if industrial else 0)))
		m.pop()
	if hangar:
		_hangar(host,m,w,d,h,gap,door_h,index,open,room.id == REPAIR_BAY)
	elif home:
		_residence(host,m,d,h,trim,index,role)
	elif role == "Headquarters":
		_command(host,m,d,h)
	elif not tower and site not in [1,2,13] and role not in ["Crusher","Intake"]:
		var pos := Vector3(-w*.26,h+(.37 if open else 0.0),d*.21)
		_repeat("Cooler",xf.translated_local(pos))
		_block(host,pos+Vector3.UP*.61,Vector3(2.45,1.22,1.7),"metal")
	if site == 0 and not hangar and role != "Headquarters":
		_station(host,m,role,index,w,d,gap,door_h)
	if room.has("approach"):
		preload("res://scripts/world/badlands/cladding.gd").place(host,unit,index)
		preload("res://scripts/world/badlands/street.gd").new().dress(host,m,unit,room,index)
	_finish(host,m,1500.0 if tower else (680.0 if hangar else 315.0))

func _residence(host: Node3D,m: MeshKit,d: float,h: float,trim: String,index: int,role: String) -> void:
	var z := d*.5
	# Sun hood hung on timber brackets. No posts near the path to the door.
	var depth := .84 if role == "Trailer" else 1.41
	var half := 1.7 if role == "Trailer" else 2.12
	m.box(trim,Vector3(0,2.597,z+depth*.5),Vector3(half*2,.16,depth),.01,Vector3(9,0,0))
	m.box(STEEL,Vector3(0,2.593+depth*.08,z+.067),Vector3(half*2+.06,.29,.13))
	m.box("pbr_wood_dark@silvered",Vector3(0,2.58-depth*.08,z+depth),Vector3(half*2+.045,.21,.068))
	for s: float in SIDES:
		var x := s*(half-.29)
		m.box(trim,Vector3(x,2.11,z+.094),Vector3(.145,.903,.18))
		m.box(trim,Vector3(x,2.41,z+depth*.47),Vector3(.141,.16,depth*.91))
		m.tube(trim,Vector3(x,1.84,z+.146),Vector3(x,2.36,z+depth*.83),.077,.077,4)
	# Some occupants took down their mailboxes when the block was vacated.
	if index%3 != 0:
		m.box("pbr_metal_painted_blue@rusted",Vector3(1.35,1.2,z+.109),Vector3(.442,.306,.207),.014)
		m.box(STEEL,Vector3(1.35,1.369,z+.128),Vector3(.471,.056,.258),.009,Vector3(13,0,0))
		m.box(DARK,Vector3(1.35,1.273,z+.219),Vector3(.333,.039,.014))
	m.box(DARK,Vector3(-1.31,1.4,z+.059),Vector3(.37,.19,.12),.008)
	_sign(host,Vector3(-1.31,1.4,z+.133),str(300+index*2),.137)
	m.box(DARK,Vector3(0,h+.91,z+.037),Vector3(1.43,.68,.076))
	for i in 5:
		m.box(trim,Vector3(0,h+.664+i*.121,z+.128),Vector3(1.47,.074,.186),0,Vector3(21,0,0))

func _window(m: MeshKit, boarded: bool) -> void:
	# Opaque dark reveal behind smoked safety glazing. The survey envelope
	# remains solid. Windows are recessed relative to the outer frame.
	m.box("pbr_steel_blued",Vector3(0,0,.046),Vector3(2.38,1.34,.10))
	m.quad(WINDOW,Vector3(-1.16,-.63,.112),Vector3(-1.16,.63,.112),
		Vector3(1.16,.63,.112),Vector3(1.16,-.63,.112),Vector3.BACK)
	for s: float in SIDES:
		m.box(DARK,Vector3(s*1.16,0,.137),Vector3(.079,1.36,.109))
		m.box(DARK,Vector3(0,s*.64,.136),Vector3(2.25,.074,.115))
	m.box(DARK,Vector3(0,0,.12),Vector3(.051,1.22,.085))
	m.box(DARK,Vector3(0,.33,.127),Vector3(2.25,.041,.072))
	m.box(SILL,Vector3(0,-.727,.128),Vector3(2.54,.11,.27),.012,Vector3(4,0,0))
	m.box(STEEL,Vector3(0,.717,.21),Vector3(2.47,.041,.439),0,Vector3(6,0,0))
	if boarded:
		for i in 3:
			var tilt := [-6.0,4.0,10.0][i] as float
			m.box("pbr_wood_pine@weathered",Vector3(0,(i-1)*.428,.232+i*.04),
				Vector3(2.63,.21,.034),.004,Vector3(0,0,tilt))

func _reader(m: MeshKit) -> void:
	# Dead ID station bypassed at an open entrance. The steel trunking
	# returns into the jamb. Recesses stay shaded behind the rain lip.
	m.box(STEEL,Vector3(0,1.32,.047),Vector3(.362,.546,.097),.009)
	m.box("pbr_metal_painted_olive@damaged",Vector3(0,1.32,.105),Vector3(.347,.533,.072),.011)
	m.box(DARK,Vector3(0,1.388,.149),Vector3(.251,.162,.026),.005)
	m.box("pbr_glass_green@dirty",Vector3(0,1.388,.165),Vector3(.225,.136,.009))
	m.box(STEEL,Vector3(0,1.219,.151),Vector3(.211,.039,.029),.004)
	m.box(DARK,Vector3(0,1.219,.169),Vector3(.162,.01,.012))
	m.box(STEEL,Vector3(0,1.607,.109),Vector3(.403,.024,.228),.003,Vector3(4,0,0))
	for s: float in SIDES:
		m.cyl(STEEL,Vector3(s*.14,1.115,.144),.009,.014,10,Vector3.BACK)
		m.cyl(STEEL,Vector3(.19,1.516+.038*s,.055),.013,.39,10,Vector3.RIGHT)

func _station(host: Node3D, m: MeshKit, role: String, index: int, w: float,
		d: float,gap: float,door_h: float) -> void:
	var z := d*.5
	var span := minf(w-.6,gap+1.99)
	m.box(OLIVE,Vector3(0,door_h+.58,z+.27),Vector3(span,.772,.15),.023)
	m.box(STEEL,Vector3(0,door_h+.976,z+.234),Vector3(span+.1,.063,.49))
	_sign(host,Vector3(0,door_h+.58,z+.367),"%02d   /   %s" % [index,role.to_upper()],.45)
	if role in ["Barracks","Mess","Exchange","Laundry"]:
		# A shallow solar shade covers the walk between barracks bunks.
		m.box(OLIVE,Vector3(0,3.21,z+.91),Vector3(w-.64,.128,1.82),0,Vector3(4,0,0))
		m.box(STEEL,Vector3(0,3.07,z+1.8),Vector3(w-.59,.26,.086))
		for side: float in SIDES:
			for j in 4:
				var x := side * lerpf(gap*.5+.44,w*.5-.69,j/3.0)
				m.tube(STEEL,Vector3(x,2.69,z+.064),Vector3(x,3.086,z+1.687),.061,.061)
				m.box(DARK,Vector3(x,2.69,z+.144),Vector3(.16,.25,.248))
		_block(host,Vector3(0,3.21,z+.91),Vector3(w-.64,.22,1.82),"metal")

func _portal(m: MeshKit, gap: float, h: float, active: bool, trim: String) -> void:
	for s: float in SIDES:
		var x := s*(gap*.5+.21)
		m.box(trim,Vector3(x,h*.5,.142),Vector3(.24,h,.115),.013)
		m.box(STEEL,Vector3(x,.31,.206),Vector3(.238,.59,.038))
		if active:
			m.box(YELLOW,Vector3(x,.74,.207),Vector3(.24,.15,.025))
		var at := Vector3(x,h-.45,.223)
		m.box(DARK,at,Vector3(.24,.3,.18),.02)
		m.box("light_warm" if active else STEEL,at+Vector3.BACK*.1,Vector3(.197,.22,.04),.012)

func _cooler(m: MeshKit) -> void:
	m.box(DARK,Vector3(0,.15,0),Vector3(2.45,.3,1.69))
	m.box(CORRUGATED,Vector3(0,.72,0),Vector3(2.37,.94,1.6),.038)
	for s: float in SIDES:
		var x := s*.572
		m.cyl(DARK,Vector3(x,1.2,0),.471,.049,20)
		for j in range(-4,5):
			m.box(STEEL,Vector3(x+j*.089,1.239,0),Vector3(.03,.029,2*sqrt(.22-pow(j*.089,2))))
		m.box(DARK,Vector3(0,.67,s*.81),Vector3(2.03,.63,.04))
		for j in 5:
			m.box(CORRUGATED,Vector3(0,j*.129+.407,s*.853),Vector3(2.09,.049,.09),0,Vector3(24*s,0,0))

func _command(host: Node3D,m: MeshKit, d: float, h: float) -> void:
	# Blast shutters either side of the command plaque and glazing under
	# the roof cap. The lower awning spans the existing concrete piers.
	m.box(SILL,Vector3(0,h+4.58,-2),Vector3(28,.24,16.3),.035)
	m.box(WINDOW,Vector3(0,h+2.74,5.79),Vector3(24,1.76,.035))
	for i in range(-6,7):
		m.box(OLIVE,Vector3(i*2,h+2.74,5.84),Vector3(.12,1.94,.19))
	for s: float in SIDES:
		_crest(host,m,Vector3(s*15.47,9,d*.5+.258),3.34)
		var front := d*.5+3.5
		m.box(OLIVE,Vector3(s*9,2.042,front),Vector3(.936,2.74,.936),.024)
		m.box(STEEL,Vector3(s*9,3.49,front),Vector3(1.04,.195,1.04),.023)
		m.box(YELLOW,Vector3(s*9,.918,front),Vector3(.948,.141,.948))
		m.box(DARK,Vector3(s*9,3.38,front+.669),Vector3(.16,.16,.56))
		m.tube(STEEL,Vector3(s*9,3.37,front+.869),Vector3(s*9,3.21,front+.869),.078,.078)
		m.tube(DARK,Vector3(s*9,3.21,front+.869),Vector3(s*9,3.046,front+.869),.143,.077,14)
		# Protect the exposed service riser at the base of the gateway.
		for pipe in [0,.09]:
			m.cyl(STEEL,Vector3(s*(8.862+pipe),2.412,front+.5),.027,3.466,10)
		m.box(DARK,Vector3(s*8.922,1.346,front+.548),Vector3(.37,.494,.168),.014)
		m.box(OLIVE,Vector3(s*8.922,1.346,front+.65),Vector3(.352,.473,.052),.008)
		for y in [1.235,1.298,1.361]:
			m.box(STEEL,Vector3(s*8.922,y,front+.686),Vector3(.234,.028,.043))
		m.box("light_amber",Vector3(s*8.922,1.489,front+.68),Vector3(.091,.044,.02))
		m.box(STEEL,Vector3(0,9+s*1.39,d*.5+.136),Vector3(35.21,.087,.13))
		m.box(OLIVE,Vector3(s*20.45,9,d*.5+.16),Vector3(4.6,2.8,.29),.036)
		for i in 7:
			m.box(DARK,Vector3(s*20.45,7.96+i*.34,d*.5+.39),Vector3(4.2,.16,.185),0,Vector3(20,0,0))
		for j in 3:
			m.box("light_warm",Vector3(s*(j*3.45+1.75),4.16,d*.5+2.99),Vector3(1.69,.064,.216))
		for x in [9.0,12.0,17.0,22.0]:
			m.box(CONCRETE,Vector3(s*x,.33,d*.5+3.5 if x == 9 else d*.5+.04),
				Vector3(1.06,.69,1.05 if x == 9 else .34),.025)
		m.cyl(STEEL,Vector3(s*11.4,h+6.2,-5),.11,3.1,12)
		m.tube(STEEL,Vector3(s*11.4,h+7.7,-5),Vector3(s*11.4,h+11.5,-5),.062,.032)
		m.cyl("light_red",Vector3(s*11.4,h+11.6,-5),.11,.21)

func _tower(m: MeshKit, h: float) -> void:
	# The cab projects above the foundation. Windward glass rakes out
	# under the eaves, with a service catwalk around its lower edge.
	for i in 8:
		m.push_at(Vector3.ZERO,Vector3(0,i*45,0))
		m.box(WINDOW,Vector3(0,h+6,13.55),Vector3(10.94,3.94,.066),0,Vector3(10,0,0))
		for j in [-2, -1, 0, 1]:
			m.box(OLIVE,Vector3(j*2.78,h+6,13.63),Vector3(.15,4,.22),0,Vector3(10,0,0))
		m.box(OLIVE,Vector3(0,h+4,14.1),Vector3(12.52,.32,2.24))
		for j in range(-3,3):
			m.box(STEEL,Vector3(j*2.1,h+4.7,15.14),Vector3(.049,1.2,.049))
		for y in [4.68,5.29]:
			m.box(STEEL,Vector3(0,h+y,15.14),Vector3(12.64,.055,.055))
		m.box("light_red",Vector3(0,h+8.44,14.41),Vector3(.41,.21,.18))
		m.pop()
	for i in 4:
		m.push_at(Vector3.ZERO,Vector3(0,i*90,0))
		m.box(OLIVE,Vector3(0,(h+5.35)*.5,7.06),Vector3(2.57,h-5.35,.19))
		for s: float in SIDES:
			m.box(CONCRETE,Vector3(s*6.22,h*.5,7.11),Vector3(.79,h,.31))
			for j in 6:
				m.box(DARK,Vector3(s*3.7,6+j*4,7.09),Vector3(1.9,.64,.22))
		m.pop()
	m.cyl("light_red",Vector3(0,h+18.1,0),.29,.4)
	m.box(STEEL,Vector3(0,h+12,0),Vector3(8.1,.125,.21))
	for j in range(-6,7):
		m.cyl(STEEL,Vector3(j*.61,h+12,0),.042,1.5,8,Vector3.BACK)

# The raised roof on the southern repair bay uses the original eaves, apex
# and deck. Districts bakes this exact circular section into the roof collider.
static func _barrel_curve(w: float, sill: float) -> PackedVector2Array:
	const RISE := 4.1
	const STEPS := 48
	var half_span := w*.5+.3
	var radius := (half_span*half_span+RISE*RISE)/(2*RISE)
	var crown := sill+.41+RISE
	var profile := PackedVector2Array()
	for j in STEPS+1:
		var x := half_span*(2.0*j/STEPS-1.0)
		var y := crown-radius+sqrt(radius*radius-x*x)
		profile.append(Vector2(x,y))
	return profile

static func barrel_roof(m: MeshKit, w: float, d: float, sill: float) -> void:
	var profile := _barrel_curve(w,sill)
	profile.insert(0,Vector2(profile[0].x,sill+.12))
	profile.append(Vector2(profile[-1].x,sill+.12))
	m.extrude("pbr_metal_painted_grey@weathered",profile,d+1.1,CORRUGATED)

# Rolled fascia and clerestory glazing on each side of the number plate.
# The return over the leaf track remains above the existing clear opening.
func _repair_front(m: MeshKit, w: float, sill: float, gap: float, door_h: float) -> void:
	var arc := _barrel_curve(w,sill)
	var a := Vector3(arc[0].x,arc[0].y+.024,.61)
	for j in range(1,arc.size()):
		var b := Vector3(arc[j].x,arc[j].y+.024,.61)
		m.quad(OLIVE,a,b,b-Vector3.UP*.30,a-Vector3.UP*.30,Vector3.BACK)
		m.quad(STEEL,a,b,b-Vector3.BACK*.18,a-Vector3.BACK*.18,Vector3.UP)
		m.quad(DARK,a-Vector3.UP*.30,b-Vector3.UP*.30,
			b-Vector3(0,.30,.08),a-Vector3(0,.30,.08),Vector3.DOWN)
		a = b
	for s: float in SIDES:
		m.box(WINDOW,Vector3(15.8*s,sill+1.55,.59),Vector3(17.6,1.72,.11))
		for j in 12:
			m.box(OLIVE,Vector3(s*(7+j*1.6),sill+1.55,.676),Vector3(.081,1.8,.12))
		for y in [.69,1.55,2.41]:
			m.box(OLIVE,Vector3(15.8*s,sill+y,.683),Vector3(17.72,.093,.127))
		for support: float in [6.5,15,24.6,33,39]:
			m.tube(OLIVE,Vector3(s*support,sill+1.03,.54),
				Vector3(s*support,sill+.17,1.43),.069)
		# Tall glazing above the steel splash course flanks the folded leaves.
		# Both tracks finish outside the parked door pockets.
		var x := (gap*.5+2.62)*s
		var height := door_h-2.3
		m.box(DARK,Vector3(x+7.2*s,2.23+height*.5,.164),Vector3(14.5,height+.13,.076))
		m.box(WINDOW,Vector3(x+7.2*s,2.23+height*.5,.219),Vector3(14.4,height,.043))
		for i in 13:
			m.box(OLIVE,Vector3(x+s*i*1.2,2.23+height*.5,.27),Vector3(.12 if i%4==0 else .047,height,.095))
		for i in 8:
			m.box(STEEL,Vector3(x+7.2*s,2.23+height*i/7,.262),Vector3(14.43,.062,.061))
		m.box(OLIVE,Vector3(x+7.2*s,door_h+.14,.27),Vector3(14.54,.31,.53))
	m.box(STEEL,Vector3(0,sill+.12,.986),Vector3(w+.64,.16,1.04))
	m.box(OLIVE,Vector3(0,sill+.038,1.49),Vector3(w+.72,.231,.12))

func _hangar(host: Node3D, m: MeshKit, w: float, d: float, h: float, gap: float,
		door_h: float, index: int, open: bool, vaulted: bool) -> void:
	var lip := .2 if open else -.17
	var ridge := h+lip+4.51
	if not vaulted:
		m.cyl(STEEL,Vector3(0,ridge,0),.29,d+1.21,12,Vector3.BACK)
	for s: float in SIDES:
		# Sacrificial cladding protects the seams where ground equipment
		# rubs against the building. Stop at the folding door pockets.
		var inner := gap*.5+2.52
		var run := w*.5-inner-.24
		m.box(OLIVE,Vector3(s*(w*.5+.164),1.3,0),Vector3(.072,1.56,d-.48))
		for face: float in SIDES:
			m.box(OLIVE,Vector3(s*(inner+run*.5),1.3,face*(d*.5+.164)),Vector3(run,1.56,.072))
			m.box(STEEL,Vector3(s*(inner+run*.5),2.08,face*(d*.5+.18)),Vector3(run,.073,.099))
	# Tie the roof truss into the returned fascia at both apron doors.
	for yaw in [0,180]:
		m.push_at(Vector3.ZERO,Vector3(0,yaw,0))
		m.push_at(Vector3(0,0,d*.5))
		if vaulted:
			_repair_front(m,w,h+lip,gap,door_h)
		for s: float in SIDES:
			if not vaulted:
				var a := Vector3(s*w*.5,h+lip+.32,.572)
				var b := Vector3(0,ridge-.09,.572)
				m.tube(OLIVE,a,b,.196,.196)
				m.box(OLIVE,Vector3(s*w*.25,h+lip+.1,.52),Vector3(w*.5,.21,.15))
				for j in range(1,8):
					var p := a.lerp(b,j*.125)
					m.tube(STEEL,Vector3(p.x,h+lip+.1,.532),p,.076,.076)
					m.tube(STEEL,Vector3(p.x,h+lip+.1,.532),a.lerp(b,(j+1)*.125),.069,.069)
			if open:
				# The folded leaves park beyond the structural jamb.
				var x := s*(gap*.5+1.36)
				m.box(OLIVE,Vector3(x,door_h*.5,.182),Vector3(2.18,door_h,.27))
				for i in 5:
					m.box(DARK,Vector3(x+s*(i-2)*.42,door_h*.5,.34),Vector3(.062,door_h,.087))
				for i in 3:
					m.box(YELLOW,Vector3(x,.45+i*.4,.399),Vector3(2.16,.124,.036))
				m.box("light_amber",Vector3(x,door_h-.71,.47),Vector3(.41,.22,.154))
		if open:
			m.box(OLIVE,Vector3(0,door_h+.52,.261),Vector3(gap+5,.73,.57))
			for i in range(-3,4):
				m.box("light_warm",Vector3(i*3.9,door_h+.096,.34),Vector3(1.7,.113,.28))
		m.pop()
		m.pop()
	m.box(DARK,Vector3(0,h+lip+1.69,d*.5+.705),Vector3(12,2.01,.29),.039)
	_sign(host,Vector3(0,h+lip+1.69,d*.5+.877),"ELLIS    /    %02d" % index,1.42)

func _tent(host: Node3D,m: MeshKit,w: float,d: float,h: float,gap: float) -> void:
	const CANVAS := "pbr_fabric_tan@abandoned"
	const BINDING := "pbr_fabric_olive@weathered"
	var peak := h+3.55
	var slope := Vector2(w*.5,peak-h-.55)
	for s: float in SIDES:
		var center := Vector3(s*w*.25,(h+.55+peak)*.5,0)
		var size := Vector3(slope.length()+.38,.131,d+.62)
		m.box(CANVAS,center,size,.02,Vector3(0,0,-s*rad_to_deg(slope.angle())))
		_block(host,center,size,"fabric",-s*slope.angle())
		m.box(CANVAS,Vector3(s*(w*.5+.074),h*.5+.25,0),Vector3(.19,h+.67,d+.31))
		for j in 2:
			var dir := float(SIDES[j])
			m.box(CANVAS,Vector3(s*(w+gap)*.25,h*.5+.25,dir*(d*.5+.074)),Vector3((w-gap)*.5,h+.67,.19))
		m.poly(CANVAS,[Vector3(-w*.5,h+.54,s*(d*.5+.17)),Vector3(w*.5,h+.54,s*(d*.5+.17)),
			Vector3(0,peak,s*(d*.5+.17))],Vector3.BACK*s)
		m.box(BINDING,Vector3(0,h+.31,s*(d*.5+.15)),Vector3(gap+.1,.52,.21))
		for j in 10:
			var z := (j/9.0-.5)*d
			m.box(BINDING,Vector3(s*(w*.5+.18),h*.5+.29,z),Vector3(.075,h+.67,.21))
			m.box(BINDING,Vector3(s*w*.25,(h+.55+peak)*.5+.066,z),Vector3(slope.length()+.38,.038,.21),
				0,Vector3(0,0,-s*rad_to_deg(slope.angle())))


func _mercy_street(origin: Vector3) -> void:
	# The poured walks return at the intersections with the two north roads.
	# The dropped corners keep the whole crossing accessible to vehicles.
	for start: float in [-112,7]:
		var count := 45 if start < 0 else 50
		for side: float in [-1,1]:
			var x := start+count*1.15
			var host := _host("Street",Transform3D(Basis.IDENTITY,origin+Vector3(x,0,side*5.26)))
			var m := MeshKit.new()
			for i in count:
				var u := 2.3*(i+.5-count*.5)
				var repair := i%17==3 or i%13==0
				m.box(CONCRETE if repair else SILL,Vector3(u,-.066,0),Vector3(2.285,.184,1.67),.012)
				var drop := i<2 or i>count-3 or i%9==7
				m.box(CONCRETE,Vector3(u,-.061,-.938*side),Vector3(2.296,.17 if drop else .235,.214),.024)
				if i%15==4:
					m.box(DARK,Vector3(u,.029,-1.217*side),Vector3(1.08,.047,.351),.013)
					for j in 13:
						m.box(STEEL,Vector3(u+(j-6)*.082,.055,-1.217*side),Vector3(.041,.018,.345),.004)
				if i%8==1 or repair:
					preload("res://scripts/world/badlands/finishes.gd").mark(host,Vector3(u,.04,.72*side),Vector3(3.8,.31,2.9),i*.98,.54)
			_finish(host,m,212)
