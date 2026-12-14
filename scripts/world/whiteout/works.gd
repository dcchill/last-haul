extends Node3D
## Plant yards and connections. Access remains on the fixed survey geometry.
const Structure := preload("res://scripts/world/whiteout/structure.gd")
var terrain
var kit: Structure

func build(zone: Zone) -> void:
	terrain = zone.terrain
	_begin("LaboratoryLink",Vector3(-70,155.12,-237))
	_link()
	_begin("B02",Vector3(-349,214,4))
	for x: float in [-22,0,22]:
		_dish(Vector3(x,0,4 if x == 0 else -4), x*.021)
	_mast(Vector3(-29,0,16),24)
	_mast(Vector3(13,0,-18),17)
	_begin("D02",Vector3(71,72,181))
	for x in [-5,7]:
		for z in [-14,-3,10]:
			_cooler(Vector3(x,0,z))
	_transfer()
	_begin("H03",Vector3(298,21,-248))
	_substation()
	_begin("H04",Vector3(454,5,-339))
	_tank_farm()
	_begin("Headworks",Vector3(418,5,-220.5))
	_water()
	_begin("SouthLine",Vector3(-12,0,0))
	_cable(bool(zone.conditions.cable))
	kit.finish()
	kit = null
	if DisplayServer.get_name()!="headless":
		_verges()
	for code: String in ["B02","D02","H03","H04"]:
		var site: Dictionary = zone.terrain.plan.sites[code]
		zone.poi(code+"  "+site.name,Vector2(site.x,site.z))

func _verges() -> void:
	# Flexible 43 mm snow wands pick out the working road in poor light.
	# Group short lengths so each road can fall out of view around a bend.
	for label in terrain.plan.roads:
		var route: Array = terrain.plan.roads[label]
		var distance := 8.0
		var index := 0
		var near := MeshKit.new()
		for j in range(1,route.size()):
			var a := Vector2(route[j-1][0],route[j-1][1])
			var b := Vector2(route[j][0],route[j][1])
			var length := a.distance_to(b)
			var direction := a.direction_to(b)
			while distance<length:
				var center := a+direction*distance
				distance+=23
				index += 1
				for side in [-1,1]:
					var loc: Vector2 = center+direction.orthogonal()*4.13*side
					if absf(loc.y)>550 or terrain.features_at(loc).z>.23:
						continue
					var p: Vector3 = terrain.ground(loc)
					var up := Vector3(direction.x*.042,1,direction.y*.042)
					near.tube("rubber",p-up*.11,p+up*.57,.04,.037,6)
					near.tube("paint_orange",p+up*.57,p+up*1.76,.024,.018,6)
					for h in [.86,1.49]:
						near.cyl("metal_white",p+up*h,.027,.13,6,up.normalized())
					if index%4==0 and side==1:
						near.cyl("light_amber",p+up*1.77,.053,.078,8)
			distance-=length
			if (j%3==0 or j==route.size()-1) and not near.is_empty():
				var edge := near.build_instance(false)
				edge.visibility_range_end = 137.0
				edge.visibility_range_end_margin = 8
				add_child(edge)
				near = MeshKit.new()

func _begin(code: String, origin: Vector3) -> void:
	if kit:
		kit.finish()
	var section := Node3D.new()
	section.name = code
	section.position = origin
	add_child(section)
	kit = Structure.new(section)

func _pier(x: float, top: float, z: float, width: float) -> void:
	var p := kit.host.position+Vector3(x,0,z)
	var low: float = terrain.height_at(p.x,p.z)-p.y-.46
	if low < top:
		kit.box(kit.exterior,"concrete_dark",Vector3(x,(low+top)*.5,z),Vector3(width,top-low,width))

func _link() -> void:
	var length := 27.5
	var h := 2.0
	var fall := -atan(h/length)
	var span := sqrt(length*length+h*h)
	var rot := Vector3(rad_to_deg(fall),0,0)
	var center := Vector3(0,h*.5,length*.5)
	for level: float in [-.16,3.2]:
		kit.box(kit.exterior,"steel_dark",center+Vector3.UP*level,Vector3(3.8,.32,span+.04),true,rot)
	for sign_x: float in [-1,1]:
		for section in [[.53,1.06,"concrete_panel"],[1.85,1.58,"glass_blue"],[2.845,.41,"metal_galv"]]:
			kit.box(kit.exterior,section[2],center+Vector3(sign_x*1.72,section[0],0),Vector3(.17,section[1],span),true,rot)
		kit.box(kit.exterior,"paint_orange",center+Vector3(sign_x*1.82,.8,0),Vector3(.05,.24,span),false,rot)
		for i in 16:
			var p := Vector3(sign_x*1.73,h*i/15.0,length*i/15.0)
			kit.box(kit.exterior,"steel_dark",p+Vector3.UP*1.5,Vector3(.29,3.14,.15),false)
			if i in [3,7,12]:
				_pier(sign_x*1.35,p.y-.3,p.z,.72)
				kit.box(kit.interior,"light_office",p+Vector3(-sign_x*1.32,2.96,0),Vector3(.72,.09,.21),false)

