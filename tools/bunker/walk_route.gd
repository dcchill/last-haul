extends RefCounted
## Real physics input, no teleporting between checkpoints. Shared by tests and rendered review.

var failures: Array[String] = []
var reached: Array[String] = []
var positions: Array[Vector3] = []
var physics_ticks := 0
var travelled := 0.0

func walk(player: Player, target: Vector3, title: String, ticks := 1800) -> bool:
	if player.intent_override == null:
		player.intent_override = DPMIntent.new()
	for i in ticks:
		var delta := target - player.global_position
		var flat := Vector2(delta.x, delta.z)
		if flat.length() < 0.18 and absf(delta.y) < 0.28:
			player.intent_override.move = Vector2.ZERO
			reached.append(title)
			positions.append(player.global_position)
			return true
		player._yaw = atan2(-delta.x, -delta.z)
		player.intent_override.move = Vector2(0, -clampf(flat.length() / 0.7, 0.2, 1.0))
		var before := player.global_position
		await player.get_tree().physics_frame
		physics_ticks += 1
		travelled += before.distance_to(player.global_position)
	failures.append("%s: stopped at %s, expected %s" % [title, player.global_position, target])
	player.intent_override.move = Vector2.ZERO
	return false

func route(include_expansions := true) -> Array:
	var points: Array = [["Arrival", Vector3(37, 0, 20)], ["HallEntrance", Vector3(16, 0, 20)]]
	for shop in [["Materials", 2.0, true, 2.0, 0.0], ["ArmsDealer", 12.0, true, 14.0, 8.0], ["RandomGoods", 26.5, true, 26.5, 24.0], ["FoodWest", 31.5, true, 31.5, 29.0], ["Gunsmith", 39.0, true, 38.0, 34.0], ["FoodEast", 4.0, false, 6.0, 0.0], ["ApparelArmor", 12.0, false, 14.0, 8.0], ["Medical", 34.0, false, 34.0, 24.0]]:
		var id: String = shop[0]
		var z: float = shop[1]
		var west: bool = shop[2]
		var crossing: float = shop[3]
		var staff_crossing: float = shop[4] + 0.8
		var approach := 6.9 if west else 25.1
		var staff_edge := 4.3 if west else 27.7
		var edge := 9.3 if west else 22.7
		points.append_array([[id + "_Hall", Vector3(16, 0, crossing)], [id + "_Bypass", Vector3(edge, 0, crossing)], [id + "_DoorApproach", Vector3(edge, 0, z)], [id + "_Interaction", Vector3(approach, 0, z)], [id + "_CounterEnd", Vector3(approach, 0, staff_crossing)], [id + "_StaffAccess", Vector3(staff_edge, 0, staff_crossing)], [id + "_Shopkeeper", Vector3(4.1 if west else 27.9, 0, z)], [id + "_StaffReturn", Vector3(staff_edge, 0, staff_crossing)], [id + "_CounterReturn", Vector3(approach, 0, staff_crossing)], [id + "_PublicReturn", Vector3(approach, 0, z)]])
		if id == "Medical":
			points.append_array([["MedicalTreatmentApproach", Vector3(25.1, 0, 42.5)], ["MedicalTreatmentReturn", Vector3(approach, 0, z)]])
		points.append_array([[id + "_Return", Vector3(edge, 0, z)], [id + "_Clear", Vector3(edge, 0, crossing)], [id + "_HallReturn", Vector3(16, 0, crossing)]])
	points.append_array([["StairApproach", Vector3(9.3, 0, 18.3)], ["LowerFlightFoot", Vector3(7.5, 0, 18.3)], ["LowerFlightTop", Vector3(3.5, 2, 18.3)], ["ReturnLanding", Vector3(2.4, 2, 18.3)], ["LandingTurn", Vector3(2.4, 2, 21.7)], ["UpperFlightTop", Vector3(7.6, 4, 21.7)], ["UpperBalcony", Vector3(9.3, 4, 21.7)]])
	for direction in ["Clockwise", "Counterclockwise"]:
		var loop := [Vector3(9.3, 4, 1.5), Vector3(22.7, 4, 1.5), Vector3(22.7, 4, 42.5), Vector3(9.3, 4, 42.5), Vector3(9.3, 4, 21.7)]
		if direction == "Counterclockwise":
			loop = [Vector3(9.3, 4, 42.5), Vector3(22.7, 4, 42.5), Vector3(22.7, 4, 1.5), Vector3(9.3, 4, 1.5), Vector3(9.3, 4, 21.7)]
		for i in loop.size():
			points.append(["Balcony%s%d" % [direction, i], loop[i]])
	points.append_array([["QuartersApproach", Vector3(9.3, 4, 26.5)], ["StartingRoom", Vector3(4, 4, 26.5)], ["Expansion2", Vector3(4, 4, 31.5)], ["Expansion3", Vector3(4, 4, 36.5)], ["Expansion4", Vector3(4, 4, 41.5)], ["QuartersInternalReturn", Vector3(4, 4, 26.5)], ["QuartersExit", Vector3(9.3, 4, 26.5)], ["DescentApproach", Vector3(9.3, 4, 21.7)], ["UpperFlightDescent", Vector3(2.4, 2, 21.7)], ["LandingDescentTurn", Vector3(2.4, 2, 18.3)], ["LowerFlightDescent", Vector3(7.6, 0, 18.3)], ["HallReturn", Vector3(16, 0, 20)], ["SurfaceReturn", Vector3(37, 0, 20)]])
	if not include_expansions:
		points = points.filter(func(point): return point[0] not in ["Expansion2", "Expansion3", "Expansion4", "QuartersInternalReturn"])
	return points
