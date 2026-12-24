extends "res://scripts/world/puas/city_runtime.gd"
## Inspect reserved player space with the placed solids, search handles,
## shop fittings and closed door bodies in the disposable review raid.
var _space: PhysicsDirectSpaceState3D
var _query := PhysicsShapeQueryParameters3D.new()
var _reports := {}
var _failures := []


func _check_space(owner_site: String, label: String, expected: Vector3, margin := .13) -> void:
	var found := _space.intersect_ray(PhysicsRayQueryParameters3D.create(
		expected+Vector3.UP*(margin+.04),expected-Vector3.UP*(margin+.04),1))
	if found.is_empty() or found.normal.y < .75 or absf(found.position.y-expected.y) > margin:
		_failures.append([owner_site,label,str(expected),"no supporting floor within " + str(margin)])
		return
	_query.transform.origin = found.position + Vector3.UP
	for hit: Dictionary in _space.intersect_shape(_query,4):
		_failures.append([owner_site,label,str(expected),str(get_path_to(hit.collider)),hit.shape])


func _inspect(row: Dictionary) -> void:
	var p: Dictionary = row.plan
	var host: Node3D = row.host
	var count := {"spawn":0,"aprons":0,"samples":0,"stations":0,"searches":0}
	_reports[p.id] = count
	if p.access == "inaccessible":
		return
	_check_space(p.id,"spawn",host.to_global(point(p.spawn)),.55)
	count.spawn = 1
	for q: Dictionary in p.aprons:
		var entry: Dictionary = p.openings.filter(func(o): return o.id == q.portal).front()
		var run: Dictionary = p.walls.filter(func(w): return w.id==entry.run).front()
		var axis := Access.outward(entry)
		var first: float = run.thickness*.5
		var landing: float = q.get("landing",0.)
		var steps := ceili((q.length-.20)/.2)
		for j in steps+1:
			var d := lerpf(.54,q.length+.34,float(j)/steps)
			var ramp := clampf((d-landing)/(q.length-landing),0.,1.)
			var at: Vector3 = point(entry.at) + axis*(first+d) - Vector3.UP*(q.drop*ramp)
			_check_space(p.id,q.portal+"/"+str(j),host.to_global(at),.17)
			count.samples += 1
		count.aprons += 1
	for fixture: Dictionary in p.fixtures:
		if Access.is_terminal(fixture):
			_check_space(p.id,"terminal/"+fixture.id,host.to_global(Access.operator_point(p,fixture)))
			count.stations += 1
	for source: Dictionary in p.searches:
		var box := host.get_node("Storage_"+source.id)
		_check_space(p.id,"search/"+source.id,box.get_meta("stand"))
		count.searches += 1


func _photograph() -> void:
	if DisplayServer.get_name() != "headless" or not _capture:
		_reject("Run approach checks headlessly")
		return
	await get_tree().physics_frame
	_space = get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = .34
	capsule.height = 1.8
	_query.shape = capsule
	_query.collision_mask = DPMEnv.WORLD_AND_DOORS
	_query.exclude = [player.get_rid()]
	for row: Dictionary in buildings.values():
		_inspect(row)
	print("CITY approaches ",JSON.stringify({"properties":_reports,"failed":_failures}))
	var tree := get_tree()
	tree.create_timer(.25).timeout.connect(tree.quit.bind(0 if _failures.is_empty() else 1))
	queue_free()
