extends RefCounted
## Real stack transactions, seeded raid allocation and simulated market scarcity.
const Optic := preload("res://scripts/inventory/ar_optic.gd")
const Supply := preload("res://scripts/raid/ar_supply.gd")
const Order := preload("res://scripts/gunsmith/order.gd")
const Career := preload("res://scripts/campaign/career.gd")
const IDS := [Optic.SENTINEL, Optic.SPECTRE]
const WHITEOUT := {Optic.SENTINEL:3888304725, Optic.SPECTRE:562333366}
var t

func _market() -> void:
	Profile.new_profile()
	Profile.currency = 500000
	Profile.bunker.instances.pc = {"def":"personal_computer", "phase":"completed", "container":"", "upgrade":{}}
	Profile.bunker.instances.bench = {"def":"gunsmith_1", "phase":"completed", "container":"", "upgrade":{}}
	Profile.decay = DeCay.eco.start(421)
	Profile.decay.book.clear()
	Profile.decay.level = 3
	Profile.decay.rep = 10
	Profile.decay.delivered = 8

func _unit(id: String) -> ItemStack:
	var unit := ItemStack.create(id)
	unit.battery = 0.37
	unit.optic = 0.69
	unit.ar.color = 2
	unit.market_id = "test-" + id
	return unit

func _check_unit(item: ItemStack, id: String) -> void:
	t.eq(item.id, id, "correct hardware")
	t.eq(item.market_id, "test-" + id, "same market identity")
	t.eq(item.battery, 0.37, "charge retained")
	t.eq(item.optic, 0.69, "condition retained")
	t.eq(item.ar.color, 2, "settings retained")

func test_supply_budget_and_ordinary_exclusions() -> void:
	_market()
	for id in IDS:
		t.check(not Order.offers().has(id), "no permanent bench offer")
		for shop in Trading.SHOPS:
			t.check(id not in Trading.stock(shop) and Trading.buy(shop, id) != "", shop + " cannot supply " + id)
		t.check(id not in DeCay.eco.parts and not DeCay.eco.parts.is_empty(), "excluded from routine reseller pool")
		for table in ItemDB.loot_tables.values():
			t.check(not table.entries.any(func(entry): return entry[0] == id), "no independent table rolls")
	var counts := [0, 0]
	var admissions := [0, 0]
	var listings := [0, 0]
	for i in 200000:
		var id := Supply.draw(i)
		var live := Supply.draw(Supply.admission_seed(i, str(i)))
		var listing := DeCay.eco.consignment_roll("421", i)
		if id != "":
			counts[IDS.find(id)] += 1
		if live != "":
			admissions[IDS.find(live)] += 1
		if listing != "":
			listings[IDS.find(listing)] += 1
	print("AR supply / 200000 seeds ", counts, " / 200000 admissions ", admissions, " / 200000 relay draws ", listings)
	t.check(counts[0] >= 1000 and counts[0] <= 2000, "Sentinel world budget")
	t.check(counts[1] >= 200 and counts[1] <= 400, "Spectre world budget")
	t.check(admissions[0] >= 1000 and admissions[0] <= 2000, "Sentinel admission budget")
	t.check(admissions[1] >= 200 and admissions[1] <= 400, "Spectre admission budget")
	t.check(listings[0] >= 300 and listings[0] <= 500, "rare relay event")
	t.check(listings[1] >= 30 and listings[1] <= 100, "exceptional relay event")

func test_world_allocation_is_once_and_contextual() -> void:
	Profile.new_profile()
	for id in IDS:
		# Two admissions to an identical map can select different stock.
		for i in 100000:
			if Supply.draw(Supply.admission_seed(1, str(i))) == id:
				Profile.career.ticket = str(i)
				break
		var r := Raid.new()
		r.setup({"zone":"whiteout", "seed":1})
		r.zone = Zone.new()
		r.add_child(r.zone)
		var block := Node3D.new()
		block.name = "B2-09"
		r.zone.add_child(block)
		for i in 24:
			var box := LootContainer.new()
			box.prepare("Case", "wo_restricted" if i > 1 else "weapon_crate")
			box.set_meta("fixture", "research_case" if i > 2 else "filing_cabinet")
			block.add_child(box)
			r.zone.containers.append(box)
		var before := r.rng.state
		Supply.allocate(r)
		Supply.allocate(r)
		var units := 0
		for box in r.zone.containers:
			units += box.grid.count_of(id)
			if box.grid.count_of(id) > 0:
				t.eq(box.table_id, "wo_restricted", "restricted only")
				t.eq(box.get_meta("fixture"), "research_case", "no generic filing cabinet")
				t.check(not Supply.eligible("woodlands", box, id), "exploration unchanged")
				t.check(not Supply.eligible("eidolon", box, id), "frozen site unchanged")
				var unit: ItemStack = box.grid.stacks().front()
				t.check(unit.found_in_raid, "recovery provenance")
				box.mark_searched()
				var target := InvGrid.new(4, 4)
				t.check(box.grid.transfer_to(unit, target) and not box.grid.transfer_to(unit, target), "one transfer")
				box.mark_searched()
				t.check(box.grid.is_empty(), "reopen without refill")
		t.eq(before, r.rng.state, "no changes to enemy or ordinary loot stream")
		t.eq(units, 1, "one global allocation across all boxes")
		r.free()

