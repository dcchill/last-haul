extends "res://scripts/world/terrain/school/rooms.gd"

const WALK := -0.012
const LOT := -0.067

var _work: Array[Callable] = []
var _power := true

func prepare() -> void:
	set_process(false)
	_work = [shell, _lighting, _briefing, _mess, _clinic, _gym, _flush_interior,
		_reception, _offices, _barracks, _service, _hall, _flush_interior,
		_grounds, _weathering, _motor, flush]
	terrain.ground_requested.connect(_approach)
	if census.is_valid():
		_approach(position)

func _approach(at: Vector3) -> void:
	var distance := Vector2(at.x-position.x,at.z-position.z).length()
	if distance < 445:
		# Teleport, direct arrival or camera cut inside the lead distance.
		while not _work.is_empty():
			_build_next()
	elif distance < 850:
		set_process(true)

func _process(_delta: float) -> void:
	_build_next()

func _build_next() -> void:
	var step: Callable = _work.pop_front()
	step.call()
	if _work.is_empty():
		set_process(false)
		terrain.ground_requested.disconnect(_approach)
		_profiles.clear()
		cylinders.clear()
		if not _power:
			set_local_power(false)

## Single generator feed for the occupied building and aid window.
## The duty watch keeps it on until a local outage is requested.
func set_local_power(on: bool) -> void:
	_power = on
	if not _work.is_empty():
		return
	$VisitorTerminal.powered = on
	for child in get_children():
		if child is OmniLight3D:
			child.visible = on
	materials.bulb.emission_enabled = on
	materials.school_screen.emission_enabled = on
	materials.school_screen.albedo_color = Color.WHITE if on else Color("090a09")

## Optional orientation from the public duty easel. All state comes from the
## reader's saved field copies. No allegiance, rewards or campaign advancement.
func visible_assignments() -> Array:
	var files: Array = Profile.tablet.evidence
	if "qw_east_roster" not in files:
		return []
	var clinic := "qw_east_clinic" in files
	var stores := "qw_east_stores" in files
	return [{"id":"east_school_orientation","title":"First watch","location":Layout.NAME,
		"source":"Woodlands Elementary   /   Duty desk",
		"description":"Keene needs runners who know both stops. Read the current notices at the aid canopy and in Nurse 103.",
		"state":"Filed" if clinic and stores else "Open",
		"objectives":[{"progress":"Civilian window   /   "+("Read" if stores else "Outside, east of entrance")},
			{"progress":"Clinic list   /   "+("Read" if clinic else "Across the main hall")}],
		"actions":[] if clinic and stores else ["track"]}]

func _grounds() -> void:
	near = false
	_parking()
	_concrete_drive()
	_roof_plant()
	_flag()
	_playground()
	_canopy()
	near = true
	for x in [-3.13,-1.68,1.68,3.13]:
		bollard(x,13.485)
	for x in [-3.29,-2.25,4.01]:
		trunk(x,WALK,10.96)
	trunk(-3.32,0.44+WALK,10.967,"slate")
	trunk(-3.26,WALK+0.881,10.967,"farm_sage")
	# Official colours on the entrance panel, subdued on the issue cases.
	print_face(1,Vector3(3.424,2.331,10.176),1.35,1.757)
	_sign("JCC   /   EASTERN COMMAND",Vector3(3.422,1.301,10.174),1.852,0.194)
	for s in [-1,1]:
		tube("iron",Vector3(3.42+s*0.613,2.54,10.121),Vector3(3.42+s*0.613,2.54,10.185),0.024)

