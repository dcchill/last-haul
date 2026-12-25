extends RefCounted
## Applied inside Profile's existing save transaction. There is no campaign
## clock. A new admission, never a menu refresh, advances the local serial.
const Optic := preload("res://scripts/inventory/ar_optic.gd")
const Orders := preload("res://scripts/campaign/orders.gd")
const Story := preload("res://scripts/campaign/inquiries.gd")
const COMMANDS := ["East","Central","West"]
const ROUTES := {"East":"everglades","Central":"badlands","West":"whiteout"}
const MARKET := {"woodlands":0,"badlands":1,"everglades":2}
const EVENT_NOTES := {
	"EV-01":"Aircraft down", "EV-02":"Transport on the road", "EV-03":"Distress call",
	"EV-04":"Drifters on the move", "EV-05":"Supply drop", "EV-06":"Equipment failure",
	"EV-07":"Unusual tracks", "EV-08":"Abandoned camp", "EV-09":"Weather closing in",
	"EV-10":"Open carrier", "EV-11":"Relay traffic interrupted"
}

static func fresh() -> Dictionary:
	return {"schema":1,"last":0,"ticket":"","away":"","command":"","pins":[],"regions":{},"reports":[],"journal":[],
		"jobs":0,"order":"","cooldown":{},"standing":{"East":0,"West":0,"Central":0,"JCC":0},
		"mail":[],"surveys":{},"decisions":{},"operation":"","stage":0,"ending":"","issue_ticket":"",
		"private_report":false,"milestones":{},"completed":{},"order_snapshot":{},"operation_jobs":[],"active_orders":{},"recovered":0,"trips":{},"letters":{}}

static func restore(raw: Variant, serial: int) -> Dictionary:
	var c := fresh()
	if not raw is Dictionary or raw.get("schema")!=1:
		return c
	for key in c:
		var v = raw.get(key)
		if c[key] is int and (v is int or v is float):
			c[key] = maxi(0,int(v))
		elif typeof(v)==typeof(c[key]):
			c[key] = v.duplicate(true) if v is Dictionary or v is Array else v
	c.last = mini(serial,c.last)
	c.stage = mini(2,c.stage)
	for id in c.letters.keys():
		if not Story.LETTERS.has(id) or c.letters[id] not in ["posted","answered"]:
			c.letters.erase(id)
	for name in ["East","West","Central","JCC"]:
		c.standing[name] = clampi(int(c.standing.get(name,0)),-100,100)
	if c.command not in ["East","West"]:
		c.command = ""
	if not Story.FINALS.has(c.ending):
		c.ending = ""
	if c.ending!="" or not Story.FINALS.has(c.operation):
		c.operation = ""
		c.stage = 0
	elif c.stage == 2 and c.issue_ticket == "":
		c.issue_ticket = c.ticket
	for key in c.decisions.keys():
		if not Story.CASES.has(key) or not Story.CASES[key].choices.any(func(choice): return choice[0]==c.decisions[key]):
			c.decisions.erase(key)
	for zone in c.regions.keys():
		var region = c.regions[zone]
		if not Raid.is_zone_active(zone) or not region is Dictionary or not region.get("recent") is Array:
			c.regions.erase(zone)
			continue
		region.pressure = clampi(int(region.get("pressure",0)),0,3)
		if region.has("seen"):
			region.seen = clampi(int(region.seen),0,serial)
			region.known = clampi(int(region.get("known",0)),0,3)
			if not region.get("note") is String:
				region.erase("seen")
		region.recent = region.recent.slice(0,4)
	c.pins = c.pins.filter(func(key): return key is String).slice(0,4)
	c.reports = c.reports.filter(func(row): return row is Dictionary and row.get("text") is String and row.has("raid")).slice(0,24)
	c.journal = c.journal.filter(func(row): return row is Dictionary and row.has_all(["raid","zone","outcome","value"]) and row.zone is String and row.outcome in ["extracted","mia","died"] and (row.value is int or row.value is float)).slice(0,32)
	c.mail = c.mail.filter(func(m): return m is Dictionary and m.has_all(["due","command","change"]) and m.command in COMMANDS).slice(0,12)
	if c.order!="" and not Orders.snapshot_eligible(c.order,Orders.active(c)):
		c.order = ""
		c.order_snapshot = {}
		report(c,serial,"Dispatch closed. The destination is no longer available.")
	for id in c.active_orders.keys():
		var job = c.active_orders[id]
		if not job is Dictionary or not Orders.snapshot_eligible(id,job):
			c.active_orders.erase(id)
			report(c,serial,"Dispatch closed. The destination is no longer available.")
	return c

