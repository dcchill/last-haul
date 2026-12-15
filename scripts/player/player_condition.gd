class_name PlayerCondition
extends Node
## Health, bleeding, item use and infection symptoms. Infection state lives in
## Profile.infection so it persists between raids. HELIX adaptation effects arrive
## as modifiers from player.helix; nothing here knows individual abilities.

signal damaged(amount: float, from_dir: Vector3, info: DamageInfo)
signal item_used(stack_id: String)
signal notice(text: String, kind: String)

const BLEED_RATE := 1.1
const SPASM_WARNING := 1.6
## Loud world sounds that can overwhelm HELIX-heightened hearing.
const OVERLOAD_KINDS := ["gunshot", "scream", "roar", "door_bash", "machinery", "slam"]

## Breath: seconds a rested survivor floating still can hold it.
const BREATH_S := 30.0
## Oxygen percent recovered per second with the head above water.
const OXYGEN_RECOVER := 40.0
const OXYGEN_LOW := 35.0
const DROWN_DPS := 9.0

var player: Player
var bleeding := false
## Dev console cheat: nothing hurts, bleeds, infects or kills.
var god_mode := false
var damage_taken := 0.0
## 0..100. Drains with the head under water; at 0 the survivor is drowning.
var oxygen := 100.0
## True while the player holds breath on land to steady their aim.
var holding_breath := false
## Ran out of air holding breath; must release the key before holding again.
var breath_spent := false
var underwater := false
var _bubble_t := 0.0
var _underwater_loop: AudioStreamPlayer = null
var _heal_pool := 0.0
var _heal_rate := 0.0
var drowsy := 0.0
## Standing in contaminated air.
var contaminated := false

## Item use in progress
var using_stack: ItemStack = null
var _service_target: ItemStack = null
var use_t := 0.0
var use_time := 0.0

## Symptoms
var cough_warning := 0.0
var _cough_timer := 0.0
var _reaction := 0.0  # experimental serum acute reaction
var overload := 0.0
var spasm_warning := 0.0
var _spasm_timer := 0.0
var _heart_t := 0.0
var _breath_t := 0.0
var _muffled := false
var _last_stage := 0
var last_hit_time := -10.0
var last_hit_dir := Vector3.ZERO

func _ready() -> void:
	_reset_cough()
	_reset_spasm()
	_last_stage = Infection.stage_index(inf())

func health() -> float:
	return Profile.health

func max_health() -> float:
	return Profile.max_health()

func inf() -> Dictionary:
	return Profile.infection

func hx(key: String) -> float:
	return player.helix.mod(key) if player != null and player.helix != null else HelixEffects.default_value(key)

## A survivor modifier (traits, skills, perks).
func ch(key: String) -> float:
	return player.character.mod(key) if player != null else SkillEffects.default_value(key)

## Injuries as they are felt. Crippled-limb rules (sprinting, climbing) use the real ones.
func felt_injuries() -> Dictionary:
	return LimbInjuries.felt(Profile.injuries, ch("injury_feel_mult"))

func using_item() -> bool:
	return using_stack != null

func speed_mult() -> float:
	var m := 1.0
	if health() < 30.0:
		m *= 1.0 - 0.15 * ch("low_health_slow_mult")
	if _reaction > 0.0:
		m *= 0.7
	return m * _thermal_mod("speed_mult") * LimbInjuries.speed_mult(felt_injuries())

## A thermal multiplier, or neutral before the thermal node exists.
func _thermal_mod(method: String) -> float:
	return float(player.thermal.call(method)) if player != null and player.thermal != null else 1.0

func max_stamina_mult() -> float:
	return Infection.max_stamina_mult(inf()) * hx("max_stamina_mult") * _thermal_mod("max_stamina_mult") * ch("max_stamina_mult")

func stamina_regen_mult() -> float:
	return (0.65 if drowsy > 0.0 else 1.0) * Infection.mod(inf(), "stamina_regen_mult") * hx("stamina_regen_mult") * _thermal_mod("stamina_regen_mult") * ch("stamina_regen_mult")

