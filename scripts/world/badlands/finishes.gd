extends RefCounted
## Finish assemblies in metres, in the room's finished-floor frame.
const ANGLE := "pbr_metal_painted_grey@aged"
const INK := "pbr_steel_blued@aged"
const EDGE := "pbr_steel_galvanised@aged"
const ENAMEL := "pbr_metal_painted_beige@aged"
const MESH := "pbr_rubber_black@dirty"
const WHITE := "pbr_metal_painted_white@dirty"
const WORN := "pbr_metal_painted_yellow@damaged"
const DOMESTIC := ["Home","Cottage","Duplex","Trailer"]
const STRIP := "pbr_plastic_beige@aged"
const BLACK := "pbr_metal_painted_black@weathered"
const STAIN := preload("res://assets/textures/decals/grime_patch.png")
const RUN := preload("res://assets/textures/decals/drips_b.png")

static func mark(host: Node3D, pos: Vector3, extent: Vector3, yaw: float, opacity: float, wall := false) -> void:
	var stain := Decal.new()
	stain.texture_albedo = RUN if wall else STAIN
	stain.modulate = Color(.58,.46,.35,opacity)
	stain.size = extent
	stain.position = pos
	stain.rotation = Vector3(PI*.5 if wall else 0.0,yaw,0)
	stain.normal_fade = .53
	stain.upper_fade = .13
	stain.lower_fade = .11
	stain.cull_mask = 1044479
	stain.distance_fade_enabled = true
	stain.distance_fade_begin = 34
	stain.distance_fade_length = 14
	host.add_child(stain)

# Each set of automatic glass leaves parks beside the opening. A leaf parked
# indoors would clip storage, so use the exterior track behind the canopy.
static func doors(m: MeshKit, width: float, height: float, depth: float, gap: float, home: bool, clinic: bool, high: bool) -> void:
	var head := minf(height-.025,2.1 if home else (4.4 if gap>5 else 2.85))
	var bronze := "pbr_wood_oak@weathered" if home else INK
	for face in [0,180]:
		m.push_at(Vector3.ZERO,Vector3(0,face,0))
		m.push_at(Vector3(0,0,depth*.5))
		# Inside the reveal, a stepped stop, hinge mortises and strike.
		var leaf := minf(gap*.5,.97)
		for s: float in [-1,1]:
			var x := s*(gap*.5+.021)
			m.box(bronze,Vector3(x,head*.5,-.021),Vector3(.122,head,.107),.006)
			m.box(EDGE,Vector3(x-s*.052,head*.5,.183),Vector3(.024,head,.306))
			m.box(ANGLE,Vector3(x-s*.048,.16,.19),Vector3(.038,.32,.33),.006)
			if home:
				for y in [.32,1.02,1.86]:
					m.cyl("pbr_steel_brass@aged",Vector3(x-s*.048,y,-.085),.015,.113,12)
				continue
			if high or gap>5 or width < gap+2.42:
				for i in 4:
					m.box(WORN,Vector3(x,.35+.21*i,-.081),Vector3(.122,.074,.012),0,Vector3(0,0,-16))
				continue
			var t := s*(gap*.5+leaf*.5+.075)
			# Dark gasket and safety rail on the folded door, inboard face.
			var rail := WHITE if clinic else ANGLE
			for j in [-1,1]:
				m.box(rail,Vector3(t+j*(leaf*.5-.04),1.17,-.117),Vector3(.082,2.34,.078),.005)
			for y in [.14,1.02,2.29]:
				m.box(rail,Vector3(t,y,-.117),Vector3(leaf-.16,.092 if y>.2 else .28,.068),.004)
			m.box("pbr_glass_smoked@dirty",Vector3(t,1.27,-.112),Vector3(leaf-.145,1.98,.012))
			m.cyl(EDGE,Vector3(t-s*.28,1.11,-.215),.018,.57,12)
			for y in [.9,1.32]:
				m.cyl(EDGE,Vector3(t-s*.28,y,-.17),.017,.1,12,Vector3.BACK)
		m.box(bronze,Vector3(0,head,-.044),Vector3(gap+.17,.12,.15),.004)
		if not home and not high and gap < 5:
			m.box(INK,Vector3(0,2.43,-.09),Vector3(gap+leaf*2+.44,.18,.224),.012)
			m.box(EDGE,Vector3(0,2.382,-.207),Vector3(gap+leaf*2+.38,.012,.013))
			for n in 3:
				m.box("pbr_glass_frosted@aged",Vector3((n-1)*gap/3,(head+2.52)*.5,.04),Vector3(gap/3-.02,head-2.52,.02))
				m.box(ANGLE,Vector3((n-1.5)*gap/3,(head+2.52)*.5,.04),Vector3(.029,head-2.52,.06))
		m.box(EDGE,Vector3(0,.009,.184),Vector3(gap,.018,.24),.004)
		for i in 3:
			m.box(MESH,Vector3(0,.02,.11+.067*i),Vector3(gap-.09,.006,.019))
		m.pop()
		m.pop()

