extends RefCounted
## The Eidolon M-77 Parallax: its definition and balance against the Model 700, model, attachment rules,
## integrated suppressor, damage scaling, thermal optic logic (modes, battery, optical condition, display),
## thermal signatures, E-Frame stabilization, persistence, and the rifle working in a raid.
## The rendering itself (occlusion, the player's view) is checked by tests/thermal_occlusion.tscn.

var t

const ID := "rifle_parallax"

func _rifle() -> ItemStack:
	var s := ItemStack.create(ID)
	s.ammo_type = "ammo_762"
	return s

func _grid() -> InvGrid:
	return InvGrid.new(10, 10)

func _fit(s: ItemStack, id: String) -> String:
	var g := _grid()
	var p := ItemStack.create(id)
	g.add_auto(p)
	return WeaponParts.fit(s, p, [g])

# ------------------------------------------------------------------ definition and balance

func test_definition_matches_the_brief() -> void:
	var d := ItemDB.get_def(ID)
	var w := ItemDB.weapon(ID)
	t.eq(String(d.rarity), "legendary", "legendary")
	t.check(bool(d.get("boss_only", false)), "boss only")
	t.eq(float(d.weight), 5.8, "5.8 kg")
	t.eq(int(w.mag), 5, "five rounds")
	t.eq(String(w.mode), "pump", "manually cycled")
	t.eq(String(w.cycle_sfx), "bolt", "bolt action")
	t.eq(String(w.reload_style), "mag", "magazine fed")
	t.eq(float(w.reload), 3.0, "tactical reload")
	t.eq(float(w.reload_empty), 3.6, "empty reload")
	t.eq(float(w.ads_time), 0.45, "ADS time")
	t.check(absf(60.0 / float(w.rpm) - 1.25) < 0.01 and absf(0.18 + float(w.cycle) - 1.25) < 0.01, "shots 1.25 s apart")
	t.eq(String(w.caliber), String(ItemDB.weapon("rifle_rem700").caliber), "reuses the 7.62 rifle round")
	t.eq(WeaponParts.zoom_steps(_rifle()), [2.0, 4.0, 8.0], "2x, 4x and 8x")

func test_balanced_against_the_model_700() -> void:
	var p := ItemDB.weapon(ID)
	var m := ItemDB.weapon("rifle_rem700")
	t.check(absf(float(p.recoil_v) / float(m.recoil_v) - 0.85) < 0.01, "85 % of the sniper's recoil")
	t.check(absf(float(p.recoil_h) / float(m.recoil_h) - 0.85) < 0.01, "85 % sideways too")
	t.eq(float(p.sway), 0.8, "80 % sway (the Model 700 has none set, so 1.0)")
	t.check(absf(float(p.handling) / float(m.handling) - 1.15) < 0.01, "115 % handling")
	t.check(absf(float(p.noise) / float(m.noise) - 0.4) < 0.01, "40 % of the unsuppressed sniper's audible radius")
	var scale := WeaponParts.damage_scale(p)
	t.check(absf(float(ItemDB.ammo("ammo_762").damage) * scale - 115.0) < 0.01, "115 damage with the standard round")
	t.eq(WeaponParts.damage_scale(m), 1.0, "other weapons keep their ammunition's damage")

func test_reliability_profile_is_stricter() -> void:
	var p := ThermalDB.weapon_profile(ID)
	var m := ThermalDB.weapon_profile("rifle_rem700")
	t.check(not p.is_empty(), "the rifle has a reliability profile")
	t.check(bool(p.manual), "manual action: no gas stoppages")
	t.check(float(p.foul_mult) > float(m.foul_mult) and float(p.dry_mult) > float(m.dry_mult), "harder to keep running")
	t.check(float(p.cold_ok) > float(m.cold_ok), "tighter tolerances suffer in the cold sooner")

# ------------------------------------------------------------------ model and parts

