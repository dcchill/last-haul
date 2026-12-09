class_name HelixController
extends Node
## In-raid HELIX adaptation runtime for one player: activation, duration, cooldown,
## infection cost, after-effects, and the effects that need per-frame work
## (regeneration, the sensory scan). It holds no definitions; those come from HelixDB.
##
## Player systems never ask "is Overdrive on?". They ask mod("speed_mult") and get
## the combined value of everything currently running. Presentation reads status()
## and the signals; nothing here touches UI nodes.

signal activated(slot: int, family: String, tier: int, cost: float)
signal denied(slot: int, reason: String)
signal ended(family: String, tier: int, early: bool)
signal drawback_started(family: String, label: String, seconds: float)
signal drawback_ended(family: String, label: String)
signal infection_raised(amount: float, level: float)
signal notice(text: String, kind: String)

const SENSE_INTERVAL := 0.2

var player: Player
## Runtime per equipped slot.
var slots: Array = []
## Running after-effects: {family, label, t, duration, effects}.
var afters: Array = []
var activations := 0
## Heard movement for the HUD: {dir (flat world Vector3), strength 0..1, heavy, vocal}.
var disturbances: Array = []
var last_raise := 0.0
var last_raise_time := -100.0

var _effects: Array = []
var _sense_cd := 0.0
var _audio_cd := 0.0
var _echoed: Array = []
var _jitter: Dictionary = {}
var _passive_key := -1

func _ready() -> void:
	name = "Helix"

## Takes the pre-raid loadout ([{family, cap}]). Called once when the raid starts.
func setup(loadout: Array) -> void:
	slots.clear()
	for e in loadout:
		slots.append({"family": String(e.get("family", "")), "cap": int(e.get("cap", HelixDB.max_tier())),
			"tier": 0, "active_t": 0.0, "duration": 0.0, "cooldown_t": 0.0, "cooldown": 0.0, "def": {}})
	_rebuild()

func inf() -> Dictionary:
	return Profile.infection

# ------------------------------------------------------------------ queries

## Combined value of one effect key across active adaptations and after-effects.
func mod(key: String) -> float:
	return HelixEffects.combine(_effects, key)

func is_active(fid: String) -> bool:
	for s in slots:
		if s.family == fid and s.active_t > 0.0:
			return true
	return false

func any_active() -> bool:
	for s in slots:
		if s.active_t > 0.0:
			return true
	return false

func slot_count() -> int:
	return slots.size()

## Tier this slot would activate at right now (0 = unavailable at this level).
func available_tier(slot: int) -> int:
	var s: Dictionary = slots[slot]
	if s.family == "":
		return 0
	return mini(mini(Infection.tier(inf()), int(s.cap)), HelixDB.tier_count(s.family))

## Infection this slot would add if activated now.
func cost_for(slot: int) -> float:
	if HelixDB.is_passive(slots[slot].family):
		return 0.0
	var t := available_tier(slot)
	if t <= 0:
		t = 1
	var d := HelixDB.tier_def(slots[slot].family, t)
	var c := float(d.get("cost", 0.0))
	if any_active() and slots[slot].active_t <= 0.0:
		c += HelixDB.num("concurrent_surcharge", 0.0)
	return c * Infection.mod(inf(), "vulnerability")

## "" when the slot can activate now, else a plain-language reason.
func blocker(slot: int) -> String:
	if slot < 0 or slot >= slots.size():
		return "No adaptation slot %d." % (slot + 1)
	var s: Dictionary = slots[slot]
	if s.family == "":
		return "No adaptation equipped in slot %d." % (slot + 1)
	var nm := HelixDB.family_name(s.family)
	if player != null and player.dead:
		return "You're down."
	if s.cooldown_t > 0.0 and s.active_t <= 0.0:
		return "%s is still recovering (%d s)." % [nm, ceili(s.cooldown_t)]
	if Infection.adaptation_dampened(inf()):
		return "%s suppressed: suppression is %d%%. HELIX stays dormant until it falls below %d%%." % [nm, int(inf().suppression), int(Infection.suppression_block())]
	if available_tier(slot) <= 0:
		return "%s dormant: HELIX is at %d%%, and Tier I needs %d%%." % [nm, int(Infection.level(inf())), int(HelixDB.tier_min(1))]
	return ""

