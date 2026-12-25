extends RefCounted
## Modular rifle builds and inventory compatibility.

var t

const GUNS := ["rifle_slr", "rifle_m16_service"]

func _part(id: String) -> ItemStack:
	return ItemStack.create("part_" + id)

func _grid(w := 10, h := 10) -> InvGrid:
	return InvGrid.new(w, h)

## Puts a fresh part on, through a grid, and reports why not.
func _fit(s: ItemStack, id: String, g: InvGrid) -> String:
	var p := _part(id)
	g.add_auto(p)
	var why := WeaponParts.fit(s, p, [g])
	if why != "":
		g.remove(p)
	return why

func _bare(id := "rifle_m16_service") -> ItemStack:
	var s := ItemStack.create(id)
	s.parts.clear()
	return s

func test_factory_builds() -> void:
	for id in GUNS:
		var s := ItemStack.create(id)
		t.eq(s.parts.size(), 4 if id == "rifle_slr" else 5, "%s comes complete" % id)
		for slot in s.parts:
			t.eq(WeaponParts.part_of(s.parts[slot]).slot, slot, "%s part is in its own slot" % id)
			t.eq(WeaponParts.refusal(s, s.parts[slot]), "", "%s factory %s fits" % [id, slot])
		t.eq(WeaponParts.sight_kind(s), "iron" if id == "rifle_slr" else "none", "%s factory sights" % id)
		t.eq(ItemDB.buy_price(id), s.total_value(), "%s is priced complete" % id)
		t.check(not s.parts.has("side"), "no factory side device")
	t.check("side" in WeaponParts.slots(ItemStack.create("rifle_slr")), "SLR retains the rail")

func test_catalog_transition() -> void:
	t.check(not ItemDB.has("rifle_m4_carbine"), "one live carbine")
	for id in ItemStack.RETIRED_PARTS:
		t.check(not ItemDB.has(id), id + " is retired")
	for id in ItemDB.items:
		var p: Dictionary = ItemDB.get_def(id).get("part", {})
		if p.get("slot") == "side":
			t.eq(p.hosts, ["slr"], id + " stays on the SLR")
	var old := {"id":"rifle_m4_carbine", "rounds":17, "ammo":"ammo_556_nato", "parts":{
		"handguard":{"id":"part_handguard_ris"}, "rear":{"id":"part_carry_handle"},
		"optic":{"id":"part_red_dot_micro"}, "side":{"id":"part_weapon_light"}}}
	var gun := ItemStack.from_dict(old)
	t.eq(gun.id, "rifle_slr", "old carbine migrates")
	t.eq(gun.rounds, 17, "loaded rounds retained")
	t.eq(gun.parts.magazine.id, "part_mag_slr", "SLR magazine provided")
	t.eq(gun.parts.optic.id, "part_red_dot_micro", "compatible optic retained")
	t.eq(WeaponParts.validate_build(gun), "", "migrated build can be edited")
	t.eq(WeaponParts.signature(ItemStack.from_dict(gun.to_dict())), WeaponParts.signature(gun), "migration is stable")
	var preset := {"id":old.id,"parts":{"side":"part_weapon_light","optic":"part_red_dot_micro"},"finishes":{},"name":"","paint":""}
	var preview := preload("res://scripts/gunsmith/order.gd").preview_design(preset)
	t.eq(WeaponParts.signature(preview), WeaponParts.signature(gun), "old preset matches inventory")
	for id in ["rifle_ak47", "rifle_m16_service", "rifle_slr", "rifle_galil"]:
		var saved := ItemStack.create(id).to_dict()
		saved.parts.side = {"id":"part_slr_light"}
		if id == "rifle_m16_service":
			saved.parts.rear = {"id":"part_carry_handle"}
		if id == "rifle_ak47":
			saved.parts.mount = {"id":"part_ak_side_mount"}
			saved.parts.optic = {"id":"part_red_dot_micro"}
		t.eq(WeaponParts.validate_build(ItemStack.from_dict(saved)), "", id + " restored without retired devices")

func test_separated_factory_parts() -> void:
	# Empty factory builds before moving accessories out of the receiver.
	var originals := {
		"rifle_ak105": [3.18, 3050],
		"smg_hornet": [2.70, 1400], "smg_vektor_m45": [2.70, 2200],
		"rifle_ak47": [4.30, 2900], "rifle_mcx": [2.80, 3200],
		"rifle_m16_service": [3.53, 2840],
		"rifle_galil": [4.00, 6400], "rifle_slr": [2.95, 2810],
		"lmg_m249_field": [8.65, 8325], "lmg_m249_para": [8.35, 8325],
		"rifle_qbz191": [3.13, 3275], "rifle_qbz97": [3.49, 3865],
	}
	var manifest := preload("res://scripts/coop/manifest.gd")
	for id in originals:
		var gun := ItemStack.create(id)
		t.check(is_equal_approx(gun.total_weight(), originals[id][0]), id + " assembled weight")
		t.eq(gun.total_value(), originals[id][1], id + " assembled value")
		var saved := gun.to_dict()
		t.check(manifest.item(saved, 0), id + " accepted in co-op")
		var loaded := saved.duplicate(true)
		loaded.rounds = 1
		loaded.ammo = gun.ammo_type
		t.check(manifest.item(loaded, 0) and loaded.rounds == 1, id + " validates loaded without swapping")
		if loaded.parts.has("magazine"):
			loaded.parts.erase("magazine")
			t.check(not manifest.item(loaded, 0), id + " requires the loaded magazine")
		saved.parts_version = 3
		t.check(not manifest.item(saved, 0), id + " rejects unknown versions")
		saved.erase("parts_version")
		for slot in gun.def().weapon.separated_factory:
			saved.parts.erase(slot)
			var bench := _grid()
			var part: ItemStack = gun.parts[slot]
			t.eq(WeaponParts.remove(gun, slot, [bench]), "", part.id + " detaches")
			var copy := ItemStack.from_dict(JSON.parse_string(JSON.stringify(gun.to_dict())))
			t.check(not copy.parts.has(slot), part.id + " stays off after loading")
			t.eq(WeaponParts.fit(gun, part, [bench]), "", part.id + " refits")
		var restored := ItemStack.from_dict(saved)
		t.eq(WeaponParts.signature(restored), WeaponParts.signature(gun), id + " upgrades old builds once")
	var unversioned := ItemStack.create("rifle_m16_service").to_dict()
	unversioned.erase("parts_version")
	unversioned.parts = {}
	t.check(not ItemStack.from_dict(unversioned).parts.has("muzzle"), "no muzzle on a missing barrel")
	var other := ItemStack.create("rifle_parallax").to_dict()
	other.parts_version = 1
	t.check(not manifest.item(other, 0), "no migration field on unrelated weapons")

