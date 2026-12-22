extends RefCounted
const Spawner := preload("res://scripts/aircraft/aircraft_spawner.gd")
const Jet := preload("res://scripts/events/jet.gd")
var host: Node

# Nearby inserts promote both passengers on the landing tick. Keep their
# possible packed scenes in the loader cache only for the approach. The
# simulation still chooses kit and creates the actors at touchdown.
const CREW_MODELS := &"approach_crew_models"

static func _warm_crew(a: Aircraft) -> void:
	var tree := a.get_tree()
	a.set_meta(CREW_MODELS,[])
	for look: String in Redline.LOOKS:
		var path := ScavModel.PATH % look
		if not ResourceLoader.exists(path) or ResourceLoader.load_threaded_request(path,"PackedScene")!=OK:
			continue
		# One request at a time. Always drain it, even after a cancellation
		# or map change. No retained references to the event or director.
		while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		var scene := ResourceLoader.load_threaded_get(path) as PackedScene
		if not is_instance_valid(a) or a.is_queued_for_deletion() or not a.has_meta(CREW_MODELS):
			return
		if scene:
			a.get_meta(CREW_MODELS).append(scene)

func begin(e: Dictionary,site: Dictionary) -> bool:
	var raid: Raid = host.raid
	var bounds := raid.zone.bounds
	var direction := Vector3.FORWARD.rotated(Vector3.UP,host.rng.randf_range(-PI,PI))
	e.dir = direction
	e.phase = "approach"
	if e.category=="rotor":
		e.lands = e.id in host.Inserts or e.id in ["medevac","forced_landing"]
		if e.lands:
			e.lz = landing(site.p)
			if not e.lz.is_finite() or (e.id=="forced_landing" and not host.safe_impact(e.lz)):
				return false
		else:
			e.lz = site.p
		var start: Vector3 = e.lz-direction*620
		if not host.ops.hidden(start+Vector3.UP*128):
			direction = -direction
			start = e.lz-direction*620
			e.dir = direction
			if not host.ops.hidden(start+Vector3.UP*128):
				return false
		var a := Spawner._build(raid,"kestrel",Basis.looking_at(direction),start+Vector3.UP*128)
		if not a:
			return false
		a.faction = "redline"
		a.flight.agl = 128.0
		a.flight.grounded = false
		a.set_meta("operation",true)
		a.state.paint_id = "redline"
		a.state.add_fuel(a.state.fuel_capacity())
		a.pilot_input = AircraftInput.new()
		a.freeze = true
		a.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		Spawner.start_hover(a)
		a.searchlight_on = site.flags.night or e.id=="overwatch"
		a.refresh()
		e.aircraft = a
		e.nodes.append(a)
		e.failure = e.id=="forced_landing" or (site.flags.storm and host.rng.randf()<.07)
		# Include the entire outward leg even when departure stays in view.
		e.duration = maxf(e.duration,106)
		host.resources.airframes -= 1
		if e.id in host.Inserts:
			host.resources.personnel -= 2
			e.reserved = 2
		if e.id=="medevac":
			for id in site.red:
				if host.roster[id].hp<125:
					e.members.append(id)
					raid.scav_director.sim.offer_objective(id,host.nearest(e.lz).id,"inspect",70)
		return true
	if e.id in host.Strikes:
		e.p = site.mass_center
		if e.p.distance_to(raid.player.global_position)<60:
			return false
	if e.id=="horizon":
		e.p = Vector3(bounds.get_center().x,site.p.y,bounds.end.y+360)
		e.dir = Vector3.RIGHT
	e.length = bounds.size.length()+1600
	e.speed = 207.0
	e.mid = e.length/e.speed
	e.duration = e.mid*2+2
	e.altitude = 480.0 if e.id in ["flyover","formation","horizon"] else (205.0 if e.id=="recon_flight" else 106.0)
	e.jets = []
	e.warned = false
	e.done = false
	for i in (3 if e.id=="formation" else 1):
		var j := Jet.new()
		host.add_child(j)
		j.assemble(host.fx,raid.thermal.state)
		e.nodes.append(j)
		e.jets.append(j)
		j.global_position = e.p-e.dir*e.length+Vector3.UP*e.altitude
		j.visible = false
	if not e.id in host.Strikes and host.rng.randf()<.28:
		host.radio("pass")
	return true

