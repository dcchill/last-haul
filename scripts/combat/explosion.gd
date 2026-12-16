class_name Explosion
extends Node3D
## One blast: area damage through the existing hit paths and a fixed presentation (flash,
## fireball, smoke column, debris and a scorch mark). Actors take damage through their
## Hitboxes with `apply_hit`, solid bodies (vehicles, aircraft) through `apply_explosion` or
## `apply_ballistic`. Damage falls off with distance and is cut sharply behind solid cover.

const HITBOX_MASK := 1 << 3
const WORLD_MASK := 1 | (1 << 6)
const LIFE_S := 5.5
## Live explosions at once; the oldest is cut short when a new one needs the room.
const MAX_LIVE := 6
const COVER_MULT := 0.22

static var _live: Array = []
static var _fire_mat: StandardMaterial3D
static var _smoke_mat: StandardMaterial3D
static var _spark_mat: StandardMaterial3D

var _t := 0.0
var _light: OmniLight3D
var _ball: MeshInstance3D
var _radius := 5.0

## Deals the blast and shows it. `parent` is any node in the raid's scene. Returns
## {"actors": n, "bodies": n} for tests and logs.
static func blast(parent: Node, pos: Vector3, radius: float, damage: float, pen: float, source: Node, weapon_id := "explosion", noise := 600.0, show := true) -> Dictionary:
	var out := {"actors": 0, "bodies": 0}
	if parent == null or not parent.is_inside_tree():
		return out
	var world := (parent as Node3D).get_world_3d() if parent is Node3D else parent.get_viewport().world_3d
	var space := world.direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sphere
	q.transform = Transform3D(Basis.IDENTITY, pos)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.collision_mask = HITBOX_MASK
	# Nearest hitbox of each actor takes the blast once.
	var best := {}
	for hit in space.intersect_shape(q, 96):
		var hb := hit.collider as Hitbox
		if hb == null or hb.actor == null or not is_instance_valid(hb.actor):
			continue
		# Aircraft.apply_explosion already transfers Rook damage to the cabin.
		if weapon_id == Rocket.ITEM and hb.actor is Player and hb.actor.aircraft != null:
			continue
		var d := hb.global_position.distance_to(pos)
		var key := hb.actor.get_instance_id()
		if not best.has(key) or d < float(best[key].d) or (hb.zone == "torso" and d < float(best[key].d) + 0.4):
			best[key] = {"hb": hb, "d": d}
	for key in best:
		var hb: Hitbox = best[key].hb
		var amount := _falloff(damage, float(best[key].d), radius)
		if amount <= 0.5:
			continue
		if _covered(space, pos, hb.global_position, [hb.get_rid()]):
			amount *= COVER_MULT
		var dir := (hb.global_position - pos).normalized() if hb.global_position.distance_to(pos) > 0.01 else Vector3.UP
		var info := DamageInfo.ballistic(amount, pen, hb.global_position, dir, source, weapon_id)
		info.zone = "torso" if hb.zone == "head" else hb.zone
		info.knockback = clampf(amount / 40.0, 0.0, 6.0)
		if hb.actor.has_method("apply_hit"):
			hb.actor.apply_hit(info, hb)
			out.actors += 1
	var bq := PhysicsShapeQueryParameters3D.new()
	bq.shape = sphere
	bq.transform = q.transform
	bq.collide_with_areas = false
	bq.collide_with_bodies = true
	bq.collision_mask = WORLD_MASK
	var seen := {}
	for hit in space.intersect_shape(bq, 32):
		var body: Object = hit.collider
		if body == null or seen.has(body.get_instance_id()) or not body is RigidBody3D:
			continue
		seen[body.get_instance_id()] = true
		var b := body as RigidBody3D
		var d := b.global_position.distance_to(pos)
		var amount := _falloff(damage, maxf(0.0, d - 1.2), radius)
		if amount <= 0.5:
			continue
		if body.has_method("apply_explosion"):
			body.apply_explosion(amount, pos, source)
		elif body.has_method("apply_ballistic"):
			body.apply_ballistic(DamageInfo.ballistic(amount, pen, b.global_position, (b.global_position - pos).normalized(), source, weapon_id))
		out.bodies += 1
	Stimuli.emit(pos, noise, "explosion", source)
	if show:
		var fx := Explosion.new()
		fx._radius = radius
		var root: Node = Game.raid if Game.raid != null and Game.raid.is_inside_tree() else parent.get_tree().current_scene
		if root == null:
			root = parent
		root.add_child(fx)
		fx.global_position = pos
		Sfx.play_at("power_on", pos, 10.0, noise * 0.4)
		Sfx.play_at("brute_slam", pos, 6.0, noise * 0.25)
	return out

static func _falloff(damage: float, d: float, radius: float) -> float:
	if d >= radius:
		return 0.0
	var x := d / radius
	return damage * pow(1.0 - x, 1.5)

