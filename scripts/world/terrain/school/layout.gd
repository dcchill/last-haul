extends RefCounted
## Local X runs along the main hall, Z towards the bus apron. Finished floor Y = 0.
const CENTER := Vector2(3460,-444)
const NAME := "Woodlands Elementary"
const FACTION := "jcc_east"
const ID := "woodlands_elementary"
const HALF_WIDTH := 3.3

static func driveway() -> Curve2D:
	# Leave the surveyed road perpendicular to its tangent and straighten
	# into the open middle lane at the south edge of the parking surface.
	var path := Curve2D.new()
	path.bake_interval = 0.5
	path.add_point(Vector2(3467,-361.79),Vector2.ZERO,Vector2(-6.2,-6.53))
	path.add_point(Vector2(3459,-382),Vector2(0,8),Vector2(0,-12))
	path.add_point(Vector2(3464,-414),Vector2(0,14))
	return path

# West/east wall, outer wall, door centres, label, posted access.
const NORTH := [
	[-28,-15,-9.5,[-24,-17],"101   LIBRARY   /   COMMS","staff"],
	[-15,-2,-12.5,[-13,-4],"102   CAFETERIA","public"],
	[-2,6,-9.5,[0],"103   CLINIC","public"],
	[6,26,-16.5,[8,20],"104   GYM   /   SUPPLY","service"],
]
const SOUTH := [
	[-28,-15,8.5,[-21.5],"105   BILLET","staff"],
	[-15,-9,8.5,[-12],"106   PERSONNEL","staff"],
	[-9,-4,8.5,[-6.5],"107   STORES","service"],
	[-4,5,10,[0],"WELCOME","public"],
	[5,17,8.5,[8],"108   PRINCIPAL   /   HQ","staff"],
	[17,23,8.5,[19],"109   PLANT","service"],
	[23,26,8.5,[24.5],"110   WASHROOM","public"],
]
const HALL := 1.35
const PLAN := {"type":"floorplan","title":"Woodlands Elementary  /  Ground floor",
	"path":"res://assets/terrain/cove/school/plan.png","sector":"woodlands_elementary",
	"zone":"woodlands","bounds":[3430,-462,58,30],"mb":1}

static func register(zone: ZoneWoodlands, root: Node3D, shared: Dictionary, builder: Script) -> Node3D:
	var ground := zone.terrain
	var apron := Rect2(CENTER+Vector2(-40,-20),Vector2(72,52))
	ground.grade_plot(apron,ground.height_at(CENTER.x,CENTER.y),16)
	ground.reserve_plot(apron.grow(5.),true)
	# Leave the grass in the play yard, behind the west wing and in the verge.
	ground.reserve_plot(Rect2(CENTER+Vector2(-28.5,-10),Vector2(55,19)))
	ground.reserve_plot(Rect2(CENTER+Vector2(-15.5,-13),Vector2(14,4)))
	ground.reserve_plot(Rect2(CENTER+Vector2(5.5,-17),Vector2(21,8)))
	ground.reserve_plot(Rect2(CENTER+Vector2(-13,8),Vector2(39,22.5)))
	var path := driveway()
	var drive := path.get_baked_points()
	for i in range(0,ceili(path.get_baked_length()),2):
		var a := path.sample_baked(i)
		var b := path.sample_baked(i+2)
		ground.wear_lane(a,b,HALF_WIDTH + (1.55 if i<8 or i>46 else 0.35))
	for side in [-1,1]:
		ground.wear_lane(CENTER+Vector2(26*side,0),CENTER+Vector2(31*side,0),1.15)
	ground.wear_lane(CENTER+Vector2(29,0),CENTER+Vector2(24,19),1.6)
	# Shade trees along the yard and a remnant windbreak behind the gym.
	for tree in [[-30,16,4,1.66],[-16.1,21.1,4,1.68],[-34,11,1,1.64],[-37,6,0,1.83],
		[-35,-7,4,1.21],[-32,-17,0,1.28],[-22,-18,1,1.34],[-19,-16,4,1.16],
		[-11,-20,4,1.27],[-4,-19,0,1.19],[1,-20,1,1.28],[8,-23,0,1.13],
		[18,-23,1,1.16],[28,-23,0,1.12],[33,-14,4,1.15],[34,-6,1,1.27],
		[32,13,4,1.24],[29,18,1,1.62],[28,24,4,1.51],[-11,30.95,4,1.43]]:
		var pt := CENTER+Vector2(tree[0],tree[1])
		ground.plant_tree(pt,tree[2],tree[3],tree[0]*0.663)
	zone.map_data.shapes.append({"points":drive,"color":Color("bcb8aa"),"width":2*HALF_WIDTH,"road":true,"filled":false})
	var lot = builder.new()
	root.add_child(lot)
	# Keep local circuit and weather variants out of the valley palette.
	lot.place(ground,NAME,CENTER,Vector2(27,10),0,shared.duplicate())
	lot.set_meta("faction",FACTION)
	zone.landmarks[ID] = lot.position
	zone.poi(NAME,CENTER)
	zone.bld(NAME,Rect2(CENTER-Vector2(28,HALL),Vector2(54,HALL*2)))
	for room in NORTH+SOUTH:
		var edge := float(room[2])
		var depth := absf(edge)-HALL
		var at := CENTER+Vector2(room[0],minf(edge,HALL))
		zone.bld(NAME+" / "+room[4],Rect2(at,Vector2(room[1]-room[0],depth)))
	lot.prepare()
	if zone.conditions.get("population","medium")!="none":
		var watch := preload("res://scripts/world/terrain/school/watch.gd").new()
		watch.name = "EastWatch"
		lot.add_child(watch)
	return lot