func landing(center: Vector3) -> Vector3:
	var raid: Raid = host.raid
	var space := raid.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(13,33,16)
	var test := PhysicsShapeQueryParameters3D.new()
	test.shape = box
	test.collision_mask = 65
	var contacts: Array = AircraftDB.get_def("kestrel").skids.contacts
	for i in 20:
		var at := center+Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*(sqrt(i)*8)
		if not raid.zone.bounds.grow(-12).has_point(Vector2(at.x,at.z)):
			continue
		if raid.zone is ZoneWoodlands:
			var t: DemTerrain = raid.zone.terrain
			at.y = t.height_at(at.x,at.z)
			if t.slope_at(at.x,at.z)>.085 or t.feature_at(at.x,at.z).y>.15 or t.forest_at(at.x,at.z)>.45:
				continue
		else:
			at.y = Spawner._ground(space,at,Basis.IDENTITY,contacts)
			if is_nan(at.y) or WaterBody.submersion(raid.get_tree(),at)>.05:
				continue
			if raid.routes.closest(raid.get_world_3d().navigation_map,at).distance_to(at)>3:
				continue
		test.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*16.9)
		if space.intersect_shape(test,1).is_empty():
			return at+Vector3.UP*.12
	return Vector3.INF

func update(e: Dictionary,dt: float) -> void:
	if e.category=="rotor":
		rotor(e,dt)
		return
	var raid: Raid = host.raid
	var t: float = e.age-e.mid
	var offset: Vector3 = e.dir*e.speed*t
	var sideways: Vector3 = e.dir.cross(Vector3.UP)
	for i in e.jets.size():
		var jet: Jet = e.jets[i]
		if jet.wreck:
			continue
		var p: Vector3 = e.p+offset+sideways*(0 if i==0 else (29 if i==1 else -29))-e.dir*(28*i)
		p.y += e.altitude
		if raid.zone is ZoneWoodlands and raid.zone.bounds.has_point(Vector2(p.x,p.z)):
			p.y = maxf(p.y,raid.zone.terrain.height_at(p.x,p.z)+85)
		var roll: float = .09*sin(t*.34)
		if (jet.hp<=0 or (e.id=="mayday" and t>=-4)) and is_inf(jet.falling_since):
			jet.falling_since = t
			host.fx.plume(jet)
			host.radio("abort",true)
		var down := is_finite(jet.falling_since)
		if down:
			var fraction := clampf((t-jet.falling_since)/4,0,1)
			roll += fraction*1.23
			p.y -= fraction*fraction*e.altitude
			if fraction>=1:
				if not raid.zone.bounds.has_point(Vector2(p.x,p.z)):
					host.finish(e,"lost beyond boundary")
					return
				if raid.zone is ZoneWoodlands:
					p.y = raid.zone.terrain.height_at(p.x,p.z)
				else:
					var query := PhysicsRayQueryParameters3D.create(p+Vector3.UP*100,p-Vector3.UP*150,65,[jet.get_rid()])
					var hit := raid.get_world_3d().direct_space_state.intersect_ray(query)
					if not hit.is_empty():
						p.y = hit.position.y
					if e.id=="mayday" and (hit.is_empty() or WaterBody.submersion(raid.get_tree(),p)>.05):
						host.finish(e,"aborted")
						return
				if e.id=="mayday" and not host.safe_impact(p):
					host.finish(e,"aborted")
					return
				jet.crash(p)
				e.nodes.erase(jet)
				host.fx.impact(p,true)
				e.result = "wreck"
				e.done = true
				continue
		jet.global_transform = Transform3D(Basis.looking_at(e.dir).rotated(e.dir,roll),p)
		jet.present(raid.player,dt,e.age,e.dir,e.speed)
		if i==0 and int(e.age)!=int(e.age-dt) and e.altitude<220:
			Stimuli.emit(p,315,"engine",jet)
	if e.id in host.Strikes and not e.done:
		if t>=-11 and not e.warned:
			e.warned = true
			e.warning_at = e.age
			host.fx.alarm(e)
			host.radio("inbound",true)
			e.phase = "warning"
		if t>=0:
			e.done = true
			e.siren.stop()
			var site: Dictionary = host.locations[e.site]
			if e.age-e.warning_at<7 or e.p.distance_to(raid.player.global_position)<24 or not site.flags.get(host.cfg.events[e.id].requires,false):
				e.result = "aborted"
			else:
				host.fx.impact(e.p)
				e.result = "impact"
			e.phase = "outbound"
	if t>e.mid:
		host.finish(e,e.get("result","departed"))

