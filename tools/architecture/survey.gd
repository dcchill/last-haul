extends Node3D
## Build the actual scene, including frozen zones. Isolate profile and seed.
const REPORT := "res://Documentation/Architecture/"
const COVE := preload("res://scripts/world/terrain/cove_building.gd")
var zone: Zone
var args := OS.get_cmdline_user_args()
var seen := {}
var errors := 0
var probes := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	Profile.save_path = "user://architecture_review.json"
	Profile.new_profile()
	if args.has("photos"):
		get_window().position = Vector2i(-5000,-5000)
		get_window().size = Vector2i(1280,720)
		Game.settings.merge(Graphics.PRESETS.High,true)
		Game.settings.show_fps = false
		Graphics.apply(get_tree())
		ScreenFx.apply()
	var dir := REPORT + args[0] + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var order: Array = Raid.ZONE_IDS.duplicate()
	order.erase("everglades")
	order.append("everglades")
	for id: String in order:
		if args.size()>1 and not args.has(id):
			continue
		var started := Time.get_ticks_msec()
		var cond := Raid.roll_conditions(1,[],id)
		cond.time = "day"
		cond.weather = "clear"
		cond.climate.start_hour = 9.7
		var rng := RandomNumberGenerator.new()
		rng.seed = cond.seed
		zone = Raid.make_zone(id)
		add_child(zone)
		var authored := {}
		for piece in zone.find_children("*","Node3D",true,false):
			if piece is MapRoom and piece.building():
				var owner_ := str(zone.get_path_to(piece.building()))
				if not authored.has(owner_):
					authored[owner_] = []
				authored[owner_].append(piece.recipe)
		zone.build(rng,cond)
		preload("res://scripts/lore/fieldwork.gd").dress(zone,id)
		var ms := Time.get_ticks_msec()-started
		await get_tree().physics_frame
		await get_tree().physics_frame
		seen.clear()
		probes = 0
		var buildings := {}
		var report := {"scene":Raid.zone_scene_path(id),"seed":cond.seed,"buildings":buildings,
			"active":Raid.is_zone_active(id),"exits":zone.extractions.size(),"starts":zone.insertions.size(),
			"searches":zone.containers.size(),"loose":0,"items":{},"exterior":[]}
		for node in zone.find_children("*","Node3D",true,false):
			if node is MapBuilding:
				var key := str(zone.get_path_to(node))
				var rooms := []
				if id=="badlands":
					for r in node.layout.get("rooms",[]):
						rooms.append(r[0])
				elif id=="whiteout" and "decks" in node:
					for deck in node.decks:
						for room in deck.rooms:
							rooms.append(room[0])
				else:
					rooms = authored.get(key,[])
				buildings[key] = _record(node,node.map_title,rooms,"ruin" if node.ruin else "built")
			elif node is COVE:
				buildings[str(zone.get_path_to(node))] = _record(node,node.title,[],"open" if node.opened else "ruin" if node.ruin else "sealed")
		if id=="woodlands":
			for entry in zone.map_data.buildings:
				var name_: String = entry.name
				if name_.contains(" / "):
					continue
				if not buildings.values().any(func(b):return b.title==name_):
					buildings[name_] = {"title":name_,"at":str(entry.rect.get_center()),"access":"landmark",
						"rooms":[],"sources":[],"scene":"scripts/world/terrain/cove_plan.gd"}
		for box: LootContainer in zone.containers:
			_check_reach(box)
			var items := []
			for s: ItemStack in box.grid.stacks():
				_count(s,report.items)
				items.append([s.id,s.count])
			_sources(box,report).append([box.label,box.table_id,str(box.global_position.snapped(Vector3.ONE*.01)),items,box.locked])
		for li: LooseItem in get_tree().get_nodes_in_group("loose_items"):
			if zone.is_ancestor_of(li):
				_check_reach(li)
				report.loose += 1
				_count(li.stack,report.items)
				_sources(li,report).append(["surface",li.stack.id,str(li.global_position.snapped(Vector3.ONE*.01)),li.stack.count])
		report.probes = probes
		if args[0] in ["evening","night"]:
			var reference: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REPORT+"after/"+id+".json"))
			# JSON numbers deserialize as floats, runtime stacks use ints.
			var mismatch: bool = report.items.size()!=reference.items.size()
			for key: String in report.items:
				if report.items[key]!=int(reference.items.get(key,-1)):
					mismatch = true
			if mismatch or report.searches!=int(reference.searches):
				push_error("Weather capture changed the seed budget "+id)
				errors += 1
		else:
			var f := FileAccess.open(dir+id+".json",FileAccess.WRITE)
			f.store_string(JSON.stringify(report,"\t")+"\n")
			f.close()
		print("SURVEY ",id," buildings ",buildings.size()," containers ",report.searches," loose ",report.loose," stacks ",seen.size()," build_ms ",ms)
		if args.has("photos"):
			await _frames(id,dir)
		zone.free()
		await get_tree().process_frame
	get_tree().quit(1 if errors else 0)

