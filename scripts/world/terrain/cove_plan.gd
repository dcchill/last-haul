extends RefCounted
## Survey coordinates in metres. Local +Z faces out of each main entrance.
const BUILDERS := {
	"Eidolon bunker":preload("res://scripts/world/terrain/cove_bunker.gd"),
	"Relay Station":preload("res://scripts/world/terrain/cove_relay.gd"),
	"Industrial Sawmill":preload("res://scripts/world/terrain/cove_mill.gd"),
	"Quarantine Zone":preload("res://scripts/world/terrain/cove_intake.gd"),
	"Small Town":preload("res://scripts/world/terrain/cove_town.gd"),
	"Motor Service":preload("res://scripts/world/terrain/cove_town.gd"),
}
# Title, centre, building half extents, graded apron half extents, facing, cut.
const SITES := [
	["Eidolon bunker",Vector2(-2432,-252),Vector2(6,9),Vector2(10,14),0,-1.2],
	["Relay Station",Vector2(-2124,2444),Vector2(4.5,4),Vector2(10,10),2,0.0],
	["Industrial Sawmill",Vector2(544,424),Vector2(10,17),Vector2(27,30),0,0.0],
	["Quarantine Zone",Vector2(2016,0),Vector2(5,10),Vector2(24,22),0,0.0],
	["Small Town",Vector2(3104,-576),Vector2(9,6),Vector2(16,13),0,0.0],
	["Motor Service",Vector2(3144,-576),Vector2(6.5,5.5),Vector2(12,12),0,0.0],
]
# Branches of the existing network. Each line starts with its half width.
const LANES := [
	[2.15,Vector2(-2321.351,-163.085),Vector2(-2342,-190),Vector2(-2356,-206),Vector2(-2418,-222),Vector2(-2432,-235),Vector2(-2432,-247)],
	[1.85,Vector2(-2139,2245),Vector2(-2150,2300),Vector2(-2190,2340),Vector2(-2200,2384),Vector2(-2160,2400),Vector2(-2124,2434),Vector2(-2124,2442)],
	[3.6,Vector2(347,923),Vector2(368,895),Vector2(391,828),Vector2(457,759),Vector2(490,672),Vector2(509,545),Vector2(544,477),Vector2(544,449)],
	[4.2,Vector2(510,453),Vector2(569,451),Vector2(573,404),Vector2(553,393),Vector2(516,399),Vector2(510,453)],
	[2.8,Vector2(572,416),Vector2(600,412),Vector2(631,412)],
	[2.8,Vector2(657,412),Vector2(712,411),Vector2(747,428),Vector2(798,427)],
	[3,Vector2(2346,108),Vector2(2287,109),Vector2(2226,92),Vector2(2154,44),Vector2(2077,40),Vector2(2016,29),Vector2(2016,9)],
	[2.3,Vector2(2045,34),Vector2(2048,-16),Vector2(2032,-32),Vector2(2002,-31),Vector2(1987,-10),Vector2(1991,23),Vector2(2016,29)],
	[3.7,Vector2(3446,-341),Vector2(3430,-380),Vector2(3387,-434),Vector2(3330,-460),Vector2(3270,-526),Vector2(3200,-556),Vector2(3158,-557),Vector2(3042,-555),Vector2(2964,-543),Vector2(2872,-591)],
	[2.4,Vector2(3042,-555),Vector2(3036,-598),Vector2(3118,-611),Vector2(3182,-597),Vector2(3200,-556)],
]

