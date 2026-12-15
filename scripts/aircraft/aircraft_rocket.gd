class_name AircraftRocket
extends Node3D
## An unguided rocket: boosts to its top speed, falls under gravity and bursts on whatever it
## meets or at the end of its motor's life. Shared by aircraft rocket pods and Redline's
## disposable anti-vehicle launchers. Swept with a ray each tick, so it cannot pass through
## thin walls at speed.

const MASK := 1 | (1 << 3) | (1 << 6)
const ARM_S := 0.12

var vel := Vector3.ZERO
var accel := 200.0
var max_speed := 400.0
var life := 6.0
var damage := 400.0
var radius := 6.0
var pen := 60.0
var weapon_id := "rocket"
var noise := 700.0
var shooter: Node = null
## The launcher's own body, ignored until the rocket is clear of it.
var launcher: CollisionObject3D = null
var _t := 0.0
var _done := false
var _trail: GPUParticles3D
var _flare: OmniLight3D

func setup(w: Dictionary, who: Node, from_body: CollisionObject3D) -> void:
	accel = float(w.get("accel", 200.0))
	max_speed = float(w.get("max_speed", 400.0))
	life = float(w.get("life_s", 6.0))
	damage = float(w.get("damage", 400.0))
	radius = float(w.get("radius", 6.0))
	pen = float(w.get("pen", 60.0))
	weapon_id = String(w.get("id", "rocket"))
	noise = float(w.get("noise", 700.0))
	shooter = who
	launcher = from_body

func launch(at: Vector3, dir: Vector3, carrier_velocity := Vector3.ZERO) -> void:
	global_position = at
	vel = carrier_velocity + dir.normalized() * maxf(30.0, max_speed * 0.22)
	look_at(at + dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)

func _ready() -> void:
	var body := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.035
	c.bottom_radius = 0.035
	c.height = 0.9
	c.radial_segments = 8
	body.mesh = c
	body.rotation.x = PI * 0.5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.33, 0.3)
	m.metallic = 0.4
	m.roughness = 0.6
	body.material_override = m
	add_child(body)
	_flare = OmniLight3D.new()
	_flare.light_color = Color(1.0, 0.7, 0.35)
	_flare.omni_range = 6.0
	_flare.light_energy = 2.5
	_flare.position = Vector3(0, 0, 0.5)
	add_child(_flare)
	_trail = GPUParticles3D.new()
	_trail.amount = 48
	_trail.lifetime = 1.6
	_trail.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.gravity = Vector3(0, 0.6, 0)
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.8
	pm.spread = 25.0
	pm.scale_min = 0.25
	pm.scale_max = 0.6
	var fade := Gradient.new()
	fade.set_color(0, Color(0.85, 0.83, 0.8, 0.5))
	fade.set_color(1, Color(0.6, 0.6, 0.6, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = fade
	pm.color_ramp = gt
	_trail.process_material = pm
	var q := QuadMesh.new()
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.vertex_color_use_as_albedo = true
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = sm
	_trail.draw_pass_1 = q
	_trail.position = Vector3(0, 0, 0.5)
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)

func _physics_process(dt: float) -> void:
	if _done:
		return
	_t += dt
	var speed := vel.length()
	if _t < life * 0.6 and speed < max_speed:
		vel += vel.normalized() * accel * dt
	vel.y -= 9.8 * dt
	var from := global_position
	var to := from + vel * dt
	var q := PhysicsRayQueryParameters3D.create(from, to, MASK)
	q.collide_with_areas = true
	var skip: Array[RID] = []
	if launcher != null and is_instance_valid(launcher) and _t < 1.0:
		skip.append(launcher.get_rid())
	q.exclude = skip
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and _t >= ARM_S:
		global_position = hit.position
		_burst(hit.position - vel.normalized() * 0.3)
		return
	global_position = to
	if vel.length() > 0.1:
		look_at(to + vel, Vector3.UP if absf(vel.normalized().y) < 0.98 else Vector3.RIGHT)
	if _t >= life:
		_burst(global_position)

func _burst(at: Vector3) -> void:
	_done = true
	Explosion.blast(self, at, radius, damage, pen, shooter, weapon_id, noise)
	_flare.visible = false
	for c in get_children():
		if c is MeshInstance3D:
			c.visible = false
	_trail.emitting = false
	# The trail lingers briefly where it was drawn.
	get_tree().create_timer(1.8).timeout.connect(queue_free)
