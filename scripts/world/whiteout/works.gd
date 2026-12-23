extends Node3D
## Plant yards and connections on the graded survey.
const Structure := preload("res://scripts/world/whiteout/structure.gd")
const Shop := preload("res://scripts/world/whiteout/fabrication.gd")
const PlantDetail := preload("res://scripts/world/whiteout/plant_detail.gd")
var terrain
var kit: Structure

func build(zone: Zone) -> void:
	terrain = zone.terrain
	_begin("LaboratoryLink",Vector3(-70,155.12,-237))
	_link()
	_yard("B02")
	for x: float in [-22,0,22]:
		_dish(Vector3(x,0,4 if x == 0 else -4), x*.021)
	_mast(Vector3(-29,0,16),24)
	_mast(Vector3(13,0,-18),17)
	_yard("D02")
	for x in [-5,7]:
		for z in [-14,-3,10]:
			_cooler(Vector3(x,0,z))
	_transfer()
	_yard("H03")
	_substation()
	_yard("H04")
	_tank_farm()
	_begin("Headworks",Vector3(418,5,-220.5))
	_water()
	_begin("SouthLine",Vector3(-12,0,0))
	_cable(bool(zone.conditions.cable))
	for label in terrain.plan.stairs:
		_hillside_stair(label,terrain.plan.stairs[label])
	kit.finish()
	kit = null
	if DisplayServer.get_name()!="headless":
		preload("res://scripts/world/whiteout/windrows.gd").new().build(self,zone)
		_verges()
		_trail_wands()
	for code: String in ["B02","D02","H03","H04"]:
		var site: Dictionary = zone.terrain.plan.sites[code]
		zone.poi(code+"  "+site.name,Vector2(site.x,site.z))

func _yard(code: String) -> void:
	var site: Dictionary = terrain.plan.sites[code]
	_begin(code,Vector3(site.x,site.y,site.z))

func _hillside_stair(label: String, profile: Array) -> void:
	# The civil schedule runs uphill. Work in local +Z so the treads, the
	# smooth collision ramps and their railings share one transform.
	const WIDTH := 2.8
	var foot := Vector3(profile[0][0],profile[0][2],profile[0][1])
	var top: Array = profile.back()
	_begin("Steps_"+label,foot)
	kit.host.rotation.y = atan2(top[0]-foot.x,top[1]-foot.z)
	var a := Vector3.ZERO
	for i in range(1,profile.size()):
		var p: Array = profile[i]
		var b := Vector3(0,p[2]-foot.y,Vector2(p[0]-foot.x,p[1]-foot.z).length())
		if is_equal_approx(a.y,b.y):
			kit.box(kit.interior,"metal_galv",(a+b)*.5-Vector3.UP*.15,Vector3(WIDTH,.30,b.z-a.z))
			for side: int in [-1,1]:
				var edge := Vector3.RIGHT*side*(WIDTH*.5-.055)
				kit.guard(a+edge,b+edge)
		else:
			kit.flight(a,b,WIDTH,true)
		a = b

func _wand(batch: MeshKit, p: Vector3, up: Vector3, road: bool, light: bool) -> void:
	var base := .53 if road else .35
	var top := 1.76 if road else 1.37
	var axis := up.normalized()
	batch.tube("pbr_rubber",p-up*.16,p+up*base,.054,.037,10)
	for i in 3:
		batch.cyl("pbr_rubber",p+up*(base-.036*i),.046,.023,10,axis)
	batch.tube("metal_galv",p+up*base,p+up*(base+.077),.039,.031,10)
	batch.tube("paint_orange",p+up*(base+.067),p+up*top,.029,.023,10)
	for h in ([top-.21,top-.64] if road else [top-.21]):
		batch.cyl("metal_white",p+up*h,.031,.152,10,axis)
		for side: int in [-1,1]:
			batch.cyl("steel_dark",p+up*(h+.082*side),.0315,.012,10,axis)
	batch.cyl("pbr_rubber",p+up*top,.03,.038,10,axis)
	if light:
		batch.cyl("metal_galv",p+up*(top+.026),.056,.025,10,axis)
		batch.tube("light_amber",p+up*(top+.038),p+up*(top+.11),.054,.05,12)
		batch.cyl("metal_white",p+up*(top+.11),.051,.011,10,axis)

