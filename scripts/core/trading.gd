class_name Trading
extends RefCounted
## Shared settlement catalog and synchronous stash transactions.

const Optic := preload("res://scripts/inventory/ar_optic.gd")
const VENDORS := {
	"Holt — Quartermaster": [
		"rifle_ak105", "rifle_aks74u", "part_mag_ak105", "part_mag_aks74u", "ammo_545x39",
		"part_ak105_handguard", "part_ak105_railed", "part_ak105_stock", "part_ak105_grip", "part_ak105_brake",
		"part_aks74u_stock", "part_aks74u_grip", "part_aks74u_pbs",
		"smg_ghm9", "part_mag_ghm9", "part_ghm9_can", "rifle_slr", "part_mag_slr", "rifle_as_val",
		"rifle_meridian", "part_mag_meridian", "part_meridian_reflex", "part_meridian_cap",
		"part_mag_as_val", "rifle_vss", "part_mag_vss", "rifle_m200", "part_mag_m200", "rifle_l115a3",
		"part_mag_l115a3", "lmg_m249_field", "part_mag_m249", "part_m249_optic", "part_m249_riser", "part_m249_grip", "part_m249_legs",
		"lmg_m249_para", "part_mag_m249_para", "part_m249_para_optic", "part_m249_para_grip",
		"part_m249_para_legs", "smg_fmg9", "part_fmg_handle", "part_mag_fmg9", "rifle_qbz191", "part_mag_qbz191", "rifle_qbz97",
		"part_mag_qbz97", "part_m249_can", "part_m249_para_can", "part_l115a3_can",
		"part_vss_scope", "part_m200_scope", "part_m200_bipod", "part_l115a3_scope", "part_l115a3_bipod",
		"part_slr_peq15", "part_slr_edc1", "part_slr_peq_edc",
		"part_slr_cqb", "part_slr_skeleton", "part_slr_bcm", "part_slr_abyss",
		"part_slr_angled", "part_vzor4", "part_pmag_black", "part_pmag_white",
		"part_pmag_yellow", "ammo_9x39", "ammo_58x42", "ammo_338", "ammo_408",
		"pistol_p9", "smg_hornet", "smg_vektor_m45", "shotgun_farmhand", "rifle_rem700", "rifle_ak47", "rifle_mcx", "rifle_m16_service", "ammo_9mm", "ammo_45", "ammo_12buck", "ammo_12slug", "ammo_762", "ammo_762x39", "ammo_762x39_ap", "ammo_762x39_sp", "ammo_556_nato", "ammo_556_nato_ap", "ammo_556_nato_sp",
		"part_barrel_145", "part_barrel_145_no_sight", "part_barrel_20", "part_handguard_m4", "part_handguard_m16", "part_stock_m4", "part_stock_m16",
		"part_red_dot_micro", "part_scope_6x", "part_holo_compact", "part_bipod", "part_grip_angled", "part_grip_vertical", "part_hand_stop",
		"part_ak_zenit_liderhg", "part_ak_zenit_pt1", "part_ak_zenit_rk3a", "part_ak_zenit_b13",
		"part_ak_zenit_npn2", "part_ak_zenit_rl1",
		"part_magnifier_3x", "part_magnifier_compact",
		"part_slr_flash_hider", "part_qbz97_flash_hider", "part_slr_sights", "part_qbz191_sights",
		"part_m249_sights", "part_m249_para_sights", "part_m249_magnifier", "part_m249_para_magnifier",
		"part_smg_stock_factory", "part_smg_handguard_factory", "part_smg_muzzle_factory", "part_vektor_stock_factory",
		"part_vektor_handguard_factory", "part_vektor_muzzle_factory", "part_ak_grip_factory", "part_mcx_flash_hider",
		"part_ar_grip_factory", "part_ar_muzzle_factory", "part_galil_grip_factory", "part_galil_muzzle_factory",
		"part_afg_futuristic", "part_afg_gwh", "part_afg_hera",
		"part_afg_jrc3", "part_afg_keymod",
		"part_vfg_minimal", "part_vfg_freeman",
		"part_vfg_heretic", "part_vfg_ridged", "part_vfg_rvg", "part_vfg_bcm",
		"armor_soft", "armor_plate", "helmet_steel", "helmet_ballistic", "rig_chest", "bag_sling", "bag_hiker", "bag_frame", "ind_fuse",
		"fot_storage1", "fot_positioning1", "fot_communications1", "fot_interface1",
		"maint_lube_general", "maint_lube_cold", "maint_clean", "maint_desiccant", "maint_warmer"],
	"Doc Varga — Medic": ["med_bandage", "med_kit", "treat_suppressant", "treat_stabilizer", "treat_catalyst", "treat_serum"],
	"Marta — Outfitter": ["cloth_field_trousers","cloth_lined_trousers","cloth_trail_boots","cloth_insulated_boots",
		"jcc_belt","jcc_zip","jcc_roll","jcc_comms","jcc_visor","jcc_g2","jcc_r4","jcc_r7",
		"helmet_jcc_h7","helmet_jcc_h7e","helmet_jcc_h9","armor_jcc_pc2","armor_jcc_pc3","armor_jcc_pc4","armor_jcc_pc4r",
		"bag_jcc_bp1","bag_jcc_bp2","bag_jcc_bp3","bag_jcc_bp4",
		"cloth_vent_shirt", "cloth_thermal", "cloth_fleece", "cloth_rainshell", "cloth_parka", "cloth_hazmat", "cloth_beanie", "cloth_sunhat", "cloth_gloves",
		"food_ration", "food_canned", "drink_water", "drink_electrolyte", "drink_thermos",
		"case_improvised", "case_med", "case_weapon", "case_cooler",
		"book_survival_1", "book_fieldcraft_1", "book_scavenging_1", "book_maintenance_1", "book_medicine_1"],
}
const BUY_QTY := {"ammo_545x39": 30, "ammo_9x39": 20, "ammo_58x42": 30, "ammo_338": 10, "ammo_408": 7,
	"ammo_9mm": 30, "ammo_45": 30, "ammo_12buck": 10, "ammo_12slug": 10, "ammo_762": 20, "ammo_762x39": 30, "ammo_762x39_ap": 30, "ammo_762x39_sp": 30, "ammo_556_nato": 30, "ammo_556_nato_ap": 30, "ammo_556_nato_sp": 30, "med_bandage": 2}
