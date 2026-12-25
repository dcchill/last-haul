extends RefCounted
## Companion pages share the existing Operations workspace and its scroll,
## focus, motion and back behavior. Local map providers retain the first tab.
const UI := preload("res://scripts/field_os/ui.gd")
const Projects := preload("res://scripts/campaign/projects.gd")
const Career := preload("res://scripts/campaign/career.gd")
const Story := Career.Story
const Orders := Career.Orders
const Evidence := Orders.Evidence
const TABS := ["Deployment","Dispatch","Projects","Inquiries","Intel","Journal"]

static func tabs(page) -> void:
	var row := UI.row(page)
	for tab in TABS:
		var b := UI.button(row,tab,_switch.bind(page,tab),page.mem.get("section","Deployment")==tab)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size.y = 48

static func _switch(page, tab: String) -> void:
	page.left.get_parent().scroll_vertical = 0
	page.mem.erase("confirm")
	page.choose("section",tab)

static func show_section(page) -> bool:
	match page.mem.get("section","Deployment"):
		"Dispatch": _dispatch(page)
		"Projects": _projects(page)
		"Inquiries": _inquiries(page)
		"Intel": _intel(page)
		"Journal": _journal(page)
		_: return false
	return true

static func _local() -> bool:
	return not Profile.raid_in_progress and not Profile.coop_pending and not Coop.active()

static func _act(page, op: String, key: String, index: int) -> void:
	page.mem.erase("confirm")
	page.report(Career.perform(Profile,op,key,index))

static func _confirm(page, token: String) -> void:
	page.mem.confirm = token
	page.shell.refresh()

static func _button(page, title: String, op: String, key: String, confirm := false, index := -1) -> void:
	if not _local():
		return
	var token := "%s/%s/%d" % [op,key,index]
	if confirm and page.mem.get("confirm","")!=token:
		UI.button(page.right,title,_confirm.bind(page,token))
	else:
		var b := UI.button(page.right,("Confirm   /   " if confirm else "")+title,_act.bind(page,op,key,index),confirm)
		if confirm:
			b.add_theme_color_override("font_color",UI.GOLD)
			UI.button(page.right,"Go back",_confirm.bind(page,""))

static func _pin(page, key: String) -> void:
	if key in Profile.career.pins:
		_button(page,"Unpin","unpin",key)
	else:
		_button(page,"Pin to projects","pin",key)

static func _note(parent, value: String, color := UI.GREEN) -> void:
	var label := UI.label(parent,value,21,color,true)
	label.add_theme_stylebox_override("normal",UITheme.surface(Color(color,0.07),color,13,10,3))

static func _index(page, choices: Dictionary, field: String) -> String:
	if choices.is_empty(): return ""
	var selected: String = page.mem.get(field,"")
	if not choices.has(selected):
		selected = choices.keys()[0]
	for key: String in choices:
		UI.button(page.left,choices[key],_choose.bind(page,field,key),selected==key)
	return selected

static func _choose(page, field: String, key: String) -> void:
	page.mem.erase("confirm")
	page.choose(field,key)

static func _order(page, job: Dictionary, label: String) -> void:
	var spec: Array = Orders.spec(job)
	page.head(page.right,label.to_upper()+"   /   "+Raid.zone_short_name(spec[0]).to_upper())
	UI.label(page.right,job.title,34,UI.TEXT,true)
	page.body(page.right,job.brief)
	_note(page.right,Orders.terms(job,Profile))
	if page.raid and spec[0]==page.svc.zone_id:
		var stops := []
		if job.get("site","") != "": stops.append(job.site)
		if job.has("second"): stops.append(job.second)
		for stop in stops:
			var visited: bool = stop in page.player.get_meta("visited_desks",[])
			page.body(page.right,Orders.SITES[stop][1]+("   /   Checked this trip" if visited else "   /   Unchecked this trip"))
		if job.has("kill"):
			var kills: int = page.player.get_meta("quest_kills",{}).get(job.kill,0)
			page.body(page.right,"Personal eliminations   /   %d of %d" % [kills,int(job.get("kill_count",1))])
		if job.get("quiet",false):
			var shots: int = page.raid.stats.shots if Coop.authority() else page.player.get_meta("verified_shots",-1)
			page.body(page.right,"Shots fired   /   %d" % shots if shots>=0 else "Waiting for squad report")