## Extra weapon sway from tremor, overload, acute reactions, spasms and adaptations.
func sway_mult() -> float:
	var m := Infection.sway_mult(inf()) * hx("sway_mult") * _thermal_mod("sway_mult") * LimbInjuries.sway_mult(felt_injuries()) * ch("sway_mult")
	if spasm_warning > 0.0:
		m *= 1.4
	if overload > 0.0:
		m *= 2.5
	if _reaction > 0.0:
		m *= 2.0
	return m

func _process(dt: float) -> void:
	if player == null or player.dead or player.safe_mode:
		return
	Infection.tick(inf(), dt)
	if Profile.health > max_health():
		Profile.health = max_health()
	if bleeding:
		var held := 1.0 - ch("stabilize") if using_stack != null and using_stack.def().has("medical") else 1.0
		_hurt_raw(BLEED_RATE * hx("bleed_rate_mult") * held * dt, "bleeding")
	var regen := hx("regen_per_sec")
	if regen > 0.0:
		LimbInjuries.treat(Profile.injuries, regen * DPMConfig.shared().injury_regen * dt, player.character.injury_floors())
	if _heal_pool > 0.0:
		var h := minf(_heal_pool, _heal_rate * dt)
		_heal_pool -= h
		Profile.health = minf(max_health(), Profile.health + h)
	drowsy = maxf(0.0, drowsy - dt)
	_reaction = maxf(0.0, _reaction - dt)
	_update_breath(dt)
	_update_contamination(dt)
	_update_item_use(dt)
	_update_cough(dt)
	_update_overload(dt)
	_update_muffle()
	_update_critical(dt)
	_update_stage_notice()

# ------------------------------------------------------------------ damage

static func absorb_vest(armor: ItemStack, info: DamageInfo, amount: float, wear := 1.0) -> float:
	if armor == null or armor.durability <= 0.0 or info.zone not in ["torso", ""]:
		return amount
	armor.durability = maxf(0.0, armor.durability - info.amount * 0.5 * wear)
	info.blocked_by_armor = true
	return amount * (1.0 - float(armor.def().armor.reduction))

func apply_damage(info: DamageInfo) -> void:
	if player.dead or god_mode:
		return
	var amount := info.amount
	var armor: ItemStack = player.loadout.slots.get("armor") if player.loadout else null
	if armor != null and armor.durability > 0.0 and info.zone in ["torso", ""]:
		amount = absorb_vest(armor, info, amount, ch("armor_wear_mult"))
		if armor.durability <= 0.0:
			notice.emit("Your armor is shredded", "warn")
	var helmet: ItemStack = player.loadout.slots.get("helmet") if player.loadout else null
	if helmet != null:
		var was_worn := helmet.durability > 0.0
		amount = Helmet.absorb(helmet, info, amount, ch("armor_wear_mult"))
		if was_worn and helmet.durability <= 0.0:
			notice.emit("Your helmet is shredded", "warn")
	amount *= hx("damage_taken_mult")
	if info.bleed_chance > 0.0 and randf() < info.bleed_chance * (0.5 if info.blocked_by_armor else 1.0):
		if not bleeding:
			notice.emit("You're bleeding. Apply a bandage [4]", "danger")
		bleeding = true
	if info.exposure > 0.0:
		Infection.expose(inf(), info.exposure)
	last_hit_time = Time.get_ticks_msec() / 1000.0
	last_hit_dir = info.direction
	Sfx.play("hurt", -4.0, 0.1)
	_flinch(amount)
	if using_stack != null and amount > 12.0 + ch("interrupt_resist"):
		_cancel_item("Interrupted")
	var cause := "unknown"
	if info.source != null and info.source.get("kind") != null:
		cause = String(info.source.get("kind"))
	_injure(_hit_region(info), amount)
	_hurt_raw(amount, cause)
	damaged.emit(amount, -info.direction, info)

func take_fall_damage(n: float, regions: Array = ["leg_l", "leg_r"]) -> void:
	if god_mode:
		return
	notice.emit("Hard landing", "warn")
	var amount := n * hx("damage_taken_mult") * ch("fall_damage_mult")
	for r in regions:
		_injure(String(r), amount)
	_hurt_raw(amount, "fall")

func _hit_region(info: DamageInfo) -> String:
	if info.limb != "":
		return info.limb
	var s := player.dpm.state
	var frac := (info.point.y - player.global_position.y) / maxf(s.height, 0.1)
	return LimbInjuries.hit_region(Vector3.RIGHT.rotated(Vector3.UP, s.body_yaw), info.direction, frac)

