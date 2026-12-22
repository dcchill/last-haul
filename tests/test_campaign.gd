extends RefCounted
const C := preload("res://scripts/campaign/career.gd")
const P := preload("res://scripts/campaign/projects.gd")
const Journal := preload("res://scripts/coop/journal.gd")
const Economy := preload("res://scripts/decay/economy.gd")
var t

func trip(zone: String, stops: Array = [], outcome := "extracted", facts := [], shots := 0) -> Dictionary:
	var n := Profile.begin_raid(zone)
	var r := {"conditions":Raid.roll_conditions(n,[],zone),"outcome":outcome,"visited_desks":stops,
		"operations":facts,"admission":n,"shots":shots,"found":[]}
	Profile.apply_raid_result(r)
	return r

func test_sources_and_pins() -> void:
	Profile.new_profile()
	t.eq(C.Orders.problems(),[],"eligible maps, records, items and fees")
	t.eq(C.Story.problems(),[],"distinct final journeys and registered evidence")
	var options := {}
	for group in P.GROUPS:
		options.merge(P.list_for(Profile,group))
	for key in options:
		var view := P.detail(Profile,key)
		t.check(view.title!="" and not view.lines.is_empty(),"project resolved "+key)
	t.check("case/human" not in options,"unread files private")
	var original := Profile.loadout.to_dict()
	for key in ["upgrade/field_case","build/wooden_crate","study/Motor","case/signal"]:
		t.eq(C.perform(Profile,"pin",key),"","pin "+key)
	t.check(C.perform(Profile,"pin","study/Adaptive")!="","bounded")
	t.eq(original,Profile.loadout.to_dict(),"tracker has no resources")
	var find := ItemStack.create("mat_hardware",2)
	t.check(Profile.stash.add_auto(find),"stash materials")
	t.check(ItemDraw.describe(find).contains("Field Case"),"inspect use")
	t.check(str(P.detail(Profile,"upgrade/field_case").lines).contains("2 of 3"),"counts projection")
	t.eq(C.perform(Profile,"unpin","upgrade/field_case"),"","release pin")
	t.eq(Profile.stash.count_of("mat_hardware"),2,"no consumption")
	t.check(Profile.load_save() and Profile.career.pins.size()==3,"pin restore")
	t.eq(C.perform(Profile,"pin","component/mat_hardware"),"","named component")
	t.check(P.detail(Profile,"component/mat_hardware").done and str(P.detail(Profile,"component/mat_hardware").lines).contains("Settlement stash"),"source and available loose stock")
	t.check(not P.detail(Profile,"study/Motor").done,"before lab")
	t.eq(Profile.mutate("lab","",""),"","fund lab")
	Profile.stash.add_auto(ItemStack.create("bio_adrenal"))
	t.eq(Profile.mutate("analyze","Motor",""),"","legitimate study")
	t.check(P.detail(Profile,"study/Motor").done and Profile.genome.points==7,"known note, normal points only")
	t.check(Profile.load_save() and Profile.career.milestones.has("Motor study"),"recorded analysis")
	t.check(Profile.mutate("analyze","Motor","")!="","no repeated analysis")

func test_order_and_interrupt() -> void:
	Profile.new_profile()
	var original := Profile.to_dict()
	original.erase("career")
	original.version = 11
	original.currency = 9117
	original.stats.extracts = 18
	original.raid_counter = 49
	t.check(Profile._write_image(original) and Profile.load_save(),"prior schema migration")
	t.check(FileAccess.file_exists(Profile.save_path+".v11.bak"),"version backup")
	t.check(Profile.career.journal.is_empty() and Profile.career.command=="" and Profile.currency==9117 and Profile.stats.extracts==18,"no invented posting or field history")
	t.check(C.perform(Profile,"enlist","Central")!="","not a starting command")
	t.eq(C.perform(Profile,"enlist","West"),"","post")
	t.check(C.perform(Profile,"enlist","East")!="","immutable")
	var available := C.Orders.offers(Profile)
	t.check(Profile.load_save() and available==C.Orders.offers(Profile),"no offer reroll")
	t.eq(C.perform(Profile,"accept","count"),"","initial offer")
	t.check(C.perform(Profile,"accept","count")!="","stale accept")
	t.eq(C.perform(Profile,"cancel","count"),"","release")
	t.eq(Profile.currency,9117,"no cancellation loop")
	t.eq(C.perform(Profile,"accept","count"),"","take again")
	Profile.begin_raid("everglades")
	t.check(C.perform(Profile,"cancel","count")!="","no mid-raid order manipulation")
	t.check(Profile.checkpoint_character() and Profile.load_save(),"recover departure")
	t.check(Profile.recovered_mia and Profile.career.journal[0].zone=="everglades","MIA with known zone")
	trip("everglades",["visitor"],"died")
	trip("everglades",["marina"])
	trip("badlands",["visitor"])
	t.eq(Profile.career.order,"count","correct map, visit and extraction all needed")
	t.eq(Profile.currency,9117,"no failed reward")
	var result := trip("everglades",["visitor","visitor"])
	t.eq(Profile.currency,9222,"settles once")
	t.eq(Profile.career.standing.JCC,0,"no immediate global knowledge")
	t.check(Profile.career.standing.Central>0,"regional receipt")
	t.check(Profile.load_save(),"reload completed job")
	var before := Profile.to_dict()
	Profile.apply_raid_result(result.duplicate(true))
	t.eq(Profile.to_dict(),before,"old result cannot mutate any balance")
	t.check(C.perform(Profile,"accept","count")!="","fresh work cooldown")
	trip("badlands")
	t.check(Profile.career.standing.JCC>0,"courier arrived")
	t.check(Profile.career.milestones.has("First dispatch"),"milestone")
	t.eq(Profile.career.jobs,1,"one credit")

