extends RefCounted
## Traits, skills and perks against the real systems. Every effect key has a probe that measures
## what its consumer actually does, so an effect that is defined but not wired fails here.

var t
var r: Raid
var p: Player
var c: CharacterProgression
var hub: Control
var field := Vector3.ZERO

## Presentation only: they change what is drawn, not a value that can be measured headless.
const VISUAL := ["glare", "tunnel", "diagnose", "infected_insight", "helix_insight"]

func _setup() -> void:
	var d: Dictionary = TraitDB.data().duplicate(true)
	d.wired_phase = 9
	TraitDB.override(d)
	Profile.new_profile()
	r = Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(11, []))
	await t.get_tree().process_frame
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	for e in r.infected:
		e.queue_free()
	r.infected.clear()
	p = r.player
	c = p.character
	field = r.zone.landmarks.ai_field
	# Nothing for probe supplies to merge into: each one must be its own stack.
	for s in p.loadout.all_stacks_flat():
		if s.def().has("medical") or s.def().has("treatment"):
			p.loadout.remove_stack(s)
	# The tracker and player are driven by hand from here on.
	p.set_physics_process(false)
	p.tracker.set_physics_process(false)
	p.weapons.set_process(false)
	p.condition.set_process(false)
	p.melee.set_physics_process(false)
	await t.get_tree().physics_frame
	hub = load("res://scripts/ui/hub.gd").new()
	t.add_child(hub)
	await t.get_tree().process_frame

func _teardown() -> void:
	hub.queue_free()
	r.queue_free()
	await t.get_tree().process_frame
	TraitDB.override({})
	Profile.delete_save()
	Profile.new_profile()

## What the probes put into the inventory, taken out again before the next one.
var _made: Array = []

func _give(id: String) -> ItemStack:
	var s := ItemStack.create(id)
	p.loadout.add_auto(s)
	_made.append(s)
	return s

## Puts the player back into a known state with nothing but `c` different.
func _reset() -> void:
	for s in _made:
		p.loadout.remove_stack(s)
	_made.clear()
	p.sprinting = false
	p.dpm.state.sprinting = false
	p.melee._countered = false
	p.weapons._draw_target = ""
	p.weapons._needs_pump = false
	p.condition._heal_rate = 0.0
	for e in r.infected:
		if is_instance_valid(e):
			e.free()
	r.infected.clear()
	p.global_position = field + Vector3(0, 0.1, 0)
	p.velocity = Vector3.ZERO
	p._yaw = 0.0
	p._pitch = 0.0
	p.rotation = Vector3.ZERO
	p.head.rotation = Vector3.ZERO
	p.stamina = 100.0
	p.max_stamina = 100.0
	p.exhausted = false
	p.crouching = false
	p.hold_target = null
	p.spotted_text = ""
	p.condition.bleeding = false
	p.condition.using_stack = null
	p.condition._heal_pool = 0.0
	p.condition.last_hit_time = -10.0
	p.melee._cd = 0.0
	p.melee._pending = -1.0
	p.weapons.state = "idle"
	p.weapons._lowered_for_item = false
	p.weapons._bloom = 0.0
	p.weapons._fire_cd = 0.0
	p.weapons._reload_events = []
	p.dpm.state.action = DPMState.Action.NONE
	p.dpm.state.stance = DPMState.Stance.STAND
	p.dpm._prone = false
	p.dpm._belly = false
	Profile.health = 100.0
	Profile.energy = 100.0
	Profile.hydration = 100.0
	Profile.injuries = LimbInjuries.new_state()
	Profile.infection = Infection.new_state()
	p.loadout.hands = null
	var gun: ItemStack = p.loadout.slots.primary
	gun.rounds = 10
	gun.jam = ""
	gun.fouling = 0.5
	gun.lube_level = 0.8
	gun.moisture = 0.0
	Stimuli.recent.clear()
	seed(99)

func _blank() -> void:
	c.reset()

func _last_noise() -> float:
	return float(Stimuli.recent.back().radius) if not Stimuli.recent.is_empty() else 0.0

func _enemy(kind: String, at: Vector3) -> Infected:
	var e := r.spawn_infected(kind, at)
	e.set_physics_process(false)
	e.set_process(false)
	return e

func _box(locked := false, hidden := false, table := "crate") -> LootContainer:
	var lc := LootContainer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	lc.setup("Box", table, rng)
	lc.locked = locked
	lc.hidden = hidden
	lc.grid = InvGrid.new(4, 4)
	lc.grid.add_auto(ItemStack.create("val_watch"))
	r.add_child(lc)
	return lc

## Runs `fn` with a temporary node and frees it.
func _with(n: Node, fn: Callable) -> Variant:
	var out: Variant = fn.call(n)
	n.free()
	return out

func _ledge_cost(stamina: float) -> Array:
	var box := StaticBody3D.new()
	box.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4, 1.0, 0.5)
	cs.shape = bs
	box.add_child(cs)
	r.add_child(box)
	box.global_position = p.global_position + Vector3(0, 0.4, -0.75)
	PhysicsServer3D.body_set_state(box.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, box.global_transform)
	p.stamina = stamina
	p.dpm.mods.evaluate(p, p.dpm.cfg)
	var ok := p.dpm._try_route(Vector3.FORWARD)
	var cost := stamina - p.stamina
	p.dpm.state.action = DPMState.Action.NONE
	p.dpm._set_height(p.dpm.cfg.stand_height)
	box.free()
	return [ok, cost]

