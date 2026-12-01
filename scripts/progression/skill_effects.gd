class_name SkillEffects
extends RefCounted
## The vocabulary of survivor modifiers: what skills, traits and perks may change, how
## several sources combine, and how far they may go together. Gameplay asks
## CharacterProgression for one combined value per key and never checks for a trait by name.
##
## kinds: mult (default 1) · add (default 0) · max (largest wins, default 0)
## "min"/"max" bound the combined value, so no build can stack past them.
## good: "up" means a higher value helps, "down" means lower helps.
##
## Combining a mult key: bonuses of one source type (skill, trait, perk) add together, then
## the source types multiply, then the bounds apply. HELIX, thermal and injury factors are
## separate systems and are multiplied in by the consumer.
##
## There is deliberately no key for damage, maximum speed or loot quantity.

const KEYS := {
	# Stamina and load
	"sprint_drain_mult":   {"kind": "mult", "min": 0.62, "max": 1.4, "good": "down", "label": "Sprint stamina cost"},
	"stamina_regen_mult":  {"kind": "mult", "min": 0.7, "max": 1.4, "good": "up", "label": "Stamina recovery"},
	"max_stamina_mult":    {"kind": "mult", "min": 0.85, "max": 1.12, "good": "up", "label": "Maximum stamina"},
	"stamina_delay_mult":  {"kind": "mult", "min": 0.6, "max": 1.6, "good": "down", "label": "Time before you recover stamina"},
	"carry_comfort_add":   {"kind": "add", "min": -8.0, "max": 8.0, "good": "up", "label": "Comfortable load", "unit": " kg"},
	"carry_limit_add":     {"kind": "add", "min": -8.0, "max": 4.0, "good": "up", "label": "Carry limit", "unit": " kg"},
	"pack_weight_mult":    {"kind": "mult", "min": 0.8, "max": 1.0, "good": "down", "label": "Felt weight of your backpack"},
	"bulky_strain_mult":   {"kind": "mult", "min": 0.4, "max": 1.3, "good": "down", "label": "Strain and noise of bulky salvage"},
	# Movement (through DPMCondition and stamina costs only)
	"traverse_stamina_mult": {"kind": "mult", "min": 0.5, "max": 1.4, "good": "down", "label": "Climbing stamina cost"},
	"agility_stamina_mult": {"kind": "mult", "min": 0.55, "max": 1.4, "good": "down", "label": "Jump, slide and dive stamina cost"},
	"recovery_mult":       {"kind": "mult", "min": 0.8, "max": 1.35, "good": "up", "label": "Recovery from bad landings"},
	"balance_mult":        {"kind": "mult", "min": 0.85, "max": 1.12, "good": "up", "label": "Balance"},
	"stagger_resist_mult": {"kind": "mult", "min": 0.8, "max": 1.35, "good": "up", "label": "Stagger resistance"},
	"fall_damage_mult":    {"kind": "mult", "min": 0.65, "max": 1.3, "good": "down", "label": "Damage from bad landings"},
	"climb_spent":         {"kind": "max", "good": "up", "label": "Climb even when nearly exhausted"},
	# Noise and visibility
	"noise_mult":          {"kind": "mult", "min": 0.62, "max": 1.35, "good": "down", "label": "Movement noise"},
	"handling_noise_mult": {"kind": "mult", "min": 0.45, "max": 1.3, "good": "down", "label": "Noise from doors, pickups and reloads"},
	"visibility_mult":     {"kind": "mult", "min": 0.72, "max": 1.2, "good": "down", "label": "How far off you are seen"},
	"stand_noise":         {"kind": "max", "good": "down", "label": "Audible when you stand up"},
	# Senses
	"sound_cues":          {"kind": "max", "max": 14.0, "good": "up", "label": "Place sounds by direction within", "unit": " m"},
	"cue_identify":        {"kind": "max", "good": "up", "label": "Tell heavy movement from light"},
	"hearing_range_mult":  {"kind": "mult", "min": 0.6, "max": 1.4, "good": "up", "label": "Hearing range"},
	"watched_range":       {"kind": "max", "max": 14.0, "good": "up", "label": "Feel a watcher within", "unit": " m"},
	"spot_range_add":      {"kind": "add", "min": 0.0, "max": 4.0, "good": "up", "label": "Make out loot from further off", "unit": " m", "fmt": "%+.1f"},
	"record_range_add":    {"kind": "add", "min": 0.0, "max": 4.0, "good": "up", "label": "Notice documents from further off", "unit": " m"},
	"discover_range_mult": {"kind": "mult", "min": 0.6, "max": 2.0, "good": "up", "label": "Range you notice hidden caches"},
	"discover_standing":   {"kind": "max", "good": "up", "label": "Notice hidden caches standing up"},
	"dark_exposure":       {"kind": "max", "max": 1.4, "good": "up", "label": "See better in low light"},
	"far_blur":            {"kind": "max", "good": "down", "label": "Distance is blurred"},
	"glare":               {"kind": "max", "good": "down", "label": "Daylight glare"},
	"tunnel":              {"kind": "max", "good": "down", "label": "Darkened edges of view"},
	"distractible":        {"kind": "max", "good": "down", "label": "Loud noises set your work back"},
	# Weapons
	"reload_time_mult":    {"kind": "mult", "min": 0.65, "max": 1.3, "good": "down", "label": "Reload time"},
	"ads_time_mult":       {"kind": "mult", "min": 0.7, "max": 1.3, "good": "down", "label": "Time to aim"},
	"draw_time_mult":      {"kind": "mult", "min": 0.6, "max": 1.3, "good": "down", "label": "Time to ready a weapon"},
	"clear_time_mult":     {"kind": "mult", "min": 0.5, "max": 1.3, "good": "down", "label": "Time to clear a stoppage"},
	"recoil_recover_mult": {"kind": "mult", "min": 0.8, "max": 1.6, "good": "up", "label": "Recoil recovery"},
	"bloom_mult":          {"kind": "mult", "min": 0.6, "max": 1.2, "good": "down", "label": "Spread from rapid fire"},
	"sway_mult":           {"kind": "mult", "min": 0.6, "max": 1.7, "good": "down", "label": "Weapon sway"},
	"exhausted_sway_mult": {"kind": "mult", "min": 0.4, "max": 1.2, "good": "down", "label": "Sway when exhausted"},
	"flinch_mult":         {"kind": "mult", "min": 0.6, "max": 1.3, "good": "down", "label": "Flinch when hit"},
	"diagnose":            {"kind": "max", "good": "up", "label": "Read a weapon's exact condition"},
	"clear_saves_round":   {"kind": "max", "good": "up", "label": "Clear stoppages without losing the round"},
	# Close quarters
	"melee_stamina_mult":  {"kind": "mult", "min": 0.55, "max": 1.3, "good": "down", "label": "Strike stamina cost"},
	"melee_cooldown_mult": {"kind": "mult", "min": 0.75, "max": 1.3, "good": "down", "label": "Time between strikes"},
	"melee_shove_mult":    {"kind": "mult", "min": 0.8, "max": 1.5, "good": "up", "label": "Shove"},
	"melee_stagger":       {"kind": "max", "max": 15.0, "good": "up", "label": "Strikes unbalance the target"},
	"counter_window":      {"kind": "max", "max": 2.5, "good": "up", "label": "Instant strike after being hit, within", "unit": " s", "fmt": "%.1f"},
	"grapple":             {"kind": "max", "good": "up", "label": "Break a light infected's attack"},
	# Scavenging
	"search_time_mult":    {"kind": "mult", "min": 0.5, "max": 1.3, "good": "down", "label": "Search time"},
	"search_noise_mult":   {"kind": "mult", "min": 0.45, "max": 1.3, "good": "down", "label": "Search noise"},
	"search_hint":         {"kind": "max", "max": 2.0, "good": "up", "label": "Judge a container before opening it"},
	"force_time_mult":     {"kind": "mult", "min": 0.4, "max": 1.2, "good": "down", "label": "Time to force a lock"},
	"force_noise_mult":    {"kind": "mult", "min": 0.4, "max": 1.2, "good": "down", "label": "Noise of forcing a lock"},
	"lockpick":            {"kind": "max", "good": "up", "label": "Open locks quickly and quietly"},
	"secure_time_mult":    {"kind": "mult", "min": 0.5, "max": 1.2, "good": "down", "label": "Time to work through secure storage"},
	"medtac_time_mult":    {"kind": "mult", "min": 0.5, "max": 1.2, "good": "down", "label": "Time to work through MedTac storage"},
	"lift_time_mult":      {"kind": "mult", "min": 0.4, "max": 1.2, "good": "down", "label": "Time to lift bulky salvage"},
	"appraise":            {"kind": "max", "max": 2.0, "good": "up", "label": "Price items where they lie"},
	# Survival
	"regulation_mult":     {"kind": "mult", "min": 0.9, "max": 1.15, "good": "up", "label": "Temperature regulation"},
	"cold_tolerance_c":    {"kind": "add", "min": -0.5, "max": 0.5, "good": "up", "label": "Cold tolerance", "unit": " °C", "fmt": "%+.2f"},
	"heat_tolerance_c":    {"kind": "add", "min": -0.5, "max": 0.4, "good": "up", "label": "Heat tolerance", "unit": " °C", "fmt": "%+.2f"},
	"hunger_mult":         {"kind": "mult", "min": 0.75, "max": 1.2, "good": "down", "label": "Hunger"},
	"thirst_mult":         {"kind": "mult", "min": 0.75, "max": 1.2, "good": "down", "label": "Thirst"},
	"need_penalty_mult":   {"kind": "mult", "min": 0.5, "max": 1.2, "good": "down", "label": "Weakness from hunger and thirst"},
	"food_mult":           {"kind": "mult", "min": 0.9, "max": 1.25, "good": "up", "label": "Benefit of food and drink"},
	"wet_mult":            {"kind": "mult", "min": 0.7, "max": 1.2, "good": "down", "label": "How fast clothes soak"},
	"dry_mult":            {"kind": "mult", "min": 0.8, "max": 1.6, "good": "up", "label": "How fast clothes dry"},
	# Maintenance and engineering
	"service_time_mult":   {"kind": "mult", "min": 0.5, "max": 1.3, "good": "down", "label": "Weapon service time"},
	"service_save":        {"kind": "add", "min": 0.0, "max": 0.5, "good": "up", "label": "Maintenance supplies saved", "pct": true},
	"foul_mult":           {"kind": "mult", "min": 0.6, "max": 1.2, "good": "down", "label": "Weapon fouling"},
	"lube_wear_mult":      {"kind": "mult", "min": 0.6, "max": 1.2, "good": "down", "label": "Lubricant wear"},
	"clean_strip_mult":    {"kind": "mult", "min": 0.1, "max": 1.0, "good": "down", "label": "Lubricant stripped by cleaning"},
	"armor_wear_mult":     {"kind": "mult", "min": 0.75, "max": 1.2, "good": "down", "label": "Armor wear"},
	"machine_time_mult":   {"kind": "mult", "min": 0.4, "max": 1.3, "good": "down", "label": "Time to work machinery"},
	"machine_noise_mult":  {"kind": "mult", "min": 0.6, "max": 1.2, "good": "down", "label": "Noise of starting machinery"},
	"running_noise_mult":  {"kind": "mult", "min": 0.6, "max": 1.0, "good": "down", "label": "Noise of machines you start"},
	"fuel_mult":           {"kind": "mult", "min": 0.6, "max": 1.0, "good": "down", "label": "Fuel burned by machines you start"},
	"machine_insight":     {"kind": "max", "good": "up", "label": "Read a machine's fuel and power"},
	"jury_rig":            {"kind": "max", "good": "up", "label": "Jury-rig electrical equipment"},
	# Medicine
	"treat_time_mult":     {"kind": "mult", "min": 0.55, "max": 1.3, "good": "down", "label": "Treatment time"},
	"limb_treat_mult":     {"kind": "mult", "min": 0.8, "max": 1.5, "good": "up", "label": "Limb treatment"},
	"med_save":            {"kind": "add", "min": 0.0, "max": 0.45, "good": "up", "label": "Medical supplies saved", "pct": true},
	"heal_rate_mult":      {"kind": "mult", "min": 0.8, "max": 1.5, "good": "up", "label": "How soon treatment works"},
	"interrupt_resist":    {"kind": "max", "max": 14.0, "good": "up", "label": "Harder to interrupt while using an item"},
	"stabilize":           {"kind": "max", "max": 0.85, "good": "up", "label": "Bleed slower while treating"},
	"injury_insight":      {"kind": "max", "max": 2.0, "good": "up", "label": "Judge injuries precisely"},
	"injury_feel_mult":    {"kind": "mult", "min": 0.65, "max": 1.3, "good": "down", "label": "How much injuries hamper you"},
	"low_health_slow_mult": {"kind": "mult", "min": 0.4, "max": 1.2, "good": "down", "label": "Slowdown when badly hurt"},
	"cough_warning_add":   {"kind": "add", "min": 0.0, "max": 4.0, "good": "up", "label": "Warning before a coughing fit", "unit": " s"},
	# Biology
	"harvest_time_mult":   {"kind": "mult", "min": 0.5, "max": 1.3, "good": "down", "label": "Harvest time"},
	"harvest_chance_add":  {"kind": "add", "min": 0.0, "max": 0.2, "good": "up", "label": "Harvest success", "pct": true},
	"rare_loot_mult":      {"kind": "mult", "min": 0.3333333333, "max": 5.0, "good": "up", "label": "Rare loot weight"},
	"headshot_chance_add": {"kind": "add", "min": 0.0, "max": 0.1, "good": "up", "label": "Bonus headshot chance", "pct": true},
	"no_damage_chance_add":{"kind": "add", "min": 0.0, "max": 0.1, "good": "down", "label": "Chance for a shot to do no damage", "pct": true},
	"analysis_mult":       {"kind": "mult", "min": 0.8, "max": 1.75, "good": "up", "label": "Learning from specimens"},
	"analysis_save":       {"kind": "max", "max": 0.5, "good": "up", "label": "Specimens left intact by analysis", "pct": true},
	"specimen_insight":    {"kind": "max", "good": "up", "label": "Identify what a corpse will yield"},
	"infected_insight":    {"kind": "max", "max": 2.0, "good": "up", "label": "Read an infected you can see"},
	"helix_insight":       {"kind": "max", "good": "up", "label": "Detailed HELIX readout"},
	# Learning
	"read_rate":           {"kind": "mult", "min": 0.5, "max": 2.0, "good": "up", "label": "Reading speed"},
}

