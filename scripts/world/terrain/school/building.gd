extends "res://scripts/world/terrain/cove_yard.gd"

const Layout := preload("res://scripts/world/terrain/school/layout.gd")
const H := 3.42
const HIGH := 6.8
const WARM := Color("ffd19a")

func finish(key: String) -> Material:
	if key.begins_with("school/") and not materials.has(key):
		var spec: Array = {
			"plaster":["lime","ded8bc",0.63], "dado":["lime","819b93",0.67],
			"porcelain":["enamel","f6efe2",0.95], "trim":["slate","394849",0.71],
			"masonry":["brick","b36349",0.74], "line":["lime","fff3ce",0.8],
			"court":["board","e0ab71",0.31], "asphalt":["stone","676360",0.23],
			"vct":["stone","e2d9bd",0.47],"acoustic":["lime","e5dfce",0.67],
		}[key.get_file()]
		var mat: StandardMaterial3D = super.finish(spec[0]).duplicate()
		mat.albedo_color = Color(spec[1])
		mat.uv1_scale = Vector3.ONE*float(spec[2])
		if key in ["school/asphalt","school/vct"]:
			var family := "tile" if key=="school/vct" else "asphalt"
			var base := "res://assets/materials/%s/%s_" % [family,family]
			mat.albedo_texture = load(base+"albedo.jpg")
			mat.normal_texture = load(base+"normal.jpg")
			mat.roughness_texture = load(base+"orm.jpg")
			mat.ao_texture = mat.roughness_texture
			if family=="asphalt":
				mat.roughness = lerpf(0.91,0.36,terrain.rain)
		materials[key] = mat
	return super.finish(key)

func shell() -> void:
	materials.bulb = finish("bulb").duplicate()
	_deck(-28,26,-Layout.HALL,Layout.HALL,false)
	for side in [-1,1]:
		_exit(26 if side>0 else -28,side)
		var rooms: Array = Layout.NORTH if side<0 else Layout.SOUTH
		for i in rooms.size():
			var room: Array = rooms[i]
			var a := float(room[0])
			var b := float(room[1])
			var edge := float(room[2])
			var inner: float = Layout.HALL*side
			var gym := edge==-16.5
			var lobby := edge==10
			var top := HIGH if gym else H
			_deck(a,b,minf(inner,edge),maxf(inner,edge),gym)
			_corridor(room,side,top,lobby)
			if lobby:
				_entry()
			else:
				_bays(a,b,edge,side,top,gym,room[5]=="service" and side>0 or a==23)
			if i>0:
				var previous := float(rooms[i-1][2])
				var common := minf(absf(previous),absf(edge))
				_partition(a,inner,side*common,H)
				if previous!=edge:
					_return_wall(a,side*common,side*maxf(absf(previous),absf(edge)),top)
				if gym:
					_return_wall(a,inner,side*common,HIGH,H)
			if i==0 or i==rooms.size()-1:
				_return_wall(a if i==0 else b,inner,edge,top)
	for x in [-25,-17,-9,-1,7,15,23]:
		strip_light(x,H-0.12,0,WARM,2.3)
	flush()
	near = true

func _flush_interior() -> void:
	# The slab and walls shadow the rooms. Keep the extra directional cascades
	# off the lettering, fittings, seat frames, books and other interior stock.
	var start := get_child_count()
	flush()
	for i in range(start,get_child_count()):
		var visual := get_child(i) as GeometryInstance3D
		if visual:
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			DistanceFade.settle(visual,36,6)

func _occlude(p: Vector3,size: Vector3) -> void:
	var screen := OccluderInstance3D.new()
	var volume := BoxOccluder3D.new()
	volume.size = size
	screen.occluder = volume
	screen.position = p
	add_child(screen)

