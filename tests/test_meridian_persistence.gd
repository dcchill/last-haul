extends RefCounted
## Uses the runner's disposable save. Exercise the same stores, builder, market
## and admission journal as a player. No fake grants in the production catalog.

const Order := preload("res://scripts/gunsmith/order.gd")
const Manifest := preload("res://scripts/coop/manifest.gd")
const Field := preload("res://scripts/field_os/service.gd")
const ID := "rifle_meridian"
const MAG := "part_mag_meridian"
const DOT := "part_meridian_reflex"
const CAP := "part_meridian_cap"
var t

func _build(kind: String, pos: Vector3, parent := "") -> String:
	var svc := BuildService.new(Profile)
	svc.autosave = false
	var cost := BuildDefs.cost(BuildDefs.buildable(kind))
	for key in cost:
		for i in int(cost[key]):
			t.check(Profile.stash.add_auto(ItemStack.create(key)), "stock " + key)
	svc.now_fn = func(): return 1000.0
	var req := {"def":kind, "room":"quarters_1", "pos":pos, "yaw":0.0, "parent":parent}
	var placed := svc.place(req)
	t.check(placed.ok, "place " + kind + " " + str(placed.reason))
	if not placed.ok:
		return ""
	svc.now_fn = func(): return 2000.0
	svc.tick()
	var result := svc.finalize(placed.id)
	t.check(result.ok, "finish " + kind + " " + str(result.reason))
	return placed.id

func _one(grid: InvGrid) -> ItemStack:
	var guns := grid.stacks().filter(func(item): return item.id == ID)
	t.eq(guns.size(), 1, "one Meridian in the expected location")
	return guns.front() if guns.size() == 1 else null

func _primary() -> ItemStack:
	return Profile.loadout.get_slot("primary")

