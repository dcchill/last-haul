extends RefCounted
const C := preload("res://scripts/campaign/career.gd")
const Catalog := C.Orders.Catalog
var t

func definition(title: String) -> Dictionary:
	var job := Catalog.fresh(title)
	job.brief = "Return safely."
	job.reply = "Filed."
	return job

func install(id: String, fields: Dictionary) -> void:
	var job := definition(id)
	job.merge(fields,true)
	C.Orders.WORK[id] = job

func result(zone: String, outcome: String, desks := [], kills := {}) -> Dictionary:
	return {"admission":Profile.raid_counter,"conditions":{"zone":zone},"outcome":outcome,"visited_desks":desks,"quest_kills":kills,"shots":0}

func test_authoring_reference_validation() -> void:
	var jobs := Catalog.read_json(Catalog.DISPATCHES)
	var items := Catalog.items()
	var skills := Catalog.skills()
	var records := Catalog.evidence()
	for id in jobs:
		t.eq(Catalog.job_errors(id,jobs[id],jobs,items,skills,records),[],"shipped "+id)
	var job := definition("New")
	jobs.new_dispatch = job
	job.zone = "woodlands"
	t.check(not Catalog.job_errors("new_dispatch",job,jobs,items,skills,records).is_empty(),"Woodlands has no exits")
	job.zone = "everglades"
	job.site = "bl_ellis"
	t.check(not Catalog.job_errors("new_dispatch",job,jobs,items,skills,records).is_empty(),"wrong map station")
	job.site = "visitor"
	job.reward_item = "bl_west_orders"
	t.check(not Catalog.job_errors("new_dispatch",job,jobs,items,skills,records).is_empty(),"cannot create protected evidence")
	job.erase("reward_item")
	job.requires_all = ["new_dispatch"]
	t.check(not Catalog.cycle_errors(jobs).is_empty(),"self dependency")
	job.requires_all = ["count"]
	t.eq(Catalog.cycle_errors(jobs),[],"real dependency")
	t.eq(Catalog.job_errors("new_dispatch",job,jobs,items,skills,records),[],"valid draft")
	t.check(not Catalog.unlocked(job,{}),"locked")
	t.check(Catalog.unlocked(job,{"count":1}),"resolved")
	job.requires_any = ["clinic","boats"]
	t.check(not Catalog.unlocked(job,{"count":1}),"AND plus ANY")
	t.check(Catalog.unlocked(job,{"count":1,"boats":1}),"alternative satisfied")
	job.case_gate = "signal"
	job.case_choice = "West"
	t.check(not Catalog.unlocked(job,{"count":1,"boats":1},{"signal":"East"}),"exclusive outcome")
	t.check(Catalog.unlocked(job,{"count":1,"boats":1},{"signal":"West"}),"correct outcome")