func test_overseer_salvage() -> void:
	Profile.new_profile()
	for id in IDS:
		var r := Raid.new()
		r.setup({"zone":"whiteout", "seed":WHITEOUT[id]})
		r.zone = Zone.new()
		r.add_child(r.zone)
		var boss := preload("res://scripts/ai/overseer.gd").new()
		boss.kind = "overseer"
		var scav := Scavenger.new()
		for actor in [scav, boss]:
			r.add_child(actor)
			r.scavengers.append(actor)
		Supply.allocate(r)
		t.check(scav.gear_stacks.is_empty(), "ordinary scavs excluded")
		boss.corpse = LootContainer.new()
		boss.corpse.prepare("The Overseer", "", Vector2i(10, 10))
		boss.add_child(boss.corpse)
		boss._stow_gear()
		t.eq(boss.corpse.grid.count_of(id), 1, "selected equipment becomes recoverable")
		r.free()

func test_signed_endgame_bonus_cannot_repeat() -> void:
	for id in IDS:
		Profile.new_profile()
		for number in 10000:
			if Career.surplus("restore", str(number)) == id:
				Profile.career.issue_ticket = str(number)
				break
		Profile.career.operation = "restore"
		Profile.career.stage = 2
		t.eq(Career.surplus("free", Profile.career.issue_ticket), "", "limited to joint operations")
		var stash := Profile.stash
		Profile.stash = InvGrid.new(1, 1)
		t.check(Career.perform(Profile, "sign", "restore") != "" and Profile.career.ending == "", "no room rolls back the signature")
		Profile.stash = stash
		Profile.career.ticket = "later trip"
		t.check(Profile.save() and Profile.load_save(), "completed operation persists")
		t.eq(Career.perform(Profile, "sign", "restore"), "", "one-time service issue")
		t.check(Profile.load_save(), "signed order and issue saved")
		t.check(Career.perform(Profile, "sign", "restore") != "", "cannot sign twice")
		t.eq(Profile.stash.count_of(id), 1, "one item after reload")

func test_market_prices_and_escrow() -> void:
	for id in IDS:
		_market()
		var d := DeCay.d
		var item := _unit(id)
		var s := item.to_dict()
		var expected := 20000 if id == Optic.SENTINEL else 95000
		t.eq(ItemDB.buy_price(id), expected, "nominal value")
		t.eq(DeCay.eco.quality(s), 0.69, "market grade reads actual condition")
		t.eq(DeCay.eco.grade({"id":id, "optic":0.499}), "<50%", "no rounding across scan cutoff")
		var ask := DeCay.eco.value(s, 0)
		t.check(ask < DeCay.eco.value(ItemStack.create(id).to_dict(), 0), "worn discount")
		d.scarcity["0" + id] = 1.3
		t.check(DeCay.eco.value(s, 0) > ask, "scarcity affects new quotes")
		d.scarcity.clear()
		var request := {"item":item, "kind":"sale", "r":0, "hours":24, "amount":50}
		t.check(Profile.stash.add_auto(item), "place lot")
		t.check(DeCay.change("post", request) != "" and Profile.stash.contains(item), "lowball refused before removing")
		request.amount = ask
		t.eq(DeCay.change("post", request), "", "post physical item")
		var key: String = d.book.keys().front()
		t.check(not Profile.stash.contains(item), "escrow takes ownership")
		t.check(DeCay.change("edit", {"key":key, "amount":1}) != "", "repricing respects reserve")
		t.eq(DeCay.change("cancel", {"key":key}), "", "parcel returned")
		key = d.shipments.keys().front()
		t.eq(DeCay.change("claim", {"key":key}), "", "claim once")
		t.check(DeCay.change("claim", {"key":key}) != "", "no duplicate claim")
		var claimed: ItemStack = Profile.stash.stacks().back()
		_check_unit(claimed, id)
		Profile.stash.remove(claimed)
		var gun := ItemStack.create("rifle_slr")
		gun.parts.optic = claimed
		var bag := ItemStack.create("bag_sling")
		t.check(bag.contents.add_auto(gun), "a packed weapon")
		var lot := DeCay.eco.offer("0", bag.to_dict(), 0, 1, "sale", 12)
		t.check(lot.price >= expected * 0.8, "bag cannot bypass reserve")
		t.eq(lot.dark, id == Optic.SPECTRE, "restricted access follows packed prototype")
		var belt := ItemStack.create("jcc_belt")
		belt.parts.utility = ItemStack.create("jcc_roll")
		t.check(belt.parts.utility.contents.add_auto(_unit(id)), "optic inside fitted storage")
		lot = DeCay.eco.offer("0", belt.to_dict(), 0, 1, "sale", 12)
		t.check(lot.price >= expected * 0.8, "utility pouch retains reserve")
		t.eq(lot.dark, id == Optic.SPECTRE, "restricted access follows belt contents")

