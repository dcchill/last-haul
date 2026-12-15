extends "res://scripts/world/terrain/cove_yard.gd"

func build_site() -> void:
	# Raised field deck and tensioned arched fabric. Both end bays are open.
	slab("aged")
	for s in [-1,1]:
		box("duck",s*4.94,0.94,0,0.106,1.91,20,true)
		box("slate",s*5,0.26,0,0.078,0.52,20.07)
		box("stripe",s*5,1.54,0,0.067,0.31,20.07)
		_canvas_end(s)
		for t in [-1,1]:
			box("stripe",t*1.56,1.24,s*10,0.26,2.48,0.1)
			box("slate",s*3.22,1.15,t*10,2.53,0.77,0.071)
			for j in 6:
				box("duck",s*(2.01+0.48*j),1.16,t*10.05,0.048,0.81,0.035)
		for j in 6:
			var z := -9.92+j*3.97
			tube("zinc",Vector3(4.84*s,0,z),Vector3(4.84*s,2,z),0.073)
			fitting("sitework","shoe",Vector3(4.84*s,0,z))
			for y in [0.29,1.65]:
				tube("iron",Vector3(4.84*s,y,z),Vector3(4.84*s,y+0.089,z),0.091)
				box("stripe",4.885*s,y+0.04,z,0.056,0.11,0.315)
			tube("iron",Vector3(5.15*s,-0.13,z),Vector3(5.15*s,2,z),0.043)
			beam("tar",Vector3(5.15*s,1.95,z),Vector3(6.41*s,0.04,z),0.055,0.022)
			box("iron",6.41*s,0,z,0.1,0.39,0.1)
		# Tie-down obstacles are inside the same continuous anchor curb.
		box("basalt",s*6.44,0.08,0,0.29,0.4,20.36,true)
		for q in 12:
			var a := q*PI/24
			var b := (q+1)*PI/24
			var p := Vector3(s*5*cos(a),1.92+2.49*sin(a),0)
			var tip := Vector3(s*5*cos(b),1.92+2.49*sin(b),0)
			var rot := Basis(Vector3.BACK,atan2(tip.y-p.y,tip.x-p.x))
			emit("duck",cube,(p+tip)*0.5,Vector3(p.distance_to(tip)+0.014,0.057,20.25),rot)
			for k in 6:
				var off := Vector3.BACK*(-9.92+k*3.97)
				tube("green",p+off,tip+off,0.082,-1,8)
			for end in [-1,1]:
				var off: Vector3 = Vector3.BACK*10.083*end
				tube("slate",p+off,tip+off,0.073,-1,8)
	for z in [-5.97,-1.98,1.99,5.96]:
		box("iron",0,3.69,z,7.14,0.11,0.096)
		strip_light(-0.74,3.58,z,Color("dcebee"),3.5)
		for s in [-1,1]:
			tube("zinc",Vector3(s*3.1,3.69,z),Vector3(s*4.59,2.83,z),0.043)
		tube("rubber",Vector3(2.44,3.55,z-2),Vector3(2.44,3.55,z+2),0.029)
	box("slate",0,2.89,12.762,4.14,0.62,0.091)
	plaque("HELIX    /    INTAKE",0,2.89,12.849,4.06,0.56,"oxide")
	for s in [-1,1]:
		box("aged",s*1.68,1.27,12.36,0.11,2.74,0.11,true)
		beam("aged",Vector3(s*1.68,2.59,12.36),Vector3(s*1.68,2.97,9.92),0.13,0.13)
	box("slate",0,2.87,11.36,4.02,0.105,2.98,false,Basis(Vector3.RIGHT,0.154))
	strip_light(0,2.57,12.36,Color("ffd3a6"))
	_triage()
	_compound()

