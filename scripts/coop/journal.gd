extends RefCounted
## Owner-local write ahead log. Keep the main v10 save at the last durable
## boundary throughout the raid. A receipt contains the complete next image,
## so replay never re-runs rewards, RNG, or the solo MIA migration.
const SCHEMA := 1
const ProfileLock := preload("res://scripts/coop/profile_lock.gd")
var base := ""
var record := {}
var error := ""

func _init(path: String) -> void:
	base = ProjectSettings.globalize_path(path) + ".coop"
	for slot in 2:
		var file := base + str(slot)
		if not FileAccess.file_exists(file):
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(file))
		if not parsed is Dictionary or not parsed.get("body") is String or parsed.body.sha256_text() != parsed.get("sum"):
			error = "Damaged co-op journal"
			continue
		var body = JSON.parse_string(parsed.body)
		if not body is Dictionary or body.get("schema") != SCHEMA or body.get("path") != base:
			error = "Incompatible co-op journal"
			continue
		if int(body.rev) > int(record.get("rev", 0)):
			record = body

func write(stage: String, raid: String, image: Dictionary, ticket := {}) -> bool:
	var rev := int(record.get("rev", 0)) + 1
	var next := {"schema": SCHEMA, "rev": rev, "raid": raid, "stage": stage,
		"path": base, "image": image, "pid": OS.get_process_id()}
	if stage=="prepared" and not ticket.is_empty():
		next.ticket = ticket
	var body := JSON.stringify(next, "", true, true)
	var file := base + str(rev % 2)
	var f := FileAccess.open(file + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"body": body, "sum": body.sha256_text()}))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok or DirAccess.rename_absolute(file + ".tmp", file) != OK:
		return false
	record = next
	return true

func prepare(raid: String, profile: Node, ticket := {}) -> bool:
	if error != "" or raid.is_empty() or record.get("raid") == raid or record.get("stage") in ["prepared","committed","abandoning"] or profile.raid_in_progress:
		return false
	if not profile.save() or not write("prepared", raid, profile.to_dict(),ticket):
		return false
	profile.coop_pending = true
	profile.begin_raid()
	return true

## Prepared v10 journals have no position overrides. Profile.from_dict
## handles their upgrade just like an ordinary v10 save. JSON numbers can
## arrive as floats, so compare values directly.
func _compatible_image(profile: Node) -> bool:
	var version = record.image.get("version")
	return version == profile.SAVE_VERSION or version == 10 or version == 11

## The new process must already own the profile writer. Take over the
## prepared entry before reconstructing the raid in memory.
func resume(profile: Node) -> bool:
	if error!="" or record.get("stage")!="prepared" or not record.get("ticket") is Dictionary or profile.coop_pending:
		return false
	if ProfileLock.writer_alive(int(record.pid)) or not _compatible_image(profile) or record.image.get("raid_in_progress",true):
		return false
	if not profile.claim_save() or not write("prepared",record.raid,record.image,record.ticket):
		return false
	profile.coop_pending = true
	profile.from_dict(record.image.duplicate(true))
	profile.begin_raid()
	return true

## A confirmed voluntary departure survives a lost request or acknowledgement.
## Use the ordinary MIA migration on a private image, never publish it early.
func abandon(raid: String, profile: Node) -> bool:
	if record.get("raid")!=raid or not profile.coop_pending or not profile.raid_in_progress:
		return false
	if record.stage=="abandoning":
		return true
	if record.stage!="prepared":
		return false
	var fallback = profile.get_script().new()
	fallback.coop_pending = true
	fallback.from_dict(profile.to_dict())
	var image: Dictionary = fallback.to_dict()
	fallback.free()
	return write("abandoning",raid,image)

func commit(raid: String, profile: Node, result: Dictionary) -> bool:
	if record.get("raid") != raid or not result.get("outcome") in ["died","mia","extracted"]:
		return false
	if record.stage == "acknowledged":
		return true
	if record.stage in ["prepared","abandoning"]:
		if not profile.coop_pending or not profile.raid_in_progress:
			return false
		profile.apply_raid_result(result)
		if not write("committed", raid, profile.to_dict()):
			return false
	return record.stage == "committed" and recover(profile, true)

func recover(profile: Node, own := false) -> bool:
	if error != "":
		return false
	if record.get("stage") not in ["prepared","committed","abandoning"]:
		return true
	if not own and ProfileLock.writer_alive(int(record.pid)):
		return false
	var committed: bool = record.stage == "committed"
	if not _compatible_image(profile) or record.image.get("raid_in_progress", true):
		return false
	if not profile._write_image(record.image):
		return false
	if own and not committed:
		profile.from_dict(record.image)
	if not write("acknowledged" if committed or record.stage=="abandoning" else "rolled_back", record.raid, {}):
		return false
	profile.coop_pending = false
	return true
