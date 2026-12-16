extends Node
## Live-map validation of the native scav AI on a real zone, end to end through Godot:
## region graph, population, activation near the player, detection and real gunfire,
## deactivation when the player leaves, persistence of the record and its inventory,
## death with a lootable corpse, and abstract simulation with no body.
##
##   godot --headless --path . res://tools/scav_ai/validate.tscn -- --zone everglades [--out report.json]
##
## Exits 0 when every check passes. Uses a throwaway profile.

var _args := {}
var _raid: Raid
var _dir: ScavDirector
var _checks: Array = []
var _notes: Dictionary = {}

func _ready() -> void:
	Profile.save_path = "user://scav_validate_%d.json" % OS.get_process_id()
	_args = _parse(OS.get_cmdline_user_args())
	Profile.new_profile()
	var zone_id := String(_args.get("zone", "everglades"))
	_raid = Raid.new()
	_raid.headless_test = true
	var cond := Raid.roll_conditions(int(_args.get("raid", 3)), [], zone_id)
	cond["population"] = "medium"
	cond["time"] = "day"
	cond["weather"] = "clear"
	_raid.setup(cond)
	add_child(_raid)
	var t0 := Time.get_ticks_msec()
	while not _raid.started and Time.get_ticks_msec() - t0 < 240000:
		await get_tree().process_frame
	if not _raid.started:
		printerr("raid did not start")
		get_tree().quit(2)
		return
	_dir = _raid.scav_director
	_check(_dir != null, "native scav simulation is running on %s" % zone_id)
	if _dir == null:
		_finish()
		return
	# The Whiteout cold simulation also holds references to the infected.
	if zone_id == "whiteout":
		_raid.zone.population.sleepers.clear()
	_raid.clear_infected()
	await _graph_and_population()
	await _activation_and_combat()
	await _deactivation_and_persistence()
	await _death_and_corpse()
	await _abstract_life()
	_finish()

# ------------------------------------------------------------------ scenarios

func _graph_and_population() -> void:
	var g := _dir.graph
	_notes["regions"] = g.regions.size()
	_notes["links"] = g.links.size()
	_notes["graph_ms"] = g.build_ms
	_notes["graph_issues"] = Array(g.issues)
	_check(g.regions.size() >= 10, "region graph has %d regions" % g.regions.size())
	_check(g.links.size() >= g.regions.size() - 1, "region graph has %d links" % g.links.size())
	var unlinked := 0
	for i in g.issues:
		if String(i).contains("unlinked") or String(i).contains("cut off"):
			unlinked += 1
	_notes["records"] = _dir.sim.record_count()
	_check(_dir.sim.record_count() > 0, "%d scav records from the zone's spawns" % _dir.sim.record_count())
	var map := _raid.get_world_3d().navigation_map
	var off := 0
	for id in _dir.inventories:
		var p: Vector3 = _dir.sim.record_position(id)
		if p.distance_to(NavigationServer3D.map_get_closest_point(map, p)) > 1.5:
			off += 1
	_check(off == 0, "every record starts on the navmesh (%d off)" % off)
	var groups: Array = _dir.sim.list_groups()
	var sizes_ok := true
	for gr in groups:
		if int(gr.living) > 5:
			sizes_ok = false
	_notes["groups"] = groups.size()
	_check(sizes_ok, "%d groups, none larger than five" % groups.size())
	await _frames(30)

