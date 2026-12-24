extends Node3D
## One scheduler per deployment. Stable IDs refer to the existing simulations.
const Operations := preload("res://scripts/events/operations.gd")
const Flights := preload("res://scripts/events/flights.gd")
const Effects := preload("res://scripts/events/effects.gd")
const Reports := preload("res://scripts/events/field_reports.gd")
const Ground := ["patrol","checkpoint","convoy","recovery","tech_recovery","quarantine","rescue"]
const Inserts := ["insert","research","containment"]
const Strikes := ["containment_strike","support_strike","facility_strike"]
const Threat := ["observing","suspicious","warning","confrontation","hostile","containment"]
const Balance := preload("res://scripts/coop/balance.gd")
var raid: Raid
var rng := RandomNumberGenerator.new()
var cfg: Dictionary
var map := -1
var locations := {}
var roster := {}
var active := {}
var history := []
var evidence := []
var disabled := {}
var ready_at := {}
var resources := {}
var aftermath := []
var assessments := []
var serial := 0
var now := 0.0
var next_roll := 0.0
var next_radio := 0.0
var last_id := ""
var cost := 0
var step_us := 0
var peak_us := 0
var rolls := 0
var stage := 0
var suspicion := 0.0
var heard_until := 0.0
var sample_sites := []
var _due := 0.0
var _observe := 0.0
var _last_step := 0.0
var ops := Operations.new()
var flights := Flights.new()
var fx := Effects.new()
var reports := Reports.new()
var results := []
var eligible_rolls := {}
var starts := {}

func begin(r: Raid) -> void:
	name = "WorldEvents"
	raid = r
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	resources = cfg.limits.duplicate()
	map = cfg.maps.find(raid.conditions.zone)
	rng.seed = hash(["world",raid.conditions.seed,map])
	ops.host = self
	flights.host = self
	fx.host = self
	next_roll = rng.randf_range(22,74)
	_build_regions()
	reports.bind(self,Profile.career.regions.get(raid.conditions.zone,{}))
	raid.player.interacted.connect(interacted.bind(raid.player))
	Stimuli.register(self)

func interacted(target, actor: Player) -> void:
	reports.interacted(target,actor)

func _exit_tree() -> void:
	Stimuli.unregister(self)
	for e in active.values():
		reports.release(e)
		fx.restore(e)
	reports.host = null
	reports.raid = null
	ops.host = null
	flights.host = null
	fx.host = null

func _build_regions() -> void:
	var director := raid._scav_director()
	if director:
		for r in director.graph.regions:
			if r.insertion:
				continue
			var site := {"id":r.id,"p":r.center,"name":r.name,"indoor":r.indoor,"facility":false}
			if map == 1:
				site.facility = r.indoor or r.kind == "building"
			locations[r.id] = site
	if locations.is_empty() and raid.drifters:
		for p in raid.drifters.habitat.outdoors:
			var id := locations.size()
			locations[id] = {"id":id,"name":"yard_%s"%id,"p":p,"indoor":false,"facility":false}
	if locations.is_empty():
		return
	if map == 0:
		ops.roads()
		# There were no authored valley scav markers. Seed finite groups once.
		if director:
			var sites := locations.values()
			for i in mini(3,sites.size()):
				var site: Dictionary = sites[(i*sites.size())/3]
				if site.p.distance_to(raid.player.global_position) > 100:
					ops.deploy(site.p,site,"valley_%s"%i,false)
	if map == 1:
		# Include adjacent outdoor yards, so a compromised facility can
		# have an exterior response without putting an impact inside a room.
		var yards := []
		for site in locations.values():
			if site.facility:
				yards.append(site.p)
		for site in locations.values():
			for p: Vector3 in yards:
				if site.p.distance_to(p)<32:
					site.facility = true
					break
	if map == 2:
		for block in raid.zone.security.values():
			var site := nearest(block.building.to_global(block.area))
			site.facility = true
			if block.gate and block.is_physics_processing():
				site.gate = block
	if raid.machines:
		for m in raid.machines.machines:
			var site := nearest(m.global_position)
			site.machine = m
	for v in raid.spawned_vehicles:
		if not v.access.owned:
			nearest(v.global_position).vehicle = v
	_refresh()

func nearest(p: Vector3) -> Dictionary:
	var best := INF
	var result := {}
	for site in locations.values():
		var d: float = site.p.distance_squared_to(p)
		if d < best:
			result = site
			best = d
	return result

