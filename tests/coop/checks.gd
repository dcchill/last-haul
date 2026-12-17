extends Node
const Manifest := preload("res://scripts/coop/manifest.gd")
const Journal := preload("res://scripts/coop/journal.gd")
const Rescue := preload("res://scripts/coop/rescue.gd")
var checks := 0
var failed := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ",label)

func _ready() -> void:
	check(ClassDB.class_exists("ScavSim") and ClassDB.class_has_method("ScavSim","tick_squad") and ClassDB.class_has_method("ScavSim","provoke_redline"),"squad extension loaded")
	var root := "user://coop-checks-"+Coop.random_id()
	Profile.save_path = root+".json"
	var fixture := "res://tests/coop/solo_v10.json"
	var original := FileAccess.get_sha256(fixture)
	check(DirAccess.copy_absolute(ProjectSettings.globalize_path(fixture),ProjectSettings.globalize_path(Profile.save_path))==OK,"copy fixture")
	check(Profile.load_save() and Profile.recovered_mia and Profile.stats.deaths==1,"legacy MIA")
	var contender := preload("res://scripts/coop/profile_lock.gd").new()
	check(not contender.acquire(Profile.save_path),"second writer denied")
	Profile._writer.release()
	check(contender.acquire(Profile.save_path) and not Profile.save(),"lock excludes stale process")
	contender.release()
	check(Profile.claim_save(),"profile can be reopened")
	check(FileAccess.get_sha256(fixture)==original,"fixture intact")
	Profile.new_profile()
	var packed := Manifest.pack(Profile)
	var prep := Manifest.prepare(Profile)
	var balance := preload("res://scripts/coop/balance.gd")
	for zone in Raid.ZONE_IDS:
		var first: float = balance.population(zone,1)
		var two: float = balance.population(zone,2)
		var five: float = balance.population(zone,5)
		var six: float = balance.population(zone,6)
		check(first==1 and two>first and six>five and six-five<two-first and six<=1.18 and six==balance.population(zone,9),"population bounds "+zone)
	check(balance.pacing([{"at":0,"kind":"noise"}],65,false)==1.0 and balance.pacing([],0,true)>1,"incident decay and overload")
	var intel := preload("res://scripts/coop/intel.gd").new()
	check(not intel.read("2","wo_cost","wo_departures"),"future dispatch inaccessible")
	check(not intel.forward("1","2","wo_departures"),"unread records private")
	check(intel.read("1","wo_departures","wo_departures") and not intel.read("1","wo_departures","wo_departures"),"research once")
	check(intel.forward("1","2","wo_departures") and not intel.forward("1","2","wo_departures"),"document delivery deduplicated")
	check(intel.result("2",true).discoveries.is_empty() and intel.result("1",false).discoveries.is_empty(),"copy and failed extraction grant no credit")
	check(intel.result("1",true).discoveries==["wo_departures"],"one personal discovery")
	check(Manifest.deployment(prep) and not prep.build.has("biography") and not prep.build.has("ledger"),"only character gameplay attributes")
	var standin = Profile.get_script().new()
	standin.new_profile()
	Manifest.initialize(standin,prep)
	check(standin.helix_loadout==Profile.helix_loadout and standin.character.skills==Profile.character.skills,"deployed skill and slot parity")
	standin.free()
	prep.helix[0].cap = -1
	check(not Manifest.deployment(prep),"bad HELIX cap")
	check(Manifest.valid(packed) and not packed.has("stash"),"manifest privacy")
	var malformed := packed.duplicate(true)
	malformed.loadout.pockets.w = 1e15
	check(not Manifest.valid(malformed),"oversize grid")
	malformed = packed.duplicate(true)
	malformed.loadout.primary.count = -1
	check(not Manifest.valid(malformed),"negative count")
	malformed = packed.duplicate(true)
	malformed.loadout.primary.ammo = "med_kit"
	check(not Manifest.valid(malformed),"wrong ammo")
	malformed = packed.duplicate(true)
	malformed.loadout.hands = malformed.loadout.primary
	check(not Manifest.valid(malformed),"wrong equipment slot")
	malformed = packed.duplicate(true)
	var entry := {"item":ItemStack.create("med_bandage").to_dict(),"x":0,"y":0,"r":false}
	malformed.loadout.pockets.entries = [entry,entry]
	check(not Manifest.valid(malformed),"overlap")
	malformed.loadout.pockets.entries = [entry]
	entry.x = 0.5
	check(not Manifest.valid(malformed),"fractional placement")
	check(not Manifest.item({"id":"med_kit","count":1,"uses":400},0),"inflated medical")
	malformed = packed.duplicate(true)
	malformed.loadout.primary.rounds = int(ItemDB.weapon("smg_hornet").mag)+1
	check(Manifest.valid(malformed),"legitimate loaded capacity")
	check(not Manifest.number(NAN,-1,1),"nonfinite input")
	var pcm := PackedVector2Array()
	for i in 320:
		pcm.append(Vector2.ONE*sin(i*0.1)*0.5)
	var bytes: PackedByteArray = Coop.voice.encode(pcm)
	var decoded: PackedVector2Array = Coop.voice.decode(bytes,1.0,false,0.0)
	check(bytes.size()==320 and decoded.size()==320 and absf(decoded[15].x-pcm[15].x)<0.02,"voice companding")
	check(not Coop.voice.capturing and Coop.voice.decode(PackedByteArray(),1.0,true,0.0).is_empty(),"voice idle and invalid frame")
	var logbook := Journal.new(Profile.save_path)
	check(logbook.prepare("raid1",Profile),"prepare")
	check(not Journal.new(Profile.save_path).recover(Profile),"concurrent load denied")
	Profile.currency = 12
	Profile.checkpoint_character()
	check(Journal.new(Profile.save_path).recover(Profile,true) and Profile.currency == 1800 and not Profile.raid_in_progress,"host crash rollback")
	logbook = Journal.new(Profile.save_path)
	check(logbook.prepare("raid2",Profile),"prepare again")
	var result := {"outcome":"extracted","kills":{},"duration":1.0}
	check(not logbook.commit("wrong",Profile,result),"wrong receipt")
	check(logbook.commit("raid2",Profile,result),"commit")
	check(logbook.commit("raid2",Profile,result) and Profile.stats.extracts == 1,"duplicate receipt")
	check(Profile.load_save() and Profile.stats.extracts == 1,"reload after acknowledgement")
	check(logbook.prepare("raid3",Profile),"new raid")
	Profile.apply_raid_result(result)
	check(logbook.write("committed","raid3",Profile.to_dict()),"commit before crash")
	check(Journal.new(Profile.save_path).recover(Profile,true) and Profile.load_save() and Profile.stats.extracts==2,"commit replay")
	_transfer_checks()
	var p := Player.new()
	# Seat assertions below explicitly track the on-foot eye camera.
	p.start_in_first_person = true
	p.setup(Profile.loadout)
	add_child(p)
	var helper := Player.new()
	helper.remote = true
	var other = Profile.get_script().new()
	other.new_profile()
	helper.survivor = other
	helper.setup(other.loadout,other.character)
	add_child(helper)
	_seat_checks(p,helper)
	p.global_position = Vector3.ZERO
	helper.global_position = Vector3.RIGHT
	_storage_checks(p,helper)
	var kit := ItemStack.create("med_kit")
	check(helper.loadout.add_auto(kit),"equip medical")
	check(not Rescue.incapacitate(p,"fall"),"solo without serum")
	check(p.loadout.add_auto(ItemStack.create("treat_serum")),"equip serum")
	p.condition.kill("fall")
	check(p.down and is_equal_approx(p.bleed_left,120.0),"base bleedout")
	check(Rescue.aid(p,p,3.0),"self aid")
	check(not Rescue.aid(helper,p,10.0) and kit.uses == 3,"aid race")
	Rescue.interrupt(p,4.0)
	Profile.injuries.leg_l = .5
	check(Rescue.aid(helper,p,10.0) and not p.down and Profile.health==12.0 and kit.uses==2 and Profile.injuries.leg_l==.5,"revive retains injury")
	check(helper.condition.start_use(kit,p)!="","teammate care needs consent")
	p.condition.accepts_aid = true
	check(helper.condition.start_use(kit,p)=="","treat with helper's medical charge")
	p.condition.accepts_aid = false
	helper.condition._update_item_use(20.0)
	check(not p.condition.caregiver and kit.uses==2 and p.condition._heal_pool==0,"withdraw consent")
	p.condition.accepts_aid = true
	check(helper.condition.start_use(kit,p)=="","fresh care")
	helper.global_position += Vector3.RIGHT*0.4
	helper.condition._update_item_use(20.0)
	check(not helper.condition.treating and kit.uses==2,"moving cancels care")
	helper.global_position = Vector3.RIGHT
	p.condition.bleeding = true
	check(helper.condition.start_use(kit,p)=="","care after interruption")
	helper.condition._update_item_use(20.0)
	helper.condition._update_item_use(20.0)
	check(not p.condition.bleeding and p.condition._heal_pool>0 and helper.condition._heal_pool==0 and kit.uses==1 and not p.condition.caregiver,"patient effect and single helper cost")
	p.condition.accepts_aid = false
	p.condition.kill("again")
	check(p.bleed_left < 120.0,"repeat down")
	check(Rescue.aid(p,p,20.0) and p.loadout.count_item("treat_serum")==0 and not p.down,"self revive committed")
	p.condition.kill("no serum")
	check(p.dead,"normal solo death")
	Coop.local(true,39384)
	Coop._admit(24,"2","loopback","test")
	Coop._receive(24,{"op":"map","zone":"whiteout","gen":Coop._generation,"seq":1,"raid":""})
	check(Coop.zone=="everglades","only leader chooses")
	Coop.request("leader",{"target":"2"})
	check(Coop.leader=="2" and Coop.authority(),"leadership independent")
	Coop.request("launch")
	check(Coop.phase=="bunker","unready blocked")
	Coop.stop()
	var voluntary := Journal.new(Profile.save_path)
	var old_deaths := int(Profile.stats.deaths)
	check(voluntary.prepare("abandon",Profile) and voluntary.abandon("abandon",Profile),"abandon intent durable")
	check(Profile.raid_in_progress and not Profile.loadout.is_empty(),"no premature mutation")
	check(Journal.new(Profile.save_path).recover(Profile,true) and Profile.load_save() and Profile.stats.deaths==old_deaths+1 and Profile.loadout.is_empty(),"lost abandon packet applies MIA")
	check(Profile.load_save() and Profile.stats.deaths==old_deaths+1,"no repeated loss")
	var cache := preload("res://scripts/coop/outbox.gd").new()
	var packet := {"op":"outcome","raid":"closed","proofs":[],"settlement":"closed/2","result":{"outcome":"died"}}
	check(cache.open(Profile.save_path) and cache.remember("a","secret",packet) and cache.confirm("closed","1"),"cache offline outcome")
	cache = preload("res://scripts/coop/outbox.gd").new()
	check(cache.open(Profile.save_path) and cache.get_receipt("closed","a","secret").proofs==["1"],"recover offline outcome")
	check(cache.get_receipt("closed","b","secret").is_empty() and cache.get_receipt("closed","a","fake").is_empty(),"receipt requires account and token")
	print("COOP_CHECKS ",checks," failures ",failed)
	get_tree().quit(1 if failed else 0)

