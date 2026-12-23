extends RefCounted

const Desk := preload("res://scripts/vehicle/dispatch.gd")
const Log := preload("res://scripts/inventory/service_record.gd")
const Manifest := preload("res://scripts/coop/manifest.gd")
var t

class FlightScene extends Node3D:
	var conditions := {"zone":"woodlands"}

func test_service_weapon_route() -> void:
	Profile.new_profile()
	var old := Profile.to_dict()
	old.version = 11
	old.loadout.primary = ItemStack.create("rifle_m16_service").to_dict()
	Profile.from_dict(old)
	var gun := Profile.loadout.get_slot("primary")
	t.check(gun.service.is_empty() and gun.market_id == "", "no invented legacy origin")
	t.check(ItemDraw.describe(gun).contains("No service record"), "visible unknown history")
	var old_value := gun.total_value()
	Profile.begin_raid()
	var outcome := {"outcome":"extracted", "conditions":{"zone":"everglades"}}
	Profile.apply_raid_result(outcome)
	Profile.apply_raid_result(outcome)
	t.eq(gun.service.extracts, 1, "replayed resolution ignored")
	t.check(not gun.service.has("source") and gun.service.last == "everglades", "location of return differs from origin")
	t.eq(old_value, gun.total_value(), "provenance adds no value")
	var serial := gun.market_id
	var barrel: ItemStack = gun.parts.barrel
	t.check(not serial.is_empty() and not barrel.market_id.is_empty() and serial != barrel.market_id, "separate receiver and barrel")
	var grid := InvGrid.new(10,10)
	t.eq(WeaponParts.remove(gun, "stock", [grid]), "", "remove a real stock")
	if grid.is_empty():
		return
	t.eq(WeaponParts.fit(gun, grid.stacks()[0], [grid]), "", "refit same part")
	t.eq(gun.service.get("changes",0), 2, "two changes")
	t.eq(gun.market_id, serial, "receiver retained")
	t.eq(barrel.service.extracts, 1, "component history independent")
	gun.fouling = 0.94
	var cleaner := ItemStack.create("maint_clean")
	PlayerCondition.service(gun, cleaner, Profile.character)
	PlayerCondition.service(gun, cleaner, Profile.character)
	t.eq(gun.service.services, 1, "no-op maintenance ignored")
	var expected := gun.service.duplicate(true)
	t.check(Profile.save() and Profile.load_save(), "disk save and restore")
	gun = Profile.loadout.get_slot("primary")
	t.eq(gun.market_id, serial, "stable ID")
	t.eq(gun.service, expected, "condition log round trip")
	t.check(Manifest.item(gun.to_dict(),0), "host accepts service metadata")
	var forged := gun.to_dict()
	forged.service.work = ["untrusted"]
	t.check(not Manifest.item(forged,0), "reject arbitrary text in history")
	t.check(ItemStack.from_dict(forged).service.is_empty(), "damaged log does not drop equipment")
	t.check(Profile.loadout.remove_stack(gun) and Profile.stash.add_auto(gun), "move to stash")
	Profile.decay = DeCay.eco.start(42)
	Profile.decay.book.clear()
	var post := {"item":gun, "amount":100, "kind":"sale", "hours":24, "r":0, "want":""}
	t.eq(DeCay.change("post",post),"","escrow listing")
	t.check(not Profile.stash.contains(gun), "no copy at home")
	var offer: Dictionary = Profile.decay.book.values()[0]
	t.eq(offer.s.service, expected, "history held in escrow")
	t.eq(DeCay.change("cancel",{"key":offer.key}),"","return shipment")
	var parcel := {"key":Profile.decay.shipments.keys()[0]}
	t.eq(DeCay.change("claim",parcel),"","claim once")
	t.check(not DeCay.change("claim",parcel).is_empty(), "no second claim")
	var matches := Profile.stash.stacks().filter(func(s): return s.market_id == serial)
	t.eq(matches.size(), 1, "one receiver")
	t.eq(matches[0].service, expected, "return keeps provenance")
	# Let a simulated seller acquire this particular rifle, then re-list it.
	# Settlement transfers the saved object into its bag. No copied stock.
	post.item = matches[0]
	t.eq(DeCay.change("post",post),"","relist returned gun")
	var owner := "1"
	var person: Dictionary = Profile.decay.people[owner]
	person.job = "Scav"
	person.rep = 100
	person.cash += 100
	DeCay.settle(Profile.decay.book.values()[0],owner)
	t.eq(person.bag.back().market_id, serial, "receiver in buyer's inventory")
	Profile.decay.events[0] = "Clear"
	var lot := DeCay.eco.offer(owner, person.bag.pop_back(), 0, 200, "sale", 24)
	t.eq(DeCay.change("buy",{"key":lot.key,"quote":200,"fast":false,"insured":false}), "", "buy back a transferred gun")
	for i in 5:
		if Profile.decay.shipments.values().front().ready:
			break
		DeCay.advance_shipments(int(Profile.decay.shipments.values().front().due_at) + 1)
	parcel.key = Profile.decay.shipments.keys()[0]
	t.eq(DeCay.change("claim",parcel), "", "claim completed purchase")
	matches = Profile.stash.stacks().filter(func(s): return s.market_id == serial)
	t.eq(matches.size(), 1, "still one instance after transfer")
	t.eq(matches[0].service.extracts, 1, "purchase grants no new return")
	t.eq(matches[0].service.changes, 2, "modifications still recorded")
	Profile.new_profile()