func _use(id: String) -> ItemStack:
	var s := ItemStack.create(id, 1)
	p.loadout.add_auto(s)
	_made.append(s)
	if not p.loadout.holds(s):
		t.check(false, "no room for %s" % id)
	p.condition.start_use(s)
	return s

func _finish_use() -> void:
	p.condition._update_item_use(1000.0)

## Uses a supply over and over, and counts how many were not used up.
func _saved(id: String, n: int) -> int:
	var kept := 0
	for i in n:
		p.condition.bleeding = true
		Profile.health = 50.0
		Profile.injuries.leg_l = 0.5
		var s := _use(id)
		var had := s.count * 100 + s.uses
		_finish_use()
		if p.loadout.holds(s) and s.count * 100 + s.uses >= had:
			kept += 1
		p.loadout.remove_stack(s)
	return kept

func _worth(v: bool) -> float:
	return 1.0 if v else 0.0

## What the consumer of one key does right now. Higher or lower is judged against a blank survivor.
func _probe(key: String) -> float:
	_reset()
	var cfg := p.dpm.cfg
	var w := p.weapons
	match key:
		"sprint_drain_mult":
			var i := DPMIntent.new()
			i.move = Vector2(0, -1)
			i.sprint = true
			p.intent_override = i
			p.set_physics_process(true)
			for k in 40:
				p._physics_process(1.0 / 60.0)
			p.set_physics_process(false)
			p.intent_override = null
			return 100.0 - p.stamina
		"stamina_regen_mult": return p.condition.stamina_regen_mult()
		"max_stamina_mult": return p.condition.max_stamina_mult()
		"stamina_delay_mult":
			p._spend_stamina(1.0)
			return p._stamina_delay
		"carry_comfort_add": return p.carry_comfort()
		"carry_limit_add": return p.carry_limit()
		"pack_weight_mult": return p.burden()
		"bulky_strain_mult":
			p.loadout.hands = ItemStack.create("val_centrifuge")
			return p.bulky_mult(1.5)
		"traverse_stamina_mult":
			return _ledge_cost(100.0)[1]
		"climb_spent":
			return _worth(_ledge_cost(3.0)[0])
		"agility_stamina_mult":
			p.dpm.mods.evaluate(p, cfg)
			p.dpm._try_dive(DPMIntent.new(), Vector3.FORWARD, true)
			return 100.0 - p.stamina
		"recovery_mult":
			p.dpm.mods.evaluate(p, cfg)
			return p.dpm.mods.recovery
		"balance_mult":
			p.dpm.mods.evaluate(p, cfg)
			return p.dpm.mods.balance
		"stagger_resist_mult":
			p.dpm.mods.evaluate(p, cfg)
			for k in 200:
				p.dpm.state.action = DPMState.Action.NONE
				p.dpm.apply_knockback(Vector3(0.1 * k, 0, 0))
				if p.dpm.state.action == DPMState.Action.STAGGER:
					return 0.1 * k
			return 99.0
		"fall_damage_mult":
			p.condition.take_fall_damage(10.0)
			return 100.0 - Profile.health
		"noise_mult":
			p._footstep(3.0)
			return _last_noise()
		"handling_noise_mult":
			var d: Door = r.get_tree().get_first_node_in_group("doors")
			d.interact(p)
			return _last_noise()
		"visibility_mult":
			p.velocity = Vector3(1, 0, 0)
			p.crouching = c.condition("crouched")
			var e := _enemy("runner", field + Vector3(0, 0.1, 12))
			var far := 0.0
			for k in 45:
				e.global_position = field + Vector3(0, 0.1, 8.0 + k * 0.5)
				e._facing = PI
				e._sense_t = 0.0
				e._perceive(0.01)
				if e.sees_target:
					far = 8.0 + k * 0.5
			return far
		"stand_noise":
			var i := DPMIntent.new()
			i.crouch = true
			p.intent_override = i
			for k in 60:
				p._physics_process(1.0 / 60.0)
			Stimuli.recent.clear()
			i.crouch = false
			for k in 60:
				p._physics_process(1.0 / 60.0)
			p.intent_override = null
			return _worth(Stimuli.recent.any(func(s): return s.source == p and is_equal_approx(s.radius, 6.0)))
		"sound_cues", "cue_identify":
			p.tracker.cues = []
			p.tracker.heard(p.global_position + Vector3(0, 0, 4), 30.0, "roar", null, 4.0)
			if p.tracker.cues.is_empty():
				return 0.0
			return _worth(p.tracker.cues[0].heavy) if key == "cue_identify" else 1.0
		"hearing_range_mult": return p.hearing_mult()
		"watched_range":
			var e := _enemy("runner", field + Vector3(0, 0.1, 6))
			e.sees_target = true
			e._move_speed = 2.0
			p.tracker._update_infected(0.2)
			return float(p.tracker.watchers.size())
		"spot_range_add", "record_range_add":
			var n: Node3D
			if key == "spot_range_add":
				n = r.spawn_loose_item(ItemStack.create("val_watch"), p.global_position)
			else:
				n = RecordNote.new()
				n.record_id = "intake_log"
				r.add_child(n)
				Interactables.add_trigger_box(n, Vector3(0.6, 0.6, 0.6))
			n.global_position = p.eye_pos() + p.look_dir() * 4.2
			for b in n.find_children("*", "StaticBody3D", true, false):
				(b as StaticBody3D).global_position = n.global_position
				PhysicsServer3D.body_set_state(b.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, (b as StaticBody3D).global_transform)
			p._update_interaction(0.0, false)
			n.free()
			return _worth(p.spotted_text != "")
		"discover_range_mult":
			return _with(_box(false, true), func(lc):
				p.crouching = true
				for k in 60:
					lc.global_position = p.global_position + Vector3(0.1 * k, 0, 0)
					if not lc.can_discover(p):
						return 0.1 * k
				return 9.0)
		"discover_standing":
			return _with(_box(false, true), func(lc):
				lc.global_position = p.global_position + Vector3(1, 0, 0)
				return _worth(lc.can_discover(p)))
		"dark_exposure":
			c.set_condition("dusk", true)
			p._update_eyes(60.0)
			return p._eyes.exposure_multiplier if p._eyes != null else 1.0
		"far_blur":
			p._update_eyes(1.0)
			return _worth(p._eyes != null and p._eyes.dof_blur_far_enabled)
		"distractible":
			return _with(_box(), func(lc):
				p.hold_target = lc
				p.hold_time = 2.0
				p.hold_progress = 1.5
				p.on_stimulus(p.global_position, 60.0, "scream", null, 5.0)
				p.hold_target = null
				return 1.5 - p.hold_progress)
		"reload_time_mult":
			w.start_reload()
			return w.reload_total()
		"ads_time_mult":
			w.ads_t = 0.0
			Input.action_press("aim")
			w._handle_input(0.02)
			Input.action_release("aim")
			return -w.ads_t
		"draw_time_mult": return w.draw_time()
		"clear_time_mult":
			w.force_malfunction("feed")
			w._start_clear()
			return w._clear_time
		"recoil_recover_mult":
			w._recoil_accum = 50.0
			w._recover_recoil(0.1)
			var back := 50.0 - w._recoil_accum
			w._recoil_accum = 0.0
			return back
		"bloom_mult":
			w._fire()
			return w._bloom
		"sway_mult": return p.condition.sway_mult()
		"exhausted_sway_mult":
			p.exhausted = true
			w._sway_t = 0.7
			return w._aim_sway_offset().length()
		"flinch_mult":
			p.condition._flinch(20.0)
			return absf(p._pitch)
		"clear_saves_round":
			w.stack.jam = "fire"
			w.state = "clearing"
			w.state_t = 1.0
			w._reload_events = [{"t": 0.5, "ev": "cleared"}]
			w._process_reload()
			return float(w.stack.rounds)
		"melee_stamina_mult":
			p.melee.request()
			return 100.0 - p.stamina
		"melee_cooldown_mult":
			p.melee.request()
			return p.melee._cd
		"melee_shove_mult", "melee_stagger", "grapple":
			var e := _enemy("runner", field + Vector3(0, 0.1, -1.1))
			e.hp = 9999.0
			e.stagger_threshold = 30.0
			e.velocity = Vector3.ZERO
			e.state = Infected.S.ATTACK
			if key == "melee_stagger":
				e.unbalance(c.mod("melee_stagger"))
				return e._dmg_window
			for h in e.hitboxes:
				PhysicsServer3D.area_set_transform(h.get_rid(), h.global_transform)
			# Light, but with room to spare, so only the grapple itself can stagger it.
			e.stagger_threshold = 59.0
			e._dmg_window = -500.0
			p.melee.resolve()
			return e.velocity.length() if key == "melee_shove_mult" else _worth(e.state == Infected.S.STAGGER)
		"counter_window":
			p.condition.last_hit_time = Time.get_ticks_msec() / 1000.0
			p.melee._cd = 0.5
			return _worth(p.melee.request())
		"search_time_mult": return _with(_box(), func(lc): return lc.get_interact_time(p))
		"search_noise_mult": return _with(_box(), func(lc): return lc.noise_radius(p))
		"search_hint": return _with(_box(), func(lc): return _worth(lc.insight(p) != ""))
		"force_time_mult", "lockpick": return _with(_box(true), func(lc): return lc.get_interact_time(p) * (1.0 if key == "force_time_mult" else -1.0))
		"force_noise_mult": return _with(_box(true), func(lc): return lc.noise_radius(p))
		"secure_time_mult": return _with(_box(false, false, "safe_valuables"), func(lc): return lc.get_interact_time(p))
		"medtac_time_mult": return _with(_box(false, false, "research_case"), func(lc): return lc.get_interact_time(p))
		"lift_time_mult": return _with(r.spawn_loose_item(ItemStack.create("val_centrifuge"), field), func(li): return li.get_interact_time(p))
		"appraise": return _with(r.spawn_loose_item(ItemStack.create("val_watch"), field), func(li): return _worth(li.get_prompt(p).contains("scrip")))
		"regulation_mult":
			p.thermal._apply_physiology()
			return p.thermal.body.regulation_mult
		"cold_tolerance_c":
			p.thermal._apply_physiology()
			return p.thermal.body.cold_tolerance_c
		"heat_tolerance_c":
			p.thermal._apply_physiology()
			return p.thermal.body.heat_tolerance_c
		"hunger_mult", "thirst_mult":
			p.thermal.simulate(5.0)
			return 100.0 - (Profile.energy if key == "hunger_mult" else Profile.hydration)
		"need_penalty_mult":
			Profile.energy = 0.0
			return -p.thermal.max_stamina_mult()
		"food_mult":
			Profile.energy = 20.0
			Consumables.consume(ItemDB.get_def("food_ration"), c)
			return Profile.energy
		"wet_mult", "dry_mult":
			p.thermal._gather()
			var th := p.thermal
			th.env.rain = 1.0 if key == "wet_mult" else 0.0
			th.env.humidity = 0.2
			for s: ItemStack in th._layers:
				s.moisture = 0.0 if key == "wet_mult" else 0.8
			th._update_moisture(10.0, ThermalBody.cfg())
			th.env.rain = 0.0
			return th.wetness if key == "wet_mult" else -th.wetness
		"service_time_mult":
			_use("maint_clean")
			return p.condition.use_time
		"service_save": return float(_saved("maint_lube_general", 20))
		"foul_mult":
			w._fire()
			return w.stack.fouling - 0.5
		"lube_wear_mult":
			w._fire()
			return 0.8 - w.stack.lube_level
		"clean_strip_mult":
			PlayerCondition.service(w.stack, ItemStack.create("maint_clean"), c)
			return 0.8 - w.stack.lube_level
		"armor_wear_mult":
			var a := ItemStack.create("armor_plate")
			p.loadout.slots.armor = a
			var full := a.durability
			var info := DamageInfo.melee(20, p.global_position + Vector3.UP, Vector3.FORWARD, null)
			info.zone = "torso"
			p.condition.apply_damage(info)
			p.loadout.slots.armor = null
			return full - a.durability
		"machine_time_mult", "machine_noise_mult", "running_noise_mult", "fuel_mult", "machine_insight":
			return _machine(key)
		"jury_rig":
			var s := Switchgear.new()
			r.add_child(s)
			for id in Switchgear.JURY_RIG:
				_give(id)
			var ok := s.can_jury_rig(p)
			s.free()
			return _worth(ok)
		"treat_time_mult":
			p.condition.bleeding = true
			_use("med_bandage")
			return p.condition.use_time
		"limb_treat_mult":
			Profile.injuries.leg_l = 1.0
			Profile.health = 50.0
			_use("med_kit")
			_finish_use()
			return 1.0 - Profile.injuries.leg_l
		"med_save": return float(_saved("med_bandage", 20))
		"heal_rate_mult":
			Profile.health = 30.0
			_use("med_kit")
			_finish_use()
			return p.condition._heal_rate
		"interrupt_resist":
			p.condition.bleeding = true
			_use("med_bandage")
			p.condition.apply_damage(DamageInfo.melee(15, p.global_position + Vector3.UP, Vector3.FORWARD, null))
			return _worth(p.condition.using_stack != null)
		"stabilize":
			p.condition.bleeding = true
			_use("med_bandage")
			p.condition.use_time = 1000.0
			p.condition._process(1.0)
			return Profile.health
		"injury_insight":
			Profile.injuries.leg_l = 0.2
			var hud: CanvasLayer = load("res://scripts/ui/hud.gd").new()
			var n: int = hud.injury_words(p).size()
			hud.free()
			return float(n)
		"injury_feel_mult":
			Profile.injuries.leg_l = 0.6
			return -p.condition.speed_mult()
		"low_health_slow_mult":
			Profile.health = 20.0
			return -p.condition.speed_mult()
		"cough_warning_add":
			Profile.infection.severity = 30.0
			p.condition._cough_timer = 5.0
			p.condition.cough_warning = 0.0
			p.condition._update_cough(0.01)
			return _worth(p.condition.cough_warning > 0.0)
		"harvest_time_mult": return _corpse().get_interact_time(p)
		"harvest_chance_add": return _corpse().harvest_odds(p)
		"rare_loot_mult":
			var rng := RandomNumberGenerator.new()
			rng.seed = 791
			var rare := 0
			for i in 2000:
				for s: ItemStack in ItemDB.roll_table("safe_valuables", rng, c.mod(key)):
					if s.id == "val_shard": rare += 1
			return float(rare)
		"headshot_chance_add", "no_damage_chance_add":
			seed(2207)
			var procs := 0
			for i in 1000:
				var shot: Dictionary = w._shot_effects()
				var proc: bool = shot.headshot if key == "headshot_chance_add" else shot.no_damage
				if proc:
					procs += 1
			return float(procs if key == "headshot_chance_add" else -procs)
		"specimen_insight": return _worth(_corpse().get_prompt(p).contains("%"))
		"analysis_mult":
			Profile.stash.add_auto(ItemStack.create("bio_samples"))
			var before := SkillProgression.total(c.skills, "biology")
			c.ledger = SkillProgression.new_ledger()
			hub.analyze(Profile.stash.stacks().filter(func(s): return s.id == "bio_samples")[0])
			return SkillProgression.total(c.skills, "biology") - before
		"analysis_save":
			var kept := 0
			for k in 20:
				c.ledger = SkillProgression.new_ledger()
				Profile.stash.add_auto(ItemStack.create("bio_samples"))
				var had := Profile.stash.count_of("bio_samples")
				hub.analyze(Profile.stash.stacks().filter(func(s): return s.id == "bio_samples")[0])
				if Profile.stash.count_of("bio_samples") == had:
					kept += 1
			return float(kept)
		"read_rate":
			c.study.credit = 0.0
			c.begin_raid()
			return float(c.study.credit)
	if key in VISUAL:
		return _worth(c.flag(key))
	return NAN

