extends RefCounted
## Turn a resolved level into named values. Both the full sheet and comparisons
## use these rows, so learning and evolving show only the values that change.
const DESCRIPTION := {
	"overdrive":"Move faster and spend less stamina sprinting and climbing. Fatigue follows.",
	"pounce":"Leap forward to a clear landing spot.",
	"wall_grip":"Hold forward to climb. Release to cling and jump to drop.",
	"hyperawareness":"Hear nearby movement more clearly. Loud noises can disorient you.",
	"nocturnal_adaptation":"See better in the dark. Bright light can overwhelm you.",
	"neural_acceleration":"Reduce penalties to weapon handling.",
	"reinforcement":"Take less damage to the chest and arms, but move more slowly.",
	"bulwark":"Raise your left arm to shield your upper body.",
	"anchoring":"Brace against knockback and falls.",
	"recovery":"Recover health and slow bleeding at the cost of energy and water.",
	"last_stand":"Automatically survive a lethal hit once per raid. Some causes of death bypass it.",
	"pain_suppression":"Reduce pain and flinching. You still take damage.",
	"biological_mimicry":"Stay quiet to make it harder for distant infected to recognize you.",
	"dermal_camouflage":"Blend into shadows with exposed skin.",
	"tendril_lash":"Strike enemies in a wide arc in front of you.",
	"bone_spikes":"Grow forearm blades to deal more melee damage.",
	"corrosive_expulsion":"Spray acid in a short cone to damage enemies and their armor.",
	"seismic_slam":"Slam the ground to hit enemies around you.",
	"tendril_grapple":"Pull yourself up to a reachable ledge.",
	"predator_form":"Move faster and hit harder with melee and mutations. You cannot use guns."
}
const LABELS := {
	"vibration":"Vibration range", "carry_mult":"Carry capacity", "condition_mult":"Condition risk",
	"consumption_mult":"Resource use", "cooldown_mult":"Cooldown time",
	"disorient_mult":"Disorientation", "durability_mult":"Mutation durability",
	"exposure_mult":"Exposure penalties", "fall_mult":"Fall damage",
	"fracture_mult":"Severe limb injury risk", "healing_mult":"Recovery efficiency",
	"injury_mult":"Injury severity", "interaction_mult":"Interaction speed",
	"joint_mult":"Joint injury risk", "offense_mult":"Mutation damage",
	"penalty_mult":"Handling penalties", "pain_mult":"Pain penalties",
	"regional_mult":"Chest and arm damage", "signature_mult":"Drifter recognition",
	"soft_mult":"Soft tissue damage", "stumble_mult":"Stumble risk",
	"superficial_mult":"Superficial injury severity", "tendril_mult":"Tendril cost",
	"biomass_mult":"Offensive mutation cost", "toxin_mult":"Toxin exposure",
	"breath_mult":"Breath hold", "hear_range":"Hearing range",
	"echo_range":"Moving threat outlines", "hear_identify":"Identify heavy threats and voices",
	"overload_range":"Overload radius", "overload_time":"Overload duration",
	"mend":"Minor injury repair", "stop_bleed":"Stop bleeding immediately"
}
const STATS := {
	"reach":["Range"," m"], "arc":["Sweep","°"], "force":["Damage","× unarmed"],
	"count":["Projectiles",""], "ticks":["Corrosion"," s"], "shield":["Shield durability",""],
	"plates":["Plate durability",""], "grab":["Hold time"," s"], "drain":["Energy and water"," each / s"],
	"windup":["Windup"," s"]
}

static func number(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value,roundf(value)) else str(snappedf(value,0.001))

static func effects(values: Dictionary) -> Dictionary:
	var result := {}
	for key in values:
		var meta: Dictionary = HelixEffects.KEYS[key]
		var label: String = LABELS.get(key,meta.label)
		var value := float(values[key])
		if meta.kind=="mult":
			result[label] = "%+d%%" % roundi((value-1)*100)
		elif key=="vibration":
			result[label] = number(value)+" m"
		elif key=="concealment":
			result[label] = "%d%%" % roundi(value*100)
		elif key=="mend":
			result[label] = number(value*100)+"% / s"
		elif meta.kind=="max" and not meta.has("unit"):
			result[label] = "Yes" if value>0 else "No"
		else:
			result[label] = number(value)+str(meta.get("unit",""))
	return result

static func rows(d: Dictionary) -> Dictionary:
	var result := effects(d.effects)
	for key in STATS:
		if d.has(key):
			result[STATS[key][0]] = number(d[key])+STATS[key][1]
	if d.has("repair"):
		result["Injury repair"] = number(d.repair*100)+"% / s"
	if d.has("heal"):
		result["Health restored"] = "%d%% of maximum" % roundi(d.heal*100)
	if d.duration>0:
		result["Duration"] = number(d.duration)+" s"
		result["Cooldown"] = number(d.cooldown)+" s" if d.cooldown>0 else "Once per raid"
		result["Stamina cost"] = number(d.stamina)
		result["Base instability"] = "+"+number(d.instability*(1.1 if d.has("evolved") else 1))
	return result

static func changes(before: Dictionary,after: Dictionary) -> Dictionary:
	var current := rows(before)
	var update := rows(after)
	var delta := {}
	for key in update:
		if current.get(key)==update[key]:
			continue
		delta[key] = current[key]+"  →  "+update[key] if current.has(key) else update[key]
	return delta
