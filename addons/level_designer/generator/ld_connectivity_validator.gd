class_name LDConnectivityValidator
extends RefCounted
## Validates layout reachability, room accessibility, and graph connectivity.

class ValidationResult:
	var is_valid: bool = true
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var unreachable_room_ids: Array[String] = []
	var isolated_room_ids: Array[String] = []
	var broken_stairwells: Array[String] = []
	var total_rooms_checked: int = 0
	var accessible_rooms_count: int = 0

	func to_string() -> String:
		var s := "Validation: %s (%d/%d accessible)\n" % [
			"PASS" if is_valid else "FAIL",
			accessible_rooms_count,
			total_rooms_checked
		]
		for e in errors:
			s += "  [ERROR] %s\n" % e
		for w in warnings:
			s += "  [WARN] %s\n" % w
		return s

static func validate(layout: LDLayout) -> ValidationResult:
	var res := ValidationResult.new()
	if layout == null or layout.floors.is_empty():
		res.is_valid = false
		res.errors.append("Layout is null or has no floors.")
		return res

	var all_rooms := layout.get_all_rooms()
	res.total_rooms_checked = all_rooms.size()

	if all_rooms.is_empty():
		res.warnings.append("Layout has no rooms.")
		return res

	# Find entry rooms (rooms marked entrance or with exterior openings)
	var entry_room_ids: Array[String] = []
	for r in all_rooms:
		if r.room_type == "entrance":
			entry_room_ids.append(r.id)

	# Also check openings marked is_exterior
	for fl in layout.floors:
		for op in fl.openings:
			if op.is_exterior and not op.room_a_id.is_empty():
				if not op.room_a_id in entry_room_ids:
					entry_room_ids.append(op.room_a_id)

	if entry_room_ids.is_empty():
		res.warnings.append("No entrance room or exterior door identified. Using first room as root.")
		entry_room_ids.append(all_rooms[0].id)

	# Build adjacency graph: room_id -> Array of neighbor room_ids
	var graph: Dictionary = {} # room_id -> Array[String]
	for r in all_rooms:
		graph[r.id] = []

	for fl in layout.floors:
		# Direct room-to-room doors
		for op in fl.openings:
			if op.type != LDTypes.OpeningType.WINDOW: # Windows do not count as primary circulation
				if not op.room_a_id.is_empty() and not op.room_b_id.is_empty():
					if graph.has(op.room_a_id) and graph.has(op.room_b_id):
						if not op.room_b_id in graph[op.room_a_id]:
							graph[op.room_a_id].append(op.room_b_id)
						if not op.room_a_id in graph[op.room_b_id]:
							graph[op.room_b_id].append(op.room_a_id)

		# Corridor-connected rooms
		for cor in fl.corridors:
			var c_rooms := cor.connected_room_ids
			for i in range(c_rooms.size()):
				for j in range(i + 1, c_rooms.size()):
					var ra: String = c_rooms[i]
					var rb: String = c_rooms[j]
					if graph.has(ra) and graph.has(rb):
						if not rb in graph[ra]:
							graph[ra].append(rb)
						if not ra in graph[rb]:
							graph[rb].append(ra)

	# Inter-floor stairwell connections
	for st in layout.stairwells:
		var r_from: LDRoom = null
		var r_to: LDRoom = null
		if st.from_floor >= 0 and st.from_floor < layout.floors.size():
			for r: LDRoom in layout.floors[st.from_floor].rooms.values():
				if r.rect.intersects(st.rect):
					r_from = r
					break
		if st.to_floor >= 0 and st.to_floor < layout.floors.size():
			for r: LDRoom in layout.floors[st.to_floor].rooms.values():
				if r.rect.intersects(st.rect):
					r_to = r
					break
		if r_from != null and r_to != null:
			if not r_to.id in graph[r_from.id]:
				graph[r_from.id].append(r_to.id)
			if not r_from.id in graph[r_to.id]:
				graph[r_to.id].append(r_from.id)
		else:
			res.warnings.append("Stairwell %s does not connect two overlapping rooms across floors %d and %d." % [st.id, st.from_floor, st.to_floor])

	# BFS from entry rooms
	var visited: Dictionary = {}
	var queue: Array[String] = []
	for entry_id in entry_room_ids:
		visited[entry_id] = true
		queue.append(entry_id)

	while not queue.is_empty():
		var curr := queue.pop_front()
		var neighbors: Array = graph.get(curr, [])
		for n_id: String in neighbors:
			if not visited.has(n_id):
				visited[n_id] = true
				queue.append(n_id)

	res.accessible_rooms_count = visited.size()

	for r in all_rooms:
		if not visited.has(r.id):
			res.unreachable_room_ids.append(r.id)
			var n_count: int = graph.get(r.id, []).size()
			if n_count == 0:
				res.isolated_room_ids.append(r.id)
				res.errors.append("Room '%s' (%s, Floor %d) has no doorways or corridor connections." % [r.name, r.room_type, r.floor_index + 1])
			else:
				res.errors.append("Room '%s' (%s, Floor %d) is partitioned and cannot be reached from the entrance." % [r.name, r.room_type, r.floor_index + 1])

	if not res.errors.is_empty():
		res.is_valid = false

	return res
