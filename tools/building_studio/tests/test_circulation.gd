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
	print("CIRCULATION_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
