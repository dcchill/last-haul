extends RefCounted
## Department finishes are keyed to the use of each room. Keep the material
## count low and attach one near mesh to the same visibility group as the props.
const Program := preload("res://scripts/world/whiteout/program.gd")
const WET := ["wash","laundry","kitchen","clinic","ward","theatre","dispensary","triage","lab","cold","isolation","decon"]
const PLANT := ["thermal","power","cooling","water","waste","fabrication","freight","truck","tool","store"]
const SOFT := ["bedroom","twin","suite","executive","conference","lounge","refuge","office","reception"]
const NOTICES := {
	"A":"TRANSFER REVIEW   /   FINANCE", "B":"RADIO LOG   /   NORTH ARRAY",
	"C":"CUSTODY   /   SIGN SAMPLES OUT", "D":"NIGHT SHIFT   /   RETURN LINE",
	"E":"MUSTER   /   CLEAR THE WEST STAIR", "F":"LAST TRANSFER   /   G04",
	"G":"DEPARTURES   /   06.40    07.05", "H":"INTAKE   /   ICE WARNING",
	"B1":"ISOLATED SECTIONS   /   NIGHT SHIFT", "B2":"TRANSFER HOLD   /   NO ADMISSION",
	"B3":"COOLING   /   STANDBY ROTATION"}
var m := MeshKit.new()
var host: Node3D
var sector: String
var random := RandomNumberGenerator.new()
var shadows := []
var density := []
static var plane: PlaneMesh

func finish(block: Node3D, group: Node3D, items: Dictionary) -> void:
	host = group
	sector = str(block.level) if block.level!="" else str(block.code).left(1)
	random.seed = hash(block.code)
	for deck in block.decks:
		for r in deck.rooms:
			var role := Program.purpose(block.code,r[0])
			if role=="riser" or r[0].contains("descent") or (role=="compute" and block.level=="B3"):
				continue
			_room(deck,r,role)
	for kind in items:
		var bounds: AABB = Props.entry(kind).mesh.get_aabb()
		for xf: Transform3D in items[kind]:
			if kind not in ["computer_workstation","sample_rack","research_case"]:
				_shadow(kind,bounds,xf)
			if kind=="desk":
				_dispatch(xf)
			if kind=="pressure_vessel":
				_pipe(xf,bounds,block)
			if kind=="server_rack":
				_rack(xf,bounds)
	if not m.is_empty():
		var item := m.build_instance(false)
		item.name = "Floor finish"
		item.visibility_range_end = 46.0
		Mats.make_still(item.mesh)
		group.add_child(item)
	if shadows.size():
		_occlusion()

func _room(deck: Dictionary, r: Array, role: String) -> void:
	var axis := int(r[5])
	var width := float(r[axis+3]-r[axis+1])
	var depth := float(r[4-axis]-r[2-axis])
	var center := Vector3((r[1]+r[3])*.5,deck.y,(r[2]+r[4])*.5)
	var yaw: float = PI*.5*r[6] if axis==1 else (PI if r[6]<0 else 0.0)
	var xf := Transform3D(Basis(Vector3.UP,yaw),center)
	var half := width*.5
	var z := depth*.5
	# Never cover the stair aperture with a surface finish.
	var rect := Rect2(r[1],r[2],r[3]-r[1],r[4]-r[2])
	for cut in deck.cuts:
		if Rect2(cut[0],cut[1],cut[2]-cut[0],cut[3]-cut[1]).intersects(rect):
			return
	m.push(xf)
	if role in WET:
		m.box("tile" if role in ["wash","kitchen"] else "lino",Vector3.ZERO,Vector3(width-.24,.01,depth-.24))
		for s in [-1,1]:
			m.box("metal_blue",Vector3(s*(half-.34),.008,0),Vector3(.085,.01,depth-.29))
		if width>5.6:
			var rail := Vector3(0,2.62,0)
			m.box("metal_white",rail,Vector3(.26,.117,depth-.4))
			for sign_z in [-1,1]:
				var drop := rail+Vector3(0,0,z*.68*sign_z)
				m.tube("metal_galv",drop,drop+Vector3.UP*(deck.h-.27-drop.y),.023)
				m.box("metal_blue",drop-Vector3.UP*.085,Vector3(.25,.051,.34))
	elif role in PLANT:
		# Work aisle stripe and transverse threshold markings.
		for s in [-1,1]:
			var x: float = minf(1.01,half*.51)*s
			m.box("road_line",Vector3(x,.005,0),Vector3(.061,.009,depth-.72))
			for j in 4:
				m.box("road_line",Vector3(x+s*.22,.005,z-.44-j*.26),Vector3(.44,.008,.105),0,Vector3(0,28*s,0))
		if deck.h>=4.0:
			var y := float(deck.h)-.78
			for j in 2:
				var origin := Vector3(-half+.68+j*.37,y,-z+.13)
				m.tube("paint_orange" if j==0 else "metal_galv",origin,origin+Vector3.BACK*(depth-.26),.124,-1,8)
				for h in range(1,int(depth),3):
					m.cyl("steel_dark",origin+Vector3.BACK*h,.154,.082,8,Vector3.BACK)
	elif role in SOFT and width>4.0:
		var material := "fabric_blue" if role in ["executive","conference","suite","office"] else "fabric_tan"
		m.box(material,Vector3(0,.003,-.03),Vector3(width*.54,.012,depth*.55))
		for s in [-1,1]:
			m.box("fabric_grey",Vector3(0,.011,-.03+depth*.254*s),Vector3(width*.54,.005,.089))
	# Clipboards at the door return, on solid wall to the side of the
	# opening. Check every wall gap, including an intervening service hatch.
	if width>=4.6:
		for side in [-1,1]:
			var at := Vector3((half-.98)*side,1.71,z-.115)
			if _backed(deck,xf*at,axis):
				_bulletin(at)
				break
	m.pop()

