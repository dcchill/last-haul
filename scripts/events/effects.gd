extends RefCounted
var host: Node

func loop(parent: Node3D, id: String, reach: float, size: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	var wav := load("res://assets/events/"+id+".wav").duplicate() as AudioStreamWAV
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = int(wav.get_length()*wav.mix_rate)
	player.stream = wav
	player.max_distance = reach
	player.unit_size = size
	player.bus = "SFX"
	parent.add_child(player)
	return player

func lamp(parent: Node3D, color: Color, power: float, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_bake_mode = Light3D.BAKE_DISABLED
	light.light_color = color
	light.light_energy = power
	light.omni_range = radius
	light.light_volumetric_fog_energy = 2
	light.shadow_enabled = false
	parent.add_child(light)
	return light

func plume(parent: Node3D, trail := false) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	if DisplayServer.get_name()=="headless":
		parent.add_child(particles)
		return particles
	var material := ParticleProcessMaterial.new()
	material.direction = Vector3.UP
	material.spread = 21
	material.initial_velocity_min = .5
	material.initial_velocity_max = 1.5
	material.gravity = Vector3.ZERO if trail else Vector3(.32,.96,0)
	material.scale_min = .56
	material.scale_max = 1.36
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0,.21,1])
	var ink := Color(.87,.91,.96,.22) if trail else Color(.15,.14,.13,.62)
	ramp.colors = PackedColorArray([Color(ink,0),ink,Color(ink,0)])
	material.color_ramp = GradientTexture1D.new()
	material.color_ramp.gradient = ramp
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = AircraftModel._puff()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE*(6 if trail else 4)
	mesh.material = mat
	particles.draw_pass_1 = mesh
	particles.process_material = material
	particles.amount = 76 if trail else 40
	particles.local_coords = false
	particles.lifetime = 1.6 if trail else 7.5
	particles.visibility_aabb = AABB(Vector3.ONE*(-340 if trail else -50),Vector3.ONE*(680 if trail else 100))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(particles)
	return particles

func marker(e: Dictionary) -> Node3D:
	var point := Node3D.new()
	host.add_child(point)
	point.global_position = e.p+Vector3.UP
	e.nodes.append(point)
	return point

func alarm(e: Dictionary) -> void:
	var point := marker(e)
	e.beacon = lamp(point,Color(1,.18,.035),5,13)
	e.siren = loop(point,"siren",650,36)
	e.siren.play()
	Stimuli.emit(e.p,240,"alarm",point)

func begin(e: Dictionary,site: Dictionary) -> void:
	match e.id:
		"squall","gale":
			var climate: Dictionary = host.raid.thermal.climate
			e.original = climate.duplicate(true)
			climate.wind = maxf(12,climate.get("wind",0)*1.5)
			if e.id=="squall":
				climate.precip = "snow" if host.map==2 else "rain"
				climate.precip_rate = .92
				climate.front_start = host.raid.thermal.sim_time-105
				climate.front_len = e.duration+210
				if climate.has("bands"):
					climate.bands = [[0,3.2]]
		"alarm":
			alarm(e)
		"blackout","machinery":
			e.machine = site.machine
			e.machine.switched_on = e.id=="machinery"
			e.machine.refresh()
			Stimuli.emit(e.machine.global_position,85,"machinery",e.machine)
			Sfx.play_at("power_on",e.machine.global_position,0,80)
		"transmission":
			Sfx.play_at("relay_click",e.p,1,70)
			host.radio("pass")
			Stimuli.emit(e.p,54,"machinery",null)
		"flare","fire":
			var point := marker(e)
			e.beacon = lamp(point,Color(1,.29,.078),8,21)
			plume(point)
			if e.id=="fire":
				e.heat = ThermalSource.new()
				point.add_child(e.heat)
				host.raid.thermal.add_source(e.heat)
			if e.id=="flare":
				point.position.y += 15
				point.create_tween().tween_property(point,"position:y",point.position.y-14,e.duration)

func tick(e: Dictionary) -> void:
	if e.has("beacon"):
		e.beacon.light_energy = 7.0 if int(e.age)%2==0 else 1.6
	if e.id=="fire":
		var player: Player = host.raid.player
		if player.global_position.distance_to(e.p)<2.4:
			var hit := DamageInfo.new()
			hit.kind = DamageInfo.Kind.ENVIRONMENT
			hit.amount = 3
			hit.point = e.p
			player.apply_damage(hit)
	if e.id in ["alarm","fire","flare","machinery"] and int(e.age)%6==0:
		Stimuli.emit(e.p,115,"machinery",null)