func test_service_recovery_and_loss() -> void:
	Profile.new_profile()
	Profile.begin_raid()
	var weapon := ItemStack.create("pistol_p9")
	weapon.found_in_raid = true
	var armor := ItemStack.create("armor_soft")
	armor.found_in_raid = true
	var archive := ItemStack.create("val_shard")
	archive.found_in_raid = true
	t.check(Profile.loadout.add_auto(archive), "carry a MedTac archive")
	t.check(Profile.loadout.add_auto(weapon) and Profile.loadout.equip("armor", armor), "loot in real carry slots")
	Profile.apply_raid_result({"outcome":"extracted", "conditions":{"zone":"whiteout"}})
	for item in [weapon,armor,archive]:
		t.eq(item.service.source, "whiteout", "first verified recovery")
		t.check(ItemDraw.describe(item).contains("Recovered"), "visible origin")
	t.check(not ItemStack.create("ammo_45",4).to_dict().has("service"), "no commodity overhead")
	var log := {}
	for i in 50000:
		Log.record(log, "services", "repair")
	t.eq(log.work.size(), Log.LIMIT, "bounded work log")
	t.eq(log.services, 50000, "aggregate survives")
	t.check(JSON.stringify(log).length() < 128, "bounded save size")
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome":"died", "conditions":{"zone":"everglades"}})
	t.check(Profile.load_save() and Profile.loadout.is_empty(), "death permanent after reload")
	t.check(not JSON.stringify(Profile.stash.to_dict()).contains(weapon.market_id), "record never restores a lost weapon")
	Profile.new_profile()

func test_service_motor_pool() -> void:
	Profile.new_profile()
	var car := Vehicle.create(VehicleSpawner.VEHICLE_ID)
	car.state.remove("battery")
	car.state.damage("engine", 0.68)
	car.state.odometer_km = 14.5
	car.state.fuel_l = 4.0
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome":"extracted", "conditions":{"zone":"badlands"},
		"vehicle":{"uid":"", "type":car.type_id, "data":car.to_dict()}})
	car.free()
	var rec: Dictionary = Profile.vehicles.front()
	var uid: String = rec.uid
	t.eq(rec.data.state.service.source,"badlands","recovery origin")
	t.eq(rec.data.state.service.damage,1,"report condition change")
	t.check(Desk.submit(Profile,Desk.quote(Profile,rec,false),"repair") != "","no service before desk")
	Profile.bunker.instances.desk = {"id":"desk","def":"garage_bay","phase":"completed","container":""}
	var battery := ItemStack.create("veh_battery")
	battery.battery = 0.73
	t.check(Profile.loadout.add_auto(battery), "spare in pack")
	var offer := Desk.quote(Profile,rec,false)
	Profile.coop_pending = true
	t.check(Desk.submit(Profile,offer,"part","battery") != "", "no changes while the co-op journal is open")
	Profile.coop_pending = false
	var path := Profile.save_path
	Profile.save_path = "user://missing-parent-%d/service.json" % OS.get_process_id()
	t.check(Desk.submit(Profile,offer,"part","battery").contains("Save failed"),"failed commit reported")
	Profile.save_path = path
	t.check(Profile.loadout.all_stacks_flat().has(battery) and rec.data.state.parts.battery.item == "", "same object back in pack")
	t.eq(Desk.submit(Profile,offer,"part","battery"),"","fit compatible carried part")
	t.eq(rec.data.state.parts.battery.charge, 0.73, "kept spare charge")
	t.eq(Profile.loadout.count_item("veh_battery"), 0, "one spare consumed")
	t.check(Desk.submit(Profile,offer,"part","battery") != "", "stale job blocked")
	var cost := VehicleGarage.overhaul_cost(rec)
	var cash := Profile.currency
	t.eq(Desk.submit(Profile,Desk.quote(Profile,rec,false),"repair"),"","paid garage repair")
	t.eq(Profile.currency,cash-cost,"exact cost")
	t.eq(rec.data.state.service.services,2,"fitted part and overhaul")
	t.check(Log.summary(rec.data.state.service, true).contains("Battery fitted"),"shows the component that was fitted")
	t.check(Profile.stash.add_auto(ItemStack.create("fuel_gasoline")),"stored fuel")
	t.eq(Desk.submit(Profile,Desk.quote(Profile,rec,false),"fuel"),"","real can")
	t.check(rec.data.state.fuel > 4.0,"fuel added")
	t.eq(Desk.submit(Profile,Desk.quote(Profile,rec,false),"select"),"","selected separately")
	t.check(Profile.load_save(),"dispatch actions saved")
	t.eq(Profile.selected_vehicle,uid,"deployment persists")
	t.check(VehicleGarage.departure_note(Profile,"whiteout").contains("No road exit"), "warn before stranding vehicle")
	Profile.begin_raid()
	rec = VehicleGarage.record(Profile,uid)
	t.check(Desk.submit(Profile,Desk.quote(Profile,rec,false),"select") != "", "no remote work in raid")
	var v := VehicleGarage.build(rec)
	t.eq(v.state.odometer_km,14.5,"distance survived")
	t.eq(v.state.service.services,2,"garage record travels on deployed car")
	Profile.apply_raid_result({"outcome":"extracted","conditions":{"zone":"everglades"},
		"vehicle":{"uid":uid,"type":v.type_id,"data":v.to_dict()}})
	v.free()
	t.eq(VehicleGarage.record(Profile,uid).data.state.service.extracts,2,"two verified returns")
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome":"mia"})
	t.check(Profile.load_save() and Profile.vehicles.is_empty(),"abandoned vehicle still lost")
	Profile.new_profile()

