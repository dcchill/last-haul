extends Node
## Compare every replaced street fixture with the original MapBuilding body
## in plan space. No terrain, test profile or running raid required.
const Fittings := preload("res://scripts/world/badlands/river_fittings.gd")
const Building := preload("res://scripts/world/badlands/street_finish.gd")
const TYPES := ["dining_table","coffee_table","sofa","sofa_red","armchair","store_shelf"]
var sites := 0
var pieces := 0
var shapes := 0
var failures := 0
var models := {}

func _ready() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/river_bend.json"))
	# Keep the first fixture library alive across the site checks. The live
	# raid does this automatically through each RoomFittings group's metadata.
	var keep_alive: RefCounted
	for id: String in plan.blocks:
		var block := Building.new()
		var lot: Dictionary = plan.blocks[id]
		block.begin(lot)
		block.serial = int(lot.serial)
		block.tenant = lot.use
		block.family = lot.family
		block.home = lot.family=="house"
		var fittings := Fittings.new(block)
		if not keep_alive:
			keep_alive = fittings.stock
		var original := MapBuilding.new()
		var counts := {}
		for row: Array in lot.furniture:
			var kind: String = row[0]
			if kind not in TYPES:
				continue
			var n := int(counts.get(kind,0))
			counts[kind] = n+1
			var location := "%s %s #%d"%[id,kind,n]
			_check(not KitLib.has(kind) and not PropModels.opens(kind),location+" changed prop interface")
			_check(not lot.containers.values().has(kind),location+" became a live container")
			_check(is_zero_approx(lot.floor_offsets.get(kind,0.)),location+" floor offset")
			block.m.push_at(Vector3(row[1],0,row[2]),Vector3(0,row[3],0))
			original.furnish(kind,block.m.xform,true,"weathered")
			var offsets := {}
			for mesh: Mesh in fittings.batches:
				offsets[mesh] = fittings.batches[mesh].size()
			_check(fittings.install(kind,n),location+" missing replacement")
			if kind in ["coffee_table","armchair","sofa","sofa_red"]:
				var model := fittings.parlor_model(kind,n)
				models[model] = models.get(model,0)+1
				_check_visual(location,kind,fittings,offsets,block.m.xform.affine_inverse())
			block.m.pop()
			pieces += 1
		if not counts.is_empty():
			sites += 1
			fittings.finish()
			_check(block.has_node("RoomFittings"),id+" missing meshes")
			_check(block._bodies.size()==original._bodies.size(),id+" body count")
			for kind: String in original._bodies:
				_compare(id+" "+kind,original._bodies[kind],block._bodies.get(kind))
		block.free()
		original.free()
	_check(sites>0 and shapes>=pieces,"Incomplete floor coverage")
	for id: String in Fittings.Parlor.SIZE:
		_check(models.get(id,0)>=2,id+" missing second installation")
	print("PARLOR ",models)
	print("RIVER FITTINGS  sites ",sites,"  pieces ",pieces,"  boxes ",shapes,"  failures ",failures)
	get_tree().quit(1 if failures else 0)

func _check_visual(label: String, kind: String, fittings: Fittings, offsets: Dictionary, local: Transform3D) -> void:
	# Measure only this slot, including both the seat and the frame of
	# multi-part imports. A good body can otherwise hide a missing mesh.
	var rect := AABB()
	for mesh: Mesh in fittings.batches:
		var transforms: Array = fittings.batches[mesh]
		for index in range(offsets.get(mesh,0),transforms.size()):
			var box: AABB = (local*transforms[index])*mesh.get_aabb()
			rect = rect.merge(box) if rect.has_volume() else box
	_check(rect.has_volume() and absf(rect.position.y)<.002,label+" floor contact")
	var span := Vector2(rect.size.x,rect.size.z)
	var center := rect.get_center()
	_check(absf(center.x)<.002 and absf(center.z)<.002,label+" offset")
	if kind=="coffee_table":
		_check(absf(rect.end.y-.426)<.001 and span.distance_to(Vector2(1.10,.60))<.005,label+" support")
	else:
		var width := .95 if kind=="armchair" else 2.
		_check(span.x<=width+.001 and span.x>=width-.19 and span.y<=.901 and span.y>=.79,label+" footprint")

func _compare(label: String, old: StaticBody3D, body: StaticBody3D) -> void:
	if not body:
		_check(false,label+" absent")
		return
	for meta in ["surface","pen_resist","thickness"]:
		_check(old.get_meta(meta)==body.get_meta(meta),label+" "+meta)
	_check(old.collision_layer==body.collision_layer,label+" layer")
	_check(old.collision_mask==body.collision_mask,label+" mask")
	_check(old.get_child_count()==body.get_child_count(),label+" shape count")
	for i in mini(old.get_child_count(),body.get_child_count()):
		var expected := old.get_child(i) as CollisionShape3D
		var current := body.get_child(i) as CollisionShape3D
		var nameplate := "%s shape %d"%[label,i]
		_check(expected.transform.is_equal_approx(current.transform),nameplate+" transform")
		_check(expected.shape.size.is_equal_approx(current.shape.size),nameplate+" dimensions")
		shapes += 1

func _check(result: bool, detail: String) -> void:
	if not result:
		failures += 1
		push_error(detail)
