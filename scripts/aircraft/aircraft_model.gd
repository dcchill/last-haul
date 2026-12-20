class_name AircraftModel
extends Node3D
## Draws an Aircraft from its GLB: rotors that give way to blur discs as they spin up, doors,
## external stores, paint with grime and wear, damage smoke, fire and sparks, lights, the
## searchlight, muzzle flashes, rotor wash, sound and distance detail. Reads the aircraft's
## state and never changes it.

const DISC_SHADER := preload("res://shaders/rotor_disc.gdshader")
## Rotor speed (revolutions a second) at full rpm, as drawn. The real blades turn faster; the
## disc carries the motion past the speed a frame can show.
const MAIN_REV_S := 6.5
const TAIL_REV_S := 22.0
const BLADES_UNTIL := 0.5
const DETAIL_M := 150.0
const INTERIOR_M := 45.0
const ROTOR_M := 1500.0
const WASH_HEIGHT := 16.0
const WASH_VIEW_M := 320.0

var aircraft: Aircraft
var root: Node3D
var main_rotor: Node3D
var main_blades: Node3D
var main_disc: GeometryInstance3D
var tail_rotor: Node3D
var tail_blades: Node3D
var tail_disc: GeometryInstance3D
var doors: Dictionary = {}
var benches: Node3D
var pylons: Array[Node3D] = []
var stores: Dictionary = {}  # node name -> Node3D
var cyclic: Node3D
var collective_lever: Node3D
var searchlight: SpotLight3D
var _paint_mats: Array[ShaderMaterial] = []
var _trim_mats: Array[ShaderMaterial] = []
var _all_mats: Array[Material] = []
var _main_angle := 0.0
var _tail_angle := 0.0
var _disc_spin := 0.0
var _smoke: GPUParticles3D
var _fire: GPUParticles3D
var _sparks: GPUParticles3D
var _wash: GPUParticles3D
var _wash_mat: ParticleProcessMaterial
var _flashes: Dictionary = {}
var _nav: Array[OmniLight3D] = []
var _beacon: OmniLight3D
var _beacon_t := 0.0
var _spark_t := 0.0
var _audio_rotor: AudioStreamPlayer3D
var _audio_turbine: AudioStreamPlayer3D
var _audio_wind: AudioStreamPlayer3D
var _door_rest: Dictionary = {}
var _cyclic_rest := Transform3D.IDENTITY
var _collective_rest := Transform3D.IDENTITY
var _wrecked := false

func setup(a: Aircraft) -> void:
	aircraft = a
	name = "Model"
	var m: Dictionary = a.def.model
	var scene := load(String(m.scene)) as PackedScene
	if scene == null:
		push_error("AircraftModel: cannot load %s" % m.scene)
		return
	root = scene.instantiate()
	add_child(root)
	main_rotor = _find(String(m.main_rotor))
	main_blades = _find(String(m.get("main_blades", "")))
	main_disc = _find(String(m.get("main_disc", ""))) as GeometryInstance3D
	tail_rotor = _find(String(m.tail_rotor))
	tail_blades = _find(String(m.get("tail_blades", "")))
	tail_disc = _find(String(m.get("tail_disc", ""))) as GeometryInstance3D
	for id: String in (m.get("doors", {}) as Dictionary):
		var d := _find(String(m.doors[id]))
		if d != null:
			doors[id] = d
			_door_rest[id] = d.transform
	benches = _find(String(m.get("benches", "")))
	for mount in m.get("pylons", {}).values():
		var support := _find(mount)
		if support:
			pylons.append(support)
	for store: String in (m.get("stores", {}) as Dictionary):
		for side in ["L", "R"]:
			var n := _find(String(m.stores[store]) + side)
			if n != null:
				stores[String(m.stores[store]) + side] = n
	cyclic = _find(String(m.get("cyclic", "")))
	collective_lever = _find(String(m.get("collective", "")))
	if cyclic:
		_cyclic_rest = cyclic.transform
	if collective_lever:
		_collective_rest = collective_lever.transform
	_materials()
	_discs()
	_detail_ranges()
	_effects()
	_lights()
	_sounds()
	refresh()

