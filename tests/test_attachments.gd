extends RefCounted
## The attachment catalog: its numbers, how they stack, what fits where, conditional effects,
## wear, saving and migration.

var t

func test_loose_art_merge_preserves_lod_indices() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.ONE])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2, 2,1,3])
	var material := StandardMaterial3D.new()
	var root := Node3D.new()
	for i in 2:
		var mesh := ArrayMesh.new()
		var lods := {0.002: PackedInt32Array([0,1,3])} if i == 1 else {}
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		mesh.surface_set_material(0,material)
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.position.x = 3.0*i
		root.add_child(instance)
	WeaponModels._merge(root,"test_lod_merge")
	var merged: ArrayMesh = root.get_child(0).mesh
	t.eq(merged.get_surface_count(),1,"one draw surface per shared material")
	t.eq(merged.surface_get_array_index_len(0),12,"full detail is intact")
	var levels: Array = merged.get("_surfaces")[0].get("lods",[])
	t.eq(levels.size(),2,"one reduced level")
	if levels.size() == 2:
		var bytes: PackedByteArray = levels[1]
		var indices := []
		for i in range(0,bytes.size(),2):
			indices.append(bytes.decode_u16(i))
		t.eq(indices, [0,1,2,2,1,3,4,5,7], "unreduced first surface and rebased second surface")
	WeaponModels._merged.erase("test_lod_merge")
	root.free()

const GUNS := ["lmg_m249_field", "lmg_m249_para", "rifle_as_val", "rifle_l115a3", "rifle_m200", "rifle_qbz191", "rifle_qbz97", "rifle_slr", "rifle_meridian", "rifle_vss", "smg_fmg9", "smg_ghm9",
	"rifle_ak105", "rifle_aks74u", "rifle_ak47", "rifle_mcx", "rifle_m16_service", "smg_vektor_m45", "smg_hornet", "rifle_galil",
	"rifle_rem700", "rifle_parallax", "shotgun_farmhand", "pistol_p9"]

## The brief's balance catalog, typed here independently of the generator.
const BRIEF := {
	"mag_meridian": {}, "meridian_reflex": {}, "meridian_cap": {},
	"slr_peq15": {"erg": -2},
	"slr_edc1": {"erg": -2},
	"slr_peq_edc": {"erg": -4},
	"slr_cqb": {"erg": 3},
	"slr_skeleton": {"erg": 2},
	"slr_bcm": {"vr": -7, "hr": -2},
	"slr_abyss": {"ns": -40, "erg": -6, "heat": 12},

	"slr_flash_hider": {}, "qbz97_flash_hider": {}, "slr_sights": {}, "qbz191_sights": {},
	"m249_riser": {}, "m249_sights": {}, "m249_para_sights": {}, "m249_magnifier": {}, "m249_para_magnifier": {},
	"smg_stock_factory": {}, "smg_handguard_factory": {}, "smg_muzzle_factory": {}, "vektor_stock_factory": {},
	"vektor_handguard_factory": {}, "vektor_muzzle_factory": {}, "ak_grip_factory": {}, "ak_muzzle_factory": {}, "mcx_flash_hider": {},
	"ar_grip_factory": {}, "ar_muzzle_factory": {}, "galil_grip_factory": {}, "galil_muzzle_factory": {},
	"mag_ak105": {}, "ak105_stock": {}, "ak105_grip": {}, "ak105_brake": {},
	"ak105_handguard": {}, "ak105_railed": {},
	"mag_aks74u": {}, "aks74u_stock": {"erg": 2}, "aks74u_grip": {"erg": 1},
	"aks74u_pbs": {"ns": -40, "erg": -5, "heat": 12},
	"mag_ghm9": {},
	"ghm9_can": {"ns": -42, "erg": -3, "heat": 10},
	"mag_slr": {},
	"mag_as_val": {},
	"mag_vss": {},
	"mag_m200": {},
	"mag_l115a3": {},
	"mag_m249": {},
	"m249_optic": {"erg": -6},
	"m249_grip": {"vr": -8},
	"m249_legs": {"erg": -5},
	"mag_m249_para": {},
	"m249_para_optic": {"erg": -6},
	"m249_para_grip": {"vr": -8},
	"m249_para_legs": {"erg": -5},
	"mag_fmg9": {},
	"mag_qbz191": {},
	"mag_qbz97": {},
	"m249_can": {"ns": -40, "erg": -5, "heat": 12},
	"m249_para_can": {"ns": -40, "erg": -5, "heat": 12},
	"l115a3_can": {"ns": -40, "erg": -5, "heat": 12},
	"vss_scope": {"erg": -7},
	"m200_scope": {"erg": -7},
	"m200_bipod": {"erg": -5},
	"l115a3_scope": {"erg": -7},
	"l115a3_bipod": {},
	"fmg_handle": {},
	"slr_angled": {"vr": -6, "erg": 3},
	"vzor4": {"erg": -1},
	"pmag_black": {},
	"pmag_white": {},
	"pmag_yellow": {},
	"ar_sentinel": {"erg": -3}, "ar_spectre": {"erg": -6},
	"holo_compact": {"erg": -1},
	"magnifier_3x": {"erg": -4},
	"magnifier_compact": {"erg": -4},
	"afg_futuristic": {"hr": -5, "erg": 4},
	"afg_gwh": {"hr": -5, "erg": 4},
	"afg_hera": {"hr": -5, "erg": 4},
	"afg_jrc3": {"hr": -5, "erg": 4},
	"afg_keymod": {"hr": -5, "erg": 4},
	"vfg_minimal": {"vr": -7, "hr": -2},
	"vfg_freeman": {"vr": -7, "hr": -2},
	"vfg_heretic": {"vr": -7, "hr": -2},
	"vfg_ridged": {"vr": -7, "hr": -2},
	"vfg_rvg": {"vr": -7, "hr": -2},
	"vfg_bcm": {"vr": -7, "hr": -2},
	"ak_zenit_liderhg": {}, "ak_zenit_pt1": {}, "ak_zenit_rk3a": {}, "ak_zenit_b13": {},
	"ak_zenit_npn2": {}, "ak_zenit_rl1": {},
	"ak_handguard_wood": {},
	"ak_stock_wood": {},
	"ak_stock_skeleton": {"erg": 8, "vr": 5, "sw": 3},
	"red_dot_micro": {"erg": 3}, "prism_3x": {"erg": -4}, "combat_4x": {"erg": -6},
	"scope_nv": {"erg": -10, "sd": 5},
	"scope_thermal_exp": {"erg": -12, "sd": 6},
	"flash_hider": {"flash": -40},
	"muzzle_brake": {"vr": -12, "hr": -6, "ns": 15, "erg": -4},

	"grip_stubby": {"vr": -4, "erg": 3}, "grip_skeleton": {"hr": -4, "erg": 5},
	"rail_covers": {"erg": 1, "heat_penalty": -5},

	"vektor_stock_compact": {"erg": 6, "vr": 4}, "vektor_stock_skeleton": {"erg": 9, "sw": 5},
	"vektor_stock_reinforced": {"vr": -7, "hr": -5, "erg": -4}, "vektor_handguard_compact": {"erg": 5, "stb": -3},
	"vektor_handguard_long": {"vr": -4, "hr": -4, "erg": -3},
	"smg_stock_skeleton": {"erg": 7, "vr": 4}, "smg_stock_tactical": {"vr": -5, "hr": -4, "erg": 1},
	"smg_handguard_short": {"erg": 5, "hr": -2}, "smg_handguard_long": {"vr": -4, "hr": -5, "erg": -4},
	"galil_grip_ergo": {"erg": 5, "hr": -2},
	"bolt_stock_wood": {}, "bolt_stock_polymer": {"erg": 5, "sd": -4, "sw": 3},
	"bolt_chassis_precision": {"sw": -18, "stb": 10, "erg": -10}, "bolt_chassis_skeleton": {"erg": 10, "sd": -12, "sw": 5},
	"cheek_rest": {"sw": -6, "stb": 3},
	"px_thermal": {"erg": -4}, "px_stabilizer": {}, "px_stock": {"erg": 8, "sd": -10},
	"scope_6x": {"erg": -9, "sd": 4},
	"bipod": {"erg": -5}, "grip_angled": {"hr": -5, "erg": 4},
	"grip_vertical": {"vr": -7, "hr": -2}, "galil_grip_vertical": {"vr": -6, "hr": -3}, "hand_stop": {"erg": 5, "hr": -2},
	"barrel_145": {}, "barrel_145_no_sight": {}, "barrel_20": {"erg": -8, "range": 12, "sw": -4}, "galil_barrel_long": {},
	"handguard_m4": {}, "handguard_m16": {},
	"galil_handguard_classic": {}, "galil_handguard_modern": {"hr": -4, "erg": 2},
	"stock_m4": {}, "stock_m16": {}, "galil_stock_folding": {}, "galil_stock_modern": {"vr": -5, "hr": -3, "erg": 3},
}