## Puts the player 60 m from the nearest group, then walks into view.
func _activation_and_combat() -> void:
	var target := _nearest_record_far_from_player(0.0, true)
	if target < 0:
		_check(false, "a living record to approach")
		return
	var squad := String(_dir.sim.squad_of(target))
	var rp: Vector3 = _dir.sim.record_position(target)
	var spot := _nav_point_near(rp, 60.0)
	_place_player(spot, rp)
	var t0 := int(_dir.stats.activations)
	await _frames(240)
	var bodies := _bodies_of(squad)
	_notes["activated"] = _dir.stats.activations - t0
	_check(not bodies.is_empty(), "squad %s has bodies at 60 m (%d)" % [squad, bodies.size()])
	var map := _raid.get_world_3d().navigation_map
	var ok := true
	for a in bodies:
		if a.global_position.distance_to(NavigationServer3D.map_get_closest_point(map, a.global_position)) > 1.0:
			ok = false
	_check(ok, "activated bodies stand on the navmesh")
	_check(_raid.scavengers.any(func(s): return bodies.has(s)), "bodies are listed in raid.scavengers")
	# The group has moved since activation. Use an actual sightline from a
	# living hostile and measure that individual's response, even in a busy raid.
	var observer: ScavAgent
	for a: ScavAgent in bodies:
		if not _raid.are_hostile(a, _raid.player):
			continue
		var near := _nav_point_near(a.global_position, 22.0)
		if absf(near.distance_to(a.global_position) - 22.0) > 3.0:
			continue
		_place_player(near, a.global_position)
		a._face(_raid.player.global_position)
		if _dir._body_sees(a, _raid.player):
			observer = a
			break
	_check(observer != null, "clear view of the player at approximately 22 m")
	if observer == null:
		return
	target = observer.record_id
	_notes["observer"] = target
	# Trigger the normal hearing path so a patrol has a reason to turn back
	# toward the player even if its next waypoint lies in the other direction.
	Stimuli.emit(_raid.player.global_position, 70.0, "gunshot", _raid.player)
	var shots0 := _shots()
	var rounds := observer.weapon_stack.rounds
	var personal := false
	var aware := false
	var hits0 := Profile.health
	var damaged := false
	for i in 60 * 25:
		Profile.health = 100.0
		Profile.injuries.clear()
		await get_tree().physics_frame
		if not is_instance_valid(observer) or observer.state == Scavenger.S.DEAD:
			break
		if observer._attack_node == _raid.player and observer._sees:
			aware = true
			if observer.weapon_stack.rounds < rounds and not observer.suppressing:
				personal = true
		rounds = observer.weapon_stack.rounds
		if i % 30 == 0:
			if _raid.player.condition != null and Profile.health < 100.0:
				damaged = true
		if personal and _shots() - shots0 >= 6:
			break
	var fired := _shots() - shots0
	_notes["shots"] = fired
	if not personal and is_instance_valid(observer):
		var snapshot: Dictionary = _dir.sim.inspect(target)
		_notes["missed_contact"] = {"action": snapshot.get("action"), "alert": snapshot.get("alert"), "memory": snapshot.get("memory"), "distance": observer.global_position.distance_to(_raid.player.global_position), "sees": _dir._body_sees(observer, _raid.player)}
	_check(aware, "the squad detects a player standing in the open at 22 m")
	_check(personal and fired > 0, "the observed scav fires back (%d shots across the raid)" % fired)
	_notes["player_damaged"] = damaged or hits0 != Profile.health

## Leaves, and checks the bodies go and the records keep their inventories.
func _deactivation_and_persistence() -> void:
	var physical: Array = []
	for id in _dir.agents:
		var a: ScavAgent = _dir.agents[id]
		if is_instance_valid(a) and a.state != Scavenger.S.DEAD:
			physical.append(id)
	if physical.is_empty():
		_check(false, "bodies to release")
		return
	var id: int = physical[0]
	var inv: ScavInventory = _dir.inventories[id]
	var mag_before: int = inv.weapon.rounds if inv.weapon != null else -1
	var far := _far_point(_dir.sim.record_position(id), 320.0)
	_place_player(far, far + Vector3.FORWARD)
	var released := false
	for i in 60 * 40:
		Profile.health = 100.0
		await get_tree().physics_frame
		if i % 30 == 0 and String(_dir.sim.rep_name(id)) == "abstract":
			released = true
			break
	_check(released, "a body far from the player is released to the abstract simulation")
	_check(not _dir.agents.has(id) or not is_instance_valid(_dir.agents.get(id)), "its body is gone")
	_check(_dir.inventories[id] == inv and (inv.weapon == null or inv.weapon.rounds == mag_before or inv.weapon.rounds >= 0), "its record keeps the same inventory")
	_notes["released"] = released

func _death_and_corpse() -> void:
	var target := _nearest_record_far_from_player(0.0)
	if target < 0:
		return
	var rp: Vector3 = _dir.sim.record_position(target)
	# Enter the forced activation radius even if this spot is on camera.
	_place_player(_nav_point_near(rp, 20.0), rp)
	await _frames(240)
	var a: ScavAgent = _dir.agents.get(target)
	if a == null or not is_instance_valid(a):
		_check(false, "a body to kill")
		return
	var info := DamageInfo.ballistic(500.0, 1.0, a.global_position + Vector3.UP, Vector3.FORWARD, _raid.player, "test")
	var squad := String(_dir.sim.squad_of(target))
	a.apply_damage(info)
	await _frames(10)
	_check(not _dir.sim.is_alive(target), "a killed body kills its record")
	_check(a.corpse != null and _dir.loot_ids.has(a.corpse.get_instance_id()), "the corpse is a loot target for other scavs")
	_check(a.corpse != null and not a.corpse.grid.is_empty(), "the corpse carries the record's inventory")
	var leader_ok := true
	for g in _dir.sim.list_groups():
		if String(g.key) == squad and int(g.living) > 0 and int(g.leader) == target:
			leader_ok = false
	_check(leader_ok, "a dead leader is replaced")