func _find(n: String) -> Node3D:
	if n == "" or root == null:
		return null
	return root.find_child(n, true, false) as Node3D

# ------------------------------------------------------------------ materials

## Swaps the GLB's flat materials for the project's PBR surfaces, by material name. Paint and
## trim are this aircraft's own copies, so its grime and colour are its own.
func _materials() -> void:
	var made := {}
	for mi: MeshInstance3D in _meshes(root):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var key := src.resource_name if src != null else ""
			if not made.has(key):
				made[key] = _material_for(key, src)
			if made[key] != null:
				mi.set_surface_override_material(i, made[key])

func _material_for(key: String, src: Material) -> Material:
	var base := key.get_slice(".", 0)
	var mat: Material = null
	match base:
		"Paint":
			mat = _pbr("pbr_metal_painted_olive")
			_paint_mats.append(mat)
		"Trim":
			mat = _pbr("pbr_metal_painted_black")
			_trim_mats.append(mat)
		"Metal":
			mat = _pbr("pbr_steel@aged")
		"Dark":
			mat = _pbr("pbr_metal_painted_black@aged")
		"Rubber":
			mat = _pbr("pbr_rubber")
		"Seat":
			mat = _pbr("pbr_fabric_olive@aged") if PbrLib.is_key("pbr_fabric_olive") else _pbr("pbr_fabric")
		"Interior":
			mat = _pbr("pbr_plastic_black@aged") if PbrLib.is_key("pbr_plastic_black") else _pbr("pbr_plastic")
		"Glass":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.62, 0.68, 0.7, 0.16)
			g.roughness = 0.05
			g.metallic_specular = 0.85
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat = g
		"Gauge", "Lamp":
			var e := StandardMaterial3D.new()
			e.albedo_color = (src as StandardMaterial3D).albedo_color if src is StandardMaterial3D else Color(0.9, 0.85, 0.7)
			e.emission_enabled = true
			e.emission = e.albedo_color
			e.emission_energy_multiplier = 0.6
			e.roughness = 0.3
			mat = e
		"Disc":
			return null
		_:
			if src != null:
				mat = src.duplicate()
	if mat != null:
		_all_mats.append(mat)
	return mat

func _pbr(key: String) -> ShaderMaterial:
	var m := PbrLib.get_mat(key, PbrLib.Mapping.OBJECT)
	var copy := (m as ShaderMaterial).duplicate() as ShaderMaterial if m is ShaderMaterial else null
	if copy == null:
		var fallback := ShaderMaterial.new()
		fallback.shader = PbrLib.SHADER
		return fallback
	return copy

## Applies the paint, grime and wear of the aircraft's state.
func _apply_paint() -> void:
	var st := aircraft.state
	var p := AircraftDB.paint(st.paint_id)
	if p.is_empty():
		return
	var col := Color(p.color[0], p.color[1], p.color[2])
	var trim := Color(p.trim[0], p.trim[1], p.trim[2]) if p.has("trim") else col.darkened(0.4)
	var dirt := clampf(st.dirt, 0.0, 1.0)
	var wear := clampf(st.wear, 0.0, 1.0)
	var hurt := clampf((0.7 - st.health_frac()) / 0.7, 0.0, 1.0)
	for m in _paint_mats + _trim_mats:
		m.set_shader_parameter("tint", col if m in _paint_mats else trim)
		m.set_shader_parameter("grime", 0.18 + dirt * 0.5 + hurt * 0.2)
		m.set_shader_parameter("dust", dirt * 0.35)
		m.set_shader_parameter("streaks", 0.15 + dirt * 0.5)
		m.set_shader_parameter("chips", wear * 0.75 + hurt * 0.35)
		m.set_shader_parameter("fade", wear * 0.45)
		m.set_shader_parameter("rust_stain", wear * 0.12)
		m.set_shader_parameter("roughness_add", 0.04 + dirt * 0.12)
		m.set_shader_parameter("value_mul", 1.0 if not _wrecked else 0.22)
		if _wrecked:
			m.set_shader_parameter("grime", 1.0)
			m.set_shader_parameter("desaturate", 0.85)

# ------------------------------------------------------------------ rotors

