extends RefCounted
## Proposed assignments built on the five chains and seven alternatives in
## Documentation/Lore/ONE_NATION.md. Outcomes belong to this survivor.
const Orders := preload("res://scripts/campaign/orders.gd")
# Separate from command business. Compare only copies the survivor actually
# holds. Answers describe what the recipient can know from the letter.
const LETTERS := {
	"coat":{"records":["qw_mercy_mail","qw_haven_coat"],"title":"The gray coat","to":"Mercy Springs",
		"body":"Somebody at Haven wrote your street on a sheet for a girl looking for a gray coat. She knew the address. I can’t tell you where she went after that.",
		"reply":"I took the coat down to wash it. The string’s still there. Thank you for telling me exactly what you know."},
	"sal":{"records":["qw_egrets","qw_shore"],"title":"The count card","to":"The visitor desk",
		"body":"The cards at the model were for counting birds. The numbers beside the names at the marina were life jacket sizes. Sal asked people to stop posting that list.",
		"reply":"Took it down this morning. There’s a drawing on the back of the card. A big white bird with one leg."},
	"glove":{"records":["qw_quarry_glove","qw_glove"],"title":"Split at the thumb","to":"Blackrock Quarry",
		"body":"The powerhouse got a bearing slip wrapped in a torn leather glove. They’d like to thank the packer. Was it yours?",
		"reply":"Could be. Ask them if there’s a little brass snap on the wrist. I’ve still got the left."},
	"jars":{"records":["qw_mittens","qw_ribbon"],"title":"Return the empties","to":"The farm kitchen",
		"body":"Your old notice at intake still sends June to the diner. Can I leave directions to the farm beside it?",
		"reply":"Leave a blue ribbon. Anyone who knows what it means can ask at the counter. I still work mornings."}
}

static func letters(p) -> Array:
	return LETTERS.keys().filter(func(id): return LETTERS[id].records.all(func(key): return key in p.tablet.evidence))

const CASES := {
	"signal": {
		"title":"Further Instructions",
		"lead":"The watch keeps getting the same order. Check the receiver notes in bunker Operations. Compare the duty copy at Ellis AFB with the visitor desk at EDEN.",
		"records":["qw_splice","qw_last","qw_ellis_orders","qw_tour_card"],
		"sites":["bl_ellis","visitor"],
		"finding":"The chair scrapes at the same place on three recordings. The two local orders make room for water and stretchers. Neither one mentions a new transmission.",
		"choices":[["East","Keep the watch on local orders","East accepts local signatures. The western freight desk holds the next load for review."],["West","Require a signed dispatch","West clears the freight docket. The coast will have to wait for a countersignature."]]
	},
	"lifeline": {
		"title":"Broken Lifeline",
		"lead":"The garage has a slip for pump seals. Follow the allotment to the cable office and check the service account at the Whiteout powerhouse. Mercy Springs kept a driver’s copy.",
		"records":["qw_gaskets","qw_blankets","qw_pump","qw_mercy_driver"],
		"sites":["plant","bl_mercy"],
		"finding":"There’s room for one more pallet. The pump crew can use the bearings today. The families on the driver’s list still need bedding.",
		"choices":[["Central","Send bedding to the families","Central takes the pallet at Mercy. The mountain crew keeps the old bearings another shift."],["West","Send bearings up the cable","The pump crew gets its parts. Central has to cover the shelter run."]]
	},
	"property": {
		"title":"American Property",
		"lead":"Read the release list at EDEN headquarters. Compare the winter receipt with the claim on the C02 receiver at Whiteout. Keep the original names off the wire.",
		"records":["qw_seizure","qw_receipt","qw_ledger"],
		"sites":["headquarters","research"],
		"finding":"The seal was good. The interviews were held back before the case ever left the mountain. One claimant still has the old number.",
		"choices":[["West","Seal the claim with Western custody","West assigns an escort. Eastern investigators lose the use of the truck."],["East","Release the index to investigators","East gets the numbers, without the interviews. West holds its next transfer."]]
	},
	"human": {
		"title":"The Human Question",
		"lead":"Check the medical objection at EDEN headquarters against the C02 interview instructions. Find out how the ward at Camp Haven paired people with their files.",
		"records":["qw_divergence","qw_c02","qw_haven_tags"],
		"sites":["bl_haven","headquarters"],
		"finding":"A man can fold his sheets and forget his daughter’s face. The charts count the work he can do. The ward kept the only copy of his name.",
		"choices":[["Central","Keep the names with the ward","Central agrees to direct inquiries to the ward. Eastern intake will have to send a runner."],["East","Request individual screening","East sets aside an intake team. Central pulls a driver off the relief run."]]
	}
}
# Two fresh journeys after committing to an operation. Neither an existing
# field copy nor a historic extraction can substitute for this escort work.
const FINALS := {
	"restore":{"title":"A Nation Restored", "need":["East","Central","West"],"jobs":["quiet","power"],"brief":"Prove a quiet passage on the coast. Restore the line before the joint movement.", "after":"Rowan and Harlow have accepted a joint dispatch under Reyes. All three commands share relief traffic.", "support":["East","Central","West"]},
	"transfer":{"title":"A New Generation", "need":["Central","West"],"jobs":["lab","coach"],"brief":"Separate the interviews from the charts, then cover the ambulance handover for Central.", "after":"The next order came from Reyes. The old command stamps are still in the drawer. Central signs for all three now.", "support":["Central","West"]},
	"east":{"title":"Old Glory", "need":["East"],"jobs":["lab","clinic"],"brief":"Secure the disputed paperwork, then keep the coastal intake operating for Rowan.", "after":"Rowan’s containment orders now cover the western stations. Half the drivers on the old sheet have yet to report.", "support":["East"]},
	"west":{"title":"Continuity", "need":["West"],"jobs":["power","bearings"],"brief":"Restore metering in the desert and service the lower line under Harlow’s custody.", "after":"Harlow controls the relay schedule. The first open channel went to the mountain. The coast is waiting for a slot.", "support":["West"]},
	"peace":{"title":"A Fragile Peace", "need":["East","West"],"jobs":["boats","strip"],"brief":"Trace a civilian crossing. Secure the transport seals for a limited exchange.", "after":"The crossing opened at first light. The guards still change at the line. Each side signs its own book.", "support":["East","West"]},
	"fracture":{"title":"The Second Fracture", "need":["Central"],"jobs":["coach","quiet"],"brief":"Pull the ambulance detail out. Check a route for the last families before breaking off negotiations.", "after":"The talks broke down. Both commands pulled their trucks. Central is moving families in pairs when it can.", "support":[]},
	"free":{"title":"Beyond the Flag", "need":[],"jobs":["pay","clinic"],"brief":"Clear the civilian payroll and supply the intake crew before turning in your papers.", "after":"Your name’s off the duty roll. The clinic kept your number. They’ll call you directly for the next run.", "support":["Central"]}
}

