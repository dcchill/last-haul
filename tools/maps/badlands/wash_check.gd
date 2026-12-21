extends Node
## Check actual walkable surfaces in an isolated raid. Keep the AI path
## graph and weather roll intact. No teleport-based claims of player travel.
const Wash := preload("res://scripts/world/badlands/washes.gd")
const Pool := preload("res://scripts/world/badlands/wash_pool.gd")
var failures := 0
var checks := 0
var raid: Raid
var space: PhysicsDirectSpaceState3D

func _ready() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _run() -> void:
	Profile.save_path = "user://river_bend_wash_check.json"
	Profile.new_profile()
	raid = Raid.new()
	raid.headless_test = true
	var cond := Raid.roll_conditions(1,[],"badlands")
	cond.merge({"insertion":"ellis_apron","weather":"clear","population":"none"},true)
	raid.setup(cond)
	add_child(raid)
	var start := Time.get_ticks_msec()
	while not raid.started and Time.get_ticks_msec()-start<180000:
		await get_tree().process_frame
	if not raid.started:
		get_tree().quit(2)
		return
	var z = raid.zone
	var w: Wash = z.washes
	space = raid.get_world_3d().direct_space_state
	check(is_equal_approx(w.stage,.3),"first raid reaches high water")
	check(Wash.stage_for({"seed":4})==0.,"dry drainage")
	check(Wash.stage_for({"seed":1})==.155,"normal drainage")
	check(Wash.stage_for({"seed":3,"weather":"fog"})==.12,"drying front")
	check(w.survey.pans.size()==8,"surveyed pans")
	check(z.map_data.shapes.size()==2 and z.map_data.pois.size()==14,"FIELD OS layers")
	check(z.ambience_track_at(Vector3(1232,42,1304))=="water_drips","shelter ambience")
	check(z.ambience_track_at(Vector3(-1319,8,-912))=="birds","willow ambience")
	check(z.ambience_track_at(Vector3(1,0,1))=="","quiet plain")
	print("DEPLOYMENT stage ",w.stage," registries ",z.containers.size()," nav ",raid.nav_polygon_count())
	await get_tree().physics_frame
	for site: Dictionary in w.survey.pans:
		var pool := w.get_node(site.name) as Pool
		check(pool!=null and pool in raid.thermal.bodies,"thermal registration "+site.name)
		if not pool:
			continue
		var floor_pos := pool.position-Vector3.UP*w.stage
		check(absf(WaterBody.submersion(get_tree(),floor_pos)-w.stage)<.001,"wet bed "+site.name)
		check(is_nan(pool.level_at(floor_pos-Vector3.UP)),"below bed "+site.name)
		check(is_nan(pool.level_at(floor_pos+Vector3.RIGHT*25.)),"outside catchment "+site.name)
		check(not WaterBody.too_deep(raid.get_world_3d(),get_tree(),floor_pos),"walkable pan "+site.name)
		var wet := 0
		var dry := 0
		for iz in range(-20,21,2):
			for ix in range(-20,21,2):
				var p := floor_pos+Vector3(ix,0,iz)
				var elevation := pool.level_at(p+Vector3.UP)
				if is_nan(elevation):
					dry += 1
					continue
				wet += 1
				var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.4,p-Vector3.UP*.4,1))
				check(not ground.is_empty() and elevation>ground.position.y-.002 and elevation-ground.position.y<WaterBody.WADE_LIMIT,"wet shoreline "+site.name+" "+str(p))
		print("PAN ",site.name," wet ",wet," dry ",dry)
		check(wet>0 and dry>0,"finite shoreline "+site.name)
	z.set_physics_process(false)
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.81
	capsule.radius = .34
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.collision_mask = 1
	probe.shape = capsule
	for site: Dictionary in w.survey.pans:
		var pool := w.get_node(site.name) as Pool
		var at := pool.position-Vector3.UP*w.stage
		z.land.focus(at)
		await get_tree().physics_frame
		await get_tree().physics_frame
		probe.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*1.08)
		check(space.intersect_shape(probe,1).is_empty(),"basin capsule "+site.name)
		for amount: float in [.12,.155]:
			var lower := Pool.new()
			lower.fill(site,amount,null)
			check(absf(lower.level_at(at)-at.y-amount)<.001,"lower stage "+site.name)
			lower.free()
	var poles := PackedVector3Array()
	for spec: Array in w.survey.feeder:
		poles.append(Vector3(spec[0],spec[1],spec[2]))
	z.land.focus_group(poles)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var least := INF
	for i in poles.size():
		var a := poles[i]
		var post := space.intersect_ray(PhysicsRayQueryParameters3D.create(a+Vector3.UP*12.,a+Vector3.UP*9.,1))
		check(not post.is_empty() and post.collider.get_meta("surface","")=="wood","pole "+str(i))
		if i==0:
			continue
		var b := poles[i-1]
		# Clearance under the lower pair at maximum sag on the centreline.
		var low := a.lerp(b,.5)+Vector3.UP*(10.358-.028*a.distance_to(b))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(low,low-Vector3.UP*18.,1))
		check(not hit.is_empty() and low.y-hit.position.y>5.,"span "+str(i))
		if not hit.is_empty():
			least = minf(least,low.y-hit.position.y)
	print("LINE posts ",poles.size()," minimum midspan clearance ",least)
	for key in w.survey.paths:
		var path: Array = w.survey.paths[key]
		var eyes := PackedVector3Array()
		for i in range(0,path.size(),40):
			eyes.append(Vector3(path[i][0],path[i][1],path[i][2]))
		z.land.focus_group(eyes)
		await get_tree().physics_frame
		await get_tree().physics_frame
		for coord: Array in path:
			var p := Vector3(coord[0],coord[1],coord[2])
			probe.transform = Transform3D(Basis.IDENTITY,p+Vector3.UP*1.08)
			var obstacles := space.intersect_shape(probe,1)
			check(obstacles.is_empty(),key+" clearance "+str(p)+(" "+str(obstacles[0].collider.get_path()) if obstacles else ""))
			var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.16,p-Vector3.UP*.16,1))
			check(not ground.is_empty() and absf(p.y-ground.position.y)<.03,key+" bed "+str(p))
		var center := Vector3(176,26,264) if key=="window" else Vector3(1232,42,1304)
		var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(center+Vector3.UP*24,center,1))
		check(not roof.is_empty() and roof.position.y-center.y>3.,key+" overhead")
		print("PASSAGE ",key," sampled ",path.size()," roof ",roof.get("position"))
	if OS.get_cmdline_user_args().has("walk"):
		z.set_physics_process(true)
		for key: String in w.survey.paths:
			await _round_trip(key,w.survey.paths[key])
	print("WASH ",checks," checks, ",failures," failures")
	get_tree().quit(1 if failures else 0)


