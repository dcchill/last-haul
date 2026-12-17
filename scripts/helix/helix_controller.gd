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

const Pulse = preload("res://scripts/helix/pulse.gd")
const Combat = preload("res://scripts/helix/combat.gd")
var combat := Combat.new()
var last_stand_used := false
var hostility := 0.0
var feedback := 0.0
var symptom := 0.0
var successes := {}
var player: Player

func profile():
	return player.survivor if player else Profile

func genome() -> Dictionary:
	return profile().genome

func definition(id: String, tier: int) -> Dictionary:
	return HelixDB.expressed(id,tier,genome().evolutions.get(id,""))

func hands_busy() -> bool:
	for s in slots:
		if s.active_t>0 and (s.family=="predator_form" or HelixDB.family(s.family).region=="arms"):
			return true
	return false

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
	end_all()
	afters.clear()
	slots.clear()
	for e in loadout:
		slots.append({"family": String(e.get("family", "")), "cap": int(e.get("cap", HelixDB.max_tier())),
			"tier": 0, "active_t": 0.0, "duration": 0.0, "cooldown_t": 0.0, "cooldown": 0.0, "def": {}, "serial": 0})
	_rebuild()

func inf() -> Dictionary:
	return player.survivor.infection if player else Profile.infection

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
	var minimum := float(HelixDB.family(s.family).minimum)
	if Infection.level(inf()) < minimum:
		return 0
	return mini(HelixDB.tier_count(s.family),mini(int(genome().levels.get(s.family,1)),mini(maxi(1,Infection.tier(inf())),int(s.cap))))

func cost_for(slot: int) -> float:
	var id: String = slots[slot].family
	if id=="" or HelixDB.is_passive(id):
		return 0
	var d := definition(id,maxi(1,available_tier(slot)))
	var scale := Infection.mod(inf(),"vulnerability")
	var specialists := 0
	for passive in genome().passives:
		if HelixDB.family(passive).branch==HelixDB.family(id).branch:
			specialists += 1
	if specialists>=3:
		scale *= .95
	if d.has("evolved"):
		scale *= 1.1
	if profile().energy<25 or profile().hydration<25:
		scale *= 1.2
	if HelixDB.family(id).branch=="Offensive":
		scale *= mod("biomass_mult")
	if id.begins_with("tendril"):
		scale *= mod("tendril_mult")
	if not Infection.adaptation_dampened(inf()):
		for pair in HelixDB.data().synergies:
			if pair[0]==id and pair[1] in genome().passives and Infection.level(inf())>=HelixDB.family(pair[1]).minimum:
				scale *= .95
	return d.instability*scale + (HelixDB.num("concurrent_surcharge") if any_active() and not is_active(id) else 0.0)

