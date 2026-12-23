extends Node3D
## Local storm, snow depth and finite track pool. The foot query is only
## installed on this raid's controller. A catwalk above snow is still metal.
const LIMIT := 640
var terrain
var world: ThermalWorld
var flakes: GPUParticles3D
var drift := FastNoiseLite.new()
var tracks: MultiMesh
var stamps := PackedFloat32Array()
var elapsed := 0.0
var cursor := 0
var last := {}
var which_foot := {}
var _timer := 0.0
var _sample := ThermalSample.new()
var precipitation := 0.0

func build(surface) -> void:
	terrain = surface
	drift.seed = 7441
	drift.frequency = .043
	drift.fractal_octaves = 3
	if DisplayServer.get_name()=="headless":
		return
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(.16,.355)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/whiteout_tracks.gdshader")
	mesh.material = mat
	tracks = MultiMesh.new()
	tracks.transform_format = MultiMesh.TRANSFORM_3D
	tracks.use_colors = true
	tracks.mesh = mesh
	tracks.instance_count = LIMIT
	stamps.resize(LIMIT)
	stamps.fill(-200.0)
	for i in LIMIT:
		tracks.set_instance_color(i,Color.TRANSPARENT)
	var pool := MultiMeshInstance3D.new()
	pool.name = "Tracks"
	pool.multimesh = tracks
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	_particles()

func _particles() -> void:
	flakes = GPUParticles3D.new()
	flakes.amount = 5800 if Game.settings.get("haze",true) else 2400
	flakes.lifetime = 2.9
	flakes.preprocess = 1.6
	flakes.local_coords = false
	flakes.emitting = false
	flakes.visibility_aabb = AABB(Vector3(-35,-16,-28),Vector3(70,32,56))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18,3,18)
	pm.direction = Vector3(.26,-1,.14)
	pm.spread = 26
	pm.initial_velocity_min = 2.4
	pm.initial_velocity_max = 4.7
	pm.gravity = Vector3(1,-.32,.32)
	pm.scale_min = .36
	pm.scale_max = 1.2
	flakes.process_material = pm
	var mesh := QuadMesh.new()
	mesh.size = Vector2(.041,.078)
	var crystal := ShaderMaterial.new()
	crystal.shader = preload("res://shaders/whiteout_flake.gdshader")
	mesh.material = crystal
	flakes.draw_pass_1 = mesh
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flakes)

## Components are movement multiplier, braking/acceleration grip and cost.
func contact(p: Vector3) -> Vector3:
	if absf(p.y-terrain.height_at(p.x,p.z))>.09:
		return Vector3.ONE
	var at := Vector2(p.x,p.z)
	var masks: Vector3 = terrain.features_at(at)
	if masks.y>.62:
		return Vector3(.95,.26,1.06)
	if masks.z>.8:
		return Vector3.ONE
	if masks.x>.45:
		return Vector3(.95,.94,1.02)
	var depth: float = drift.get_noise_2dv(at)*.69+terrain.accumulation*.52
	if depth>.72:
		return Vector3(.45,.75,1.75)
	if depth>.39:
		return Vector3(.65,.8,1.47)
	if depth>.04:
		return Vector3(.8,.88,1.24)
	return Vector3(.9,.92,1.1)

func _process(dt: float) -> void:
	if not flakes:
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var p := camera.global_position
	var wind := 5.0
	var snow := precipitation
	if world:
		world.sample(p,_sample)
		snow = _sample.snow if _sample.shelter<.25 else 0.0
		wind = _sample.wind
	elif snow>.025:
		# Campaigns without a thermal world can still request snowfall.
		# Use the live top floor and the building's local footprint.
		if p.y<terrain.height_at(p.x,p.z):
			snow = 0.
		else:
			for block in get_parent().survey.catalogue.values():
				var local: Vector3 = block.to_local(p)
				if local.y<0 or not block.footprint.has_point(Vector2(local.x,local.z)):
					continue
				var top: Dictionary = block.decks[-1]
				if local.y<top.y+top.h:
					snow = 0.
					break
	flakes.emitting = snow>.025
	flakes.visible = flakes.emitting
	if flakes.emitting:
		flakes.amount_ratio = clampf(snow,.01,1.0)
		flakes.global_position = p+Vector3(-wind*.25,5.6,0)
		var pm: ParticleProcessMaterial = flakes.process_material
		pm.gravity = Vector3(wind*.24,-.37,wind*.07)
	_timer -= dt
	elapsed += dt*(1.0+snow*1.8)
	if _timer>0:
		return
	_timer = .1
	for i in LIMIT:
		if stamps[i] <= -190:
			continue
		var age := elapsed-stamps[i]
		if age>=95:
			tracks.set_instance_color(i,Color.TRANSPARENT)
			stamps[i] = -200
		elif age>63:
			tracks.set_instance_color(i,Color(1,1,1,1.0-smoothstep(63,95,age)))
	var raid: Raid = Game.raid
	if not raid or raid.zone!=get_parent() or not raid.started:
		return
	_track(raid.player,p)
	for actor in raid.infected:
		_track(actor,p)
	for actor in raid.scavengers:
		_track(actor,p)

func _track(actor: Node3D, viewer: Vector3) -> void:
	if not is_instance_valid(actor) or actor.global_position.distance_squared_to(viewer)>4900:
		return
	var key := actor.get_instance_id()
	var p := actor.global_position
	var delta: Vector3 = p-last.get(key,p)
	if last.has(key) and delta.length_squared()<.49:
		return
	last[key] = p
	if delta.length_squared()<.01 or delta.length_squared()>9:
		return
	var info := contact(p)
	if info.x>=.95:
		return
	var up := Vector3(terrain.height_at(p.x-.3,p.z)-terrain.height_at(p.x+.3,p.z),.6,
		terrain.height_at(p.x,p.z-.3)-terrain.height_at(p.x,p.z+.3)).normalized()
	if up.y<.76:
		return
	var side := delta.cross(up).normalized()
	var transform_ := Basis(side,up,side.cross(up))
	var foot := -int(which_foot.get(key,1))
	which_foot[key] = foot
	p += side*.115*foot
	p.y = terrain.height_at(p.x,p.z)+.019
	tracks.set_instance_transform(cursor,Transform3D(transform_,p))
	tracks.set_instance_color(cursor,Color.WHITE)
	stamps[cursor] = elapsed
	cursor = (cursor+1)%LIMIT