func test_counter_storage_and_workbench() -> void:
	Profile.new_profile()
	var price := Trading.price(ID)
	t.check(price >= 4800 and price <= 6500, "factory total stays in its economy bracket")
	t.eq(price, ItemStack.create(ID).total_value(), "counter includes factory parts")
	t.check(price < ItemDB.buy_price("part_ar_sentinel"), "below experimental optic pricing")
	for part in [DOT, MAG, CAP]:
		t.check(part in Order.offers(), "replaceable at the bench " + part)
	t.check(Trading.buy("ArmsDealer", ID) != "", "starter funds are insufficient")
	Profile.currency = 12000
	t.check(Trading.buy("ArmsDealer", ID, price - 1) != "", "stale quote rejected")
	t.eq(Profile.currency, 12000, "no charge for a failed order")
	var old := Profile.loadout.unequip("primary")
	t.check(Profile.stash.add_auto(old), "store the old primary")
	t.eq(Trading.buy("ArmsDealer", ID, price), "", "buy new primary")
	t.eq(Profile.currency, 12000 - price, "one complete debit")
	t.check(Profile.load_save(), "counter purchase was committed")
	var gun := _primary()
	if not gun:
		t.check(false, "purchase missing")
		return
	var serial := gun.market_id
	t.check(not serial.is_empty() and gun.service.source == "vendor", "tracked origin")
	t.eq(gun.id, ID, "equipped receiver")
	t.eq(gun.ammo_type, "ammo_9mm", "native ammunition")
	t.check(not Profile.loadout.slot_accepts("secondary", gun), "primary only")
	t.check(Profile.stash.add_auto(Profile.loadout.unequip("primary")), "put away receiver")
	var original: ItemStack = Profile.stash.stacks().filter(func(item): return item.market_id == old.market_id).front()
	t.check(Profile.stash.transfer_to(original, Profile.loadout), "reequip original primary")
	t.eq(_primary().id, old.id, "old loadout restored")
	var crate := _build("wooden_crate", Vector3(1, 4, 25.2))
	if crate.is_empty():
		return
	var inv := BuildInventory.new(Profile)
	var cid: String = Profile.bunker.instances[crate].container
	t.check(inv.transfer(gun, cid) and not inv.transfer(gun, cid), "one physical crate transfer")
	t.check(Profile.save() and Profile.load_save(), "persistent bunker container")
	gun = _one(Profile.bunker.container_of(crate))
	if not gun:
		return
	t.eq(gun.market_id, serial, "same gun after storage")
	t.eq(inv.count(ID), 1, "storage browser does not copy items")
	t.check(Profile.stash.add_auto(ItemStack.create("tool_vehicle")), "bench tool")
	var bench := _build("gunsmith_1", Vector3(4, 4, 26))
	var smith := Order.new(bench)
	var design := Order.design(gun)
	t.eq(design.parts, {"optic":DOT, "magazine":MAG, "muzzle":CAP}, "factory components")
	var fitted := ItemStack.create("part_ar_sentinel")
	fitted.market_id = "test-meridian-sentinel"
	fitted.optic = 0.71
	fitted.battery = 0.34
	design.parts.optic = fitted.id
	design.parts.erase("muzzle")
	t.check(Order.preview_design(design) != null, "supported AR configuration")
	t.check(smith.review([gun], design, 0).error != "", "no free Sentinel")
	t.check(Profile.stash.add_auto(fitted), "own the attachment")
	var funds := Profile.currency
	t.eq(smith.review([gun], design, 0).total, 0, "reuse owned parts")
	t.eq(smith.confirm([gun], design, 0), "", "customize stored weapon")
	t.check(smith.confirm([gun], design, 0) != "", "cannot replay order")
	t.eq(Profile.currency, funds, "no charge on owned parts")
	t.check(Profile.load_save(), "bench committed build")
	gun = _one(Profile.bunker.container_of(crate))
	if not gun:
		return
	t.eq(Order.design(gun), design, "removed slot stays empty")
	t.eq(gun.parts.optic.market_id, fitted.market_id, "same AR optic")
	t.eq(gun.parts.optic.optic, 0.71, "optic wear preserved")
	t.eq(gun.parts.optic.battery, 0.34, "optic charge preserved")
	t.eq(inv.count(DOT), 1, "one returned factory sight")
	t.eq(inv.count(CAP), 1, "one returned factory cap")
	t.eq(inv.count(fitted.id), 0, "no loose duplicate of installed sight")
	t.check(Manifest.item(gun.to_dict(), 0), "valid manifest after customization")
	t.check(inv.transfer(gun, "stash"), "withdraw gun")
	var sale := Trading.sale_value(gun)
	t.eq(Trading.sell(gun), sale, "sell actual build")
	t.eq(Trading.sell(gun), 0, "no duplicate return")
	t.check(Profile.load_save() and inv.count(ID) == 0, "sold gun stays gone")
	t.eq(Profile.currency, funds + sale, "one sale credited")

