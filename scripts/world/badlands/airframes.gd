extends RefCounted
## Four stages of stripping a transport for parts. Tail, wings, skins and
## recovered spares stay inside each 43 x 36 m exclusion in the survey.
const SKIN := "pbr_metal_painted_white@damaged"
const PRIMER := "pbr_metal_painted_olive@weathered"
const STEEL := "pbr_steel_galvanised@weathered"
const DARK := "pbr_metal_painted_black@damaged"
const OXIDE := "pbr_steel_dark@rusted"
const RESCUE := "pbr_metal_painted_yellow@damaged"
const SIDES := [-1.0,1.0]

func place(root: Node3D, xf: Transform3D, index: int, cache: Dictionary) -> void:
	var stage := index%4
	var key := "transport%d" % stage
	if not cache.has(key):
		var main := MeshKit.new()
		var trim := MeshKit.new()
		var paint := SKIN if stage < 2 else "pbr_metal_painted_beige@weathered"
		_fuselage(main,trim,stage,paint)
		for s: float in SIDES:
			_wing(main,trim,s,stage,paint)
		_salvage(main,trim,stage)
		var shell := main.build()
		cache[key] = [shell,shell.create_trimesh_shape(),trim.build()]
	var node := MeshInstance3D.new()
	node.name = "airframe"
	node.mesh = cache[key][0]
	node.transform = xf
	node.visibility_range_end = 2300
	node.visibility_range_end_margin = 120
	node.set_instance_shader_parameter("floor_y",xf.origin.y)
	root.add_child(node,true)
	var body := StaticBody3D.new()
	body.set_meta("surface","metal")
	var shape := CollisionShape3D.new()
	shape.shape = cache[key][1]
	body.add_child(shape)
	node.add_child(body)
	var hardware := MeshInstance3D.new()
	hardware.mesh = cache[key][2]
	hardware.visibility_range_end = 155
	hardware.visibility_range_end_margin = 24
	hardware.set_instance_shader_parameter("floor_y",xf.origin.y)
	node.add_child(hardware)
	for s: float in SIDES:
		var serial := Label3D.new()
		serial.text = "WJ   •   %03d" % (index*7)
		serial.font_size = 80
		serial.pixel_size = .006
		serial.modulate = Color("302c27")
		serial.shaded = true
		serial.outline_size = 0
		serial.double_sided = false
		serial.position = Vector3(s*2.738,2.36,-7.41)
		serial.rotation.y = s*PI*.5
		serial.visibility_range_end = 116
		node.add_child(serial)

