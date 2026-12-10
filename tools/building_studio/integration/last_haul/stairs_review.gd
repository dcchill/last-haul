extends "review.gd"
const Geometry := preload("../../core/geometry.gd")
const Blueprint := preload("../../core/blueprint.gd")

func _ready() -> void:
	Profile.save_path = "user://building_studio_stairs_%d.json" % OS.get_process_id()
	Profile.new_profile()
	player = Player.new()
	player.setup(Profile.loadout,Profile.character)
	add_child(player)
	player.input_enabled = false
	player.intent_override = DPMIntent.new()
	_run.call_deferred()

func _run() -> void:
	for kind in ["straight_stair","l_stair","u_stair"]:
		await _flight(kind,-2.8,0)
	await _flight("straight_stair",0,1.4)
	await _flight("ladder",-2.8,0)
	await _native_export()
	await _native_ladder_export()
	check(true,"Stair controller harness completed")
	print("STAIR_GAME_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)

func _native_export() -> void:
	var evidence_path := "res://Documentation/development/Building Studio/evidence/phase04_gui.json"
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string(evidence_path))
	check(report is Dictionary and report.get("export",{}).get("ok",false),"Native multistory fixture exists")
	if not report is Dictionary or not report.get("export",{}).get("ok",false): return
	var scene: PackedScene = load(report.export.output.path_join("building.tscn"))
	check(scene!=null,"Load native multistory scene in game resource root")
	if scene==null: return
	building=scene.instantiate()
	add_child(building)
	check(building.get_script()==null,"Exported stair geometry has no Studio runtime script")
	await put(Vector3(-0.8,-2.75,0))
	check(await walk_to(Vector2(5.5,0),300),"Controller climbs native exported basement stair")
	check(absf(player.position.y)<0.12,"Native export upper landing height")
	await _stair_navigation(Vector3(-0.8,-2.8,0),Vector3(5.5,0,0),"native_export")
	check(await walk_to(Vector2(-0.8,0),300),"Controller descends native export")
	check(absf(player.position.y+2.8)<0.12,"Native export basement floor support")
	building.queue_free()
	await ticks(2)

func _flight(kind: String, lower: float, upper: float) -> void:
	var doc: Dictionary = Blueprint.new().load_file("res://tools/building_studio/library/blueprints/foundation_example.json").document
	for group in Blueprint.COLLECTIONS: doc[group]=[]
	doc.levels=[{"id":"lower","name":"Lower","elevation":lower,"height":upper-lower-0.15},
		{"id":"upper","name":"Upper","elevation":upper,"height":2.8}]
	var polygon := [[-3,-3],[10,-3],[10,7],[-3,7]]
	for level in ["lower","upper"]:
		var footprint: Array = [[0,-3],[10,-3],[10,7],[0,7]] if level=="upper" and upper-lower<2 else polygon
		doc.slabs.append({"id":level+"_floor","level_id":level,"polygon":footprint,"holes":[],"thickness":0.15})
	if upper-lower>=2:
		doc.ceilings.append({"id":"lower_ceiling","level_id":"lower","polygon":polygon,"holes":[],"thickness":0.1})
	doc.circulation=[{"id":"stairs","kind":kind,"from_level_id":"lower","to_level_id":"upper","slab_ids":["upper_floor"],
		"transform":{"position":[0,lower,0],"rotation_degrees":[0,0,0]},"parameters":{"width":1.4,"tread":0.3,"riser":0.18}}]
	var geometry := Geometry.new()
	var result := geometry.build(doc)
	check(result.ok,kind+" generates for game controller"+JSON.stringify(result.errors))
	if not result.ok: return
	building=result.node
	add_child(building)
	if kind=="ladder":
		await _ladder_checks(lower,upper)
		building.queue_free()
		await ticks(2)
		return
	await put(Vector3(-0.8,lower+0.05,0))
	var count := ceili((upper-lower)/0.18)
	var first: int = count if kind=="straight_stair" else floori(count/2.0)
	var r1 := first*0.3
	var route: Array = []
	if kind=="straight_stair": route=[Vector2(r1+0.7,0)]
	elif kind=="l_stair": route=[Vector2(r1+0.7,0),Vector2(r1+0.7,0.7+(count-first)*0.3+0.7)]
	else: route=[Vector2(r1+0.7,0),Vector2(r1+0.7,1.4),Vector2(r1-(count-first)*0.3-0.7,1.4)]
	for target: Vector2 in route:
		check(await walk_to(target,300),kind+" ascends to "+str(target)+" actual="+str(player.position))
	check(absf(player.position.y-upper)<0.12,kind+" reaches upper landing at correct height: "+str(player.position))
	await _stair_navigation(Vector3(-0.8,lower,0),Vector3(route[-1].x,upper,route[-1].y),kind)
	route.reverse()
	route.append(Vector2(-0.8,0))
	for target: Vector2 in route: check(await walk_to(target,300),kind+" descends to "+str(target))
	check(absf(player.position.y-lower)<0.12,kind+" reaches basement/lower floor")
	building.queue_free()
	await ticks(2)