func _discs() -> void:
	for disc in [main_disc, tail_disc]:
		if disc == null:
			continue
		var m := ShaderMaterial.new()
		m.shader = DISC_SHADER
		var counts: Dictionary = aircraft.def.model.get("blade_count", {})
		m.set_shader_parameter("blade_count", float(counts.get("main", 4) if disc == main_disc else counts.get("tail", 2)))
		disc.material_override = m
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.set_instance_shader_parameter("opacity", 0.0)

func _detail_ranges() -> void:
	for mi: MeshInstance3D in _meshes(root):
		var n := String(mi.name)
		var path := String(root.get_path_to(mi))
		if path.begins_with(String(aircraft.def.model.get("lod", "Lod1"))) or n.begins_with("Lod"):
			mi.visibility_range_begin = DETAIL_M
			mi.visibility_range_begin_margin = 8.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			continue
		if path.begins_with(String(aircraft.def.model.main_rotor)):
			# A spinning main rotor is most of what a distant helicopter is.
			mi.visibility_range_end = ROTOR_M
		elif path.begins_with(String(aircraft.def.model.tail_rotor)):
			mi.visibility_range_end = DETAIL_M * 2.0
		elif path.contains("Interior") or n.contains("Gauge") or path.contains("Cockpit"):
			mi.visibility_range_end = INTERIOR_M
		else:
			mi.visibility_range_end = DETAIL_M
		mi.visibility_range_end_margin = 8.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

static func _meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out

# ------------------------------------------------------------------ effects

func _effects() -> void:
	var anchors: Dictionary = aircraft.def.model.anchors
	_smoke = _emitter(AircraftDB.vec(anchors.engine_smoke), 60, 3.2, Color(0.35, 0.35, 0.34, 0.5), Vector2(0.6, 1.8), Vector3(0, 1.2, 0), false)
	_fire = _emitter(AircraftDB.vec(anchors.engine_smoke), 50, 0.8, Color(1.0, 0.55, 0.18, 0.9), Vector2(0.3, 0.9), Vector3(0, 2.0, 0), true)
	_sparks = _emitter(AircraftDB.vec(anchors.engine_smoke), 24, 0.6, Color(1, 0.75, 0.35, 1), Vector2(0.03, 0.06), Vector3(0, -6, 0), true)
	_sparks.one_shot = true
	_sparks.explosiveness = 0.9
	_wash = GPUParticles3D.new()
	_wash.name = "RotorWash"
	_wash.amount = 90
	_wash.lifetime = 1.8
	_wash.local_coords = false
	_wash.emitting = false
	_wash_mat = ParticleProcessMaterial.new()
	_wash_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	_wash_mat.emission_ring_axis = Vector3.UP
	_wash_mat.emission_ring_radius = 4.5
	_wash_mat.emission_ring_inner_radius = 1.5
	_wash_mat.emission_ring_height = 0.1
	_wash_mat.direction = Vector3(1, 0.25, 0)
	_wash_mat.spread = 180.0
	_wash_mat.flatness = 0.85
	_wash_mat.initial_velocity_min = 4.0
	_wash_mat.initial_velocity_max = 11.0
	_wash_mat.radial_accel_min = 3.0
	_wash_mat.radial_accel_max = 7.0
	_wash_mat.damping_min = 2.0
	_wash_mat.damping_max = 4.0
	_wash_mat.gravity = Vector3(0, 0.4, 0)
	_wash_mat.scale_min = 0.8
	_wash_mat.scale_max = 2.4
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.add_point(0.2, Color(1, 1, 1, 0.45))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = fade
	_wash_mat.color_ramp = gt
	_wash.process_material = _wash_mat
	_wash.draw_pass_1 = _billboard(false)
	_wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wash.visibility_aabb = AABB(Vector3(-20, -4, -20), Vector3(40, 12, 40))
	add_child(_wash)
	_wash.top_level = true
	for pylon in ["left", "right"]:
		var at := AircraftDB.vec(anchors.get("muzzle_" + pylon, [0, 1, -1.5]))
		var f := OmniLight3D.new()
		f.light_color = Color(1.0, 0.72, 0.38)
		f.omni_range = 5.0
		f.light_energy = 0.0
		f.position = at
		add_child(f)
		_flashes[pylon] = {"light": f, "t": 0.0}

