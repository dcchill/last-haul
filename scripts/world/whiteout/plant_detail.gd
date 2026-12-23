extends RefCounted
## Small, separately batched working parts of the open plant yards.
const Shop := preload("res://scripts/world/whiteout/fabrication.gd")
const ZINC := "metal_galv"
const IRON := "steel_dark"
const FIRE := "paint_orange"
const BLACK := "rubber"
const IVORY := "metal_white"

static func receiver(kit, p: Vector3) -> void:
	var frame: MeshKit = kit.intermediate
	var front := signf(p.z)
	frame.push_at(p,Vector3(0,0 if front>0 else 180,0))
	# A bolted manway in the free bay between the top headers and ladder.
	var hub := Vector3(3.177,2.31,1.084)
	if front<0:
		hub.x = -hub.x
	frame.push_at(hub,Vector3(0,71*front,0))
	frame.cyl(IRON,Vector3.ZERO,.73,.492,32,Vector3.BACK)
	frame.cyl(ZINC,Vector3.BACK*.248,.674,.114,32,Vector3.BACK)
	frame.cyl(IRON,Vector3.BACK*.322,.488,.041,32,Vector3.BACK)
	frame.cyl(ZINC,Vector3.BACK*.35,.448,.023,32,Vector3.BACK)
	for j in 16:
		var a := Vector3.UP.rotated(Vector3.BACK,j*PI/8)*.593
		frame.cyl(IRON,a+Vector3.BACK*.327,.041,.087,6,Vector3.BACK)
	for s: int in [-1,1]:
		var a := Vector3(s*.241,-.113,.342)
		Shop.line(frame,FIRE,[a,a+Vector3.BACK*.135,a+Vector3(0,.22,.135),a+Vector3.UP*.22],.026,8)
	frame.pop()
	_cage(frame,3.51,2.862,8.177)
	frame.pop()

static func mast(kit,p: Vector3) -> void:
	var frame: MeshKit = kit.intermediate
	frame.push_at(p)
	_cage(frame,1.93,3.07,8.029)
	for side: int in [-1,1]:
		for i in 10:
			var dir := Vector3.UP.rotated(Vector3.RIGHT,i*TAU/10)
			frame.cyl(IRON,Vector3(2.42*side,8.67,0)+dir*.4,.056,.094,6,Vector3.RIGHT)
		for x: float in [.893,1.094]:
			Shop.line(frame,ZINC,[Vector3(x*side,1.31,2.44),Vector3(x*side,2.624,2.44),Vector3(x*side,2.624,1.245)],.075)
	frame.pop()

static func _cage(frame: MeshKit,z: float,low: float,upper: float) -> void:
	for j in 14:
		var theta := j*PI/14.
		var a := Vector3(.547*cos(theta),low,z+.63*sin(theta))
		var b := Vector3(.547*cos(theta+PI/14.),low,z+.63*sin(theta+PI/14.))
		if j%3==1:
			frame.cyl(ZINC,a+Vector3.UP*.5*(upper-low),.022,upper-low,6)
		var n := ceili((upper-low)/1.289)
		for i in n+1:
			var off := Vector3.UP*(upper-low)*i/n
			frame.tube(FIRE,a+off,b+off,.026,-1.,6)
	for s: int in [-1,1]:
		for h: float in [low,upper-1.01]:
			frame.box(IRON,Vector3(.453*s,h,z),Vector3(.317,.086,.107))
		frame.cyl(FIRE,Vector3(.544*s,(low+upper)*.5,z),.027,upper-low,6)

static func cooler(kit,p: Vector3) -> void:
	var frame: MeshKit = kit.intermediate
	for side: int in [-1,1]:
		frame.push_at(p,Vector3(0,side*90,0))
		# Strainer and a short pressure equalising line fed from both
		# exposed banks. Couple into the blind corners of the louvres.
		var path := [Vector3(-4.012,1.44,3.959),Vector3(-4.012,1.855,4.851),Vector3(-4.012,5.4,4.851),Vector3(-4.012,6.326,4.851),Vector3(-4.012,6.326,3.771)]
		Shop.line(frame,ZINC,path,.132)
		for y: float in [2.05,4.04,5.66]:
			var foot := Vector3(-4.012,y,4.851)
			Shop.flange(frame,frame,foot,Vector3.UP,.133,8)
			frame.box(IRON,foot-Vector3(0,.262,.221),Vector3(.21,.154,.871))
		frame.cyl(FIRE,Vector3(-4.012,3.13,4.851),.241,.79,20)
		frame.box(IRON,Vector3(-4.012,3.13,5.069),Vector3(.228,.473,.109),.041)
		for j in 3:
			frame.box(IVORY,Vector3(-4.012,3.111+.106*(j-1),5.128),Vector3(.173,.028,.024))
		frame.pop()

static func bank(kit,p: Vector3) -> void:
	var frame: MeshKit = kit.intermediate
	for s: int in [-1,1]:
		frame.push_at(p+Vector3(3.333*s,2.34,0),Vector3(0,s*90,0))
		frame.box(IRON,Vector3(0,-.26,.24),Vector3(2.25,.045,.144))
		frame.box(IRON,Vector3(0,.881,.235),Vector3(2.579,.073,.493),.017)
		for x: int in [-1,1]:
			frame.box(IRON,Vector3(x*1.151,0,.248),Vector3(.048,1.788,.041))
			for j in 5:
				frame.cyl(ZINC,Vector3(x*1.151,.347*(j-2),.274),.018,.027,6,Vector3.BACK)
			var feed := Vector3(.816*x,-.813,.16)
			Shop.line(frame,BLACK,[feed,feed-Vector3.UP*.43,feed+Vector3(x*.39,-.43,-.096),feed+Vector3(x*.39,-.43,-.32)],.059)
			frame.cyl(IRON,feed-Vector3.UP*.115,.121,.217,12)
			frame.cyl(ZINC,feed-Vector3.UP*.193,.103,.058,12)
		for j in 3:
			var dial := Vector3(.53*(j-1),.11,.329)
			frame.cyl(IRON,dial,.14,.018,20,Vector3.BACK)
			frame.cyl(IVORY,dial+Vector3.BACK*.012,.129,.015,20,Vector3.BACK)
			for i in 7:
				var a := -110.+36.66*i
				frame.push_at(dial,Vector3(0,0,a))
				frame.box(FIRE if i==0 else IRON,Vector3(0,.101,.023),Vector3(.012,.029,.007))
				frame.pop()
			frame.push_at(dial,Vector3(0,0,54.*sin(p.x+j*2.764)))
			frame.box(IRON,Vector3(0,.034,.029),Vector3(.011,.138,.011))
			frame.pop()
			var cut := Vector3(.53*(j-1),-.503,.252)
			frame.cyl(IRON,cut,.128,.067,20,Vector3.BACK)
			frame.box(FIRE,cut+Vector3.BACK*.079,Vector3(.037,.209,.128),.008,Vector3(0,0,38 if s<0 else -23))
		frame.pop()