func test_reports_and_shock() -> void:
	Profile.new_profile()
	var eco := Economy.new()
	Profile.decay = eco.start(73)
	var other := Economy.new()
	other.d = Profile.decay.duplicate(true)
	var storm := {"id":"gale","family":"EV-09","serial":4,"result":"elapsed","observed":false}
	var abort := {"id":"mayday","family":"EV-01","serial":5,"result":"interrupted","observed":true}
	var r := trip("everglades",[],"extracted",[storm,storm,abort])
	t.eq(Profile.career.regions.everglades.pressure,1,"one cause")
	t.eq(C.bulletin(Profile,"everglades"),"","hidden event")
	t.eq(Profile.decay.freight.keys(),["2"],"regional market only")
	Profile.apply_raid_result(r)
	t.eq(Profile.career.regions.everglades.revision,1,"no duplicate after replay")
	eco.tick()
	other.tick()
	t.check(eco.d.pressure["2material"]>other.d.pressure["2material"],"real market response")
	t.eq(eco.d.pressure["2medical"],other.d.pressure["2medical"],"essential supply untouched")
	t.eq(eco.d.pressure["1material"],other.d.pressure["1material"],"neighbor unchanged")
	for i in 30: eco.tick()
	t.check(eco.d.freight.is_empty(),"recovery")
	storm.observed = true
	trip("everglades",[],"extracted",[storm])
	t.check(C.bulletin(Profile,"everglades").contains("Weather"),"observed weather")
	t.eq(C.perform(Profile,"accept","clinic"),"","need-based aid order")
	for grid in Profile.loadout.carried_grids(): grid.take("med_bandage",10)
	trip("everglades",["visitor"])
	t.eq(Profile.career.order,"clinic","missing actual supply")
	Profile.loadout.add_auto(ItemStack.create("med_bandage",2))
	var money := Profile.currency
	trip("everglades",["visitor"],"extracted",[{"id":"distress","family":"EV-03","serial":1,"observed":true,"helper":true,"result":"assisted"}])
	t.check(Profile.load_save() and Profile.currency==money+170 and Profile.loadout.count_item("med_bandage")==1,"handover and payment together")
	t.eq(Profile.career.regions.everglades.pressure,0,"relief changed route")
	t.check(Profile.career.standing.East>0,"local help")
	Profile.new_profile()