## Everything the UI needs for one slot, as plain data.
func status(slot: int) -> Dictionary:
	var s: Dictionary = slots[slot]
	var st := {"slot": slot, "key": key_label(slot), "empty": s.family == ""}
	if s.family == "":
		return st
	var t := available_tier(slot)
	var shown := HelixDB.tier_def(s.family, maxi(t, 1))
	var next_at := -1.0
	if t < mini(int(s.cap), HelixDB.tier_count(s.family)):
		next_at = HelixDB.tier_min(t + 1)
	st.merge({
		"family": s.family, "name": HelixDB.family_name(s.family), "color": HelixDB.family_color(s.family),
		"passive": HelixDB.is_passive(s.family),
		"tier": t, "cap": int(s.cap), "tier_name": String(shown.get("name", "")),
		"active": s.active_t > 0.0, "active_tier": int(s.tier), "active_name": String(s.def.get("name", "")),
		"active_left": s.active_t, "active_frac": s.active_t / maxf(s.duration, 0.01),
		"cooldown_left": s.cooldown_t, "cooldown_frac": s.cooldown_t / maxf(s.cooldown, 0.01),
		"cost": cost_for(slot), "reason": blocker(slot), "next_tier_at": next_at,
		"drawback": HelixEffects.summary(shown.get("after", {}).get("effects", {})),
		"after_label": String(shown.get("after", {}).get("label", "")),
	})
	return st

static func key_label(slot: int) -> String:
	var action := "helix_%d" % (slot + 1)
	if InputMap.has_action(action):
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				return OS.get_keycode_string(ev.physical_keycode)
	return str(slot + 1)

# ------------------------------------------------------------------ activation

## Activates the slot's adaptation at the highest tier the infection level and the
## slot's tier cap allow. Pressing again while active ends it early. Returns "" on success.
func request(slot: int) -> String:
	if player != null and player.safe_mode:
		return "Abilities are disabled in the bunker"
	if slot >= 0 and slot < slots.size() and slots[slot].active_t > 0.0:
		var s0: Dictionary = slots[slot]
		if s0.duration - s0.active_t >= HelixDB.num("min_active_before_cancel", 0.5):
			_end(slot, true)
		return ""
	if slot >= 0 and slot < slots.size() and HelixDB.is_passive(slots[slot].family):
		var pname := HelixDB.family_name(slots[slot].family)
		var pwhy := blocker(slot)
		notice.emit(pwhy if pwhy != "" else "%s is passive and already working" % pname, "info")
		return "%s is passive." % pname
	var why := blocker(slot)
	if why != "":
		denied.emit(slot, why)
		notice.emit(why, "info")
		Sfx.ui("ui_error", -14.0)
		return why
	var s: Dictionary = slots[slot]
	var t := available_tier(slot)
	var d := HelixDB.tier_def(s.family, t)
	var cost := float(d.cost)
	if any_active():
		cost += HelixDB.num("concurrent_surcharge", 0.0)
	var was_critical := Infection.is_critical(inf())
	var added := Infection.raise(inf(), cost, float(d.activity))
	s.tier = t
	s.def = d
	s.duration = float(d.duration)
	s.active_t = s.duration
	s.cooldown = float(d.cooldown)
	s.cooldown_t = s.cooldown
	activations += 1
	last_raise = added
	last_raise_time = _now()
	_rebuild()
	if float(d.effects.get("stop_bleed", 0)) > 0.0 and player != null:
		player.condition.stop_bleeding("HELIX clamps the wound shut")
	Sfx.play("helix_surge", -6.0, 0.05)
	activated.emit(slot, s.family, t, added)
	infection_raised.emit(added, Infection.level(inf()))
	notice.emit("%s (Tier %s): HELIX +%d%% → %d%%" % [d.name, _roman(t), int(round(added)), int(Infection.level(inf()))], "bio")
	if not was_critical and Infection.is_critical(inf()):
		notice.emit("CRITICAL INFECTION: HELIX is unstable", "danger")
	return ""

## Ends every running adaptation (suppressant shutdown, raid end).
func end_all(early := true) -> void:
	for i in slots.size():
		if slots[i].active_t > 0.0:
			_end(i, early)

func _end(slot: int, early: bool) -> void:
	var s: Dictionary = slots[slot]
	var d: Dictionary = s.def
	var fx: Dictionary = d.get("effects", {})
	s.active_t = 0.0
	if float(fx.get("seal_bleed", 0)) > 0.0 and player != null and player.condition.bleeding:
		player.condition.stop_bleeding("Clot sealed: bleeding stopped")
	var af: Dictionary = d.get("after", {})
	if not af.is_empty():
		afters = afters.filter(func(a): return a.family != s.family)
		afters.append({"family": s.family, "label": String(af.label), "t": float(af.duration), "duration": float(af.duration), "effects": af.get("effects", {})})
		drawback_started.emit(s.family, String(af.label), float(af.duration))
		notice.emit("%s (%d s): %s" % [af.label, int(af.duration), HelixEffects.summary(af.get("effects", {}))], "warn")
	else:
		notice.emit("%s subsides" % d.get("name", "Adaptation"), "info")
	_rebuild()
	ended.emit(s.family, int(s.tier), early)

