extends RefCounted
var t

func test_catalog_and_prices() -> void:
	Profile.new_profile()
	var seen := {}
	for shop in Trading.SHOPS:
		var stock := Trading.stock(shop)
		t.check(not stock.is_empty(), shop + " has stock")
		for id in stock:
			t.check(not ItemDB.get_def(id).is_empty(), id + " exists")
			t.check(not seen.has(id), id + " belongs to one shop")
			seen[id] = shop
	for vendor in Trading.VENDORS:
		for id in Trading.VENDORS[vendor]:
			t.check(seen.has(id), id + " remains available")
	for pair in [["pistol_p9", "ArmsDealer"], ["part_red_dot_micro", "Gunsmith"], ["maint_clean", "Gunsmith"], ["armor_soft", "ApparelArmor"], ["med_kit", "Medical"], ["case_med", "RandomGoods"], ["food_canned", "FoodWest"], ["drink_water", "FoodEast"], ["ind_wire", "Materials"]]:
		t.eq(seen[pair[0]], pair[1], "specialist category")
	t.eq(Trading.quantity("ammo_45"), 30, "ammo bundle")
	t.eq(Trading.quantity("med_bandage"), 2, "bandage bundle")
	t.eq(Trading.price("ammo_45"), ItemDB.buy_price("ammo_45") * 30, "bundle price")
	t.eq(Trading.price("ind_fuse"), int(ItemDB.buy_price("ind_fuse") * 1.6), "fuse surcharge")

func test_gunsmith_part_availability() -> void:
	Profile.new_profile()
	var smith = preload("res://scripts/gunsmith/order.gd")
	var offers: Dictionary = smith.offers()
	for id in ItemDB.items:
		if id in ["part_ar_sentinel", "part_ar_spectre"]:
			t.check(not offers.has(id), id + " has no counter stock")
		elif ItemDB.items[id].has("part"):
			t.check(offers.has(id), id + " can be bought through the Gunsmith")

	var id := "part_scope_nv"
	var base := ItemDB.buy_price(id)
	var cost := Trading.price(id)
	t.check(cost > base, "premium without a relay")
	Profile.currency = cost + 1000
	t.eq(Trading.buy("Gunsmith", id), "", "buy a part outside the old catalog")
	t.eq(Profile.currency, 1000, "charged the premium")
	Profile.bunker.instances.pc = {"def":"personal_computer", "phase":"completed", "upgrade":{}}
	Profile.decay = DeCay.eco.start(421)
	Profile.decay.book.clear()
	var part := ItemStack.create(id)
	var seller: String = Profile.decay.people.keys().front()
	var listing := DeCay.eco.offer(seller, part.to_dict(), 1, base, "sale", 24)
	t.eq(Trading.price(id), cost, "inaccessible listing retains the premium")
	listing.r = 0
	t.eq(Trading.price(id), base, "accessible listing removes the premium")
	t.eq(smith.offers()[id].price, base, "bench quotes match the storefront")
	Profile.decay.book.erase(listing.key)
	t.eq(Trading.price(id), cost, "premium returns when the listing sells")
	t.check(Trading.buy("Gunsmith", id, base) != "", "stale lower price cannot authorize the higher debit")
	t.eq(Profile.currency, 1000, "stale quote does not spend")

func test_rejections_do_not_mutate_profile() -> void:
	Profile.new_profile()
	var before := JSON.stringify(Profile.to_dict())
	for pair in [["invalid", "med_kit"], ["FoodWest", "pistol_p9"], ["Medical", "treat_serum"], ["Medical", "treat_catalyst"]]:
		t.check(Trading.buy(pair[0], pair[1]) != "", "invalid or locked trade rejected")
		t.eq(JSON.stringify(Profile.to_dict()), before, "rejection changes nothing")
	Profile.currency = 0
	before = JSON.stringify(Profile.to_dict())
	t.check(Trading.buy("Medical", "med_kit") != "", "insufficient funds")
	t.eq(JSON.stringify(Profile.to_dict()), before, "no free goods")
	Profile.currency = 10000
	Profile.stash = InvGrid.new(1, 1)
	Profile.loadout = Loadout.new()
	Profile.loadout.pockets = InvGrid.new(1, 1)
	var carried := ItemStack.create("ammo_45")
	carried.count = carried.max_stack() - 1
	Profile.loadout.pockets.add_auto(carried)
	var ammo := ItemStack.create("ammo_45")
	ammo.count = ammo.max_stack() - 1
	Profile.stash.add_auto(ammo)
	before = JSON.stringify(Profile.to_dict())
	t.check(Trading.buy("ArmsDealer", "ammo_45") != "", "partial merge without remainder space rejected")
	t.eq(JSON.stringify(Profile.to_dict()), before, "no partial merge or charge")
	t.check(Trading.buy("Medical", "med_kit") != "", "full stash rejected")

