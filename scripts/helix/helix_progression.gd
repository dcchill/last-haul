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
const LEGACY := {"sensory": "hyperawareness"}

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
		if fid != "" and fid in owned and fid not in seen:
			l[i].family = fid
			seen.append(fid)
		l[i].cap = clampi(int(e.get("cap", HelixDB.max_tier())), 1, HelixDB.max_tier())
	return l

## Each requirement as {text, met} for the biolab UI.
static func requirements(fid: String, p) -> Array:
	var u: Dictionary = HelixDB.family(fid).get("unlock", {})
	var out: Array = []
	if u.has("discovery"):
		out.append({"text": "Research: " + String(u.get("research", u.discovery)), "met": p.has_discovery(String(u.discovery))})
	for k in u.get("kills", {}):
		var need := int(u.kills[k])
		var have := _career_kills(p, k)
		var label: String = String(u.get("research", "")) if not u.has("discovery") else "Field study: %d %s kills" % [need, String(k).capitalize()]
		out.append({"text": "%s (%d/%d)" % [label, mini(have, need), need], "met": have >= need})
	for item_id in u.get("items", {}):
		var n := int(u.items[item_id])
		out.append({"text": "Specimen: %s%s in stash" % [ItemDB.display_name(item_id), (" ×%d" % n) if n > 1 else ""], "met": p.stash.count_of(item_id) >= n})
	if float(u.get("potential", 0)) > 0.0:
		out.append({"text": "Adaptation potential ≥ %d%% (now %d%%)" % [int(u.potential), int(p.infection.potential)], "met": float(p.infection.potential) >= float(u.potential)})
	if int(u.get("fee", 0)) > 0:
		out.append({"text": "Procedure fee %s" % UITheme.money(int(u.fee)), "met": p.currency >= int(u.fee)})
	return out

## "" when the family can be established now, else the first unmet requirement.
static func unlock_blocker(fid: String, p) -> String:
	if not HelixDB.has_family(fid):
		return "Unknown adaptation."
	if fid in p.adaptations:
		return "Already established."
	var u: Dictionary = HelixDB.family(fid).get("unlock", {})
	if u.has("discovery") and not p.has_discovery(String(u.discovery)):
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
	if slot < 0 or slot >= p.helix_loadout.size():
		return "No such adaptation slot."
	if fid == "":
		p.helix_loadout[slot].family = ""
		return ""
	if fid not in p.adaptations:
		return "%s is not established yet." % HelixDB.family_name(fid)
	var existing := slot_of(fid, p.helix_loadout)
	if existing >= 0 and existing != slot:
		p.helix_loadout[existing].family = p.helix_loadout[slot].family
	p.helix_loadout[slot].family = fid
	return ""

static func set_cap(slot: int, cap: int, p) -> void:
	if slot >= 0 and slot < p.helix_loadout.size():
		p.helix_loadout[slot].cap = clampi(cap, 1, HelixDB.max_tier())

# Old careers may contain both keys. Read them without rewriting the save.
static func _career_kills(p, kind: String) -> int:
	var kills: Dictionary = p.stats.get("kills", {})
	return int(kills.get(kind, 0)) + (int(kills.get("runner", 0)) if kind=="drifter" else 0)