func test_545_ak_interchange() -> void:
	for id in ["rifle_ak105", "rifle_aks74u"]:
		var gun := ItemStack.create(id)
		var other := "rifle_aks74u" if id == "rifle_ak105" else "rifle_ak105"
		var kit := WeaponParts.factory(other)
		var bag := _grid()
		t.check(id in Trading.stock("ArmsDealer"), id + " sold complete")
		t.eq(gun.ammo_type, "ammo_545x39", id + " shared ammunition")
		gun.rounds = 1
		t.eq(WeaponParts.evaluate(gun, "magazine", ItemStack.create(kit.magazine)).code, "loaded", "unload before swapping")
		gun.rounds = 0
		t.check(_fit(gun, "pmag_black", bag) != "", "7.62 AK magazine stays incompatible")
		for slot in kit:
			var part := ItemStack.create(kit[slot])
			t.check(part.id in Trading.stock("Gunsmith"), part.id + " sold loose")
			if slot == "handguard":
				t.check(WeaponParts.refusal(gun, part) != "", "105 handguard does not fit the 74U")
				continue
			bag.add_auto(part)
			t.eq(WeaponParts.fit(gun, part, [bag]), "", id + " accepts " + part.id)
		var restored := ItemStack.from_dict(JSON.parse_string(JSON.stringify(gun.to_dict())))
		t.eq(WeaponParts.signature(restored), WeaponParts.signature(gun), id + " mixed build persists")
		t.eq(WeaponParts.effective(restored).suppressed, other == "rifle_aks74u", "suppression follows PBS")
		t.eq(WeaponParts.effective(restored).mag, 30, "both magazines hold 30")
		var model := WeaponModels.build_stack(restored)
		t.eq(model.get_node("Mag").get_child_count(), 1, "single moving magazine")
		t.eq(model.get_node("Action").get_child_count(), 1, "single moving action")
		t.check(is_equal_approx(-model.get_node("Muzzle").position.z, 0.7053 if id == "rifle_ak105" else 0.38302),
			"muzzle effects follow the fitted part")
		model.free()
		var slots := WeaponParts.editor_slots(gun)
		t.check("optic" in slots and "mount" not in slots, id + " integrated top rail")
		t.eq(_fit(gun, "vzor4", bag), "", "rail accepts VZOR-4")
		t.eq(_fit(gun, "magnifier_3x", bag), "", "rail accepts paired sight")
		var old := gun.to_dict()
		old.parts.mount = {"id":"part_aks74u_rail"}
		var migrated := ItemStack.from_dict(old)
		t.eq(WeaponParts.signature(migrated), WeaponParts.signature(gun), "old rail absorbed without losing sights")
		t.eq(WeaponParts.validate_build(migrated), "", id + " migrated build is editable")
		var order := preload("res://scripts/gunsmith/order.gd")
		var design := order.design(gun)
		design.parts.mount = "part_aks74u_rail"
		t.eq(WeaponParts.signature(order.preview_design(design)), WeaponParts.signature(gun), id + " saved rail design")

