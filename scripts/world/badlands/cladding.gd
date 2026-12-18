extends RefCounted
## Applied masonry, maintenance kick plates and cast water tables. Dimensions
## follow the survey envelope and the glazed openings in architecture.gd.
const HOMES := ["Home","Cottage","Duplex","Trailer"]
const SHEDS := ["Hangar","Maintenance","Supply","Transport","Motor pool","Fuel","Freight","Cold store",
	"Stripping bay","Salvage","Parts","Inverter","Substation","Filter hall","Pumps","Generators",
	"Crusher","Tool crib","Kiln","Exhaust","Tow","Wash","Tires","Prototypes","Ambulance bay"]
const PLINTH := "pbr_concrete@dirty"
const CAST := "pbr_concrete_dark@weathered"
const COPPER := "pbr_brick_red@aged"
const UMBER := "pbr_brick_dark@weathered"
const OCHRE := "pbr_brick_repair@weathered"
const IVORY := "pbr_brick_painted@aged"
const SAGE := "pbr_metal_painted_olive@aged"
const SHALE := "pbr_metal_painted_grey@weathered"
const STEEL := "pbr_steel_galvanised@aged"
const CLAY := "pbr_drywall_cream@weathered"
const LIME := "pbr_drywall_white@aged"

# Local palette only. Keep the library maps and wear response, with a larger
# module for split-face block and a fine aggregate on the lime-painted stucco.
const RECIPES := {
	PLINTH: {"tint":"8f7e68","normal_depth":.73,"foot":.61},
	CAST: {"tint":"b7a588","normal_depth":.42,"streaks":.21},
	COPPER: {"tint":"ab7655","normal_depth":.69,"repeats":.45},
	UMBER: {"tint":"785640","normal_depth":.63,"repeats":.45},
	OCHRE: {"tint":"b98a63","normal_depth":.66,"repeats":.5},
	IVORY: {"tint":"c1ad8e","normal_depth":.52,"repeats":.45},
	CLAY: {"tint":"c9ac89","normal_depth":.61,"repeats":.78},
	LIME: {"tint":"d3c5a9","normal_depth":.59,"repeats":.78},
	SAGE: {"tint":"666852","chips":.25,"fade":.15},
	SHALE: {"tint":"716c61","rust_stain":.31,"chips":.33},
}
static var finishes := {}

static func industrial(role: String) -> bool:
	return role in SHEDS

static func gap(unit: Array) -> float:
	if unit[1] in HOMES:
		return 1.55
	var limit := 29.0 if unit[1] in ["Hangar","Maintenance"] else (8.0 if unit[7]>=8 else 3.6)
	return minf(unit[5]*.64,limit)

static func _material(key: String) -> ShaderMaterial:
	if not finishes.has(key):
		var mat := PbrLib.get_mat(key,PbrLib.Mapping.OBJECT).duplicate() as ShaderMaterial
		mat.resource_name = "Badlands "+key
		for param: String in RECIPES.get(key,{}):
			var value: Variant = RECIPES[key][param]
			mat.set_shader_parameter(param,Color(value) if param=="tint" else value)
		finishes[key] = mat
	return finishes[key]

static func place(host: Node3D, unit: Array, index: int) -> void:
	var role := str(unit[1])
	if role in ["Control tower","Screening tent"]:
		return
	var site := int(unit[0])
	var hangar := role in ["Hangar","Maintenance"]
	var shed := industrial(role)
	var home := role in HOMES
	var civic := site in [1,2,7]
	var course := COPPER if site==0 else (IVORY if site in [9,11,13] else OCHRE)
	var paint := CLAY if (index+site)%3==0 else LIME
	var curb := PLINTH if shed else (UMBER if index%3==0 else OCHRE)
	var m := MeshKit.new()
	var h := float(unit[7])
	for face in 4:
		var end := face%2==0
		var l := float(unit[5] if end else unit[6])
		var depth := float(unit[6] if end else unit[5])
		var rot := Basis(Vector3.UP,face*PI*.5)
		m.push(Transform3D(rot,rot.z*(depth*.5)))
		# The sliding hangar leaves park outside the door jamb. Keep their
		# folding pockets unobstructed as well as the actual opening.
		var cut := gap(unit)*.5 if end and unit[9] else 0.0
		var edge := l*.5-.206
		var first := cut+(2.53 if hangar else .238) if cut>0 else -edge
		var runs := [Vector2(first,edge)]
		if cut>0:
			runs.append(Vector2(-edge,-first))
		for run: Vector2 in runs:
			if run.y-run.x<.18:
				continue
			_plinth(m,run,curb)
			if shed:
				# The aircraft bays already have tall armour and a rail.
				_guard(m,run,hangar,SAGE if site==0 else SHALE)
			else:
				var base := .91 if civic else .544
				_facing(m,run,base,h,home,paint,course,l,cut,civic,role if face==0 else "")
		if cut>0 and not shed:
			# Carry the same coursing across the lintel, above the opening.
			var head := 2.185 if home else (4.53 if h>=8 else 2.98)
			_facing(m,Vector2(-first,first),head,h,home,paint,course,l,cut,civic,"",head)
		m.pop()
	if m.is_empty():
		return
	var finish := Node3D.new()
	finish.name = "Cladding"
	finish.set_meta("peds_building",true)
	host.add_child(finish)
	var skin := m.build_instance()
	skin.name = "Skin"
	for i in skin.mesh.get_surface_count():
		skin.mesh.surface_set_material(i,_material(skin.mesh.surface_get_name(i)))
	skin.visibility_range_end = 680.0 if hangar else 315.0
	skin.visibility_range_end_margin = 22.0
	skin.set_instance_shader_parameter("floor_y",host.position.y)
	finish.add_child(skin)

