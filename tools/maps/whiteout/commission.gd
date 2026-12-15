extends RefCounted
## Exercise production interactions and raid settlement with a disposable profile.
var errors := 0
var raid: Raid
var zone
var p: Player

func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

func wait_frames(count: int) -> void:
	for j in count:
		await p.get_tree().physics_frame

func move_to(point: Vector3) -> void:
	p.global_position = point+Vector3.UP*.03
	p.velocity = Vector3.ZERO
	await wait_frames(6)

func run(session: Raid) -> int:
	raid = session
	zone = raid.zone
	p = raid.player
	p.intent_override = DPMIntent.new()
	var climate := raid.thermal.climate
	var state := Climate.State.new()
	Climate.sample(climate,3000,state)
	check(is_equal_approx(fposmod(state.hour-float(climate.start_hour),24),5),"Wrong five-hour clock")
	var levels := {}
	var profiles := {}
	for i in 64:
		var c := Raid.roll_conditions(i,[],"whiteout")
		check(c.deadline==3000 and c.profile!="" and not (c.cable and c.facility.cable==0),"Facility roll incompatible")
		profiles[c.profile]=true
		for band in c.climate.bands:
			Climate.sample(c.climate,band[0],state)
			levels[roundi(state.severity)]=true
	check(profiles.size()==4 and levels.size()==5,"Missing profile or weather")
	var sample := ThermalSample.new()
	for at in [Vector3(0,57,138),Vector3(0,73,184),Vector3(-370,216,-39),Vector3(420,8,-90),Vector3(0,89,184)]:
		raid.thermal.sample(at,sample)
		print("AIR ",at," ",sample.air_c," shelter ",sample.shelter)
		if at.y<80 and at.y>50:
			check(sample.air_c>1 and sample.shelter>.8,"Underground cold leak")
	var bands := {}
	for x in range(-510,510,6):
		for z in range(-510,510,6):
			var p0: Vector3 = zone.terrain.ground(Vector2(x,z))
			bands[snappedf(zone.snow.contact(p0).x,.01)]=true
	check(bands.size()==6,"Missing snow depths")
	check(zone.snow.contact(Vector3(420,7,-90)).y<.4,"Ice traction")
	print("ROLLS ",profiles.keys()," weather ",levels.keys()," speeds ",bands.keys())
	_hibernation()
	await _discovery()
	_security()
	_chain()
	var ladder
	for child in zone.get_node("D01").get_children():
		if child.has_method("landing"):
			ladder = child
			break
	check(ladder!=null,"No D01 ladder")
	if ladder:
		await move_to(ladder.landing(false))
		ladder.interact(p)
		await wait_frames(260)
		print("CLIMB ",p.global_position)
		check(absf(p.global_position.y-95.12)<.2,"Ladder ascent")
		ladder.interact(p)
		await wait_frames(260)
		check(absf(p.global_position.y-88.12)<.2,"Ladder descent")
	var door
	for l in zone.bulkheads:
		if l.required=="technical" and l.get_parent().name=="D01":
			door = l
			break
	check(door!=null,"No technical reader")
	if door:
		await move_to(door.to_global(Vector3(.66,0,-door.inside*1.5)))
		door.interact(p)
		check(door.locked,"No card admitted")
		var badge := ItemStack.create("wo_technical")
		badge.found_in_raid = true
		check(p.loadout.add_auto(badge),"Cannot add access card")
		p.crouching = true
		door.interact(p)
		await wait_frames(55)
		print("AJAR ",door.panel.rotation.y)
		check(door.is_open and door.ajar and not door.locked,"Partial travel")
		door.interact(p)
		await wait_frames(55)
		print("FULL ",door.panel.rotation.y)
		check(door.is_open and not door.ajar,"Full travel")
		door.interact(p)
		await wait_frames(55)
		check(not door.is_open,"Latch")
	var pane = zone.panes[0]
	var vol := raid.thermal.innermost(pane.global_position)
	var t0 := vol.target_c(raid.thermal.state) if vol else 0.0
	pane.interact(p)
	check(pane.collision_layer==0 and not pane.intact,"Pane collision")
	check(vol and vol.target_c(raid.thermal.state)<t0,"Pane did not leak")
	for row in zone.containers:
		check(row.grid!=null and ItemDB.loot_tables.has(row.table_id),"Invalid loot")
	print("OPERATIONS ",zone.bulkheads.size()," moving leaves, ",zone.panes.size()," panes, ",zone.containers.size()," searchable")
	var exit: ExtractionPoint = zone.extractions[0]
	await move_to(exit.zone_pos())
	exit.interact(p)
	await wait_frames(660)
	check(raid.finished and raid.has_meta("result") and raid.get_meta("result").outcome=="extracted","Standard extraction")
	if raid.has_meta("result"):
		check(Profile.has_discovery("wo_departures"),"Record not committed on departure")
		Profile.apply_raid_result(raid.get_meta("result"))
		check(Profile.loadout.count_item("wo_technical")==1,"Recovered item not retained")
		Profile.apply_raid_result(raid.build_result("died",""))
		check(Profile.loadout.count_item("wo_technical")==0,"Card survived death")
	print("COMMISSION failures ",errors)
	return errors

