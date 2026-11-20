class_name PlayerCondition
extends Node
## Health, bleeding, item use, infection symptoms and the sensory adaptation.
## Infection state lives in Profile.infection so it persists between raids.

signal damaged(amount: float, from_dir: Vector3, info: DamageInfo)
signal item_used(stack_id: String)
signal notice(text: String, kind: String)

const BLEED_RATE := 1.1
const SENSE_RANGE := 32.0
const OVERLOAD_RANGE := 25.0

var player: Player
var bleeding := false
var damage_taken := 0.0
var _heal_pool := 0.0
var _heal_rate := 0.0
var drowsy := 0.0

## Item use in progress
var using_stack: ItemStack = null
var use_t := 0.0
var use_time := 0.0

## Symptoms
var cough_warning := 0.0
var _cough_timer := 0.0
var _reaction := 0.0  # experimental serum acute reaction
var overload := 0.0
var _sense_cd := 0.0
var _sense_audio_cd := 0.0
var last_hit_time := -10.0
var last_hit_dir := Vector3.ZERO

func _ready() -> void:
	_reset_cough()

func health() -> float:
	return Profile.health

func max_health() -> float:
	return Profile.max_health()

func inf() -> Dictionary:
	return Profile.infection

func has_sensory() -> bool:
	return "sensory" in Profile.adaptations

func sensory_active() -> bool:
	return has_sensory() and not Infection.adaptation_dampened(inf()) and overload <= 0.0

func using_item() -> bool:
	return using_stack != null

func speed_mult() -> float:
	var m := 1.0
	if health() < 30.0:
		m *= 0.85
	if _reaction > 0.0:
		m *= 0.7
	return m

func max_stamina_mult() -> float:
	return Infection.max_stamina_mult(inf())

func stamina_regen_mult() -> float:
	return 0.65 if drowsy > 0.0 else 1.0

## Extra weapon sway from tremor, overload and acute reactions.
func sway_mult() -> float:
	var m := Infection.sway_mult(inf())
	if overload > 0.0:
		m *= 2.5
	if _reaction > 0.0:
		m *= 2.0
	return m

func _process(dt: float) -> void:
	if player == null or player.dead:
		return
	Infection.tick(inf(), dt)
	if Profile.health > max_health():
		Profile.health = max_health()
	if bleeding:
		_hurt_raw(BLEED_RATE * dt, "bleeding")
	if _heal_pool > 0.0:
		var h := minf(_heal_pool, _heal_rate * dt)
		_heal_pool -= h
		Profile.health = minf(max_health(), Profile.health + h)
	drowsy = maxf(0.0, drowsy - dt)
	_reaction = maxf(0.0, _reaction - dt)
	_update_item_use(dt)
	_update_cough(dt)
	_update_overload(dt)
	_update_sense(dt)

# ------------------------------------------------------------------ damage

func apply_damage(info: DamageInfo) -> void:
	if player.dead:
		return
	var amount := info.amount
	var armor: ItemStack = player.loadout.slots.get("armor") if player.loadout else null
	if armor != null and armor.durability > 0.0 and info.zone in ["torso", ""]:
		var a: Dictionary = armor.def().armor
		var red: float = a.reduction
		amount *= 1.0 - red
		armor.durability = maxf(0.0, armor.durability - info.amount * 0.5)
		info.blocked_by_armor = true
		if armor.durability <= 0.0:
			notice.emit("Your armor is shredded", "warn")
	if info.bleed_chance > 0.0 and randf() < info.bleed_chance * (0.5 if info.blocked_by_armor else 1.0):
		if not bleeding:
			notice.emit("You're bleeding. Apply a bandage [4]", "danger")
		bleeding = true
	if info.exposure > 0.0:
		Infection.expose(inf(), info.exposure)
	last_hit_time = Time.get_ticks_msec() / 1000.0
	last_hit_dir = info.direction
	Sfx.play("hurt", -4.0, 0.1)
	if using_stack != null and amount > 12.0:
		_cancel_item("Interrupted")
	var cause := "unknown"
	if info.source != null and info.source.get("kind") != null:
		cause = String(info.source.get("kind"))
	_hurt_raw(amount, cause)
	damaged.emit(amount, -info.direction, info)

func take_fall_damage(n: float) -> void:
	notice.emit("Hard landing", "warn")
	_hurt_raw(n, "fall")

func _hurt_raw(n: float, cause: String) -> void:
	Profile.health = maxf(0.0, Profile.health - n)
	damage_taken += n
	if Profile.health <= 0.0:
		kill(cause)