func build(zone: ZoneWoodlands) -> void:
	var terrain := zone.terrain
	var root := Node3D.new()
	root.name = "Valley"
	zone.add_child(root)
	var materials := {}
	# Open a view of the mast between the last two bends.
	terrain.reserve_plot(Rect2(-2146,2407,14,14),true)
	terrain.reserve_plot(Rect2(-2138,2419,18,18),true)
	terrain.reserve_plot(Rect2(-2145,2408,7,7))
	for lane in LANES:
		var points := PackedVector2Array()
		for i in range(1,lane.size()):
			points.append(lane[i])
			if i > 1:
				terrain.wear_lane(lane[i-1],lane[i],lane[0])
		zone.map_data.shapes.append({"points":points,"color":Color("b7a98a"),"width":lane[0]*2,"road":true,"filled":false})
	for spec in SITES:
		var p: Vector2 = spec[1]
		var size: Vector2 = spec[2]
		var apron := Rect2(p-spec[3],spec[3]*2)
		var h: float = terrain.height_at(p.x,p.y)+spec[5]
		terrain.grade_plot(apron,h,14)
		terrain.reserve_plot(apron.grow(4),true)
		terrain.reserve_plot(apron)
		for z in range(int(apron.position.y),int(apron.end.y)+1,6):
			terrain.wear_lane(Vector2(apron.position.x+3,z),Vector2(apron.end.x-3,z),5)
		var lot = BUILDERS[spec[0]].new()
		root.add_child(lot)
		lot.place(terrain,spec[0],p,size,spec[4],materials)
		lot.build_site()
		lot.flush()
		if spec[0]!="Motor Service":
			zone.poi(spec[0],p)
		zone.landmarks[spec[0].to_snake_case()] = lot.position
		var label: String = "Covered Market" if spec[0]=="Small Town" else spec[0]
		zone.bld(label,Rect2(p-size,size*2))
	var crossing := preload("res://scripts/world/terrain/cove_highway_crossing.gd").new()
	root.add_child(crossing)
	crossing.install(terrain)
	_outbuildings(zone,root,materials)
	zone.school = preload("res://scripts/world/terrain/school/layout.gd").register(zone,root,materials,
		preload("res://scripts/world/terrain/school/campus.gd"))

const CROSSING := preload("res://scripts/world/terrain/cove_crossings.gd")
const HOUSE := preload("res://scripts/world/terrain/cove_building.gd")
const HOUSES := [
	["Potter House",3066,-577,0,10,8,true],
	["Smokehouse",3056,-584,1,5,4,false],
	["Parsonage",3083,-536,2,9,8,false],
	["Orchard Cottage",3125,-537,2,8,7,true],
	["Joinery",3179,-575,0,11,8,false],
	["Boarding House",3161,-530,2,11,10,false],
	["Pump House",3216,-567,0,6,4,false],
	["Tenant Cottage",2990,-562,0,8,8,false],
	["Riverside House",2943,-525,2,9,8,false],
	["Hill Cottage",3136,-642,2,9,7,false],
]

func _outbuildings(zone: ZoneWoodlands,root: Node3D,materials: Dictionary) -> void:
	var terrain := zone.terrain
	for site in HOUSES:
		var p := Vector2(site[1],site[2])
		var size := Vector2(site[4],site[5])
		if site[3]%2:
			size = Vector2(size.y,size.x)
		var rect := Rect2(p-size/2,size)
		terrain.grade_plot(rect.grow(3),terrain.height_at(p.x,p.y),8)
		terrain.reserve_plot(rect.grow(3.4),true)
		terrain.reserve_plot(rect.grow(0.36))
		var lot := HOUSE.new()
		root.add_child(lot)
		lot.construct(terrain,site,materials)
		var front := Vector2(lot.basis.z.x,lot.basis.z.z)
		terrain.wear_lane(p+front*lot.d,p+front*(lot.d+10),1.2)
		if lot.opened:
			zone.bld(lot.title,rect)
			zone.landmarks[lot.title.to_snake_case()] = lot.position
		else:
			# Roofs on the chart without registering a visitable room.
			var a := rect.position
			var b := rect.end
			zone.map_data.shapes.append({"points":[a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)],
				"color":Color("97866a"),"width":1.0,"filled":true})
	for spec in [["Mill Bridge",644,412,0.0],["Drying Yard",716,391,0.0],
			["North Closure",-153,-3165,-0.51],["South Closure",-2568,2798,2.85],["East Closure",5438,-509,-2.05]]:
		var part := CROSSING.new()
		root.add_child(part)
		var pos := Vector2(spec[1],spec[2])
		if spec[0]=="Drying Yard":
			var plot := Rect2(697,378,38,26)
			terrain.grade_plot(plot,terrain.height_at(pos.x,pos.y),12)
			terrain.reserve_plot(plot)
			terrain.wear_lane(Vector2(685,391),Vector2(736,391),5)
			terrain.wear_lane(Vector2(682,412),Vector2(685,391),2.8)
		part.place(terrain,spec[0],pos,Vector2.ZERO,0,materials)
		part.rotation.y = spec[3]
		match spec[0]:
			"Mill Bridge":
				part.position.y = 230.82
				part.build_site()
				zone.landmarks.mill_bridge = part.position
				zone.map_data.roads.append(Rect2(628,409.5,36,5))
			"Drying Yard":
				part.landing()
				zone.bld("Drying Yard",Rect2(702,385,28,12))
			"North Closure":
				part.rockslide()
			"South Closure":
				part.windthrow()
			_:
				part.gate()
		part.flush()
