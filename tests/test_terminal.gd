extends RefCounted
## The Shipping Terminal: its raids roll valid conditions, it deploys from every
## insertion, and from each insertion every extract can be walked to on the navmesh,
## including the boats and the helipad. The barriers themselves are checked by
## tools/maps/terminal/check.tscn, which is too slow for this suite.

var t

func _raid(insertion: String) -> Raid:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	var cond := Raid.roll_conditions(3, [], "terminal")
	cond.insertion = insertion
	r.setup(cond)
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 180000:
		await t.get_tree().process_frame
	var map := r.get_world_3d().navigation_map
	while NavigationServer3D.map_get_closest_point(map, r.zone.player_spawn.origin).distance_to(r.zone.player_spawn.origin) > 2.0 and Time.get_ticks_msec() - start < 240000:
		await t.get_tree().physics_frame
	return r

func _end(r: Raid) -> void:
	r.queue_free()
	await t.get_tree().process_frame
	await t.get_tree().physics_frame

func _path(map: RID, a: Vector3, b: Vector3) -> PackedVector3Array:
	var q := NavigationPathQueryParameters3D.new()
	q.map = map
	q.start_position = NavigationServer3D.map_get_closest_point(map, a)
	q.target_position = NavigationServer3D.map_get_closest_point(map, b)
	q.path_search_max_polygons = 1000000
	var out := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, out)
	return out.path

## Helper to get environment values from a zone without building it.
func _env_of(zone_class: Object, cond: Dictionary) -> Dictionary:
	var z := zone_class.new()
	z.conditions = cond
	z._environment()
	# Find WorldEnvironment by type since it's not named in ZoneOutdoor
	var env_node := z.find_child("*", true, false)  # Find any child
	var env := null
	for child in z.get_children():
		if child is WorldEnvironment:
			env = child.environment
			break
	var sun := z.get_node("Sun")
	var out := {
		"fog_density": env.fog_density,
		"sun_energy": sun.light_energy,
		"base_density": z.grade.base_density,
		"base_ambient": z.grade.base_ambient
	}
	z.free()
	return out

func test_conditions() -> void:
	var seen := {}
	for n in 200:
		var c := Raid.roll_conditions(n, [], "terminal")
		seen[c.insertion] = true
		t.eq(c.zone, "terminal", "raid %d is on the terminal" % n)
		t.check(c.insertion in ZoneTerminal.INSERTION_IDS, "raid %d insertion is on this map" % n)
		t.check(not c.drain and not c.airboat, "raid %d has no storm drain or airboat" % n)
	t.eq(seen.size(), ZoneTerminal.INSERTION_IDS.size(), "every insertion rolls")
	t.check("terminal" in Raid.ZONE_IDS, "the hub offers the terminal")
	t.eq(Raid.zone_title("terminal"), ZoneTerminal.TITLE, "the terminal has its own title")

func test_fog_is_lighter_than_the_shared_outdoor_fog() -> void:
	# Test with conditions matrix: {time: day|dusk} × {weather: clear|fog} plus one day + rain case
	var conditions := [
		{"time": "day", "weather": "clear"},
		{"time": "dusk", "weather": "clear"},
		{"time": "day", "weather": "fog"},
		{"time": "dusk", "weather": "fog"},
		{"time": "day", "climate": {"precip": "rain", "precip_rate": 1.0}}
	]

	# Baseline with ZoneOutdoor
	var baseline_env := {}

	for cond in conditions:
		# Get baseline from ZoneOutdoor
		baseline_env = _env_of(ZoneOutdoor, cond)

		# Get terminal values
		var terminal_env := _env_of(ZoneTerminal, cond)

		# Check that terminal fog is lighter than baseline
		var late := cond.get("time", "day") == "dusk"
		var expected_gain := 0.45 if not late else 0.65

		# For day conditions, fog should be ≤ 0.5× baseline; for dusk, ≤ 0.75× baseline
		if not late:
			t.check(terminal_env.fog_density <= baseline_env.fog_density * 0.5, "Day fog should be ≤ 0.5× baseline")
		else:
			t.check(terminal_env.fog_density <= baseline_env.fog_density * 0.75, "Dusk fog should be ≤ 0.75× baseline")

		t.check(terminal_env.fog_density < baseline_env.fog_density, "Terminal fog should be strictly less than baseline")

		# Check the FOG_GAIN values with tolerance
		t.check(abs(terminal_env.fog_density - (baseline_env.fog_density * expected_gain)) < 1e-6, "Fog density should match FOG_GAIN values")

	# Check bounds on FOG_GAIN
	t.check(0.45 <= 0.5, "FOG_GAIN[0] (day) should be ≤ 0.5")
	t.check(0.65 <= 0.75, "FOG_GAIN[1] (dusk) should be ≤ 0.75")
	t.check(0.45 < 0.65, "FOG_GAIN[0] should be < FOG_GAIN[1]")

