extends RefCounted
## Run inside an actual raid with the player's regular DPM physics and intent.
## Teleport once to the start of the itinerary. Thereafter the player walks.
var player: Player
var map: RID
var errors := 0
var routes := 0
var steps := 0
var distance := 0.0

func rooms(raid: Raid, wet_sites := false) -> int:
	# Cross the actual threshold, walk down the aisle and turn back out.
	player = raid.player
	var initial := player.condition.god_mode
	player.condition.god_mode = true
	var cases := [["F01",0,"Twin 03",-2.28],["F03",0,"Serving",-2.3],["F04",1,"Ward 2",-2.38]]
	if wet_sites:
		cases.clear()
		for code in ["C04","F06"]:
			for room in raid.zone.survey.catalogue[code].decks[0].rooms:
				cases.append([code,0,room[0],-1.21 if code=="C04" else -1.65])
	for spec in cases:
		var b: Node3D = raid.zone.survey.catalogue[spec[0]]
		var deck: Dictionary = b.decks[spec[1]]
		for r in deck.rooms:
			if r[0]!=spec[2]:
				continue
			var xf := preload("res://tools/maps/whiteout/layouts.gd").room_frame(b,deck,r)
			var depth: float = r[4-int(r[5])]-r[2-int(r[5])]
			var start := xf*Vector3(0,.08,depth*.5+.9)
			player.global_position = start
			player.velocity = Vector3.ZERO
			player.dpm.state = DPMController.new(player,player.dpm.cfg).state
			player.intent_override = DPMIntent.new()
			for door in raid.zone.bulkheads:
				if door.get_parent()==b and door.label==r[0] and absf(door.position.y-deck.y)<.5:
					if not door.is_open or door.ajar:
						door.interact(player)
						for i in 55:
							await player.get_tree().physics_frame
					break
			var targets: Array[Vector3] = [xf.origin,xf*Vector3(0,0,spec[3]),xf.origin,start]
			routes += 1
			if await _follow(targets,false):
				push_error("Blocked aisle "+spec[2])
				errors += 1
	if routes!=(8 if wet_sites else 3):
		errors += 1
	player.condition.god_mode = initial
	print("ROOM WALK ",routes," round trips, ",distance," m, failures ",errors)
	return errors

func shafts(raid: Raid) -> int:
	map = raid.get_world_3d().navigation_map
	for sector in raid.zone.sectors:
		var deck: Dictionary = sector.decks[0]
		for r in deck.get("risers",[]):
			var way := float(r[2])
			var h := float(r[3])/float(r[4])
			var z := float(r[1])-way*.9
			var end := float(r[1])+way*(float(r[5])+.8)
			var x := float(r[0])
			var prev: Vector3 = sector.to_global(Vector3(x-1,0,z))
			for j in int(r[4]):
				for p: Vector3 in [Vector3(x-1,h*(j+.5),end),Vector3(x+1,h*(j+.5),end),Vector3(x+1,h*(j+1),z)]:
					var pos: Vector3 = sector.to_global(p)
					_connected(prev,pos,sector.name)
					prev = pos
				if j+1<int(r[4]):
					var pos: Vector3 = sector.to_global(Vector3(x-1,h*(j+1),z))
					_connected(prev,pos,sector.name)
					prev = pos
	print("SHAFTS ",routes," segments, failures ",errors)
	return errors

func navigate(raid: Raid) -> int:
	map = raid.get_world_3d().navigation_map
	var start := Vector3(21,88,184)
	var n := Time.get_ticks_msec()
	for b in raid.zone.get_children():
		if not b is MapBuilding:
			continue
		var base: Vector3 = b.global_position
		if b.level=="":
			base = b.to_global(Vector3(0,0,b.footprint.end.y+1.2))
		else:
			var entry: Vector3 = start
			if b.code in ["A00","A03"]:
				entry = raid.zone.get_node("A01").global_position
			if b.code=="C00":
				entry = raid.zone.get_node("C02").global_position
			_connected(entry,base,b.code)
		for deck in b.decks:
			for r in deck.rooms:
				var dest: Vector3 = b.to_global(Vector3((r[1]+r[3])*.5,deck.y,(r[2]+r[4])*.5))
				_connected(base,dest,b.code+" "+r[0])
	_connected(start,Vector3(-5,107,46),"Emergency egress")
	print("ROUTES ",routes," local navigation paths, failures ",errors," ms ",Time.get_ticks_msec()-n)
	return errors