static func report(c: Dictionary, no: int, text: String) -> void:
	c.reports.push_front({"raid":no,"text":text})
	if c.reports.size()>24:
		c.reports.pop_back()

static func standing(value: int) -> String:
	if value<=-50: return "Hostile"
	if value<0: return "Untrusted"
	if value<10: return "Neutral"
	if value<30: return "Respected"
	if value<65: return "Trusted"
	return "Allied"

## Priority terms affect posted supplies and treatment only. Ordinary stock,
## research access and free recovery remain available after a bad report.
static func priority(c: Dictionary, side: String) -> bool:
	return c.ending!="free" and int(c.standing[side])>=30 and int(c.standing.JCC)>=10 and int(c.regions.get(ROUTES[side],{}).get("known",0))<2

static func credit(c: Dictionary, no: int, command: String, delta: int) -> void:
	c.standing[command] = clampi(int(c.standing[command])+delta,-100,100)
	# A filed report leaves by courier. A missed job sends no adverse report.
	c.mail.append({"due":no+1,"command":command,"change":signi(delta)*maxi(1,absi(delta)/2)})

static func _deliver(c: Dictionary, no: int) -> void:
	for id in c.letters:
		if c.letters[id]=="posted":
			c.letters[id] = "answered"
			report(c,no,"Reply in your journal   /   "+Story.LETTERS[id].title)
	for item in c.mail.duplicate():
		if no>=int(item.due):
			c.standing.JCC = clampi(int(c.standing.JCC)+int(item.change),-100,100)
			c.mail.erase(item)
			report(c,no,"Courier   /   JCC logged the %s return." % item.command)

static func route(p, zone: String, delta: int, public_note := "", publish := true) -> void:
	var c: Dictionary = p.career
	var r: Dictionary = c.regions.get_or_add(zone,{"recent":[],"pressure":0,"revision":0,"jobs":0})
	var old := int(r.pressure)
	r.pressure = clampi(old+delta,0,3)
	if delta!=0:
		r.quiet = 0
	if old!=r.pressure:
		r.revision = int(r.get("revision",0))+1
	if not p.decay.is_empty() and MARKET.has(zone):
		var freight: Dictionary = p.decay.get_or_add("freight",{})
		var k := str(MARKET[zone])
		freight[k] = clampf(float(freight.get(k,0.0)) + delta*0.085,-0.12,0.255)
	if public_note!="":
		r.known = r.pressure
		r.seen = p.raid_counter
		r.note = public_note
		if publish:
			report(c,p.raid_counter,Raid.zone_short_name(zone)+"   /   "+public_note)

static func bulletin(p, zone: String) -> String:
	var r: Dictionary = p.career.regions.get(zone,{})
	if not r.has("seen"):
		return ""
	var age: int = p.raid_counter-int(r.seen)
	var condition: String = ["Open","Delayed","Short supply","Severe shortage"][clampi(int(r.known),0,3)]
	return "%s   /   %s   /   %s\n%s" % [Raid.zone_short_name(zone),condition,"Last report" if age<=1 else "Old report · trip %d"%r.seen,r.note]

