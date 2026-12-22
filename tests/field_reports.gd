extends Node
## Disposable profile. Real deployment, region graph, receiver, tablet and
## inventories. Fast-forward only the test camera, hold and director clocks.
const Reports := preload("res://scripts/events/field_reports.gd")
const Director := preload("res://scripts/events/director.gd")
var errors := 0
var checks := 0
var raid: Raid
var d: Director
var views := false
var overlap := false
var work := PackedInt64Array()
var activations := []

func check(valid: bool, title: String) -> void:
	checks += 1
	if not valid:
		errors += 1
		push_error("REPORT FAIL "+title)

func _ready() -> void:
	Profile.save_path = "user://report_checks_%d.json" % OS.get_process_id()
	overlap = "overlap" in OS.get_cmdline_user_args()
	views = overlap or "views" in OS.get_cmdline_user_args()
	set_physics_process(false)
	run.call_deferred()

func run() -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	check(Reports.catalogue().version==1,"supported catalogue")
	for name_: String in cfg.events:
		var op: Dictionary = cfg.events[name_]
		check(op.weights.size()==cfg.maps.size() and cfg.tiers.has(op.tier),"map and cost for "+name_)
	for row in Reports.catalogue().entries.values():
		check(cfg.events.has(row.event) and not row.text.is_empty(),"event definitions")
		if row.has("record"):
			var record := Reports.Evidence.record(row.record)
			check(not record.is_empty() and record.site==row.station and record.zone==row.zone,row.record+" belongs to the advertised site")
		if row.has("table"):
			check(ItemDB.loot_tables.has(row.table),row.label+" valid table")
	if "soak" in OS.get_cmdline_user_args():
		Profile.new_profile()
		var route := ["woodlands","everglades","everglades","badlands","woodlands","whiteout",
			"everglades","everglades","whiteout","woodlands","everglades","everglades"]
		for i in route.size():
			await deployment(route[i],i+1,true)
		cfg.maps.clear()
	var only := OS.get_environment("LH_REPORT_ZONE")
	if views and only=="":
		only = "everglades"
	for zone: String in cfg.maps:
		if only != "" and only != zone:
			continue
		await deployment(zone)
	Profile.delete_save()
	await get_tree().create_timer(.16).timeout
	print("REPORT TEST ",checks," checks, ",errors," failures")
	get_tree().quit(int(errors>0))