func test_ak105_handguard_and_grips() -> void:
	var order := preload("res://scripts/gunsmith/order.gd")
	var gun := ItemStack.create("rifle_ak105")
	var bag := _grid()
	var old := gun.to_dict()
	old.parts_version = 1
	old.parts.erase("handguard")
	old.parts.erase("grip")
	var upgraded := ItemStack.from_dict(old)
	t.eq(upgraded.parts.handguard.id, "part_ak105_handguard", "restore previously fixed handguard")
	t.check(not upgraded.parts.has("grip"), "keep a previously removed pistol grip off")
	var design := order.design(gun)
	design.parts_version = 1
	design.parts.erase("handguard")
	t.eq(order.preview_design(design).parts.handguard.id, "part_ak105_handguard", "upgrade saved design")
	t.check("part_ak105_railed" in Trading.stock("Gunsmith"), "railed handguard sold loose")
	t.check("under" in WeaponParts.editor_slots(gun), "factory handguard offers its lower rail")
	t.eq(_fit(gun, "afg_hera", bag), "", "long foregrip fits the factory rail")
	var long_grip: ItemStack = gun.parts.under
	t.eq(_fit(gun, "ak105_railed", bag), "", "swap handguard")
	t.check(bag.contains(long_grip) and not gun.parts.has("under"), "return grip too long for short rail")
	t.check("under" in WeaponParts.editor_slots(gun), "show lower rail in Gunsmith")
	t.eq(_fit(gun, "ak_zenit_rk3a", bag), "", "fit pistol grip")
	t.eq(_fit(gun, "grip_vertical", bag), "", "fit foregrip")
	t.check(WeaponParts.Rails.choices(gun, "under").size() > 1, "foregrip can slide")
	var preview := order.preview_design(order.design(gun))
	t.eq(WeaponParts.signature(preview), WeaponParts.signature(gun), "Gunsmith retains both grips")
	var model := WeaponModels.build_stack(preview)
	var mounts: Dictionary = model.get_meta("grip_mounts")
	t.check(mounts.has("grip") and mounts.has("handguard") and mounts.has("under"), "both grips and guard mounted")
	t.check(model.get_node("GripL").position.y < -0.07, "support hand follows vertical grip")
	var hands := preload("res://scripts/player/grip_resolver.gd").new(preview, model)
	t.eq(hands.sources, ["part_grip_vertical", "part_ak_zenit_rk3a"], "independent hand contacts")
	t.check(hands.wrist(1).is_equal_approx(hands.default_wrists[1]), "RK3A keeps the AK-105 trigger hand seated")
	model.free()
	var front: ItemStack = gun.parts.under
	t.eq(WeaponParts.remove(gun, "handguard", [bag]), "", "remove railed handguard")
	t.check("under" not in WeaponParts.editor_slots(gun), "no floating rail after removal")
	t.check(bag.contains(front) and not gun.parts.has("under"), "return foregrip with rail")
	t.eq(gun.parts.grip.id, "part_ak_zenit_rk3a", "retain pistol grip")
	t.check(not order.preview_design(order.design(gun)).parts.has("handguard"), "stripped design stays stripped")

func test_cosmetic_use_is_local_and_reversible() -> void:
	for id in ["smg_fmg9", "rifle_ak47", "rifle_parallax", "pistol_p9"]:
		var gun := ItemStack.create(id)
		var a := WeaponModels.build_stack(gun)
		var b := WeaponModels.build_stack(gun)
		var mats := {}
		for mi in a.find_children("*", "MeshInstance3D", true, false):
			mats[mi] = mi.get_active_material(0)
		for stage in [1, 2, 3, 0]:
			gun.fouling = stage * 0.25
			WeaponModels.update_condition(a, gun)
			var key := WeaponModels.condition_key(ItemStack.from_dict(gun.to_dict()))
			t.eq(a.get_meta("finish_condition", ""), key, id + " appearance survives save")
			t.eq(b.get_meta("finish_condition", ""), "", id + " neighbor stays clean")
			t.check(mats.keys().any(func(mi): return mi.get_meta("surface_use", 0) == stage), id + " use stage")
		for mi in mats:
			t.check(mi.get_active_material(0) == mats[mi], id + " original material restored")
		a.free()
		b.free()

func test_legacy_coats_are_visible() -> void:
	for id in ["pistol_p9", "part_flash_hider", "part_muzzle_brake", "part_smg_stock_skeleton"]:
		var stack := ItemStack.create(id)
		var swatches := []
		for finish in ["", "olive", "tan", "black", "worn"]:
			stack.finish = finish
			var model := WeaponModels.build_stack(stack) if id == "pistol_p9" else ItemModels.build_stack(stack)
			var colors := []
			# Keep per-instance paint overrides alive until the dummy renderer
			# has released all the surfaces of this temporary model.
			var materials := []
			for mi in model.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					var mat := mi.get_active_material(i) as StandardMaterial3D
					if mat:
						materials.append(mat)
						colors.append([mat.albedo_color, mat.albedo_texture])
			t.check(not colors.is_empty() and colors not in swatches, id + " distinct finish " + finish)
			swatches.append(colors)
			model.free()
			materials.clear()

func test_exposed_factory_geometry_is_local() -> void:
	for spec in [["smg_hornet", "handguard", "hornet_sleeve"], ["rifle_rem700", "stock", "lodge_body"]]:
		var gun := ItemStack.create(spec[0])
		var factory := WeaponModels.build_stack(gun)
		var grid := _grid()
		var part: ItemStack = gun.parts[spec[1]]
		t.eq(WeaponParts.remove(gun, spec[1], [grid]), "", part.id + " detaches")
		var stripped := WeaponModels.build_stack(gun)
		t.eq(WeaponParts.fit(gun, part, [grid]), "", part.id + " returns")
		var refitted := WeaponModels.build_stack(gun)
		var meshes := []
		for model in [factory, stripped, refitted]:
			for mi in model.find_children("*", "MeshInstance3D", true, false):
				if mi.get_meta("group", "") == spec[2]:
					meshes.append(mi.mesh)
			model.free()
		t.eq(meshes.size(), 3, spec[0] + " exterior exists in each state")
		if meshes.size() != 3:
			continue
		t.check(meshes[0] == meshes[2] and meshes[0] != meshes[1], spec[0] + " keeps the original fitted mesh")
		t.eq(meshes[0].surface_get_material(0), meshes[1].surface_get_material(0), spec[0] + " keeps the same atlas")
		if spec[1] == "stock":
			t.eq(meshes[0].surface_get_array_index_len(0) - meshes[1].surface_get_array_index_len(0), 4032 * 3, "guard follows the stock")
		else:
			t.check(meshes[1].get_aabb().size.z > meshes[0].get_aabb().size.z + 0.12, "exposed sleeve spans the gap")