func _canvas_end(side: int) -> void:
	# Cut each end cap to the actual roof ribs. Keep the entry clear right
	# through the fabric and the collision shape at both ends of the ward.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1,1]:
		box("duck",s*3.195,0.96,side*9.92,3.61,1.92,0.12,true)
		box("slate",s*1.35,1.25,side*9.92,0.092,2.5,0.19)
		var edge := 0.0
		for i in range(1,13):
			var x := 5.0*sin(i*PI/24)
			var last := edge
			for stop: float in [1.39,x]:
				if stop <= last or stop > x:
					continue
				var bottom := 2.45 if stop<=1.39 else 1.91
				var a := Vector3(last*s,bottom,side*9.92)
				var b := Vector3(stop*s,bottom,side*9.92)
				var c := Vector3(a.x,1.92+2.49*sqrt(maxf(0,1-a.x*a.x/25)),a.z)
				var e := Vector3(b.x,1.92+2.49*sqrt(maxf(0,1-b.x*b.x/25)),b.z)
				for front in [true,false]:
					st.set_normal(Vector3.FORWARD*s if front else Vector3.BACK*s)
					for v: Vector3 in ([a,b,c,c,b,e] if front else [c,b,a,e,b,c]):
						st.set_uv(Vector2(v.x,v.y))
						st.add_vertex(v)
				last = stop
			edge = x
	st.generate_tangents()
	# append_from joins this fabric to the already indexed rib and wall batches.
	st.index()
	emit("duck",st.commit(),Vector3.ZERO,Vector3.ONE,Basis.IDENTITY)
	box("slate",0,2.48,side*9.92,2.77,0.126,0.18)
	solid("metal",Vector3(0,3.21,side*9.92),Vector3(2.77,1.53,0.16))
	for s in [-1,1]:
		solid("metal",Vector3(3*s,2.43,side*9.92),Vector3(3.18,1.08,0.12))

func _triage() -> void:
	near = true
	for i in 4:
		var z := -7.24+3.47*i
		prop("gurney" if i==1 else "cot",-3.44,0,z,PI/2)
		prop("iv_stand",-4.32,0,z+1.14,0.2,false)
		if i in [0,2]:
			prop("+privacy_screen",-3.6,0,z+1.61)
		prop("medical_case" if i!=2 else "duffel_bag",-2.1,0,z+0.95,0.11+i*0.15)
		var x := -2.1
		tube("zinc",Vector3(x,0,z-0.89),Vector3(x,2.12,z-0.89),0.024)
		tube("iron",Vector3(x,0,z-0.89),Vector3(x,0.044,z-0.89),0.151)
		tube("slate",Vector3(x,0.039,z-0.89),Vector3(x,0.114,z-0.89),0.073,0.032)
		box("iron",x,2.04,z-0.861,0.061,0.104,0.089)
		plaque("0"+str(i+1),x,2.04,z-0.81,0.34,0.23,"slate")
	bench(3.32,2.7)
	bench(3.32,-5)
	prop("+wristband_tray",2.81,0.9,2.76,-0.07,false)
	prop("+wash_bottle",3.41,0.9,2.6,0.2,false)
	prop("+sharps_container",4.12,0.9,2.75,0,false)
	prop("+specimen_bag_tray",3.62,0.9,-5,0.11,false)
	prop("+pipette_stand",2.58,0.9,-4.92,0,false)
	prop("+medical_cabinet",4.42,0,-1.23,-PI/2)
	prop("+medical_cart",2.68,0,6.73,-0.51)
	prop("+exam_lamp",3.94,0,-6.29,0.4)
	prop("+discarded_disposable_glove",2.09,0.01,5.22,0,false)
	prop("wheelchair",-3.01,0,7.74,0.46)
	# Clip rail with charts above the field beds.
	box("iron",-4.86,1.32,0,0.057,0.066,19.74)
	for i in 4:
		var z := -7.24+3.47*i
		box("slate",-4.77,1.33,z,0.04,0.49,0.34)
		box("linen",-4.743,1.32,z,0.017,0.394,0.29)
		box("iron",-4.72,1.52,z,0.045,0.06,0.126)
		for j in 7:
			box("iron",-4.731,1.43-j*0.04,z,0.008,0.007,0.187 if j%3 else 0.11)
	prop("+used_bandage_wrapper",-2.18,0.006,3.58,0.44,false)
	prop("+camp_table",-3.48,0,5.81,0.05)
	prop("+steel_locker_damaged",4.32,0,8.7,-PI/2)
	prop("+spill_kit",3.89,0,-8.23)
	for i in 9:
		box("iron",0,0.005,-8.64+i*2.12,2.17,0.01,2.06)
		for s in [-1,1]:
			box("gold",s*1.02,0.014,-8.64+i*2.12,0.067,0.01,1.38)
	near = false