func deployment(zone: String, number := 14, soak := false) -> void:
	if not soak:
		Profile.new_profile()
	Profile.begin_raid(zone)
	raid = Raid.new()
	var cond := Raid.roll_conditions(number,[],zone)
	cond.world_events = true
	cond.population = "medium"
	cond.climate_forced = true
	raid.headless_test = not views
	raid.setup(cond)
	if zone=="everglades":
		raid.child_entered_tree.connect(func(child: Node):
			if child is ZoneEverglades:
				for scatter in child.find_children("ProtonScatter*", "", false, false):
					scatter.force_rebuild_on_load = false)
	var t := Time.get_ticks_msec()
	add_child(raid)
	while not raid.started and Time.get_ticks_msec()-t<180000:
		await get_tree().process_frame
	d = raid.world_events
	check(d!=null and not d.locations.is_empty(),zone+" director")
	if not d:
		raid.queue_free()
		await get_tree().process_frame
		return
	d.next_roll = INF
	print("REPORT LOAD ",zone," ",Time.get_ticks_msec()-t," ms ",d.locations.size()," regions")
	raid.player.condition.god_mode = true
	if raid.headless_test:
		raid.inventory_ui = preload("res://scripts/ui/inventory_screen.gd").new()
		raid.add_child(raid.inventory_ui)
		raid.hud = preload("res://scripts/ui/hud.gd").new()
		raid.hud.raid = raid
		raid.add_child(raid.hud)
		Raid.Fieldwork.connect_player(raid,raid.zone)
	await get_tree().physics_frame
	if overlap:
		await profile_overlap(zone)
		raid.queue_free()
		await get_tree().process_frame
		await get_tree().physics_frame
		return
	if soak:
		await play(number,zone)
		return
	for key in Reports.catalogue().entries:
		var row: Dictionary = Reports.catalogue().entries[key]
		if row.get("zone","")!=zone:
			continue
		var exists := false
		for nodes in d.reports.anchors.get(row.event,{}).values():
			for entry in nodes:
				if entry.key==key:
					exists = true
		check(exists,zone+" bound "+key)
	var stats := PackedInt64Array()
	for i in 31:
		var start := Time.get_ticks_usec()
		d._refresh(false)
		stats.append(Time.get_ticks_usec()-start)
	stats.sort()
	print("REPORT PROFILE ",zone," refresh median/p95/max us ",[stats[15],stats[29],stats[30]])
	if not views:
		sample(zone)
	check(d.reports.weight("distress",1)==1,"initial weight")
	d.reports.region = {"pressure":3,"recent":["signal"]}
	check(d.reports.weight("distress",1)>1 and d.reports.weight("signal",1)<1,"pressure favors real needs, suppresses repetition")
	check(d._blocked("signal",false)=="last regional report","no consecutive signal")
	var weather := raid.thermal.climate.duplicate(true)
	var quiet := d.start("gale")
	check(quiet.begins_with("started"),"weather eligibility")
	if not d.active.is_empty():
		d.finish(d.active[d.serial],"interrupted")
	check(raid.thermal.climate==weather,"restore weather")
	if not views:
		var migration := d.start("migration")
		if migration.begins_with("started"):
			var moving: Dictionary = d.active[d.serial]
			check(not moving.members.is_empty() and raid.drifters.pop.groups.has(moving.members[0]),"existing group")
			d.reports.tick(moving)
			d.finish(moving,"dispersed")
		print("MIGRATION ",zone," ",migration)
		if zone=="woodlands":
			var wind := raid.thermal.state.wind
			raid.thermal.state.wind = 13.0
			var crash := d.start("mayday")
			check(crash.begins_with("started"),"storm emergency "+crash)
			if crash.begins_with("started"):
				var jet: Dictionary = d.active[d.serial]
				jet.age = jet.mid - 4.1
				d.flights.update(jet,.017)
				jet.age = jet.mid - 4
				d.flights.update(jet,.017)
				jet.age = jet.mid+.02
				d.flights.update(jet,.017)
				check(jet.jets[0].wreck and d.aftermath.size()>=2,"physical crash and aftermath")
				d.finish(jet,jet.get("result","aborted"))
			var emergency := d.start("forced_landing")
			check(emergency.begins_with("started"),"safe emergency field "+emergency)
			if emergency.begins_with("started"):
				var flight: Dictionary = d.active[d.serial]
				for age in [20.4,20.6,31.0]:
					flight.age = age
					d.flights.update(flight,.1)
				check(not d.active.has(flight.serial) and d.outcomes().back().result=="down","controlled emergency landing")
				check(is_instance_valid(flight.aircraft) and not flight.aircraft.has_meta("operation"),"damaged aircraft remains in the field")
			var wave := d.start("forced_landing")
			check(wave.begins_with("started"),"second emergency approach")
			if wave.begins_with("started"):
				var blocked: Dictionary = d.active[d.serial]
				var spawn := raid.player.global_position
				raid.player.global_position = blocked.lz
				for age in [20.4,20.6,69.0]:
					blocked.age = age
					d.flights.update(blocked,.1)
				raid.player.global_position = spawn
				check(not d.active.has(blocked.serial) and d.outcomes().back().result=="aborted","abort approach over occupied landing")
			raid.thermal.state.wind = wind
			var people: int = d.resources.personnel
			var convoy := d.start("convoy")
			check(convoy.begins_with("started"),"physical convoy available "+convoy)
			if convoy.begins_with("started"):
				var run_: Dictionary = d.active[d.serial]
				var origin: Vector3 = run_.cars[0].global_position
				d.ops.drive(run_,.3)
				check(run_.cars.size()==2 and run_.cars[0].global_position.distance_to(origin)>1,"two moving cars")
				run_.age = run_.duration-29
				d.ops.drive(run_,.1)
				d.reports.tick(run_)
				check(run_.phase=="checkpoint" and run_.nodes.is_empty(),"halt reached, cars remain")
				d.finish(run_,"elapsed")
				check(d.resources.personnel+run_.members.size()==people,"no duplicated escort personnel")
			await cancel_approach()
	if zone in ["badlands","everglades"]:
		if views:
			await capture("quiet")
		await inspect("distress","assisted")
		await inspect("survivor_site","searched")
		# The airspace has cleared. Preserve all actual supply rolls.
		raid.thermal.state.wind = 2
		raid.thermal.state.severity = 0
		await inspect("supply_drop","searched")
		if zone=="badlands" and d.start("supply_drop").begins_with("started"):
			var cache: Dictionary = d.active[d.serial]
			cache.anchor.mark_searched()
			d.interacted(cache.anchor,raid.player)
			check(d.active.has(cache.serial),"no credit for reopening a scavenged cache")
			d.reports.tick(cache)
			check(not d.active.has(cache.serial) and d.outcomes().back().result=="picked over" and not d.outcomes().back().observed,"unobserved search cannot earn credit")
		check(d.start("logistics")!="started" and d.active.is_empty(),"no collection claim without market")
		Profile.bunker.instances.pc = {"def":"personal_computer","phase":"completed","container":"","upgrade":{}}
		Profile.decay = DeCay.eco.start(42)
		Profile.decay.events[0] = "Outage"
		var money := Profile.currency
		check(d.start("logistics").begins_with("started"),"real interruption")
		if not d.active.is_empty():
			var interruption: Dictionary = d.active[d.serial]
			d.reports.tick(interruption)
			d.finish(interruption,interruption.result)
		check(not Profile.decay.has("pickup") and Profile.currency==money,"no custody or money changes")
		Profile.decay.clear()
		Profile.bunker.instances.erase("pc")
	if zone!="woodlands":
		for a in raid.infected:
			if a is Stalker and a.state!=Infected.S.REST and raid.is_valid_combatant(a):
				raid.player.global_position = a.global_position+Vector3.BACK*9
				var s := d.start("sighting")
				check(s.begins_with("started"),"verified living variant "+s)
				if d.active.has(d.serial):
					var sight: Dictionary = d.active[d.serial]
					var body: Infected = sight.anchor
					raid.player.view.set_third_person(false)
					raid.player.global_position = body.global_position+Vector3.BACK*4
					raid.player.camera.look_at(body.eye_pos()+Vector3.BACK*10)
					d.reports.tick(sight)
					check(not sight.observed,"unseen variant behind player")
					raid.player.camera.look_at(body.eye_pos())
					d.reports.tick(sight)
					print("REPORT VISUAL CONTACT ",zone," ",sight.observed)
					d.finish(sight,"lost sight")
				break
	raid.player.global_position = raid.zone.player_spawn.origin
	var start := d.start("receiver_fault")
	check(start.begins_with("started"),"eligible fault "+start)
	if not d.active.is_empty():
		var fault: Dictionary = d.active[d.serial]
		check(fault.anchor.has_meta("receiver_fault"),"physical interruption")
		d.finish(fault,"interrupted")
		check(not fault.anchor.has_meta("receiver_fault"),"abort restores receiver")
	if zone!="whiteout":
		await inspect("receiver_fault","restored")
	await inspect("signal","copied")
	var first := d.outcomes()
	var later := d.outcomes()
	check(first==later and not later.is_empty(),"idempotent outcome read")
	first.front().id = "bad"
	check(d.outcomes().front().id!="bad","no mutation through snapshot")
	check(d.cost==0 and d.active.is_empty(),"release every reservation")
	check(raid.drifters.pop.conserved(),"shared population")
	print("REPORT FACTS ",zone," ",later)
	raid.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame

func cancel_approach() -> void:
	var people: int = d.resources.personnel
	var response := d.start("insert")
	check(response.begins_with("started"),"insertion before cancellation")
	if not response.begins_with("started"):
		return
	var flight: Dictionary = d.active[d.serial]
	var origin := raid.player.global_position
	var rng_state := d.rng.state
	raid.player.global_position = flight.lz+Vector3.RIGHT*80
	d.flights.update(flight,.016)
	check(flight.aircraft.has_meta(Director.Flights.CREW_MODELS),"nearby flight begins background loading")
	d.finish(flight,"interrupted")
	raid.player.global_position = origin
	check(d.rng.state==rng_state and d.resources.personnel==people,"cancelled background load skips rolls and releases personnel")
	await get_tree().process_frame
	await get_tree().process_frame
	check(not is_instance_valid(flight.aircraft),"cancelled aircraft released")
	var limit := Time.get_ticks_msec()+5000
	for look: String in Redline.LOOKS:
		var path := ScavModel.PATH % look
		while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_msec()<limit:
			await get_tree().process_frame
		await get_tree().process_frame
		check(ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,"cancelled request drained "+look)

func play(number: int, zone: String) -> void:
	# Advance the director in isolation between real physics frames. Keep
	# ordinary AI, health, navigation, world clock and inventory in the raid.
	d.set_physics_process(false)
	d.next_roll = d.rng.randf_range(22,74)
	var high := 0
	var peak := 0
	var windows := PackedInt64Array()
	for step in 300:
		var started := Time.get_ticks_usec()
		d._physics_process(1.0)
		windows.append(Time.get_ticks_usec()-started)
		high = maxi(high,d.active.size())
		peak = maxi(peak,d.cost)
		if step%15==0:
			await get_tree().physics_frame
	windows.sort()
	check(peak<=d.cfg.limits.cost and high<=d.cfg.limits.concurrent,"budget holds")
	check(d.reports.issued.size()<=Reports.catalogue().limit,"report cap")
	check(raid.drifters.pop.conserved(),"population conservation")
	if zone=="woodlands" or number==7:
		raid.abandon()
	else:
		for exit: ExtractionPoint in raid.zone.extractions:
			if exit.state=="available":
				raid.player.global_position = exit.zone_pos()
				exit.interact(raid.player)
				exit._process(exit.countdown+.1)
				break
	check(raid.finished,"completed exit or MIA")
	if raid.has_meta("result"):
		var result: Dictionary = raid.get_meta("result")
		var snapshot: Array = d.outcomes()
		check(result.operations==snapshot,"settlement snapshot")
		Profile.apply_raid_result(result)
		check(Profile.save() and Profile.load_save(),"read stored career")
		var saved := JSON.stringify(Profile.career)
		Profile.apply_raid_result(result)
		check(JSON.stringify(Profile.career)==saved,"no duplicate effects")
		print("SOAK ",number," ",zone," seed ",raid.conditions.seed," ",result.outcome,
			" peak slots/cost ",[high,peak]," median/p95/max us ",[windows[150],windows[284],windows[299]],
			" operations ",d.starts," state bytes ",saved.length())
	raid.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame

func sample(zone: String) -> void:
	var original := d.rng.state
	var selected := {}
	var blank := 0
	var samples := PackedInt64Array()
	for seed_ in range(1000,1128):
		d.rng.seed = seed_
		var t := Time.get_ticks_usec()
		var pick := d._draw()
		samples.append(Time.get_ticks_usec()-t)
		if pick=="":
			blank += 1
		else:
			selected[pick] = int(selected.get(pick,0))+1
		d.rng.seed = seed_
		check(pick==d._draw(),zone+" seeded replay "+str(seed_))
	d.sample_sites.clear()
	d.rng.state = original
	samples.sort()
	var eligible := d.eligible_rolls.duplicate()
	for id in eligible:
		eligible[id] /= 2
	print("REPORT SAMPLE ",zone," median/p95/max us ",[samples[64],samples[121],samples[127]]," blank ",blank," selected ",selected," eligible ",eligible)

func aim(target: Node3D) -> bool:
	var p := raid.player
	p.view.set_third_person(false)
	var directions := [Vector3.BACK,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD]
	if views and target.has_meta("receiver_fault"):
		directions = [Vector3(1,0,1).normalized(),Vector3(-1,0,1).normalized(),Vector3.BACK]
	for direction: Vector3 in directions:
		var offset := target.global_basis*direction
		for distance in [1.35,1.8,1.05]:
			p.global_position = target.global_position + offset * distance
			for h: float in [.6,.25,1.0]:
				var at := target.global_position+Vector3.UP*h
				var facing := p.eye_pos().direction_to(at)
				p._yaw = atan2(-facing.x,-facing.z)
				p._pitch = asin(facing.y)
				p.rotation.y = p._yaw
				p.head.rotation.x = p._pitch
				p.camera.look_at(at)
				p._update_interaction(0,false)
				if p.focus==target:
					return true
	return false

