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
	near = true
	for z in [-11.2,0,11.2]:
		_pendant(0.52,6.24,z,2.15)
		box("iron",2.43,5.15,z,0.03,2.38,0.031)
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
		box("green",-2+s*1.02,0.95,0,0.16,0.27,26)
		for i in 9:
			var z := -12+i*3
			box("iron",-2+s*1.02,0.42,z,0.16,0.84,0.16)
			box("rust",-2+s*1.02,0.036,z,0.35,0.072,0.33)
	solid("metal",Vector3(-2,0.54,0),Vector3(2.19,1.08,26))
	for i in 35:
		var z := -12.58+0.74*i
		tube("zinc" if i%8 else "rust",Vector3(-3,0.98,z),Vector3(-1,0.98,z),0.164)
		tube("iron",Vector3(-1,0.98,z),Vector3(-0.84,0.98,z),0.072,-1,6)
	for x in [-3.45,-0.56]:
		box("green",x,1.78,1,0.53,3.56,1.81,true)
		box("gold",x,1.54,1.95,0.44,1.18,0.12)
		slats(x,1.49,2.03,0.32,0.54)
	box("slate",-2,3.36,1,3.6,0.89,2.12,true)
	box("gold",-2,2.87,2.11,3.12,0.23,0.12)
	plaque("INFEED    02",-2,3.41,2.09,1.92,0.42)
	_log(-2,1.53,7.58,8.6,0.39)
	box("green",1.73,0.79,3,0.72,1.58,0.67,true)
	box("iron",1.73,1.51,3.33,0.69,0.42,0.11,false,Basis(Vector3.RIGHT,-0.4))
	for i in 4:
		var p := Vector3(1.51+i*0.14,1.48,3.4)
		tube("oxide" if i==0 else "enamel",p,p+Vector3(0,0.034,0.067),0.038)

func _log(x: float,y: float,z: float,length: float,r: float) -> void:
	var tip := Vector3(x,y,z+length/2)
	tube("bark",tip-Vector3.BACK*length,tip,r*0.94,r)
	tube("board",tip,tip+Vector3.BACK*0.014,r*0.89)
	tube("oak",tip+Vector3.BACK*0.014,tip+Vector3.BACK*0.019,r*0.54)
	tube("board",tip-Vector3.BACK*length,tip-Vector3.BACK*(length+0.01),r*0.82)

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
	conduit("zinc",[Vector3(-2,3.6,1),Vector3(-2,4.46,1),Vector3(-1,5.1,1),Vector3(10.58,5.1,1),Vector3(12,6.6,1),Vector3(12,12,1),Vector3(14,12,1)],0.42)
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
			box("board" if i%3 else "oak",-17,0.15+i*0.159,z,3.84,0.14,7.91+rng.randf_range(-0.07,0.04))
		for s in [-1,1]:
			box("rubber",-17,0.84,z+2.5*s,3.87,1.69,0.099)
		solid("wood",Vector3(-17,0.81,z),Vector3(3.88,1.65,7.92))
	prop("pickup_truck",-15.23,-0.1,23.34,-0.24)
	prop("pallet_stack",6,-0.1,23.7,0.17)
	prop("+bent_corrugated_offcuts",7.94,-0.093,22.87,0.11,false)
	prop("+wheel_chocks",-14.67,-0.098,25.57,1.44,false)
	for x in [-11.75,-8.17,8.7]:
		prop("+dry_grass_tufts",x,-0.11,17.41,x,false)
		prop("+splintered_boards",x,-0.093,18.2,x*0.4,false)
	for i in 3:
		var x := -5.39-i*0.73
		_log(x,0.24,21.31+i*0.39,5.22,0.342)
	solid("wood",Vector3(-6.11,0.23,21.7),Vector3(2.13,0.69,5.67))
