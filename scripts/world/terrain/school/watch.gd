extends Node3D
## The posted relief watch isn't a scav squad. No native combat faction or
## damage/loot registration until the raid supports Eastern personnel.
# Surname, detail, end points, yaw at either task. No crossings of player doors.
const POSTS := [
	["Chen","guard",Vector3(2.16,-0.012,11.66),Vector3(3.83,-0.012,11.69),PI,2.48],
	["Hale","issue",Vector3(6.29,-0.012,10.645),Vector3(7.842,-0.012,10.657),PI,PI],
	["Keene","duty",Vector3(0.79,0,4.27),Vector3(1.913,0,4.22),PI,-2.96],
	["Fox","medical",Vector3(1.76,0,-3.69),Vector3(1.79,0,-7.42),-PI/2,-PI/2],
	["Finch","command",Vector3(13.51,0,3.04),Vector3(14.88,0,3.06),0.76,0],
	["Cruz","maintenance",Vector3(19.06,0,6.748),Vector3(21.62,0,6.21),PI,-2.75],
	["Park","signals",Vector3(-24.47,0,-5.396),Vector3(-24.49,0,-3.626),1.12,1.6],
	["Ives","supply",Vector3(23.77,0,-5.57),Vector3(23.89,0,-13.81),-PI/2,-PI/2],
	["Wells","mess",Vector3(-10.95,0,-10.435),Vector3(-6.32,0,-10.46),PI,0],
	["Dean","motor",Vector3(18.13,-0.012,11.087),Vector3(21.93,-0.012,11.095),0,0],
]
const SPEED := 1.14
var elapsed := 0.0
var crew := {}
var _scan := 0.0

func _process(delta: float) -> void:
	elapsed += delta
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var eye := to_local(camera.global_position)
	_scan -= delta
	if _scan<=0.0:
		_scan = 0.39
		_refresh(eye)
	for i: int in crew:
		_update_person(i,delta)

func _refresh(eye: Vector3) -> void:
	# The same ten assignments persist abstractly outside the camera's block.
	# Materialise the exterior posts first on approach and release beyond the
	# second radius. Avoid a ten-rig deployment cost at the four insertions.
	for i in POSTS.size():
		var p: Vector3 = POSTS[i][2]
		var q: Vector3 = POSTS[i][3]
		var distance := eye.distance_to(Geometry3D.get_closest_point_to_segment(eye,p,q))
		var radius := 48.0 if p.y<0 else 19.0
		if crew.has(i):
			if distance>radius+5:
				crew[i].queue_free()
				crew.erase(i)
		elif distance<radius:
			_materialize(i)

