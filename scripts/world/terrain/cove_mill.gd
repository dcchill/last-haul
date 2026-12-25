extends "res://scripts/world/terrain/cove_yard.gd"
## Green timber enters the south end. Rolls run north under the lantern,
## with a separate dry rack under a lean-to on the west and dust plant east.
func build_site() -> void:
	barn = true
	slab("basalt")
	for s in [-1,1]:
		for i in 7:
			var z := -16.8+i*5.6
			box("stone",9.64*s,0.33,z,0.68,0.7,0.62,true)
			box("oxide",9.64*s,3.54,z,0.29,6.14,0.31,true)
			for end in [-1,1]:
				box("iron",9.64*s,3.63,z+end*0.163,0.43,6.3,0.04)
			beam("oxide",Vector3(9.64*s,4.31,z),Vector3(7*s,6.5,z),0.22,0.23)
			beam("aged",Vector3(10.7*s,6.19,z),Vector3(1.79*s,8.54,z),0.23,0.28)
			beam("iron",Vector3(9.64*s,6.33,z),Vector3(0,6.33,z),0.17,0.19)
			for j in 4:
				var x := 2+j*1.9
				beam("aged",Vector3(s*x,8.45-j*0.5,z),Vector3(s*(x-1.89),6.33,z),0.13,0.13)
			if i in [1,2,4] or (i==3 and s==1):
				box("aged",s*9.72,1.45,z+2.8,0.16,2.9,5.27,true)
				for n in 11:
					box("red" if n%4 else "aged",s*9.84,1.49,z+0.39+n*0.48,0.084,3.02,0.47)
		for i in 7:
			var z := -16.8+i*5.6
			box("iron",s*9.64,0.706,z,0.565,0.047,0.51)
			for end in [-1,1]:
				box("oxide",s*9.64,6.14,z+end*0.192,0.531,0.738,0.032)
				for x in [-0.193,0.193]:
					var foot := Vector3(s*9.64+x,0.721,z+end*0.209)
					tube("zinc",foot,foot+Vector3.UP*0.059,0.034,-1,6)
		box("oxide",s*9.74,5.63,0,0.16,1.38,33.6)
		box("tar",s*9.77,4.93,0,0.23,0.18,33.9)
		box("aged",s*1.82,8.91,0,0.13,1.12,34)
		for i in 24:
			var z := -17.25+i*1.49
			var rot := Basis(Vector3.BACK,-s*0.258)
			var p := Vector3(s*6.29,7.38,z)
			emit("rust" if i%9==1 else "tin",cube,p,Vector3(9.26,0.12,1.49),rot)
			emit("iron",cube,p+rot.y*0.083+Vector3.BACK*0.72,Vector3(9.3,0.081,0.064),rot)
			box("iron",s*1.93,8.93,z,0.12,1.15,0.14)
			box("glass",s*1.9,8.93,z,0.07,0.74,1.31)
		box("slate",s*1.08,9.59,0,2.39,0.13,36.33,false,Basis(Vector3.BACK,-s*0.19))
		box("rust",s*10.79,6.09,0,0.23,0.19,35.96)
		# Twin sliding leaves are held apart by stops on the head rail.
		box("iron",s*6.85,5.2,17.21,7.42,0.21,0.19)
		box("tar",s*7.02,2.55,17,5.54,5.1,0.23,true)
		for j in 18:
			box("red" if j%7 else "aged",s*(4.41+j*0.303),2.52,17.15,0.292,4.92,0.088)
		for y in [0.32,2.48,4.76]:
			box("aged",s*7.02,y,17.25,5.42,0.18,0.1)
		beam("oak",Vector3(s*4.51,0.32,17.26),Vector3(s*9.57,4.74,17.26),0.16,0.113)
		bollard(s*3.92,19.2)
	box("oxide",0,5.76,16.89,19.4,1.29,0.25)
	plaque("COVE   /   TIMBER   CO.",0,5.81,17.09,8,1.02,"slate")
	_roller_line()
	_collector()
	_stock()
	_chain_fall()
	near = true
	for z in [-11.2,0,11.2]:
		_pendant(0.52,6.24,z,2.15)
		spill(Vector3(-1.49,4.1,z),1.52,9.59)
		spill(Vector3(5.52,4.33,z),.92,7.82)
		for end in [-1,1]:
			var p := Vector3(2.43+end*0.54,4,z)
			tube("iron",p,p+Vector3.UP*2.31,0.016)
			box("iron",p.x,6.235,z,0.178,0.063,0.232)
		conduit("rubber",[Vector3(2.43,4,z),Vector3(2.68,4.27,z),Vector3(2.96,6.31,z)],0.021)
		strip_light(2.43,3.96,z,Color("ffe2ab"),3.8)
	for z in [-8,6]:
		box("iron",-2,3.68,z,1.7,0.106,0.16)
		for s in [-1,1]:
			box("rubber",-2+s*0.58,5,z,0.029,2.62,0.029)
		strip_light(-2,3.58,z,Color("ffe2b1"),3.42)
	for i in 12:
		box("gold",0.72,0.009,-14.7+i*2.61,0.087,0.016,1.93)
	for x in [-4.1,4.12]:
		box("iron",x,0.005,0,0.032,0.01,33.21)
	bench(5.2,-6.3)
	prop("+bench_grinder",4.52,0.9,-6.3,0.08,false)
	prop("+chipped_ceramic_mug",5.49,0.9,-6.3,0,false)
	prop("tool_box",5.99,0.9,-6.34,-0.03,false)
	prop("+industrial_workbench",8.54,0,6.26,-PI/2)
	prop("+belt_pulley_assembly",7.73,0,3.59)
	prop("+splintered_boards",-4,0.01,11.37,-0.31,false)
	prop("+air_hose_reel",7.85,0,9.24)
	prop("+open_paint_tin",3.12,0,14.72,0,false)
	prop("+work_light_tripod",3.74,0,13,0.57)
	prop("+bent_corrugated_offcuts",-8.31,0,-3.3,0.4,false)

