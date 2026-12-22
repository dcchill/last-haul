extends RefCounted
## The road feeds the ford, the bridge and the closed Creek Cabin. On the other
## side of the valley a much shorter hunters' trace climbs to an exposed shoulder.
## Keep routes in survey coordinates and cut no new roads into the vehicle graph.
const BRIDGE := preload("res://scripts/world/terrain/cove_footbridge.gd")
const STONE := preload("res://scripts/world/terrain/cove_outcrop.gd")
const PATHS := [
	[Vector2(-2752,1160),Vector2(-2753,1145),Vector2(-2741,1120),Vector2(-2737,1103),
		Vector2(-2730,1096),Vector2(-2720,1096)],
	[Vector2(-2702,1096),Vector2(-2696,1096),Vector2(-2687,1085),Vector2(-2685,1074),
		Vector2(-2692,1048),Vector2(-2689,1020),Vector2(-2699,985),Vector2(-2705,967),
		Vector2(-2702,943),Vector2(-2688,908),Vector2(-2691,885),Vector2(-2684,858),Vector2(-2684,849)],
	[Vector2(-2684,831),Vector2(-2684,820),Vector2(-2690,798),Vector2(-2692,772),
		Vector2(-2684,734),Vector2(-2686,716),Vector2(-2696,694),Vector2(-2696,676)],
	[Vector2(1767,-2742),Vector2(1764,-2735),Vector2(1748,-2732),Vector2(1730,-2722),
		Vector2(1714,-2712),Vector2(1692,-2698),Vector2(1676,-2683),Vector2(1668,-2660),
		Vector2(1653,-2650),Vector2(1647,-2624),Vector2(1634,-2611)]]
const CROSSING := Vector2(-2711,1096)
const FORD := Vector2(-2684,840)
const LOOKOUT := Vector2(1634,-2609)
const STEPS := Vector2(2347,2219)

func build(zone: ZoneWoodlands) -> void:
	var ground := zone.terrain
	var root := Node3D.new()
	root.name = "Backcountry"
	zone.add_child(root)
	for path in PATHS:
		for i in range(1,path.size()):
			ground.wear_lane(path[i-1],path[i],0.74)
			# An interval narrower than the 2 m lane samples needs contiguous
			# clear ground for the walking line between them.
			var a: Vector2 = path[i-1]
			var count := ceili(a.distance_to(path[i]))
			for j in count:
				var p := a.lerp(path[i],float(j)/count)
				ground.reserve_plot(Rect2(p,Vector2.ZERO).grow(1.02))
		zone.map_data.shapes.append({"points":PackedVector2Array(path),"color":Color("a59474"),
			"width":1.48,"road":true,"filled":false})
	var bridge := BRIDGE.new()
	root.add_child(bridge)
	bridge.place(ground,"Creek Footbridge",CROSSING,Vector2(9,1.05),0,{})
	bridge.build_site()
	zone.map_data.roads.append(Rect2(-2720,1095,18,2))
	ground.reserve_plot(Rect2(-2685.5,829,3,22))
	var apron := _stones(root,ground,"Meadow Ford",FORD)
	var gorge := _stones(root,ground,"Headwater Steps",STEPS)
	var summit := _stones(root,ground,"Ridge Lookout",LOOKOUT)
	_banks(ground,apron,bridge)
	_headwaters(ground,gorge)
	_ridge(ground,summit)

func _stones(root: Node3D,ground: DemTerrain,title: String,center: Vector2) -> STONE:
	var group := STONE.new()
	root.add_child(group)
	group.start(ground,title,center)
	return group

func _banks(ground: DemTerrain,ford: STONE,bridge: BRIDGE) -> void:
	var shore := _stones(bridge.get_parent(),ground,"Bridge Revetments",CROSSING)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20357
	for side: int in [-1,1]:
		for j in 48:
			# Larger armour keys the downstream corners. Leave both paths open.
			var z := rng.randf_range(1.34,5.1) * (1 if j % 2 else -1)
			var p := Vector2(side*rng.randf_range(4.8,8.8)+z*0.16,z)
			var r := rng.randf_range(0.14,0.66) * (1.16 if absf(z)<2.4 else 0.71)
			shore.boulder(p,Vector3(r,r*0.66,r*0.87))
		for j in 67:
			var x := rng.randf_range(1.6,8.9) * side
			var z := rng.randf_range(-5.7,6.7)+x*0.18
			var r := rng.randf_range(0.08,0.48)
			ford.boulder(Vector2(x,z),Vector3(r,r*0.59,r*0.7))
			if absf(z)>3:
				ground.add_regrowth(FORD+Vector2(x,z),1 if j%4 else 5,rng.randf_range(0.51,0.95),j*2.14)
	shore.flush()
	ford.flush()
	# Keep one local emitter. Let the deck drain after the shower.
	var drip := Sfx.make_loop_3d("drip_loop",-20.0,13.0)
	drip.position = Vector3(0,-0.38,0)
	drip.autoplay = ground.rain > .02
	bridge.add_child(drip)
	ground.rain_changed.connect(func(rate: float):
		if rate > .02 and not drip.playing:
			drip.play()
		elif rate <= .02 and drip.playing:
			drip.stop()
		drip.volume_db = Sfx.gain_db("drip_loop")-20.+linear_to_db(clampf(rate*2.,.01,1.)))

