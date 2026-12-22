extends "res://scripts/world/terrain/cove_yard.gd"

func build_site() -> void:
	town = true
	if title == "Motor Service":
		_garage()
		return
	slab("floor_oak")
	for x in [-5.,0.,5.]:
		spill(Vector3(x,2.66,-1.53),.96,6.46)
	# Market hall under two unequal pitches, with a deep south gallery.
	for x in [-8.76,-4.38,0,4.38,8.76]:
		box("aged",x,3.07,-1,0.19,0.24,10.14)
		beam("board",Vector3(x,2.95,-6.5),Vector3(x,5.67,-1.5),0.18,0.24)
		beam("board",Vector3(x,5.67,-1.5),Vector3(x,2.84,6.96),0.18,0.24)
		beam("tar",Vector3(x,5.53,-1.5),Vector3(x,3.07,-1.5),0.16,0.19)
		for z in [-5.84,3.89]:
			if x==0:
				continue
			box("tar",x,1.58,z,0.23,3.17,0.24,true)
			box("iron",x,0.171,z,0.268,0.327,0.281)
			box("iron",x,2.31,z,0.266,0.177,0.27)
			for s in [-1,1]:
				if absf(x+s)>9:
					continue
				beam("aged",Vector3(x,2.2,z),Vector3(x+s,3.12,z),0.15,0.13)
	box("tar",0,3.14,3.89,18.18,0.23,0.24)
	box("tar",0,3.08,-5.84,18,0.18,0.24)
	for s in [-1,1]:
		var span := 5.12 if s==-1 else 8.7
		var angle: float = s*atan(2.81/span)
		for i in 19:
			var x := (i-9)*1.02
			var p := Vector3(x,4.44,-1.5+s*span/2)
			var rot := Basis(Vector3.RIGHT,angle)
			var length := sqrt(span*span+7.9)
			emit("green" if i%7 else "slate",cube,p,Vector3(1.02,0.15,length),rot)
			emit("zinc",cube,p+Vector3.RIGHT*0.494+rot.y*0.085,Vector3(0.043,0.075,length),rot)
		box("brick",s*5.35,1.52,-5.89,7.26,3.04,0.21,true)
		box("sage",s*8.85,0.47,-0.93,0.24,0.94,9.72,true)
		for i in 5:
			box("cream",s*8.79,1.96,-5.48+i*2.23,0.24,2.11,0.135)
		box("pane",s*8.87,1.94,-0.91,0.04,2.02,9.44,true)
		box("cream",s*8.86,1.94,-0.91,0.15,0.075,9.44)
		box("red",s*5.41,0.43,3.94,6.74,0.86,0.11,true)
		box("oak",s*5.41,0.91,3.94,6.93,0.104,0.46)
		for i in 13:
			box("cream",s*(2.23+i*0.516),0.42,4.013,0.046,0.81,0.036)
		box("aged",s*5.67,1.29,8.73,0.16,2.9,0.15,true)
		box("green",s*5.67,1.82,8.84,1.48,0.68,0.1)
		plaque("FEED" if s>0 else "SEED",s*5.67,1.82,8.94,1.37,0.55,"oxide")
		for i in 6:
			box("linen" if i%2 else "stripe",s*(2.58+i*1.05),2.72,5.96,1.05,0.066,3.92,false,Basis(Vector3.RIGHT,0.18))
			box("linen" if i%2 else "stripe",s*(2.58+i*1.05),2.24,7.87,1.05,0.27,0.06)
		box("tar",s*5.67,2.48,7.84,0.105,0.091,1.91)
		box("aged",s*5.12,2.42,7.82,6.32,0.093,0.097)
		_pendant(s*3.24,3.12,-1.5,0.68)
	box("tar",0,5.84,-1.51,19.44,0.18,0.38)
	box("cream",0,2.98,7.15,10.58,0.9,0.11)
	plaque("VALLEY   COOPERATIVE",0,2.98,7.24,10.45,0.8)
	for x in [-3.6,3.6]:
		box("aged",x,2.72,6.53,0.11,0.11,1.22)
	_stalls()
	_tank()
	_roadside()
	prop("delivery_van",12.72,-0.1,6,0.45)
	prop("bench",-11.54,-0.1,3,PI/2)
	prop("+wheelbarrow",-10.3,-0.1,9.15,-0.28)
	prop("+broken_produce_crate",-4.7,-0.097,8.43,0.51,false)

