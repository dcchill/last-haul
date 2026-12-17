extends "res://scripts/world/terrain/school/fittings.gd"

func _lighting() -> void:
	_ceiling_grid()
	for pos in [Vector2(-24,-5),Vector2(-18.5,-5),Vector2(-11,-5),Vector2(-6,-5),
			Vector2(-8,-10),Vector2(-24,5),Vector2(-18,5),Vector2(-12,5),Vector2(-6.5,5),
			Vector2(0,4.7),Vector2(0,8.23),Vector2(8.1,5.4),Vector2(14.5,5),Vector2(20,4.5)]:
		strip_light(pos.x,H-0.118,pos.y,WARM,3.2)
	for pos in [Vector2(1.9,-4.1),Vector2(1.9,-7.4),Vector2(24.5,4.7)]:
		strip_light(pos.x,H-0.118,pos.y,Color("dee8f2"),2.3)

func _hall() -> void:
	# Coat hooks and hallway displays retain the school colours.
	for x in [-26.8,-19.6,-14.7,-8.8,-2.88,3.74,11.28,17.45,22.86]:
		notice(x,-1.222,0,5 if x<0 else 4,0.48,0.63)
	for x in [-19.4,-18.45,-17.5,-16.55,11.6,12.55,13.5,14.45]:
		prop("+steel_locker",x,0,0.94,PI)
	for x in [-21.45,0,15.6]:
		print_face(9,Vector3(x,0.004,0),9.0,2.4,FLAT)

func _reception() -> void:
	rug(0,7.81,3.61,1.47)
	desk(0,5.16,PI)
	stock("aged",Vector3(0,0.429,5.62),Vector3(2.32,0.736,0.06),0.009)
	_sign("JCC    /    ASSIGNMENTS",Vector3(0,0.53,5.679),1.68,0.235)
	pot(-3.31,2.15)
	pot(4.37,2.12)
	notice(-3.853,5.7,PI/2,12,1.32,1.66)
	notice(4.857,3.79,-PI/2,11,2.16,1.19)
	prop("sofa",4.19,0,6.87,-PI/2)
	prop("nightstand",4.25,0,8.72)
	stock("aged",Vector3(-3.43,0.427,7.65),Vector3(0.76,0.85,2.23),0.011)
	solid("wood",Vector3(-3.43,0.426,7.65),Vector3(0.76,0.85,2.23))
	terminal(Vector3(-3.44,0.852,7.46),PI/2)
	print_face(4,Vector3(-3.38,0.855,8.31),0.28,0.36,FLAT)
	_sign("NETWORK    /    FLOOR PLAN",Vector3(-3.021,0.571,7.58),1.63,0.212,PI/2)
	var station := preload("res://scripts/field_os/station.gd").new()
	station.name = "VisitorTerminal"
	station.position = Vector3(-3.44,1,7.46)
	station.sector = Layout.ID
	station.station_id = "Woodlands / Reception"
	station.coverage_m = 12
	station.powered = true
	station.positioning = true
	station.register("109 / Generator",func(): return "Online" if station.powered else "Off",{})
	station.catalog["plan/"+Layout.ID] = Layout.PLAN
	add_child(station)

func _briefing() -> void:
	rug(-21.03,-5.89,6.47,4.32)
	for x in [-25.4,-23.52,-21.64,-19.76,-17.88]:
		shelves(x,-9.01,true)
	desk(-26.17,-6.17)
	desk(-26.17,-3.49)
	notice(-27.813,-5.6,PI/2,11,2.54,1.52)
	pot(-27.4,-8.79)
	pot(-15.83,-8.78)
	_map_table(-20.92,-5.83)
	for z in [-6.63,-4.69]:
		shelves(-15.44,z,true,-PI/2)
	# Surface-mounted feed to the radio desks.
	for y in [0.33,0.46]:
		conduit("zinc",[Vector3(-27.75,1.22,-7.73),Vector3(-27.75,y,-7.73),
			Vector3(-27.75,y,-3.43),Vector3(-27.75,1.12,-3.43)],0.021)