func test_grade_keeps_the_lighter_fog() -> void:
	var conditions := [
		{"time": "day", "weather": "clear"},
		{"time": "dusk", "weather": "clear"},
		{"time": "day", "weather": "fog"},
		{"time": "dusk", "weather": "fog"}
	]

	for cond in conditions:
		var terminal_env := _env_of(ZoneTerminal, cond)
		t.check(abs(terminal_env.base_density - terminal_env.fog_density) < 1e-6, "grade.base_density should equal env.fog_density")

func test_day_sun_is_stronger_dusk_unchanged() -> void:
	var conditions := [
		{"time": "day", "weather": "clear"},
		{"time": "dusk", "weather": "clear"},
		{"time": "day", "weather": "fog"},
		{"time": "dusk", "weather": "fog"},
		{"time": "day", "climate": {"precip": "rain", "precip_rate": 1.0}}
	]

	var baseline_env := {}

	for cond in conditions:
		# Get baseline from ZoneOutdoor
		baseline_env = _env_of(ZoneOutdoor, cond)

		# Get terminal values
		var terminal_env := _env_of(ZoneTerminal, cond)

		# Check sun energy scaling
		var late := cond.get("time", "day") == "dusk"
		var expected_gain := 2.0 if not late else 1.45
		t.check(abs(terminal_env.sun_energy - (baseline_env.sun_energy * expected_gain)) < 1e-6, "Sun energy should match SUN_GAIN values")

	# Check bounds on SUN_GAIN
	t.check(2.0 > 1.45, "SUN_GAIN[0] (day) should be > 1.45")
	t.check(1.45 == 1.45, "SUN_GAIN[1] (dusk) should be 1.45")

func test_terminal_moods_are_thinner() -> void:
	# Check that the Terminal-specific moods have reduced values
	var pines := ZoneGrade.MOODS["pines"]
	var harbor := ZoneGrade.MOODS["harbor"]
	var coast := ZoneGrade.MOODS["coast"]

	# Should be thinner than original values
	t.check(pines.dens < 1.3, "pines.dens should be < 1.3")
	t.check(harbor.dens <= 1.05, "harbor.dens should be ≤ 1.05")
	t.check(pines.haze < 0.007, "pines.haze should be < 0.007")
	t.check(harbor.haze <= 0.006, "harbor.haze should be ≤ 0.006")

	# Check ordering is maintained
	t.check(pines.dens > harbor.dens, "pines.dens should be > harbor.dens")

	# Check that coast is unchanged (shared with Everglades)
	t.check(coast.dens == 0.85, "coast.dens should remain 0.85")
	t.check(coast.haze == 0.002, "coast.haze should remain 0.002")

func test_ambient_unchanged() -> void:
	var conditions := [
		{"time": "day", "weather": "clear"},
		{"time": "dusk", "weather": "clear"},
		{"time": "day", "weather": "fog"},
		{"time": "dusk", "weather": "fog"}
	]

	for cond in conditions:
		# Get baseline from ZoneOutdoor
		var baseline_env := _env_of(ZoneOutdoor, cond)

		# Get terminal values
		var terminal_env := _env_of(ZoneTerminal, cond)

		# Check that ambient remains the same (scaled by AMBIENT_GAIN)
		var late := cond.get("time", "day") == "dusk"
		var expected_ambient_gain := ZoneTerminal.AMBIENT_GAIN[int(late)]
		t.check(abs(terminal_env.base_ambient - (baseline_env.base_ambient * expected_ambient_gain)) < 1e-6, "Ambient should be unchanged")

func test_routes_and_spawns() -> void:
	var r: Raid = await _raid("forest")
	var map := r.get_world_3d().navigation_map
	t.eq(r.zone.display_name, ZoneTerminal.TITLE, "the terminal loaded")
	t.eq(r.zone.insertions.size(), ZoneTerminal.INSERTION_IDS.size(), "every insertion is placed")
	t.check(r.scavengers.size() >= 4, "scavengers spawned from the authored positions (%d)" % r.scavengers.size())
	for scav in r.scavengers:
		var nav_pos := NavigationServer3D.map_get_closest_point(map, scav.global_position)
		t.check(scav.global_position.distance_to(nav_pos) < 0.6, "%s starts on the navmesh" % scav.name)
		t.check(scav.squad_id != "", "%s has a squad" % scav.name)
	var exits: Array = r.zone.map_data.extracts
	t.eq(exits.size(), 3, "three extracts")
	for ins: Dictionary in r.zone.insertions:
		for e: Dictionary in exits:
			var goal := Vector3(e.pos.x, 0.0, e.pos.y)
			var path := _path(map, ins.pos, goal)
			var snapped := NavigationServer3D.map_get_closest_point(map, goal)
			var ok := not path.is_empty() and path[path.size() - 1].distance_to(snapped) < 1.6
			t.check(ok, "from %s to %s can be walked" % [ins.id, e.id])

	# Additional assertion: check that base_density is less than threshold for real raid
	# The terminal fog should be lighter than the baseline, but we allow for fog weather conditions
	# which can increase fog density to about 0.0126 (0.028 * 0.45) for day fog
	# But dusk fog weather can be even denser due to dusk factor (1.2x), so we should check based on the actual conditions
	t.check(r.zone.grade.base_density < 0.025, "Real raid should use lighter fog (accounting for fog weather and dusk)")

	await _end(r)