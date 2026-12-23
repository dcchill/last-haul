extends "res://tools/architecture/survey.gd"
## Survey the low country from the dry side of the waterline. Vectors are
## world X,Z then aim X,Z,Y. Keep the older Blackwater stations in the set.
const Coast := preload("res://tools/maps/everglades/review.gd")
const TRACK := {
	"south":[125.,339.,128.,311.,.7],
	"low_road":[126.1,339.,125.,335.,.05],
	"reed_margin":[132.,339.,150.,339.,1.15],
	"handrail":[32.,86.,54.,62.,.64],
	"east_trail":[16.,-71.,29.,-52.,.8],
	"freight":[-132.,-10.,-132.,-2.,1.2],
	"camp_lane":[-105.,-112.,-85.,-122.,.56],
	"north_wreck":[-297.,-158.,-301.,-156.,.83],
	"camp_truck":[-134.,-136.,-138.,-140.,.88],
	"junction":[-160.,-74.,-156.,-60.,1.2],
	"lake_pickup":[108.,254.,111.,261.,.89],
	"visitor":[-159.,141.,-155.,133.,.92],
	"supply":[-146.,141.,-153.,144.,.98],
	"west_arm":[-353.,134.,-340.,143.,.1],
	"cypress":[-345.,111.,-351.,105.,2.3],
	"cypress_foot":[-345.,111.,-342.,110.,.15],
	"south_lake":[-139.,322.,-125.,364.,.64],
	"east_lake":[63.,317.,25.,340.,.2],
	"creek":[-65.,309.,-53.,338.,.51],
	"mangrove":[-300.,351.,-269.,372.,.4],
	"causeway":[-103.,23.,-78.,55.,1.5],
	"narrows":[-13.,-70.,-20.,-53.,.33],
	"approach_90":[-309.,-167.,-248.,-126.,2.3],
	"grove_low":[-205.,141.,-204.,138.,.18],
	"island":[-68.,-62.,-61.,-70.,1.8]
}
const PILOT := ["rail","handrail","grove","grove_low","north_wreck","highway","bridge","fronds","bank","beach","marina","cypress","west_arm","east_trail","low_road","supply","trunk","reeds","roots"]
const BENCH := ["highway","grove","bridge","marina","west_arm","beach","supply","south"]
func _frames(_id: String,dir: String) -> void:
	var camera := Camera3D.new()
	camera.fov = 67.
	add_child(camera)
	camera.current = true
	zone.light_for_hour(22. if args.has("night") else 17.84 if args.has("dusk") else 9.7)
	if args.has("plain"):
		zone._env.adjustment_enabled = false
		zone._env.glow_enabled = false
	var shots := TRACK.duplicate()
	shots.merge(Coast.VIEWS)
	shots.merge(Coast.MARINE,true)
	if args.has("sites"):
		shots = _sites()
	print("FLEET ",zone.fleet.count)
	var frames := {}
	var marina := zone.get_node("Buildings/Northwest/Bait & Tackle Marina Store") as Node3D
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	for key: String in shots:
		if args.has("gates") and key not in ["north_wreck","supply","rail","bridge","handrail","camp_truck","highway","lake_pickup"]: continue
		if args.has("pilot") and key not in PILOT: continue
		if args.has("bench") and key not in BENCH: continue
		var v: Array = shots[key]
		var xf := marina.global_transform if key in ["marina","notices","store","office","desk","workshop"] else Transform3D.IDENTITY
		camera.position = xf * Vector3(v[0],v[5] if v.size()>5 else 1.65,v[1])
		var look := xf * Vector3(v[2],v[4],v[3])
		camera.look_at(look)
		zone.grade.snap()
		for i in (55 if key in BENCH and args.has("profile") else 12):
			await RenderingServer.frame_post_draw
		var record := {"eye": [camera.position.x,camera.position.y,camera.position.z],"target":[look.x,look.y,look.z]}
		if key in BENCH and args.has("profile"):
			var samples := PackedFloat32Array()
			var cpu := 0.
			var gpu := 0.
			for i in 100:
				var start := Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				samples.append((Time.get_ticks_usec()-start)/1000.)
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			samples.sort()
			record.merge({"median":samples[49],"p95":samples[94],"p99":samples[98],"max":samples[99],"cpu":cpu/100.,"gpu":gpu/100.,"calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)})
		frames[key] = record
		if get_viewport().get_texture().get_image().save_jpg(dir+key+".jpg",.94)!=OK: errors += 1
	var f := FileAccess.open(dir+"frames.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(frames,"  ",false))
	f.close()
	print("TIDE ",frames.size()," views ",errors," failures")
	camera.free()

func _sites() -> Dictionary:
	# Sample each named track on its longest straight. Then fit an eye
	# outside each vehicle, including the nine searchable installations.
	var sites := {}
	var space := zone.get_world_3d().direct_space_state
	const Layout := preload("res://tools/maps/everglades/layout.gd")
	for path in Layout.DIRT_ROADS:
		var start := Vector2.ZERO
		var finish := Vector2.ZERO
		for i in range(1,path.size()):
			var a := Layout.w(path[i-1][0],path[i-1][1])
			var b := Layout.w(path[i][0],path[i][1])
			if a.distance_to(b)>start.distance_to(finish):
				start = a
				finish = b
		# Three short approaches terminate inside building footprints.
		# Face them from the apron side and retain the original diagnostic.
		var p := start.lerp(finish,.17)
		sites["track_%02d"%(sites.size()+1)] = [p.x,p.y,finish.x,finish.y,.08]
	for key in ["track_10","track_14","track_19"]:
		var path: Array = Layout.DIRT_ROADS[int(key.right(2))-1]
		var first := Layout.w(path[0][0],path[0][1])
		var last := Layout.w(path[1][0],path[1][1])
		var center := first.lerp(last,.5)
		var score := -INF
		for i in 24:
			var d := Vector2.from_angle(i*TAU/24.)
			for step in [5.,9.,13.,18.,24.]:
				var at: Vector2 = center+d*step
				var eye := Vector3(at.x,1.65,at.y)
				var ground := PhysicsRayQueryParameters3D.create(eye+Vector3.UP*15.,eye-Vector3.UP*2.4,1)
				var surface := space.intersect_ray(ground)
				if surface.is_empty() or absf(surface.position.y)>.21:
					continue
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,Vector3(center.x,.65,center.y),1))
				var view: float = minf(step,eye.distance_to(hit.get("position",Vector3(center.x,.65,center.y))))-.56*step
				if view>score:
					sites[key+"_return"] = [at.x,at.y,center.x,center.y,.65]
					score = view
		if not sites.has(key+"_return"):
			errors += 1
	var original := Raid.make_zone("everglades")
	var n := 0
	var boxes := 0
	for piece in original.find_children("*","Node3D",true,false):
		if not (piece is MapProp or piece is MapContainer) or not zone.fleet.TYPES.has(piece.kind):
			continue
		n += 1
		if piece is MapContainer:
			boxes += 1
		var xf: Transform3D = original._rel_xform(piece)
		var key := "%02d_%s"%[n,piece.kind]+("_search" if piece is MapContainer else "")
		var box: AABB = Props.entry(piece.kind).mesh.get_aabb()
		var axis := Vector3(.61,0.,.79) if box.size.z>box.size.x else Vector3(-.79,0.,.61)
		var best := -INF
		for i in 8:
			var d := xf.basis*axis.rotated(Vector3.UP,i*PI*.25)
			var p := xf.origin+d.normalized()*(box.get_longest_axis_size()*1.24)
			var q := PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.5,p-Vector3.UP*.6,1)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or absf(hit.position.y)>.26:
				continue
			var eye: Vector3 = hit.position+Vector3.UP*1.65
			var target := xf.origin+Vector3.UP*box.size.y*.53
			var clear := 0.
			for y in [-.35,.12,.46]:
				var ray := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,target+Vector3.UP*y,1))
				clear += minf(1.,eye.distance_to(ray.get("position",target))/(eye.distance_to(target)-box.get_longest_axis_size()*.39))
			var score := clear-float(i)*.019
			if score>best:
				best = score
				sites[key] = [eye.x,eye.z,target.x,target.z,target.y,eye.y]
		if not sites.has(key):
			printerr("Unreachable ",key)
			errors += 1
	original.free()
	print("SITES ",n," of ",zone.fleet.count," searches ",boxes)
	if n!=zone.fleet.count or n!=28 or boxes!=9:
		errors += 1
	return sites
