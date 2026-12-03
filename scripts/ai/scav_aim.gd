class_name ScavAim
extends RefCounted
## Hit chance and shot direction for armed scavs. Pure logic: no scene access and no
## presentation, and all randomness comes in as a RandomNumberGenerator, so a host can
## own the simulation later. The caller does the world ray and passes the visible boxes.

## Rolls every modifier in the plan table, then clamps to the caller's floor and ceiling.
static func chance(base: float, floor: float, ceil: float, ctx: Dictionary) -> float:
	var m := 1.0
	var d := float(ctx.get("distance", 15.0))
	if d < 6.0:
		m *= 1.3
	elif d <= 25.0:
		m *= 1.0
	elif d <= 40.0:
		m *= lerpf(1.0, 0.5, (d - 25.0) / 15.0)
	else:
		m *= 0.4
	if bool(ctx.get("target_sprinting", false)):
		m *= 0.55
	elif bool(ctx.get("target_walking", false)):
		m *= 0.75
	if bool(ctx.get("target_prone", false)):
		m *= 0.65
	elif bool(ctx.get("target_crouched", false)):
		m *= 0.8
	if bool(ctx.get("shooter_moving", false)):
		m *= 0.6
	if bool(ctx.get("shooter_recently_hit", false)) or bool(ctx.get("suppressed", false)):
		m *= 0.7
	if bool(ctx.get("just_spotted", false)):
		m *= 0.6
	return clampf(base * m, floor, ceil)

## A direction from `from`. A hit aims at a visible box (the head by `head_share`),
## leading the target and holding over for drop. A miss aims 0.5-1.2 m outside the
## silhouette and never through a box. `hitboxes` are all the target's boxes, `visible`
## the subset with a clear line from the eye.
static func direction(from: Vector3, hitboxes: Array, visible: Array, head_share: float, speed: float, target_vel: Vector3, hit: bool, rng: RandomNumberGenerator, dt := 1.0 / 60.0) -> Vector3:
	if hit and not visible.is_empty():
		var hb: Hitbox = _pick(visible, head_share, rng)
		return aim_at(from, hb.global_position, target_vel, speed, dt)
	var centre := _centre(hitboxes)
	if centre == Vector3.INF:
		return Vector3.FORWARD
	var t := from.distance_to(centre) / maxf(speed, 1.0)
	var point := centre + target_vel * t
	point.y += 0.5 * Ballistics.GRAVITY * t * (t + dt)
	var side := (point - from).cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var use_up := rng.randf() < 0.5
	var offset := rng.randf_range(0.5, 1.2)
	var dir := (point - from).normalized()
	for _i in 6:
		var aim := point + (Vector3.UP if use_up else side) * offset
		dir = (aim - from).normalized()
		if _clears(from, dir, hitboxes):
			return dir
		offset *= 1.6
	return dir

## Leads a point by the target's velocity over the flight time and holds over for drop.
static func aim_at(from: Vector3, point: Vector3, target_vel: Vector3, speed: float, dt := 1.0 / 60.0) -> Vector3:
	var aim := point
	var t := from.distance_to(aim) / maxf(speed, 1.0)
	aim += target_vel * t
	t = from.distance_to(aim) / maxf(speed, 1.0)
	aim.y += 0.5 * Ballistics.GRAVITY * t * (t + dt)
	return (aim - from).normalized()

static func _pick(visible: Array, head_share: float, rng: RandomNumberGenerator) -> Hitbox:
	var heads: Array = []
	var body: Array = []
	for hb in visible:
		if (hb as Hitbox).zone == "head":
			heads.append(hb)
		else:
			body.append(hb)
	if not heads.is_empty() and rng.randf() < head_share:
		return heads[rng.randi_range(0, heads.size() - 1)]
	if not body.is_empty():
		return body[rng.randi_range(0, body.size() - 1)]
	if not heads.is_empty():
		return heads[rng.randi_range(0, heads.size() - 1)]
	return visible[0]

static func _centre(hitboxes: Array) -> Vector3:
	if hitboxes.is_empty():
		return Vector3.INF
	var c := Vector3.ZERO
	for hb in hitboxes:
		c += (hb as Hitbox).global_position
	return c / hitboxes.size()

static func _clears(from: Vector3, dir: Vector3, hitboxes: Array) -> bool:
	for hb in hitboxes:
		var info := _box_info(hb)
		if _ray_dist(from, dir, info.centre) <= info.radius + 0.05:
			return false
	return true

static func _box_info(hb: Hitbox) -> Dictionary:
	var centre := hb.global_position
	var radius := 0.3
	for c in hb.get_children():
		if c is CollisionShape3D:
			var cs := c as CollisionShape3D
			centre = cs.global_position
			var s := cs.shape
			if s is SphereShape3D:
				radius = (s as SphereShape3D).radius
			elif s is BoxShape3D:
				radius = (s as BoxShape3D).size.length() * 0.5
			elif s is CapsuleShape3D:
				radius = maxf((s as CapsuleShape3D).radius, (s as CapsuleShape3D).height * 0.5)
			break
	return {"centre": centre, "radius": radius}

static func _ray_dist(from: Vector3, dir: Vector3, p: Vector3) -> float:
	var t := maxf(0.0, (p - from).dot(dir))
	return (from + dir * t).distance_to(p)