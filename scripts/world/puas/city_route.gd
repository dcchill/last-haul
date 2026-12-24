extends RefCounted
## Survey additional properties from their own schedule. Follow the published
## street mesh to every operator position and storage handle. Only actual
## player controls can cross a threshold, climb a flight or operate a door.
const Network := preload("city_nav.gd")
const Access := preload("city_access.gd")
const Layout := preload("runtime.gd")
var test
var player: Player
var site: Node3D
var plan: Dictionary
var visited := {}
var operated := {}
var read_plans := false
var span_test := "city-span" in OS.get_cmdline_user_args()
var extent := Rect2()
var sample_count := 0
var barriers := 0


## The navigation server checks connectivity. Its shortest path can run
## closer to a cabinet corner than the player's capsule permits. On one
## storey, steer through free standing positions sampled against the same
## physics bodies as a manual player, including the current door swing.
func _aisle(from: Vector3, to: Vector3) -> PackedVector3Array:
	const STEP := .18
	var points := PackedVector3Array()
	if absf(from.y-to.y) > .15:
		return points
	for row: Dictionary in test.raid.buildings.values():
		var host: Node3D = row.host
		var a := host.to_local(from)
		var b := host.to_local(to)
		var rect := Layout.footprint(row.plan)
		if not rect.has_point(Vector2(a.x,a.z)) or not rect.has_point(Vector2(b.x,b.z)):
			continue
		var world := host.get_world_3d().direct_space_state
		var shape := CapsuleShape3D.new()
		shape.radius = .368
		shape.height = 1.66
		var probe := PhysicsShapeQueryParameters3D.new()
		probe.shape = shape
		probe.collision_mask = DPMEnv.WORLD_AND_DOORS
		probe.exclude = [player.get_rid()]
		if span_test:
			probe.transform.origin = from+Vector3.UP*.95
			probe.motion = to-from
			if world.cast_motion(probe)[0] >= .999:
				return PackedVector3Array([to])
			probe.motion = Vector3.ZERO
		var grid := AStarGrid2D.new()
		var size := Vector2i((rect.size/STEP).ceil())
		grid.region = Rect2i(Vector2i.ZERO,size)
		grid.cell_size = Vector2.ONE * STEP
		grid.offset = rect.position + grid.cell_size*.5
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		var start := Vector2i((Vector2(a.x,a.z)-rect.position)/STEP)
		var end := Vector2i((Vector2(b.x,b.z)-rect.position)/STEP)
		for x in size.x:
			for z in size.y:
				var id := Vector2i(x,z)
				var p := grid.get_point_position(id)
				probe.transform.origin = host.to_global(Vector3(p.x,b.y+.95,p.y))
				if not world.intersect_shape(probe,1).is_empty() and id != start and id != end:
					grid.set_point_solid(id)
		var trace := grid.get_point_path(start,end)
		if trace.is_empty():
			return points
		var cursor := from
		for i in range(1,trace.size()):
			var point := host.to_global(Vector3(trace[i].x,b.y,trace[i].y))
			probe.transform.origin = cursor + Vector3.UP*.95
			probe.motion = point-cursor
			if world.cast_motion(probe)[0] < .999:
				cursor = host.to_global(Vector3(trace[i-1].x,b.y,trace[i-1].y))
				points.append(cursor)
		points.append(to)
		break
	return points


