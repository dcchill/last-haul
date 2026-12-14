extends RefCounted
## Faceplate drawings use millimetres from the centre of the glass, +Z toward the eye.
const PAINT := "metal_olive"
const BOOT := "rubber"
const KEY := "polymer"
const WELL := "steel_dark"
const RIM := "steel"
const INK := "metal_white"
const GOLD := "metal_yellow"
const LAMP := "metal_galv"
const FINISH := preload("res://scripts/field_os/housing.gdshader")
const CASES := [Color("58573f"),Color("998365"),Color("4c5050")]
var case_material: ShaderMaterial
var variant := -1
var m: MeshKit
var root: Node3D

func set_case(index: int) -> void:
	if index != variant:
		variant = index
		case_material.set_shader_parameter("base", CASES[index])

func build(parent: Node3D) -> void:
	root = parent
	m = MeshKit.new()
	_shell()
	_left_controls()
	_right_controls()
	_connectors()
	_radio()
	_prints()
	_wear()
	var model := m.build_instance(false)
	model.scale = Vector3.ONE * 0.001
	var finishes := {
		PAINT: [CASES[0], 0.76, 0.21], BOOT: [Color("34302b"), 0.91, 0.0],
		KEY: [Color("282522"), 0.74, 0.0], WELL: [Color("131211"), 0.92, 0.0],
		RIM: [Color("756f5f"), 0.61, 0.45], INK: [Color("cac4a7"), 0.8, 0.0],
		GOLD: [Color("ceaa56"), 0.7, 0.0], LAMP: [Color("ffcb61"), 0.44, 0.0]
	}
	for i in model.mesh.get_surface_count():
		var id: String = model.mesh.surface_get_name(i)
		var spec: Array = finishes[id]
		var mat := ShaderMaterial.new()
		mat.shader = FINISH
		mat.set_shader_parameter("base", spec[0])
		mat.set_shader_parameter("rough", spec[1])
		mat.set_shader_parameter("metal", spec[2])
		mat.set_shader_parameter("lit", id == LAMP)
		mat.set_shader_parameter("grain", preload("res://assets/textures/metal_worn.png"))
		mat.set_shader_parameter("patina", preload("res://assets/textures/grime.png"))
		if id == PAINT:
			case_material = mat
		model.set_surface_override_material(i,mat)
	root.add_child(model)
	m = null
	root = null

# Clipped rectangular castings. Faces, bevels and returns share the same profile.
func _outline(x: float, y: float, w: float, h: float, cut: float, z: float) -> Array:
	var a := x - w/2
	var b := x + w/2
	var c := y - h/2
	var d := y + h/2
	return [Vector3(a+cut,c,z),Vector3(b-cut,c,z),Vector3(b,c+cut,z),Vector3(b,d-cut,z),
		Vector3(b-cut,d,z),Vector3(a+cut,d,z),Vector3(a,d-cut,z),Vector3(a,c+cut,z)]

func _join(id: String, outer: Array, inner: Array) -> void:
	for i in outer.size():
		var j := (i+1)%outer.size()
		var edge: Vector3 = outer[j]-outer[i]
		var hint := edge.cross(inner[i]-outer[i])
		m.quad(id,outer[i],outer[j],inner[j],inner[i],hint)

func _cap(id: String, points: Array, normal := Vector3.BACK) -> void:
	var path := PackedVector2Array()
	for p in points:
		path.append(Vector2(p.x,p.y))
	var indices := Geometry2D.triangulate_polygon(path)
	for i in range(0, indices.size(), 3):
		m.poly(id,[points[indices[i]],points[indices[i+1]],points[indices[i+2]]],normal)

func _plate(id: String, x: float, y: float, w: float, h: float, cut: float, back: float, front: float, edge: float) -> void:
	var foot := _outline(x,y,w,h,cut,back)
	var shoulder := _outline(x,y,w,h,cut,front-edge)
	var face := _outline(x,y,w-2*edge,h-2*edge,cut-edge*0.58,front)
	_join(id,foot,shoulder)
	_join(id,shoulder,face)
	m.poly(id,face,Vector3.BACK)
	m.poly(id,foot,Vector3.FORWARD)

