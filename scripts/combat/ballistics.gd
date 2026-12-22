class_name Ballistics
extends Node3D
signal surface_impact(body: Node, point: Vector3)
## Stepped projectile simulation: travel time, drop, damage falloff, hit zones via
## hitbox areas, armor checks and basic penetration of thin cover.
## World colliders may carry meta: surface (concrete/metal/wood/grass/glass/flesh),
## pen_resist (penetration needed to pass, default: impenetrable), thickness (m).

const GRAVITY := 9.8
const MAX_LIFE := 2.5
const MASK := 1 | (1 << 3) | (1 << 6)

const TRACER_MAX_LEN := 9.0

var _projectiles: Array = []
var _tracer_mesh := QuadMesh.new()

func _ready() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/tracer.gdshader")
	_tracer_mesh.material = material
	# The shader expands the local Z segment into a camera-facing ribbon.
	_tracer_mesh.custom_aabb = AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)

## Spawns a projectile at the muzzle. A clipped muzzle resolves its cover contact on the first step.
func fire(origin: Vector3, dir: Vector3, ammo: Dictionary, weapon_id: String, shooter: Node, visual_from: Vector3, tracer := true, headshot := false, no_damage := false, muzzle_block := {}) -> void:
	var p := {
		"pos": origin, "vel": dir * float(ammo.get("velocity", 400.0)),
		"dmg": float(ammo.get("damage", 20.0)), "pen": float(ammo.get("pen", 10.0)),
		"falloff": ammo.get("falloff", [20, 60, 0.5]), "dist": 0.0, "life": 0.0,
		"shooter": shooter, "weapon": weapon_id, "tracer": null, "vis_off": visual_from - origin, "vis_start": visual_from,
		"headshot": headshot, "no_damage": no_damage,
		"impact_burst": ammo.get("impact_burst", false),
		"muzzle_block": muzzle_block,
	}
	if tracer and muzzle_block.is_empty():
		var t := MeshInstance3D.new()
		t.mesh = _tracer_mesh
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.visible = false
		t.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(t)
		p.tracer = t
	_projectiles.append(p)

func _physics_process(dt: float) -> void:
	if _projectiles.is_empty():
		return
	var space := get_world_3d().direct_space_state
	var keep: Array = []
	for p in _projectiles:
		if _step(p, dt, space):
			keep.append(p)
		elif p.tracer != null and is_instance_valid(p.tracer):
			p.tracer.queue_free()
	_projectiles = keep

func _step(p: Dictionary, dt: float, space: PhysicsDirectSpaceState3D) -> bool:
	p.life += dt
	if p.life > MAX_LIFE:
		return false
	var from: Vector3 = p.pos
	p.vel.y -= GRAVITY * dt
	var to: Vector3 = from + p.vel * dt
	var excl := []
	if is_instance_valid(p.shooter) and p.shooter is CollisionObject3D:
		excl.append(p.shooter.get_rid())
	if p.shooter is Player and (p.shooter as Player).vehicle != null:
		excl.append((p.shooter as Player).vehicle.get_rid())
	if p.shooter is Player and (p.shooter as Player).aircraft != null:
		excl.append((p.shooter as Player).aircraft.get_rid())
	var block: Dictionary = p.muzzle_block
	var muzzle_blocked := is_instance_valid(block.get("collider"))
	var guard := 0
	while guard < 4:
		guard += 1
		var hit := block
		if not muzzle_blocked:
			var q := PhysicsRayQueryParameters3D.create(from, to, MASK)
			q.collide_with_areas = true
			q.exclude = excl
			hit = space.intersect_ray(q)
		if hit.is_empty():
			break
		if not muzzle_blocked:
			p.dist += from.distance_to(hit.position)
		var dir: Vector3 = p.vel.normalized()
		var normal: Vector3 = -dir if (hit.normal as Vector3).is_zero_approx() else hit.normal
		var col: Object = hit.collider
		if col is Hitbox:
			if not p.no_damage and Game.raid and col.actor is Scavenger and col.actor.state != Scavenger.S.DEAD:
				Game.raid.provoke_redline(p.shooter, col.actor)
			if is_instance_valid(p.shooter) and Game.raid and not Game.raid.are_hostile(p.shooter, col.actor):
				excl.append(hit.rid)
				from = hit.position + dir * 0.01
				continue
		# Only the first solid contact gets a burst, even through thin cover.
		if p.impact_burst:
			Effects.impact_burst(self, hit.position, normal)
			p.impact_burst = false
		if col is Hitbox:
			_finish_tracer(p, hit.position)
			_hit_actor(p, col, hit.position, dir)
			return false
		var surface: String = col.get_meta("surface", "concrete") if col else "concrete"
		Effects.impact(self, hit.position, normal, surface)
		if col is StaticBody3D:
			surface_impact.emit(col, hit.position)
		Stimuli.emit(hit.position, 11.0, "impact", p.shooter)
		if col != null and col.has_method("apply_ballistic") and not p.no_damage:
			col.apply_ballistic(DamageInfo.ballistic(p.dmg * _falloff_mult(p), p.pen, hit.position, dir, p.shooter, p.weapon))
		var resist: float = col.get_meta("pen_resist", 9999.0) if col else 9999.0
		if not muzzle_blocked and p.pen > resist:
			var thick: float = col.get_meta("thickness", 0.15)
			p.pen -= resist
			p.dmg *= 0.55
			from = hit.position + dir * (thick + 0.02)
			Effects.impact(self, from, dir, surface)
			excl.append(hit.rid)
			continue
		_finish_tracer(p, hit.position)
		if surface == "metal" and randf() < 0.25:
			Sfx.play_at("ricochet", hit.position, -6.0, 35.0)
		return false
	p.dist += from.distance_to(to)
	if is_instance_valid(p.tracer):
		var offset: Vector3 = p.vis_off * maxf(0.0, 1.0 - dt * 12.0)
		_draw_tracer(p, to + offset)
		p.vis_off = offset
	p.pos = to
	return true

