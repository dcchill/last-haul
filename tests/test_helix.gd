extends RefCounted
## HELIX infection and adaptation system: data, thresholds, progression, loadout,
## activation rules, every family at every tier, drawbacks and critical infection.

var t

const ALL := ["overdrive", "hyperawareness", "reinforcement", "recovery"]

# ------------------------------------------------------------------ data and model

func test_data_is_valid() -> void:
	HelixDB.override({})
	var errs := HelixDB.validate()
	t.check(errs.is_empty(), "helix.json validates: %s" % str(errs))
	for fid in ALL:
		t.check(HelixDB.has_family(fid), "family %s defined" % fid)
		t.eq(HelixDB.tier_count(fid), 5, "%s has five levels" % fid)
		for tier in range(1,6):
			var d := HelixDB.tier_def(fid, tier)
			t.check(not HelixEffects.describe(d.effects, float(d.duration)).is_empty(), "%s tier %d has describable effects" % [fid, tier])
	t.eq(HelixDB.data().points,[1.0,2.0,3.0,4.0,5.0],"AP curve")
	var count := 0
	for fid in HelixDB.family_ids():
		if HelixDB.is_passive(fid):
			count+=1
			t.check(not HelixDB.tier_def(fid,1).effects.is_empty(),fid)
		else:
			t.eq(HelixDB.tier_count(fid),5,fid)
		for branch in HelixDB.family(fid).evolutions:
			t.check(HelixDB.expressed(fid,HelixDB.tier_count(fid),branch).get("evolved",false),branch)
	t.eq(count,33,"passives")
	t.eq(HelixDB.family_ids().size()-count,23,"actives")
	for i in range(1,6):
		t.eq(HelixDB.band(i*20-.01,true),HelixDB.data().instability_labels[i-1],"before transition")
		t.eq(HelixDB.band(i*20.0,true),HelixDB.data().instability_labels[i],"on transition")
		t.eq(HelixDB.band(i*20.0),HelixDB.data().infection_labels[mini(i,4)],"infection transition")

func test_every_family_has_a_drawback_per_tier() -> void:
	for fid in ALL:
		for tier in range(1,6):
			var d := HelixDB.tier_def(fid, tier)
			var bad := 0
			for l in HelixEffects.describe(d.effects):
				if not l.good:
					bad += 1
			bad += d.get("after", {}).get("effects", {}).size()
			t.check(bad > 0 or float(d.activity) > 0.0, "%s tier %d carries a drawback beyond its infection cost" % [fid, tier])
		# Higher tiers cost more and leave a longer or equal after-effect.
		var a2 := float(HelixDB.tier_def(fid, 2).get("after", {}).get("duration", 0))
		var a3 := float(HelixDB.tier_def(fid, 3).get("after", {}).get("duration", 0))
		t.check(a3 >= a2, "%s tier III after-effect at least as long as tier II" % fid)

func test_tier_thresholds() -> void:
	var cases := [[0.0,0],[19.99,0],[20.0,1],[30.0,2],[40.0,3],[50.0,4],[60.0,5],[100.0,5]]
	for c in cases:
		t.eq(HelixDB.tier_for_level(c[0]), c[1], "tier at %.1f%%" % c[0])
	var s := Infection.new_state()
	s.severity = 89.9
	t.check(not Infection.is_critical(s), "89.9% is not critical")
	s.severity = 90.0
	t.check(Infection.is_critical(s), "90% is critical")
	t.eq(Infection.stage_name(s), "Critical", "critical stage name")

func test_thresholds_are_configurable() -> void:
	var d: Dictionary = HelixDB.data().duplicate(true)
	d.tiers[0].min = 10
	d.tiers[1].min = 20
	d.tiers[2].min = 30
	d.critical_min = 70
	HelixDB.override(d)
	t.eq(HelixDB.tier_for_level(15.0), 1, "custom tier I threshold")
	t.eq(HelixDB.tier_for_level(35.0), 3, "custom tier III threshold")
	var s := Infection.new_state()
	s.severity = 71.0
	t.check(Infection.is_critical(s), "custom critical threshold")
	HelixDB.override({})
	t.eq(HelixDB.tier_for_level(15.0), 0, "defaults restored")

func test_cooldowns_match_config() -> void:
	HelixDB.override({})
	for fid in ALL:
		var raw: Array = HelixDB.family(fid).tiers
		for i in raw.size():
			t.eq(float(HelixDB.tier_def(fid, i + 1).cooldown), float(raw[i].cooldown),
				"%s tier %d cooldown" % [fid, i + 1])

func test_effects_combine() -> void:
	var fx := [{"speed_mult": 1.2, "carry_bonus": 10, "hear_range": 16}, {"speed_mult": 0.9, "carry_bonus": 5, "hear_range": 26}]
	t.check(is_equal_approx(HelixEffects.combine(fx, "speed_mult"), 1.08), "multipliers multiply")
	t.eq(HelixEffects.combine(fx, "carry_bonus"), 15.0, "additive bonuses add")
	t.eq(HelixEffects.combine(fx, "hear_range"), 26.0, "ranges take the largest")
	t.eq(HelixEffects.combine([], "damage_taken_mult"), 1.0, "neutral when nothing runs")
	var lines := HelixEffects.describe({"speed_mult": 1.12, "sprint_drain_mult": 1.35})
	t.check(lines[0].good and lines[0].text.contains("+12%"), "benefit described first with its number")
	t.check(not lines[1].good and lines[1].text.contains("+35%"), "drawback described with its number")