func _deck(a: float,b: float,lo: float,hi: float,gym: bool) -> void:
	var x := (a+b)/2
	var z := (lo+hi)/2
	var top := HIGH if gym else H
	# One continuous collision floor, with thin finish and exposed slab edges.
	box("basalt",x,-0.21,z,b-a,0.38,hi-lo,true)
	box("school/court" if gym else "school/vct",x,-0.01,z,b-a,0.02,hi-lo)
	solid("wood" if gym else "concrete",Vector3(x,-0.01,z),Vector3(b-a,0.02,hi-lo))
	box("basalt",x,top+0.13,z,b-a,0.24,hi-lo,true)
	_occlude(Vector3(x,top+0.13,z),Vector3(b-a,0.21,hi-lo))
	box("school/acoustic",x,top,z,b-a,0.02,hi-lo)
	box("rubber",x,top+0.26,z,b-a,0.028,hi-lo)

func _ceiling_grid() -> void:
	for i in 44:
		var x := -27.4+i*1.22
		var lo := -9.5 if x < -15 or x >= -2 else -12.5
		if x>6:
			lo = -1.35
		box("stone",x,H-0.016,(lo+8.5)/2,0.019,0.019,8.5-lo)
	for j in 29:
		var z := -9.2+j*0.61
		var end := 6.0 if z< -1.35 else 26.0
		box("stone",(end-28)/2,H-0.017,z,end+28,0.018,0.021)
	for j in 5:
		box("stone",-8.5,H-0.017,-12.24+j*0.61,13,0.018,0.021)

func _partition(x: float,a: float,b: float,top: float) -> void:
	var z := (a+b)/2
	var span := absf(a-b)
	box("lime",x,top/2,z,0.16,top,span,true)
	_occlude(Vector3(x,top/2,z),Vector3(0.14,top,span))
	box("school/dado",x,0.55,z,0.17,1.1,span)
	box("school/trim",x,0.069,z,0.195,0.138,span)
	box("aged",x,1.11,z,0.19,0.048,span)

func _return_wall(x: float,a: float,b: float,top: float,base := 0.0) -> void:
	var z := (a+b)/2
	var span := absf(a-b)
	box("school/masonry",x,(top+base)/2+0.18,z,0.25,top-base+0.36,span)
	solid("concrete",Vector3(x,(top+base)/2+0.18,z),Vector3(0.25,top-base+0.36,span))
	box("stone",x,top+0.402,z,0.33,0.084,span)
	if base==0 and x in [-28,26]:
		var offset := signf(x)
		box("school/plaster",x-0.13*offset,top/2,z,0.02,top,span)
		box("basalt",x,0.18,z,0.28,0.37,span)

func _corridor(room: Array,side: int,top: float,lobby: bool) -> void:
	var z := side*Layout.HALL
	var start := float(room[0])
	var half := 1.02 if room[2]==-16.5 else (2.32 if lobby else 0.8)
	for door: float in room[3]:
		_hall_panel(start,door-half,z,top)
		var head := 2.68 if lobby else 2.3
		box("lime",door,(head+top)/2,z,half*2,top-head,0.16,true)
		for s in [-1,1]:
			box("aged",door+s*half,head/2,z,0.09,head,0.224)
		box("aged",door,head,z,half*2+0.11,0.09,0.224)
		if not lobby:
			# A propped leaf, with a wired vision light, a kick plate and a lever.
			var x: float = door-half+0.074
			var dz: float = z+side*0.82
			box("oak",x,0.61,dz,0.062,1.21,1.45,true)
			box("oak",x,2.105,dz,0.062,0.275,1.45,true)
			for s in [-1,1]:
				box("oak",x,1.591,dz+s*0.611,0.062,0.753,0.228)
			box("pane",x,1.591,dz,0.012,0.753,1)
			box("zinc",x,0.158,dz,0.073,0.264,1.39)
			tube("zinc",Vector3(x-0.11,1,dz+side*0.59),Vector3(x+0.11,1,dz+side*0.59),0.026)
			tube("iron",Vector3(x+0.11,1,dz+side*0.59),Vector3(x+0.11,1,dz+side*0.41),0.019)
			_sign(room[4],Vector3(door,2.61,z-side*0.117),1.95,0.29,0.0 if side<0 else PI)
			if room[5]!="public":
				_sign("JCC  /  STAFF ONLY",Vector3(door+half+0.38,1.51,z-side*0.117),0.64,0.19,0.0 if side<0 else PI,"oxide")
		start = door+half
	_hall_panel(start,room[1],z,top)
	if top>H:
		box("school/masonry",16,(HIGH+H)/2+0.18,z+0.12,20,HIGH-H+0.36,0.078)
		box("stone",16,HIGH+0.4,z,20.3,0.09,0.37)

