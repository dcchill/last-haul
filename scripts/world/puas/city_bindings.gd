extends RefCounted
## An offline world-oriented chart and one PEDS bundle per property. The
## register publishes only the files for its own surveyed, reachable rooms.
const Access := preload("city_access.gd")
const Layout := preload("runtime.gd")
const District := preload("city_zone.gd")
const Detail := preload("detail.gd")
const Chart := preload("field_plan.gd")
const Allocation := preload("res://scripts/world/environmental_loot.gd")
const BAKED := "res://assets/puas/downtown/baked"
const PEDS := "res://addons/peds/examples/puas_city_%s.res"
const ZONE_ID := "puas_downtown"


static func _sector(plan: Dictionary, floor_id: String) -> String:
	return plan.id if floor_id == plan.floors[0].id else plan.id + "/" + floor_id


static func _charts(plan: Dictionary) -> Array:
	var sheets := []
	for level: Dictionary in plan.floors:
		if not plan.rooms.any(func(room): return room.floor == level.id and room.reachable):
			continue
		var ground: bool = level.id == plan.floors[0].id
		var title: String = level.get("title","Ground" if ground else str(level.id).capitalize())
		var stem: String = plan.id if ground else plan.id + "_floor_" + level.id
		var volume: Dictionary = plan.volumes.filter(func(v): return v.id == level.id).front()
		sheets.append({"floor":level.id,"rect":Layout.rect(volume.rect),"title":plan.title + " / " + title, "key":"plan/" + stem,
			"path":BAKED.path_join(stem + "_plan.res")})
	return sheets


static func signature(plan: Dictionary) -> String:
	return JSON.stringify(plan).sha256_text()


## MapScreen expects a north-up texture. Scan-convert each rotated polygon
## once, at bake time, so even oblique windows and narrow jambs line up in GPS.
static func _paint(image: Image, bounds: Rect2, polygon: PackedVector2Array, color: Color) -> void:
	var points := polygon.duplicate()
	var scale := Vector2(image.get_size()) / bounds.size
	var low := image.get_height()
	var high := 0
	for i in points.size():
		points[i] = (points[i] - bounds.position) * scale
		low = mini(low, floori(points[i].y))
		high = maxi(high, ceili(points[i].y))
	for y in range(maxi(0,low), mini(image.get_height(), high)):
		var left := image.get_width()
		var right := 0
		for i in points.size():
			var a := points[i-1]
			var b := points[i]
			if (a.y > y+.5) == (b.y > y+.5):
				continue
			var x := roundi(lerpf(a.x,b.x,inverse_lerp(a.y,b.y,y+.5)))
			left = mini(left,x)
			right = maxi(right,x)
		if left < right:
			image.fill_rect(Rect2i(left,y,right-left,1), color)


static func _bake_plan(host: Node3D, plan: Dictionary, sheet: Dictionary, placement := Transform3D.IDENTITY) -> bool:
	var xf := host.global_transform
	var bounds := Zone.flat_rect(xf, sheet.rect)
	var scale := minf(Chart.SCALE, 1536.0 / maxf(bounds.size.x, bounds.size.y))
	var size := Vector2i((bounds.size * scale).ceil())
	var image := Image.create_empty(size.x,size.y,false,Image.FORMAT_RGB8)
	image.fill(Color("142526"))
	var footprint := District.perimeter(plan)
	for i in footprint.size():
		var point := placement * Vector3(footprint[i].x,0,footprint[i].y)
		footprint[i] = Vector2(point.x,point.z)
	if sheet.rect != Layout.footprint(plan):
		var local := Geometry2D.intersect_polygons(footprint,District.outline(xf, sheet.rect))
		if local.size() != 1:
			return false
		footprint = local[0]
	_paint(image, bounds, footprint, Chart.WALL)
	var inside := Geometry2D.offset_polygon(footprint,-.30)
	if inside.size() != 1:
		return false
	var surveyed := {"exterior":true}
	for room: Dictionary in plan.rooms:
		if not room.reachable or room.floor != sheet.floor:
			continue
		surveyed[room.id] = true
		var wall := District.outline(xf, Layout.rect(room.rect))
		for area in Geometry2D.intersect_polygons(inside[0],wall):
			_paint(image, bounds, area, Chart.ROOM)
	for portal: Dictionary in plan.openings:
		if portal.floor != sheet.floor or portal.a not in surveyed or portal.b not in surveyed or portal.state == "sealed":
			continue
		var glass: bool = portal.kind in ["window","shopfront"]
		var span := Vector2(portal.width, .12 if glass else .55)
		if portal.wall in ["east","west"]:
			span = Vector2(span.y,span.x)
		var frame := xf.translated_local(Layout.point(portal.at)).rotated_local(Vector3.UP,deg_to_rad(portal.get("angle",0.)))
		var cut := District.outline(frame, Rect2(-span*.5,span))
		for area in Geometry2D.intersect_polygons(footprint,cut):
			_paint(image, bounds, area, Color("9de4e8") if glass else Chart.PORTAL)
	for stair: Dictionary in plan.get("stairs",[]):
		if stair.state != "open" or sheet.floor not in stair.floors:
			continue
		var well := Layout.rect(stair.rect)
		var flights: Array[Rect2] = [well]
		if stair.travel == "return":
			for area in Geometry2D.intersect_polygons(footprint,District.outline(xf,well)):
				_paint(image,bounds,area,Chart.ROOM)
			flights.clear()
			for j in range(1,stair.ascent.size()):
				var a := Layout.point(stair.ascent[j-1])
				var b := Layout.point(stair.ascent[j])
				if is_equal_approx(a.y,b.y):
					continue
				var width := well.size.x*.5-.12
				flights.append(Rect2(a.x-width*.5,minf(a.z,b.z),width,absf(a.z-b.z)))
		for run in flights:
			var along_x := run.size.x > run.size.y
			var pitch := Vector2(run.size.x/12.,0) if along_x else Vector2(0,run.size.y/12.)
			var stripe := Vector2(.05,run.size.y) if along_x else Vector2(run.size.x,.05)
			for i in range(1,12):
				var band := Rect2(run.position + pitch*i,stripe)
				for area in Geometry2D.intersect_polygons(footprint,District.outline(xf,band)):
					_paint(image, bounds, area, Chart.PORTAL)
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	texture.set_meta("puas_plan", signature(plan))
	return ResourceSaver.save(texture, sheet.path, ResourceSaver.FLAG_COMPRESS) == OK


