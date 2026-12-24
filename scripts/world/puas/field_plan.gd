extends RefCounted
## Same chart, map coordinate convention and download path as Woodlands
## Elementary. Only the accessible ground floor is present in the shop file.
const PATH := "res://assets/puas/wharf_plan.res"
const SCALE := 64
const ROOM := Color("263e41")
const WALL := Color("80948e")
const PORTAL := Color("f1c37a")


static func _fill(image: Image, bounds: Rect2, area: Rect2, color: Color) -> void:
	var start := Vector2i(((area.position - bounds.position) * SCALE).round())
	var end := Vector2i(((area.end - bounds.position) * SCALE).round())
	image.fill_rect(Rect2i(start, end - start), color)


static func bake(manifest: Dictionary, bounds: Rect2) -> bool:
	var image := Image.create(roundi(bounds.size.x * SCALE), roundi(bounds.size.y * SCALE),
		false, Image.FORMAT_RGB8)
	image.fill(WALL)
	var listed := {}
	for room: Dictionary in manifest.rooms:
		if not room.reachable:
			continue
		if room.floor != manifest.floors[0].id:
			push_error("The wharf ground survey cannot expose another level")
			return false
		var box: Array = room.rect
		var area := Rect2(box[0], box[1], box[2] - box[0], box[3] - box[1])
		if not bounds.encloses(area):
			return false
		listed[room.id] = true
		_fill(image, bounds, area, ROOM)
	for o: Dictionary in manifest.openings:
		if o.b not in listed or o.state == "sealed" or (o.a != "exterior" and o.a not in listed):
			continue
		var glazing: bool = o.kind in ["window", "shopfront"]
		var span := Vector2(o.width, .11 if glazing else .52)
		if o.wall in ["east", "west"]:
			span = Vector2(span.y, span.x)
		var center := Vector2(o.at[0], o.at[2])
		# The shop vestibule is open to the sidewalk up to the inner door.
		if o.a == "exterior" and o.wall == "front" and not glazing:
			_fill(image, bounds, Rect2(center - Vector2(span.x * .5, 0),
				Vector2(span.x, bounds.end.y - center.y)), Color("142526"))
		_fill(image, bounds, Rect2(center - span * .5, span), Color("9de4e8") if glazing else PORTAL)
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	texture.set_meta("puas_plan", JSON.stringify(manifest).sha256_text())
	return ResourceSaver.save(texture, PATH, ResourceSaver.FLAG_COMPRESS) == OK


static func install(host: Node3D, manifest: Dictionary, bounds: Rect2) -> bool:
	var chart := load(PATH) as Texture2D
	if not chart or chart.get_meta("puas_plan", "") != JSON.stringify(manifest).sha256_text():
		return false
	for fixture: Dictionary in manifest.fixtures:
		if fixture.id != "till":
			continue
		var station := preload("res://scripts/field_os/station.gd").new()
		station.name = "ShopRegister"
		station.station_id = manifest.title + " / Register"
		station.sector = manifest.id
		var origin := Vector3(fixture.at[0], fixture.at[1], fixture.at[2])
		station.position = origin + Basis(Vector3.UP, deg_to_rad(fixture.yaw)) * Vector3(-.24, 1.42, 1.32)
		station.coverage_m = 2.35
		station.powered = true
		station.catalog["plan/" + manifest.id] = {"type": "floorplan", "title": manifest.title + " / Ground",
			"path": PATH, "sector": manifest.id, "zone": "puas_wharf", "mb": 1, "seconds": 2.0,
			"bounds": [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y]}
		# Stock disposable profiles lack the reader. Keep the normal license and
		# installation steps instead of inserting files into the player's chart.
		station.catalog["software/plans"] = {"type": "software", "title": "Plan reader",
			"app": "Plan reader", "mb": 9, "seconds": 3.0}
		host.add_child(station)
		return true
	return false