func _ladder_checks(lower: float, upper: float, native: Node3D = null) -> void:
	var ladder := native
	if ladder==null:
		ladder=Node3D.new()
		ladder.set_script(load("res://scripts/world/building_ladder.gd"))
		ladder.climb_height=upper-lower
		ladder.position.y=lower
		building.add_child(ladder)
	await put(Vector3(0,lower+0.05,0.6))
	check(ladder.get_prompt(player)=="Climb ladder","Ladder interaction prompt at lower level")
	var obstruction := StaticBody3D.new()
	obstruction.position=Vector3(0,lower+2.1,0.6)
	var shape := BoxShape3D.new()
	shape.size=Vector3(2,0.2,2.4)
	var collision := CollisionShape3D.new()
	collision.shape=shape
	obstruction.add_child(collision)
	building.add_child(obstruction)
	await ticks(2)
	ladder.interact(player)
	check(player.dpm.state.action==DPMState.Action.NONE,"Blocked ladder route refuses entry")
	obstruction.queue_free()
	await ticks(2)
	ladder.interact(player)
	check(player.dpm.state.action==DPMState.Action.MANTLE,"Ladder starts existing collision-driven climbing action")
	for i in 400:
		if player.dpm.state.action!=DPMState.Action.MANTLE: break
		await ticks(1)
	await ticks(12)
	check(player.position.distance_to(Vector3(0,upper,-1.8))<0.15,"Ladder ascent reaches upper floor: "+str(player.position))
	check(ladder.get_prompt(player)=="Climb down","Upper-level ladder prompt")
	ladder.interact(player)
	for i in 400:
		if player.dpm.state.action!=DPMState.Action.MANTLE: break
		await ticks(1)
	await ticks(12)
	check(player.position.distance_to(Vector3(0,lower,0.6))<0.15,"Ladder descends through linked opening: "+str(player.position))

func _native_ladder_export() -> void:
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://Documentation/development/Building Studio/evidence/phase04_ladder_gui.json"))
	check(report is Dictionary and report.get("export",{}).get("ok",false),"Native ladder fixture exists")
	if not report is Dictionary or not report.get("export",{}).get("ok",false): return
	building=load(report.export.output.path_join("building.tscn")).instantiate()
	add_child(building)
	var ladder: Node3D = building.get_node("stair_1")
	check(ladder.get_script().resource_path=="res://scripts/world/building_ladder.gd","Native ladder uses game interaction component")
	await _ladder_checks(-2.8,0,ladder)
	building.queue_free()
	await ticks(2)

func _stair_navigation(start: Vector3, end: Vector3, kind: String) -> void:
	var region := NavigationRegion3D.new()
	var nav := Raid._nav_template()
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav,source,building)
	NavigationServer3D.bake_from_source_geometry_data(nav,source)
	region.navigation_mesh=nav
	add_child(region)
	await ticks(4)
	var path := NavigationServer3D.map_get_path(region.get_navigation_map(),start,end,true)
	check(path.size()>1 and path[-1].distance_to(end)<0.5,kind+" actual game navmesh reaches top without a bypass link")
	region.queue_free()
	await ticks(2)
