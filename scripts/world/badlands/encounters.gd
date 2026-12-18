extends RefCounted
## All patrols start on the graded streets. The only forces stationed at
## Ellis are its duty watch. Noise can still draw infected across the line.
const Watch := preload("res://scripts/world/badlands/watch.gd")
const HABITATS := {
	1: "mercy", 2: "exchange", 3: "freight", 4: "yard", 6: "filters",
	7: "fuel", 8: "blackrock", 11: "processing", 12: "range", 13: "haven"
}

func place(zone: Zone, plan: Dictionary) -> void:
	var sites: Array = plan.sites
	for i: int in HABITATS:
		zone.landmarks[HABITATS[i]] = _center(sites[i])
	if zone.conditions.get("population") == "none":
		return
	var raid := zone.get_parent() as Raid
	if raid and Coop.authority():
		# The recovery teams already have orders to engage at both claims.
		raid.redline_alert = true
		raid.ready_to_play.connect(_deploy_watch.bind(raid, _center(sites[0])), CONNECT_ONE_SHOT)
	for i: int in HABITATS:
		var center := _center(sites[i])
		zone.spawn(center + Vector3.LEFT * 78, ["drifter"], sites[i][0],
			[center + Vector3.RIGHT * 67])
	# A second infected route on the long north-south streets.
	for i in [1, 4, 11, 12, 13]:
		var north := _center(sites[i]) + Vector3.FORWARD * 67
		zone.spawn(north, ["drifter"], sites[i][0])
	for i in [3, 6, 11, 13]:
		_patrol(zone, sites[i], "stalker", -50, -5, .84)
	_patrol(zone, sites[4], "brute", -106, -37, .55)
	_patrol(zone, sites[12], "brute", 94, 42, .65)
	_patrol(zone, sites[8], "stalker", -78, -20, .84)
	for i in [3, 4, 8]:
		_patrol(zone, sites[i], "scavenger", 82, 32, .65)
	# At Sunfield two crews compete across the inverter yard. The intake
	# detail stays on the far side of the blind bend from the east insertion.
	_patrol(zone, sites[5], "scavenger", -87, -25, 1.0)
	_patrol(zone, sites[5], Redline.FACTION, 48, -13, 1.0)
	_patrol(zone, sites[5], Redline.FACTION, 65, 5, 1.0)
	_patrol(zone, sites[9], Redline.FACTION, 4, -30, 1.0)
	_patrol(zone, sites[9], Redline.FACTION, 19, -14, 1.0)
	_patrol(zone, sites[10], "scavenger", -34, 24, .65)

static func _center(site: Array) -> Vector3:
	return Vector3(site[1], site[2], site[3])

func _patrol(zone: Zone, site: Array, kind: String, start: float, end: float, chance: float) -> void:
	var a := _center(site) + Vector3.RIGHT * start
	var b := _center(site) + Vector3.RIGHT * end
	if minf(a.distance_to(zone.player_spawn.origin), b.distance_to(zone.player_spawn.origin)) < 90.0:
		return
	var squad := kind + "_" + str(site[0]) if kind in ["scavenger", Redline.FACTION] else ""
	zone.spawn(a, [kind], site[0], [b, a], false, 72, chance, squad)

static func _deploy_watch(raid: Raid, court: Vector3) -> void:
	var offenders := {}
	for side in [-1, 1]:
		var post := court + Vector3(side * 31, 0, -19)
		var turn := court + Vector3(side * 11, 0, -22)
		var guard := Watch.new()
		guard.offenders = offenders
		guard.setup(raid, {"pos": post, "patrol": [turn, post], "squad_id": "west_watch"},
			"rifle_m16_service" if side < 0 else "rifle_m4_carbine", hash([raid.conditions.seed, "watch", side]))
		raid.add_child(guard)
		raid.scavengers.append(guard)