func test_accepted_revision_multiple_returns() -> void:
	Profile.new_profile()
	install("studio_first",{"site":"visitor","item":"mat_hardware","count":2,"item_fir":true,"kill":"drifter","kill_count":2,"fee":90,"reward_item":"med_bandage","reward_count":1,"xp_skill":"survival","xp_amount":10})
	install("studio_second",{"site":"visitor","kill":"drifter","kill_count":2,"fee":70})
	install("studio_next",{"requires_all":["studio_first"],"requires_any":["studio_second"]})
	t.eq(C.perform(Profile,"accept","studio_first"),"","accept first")
	t.eq(C.perform(Profile,"accept","studio_second"),"","accept second")
	t.check(C.perform(Profile,"accept","studio_next")!="","blocked prerequisite")
	t.check(C.perform(Profile,"accept","studio_first")!="","duplicate acceptance")
	C.Orders.WORK.studio_first.count = 12
	t.check(Profile.load_save() and C.Orders.active(Profile.career,"studio_first").count==2,"accepted terms survive content edits")
	var wallet := Profile.currency
	var reward := Profile.stash.count_of("med_bandage")
	var skill := SkillProgression.total(Profile.character.skills,"survival")
	t.check(Profile.loadout.add_auto(ItemStack.create("mat_hardware",2)),"old supplies")
	Profile.begin_raid("everglades")
	Profile.apply_raid_result(result("everglades","extracted",["visitor"],{"stalker":2}))
	t.eq(Profile.currency,wallet,"wrong enemy ignored")
	Profile.begin_raid("everglades")
	Profile.apply_raid_result(result("everglades","died",["visitor"],{"drifter":2}))
	t.eq(Profile.currency,wallet,"death loses return objectives")
	Profile.begin_raid("badlands")
	Profile.apply_raid_result(result("badlands","extracted",["visitor"],{"drifter":2}))
	t.eq(Profile.currency,wallet,"wrong map ignored")
	var no := Profile.begin_raid("everglades")
	var supplies := ItemStack.create("mat_hardware",2)
	supplies.found_in_raid = true
	t.check(Profile.loadout.add_auto(supplies),"eligible supplies")
	var done := result("everglades","extracted",["visitor","visitor"],{"drifter":2})
	t.eq(done.admission,no,"actual admission")
	Profile.apply_raid_result(done)
	t.eq(Profile.currency,wallet+160,"both jobs credited on one raid")
	t.eq(Profile.loadout.count_item("mat_hardware"),0,"actual supplies removed")
	t.eq(Profile.stash.count_of("med_bandage"),reward+1,"actual item delivery")
	t.eq(SkillProgression.total(Profile.character.skills,"survival"),skill+10,"real skill reward")
	t.check(Profile.career.completed.has_all(["studio_first","studio_second"]),"completion ledger")
	t.check("studio_next" in C.Orders.offers(Profile),"links unlock follow-up")
	t.check("studio_first" not in C.Orders.offers(Profile),"nonrepeatable stays closed")
	Profile.apply_raid_result(done)
	t.eq(Profile.currency,wallet+160,"duplicate admission cannot repay")
	t.check(Profile.load_save() and Profile.career.completed.has_all(["studio_first","studio_second"]),"saved completed state")
	for id in ["studio_first","studio_second","studio_next"]:
		C.Orders.WORK.erase(id)
	Profile.new_profile()

func test_stash_and_provenance_retry() -> void:
	Profile.new_profile()
	install("studio_retry",{"item":"med_bandage","count":1,"item_fir":true,"reward_item":"mat_hardware","reward_count":1,"repeatable":true})
	t.eq(C.perform(Profile,"accept","studio_retry"),"","repeatable accepted")
	var cash := Profile.currency
	Profile.begin_raid("everglades")
	Profile.apply_raid_result(result("everglades","extracted"))
	t.eq(Profile.currency,cash,"pre-owned hand-in cannot count as found")
	Profile.stash = InvGrid.new(1,1)
	t.check(Profile.stash.add_auto(ItemStack.create("med_bandage")),"full stash")
	Profile.begin_raid("everglades")
	var supply := ItemStack.create("med_bandage")
	supply.found_in_raid = true
	supply.raid_origin = "studio_fixture"
	t.check(Profile.loadout.add_auto(supply),"new supply")
	var carried := Profile.loadout.count_item("med_bandage")
	Profile.apply_raid_result(result("everglades","extracted"))
	t.eq(Profile.currency,cash,"full stash blocks grant")
	t.eq(Profile.loadout.count_item("med_bandage"),carried,"no partial hand-in")
	t.check("studio_retry" in C.Orders.active_ids(Profile.career),"retryable")
	Profile.stash.remove(Profile.stash.stacks()[0])
	Profile.begin_raid("everglades")
	var next_supply := ItemStack.create("med_bandage")
	next_supply.found_in_raid = true
	next_supply.raid_origin = "studio_fixture_2"
	t.check(Profile.loadout.add_auto(next_supply),"new provenance")
	Profile.apply_raid_result(result("everglades","extracted"))
	t.eq(Profile.currency,cash+100,"retry paid once")
	t.eq(Profile.loadout.count_item("med_bandage"),carried,"only eligible stack consumed")
	t.check("studio_retry" not in C.Orders.offers(Profile),"cooldown")
	for i in 3:
		Profile.begin_raid("everglades")
		Profile.apply_raid_result(result("everglades","extracted"))
	t.check("studio_retry" in C.Orders.offers(Profile),"repeatable becomes available")
	t.eq(C.perform(Profile,"accept","studio_retry"),"","second instance")
	t.eq(C.perform(Profile,"cancel","studio_retry"),"","release second instance")
	C.Orders.WORK.erase("studio_retry")
	Profile.new_profile()