func _follow(target: Vector3, label: String) -> void:
	var from := player.global_position
	var path: PackedVector3Array = test._path(from,target)
	if path.is_empty() or path[-1].distance_to(target) > .55:
		test._check(false, "no route to %s at %s" % [label, site.to_local(target)])
		await test._ticks(2)
		return
	var aisle := _aisle(from,target)
	if not aisle.is_empty():
		path = aisle
	else:
		path.append(target)
	var next := 0
	var progress := INF
	var stalled := 0
	player._pitch = 0.
	for i in 7200:
		var at := player.global_position
		var delta := Vector2(path[next].x-at.x,path[next].z-at.z)
		var last := next == path.size()-1
		# Recast's intermediate bend can sit closer to a curved counter
		# than the player capsule allows. Round that bend while keeping
		# the interaction stance precise.
		var tolerance := .056 if last else (.08 if not aisle.is_empty() else .32)
		if delta.length() < tolerance or (not last and stalled > 8 and delta.length() < .48):
			if last:
				break
			next += 1
			progress = INF
			stalled = 0
			continue
		if delta.length() < progress-.018:
			stalled = 0
			progress = delta.length()
		stalled += 1
		if stalled > 65 or player.dead or player.noclip:
			break
		player._yaw = atan2(-delta.x,-delta.y)
		player.intent_override.move = (delta*(2.4 if last else 5.)).limit_length().rotated(player._yaw)
		await player.get_tree().physics_frame
		test.route_m += player.global_position.distance_to(at)
	player.intent_override.move = Vector2.ZERO
	await test._ticks(7)
	if span_test:
		var local := site.to_local(player.global_position)
		var point := Vector2(local.x,local.z)
		if Layout.footprint(plan).has_point(point):
			extent = extent.expand(point) if sample_count else Rect2(point,Vector2.ZERO)
			sample_count += 1
	test._check(player.global_position.distance_to(target) < .21 and player.is_on_floor()
		and not player.dead and not player.noclip,
		"walk to %s via %s stopped at %s" % [label,site.to_local(path[next]),site.to_local(player.global_position)])


func _operator(row: Dictionary, fixture: Dictionary) -> Vector3:
	var point := Access.operator_point(row.plan,fixture)
	test._check(point.is_finite(),"missing operator stance for " + row.plan.id)
	return row.host.to_global(point)


func _approach(row: Dictionary, opening: Dictionary) -> Vector3:
	var at: Vector3 = row.host.to_global(Layout.point(opening.at)+Access.outward(opening)*1.15)
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP,at-Vector3.UP*3.,1)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
	test._check(not hit.is_empty() and hit.normal.y > .72,"street stance for " + row.plan.id)
	return hit.get("position",at)


func _road_point(p: Vector2) -> Vector3:
	# A long approach on the 13th Street grade drops several metres
	# below its starting floor. Resolve each centreline on the street mesh.
	var ignored: Array[RID] = []
	for body in player.get_tree().get_nodes_in_group("city_bridge"):
		if body is StaticBody3D:
			ignored.append(body.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x,125.,p.y),Vector3(p.x,-8.,p.y),1,ignored)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
	test._check(not hit.is_empty() and hit.collider.is_in_group("city_surface")
		and hit.normal.y > .86, "crossing surface "+str(p))
	return hit.get("position",Vector3(p.x,0.,p.y))


## Approach a shared corner from the public crossing. The shortest path
## along the side of the block can clip a street tree's trunk.
func _crossing(source: Dictionary, frontage: Vector3) -> PackedVector3Array:
	var a: Dictionary = plan.site.frontage
	var b: Dictionary = source.plan.site.frontage
	var result := PackedVector3Array()
	if a.street == b.street:
		return result
	var roads := {}
	for way: Dictionary in Network.District.Streets.data.context_roads:
		if way.road not in [a.road,b.road] or way.layer != 0:
			continue
		for line: Array in way.xz:
			var points := PackedVector2Array()
			for pair: Array in line:
				points.append(Vector2(pair[0],pair[1]))
			roads[way.road] = points
	if not roads.has_all([a.road,b.road]):
		return result
	var line: PackedVector2Array = roads[a.road]
	if line[-1] in roads[b.road]:
		line.reverse()
	if line[0] not in roads[b.road]:
		return result
	var closest := INF
	var stop := 0
	var approach := Vector2(frontage.x,frontage.z)
	var join := approach
	for i in line.size()-1:
		var foot := Geometry2D.get_closest_point_to_segment(approach,line[i],line[i+1])
		var distance := foot.distance_to(approach)
		if distance < closest:
			closest = distance
			stop = i
			join = foot
	# Begin opposite the entrance. Keep long survey segments close to
	# their centreline so a nav detour cannot double back over the curb.
	var sample := join
	for i in range(stop,-1,-1):
		var steps := ceili(sample.distance_to(line[i])/4.)
		for j in steps:
			var p := sample.lerp(line[i],float(j)/steps)
			result.append(_road_point(p))
		sample = line[i]
	result.append(_road_point(line[0]))
	return result


