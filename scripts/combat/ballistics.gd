class_name Ballistics
extends Node3D
## Stepped projectile simulation: travel time, drop, damage falloff, hit zones via
## hitbox areas, armor checks and basic penetration of thin cover.
## World colliders may carry meta: surface (concrete/metal/wood/grass/glass/flesh),
## pen_resist (penetration needed to pass, default: impenetrable), thickness (m).

const GRAVITY := 9.8
const MAX_LIFE := 2.5
const MASK := 1 | (1 << 3) | (1 << 6)

## Tracer cross-section: the core and its glow sleeve, in metres at close range.
const TRACER_CORE := 0.022
const TRACER_GLOW := 0.075
## Minimum on-screen width: cross-section grows with camera distance (m per m)
## so a distant streak stays a few pixels wide instead of vanishing.
const TRACER_MIN_ANGLE := 0.0035
const TRACER_MAX_LEN := 9.0

var _projectiles: Array = []
var _tracer_mesh: Mesh
var _tracer_glow: Mesh

func _ready() -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3(TRACER_CORE, TRACER_CORE, 1.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.93, 0.72, 1.0)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.82, 0.45)
	m.emission_energy_multiplier = 6.0
	m.disable_fog = true
	bm.material = m
	_tracer_mesh = bm
	# Additive sleeve around the core: reads as a hot glowing streak even
	# without scene glow, and against bright sky.
	var gm := BoxMesh.new()
	gm.size = Vector3(TRACER_GLOW, TRACER_GLOW, 1.0)
	var g := StandardMaterial3D.new()
	g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g.albedo_color = Color(1.0, 0.6, 0.22, 0.45)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	g.emission_enabled = true
	g.emission = Color(1.0, 0.55, 0.2)
	g.emission_energy_multiplier = 3.0
	g.disable_fog = true
	gm.material = g
	_tracer_glow = gm

## Spawns a projectile. `origin` is the aim point (eye); `visual_from` is the muzzle.
func fire(origin: Vector3, dir: Vector3, ammo: Dictionary, weapon_id: String, shooter: Node, visual_from: Vector3, tracer := true, headshot := false, no_damage := false) -> void:
	var p := {
		"pos": origin, "vel": dir * float(ammo.get("velocity", 400.0)),
		"dmg": float(ammo.get("damage", 20.0)), "pen": float(ammo.get("pen", 10.0)),
		"falloff": ammo.get("falloff", [20, 60, 0.5]), "dist": 0.0, "life": 0.0,
		"shooter": shooter, "weapon": weapon_id, "tracer": null, "vis_off": visual_from - origin, "vis_start": visual_from,
		"headshot": headshot, "no_damage": no_damage,
	}
	if tracer:
		var t := MeshInstance3D.new()
		t.mesh = _tracer_mesh
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Hidden until the first simulation step places it; an unoriented box
		# would otherwise render for a frame lying along world Z (sideways).
		t.visible = false
		var glow := MeshInstance3D.new()
		glow.mesh = _tracer_glow
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(glow)
		add_child(t)
		t.global_transform = _tracer_xform(visual_from, visual_from + dir * 0.05)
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
	var guard := 0
	while guard < 4:
		guard += 1
		var q := PhysicsRayQueryParameters3D.create(from, to, MASK)
		q.collide_with_areas = true
		q.exclude = excl
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var seg: float = from.distance_to(hit.position)
		p.dist += seg
		var dir: Vector3 = p.vel.normalized()
		var col: Object = hit.collider
		if col is Hitbox:
			if is_instance_valid(p.shooter) and Game.raid and not Game.raid.are_hostile(p.shooter, col.actor):
				excl.append(hit.rid)
				from = hit.position + dir * 0.01
				continue
			_hit_actor(p, col, hit.position, dir)
			return false
		var surface: String = col.get_meta("surface", "concrete") if col else "concrete"
		Effects.impact(self, hit.position, hit.normal, surface)
		Stimuli.emit(hit.position, 11.0, "impact", p.shooter)
		if col != null and col.has_method("apply_ballistic") and not p.no_damage:
			col.apply_ballistic(DamageInfo.ballistic(p.dmg * _falloff_mult(p), p.pen, hit.position, dir, p.shooter, p.weapon))
		var resist: float = col.get_meta("pen_resist", 9999.0) if col else 9999.0
		if p.pen > resist:
			var thick: float = col.get_meta("thickness", 0.15)
			p.pen -= resist
			p.dmg *= 0.55
			from = hit.position + dir * (thick + 0.02)
			Effects.impact(self, from, dir, surface)
			excl.append(hit.rid)
			continue
		if surface == "metal" and randf() < 0.25:
			Sfx.play_at("ricochet", hit.position, -6.0, 35.0)
		return false
	p.dist += from.distance_to(to)
	p.pos = to
	if p.tracer != null and is_instance_valid(p.tracer):
		var t: MeshInstance3D = p.tracer
		# Tracer converges from the muzzle offset to the true path.
		p.vis_off = p.vis_off * maxf(0.0, 1.0 - dt * 12.0)
		var head: Vector3 = to + p.vis_off
		var vdir: Vector3 = p.vel.normalized()
		var length := clampf(p.vel.length() * dt * 2.0, 0.8, TRACER_MAX_LEN)
		var tail: Vector3 = head - vdir * length
		# Never extend the streak back past the muzzle: early on it spans
		# muzzle -> head, so it visibly leaves the barrel along the shot.
		if (head - p.vis_start).dot(vdir) < length:
			tail = p.vis_start
		if head.distance_to(tail) > 0.05:
			t.global_transform = _tracer_xform(tail, head)
			t.visible = true
	return true

## Transform that stretches the unit-length tracer box from tail to head.
func _tracer_xform(tail: Vector3, head: Vector3) -> Transform3D:
	var d := head - tail
	var n := d.normalized()
	var up := Vector3.UP if absf(n.y) < 0.99 else Vector3.RIGHT
	# Widen with distance from the camera so far streaks keep a visible width.
	var w := 1.0
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		var far := cam.global_position.distance_to((tail + head) * 0.5)
		w = maxf(1.0, far * TRACER_MIN_ANGLE / TRACER_CORE)
	var b := Basis.looking_at(n, up) * Basis.from_scale(Vector3(w, w, d.length()))
	return Transform3D(b, (tail + head) * 0.5)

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