## Records a region injury and warns once each time it gets a band worse.
func _injure(region: String, amount: float) -> void:
	var crossed := LimbInjuries.add(Profile.injuries, region, amount)
	if crossed == LimbInjuries.band(LimbInjuries.CRIPPLED):
		notice.emit("%s crippled. Use a trauma kit [5]" % LimbInjuries.LABEL[region], "danger")
	elif crossed > 0:
		notice.emit("%s injured" % LimbInjuries.LABEL[region], "warn")

## Aim punch from a hit. Structural reinforcement damps it.
func _flinch(amount: float) -> void:
	var k := clampf(amount / 10.0, 0.4, 3.5) * hx("flinch_mult") * ch("flinch_mult")
	if k > 0.05:
		player.add_recoil(randf_range(0.6, 1.0) * k, randf_range(-1.0, 1.0) * k)

func stop_bleeding(text: String) -> void:
	if bleeding:
		bleeding = false
		notice.emit(text, "good")

func _hurt_raw(n: float, cause: String) -> void:
	if god_mode:
		return
	Profile.health = maxf(0.0, Profile.health - n)
	damage_taken += n
	if player.weapons != null:
		player.weapons.on_holder_hurt(n, cause)
	if Profile.health <= 0.0:
		kill(cause)

func kill(cause: String) -> void:
	if player.dead or god_mode:
		return
	Profile.health = 0.0
	player.set_meta("death_cause", cause)
	player.on_death()

# ------------------------------------------------------------------ items

func can_use(stack: ItemStack) -> String:
	var d := stack.def()
	if player != null and player.swimming():
		return "Not while swimming"
	if using_stack != null:
		return "Already using an item"
	var frozen := ItemThermal.blocked(stack)
	if frozen != "":
		return frozen
	if d.has("medical"):
		var m: Dictionary = d.medical
		var treats_limbs := float(m.get("limb_treat", 0.0)) > 0.0 and LimbInjuries.treatable(Profile.injuries, player.character.injury_floors()) > 0.01
		if not bleeding and float(m.get("heal", 0)) <= 0.0 and not treats_limbs:
			return "You're not bleeding"
		if not bleeding and Profile.health >= max_health() - 0.5 and not treats_limbs:
			return "Health is full"
		return ""
	if d.has("treatment"):
		return ""
	if d.has("consumable"):
		return Consumables.blocked(d)
	if d.has("maintenance"):
		return "" if player.weapons.stack != null else "Draw a weapon to service it"
	return "Can't use this"

## Whatever was in the survivor's hands is put away to swim.
func interrupt_for_swim() -> void:
	if using_stack != null:
		_cancel_item("Interrupted")

## Starts using a carried medical/treatment item. Returns "" on success.
func start_use(stack: ItemStack) -> String:
	var why := can_use(stack)
	if why != "":
		notice.emit(why, "info")
		return why
	var d := stack.def()
	var block: Dictionary = d.get("medical", d.get("treatment", d.get("consumable", d.get("maintenance", {}))))
	_service_target = player.weapons.stack if d.has("maintenance") else null
	using_stack = stack
	use_time = float(block.get("use_time", 2.0))
	if d.has("medical") or d.has("treatment"):
		use_time *= ch("treat_time_mult")
	elif d.has("maintenance"):
		use_time *= ch("service_time_mult")
	use_t = 0.0
	player.weapons.lower_for_item()
	Sfx.play("bandage" if d.has("medical") else "zip", -6.0)
	return ""

func _cancel_item(why: String) -> void:
	using_stack = null
	notice.emit(why, "info")
	player.weapons.raise_after_item()

func use_fraction() -> float:
	return clampf(use_t / use_time, 0.0, 1.0) if using_stack else 0.0

