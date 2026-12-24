extends RefCounted
## Keep the field record in the existing inventory tag. The co-op manifest
## accepts tags, but rejects free-form names in a deployment loadout.
const SPECIES := {"deer":"Deer", "boar":"Boar", "dog":"Feral dog", "wolf":"Gray wolf"}
const STAGES := ["", "Early", "Advanced", "Extreme"]

static func make(ticket: String, species: String, level: int) -> String:
	return "%s/%s/%d" % [ticket,species,level]

static func label(id: String, tag: String) -> String:
	var fields := tag.split("/")
	if fields.size() != 3 or not SPECIES.has(fields[1]):
		return ""
	if id == "bio_wildlife_apex":
		return "Gray wolf · Apex sample" if fields[1] == "wolf" and fields[2] == "3" else ""
	if (id == "bio_wildlife" and fields[2] == "1") or (id == "bio_wildlife_advanced" and fields[2] in ["2","3"]):
		return "%s · %s tissue" % [SPECIES[fields[1]],STAGES[int(fields[2])]]
	return ""

static func current(id: String, tag: String, ticket: String) -> bool:
	return not ticket.is_empty() and tag.get_slice("/",0) == ticket and not label(id,tag).is_empty()