func _pass(portal: Dictionary, approach: Vector3) -> void:
	var gate := site.get_node("Door_" + portal.id) as Door
	var key: String = "credential/" + plan.condition
	var service = test.tablet.svc
	var rule := Access.rule_for(plan)
	var source: Dictionary = test.raid.buildings[rule.source]
	var fixture := Access.issuer(source.plan,rule)
	var desk := source.host.get_node(Access.node_name(fixture)) as Access.Station
	test._check(desk.live() and desk.catalog.has(key),"issued by " + desk.station_id)
	test._check(gate.locked and not service.data.files.has(key), "unissued " + key)
	await test._reader(gate,false,source.plan.title)
	await test._use(gate,gate.panel.to_global(Vector3(gate.width*.67,1.05,0)))
	gate.force_open(player.global_position)
	await test._ticks(32)
	test._check(gate.locked and not gate.is_open and not service.chart.pois.has(plan.title),
		"credential required by player and infected")
	var opening := Access.public_entry(source.plan)
	var source_door := source.host.get_node_or_null("Door_" + opening.id) as Door
	var outside := _approach(source,opening)
	var entry: Vector3 = source.host.to_global(Layout.point(opening.at)-Access.outward(opening)*1.2)
	# Leave the ramp between the cheek walls before turning along the
	# pavement. Retrace both public approaches carrying the pass.
	var foot := Layout.point(plan.spawn)+Access.outward(portal)*.82
	var pavement: Vector3 = test._street(foot.x,foot.z)
	var source_spawn: Vector3 = source.host.to_global(Layout.point(source.plan.spawn))
	var crossing := _crossing(source,pavement)
	await _follow(pavement,"foot of ramp")
	for point in crossing:
		await _follow(point,"street crossing")
	await _follow(source_spawn,"issuer frontage")
	if source_door:
		await _follow(outside,"issuer threshold")
		await test._operate(source_door,source.plan.id+"/"+opening.id)
	await _follow(entry,source.plan.title)
	await _follow(_operator(source,fixture),source.plan.title)
	await test._ticks(28)
	test._check(test.tablet.open("Network"), "network at " + source.plan.title)
	await test._ticks(45)
	if not service.connected(desk) and desk in service.nearby:
		test.tablet.shell.page._select_station(desk.station_id)
	test._check(service.connected(desk),"on site at " + source.plan.title)
	test.tablet.shell.page._request(desk,key)
	test._check(service.jobs.has(key), "transfer registered")
	await test._ticks(127)
	test._check(service.data.files.has(key) and service.request(key) != "" and gate.locked, "single local copy")
	var passfile: Dictionary = service.data.files[key]
	var reader := site.get_node("Reader_" + portal.id) as Access.Station
	test._check(passfile.station==reader.station_id and passfile.sector==reader.sector,
		"credential matches target reader")
	print("CITY credential ",key," from=",source.plan.id,"/",fixture.id,
		" target=",plan.id,"/",portal.id," source_door=",source_door!=null)
	await test._capture("pass")
	test.tablet.abort()
	await test._ticks(24)
	# Walk along the till before turning across the sales floor.
	if source.plan.id == "franklin_orchard":
		await _follow(source.host.to_global(Vector3(4.90,0,-1.2)),"end of checkout")
	await _follow(entry,"public entrance")
	if source_door:
		await _follow(outside,"issuer threshold")
		await test._operate(source_door,source.plan.id+"/"+opening.id)
	await _follow(source_spawn,"source pavement")
	crossing.reverse()
	for point in crossing:
		await _follow(point,"street crossing")
	await _follow(pavement,"reader frontage")
	await _follow(approach,"return to " + plan.title)
	await test._reader(gate,true,source.plan.title)


## Walk up to a blocked service entrance from the occupied side.
## Check that the same physical panel blocks a player looking out.
func _barrier(opening: Dictionary) -> void:
	var at := Layout.point(opening.at)
	var axis := Vector3.RIGHT if opening.wall in ["east","west"] else Vector3.BACK
	if opening.wall in ["west","rear"]:
		axis *= -1.
	await _follow(site.to_global(at-axis*1.12),opening.id)
	var eye := player.eye_pos()
	var beyond := site.to_global(at+axis*1.10+Vector3.UP*1.25)
	var query := PhysicsRayQueryParameters3D.create(eye,beyond,DPMEnv.WORLD_AND_DOORS)
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	test._check(not hit.is_empty() and site.is_ancestor_of(hit.collider)
		and absf((site.to_local(hit.position)-at).dot(axis)) < .35
		and not site.has_node("Door_"+opening.id), "inside sealed service door "+opening.id)
	barriers += 1
	print("CITY inside barrier ",opening.id," at ",site.to_local(player.global_position))


