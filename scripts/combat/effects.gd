class_name Effects
extends RefCounted
## Impact and gore feedback: debris/dust particles, bullet-hole decals and sounds.

const MAX_DECALS := 90
static var _decals: Array = []
static var _hole_tex: Texture2D
static var _blood_tex: Texture2D
static var _particle_mesh: Mesh

const SURFACE := {
	"concrete": {"color": Color(0.55, 0.54, 0.5), "sound": "impact_concrete", "count": 10, "decal": true},
	"metal": {"color": Color(0.9, 0.75, 0.45), "sound": "impact_metal", "count": 6, "decal": true},
	"wood": {"color": Color(0.45, 0.32, 0.2), "sound": "impact_wood", "count": 9, "decal": true},
	"grass": {"color": Color(0.32, 0.28, 0.2), "sound": "impact_wood", "count": 8, "decal": false},
	"glass": {"color": Color(0.75, 0.82, 0.82), "sound": "impact_metal", "count": 8, "decal": true},
	"flesh": {"color": Color(0.35, 0.04, 0.04), "sound": "impact_flesh", "count": 12, "decal": false},
	"armor": {"color": Color(0.35, 0.33, 0.28), "sound": "impact_armor", "count": 10, "decal": false},
}

static func _tex() -> void:
	if _hole_tex != null:
		return
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var blood := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			var core := 1.0 if d < 0.28 else 0.0
			img.set_pixel(x, y, Color(0.05, 0.05, 0.05, maxf(core, a * a * 0.55)))
	var n := FastNoiseLite.new()
	n.frequency = 0.09
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			var v := n.get_noise_2d(x, y) * 0.5 + 0.5
			var a := clampf((1.0 - d) * 1.6 - (1.0 - v) * 0.9, 0.0, 1.0)
			# Dried toward red-brown at the edges, darker where it pooled.
			blood.set_pixel(x, y, Color(0.17, 0.03, 0.02).lerp(Color(0.26, 0.09, 0.05), clampf(d * 1.4 - 0.3, 0.0, 1.0)) * Color(1, 1, 1, a * 0.9))
	_hole_tex = ImageTexture.create_from_image(img)
	_blood_tex = ImageTexture.create_from_image(blood)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.025, 0.025, 0.025)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	bm.material = m
	_particle_mesh = bm

static func impact(parent: Node, pos: Vector3, normal: Vector3, surface: String) -> void:
	_tex()
	var s: Dictionary = SURFACE.get(surface, SURFACE.concrete)
	var root: Node = parent.get_tree().current_scene if parent.is_inside_tree() else parent
	if Game.raid:
		root = Game.raid
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = int(s.count)
	p.lifetime = 0.7
	p.explosiveness = 0.95
	p.mesh = _particle_mesh
	p.direction = Vector3(0, 0, 1)
	p.spread = 40.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	p.color = s.color
	root.add_child(p)
	p.global_position = pos + normal * 0.02
	if normal.length() > 0.01:
		var up := Vector3.UP if absf(normal.normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
		p.look_at(p.global_position + normal, up)
		p.rotate_object_local(Vector3.UP, PI)
	p.emitting = true
	p.finished.connect(p.queue_free)
	Sfx.play_at(s.sound, pos, -4.0 if surface != "flesh" else 0.0, 40.0)
	if s.decal:
		_decal(root, pos, normal, _hole_tex, 0.07)

static func blood_splat(parent: Node, pos: Vector3) -> void:
	_tex()
	_decal(parent, pos + Vector3.UP * 0.1, Vector3.UP, _blood_tex, randf_range(0.5, 0.9))

static func _decal(root: Node, pos: Vector3, normal: Vector3, tex: Texture2D, size: float) -> void:
	var d := Decal.new()
	d.texture_albedo = tex
	d.size = Vector3(size, 0.12, size)
	d.cull_mask = 1
	root.add_child(d)
	d.global_position = pos
	var n := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	# Decal projects along its -Y; align Y to the surface normal.
	var x := n.cross(Vector3.FORWARD if absf(n.dot(Vector3.FORWARD)) < 0.99 else Vector3.RIGHT).normalized()
	var z := x.cross(n).normalized()
	d.global_basis = Basis(x, n, z).rotated(n, randf() * TAU)
	_decals.append(d)
	while _decals.size() > MAX_DECALS:
		var old = _decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()