func _headwaters(ground: DemTerrain,gorge: STONE) -> void:
	# Inclined headwater reach. Keep a walkable bank to the west.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8274
	for j in 24:
		var z := -19.5+j*1.79
		var x := z*0.44
		for side: int in [-1,1]:
			var width := rng.randf_range(1.8,2.7)
			var r := rng.randf_range(0.36,1.58)
			var p := Vector2(x+side*(width+0.38*r),z)
			if side<0 or absf(z)>4.6:
				gorge.boulder(p,Vector3(r,r*(0.58 if side<0 else 0.86),r*1.1))
			for k in 3:
				var d := rng.randf_range(0.19,0.81)
				var q := Vector2(x+side*rng.randf_range(0.75,2.3),z+rng.randf_range(-1.4,1.4))
				gorge.boulder(q,Vector3(d,d*0.6,d*0.8))
			for k in 5:
				var q := STEPS+p+Vector2(rng.randf_range(0.6,2.4)*side,rng.randf_range(-1.7,1.7))
				ground.add_regrowth(q,1 if k%3 else 5,rng.randf_range(0.52,1.16),rng.randf()*TAU)
			# The east-bank bench is the only shelf before the bank steepens.
			# Leave a gap between bedrock exposures at that shoulder.
			if side>0 and (z < -6.0 or z > 5.6) and j%4!=0:
				var dip := absf(sin(j*1.54))
				gorge.boulder(p+Vector2(3.1,0.1),Vector3(1.56+dip,0.84+1.21*dip,2.8))
		ground.reserve_plot(Rect2(STEPS+Vector2(x-2.1,z-1.2),Vector2(4.4,2.4)))
	gorge.flush()
	# A localized rush of water, pitched down from the project's CC0 rain
	# recording. The existing ambience bus still owns forest and bird beds.
	var rush := Sfx.make_loop_3d("rain_loop",-10.5+ground.rain*3,46)
	rush.pitch_scale = 0.76
	rush.unit_size = 7
	rush.position = Vector3(0,0.33,0)
	gorge.add_child(rush)
	ground.rain_changed.connect(func(rate: float):
		rush.volume_db = Sfx.gain_db("rain_loop")-10.5+rate*3.)

func _ridge(ground: DemTerrain,summit: STONE) -> void:
	# Exposed shoulder, open downhill to the southwest. Preserve the trees
	# on both flanks, thinning the overstory in a widening fan.
	for i in 17:
		var p := LOOKOUT+Vector2(-1.62*i,4.5*i)
		var width := 6.8+1.37*i
		ground.reserve_plot(Rect2(p-Vector2(width,5),Vector2(2*width,10)),true)
	# The walking line stays open. Ferns and sedges return between the
	# exposed ledges on both sides of the summit.
	ground.reserve_plot(Rect2(LOOKOUT-Vector2(5,3),Vector2(10,12)),true)
	for i in 11:
		ground.reserve_plot(Rect2(LOOKOUT+Vector2(-.31*i,i-1),Vector2.ZERO).grow(1.16))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1196
	for side: int in [-1,1]:
		for i in 19:
			var z := rng.randf_range(-2.1,10.3)
			var p := Vector2(side*rng.randf_range(2.9,7.4)-z*0.31,z)
			var r := rng.randf_range(0.43,2.23)
			summit.boulder(p,Vector3(r,r*0.32,r*1.22))
		for i in 74:
			var p := LOOKOUT+Vector2(side*rng.randf_range(4.3,12.4)-i*0.066,i*0.19-4)
			ground.add_regrowth(p,5 if i%4 else 1,rng.randf_range(0.53,1.12),i*1.84)
	for i in 50:
		var q := Vector2(rng.randf_range(-4.6,4.6),rng.randf_range(-2.9,8.7))
		var r := rng.randf_range(0.13,0.48)
		summit.boulder(q,Vector3(r,r*0.13,r*0.78))
	summit.flush()