static func _covered(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, skip: Array) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.25, to, WORLD_MASK)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return false
	# A body (a vehicle someone sits in) is not cover from a blast against it.
	return not (hit.collider is RigidBody3D)

# ------------------------------------------------------------------ presentation

static func _mats() -> void:
	if _fire_mat != null:
		return
	_fire_mat = StandardMaterial3D.new()
	_fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fire_mat.albedo_color = Color(1.0, 0.62, 0.22, 0.9)
	_fire_mat.emission_enabled = true
	_fire_mat.emission = Color(1.0, 0.45, 0.12)
	_fire_mat.emission_energy_multiplier = 3.0
	_fire_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_smoke_mat = StandardMaterial3D.new()
	_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke_mat.albedo_color = Color(0.16, 0.15, 0.14, 0.55)
	_smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_smoke_mat.vertex_color_use_as_albedo = true
	_smoke_mat.roughness = 1.0
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.albedo_color = Color(1.0, 0.7, 0.3)
	_spark_mat.emission_enabled = true
	_spark_mat.emission = Color(1.0, 0.6, 0.2)
	_spark_mat.emission_energy_multiplier = 4.0

func _ready() -> void:
	_mats()
	_live.append(self)
	while _live.size() > MAX_LIVE:
		var old = _live.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.62, 0.3)
	_light.omni_range = _radius * 5.0
	_light.light_energy = 9.0
	_light.shadow_enabled = false
	add_child(_light)
	_ball = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 16
	s.rings = 8
	_ball.mesh = s
	_ball.material_override = _fire_mat.duplicate()
	_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.scale = Vector3.ONE * 0.3
	add_child(_ball)
	add_child(_particles(_smoke_mat, 26, 4.5, Vector3(0, 3.0, 0), 2.6, Vector2(1.2, 3.4), Color(0.2, 0.19, 0.18, 0.6)))
	add_child(_particles(_spark_mat, 40, 1.4, Vector3(0, 6.0, 0), 14.0, Vector2(0.05, 0.1), Color(1, 0.7, 0.3, 1), true))
	if is_inside_tree():
		_scorch()

func _particles(mat: Material, n: int, life: float, gravity: Vector3, speed: float, size: Vector2, col: Color, sparks := false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.92
	p.emitting = true
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 75.0 if not sparks else 180.0
	pm.initial_velocity_min = speed * 0.4
	pm.initial_velocity_max = speed
	pm.gravity = gravity if not sparks else Vector3(0, -9.8, 0)
	pm.damping_min = 1.5 if not sparks else 0.2
	pm.damping_max = 3.0 if not sparks else 0.6
	pm.scale_min = size.x
	pm.scale_max = size.y
	pm.color = col
	if not sparks:
		var ramp := Curve.new()
		ramp.add_point(Vector2(0, 0.5))
		ramp.add_point(Vector2(0.3, 1.0))
		ramp.add_point(Vector2(1, 1.6))
		var ct := CurveTexture.new()
		ct.curve = ramp
		pm.scale_curve = ct
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.9))
		fade.set_color(1, Color(1, 1, 1, 0.0))
		var gt := GradientTexture1D.new()
		gt.gradient = fade
		pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new() if not sparks else BoxMesh.new()
	if q is QuadMesh:
		(q as QuadMesh).size = Vector2.ONE
	else:
		(q as BoxMesh).size = Vector3(0.04, 0.04, 0.16)
	q.material = mat
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 40, 40))
	return p

func _scorch() -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, global_position + Vector3.DOWN * 3.0, WORLD_MASK)
	var hit := space.intersect_ray(q)
	if hit.is_empty() or hit.collider is RigidBody3D:
		return
	var d := Decal.new()
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var r := Vector2(x - 31.5, y - 31.5).length() / 32.0
			img.set_pixel(x, y, Color(0.03, 0.025, 0.02, clampf(1.0 - r, 0.0, 1.0) * 0.85))
	d.texture_albedo = ImageTexture.create_from_image(img)
	d.size = Vector3(_radius * 1.1, 2.0, _radius * 1.1)
	var root := Game.raid if Game.raid != null else get_parent()
	root.add_child(d)
	d.global_position = hit.position
	d.upper_fade = 0.2
	d.lower_fade = 0.2

func _process(dt: float) -> void:
	_t += dt
	var k := clampf(_t / 0.35, 0.0, 1.0)
	_ball.scale = Vector3.ONE * lerpf(0.3, _radius * 0.55, sqrt(k))
	var mat := _ball.material_override as StandardMaterial3D
	mat.albedo_color.a = clampf(1.0 - (_t - 0.15) / 0.5, 0.0, 0.9)
	_ball.visible = _t < 0.7
	_light.light_energy = maxf(0.0, 9.0 * (1.0 - _t / 0.6))
	if _t > LIFE_S:
		queue_free()

func _exit_tree() -> void:
	_live.erase(self)