func _billboard(emissive: bool) -> QuadMesh:
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _puff()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if emissive else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.roughness = 1.0
	if emissive:
		m.emission_enabled = true
		m.emission = Color(1.0, 0.5, 0.15)
		m.emission_energy_multiplier = 2.5
	q.material = m
	return q

static var _puff_tex: GradientTexture2D

## A soft round puff, so smoke, fire and rotor wash read as billows rather than squares.
static func _puff() -> GradientTexture2D:
	if _puff_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.add_point(0.45, Color(1, 1, 1, 0.55))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		_puff_tex = GradientTexture2D.new()
		_puff_tex.gradient = g
		_puff_tex.fill = GradientTexture2D.FILL_RADIAL
		_puff_tex.fill_from = Vector2(0.5, 0.5)
		_puff_tex.fill_to = Vector2(1.0, 0.5)
		_puff_tex.width = 64
		_puff_tex.height = 64
	return _puff_tex

func _emitter(at: Vector3, n: int, life: float, col: Color, size: Vector2, gravity: Vector3, emissive: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.position = at
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 30.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 2.0
	pm.gravity = gravity
	pm.scale_min = size.x
	pm.scale_max = size.y
	pm.color = col
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = fade
	pm.color_ramp = gt
	p.process_material = pm
	p.draw_pass_1 = _billboard(emissive)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-12, -6, -12), Vector3(24, 30, 24))
	add_child(p)
	return p

func _lights() -> void:
	var anchors: Dictionary = aircraft.def.model.anchors
	for pair in [["nav_left", Color(1.0, 0.1, 0.06)], ["nav_right", Color(0.1, 1.0, 0.25)]]:
		var l := OmniLight3D.new()
		l.light_color = pair[1]
		l.omni_range = 1.1
		l.light_energy = 0.0
		l.shadow_enabled = false
		l.position = AircraftDB.vec(anchors[pair[0]])
		add_child(l)
		_nav.append(l)
	_beacon = OmniLight3D.new()
	_beacon.light_color = Color(1.0, 0.15, 0.08)
	_beacon.omni_range = 5.0
	_beacon.light_energy = 0.0
	_beacon.position = AircraftDB.vec(anchors.beacon)
	add_child(_beacon)
	searchlight = SpotLight3D.new()
	searchlight.name = "SearchlightBeam"
	searchlight.position = AircraftDB.vec(anchors.searchlight)
	searchlight.rotation = Vector3(deg_to_rad(-18.0), 0.0, 0.0)
	searchlight.spot_range = 170.0
	searchlight.spot_angle = 14.0
	searchlight.spot_attenuation = 0.7
	searchlight.light_energy = 0.0
	searchlight.light_color = Color(1.0, 0.95, 0.85)
	searchlight.light_volumetric_fog_energy = 0.6
	searchlight.visible = false
	add_child(searchlight)

func _sounds() -> void:
	if not aircraft.is_inside_tree() and Engine.get_main_loop() == null:
		return
	_audio_rotor = Sfx.make_loop_3d(_cue("rotor_loop", "generator_loop"), -60.0, 900.0)
	_audio_turbine = Sfx.make_loop_3d(_cue("turbine_loop", "hum_loop"), -60.0, 300.0)
	_audio_wind = Sfx.make_loop_3d("wind_loop", -60.0, 80.0)
	for s in [_audio_rotor, _audio_turbine, _audio_wind]:
		if s != null:
			s.position = Vector3(0, 2.4, 0.2)
			add_child(s)

static func _cue(want: String, fallback: String) -> String:
	return want if Sfx.has_cue(want) else fallback

# ------------------------------------------------------------------ state

