extends Node3D
## Rotations are quarter turns. Front doors face local +Z.
const LOT := preload("res://scripts/world/terrain/cove_building.gd")
# Name, centre X/Z, turn, width/depth, accessible interior.
const SITES := [
	["General Store",-2156,265,1,10,10,true],
	["Post Office",-2156,277,1,9,10,false],
	["Cove Diner",-2156,289,1,11,10,true],
	["Hardware",-2157,302,1,11,11,false],
	["Mountain Hotel",-2158,316,1,13,12,false],
	["Sheriff",-2130,262,-1,9,10,false],
	["Barber",-2130,273,-1,8,10,false],
	["Pharmacy",-2130,284,-1,10,10,true],
	["Valley Bank",-2130,297,-1,11,11,false],
	["Chapel",-2127,316,-1,10,15,false],
	["Farmhouse",-331,-250,-1,12,11,true],
	["Hay Barn",-318,-279,-1,15,19,true],
	["Equipment Shed",-305,-244,-1,9,8,false],
	["Henhouse",-307,-260,-1,5,4,false],
	["Ridge Cabin",-2640,-2102,0,7,6,true],
	["Hunting Shack",1760,-2742,1,5,4,false],
	["Forestry Shack",2452,1956,2,6,4,false],
	["Creek Cabin",-2744,1160,3,8,6,false],
	["Meadow Cabin",-2696,628,0,8,7,true],
	["Old Homestead",-1102,-678,1,9,7,false],
	["Orchard House",640,-908,0,10,8,false],
	["Hollow Cabin",3318,-656,2,8,6,true],
	["Tenant House",4024,-546,3,9,7,false],
	["Burned Homestead",1752,820,2,8,7,false],
	["Roadside Garage",-358,738,1,10,8,false],
	["Mill House",-1896,1044,0,9,8,false],
]

# The two rear service lanes use the same terrain wear and chart stroke
# as the sawmill spur. Jog west around the hotel's deeper footprint.
const LANES := [
	[Vector2(-2143,255),Vector2(-2161,255),Vector2(-2164.6,258.5),
		Vector2(-2164.6,291),Vector2(-2166,298),Vector2(-2167.4,313),
		Vector2(-2167.4,323),Vector2(-2164,327),Vector2(-2143,327)],
	[Vector2(-2143,254),Vector2(-2125,254),Vector2(-2121.25,257.5),
		Vector2(-2121.25,301),Vector2(-2125,306),Vector2(-2143,306)]
]

func build(zone: ZoneWoodlands) -> void:
	name = "Settlements"
	var terrain := zone.terrain
	var finishes := {}
	zone.poi("Historic Main Street",Vector2(-2143,290))
	zone.poi("Cove Farm",Vector2(-331,-265))
	terrain.reserve_plot(Rect2(-2166,253,48,73),true)
	terrain.reserve_plot(Rect2(-354,-297,62,64),true)
	terrain.reserve_plot(Rect2(-354,-267,34,5))
	for lane in LANES:
		for i in range(1,lane.size()):
			terrain.wear_lane(lane[i-1],lane[i],1.52)
		zone.map_data.shapes.append({"points":PackedVector2Array(lane),
			"color":Color("b7a98a"),"width":3.04,"road":true,"filled":false})
	for site in SITES:
		var lot := LOT.new()
		add_child(lot)
		var size := Vector2(site[4],site[5])
		if site[3] % 2 != 0:
			size = Vector2(size.y,size.x)
		var centre := Vector2(site[1],site[2])
		var footprint := Rect2(centre-size/2,size)
		lot.construct(terrain,site,finishes)
		if not lot.ruin:
			terrain.reserve_plot(footprint.grow(0.35))
			terrain.reserve_plot(footprint.grow(3.0),true)
			terrain.reserve_plot(Rect2(centre+Vector2(lot.basis.z.x,lot.basis.z.z)*lot.d-Vector2(1.5,1.5),Vector2(3,3)))
		if site[6]:
			zone.bld(site[0],footprint)
			zone.landmarks[site[0].to_snake_case()] = lot.position
	preload("res://scripts/world/terrain/store_verge.gd").new().build(terrain)
