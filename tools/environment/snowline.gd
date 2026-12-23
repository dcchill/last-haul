extends RefCounted
## Eye and target in metres above the surveyed grade. Each pair follows the
## actual road rather than aiming across the bend towards the building.
const FIELD := {
	"staff_footing":[281.,113.,278.,108.,.34],
	"hq_footing":[-217.,-298.,-222.,-302.,.41],
	"freight_road":[211.,439.,214.,398.,.6],
	"freight_verge":[210.8,441.,207.2,438.,.29],
	"freight_treads":[211.,438.,211.,435.,.0],
	"spruce":[207.,428.,195.16,427.86,4.2],
	"spruce_bough":[198.,428.,195.16,427.86,2.4],
	"spruce_roots":[197.1,429.,195.16,427.86,.46],
	"spruce_lee":[192.,431.,197.,445.,2.3],
	"east_switchback":[137.,-99.,136.,-72.,.54],
	"rock_cut":[136.,-84.,124.65,-85.69,1.12],
	"rock_lip":[128.2,-85.7,124.65,-85.69,1.],
	"lake_ice":[457.,-118.,452.,-118.,0.],
	"dam_road":[469.,-297.,409.,-287.,.5],
	"staff_loop":[304.,157.,303.,97.,.5],
	"plant_road":[58.,-130.,64.,-169.,.65],
	"research_climb":[-124.3,82.,-124.,34.,.25],
	"research_fir":[-129.5,73.,-133.18,73.,2.4],
	"research_crest":[-345.,-125.,-340.,-194.,.5],
	"spall":[-141.,193.,-147.41,193.19,.91],
	"switchback_edge":[151.,-72.,158.2,-69.78,3.4],
	"bend_outlook":[144.,-160.,294.,-135.,4.],
	"edge_near":[179.,-162.,294.,-135.,4.],
	"edge_far":[161.,-163.,294.,-135.,4.],
}
static func survey(zone: Zone, archive: Dictionary) -> Array:
	for name: String in FIELD:
		var v: Array = FIELD[name]
		var at: Vector3 = zone.terrain.ground(Vector2(v[0],v[1]))
		var to: Vector3 = zone.terrain.ground(Vector2(v[2],v[3]))
		archive[name] = [at.x,at.y+1.65,at.z,to.x,to.y+v[4],to.z]
	return FIELD.keys()

# Supplemental installation checks. Each occupied facade gets a separate
# eye at the real grade looking across its own door and snow return.
static func footings(zone: Zone, archive: Dictionary) -> Array:
	var order := []
	for block in zone.survey.catalogue.values():
		if block.level!="":
			continue
		var corner: Vector2 = block.footprint.end
		var camera: Vector3 = block.transform*Vector3(corner.x*.71,0.,corner.y+4.6)
		var target: Vector3 = block.transform*Vector3(.3,1.2,corner.y)
		var key: String = "front_"+block.code
		archive[key] = [camera.x,zone.terrain.height_at(camera.x,camera.z)+1.65,camera.z,target.x,target.y,target.z]
		order.append(key)
	for road in zone.terrain.plan.roads:
		_marker(zone.terrain,zone.terrain.plan.roads[road],road,true,archive,order)
	for path in ["East traverse","Switchback cut","Research link"]:
		_marker(zone.terrain,zone.terrain.plan.walks[path],path,false,archive,order)
	return order

static func _marker(terrain: Node, line: Array, label: String, road: bool, archive: Dictionary, order: Array) -> void:
	var distance := 8. if road else 10.
	var index := 0
	for i in range(1,line.size()):
		var a := Vector2(line[i-1][0],line[i-1][1])
		var b := Vector2(line[i][0],line[i][1])
		var axis := a.direction_to(b)
		var reach := a.distance_to(b)
		while distance<reach:
			var pos := a+axis*distance
			distance += 23. if road else 18.
			index += 1
			var offset := axis.orthogonal()*(4.13 if road else 2.1)
			var side := pos+offset
			if road:
				if index%4!=0 or absf(side.y)>550 or terrain.features_at(side).z>.23:
					continue
			else:
				if terrain.ground(pos-offset).y<terrain.ground(side).y:
					side = pos-offset
			var eye: Vector3 = terrain.ground(side.lerp(pos,.31)-axis*.8)+Vector3.UP*1.64
			var p: Vector3 = terrain.ground(side)+Vector3.UP*(1.21 if road else 1.03)
			var key := "wand_"+label.to_snake_case()
			archive[key] = [eye.x,eye.y,eye.z,p.x,p.y,p.z]
			order.append(key)
			return
		distance -= reach