func _shell() -> void:
	_plate(BOOT,0,-5,240,141,13,-21,-10,2.6)
	_plate(WELL,0,-5,241,142,13,-11,-7,1)
	_plate(PAINT,0,-5,241,142,13,-8,0.25,1.45)
	# Recessed glass, black seal and raised retaining lip.
	m.box(WELL,Vector3(0,0,0.54),Vector3(180,108,0.52),0.22)
	var outer := _outline(0,0,187,115,4.4,0.24)
	for band in [[PAINT,185.5,113.5,4.0,1.4],[WELL,184,112,3.5,1.45],[BOOT,182.4,110.4,3.0,2.55],
			[KEY,178,106,2.1,2.55],[WELL,175.2,103.15,0.6,0.7]]:
		var inner := _outline(0,0,band[1],band[2],band[3],band[4])
		_join(band[0],outer,inner)
		outer = inner
	for side in [-1,1]:
		var x: int = side * 106
		_plate(RIM,x,-1,25,106,5,0.1,0.69,0.3)
		_plate(PAINT,x,-1,24,105,4.7,0.6,1.65,0.65)
		m.box(BOOT,Vector3(120.5*side,-3,-8),Vector3(3,81,16),1.35)
		_screw(side*98,45,1.66)
		_screw(side*115,-47,1.66)
		_screw(side*45,61,0.26)
		for sign_y in [-1,1]:
			_corner(side,sign_y)
			_screw(side*92,sign_y*59,0.26)
	_plate(RIM,0,65.5,58,3.0,1.32,-10,0.65,0.52)
	_plate(PAINT,0,65.8,56.8,2.7,1.16,0.58,1.19,0.36)
	_plate(BOOT,-26,-75.7,39,3.3,1.3,-15,-1,0.65)

func _corner(sx: int, sy: int) -> void:
	# Each wraparound boot hooks over both rails and leaves the fastener accessible.
	var face := []
	var outer := []
	var base := []
	for p in [Vector2(95,72),Vector2(95,64),Vector2(101,61),Vector2(112,50),
			Vector2(116,44),Vector2(123,44),Vector2(123,58),Vector2(109,72)]:
		var xy := Vector2(p.x*sx,p.y*sy-5)
		var inset := xy.lerp(Vector2(110*sx,59*sy-5),0.15)
		base.append(Vector3(xy.x,xy.y,-22))
		outer.append(Vector3(xy.x,xy.y,3.4))
		face.append(Vector3(inset.x,inset.y,5.25))
	if sx*sy < 0:
		base.reverse()
		outer.reverse()
		face.reverse()
	_join(BOOT,base,outer)
	_join(BOOT,outer,face)
	_cap(BOOT,face)
	_cap(BOOT,base,Vector3.FORWARD)
	for pos in [Vector2(99,67.5),Vector2(119,49)]:
		m.box(KEY,Vector3(pos.x*sx,pos.y*sy-5,5.32),Vector3(1.0,5.3,0.36),0.12,Vector3(0,0,32*sx*sy))

func _disc(id: String, x: float, y: float, z: float, radius: float, depth: float, sides := 24) -> void:
	m.cyl(id,Vector3(x,y,z+depth/2),radius,depth,sides,Vector3.BACK)

func _screw(x: float, y: float, z: float) -> void:
	_disc(RIM,x,y,z,2.1,0.18,16)
	_disc(WELL,x,y,z+0.18,1.72,0.21,16)
	_disc(RIM,x,y,z+0.39,1.38,0.21,16)
	_disc(KEY,x,y,z+0.6,0.76,0.08,6)