func test_seeded_recovery_and_raid_settlement() -> void:
	var tables := ["high_security", "military_crate"]
	for key in ItemDB.loot_tables:
		var entries: Array = ItemDB.loot_tables[key].entries
		t.eq(entries.any(func(row): return row[0] == ID), key in tables, "supply scope " + key)
	for key in tables:
		Profile.new_profile()
		t.check(Profile.stash.add_auto(Profile.loadout.unequip("primary")), "reserve carried slot")
		var zone := "everglades"
		t.eq(Profile.begin_raid(zone), 1, "fresh admission")
		var rng := RandomNumberGenerator.new()
		var hits := 0
		var samples := 4096
		for n in samples:
			rng.seed = n
			var box := LootContainer.new()
			box.setup("Equipment", key, rng)
			if box.grid.count_of(ID) > 0:
				hits += 1
				if hits == 1:
					box.mark_searched()
					var unit := _one(box.grid)
					t.check(unit.found_in_raid, "recovery flag")
					t.check(not box.grid.transfer_to(unit, InvGrid.new(1, 1)), "failed fit preserves ownership")
					t.check(box.grid.transfer_to(unit, Profile.loadout), "move original to primary")
					box.mark_searched()
					t.check(not box.grid.transfer_to(unit, Profile.loadout), "reopening cannot claim twice")
			box.free()
		print("Meridian ", key, " ", hits, " occupied grids / ", samples)
		t.check(hits > 0 and hits < samples * 0.04, "rare and possible " + key)
		var gun := _primary()
		if not gun:
			return
		var result := {"outcome":"extracted", "conditions":{"zone":zone}, "value_found":gun.total_value()}
		Profile.apply_raid_result(result)
		Profile.apply_raid_result(result)
		t.check(Profile.load_save(), "return journal recovered")
		gun = _primary()
		t.eq(Profile.stats.extracts, 1, "a repeated result is inert")
		t.check(not gun.found_in_raid and gun.service.source == zone, "origin after extraction")
		var serial := gun.market_id
		gun.rounds = 13
		gun.fouling = 0.43
		gun.lube_level = 0.38
		t.check(WeaponParts.remove(gun, "magazine", [Profile.stash]) != "", "loaded magazine retained")
		t.eq(Profile.begin_raid(zone), 2, "redeploy recovered weapon")
		t.check(Manifest.deployment(Manifest.prepare(Profile)), "prepared loadout validates")
		var image: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Profile.save_path))
		t.eq(image.loadout.primary.market_id, serial, "entry journal retains identity")
		t.eq(image.loadout.primary.rounds, 13, "entry journal retains rounds")
		t.eq(image.loadout.primary.parts.magazine.id, MAG, "entry journal retains magazine")
		Profile.apply_raid_result({"outcome":"extracted", "conditions":{"zone":zone}})
		t.check(Profile.load_save(), "second extraction saved")
		gun = _primary()
		t.eq(gun.market_id, serial, "same recovered receiver")
		t.eq(gun.rounds, 13, "no round reset")
		t.eq(gun.ammo_type, "ammo_9mm", "type restored")
		t.check(is_equal_approx(gun.fouling, 0.43) and is_equal_approx(gun.lube_level, 0.38), "condition restored")
		t.eq(gun.service.extracts, 2, "two distinct admissions")
		t.check(Profile.stash.add_auto(ItemStack.create(ID)), "store a distinct backup")
		t.eq(Profile.begin_raid(zone), 3, "loss admission")
		if key == "high_security":
			Profile.apply_raid_result({"outcome":"died"})
		t.check(Profile.load_save(), "lost deployment restored from journal")
		t.eq(Profile.recovered_mia, key == "military_crate", "interruption uses MIA policy")
		t.check(Profile.loadout.is_empty(), "loss clears carried equipment")
		t.eq(Profile.stash.count_of(ID), 1, "storage survives a loss")
		t.check(_one(Profile.stash).market_id != serial, "lost receiver was not returned")