func restore(e: Dictionary) -> void:
	if e.has("heat") and is_instance_valid(host.raid.thermal):
		host.raid.thermal.remove_source(e.heat)
	if e.has("original") and is_instance_valid(host.raid.thermal):
		host.raid.thermal.climate = e.original
	if e.has("machine") and is_instance_valid(e.machine) and e.machine.switched_on == (e.id=="machinery"):
		e.machine.switched_on = e.id=="blackout"
		e.machine.refresh()
	if e.has("unit") and is_instance_valid(e.unit):
		e.unit.power = false
		e.unit.display(0)
		if e.unit.style=="SD-4" and e.unit.intact and e.unit.is_inside_tree():
			var settle: Tween = e.unit.create_tween()
			settle.tween_property(e.unit,"global_position:y",float(e.unit.get_meta("floor"))+.32,1.35)
	if e.id=="lockdown" and host.locations.has(e.site):
		host.locations[e.site].gate.incident_until = 0.0

func injure(rec: Dictionary,amount: float,source: Node) -> void:
	var d: ScavDirector = host.raid.scav_director
	if not d or not d.sim.is_alive(rec.id):
		return
	var a: ScavAgent = d.agents.get(rec.id)
	if is_instance_valid(a):
		var info := DamageInfo.new()
		info.kind = DamageInfo.Kind.ENVIRONMENT
		info.source = source
		info.amount = amount
		info.point = rec.pos
		a.apply_damage(info)
	elif d.sim.rep_name(rec.id)=="abstract":
		if d.sim.body_damaged(rec.id,rec.gen,amount,0,0,Vector3.ZERO,false) and d.sim.record_health(rec.id)<=0:
			d.sim.body_died(rec.id,rec.gen,0)

func impact(at: Vector3, wreck := false) -> void:
	var raid: Raid = host.raid
	var scar := Node3D.new()
	raid.add_child(scar)
	scar.global_position = at
	scar.set_meta("event_faction","incident")
	var r := 12.0 if wreck else 18.0
	var origin := at+Vector3.UP*.85
	# Snapshot only unrepresented slots. The existing explosion owns all
	# hitboxes and physics bodies, including materialized Drifters.
	var dr := raid.drifters
	if dr:
		for g in dr.pop.groups.values():
			if at.distance_to(g.center)>r+g.extent:
				continue
			for i in g.members.duplicate():
				var dist := at.distance_to(dr.pop.pos[i])
				if dist>=r or dr.proxies.has(i):
					continue
				var info := DamageInfo.new()
				info.kind = DamageInfo.Kind.ENVIRONMENT
				info.source = scar
				info.point = dr.pop.pos[i]
				info.amount = Explosion._falloff(140,dist,r)
				if not host.ops.clear(origin,info.point+Vector3.UP):
					info.amount *= Explosion.COVER_MULT
				dr.hurt(i,info)
	if raid.scav_director:
		for rec in raid.scav_director.sim.list_records():
			if rec.alive and rec.rep=="abstract" and at.distance_to(rec.pos)<r:
				var amount := Explosion._falloff(140,at.distance_to(rec.pos),r)
				if not host.ops.clear(origin,rec.pos+Vector3.UP):
					amount *= Explosion.COVER_MULT
				injure(rec,amount,scar)
	Explosion.blast(raid,origin,r,140,0,scar,"incident",900,true)
	host.trace(at,"aftermath")
	if wreck:
		host.trace(at,"wreck")
	var smoke := plume(scar)
	var tween := scar.create_tween()
	tween.tween_interval(132)
	tween.tween_callback(smoke.set_emitting.bind(false))
	tween.tween_interval(9)
	tween.tween_callback(smoke.queue_free)
	if DisplayServer.get_name()!="headless":
		var decal := Decal.new()
		decal.texture_albedo = AircraftModel._puff()
		decal.modulate = Color(.07,.052,.037,.94)
		decal.size = Vector3(11,2.2,9)
		scar.add_child(decal)
	var delay := raid.player.global_position.distance_to(at)/343.0
	scar.create_tween().tween_interval(delay).finished.connect(func(): Sfx.play_at("brute_slam",at,12,1500))