## "" when the slot can activate now, else a plain-language reason.
func blocker(slot: int, emergency := false) -> String:
	if slot < 0 or slot >= slots.size():
		return "No adaptation slot %d." % (slot + 1)
	var s: Dictionary = slots[slot]
	if s.family == "":
		return "No adaptation equipped in slot %d." % (slot + 1)
	var nm := HelixDB.family_name(s.family)
	if s.family not in profile().adaptations or HelixDB.is_passive(s.family):
		return "Mutation not learned"
	if player and (player.dead or player.down or player.safe_mode or player.evacuated or player.evacuating or player.seated() or player.swimming() or player.noclip):
		return "Unavailable in this state"
	if genome().crisis>0:
		return "Stabilize with a suppressant"
	if s.family=="last_stand" and (not emergency or last_stand_used):
		return "Spent this raid" if last_stand_used else "Automatic on critical injury"
	var region: String = HelixDB.family(s.family).region
	if player and region!="" and (player.traversing() or player.carrying_bulky() or player.condition.using_item() or player.weapons.state=="reloading"):
		return "Hands occupied"
	if player and region=="arms" and (LimbInjuries.sev(profile().injuries,"arm_l")>=LimbInjuries.CRIPPLED or LimbInjuries.sev(profile().injuries,"arm_r")>=LimbInjuries.CRIPPLED):
		return "Arm injury prevents transformation"
	for other in slots:
		if other.active_t<=0 or other==s:
			continue
		if region!="" and region==HelixDB.family(other.family).region:
			return "Tissue occupied by "+HelixDB.family_name(other.family)
		if (s.family=="predator_form" and other.family not in HelixDB.data().predator_allowed) or (other.family=="predator_form" and s.family not in HelixDB.data().predator_allowed):
			return "Incompatible with Predator Form"
	if s.cooldown_t > 0.0 and s.active_t <= 0.0:
		return "%s is still recovering (%d s)." % [nm, ceili(s.cooldown_t)]
	if Infection.adaptation_dampened(inf()):
		return "%s suppressed: suppression is %d%%. HELIX stays dormant until it falls below %d%%." % [nm, int(inf().suppression), int(Infection.suppression_block())]
	if available_tier(slot) <= 0:
		return "%s dormant: HELIX is at %d%%, and Tier I needs %d%%." % [nm, int(Infection.level(inf())), int(HelixDB.family(s.family).minimum)]
	if player and not emergency and player.stamina<definition(s.family,available_tier(slot)).stamina*mod("consumption_mult"):
		return "Insufficient stamina"
	if s.family=="recovery" and minf(profile().energy,profile().hydration)<1:
		return "Insufficient reserves"
	return ""

## Everything the UI needs for one slot, as plain data.
func status(slot: int) -> Dictionary:
	var s: Dictionary = slots[slot]
	var st := {"slot": slot, "key": key_label(slot), "empty": s.family == ""}
	if s.family == "":
		return st
	var t := available_tier(slot)
	var shown := definition(s.family, maxi(t, 1))
	var next_at := -1.0
	if t < mini(int(s.cap),int(genome().levels.get(s.family,1))):
		next_at = maxf(HelixDB.family(s.family).minimum,HelixDB.tier_min(t+1))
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
	return _commit(slot,false)

func _commit(slot: int, emergency: bool) -> String:
	if not Coop.authority():
		return "Host only"
	feedback = 3.0
	if slot>=0 and slot<slots.size() and slots[slot].active_t>0:
		var running: Dictionary = slots[slot]
		if running.family!="last_stand" and running.duration-running.active_t>=HelixDB.num("min_active_before_cancel"):
			_end(slot,true)
		return ""
	if player and player.ui_open and not emergency:
		return "Hands occupied"
	var why := blocker(slot,emergency)
	if why!="":
		denied.emit(slot,why)
		return why
	var s: Dictionary = slots[slot]
	var t := available_tier(slot)
	var d := definition(s.family,t)
	if player:
		why = combat.prepare(player,d)
		if why!="":
			denied.emit(slot,why)
			return why
	var g := genome()
	g.instability = minf(100,g.instability+cost_for(slot))
	if g.instability>=100:
		g.crisis = HelixDB.num("crisis_seconds")
	var added := Infection.raise(inf(),float(d.cost)+(HelixDB.num("concurrent_surcharge") if any_active() else 0.0),float(d.activity))
	s.tier = t
	s.def = d
	s.duration = d.duration
	s.active_t = d.duration
	s.cooldown = d.cooldown*mod("cooldown_mult")
	s.cooldown_t = 0.0
	s["serial"] = activations+1
	s["fired"] = 0
	s["struck"] = {}
	s["travel"] = 0.0
	s["shield"] = float(d.get("shield",d.get("plates",0)))*mod("durability_mult")
	if player and not emergency:
		player._spend_stamina(d.stamina)
	if s.family=="last_stand":
		last_stand_used = true
	activations += 1
	last_raise = added
	last_raise_time = _now()
	_rebuild()
	if mod("stop_bleed")>0 and player and s.family=="recovery":
		player.condition.stop_bleeding("")
	Pulse.play(player,s.family)
	if not player or not player.remote:
		Sfx.play("helix_surge",-9,.05)
		if s.family in ["predator_form","overdrive","last_stand"]:
			Sfx.play("breath_heavy",-8,.04)
	activated.emit(slot,s.family,t,added)
	infection_raised.emit(added,Infection.level(inf()))
	return ""