func test_every_part_is_sound() -> void:
	for id in ItemDB.items:
		var d: Dictionary = ItemDB.items[id]
		if not d.has("part"):
			continue
		t.check(d.part.slot in WeaponParts.ORDER, "%s has a real slot" % id)
		for b in d.part.get("needs", {}).values():
			for other in b:
				t.check(ItemDB.has(other), "%s needs a real part" % id)
		var m := WeaponModels.build_part(d.part.get("set", d.part.platform), d.part.model)
		t.check(m.get_child_count() > 0, "%s has a model" % id)
		m.free()

func test_service_rifle_furniture() -> void:
	var gun := ItemStack.create("rifle_m16_service")
	var bag := _grid()
	t.check(_fit(gun, "handguard_m4", bag) != "", "carbine guard needs matching barrel")
	t.eq(WeaponParts.remove(gun, "barrel", [bag]), "", "remove barrel with furniture")
	t.check(not gun.parts.has("handguard") and not gun.parts.has("muzzle"), "no unsupported parts")
	for part in ["barrel_145_no_sight", "handguard_m4", "stock_m4", "ar_muzzle_factory"]:
		t.eq(_fit(gun, part, bag), "", "carbine furniture fits " + part)
	t.eq(WeaponParts.validate_build(gun), "", "valid service build")
	t.eq(WeaponParts.signature(ItemStack.from_dict(gun.to_dict())), WeaponParts.signature(gun), "furniture survives save")

func test_removal_is_all_or_nothing() -> void:
	var gun := ItemStack.create("rifle_m16_service")
	var before := WeaponParts.signature(gun)
	var tight := _grid(4,1)
	t.check(WeaponParts.remove(gun, "barrel", [tight]) != "", "no room for dependent parts")
	t.check(WeaponParts.signature(gun) == before and tight.stacks().is_empty(), "no partial transfer")

func test_missing_parts_matter() -> void:
	var full := WeaponParts.effective(ItemStack.create("rifle_m16_service"))
	var s := ItemStack.create("rifle_m16_service")
	s.parts.erase("stock")
	t.check(float(WeaponParts.effective(s).recoil_v) > float(full.recoil_v) * 1.5, "no stock kicks hard")
	s = ItemStack.create("rifle_m16_service")
	s.parts.erase("barrel")
	t.check(not WeaponParts.has_barrel(s), "a stripped gun knows it has no barrel")
	t.check(WeaponParts.has_barrel(ItemStack.create("rifle_ak47")), "other guns always have one")

func test_service_rifle_sights() -> void:
	var gun := ItemStack.create("rifle_m16_service")
	var bag := _grid()
	for optic in ["red_dot_micro", "combat_4x", "holo_compact"]:
		t.eq(_fit(gun, optic, bag), "", "unobstructed receiver takes " + optic)
		var model := WeaponModels.build_stack(gun)
		t.check(model.has_node("Optic"), "optic displayed")
		t.eq(model.get_meta("sight_kind"), WeaponParts.sight_kind(gun), "HUD matches fitted sight")
		model.free()
		t.eq(WeaponParts.remove(gun, "optic", [bag]), "", "sight comes off")
		t.eq(WeaponParts.sight_kind(gun), "none", "no hidden irons return")
	var bare := WeaponModels.build_stack(gun)
	for mesh in bare.find_children("*", "MeshInstance3D", true, false):
		t.check(mesh.name not in ["FrontSight","RearSight","RearAperture"], "no sight geometry")
	bare.free()

func test_models() -> void:
	for id in GUNS:
		var w := WeaponModels.build_stack(ItemStack.create(id))
		for n in ["Body", "Mag", "Action", "Trigger", "Muzzle", "Sight", "GripR", "GripL"]:
			t.check(w.get_node_or_null(n) is Node3D, "%s model has %s" % [id, n])
		for n in ["Body", "Mag", "Action", "Trigger"]:
			t.check(w.get_node(n).get_child_count() > 0, "%s %s has a mesh" % [id, n])
		var tris := 0
		for mi in w.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				tris += mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size() / 3
		t.eq(tris, 100007 if id == "rifle_slr" else 23838, id + " assembled source triangles")
		w.free()
	var bare := WeaponModels.build_stack(_bare())
	t.check(bare.get_node_or_null("Muzzle") is Node3D and bare.get_node_or_null("GripL") is Node3D, "a stripped gun still builds")
	bare.free()

func test_modify_panel() -> void:
	var l := Loadout.new()
	var s := ItemStack.create("rifle_m16_service")
	l.equip("primary", s)
	var stash := _grid()
	var dot := _part("red_dot_micro")
	stash.add_auto(dot)
	var host := InventoryPanel.new()
	t.add_child(host)
	host.setup(l, "hub")
	host.set_other(stash, "Stash")
	host.open_modify(s)
	var p := host.mod_panel
	t.check(p != null and p.grids().has(stash), "Modify opens on the stash")
	for slot in WeaponParts.slots(s):
		p._select(slot)
	t.check(not p.locked("barrel"), "nothing is locked in the hub")
	p.player = Player.new()
	t.check(p.locked("barrel") and p.locked("handguard") and p.locked("stock"), "bench work is locked in a raid")
	t.check(not p.locked("optic") and not p.locked("muzzle") and not p.locked("under"), "attachments are not")
	p.player.free()
	p.player = null
	host.rebuild()
	t.check(is_instance_valid(p) and p.get_parent() == host, "it survives the inventory rebuilding under it")
	p.close()
	t.check(host.mod_panel == null, "and closes")
	host.queue_free()
	await t.get_tree().process_frame

