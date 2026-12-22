extends RefCounted
## Physical clearance of openings, treads and return landings. Deliberately
## separate from the navmesh so collision failures have local coordinates.
var failures := 0
var tests := 0
var doors := 0
var flights := 0
var rooms := 0
var space: PhysicsDirectSpaceState3D
var capsule := PhysicsShapeQueryParameters3D.new()

func run(zone: Node3D) -> int:
	space = zone.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = .32
	body.height = Player.STAND_H
	capsule.shape = body
	capsule.collision_mask = 1
	for block in zone.get_children():
		if not block is MapBuilding:
			continue
		if block.code in ["C04","F06"]:
			_transfer_routes(block)
		for d in block.decks:
			for w in d.walls:
				for gap in w[5]:
					if gap[2] == "glass":
						continue
					doors += 1
					for offset in [-.64,0,.64]:
						var pos := Vector3(gap[0],d.y,w[1]+offset) if w[0]==0 else Vector3(w[1]+offset,d.y,gap[0])
						if gap[2] == "stair":
							pos.y += minf(0,offset)*(35.0/54.0)
						_sample(block,pos,"opening",gap[2]=="stair")
			for room in d.rooms:
				rooms += 1
				_sample(block,Vector3((room[1]+room[3])*.5,d.y,(room[2]+room[4])*.5),room[0])
			var runs: Array = []
			for spec in d.stairs:
				runs.append([spec,d.y])
			for riser in d.get("risers",[]):
				var step := float(riser[3])/float(riser[4])
				for j in int(riser[4]):
					runs.append([[riser[0],riser[1],riser[2],step,riser[5]],j*step])
			for run in runs:
				var spec: Array = run[0]
				var a := Vector3(spec[0],run[1],spec[1])
				var b := a+Vector3(0,spec[3]*.5,spec[2]*spec[4])
				var c := a+Vector3.UP*float(spec[3])
				flights += 2
				for j in 13:
					_sample(block,a.lerp(b,j/12.0)-Vector3.RIGHT,"outbound",true)
					_sample(block,b.lerp(c,j/12.0)+Vector3.RIGHT,"return",true)
				for j in [-1,0,1]:
					_sample(block,b+Vector3(j,0,.84*spec[2]),"landing")
				_sample(block,a+Vector3(-1,0,-.64*spec[2]),"bottom step")
				_sample(block,c+Vector3(1,0,-.64*spec[2]),"top step")
	print("WALK ",tests," capsule checks, ",doors," openings, ",flights," flights, ",rooms," room centres, failures ",failures)
	return failures

func _transfer_routes(block: Node3D) -> void:
	var w: float = block.footprint.size.x*.5
	var d: float = block.footprint.size.y*.5
	# A curtain, cart or return panel must not sever the service approach.
	# Probe the canopy both ways and the actual stands beside the racks.
	for side in [-1,1]:
		for i in 7:
			_yard(block,Vector3(0,0,side*(d+.71+.55*i)),"gate")
		for i in 9:
			_yard(block,Vector3(side*lerpf(0,w-2.21,i/8.0),0,side*(d+1.811)),"cart lane")
		_yard(block,Vector3(side*(w-2.12),0,side*(d+2.21)),"handoff")
	if block.code=="C04":
		_sample(block,Vector3(6.959,0,-5.28),"rinse stand")
	else:
		_sample(block,Vector3(-5.05,0,-1.618),"scrub stand")

func _yard(block: Node3D, pos: Vector3, label: String) -> void:
	# The laundry backs onto a grade rising away from the receiving doors.
	var p := block.global_transform*pos
	pos.y = block.get_parent().terrain.height_at(p.x,p.z)-block.global_position.y
	_sample(block,pos,label,true)

func _sample(block: Node3D, pos: Vector3, label: String, slope := false) -> void:
	var p := block.global_transform*pos
	tests += 1
	var q := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.3,p-Vector3.UP*.31,1)
	var ground := space.intersect_ray(q)
	if ground.is_empty() or absf(ground.position.y-p.y) > .17 or ground.normal.y < .7:
		failures += 1
		if failures<25:
			push_error("%s %s %s no floor at %s hit %s" % [block.name,label,pos,p,ground])
		return
	capsule.transform = Transform3D(Basis.IDENTITY,ground.position+Vector3.UP*(Player.STAND_H*.5+(.083 if slope else .015)))
	var hits := space.intersect_shape(capsule,1)
	if hits.size():
		failures += 1
		if failures<25:
			push_error("%s %s %s blocked at %s by %s" % [block.name,label,pos,p,hits[0].collider.get_path()])