func _dish(p: Vector3, yaw: float) -> void:
	kit.box(kit.exterior,"concrete_dark",p+Vector3.UP*.65,Vector3(8,1.4,8))
	kit.solid(p+Vector3.UP*4,Vector3(3.2,7,3.2),Vector3.ZERO,"metal")
	if not kit.visual:
		return
	var mk := kit.exterior
	mk.cyl("metal_galv",p+Vector3.UP*4.4,1.74,6.2,16)
	mk.cyl("paint_orange",p+Vector3.UP*6.4,1.86,.54,16)
	mk.cyl("steel_dark",p+Vector3.UP*7.5,2.1,1.1,16)
	mk.push_at(p+Vector3.UP*9.5,Vector3(45,rad_to_deg(yaw),0))
	var radius := 8.7
	for i in 24:
		var a := Vector3(cos(TAU*i/24),0,sin(TAU*i/24))
		var b := a.rotated(Vector3.UP,-TAU/24)
		var start := a*radius+Vector3.UP*2
		var end := b*radius+Vector3.UP*2
		var mid := a*radius*.52+Vector3.UP*.54
		var other := b*radius*.52+Vector3.UP*.54
		mk.poly("metal_galv",[Vector3.ZERO,mid,other],Vector3.UP)
		mk.poly("concrete_panel",[mid,start,end,other],Vector3.UP)
		mk.poly("steel_dark",[Vector3.ZERO,mid,other],Vector3.DOWN)
		mk.poly("steel_dark",[mid,start,end,other],Vector3.DOWN)
		mk.tube("steel_dark",start,end,.11)
		mk.tube("metal_galv",Vector3.DOWN*1.6,start,.1)
		if i%6==0:
			mk.tube("steel",mid,Vector3.UP*7.6,.09)
	mk.cyl("steel_dark",Vector3.UP*7.6,.62,1.3)
	mk.pop()

func _mast(p: Vector3, height: float) -> void:
	kit.box(kit.exterior,"concrete",p+Vector3.UP*.4,Vector3(3,.9,3))
	kit.solid(p+Vector3.UP*height*.5,Vector3(1.4,height,1.4),Vector3.ZERO,"metal")
	if not kit.visual:
		return
	var mk := kit.exterior
	for i in 3:
		var v := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/3)
		var w := v.rotated(Vector3.UP,TAU/3)
		mk.tube("metal_galv",p+v,p+v+Vector3.UP*height,.085)
		for j in floori(height/2):
			mk.tube("metal_galv",p+v+Vector3.UP*j*2,p+w+Vector3.UP*(j+1)*2,.05)
		mk.box("concrete_white",p+v*1.36+Vector3.UP*(height-2),Vector3(.45,3,.54))
	mk.cyl("steel_dark",p+Vector3.UP*height,.11,5)
	mk.cyl("light_red",p+Vector3.UP*(height+2.6),.16,.32)

func _cooler(p: Vector3) -> void:
	kit.box(kit.exterior,"concrete_dark",p+Vector3.UP*.7,Vector3(9,1.5,9))
	kit.box(kit.exterior,"metal_galv",p+Vector3.UP*4,Vector3(8.4,5.3,8.4))
	if not kit.visual:
		return
	var mk := kit.exterior
	mk.cyl("steel_dark",p+Vector3.UP*6.85,3.6,.55,20)
	mk.cyl("metal_galv",p+Vector3.UP*7.25,.77,.57)
	for i in 7:
		mk.push_at(p+Vector3.UP*7.25,Vector3(0,i*360.0/7,0))
		mk.box("metal_galv",Vector3.RIGHT*1.9,Vector3(2.75,.23,.84),0,Vector3(15,0,0))
		mk.pop()
		for side in [-1,1]:
			mk.box("steel_dark",p+Vector3(4.2*side,2.1+.62*i,0),Vector3(.22,.32,7.5))
	mk.box("paint_orange",p+Vector3.UP*5.9,Vector3(8.68,.29,8.68))

