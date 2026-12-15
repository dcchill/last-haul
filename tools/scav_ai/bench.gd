extends Node
## Scav AI benchmark. Starts a headless raid, spawns a fixed scav population around the
## player and records per-frame costs.
##
##   godot --headless --fixed-fps 60 --path . res://tools/scav_ai/bench.tscn -- --zone everglades --count 25 --seconds 20 --out bench.json
##
## Run it with --fixed-fps 60: every frame then advances exactly one physics step and nothing
## sleeps, so the wall time of a frame is the CPU cost of that frame (process + physics + AI).
##
## Options: --zone (default everglades), --count N total simulated scavs, --seconds S
## measured after a 3 s warm-up, --radius R metres around the player (default 160),
## --seed N, --no-infected, --out path.json. The run is repeatable for a seed.
## Reports frame-time median/p95/p99/max for the physics and process steps, plus the
## native scav metrics when the native AI is present.

var _args := {}
var _raid: Raid
var _phys: Array[float] = []
var _proc: Array[float] = []
var _frame: Array[float] = []
var _last_us := 0
var _ai: Array[float] = []
var _dir: Array[float] = []
var _bodies: Array[float] = []
var _frames := 0

func _ready() -> void:
	Profile.save_path = "user://bench_profile_%d.json" % OS.get_process_id()
	_args = _parse(OS.get_cmdline_user_args())
	Profile.new_profile()
	var zone_id := String(_args.get("zone", "everglades"))
	_raid = Raid.new()
	_raid.headless_test = true
	var cond := Raid.roll_conditions(int(_args.get("raid", 3)), [], zone_id)
	cond["population"] = "medium"
	_raid.setup(cond)
	add_child(_raid)
	var t0 := Time.get_ticks_msec()
	while not _raid.started and Time.get_ticks_msec() - t0 < 180000:
		await get_tree().process_frame
	if not _raid.started:
		printerr("raid did not start")
		get_tree().quit(2)
		return
	var load_ms := Time.get_ticks_msec() - t0
	if _args.has("no-infected"):
		for e in _raid.infected:
			e.queue_free()
		_raid.infected.clear()
	if _args.has("clear"):
		# Start from an empty population, so --count is the whole of it.
		_raid.clear_scavengers()
		await get_tree().physics_frame
	await _populate(int(_args.get("count", 25)), float(_args.get("radius", 160.0)), int(_args.get("seed", 7)))
	# Warm up: let spawns settle, paths start and the first decisions run.
	await _run_frames(int(3.0 * 60.0), false)
	var seconds := float(_args.get("seconds", 20.0))
	var wall0 := Time.get_ticks_usec()
	await _run_frames(int(seconds * 60.0), true)
	var wall_ms := (Time.get_ticks_usec() - wall0) / 1000.0
	var report := {
		"zone": zone_id,
		"count": int(_args.get("count", 25)),
		"seconds": seconds,
		"physics_frames": _frames,
		"wall_ms": wall_ms,
		"load_ms": load_ms,
		"build": "debug" if OS.is_debug_build() else "release",
		"engine": Engine.get_version_info().string,
		"cpu": OS.get_processor_name(),
		"cores": OS.get_processor_count(),
		# Engine arguments are not visible to scripts; with --fixed-fps a frame never waits,
		# so the measured frames run faster than real time.
		"fixed_fps": wall_ms < _frames * 1000.0 / 60.0,
		"legacy_brain": _raid.scav_director == null,
		"frame_ms": _stats(_frame),
		"physics_monitor_ms": _stats(_phys),
		"process_monitor_ms": _stats(_proc),
		"scav_nodes": _raid.scavengers.size(),
		"physical_scavs": _stats(_bodies),
		"infected_nodes": _raid.infected.size(),
	}
	if not _ai.is_empty():
		report["ai_native_ms"] = _stats(_ai)
	var director: ScavDirector = _raid.scav_director
	if director != null:
		report["records"] = director.sim.record_count()
		report["living"] = director.sim.living_count()
		report["director_ms"] = _stats(_dir)
		report["native"] = director.sim.metrics()
		report["world"] = director.stats
	var text := JSON.stringify(report, "  ")
	print(text)
	if _args.has("out"):
		var f := FileAccess.open(String(_args.out), FileAccess.WRITE)
		f.store_string(text)
	_raid.queue_free()
	await get_tree().process_frame
	Profile.delete_save()
	get_tree().quit(0)

func _run_frames(n: int, record: bool) -> void:
	_last_us = Time.get_ticks_usec()
	for i in n:
		# Keep the target standing so the population keeps something to react to.
		Profile.health = 100.0
		Profile.injuries.clear()
		await get_tree().physics_frame
		var now_us := Time.get_ticks_usec()
		var frame_ms := (now_us - _last_us) / 1000.0
		_last_us = now_us
		if record:
			_frames += 1
			_frame.append(frame_ms)
			_phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			_proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			var director: ScavDirector = _raid.scav_director
			var bodies := 0
			for e in _raid.scavengers:
				if is_instance_valid(e) and e.state != Scavenger.S.DEAD:
					bodies += 1
			_bodies.append(float(bodies))
			if director != null:
				_ai.append(director.last_tick_ms)
				_dir.append(director.last_ms)

## Spawns `count` scavs: the zone's authored ones first, then pairs on random navmesh
## points between 20 m and `radius` from the player.
func _populate(count: int, radius: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var director: ScavDirector = _raid.scav_director
	var have: int = director.sim.living_count() if director != null else _raid.scavengers.size()
	var map := _raid.get_world_3d().navigation_map
	var centre := _raid.player.global_position
	var squad := 0
	var guard := 0
	while have < count and guard < count * 40:
		guard += 1
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(20.0, radius)
		var raw := centre + Vector3(cos(ang), 0.0, sin(ang)) * dist
		var p := NavigationServer3D.map_get_closest_point(map, raw)
		if Vector2(p.x - raw.x, p.z - raw.z).length() > 3.0:
			continue
		squad += 1
		var size := mini(1 + rng.randi() % 3, count - have)
		for m in size:
			var spawn := {"pos": p + Vector3(m * 1.5, 0, m * 1.2), "squad_id": "bench_%d" % squad}
			if director != null:
				director.add_spawn(spawn)
			else:
				_raid.spawn_legacy_scavenger(spawn)
			have += 1
	await get_tree().physics_frame

func _stats(v: Array[float]) -> Dictionary:
	if v.is_empty():
		return {}
	var s := v.duplicate()
	s.sort()
	var sum := 0.0
	for x in s:
		sum += x
	return {
		"mean": snappedf(sum / s.size(), 0.001),
		"median": snappedf(s[s.size() / 2], 0.001),
		"p95": snappedf(s[mini(s.size() - 1, int(s.size() * 0.95))], 0.001),
		"p99": snappedf(s[mini(s.size() - 1, int(s.size() * 0.99))], 0.001),
		"max": snappedf(s[s.size() - 1], 0.001),
	}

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