func hearing_mult() -> float:
	return 1e9

func on_stimulus(p: Vector3, radius: float, kind: String, source: Node, _distance: float) -> void:
	if kind == "cough" and source in raid.squad():
		for a in raid.scavengers:
			if is_instance_valid(a) and a.kind == "redline" and raid.is_valid_combatant(a) and a.global_position.distance_to(p) <= radius:
				heard_until = now + 6
				break
	if kind in ["explosion","gunshot","alarm","engine","machinery"] and radius > 30:
		if evidence.is_empty() or now - evidence.back().at > 1:
			trace(p,"noise")

func trace(p: Vector3, kind: String) -> void:
	if kind in ["wreck","aftermath"]:
		aftermath.append({"p":p,"kind":kind,"at":now})
		if aftermath.size()>48:
			aftermath.pop_front()
		return
	evidence.append({"p":p,"kind":kind,"at":now})
	if evidence.size() > 64:
		evidence.pop_front()

func radio(id: String, urgent := false) -> void:
	if raid.headless_test or (not urgent and now < next_radio):
		return
	var delivered: bool = raid.receiver().request("rl_"+id,self)
	if Coop.phase=="active" and Coop.world and Coop.authority():
		delivered = Coop.world.announce("rl_"+id) or delivered
	if delivered:
		next_radio = now + 85

func _observed_signal(member: Player, distance: float) -> float:
	var strength := 0.0
	for e in active.values():
		if e.id in ["checkpoint","quarantine","recovery","tech_recovery","research","containment"] and e.p.distance_to(member.global_position)<19:
			strength = 1.35
			break
	var symptoms: Dictionary = member.survivor.infection
	if distance < 18 and Infection.sway_mult(symptoms)>1.35:
		strength = maxf(strength, .52)
	if distance < 26 and not Infection.adaptation_dampened(symptoms):
		strength = maxf(strength, Infection.mod(symptoms,"baseline_c_add")*3)
	if member.helix.hands_busy() or member.helix.is_active("reinforcement"):
		strength = 4
	if member.condition.spasm_warning > 0:
		strength = 2
	return strength

func observe(dt: float) -> void:
	var player := raid.player
	var signal_strength := 0.0
	var distances := {}
	var observers := raid.field_squad()
	for a in raid.scavengers:
		if not is_instance_valid(a) or a.kind != Redline.FACTION or not raid.is_valid_combatant(a):
			continue
		for member: Player in observers:
			if member.down:
				continue
			var d := a.global_position.distance_to(member.global_position)
			if d >= 44 or (d >= float(distances.get(member, INF)) and raid.redline_involved.is_empty()):
				continue
			var toward := a.global_position.direction_to(member.global_position)
			if d > 6 and Vector3.FORWARD.rotated(Vector3.UP,a._facing).dot(toward) < .21:
				continue
			if not a.line_of_sight(a.eye_pos(),member.eye_pos()):
				continue
			if Coop.phase=="active":
				raid.witness_support(a,member)
			distances[member] = minf(d, distances.get(member, INF))
	# Use the strongest witnessed signal once per tick, even in a crowded squad.
	for member: Player in distances:
		var strength := _observed_signal(member, distances[member])
		if strength > signal_strength:
			signal_strength = strength
			player = member
	if now < heard_until:
		signal_strength = maxf(signal_strength,.55)
	var prev := stage
	suspicion = clampf(suspicion+dt*(signal_strength if signal_strength > 0 else -1.65),0,18)
	if signal_strength < 1 and not raid.redline_alert:
		suspicion = minf(suspicion,7.9)
	if suspicion >= 12 and not distances.is_empty():
		raid.redline_alert = true
		if raid.scav_director:
			raid.scav_director.sim.set_redline_alert(true)
	stage = 5 if raid.redline_alert and suspicion>=16 else (4 if raid.redline_alert else (3 if suspicion>=8 else (2 if suspicion>=4 else int(suspicion>=1))))
	if stage != prev:
		assessments.append([now,Threat[stage]])
		if assessments.size()>10:
			assessments.pop_front()
	if stage > prev and stage in [2,3]:
		radio("warn" if stage == 2 else "last",true)
		Sfx.play_at("scav_rush_bark",player.global_position,-6,30)