func _map_table(x: float,z: float) -> void:
	table(x,z,3.32,1.43,0.786)
	print_face(11,Vector3(x,0.791,z),1.46,1.03,FLAT*Basis(Vector3.BACK,0.043))
	for s in [-1,1]:
		prop("chair",x+2.03*s,0,z,-PI/2*s)
		prop("+chipped_ceramic_mug",x+1.41*s,0.787,z+0.41*s,0.1,false)
		print_face(4,Vector3(x+s*1.08,0.79,z+0.18*s),0.217,0.306,FLAT*Basis(Vector3.BACK,0.23*s))
		for i in 3:
			prop("chair",x-0.93+i*0.93,0,z+s*rng.randf_range(1.07,1.24),PI/2+s*PI/2+rng.randf_range(-0.12,0.12))

func _offices() -> void:
	notice(-14.846,5.27,PI/2,4,0.944,1.17)
	desk(-12.9,5.67,PI)
	for x in [-10.76,-9.78]:
		prop("+steel_locker",x,0,7.87,PI)
	shelves(-9.494,4.16,false,-PI/2)
	pot(-14.31,7.84)
	for x in [-8.48,-4.54]:
		for z in [3.83,5.72,7.59]:
			shelves(x,z,false,PI/2 if x< -6 else -PI/2)
	for y in [0,0.44]:
		trunk(-6.7,y,7.64)
	notice(11.97,1.51,0,11,3.71,1.43)
	_sign("EASTERN COMMAND   /   DUTY OFFICER",Vector3(12,2.8,1.49),3.26,0.267)
	rug(11.37,5.55,6.2,4.18)
	_map_table(11.37,5.5)
	desk(6.59,6.19,PI)
	pot(5.63,2.12)
	prop("+steel_locker",5.89,0,3.17,PI/2)
	shelves(15.4,1.97,false)
	desk(15.22,5.14)
	pot(16.24,7.79)
	notice(16.84,5,-PI/2,4,0.76,1.03)
	# A small typing side table and a pool of task light.
	bench(10.99,2.12)
	task_lamp(10.56,2.12)
	prop("+portable_radio",11.63,0.905,2.05,0,false)

func _barracks() -> void:
	notice(-27.802,5.17,PI/2,6,3.1,1.31)
	for x in [-25.84,-23.21,-19.49,-16.8]:
		_bunk(x,6.73)
		trunk(x,0,5.28,"slate" if x< -20 else "farm_sage")
	for x in [-26.68,-16.62]:
		_bunk(x,2.82)
	prop("+steel_locker",-24.87,0,1.91)
	prop("+steel_locker",-23.89,0,1.91)
	table(-19.187,2.24,1.24,0.676,0.709)
	prop("chair",-19.1,0,3.02,PI)
	prop("+portable_radio",-19.45,0.71,2.15,0.28,false)
	print_face(5,Vector3(-18.92,0.713,2.31),0.24,0.31,FLAT)
	prop("duffel_bag",-15.72,0,4.87,PI/2)
	rug(-21.47,5.32,1.86,3.7)
	for x in [-25.38,-18.63]:
		prop("duffel_bag",x,0,4.24,0.19)