func _update_item_use(dt: float) -> void:
	if using_stack == null:
		return
	use_t += dt
	if use_t < use_time:
		return
	var s := using_stack
	# Dropped, sold or moved out of reach mid-use: no effect and nothing consumed.
	if not player.loadout.holds(s):
		_cancel_item("Item no longer in reach")
		return
	using_stack = null
	var d := s.def()
	if d.has("maintenance"):
		if _service_target != null and player.loadout.holds(_service_target):
			var msg := service(_service_target, s, player.character)
			if player.character.thrift("service", ch("service_save")):
				msg += ". Enough left to use again"
			else:
				_consume(s)
			notice.emit(msg, "good")
		else:
			notice.emit("The weapon is no longer in reach", "info")
		_service_target = null
	elif d.has("consumable"):
		Consumables.consume(d, player.character, player.thermal.body if player.thermal else null, s.potency)
		_consume(s)
		notice.emit("%s consumed" % ItemDB.display_name(s.id), "good")
	elif d.has("medical"):
		var m: Dictionary = d.medical
		var floors := player.character.injury_floors()
		var hurt_before := LimbInjuries.treatable(Profile.injuries, floors)
		if bool(m.get("stop_bleed", false)):
			if bleeding:
				player.character.award("stop_bleed")
			bleeding = false
		LimbInjuries.treat(Profile.injuries, float(m.get("limb_treat", 0.0)) * s.potency * ch("limb_treat_mult"), floors)
		var heal := float(m.get("heal", 0)) * Infection.heal_mult(inf()) * s.potency
		# Only what was really wrong counts: topping up full health teaches nothing.
		var mended := minf(heal, maxf(0.0, max_health() - Profile.health - _heal_pool)) / 50.0 + (hurt_before - LimbInjuries.treatable(Profile.injuries, floors))
		if mended > 0.02:
			player.character.award("treat", {"scale": mended})
		if heal > 0.0:
			_heal_pool += heal
			_heal_rate = heal / float(m.get("heal_time", 5.0)) * ch("heal_rate_mult")
		if not player.character.thrift("med", ch("med_save")):
			s.uses -= 1
			if s.uses <= 0:
				_consume(s)
		notice.emit("%s applied" % ItemDB.display_name(s.id), "good")
	elif d.has("treatment"):
		var t: Dictionary = ItemThermal.scaled_treatment(d.treatment, s.potency)
		if s.potency < 0.95:
			notice.emit("Degraded by poor storage: %d%% strength" % int(s.potency * 100.0), "warn")
		var resist := Infection.mod(inf(), "treatment_eff")
		var sick_before := Infection.level(inf())
		Infection.apply_treatment(inf(), t)
		if Infection.level(inf()) < sick_before - 0.5:
			player.character.award("treat", {"scale": (sick_before - Infection.level(inf())) / 20.0})
		if resist < 1.0:
			notice.emit("HELIX resists treatment: it only works at %d%% while critical" % int(resist * 100.0), "warn")
		if float(t.get("heal", 0)) > 0.0:
			_heal_pool += float(t.heal)
			_heal_rate = float(t.heal) / 6.0
		if float(t.get("drowsy", 0)) > 0.0:
			drowsy = float(t.drowsy)
		if randf() < float(t.get("reaction_chance", 0.0)):
			_reaction = 6.0
			notice.emit("Acute reaction: your vision swims and your hands shake", "danger")
		Sfx.play("inject", -6.0)
		_consume(s)
		notice.emit("%s administered. HELIX %d%%, suppression %d%%" % [ItemDB.display_name(s.id), int(Infection.level(inf())), int(inf().suppression)], "good")
	item_used.emit(s.id)
	player.weapons.raise_after_item()

## Services a weapon and credits what actually improved. Shared with the settlement.
static func service(target: ItemStack, item: ItemStack, c: CharacterProgression) -> String:
	var before := Reliability.neglect(target)
	var msg := Reliability.apply_maintenance(String(item.def().maintenance.kind), target, item, c.mod("clean_strip_mult"))
	var better := before - Reliability.neglect(target)
	if better > 0.05:
		c.award("service", {"scale": better})
	return msg

func _consume(s: ItemStack) -> void:
	if s.max_stack() > 1 and s.count > 1 and not s.def().has("medical"):
		s.count -= 1
		player.loadout.changed.emit()
	elif s.def().has("medical") and s.count > 1:
		s.count -= 1
		s.uses = int(s.def().medical.get("uses", 1))
		player.loadout.changed.emit()
	else:
		player.loadout.remove_stack(s)

