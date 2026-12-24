extends RefCounted
## Probe the same local and cross-street queries before and after a live
## opening. The full-map reference uses the normal, unindexed Raid routes.
const BaseRoutes := preload("res://scripts/raid/raid_routes.gd")
const COUNT := 48


static func sample(walk: Node, state: String) -> void:
	if "city-profile" not in OS.get_cmdline_user_args() or "city-no-probes" in OS.get_cmdline_user_args():
		return
	var raid: Raid = walk.raid
	var site: Node3D = walk.site
	var routes := raid.routes
	var whole := BaseRoutes.new()
	var map := site.get_world_3d().navigation_map
	var a := site.to_global(Vector3(3.2,.1,-11.74))
	var b := site.to_global(Vector3(3.2,.1,-4.3))
	var c := a
	var d := b
	var queries := ["nearest","receiving","unindexed","street","focus","visited","thermal"]
	if raid.buildings.has_all(["main_1813","main_1785"]):
		c = raid.buildings.main_1813.host.to_global(Vector3(0.,0.,4.7))
		d = raid.buildings.main_1785.host.to_global(Vector3(.85,0.,4.))
	else:
		print("CITY profile partial stage, comparing receiving only")
		queries.erase("street")
	walk._check(routes._current(map),"tile lookup after door publication")
	var retry: PackedVector3Array = routes.path(map,c,d)
	var reference: PackedVector3Array = whole.path(map,c,d)
	var same := not reference.is_empty() and retry.size() == reference.size()
	if same:
		for i in retry.size():
			if retry[i].distance_to(reference[i]) > .05:
				same = false
				break
	print("CITY compare ",state," within_5cm=",same," points=",retry.size(),"/",reference.size())
	var result := {}
	for key in queries:
		var times := PackedInt64Array()
		for i in COUNT:
			var start := Time.get_ticks_usec()
			match key:
				"nearest": routes.closest(map,a)
				"receiving": routes.path(map,a,b)
				"unindexed": whole.path(map,a,b)
				"street": routes.path(map,c,d)
				"focus": raid.player._update_interaction(0.,false)
				"visited": raid.zone.update_visited(raid.player.global_position)
				"thermal": raid.thermal.innermost(a+Vector3.UP)
			times.append(Time.get_ticks_usec()-start)
		times.sort()
		result[key] = [times[COUNT/2],times[ceili(.95*COUNT)-1]]
	print("CITY cost ",state," samples=",COUNT," median_p95_us=",JSON.stringify(result))
