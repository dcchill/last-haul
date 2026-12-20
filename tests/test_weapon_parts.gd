extends RefCounted
## Swappable weapon parts: the M4 and M16, what fits what, and what it does.

var t

const GUNS := ["rifle_m4_carbine", "rifle_m16_service"]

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

func _bare(id := "rifle_m4_carbine") -> ItemStack:
	var s := ItemStack.create(id)
	s.parts.clear()
	return s

func _build(barrel: String, handguard: String, extra := []) -> ItemStack:
	var s := _bare()
	var g := _grid()
	for id in [barrel, handguard, "stock_m4"] + extra:
		t.eq(_fit(s, id, g), "", "%s goes on" % id)
	return s

func test_factory_builds() -> void:
	for id in GUNS:
		var s := ItemStack.create(id)
		t.eq(s.parts.keys().size(), 4, "%s comes complete" % id)
		for slot in s.parts:
			t.eq(WeaponParts.part_of(s.parts[slot]).slot, slot, "%s part is in its own slot" % id)
			t.eq(WeaponParts.refusal(s, s.parts[slot]), "", "%s factory %s fits" % [id, slot])
		t.eq(WeaponParts.sight_kind(s), "iron", "%s has iron sights" % id)
		t.eq(ItemDB.buy_price(id), s.total_value(), "%s is priced complete" % id)
	var m4 := ItemStack.create("rifle_m4_carbine")
	var w := WeaponParts.effective(m4)
	for k in ["recoil_v", "spread_ads", "noise"]:
		t.eq(float(w[k]), float(m4.def().weapon[k]), "factory M4 %s is the base value" % k)
	# The carry handle's own catalog entry costs 2% ergonomics.
	t.check(is_equal_approx(float(w.ads_time), float(m4.def().weapon.ads_time) / 0.98), "factory M4 aim time carries only the handle")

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

func test_parts_swap_between_the_two_rifles() -> void:
	var a := ItemStack.create("rifle_m4_carbine")
	var b := ItemStack.create("rifle_m16_service")
	var bench := _grid()
	for slot in ["barrel", "stock", "rear"]:
		for s in [a, b]:
			if s.parts.has(slot):
				t.eq(WeaponParts.remove(s, slot, [bench]), "", "%s comes off" % slot)
	t.check(a.parts.is_empty() and b.parts.is_empty(), "both are stripped: handguards left with the barrels")
	var all: Array = bench.stacks()
	for pass_ in 3:
		for p in all:
			var want := "16" if p.id in ["part_barrel_20", "part_handguard_m16", "part_stock_m16"] else "4"
			var target: ItemStack = a if want == "16" else b
			var slot: String = WeaponParts.part_of(p).slot
			if bench.contains(p) and not target.parts.has(slot):
				WeaponParts.fit(target, p, [bench])
	t.eq(a.parts.barrel.id, "part_barrel_20", "M4 took the rifle barrel")
	t.eq(a.parts.handguard.id, "part_handguard_m16", "and the M16 handguard")
	t.eq(a.parts.stock.id, "part_stock_m16", "and the M16 stock")
	t.eq(b.parts.barrel.id, "part_barrel_145", "M16 took the carbine barrel")
	t.eq(b.parts.handguard.id, "part_handguard_m4", "and the M4 handguard")
	t.eq(String(WeaponParts.effective(a).mode), "auto", "the M4 receiver is still automatic")
	t.eq(String(WeaponParts.effective(b).mode), "burst", "the M16 receiver still fires bursts")

func test_fit_rules() -> void:
	var s := _bare()
	var g := _grid()
	t.eq(_fit(s, "handguard_m4", g), "Fit a barrel first", "no handguard without a barrel")
	t.check(_fit(s, "suppressor", g) != "", "no suppressor without a barrel")
	_fit(s, "barrel_145", g)
	t.check(_fit(s, "handguard_m16", g) != "", "the long handguard needs the long barrel")
	t.eq(_fit(s, "handguard_m4", g), "", "the short one fits")
	t.check(_fit(s, "barrel_20", g).begins_with("Remove"), "a barrel the handguard cannot use is refused")
	t.check(_fit(s, "grip_angled", g) != "", "no rails on the plain handguard")
	_fit(s, "carry_handle", g)
	t.check(_fit(s, "red_dot_micro", g).contains("in the way"), "the carry handle blocks an optic")
	t.check(WeaponParts.refusal(ItemStack.create("rifle_ak47"), _part("stock_m4")) != "", "the AK takes no AR-15 stock")
	t.eq(WeaponParts.slots(ItemStack.create("rifle_ak47")), ["handguard", "stock", "mount", "grip", "muzzle", "magazine"], "a wooden AK has no rails")