func _corpse() -> Infected:
	var e := _enemy("runner", field + Vector3(0, 0.1, -2))
	e.state = Infected.S.DEAD
	return e

func _machine(key: String) -> float:
	var m := ThermalMachine.new()
	r.add_child(m)
	m.configure("backup_power", PowerCircuit.new(), null, "b", [])
	m.global_position = field
	var out := 0.0
	match key:
		"machine_time_mult": out = m.get_interact_time(p)
		"machine_insight": out = _worth(m.get_prompt(p).contains("fuel"))
		_:
			m.interact(p)
			match key:
				"machine_noise_mult": out = _last_noise()
				"running_noise_mult":
					Stimuli.recent.clear()
					m._noise_t = 0.0
					m.tick(1.0)
					out = _last_noise()
				"fuel_mult":
					var had := m.fuel_s
					m.tick(10.0)
					out = had - m.fuel_s
	m.free()
	return out

## Keys whose probe is negated so that "up" always means the effect's own direction.
func _expect_up(key: String, value: float) -> bool:
	var meta: Dictionary = SkillEffects.KEYS[key]
	if meta.kind == "max":
		return true
	return value > SkillEffects.default_value(key)

func _moved(key: String, value: float, before: float, after: float) -> bool:
	# Probes that report a capability's absence as a higher number, or a negated time.
	return after > before + 0.00001 if _expect_up(key, value) else after < before - 0.00001