func _trail_wands() -> void:
	# Single short poles on the exposed side distinguish the contour trails
	# from the paired traffic wands. Keep them clear of the road crossings.
	for label in ["East traverse","Switchback cut","Research link"]:
		var route: Array = terrain.plan.walks[label]
		var markers := MeshKit.new()
		var distance := 10.0
		for i in range(1,route.size()):
			var a := Vector2(route[i-1][0],route[i-1][1])
			var b := Vector2(route[i][0],route[i][1])
			var across := a.direction_to(b).orthogonal()*2.1
			var length := a.distance_to(b)
			while distance<length:
				var center := a.lerp(b,distance/length)
				distance += 18
				var p: Vector3 = terrain.ground(center+across)
				var other: Vector3 = terrain.ground(center-across)
				if other.y<p.y:
					p = other
				if center.distance_to(Vector2(route.back()[0],route.back()[1]))<9.0:
					continue
				_wand(markers,p,Vector3.UP,false,false)
			distance -= length
			if (i%3==0 or i==route.size()-1) and not markers.is_empty():
				var section := markers.build_instance()
				section.visibility_range_end = 125.0
				section.visibility_range_end_margin = 8
				add_child(section)
				markers = MeshKit.new()

func _verges() -> void:
	# Flexible fibreglass snow wands pick out the working road in poor light.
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
					_wand(near,p,up,true,index%4==0 and side==1)
			distance-=length
			if (j%3==0 or j==route.size()-1) and not near.is_empty():
				var edge := near.build_instance()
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
	if kit.visual:
		kit.exterior.box("concrete_white",center+Vector3.UP*3.46,Vector3(4.26,.21,span+.12),0,rot)
		for s: int in [-1,1]:
			for i in 15:
				var a := Vector3(s*1.924,h*i/15.,length*i/15.)
				var b := a+Vector3(0,h/15.,length/15.)
				kit.exterior.tube("steel_dark",a+Vector3.UP*(3 if i%2 else .22),b+Vector3.UP*(.22 if i%2 else 3),.098,-1,8)
				kit.intermediate.box("metal_galv",a+Vector3.UP*1.6,Vector3(.089,3.53,.162))
				if i%4==0:
					kit.exterior.box("metal_blue",a+Vector3.UP*1.6,Vector3(.39,3.94,.36))
					kit.exterior.box("paint_orange",a+Vector3.UP*2.92,Vector3(.43,.32,.38))
			kit.intermediate.tube("metal_galv",Vector3(s*1.55,1.11,0),Vector3(s*1.55,3.11,length),.044)
			kit.exterior.tube("steel_dark",Vector3(s*1.13,-.53,0),Vector3(s*1.13,1.47,length),.261,-1,12)
		for j in 4:
			var light := OmniLight3D.new()
			light.position = Vector3(0,2.61+h*(j+.5)/4,length*(j+.5)/4)
			light.omni_range = 5.28
			light.light_color = Color(.88,.77,.59)
			light.light_energy = 3.81
			light.distance_fade_enabled = true
			light.distance_fade_begin = 45
			kit.host.add_child(light)
			kit.interior.box("light_warm",light.position+Vector3.UP*.36,Vector3(2.21,.077,.28))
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
	PlantDetail.mast(kit,p)
	var mk := kit.exterior
	mk.cyl("metal_galv",p+Vector3.UP*4.4,1.74,6.2,16)
	mk.cyl("paint_orange",p+Vector3.UP*6.4,1.86,.54,16)
	mk.cyl("steel_dark",p+Vector3.UP*7.5,2.1,1.1,16)
	for s in [-1,1]:
		var pivot := p+Vector3(1.97*s,8.67,0)
		mk.tube("metal_grey",p+Vector3(.95*s,6,0),pivot,.43)
		mk.cyl("steel_dark",pivot,.78,.72,20,Vector3.RIGHT)
		mk.cyl("paint_orange",pivot,.51,.86,16,Vector3.RIGHT)
		mk.cyl("metal_galv",pivot,.33,.93,12,Vector3.RIGHT)
	for j in 16:
		var v := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/16)
		mk.tube("steel_dark",p+v*1.8+Vector3.UP*1.31,p+v*1.8+Vector3.UP*5.98,.061)
		var station := p+v*2.78+Vector3.UP*7
		var next := p+v.rotated(Vector3.UP,TAU/16)*2.78+Vector3.UP*7
		kit.intermediate.tube("metal_galv",station,station+Vector3.UP*1.04,.036)
		for lift in [.5,1.03]:
			kit.intermediate.tube("paint_orange",station+Vector3.UP*lift,next+Vector3.UP*lift,.032)
		mk.tube("steel_dark",p+v*1.69+Vector3.UP*5.26,station,.082)
	for side in [-1,1]:
		kit.intermediate.box("metal_grey",p+Vector3(side*.38,4.14,1.92),Vector3(.068,5.76,.081))
	for j in 18:
		kit.intermediate.box("metal_galv",p+Vector3(0,1.55+j*.308,1.93),Vector3(.76,.037,.062))
	for h in [1.52,2.03,5.83,6.11]:
		mk.cyl("metal_grey",p+Vector3.UP*h,1.861,.131,24)
	mk.cyl("metal_grey",p+Vector3.UP*6.97,2.87,.19,24)
	mk.push_at(p+Vector3.UP*9.5,Vector3(0,rad_to_deg(yaw),0))
	kit.intermediate.push(mk.xform)
	preload("res://scripts/world/whiteout/campus.gd").reflector(mk,kit.intermediate,Vector3.ZERO,8.7,45)
	kit.intermediate.pop()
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
	kit.marker(p+Vector3.UP*(height+2.76),Color(1,.059,.021,1))

