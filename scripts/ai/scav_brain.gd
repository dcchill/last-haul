class_name ScavBrain
extends RefCounted
## Decides a scav's tactic from a snapshot of what it knows. Pure logic: no scene access
## and no presentation, and all randomness comes in as a RandomNumberGenerator, so a host
## can own the simulation later. It commits to a tactic for a few seconds so a scav does not
## dither, breaking the commit only when something urgent happens.

enum Tactic { HOLD, SUPPRESS, FLANK, RUSH, HIDE, RETREAT, SEARCH }
enum Temperament { DEFENSIVE, CAUTIOUS, AGGRESSIVE }

const TACTIC_NAMES := ["HOLD", "SUPPRESS", "FLANK", "RUSH", "HIDE", "RETREAT", "SEARCH"]
## Temperament shares, in percent, in enum order.
const SHARES := [45, 30, 25]
## How long a committed tactic is held before it is reconsidered.
const COMMIT_MIN_S := 3.0
const COMMIT_MAX_S := 6.0
## A squadmate's death keeps the others cautious for this long.
const MOURN_S := 8.0

var _committed := -1
var _commit_t := 0.0
var _reason := "idle"
var _mourn_t := 0.0
## Which urgent causes held at the last look.
var _causes := {}

## The temperament for a scav seed, from its own RNG so weapon, look and gear rolls do not move.
static func temperament_for(seed: int) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = hash(seed)
	var roll := r.randi_range(0, 99)
	var acc := 0
	for i in SHARES.size():
		acc += int(SHARES[i])
		if roll < acc:
			return i
	return Temperament.AGGRESSIVE

## The current tactic and the reason for it, reconsidered at most every few seconds.
func think(snap: Dictionary, rng: RandomNumberGenerator, dt: float) -> Dictionary:
	if _mourn_t > 0.0:
		_mourn_t = maxf(0.0, _mourn_t - dt)
	_commit_t -= dt
	if _is_urgent(snap):
		_committed = -1
	elif _committed != -1 and _commit_t > 0.0:
		return {"tactic": _committed, "reason": _reason}
	var best: Dictionary = _choose(snap, rng)
	_committed = int(best.get("tactic", Tactic.HOLD))
	_commit_t = rng.randf_range(COMMIT_MIN_S, COMMIT_MAX_S)
	_reason = String(best.get("reason", ""))
	return {"tactic": _committed, "reason": _reason}

## Whether something has just happened that should override a committed tactic. Each cause
## counts once, when it starts: a condition that merely persists must not undo every commitment.
func _is_urgent(s: Dictionary) -> bool:
	if bool(s.get("squadmate_died", false)):
		_mourn_t = MOURN_S
	var now := {
		"hurt": float(s.get("health", 1.0)) < 0.3,
		"dry": not bool(s.get("has_ammo", true)) and not bool(s.get("can_reload", false)),
		"opening": bool(s.get("target_busy", false)) and float(s.get("distance", 99.0)) < 12.0,
		"lost": not bool(s.get("sees_target", true)),
		"found": _committed == Tactic.SEARCH and bool(s.get("sees_target", true)),
		"hit": bool(s.get("hit_exposed", false)),
		"rush_blocked": _committed == Tactic.RUSH and int(s.get("rushers", 0)) > 0,
	}
	var urgent := false
	for cause: String in now:
		if bool(now[cause]) and not bool(_causes.get(cause, false)):
			urgent = true
	_causes = now
	return urgent