func test_every_effect_reaches_its_consumer() -> void:
	await _setup()
	var base := {}
	for key in SkillEffects.KEYS:
		_blank()
		base[key] = _probe(key)
		t.check(not is_nan(base[key]), "%s has a probe" % key)
	# Traits, one at a time.
	for id in TraitDB.selectable():
		var d := TraitDB.entry(id)
		for key in d.get("effects", {}):
			_blank()
			c.traits = [id]
			if d.has("when"):
				c.set_condition(d.when, true)
			c._refresh()
			var blank_at: float = base[key]
			if d.has("when"):
				c.traits = []
				c._refresh()
				blank_at = _probe(key)
				c.traits = [id]
				c._refresh()
			var got := _probe(key)
			t.check(_moved(key, float(d.effects[key]), blank_at, got), "trait %s: %s reaches gameplay (%.3f -> %.3f)" % [id, key, blank_at, got])
	# Perks at every rank.
	for id in PerkDB.ids():
		var d := PerkDB.entry(id)
		for rank in range(1, PerkDB.max_rank(id) + 1):
			var fx := PerkDB.effects(id, rank)
			for key in fx:
				_blank()
				if d.has("when"):
					c.set_condition(d.when, true)
				var blank_at := _probe(key)
				c.perk_slots = {d.skill: {"2": id}} if rank == 1 else {d.skill: {"2": id, "4": id}}
				c._refresh()
				var got := _probe(key)
				t.check(_moved(key, float(fx[key]), blank_at, got), "perk %s %d: %s reaches gameplay (%.3f -> %.3f)" % [id, rank, key, blank_at, got])
	# Skills, level 10 against level 0.
	for id in SkillDB.ids():
		var fx := SkillDB.effects_at(id, 10)
		for key in fx:
			_blank()
			# A mastered skill can't gain experience, so learning speed is measured just below it.
			SkillProgression.add(c.skills, id, SkillDB.xp_for_level(9) if key == "analysis_mult" else SkillDB.max_xp())
			c._refresh()
			var got := _probe(key)
			t.check(_moved(key, float(fx[key]), base[key], got), "skill %s: %s reaches gameplay (%.3f -> %.3f)" % [id, key, base[key], got])
	await _teardown()