func test_infection_raise_and_critical_vulnerability() -> void:
	var s := Infection.new_state()
	s.severity = 50.0
	t.eq(Infection.raise(s, 7.0), 7.0, "normal spike adds the listed cost")
	s.severity = 92.0
	var added := Infection.raise(s, 5.0)
	t.check(is_equal_approx(added, 6.5), "critical spikes hit 30%% harder (%.2f)" % added)
	s.severity = 98.0
	t.eq(Infection.raise(s, 12.0), 2.0, "level is capped at 100 and the true amount is reported")
	var e0 := Infection.new_state()
	e0.severity = 60.0
	var e1 := e0.duplicate()
	e1.severity = 95.0
	Infection.expose(e0, 8.0)
	Infection.expose(e1, 8.0)
	t.check(e1.severity - 95.0 > e0.severity - 60.0, "critical infection is more vulnerable to exposure")

func test_treatment_suppresses_and_critical_resists() -> void:
	var a := Infection.new_state()
	a.severity = 60.0
	var b := a.duplicate()
	b.severity = 95.0
	var virex: Dictionary = ItemDB.get_def("treat_suppressant").treatment
	Infection.apply_treatment(a, virex)
	Infection.apply_treatment(b, virex)
	t.check(a.severity < 60.0, "suppressant lowers the infection level")
	t.check(60.0 - a.severity > 95.0 - b.severity, "suppression is harder while critical")
	t.check(a.suppression > b.suppression, "critical infection resists suppression gain")
	var c := Infection.new_state()
	c.severity = 20.0
	Infection.apply_treatment(c, ItemDB.get_def("treat_catalyst").treatment)
	t.check(Infection.tier(c) >= 1, "HX-2 catalyst can deliberately push HELIX into Tier I")

# ------------------------------------------------------------------ progression

func _meet_requirements(fid: String) -> void:
	var u: Dictionary = HelixDB.family(fid).unlock
	if u.has("discovery"):
		Profile.add_discovery(u.discovery)
	for k in u.get("kills", {}):
		Profile.stats.kills[k] = int(u.kills[k])
	for item_id in u.get("items", {}):
		var need := int(u.items[item_id])
		while Profile.stash.count_of(item_id) < need:
			Profile.stash.add_auto(ItemStack.create(item_id, need - Profile.stash.count_of(item_id)))
	Profile.infection.potential = 100.0
	Profile.currency = 10000

func test_unlock_every_family() -> void:
	Profile.new_profile()
	for fid in ALL:
		t.check(Profile.establish_adaptation(fid) != "", "%s blocked on a fresh profile" % fid)
		t.check(not HelixProgression.requirements(fid, Profile).is_empty(), "%s lists its requirements" % fid)
	var sev0: float = Profile.infection.severity
	for fid in ALL:
		_meet_requirements(fid)
		var why := Profile.establish_adaptation(fid)
		t.eq(why, "", "%s established once requirements are met" % fid)
		for item_id in HelixDB.family(fid).unlock.get("items", {}):
			t.eq(Profile.stash.count_of(item_id), 0, "%s consumed %s" % [fid, item_id])
	t.check(Profile.infection.severity > sev0, "biolab procedures raise HELIX")
	t.eq(Profile.establish_adaptation("overdrive"), "Already established.", "no double establish")
	t.eq(Profile.equipped_adaptations().size(), HelixDB.slots(), "new adaptations fill free slots")

func test_kill_objective_gates_overdrive() -> void:
	Profile.new_profile()
	Profile.stash.add_auto(ItemStack.create("bio_adrenal"))
	Profile.infection.potential = 100.0
	Profile.stats.kills = {"runner": 2}
	t.check(Profile.establish_adaptation("overdrive").begins_with("Needs field study"), "runner field study required")
	Profile.apply_raid_result({"outcome": "extracted", "kills": {"runner": 1}, "value_found": 0})
	t.eq(Profile.establish_adaptation("overdrive"), "", "career kills from raids complete the objective")

func test_equip_rules() -> void:
	Profile.new_profile()
	t.eq(Profile.helix_loadout.size(), HelixDB.slots(), "loadout has one entry per slot")
	t.check(Profile.equip_adaptation(0, "overdrive") != "", "can't equip an adaptation you don't have")
	Profile.adaptations = ["overdrive", "recovery", "reinforcement"]
	t.eq(Profile.equip_adaptation(0, "overdrive"), "", "equip slot 1")
	t.eq(Profile.equip_adaptation(1, "recovery"), "", "equip slot 2")
	t.eq(Profile.equip_adaptation(1, "overdrive"), "", "moving an equipped family swaps slots")
	t.eq(Profile.helix_loadout[0].family, "recovery", "swapped into slot 1")
	t.eq(Profile.helix_loadout[1].family, "overdrive", "swapped into slot 2")
	t.check(Profile.equip_adaptation(5, "reinforcement") != "", "no slot beyond the limit")
	Profile.set_adaptation_cap(0, 9)
	t.eq(int(Profile.helix_loadout[0].cap), 5, "tier cap clamped")
	Profile.equip_adaptation(0, "")
	t.eq(Profile.equipped_adaptations(), ["overdrive"], "unequip")

func test_legacy_save_migrates() -> void:
	Profile.new_profile()
	var d := Profile.to_dict()
	d.version = 1
	d.adaptations = ["sensory"]
	d.erase("helix_loadout")
	Profile.from_dict(d)
	t.eq(Profile.adaptations, ["hyperawareness"], "v1 sensory adaptation becomes Hyperawareness")
	t.eq(Profile.helix_loadout[0].family, "hyperawareness", "migrated adaptation is equipped")
	var d2 := Profile.to_dict()
	d2.helix_loadout = [{"family": "brute_wings", "cap": 7}, {"family": "hyperawareness", "cap": 2}, {"family": "x", "cap": 1}]
	Profile.from_dict(d2)
	t.eq(Profile.helix_loadout.size(), HelixDB.slots(), "loadout trimmed to slot count")
	t.eq(Profile.helix_loadout[0].family, "", "unknown family dropped from loadout")
	t.eq(int(Profile.helix_loadout[1].cap), 2, "cap kept")