func _fuselage(m: MeshKit, t: MeshKit, stage: int, paint: String) -> void:
	# Loft diameter and centreline independently through the upswept ramp,
	# pressure cabin and rounded radome. Match arc counts across the seams.
	var stations := [Vector3(-17.8,4.19,.36),Vector3(-16,4.07,.93),
		Vector3(-13,3.48,1.76),Vector3(-10,2.49,2.73),
		Vector3(10,2.49,2.73),Vector3(11.69,2.47,2.59),
		Vector3(12.98,2.29,2.25),Vector3(14.57,2.14,1.63),
		Vector3(15.87,2.08,1.21),Vector3(16.62,2.04,.65),Vector3(16.86,2.04,.16)]
	for i in stations.size()-1:
		var a: Vector3 = stations[i]
		var b: Vector3 = stations[i+1]
		var finish := DARK if i>=8 else (STEEL if i<2 else paint)
		# Rings are vertical even where the centreline rises. Tilting each
		# ring with its segment opens a wedge of daylight under the tail.
		var surface := m._surf(finish)
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		for j in 48:
			for pair: Vector2i in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),
						Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
				var angle := (j+pair.y+.5)*TAU/48
				var ring: Vector3 = stations[i+pair.x]
				var radial := Vector3(sin(angle),cos(angle),0)
				vertices.append(Vector3(0,ring.y,ring.x)+ring.z*radial)
				radial.z = (a.z-b.z+(a.y-b.y)*radial.y)/(b.x-a.x)
				normals.append(radial.normalized())
		MeshKit.append(surface,vertices,normals)
	m.cyl(DARK,Vector3(0,4.19,-17.8),.36,.055,24,Vector3.BACK)
	m.cyl(DARK,Vector3(0,2.04,16.86),.16,.024,24,Vector3.BACK)
	var clipped := stage==3
	m.push_at(Vector3.ZERO,Vector3(0,-90,0))
	m.extrude(PRIMER,PackedVector2Array([Vector2(-16.7,4.1),Vector2(-10,4.1),
		Vector2(-12 if clipped else -14.6,6 if clipped else 9.7),
		Vector2(-17 if clipped else -17.8,6.4 if clipped else 9.7)]),.47)
	if not clipped:
		m.extrude(RESCUE,PackedVector2Array([Vector2(-17.68,9.06),Vector2(-14.14,9.06),
			Vector2(-14.4,9.4),Vector2(-17.76,9.4)]),.495)
	m.pop()
	for z in [-9.2,-5.9,-2.5,1.3,4.7,8.9]:
		t.tube(STEEL,Vector3(0,2.49,z),Vector3(0,2.49,z+.034),2.744,2.744,48,false)
	for s: float in SIDES:
		# Raked panes wrap around the flight deck between steel mullions.
		var top := [Vector3(0,4.55,13.84),Vector3(1.28,4.38,13.36),
			Vector3(1.78,4.29,12.37),Vector3(1.99,4.39,11.22)]
		var low := [Vector3(0,3.84,15.14),Vector3(1.49,3.68,14.14),
			Vector3(2.2,3.52,12.51),Vector3(2.49,3.53,11.22)]
		var sill := Vector3(0,2.31,12.11)
		for j in 4:
			top[j].x *= s
			low[j].x *= s
		for j in 3:
			m.quad(DARK,top[j],low[j],low[j+1],top[j+1],Vector3(s,1,1))
			# Return the windscreen fairings into the curved skin. From
			# ground level the lower sill is visible below the centre panes.
			m.quad(paint,low[j],low[j+1],low[j+1].lerp(sill,.32),low[j].lerp(sill,.32),Vector3(s,-1,1))
			m.quad(paint,top[j],top[j+1],top[j+1].lerp(sill,.32),top[j].lerp(sill,.32),Vector3(s,1,-1))
			if j>0 or s>0:
				t.tube(STEEL,top[j],low[j],.047)
			t.tube(STEEL,low[j],low[j+1],.03)
		m.quad(paint,top[3],low[3],low[3].lerp(sill,.32),top[3].lerp(sill,.32),Vector3.FORWARD)
		t.push_at(Vector3(2.725*s,2.49,0),Vector3(0,s*90,0))
		for i in 12:
			if i in [0,4,5,6,11]: continue
			var x := i*1.42-7.6
			if absf(x*s-4.3)<1.12: continue
			t.cyl(STEEL,Vector3(x,.48,-.058),.298,.11,20,Vector3.BACK)
			t.cyl(DARK,Vector3(x,.48,.004),.245,.018,20,Vector3.BACK)
		t.pop()
		for z in [-4.3,8.06]:
			t.push_at(Vector3(s*2.64,2.25,z),Vector3(0,s*90,0))
			t.box(DARK,Vector3.ZERO,Vector3(1.32,2.22,.19),.083)
			t.box(paint,Vector3(0,0,.081),Vector3(1.25,2.15,.082),.039)
			t.cyl(DARK,Vector3(0,.52,.126),.214,.024,24,Vector3.BACK)
			t.box(DARK,Vector3(.39,-.14,.13),Vector3(.291,.126,.034),.012)
			t.box(RESCUE,Vector3(.39,-.14,.169),Vector3(.232,.067,.067),.009)
			for i in 3:
				t.box(STEEL,Vector3(-.64,.71-i*.73,.105),Vector3(.118,.21,.092),.012)
				t.cyl(OXIDE,Vector3(-.64,.71-i*.73,.143),.028,.24,10)
			t.pop()