static func summary(page) -> void:
	var c := Profile.career
	var current := Story.current(c)
	if c.order!="":
		current = Orders.active(c)
	if not current.is_empty():
		_order(page,current,"Under way")
		for id in c.active_orders:
			_order(page,c.active_orders[id],"Under way")
	elif not c.active_orders.is_empty():
		for id in c.active_orders:
			_order(page,c.active_orders[id],"Under way")
	elif c.operation!="":
		_note(page.right,"One Nation   /   Both legs filed. Review the order in Inquiries.")
	elif not page.raid:
		UI.button(page.right,"Browse optional work",_switch.bind(page,"Dispatch"))
	elif not page.svc.providers.has("quests"):
		page.head(page.right,"FIELD COPIES")
		page.body(page.right,"Inspect posted records and receivers as you travel. Your field guide keeps a copy even if you lose your pack.")
		UI.button(page.right,"Open Field Guide",page.shell.activate.bind("Field Guide"))
		UI.button(page.right,"Review inquiries",_switch.bind(page,"Inquiries"))
	if not c.pins.is_empty():
		page.head(page.left,"PINNED")
		for key in c.pins:
			var info := Projects.detail(Profile,key)
			UI.button(page.left,info.title,_open_pin.bind(page,key))
	if page.raid:
		var note := Career.bulletin(Profile,page.svc.zone_id)
		if note!="":
			_note(page.left,note,UI.GOLD)

static func _open_pin(page, key: String) -> void:
	page.mem.group = "Pinned"
	page.mem.project = key
	_switch(page,"Projects")

static func _dispatch(page) -> void:
	var c := Profile.career
	page.head(page.left,"RETURN WORK   /   OPTIONAL")
	if c.operation!="":
		page.body(page.left,"One Nation is under way. Dispatches resume after you finish or withdraw.")
		UI.button(page.left,"Review orders",_switch.bind(page,"Inquiries"))
		if c.stage<2:
			_order(page,Story.current(c),"Leg %d of 2" % (c.stage+1))
		return
	if not _local() and Orders.active_ids(c).is_empty():
		page.body(page.left,"Check for work in your bunker. Copies of accepted orders travel with you.")
		return
	var choices := {}
	for id in (Orders.offers(Profile) if _local() else Orders.active_ids(c)):
		var job: Dictionary = Orders.active(c,id) if id in Orders.active_ids(c) else Orders.WORK[id]
		var zone: String = Orders.spec(job)[0]
		choices[id] = "%s   /   %s" % [Raid.zone_short_name(zone),job.title]
	var pick := _index(page,choices,"offer")
	page.body(page.left,"No deadline. You can try again after a lost trip. %d open." % Orders.active_ids(c).size())
	if pick=="":
		page.body(page.right,"No open requests.")
		return
	var job: Dictionary = Orders.active(c,pick) if pick in Orders.active_ids(c) else Orders.WORK[pick]
	var command: String = Orders.spec(job)[2]
	var sender := "Relief desk" if c.ending=="free" or job.get("civilian",false) else command+" dispatch"
	_order(page,job,sender)
	page.body(page.right,"On return   /   %d scrip" % job.fee)
	if job.get("trusted",false):
		page.body(page.right,"Personal request   /   Cleared by your regional desk and the general register.")
	elif c.standing[command]>=10 and sender!="Relief desk":
		page.body(page.right,{"Central":"They kept your last receipt on the board.","East":"Coast office asked for you again.","West":"Your signature’s already on file."}[command])
	if pick not in Orders.active_ids(c) and _local():
		_button(page,"Accept order","accept",pick)
	elif pick in Orders.active_ids(c):
		_pin(page,"order/"+pick)
		_button(page,"Release order","cancel",pick,true)

static func _projects(page) -> void:
	var c := Profile.career
	page.head(page.left,"PROJECTS   /   %d OF 4 PINNED" % c.pins.size())
	var current: String = page.mem.get("group","Pinned" if not c.pins.is_empty() else "Bunker")
	var grid := GridContainer.new()
	grid.columns = 2
	page.left.add_child(grid)
	for group in ["Pinned"]+Projects.GROUPS:
		UI.button(grid,group,_group.bind(page,group),current==group).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var choices := Projects.list_for(Profile,current)
	if current=="Pinned":
		for key in c.pins:
			choices[key] = Projects.detail(Profile,key).title
	page.head(page.left,current.to_upper())
	var picked := _index(page,choices,"project")
	if picked=="":
		page.body(page.right,"Recover a vehicle to start a service record." if current=="Fleet" else "Choose a project and pin it from the bunker.")
		return
	var info := Projects.detail(Profile,picked)
	page.head(page.right,"COMPLETE" if info.done else "PERSONAL PROJECT")
	UI.label(page.right,info.title,32,UI.TEXT,true)
	if _local():
		_pin(page,picked)
	else:
		page.body(page.right,"Edit pins in your bunker.")
	for line in info.lines:
		if " of " in line: _note(page.right,line)
		elif line!="": page.body(page.right,line)
	if info.app!="":
		UI.button(page.right,"Open "+info.app,page.shell.activate.bind(info.app))
	if _local() and not info.done and picked.get_slice("/",0) in ["build","upgrade","vehicle","study","ability"]:
		for item in Projects.requirements(Profile,picked):
			var key: String = "component/"+item
			if key not in c.pins:
				_button(page,"Track   /   "+ItemDB.display_name(item),"pin",key)
	if picked.begins_with("case/"):
		UI.button(page.right,"Review case",_switch.bind(page,"Inquiries"))