func test_model_builds_with_its_integrated_scope() -> void:
	var s := _rifle()
	var m := WeaponModels.build_stack(s)
	for n in ["Body", "Mag", "Action", "Trigger", "Muzzle", "Sight", "GripR", "GripL", "Optic"]:
		t.check(m.get_node_or_null(n) != null, "model has %s" % n)
	t.eq(String(m.get_meta("sight_kind")), "scope", "sighted through its scope")
	var optic := m.get_node("Optic")
	t.check(optic.get_node_or_null("ScopeLens") != null, "the scope carries the lens marker")
	t.check(optic.has_meta("lens_radius"), "and its lens size")
	var muzzle := (m.get_node("Muzzle") as Node3D).position.z
	t.check(muzzle < -0.6, "the suppressor runs out to the muzzle (%.2f)" % muzzle)
	var tris := 0
	var optic_tris := 0
	var fixed_tris := 0
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var mesh := mi.mesh
		for i in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(i)
			var count := (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			tris += count
			if mi.get_parent() == optic:
				optic_tris += count
			elif mi.get_meta("slot", "") == "muzzle":
				fixed_tris += count
				var shell := mi.transform * mi.get_aabb()
				t.check(absf(shell.position.z - muzzle) < .0001, "fixed shell reaches the original marker")
			var mat := mesh.surface_get_material(i) as BaseMaterial3D
			t.check(arrays[Mesh.ARRAY_TEX_UV] != null and arrays[Mesh.ARRAY_TANGENT] != null,
				"%s surface %d has UVs and tangents" % [mi.name, i])
			t.check(mat != null and mat.albedo_texture != null and mat.normal_enabled and mat.normal_texture != null,
				"%s surface %d has color and normal maps" % [mi.name, i])
	t.eq(optic_tris, 13236, "Whiteout thermal optic")
	t.eq(fixed_tris, 2684, "fixed shroud")
	t.eq(tris - optic_tris - fixed_tris, 37420, "receiver, furniture and animated meshes")
	t.eq(tris, 53340, "complete Whiteout exterior")
	m.free()

func test_parallax_furniture_is_replaced_when_fitted() -> void:
	var factory := WeaponModels.build_stack(_rifle())
	var s := _rifle()
	t.eq(_fit(s, "part_px_stock"), "", "composite stock fitted")
	t.eq(_fit(s, "part_px_stabilizer"), "", "stabilizer fitted")
	var upgraded := WeaponModels.build_stack(ItemStack.from_dict(s.to_dict()))
	var source := (load("res://assets/weapons/parallax/receiver.glb") as PackedScene).instantiate()
	for key in ["StockLower", "CheekPad", "ButtPad", "ElectronicsHousing", "Receiver"]:
		var original := source.find_child(key, true, false) as MeshInstance3D
		t.check(original != null, "source contains " + key)
		if original == null:
			continue
		for model: Node3D in [factory, upgraded]:
			var copies := 0
			for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh == original.mesh:
					copies += 1
			t.eq(copies, 1 if model == factory or key == "Receiver" else 0, "factory copies of " + key)
	source.free()
	upgraded.free()
	factory.free()

func test_parallax_sensor_keeps_fixed_shell() -> void:
	var s := _rifle()
	t.eq(_fit(s, "part_px_thermal"), "", "enhanced sensor fitted")
	var restored := ItemStack.from_dict(s.to_dict())
	var m := WeaponModels.build_stack(restored)
	t.check(not restored.parts.has("muzzle"), "fixed shell adds no inventory item")
	t.eq(m.find_children("ScopeLens", "Marker3D", true, false).size(), 1, "only the active optic has a lens")
	var shells := 0
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.get_meta("slot", "") == "muzzle":
			shells += 1
	t.eq(shells, 1, "sensor overrides keep exactly one fixed shell")
	m.free()

func test_integrated_parts_cannot_be_replaced_or_doubled() -> void:
	var s := _rifle()
	for id in ["part_scope_6x", "part_red_dot_micro", "part_combat_4x", "part_ghm9_can"]:
		t.check(_fit(s, id) != "", "%s does not fit" % id)
	t.check(WeaponParts.slots(s) == ["stock", "under", "side", "module", "sensor"], "rails and the Eidolon sockets, no optic or muzzle")
	t.check(bool(WeaponParts.effective(s).suppressed), "the suppressor is always there")

func test_optional_attachments_fit_and_keep_the_suppressor() -> void:
	var s := _rifle()
	t.eq(_fit(s, "part_bipod"), "", "bipod on the under rail")
	t.check("side" in WeaponParts.slots(s), "side rail stays available")
	t.check(bool(WeaponParts.effective(s).suppressed), "still suppressed with parts fitted")
	var m := WeaponModels.build_stack(s)
	t.check(m.get_node_or_null("Laser") == null, "no laser on the empty rail")
	t.check(m.get_node_or_null("Optic") != null, "the scope stays")
	m.free()

# ------------------------------------------------------------------ optic logic

func test_raised_scope_tracks_shot_aim_through_viewmodel_motion() -> void:
	Profile.new_profile()
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary", _rifle())
	var player := Player.new()
	player.setup(Profile.loadout, Profile.character)
	t.add_child(player)
	# This fixture places the lens by hand without advancing the chase
	# camera's transition into sights.
	player.view.set_third_person(false)
	var w := player.weapons
	w.ads_t = 1.0
	w._sway_t = 0.7
	var sight := w.model.get_node("Sight") as Marker3D
	var raised_pos := Vector3(0.0, 0.0, -0.05) - sight.position
	for zoom: float in [2.0, 8.0]:
		w._scope_zoom = zoom
		w.model.position = raised_pos
		w._update_scope_camera()
		var aim := -w._scope_camera.global_basis.z
		t.check(aim.angle_to(w._aim_direction()) < 0.00001, "scope center follows shot aim at %dx" % zoom)
		w.model.position.x += 0.01
		w._update_scope_camera()
		t.check(aim.angle_to(-w._scope_camera.global_basis.z) < 0.00001, "lens movement does not pan the raised scope at %dx" % zoom)
		var here := player.global_position
		player.global_position = Vector3(4566.345, 237.624, -5486.754)
		player.head.rotation.y = 0.742
		w._update_scope_camera()
		t.check((-w._scope_camera.global_basis.z).angle_to(w._aim_direction()) < 0.00001, "distant scope keeps shot direction")
		player.head.rotation.y = 0.0
		player.global_position = here
	player.queue_free()
	await t.get_tree().process_frame

func test_modes_and_power() -> void:
	var s := _rifle()
	t.eq(ThermalOptic.available(s, true), ["digital", "white_hot", "black_hot", "gradient"], "four modes powered")
	t.eq(ThermalOptic.available(s, false), [], "nothing electronic without power")
	t.eq(ThermalOptic.shown_mode(s, "gradient", false), ThermalOptic.PASSIVE, "unpowered: the backup glass")
	t.eq(ThermalOptic.next_mode(s, "gradient", true), "digital", "cycling wraps around")
	s.battery = 0.0
	t.check(ThermalOptic.powered(s, true, true), "the optic has no battery to go flat")
	t.check(not ThermalOptic.powered(s, false, true), "switched off is off")
	s.temp_c = -40.0
	t.check(ThermalOptic.powered(s, true, true), "cold doesn't cut power")

func test_no_battery_drain() -> void:
	for mode in ["digital", "white_hot", "black_hot", "gradient"]:
		var s := _rifle()
		ThermalOptic.drain(s, mode, 1000.0)
		t.eq(s.battery, 1.0, "%s uses no battery" % mode)
		t.check(not ThermalOptic.low_battery(s), "no low battery warning")

func test_optic_condition_bands() -> void:
	t.eq(ThermalOptic.band(1.0), "ok", "pristine")
	t.eq(ThermalOptic.band(0.75), "ok", "75 % normal")
	t.eq(ThermalOptic.band(0.6), "noise", "50-74 % visual noise")
	t.eq(ThermalOptic.band(0.3), "clarity", "25-49 % reduced clarity")
	t.eq(ThermalOptic.band(0.1), "failures", "1-24 % intermittent failures")
	t.eq(ThermalOptic.band(0.0), "dead", "0 % dead")
	t.check(float(ThermalOptic.impairment(0.3).blur) > 0.0 and float(ThermalOptic.impairment(0.6).blur) == 0.0, "clarity falls in the third band")
	t.check(float(ThermalOptic.impairment(0.1).fail) > 0.0 and float(ThermalOptic.impairment(0.3).fail) == 0.0, "dropouts only below 25 %")
	var s := _rifle()
	s.optic = 0.0
	t.eq(ThermalOptic.available(s, true), ["digital"], "a dead sensor leaves the daylight channel")

func test_optic_damage_never_stops_the_rifle() -> void:
	var s := _rifle()
	var before := Reliability.chance(s)
	s.optic = 0.0
	t.eq(Reliability.chance(s), before, "stoppage risk ignores the optic")
	ThermalOptic.on_shot(s)
	t.eq(s.optic, 0.0, "wear stops at zero")
	var f := _rifle()
	ThermalOptic.on_holder_hurt(f, 20.0)
	var hit := 1.0 - f.optic
	f.optic = 1.0
	ThermalOptic.on_holder_hurt(f, 20.0, true)
	t.check(1.0 - f.optic > hit and hit > 0.0, "a fall jars the optic harder than a hit")

func test_display_contrast_follows_the_air() -> void:
	t.check(ThermalOptic.span_c(-10.0) < ThermalOptic.span_c(10.0) and ThermalOptic.span_c(10.0) < ThermalOptic.span_c(35.0), "cold narrows the span")
	var cold := ThermalOptic.level(33.0, -5.0) - ThermalOptic.level(-5.0, -5.0)
	var hot := ThermalOptic.level(37.0, 34.0) - ThermalOptic.level(34.0, 34.0)
	t.check(cold > hot * 3.0, "a body stands out far more in the cold (%.2f vs %.2f)" % [cold, hot])
	var plain := ThermalOptic.level(33.0, 15.0) - ThermalOptic.level(15.0, 15.0)
	var flared := ThermalOptic.level(33.0, 15.0, 1.0) - ThermalOptic.level(15.0, 15.0, 1.0)
	t.check(flared < plain * 0.5, "a fire in view flattens everything else")
	t.check(ThermalOptic.apparent_c(35.0, 10.0, 400.0) < ThermalOptic.apparent_c(35.0, 10.0, 20.0), "distance fades heat")
	t.check(ThermalOptic.apparent_c(35.0, 10.0, 100.0, 1.0) < ThermalOptic.apparent_c(35.0, 10.0, 100.0), "rain fades it more")

# ------------------------------------------------------------------ signatures

func _sig(kind: String, temp: float) -> ThermalSignature:
	var s := ThermalSignature.new()
	s.profile = kind
	s.source = func(): return temp
	return s

func test_signature_profiles() -> void:
	var air := 15.0
	# Infected tissue as InfectedThermal settles it at rest: air plus the archetype's metabolism.
	var arch: Dictionary = InfectedThermal.cfg().archetypes
	var human := _sig("human", 0.0)
	var runner := _sig("runner", air + float(arch.runner.metabolic_c))
	var brute := _sig("brute", air + float(arch.brute.metabolic_c))
	var stalker := _sig("stalker", air + float(arch.stalker.metabolic_c))
	var h := human.surface_c(air, 0.0)
	t.check(absf(h - 33.0) < 0.01, "a human reads a steady 33 C")
	t.check(runner.surface_c(air, 0.0) > h, "a runner runs hot")
	t.check(stalker.surface_c(air, 0.0) - air < (h - air) * 0.4, "a stalker barely stands out")
	t.check(brute.irregular() > 0.0 and runner.irregular() == 0.0, "only the brute is patchy")
	var c := _sig("runner", 30.0)
	c.mark_dead(100.0, air)
	var warm := c.surface_c(air, 100.0)
	t.check(c.is_corpse() and c.surface_c(air, 700.0) < warm and c.surface_c(air, 8000.0) - air < 1.0, "a corpse cools toward the air")
	t.eq(c.irregular(), 0.0, "and goes even")
	for s in [human, runner, brute, stalker, c]:
		s.free()

func test_machine_signatures() -> void:
	var on := [true]  # Lambdas capture locals by value; an array is shared.
	var fire := ThermalSignature.new()
	fire.profile = "machine"
	fire.machine_type = "campfire"
	fire.running = func(): return on[0]
	t.check(fire.surface_c(10.0, 0.0) > 300.0 and fire.is_fire(), "a burning fire is very hot")
	on[0] = false
	t.check(absf(fire.surface_c(10.0, 0.0) - 10.0) < 0.01 and not fire.is_fire(), "out, it is the air")
	var cold := ThermalSignature.new()
	cold.profile = "machine"
	cold.machine_type = "cold_unit"
	cold.running = func(): return true
	t.check(cold.surface_c(15.0, 0.0) < 15.0, "refrigeration reads cold")
	fire.free()
	cold.free()

# ------------------------------------------------------------------ E-Frame

func _module(id: String, mods: Dictionary) -> ItemStack:
	ItemDB.items[id] = {"name": id, "category": "armor", "w": 1, "h": 1, "weight": 1.0, "value": 1, "rarity": "epic", "eframe": {"stabilization": mods}}
	return ItemStack.create(id)

func test_eframe_bonuses_do_not_stack() -> void:
	var w := ItemDB.weapon(ID)
	t.eq(EFrame.stabilization([], w), EFrame.NONE, "nothing without a module")
	var a := _module("_test_eframe_a", {"sway": 0.85, "recoil": 0.9, "ads_time": 0.9, "recovery": 0.85})
	var b := _module("_test_eframe_b", {"sway": 0.85, "recoil": 0.9})
	var got := EFrame.stabilization([a], w)
	t.eq(got, {"sway": 0.85, "recoil": 0.9, "ads_time": 0.9, "recovery": 0.85}, "the brief's bonuses")
	t.eq(EFrame.stabilization([a, b], w), got, "two modules do not multiply")
	t.eq(EFrame.stabilization([a], ItemDB.weapon("rifle_rem700")), EFrame.NONE, "only linked weapons benefit")
	var greedy := _module("_test_eframe_c", {"recoil": 0.1, "damage": 5.0})
	var g := EFrame.stabilization([greedy], w)
	t.eq(float(g.recoil), float(EFrame.LIMITS.recoil), "clamped to a sane floor")
	t.check(not g.has("damage"), "never a damage bonus")
	for id in ["_test_eframe_a", "_test_eframe_b", "_test_eframe_c"]:
		ItemDB.items.erase(id)

# ------------------------------------------------------------------ persistence and service

func test_state_persists_through_a_save() -> void:
	var s := _rifle()
	s.rounds = 4
	s.optic = 0.42
	s.battery = 0.37
	s.fouling = 0.3
	var g := _grid()
	var bipod := ItemStack.create("part_bipod")
	g.add_auto(bipod)
	t.eq(WeaponParts.fit(s, bipod, [g]), "", "bipod fitted")
	var back := ItemStack.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.eq(back.rounds, 4, "magazine and chamber")
	t.check(absf(back.optic - 0.42) < 0.002, "optic condition")
	t.check(absf(back.battery - 0.37) < 0.002, "battery charge")
	t.check(absf(back.fouling - 0.3) < 0.002, "mechanical condition")
	t.check(back.parts.has("under") and back.parts.under.id == "part_bipod", "installed attachments")
	Reliability.settle_between_raids(back)
	t.check(absf(back.optic - 0.42) < 0.002 and absf(back.battery - 0.37) < 0.002, "nothing resets at the settlement")
	t.check(not ItemStack.create("rifle_rem700").to_dict().has("optic"), "other weapons save no optic")

func test_battery_and_optic_service() -> void:
	var s := _rifle()
	s.battery = 0.0
	s.optic = 0.2
	var batt := ItemStack.create("maint_battery")
	Reliability.apply_maintenance("battery", s, batt)
	t.check(s.battery > 0.9, "a fresh battery")
	var before := Reliability.neglect(s)
	Reliability.apply_maintenance("optic_repair", s, ItemStack.create("maint_optic_service"))
	t.check(absf(s.optic - 0.8) < 0.001, "the Eidolon module restores the optic")
	t.check(Reliability.neglect(s) < before, "servicing the optic counts as servicing")
	var other := ItemStack.create("rifle_rem700")
	t.check(Reliability.apply_maintenance("optic_repair", other).contains("no optic"), "nothing to service on other rifles")

func test_recovered_rifle_is_never_pristine() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 20:
		var s := _rifle()
		ThermalOptic.roll_recovered(s, rng)
		t.check(s.optic < 1.0 and s.fouling > 0.1, "variable, worn condition")
		t.check(s.rounds >= 0 and s.rounds <= 6, "a plausible magazine")
	var s := _rifle()
	ThermalOptic.roll_recovered(s, rng, 2)
	t.eq(s.rounds, 2, "the magazine reflects the fight")

func test_boss_only() -> void:
	for table in ItemDB.loot_tables:
		for entry in ItemDB.loot_tables[table].entries:
			t.check(String(entry[0]) != ID, "not in the %s table" % table)
	var hub = load("res://scripts/ui/hub.gd")
	for vendor in hub.VENDORS:
		t.check(not ID in hub.VENDORS[vendor], "not sold by %s" % vendor)

# ------------------------------------------------------------------ in a raid

func _raid() -> Raid:
	Profile.new_profile()
	var w := _rifle()
	w.rounds = 5
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary", w)
	var ammo := ItemStack.create("ammo_762", 20)
	Profile.loadout.add_auto(ammo)
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(1, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	return r

func test_fires_cycles_and_is_heard_quietly() -> void:
	var r: Raid = await _raid()
	var pw: PlayerWeapons = r.player.weapons
	var start := Time.get_ticks_msec()
	while pw.state != "idle" and Time.get_ticks_msec() - start < 5000:
		await t.get_tree().process_frame
	t.eq(pw.stack.id, ID, "the Parallax is drawn")
	t.check(pw.thermal.stack == pw.stack, "its optic is live")
	t.check((r.player.camera.cull_mask & ThermalSignature.PROXY_LAYER) == 0, "the player's view never draws signatures")
	var live: Array = r.infected.filter(func(e): return is_instance_valid(e) and e.is_inside_tree())
	t.check(not live.is_empty() and live.all(func(e): return e.thermal_signature != null and e.thermal_signature in ThermalSignature.registry), "every infected carries a signature")
	t.check(ThermalSignature.registry.any(func(s): return s.holder == r.player), "the player has one too")
	Stimuli.recent.clear()
	pw.stack.jam = ""
	pw._rel_rng.seed = 1
	var optic := pw.stack.optic
	var shots := r.ballistics._projectiles.size()
	pw._semi_ready = true
	pw._try_fire()
	t.eq(pw.stack.rounds, 4, "a round fired")
	t.check(r.ballistics._projectiles.size() > shots, "a projectile is in flight")
	if r.ballistics._projectiles.size() > shots:
		t.check(absf(float(r.ballistics._projectiles[-1].dmg) - 115.0) < 0.01, "it carries 115 damage")
	t.check(pw.stack.optic < optic, "recoil wears the optic a little")
	var heard: Array = Stimuli.recent.filter(func(e): return e.kind == "gunshot")
	t.check(heard.size() == 1 and absf(float(heard[0].radius) - 46.0) < 0.01, "heard over 46 m, not silent")
	pw._semi_ready = true
	pw._try_fire()
	t.eq(pw.stack.rounds, 4, "no second shot before the bolt is worked")
	await t.get_tree().create_timer(0.3).timeout
	t.eq(pw.state, "pumping", "the bolt cycles on its own")
	await t.get_tree().create_timer(1.1).timeout
	t.eq(pw.state, "idle", "ready again after the cycle")
	pw._semi_ready = true
	pw._try_fire()
	t.eq(pw.stack.rounds, 3, "and fires again")
	r.queue_free()
	await t.get_tree().process_frame

func test_reload_and_interruption() -> void:
	var r: Raid = await _raid()
	var pw: PlayerWeapons = r.player.weapons
	var start := Time.get_ticks_msec()
	while pw.state != "idle" and Time.get_ticks_msec() - start < 5000:
		await t.get_tree().process_frame
	pw.stack.rounds = 0
	pw.start_reload()
	t.eq(pw.state, "reloading", "reloads from empty")
	t.check(absf(pw.reload_total() - 3.6 * pw._reload_scale) < 0.01, "empty reload time")
	await t.get_tree().create_timer(1.0).timeout
	pw.request_slot("")
	await t.get_tree().create_timer(0.5).timeout
	t.eq(pw.stack, null, "holstered mid-reload")
	t.eq(Profile.loadout.slots.primary.rounds, 0, "an interrupted reload loads nothing")
	pw.request_slot("primary")
	start = Time.get_ticks_msec()
	while pw.state != "idle" and Time.get_ticks_msec() - start < 5000:
		await t.get_tree().process_frame
	pw.start_reload()
	await t.get_tree().create_timer(3.8).timeout
	t.eq(pw.stack.rounds, 5, "a full reload seats five")
	pw.start_reload()
	await t.get_tree().create_timer(3.2).timeout
	t.eq(pw.stack.rounds, 6, "a tactical reload keeps the chambered round: five plus one")
	pw.start_reload()
	t.eq(pw.state, "idle", "nothing to do with a full magazine and a round chambered")
	r.queue_free()
	await t.get_tree().process_frame