## Scores every tactic for this situation and returns the best with a reason.
func _choose(s: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var health := float(s.get("health", 1.0))
	var temper := int(s.get("temperament", Temperament.DEFENSIVE))
	var scores := {
		Tactic.HOLD: 0.4,
		Tactic.SUPPRESS: 0.2,
		Tactic.FLANK: 0.1,
		Tactic.RUSH: 0.1,
		Tactic.HIDE: 0.0,
		Tactic.RETREAT: 0.0,
		Tactic.SEARCH: 0.0,
	}
	match temper:
		Temperament.DEFENSIVE:
			scores[Tactic.HOLD] += 1.0
		Temperament.CAUTIOUS:
			scores[Tactic.HIDE] += 0.9
			scores[Tactic.RETREAT] += 0.5
			scores[Tactic.SUPPRESS] += 0.3
		Temperament.AGGRESSIVE:
			scores[Tactic.FLANK] += 1.0
			scores[Tactic.RUSH] += 0.8
	# A squadmate's death pushes everyone toward caution for a while.
	if _mourn_t > 0.0 or bool(s.get("squadmate_died", false)):
		scores[Tactic.HIDE] += 0.8
		scores[Tactic.RETREAT] += 0.5
		scores[Tactic.RUSH] -= 0.6
		scores[Tactic.FLANK] -= 0.3
	if bool(s.get("under_fire", false)):
		scores[Tactic.HOLD] += 1.0
		scores[Tactic.SUPPRESS] += 0.4
	if bool(s.get("target_busy", false)):
		scores[Tactic.RUSH] += 1.5
	if float(s.get("distance", 99.0)) < 8.0:
		scores[Tactic.RUSH] += 0.8
	if health < 0.3:
		scores[Tactic.RETREAT] += 2.0
		scores[Tactic.HIDE] += 1.2
	elif health < 0.75:
		# A hurt scav that is not yet desperate seeks cover.
		scores[Tactic.HOLD] += 3.0
	if bool(s.get("ally_holding", false)):
		scores[Tactic.FLANK] += 1.0
	# The Collector directs his crew to flank while he holds or suppresses.
	if bool(s.get("boss_directing", false)):
		scores[Tactic.FLANK] += 1.5
	if bool(s.get("ally_moving", false)):
		scores[Tactic.SUPPRESS] += 1.0
	if bool(s.get("target_ducked", false)):
		scores[Tactic.SUPPRESS] += 0.8
	if bool(s.get("seeks_cover", false)):
		scores[Tactic.HOLD] += 3.0
	# The Collector mostly holds and suppresses, rarely hides or retreats.
	if bool(s.get("is_boss", false)):
		scores[Tactic.HOLD] += 1.0
		scores[Tactic.SUPPRESS] += 0.8
		scores[Tactic.HIDE] -= 1.5
		scores[Tactic.RETREAT] -= 1.5
	# No ammunition: fall back unless a reload is still possible.
	if not bool(s.get("has_ammo", true)):
		if bool(s.get("can_reload", false)):
			scores[Tactic.SUPPRESS] -= 0.5
		else:
			scores[Tactic.RETREAT] += 4.0
	# Encounter-wide rusher limit, regardless of squad.
	if int(s.get("rushers", 0)) > 0:
		scores[Tactic.RUSH] = -1000.0
	# Contact lost: search the last known position, never the live one.
	if not bool(s.get("sees_target", true)):
		scores[Tactic.SEARCH] += 4.0
		for k in scores:
			if k != Tactic.SEARCH and k != Tactic.RETREAT:
				scores[k] -= 2.0
	# Small noise so groups do not move in unison.
	var best := Tactic.HOLD
	var best_score := -INF
	for k in scores:
		var sc := float(scores[k]) + rng.randf_range(-0.15, 0.15)
		if sc > best_score:
			best_score = sc
			best = int(k)
	return {"tactic": best, "reason": _reason_for(best, s)}

func _reason_for(tactic: int, s: Dictionary) -> String:
	match tactic:
		Tactic.HOLD:
			return "holding cover"
		Tactic.SUPPRESS:
			return "suppressing the last known position"
		Tactic.FLANK:
			return "flanking"
		Tactic.RUSH:
			return "rushing a busy target" if bool(s.get("target_busy", false)) else "closing in"
		Tactic.HIDE:
			return "hiding"
		Tactic.RETREAT:
			return "falling back"
		Tactic.SEARCH:
			return "searching the last known position"
	return "holding"