func _concrete_drive() -> void:
	var path := Layout.driveway()
	var length := path.get_baked_length()
	var start := 3.09
	var slabs := 12
	var pitch := (length-start)/slabs
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Narrow, dark saw cuts, exposed aggregate along the edges and two
	# pairs of wheel tracks. The cross sections follow the terrain camber.
	var offsets := [-1.0,-0.96,-0.81,-0.71,-0.61,-0.39,-0.29,-0.19,-0.005,0.005,0.19,0.29,0.39,0.61,0.71,0.81,0.96,1.0]
	var previous := PackedVector3Array()
	for row in range(slabs*9+1):
		var cut := row%9==0
		var s := start+floori(row/9.0)*pitch+maxi(0,row%9-1)*(pitch-0.032)/8.0
		if not cut:
			s += 0.032
		var p := path.sample_baked(s)
		var across := (path.sample_baked(s-0.35)-path.sample_baked(s+0.35)).normalized().orthogonal()
		if row==slabs*9:
			across = Vector2.RIGHT
		var width: float = Layout.HALF_WIDTH+1.55*pow(1.0-smoothstep(start,10,s),2)+1.15*smoothstep(length-6,length,s)
		var section := PackedVector3Array()
		for u: float in offsets:
			var pt := p+across*u*width
			var crown := 0.045+0.028*(1.0-absf(u))
			var y := terrain.height_at(pt.x,pt.y)+lerpf(DemTerrain.ROAD_LIFT,crown,smoothstep(start,7,s))
			y = lerpf(y,position.y+LOT,smoothstep(length-2,length,s))
			section.append(Vector3(pt.x,y,pt.y)-position)
		if row>0:
			var tone := 0.89+0.065*sin(floorf((row-1)/9.0)*5.03)
			if row%9==1:
				tone = 0.29
			for j in range(section.size()-1):
				var value := tone
				if j==8:
					value = 0.32
				elif j in [0,16]:
					value *= 0.65
				elif j in [2,5,11,14]:
					value *= 0.85+0.045*sin(s*0.56+j)
				surface.set_color(Color(value,value,value))
				for v in [previous[j],section[j],previous[j+1],section[j],section[j+1],previous[j+1]]:
					surface.set_uv(Vector2(v.x,v.z))
					surface.add_vertex(v)
			# A short exposed edge returns into the gravel shoulder.
			surface.set_color(Color(0.52,0.5,0.47))
			for side in [0,-1]:
				var a := previous[side] if side==0 else section[side]
				var b := section[side] if side==0 else previous[side]
				var drop := Vector3.DOWN*0.15
				for v in [a,a+drop,b,b,a+drop,b+drop]:
					surface.set_uv(Vector2(v.z,v.y))
					surface.add_vertex(v)
		previous = section
	surface.generate_normals()
	surface.index()
	surface.generate_tangents()
	var mesh := surface.commit()
	var concrete: StandardMaterial3D = finish("stone").duplicate()
	concrete.vertex_color_use_as_albedo = true
	concrete.albedo_color = Color("d3cfc1")
	concrete.roughness = lerpf(0.94,0.52,terrain.rain)
	mesh.surface_set_material(0,concrete)
	var drive := MeshInstance3D.new()
	drive.name = "ConcreteDrive"
	drive.mesh = mesh
	drive.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	DistanceFade.settle(drive,360,40)
	add_child(drive)
	var body := StaticBody3D.new()
	body.set_meta("surface","concrete")
	body.add_to_group("terrain_ground")
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)
	drive.add_child(body)

func _parking() -> void:
	# The pad stops short of the drive. Keep the full centre lane open.
	box("stone",6.5,-0.145,11.28,39,0.266,5.56,true)
	box("school/asphalt",6.5,LOT-0.069,22.03,39,0.138,15.94)
	solid("concrete",Vector3(6.5,LOT-0.069,22.03),Vector3(39,0.138,15.94))
	for i in 19:
		var x := -12.41+2.08*i
		box("basalt",x,WALK+0.001,12.065,0.014,0.003,3.94)
		if absf(x)>2.19:
			stock("stone",Vector3(x,-0.044,14.051),Vector3(2.058,0.147,0.212),0.018)
			box("gold",x,0.008,14.159,1.81,0.028,0.005)
	for row in [16.94,27.06]:
		for i in 14:
			var x := -12.371+2.891*i
			if absf(x-4)<3 or absf(x)<1.38:
				continue
			# Missing paint and chipped ends in the wheel paths.
			for j in 13:
				if rng.randf()<0.097:
					continue
				box("cream" if j%3 else "stone",x,LOT+0.002,row-2.268+j*0.378,0.098,0.004,rng.randf_range(0.31,0.379))
	for x in [-11.3,23.75]:
		stock("iron",Vector3(x,LOT+0.003,14.418),Vector3(0.779,0.011,0.43),0.004)
		for j in 14:
			box("rubber",x-0.323+j*0.05,LOT+0.009,14.418,0.032,0.004,0.37)
	for x in [-12.37,24.55]:
		tube("zinc",Vector3(x,LOT,14.66),Vector3(x,2.284,14.66),0.038)
		_sign("SCHOOL BUS",Vector3(x,2.104,14.716),1.19,0.31,0,"oxide")
		_sign("DROP OFF",Vector3(x,1.789,14.716),1.057,0.25)
		solid("metal",Vector3(x,1,14.66),Vector3(0.093,2.1,0.093))

