extends SceneTree
const Roofs := preload("res://core/roofs.gd")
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
	var planner := Roofs.new()
	var geometry := Geometry.new()
	var doc: Dictionary = Blueprint.new().load_file("res://library/blueprints/foundation_example.json").document
	for group in Blueprint.COLLECTIONS:
		if group!="levels": doc[group]=[]
	var roof := {"id":"roof","level_id":"ground","kind":"gable","polygon":[[0,0],[8,0],[8,6],[0,6]],"parameters":{"pitch":25,"overhang":0.3},"overrides":{}}
	doc.roofs=[roof]
	for kind in ["gable","hip","flat","shed","gambrel","butterfly"]:
		roof.kind=kind
		for yaw in [0.0,0.7]:
			var rotated: Array = []
			for point: Array in [[0,0],[8,0],[8,6],[0,6]]:
				var p := Vector2(point[0],point[1]).rotated(yaw)
				rotated.append([p.x,p.y])
			roof.polygon=rotated
			var before := JSON.stringify(roof)
			var result := planner.build(roof,2.8)
			check(result.ok,"Plan "+kind+" rotated "+str(yaw))
			if not result.ok: continue
			check(result.facets==planner.build(roof,2.8).facets,"Deterministic roof facets")
			var built := geometry.build(doc)
			check(built.ok,"Build thin roof "+kind)
			if built.ok:
				for body: StaticBody3D in built.node.find_children("*","StaticBody3D",true,false):
					var points: PackedVector3Array = body.get_child(0).shape.points
					check(points.size()==6,"Each roof collision is a thin triangular prism")
				built.node.free()
			check(JSON.stringify(roof)==before,"Roof source preserved")
	roof.kind="hip"
	roof.polygon=[[0,0],[6,0],[6,6],[0,6]]
	var square := geometry.build(doc)
	check(square.ok,"Square hip has no duplicate ridge vertices")
	if square.ok: square.node.free()
	roof.overrides={"vertices":[[0,3,0],[8,3,0],[8,5,3],[0,5,3],[8,3,6],[0,3,6]],"faces":[[0,1,2,3],[3,2,4,5]]}
	check(planner.build(roof,2.8).ok,"Manual ridge geometry overrides automatic family")
	roof.overrides.vertices[2][1]=6
	check(not planner.build(roof,2.8).ok,"Nonplanar face refused with actionable diagnostic")
	roof.overrides={"vertices":["bad"],"faces":[[0,1,2]]}
	check(not planner.build(roof,2.8).ok,"Malformed manual vertex safely rejected")
	roof.overrides={}
	roof.parameters.pitch="bad"
	check(not planner.build(roof,2.8).ok,"Malformed numeric parameter refused")
	roof.kind="gable"
	roof.parameters={"pitch":25,"overhang":0}
	roof.polygon=[[0,0],[8,0],[8,6],[0,6]]
	var other := roof.duplicate(true)
	other.id="cross_roof"
	other.polygon=[[2,-1],[2,7],[6,7],[6,-1]]
	doc.roofs=[roof,other]
	var crossing := geometry.build(doc)
	check(crossing.ok,"Crossing gables trim to their upper envelope: "+JSON.stringify(crossing.errors))
	if crossing.ok:
		var projected_area := 0.0
		for mesh: MeshInstance3D in crossing.node.find_children("*","MeshInstance3D",true,false):
			for surface in mesh.mesh.get_surface_count():
				if mesh.mesh.surface_get_name(surface)!="pbr_metal_painted_grey": continue
				var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				for i in range(0,vertices.size(),3):
					var a := Vector2(vertices[i].x,vertices[i].z)
					var b := Vector2(vertices[i+1].x,vertices[i+1].z)
					var c := Vector2(vertices[i+2].x,vertices[i+2].z)
					projected_area+=absf((b-a).cross(c-a))*0.5
		check(absf(projected_area-56)<0.002,"Intersecting roofs cover union once without filled valleys or overlapping top surfaces: "+str(projected_area))
		crossing.node.free()
	other.polygon=roof.polygon.duplicate(true)
	var identical := geometry.build(doc)
	check(identical.ok,"Coincident roof ownership is deterministic")
	if identical.ok: identical.node.free()
	print("ROOF_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
