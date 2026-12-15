extends RefCounted
## Loose, non-interactive remnants of the surface evacuation. Work in the
## existing entrance and room frames. Never consume the raid's random stream.
const Furniture := preload("res://scripts/world/whiteout/furniture.gd")
const Paper := preload("res://scripts/world/whiteout/paper.gd")
const GRIT := preload("res://assets/textures/decals/grime_patch.png")
const RUNS := preload("res://assets/textures/decals/drips_b.png")
const LEAK := preload("res://assets/textures/decals/streaks.png")
var m: MeshKit
var ink: Paper
var host: Node3D
var rng := RandomNumberGenerator.new()
var remnants := []
var items := {}

func _init(builder: MeshKit, print_faces: Paper, parent: Node3D) -> void:
	m = builder
	ink = print_faces
	host = parent

func _stain(at: Vector3, size: Vector3, tex: Texture2D, angle: float, opacity := .84) -> void:
	var mark := Decal.new()
	mark.texture_albedo = tex
	mark.transform = m.xform*Transform3D(Basis(Vector3.UP,angle) if tex==GRIT else Basis(Vector3.RIGHT,PI*.5),at)
	mark.size = size
	mark.modulate.a = opacity
	mark.normal_fade = .35
	mark.upper_fade = .15
	mark.lower_fade = .15
	mark.distance_fade_enabled = true
	mark.distance_fade_begin = 32
	mark.cull_mask = 1044479
	host.add_child(mark)

func runoff(x: float, width: float, reverse: bool) -> void:
	# Salt and meltwater from a sill, below the actual window opening.
	_stain(Vector3(x,.54,.095),Vector3(width,.38,1.09),LEAK if reverse else RUNS,0)

func seepage(center: Vector3, height: float) -> void:
	center.y = height-1.01
	_stain(center,Vector3(1.83,.24,1.69),RUNS,0,.58)

func cabinet(x: float, lid: bool) -> void:
	# Empty equipment rails, a broken latch and the cut ends of the loom.
	# Three workshops have clear concrete to the left of the call box.
	m.push_at(Vector3(x,1.74,.02))
	_stain(Vector3(0,-.47,0),Vector3(1.56,.35,2.37),LEAK,0)
	m.box("steel_dark",Vector3.ZERO,Vector3(1.07,1.22,.083),.012)
	for s in [-1,1]:
		m.box("metal_grey",Vector3(s*.525,0,.122),Vector3(.024,1.22,.223))
		m.box("metal_grey",Vector3(0,s*.596,.122),Vector3(1.04,.029,.223))
		m.box("paint_orange",Vector3(s*.527,0,.233),Vector3(.034,1.19,.009))
		m.cyl("metal_galv",Vector3(s*.271,.877,.115),.031,.56,10)
		m.cyl("steel_dark",Vector3(s*.271,.631,.115),.048,.065,10)
		m.box("metal_galv",Vector3(-.532,s*.423,.24),Vector3(.085,.144,.047))
		m.box("metal_galv",Vector3(s*.412,0,.06),Vector3(.042,1.12,.031))
	for y in [-.27,.04,.35]:
		m.box("metal_galv",Vector3(0,y,.092),Vector3(.94,.067,.037))
		m.box("metal_grey",Vector3(0,y,.112),Vector3(.849,.033,.007))
		for i in 9:
			m.cyl("steel_dark",Vector3(.097*(i-4),y,.12),.011,.011,6,Vector3.BACK)
	if lid:
		m.push_at(Vector3(-.538,0,.246),Vector3(0,-156,0))
		m.box("metal_grey",Vector3(.524,0,0),Vector3(1.048,1.21,.038),.008)
		m.box("steel_dark",Vector3(.523,0,-.022),Vector3(.984,1.148,.011))
		m.box("metal_galv",Vector3(.523,0,-.029),Vector3(.951,1.12,.015))
		m.box("paint_orange",Vector3(.523,.31,-.041),Vector3(.611,.115,.012))
		m.box("steel_dark",Vector3(.976,.04,-.056),Vector3(.077,.174,.066))
		m.pop()
	for i in 5:
		var side := -1 if i<2 else 1
		var pos := Vector3(side*.278,.598,.124+.024*(i%3))
		var mat := "paint_orange" if i==2 else "rubber"
		for j in range(1,13):
			var t := j/12.0
			var point := Vector3(side*.278+.17*sin(5*t+i)*t,.598-(.62+.237*i)*t,.134+.234*sin(2.56*t)+i*.013)
			m.tube(mat,pos,point,.014,-1,6)
			pos = point
		m.cyl("brass",pos-Vector3.UP*.017,.009,.041,6)
	m.pop()

