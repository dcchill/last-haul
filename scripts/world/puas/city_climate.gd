extends ThermalWorld
## The thermal grid remains in world space. Evaluate shelter in each room's
## own frame to avoid warming sidewalk corners and neighbouring properties.
class Chamber extends ThermalVolume:
	var inverse: Transform3D
	var local: AABB
	var footprint: PackedVector2Array
	func _init(record: Dictionary) -> void:
		super(record.aabb, ThermalDB.room_profile_for(record.kind), record.building + "/" + record.id)
		inverse = record.frame.affine_inverse()
		local = record.box
		footprint = record.footprint

	func weight(p: Vector3, edge: float) -> float:
		var q := inverse * p
		if q.y < local.position.y - .3 or q.y >= local.end.y:
			return 0.
		var lo := q - local.position
		var hi := local.end - q
		var d := minf(minf(lo.x,hi.x), minf(lo.z,hi.z))
		if d <= 0. or not Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),footprint):
			return 0.
		return Thermal.ramp(d, minf(edge, minf(local.size.x,local.size.z)*.5))


var rooms_by_id := {}


func _build_volumes(rooms: Array) -> void:
	var ordinary := rooms.filter(func(r): return not r.has("frame"))
	if ordinary:
		super(ordinary)
	for room: Dictionary in rooms:
		if not room.has("frame"):
			continue
		var volume := Chamber.new(room)
		rooms_by_id[volume.label] = volume
		add_volume(volume)
	for cell: Array in _cells.values():
		cell.sort_custom(func(a, b): return a.priority < b.priority)


func link_doors(doors: Array) -> void:
	super(doors.filter(func(d): return not d.has_meta("rooms")))
	for door: Door in doors:
		if not door.has_meta("rooms"):
			continue
		var links := []
		for key in door.get_meta("rooms"):
			if rooms_by_id.has(key):
				links.append(rooms_by_id[key])
		if door.is_open:
			_on_door_toggled(true, links)
		door.toggled.connect(_on_door_toggled.bind(links))