func _record(b: Node3D,title: String,rooms: Array,access: String) -> Dictionary:
	return {"title":title if title else str(b.name),"at":str(b.global_position.snapped(Vector3.ONE*.01)),
		"rooms":rooms,"access":access,"sources":[],"scene":b.scene_file_path if b.scene_file_path else b.get_script().resource_path,
		"detail":b.get_meta("property_detail",[]),"supports":b.storage_locations.size() if b is COVE else 0}

func _count(s: ItemStack,items: Dictionary) -> void:
	if seen.has(s.uid):
		push_error("Shared item identity "+str(s.uid))
		errors += 1
	seen[s.uid] = true
	items[s.id] = items.get(s.id,0)+s.count

func _sources(n: Node,report: Dictionary) -> Array:
	var parent := n.get_parent()
	while parent!=zone:
		if parent is MapBuilding or parent is COVE:
			return report.buildings[str(zone.get_path_to(parent))].sources
		parent = parent.get_parent()
	return report.exterior

func _check_reach(n: Node3D) -> void:
	if not n.has_meta("stand"):
		return
	var spot: Vector3 = n.get_parent().to_global(n.get_meta("stand"))
	var point := preload("res://scripts/field_os/spatial_inventory.gd").source_point(n)
	var space := zone.get_world_3d().direct_space_state
	var eye := spot + Vector3.UP*1.57
	var ray := PhysicsRayQueryParameters3D.create(eye,point,DPMEnv.WORLD_AND_DOORS)
	ray.hit_from_inside = true
	var hit := space.intersect_ray(ray)
	var sight: bool = hit.is_empty() or (hit.collider.has_meta("interactable") and hit.collider.get_meta("interactable")==n)
	ray.collision_mask |= 1<<4
	hit = space.intersect_ray(ray)
	var aim: bool = not hit.is_empty() and hit.collider.has_meta("interactable") and hit.collider.get_meta("interactable")==n
	if not aim or not sight or eye.distance_to(point)>2.2:
		print("OCCLUDED ",n.get_parent().name," ",n.get_meta("fixture","loose")," ",aim," ",sight," ",hit.collider.name if hit else "none")
		errors += 1
	probes += 1