func _storage_checks(local: Player, remote: Player) -> void:
	var storage := preload("res://scripts/coop/storage.gd").new()
	var locker := LootContainer.new()
	add_child(locker)
	locker.grid = InvGrid.new(4,4)
	var loot := ItemStack.create("med_bandage",2)
	locker.grid.add_auto(loot)
	storage.begin("2",remote,locker,locker.grid,"locker")
	check(storage.sessions.is_empty(),"no unopened grid")
	locker.mark_searched()
	storage.begin("1",local,locker,locker.grid,"locker")
	storage.begin("2",remote,locker,locker.grid,"locker")
	var order := {"session":1,"rev":1,"command":"take","handle":loot.uid}
	var before := local.loadout.count_item("med_bandage")
	check(storage.transfer("1",local,order) and local.loadout.count_item("med_bandage")==before+2,"first claimant")
	check(not storage.transfer("1",local,order),"stale grid transaction")
	order.session = 2
	check(not storage.transfer("2",remote,order) and locker.grid.is_empty(),"competing claimant rejected")
	var s := local.loadout.find_stack(func(item): return item.id=="med_bandage")
	var store := {"session":1,"rev":2,"command":"store","handle":s.uid}
	locker.position = Vector3.RIGHT*25
	check(not storage.transfer("1",local,store) and locker.grid.is_empty(),"distant deposit blocked")
	locker.position = Vector3.ZERO
	check(storage.transfer("1",local,store) and locker.grid.count_of("med_bandage")+local.loadout.count_item("med_bandage")==before+2,"deposit conserves stack")
	var ammo := ItemStack.create("ammo_45", 4)
	locker.grid.place(ammo, Vector2i(1, 0), false)
	locker.grid.place(ItemStack.create("ammo_45", 7), Vector2i(2, 0), false)
	storage.publish("1")
	var take := {"session":1, "rev":storage.sessions["1"].rev, "command":"take", "handle":ammo.uid, "matching":true}
	var rounds := local.loadout.count_item("ammo_45")
	check(storage.transfer("1", local, take) and locker.grid.count_of("ammo_45") == 0 and local.loadout.count_item("ammo_45") == rounds + 11, "host resolves matching stacks from the clicked handle")
	check(not storage.transfer("1", local, take) and locker.grid.count_of("med_bandage") > 0, "bulk move rejects replay and leaves other loot alone")
	locker.free()

