extends RefCounted
## All supports sit inside the existing 2.2 x 2.1 m case reservation.
## Keep the full lid arc and the player-facing edge of the trigger clear.

const DEPOT := ["depot","motor","plant","apron","work","power"]
const CLINICAL := ["ward","screen","cold","lab"]
const GALV := "pbr_steel_galvanised@aged"
const DARK := "pbr_steel_dark@dirty"
const RUBBER := "pbr_rubber_black@dirty"
const TICKET := "pbr_paper_offwhite@aged"
const SIDES := [-1.0,1.0]
static var meshes := {}

static func height(room: Dictionary, role: String) -> float:
	if not room.get("revised",false) or role in ["Cottage","Home","Duplex","Trailer"]:
		return 0.0
	if room.style in DEPOT:
		return .161
	if room.style in CLINICAL:
		return .697
	if room.style in ["refuge","quarters","store","diner"]:
		return .388
	return .618

static func place(root: Node3D, floor_xf: Transform3D, room: Dictionary, site: int, rise: float) -> void:
	var pallet: bool = room.style in DEPOT
	var clinical: bool = room.style in CLINICAL
	var paint := "pbr_stainless_brushed@aged" if clinical else ("pbr_metal_painted_olive@aged" if site==0 else "pbr_metal_painted_blue@weathered")
	var key := "%s_%.3f"%["timber" if pallet else paint,rise]
	if not meshes.has(key):
		var m := MeshKit.new()
		if pallet:
			_skid(m)
		else:
			_stand(m,rise,paint,clinical)
		meshes[key] = m.build()
	var table := MeshInstance3D.new()
	table.name = room.id+" Stores"
	table.mesh = meshes[key]
	table.transform = floor_xf
	table.visibility_range_end = 123.0
	table.visibility_range_end_margin = 6.0
	table.set_instance_shader_parameter("floor_y",floor_xf.origin.y)
	root.add_child(table)
	var body := StaticBody3D.new()
	body.set_meta("surface","wood" if pallet else "metal")
	body.set_meta("thickness",.034 if pallet else .012)
	body.set_meta("pen_resist",5.0 if pallet else 15.0)
	var solids := []
	if pallet:
		solids.append([Vector3(0,rise*.5,0),Vector3(1.68,rise,1.14)])
	else:
		solids.append([Vector3(0,rise-.032,0),Vector3(1.676,.064,1.138)])
		solids.append([Vector3(0,.135,0),Vector3(1.504,.042,.932)])
		for s: float in SIDES:
			for t: float in SIDES:
				solids.append([Vector3(.766*s,rise*.5,.482*t),Vector3(.064,rise,.064)])
	Zone.add_boxes(body,solids,Transform3D.IDENTITY)
	table.add_child(body)
	var slip := Label3D.new()
	slip.font_size = 60
	slip.pixel_size = .00069
	slip.position = Vector3(0,rise-.071,.527 if not pallet else .576)
	slip.text = "%s   /   %s"%[room.id,("CLINICAL" if clinical else ("FREIGHT" if pallet else "STORES"))]
	slip.shaded = true
	slip.modulate = Color("272b29")
	slip.double_sided = false
	slip.visibility_range_end = 13
	slip.outline_size = 0
	table.add_child(slip)

static func _skid(m: MeshKit) -> void:
	# Three fork runners w/ bearer blocks, two-way entry, loose replacement
	# board and nail heads in the ends of each slat.
	const PINE := "pbr_wood_pine@aged"
	const OAK := "pbr_wood_oak@weathered"
	for x: float in [-.716,0,.716]:
		m.box(OAK,Vector3(x,.012,0),Vector3(.178,.024,1.14),.003)
		for z: float in [-.474,0,.474]:
			m.box(PINE,Vector3(x,.066,z),Vector3(.161,.084,.178),.004)
		m.box(OAK,Vector3(x,.12,0),Vector3(.164,.024,1.14),.002)
	for j in 7:
		var z := (j-3)*.166
		m.box(OAK if j in [0,3,5] else PINE,Vector3(0,.1465,z),Vector3(1.68,.029,.144),.003)
		for s: float in SIDES:
			for t: float in SIDES:
				m.cyl(DARK,Vector3(s*.726,.161,z+t*.039),.006,.002,10)
	m.box(TICKET,Vector3(0,.09,.566),Vector3(.456,.088,.013),.002)
	for s: float in SIDES:
		m.cyl(DARK,Vector3(.212*s,.091,.574),.006,.003,10,Vector3.BACK)

static func _stand(m: MeshKit, rise: float, paint: String, clinical: bool) -> void:
	# Folded top, braced tube legs and a lower rack for removable bins.
	m.box(GALV,Vector3(0,rise-.039,0),Vector3(1.678,.049,1.138),.007)
	m.box(RUBBER,Vector3(0,rise-.007,0),Vector3(1.555,.014,1.055),.004)
	m.box(paint,Vector3(0,.134,0),Vector3(1.533,.042,.948),.005)
	for s: float in SIDES:
		m.box(paint,Vector3(0,rise-.082,s*.477),Vector3(1.503,.081,.056),.004)
		m.box(paint,Vector3(s*.766,rise-.082,0),Vector3(.056,.081,.936),.004)
		for t: float in SIDES:
			var foot := Vector3(.766*s,0,.482*t)
			m.cyl(RUBBER,foot+Vector3.UP*.018,.049,.036,16)
			m.cyl(GALV,foot+Vector3.UP*.053,.021,.047,12)
			m.box(paint,foot+Vector3.UP*(rise*.5),Vector3(.061,rise-.116,.061),.006)
			m.cyl(GALV,foot+Vector3(0,rise-.092,.032*t),.009,.013,6,Vector3.BACK)
	m.box(DARK,Vector3(0,rise-.071,.511),Vector3(.491,.083,.019),.003)
	m.box(TICKET,Vector3(0,rise-.071,.522),Vector3(.471,.069,.004))
	if rise>.45:
		m.tube(DARK,Vector3(-.754,.154,-.485),Vector3(.754,rise-.1,-.485),.013)
		m.tube(DARK,Vector3(.754,.154,-.452),Vector3(-.754,rise-.1,-.452),.013)
		for s: float in SIDES:
			var tub := "pbr_plastic_white@dirty" if clinical else "pbr_plastic_grey@aged"
			var x := s*.339
			m.box(tub,Vector3(x,.255,.106),Vector3(.566,.2,.517),.014)
			m.box(paint,Vector3(x,.354,.106),Vector3(.583,.043,.53),.007)
			m.box(DARK,Vector3(x,.275,.366),Vector3(.144,.041,.01),.004)
			m.box(TICKET,Vector3(x-.184,.242,.369),Vector3(.079,.066,.007),.002)
