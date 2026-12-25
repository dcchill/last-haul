class_name ZoneGrade
extends Node
## Per-district colour temperature and atmosphere (Art Direction Bible, Palette and
## Lighting). Each district has a mood: fog colour and density, ambient level and
## volumetric haze. The camera's position blends between moods with soft
## edges; inside a furnished room the interior mood takes over, so the flashlight and
## practical lights dominate while a faint ambient term keeps layouts readable.
## Rooms by recipe: clinical rooms run cold green, contamination rooms red-black,
## and the rest yellow-brown.

## Rect is (x, z) on the ground plane. Moods are for daylight; dusk and night darken them.
const PERIMETER_DISTRICTS := [
	{"rect": Rect2(-205, -146, 315, 156), "mood": "campus"},
	{"rect": Rect2(-331, 47, 449, 149), "mood": "neighborhood"},
	{"rect": Rect2(195, -160, 110, 145), "mood": "office"},
	{"rect": Rect2(192, 55, 120, 135), "mood": "city"},
]
## fog: fog colour; dens: fog density multiplier; amb: ambient multiplier;
## haze: volumetric fog density (light beams).
const MOODS := {
	"borealis": {"fog": Color(0.48, 0.59, 0.75), "dens": 1.0, "amb": 1.0, "haze": 0.0016},
	"outskirts": {"fog": Color(0.55, 0.58, 0.55), "dens": 1.0, "amb": 1.0, "haze": 0.003},
	"campus": {"fog": Color(0.54, 0.59, 0.57), "dens": 1.05, "amb": 1.0, "haze": 0.003},
	"neighborhood": {"fog": Color(0.57, 0.58, 0.54), "dens": 1.0, "amb": 1.0, "haze": 0.003},
	"office": {"fog": Color(0.54, 0.57, 0.61), "dens": 1.0, "amb": 1.0, "haze": 0.003},
	"city": {"fog": Color(0.60, 0.57, 0.50), "dens": 1.1, "amb": 1.0, "haze": 0.004},
	"interior": {"fog": Color(0.20, 0.18, 0.15), "dens": 0.35, "amb": 0.45, "haze": 0.012},
	"clinical": {"fog": Color(0.16, 0.19, 0.18), "dens": 0.35, "amb": 0.45, "haze": 0.012},
	"contaminated": {"fog": Color(0.12, 0.05, 0.04), "dens": 0.5, "amb": 0.32, "haze": 0.018},
	# Everglades: silted greens in the wetland, washed-out salt haze on the coast, rust at the depot.
	"swamp": {"fog": Color(0.50, 0.55, 0.47), "dens": 1.15, "amb": 1.0, "haze": 0.004},
	"coast": {"fog": Color(0.58, 0.60, 0.58), "dens": 0.85, "amb": 1.0, "haze": 0.002},
	"depot": {"fog": Color(0.55, 0.54, 0.47), "dens": 1.05, "amb": 1.0, "haze": 0.003},
	# Shipping Terminal: cold sea mist over the port, a damper green under the pines.
	"harbor": {"fog": Color(0.53, 0.575, 0.58), "dens": 1.05, "amb": 1.12, "haze": 0.006},
	"pines": {"fog": Color(0.48, 0.55, 0.52), "dens": 1.3, "amb": 1.08, "haze": 0.007},
	# Eidolon substructure: drowned and unpowered, failing circuits, and the live core.
	"sub_dark": {"fog": Color(0.045, 0.055, 0.052), "dens": 0.75, "amb": 0.2, "haze": 0.022},
	"sub_flicker": {"fog": Color(0.12, 0.13, 0.12), "dens": 0.5, "amb": 0.3, "haze": 0.016},
	"core": {"fog": Color(0.07, 0.15, 0.15), "dens": 0.45, "amb": 0.38, "haze": 0.016},
}
const CLINICAL := ["ward", "icu", "nurse", "er", "radiology", "pharmacy", "restroom", "bath"]
const CONTAMINATED := ["biolab", "isolation", "cold", "lab"]
const SUB_DARK := ["flooded", "nest", "crawlway"]
const SUB_FLICKER := ["service", "cooling"]
const CORE := ["core"]
## Width of the blend band around a district, metres.
const EDGE := 35.0
const ROOM_CHECK := 0.2

