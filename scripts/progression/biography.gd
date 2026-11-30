class_name Biography
extends RefCounted
## Short survivor biographies from authored fragments. They describe only the survivor's own
## job, habits and health: no named people, places or events, so no new world history.
## The same background and traits always give the same text.

const PROFESSIONAL := {
	"gunsmith": "They kept their own guns, and other people's, in working order.",
	"combat_trained": "They were taught to shoot by someone who meant it.",
	"field_medic": "They have put a tourniquet on a stranger before.",
	"mechanically_inclined": "They take things apart to see why they stopped.",
	"electrician": "A dead panel has never bothered them.",
	"locksmith": "A locked door is mostly a question of patience.",
	"hunter": "They can sit still for longer than most people can stay awake.",
	"survivalist": "They had a pack ready long before anyone needed one.",
	"scavenger": "They have always been good at finding what other people missed.",
	"researcher": "They label everything.",
	"construction_experience": "They look at a wall and see where it would come down.",
	"former_security": "They still count the exits in every room.",
}
const PSYCHOLOGICAL := {
	"disciplined": "Under pressure they get quieter, not louder.",
	"observant": "Very little gets past them.",
	"resourceful": "They have never thrown away anything that might be useful.",
}
const LIFESTYLE := {
	"night_owl": "They were always more awake after dark.",
	"pack_rat": "Everything they own has a place in the pack.",
	"minimalist": "They carry what they need and nothing else.",
	"fast_reader": "They will read anything, quickly.",
	"slow_reader": "They read slowly and remember it.",
}
const MEDICAL := {
	"medtac_insider": "They have handled MedTac equipment before, and would rather not say where.",
	"previous_patient": "They were a patient once, for longer than they were told to expect.",
	"experimental_subject": "There are weeks they can't account for, and marks they can.",
	"old_injury": "Their {region} never healed properly.",
	"high_pain_threshold": "They tend to notice they are hurt after everyone else does.",
	"medical_knowledge": "They studied medicine, though not for as long as they meant to.",
	"athletic": "They used to run, before it was necessary.",
	"frail": "They were never strong.",
	"tremors": "Their hands shake, and always have.",
	"hard_of_hearing": "They miss things that are said quietly.",
	"poor_eyesight": "They lost their glasses early on.",
}
const SECTIONS := [PROFESSIONAL, PSYCHOLOGICAL, LIFESTYLE, MEDICAL]
const PER_SECTION := 1

static func generate(background: String, traits: Array, params: Dictionary = {}) -> String:
	if background == "" and traits.is_empty():
		return ""
	var parts: Array = []
	var d := BackgroundDB.entry(background)
	if d.is_empty():
		parts.append("Nothing is on file about what they did before.")
	else:
		var n := String(d.name)
		parts.append("%s %s. They %s." % ["An" if n.substr(0, 1).to_lower() in "aeiou" else "A", n.to_lower().replace("medtac", "MedTac"), d.bio])
	for section: Dictionary in SECTIONS:
		var used := 0
		for id in traits:
			if section.has(id) and used < PER_SECTION:
				var text: String = section[id]
				var region: String = LimbInjuries.LABEL.get(String(params.get(id, "")), "body")
				parts.append(text.replace("{region}", region.to_lower()))
				used += 1
	return " ".join(parts)