func _refresh(all_sites := true) -> void:
	var old := roster
	roster = {}
	if raid.scav_director:
		for rec in raid.scav_director.sim.list_records():
			if rec.alive:
				roster[rec.id] = rec
			elif old.has(rec.id):
				trace(rec.pos,"aftermath")
	var work := locations.values() if all_sites else []
	if not all_sites:
		for e in active.values():
			work.append(locations[e.site])
		for site in sample_sites:
			work.append(site)
	for site in work:
		site.flags = {}
		site.count = 0
		site.red = []
		site.scavs = []
		site.groups = []
		site.erase("mass_center")
		for rec in roster.values():
			if rec.pos.distance_squared_to(site.p)>6400:
				continue
			if rec.faction == "redline":
				site.red.append(rec.id)
				if rec.hp < 125:
					site.flags.wounded = true
				if rec.encounter or rec.visual_target != 0:
					site.flags.battle = true
			elif rec.faction == "scavenger":
				site.scavs.append(rec.id)
				if rec.hp < 65:
					site.flags.hurt_scav = true
		if raid.drifters:
			for g in raid.drifters.pop.groups.values():
				if g.center.distance_squared_to(site.p)>14400:
					continue
				site.groups.append(g.id)
				if g.mode == 0:
					site.flags.dormant = true
				if g.members.size() >= 6:
					site.flags.horde = true
				if g.center.distance_to(site.p) < 52:
					site.count += g.members.size()
					if not site.has("mass_center") or g.members.size()>site.largest:
						site.mass_center = g.center
						site.largest = g.members.size()
		for item in evidence+aftermath:
			if item.p.distance_squared_to(site.p)<3600 and (item.kind != "noise" or now-item.at < 95):
				site.flags[item.kind] = true
		site.flags.facility = site.facility
		site.flags.road = site.has("road")
		site.flags.gate = site.has("gate") and site.gate.units[0].live()
		site.flags.machine = site.has("machine")
		site.flags.vehicle = is_instance_valid(site.get("vehicle")) and not site.vehicle.state.destroyed() and site.vehicle.occupant == null
		site.flags.scavs = not site.scavs.is_empty()
		site.flags.infected = site.count>=3
		site.flags.mass = site.count>=15
		site.flags.incursion = site.facility and not site.red.is_empty()
		site.flags.breach = site.facility and site.count>=9 and site.flags.has("aftermath")
		var state := raid.thermal.state
		site.flags.night = state.hour<6 or state.hour>=19
		site.flags.storm = state.wind>10 or state.rain>.55 or state.severity>=2

func _blocked(id: String, manual: bool) -> String:
	var d: Dictionary = cfg.events[id]
	if d.weights[map]<=0:
		return "map"
	if disabled.has(d.category) or disabled.has(d.tier):
		return "disabled"
	if cost + cfg.tiers[d.tier][1]>cfg.limits.cost or active.size()>=cfg.limits.concurrent:
		return "budget"
	if not manual and (now<ready_at.get(id,0) or now<ready_at.get(d.tier,0) or last_id==id):
		return "cooldown"
	for e in active.values():
		if e.id == id or (d.category in ["rotor","air","weather"] and d.category == e.category):
			return "occupied"
	if (id in Ground or id in Inserts) and resources.personnel < 2:
		return "personnel"
	if d.category == "security" and id != "lockdown" and resources.machines < 1:
		return "machines"
	if d.category == "rotor" and resources.airframes < 1:
		return "airframes"
	if id == "convoy" and resources.convoys < 1:
		return "convoys"
	if d.category == "scav" and not raid.scav_director:
		return "native groups"
	if d.category == "horde" and not raid.drifters:
		return "population"
	if d.category == "report":
		return reports.blocked(id,manual)
	return ""