var zone: ZoneOutdoor
var env: Environment
var base_density := 0.01
var base_ambient := 0.3
var outdoor_gi_fill := 0.0
## How far the day has gone toward dusk and then night, 0..1 each (see DayCycle).
var late := 0.0
var night := 0.0
var base_scatter := 0.0
## Cloud drift speed, from the raid's wind.
var sky_drift := 1.0

var _sky_time := 0.0
## The sky's horizon colour: always the outdoor fog, so windows don't show an
## indoor-coloured sky.
var _horizon := Color.BLACK
var _cur := {}
var _room_mood := ""
var _room_t := 0.0
## Cached rooms: [inverse transform, rect, floor y, mood].
var _rooms: Array = []
var _cached := false

## Dusk haze is a little thicker; kept apart from base_density, which maps scale.
var _time_density := 1.0

func setup(zone_: ZoneOutdoor, env_: Environment) -> void:
	zone = zone_
	env = env_
	base_density = env.fog_density
	_cur = _mood_values("outskirts")
	_horizon = _cur.fog
	_apply_sky()
	# _process stops while paused, where the graphics page is; keep its preview true.
	Game.settings_changed.connect(_apply)

## The time of day, with the ambient level and fog glow that go with it.
func set_time(late_: float, night_: float, ambient: float, scatter: float) -> void:
	late = late_
	night = night_
	base_ambient = ambient
	base_scatter = scatter
	_time_density = lerpf(1.0, 1.2, late)
	if _cur.is_empty():
		_cur = _mood_values("outskirts")
		_horizon = _cur.fog
	_apply()
	_apply_sky()

## Rooms are cached on first use: the zone adds this node before it builds them.
func _cache_rooms() -> void:
	_cached = true
	for room in zone.interior_rooms:
		var mood := "interior"
		if room.recipe in CONTAMINATED:
			mood = "contaminated"
		elif room.recipe in CLINICAL:
			mood = "clinical"
		elif room.recipe in SUB_DARK:
			mood = "sub_dark"
		elif room.recipe in SUB_FLICKER:
			mood = "sub_flicker"
		elif room.recipe in CORE:
			mood = "core"
		if String(room.get("mood", "")) != "" and MOODS.has(room.mood):
			mood = room.mood
		_rooms.append([(room.xform as Transform3D).affine_inverse(), room.rect, 0.0, mood])

## Sparse dust motes hanging in still indoor air, caught by the flashlight and practicals.
var _dust: GPUParticles3D
## Sparse ash and dust drifting outdoors.
var _drift: GPUParticles3D

func _ready() -> void:
	_drift = _motes(60, Vector3(14, 4, 14), 0.03, Color(0.6, 0.58, 0.54, 0.4))
	_dust = _motes(220, Vector3(6, 2.5, 6), 0.016, Color(0.85, 0.8, 0.7, 0.5))