func _round_trip(key: String,path: Array) -> void:
	# Place once at the start of each independent footpath. Use the raid
	# controller and streamed collisions in both directions from there.
	var player := raid.player
	player.intent_override = DPMIntent.new()
	var first: Array = path.front()
	player.global_position = Vector3(first[0],first[1]+.28,first[2])
	player.velocity = Vector3.ZERO
	raid.zone.land.focus(player.global_position)
	for frame in 25:
		await get_tree().physics_frame
	check(player.is_on_floor(),key+" grounded at start")
	var route := path.duplicate()
	for leg in 2:
		var travelled := 0.
		for point: Array in route.slice(1):
			var target := Vector2(point[0],point[2])
			var reached := false
			for frame in 240:
				var pos := Vector2(player.position.x,player.position.z)
				var toward := target-pos
				if toward.length()<.49:
					reached = true
					break
				player._yaw = atan2(-toward.x,-toward.y)
				player.intent_override.move = Vector2(0,-1)
				await get_tree().physics_frame
				travelled += pos.distance_to(Vector2(player.position.x,player.position.z))
			if not reached:
				player.intent_override.move = Vector2.ZERO
				check(false,"%s walk blocked at %s going to %s" % [key,player.position,target])
				return
		player.intent_override.move = Vector2.ZERO
		for frame in 18:
			await get_tree().physics_frame
		var last: Array = route.back()
		check(player.is_on_floor() and player.global_position.distance_to(
			Vector3(last[0],last[1],last[2]))<1.,key+" grounded at end of leg "+str(leg))
		print("WALK ",key," leg ",leg," distance ",snappedf(travelled,.1)," arrival ",player.position)
		route.reverse()