func _bunk(x: float,z: float) -> void:
	for s in [-1,1]:
		for t in [-1,1]:
			var foot := Vector3(x+s*0.413,0,z+t*1.014)
			tube("slate",foot,foot+Vector3.UP*1.86,0.033)
			tube("rubber",foot,foot+Vector3.UP*0.097,0.04)
		conduit("slate",[Vector3(x-0.414,1.82,z+s*1.014),Vector3(x-0.414,1.925,z+s*1.014),
			Vector3(x+0.414,1.925,z+s*1.014),Vector3(x+0.414,1.82,z+s*1.014)],0.032)
	for level in [0.265,1.281]:
		stock("slate",Vector3(x,level,z),Vector3(0.839,0.067,2.015),0.009)
		stock("linen",Vector3(x,level+0.104,z),Vector3(0.799,0.142,1.959),0.041)
		stock("duck" if x< -21 else "moss",Vector3(x,level+0.153,z-0.245),Vector3(0.823,0.108,1.507),0.038)
		stock("cream",Vector3(x+0.028,level+0.234,z+0.691),Vector3(0.59,0.121,0.343),0.055,Basis(Vector3.UP,0.07))
		box("stripe",x,level+0.211,z+0.33,0.803,0.006,0.045)
	for dx in [-0.39,-0.064]:
		tube("iron",Vector3(x+dx,0,z-1.067),Vector3(x+dx,1.8,z-1.067),0.021)
	for i in 5:
		tube("zinc",Vector3(x-0.39,0.28+i*0.28,z-1.067),Vector3(x-0.064,0.28+i*0.28,z-1.067),0.016)
	solid("metal",Vector3(x,0.908,z),Vector3(0.891,1.816,2.137))

func _mess() -> void:
	for x in [-11.19,-5.93]:
		for z in [-3.46,-6.36]:
			table(x,z,3.47,0.782,0.772,"board")
			for s in [-1,1]:
				table(x,z+s*0.823,3.405,0.316,0.451)
				prop("+chipped_ceramic_mug",x+s*1.17,0.773,z+s*0.183,s*0.27,false)
				tube("enamel",Vector3(x+s*0.872,0.776,z+s*0.167),Vector3(x+s*0.872,0.802,z+s*0.167),0.099,0.127)
				tube("zinc",Vector3(x+s*0.645,0.782,z-0.104),Vector3(x+s*0.645,0.782,z+0.072),0.008)
			tube("duck",Vector3(x,0.775,z),Vector3(x,0.981,z),0.048,0.073)
			for i in 4:
				tube("zinc",Vector3(x,0.878,z),Vector3(x-0.07+i*0.042,1.061,z+0.02*i),0.008)
	for x in [-13.51,-12.66]:
		prop("fridge",x,0,-11.83)
	prop("kitchen_counter",-10.84,0,-11.928)
	for x in [-9.13,-8.31,-7.49]:
		prop("stove",x,0,-11.884)
		tube("zinc",Vector3(x,0.952,-11.88),Vector3(x,1.224,-11.88),0.193,0.218)
		tube("iron",Vector3(x,1.224,-11.88),Vector3(x,1.265,-11.88),0.224,0.075)
	stock("tin",Vector3(-8.3,2.266,-11.78),Vector3(2.82,0.27,1.129),0.024)
	tube("zinc",Vector3(-8.3,2.372,-11.78),Vector3(-8.3,H,-11.78),0.275)
	shelves(-4.52,-11.97,false)
	notice(-14.86,-6.51,PI/2,5,0.98,1.16)
	_sign("LUNCH    /    RETURN TRAYS",Vector3(-8.31,2.63,-8.96),2.43,0.237)
	for x in [-9.4,-7.22]:
		tube("iron",Vector3(x,2.644,-8.96),Vector3(x,H,-8.96),0.014)
	table(-8.5,-9.27,6.3,0.955,0.932,"zinc")
	box("slate",-8.5,0.481,-8.91,6,0.82,0.086)
	for i in 9:
		var x := -11.14+0.664*i
		stock("zinc",Vector3(x,0.961,-9.24),Vector3(0.59,0.076,0.654),0.031)
		stock("iron",Vector3(x,0.998,-9.24),Vector3(0.523,0.013,0.59),0.006)
		if i%3:
			stock("straw" if i%2 else "board",Vector3(x,1.011,-9.24),Vector3(0.493,0.019,0.562),0.009)
	for x in [-11.54,-9.54,-7.54,-5.46]:
		conduit("zinc",[Vector3(x,0.935,-8.932),Vector3(x,1.318,-8.932),Vector3(x,1.571,-9.31)],0.025)
	box("pane",-8.5,1.445,-9.12,6.12,0.46,0.017,false,Basis(Vector3.RIGHT,-0.981))
	box("zinc",-8.5,1.576,-9.31,6.154,0.036,0.046)