func _motes(count: int, box: Vector3, size: float, col: Color) -> GPUParticles3D:
	var ps := GPUParticles3D.new()
	ps.amount = count
	ps.lifetime = 9.0
	ps.preprocess = 9.0
	ps.local_coords = false
	ps.emitting = false
	ps.visibility_aabb = AABB(-box - Vector3.ONE * 2.0, (box + Vector3.ONE * 2.0) * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.gravity = Vector3(0, -0.01, 0)
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.04
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.05
	pm.turbulence_noise_speed = Vector3(0.02, 0.01, 0.02)
	ps.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	q.material = m
	ps.draw_pass_1 = q
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ps)
	return ps

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.global_position
	_room_t -= dt
	if _room_t <= 0.0:
		_room_t = ROOM_CHECK
		_room_mood = _room_at(p)
		_dust.emitting = _room_mood != ""
		_dust.global_position = p
		_drift.emitting = _room_mood == ""
		_drift.global_position = p
		if zone.atmosphere:
			var air := zone.atmosphere
			if zone is ZoneWoodlands:
				var terrain := (zone as ZoneWoodlands).terrain
				var road := smoothstep(.19,.53,terrain.feature_at(p.x,p.z).x)
				var trees := terrain.forest_at(p.x,p.z)
				var ridge := smoothstep(390.,650.,p.y)
				var open := maxf(road,ridge)
				air.wind_exposure = lerpf(air.wind_exposure,1.-.44*trees*(1.-open)+.19*open,.23)
			var breeze := air.wind_exposure*minf(air.wind,8.)*(.21 if air.desert else .12)
			var process := _drift.process_material as ParticleProcessMaterial
			process.gravity = Vector3(breeze,-.014,-.26*breeze)*.17
			_drift.amount_ratio = (.26+.54*smoothstep(0.,5.,air.wind))*(1.-air.wet)
			_drift.visible = _room_mood == ""
			_dust.visible = not _drift.visible
	var outdoor := _outdoor(p)
	var target := _mood_values(_room_mood) if _room_mood != "" else outdoor
	# Doorways blend over about a second; districts blend spatially as well.
	var k := clampf(dt * 2.5, 0.0, 1.0)
	for key in _cur:
		_cur[key] = lerp(_cur[key], target[key], k)
	_horizon = _horizon.lerp(outdoor.fog, k)
	if not zone.atmosphere or not Game.raid:
		_sky_time += dt * sky_drift
	_apply()
	_apply_sky()
	if zone is ZoneWoodlands and zone.district:
		zone.district.deane.adapt(self,cam,dt)

## Step-in snap, for screenshots and teleports.
func snap() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_room_mood = _room_at(cam.global_position)
	_cur = _mood_values(_room_mood) if _room_mood != "" else _outdoor(cam.global_position)
	_horizon = _outdoor(cam.global_position).fog
	_apply()
	_apply_sky()

func _exit_tree() -> void:
	if zone and zone.atmosphere:
		RenderingServer.global_shader_parameter_set(&"lh_air",Vector4(0,0,0,1))
		RenderingServer.global_shader_parameter_set(&"lh_cloud_ray",Vector4.ZERO)

func _apply_sky() -> void:
	if zone.atmosphere and is_inside_tree():
		var cam := get_viewport().get_camera_3d()
		if cam:
			zone.atmosphere.publish(zone,cam.global_position)
	RenderingServer.global_shader_parameter_set(&"lh_sky_horizon", _horizon)
	RenderingServer.global_shader_parameter_set(&"lh_sky_time", _sky_time)

func _apply() -> void:
	env.volumetric_fog_enabled = bool(Game.settings.get("haze", true))
	if zone.atmosphere:
		# Keep the outside air visible through openings. Only the short
		# volumetric pass and diffuse bounce ease down across a threshold.
		var air := zone.atmosphere
		var inside := _indoors()
		env.fog_light_color = air.horizon
		env.fog_density = base_density * _time_density
		env.fog_sun_scatter = base_scatter
		env.ambient_light_energy = base_ambient * lerpf(1.,air.profile.indoor,inside)
		if zone is ZoneWoodlands and zone.district:
			var camera := get_viewport().get_camera_3d()
			if camera:
				zone.district.deane.bounce(self,camera.global_position,inside)
		env.volumetric_fog_density = air.profile.mist*(1.+air.wet*.85+air.storm*.56)*lerpf(1.,.28,inside)
	else:
		env.fog_light_color = _cur.fog
		env.fog_density = base_density * _time_density * _cur.dens
		env.ambient_light_energy = base_ambient * _cur.amb
		# No sun glowing in the fog indoors.
		env.fog_sun_scatter = base_scatter * (1.0 - _indoors())
		env.volumetric_fog_density = _cur.haze
	_apply_fill()