func _transfer() -> void:
	# Pair of jacketed mains over the plant road. Leave the carriageway open.
	for x in [-47,-29,-18]:
		for z in [-16,-11]:
			_pier(x,19.7,z,.64)
		kit.box(kit.exterior,"steel_dark",Vector3(x,19.48,-13.5),Vector3(.84,.48,6))
	if kit.visual:
		var mk := kit.exterior
		for z in [-14.7,-12.3]:
			var a := Vector3(-53.5,20.48,z)
			var b := Vector3(-13,20.48,z)
			var c := Vector3(-13,4.05,z)
			mk.tube("paint_orange",a,b,.82,-1,14)
			mk.tube("paint_orange",b+Vector3.UP*.24,c,.82,-1,14)
			mk.tube("paint_orange",c,c+Vector3.RIGHT*4,.82,-1,14)
			for j in 14:
				var p := a+Vector3.RIGHT*(j*3+.7)
				mk.cyl("steel_dark",p,.87,.16,14,Vector3.RIGHT)
	kit.solid(Vector3(-13,10.5,-13.5),Vector3(1.52,20,4),Vector3.ZERO,"metal")
	# Four opposing steel flights connect the protected road shoulder to the coolers.
	var y := 13.36
	var run := 5.55
	var x := -20.0
	var z := 7.0
	var rise := 3.34
	var way := 1
	for i in 4:
		var top := Vector3(x,y,z)
		var low := top+Vector3(0,-rise,way*run)
		kit.flight(low,top,1.96)
		y -= rise
		z += way*run
		var outer := low+Vector3(0,0,way*1.86)
		var step := 2.1 if i%2==0 else -2.1
		kit.box(kit.exterior,"steel_dark",low+Vector3(step*.5,-.11,way*.93),Vector3(4.14,.22,1.86))
		kit.guard(outer-Vector3.RIGHT*signf(step),outer+Vector3.RIGHT*3.1*signf(step))
		x += step
		way = -way
	kit.box(kit.exterior,"steel_dark",Vector3(-25.7,13.22,6),Vector3(13.7,.28,2))
	for side in [5.04,6.96]:
		kit.guard(Vector3(-31,13.36,side),Vector3(-21.2,13.36,side))
	for z0 in [5.3,14]:
		_pier(-18.1,13.06 if z0<6 else 9.74,z0,.48)
		_pier(-20.8,13.06 if z0<6 else 9.74,z0,.48)

func _substation() -> void:
	for x in [-9,8]:
		for z in [-12,0,12]:
			var p := Vector3(x,0,z)
			kit.box(kit.exterior,"concrete_dark",p+Vector3.UP*.35,Vector3(8,.78,6.5))
			kit.box(kit.exterior,"metal_galv",p+Vector3.UP*2,Vector3(6.4,3.4,4.4))
			if kit.visual:
				for i in 12:
					kit.exterior.box("steel_dark",p+Vector3(-2.7+.5*i,2,0),Vector3(.13,2.4,5.36))
				for offset in [-2,0,2]:
					kit.exterior.cyl("concrete_white",p+Vector3(offset,4.46,0),.26,1.9)
	_mast(Vector3(13,0,16),14)

func _tank_farm() -> void:
	for x in [-9,0,9]:
		for z in [-5,5]:
			var p := Vector3(x,0,z)
			kit.box(kit.exterior,"concrete",p+Vector3.UP*.36,Vector3(7.5,.84,8.1))
			kit.solid(p+Vector3.UP*3.7,Vector3(5.6,7.2,5.6),Vector3.ZERO,"metal")
			if kit.visual:
				kit.exterior.cyl("metal_galv",p+Vector3.UP*4,3.32,6.6,18)
				kit.exterior.cyl("paint_orange",p+Vector3.UP*5.2,3.36,.62,18)
				kit.exterior.cyl("steel_dark",p+Vector3.UP*7.3,3.44,.38,18)

func _water() -> void:
	for x in [-9,0,9]:
		kit.box(kit.exterior,"concrete_dark",Vector3(x,3.32,25),Vector3(7,6.75,4.6))
		if kit.visual:
			kit.exterior.tube("steel_dark",Vector3(x,3,0),Vector3(x,3,25),2)
			for j in 6:
				kit.exterior.cyl("metal_galv",Vector3(x,3,2+4*j),2.085,.22,16,Vector3.BACK)
		kit.solid(Vector3(x,3,12.5),Vector3(3.7,3.7,25),Vector3.ZERO,"metal")