func footways(raid: Raid) -> int:
	# Walk the authored lines directly, so a navigation detour cannot mask
	# a blocked flight. Reposition only at the beginning of each round trip.
	var terrain = raid.zone.terrain
	map = raid.get_world_3d().navigation_map
	player = raid.player
	var initial := player.condition.god_mode
	player.condition.god_mode = true
	for label in terrain.plan.walks:
		var line: Array[Vector3] = []
		for p in terrain.plan.walks[label]:
			line.append(terrain.ground(Vector2(p[0],p[1])))
		_connected(line.front(),line.back(),label)
		player.global_position = line.front()+Vector3.UP*.12
		player.velocity = Vector3.ZERO
		player.dpm.state = DPMController.new(player,player.dpm.cfg).state
		player.intent_override = DPMIntent.new()
		var targets := line.slice(1)
		line.reverse()
		targets.append_array(line.slice(1))
		if await _follow(targets,true):
			push_error("Blocked walk "+label)
			errors += 1
	player.condition.god_mode = initial
	print("FOOTWAYS ",routes," round trips, ",distance," m, failures ",errors)
	return errors

func surface(raid: Raid) -> int:
	map = raid.get_world_3d().navigation_map
	for ins in raid.zone.insertions:
		for e: ExtractionPoint in raid.zone.extractions:
			if e!=raid.zone.service_exit and e!=raid.zone.cable_exit:
				_connected(ins.pos,e.zone_pos(),ins.id+" to "+e.display_name,0,3.0)
	print("SURFACE ",routes," routes, failures ",errors)
	return errors

func _connected(a: Vector3, b: Vector3, label: String, limit := 24000, tolerance := 1.0) -> void:
	var q := NavigationPathQueryParameters3D.new()
	q.map = map
	q.start_position = a
	q.target_position = b
	q.path_search_max_polygons = limit
	var result := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q,result)
	routes += 1
	if result.path.is_empty() or result.path[-1].distance_to(b)>tolerance or result.path[0].distance_to(a)>1.0:
		errors += 1
		if errors<=32:
			push_error("%s %s to %s path stops at %s" % [label,a,b,result.path[-1] if result.path.size() else Vector3.INF])

func perimeter(raid: Raid) -> int:
	# Pick the lowest peak gradient in each of four stretches per side.
	# Start a run-up inside the scarp. Jump again on contact for mantle.
	var field = raid.zone.terrain
	player = raid.player
	var tree := player.get_tree()
	var attempts := 0
	var edge := 0.0
	var initial := player.condition.god_mode
	player.condition.god_mode = true
	var probe := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .34
	capsule.height = Player.STAND_H
	probe.shape = capsule
	probe.collision_mask = 1
	var space := player.get_world_3d().direct_space_state
	for out: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		for start in [-520,-260,0,260]:
			var low := INF
			var approach := Vector2.ZERO
			var limit := 0.0
			for u in range(start,start+260,4):
				var base := out.orthogonal()*u
				var peak := 0.0
				var rise := 0.0
				for r in range(556,592,2):
					var a: Vector3 = field.ground(base+out*r)
					var b: Vector3 = field.ground(base+out*(r+2))
					if b.y-a.y>rise:
						rise = b.y-a.y
						peak = r
				if rise<low:
					var point: Vector3 = field.ground(base+out*(peak-6.0))
					probe.transform = Transform3D(Basis.IDENTITY,point+Vector3.UP*(Player.STAND_H*.5+.24))
					if not space.intersect_shape(probe,1).is_empty():
						continue
					low = rise
					approach = base+out*(peak-6.0)
					limit = peak+3.0
			if low==INF:
				push_error("No clear approach for perimeter test")
				errors += 1
				continue
			player.stamina = player.max_stamina
			player.dpm.state = DPMController.new(player,player.dpm.cfg).state
			player.dpm.contact = field.get_parent().snow.contact(field.ground(approach))
			player.intent_override = DPMIntent.new()
			player.global_position = field.ground(approach)+Vector3.UP*.24
			player.velocity = Vector3.ZERO
			player._yaw = atan2(-out.x,-out.y)
			for step in 233:
				player.intent_override.move = Vector2.UP
				player.intent_override.sprint = true
				player.intent_override.jump_pressed = step in [62,104,150,199]
				await tree.physics_frame
				var p := player.global_position
				var where := out.dot(Vector2(p.x,p.z))
				edge = maxf(edge,where)
				if where>limit or player.dead:
					errors+=1
					push_error("Perimeter at %s reached %s limit %s dead %s" % [approach,p,limit,player.dead])
					break
			attempts += 1
	player.intent_override = DPMIntent.new()
	player.condition.god_mode = initial
	print("PERIMETER ",attempts," sprint and jump attempts, maximum outward position ",edge," failures ",errors)
	return errors