const VIEWS := {
	"perimeter":["Neighborhood/Buildings/10 Birch Ct",[0,1.67,23,5,1.7,8],[2,1.62,15,2.71,1.38,12],[3,1.65,11,4,1.18,6]],
	"terminal":["Buildings/CollectorBarracks",[-13,1.67,-14,-2,1.62,0],[-6.2,1.67,-7.1,-5.7,1.36,-3.5],[-6,1.65,-2.62,-2,.97,.9]],
	"everglades":["Buildings/East/Family Cabin",[-11,1.76,-18,-2,1.48,0],[-7.2,1.67,-9.2,-5.8,1.45,-5.75],[-6,1.68,-4.4,-2.8,1.17,.4]],
	"eidolon":["Buildings/Eidolon HQ",[108,1.7,202,133,6,171],[124.8,1.68,174.5,123.77,1.47,171],[90,1.64,61,85,1.13,65]],
	"woodlands":["Settlements/Farmhouse",[7,1.72,18,0,2.7,2],[1,1.68,9.7,0,1.54,5.5],[0,1.64,-.4,-2.7,1.1,-4]],
	"whiteout":["F06",[12,1.72,29,0,2.55,3],[0,1.61,13,0,1.42,5],[0,1.66,0,6,1.04,3]],
}
func _frames(id: String,dir: String) -> void:
	if not VIEWS.has(id):
		return
	var view: Array = VIEWS[id]
	var building := zone.get_node(view[0]) as Node3D
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 8500
	cam.fov = 67
	cam.current = true
	var shots := {"approach":view[1],"door":view[2],"room":view[3]}
	if args.has("extended"):
		_extra(id,building,shots)
	var hour := 18.28 if args.has("evening") else 23. if args.has("night") else 9.7
	zone.light_for_hour(hour)
	for name_: String in shots:
		var r: Array = shots[name_]
		cam.position = building.to_global(Vector3(r[0],r[1],r[2]))
		cam.look_at(building.to_global(Vector3(r[3],r[4],r[5])))
		if id=="whiteout":
			zone.stream_at(cam.position,true)
		zone.grade.snap()
		for frame in 30:
			await RenderingServer.frame_post_draw
		var key: String = id+"_"+name_
		print("VIEW ",key," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		get_viewport().get_texture().get_image().save_jpg(dir+key+".jpg",.9)
	cam.free()

# All cameras are in the original building frame.
func _extra(id: String,b: Node3D,out: Dictionary) -> void:
	var lot: Rect2 = Rect2(-b.w,-b.d,2*b.w,2*b.d) if b is COVE else b.footprint
	var mid := lot.get_center()
	var a := lot.size.x*.5
	var d := lot.size.y*.5
	var side := -1. if id in ["terminal","everglades"] else 1.
	var top := 10. if id in ["woodlands","eidolon"] else 5.
	var space := maxf(a*1.4,9.)
	out.front = [mid.x,1.65,mid.y+side*(d+space),mid.x,top*.42,mid.y]
	out.rear = [mid.x-.46*a,1.69,mid.y-side*(d+space),mid.x,top*.43,mid.y-side*d]
	out.flank = [mid.x+a+maxf(4,d*.92),1.65,mid.y+d*.43,mid.x+a,top*.36,mid.y]
	out.roof = [mid.x-a*.76,top+maxf(11,a*1.36),mid.y+side*(d+a),mid.x,top*.24,mid.y]
	# The freight stacks sit right behind the barracks. Stay in the service
	# alley. Keep the campus parapet inside the coastal fog's sight range.
	if id=="terminal":
		out.rear = [-8.,1.65,7.2,2.,1.8,3.5]
	if id=="eidolon":
		out.front = [129.,1.68,190.,135.,5.9,171.]
		out.rear = [99.,1.66,42.,117.,4.3,51.]
		out.flank = [70.,1.67,128.,79.,4.15,97.]
		out.roof = [92.,36.,189.,124.,7.,159.]
	print("FRAME ",id," ",lot)
	if id=="woodlands":
		out.parlor = [.51,1.63,1.04,-3.98,1.17,3.36]
		out.nursery = [.57,4.62,1.13,1.79,4.08,4.72]
		out.bed = [.21,4.65,-1.09,-3.26,4.13,-3.85]
		out.stairs = [2.11,1.57,3.07,4.36,2.46,-2.44]
	elif id=="whiteout":
		for deck in b.decks:
			for room in deck.rooms:
				var c := Vector2(room[1]+room[3],room[2]+room[4])*.5
				var shift := Vector2(0,(room[4]-room[2])*.28) if room[5]==0 else Vector2((room[3]-room[1])*.28,0)
				shift *= room[6]
				out[room[0].to_snake_case().replace(" ","_")] = [c.x+shift.x,deck.y+1.64,c.y+shift.y,c.x-.17*shift.y,deck.y+1.12,c.y-.72*shift.y]
	else:
		for room in zone.interior_rooms:
			if room.building!=("S0_1_1" if id=="eidolon" else str(b.name)):
				continue
			var xf: Transform3D = b.global_transform.affine_inverse()*zone.global_transform*room.xform
			if id=="eidolon" and xf.origin.y<-.5:
				continue
			var s: Vector2 = room.rect.size
			var shift := Vector3(s.x*.305,0,s.y*.102) if s.x>s.y else Vector3(s.x*.102,0,s.y*.305)
			var f: Vector3 = xf*(Vector3.UP*1.62+shift)
			var to: Vector3 = xf*(Vector3.UP*1.14-shift*.65)
			if id=="everglades" and room.recipe=="bath":
				f = Vector3(-.49,1.63,2.39)
				to = Vector3(-.94,1.06,5.18)
			out[room.recipe+"_"+str(out.size())] = [f.x,f.y,f.z,to.x,to.y,to.z]
