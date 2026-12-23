extends RefCounted
## Survey the actual registered footprints, including the occupied lower decks.
## Replaying with the previous furniture library must give identical camera poses.
const Layouts := preload("res://tools/maps/whiteout/layouts.gd")
const KINDS := ["armchair","sofa","sofa_red","coffee_table"]
const SAMPLE := ["A01_0_staff_break","F02_0_living_1","F05_0_reading","B2-06_0_reading_room"]
const PILOT := SAMPLE + ["A01_0_hr_director","A01_2_private_lounge","F01_2_family_suite","F02_1_living_3"]
var body := PhysicsShapeQueryParameters3D.new()
var space: PhysicsDirectSpaceState3D

func _stand(point: Vector3) -> bool:
	body.transform = Transform3D(Basis.IDENTITY,point+Vector3.UP*(Player.STAND_H*.5+.015))
	return space.intersect_shape(body,1).is_empty()

func _check_slot(review: Node, slot: Dictionary, kind: String, deck_y: float, name: String) -> void:
	var seating = review.zone.fitout.seating
	var size: Vector3 = Props.entry(kind).cols[0][1]
	var bounds := AABB()
	for part: Array in seating.stock.parts(slot.model,slot.dye):
		var shape: AABB = part[1]*part[0].get_aabb()
		bounds = bounds.merge(shape) if bounds.has_volume() else shape
	review.check(bounds.has_volume(),name+" missing mesh")
	review.check(absf(slot.base.origin.y+bounds.position.y-deck_y)<.001,name+" floor")
	var footprint := Rect2(-size.x*.5,-size.z*.5,size.x,size.z).grow(.001)
	review.check(footprint.encloses(Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)),name+" footprint")
	if kind=="coffee_table":
		review.check(absf(bounds.end.y-.426)<.001,name+" surface")
		if slot.papers!="":
			var detail: Array = seating._paper(slot.papers)
			var pages: AABB = detail[1]*detail[0].get_aabb()
			review.check(absf(pages.position.y-bounds.end.y)<.002,name+" unsupported paper")
			review.check(footprint.encloses(Rect2(pages.position.x,pages.position.z,pages.size.x,pages.size.z)),name+" paper overhang")

func _close(xf: Transform3D, target: Vector3, kind: String, room: Rect2, b: Node3D) -> Vector3:
	var radius := 1.95 if kind.begins_with("sofa") else 1.42
	for length: float in [radius,radius+.38,radius-.22,radius+.85,radius+1.3]:
		for angle: float in [.21,-.21,0.,.49,-.49,.81,-.81,1.15,-1.15,1.48,-1.48]:
			var point := xf*Vector3(sin(angle)*length,0,cos(angle)*length)
			var local := b.to_local(point)
			if not room.grow(-.46).has_point(Vector2(local.x,local.z)) or not _stand(point):
				continue
			var eye := point+Vector3.UP*1.62
			var ray := PhysicsRayQueryParameters3D.create(eye,eye.lerp(target,.64),1|64)
			if space.intersect_ray(ray).is_empty():
				return eye
	return Vector3.ZERO

func compose(review: Node) -> Dictionary:
	var zone = review.zone
	var capsule := CapsuleShape3D.new()
	capsule.radius = .32
	capsule.height = Player.STAND_H
	body.shape = capsule
	body.collision_mask = 1|64
	space = zone.get_world_3d().direct_space_state
	var views := {}
	var rows := []
	var total := 0
	for b in zone.survey.catalogue.values():
		var items: Dictionary = zone.fitout.interiors[b.code]
		for kind in KINDS:
			total += items.get(kind,[]).size()
		for deck in b.decks:
			for r in deck.rooms:
				var id := "%s_%d_%s"%[b.code,b.decks.find(deck),String(r[0]).to_snake_case().replace("'","")]
				if review.args.has("pilot") and id not in PILOT:
					continue
				var rect := Rect2(r[1],r[2],r[3]-r[1],r[4]-r[2])
				var frame := Layouts.room_frame(b,deck,r)
				var depth: float = rect.size[1-int(r[5])]
				for kind: String in KINDS:
					var index := 0
					for xf: Transform3D in items.get(kind,[]):
						if absf(xf.origin.y-deck.y)>.15 or not rect.has_point(Vector2(xf.origin.x,xf.origin.z)):
							continue
						if not views.has(id):
							var gate := frame*Vector3(0,0,depth*.5-.76)
							if not _stand(gate):
								gate = frame*Vector3(0,0,depth*.5-1.96)
							review.check(_stand(gate),"Blocked entry "+id)
							var center := frame*Vector3(0,.78,-.67)
							views[id] = [gate.x,gate.y+1.62,gate.z,center.x,center.y,center.z]
						var name := "%s_%s_%d"%[id,kind,index]
						var slot := {"model":kind,"dye":"","papers":""}
						if not review.args.has("baseline"):
							slot = zone.fitout.seating.rooms[b.code][xf]
							# Avoid preloading distant properties ahead of a streaming benchmark.
							if DisplayServer.get_name()=="headless":
								_check_slot(review,slot,kind,deck.y,name)
							else:
								review.check(is_equal_approx(slot.base.origin.y,deck.y),name+" floor")
						var at: Transform3D = b.global_transform*xf
						at.origin.y = frame.origin.y
						var target := at*Vector3(0,.41 if kind=="coffee_table" else .56,0)
						var eye := _close(at,target,kind,rect,b)
						review.check(eye!=Vector3.ZERO,"Blocked camera "+name)
						views[name] = [eye.x,eye.y,eye.z,target.x,target.y,target.z]
						rows.append([b.code,r[0],kind,name,id,xf.origin.x,xf.origin.y,xf.origin.z,xf.basis.get_euler().y,slot.model,slot.dye,slot.papers,b.decks.find(deck)])
						index += 1
	if not review.args.has("pilot"):
		review.check(rows.size()==total,"Incomplete parlor survey")
	views.merge(Layouts.views(zone,{"lounge":Layouts.SHOTS.lounge}))
	var output := FileAccess.open(review.folder.path_join("views.json"),FileAccess.WRITE)
	output.store_string(JSON.stringify(views," ",false))
	output.close()
	output = FileAccess.open(review.folder.path_join("seats.json"),FileAccess.WRITE)
	output.store_string(JSON.stringify(rows," ",false))
	output.close()
	print("PARLORS ",rows.size()," / ",total," views ",views.size()," failures ",review.failures)
	return views