# ------------------------------------------------------------------ in raid

## A point on the open ballfield, offset from the AI test origin.
func _f(r: Raid, x: float, y: float, z: float) -> Vector3:
	return (r.zone.landmarks.ai_field as Vector3) + Vector3(x, y, z)

func _raid(n: int) -> Raid:
	Profile.new_profile()
	Profile.adaptations = ALL.duplicate()
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(n, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	r.clear_infected()
	await t.get_tree().physics_frame
	return r

func _frames(n: int) -> void:
	for i in n:
		await t.get_tree().physics_frame

## Runs the adaptation clock forward without waiting in real time.
func _advance(hx: HelixController, seconds: float) -> void:
	var step := 0.25
	var left := seconds
	while left > 0.0:
		hx._process(minf(step, left))
		left -= step

func test_activation_rules() -> void:
	var r: Raid = await _raid(31)
	var p := r.player
	var hx := p.helix
	var inf: Dictionary = Profile.infection
	hx.setup([{"family": "overdrive", "cap": 3}, {"family": "reinforcement", "cap": 3}])
	inf.suppression = 0.0
	inf.severity = 10.0
	var why := hx.request(0)
	t.check(why.contains("dormant"), "below 25%% the adaptation is dormant: %s" % why)
	t.eq(Infection.level(inf), 10.0, "a refused activation costs nothing")
	t.eq(hx.status(0).tier, 0, "status reports no available tier")
	inf.severity = 30.0
	t.eq(hx.status(0).cost, 12.0, "status shows the instability cost before activating")
	t.eq(hx.request(0), "", "tier I activates at 30%")
	t.check(is_equal_approx(Infection.level(inf), 31.0), "activation adds +1%")
	t.eq(int(hx.slots[0].tier), 1, "tier I selected")
	t.check(hx.mod("speed_mult") > 1.0, "Adrenal Surge speeds you up")
	var act0: float = inf.activity
	hx.request(0)
	t.check(hx.is_active("overdrive"), "an immediate second press doesn't cancel by accident")
	t.eq(hx.request(1), "", "second slot activates too")
	t.check(is_equal_approx(Infection.level(inf), 31.0 + 1.0 + HelixDB.num("concurrent_surcharge")), "running two adaptations at once costs extra")
	t.check(inf.activity >= act0, "activation raises infection activity")
	_advance(hx, 15.0)
	t.check(not hx.is_active("overdrive"), "Adrenal Surge ends after its duration")
	t.check(hx.mod("speed_mult") < 1.0, "muscle fatigue slows you afterwards")
	t.check(hx.afters.any(func(a): return a.label == "Muscle fatigue"), "fatigue listed as an after-effect")
	why = hx.request(0)
	t.check(why.contains("recovering"), "cooldown blocks reactivation: %s" % why)
	_advance(hx, 61.0)
	t.check(hx.afters.is_empty(), "after-effects wear off")
	t.eq(hx.mod("speed_mult"), 1.0, "no lingering modifiers")
	inf.severity = 60.0
	hx.slots[0].cap = 1
	t.eq(hx.available_tier(0), 1, "tier cap limits the tier even at 60%")
	hx.slots[0].cap = 3
	t.eq(hx.available_tier(0), 1, "infection cannot grant unlearned levels")
	inf.suppression = 60.0
	why = hx.request(0)
	t.check(why.contains("suppressed"), "suppression blocks activation: %s" % why)
	inf.suppression = 0.0
	t.eq(hx.request(0), "", "activates once suppression clears")
	inf.suppression = 55.0
	_advance(hx, 0.25)
	t.check(not hx.is_active("overdrive"), "a suppressant forces running adaptations dormant")
	inf.suppression = 0.0
	hx.slots[0].cooldown_t = 0.0
	hx.request(0)
	_advance(hx, 1.0)
	hx.request(0)
	t.check(not hx.is_active("overdrive"), "pressing again after a moment ends it early")
	await _done(r)

func test_raid_effects() -> void:
	var r: Raid = await _raid(32)
	var p := r.player
	var hx := p.helix
	Profile.adaptations = HelixDB.family_ids()
	Profile.infection.severity = 60.0
	Profile.infection.suppression = 0.0
	Profile.genome.levels.overdrive = 4
	Profile.genome.evolutions.overdrive = "Myofiber Surge"
	hx.setup([{"family":"overdrive"},{"family":"reinforcement"},{"family":"recovery"}])
	var limit := p.carry_limit()
	t.eq(hx.request(0),"","strength evolution")
	t.check(is_equal_approx(p.carry_limit(),limit*1.3),"carrying strength")
	t.eq(hx.slots[0].cooldown_t,0.0,"cooldown deferred")
	t.eq(hx.request(1),"","compatible overlap")
	t.eq(hx.protect(DamageInfo.melee(20,p.eye_pos(),Vector3.FORWARD,null)),14.0,"regional coverage")
	var hit := DamageInfo.melee(20,p.eye_pos(),Vector3.FORWARD,null)
	hit.zone = "legs"
	t.eq(hx.protect(hit),20.0,"exposed leg")
	Profile.health = 40
	var reserve := Profile.energy
	t.eq(hx.request(2),"","recovery")
	_advance(hx,25)
	t.check(is_equal_approx(Profile.health,40+.2*Profile.max_health()),"bounded actual recovery")
	t.check(Profile.energy<reserve,"metabolic cost")
	t.eq(p.carry_limit(),limit,"capacity expires")
	t.check(hx.slots[0].cooldown_t>49,"cooldown begins after effect")
	hx.setup([{"family":"metabolic_override"},{"family":"pain_suppression"},{"family":"last_stand"}])
	Profile.injuries.arm_l=.65
	t.eq(hx.request(0),"","override")
	t.eq(hx.request(1),"","analgesia")
	var before := p.stamina
	p._spend_stamina(25)
	t.eq(p.stamina,before,"consumption suspended")
	t.eq(p.condition.felt_injuries().arm_l,0.0,"no felt pain")
	t.eq(Profile.injuries.arm_l,.65,"actual wound unchanged")
	_advance(hx,30)
	t.eq(hx.mod("consumption_mult"),1.0,"override ends")
	Profile.genome.instability=0.0
	p.condition._hurt_raw(100,"drifter")
	t.check(hx.last_stand_used and not p.dead,"intercept lethal hit")
	_advance(hx,10)
	t.check(not hx.intercept() and p.exhausted,"once only with crash")
	Profile.genome.instability = 99.0
	hx.setup([{"family":"overdrive"}])
	p.stamina = 80
	t.eq(hx.request(0),"","terminal crisis activation")
	t.eq(Profile.genome.crisis,20.0,"single timer")
	_advance(hx,1)
	t.eq(Profile.genome.crisis,19.0,"timer runs")
	hx.stabilize()
	t.eq(Profile.genome.instability,70.0,"stabilized")
	hx.end_all()
	p.velocity = Vector3.ZERO
	_advance(hx,8)
	t.check(is_equal_approx(Profile.genome.instability,69.0),"favorable rest")
	await _done(r)

func test_melee_strike() -> void:
	var r: Raid = await _raid(36)
	var p := r.player
	var hx := p.helix
	Profile.adaptations = ["tendril_lash","bone_spikes","bio_spike"]
	hx.setup([{"family":"tendril_lash"},{"family":"bone_spikes"},{"family":"bio_spike"}])
	Profile.infection.severity = 50
	p.global_position = _f(r,0,.1,10)
	p._yaw = 0
	p._pitch = deg_to_rad(-12)
	await _frames(3)
	var e := r.spawn_infected("runner",p.global_position+Vector3(0,0,-2))
	e.set_physics_process(false)
	e.hp = 2000
	await _frames(3)
	var hp: float = e.hp
	t.eq(hx.request(0),"","lash")
	t.check(hx.request(1)!="","arm occupied")
	_advance(hx,.5)
	t.check(e.hp<hp,"actual hitbox damage")
	p.body.update_pose(.016,p.global_position)
	# The headless rig solves its joints but skips all render attachments.
	var tissue := preload("res://scripts/helix/tissue.gd").new()
	p.body.add_child(tissue)
	var camera := Camera3D.new()
	p.body.add_child(camera)
	camera.make_current()
	tissue.pose(p.body)
	var lash := tissue.tendril
	t.check(lash!=null and lash.is_visible_in_tree(),"lash visible during contact")
	if lash:
		var mesh := lash.mesh
		tissue.pose(p.body)
		t.check(mesh==lash.mesh and mesh.get_surface_count()==1,"reuse one indexed tendril surface")
		t.check(lash.custom_aabb.has_point(p.body.joints.wrist_r),"bound includes solved wrist")
	var hit: float = e.hp
	_advance(hx,.5)
	t.eq(e.hp,hit,"one strike per actor")
	tissue.pose(p.body)
	camera.queue_free()
	t.check(lash!=null and not lash.is_visible_in_tree(),"lash hidden on release")
	t.eq(hx.request(1),"","spikes after release")
	t.eq(p.melee.damage(),PlayerMelee.BASE_DAMAGE*2.5,"spike strike")
	hx.end_all()
	t.eq(hx.request(2),"","limited volley")
	_advance(hx,2)
	t.eq(hx.slots[2].fired,3,"exactly three shots")
	t.check(hx.combat.missiles.is_empty(),"bounded lifetime")
	await _done(r)

func test_critical_symptoms() -> void:
	var r: Raid = await _raid(37)
	var p := r.player
	var c := p.condition
	var inf: Dictionary = Profile.infection
	inf.severity = 60.0
	var regen_ok := c.stamina_regen_mult()
	inf.severity = 94.0
	t.check(c.stamina_regen_mult() < regen_ok, "critical infection slows stamina recovery")
	c._spasm_timer = 1.0
	var pitch0 := p._pitch
	var yaw0 := p._yaw
	c._update_critical(0.1)
	t.check(c.spasm_warning > 0.0, "a spasm is telegraphed before it happens")
	t.eq(p._pitch, pitch0, "the warning itself does not move your aim")
	c._update_critical(1.0)
	t.check(not is_equal_approx(p._pitch, pitch0) or not is_equal_approx(p._yaw, yaw0), "the spasm jerks your aim")
	t.check(p.input_enabled and not p.dead, "critical infection never takes control away")
	await _done(r)

func test_full_infection_kills() -> void:
	var r: Raid = await _raid(38)
	var p := r.player
	Profile.infection.severity = 99.99
	p.condition._process(1.0)
	t.check(p.dead, "full infection kills the player")
	t.eq(p.get_meta("death_cause", ""), "HELIX infection", "death records HELIX as the cause")
	await _done(r)

func _done(r: Raid) -> void:
	r.queue_free()
	await t.get_tree().process_frame

func test_transactions() -> void:
	Profile.new_profile()
	Profile.currency = 5000
	for i in 2:
		Profile.stash.add_auto(ItemStack.create("bio_adrenal"))
	t.eq(Profile.mutate("lab","",""),"","upgrade medical bench")
	t.eq(Profile.mutate("analyze","Motor",""),"","assay")
	var g := Profile.genome
	t.eq(HelixProgression.capacity(g),8,"knowledge capacity")
	var ap := int(g.points)
	t.check(Profile.mutate("analyze","Motor","")!="","reject duplicate")
	t.eq(g.points,ap,"no duplicate AP")
	Profile.stats.kills={"drifter":4}
	Profile.infection.potential=50
	t.eq(Profile.mutate("learn","overdrive","0"),"","learn")
	t.check(Profile.mutate("learn","overdrive","0")!="","stale retry")
	t.eq(Profile.mutate("learn","overdrive","1"),"","level two")
	t.eq(g.points,ap-3,"exact AP")
	var manifest := preload("res://scripts/coop/manifest.gd")
	var plan := manifest.prepare(Profile)
	t.check(manifest.deployment(plan),"valid co-op plan")
	plan.genome.levels.overdrive=9
	t.check(not manifest.deployment(plan),"invalid co-op level")
	g.instability=40
	Profile.begin_raid()
	t.check(Profile.mutate("slot","","0")!="","bunker gate")
	Profile.apply_raid_result({"outcome":"extracted"})
	t.eq(g.instability,20.0,"extraction halves instability")
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome":"died"})
	t.eq(g.instability,20.0,"death grants no relief")
	t.eq(g.levels.overdrive,2,"learned progress survives")
	var screen := preload("res://scripts/ui/helix/helix_screen.gd").new()
	t.add_child(screen)
	var before := JSON.stringify(Profile.genome)
	for fid in HelixDB.family_ids():
		screen.select(fid,1)
	for page in ["Inspection","Laboratory","Loadout","Overview"]:
		screen.assay.open(page)
	t.eq(JSON.stringify(Profile.genome),before,"browsing is read only")
	screen.queue_free()

func _menu_press(menu: Control, title: String) -> void:
	for button in menu.find_children("*","Button",true,false):
		if button.text.begins_with(title) or button.accessibility_name.begins_with(title):
			button.pressed.emit()
			return
	t.check(false,"Menu action missing "+title)

func test_menu() -> void:
	var readout := preload("res://scripts/ui/helix/assay_readout.gd")
	var before := HelixDB.expressed("overdrive",2,"")
	var after := HelixDB.expressed("overdrive",3,"")
	t.eq(readout.changes(before,after),{"Movement speed":"+27%  →  +29%"},"hide unchanged stats")
	for fid in HelixDB.family_ids():
		var previous := {}
		for level in range(1,HelixDB.tier_count(fid)+1):
			var d := HelixDB.expressed(fid,level,"")
			t.check(not readout.rows(d).is_empty(),fid+" shows effects")
			if level>1:
				t.check(not readout.changes(previous,d).is_empty(),fid+" shows level changes")
			previous = d
		for evolution in HelixDB.family(fid).evolutions:
			var changes := readout.changes(previous,HelixDB.expressed(fid,HelixDB.tier_count(fid),evolution))
			changes.erase("Base instability")
			t.check(not changes.is_empty(),fid+" shows "+evolution)
	Profile.new_profile()
	var screen := preload("res://scripts/ui/helix/helix_screen.gd").new()
	t.add_child(screen)
	var menu := screen.assay
	menu.open("Loadout")
	_menu_press(menu,"Browse active")
	t.eq(menu.page,"Pathways","empty loadout links to learning")
	menu.pick("predator_form")
	_menu_press(menu,"Research Eidolon")
	t.eq(menu.sample,"Eidolon","link selects the required research")
	Profile.adaptations = ["overdrive","improved_endurance"]
	Profile.genome.levels = {"overdrive":2,"improved_endurance":1}
	Profile.genome.knowledge = ["Motor"]
	menu.pick("overdrive")
	_menu_press(menu,"Full effects")
	_menu_press(menu,"‹  Back")
	_menu_press(menu,"Upgrade")
	t.check(menu.pending!="","spending requires confirmation")
	_menu_press(menu,"Cancel")
	t.eq(menu.pending,"","cancel clears the request")
	_menu_press(menu,"Upgrade")
	menu.open("Laboratory")
	menu.commit()
	t.eq(Profile.genome.points,4,"navigation cancels purchase")
	menu.pick("overdrive")
	_menu_press(menu,"Upgrade")
	_menu_press(menu,"Confirm")
	t.eq(Profile.genome.points,1,"confirmed purchase charges once")
	t.eq(Profile.genome.levels.overdrive,3,"confirmed upgrade")
	menu.open("Loadout")
	_menu_press(menu,"Overdrive")
	t.eq(Profile.helix_loadout[0].family,"overdrive","assign to selected slot")
	_menu_press(menu,"Manage passives")
	_menu_press(menu,"Improved Endurance")
	t.eq(Profile.genome.passives,["improved_endurance"],"enable passive")
	Profile.begin_raid()
	menu.select_slot(0)
	menu.equip(0,"")
	t.eq(Profile.helix_loadout[0].family,"overdrive","read only during deployment")
	Profile.apply_raid_result({"outcome":"extracted"})
	screen.queue_free()

func test_passive_expression_and_legacy_heat() -> void:
	Profile.new_profile()
	var legacy := Profile.to_dict()
	legacy.erase("genome")
	legacy.adaptations = ["heat_dissipation","sensory"]
	legacy.helix_loadout = [{"family":"heat_dissipation"},{"family":"sensory","cap":2}]
	Profile.from_dict(legacy)
	t.eq(Profile.genome.passives,["thermal_regulation"],"separate passive bank")
	t.eq(Profile.genome.evolutions.thermal_regulation,"Heat Resistance","old adaptation preserved")
	t.eq(Profile.helix_loadout[1].family,"hyperawareness","legacy slot unchanged")
	t.eq(Profile.genome.levels.hyperawareness,3,"legacy learned levels")
	Profile.new_profile()
	Profile.infection.severity = 50
	var hx := HelixController.new()
	for fid in HelixDB.family_ids():
		if not HelixDB.is_passive(fid):
			continue
		Profile.adaptations=[fid]
		t.eq(HelixProgression.transact(Profile,"enable",fid),"","enable "+fid)
		hx.setup(Profile.helix_loadout)
		var d := HelixDB.tier_def(fid,1)
		for key in d.effects:
			t.eq(hx.mod(key),d.effects[key],"applied "+fid+" / "+key)
		t.eq(HelixProgression.transact(Profile,"disable",fid),"","disable "+fid)
		hx.setup(Profile.helix_loadout)
		for key in d.effects:
			t.eq(hx.mod(key),HelixEffects.default_value(key),"restored "+key)
	hx.free()
	Profile.adaptations=["tissue_regeneration","mutation_recovery","pounce","anchoring"]
	t.eq(HelixProgression.transact(Profile,"enable","mutation_recovery"),"","first expensive passive")
	t.check(HelixProgression.transact(Profile,"enable","tissue_regeneration")!="","over capacity denied")
	t.eq(Profile.equip_adaptation(0,"pounce"),"","motor")
	t.check(Profile.equip_adaptation(1,"anchoring")!="","incompatible pair")
	Profile.genome.knowledge = HelixDB.data().research.keys()
	t.eq(HelixProgression.capacity(Profile.genome),20,"maximum capacity")

func test_shield_signature_and_travel() -> void:
	var r: Raid = await _raid(44)
	var p := r.player
	var hx := p.helix
	p.global_position = _f(r,0,.1,10)
	p._yaw = 0
	p._pitch = 0
	await _frames(15)
	Profile.adaptations = HelixDB.family_ids()
	Profile.infection.severity=60
	Profile.infection.suppression=0
	hx.setup([{"family":"bulwark"},{"family":"biological_mimicry"},{"family":"tendril_grapple"}])
	var before := p.stamina
	t.check(hx.request(2)!="","no unmarked grapple")
	t.eq(p.stamina,before,"invalid traversal is free")
	t.eq(hx.request(1),"","mimicry")
	t.check(hx.recognition(10,"drifter",false)<hx.recognition(10,"stalker",false),"specialized recognition")
	t.eq(hx.recognition(2,"drifter",false),1.0,"proximity")
	t.eq(hx.recognition(12,"drifter",true),1.0,"memory")
	t.eq(hx.request(0),"","shield")
	_advance(hx,.3)
	var hit := DamageInfo.ballistic(100,0,p.eye_pos()-Vector3.UP*.29,p.look_dir(),null)
	t.eq(hx.protect(hit),100.0,"rear exposed")
	hit.direction = -p.look_dir()
	t.eq(hx.protect(hit),10.0,"limited shield")
	t.check(not hx.is_active("bulwark"),"depleted")
	t.eq(hx.protect(hit),100.0,"no phantom coverage")
	hx.end_all()
	hx.setup([{"family":"pounce"}])
	t.eq(hx.request(0),"","clear landing")
	var start := p.global_position
	await _frames(55)
	var travel := start.distance_to(p.global_position)
	t.check(travel>4 and travel<6.2,"bounded leap %.2f m"%travel)
	t.check(not p.traversing(),"route released")
	hx.setup([{"family":"predator_form"},{"family":"recovery"},{"family":"bone_spikes"}])
	p.stamina=100
	t.eq(hx.request(0),"","predator")
	t.check(hx.request(1)!="","form whitelist")
	t.eq(hx.request(2),"","compatible offensive form")
	hx.interrupt()
	t.check(not hx.hands_busy(),"interrupt releases hands")
	await _done(r)

func test_evolution_and_milestones() -> void:
	Profile.new_profile()
	Profile.currency = 10000
	var g := Profile.genome
	g.knowledge = HelixDB.data().research.keys()
	var hx := HelixController.new()
	Profile.infection.severity = 65
	for fid in HelixDB.family_ids():
		Profile.adaptations.append(fid)
		g.levels[fid] = HelixDB.tier_count(fid)
		var previous := ""
		for branch in HelixDB.family(fid).evolutions:
			g.rest_until = 0
			var before := Profile.currency
			t.eq(HelixProgression.transact(Profile,branch,fid,previous),"","choose "+branch)
			t.eq(Profile.currency,before-(int(HelixDB.num("respec_fee")) if previous!="" else 0),"reassignment fee")
			t.check(HelixProgression.transact(Profile,branch,fid,previous)!="","cannot replay "+branch)
			var d := hx.definition(fid,g.levels[fid])
			t.eq(d.name,branch,"one choice")
			if not HelixDB.is_passive(fid):
				t.check(not hx.definition(fid,3).has("evolved"),"dormant below IV")
			previous = branch
	t.check(HelixProgression.transact(Profile,"Wide Sweep","tendril_lash","Grasping Tendril")!="","recovery window")
	var points := int(g.points)
	for i in 16:
		hx.successes.clear()
		hx.credit("recovery")
		hx.credit("recovery")
	t.eq(g.points,points+4,"only 1, 3, 7, 15 successes award AP")
	t.eq(g.uses.recovery,16,"one use per raid")
	hx.free()
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome":"extracted","helix_activations":1,"value_found":200})
	t.eq(g.points,points+4,"empty activation is worth nothing")
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome":"extracted","helix_successes":1,"value_found":200})
	t.eq(g.points,points+5,"productive extraction")
	t.check(Profile.save(),"persist genome")
	Profile.genome = HelixProgression.fresh()
	t.check(Profile.load_save(),"reload genome")
	t.eq(Profile.genome.points,points+5,"points survive reload")
	t.eq(Profile.genome.evolutions.tendril_lash,"Grasping Tendril","choice survives reload")

func test_obstruction_boss_and_corrosion() -> void:
	var r: Raid = await _raid(39)
	var p := r.player
	p.global_position = _f(r,0,.1,10)
	p._yaw = 0
	p._pitch = deg_to_rad(-9)
	await _frames(10)
	var boss := r.spawn_collector({"pos":_f(r,0,.1,8),"squad_id":"terminal_collector"})
	boss.set_physics_process(false)
	boss.global_position = p.global_position+Vector3.FORWARD*2
	var wall := StaticBody3D.new()
	var block := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3,3,.12)
	block.shape = box
	wall.add_child(block)
	r.add_child(wall)
	wall.global_position = p.global_position+Vector3.UP+Vector3.FORWARD
	await _frames(3)
	var hx := p.helix
	Profile.infection.severity = 60
	Profile.adaptations = HelixDB.family_ids()
	Profile.genome.levels.tendril_lash = 4
	Profile.genome.evolutions.tendril_lash = "Grasping Tendril"
	hx.setup([{"family":"tendril_lash"},{"family":"seismic_slam"},{"family":"corrosive_expulsion"}])
	t.eq(hx.request(0),"","grasp windup")
	_advance(hx,.6)
	t.eq(boss.hp,boss.max_hp,"solid cover")
	t.check(hx.slots[0].struck.is_empty(),"no false contact")
	hx.end_all()
	wall.queue_free()
	await _frames(3)
	_advance(hx,16)
	t.eq(hx.request(0),"","grasp exposed Collector")
	_advance(hx,.6)
	t.eq(hx.slots[0].struck.size(),1,"one boss contact")
	t.check(hx.combat.held.is_empty(),"boss resists grasp")
	t.check(boss.velocity.length()<=1.1,"mass limits shove")
	_advance(hx,1.5)
	t.eq(hx.request(2),"","expel")
	_advance(hx,.5)
	t.eq(hx.combat.wounds.size(),1,"one corrosion application")
	if not hx.combat.wounds.is_empty():
		t.eq(hx.combat.wounds[0].ticks,6,"six scheduled ticks at contact")
		_advance(hx,.25)
		t.eq(hx.combat.wounds[0].ticks,5,"one of six ticks")
	_advance(hx,6)
	t.check(hx.combat.wounds.is_empty(),"finite corrosion")
	t.eq(hx.request(1),"","ground slam")
	_advance(hx,1)
	t.eq(hx.slots[1].struck.size(),1,"one radial contact")
	t.check(boss.hp<boss.max_hp and boss.hp>0,"boss damaged and alive")
	hx.end_all()
	t.check(not hx.hands_busy(),"clean release")
	await _done(r)