func test_service_aircraft_recovery() -> void:
	Profile.new_profile()
	var st := AircraftState.new(AircraftDB.get_def("kestrel"),"kestrel")
	st.damage(st.max_health()*0.3)
	st.fuel_l = 10
	st.km = 8
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome":"extracted","conditions":{"zone":"badlands"},
		"aircraft":{"flown_out":{"uid":"","type":"kestrel","data":{"state":st.to_dict()}}}})
	Profile.currency = 80000
	var rec: Dictionary = Profile.aircraft[0]
	var quote := Desk.quote(Profile,rec,true)
	var cash := Profile.currency
	var cost := AircraftHangar.repair_cost(rec)
	t.eq(Desk.submit(Profile,quote,"repair"),"","repair parked aircraft")
	t.eq(Profile.currency,cash-cost,"paid hangar rate")
	t.check(Desk.submit(Profile,quote,"repair") != "","stale quote")
	t.eq(Desk.submit(Profile,Desk.quote(Profile,rec,true),"select"),"","crew requested")
	Profile.begin_raid()
	var left := {"uid":rec.uid,"destroyed":false,"zone":"badlands","pos":[1,2,3],"data":rec.data}
	Profile.apply_raid_result({"outcome":"extracted","aircraft":{"owned":[left]}})
	t.eq(rec.status,AircraftHangar.FIELD,"still out there")
	t.check(Desk.submit(Profile,Desk.quote(Profile,rec,true),"fuel") != "","cannot refuel in field")
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome":"extracted","conditions":{"zone":"badlands"},
		"aircraft":{"flown_out":{"uid":rec.uid,"type":"kestrel","data":rec.data}}})
	t.check(Profile.load_save(),"aircraft reload")
	var service: Dictionary = Profile.aircraft[0].data.state.service
	t.eq(service.work[0],"recovery","separate recovery record")
	t.eq(service.services,1,"one repair")
	t.eq(service.extracts,2,"two air returns")
	Profile.new_profile()