static func known(p, id: String) -> bool:
	return id=="signal" or CASES[id].records.any(func(key): return key in p.tablet.evidence) or p.career.decisions.has("signal")

static func ready(p, id: String) -> bool:
	var entry: Dictionary = CASES[id]
	return entry.records.all(func(key): return key in p.tablet.evidence) and entry.sites.all(func(site): return p.career.surveys.has(site))

static func missing(p, id: String) -> String:
	var entry: Dictionary = CASES[id]
	var stops := []
	for site: String in entry.sites:
		if not p.career.surveys.has(site):
			stops.append(Orders.SITES[site][1])
	var count: int = entry.records.filter(func(key): return key in p.tablet.evidence).size()
	var note := "%d of %d records copied." % [count,entry.records.size()]
	if not stops.is_empty():
		note += " Inspect and extract from " + " and ".join(stops) + ". Separate trips count."
	return note

static func blocker(c: Dictionary, id: String) -> String:
	if not FINALS.has(id) or c.ending!="" or c.operation!="":
		return "Another decision is on file."
	if c.decisions.size()!=CASES.size() or c.jobs<3:
		return "File all four inquiries and finish three dispatches."
	if id in ["restore","transfer"] and not c.private_report and c.standing.Central<30:
		return "Earn Central’s trust through relief work, or send a private field report to Reyes."
	if id in ["restore","transfer","peace"]:
		if c.standing.JCC<10:
			return "The general register needs to list you as Respected. Check Intel for outstanding reports."
		for zone in Orders.ZONES:
			if int(c.regions.get(zone,{}).get("known",0))>=2:
				return "Freight is running short in "+Raid.zone_short_name(zone)+". Bring back a dispatch or make quiet returns there."
	var marks: Array = c.decisions.values()
	if id=="east" and "East" not in marks or id=="west" and "West" not in marks:
		return "The command needs a favorable case ruling."
	if id=="fracture" and ("East" not in marks or "West" not in marks):
		return "The two commands have no competing rulings."
	for region: String in FINALS[id].need:
		if int(c.standing[region]) < (20 if id in ["restore","transfer"] else 10):
			return "Earn more trust with "+region+" through dispatches."
	return ""

static func current(c: Dictionary) -> Dictionary:
	if c.operation=="" or c.stage>=2:
		return {}
	return Orders.WORK[FINALS[c.operation].jobs[c.stage]]

static func problems() -> Array:
	var errors := []
	for id in LETTERS:
		for key in LETTERS[id].records:
			if Orders.Evidence.record(key).is_empty():
				errors.append(key)
	for id in CASES:
		for key in CASES[id].records:
			if Orders.Evidence.record(key).is_empty():
				errors.append(key)
		for site in CASES[id].sites:
			if not Orders.SITES.has(site):
				errors.append(site)
	for id in FINALS:
		var jobs: Array = FINALS[id].jobs
		if jobs.size()!=2 or not jobs.all(func(job): return Orders.eligible(job)) or Orders.SITES[Orders.WORK[jobs[0]].site][0]==Orders.SITES[Orders.WORK[jobs[1]].site][0]:
			errors.append(id)
	return errors