func _cooler(p: Vector3) -> void:
	kit.box(kit.exterior,"concrete_dark",p+Vector3.UP*.7,Vector3(9,1.5,9))
	kit.box(kit.exterior,"metal_galv",p+Vector3.UP*4,Vector3(8.4,5.3,8.4))
	if not kit.visual:
		return
	PlantDetail.cooler(kit,p)
	var mk := kit.exterior
	mk.cyl("steel_dark",p+Vector3.UP*6.85,3.6,.55,20)
	for j in 32:
		var u := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/32)
		var v := u.rotated(Vector3.UP,TAU/32)
		for y in [7.66,8.27]:
			kit.intermediate.tube("metal_galv",p+u*3.79+Vector3.UP*y,p+v*3.79+Vector3.UP*y,.042,-1,6)
		if j%2==0:
			mk.tube("steel_dark",p+u*3.79+Vector3.UP*6.49,p+u*3.79+Vector3.UP*8.31,.066)
		kit.intermediate.tube("metal_galv",p+u*3.61+Vector3.UP*7.68,p+Vector3.UP*7.68,.029,-1,5)
	for j in 4:
		mk.push_at(p,Vector3(0,j*90,0))
		mk.box("steel_dark",Vector3(0,3.64,4.23),Vector3(7.49,4.02,.11))
		for slat in 14:
			mk.box("metal_grey",Vector3(0,1.84+.27*slat,4.38),Vector3(7.28,.12,.35),0,Vector3(27,0,0))
		for x in [-3.84,0,3.84]:
			mk.box("metal_galv",Vector3(x,4.12,4.47),Vector3(.17,5.36,.24))
		mk.pop()
	mk.cyl("metal_galv",p+Vector3.UP*7.25,.77,.57)
	for i in 7:
		mk.push_at(p+Vector3.UP*7.25,Vector3(0,i*360.0/7,0))
		mk.box("metal_galv",Vector3.RIGHT*1.9,Vector3(2.75,.23,.84),0,Vector3(15,0,0))
		mk.pop()
	mk.box("paint_orange",p+Vector3.UP*5.9,Vector3(8.68,.29,8.68))
	for s in [-1,1]:
		var pt := p+Vector3(s*3.82,6.23,4.45)
		kit.intermediate.box("light_amber",pt,Vector3(.242,.161,.34))
		kit.marker(pt+Vector3.BACK*.17)