func _wing(m: MeshKit,t: MeshKit,s: float,stage: int,paint: String) -> void:
	var stripped := (stage==1 and s<0) or (stage==2 and s>0)
	var tip := 8.75 if stripped else 20.44
	# Continuous tapered sections with a rolled leading edge and thin flap.
	for tail in [false,true]:
		if tail and stage==3 and s>0: continue
		var end := 7.95 if tail else tip
		var last: Array[Vector3] = []
		for u: float in [0.0,1.0]:
			var y := 4.06+u*.57 if tail else 3.1+u*.78
			var z := -12.3-u*3.38 if tail else 4.3-u*end*.34
			var chord := 3.9-u*1.82 if tail else 8.1-u*end*.266
			var x := s*lerpf(0.0,end,u)
			var ring: Array[Vector3] = []
			for v in [Vector2(0,0),Vector2(.034,.041),Vector2(.28,.063),
					Vector2(.68,.034),Vector2(1,.004),Vector2(1,-.009),Vector2(.21,-.049),Vector2(.03,-.033)]:
				ring.append(Vector3(x,y+chord*v.y,z-chord*v.x))
			if not last.is_empty():
				for i in ring.size():
					var j := (i+1)%ring.size()
					var hint := (ring[i]+ring[j])*.5-Vector3(x,y,z-chord*.39)
					m.quad(STEEL if i in [0,4,7] else paint,last[i],last[j],ring[j],ring[i],hint)
				m.poly(OXIDE if stripped else PRIMER,ring,Vector3.RIGHT*s)
			last = ring
	if stripped:
		for z in [-3.65,-2.68,-1.45,.31]:
			m.box(OXIDE,Vector3(s*9.53,3.84,z),Vector3(1.84,.165,.139),.016,Vector3(0,s*5,0))
	m.box(PRIMER,Vector3(s*6.73,2.87,1.44),Vector3(.43,1.04,3.06),.065)
	var offset := Vector3(s*6.73,1.365,0)
	if stripped:
		offset = Vector3(s*10.7,1.267,7.4)
	var rot := Vector3(0,s*22 if stripped else 0,0)
	m.push_at(offset,rot)
	t.push_at(offset,rot)
	for section in [[-.92,.98,.26,1.22],[.26,1.22,2.79,1.37],[2.79,1.37,3.22,1.32],[3.22,1.32,3.29,1.19]]:
		m.tube(STEEL if section[0]>2 else (OXIDE if stripped else PRIMER),
			Vector3(0,0,section[0]),Vector3(0,0,section[2]),section[1],section[3],32,false)
	m.cyl(DARK,Vector3(0,0,-.91),.98,.077,32,Vector3.BACK)
	m.cyl(DARK,Vector3(0,0,2.57),1.31,.43,32,Vector3.BACK)
	for i in 32:
		var a := Vector3.RIGHT.rotated(Vector3.BACK,(i+.5)*TAU/32)*1.19
		var b := a.rotated(Vector3.BACK,TAU/32)
		m.quad(DARK,a+Vector3.BACK*2.76,b+Vector3.BACK*2.76,
			b+Vector3.BACK*3.29,a+Vector3.BACK*3.29,-a)
	for i in 24:
		t.push_at(Vector3(0,0,2.81),Vector3(0,0,i*15))
		t.quad(OXIDE,Vector3(0,.21,0),Vector3(.176,.2,.032),
			Vector3(.097,1.15,.162),Vector3(-.145,1.15,.019),Vector3.BACK)
		t.pop()
	t.tube(PRIMER,Vector3(0,0,2.78),Vector3(0,0,3.17),.37,.127,24)
	for z in [.36,2.57]:
		t.cyl(STEEL,Vector3(0,0,z),1.277+z*.041,.061,32,Vector3.BACK)
	m.pop()
	t.pop()

func _salvage(m: MeshKit,t: MeshKit,stage: int) -> void:
	# Detached belly panels, transport stands and drums of recovered fluids.
	var side := 1 if stage%2==0 else -1
	var offset := Vector3(6*side,0,12)
	var rot := Vector3(0,13+stage*8,0)
	m.push_at(offset,rot)
	t.push_at(offset,rot)
	for s: float in SIDES:
		for d: float in SIDES:
			m.box(OXIDE,Vector3(s*1.17,.4,d*.48),Vector3(.099,1.07,.113),.009,Vector3(-d*15,0,0))
		m.box(RESCUE,Vector3(s*1.17,.901,0),Vector3(.16,.116,1.31),.01)
	for i in 3:
		m.box(STEEL if i==2 else PRIMER,Vector3(.04*i,1.003+i*.097,0),
			Vector3(3.8,.089,1.25),.02,Vector3(0,i*4,0))
	for i in range(-6,7):
		for s: float in SIDES:
			t.cyl(DARK,Vector3(.24*i,1.247,s*.36),.024,.018,8)
	for i in 2+stage%2:
		var p := Vector3(-1.36+i*.69,0,1.41)
		m.cyl(OXIDE if i else RESCUE,p+Vector3.UP*.415,.296,.91,24)
		for h in [.04,.27,.59,.871]:
			t.cyl(STEEL,p+Vector3.UP*h,.312,.043,24)
		t.cyl(DARK,p+Vector3(.182,.896,0),.052,.041,12)
	m.pop()
	t.pop()