func _height(x: float, z: float) -> float:
	var p: Vector3 = host.transform*(m.xform*Vector3(x,0,z))
	return host.get_parent().terrain.height_at(p.x,p.z)-p.y

func _ground(x: float, z: float, angle: float) -> Transform3D:
	# The rear shoulders are sloped. Fit the local tangent of the survey
	# instead of assuming the interior floor continues into the snow.
	var normal := Vector3(_height(x-.16,z)-_height(x+.16,z),.32,_height(x,z-.16)-_height(x,z+.16)).normalized()
	var basis := Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,deg_to_rad(angle))
	return Transform3D(basis,Vector3(x,_height(x,z)+.004,z))

func _scrap(kind: String, xf: Transform3D) -> void:
	remnants.append([kind,m.xform*xf,{"solid":false,"lights":false}])

func finish() -> void:
	if remnants.is_empty():
		return
	var group := KitLib.merge(remnants)
	group.name = "Discarded packing"
	var mesh := group.get_node("Merged") as MeshInstance3D
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visibility_range_end = 32
	host.add_child(group)

func entrance(code: String, front: bool) -> void:
	rng.seed = hash(code+("/front" if front else "/service"))
	var medical := code in ["C02","C04","F04"]
	var files := code.left(1) in ["A","E","B"]
	var staff := code in ["F01","F02","F06","F07","G04"]
	var s := -1 if code in ["A01","F01","D01","C03","G02"] or rng.randf()<.46 else 1
	if code in ["H01","C02"]:
		s = 1
	if not front:
		s = -s
	var x := s*rng.randf_range(2.33,2.77)
	var z := rng.randf_range(.82,1.48)
	var path := rng.randf_range(1.22,2.64)
	_stain(Vector3(.33*s,_height(0,path),path),Vector3(rng.randf_range(1.41,2.63),.32,path*1.82),GRIT,s*rng.randf_range(-.54,.41),.52)
	if not front and not code.left(1) in ["D","G","H"] and rng.randf()<.6:
		return
	_stain(Vector3(x,_height(x,z),z),Vector3(2.21,.19,1.79),GRIT,-s*.63,.57)
	var site := _ground(x,z,rng.randf_range(-43,43))
	if not front:
		_scrap("torn_refuse_sack" if rng.randf()<.5 else "torn_cardboard_packaging",site)
		_scrap("torn_shipping_envelope",_ground(x-s*.58,z+.55,39))
		return
	if medical:
		_scrap("broken_polystyrene_cooler",site)
		_scrap("discarded_disposable_glove",_ground(x-s*.65,z+.41,74))
		m.push(_ground(x+.1,z+.74,-37))
		_wrappers()
		m.pop()
		if code=="C02":
			_scrap("warning_tape_in_debris",_ground(-2.01,.72,26))
			_scrap("torn_cardboard_packaging",_ground(-2.83,.91,-38))
	elif staff:
		_scrap("torn_refuse_sack",site)
		_scrap("torn_shipping_envelope",_ground(x+.45,z+1.18,16))
		m.push(_ground(x-s*.31,z+.65,-s*25))
		_cloth("pbr_fabric_green")
		m.pop()
	elif files:
		if code in ["A01","A02","B01"]:
			m.push(site)
			Furniture.carton(m,ink,1.32,7)
			m.pop()
		else:
			_scrap("papers_caught_against_obstacles",site)
		m.push(_ground(x+s*.53,z+.85,-s*61))
		_drawer(Furniture.PAINT)
		m.pop()
		if code=="A01":
			_scrap("papers_caught_against_obstacles",_ground(1.94,.46,-19))
			_scrap("torn_shipping_envelope",_ground(2.59,.72,13))
	elif code in ["G01","G03","G05","F03","F05","B04"]:
		m.push(site)
		Furniture.carton(m,ink,rng.randf_range(1.04,1.54),2 if code.begins_with("F") else 5)
		m.pop()
		_scrap("torn_cardboard_packaging",_ground(x-s*.28,z+.93,16))
		_scrap("broken_produce_crate",_ground(-s*2.84,.92,-31))
	else:
		_scrap("broken_plastic_panels",site)
		_scrap("tangled_wire_scraps",_ground(x-s*.36,z+.45,28))
		if code in ["H02","G02","C03","D01"]:
			_scrap("torn_refuse_sack",_ground(x+s*.73,z-.19,-8))
		return
	var count := rng.randi_range(6,11) if files else rng.randi_range(1,4)
	for i in count:
		var drift := (i+.5)/count
		var px := x*(.86-.6*drift)+rng.randf_range(-.64,.46)
		m.push(_ground(px,z+.94+drift*2.03+rng.randf_range(-.23,.21),rng.randf_range(-155,155)))
		_sheet(4+(i+count)%8 if i%3 else -1,files and i==2)
		m.pop()