static func bake(host: Node3D, plan: Dictionary) -> bool:
	var shell := host.get_node_or_null("Shell") as Node3D
	if not shell or not shell.transform.is_equal_approx(Transform3D.IDENTITY):
		return false
	var marks := Detail._context(shell, plan)
	for level: Dictionary in plan.floors:
		if level.y == 0:
			continue
		for room: Dictionary in plan.rooms:
			if room.reachable and room.floor == level.id:
				marks.get_node(room.id).position.y = level.y
	for portal: Dictionary in plan.openings:
		if portal.has("angle"):
			marks.get_node(portal.id).rotation_degrees.y = portal.angle
	var compiler := Detail.Compiler.new()
	# Public halls have the cleaning and footfall profile of the commercial
	# preset. Keep the civic use in the plan and its validation signature.
	var usage: String = plan.get("usage","commercial")
	if usage == "civic":
		usage = "commercial"
	var bundle := compiler.bake(shell, {"map":ZONE_ID, "seed":int(plan.seed), "climate":"woodlands",
		"usage":usage, "condition":"maintained", "grade":-.03, "budget":0})
	marks.free()
	if compiler.report.errors or compiler.report.skipped:
		push_error("PEDS compilation failed " + str(compiler.report))
		return false
	bundle.set_meta("puas_plan", signature(plan))
	if not Detail.Bundle.save(PEDS % plan.id, bundle, compiler.report):
		return false
	if plan.fixtures.any(func(f): return f.id == "till" or f.has("terminal")):
		for sheet: Dictionary in _charts(plan):
			if not _bake_plan(host,plan,sheet):
				return false
	return true


static func wear(host: Node3D, plan: Dictionary, raid: Raid, tier: int) -> bool:
	if tier <= 0:
		return true
	var shell := host.get_node_or_null("Shell") as Node3D
	var path := PEDS % plan.id
	if not shell or not Detail.Bundle.matches_manifest(path):
		return false
	var bundle := Detail.Bundle.read(path)
	if not bundle or bundle.get_meta("puas_plan","") != signature(plan):
		return false
	if host.has_meta("vacancy"):
		bundle = preload("city_history.gd").weather(bundle,host.get_meta("vacancy"),plan)
	var receiver := Detail.Receiver.new()
	receiver.name = "Wear_" + plan.id
	raid.zone.add_child(receiver)
	if not receiver.install(shell,bundle,tier,raid.thermal) or receiver.warnings or receiver.materials.is_empty():
		push_error("PEDS binding failed " + str(receiver.warnings))
		receiver.rollback()
		receiver.queue_free()
		return false
	# The static wall bodies are siblings of Shell. Point the PEDS impact
	# lookup at this parcel's own mesh targets, without moving colliders
	# or routing plates, doors, fixtures or pavement through the shell.
	var masonry := host.get_node_or_null("Solid_concrete") as StaticBody3D
	if not masonry or not receiver.receivers.has(shell):
		receiver.rollback()
		receiver.queue_free()
		return false
	receiver.receivers[masonry] = receiver.receivers[shell]
	raid.ballistics.surface_impact.connect(receiver.impact)
	return true