func test_consignments_are_finite() -> void:
	for id in IDS:
		_market()
		var d := DeCay.d
		for hour in 100000:
			if DeCay.eco.consignment_roll(d.state, hour) == id:
				d.hour = hour
				break
		DeCay.eco.consign()
		DeCay.eco.consign()
		t.eq(d.book.size(), 1, "one live event")
		var lot: Dictionary = d.book.values().front()
		t.check(lot.kind == "sale" and lot.s.id == id and lot.s.count == 1 and lot.owner != "", "isolated seller lot")
		t.check(lot.price >= 0.8 * ItemDB.buy_price(id), "no clearance pricing")
		var before: int = d.people[lot.owner].bag.size()
		DeCay.expire(lot)
		t.eq(d.people[lot.owner].bag.size(), before, "no automatic relisting")
		t.check(DeCay.part_offer(id, []).is_empty(), "expired supply gone")

func test_resale_requires_funded_demand() -> void:
	for id in IDS:
		_market()
		var d := DeCay.d
		var item := _unit(id)
		t.check(Profile.stash.add_auto(item), "own resale")
		var price := ItemDB.buy_price(id)
		t.eq(DeCay.change("post", {"item":item, "kind":"sale", "r":0, "hours":24, "amount":price}), "", "list resale")
		var lot: Dictionary = d.book.values().front()
		var people: Dictionary = d.people
		var buyer: Dictionary = people["0"]
		d.people = {"0":buyer}
		buyer.bag.clear()
		buyer.quality = 0.5
		buyer.need = "part"
		buyer.cash = price - 1
		DeCay.consider_offer(lot, d.last)
		t.check(buyer.bag.is_empty() and d.book.has(lot.key), "no unfunded transfer")
		buyer.cash = price
		DeCay.consider_offer(lot, d.last)
		t.check(d.book.is_empty() and buyer.cash == 0, "qualified buyer settles the lot")
		_check_unit(ItemStack.from_dict(buyer.bag.front()), id)
		d.people = people
		DeCay.step()
		t.check(d.scarcity.get("0" + id, 1.0) > 1.0, "recorded sale changes regional demand")

func test_direct_purchase_and_delivery() -> void:
	for id in IDS:
		_market()
		var lot := DeCay.eco.offer("0", _unit(id).to_dict(), 0, ItemDB.buy_price(id), "sale", 24)
		var request := {"key":lot.key, "quote":lot.price, "fast":false, "insured":false}
		var paid := int(lot.price) + DeCay.freight(lot)
		Profile.currency = paid - 1
		t.check(DeCay.change("buy", request) != "", "must cover freight")
		Profile.currency = paid
		t.eq(DeCay.change("buy", request), "", "purchase")
		t.check(DeCay.change("buy", request) != "" and Profile.currency == 0, "cannot buy twice")
		Profile.bunker.instances.clear()
		t.check(Profile.save() and Profile.load_save(), "in transit across load")
		DeCay.eco.d = Profile.decay
		var key: String = DeCay.d.shipments.keys().front()
		t.check(DeCay.change("claim", {"key":key}) != "", "not ready")
		DeCay.advance_shipments(int(Time.get_unix_time_from_system()) + 2000)
		t.eq(DeCay.change("claim", {"key":key}), "", "collect purchased lot")
		_check_unit(Profile.stash.stacks().back(), id)
		t.eq(Profile.stash.count_of(id), 1, "single transfer")

