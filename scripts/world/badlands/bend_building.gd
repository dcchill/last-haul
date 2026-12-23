extends MapBuilding
## Measured components shared by the River Bend buildings. The shell and
## furnishings use the same local coordinate system as the plan drawings.
const Palette := preload("res://scripts/world/badlands/building_palette.gd")
const VENEER := "pbr_brick_painted@weathered"
const GALV := "pbr_steel_galvanised@weathered"
const IRON := "pbr_steel_dark@aged"
const WHITE := "pbr_metal_painted_beige@weathered"
const GREY := "pbr_metal_painted_grey@weathered"
const RED := "pbr_metal_painted_red@weathered"
const OCHRE := "pbr_metal_painted_yellow@damaged"
const GREEN := "pbr_metal_painted_olive@aged"
const SEAL := "pbr_rubber_black@aged"
const GLASS := "pbr_glass_clear@aged"
const CONCRETE := "pbr_concrete@dirty"
const BLOCK := "pbr_concrete_light@weathered"
const SIDES := [-1.,1.]
var m := MeshKit.new()
var plinth := MeshKit.new()
var fixed := StaticBody3D.new()
var kit := []
var layout: Dictionary

func begin(plan: Dictionary) -> void:
	layout = plan
	map_title = plan.name
	fixed.name = "Structure"
	fixed.set_meta("surface","concrete")
	add_child(fixed)

func solid(p: Vector3,size: Vector3,turn := Vector3.ZERO) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = m.xform*Transform3D(Basis.from_euler(turn*PI/180.),p)
	fixed.add_child(node)
	return node

func panel(key: String,p: Vector3,size: Vector3,edge := 0.) -> void:
	m.box(key,p,size,edge)
	solid(p,size)

func stencil(at: Vector3,words: String,height: float,tint := "f2e8c8",angle := 0.) -> void:
	var text := Label3D.new()
	text.transform = m.xform*Transform3D(Basis(Vector3.UP,deg_to_rad(angle)),at)
	text.text = words
	text.font_size = 88
	text.pixel_size = height/62.
	text.modulate = Color(tint)
	text.outline_size = 0
	text.shaded = true
	text.double_sided = false
	text.visibility_range_end = clampf(320*height,19.,480.)
	add_child(text)

func fitting(id: String,local: Transform3D,collide := true) -> void:
	# Live search containers own both their mesh and their collision.
	for key: String in layout.get("containers",{}):
		if layout.containers[key]==id:
			var at: Array = layout.points[key]
			if Vector2(at[0],at[1]).distance_to(Vector2(local.origin.x,local.origin.z))<.002:
				return
	# The stock pivot on some wheeled props is above the tyre contact.
	# Apply the measured offset in the local floor frame only.
	if absf(local.origin.y)<.001:
		local.origin.y += float(layout.get("floor_offsets",{}).get(id,0.))
	if KitLib.has(id):
		kit.append([id,local,{"wear":"weathered","lights":false}])
	else:
		furnish(id,local,collide,"weathered")

func furniture() -> void:
	for row: Array in layout.furniture:
		fitting(row[0],Transform3D(Basis(Vector3.UP,deg_to_rad(row[3])),Vector3(row[1],0,row[2])))

func close_shell(colors := {}) -> void:
	_surface(m,self,"Mesh",colors)
	if not plinth.is_empty():
		var finish := Node3D.new()
		finish.name = "Cladding"
		finish.set_meta("peds_building",true)
		add_child(finish)
		_surface(plinth,finish,"Skin",colors)
	add_kit(kit,Transform3D.IDENTITY,global_position.y)
	finish()

func _surface(source: MeshKit,parent: Node3D,label: String,colors: Dictionary) -> void:
	var shell := source.build_instance()
	shell.name = label
	for i in shell.mesh.get_surface_count():
		var key: String = shell.mesh.surface_get_name(i)
		if not colors.has(key):
			continue
		if colors[key] is Material:
			shell.set_surface_override_material(i,colors[key])
		else:
			shell.set_surface_override_material(i,Palette.tinted(key,colors[key]))
	shell.set_instance_shader_parameter("floor_y",global_position.y)
	parent.add_child(shell)