func _parts() -> Array:
	return ItemDB.items.keys().filter(func(id): return ItemDB.get_def(id).has("part"))

func _part(id: String) -> ItemStack:
	return ItemStack.create("part_" + id)

func _fit(s: ItemStack, id: String, g: InvGrid) -> String:
	var p := _part(id)
	g.add_auto(p)
	var why := WeaponParts.fit(s, p, [g])
	if why != "":
		g.remove(p)
	return why

func _gun(id: String, extra := []) -> ItemStack:
	var s := ItemStack.create(id)
	var g := InvGrid.new(20, 20)
	for part in extra:
		t.eq(_fit(s, part, g), "", "%s takes %s" % [id, part])
	return s

func test_zenit_set_survives_save() -> void:
	var pieces := {"handguard": "ak_zenit_liderhg", "stock": "ak_zenit_pt1", "grip": "ak_zenit_rk3a",
		"mount": "ak_zenit_b13", "cover": "ak_zenit_npn2", "under": "ak_zenit_rl1"}
	var stock := Trading.stock("Gunsmith")
	var s := _gun("rifle_ak47", pieces.values())
	var back := ItemStack.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	var model := WeaponModels.build_stack(back)
	t.eq(model.get_meta("real"), "akm_zntc2.fbx", "matching set uses the supplied artwork")
	t.eq(model.find_children("*", "MeshInstance3D", true, false).size(), 11, "all retained source groups including the separated cap visible once")
	model.free()
	var g := InvGrid.new(10, 10)
	var slots := pieces.keys()
	slots.reverse()
	for slot in slots:
		var id: String = "part_" + pieces[slot]
		t.check(id in stock, "piece is available")
		t.eq(back.parts[slot].id, id, "saved piece in " + slot)
		t.eq(WeaponParts.remove(back, slot, [g]), "", "removable " + slot)

func test_catalog_matches_the_brief() -> void:
	t.eq(_parts().size(), BRIEF.size(), "the balance table covers every attachment")
	for key in BRIEF:
		var id: String = "part_" + key
		if not ItemDB.has(id):
			t.check(false, "%s exists" % id)
			continue
		var mods: Dictionary = ItemDB.get_def(id).part.mods
		var same: bool = mods.size() == BRIEF[key].size()
		for stat in BRIEF[key]:
			same = same and is_equal_approx(float(mods.get(stat, 0.0)), float(BRIEF[key][stat]))
		t.check(same, "%s modifiers are the brief's (got %s)" % [id, str(mods)])

func test_definitions_are_sound() -> void:
	var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/weapons/attachments/manifest.json"))
	var used := {}
	var rarities := {}
	for id in _parts():
		var d: Dictionary = ItemDB.get_def(id)
		var p: Dictionary = d.part
		rarities[d.rarity] = true
		t.check(p.slot in WeaponParts.ORDER, "%s has a real slot" % id)
		t.check(ItemDB.RARITY_COLOR.has(d.rarity), "%s has a known rarity" % id)
		t.check(float(d.weight) > 0.0 and int(d.value) > 0 and String(d.desc) != "", "%s is a complete item" % id)
		for stat in p.mods:
			t.check(stat in WeaponStats.ids(), "%s modifies a known stat (%s)" % [id, stat])
		for list in p.get("needs", {}).values():
			for other in list:
				t.check(ItemDB.has(other), "%s needs a real part" % id)
		var m := WeaponModels.build_part(String(p.get("set", p.platform)), String(p.model))
		t.check(m.get_child_count() > 0, "%s has a model" % id)
		m.free()
		t.check(ResourceLoader.exists("res://assets/ui/items/%s.png" % d.get("icon", id)), "%s has an inventory icon" % id)
		if p.has("library"):
			t.eq(p.model, p.library, "catalog model matches library")
			t.check(not used.has(p.library), "unique model for %s" % id)
			used[p.library] = true
	var available := {}
	for row in manifest:
		available[row.id] = true
	var supplied := used.keys().filter(func(key): return not available.has(key))
	t.eq(supplied.size(), 22, "all supplied models are used")

func test_stacking_and_limits() -> void:
	var three := {}
	for i in 3:
		WeaponStats._multiply(three, {"vr": -10})
	t.check(is_equal_approx(float(three.vr), 0.729), "three -10%% make -27.1%%")
	var wild := {"vr": 0.2, "erg": 2.0, "sw": 0.1, "ns": 0.0, "hfs": 0.5, "sd": 0.2, "stb": 3.0, "hr": 0.1, "heat": 4.0}
	WeaponStats._limit(wild, func(stat): return WeaponStats.config().stats[stat].get("limit", 0.0))
	for pair in [["vr", 0.65], ["erg", 1.3], ["sw", 0.6], ["ns", 0.4], ["hfs", 0.75], ["sd", 0.75], ["stb", 1.3], ["hr", 0.65], ["heat", 4.0]]:
		t.check(is_equal_approx(float(wild[pair[0]]), pair[1]), "%s limit (%s)" % pair)
	var a := _gun("rifle_ak47", ["ak_zenit_liderhg", "ak_stock_skeleton", "ak_zenit_rk3a", "grip_vertical"])
	var m := WeaponStats.passive(a.parts)
	t.check(is_equal_approx(float(m.sw), 1.03), "sway multiplies")
	t.check(is_equal_approx(float(m.erg), 1.08), "ergonomics multiplies")

func test_order_and_restoration() -> void:
	var one := _gun("rifle_ak47", ["ak_zenit_liderhg", "ak_zenit_b13", "prism_3x", "ak_zenit_rk3a", "grip_stubby", "muzzle_brake"])
	var two := _gun("rifle_ak47", ["muzzle_brake", "ak_zenit_rk3a", "ak_zenit_b13", "ak_zenit_liderhg", "grip_stubby", "prism_3x"])
	var w1 := WeaponParts.effective(one)
	var w2 := WeaponParts.effective(two)
	t.check(w1 == w2, "installation order does not matter")
	for id in GUNS:
		var s := ItemStack.create(id)
		var factory := WeaponParts.effective(s).duplicate()
		var base: Dictionary = ItemDB.weapon(id).duplicate(true)
		var g := InvGrid.new(30, 30)
		# Put something in each open slot, then take everything optional off again.
		for pass_i in 2:
			for key in BRIEF:
				var part := _part(key)
				if WeaponParts.part_of(part).slot in WeaponParts.slots(s) and not s.parts.has(WeaponParts.part_of(part).slot):
					g.add_auto(part)
					if WeaponParts.fit(s, part, [g]) != "":
						g.remove(part)
		for round_i in 3:
			for slot in WeaponParts.ORDER:
				if s.parts.has(slot) and not WeaponParts.factory(id).has(slot):
					WeaponParts.remove(s, slot, [g])
		for slot in WeaponParts.factory(id):
			var want: String = WeaponParts.factory(id)[slot]
			if not s.parts.has(slot) or s.parts[slot].id != want:
				var original := ItemStack.create(want)
				g.add_auto(original)
				WeaponParts.fit(s, original, [g])
		t.check(WeaponParts.effective(s) == factory, "%s returns to its factory numbers" % id)
		t.check(ItemDB.weapon(id) == base, "%s definition is untouched" % id)

func test_ak_gating_and_cascade() -> void:
	var s := ItemStack.create("rifle_ak47")
	var g := InvGrid.new(20, 20)
	t.check(_fit(s, "red_dot_micro", g) != "", "no optic without a mount")
	t.check(_fit(s, "grip_vertical", g) != "", "no grip on a wooden handguard")
	t.eq(_fit(s, "ak_zenit_b13", g), "", "the Zenit mount goes on")
	t.eq(_fit(s, "red_dot_micro", g), "", "and carries a sight")
	t.eq(_fit(s, "ak_zenit_liderhg", g), "", "tactical handguard swaps in")
	t.check(g.stacks().any(func(p): return p.id == "part_ak_handguard_wood"), "the wood goes to the bag")
	t.eq(_fit(s, "grip_vertical", g), "", "grip goes on the rail")
	t.eq(_fit(s, "rail_covers", g), "", "covers go on the rail")
	t.eq(_fit(s, "ak_zenit_pt1", g), "", "stock change keeps rail accessories")
	t.check(s.parts.has("under") and s.parts.has("cover"), "grip and covers stayed")
	t.eq(WeaponParts.remove(s, "handguard", [g]), "", "handguard comes off")
	t.check(not s.parts.has("under") and not s.parts.has("cover"), "nothing is left floating")
	t.eq(WeaponParts.remove(s, "mount", [g]), "", "mount comes off")
	t.check(not s.parts.has("optic"), "with its sight")