func _stalls() -> void:
	near = true
	bench(-3.79,1.64)
	task_lamp(-4.12,1.41)
	prop("chair",-3.54,0,0.66,-0.3)
	prop("shelf_metal",-5.43,0,-2.03,PI/2)
	prop("+watering_can",-7.03,0,-1,0.52)
	prop("+broken_produce_crate",-2.46,0,-4.97,0.4)
	for x in [-4.35,4.35]:
		box("iron",x,2.91,1.02,0.057,0.41,0.056)
		strip_light(x,2.67,1.02,Color("ffe5b2"),2.55)
	prop("cash_register",-3.27,0.9,1.7,-0.24,false)
	prop("+chipped_ceramic_mug",-4.41,0.9,1.56,0,false)
	prop("+torn_shipping_envelope",-4.08,0.9,1.72,0.28,false)
	prop("+seed_packet_display",-6.42,0,1.57,0.23)
	prop("+paper_towel_dispenser",-8.21,0,0.13,PI/2)
	_panel(-4.88,1.76,-5.78,2.52,1.22)
	preload("res://scripts/world/terrain/cove_market.gd").install(self,true)
	for i in 3:
		prop("+fertilizer_sacks",-7.5+i*1.51,0,-4.42,i*0.12)
	prop("+fertilizer_sacks_split",2.72,0.01,-3.83,0.61)
	prop("+nursery_pot_stack",4.26,0.012,1.81,0.1)
	prop("+garden_trellis",7.92,0,2.7,-0.47)
	prop("+watering_can",3.09,0.01,0.04,0.39,false)
	for j in 2:
		for k in 4:
			var x := 2.72+k*0.87
			box("aged",x,0.58,-1.74+j*1.12,0.8,1.16,0.096,true)
			box("board",x,1.03,-1.2+j*1.12,0.8,0.12,0.99,false,Basis(Vector3.RIGHT,0.24))
			for s in [-1,1]:
				box("oak",x+s*0.381,1.14,-1.2+j*1.12,0.044,0.24,0.99,false,Basis(Vector3.RIGHT,0.24))
			box("oak",x,1,-0.68+j*1.12,0.82,0.25,0.058)
			for s in [-1,1]:
				beam("tar",Vector3(x+s*0.289,0.22,-1.74+j*1.12),Vector3(x+s*0.289,0.92,-0.694+j*1.12),0.075,0.072)
			# The two rows touch. Lift the rear tickets above the near trays.
			var tag_y := 1.46 if j==0 else 0.97
			var tag_z := -1.671 if j==0 else 0.48
			if j==0:
				box("iron",x,1.281,tag_z,0.028,0.42,0.027)
			box("iron",x,tag_y,tag_z,0.278,0.13,0.025)
			box("green",x,tag_y,tag_z+0.017,0.254,0.106,0.013)
			lettering(["OATS","BEANS","CORN","RYE"][k] if j==0 else ["SEED","PEAS","MEAL","FEED"][k],tag_y,tag_z+0.029,0.205,x)
			if (k+j)%3==1:
				prop("+folded_burlap_sack",x,1.17,-1.34+j*1.12,0,false)
	solid("wood",Vector3(4,0.51,-0.64),Vector3(3.58,1.06,2.23))
	near = false

