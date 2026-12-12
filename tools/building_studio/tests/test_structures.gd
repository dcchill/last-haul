extends SceneTree
const Geometry := preload("res://core/geometry.gd")
const Blueprint := preload("res://core/blueprint.gd")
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
	for kind in ["column","beam","support","downspout","pipe","conduit","trim","baseboard","sill","fascia","soffit","gutter","parapet","deck","porch","balcony","awning","landing","railing","truss","vent"]:
		doc.structures=[{"id":"member","level_id":"ground","kind":kind,"transform":{"position":[2,3,4],"rotation_degrees":[10,25,15]},
			"parameters":{"width":0.3,"height":1.1,"length":3,"member":0.08,"spacing":0.18}}]
		var source := JSON.stringify(doc)
		var built := geometry.build(doc)
		check(built.ok,"Generate "+kind+": "+JSON.stringify(built.errors))
		check(source==JSON.stringify(doc),"Structural generation preserves source")
		if not built.ok: continue
		var bodies: Array = built.node.find_children("*","StaticBody3D",true,false)
		check(not bodies.is_empty(),"Structural parts carry collision")
		for body: StaticBody3D in bodies:
			check(body.get_meta("element_id")=="member" and body.transform.origin.is_finite(),"Transformed source identity retained")
		for mesh: MeshInstance3D in built.node.find_children("*","MeshInstance3D",true,false):
			var arrays: Array = mesh.mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in range(0,vertices.size(),3):
				check((vertices[i+1]-vertices[i]).cross(vertices[i+2]-vertices[i]).length_squared()>0.0000000001,"Nondegenerate member triangle")
		built.node.free()
	doc.conditions = [{"id":"damage","element_id":"member","state":"structurally_damaged","parameters":{}}]
	var damaged := geometry.build(doc)
	check(damaged.ok and damaged.node.get_child_count()==0 and doc.structures.size()==1,"Removed member has no mesh or collision and retains source")
	if damaged.ok: damaged.node.free()
	doc.conditions[0].state = "worn"
	var worn := geometry.build(doc)
	check(worn.ok and geometry.key(doc.structures[0],"structure").ends_with("@aged"),"Worn finish restores geometry")
	if worn.ok: worn.node.free()
	doc.conditions.clear()
	doc.structures[0].parameters.height="bad"
	check(not geometry.build(doc).ok,"Malformed structural dimension refused safely")
	doc.structures[0].parameters.height=1
	doc.structures[0].kind="unknown"
	check(not geometry.build(doc).ok,"Unknown structure reports diagnostic")
	doc.structures[0].kind="railing"
	doc.structures[0].parameters.spacing=0.00001
	check(not geometry.build(doc).ok,"Oversized railing allocation refused")
	print("STRUCTURE_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