func light(p: Vector3,power: float,radius: float,color := "ffeabe") -> void:
	var bulb := OmniLight3D.new()
	bulb.position = m.xform*p
	bulb.omni_range = radius
	bulb.omni_attenuation = 1.35
	bulb.light_energy = power
	bulb.light_color = Color(color)
	bulb.distance_fade_enabled = true
	bulb.distance_fade_begin = 26.
	bulb.distance_fade_length = 9.
	bulb.shadow_enabled = true
	add_child(bulb)

func glazing(w: float,h: float,thick: float,panes: int,bars: int,paint := GALV,glass := GLASS) -> void:
	# Square returns, a folded drip edge, recessed glass and a pressure cap.
	var pane := solid(Vector3(0,h*.5,0),Vector3(w,h,.04))
	if layout.get("family", "") in ["house", "trade"]:
		# AR material belongs only to this window on the shared shell collider.
		pane.set_meta("ar_scan_material", "glass")
	m.box(paint,Vector3(0,.022,0),Vector3(w+.094,.055,thick+.146),.005)
	for side: float in SIDES:
		m.box(IRON,Vector3(0,.066,side*(thick*.5+.058)),Vector3(w,.019,.035),.002)
		m.box(paint,Vector3(side*(w*.5-.024),h*.5,0),Vector3(.05,h,thick+.021),.003)
	for i in panes:
		var x := (i+.5)*w/panes-w*.5
		m.box(glass,Vector3(x,h*.5,0),Vector3(w/panes-.044,h-.052,.016))
		if i:
			m.box(paint,Vector3(x-.5*w/panes,h*.5,0),Vector3(.067,h,.118),.005)
	for i in range(1,bars+1):
		m.box(paint,Vector3(0,h*i/bars-.017,0),Vector3(w,.061,.125),.004)

func jamb(w: float,h: float,depth: float,paint := GALV) -> void:
	for side: float in SIDES:
		m.box(paint,Vector3(side*(w*.5-.027),h*.5,0),Vector3(.054,h,depth+.036),.003)
		m.box(SEAL,Vector3(side*(w*.5-.06),h*.5,-.029),Vector3(.012,h,.02),.002)
	m.box(paint,Vector3(0,h-.031,0),Vector3(w,.062,depth+.036),.004)
	m.box(GALV,Vector3(0,.007,0),Vector3(w,.014,depth+.052),.003)

# Continuous masonry returns. The depth of the structural cut comes from
# the authored rough opening, independent of the finish on either side.
func masonry(part: Array,outer: String,inner: String,base: String,trim: String,band := 0.) -> void:
	var along: bool = part[0]=="x"
	var mid: float = (part[2]+part[3])*.5
	var w: float = part[3]-part[2]
	var t: float = part[4]
	var y: float = part[5]
	var h: float = part[6]-y
	var side: float = part[7]
	var at: float = part[1]
	m.push_at(Vector3(mid,y,at) if along else Vector3(at,y,mid),Vector3(0,0 if along else 90,0))
	panel(outer if side else inner,Vector3(0,h*.5,0),Vector3(w,h,t))
	for s: float in SIDES:
		if side==s:
			if y==0:
				# Isolate the exposed water table so the weather pass never
				# decorates glazing, door leaves or an interior fitting.
				plinth.push(m.xform)
				plinth.box(base,Vector3(0,.22,s*(t*.5+.036)),Vector3(w,.44,.074))
				plinth.box(base,Vector3(0,.454,s*(t*.5+.047)),Vector3(w,.059,.112),.004)
				plinth.pop()
		else:
			var depth := t*.5
			if side:
				m.box(inner,Vector3(0,h*.5,s*(depth+.007)),Vector3(w,h,.016))
				depth += .016
			if y==0:
				if band>0.:
					var low := minf(band,h)
					m.box(base,Vector3(0,low*.5,s*(depth+.008)),Vector3(w,low,.018))
					m.box(trim,Vector3(0,low-.019,s*(depth+.026)),Vector3(w,.043,.039),.003)
				m.box(trim,Vector3(0,.057,s*(depth+.027)),Vector3(w,.116,.042))
			if is_equal_approx(part[6],layout.ceiling):
				m.box(trim,Vector3(0,h-.045,s*(depth+.021)),Vector3(w,.09,.047))
	m.pop()