func _tank() -> void:
	# Staved tank above a cross-braced stand, with a conical rain hat.
	var p := Vector3(13.32,-0.1,-8.8)
	for s in [-1,1]:
		for t in [-1,1]:
			var foot := p+Vector3(1.83*s,0,1.83*t)
			emit("stone",cube,foot,Vector3(0.86,0.85,0.86),Basis.IDENTITY)
			emit("aged",cube,foot+Vector3.UP*5,Vector3(0.34,10,0.34),Basis.IDENTITY)
			solid("wood",foot+Vector3.UP*5,Vector3(0.38,10,0.38))
			for i in 2:
				beam("iron",foot+Vector3.UP*(0.4+i*4.7),foot+Vector3(-3.66*s,5+i*4.7,0),0.127,0.137)
				beam("iron",foot+Vector3.UP*(0.4+i*4.7),foot+Vector3(0,5+i*4.7,-3.66*t),0.127,0.137)
	for y in [5.1,9.93]:
		emit("tar",cube,p+Vector3.UP*y,Vector3(4.43,0.24,4.43),Basis.IDENTITY)
	tube("aged",p+Vector3.UP*10,p+Vector3.UP*15,2.44,-1,32)
	for i in 6:
		tube("iron",p+Vector3.UP*(10.16+i*0.91),p+Vector3.UP*(10.27+i*0.91),2.48,-1,32)
	tube("green",p+Vector3.UP*15,p+Vector3.UP*16.92,2.87,0.19,32)
	tube("rust",p,p+Vector3.UP*10,0.21)
	for s in [-1,1]:
		var rail: Vector3 = p+Vector3(s*0.249,0,2.687)
		tube("iron",rail,rail+Vector3.UP*15.2,0.031)
		for y in [5.1,9.92,12.55,14.81]:
			var joint: Vector3 = rail+Vector3.UP*y
			tube("iron",joint,joint-Vector3.BACK*0.57,0.039)
	for i in 44:
		var rung := p+Vector3(0,i*0.332+0.35,2.687)
		tube("zinc",rung-Vector3.RIGHT*0.25,rung+Vector3.RIGHT*0.25,0.021,-1,10)
	solid("metal",p+Vector3.UP*5,Vector3(0.44,10,0.44))

const SERVICE := "motor_service"

func _garage() -> void:
	# The survey floor remains Y=0. The slab falls to the graded forecourt.
	box("basalt",0,-.32,0,w*2,.46,d*2,true)
	solid("concrete",Vector3(0,-.045,0),Vector3(w*2,.09,d*2))
	fitting(SERVICE,"service_slab",Vector3.ZERO)
	var fall := Basis(Vector3.RIGHT,.077)
	solid("concrete",Vector3(0,-.083,5.99),Vector3(12.94,.092,.98),fall)
	solid("concrete",Vector3(0,-.124,8.26),Vector3(12.94,.083,3.56))
	_garage_frontage()
	_garage_fitout()
	for s in [-1,1]:
		box("umber",s*5.57,2.31,d-0.12,1.86,4.62,0.24,true)
		box("oxide",s*2.45,4.09,d-0.02,4.42,1.22,0.18,true)
		for end in [-1,1]:
			var jamb: float = s*2.45+end*2.203
			box("iron",jamb,2.163,d-0.283,0.087,4.326,0.147)
			box("zinc",jamb+end*0.044,2.163,d-0.274,0.014,4.326,0.175)
			for h in [0.264,1.617,3.166]:
				box("iron",jamb+end*0.03,h,d-0.193,0.141,0.137,0.022)
		tube("iron",Vector3(s*2.45-2.22,4.06,d-0.433),Vector3(s*2.45+2.22,4.06,d-0.433),0.326)
		box("rubber",s*2.45,3.487,d-0.018,4.394,0.048,0.236)
		for i in 8:
			box("iron",s*2.45,3.54+i*0.15,d+0.08,4.31,0.037,0.042)
	box("umber",0,2.43,-d+0.1,2*w,4.86,0.21,true)
	box("stone",0,2.32,d-0.09,0.39,4.64,0.35,true)
	box("tin",0,4.87,0,2*w+0.45,0.17,2*d+0.47,true)
	prop("car_green",2.38,.49,0,PI)
	prop("car_rust",-7.26,-.1,8.67,-.28)