static func _register(m: MeshKit, p: Vector3, aged: bool) -> void:
	m.push_at(p)
	m.box(INK,Vector3.ZERO,Vector3(.87,.028,.55))
	for side: float in [-1,1]:
		m.box(ANGLE,Vector3(side*.445,-.025,0),Vector3(.032,.044,.6),.003)
		m.box(ANGLE,Vector3(0,-.025,side*.288),Vector3(.86,.044,.024))
		for dx in [-.36,.36]:
			m.cyl(INK,Vector3(dx,-.049,side*.287),.008,.008,8)
	for i in 9:
		m.box(ENAMEL if aged else WHITE,Vector3(0,-.038,(i-4)*.059),Vector3(.84,.018,.045),0,Vector3(-27,0,0))
	m.pop()

static func service(host: Node3D, m: MeshKit, w: float, d: float, h: float, unit: Array, plan: Dictionary) -> void:
	var home: bool = unit[1] in DOMESTIC
	var clinic: bool = plan.style in ["ward","screen","cold","lab"]
	var tall := h>5
	var bay: bool = unit[1] in ["Hangar","Maintenance"]
	var tent: bool = unit[1]=="Screening tent"
	var active := int(unit[0])==0
	var index := int(str(plan.id).substr(1))
	var gap := minf(unit[5]*.64,1.55 if home else (29.0 if bay else (8.0 if unit[7]>=8 else 3.6)))
	if not bay and not tent:
		doors(m,w,h,d,gap,home,clinic,tall)
	mark(host,Vector3(.34,.018,d*.5-.94),Vector3(1.69,.23,2.2),.29,.24 if active else .56)
	if home:
		_register(m,Vector3(.24,h-.02,-.91),true)
		_register(m,Vector3(-w*.26,h-.02,-d*.34),true)
		return
	# Traffic runs along a different floor finish. At each crossover
	# short lengths of brass edging meet the expansion joints.
	if not tall and not tent:
		var width := minf(gap*.46,1.44)
		var strip := "pbr_tile_teal@dirty" if clinic else ("pbr_tile_red@aged" if plan.style=="diner" else "pbr_rubber_grey@aged")
		for s: float in [-1,1]:
			m.box(strip,Vector3(s*width,.002,0),Vector3(.16,.004,d))
			m.box("pbr_steel_brass@aged",Vector3(s*(width-.133),.002,0),Vector3(.024,.004,d))
			m.box(MESH,Vector3(0,.005,s*(d*.5-.79)),Vector3(width*1.66,.01,1.34),.002)
		var cols := ceili(w/1.22)
		var rows := ceili(d/1.22)
		for i in range(1,cols):
			m.box(ANGLE,Vector3(w*(float(i)/cols-.5),h-.014,0),Vector3(.026,.028,d))
		for i in range(1,rows):
			m.box(ANGLE,Vector3(0,h-.011,d*(float(i)/rows-.5)),Vector3(w,.022,.025))
		for i in range(1,cols,5):
			for j in range(1,rows,6):
				_register(m,Vector3(w*((i+.5)/cols-.5),h-.017,d*((j+.5)/rows-.5)),not active)
	elif not tent:
		# Spirally seamed air supply, with clamp bands, return elbows
		# and suspension rods above the machinery lanes.
		for s: float in [-1,1]:
			var x := s*(w*.5-1.43)
			var y := h-(2.72 if bay else 1.24)
			m.cyl(EDGE,Vector3(x,y,0),.32,d,24,Vector3.BACK)
			var clamps := ceili(d/2.75)
			for j in clamps:
				var z := ((j+.5)/clamps-.5)*d
				m.cyl(ANGLE,Vector3(x,y,z),.339,.073,24,Vector3.BACK)
				m.cyl(INK,Vector3(x,(h+y)*.5,z),.023,h-y)
				if j%2==0:
					_register(m,Vector3(x,y-.279,z+.68),true)
	# Keep floor stains tied to specific uses and traces of fluid.
	for prop: Array in plan.fittings:
		if prop[0] in ["vehicle_chassis","engine_hoist","floor_jack","forklift","water_pump","compressor_unit","scrub_sink","washer","decon_shower"]:
			mark(host,Vector3(prop[1],.02,prop[2]+.41),Vector3(2.4,.18,1.56),index*.64+float(prop[1]),.51 if active else .76)

static func lamp(host: Node3D, p: Vector3, clinical: bool, tall: bool, shadow: bool) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = p+Vector3.DOWN*.31
	lamp.light_color = Color("fff5df") if clinical else Color("ffdda6")
	lamp.light_energy = 4.1 if tall else 2.65
	lamp.omni_range = 12.5 if tall else 7.4
	lamp.omni_attenuation = 1.05
	lamp.light_size = .24
	lamp.shadow_enabled = shadow
	lamp.shadow_bias = .055
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 45.0
	lamp.distance_fade_shadow = 22.0
	lamp.distance_fade_length = 13.0
	host.add_child(lamp)