func _compound() -> void:
	for s in [-1,1]:
		var x: float = s*5.23
		box("basalt",x,0.08,21,0.79,0.48,0.85,true)
		for k in 4:
			box("enamel" if k%2 else "oxide",x,0.48+k*0.33,21,0.2,0.301,0.2)
		bollard(s*3.6,23.07)
	prop("+flattened_grass_patch",-6.93,land(-6.93,20.3)+0.003,20.3,1.2,false)
	prop("+warning_tape_in_debris",5.01,-0.093,21.84,0,false)
	prop("+child_backpack",-6.19,-0.092,16.73,0.72,false)
	prop("suitcase",-6.29,-0.1,15.36,0.52)
	# Queue rails stop short of the service gap at the west end.
	for x in [-7.8,-4.88,-1.96,1.96]:
		for z in [14,17.5,21]:
			var p := Vector3(x,-0.1,z)
			tube("iron",p,p+Vector3.UP*0.12,0.22)
			tube("zinc",p,p+Vector3.UP*1.14,0.048)
			for h in [0.45,1.04]:
				tube("iron",p+Vector3.UP*(h-0.049),p+Vector3.UP*(h+0.049),0.069)
		for y in [0.35,0.94]:
			tube("oxide" if y>0.6 else "zinc",Vector3(x,y,14),Vector3(x,y,21),0.043)
		solid("metal",Vector3(x,0.48,17.5),Vector3(0.13,1.15,7.11))
	for side in [-1,1]:
		for k in 9:
			var z := -22+k*5.5
			var x: float = side*23.52
			tube("iron",Vector3(x,-0.25,z),Vector3(x,2.26,z),0.069)
			if k==8 or k==3 or (side==1 and k==6):
				continue
			box("slate",x,0.91,z+2.75,0.065,1.91,5.42,true)
			for y in [0.12,1.82]:
				box("zinc",x,y,z+2.75,0.106,0.074,5.48)
			box("stripe",x,1.34,z+2.75,0.087,0.19,5.42)
			for j in 12:
				box("tin",x,0.943,z+0.199+j*0.463,0.091,1.631,0.053)
			for y in [0.16,1.79]:
				tube("iron",Vector3(x,y-0.071,z),Vector3(x,y+0.071,z),0.089)
		for z in [-21,21]:
			for i in 3:
				prop("concrete_roadblock",side*(10.1+i*4.45),-0.1,z,side*0.063)
	# Covered wash line. Pipes to a separate water supply and waste drums.
	for x in [-18.4,-10.62]:
		for z in [-10.84,0,10.84]:
			box("iron",x,1.46,z,0.14,3.12,0.14,true)
	box("duck",-14.5,3.09,0,8.88,0.15,22.42,false,Basis(Vector3.BACK,-0.046))
	for z in [-10.84,0,10.84]:
		beam("zinc",Vector3(-18.45,3.16,z),Vector3(-10.55,2.81,z),0.17,0.18)
	for z in [-6,0,6]:
		prop("+field_wash_station",-13,-0.1,z,PI/2)
		conduit("slate",[Vector3(-13.13,0.944,z),Vector3(-13.47,1.137,z),Vector3(-13.47,2.851,z)],0.024)
		tube("iron",Vector3(-13.47,2.789,z),Vector3(-13.47,2.922,z),0.047)
		prop("plastic_chemical_barrel",-16.69,-0.1,z+1.48)
	conduit("slate",[Vector3(-15.58,1.89,-14.51),Vector3(-13.47,1.89,-14.51),Vector3(-13.47,2.851,-11.19),Vector3(-13.47,2.851,6.04)],0.038)
	for z in [-10.84,0,6]:
		tube("iron",Vector3(-13.47,2.839,z),Vector3(-13.47,3.042,z),0.016)
	prop("+loose_hose_with_fittings",-14.95,-0.095,7.94,0.51,false)
	prop("water_tank",-15.58,-0.1,-14.51)
	prop("delivery_van",12.24,-0.1,13.47,-0.34)
	prop("truck_box",15.32,-0.1,-10,PI)
	prop("generator",11,-0.1,-1.6,0.32)
	prop("+work_light_tripod",7.74,-0.1,16.68,0.6)
	prop("+spill_kit",9.38,-0.1,-7.26)
	prop("oxygen_rack",15.78,-0.1,5,-PI/2)
	prop("+torn_refuse_sack",13.31,-0.1,8,0,false)
	for s in [-1,1]:
		box("iron",s*5.23,2.22,21,0.18,4.68,0.19,true)
		beam("iron",Vector3(s*5.23,3.1,21),Vector3(s*3.9,4.42,21),0.15,0.13)
	box("iron",0,4.51,21,11.12,0.21,0.29)
	plaque("QUARANTINE    /    HOLD",0,4.38,21.19,8.92,1.15,"oxide")
