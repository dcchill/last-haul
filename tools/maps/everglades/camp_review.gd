extends "res://tools/architecture/survey.gd"
## Live seed-one survey plus paired approach, doorway, service side, roof and
## room cameras. Write to a new report subdirectory each time.
## -- phase2/everglades/before photos everglades [night] [quick]
const CAMPS := preload("res://tools/maps/everglades/camp.gd").PROGRAMS
# Local door centre, front (+Z or -Z), elevation target.
const FRONTS := {
	"headquarters":[14.,17.75,1,4.4], "visitor_center":[0.,18.,1,3.3], "conservatory":[0.,-15.,-1,3.35],
	"family_cabin":[-5.6,-5.75,-1,2.3], "bunkhouse":[6.22,5.5,1,2.2],
	"boat_shed":[-10.75,9.,1,3.3], "gulf_lodge":[-16.25,9.,1,2.45],
	"cook_shack":[-6.25,-5.5,-1,2.4], "ranger_station":[-.5,10.,1,2.7],
	"cold_store":[-7.2,-29.25,-1,4.4], "bait_marina":[-3.18,7.5,1,2.38],
	"wreck_net_shed":[-2.5,5.,1,1.7], "wreck_smokehouse":[-4.4,4.5,1,1.7],
	"wreck_tip_shack":[-3.,4.5,1,1.7], "wreck_roadside_shack":[2.4,-4.,-1,1.7],
}

func _frames(id: String,dir: String) -> void:
	assert(id=="everglades")
	if args.has("fog"):
		# Apply the outdoor fog base and sky at the same seed and hour.
		zone.conditions.weather = "fog"
		zone.grade.base_density = .028
	zone.light_for_hour(23. if args.has("night") else 18.28 if args.has("evening") else 9.7)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 67
	cam.far = 8500
	cam.current = true
	var csv := FileAccess.open(dir+"frames.csv",FileAccess.WRITE)
	csv.store_line("view,calls,primitives,mean_ms,p95_ms,p99_ms,worst_ms,frames")
	for b: Node in zone.find_children("*","MapBuilding",true,false):
		var key: String = b.scene_file_path.get_file().get_basename()
		if not FRONTS.has(key) or (args.has("quick") and not args.has("fog") and key not in CAMPS):
			continue
		if args.has("quarters") and key not in ["bunkhouse","gulf_lodge"]:
			continue
		if args.has("shore") and not (key.begins_with("wreck_") or key=="bait_marina"):
			continue
		var desc: Array = FRONTS[key]
		var f: float = desc[2]
		var mid: Vector2 = b.footprint.get_center()
		var half: Vector2 = b.footprint.size*.5
		var span := maxf(9.,half.x*.96)
		var front := Vector3(mid.x,desc[3],desc[1])
		var entry := Vector3(desc[0],1.57,desc[1])
		var shots := {
			"approach":[front+Vector3(.72*span,1.7-front.y,f*span),front],
			"front":[front+Vector3(0,1.7-front.y,f*span),front],
			"door":[entry+Vector3(-.89,.10,f*4.4),entry],
			"rear":[Vector3(mid.x-.29*span,1.63,mid.y-f*(half.y+span)),Vector3(mid.x,desc[3],mid.y-f*half.y)],
			"flank":[Vector3(mid.x+half.x+half.y*1.12,1.72,mid.y+half.y*.57),Vector3(mid.x+half.x,desc[3],mid.y)],
			"roof":[Vector3(mid.x-.68*half.x,11.+half.x*1.2,mid.y+f*half.y*1.6),Vector3(mid.x,1.2,mid.y)]
		}
		if key=="family_cabin":
			shots.bath_faucet = [Vector3(-.49,1.63,2.39),Vector3(-.94,1.06,5.18)]
		elif key=="cook_shack":
			shots.dining_porch = [Vector3(-9.71,1.7,-12.34),Vector3(-4.93,2.51,-5.67)]
		elif key=="bait_marina":
			shots.lift = [Vector3(8.01,1.64,16.6),Vector3(10.7,3.,7.5)]
		elif key=="gulf_lodge":
			if args.has("quarters"):
				shots.breach = [Vector3(12.34,1.62,5.65),Vector3(16.85,1.38,6.41)]
				shots.bedside = [Vector3(-8.35,1.56,6.33),Vector3(-10.67,1.16,4.66)]
			shots.lobby = [Vector3(-12.32,1.7,18.28),Vector3(-16.62,2.98,9.)]
		elif key=="bunkhouse" and args.has("quarters"):
			shots.ladder = [Vector3(-2.91,1.68,-2.392),Vector3(-4.371,1.278,-4.336)]
		var index := 0
		for r in zone.interior_rooms:
			if r.building!=str(b.name):
				continue
			var xf: Transform3D = b.global_transform.affine_inverse()*zone.global_transform*r.xform
			var s: Vector2 = r.rect.size
			var offset := Vector3(s.x*.3,0,s.y*.15) if s.x>s.y else Vector3(s.x*.15,0,s.y*.3)
			shots["%02d_%s"%[index,r.recipe]] = [xf*(Vector3.UP*1.62+offset),xf*(Vector3.UP*1.16-offset*.65)]
			if args.has("fog") and (key=="headquarters" and index in [5,8,9,10,27] or key=="family_cabin" and index in [3,4] or key=="bunkhouse" and index==2):
				shots["reverse_%02d"%index] = [xf*(Vector3.UP*1.56-offset*.88),xf*(Vector3.UP*1.09+offset*.54)]
			index += 1
		for label: String in shots:
			if args.has("quick") and not label in ["approach","roof","door"] and not label.begins_with("00_") and not label.begins_with("reverse_"):
				continue
			cam.position = b.to_global(shots[label][0])
			cam.look_at(b.to_global(shots[label][1]))
			zone.grade.snap()
			for i in 24:
				await RenderingServer.frame_post_draw
			var samples: Array[float] = []
			var total := 0.
			if label=="approach" and not args.has("quick"):
				for i in 120:
					var started := Time.get_ticks_usec()
					await RenderingServer.frame_post_draw
					var ms := (Time.get_ticks_usec()-started)/1000.
					total += ms
					samples.append(ms)
				samples.sort()
				csv.store_line("%s,%d,%d,%.3f,%.3f,%.3f,%.3f,120"%[key,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),total/120.,samples[113],samples[118],samples[-1]])
			var path := dir+key+"_"+label+".jpg"
			if get_viewport().get_texture().get_image().save_jpg(path,.90)!=OK:
				push_error("Couldn't save "+path)
				errors += 1
		print("CAMP ",key," ",shots.size()," views")
	csv.close()
	cam.free()