func test_contended_save_keeps_listing_and_equipment() -> void:
	for id in IDS:
		_market()
		var gun := ItemStack.create("rifle_slr")
		t.check(Profile.stash.add_auto(gun), "own the host")
		var smith := Order.new("bench")
		var spec := Order.design(gun)
		spec.parts.erase("rear")
		spec.parts.optic = id
		var lot := DeCay.eco.offer("0", _unit(id).to_dict(), 0, ItemDB.buy_price(id), "sale", 24)
		var original := Profile.save_path
		Profile.save_path += ".busy"
		var owner := preload("res://scripts/coop/profile_lock.gd").new()
		t.check(owner.acquire(Profile.save_path), "second writer")
		var balance := Profile.currency
		var before := gun.to_dict()
		var quote := smith.plan([gun], spec, 0, false, true)
		t.eq(DeCay.order_build(smith, gun, spec, quote, 0), "Storage unavailable", "refuse unsafe settlement")
		t.eq(Profile.currency, balance, "failed settlement reverses debit")
		t.eq(gun.to_dict(), before, "failed settlement restores identity")
		t.eq(DeCay.part_offer(id, []), lot, "same lot remains")
		t.check(DeCay.d.jobs.is_empty() and DeCay.d.shipments.is_empty(), "no pending duplicate")
		var owned := _unit(id)
		owned.market_id = "owned"
		t.check(Profile.stash.add_auto(owned), "own a separate unit")
		var stash := Profile.stash.to_dict()
		t.eq(smith.review([gun], spec, 0).error, "", "owned order")
		t.eq(smith.confirm([gun], spec, 0), "Could not save order", "refuse unsafe assembly")
		t.eq(Profile.stash.to_dict(), stash, "rollback parts, ownership, provenance and settings")
		t.check(Profile.stash.contains(owned), "exact instance remains")
		owner.release()
		Profile.save_path = original
		t.check(Profile.claim_save(), "release writer")

func test_workbench_preview_purchase_and_assembly() -> void:
	for id in IDS:
		_market()
		var d := DeCay.d
		var gun := ItemStack.create("rifle_slr")
		t.check(Profile.stash.add_auto(gun), "own the host")
		var smith := Order.new("bench")
		var spec := Order.design(gun)
		spec.parts.erase("rear")
		spec.parts.optic = id
		var cash := Profile.currency
		t.check(Order.preview_design(spec) != null, "preview without ownership")
		t.check(smith.review([gun], spec, 0).error.contains("counter stock"), "clear unavailable message")
		t.check(smith.confirm([gun], spec, 0) != "", "preview cannot assemble")
		t.check(smith.plan([gun], spec, 0, false, true).error != "", "no relay lot")
		var item := _unit(id)
		var lot := DeCay.eco.offer("0", item.to_dict(), 0, ItemDB.buy_price(id), "sale", 24)
		if id == Optic.SPECTRE:
			d.rep = 0
			t.check(DeCay.part_offer(id, []).is_empty(), "no access to restricted relay")
			d.rep = 10
		var quote := smith.plan([gun], spec, 0, false, true)
		t.check(quote.error == "" and quote.lots == [lot.key], "one real lot")
		t.check(quote.lines[0].contains("69%") and quote.lines[0].contains("37%"), "accurate grade and battery")
		lot.price += 10
		t.eq(DeCay.order_build(smith, gun, spec, quote, 0), "Quote changed", "reject stale offer")
		lot.price -= 10
		t.eq(Profile.currency, cash, "no preview charges")
		t.check(DeCay.order_build(smith, gun, spec, quote, 0).contains("ordered"), "relay settles real order")
		t.eq(Profile.currency, cash - quote.total, "single debit with shipping")
		t.check(d.book.is_empty() and d.shipments.size() == 1 and not gun.parts.has("optic"), "await actual delivery")
		t.check(DeCay.part_offer(id, []).is_empty(), "stock consumed")
		t.check(not DeCay.order_build(smith, gun, spec, quote, 0).contains("ordered"), "cannot replay purchase")
		DeCay.advance_shipments(int(Time.get_unix_time_from_system()) + 2000)
		DeCay.assemble()
		t.check(d.jobs.is_empty() and d.shipments.is_empty(), "assembly spends parcel")
		_check_unit(gun.parts.optic, id)
		var bare := Order.design(gun)
		bare.parts.erase("optic")
		t.eq(smith.review([gun], bare, 0).error, "", "review removal")
		t.eq(smith.confirm([gun], bare, 0), "", "remove without replacing")
		t.eq(Profile.stash.count_of(id), 1, "one returned attachment")
		t.eq(smith.review([gun], spec, 0).error, "", "use owned item without market")
		t.eq(smith.confirm([gun], spec, 0), "", "assemble from stash")
		t.eq(Profile.stash.count_of(id), 0, "owned assembly consumes part")
		_check_unit(gun.parts.optic, id)
		t.eq(Profile.currency, cash - quote.total, "no duplicate charge")
		Profile.bunker.instances.clear()
		t.check(Profile.save() and Profile.load_save(), "owned assembly persists")
		var restored: ItemStack = Profile.stash.stacks().filter(func(s): return s.id == gun.id).front()
		_check_unit(restored.parts.optic, id)
		t.check(DeCay.d.book.is_empty() and DeCay.d.shipments.is_empty(), "no stock on reload")