func kill(cause: String) -> void:
	if player.dead:
		return
	Profile.health = 0.0
	player.set_meta("death_cause", cause)
	player.on_death()

# ------------------------------------------------------------------ items

func can_use(stack: ItemStack) -> String:
	var d := stack.def()
	if using_stack != null:
		return "Already using an item"
	if d.has("medical"):
		var m: Dictionary = d.medical
		if not bleeding and float(m.get("heal", 0)) <= 0.0:
			return "You're not bleeding"
		if not bleeding and Profile.health >= max_health() - 0.5:
			return "Health is full"
		return ""
	if d.has("treatment"):
		return ""
	return "Can't use this"

## Starts using a carried medical/treatment item. Returns "" on success.
func start_use(stack: ItemStack) -> String:
	var why := can_use(stack)
	if why != "":
		notice.emit(why, "info")
		return why
	var d := stack.def()
	var block: Dictionary = d.get("medical", d.get("treatment", {}))
	using_stack = stack
	use_time = float(block.get("use_time", 2.0))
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
	using_stack = null
	var d := s.def()
	if d.has("medical"):
		var m: Dictionary = d.medical
		if bool(m.get("stop_bleed", false)):
			bleeding = false
		var heal := float(m.get("heal", 0)) * Infection.heal_mult(inf())
		if heal > 0.0:
			_heal_pool += heal
			_heal_rate = heal / float(m.get("heal_time", 5.0))
		s.uses -= 1
		if s.uses <= 0:
			_consume(s)
		notice.emit("%s applied" % ItemDB.display_name(s.id), "good")
	elif d.has("treatment"):
		var t: Dictionary = d.treatment
		Infection.apply_treatment(inf(), t)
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
		notice.emit("%s administered. Suppression %d%%" % [ItemDB.display_name(s.id), int(inf().suppression)], "good")
	item_used.emit(s.id)
	player.weapons.raise_after_item()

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
	if _cough_timer <= 3.0 and _cough_timer > 0.0:
		if cough_warning <= 0.0:
			notice.emit("Your throat is tightening...", "warn")
		cough_warning = _cough_timer
	if _cough_timer <= 0.0:
		cough_warning = 0.0
		Sfx.play("cough", -2.0, 0.1)
		Stimuli.emit(player.global_position, 16.0, "cough", player)
		player.add_recoil(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5))
		_reset_cough()

## Called by Stimuli via the player for loud world sounds.
func on_loud_sound(pos: Vector3, radius: float, kind: String) -> void:
	if not has_sensory() or Infection.adaptation_dampened(inf()):
		return
	if kind not in ["gunshot", "scream", "roar", "door_bash", "machinery", "slam"]:
		return
	if player.global_position.distance_to(pos) <= OVERLOAD_RANGE:
		trigger_overload(3.5)

func on_own_shot(noise: float) -> void:
	if has_sensory() and not Infection.adaptation_dampened(inf()) and noise >= 80.0:
		trigger_overload(2.2)

func trigger_overload(t: float) -> void:
	if overload <= 0.0:
		Sfx.play("tinnitus", -10.0, 0.0)
		Sfx.set_muffled(true)
		notice.emit("Sensory overload", "danger")
	overload = maxf(overload, t)

func _update_overload(dt: float) -> void:
	if overload > 0.0:
		overload -= dt
		if overload <= 0.0:
			overload = 0.0
			Sfx.set_muffled(false)

func _update_sense(dt: float) -> void:
	_sense_cd -= dt
	_sense_audio_cd -= dt
	if _sense_cd > 0.0:
		return
	_sense_cd = 0.2
	var active := sensory_active()
	var closest := 999.0
	for e in get_tree().get_nodes_in_group("infected"):
		if not is_instance_valid(e) or not e.has_method("set_echo"):
			continue
		if not active:
			e.set_echo(0.0)
			continue
		var d: float = e.global_position.distance_to(player.global_position)
		if d < SENSE_RANGE and e.is_perceptible_by_sense():
			e.set_echo(clampf(1.25 - d / SENSE_RANGE, 0.3, 1.0))
			closest = minf(closest, d)
		else:
			e.set_echo(0.0)
	if active and closest < 18.0 and _sense_audio_cd <= 0.0:
		Sfx.play("sense_pulse", -14.0 + (18.0 - closest) * 0.4, 0.0)
		_sense_audio_cd = 2.4