func inspect(id: String, expected: String) -> void:
	var svc = raid.inventory_ui.svc
	var before: int = Profile.tablet.mail.size()
	svc.radio_blocked = true
	var start := d.start(id)
	check(start.begins_with("started"),"eligible "+id+" "+start)
	if not start.begins_with("started"):
		svc.radio_blocked = false
		return
	var event: Dictionary = d.active[d.serial]
	var target: Node3D = event.anchor
	var inv := Profile.loadout.to_dict()
	d.reports.tick(event)
	check(not event.observed and Profile.tablet.mail.size()==before,"no signal")
	svc.radio_blocked = false
	event.pulse = 0
	d.reports.tick(event)
	check(event.observed and Profile.tablet.mail.size()==before+1,"received once")
	check(Profile.loadout.to_dict()==inv,"no award on receipt")
	check(not d.start(id).begins_with("started"),"exclusive target")
	if views and id=="distress":
		var limit := Time.get_ticks_msec()+3000
		while raid.receiver().strip.caption=="" and Time.get_ticks_msec()<limit:
			await get_tree().process_frame
		check(raid.receiver().strip.caption!="","received data drawn")
		await capture("traffic")
	raid.receiver().cancel(raid)
	if not aim(target):
		check(false,"focus "+event.key)
		d.finish(event,"unreachable")
		return
	if views:
		await capture(id)
		aim(target)
	# Exercise the player's ray, normal key and timed interaction.
	raid.player.set_physics_process(false)
	var disconnected := not views and id=="distress"
	svc.radio_blocked = disconnected
	Input.action_press("interact")
	await get_tree().physics_frame
	aim(target)
	print("REPORT INTERACTION ",event.key," ",raid.player.interaction_text()," pressed ",Input.is_action_just_pressed("interact")," ui open ", raid.player.ui_open," allowed ",raid.inventory_ui.can_open())
	raid.player._update_interaction(10,true)
	Input.action_release("interact")
	if disconnected:
		check(d.active.has(event.serial) and event.phase=="awaiting signal","capture count before link returns")
		check(Profile.tablet.mail.size()==before+1,"no premature receipt")
		svc.radio_blocked = false
		d.reports.tick(event)
		check(Profile.tablet.mail.size()==before+2,"exactly one receipt")
	if d.active.has(event.serial):
		check(false,"interaction did not resolve "+event.key)
		d.finish(event,"interrupted")
	check(d.outcomes().back().result==expected,"resolved "+event.key)
	if id=="distress":
		check(d.outcomes().back().helper,"personal assistance")
	if target is LootContainer:
		check(target.searched and raid.inventory_ui.is_open,"opened "+event.key)
	else:
		check(Reports.catalogue().entries[event.key].record in Profile.tablet.evidence,"copied "+event.key)
	if views and id=="distress":
		await get_tree().create_timer(1.2).timeout
		await capture("search")
	var n := d.outcomes().size()
	d.interacted(target,raid.player)
	check(d.outcomes().size()==n,"repeat action")
	raid.inventory_ui.abort()
	await get_tree().physics_frame
	raid.player.set_physics_process(true)

func capture(id: String) -> void:
	var elapsed := PackedInt64Array()
	for i in 20:
		var now := Time.get_ticks_usec()
		await get_tree().process_frame
		if i>=4:
			elapsed.append(Time.get_ticks_usec()-now)
	elapsed.sort()
	print("REPORT VIEW ",id," 16 frames median/max us ",[elapsed[8],elapsed[-1]]," draws/prims/video MB ",
		[Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		 Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		 Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0])
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.tmp"))
	check(frame.save_jpg("res://.tmp/report_"+raid.conditions.zone+"_"+id+".jpg",.92)==OK,"save capture")

# Profiling keeps the same director and engine timestep but times the entire
# method, including flight work outside the director's own step counter.
func _physics_process(dt: float) -> void:
	var before := Time.get_ticks_usec()
	d._physics_process(dt)
	work.append(Time.get_ticks_usec()-before)

# Tree notifications let the probe time the unmodified activation path.
# Readiness of the body precedes equipment and the last hitboxes.
func trace_agent(agent: Node) -> void:
	if not agent is ScavAgent or not agent.squad_id.begins_with("lift_"):
		return
	var before := Time.get_ticks_usec()
	var marks := []
	activations.append([agent.name,agent.weapon_stack.id if agent.weapon_stack else "",marks])
	agent.child_entered_tree.connect(func(part: Node):
		marks.append([part.name,Time.get_ticks_usec()-before])
		part.ready.connect(func():
			marks.append(["ready",Time.get_ticks_usec()-before]),CONNECT_ONE_SHOT))
	agent.ready.connect(func():
		marks.append(["complete",Time.get_ticks_usec()-before]),CONNECT_ONE_SHOT)