func test_standalone_viewmodel() -> void:
	var cam := Camera3D.new()
	var vm: Node3D = load("res://scripts/player/ar15_viewmodel.gd").new()
	vm.read_input = false
	cam.add_child(vm)
	t.add_child(cam)
	t.check(vm.magazine != null and vm.charging_handle != null and vm.trigger != null, "viewmodel finds its moving parts")
	t.check(vm.fire() and not vm.fire(), "viewmodel fires at its rate of fire")
	vm.reload()
	t.check(not vm.fire(), "no firing during a reload")
	cam.free()

## Fires the real weapon code in a raid.
func test_firing() -> void:
	Profile.new_profile()
	var gun := ItemStack.create("rifle_m16_service")
	gun.ammo_type = "ammo_556_nato"
	gun.rounds = 30
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary", gun)
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(11, []))
	await t.get_tree().process_frame
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	r.player.set_physics_process(false)
	r.clear_infected()
	var w: PlayerWeapons = r.player.weapons
	w.set_process(false)
	var pull := func(ticks: int):
		for i in ticks:
			w._fire_cd = 0.0
			w.state = "idle"
			gun.jam = ""
			if i == 0 or w._burst_left > 0 or Input.is_action_pressed("fire"):
				w._try_fire()
	w._set_weapon("primary")
	w._semi_ready = true
	pull.call(1)
	while w._burst_left > 0:
		pull.call(1)
	t.eq(30 - gun.rounds, 3, "one pull fires exactly three")
	pull.call(1)
	t.eq(30 - gun.rounds, 3, "holding the trigger fires no more")
	w._semi_ready = true
	gun.rounds = 2
	for i in 4:
		pull.call(1)
	t.eq(gun.rounds, 0, "a short magazine ends the burst")
	t.eq(w._burst_left, 0, "cleanly")
	gun.rounds = 10
	gun.parts.erase("barrel")
	gun.parts.erase("handguard")
	var old := w.model
	Profile.loadout.changed.emit()
	t.check(w.model != old, "changing parts rebuilds the weapon in hand")
	w._semi_ready = true
	pull.call(1)
	t.eq(gun.rounds, 10, "no barrel, no shot")
	r.queue_free()
	await t.get_tree().process_frame
	Profile.delete_save()
	Profile.new_profile()

## Every attachment a gun will take shows on the model.
func test_add_ons_show_on_every_gun() -> void:
	var checked := 0
	for gun in ["rifle_ak47", "smg_hornet", "rifle_rem700", "shotgun_farmhand", "pistol_p9", "rifle_galil", "rifle_slr"]:
		for id in ItemDB.items:
			var d: Dictionary = ItemDB.items[id]
			if not d.has("part") or not d.part.slot in ["muzzle", "under", "side", "optic"]:
				continue
			var s := ItemStack.create(gun)
			# Rails come from the handguard on the modular rifles.
			var rail := {"rifle_galil": "part_galil_handguard_modern", "rifle_ak47": "part_ak_zenit_liderhg"}
			if rail.has(gun):
				s.parts["handguard"] = ItemStack.create(rail[gun])
			if gun == "rifle_slr":
				s.parts.erase(d.part.slot)
			if WeaponParts.refusal(s, ItemStack.create(id)) != "":
				continue
			var bare := WeaponModels.build_stack(s)
			s.parts[d.part.slot] = ItemStack.create(id)
			var built := WeaponModels.build_stack(s)
			if d.part.slot == "optic":
				# A single optic can replace multiple visible iron meshes.
				t.check(built.has_node("Optic") and _meshes(built.get_node("Optic")) > 0, "%s shows on the %s" % [id, gun])
			else:
				t.check(_meshes(built) > _meshes(bare) - (1 if d.part.slot == "muzzle" else 0), "%s shows on the %s" % [id, gun])
			if d.part.get("sight", "") == "scope":
				t.check(built.get_node_or_null("Optic/ScopeLens") != null, "%s has a lens on the %s" % [id, gun])
			bare.free()
			built.free()
			checked += 1
	t.check(checked > 50, "enough combinations fit: %d" % checked)

func _meshes(n: Node) -> int:
	return n.find_children("*", "MeshInstance3D", true, false).size()