func test_a_full_bag_changes_nothing() -> void:
	var s := _gun("rifle_ak47", ["ak_zenit_liderhg", "grip_vertical"])
	var tiny := InvGrid.new(2, 1)
	var before := WeaponParts.signature(s)
	t.check(WeaponParts.remove(s, "handguard", [tiny]) != "", "no room for handguard and grip")
	t.eq(WeaponParts.signature(s), before, "the weapon is unchanged")
	t.check(tiny.is_empty(), "and nothing was half moved")

func test_nothing_is_duplicated() -> void:
	var s := ItemStack.create("rifle_ak47")
	var g := InvGrid.new(20, 20)
	for id in ["ak_zenit_liderhg", "grip_vertical", "ak_zenit_b13", "micro_x"]:
		if ItemDB.has("part_" + id):
			g.add_auto(_part(id))
	var count := func(): return g.stacks().size() + s.parts.size()
	var total: int = count.call()
	for i in 3:
		for p in g.stacks().duplicate():
			if g.contains(p):
				WeaponParts.fit(s, p, [g])
		t.eq(count.call(), total, "fitting only moves parts")
		for slot in ["handguard", "mount"]:
			WeaponParts.remove(s, slot, [g])
		t.eq(count.call(), total, "removing only moves parts")

func test_slr_kit() -> void:
	var gun := _gun("rifle_slr", ["slr_cqb", "slr_skeleton", "slr_bcm", "slr_abyss"])
	var bag := InvGrid.new(10, 10)
	for id in ["slr_peq15", "slr_edc1", "slr_peq_edc"]:
		t.eq(_fit(gun, id, bag), "", id + " fits the SLR")
		var off := WeaponParts.effective(gun)
		var on := WeaponParts.effective(gun, {"laser": true})
		t.check(off.suppressed and off.noise < gun.def().weapon.noise, "ABYSS suppresses shots")
		t.eq(on.spread_hip < off.spread_hip, id != "slr_edc1", "only PEQ provides laser assist")
		for face in ["left", "right"]:
			t.eq(WeaponParts.Rails.move(gun, "side", [face, 0], WeaponParts.signature(gun)), "", face)
			var saved := ItemStack.from_dict(JSON.parse_string(JSON.stringify(gun.to_dict())))
			t.eq(WeaponParts.signature(saved), WeaponParts.signature(gun), "SLR kit survives save")
			var model := WeaponModels.build_stack(saved)
			t.eq(model.has_node("Light"), id != "slr_peq15", "flashlight marker")
			t.eq(model.has_node("Laser"), id != "slr_edc1", "laser marker")
			if id == "slr_peq_edc":
				t.eq(model.get_node("Laser").position.x < 0, face == "left", "PEQ follows selected face")
				t.eq(model.get_node("Light").position.x > 0, face == "left", "lamp on opposite face")
			model.free()

func test_slr_furniture_replacement() -> void:
	var gun := _gun("rifle_slr", ["slr_cqb", "slr_skeleton"])
	var bag := InvGrid.new(10, 10)
	for slot in ["stock", "grip", ""]:
		if slot != "":
			t.eq(WeaponParts.remove(gun, slot, [bag]), "", "restore factory " + slot)
		else:
			t.eq(_fit(gun, "slr_cqb", bag), "", "refit stock")
		var model := WeaponModels.build_stack(gun)
		var surfaces := []
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():
				surfaces.append(mesh.mesh.surface_get_material(i).resource_name)
		t.eq("ButtStock" in surfaces, not gun.parts.has("stock"), "only show factory stock when needed")
		t.eq("Pistol_Grip" in surfaces, not gun.parts.has("grip"), "only show factory grip when needed")
		model.free()

func test_conditional_effects() -> void:
	var empty := _gun("rifle_ak47", ["ak_zenit_liderhg"])
	t.check("side" in WeaponParts.editor_slots(empty), "editor retains side rail")
	t.eq(WeaponParts.compatible_ids(empty,"side"), [], "no side equipment available")
	t.eq(WeaponParts.effective(empty, {"laser":true,"ir":true}), WeaponParts.effective(empty), "no bonus from empty rail")
	var pod := _gun("rifle_ak47", ["ak_zenit_liderhg", "bipod"])
	var folded := WeaponParts.effective(pod)
	var down := WeaponParts.effective(pod, {"bipod": true})
	t.check(is_equal_approx(float(down.get("sway", 1.0)), 0.4), "deployed sway passes the passive limit")
	t.check(is_equal_approx(float(down.recoil_v), float(folded.recoil_v) * 0.75), "deployed recoil")
	t.check(not folded.has("sway") or is_equal_approx(float(folded.sway), 1.0), "no deployed bonus while up")
	var px := _gun("rifle_parallax", ["px_stabilizer"])
	var still := WeaponParts.effective(px, {"stabilizer": true})
	t.check(is_equal_approx(float(still.sway), 0.8 * 0.75), "stabiliser sway")
	t.check(is_equal_approx(float(still.recoil_recover), 8.0 * 1.15), "stabiliser stability")
	t.check(is_equal_approx(float(WeaponParts.effective(px).sway), 0.8), "stabiliser off")

func test_factory_suppressors() -> void:
	for id in ["smg_ghm9","lmg_m249_field","lmg_m249_para","rifle_l115a3"]:
		var gun := ItemStack.create(id)
		var bag := InvGrid.new(10,10)
		t.check(WeaponParts.effective(gun).get("suppressed",false), id+" suppressed at issue")
		t.eq(WeaponParts.remove(gun,"muzzle",[bag]), "", "remove factory suppressor")
		t.check(not WeaponParts.effective(gun).get("suppressed",false), id+" unsuppressed after removal")

func test_save_round_trip() -> void:
	var s := _gun("rifle_ak47", ["ak_zenit_liderhg", "ak_zenit_b13", "combat_4x", "ak_stock_skeleton", "ak_zenit_rk3a",
		"muzzle_brake", "grip_vertical", "rail_covers"])
	s.parts.handguard.finish = "tan"
	var back := ItemStack.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.eq(WeaponParts.signature(back), WeaponParts.signature(s), "nested build survives")
	t.eq(back.parts.handguard.finish, "tan", "finish survives")
	t.check(WeaponParts.effective(back) == WeaponParts.effective(s), "same numbers")
	var plain: String = s.parts.handguard.finish
	s.parts.handguard.finish = ""
	var uncoated := WeaponParts.effective(s)
	s.parts.handguard.finish = plain
	t.check(uncoated == WeaponParts.effective(s), "a finish changes no numbers")

func test_old_saves_keep_their_guns() -> void:
	var ak := {"id": "rifle_ak47", "count": 1, "fir": true, "parts": {"optic": {"id": "part_red_dot", "count": 1},
		"under": {"id": "part_grip_vertical", "count": 1}}}
	var rem := {"id": "rifle_rem700", "count": 1, "parts": {}}
	var bag := {"id": "rifle_ak47", "count": 1, "parts": {}}
	var save := {"stash": {"w": 10, "h": 18, "entries": [{"item": ak, "x": 0, "y": 0}]},
		"loadout": {"primary": rem}, "bunker": {"containers": [{"entries": [{"item": bag}]}]}}
	SaveMigration.fit_new_furniture(save)
	var once := JSON.stringify(save)
	SaveMigration.fit_new_furniture(save)
	t.eq(JSON.stringify(save), once, "migrating twice changes nothing")
	var got := ItemStack.from_dict(ak)
	t.eq(got.parts.size(), 7, "optic and foregrip kept, furniture, pistol grip, cap and mount added")
	t.eq(got.parts.handguard.id, "part_ak_zenit_liderhg", "a rail for the grip")
	t.eq(got.parts.mount.id, "part_ak_zenit_b13", "a rail for the sight")
	t.check(got.parts.mount.found_in_raid, "granted parts follow the gun")
	for slot in got.parts:
		var trial := ItemStack.create("rifle_ak47")
		trial.parts = got.parts.duplicate()
		t.eq(WeaponParts.refusal(trial, got.parts[slot]), "", "migrated %s is a legal fit" % slot)
	t.eq(ItemStack.from_dict(rem).parts.stock.id, "part_bolt_stock_wood", "Model 700 gets its stock")
	t.eq(ItemStack.from_dict(bag).parts.handguard.id, "part_ak_handguard_wood", "bunker containers are covered")