func test_relay_listing_escrow_and_delivery() -> void:
	Profile.new_profile()
	var table := _build("wooden_table", Vector3(3, 4, 26))
	_build("personal_computer", Vector3(2.7, 4.76, 26), table)
	var svc := Field.new()
	svc.hub = t
	# Real initial market seed with a used Meridian offered by Redline.
	Profile.decay = DeCay.eco.start(24)
	var lots: Array = DeCay.d.book.values().filter(func(row): return row.s.id == ID and row.kind == "sale")
	t.check(not lots.is_empty(), "simulated seller can obtain and list the weapon")
	if lots.is_empty():
		return
	var lot: Dictionary = lots.front()
	var key: String = lot.key
	var serial: String = lot.s.market_id
	var item := ItemStack.from_dict(lot.s)
	var expected := Order.design(item)
	var ask: int = lot.price
	var buy := {"key":key, "quote":ask, "fast":false, "insured":false}
	Profile.currency = 10000
	t.check(lot.dark and not DeCay.accessible(lot), "Redline access gate")
	t.check(DeCay.transact(svc, "buy", buy) != "", "gated offer cannot settle")
	Profile.decay.level = 3
	Profile.decay.rep = 10
	Profile.decay.delivered = 5
	var paid := ask + DeCay.freight(lot)
	Profile.currency = paid - 1
	t.check(DeCay.transact(svc, "buy", buy) != "", "must cover freight")
	t.check(DeCay.d.book.has(key) and DeCay.d.shipments.is_empty(), "failed sale remains live")
	Profile.currency = paid + 1000
	t.eq(DeCay.transact(svc, "buy", buy), "", "purchase on relay")
	t.check(DeCay.transact(svc, "buy", buy) != "", "no double spend")
	t.check(Profile.load_save(), "recover purchase in transit")
	t.eq(Profile.currency, 1000, "price and shipping charged once")
	t.check(not DeCay.d.book.has(key) and Profile.stash.count_of(ID) == 0, "no early weapon")
	t.eq(DeCay.d.shipments.size(), 1, "one parcel")
	if DeCay.d.shipments.is_empty():
		return
	var claim := {"key":DeCay.d.shipments.keys().front()}
	t.check(DeCay.transact(svc, "claim", claim) != "", "cannot claim before delivery")
	DeCay.advance_shipments(int(Time.get_unix_time_from_system()) + 2000)
	t.eq(DeCay.transact(svc, "claim", claim), "", "take delivery")
	t.check(DeCay.transact(svc, "claim", claim) != "", "cannot claim twice")
	var gun := _one(Profile.stash)
	if not gun:
		return
	t.eq(gun.market_id, serial, "seller identity carried into stash")
	t.eq(gun.service.source, "relay", "dispatch recorded")
	t.eq(Order.design(gun), expected, "used listing keeps its exact fitted parts")
	t.check(is_equal_approx(gun.fouling, item.fouling), "used listing keeps wear")
	var post := {"item":gun, "amount":ask, "kind":"sale", "hours":24, "r":0}
	t.eq(DeCay.transact(svc, "post", post), "", "list owned receiver")
	t.check(DeCay.transact(svc, "post", post) != "", "cannot post an escrowed item twice")
	t.check(Profile.load_save() and Profile.stash.count_of(ID) == 0, "escrow owns the only copy")
	var mine: Array = DeCay.d.book.values().filter(func(row): return row.owner == "" and row.s.id == ID)
	t.eq(mine.size(), 1, "one player listing")
	if mine.is_empty():
		return
	t.eq(DeCay.transact(svc, "cancel", {"key":mine.front().key}), "", "cancel listing")
	claim.key = DeCay.d.shipments.keys().front()
	t.eq(DeCay.transact(svc, "claim", claim), "", "collect returned parcel")
	t.check(Profile.load_save() and DeCay.d.shipments.is_empty(), "return is final")
	t.eq(_one(Profile.stash).market_id, serial, "returned original")
	t.eq(Profile.currency, 1000 - ceili(ask * 0.02), "one listing fee")

func test_finite_surplus() -> void:
	Profile.new_profile()
	Profile.decay = DeCay.eco.start(421)
	var d := DeCay.d
	d.book.clear()
	for hour in 4096:
		d.hour = hour
		if DeCay.eco.consignment_roll(d.state, hour) != "":
			continue
		DeCay.eco.consign()
		if not d.book.is_empty():
			break
	DeCay.eco.consign()
	t.eq(d.book.size(), 1, "one active consignment")
	if d.book.is_empty():
		return
	var lot: Dictionary = d.book.values().front()
	t.check(lot.consigned and lot.owner != "" and lot.kind == "sale", "limited seller lot")
	t.eq(lot.s.id, ID, "field surplus")
	t.eq(lot.s.count, 1, "single item")
	t.eq(lot.claim, DeCay.eco.quality(lot.s), "accurate grade")
	t.check(lot.s.foul > 0 and lot.s.parts.size() == 3, "used factory kit")
	t.check(lot.end - d.hour >= 12 and lot.end - d.hour <= 24, "limited duration")
	t.check(Profile.save() and Profile.load_save(), "open lot survives reload")
	d = DeCay.d
	t.eq(d.book[lot.key].s.market_id, lot.s.market_id, "same consigned receiver")
	var before: int = d.people[lot.owner].bag.size()
	DeCay.expire(d.book[lot.key])
	t.eq(d.people[lot.owner].bag.size(), before, "no automatic repost")
	t.check(Profile.save() and Profile.load_save() and DeCay.d.book.is_empty(), "expired stock stays gone")