func at_opening(wall: Array,gap: Array) -> void:
	var along: bool = wall[0]=="x"
	var side: float = wall[5]
	var yaw := 0. if along else 90.
	if side<0:
		yaw += 180.
	var p := Vector3(gap[0],gap[2],wall[1]) if along else Vector3(wall[1],gap[2],gap[0])
	m.push_at(p,Vector3(0,yaw,0))

func pinned(w: float,h: float,depth: float,hinge: float,face: float,paint: String,pane := true) -> void:
	# A parked leaf covers part of the adjacent wall. Door hardware and
	# circulation both use the actual hinge side selected in the plan.
	var span := w-.12
	var top := h-.089
	m.push_at(Vector3(hinge*(span+.055),.014,face*(depth*.5+.067)))
	var y := top*.5
	solid(Vector3(0,y,0),Vector3(span,top,.049))
	if pane:
		for s: float in SIDES:
			m.box(paint,Vector3(.348*span*s,y,0),Vector3(.304*span,top,.049),.002)
		for row in [[0.,1.12],[1.82,top]]:
			m.box(paint,Vector3(0,(row[1]+row[0])*.5,0),Vector3(.393*span,row[1]-row[0],.049))
		m.box(GLASS,Vector3(0,1.47,0),Vector3(.39*span,.7,.01))
		for s: float in SIDES:
			m.box(IRON,Vector3(.196*span*s,1.47,0),Vector3(.029,.713,.061),.002)
			m.box(IRON,Vector3(0,1.47+.35*s,0),Vector3(.393*span,.028,.063),.002)
	else:
		m.box(paint,Vector3(0,y,0),Vector3(span,top,.049),.003)
	var x := hinge*(span*.5-.084)
	m.box(GALV,Vector3(0,.093,face*.026),Vector3(span-.04,.169,.006),.002)
	m.box(IRON,Vector3(x,.94,face*.026),Vector3(.081,.25,.012),.005)
	m.cyl(GALV,Vector3(x,.982,.053*face),.022,.061,18,Vector3.BACK)
	m.cyl(GALV,Vector3(x-hinge*.058,.982,.081*face),.015,.144,16,Vector3.RIGHT)
	for k in [.19,1.,top-.21]:
		m.cyl(GALV,Vector3(-span*hinge*.5,k,-face*.021),.015,.128,12)
	m.pop()

# Shallow roof curb and flashed ventilation. A motor housing, louvres and
# fan guard sit between the supply and return boots.
func cooler(p: Vector3,yaw := 0.) -> void:
	m.push_at(p,Vector3(0,yaw,0))
	panel(SEAL,Vector3(0,.088,0),Vector3(2.04,.176,1.259),.013)
	panel(WHITE,Vector3(0,.603,0),Vector3(1.922,.884,1.151),.012)
	m.box(GALV,Vector3(0,1.063,0),Vector3(1.966,.057,1.207),.006)
	m.cyl(IRON,Vector3(-.341,1.092,0),.477,.032,32)
	for i in range(-7,8):
		var z := .061*i
		m.cyl(GALV,Vector3(-.341,1.121,z),.007,2.*sqrt(.476*.476-z*z),8,Vector3.RIGHT)
	for s: float in SIDES:
		m.box(IRON,Vector3(-.323,.609,.577*s),Vector3(1.108,.624,.022))
		for i in 11:
			m.box(GREY,Vector3(-.323,.321+.056*i,.591*s),Vector3(1.118,.045,.04),0,Vector3(-31*s,0,0))
		m.box(GALV,Vector3(.579,.625,.581*s),Vector3(.556,.665,.038),.004)
		m.box(IRON,Vector3(.773,.604,.604*s),Vector3(.046,.12,.036),.005)
	m.box(GALV,Vector3(1.462,.498,0),Vector3(1.079,.594,.749),.035)
	m.box(GALV,Vector3(1.757,.207,0),Vector3(.545,.404,.741),.027)
	for x in [1.031,1.582,1.954]:
		m.box(IRON,Vector3(x,.492,0),Vector3(.025,.639,.78),.009)
	m.pop()