func test_retired_grips() -> void:
	var stock := Trading.stock("Gunsmith")
	for key in ["afg_freedom", "afg_typewriter", "afg_jrc1", "afg_jrc2", "afg_knuckle", "vfg_checkered", "vfg_bubble"]:
		var id := "part_" + String(key)
		var replacement := "part_grip_angled" if id.begins_with("part_afg") else "part_grip_vertical"
		t.check(not ItemDB.has(id) and not id in stock, id + " retired")
		var saved := {"id": id, "fir": true}
		var loose := ItemStack.from_dict(saved)
		t.check(loose.id == replacement and loose.found_in_raid, id + " kept in inventory")
		var gun := ItemStack.from_dict({"id": "rifle_ak47", "parts": {"under": saved}})
		t.eq(gun.parts.under.id, replacement, id + " kept on saved build")
	t.check(ItemDB.has("part_afg_jrc3") and "part_afg_jrc3" in stock, "JRC3 stays available")

func test_reflex_glass_tracks_shot_ray() -> void:
	for id in ["red_dot_micro", "holo_compact"]:
		Profile.new_profile()
		Profile.loadout.unequip("primary")
		Profile.loadout.equip("primary", _gun("rifle_slr", [id]))
		var player := Player.new()
		player.setup(Profile.loadout, Profile.character)
		t.add_child(player)
		player.view.set_third_person(false)
		var w := player.weapons
		w.ads_t = 1.0
		w._update_scope_camera()
		var glass := w._reflex
		var mounted := false
		for mesh: MeshInstance3D in w.model.get_node("Optic").find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():
				if glass and mesh.get_active_material(i) == glass:
					mounted = true
		t.check(mounted, id + " projects onto the fitted glass")
		if glass:
			t.eq(glass.get_shader_parameter("holographic"), id == "holo_compact", "reticle pattern")
			t.check(glass.get_shader_parameter("dot_active"), "powered glass")
			w.model.position.x += 0.01
			w._update_scope_camera()
			var ray: Vector3 = glass.get_shader_parameter("aim_view")
			t.check((player.camera.global_basis * ray).is_equal_approx(w._aim_direction()), "collimated aim")
			w.optic_powered = false
			w._update_scope_camera()
			t.check(not glass.get_shader_parameter("dot_active"), "flat battery extinguishes the mark")
		player.free()

func test_magnifier_pair() -> void:
	var g := InvGrid.new(20, 20)
	for old in ["part_red_dot", "part_holo_sight"]:
		var updated := "part_red_dot_micro" if old == "part_red_dot" else "part_holo_compact"
		t.eq(ItemStack.from_dict({"id": old}).id, updated, "old sight migrates")
		t.check(updated in Trading.stock("Gunsmith") and not old in Trading.stock("Gunsmith"), "current shop stock")
	var legacy := ItemStack.from_dict({"id": "rifle_ak47", "parts": {
		"mount": {"id": "part_ak_zenit_b13"}, "optic": {"id": "part_magnifier_3x", "fir": true}}})
	t.check(legacy.parts.magnifier.found_in_raid and legacy.parts.optic.id == "part_red_dot_micro", "legacy pair")
	for dot in ["red_dot_micro", "holo_compact"]:
		var s := _gun("rifle_slr")
		t.check(_fit(s, "magnifier_3x", g) != "", "no standalone magnifier")
		t.eq(_fit(s, dot, g), "", "base sight")
		t.check("magnifier" in WeaponParts.slots(s), "magnifier slot opens")
		t.eq(_fit(s, "magnifier_3x", g), "", "add magnifier")
		s = ItemStack.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
		t.eq(s.parts.optic.id, "part_" + dot, "keeps original optic")
		t.eq(WeaponParts.zoom_range(s), Vector2(3, 3), "fixed zoom")
		var m := WeaponModels.build_stack(s)
		t.check(m.has_node("Part_magnifier/ScopeLens") and m.get_node("Part_magnifier").position.z > m.get_node("Optic").position.z, "magnifier sits on the eye side")
		var pw := PlayerWeapons.new()
		pw.stack = s
		pw.model = m
		pw.ads_t = 1.0
		pw._build_scope_display()
		t.check(m.has_node("Part_magnifier/ScopeDisplay") and pw.dot_sight(), "paired view retains powered dot")
		var lens := pw._scope_display.material_override as ShaderMaterial
		t.check(lens.get_shader_parameter("magnified_dot") and lens.get_shader_parameter("dot_active"),
			"the magnifier shows the powered mark")
		t.eq(lens.get_shader_parameter("holographic"), dot == "holo_compact", "magnifier preserves pattern")
		pw.optic_powered = false
		t.check(not pw.dot_sight(), "magnification does not bypass battery state")
		pw.free()
		m.free()
		t.check(_fit(s, "scope_6x", g) != "", "cannot keep the pair with an incompatible optic")
		t.eq(WeaponParts.remove(s, "magnifier", [g]), "", "remove magnifier alone")
		t.eq(WeaponParts.zoom_range(s), Vector2.ONE, "normal dot view")
		t.eq(_fit(s, "magnifier_3x", g), "", "restore pair")
		t.eq(WeaponParts.remove(s, "optic", [g]), "", "remove both")
		t.check(not s.parts.has("magnifier") and not "magnifier" in WeaponParts.slots(s), "no orphan")

func test_angled_grip_direction() -> void:
	# The lower tips sit behind the rail centre (+Z) except on the JRC3,
	# whose long rail extends behind its forward-mounted handle.
	for id in ["grip_angled", "grip_skeleton", "afg_futuristic", "afg_gwh",
			"afg_hera", "afg_jrc3", "afg_keymod"]:
		var part := WeaponParts.part_of(_part(id))
		var loose := WeaponModels.build_part(part["set"], part.model)
		var mesh := loose.get_child(0) as MeshInstance3D
		var bottom := mesh.get_aabb().position.y
		var tip: Array[float] = []
		var body: Array[float] = []
		for v: Vector3 in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if v.y < bottom + 0.006:
				tip.append(v.z)
			if v.y < bottom * 0.4:
				body.append(v.z)
		var direction := -1.0 if id == "afg_jrc3" else 1.0
		t.check((tip.min() + tip.max()) * 0.5 * direction > 0.01, id + " faces the correct way")
		var model := WeaponModels.build_stack(_with("rifle_mcx", "part_" + id))
		var mount: Dictionary = model.get_meta("grip_mounts").under
		var contact: Vector3 = mount.GripL.origin - mount.frame.origin
		t.check(absf(contact.z - (body.min() + body.max()) * 0.5) < 0.001,
				id + " support hand follows the angled body")
		model.free()
		loose.free()

## Every part on every gun that takes it, checked to sit against the weapon and not float off it.
func test_every_part_sits_on_its_gun() -> void:
	var fitted := {}
	for gun in GUNS:
		for id in _parts():
			var s := _with(gun, id)
			if s == null:
				continue
			fitted[id] = true
			var part: ItemStack = s.parts[WeaponParts.part_of(_part(id.substr(5))).slot]
			var full := WeaponModels.build_stack(s)
			var without := s.parts.duplicate()
			without.erase(WeaponParts.part_of(part).slot)
			var bare_stack := ItemStack.create(gun)
			bare_stack.parts = without
			var bare := WeaponModels.build_stack(bare_stack)
			var gap := _gap(_boxes(full), _boxes(bare))
			t.check(gap < 0.002, "%s on %s touches the weapon (gap %.4f m)" % [id, gun, gap])
			for marker in ["Muzzle", "Sight", "GripR", "GripL"]:
				t.check(full.get_node_or_null(marker) != null, "%s on %s keeps %s" % [id, gun, marker])
			full.free()
			bare.free()
	for id in _parts():
		t.check(fitted.has(id), "%s fits at least one gun" % id)

## The whole gun's bounds include unrelated geometry. Sample the selected
## parent's surface at the accessory pivot, away from the central cutouts.
func _contact_height(parent: Node3D, child: Node3D, above: bool) -> float:
	var x := 0.008 if not above else 0.0
	# Scale the query so small bevels clear the triangle test's epsilon.
	const SCALE := 1000.0
	var start := Vector3(x, 0.2 if above else -0.2, child.position.z) * SCALE
	var end := Vector3(x, 0.0, child.position.z) * SCALE
	var closest := INF
	for mi: MeshInstance3D in parent.find_children("*", "MeshInstance3D", true, false):
		var xf := WeaponModels._relative_xf(mi, parent.get_parent()).scaled(Vector3.ONE * SCALE)
		var faces: PackedVector3Array = xf * mi.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			for dz in [-5.0, 0.0, 5.0]:
				var offset := Vector3(0, 0, dz)
				var hit = Geometry3D.segment_intersects_triangle(start + offset, end + offset, faces[i], faces[i + 1], faces[i + 2])
				if hit != null:
					closest = minf(closest, (start + offset).distance_to(hit))
	return (start.y + (-closest if above else closest)) / SCALE