## Situations an effect block may be limited to ("when"). The raid tracker sets them.
const CONDITIONS := {
	"dusk": "at dusk",
	"glare": "outdoors in daylight",
	"light_load": "while lightly loaded",
	"crouched": "while low",
	"under_pressure": "while hurt or hunted",
	"specialty": "with your chosen firearm",
}

static func is_known(key: String) -> bool:
	return KEYS.has(key)

static func default_value(key: String) -> float:
	return 1.0 if KEYS.get(key, {}).get("kind", "add") == "mult" else 0.0

static func clamp_value(key: String, v: float) -> float:
	var meta: Dictionary = KEYS.get(key, {})
	if meta.has("min"):
		v = maxf(v, float(meta.min))
	if meta.has("max"):
		v = minf(v, float(meta.max))
	return v

## Combines one key over {source_type: [effect dictionaries]}.
static func combine(sources: Dictionary, key: String) -> float:
	var kind: String = KEYS.get(key, {}).get("kind", "add")
	var v := default_value(key)
	for type in sources:
		var bonus := 0.0
		for fx: Dictionary in sources[type]:
			if not fx.has(key):
				continue
			var x := float(fx[key])
			match kind:
				"mult": bonus += x - 1.0
				"add": v += x
				"max": v = maxf(v, x)
		if kind == "mult":
			v *= maxf(0.05, 1.0 + bonus)
	return clamp_value(key, v)

static func is_benefit(key: String, value: float) -> bool:
	var base := default_value(key)
	return value > base if KEYS.get(key, {}).get("good", "up") == "up" else value < base

## Readable lines for an effect block: [{text, good}], benefits first. `when` adds its condition.
static func describe(effects: Dictionary, when := "") -> Array:
	var good := []
	var bad := []
	for key in effects:
		if not KEYS.has(key):
			continue
		var meta: Dictionary = KEYS[key]
		var v := float(effects[key])
		var text: String = meta.label
		if meta.get("pct", false):
			text += " %d%%" % int(round(v * 100.0))
		elif meta.kind == "mult":
			text += " %+d%%" % int(round((v - 1.0) * 100.0))
		elif meta.has("unit"):
			text += " %s%s" % [String(meta.get("fmt", "%+d" if meta.kind == "add" else "%d")) % (v if meta.has("fmt") else int(v)), meta.unit]
		if when != "":
			text += " " + String(CONDITIONS.get(when, ""))
		# A "max" key is a capability: its presence is good or bad as labelled.
		var ok: bool = (meta.good == "up") if meta.kind == "max" else is_benefit(key, v)
		(good if ok else bad).append({"text": text, "good": ok})
	return good + bad
