class_name Rocket
extends AircraftRocket
## Raid-owned projectile. A free shot never acquires a target in flight.
const ITEM := "launcher_rook"
const RANGE := 300.0
const RADIUS := 7.0
const TURN_RATE := PI / 3.0
const BREAK_ANGLE := PI / 4.0

class Lock:
	const SECONDS := 1.25
	var candidate: Aircraft
	var elapsed := 0.0

	func clear() -> void:
		candidate = null
		elapsed = 0.0

	func progress() -> float:
		return minf(elapsed / SECONDS, 1.0)

	func locked() -> Aircraft:
		return candidate if elapsed >= SECONDS and Rocket.live(candidate) else null

	func scan(who: Node3D, origin: Vector3, forward: Vector3, dt: float) -> void:
		var best: Aircraft
		var score := cos(deg_to_rad(5.0))
		for node in who.get_tree().get_nodes_in_group("aircraft"):
			var craft := node as Aircraft
			if not Rocket.live(craft):
				continue
			var alignment := forward.dot(origin.direction_to(Rocket.aim_point(craft)))
			if alignment > score and visible_from(who, origin, craft):
				best = craft
				score = alignment
		track(best, dt)

	func visible_from(who: Node3D, origin: Vector3, craft: Aircraft) -> bool:
		if not Rocket.live(craft) or craft.get_world_3d() != who.get_world_3d():
			return false
		var dist := origin.distance_to(Rocket.aim_point(craft))
		if dist > RANGE or dist < 0.1:
			return false
		var q := PhysicsRayQueryParameters3D.create(origin, Rocket.aim_point(craft), Explosion.WORLD_MASK)
		if who is CollisionObject3D:
			q.exclude = [who.get_rid()]
		var hit := who.get_world_3d().direct_space_state.intersect_ray(q)
		return hit.is_empty() or hit.collider == craft

	func track(craft: Aircraft, dt: float) -> void:
		if not is_instance_valid(candidate) or craft != candidate:
			clear()
			candidate = craft
		if craft != null:
			elapsed += dt

var target: Aircraft
var direction: Vector3
var remaining := RANGE * 1.3
var skip: Array[RID] = []

## The aircraft origin is at ground level, below the collision hull.
static func aim_point(craft: Aircraft) -> Vector3:
	return craft.to_global(craft.center_of_mass)

static func live(craft: Aircraft) -> bool:
	return is_instance_valid(craft) and craft.is_inside_tree() and not craft.wrecked and craft.state.health > 0.0

static func spawn(parent: Node, who: Node3D, origin: Vector3, heading: Vector3, craft: Aircraft = null, no_damage := false) -> Rocket:
	var shot := Rocket.new()
	var ammo := ItemDB.ammo("ammo_rook")
	shot.shooter = who
	shot.weapon_id = ITEM
	shot.target = craft
	shot.direction = heading.normalized()
	shot.max_speed = float(ammo.velocity)
	shot.radius = RADIUS
	shot.damage = 0.0 if no_damage else float(ammo.damage)
	shot.pen = float(ammo.pen)
	if who is CollisionObject3D:
		shot.skip.append(who.get_rid())
	if who is Player and who.vehicle != null:
		shot.skip.append(who.vehicle.get_rid())
	for hb in who.find_children("*", "Hitbox", true, false):
		shot.skip.append(hb.get_rid())
	parent.add_child(shot)
	shot.launch(origin, heading)
	if live(craft):
		craft.flare_deployed.connect(shot._lose_lock)
		var pilot := craft.pilot() as Player
		if pilot != null and pilot.condition != null:
			pilot.condition.notice.emit("Incoming rocket · [%s] flare (%d ready)" % [Game.binding_label("aircraft_flare"), craft.flares_ready()], "info")
	return shot

func _lose_lock() -> void:
	target.flare_deployed.disconnect(_lose_lock)
	target = null

## Keep the pod rocket's trail and blast, with straight or locked flight and
## immediate world collision so even nearby cover stops a handheld shot.
func _physics_process(dt: float) -> void:
	if _done:
		return
	var origin := global_position
	if live(target):
		var toward := origin.direction_to(aim_point(target))
		var angle := direction.angle_to(toward)
		if angle > BREAK_ANGLE:
			_lose_lock()
		elif angle > 0.00001:
			direction = direction.slerp(toward, minf(1.0, TURN_RATE * dt / angle)).normalized()
	elif is_instance_valid(target) and target.flare_deployed.is_connected(_lose_lock):
		_lose_lock()
	else:
		target = null
	vel = direction * max_speed
	var travel := minf(remaining, max_speed * dt)
	var dest := origin + direction * travel
	look_at(dest, Vector3.RIGHT if absf(direction.y) > 0.99 else Vector3.UP)
	var q := PhysicsRayQueryParameters3D.create(origin, dest, MASK, skip)
	q.collide_with_areas = true
	q.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		global_position = hit.position
		if not is_instance_valid(shooter):
			shooter = null
		_burst(hit.position)
		return
	global_position = dest
	remaining -= travel
	if remaining <= 0.0:
		queue_free()