func test_ak_accessories_follow_replacement_meshes() -> void:
	for guard in ["ak_zenit_liderhg"]:
		var model := WeaponModels.build_stack(_gun("rifle_ak47", [guard, "grip_stubby"]))
		var grip := model.get_node("Part_under") as Node3D
		var bottom := _contact_height(model.get_node("Part_handguard"), grip, false)
		var top: float = grip.position.y + _boxes(grip)[0].end.y
		t.check(absf(top - bottom) < 0.0015, "%s grip meets local underside (%.4f vs %.4f)" % [guard, top, bottom])
		model.free()
	for parts in [["ak_zenit_b13"],
			["ak_zenit_liderhg", "ak_zenit_pt1", "ak_zenit_rk3a", "ak_zenit_b13"]]:
		var model := WeaponModels.build_stack(_gun("rifle_ak47", parts + ["red_dot_micro"]))
		var optic := model.get_node("Optic") as Node3D
		var top := _contact_height(model.get_node("Part_mount"), optic, true)
		var bottom: float = optic.position.y + _boxes(optic)[0].position.y
		t.check(absf(top - bottom) < 0.003, "%s optic meets mount (%.4f vs %.4f)" % [parts, bottom, top])
		model.free()

## A factory gun with `id` on it, fitting whatever it needs first, or null if it never goes on.
func _with(gun: String, id: String) -> ItemStack:
	var helpers := [[], ["ak_zenit_b13"], ["ak_zenit_liderhg"],
		["galil_handguard_modern"], ["smg_handguard_short"], ["vektor_handguard_compact"], ["bolt_stock_wood"],
		["-handguard", "barrel_20"], ["-handguard", "barrel_145"], ["-rear"], ["-barrel"]]
	for help in helpers:
		var s := ItemStack.create(gun)
		var g := InvGrid.new(30, 30)
		for step: String in help:
			if step.begins_with("-"):
				WeaponParts.remove(s, step.substr(1), [g])
			else:
				_fit(s, step, g)
		if id == "part_magnifier_3x":
			_fit(s, "red_dot_micro", g)
		var part := ItemStack.create(id)
		g.add_auto(part)
		if WeaponParts.fit(s, part, [g]) == "":
			return s
	return null

func _boxes(root: Node3D) -> Array:
	var out := []
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var xf := mi.transform
		var at := mi.get_parent()
		while at != root:
			xf = (at as Node3D).transform * xf
			at = at.get_parent()
		out.append(xf * mi.mesh.get_aabb())
	return out

## The distance from the meshes only the full build has to the rest of the weapon.
func _gap(full: Array, bare: Array) -> float:
	var added := full.filter(func(b): return not bare.any(func(o): return o.is_equal_approx(b)))
	if added.is_empty():
		return 0.0
	var best := 1e9
	for a: AABB in added:
		for b: AABB in bare:
			var d := Vector3.ZERO
			for k in 3:
				d[k] = maxf(0.0, maxf(b.position[k] - a.end[k], a.position[k] - b.end[k]))
			best = minf(best, d.length())
	return best

# ------------------------------------------------------------------ in a raid

## A loaded gun in the primary slot of a fresh profile, drawn and ready in a deployed raid.
func _deploy(gun: ItemStack, time := "day") -> Raid:
	Profile.new_profile()
	gun.rounds = int(gun.def().weapon.mag)
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary", gun)
	Profile.loadout.add_auto(ItemStack.create(String(ItemDB.ammo_ids_for_caliber(String(gun.def().weapon.caliber))[0]), 30))
	var r := Raid.new()
	r.headless_test = true
	var cond := Raid.roll_conditions(1, [])
	cond.time = time
	r.setup(cond)
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	r.clear_infected()
	r.clear_scavengers()
	await _idle(r)
	return r

func _idle(r: Raid) -> void:
	var start := Time.get_ticks_msec()
	while r.player.weapons.state != "idle" and Time.get_ticks_msec() - start < 8000:
		await t.get_tree().process_frame

func _wait(seconds: float) -> void:
	await t.get_tree().create_timer(seconds).timeout

func _shoot(r: Raid) -> void:
	var pw: PlayerWeapons = r.player.weapons
	pw.stack.jam = ""
	pw._rel_rng.seed = 1
	pw._semi_ready = true
	pw._fire_cd = 0.0
	Stimuli.recent.clear()
	pw._fire()

func _heard() -> float:
	var shots: Array = Stimuli.recent.filter(func(e): return e.kind == "gunshot")
	return float(shots[0].radius) if not shots.is_empty() else -1.0

func test_aiming_costs_stamina() -> void:
	var r: Raid = await _deploy(_gun("rifle_rem700"))
	var pw: PlayerWeapons = r.player.weapons
	t.eq(pw.aim_drain(), 0.0, "nothing from the hip")
	var full: float = r.player.stamina
	Input.action_press("aim")
	await _wait(2.0)
	var aimed: float = r.player.stamina
	t.check(pw.aim_drain() > 0.0 and aimed < full - 1.0, "holding aim tires (%.1f to %.1f)" % [full, aimed])
	Input.action_release("aim")
	await _wait(2.0)
	t.check(r.player.stamina > aimed, "and it comes back once lowered")
	r.queue_free()
	await t.get_tree().process_frame

func test_bipod_in_play() -> void:
	var r: Raid = await _deploy(_gun("rifle_ak47", ["ak_zenit_liderhg", "bipod"]))
	var pw: PlayerWeapons = r.player.weapons
	var standing := float(pw.wdef.recoil_v)
	r.player.crouching = true
	t.check(WeaponParts.bipod_braced(pw.stack, true, true, 0.0), "crouched and still braces")
	t.check(float(WeaponParts.effective(pw.stack, {"bipod": true}).recoil_v) < standing * 0.76, "and settles the recoil")
	r.queue_free()
	await t.get_tree().process_frame

func test_slr_reload_exchange_and_cancel() -> void:
	var r: Raid = await _deploy(_gun("rifle_slr"))
	var pw: PlayerWeapons = r.player.weapons
	for initial in [0,8]:
		pw.stack.rounds = initial
		t.check(r.player.loadout.add_auto(ItemStack.create(pw.stack.ammo_type,30)), "SLR reserve")
		var reserve := pw.reserve_count()
		pw.start_reload()
		t.eq(pw.state,"reloading","SLR reload starts")
		pw.state_t = 0.15 * pw.reload_total()
		pw._process_reload()
		pw._cancel_reload()
		t.eq(pw.stack.rounds,initial,"interruption before seating")
		pw.start_reload()
		await _wait(pw.reload_total() + 0.3)
		t.check(pw.stack.rounds >= 30, "SLR magazine filled")
		t.eq(pw.stack.rounds + pw.reserve_count(),initial + reserve,"rounds conserved")
	r.queue_free()
	await t.get_tree().process_frame

func test_reload_switch_and_third_person_keep_the_build() -> void:
	var gun := _gun("rifle_ak47", ["ak_zenit_liderhg", "ak_stock_skeleton", "ak_zenit_b13", "prism_3x", "grip_vertical", "muzzle_brake"])
	var r: Raid = await _deploy(gun)
	var pw: PlayerWeapons = r.player.weapons
	var built := WeaponParts.signature(pw.stack)
	pw.stack.rounds = 0
	pw.start_reload()
	t.eq(pw.state, "reloading", "reloads")
	await _wait(pw.reload_total() + 0.3)
	t.eq(pw.stack.rounds, 30, "a full magazine")
	pw.request_slot("")
	await _wait(0.8)
	t.eq(pw.stack, null, "holstered")
	pw.request_slot("primary")
	await _idle(r)
	t.eq(WeaponParts.signature(pw.stack), built, "drawn again as built")
	# Headless bodies build no meshes, so the third-person weapon is asked for directly.
	r.player.body._update_weapon({})
	for node in ["Part_handguard", "Part_stock", "Part_mount", "Optic", "Part_under", "Part_muzzle"]:
		t.check(pw.model.get_node_or_null(node) != null, "first person shows %s" % node)
		t.check(r.player.body._weapon != null and r.player.body._weapon.get_node_or_null(node) != null, "third person shows %s" % node)
	r.queue_free()
	await t.get_tree().process_frame