func test_railed_handguards_open_slots() -> void:
	for h in ["handguard_ris", "handguard_slim"]:
		var s := _build("barrel_145", h)
		t.check("under" in WeaponParts.slots(s) and "side" in WeaponParts.slots(s), "%s opens rails" % h)
		var g := _grid()
		for grip in ["grip_angled", "grip_vertical", "hand_stop", "weapon_light"]:
			t.eq(_fit(s, grip, g), "", "%s fits %s" % [grip, h])
	t.check(not "under" in WeaponParts.slots(ItemStack.create("rifle_m4_carbine")), "the plain handguard does not")

func test_removal_takes_what_was_mounted_to_it() -> void:
	var s := _build("barrel_145", "handguard_ris", ["grip_angled", "weapon_light", "suppressor"])
	s.found_in_raid = true
	var g := _grid()
	t.eq(WeaponParts.remove(s, "barrel", [g]), "", "the barrel comes off")
	t.eq(s.parts.keys(), ["stock"], "with the handguard, grip, light and suppressor")
	t.eq(g.stacks().size(), 5, "all of them kept")
	t.check(g.stacks().all(func(p): return p.found_in_raid), "parts of a found gun are found too")

func test_removal_is_all_or_nothing() -> void:
	var s := _build("barrel_145", "handguard_ris", ["grip_angled"])
	var before := WeaponParts.signature(s)
	var small := _grid(3, 1)
	t.eq(WeaponParts.remove(s, "barrel", [small]), "No room for what comes off", "no room is refused")
	t.eq(WeaponParts.signature(s), before, "the weapon is unchanged")
	t.check(small.is_empty(), "and nothing was left behind")
	var swap := _part("handguard_m4")
	var tight := _grid(2, 1)
	tight.add_auto(swap)
	t.check(WeaponParts.fit(s, swap, [tight]) != "", "a swap with no room for the grip is refused")
	t.check(tight.contains(swap) and WeaponParts.signature(s) == before, "and rolled back")

func test_missing_parts_matter() -> void:
	var full := WeaponParts.effective(ItemStack.create("rifle_m4_carbine"))
	var s := ItemStack.create("rifle_m4_carbine")
	s.parts.erase("stock")
	t.check(float(WeaponParts.effective(s).recoil_v) > float(full.recoil_v) * 1.5, "no stock kicks hard")
	s = ItemStack.create("rifle_m4_carbine")
	s.parts.erase("barrel")
	t.check(not WeaponParts.has_barrel(s), "a stripped gun knows it has no barrel")
	t.check(WeaponParts.has_barrel(ItemStack.create("rifle_ak47")), "other guns always have one")

func test_optic_hides_and_restores_irons() -> void:
	var s := _build("barrel_145", "handguard_ris", ["flip_sights"])
	var rear: ItemStack = s.parts.rear
	var before := WeaponModels.build_stack(s)
	s.parts.optic = _part("scope_6x")
	var with_scope := WeaponModels.build_stack(s)
	t.eq(s.parts.rear, rear, "rendering leaves the rear item equipped")
	t.check(with_scope.has_node("Optic/ScopeLens"), "the optic supplies the lens")
	t.check(_meshes(with_scope.get_node("Body")) < _meshes(before.get_node("Body")),
			"iron meshes disappear from the body")
	s.parts.erase("optic")
	var restored := WeaponModels.build_stack(s)
	t.eq(_meshes(restored), _meshes(before), "iron meshes return after removing the optic")
	t.eq(restored.get_node("Sight").position, before.get_node("Sight").position, "iron marker returns")
	before.free()
	with_scope.free()
	restored.free()

