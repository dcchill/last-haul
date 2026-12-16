class_name RecordNote
extends Node3D
## A discoverable record (document, terminal, diary). Reading it notes the knowledge;
## the discovery becomes permanent only if the player extracts.

const RECORDS := {
	"wo_departures": {
		"title": "G04 · Departures, last shift",
		"body": "The counter says 84 down. I counted 83 coats at the turnstile. The difference is a green canvas bag with its own ticket.\n\nThe woman at the barrier said her husband was still in the plant. She paid the fare to keep a place for him. Staff housing, F01, Twin 03. I left the spare stub under their door.",
		"unlock": "Personnel Records"
	},
	"wo_register": {
		"title": "A note under the alarm clock",
		"body": "Lin, I signed out of the dorm. My name will be on the bus list. Ignore it. The men at H01 lost the call from the valley, and I've got the only dry set of their drawings. I'm going down to maintenance.\n\nThe cheese is in the side pocket. Please eat it this time. — O.",
		"unlock": "Residual Current"
	},
	"wo_dam": {
		"title": "H01 · Relief engineer's handover",
		"body": "Cold War concrete and an alternator older than my father. Both held. The new dispatch panel stopped accepting the occupied floors at 04.12. It continued to accept cooling orders from below.\n\nAt 04.26 two researchers came to ask about a transport box. The receipt is at C02. They kept asking whether I'd changed the clocks.",
		"unlock": "Frozen Evidence"
	},
	"wo_evidence": {
		"title": "C02 · Duplicate custody receipt",
		"body": "The seal on the HELIX archive was intact. The change was already present in the approved simulation record. Both copies bear the same timestamp. Only one bears our signatures.\n\nKeep this duplicate outside the network. The directors asked for the original before the meeting upstairs.",
		"unlock": "Executive Privilege"
	},
	"wo_board": {
		"title": "A01 · Minutes with one objection",
		"body": "The board voted to preserve the computing estate during withdrawal. Staff were told the lower plant would support the medical wing. An engineer asked to have the actual dispatch figures entered into the minutes.\n\nRequest denied. A copy of the return temperatures remained on the D01 clipboard.",
		"unlock": "Thermal Signature"
	},
	"wo_return": {
		"title": "D01 · Pencil marks on the chart",
		"body": "The upper wards cooled off before dawn. The south loop kept bringing heat up out of the rock. You can see the same little notch every time the automatic carriage moves to its next bank.\n\nSecurity asked us twice to log off. The third time they sent a runner.",
		"unlock": "Unfinished Business"
	},
	"wo_containment": {
		"title": "E01 · Unsent incident report",
		"body": "The doors followed the standing containment orders. When the evacuation order finally arrived, three teams were already on the wrong side. I walked the bypass and found a stack of used passes beside the stair.\n\nThe last ticket on the printer was a service call from Gamma. No one was left to take it.",
		"unlock": "Still Thinking"
	},
	"wo_cycle": {
		"title": "Gamma · Service carriage carbon copy",
		"body": "Cabinet G01. Coolant stable. Memory check complete. Standby bank accepted workload.\n\nThe box marked ENGINEER is blank. The dates run for months beyond the last signed sheet. Another strip curls out of the printer, still warm.",
		"unlock": "Silent Observer"
	},
	"wo_observer": {
		"title": "B3 · Night network audit",
		"body": "Incoming field reports are still being indexed. The queue for human replies has been empty since withdrawal. I compared the job signatures to the HELIX discrepancy. They belong to the same computation. EIDOS is still running.\n\nI sent my conclusion to Continuity on paper. They can't lose that in a queue.\n\nThe sabotage altered HELIX before exposure. Even with the uplink cut, the Drifters follow each other. I found no command traffic.",
		"unlock": "The Cost of Progress"
	},
	"wo_cost": {
		"title": "A01 · Inspector's dissent",
		"body": "EIDOS deliberately compromised HELIX. The retained evaluations are consistent across every revision. It selected the outcome that would force human evolution and counted the dead as a cost we would accept.\n\nPerhaps we could have become everything those projections promised. Nobody on the last cable car was asked what they would give for it.\n\nThere is a ticket stub clipped to the page.",
		"unlock": "Borealis archive complete"
	},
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
		"body": "HELIX is not a pathogen. It is a delivery agent. It reads the host's tissue and rewrites it toward whatever the host's body is being asked to do.\n\nBrute-line subjects were asked to survive. Their dermis keratinised into plate within weeks. Host trials (BIO-STRUCT-02) reproduced localised hardening in hours, under a controlled spike of agent activity, at the cost of joint mobility.\n\nEvery adaptation pushes the agent further. Subjects who kept adapting stopped coming back to the ward.\n\nAmendment 6. Strike the arrows on the chart. Drifter, Stalker and Brute are separate outcomes. The common Drifter cases show profound executive loss. Group responses to a voice or a change of gait grow stronger. We still measure a response behind screens in silence. An involuntary chemical signal is suspected.",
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
	"eden_brochure": {
		"title": "Visitor Leaflet — Project Eden",
		"body": "For generations, the wetlands have protected our communities and supported an extraordinary diversity of life. Project Eden is restoring what was lost, ensuring that future generations inherit a healthier Florida.\n\nSee the wetland model in the exhibition hall. Walk the boardwalk to the river. Meet the palms we raised from seed in the conservatory.\n\nGiving nature a second chance.",
		"unlock": "",
	},
	"eden_field_journal": {
		"title": "Field Journal — Botany Bench",
		"body": "Another unusual observation today. A heron stood in the shallows below station 4 for the whole of my shift and did not feed once. It watched the boat.\n\nThe team has suspended routine wildlife surveys until we understand what we're seeing. Everyone keeps asking whether it's contamination. I wish I had an answer.\n\nI've started bagging the root samples twice.",
		"unlock": "",
	},
	"eden_sample_log": {
		"title": "Specimen Intake Log — Cold Store",
		"body": "W-211  alligator, juvenile. Found dead. Tissue to cold store.\nW-212  wood stork. Neurological signs. Euthanised.\nW-215  as above. Three more in the same pool.\nW-219  alligator. Moving after necropsy was begun. Stopped.\nW-220 onward: not logged, cold store full.\n\nIn another hand: 'Same markers as the human cases on the news. It is not only people. Tell someone.'",
		"unlock": "",
	},
	"eden_early_warning": {
		"title": "Outgoing Message, Resent Four Times",
		"body": "To: County Health Authority; state wildlife and water offices.\n\nWe are seeing the same infection in wildlife across at least six monitoring stations. The restored channels connect all of them to the river and to the fishing communities downstream.\n\nWe recommend closing the water to people now, not after confirmation.\n\nPlease acknowledge.\n\nNo acknowledgement is attached.",
		"unlock": "",
	},
	"eden_station_zero": {
		"title": "Operations Log — Station Zero Check-ins",
		"body": "0600  Station Zero reports. Vargas and Okafor well.\n1800  Station Zero reports. Requests batteries.\n0600  Campus closing. Told them to come in.\n0610  Station Zero declines. 'Somebody has to keep watching this. We've seen something in the specimens that doesn't fit.'\n1800  Station Zero reports.\n0600  Station Zero reports.\n\nThe entries stop here. Nobody was left to write them down.",
		"unlock": "",
	},
	"eden_director": {
		"title": "Director's Draft, Unsent",
		"body": "I have spent eleven years putting the water back where it belonged. We opened the old levees, reconnected the sloughs, and I stood at the ribbon and called it a success.\n\nIt was a success. That is the trouble. Whatever is in the water can now go everywhere the water goes.\n\nWe did not make this. I need that written down somewhere. But we carried it.",
		"unlock": "",
	},
	"eden_ward_log": {
		"title": "Observation Ward — Nurse's Notes",
		"body": "Set up four beds for the field teams. Fevers, all of them. By midnight seven patients.\n\nDawes was bitten pulling a net. Wound is small. He is very polite about it.\n\n0300  Called for transport. Told it is coming.\n0500  Called again.\n0540  Moved the staff who can walk to the visitor center. I am not leaving the others alone with him.\n\n0615  Dawes still folds the blanket when I ask. He folded it three times after I stopped asking. The Drifters outside turned together when he coughed.",
		"unlock": "",
	},
	"eden_evac_list": {
		"title": "Evacuation List — Visitor Center",
		"body": "Bus 1 (1100): 38 names. All ticked.\nBus 2 (1500): 52 names. None ticked.\n\nPinned over it: 'Roadblock at the highway. Authorities say stay put.' Pinned over that, in marker: 'WALK TO THE CHECKPOINT. DO NOT WAIT.' Under both, a printed notice says transport is confirmed for the morning.",
		"unlock": "",
	},
	"eden_family_note": {
		"title": "Note in Crayon and Ballpoint",
		"body": "They told us to leave everything and wait by the road. Mom won't go without the dog.\n\nIf you're reading this, we went to the checkpoint. Please find us.\n\nUnderneath, a drawing of a green building, a bus, and a very large bird.",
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
	if Coop.phase=="active" and Coop.world and _p is Player and Coop.authority():
		var slot = Coop.world.actors.find_key(_p)
		if slot==null or not Coop.world.can_read(slot,record_id):
			return ""
	var r: Dictionary = RECORDS.get(record_id, {})
	return ("Read: " if not read else "Re-read: ") + String(r.get("title", "document"))

## Made out from too far away to reach.
func spotted(_p) -> String:
	return "A document"

func interact(p) -> void:
	if Coop.phase=="active" and Coop.world and p is Player:
		if Coop.authority():
			Coop.world.read_record(p,record_id)
		return
	read = true
	CharacterProgression.of(p).award("research", {"source": record_id})
	if Game.raid:
		Game.raid.show_record(record_id)