## Re-reads the stores, paint and damage stage. Call after anything about them changes.
func refresh() -> void:
	if root == null:
		return
	var st := aircraft.state
	var fitted := {}
	var transport := st.loadout_id == "transport"
	if benches:
		benches.visible = transport
	for mount in pylons:
		mount.visible = not transport
	var map: Dictionary = aircraft.def.model.get("stores", {})
	for pylon: String in st.stores:
		var side := "L" if pylon == "left" else "R"
		fitted[String(map.get(String(st.stores[pylon].weapon), "")) + side] = true
	for n: String in stores:
		(stores[n] as Node3D).visible = fitted.has(n) and not _wrecked
	_apply_paint()
	# Smoke thickens and darkens band by band; flames show once the airframe is critical.
	var stage := clampi(st.stage(), 0, AircraftState.DESTROYED_STAGE)
	_smoke.emitting = stage >= 1 or _wrecked
	var pm := _smoke.process_material as ParticleProcessMaterial
	var shade: float = [0.62, 0.48, 0.3, 0.16, 0.08, 0.06][stage]
	pm.color = Color(shade, shade, shade * 0.97, 0.3 + stage * 0.09)
	_smoke.amount_ratio = [0.0, 0.25, 0.55, 0.85, 1.0, 1.0][stage]
	_fire.emitting = stage == 4 and not _wrecked

func set_wrecked(on: bool) -> void:
	_wrecked = on
	if main_blades:
		main_blades.visible = not on
	if main_disc:
		main_disc.visible = false
	if tail_disc:
		tail_disc.visible = false
	if on and main_rotor:
		# Broken off near the hub: what is left sags at odd angles.
		main_rotor.rotation = Vector3(deg_to_rad(7.0), randf() * TAU, deg_to_rad(-4.0))
	searchlight.visible = false
	for l in _nav:
		l.light_energy = 0.0
	_beacon.light_energy = 0.0
	_wash.emitting = false
	refresh()

## Fire, then smoke, as a wreck burns out (`left` 1 → 0).
func burn(left: float) -> void:
	_fire.emitting = left > 0.05
	_fire.amount_ratio = clampf(left * 1.3, 0.0, 1.0)
	_smoke.emitting = true

func hit_spark(at: Vector3, dir: Vector3) -> void:
	if not is_inside_tree():
		return
	Effects.impact(get_tree().current_scene if Game.raid == null else Game.raid, at, -dir, "metal")

func muzzle_flash(pylon: String) -> void:
	if _flashes.has(pylon):
		_flashes[pylon].t = 0.05

# ------------------------------------------------------------------ per frame

func _process(dt: float) -> void:
	if root == null or aircraft == null:
		return
	var fl := aircraft.flight
	var rpm := fl.rpm
	# Rotors: true blades while slow, a disc once a frame can no longer show them.
	_main_angle = fmod(_main_angle + rpm * MAIN_REV_S * TAU * dt, TAU)
	_tail_angle = fmod(_tail_angle + rpm * TAIL_REV_S * TAU * dt, TAU)
	_disc_spin = fmod(_disc_spin + rpm * 0.7 * TAU * dt, TAU)
	if main_rotor and not _wrecked:
		main_rotor.rotation.y = _main_angle if rpm < BLADES_UNTIL else _disc_spin
	if tail_rotor and not _wrecked:
		tail_rotor.rotation.x = _tail_angle if rpm < BLADES_UNTIL * 0.6 else _disc_spin * 2.0
	if main_blades and not _wrecked:
		main_blades.visible = rpm < BLADES_UNTIL + 0.05
	if tail_blades and not _wrecked:
		tail_blades.visible = rpm < BLADES_UNTIL * 0.6
	if main_disc and not _wrecked:
		var o := clampf((rpm - 0.3) / 0.4, 0.0, 1.0)
		main_disc.visible = o > 0.01
		main_disc.set_instance_shader_parameter("opacity", o)
	if tail_disc and not _wrecked:
		var o2 := clampf((rpm - 0.15) / 0.3, 0.0, 1.0)
		tail_disc.visible = o2 > 0.01
		tail_disc.set_instance_shader_parameter("opacity", o2)
	for id: String in doors:
		var d: Node3D = doors[id]
		var swing := 1.0 if aircraft.shows_open(id) else 0.0
		var side := -1.0 if id.ends_with("l") else 1.0
		var target := (_door_rest[id] as Transform3D).rotated_local(Vector3.UP, side * swing * deg_to_rad(70.0))
		d.transform = d.transform.interpolate_with(target, clampf(dt * 8.0, 0.0, 1.0))
	var input := aircraft.pilot_input
	if cyclic:
		var stick := Vector2.ZERO
		if input != null:
			stick = Vector2(-input.move.y, input.move.x) if input.directional else input.cyclic
		cyclic.transform = _cyclic_rest.rotated_local(Vector3.RIGHT, -stick.x * 0.22).rotated_local(Vector3.BACK, -stick.y * 0.22)
	if collective_lever:
		collective_lever.transform = _collective_rest.rotated_local(Vector3.RIGHT, fl.collective * 0.35)
	for pylon: String in _flashes:
		var f: Dictionary = _flashes[pylon]
		f.t = maxf(0.0, float(f.t) - dt)
		(f.light as OmniLight3D).light_energy = 3.5 if float(f.t) > 0.0 else 0.0
	var powered := rpm > 0.2 and not _wrecked
	for l in _nav:
		l.light_energy = 0.25 if powered else 0.0
	_beacon_t += dt
	_beacon.light_energy = 2.2 if powered and fmod(_beacon_t, 1.2) < 0.09 else 0.0
	searchlight.visible = aircraft.searchlight_on and not _wrecked and rpm > 0.1
	searchlight.light_energy = 9.0 if searchlight.visible else 0.0
	_sparks_tick(dt)
	_wash_tick()
	_sound_tick(dt)

