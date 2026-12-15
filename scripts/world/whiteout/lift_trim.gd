extends RefCounted
## Freight 02. Cladding, rails and switchgear move with their parent.
## Use object-space metals so the finish stays on the car during travel.
const Structure := preload("res://scripts/world/whiteout/structure.gd")
const SLATS := 16
const PITCH := 2.49/SLATS

static func shutter(body: AnimatableBody3D, span: float) -> MultiMesh:
	var slat := MeshKit.new()
	slat.box("metal_grey",Vector3.UP*(PITCH*.5),Vector3(span,PITCH,.07))
	slat.box("steel_dark",Vector3.UP*.011,Vector3(span,.022,.092),.004)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = slat.build()
	Mats.make_still(batch.mesh)
	batch.instance_count = SLATS
	for i in SLATS:
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3.UP*PITCH*i))
	var curtain := MultiMeshInstance3D.new()
	curtain.multimesh = batch
	body.add_child(curtain)
	var edge := MeshKit.new()
	edge.box("paint_orange",Vector3.UP*.078,Vector3(span,.118,.11),.006)
	edge.box("rubber",Vector3.UP*.014,Vector3(span,.028,.125))
	install(body,edge,40)
	return batch

static func install(parent: Node3D, kit: MeshKit, reach: float) -> MeshInstance3D:
	var trim := kit.build_instance(false)
	Mats.make_still(trim.mesh)
	trim.visibility_range_end = reach
	trim.visibility_range_end_margin = 2
	parent.add_child(trim)
	return trim

static func _screws(m: MeshKit, center: Vector3, dx: float, dy: float) -> void:
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			var p := center+Vector3(dx*s,dy*t,0)
			m.cyl("steel",p,.008,.004,8,Vector3.BACK)
			m.box("steel_dark",p+Vector3.FORWARD*.003,Vector3(.011,.002,.002),0,Vector3(0,0,26*s*t))

static func cabin(car: Node3D) -> void:
	var m := MeshKit.new()
	m.box("metal_blue",Vector3(0,2.726,-1.679),Vector3(3.45,.424,.121),.009)
	# A folded liner above the replaceable pallet rub strips. The split in
	# each rail exposes the bare tube where hands and crates polish it.
	for s: int in [-1,1]:
		for j in 5:
			var z := (j-2)*.672
			m.box("metal_grey",Vector3(s*1.714,1.58,z),Vector3(.028,2.61,.662),.004)
			for y: float in [.36,2.77]:
				m.cyl("steel",Vector3(s*1.697,y,z),.013,.008,8,Vector3.RIGHT)
		m.box("steel_dark",Vector3(s*1.69,.15,0),Vector3(.078,.29,3.38),.01)
		m.box("rubber",Vector3(s*1.677,.53,0),Vector3(.062,.135,3.32),.012)
		for z: float in [-1.52,-.54,.54,1.52]:
			m.box("steel_dark",Vector3(s*1.687,1.04,z),Vector3(.036,.18,.119),.008)
			m.cyl("steel",Vector3(s*1.63,1.04,z),.033,.13,12,Vector3.RIGHT)
		m.cyl("steel",Vector3(s*1.565,1.04,0),.035,3.17,16,Vector3.BACK)
		for span in [[-1.56,-1.19],[-.86,.77],[1.25,1.56]]:
			m.tube("paint_orange",Vector3(s*1.565,1.04,span[0]),Vector3(s*1.565,1.04,span[1]),.037,-1,16)
		# Braced rear corners and two removable kick plates.
		m.box("metal_blue",Vector3(s*1.62,1.47,1.646),Vector3(.18,2.94,.19),.023)
		m.box("metal_grey",Vector3(s*.76,.265,1.702),Vector3(1.51,.51,.06),.009)
		_screws(m,Vector3(s*.76,.265,1.67),.692,.19)
		m.box("rubber",Vector3(s*.81,.054,1.65),Vector3(1.42,.09,.055))
		m.box("steel_dark",Vector3(s*1.018,1.71,1.717),Vector3(.024,2.37,.038))
		# Narrow worn runners along the direction pallets enter.
		m.box("steel",Vector3(s*.51,.002,0),Vector3(.167,.006,3.31))
		m.box("steel_dark",Vector3(s*.68,.002,0),Vector3(.012,.006,3.31))
		m.box("metal_blue",Vector3(s*1.2,2.89,0),Vector3(.11,.12,3.39))
	# Diffuser in a serviceable cage and cable drop to the call station.
	m.box("steel_dark",Vector3(0,2.91,.1),Vector3(.51,.084,2.34),.013)
	m.box("light_office",Vector3(0,2.858,.1),Vector3(.416,.038,2.245))
	for j in 8:
		m.box("metal_grey",Vector3(0,2.833,-.96+j*.302),Vector3(.47,.016,.023))
	for x: float in [-.21,.21]:
		m.cyl("steel",Vector3(x,2.517,1.682),.021,.826,12)
		for y: float in [2.19,2.76]:
			m.box("steel_dark",Vector3(x,y,1.69),Vector3(.08,.038,.085))
	# Inspected equipment and the last freight restriction, beside the controls.
	m.box("metal_blue",Vector3(0,1.41,1.603),Vector3(.699,1.33,.026),.006)
	_screws(m,Vector3(0,1.41,1.588),.31,.61)
	m.box("steel_dark",Vector3(.756,1.54,1.704),Vector3(.446,.61,.062),.006)
	m.box("paint_orange",Vector3(.756,1.78,1.668),Vector3(.396,.054,.012))
	_screws(m,Vector3(.756,1.54,1.671),.195,.275)
	var labels := Structure.new(car)
	labels.label_at("EIDOLON   /   F-02",Vector3(0,2.04,1.584),PI,.036,9)
	labels.label_at("TRANSFER HOLD",Vector3(.756,1.685,1.665),PI,.038,10)
	labels.label_at("B2   /   HELIX\n\nNO OUTBOUND\nSAMPLES",Vector3(.756,1.46,1.665),PI,.042,10)
	install(car,m,24)