func _clinic() -> void:
	for z in [-3.54,-7.45]:
		prop("gurney",4.24,0,z,PI/2)
		prop("iv_stand",5.32,0,z-0.691)
		prop("+privacy_screen",4.29,0,z+1.017)
		prop("+exam_lamp",3.001,0,z-0.615,0,false)
		# Roll-up curtain and ceiling track on the corridor side.
		tube("iron",Vector3(2.576,2.254,z-1),Vector3(2.576,2.254,z+1.09),0.019)
		for dz in [-0.96,0.99]:
			tube("iron",Vector3(2.576,2.25,z+dz),Vector3(2.576,H,z+dz),0.014)
		for i in 7:
			var at := Vector3(2.576,0.315,z+0.54+i*0.076)
			tube("linen",at,at+Vector3.UP*1.929,0.045)
	prop("+medical_cabinet",-1.41,0,-8.27,PI/2)
	prop("+medical_cart",-1.38,0,-3.94,PI/2)
	prop("wheelchair",0.245,0,-8.712,0.32)
	notice(-1.85,-5.8,PI/2,4,0.84,0.96)
	_sign("NURSE    /    103",Vector3(2,2.993,-9.313),1.65,0.286,0,"oxide")

func _gym() -> void:
	for x in [8.12,12,16,20,23.89]:
		for y in [5.68,6.64]:
			box("iron",x,y,-8.928,0.123,0.17,14.84)
		for i in 10:
			beam("slate",Vector3(x,5.71+(i%2)*0.92,-16.3+i*1.478),
				Vector3(x,6.63-(i%2)*0.92,-16.3+(i+1)*1.478),0.074,0.081)
		if x!=8.12 and x!=23.89:
			for z in [-5.35,-12.56]:
				strip_light(x,5.55,z,WARM,6.3)
				var lamp := get_child(-1) as OmniLight3D
				lamp.omni_range = 8.74
				lamp.omni_attenuation = 1.29
	for s in [-1,1]:
		var z: float = -9.0+5.41*s
		box("school/line",16,0.004,z,15.4,0.006,0.075)
		box("school/line",16+7.68*s,0.004,-9,0.075,0.006,10.82)
		_hoop(s,z)
		for side in [-1,1]:
			box("school/line",16+1.48*side,0.004,z-s*1.53,0.072,0.006,3.06)
		box("school/line",16,0.004,z-s*3.06,2.96,0.006,0.072)
		for i in 21:
			var a := PI*i/21
			box("school/line",16+1.48*cos(a),0.004,z-s*(3.06+1.48*sin(a)),0.071,0.006,0.232,false,Basis(Vector3.UP,s*a))
	box("school/line",16,0.004,-9,15.4,0.006,0.072)
	for i in 56:
		var a := i*TAU/56
		box("school/line",16+1.28*cos(a),0.005,-9+1.28*sin(a),0.071,0.005,0.146,false,Basis(Vector3.UP,-a))
	for z in [-13.42,-9.79,-6.02]:
		prop("rack_pallet",25.054,0,z,-PI/2)
	for x in [8.02,9.32,10.62,11.92,20.94,22.24]:
		prop("crate",x,0,-15.616,0.023)
		trunk(x,1.2,-15.697)
	for z in [-12.8,-10.62,-8.44,-6.26]:
		prop("cot",6.981,0,z)
	for x in [11.29,12.37,22.41,23.49]:
		for i in 3:
			trunk(x,i*0.44,-2.415)
	_sign("EAST    /    CONTROLLED STOCK",Vector3(11.27,3.68,-16.314),4.5,0.495)