## Runs a minute with the player hidden far away: records live on with no body.
func _abstract_life() -> void:
	var far := _far_point(_raid.player.global_position, 0.0)
	_place_player(far, far + Vector3.FORWARD)
	var m0: Dictionary = _dir.sim.metrics()
	await _frames(60 * 60)
	var m1: Dictionary = _dir.sim.metrics()
	var decisions := int(m1.tiers.abstract.decisions) - int(m0.tiers.abstract.decisions)
	_notes["abstract_minute"] = {"decisions": decisions, "encounters": int(m1.encounters) - int(m0.encounters), "living": int(m1.living), "tick_median_ms": m1.window_median_ms, "tick_max_ms": m1.window_max_ms}
	_check(decisions > 0, "abstract records keep deciding (%d decisions)" % decisions)

# ------------------------------------------------------------------ helpers

func _shots() -> int:
	return int(_dir.stats.get("shots", 0))

func _bodies_of(squad: String) -> Array:
	var out: Array = []
	for id in _dir.agents:
		var a: ScavAgent = _dir.agents[id]
		if is_instance_valid(a) and a.state != Scavenger.S.DEAD and String(_dir.sim.squad_of(id)) == squad:
			out.append(a)
	return out

func _nearest_record_far_from_player(min_d: float, hostile_only := false) -> int:
	var pp := _raid.player.global_position
	var best := -1
	var best_d := INF
	for id in _dir.inventories:
		if not _dir.sim.is_alive(id):
			continue
		if hostile_only and _dir.factions_hostile(_dir.sim.faction_of(id), "player") != 1:
			continue
		var d: float = _dir.sim.record_position(id).distance_to(pp)
		if d >= min_d and d < best_d:
			best_d = d
			best = id
	return best

func _nav_point_near(p: Vector3, dist: float) -> Vector3:
	var map := _raid.get_world_3d().navigation_map
	var best := Vector3.INF
	var best_err := INF
	for i in 24:
		var a := TAU * i / 24.0
		var q := NavigationServer3D.map_get_closest_point(map, p + Vector3(cos(a), 0, sin(a)) * dist)
		var err := absf(q.distance_to(p) - dist)
		var space := _raid.get_world_3d().direct_space_state
		var ray := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.65, p + Vector3.UP * 1.55, 1 | (1 << 6))
		if not space.intersect_ray(ray).is_empty():
			err += 15.0 # prefer a spot with a clear view
		if err < best_err:
			best_err = err
			best = q
	return best

func _far_point(from: Vector3, min_d: float) -> Vector3:
	var b: Rect2 = _raid.zone.bounds
	var map := _raid.get_world_3d().navigation_map
	var best := from
	var best_score := -INF
	for ix in 7:
		for iz in 7:
			var raw := Vector3(b.position.x + b.size.x * (ix + 0.5) / 7.0, 0, b.position.y + b.size.y * (iz + 0.5) / 7.0)
			var q := NavigationServer3D.map_get_closest_point(map, raw)
			# As far as possible from every living record.
			var nearest := INF
			for id in _dir.inventories:
				if _dir.sim.is_alive(id):
					nearest = minf(nearest, _dir.sim.record_position(id).distance_to(q))
			if q.distance_to(from) >= min_d and nearest > best_score:
				best_score = nearest
				best = q
	return best

func _place_player(pos: Vector3, look_at: Vector3) -> void:
	var p := _raid.player
	p.global_position = pos + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	var d := look_at - pos
	if Vector2(d.x, d.z).length() > 0.1:
		p.rotation.y = atan2(-d.x, -d.z)

func _frames(n: int) -> void:
	for i in n:
		Profile.health = 100.0
		await get_tree().physics_frame

func _check(cond: bool, msg: String) -> void:
	_checks.append({"ok": cond, "msg": msg})
	print(("PASS  " if cond else "FAIL  ") + msg)

func _finish() -> void:
	var failed := _checks.filter(func(c): return not c.ok).size()
	var report := {"zone": String(_args.get("zone", "everglades")), "checks": _checks, "failed": failed, "notes": _notes, "world": _dir.stats if _dir else {}, "native": _dir.sim.metrics() if _dir else {}, "build": "debug" if OS.is_debug_build() else "release", "engine": Engine.get_version_info().string}
	if _args.has("out"):
		var f := FileAccess.open(String(_args.out), FileAccess.WRITE)
		f.store_string(JSON.stringify(report, "  "))
	print("%d checks, %d failed" % [_checks.size(), failed])
	print(JSON.stringify(_notes))
	_raid.queue_free()
	await get_tree().process_frame
	Profile.delete_save()
	get_tree().quit(0 if failed == 0 else 1)

func _parse(args: PackedStringArray) -> Dictionary:
	var out := {}
	var i := 0
	while i < args.size():
		var a := args[i]
		if a.begins_with("--"):
			var key := a.substr(2)
			if i + 1 < args.size() and not args[i + 1].begins_with("--"):
				out[key] = args[i + 1]
				i += 1
			else:
				out[key] = true
		i += 1
	return out
