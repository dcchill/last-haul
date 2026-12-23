extends RefCounted
## Keep the fitted contacts independent of the borrowed movement and reload poses.
const ID := "rifle_meridian"
const DT := 1.0 / 60.0
var t

func test_factory_surfaces_and_contacts() -> void:
	var item := ItemStack.create(ID)
	var model := WeaponModels.build_stack(item, false)
	t.add_child(model)
	var handling := PlayerWeapons.Handling.new(item, model)
	t.eq(handling.hands.Resolver.pose_id(ID), ID, "custom contacts override the carry alias")
	t.eq(handling.reload_pose, "rifle_mcx", "pouch exchange and drop use the shared reload")
	for part in ["Action", "Trigger", "Mag", "Optic/ScopeLens", "Sight", "Muzzle"]:
		t.check(model.has_node(part), "live marker or animated part " + part)
	var packed := 0
	var amber := 0
	var glass := 0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat and mat.resource_name == "SightGlass":
				t.check(mat.albedo_color.a < 1.0, "scope is transparent before equipping")
				glass += 1
			elif mat and mat.emission_enabled:
				amber += 1
			else:
				t.check(mat and mat.ao_enabled and mat.normal_enabled and mat.ao_texture == mat.roughness_texture
					and mat.ao_texture == mat.metallic_texture, "opaque regions use native packed PBR")
				if mat:
					for tex in [mat.albedo_texture, mat.normal_texture, mat.ao_texture]:
						t.check(tex != null and tex.get_size() == Vector2(4096, 4096), "4K import")
				packed += 1
	t.eq([packed, amber, glass], [6, 2, 1], "no duplicate iron sights or accessory meshes")
	model.free()

func test_rail_art_tracks_gunsmith_stops() -> void:
	var item := ItemStack.create(ID)
	var model := WeaponModels.build_stack(item)
	t.add_child(model)
	var body := model.get_node_or_null("Body/Mesh") as MeshInstance3D
	t.check(body != null, "Meridian receiver mesh")
	if not body:
		model.free()
		return
	var xf := WeaponModels._relative_xf(body, model)
	var step := float(WeaponParts.Rails.STEP)
	for slot in ["optic", "under"]:
		var rail := WeaponParts.Rails.rail(ID, item.parts, slot)
		# Sample the outside shoulder on both sides of each beveled rib.
		var level := float(rail[2]) + (-2.77 if slot == "optic" else 0.31)
		var half_span := 2.33 if slot == "optic" else 2.625
		var ribs := {}
		for i in body.mesh.get_surface_count():
			for vertex: Vector3 in body.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var p := xf * vertex * 1000
				if absf(absf(p.x) - 10.5) > 0.06 or absf(p.y - level) > 0.06:
					continue
				var offset := -p.z - float(rail[3])
				var index := floori(offset / step)
				var center := (index + 0.5) * step
				if absf(absf(offset - center) - half_span) < 0.08:
					ribs[Vector3i(index, signf(p.x), signf(offset - center))] = true
		var count := 53 if slot == "optic" else 26
		t.eq(ribs.size(), count * 4, slot + " rail stays aligned across the full row")
	model.free()