func _garage_frontage() -> void:
	# Stepped brick head and coping return around the two-bay roof.
	box("umber",0,5.131,d-.131,2*w,.782,.288)
	box("umber",0,5.663,d-.114,6.721,.421,.311)
	box("basalt",0,5.891,d-.091,6.888,.115,.398)
	box("zinc",0,5.953,d-.091,6.963,.039,.444)
	box("green",0,4.691,d+.042,13.22,.247,.188)
	box("enamel",0,4.73,d+.151,13.21,.041,.049)
	fitting(SERVICE,"bay_letters",Vector3(0,5.283,d+.224))
	for s in [-1,1]:
		box("basalt",4.925*s,5.556,d-.109,3.299,.117,.407)
		box("zinc",4.925*s,5.627,d-.109,3.302,.041,.457)
		box("umber",6.365*s,5.106,0,.267,.428,10.781)
		box("zinc",6.365*s,5.346,0,.392,.076,10.87)
		box("basalt",6.515*s,.344,0,.142,.843,11.08)
		for z in [-5.17,-1.72,1.73,5.18]:
			box("umber",s*6.554,2.48,z,.185,5.02,.441)
			box("basalt",s*6.56,.358,z,.245,.94,.513)
			box("basalt",s*6.56,4.713,z,.248,.243,.55)
		box("stone",s*6.519,2.88,0,.17,.124,10.82)
		fitting(SERVICE,"bay_hood",Vector3(2.45*s,0,d+.097))
		fitting(SERVICE,"service_notice"+str(7 if s<0 else 8),Vector3(5.521*s,2.091,d+.034))
		fitting(SERVICE,"service_notice"+str(12 if s<0 else 13),Vector3(s*6.531,1.76,3.391),Basis(Vector3.UP,s*PI/2))
		box("basalt",5.577*s,.321,d+.051,1.862,.667,.175)
		var foot := Vector3(5.067*s,0,d+.651)
		tube("gold",foot-Vector3.UP*.083,foot+Vector3.UP*.971,.099,-1,20)
		tube("basalt",foot+Vector3.UP*.956,foot+Vector3.UP*.987,.098,.086,20)
		for j in 2:
			tube("iron",foot+Vector3.UP*(.521+.176*j),foot+Vector3.UP*(.61+.176*j),.101,-1,20)
		solid("metal",foot+Vector3.UP*.461,Vector3(.191,1.034,.191))
		# Rear drains and high windows share the exterior pier spacing.
		box("zinc",6.59*s,4.951,0,.241,.159,10.91)
		var x: float = s*6.747
		conduit("zinc",[Vector3(6.51*s,4.93,-4.846),Vector3(x,4.671,-4.846),
			Vector3(x,.18,-4.846),Vector3(x+.21*s,.081,-4.846)],.077)
		for y in [.75,2.43,4.28]:
			box("iron",x-.038*s,y,-4.846,.26,.067,.179)
		for z in range(-4,5,2):
			box("tin",2.61*s,4.977,z,.063,.057,1.981)
	box("zinc",0,4.866,-d-.091,13.391,.21,.271)
	box("basalt",0,.314,-d-.026,13.093,.821,.15)
	fitting(SERVICE,"roof_extract",Vector3(3.14,4.954,-3.079))
	fitting(SERVICE,"wall_vent",Vector3(4.438,3.413,-d-.038),Basis(Vector3.UP,PI))
	fitting(SERVICE,"meter_box",Vector3(-3.46,1.71,-d-.108),Basis(Vector3.UP,PI))
	for i in 3:
		var x := -3.57+i*.12
		conduit("zinc",[Vector3(x,-.105,-d-.124),Vector3(x,4.296-i*.11,-d-.124),
			Vector3(4.7,4.296-i*.11,-d-.124),Vector3(4.7,4.167-i*.11,-d+.036)],.037)
	for i in range(-4,5):
		box("iron",i*1.21,4.185,-d-.081,.057,.393,.186)
	for x in [-1.92,2.37]:
		tube("zinc",Vector3(x,4.933,-2.351),Vector3(x,5.733,-2.351),.146)
		tube("iron",Vector3(x,5.709,-2.351),Vector3(x,5.812,-2.351),.238,.041)