func _cable(active: bool) -> void:
	# South over the ravine. Only the four in-bounds foundations are solid.
	var mk := kit.exterior
	var route := [Vector3(0,115,329),Vector3(0,115,344),Vector3(0,113,399),
		Vector3(0,106,465),Vector3(0,110,548),Vector3(0,120,702)]
	for i in range(1,route.size()-1):
		var top: Vector3 = route[i]
		var y := float(terrain.height_at(-12,top.z))
		_pier(0,y+.77,top.z,3.24)
		kit.solid(Vector3(0,(top.y+y)*.5,top.z),Vector3(1.91,top.y-y,1.89),Vector3.ZERO,"metal")
		if not kit.visual:
			continue
		mk.box("steel_dark",top-Vector3.UP*.47,Vector3(9,.56,1.12))
		mk.box("paint_orange",top-Vector3.UP*.13,Vector3(9,.18,1.16))
		mk.cyl("light_red",top+Vector3.UP*.26,.176,.51)
		for s in [-1,1]:
			var q := Vector3(s*.94,y+.73,top.z)
			var r := top+Vector3(s*.61,-.66,0)
			mk.tube("metal_grey",q,r,.47,.27,10)
			mk.tube("steel_dark",r-Vector3.UP*2.2,top+Vector3(s*3.5,-.63,0),.17)
			for j in 6:
				mk.cyl("metal_galv",top+Vector3(s*3,-.114,(j-2.5)*.58),.256,.27,10,Vector3.RIGHT)
			for j in 7:
				var a := q.lerp(r,j/7.0)
				var b := q.lerp(r,(j+1)/7.0)
				b.x = -b.x
				mk.tube("steel_dark",a,b,.085)
	if not kit.visual:
		return
	mk.box("steel_dark",Vector3(0,111.65,329),Vector3(8.82,7.14,5.27))
	mk.box("paint_orange",Vector3(0,113.69,329),Vector3(8.94,.63,5.4))
	mk.box("concrete_white",Vector3(0,115.33,329),Vector3(9.1,.26,5.63))
	for s in [-1,1]:
		var offset := Vector3(3*s,.15,0)
		for i in range(1,route.size()):
			var a: Vector3 = route[i-1]+offset
			var b: Vector3 = route[i]+offset
			var sag := (b.z-a.z)*.039
			var last := a
			for j in 10:
				var t := (j+1)/10.0
				var end := a.lerp(b,t)-Vector3.UP*4.0*t*(1-t)*sag
				mk.tube("steel_dark",last,end,.057,.057,6)
				last = end
			if (i==2 and s>0) or (i==3 and s<0):
				_gondola(a.lerp(b,.3)-Vector3.UP*sag*.84,active)
	if active:
		var motor := Sfx.make_loop_3d("generator_loop",-14,28)
		motor.position = Vector3(0,108.7,329)
		kit.host.add_child(motor)

func _gondola(rope: Vector3, active: bool) -> void:
	var mk := kit.exterior
	var p := rope-Vector3.UP*4.51
	mk.cyl("metal_grey",rope,.18,1.2,10,Vector3.BACK)
	for s in [-1,1]:
		mk.tube("steel_dark",rope,p+Vector3(0,1.39,s*1.11),.105)
		mk.box("steel_dark",p+Vector3(0,s*1.26,0),Vector3(3.21,.24,4.06))
		for t in [-1,1]:
			mk.box("metal_grey",p+Vector3(1.49*s,.22,1.92*t),Vector3(.17,1.93,.19))
	mk.box("glass_blue",p+Vector3(0,.48,0),Vector3(3.02,1.48,3.89))
	mk.box("paint_orange",p-Vector3.UP*.712,Vector3(3.15,.92,4.0),.16)
	mk.box("concrete_white",p+Vector3.UP*1.46,Vector3(3.24,.16,4.11),.06)
	for z in [-.91,0,.91]:
		mk.box("steel_dark",p+Vector3(0,.51,z),Vector3(3.13,1.36,.088))
	if active:
		mk.box("light_warm",p+Vector3(0,1,0),Vector3(3.08,.076,3.89))
	mk.cyl("light_red",p-Vector3.UP*1.44,.09,.14)
