extends Node3D
## Check the dimensions of clipped profiles and walk the surveyed lane
## centrelines with the same body envelope as the farmhouse route probe.
const Cladding := preload("res://scripts/world/badlands/bend_cladding.gd")
const Lots := preload("res://scripts/world/terrain/cove_settlements.gd")
const Cove := preload("res://scripts/world/terrain/cove_building.gd")
var checks := 0
var failures := 0
var query := PhysicsShapeQueryParameters3D.new()
var space: PhysicsDirectSpaceState3D

func _check(ok: bool,message: String) -> void:
	checks += 1
	if not ok:
		if failures<22:
			print("FAIL ",message)
		failures += 1

func _profiles() -> void:
	for style in [Cladding.Palette.LAP,Cladding.Palette.BATTEN,Cladding.Palette.SHEET]:
		var empty := MeshKit.new()
		Cladding.run(empty,"dry",style,["x",0,1.,1.,.2,.12,1.,1.],.25)
		Cladding.run(empty,"dry",style,["z",0,-1.,1.,.2,.12,.24,1.],.25)
		_check(empty.is_empty(),"Inverted skin")
		for side: float in [-1.,1.]:
			for axis in ["x","z"]:
				var mesh := MeshKit.new()
				Cladding.run(mesh,"dry",style,[axis,0,-.619,.613,.2,.124,1.572,side],.25)
				var s: Dictionary = mesh._surfaces.dry
				var ok := true
				var max_depth := 0.
				for i in s.v.size():
					var v: Vector3 = s.v[i]
					var depth := v.z*side-.1
					max_depth = maxf(max_depth,depth)
					if absf(v.x)>.61601 or v.y<.15199 or v.y>1.44801 or depth<-.00001 or depth>.02201 or not s.n[i].is_normalized():
						ok = false
				_check(ok and max_depth>.018,"Opening clip / edge / normals %s %s %s" % [style,side,axis])

func _step(point: Vector3) -> void:
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
		point+Vector3.UP*.25,point-Vector3.UP*.29,1))
	if floor_hit.is_empty():
		_check(false,"No tread at "+str(point))
		return
	query.transform.origin = floor_hit.position+Vector3.UP*.941
	var hits := space.intersect_shape(query,1)
	_check(hits.is_empty(),str(point)+" obstructed by "+("" if hits.is_empty() else str(hits[0].collider.get_path())))

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_profiles()
	Profile.save_path = "user://lane_probe_%d.json" % OS.get_process_id()
	Profile.new_profile()
	var cond := Raid.roll_conditions(1,[],"woodlands")
	var rng := RandomNumberGenerator.new()
	rng.seed = cond.seed
	var zone := Raid.make_zone("woodlands") as ZoneWoodlands
	add_child(zone)
	zone.build(rng,cond)
	var centre := Vector3(-2143,222,290)
	zone.terrain._ensure_solid(centre,2,100)
	zone.terrain._stream_plants(centre,true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	space = get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = .32
	body.height = 1.78
	query.shape = body
	query.collision_mask = 1
	for lane in Lots.LANES:
		var strokes := 0
		for shape in zone.map_data.shapes:
			if shape.get("road",false) and shape.get("points")==PackedVector2Array(lane):
				strokes += 1
		_check(strokes==1,"Missing or duplicated FIELD OS stroke")
		for i in range(1,lane.size()):
			var steps := ceili(lane[i-1].distance_to(lane[i])/.2)
			for k in steps+1:
				var p: Vector2 = lane[i-1].lerp(lane[i],float(k)/steps)
				_step(Vector3(p.x,zone.terrain.height_at(p.x,p.y),p.y))
	var count := 0
	for lot in zone.get_node("Settlements").get_children():
		if lot is Cove and lot.town and lot.title!="Chapel":
			count += 1
			var fall := maxf(.025,-lot.land(lot.w-1.49,-lot.d-2.32)+.016)
			for i in range(4,23):
				var d := .12*i
				_step(lot.to_global(Vector3(lot.w-1.49,-fall*minf(1.,d/2.32),-lot.d-d)))
	_check(count==9,"Receiving doors %s" % count)
	_check(zone.containers.is_empty(),"Exploration loot")
	print("Clearance checks ",checks," failures ",failures)
	zone.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if failures>0 else 0)