func test_sights() -> void:
	var s := ItemStack.create("rifle_m4_carbine")
	s.parts.erase("rear")
	t.eq(WeaponParts.sight_kind(s), "none", "no rear sight")
	t.eq(WeaponParts.sight_kind(_build("barrel_145", "handguard_slim", ["carry_handle"])), "none", "the slim handguard has no front post")
	t.eq(WeaponParts.sight_kind(_build("barrel_145", "handguard_slim", ["flip_sights"])), "iron", "flip-ups bring their own")
	t.eq(WeaponParts.sight_kind(_build("barrel_145", "handguard_m4", ["flip_sights"])), "none", "but need a rail for it")
	var dot := _build("barrel_145", "handguard_m4", ["red_dot_micro"])
	t.eq(WeaponParts.sight_kind(dot), "dot", "red dot")
	t.check(not WeaponParts.irons(dot), "with nothing to fall back on")
	var holo := _build("barrel_145", "handguard_slim", ["holo_compact"])
	t.eq(WeaponParts.sight_kind(holo), "dot", "holographic sight uses the electronic dot optic")
	var six := _build("barrel_145", "handguard_slim", ["scope_6x"])
	t.eq(WeaponParts.sight_kind(six), "scope", "6x optic uses the scope overlay")
	t.eq(WeaponParts.zoom_range(six), Vector2(6, 6), "6x scope is fixed")
	var variable := _build("barrel_145", "handguard_slim", ["scope_1_4x"])
	t.eq(WeaponParts.zoom_range(variable), Vector2(1, 4), "variable scope zoom range")

func test_effects() -> void:
	var plain := WeaponParts.effective(_build("barrel_145", "handguard_ris"))
	var quiet := WeaponParts.effective(_build("barrel_145", "handguard_ris", ["suppressor"]))
	t.check(bool(quiet.suppressed) and not bool(plain.suppressed), "suppressed only with a suppressor")
	t.check(float(quiet.noise) <= float(plain.noise) * 0.601, "it carries less far")
	t.check(float(WeaponParts.effective(_build("barrel_145", "handguard_ris", ["grip_vertical"])).recoil_v) < float(plain.recoil_v), "a vertical grip tames recoil")
	var bipod := _build("barrel_145", "handguard_ris", ["bipod"])
	t.check(WeaponParts.bipod_braced(bipod, true, true, 0.0), "crouched and stationary bipod is braced")
	t.check(not WeaponParts.bipod_braced(bipod, false, true, 0.0), "standing bipod is unbraced")
	t.check(not WeaponParts.bipod_braced(bipod, true, true, 0.2), "moving bipod is unbraced")
	t.check(not WeaponParts.bipod_braced(bipod, true, false, 0.0), "airborne bipod is unbraced")
	var a := ItemStack.create("rifle_m4_carbine")
	var w := a.total_weight()
	WeaponParts.remove(a, "stock", [_grid()])
	t.check(a.total_weight() < w, "taking a part off takes its weight off")

func test_save_round_trip() -> void:
	var s := _build("barrel_20", "handguard_slim", ["flip_sights", "red_dot_micro", "hand_stop", "weapon_light", "suppressor"])
	var back := ItemStack.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.eq(WeaponParts.signature(back), WeaponParts.signature(s), "a build survives saving")
	var none := ItemStack.from_dict(JSON.parse_string(JSON.stringify(_bare().to_dict())))
	t.check(none.parts.is_empty(), "a stripped gun stays stripped")
	var old := ItemStack.create("rifle_ak47").to_dict()
	old.erase("parts")
	t.eq(ItemStack.from_dict(old).parts.keys(), ["handguard", "stock"], "a save without a parts list keeps the factory furniture")

func _checkpoint_meshes(root: Node) -> int:
	var count := 0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var mat := mi.get_active_material(0) as StandardMaterial3D
		if mat and mat.albedo_texture and mat.albedo_texture.resource_path.ends_with("/checkpoint_albedo.png"):
			count += 1
	return count

func _checkpoint_handle_meshes(root: Node) -> int:
	var count := 0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.get_active_material(0).resource_name != "CheckpointHandle":
			continue
		count += 1
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as StandardMaterial3D
			t.check(mat.albedo_color.v < 1.0 and mat.albedo_texture != null, "M4 handle retains tinted trim detail")
	return count

func _imported_m4_meshes(root: Node) -> int:
	var count := 0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.get_active_material(0).resource_name in ["CranshBody", "CranshFurniture"]:
			count += 1
	return count