func _roof_plant() -> void:
	for x in [-17.64,5.69,18.76]:
		var p := Vector3(x,H+0.305,4.65)
		stock("tin",p+Vector3.UP*0.425,Vector3(1.83,0.86,1.355),0.038)
		slats(x,4.154,5.347,1.47,0.612)
		tube("zinc",p+Vector3.UP*0.85,p+Vector3.UP*0.939,0.483)
		for i in 12:
			box("iron",x-0.39+i*0.069,4.69,4.65,0.018,0.036,0.55)
		conduit("zinc",[p+Vector3.LEFT*0.81+Vector3.UP*0.521,p+Vector3.LEFT*1.54+Vector3.UP*0.521,
			p+Vector3.LEFT*1.54+Vector3.DOWN*0.08],0.168)
	for x in [-21.03,-9.98,21.64]:
		tube("iron",Vector3(x,3.61,0.95),Vector3(x,4.56,0.95),0.126)
		tube("zinc",Vector3(x,4.55,0.95),Vector3(x,4.714,0.95),0.282,0.101)
	for x in [9.521,22.523]:
		slats(x,5.33,-1.154,1.94,0.981)
	# The bus entry has a raised parapet returning into the lower roof.
	for x in [-4,5]:
		box("school/masonry",x,4.245,9.253,0.241,1.325,1.502)
		box("stone",x,4.972,9.253,0.34,0.121,1.506)

func _flag() -> void:
	var p := Vector3(-6.97,WALK,12.897)
	tube("stone",p,p+Vector3.UP*0.176,0.351,0.269)
	tube("zinc",p,p+Vector3.UP*7.346,0.092,0.037)
	tube("zinc",p,p+Vector3.UP*1.145,0.115,0.1)
	tube("gold",p+Vector3.UP*7.329,p+Vector3.UP*7.475,0.081,0.041)
	for x in [-0.091,0.084]:
		tube("duck",p+Vector3(x,1.16,0),p+Vector3(x*0.52,7.307,0),0.009)
	solid("metal",p+Vector3.UP*3.61,Vector3(0.193,7.331,0.193))
	print_face(0,p+Vector3(1.194,6.465,0),2.26,1.307,Basis.IDENTITY,0.241)

func _playground() -> void:
	# Two pairs of galvanized legs socket into a worn swing beam.
	for x in [-26.92,-22.39]:
		for s in [-1,1]:
			var foot := Vector3(x,-0.142,13.36+s*1.182)
			tube("oxide",foot,Vector3(x,2.412,13.36),0.054)
			tube("rust",foot,foot+Vector3(0,0.341,-s*0.15),0.059)
		solid("metal",Vector3(x,1.07,13.36),Vector3(0.105,2.38,2.33))
		tube("oxide",Vector3(x,1.16,12.81),Vector3(x,1.16,13.91),0.029)
	tube("oxide",Vector3(-27.085,2.402,13.36),Vector3(-22.21,2.402,13.36),0.066)
	for x in [-25.686,-23.689]:
		for s in [-1,1]:
			tube("iron",Vector3(x+s*0.309,2.38,13.36),Vector3(x+s*0.237,0.467,13.36),0.014)
		stock("rubber",Vector3(x,0.451,13.36),Vector3(0.527,0.056,0.249),0.025)
	# The chute flattens at the bottom. Roll the sides and bend both grab loops.
	for s in [-1,1]:
		var x: float = -18.936+s*0.371
		conduit("gold",[Vector3(x,-0.136,11.298),Vector3(x,2.456,11.556),Vector3(x,2.456,12.38),
			Vector3(x,1.718,12.59),Vector3(x,-0.123,12.65)],0.041)
		conduit("oxide",[Vector3(x,1.82,12.58),Vector3(x,0.515,14.853),Vector3(x,0.417,15.491)],0.058)
	for i in 6:
		tube("iron",Vector3(-19.31,0.177+i*0.28,11.32+i*0.029),Vector3(-18.565,0.177+i*0.28,11.32+i*0.029),0.027)
	stock("zinc",Vector3(-18.936,1.709,12.051),Vector3(0.752,0.054,1.089),0.018)
	var points := [Vector3(-18.936,1.712,12.584),Vector3(-18.936,0.372,14.881),Vector3(-18.936,0.253,15.493)]
	for i in 2:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i+1]
		var rot := Basis(Vector3.RIGHT,atan2(a.y-b.y,b.z-a.z))
		stock("zinc",(a+b)/2,Vector3(0.749,0.061,a.distance_to(b)),0.022,rot)
		solid("metal",(a+b)/2,Vector3(0.75,0.072,a.distance_to(b)),rot)
	solid("metal",Vector3(-18.936,0.81,12),Vector3(0.806,1.782,1.367))
	# Recess fence stops at an open path back to the classroom exit.
	for i in 7:
		var x := -29.24+i*2.527
		tube("iron",Vector3(x,-0.153,17.338),Vector3(x,0.993,17.338),0.031)
		if i==6:
			break
		for y in [0.107,0.932]:
			tube("iron",Vector3(x,y,17.338),Vector3(x+2.527,y,17.338),0.025)
		for j in 19:
			box("zinc",x+0.063+j*0.133,0.523,17.338,0.009,0.825,0.009)
	solid("metal",Vector3(-21.665,0.432,17.338),Vector3(15.19,1.094,0.059))
	for x in [-11,-8.8]:
		prop("bench",x,WALK,10.184)
	_sign("WAIT HERE   /   CHECK IN AT DESK",Vector3(-9.81,1.853,9.433),2.83,0.322)
	for x in [-11.11,-8.51]:
		tube("tin",Vector3(x,WALK,9.38),Vector3(x,2.014,9.38),0.033)

