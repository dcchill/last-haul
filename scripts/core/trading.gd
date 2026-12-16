class_name Trading
extends RefCounted
## Shared settlement catalog and synchronous stash transactions.

const VENDORS := {
	"Holt — Quartermaster": ["pistol_p9", "smg_hornet", "smg_vektor_m45", "shotgun_farmhand", "rifle_rem700", "rifle_ak47", "rifle_m4_carbine", "rifle_mcx", "rifle_m16_service", "ammo_9mm", "ammo_45", "ammo_12buck", "ammo_12slug", "ammo_762", "ammo_762x39", "ammo_762x39_ap", "ammo_762x39_sp", "ammo_556_nato", "ammo_556_nato_ap", "ammo_556_nato_sp",
		"part_barrel_145", "part_barrel_145_no_sight", "part_barrel_20", "part_handguard_m4", "part_handguard_m16", "part_handguard_ris", "part_handguard_slim", "part_stock_m4", "part_stock_m16",
		"part_carry_handle", "part_flip_sights", "part_red_dot_micro", "part_scope_6x", "part_scope_1_4x", "part_holo_compact", "part_laser_sight", "part_bipod", "part_grip_angled", "part_grip_vertical", "part_hand_stop", "part_weapon_light", "part_suppressor",
		"part_ak_zenit_liderhg", "part_ak_zenit_pt1", "part_ak_zenit_rk3a", "part_ak_zenit_b13",
		"part_ak_zenit_npn2", "part_ak_zenit_rl1", "part_ak_zenit_rp5",
		"part_magnifier_3x", "part_magnifier_compact",
		"part_afg_futuristic", "part_afg_gwh", "part_afg_hera",
		"part_afg_jrc3", "part_afg_keymod",
		"part_vfg_minimal", "part_vfg_freeman",
		"part_vfg_heretic", "part_vfg_ridged", "part_vfg_rvg", "part_vfg_bcm",
		"armor_soft", "armor_plate", "helmet_steel", "helmet_ballistic", "rig_chest", "bag_sling", "bag_hiker", "bag_frame", "ind_fuse",
		"fot_storage1", "fot_positioning1", "fot_communications1", "fot_interface1",
		"maint_lube_general", "maint_lube_cold", "maint_clean", "maint_desiccant", "maint_warmer"],
	"Doc Varga — Medic": ["med_bandage", "med_kit", "treat_suppressant", "treat_stabilizer", "treat_catalyst", "treat_serum"],
	"Marta — Outfitter": ["cloth_vent_shirt", "cloth_thermal", "cloth_fleece", "cloth_rainshell", "cloth_parka", "cloth_hazmat", "cloth_beanie", "cloth_sunhat", "cloth_gloves",
		"food_ration", "food_canned", "drink_water", "drink_electrolyte", "drink_thermos",
		"case_improvised", "case_med", "case_weapon", "case_cooler",
		"book_survival_1", "book_fieldcraft_1", "book_scavenging_1", "book_maintenance_1", "book_medicine_1"],
}
const BUY_QTY := {"ammo_9mm": 30, "ammo_45": 30, "ammo_12buck": 10, "ammo_12slug": 10, "ammo_762": 20, "ammo_762x39": 30, "ammo_762x39_ap": 30, "ammo_762x39_sp": 30, "ammo_556_nato": 30, "ammo_556_nato_ap": 30, "ammo_556_nato_sp": 30, "med_bandage": 2}

const SHOPS := {
	"Materials": "Materials", "ArmsDealer": "Arms Dealer", "RandomGoods": "Random Goods",
	"FoodWest": "Food / Supplies", "Gunsmith": "Gunsmith", "FoodEast": "Food / Provisions",
	"ApparelArmor": "Apparel / Armor", "Medical": "Medical",
}

static func stock(shop: String) -> Array:
	if not SHOPS.has(shop):
		return []
	if shop == "Materials":
		return ["ind_wire", "ind_cell", "ind_gears", "ind_fuse"]
	var out := []
	for vendor in VENDORS:
		for id in VENDORS[vendor]:
			var cat := ItemDB.category(id)
			var owner := "RandomGoods"
			if cat in ["weapon", "ammo"]:
				owner = "ArmsDealer"
			elif cat in ["weapon_part", "maintenance"] or id.begins_with("part_"):
				owner = "Gunsmith"
			elif cat in ["armor", "helmet", "rig", "backpack", "clothing"]:
				owner = "ApparelArmor"
			elif id.begins_with("med_") or id.begins_with("treat_"):
				owner = "Medical"
			elif cat == "industrial":
				owner = "Materials"
			elif cat == "food":
				owner = "FoodEast" if id.begins_with("drink_") else "FoodWest"
			if owner == shop:
				out.append(id)
	return out

static func quantity(id: String) -> int:
	return BUY_QTY.get(id, 1)

static func price(id: String) -> int:
	var cost := ItemDB.buy_price(id) * quantity(id)
	return int(cost * 1.6) if id == "ind_fuse" else cost

static func locked(id: String) -> String:
	if id == "treat_serum" and not Profile.has_discovery("ex7_notes"):
		return "EX-7 Serum needs the pharmacy formula from MedTac Central."
	if id == "treat_catalyst" and Profile.adaptations.is_empty():
		return "HX-2 Catalyst needs an established adaptation."
	return ""

static func buy(shop: String, id: String) -> String:
	if not id in stock(shop):
		return "This shop does not stock that item"
	var why := locked(id)
	if why != "":
		return why
	var cost := price(id)
	if cost < 0 or not Profile.can_afford(cost):
		return "Not enough scrip"
	var stack := ItemStack.create(id, quantity(id))
	if stack.def().has("weapon"):
		var ammo := ItemDB.ammo_ids_for_caliber(stack.def().weapon.caliber)
		if not ammo.is_empty():
			stack.ammo_type = ammo[0]
	if not Profile.store_item(stack):
		return "No room in your inventory or stash for %s" % ItemDB.display_name(id)
	Profile.spend(cost)
	Profile.save()
	return ""

## Packed furniture a shop sells. Buying one grants a placeable entitlement for the bunker,
## not the recipe and not the materials. Definitions live in data/build/buildables.json.
static func furniture(shop: String) -> Array:
	var out := []
	for id in BuildDefs.buildable_ids():
		if String(BuildDefs.buildable(id).get("trader", {}).get("shop", "")) == shop:
			out.append(id)
	return out

static func furniture_price(id: String) -> int:
	return int(BuildDefs.buildable(id).get("trader", {}).get("price", -1))

static func buy_furniture(shop: String, id: String) -> String:
	if not id in furniture(shop):
		return "This shop does not sell that"
	var cost := furniture_price(id)
	if cost < 0 or not Profile.can_afford(cost):
		return "Not enough scrip"
	Profile.spend(cost)
	var r := BuildService.new(Profile).grant_owned(id)
	return "" if r.ok else String(r.reason)

static func sell(stack: ItemStack) -> int:
	if stack == null or not Profile.stash.contains(stack):
		return 0
	var value := int(stack.total_value() * 0.6)
	Profile.stash.remove(stack)
	Profile.earn(value)
	Profile.save()
	return value

static func sell_salvage() -> int:
	var total := 0
	for stack in Profile.stash.stacks():
		var cat := ItemDB.category(stack.id)
		if stack.id != "ind_fuse" and (cat in ["electronics", "industrial", "valuable"] or (cat == "biological" and not ItemDB.has_tag(stack.id, "specimen"))):
			total += sell(stack)
	return total
