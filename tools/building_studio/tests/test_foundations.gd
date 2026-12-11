extends SceneTree
const Blueprint := preload("res://core/blueprint.gd")
const Geometry := preload("res://core/geometry.gd")
const Foundations := preload("res://core/foundations.gd")
const Placement := preload("res://core/placement.gd")
var checks := 0
var failures: Array = []

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok: failures.append(label); printerr("FAIL ",label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var doc: Dictionary = Blueprint.new().load_file("res://library/blueprints/foundation_example.json").document
	for group in Blueprint.COLLECTIONS:
		if group!="levels": doc[group]=[]
	var geometry := Geometry.new()
	var planner := Foundations.new()
	for kind in ["slab","raised_slab","pier","stilt","basement"]:
		doc.foundations=[{"id":"foundation","level_id":"ground","kind":kind,"polygon":[[0,0],[6,0],[6,4],[0,4]],
			"parameters":{"depth":0.3,"support_height":2,"spacing":2.5,"support_width":0.3}}]
		doc.levels[0].elevation=-2.8 if kind=="basement" else 0
		var before := JSON.stringify(doc)
		var plan := planner.build(doc)
		check(plan.ok,"Plan foundation "+kind)
		check(plan.anchors.size()>=4,"Terrain support anchors generated")
		for anchor: Dictionary in plan.anchors:
			var base: float = doc.levels[0].elevation-0.45-(0 if kind in ["slab","basement"] else 2)
			check(absf(anchor.position.y-base)<0.00001,"Support contact is at actual foundation bottom")
			check(anchor.excavation_required==(kind=="basement"),"Excavation metadata is explicit")
		var built := geometry.build(doc)
		check(built.ok,"Foundation mesh/collision generation")
		if built.ok:
			check(built.node.find_children("*","Marker3D",true,false).size()==plan.anchors.size(),"Native terrain anchors retained")
			var placement := Placement.describe(geometry.model, built.node, [])
			var site: Dictionary = placement.foundations[0]
			check(site.footings.size() == plan.anchors.size(), "Manifest contains every footing for " + kind)
			check(site.excavation_required == (kind == "basement"), "Manifest preserves excavation requirements")
			check(site.polygon_xz == doc.foundations[0].polygon, "Foundation footprint matches source")
			built.node.free()
		check(before==JSON.stringify(doc),"Foundation source preserved")
	doc.foundations[0].kind="pier"
	doc.foundations[0].parameters.spacing=0.00001
	check(not geometry.build(doc).ok,"Unbounded support allocation refused")
	doc.foundations[0].parameters.spacing=2.5
	doc.foundations[0].parameters.support_height="bad"
	check(not geometry.build(doc).ok,"Malformed support height safely refused")
	_test_entrance(geometry)
	print("FOUNDATION_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)


func _test_entrance(geometry: RefCounted) -> void:
	var doc: Dictionary = Blueprint.new().load_file("res://library/blueprints/foundation_example.json").document
	doc.anchors.append({"id": "supply", "level_id": "ground", "kind": "loot_socket",
		"transform": {"position": [2, 0.5, 3], "rotation_degrees": [0, 45, 0]}, "parameters": {}})
	var built: Dictionary = geometry.build(doc)
	check(built.ok, "Build entrance and authored-anchor fixture")
	if not built.ok: return
	var exterior := Placement.entrances(geometry.model)
	check(exterior.size() == 1, "Only the exterior passage becomes an entrance")
	var placement := Placement.describe(geometry.model, built.node, exterior)
	Placement.add_markers(built.node, placement)
	var marker := built.node.get_node_or_null("PlacementAnchors/Entrance_entry") as Marker3D
	check(marker != null and marker.position.is_equal_approx(Vector3(2.575, 0, 0))
		and (-marker.basis.z).is_equal_approx(Vector3.FORWARD), "Entrance is centred at the threshold and faces out")
	var socket := built.node.get_node_or_null("PlacementAnchors/Anchor_supply") as Marker3D
	check(socket != null and socket.position.is_equal_approx(Vector3(2, 0.5, 3))
		and socket.get_meta("kind") == "loot_socket", "Authored anchor is preserved in the native scene")
	built.node.free()
	check(geometry.model.add_room(Vector2(0, -4), Vector2(6, 0)), "Share the original entrance wall with another room")
	check(Placement.entrances(geometry.model).is_empty(), "A door becomes internal when it connects two rooms")