func _transfer() -> void:
	# Keep the crossing at the exchange hall nozzles when grading the yard.
	var main_y := 92.48-kit.host.position.y
	if kit.visual:
		for x: float in [-11.1,1.3]:
			for j in 2:
				var y := 4.07+j*1.38
				var skin := "paint_orange" if j==0 else "metal_grey"
				var start := Vector3(x,y,-14.7+j*2.4)
				kit.exterior.tube(skin,start,Vector3(x,y,11.31),.48,-1,18)
				for z in [-14,-3,10]:
					var p := Vector3(x,y,z+.7*j)
					kit.exterior.tube(skin,p,p+Vector3.RIGHT*2.42,.41,-1,16)
					Shop.flange(kit.intermediate,kit.detail,p+Vector3.RIGHT*.81,Vector3.RIGHT,.411)
					Shop.flange(kit.intermediate,kit.detail,p+Vector3.BACK*.8,Vector3.BACK,.48)
				# Route across the service gaps between cells, then turn
				# into each bank. No transverse pipe through a fan cabinet.
				var join_z := -9.04+j*1.12
				var at := Vector3(x,y,join_z)
				if x>0:
					kit.exterior.tube(skin,Vector3(-11.1,y,join_z),at,.414,-1,16)
					for offset in [-9,-5,-1]:
						Shop.flange(kit.intermediate,kit.detail,Vector3(offset,y,join_z),Vector3.RIGHT,.414)
				else:
					kit.exterior.tube(skin,Vector3(-13,y,start.z),start,.48,-1,16)
		for z in [-14.7,-12.3]:
			for i in 13:
				var at := Vector3(-51+i*3,main_y,z)
				kit.intermediate.cyl("metal_galv",at,.848,.105,18,Vector3.RIGHT)
		for x in [-47,-29,-18]:
			for z in [-16,-11]:
				var end := Vector3(x,main_y-1.24,z+(-1.83 if z==-11 else 1.83))
				kit.exterior.tube("steel_dark",Vector3(x,main_y-3.4,z),end,.17)
				kit.exterior.box("steel_dark",Vector3(x,main_y-1.33,z),Vector3(.91,.49,.87))
				kit.exterior.box("paint_orange",Vector3(x,main_y-1.81,z),Vector3(.73,.43,.74))
	# Pair of jacketed mains over the plant road. Leave the carriageway open.
	for x in [-47,-29,-18]:
		for z in [-16,-11]:
			_pier(x,main_y-.78,z,.64)
		kit.box(kit.exterior,"steel_dark",Vector3(x,main_y-1.0,-13.5),Vector3(.84,.48,6))
	if kit.visual:
		var mk := kit.exterior
		for z in [-14.7,-12.3]:
			var a := Vector3(-53.5,main_y,z)
			var b := Vector3(-13,main_y,z)
			var c := Vector3(-13,4.07 if z < -14 else 5.45,z)
			Shop.line(mk,"paint_orange",[a,b,c,c+Vector3.RIGHT*1.91],.82,18)
			Shop.flange(kit.intermediate,kit.detail,c.lerp(b,.5),Vector3.UP,.82)
			for j in 14:
				var p := a+Vector3.RIGHT*(j*3+.7)
				mk.cyl("steel_dark",p,.87,.16,14,Vector3.RIGHT)
	kit.solid(Vector3(-13,main_y*.5,-13.5),Vector3(1.52,main_y,4),Vector3.ZERO,"metal")

func _substation() -> void:
	for x in [-9,8]:
		for z in [-12,0,12]:
			var p := Vector3(x,0,z)
			kit.box(kit.exterior,"concrete_dark",p+Vector3.UP*.35,Vector3(8,.78,6.5))
			kit.box(kit.exterior,"metal_galv",p+Vector3.UP*2,Vector3(6.4,3.4,4.4))
			if kit.visual:
				_transformer(p)
	_mast(Vector3(13,0,16),14)
	if kit.visual:
		for z in [-12,12]:
			for x in [-9,8]:
				for side in [-1,1]:
					var a := Vector3(x+side*2.82,3.81,z-.99)
					var b := a+Vector3.UP*4.69
					kit.exterior.tube("steel_dark",a,b,.13)
					kit.exterior.tube("metal_grey",b-Vector3.UP*1.66,b-Vector3.RIGHT*side*1.81,.093)
				kit.exterior.box("steel_dark",Vector3(x,8.48,z-.99),Vector3(6.6,.29,.42))
				kit.exterior.box("concrete_white",Vector3(x,8.69,z-.99),Vector3(6.64,.16,.46))
				var light := Vector3(x,8.34,z-.72)
				kit.exterior.box("light_amber",light,Vector3(.51,.168,.18))
				kit.marker(light+Vector3.BACK*.09)
			kit.exterior.box("metal_grey",Vector3(-.5,8.48,z-.99),Vector3(11.44,.24,.33))
			for i in 8:
				var a := Vector3(-6.25+i*1.4375,8.48,z-.99)
				kit.exterior.tube("steel_dark",a-Vector3.UP*(i%2),a+Vector3(1.4375,-((i+1)%2),0),.098)
			kit.exterior.box("steel_dark",Vector3(-.5,7.48,z-.99),Vector3(11.44,.197,.19))