func test_surveyed_route() -> void:
	var r: Raid = await _raid(45)
	var p := r.player
	var hx := p.helix
	p.global_position = _f(r,0,.1,10)
	p._yaw = 0
	p._pitch = 0
	await _frames(12)
	var start := p.global_position
	var ladder := preload("res://scripts/world/building_ladder.gd").new()
	ladder.position = start+Vector3.FORWARD*1.35
	r.add_child(ladder)
	var floor_body := StaticBody3D.new()
	var slab := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=Vector3(3,.2,2)
	slab.shape = box
	floor_body.add_child(slab)
	r.add_child(floor_body)
	floor_body.global_position = ladder.landing(true)-Vector3.UP*.1
	await _frames(3)
	Profile.infection.severity=50
	Profile.adaptations=["wall_grip","tendril_grapple"]
	hx.setup([{"family":"wall_grip"},{"family":"tendril_grapple"}])
	p.intent_override = DPMIntent.new()
	t.eq(hx.request(0),"","adhere at surveyed wall")
	await _frames(36)
	t.check(p.traversing() and p.velocity.length()<.05,"clings without input")
	p.intent_override.move.y = -1
	for frame in 200:
		await _frames(1)
		if not p.traversing():
			break
	p.intent_override.move.y = 0
	t.check(not p.traversing() and p.global_position.y>start.y+2.6,"climb and land")
	p.global_position = start+Vector3.UP*.1
	p.velocity = Vector3.ZERO
	p._pitch = .65
	await _frames(16)
	t.eq(hx.request(1),"","pull on same route")
	await _frames(65)
	t.check(not p.traversing() and p.global_position.distance_to(ladder.landing(true))<.2,"grapple lands and releases")
	await _done(r)