const GUNSMITH_SURCHARGE := 1.5

const SHOPS := {
	"Materials": "Materials", "ArmsDealer": "Arms Dealer", "RandomGoods": "Random Goods",
	"FoodWest": "Food / Supplies", "Gunsmith": "Gunsmith", "FoodEast": "Food / Provisions",
	"ApparelArmor": "Apparel / Armor", "Medical": "Medical",
}

static func stock(shop: String) -> Array:
	if not SHOPS.has(shop):
		return []
	if shop == "Materials":
		return ["tool_vehicle", "ind_wire", "ind_cell", "ind_gears", "ind_fuse"]
	var out := []
	for vendor in VENDORS:
		for id in VENDORS[vendor]:
			if Optic.is_ar(id):
				continue
			var cat := ItemDB.category(id)
			var owner := "RandomGoods"
			if cat in ["weapon", "ammo"]:
				owner = "ArmsDealer"
			elif cat in ["weapon_part", "maintenance"] or id.begins_with("part_"):
				owner = "Gunsmith"
			elif id == "jcc_r7" or cat in ["gear_module", "armor", "helmet", "rig", "backpack", "clothing"]:
				owner = "ApparelArmor"
			elif id.begins_with("med_") or id.begins_with("treat_"):
				owner = "Medical"
			elif cat == "industrial":
				owner = "Materials"
			elif cat == "food":
				owner = "FoodEast" if id.begins_with("drink_") else "FoodWest"
			if owner == shop:
				out.append(id)
	if shop == "ArmsDealer" and ItemDB.has(ItemDB.AR15.ID):
		out.append(ItemDB.AR15.ID)
	if shop == "Gunsmith":
		for id in ItemDB.items:
			if ItemDB.items[id].has("part") and id not in out and not Optic.is_ar(id):
				out.append(id)
	return out