func test_cases_and_final_operations() -> void:
	Profile.new_profile()
	t.check(C.perform(Profile,"file","signal",1)!="","withhold conclusion")
	for case_id in C.Story.CASES:
		var entry: Dictionary = C.Story.CASES[case_id]
		for key in entry.records:
			if key not in Profile.tablet.evidence: Profile.tablet.evidence.append(key)
		t.check(not C.Story.ready(Profile,case_id),"copies alone cannot settle "+case_id)
		for site in entry.sites:
			trip(C.Orders.SITES[site][0],[site])
		t.eq(C.perform(Profile,"file",case_id,0),"","resolve "+case_id)
		t.check(C.perform(Profile,"file",case_id,1)!="","ruling permanent")
	t.check(C.perform(Profile,"disclose","human")!="","no unfounded disclosure")
	t.check(C.perform(Profile,"start","free")!="","real dispatch history required")
	# Established veteran fixture. Each final then uses the normal two
	# separate admissions, supplies, settlement and disk checkpoints.
	Profile.career.jobs = 5
	for side in C.COMMANDS: Profile.career.standing[side] = 45
	Profile.career.standing.JCC = 0
	t.check("rounds" not in C.Orders.offers(Profile) and C.Story.blocker(Profile.career,"restore")!="","central register pending")
	Profile.career.standing.JCC = 10
	t.check("rounds" in C.Orders.offers(Profile) and "sealed" in C.Orders.offers(Profile) and "crossing" in C.Orders.offers(Profile),"personal requests")
	C.route(Profile,"everglades",3,"Delay")
	t.check(C.Story.blocker(Profile.career,"restore")!="","reconciliation needs working supply")
	C.route(Profile,"everglades",-3,"Reopened")
	for zone in C.Orders.ZONES: C.route(Profile,zone,-3,"Open")
	var start := Profile.to_dict().duplicate(true)
	for id in C.Story.FINALS:
		Profile.from_dict(start.duplicate(true))
		t.eq(C.perform(Profile,"start",id),"","choose "+id)
		t.check(C.perform(Profile,"sign",id)!="","no early ending")
		var first := C.Story.current(Profile.career)
		trip(C.Orders.SITES[first.site][0],[])
		t.eq(Profile.career.stage,0,"a missed leg is retryable")
		for i in 2:
			var job := C.Story.current(Profile.career)
			if job.has("item"):
				t.check(Profile.loadout.add_auto(ItemStack.create(job.item,int(job.get("count",1)))),"provisioned")
			if job.get("quiet",false):
				trip(C.Orders.SITES[job.site][0],[job.site],"extracted",[],1)
				t.eq(Profile.career.stage,i,"quiet conditions honored")
			trip(C.Orders.SITES[job.site][0],[job.site])
			t.check(Profile.load_save() and Profile.career.stage==i+1,"checkpoint "+id)
		t.eq(C.perform(Profile,"sign",id),"","signed "+id)
		t.check(C.perform(Profile,"sign",id)!="" and C.perform(Profile,"start","free")!="","one primary")
		t.check(Profile.load_save() and Profile.career.ending==id and not C.Orders.offers(Profile).is_empty(),"continued play "+id)
		t.eq(Profile.currency,start.currency,"prestige preserves wallet")
		for used in C.Story.FINALS[id].jobs:
			t.check(used not in C.Orders.offers(Profile),"rest a completed leg "+used)
		if id=="free":
			t.check("sealed" not in C.Orders.offers(Profile),"civilian standing work only")

func test_west_report_and_service() -> void:
	Profile.new_profile()
	var c := Profile.career
	var retail := Trading.price("ind_cell")
	var bandage := Trading.price("med_bandage")
	c.standing.West = 38
	c.standing.Central = 31
	c.standing.JCC = 9
	t.eq(Trading.price("ind_cell"),retail,"waiting for central courier")
	c.standing.JCC = 15
	t.check(Trading.price("ind_cell")<retail and Trading.price("med_bandage")<bandage,"trusted rates")
	var amount := Trading.price("ind_cell")
	var wallet := Profile.currency
	t.eq(Trading.buy("Materials","ind_cell"),"","purchase from the real desk")
	t.eq(Profile.currency,wallet-amount,"quoted amount charged")
	var no := Profile.begin_raid("badlands")
	var r := {"admission":no,"conditions":{"zone":"badlands"},"west_witness":2,"outcome":"mia"}
	Profile.apply_raid_result(r)
	t.check(Profile.load_save() and Profile.career.standing.West==14 and Profile.career.standing.JCC==15,"direct consequence persists through loss")
	t.eq(Trading.price("ind_cell"),retail,"West rate withdrawn")
	t.check(Trading.price("med_bandage")<bandage,"general report still in transit")
	trip("everglades")
	t.eq(Trading.price("med_bandage"),bandage,"later general register")
	t.eq(Profile.career.standing.JCC,3,"known harm reported once")
	Profile.apply_raid_result(r)
	t.eq(Profile.career.standing.West,14,"old accusation rejected")