func _eligible(id: String, site: Dictionary) -> bool:
	var d: Dictionary = cfg.events[id]
	if d.category == "report":
		return not reports.eligible(id,site.id).is_empty()
	if d.requires != "" and not site.flags.get(d.requires,false):
		return false
	if id=="mayday" and (site.indoor or site.facility or not safe_impact(site.p)):
		return false
	if d.category == "horde" and site.groups.is_empty():
		return false
	if d.category=="ground" and site.red.size()>=4:
		return false
	if id=="maintenance" and not site.flags.machine:
		return false
	if d.category == "scav" and ops.scav(site,id)==0:
		return false
	if d.category == "security" and id != "lockdown" and (not site.facility or site.get("deployed",false) or not ops.hidden(site.p)):
		return false
	if id in Ground and (not ops.hidden(site.p) or site.indoor and id not in ["tech_recovery","rescue"]):
		return false
	if id in Strikes and (site.indoor or raid.field_distance(site.p)<65 or not site.has("mass_center")):
		return false
	if d.category == "rotor" and site.indoor and id not in ["research","medevac"]:
		return false
	if id in ["blackout","machinery"] and site.machine.switched_on != (id=="blackout"):
		return false
	if id=="blackout" and (not site.machine.running or site.machine.def.has("provides_power")):
		return false
	for e in active.values():
		if e.site == site.id and e.id in ["lockdown","blackout"] and id in ["maintenance","machinery"]:
			return false
		if e.site == site.id and ((e.id in Ground or e.id in Inserts) and (id in Ground or id in Inserts)):
			return false
		if e.site == site.id and (e.category == d.category or (e.category=="ambient" and id in ["blackout","machinery"])):
			return false
		if e.site == site.id and ((id in Strikes and e.category=="rotor") or (e.id in Strikes and d.category=="rotor")):
			return false
	return true

func safe_impact(at: Vector3) -> bool:
	if raid.field_distance(at)<65:
		return false
	for exit: ExtractionPoint in raid.zone.extractions:
		if at.distance_to(exit.zone_pos())<exit.radius+38:
			return false
	var stations := raid.zone.get_node_or_null("FieldRecords")
	if stations:
		for desk: Node3D in stations.get_children():
			if at.distance_to(desk.global_position)<36:
				return false
	return true

func candidates(id: String, region := -1, sampled := false) -> Array:
	var sites := []
	if cfg.events[id].category == "report":
		# Authored stops can be a long walk from the twelve sampled AI regions.
		for key in reports.anchors.get(id,{}):
			if (region < 0 or key == region) and _eligible(id,locations[key]):
				sites.append(locations[key])
		return sites
	for site in (sample_sites if sampled else locations.values()):
		if sampled and Coop.phase=="active" and raid.field_distance(site.p)>Balance.SITE_RADIUS:
			continue
		if (region<0 or region==site.id) and _eligible(id,site):
			sites.append(site)
	return sites

func start(id: String, region := -1, manual := true, nearby := false) -> String:
	if not cfg.events.has(id):
		return "unknown operation"
	if manual:
		_refresh()
	var reason := _blocked(id,manual)
	if reason!="":
		return reason
	var sites := candidates(id,region,not manual)
	if sites.is_empty():
		return "no eligible site (%s)"%cfg.events[id].requires
	if nearby:
		var origin := raid.player.global_position
		sites.sort_custom(func(a,b): return origin.distance_squared_to(a.p)<origin.distance_squared_to(b.p))
	var d: Dictionary = cfg.events[id]
	var e := {}
	for i in mini(12,sites.size()):
		var site: Dictionary = sites.pop_at(0 if nearby else rng.randi_range(0,sites.size()-1))
		# Keep the region for AI ownership. Only free-placement tests may
		# move the presentation point away from the authored center.
		if nearby and region<0 and (i==0 or id=="insert" and i<8) and id in ["flyover","low_pass","formation","recon_flight","flare","insert","recon"]:
			var forward := Vector3.FORWARD.rotated(Vector3.UP,raid.player._yaw+i*2.4)
			var target := raid.player.global_position+forward*(40 if id=="flare" else 95)
			if raid.zone.bounds.grow(-15).has_point(Vector2(target.x,target.z)):
				var ground := raid.routes.closest(raid.get_world_3d().navigation_map,target)
				if ground.is_finite() and (raid.zone is ZoneWoodlands or ground.distance_to(target)<35):
					site = site.duplicate()
					site.p = ground
		e = {"serial":serial+1,"id":id,"category":d.category,"site":site.id,"p":site.p,"phase":"active","since":now,"age":0.0,"duration":d.duration,"members":[],"next":0.0,"nodes":[]}
		var ok := true
		match d.category:
			"report": ok = reports.begin(e)
			"air","rotor": ok = flights.begin(e,site)
			"ambient","weather": fx.begin(e,site)
			_: ok = ops.begin(e,site)
		if ok:
			break
		e.clear()
	if e.is_empty():
		return "no safe route"
	serial += 1
	last_id = id
	active[serial] = e
	cost += int(cfg.tiers[d.tier][1])
	ready_at[id] = now+d.cooldown
	ready_at[d.tier] = now+cfg.tiers[d.tier][2]
	return "started %d %s at %d"%[serial,id,e.site]