func _tank_farm() -> void:
	for x in [-9,0,9]:
		for z in [-5,5]:
			var p := Vector3(x,0,z)
			kit.box(kit.exterior,"concrete",p+Vector3.UP*.36,Vector3(7.5,.84,8.1))
			kit.solid(p+Vector3.UP*3.7,Vector3(5.6,7.2,5.6),Vector3.ZERO,"metal")
			if kit.visual:
				_receiver(p)
		if kit.visual:
			for dx in [-.51,.51]:
				var a := Vector3(x+dx,8.22,-4.8)
				var b := Vector3(x+dx,8.22,4.8)
				Shop.line(kit.exterior,"metal_grey",[a-Vector3.UP,a,b,b-Vector3.UP],.204)
				for z in [-1.41,1.41]:
					Shop.flange(kit.intermediate,kit.detail,Vector3(x+dx,8.22,z),Vector3.BACK,.204,8)
	if kit.visual:
		kit.exterior.box("steel_dark",Vector3(0,7.55,5),Vector3(23.67,.29,1.52))
		for s in [-1,1]:
			for x in range(-11,12):
				kit.intermediate.box("metal_galv",Vector3(x,8.14,5+.74*s),Vector3(.055,1.16,.055))
			for y in [8.11,8.68]:
				kit.exterior.box("paint_orange",Vector3(0,y,5+.74*s),Vector3(23.31,.059,.059))

func _water() -> void:
	for x in [-9,0,9]:
		kit.box(kit.exterior,"concrete_dark",Vector3(x,3.32,25),Vector3(7,6.75,4.6))
		if kit.visual:
			kit.exterior.tube("steel_dark",Vector3(x,3,0),Vector3(x,3,25),2)
			kit.exterior.box("steel_dark",Vector3(x,5.66,12.29),Vector3(1.44,.32,25.01))
			kit.exterior.box("concrete_white",Vector3(x,5.87,12.29),Vector3(1.46,.116,25.01))
			for s in [-1,1]:
				var a := Vector3(x+.658*s,5.89,0)
				for top in [.46,1.02]:
					kit.intermediate.tube("paint_orange",a+Vector3.UP*top,a+Vector3(0,top,25),.041)
				for i in 14:
					kit.intermediate.box("metal_galv",a+Vector3(0,.52,i*1.91),Vector3(.054,1.09,.052))
			for i in 4:
				var p := Vector3(x,3,2.63+i*5.91)
				Shop.flange(kit.intermediate,kit.detail,p,Vector3.BACK,1.957,24)
				kit.exterior.box("concrete_dark",p-Vector3.UP*1.94,Vector3(4.56,2.28,1.13))
				kit.exterior.box("metal_grey",p+Vector3.UP*2.28,Vector3(.91,.54,.61))
			kit.exterior.box("metal_blue",Vector3(x,8.86,25),Vector3(6.36,4.29,4.52))
			kit.exterior.box("concrete_white",Vector3(x,11.11,25),Vector3(6.78,.27,4.84))
			kit.exterior.box("steel_dark",Vector3(x,9.13,27.31),Vector3(5.99,2.97,.104))
			for i in 11:
				kit.intermediate.box("metal_galv",Vector3(x,7.79+.26*i,27.41),Vector3(5.67,.12,.29),0,Vector3(31,0,0))
			kit.exterior.box("paint_orange",Vector3(x,7.07,27.29),Vector3(6.37,.61,.1))
			for s in [-1,1]:
				var pt := Vector3(x+s*2.47,10.72,27.44)
				kit.intermediate.box("light_warm",pt,Vector3(.326,.167,.27))
				kit.marker(pt+Vector3.BACK*.17)
			kit.label_at("INTAKE     /     0%d" % (2+int(x/9)),Vector3(x,7.06,27.36),0,.47,114)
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
		kit.marker(top+Vector3.UP*.516,Color(1,.079,.019,1))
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