func _materialize(i: int) -> void:
	var model := ScavModel.create("militia")
	if not model:
		return
	var detail: Array = POSTS[i]
	var member := Node3D.new()
	member.name = detail[0]
	member.set_meta("duty",detail[1])
	member.set_meta("faction",get_parent().get_meta("faction"))
	member.scale = Vector3.ONE*(0.981+0.013*(i%4))
	add_child(member)
	member.add_child(model)
	for skin: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var mat := skin.get_active_material(0) as StandardMaterial3D
		if mat:
			var coat: StandardMaterial3D = mat.duplicate()
			coat.albedo_color = Color("d8e4cf") if i%2 else Color("d3dcac")
			skin.set_surface_override_material(0,coat)
	if detail[1] in ["guard","command","supply"]:
		model.wear(ItemModels.worn_helmet("helmet_ballistic"))
	if detail[1]=="guard":
		var rifle := WeaponModels.build_stack(ItemStack.create("rifle_m4_carbine"),false)
		member.add_child(rifle)
		model.hold(rifle)
	else:
		# A stained backing, the duty sheet and its spring clip share a pivot
		# between the two palms. Carry the board in the left hand on the walk.
		var board := MeshKit.new()
		board.box("wood",Vector3.ZERO,Vector3(0.251,0.012,0.327),0.004)
		board.box("steel",Vector3(0,0.012,-0.143),Vector3(0.077,0.014,0.035),0.004)
		var folio := board.build_instance()
		folio.name = "Log"
		member.add_child(folio)
		var paper := MeshInstance3D.new()
		var page := QuadMesh.new()
		page.size = Vector2(0.226,0.298)
		var stock := StandardMaterial3D.new()
		stock.albedo_texture = load("res://assets/terrain/cove/school/print.png")
		stock.uv1_scale = Vector3(0.247,0.247,1)
		stock.uv1_offset = Vector3(0.001,0.251,0)
		page.material = stock
		paper.mesh = page
		paper.position.y = 0.008
		paper.rotation.x = -PI/2
		folio.add_child(paper)
	# Attach the cloth insignia to the uniform, outside the equipment layer.
	var badge := MeshInstance3D.new()
	var plate := QuadMesh.new()
	plate.size = Vector2(0.115,0.131)
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = load("res://assets/terrain/cove/school/print.png")
	ink.albedo_color = Color("a9a884")
	ink.uv1_scale = Vector3(0.247,0.247,1)
	ink.uv1_offset = Vector3(0.252,0.001,0)
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	plate.material = ink
	badge.mesh = plate
	badge.name = "FederalShield"
	badge.rotation.y = PI
	member.add_child(badge)
	if detail[1] in ["command","medical"]:
		var tab := MeshKit.new()
		tab.box("fabric_olive",Vector3.ZERO,Vector3(0.08,0.067,0.004),0.001)
		if detail[1]=="command":
			for side in [-1,1]:
				tab.box("steel",Vector3(side*0.013,0,0.004),Vector3(0.011,0.037,0.003),0.001)
				tab.box("steel",Vector3(0,side*0.009,0.004),Vector3(0.016,0.004,0.003))
		else:
			tab.box("fabric_tan",Vector3(0,0,0.004),Vector3(0.048,0.016,0.003))
			tab.box("fabric_tan",Vector3(0,0,0.005),Vector3(0.016,0.048,0.003))
		var insignia := tab.build_instance(false)
		insignia.position = Vector3(-0.226,0.017,0)
		badge.add_child(insignia)
	crew[i] = member

func _update_person(i: int,delta: float) -> void:
	var member: Node3D = crew[i]
	var model: ScavModel = member.get_child(0)
	var post: Array = POSTS[i]
	var a: Vector3 = post[2]
	var b: Vector3 = post[3]
	var walk := a.distance_to(b)/SPEED
	var pause := 7.0+i%3*1.83
	var leg := walk+pause
	var clock := fposmod(elapsed+i*4.736,leg*2)
	var returning := clock>=leg
	if returning:
		clock -= leg
		var swap := a
		a = b
		b = swap
	var moving := clock>pause
	var direction := a.direction_to(b)
	var yaw: float = post[5 if returning else 4]
	if moving:
		yaw = atan2(-direction.x,-direction.z)
	member.rotation.y = lerp_angle(member.rotation.y,yaw,clampf(6*delta,0,1))
	member.position = a.lerp(b,clampf((clock-pause)/walk,0,1))
	var working := smoothstep(0.5,1.24,clock)*(1.0-smoothstep(pause-0.75,pause,clock))
	if i!=0:
		model.action_lean = working*0.123
		for side in ["L","R"]:
			var s := 1 if side=="R" else -1
			var relaxed := Vector3(0.307*s,0.83,sin(elapsed*6.5)*s*0.144 if moving else -0.04)
			var task := Vector3(s*0.121,1.044+0.015*sin(elapsed*3+i+s),-0.394)
			model._reach(side,relaxed.lerp(task,working),Vector3(0,-1+working,-working),Vector3(s,-0.4,0.55))
	model.animate(delta,SPEED if moving else 0.0,Vector3.ZERO)
	if i!=0:
		var folio := member.get_node("Log") as Node3D
		var left := model.palm_position("L")
		var middle := (left+model.palm_position("R"))*0.5
		folio.position = (left+Vector3(-0.036,-0.076,0)).lerp(middle,working)
		folio.rotation.z = (1.0-working)*PI/2
		folio.rotation.x = 0.41*working
	var patch := member.get_node("FederalShield") as MeshInstance3D
	patch.position = model._lean*(model._rest_pos("Chest")+Vector3(-0.113,0.113,-0.174))