# One outward face per finish layer. Fold the cap to create a shadow line
# and a sloped water-shedding face even as the optional wear pass fades out.
static func _sheet(m: MeshKit, key: String, run: Vector2, low: float, top: float, z: float) -> void:
	if run.y-run.x<.008 or top-low<.008:
		return
	m.quad(key,Vector3(run.x,low,z),Vector3(run.y,low,z),
		Vector3(run.y,top,z),Vector3(run.x,top,z),Vector3.BACK)

static func _lip(m: MeshKit, key: String, run: Vector2, y: float, inner: float, outer: float, height: float) -> void:
	_sheet(m,key,run,y-height,y,outer)
	m.quad(key,Vector3(run.x,y,outer),Vector3(run.y,y,outer),
		Vector3(run.y,y+.015,inner),Vector3(run.x,y+.015,inner),Vector3.UP)
	m.quad(key,Vector3(run.x,y-height,outer),Vector3(run.y,y-height,outer),
		Vector3(run.y,y-height,inner),Vector3(run.x,y-height,inner),Vector3.DOWN)
	for x: float in [run.x,run.y]:
		m.quad(key,Vector3(x,y-height,inner),Vector3(x,y-height,outer),
			Vector3(x,y,outer),Vector3(x,y+.015,inner),Vector3.RIGHT if x==run.y else Vector3.LEFT)

static func _plinth(m: MeshKit, run: Vector2, key: String) -> void:
	_sheet(m,PLINTH,run,-.056,.124,.144)
	_sheet(m,key,run,.124,.482,.144)
	_lip(m,CAST,run,.519,.091,.169,.051)

static func _guard(m: MeshKit, run: Vector2, hangar: bool, color: String) -> void:
	var high := 2.01 if hangar else 1.176
	var z := .216 if hangar else .149
	var count := ceili((run.y-run.x)/3.61)
	var spacing := (run.y-run.x)/count
	for i in count:
		var x := run.x+i*spacing
		_sheet(m,color,Vector2(x+.009,x+spacing-.009),.54,high,z)
		if i:
			_sheet(m,STEEL,Vector2(x-.009,x+.009),.54,high,z-.005)
	if not hangar:
		_lip(m,STEEL,run,high+.022,.061,z+.027,.038)

static func _facing(m: MeshKit, run: Vector2, base: float, h: float, home: bool,
		paint: String, course: String, length: float, cut: float, civic: bool, front: String, head := 0.0) -> void:
	var wall := paint if home else course
	_sheet(m,wall,run,base,1.026,.042)
	# A return past each outer frame sits behind the existing sill and
	# drip edge. Leave the entire glazing plane untouched.
	var bays := floori(length/4.58)
	if home and cut>0:
		bays = 3 if length<14 else 5
	var jamb := 1.19*(.74 if home else (.84 if civic else 1.0))
	var levels := 2 if h>=6.65 else 1
	for level in levels:
		var low := maxf(head,1.026+level*3.21)
		var top := 2.548+level*3.21
		var left := run.x
		for bay in bays:
			var x := ((bay+.5)/bays-.5)*length
			if cut>0 and absf(x)<cut+2.18:
				continue
			if (front=="Field hospital" and absf(x+10)<3.6) or (front=="Intake" and absf(x)<14.0):
				continue
			if x+jamb<=run.x or x-jamb>=run.y:
				continue
			_sheet(m,wall,Vector2(left,x-jamb),low,top,.042)
			left = x+jamb
		_sheet(m,wall,Vector2(left,run.y),low,top,.042)
		if home:
			_sheet(m,wall,run,top,2.76,.042)
			_sheet(m,paint,run,2.9,h-.105,.042)
		else:
			var end := h-.19 if level==levels-1 else 1.026+(level+1)*3.21
			_sheet(m,wall,run,maxf(head,top),top+.214,.042)
			_sheet(m,paint,run,maxf(head,top+.214),end,.042)
			if top+.116>head:
				_lip(m,CAST,run,top+.221,.035,.093,.105)
			_sheet(m,UMBER,run,maxf(head,end-.198),end-.037,.059)
