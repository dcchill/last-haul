extends RefCounted
## Helmets: which slots take one, how it wears and turns a head hit, which scavs roll
## one, its models, and how it behaves on the player and on a scav's body.

var t

func _raid(n: int) -> Raid:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(n, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	r.clear_infected()
	r.clear_scavengers()
	await t.get_tree().physics_frame
	return r

func _at(r: Raid, x: float, z: float) -> Dictionary:
	return {"pos": (r.zone.landmarks.ai_field as Vector3) + Vector3(x, 0.1, z), "squad_id": "helmet_test"}

func _done(r: Raid) -> void:
	r.queue_free()
	await t.get_tree().process_frame
	await t.get_tree().physics_frame

# ------------------------------------------------------------------ slots

func test_slots_take_helmets_not_clothing() -> void:
	var l := Loadout.new()
	var steel := ItemStack.create("helmet_steel")
	t.check(l.slot_accepts("helmet", steel), "the helmet slot takes a steel helmet")
	t.check(not l.slot_accepts("armor", steel), "but not the armor slot")
	t.check(not l.slot_accepts("head", steel), "nor the headwear slot")
	var beanie := ItemStack.create("cloth_beanie")
	t.check(not l.slot_accepts("helmet", beanie), "a beanie is not a helmet")

func test_helmet_and_headwear_are_exclusive() -> void:
	var l := Loadout.new()
	t.check(l.equip("head", ItemStack.create("cloth_beanie")), "a beanie goes on the head")
	var steel := ItemStack.create("helmet_steel")
	t.check(not l.slot_accepts("helmet", steel), "the helmet is refused while a beanie is worn")
	t.check(l.refusal("helmet", steel) != "", "and the refusal says why")

	var l2 := Loadout.new()
	t.check(l2.equip("helmet", ItemStack.create("helmet_steel")), "a helmet goes on")
	var beanie := ItemStack.create("cloth_beanie")
	t.check(l2.refusal("head", beanie) != "", "the head slot refuses a beanie while a helmet is worn")

	var l3 := Loadout.new()
	t.check(l3.equip("head", ItemStack.create("cloth_beanie")), "a beanie is worn")
	t.check(l3.equip("backpack", ItemStack.create("bag_hiker")), "with a hiking pack on the back")
	var spare := ItemStack.create("helmet_steel")
	t.check(l3.add_auto(spare), "the spare helmet is stored, not lost")
	t.check(l3.slots["helmet"] == null, "the helmet slot stays empty")
	t.check(l3.all_stacks_flat().has(spare), "and the helmet is carried in a grid")

# ------------------------------------------------------------------ save

func test_save_round_trip_keeps_helmet_and_wear() -> void:
	var l := Loadout.new()
	var h := ItemStack.create("helmet_steel")
	h.durability = 41.5
	t.check(l.equip("helmet", h), "the helmet is worn")
	var back := Loadout.from_dict(l.to_dict())
	var got: ItemStack = back.slots.get("helmet")
	t.check(got != null and got.id == "helmet_steel", "the helmet survives the round trip")
	t.check(got != null and absf(got.durability - 41.5) < 0.001, "with its wear intact (got %s)" % (str(got.durability) if got != null else "null"))

# ------------------------------------------------------------------ absorb

func test_absorb_reduces_and_wears_a_head_hit() -> void:
	var steel := ItemStack.create("helmet_steel")
	var info := DamageInfo.ballistic(30.0, 14.0, Vector3.ZERO, Vector3.FORWARD, null)
	info.zone = "head"
	var reduced := Helmet.absorb(steel, info, 75.0)
	t.check(absf(reduced - 37.5) < 0.001, "steel halves a pistol head hit (got %.2f)" % reduced)
	t.check(absf(steel.durability - 42.5) < 0.001, "and wears the helmet (got %.2f)" % steel.durability)
	t.check(info.blocked_by_armor, "the hit is marked as blocked")

	var steel2 := ItemStack.create("helmet_steel")
	var pen := DamageInfo.ballistic(30.0, 28.0, Vector3.ZERO, Vector3.FORWARD, null)
	pen.zone = "head"
	t.check(absf(Helmet.absorb(steel2, pen, 75.0) - 56.25) < 0.001, "a rifle round punches through steel for a quarter off")

	var kev := ItemStack.create("helmet_ballistic")
	var pen2 := DamageInfo.ballistic(30.0, 28.0, Vector3.ZERO, Vector3.FORWARD, null)
	pen2.zone = "head"
	t.check(absf(Helmet.absorb(kev, pen2, 75.0) - 26.25) < 0.001, "the ballistic helmet turns that same round")

	var torso := ItemStack.create("helmet_steel")
	var body := DamageInfo.ballistic(30.0, 14.0, Vector3.ZERO, Vector3.FORWARD, null)
	body.zone = "torso"
	t.eq(Helmet.absorb(torso, body, 75.0), 75.0, "a torso hit is untouched")
	t.eq(torso.durability, 80.0, "and does not wear the helmet")

	var melee := DamageInfo.melee(30.0, Vector3.ZERO, Vector3.FORWARD, null)
	melee.zone = "head"
	var vs_melee := ItemStack.create("helmet_steel")
	t.eq(Helmet.absorb(vs_melee, melee, 75.0), 75.0, "a melee head hit is untouched")

	var broken := ItemStack.create("helmet_steel")
	broken.durability = 0.0
	var vs_broken := DamageInfo.ballistic(30.0, 14.0, Vector3.ZERO, Vector3.FORWARD, null)
	vs_broken.zone = "head"
	t.eq(Helmet.absorb(broken, vs_broken, 75.0), 75.0, "a broken helmet does nothing")

	var none := DamageInfo.ballistic(30.0, 14.0, Vector3.ZERO, Vector3.FORWARD, null)
	none.zone = "head"
	t.eq(Helmet.absorb(null, none, 75.0), 75.0, "and no helmet at all leaves it alone")

# ------------------------------------------------------------------ roll

func test_roll_is_seeded_and_spreads_across_looks() -> void:
	var a := Helmet.roll(123, "militia")
	var b := Helmet.roll(123, "militia")
	t.eq(a, b, "the same seed and look give the same helmet")
	for look in ["outlaw", "hunter", "survivalist", "collector"]:
		t.eq(Helmet.roll(7, look), "", "%s never rolls a helmet" % look)
	var saw_none := false
	var saw_steel := false
	var saw_ball := false
	for s in 400:
		var id := Helmet.roll(s, "militia")
		if id == "":
			saw_none = true
		elif id == "helmet_steel":
			saw_steel = true
		elif id == "helmet_ballistic":
			saw_ball = true
	t.check(saw_none, "some militia wear no helmet")
	t.check(saw_steel, "some wear steel")
	t.check(saw_ball, "and some wear ballistic")

# ------------------------------------------------------------------ models

func test_loose_helmet_drops_the_strap_but_the_worn_one_keeps_it() -> void:
	var loose := ItemModels.build("helmet_steel")
	t.check(loose.find_child("Strap", true, false) == null, "a loose helmet has no strap")
	loose.free()
	var worn := ItemModels.worn_helmet("helmet_ballistic")
	t.check(worn.find_child("Strap", true, false) != null, "a worn helmet keeps its strap")
	worn.free()

func test_haha_shell_and_chin_harness() -> void:
	var loose := ItemModels.build("helmet_haha")
	var worn := ItemModels.worn_helmet("helmet_haha")
	t.check(loose.find_child("Strap", true, false) == null, "the dropped shell rests on its rim")
	t.check(worn.find_child("Strap", true, false) != null, "the fitted helmet includes its harness")
	loose.free()
	worn.free()

# ------------------------------------------------------------------ in a raid

func test_haha_visor_follows_the_equipped_helmet() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	await t.get_tree().physics_frame
	var p := arena.player
	p.view.set_third_person(false)  # HAHA requires the first-person camera.
	var cam := p.camera
	var mask := cam.cull_mask
	var env := cam.environment
	var key := InputEventAction.new()
	key.action = "helmet_thermal"
	key.pressed = true
	var helmet := ItemStack.create("helmet_haha")
	p.loadout.unequip("head")
	p.loadout.unequip("helmet")
	p._unhandled_input(key)
	t.check(p.visor.helmet == null, "a bare head cannot activate the visor")
	t.check(p.loadout.equip("helmet", helmet), "HAHA fits the helmet slot")
	var hit := DamageInfo.ballistic(20.0, 14.0, Vector3.ZERO, Vector3.FORWARD, null)
	hit.zone = "head"
	t.check(is_equal_approx(Helmet.absorb(helmet, hit, 20.0), 8.0), "HAHA provides class two head protection")
	t.eq(helmet.durability, 100.0, "head impacts wear the shell")
	p.ui_open = true
	p._unhandled_input(key)
	t.check(p.visor.helmet == null, "inventory input cannot toggle the visor")
	p.ui_open = false
	p._unhandled_input(key)
	p.visor.update(p, 0.1)
	t.check(p.visor.imaging() and ThermalSignature.imaging(), "visor works independently of a scope")
	t.check(cam.cull_mask & ThermalSignature.PROXY_LAYER != 0, "camera sees thermal signatures")
	t.check(cam.cull_mask & Zone.CHARACTER_LAYER == 0, "camera hides the replaced meshes")
	p._unhandled_input(key)
	p.visor.update(p, 0.1)
	t.check(not ThermalSignature.imaging() and cam.environment == env and cam.cull_mask == mask, "off restores the camera")
	p._unhandled_input(key)
	p.visor.update(p, 0.1)
	p.loadout.unequip("helmet")
	p.visor.update(p, 0.1)
	t.check(not p.visor.imaging() and p.visor.helmet == null, "removal switches off the visor")
	p.loadout.equip("helmet", helmet)
	p._unhandled_input(key)
	p.visor.update(p, 0.1)
	helmet.durability = 0.0
	p.visor.update(p, 0.1)
	p._unhandled_input(key)
	t.check(p.visor.helmet == null and not ThermalSignature.imaging(), "a broken helmet cannot keep or regain imaging")
	arena.queue_free()
	await t.get_tree().process_frame

func test_helmet_protects_the_player_and_stays_on_a_scav() -> void:
	var r: Raid = await _raid(41)
	# Player: a head hit hurts less with a helmet on.
	r.player.loadout.slots["head"] = null
	t.check(r.player.loadout.equip("helmet", ItemStack.create("helmet_steel")), "the player wears a helmet")
	Profile.health = Profile.max_health()
	var before := Profile.health
	var helmeted := DamageInfo.ballistic(40.0, 14.0, r.player.global_position + Vector3.UP * 1.6, Vector3.FORWARD, null)
	helmeted.zone = "head"
	r.player.condition.apply_damage(helmeted)
	var lost_with := before - Profile.health
	r.player.loadout.unequip("helmet")
	Profile.health = Profile.max_health()
	before = Profile.health
	var bare := DamageInfo.ballistic(40.0, 14.0, r.player.global_position + Vector3.UP * 1.6, Vector3.FORWARD, null)
	bare.zone = "head"
	r.player.condition.apply_damage(bare)
	var lost_without := before - Profile.health
	t.check(lost_with < lost_without, "the helmet costs the player less health (%.1f against %.1f)" % [lost_with, lost_without])

	# Scavenger: a rolled helmet rides on the body and comes off it.
	var s := 0
	while s < 10000 and Helmet.roll(s, ScavModel.kind_for(s)) == "":
		s += 1
	var e := Scavenger.new()
	e.setup(r, _at(r, 2, 2), "pistol_p9", s)
	r.add_child(e)
	r.scavengers.append(e)
	t.check(e.helmet_stack != null, "the scav (seed %d) rolled a helmet" % s)
	e.die(DamageInfo.ballistic(500.0, 14.0, e.global_position, Vector3.FORWARD, r.player))
	t.check(e.corpse.grid.stacks().has(e.helmet_stack), "the helmet is on the body")
	t.check(e.helmet_stack.found_in_raid, "and counts as found in raid")
	e.corpse.grid.remove(e.helmet_stack)
	t.check(e._helmet_model.visible == false, "the worn model is hidden once it leaves the grid")

	# CollectorBoss: his own kind, so he never rolls a helmet.
	var boss := CollectorBoss.new()
	boss.setup(r, _at(r, 4, 4), "", s)
	t.check(boss.helmet_stack == null, "the Collector never wears a helmet")
	boss.free()

	await _done(r)