func _select() -> void:
	var id := _draw()
	if id != "":
		var result := start(id,-1,false)
		if result.begins_with("started") and OS.is_debug_build():
			starts[id] = int(starts.get(id,0))+1
	sample_sites.clear()

# A diagnostic can exercise the real sampler against a live region snapshot
# without spawning waves or rerolling any of the underlying loot tables.
func _draw() -> String:
	rolls += 1
	var pick := rng.randf()
	var tier := ""
	for k in cfg.tiers:
		pick -= float(cfg.tiers[k][0])
		if pick<=0:
			tier = k
			break
	if tier == "" or rng.randf()<.31 or now<ready_at.get(tier,0):
		return ""
	# Draw a bounded map-wide sample. Recent incidents get a seat in
	# the sample but still need their own live eligibility and roll.
	var pool := locations.values()
	if pool.is_empty():
		return ""
	sample_sites.clear()
	var offset := rng.randi_range(0,pool.size()-1)
	for i in mini(12,pool.size()):
		sample_sites.append(pool[(offset+int(i*pool.size()/12.0))%pool.size()] if pool.size()>12 else pool[i])
	for logbook in [evidence,aftermath]:
		if not logbook.is_empty():
			var site := nearest(logbook.back().p)
			if not sample_sites.has(site):
				sample_sites.append(site)
	for e in active.values():
		var site: Dictionary = locations[e.site]
		if not sample_sites.has(site):
			sample_sites.append(site)
	_refresh(false)
	var ids := []
	var weights := PackedFloat32Array()
	for id in cfg.events:
		var d: Dictionary = cfg.events[id]
		if d.tier != tier or _blocked(id,false)!="":
			continue
		var sites := candidates(id,-1,true)
		if sites.is_empty():
			continue
		if OS.is_debug_build():
			eligible_rolls[id] = int(eligible_rolls.get(id,0))+1
		ids.append(id)
		weights.append(reports.weight(id,d.weights[map]) * (1.5 if d.requires!="" and d.category!="report" else 1.0))
	return "" if ids.is_empty() else ids[rng.rand_weighted(weights)]

func finish(e: Dictionary, result: String) -> void:
	if not active.has(e.serial):
		return
	active.erase(e.serial)
	reports.release(e)
	if cfg.events[e.id].has("family"):
		results.append(_fact(e,result))
		if results.size()>48:
			results.pop_front()
	# Deploy and disembark consume this reservation by setting it to zero.
	# A storm, a crash or an abort before touchdown never creates the squad.
	resources.personnel += int(e.get("reserved",0))
	cost -= int(cfg.tiers[cfg.events[e.id].tier][1])
	fx.restore(e)
	for n in e.nodes:
		if is_instance_valid(n):
			n.queue_free()
	history.append({"id":e.id,"serial":e.serial,"site":e.site,"result":result,"at":now,"members":e.members})
	if history.size() > 64:
		history.pop_front()

func _fact(e: Dictionary, result: String) -> Dictionary:
	return {"id":e.id,"family":cfg.events[e.id].family,"site":e.site,"serial":e.serial,
		"at":int(now),"result":result,"observed":e.get("observed",false),
		"helper":e.get("helper",false),"anchor":e.get("key","")}

# Resolution reads a snapshot. It may be called for several squad members,
# so never retire actors, roll RNG or apply the regional change here.
func outcomes() -> Array:
	var facts := results.duplicate(true)
	for e in active.values():
		if cfg.events[e.id].has("family"):
			facts.append(_fact(e,e.get("result","unresolved")))
	return facts