func _canopy() -> void:
	var center := Vector3(7.155,2.69,11.014)
	var crown := center+Vector3.UP*0.672
	var corners := []
	for s in [-1,1]:
		for t in [-1,1]:
			var p := center+Vector3(2.576*s,0,1.827*t)
			tube("zinc",p-Vector3.UP*2.706,p,0.036)
			tube("iron",p-Vector3.UP*2.706,p-Vector3.UP*2.628,0.129,0.069)
			tube("iron",p,crown,0.026)
			tube("zinc",p-Vector3.UP*0.54,p-Vector3.RIGHT*s*0.68,0.02)
			solid("metal",p-Vector3.UP*1.341,Vector3(0.098,2.68,0.098))
			corners.append(p)
	# Indexed fabric gores sag between rafters. Sew a drop around all four sides.
	var canvas := SurfaceTool.new()
	canvas.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pair in [[0,1],[1,3],[3,2],[2,0]]:
		var a: Vector3 = corners[pair[0]]
		var b: Vector3 = corners[pair[1]]
		tube("iron",a,b,0.027)
		for j in 22:
			var u := j/22.0
			var v := (j+1)/22.0
			var p := a.lerp(b,u)-Vector3.UP*(0.125*sin(u*PI)+0.023*sin(u*22))
			var q := a.lerp(b,v)-Vector3.UP*(0.125*sin(v*PI)+0.023*sin(v*22))
			for point: Vector3 in [p,q,crown,p,p-Vector3.UP*0.208,q,q,p-Vector3.UP*0.208,q-Vector3.UP*0.208]:
				canvas.set_uv(Vector2(point.x+point.y,point.z))
				canvas.add_vertex(point)
	canvas.generate_normals()
	canvas.generate_tangents()
	canvas.index()
	var cotton: StandardMaterial3D = finish("duck").duplicate()
	cotton.cull_mode = BaseMaterial3D.CULL_DISABLED
	cotton.albedo_color = Color("72674f")
	materials.school_tent = cotton
	emit("school_tent",canvas.commit(),Vector3.ZERO,Vector3.ONE,Basis.IDENTITY)
	strip_light(7.1,2.451,11.921,WARM,2.28)
	tube("iron",Vector3(7.1,2.473,11.921),Vector3(7.1,2.971,11.921),0.019)
	table(6.337,11.47,1.937,0.787,0.838)
	terminal(Vector3(6.345,0.842,11.47),PI)
	prop("chair",5.046,WALK,11.199,0.674)
	print_face(2,Vector3(6.466,0.493,11.888),1.682,0.692,Basis.IDENTITY,0.049)
	trunk(9.05,WALK,10.064)
	trunk(9.04,WALK+0.44,10.056,"slate")
	prop("+folded_camp_chair",9.173,WALK,11.03,PI/2)
	notice(7.395,8.708,0,4,0.696,0.923)