func _sparks_tick(dt: float) -> void:
	if aircraft.state.stage() < 2 or _wrecked:
		return
	_spark_t -= dt
	if _spark_t <= 0.0:
		_spark_t = randf_range(1.2, 4.0) / float(aircraft.state.stage() - 1)
		_sparks.restart()
		_sparks.emitting = true

## Dust, spray or snow kicked up below the rotor while it is low and spinning, only where a
## camera is near enough to see it.
func _wash_tick() -> void:
	var fl := aircraft.flight
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var near := cam != null and cam.global_position.distance_to(aircraft.global_position) < WASH_VIEW_M
	var on := near and not _wrecked and fl.rpm > 0.55 and is_finite(fl.agl) and fl.agl < WASH_HEIGHT
	_wash.emitting = on
	if not on:
		return
	var strength := clampf((1.0 - fl.agl / WASH_HEIGHT) * (fl.rpm - 0.5) * 2.0, 0.0, 1.0)
	_wash.amount_ratio = strength
	_wash.global_position = fl.ground_point + Vector3.UP * 0.2
	var col := Color(0.45, 0.39, 0.3)
	if WaterBody.submersion(get_tree(), fl.ground_point + Vector3.UP * 0.05) > 0.0:
		col = Color(0.85, 0.88, 0.9)
	elif Game.raid != null and String(Game.raid.conditions.get("zone", "")) == "whiteout":
		col = Color(0.92, 0.94, 0.97)
	_wash_mat.color = col
	_wash_mat.emission_ring_radius = 3.5 + fl.agl * 0.35

func _sound_tick(_dt: float) -> void:
	if _audio_rotor == null:
		return
	var fl := aircraft.flight
	var rpm := fl.rpm
	var load := fl.load_frac
	var db := linear_to_db(clampf(rpm, 0.0001, 1.0)) * 1.6
	_audio_rotor.volume_db = -60.0 if rpm < 0.03 else db + 8.0 + load * 4.0
	_audio_rotor.pitch_scale = clampf(0.45 + rpm * 0.6, 0.3, 1.2)
	_audio_turbine.volume_db = -60.0 if rpm < 0.03 or not fl.engine_on else db - 2.0
	_audio_turbine.pitch_scale = clampf(0.6 + rpm * 0.7 + load * 0.1, 0.4, 1.5)
	var air := aircraft.speed_mps()
	_audio_wind.volume_db = -60.0 if air < 8.0 else linear_to_db(clampf(air / 60.0, 0.01, 1.0)) - 4.0
	for s in [_audio_rotor, _audio_turbine, _audio_wind]:
		if not s.playing and s.volume_db > -55.0:
			s.play()
		elif s.playing and s.volume_db <= -55.0:
			s.stop()