func _inspect(room: String) -> void:
	visited[room] = true
	var bounds: AABB = test.raid.zone.lots[plan.id].rooms[room]
	test.level_y = bounds.position.y
	test._check(bounds.grow(.12).has_point(site.to_local(player.global_position)+Vector3.UP*.25)
		and test.raid.thermal.innermost(player.eye_pos()) != null, "entered " + room)
	for fixture: Dictionary in plan.fixtures:
		if read_plans or fixture.room != room or not Access.is_terminal(fixture):
			continue
		await _follow(_operator(test.raid.buildings[plan.id],fixture),fixture.id)
		await test._survey(Access.node_name(fixture))
		read_plans = true
	for socket: Dictionary in plan.searches:
		if socket.room == room:
			var box := site.get_node("Storage_" + socket.id)
			await _follow(box.get_meta("stand"),socket.id)
			await test._search(socket.id)
	for stair: Dictionary in plan.get("stairs",[]):
		if stair.state != "open" or stair.a != room or stair.b in visited:
			continue
		var flight := Layout.rect(stair.rect)
		if stair.travel == "return":
			await _return_stair(stair)
			continue
		var center := flight.get_center()
		test._check(stair.travel == "-z", "authored stair direction")
		var lower := site.to_global(Vector3(center.x,bounds.position.y,flight.end.y+.75))
		var top: AABB = test.raid.zone.lots[plan.id].rooms[stair.b]
		var upper := site.to_global(Vector3(center.x,top.position.y,flight.position.y-.78))
		await _follow(lower,room)
		test.flight = flight
		test.rise = top.position.y
		test.level_y = test.rise
		await test._go(center.x,flight.position.y-.78)
		test.flight = Rect2()
		await _inspect(stair.b)
		await _follow(upper,stair.b)
		test.flight = flight
		test.level_y = bounds.position.y
		await test._go(center.x,flight.end.y+.75)
		test.flight = Rect2()
	for o: Dictionary in plan.openings:
		if span_test and o.kind == "door" and o.a == "exterior" and o.b == room and o.state == "sealed":
			await _barrier(o)
		if room not in [o.a,o.b] or o.state not in ["operable","open"] or o.id in operated:
			continue
		var other: String = o.a if room == o.b else o.b
		if other == "exterior" and o.state == "open":
			continue
		if other in visited and o.state != "operable":
			continue
		operated[o.id] = true
		var at := Layout.point(o.at)
		var axis := Vector3.RIGHT if o.wall in ["east","west"] else Vector3.BACK
		if (bounds.get_center()-at).dot(axis) < 0.:
			axis *= -1.
		var before := site.to_global(at+axis*1.07)
		var after := site.to_global(at-axis*1.07)
		await _follow(before,o.id)
		if o.state == "operable":
			await test._toggle(o.id)
		if other == "exterior":
			var point := at-axis*1.66
			after = test._street(point.x,point.z)
		await _follow(after,other)
		if other != "exterior" and other not in visited:
			await _inspect(other)
			await _follow(after,other)
		await _follow(before,room)
		if o.state == "operable":
			await test._toggle(o.id)


func _return_stair(stair: Dictionary) -> void:
	var path := PackedVector3Array()
	for point: Array in stair.ascent:
		path.append(Layout.point(point))
	test._check(path.size() >= 4, "return flight needs both landings")
	for up: bool in [true,false]:
		await _follow(site.to_global(path[0]),stair.id)
		test.flight = Layout.rect(stair.rect)
		for i in range(1,path.size()):
			var target := path[i]
			test.segment = PackedVector3Array([path[i-1],target])
			test.level_y = target.y
			await test._go(target.x,target.z)
		test.segment = PackedVector3Array()
		test.flight = Rect2()
		if up:
			await _inspect(stair.b)
			path.reverse()


func _street_point(id: String, x: float, z: float) -> Vector3:
	var host: Node3D = test.raid.buildings[id].host
	var p := host.to_global(Vector3(x,0.,z))
	var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP*3.,1)
	var hit := host.get_world_3d().direct_space_state.intersect_ray(ray)
	test._check(not hit.is_empty() and hit.normal.y > .72, "patrol support outside " + id)
	return hit.position