func _led(x: float, y: float, z: float) -> void:
	_disc(WELL,x,y,z,1.25,0.36,12)
	_disc(GOLD,x,y,z+0.36,0.98,0.22,12)
	_disc(LAMP,x,y,z+0.58,0.68,0.18,12)

func _label(text: String, x: float, y: float, z: float, height: float, gold := false, rotation := 0.0) -> void:
	var l := Label3D.new()
	l.text = text
	l.position = Vector3(x,y,z) * 0.001
	l.font_size = 48
	l.pixel_size = height * 0.001 / 48
	l.modulate = Color("d7b666") if gold else Color("d5cfb8")
	l.outline_size = 0
	l.rotation_degrees.z = rotation
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(l)

func _button(x: float, y: float, z: float, w: float, h: float, text: String) -> void:
	_plate(WELL,x,y,w+1.6,h+1.6,1.6,z-0.1,z+0.5,0.4)
	_plate(KEY,x,y,w,h,1.3,z+0.4,z+2.5,0.76)
	_label(text,x,y,z+2.65,2.75)

func _left_controls() -> void:
	_led(-108,45,1.66)
	_led(-103,45,1.66)
	# Thumb stick, flexible dust seal and concave thumb rest.
	_disc(RIM,-106,30,1.66,10.4,0.5,36)
	_disc(WELL,-106,30,2.16,9.4,0.65,36)
	for i in 3:
		_disc(BOOT,-106,30,2.81+i*0.76,8.3-i*1.35,0.68)
		_disc(KEY,-106,30,3.49+i*0.76,7.3-i*1.35,0.08)
	_disc(KEY,-106,30,5.09,4.4,2)
	m.tube(BOOT,Vector3(-106,30,7),Vector3(-106,30,9),5.7,6.3,32)
	_disc(KEY,-106,30,9,4.9,0.13)
	# Four raised rocker pads around one shared pivot.
	var cross := [Vector2(-4,-4),Vector2(-4,-10),Vector2(-3,-11),Vector2(3,-11),Vector2(4,-10),
		Vector2(4,-4),Vector2(10,-4),Vector2(11,-3),Vector2(11,3),Vector2(10,4),
		Vector2(4,4),Vector2(4,10),Vector2(3,11),Vector2(-3,11),Vector2(-4,10),
		Vector2(-4,4),Vector2(-10,4),Vector2(-11,3),Vector2(-11,-3),Vector2(-10,-4)]
	var last := []
	for step in [[WELL,1.04,1.66],[WELL,1.04,2.12],[WELL,0.90,2.12],[KEY,0.90,4.9],[BOOT,0.83,5.6]]:
		var outline := []
		for v in cross:
			outline.append(Vector3(-106+v.x*step[1],5+v.y*step[1],step[2]))
		if not last.is_empty():
			_join(step[0],last,outline)
		last = outline
	_cap(KEY,last)
	for i in 4:
		m.push_at(Vector3(-106,5,5.71),Vector3(0,0,90*i))
		m.poly(INK,[Vector3(-1.6,5.9,0),Vector3(1.6,5.9,0),Vector3(0,8,0)],Vector3.BACK)
		m.pop()
	for i in 4:
		var y := -12.0-i*9.2
		_button(-104,y,1.66,11.6,6.3,"F%d" % (i+1))
		_led(-113,y,1.66)
	_label("AUX",-106,-48,1.81,2.6)

func _dial(y: float, r: float, angle: float) -> void:
	_disc(WELL,106,y,1.66,r+1.25,0.8,32)
	_disc(RIM,106,y,2.46,r+0.42,0.65,32)
	_disc(KEY,106,y,3.11,r,4.2,32)
	for i in 28:
		m.push_at(Vector3(106,y,5.6),Vector3(0,0,i*360.0/28))
		m.box(BOOT,Vector3(0,r,0),Vector3(0.62,0.54,3.8),0.14)
		m.pop()
	m.tube(BOOT,Vector3(106,y,7.3),Vector3(106,y,8.35),r,r-0.83,32)
	_disc(KEY,106,y,8.35,r-1.45,0.14,32)
	m.push_at(Vector3(106,y,8.56),Vector3(0,0,angle))
	m.box(INK,Vector3(0,r-2.3,0),Vector3(0.74,2.32,0.2))
	m.pop()