func test_shot_effects_are_shared_by_a_shotgun_shell() -> void:
	await _setup()
	_blank()
	c.traits = ["four_leaf_clover"]
	c._refresh()
	seed(13)
	p.weapons.stack.ammo_type = "ammo_12buck"
	p.weapons.stack.rounds = 10
	r.ballistics._projectiles.clear()
	p.weapons._fire()
	var pellets: Array = r.ballistics._projectiles
	t.eq(pellets.size(), 8, "a buckshot shell creates eight projectiles")
	t.check(pellets.size() == 8 and pellets.all(func(projectile): return projectile.headshot == pellets[0].headshot), "every pellet shares the shell's headshot roll")
	r.ballistics._projectiles.clear()
	_blank()
	c.traits = ["no_leaf_clover"]
	c._refresh()
	p.weapons.stack.ammo_type = "ammo_12buck"
	p.weapons.stack.rounds = 10
	p.weapons._fire()
	pellets = r.ballistics._projectiles
	t.eq(pellets.size(), 8, "the next buckshot shell creates eight projectiles")
	t.check(pellets.size() == 8 and pellets.all(func(projectile): return projectile.no_damage == pellets[0].no_damage), "every pellet shares the shell's no-damage roll")
	await _teardown()

func test_lucky_headshot_and_unlucky_no_damage_hits() -> void:
	await _setup()
	var e := _enemy("runner", field + Vector3(0, 0.1, -5))
	var torso: Hitbox
	for hb: Hitbox in e.hitboxes:
		if hb.zone == "torso":
			torso = hb
			break
	var shot := {"dmg": 10.0, "pen": 20.0, "dist": 0.0, "falloff": [20.0, 60.0, 0.5], "headshot": true, "no_damage": false, "shooter": null, "weapon": "rifle_ak47"}
	var before := e.hp
	r.ballistics._hit_actor(shot, torso, e.global_position, Vector3.FORWARD)
	t.eq(before - e.hp, 30.0, "a proc'd torso hit uses the existing threefold headshot damage")
	shot.headshot = false
	shot.no_damage = true
	before = e.hp
	r.ballistics._hit_actor(shot, torso, e.global_position, Vector3.FORWARD)
	t.eq(e.hp, before, "a no-damage proc leaves infected health unchanged")
	await _teardown()