static func station(host: Node3D, plan: Dictionary, zone_id := ZONE_ID, chart_dir := "") -> bool:
	for fixture: Dictionary in plan.fixtures:
		if not Access.is_terminal(fixture):
			continue
		var rooms: Array = plan.rooms.filter(func(r): return r.id == fixture.room and r.reachable)
		if rooms.size() != 1:
			return false
		var desk := preload("res://scripts/field_os/station.gd").new()
		desk.name = Access.node_name(fixture)
		desk.station_id = Access.terminal_label(plan,fixture)
		# A ground-floor Wi-Fi fix does not locate the player upstairs.
		desk.sector = _sector(plan, rooms[0].floor)
		desk.position = Access.screen(fixture)
		desk.powered = true
		desk.coverage_m = 2.35
		desk.positioning = true
		for sheet: Dictionary in _charts(plan):
			if chart_dir:
				sheet.path = chart_dir.path_join(sheet.path.get_file())
			var box := Zone.flat_rect(host.global_transform, sheet.rect)
			var texture := load(sheet.path) as Texture2D
			if not texture or texture.get_meta("puas_plan","") != signature(plan):
				desk.free()
				return false
			desk.catalog[sheet.key] = {"title":sheet.title, "type":"floorplan", "floor":sheet.floor,
				"sector":_sector(plan,sheet.floor), "zone":zone_id, "path":sheet.path, "mb":1, "seconds":2.,
				"bounds":[box.position.x,box.position.y,box.size.x,box.size.y]}
		desk.catalog["software/plans"] = {"type":"software","title":"Plan reader",
			"app":"Plan reader","mb":9,"seconds":3.}
		host.add_child(desk)
	return true


## Each approved source consumes one table roll, independently of how many
## compartments the joinery supplies or the order in which lots become visible.
static func allocation(host: Node3D, plan: Dictionary) -> Dictionary:
	if host.has_meta("allocation") or not ItemDB.loot_tables.has(plan.loot_table):
		return {}
	var budget := {"name":plan.title, "furniture":[], "searches":[]}
	var fixtures := {}
	var physical := {}
	var ids := {}
	for node in host.find_children("*", "Node3D", true, false):
		if node.has_meta("fixture_id"):
			physical[node.get_meta("fixture_id")] = true
	for fixture: Dictionary in plan.fixtures:
		fixtures[fixture.id] = budget.furniture.size()
		budget.furniture.append([fixture.kind, fixture.at[0], fixture.at[2], fixture.yaw])
	for socket: Dictionary in plan.searches:
		if socket.id in ids or socket.fixture not in fixtures or socket.fixture not in physical:
			return {}
		ids[socket.id] = true
		var s := socket.duplicate()
		s.index = fixtures[s.fixture]
		var source: Dictionary = plan.fixtures[s.index]
		if source.kind != s.kind or source.room != s.room or source.yaw != s.yaw or s.role == "surface":
			return {}
		budget.searches.append(s)
	if not Allocation.valid_plan(budget):
		return {}
	return budget


static func storage(host: Node3D, plan: Dictionary, zone: Zone) -> bool:
	if plan.searches.is_empty():
		return true
	var budget := allocation(host,plan)
	if budget.is_empty():
		return false
	var base := zone.containers.size()
	var shared := zone.rng
	zone.rng = RandomNumberGenerator.new()
	zone.rng.seed = int(plan.seed)
	Allocation.install(zone,host,budget,plan.loot_table)
	zone.rng = shared
	if zone.containers.size() - base != plan.searches.size():
		return false
	for i in plan.searches.size():
		var box: LootContainer = zone.containers[base+i]
		var id: String = plan.searches[i].id
		box.name = "Storage_" + id
		box.set_meta("search_id", plan.id + "/" + id)
		var local: Vector3 = box.get_meta("stand")
		local.y = zone.lots[plan.id].rooms[plan.searches[i].room].position.y
		box.set_meta("stand", host.to_global(local))
	return true


## The opaque concrete solids already break at every aperture. Occlusion
## uses a smaller rectangle inside each large wall or slab. Ignore glass,
## movable leaves, railings and angled ramps, regardless of their length.
static func screens(host: Node3D) -> void:
	var body := host.get_node_or_null("Solid_concrete") as StaticBody3D
	if not body:
		return
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	for shape: CollisionShape3D in body.get_children():
		if shape.disabled or not shape.shape is BoxShape3D or not shape.basis.y.is_equal_approx(Vector3.UP):
			continue
		var size: Vector3 = shape.shape.size
		var thin := size.min_axis_index()
		var u := (thin+1)%3
		var v := (thin+2)%3
		if size[thin] < .12 or size[thin] > .6 or size[u]*size[v] < 3. or minf(size[u],size[v]) < .55:
			continue
		var dx := shape.basis[u]*(size[u]*.5-.075)
		var dy := shape.basis[v]*(size[v]*.5-.075)
		var n := points.size()
		for offset in [-dx-dy,dx-dy,dx+dy,-dx+dy]:
			points.append(shape.position+offset)
		indices.append_array([n,n+1,n+2,n,n+2,n+3])
	if points.is_empty():
		return
	var volume := ArrayOccluder3D.new()
	volume.set_arrays(points,indices)
	var screen := OccluderInstance3D.new()
	screen.name = "Masonry"
	screen.occluder = volume
	body.add_child(screen)