func test_buy_sell_and_persistence() -> void:
	Profile.new_profile()
	Profile.currency = 10000
	var money := Profile.currency
	var count := Profile.loadout.count_item("ammo_45")
	t.eq(Trading.buy("ArmsDealer", "ammo_45"), "", "buy ammo")
	t.eq(Profile.loadout.count_item("ammo_45"), count + 30, "full bundle delivered to carried inventory")
	t.eq(Profile.currency, money - Trading.price("ammo_45"), "correct debit")
	Profile.discoveries.append("ex7_notes")
	Profile.adaptations = ["overdrive"]
	t.eq(Trading.locked("treat_serum"), "", "formula unlocks serum")
	t.eq(Trading.locked("treat_catalyst"), "", "adaptation unlocks catalyst")
	var valuable := ItemStack.create("val_shard")
	Profile.stash.add_auto(valuable)
	var value := int(valuable.total_value() * 0.6)
	money = Profile.currency
	t.eq(Trading.sell(valuable), value, "sale pays 60 percent")
	t.eq(Trading.sell(valuable), 0, "duplicate sale refused")
	t.eq(Profile.currency, money + value, "paid once")
	money = Profile.currency
	count = Profile.loadout.count_item("ammo_45")
	Profile.new_profile()
	t.check(Profile.load_save(), "reload successful")
	t.eq(Profile.currency, money, "money persisted")
	t.eq(Profile.loadout.count_item("ammo_45"), count, "carried purchase persisted")

func test_merging_and_salvage_exclusions() -> void:
	Profile.new_profile()
	Profile.currency = 10000
	Profile.stash = InvGrid.new(1, 1)
	var ammo := ItemStack.create("ammo_45")
	ammo.count = ammo.max_stack() - 30
	Profile.stash.add_auto(ammo)
	Profile.loadout = Loadout.new()
	Profile.loadout.pockets = InvGrid.new(1, 1)
	var carried := ItemStack.create("ammo_45")
	carried.count = carried.max_stack()
	Profile.loadout.pockets.add_auto(carried)
	t.eq(Trading.buy("ArmsDealer", "ammo_45"), "", "purchase fits existing stack")
	t.eq(ammo.count, ammo.max_stack(), "stack filled")
	Profile.new_profile()
	Profile.stash.add_auto(ItemStack.create("ind_fuse"))
	Profile.stash.add_auto(ItemStack.create("elec_board"))
	var fuses := Profile.stash.count_of("ind_fuse")
	for id in ItemDB.items:
		if ItemDB.has_tag(id, "specimen"):
			Profile.stash.add_auto(ItemStack.create(id))
	var specimens := {}
	for stack in Profile.stash.stacks():
		if ItemDB.has_tag(stack.id, "specimen"):
			specimens[stack.id] = Profile.stash.count_of(stack.id)
	t.check(Trading.sell_salvage() > 0, "salvage sold")
	t.eq(Profile.stash.count_of("ind_fuse"), fuses, "fuses retained")
	for id in specimens:
		t.eq(Profile.stash.count_of(id), specimens[id], "specimen retained")
	t.eq(Profile.stash.count_of("elec_board"), 0, "electronics sold")

func test_purchase_splits_overflow_and_works_with_full_stash() -> void:
	Profile.new_profile()
	Profile.currency = 10000
	Profile.loadout = Loadout.new()
	Profile.loadout.pockets = InvGrid.new(1, 1)
	Profile.stash = InvGrid.new(1, 1)
	var carried := ItemStack.create("ammo_45")
	carried.count = carried.max_stack() - 5
	Profile.loadout.pockets.add_auto(carried)
	var stored := ItemStack.create("ammo_45")
	stored.count = stored.max_stack() - 25
	Profile.stash.add_auto(stored)
	var money := Profile.currency
	t.eq(Trading.buy("ArmsDealer", "ammo_45"), "", "bundle split between carried and stash")
	t.eq(carried.count, carried.max_stack(), "carried space filled first")
	t.eq(stored.count, stored.max_stack(), "only overflow goes to stash")
	t.eq(Profile.currency, money - Trading.price("ammo_45"), "split bundle charged once")
	Profile.loadout.pockets = InvGrid.new(2, 1)
	money = Profile.currency
	t.eq(Trading.buy("ArmsDealer", "ammo_45"), "", "full stash does not block carried purchase")
	t.eq(Profile.loadout.count_item("ammo_45"), 30, "purchase delivered entirely to inventory")
	t.eq(Profile.currency, money - Trading.price("ammo_45"), "carried purchase charged once")