func test_actions_teach() -> void:
	await _setup()
	_blank()
	_reset()
	var xp := func(s: String) -> float: return SkillProgression.total(c.skills, s)
	# Firearms
	var e := _enemy("runner", field + Vector3(0, 0.1, -5))
	p.weapons.on_projectile_hit("hit", e)
	t.check(xp.call("firearms") > 0.0, "hitting an infected teaches Firearms")
	var had: float = xp.call("firearms")
	p.weapons.on_projectile_hit("hit", null)
	t.eq(xp.call("firearms"), had, "hitting nothing alive does not")
	p.weapons._shots_since_reload = 0
	p.weapons._learn_reload(25)
	t.eq(xp.call("firearms"), had, "topping up without shooting teaches nothing")
	p.weapons._shots_since_reload = 20
	p.weapons._learn_reload(20)
	t.check(xp.call("firearms") > had, "reloading after real shooting does")
	# Scavenging
	var box := _box()
	box.interact(p)
	had = xp.call("scavenging")
	t.check(had > 0.0, "searching teaches Scavenging")
	box.interact(p)
	t.eq(xp.call("scavenging"), had, "opening it again does not")
	var watch := ItemStack.create("val_watch")
	watch.found_in_raid = true
	r.on_item_picked(watch, p)
	t.check(xp.call("scavenging") > had, "recovering something valuable does")
	had = xp.call("scavenging")
	r.on_item_picked(watch, p)
	t.eq(xp.call("scavenging"), had, "dropping and picking it up again does not")
	var pile := ItemStack.create("ammo_45", 50)
	pile.found_in_raid = true
	r.on_item_picked(pile, p)
	had = xp.call("scavenging")
	var found: int = r.stats.items_found
	r.on_item_picked(pile.split(25), p)
	t.eq(xp.call("scavenging"), had, "nor does splitting it into new stacks")
	t.eq(r.stats.items_found, found, "which aren't counted as new finds")
	var own := ItemStack.create("val_watch")
	r.on_item_picked(own, p)
	t.eq(xp.call("scavenging"), had, "nor does anything brought in")
	box.free()
	# Medicine
	_reset()
	_use("med_kit")
	_finish_use()
	t.eq(xp.call("medicine"), 0.0, "treating nothing teaches nothing")
	Profile.health = 40.0
	p.condition.bleeding = true
	_use("med_kit")
	_finish_use()
	t.check(xp.call("medicine") > 0.0, "treating a real injury teaches Medicine")
	# Maintenance
	_reset()
	p.weapons.stack.fouling = 0.0
	p.weapons.stack.lube_level = 1.0
	PlayerCondition.service(p.weapons.stack, ItemStack.create("maint_lube_general"), c)
	t.eq(xp.call("maintenance"), 0.0, "servicing a perfect weapon teaches nothing")
	p.weapons.stack.lube_level = 0.1
	PlayerCondition.service(p.weapons.stack, ItemStack.create("maint_lube_general"), c)
	t.check(xp.call("maintenance") > 0.0, "servicing a neglected one teaches Maintenance")
	# Engineering
	_machine("machine_noise_mult")
	t.check(xp.call("engineering") > 0.0, "starting machinery teaches Engineering")
	# Survival
	Profile.energy = 100.0
	Profile.hydration = 100.0
	Consumables.consume(ItemDB.get_def("food_ration"), c)
	t.eq(xp.call("survival"), 0.0, "eating when full teaches nothing")
	Profile.energy = 20.0
	Consumables.consume(ItemDB.get_def("food_ration"), c)
	t.check(xp.call("survival") > 0.0, "eating when it matters teaches Survival")
	had = xp.call("survival")
	p.tracker._worst_exposure = 3
	p.thermal.body.core_c = p.thermal.body.baseline_c
	p.tracker._update_exposure()
	t.check(xp.call("survival") > had, "recovering from exposure teaches Survival")
	# Mobility
	_reset()
	p.dpm._route_exit = Vector3.ZERO
	p.dpm._end_route(true)
	had = xp.call("mobility")
	t.check(had > 0.0, "climbing teaches Mobility")
	p.dpm._end_route(true)
	t.eq(xp.call("mobility"), had, "climbing the same thing again does not")
	p.dpm._end_route(false)
	t.eq(xp.call("mobility"), had, "nor does a failed climb")
	p.velocity = Vector3.ZERO
	p.tracker._update_ground()
	t.eq(xp.call("mobility"), had, "nor standing still")
	# Close Quarters
	_reset()
	e = _enemy("runner", field + Vector3(0, 0.1, -1.1))
	p.melee._learn(e, true, false)
	t.check(xp.call("close_quarters") > 0.0, "striking an attacker teaches Close Quarters")
	# Fieldcraft
	_reset()
	e = _enemy("runner", field + Vector3(0, 0.1, 12))
	e.target = p
	e.state = Infected.S.CHASE
	e.awareness = 1.0
	p.tracker._update_infected(0.2)
	had = xp.call("fieldcraft")
	e.target = null
	e.state = Infected.S.RETURN
	e.awareness = 0.0
	e.sees_target = false
	p.tracker._update_infected(0.2)
	t.check(xp.call("fieldcraft") > had, "losing a pursuer teaches Fieldcraft")
	# Biology
	_reset()
	e = _corpse()
	e.harvest_chance = 1.0
	e.interact(p)
	had = xp.call("biology")
	t.check(had > 0.0, "harvesting teaches Biology")
	e.interact(p)
	t.eq(xp.call("biology"), had, "a corpse only once")
	var rec := RecordNote.new()
	rec.record_id = "helix_dossier"
	r.add_child(rec)
	rec.interact(p)
	t.check(xp.call("biology") > had, "research records teach Biology")
	had = xp.call("biology")
	rec.interact(p)
	t.eq(xp.call("biology"), had, "once")
	rec.free()
	await _teardown()

