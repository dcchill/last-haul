extends SceneTree
const Geometry := preload("res://core/geometry.gd")
const Blueprint := preload("res://core/blueprint.gd")
var failures: Array = []
var checks := 0

func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok: failures.append(text); printerr("FAIL ",text)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var store := Blueprint.new()
	var document: Dictionary = store.load_file("res://library/blueprints/foundation_example.json").document
	var geometry := Geometry.new()
	var result := geometry.build(document)
	check(result.ok,"Basic house graph generates: "+JSON.stringify(result.errors))
	if result.ok:
		var triangles := 0
		for instance: MeshInstance3D in result.node.find_children("*","MeshInstance3D",true,false):
			for surface in instance.mesh.get_surface_count():
				var arrays: Array = instance.mesh.surface_get_arrays(surface)
				check(arrays[Mesh.ARRAY_TEX_UV].size()==arrays[Mesh.ARRAY_VERTEX].size(),"World-scale UV count")
				check(arrays[Mesh.ARRAY_TANGENT].size()==arrays[Mesh.ARRAY_VERTEX].size()*4,"Tangent count")
				for i in range(0,arrays[Mesh.ARRAY_VERTEX].size(),3):
					var a: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
					var b: Vector3 = arrays[Mesh.ARRAY_VERTEX][i+1]
					var c: Vector3 = arrays[Mesh.ARRAY_VERTEX][i+2]
					var n: Vector3 = arrays[Mesh.ARRAY_NORMAL][i]
					check((b-a).cross(c-a).dot(n)<-0.000001,"Nondegenerate clockwise triangles")
					triangles += 1
		check(triangles>20,"Generates actual surfaces")
		result.node.free()
	document.openings.append({"id":"overlap", "wall_id":"w0", "kind":"window", "offset":2.5, "width":1, "height":1,"sill":1})
	check(not geometry.build(document).ok,"Overlapping openings rejected")
	var outer := PackedVector2Array([Vector2(0,0),Vector2(4,0),Vector2(4,4),Vector2(0,4)])
	var inner := PackedVector2Array([Vector2(1,1),Vector2(3,1),Vector2(3,3),Vector2(1,3)])
	var remaining := geometry._subtract(outer,[inner],"test")
	var exposed := 0.0
	for p: PackedVector2Array in remaining: exposed += geometry.area(p)
	check(is_equal_approx(exposed,12),"Enclosed subtraction preserves outside area without filled holes")
	var path := ProjectSettings.globalize_path("res://../../Documentation/development/Building Studio/evidence/phase03_house.json")
	if FileAccess.file_exists(path):
		var house: Dictionary = store.load_file(path).document
		var before := JSON.stringify(house,"",true,true)
		var first := geometry.build(house)
		check(first.ok,"GUI-authored complete house generates")
		var second := geometry.build(house)
		check(second.ok,"Repeated house generation succeeds")
		check(JSON.stringify(house,"",true,true)==before,"Generation preserves source, seed and overrides")
		if first.ok and second.ok:
			var left: Array = first.node.find_children("*","MeshInstance3D",true,false)
			var right: Array = second.node.find_children("*","MeshInstance3D",true,false)
			check(left.size()==right.size(),"Deterministic semantic element count")
			for i in left.size():
				check(left[i].mesh.get_surface_count()==right[i].mesh.get_surface_count(),"Deterministic surface count")
				for j in left[i].mesh.get_surface_count():
					check(left[i].mesh.surface_get_arrays(j)==right[i].mesh.surface_get_arrays(j),"Deterministic generated geometry/UV/normal arrays")
			first.node.free()
			second.node.free()
		house.slabs[0].holes = [[[1,1],[2,1],[2,2],[1,2]]]
		var perforated := geometry.build(house)
		check(perforated.ok,"Enclosed floor holes generate")
		if perforated.ok:
			for cell: Dictionary in geometry.cells:
				if cell.element.id==house.slabs[0].id:
					check(not Geometry2D.is_point_in_polygon(Vector2(1.5,1.5),cell.p),"Hole stays empty in collision geometry")
			perforated.node.free()
		house.slabs[0].holes = []
		house.roofs[0].parameters.pitch = "bad"
		check(not geometry.build(house).ok,"Malformed roof parameter rejected without runtime failure")
		house.roofs[0].parameters.pitch = 18
		house.foundations[0].parameters.depth = "bad"
		check(not geometry.build(house).ok,"Malformed foundation depth rejected without runtime failure")
		house.foundations[0].parameters.depth = 0.3
		var validation := preload("res://core/layout_validation.gd").new()
		check(validation.check(house,0.32,1.75).is_empty(),"House source clearance/connectivity/floor checks")
		house.slabs.clear()
		check(not validation.check(house,0.32,1.75).is_empty(),"Unsupported rooms without floors rejected")
	var tiny: Dictionary = store.load_file("res://library/blueprints/foundation_example.json").document
	tiny.openings[0].width = 0.01
	check(not geometry.build(tiny).ok,"Opening smaller than frame is refused safely")
	var plates: Dictionary = store.load_file("res://library/blueprints/foundation_example.json").document
	plates.levels.append({"id":"upper_test","name":"Upper","elevation":2.85,"height":2.8})
	plates.ceilings = [{"id":"test_ceiling","level_id":"ground","polygon":[[0,0],[6,0],[6,4],[0,4]],"holes":[],"thickness":0.1}]
	plates.slabs = [{"id":"test_floor","level_id":"upper_test","polygon":[[0,0],[6,0],[6,4],[0,4]],"holes":[],"thickness":0.15}]
	var conflicting := geometry.build(plates)
	check(not conflicting.ok,"Overlapping upper floor and lower ceiling rejected")
	if conflicting.ok: conflicting.node.free()
	plates.levels[-1].elevation = 3.05
	var separated := geometry.build(plates)
	check(separated.ok,"Separated floor and ceiling accepted: "+JSON.stringify(separated.errors))
	if separated.ok: separated.node.free()
	plates.levels[-1].elevation = 2.85
	plates.slabs[0].polygon = [[1,1],[2,1],[2,2],[1,2]]
	plates.ceilings[0].holes = [[[0.5,0.5],[2.5,0.5],[2.5,2.5],[0.5,2.5]]]
	var through_hole := geometry.build(plates)
	check(through_hole.ok,"A floor inside a ceiling opening is not a plate conflict: "+JSON.stringify(through_hole.errors))
	if through_hole.ok: through_hole.node.free()
	print("GEOMETRY_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
