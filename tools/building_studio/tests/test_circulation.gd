extends SceneTree
const Blueprint := preload("res://core/blueprint.gd")
const Geometry := preload("res://core/geometry.gd")
const Circulation := preload("res://core/circulation.gd")
const Model := preload("res://core/editor_model.gd")
var checks := 0
var failures: Array = []

func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok: failures.append(text); printerr("FAIL ",text)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var doc: Dictionary = Blueprint.new().load_file("res://library/blueprints/foundation_example.json").document
	for group in Blueprint.COLLECTIONS:
		if group!="levels": doc[group]=[]
	var model := Model.new()
	model.reset(doc)
	check(model.add_level("Upper",2.8,2.8),"Add upper floor")
	var upper: String = model.document.levels[-1].id
	check(model.add_level("Basement",-2.8,2.8),"Add basement")
	var basement: String = model.document.levels[-1].id
	model.level_id = basement
	check(model.undo() and model.level_id=="ground","Undo deleted active level repairs selection")
	check(model.redo(),"Redo basement")
	model.level_id = "ground"
	var next := model.document.duplicate(true)
	var polygon := [[-2,-2],[12,-2],[12,8],[-2,8]]
	next.slabs.append({"id":"upper_floor","level_id":upper,"polygon":polygon,"holes":[],"thickness":0.15})
	next.ceilings.append({"id":"lower_ceiling","level_id":"ground","polygon":polygon,"holes":[],"thickness":0.1})
	check(model.commit(next),"Add linked destination floor and lower ceiling")
	check(model.add_stair("straight_stair",upper,Vector2.ZERO,0,["upper_floor"]),"Author stair transaction")
	var geometry := Geometry.new()
	var planner := Circulation.new()
	for kind in ["straight_stair","l_stair","u_stair"]:
		for yaw in [0,90]:
			doc = model.document.duplicate(true)
			doc.circulation[0].kind = kind
			doc.circulation[0].transform.rotation_degrees[1] = yaw
			var source := JSON.stringify(doc)
			var plan := planner.build(doc)
			check(plan.ok,"Plan "+kind+" at "+str(yaw))
			if not plan.ok: continue
			check(plan.links[0].riser<=0.18 and plan.links[0].steps==16,"Risers adjust to exact level rise")
			var link: Dictionary = plan.links[0]
			var route: Array[Vector3] = link.walk_points
			var mids: Array[Vector3] = []
			if kind != "straight_stair": mids.append(Vector3(3.1, 1.4, 0))
			if kind == "u_stair": mids.append(Vector3(3.1, 1.4, 1.4))
			check(route.front() == link.start and route.back() == link.end and route.size() == mids.size() + 2,
				"Walk route uses the stair anchors and has one waypoint per landing turn")
			for i in mids.size():
				check(route[i + 1].is_equal_approx(mids[i].rotated(Vector3.UP, deg_to_rad(yaw))),
					"Walk route follows the landing centre after stair rotation")
			var built := geometry.build(doc)
			check(built.ok,"Generate "+kind+": "+JSON.stringify(built.errors))
			if built.ok:
				for cut: Dictionary in plan.cuts:
					var mid := Vector2.ZERO
					for p: Vector2 in cut.p: mid+=p
					mid/=cut.p.size()
					for cell: Dictionary in geometry.cells:
						if cell.element.id in ["upper_floor","lower_ceiling"]:
							check(not Geometry2D.is_point_in_polygon(mid,cell.p),"Linked opening is empty in slabs and ceilings")
				built.node.free()
			check(JSON.stringify(doc)==source,"Generation preserves source and manual holes")
	check(model.set_level_properties("ground","Raised ground",0.5,2.6),"Edit existing level elevation and default height")
	check(is_equal_approx(model.document.circulation[0].transform.position[1],0.5),"Level edit translates attached stair base")
	check(model.undo() and is_zero_approx(model.document.circulation[0].transform.position[1]),"Undo restores linked source heights")
	doc=model.document.duplicate(true)
	doc.circulation[0].from_level_id=basement
	doc.circulation[0].to_level_id="ground"
	doc.circulation[0].transform.position[1]=-2.8
	doc.slabs[0].level_id="ground"
	check(planner.build(doc).ok,"Basement uses absolute negative elevation")
	doc.circulation[0].parameters.width="bad"
	check(not planner.build(doc).ok,"Malformed stair parameter refused safely")
	doc.circulation[0].parameters.width=1.4
	doc.circulation[0].kind="ladder"
	var ladder := planner.build(doc)
	check(ladder.ok and ladder.links[0].kind=="ladder","Ladder produces linked access anchors")
	var ladder_geometry := geometry.build(doc)
	check(ladder_geometry.ok,"Ladder mesh and linked opening generate")
	if ladder_geometry.ok: ladder_geometry.node.free()
	doc.circulation[0].to_level_id=basement
	check(not planner.build(doc).ok,"Zero rise refused")
	var attached := Model.new()
	attached.reset(Blueprint.new().load_file("res://library/blueprints/foundation_example.json").document)
	check(attached.add_structure("column",Vector3(1,0,1),Vector3(0.3,2.8,0.3),0),"Create level-attached member")
	var next_attached := attached.document.duplicate(true)
	var custom_wall: String = next_attached.walls[0].id
	var default_wall: String = next_attached.walls[1].id
	next_attached.walls[0].height=3.5
	next_attached.roofs=[{"id":"manual_roof","level_id":"ground","kind":"gable","polygon":[[0,0],[6,0],[6,4],[0,4]],"parameters":{},
		"overrides":{"vertices":[[0,3,0],[6,3,0],[6,3,4],[0,3,4]],"faces":[[0,1,2,3]]}}]
	check(attached.commit(next_attached),"Author manual roof and custom wall height")
	check(attached.set_level_properties("ground","Raised",0.5,3),"Translate attached architecture")
	check(is_equal_approx(attached.document.structures[0].transform.position[1],0.5),"Structural base follows level elevation")
	check(is_equal_approx(attached.item(default_wall).height,3),"Default wall height follows level height")
	check(is_equal_approx(attached.item(custom_wall).height,3.5),"Custom wall height remains explicit")
	check(is_equal_approx(attached.document.roofs[0].overrides.vertices[0][1],3.7),"Manual ridge geometry follows elevation and ceiling height")
	await _test_shaft(doc, basement, upper)
	print("CIRCULATION_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

func _test_shaft(source: Dictionary, basement: String, upper: String) -> void:
	var doc := source.duplicate(true)
	doc.name = "Three-level shaft fixture"
	doc.circulation.clear()
	doc.slabs.clear()
	doc.ceilings.clear()
	for level: Dictionary in doc.levels:
		level.height = 2.5
		var polygon := [[0,0],[7,0],[7,6],[0,6]]
		doc.slabs.append({"id":"floor_"+level.id,"level_id":level.id,"polygon":polygon,"holes":[],"thickness":0.15})
		doc.ceilings.append({"id":"ceiling_"+level.id,"level_id":level.id,"polygon":polygon,"holes":[],"thickness":0.1})
	doc.slabs[0].holes = [[[0.5,0.5],[1.5,0.5],[1.5,1.5],[0.5,1.5]]]
	var app := preload("res://app/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.model.reset(doc)
	app.model.level_id = basement
	app._stair_dialog(true)
	var dialog: ConfirmationDialog = app.get_child(-1)
	var box: VBoxContainer = dialog.get_child(0)
	var targets: OptionButton = box.get_child(1)
	targets.select(1)
	box.get_child(3).value = 3
	box.get_child(5).value = 3
	box.get_child(7).value = 30
	dialog.confirmed.emit()
	check(app.document.circulation.size()==1,"Shaft dialog authors one linked element")
	if app.document.circulation.is_empty():
		app.queue_free()
		return
	var shaft: Dictionary = app.document.circulation[0]
	check(shaft.from_level_id==basement and shaft.to_level_id==upper,"Shaft dialog links basement through ground to upper floor")
	check(app.model.undo() and app.document.circulation.is_empty() and app.model.redo(),"Undo and redo shaft source as a single transaction")
	var current: Dictionary = app.document
	var signature: String = app.model.signature(current)
	var geometry := Geometry.new()
	var result := geometry.build(current)
	check(result.ok,"Generate rotated shaft: "+JSON.stringify(result.errors))
	if result.ok:
		check(result.circulation_links.is_empty(),"Shaft does not grant a traversal route")
		root.add_child(result.node)
		await physics_frame
		await physics_frame
		var space := root.world_3d.direct_space_state
		var through := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(3,5,3),Vector3(3,-3,3)))
		check(not through.is_empty() and through.collider.get_meta("element_id")=="floor_"+basement,"Four crossed plates are open and the shaft bottom is solid in physics")
		var beside := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(5,3,5),Vector3(5,2,5)))
		check(not beside.is_empty() and beside.collider.get_meta("element_id")=="floor_"+upper,"Destination slab collision remains beside the shaft")
		check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(3,6,3),Vector3(3,4,3))).is_empty(),"Ceiling above the shaft span remains solid")
		check(space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(1,0.1,1),Vector3(1,-0.17,1))).is_empty(),"Manual floor hole coexists with shaft cut")
		result.node.queue_free()
	check(app.model.signature(current)==signature,"Shaft generation preserves source plates")
	var reopened := Blueprint.new().decode(signature)
	check(reopened.ok,"Shaft source round-trips through blueprint JSON")
	if reopened.ok:
		var original := Circulation.new().build(current)
		var restored := Circulation.new().build(reopened.document)
		check(restored.ok and restored.cuts[0].p==original.cuts[0].p and restored.cuts[0].shaft_span==original.cuts[0].shaft_span,
			"Reopened source regenerates the same shaft footprint and elevation span")
	var invalid := current.duplicate(true)
	invalid.circulation[0].transform.position[0] = 20
	check(not geometry.build(invalid).ok,"Shaft detached from destination floor is diagnosed")
	invalid = current.duplicate(true)
	invalid.circulation[0].parameters.depth = -1
	check(not geometry.build(invalid).ok,"Invalid shaft depth is diagnosed")
	for level: String in [basement,"ground",upper]:
		for i in current.levels.size():
			if current.levels[i].id == level:
				app.floors.select(i)
				app.floors.item_selected.emit(i)
		await process_frame
		await process_frame
		check(app.plan.pick(Vector2(3,3))==shaft.id,"Shaft is selectable on "+level)
	app.model.select([shaft.id])
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and not args[0].begins_with("--") and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(args[0])==OK,"Capture shaft editor")
		check(Blueprint.new().save_file(args[0].get_basename()+".json",current).ok,"Save shaft export fixture")
	app.queue_free()