func _rebuild() -> void:
	_effects.clear()
	for s in slots:
		if s.active_t > 0.0:
			_effects.append(s.def.get("effects", {}))
	var dampened := Infection.adaptation_dampened(inf())
	for i in slots.size():
		if not dampened and HelixDB.is_passive(slots[i].family):
			var t := available_tier(i)
			if t > 0:
				_effects.append(HelixDB.tier_def(slots[i].family, t).effects)
	_passive_key = _passive_state()
	for a in afters:
		_effects.append(a.effects)

## Changes whenever a passive adaptation's working tier does.
func _passive_state() -> int:
	var key := 1 if Infection.adaptation_dampened(inf()) else 0
	for i in slots.size():
		key = key * 8 + (available_tier(i) if HelixDB.is_passive(slots[i].family) else 0)
	return key

## Re-applies passive effects if infection or suppression moved them to another tier.
func refresh_passive() -> void:
	if _passive_state() != _passive_key:
		_rebuild()

# ------------------------------------------------------------------ frame

func _process(dt: float) -> void:
	refresh_passive()
	if player == null or player.dead or player.safe_mode:
		return
	var upkeep := mod("infection_per_min")
	if upkeep > 0.0:
		Infection.raise(inf(), upkeep * dt / 60.0)
	var dampened := Infection.adaptation_dampened(inf())
	for i in slots.size():
		var s: Dictionary = slots[i]
		s.cooldown_t = maxf(0.0, s.cooldown_t - dt)
		if s.active_t > 0.0:
			if dampened:
				notice.emit("Suppression forced HELIX dormant", "warn")
				_end(i, true)
			else:
				s.active_t -= dt
				if s.active_t <= 0.0:
					_end(i, false)
	if not afters.is_empty():
		var kept: Array = []
		for a in afters:
			a.t -= dt
			if a.t > 0.0:
				kept.append(a)
			else:
				drawback_ended.emit(a.family, a.label)
				notice.emit("%s has passed" % a.label, "info")
		if kept.size() != afters.size():
			afters = kept
			_rebuild()
	var regen := mod("regen_per_sec")
	if regen > 0.0:
		Profile.health = minf(Profile.max_health(), Profile.health + regen * dt)
	_update_sense(dt)

# ------------------------------------------------------------------ sensory scan

## Hearing gives a direction, not a position. It never reports anything that is
## holding still and quiet. Outlines need either line of sight or very short range.
func _update_sense(dt: float) -> void:
	_sense_cd -= dt
	_audio_cd -= dt
	if _sense_cd > 0.0:
		return
	_sense_cd = SENSE_INTERVAL
	var hear := mod("hear_range")
	var echo := mod("echo_range")
	var walls := mod("echo_walls")
	var identify := mod("hear_identify") > 0.0
	var blinded: bool = player.condition.overload > 0.0
	disturbances.clear()
	var lit: Array = []
	var closest := 999.0
	if (hear > 0.0 or echo > 0.0) and not blinded:
		var reach := maxf(hear, echo)
		for e in get_tree().get_nodes_in_group("infected"):
			if not is_instance_valid(e) or not e.has_method("sense_signature"):
				continue
			var to: Vector3 = e.global_position - player.global_position
			var d := to.length()
			if d > reach:
				continue
			var sig: Dictionary = e.sense_signature()
			if not sig.alive:
				continue
			var audible: bool = sig.moving or (identify and sig.vocal)
			if audible and d <= hear:
				var id := e.get_instance_id()
				if not _jitter.has(id) or randf() < 0.08:
					_jitter[id] = randf_range(-1.0, 1.0)
				var spread := 6.0 if identify else 18.0
				var flat := Vector3(to.x, 0.0, to.z).normalized()
				disturbances.append({"dir": flat.rotated(Vector3.UP, deg_to_rad(float(_jitter[id]) * spread)),
					"strength": clampf(1.0 - d / hear, 0.15, 1.0), "heavy": identify and bool(sig.heavy),
					"vocal": identify and bool(sig.vocal) and not bool(sig.moving)})
				closest = minf(closest, d)
			if echo > 0.0 and d <= echo and e.is_perceptible_by_sense() and (d <= walls or _line_of_sight(e)):
				e.set_echo(clampf(1.25 - d / echo, 0.3, 1.0))
				lit.append(e)
	for e in _echoed:
		if is_instance_valid(e) and e not in lit:
			e.set_echo(0.0)
	_echoed = lit
	if closest < 14.0 and _audio_cd <= 0.0:
		Sfx.play("sense_pulse", -15.0 + (14.0 - closest) * 0.5, 0.0)
		_audio_cd = 2.4

func _line_of_sight(e: Node3D) -> bool:
	var from := player.eye_pos()
	var to: Vector3 = e.eye_pos() if e.has_method("eye_pos") else e.global_position + Vector3.UP
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _exit_tree() -> void:
	for e in _echoed:
		if is_instance_valid(e):
			e.set_echo(0.0)

static func _roman(t: int) -> String:
	return ["0", "I", "II", "III", "IV", "V"][clampi(t, 0, 5)]

static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