func _chain() -> void:
	var previous := Profile.discoveries.duplicate()
	var file = zone.archive
	var original = file.note
	check(original!=null and file.next==0,"First assignment missing")
	for idx in file.CASES.size():
		if idx>0:
			file.prepare(zone)
		var task: Array = file.CASES[idx]
		var jobs: Array = file.visible_assignments()
		check(jobs.size()==idx+1 and jobs.front().id==task[0],"Unreleased assignment")
		check(file.note!=null and file.note.record_id==task[0],"Unreachable board "+task[0])
		Profile.add_discovery(task[0])
		if idx>0 and file.note:
			file.note.queue_free()
	Profile.discoveries.assign(previous)
	file.note = original
	file.next = 0
	raid.show_record("wo_departures")
	check(not Profile.has_discovery("wo_departures") and raid.pending_discoveries.has("wo_departures"),"Filed before extraction")
	print("ARCHIVE ",file.CASES.size()," stages checked")

func _security() -> void:
	var d = zone.security["D01"]
	var g = zone.security["B3-06"]
	check(d.units[1].style=="SD-4" and g.units[1].style=="Turret","Unstaffed test sector")
	check(d.units[1].position.distance_to(d.units[1].anchor)<.05 and d.units[1].position.y>7,"Drone altitude")
	for expected in [1,2,3]:
		d.advance(3.2,true)
		check(d.stage==expected and g.stage==0,"Alert scope or sequence")
	check(d.gate!=null and d.gate.collision_layer==1,"Containment barrier")
	d.advance(2,false)
	d.advance(8,false)
	check(d.stage==0 and d.gate.collision_layer==0,"Barrier did not release")
	var info := DamageInfo.new()
	info.amount = 225
	d.units[1].apply_ballistic(info)
	d.advance(30,false)
	check(not d.units[1].live() and g.units[1].live(),"Lost per-raid damage")
	print("SECTORS ",zone.security.size()," incident contained, recovery and damage checked")

func _hibernation() -> void:
	check(raid.drifters.pop.conserved(),"Drifter population changed")
	check(not raid.drifters.pop.groups.is_empty(),"Missing Drifter groups")
	for kind in ["brute"]:
		var actor := raid.spawn_infected(kind,Vector3(0,64.12,178),[],true,15)
		var pop = zone.population
		pop.adapt(actor)
		var unit: Dictionary = pop.sleepers.back()
		pop.respond(unit,-28)
		var cold := actor.run_speed
		check(actor.state==Infected.S.REST,"Awake in cold")
		actor.on_stimulus(actor.global_position,16,"door",null,.12)
		check(actor.state==Infected.S.INVESTIGATE,"No reaction to disturbance")
		actor.set_state(Infected.S.IDLE,"quiet")
		actor.state_t=6
		pop.respond(unit,-28)
		check(actor.state==Infected.S.REST,"No dormancy")
		actor.state_t=60
		pop.respond(unit,15)
		print("THAW ",kind," speed ",cold," -> ",actor.run_speed)
		check(actor.state==Infected.S.INVESTIGATE and actor.run_speed>cold,"Cold response inverted")
		raid.infected.erase(actor)
		pop.sleepers.pop_back()
		actor.queue_free()

func _discovery() -> void:
	var service := preload("res://scripts/field_os/service.gd").new()
	service.setup(p,raid,null)
	var port
	for device in p.get_tree().get_nodes_in_group("field_stations"):
		if device.station_id=="Borealis/B3-06":
			port=device
			break
	check(port!=null,"Gallery terminal missing")
	if not port:
		return
	await move_to(port.global_position+Vector3(0,-1.1,1.3))
	zone.update_visited(p.global_position)
	service.scan()
	check(zone.survey.floor_id=="wo/B3" and zone.survey.below,"Wrong floor at Gallery")
	check(not service.positioning() and not service.valid_device(port,"Gallery"),"Unconnected station leak")
	check(port.connect_cable(p),"Gallery out of cable range")
	service.scan()
	check(service.valid_device(port,"Gallery") and port.devices.Gallery.camera is Camera3D,"No local video")
	var key := "wo/B3"
	var plan: Dictionary = service.chart.plans.get(key,{})
	check(plan.get("surveyed",{}).size()==1,"Unvisited wings revealed")
	check(service.accept(key,port.catalog[key]),"Plan download failed")
	check(service.chart.plans[key].surveyed.has("B3-06"),"Download erased surveyed areas")
	var directory = zone.get_node("B3-06/Directory")
	var part: Dictionary = service.chart.plans[key].surveyed["B3-06"]
	var visited: Array = part.rooms.duplicate()
	directory.interact(p)
	check(part.rooms.size()>=visited.size() and 0 not in part.rooms,"Directory leaked Gamma reserve")
	await move_to(Vector3(0,88.12,184))
	zone.update_visited(p.global_position)
	service.scan()
	check(not service.valid_device(port,"Gallery") and not zone.survey.below,"Cable did not release")
	zone.get_node("D01/Directory").interact(p)
	var plant: Dictionary = service.chart.plans["wo/D01/1"].surveyed.D01
	check(3 in plant.rooms and 2 not in plant.rooms,"Directory missing staff desk or revealed water treatment")
	print("FIELD station ",port.station_id," floors ",service.chart.plans.keys())