func _seat_checks(local: Player, remote: Player) -> void:
	var fleet := preload("res://scripts/coop/fleet.gd").new()
	var v := Vehicle.create("suv_utility")
	add_child(v)
	remote.board(v)
	local.board(v)
	check(remote.vehicle==v and not local.seated() and v.occupants.size()==1,"one ground seat reservation")
	check(local.camera.current and remote.vehicle_view==null,"remote driver no local camera")
	var passenger: String = v.seat_ids()[1]
	local.board(v,passenger)
	check(v.occupants.size()==2 and v.occupant==remote and v.input!=null,"driver retained on passenger entry")
	fleet.drive(remote,[0.7,-0.3,false])
	fleet.drive(local,[1.0,1.0,true])
	check(is_equal_approx(v.input.throttle,0.7) and is_equal_approx(v.input.steer,-0.3),"passenger cannot drive")
	fleet.drive(remote,[2.0,0,true])
	check(v.input.throttle==0.0 and v.input.handbrake,"invalid throttle ignored")
	v.linear_velocity = Vector3.RIGHT*9.0
	check(not remote.change_seat() and not local.leave_vehicle(),"moving ground seat interlocks")
	v.linear_velocity = Vector3.ZERO
	Coop.mine = "1"
	Coop.roster = {"1":{"state":"alive"},"2":{"state":"alive"}}
	v.set_meta("garage_uid","owner-van")
	var group := fleet.departing(v,{"1":local,"2":remote})
	check(group.owner=="1" and group.members.size()==2 and group.record.uid=="owner-van","ground grant belongs to passenger owner")
	check(fleet.departing(v,{"1":local,"2":remote}).is_empty(),"one vehicle grant")
	v.remove_meta("departed")
	local.leave_vehicle(true)
	check(v.occupant==remote and v.input!=null and local.camera.current,"passenger exit retains controls")
	remote.leave_vehicle(true)
	check(v.occupants.is_empty() and v.input==null and local.camera.current,"remote exit releases driver")
	var evac := preload("res://scripts/coop/evacuation.gd").new()
	var door: VehicleInteractPoint = v._points.filter(func(node): return node is VehicleInteractPoint and node.kind=="door" and node.seat_id==passenger)[0]
	local.global_position = door.global_position
	remote.global_position = door.global_position+Vector3.RIGHT
	remote.down = true
	remote.evacuated = 2
	local.evacuating = 2
	evac.claims[local] = {"patient":remote}
	v.access.locked = true
	check(not evac.handoff(local,door) and evac.claims.has(local),"locked casualty entry refused")
	v.access.locked = false
	v.set_open(door.id,true)
	check(evac.handoff(local,door) and remote.vehicle==v and remote.down and not local.evacuating and not remote.evacuated,"passenger casualty handoff")
	v.set_open(door.id,false)
	check(not evac.handoff(local,door) and remote.vehicle==v,"closed passenger door blocks unload")
	remote.leave_vehicle(true)
	remote.down = false
	v.free()
	var a := Aircraft.create("kestrel")
	add_child(a)
	check(remote.board_aircraft(a) and not local.board_aircraft(a) and local.camera.current,"aircraft pilot reservation")
	fleet.drive(remote,[0.5,0.5,0.75,0,0,0,0,0,true,true,false])
	check(is_equal_approx(a.pilot_input.climb,0.75) and remote.aircraft_view==null,"pilot input and camera")
	fleet.drive(remote,[])
	check(not a.pilot_input.active(),"lost pilot input neutral")
	local.board_aircraft(a,"passenger")
	var flight := fleet.departing(a,{"1":local,"2":remote})
	check(flight.owner=="2" and flight.members.size()==2 and flight.record.type=="kestrel","found aircraft goes to pilot once")
	local.leave_aircraft(true)
	Coop.roster.clear()
	Coop.mine = ""
	remote.leave_aircraft(true)
	check(a.occupants.is_empty() and local.camera.current,"no leftover aircraft reservation")
	a.free()

