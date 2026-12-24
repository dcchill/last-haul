extends "city_access.gd"
## A local exercise on the live map. The radio, field files and departure
## all use the same raid and tablet records as a regular foot extraction.
const Post := preload("res://scripts/world/badlands/call_post.gd")
const Network := preload("city_nav.gd")
const ID := "deane_radio"
const NEED := "Copy both plans at Franklin Coil"
const FILES := ["credential/main_1787_service","plan/main_1787","plan/main_1787_floor_loft"]
var beacon: ExtractionPoint
var hunter: Infected
var raid: Raid


func _street(at: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.4,at-Vector3.UP*2.,1)
	var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < .85:
		return Vector3.INF
	return hit.position


func _marking() -> bool:
	# The pavement slopes both along the block and toward the drain.
	# Project the existing departure circle onto its real collision.
	var paint := MeshKit.new()
	for i in 24:
		var strip := []
		for corner: Vector2 in [Vector2(-.41,-.058),Vector2(.41,-.058),Vector2(.41,.058),Vector2(-.41,.058)]:
			var a := (float(i)+corner.x)*TAU/24.
			var p := beacon.zone_pos()+Vector3(cos(a),0,sin(a))*(beacon.radius+corner.y)
			var surface := _street(p)
			if not surface.is_finite():
				return false
			strip.append(beacon.to_local(surface)+Vector3.UP*.012)
		paint.poly(Post.YELLOW,strip,Vector3.UP)
	var ring := beacon.get_node("ZoneMark") as MeshInstance3D
	ring.mesh = paint.build()
	return true


func install(session: Raid, market: Node3D, encounter: bool) -> bool:
	raid = session
	var post := _street(market.to_global(Network.RADIO_BASE))
	var centre := _street(market.to_global(Network.RADIO_BASE + Vector3.BACK*1.65))
	if not post.is_finite() or not centre.is_finite():
		return false
	beacon = raid.zone.extraction(ID,"Deane Market",post,centre-post,NEED,1.48)
	Post.fit(raid.zone,beacon,1,market.global_basis.z)
	if not _marking():
		return false
	var body := StaticBody3D.new()
	body.name = "RadioCabinet"
	body.set_meta("surface","metal")
	body.basis = market.global_basis
	beacon.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.62,1.35,.54)
	shape.position.y = .675
	shape.shape = box
	body.add_child(shape)
	if not encounter:
		return true
	var roost := market.to_global(Vector3(1.15,0,-7.7))
	var map := raid.get_world_3d().navigation_map
	if raid.routes.closest(map,roost).distance_to(roost) > .4:
		return false
	hunter = raid.spawn_infected("stalker",roost,[],true)
	return hunter != null


func visible_assignments() -> Array:
	var result := super()
	var cove := raid.zone is ZoneWoodlands
	if result.is_empty():
		return [{"id":"puas_downtown/coil_plans","source":"Franklin Coil","title":"Shop plans",
			"location":"Juniper Lunch","state":"Find the service pass",
			"description":"From Deane Market, follow East Main %s to Juniper Lunch. At the register, download the service pass in Network." % ("south" if cove else "west"),
			"objectives":[{"progress":"Service pass   0/1"}],"actions":["track"]}]
	var assignment: Dictionary = result.front()
	if assignment.state == "In progress":
		assignment.description = "At Franklin Coil beside Juniper, release the front door in Network. Copy both plans at dispatch."
	elif assignment.state == "Copied":
		assignment.description = "Return %s along the shops. Signal at the radio outside Deane Market and stay inside the painted circle." % ("north" if cove else "east")
		assignment.objectives.append({"progress":"Extract at Deane Market"})
	return result


func tick() -> void:
	var files: Dictionary = Profile.tablet.files
	if files.has_all(FILES):
		if beacon.state == "locked" and visible_assignments().front().state == "Copied":
			beacon.unlock()
			raid.notify("Plans copied. Signal at the radio outside Deane Market.")
	elif beacon.state in ["calling","available"]:
		# Files can be removed from the tablet even during the countdown.
		# Leave the terminals live for another visit. A lost copy cannot
		# settle a successful extraction.
		beacon.requirement = NEED if files.has(FILES[0]) else "Download the pass at Juniper Lunch"
		beacon.state = "locked"
		beacon.light.light_color = Color(1.,.25,.15)
		beacon.light.light_energy = .26
		beacon.state_changed.emit()
		raid.notify(beacon.requirement,"danger")