func _weathering() -> void:
	for spec in [[-28,-4,8.5],[-4,5,10],[5,26,8.5]]:
		var edge: float = spec[2]+0.131
		var length: float = spec[1]-spec[0]
		var n := ceili(length/3.27)
		var high := 4.91 if edge>10 else 3.704
		for i in n:
			var x: float = spec[0]+(i+0.5)*length/n
			var fall := rng.randf_range(0.61,1.416)
			print_face(8,Vector3(x,high-fall/2,edge),length/n,fall)
			if edge<10 or absf(x)>2.5:
				print_face(9,Vector3(x,0.397,edge+0.022),length/n,0.787)
	for x in [-26.01,-15.06,-4.53,5.27,16.77,21.91]:
		print_face(15,Vector3(x,2.521,8.722),rng.randf_range(0.682,1.48),2.181)
	for i in 24:
		var x := rng.randf_range(-11.42,24.23)
		var z := rng.randf_range(16.252,28.42)
		print_face(13,Vector3(x,LOT+0.006,z),rng.randf_range(2.1,4.6),3.6,FLAT*Basis(Vector3.BACK,rng.randf_range(-0.5,0.5)))
		if i%2==0:
			print_face(10,Vector3(x,LOT+0.008,z),3.342,1.871,FLAT)
	for i in 22:
		var x := rng.randf_range(-11.18,24.012)
		print_face(10,Vector3(x,LOT+0.012,14.708),2.132,0.841,FLAT)
		if i%5==0:
			planting("tuft0",x,LOT,14.35,0,0.66)
	for pt in [Vector2(-19,9.58),Vector2(-15.1,10.17),Vector2(-28.76,8),Vector2(-23.92,16.9),
			Vector2(27.22,6.45),Vector2(26.85,-14.22),Vector2(-13.89,23.36),Vector2(27,18.56)]:
		for i in 17:
			var point: Vector2 = Layout.CENTER+pt+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0,1.893)
			terrain.add_regrowth(point,1 if i%3 else 2,rng.randf_range(0.63,1.34),rng.randf()*TAU)

func _motor() -> void:
	prop("pickup_truck",12.973,LOT,17.649,1.412)
	# Keep the fleet shader and surface wear. Only the school pickup is olive.
	var pickup: Mesh = fittings("fleet").meshes.pickup_truck
	var local: Mesh = pickup.duplicate()
	for i in pickup.get_surface_count():
		var mat := pickup.surface_get_material(i)
		if mat is ShaderMaterial and mat.resource_name=="road_red":
			var paint := mat.duplicate() as ShaderMaterial
			paint.resource_name = "road_olive"
			paint.set_shader_parameter("tint",Color(fittings("fleet").SURFACE["fleet_olive"][1]))
			local.surface_set_material(i,paint)
	prop_batches[local] = prop_batches[pickup]
	prop_batches.erase(pickup)
	_truck_cover()
	prop("delivery_van",21.693,LOT,17.41,1.526)
	prop("+wheel_chocks",12.71,LOT,20.676,0.061,false)
	prop("+floor_jack",15.07,LOT,17.452)
	prop("+tire_stack",18.554,WALK,10.181)
	prop("+industrial_workbench",20.134,WALK,9.761)
	prop("tool_chest",21.87,WALK,9.954)
	prop("+oil_drain_pan",18.032,WALK,11.882,0,false)
	_sign("MOTOR   /   EAST",Vector3(20,2.516,8.702),2.343,0.293)

func _truck_cover() -> void:
	# Local +X is the hood. Tensioned canvas spans three bows over the bed,
	# with a separate laced tail flap above the existing tailgate.
	var frame := Transform3D(Basis(Vector3.UP,1.412),Vector3(12.973,LOT+0.017,17.649))
	var profile := [Vector2(-0.981,1.197),Vector2(-0.953,1.811),Vector2(-0.866,1.972),
		Vector2(-0.666,2.054),Vector2(0,2.122),Vector2(0.666,2.054),
		Vector2(0.866,1.972),Vector2(0.953,1.811),Vector2(0.981,1.197)]
	var tent := SurfaceTool.new()
	tent.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		for j in profile.size()-1:
			for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.ZERO,Vector2i.ONE,Vector2i.DOWN]:
				var u: float = (i+offset.x)/28.0
				var a: Vector2 = profile[j+offset.y]
				var sag := 0.039*absf(sin(TAU*u))
				tent.set_uv(Vector2(u,a.x))
				tent.add_vertex(Vector3(-2.755+2.137*u,a.y-sag+0.011*sin(68*u),a.x*(1+0.018*sin(77*u))))
	tent.generate_normals()
	tent.index()
	tent.generate_tangents()
	emit("school_tent",tent.commit(),frame.origin,Vector3.ONE,frame.basis)
	for x in [-2.744,-1.68,-0.631]:
		var bow := []
		for v in profile:
			bow.append(frame*Vector3(x,v.y,v.x))
		conduit("aged",bow,0.023)
	stock("moss",frame*Vector3(-2.718,1.618,0),Vector3(0.052,0.802,1.815),0.018,frame.basis)
	for s in [-1,1]:
		for i in 6:
			var p := frame*Vector3(-2.641+0.382*i,1.259,0.982*s)
			tube("iron",p,p-Vector3.UP*0.211,0.013)
	print_face(1,frame*Vector3(-2.754,1.641,0),0.391,0.473,frame.basis*Basis(Vector3.UP,-PI/2))
	solid("metal",frame*Vector3(-1.705,2.005,0),Vector3(2.15,0.184,1.87),frame.basis)
