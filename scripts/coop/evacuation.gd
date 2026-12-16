extends RefCounted
## Attachments are claims on existing pawns. The capsule sweeps toward the
## rescue pose and stays at its last clear position if the path is blocked.
var claims := {}

func seat_point(helper: Player) -> Node:
	var q := PhysicsRayQueryParameters3D.create(helper.eye_pos(),helper.eye_pos()+helper.look_dir()*helper.interaction_range,1|16|64)
	q.collide_with_areas = true
	q.exclude = [helper.get_rid()]
	var hit := helper.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return null
	var point := helper._resolve_interactable(hit.collider)
	if point is VehicleInteractPoint and point.kind=="door" and point.seat_id!="driver":
		return point
	if point is AircraftInteractPoint and point.kind=="seat" and not point.aircraft.has_controls(point.seat_id):
		return point
	return null

func handoff(helper: Player, point: Node) -> bool:
	if helper.down or helper.dead or helper.seated() or helper.traversing() or helper.condition.using_item() or helper.carrying_bulky():
		return false
	if not point or helper.eye_pos().distance_to(point.global_position)>helper.interaction_range+0.75:
		return false
	var v
	var seat: String
	if point is VehicleInteractPoint and point.kind=="door":
		v = point.vehicle
		seat = point.seat_id
		if seat=="driver" or v.access.locked or not v.is_open(point.id) or v.speed_kmh()>Vehicle.EXIT_KMH:
			return false
	elif point is AircraftInteractPoint and point.kind=="seat":
		v = point.aircraft
		seat = point.seat_id
		if v.has_controls(seat) or v.exit_blocker()!="":
			return false
	else:
		return false
	if v.seat(seat).is_empty() or v.is_tipped() or v.has_meta("departed"):
		return false
	if not claims.has(helper):
		var rider = v.occupants.get(seat)
		if not rider is Player or not rider.down or rider.dead:
			return false
		return rider.leave_vehicle() if v is Vehicle else rider.leave_aircraft()
	var patient: Player = claims[helper].patient
	if patient.dead or not patient.down or patient.seated() or v.occupants.has(seat) or patient.global_position.distance_to(point.global_position)>3.0:
		return false
	if v is Vehicle:
		if v.state.destroyed():
			return false
		patient.board(v,seat)
	else:
		patient.board_aircraft(v,seat)
	if not patient.seated():
		return false
	release(helper)
	return true

func toggle(helper: Player, actors: Array, shoulder: bool) -> void:
	if claims.has(helper):
		release(helper)
		return
	if helper.down or helper.dead or helper.seated() or helper.carrying_bulky() or helper.traversing() or helper.condition.using_item() or helper.ui_open:
		return
	var nearest: Player
	var distance := 1.75
	for candidate: Player in actors:
		if not candidate.down or candidate.dead or candidate.seated() or candidate.evacuated != 0 or candidate.has_meta("aid"):
			continue
		var d := helper.global_position.distance_to(candidate.global_position)
		if d >= distance:
			continue
		var query := PhysicsRayQueryParameters3D.create(helper.eye_pos(),candidate.eye_pos(),1|64)
		if not helper.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		distance = d
		nearest = candidate
	if not nearest:
		return
	var mode := 2 if shoulder else 1
	claims[helper] = {"patient":nearest,"hit":helper.condition.damage_taken}
	helper.evacuating = mode
	nearest.evacuated = mode
	helper._cancel_hold()
	helper.helix.end_all()
	helper.rescue_scale = speed(helper,nearest,shoulder)

static func speed(helper: Player, patient: Player, shoulder: bool) -> float:
	var kg := helper.carried_weight()+patient.carried_weight()
	return clampf((0.62 if shoulder else 0.48)/(1.0+kg/80.0),0.18,0.62)

func release(helper: Player) -> void:
	if not claims.has(helper):
		return
	var patient: Player = claims[helper].patient
	claims.erase(helper)
	helper.rescue_scale = 1.0
	helper.evacuating = 0
	patient.evacuated = 0
	patient.velocity = Vector3.ZERO

func step(actors: Dictionary, roster: Dictionary, dt: float) -> void:
	for helper: Player in claims.keys():
		var patient: Player = claims[helper].patient
		var a: Dictionary = roster[actors.find_key(helper)]
		var b: Dictionary = roster[actors.find_key(patient)]
		if not a.live or not b.live or a.state!="alive" or b.state!="down" or helper.dead or helper.down or not patient.down or patient.dead or helper.seated() or patient.seated() or helper.traversing() or helper.swimming() or helper.condition.damage_taken!=claims[helper].hit:
			release(helper)
			continue
		var carry := helper.evacuating==2
		var base := helper.global_position
		var goal := base + helper.global_basis.z*(0.22 if carry else -0.69)
		var space := helper.get_world_3d().direct_space_state
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(goal+Vector3.UP*0.6,goal-Vector3.UP*0.7,1))
		var clearance := PhysicsRayQueryParameters3D.create(base+Vector3.UP*1.25,goal+Vector3.UP*(1.99 if carry else 0.7),1|64)
		if floor_hit.is_empty() or not space.intersect_ray(clearance).is_empty():
			release(helper)
			continue
		goal.y = floor_hit.position.y+0.02
		var change := goal-patient.global_position
		if change.length()>2.1:
			release(helper)
			continue
		var hit := patient.move_and_collide(change.limit_length(4.5*dt))
		if hit and hit.get_normal().y<0.65:
			release(helper)
			continue
		patient.velocity = Vector3.ZERO
		patient.rotation.y = helper.rotation.y
		patient.dpm.state.body_yaw = helper.rotation.y
		patient.head.position.y = 1.46 if carry else 0.99
		if helper.velocity.length()>0.35:
			helper._spend_stamina(dt*(2.5/helper.rescue_scale))