static func _group(page, key: String) -> void:
	page.left.get_parent().scroll_vertical = 0
	page.mem.erase("project")
	page.choose("group",key)

static func _inquiries(page) -> void:
	var c := Profile.career
	page.head(page.left,"CASE FILES")
	var choices := {}
	for id in Story.CASES:
		if Story.known(Profile,id):
			choices[id] = ("Filed   /   " if c.decisions.has(id) else "")+Story.CASES[id].title
	if not c.decisions.is_empty():
		choices["final"] = "One Nation"
	var id := _index(page,choices,"case")
	page.body(page.left,"Use the field records at each desk. Copies survive a lost trip. A route check needs a safe return.")
	UI.button(page.left,"Open Field Guide",page.shell.activate.bind("Field Guide"))
	if not _local(): page.body(page.left,"File decisions in your own bunker.")
	if id=="final":
		_final(page)
		return
	var entry: Dictionary = Story.CASES[id]
	page.head(page.right,entry.title.to_upper())
	if c.decisions.has(id):
		for choice in entry.choices:
			if choice[0]==c.decisions[id]:
				_note(page.right,choice[1]+"\n"+choice[2])
		if id=="human" and c.milestones.has("Adaptation under field conditions") and not c.private_report and c.ending=="":
			page.body(page.right,"A private channel is open. This sends a signed account of your ability use to Reyes alone.")
			_button(page,"Disclose to Reyes","disclose",id,true)
		return
	page.body(page.right,entry.lead)
	_note(page.right,Story.missing(Profile,id))
	if Story.ready(Profile,id):
		page.body(page.right,entry.finding)
		_note(page.right,"Filing is permanent. One desk gets priority. The other loses standing with you and waits for freight.",UI.GOLD)
		for i in 2:
			var choice: Array = entry.choices[i]
			page.body(page.right,choice[2])
			_button(page,choice[1],"file",id,true,i)
	else:
		_pin(page,"case/"+id)
		for record in entry.records:
			if record in Profile.tablet.evidence:
				page.body(page.right,"On file   /   "+Evidence.record(record).title)

static func _final(page) -> void:
	var c := Profile.career
	if c.ending!="":
		page.head(page.right,Story.FINALS[c.ending].title.to_upper())
		_note(page.right,Story.FINALS[c.ending].after)
		return
	if c.operation!="":
		var chosen: Dictionary = Story.FINALS[c.operation]
		if c.stage<2:
			_order(page,Story.current(c),"Leg %d of 2"%(c.stage+1))
		else:
			page.head(page.right,chosen.title.to_upper())
			_note(page.right,"Signing fixes the campaign outcome. You can keep playing. Dispatch and freight arrangements will change.",UI.GOLD)
			_button(page,"Sign final order","sign",c.operation,true)
		_button(page,"Withdraw and lose leg progress","withdraw",c.operation,true)
		return
	page.head(page.right,"ONE NATION")
	if c.decisions.size()<4 or c.jobs<3:
		_note(page.right,"%d of 4 inquiries filed   /   %d of 3 dispatches returned" % [c.decisions.size(),mini(c.jobs,3)])
		return
	if not Orders.active_ids(c).is_empty():
		page.body(page.right,"Finish or release your open dispatches first.")
		return
	page.body(page.right,"Choose two linked deployments. You can withdraw before signing the final order. Supplies handed over stay with the crew.")
	for key in Story.FINALS:
		var ending: Dictionary = Story.FINALS[key]
		page.head(page.right,ending.title)
		page.body(page.right,ending.brief)
		var why := Story.blocker(c,key)
		if why!="": page.body(page.right,why)
		else: _button(page,"Take this route","start",key,true)

