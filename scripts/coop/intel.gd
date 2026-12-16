extends RefCounted
## Only direct interaction with the original can advance a retrieval objective.
## A forwarded file is a FIELD OS copy and never becomes proof of possession.
const Archive := preload("res://scripts/world/whiteout/archive.gd")
var originals := {}
var copies := {}

static func dispatch(profile: Node) -> String:
	for task in Archive.CASES:
		if not profile.has_discovery(task[0]):
			return task[0]
	return ""

static func allowed(id: String, assignment: String) -> bool:
	if not RecordNote.RECORDS.has(id):
		return false
	for task in Archive.CASES:
		if task[0]==id:
			return id==assignment
	return true

func read(slot: String, id: String, assignment: String) -> bool:
	if not allowed(id,assignment) or id in originals.get(slot,[]):
		return false
	originals.get_or_add(slot,[]).append(id)
	return true

func forward(sender: String, recipient: String, id: String) -> bool:
	if sender==recipient or id not in originals.get(sender,[]) or id in originals.get(recipient,[]) or id in copies.get(recipient,[]):
		return false
	copies.get_or_add(recipient,[]).append(id)
	return true

func result(slot: String, extracted: bool) -> Dictionary:
	var ids: Array = originals.get(slot,[]).duplicate()
	return {"discoveries":ids if extracted else [],"discoveries_lost":[] if extracted else ids}