func rotor(e: Dictionary,dt: float) -> void:
	var a: Aircraft = e.aircraft
	var raid: Raid = host.raid
	var t: float = e.age
	if a.wrecked:
		a.remove_meta(CREW_MODELS)
		host.trace(a.global_position,"wreck")
		e.nodes.erase(a)
		host.finish(e,"crashed")
		return
	var safe_touch := Vector3.INF
	if e.failure and t>=(20.5 if e.id=="forced_landing" else 14.0):
		e.failure = false
		# Weather can damage the aircraft only over a clear response area.
		# Damage inflicted by actual combat still follows the emergency path.
		var below := a.global_position-Vector3.UP*a.flight.agl
		safe_touch = landing(e.lz if e.id=="forced_landing" else below)
		if safe_touch.is_finite() and host.safe_impact(safe_touch):
			a._take(a.state.max_health()*.72,"failure")
		elif e.id=="forced_landing":
			e.result = "aborted"
			e.wave_off = a.global_position
			e.wave_at = t
	if a.doomed or a.state.health_frac()<.39 or a.state.engine_failed or a.state.fuel_l<=0 or a.flight.icing>.9:
		if not e.has("emergency"):
			a.remove_meta(CREW_MODELS)
			e.emergency = t
			e.origin = a.global_position
			e.touch = safe_touch if safe_touch.is_finite() else landing(a.global_position-Vector3.UP*a.flight.agl)
			if not e.touch.is_finite():
				e.touch = e.origin-Vector3.UP*a.flight.agl
				a.doomed = true
		var f := clampf((t-e.emergency)/(4.0 if a.doomed else 10.0),0,1)
		a.global_position = e.origin.lerp(e.touch,f*f)
		e.phase = "emergency"
		if a.doomed:
			a.rotation.y += dt*2.7
		if f>=1:
			e.nodes.erase(a)
			a.remove_meta("operation")
			a.refresh()
			host.trace(a.global_position,"wreck")
			if a.doomed:
				a.destroy("crash")
			else:
				a.stop_engine()
				a.pilot_input = null
				a.faction = ""
				a.freeze = false
			host.finish(e,"down")
		return
	if e.id in host.Inserts and t<24 and not a.has_meta(CREW_MODELS) and raid.field_distance(e.lz)<150:
		_warm_crew(a)
	var p: Vector3 = e.lz
	var hold := 27.0 if e.id=="medevac" else (9.0 if e.lands else 23.0)
	var elapsed := t-29-hold
	if e.has("wave_off"):
		var climb: float = t-e.wave_at
		e.phase = "departing"
		p = e.wave_off + Vector3.UP*minf(climb*6.5,120) + e.dir*climb*35
		if (climb>28 and host.ops.hidden(p)) or climb>48:
			host.finish(e,"aborted")
			return
	elif t<29:
		var approach := clampf(t/23,0,1)
		p -= e.dir*620.0*pow(1-approach,1.5)
		p.y += lerpf(128,0 if e.lands else 45,smoothstep(9,29,t))
	elif elapsed<0:
		if not e.lands:
			var phase := (t-29)/hold*TAU
			p += Vector3.UP*45 + e.dir*40*sin(phase)+e.dir.cross(Vector3.UP)*36*(1-cos(phase))
			e.phase = "observing"
			if e.id=="overwatch" and e.next<=host.now+1.0 and int(t)!=int(t-dt):
				Stimuli.emit(p,210,"engine",a)
		elif e.phase=="approach":
			e.phase = "landed"
			if e.id in host.Inserts:
				a.swing(String(a.seat("pilot").get("door","")))
				host.resources.personnel += e.reserved
				e.reserved = 0
				e.members = host.ops.deploy(p,host.locations[e.site],"lift_%d"%e.serial,true,a.global_basis.x)
				a.remove_meta(CREW_MODELS)
				if e.members.is_empty():
					e.result = "landing obstructed"
				else:
					host.radio("clear")
		if e.id=="medevac":
			for id in e.members.duplicate():
				var sim: RefCounted = raid.scav_director.sim
				if sim.is_alive(id) and sim.record_position(id).distance_to(p)<5:
					var a_body: ScavAgent = raid.scav_director.agents.get(id)
					if a_body:
						raid.scavengers.erase(a_body)
						raid.scav_director.agents.erase(id)
						a_body.queue_free()
					sim.retire(id)
					e.members.erase(id)
					e.result = "evacuated"
	else:
		e.phase = "departing"
		p.y += lerpf(0 if e.lands else 45,145,smoothstep(0,18,elapsed))
		p += e.dir*maxf(0,elapsed-6)*35
		if (elapsed>28 and host.ops.hidden(p)) or elapsed>48:
			e.nodes.erase(a)
			a.queue_free()
			if not e.members.is_empty() and e.id in host.Inserts:
				e.phase = "ground objective"
				e.category = "ground"
				e.erase("aircraft")
			else:
				host.finish(e,e.get("result","departed"))
			return
	var ground: float = e.lz.y
	if raid.zone is ZoneWoodlands:
		ground = raid.zone.terrain.height_at(p.x,p.z)
		if p.distance_to(e.lz)>45:
			p.y = maxf(p.y,ground+36)
	a.flight.ground_point = Vector3(p.x,ground,p.z)
	a.flight.agl = maxf(0,p.y-ground)
	a.flight.grounded = a.flight.agl<.16
	var speed := minf(a.global_position.distance_to(p)/maxf(.001,dt),46)
	a.state.burn(dt,a.flight.rpm,.64,speed)
	a.global_position = p