func test_installing_in_a_raid_can_be_interrupted() -> void:
	var r: Raid = await _deploy(_gun("rifle_ak47"))
	var pw: PlayerWeapons = r.player.weapons
	var mount := _part("ak_zenit_b13")
	Profile.loadout.add_auto(mount)
	var panel := WeaponModPanel.new()
	panel.setup(pw.stack, r.player.loadout, null, r.player)
	t.add_child(panel)
	var bags := panel.grids()
	var install := func(): return WeaponParts.fit(pw.stack, mount, bags)
	panel._act(install, 0.3)
	panel._process(0.1)
	t.check(not pw.stack.parts.has("mount"), "nothing moves before the time is up")
	pw.start_reload()
	pw.stack.rounds = 5
	pw.start_reload()
	panel._process(0.5)
	t.check(not pw.stack.parts.has("mount"), "reloading mid-swap spoils it")
	t.check(r.player.loadout.holds(mount), "and the part is still in the bag")
	await _wait(pw.reload_total() + 0.3)
	await _idle(r)
	panel._act(install, 0.3)
	panel.close()
	await t.get_tree().process_frame
	t.check(not pw.stack.parts.has("mount") and r.player.loadout.holds(mount), "closing mid-swap changes nothing")
	panel = WeaponModPanel.new()
	panel.setup(pw.stack, r.player.loadout, null, r.player)
	t.add_child(panel)
	panel._act(install, 0.3)
	panel._process(0.5)
	t.check(pw.stack.parts.get("mount") == mount, "left alone it goes on")
	t.check(not bags.any(func(g): return g.contains(mount)), "and is not also in the bag")
	panel.queue_free()
	r.queue_free()
	await t.get_tree().process_frame

func test_rail_move_in_raid() -> void:
	var s := _gun("rifle_mcx",["holo_compact"])
	var r: Raid = await _deploy(s)
	var panel := WeaponModPanel.new()
	panel.setup(s,r.player.loadout,null,r.player)
	t.add_child(panel)
	panel._select("optic")
	panel._rail.step(1)
	t.check(panel._pending.is_valid() and s.rail_positions.is_empty(),"rail move takes time")
	panel._on_hurt(1,Vector3.ZERO,null)
	panel._process(10)
	t.check(s.rail_positions.is_empty(),"hurt cancels the step")
	panel._rail.step(1)
	panel._process(10)
	t.eq(s.rail_positions.get("optic"),["top",1],"one move after countdown")
	var visual := preload("res://scripts/coop/survivor_pose.gd").visible_gear(r.player)
	t.eq(visual.get("rail_positions"),s.rail_positions,"public replica receives discrete positions")
	panel.queue_free()
	r.queue_free()
	await t.get_tree().process_frame

func test_a_version_6_save_loads_with_its_guns_whole() -> void:
	Profile.new_profile()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Profile.to_dict()))
	d.version = 6
	d.stash = {"w": Profile.STASH_W, "h": Profile.STASH_H, "entries": [{"x": 0, "y": 0, "rot": false,
		"item": {"id": "rifle_ak47", "count": 1, "parts": {"under": {"id": "part_grip_vertical", "count": 1}}}}]}
	var f := FileAccess.open(Profile.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	t.check(Profile.load_save(), "loaded")
	var rifle: ItemStack = Profile.stash.stacks().filter(func(s): return s.id == "rifle_ak47")[0]
	t.eq(rifle.parts.under.id, "part_grip_vertical", "the grip survives")
	t.eq(rifle.parts.handguard.id, "part_ak_zenit_liderhg", "on a handguard that takes it")
	t.eq(rifle.parts.stock.id, "part_ak_stock_wood", "with its stock")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.save_path + ".v6.bak"))
	Profile.new_profile()

const Balance := preload("res://tools/weapons/attachments/balance.gd")

## The configurations in BALANCE.md stay legal, and no one of them is the answer on its platform.
func test_balance_builds_fit_and_trade_off() -> void:
	for gun in Balance.BUILDS:
		var gains := {}
		for kind in Balance.KINDS:
			var s: ItemStack = Balance.make(gun, String(Balance.BUILDS[gun].get(kind, "")))
			t.check(s != null, "%s %s build can be fitted" % [gun, kind])
			if s != null:
				gains[kind] = Balance.gains(s, {"laser": true, "stabilizer": true})
		for a in gains:
			var all: bool = gains.keys().all(func(b): return b == a or Balance.dominates(gains[a], gains[b]))
			t.check(not all, "%s: the %s build does not beat every other" % [gun, a])

func test_armory_builds_and_magazines() -> void:
	var stock := Trading.stock("ArmsDealer")
	var accessories := Trading.stock("Gunsmith")
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/armory.json")).items
	for id in catalog:
		var entry := ItemDB.get_def(id)
		t.check(id in (accessories if entry.has("part") else stock), id + " has a vendor")
		t.check(ItemIcons.small(id) != null and ItemIcons.large(id) != null, id + " has both icons")
		if not entry.has("weapon"):
			continue
		var gun := ItemStack.create(id)
		var w := WeaponParts.effective(gun)
		var ammo := ItemDB.ammo(gun.ammo_type)
		t.eq(ammo.caliber, w.caliber, id + " has matching ammunition")
		t.check(is_equal_approx(float(ammo.damage) * WeaponParts.damage_scale(w), w.damage), id + " uses its own damage")
		t.eq(ItemDB.buy_price(id), gun.total_value(), id + " is priced complete")
		for slot in gun.parts:
			t.eq(WeaponParts.refusal(gun, gun.parts[slot]), "", id + " factory " + slot)
		var saved := ItemStack.from_dict(JSON.parse_string(JSON.stringify(gun.to_dict())))
		t.eq(WeaponParts.signature(saved), WeaponParts.signature(gun), id + " saves all modules")
		var model := WeaponModels.build_stack(saved)
		t.eq(model.get_node("Mag").get_child_count(), 1, id + " has one moving magazine")
		model.free()
		var bag := InvGrid.new(8, 8)
		var mag: ItemStack = gun.parts.magazine
		gun.rounds = 1
		t.check(WeaponParts.remove(gun, "magazine", [bag]) != "", id + " cannot discard loaded rounds")
		t.check(gun.rounds == 1 and gun.parts.magazine == mag, id + " refused swap is atomic")
		gun.rounds = 0
		t.eq(WeaponParts.remove(gun, "magazine", [bag]), "", id + " unload and detach")
		t.check(WeaponParts.needs_magazine(gun) and bag.contains(mag), id + " requires refitting")
		model = WeaponModels.build_stack(gun)
		t.eq(model.get_node("Mag").get_child_count(), 0, id + " no baked-in duplicate")
		model.free()
		t.eq(WeaponParts.fit(gun, mag, [bag]), "", id + " refit")
		t.eq(WeaponParts.signature(gun), WeaponParts.signature(saved), id + " restored")
	var vss := ItemStack.create("rifle_vss")
	var bag := InvGrid.new(8, 8)
	t.eq(_fit(vss, "mag_as_val", bag), "", "shared 9x39 magazine")
	t.eq(int(WeaponParts.effective(vss).mag), 20, "larger magazine sets capacity")
	t.check(_fit(vss, "mag_qbz191", bag) != "", "reject unrelated rifle magazines")
	t.check(_fit(vss, "ghm9_can", bag) != "", "integral suppressor cannot be stacked")
	t.check(_fit(vss, "vzor4", bag) != "", "dedicated VSS mount has no top rail")
	var rail_gun := ItemStack.create("smg_ghm9")
	t.eq(_fit(rail_gun, "magnifier_3x", bag), "", "magnifier behind new dot")

func _triangles(model: Node3D, slot := "") -> int:
	var total := 0
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if slot != "" and m.get_meta("slot", "") != slot:
			continue
		for surface in m.mesh.get_surface_count():
			total += int(m.mesh.surface_get_array_index_len(surface) / 3)
	return total

func test_armory_muzzle_modules() -> void:
	# Factory tip, bare seat and the source triangle count of the removed fitting.
	for row in [["rifle_slr", 0.436, 0.390, 3452], ["rifle_qbz97", 0.369, 0.298, 1904]]:
		var gun := _gun(row[0])
		var bag := InvGrid.new(4, 4)
		var tip: ItemStack = gun.parts.muzzle
		var fitted := WeaponModels.build_stack(gun)
		t.check(is_equal_approx(-fitted.get_node("Muzzle").position.z, row[1]), gun.id + " factory tip")
		t.eq(WeaponParts.remove(gun, "muzzle", [bag]), "", gun.id + " remove factory tip")
		var bare := WeaponModels.build_stack(gun)
		t.check(is_equal_approx(-bare.get_node("Muzzle").position.z, row[2]), gun.id + " bare seat")
		t.eq(_triangles(fitted) - _triangles(bare), row[3], gun.id + " only the tip comes off")
		t.eq(WeaponParts.fit(gun, tip, [bag]), "", gun.id + " refit original tip")
		bare.free()
		fitted.free()
	for row in [["rifle_as_val", 4104], ["rifle_vss", 284]]:
		var gun := _gun(row[0])
		var model := WeaponModels.build_stack(gun)
		t.check("muzzle" not in WeaponParts.slots(gun), gun.id + " integral suppressor stays fixed")
		t.eq(_triangles(model, "muzzle"), row[1], gun.id + " separate integral suppressor")
		model.free()