func _patrols() -> void:
	# Keep the player outside the stairwell, away from the street patrols.
	# Stalkers get their ordinary pair of goals, never intermediate steering.
	var steps: Array = plan.stairs[0].ascent
	var bottom := site.to_global(Layout.point(steps[0]))
	var top := site.to_global(Layout.point(steps.back()))
	var lanes := {}
	var sites: Dictionary = test.raid.buildings
	if sites.has_all(["main_1785","main_1801"]):
		lanes["Juniper to Deane"] = [_street_point("main_1785",-6.35,4.),_street_point("main_1801",1.15,4.)]
	if sites.has_all(["main_1801","main_1813"]):
		var b := _street_point("main_1801",1.15,4.)
		var c := _street_point("main_1813",0.,4.7)
		lanes["Deane to Tidewater"] = [b,c]
		lanes["Tidewater to Deane"] = [c,b]
	if lanes.size() < 3:
		print("CITY patrol partial street sample ",lanes.keys())
	lanes["return stair"] = [bottom,top]
	var crossings := 0
	var watching := {}
	var measures := {}
	var descending := false
	var timing := "city-ai-profile" in OS.get_cmdline_user_args()
	for key in lanes:
		var start: Vector3 = lanes[key][0]
		var goal: Vector3 = lanes[key][1]
		test._check(test._connected(start,goal),"registered route " + key)
		if timing:
			watching[key] = load("res://scripts/world/puas/city_actor.gd").measure(test.raid,start,goal,key)
		else:
			watching[key] = test.raid.spawn_infected("stalker",start,[goal,start])
		measures[key] = {"position":start, "metres":0., "seams":0, "stride":0.}
	for tick in 5400:
		if watching.is_empty():
			break
		await player.get_tree().physics_frame
		for key in watching.keys():
			var actor: Infected = watching[key]
			var sample: Dictionary = measures[key]
			var at := actor.global_position
			var stride := at.distance_to(sample.position)
			sample.metres += stride
			sample.stride = maxf(sample.stride,stride)
			if Network._cell(sample.position) != Network._cell(at):
				sample.seams += 1
			var stair: bool = key == "return stair"
			if stair:
				var local := site.to_local(at)
				if (local.x > 0.) != (site.to_local(sample.position).x > 0.):
					test._check(local.z < steps[2][2] and absf(local.y-steps[2][1]) < .2,
						"actor crossed the well on the half landing")
					crossings += 1
			sample.position = at
			var destination := 0 if stair and descending else 1
			if actor.patrol_i == destination:
				test._check(at.distance_to(lanes[key][destination]) < 1. and actor.is_on_floor()
					and sample.stride < .35, "continuous physical patrol reached " + key)
				print("CITY patrol ",key," at ",at," ticks=",tick+1," m=",snappedf(sample.metres,.01),
					" seams=",sample.seams, " largest_step=",snappedf(sample.stride,.001))
				if stair and not descending:
					descending = true
					continue
				if not stair:
					test._check(sample.seams >= 1 and Network._cell(lanes[key][0]) != Network._cell(at),
						"patrol crossed a tile seam along " + key)
				watching.erase(key)
	for key in watching:
		print("CITY stopped ",key," at ",site.to_local(watching[key].global_position))
	test._check(watching.is_empty() and crossings == 2, "stopped patrols " + str(watching.keys()))
	if timing:
		for actor in test.raid.infected:
			actor.report()
	test.raid.clear_infected()
	await test._ticks(8)