func _hoop(side: int,z: float) -> void:
	var p := Vector3(16,3.369,z)
	for s in [-1,1]:
		conduit("iron",[p+Vector3(s*0.592,0.25,0),p+Vector3(s*0.592,1.01,side*1.36),
			p+Vector3(s*0.592,2.32,side*1.36)],0.034)
	stock("enamel",p,Vector3(1.799,1.078,0.066),0.014)
	for s in [-1,1]:
		box("tar",16+s*0.32,p.y-0.091,z-side*0.039,0.043,0.497,0.012)
		box("tar",16,p.y-0.091+s*0.229,z-side*0.039,0.676,0.039,0.012)
	box("oxide",16,3.05,z-side*0.087,0.142,0.065,0.151)
	var pts := []
	for i in 29:
		var axis := Vector3(cos(i*TAU/28),0,sin(i*TAU/28))
		var hoop := Vector3(16,3.05,z-side*0.354)
		pts.append(hoop+axis*0.227)
		if i%2==0 and i<28:
			for s in [-1,1]:
				tube("linen",hoop+axis*0.226,hoop+Vector3.DOWN*0.385+axis.rotated(Vector3.UP,0.47*s)*0.151,0.004,-1,6)
	conduit("oxide",pts,0.016)

func _service() -> void:
	bench(19.087,7.814)
	task_lamp(18.46,7.814)
	prop("tool_box",19.65,0.903,7.79,0.112,false)
	prop("generator",21.014,0,4.337,PI/2)
	prop("tool_chest",17.683,0,4.744,PI/2)
	prop("+coiled_extension_cord",18.157,0,6.22,0,false)
	prop("electrical_box",21.29,1.16,1.706,0,false)
	notice(17.164,5.136,PI/2,4,0.59,0.74)
	tube("tin",Vector3(21.92,0,7.31),Vector3(21.92,2.27,7.31),0.536)
	tube("zinc",Vector3(21.92,2.27,7.31),Vector3(21.92,2.408,7.31),0.532,0.31)
	for s in [-1,1]:
		var x: float = 21.92+s*0.213
		conduit("zinc",[Vector3(x,2.31,7.31),Vector3(x,2.837,7.31),Vector3(x,2.837,4.26),Vector3(x,0.15,4.26)],0.055)
	solid("metal",Vector3(21.92,1.18,7.31),Vector3(1.06,2.36,1.06))
	padlock_wheel(21.92,1.19,7.806)
	# Staff washroom, offset privacy screen, high windows, basins and cisterns.
	box("slate",24.02,1.106,4.62,1.88,2.052,0.059,true)
	box("slate",24.37,1.098,7.17,0.068,2.036,2.146,true)
	for x in [23.73,25.09]:
		stock("school/porcelain",Vector3(x,0.662,8.105),Vector3(0.465,0.665,0.229),0.027)
		tube("school/porcelain",Vector3(x,0,7.75),Vector3(x,0.402,7.75),0.139,0.246)
		tube("rubber",Vector3(x,0.402,7.75),Vector3(x,0.42,7.75),0.19)
		solid("concrete",Vector3(x,0.31,7.856),Vector3(0.493,0.62,0.842))
	stock("school/porcelain",Vector3(23.395,0.867,3.456),Vector3(0.587,0.183,1.248),0.036)
	box("glass",23.112,1.57,3.465,0.048,0.83,1.12)
	tube("zinc",Vector3(23.411,0,3.45),Vector3(23.411,0.784,3.45),0.051)
	conduit("zinc",[Vector3(23.226,0.94,3.45),Vector3(23.226,1.167,3.45),Vector3(23.48,1.167,3.45),Vector3(23.48,1.088,3.45)],0.021)
	prop("+paper_towel_dispenser",25.73,1.153,3.69,-PI/2,false)
	solid("concrete",Vector3(23.395,0.47,3.456),Vector3(0.587,0.94,1.248))
