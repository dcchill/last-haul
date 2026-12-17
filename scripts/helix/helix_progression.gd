class_name HelixProgression
extends RefCounted
## Permanent adaptation progression and pre-raid loadout rules. Works on the profile
## passed in (normally the Profile autoload). It owns the rules; the profile owns the data.
##
## Unlock requirements are data (family "unlock" block). Any of these can be present:
##   discovery  a record id that must have been extracted (MedTac research)
##   kills      {archetype: n} career kills (research objectives)
##   items      {item_id: n} specimens consumed from the stash (biological samples)
##   potential  adaptation potential spent (experimentation on your own biology)
##   fee        scrip for the biolab procedure
##   severity   infection level the procedure adds

## Legacy ids from older saves.
const LEGACY := {"sensory": "hyperawareness", "heat_dissipation": "thermal_regulation"}

static func migrate_ids(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		var n: String = LEGACY.get(String(id), String(id))
		if HelixDB.has_family(n) and n not in out:
			out.append(n)
	return out

static func empty_loadout() -> Array:
	var l: Array = []
	for i in HelixDB.slots():
		l.append({"family": "", "cap": HelixDB.max_tier()})
	return l

## Normalises a saved loadout: right length, known and owned families, sane caps.
static func sanitize_loadout(saved: Array, owned: Array) -> Array:
	var l := empty_loadout()
	var seen: Array = []
	for i in mini(saved.size(), l.size()):
		var e = saved[i]
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var fid: String = LEGACY.get(String(e.get("family", "")), String(e.get("family", "")))
		if fid != "" and fid in owned and not HelixDB.is_passive(fid) and fid not in seen and conflict(fid,seen)=="":
			l[i].family = fid
			seen.append(fid)
		l[i].cap = clampi(int(e.get("cap", HelixDB.max_tier())), 1, HelixDB.max_tier())
	return l

## Each requirement as {text, met} for the biolab UI.
static func requirements(fid: String, p) -> Array:
	var u: Dictionary = HelixDB.family(fid).get("unlock", {})
	var out: Array = []
	if u.has("discovery"):
		out.append({"text": String(u.get("research",u.discovery)), "met": p.has_discovery(String(u.discovery)) or p.has_discovery("wo_evidence")})
	for k in u.get("kills", {}):
		var need := int(u.kills[k])
		var have := _career_kills(p, k)
		out.append({"text": "%s kills across raids" % String(k).capitalize(), "progress": "%d of %d"%[mini(have,need),need], "met": have >= need})
	for item_id in u.get("items", {}):
		var n := int(u.items[item_id])
		var count: int = p.stash.count_of(item_id)
		out.append({"text": ItemDB.display_name(item_id)+" in stash", "progress": "%d of %d"%[count,n], "met": count >= n})
	if float(u.get("potential", 0)) > 0.0:
		out.append({"text": "Adaptation potential", "progress": "%d%% of %d%%"%[int(p.infection.potential),int(u.potential)], "met": float(p.infection.potential) >= float(u.potential)})
	if int(u.get("fee", 0)) > 0:
		out.append({"text": "Procedure fee", "progress": "%d scrip%s"%[int(u.fee)," available" if p.currency>=int(u.fee) else " needed"], "met": p.currency >= int(u.fee)})
	return out

## "" when the family can be established now, else the first unmet requirement.
static func unlock_blocker(fid: String, p) -> String:
	if not HelixDB.has_family(fid):
		return "Unknown adaptation."
	if fid in p.adaptations:
		return "Already established."
	var reason := gate(p, fid, 1)
	if reason != "":
		return reason
	var u: Dictionary = HelixDB.family(fid).get("unlock", {})
	if u.has("discovery") and not (p.has_discovery(String(u.discovery)) or p.has_discovery("wo_evidence")):
		return "Needs research: %s" % String(u.get("research", u.discovery))
	for k in u.get("kills", {}):
		if _career_kills(p, k) < int(u.kills[k]):
			return "Needs field study: %s" % String(u.get("research", "kill %d %s" % [int(u.kills[k]), k]))
	for item_id in u.get("items", {}):
		if p.stash.count_of(item_id) < int(u.items[item_id]):
			return "Needs specimen: %s ×%d in the stash." % [ItemDB.display_name(item_id), int(u.items[item_id])]
	if float(p.infection.potential) < float(u.get("potential", 0)):
		return "Needs adaptation potential %d%% (current %d%%). Unsuppressed infection builds potential." % [int(u.potential), int(p.infection.potential)]
	if p.currency < int(u.get("fee", 0)):
		return "Needs %d scrip for the biolab procedure." % int(u.fee)
	return ""

## Consumes the costs and records the unlock. Returns "" on success.
static func establish(fid: String, p) -> String:
	var why := unlock_blocker(fid, p)
	if why != "":
		return why
	var u: Dictionary = HelixDB.family(fid).get("unlock", {})
	for item_id in u.get("items", {}):
		p.stash.take(item_id, int(u.items[item_id]))
	p.currency -= int(u.get("fee", 0))
	p.infection.potential = maxf(0.0, float(p.infection.potential) - float(u.get("potential", 0)))
	p.infection.severity = clampf(float(p.infection.severity) + float(u.get("severity", 0)), 0.0, 100.0)
	p.adaptations.append(fid)
	p.genome.levels[fid] = 1
	p.genome.points -= int(HelixDB.data().points[0])
	if HelixDB.is_passive(fid) or conflict(fid,equipped(p)) != "":
		return ""
	# Fill a free slot so a new adaptation is usable without a second step.
	if slot_of(fid, p.helix_loadout) < 0:
		for i in p.helix_loadout.size():
			if p.helix_loadout[i].family == "":
				p.helix_loadout[i].family = fid
				break
	return ""

static func slot_of(fid: String, loadout: Array) -> int:
	for i in loadout.size():
		if loadout[i].family == fid:
			return i
	return -1

## Equips an owned family into a slot (moving it if it is already in another slot).
static func equip(slot: int, fid: String, p) -> String:
	if p.raid_in_progress or p.coop_pending or HelixDB.is_passive(fid):
		return "Active slots can only be changed in the bunker."
	if slot < 0 or slot >= p.helix_loadout.size():
		return "No such adaptation slot."
	if fid == "":
		p.helix_loadout[slot].family = ""
		return ""
	if fid not in p.adaptations:
		return "%s is not established yet." % HelixDB.family_name(fid)
	var existing := slot_of(fid, p.helix_loadout)
	var build := equipped(p)
	if existing < 0:
		build.erase(p.helix_loadout[slot].family)
	var why := conflict(fid, build)
	if why != "":
		return why
	if existing >= 0 and existing != slot:
		p.helix_loadout[existing].family = p.helix_loadout[slot].family
	p.helix_loadout[slot].family = fid
	return ""

static func set_cap(slot: int, cap: int, p) -> void:
	if not p.raid_in_progress and not p.coop_pending and slot >= 0 and slot < p.helix_loadout.size():
		p.helix_loadout[slot].cap = clampi(cap, 1, HelixDB.max_tier())

# Old careers may contain both keys. Read them without rewriting the save.
static func _career_kills(p, kind: String) -> int:
	var kills: Dictionary = p.stats.get("kills", {})
	return int(kills.get(kind, 0)) + (int(kills.get("runner", 0)) if kind=="drifter" else 0)

static func fresh() -> Dictionary:
	return {"schema":2,"levels":{},"evolutions":{},"passives":[],"knowledge":[],"points":4,
		"lab":false,"awards":{},"rest_until":0,"instability":0.0,"crisis":0.0,"uses":{}}

static func restore(p, saved: Dictionary) -> void:
	var g := fresh()
	var raw = saved.get("genome",{})
	if raw is Dictionary:
		for k in g:
			if typeof(raw.get(k)) == typeof(g[k]) or ((g[k] is int or g[k] is float) and (raw.get(k) is int or raw.get(k) is float)):
				g[k] = raw[k]
	g = g.duplicate(true)
	g.instability = clampf(g.instability,0,100)
	g.crisis = clampf(g.crisis,0,HelixDB.num("crisis_seconds"))
	g.points = maxi(0,int(g.points))
	g.knowledge = HelixDB.data().research.keys().filter(func(k): return k in g.knowledge)
	for id in p.adaptations:
		g.levels[id] = clampi(int(g.levels.get(id,3 if not saved.has("genome") else 1)),1,HelixDB.tier_count(id))
		if g.evolutions.get(id,"") not in HelixDB.family(id).evolutions:
			g.evolutions.erase(id)
	if "heat_dissipation" in saved.get("adaptations",[]):
		g.evolutions.thermal_regulation = "Heat Resistance"
	var choices: Array = g.passives
	g.passives = []
	p.genome = g
	if not saved.has("genome"):
		for e in saved.get("helix_loadout",[]):
			if e is Dictionary:
				choices.append(LEGACY.get(e.get("family",""), e.get("family","")))
	for id in choices:
		if id in p.adaptations and HelixDB.is_passive(id) and id not in g.passives and conflict(id,equipped(p))=="" and used(g)+HelixDB.family(id).capacity <= capacity(g):
			g.passives.append(id)

static func capacity(g: Dictionary) -> int:
	return mini(int(HelixDB.num("capacity_max")),int(HelixDB.num("capacity_start")) + g.knowledge.size()*2)

static func used(g: Dictionary) -> int:
	var n := 0
	for id in g.passives:
		n += int(HelixDB.family(id).capacity)
	return n

static func equipped(p) -> Array:
	return p.equipped_adaptations() + p.genome.passives

static func conflict(id: String, build: Array) -> String:
	for pair in HelixDB.data().conflicts:
		if id in pair:
			var other: String = pair[1] if pair[0]==id else pair[0]
			if other in build:
				return "Incompatible with "+HelixDB.family_name(other)
	return ""

static func award(g: Dictionary, event: String, value: int) -> void:
	if not g.awards.has(event):
		g.awards[event] = value
		g.points += value

static func required_research(id: String, level: int) -> Array:
	var f := HelixDB.family(id)
	var keys := []
	if level>=3 or f.requires!="" or f.get("capacity",0)>=3:
		keys.append(f.branch)
	if level>=4 or id=="predator_form":
		keys.append("Eidolon")
	return keys

static func gate(p, id: String, level: int) -> String:
	if p.raid_in_progress or p.coop_pending:
		return "Bunker only"
	var f := HelixDB.family(id)
	var g: Dictionary = p.genome
	if f.is_empty() or level < 1 or level > HelixDB.tier_count(id):
		return "No further expression"
	if f.requires != "" and f.requires not in p.adaptations:
		return "Requires "+HelixDB.family_name(f.requires)
	for key in required_research(id,level):
		if key not in g.knowledge:
			return "Requires Eidolon protocol" if key=="Eidolon" else "Analyze "+key+" tissue"
	if g.points < HelixDB.data().points[level-1]:
		return "Insufficient adaptation points"
	return ""

# One synchronous commit, with the expected level or previous choice guarding retries.
static func transact(p, op: String, id: String, expected: String = "") -> String:
	if p.raid_in_progress or p.coop_pending:
		return "Bunker only"
	var g: Dictionary = p.genome
	var cfg := HelixDB.data()
	var f := HelixDB.family(id)
	var level := int(g.levels.get(id,0))
	match op:
		"limit":
			if not id.is_valid_int() or not expected.is_valid_int() or int(id) not in range(p.helix_loadout.size()) or int(expected) not in range(1,6):
				return "Invalid expression limit"
			set_cap(int(id),int(expected),p)
		"lab":
			if g.lab or p.currency < cfg.lab_fee:
				return "Requires an unmodified medical bench and %d scrip" % cfg.lab_fee
			p.currency -= int(cfg.lab_fee)
			g.lab = true
		"analyze":
			if not g.lab or id in g.knowledge or not cfg.research.has(id):
				return "Requires a laboratory and a new sample"
			var r: Dictionary = cfg.research[id]
			if r.has("record") and not r.record.any(func(k): return p.has_discovery(k)):
				return "Recover the HELIX dossier, EX-7 notes, Stalker log or Borealis custody receipt"
			if p.stash.count_of(r.item)<1:
				return "Stash required  /  "+ItemDB.display_name(r.item)
			p.stash.take(r.item,1)
			g.knowledge.append(id)
			award(g,"analysis/"+id,3)
		"learn":
			if str(level)!=expected:
				return "Level changed"
			var reason := gate(p,id,level+1)
			if reason!="":
				return reason
			if level==0:
				return establish(id,p)
			g.points -= int(cfg.points[level])
			g.levels[id] = level+1
		"enable","disable":
			if id not in p.adaptations or not HelixDB.is_passive(id):
				return "Learn this passive first"
			if op=="disable":
				g.passives.erase(id)
			elif id not in g.passives:
				var why := conflict(id,equipped(p))
				if why!="":
					return why
				if used(g)+int(f.capacity)>capacity(g):
					return "Insufficient biological capacity"
				g.passives.append(id)
		_:
			if id not in p.adaptations or op not in f.evolutions or (level<4 and not HelixDB.is_passive(id)) or "Eidolon" not in g.knowledge:
				return "Requires advanced research and level IV for active mutations"
			if expected != g.evolutions.get(id,"") or expected==op:
				return "Evolution already changed"
			if expected!="":
				if g.rest_until>Time.get_unix_time_from_system() or p.currency<cfg.respec_fee:
					return "Recover first and reserve %d scrip" % cfg.respec_fee
				p.currency -= int(cfg.respec_fee)
				g.rest_until = int(Time.get_unix_time_from_system())+int(cfg.respec_seconds)
			g.evolutions[id]=op
	return ""