func test_armory_lenses() -> void:
	_check_lenses("rifle_meridian","meridian","reflex",284)
	_check_lenses("rifle_m200","m200","optic",256)
	_check_lenses("rifle_l115a3","l115a3","optic",1020)
	_check_lenses("smg_ghm9","vzor","vzor4",276)

func _check_lenses(gun: String, folder: String, model: String, expected: int) -> void:
	var fitted := WeaponModels.build_stack(_gun(gun))
	var loose := WeaponModels.build_part(folder,model)
	for glass in [loose, fitted.get_node("Optic")]:
		var lenses := 0
		for m: MeshInstance3D in glass.find_children("*", "MeshInstance3D", true, false):
			for surface in m.mesh.get_surface_count():
				var mat := m.get_active_material(surface) as StandardMaterial3D
				if mat and mat.resource_name == "SightGlass":
					t.eq(mat.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA, gun+" transparent lens surface")
					lenses += int(m.mesh.surface_get_array_index_len(surface) / 3)
		t.eq(lenses,expected,gun+" retains all lens islands")
	loose.free()
	fitted.free()

func test_shared_visual_scale() -> void:
	var check := preload("res://tools/weapons/scale/geometry.gd").new()
	var bag := InvGrid.new(16,16)
	var glass := ItemStack.create("part_magnifier_3x")
	bag.add_auto(glass)
	var hosts := [_gun("rifle_mcx",["holo_compact"]),_gun("rifle_slr",["red_dot_micro"])]
	var pivot := Node3D.new()
	t.add_child(pivot)
	pivot.rotation = Vector3(.2,.7,-.11)
	var cache := {}
	for cycle in 20:
		for gun: ItemStack in hosts:
			t.eq(WeaponParts.fit(gun,glass,[bag]),"","transfer same instance")
			var saved := ItemStack.from_dict(JSON.parse_string(JSON.stringify(gun.to_dict())))
			var model := WeaponModels.build_stack(saved)
			pivot.add_child(model)
			var holder := model.get_node("Part_magnifier") as Node3D
			var meshes := [holder.get_node("Mesh")]
			t.eq(check.compare(saved,"magnifier",meshes,model),"","aligned import after switch")
			if cycle==0:
				var original := pivot.basis
				for bad in [Vector3(1.01,1,1),Vector3.ONE*.75,Vector3(-1,1,1)]:
					pivot.basis = original * Basis.from_scale(bad)
					t.check(check.compare(saved,"magnifier",meshes,model)!="","inherited distortion rejected")
				pivot.basis = original
				pivot.basis.y += original.x*.02
				t.check(check.compare(saved,"magnifier",meshes,model)!="","shear rejected")
				pivot.basis = original
			var rest := holder.transform
			WeaponModels.align_held_meshes(model,cache)
			t.check(holder.transform.is_equal_approx(rest),"held rig keeps hinge frame")
			t.check(model.get_node("MagnifierMount").basis.is_equal_approx(rest.basis),"fixed bracket basis")
			model.free()
			t.eq(WeaponParts.remove(gun,"magnifier",[bag]),"","unfit")
			t.check(bag.contains(glass) and not gun.parts.has("magnifier"),"same item returned")
	pivot.free()

func test_transfer_holographic_parts() -> void:
	var bag := InvGrid.new(30, 30)
	var m249 := ItemStack.create("lmg_m249_field")
	var old := m249.to_dict()
	old.parts_version = 1
	old.parts.erase("riser")
	old.parts.erase("magnifier")
	var restored := ItemStack.from_dict(old)
	t.check(restored.parts.has("riser") and not restored.parts.has("magnifier"), "v1 splits only the existing holo")
	var parts := m249.parts.duplicate()
	t.eq(WeaponParts.remove(m249, "optic", [bag]), "", "detach complete sight")
	var gun := _gun("rifle_mcx")
	for slot in ["optic", "riser", "magnifier"]:
		t.eq(WeaponParts.fit(gun, parts[slot], [bag]), "", "transfer " + slot)
	var raised := WeaponModels.build_stack(gun)
	t.eq(WeaponParts.remove(gun, "riser", [bag]), "", "lower sight without detaching magnifier")
	var low := WeaponModels.build_stack(gun)
	# Without the removable riser a separate shoe supports the low housing
	# at the height of the rigid hinge. Compare the two seating planes.
	var low_seat: float = low.get_node("Optic").position.y + low.get_node("Optic/Carrier").position.y
	t.check(is_equal_approx(raised.get_node("Optic").position.y - low_seat, 0.029), "riser height")
	for model: Node3D in [raised,low]:
		var hinge := model.get_node("Part_magnifier") as Node3D
		t.check(hinge.basis.is_equal_approx(Basis.IDENTITY), "unchanged magnifier proportions")
		var front := WeaponModels._relative_xf(model.get_node("Optic/ScopeLens"),model)
		var rear := WeaponModels._relative_xf(hinge.get_node("ScopeLens"),model)
		t.check(absf(front.origin.y-rear.origin.y) < .0016, "Field eyepiece and glass agree")
	t.eq(WeaponParts.zoom_range(gun), Vector2(3, 3), "low pair still magnifies")
	t.eq(WeaponParts.remove(gun, "magnifier", [bag]), "", "detach hinge")
	t.eq(WeaponParts.zoom_range(gun), Vector2.ONE, "unmagnified holo")
	raised.free()
	low.free()
	var zenit := _gun("rifle_ak47", ["ak_zenit_b13", "m249_optic", "m249_magnifier"])
	t.eq(WeaponParts.zoom_range(zenit), Vector2(3, 3), "low pair on Zenit mount")
	t.eq(WeaponParts.fit(zenit, parts.riser, [bag]), "", "Zenit mount accepts raised pair")
	t.eq(WeaponParts.validate_build(zenit), "", "raised pair has clearance")

func test_riser_catalog() -> void:
	var checked := []
	for id in ItemDB.items:
		if not ItemDB.weapon(id).has("slots"):
			continue
		for host: ItemStack in preload("res://tools/weapons/attachments/rail_audit.gd").variants(id):
			for optic in WeaponParts.compatible_ids(host, "optic"):
				if optic in checked or ItemDB.get_def(optic).part.get("sight") == "iron":
					continue
				var gun := ItemStack.from_dict(host.to_dict())
				var bag := InvGrid.new(12, 12)
				t.eq(_fit(gun, optic.trim_prefix("part_"), bag), "", optic + " fits")
				t.eq(_fit(gun, "m249_riser", bag), "", optic + " accepts the riser")
				var model := WeaponModels.build_stack(gun)
				t.check(model.has_node("Part_riser") and model.has_node("Optic/ScopeLens"), optic + " has raised glass")
				model.free()
				var copy := ItemStack.from_dict(gun.to_dict())
				t.eq(WeaponParts.signature(copy), WeaponParts.signature(gun), optic + " survives saving")
				t.eq(WeaponParts.remove(gun, "optic", [bag]), "", optic + " can be removed with riser fitted")
				t.check(not gun.parts.has("riser") and bag.count_of("part_m249_riser") == 1, "returns the dependent riser")
				checked.append(optic)
	for id in ItemDB.items:
		var part: Dictionary = ItemDB.get_def(id).get("part", {})
		if part.get("slot") == "optic" and part.get("sight") != "iron":
			t.check(id in checked, id + " covered")

func test_m249_alternate_magnifier_carrier() -> void:
	for id in ["lmg_m249_field", "lmg_m249_para"]:
		var gun := _gun(id)
		var bag := InvGrid.new(16, 16)
		t.eq(_fit(gun, "magnifier_3x", bag), "", id + " install generic magnifier")
		var sight := Vector3.ZERO
		for folded in [true, false]:
			if not folded:
				t.eq(WeaponParts.remove(gun, "rear", [bag]), "", id + " omit folded sights")
			var pair := WeaponModels.build_stack(gun)
			var carrier := pair.get_node("Part_magnifier/Carrier") as MeshInstance3D
			var bounds := WeaponModels._relative_xf(carrier, pair) * carrier.get_aabb()
			var seat := 0.0504 if id == "lmg_m249_field" else 0.0572
			if not folded:
				seat = 0.0244 if id == "lmg_m249_field" else 0.032
			t.check(bounds.position.y <= seat and bounds.position.y > seat - 0.001,
				id + " carrier meets the active cover or folded sight")
			var holder := pair.get_node("Part_magnifier") as Node3D
			t.check(bounds.end.y > holder.position.y + 0.009, id + " crown meets underside of housing")
			if folded:
				sight = pair.get_node("Sight").position
			else:
				t.check(sight.is_equal_approx(pair.get_node("Sight").position), id + " unchanged lens framing")
			pair.free()