## Opt-in. Load the actual region twice and collect the results returned by
## the extraction beacon and the player's death signal in test mode.
func test_deployed_weapon() -> void:
	if OS.get_environment("LH_MERIDIAN_RAID") != "1":
		return
	Profile.new_profile()
	Profile.currency = 10000
	t.check(Profile.stash.add_auto(Profile.loadout.unequip("primary")), "store starter")
	t.eq(Trading.buy("ArmsDealer", ID), "", "purchase for deployment")
	var serial := _primary().market_id
	_primary().rounds = 13
	for outcome in ["extracted", "died"]:
		var zone := "everglades"
		var number := Profile.begin_raid(zone)
		var raid := Raid.new()
		raid.headless_test = true
		raid.setup(Raid.roll_conditions(number, [], zone))
		t.add_child(raid)
		await raid.ready_to_play
		var p := raid.player
		t.check(p.weapons.stack == _primary() and p.weapons.model != null, "carried and drawn")
		t.eq(p.weapons.stack.market_id, serial, "deployed same weapon")
		t.eq(p.weapons.stack.rounds, 13, "deployed loaded")
		var sites := {}
		for box in raid.zone.containers:
			if not box is LootContainer or box.table_id not in ["high_security", "military_crate"]:
				continue
			sites.get_or_add(box.table_id, []).append(box.label)
			if not box.hidden and not box.searched:
				p.global_position = box.global_position + Vector3.BACK
				t.check(box.get_interact_time(p) > 0 and box.get_prompt(p) != "", "searchable " + box.label)
				box.interact(p)
				t.check(box.searched and not box.locked and box.get_interact_time(p) == 0, "open " + box.label)
		print("Meridian ", zone, " ", number, " sources ", sites)
		t.eq(sites.size(), 2, "both sources deployed")
		if outcome == "extracted":
			var exit: ExtractionPoint = raid.zone.extractions.filter(func(e): return e.state == "available").front()
			p.global_position = exit.zone_pos()
			exit.interact(p)
			exit._process(exit.countdown + 0.1)
		else:
			p.condition.take_fall_damage(1000)
			await t.get_tree().create_timer(4.0).timeout
		var result: Dictionary = raid.get_meta("result", {})
		t.check(raid.finished and result.get("outcome") == outcome, "live settlement " + outcome)
		t.eq(result.get("admission"), number, "same raid admission")
		raid.queue_free()
		await t.get_tree().process_frame
		await t.get_tree().physics_frame
		if result.is_empty():
			return
		Profile.apply_raid_result(result)
		t.check(Profile.load_save(), "live result saved")
		if outcome == "extracted":
			t.eq(_primary().market_id, serial, "same extracted gun")
			t.eq(_primary().rounds, 13, "no extraction reload")
		else:
			t.check(Profile.loadout.is_empty() and Profile.stash.count_of(ID) == 0, "deployed weapon lost")

## Optional long-running comparison against the existing AR supply budget.
func test_market_supply() -> void:
	if OS.get_environment("LH_MERIDIAN_MARKET") != "1":
		return
	Profile.new_profile()
	Profile.decay = DeCay.eco.start(4512)
	var d := DeCay.d
	d.level = 3
	d.rep = 15
	d.delivered = 7
	var ids := [ID, AROptic.SENTINEL, AROptic.SPECTRE]
	var seen := {}
	var offers := [0, 0, 0]
	var live := [0, 0, 0]
	var consigned := [0, 0, 0]
	for hour in 15000:
		DeCay.step()
		var present := [false, false, false]
		for lot in d.book.values():
			var i := ids.find(lot.s.id)
			if i < 0 or lot.kind == "order":
				continue
			present[i] = true
			if not seen.has(lot.key):
				seen[lot.key] = true
				offers[i] += 1
				consigned[i] += int(lot.get("consigned", false))
		for i in ids.size():
			live[i] += int(present[i])
	print("Meridian, Sentinel, Spectre over 15000 h, offers ", offers, ", consignments ", consigned, ", live hours ", live)
	t.check(live[0] < 7500 and live[0] > live[1] and live[0] > live[2], "occasional and more obtainable than AR models")
	t.check(live[1] > 0 and live[1] < 750 and live[2] > 0 and live[2] < 225, "preserve optic supply budgets")