# Face-up manifests, backs and file jackets use the same printed stock as
# the corresponding handover desks. Thin layers follow the direction of spill.
func _sheet(cell: int, folder: bool) -> void:
	if folder:
		m.box(Furniture.KRAFT,Vector3(0,.006,0),Vector3(.254,.012,.32),.003)
		m.box(Furniture.KRAFT,Vector3(-.088,.007,-.164),Vector3(.077,.01,.018))
		m.push_at(Vector3(.019,.012,.008),Vector3(0,-9,0))
	m.box(Furniture.PAGE,Vector3.UP*.0015,Vector3(.213,.003,.296))
	if cell>=0:
		var face := m.xform*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3.ZERO)
		ink.sheet(face,Vector3.BACK*.005,Vector2(.211,.294),cell)
	if folder:
		m.pop()

func _drawer(paint: String) -> void:
	# A pulled pedestal drawer with its slides and stamped label holder.
	m.box(paint,Vector3(0,.092,.246),Vector3(.409,.184,.024),.004)
	m.box(Furniture.DARK,Vector3(0,.07,.26),Vector3(.121,.049,.006))
	m.box(Furniture.PAGE,Vector3(0,.07,.264),Vector3(.111,.037,.004))
	m.box(paint,Vector3(0,.019,0),Vector3(.374,.015,.477))
	m.box(paint,Vector3(0,.084,-.23),Vector3(.374,.142,.013))
	for s in [-1,1]:
		m.box(paint,Vector3(s*.18,.084,0),Vector3(.014,.138,.462))
		m.box(Furniture.TRIM,Vector3(s*.19,.056,0),Vector3(.009,.017,.417))
		m.box(Furniture.TRIM,Vector3(s*.082,.129,.269),Vector3(.013,.019,.024))
	m.box(Furniture.TRIM,Vector3(0,.129,.281),Vector3(.175,.017,.012),.004)
	m.push_at(Vector3(.027,.028,-.018),Vector3(0,-7,0))
	_sheet(7,false)
	m.pop()

func _wrappers() -> void:
	# Squeezed flat, one end torn away. Labels face different ways.
	for i in rng.randi_range(3,6):
		var p := Vector3(.154*i-.25,.002*(i%2),rng.randf_range(-.21,.23))
		m.push_at(p,Vector3(0,rng.randf_range(-80,80),0))
		m.box(Furniture.PAGE,Vector3.UP*.005,Vector3(.138,.01,.19))
		m.box("medical_red",Vector3(0,.011,-.05),Vector3(.138,.003,.016))
		m.box(Furniture.PAGE,Vector3(0,.027,.124),Vector3(.138,.006,.071),0,Vector3(-34,0,0))
		m.pop()

func _cloth(mat: String) -> void:
	# A wadded shirt, bunched at the collar with one sleeve pulled straight.
	var prev := []
	for i in 16:
		var row := []
		for j in 12:
			var u := i/15.0
			var v := j/11.0
			var lift := sin(u*PI)*sin(v*PI)
			var wave := sin(19*u+v*4)+.43*cos(16*v-u*8)
			var p := Vector3(.59*u-.28+.053*sin(5*v),.004+lift*(.084+.036*wave),.42*v-.2+.047*sin(9*u))
			row.append(p)
			if i and j:
				m.quad(mat,prev[j-1],prev[j],p,row[j-1],Vector3.UP)
		prev = row
	m.box(mat,Vector3(.315,.017,-.009),Vector3(.27,.034,.126),.014,Vector3(0,22,0))
	m.box(mat,Vector3(.436,.02,-.059),Vector3(.053,.04,.128),.009,Vector3(0,22,0))
	m.box(Furniture.PAGE,Vector3(.425,.041,-.052),Vector3(.031,.004,.045),0,Vector3(0,22,0))

