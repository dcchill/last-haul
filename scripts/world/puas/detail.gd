extends RefCounted
## A local, opt-in PEDS receiver. The compiler sees the same rooms, door swings
## and search positions as the raid, without adding editor pieces to the parcel.
const Compiler := preload("res://addons/peds/compiler.gd")
const Bundle := preload("res://addons/peds/bundle.gd")
const Receiver := preload("res://addons/peds/runtime.gd")
const PATH := "res://addons/peds/examples/puas_wharf.res"


static func _context(shell: Node3D, manifest: Dictionary) -> Node3D:
	var context := Node3D.new()
	context.name = "Program"
	shell.add_child(context)
	for room: Dictionary in manifest.rooms:
		if not room.reachable:
			continue
		var bounds: Array = room.rect
		var mark := MapRoom.new()
		mark.name = room.id
		mark.size = Vector2(bounds[2] - bounds[0], bounds[3] - bounds[1])
		mark.position = Vector3(bounds[0] + mark.size.x * .5, 0, bounds[1] + mark.size.y * .5)
		mark.recipe = room.use
		context.add_child(mark)
	for opening: Dictionary in manifest.openings:
		var marker: Node3D
		if opening.kind == "door":
			marker = MapDoor.new()
			marker.width = opening.width
			marker.height = opening.height
		else:
			marker = Node3D.new()
			marker.set_meta("peds_exclude", AABB(Vector3(-opening.width * .5, 0, -.2),
				Vector3(opening.width, opening.height, .4)).grow(.15))
		marker.name = opening.id
		marker.position = Vector3(opening.at[0], opening.at[1], opening.at[2])
		marker.rotation_degrees.y = 90 if opening.wall in ["east", "west"] else 0
		if marker is MapDoor:
			marker.position -= marker.basis.x * opening.width * .5
		context.add_child(marker)
	for socket: Dictionary in manifest.searches:
		var marker := Node3D.new()
		marker.name = "Loot_" + socket.id
		marker.position = Vector3(socket.at[0], socket.at[1], socket.at[2])
		context.add_child(marker)
	return context


static func bake(host: Node3D, manifest: Dictionary) -> bool:
	var shell := host.get_node_or_null("Shell") as Node3D
	if not shell or not shell.transform.is_equal_approx(Transform3D.IDENTITY):
		push_error("Expected an untransformed PEDS Shell in parcel space")
		return false
	var context := _context(shell, manifest)
	var compiler := Compiler.new()
	# Recently vacated shop. Keep all shelving and paths free of random debris.
	var bundle := compiler.bake(shell, {"map": "puas_wharf", "seed": int(manifest.seed),
		"climate": "woodlands", "usage": "commercial", "condition": "maintained",
		"grade": -.03, "budget": 0})
	context.free()
	if compiler.report.errors or compiler.report.skipped:
		push_error("PEDS compilation failed " + str(compiler.report))
		return false
	bundle.set_meta("puas_plan", JSON.stringify(manifest).sha256_text())
	return Bundle.save(PATH, bundle, compiler.report)


static func install(host: Node3D, manifest: Dictionary, raid: Raid, tier: int) -> bool:
	var shell := host.get_node_or_null("Shell") as Node3D
	if not shell or not Bundle.matches_manifest(PATH):
		return false
	var bundle := Bundle.read(PATH)
	if not bundle or bundle.get_meta("puas_plan", "") != JSON.stringify(manifest).sha256_text():
		return false
	var receiver := Receiver.new()
	receiver.name = "ParcelWear"
	raid.zone.add_child(receiver)
	if not receiver.install(shell, bundle, tier, raid.thermal) or receiver.warnings or receiver.materials.is_empty():
		push_error("Incomplete PEDS receiver " + str(receiver.warnings))
		receiver.rollback()
		receiver.queue_free()
		return false
	raid.ballistics.surface_impact.connect(receiver.impact)
	return true