func _backed(deck: Dictionary,p: Vector3,axis: int) -> bool:
	var center := p.x if axis==0 else p.z
	var offset := p.z if axis==0 else p.x
	for wall in deck.walls:
		if wall[0]!=axis or absf(wall[1]-offset)>.17 or center<wall[2]+.67 or center>wall[3]-.67:
			continue
		for gap in wall[5]:
			if absf(gap[0]-center)<gap[1]*.5+.72:
				return false
		return true
	return false

func _bulletin(p: Vector3) -> void:
	m.box("metal_grey",p,Vector3(1.22,.81,.063))
	m.box("wood_dark" if sector in ["F","A"] else "metal_blue",p-Vector3.BACK*.041,Vector3(1.16,.75,.026))
	m.box("paint_orange",p+Vector3(0,.298,-.063),Vector3(1.16,.136,.018))
	var label := Label3D.new()
	label.text = NOTICES.get(sector,"EIDOLON   /   DUTY ROSTER")
	label.font_size = 64
	label.pixel_size = .00078
	label.outline_size = 0
	label.double_sided = false
	label.modulate = Color("282728")
	label.transform = m.xform*Transform3D(Basis(Vector3.UP,PI),p+Vector3(0,.298,-.081))
	label.visibility_range_end = 8.5
	host.add_child(label)
	for j in random.randi_range(2,4):
		var c := p+Vector3(-.412+j*.264,random.randf_range(-.05,.008),-.063)
		m.push_at(c,Vector3(0,0,random.randf_range(-6,8)))
		m.box("paper",Vector3.ZERO,Vector3(.222,.313,.008))
		for i in 6:
			var width := random.randf_range(.096,.184)
			m.box("cardboard" if i>0 else "metal_grey",Vector3(.09-width*.5,.102-i*.033,-.006),Vector3(width,.011,.005))
		m.cyl("medical_red",Vector3(.012,.137,-.013),.012,.02,6,Vector3.BACK)
		m.pop()

func _dispatch(xf: Transform3D) -> void:
	m.push(xf)
	var p := Vector3(.52,.779,.078)
	m.box("cardboard",p,Vector3(.236,.023,.33),0,Vector3(0,-7,0))
	m.box("paper",p+Vector3.UP*.014,Vector3(.213,.007,.29),0,Vector3(0,4,0))
	m.box("metal_blue",p+Vector3(.05,.022,.018),Vector3(.114,.01,.009),0,Vector3(0,-32,0))
	if random.randf()<.48:
		m.cyl("metal_white",Vector3(.54,.818,-.213),.049,.103,10)
		m.cyl("wood_dark",Vector3(.54,.872,-.213),.041,.004,10)
	m.pop()

func _pipe(xf: Transform3D, box: AABB, block: Node3D) -> void:
	var roof := .0
	for deck in block.decks:
		if deck.y<=xf.origin.y+.05:
			roof = deck.y+deck.h-.28-xf.origin.y
	if roof<box.end.y+.35:
		return
	m.push(xf)
	var a := Vector3(0,box.end.y-.26,0)
	m.tube("metal_galv",a,Vector3(0,roof,0),.077)
	for y in [box.end.y+.12,roof-.17]:
		m.cyl("paint_orange",Vector3(0,y,0),.114,.085,10)
	m.pop()

func _rack(xf: Transform3D, box: AABB) -> void:
	m.push(xf)
	var top := box.end.y
	m.box("paint_orange",Vector3(0,top+.022,0),Vector3(box.size.x,.042,box.size.z))
	m.pop()

func _shadow(kind: String,box: AABB,xf: Transform3D) -> void:
	var side := box.size
	var p := box.get_center()
	p.y = box.position.y+.018
	var mat := Transform3D(Basis.from_scale(Vector3(side.x*1.31+.17,1,side.z*1.32+.17)),p)
	shadows.append(xf*mat)
	density.append(.23 if kind in ["desk","chair","workbench","bench","lab_bench","hospital_bed","conference_table"] else .39)

func _occlusion() -> void:
	if not plane:
		plane = PlaneMesh.new()
		plane.size = Vector2.ONE
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/whiteout_contact.gdshader")
		plane.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = plane
	batch.instance_count = shadows.size()
	for i in shadows.size():
		batch.set_instance_transform(i,shadows[i])
		batch.set_instance_color(i,Color(density[i],0,0))
	var pool := MultiMeshInstance3D.new()
	pool.name = "Grounding"
	pool.multimesh = batch
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.visibility_range_end = 31
	host.add_child(pool)