## Quick-use: first carried item matching a predicate.
func quick_use(pred: Callable, missing_text: String) -> void:
	var s := player.loadout.find_stack(pred)
	if s == null:
		notice.emit(missing_text, "info")
		return
	start_use(s)

# ------------------------------------------------------------------ breath

func _head_underwater() -> bool:
	if player.dpm == null or player.noclip or not player.is_inside_tree():
		return false
	var eye := player.global_position + Vector3.UP * player.dpm.state.eye
	return WaterBody.submersion(player.get_tree(), eye) > 0.0

## How fast breath is used, in percent per second. Effort and exhaustion cost more.
func oxygen_drain() -> float:
	var m := 1.0
	if player.dpm.state.swim_fast:
		m += 0.8
	elif player.move_input.length() > 0.3:
		m += 0.25
	if player.exhausted:
		m *= 1.5
	return 100.0 / BREATH_S * m

func _update_breath(dt: float) -> void:
	var was := underwater
	underwater = _head_underwater()
	if underwater != was:
		_set_underwater_audio(underwater)
		if not underwater and oxygen < 60.0:
			Sfx.play("breath_heavy", -6.0, 0.05)
	if not underwater:
		# Holding breath on land costs the same oxygen as swimming, but never drowns.
		if holding_breath and oxygen <= 0.0:
			breath_spent = true
		# Breath is held with Shift, and only while aiming (Shift sprints otherwise).
		var steadying := Input.is_action_pressed("hold_breath") and player.weapons != null and player.weapons.is_aiming()
		if not steadying:
			breath_spent = false
		holding_breath = steadying and not breath_spent and oxygen > 0.0 and not player.noclip
		if holding_breath:
			oxygen = maxf(0.0, oxygen - oxygen_drain() * dt)
			if oxygen <= 0.0:
				holding_breath = false
				breath_spent = true
				Sfx.play("breath_heavy", -6.0, 0.05)
		else:
			oxygen = minf(100.0, oxygen + OXYGEN_RECOVER * dt)
		return
	holding_breath = false
	var before := oxygen
	oxygen = maxf(0.0, oxygen - oxygen_drain() * dt)
	if before >= OXYGEN_LOW and oxygen < OXYGEN_LOW:
		notice.emit("You're running out of air", "warn")
	if oxygen > 0.0:
		return
	if before > 0.0:
		_bubble_t = 0.0
		notice.emit("You're drowning", "danger")
	_bubble_t -= dt
	if _bubble_t <= 0.0:
		_bubble_t = 1.3
		Sfx.play("drown_bubbles", -4.0, 0.1)
	_hurt_raw(DROWN_DPS * dt, "drowning")

func _set_underwater_audio(on: bool) -> void:
	if on and _underwater_loop == null:
		_underwater_loop = Sfx.make_loop("underwater_loop", -10.0)
		add_child(_underwater_loop)
	elif on:
		_underwater_loop.play()
	elif _underwater_loop != null:
		_underwater_loop.stop()

# ------------------------------------------------------------------ contamination

## Share of contaminated air that worn gear keeps out (items.json "contamination_protection").
func contamination_protection() -> float:
	var best := 0.0
	if player.loadout:
		for s in player.loadout.slots.values():
			if s != null:
				best = maxf(best, float(s.def().get("contamination_protection", 0.0)))
	return clampf(best, 0.0, 1.0)

func _update_contamination(dt: float) -> void:
	var rate := 0.0
	if not god_mode and player.is_inside_tree():
		rate = Contamination.rate_at(player.get_tree(), player.global_position + Vector3.UP)
	var was := contaminated
	contaminated = rate > 0.0
	if contaminated != was:
		if not contaminated:
			notice.emit("Clean air", "info")
		elif contamination_protection() > 0.0:
			notice.emit("Spores in the air. Your suit keeps most of them out", "warn")
		else:
			notice.emit("Spores in the air. Don't linger", "danger")
	if contaminated:
		Infection.expose(inf(), rate * (1.0 - contamination_protection()) * dt)

# ------------------------------------------------------------------ symptoms

func _reset_cough() -> void:
	var iv := Infection.cough_interval(inf())
	_cough_timer = iv * randf_range(0.7, 1.3) if iv > 0.0 else 30.0

