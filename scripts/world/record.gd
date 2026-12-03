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
		"title": "Campus Power Notice — Helipad Beacon",
		"body": "The helipad beacon and pad lights run off the utility-yard switchgear in the southeast corner of the campus. If the relay blows again, spare relay fuses are kept in the maintenance lockers: hospital loading dock, the office park supply closets, most home garages. Swap it at the switchgear.\n\nIt is LOUD when it spins up, and the beacon is louder. Clear the yard first, and be ready to hold the roof.",
		"unlock": "Map: campus power and helipad procedure marked for future raids",
	},
	"survivor_diary": {
		"title": "Diary, Found Under a Cot",
		"body": "We went out through the storm drain at the west end of the neighborhood, past the fence. The culvert runs under the wire and comes up in the ditch by the old county road. Mara says the patrols stopped coming weeks ago. We keep the grate covered with a tarp so they don't hear the wind through it.\n\nIf you found this, the drain is still open. Go quietly. They come when you're loud.",
		"unlock": "Intel: the west storm drain will be known in future raids",
	},
	"helix_dossier": {
		"title": "CLASSIFIED — HELIX Programme Summary (MedTac BIO-DIV)",
		"body": "HELIX is not a pathogen. It is a delivery agent. It reads the host's tissue and rewrites it toward whatever the host's body is being asked to do.\n\nBrute-line subjects were asked to survive. Their dermis keratinised into plate within weeks. Host trials (BIO-STRUCT-02) reproduced localised hardening in hours, under a controlled spike of agent activity, at the cost of joint mobility.\n\nEvery adaptation pushes the agent further. Subjects who kept adapting stopped coming back to the ward.",
		"unlock": "Biolab: Reinforcement adaptation research (needs a Brute Dermal Plate)",
	},
	"intake_log": {
		"title": "ER Intake Board",
		"body": "Line A (asymptomatic): proceed to checkpoint.\nLine B (febrile): hold for screening.\nLine C: DO NOT RELEASE.\n\nSomeone has crossed out every name in Line C and written 'they all went upstairs.'",
		"unlock": "",
	},
	"quarantine_notice": {
		"title": "Notice of Residential Quarantine — Zone 3",
		"body": "By order of the County Health Authority, residents of Elm Street, Birch Court, Maple Avenue, Oak Street and Cedar Loop are confined to their homes pending screening by MedTac personnel.\n\nDo not approach the fence. Do not attempt to leave by the Boulevard checkpoints. Mark your door with the number of occupants. If anyone in your home needs medical assistance, mark the door with a red X and wait indoors.\n\nAssistance will come.",
		"unlock": "",
	},
	"police_log": {
		"title": "Substation 9 Duty Log",
		"body": "0412  Avenue checkpoint requests backup. Denied, no units.\n0530  Two officers back from the pileup at the Boulevard. Larkin is bitten. Holding him in cell 2 for observation.\n0610  Larkin quiet.\n0655  Larkin not quiet. Cell doors holding.\n0800  MedTac buses leaving by the south barricade. They did not stop for us.\n0900  Armory issued. The roof is ours.\n\nIf anyone finds this: the north checkpoint on the Avenue was still manned yesterday.",
		"unlock": "",
	},
	"eidolon_evac": {
		"title": "EIDOLON FACILITIES NOTICE — Scheduled Evacuation Drill",
		"body": "REMINDER: the quarterly substructure evacuation drill is CANCELLED until further notice. Access to levels below grade remains restricted to badge holders while the B3 incident is reviewed.\n\nUnanswered messages on the office terminals: 'Is it true the test floor is sealed?' 'Who signed the lockdown order?' 'The shuttles left. Why did the shuttles leave?'\n\nHuman error is the greatest weakness in any system. — E. Rourke, Facilities",
		"unlock": "",
	},
	"eidolon_lockdown": {
		"title": "Lockdown Review — Security Operations, Day 3",
		"body": "Automated defences engaged personnel at 04:12, 04:19 and 04:31. Ramp gallery turrets responded correctly to badged-retreat protocol. They responded correctly to everything.\n\nOfficer Reyes tried the manual override eleven times. The system graded each attempt as a breach. The last entry on the review terminal is a single line, typed slowly:\n\n'it is still watching the ramp. do not use the ramp.'",
		"unlock": "",
	},
}

var record_id := ""
var read := false

func get_prompt(_p) -> String:
	var r: Dictionary = RECORDS.get(record_id, {})
	return ("Read: " if not read else "Re-read: ") + String(r.get("title", "document"))

## Made out from too far away to reach.
func spotted(_p) -> String:
	return "A document"

func interact(p) -> void:
	read = true
	CharacterProgression.of(p).award("research", {"source": record_id})
	if Game.raid:
		Game.raid.show_record(record_id)
