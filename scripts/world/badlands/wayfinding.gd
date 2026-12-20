extends RefCounted
## County approach boards. The station, fork and first two outgoing segments
## come from layout.design in X/Z metres. Use the road bearing at each fork,
## since the roads bend around the basin before reaching their destinations.
const FORKS := [
	[Vector2(-1198,-560),Vector2(-1010,-492),12,7,Vector2(-815,-567),0,Vector2(-870,-250)],
	[Vector2(-700,235),Vector2(-856,134),12,2,Vector2(-1045,140),1,Vector2(-870,-250)],
	[Vector2(-1030,-1830),Vector2(-770,-1770),9,5,Vector2(-452,-1838),6,Vector2(-626,-1510)],
	[Vector2(-337,-555),Vector2(60,-590),10,12,Vector2(236,-797),0,Vector2(49,22)],
	[Vector2(995,-920),Vector2(1270,-896),9,10,Vector2(1507,-835),11,Vector2(1222,-622)],
	[Vector2(1436,260),Vector2(1230,260),9,4,Vector2(1190,590),11,Vector2(1100,55)],
	[Vector2(1296,-260),Vector2(1500,-316),9,10,Vector2(1600,-678),9,Vector2(1550,-36)],
	[Vector2(-580,1290),Vector2(-580,1175),10,13,Vector2(-819,888),0,Vector2(-410,942)],
]
const EDGE := "pbr_steel_galvanised@aged"
const FACE := "pbr_metal_painted_green@weathered"
const INK := "pbr_metal_painted_white@aged"
const DARK := "pbr_steel_blued@aged"

static func place(root: Node3D, sites: Array, forks: Array = FORKS) -> void:
	if not is_instance_valid(root) or not root.is_inside_tree():
		return
	var space := root.get_world_3d().direct_space_state
	for row: Array in forks:
		var fork: Vector2 = row[1]
		var forward: Vector2 = row[0].direction_to(fork)
		var right := Vector2(-forward.y,forward.x)
		var at: Vector2 = fork-forward*36+right*(row[2]*.5+3.6)
		var p := Vector3(at.x,0,at.y)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*900,p-Vector3.UP*30,1))
		if hit.is_empty():
			continue
		var board := Node3D.new()
		board.name = "CountyGuide"
		board.position = hit.position
		board.rotation.y = atan2(-forward.x,-forward.y)
		root.add_child(board,true)
		var m := MeshKit.new()
		_frame(m)
		for i in 2:
			var exit := fork.direction_to(row[4+2*i])
			var turn := snappedf(forward.angle_to(exit),PI*.25)
			_row(board,m,sites[row[3+2*i]][0],2.53-.57*i,turn)
		var skin := m.build_instance()
		skin.visibility_range_end = 225
		board.add_child(skin)
		preload("res://scripts/world/badlands/finishes.gd").mark(board,Vector3(-1.17,2.55,.014),Vector3(.32,.14,.48),0,.48,true)

static func _row(board: Node3D, m: MeshKit, title: String, y: float, turn: float) -> void:
	var side := 1.0 if turn>0 else -1.0
	var label := Label3D.new()
	label.text = title
	label.font_size = 96
	var width := ThemeDB.fallback_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,96).x
	label.pixel_size = minf(.426/96,3.06/width)
	label.position = Vector3(-side*.29,y,.022)
	label.modulate = Color("f2efdc")
	label.outline_size = 0
	label.shaded = true
	label.double_sided = false
	label.visibility_range_end = 115
	board.add_child(label)
	m.push_at(Vector3(1.59*side,y,.019),Vector3(0,0,-rad_to_deg(turn)))
	m.poly(INK,[Vector3(-.176,0,0),Vector3(0,.19,0),Vector3(.176,0,0)],Vector3.BACK)
	m.quad(INK,Vector3(-.053,0,0),Vector3(.053,0,0),Vector3(.053,-.19,0),Vector3(-.053,-.19,0),Vector3.BACK)
	m.pop()

static func _outline(inset: float) -> PackedVector2Array:
	var path := PackedVector2Array()
	for i in 4:
		var corner := Vector2(1.9 if i in [0,3] else -1.9,.55 if i<2 else -.55)
		for j in 6:
			path.append(corner+Vector2.from_angle((i+j*.2)*PI*.5)*(.1-inset))
	return path

static func _frame(m: MeshKit) -> void:
	m.push_at(Vector3(0,2.245,0))
	m.extrude(EDGE,_outline(0),.022)
	m.push_at(Vector3(0,0,.011))
	m.extrude(INK,_outline(.026),.005)
	m.push_at(Vector3(0,0,.003))
	m.extrude(FACE,_outline(.059),.005)
	m.pop()
	m.pop()
	m.box(INK,Vector3(0,0,.018),Vector3(3.89,.021,.005))
	m.pop()
	# A pair of rails bears on the open backs of galvanized channel posts.
	# The splices below the face are exposed to spray from the shoulder.
	for y: float in [1.71,2.78]:
		m.box(EDGE,Vector3(0,y,-.031),Vector3(3.74,.069,.042),.004)
	for x: float in [-1.17,1.17]:
		m.box(EDGE,Vector3(x,1.16,-.055),Vector3(.095,3.34,.009))
		for s: float in [-1,1]:
			m.box(EDGE,Vector3(x+.044*s,1.16,-.087),Vector3(.009,3.34,.063))
		m.box(DARK,Vector3(x,-.14,-.082),Vector3(.113,.75,.094),.009)
		for y: float in [.08,.18,1.71,2.78]:
			var z := .019 if y>1 else -.034
			m.cyl(EDGE,Vector3(x,y,z),.023,.007,12,Vector3.BACK)
			m.cyl(DARK,Vector3(x,y,z+.009),.014,.014,6,Vector3.BACK)
			m.cyl(EDGE,Vector3(x,y,-.078),.012,.061,8,Vector3.BACK)