func intercept() -> bool:
	if is_active("last_stand"):
		return true
	var i := HelixProgression.slot_of("last_stand",slots)
	return i>=0 and not last_stand_used and _commit(i,true)==""

func credit(id: String) -> void:
	if successes.has(id):
		return
	successes[id] = true
	var g := genome()
	var n := int(g.uses.get(id,0))+1
	g.uses[id] = n
	if n in [1,3,7,15]:
		HelixProgression.award(g,"use/%s/%d"%[id,n],1)

## Ends every running adaptation (suppressant shutdown, raid end).
func end_all(early := true) -> void:
	combat.clear()
	for i in slots.size():
		if slots[i].active_t > 0.0:
			_end(i, early)

func _end(slot: int, early: bool) -> void:
	var s: Dictionary = slots[slot]
	var d: Dictionary = s.def
	var fx: Dictionary = d.get("effects", {})
	s.active_t = 0.0
	if s.cooldown_t<=0:
		s.cooldown_t = s.cooldown
	feedback = 2
	combat.release(player,s.family)
	Pulse.play(player,s.family,true)
	if s.family=="last_stand" and player:
		player.stamina = 0
		player.exhausted = true
	if float(fx.get("seal_bleed", 0)) > 0.0 and player != null and player.condition.bleeding:
		player.condition.stop_bleeding("Clot sealed: bleeding stopped")
	var af: Dictionary = d.get("after", {})
	if not af.is_empty():
		afters = afters.filter(func(a): return a.family != s.family)
		afters.append({"family": s.family, "label": String(af.label), "t": float(af.duration), "duration": float(af.duration), "effects": af.get("effects", {})})
		drawback_started.emit(s.family, String(af.label), float(af.duration))
	_rebuild()
	ended.emit(s.family, int(s.tier), early)

func _rebuild() -> void:
	_effects.clear()
	for s in slots:
		if s.active_t > 0.0:
			_effects.append(s.def.get("effects", {}))
	var dampened := Infection.adaptation_dampened(inf())
	if not dampened:
		for id in genome().passives:
			if Infection.level(inf())>=HelixDB.family(id).minimum:
				_effects.append(definition(id,1).effects)
	_passive_key = _passive_state()
	for a in afters:
		_effects.append(a.effects)

## Changes whenever a passive adaptation's working tier does.
func _passive_state() -> int:
	return int(Infection.adaptation_dampened(inf())) + 2*int(Infection.level(inf()))

## Re-applies passive effects if infection or suppression moved them to another tier.
func refresh_passive() -> void:
	if _passive_state() != _passive_key:
		_rebuild()

# ------------------------------------------------------------------ frame