func _draw_tracer(p: Dictionary, head: Vector3) -> void:
	var t: MeshInstance3D = p.tracer
	# Follow the visual path into contact, including the last bit of muzzle offset.
	var previous: Vector3 = p.pos + p.vis_off
	var tail := head.move_toward(previous, TRACER_MAX_LEN)
	if not t.visible or head.distance_squared_to(p.vis_start) <= TRACER_MAX_LEN * TRACER_MAX_LEN:
		tail = p.vis_start
	var segment := head - tail
	if segment.length_squared() < 0.0001:
		t.hide()
		return
	var up := Vector3.RIGHT if absf(segment.normalized().y) > 0.99 else Vector3.UP
	var frame := Basis.looking_at(segment.normalized(), up) * Basis.from_scale(Vector3(1, 1, segment.length()))
	t.global_transform = Transform3D(frame, (tail + head) * 0.5)
	t.show()

func _finish_tracer(p: Dictionary, hit: Vector3) -> void:
	if not is_instance_valid(p.tracer):
		return
	# Even a first-tick hit needs a rendered frame at the contact point.
	var t: MeshInstance3D = p.tracer
	_draw_tracer(p, hit)
	p.tracer = null
	var fade := t.create_tween()
	fade.tween_method(func(value: float): t.set_instance_shader_parameter("intensity", value), 1.0, 0.0, 0.075)
	fade.tween_callback(t.queue_free)

func _falloff_mult(p: Dictionary) -> float:
	var f: Array = p.falloff
	var d: float = p.dist
	if d <= float(f[0]):
		return 1.0
	if d >= float(f[1]):
		return float(f[2])
	return lerpf(1.0, float(f[2]), (d - float(f[0])) / (float(f[1]) - float(f[0])))

func _hit_actor(p: Dictionary, hb: Hitbox, pos: Vector3, dir: Vector3) -> void:
	var actor := hb.actor
	if actor == null or not is_instance_valid(actor) or not actor.has_method("apply_hit"):
		return
	var damage: float = p.dmg * _falloff_mult(p)
	if p.headshot and hb.zone != "head":
		damage *= 3.0 / hb.multiplier
	var info := DamageInfo.ballistic(0.0 if p.no_damage else damage, p.pen, pos, dir, p.shooter, p.weapon)
	info.zone = "head" if p.headshot else hb.zone
	var res: Dictionary = actor.apply_hit(info, hb)
	Effects.impact(self, pos, -dir, "armor" if info.blocked_by_armor else "flesh")
	if is_instance_valid(p.shooter) and p.shooter is Player and p.shooter.weapons != null:
		var kind := "kill" if res.get("killed", false) else ("armor" if info.blocked_by_armor else ("head" if info.zone == "head" else "hit"))
		p.shooter.weapons.on_projectile_hit(kind, actor)