func _right_controls() -> void:
	_dial(30,7.6,-38.0)
	for i in 29:
		m.push_at(Vector3(106,30,1.75),Vector3(0,0,i*10-140))
		var major := i%4==0
		m.box(GOLD,Vector3(0,10.17,0),Vector3(0.48 if major else 0.28,2.0 if major else 1.0,0.16))
		m.pop()
	_label("SEL",106,18.2,1.83,2.55)
	_led(113.8,19.3,1.66)
	_dial(7,5.6,25.0)
	_label("VOL",106,-2.5,1.83,2.55)
	for i in 3:
		_button(106,-11.5-i*11,1.66,16.5,7.7,["MENU","BACK","ENTER"][i])
	_led(106,-45,1.66)

func _connectors() -> void:
	_plate(RIM,-30,-65,74,16.8,3.2,0.25,0.69,0.32)
	_plate(PAINT,-30,-65,72.8,15.8,2.9,0.68,1.48,0.58)
	for i in 5:
		var x := -57.0+i*13.5
		_button(x,-66.3,1.5,9.9,7.9,"P%d" % (i+1))
		_led(x,-60.05,1.5)
	_plate(WELL,36,-65.6,55,18.2,3.4,0.25,1.8,0.75)
	for i in 3:
		var x := 19.0+i*17
		_plate(BOOT,x,-65.0,15.8,14.3,1.9,1.7,4.25,1.02)
		m.box(KEY,Vector3(x,-73,2.2),Vector3(6,3.5,4),0.77)
		m.cyl(RIM,Vector3(x,-73.5,3.7),0.78,6.4,10,Vector3.RIGHT)
		_label(["USB","RJ45","AUDIO"][i],x,-68.2,4.41,2.25)
		# Moulded cable, network and headset pictograms.
		if i == 0:
			m.box(INK,Vector3(x,-63.6,4.36),Vector3(5,0.45,0.1))
			m.box(INK,Vector3(x-0.5,-62.5,4.36),Vector3(0.42,2.2,0.1),0,Vector3(0,0,-39))
			_disc(INK,x-2.6,-63.6,4.3,0.82,0.1,10)
			m.poly(INK,[Vector3(x+1.8,-62.55,4.4),Vector3(x+1.8,-64.65,4.4),Vector3(x+3.5,-63.6,4.4)],Vector3.BACK)
		elif i == 1:
			m.box(INK,Vector3(x,-63.6,4.36),Vector3(5,0.38,0.1))
			for j in [-1,0,1]:
				var y := -62.0 if j==0 else -65.0
				m.box(INK,Vector3(x+j*2.4,y,4.36),Vector3(1.85,1.15,0.1))
				m.box(INK,Vector3(x+j*2.4,(y-63.6)*0.5,4.36),Vector3(0.36,1.4,0.1))
		else:
			for j in [-1,1]:
				m.box(INK,Vector3(x+j*2.1,-64.4,4.36),Vector3(1.18,2.48,0.1))
			for j in 10:
				m.push_at(Vector3(x,-63.3,4.36),Vector3(0,0,-81+18*j))
				m.box(INK,Vector3(0,2.12,0),Vector3(0.74,0.48,0.1))
				m.pop()