func test_active_windows_and_expression() -> void:
	# Independent level-one reference values, including short animation windows.
	var timings := {
		"overdrive":[15,60,12], "pounce":[.65,25,10], "wall_grip":[12,35,8],
		"hyperawareness":[20,60,10], "nocturnal_adaptation":[60,45,8],
		"resonance":[8,35,8], "neural_acceleration":[8,60,12],
		"reinforcement":[20,60,12], "bulwark":[10,45,12], "anchoring":[8,30,8],
		"recovery":[25,120,15], "last_stand":[10,0,25], "pain_suppression":[30,75,12],
		"biological_mimicry":[60,120,15], "metabolic_override":[30,120,15],
		"dermal_camouflage":[45,60,8], "tendril_lash":[.87,15,8],
		"bone_spikes":[20,40,10], "bio_spike":[.95,35,10], "corrosive_expulsion":[.85,40,12],
		"seismic_slam":[1,35,15], "tendril_grapple":[1.35,20,8], "predator_form":[45,240,35]}
	var r: Raid = await _raid(46)
	var p := r.player
	p.global_position = _f(r,0,.1,10)
	await _frames(12)
	Profile.adaptations = HelixDB.family_ids()
	var hx := p.helix
	for id in timings:
		var d := HelixDB.tier_def(id,1)
		t.eq(d.duration,float(timings[id][0]),id+" duration")
		t.eq(d.cooldown,float(timings[id][1]),id+" recovery")
		t.eq(d.instability,float(timings[id][2]),id+" instability")
		if id in ["pounce","wall_grip","tendril_grapple","last_stand"]:
			continue # Separate motion and lethal wound fixtures.
		for n in range(1,6):
			Profile.genome.instability = 0
			Profile.genome.levels[id] = n
			Profile.infection.severity = 60
			p.stamina = 100
			hx.setup([{"family":id}])
			t.eq(hx.request(0),"",id+" commit")
			t.eq(hx.slots[0].tier,n,id+" expression")
			t.eq(hx.slots[0].cooldown_t,0.0,id+" no premature cooldown")
			var def := HelixDB.tier_def(id,n)
			for key in def.effects:
				t.eq(hx.mod(key),def.effects[key],id+" applies "+key)
			hx.end_all()
			t.check(not hx.any_active() and not hx.hands_busy(),id+" released")
			t.eq(hx.slots[0].cooldown_t,def.cooldown,id+" interruption cooldown")
	Profile.infection.severity = 60
	Profile.genome.instability = 100
	Profile.genome.crisis = 20
	hx.setup([])
	_advance(hx,19.75)
	t.check(not p.dead,"crisis grace period")
	_advance(hx,.25)
	t.check(p.dead and p.get_meta("death_cause","")=="HELIX crisis","untreated crisis")
	await _done(r)