## Exercise both real editor controls with the same disposable inventory.
func test_compatibility_editors() -> void:
	Profile.new_profile()
	Profile.stash = _grid(30,30)
	Profile.loadout = Loadout.new()
	var gun := ItemStack.create("rifle_m16_service")
	Profile.stash.add_auto(gun)
	var good := _part("red_dot_micro")
	var wrong := _part("vss_scope")
	Profile.stash.add_auto(wrong)
	Profile.stash.add_auto(good)
	var modify := WeaponModPanel.new()
	t.add_child(modify)
	modify.setup(gun,Profile.loadout,Profile.stash,null)
	modify._select("riser")
	t.eq(modify._selected,"riser","Modify exposes Riser before an optic is fitted")
	t.check(_buttons(modify._choices).is_empty(),"no standalone riser")
	modify._select("optic")
	t.eq(_buttons(modify._choices),[ItemDB.display_name(good.id)],"only owned, compatible options")
	await _editor_photo("modify_open")
	var sig := WeaponParts.signature(gun)
	Profile.stash.remove(good)
	await t.get_tree().process_frame
	t.check(_buttons(modify._choices).is_empty(),"inventory loss removes options")
	t.check(modify._change("optic",good,sig,null) != "","gone part cannot be fitted")
	Profile.stash.add_auto(good)
	t.eq(_fit(gun,"stock_m4",Profile.stash),"","change build while selecting optic")
	t.check(modify._change("optic",good,sig,null) != "","delayed stale selection rejected")
	t.check(Profile.stash.contains(good) and not gun.parts.has("optic"),"no item moves on failure")
	modify.free()
	Profile.bunker.instances.bench = {"def":"gunsmith_1","phase":"completed","container":"","upgrade":{}}
	var piece := BuildPiece.new()
	piece.iid = "bench"
	t.add_child(piece)
	var smith := preload("res://scripts/gunsmith/panel.gd").new()
	smith.setup(piece,func(): pass)
	t.add_child(smith)
	t.check(ItemDB.display_name(wrong.id) not in _buttons(smith.rows),"Gunsmith hides incompatible optics")
	t.eq(smith.category.item_count,WeaponParts.editor_slots(gun).size(),"editor categories")
	var riser_index := WeaponParts.editor_slots(gun).find("optic") + 1
	t.eq(smith.category.get_item_metadata(riser_index),"riser","Riser follows Optic")
	await _editor_photo("smith_blocked")
	var blocked := smith.d.duplicate(true)
	blocked.parts.optic = wrong.id
	smith._load(blocked)
	t.check(not smith.d.parts.has("optic"),"invalid preset cannot load")
	t.check(smith.order.review([gun],blocked,0).error != "","same rejection on order")
	smith.slot = "optic"
	smith._refresh()
	var labels := _buttons(smith.rows)
	t.check(ItemDB.display_name(good.id) in labels,"owned optic is offered")
	t.check(ItemDB.display_name("part_scope_6x") in labels,"unowned compatible preview is offered")
	t.check(ItemDB.display_name(wrong.id) not in labels,"wrong variant is hidden")
	await _editor_photo("smith_open")
	var old := smith.trial
	smith._fit(good)
	t.check(smith.trial.parts.has("optic") and not gun.parts.has("optic"),"preview fits without spending")
	t.check("magnifier" in WeaponParts.slots(smith.trial),"parent opens a new category")
	smith._fit(_part("scope_6x"),"optic",old)
	t.eq(smith.trial.parts.optic.id,good.id,"stale button is inert")
	smith.slot = "magnifier"
	smith._refresh()
	smith._fit(_part("magnifier_3x"))
	t.check(smith.trial.parts.has("magnifier"),"fits paired option")
	smith.slot = "optic"
	smith._refresh()
	t.check(ItemDB.display_name("part_scope_6x") not in _buttons(smith.rows),"incompatible parent hidden")
	smith._remove()
	t.check(not smith.trial.parts.has("magnifier"),"explicit removal includes child")
	t.eq(smith.category.item_count,WeaponParts.editor_slots(smith.trial).size(),"magnifier gone, riser remains")
	smith._slot(riser_index)
	t.check(_buttons(smith.rows).is_empty() and not smith.preview.rails.visible,"empty category cannot move a sight")
	await _editor_photo("riser_empty")
	smith._slot(riser_index - 1)
	smith._fit(_part("scope_6x"))
	smith._slot(riser_index)
	t.eq(_buttons(smith.rows).count(ItemDB.display_name("part_m249_riser")),1,"compatible riser offered once")
	smith._fit(_part("m249_riser"))
	t.check(smith.trial.parts.has("riser") and not smith.remove_button.disabled,"riser installed")
	await _editor_photo("riser_fitted")
	smith._remove()
	t.check(not smith.trial.parts.has("riser") and smith.trial.parts.has("optic"),"remove only the riser")
	smith._slot(riser_index - 1)
	smith._remove()
	var times := []
	for i in 24:
		var started := Time.get_ticks_usec()
		smith._browse()
		times.append(Time.get_ticks_usec()-started)
		await t.get_tree().process_frame
	times.sort()
	print("GUNSMITH open optic rows, 24 warmed builds (us) median ",times[12]," p95 ",times[22])
	smith.free()
	piece.free()
	Profile.delete_save()

func _editor_photo(name: String) -> void:
	var dir := OS.get_environment("LH_COMP_CAPTURE")
	if dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	for i in 8:
		await RenderingServer.frame_post_draw
	var image := t.get_viewport().get_texture().get_image() as Image
	if OS.get_environment("LH_STUDIO_REVIEW") == "1":
		t.eq(image.save_png(dir.path_join(name+".png")),OK,"studio capture")
		return
	t.eq(image.save_jpg(dir.path_join(name+".jpg"),.95),OK,"editor capture")

func _buttons(node: Control) -> Array:
	var names := []
	for b in node.find_children("*","Button",true,false):
		names.append(b.text.get_slice("\n",0))
	return names

## Independent factory snapshot from item definitions, slot dependencies and
## rail bounds. A catalog change needs a reviewed update to this fixture.
func test_compatibility_catalog() -> void:
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/attachment_options.json"))
	var hosts := ItemDB.items.keys().filter(func(id): return ItemDB.weapon(id).has("slots"))
	var parts := ItemDB.items.keys().filter(func(id): return ItemDB.get_def(id).has("part"))
	t.eq(hosts.size(),fixture.size(),"fixture covers every host including the fixed launcher")
	var accepted := 0
	for id in hosts:
		t.check(fixture.has(id),"missing fixture " + id)
		if not fixture.has(id):
			continue
		var gun := ItemStack.create(id)
		var saved := gun.to_dict()
		t.eq(WeaponParts.validate_build(gun),"",id+" factory build")
		t.eq(WeaponParts.slots(gun).size(),fixture[id].size(),id+" factory slot count")
		for slot in WeaponParts.ORDER:
			var expected: Array = fixture[id].get(slot,[])
			var actual := WeaponParts.compatible_ids(gun,slot)
			actual.sort()
			t.eq(actual,expected,id+" "+slot+" candidates")
			for key in parts:
				var part := ItemStack.create(key)
				var result := WeaponParts.evaluate(gun,slot,part)
				t.eq(result.code == "ok",key in expected,"%s %s %s / %s" % [id,slot,key,result.code])
				if result.code == "ok":
					accepted += 1
					var copy := ItemStack.from_dict(saved)
					var bag := _grid()
					bag.add_auto(part)
					t.eq(WeaponParts.fit(copy,part,[bag]),"",key+" can be committed")
					t.eq(copy.parts.get(slot),part,key+" installed by identity")
					t.eq(WeaponParts.validate_build(copy),"",key+" valid outcome")
					t.eq(WeaponParts.signature(ItemStack.from_dict(copy.to_dict())),WeaponParts.signature(copy),key+" round trip")
		t.eq(gun.to_dict(),saved,"enumeration is pure")
	print("COMPATIBILITY ", hosts.size(), " hosts x ", WeaponParts.ORDER.size(), " slots x ", parts.size(), " parts, ",accepted," factory fits")

