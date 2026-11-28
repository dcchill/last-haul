class_name Infection
extends RefCounted
## Persistent HELIX infection model. Pure functions over a state dictionary so they can
## be tested headless and later replicated per participant for co-op.
##
##  severity     0..100  the HELIX infection level: how far the agent has rewritten your
##                       biology. Drives symptom stages and adaptation tiers. Persistent.
##  activity     0..100  how fast the level climbs on its own right now
##  suppression  0..100  treatment effect; slows progression and, at or above the
##                       suppression_block threshold, holds adaptations dormant
##  potential    0..100  adaptation potential built by unsuppressed infection; the
##                       biolab spends it to establish new adaptations
##
## Stage thresholds and symptoms are data (data/helix.json "stages"). Infection never
## kills directly and never removes control without warning.

const BASELINE_ACTIVITY := 20.0
const SEVERITY_RATE := 0.00036      # level per second per point of effective activity
const POTENTIAL_RATE := 0.0006      # potential per second per point of effective activity
const SUPPRESSION_DECAY := 0.05     # per second in raid
const ACTIVITY_RELAX := 0.004       # per second toward baseline

## Symptom keys a stage may set, with their value when a stage doesn't mention them.
const STAGE_MOD_DEFAULTS := {
	"sway_mult": 1.0, "max_stamina_mult": 1.0, "max_health": 100.0, "heal_mult": 1.0,
	"cough_interval": 0.0, "stamina_regen_mult": 1.0, "spasm_interval": 0.0,
	"vulnerability": 1.0, "treatment_eff": 1.0,
	"baseline_c_add": 0.0, "metabolic_mult": 1.0, "dissipation_mult": 1.0,
	"cold_tolerance_c": 0.0, "heat_tolerance_c": 0.0,
}

static func new_state() -> Dictionary:
	return {"severity": 8.0, "activity": BASELINE_ACTIVITY + 5.0, "suppression": 0.0, "potential": 0.0}

## The HELIX infection level (0..100).
static func level(state: Dictionary) -> float:
	return float(state.get("severity", 0.0))

static func stage_index(state: Dictionary) -> int:
	var idx := 0
	var st := HelixDB.stages()
	for i in st.size():
		if level(state) >= float(st[i].get("min", 0)):
			idx = i
	return idx

static func stage(state: Dictionary) -> Dictionary:
	var st := HelixDB.stages()
	return st[stage_index(state)] if not st.is_empty() else {"name": "Latent", "desc": "", "mods": {}}

static func stage_name(state: Dictionary) -> String:
	return String(stage(state).get("name", ""))

static func stage_count() -> int:
	return HelixDB.stages().size()

## Highest adaptation tier the current level supports (0 = none).
static func tier(state: Dictionary) -> int:
	return HelixDB.tier_for_level(level(state))

static func is_critical(state: Dictionary) -> bool:
	return level(state) >= HelixDB.critical_min()

## A symptom modifier for the current stage.
static func mod(state: Dictionary, key: String) -> float:
	return float(stage(state).get("mods", {}).get(key, STAGE_MOD_DEFAULTS.get(key, 0.0)))

static func effective_activity(state: Dictionary) -> float:
	return float(state.activity) * (1.0 - clampf(float(state.suppression) / 100.0, 0.0, 1.0) * 0.85)

## Advances infection over raid time. Returns the state for chaining.
static func tick(state: Dictionary, dt: float) -> Dictionary:
	var eff := effective_activity(state)
	state.severity = clampf(state.severity + eff * SEVERITY_RATE * dt, 0.0, 100.0)
	if not adaptation_dampened(state):
		state.potential = clampf(state.potential + eff * POTENTIAL_RATE * dt, 0.0, 100.0)
	state.suppression = maxf(0.0, state.suppression - SUPPRESSION_DECAY * dt)
	state.activity = move_toward(state.activity, BASELINE_ACTIVITY, ACTIVITY_RELAX * dt)
	return state

## Exposure from infected contact or contamination. Critical infection is more vulnerable.
static func expose(state: Dictionary, amount: float) -> Dictionary:
	var shield := 1.0 - clampf(float(state.suppression) / 100.0, 0.0, 1.0) * 0.5
	var k := shield * mod(state, "vulnerability")
	state.activity = clampf(state.activity + amount * k, 0.0, 100.0)
	state.severity = clampf(state.severity + amount * 0.25 * k, 0.0, 100.0)
	return state

## Deliberate infection spike from driving an adaptation. Returns the level actually
## added (after critical vulnerability and the 100 cap) so feedback shows the truth.
static func raise(state: Dictionary, amount: float, activity := 0.0) -> float:
	var before := level(state)
	var k := mod(state, "vulnerability")
	state.severity = clampf(before + amount * k, 0.0, 100.0)
	state.activity = clampf(float(state.activity) + activity * k, 0.0, 100.0)
	return level(state) - before

## Time passing in the settlement between raids.
static func settle(state: Dictionary) -> Dictionary:
	state.severity = clampf(state.severity + effective_activity(state) * 0.08, 0.0, 100.0)
	state.suppression = maxf(0.0, state.suppression - 20.0)
	state.activity = move_toward(state.activity, BASELINE_ACTIVITY, 3.0)
	return state

## Applies a treatment definition (items.json "treatment" block or a service dict).
## Critical infection resists treatment: beneficial changes are scaled by treatment_eff.
static func apply_treatment(state: Dictionary, t: Dictionary) -> Dictionary:
	var eff := mod(state, "treatment_eff")
	var sup := float(t.get("suppression", 0))
	var sev := float(t.get("severity", 0))
	state.suppression = clampf(state.suppression + (sup * eff if sup > 0.0 else sup), 0.0, 100.0)
	state.activity = clampf(state.activity + float(t.get("activity", 0)), 0.0, 100.0)
	state.severity = clampf(state.severity + (sev * eff if sev < 0.0 else sev), 0.0, 100.0)
	state.potential = clampf(state.potential + float(t.get("potential", 0)), 0.0, 100.0)
	return state

static func suppression_block() -> float:
	return HelixDB.num("suppression_block", 50.0)

## Suppression at or above the block threshold holds adaptations dormant.
static func adaptation_dampened(state: Dictionary) -> bool:
	return float(state.get("suppression", 0.0)) >= suppression_block()

# ---- Gameplay modifiers derived from stage (kept as named helpers for callers)

static func sway_mult(state: Dictionary) -> float:
	return mod(state, "sway_mult")

static func max_stamina_mult(state: Dictionary) -> float:
	return mod(state, "max_stamina_mult")

static func max_health(state: Dictionary) -> float:
	return mod(state, "max_health")

static func heal_mult(state: Dictionary) -> float:
	return mod(state, "heal_mult")

## Seconds between cough fits (0 = none).
static func cough_interval(state: Dictionary) -> float:
	return mod(state, "cough_interval")

## Seconds between involuntary muscle spasms (0 = none).
static func spasm_interval(state: Dictionary) -> float:
	return mod(state, "spasm_interval")