func _roller_line() -> void:
	for s in [-1,1]:
		var x: float = -2+s*0.964
		box("green",x,0.867,0,0.046,0.271,26)
		for h in [0.743,0.989]:
			box("green",x+s*0.046,h,0,0.157,0.026,26)
		box("iron",x+s*0.117,0.77,0,0.016,0.065,26)
		for i in 8:
			var z := -10.5+i*3
			box("iron",x+s*0.033,0.863,z,0.029,0.196,0.287)
			for dz in [-0.091,0.091]:
				var p := Vector3(x+s*0.047,0.861,z+dz)
				tube("zinc",p,p+Vector3.RIGHT*s*0.018,0.019,-1,6)
	for i in 9:
		fitting("timberworks","trestle",Vector3(-2,0,-12+i*3))
	solid("metal",Vector3(-2,0.54,0),Vector3(2.19,1.08,26))
	for i in 35:
		fitting("timberworks","roll",Vector3(-2,0.98,-12.58+0.74*i))
	# Keep the original solids and service aisle. The motor sits in the
	# lee of the jamb and drives the roll at the north end of the hood.
	for x in [-3.45,-0.56]:
		solid("metal",Vector3(x,1.78,1),Vector3(0.53,3.56,1.81))
	solid("metal",Vector3(-2,3.36,1),Vector3(3.6,0.89,2.12))
	fitting("timberworks","infeed",Vector3(-2,0,1))
	fitting("timberworks","drive",Vector3(-0.61,0,-0.42))
	fitting("timberworks","sweepings",Vector3(-0.91,0,3.2))
	fitting("timberworks","sweepings",Vector3(-3.23,0,2.5),Basis(Vector3.UP,0.36))
	plaque("INFEED    02",-2,3.29,2.046,1.92,0.42)
	_log(-2,1.53,7.58,8.6,0.39)
	solid("metal",Vector3(1.73,0.79,3),Vector3(0.72,1.58,0.67))
	fitting("timberworks","console",Vector3(1.73,0,3))

