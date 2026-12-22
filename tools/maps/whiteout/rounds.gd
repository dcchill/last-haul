extends RefCounted
## Run the actual Raid scene repeatedly in one process with a disposable save.
## Stations are visited by test positioning. Endurance runs the raid, body
## and climate on their normal signals with a deterministic frame delta.
var tree: SceneTree
var parent: Node
var failures := 0
var raid: Raid
var tested := {}
var p: Player

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func wait(n: int) -> void:
	for i in n:
		await tree.physics_frame

func visit(pos: Vector3) -> void:
	p.global_position = pos + Vector3.UP*.02
	p.velocity = Vector3.ZERO
	await wait(25)

func scenario(id: String, cable: bool) -> Dictionary:
	for seed_id in range(1,220):
		var c := Raid.roll_conditions(seed_id,[],"whiteout")
		if c.profile==id and c.cable==cable:
			c["climate_forced"] = true
			c["whiteout_clear"] = true
			return c
	return {}

func run(node: Node, duration: bool) -> int:
	parent = node
	tree = parent.get_tree()
	var trials := [["stable",true,3],["partial",false,4],["emergency",false,0],["disruption",false,1],["stable",false,2]]
	if duration:
		trials = [["partial",true,-1]]
	for trial in trials:
		Profile.new_profile()
		var c := scenario(trial[0],trial[1])
		check(not c.is_empty(),"No rolled variant")
		if c.is_empty():
			break
		var start := Time.get_ticks_msec()
		raid = Raid.new()
		raid.setup(c)
		raid.headless_test = true
		parent.add_child(raid)
		while not raid.started and Time.get_ticks_msec()-start<240000:
			await tree.process_frame
		check(raid.started,"Raid start failed")
		if not raid.started:
			break
		p = raid.player
		p.intent_override = DPMIntent.new()
		await wait(35)
		var zone = raid.zone
		print("RAID ",trial," seed ",c.seed," start ",c.insertion," ms ",Time.get_ticks_msec()-start," nav_ms ",raid.nav_ms," total MiB ",OS.get_static_memory_usage()/1048576)
		check(zone.extractions.size()==5 and zone.lift.powered==c.facility.lift,"Extraction count or lift")
		for j in 3:
			check(zone.extractions[j].state=="available","Failed public route")
		check((zone.cable_exit.state=="available")==c.cable,"Cable state")
		if duration:
			await _exposure()
		else:
			await _depart(trial[2])
		raid.queue_free()
		await wait(28)
		check(Game.raid==null,"Stale raid")
		print("FREED memory MiB ",OS.get_static_memory_usage()/1048576," objects ",Performance.get_monitor(Performance.OBJECT_COUNT)," orphans ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	print("ROUNDS failures ",failures)
	return failures

func _depart(idx: int) -> void:
	var zone = raid.zone
	var e: ExtractionPoint = zone.extractions[idx]
	if not raid.conditions.cable:
		await visit(zone.cable_exit.zone_pos())
		zone.cable_exit.interact(p)
		check(zone.cable_exit.state=="locked","Suspended service accepted passenger")
	await visit(e.zone_pos())
	if e==zone.service_exit:
		e.interact(p)
		check(e.state=="locked","No badge")
		check(p.loadout.add_auto(ItemStack.create("wo_security")),"No space for card")
		await wait(20)
	check(e.state=="available","Exit unavailable at "+e.display_name)
	e.interact(p)
	await wait(50)
	check(e.progress()>.01,"Countdown did not start")
	await visit(Vector3(0,88.12,184))
	check(e.state=="available" and e.progress()==0.0,"Leaving did not cancel departure")
	await visit(e.zone_pos())
	e.interact(p)
	await wait(ceili(e.countdown*60)+36)
	print("EXIT ",e.display_name," at ",p.global_position," state ",e.state," duration ",raid.elapsed)
	check(raid.finished and raid.has_meta("result") and raid.get_meta("result").outcome=="extracted" and raid.get_meta("result").extract_name==e.display_name,"Result missing "+e.display_name)

func _exposure() -> void:
	var th := raid.thermal
	# The standard trial still includes untreated HELIX. Isolate only the
	# environmental clock and deadline when explicitly requested.
	var protected := OS.get_cmdline_user_args().has("protected_clock")
	if protected:
		p.condition.god_mode = true
		print("CLOCK PROBE death disabled")
	# Include all five bands in a single clock test.
	th.climate.bands = [[0,0],[320,1],[760,2],[1200,3],[1600,4],[2190,1],[2720,0]]
	var initial := th.state.hour
	var first := p.thermal.body.core_c
	p.global_position = Vector3(-370,216,-39)
	var valley_min := first
	var cold := 0.0
	var peak_snow := 0.0
	var low_snow := 1.0
	var last_report := -1
	while not raid.finished and raid.elapsed<3002:
		if raid.elapsed>125 and p.global_position.x< -300:
			p.global_position = Vector3(-48,56.15,124)
			cold = p.thermal.body.core_c
		await tree.physics_frame
		if p.dead:
			print("ENDURANCE stopped at ",raid.elapsed," cause ",p.get_meta("death_cause","unknown"))
			break
		peak_snow = maxf(peak_snow,raid.zone.terrain.accumulation)
		low_snow = minf(low_snow,raid.zone.terrain.accumulation)
		valley_min = minf(valley_min,p.thermal.body.core_c)
		tested[roundi(th.state.severity)]=true
		if int(raid.elapsed/400)>last_report:
			last_report = int(raid.elapsed/400)
			print("MINUTE ",raid.elapsed/60," core ",p.thermal.body.core_c," air ",p.thermal.env.air_c," state ",th.state.severity," snow ",raid.zone.terrain.accumulation)
	print("CLOCK ",raid.elapsed," hours ",th.state.hour-initial," core ",first," summit ",cold," minimum ",valley_min," end ",p.thermal.body.core_c," PA ",raid.zone.acoustics.announced," bands ",tested.keys()," cover ",low_snow," to ",peak_snow)
	check(raid.finished and raid.has_meta("result") and raid.get_meta("result").outcome=="mia","Deadline outcome")
	check(absf(raid.elapsed-3000)<.27 and absf(fposmod(th.state.hour-initial,24)-5)<.025,"Raid or climate duration")
	check(cold<first and p.thermal.body.core_c>cold and peak_snow>low_snow+.36,"Cooling, recovery or cover")
	check(tested.size()==5 and raid.zone.acoustics.announced>8,"Weather or PA")