func _process(dt: float) -> void:
	feedback = maxf(0,feedback-dt)
	hostility = maxf(0,hostility-dt)
	if player == null or player.dead or player.safe_mode or player.down or player.evacuated:
		if any_active() or not combat.wounds.is_empty() or not combat.missiles.is_empty():
			end_all()
		return
	refresh_passive()
	if not Coop.authority():
		# Advance only the presentation clock between authoritative samples.
		for s in slots:
			if s.active_t>0:
				s.active_t = maxf(0,s.active_t-dt)
				if s.active_t==0: _rebuild()
			if s.has("cooldown_t"): s.cooldown_t = maxf(0,s.cooldown_t-dt)
		if not player.remote: _update_sense(dt)
		return
	combat.tick(player,dt)
	var g := genome()
	if g.crisis>0:
		g.crisis = maxf(0,g.crisis-dt)
		if g.crisis<=0:
			g.instability = 80.0
			player.condition.kill("HELIX crisis")
			return
	elif not any_active():
		var rest := 1.0 if player.velocity.length()<.3 and not player.condition.bleeding else .3
		if minf(profile().energy,profile().hydration)<30 or player.thermal.body.lethal_dps()>0:
			rest *= .4
		g.instability = maxf(0,g.instability-dt*HelixDB.num("rest_rate")*rest*(1+inf().suppression*.02))
	if g.instability>=80:
		symptom -= dt
		if symptom<=0:
			symptom = 4.0
			player.condition.trigger_overload(.6)
			player.condition._flinch(6)
			if g.crisis>0:
				interrupt()
	var mend := mod("mend")
	if mend>0:
		var floors := player.character.injury_floors()
		for part in profile().injuries:
			var severity := float(profile().injuries[part])
			if severity>floors.get(part,0) and severity<LimbInjuries.HURT:
				profile().injuries[part]=maxf(floors.get(part,0),severity-dt*mend)
	var upkeep := mod("infection_per_min")
	if upkeep > 0.0:
		Infection.raise(inf(), upkeep * dt / 60.0)
	var dampened := Infection.adaptation_dampened(inf())
	for i in slots.size():
		var s: Dictionary = slots[i]
		s.cooldown_t = maxf(0.0, s.cooldown_t - dt)
		if s.active_t > 0.0:
			if dampened or player.seated() or (player.swimming() and HelixDB.family(s.family).region!=""):
				_end(i, true)
			else:
				var step := minf(dt,s.active_t)
				if s.family=="recovery":
					var drain := float(s.def.drain)*step*mod("consumption_mult")/mod("healing_mult")
					var p = profile()
					if minf(p.energy,p.hydration)<drain:
						_end(i,true)
						continue
					p.energy -= drain
					p.hydration -= drain
					var amount: float = float(p.max_health())*float(s.def.heal)*step/s.duration
					if p.health < p.max_health():
						p.health = minf(p.max_health(),p.health+amount)
						if s.duration-s.active_t>5:
							credit(s.family)
					if s.def.has("repair"):
						LimbInjuries.treat(p.injuries,s.def.repair*step,player.character.injury_floors())
				if s.family in ["overdrive","predator_form","biological_mimicry","dermal_camouflage"] and player.dpm.state.grounded:
					s.travel += minf(player.velocity.length(),9)*step
					if s.travel>=25: credit(s.family)
				combat.advance(player,s,step)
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
		if kept.size() != afters.size():
			afters = kept
			_rebuild()
	var regen := mod("regen_per_sec")
	if regen > 0.0:
		player.survivor.health = minf(player.survivor.max_health(), player.survivor.health + regen * dt)
	if not player.remote:
		_update_sense(dt)

# ------------------------------------------------------------------ sensory scan

## Hearing gives a direction, not a position. It never reports anything that is
## holding still and quiet. Outlines need either line of sight or very short range.
func interrupt() -> void:
	for i in slots.size():
		if slots[i].active_t>0 and HelixDB.family(slots[i].family).region!="":
			_end(i,true)

func stabilize() -> void:
	genome().instability = maxf(0,genome().instability-30)
	genome().crisis = 0.0

func _update_sense(dt: float) -> void:
	_sense_cd -= dt
	_audio_cd -= dt
	if _sense_cd > 0.0:
		return
	_sense_cd = SENSE_INTERVAL
	var vibrate := mod("vibration")
	var hear := maxf(mod("hear_range"),12.0 if mod("peripheral")>0 else 0.0)*mod("hearing_mult")
	hear = maxf(hear,vibrate)
	var echo := mod("echo_range")
	var identify := mod("hear_identify") > 0.0
	var blinded: bool = player.condition.overload > 0.0
	disturbances.clear()
	var lit: Array = []
	var closest := 999.0
	if (hear > 0.0 or echo > 0.0) and not blinded:
		var reach := maxf(hear, echo)
		var seen := {}
		_jitter.clear()
		for result in Combat.nearby(player,reach):
			var hb := result.collider as Hitbox
			if not hb or not is_instance_valid(hb.actor) or seen.has(hb.actor):
				continue
			var e = hb.actor
			seen[e] = true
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
				var clear := _line_of_sight(e)
				if not clear and (not sig.moving or d>vibrate or not thin_partition(e)):
					continue
				var id: int = e.get_instance_id()
				if not _jitter.has(id) or randf() < 0.08:
					_jitter[id] = randf_range(-1.0, 1.0)
				var spread := 6.0 if identify else 18.0
				var flat := Vector3(to.x, 0.0, to.z).normalized()
				disturbances.append({"dir": flat.rotated(Vector3.UP, deg_to_rad(float(_jitter[id]) * spread)),
					"strength": clampf(1.0 - d / hear, 0.15, 1.0), "heavy": identify and bool(sig.heavy),
					"vocal": identify and bool(sig.vocal) and not bool(sig.moving)})
				closest = minf(closest, d)
			if echo > 0.0 and d <= echo and e.is_perceptible_by_sense() and _line_of_sight(e):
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
	var q := PhysicsRayQueryParameters3D.create(from, to, Combat.WORLD)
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