# Work from the open storage toward the door. These are the real furniture
# placements, including left/right reversals and rotated room frames.
func _source(kinds: Array, span: Vector2) -> Transform3D:
	var local := m.xform.affine_inverse()
	for kind in kinds:
		for xf: Transform3D in items.get(kind,[]):
			var at := local*xf
			var p := at.origin.abs()
			if p.y>.1 or p.x>span.x*.5 or p.z>span.y*.5:
				continue
			if kind in Furniture.REPLACEMENTS and Furniture.stripped(kind,xf)<0:
				continue
			return at
	return Transform3D.IDENTITY

func _floor(pos: Vector3, span: Vector2, height: float) -> Vector3:
	# The carpet stops short of the walls, unlike sheet floor finishes.
	var bare := height==.009 and (absf(pos.x)>span.x*.27 or absf(pos.z+.03)>span.y*.275)
	pos.y = .003 if bare else height+.003
	return pos

func room(role: String, title: String, serial: int, span: Vector2, floor_y: float) -> void:
	rng.seed = hash(str(m.xform.origin)+title)
	var records := role in ["records","office","reception","executive","custody","conference"]
	var medical := role in ["lab","dispensary","clinic","triage","theatre","isolation","ward","decon"]
	var quarters := role in ["staff","bedroom","twin","laundry","refuge","suite"]
	var supply := role in ["freight","store","pantry","tool","truck","kitchen","fabrication"]
	if not (records or medical or quarters or supply):
		return
	var source := Transform3D.IDENTITY
	if records:
		source = _source(["bookshelf","desk","filing_cabinet"],span)
	elif quarters:
		source = _source(["locker","wardrobe","suitcase"],span)
	elif medical:
		source = _source(["transfer_bench","shelf_metal","med_cabinet","medical_case","medical_cart"],span)
	elif supply:
		source = _source(["shelf_metal","tool_chest","boxes","food_box","crate","tool_trolley","workbench","pallet_stack","rack_pallet"],span)
	if source==Transform3D.IDENTITY or (serial%5==0 and title not in ["Personnel office","Lockers","Pharmacy","Research lab"]):
		return
	var offset := 1.48 if role=="freight" else (.99 if supply else .85)
	var p := _floor(source*Vector3(rng.randf_range(-.19,.19),0,offset),span,floor_y)
	if quarters:
		p = _floor(p.move_toward(Vector3.ZERO,.32),span,floor_y)
	var angle := rng.randf_range(-.72,.68)+source.basis.get_euler().y
	if serial%3 or medical:
		_stain(p,Vector3(rng.randf_range(.67,1.74),.048,rng.randf_range(1.21,2.46)),GRIT,angle,.32)
	m.push(Transform3D(Basis(Vector3.UP,angle),p))
	if quarters:
		_cloth(Furniture.CLOTH[serial%4])
	elif medical:
		_wrappers()
	elif supply:
		var electrical := role in ["tool","fabrication","truck"]
		_scrap("tangled_wire_scraps" if electrical else "torn_cardboard_packaging",Transform3D.IDENTITY)
	else:
		_sheet(7,true)
	m.pop()
	# The discarded drawer is a low loose piece in the reserved aisle,
	# offset toward the desk. Leave the door swing and chair legs clear.
	if records and _source(["desk"],span)!=Transform3D.IDENTITY:
		var side := -1 if p.x<0 else 1
		var dest := _floor(Vector3(side*.69,0,rng.randf_range(-.51,.51)),span,floor_y)
		if dest.distance_to(p)>.77:
			m.push_at(dest,Vector3(0,rng.randf_range(-115,115),0))
			_drawer(Furniture.PAINT)
			m.pop()
	if quarters and serial%2:
		return
	var count := rng.randi_range(7,12) if records else rng.randi_range(2,5)
	var end := Vector3(rng.randf_range(-.74,.74),0,rng.randf_range(-.34,span.y*.24))
	for i in count:
		var dest := p.lerp(end,rng.randf_range(.13,1))
		dest += Vector3(rng.randf_range(-.51,.51),0,rng.randf_range(-.45,.45))
		m.push_at(_floor(dest,span,floor_y)+Vector3.UP*(i%3)*.0008,Vector3(0,rng.randf_range(-172,172),0))
		if medical and i==0:
			_scrap("discarded_disposable_glove",Transform3D.IDENTITY)
		elif supply and i==0:
			_scrap("torn_shipping_envelope",Transform3D.IDENTITY)
		else:
			_sheet(-1 if i%4==2 else 4+(i+serial)%8,records and i==count-1)
		m.pop()