func test_interrupted_solo_publish() -> void:
	Profile.new_profile()
	t.eq(C.perform(Profile,"accept","count"),"","prepare receipt")
	var serial := Profile.begin_raid("everglades")
	var departure := Profile.to_dict()
	var result := {"admission":serial,"outcome":"extracted","conditions":{"zone":"everglades"},"visited_desks":["visitor"]}
	Profile.apply_raid_result(result)
	var complete := FileAccess.get_file_as_string(Profile.save_path)
	# Recreate the disk boundary after a flushed return but before rename.
	t.check(Profile._write_image(departure),"departure restored for power interruption")
	var staged := FileAccess.open(Profile.save_path+".return",FileAccess.WRITE)
	staged.store_string(complete)
	staged.close()
	t.check(Profile.load_save() and not Profile.recovered_mia and Profile.stats.extracts==1 and Profile.currency==1905,"promote exact completed return")
	Profile.apply_raid_result(result)
	t.check(Profile.load_save() and Profile.currency==1905 and not FileAccess.file_exists(Profile.save_path+".return"),"publish once")
	Profile.new_profile()
	t.eq(Profile.begin_raid("everglades"),serial,"different survivor, same serial")
	staged = FileAccess.open(Profile.save_path+".return",FileAccess.WRITE)
	staged.store_string(complete)
	staged.close()
	t.check(Profile.load_save() and Profile.recovered_mia and Profile.currency==1800 and Profile.career.jobs==0,"stale image cannot cross survivors")

func test_earlier_journal() -> void:
	Profile.new_profile()
	var receipt := Journal.new(Profile.save_path)
	for version in [10,11]:
		var d := Profile.to_dict()
		d.version = version
		d.erase("career")
		d.currency = 8037+version
		var ticket := {"content":"lh-v10-20261216.7","port":38000,"token":"a".repeat(32)}
		t.check(receipt.write("prepared","previous"+str(version),d,ticket),"prepared previous profile")
		t.check(not Coop.resume_guest(),"reject cross-build wire")
		t.check(receipt.recover(Profile,true) and Profile.load_save(),"rollback previous journal")
		t.check(Profile.currency==8037+version and Profile.career.journal.is_empty(),"old funds intact")

func test_bounds_and_authority() -> void:
	Profile.new_profile()
	var fact := {"id":"migration","family":"EV-04","serial":1,"observed":true,"result":"elapsed"}
	var result := {"conditions":{"zone":"badlands"},"operations":[fact],"outcome":"extracted"}
	Profile.raid_counter = 1
	C.settle(Profile,result.merged({"distress_assists":1,"visited_desks":["bl_mercy","visitor"]}),false)
	t.check("qw_mercy_mail" in Profile.tablet.evidence and "qw_tour_card" not in Profile.tablet.evidence,"guest copies only the verified map")
	t.eq(Profile.career.standing.West,4,"assisting guest earns personal credit")
	t.eq(Profile.career.regions.badlands.pressure,0,"guest cannot commit host freight")
	var samples := PackedInt64Array()
	for i in range(2,1002):
		Profile.raid_counter = i
		var start := Time.get_ticks_usec()
		C.settle(Profile,result,true)
		samples.append(Time.get_ticks_usec()-start)
	var saved := JSON.stringify(Profile.career)
	samples.sort()
	print("CAMPAIGN 1000 settlements median/p95/max us ",[samples[500],samples[949],samples[999]]," career bytes ",saved.to_utf8_buffer().size())
	t.eq(Profile.career.journal.size(),32,"trip cap")
	t.eq(Profile.career.reports.size(),24,"reports cap")
	t.eq(Profile.career.regions.badlands.pressure,3,"freight cap")
	t.eq(Profile.career.regions.badlands.recent.size(),4,"recent cap")
	t.check(saved.length()<16000,"compact history")
	t.check(Profile.save() and Profile.load_save(),"long career reload")
	var journal := Journal.new(Profile.save_path)
	t.check(journal.prepare("personal",Profile),"owner prepared")
	t.check(journal.commit("personal",Profile,result),"owner commit")
	var after := Profile.to_dict()
	t.check(journal.commit("personal",Profile,result) and Profile.to_dict()==after,"duplicate commit")
	Profile.new_profile()

func test_private_correspondence() -> void:
	Profile.new_profile()
	var cash := Profile.currency
	for key in C.Story.LETTERS:
		var pair: Array = C.Story.LETTERS[key].records
		Profile.tablet.evidence.append(pair[1])
		t.check(key not in C.Story.letters(Profile) and C.perform(Profile,"send",key)!="","no early clue "+key)
		Profile.tablet.evidence.append(pair[0])
		t.check(key in C.Story.letters(Profile),"reverse order "+key)
		t.eq(C.perform(Profile,"send",key),"","post "+key)
		t.check(Profile.load_save() and Profile.career.letters[key]=="posted","letter in transit")
	trip("everglades",[],"died")
	for key in C.Story.LETTERS:
		t.check(Profile.career.letters[key]=="answered" and C.perform(Profile,"send",key)!="","one reply "+key)
	t.check(Profile.currency==cash and Profile.career.standing.JCC==0,"personal correspondence")