func test_compatibility_dependencies() -> void:
	var gun := ItemStack.create("rifle_ak47")
	var bag := _grid()
	t.eq(_fit(gun,"ak_zenit_liderhg",bag),"","under rail opens")
	t.eq(_fit(gun,"afg_hera",bag),"","long grip fits")
	var short := _part("ak_handguard_wood")
	var grip: ItemStack = gun.parts.under
	t.check(WeaponParts.returns_hint(gun,"handguard",short).contains(ItemDB.display_name(grip.id)),"disclose dependent return")
	bag.add_auto(short)
	t.eq(WeaponParts.fit(gun,short,[bag]),"","supported furniture swap")
	t.check(bag.contains(grip) and not gun.parts.has("under"),"unsupported grip returns")
	t.eq(_fit(gun,"ak_zenit_liderhg",bag),"","special handguard fits")
	t.eq(_fit(gun,"ak_zenit_rl1",bag),"","named child fits")
	t.eq(WeaponParts.evaluate(gun,"handguard",short).code,"dependent","explicit requirement cannot be bypassed")
	t.eq(WeaponParts.evaluate(gun,"under",ItemStack.create("unknown")).code,"unknown","unknown item fails closed")
	t.eq(WeaponParts.evaluate(gun,"under",short).code,"slot","exact target is mandatory")
	var loaded := ItemStack.create("rifle_vss")
	loaded.rounds = 1
	t.eq(WeaponParts.validate_build(loaded),"","a loaded build is valid")
	t.eq(WeaponParts.compatible_ids(loaded,"magazine"),[],"loaded magazine cannot be changed")

func test_compatibility_recovery() -> void:
	var gun := ItemStack.create("rifle_m16_service")
	var broken := gun.to_dict()
	broken.parts.muzzle = {"id":"part_missing","finish":"tan","fir":true}
	var held := ItemStack.from_dict(broken)
	t.eq(held.to_dict().parts.muzzle,broken.parts.muzzle,"unknown record retained without substituting factory")
	t.check(not held.parts.has("muzzle") and WeaponParts.validate_build(held) != "","unknown record stays inert")
	t.eq(WeaponParts.compatible_ids(held,"muzzle"),[],"do not overwrite unresolved data")
	Profile.new_profile()
	Profile.stash = _grid()
	var bad := _part("vss_scope")
	bad.finish = "tan"
	bad.found_in_raid = true
	gun.parts.optic = bad
	Profile.stash.add_auto(gun)
	var save := Profile.to_dict()
	t.check(not preload("res://scripts/coop/manifest.gd").item(gun.to_dict(),0),"host rejects wrong model")
	Profile.from_dict(save)
	Profile.from_dict(Profile.to_dict())
	t.eq(Profile.stash.count_of(bad.id),1,"one return across repeated restores")
	for s in Profile.stash.stacks():
		if s.id == gun.id:
			t.eq(WeaponParts.validate_build(s),"","repaired build")
		if s.id == bad.id:
			t.check(s.found_in_raid and s.finish == "tan","returned part keeps its state")
	Profile.delete_save()

func test_ak105_loose_rail_refund() -> void:
	Profile.new_profile()
	var save := Profile.to_dict()
	var before := Profile.currency
	save.stash.entries.append({"item":{"id":"part_aks74u_rail"},"x":0,"y":0,"r":false})
	Profile.from_dict(save)
	t.eq(Profile.currency, before + 295, "refund loose AK-105 rail")
	t.check(not Profile.flags.has("rail_returns"), "retired rail never waits for restoration")
	Profile.from_dict(Profile.to_dict())
	t.eq(Profile.currency, before + 295, "refund once")
	Profile.delete_save()

func test_missing_loose_attachments() -> void:
	Profile.new_profile()
	var save := Profile.to_dict()
	var item := {"id":"part_unavailable","finish":"tan","fir":true}
	var row := {"item":item,"x":0,"y":0,"r":false}
	save.stash.entries.append(row)
	save.loadout.pockets.entries.append(row)
	var interrupted := save.duplicate(true)
	interrupted.raid_in_progress = true
	t.eq(SaveMigration.missing_loose_attachments(interrupted,{}),[item],"do not recover lost MIA gear")
	Profile.from_dict(save)
	t.check(Profile.flags.get("attachment_missing_notice",false),"tell the owner about held records")
	Profile.from_dict(Profile.to_dict())
	t.eq(Profile.flags.get("rail_returns",[]),[item,item],"preserve both records once")
	var restored := Profile.to_dict()
	restored.flags.rail_returns[0].id = "part_red_dot"
	var before := Profile.stash.count_of("part_red_dot_micro")
	Profile.from_dict(restored)
	Profile.from_dict(Profile.to_dict())
	t.eq(Profile.stash.count_of("part_red_dot_micro"),before+1,"restored alias returned exactly once")
	t.eq(Profile.flags.get("rail_returns",[]),[item],"remaining unknown record retained")
	Profile.delete_save()