func _log(x: float,y: float,z: float,length: float,r: float) -> void:
	var seed_id := absi(roundi(x*61+z*133+y*25))
	var axes := Basis(Vector3.BACK,seed_id*0.392).scaled_local(Vector3(r/0.39,r/0.39,length/8.6))
	fitting("timberworks","log_"+str(seed_id%3),Vector3(x,y,z),axes)

func _collector() -> void:
	for s in [-1,1]:
		for t in [-1,1]:
			box("oxide",16+1.93*s,4.95,2+t*1.93,0.21,10.11,0.21,true)
		for i in 2:
			beam("iron",Vector3(16+s*1.93,0,-0.02+4*i),Vector3(16+s*1.93,8,4.02-4*i),0.14,0.11)
	solid("metal",Vector3(16,4.6,2),Vector3(4,9.5,4))
	tube("rust",Vector3(16,0,2),Vector3(16,4.21,2),1.76,-1,24)
	tube("tin",Vector3(16,4.21,2),Vector3(16,9.36,2),0.58,2.42,32)
	tube("zinc",Vector3(16,9.36,2),Vector3(16,14.12,2),2.42,-1,32)
	tube("tin",Vector3(16,14.12,2),Vector3(16,15.39,2),2.45,0.78,32)
	for y in [9.4,10.99,12.58,14.1]:
		tube("rust",Vector3(16,y,2),Vector3(16,y+0.094,2),2.47,-1,32)
	fitting("timberworks","exhaust",Vector3.ZERO)
	for y in [2.25,5.62,8.33]:
		for s in [-1,1]:
			beam("iron",Vector3(17.62,y,2+s*0.33),Vector3(18.71,y,2+s*0.33),0.064,0.082)
	tube("iron",Vector3(16,15.3,2),Vector3(16,17.3,2),0.72,-1,24)
	tube("zinc",Vector3(16,17.3,2),Vector3(16,17.91,2),1.17,0.23)
	for i in 22:
		box("iron",18.68,i*0.42+0.4,2,0.071,0.052,0.68)
	for s in [-1,1]:
		box("iron",18.68,4.95,2+s*0.33,0.083,10,0.083)

func _stock() -> void:
	for i in 3:
		var x := 14.2+i*4.68
		for j in 3:
			for k in range(4-j):
				_log(x+(k-(3-j)*0.5)*0.81,0.306+j*0.704,17.9+rng.randf_range(-0.21,0.21),8.3,0.4)
		solid("wood",Vector3(x,0.96,17.9),Vector3(3.22,2.16,8.31))
	for z in [-15,-7,1,9,17]:
		box("aged",-21,2.08,z,0.35,4.36,0.35,true)
		beam("tar",Vector3(-21.8,4.07,z),Vector3(-9.6,5.34,z),0.26,0.24)
	box("tin",-15.81,4.87,1,12.18,0.14,34,false,Basis(Vector3.BACK,0.104))
	for z in [-10,0,10]:
		for i in 10:
			var length := 7.91+rng.randf_range(-0.07,0.04)
			for j in 12:
				box("board" if (i+j)%4 else "oak",-18.76+j*0.32,0.15+i*0.159,z+sin(i*19+j)*0.042,0.315,0.14,length)
			for t in [-1,1]:
				box("tar",-17,0.07+i*0.159,z+t*2.4,3.83,0.02,0.105)
		for s in [-1,1]:
			box("rubber",-17,0.84,z+2.5*s,3.87,1.69,0.099)
		solid("wood",Vector3(-17,0.81,z),Vector3(3.88,1.65,7.92))
	prop("pickup_truck",-15.23,-0.1,23.34,-0.24)
	prop("pallet_stack",6,-0.1,23.7,0.17)
	prop("+bent_corrugated_offcuts",7.94,-0.093,22.87,0.11,false)
	prop("+wheel_chocks",-14.67,-0.098,25.57,1.44,false)
	for x in [-11.75,-8.17,8.7]:
		planting("tuft2",x,-0.11,17.41,x,0.7)
		prop("+splintered_boards",x,-0.093,18.2,x*0.4,false)
	for i in 3:
		var x := -5.39-i*0.73
		_log(x,0.24,21.31+i*0.39,5.22,0.342)
	solid("wood",Vector3(-6.11,0.23,21.7),Vector3(2.13,0.69,5.67))