static func _events(p, result: Dictionary, zone: String) -> void:
	var c: Dictionary = p.career
	var r: Dictionary = c.regions[zone]
	var seen := {}
	for row: Dictionary in result.get("operations",[]):
		if not EVENT_NOTES.has(row.family) or seen.has(row.serial):
			continue
		seen[row.serial] = true
		if row.result in ["interrupted","aborted","unavailable","landing obstructed","unreachable"]:
			continue
		if row.result=="unresolved" and not row.observed:
			continue
		r.recent.push_front(row.id)
		r.recent = r.recent.slice(0,4)
		if row.result=="unresolved" or (row.family=="EV-01" and row.result not in ["impact","wreck","down","crashed"]):
			continue
		var good: bool = row.result in ["assisted","restored","resumed"]
		var change := -1 if good else (1 if row.family in ["EV-01","EV-03","EV-04","EV-06","EV-09","EV-11"] else 0)
		var note := ""
		if row.observed:
			note = "Field report   /   "+String(EVENT_NOTES[row.family])
			if good:
				note += "   /   "+String(row.result).capitalize()
			if row.result=="assisted" and row.get("helper",false):
				credit(c,p.raid_counter,"East" if zone=="everglades" else "West",4)
		route(p,zone,change,note)
	# Two quiet returns can also get freight moving. A paid dispatch and
	# passive recovery cannot both claim the same journey.
	if seen.is_empty() and r.pressure>0 and result.outcome=="extracted":
		var current := Story.current(c) if c.order=="" else Orders.active(c)
		if not current.is_empty() and result.has("conditions") and Orders.met(current,result,p):
			return
		for id in c.active_orders:
			if Orders.met(c.active_orders[id],result,p):
				return
		r.quiet = int(r.get("quiet",0))+1
		if r.quiet>=2:
			route(p,zone,-1,"Return crew   /   One more truck got through.")

static func _assignment(p, result: Dictionary, zone: String, host: bool) -> void:
	var c: Dictionary = p.career
	var final_job := Story.current(c)
	if not final_job.is_empty() and Orders.met(final_job,result,p):
		Orders.hand_over(final_job,p)
		Orders.grant(final_job,p)
		var job_id: String = Story.FINALS[c.operation].jobs[c.stage]
		c.cooldown[job_id] = p.raid_counter+3
		if host:
			route(p,zone,-1,"One Nation   /   "+final_job.title+" cleared.",false)
		c.stage += 1
		if c.stage == 2 and c.issue_ticket == "":
			# Keep the same roll even if the player takes another trip before signing.
			c.issue_ticket = c.ticket if c.ticket != "" else Coop.random_id()
		result.dispatch = "One Nation   /   "+final_job.title+" filed. "+("Review the final order in Operations." if c.stage==2 else "Check the return leg in Operations.")
		report(c,p.raid_counter,result.dispatch)
		return
	for id in Orders.active_ids(c):
		_settle_order(p,result,zone,host,id)

static func _settle_order(p, result: Dictionary, zone: String, host: bool, id: String) -> void:
	var c: Dictionary = p.career
	var job := Orders.active(c,id)
	if job.is_empty():
		return
	var spec: Array = Orders.spec(job)
	if spec[0]!=zone:
		return
	if not Orders.met(job,result,p):
		_dispatch_note(result,job.title+" remains open. Check Operations for the return terms." if job.get("studio",false) else job.title+" remains open. "+Orders.terms(job,p))
		return
	Orders.hand_over(job,p)
	Orders.grant(job,p)
	c.completed[id] = int(c.completed.get(id,0))+1
	if c.order == id:
		c.order = ""
		c.order_snapshot = {}
	else:
		c.active_orders.erase(id)
	c.cooldown[id] = p.raid_counter+3
	c.jobs += 1
	var r: Dictionary = c.regions[zone]
	r.jobs = int(r.get("jobs",0))+1
	var command: String = spec[2]
	var civilian: bool = c.ending=="free" or job.get("civilian",false)
	if not civilian:
		credit(c,p.raid_counter,command,10 if c.command==command else 8)
	p.currency += int(job.fee)
	var sender: String = "Relief desk" if civilian else command+" dispatch"
	var note := "%s   /   %s   /   +%d scrip\n%s" % [sender,job.title,job.fee,job.reply]
	_dispatch_note(result,note)
	report(c,p.raid_counter,note)
	c.milestones.get_or_add("First dispatch",p.raid_counter)
	c.pins.erase("order/"+id)
	if host:
		route(p,zone,-1,sender+"   /   "+job.title+" cleared.",false)