func _physics_process(dt: float) -> void:
	if not raid or not raid.started or raid.finished:
		return
	now += dt
	if now>=_observe:
		observe(.5)
		_observe = now+.5
	if now>=_due:
		var before := Time.get_ticks_usec()
		if now>=next_roll:
			var delay := rng.randf_range(cfg.interval[0],cfg.interval[1])
			var busy := false
			if Coop.phase=="active" and Coop.world:
				busy = Coop.world.budget.overloaded or (raid.drifters and raid.drifters.overloaded)
				delay *= Balance.pacing(evidence,now,busy)
			next_roll = now + delay
			if not busy:
				_select()
		if not active.is_empty():
			_refresh(false)
		for e in active.values():
			e.age = now-e.since
			if now>=e.next:
				e.next = now+1.0
				reports.tick(e)
				if not active.has(e.serial):
					continue
				ops.tick(e,locations[e.site])
				if not active.has(e.serial):
					continue
				fx.tick(e)
			if e.age >= e.duration:
				finish(e,e.get("result","elapsed"))
		_due = now + (.65 if raid.drifters and raid.drifters.overloaded else .32)
		step_us = Time.get_ticks_usec()-before
		peak_us = maxi(step_us,peak_us)
	for e in active.values():
		e.age = now-e.since
		if e.category in ["air","rotor"]:
			flights.update(e,dt)
		elif e.id=="convoy":
			ops.drive(e,dt)
	ops.patrol(dt)

func command(args: PackedStringArray) -> String:
	var cmd := "status" if args.is_empty() else args[0]
	var id := args[1] if args.size()>1 else ""
	match cmd:
		"reports":
			return str({"region":reports.region,"issued":reports.issued,"next":reports.next_at,
				"eligible":eligible_rolls,"starts":starts,"results":outcomes()})
		"play":
			if args.size()>3 or (args.size()==3 and (not args[2].is_valid_int() or int(args[2])<0)):
				return "Usage: events play [id] [region]"
			if id=="":
				id = "flyover"
			if not cfg.events.has(id):
				return "Unknown event '%s'. Try events list."%id
			var result := start(id,int(args[2]) if args.size()==3 else -1,true,true)
			if not result.begins_with("started"):
				return "Cannot play %s (%s). Try events inspect %s."%[id,result,id]
			var point: Vector3 = active[serial].get("lz",active[serial].p)
			return "%s, %.0f m away at %s. Close console to resume."%[result,raid.player.global_position.distance_to(point),point]
		"start": return start(id,int(args[2]) if args.size()>2 else -1)
		"stop":
			if active.has(int(id)):
				finish(active[int(id)],"interrupted")
				return "stopped "+id
		"disable","enable":
			if cmd=="disable":
				disabled[id] = true
			else:
				disabled.erase(id)
			return str(disabled.keys())
		"seed":
			if id.is_valid_int():
				rng.seed = int(id)
				return "next draw seed "+id
		"tune":
			if cfg.events.has(id) and args.size()==4 and args[2].is_valid_float() and args[3].is_valid_float():
				cfg.events[id].weights[map] = maxf(0,float(args[2]))
				cfg.events[id].cooldown = maxf(0,float(args[3]))
				return str(cfg.events[id])
		"regions","list","inspect","status":
			_refresh()
			var lines := PackedStringArray()
			if cmd=="regions":
				for s in locations.values():
					lines.append("%s %s %s"%[s.id,s.name,s.p])
			elif cmd=="status":
				var counts := {}
				for rec in roster.values():
					counts[rec.faction] = counts.get(rec.faction,0)+1
				lines.append("seed %s draw %s cost %s tick %s peak %s us %s %s %s"%[rng.seed,rolls,cost,step_us,peak_us,Threat[stage],counts,resources])
				if raid.drifters:
					lines.append(str(raid.drifters.metrics()))
				for e in active.values():
					lines.append("#%d %s %s at %s %.1fs %s"%[e.serial,e.id,e.phase,e.site,e.age,e.members])
					if e.category not in ["horde","security"]:
						for member in e.members:
							if roster.has(member):
								lines.append("%d %s %s"%[member,roster[member].rep,roster[member].action])
				lines.append(str(history.slice(-4)))
				lines.append("Redline "+str(assessments))
			else:
				for key in cfg.events:
					if cmd=="inspect" and key!=id:
						continue
					var d: Dictionary = cfg.events[key]
					var why := _blocked(key,false)
					var sites := []
					if why=="" or cmd=="inspect":
						for s in candidates(key):
							sites.append(s.id)
					lines.append("%s %s w=%s needs %s %s sites=%s"%[key,d.tier,d.weights[map],d.requires,why,sites if cmd=="inspect" else sites.size()])
			return "\n".join(lines)
	return "Check events help."
