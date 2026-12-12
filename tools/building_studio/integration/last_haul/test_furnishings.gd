extends SceneTree
const Geometry := preload("../../core/geometry.gd")
const Blueprint := preload("../../core/blueprint.gd")
var failures := []

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)

func _run() -> void:
	var fixture := ProjectSettings.globalize_path("res://tools/building_studio/library/blueprints/foundation_example.json")
	var doc: Dictionary = Blueprint.new().load_file(fixture).document
	doc.slabs[0].holes = [[[4,2],[5.8,2],[5.8,3.8],[4,3.8]]]
	var planner = load("res://tools/building_studio/integration/last_haul/furnishings.gd").new()
	var geometry := Geometry.new()
	for purpose: String in planner.RECIPES:
		for kind: String in planner.RECIPES[purpose]:
			var entry := Props.entry(kind)
			_check(not Props.unknown.has(kind) and entry.mesh.get_aabb().has_volume(),"Missing catalog prop "+kind)
	var layouts := {}
	for seed_value in [1,2,3,4,1]:
		doc.seed = seed_value
		var result := geometry.build(doc)
		var records: Array = planner.populate(geometry,result)
		_check(records.any(func(r): return r.kind=="sofa"),"Living room should include seating")
		if layouts.has(seed_value): _check(layouts[seed_value]==records,"Repeat seed changed layout")
		layouts[seed_value] = records
		var occupied := [Rect2(2,0,1.15,1.4),Rect2(4,2,1.8,1.8)]
		for prop: Node3D in result.node.get_node("Furnishings").get_children():
			var bounds: AABB = prop.transform*prop.get_child(0).get_aabb()
			var footprint := Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
			_check(Rect2(0.15,0.15,5.7,3.7).encloses(footprint),"Crossed wall")
			for obstacle: Rect2 in occupied:
				_check(not obstacle.intersects(footprint),"Overlap at "+str(footprint))
			occupied.append(footprint)
		result.node.free()
	_check(layouts[1]!=layouts[2],"Different seeds should vary placement")
	doc.rooms[0].purpose = "unassigned"
	var empty := geometry.build(doc)
	_check(planner.populate(geometry,empty).is_empty(),"Unassigned room should stay empty")
	empty.node.free()
	doc.furniture = [{"id":"manual_1","asset_id":"crate","room_id":doc.rooms[0].id,
		"level_id":"ground","transform":{"position":[1,0,2],"rotation_degrees":[0,90,0]},"locked":true,"parameters":{}}]
	var manual := geometry.build(doc)
	var props: Array = planner.populate(geometry,manual)
	_check(planner.errors.is_empty() and props.size()==1 and props[0].locked and props[0].yaw==90,"Manual prop lost")
	manual.node.free()
	doc.furniture[0].transform.position = [2.5,0,0.7]
	var blocked := geometry.build(doc)
	_check(planner.populate(geometry,blocked).is_empty() and planner.errors.size()==1,"Door conflict accepted")
	blocked.node.free()
	var shop := PackedVector2Array([Vector2.ZERO,Vector2(7,0),Vector2(7,6),Vector2(0,6)])
	var centre := Vector2(3.5,3)
	var shelf := Vector3(2.4,1.6,0.9)
	_check(not planner._island(centre,shelf,shop,[],[]).is_empty(),"Open shop should fit an island")
	var obstacle := Rect2(3,2,1,2)
	var column := PackedVector2Array([obstacle.position,Vector2(4,2),obstacle.end,Vector2(3,4)])
	_check(planner._island(centre,shelf,shop,[column],[]).is_empty(),"Island must avoid obstructions")
	print("FURNISHINGS_RESULT ",JSON.stringify({"failures":failures}))
	quit(0 if failures.is_empty() else 1)