static func _dispatch_note(result: Dictionary, note: String) -> void:
	result.dispatch = note if not result.has("dispatch") else result.dispatch + "\n\n" + note

static func settle(p, result: Dictionary, host: bool) -> void:
	var c: Dictionary = p.career
	var no: int = p.raid_counter
	if no<=int(c.last):
		return
	c.last = no
	var zone := String(result.get("conditions",{}).get("zone",c.away))
	c.away = ""
	_deliver(c,no)
	var success: bool = result.outcome=="extracted"
	if Raid.is_zone_active(zone):
		c.trips[zone] = int(c.trips.get(zone,0))+1
		c.regions.get_or_add(zone,{"recent":[],"pressure":0,"revision":0,"jobs":0})
		if zone=="badlands" and result.get("west_witness",0)>0:
			var repeated: bool = result.west_witness>1
			credit(c,no,"West",-24 if repeated else -6)
			report(c,no,"Ellis watch   /   "+("Repeated fire on the post. West has withdrawn its recommendation." if repeated else "The sentry identified you. West logged a hit on the post."))
		if host:
			_events(p,result,zone)
		else:
			if result.get("distress_assists",0)>0:
				credit(c,no,"East" if zone=="everglades" else "West",4)
				report(c,no,"Distress call   /   Your reply reached the return crew.")
			# A reconnect can settle before the live reader packet arrives.
			# Rebuild only that peer's validated, same-map field copies.
			for row in Orders.Evidence.catalogue().values():
				if row.zone==zone and row.site in result.get("visited_desks",[]) and row.id not in p.tablet.evidence:
					p.tablet.evidence.append(row.id)
		if success:
			for site in result.get("visited_desks",[]):
				if Orders.SITES.has(site) and Orders.SITES[site][0]==zone:
					c.surveys[site] = no
			if result.has("conditions"):
				_assignment(p,result,zone,host)
			c.milestones.get_or_add("First safe return",no)
			if result.get("helix_successes",0)>0:
				c.milestones.get_or_add("Adaptation under field conditions",no)
			if result.has("vehicle_kept"):
				c.milestones.get_or_add("Motor pool",no)
			if result.get("shots",-1)==0 and result.get("value_found",0)>0:
				c.milestones.get_or_add("Silent haul",no)
			for row in result.get("found",[]):
				c.recovered += int(row.count)
	var row := {"raid":no,"zone":zone,"outcome":result.outcome,"value":int(result.get("value_found",0)),
		"exit":result.get("extract_name",""),"cause":result.get("death_cause",""),"desks":result.get("visited_desks",[]).size()}
	c.journal.push_front(row)
	if c.journal.size()>32:
		c.journal.pop_back()

## Only a signed joint operation can release a single surplus sight. The
## first completed operation's ticket is already saved, so retries cannot reroll it.
static func surplus(ending: String, ticket: String) -> String:
	if ending not in ["restore", "transfer", "peace"] or ticket == "":
		return ""
	var roll := hash(["joint issue", ticket]) % 100
	if roll == 0:
		return Optic.SPECTRE
	return Optic.SENTINEL if roll <= 8 else ""

