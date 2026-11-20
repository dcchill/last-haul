class_name RecordNote
extends Node3D
## A discoverable record (document, terminal, diary). Reading it notes the knowledge;
## the discovery becomes permanent only if the player extracts.

const RECORDS := {
	"stalker_research": {
		"title": "Specimen Observation Log — Cohort S",
		"body": "Day 19. Cohort S subjects have stopped using their eyes. The auditory membranes have tripled in surface area, and they now track staff by footfall through two walls.\n\nThe gland at the base of each membrane secretes something new. Dr. Ilves thinks we can induce the same sensitivity in host patients with a graft and a controlled immune response. The cost is overstimulation. Loud noise is agony for them, and it would be for us.\n\nFull protocol filed under BIO-SENS-04.",
		"unlock": "Biolab: Enhanced Sensory Perception research (needs a Stalker Auditory Gland)",
	},
	"ex7_notes": {
		"title": "Pharmacy Memo — EX-7 Allocation",
		"body": "Do NOT dispense EX-7 to evacuees. It is not a cure. It redirects the pathogen instead of suppressing it. Patients stabilize, then change.\n\nWhatever stock remains is locked in the lab cold store. If you are reading this after the evacuation, the formula is on the attached card. Someone out there may want to make it.\n— M. Varga, Pharm.",
		"unlock": "Settlement medic can now stock EX-7 Experimental Serum",
	},
	"substation_manual": {
		"title": "Depot Notice — Freight Lift Power",
		"body": "The freight lift runs on the east substation. If the relay blows again, there are spare relay fuses in the depot maintenance cabinets. Swap it at the switchgear. It is LOUD when it spins up, so clear the yard first.",
		"unlock": "Map: substation and freight lift procedure marked for future raids",
	},
	"survivor_diary": {
		"title": "Diary, Found Under a Cot",
		"body": "We cut through the west fence behind the camp. Mara says the patrols stopped coming weeks ago. We keep the gap covered with a tarp so they don't hear the wind through it. If you found this, the breach is still there. Go quietly. They come when you're loud.",
		"unlock": "Intel: the west fence breach will be known in future raids",
	},
	"intake_log": {
		"title": "Clinic 4 Intake Board",
		"body": "Line A (asymptomatic): proceed to checkpoint.\nLine B (febrile): hold for screening.\nLine C: DO NOT RELEASE.\n\nSomeone has crossed out every name in Line C and written 'they all went upstairs.'",
		"unlock": "",
	},
}

var record_id := ""
var read := false

func get_prompt(_p) -> String:
	var r: Dictionary = RECORDS.get(record_id, {})
	return ("Read: " if not read else "Re-read: ") + String(r.get("title", "document"))

func interact(_p) -> void:
	read = true
	if Game.raid:
		Game.raid.show_record(record_id)
