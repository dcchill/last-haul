extends RecordNote
## One physical collection, including its receiver. A field copy never fires
## RecordNote's research awards or changes an existing intelligence objective.
const Evidence := preload("res://scripts/lore/evidence.gd")
const Props := preload("res://scripts/lore/evidence_props.gd")

var records := []
var radio_ids := []
var screen: Node
var speaker: Vector3
var site: String

func build(key: String, entries: Array) -> void:
	site = key
	name = "Evidence_" + key
	records = entries
	for entry in entries:
		# A local receiver can carry an existing archival loop. It still belongs
		# to the originating site and isn't copied with the posted documents.
		if entry.has("broadcast") and Evidence.voiced(entry.broadcast):
			radio_ids.append(entry.broadcast)
		if entry.kind == "document" and record_id == "":
			record_id = entry.id
		elif entry.kind == "radio":
			radio_ids.append(entry.id)
	var art := Props.build(key, entries)
	add_child(art)
	var size: Vector3 = art.get_meta("size")
	speaker = art.get_meta("speaker", art.get_meta("focus"))
	# Box follows the case or table, avoiding thin projecting handles, aerials
	# and paper tabs. Reserve the solid footprint before navigation is baked.
	var solid := StaticBody3D.new()
	solid.set_meta("surface", "wood" if site in ["farm", "quarters", "housing"] else "metal")
	solid.set_meta("thickness", .035)
	add_child(solid)
	var height := minf(.84, size.y * .82)
	_box(solid, Vector3.UP * height * .5, Vector3(size.x * .90, height, size.z * .86))
	var target := Area3D.new()
	target.collision_layer = 1 << 4
	target.collision_mask = 0
	target.monitoring = false
	add_child(target)
	_box(target, Vector3.UP * size.y * .50, size)

func _box(body: CollisionObject3D, center: Vector3, size: Vector3) -> void:
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	collision.position = center
	body.add_child(collision)

func get_prompt(p) -> String:
	if not screen:
		return ""
	# A host who already extracted has a closed tablet. The guest's focus
	# still belongs to the active guest and is checked on their own actor.
	if p is Player and p.remote and Coop.authority():
		if p.dead or p.down or p.ui_open or p.seated() or p.condition.using_item() or p.traversing() or p.swimming():
			return ""
		return "Inspect  /  " + Evidence.record(record_id).label
	if not screen.can_open():
		return ""
	if has_meta("receiver_fault"):
		return "Restart receiver  /  " + Evidence.record(record_id).label
	var verb := "Revisit" if record_id in Profile.tablet.evidence else "Inspect"
	return "%s  /  %s" % [verb, Evidence.record(record_id).label]

func interact(p) -> void:
	if not screen or p.ui_open or not screen.can_open():
		return
	if not Evidence.copy(records):
		screen.svc.notify("Field copy failed. Check save storage and try again.", true)
		return
	if p is Player and Profile.raid_in_progress:
		log_visit(p)
	Evidence.stop()
	screen.open_evidence(record_id)

func log_visit(p: Player) -> void:
	var visited: Array = p.get_meta("visited_desks",[])
	if site not in visited:
		visited.append(site)
		p.set_meta("visited_desks",visited)
