extends Node
## Isolated deterministic stress fixture. Relocate one existing horde once.
## All damage, representation decisions and casualty accounting use raid code.
var failures := 0

func verify(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		failures += 1

func _ready() -> void:
	Profile.save_path = "user://events_encounter_%s.json"%OS.get_process_id()
	Profile.new_profile()
	var raid := Raid.new()
	raid.headless_test = true
	var cond := Raid.roll_conditions(14,[],"woodlands")
	cond.world_events = true
	cond.population = "high"
	raid.setup(cond)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	var w = raid.world_events
	var d := raid.scav_director
	var pop = raid.drifters.pop
	w.next_roll = INF
	await get_tree().physics_frame
	var near_site: Dictionary = w.nearest(d.sim.record_position(1))
	var outcome: String = w.start("insert",near_site.id)
	if not outcome.begins_with("started"):
		outcome = w.start("insert")
	verify(outcome.begins_with("started"),outcome)
	if failures>0:
		get_tree().quit(1)
		return
	var e: Dictionary = w.active[w.serial]
	var before: int = pop.id.size()
	e.since = -30
	await get_tree().physics_frame
	await get_tree().physics_frame
	verify(not e.members.is_empty(),"insertion failed")
	if failures>0:
		get_tree().quit(1)
		return
	var id: int = e.members[0]
	var pos: Vector3 = d.sim.record_position(id)
	var group = null
	for g in pop.groups.values():
		if g.members.size()>=6 and g.center.distance_to(raid.player.global_position)>360:
			group = g
			break
	verify(group!=null,"no suitable horde")
	if group==null:
		get_tree().quit(1)
		return
	for j in group.members.size():
		var slot: int = group.members[j]
		pop.pos[slot] = raid.drifters.habitat.snap(pos+Vector3(6+j%4,0,j/4))
	pop.reindex()
	w._refresh()
	print("Factions ",w.command(PackedStringArray(["status"])))
	print("Pressure ",w.start("overrun",near_site.id)," ",w.start("low_pass")," ",w.start("flare"))
	var elapsed := PackedInt64Array()
	var prev := Time.get_ticks_usec()
	var inventory = d.inventories[id]
	var dead: int = pop.dead
	var original_ids: PackedInt64Array = pop.id.duplicate()
	for i in 900:
		await get_tree().physics_frame
		var now := Time.get_ticks_usec()
		elapsed.append(now-prev)
		prev = now
	elapsed.sort()
	print("15s 60Hz simulation, physics interval median/p95/p99 us ",elapsed[450]," ",elapsed[855]," ",elapsed[891]," director peak us ",w.peak_us)
	print("Casualties ",pop.dead-dead," original members ",e.members," count ",pop.id.size()," roster ",d.sim.living_count())
	verify(pop.conserved() and pop.id.size()==before,"Drifter population changed")
	verify(pop.id==original_ids,"population identities changed")
	verify(pop.dead>dead,"no casualties in engagement")
	for member in e.members:
		if d.sim.is_alive(member):
			var hp: float = d.sim.record_health(member)
			var original = d.inventories[member]
			d.sim.force_representation(member,true)
			d._handle_requests()
			var body: ScavAgent = d.agents.get(member)
			verify(is_instance_valid(body) and body.inv==original and absf(body.hp-hp)<.1,"physical transition lost health or equipment")
			d.sim.force_representation(member,false)
			d._handle_requests()
			verify(d.inventories[member]==original and absf(d.sim.record_health(member)-hp)<.1,"abstract transition lost state")
		else:
			d.sim.force_representation(member,true)
			d._handle_requests()
			var remains: ScavAgent = d.agents.get(member)
			verify(not d.sim.is_alive(member) and (not is_instance_valid(remains) or remains.state==Scavenger.S.DEAD),"fallen member returned")
	verify(inventory==d.inventories.get(id),"duplicate loadout")
	w._refresh()
	check_salvage(raid)
	var receiver := raid.receiver()
	verify(receiver.request("rl_inbound",w),"FIELD receiver rejected event transmission")
	verify(not receiver.request("rl_inbound",w),"duplicate warning accepted")
	var carried := ItemStack.create("val_shard")
	carried.found_in_raid = true
	Profile.loadout.add_auto(carried)
	# Woodlands is exploration only. Exercise the ordinary result builder
	# while events are running without adding an extraction to this map.
	var extracted := raid.build_result("extracted","fixture")
	var lost := raid.build_result("died","")
	verify(extracted.value_found>=carried.total_value() and lost.found.is_empty(),"raid result lost carried value or credited an unextracted item")
	print("Encounter failures ",failures)
	Profile.delete_save()
	get_tree().quit(int(failures>0))

# A controlled opportunity after combat. Exercise native valuation, the
# container lock, and single ownership of the selected item.
func check_salvage(raid: Raid) -> void:
	var w = raid.world_events
	var d := raid.scav_director
	for rec in w.roster.values():
		if rec.faction!="scavenger" or rec.encounter or rec.visual_target!=0:
			continue
		var inv: ScavInventory = d.inventories[rec.id]
		var box := LootContainer.new()
		box.grid = InvGrid.new(4,4)
		var item := ItemStack.create("val_watch")
		if not inv.pack.can_fit(item):
			box.free()
			continue
		box.grid.add_auto(item)
		box.locked = true
		raid.add_child(box)
		box.global_position = rec.pos
		d._add_loot(box,false,0)
		var opportunity := {"id":"salvage"}
		w.ops.collect(opportunity,rec.id)
		verify(box.grid.contains(item) and not inv.pack.contains(item),"locked salvage moved")
		box.locked = false
		w.ops.collect(opportunity,rec.id)
		verify(box.searched and not box.grid.contains(item) and inv.pack.contains(item),"salvage ownership")
		print("Salvage participant ",rec.id," transferred ",opportunity.get("collected",false))
		return
	verify(false,"no available scav for salvage")
