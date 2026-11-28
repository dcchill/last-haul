class_name HelixEffects
extends RefCounted
## The vocabulary of HELIX effects. An adaptation is a bag of these keys. The
## controller combines everything currently running, and the player systems ask
## for one combined value per key. Descriptions are generated from the same numbers,
## so the UI cannot disagree with what the ability does.
##
## kinds: mult (product, default 1) · add (sum, default 0) · max (largest, default 0)
## good:  "up" means a higher value helps the player, "down" means lower helps, "" = neutral info.

const KEYS := {
	"speed_mult":        {"kind": "mult", "good": "up",   "label": "Movement speed"},
	"sprint_drain_mult": {"kind": "mult", "good": "down", "label": "Sprint stamina cost"},
	"stamina_regen_mult": {"kind": "mult", "good": "up",  "label": "Stamina recovery"},
	"max_stamina_mult":  {"kind": "mult", "good": "up",   "label": "Maximum stamina"},
	"jump_mult":         {"kind": "mult", "good": "up",   "label": "Jump height"},
	"handling_mult":     {"kind": "mult", "good": "up",   "label": "Acceleration and handling"},
	"balance_mult":      {"kind": "mult", "good": "up",   "label": "Balance"},
	"recovery_mult":     {"kind": "mult", "good": "up",   "label": "Physical recovery"},
	"stagger_resist_mult": {"kind": "mult", "good": "up", "label": "Stagger resistance"},
	"melee_damage_mult": {"kind": "mult", "good": "up",   "label": "Melee damage"},
	"carry_bonus":       {"kind": "add",  "good": "up",   "label": "Carry capacity", "unit": " kg"},
	"damage_taken_mult": {"kind": "mult", "good": "down", "label": "Physical damage taken"},
	"flinch_mult":       {"kind": "mult", "good": "down", "label": "Flinch when hit"},
	"sway_mult":         {"kind": "mult", "good": "down", "label": "Weapon sway"},
	"bleed_rate_mult":   {"kind": "mult", "good": "down", "label": "Bleeding"},
	"regen_per_sec":     {"kind": "add",  "good": "up",   "label": "Regeneration"},
	"stop_bleed":        {"kind": "max",  "good": "up",   "label": "Stops bleeding immediately"},
	"seal_bleed":        {"kind": "max",  "good": "up",   "label": "Seals bleeding when it ends"},
	"hear_range":        {"kind": "max",  "good": "up",   "label": "Hear movement within", "unit": " m"},
	"hear_identify":     {"kind": "max",  "good": "up",   "label": "Tells heavy from light, and hears breathing and vocalising"},
	"echo_range":        {"kind": "max",  "good": "up",   "label": "Outlines moving threats within", "unit": " m"},
	"echo_walls":        {"kind": "max",  "good": "up",   "label": "Outlines show through walls within", "unit": " m"},
	"overload_range":    {"kind": "max",  "good": "down", "label": "Gunshots and roars overwhelm you within", "unit": " m"},
	"overload_time":     {"kind": "max",  "good": "down", "label": "Sensory overload lasts", "unit": " s"},
	"muffled":           {"kind": "max",  "good": "down", "label": "Hearing dulled"},
	"body_metabolic_mult": {"kind": "mult", "good": "", "label": "Body heat produced"},
	"body_dissipation_mult": {"kind": "mult", "good": "", "label": "Body heat lost"},
	"body_sweat_mult":   {"kind": "mult", "good": "",     "label": "Sweat output"},
	"body_regulation_mult": {"kind": "mult", "good": "up", "label": "Temperature regulation"},
	"cold_tolerance_c":  {"kind": "add",  "good": "up",   "label": "Cold tolerance", "unit": " °C", "fmt": "%+.1f"},
	"heat_tolerance_c":  {"kind": "add",  "good": "up",   "label": "Heat tolerance", "unit": " °C", "fmt": "%+.1f"},
	"hunger_mult":       {"kind": "mult", "good": "down", "label": "Hunger"},
	"thirst_mult":       {"kind": "mult", "good": "down", "label": "Thirst"},
	"infection_per_min": {"kind": "add",  "good": "down", "label": "HELIX growth", "unit": " %/min", "fmt": "%+.2f"},
}

## Keys with no gameplay number to show in descriptions (they qualify another key).
const SILENT := ["overload_time"]

static func is_known(key: String) -> bool:
	return KEYS.has(key)

static func default_value(key: String) -> float:
	return 1.0 if KEYS.get(key, {}).get("kind", "add") == "mult" else 0.0

## Combines one key across a list of effect dictionaries.
static func combine(effect_list: Array, key: String) -> float:
	var kind: String = KEYS.get(key, {}).get("kind", "add")
	var v := default_value(key)
	for fx in effect_list:
		if not fx.has(key):
			continue
		var x := float(fx[key])
		match kind:
			"mult": v *= x
			"add": v += x
			"max": v = maxf(v, x)
	return v

## True when this key/value helps the player.
static func is_benefit(key: String, value: float) -> bool:
	var g: String = KEYS.get(key, {}).get("good", "")
	var base := default_value(key)
	if g == "up":
		return value > base
	if g == "down":
		return value < base
	return false

## Readable lines for an effect dictionary: [{text, good}], benefits first.
## `duration` lets regeneration show a total.
static func describe(effects: Dictionary, duration := 0.0) -> Array:
	var good: Array = []
	var bad: Array = []
	for key in effects:
		if key in SILENT or not KEYS.has(key):
			continue
		var meta: Dictionary = KEYS[key]
		var v := float(effects[key])
		var text := ""
		match meta.kind:
			"mult":
				if is_equal_approx(v, 1.0):
					continue
				if key == "bleed_rate_mult" and v <= 0.0:
					text = "Bleeding stops while active"
				else:
					text = "%s %+d%%" % [meta.label, int(round((v - 1.0) * 100.0))]
			"add":
				if key == "regen_per_sec":
					text = "Regenerates %.1f health/s" % v
					if duration > 0.0:
						text += " (%d total)" % int(round(v * duration))
				else:
					var num: String = String(meta.fmt) % v if meta.has("fmt") else "%+d" % int(round(v))
					text = "%s %s%s" % [meta.label, num, meta.get("unit", "")]
			"max":
				if v <= 0.0:
					continue
				if meta.has("unit"):
					text = "%s %d%s" % [meta.label, int(round(v)), meta.unit]
					if key == "overload_range" and effects.has("overload_time"):
						text += " (%.1f s overload)" % float(effects.overload_time)
				else:
					text = meta.label
		var neutral: bool = String(meta.get("good", "")) == ""
		(good if is_benefit(key, v) else bad).append({"text": text, "good": is_benefit(key, v), "neutral": neutral})
	return good + bad

## One-line summary, "Movement speed -8% · Hearing dulled". Numbers carry their own sign.
static func summary(effects: Dictionary, duration := 0.0) -> String:
	var parts: Array = []
	for l in describe(effects, duration):
		parts.append(l.text)
	return " · ".join(parts)