## Save the issued item, signature and freight changes as one transaction.
static func perform(p, action: String, key: String, choice := -1) -> String:
	if p.raid_in_progress or p.coop_pending or Coop.active():
		return "Return to your own bunker first."
	var before: Dictionary = p.career.duplicate(true)
	var freight = p.decay.get("freight",{}).duplicate()
	var existed: bool = p.decay.has("freight")
	var why := _change(p,action,key,choice)
	if why!="":
		return why
	var issued: ItemStack
	if action == "sign":
		var id := surplus(key, before.issue_ticket)
		if id != "":
			issued = ItemStack.create(id)
			preload("res://scripts/inventory/service_record.gd").received(issued, "issue")
			if not p.stash.add_auto(issued):
				why = "Clear space in the stash for " + ItemDB.display_name(id) + " before signing."
			else:
				report(p.career, p.raid_counter, "Quartermaster   /   " + ItemDB.display_name(id) + " delivered to the stash.")
	if why != "" or not p.save():
		if issued:
			p.stash.remove(issued)
		p.career = before
		if existed:
			p.decay.freight = freight
		else:
			p.decay.erase("freight")
		return why if why != "" else "Couldn’t file changes. Check save storage."
	p.changed.emit()
	return ""

static func _change(p, action: String, key: String, choice: int) -> String:
	var c: Dictionary = p.career
	var no: int = p.raid_counter
	match action:
		"send":
			if key in Story.letters(p) and not c.letters.has(key):
				c.letters[key] = "posted"
				return ""
		"enlist":
			if c.command=="" and key in ["East","West"]:
				c.command = key
				return ""
		"accept":
			if c.operation=="" and key not in Orders.active_ids(c) and Orders.active_ids(c).size()<20 and key in Orders.offers(p):
				var definition: Dictionary = Orders.WORK[key].duplicate(true)
				if definition.get("studio",false):
					c.active_orders[key] = definition
					return ""
				if c.order=="":
					c.order = key
					c.order_snapshot = definition
					return ""
		"cancel":
			if c.active_orders.has(key):
				c.active_orders.erase(key)
				c.pins.erase("order/"+key)
				return ""
			if c.order!="" and c.order==key:
				c.order = ""
				c.order_snapshot = {}
				c.pins.erase("order/"+key)
				return ""
		"pin":
			if key not in c.pins and key!="" and key.length()<=110:
				if c.pins.size()>=4:
					return "Unpin one of your four projects first."
				c.pins.append(key)
				return ""
		"unpin":
			if key in c.pins:
				c.pins.erase(key)
				return ""
		"file":
			if not Story.CASES.has(key) or c.decisions.has(key) or choice not in [0,1] or not Story.known(p,key) or not Story.ready(p,key):
				return "Check the missing evidence or previous filing."
			var entry: Dictionary = Story.CASES[key]
			var selected: Array = entry.choices[choice]
			var other: Array = entry.choices[1-choice]
			c.decisions[key] = selected[0]
			credit(c,no,selected[0],12)
			credit(c,no,other[0],-4)
			route(p,ROUTES[selected[0]],-1,"Released   /   "+selected[1])
			route(p,ROUTES[other[0]],1,"Resupply held   /   "+entry.title)
			report(c,no,entry.title+"   /   "+selected[2])
			c.milestones[entry.title] = no
			return ""
		"disclose":
			if not c.private_report and c.decisions.has("human") and c.milestones.has("Adaptation under field conditions") and c.ending=="":
				c.private_report = true
				report(c,no,"Reyes   /   I read your account twice. I need someone who can cross that line and come back able to tell me what happened. Keep this channel to yourself.")
				return ""
		"start":
			if Orders.active_ids(c).is_empty() and Story.blocker(c,key)=="":
				c.operation = key
				c.operation_jobs = Story.FINALS[key].jobs.map(func(id): return Orders.WORK[id].duplicate(true))
				c.stage = 0
				return ""
		"withdraw":
			if c.operation!="" and c.operation==key:
				c.operation = ""
				c.operation_jobs = []
				c.stage = 0
				return ""
		"sign":
			if key!="" and key==c.operation and c.stage==2 and c.ending=="":
				var ending: Dictionary = Story.FINALS[key]
				c.ending = key
				c.operation = ""
				c.operation_jobs = []
				c.stage = 0
				c.milestones[ending.title] = no
				for side in COMMANDS:
					route(p,ROUTES[side],-2 if side in ending.support else 1,"Dispatch   /   "+ending.title)
				report(c,no,ending.title+"   /   "+ending.after)
				return ""
	return "That order has changed."