func _hall_panel(lo: float,hi: float,z: float,top: float) -> void:
	var x := (lo+hi)/2
	box("lime",x,top/2,z,hi-lo,top,0.16,true)
	_occlude(Vector3(x,top/2,z),Vector3(hi-lo,top,0.14))
	box("school/dado",x,0.55,z,hi-lo,1.10,0.174)
	box("aged",x,1.11,z,hi-lo,0.048,0.20)
	box("school/trim",x,0.068,z,hi-lo,0.136,0.21)

func _sign(words: String,p: Vector3,width: float,height: float,yaw := 0.0,key := "green") -> void:
	var rot := Basis(Vector3.UP,yaw)
	emit("iron",cube,p,Vector3(width,height,0.043),rot)
	emit(key,cube,p+rot.z*0.023,Vector3(width-0.024,height-0.024,0.02),rot)
	var letters := TextMesh.new()
	letters.text = words
	letters.depth = 0.0
	letters.font_size = 48
	letters.pixel_size = 0.003
	var bounds := letters.get_aabb()
	var k := minf((width-0.068)/bounds.size.x,(height-0.041)/bounds.size.y)
	emit("linen",letters,p+rot.z*0.04-rot*bounds.get_center()*k,Vector3.ONE*k,rot)

func _masonry(lo: float,hi: float,bottom: float,top: float,z: float,side: int) -> void:
	var mid := Vector3((lo+hi)/2,(bottom+top)/2,z)
	var size := Vector3(hi-lo,top-bottom,0.255)
	emit("school/masonry",cube,mid,size,Basis.IDENTITY)
	solid("concrete",mid,size)
	box("school/plaster",mid.x,mid.y,z-side*0.134,size.x,size.y,0.021)
	if bottom==0:
		box("basalt",mid.x,-0.102,z,size.x,0.202,0.254)
		box("school/dado",mid.x,0.395,z-side*0.151,size.x,0.79,0.02)
		box("school/trim",mid.x,0.06,z-side*0.172,size.x,0.12,0.028)

func _bays(a: float,b: float,z: float,side: int,top: float,gym: bool,service: bool) -> void:
	var count := maxi(1,roundi((b-a)/4.15))
	var step := (b-a)/count
	var low := 4.62 if gym else (1.96 if service else 0.89)
	var high := top-0.63
	_masonry(a,b,0,low,z,side)
	_masonry(a,b,high,top+0.36,z,side)
	box("stone",(a+b)/2,top+0.40,z,b-a,0.084,0.37)
	box("basalt",(a+b)/2,0.12,z,b-a,0.32,0.292)
	box("iron",(a+b)/2,top+0.31,z+side*0.15,b-a,0.058,0.047)
	var last := a
	for i in count:
		var x := a+(i+0.5)*step
		var half := step*0.353
		_masonry(last,x-half,low,high,z,side)
		_glazing(x,low,high,z,half,side)
		last = x+half
	_masonry(last,b,low,high,z,side)
	var pipe := a+0.28
	conduit("tin",[Vector3(pipe,top+0.32,z+side*0.12),Vector3(pipe,top-0.04,z+side*0.208),
		Vector3(pipe,0.22,z+side*0.208),Vector3(pipe,0.05,z+side*0.51)],0.061)
	for y in [0.45,2.55]:
		box("iron",pipe,y,z+side*0.2,0.15,0.054,0.15)