func test_undetected_passage() -> void:
	await _setup()
	_blank()
	_reset()
	var e := _enemy("runner", field + Vector3(0, 0.1, 10))
	e.state = Infected.S.IDLE
	p.tracker._update_infected(0.2)
	e.global_position = field + Vector3(0, 0.1, 30)
	p.tracker._update_infected(0.2)
	t.check(SkillProgression.total(c.skills, "fieldcraft") > 0.0, "slipping past an infected unseen teaches Fieldcraft")
	_blank()
	var seen := _enemy("runner", field + Vector3(0, 0.1, 10))
	seen.state = Infected.S.IDLE
	p.tracker._update_infected(0.2)
	seen.awareness = 0.9
	p.tracker._update_infected(0.2)
	seen.awareness = 0.0
	var had := SkillProgression.total(c.skills, "fieldcraft")
	seen.global_position = field + Vector3(0, 0.1, 30)
	p.tracker._update_infected(0.2)
	t.eq(SkillProgression.total(c.skills, "fieldcraft"), had, "but not if it noticed you")
	await _teardown()

## Traits must not get anyone out of the core survival rules.
func test_core_mechanics_still_apply() -> void:
	await _setup()
	_blank()
	for s in SkillDB.ids():
		SkillProgression.add(c.skills, s, SkillDB.max_xp())
		for m in SkillDB.milestones():
			PerkManager.choose(c.perk_slots, c.perk_params, c.skills, s, m, PerkManager.options(c.perk_slots, s, m)[0], "rifle")
	c.traits = TraitDB.selectable().filter(func(id): return not TraitDB.is_drawback(id) and not TraitDB.entry(id).get("start_state", false))
	for cond in SkillEffects.CONDITIONS:
		c.set_condition(cond, true)
	c._refresh()
	_reset()
	Profile.injuries.leg_l = 0.8
	p.dpm.mods.evaluate(p, p.dpm.cfg)
	t.check(not p.dpm.mods.can_sprint, "a crippled leg still can't sprint")
	Profile.injuries = LimbInjuries.new_state()
	Profile.injuries.arm_l = 0.9
	Profile.injuries.arm_r = 0.9
	p.dpm.mods.evaluate(p, p.dpm.cfg)
	t.check(p.dpm.mods.max_ledge <= p.dpm.cfg.ledge_both_arms + 0.001, "crippled arms still limit climbing")
	_reset()
	p.condition.bleeding = true
	p.condition._process(1.0)
	t.check(Profile.health < 100.0, "bleeding still hurts")
	_reset()
	p.thermal.simulate(5.0)
	t.check(Profile.energy < 100.0 and Profile.hydration < 100.0, "hunger and thirst still come")
	p.thermal.body.core_c = 24.0
	t.check(p.thermal.body.lethal_dps() > 0.0, "deep cold is still lethal")
	p.thermal.body.core_c = 43.5
	t.check(p.thermal.body.lethal_dps() > 0.0, "heatstroke is still lethal")
	p.thermal.body.core_c = p.thermal.body.baseline_c
	_reset()
	p._footstep(3.0)
	t.check(_last_noise() > 3.0, "walking still makes noise")
	t.check(_probe("visibility_mult") >= 12.0, "a runner still sees you across a field")
	_reset()
	p.loadout.hands = null
	var limit := p.carry_limit()
	t.check(limit <= Player.CARRY_LIMIT + 4.0, "the carry limit barely moves (%.0f kg)" % limit)
	t.check(p.carry_comfort() < limit, "and comfort stays under it")
	t.check(_probe("sprint_drain_mult") > 0.0, "sprinting still costs stamina")
	_reset()
	var gun := p.weapons
	t.eq(gun.ammo_def(), ItemDB.ammo(gun.stack.ammo_type), "ammunition damage is untouched")
	t.eq(p.melee.damage(), PlayerMelee.BASE_DAMAGE, "melee damage is untouched")
	t.check(_probe("melee_stamina_mult") > 0.0, "strikes still cost stamina")
	await _teardown()

## Speed and momentum belong to DPM. The most mobile survivor runs exactly as fast as anyone.
func test_dpm_stays_authoritative() -> void:
	await _setup()
	var top := []
	for best in [false, true]:
		_blank()
		if best:
			SkillProgression.add(c.skills, "mobility", SkillDB.max_xp())
			c.traits = ["athletic", "nimble", "enduring"]
			c._refresh()
		_reset()
		p.dpm.mods.evaluate(p, p.dpm.cfg)
		top.append([p.dpm.mods.speed, p.dpm.mods.handling, p.dpm.mods.jump, p.dpm.mods.mass])
	t.eq(top[1], top[0], "speed, acceleration, jump and mass are the same")
	await _teardown()

