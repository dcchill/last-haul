extends RefCounted
var t

func test_operations() -> void:
	for map in ["woodlands","everglades","whiteout"]:
		print("EVENT TEST ",map)
		Profile.new_profile()
		var raid := Raid.new()
		var cond := Raid.roll_conditions(14,[],map)
		cond.world_events = true
		cond.population = "medium"
		raid.headless_test = true
		raid.setup(cond)
		if map=="everglades":
			raid.child_entered_tree.connect(func(child: Node):
				if child is ZoneEverglades:
					for scatter in child.find_children("ProtonScatter*", "", false, false):
						scatter.force_rebuild_on_load = false)
		t.add_child(raid)
		var start := Time.get_ticks_msec()
		while not raid.started and Time.get_ticks_msec()-start<150000:
			await t.get_tree().process_frame
		t.check(raid.started,map+" ready")
		var w = raid.world_events
		if not w or w.locations.is_empty():
			t.check(false,map+" missing director or regions")
			raid.queue_free()
			await t.get_tree().process_frame
			continue
		w.next_roll = INF
		await t.get_tree().physics_frame
		print(map," regions ",w.locations.size()," groups ",raid.drifters.pop.groups.size()," roster ",w.roster.size())
		t.check(raid.scav_director!=null,"native simulation")
		var prior := raid.rng.state
		t.check(w.command(PackedStringArray(["play","flyover","bad"])).begins_with("Usage"),"reject invalid region")
		var s: String = w.command(PackedStringArray(["play"]))
		t.check(s.begins_with("started"),s)
		t.eq(w.active[w.serial].site,w.nearest(raid.player.global_position).id,"play defaults to nearby flyover")
		t.eq(raid.rng.state,prior,"isolated rolls")
		t.eq(w.start("formation"),"occupied","one jet operation")
		var flight: Dictionary = w.active.values()[0]
		t.check(not raid.zone.bounds.has_point(Vector2(flight.jets[0].position.x,flight.jets[0].position.z)),"beyond map")
		flight.since = w.now-flight.mid
		t.check(w.start("gale").begins_with("started"),"concurrent weather")
		t.check(w.start("flare").begins_with("started"),"concurrent flare")
		t.check(w.start("transmission").begins_with("started"),"four active")
		t.eq(w.start("patrol"),"budget","budget lock")
		await t.get_tree().physics_frame
		for e in w.active.values():
			w.finish(e,"test")
		t.eq(w.cost,0,"released")
		w.command(PackedStringArray(["disable","air"]))
		t.eq(w.start("flyover"),"disabled","disable")
		w.command(PackedStringArray(["enable","air"]))
		if map=="whiteout":
			t.eq(w.start("convoy"),"map","no cars")
			t.eq(w.start("insert"),"map","no helicopters")
			t.check(w.start("lockdown").begins_with("started"),"security gate")
		else:
			var result: String = w.start("insert")
			t.check(result.begins_with("started"),"insert "+result)
			if result.begins_with("started"):
				var e: Dictionary = w.active[w.serial]
				e.since = w.now-30
				await t.get_tree().physics_frame
				await t.get_tree().physics_frame
				t.check(e.members.size()>0,"squad deployed")
				for id in e.members:
					t.check(raid.scav_director.sim.is_alive(id),"native survivor")
				e.since = w.now-89
				await t.get_tree().physics_frame
				await t.get_tree().physics_frame
				t.eq(e.category,"ground","mission continues")
				w.finish(e,"test")
			if map=="woodlands":
				t.check(w.start("convoy").begins_with("started"),"road convoy")
				await t.get_tree().physics_frame
				for e in w.active.values():
					w.finish(e,"test")
				await _strike(raid)
		if map!="woodlands":
			for id in ["drone","sweep"]:
				var result: String = w.start(id)
				t.check(result.begins_with("started"),id+" "+result)
				await t.get_tree().physics_frame
		if map=="woodlands":
			t.check(w.start("patrol").begins_with("started"),"ground operation")
			t.check(w.start("flare").begins_with("started"),"flare")
			t.check(w.start("recon").begins_with("started"),"recon")
		t.check(raid.drifters.pop.conserved(),"population conserved")
		print("status ",w.command(PackedStringArray(["status"])))
		var samples := PackedFloat64Array()
		for i in 30:
			var tick := Time.get_ticks_usec()
			w._refresh(false)
			samples.append(Time.get_ticks_usec()-tick)
		samples.sort()
		print("EVENT PROFILE ",map," refresh median/p95/max us ",samples[15]," ",samples[28]," ",samples[29])
		for i in 30:
			await t.get_tree().physics_frame
		for e in w.active.values():
			w.finish(e,"test")
		if map=="woodlands":
			await _threat(raid)
		w.ready_at.clear()
		w.command(PackedStringArray(["seed","351"]))
		var attempts := 0
		while w.active.size()<2 and attempts<24:
			w.now += 75
			w._select()
			attempts += 1
		t.check(w.active.size()>=2,"independent seeded operations")
		print("EVENT ROLL ", map, " ",w.active.keys()," ",w.last_id)
		await t.get_tree().physics_frame
		raid.queue_free()
		await t.get_tree().process_frame
		await t.get_tree().physics_frame

func _strike(raid: Raid) -> void:
	var w = raid.world_events
	var pop = raid.drifters.pop
	var point: Vector3 = w.locations.values()[0].p
	var g = pop.new_group()
	pop.sealed = false
	for i in 20:
		pop.add(g,point+Vector3(i%5,0,i/5),0)
	pop.finish()
	var initial: int = pop.dead
	for abort in [true,false]:
		var s: String = w.start("containment_strike",w.locations.values()[0].id)
		t.check(s.begins_with("started"),s)
		if not s.begins_with("started"):
			return
		var e: Dictionary = w.active[w.serial]
		e.since = w.now-e.mid+10
		await t.get_tree().physics_frame
		await t.get_tree().physics_frame
		t.check(e.warned,"warning precedes impact")
		var p := raid.player.global_position
		if abort:
			raid.player.global_position = e.p
		e.since = w.now-e.mid-.1
		await t.get_tree().physics_frame
		await t.get_tree().physics_frame
		raid.player.global_position = p
		t.eq(e.result,"aborted" if abort else "impact","revalidated target")
		w.finish(e,"test")
	t.check(pop.dead>initial,"finite casualties")

func _threat(raid: Raid) -> void:
	var w = raid.world_events
	var p := raid.player
	var a := raid.spawn_scavenger({"pos":p.global_position+Vector3.BACK*3,"faction":"redline"})
	var old := Profile.infection.duplicate()
	Profile.infection = Infection.new_state()
	w.observe(1.0)
	t.check(not raid.are_hostile(p,a),"unprovoked neutral")
	t.eq(raid.scav_director.sim.relation("player","redline"),0,"native neutral")
	Profile.infection.severity = 82.0
	for n in 8:
		w.observe(.5)
	t.eq(w.stage,2,"observed warning")
	a.global_position += Vector3.RIGHT*65
	for n in 12:
		w.observe(.5)
	t.eq(w.stage,0,"de-escalates")
	a.global_position -= Vector3.RIGHT*65
	for n in 25:
		w.observe(.5)
	t.check(raid.are_hostile(p,a),"persistent symptoms escalate")
	t.eq(raid.scav_director.sim.relation("player","redline"),-1,"native hostile")
	Profile.infection = old