## SDFGI replaces the sky ambient, which would leave unlit rooms pitch black. Two weak
## shadowless lights stand in for the mood's ambient indoors and any regional sky fill.
## Strength of the upper and lower light; ceilings are pale, so little comes from below.
const FILL := [2.8, 2.2]
var _fill: Array[DirectionalLight3D] = []

func _apply_fill() -> void:
	var on := env.sdfgi_enabled
	if on and _fill.is_empty():
		for dir in [Vector3(0.5, -0.6, 0.6), Vector3(-0.7, 0.2, -0.7)]:
			var l := DirectionalLight3D.new()
			l.basis = Basis.looking_at(dir)
			l.light_color = Color(0.8, 0.84, 0.86)
			l.light_specular = 0.0
			l.light_volumetric_fog_energy = 0.0
			l.light_bake_mode = Light3D.BAKE_DISABLED
			l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
			add_child(l)
			_fill.append(l)
	var inside := _indoors()
	var e: float = env.ambient_light_energy * (inside + outdoor_gi_fill*(1.-inside)*(1.-night))
	for i in _fill.size():
		_fill[i].visible = on and e > 0.001
		_fill[i].light_energy = e * float(FILL[i])

## Moods dimmer than the outdoors are the indoor ones: 0 outdoors, 1 fully inside.
func _indoors() -> float:
	return clampf((1.0 - float(_cur.amb)) * 2.0, 0.0, 1.0)

func _room_at(p: Vector3) -> String:
	if not _cached:
		_cache_rooms()
	for r in _rooms:
		var local: Vector3 = (r[0] as Transform3D) * p
		var dy: float = local.y - float(r[2])
		if dy < -0.2 or dy > 3.2:
			continue
		if (r[1] as Rect2).has_point(Vector2(local.x, local.z)):
			return r[3]
	# Corridors, stairs and halls are not furnished rooms: a slab overhead means indoors.
	if _roofed(p):
		return "interior"
	return ""

func _roofed(p: Vector3) -> bool:
	var space := get_viewport().world_3d.direct_space_state
	if space == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p + Vector3(0, 9.0, 0))
	q.collide_with_areas = false
	return not space.intersect_ray(q).is_empty()

func _outdoor(p: Vector3) -> Dictionary:
	var acc := _mood_values("outskirts")
	if zone.atmosphere:
		acc.fog = zone.atmosphere.horizon
	var q := Vector2(p.x, p.z)
	for d in zone.districts():
		var r: Rect2 = d.rect
		var dx := maxf(maxf(r.position.x - q.x, q.x - r.end.x), 0.0)
		var dz := maxf(maxf(r.position.y - q.y, q.y - r.end.y), 0.0)
		var w := 1.0 - clampf(Vector2(dx, dz).length() / EDGE, 0.0, 1.0)
		if w <= 0.0:
			continue
		var m := _mood_values(d.mood)
		for key in acc:
			acc[key] = lerp(acc[key], m[key], w)
	return acc

func _mood_values(name: String) -> Dictionary:
	var m: Dictionary = MOODS[name]
	var out := {"fog": m.fog, "dens": float(m.dens), "amb": float(m.amb), "haze": float(m.haze)}
	# Toward dusk fog warms; at night it goes near-black and cold.
	out.fog = (m.fog as Color) * Color.WHITE.lerp(Color(0.42, 0.38, 0.37), late).lerp(Color(0.2, 0.25, 0.34), night)
	if name=="borealis":
		out.fog = (m.fog as Color).lerp(Color(.32,.40,.52),late).lerp(Color(.14,.20,.28),night)
	return out