func _update_cough(dt: float) -> void:
	var iv := Infection.cough_interval(inf())
	if iv <= 0.0:
		cough_warning = 0.0
		return
	_cough_timer -= dt
	if _cough_timer <= 3.0 + ch("cough_warning_add") and _cough_timer > 0.0:
		if cough_warning <= 0.0:
			notice.emit("Your throat is tightening...", "warn")
		cough_warning = _cough_timer
	if _cough_timer <= 0.0:
		cough_warning = 0.0
		Sfx.play("cough", -2.0, 0.1)
		Stimuli.emit(player.global_position, 16.0, "cough", player)
		player.add_recoil(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5))
		_reset_cough()

## Called by Stimuli via the player for loud world sounds. Only heightened hearing
## (an active Hyperawareness tier) makes them overwhelming.
func on_loud_sound(pos: Vector3, radius: float, kind: String) -> void:
	var r := hx("overload_range")
	if r <= 0.0 or kind not in OVERLOAD_KINDS:
		return
	if player.global_position.distance_to(pos) <= r:
		trigger_overload(hx("overload_time"))

func on_own_shot(noise: float) -> void:
	if hx("overload_range") > 0.0 and noise >= 80.0:
		trigger_overload(hx("overload_time") * 0.6)

func trigger_overload(t: float) -> void:
	if t <= 0.0:
		return
	if overload <= 0.0:
		Sfx.play("tinnitus", -10.0, 0.0)
		notice.emit("Sensory overload", "danger")
	overload = maxf(overload, t)

func _update_overload(dt: float) -> void:
	if overload > 0.0:
		overload = maxf(0.0, overload - dt)

## Overload and some after-effects dull hearing. One owner for the bus filter.
func _update_muffle() -> void:
	var want := overload > 0.0 or underwater or hx("muffled") > 0.0
	if want != _muffled:
		_muffled = want
		Sfx.set_muffled(want)

func _exit_tree() -> void:
	if _muffled:
		Sfx.set_muffled(false)

# ------------------------------------------------------------------ critical infection

func _reset_spasm() -> void:
	var iv := Infection.spasm_interval(inf())
	_spasm_timer = iv * randf_range(0.7, 1.3) if iv > 0.0 else 30.0

## Critical HELIX: racing heart, laboured breathing and telegraphed muscle spasms.
## A spasm jerks your aim. It never moves you, fires your weapon or takes the controls.
func _update_critical(dt: float) -> void:
	if not Infection.is_critical(inf()):
		spasm_warning = 0.0
		return
	_heart_t -= dt
	if _heart_t <= 0.0:
		_heart_t = 0.85
		Sfx.play("heartbeat", -17.0, 0.02)
	_breath_t -= dt
	if _breath_t <= 0.0:
		_breath_t = randf_range(7.0, 11.0)
		Sfx.play("breath_heavy", -16.0, 0.05)
	var iv := Infection.spasm_interval(inf())
	if iv <= 0.0:
		return
	_spasm_timer -= dt
	if _spasm_timer <= SPASM_WARNING and _spasm_timer > 0.0:
		if spasm_warning <= 0.0:
			notice.emit("Your arm muscles are knotting...", "warn")
		spasm_warning = _spasm_timer
	if _spasm_timer <= 0.0:
		spasm_warning = 0.0
		player.add_recoil(randf_range(1.5, 3.0) * (1.0 if randf() < 0.5 else -1.0), randf_range(-3.0, 3.0))
		Sfx.play("hurt", -14.0, 0.15)
		notice.emit("Involuntary spasm", "danger")
		_reset_spasm()

func _update_stage_notice() -> void:
	var idx := Infection.stage_index(inf())
	if idx == _last_stage:
		return
	var st := Infection.stage(inf())
	if idx > _last_stage:
		var t := Infection.tier(inf())
		var extra := (". Tier %s adaptations available" % HelixController._roman(t)) if t > 0 and not Infection.is_critical(inf()) else ""
		notice.emit("HELIX %d%%: %s%s" % [int(Infection.level(inf())), st.name, extra], "danger" if Infection.is_critical(inf()) else "warn")
	else:
		notice.emit("HELIX receding: %s" % st.name, "good")
	_last_stage = idx