func run(walk: Node) -> void:
	test = walk
	player = test.player
	site = test.site
	plan = test.plan
	var expected: Dictionary = test._allocation() if not plan.searches.is_empty() else {}
	var entry := Access.public_entry(plan)
	test._check(not entry.is_empty(),"primary public entrance")
	var at := Layout.point(entry.at)
	var outside := _approach(test.raid.buildings[plan.id],entry)
	var inside := site.to_global(at-Access.outward(entry)*1.2)
	operated[entry.id] = true
	await test._capture("front")
	await _follow(outside,"frontage")
	if entry.state == "conditional":
		await _pass(entry,outside)
	if entry.state != "open":
		await test._toggle(entry.id)
	await _follow(inside,entry.b)
	await _inspect(entry.b)
	if span_test and extent.size.x < Layout.footprint(plan).size.x*.85:
		# A compact hall may have all the searchable stock on one side.
		# Finish the front aisle at the other end before leaving.
		var room: AABB = test.raid.zone.lots[plan.id].rooms[entry.b]
		var far := room.end.x-1.05 if at.x < room.get_center().x else room.position.x+1.05
		await _follow(site.to_global(Vector3(far,room.position.y,room.end.z-1.35)),"far end of front aisle")
	await _follow(inside,"exit")
	await _follow(outside,"street")
	if entry.state != "open":
		await test._toggle(entry.id)
	for room: Dictionary in plan.rooms:
		test._check(visited.has(room.id) == room.reachable, "reachable scope " + room.id)
	await _follow(test._street(plan.spawn[0],plan.spawn[2]),"return to insertion")
	if span_test:
		var size := Layout.footprint(plan).size
		var fraction := extent.size/size
		test._check(sample_count > 0 and fraction.x >= .85 and fraction.y >= .85,
			"reach at least 85 percent of the interior span on each axis")
		print("CITY span ",plan.id," stops=",sample_count," local_m=",extent,
			" fraction=",fraction," inside_barriers=",barriers)
	print("CITY program ",plan.id," rooms=",visited.keys()," crossings=",operated.keys())
	if plan.id == "n18_102" and "city-patrol" in OS.get_cmdline_user_args():
		await _patrols()
	await test._settle(expected)


## Exercise the approved street line from its North 18th junction to each
## cordon. Resolve the actual road surface, even beneath an elevated deck.
func traverse(walk: Node, direction: String) -> void:
	test = walk
	player = walk.player
	site = walk.site
	plan = walk.plan
	test._check(plan.id == "main_1801" and direction in ["west","east"], "East Main traversal origin")
	var chain := PackedVector2Array()
	for road: Dictionary in Network.District.Streets.data.context_roads:
		if road.name == "East Main Street" and road.layer == 0:
			for line: Array in road.xz:
				for p: Array in line:
					var point := Vector2(p[0],p[1])
					if point not in chain:
						chain.append(point)
	chain.sort()
	if direction == "west":
		chain.reverse()
	var start := chain.find(Vector2(243.605,294.582))
	test._check(start >= 0, "East Main and North 18th")
	var tiles := {}
	var world := site.get_world_3d().direct_space_state
	var ignored: Array[RID] = []
	for body in player.get_tree().get_nodes_in_group("city_bridge"):
		if body is StaticBody3D:
			ignored.append(body.get_rid())
	var previous := chain[start]
	var low := INF
	var high := -INF
	for i in range(start,chain.size()):
		var end := chain[i]
		var sections := maxi(1,ceili(previous.distance_to(end)/22.))
		for j in range(1,sections+1):
			var p := previous.lerp(end,float(j)/sections)
			var at := Vector3(p.x,0.,p.y)
			if test.raid._edge.distance(at) < 6.:
				continue
			var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*125.,at+Vector3.DOWN*8.,1,ignored)
			var hit := world.intersect_ray(ray)
			test._check(not hit.is_empty() and hit.collider.is_in_group("city_surface")
				and hit.normal.y > .86, "survey surface " + str(at))
			if hit.is_empty():
				return
			await _follow(hit.position,"East Main " + direction)
			test._check(not test.raid.thermal.innermost(player.eye_pos()) and test.raid.zone.current_building == -1,
				"public right of way")
			var tile := Network._cell(player.global_position)
			if tile not in tiles:
				print("CITY pavement ",tile," at ",player.global_position," m=",snappedf(test.route_m,.01))
			tiles[tile] = true
			low = minf(low,player.global_position.y)
			high = maxf(high,player.global_position.y)
		previous = end
	var margin: float = test.raid._edge.distance(player.global_position)
	test._check(tiles.size() >= (12 if direction == "west" else 4)
		and margin >= 5. and margin < 32., "reached the " + direction + " cordon at " + str(margin))
	print("CITY traverse ",direction," tiles=",tiles.size()," grade_m=",Vector2(low,high),
		" margin_m=",snappedf(margin,.01)," m=",snappedf(test.route_m,.01))