func _transfer_checks() -> void:
	var source := Loadout.new()
	var bag := ItemStack.create("bag_sling")
	var supplies := ItemStack.create("med_bandage",2)
	source.equip("backpack",bag)
	bag.contents.add_auto(supplies)
	Coop.Escrow.deploy(source,"2")
	var split := supplies.split(1)
	check(split.raid_origin=="2" and split.merge_from(ItemStack.create("med_bandage"))==0,"split has one origin")
	var independent := ItemStack.create("med_bandage")
	bag.contents.add_auto(independent)
	var receiver := Loadout.new()
	receiver.equip("backpack",source.unequip("backpack"))
	var primary := ItemStack.create("smg_hornet")
	primary.rounds = 3
	primary.round_origins = ["2","","2"]
	primary.ammo_type = "ammo_45"
	receiver.equip("primary",primary)
	var parcels := Coop.Escrow.partition(receiver,"1",{})
	check(parcels.size()==3 and primary.rounds==1 and not receiver.get_slot("backpack"),"mixed pack and partial loaded claim")
	var logbook := Journal.new(Profile.save_path)
	var prev := Profile.owned_count("med_bandage")
	var ammo := Profile.owned_count("ammo_45")
	check(logbook.prepare("trade",Profile) and Coop.Escrow.reserve(Profile,"trade","1",parcels),"prepare parcels")
	check(logbook.commit("trade",Profile,{"outcome":"extracted","kills":{}}) and Profile.load_save(),"committed pending reserve")
	check(Profile.owned_count("med_bandage")==prev and Profile.owned_count("ammo_45")==ammo,"blocked pending inventory")
	var report := Coop.Escrow.deliver(Profile,"trade",{},false)
	check(report.delivered==1 and report.pending==2 and Profile.owned_count("med_bandage")==prev+1,"independent nested item released")
	check(Coop.Escrow.deliver(Profile,"other",{"2":true},false).delivered==0,"stale proof ignored")
	report = Coop.Escrow.deliver(Profile,"trade",{"2":true},true)
	check(report.pending==0 and report.delivered==2 and Profile.load_save() and Profile.owned_count("ammo_45")==ammo+2,"confirmed claims delivered")
	check(Coop.Escrow.deliver(Profile,"trade",{"2":true},true).delivered==0 and Profile.owned_count("ammo_45")==ammo+2,"no repeated grant")
	check(Coop.Escrow.reserve(Profile,"rollback","1",[{"source":"3","item":split.to_dict()}]),"reserve rollback")
	report = Coop.Escrow.deliver(Profile,"rollback",{},true)
	check(report.cancelled==1 and Profile.load_save() and not Profile.flags.has(Coop.Escrow.KEY),"rollback cancels contested grant")