func test_signal_evidence_and_field_treatment() -> void:
	var r: Raid = await _raid(47)
	var p := r.player
	p.global_position = _f(r,0,.1,10)
	p._yaw = 0
	p._pitch = 0
	await _frames(12)
	var hx := p.helix
	Profile.adaptations = HelixDB.family_ids()
	Profile.infection.severity = 50
	hx.setup([{"family":"resonance"},{"family":"dermal_camouflage"},{"family":"nocturnal_adaptation"}])
	var e := r.spawn_infected("stalker",p.global_position+Vector3.FORWARD*5)
	e.set_physics_process(false)
	var wall := StaticBody3D.new()
	var block := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4,3,.15)
	block.shape = box
	wall.add_child(block)
	r.add_child(wall)
	wall.global_position = p.global_position+Vector3.UP+Vector3.FORWARD*2
	await _frames(3)
	t.eq(hx.request(0),"","sense vibrations")
	e._move_speed = 0
	hx._update_sense(.3)
	t.check(hx.disturbances.is_empty(),"stationary target silent")
	e._move_speed = 2
	hx._update_sense(.3)
	t.check(not hx.disturbances.is_empty(),"movement through thin partition")
	if not hx.disturbances.is_empty():
		t.check(not hx.disturbances[0].has("position") and not hx.disturbances[0].has("id"),"ambiguous cue")
	t.eq(e._echo,0.0,"no wall outline")
	box.size = Vector3(4,3,.8)
	await _frames(3)
	hx._update_sense(.3)
	t.check(hx.disturbances.is_empty(),"thick partition blocks vibrations")
	t.eq(hx.request(1),"","pigmentation")
	t.eq(hx.request(2),"","dark vision")
	p.character.set_condition("dusk",true)
	p._update_eyes(3)
	var exposure := p._eyes.exposure_multiplier if p._eyes else 0.0
	var concealment := p.light_detect_mult()
	t.check(exposure>=1.5 and concealment>=.75 and concealment<1,"dark adaptation and bounded concealment")
	p.character.set_condition("dusk",false)
	p._update_eyes(3)
	t.check(p._eyes!=null and p._eyes.exposure_multiplier<exposure,"adapts back to daylight")
	t.check(p.light_detect_mult()>concealment,"less concealment in daylight")
	hx.end_all()
	var observer := r.spawn_legacy_scavenger({"pos":p.global_position+Vector3.BACK*3,"faction":"redline"})
	observer.set_physics_process(false)
	observer.global_position = p.global_position+Vector3.BACK*3
	var director := preload("res://scripts/events/director.gd").new()
	director.raid = r
	Profile.infection.severity = 7
	director.observe(10)
	t.check(not r.are_hostile(p,observer) and director.stage==0,"low evidence neutral")
	Profile.infection.severity = 40
	hx.setup([{"family":"bulwark"}])
	t.eq(hx.request(0),"","witnessed shield")
	director.observe(1.1)
	t.eq(director.stage,2,"witnessed transformation warns")
	observer.global_position += Vector3.RIGHT*65
	director.observe(5)
	t.eq(director.stage,0,"no unseen detection")
	hx.end_all()
	observer.global_position -= Vector3.RIGHT*65
	Profile.infection.severity = 82
	director.observe(12)
	t.check(r.are_hostile(p,observer) and director.stage>=4,"detected symptoms escalate")
	director.free()
	Profile.genome.instability = 100
	Profile.genome.crisis = 1
	var drug := p.loadout.find_stack(func(item): return item.id=="treat_suppressant")
	t.check(drug!=null,"starter suppressant")
	if drug:
		p.condition._apply_medicine(drug,p.condition)
		t.eq(Profile.genome.instability,70.0,"medical stabilization")
		t.eq(Profile.genome.crisis,0.0,"timer cleared")
		t.check(Profile.infection.severity<82 and "resonance" in Profile.adaptations,"suppression preserves knowledge")
	await _done(r)