func thin_partition(e: Node3D) -> bool:
	var a := player.eye_pos()
	var b := e.global_position+Vector3.UP
	var front := Combat.ray(player,a,b)
	var rear := Combat.ray(player,b,a)
	return not front.is_empty() and not rear.is_empty() and front.collider==rear.collider and front.position.distance_to(rear.position)<.28

func recognition(distance: float, kind: String, remembers: bool) -> float:
	if distance<3 or remembers or player.sprinting or hostility>0 or player.seated():
		return 1
	return lerpf(mod("signature_mult"),1,.75 if kind=="stalker" else (.4 if kind=="brute" else 0.0))

func protect(info: DamageInfo) -> float:
	var amount := info.amount
	if info.kind==DamageInfo.Kind.ENVIRONMENT:
		return amount
	for i in slots.size():
		var s: Dictionary = slots[i]
		if s.active_t<=0 or s.get("shield",0)<=0:
			continue
		if s.family=="bulwark":
			if s.duration-s.active_t<.22 or s.active_t<.18:
				continue
			var forward := player.look_dir()
			var dot := -info.direction.dot(forward)
			if dot<=.1:
				continue
			var center := player.eye_pos()+forward*.50-Vector3.UP*.29
			var offset := info.point-center
			var distance := -offset.dot(forward)/dot
			if distance<0 or distance>1.6:
				continue
			var contact := offset-info.direction*distance
			var lateral := player.global_basis.x
			var vertical := lateral.cross(forward).normalized()
			if pow(contact.dot(vertical)/.39,2)+pow(contact.dot(lateral)/.35,2)>1:
				continue
			var absorbed := minf(amount,s.shield)
			s.shield -= absorbed
			amount -= absorbed
			if absorbed>0:
				Sfx.play("impact_armor",-8)
				credit(s.family)
			if s.shield<=0:
				_end(i,false)
	if info.zone in ["torso","arms","arm_l","arm_r",""] and not info.limb.begins_with("leg"):
		amount *= mod("regional_mult")
		for s in slots:
			if s.active_t>0 and s.family=="reinforcement" and s.shield>0:
				var absorbed := minf(s.shield,amount*.35)
				s.shield -= absorbed
				amount -= absorbed
	return amount

func visual_state(now: float) -> Array:
	var out := []
	for s in slots:
		if s.active_t>0:
			out.append([s.family,s.tier,s.def.name,s.serial,roundi((now+s.active_t)*30),s.shield])
	return out

func receive_visual(snapshot: Array, now: float) -> void:
	if not player.remote or Coop.authority():
		return
	var active := []
	for s in slots:
		if s.active_t>0 and not snapshot.any(func(row): return row[3]==s.serial):
			Pulse.play(player,s.family,true)
	for r in snapshot:
		if not slots.any(func(s): return s.serial==r[3]):
			Pulse.play(player,r[0])
		var d := HelixDB.expressed(r[0],r[1],r[2])
		active.append({"family":r[0],"tier":r[1],"def":d,"serial":r[3],"active_t":clampf(r[4]/30.0-now,0,d.duration),"duration":d.duration,"shield":r[5]})
	slots = active
	_rebuild()