func _glazing(x: float,low: float,high: float,z: float,half: float,side: int) -> void:
	var h := high-low
	box("pane",x,low+h/2,z,half*2,h,0.014)
	solid("glass",Vector3(x,low+h/2,z),Vector3(half*2,h,0.055))
	for i in 5:
		box("zinc",x+half*(i*0.5-1),low+h/2,z,0.052 if i%4==0 else 0.029,h,0.104)
	for ratio in [0.0,0.36,0.78,1.0]:
		box("zinc",x,low+h*ratio,z,half*2,0.042,0.114)
	box("stone",x,low,z+side*0.026,half*2+0.147,0.094,0.394)
	box("basalt",x,high+0.047,z+side*0.027,half*2+0.23,0.097,0.26)
	if low<1.5:
		var slats := rng.randi_range(1,9)
		for i in slats:
			box("duck",x,high-0.066-i*0.047,z-side*0.118,half*2-0.08,0.015,0.059,false,Basis(Vector3.RIGHT,0.68))
		for s in [-1,1]:
			box("cream",x+half*0.72*s,high-0.024*slats,z-side*0.13,0.01,0.048*slats,0.009)

func _exit(x: float,side: int) -> void:
	for s in [-1,1]:
		box("brick",x,1.7,1.17*s,0.25,3.4,0.36,true)
		box("iron",x,1.16,0.97*s,0.26,2.32,0.073)
	box("brick",x,3.06,0,0.25,1.45,1.98,true)
	box("stone",x,H+0.402,0,0.33,0.084,2.7)
	_sign("EXIT",Vector3(x-side*0.16,2.62,0),0.66,0.3,-side*PI/2,"oxide")
	box("stone",x+side*0.88,-0.102,0,1.8,0.158,2.56,true)

func _entry() -> void:
	for s in [-1,1]:
		_masonry(-4 if s<0 else 2.2,-2.2 if s<0 else 5,0,4.91,10,1)
		_glazing(1.67*s,0.065,2.96,10,0.535,1)
		box("iron",s*1.107,1.49,10,0.084,2.98,0.173)
		# Pair of aluminum doors held open on the outside of the vestibule.
		box("pane",s*1.106,1.124,10.55,0.016,2.237,1.096)
		for z in [10.04,11.061]:
			box("zinc",s*1.106,1.15,z,0.092,2.29,0.085)
		for y in [0.155,1.03,2.245]:
			box("zinc",s*1.106,y,10.55,0.098,0.29 if y<0.2 else 0.09,1.094)
		solid("metal",Vector3(s*1.106,1.14,10.55),Vector3(0.09,2.28,1.08))
		conduit("iron",[Vector3(s*1.1,1,10.96),Vector3(s,1,10.96),Vector3(s,1,10.21),Vector3(s*1.1,1,10.21)],0.027)
		strip_light(s*1.36,2.913,11.17,WARM,2.25)
	_glazing(0,2.35,2.96,10,1.09,1)
	_masonry(-2.2,2.2,2.96,4.91,10,1)
	box("stone",0.5,4.968,10,9.31,0.124,0.39)
	box("stone",0,3.133,11.2,6.23,0.25,2.73,true)
	box("iron",0,3.27,11.2,6.32,0.066,2.79)
	for i in 2:
		var letters := TextMesh.new()
		letters.text = ["W O O D L A N D S","E L E M E N T A R Y"][i]
		letters.pixel_size = 0.006
		letters.font_size = 81
		letters.depth = 0.065
		emit("enamel",letters,Vector3(0,4.43-i*0.56,10.208)-letters.get_aabb().get_center(),Vector3.ONE,Basis.IDENTITY)