func _chain_fall() -> void:
	# An unloading trolley traverses the existing last pair of mill frames.
	# Keep the centre delivery opening and the roller operator's aisle clear.
	for z in [11.2,16.8]:
		for x in [-5.2,5.2]:
			box("iron",x,5.87,z,.15,.94,.18)
			for y in [6.19,5.38]:
				box("zinc",x,y,z,.313,.067,.31)
	for x in [-5.2,5.2]:
		box("gold",x,5.214,14.,.089,.348,6.03)
		for y in [5.05,5.365]:
			box("iron",x,y,14.,.301,.049,6.09)
	var z := 11.78
	for x in [-5.2,5.2]:
		box("iron",x,4.992,z,.34,.152,1.06)
		for side in [-1,1]:
			box("rust",x+side*.213,5.054,z,.067,.319,.951)
			for t in [-1,1]:
				var axle := Vector3(x+side*.06,5.153,z+t*.321)
				tube("tar",axle,axle+Vector3.RIGHT*side*.104,.081)
	box("gold",0,4.671,z,11.21,.446,.113)
	for y in [4.445,4.89]:
		box("oxide",0,y,z,11.29,.065,.396)
	for i in 18:
		box("iron",i*.618-5.25,4.647,z+.09,.038,.373,.106)
	var x := -3.68
	box("iron",x,4.246,z,.734,.335,.566)
	tube("rust",Vector3(x-.43,4.087,z),Vector3(x+.45,4.087,z),.194)
	for side in [-1,1]:
		tube("tar",Vector3(x+side*.14,4.11,z),Vector3(x+side*.065,2.01,z),.019)
		tube("iron",Vector3(x+side*.215,4.026,z),Vector3(x+side*.215,4.59,z),.033)
	tube("gold",Vector3(x,2.06,z-.118),Vector3(x,2.06,z+.118),.143)
	conduit("iron",[Vector3(x,1.98,z),Vector3(x,1.843,z),Vector3(x-.077,1.739,z),
		Vector3(x-.051,1.646,z),Vector3(x+.063,1.645,z),Vector3(x+.107,1.743,z)],.032)
	for i in 7:
		var p := Vector3(-3.69,0.,5.17+i*1.386)
		fitting("timberworks","sweepings",p,Basis(Vector3.UP,i*1.34))
		box("board",p.x-.27,.027,p.z+.24,.08,.048,.73+.167*(i%4),false,Basis(Vector3.UP,sin(i)*.62))
	# Off-cuts on timber bearers inside the east door return.
	for zp in [18.13,21.06]:
		box("aged",6.8,-.017,zp,2.48,.172,.174)
	for level in 7:
		for col in (6 if level<5 else 4):
			var length := 3.88+.49*sin(11*col+level*29)
			box("board" if (level+col)%3 else "oak",5.91+col*.343,.116+level*.095,19.57+.23*cos(7*col),
				.337,.092,length)
	solid("wood",Vector3(6.77,.342,19.58),Vector3(2.11,.814,4.06))
	for i in 18:
		var dx := 4.74+i*.281
		planting("tuft1",dx,-.13,17.54+sin(i)*.21,i*2.63,.86+.32*sin(i*.78))