func borrowed_light(points: Array,mask: int) -> void:
	for visual: VisualInstance3D in find_children("*","VisualInstance3D",true,false):
		visual.layers |= mask
	for point: Vector3 in points:
		light(point,.53,5.83,"ffebce")
		var bounce := get_child(-1) as OmniLight3D
		bounce.add_to_group("mercy_daylight")
		bounce.light_cull_mask = mask
		bounce.shadow_caster_mask = mask

func conduit(p: Vector3,yaw: float,h: float) -> void:
	m.push_at(p,Vector3(0,yaw,0))
	for n in 3:
		var x := (n-1)*.144
		m.cyl(GALV,Vector3(x,h*.5,.069),.023,h,12)
		for y in [.38,.97,2.26,h-.15]:
			m.cyl(IRON,Vector3(x,y,.069),.029,.046,12)
			m.box(GALV,Vector3(x,y,.022),Vector3(.087,.048,.061),.004)
	m.box(GREY,Vector3(0,1.53,.11),Vector3(.533,.691,.217),.012)
	m.box(GALV,Vector3(0,1.537,.222),Vector3(.504,.657,.038),.007)
	m.cyl(IRON,Vector3(0,1.637,.265),.116,.058,19,Vector3.BACK)
	m.cyl(WHITE,Vector3(0,1.637,.301),.093,.033,18,Vector3.BACK)
	m.box(SEAL,Vector3(.172,1.366,.26),Vector3(.033,.152,.062),.006)
	m.pop()

func steps(at: Vector3,yaw: float,w: float,count: int,rise: float,landing := 1.52,rail_start := .26) -> void:
	m.push_at(at,Vector3(0,yaw,0))
	panel(BLOCK,Vector3(0,-.371,landing*.5),Vector3(w,.742,landing),.009)
	for i in range(1,count+1):
		var z := landing+.38*i-.19
		panel(BLOCK,Vector3(0,-rise*i-.251,z),Vector3(w,.502,.38),.008)
		m.box(CONCRETE,Vector3(0,-rise*i-.02,z+.17),Vector3(w-.03,.04,.064),.005)
	for s: float in SIDES:
		var x := s*(w*.5-.122)
		var end := Vector3(x,.936-rise*count,landing+.38*count)
		for p in [Vector3(x,.936,rail_start),Vector3(x,.936,landing),end]:
			m.cyl(GREY,p-Vector3.UP*.469,.031,.938,16)
			m.cyl(IRON,p-Vector3.UP*.917,.081,.036,18)
		for drop in [0.,.392]:
			var y: float = .936-drop
			m.tube(GREY,Vector3(x,y,rail_start),Vector3(x,y,landing),.035,.035,16)
			m.tube(GREY,Vector3(x,y,landing),end-Vector3.UP*drop,.035,.035,16)
			m.sphere(GREY,Vector3(x,y,landing),Vector3.ONE*.035,2)
		solid(Vector3(x,.462,(landing+.38*count+rail_start)*.5),Vector3(.063,.952,landing+.38*count-rail_start))
	m.pop()