func test_settlement_stress() -> void:
	var work := definition("Stress")
	work.kill = "drifter"
	work.kill_count = 4
	var facts := {"outcome":"extracted","zone":"everglades","kills":{"drifter":4}}
	var samples := PackedInt64Array()
	for index in 1000:
		var start := Time.get_ticks_usec()
		for active in 20:
			Catalog.blockers(work,facts)
		samples.append(Time.get_ticks_usec()-start)
	samples.sort()
	print("QUEST 20 predicates per return p50/p95/p99/max us ",[samples[500],samples[949],samples[989],samples[999]])
	t.check(Catalog.blockers(work,facts).is_empty(),"all controlled predicates correct")

func test_active_return_stress() -> void:
	Profile.new_profile()
	var original := C.Orders.WORK.duplicate()
	for i in 1000:
		install("studio_stress_%d" % i,{"site":"visitor","second":"marina","kill":"drifter","kill_count":4,"item":"mat_hardware","count":1,"proof":"med_bandage","quiet":true})
	for count in [20,100]:
		Profile.career.active_orders.clear()
		for i in count:
			var id := "studio_stress_%d" % i
			Profile.career.active_orders[id] = C.Orders.WORK[id].duplicate(true)
		var samples := PackedInt64Array()
		for index in 100:
			Profile.raid_counter += 1
			var event := {"outcome":"extracted","conditions":{"zone":"everglades"},"shots":1,"visited_desks":["visitor","marina"],"quest_kills":{"drifter":4}}
			var start := Time.get_ticks_usec()
			C.settle(Profile,event,true)
			samples.append(Time.get_ticks_usec()-start)
		samples.sort()
		print("QUEST actual settlements / 1000 definitions / ",count," active p50/p95/p99/max us ",[samples[50],samples[94],samples[98],samples[99]])
		t.eq(Profile.career.active_orders.size(),count,"failed requirements preserve all active contracts")
		t.eq(Profile.currency,1800,"no false rewards")
	C.Orders.WORK = original
	Profile.new_profile()

func test_authoritative_death_dedup() -> void:
	var raid := Raid.new()
	var player := Player.new()
	var other := Player.new()
	var victim := Node.new()
	raid.player = player
	var harm := DamageInfo.melee(10.0,Vector3.ZERO,Vector3.FORWARD,other)
	raid._credit_kill("drifter",harm,victim)
	t.check(player.get_meta("quest_kills",{}).is_empty(),"wrong player ignored")
	harm.source = player
	harm.kind = DamageInfo.Kind.ENVIRONMENT
	raid._credit_kill("drifter",harm,victim)
	t.check(player.get_meta("quest_kills",{}).is_empty(),"environmental death ignored")
	harm.kind = DamageInfo.Kind.MELEE
	raid._credit_kill("drifter",harm,victim)
	raid._credit_kill("drifter",harm,victim)
	t.eq(player.get_meta("quest_kills",{}).get("drifter",0),1,"duplicate callback credits once")
	victim.free()
	other.free()
	player.free()
	raid.free()