func test_special_orders() -> void:
	Profile.new_profile()
	t.check("carbon" not in C.Orders.offers(Profile),"more work after a first return")
	Profile.career.jobs = 1
	t.check("dry_run" not in C.Orders.offers(Profile),"first bring a vehicle home")
	t.eq(C.perform(Profile,"accept","carbon"),"","verify duty copy")
	var paper := ItemStack.create("bl_west_orders")
	t.check(Profile.loadout.add_auto(paper),"carry duty copy")
	paper.found_in_raid = true # stale flag from a prior expedition
	trip("badlands",["bl_ellis"])
	t.eq(Profile.career.order,"carbon","old proof rejected")
	var proof_no := Profile.begin_raid("badlands")
	paper.found_in_raid = true
	Profile.apply_raid_result({"outcome":"extracted","admission":proof_no,"conditions":{"zone":"badlands"},"visited_desks":["bl_ellis"]})
	t.check(Profile.career.order=="" and Profile.loadout.count_item(paper.id)==1,"fresh original retained")
	t.check(Profile.flags.get("ellis_recoveries",{}).has(paper.id),"Ellis received the same proof")
	t.eq(C.perform(Profile,"accept","night_shift"),"","check both stations")
	trip("whiteout",["housing"])
	t.eq(Profile.career.order,"night_shift","incomplete")
	trip("whiteout",["plant","housing"])
	t.eq(Profile.career.order,"","both checked")
	var model: String = VehicleDB.ids()[0]
	var state := VehicleState.new(VehicleDB.get_def(model))
	var data := {"state":state.to_dict(),"cargo":InvGrid.new().to_dict()}
	var uid := VehicleGarage.store(Profile,model,data)
	t.eq(C.perform(Profile,"accept","dry_run"),"","road connection")
	trip("everglades",["marina"])
	t.eq(Profile.career.order,"dry_run","foot return insufficient")
	Profile.selected_vehicle = uid
	var no := Profile.begin_raid("everglades")
	Profile.apply_raid_result({"outcome":"extracted","admission":no,"conditions":{"zone":"everglades"},
		"visited_desks":["marina"],"vehicle":{"uid":uid,"type":model,"data":data}})
	t.check(Profile.career.order=="" and Profile.vehicles.size()==1 and Profile.vehicles.front().uid==uid,"real garage settlement")
	Profile.new_profile()

func _wealth(d: Dictionary) -> int:
	var cash := int(d.sink)-int(d.mint)
	for actor in d.people.values(): cash += actor.cash
	for lot in d.book.values(): cash += lot.cap
	return cash

func test_freight_cycles() -> void:
	Profile.new_profile()
	Profile.decay = DeCay.eco.start(421)
	var d := Profile.decay
	var initial := _wealth(d)
	var begin := Time.get_ticks_msec()
	var largest := 0
	var min_price := INF
	var max_price := 0.0
	for hour in 720:
		if hour%6==0:
			var zone: String = ["everglades","badlands","whiteout","woodlands"][hour/6%4]
			var op := {"serial":1,"id":"gale","family":"EV-09","result":"elapsed","observed":true}
			if hour%48>=24: op = {"serial":1,"id":"receiver_fault","family":"EV-10","result":"restored","observed":true}
			Profile.raid_counter += 1
			C.settle(Profile,{"outcome":"extracted","conditions":{"zone":zone},"operations":[op]},true)
		DeCay.step()
		largest = maxi(largest,d.book.size())
		for price in d.pressure.values():
			min_price = minf(min_price,price)
			max_price = maxf(max_price,price)
		if hour%60==59:
			t.eq(_wealth(d),initial,"ledger balanced at hour "+str(hour+1))
	t.check(d.people.values().all(func(a): return a.cash>=0) and d.sales>100,"viable trade")
	t.check(d.history.size()==120 and d.freight.size()<=3 and Profile.career.regions.size()==4,"bounded state")
	print("FREIGHT 720 h, 120 returns ",Time.get_ticks_msec()-begin," ms sales ",d.sales," lots peak ",largest," pressure range ",[min_price,max_price]," save bytes ",JSON.stringify(Profile.to_dict()).to_utf8_buffer().size())
	t.check(Profile.save() and Profile.load_save() and _wealth(Profile.decay)==initial,"balanced after reload")
	Profile.new_profile()