func test_compatibility_storage() -> void:
	var gun := ItemStack.create("rifle_mcx")
	var source := _grid()
	var carrier := _grid()
	var part := _part("holo_compact")
	source.add_auto(part)
	carrier.add_auto(gun)
	carrier.max_weight = gun.total_weight()
	var original := carrier.to_dict()
	var origin := source.to_dict()
	var signals := []
	source.changed.connect(func(): signals.append("source"))
	carrier.changed.connect(func(): signals.append("carrier"))
	t.check(WeaponParts.fit(gun,part,[source,carrier]) != "","carrier mass checked after assembly")
	t.eq(carrier.to_dict(),original,"failed install preserves gun and cells")
	t.eq(source.to_dict(),origin,"failed install preserves original stack and rotation")
	t.eq(signals,[],"no intermediate signals escape")
	carrier.max_weight += part.total_weight()
	t.eq(WeaponParts.fit(gun,part,[source,carrier]),"","within capacity")
	t.eq(signals.size(),2,"single update per affected grid")
	t.eq(WeaponParts.remove(gun,"optic",[carrier]),"","removal in same full carrier is weight neutral")
	t.check(carrier.contains(part),"returned stack retains identity")

func test_compatibility_inventory_images() -> void:
	var dir := OS.get_environment("LH_COMP_CAPTURE")
	if dir != "" and DisplayServer.get_name() != "headless":
		await preload("res://tools/weapons/attachments/editor_review.gd").new().capture(t,dir)

## Run twice with the same external capture directory and a fresh Godot
## process. The runner always uses its own process-specific save path.
func test_compatibility_restart() -> void:
	var dir := OS.get_environment("LH_COMP_CAPTURE")
	var stage := OS.get_environment("LH_COMP_RESTART")
	if dir == "" or stage not in ["save","load"]:
		return
	var fixture := dir.path_join("attachment_fixture.json")
	var scratch := ProjectSettings.globalize_path(Profile.save_path)
	if stage == "save":
		Profile.new_profile()
		Profile.stash = _grid()
		var host := ItemStack.create("rifle_slr")
		t.check(Profile.stash.add_auto(host),"store test weapon")
		t.eq(WeaponParts.remove(host,"rear",[Profile.stash]),"","open optic socket")
		for id in ["grip_angled","red_dot_micro","magnifier_3x"]:
			t.eq(_fit(host,id,Profile.stash),"","fit "+id)
		host.parts.optic.found_in_raid = true
		host.custom_name = "Restart fixture"
		t.check(Profile.save(),"write test save")
		t.eq(DirAccess.copy_absolute(scratch,fixture),OK,"export disposable fixture")
	else:
		t.eq(DirAccess.copy_absolute(fixture,scratch),OK,"import disposable fixture")
		t.check(Profile.load_save(),"open test save after process restart")
	var found := Profile.stash.stacks().filter(func(s): return s.custom_name == "Restart fixture")
	t.eq(found.size(),1,"one weapon")
	if found.size() != 1:
		return
	var gun: ItemStack = found.front()
	t.eq(WeaponParts.validate_build(gun),"","restored layout")
	t.check(not gun.parts.has("rear") and gun.parts.optic.found_in_raid,"empty slot and ownership preserved")
	t.eq(gun.parts.under.id,"part_grip_angled","grip retained")
	t.eq(gun.parts.magnifier.id,"part_magnifier_3x","paired sight retained")
	var modify := WeaponModPanel.new()
	t.add_child(modify)
	modify.setup(gun,Profile.loadout,Profile.stash,null)
	modify._select("optic")
	await _editor_photo("restart_"+stage)
	modify.free()
	Profile.delete_save()

func test_compatibility_mixed_claims() -> void:
	var receiver := Loadout.new()
	var gun := ItemStack.create("rifle_ak47")
	var bag := _grid()
	t.eq(_fit(gun,"ak_zenit_liderhg",bag),"","fit guard")
	t.eq(_fit(gun,"grip_angled",bag),"","fit grip")
	receiver.equip("primary",gun)
	gun.parts.handguard.raid_origin = "2"
	var parcels := Coop.Escrow.partition(receiver,"1",{})
	t.eq(parcels.size(),2,"borrowed parent detaches its dependent grip")
	t.eq(WeaponParts.validate_build(gun),"","no orphan after escrow partition")
	for row in parcels:
		t.eq(row.source,"2" if row.item.id == "part_ak_zenit_liderhg" else "","correct claim owner")
	var loaded := ItemStack.create("smg_ghm9")
	loaded.parts.magazine.raid_origin = "2"
	loaded.rounds = 3
	receiver.unequip("primary")
	receiver.equip("primary",loaded)
	parcels = Coop.Escrow.partition(receiver,"1",{})
	t.eq(loaded.rounds,0,"unseated rounds are returned")
	t.eq(parcels.size(),2,"magazine and loose rounds remain accounted for")
	t.eq(WeaponParts.validate_build(loaded),"","can still restore the stripped build")
	var ammo := 0
	for row in parcels:
		if row.item.id == loaded.ammo_type:
			ammo += row.item.count
			t.eq(row.source,"","rounds stay with the correct owner")
	t.eq(ammo,3,"no duplication")