func test_checkpoint_art() -> void:
	var item := ItemStack.create("rifle_m4_carbine")
	var factory := WeaponModels.build_stack(item)
	t.eq(_checkpoint_handle_meshes(factory), 2, "M4 handle and aperture match the body finish")
	for group in ["Mag", "Action", "Trigger"]:
		t.eq(_imported_m4_meshes(factory.get_node(group)), 1, "M4 animates the imported " + group)
	t.check(not factory.has_node("Optic") and factory.get_meta("sight_kind") == "iron", "No default red dot")
	var initial := _imported_m4_meshes(factory)
	factory.free()
	for slot in ["stock", "handguard"]:
		var part: ItemStack = item.parts[slot]
		item.parts.erase(slot)
		var stripped := WeaponModels.build_stack(item)
		t.eq(_imported_m4_meshes(stripped), initial - 1, "M4 %s art detaches" % slot)
		stripped.free()
		var loose := ItemModels.build_stack(part)
		t.eq(_checkpoint_meshes(loose), 1, "loose M4 %s uses checkpoint atlas" % slot)
		loose.free()
		item.parts[slot] = part
	item.parts.erase("rear")
	for id in ["red_dot_micro", "scope_6x", "holo_compact", "scope_1_4x"]:
		item.parts.optic = _part(id)
		var modified := WeaponModels.build_stack(item)
		t.eq(_imported_m4_meshes(modified), initial, "M4 keeps the imported model with " + id)
		t.check(modified.has_meta("cransh") and modified.has_node("Optic"), "Animated M4 with " + id)
		var base := _aabb(modified.get_node("Optic")).position.y
		t.check(base <= 0.0375 and base > 0.031, "%s touches the M4 rail (%.4f)" % [id, base])
		modified.free()
	var other := WeaponModels.build_stack(ItemStack.create("rifle_m16_service"))
	t.eq(_checkpoint_meshes(other), 0, "M16 keeps its own art")
	t.eq(_checkpoint_handle_meshes(other), 0, "M16 keeps the shared handle finish")
	other.free()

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
		t.check(tris >= 25000 and tris <= 60000, "%s tri budget (%d)" % [id, tris])
		w.free()
	var m4 := WeaponModels.build_stack(ItemStack.create("rifle_m4_carbine"))
	var box := _aabb(m4)
	t.check(absf(box.size.z - 0.84) < 0.01, "M4 is 0.84 m (%.3f)" % box.size.z)
	t.check(absf(m4.get_node("Muzzle").position.z - box.position.z) < 0.002, "muzzle marker is at the tip")
	m4.free()
	var s := _build("barrel_145", "handguard_ris", ["grip_vertical", "weapon_light", "suppressor", "red_dot_micro"])
	var full := WeaponModels.build_stack(s)
	t.check(full.get_node_or_null("Light") is Node3D, "the light has its beam marker")
	t.eq(String(full.get_meta("sight_kind")), "dot", "the model knows about the dot")
	t.check(absf(full.get_node("Muzzle").position.z - _aabb(full).position.z) < 0.002, "the muzzle moves to the suppressor")
	full.free()
	var optics := _build("barrel_145", "handguard_slim", ["scope_6x", "bipod", "laser_sight"])
	full = WeaponModels.build_stack(optics)
	t.eq(String(full.get_meta("sight_kind")), "scope", "scope module enables the scope view")
	t.check(full.get_node_or_null("Sight") is Marker3D and full.get_node_or_null("Laser") is Marker3D, "optic and laser markers load")
	full.free()
	var holo := WeaponModels.build_stack(_build("barrel_145", "handguard_slim", ["holo_compact"]))
	t.eq(String(holo.get_meta("sight_kind")), "dot", "holographic optic keeps the dot HUD")
	holo.free()
	var bare := WeaponModels.build_stack(_bare())
	t.check(bare.get_node_or_null("Muzzle") is Node3D and bare.get_node_or_null("GripL") is Node3D, "a stripped gun still builds")
	bare.free()

func _aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = Transform3D(Basis.IDENTITY, mi.get_parent().position) * (mi.transform * mi.mesh.get_aabb())
		out = b if first else out.merge(b)
		first = false
	return out

func test_modify_panel() -> void:
	var l := Loadout.new()
	var s := ItemStack.create("rifle_m4_carbine")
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
	for gun in ["rifle_ak47", "smg_hornet", "rifle_rem700", "shotgun_farmhand", "pistol_p9", "rifle_galil", "rifle_m4_carbine"]:
		for id in ItemDB.items:
			var d: Dictionary = ItemDB.items[id]
			if not d.has("part") or not d.part.slot in ["muzzle", "under", "side", "optic"]:
				continue
			var s := ItemStack.create(gun)
			# Rails come from the handguard on the modular rifles.
			var rail := {"rifle_galil": "part_galil_handguard_modern", "rifle_m4_carbine": "part_handguard_ris"}
			if rail.has(gun):
				s.parts["handguard"] = ItemStack.create(rail[gun])
			if gun == "rifle_m4_carbine":
				s.parts.erase("rear")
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