static func landing(host: Node3D, height: float, stop: String) -> Label3D:
	var m := MeshKit.new()
	m.push_at(Vector3.UP*height)
	# Fixed channel guides flank the 2.76 m clear opening.
	for s: int in [-1,1]:
		m.box("metal_blue",Vector3(s*1.69,1.25,-2.139),Vector3(.587,2.49,.036),.008)
		m.box("steel",Vector3(s*1.419,1.25,-2.16),Vector3(.071,2.49,.043),.006)
		m.box("steel_dark",Vector3(s*1.69,.23,-2.166),Vector3(.558,.444,.033),.007)
		m.box("paint_orange",Vector3(s*1.69,.491,-2.166),Vector3(.558,.046,.021))
		for y: float in [.14,.37,.62,2.39]:
			m.cyl("steel",Vector3(s*1.88,y,-2.18 if y<.45 else -2.159),.022,.019,6,Vector3.BACK)
	m.box("metal_grey",Vector3(0,2.929,-2.125),Vector3(3.96,.815,.116),.018)
	m.box("metal_blue",Vector3(-1.438,2.93,-2.196),Vector3(.92,.68,.047),.012)
	m.box("steel_dark",Vector3(.026,2.93,-2.196),Vector3(1.81,.5,.05),.024)
	m.box("rubber",Vector3(.026,2.93,-2.225),Vector3(1.706,.398,.018))
	m.box("paint_orange",Vector3(1.433,2.724,-2.19),Vector3(.85,.041,.022))
	m.box("steel_dark",Vector3(1.433,2.994,-2.195),Vector3(.864,.418,.032),.008)
	m.box("steel",Vector3(0,.002,-2.056),Vector3(2.746,.01,.34))
	for j in 5:
		m.box("steel_dark",Vector3(0,.008,-1.94-j*.059),Vector3(2.73,.004,.016))
	m.cyl("steel",Vector3(1.613,2.022,-2.177),.02,1.02,12)
	for y: float in [1.57,2.34]:
		m.box("metal_grey",Vector3(1.613,y,-2.182),Vector3(.103,.042,.062))
	m.box("steel_dark",Vector3(1.65,1.32,-2.177),Vector3(.47,.425,.05),.012)
	_screws(m,Vector3(1.65,1.32,-2.204),.19,.172)
	m.pop()
	install(host,m,40)
	var face := Structure.new(host)
	face.label_at(stop,Vector3(-1.438,height+2.93,-2.225),PI,.35,39)
	face.label_at("FREIGHT\nF - 02",Vector3(1.433,height+2.994,-2.217),PI,.115,39)
	face.label_at("",Vector3(.026,height+2.93,-2.24),PI,.163,39)
	var status := host.get_child(-1) as Label3D
	status.shaded = false
	return status

static func switch_plate(button: Node3D, text: String, inside: bool) -> MeshInstance3D:
	var m := MeshKit.new()
	var offset := 0.0 if inside else .09
	var width := .52 if inside else .394
	m.box("metal_grey",Vector3(offset,0,0),Vector3(width,.224,.062),.011)
	m.box("steel_dark",Vector3(offset-.079,0,-.033),Vector3(width-.205,.16,.013),.005)
	var x := .158 if inside else .203
	m.cyl("rubber",Vector3(x,0,-.034),.079,.016,24,Vector3.BACK)
	m.cyl("steel",Vector3(x,0,-.043),.07,.012,24,Vector3.BACK)
	m.cyl("metal_white",Vector3(x,0,-.055),.048,.02,24,Vector3.BACK)
	_screws(m,Vector3(offset,0,-.032),width*.5-.017,.091)
	install(button,m,16)
	Structure.new(button).label_at(text,Vector3(offset-.079,0,-.044),PI,.098 if inside else .061,16)
	var ring := MeshKit.new()
	ring.cyl("light_amber",Vector3(x,0,-.051),.06,.008,24,Vector3.BACK)
	return install(button,ring,16)
