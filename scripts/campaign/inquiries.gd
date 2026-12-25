extends RefCounted
## Proposed assignments built on the five chains and seven alternatives in
## Documentation/Lore/ONE_NATION.md. Outcomes belong to this survivor.
const Orders := preload("res://scripts/campaign/orders.gd")
# Separate from command business. Compare only copies the survivor actually
# holds. Answers describe what the recipient can know from the letter.
static var LETTERS: Dictionary = Orders.Catalog.LETTER_DATA

static func letters(p) -> Array:
	return LETTERS.keys().filter(func(id): return LETTERS[id].records.all(func(key): return key in p.tablet.evidence))

static var CASES: Dictionary = Orders.Catalog.CASE_DATA
# Two fresh journeys after committing to an operation. Neither an existing
# field copy nor a historic extraction can substitute for this escort work.
static var FINALS: Dictionary = Orders.Catalog.ENDING_DATA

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
	if c.get("operation_jobs",[]).size() == 2:
		return c.operation_jobs[c.stage]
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
		if jobs.size()!=2 or not jobs.all(func(job): return Orders.eligible(job)) or Orders.spec(Orders.WORK[jobs[0]])[0]==Orders.spec(Orders.WORK[jobs[1]])[0]:
			errors.append(id)
	return errors
