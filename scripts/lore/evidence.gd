extends RefCounted
## The registry is shared between the world and FIELD OS. Only stable IDs go in
## the profile. The receiver belongs to the current deployment or bunker.
const FILE := "res://data/lore/evidence.json"
const AUDIO := "res://assets/lore/radio/%s.ogg"
static var _index := {}
static var _receiver: WeakRef

static func catalogue() -> Dictionary:
	if _index.is_empty():
		var rows = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if rows is Array:
			for row in rows:
				if _index.has(row.id):
					push_error("Duplicate field record " + row.id)
					continue
				_index[row.id] = row
	return _index

static func record(id: String) -> Dictionary:
	return catalogue().get(id, {})

static func discovered() -> Array:
	var ids := []
	for id in Profile.tablet.evidence:
		if id is String and catalogue().has(id) and id not in ids:
			ids.append(id)
	return ids

## Field copies are observations, never inventory items or objective unlocks.
## Checkpoint against the departure snapshot so a crash can't save raid loot.
static func copy(records: Array) -> bool:
	var saved: Array = Profile.tablet.evidence
	var old_size := saved.size()
	for row in records:
		if catalogue().has(row.id) and row.id not in saved:
			saved.append(row.id)
	if saved.size() == old_size:
		return true
	var success := Profile.checkpoint_character() if Profile.raid_in_progress else Profile.save()
	if not success:
		saved.resize(old_size)
	return success

static func voiced(id: String) -> bool:
	return record(id).get("kind") == "radio" and ResourceLoader.exists(AUDIO % id, "AudioStream")

static func attach(receiver: Node) -> void:
	_receiver = weakref(receiver)

static func receiver() -> Node:
	return _receiver.get_ref() if _receiver else null

static func current() -> String:
	var device := receiver()
	return device.playing_id if device else ""

static func play(id: String) -> void:
	var device := receiver()
	if device and id in discovered() and record(id).kind == "radio":
		device.replay(id)

static func stop() -> void:
	var device := receiver()
	if device:
		device.stop()