func test_service_coop_aircraft_hold() -> void:
	Profile.new_profile()
	var mine := Coop.mine
	var receipts := Coop.receipts
	Coop.mine = "1"
	Coop.receipts = {"3":true}
	var fleet := preload("res://scripts/coop/fleet.gd").new()
	var storage := preload("res://scripts/coop/storage.gd").new()
	var scene := FlightScene.new()
	t.add_child(scene)
	var a := Aircraft.create("kestrel")
	scene.add_child(a)
	a.uid = AircraftHangar.store(Profile, "kestrel", a.to_dict())
	Profile.selected_aircraft = a.uid
	Profile.begin_raid("woodlands")
	var owner := ItemStack.create("val_shard")
	Log.received(owner, "issue")
	Coop.Escrow._mark(owner, "1")
	var cleared := ItemStack.create("med_bandage")
	Coop.Escrow._mark(cleared, "3")
	var outstanding := ItemStack.create("val_collector_id")
	Coop.Escrow._mark(outstanding, "2")
	var mixed := ItemStack.create("bag_sling")
	var kit := ItemStack.create("med_kit")
	Coop.Escrow._mark(kit, "2")
	t.check(mixed.contents.add_auto(kit), "unsettled contents inside a bag")
	var gun := ItemStack.create("rifle_m16_service")
	Coop.Escrow._mark(gun.parts.barrel,"2")
	t.check(Coop.Escrow.pending(gun,Coop.mine,Coop.receipts), "fitted guest parts keep a claim")
	Coop.Escrow._mark(gun,"1")
	var optic := ItemStack.create(AROptic.SPECTRE)
	t.check(Profile.stash.add_auto(optic), "guest optic")
	t.eq(WeaponParts.fit(gun, optic, [Profile.stash]), "", "mount guest optic")
	Coop.Escrow._mark(optic,"2")
	t.check(Coop.Escrow.pending(gun,Coop.mine,Coop.receipts), "the installed Spectre retains guest ownership")
	Coop.Escrow._mark(gun,"1")
	t.check(not Coop.Escrow.pending(gun,Coop.mine,Coop.receipts), "host now owns all fitted equipment")
	gun.rounds = 1
	gun.round_origins = ["2"]
	t.check(Coop.Escrow.pending(gun,Coop.mine,Coop.receipts), "a guest round keeps its claim")
	for item in [owner,cleared,outstanding,mixed]:
		t.check(a.cargo.add_auto(item), "stowed " + item.id)
	storage.sessions["2"] = {"grid":a.cargo, "session":15}
	storage.sessions["3"] = {"grid":InvGrid.new(), "session":16}
	var rounds := a.state.rounds("left")
	scene.set_meta("aircraft_extracted",a)
	var flight := AircraftHangar.raid_result(scene, "extracted")
	fleet.secure_field_aircraft(scene, flight.owned, storage)
	t.check(a.cargo.contains(owner) and storage.sessions.has("2"), "departing aircraft uses the normal grant")
	scene.remove_meta("aircraft_extracted")
	a.wrecked = true
	var wreck := AircraftHangar.raid_result(scene, "died")
	fleet.secure_field_aircraft(scene, wreck.owned, storage)
	t.check(a.cargo.contains(owner) and not a.cargo.has_meta("recovery_hold"), "wreck salvage stays in play")
	a.wrecked = false
	var left := AircraftHangar.raid_result(scene, "extracted")
	fleet.secure_field_aircraft(scene, left.owned, storage)
	t.check(not storage.sessions.has("2") and storage.sessions.has("3"), "invalidated just the old hold")
	t.check(a.cargo.contains(outstanding) and a.cargo.contains(mixed) and mixed.contents.contains(kit), "original pending property still in play")
	t.check(not a.cargo.contains(owner) and not a.cargo.contains(cleared), "no second claim from the live aircraft")
	t.check(rounds>0 and a.state.rounds("left")==0, "no duplicate pod salvage if the aircraft crashes later")
	var initial := left.duplicate(true)
	fleet.secure_field_aircraft(scene, left.owned, storage)
	t.eq(left, initial, "repeating the same snapshot leaves it unchanged")
	Profile.apply_raid_result({"outcome":"extracted","conditions":scene.conditions,"aircraft":left})
	t.check(Profile.load_save(), "field hold survives a disk round trip")
	var saved: Dictionary = Profile.aircraft.front()
	var cargo := InvGrid.from_dict(saved.data.cargo)
	t.check(saved.status==AircraftHangar.FIELD and saved.data.state.stores.left.rounds==rounds, "recovery holds the original stores")
	t.check(cargo.stacks().size()==2 and cargo.stacks()[0].market_id==owner.market_id and cargo.count_of(cleared.id)==1, "recovery has exactly the two uncontested stacks")
	t.check(not Profile.flags.has(Coop.Escrow.KEY) and not Profile.stash.contains(owner), "nothing mailed home")
	var guest := Player.new()
	var other = Profile.get_script().new()
	other.new_profile()
	guest.remote = true
	guest.survivor = other
	guest.setup(other.loadout, other.character)
	scene.add_child(guest)
	a.flight.grounded = true
	var anchor := a.get_node("Point_cargo") as AircraftInteractPoint
	guest.global_position = a.global_position + Vector3(-2,0,0.42)
	storage.begin("2",guest,anchor,a.cargo,"Hold")
	t.check(storage.sessions.has("2") and storage.sessions["2"].title.contains("Take only"), "guest can reopen the physical cargo hatch")
	var held := guest.loadout.get_slot("primary")
	var action := {"session":storage.sequence,"rev":1,"command":"store","handle":held.uid}
	t.check(not storage.transfer("2",guest,action) and guest.loadout.holds(held), "no deposits into a settled hold")
	action.command = "take"
	action.handle = outstanding.uid
	t.check(storage.transfer("2",guest,action) and guest.loadout.holds(outstanding), "guest can reclaim the actual object")
	t.check(not storage.transfer("2",guest,action), "stale take refused")
	Coop.mine = mine
	Coop.receipts = receipts
	scene.free()
	Profile.new_profile()