## Full map generation and the complete 240-trader market are opt-in.
## LH_SUITES=ar_economy LH_AR_SIM=1 godot --headless --path . res://tests/test_runner.tscn
func test_live_allocations_and_market() -> void:
	if OS.get_environment("LH_AR_SIM") != "1":
		return
	Profile.new_profile()
	for sample in [
		["everglades", 63, Optic.SENTINEL],
		["badlands", 24, Optic.SENTINEL], ["badlands", 161, Optic.SPECTRE],
		["whiteout", 108, Optic.SENTINEL], ["whiteout", 1424, Optic.SPECTRE],
	]:
		await _raid(sample[0], sample[1], sample[2])
	Profile.decay = DeCay.eco.start(4512)
	var d := Profile.decay
	d.level = 3
	d.rep = 15
	d.delivered = 7
	var seen := {}
	var live := [0, 0]
	var initial := [[], []]
	for hour in 15000:
		DeCay.step()
		for lot in d.book.values():
			var i := IDS.find(lot.s.id)
			if i < 0:
				continue
			live[i] += 1
			t.check(lot.price >= 0.8 * ItemDB.buy_price(lot.s.id), "reserve during repricing")
			if not seen.has(lot.key):
				seen[lot.key] = true
				initial[i].append(lot.price)
	for i in IDS.size():
		print("AR relay 15000 h ", IDS[i], " new ", initial[i].size(), " live hours ", live[i], " ask range ", initial[i].min(), "–", initial[i].max())
		t.check(initial[i].size() > 0 and live[i] < (750 if i == 0 else 225), "limited live availability")

func _raid(region: String, serial: int, id: String) -> void:
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(serial, [], region))
	t.add_child(r)
	await r.ready_to_play
	var found := []
	var sites := 0
	for box in r.zone.containers:
		if not box is LootContainer:
			continue
		if Supply.eligible(region, box, id):
			sites += 1
		for unit in box.grid.stacks():
			if not Optic.is_ar(unit.id):
				continue
			t.check(unit.id == id and Supply.eligible(region, box, id), "selected authorized source")
			found.append(box.label)
			box.mark_searched()
			var stash := InvGrid.new(10, 10)
			t.check(box.grid.transfer_to(unit, stash) and not box.grid.transfer_to(unit, stash), "single recovery")
			t.eq(InvGrid.from_dict(stash.to_dict()).count_of(id), 1, "one unit after recovery")
	for actor in r.scavengers:
		for unit in actor.gear_stacks:
			if Optic.is_ar(unit.id):
				t.check(unit.id == id and (actor.kind == "overseer" or actor.squad_id in Supply.GUARDS), "elite gear")
				found.append(actor.name)
	if r.scav_director:
		for key in r.scav_director.inventories:
			var pack: InvGrid = r.scav_director.inventories[key].pack
			for unit in pack.stacks():
				if Optic.is_ar(unit.id):
					var squad: String = r.scav_director.sim.squad_of(key)
					t.check(unit.id == id and squad in Supply.GUARDS, "native elite gear")
					found.append("contract " + squad)
	print("AR raid ", region, " ", serial, " ", id, " eligible storage ", sites, " found ", found)
	t.check(sites > 0 and found.size() == 1, "one allocation across a deployed region")
	r.queue_free()
	await t.get_tree().process_frame
	await t.get_tree().physics_frame