func _roadside() -> void:
	# Water services and the old open drain run between the forecourt and the road.
	for j in 14:
		var x := -13.0+j*2
		var y := land(x,11.1)
		box("stone",x,y-0.065,11.1,1.988,0.19,1.88,true)
		if j!=7:
			box("basalt",x,y-0.028,12.08,1.975,0.21,0.156,true)
		if j in [0,10,13]:
			planting("tuft0",x,y+0.032,11.31,j*0.7,0.66)
	for s in [-1,1]:
		box("tar",s*7.78,0.29,5.74,0.176,0.67,3.32,true)
		for i in 3:
			box("aged",s*7.22,0.04+i*0.125,5.72,1.03,0.111,3.32)
		solid("wood",Vector3(s*7.21,0.16,5.72),Vector3(1.05,0.53,3.34))
		for j in 4:
			prop("+nursery_pot_stack" if j==2 else "+seedling_tray",s*7.16,0.35,4.58+j*0.74,j*0.051,false)
		box("iron",s*4.14,1.08,5.97,0.054,2.38,0.06)
		box("oxide",s*4.14,1.04,5.97,0.14,0.36,0.148)
	# Power drops turn off at the store and service bays. The poles face the street.
	var previous := Vector3.ZERO
	var index := 0
	for x in [-94,-58,-24,17,54,90]:
		var z: float = 14.72-0.022*x
		var at := Vector3(x,land(x,z),z)
		terrain.reserve_plot(Rect2(position.x+x-1.9,position.z+z-1.9,3.8,3.8),true)
		tube("aged",at-Vector3.UP*0.23,at+Vector3.UP*8.51,0.191,0.124)
		solid("wood",at+Vector3.UP*3,Vector3(0.36,6.4,0.36))
		emit("tar",cube,at+Vector3.UP*7.89,Vector3(0.18,0.19,2.34),Basis.IDENTITY)
		for s in [-1,1]:
			var cap := at+Vector3(0,8,s*0.99)
			fitting("sitework","porcelain",cap)
			beam("iron",at+Vector3.UP*7.255,cap-Vector3.UP*0.135,0.053,0.049)
			if index>0:
				var line := []
				for k in 11:
					var t := k*0.1
					line.append(previous.lerp(at,t)+Vector3(0,8.21-4.5*t*(1.0-t),s*0.99))
				conduit("rubber",line,0.023)
		if index in [2,3,4]:
			tube("zinc",at+Vector3(0,6.33,-0.42),at+Vector3(0,7.19,-0.42),0.29)
			conduit("iron",[at+Vector3.UP*6.1,at+Vector3(0,6.42,1.52),at+Vector3(0,6.42,2.24)],0.054)
			emit("slate",cube,at+Vector3(0,6.36,2.44),Vector3(0.46,0.16,0.88),Basis.IDENTITY)
			emit("enamel",cube,at+Vector3(0,6.28,2.44),Vector3(0.32,0.085,0.7),Basis.IDENTITY)
		if index==3:
			conduit("rubber",[at+Vector3(0,6.52,-0.5),Vector3(14,5.16,10),Vector3(10.34,4.96,4),Vector3(8.82,5.17,0)],0.031)
		previous = at
		index += 1