func test_full_auto_and_reload() -> void:
	Profile.new_profile()
	var item := ItemStack.create(ID)
	item.rounds = 10
	item.fouling = 0.0
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary", item)
	t.check(Profile.loadout.add_auto(ItemStack.create("ammo_9mm", 35)), "carry reload ammunition")
	var arena := DPMArena.new()
	t.add_child(arena)
	var w := arena.player.weapons
	w._rel_rng.seed = 17
	w.state_t = w.draw_time()
	w._process(DT)
	t.check(w._reflex != null, "camera installs a reflex shader")
	var reticles := 0
	for mi: MeshInstance3D in w.model.get_node("Optic").find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.get_active_material(i) == w._reflex:
				reticles += 1
	t.eq(reticles, 1, "shader is bound to the visible window")
	var spare := ItemStack.create(ID)
	var initial := spare.fouling
	for burst in 2:
		Input.action_press("fire")
		for frame in 41:
			w._process(DT)
		Input.action_release("fire")
		var fired := w.shots_fired
		t.eq(fired, (burst + 1) * 5, "holding fire cycles at the factory rate")
		t.eq(item.rounds, 10 - fired, "each shot consumes one round")
		for frame in 20:
			w._process(DT)
		t.eq(w.shots_fired, fired, "releasing the trigger stops automatic fire")
	t.check(item.fouling > 0.0, "shots affect weapon condition")
	for empty in [true, false]:
		var before := Profile.loadout.count_item(item.ammo_type)
		w.start_reload()
		t.eq(w.state, "reloading", "start magazine exchange")
		t.eq(w._reload_empty, empty, "select reload variant")
		var moved := false
		for frame in 200:
			w._process(DT)
			var rig := w._handling
			moved = moved or rig.mag.position.distance_to(rig.rest.origin) > 0.05
		t.check(moved and w._handling.mag.transform.is_equal_approx(w._handling.rest), "magazine leaves and returns to its socket")
		t.eq(w.state, "idle", "ready after reload")
		t.eq(item.rounds, 30 if empty else 31, "chamber retention")
		t.eq(before - Profile.loadout.count_item(item.ammo_type), 30 if empty else 1, "exact reserve consumption")
	w.force_malfunction("extract")
	w.start_reload()
	t.eq(w.state, "clearing", "clear a stoppage before reloading")
	for frame in 200:
		w._process(DT)
	t.eq(item.jam, "", "stoppage cleared")
	Reliability.apply_maintenance("clean", item)
	t.eq(item.fouling, 0.0, "cleaning restores the used carbine")
	t.eq(spare.fouling, initial, "spare has its own condition")
	arena.free()
	Profile.new_profile()

func test_factory_role_against_roster() -> void:
	var carbine := WeaponParts.effective(ItemStack.create(ID))
	var smg := WeaponParts.effective(ItemStack.create("smg_ghm9"))
	var rifle := WeaponParts.effective(ItemStack.create("rifle_slr"))
	var precision := WeaponParts.effective(ItemStack.create("rifle_l115a3"))
	t.check(carbine.damage > smg.damage and carbine.damage < rifle.damage, "between compact and rifle damage")
	t.check(carbine.recoil_v < smg.recoil_v * 0.5 and carbine.recoil_h < smg.recoil_h * 0.5, "steady follow-up")
	t.check(carbine.spread_ads < rifle.spread_ads * 0.5 and carbine.spread_ads > precision.spread_ads, "aimed spread leaves room for precision guns")
	t.check(carbine.ads_time > smg.ads_time and carbine.ads_time < rifle.ads_time, "aim speed between compact and rifle")
	t.check(carbine.mag < smg.mag and carbine.rpm < smg.rpm, "compact retains its volume advantage")
	t.eq(carbine.mode, "auto", "factory Meridian is fully automatic")
	t.check(carbine.bloom < smg.bloom * 0.5, "limited spread buildup during automatic fire")
	var brute := Brute.new()
	t.add_child(brute)
	var chest: Hitbox = brute.hitboxes.filter(func(h): return h.zone == "torso" and h.armor_front_only).front()
	for id in [ID, "rifle_slr"]:
		var item := ItemStack.create(id)
		var stats := WeaponParts.effective(item)
		var ammo := ItemDB.ammo(item.ammo_type)
		var damage := float(ammo.damage) * WeaponParts.damage_scale(stats)
		var info := DamageInfo.ballistic(damage, ammo.pen, chest.global_position, -brute.facing_dir(), null, id)
		var before := brute.hp
		brute.apply_hit(info, chest)
		t.eq(info.blocked_by_armor, id == ID, id + " uses standard ammo against plating")
		t.check(is_equal_approx(before - brute.hp, damage * (chest.armor_pass if id == ID else 1.0)), "usual damage reduction")
	brute.free()