static func quantity(id: String) -> int:
	return BUY_QTY.get(id, 1)

static func priority_desk(id: String) -> String:
	if id in ["ind_wire","ind_cell","ind_gears","ind_fuse"]:
		return "West"
	if id in ["drink_water","drink_electrolyte","drink_thermos"]:
		return "East"
	if id in ["med_bandage","med_kit"]:
		return "Central"
	return ""

static func price(id: String) -> int:
	var cost := ItemDB.buy_price(id) * quantity(id)
	if not Profile.decay.is_empty() and DeCay.allowed():
		var factor: float = Profile.decay.pressure.get("0"+ItemDB.category(id),1.0)
		cost = roundi(cost*clampf(lerpf(1,factor,0.18),0.94,1.14))
	if ItemDB.get_def(id).has("part") and DeCay.part_offer(id, []).is_empty():
		cost = ceili(cost * GUNSMITH_SURCHARGE)
	if id=="ind_fuse":
		cost = int(cost*1.6)
	var desk := priority_desk(id)
	if desk!="" and Profile.Career.priority(Profile.career,desk):
		cost = maxi(ceili(cost*.92),ItemDB.sell_price(id)*quantity(id))
	return cost

static func locked(id: String) -> String:
	var runs := int({"armor_jcc_pc4r":5,"helmet_jcc_h9":3,"bag_jcc_bp4":3,"armor_jcc_pc4":3,
		"armor_jcc_pc3":1,"jcc_roll":1,"helmet_jcc_h7e":1}.get(id,0))
	if runs > int(Profile.stats.get("extracts",0)):
		return "Recovery stock opens after %d successful extractions." % runs
	if id == "treat_serum" and not Profile.has_discovery("ex7_notes"):
		return "EX-7 Serum needs the pharmacy formula from MedTac Central."
	if id == "treat_catalyst" and Profile.adaptations.is_empty():
		return "HX-2 Catalyst needs an established adaptation."
	return ""

static func buy(shop: String, id: String, quoted_price := -1) -> String:
	if not id in stock(shop):
		return "This shop does not stock that item"
	var why := locked(id)
	if why != "":
		return why
	var cost := price(id)
	if quoted_price >= 0 and cost > quoted_price:
		return "Price changed. Check the updated price."
	if cost < 0 or not Profile.can_afford(cost):
		return "Not enough scrip"
	var stack := ItemStack.create(id, quantity(id))
	preload("res://scripts/inventory/service_record.gd").received(stack, "vendor")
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

static func sale_value(stack: ItemStack) -> int:
	return int(stack.total_value() * 0.6)

static func sell(stack: ItemStack) -> int:
	if stack == null or not Profile.stash.contains(stack):
		return 0
	var value := sale_value(stack)
	Profile.stash.remove(stack)
	DeCay.wholesale(stack,value)
	Profile.earn(value)
	Profile.save()
	return value

static func salvage() -> Array[ItemStack]:
	var eligible: Array[ItemStack] = []
	for stack in Profile.stash.stacks():
		var cat := ItemDB.category(stack.id)
		if stack.id != "ind_fuse" and (cat in ["electronics", "industrial", "valuable"] or (cat == "biological" and not ItemDB.has_tag(stack.id, "specimen"))):
			eligible.append(stack)
	return eligible

static func sell_salvage() -> int:
	var total := 0
	for stack in salvage():
		total += sell(stack)
	return total