## A survivor with no traits and no experience must play exactly as the game did before.
func test_blank_survivor_matches_the_old_game() -> void:
	await _setup()
	_blank()
	_reset()
	t.eq(p.carry_comfort(), Player.CARRY_COMFORT, "carry comfort")
	t.eq(p.carry_limit(), Player.CARRY_LIMIT, "carry limit")
	t.eq(p.burden(), p.carried_weight(), "felt load")
	t.eq(p.hearing_mult(), 1.0, "hearing")
	t.eq(p.melee.cost(), PlayerMelee.STAMINA, "strike cost")
	t.check(is_equal_approx(p.weapons.draw_time(), 0.45 / float(p.weapons.wdef.handling)), "draw time")
	p.weapons.start_reload()
	t.check(is_equal_approx(p.weapons.reload_total(), float(p.weapons.wdef.reload)), "reload time")
	p.weapons.state = "idle"
	p._spend_stamina(1.0)
	t.check(is_equal_approx(p._stamina_delay, 1.1), "stamina delay")
	var lc := _box(true)
	t.eq(lc.get_interact_time(p), lc.search_time + LootContainer.FORCE_TIME, "search and force time")
	t.eq(lc.noise_radius(p), LootContainer.FORCE_NOISE_RADIUS, "force noise")
	t.eq(lc.get_prompt(p), "Force Box", "container prompt")
	lc.free()
	t.eq(_corpse().get_interact_time(p), 3.0, "harvest time")
	t.eq(p.camera.attributes, null, "the camera is untouched")
	await _teardown()

## What an old trade recognizes, and the alternatives it opens, without locking anyone out.
func test_knowledge_interactions() -> void:
	await _setup()
	var cases := [["security_guard", "safe_valuables"], ["paramedic", "medical_cabinet"], ["mechanic", "tool_cabinet"], ["electrician", "electronics_case"], ["medtac_employee", "research_case"]]
	for pair in cases:
		_blank()
		var lc := _box(false, false, pair[1])
		t.eq(lc.insight(p), "", "an ordinary survivor can't judge a %s" % pair[1])
		c.apply_identity(pair[0], [])
		t.check(lc.insight(p).contains("likely"), "a %s can" % pair[0])
		lc.free()
	_blank()
	c.apply_identity("scientist", [])
	_reset()
	t.check(_corpse().get_prompt(p).contains("%"), "a scientist can tell what a corpse will yield")
	_blank()
	c.traits = ["locksmith"]
	c._refresh()
	var locked := _box(true)
	t.check(locked.get_prompt(p).begins_with("Pick the lock"), "a locksmith picks locks")
	t.check(locked.noise_radius(p) < 6.0, "quietly")
	_blank()
	t.check(locked.get_prompt(p).begins_with("Force") and locked.get_interact_time(p) > 0.0, "and anyone else can still force them")
	locked.free()
	# The fuse route works for everyone. Jury-rigging is another way.
	var s := Switchgear.new()
	r.add_child(s)
	_blank()
	_reset()
	t.eq(s.get_interact_time(p), 0.0, "no fuse, no repair")
	p.loadout.add_auto(ItemStack.create("ind_fuse"))
	t.check(s.get_interact_time(p) > 0.0, "a level 0 survivor with a fuse can restore power")
	p.loadout.take_item("ind_fuse", 1)
	c.traits = ["electrician"]
	c._refresh()
	for id in Switchgear.JURY_RIG:
		p.loadout.add_auto(ItemStack.create(id))
	s.interact(p)
	t.check(s.powered_on, "an electrician can restore it with wire and a power cell")
	t.eq(p.loadout.count_item("ind_wire") + p.loadout.count_item("ind_cell"), 0, "which are used up")
	s.free()
	await _teardown()

func test_old_injury_never_heals() -> void:
	await _setup()
	_blank()
	c.apply_identity("office_worker", ["old_injury"], {"old_injury": "leg_r"})
	_reset()
	c.apply_start_state(Profile.infection, Profile.injuries)
	t.eq(Profile.injuries.leg_r, 0.25, "present from the start")
	LimbInjuries.clear(Profile.injuries, c.injury_floors())
	t.eq(Profile.injuries.leg_r, 0.25, "the clinic can't clear it")
	t.eq(LimbInjuries.treatable(Profile.injuries, c.injury_floors()), 0.0, "or charge for it")
	Profile.injuries.leg_r = 0.8
	LimbInjuries.treat(Profile.injuries, 1.0, c.injury_floors())
	t.eq(Profile.injuries.leg_r, 0.25, "a new injury there heals back to it")
	Profile.injuries.leg_l = 0.5
	LimbInjuries.treat(Profile.injuries, 1.0, c.injury_floors())
	t.eq(Profile.injuries.leg_l, 0.0, "other regions heal fully")
	var kit := ItemStack.create("med_kit")
	p.loadout.add_auto(kit)
	t.eq(p.condition.can_use(kit), "Health is full", "and it doesn't make a kit usable")
	p.loadout.remove_stack(kit)
	await _teardown()

func test_feed_and_checkpoint() -> void:
	await _setup()
	_blank()
	_reset()
	p.tracker._gains = {}
	p.tracker.feed = []
	c.add_xp("firearms", 12.0)
	p.tracker._feed_t = 0.0
	p.tracker._update_feed(0.1)
	t.check(p.tracker.feed.size() == 1 and p.tracker.feed[0].text == "+12 Firearms", "earned experience is shown")
	Profile.raid_in_progress = true
	Profile.begin_raid()
	c.add_xp("firearms", 300.0)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Profile.save_path))
	t.eq(int(saved.character.skills.firearms.level), 2, "a level gained in a raid is checkpointed at once")
	t.check(r.build_result("extracted", "x").learned.has("firearms"), "the raid result reports what was learned")
	await _teardown()