func _transformer(p: Vector3) -> void:
	PlantDetail.bank(kit,p)
	var body := kit.exterior
	var trim := kit.intermediate
	body.box("steel_dark",p+Vector3.UP*3.69,Vector3(6.72,.23,4.78))
	body.box("concrete_white",p+Vector3.UP*3.838,Vector3(6.64,.11,4.67))
	for s in [-1,1]:
		for i in 21:
			trim.box("metal_blue",p+Vector3(-2.8+.28*i,2.18,2.31*s),Vector3(.117,2.17,.93))
		for height in [1.23,3.11]:
			body.cyl("metal_grey",p+Vector3(0,height,s*2.68),.128,5.88,10,Vector3.RIGHT)
		var side := p+Vector3(s*3.33,2.34,0)
		body.box("metal_blue",side,Vector3(.47,1.83,2.44),.046)
		trim.box("paint_orange",side+Vector3(s*.24,.52,0),Vector3(.031,.24,2.31))
		for j in 3:
			trim.cyl("metal_grey",side+Vector3(s*.26,.11,(j-1)*.53),.188,.087,12,Vector3.RIGHT)
			trim.cyl("concrete_white",side+Vector3(s*.315,.11,(j-1)*.53),.151,.025,12,Vector3.RIGHT)
		body.box("steel_dark",p+Vector3(s*2,4.11,-1.42),Vector3(.31,.72,1.02))
	var head := p+Vector3(0,4.86,-1.42)
	body.cyl("metal_grey",head,.69,4.92,20,Vector3.RIGHT)
	for x in [-2.48,-1.93,1.93,2.48]:
		body.cyl("steel_dark",head+Vector3.RIGHT*x,.728,.11,16,Vector3.RIGHT)
	for j in 3:
		var q := p+Vector3((j-1)*1.97,3.73,.84)
		body.cyl("rubber",q+Vector3.UP*1.19,.213,2.47,12)
		for i in 9:
			trim.cyl("concrete_white",q+Vector3.UP*(.41+.222*i),.426-i*.011,.092,12)
		body.cyl("metal_galv",q+Vector3.UP*2.58,.201,.47,14)
		if p.z<12:
			var a := q+Vector3.UP*2.76
			for i in 8:
				var b := q+Vector3(0,2.76-.49*sin((i+1)*PI/8),1.5*(i+1))
				body.tube("rubber",a,b,.049,-1,6,false)
				a = b

func _receiver(p: Vector3) -> void:
	PlantDetail.receiver(kit,p)
	var body := kit.exterior
	var trim := kit.intermediate
	body.cyl("metal_galv",p+Vector3.UP*4,3.32,6.6,32)
	body.cyl("paint_orange",p+Vector3.UP*5.2,3.36,.62,32)
	body.cyl("steel_dark",p+Vector3.UP*7.3,3.44,.38,32)
	body.cyl("concrete_white",p+Vector3.UP*7.54,3.38,.13,32)
	for y in [1.06,3.74,6.79]:
		trim.cyl("metal_grey",p+Vector3.UP*y,3.369,.124,32)
	for i in 20:
		var radial := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/20)
		var upright := p+radial*3.26+Vector3.UP*7.29
		trim.tube("steel_dark",upright,upright+Vector3.UP*1.28,.047)
		for y in [.73,1.26]:
			trim.tube("metal_grey",upright+Vector3.UP*y,p+radial.rotated(Vector3.UP,TAU/20)*3.26+Vector3.UP*(7.29+y),.039)
	trim.cyl("metal_grey",p+Vector3(1.63,7.87,-1.03),.48,.59,14)
	trim.cyl("steel_dark",p+Vector3(1.63,8.21,-1.03),.59,.14,14)
	var face := signf(p.z)
	var lamp := p+Vector3(-1.41,8.72,face*2.99)
	trim.box("steel_dark",lamp-Vector3.UP*.637,Vector3(.119,1.37,.099))
	trim.box("light_amber",lamp,Vector3(.42,.142,.249))
	kit.marker(lamp+Vector3.BACK*.13*face)
	for height in [1.08,3.68,5.79]:
		var a := p+Vector3(-1.41,height,face*3.26)
		var b := a+Vector3.RIGHT*.49
		trim.box("metal_grey",a,Vector3(.23,.112,.52))
		trim.box("metal_grey",b,Vector3(.23,.112,.63))
	for off in [-1.41,-.92]:
		var a := p+Vector3(off,.79,face*3.49)
		body.tube("metal_blue",a,a+Vector3.UP*6.31,.099)
	for s in [-1,1]:
		trim.box("metal_grey",p+Vector3(.329*s,4.59,3.51*face),Vector3(.071,7.61,.081))
	for j in 24:
		trim.box("metal_galv",p+Vector3(0,1.04+.297*j,3.51*face),Vector3(.61,.043,.057))
	for y in [1.14,3.41,6.69]:
		trim.box("steel_dark",p+Vector3(0,y,3.32*face),Vector3(.79,.091,.464))
	var tag := Vector3(1.73,2.62,2.91*face)
	body.box("metal_blue",p+tag,Vector3(1.76,1.11,.31),.033,Vector3(0,32*face,0))
	var serial := 2+roundi(p.x/9)+(3 if face<0 else 0)
	kit.label_at("T   /   0%d"%serial,p+tag+Vector3(.093,0,.156*face),deg_to_rad(32 if face>0 else 148),.29,63)