func _radio() -> void:
	# Short flexible whip and strain relief seated in a threaded gland.
	for ring in [[KEY,66,6.6,4.0],[RIM,70,5.1,0.86],[BOOT,70.86,4.45,2.9],
			[KEY,73.76,3.85,3.2],[BOOT,76.96,3.34,5.6],[GOLD,82.56,3.38,1.04],
			[KEY,83.6,3.15,10.5],[BOOT,94.1,3.22,1.4]]:
		m.cyl(ring[0],Vector3(79,ring[1]+ring[3]/2,-10),ring[2],ring[3],28)
	for i in 3:
		m.cyl(BOOT,Vector3(79,66.8+i*1.18,-10),6.76,0.43,32)
	m.cyl(KEY,Vector3(-75,68,-10),7.6,4.2,32)
	m.cyl(BOOT,Vector3(-75,70.4,-10),7.35,0.8,32)
	for x in [-54,56]:
		m.box(KEY,Vector3(x,67,-10),Vector3(13,3.25,9),1.15)
	# Side data cartridge, guide rail, latches and witness stripes.
	_plate(WELL,123,-5,8,65,2,-16,-1,0.7)
	_plate(PAINT,128,-5,12.4,61,2.4,-18,0.6,1.3)
	_plate(KEY,128,-5,10.5,48,1.35,0.52,1.3,0.45)
	for y in [-32,22]:
		m.box(BOOT,Vector3(128,y,-6),Vector3(13.6,7.2,17.4),1.32)
		_screw(128,y,2.7)
	_label("DATA MODULE",128,-1,1.44,3.0,false,-90)
	for i in 3:
		m.box(GOLD,Vector3(125.7+2.25*i,-23,1.4),Vector3(1.15,4.0,0.18),0,Vector3(0,0,-27))

func _caution(x: float, y: float) -> void:
	m.push_at(Vector3(x,y,0.42))
	for i in 3:
		m.push_at(Vector3.ZERO,Vector3(0,0,i*120))
		m.box(GOLD,Vector3(0,-1.71,0),Vector3(6.58,0.54,0.15))
		m.pop()
	m.box(GOLD,Vector3(0,0.76,0),Vector3(0.62,1.95,0.15))
	m.box(GOLD,Vector3(0,-0.85,0),Vector3(0.62,0.58,0.15))
	m.pop()

# Interrupted paint chips at fasteners, the latch and the exposed bumper ends.
func _wear() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 43071
	for region in [Vector4(34,61,0.31,43),Vector4(37,62,0.31,-25),Vector4(-89,-70,0.31,12),
			Vector4(117,-19,1.72,82),Vector4(-115,18,1.72,-63),Vector4(-63,-59.8,1.54,18),
			Vector4(113,-62,5.31,43),Vector4(-114,-62,5.31,-48),Vector4(111,56,5.31,-43),
			Vector4(-110,56,5.31,43),Vector4(-104,-73,5.31,4),Vector4(119,46,5.31,77)]:
		m.push_at(Vector3(region.x,region.y,region.z),Vector3(0,0,region.w))
		for i in 12:
			var x := rng.randf_range(-3.6,3.6)
			var y := rng.randfn(0,0.48)
			var length := rng.randf_range(0.32,1.55)
			var width := rng.randf_range(0.08,0.42)
			m.poly(RIM if region.z > 4 or i%3 else INK, [Vector3(x-length,y,0),
				Vector3(x,y+width,0),Vector3(x+length*0.5,y-0.14,0)],Vector3.BACK)
		m.pop()

func _prints() -> void:
	_label("FOT–08",-79,62.35,0.43,4.75)
	_label("FIELD COMPUTER",-76.3,59.12,0.43,2.35)
	_label("S/N   7A–043–71B",0,61.2,0.44,3.25)
	_caution(55,60.6)
	_label("CAUTION",70,62,0.44,2.95,true)
	_label("SEAL BEFORE USE",72,59.4,0.44,2.12,true)
	_label("FIELD OPS",-81,-62.6,0.45,3.2)
	_label("PERSONAL UNIT",-81,-66.3,0.45,2.21)
	_caution(72,-64.1)
	_label("IP67",84,-63,0.45,3.0,true)
	_label("TYPE 08",84,-66.5,0.45,2.28,true)