func _garage_fitout() -> void:
	for s in [-1,1]:
		# The brick pilasters carry a continuous steel lintel with high sash lights.
		for i in 4:
			var z := -5.17+i*3.45
			box("umber",s*6.34,2.36,z,0.32,4.72,0.47,true)
			box("basalt",s*6.17,0.44,z,0.24,0.88,0.45)
			box("iron",0,4.54,z,12.56,0.21,0.15)
		box("umber",s*6.36,1.44,0,0.26,2.88,10.8,true)
		box("umber",s*6.36,4.49,0,0.26,0.67,10.8,true)
		box("pane",s*6.36,3.5,0,0.05,1.38,10.81,true)
		box("zinc",s*6.32,3.54,0,0.18,0.074,10.81)
		box("stone",s*6.33,2.88,0,0.46,0.146,10.81)
		for i in 18:
			box("iron",s*6.33,3.51,-5.1+i*0.581,0.21,1.24,0.058)
		box("enamel",s*6.17,0.71,0,0.14,1.42,10.71)
		box("oxide",s*6.11,1.41,0,0.061,0.146,10.71)
		for z in [-3.38,2.91]:
			box("zinc",s*2.94,3.97,z,0.024,1.09,0.024)
			strip_light(s*2.94,3.43,z,Color("f4dfc3"),3.4)
	# Two independent bays. Cabinet fronts face the bench and cart route.
	fitting(SERVICE,"hydraulic_lift",Vector3(2.38,0,0))
	for s in [-1,1]:
		solid("metal",Vector3(2.38+1.62*s,1.843,0),Vector3(.336,3.684,.448))
	box("iron",0,1.14,-5.277,12.45,.101,.049)
	box("enamel",0,.665,-5.282,12.409,1.331,.089)
	box("oxide",0,1.41,-5.221,12.409,.15,.052)
	slats(4.44,3.41,-5.21,1.64,.91)
	fitting(SERVICE,"air_manifold",Vector3(4.39,2.091,-5.202))
	fitting(SERVICE,"service_notice15",Vector3(-2.482,2.147,-5.237))
	for i in 2:
		var y := 2.616+.129*i
		conduit("zinc",[Vector3(-6.18,y,3.749),Vector3(-6.18,y,-5.142),
			Vector3(6.059,y,-5.142),Vector3(6.059,y,3.743)],.032)
		for j in 7:
			box("iron",-5.513+j*1.783,y,-5.19,.054,.127,.178)
	for s in [-1,1]:
		fitting("sitework","isolator",Vector3(6.006*s,1.897,2.017),Basis(Vector3.UP,-s*PI/2))
		tube("iron",Vector3(6.031*s,1.956,2.017),Vector3(6.031*s,2.754,2.017),.037)
		for z in [-3.38,2.91]:
			tube("iron",Vector3(2.94*s,4.421,z),Vector3(2.94*s,4.421,-5.143),.026)
	_service_gear("parts_bench",.879,-4.746)
	_service_gear("rolling_chest",5.568,-2.841,-PI/2)
	_service_gear("shop_crane",-3.86,-1.36,.24)
	_service_gear("trolley_jack",.88,3.19,.28)
	_service_gear("air_reel",5.348,1.85)
	_service_gear("compressor",5.61,3.676,-PI/2)
	_service_gear("store_rack",-5.783,-.68,PI/2)
	_service_gear("stack",-5.45,2.88)
	for i in 3:
		_service_gear("stack",-4.43+i*.849,-4.808+i*.145)
	prop("+jack_stands",-3.29,0,2.04,.36,false)
	prop("+oil_drain_pan",-1.39,0,-.76,.12,false)
	prop("+loose_hose_with_fittings",4.94,.015,0,.27,false)
	prop("+damaged_drain_grate",-1.72,.004,3.88,0,false)
	prop("+steel_locker_damaged",-5.64,0,-4.41,PI/2)
	prop("+work_light_tripod",-2.42,0,-2.94)
	spill(Vector3(-3.,2.8,-.12),.59,6.2)
	spill(Vector3(3.,2.8,-.12),.56,6.2)

func _service_gear(id: String,x: float,z: float,turn := 0.) -> void:
	var axes := Basis(Vector3.UP,turn)
	var p := Vector3(x,0,z)
	var bounds: AABB = fittings(SERVICE).meshes[id].get_aabb()
	fitting(SERVICE,id,p,axes)
	solid("metal",p+axes*bounds.get_center(),bounds.size,axes)
