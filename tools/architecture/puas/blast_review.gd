extends "res://scripts/world/puas/city_runtime.gd"
## Matched street approaches, close views and overhead collision review.
func _photograph() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var district := site.get_node("Streets/DowntownSurvey/BlastSites")
	var map := get_world_3d().navigation_map
	var world := get_world_3d().direct_space_state
	var folder := "res://temp/blast/"
	DirAccess.make_dir_recursive_absolute(folder)
	var passed := true
	var viewport := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	var meter := preload("res://scripts/world/puas/capture.gd").new()
	for marker: Vector3 in district.get_meta("sites"):
		var i: int = district.get_meta("sites").find(marker)
		var r := marker.y
		var center := Vector3(marker.x,0,marker.z)
		var direction := Vector3.BACK.rotated(Vector3.UP,preload("res://data/puas/richmond/blasts.json").data[i].heading)
		var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(center+Vector3.UP*65,center-Vector3.UP*15,1))
		center = hit.position
		var a := routes.closest(map,center+direction*(r+12.)+Vector3.UP*r*.31)
		var b := routes.closest(map,center-direction*(r+12.)+Vector3.UP*r*.31)
		var path := routes.path_on_mesh(map,a,b)
		var clearance := INF
		for j in range(1,path.size()):
			var q := Geometry2D.get_closest_point_to_segment(Vector2(center.x,center.z),Vector2(path[j-1].x,path[j-1].z),Vector2(path[j].x,path[j].z))
			clearance = minf(clearance,q.distance_to(Vector2(center.x,center.z)))
		print("DETOUR ",i," bottom ",center," points ",path.size()," clearance ",clearance)
		if path.size()<2 or path[-1].distance_to(b)>.3 or clearance<r*1.32:
			passed = false
		var target := center+Vector3.UP*(r*.31+1.7)
		for hour: float in [15.45,23.]:
			zone.light_for_hour(hour)
			for view: String in ["approach","rim","front","overhead"]:
				if hour>20 and view=="overhead":
					continue
				var eye := target+Vector3.UP*r*2.35+direction*r*1.23
				if view!="overhead":
					var p := center+direction.rotated(Vector3.UP,.86)*(r+(13. if view=="approach" else 4.))
					if view=="front":
						p = center-direction*(r+15.)+direction.cross(Vector3.UP)*7.
					eye = world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*65,p-Vector3.UP*15,1)).position+Vector3.UP*1.64
				cam.global_position = eye
				cam.look_at(target if view!="front" else target-direction*r+Vector3.UP*1.6)
				for j in 12:
					await RenderingServer.frame_post_draw
				if hour<20 and view=="approach":
					print("BLAST PERF ",i," ",JSON.stringify(await meter.measure(viewport,60)))
				var name_tag := "%d_%s_%s.jpg" % [i,view,"day" if hour<20 else "night"]
				if get_viewport().get_texture().get_image().save_jpg(folder+name_tag,.93)!=OK:
					passed = false
	print("BLAST REVIEW ",passed)
	get_tree().quit(0 if passed else 1)