func test_armory_paired_sights() -> void:
	for id in ["rifle_slr", "rifle_qbz191", "lmg_m249_field", "lmg_m249_para"]:
		var gun := _gun(id)
		var bag := InvGrid.new(8, 8)
		if gun.parts.has("magnifier"):
			var para: bool = id == "lmg_m249_para"
			var pair := WeaponModels.build_stack(gun)
			var glass: ItemStack = gun.parts.magnifier
			var aim := Vector3(0, 0.1035, 0.139) if para else Vector3(0, 0.097, 0.14021277)
			var holder := pair.get_node("Part_magnifier") as Node3D
			t.check(not holder.has_node("Carrier"), id + " factory magnifier keeps its own hinge")
			var dot := pair.get_node("Optic") as Node3D
			t.check(holder.position.is_equal_approx(dot.position + Vector3.BACK * 0.085 - Vector3.UP * 0.027), id + " seated hinge")
			t.check(aim.is_equal_approx(pair.get_node("Sight").position), id + " retained sight axis")
			if para:
				var lens: Vector3 = holder.transform * holder.get_node("ScopeLens").position
				var offset: Vector3 = pair.get_meta("eyepiece_offset")
				t.check((lens - offset).is_equal_approx(aim + Vector3.FORWARD * 0.010), "Para lens projects at the authored depth")
			t.eq(WeaponParts.zoom_range(gun), Vector2(3, 3), id + " factory zoom")
			t.eq(WeaponParts.remove(gun, "magnifier", [bag]), "", id + " remove magnifier")
			var single := WeaponModels.build_stack(gun)
			t.eq(WeaponParts.sight_kind(gun), "dot", id + " standalone holo")
			t.check(single.has_node("Optic/ScopeLens") and not single.has_node("Part_magnifier"), id + " clear dot")
			t.eq(_triangles(pair) - _triangles(single), _triangles(holder), id + " only magnifier comes off")
			t.eq(WeaponParts.fit(gun, glass, [bag]), "", id + " restore magnifier")
			t.eq(WeaponParts.remove(gun, "optic", [bag]), "", id + " remove optic with magnifier")
			t.check(bag.contains(glass) and not gun.parts.has("magnifier"), id + " returns dependent part")
			single.free()
			pair.free()
		t.eq(WeaponParts.sight_kind(gun), "iron", id + " front and rear in use")
		var irons := WeaponModels.build_stack(gun)
		var rear: ItemStack = gun.parts.rear
		t.eq(WeaponParts.remove(gun, "rear", [bag]), "", id + " remove paired sights")
		var bare := WeaponModels.build_stack(gun)
		t.eq(WeaponParts.sight_kind(gun), "none", id + " irons absent")
		var front := WeaponModels.build_part(gun.def().weapon.model, "front_sight")
		var loose := WeaponModels.build_part(gun.def().weapon.model, "sights")
		t.eq(_triangles(irons, "rear"), _triangles(loose) + _triangles(front), id + " paired geometry")
		t.eq(_triangles(irons) - _triangles(bare), _triangles(irons, "rear"), id + " both sights come off")
		t.eq(WeaponParts.fit(gun, rear, [bag]), "", id + " restore both sights")
		loose.free()
		front.free()
		bare.free()
		irons.free()

const Rails := WeaponParts.Rails

func test_rail_catalog() -> void:
	preload("res://tools/weapons/attachments/rail_audit.gd").run(t,OS.get_environment("LH_RAIL_REPORT"))

func test_rail_travel() -> void:
	for s in [_gun("rifle_mcx",["holo_compact","grip_vertical"]),
			_gun("rifle_ak47",["ak_zenit_b13","ak_zenit_liderhg","holo_compact","grip_vertical"])]:
		var stats := WeaponParts.effective(s)
		var original := WeaponParts.signature(s)
		var before := WeaponModels.build_stack(s)
		for slot in ["optic","under"]:
			var rows := Rails.choices(s,slot)
			t.check(rows.size()>1,"several stops on "+slot)
			var old := WeaponParts.signature(s)
			t.eq(Rails.move(s,slot,rows.back().key,old),"","move "+slot)
			t.check(Rails.move(s,slot,rows.front().key,old)!="","stale move refused")
			t.check(Rails.move(s,slot,["top",999],WeaponParts.signature(s))!="","no invalid stop")
		var after := WeaponModels.build_stack(s)
		t.check(before.get_node("Sight").position.z > after.get_node("Sight").position.z,"sight travels forward")
		t.check(before.get_node("GripL").position.z > after.get_node("GripL").position.z,"hand follows grip")
		t.check("side" in WeaponParts.editor_slots(s), "empty side rail stays selectable")
		t.check(original!=WeaponParts.signature(s) and stats==WeaponParts.effective(s),"visual change only")
		var json = JSON.parse_string(JSON.stringify(s.to_dict()))
		var copy := ItemStack.from_dict(json)
		t.eq(WeaponParts.signature(copy),WeaponParts.signature(s),"save round trip")
		var manifest := preload("res://scripts/coop/manifest.gd")
		t.check(manifest.item(json,0),"co-op accepts rail keys")
		json.rail_positions.optic = ["right",1]
		t.check(not manifest.item(json,0),"co-op rejects a fabricated face")
		before.free()
		after.free()

func test_rail_clearance_and_migration() -> void:
	var s := _gun("rifle_mcx",["holo_compact","rail_covers"])
	var scoped := _gun("rifle_mcx",["combat_4x","rail_covers"])
	var layout := Rails.resolve(scoped.id,scoped.parts,scoped.rail_positions)
	t.check(layout.missing.is_empty() and not Rails.conflicts(layout.seats.optic,layout.seats.cover),"use both ends of a shared rail")
	t.check("side" in WeaponParts.editor_slots(_gun("pistol_p9")), "pistol socket retained")
	var rows := Rails.choices(s,"optic")
	t.check(rows.back().blocked,"cover blocks forward stops")
	t.check(Rails.move(s,"optic",rows.back().key,WeaponParts.signature(s))!="","cannot overlap the cover")
	for id in ["rifle_slr","rifle_qbz191"]:
		var cover := _gun(id,["rail_covers"])
		var model := WeaponModels.build_stack(cover)
		var frame: Transform3D = model.get_meta("grip_mounts").cover.frame
		t.check(frame.origin.y>0.025 and frame.origin.z< -0.18,"cover clears receiver "+id)
		model.free()
	var ak := _gun("rifle_ak47",["ak_zenit_liderhg","afg_hera"])
	var tiny := InvGrid.new(2,1)
	var small := _part("ak_handguard_wood")
	tiny.add_auto(small)
	t.check(WeaponParts.fit(ak,small,[tiny])!="" and ak.parts.has("under"),"shorter rail swap is atomic")
	Profile.new_profile()
	var legacy := ItemStack.create("rifle_as_val")
	legacy.parts.optic = _part("holo_compact")
	legacy.parts.optic.finish = "tan"
	legacy.parts.optic.found_in_raid = true
	Profile.stash = InvGrid.new(Profile.STASH_W,Profile.STASH_H)
	Profile.stash.add_auto(legacy)
	while Profile.stash.add_auto(ItemStack.create("med_bandage")):
		pass
	var save := Profile.to_dict()
	save.version = 10
	Profile.from_dict(save)
	t.eq(Profile.flags.get("rail_returns",[]).size(),1,"full stash queues the displaced optic")
	Profile.from_dict(Profile.to_dict())
	Profile.stash = InvGrid.new(10,10)
	Profile.free_rest()
	Profile.free_rest()
	t.eq(Profile.stash.count_of("part_holo_compact"),1,"one return across repeated visits")
	if Profile.stash.stacks().size()==1:
		var returned: ItemStack = Profile.stash.stacks()[0]
		t.check(returned.found_in_raid and returned.finish=="tan","returned part keeps its state")

func test_rail_modify_drag() -> void:
	Profile.new_profile()
	var s := _gun("rifle_mcx",["holo_compact"])
	Profile.stash.add_auto(s)
	var panel := WeaponModPanel.new()
	panel.setup(s,Profile.loadout,Profile.stash,null)
	t.add_child(panel)
	panel._select("optic")
	for i in 3:
		await t.get_tree().process_frame
	var ui := panel._rail
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var m: MeshInstance3D = ui.meshes.keys()[0]
	click.position = ui._point(m.to_global(m.get_aabb().get_center()))
	t.check(ui.handle(click),"press hits selected sight")
	var drag := InputEventMouseMotion.new()
	drag.position = click.position+ui._project(ui.rows.back())-ui._project(ui.current)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	ui.handle(drag)
	t.check(s.rail_positions.is_empty(),"drag preview isolated")
	click.pressed = false
	click.position = drag.position
	ui.handle(click)
	t.check(not s.rail_positions.is_empty(),"release commits a move")
	ui._reset()
	t.check(s.rail_positions.is_empty(),"reset returns to default")
	panel.queue_free()
	await t.get_tree().process_frame