func profile_overlap(zone: String) -> void:
	d.set_physics_process(false)
	process_physics_priority = 1
	set_physics_process(true)
	var p := raid.player
	if zone=="everglades":
		p._yaw = PI
		p.rotation.y = PI
	print("OVERLAP scene ",zone," seed ",raid.conditions.seed," resolution ",get_viewport().size)
	await measure_phase("idle")
	raid.child_entered_tree.connect(trace_agent)
	var approach := "approach" in OS.get_cmdline_user_args()
	var staged := approach or "staged" in OS.get_cmdline_user_args()
	var cold := "cold" in OS.get_cmdline_user_args()
	const Key := Director.Flights.CREW_MODELS
	var flight := {}
	await get_tree().physics_frame
	var initial := Time.get_ticks_usec()
	var first := work.size()
	for id: String in ["insert","squall","distress" if zone=="everglades" else "receiver_fault","flare"]:
		var offset := work.size()
		var t := Time.get_ticks_usec()
		var result := d.start(id,-1,true,true)
		print("OVERLAP start ",id," us ",Time.get_ticks_usec()-t," ",result)
		check(result.begins_with("started"),"load "+id)
		if not result.begins_with("started"):
			set_physics_process(false)
			return
		if id=="insert":
			flight = d.active[d.serial]
			if cold:
				# Mark the test flight as already served, with an empty cache.
				flight.aircraft.set_meta(Key,[])
			print("OVERLAP landing ",flight.lz," distance ",p.global_position.distance_to(flight.lz))
		if staged:
			await RenderingServer.frame_post_draw
			var after_draw := Time.get_ticks_usec()-t
			await get_tree().create_timer(1).timeout
			await get_tree().physics_frame
			print("OVERLAP stage ",id," first draw us ",after_draw," physics us ",distribution(work.slice(offset)))
	var total := Time.get_ticks_usec()-initial
	if approach:
		var limit := Time.get_ticks_msec()+60000
		while d.now-flight.since+get_physics_process_delta_time()<29 and Time.get_ticks_msec()<limit:
			await get_tree().physics_frame
		print("OVERLAP elapsed before touchdown ",d.now-flight.since," physics us ",distribution(work))
	if staged:
		var count: int = flight.aircraft.get_meta(Key,[]).size()
		print("OVERLAP cached before touchdown ",count," static/video MiB ",
			[Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0])
		check(count==(Redline.LOOKS.size() if not cold and p.global_position.distance_to(flight.lz)<150 else 0),"nearby crews only")
		work.clear()
		first = 0
		initial = Time.get_ticks_usec()
		total = 0
	if not approach:
		flight.since = d.now-29.1
	await RenderingServer.frame_post_draw
	print("OVERLAP simultaneous starts us ",total," to landing draw us ",Time.get_ticks_usec()-initial,
		" first physics us ",work.slice(first))
	for sample in activations:
		print("OVERLAP actor us ",sample)
	check(d.active.size()==4 and d.cost==8 and d._blocked("recon",true)=="budget","all capacity reserved")
	await measure_phase("busy")
	check(not flight.aircraft.has_meta(Key),"released aircraft resources on landing")
	check(d.active.size()==4 and d.cost==8,"four jobs remain through sample")
	check(raid.drifters.pop.conserved(),"population conserved at capacity")
	check(d.active.values().any(func(e): return e.id=="insert" and e.members.size()==2),"two native personnel deployed")
	set_physics_process(false)

func distribution(times: PackedInt64Array) -> Array:
	if times.is_empty():
		return []
	var sorted := times.duplicate()
	sorted.sort()
	return [sorted.size(),sorted[sorted.size()/2],sorted[ceili(sorted.size()*.95)-1],sorted[-1]]

func measure_phase(phase: String) -> void:
	var last := Time.get_ticks_usec()
	var times := PackedInt64Array()
	for i in 100:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append(now-last)
		last = now
	print("OVERLAP ",phase," warmup frames us ",distribution(times)," physics us ",distribution(work))
	times.clear()
	work.clear()
	d.peak_us = 0
	last = Time.get_ticks_usec()
	for i in 240:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append(now-last)
		last = now
	var camera := get_viewport().get_camera_3d()
	var view := camera.global_transform
	print("OVERLAP ",phase," frames us ",distribution(times)," physics us ",distribution(work),
		" scheduled peak us ",d.peak_us," slots/cost ",[d.active.size(),d.cost]," eye ",view.origin," dir ",-view.basis.z)
	print("OVERLAP ",phase," native/agents/infected/groups/proxies/nodes ",
		[d.roster.size(),raid.scav_director.agents.size(),raid.infected.size(),raid.drifters.pop.groups.size(),
		raid.drifters.proxies.size(),Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	print("OVERLAP ",phase," calls/primitives/static MiB/video MiB ",
		[Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0])
	var frame := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.tmp"))
	check(frame.save_jpg("res://.tmp/report_overlap_"+phase+".jpg",.92)==OK,"save overlap capture")
	work.clear()
