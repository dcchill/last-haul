class_name Infection
extends RefCounted
## Persistent infection model. Pure functions over a state dictionary so they can be
## tested headless and later replicated per-participant for co-op.
##
##  severity     0..100  accumulated symptom load (persistent; drives symptom stages)
##  activity     0..100  how fast the pathogen is progressing right now
##  suppression  0..100  treatment effect; slows progression and dampens adaptations
##  potential    0..100  adaptation potential built up by unsuppressed infection
##
## Infection never kills directly and never removes control without warning.

const BASELINE_ACTIVITY := 20.0
const SEVERITY_RATE := 0.00036      # severity per second per point of effective activity
const POTENTIAL_RATE := 0.0006      # potential per second per point of effective activity
const SUPPRESSION_DECAY := 0.05     # per second in raid
const ACTIVITY_RELAX := 0.004       # per second toward baseline
const SUPPRESSION_DAMPENS_ADAPTATION := 50.0

const STAGES := [
	{"name": "Latent", "min": 0.0, "desc": "No outward symptoms."},
	{"name": "Symptomatic", "min": 25.0, "desc": "Hand tremor adds weapon sway. Occasional coughing fits make noise, and you get a warning before each one."},
	{"name": "Advanced", "min": 50.0, "desc": "Maximum stamina reduced. Pulsing vision at the edges. Coughing comes more often."},
	{"name": "Critical", "min": 75.0, "desc": "Maximum health reduced, and healing items work at half strength. You are not dying, but the infection is in control."},
]

const ADAPTATIONS := {
	"sensory": {
		"name": "Enhanced Sensory Perception",
		"branch": "Sensory",
		"benefit": "You perceive moving infected within 32 m as faint echoes, even through walls. A Stalker's ambush is no longer invisible.",
		"drawback": "Sensory overload: loud sounds within 25 m, including your own unsuppressed gunfire, leave you disoriented for a few seconds and blind the echo sense.",
		"note": "Suppression above 50% dampens the adaptation until it wears off.",
		"requires_discovery": "stalker_research",
		"requires_item": "bio_gland",
		"requires_potential": 35.0,
		"fee": 600,
		"cost_severity": 10.0,
		"cost_activity": 5.0,
	},
}

static func new_state() -> Dictionary:
	return {"severity": 8.0, "activity": BASELINE_ACTIVITY + 5.0, "suppression": 0.0, "potential": 0.0}

static func stage_index(state: Dictionary) -> int:
	var idx := 0
	for i in STAGES.size():
		if float(state.get("severity", 0.0)) >= STAGES[i]["min"]:
			idx = i
	return idx

static func stage_name(state: Dictionary) -> String:
	return STAGES[stage_index(state)]["name"]

static func effective_activity(state: Dictionary) -> float:
	return float(state.activity) * (1.0 - clampf(float(state.suppression) / 100.0, 0.0, 1.0) * 0.85)

## Advances infection over raid time. Returns the state for chaining.
static func tick(state: Dictionary, dt: float) -> Dictionary:
	var eff := effective_activity(state)
	state.severity = clampf(state.severity + eff * SEVERITY_RATE * dt, 0.0, 100.0)
	if state.suppression < SUPPRESSION_DAMPENS_ADAPTATION:
		state.potential = clampf(state.potential + eff * POTENTIAL_RATE * dt, 0.0, 100.0)
	state.suppression = maxf(0.0, state.suppression - SUPPRESSION_DECAY * dt)
	state.activity = move_toward(state.activity, BASELINE_ACTIVITY, ACTIVITY_RELAX * dt)
	return state

## Exposure from infected contact or contamination.
static func expose(state: Dictionary, amount: float) -> Dictionary:
	var shield := 1.0 - clampf(float(state.suppression) / 100.0, 0.0, 1.0) * 0.5
	state.activity = clampf(state.activity + amount * shield, 0.0, 100.0)
	state.severity = clampf(state.severity + amount * 0.25 * shield, 0.0, 100.0)
	return state

## Time passing in the settlement between raids.
static func settle(state: Dictionary) -> Dictionary:
	state.severity = clampf(state.severity + effective_activity(state) * 0.08, 0.0, 100.0)
	state.suppression = maxf(0.0, state.suppression - 20.0)
	state.activity = move_toward(state.activity, BASELINE_ACTIVITY, 3.0)
	return state

## Applies a treatment definition (items.json "treatment" block or a service dict).
static func apply_treatment(state: Dictionary, t: Dictionary) -> Dictionary:
	state.suppression = clampf(state.suppression + float(t.get("suppression", 0)), 0.0, 100.0)
	state.activity = clampf(state.activity + float(t.get("activity", 0)), 0.0, 100.0)
	state.severity = clampf(state.severity + float(t.get("severity", 0)), 0.0, 100.0)
	state.potential = clampf(state.potential + float(t.get("potential", 0)), 0.0, 100.0)
	return state

static func adaptation_dampened(state: Dictionary) -> bool:
	return float(state.suppression) >= SUPPRESSION_DAMPENS_ADAPTATION

## Returns "" when the adaptation can be established, else the unmet requirement.
static func adaptation_blocker(adapt_id: String, state: Dictionary, discoveries: Array, has_item: bool, currency: int, owned: Array) -> String:
	var a: Dictionary = ADAPTATIONS.get(adapt_id, {})
	if a.is_empty():
		return "Unknown adaptation."
	if adapt_id in owned:
		return "Already established."
	if a.requires_discovery not in discoveries:
		return "Needs research: recover the Stalker observation records from the MedTac clinic lab."
	if not has_item:
		return "Needs specimen: %s in the stash." % ItemDB.display_name(a.requires_item)
	if float(state.potential) < float(a.requires_potential):
		return "Needs adaptation potential %d%% (current %d%%). Unsuppressed infection builds potential." % [int(a.requires_potential), int(state.potential)]
	if currency < int(a.fee):
		return "Needs %d scrip for the biolab procedure." % int(a.fee)
	return ""

# ---- Gameplay modifiers derived from stage ----

static func sway_mult(state: Dictionary) -> float:
	return [1.0, 1.45, 1.7, 2.0][stage_index(state)]

static func max_stamina_mult(state: Dictionary) -> float:
	return [1.0, 1.0, 0.75, 0.65][stage_index(state)]

static func max_health(state: Dictionary) -> float:
	return [100.0, 100.0, 100.0, 70.0][stage_index(state)]

static func heal_mult(state: Dictionary) -> float:
	return [1.0, 1.0, 1.0, 0.5][stage_index(state)]

## Seconds between cough fits (0 = none).
static func cough_interval(state: Dictionary) -> float:
	return [0.0, 75.0, 45.0, 30.0][stage_index(state)]