func maintenance(raid: Raid) -> int:
	var block := raid.zone.get_node("D01") as Node3D
	player = raid.player
	player.global_position = block.to_global(Vector3(33.63,.08,-9.27))
	player.velocity = Vector3.ZERO
	player.intent_override = DPMIntent.new()
	var targets: Array[Vector3] = []
	for p: Vector3 in [Vector3(33.63,0,-8.34),Vector3(33.63,3.5,-1.27),Vector3(35.63,3.5,-1.27),
			Vector3(35.63,7,-9.22),Vector3(33.35,7,-9.22),Vector3(33.35,7,19.74),Vector3(-33,7,19.74)]:
		targets.append(block.to_global(p))
	print("D01 header walk")
	return await _follow(targets,false)

func hydro_stairs(raid: Raid) -> int:
	var block := raid.zone.get_node("H05") as Node3D
	player = raid.player
	player.global_position = block.to_global(Vector3(0,.06,6.2))
	player.velocity = Vector3.ZERO
	player.intent_override = DPMIntent.new()
	var targets: Array[Vector3] = []
	for local: Vector3 in [Vector3(0,0,.83),Vector3(-8.73,0,.83),Vector3(-8.73,0,-.52),
			Vector3(-8.73,2,-4.31),Vector3(-6.73,2,-4.31),Vector3(-6.73,4,-.52),
			Vector3(-6.73,4,.83),Vector3(0,4,.83)]:
		targets.append(block.to_global(local))
	print("H05 control centre stair")
	return await _follow(targets,false)

func walk(raid: Raid) -> int:
	player = raid.player
	player.global_position = Vector3(21.5,88.15,184)
	player.velocity = Vector3.ZERO
	player.intent_override = DPMIntent.new()
	var targets: Array[Vector3] = [Vector3(14,88.12,184),Vector3(-8,88.12,184.96)]
	for level: String in ["B1-07","B2-07","B3-07"]:
		var section: Node3D = raid.zone.get_node(level)
		var leg := _stairs(section)
		leg.reverse()
		targets.append_array(leg)
		if level!="B3-07":
			targets.append(section.to_global(Vector3(-8,0,1)))
	targets.append_array([Vector3(0,56.12,184),Vector3(0,56.12,149.5),
		Vector3(-17.9,56.12,149.5),Vector3(-17.9,56.12,138),Vector3(-21.1,56.12,138),
		Vector3(-21.1,56.12,149.5),Vector3(-39,56.12,149.5),Vector3(-39,56.12,126.5),
		Vector3(-21.1,56.12,126.5),Vector3(-21.1,56.12,138),Vector3(-17.9,56.12,138),
		Vector3(-17.9,56.12,126.5),Vector3(0,56.12,126.5),Vector3(0,56.12,46),Vector3(-10,56.12,47)])
	for level: String in ["B3-01","B2-01","B1-01"]:
		targets.append_array(_stairs(raid.zone.get_node(level)))
	targets.append_array([Vector3(-5,107.12,46),Vector3(6.8,107,46)])
	return await _follow(targets,false)

func _follow(targets: Array[Vector3], outdoor: bool) -> int:
	var tree := player.get_tree()
	for idx in targets.size():
		var goal := targets[idx]
		var best := INF
		var stuck := 0
		while true:
			var p := player.global_position
			var delta := goal-p
			var flat := Vector2(delta.x,delta.z)
			if flat.length()<(.47 if outdoor else .19) and absf(delta.y)<(.9 if outdoor else .34):
				break
			if delta.length() < best-.035:
				stuck = 0
				best = delta.length()
			else:
				stuck += 1
			if stuck>110 or player.dead:
				print("DPM stop reason ", "dead" if player.dead else "blocked", " no progress ticks ",stuck)
				push_error("DPM stopped at %s for %d / %d %s after %d ticks" % [p,idx,targets.size(),goal,steps])
				player.intent_override.move = Vector2.ZERO
				return 1
			player._yaw = atan2(-flat.x,-flat.y)
			player.intent_override.move = Vector2.UP*clampf(flat.length()*1.9,.26,1)
			await tree.physics_frame
			steps += 1
			distance += player.global_position.distance_to(p)
		if idx%12==0:
			print("WALKED ",idx," ",player.global_position)
	player.intent_override.move = Vector2.ZERO
	print("DPM ",steps," ticks, ",distance," m, ",targets.size()," waypoints, exit ",player.global_position)
	return 0