static func _intel(page) -> void:
	var c := Profile.career
	page.head(page.left,"REGIONAL DESKS")
	page.body(page.left,"First posting   /   "+(c.command if c.command!="" else "Unassigned"))
	if c.command=="East":
		page.body(page.left,"Rowan’s office   /   Get the name of the person who took delivery. We’ve had three loads signed for by a truck.")
	elif c.command=="West":
		page.body(page.left,"Harlow’s office   /   Bring the driver’s copy back. I’ve got both halves of a seal and nobody who’ll admit to cutting it.")
	if c.ending!="":
		_note(page.left,Story.FINALS[c.ending].after)
	elif c.jobs>0:
		page.body(page.left,"Personal requests open when a region trusts you and the general register lists you as Respected or higher.")
	for region in ["JCC","East","Central","West"]:
		_note(page.left,"%s   /   %s" % [region,Career.standing(c.standing[region])])
		if region!="JCC" and Career.priority(c,region):
			page.body(page.left,{"East":"Priority supplies   /   Drinks","Central":"Priority supplies   /   Dressings and first aid kits. Reduced wound care fees.","West":"Priority supplies   /   Wire, cells, gears and fuses"}[region])
	if not c.mail.is_empty(): page.body(page.left,"Courier en route. The general register updates after the next deployment.")
	for zone in Raid.active_zone_ids():
		var bulletin := Career.bulletin(Profile,zone)
		if not bulletin.is_empty():
			page.body(page.left,bulletin)
	page.head(page.right,"REPORTS   /   LATEST FIRST")
	if c.command=="" and _local():
		page.body(page.right,"Your older file has no posting. This choice stays on your record.")
		_button(page,"East   /   Rowan","enlist","East",true)
		_button(page,"West   /   Harlow","enlist","West",true)
	if c.reports.is_empty():
		page.body(page.right,"No returns filed. Dispatch has the open requests.")
	for row in c.reports:
		UI.label(page.right,"TRIP  %03d"%row.raid,18,UI.GOLD)
		page.body(page.right,row.text)

static func _journal(page) -> void:
	var c := Profile.career
	var stats := Profile.stats
	page.head(page.left,"SERVICE RECORD")
	UI.label(page.left,"%d returns   /   %d trips"%[stats.extracts,stats.raids],30,UI.TEXT,true)
	page.body(page.left,"%d lost trips   ·   Salvage worth %d scrip" % [stats.deaths,stats.value_extracted])
	page.body(page.left,"Since filing began   /   %d dispatches, %d units brought out" % [c.jobs,c.recovered])
	var letters := Story.letters(Profile)
	if not letters.is_empty():
		page.head(page.left,"PRIVATE LETTERS")
		UI.button(page.left,"Trip log",_choose.bind(page,"letter",""),page.mem.get("letter","")=="")
		for id in letters:
			var suffix: String = {"posted":"   /   Sent","answered":"   /   Reply"}.get(c.letters.get(id,""),"   /   Draft")
			UI.button(page.left,Story.LETTERS[id].title+suffix,_choose.bind(page,"letter",id),page.mem.get("letter","")==id)
	page.head(page.left,"MILESTONES")
	for title in c.milestones:
		page.body(page.left,"%03d    %s" % [c.milestones[title],title])
	var letter: String = page.mem.get("letter","")
	if letter in letters:
		var entry: Dictionary = Story.LETTERS[letter]
		page.head(page.right,"TO   /   "+entry.to.to_upper())
		page.body(page.right,entry.body)
		match c.letters.get(letter,""):
			"answered": _note(page.right,"Reply   /   "+entry.reply)
			"posted": page.body(page.right,"With the courier. Check back after your next trip.")
			_:
				page.body(page.right,"Only the letter travels. Your source copies stay here." if _local() else "Send from your bunker.")
				_button(page,"Send by courier","send",letter,true)
		page.head(page.right,"FROM YOUR FIELD GUIDE")
		for record in entry.records:
			page.body(page.right,Evidence.record(record).title)
		return
	page.head(page.right,"TRIP LOG")
	if c.journal.is_empty(): page.body(page.right,"Your next return will be logged here.")
	for row in c.journal:
		var zone := Raid.zone_short_name(row.zone) if row.zone in Raid.ZONE_IDS else "Location unrecorded"
		page.head(page.right,"%03d   /   %s" % [row.raid,zone])
		var line: String = {"extracted":"Extracted","mia":"Missing","died":"Killed"}.get(row.outcome,"Unknown")
		if row.get("exit","")!="": line += "   /   "+row.exit
		if row.get("cause","")!="": line += "   /   "+row.cause
		if row.value>0: line += "   ·   Salvage worth %d scrip"%row.value
		_note(page.right,line,UI.GREEN if row.outcome=="extracted" else UI.GOLD)