func _route(dest: Vector3) -> int:
	var path := NavigationServer3D.map_get_path(map,player.global_position,dest,true)
	if path.is_empty() or path[-1].distance_to(dest)>1.6:
		push_error("Missing path to %s" % dest)
		return 1
	var targets: Array[Vector3] = []
	targets.assign(path)
	return await _follow(targets,true)

func haul(raid: Raid) -> int:
	# Travel under player control all the way. Only the choice of a stocked
	# cabinet and the inventory transfer bypass the usual on-screen UI.
	map = raid.get_world_3d().navigation_map
	player = raid.player
	player.intent_override = DPMIntent.new()
	var tree := player.get_tree()
	print("HAUL start ",player.global_position," climate ",raid.conditions.weather)
	var shop: Node3D = raid.zone.get_node("G02")
	var door
	var loot: LootContainer
	var near := INF
	for c: LootContainer in raid.zone.containers:
		if c.get_parent()!=shop or c.locked or c.grid.is_empty():
			continue
		print("SHOP ",c.label," ",c.global_position," stacks ",c.grid.stacks().size()," searched ",c.searched)
		for d in raid.zone.bulkheads:
			if d.get_parent()!=shop or d.locked or not c.label.begins_with(d.label+" / "):
				continue
			var cost := player.global_position.distance_to(d.global_position)
			if cost<near:
				door = d
				loot = c
				near = cost
	if not loot:
		push_error("No suitable search in the workshop")
		return 1
	var approach: Vector3 = door.to_global(Vector3(door.width*.5,.08,-door.inside*1.2))
	if await _route(shop.to_global(Vector3(0,.08,shop.footprint.end.y+1.7))) or await _route(approach):
		return 1
	if not door.is_open or door.ajar:
		door.interact(player)
		for i in 55:
			await tree.physics_frame
	# Walk beyond the swinging leaf before turning toward a side wall.
	# Allow for the controller radius and its .47 m waypoint tolerance.
	var inside: Vector3 = door.to_global(Vector3(door.width*.5,.08,door.inside*(door.width+.9)))
	var target := loot.global_position
	var search := target.move_toward(inside,.93)
	if await _route(inside) or await _route(search):
		return 1
	if player.global_position.distance_to(target)>1.55:
		var reach: Array[Vector3] = [target.move_toward(player.global_position,1.34)]
		if await _follow(reach,false):
			return 1
	if player.global_position.distance_to(target)>1.65:
		push_error("Could not reach "+loot.label)
		return 1
	print("HAUL before player hold ",loot.grid.stacks().size()," searched ",loot.searched,
		" director transfers ",raid.scav_director.stats.loot_moved if raid.scav_director else 0)
	loot.on_hold_start(player)
	for i in ceili(loot.get_interact_time(player)*60):
		loot.on_hold_tick(player,1.0/60.0)
		await tree.physics_frame
	loot.interact(player)
	var recovered := ""
	print("HAUL reached ",loot.label," stacks remaining ",loot.grid.stacks().size()," searched ",loot.searched)
	for stack: ItemStack in loot.grid.stacks():
		if player.loadout.add_auto(stack):
			loot.grid.remove(stack)
			recovered = stack.id
			break
	print("HAUL ",loot.label," ",recovered," at ",player.global_position)
	if recovered=="" or await _route(inside) or await _route(approach):
		return 1
	for e: ExtractionPoint in raid.zone.extractions:
		if e.display_name!="Lower Mountain Road":
			continue
		if await _route(e.zone_pos()) or not e.player_in_zone(player):
			return 1
		for i in ceili(e.call_time*60):
			await tree.physics_frame
		e.interact(player)
		for i in ceili(e.countdown*60)+30:
			await tree.physics_frame
		if raid.has_meta("result") and raid.get_meta("result").outcome=="extracted":
			Profile.apply_raid_result(raid.get_meta("result"))
			var count := Profile.loadout.count_item(recovered)
			print("HAUL extracted via ",e.display_name," in ",raid.elapsed," seconds, retained ",recovered," x ",count)
			if count>0 and loot.searched:
				return 0
	push_error("Departure failed")
	return 1

func _stairs(block: Node3D) -> Array[Vector3]:
	var s: Array = block.decks[0].risers[0]
	var points: Array[Vector3] = []
	var h := float(s[3])/float(s[4])
	for i in int(s[4]):
		for p: Vector3 in [Vector3(-10,h*i,1.02),Vector3(-10,h*(i+.5),5.8),
				Vector3(-8,h*(i+.5),5.8),Vector3(-8,h*(i+1),1.02)]:
			points.append(block.to_global(p))
	return points
